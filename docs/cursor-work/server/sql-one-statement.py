#!/usr/bin/env python3
"""Turn a multi-statement SQL install file into ONE statement (one DO block).

Why (his 26 Dec 2026 05:15 word, AD85 and AD86 failed in his Supabase SQL editor):
his editor did not keep the session install switch from one statement of a file to the
next, so the DDL guard of the last install refused the new install. One statement keeps
the switch, the pg_temp helpers and the order for certain, in every road (Supabase editor,
psql, the Hub SQL line).

Usage: sql-one-statement.py SOURCE.sql OUT.sql NAME
The leading comment header stays outside (the gates read it); every top-level statement is
run in order through EXECUTE inside one DO block, each in its own dollar quote.
"""
import re
import sys


def split(sql):
    """Split SQL into (header, [statements]) respecting quotes, dollar quotes and comments."""
    out, buf, i, n = [], [], 0, len(sql)
    while i < n:
        c = sql[i]
        if c == '-' and sql.startswith('--', i):
            j = sql.find('\n', i)
            j = n if j < 0 else j + 1
            buf.append(sql[i:j]); i = j; continue
        if c == '/' and sql.startswith('/*', i):
            j = sql.find('*/', i + 2)
            if j < 0: raise SystemExit('unclosed block comment')
            buf.append(sql[i:j + 2]); i = j + 2; continue
        if c == "'":
            esc = i > 0 and sql[i - 1] in 'eE' and (i < 2 or not (sql[i - 2].isalnum() or sql[i - 2] == '_'))
            j = i + 1
            while True:
                if j >= n: raise SystemExit('unclosed string')
                if esc and sql[j] == '\\': j += 2; continue
                if sql[j] == "'":
                    if j + 1 < n and sql[j + 1] == "'": j += 2; continue
                    break
                j += 1
            buf.append(sql[i:j + 1]); i = j + 1; continue
        if c == '"':
            j = sql.find('"', i + 1)
            buf.append(sql[i:j + 1]); i = j + 1; continue
        if c == '$':
            m = re.match(r'\$([A-Za-z_][A-Za-z0-9_]*)?\$', sql[i:])
            if m and not (i > 0 and (sql[i - 1].isalnum() or sql[i - 1] == '_')):
                tag = m.group(0)
                j = sql.find(tag, i + len(tag))
                if j < 0: raise SystemExit('unclosed dollar quote ' + tag)
                buf.append(sql[i:j + len(tag)]); i = j + len(tag); continue
        if c == ';':
            out.append(''.join(buf)); buf = []; i += 1; continue
        buf.append(c); i += 1
    rest = ''.join(buf)
    if re.sub(r'(--[^\n]*\n?)|\s', '', rest):
        raise SystemExit('text after the last semicolon')
    return out


def is_blank(s):
    return not re.sub(r'(--[^\n]*(\n|$))|\s', '', s)


def code(s):
    """The statement without comments, one line, trimmed."""
    return ' '.join(re.sub(r'--[^\n]*', '', s).split())


def is_session_step(s, temps):
    """True when a statement only builds things of this session: a setting, a pg_temp helper, a temp table or its rows."""
    c = code(s); low = c.lower()
    if re.match(r'set\s', low): return True
    if 'set_config(' in low and len(c) < 200: return True
    if re.match(r'create\s+(or\s+replace\s+)?function\s+pg_temp\.', low): return True
    if re.match(r'create\s+temp(orary)?\s+table', low): return True
    m = re.match(r'insert\s+into\s+([a-z_0-9.]+)', low)
    if m and m.group(1) in temps: return True
    m = re.match(r'(truncate|drop\s+table(\s+if\s+exists)?)\s+(.*)$', low)
    if m and temps and all(t.strip() in temps for t in m.group(3).split(',')): return True
    return False


