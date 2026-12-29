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


def main():
    src, dst, name = sys.argv[1], sys.argv[2], sys.argv[3]
    sql = open(src, encoding='utf-8').read()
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
    body = []
    for idx, s in enumerate(stmts, 1):
        if is_blank(s):
            continue
        tag = '$s%04d$' % idx
        if tag in s or outer in s:
            raise SystemExit('tag clash at statement %d' % idx)
        body.append('  execute ' + tag + s.strip('\n') + '\n' + tag + ';')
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
             '  -- or an E-file run still going after 10 minutes, which no E-file needs); a run younger than that is never touched.\n'
             '  declare\n'
             '    lost int[];\n'
             '    w int := 0;\n'
             '  begin\n'
             '    select coalesce(array_agg(a.pid), \'{}\') into lost from pg_stat_activity a\n'
             '     where a.datname = current_database() and a.pid <> pg_backend_pid() and a.backend_type = \'client backend\'\n'
             '       and ((a.state like \'idle in transaction%\' and now() - a.state_change > interval \'2 minutes\'\n'
             '             and (a.query like \'%-- E\' || \'___ %\' or exists (select 1 from pg_locks l where l.pid = a.pid and l.granted and l.locktype = \'relation\' and l.mode = \'AccessExclusiveLock\')))\n'
             '         or (a.query like \'%-- E\' || \'___ %\' and now() - coalesce(a.xact_start, a.query_start) > interval \'10 minutes\'));\n'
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
             '     or exists (select 1 from pg_stat_activity where datname = current_database() and pid <> pg_backend_pid()\n'
             '                and state in (\'active\', \'idle in transaction\') and query like \'%-- E\' || \'___ %\')\n'
             '     or exists (select 1 from pg_locks l join pg_stat_activity a on a.pid = l.pid where l.pid <> pg_backend_pid() and l.granted\n'
             '                and l.locktype = \'relation\' and l.mode = \'AccessExclusiveLock\' and l.database = (select oid from pg_database where datname = current_database())\n'
             '                ) then\n'
             '    raise exception \'%\', \'' + name + ' was not started: an earlier SQL run is still working in the database (\' || coalesce((select format(\'session %s, %s, %s minutes\', a.pid, a.state, (extract(epoch from now() - coalesce(a.xact_start, a.query_start)) / 60)::int)\n'
             '      from pg_stat_activity a where a.datname = current_database() and a.pid <> pg_backend_pid() and (a.query like \'%-- E\' || \'___ %\' or exists (select 1 from pg_locks l where l.pid = a.pid and l.granted and l.locktype = \'relation\' and l.mode = \'AccessExclusiveLock\')) order by a.xact_start limit 1), \'another run holds the install lock\')\n'
             '      || \'). Wait two minutes and run the same line again; nothing was changed\';\n'
             '  end if;\n')
    text += 'do ' + outer + '\nbegin\n' + guard + '\n'.join(body) + '\nend\n' + outer + ';\n'
    text += "select '" + name + " installed in one statement' as result;\n"
    open(dst, 'w', encoding='utf-8').write(text)
    print(name, 'statements wrapped:', len(body))


if __name__ == '__main__':
    main()