def main():
    src, dst, name = sys.argv[1], sys.argv[2], sys.argv[3]
    sql = open(src, encoding='utf-8').read()
    # his 30 Dec 2026 09:05 word: this way is ONLY for a file that is stuck with no other road; every other file stays plain, as before E290
    m = re.match(r'E(\d+)', name)
    if m and int(m.group(1)) >= 293 and not re.search(r'^-- EXCEPTION-HIS-WORD: \S.{20,}', sql, re.M):
        raise SystemExit('PLAIN SQL LAW: ' + name + ' is a plain file (docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md); steps and the scheduler only with a line -- EXCEPTION-HIS-WORD: <his words>')
    if re.search(r'^\\', sql, re.M):
        raise SystemExit('psql meta command found; cannot wrap')
    stmts = split(sql)
    # leading header = comment lines before the first real statement
    head_lines = []
    first = stmts[0]
    lines = first.split('\n')
    k = 0
    while k < len(lines) and (lines[k].startswith('--') or not lines[k].strip()):
        head_lines.append(lines[k]); k += 1
    stmts[0] = '\n'.join(lines[k:])
    outer = '$one_' + name.lower() + '$'
    # 30 Dec 2026 (his word: the three files must run in the Supabase SQL editor): the editor waits ONE minute for a query and that limit
    # cannot be raised there (Supabase docs, Timeouts), while these files need longer on the live database. So the install is RESUMABLE:
    # every statement is a numbered step, the number of the last finished step is kept in public.sql_install_steps in the same transaction,
    # a run from the editor stops by itself after 40 seconds of work (commits what is done), and the SAME file run again goes on from there.
    # Steps that only build session things (switches, pg_temp helpers, temp seed tables) run in every run.
    real = [x for x in stmts if not is_blank(x)]
    temps = set()
    for x in real:
        m = re.match(r'create\s+temp(?:orary)?\s+table\s+(?:if\s+not\s+exists\s+)?([a-z_0-9]+)', code(x), re.I)
        if m: temps.add(m.group(1).lower())
    always = [is_session_step(x, temps) for x in real]
    tail = len(real)
    while tail > 0 and always[tail - 1] and not re.search(r'pg_temp\.|temp\s+table', code(real[tail - 1]), re.I):
        tail -= 1
    total = len(real)
    import hashlib
    bodysha = hashlib.sha256('\n;\n'.join(x.strip() for x in real).encode('utf-8')).hexdigest()[:16]
    body = []
    for k, s in enumerate(real, 1):
        tag = '$s%04d$' % k
        if tag in s or outer in s:
            raise SystemExit('tag clash at statement %d' % k)
        cond = 'true' if always[k - 1] else 'ax_done < %d' % k
        body.append('  -- step %d of %d%s\n' % (k, total, ' (session step, runs in every run)' if always[k - 1] else '')
                    + '  if not ax_stop and (%s) then\n' % cond
                    + '    if ax_done < %d and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;\n' % k
                    + '    else\n      execute ' + tag + s.strip('\n') + '\n' + tag + ';\n'
                    + '      if ax_done < %d then ax_done := %d; end if;\n    end if;\n  end if;' % (k, k))
    closing = []
    for k in range(tail + 1, total + 1):
        tag = '$t%04d$' % k
        closing.append('    execute ' + tag + real[k - 1].strip('\n') + '\n' + tag + ';')
    print(name, 'session steps:', [i + 1 for i, v in enumerate(always) if v], 'closing switches:', list(range(tail + 1, total + 1)))
    # Rule 42.1 of the SQL editor law: the first line of an E-file is EMPTY
    text = '\n' + '\n'.join(head_lines).strip('\n') + '\n'
    text += ('-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,\n'
             '-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).\n')
    # 29 Dec 2026: E290 stopped on his server with "canceling statement due to statement timeout". The whole file is one statement, every
    # DDL step in it wakes all the older DDL guards, and a timer is read when a statement STARTS, so it must be lifted before the DO block.
    text += ('-- TIME: the block below is one long statement, so the time limit of the session is lifted before it starts; a wait for a lock stays limited.\n'
             'set statement_timeout = 0;\nset lock_timeout = \'60s\';\n'
             # 30 Dec 2026: a run that a web screen gave up on stayed open in the database and held every later run;
             # a transaction left idle by a lost client now ends by itself after two minutes.
             'set idle_in_transaction_session_timeout = \'120s\';\n')
    # 30 Dec 2026: the SQL editor gave up ("Unable to reach the server") while the database kept running the file, so the next run waited on the
    # first one and ended with "lock timeout". A second run now stops at once and says which run is still going.
    # 30 Dec 2026 03:23 his word "SQL SHURU SE LIKHO": the run ends a lost earlier run by itself, so one SQL line is enough.
    guard = ('  -- LOST RUN: an earlier run that a closed screen left open is ended here first (idle in a transaction for over 2 minutes,\n'
             '  -- or an E-file run still going after 45 minutes, which no E-file needs); a run younger than that is never touched.\n'
             '  declare\n'
             '    lost int[];\n'
             '    w int := 0;\n'
             '  begin\n'
             '    select coalesce(array_agg(a.pid), \'{}\') into lost from pg_stat_activity a\n'
             '     where a.datname = current_database() and a.pid <> pg_backend_pid() and a.backend_type = \'client backend\'\n'
             '       and ((a.state like \'idle in transaction%\' and now() - a.state_change > interval \'2 minutes\'\n'
             '             and (a.query like \'%-- E\' || \'___ %\' or exists (select 1 from pg_locks l where l.pid = a.pid and l.granted and l.locktype = \'relation\' and l.mode = \'AccessExclusiveLock\')))\n'
             '         or (a.query like \'%-- E\' || \'___ %\' and now() - coalesce(a.xact_start, a.query_start) > interval \'45 minutes\'));\n'
             '    if cardinality(lost) > 0 then\n'
             '      begin\n'
             '        perform pg_terminate_backend(x) from unnest(lost) x;\n'
             '      exception when insufficient_privilege then\n'
             '        raise exception \'%\', \'' + name + ' was not started: an earlier SQL run is still open (sessions \' || array_to_string(lost, \', \') || \') and this role may not end it. Run the sql-stuck line with MODE=end, then run again; nothing was changed\';\n'
             '      end;\n'
             '      while w < 20 and exists (select 1 from pg_stat_activity where pid = any(lost)) loop perform pg_sleep(0.5); w := w + 1; end loop;\n'
             '      raise notice \'' + name + ': ended a lost earlier run (sessions %)\', array_to_string(lost, \', \');\n'
             '    end if;\n'
             '  end;\n'
             '  -- ONE RUN AT A TIME: a run that is really still working keeps going; this run stops at once and names it.\n'
             '  if not pg_try_advisory_xact_lock(hashtextextended(\'one_awam_sql\', 0))\n'
             '     or (not ax_cron and (exists (select 1 from pg_stat_activity where datname = current_database() and pid <> pg_backend_pid()\n'
             '                and state in (\'active\', \'idle in transaction\') and query like \'%-- E\' || \'___ %\')\n'
             '     or exists (select 1 from pg_locks l join pg_stat_activity a on a.pid = l.pid where l.pid <> pg_backend_pid() and l.granted\n'
             '                and l.locktype = \'relation\' and l.mode = \'AccessExclusiveLock\' and l.database = (select oid from pg_database where datname = current_database())\n'
             '                ))) then\n'
             '    raise exception \'%\', \'' + name + ' was not started: an earlier SQL run is still working in the database (\' || coalesce((select format(\'session %s, %s, %s minutes\', a.pid, a.state, (extract(epoch from now() - coalesce(a.xact_start, a.query_start)) / 60)::int)\n'
             '      from pg_stat_activity a where a.datname = current_database() and a.pid <> pg_backend_pid() and (a.query like \'%-- E\' || \'___ %\' or exists (select 1 from pg_locks l where l.pid = a.pid and l.granted and l.locktype = \'relation\' and l.mode = \'AccessExclusiveLock\')) order by a.xact_start limit 1), \'another run holds the install lock\')\n'
             '      || \'). It ends by itself (a run from the Supabase editor within two minutes); then run the same file again; nothing was changed\';\n'
             '  end if;\n')
    text += ('-- RESUMABLE (30 Dec 2026): the Supabase SQL editor waits one minute for a query. Run from there, this file works for 40 seconds, keeps what\n'
             '-- is done and stops; run the SAME file again and it goes on from that step, until the result line says COMPLETE. The server line runs it whole.\n')
    decl = ('-- ' + name.split('_')[0] + ' INSTALL RUN: this line stays inside the block, so a run that is working can be recognised by its text.\n'
            'declare\n'
            "  ax_name text := '" + name + "';\n"
            "  ax_body text := '" + bodysha + "';\n"
            '  ax_total int := %d;\n' % total +
            '  ax_done int := 0;\n'
            '  ax_t0 timestamptz := clock_timestamp();\n'
            '  ax_budget interval;\n'
            '  ax_stop boolean := false;\n'
            '  ax_tabs oid[];\n'
            '  ax_fns oid[];\n'
            '  ax_r record;\n'
            '  ax_l text;\n'
            '  ax_who text;\n'
            "  ax_job text := 'anexo_" + name.split('_')[0].lower() + "';\n"
            '  ax_cron boolean := false;\n'
            '  ax_cmd text;\n')
    table = ('  -- the list of finished steps (no customer data, closed to every client role)\n'
             "  if to_regclass('public.sql_install_steps') is null then\n"
             '    create table public.sql_install_steps (name text primary key, body text not null, step int not null check (step >= 0), total int not null check (total > 0), runs int not null default 0, at timestamptz not null default now());\n'
             '    alter table public.sql_install_steps enable row level security;\n'
             '    alter table public.sql_install_steps force row level security;\n'
             '    revoke all on public.sql_install_steps from public;\n'
             "    for ax_r in select rolname from pg_roles where rolname in ('anon', 'authenticated', 'service_role') loop\n"
             "      execute format('revoke all on public.sql_install_steps from %I', ax_r.rolname);\n"
             '    end loop;\n'
             "    comment on table public.sql_install_steps is 'Which step of an SQL install file is finished, so the same file run again goes on from there (30 Dec 2026). No customer data.';\n"
             '  end if;\n'
             # its own table: the steps row is held by a run that is still working, and a second press must never wait on it
             "  if to_regclass('public.sql_install_jobs') is null then\n"
             '    create table public.sql_install_jobs (name text primary key, note text, src text, at timestamptz not null default now());\n'
             '    alter table public.sql_install_jobs enable row level security, force row level security;\n'
             "    select coalesce(string_agg(format(', %I', rolname), ''), '') into ax_who from pg_roles where rolname in ('anon', 'authenticated', 'service_role');\n"
             "    execute 'revoke all on public.sql_install_jobs from public' || ax_who;\n"
             '  end if;\n')
    # 30 Dec 2026 07:44 his word "FIX IT ... EDITOR KE LIYE": one press of Run. The editor waits one minute, his database needs longer, so a run
    # from the editor hands the whole text to the database's own scheduler (pg_cron), which runs it in 45 second parts until it is done.
    # 30 Dec 2026 09:2x (seen live): a press of Run on a file that was already complete ran the whole file again, and every part of 45 seconds held the
    # lock of the live package tables, so the CRM pages answered "could not be read". A complete file is now never run again from a screen.
    handover = ('  -- ALREADY COMPLETE: the very same file with every step done is not run a second time (it would lock live tables for nothing)\n'
                "  if coalesce(current_setting('anexo.sql_force', true), '') <> 'on' and exists (select 1 from public.sql_install_steps s where s.name = ax_name and s.body = ax_body and s.total = ax_total and s.step >= s.total) then\n"
                "    if to_regclass('cron.job') is not null then\n"
                "      execute 'select cron.unschedule(jobname) from cron.job where jobname = $1' using ax_job;\n"
                '    end if;\n'
                "    update public.sql_install_jobs set note = 'COMPLETE', src = null, at = now() where name = ax_name and note is distinct from 'COMPLETE';\n"
                '    return;\n'
                '  end if;\n'
                '  -- ONE PRESS OF RUN (Supabase SQL editor): the database takes this whole text and runs it by itself, in parts, until it is done\n'
                "  ax_cron := coalesce(current_setting('anexo.sql_job', true), '') = ax_job;\n"
                "  if not ax_cron and coalesce(current_setting('application_name', true), '') like 'supabase/dashboard%'\n"
                "     and coalesce(current_setting('anexo.sql_budget_ms', true), '') = '' then\n"
                "    if not exists (select 1 from pg_extension where extname = 'pg_cron') then\n"
                '      begin create extension pg_cron;\n'
                "      exception when others then raise notice '%: the scheduler could not be switched on (%), running part by part', ax_name, sqlerrm; end;\n"
                '    end if;\n'
                "    if exists (select 1 from pg_extension where extname = 'pg_cron') then\n"
                '      if not exists (select 1 from cron.job where jobname = ax_job) then\n'
                "        -- the scheduler gets a SHORT line: a command of over 200 KB never arrives whole over its connection (measured 30 Dec 2026), so the text\n"
                "        -- waits in the closed jobs table; no NOTICE lines, which Supabase names as a cause of a stalled scheduler\n"
                "        insert into public.sql_install_jobs (name, note, src) values (ax_name, 'STARTED', current_query()) on conflict (name) do update set note = 'STARTED', src = excluded.src, at = now();\n"
                "        ax_cmd := format('-- %s INSTALL RUN' || chr(10) || 'set client_min_messages = %L; set statement_timeout = 0; set anexo.sql_job = %L; do $run$ begin execute (select src from public.sql_install_jobs where name = %L); end $run$', ax_name, 'error', ax_job, ax_name);\n"
                "        begin perform cron.schedule(ax_job, '10 seconds', ax_cmd);\n"
                "        exception when others then perform cron.schedule(ax_job, '* * * * *', ax_cmd); end;\n"
                '      end if;\n'
                '      return;\n'
                '    end if;\n'
                '  end if;\n')
    cron_pre = ('  if ax_cron then\n'
                '    -- a tick that was already on its way when the job ended does nothing\n'
                '    if not exists (select 1 from cron.job where jobname = ax_job) then return; end if;\n'
                "    if exists (select 1 from public.sql_install_steps s where s.name = ax_name and s.body = ax_body and s.step >= s.total)\n"
                "       and exists (select 1 from public.sql_install_jobs j where j.name = ax_name and j.note = 'COMPLETE') then\n"
                '      perform cron.unschedule(ax_job); return;\n'
                '    end if;\n'
                '  end if;\n'
                '  -- ONE AFTER THE OTHER: while the job of an earlier file is still there, this one waits (order E290, E291, E292)\n'
                '  if ax_cron then\n'
                "  if exists (select 1 from cron.job where jobname ~ '^anexo_e[0-9]+$' and jobname < ax_job) then\n"
                "    update public.sql_install_jobs set note = 'STARTED: waiting for the file before it', at = now() where name = ax_name;\n"
                '    return;\n'
                '  end if;\n'
                '  end if;\n')
    start = ('  -- RESUMABLE: where did the last run of this very file stop\n'
             '  select s.step into ax_done from public.sql_install_steps s where s.name = ax_name and s.body = ax_body and s.total = ax_total;\n'
             '  if not found or ax_done >= ax_total then ax_done := 0; end if;\n'
             '  insert into public.sql_install_steps (name, body, step, total, runs) values (ax_name, ax_body, ax_done, ax_total, 1)\n'
             '    on conflict (name) do update set body = excluded.body, step = excluded.step, total = excluded.total, runs = public.sql_install_steps.runs + 1, at = now();\n'
             "  if coalesce(current_setting('anexo.sql_budget_ms', true), '') ~ '^[0-9]+$' then ax_budget := (current_setting('anexo.sql_budget_ms', true) || ' milliseconds')::interval;\n"
             "  elsif coalesce(current_setting('application_name', true), '') like 'supabase/dashboard%' then ax_budget := interval '40 seconds';\n"
             '  end if;\n'
             "  if ax_cron and ax_budget is null then ax_budget := interval '45 seconds'; end if;\n"
             "  select coalesce(array_agg(c.oid), '{}') into ax_tabs from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p');\n"
             "  select coalesce(array_agg(p.oid), '{}') into ax_fns from pg_proc p where p.pronamespace = 'public'::regnamespace;\n")
    finish = ('  update public.sql_install_steps set step = ax_done, at = now() where name = ax_name;\n'
              "  update public.sql_install_jobs set src = case when ax_stop then src end, note = case when not ax_stop then 'COMPLETE' when ax_cron then 'running' end, at = now() where name = ax_name;\n"
              '  if ax_stop then\n'
              '    -- stopped inside the time of the editor: nothing half open is left behind until the next run\n'
              "    select coalesce(string_agg(format(', %I', rolname), ''), '') into ax_who from pg_roles where rolname in ('anon', 'authenticated');\n"
              "    for ax_r in select c.oid::regclass::text as t from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p') and not (c.oid = any(ax_tabs)) and not c.relrowsecurity loop\n"
              "      begin execute format('alter table %s enable row level security', ax_r.t);\n"
              "      exception when others then raise notice '%: could not close % until the next run (%)', ax_name, ax_r.t, sqlerrm; end;\n"
              '    end loop;\n'
              "    select string_agg(c.oid::regclass::text, ', ') into ax_l from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p') and not (c.oid = any(ax_tabs));\n"
              '    if ax_l is not null then\n'
              "      begin execute 'revoke all on table ' || ax_l || ' from public' || ax_who;\n"
              "      exception when others then raise notice '%: could not close the new tables until the next run (%)', ax_name, sqlerrm; end;\n"
              '    end if;\n'
              "    select string_agg(p.oid::regprocedure::text, ', ') into ax_l from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind in ('f', 'p') and not (p.oid = any(ax_fns));\n"
              '    if ax_l is not null then\n'
              "      begin execute 'revoke all on routine ' || ax_l || ' from public' || ax_who;\n"
              "      exception when others then raise notice '%: could not close the new functions until the next run (%)', ax_name, sqlerrm; end;\n"
              '    end if;\n'
              + '\n'.join(closing) + ('\n' if closing else '') +
              "    raise notice '%: step % of % is done; run the same file again', ax_name, ax_done, ax_total;\n"
              '  end if;\n')
    cron_post = '  if ax_cron and not ax_stop then perform cron.unschedule(ax_job); end if;\n'
    errors = ('  exception when others then\n'
              '    if not ax_cron then raise; end if;\n'
              '    -- inside the scheduler: wait for its turn, or stop for good and keep the error where he can read it\n'
              "    if sqlstate in ('55P03', '40P01', '40001') or sqlerrm like '%run the older SQL first%' or sqlerrm like '% comes after %' or sqlerrm like '% comes last%' or sqlerrm like '% was not started:%' then\n"
              "      update public.sql_install_jobs set note = case when sqlerrm like '%older SQL first%' or sqlerrm like '% comes %' then 'STARTED: waiting for the file before it (order E290, E291, E292)' else 'STARTED: waiting for its turn' end, at = now() where name = ax_name;\n"
              '    else\n'
              "      update public.sql_install_jobs set note = 'STOPPED: ' || sqlstate || ' ' || left(sqlerrm, 600), at = now() where name = ax_name;\n"
              '      perform cron.unschedule(ax_job);\n'
              '    end if;\n'
              '  end;\n')
    text += ('do ' + outer + '\n' + decl + 'begin\n' + table + handover + '  begin\n' + cron_pre + guard + start + '\n'.join(body) + '\n'
             + finish + cron_post + errors + 'end\n' + outer + ';\n')
    short = name.split('_')[0]
    text += ("select case when j.note like 'STARTED%' or j.note = 'running' then '" + short + " STARTED: the database is now running it by itself (step ' || coalesce(s.step, 0) || ' of " + str(total) + "). Do not press Run again. To see it: select j.name, s.step, s.total, j.note from public.sql_install_jobs j left join public.sql_install_steps s using (name);'\n"
             "            when j.note like 'STOPPED%' then '" + short + " ' || j.note\n"
             "            when s.step >= s.total then '" + name + " COMPLETE: all ' || s.total || ' steps are installed'\n"
             "            else '" + name + " NOT FINISHED YET: step ' || coalesce(s.step, 0) || ' of " + str(total) + " is done. Run this same file again, as often as needed, until it says COMPLETE' end as result\n"
             "  from (select '" + name + "'::text as name) n left join public.sql_install_steps s using (name) left join public.sql_install_jobs j using (name);\n")
    open(dst, 'w', encoding='utf-8').write(text)
    print(name, 'statements wrapped:', len(body))


if __name__ == '__main__':
    main()
