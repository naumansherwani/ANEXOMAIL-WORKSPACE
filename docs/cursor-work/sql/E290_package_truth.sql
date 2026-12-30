
-- E290 AW-PACKAGE-TRUTH: EVERY PACKAGE AS DATA (SIDE: AWAM, Basic, Pro, Business, Business Pro, Business Premium, Business Max; order row 3c.1, 29 Dec 2026)
--   His words 29 Dec 2026 08:26: "PEHELE SAB KA BACKEND BANYA JAYE GA PHIR UN KO UI UX SE JODA JAYE GA TAKAY JIS PACKAGE JO MILNA HAI TABLE KE HISAB SE ... SAB AUTOMATIC HER PACKAGE KO MILE GA KAHIN PE
--   BHI LOCKED KA NISHAN NAZAR NAHI AYE GA"; 09:06: "BACKEND READY HOGA TABLE , PACKGE CARD SEEDHA SEEDHA SQL 1200+LINES +FOOTER TECHNOLOGY ADD KERO"; 09:09: "Support access YEH BHI SHAMIL HAI ... SARAY PACKAGES SHAMIL HAI".
-- WHAT THIS FILE IS FOR: until now the cards, the price table, the limits and the approved demos lived in page code only, and each engine door carried its own list of packages. Now one place in the
--   database says what each package has. A feature is given to the lowest package that has it; every higher package gets it by itself. The engine asks one door and draws only what comes back, so there is
--   nothing on a screen that could be shown as locked.
-- WHAT IT ADDS: (1) the six packages in order; (2) every card line word for word with one stable name; (3) the price table word for word; (4) the limits as numbers; (5) the approved demos with both hashes and
--   the screen of each line; (6) the thirteen footer lines and which of them carry each area; (7) his order as a rule: backend, live, on the screens, matched; (8) a chained record of every change with the hash
--   of the whole package state, provable by RFC 9162; (9) Support access in the database: never message content, only the three big packages, one case at a time, a receipt line for every step.
-- E-SERIES-READ: E201 (package_fact, package_seat_cap: users, storage, attachment, transfer; compared, never copied), E224 (org_role224 who belongs to a company, org_inclusion_verify224 the proof check),
--   E225 (org_ledger_append225, the install line), E230 (package_support_hours230 the answer hours; the ladder idea), E238 (package_seat_plan238 which package a company really holds), E246 and E248
--   (booking links and meeting rooms), E273 (mail_trust_mth273, mail_trust_path273: the RFC 9162 tree; mail_trust_sig_shape273), E280 (footer_lines280), E284 (package rule as data), E289 (walls, guard, retry helper).
-- SCHEMA-FIRST: public.organisations, public.org_members, public.package_fact, public.package_seat_cap, public.package_support_hours230; cp.consent_inbox and cp.consent_ledger of AD25 (consent_id, org_id, case_ref,
--   scope, reason, status, requested_at, access_window). The Hub's own functions are not edited: this file only stands at the door of the customer's table in the customer's database.
-- ADVANCE-RESEARCH: [AW-PACKAGE-TRUTH] entitlement schema practice (stable feature names and never a plan name in a check; ONE function answers "may they"; every grant keeps its source; a combine rule per
-- RUN-RESEARCH 30 Dec 2026 [AW-SQL-ONE-RUN] web search applied: Supabase KB (pg_cron: NOTICE lines can stall the scheduler, so a scheduled run is silent); Supabase docs Timeouts (the dashboard waits one minute, so the database runs the file itself with pg_cron); Supabase docs Row Level Security checked on E290 to E292 (functions, tables, policies, views).
--   value), feature kinds (yes or no, configured value, metered) and fail-safe behaviour, RFC 9162 inclusion proofs over a configuration record. Rule 52: applied at once in sections 2, 4, 6, 7 and 8.
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/TENANT-IDENTITY-CONSENT-DECISION-24NOV.md read line by line: this file resolves no company itself;
--   rule 2 and 8 are kept at the support wall: a request with no resolved company or no case is refused, and the grant is checked against the company on the request, never an address.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E290.sql
-- RULE 52: S = the answer leaves the engine signed Ed25519 AND ML-DSA-65 (WebTransport primary, HTTP/3 fallback); M = N/A; L = this file.
-- SAFE: idempotent, one statement for the Supabase editor, no older file edited, no price or limit changed, no customer row written.
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
-- TIME: the block below is one long statement, so the time limit of the session is lifted before it starts; a wait for a lock stays limited.
set statement_timeout = 0;
set lock_timeout = '60s';
set idle_in_transaction_session_timeout = '120s';
-- RESUMABLE (30 Dec 2026): the Supabase SQL editor waits one minute for a query. Run from there, this file works for 40 seconds, keeps what
-- is done and stops; run the SAME file again and it goes on from that step, until the result line says COMPLETE. The server line runs it whole.
do $one_e290$
-- E290 INSTALL RUN: this line stays inside the block, so a run that is working can be recognised by its text.
declare
  ax_name text := 'E290';
  ax_body text := '51286dadebd5e090';
  ax_total int := 97;
  ax_done int := 0;
  ax_t0 timestamptz := clock_timestamp();
  ax_budget interval;
  ax_stop boolean := false;
  ax_tabs oid[];
  ax_fns oid[];
  ax_r record;
  ax_l text;
  ax_who text;
  ax_job text := 'anexo_e290';
  ax_cron boolean := false;
  ax_cmd text;
begin
  -- the list of finished steps (no customer data, closed to every client role)
  if to_regclass('public.sql_install_steps') is null then
    create table public.sql_install_steps (name text primary key, body text not null, step int not null check (step >= 0), total int not null check (total > 0), runs int not null default 0, at timestamptz not null default now());
    alter table public.sql_install_steps enable row level security;
    alter table public.sql_install_steps force row level security;
    revoke all on public.sql_install_steps from public;
    for ax_r in select rolname from pg_roles where rolname in ('anon', 'authenticated', 'service_role') loop
      execute format('revoke all on public.sql_install_steps from %I', ax_r.rolname);
    end loop;
    comment on table public.sql_install_steps is 'Which step of an SQL install file is finished, so the same file run again goes on from there (30 Dec 2026). No customer data.';
  end if;
  if to_regclass('public.sql_install_jobs') is null then
    create table public.sql_install_jobs (name text primary key, note text, src text, at timestamptz not null default now());
    alter table public.sql_install_jobs enable row level security, force row level security;
    select coalesce(string_agg(format(', %I', rolname), ''), '') into ax_who from pg_roles where rolname in ('anon', 'authenticated', 'service_role');
    execute 'revoke all on public.sql_install_jobs from public' || ax_who;
  end if;
  -- ALREADY COMPLETE: the very same file with every step done is not run a second time (it would lock live tables for nothing)
  if coalesce(current_setting('anexo.sql_force', true), '') <> 'on' and exists (select 1 from public.sql_install_steps s where s.name = ax_name and s.body = ax_body and s.total = ax_total and s.step >= s.total) then
    if to_regclass('cron.job') is not null then
      execute 'select cron.unschedule(jobname) from cron.job where jobname = $1' using ax_job;
    end if;
    update public.sql_install_jobs set note = 'COMPLETE', src = null, at = now() where name = ax_name and note is distinct from 'COMPLETE';
    return;
  end if;
  -- ONE PRESS OF RUN (Supabase SQL editor): the database takes this whole text and runs it by itself, in parts, until it is done
  ax_cron := coalesce(current_setting('anexo.sql_job', true), '') = ax_job;
  if not ax_cron and coalesce(current_setting('application_name', true), '') like 'supabase/dashboard%'
     and coalesce(current_setting('anexo.sql_budget_ms', true), '') = '' then
    if not exists (select 1 from pg_extension where extname = 'pg_cron') then
      begin create extension pg_cron;
      exception when others then raise notice '%: the scheduler could not be switched on (%), running part by part', ax_name, sqlerrm; end;
    end if;
    if exists (select 1 from pg_extension where extname = 'pg_cron') then
      if not exists (select 1 from cron.job where jobname = ax_job) then
        -- the scheduler gets a SHORT line: a command of over 200 KB never arrives whole over its connection (measured 30 Dec 2026), so the text
        -- waits in the closed jobs table; no NOTICE lines, which Supabase names as a cause of a stalled scheduler
        insert into public.sql_install_jobs (name, note, src) values (ax_name, 'STARTED', current_query()) on conflict (name) do update set note = 'STARTED', src = excluded.src, at = now();
        ax_cmd := format('-- %s INSTALL RUN' || chr(10) || 'set client_min_messages = %L; set statement_timeout = 0; set anexo.sql_job = %L; do $run$ begin execute (select src from public.sql_install_jobs where name = %L); end $run$', ax_name, 'error', ax_job, ax_name);
        begin perform cron.schedule(ax_job, '10 seconds', ax_cmd);
        exception when others then perform cron.schedule(ax_job, '* * * * *', ax_cmd); end;
      end if;
      return;
    end if;
  end if;
  begin
  if ax_cron then
    -- a tick that was already on its way when the job ended does nothing
    if not exists (select 1 from cron.job where jobname = ax_job) then return; end if;
    if exists (select 1 from public.sql_install_steps s where s.name = ax_name and s.body = ax_body and s.step >= s.total)
       and exists (select 1 from public.sql_install_jobs j where j.name = ax_name and j.note = 'COMPLETE') then
      perform cron.unschedule(ax_job); return;
    end if;
  end if;
  -- ONE AFTER THE OTHER: while the job of an earlier file is still there, this one waits (order E290, E291, E292)
  if ax_cron then
  if exists (select 1 from cron.job where jobname ~ '^anexo_e[0-9]+$' and jobname < ax_job) then
    update public.sql_install_jobs set note = 'STARTED: waiting for the file before it', at = now() where name = ax_name;
    return;
  end if;
  end if;
  -- LOST RUN: an earlier run that a closed screen left open is ended here first (idle in a transaction for over 2 minutes,
  -- or an E-file run still going after 45 minutes, which no E-file needs); a run younger than that is never touched.
  declare
    lost int[];
    w int := 0;
  begin
    select coalesce(array_agg(a.pid), '{}') into lost from pg_stat_activity a
     where a.datname = current_database() and a.pid <> pg_backend_pid() and a.backend_type = 'client backend'
       and ((a.state like 'idle in transaction%' and now() - a.state_change > interval '2 minutes'
             and (a.query like '%-- E' || '___ %' or exists (select 1 from pg_locks l where l.pid = a.pid and l.granted and l.locktype = 'relation' and l.mode = 'AccessExclusiveLock')))
         or (a.query like '%-- E' || '___ %' and now() - coalesce(a.xact_start, a.query_start) > interval '45 minutes'));
    if cardinality(lost) > 0 then
      begin
        perform pg_terminate_backend(x) from unnest(lost) x;
      exception when insufficient_privilege then
        raise exception '%', 'E290 was not started: an earlier SQL run is still open (sessions ' || array_to_string(lost, ', ') || ') and this role may not end it. Run the sql-stuck line with MODE=end, then run again; nothing was changed';
      end;
      while w < 20 and exists (select 1 from pg_stat_activity where pid = any(lost)) loop perform pg_sleep(0.5); w := w + 1; end loop;
      raise notice 'E290: ended a lost earlier run (sessions %)', array_to_string(lost, ', ');
    end if;
  end;
  -- ONE RUN AT A TIME: a run that is really still working keeps going; this run stops at once and names it.
  if not pg_try_advisory_xact_lock(hashtextextended('one_awam_sql', 0))
     or (not ax_cron and (exists (select 1 from pg_stat_activity where datname = current_database() and pid <> pg_backend_pid()
                and state in ('active', 'idle in transaction') and query like '%-- E' || '___ %')
     or exists (select 1 from pg_locks l join pg_stat_activity a on a.pid = l.pid where l.pid <> pg_backend_pid() and l.granted
                and l.locktype = 'relation' and l.mode = 'AccessExclusiveLock' and l.database = (select oid from pg_database where datname = current_database())
                ))) then
    raise exception '%', 'E290 was not started: an earlier SQL run is still working in the database (' || coalesce((select format('session %s, %s, %s minutes', a.pid, a.state, (extract(epoch from now() - coalesce(a.xact_start, a.query_start)) / 60)::int)
      from pg_stat_activity a where a.datname = current_database() and a.pid <> pg_backend_pid() and (a.query like '%-- E' || '___ %' or exists (select 1 from pg_locks l where l.pid = a.pid and l.granted and l.locktype = 'relation' and l.mode = 'AccessExclusiveLock')) order by a.xact_start limit 1), 'another run holds the install lock')
      || '). It ends by itself (a run from the Supabase editor within two minutes); then run the same file again; nothing was changed';
  end if;
  -- RESUMABLE: where did the last run of this very file stop
  select s.step into ax_done from public.sql_install_steps s where s.name = ax_name and s.body = ax_body and s.total = ax_total;
  if not found or ax_done >= ax_total then ax_done := 0; end if;
  insert into public.sql_install_steps (name, body, step, total, runs) values (ax_name, ax_body, ax_done, ax_total, 1)
    on conflict (name) do update set body = excluded.body, step = excluded.step, total = excluded.total, runs = public.sql_install_steps.runs + 1, at = now();
  if coalesce(current_setting('anexo.sql_budget_ms', true), '') ~ '^[0-9]+$' then ax_budget := (current_setting('anexo.sql_budget_ms', true) || ' milliseconds')::interval;
  elsif coalesce(current_setting('application_name', true), '') like 'supabase/dashboard%' then ax_budget := interval '40 seconds';
  end if;
  if ax_cron and ax_budget is null then ax_budget := interval '45 seconds'; end if;
  select coalesce(array_agg(c.oid), '{}') into ax_tabs from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p');
  select coalesce(array_agg(p.oid), '{}') into ax_fns from pg_proc p where p.pronamespace = 'public'::regnamespace;
  -- step 1 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 1 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0001$set client_min_messages = warning
$s0001$;
      if ax_done < 1 then ax_done := 1; end if;
    end if;
  end if;
  -- step 2 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 2 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0002$select set_config('anexo.p290_door', 'on', false)
$s0002$;
      if ax_done < 2 then ax_done := 2; end if;
    end if;
  end if;
  -- step 3 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 3 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0003$set check_function_bodies = off
$s0003$;
      if ax_done < 3 then ax_done := 3; end if;
    end if;
  end if;
  -- step 4 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 4 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0004$create or replace function pg_temp.e290_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 30 then
        raise exception 'E290 step refused: % -- because: % (sqlstate %)', left(p, 160), sqlerrm, sqlstate using errcode = sqlstate;
      end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$
$s0004$;
      if ax_done < 4 then ax_done := 4; end if;
    end if;
  end if;
  -- step 5 of 97
  if not ax_stop and (ax_done < 5) then
    if ax_done < 5 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0005$do $pre$
declare t text;
begin
  foreach t in array array['public.package_fact', 'public.package_seat_cap', 'public.org_members', 'public.organisations', 'public.org_system_ledger225'] loop
    if to_regclass(t) is null then raise exception 'E290: % is missing; nothing was changed (run the older SQL first)', t; end if;
  end loop;
  foreach t in array array['public.package_seat_plan238(uuid)', 'public.org_role224(uuid,uuid)', 'public.org_inclusion_verify224(text,integer,integer,text,text[])', 'public.mail_trust_mth273(text[])',
                           'public.mail_trust_path273(text[],integer)', 'public.mail_trust_sig_shape273(text)', 'public.org_ledger_append225(text,text,jsonb)'] loop
    if to_regprocedure(t) is null then raise exception 'E290: the function % is missing; nothing was changed (run the older SQL first)', t; end if;
  end loop;
end $pre$
$s0005$;
      if ax_done < 5 then ax_done := 5; end if;
    end if;
  end if;
  -- step 6 of 97
  if not ax_stop and (ax_done < 6) then
    if ax_done < 6 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0006$do $g$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'package_ddl290') then execute 'alter event trigger package_ddl290 disable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'package_drop290') then execute 'alter event trigger package_drop290 disable'; end if;
exception when insufficient_privilege then raise notice 'E290: guard switch skipped (role)'; end $g$
$s0006$;
      if ax_done < 6 then ax_done := 6; end if;
    end if;
  end if;
  -- step 7 of 97
  if not ax_stop and (ax_done < 7) then
    if ax_done < 7 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0007$-- 1) THE TABLES -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1a) the packages in order; a higher package has everything of the ones below it
create table if not exists public.package_ladder290 (
  plan text primary key check (plan ~ '^[a-z][a-z0-9_]{1,39}$'),
  rank int not null unique check (rank between 1 and 99),
  label text not null check (length(label) between 2 and 40)
)
$s0007$;
      if ax_done < 7 then ax_done := 7; end if;
    end if;
  end if;
  -- step 8 of 97
  if not ax_stop and (ax_done < 8) then
    if ax_done < 8 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0008$-- 1b) one row per feature. from_plan = the lowest package that has it. stage = his order, and no step can be skipped (package_order290)
create table if not exists public.package_features290 (
  feat text primary key check (feat ~ '^[a-z_]{2,20}\.[a-z0-9_]{2,60}$'),
  area text not null check (area in ('company', 'mail', 'mail_keys', 'storage', 'sign_in', 'work', 'calendar', 'crm', 'enterprise', 'support', 'chat')),
  words text not null unique check (length(words) between 3 and 300 and words !~ '^[#~]' and words !~* '\mlocked\M'),
  from_plan text not null references public.package_ladder290(plan),
  slots text[] not null default '{}' check (cardinality(slots) <= 6 and array_position(slots, null) is null),
  rest text check (rest is null or (length(rest) between 3 and 200 and cardinality(slots) > 0)),
  stage smallint not null default 0 check (stage between 0 and 4),
  backend_at timestamptz,
  live_at timestamptz,
  screen_at timestamptz,
  matched_at timestamptz,
  -- HIS 08:26 AND 09:06 ORDER AS A RULE OF THE TABLE: 1 backend ready, 2 live, 3 on the screens, 4 matched with the approved demo
  constraint package_order290 check (
        (stage >= 1) = (backend_at is not null) and (stage >= 2) = (live_at is not null) and (stage >= 3) = (screen_at is not null) and (stage >= 4) = (matched_at is not null)
    and coalesce(live_at >= backend_at, true) and coalesce(screen_at >= live_at, true) and coalesce(matched_at >= screen_at, true))
)
$s0008$;
      if ax_done < 8 then ax_done := 8; end if;
    end if;
  end if;
  -- step 9 of 97
  if not ax_stop and (ax_done < 9) then
    if ax_done < 9 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0009$create index if not exists package_features290_from on public.package_features290 (from_plan)
$s0009$;
      if ax_done < 9 then ax_done := 9; end if;
    end if;
  end if;
  -- step 10 of 97
  if not ax_stop and (ax_done < 10) then
    if ax_done < 10 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0010$-- 1c) the cards, line by line, in his order; screen = where that line opens in the approved demo
create table if not exists public.package_cards290 (
  plan text not null references public.package_ladder290(plan),
  pos int not null check (pos between 1 and 400),
  kind text not null check (kind in ('heading', 'inherit', 'feature')),
  feat text references public.package_features290(feat),
  words text not null check (length(words) between 2 and 300),
  screen text check (screen is null or screen ~ '^[a-z0-9]+(/[a-zA-Z0-9.:@-]*)?$'),
  primary key (plan, pos),
  constraint package_card_kind290 check ((kind = 'feature') = (feat is not null)),
  constraint package_card_once290 unique (plan, feat)
)
$s0010$;
      if ax_done < 10 then ax_done := 10; end if;
    end if;
  end if;
  -- step 11 of 97
  if not ax_stop and (ax_done < 11) then
    if ax_done < 11 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0011$-- 1d) the price table of the plans page, word for word
create table if not exists public.package_prices290 (
  pos int primary key check (pos between 1 and 999),
  grp text not null check (length(grp) between 2 and 80),
  label text not null check (length(label) between 2 and 200),
  basic text not null, pro text not null, business text not null, business_pro text not null, business_premium text not null, business_max text not null,
  constraint package_price_label290 unique (grp, label)
)
$s0011$;
      if ax_done < 11 then ax_done := 11; end if;
    end if;
  end if;
  -- step 12 of 97
  if not ax_stop and (ax_done < 12) then
    if ax_done < 12 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0012$-- 1e) the limits as numbers. value null = unlimited, and only then; shown = the words a person reads
create table if not exists public.package_limit_names290 (
  key text primary key check (key ~ '^[a-z][a-z_]{2,40}$'),
  words text not null check (length(words) between 3 and 80),
  unit text not null check (unit in ('people', 'count', 'GB', 'MB', 'hours', 'seconds')),
  better text not null check (better in ('more', 'less')),
  soon boolean not null default false,
  held_by text not null default 'E290' check (held_by ~ '^E[0-9]{2,3}$')
)
$s0012$;
      if ax_done < 12 then ax_done := 12; end if;
    end if;
  end if;
  -- step 13 of 97
  if not ax_stop and (ax_done < 13) then
    if ax_done < 13 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0013$create table if not exists public.package_limits290 (
  plan text not null references public.package_ladder290(plan),
  key text not null references public.package_limit_names290(key),
  value numeric check (value is null or value >= 0),
  unlimited boolean not null default false,
  shown text not null check (length(shown) between 1 and 60),
  primary key (plan, key),
  constraint package_limit_unlimited290 check (unlimited = (value is null))
)
$s0013$;
      if ax_done < 13 then ax_done := 13; end if;
    end if;
  end if;
  -- step 14 of 97
  if not ax_stop and (ax_done < 14) then
    if ax_done < 14 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0014$-- 1f) the approved demos with both hashes; 1g) the footer and the areas it carries
create table if not exists public.package_demos290 (
  plan text primary key references public.package_ladder290(plan),
  file text not null check (file ~ '^docs/claude/awam-demo/[A-Za-z0-9._-]+\.html$'),
  version text not null check (version ~ '^V[0-9]{1,2}$'),
  sha256 text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  sha512 text not null check (sha512 ~ '^[0-9a-f]{128}$'),
  approved text not null check (length(approved) between 10 and 300)
)
$s0014$;
      if ax_done < 14 then ax_done := 14; end if;
    end if;
  end if;
  -- step 15 of 97
  if not ax_stop and (ax_done < 15) then
    if ax_done < 15 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0015$create table if not exists public.package_footer290 (
  line_no int primary key check (line_no between 1 and 40),
  where_text text not null check (length(where_text) between 2 and 60),
  what_text text not null check (length(what_text) between 5 and 400 and what_text !~* 'http/2|http/1|websocket')
)
$s0015$;
      if ax_done < 15 then ax_done := 15; end if;
    end if;
  end if;
  -- step 16 of 97
  if not ax_stop and (ax_done < 16) then
    if ax_done < 16 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0016$create table if not exists public.package_area_tech290 (
  area text not null,
  line_no int not null references public.package_footer290(line_no),
  primary key (area, line_no)
)
$s0016$;
      if ax_done < 16 then ax_done := 16; end if;
    end if;
  end if;
  -- step 17 of 97
  if not ax_stop and (ax_done < 17) then
    if ax_done < 17 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0017$-- 1h) Support access: what support may ever ask for. THE BIGGEST LAW IS A RULE OF THE TABLE: message content is never allowed
create table if not exists public.support_scopes290 (
  scope text primary key check (scope in ('metadata', 'headers', 'content')),
  allowed boolean not null,
  minutes int not null check (minutes between 0 and 60),
  words text not null check (length(words) between 10 and 200),
  constraint support_content_never290 check (scope <> 'content' or (not allowed and minutes = 0)),
  constraint support_minutes290 check (allowed = (minutes > 0))
)
$s0017$;
      if ax_done < 17 then ax_done := 17; end if;
    end if;
  end if;
  -- step 18 of 97
  if not ax_stop and (ax_done < 18) then
    if ax_done < 18 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0018$-- 1i) the record of every change of the packages (append-only, chained SHA-256 AND SHA-512, with the hash of the whole package state after the change)
create table if not exists public.package_log290 (
  seq bigint primary key check (seq >= 1),
  at timestamptz not null,
  kind text not null check (kind in ('install', 'feature.add', 'feature.stage', 'feature.package', 'feature.words', 'limit.set')),
  subject text not null check (length(subject) between 1 and 120),
  word text not null check (length(word) between 10 and 400),
  detail jsonb not null check (jsonb_typeof(detail) = 'object' and octet_length(detail::text) <= 4096),
  state256 text not null check (state256 ~ '^[0-9a-f]{64}$'),
  state512 text not null check (state512 ~ '^[0-9a-f]{128}$'),
  prev256 text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  prev512 text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  line256 text not null unique check (line256 ~ '^[0-9a-f]{64}$'),
  line512 text not null unique check (line512 ~ '^[0-9a-f]{128}$')
)
$s0018$;
      if ax_done < 18 then ax_done := 18; end if;
    end if;
  end if;
  -- step 19 of 97
  if not ax_stop and (ax_done < 19) then
    if ax_done < 19 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0019$-- 1j) Support access receipts: one chain per company. asked, approved, denied, cancelled, revoked, looked. sig and mailed_at are set once by the engine
create table if not exists public.support_receipts290 (
  org_id uuid not null,
  seq bigint not null check (seq >= 1),
  at timestamptz not null,
  consent_id uuid not null,
  kind text not null check (kind in ('asked', 'approved', 'denied', 'cancelled', 'revoked', 'looked')),
  case_ref text not null check (case_ref ~ '^[A-Za-z0-9_-]{4,40}$'),
  scope text not null references public.support_scopes290(scope),
  until_at timestamptz,
  what text not null default '' check (what in ('', 'details', 'headers')),
  prev256 text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  prev512 text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  line256 text not null check (line256 ~ '^[0-9a-f]{64}$'),
  line512 text not null check (line512 ~ '^[0-9a-f]{128}$'),
  sig text check (sig is null or public.mail_trust_sig_shape273(sig)),
  mailed_at timestamptz,
  primary key (org_id, seq),
  constraint support_look_kind290 check ((kind = 'looked') = (what <> ''))
)
$s0019$;
      if ax_done < 19 then ax_done := 19; end if;
    end if;
  end if;
  -- step 20 of 97
  if not ax_stop and (ax_done < 20) then
    if ax_done < 20 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0020$create index if not exists support_receipts290_due on public.support_receipts290 (at) where kind = 'asked' and mailed_at is null
$s0020$;
      if ax_done < 20 then ax_done := 20; end if;
    end if;
  end if;
  -- step 21 of 97
  if not ax_stop and (ax_done < 21) then
    if ax_done < 21 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0021$-- 2) THE WALLS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- The switch alone is never enough: any session can set a switch, only the owner of the table can be the install or a door (28 Dec attack run, S8). Every door runs as the owner and is open to nobody.
create or replace function public.package_wall290() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  if tg_op <> 'TRUNCATE' and coalesce(current_setting('anexo.p290_door', true), '') = 'on'
     and pg_has_role(current_user, (select c.relowner from pg_class c where c.oid = tg_relid), 'MEMBER') then
    return case when tg_op = 'DELETE' then old else new end;
  end if;
  raise exception 'E290: % changes only through its door (% refused)', tg_table_name, tg_op using errcode = 'P0E90';
end $$
$s0021$;
      if ax_done < 21 then ax_done := 21; end if;
    end if;
  end if;
  -- step 22 of 97
  if not ax_stop and (ax_done < 22) then
    if ax_done < 22 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0022$create or replace function public.package_log_text290(l public.package_log290) returns text language sql immutable set search_path = pg_catalog, public as $$
  select concat_ws(E'\n', 'anexo-package-record-v1', l.seq, to_char(l.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US'), l.kind, l.subject, l.word, l.detail::text, l.state256, l.state512, l.prev256, l.prev512)
$$
$s0022$;
      if ax_done < 22 then ax_done := 22; end if;
    end if;
  end if;
  -- step 23 of 97
  if not ax_stop and (ax_done < 23) then
    if ax_done < 23 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0023$create or replace function public.package_log_wall290() returns trigger language plpgsql set search_path = pg_catalog, public as $$
declare p public.package_log290;
begin
  if tg_op <> 'INSERT' then raise exception 'E290: the package record is written once and never changed (% refused)', tg_op using errcode = 'P0E90'; end if;
  if coalesce(current_setting('anexo.p290_door', true), '') <> 'on' or not pg_has_role(current_user, (select c.relowner from pg_class c where c.oid = tg_relid), 'MEMBER') then
    raise exception 'E290: the package record is written only through a door' using errcode = 'P0E90';
  end if;
  select * into p from public.package_log290 order by seq desc limit 1;
  if new.seq <> coalesce(p.seq, 0) + 1 or new.prev256 <> coalesce(p.line256, repeat('0', 64)) or new.prev512 <> coalesce(p.line512, repeat('0', 128)) then
    raise exception 'E290: a record line must follow the line before it' using errcode = 'P0E90';
  end if;
  if new.line256 <> encode(sha256(convert_to(public.package_log_text290(new), 'UTF8')), 'hex') or new.line512 <> encode(sha512(convert_to(public.package_log_text290(new), 'UTF8')), 'hex') then
    raise exception 'E290: the hashes of the record line do not match the line' using errcode = 'P0E90';
  end if;
  return new;
end $$
$s0023$;
      if ax_done < 23 then ax_done := 23; end if;
    end if;
  end if;
  -- step 24 of 97
  if not ax_stop and (ax_done < 24) then
    if ax_done < 24 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0024$create or replace function public.support_receipt_text290(r public.support_receipts290) returns text language sql immutable set search_path = pg_catalog, public as $$
  select concat_ws(E'\n', 'anexo-support-access-v1', r.org_id, r.seq, to_char(r.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US'), r.consent_id, r.kind, r.case_ref, r.scope,
                   coalesce(to_char(r.until_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US'), '-'), coalesce(nullif(r.what, ''), '-'), r.prev256, r.prev512)
$$
$s0024$;
      if ax_done < 24 then ax_done := 24; end if;
    end if;
  end if;
  -- step 25 of 97
  if not ax_stop and (ax_done < 25) then
    if ax_done < 25 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0025$create or replace function public.support_receipt_wall290() returns trigger language plpgsql set search_path = pg_catalog, public as $$
declare p public.support_receipts290; was public.support_receipts290;
begin
  if tg_op in ('DELETE', 'TRUNCATE') then raise exception 'E290: a support access receipt is never removed (% refused)', tg_op using errcode = 'P0E90'; end if;
  if coalesce(current_setting('anexo.p290_support', true), '') <> 'on' or not pg_has_role(current_user, (select c.relowner from pg_class c where c.oid = tg_relid), 'MEMBER') then
    raise exception 'E290: a support access receipt is written only through its door' using errcode = 'P0E90';
  end if;
  if tg_op = 'UPDATE' then
    was := old; was.sig := new.sig; was.mailed_at := new.mailed_at;
    if was is distinct from new or (old.sig is not null and new.sig is distinct from old.sig) or (old.mailed_at is not null and new.mailed_at is distinct from old.mailed_at) then
      raise exception 'E290: a support access receipt never changes; its signature and its mail stamp are set once' using errcode = 'P0E90';
    end if;
    return new;
  end if;
  select * into p from public.support_receipts290 where org_id = new.org_id order by seq desc limit 1;
  if new.seq <> coalesce(p.seq, 0) + 1 or new.prev256 <> coalesce(p.line256, repeat('0', 64)) or new.prev512 <> coalesce(p.line512, repeat('0', 128))
     or new.line256 <> encode(sha256(convert_to(public.support_receipt_text290(new), 'UTF8')), 'hex') or new.line512 <> encode(sha512(convert_to(public.support_receipt_text290(new), 'UTF8')), 'hex')
     or new.sig is not null or new.mailed_at is not null then
    raise exception 'E290: a support access receipt must follow the one before it and carry its own hashes' using errcode = 'P0E90';
  end if;
  return new;
end $$
$s0025$;
      if ax_done < 25 then ax_done := 25; end if;
    end if;
  end if;
  -- step 26 of 97
  if not ax_stop and (ax_done < 26) then
    if ax_done < 26 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0026$do $w$ declare t text; f text; o text; begin
  foreach t in array array['package_ladder290', 'package_features290', 'package_cards290', 'package_prices290', 'package_limit_names290', 'package_limits290', 'package_demos290', 'package_footer290',
                           'package_area_tech290', 'support_scopes290', 'package_log290', 'support_receipts290'] loop
    f := case t when 'package_log290' then 'package_log_wall290' when 'support_receipts290' then 'support_receipt_wall290' else 'package_wall290' end;
    -- 30 Dec 2026: every structure command wakes the guards of the older files, so there are as few commands as possible (same walls, same rights)
    execute format('create or replace trigger wall290 before insert or update or delete on public.%I for each row execute function public.%I()', t, f);
    execute format('create or replace trigger wall_empty290 before truncate on public.%I for each statement execute function public.%I()', t, f);
    perform pg_temp.e290_ddl(format('alter table public.%I enable always trigger wall290, enable always trigger wall_empty290, enable row level security, force row level security', t));
    if exists (select 1 from pg_policy where polrelid = ('public.' || t)::regclass and polname = 'deny290') then execute format('drop policy deny290 on public.%I', t); end if;
    execute format('create policy deny290 on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t);
    -- forced row level security also binds the owner where the owner is not a superuser (his managed database), so the owner's doors need a policy of their own
    select pg_get_userbyid(relowner) into o from pg_class where oid = ('public.' || t)::regclass;
    if exists (select 1 from pg_policy where polrelid = ('public.' || t)::regclass and polname = 'owner290') then execute format('drop policy owner290 on public.%I', t); end if;
    execute format('create policy owner290 on public.%I for all to %I using (true) with check (true)', t, o);
  end loop;
end $w$
$s0026$;
      if ax_done < 26 then ax_done := 26; end if;
    end if;
  end if;
  -- step 27 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 27 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0027$-- 3) THE DATA: the cards, the price table and the demos, written by the generator from the real page code ----------------------------------------------------------------------------------------
create temp table if not exists pkg_seed_feature (feat text, area text, words text, from_plan text, soon boolean, slots text[], rest text)
$s0027$;
      if ax_done < 27 then ax_done := 27; end if;
    end if;
  end if;
  -- step 28 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 28 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0028$create temp table if not exists pkg_seed_card (plan text, pos int, kind text, feat text, shown text, screen text)
$s0028$;
      if ax_done < 28 then ax_done := 28; end if;
    end if;
  end if;
  -- step 29 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 29 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0029$create temp table if not exists pkg_seed_price (pos int, grp text, label text, basic text, pro text, business text, business_pro text, business_premium text, business_max text)
$s0029$;
      if ax_done < 29 then ax_done := 29; end if;
    end if;
  end if;
  -- step 30 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 30 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0030$create temp table if not exists pkg_seed_demo (plan text, file text, version text, sha256 text, sha512 text)
$s0030$;
      if ax_done < 30 then ax_done := 30; end if;
    end if;
  end if;
  -- step 31 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 31 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0031$truncate pkg_seed_feature, pkg_seed_card, pkg_seed_price, pkg_seed_demo
$s0031$;
      if ax_done < 31 then ax_done := 31; end if;
    end if;
  end if;
  -- step 32 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 32 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0032$-- SEED-BEGIN (made by docs/cursor-work/server/package-truth-seed.ts, never typed by hand)
insert into pkg_seed_feature (feat, area, words, from_plan, soon, slots, rest) values
  ('company.up_to_5_users_no_per_user', 'company', 'Up to 5 users — no per-user fees', 'basic', false, array['users'], null),
  ('company.every_app_below_is_included_no_charges', 'company', 'Every app below is included — no charges for any app, nothing extra to buy', 'basic', false, '{}'::text[], null),
  ('company.bring_your_own_company_domain_1_domain', 'company', 'Bring your own company domain (1 domain)', 'basic', false, array['domains'], 'Bring your own company domain'),
  ('storage.5_mailboxes_15gb_shared_storage', 'storage', '5 mailboxes, 15GB shared storage', 'basic', false, array['storage'], null),
  ('storage.250gb_monthly_transfer_for_the_whole_company', 'storage', '250GB monthly transfer for the whole company', 'basic', false, array['transfer'], null),
  ('mail.free_aliases_no_extra_seat', 'mail', 'Free aliases — no extra seat', 'basic', false, '{}'::text[], null),
  ('mail.email_attachments_up_to_25mb_undo_send', 'mail', 'Email attachments up to 25MB, undo send (30s)', 'basic', false, array['attachment'], 'Undo send (30s)'),
  ('mail.every_attachment_is_checked_for_viruses_before', 'mail', 'Every attachment is checked for viruses before it is stored', 'basic', false, '{}'::text[], null),
  ('company.contacts_and_thread_ownership', 'company', 'Contacts and thread ownership', 'basic', false, '{}'::text[], null),
  ('company.cmd_k_workspace_search', 'company', 'Cmd+K workspace search', 'basic', false, '{}'::text[], null),
  ('sign_in.passkey_sign_in_and_2_trusted_devices', 'sign_in', 'Passkey sign-in and 2 trusted devices', 'basic', false, array['devices'], 'Passkey sign-in'),
  ('company.one_click_data_export', 'company', 'One-click data export', 'basic', false, '{}'::text[], null),
  ('support.human_support_72h_response', 'support', 'Human support — 72h response', 'basic', false, array['support_hours'], null),
  ('calendar.month_week_day_and_agenda_views', 'calendar', 'Month, week, day and agenda views', 'basic', false, '{}'::text[], null),
  ('calendar.new_meetings_with_time_guests_place_and', 'calendar', 'New meetings with time, guests, place and repeat', 'basic', false, '{}'::text[], null),
  ('calendar.find_a_time_for_everyone', 'calendar', 'Find a time for everyone', 'basic', false, '{}'::text[], null),
  ('calendar.1_public_booking_link', 'calendar', '1 public booking link', 'basic', false, array['booking_links'], null),
  ('calendar.live_clock_world_clocks_globe_and_12h', 'calendar', 'Live clock, world clocks, globe and 12h / 24h', 'basic', false, '{}'::text[], null),
  ('calendar.import_and_export_and_see_your_google', 'calendar', 'Import and export, and see your Google and Outlook calendars', 'basic', false, '{}'::text[], null),
  ('calendar.guest_replies_and_resend_an_invite', 'calendar', 'Guest replies and resend an invite', 'basic', false, '{}'::text[], null),
  ('calendar.every_guest_s_own_local_time', 'calendar', 'Every guest''s own local time', 'basic', false, '{}'::text[], null),
  ('calendar.reminders_and_travel_time', 'calendar', 'Reminders and travel time', 'basic', false, '{}'::text[], null),
  ('company.up_to_20_users_no_per_user', 'company', 'Up to 20 users — no per-user fees', 'pro', false, array['users'], null),
  ('company.3_company_domains', 'company', '3 company domains', 'pro', false, array['domains'], null),
  ('storage.20_mailboxes_300gb_shared_storage', 'storage', '20 mailboxes, 300GB shared storage', 'pro', false, array['storage'], null),
  ('storage.1tb_monthly_transfer_for_the_whole_company', 'storage', '1TB monthly transfer for the whole company', 'pro', false, array['transfer'], null),
  ('mail.shared_inbox_with_collision_guard', 'mail', 'Shared inbox with collision guard', 'pro', false, '{}'::text[], null),
  ('mail.snooze_and_schedule_send', 'mail', 'Snooze & schedule send', 'pro', false, '{}'::text[], null),
  ('mail.email_templates', 'mail', 'Email templates', 'pro', false, '{}'::text[], null),
  ('work.boards_and_notes', 'work', 'Boards & notes', 'pro', false, '{}'::text[], null),
  ('work.tasks_and_thread_analytics', 'work', 'Tasks & thread analytics', 'pro', false, '{}'::text[], null),
  ('crm.crm_accounts_leads_and_pipeline', 'crm', 'CRM: accounts, leads and pipeline', 'pro', false, '{}'::text[], null),
  ('crm.crm_setup_your_own_pipeline_stages_5', 'crm', 'CRM setup: your own pipeline stages, 5 custom fields, duplicate merge', 'pro', false, '{}'::text[], null),
  ('crm.web_form_that_turns_visitors_into_leads', 'crm', 'Web form that turns visitors into leads', 'pro', false, '{}'::text[], null),
  ('mail.pre_send_scan_follow_up_reminders_and', 'mail', 'Pre-send scan, follow-up reminders and snippets', 'pro', false, '{}'::text[], null),
  ('mail.email_attachments_up_to_35mb', 'mail', 'Email attachments up to 35MB', 'pro', false, array['attachment'], null),
  ('sign_in.4_trusted_devices', 'sign_in', '4 trusted devices', 'pro', false, array['devices'], null),
  ('support.human_support_48h_response', 'support', 'Human support — 48h response', 'pro', false, array['support_hours'], null),
  ('calendar.2_public_booking_links', 'calendar', '2 public booking links', 'pro', false, array['booking_links'], null),
  ('calendar.availability_and_focus_time', 'calendar', 'Availability and focus time', 'pro', false, '{}'::text[], null),
  ('calendar.meeting_load_for_your_team', 'calendar', 'Meeting load for your team', 'pro', false, '{}'::text[], null),
  ('calendar.meeting_cost', 'calendar', 'Meeting cost', 'pro', false, '{}'::text[], null),
  ('calendar.overlap_matrix_for_team_time_zones', 'calendar', 'Overlap Matrix for team time zones', 'pro', false, '{}'::text[], null),
  ('calendar.files_and_an_aim_on_every_meeting', 'calendar', 'Files and an aim on every meeting', 'pro', false, '{}'::text[], null),
  ('company.up_to_60_users_no_per_user', 'company', 'Up to 60 users — no per-user fees', 'business', false, array['users'], null),
  ('storage.1_5tb_shared_storage_for_the_whole', 'storage', '1.5TB shared storage for the whole company', 'business', false, array['storage'], null),
  ('mail.email_attachments_up_to_45mb', 'mail', 'Email attachments up to 45MB', 'business', false, array['attachment'], null),
  ('storage.3tb_monthly_transfer_for_the_whole_company', 'storage', '3TB monthly transfer for the whole company', 'business', false, array['transfer'], null),
  ('sign_in.sign_in_with_your_company_address_too', 'sign_in', 'Sign in with your company address too, once your domain is verified', 'business', false, '{}'::text[], null),
  ('sign_in.your_team_signs_in_with_name_yourcompany', 'sign_in', 'Your team signs in with name@yourcompany.com or name@anexomail.com — same account', 'business', false, '{}'::text[], null),
  ('company.roles_and_departments', 'company', 'Roles & departments', 'business', false, '{}'::text[], null),
  ('company.policies_and_audit_ledger', 'company', 'Policies & audit ledger', 'business', false, '{}'::text[], null),
  ('company.one_click_access_revocation', 'company', 'One-click access revocation', 'business', false, '{}'::text[], null),
  ('company.native_integrations', 'company', 'Native integrations', 'business', false, '{}'::text[], null),
  ('work.promise_reminders_move_a_deadline_only_with', 'work', 'Promise reminders — move a deadline only with a written reason', 'business', false, '{}'::text[], null),
  ('work.up_to_200_open_tasks_promises_and', 'work', 'Up to 200 open tasks, promises and decisions', 'business', false, array['open_tasks'], null),
  ('storage.every_file_checked_for_viruses_on_our', 'storage', 'Every file checked for viruses on our own servers', 'business', false, '{}'::text[], null),
  ('sign_in.trusted_devices_with_one_click_remove', 'sign_in', 'Trusted devices with one-click remove', 'business', false, '{}'::text[], null),
  ('support.human_support_24h_response', 'support', 'Human support — 24h response', 'business', false, array['support_hours'], null),
  ('calendar.20_public_booking_links_and_up_to', 'calendar', '20 public booking links and up to 10 meeting rooms', 'business', false, array['booking_links'], null),
  ('calendar.meeting_rooms_and_resources_booked_with_the', 'calendar', 'Meeting rooms and resources, booked with the meeting', 'business', false, '{}'::text[], null),
  ('support.priority_support_included_resolved_anexomail_com', 'support', 'Priority Support included — resolved@anexomail.com', 'business', false, '{}'::text[], null),
  ('crm.full_crm_with_unlimited_contacts_and_companies', 'crm', 'Full CRM with unlimited contacts and companies', 'business', true, '{}'::text[], null),
  ('crm.360_contact_timeline_every_email_note_and', 'crm', '360° contact timeline — every email, note and call in one place', 'business', true, '{}'::text[], null),
  ('crm.visual_kanban_sales_pipeline_drag_deals_between', 'crm', 'Visual kanban sales pipeline — drag deals between stages', 'business', true, '{}'::text[], null),
  ('crm.up_to_5_custom_deal_stages_one', 'crm', 'Up to 5 custom deal stages, one pipeline', 'business', true, array['deal_stages','pipelines'], 'Your own deal stages'),
  ('crm.email_to_lead_conversion_every_inbound_email', 'crm', 'Email-to-lead conversion — every inbound email becomes a trackable lead', 'business', true, '{}'::text[], null),
  ('crm.lead_capture_web_forms_drag_and_drop', 'crm', 'Lead capture web forms — drag-and-drop builder, embed anywhere', 'business', true, '{}'::text[], null),
  ('crm.up_to_3_live_web_forms_at', 'crm', 'Up to 3 live web forms at a time', 'business', true, '{}'::text[], null),
  ('crm.contact_tags_and_custom_fields', 'crm', 'Contact tags and custom fields', 'business', true, '{}'::text[], null),
  ('crm.smart_segments_auto_updating_contact_lists_by', 'crm', 'Smart segments — auto-updating contact lists by tag or field', 'business', true, '{}'::text[], null),
  ('crm.deal_values_and_weighted_pipeline_total', 'crm', 'Deal values and weighted pipeline total', 'business', true, '{}'::text[], null),
  ('crm.follow_up_reminders_per_contact_and_per', 'crm', 'Follow-up reminders per contact and per deal', 'business', true, '{}'::text[], null),
  ('crm.notes_and_attachments_on_any_contact_or', 'crm', 'Notes and attachments on any contact or deal', 'business', true, '{}'::text[], null),
  ('crm.call_logging_with_outcome_tracking', 'crm', 'Call logging with outcome tracking', 'business', true, '{}'::text[], null),
  ('crm.team_activity_feed_who_did_what_when', 'crm', 'Team activity feed — who did what, when', 'business', true, '{}'::text[], null),
  ('crm.basic_dashboard_open_deals_won_deals_pipeline', 'crm', 'Basic dashboard — open deals, won deals, pipeline value', 'business', true, '{}'::text[], null),
  ('crm.user_roles_admin_manager_team_member', 'crm', 'User roles — admin, manager, team member', 'business', true, '{}'::text[], null),
  ('crm.search_across_contacts_deals_emails_and_notes', 'crm', 'Search across contacts, deals, emails and notes', 'business', true, '{}'::text[], null),
  ('crm.bulk_contact_import_csv_upload_in_seconds', 'crm', 'Bulk contact import — CSV upload in seconds', 'business', true, '{}'::text[], null),
  ('crm.duplicate_detection_on_import', 'crm', 'Duplicate detection on import', 'business', true, '{}'::text[], null),
  ('crm.email_open_tracking_on_crm_sent_messages', 'crm', 'Email open tracking on CRM-sent messages', 'business', true, '{}'::text[], null),
  ('crm.click_tracking_on_links_in_your_emails', 'crm', 'Click tracking on links in your emails', 'business', true, '{}'::text[], null),
  ('crm.calendar_view_of_follow_ups_and_reminders', 'crm', 'Calendar view of follow-ups and reminders', 'business', true, '{}'::text[], null),
  ('crm.mobile_friendly_full_crm_in_the_browser', 'crm', 'Mobile-friendly — full CRM in the browser on any phone', 'business', true, '{}'::text[], null),
  ('crm.daily_email_digest_of_your_pipeline_and', 'crm', 'Daily email digest of your pipeline and tasks', 'business', true, '{}'::text[], null),
  ('chat.anexochat_included_company_chat_for_your_whole', 'chat', 'ANEXOChat included — company chat for your whole team', 'business', true, array['chat_included'], null),
  ('chat.send_files_up_to_500mb_in_chat', 'chat', 'Send files up to 500MB in chat', 'business', true, array['chat_file'], null),
  ('chat.voice_notes_photos_video_and_documents_in', 'chat', 'Voice notes, photos, video and documents in chat', 'business', true, '{}'::text[], null),
  ('chat.reply_forward_edit_star_and_pin_messages', 'chat', 'Reply, forward, edit, star and pin messages', 'business', true, '{}'::text[], null),
  ('chat.delete_for_me_or_for_everyone', 'chat', 'Delete for me or for everyone', 'business', true, '{}'::text[], null),
  ('chat.report_a_message_person_file_or_conversation', 'chat', 'Report a message, person, file or conversation', 'business', true, '{}'::text[], null),
  ('chat.turn_a_message_into_a_task_promise', 'chat', 'Turn a message into a task, promise or decision', 'business', true, '{}'::text[], null),
  ('chat.video_calls_with_screen_share_up_to', 'chat', 'Video calls with screen share, up to 8 people', 'business', true, array['chat_call'], null),
  ('company.up_to_570_users_no_per_user', 'company', 'Up to 570 users — no per-user fees', 'business_pro', false, array['users'], null),
  ('storage.10tb_shared_storage_for_the_whole_company', 'storage', '10TB shared storage for the whole company', 'business_pro', false, array['storage'], null),
  ('mail.email_attachments_up_to_60mb', 'mail', 'Email attachments up to 60MB', 'business_pro', false, array['attachment'], null),
  ('storage.28_5tb_monthly_transfer_for_the_whole', 'storage', '28.5TB monthly transfer for the whole company', 'business_pro', false, array['transfer'], null),
  ('work.work_dependencies_nothing_closes_out_of_order', 'work', 'Work dependencies — nothing closes out of order', 'business_pro', false, '{}'::text[], null),
  ('work.a_task_closes_only_with_proof_it', 'work', 'A task closes only with proof it was done', 'business_pro', false, '{}'::text[], null),
  ('work.hand_over_a_promise_to_a_new', 'work', 'Hand over a promise to a new owner with a written reason', 'business_pro', false, '{}'::text[], null),
  ('work.warning_when_two_commitments_clash', 'work', 'Warning when two commitments clash', 'business_pro', false, '{}'::text[], null),
  ('work.up_to_5_000_open_tasks_promises', 'work', 'Up to 5,000 open tasks, promises and decisions', 'business_pro', false, array['open_tasks'], null),
  ('sign_in.device_block_appeals', 'sign_in', 'Device block appeals', 'business_pro', false, '{}'::text[], null),
  ('company.export_anytime_no_lock_in', 'company', 'Export anytime — no lock-in', 'business_pro', false, '{}'::text[], null),
  ('support.priority_human_support_12h_response', 'support', 'Priority human support — 12h response', 'business_pro', false, array['support_hours'], null),
  ('calendar.50_public_booking_links_and_up_to', 'calendar', '50 public booking links and up to 50 meeting rooms', 'business_pro', false, array['booking_links'], null),
  ('support.access', 'support', 'Support access only with your approval: support can only look at one case, for a short time, and every choice asks for your passkey', 'business_pro', false, '{}'::text[], null),
  ('crm.unlimited_deal_stages_and_up_to_3', 'crm', 'Unlimited deal stages and up to 3 pipelines', 'business_pro', true, array['deal_stages','pipelines'], null),
  ('crm.email_sequences_automated_drip_campaigns_on_a', 'crm', 'Email sequences — automated drip campaigns on a schedule', 'business_pro', true, '{}'::text[], null),
  ('crm.if_then_automation_builder_if_deal_idle', 'crm', 'IF/THEN automation builder — "if deal idle 7 days → alert manager"', 'business_pro', true, '{}'::text[], null),
  ('crm.up_to_50_automation_rules', 'crm', 'Up to 50 automation rules', 'business_pro', true, array['rules'], null),
  ('crm.shared_team_inbox_assign_incoming_emails_like', 'crm', 'Shared team inbox — assign incoming emails like tickets', 'business_pro', true, '{}'::text[], null),
  ('crm.round_robin_email_assignment_to_team_members', 'crm', 'Round-robin email assignment to team members', 'business_pro', true, '{}'::text[], null),
  ('crm.quote_and_proposal_builder_branded_linked_to', 'crm', 'Quote and proposal builder — branded, linked to the deal', 'business_pro', true, '{}'::text[], null),
  ('crm.built_in_e_signature_clients_sign_quotes', 'crm', 'Built-in e-signature — clients sign quotes with one click', 'business_pro', true, '{}'::text[], null),
  ('crm.quote_status_tracking_sent_viewed_signed_expired', 'crm', 'Quote status tracking — sent, viewed, signed, expired', 'business_pro', true, '{}'::text[], null),
  ('crm.quote_templates_library', 'crm', 'Quote templates library', 'business_pro', true, '{}'::text[], null),
  ('crm.internal_notes_and_mentions_on_any_deal', 'crm', 'Internal notes and @mentions on any deal', 'business_pro', true, '{}'::text[], null),
  ('crm.comments_thread_per_deal_team_discussion_without', 'crm', 'Comments thread per deal — team discussion without leaving the CRM', 'business_pro', true, '{}'::text[], null),
  ('crm.sales_leaderboard_calls_emails_deals_won_per', 'crm', 'Sales leaderboard — calls, emails, deals won per rep', 'business_pro', true, '{}'::text[], null),
  ('crm.advanced_filters_and_saved_views_on_the', 'crm', 'Advanced filters and saved views on the pipeline', 'business_pro', true, '{}'::text[], null),
  ('crm.deal_activity_timeline_with_full_history', 'crm', 'Deal activity timeline with full history', 'business_pro', true, '{}'::text[], null),
  ('crm.email_templates_with_merge_fields_name_company', 'crm', 'Email templates with merge fields — {{name}}, {{company}}', 'business_pro', true, '{}'::text[], null),
  ('crm.template_library_shared_across_the_team', 'crm', 'Template library shared across the team', 'business_pro', true, '{}'::text[], null),
  ('crm.bulk_email_send_to_segments', 'crm', 'Bulk email send to segments', 'business_pro', true, '{}'::text[], null),
  ('crm.web_form_analytics_views_submissions_conversion_rate', 'crm', 'Web form analytics — views, submissions, conversion rate', 'business_pro', true, '{}'::text[], null),
  ('crm.form_auto_responder_emails', 'crm', 'Form auto-responder emails', 'business_pro', true, '{}'::text[], null),
  ('crm.meeting_scheduler_link_clients_book_straight_into', 'crm', 'Meeting scheduler link — clients book straight into your calendar', 'business_pro', true, '{}'::text[], null),
  ('crm.post_call_note_form_with_structured_fields', 'crm', 'Post-call note form with structured fields', 'business_pro', true, '{}'::text[], null),
  ('crm.pipeline_conversion_report_where_deals_stall', 'crm', 'Pipeline conversion report — where deals stall', 'business_pro', true, '{}'::text[], null),
  ('crm.export_contacts_deals_and_reports_to_csv', 'crm', 'Export contacts, deals and reports to CSV', 'business_pro', true, '{}'::text[], null),
  ('crm.custom_pipeline_fields_per_pipeline', 'crm', 'Custom pipeline fields per pipeline', 'business_pro', true, '{}'::text[], null),
  ('crm.deal_assignment_rules_by_territory_or_source', 'crm', 'Deal assignment rules by territory or source', 'business_pro', true, '{}'::text[], null),
  ('crm.notifications_inbox_alerts_mentions_rule_triggers_in', 'crm', 'Notifications inbox — alerts, mentions, rule triggers in one place', 'business_pro', true, '{}'::text[], null),
  ('chat.anexochat_included_company_chat_for_your_whole_2', 'chat', 'ANEXOChat included — company chat for your whole company', 'business_pro', true, array['chat_included'], null),
  ('chat.send_files_and_videos_up_to_1', 'chat', 'Send files and videos up to 1.5GB in chat', 'business_pro', true, array['chat_file'], null),
  ('chat.large_uploads_carry_on_after_a_dropped', 'chat', 'Large uploads carry on after a dropped connection', 'business_pro', true, '{}'::text[], null),
  ('chat.company_wide_delete_for_everyone_with_an', 'chat', 'Company-wide delete for everyone, with an audit record', 'business_pro', true, '{}'::text[], null),
  ('chat.tamper_evident_conversation_record', 'chat', 'Tamper-evident conversation record', 'business_pro', true, '{}'::text[], null),
  ('chat.safety_review_of_reports', 'chat', 'Safety review of reports', 'business_pro', true, '{}'::text[], null),
  ('chat.8k_video_calls_up_to_40_people', 'chat', '8K video calls, up to 40 people', 'business_pro', true, array['chat_call'], null),
  ('chat.email_and_chat_in_one_thread', 'chat', 'Email and chat in one thread', 'business_pro', true, '{}'::text[], null),
  ('company.up_to_7_000_users_no_per', 'company', 'Up to 7,000 users — no per-user fees', 'business_premium', false, array['users'], null),
  ('mail.mailboxes_on_your_company_s_own_domain', 'mail', 'Mailboxes on your company''s own domain', 'business_premium', false, '{}'::text[], null),
  ('storage.70tb_shared_storage_for_the_whole_company', 'storage', '70TB shared storage for the whole company', 'business_premium', false, array['storage'], null),
  ('mail.email_attachments_up_to_100mb', 'mail', 'Email attachments up to 100MB', 'business_premium', false, array['attachment'], null),
  ('storage.350tb_monthly_transfer_for_the_whole_company', 'storage', '350TB monthly transfer for the whole company', 'business_premium', false, array['transfer'], null),
  ('mail_keys.post_quantum_mail_keys_for_your_mailboxes', 'mail_keys', 'Post-quantum mail keys for your mailboxes, with a key record you can check on your own device', 'business_premium', false, '{}'::text[], null),
  ('mail_keys.a_revoked_mail_key_stops_being_handed', 'mail_keys', 'A revoked mail key stops being handed out within 2 minutes', 'business_premium', false, array['key_revoke'], null),
  ('mail_keys.every_mail_key_you_upload_has_both', 'mail_keys', 'Every mail key you upload has both of its own signatures checked before it is accepted', 'business_premium', false, '{}'::text[], null),
  ('calendar.unlimited_public_booking_links_and_meeting_rooms', 'calendar', 'Unlimited public booking links and meeting rooms', 'business_premium', false, array['booking_links'], null),
  ('calendar.meeting_record_a_signed_receipt_for_every', 'calendar', 'Meeting record: a signed receipt for every change of a meeting, checked on your own device', 'business_premium', false, '{}'::text[], null),
  ('calendar.meeting_cost_for_the_whole_company_by', 'calendar', 'Meeting cost for the whole company, by department, with CSV export', 'business_premium', false, '{}'::text[], null),
  ('crm.unlimited_pipelines_stages_and_automation_rules', 'crm', 'Unlimited pipelines, stages and automation rules', 'business_premium', true, array['deal_stages','pipelines','rules'], null),
  ('crm.invoicing_create_and_send_invoices_straight_from', 'crm', 'Invoicing — create and send invoices straight from a deal', 'business_premium', true, '{}'::text[], null),
  ('crm.payment_collection_clients_pay_online_payment_auto', 'crm', 'Payment collection — clients pay online, payment auto-syncs to the deal', 'business_premium', true, '{}'::text[], null),
  ('crm.payment_status_tracking_paid_pending_overdue', 'crm', 'Payment status tracking — paid, pending, overdue', 'business_premium', true, '{}'::text[], null),
  ('crm.recurring_invoices_for_retainers_and_subscriptions', 'crm', 'Recurring invoices for retainers and subscriptions', 'business_premium', true, '{}'::text[], null),
  ('crm.client_portal_clients_sign_in_to_see', 'crm', 'Client portal — clients sign in to see their quotes, invoices and tickets', 'business_premium', true, '{}'::text[], null),
  ('crm.portal_branding_with_your_company_logo_and', 'crm', 'Portal branding with your company logo and colours', 'business_premium', true, '{}'::text[], null),
  ('crm.support_ticketing_built_into_the_same_contact', 'crm', 'Support ticketing built into the same contact record', 'business_premium', true, '{}'::text[], null),
  ('crm.manual_lead_scoring_assign_points_by_industry', 'crm', 'Manual lead scoring — assign points by industry, size, behaviour', 'business_premium', true, '{}'::text[], null),
  ('crm.rotating_lead_assignment_across_sales_teams', 'crm', 'Rotating lead assignment across sales teams', 'business_premium', true, '{}'::text[], null),
  ('crm.sla_timers_on_deals_and_tickets_breach', 'crm', 'SLA timers on deals and tickets — breach alerts before it''s too late', 'business_premium', true, '{}'::text[], null),
  ('crm.escalation_rules_auto_escalate_idle_deals_to', 'crm', 'Escalation rules — auto-escalate idle deals to management', 'business_premium', true, '{}'::text[], null),
  ('crm.custom_report_builder_drag_the_fields_you', 'crm', 'Custom report builder — drag the fields you want, save the report', 'business_premium', true, '{}'::text[], null),
  ('crm.scheduled_reports_management_gets_numbers_by_email', 'crm', 'Scheduled reports — management gets numbers by email every Monday', 'business_premium', true, '{}'::text[], null),
  ('crm.revenue_dashboard_mrr_win_rate_average_deal', 'crm', 'Revenue dashboard — MRR, win rate, average deal size', 'business_premium', true, '{}'::text[], null),
  ('crm.forecast_view_expected_revenue_by_month_per', 'crm', 'Forecast view — expected revenue by month, per team', 'business_premium', true, '{}'::text[], null),
  ('crm.api_access_connect_anexomail_to_any_tool', 'crm', 'API access — connect anexomail to any tool you use', 'business_premium', true, '{}'::text[], null),
  ('crm.events_fire_events_to_your_systems_on', 'crm', 'Events — fire events to your systems on deal stage changes', 'business_premium', true, '{}'::text[], null),
  ('crm.multi_team_management_with_separate_pipelines_per', 'crm', 'Multi-team management with separate pipelines per team', 'business_premium', true, '{}'::text[], null),
  ('crm.field_level_permissions_hide_sensitive_fields_by', 'crm', 'Field-level permissions — hide sensitive fields by role', 'business_premium', true, '{}'::text[], null),
  ('crm.custom_objects_track_anything_beyond_contacts_and', 'crm', 'Custom objects — track anything beyond contacts and deals', 'business_premium', true, '{}'::text[], null),
  ('crm.full_contact_deal_and_activity_export_api', 'crm', 'Full contact, deal and activity export API', 'business_premium', true, '{}'::text[], null),
  ('chat.anexochat_included_send_files_and_videos_up', 'chat', 'ANEXOChat included — send files and videos up to 4GB in chat', 'business_premium', true, array['chat_file','chat_included'], null),
  ('company.unlimited_users_no_per_user_fees', 'company', 'Unlimited users — no per-user fees', 'business_max', false, array['users'], null),
  ('storage.250tb_shared_storage_for_the_whole_company', 'storage', '250TB shared storage for the whole company', 'business_max', false, array['storage'], null),
  ('mail.email_attachments_up_to_250mb', 'mail', 'Email attachments up to 250MB', 'business_max', false, array['attachment'], null),
  ('storage.500tb_monthly_transfer_for_the_whole_company', 'storage', '500TB monthly transfer for the whole company', 'business_max', false, array['transfer'], null),
  ('mail_keys.a_revoked_mail_key_stops_being_handed_2', 'mail_keys', 'A revoked mail key stops being handed out within 30 seconds', 'business_max', false, array['key_revoke'], null),
  ('enterprise.single_sign_on_saml_oidc_with_your', 'enterprise', 'Single Sign-On — SAML / OIDC with your identity provider', 'business_max', true, '{}'::text[], null),
  ('enterprise.multi_domain_management_one_account_many_companies', 'enterprise', 'Multi-domain management — one account, many companies and domains', 'business_max', true, '{}'::text[], null),
  ('enterprise.dedicated_account_manager_for_your_company', 'enterprise', 'Dedicated account manager for your company', 'business_max', true, '{}'::text[], null),
  ('enterprise.dedicated_server_resources_isolated_performance_for_your', 'enterprise', 'Dedicated server resources — isolated performance for your account', 'business_max', true, '{}'::text[], null),
  ('enterprise.99_99_uptime_sla_with_service_credits', 'enterprise', '99.99% uptime SLA with service credits', 'business_max', true, '{}'::text[], null),
  ('enterprise.on_premise_or_private_cloud_deployment_option', 'enterprise', 'On-premise or private cloud deployment option', 'business_max', true, '{}'::text[], null),
  ('enterprise.full_audit_log_export_to_your_siem', 'enterprise', 'Full audit log export to your SIEM', 'business_max', true, '{}'::text[], null),
  ('enterprise.ip_allowlisting_access_only_from_your_office', 'enterprise', 'IP allowlisting — access only from your office networks', 'business_max', true, '{}'::text[], null),
  ('enterprise.custom_data_retention_policies_per_folder_and', 'enterprise', 'Custom data retention policies per folder and per mailbox', 'business_max', true, '{}'::text[], null),
  ('enterprise.legal_hold_lock_records_from_deletion_during', 'enterprise', 'Legal hold — lock records from deletion during disputes', 'business_max', true, '{}'::text[], null),
  ('enterprise.custom_security_review_and_compliance_documentation_pack', 'enterprise', 'Custom security review and compliance documentation pack', 'business_max', true, '{}'::text[], null),
  ('enterprise.white_glove_migration_we_import_your_existing', 'enterprise', 'White-glove migration — we import your existing CRM and mail history for you', 'business_max', true, '{}'::text[], null),
  ('enterprise.custom_training_sessions_for_your_team', 'enterprise', 'Custom training sessions for your team', 'business_max', true, '{}'::text[], null),
  ('enterprise.early_access_to_every_new_feature_before', 'enterprise', 'Early access to every new feature before public release', 'business_max', true, '{}'::text[], null),
  ('enterprise.feature_request_priority_your_roadmap_votes_count', 'enterprise', 'Feature request priority — your roadmap votes count first', 'business_max', true, '{}'::text[], null),
  ('enterprise.quarterly_business_review_with_our_team', 'enterprise', 'Quarterly business review with our team', 'business_max', true, '{}'::text[], null),
  ('enterprise.direct_engineering_support_line', 'enterprise', 'Direct engineering support line', 'business_max', true, '{}'::text[], null),
  ('chat.anexochat_included_send_files_and_videos_up_2', 'chat', 'ANEXOChat included — send files and videos up to 10GB in chat', 'business_max', true, array['chat_file','chat_included'], null)
$s0032$;
      if ax_done < 32 then ax_done := 32; end if;
    end if;
  end if;
  -- step 33 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 33 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0033$insert into pkg_seed_card (plan, pos, kind, feat, shown, screen) values
  ('basic', 1, 'feature', 'company.up_to_5_users_no_per_user', 'Up to 5 users — no per-user fees', 'org/mem'),
  ('basic', 2, 'feature', 'company.every_app_below_is_included_no_charges', 'Every app below is included — no charges for any app, nothing extra to buy', 'org/mem'),
  ('basic', 3, 'feature', 'company.bring_your_own_company_domain_1_domain', 'Bring your own company domain (1 domain)', 'dom/all'),
  ('basic', 4, 'feature', 'storage.5_mailboxes_15gb_shared_storage', '5 mailboxes, 15GB shared storage', 'org/mem'),
  ('basic', 5, 'feature', 'storage.250gb_monthly_transfer_for_the_whole_company', '250GB monthly transfer for the whole company', 'org/mem'),
  ('basic', 6, 'feature', 'mail.free_aliases_no_extra_seat', 'Free aliases — no extra seat', 'org/mem'),
  ('basic', 7, 'feature', 'mail.email_attachments_up_to_25mb_undo_send', 'Email attachments up to 25MB, undo send (30s)', 'mail/inbox'),
  ('basic', 8, 'feature', 'mail.every_attachment_is_checked_for_viruses_before', 'Every attachment is checked for viruses before it is stored', 'safe/file'),
  ('basic', 9, 'feature', 'company.contacts_and_thread_ownership', 'Contacts and thread ownership', 'people/list'),
  ('basic', 10, 'feature', 'company.cmd_k_workspace_search', 'Cmd+K workspace search', 'people/list'),
  ('basic', 11, 'feature', 'sign_in.passkey_sign_in_and_2_trusted_devices', 'Passkey sign-in and 2 trusted devices', 'safe/dev'),
  ('basic', 12, 'feature', 'company.one_click_data_export', 'One-click data export', 'org/out'),
  ('basic', 13, 'feature', 'support.human_support_72h_response', 'Human support — 72h response', 'org/help'),
  ('basic', 14, 'heading', null, '# Calendar', null),
  ('basic', 15, 'feature', 'calendar.month_week_day_and_agenda_views', 'Month, week, day and agenda views', 'cal/week'),
  ('basic', 16, 'feature', 'calendar.new_meetings_with_time_guests_place_and', 'New meetings with time, guests, place and repeat', 'cal/week'),
  ('basic', 17, 'feature', 'calendar.find_a_time_for_everyone', 'Find a time for everyone', 'cal/find'),
  ('basic', 18, 'feature', 'calendar.1_public_booking_link', '1 public booking link', 'cal/book'),
  ('basic', 19, 'feature', 'calendar.live_clock_world_clocks_globe_and_12h', 'Live clock, world clocks, globe and 12h / 24h', 'cal/clock'),
  ('basic', 20, 'feature', 'calendar.import_and_export_and_see_your_google', 'Import and export, and see your Google and Outlook calendars', 'org/int'),
  ('basic', 21, 'feature', 'calendar.guest_replies_and_resend_an_invite', 'Guest replies and resend an invite', 'cal/week'),
  ('basic', 22, 'feature', 'calendar.every_guest_s_own_local_time', 'Every guest''s own local time', 'cal/find'),
  ('basic', 23, 'feature', 'calendar.reminders_and_travel_time', 'Reminders and travel time', 'cal/week'),
  ('pro', 1, 'inherit', null, 'Everything in Basic', 'org/mem'),
  ('pro', 2, 'feature', 'company.up_to_20_users_no_per_user', 'Up to 20 users — no per-user fees', 'org/mem'),
  ('pro', 3, 'feature', 'company.every_app_below_is_included_no_charges', 'Every app below is included — no charges for any app, nothing extra to buy', 'org/mem'),
  ('pro', 4, 'feature', 'company.3_company_domains', '3 company domains', 'dom/all'),
  ('pro', 5, 'feature', 'storage.20_mailboxes_300gb_shared_storage', '20 mailboxes, 300GB shared storage', 'org/mem'),
  ('pro', 6, 'feature', 'storage.1tb_monthly_transfer_for_the_whole_company', '1TB monthly transfer for the whole company', 'org/mem'),
  ('pro', 7, 'feature', 'mail.shared_inbox_with_collision_guard', 'Shared inbox with collision guard', 'mail/team'),
  ('pro', 8, 'feature', 'mail.snooze_and_schedule_send', 'Snooze & schedule send', 'mail/later'),
  ('pro', 9, 'feature', 'mail.email_templates', 'Email templates', 'mail/tpl'),
  ('pro', 10, 'feature', 'work.boards_and_notes', 'Boards & notes', 'work/board'),
  ('pro', 11, 'feature', 'work.tasks_and_thread_analytics', 'Tasks & thread analytics', 'an/over'),
  ('pro', 12, 'feature', 'crm.crm_accounts_leads_and_pipeline', 'CRM: accounts, leads and pipeline', 'crm/pipe'),
  ('pro', 13, 'feature', 'crm.crm_setup_your_own_pipeline_stages_5', 'CRM setup: your own pipeline stages, 5 custom fields, duplicate merge', 'people/tag'),
  ('pro', 14, 'feature', 'crm.web_form_that_turns_visitors_into_leads', 'Web form that turns visitors into leads', 'crm/form'),
  ('pro', 15, 'feature', 'mail.pre_send_scan_follow_up_reminders_and', 'Pre-send scan, follow-up reminders and snippets', 'mail/tpl'),
  ('pro', 16, 'feature', 'mail.email_attachments_up_to_35mb', 'Email attachments up to 35MB', 'mail/inbox'),
  ('pro', 17, 'feature', 'mail.every_attachment_is_checked_for_viruses_before', 'Every attachment is checked for viruses before it is stored', 'safe/file'),
  ('pro', 18, 'feature', 'sign_in.4_trusted_devices', '4 trusted devices', 'safe/dev'),
  ('pro', 19, 'feature', 'support.human_support_48h_response', 'Human support — 48h response', 'org/help'),
  ('pro', 20, 'heading', null, '# Calendar', null),
  ('pro', 21, 'inherit', null, 'Everything in the Basic calendar', 'cal/week'),
  ('pro', 22, 'feature', 'calendar.2_public_booking_links', '2 public booking links', 'cal/book'),
  ('pro', 23, 'feature', 'calendar.availability_and_focus_time', 'Availability and focus time', 'cal/find'),
  ('pro', 24, 'feature', 'calendar.meeting_load_for_your_team', 'Meeting load for your team', 'cal/load'),
  ('pro', 25, 'feature', 'calendar.meeting_cost', 'Meeting cost', 'cal/load'),
  ('pro', 26, 'feature', 'calendar.overlap_matrix_for_team_time_zones', 'Overlap Matrix for team time zones', 'cal/find'),
  ('pro', 27, 'feature', 'calendar.files_and_an_aim_on_every_meeting', 'Files and an aim on every meeting', 'cal/week'),
  ('business', 1, 'inherit', null, 'Everything in Basic + Pro', 'org/mem'),
  ('business', 2, 'feature', 'company.up_to_60_users_no_per_user', 'Up to 60 users — no per-user fees', 'org/mem'),
  ('business', 3, 'feature', 'storage.1_5tb_shared_storage_for_the_whole', '1.5TB shared storage for the whole company', 'org/mem'),
  ('business', 4, 'feature', 'mail.email_attachments_up_to_45mb', 'Email attachments up to 45MB', 'mail/inbox'),
  ('business', 5, 'feature', 'mail.every_attachment_is_checked_for_viruses_before', 'Every attachment is checked for viruses before it is stored', 'safe/file'),
  ('business', 6, 'feature', 'storage.3tb_monthly_transfer_for_the_whole_company', '3TB monthly transfer for the whole company', 'org/mem'),
  ('business', 7, 'feature', 'sign_in.sign_in_with_your_company_address_too', 'Sign in with your company address too, once your domain is verified', 'dom/sign'),
  ('business', 8, 'feature', 'sign_in.your_team_signs_in_with_name_yourcompany', 'Your team signs in with name@yourcompany.com or name@anexomail.com — same account', 'dom/sign'),
  ('business', 9, 'feature', 'company.roles_and_departments', 'Roles & departments', 'org/role'),
  ('business', 10, 'feature', 'company.policies_and_audit_ledger', 'Policies & audit ledger', 'org/rule'),
  ('business', 11, 'feature', 'company.one_click_access_revocation', 'One-click access revocation', 'org/mem'),
  ('business', 12, 'feature', 'company.one_click_data_export', 'One-click data export', 'org/out'),
  ('business', 13, 'feature', 'company.native_integrations', 'Native integrations', 'org/int'),
  ('business', 14, 'feature', 'work.promise_reminders_move_a_deadline_only_with', 'Promise reminders — move a deadline only with a written reason', 'work/prom'),
  ('business', 15, 'feature', 'work.up_to_200_open_tasks_promises_and', 'Up to 200 open tasks, promises and decisions', 'work/prom'),
  ('business', 16, 'feature', 'storage.every_file_checked_for_viruses_on_our', 'Every file checked for viruses on our own servers', 'safe/file'),
  ('business', 17, 'feature', 'sign_in.trusted_devices_with_one_click_remove', 'Trusted devices with one-click remove', 'safe/dev'),
  ('business', 18, 'feature', 'support.human_support_24h_response', 'Human support — 24h response', 'org/help'),
  ('business', 19, 'heading', null, '# Calendar', null),
  ('business', 20, 'inherit', null, 'Everything in the Pro calendar', 'cal/week'),
  ('business', 21, 'feature', 'calendar.20_public_booking_links_and_up_to', '20 public booking links and up to 10 meeting rooms', 'cal/book'),
  ('business', 22, 'feature', 'calendar.meeting_rooms_and_resources_booked_with_the', 'Meeting rooms and resources, booked with the meeting', 'cal/room'),
  ('business', 23, 'feature', 'support.priority_support_included_resolved_anexomail_com', 'Priority Support included — resolved@anexomail.com', 'org/help'),
  ('business', 24, 'heading', null, '#~ CRM', null),
  ('business', 25, 'feature', 'crm.full_crm_with_unlimited_contacts_and_companies', '~ Full CRM with unlimited contacts and companies', 'people/list'),
  ('business', 26, 'feature', 'crm.360_contact_timeline_every_email_note_and', '~ 360° contact timeline — every email, note and call in one place', 'people/line'),
  ('business', 27, 'feature', 'crm.visual_kanban_sales_pipeline_drag_deals_between', '~ Visual kanban sales pipeline — drag deals between stages', 'crm/pipe'),
  ('business', 28, 'feature', 'crm.up_to_5_custom_deal_stages_one', '~ Up to 5 custom deal stages, one pipeline', 'crm/pipe'),
  ('business', 29, 'feature', 'crm.email_to_lead_conversion_every_inbound_email', '~ Email-to-lead conversion — every inbound email becomes a trackable lead', 'crm/lead'),
  ('business', 30, 'feature', 'crm.lead_capture_web_forms_drag_and_drop', '~ Lead capture web forms — drag-and-drop builder, embed anywhere', 'crm/form'),
  ('business', 31, 'feature', 'crm.up_to_3_live_web_forms_at', '~ Up to 3 live web forms at a time', 'crm/form'),
  ('business', 32, 'feature', 'crm.contact_tags_and_custom_fields', '~ Contact tags and custom fields', 'people/tag'),
  ('business', 33, 'feature', 'crm.smart_segments_auto_updating_contact_lists_by', '~ Smart segments — auto-updating contact lists by tag or field', 'people/seg'),
  ('business', 34, 'feature', 'crm.deal_values_and_weighted_pipeline_total', '~ Deal values and weighted pipeline total', 'dash/money'),
  ('business', 35, 'feature', 'crm.follow_up_reminders_per_contact_and_per', '~ Follow-up reminders per contact and per deal', 'cal/fu'),
  ('business', 36, 'feature', 'crm.notes_and_attachments_on_any_contact_or', '~ Notes and attachments on any contact or deal', 'people/line'),
  ('business', 37, 'feature', 'crm.call_logging_with_outcome_tracking', '~ Call logging with outcome tracking', 'crm/call'),
  ('business', 38, 'feature', 'crm.team_activity_feed_who_did_what_when', '~ Team activity feed — who did what, when', 'dash/feed'),
  ('business', 39, 'feature', 'crm.basic_dashboard_open_deals_won_deals_pipeline', '~ Basic dashboard — open deals, won deals, pipeline value', 'dash/money'),
  ('business', 40, 'feature', 'crm.user_roles_admin_manager_team_member', '~ User roles — admin, manager, team member', 'org/role'),
  ('business', 41, 'feature', 'crm.search_across_contacts_deals_emails_and_notes', '~ Search across contacts, deals, emails and notes', 'people/list'),
  ('business', 42, 'feature', 'crm.bulk_contact_import_csv_upload_in_seconds', '~ Bulk contact import — CSV upload in seconds', 'people/imp'),
  ('business', 43, 'feature', 'crm.duplicate_detection_on_import', '~ Duplicate detection on import', 'people/imp'),
  ('business', 44, 'feature', 'crm.email_open_tracking_on_crm_sent_messages', '~ Email open tracking on CRM-sent messages', 'mail/sent'),
  ('business', 45, 'feature', 'crm.click_tracking_on_links_in_your_emails', '~ Click tracking on links in your emails', 'mail/sent'),
  ('business', 46, 'feature', 'crm.calendar_view_of_follow_ups_and_reminders', '~ Calendar view of follow-ups and reminders', 'cal/week'),
  ('business', 47, 'feature', 'crm.mobile_friendly_full_crm_in_the_browser', '~ Mobile-friendly — full CRM in the browser on any phone', 'crm/pipe'),
  ('business', 48, 'feature', 'crm.daily_email_digest_of_your_pipeline_and', '~ Daily email digest of your pipeline and tasks', 'an/day'),
  ('business', 49, 'heading', null, '#~ ANEXOChat', null),
  ('business', 50, 'feature', 'chat.anexochat_included_company_chat_for_your_whole', '~ ANEXOChat included — company chat for your whole team', null),
  ('business', 51, 'feature', 'chat.send_files_up_to_500mb_in_chat', '~ Send files up to 500MB in chat', null),
  ('business', 52, 'feature', 'chat.voice_notes_photos_video_and_documents_in', '~ Voice notes, photos, video and documents in chat', null),
  ('business', 53, 'feature', 'chat.reply_forward_edit_star_and_pin_messages', '~ Reply, forward, edit, star and pin messages', null),
  ('business', 54, 'feature', 'chat.delete_for_me_or_for_everyone', '~ Delete for me or for everyone', null),
  ('business', 55, 'feature', 'chat.report_a_message_person_file_or_conversation', '~ Report a message, person, file or conversation', null),
  ('business', 56, 'feature', 'chat.turn_a_message_into_a_task_promise', '~ Turn a message into a task, promise or decision', null),
  ('business', 57, 'feature', 'chat.video_calls_with_screen_share_up_to', '~ Video calls with screen share, up to 8 people', null),
  ('business_pro', 1, 'inherit', null, 'Everything in Basic + Pro + Business', 'org/mem'),
  ('business_pro', 2, 'feature', 'company.up_to_570_users_no_per_user', 'Up to 570 users — no per-user fees', 'org/mem'),
  ('business_pro', 3, 'feature', 'storage.10tb_shared_storage_for_the_whole_company', '10TB shared storage for the whole company', 'org/mem'),
  ('business_pro', 4, 'feature', 'mail.email_attachments_up_to_60mb', 'Email attachments up to 60MB', 'mail/inbox'),
  ('business_pro', 5, 'feature', 'mail.every_attachment_is_checked_for_viruses_before', 'Every attachment is checked for viruses before it is stored', 'safe/file'),
  ('business_pro', 6, 'feature', 'storage.28_5tb_monthly_transfer_for_the_whole', '28.5TB monthly transfer for the whole company', 'org/mem'),
  ('business_pro', 7, 'feature', 'sign_in.sign_in_with_your_company_address_too', 'Sign in with your company address too, once your domain is verified', 'dom/sign'),
  ('business_pro', 8, 'feature', 'sign_in.your_team_signs_in_with_name_yourcompany', 'Your team signs in with name@yourcompany.com or name@anexomail.com — same account', 'dom/sign'),
  ('business_pro', 9, 'feature', 'work.work_dependencies_nothing_closes_out_of_order', 'Work dependencies — nothing closes out of order', 'work/chain'),
  ('business_pro', 10, 'feature', 'work.a_task_closes_only_with_proof_it', 'A task closes only with proof it was done', 'work/task'),
  ('business_pro', 11, 'feature', 'work.hand_over_a_promise_to_a_new', 'Hand over a promise to a new owner with a written reason', 'work/hand'),
  ('business_pro', 12, 'feature', 'work.warning_when_two_commitments_clash', 'Warning when two commitments clash', 'work/chain'),
  ('business_pro', 13, 'feature', 'work.up_to_5_000_open_tasks_promises', 'Up to 5,000 open tasks, promises and decisions', 'work/prom'),
  ('business_pro', 14, 'feature', 'sign_in.device_block_appeals', 'Device block appeals', 'safe/app'),
  ('business_pro', 15, 'feature', 'company.export_anytime_no_lock_in', 'Export anytime — no lock-in', 'org/out'),
  ('business_pro', 16, 'feature', 'support.priority_human_support_12h_response', 'Priority human support — 12h response', 'org/help'),
  ('business_pro', 17, 'heading', null, '# Calendar', null),
  ('business_pro', 18, 'inherit', null, 'Everything in the Business calendar', 'cal/week'),
  ('business_pro', 19, 'feature', 'calendar.50_public_booking_links_and_up_to', '50 public booking links and up to 50 meeting rooms', 'cal/book'),
  ('business_pro', 20, 'feature', 'support.priority_support_included_resolved_anexomail_com', 'Priority Support included — resolved@anexomail.com', 'org/help'),
  ('business_pro', 21, 'feature', 'support.access', 'Support access only with your approval: support can only look at one case, for a short time, and every choice asks for your passkey', 'org/sup'),
  ('business_pro', 22, 'heading', null, '#~ CRM and sales', null),
  ('business_pro', 23, 'feature', 'crm.unlimited_deal_stages_and_up_to_3', '~ Unlimited deal stages and up to 3 pipelines', 'crm/pipe'),
  ('business_pro', 24, 'feature', 'crm.email_sequences_automated_drip_campaigns_on_a', '~ Email sequences — automated drip campaigns on a schedule', 'crm/seq'),
  ('business_pro', 25, 'feature', 'crm.if_then_automation_builder_if_deal_idle', '~ IF/THEN automation builder — "if deal idle 7 days → alert manager"', 'crm/auto'),
  ('business_pro', 26, 'feature', 'crm.up_to_50_automation_rules', '~ Up to 50 automation rules', 'crm/auto'),
  ('business_pro', 27, 'feature', 'crm.shared_team_inbox_assign_incoming_emails_like', '~ Shared team inbox — assign incoming emails like tickets', 'mail/team'),
  ('business_pro', 28, 'feature', 'crm.round_robin_email_assignment_to_team_members', '~ Round-robin email assignment to team members', 'mail/team'),
  ('business_pro', 29, 'feature', 'crm.quote_and_proposal_builder_branded_linked_to', '~ Quote and proposal builder — branded, linked to the deal', 'crm/quote'),
  ('business_pro', 30, 'feature', 'crm.built_in_e_signature_clients_sign_quotes', '~ Built-in e-signature — clients sign quotes with one click', 'crm/quote'),
  ('business_pro', 31, 'feature', 'crm.quote_status_tracking_sent_viewed_signed_expired', '~ Quote status tracking — sent, viewed, signed, expired', 'crm/quote'),
  ('business_pro', 32, 'feature', 'crm.quote_templates_library', '~ Quote templates library', 'crm/quote'),
  ('business_pro', 33, 'feature', 'crm.internal_notes_and_mentions_on_any_deal', '~ Internal notes and @mentions on any deal', 'crm/pipe'),
  ('business_pro', 34, 'feature', 'crm.comments_thread_per_deal_team_discussion_without', '~ Comments thread per deal — team discussion without leaving the CRM', 'crm/pipe'),
  ('business_pro', 35, 'feature', 'crm.sales_leaderboard_calls_emails_deals_won_per', '~ Sales leaderboard — calls, emails, deals won per rep', 'an/lead'),
  ('business_pro', 36, 'feature', 'crm.advanced_filters_and_saved_views_on_the', '~ Advanced filters and saved views on the pipeline', 'crm/pipe'),
  ('business_pro', 37, 'feature', 'crm.deal_activity_timeline_with_full_history', '~ Deal activity timeline with full history', 'people/line'),
  ('business_pro', 38, 'feature', 'crm.email_templates_with_merge_fields_name_company', '~ Email templates with merge fields — {{name}}, {{company}}', 'mail/tpl'),
  ('business_pro', 39, 'feature', 'crm.template_library_shared_across_the_team', '~ Template library shared across the team', 'mail/tpl'),
  ('business_pro', 40, 'feature', 'crm.bulk_email_send_to_segments', '~ Bulk email send to segments', 'crm/camp'),
  ('business_pro', 41, 'feature', 'crm.web_form_analytics_views_submissions_conversion_rate', '~ Web form analytics — views, submissions, conversion rate', 'crm/form'),
  ('business_pro', 42, 'feature', 'crm.form_auto_responder_emails', '~ Form auto-responder emails', 'crm/form'),
  ('business_pro', 43, 'feature', 'crm.meeting_scheduler_link_clients_book_straight_into', '~ Meeting scheduler link — clients book straight into your calendar', 'cal/book'),
  ('business_pro', 44, 'feature', 'crm.post_call_note_form_with_structured_fields', '~ Post-call note form with structured fields', 'crm/call'),
  ('business_pro', 45, 'feature', 'crm.pipeline_conversion_report_where_deals_stall', '~ Pipeline conversion report — where deals stall', 'an/stall'),
  ('business_pro', 46, 'feature', 'crm.export_contacts_deals_and_reports_to_csv', '~ Export contacts, deals and reports to CSV', 'an/exp'),
  ('business_pro', 47, 'feature', 'crm.custom_pipeline_fields_per_pipeline', '~ Custom pipeline fields per pipeline', 'people/tag'),
  ('business_pro', 48, 'feature', 'crm.deal_assignment_rules_by_territory_or_source', '~ Deal assignment rules by territory or source', 'crm/who'),
  ('business_pro', 49, 'feature', 'crm.notifications_inbox_alerts_mentions_rule_triggers_in', '~ Notifications inbox — alerts, mentions, rule triggers in one place', 'dash/bell'),
  ('business_pro', 50, 'heading', null, '#~ ANEXOChat', null),
  ('business_pro', 51, 'feature', 'chat.anexochat_included_company_chat_for_your_whole_2', '~ ANEXOChat included — company chat for your whole company', null),
  ('business_pro', 52, 'feature', 'chat.send_files_and_videos_up_to_1', '~ Send files and videos up to 1.5GB in chat', null),
  ('business_pro', 53, 'feature', 'chat.large_uploads_carry_on_after_a_dropped', '~ Large uploads carry on after a dropped connection', null),
  ('business_pro', 54, 'feature', 'chat.company_wide_delete_for_everyone_with_an', '~ Company-wide delete for everyone, with an audit record', null),
  ('business_pro', 55, 'feature', 'chat.tamper_evident_conversation_record', '~ Tamper-evident conversation record', null),
  ('business_pro', 56, 'feature', 'chat.safety_review_of_reports', '~ Safety review of reports', null),
  ('business_pro', 57, 'feature', 'chat.8k_video_calls_up_to_40_people', '~ 8K video calls, up to 40 people', null),
  ('business_pro', 58, 'feature', 'chat.email_and_chat_in_one_thread', '~ Email and chat in one thread', null),
  ('business_premium', 1, 'inherit', null, 'Everything in Basic + Pro + Business + Business Pro', 'org/mem'),
  ('business_premium', 2, 'feature', 'company.up_to_7_000_users_no_per', 'Up to 7,000 users — no per-user fees', 'org/mem'),
  ('business_premium', 3, 'feature', 'mail.mailboxes_on_your_company_s_own_domain', 'Mailboxes on your company''s own domain', 'dom/sign'),
  ('business_premium', 4, 'feature', 'storage.70tb_shared_storage_for_the_whole_company', '70TB shared storage for the whole company', 'org/mem'),
  ('business_premium', 5, 'feature', 'mail.email_attachments_up_to_100mb', 'Email attachments up to 100MB', 'mail/inbox'),
  ('business_premium', 6, 'feature', 'mail.every_attachment_is_checked_for_viruses_before', 'Every attachment is checked for viruses before it is stored', 'safe/file'),
  ('business_premium', 7, 'feature', 'storage.350tb_monthly_transfer_for_the_whole_company', '350TB monthly transfer for the whole company', 'org/mem'),
  ('business_premium', 8, 'feature', 'mail_keys.post_quantum_mail_keys_for_your_mailboxes', 'Post-quantum mail keys for your mailboxes, with a key record you can check on your own device', 'mail/key'),
  ('business_premium', 9, 'feature', 'mail_keys.a_revoked_mail_key_stops_being_handed', 'A revoked mail key stops being handed out within 2 minutes', 'mail/key'),
  ('business_premium', 10, 'feature', 'mail_keys.every_mail_key_you_upload_has_both', 'Every mail key you upload has both of its own signatures checked before it is accepted', 'mail/key'),
  ('business_premium', 11, 'feature', 'sign_in.sign_in_with_your_company_address_too', 'Sign in with your company address too, once your domain is verified', 'dom/sign'),
  ('business_premium', 12, 'feature', 'sign_in.your_team_signs_in_with_name_yourcompany', 'Your team signs in with name@yourcompany.com or name@anexomail.com — same account', 'dom/sign'),
  ('business_premium', 13, 'feature', 'support.priority_human_support_12h_response', 'Priority human support — 12h response', 'org/help'),
  ('business_premium', 14, 'heading', null, '# Calendar', null),
  ('business_premium', 15, 'inherit', null, 'Everything in the Business Pro calendar', 'cal/week'),
  ('business_premium', 16, 'feature', 'calendar.unlimited_public_booking_links_and_meeting_rooms', 'Unlimited public booking links and meeting rooms', 'cal/book'),
  ('business_premium', 17, 'feature', 'calendar.meeting_record_a_signed_receipt_for_every', 'Meeting record: a signed receipt for every change of a meeting, checked on your own device', 'cal/recd'),
  ('business_premium', 18, 'feature', 'calendar.meeting_cost_for_the_whole_company_by', 'Meeting cost for the whole company, by department, with CSV export', 'cal/load'),
  ('business_premium', 19, 'feature', 'support.priority_support_included_resolved_anexomail_com', 'Priority Support included — resolved@anexomail.com', 'org/help'),
  ('business_premium', 20, 'feature', 'support.access', 'Support access only with your approval: support can only look at one case, for a short time, and every choice asks for your passkey', 'org/sup'),
  ('business_premium', 21, 'heading', null, '#~ CRM, billing and customer portal', null),
  ('business_premium', 22, 'feature', 'crm.unlimited_pipelines_stages_and_automation_rules', '~ Unlimited pipelines, stages and automation rules', 'crm/pipe'),
  ('business_premium', 23, 'feature', 'crm.invoicing_create_and_send_invoices_straight_from', '~ Invoicing — create and send invoices straight from a deal', 'bill/inv'),
  ('business_premium', 24, 'feature', 'crm.payment_collection_clients_pay_online_payment_auto', '~ Payment collection — clients pay online, payment auto-syncs to the deal', 'bill/pay'),
  ('business_premium', 25, 'feature', 'crm.payment_status_tracking_paid_pending_overdue', '~ Payment status tracking — paid, pending, overdue', 'bill/pay'),
  ('business_premium', 26, 'feature', 'crm.recurring_invoices_for_retainers_and_subscriptions', '~ Recurring invoices for retainers and subscriptions', 'bill/rep'),
  ('business_premium', 27, 'feature', 'crm.client_portal_clients_sign_in_to_see', '~ Client portal — clients sign in to see their quotes, invoices and tickets', 'bill/portal'),
  ('business_premium', 28, 'feature', 'crm.portal_branding_with_your_company_logo_and', '~ Portal branding with your company logo and colours', 'bill/brand'),
  ('business_premium', 29, 'feature', 'crm.support_ticketing_built_into_the_same_contact', '~ Support ticketing built into the same contact record', 'bill/tick'),
  ('business_premium', 30, 'feature', 'crm.manual_lead_scoring_assign_points_by_industry', '~ Manual lead scoring — assign points by industry, size, behaviour', 'people/score'),
  ('business_premium', 31, 'feature', 'crm.rotating_lead_assignment_across_sales_teams', '~ Rotating lead assignment across sales teams', 'crm/who'),
  ('business_premium', 32, 'feature', 'crm.sla_timers_on_deals_and_tickets_breach', '~ SLA timers on deals and tickets — breach alerts before it''s too late', 'crm/sla'),
  ('business_premium', 33, 'feature', 'crm.escalation_rules_auto_escalate_idle_deals_to', '~ Escalation rules — auto-escalate idle deals to management', 'crm/sla'),
  ('business_premium', 34, 'feature', 'crm.custom_report_builder_drag_the_fields_you', '~ Custom report builder — drag the fields you want, save the report', 'an/rep'),
  ('business_premium', 35, 'feature', 'crm.scheduled_reports_management_gets_numbers_by_email', '~ Scheduled reports — management gets numbers by email every Monday', 'an/sched'),
  ('business_premium', 36, 'feature', 'crm.revenue_dashboard_mrr_win_rate_average_deal', '~ Revenue dashboard — MRR, win rate, average deal size', 'dash/money'),
  ('business_premium', 37, 'feature', 'crm.forecast_view_expected_revenue_by_month_per', '~ Forecast view — expected revenue by month, per team', 'dash/fore'),
  ('business_premium', 38, 'feature', 'crm.api_access_connect_anexomail_to_any_tool', '~ API access — connect anexomail to any tool you use', 'org/api'),
  ('business_premium', 39, 'feature', 'crm.events_fire_events_to_your_systems_on', '~ Events — fire events to your systems on deal stage changes', 'org/api'),
  ('business_premium', 40, 'feature', 'crm.multi_team_management_with_separate_pipelines_per', '~ Multi-team management with separate pipelines per team', 'crm/teams'),
  ('business_premium', 41, 'feature', 'crm.field_level_permissions_hide_sensitive_fields_by', '~ Field-level permissions — hide sensitive fields by role', 'org/field'),
  ('business_premium', 42, 'feature', 'crm.custom_objects_track_anything_beyond_contacts_and', '~ Custom objects — track anything beyond contacts and deals', 'people/obj'),
  ('business_premium', 43, 'feature', 'crm.full_contact_deal_and_activity_export_api', '~ Full contact, deal and activity export API', 'an/exp'),
  ('business_premium', 44, 'heading', null, '#~ ANEXOChat', null),
  ('business_premium', 45, 'feature', 'chat.anexochat_included_send_files_and_videos_up', '~ ANEXOChat included — send files and videos up to 4GB in chat', null),
  ('business_max', 1, 'inherit', null, 'Everything in Basic + Pro + Business + Business Pro + Business Premium', 'crm/today'),
  ('business_max', 2, 'feature', 'company.unlimited_users_no_per_user_fees', 'Unlimited users — no per-user fees', 'dash/'),
  ('business_max', 3, 'feature', 'mail.mailboxes_on_your_company_s_own_domain', 'Mailboxes on your company''s own domain', 'mail/'),
  ('business_max', 4, 'feature', 'storage.250tb_shared_storage_for_the_whole_company', '250TB shared storage for the whole company', 'mail/'),
  ('business_max', 5, 'feature', 'mail.email_attachments_up_to_250mb', 'Email attachments up to 250MB', 'mail/'),
  ('business_max', 6, 'feature', 'mail.every_attachment_is_checked_for_viruses_before', 'Every attachment is checked for viruses before it is stored', 'mail/'),
  ('business_max', 7, 'feature', 'storage.500tb_monthly_transfer_for_the_whole_company', '500TB monthly transfer for the whole company', 'mail/'),
  ('business_max', 8, 'feature', 'mail_keys.post_quantum_mail_keys_for_your_mailboxes', 'Post-quantum mail keys for your mailboxes, with a key record you can check on your own device', 'org/keys'),
  ('business_max', 9, 'feature', 'mail_keys.a_revoked_mail_key_stops_being_handed_2', 'A revoked mail key stops being handed out within 30 seconds', 'org/keys'),
  ('business_max', 10, 'feature', 'mail_keys.every_mail_key_you_upload_has_both', 'Every mail key you upload has both of its own signatures checked before it is accepted', 'org/keys'),
  ('business_max', 11, 'feature', 'sign_in.sign_in_with_your_company_address_too', 'Sign in with your company address too, once your domain is verified', 'dom/'),
  ('business_max', 12, 'feature', 'sign_in.your_team_signs_in_with_name_yourcompany', 'Your team signs in with name@yourcompany.com or name@anexomail.com — same account', 'org/all'),
  ('business_max', 13, 'feature', 'support.priority_human_support_12h_response', 'Priority human support — 12h response', 'org/sup'),
  ('business_max', 14, 'heading', null, '# Calendar', null),
  ('business_max', 15, 'inherit', null, 'Everything in the Business Pro calendar', 'cal/week'),
  ('business_max', 16, 'feature', 'calendar.unlimited_public_booking_links_and_meeting_rooms', 'Unlimited public booking links and meeting rooms', 'cal/book'),
  ('business_max', 17, 'feature', 'calendar.meeting_record_a_signed_receipt_for_every', 'Meeting record: a signed receipt for every change of a meeting, checked on your own device', 'cal/week'),
  ('business_max', 18, 'feature', 'calendar.meeting_cost_for_the_whole_company_by', 'Meeting cost for the whole company, by department, with CSV export', 'cal/team'),
  ('business_max', 19, 'feature', 'support.priority_support_included_resolved_anexomail_com', 'Priority Support included — resolved@anexomail.com', 'org/sup'),
  ('business_max', 20, 'feature', 'support.access', 'Support access only with your approval: support can only look at one case, for a short time, and every choice asks for your passkey', 'org/sup'),
  ('business_max', 21, 'heading', null, '#~ Enterprise', null),
  ('business_max', 22, 'feature', 'enterprise.single_sign_on_saml_oidc_with_your', '~ Single Sign-On — SAML / OIDC with your identity provider', 'crm/setup'),
  ('business_max', 23, 'feature', 'enterprise.multi_domain_management_one_account_many_companies', '~ Multi-domain management — one account, many companies and domains', 'dash/'),
  ('business_max', 24, 'feature', 'enterprise.dedicated_account_manager_for_your_company', '~ Dedicated account manager for your company', 'crm/setup'),
  ('business_max', 25, 'feature', 'enterprise.dedicated_server_resources_isolated_performance_for_your', '~ Dedicated server resources — isolated performance for your account', 'crm/setup'),
  ('business_max', 26, 'feature', 'enterprise.99_99_uptime_sla_with_service_credits', '~ 99.99% uptime SLA with service credits', 'crm/setup'),
  ('business_max', 27, 'feature', 'enterprise.on_premise_or_private_cloud_deployment_option', '~ On-premise or private cloud deployment option', 'crm/setup'),
  ('business_max', 28, 'feature', 'enterprise.full_audit_log_export_to_your_siem', '~ Full audit log export to your SIEM', 'crm/setup'),
  ('business_max', 29, 'feature', 'enterprise.ip_allowlisting_access_only_from_your_office', '~ IP allowlisting — access only from your office networks', 'crm/setup'),
  ('business_max', 30, 'feature', 'enterprise.custom_data_retention_policies_per_folder_and', '~ Custom data retention policies per folder and per mailbox', 'crm/setup'),
  ('business_max', 31, 'feature', 'enterprise.legal_hold_lock_records_from_deletion_during', '~ Legal hold — lock records from deletion during disputes', 'crm/setup'),
  ('business_max', 32, 'feature', 'enterprise.custom_security_review_and_compliance_documentation_pack', '~ Custom security review and compliance documentation pack', 'crm/setup'),
  ('business_max', 33, 'feature', 'enterprise.white_glove_migration_we_import_your_existing', '~ White-glove migration — we import your existing CRM and mail history for you', 'crm/setup'),
  ('business_max', 34, 'feature', 'enterprise.custom_training_sessions_for_your_team', '~ Custom training sessions for your team', 'crm/setup'),
  ('business_max', 35, 'feature', 'enterprise.early_access_to_every_new_feature_before', '~ Early access to every new feature before public release', 'crm/setup'),
  ('business_max', 36, 'feature', 'enterprise.feature_request_priority_your_roadmap_votes_count', '~ Feature request priority — your roadmap votes count first', 'crm/setup'),
  ('business_max', 37, 'feature', 'enterprise.quarterly_business_review_with_our_team', '~ Quarterly business review with our team', 'crm/setup'),
  ('business_max', 38, 'feature', 'enterprise.direct_engineering_support_line', '~ Direct engineering support line', 'crm/setup'),
  ('business_max', 39, 'heading', null, '#~ ANEXOChat', null),
  ('business_max', 40, 'feature', 'chat.anexochat_included_send_files_and_videos_up_2', '~ ANEXOChat included — send files and videos up to 10GB in chat', 'soon')
$s0033$;
      if ax_done < 33 then ax_done := 33; end if;
    end if;
  end if;
  -- step 34 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 34 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0034$insert into pkg_seed_price (pos, grp, label, basic, pro, business, business_pro, business_premium, business_max) values
  (1, 'Mailboxes and storage', 'Price per month', '£40 / month (up to 5 users)', '£105 / month (up to 20 users)', '£360 / month (up to 60 users)', '£2,850 / month (up to 570 users)', '£21,000 / month (up to 7,000 users)', '£125,000 / month (unlimited users)'),
  (2, 'Mailboxes and storage', 'Users included', 'Up to 5', 'Up to 20', 'Up to 60', 'Up to 570', 'Up to 7,000', 'Unlimited'),
  (3, 'Mailboxes and storage', 'Mailboxes included', '5', '20', '60', '570', 'No limit, on your own domain', 'No limit, on your own domain'),
  (4, 'Mailboxes and storage', 'Storage', '15GB shared', '300GB shared', '1.5TB shared', '10TB shared', '70TB shared', '250TB shared'),
  (5, 'Mailboxes and storage', 'Monthly transfer for the whole company', '250GB', '1TB', '3TB', '28.5TB', '350TB', '500TB'),
  (6, 'Mailboxes and storage', 'Company domains you can host', '1', '3', 'Unlimited', 'Unlimited', 'Unlimited', 'Unlimited'),
  (7, 'Mailboxes and storage', 'ANEXOChat files up to', '—', '—', 'Coming soon', 'Coming soon', 'Coming soon', 'Coming soon'),
  (8, 'Mailboxes and storage', 'Public booking links', '1', '2', '20', '50', 'Unlimited', 'Unlimited'),
  (9, 'Mailboxes and storage', 'Meeting rooms', '—', '—', 'Up to 10', 'Up to 50', 'Unlimited', 'Unlimited'),
  (10, 'Mailboxes and storage', 'Trusted devices', '2', '4', '10', '50', 'No limit', 'No limit'),
  (11, 'Mailboxes and storage', 'Free aliases', 'Included', 'Included', 'Included', 'Included', 'Included', 'Included'),
  (12, 'Email and attachments', 'Email attachment size', '25MB', '35MB', '45MB', '60MB', '100MB', '250MB'),
  (13, 'Email and attachments', 'Every attachment checked for viruses before it is stored', 'Included', 'Included', 'Included', 'Included', 'Included', 'Included'),
  (14, 'Workspace', 'Contacts, calendar and threads', 'Included', 'Included', 'Included', 'Included', 'Included', 'Included'),
  (15, 'Workspace', 'Cmd+K across the workspace', 'Included', 'Included', 'Included', 'Included', 'Included', 'Included'),
  (16, 'Workspace', 'Shared inbox with collision guard', '—', 'Included', 'Included', 'Included', 'Included', 'Included'),
  (17, 'Workspace', 'Tasks and notes on a thread', '—', 'Included', 'Included', 'Included', 'Included', 'Included'),
  (18, 'Workspace', 'Thread analytics', '—', 'Included', 'Included', 'Included', 'Included', 'Included'),
  (19, 'Workspace', 'ANEXOChat company chat', '—', '—', 'Coming soon', 'Coming soon', 'Coming soon', 'Coming soon'),
  (20, 'Workspace', 'Native integrations', '—', '—', 'Included', 'Included', 'Included', 'Included'),
  (21, 'CRM and sales', 'CRM today: accounts, leads and pipeline', '—', 'Included', 'Included', 'Included', 'Included', 'Included'),
  (22, 'CRM and sales', 'Sales pipelines and stages', '—', '—', 'Coming soon · 1 pipeline, 5 stages', 'Coming soon · 3 pipelines, unlimited stages', 'Coming soon · unlimited', 'Coming soon · unlimited'),
  (23, 'CRM and sales', 'Drag and drop web forms', '—', '—', 'Coming soon · 3 forms', 'Coming soon · unlimited', 'Coming soon · unlimited', 'Coming soon · unlimited'),
  (24, 'CRM and sales', 'Every email becomes a trackable lead', '—', '—', 'Coming soon', 'Coming soon', 'Coming soon', 'Coming soon'),
  (25, 'CRM and sales', 'Shared team inbox: mails assigned like tickets', '—', '—', '—', 'Coming soon', 'Coming soon', 'Coming soon'),
  (26, 'CRM and sales', 'Every email, call note, invoice and case of a customer on one timeline', '—', '—', 'Coming soon', 'Coming soon', 'Coming soon', 'Coming soon'),
  (27, 'CRM and sales', 'Email sequences that stop when the customer answers', '—', '—', '—', 'Coming soon', 'Coming soon', 'Coming soon'),
  (28, 'CRM and sales', 'If this, then that: your own rules', '—', '—', '—', 'Coming soon · up to 50 rules', 'Coming soon · unlimited rules', 'Coming soon · unlimited rules'),
  (29, 'CRM and sales', 'Quote and proposal builder', '—', '—', '—', 'Coming soon', 'Coming soon', 'Coming soon'),
  (30, 'CRM and sales', 'Customer signs the quote with a click', '—', '—', '—', 'Coming soon', 'Coming soon', 'Coming soon'),
  (31, 'CRM and sales', 'Invoices and payments on the customer record', '—', '—', '—', '—', 'Coming soon', 'Coming soon'),
  (32, 'CRM and sales', 'Customer portal: quotes, invoices, cases, documents', '—', '—', '—', '—', 'Coming soon', 'Coming soon'),
  (33, 'CRM and sales', 'Your own logo on the portal and quotes', '—', '—', '—', '—', 'Coming soon', 'Coming soon'),
  (34, 'CRM and sales', 'Forecast against target, per person', '—', '—', '—', '—', 'Coming soon', 'Coming soon'),
  (35, 'CRM and sales', 'Build your own reports', '—', '—', '—', '—', 'Coming soon', 'Coming soon'),
  (36, 'CRM and sales', 'Reports mailed to management on a schedule', '—', '—', '—', '—', 'Coming soon', 'Coming soon'),
  (37, 'CRM and sales', 'Lead scoring by your own rules', '—', '—', '—', '—', 'Coming soon', 'Coming soon'),
  (38, 'CRM and sales', 'New leads shared out in turn', '—', '—', '—', '—', 'Coming soon', 'Coming soon'),
  (39, 'CRM and sales', 'Response timers and escalation', '—', '—', '—', '—', 'Coming soon', 'Coming soon'),
  (40, 'CRM and sales', 'API and events to your own systems', '—', '—', '—', '—', 'Coming soon', 'Coming soon'),
  (41, 'CRM and sales', 'Single sign-on (SAML)', '—', '—', '—', '—', '—', 'Coming soon'),
  (42, 'CRM and sales', 'Audit record export', '—', '—', '—', '—', '—', 'Coming soon'),
  (43, 'CRM and sales', 'One account for many companies and domains', '—', '—', '—', '—', '—', 'Coming soon'),
  (44, 'CRM and sales', 'Dedicated account manager', '—', '—', '—', '—', '—', 'Coming soon'),
  (45, 'CRM and sales', 'Dedicated server resources', '—', '—', '—', '—', '—', 'Coming soon'),
  (46, 'CRM and sales', 'On your own servers or a private cloud', '—', '—', '—', '—', '—', 'Coming soon'),
  (47, 'CRM and sales', 'Uptime guarantee (99.99%)', '—', '—', '—', '—', '—', 'Coming soon'),
  (48, 'Ownership and control', 'DKIM / SPF / DMARC checks', 'Included', 'Included', 'Included', 'Included', 'Included', 'Included'),
  (49, 'Ownership and control', 'One-click export of everything', 'Included', 'Included', 'Included', 'Included', 'Included', 'Included'),
  (50, 'Ownership and control', 'Roles and permissions', 'Owner and member', 'Owner, admin, member', 'Owner, admin, member', 'Owner, admin, member', 'Owner, admin, member', 'Owner, admin, member'),
  (51, 'Ownership and control', 'Audit ledger', '—', '—', 'Included', 'Included', 'Included', 'Included'),
  (52, 'Ownership and control', 'One-click revoke of a device or person', '—', '—', 'Included', 'Included', 'Included', 'Included'),
  (53, 'Security technology', 'Post-quantum connection, passkeys and hybrid signatures', 'Included', 'Included', 'Included', 'Included', 'Included', 'Included'),
  (54, 'Security technology', 'Signed answers your browser checks (RFC 9421)', '—', '—', 'Included', 'Included', 'Included', 'Included'),
  (55, 'Security technology', 'Workload identity between our own programs (IETF WIMSE)', '—', '—', 'Included', 'Included', 'Included', 'Included'),
  (56, 'Security technology', 'Post-quantum mail key with a key record you check on your own device', '—', '—', '—', '—', 'Included · a revoked key stops within 2 minutes', 'Included · a revoked key stops within 30 seconds'),
  (57, 'Security technology', 'Your mail key''s own signatures checked before it is accepted (ML-DSA and EdDSA, both)', '—', '—', '—', '—', 'Included', 'Included'),
  (58, 'Security technology', 'Mail trust: MTA-STS, the policy that makes other mail servers send to you only over checked TLS', 'Coming soon', 'Coming soon', 'Coming soon', 'Coming soon', 'Coming soon', 'Coming soon'),
  (59, 'Security technology', 'Sign-in bound to your device in Chrome (DBSC)', 'Included', 'Included', 'Included', 'Included', 'Included', 'Included'),
  (60, 'Security technology', 'Post-quantum mail (RFC 9980): mail locked with these keys', '—', '—', '—', '—', 'Coming soon', 'Coming soon'),
  (61, 'Security technology', 'Time Machine and dual-signed export receipts', '—', '—', '—', '—', 'Coming soon', 'Coming soon'),
  (62, 'Security technology', 'Public key directory for other mail systems, copies on two sites, dedicated machines', '—', '—', '—', '—', '—', 'Coming soon'),
  (63, 'Support', 'Human support (no ticket portal)', 'Reply within 72h', 'Reply within 48h', 'Reply within 24h', 'Reply within 12h', 'Reply within 12h', 'Reply within 12h'),
  (64, 'Support', 'Answered by a person, not a portal', 'Included', 'Included', 'Included', 'Included', 'Included', 'Included'),
  (65, 'Support', 'Priority Support', 'Add-on £790/mo', 'Add-on £790/mo', 'Included', 'Included', 'Included', 'Included'),
  (66, 'Support', 'Managed Migration to Anexomail from your old provider', 'Coming soon', 'Coming soon', 'Coming soon', 'Coming soon', 'Coming soon', 'Coming soon')
$s0034$;
      if ax_done < 34 then ax_done := 34; end if;
    end if;
  end if;
  -- step 35 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 35 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0035$insert into pkg_seed_demo (plan, file, version, sha256, sha512) values
  ('business', 'docs/claude/awam-demo/AWAM-BUSINESS-PRO-LIVING-PAGES-DEMO-V2-29DEC.html', 'V2', 'e91c965430ce1583e794bca6c287069b27d32b7f5948e55c221f1687b962c283', '35be0e3a6583f62ca82274e5b08d60526fe94e80e5376e8af8b714f679f62302fc1ab798c57241f914a3cfe6ca51bd892ebab3f657b105953dcdfa6e80740a12'),
  ('business_pro', 'docs/claude/awam-demo/AWAM-BUSINESS-PRO-LIVING-PAGES-DEMO-V2-29DEC.html', 'V2', 'e91c965430ce1583e794bca6c287069b27d32b7f5948e55c221f1687b962c283', '35be0e3a6583f62ca82274e5b08d60526fe94e80e5376e8af8b714f679f62302fc1ab798c57241f914a3cfe6ca51bd892ebab3f657b105953dcdfa6e80740a12'),
  ('business_premium', 'docs/claude/awam-demo/AWAM-BUSINESS-PREMIUM-LIVING-PAGES-DEMO-V1-29DEC.html', 'V1', 'b5969f880920865bae809c61aeef244043e4fccdbd8469966a8bebc120b023cd', 'd4f73463494ffbc1d03e6ecaa344ae8df185214106be64da826662b2ef9ebce91b1f7a701655ec112ea20cd918737d369283ac054a8ac1b6eea2b849d94f979f'),
  ('business_max', 'docs/claude/awam-demo/AWAM-BUSINESS-MAX-GROUP-DEMO-V5-29DEC.html', 'V5', 'a3bd02ca2c96286503ea301ce781bf2e8f59afd9ba6e682c606219aa7ae42ed5', '7c49bca6d2c2cefd1903216c12990baf31756f875c3da877a7621fb3749798bce8183263ae98057bdae57beb45190f9046e8daab6a90730e080d4c7e8e61fa61')
$s0035$;
      if ax_done < 35 then ax_done := 35; end if;
    end if;
  end if;
  -- step 36 of 97
  if not ax_stop and (ax_done < 36) then
    if ax_done < 36 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0036$-- SEED-END

insert into public.package_ladder290 (plan, rank, label) values
  ('basic', 1, 'Basic'), ('pro', 2, 'Pro'), ('business', 3, 'Business'), ('business_pro', 4, 'Business Pro'), ('business_premium', 5, 'Business Premium'), ('business_max', 6, 'Business Max')
on conflict (plan) do nothing
$s0036$;
      if ax_done < 36 then ax_done := 36; end if;
    end if;
  end if;
  -- step 37 of 97
  if not ax_stop and (ax_done < 37) then
    if ax_done < 37 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0037$-- a line that stands on a card today without "Coming soon" is on the screens already (step 3); a "Coming soon" line starts at step 0
insert into public.package_features290 (feat, area, words, from_plan, slots, rest, stage, backend_at, live_at, screen_at)
select s.feat, s.area, s.words, s.from_plan, s.slots, s.rest, case when s.soon then 0 else 3 end, case when s.soon then null else now() end, case when s.soon then null else now() end, case when s.soon then null else now() end
  from pkg_seed_feature s
on conflict (feat) do nothing
$s0037$;
      if ax_done < 37 then ax_done := 37; end if;
    end if;
  end if;
  -- step 38 of 97
  if not ax_stop and (ax_done < 38) then
    if ax_done < 38 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0038$insert into public.package_cards290 (plan, pos, kind, feat, words, screen)
select c.plan, c.pos, c.kind, c.feat, regexp_replace(regexp_replace(c.shown, '^#~? ', ''), '^~ ', ''), c.screen from pkg_seed_card c
on conflict (plan, pos) do nothing
$s0038$;
      if ax_done < 38 then ax_done := 38; end if;
    end if;
  end if;
  -- step 39 of 97
  if not ax_stop and (ax_done < 39) then
    if ax_done < 39 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0039$insert into public.package_prices290 select * from pkg_seed_price on conflict (pos) do nothing
$s0039$;
      if ax_done < 39 then ax_done := 39; end if;
    end if;
  end if;
  -- step 40 of 97
  if not ax_stop and (ax_done < 40) then
    if ax_done < 40 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0040$insert into public.package_demos290 (plan, file, version, sha256, sha512, approved)
select d.plan, d.file, d.version, d.sha256, d.sha512,
       case when d.version = 'V5' then 'his 29 Dec 2026 09:06 word: V5 APPROVED HAI, with the original scroll bar and the original lights' else 'his 29 Dec 2026 08:26 word: YEH DEMO SAB KE APPROVED HAI' end
  from pkg_seed_demo d
on conflict (plan) do nothing
$s0040$;
      if ax_done < 40 then ax_done := 40; end if;
    end if;
  end if;
  -- step 41 of 97
  if not ax_stop and (ax_done < 41) then
    if ax_done < 41 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0041$insert into public.package_limit_names290 (key, words, unit, better, soon, held_by) values
  ('users',              'People',                                       'people',  'more', false, 'E201'),
  ('mailboxes',          'Mailboxes',                                    'count',   'more', false, 'E237'),
  ('domains',            'Company domains',                              'count',   'more', false, 'E290'),
  ('storage_gb',         'Shared storage',                               'GB',      'more', false, 'E201'),
  ('transfer_gb',        'Monthly transfer for the whole company',       'GB',      'more', false, 'E201'),
  ('attachment_mb',      'Email attachment size',                        'MB',      'more', false, 'E201'),
  ('trusted_devices',    'Trusted devices',                              'count',   'more', false, 'E290'),
  ('open_tasks',         'Open tasks, promises and decisions',           'count',   'more', false, 'E290'),
  ('booking_links',      'Public booking links',                         'count',   'more', false, 'E246'),
  ('meeting_rooms',      'Meeting rooms',                                'count',   'more', false, 'E248'),
  ('support_hours',      'Human support answers within',                 'hours',   'less', false, 'E230'),
  ('key_revoke_seconds', 'A revoked mail key stops being handed out in', 'seconds', 'less', false, 'E290'),
  ('pipelines',          'Sales pipelines',                              'count',   'more', true,  'E290'),
  ('deal_stages',        'Deal stages in a pipeline',                    'count',   'more', true,  'E290'),
  ('web_forms',          'Live web forms at a time',                     'count',   'more', true,  'E290'),
  ('automation_rules',   'Automation rules',                             'count',   'more', true,  'E290'),
  ('chat_file_gb',       'ANEXOChat file size',                          'GB',      'more', true,  'E201'),
  ('chat_call_people',   'People in one video call',                     'people',  'more', true,  'E290')
on conflict (key) do nothing
$s0041$;
      if ax_done < 41 then ax_done := 41; end if;
    end if;
  end if;
  -- step 42 of 97
  if not ax_stop and (ax_done < 42) then
    if ax_done < 42 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0042$insert into public.package_limits290 (plan, key, value, unlimited, shown) values
  ('basic', 'users', 5, false, '5'), ('pro', 'users', 20, false, '20'), ('business', 'users', 60, false, '60'), ('business_pro', 'users', 570, false, '570'), ('business_premium', 'users', 7000, false, '7,000'),
  ('business_max', 'users', 125000, false, 'Unlimited'),   -- his 8 Nov 02:55 word: the card says unlimited, the strict cap behind it is 125,000 (E201)
  ('basic', 'mailboxes', 5, false, '5'), ('pro', 'mailboxes', 20, false, '20'), ('business', 'mailboxes', 60, false, '60'), ('business_pro', 'mailboxes', 570, false, '570'),
  ('business_premium', 'mailboxes', null, true, 'No limit, on your own domain'), ('business_max', 'mailboxes', null, true, 'No limit, on your own domain'),
  ('basic', 'domains', 1, false, '1'), ('pro', 'domains', 3, false, '3'), ('business', 'domains', null, true, 'Unlimited'),
  ('basic', 'storage_gb', 15, false, '15GB'), ('pro', 'storage_gb', 300, false, '300GB'), ('business', 'storage_gb', 1500, false, '1.5TB'), ('business_pro', 'storage_gb', 10000, false, '10TB'),
  ('business_premium', 'storage_gb', 70000, false, '70TB'), ('business_max', 'storage_gb', 250000, false, '250TB'),
  ('basic', 'transfer_gb', 250, false, '250GB'), ('pro', 'transfer_gb', 1000, false, '1TB'), ('business', 'transfer_gb', 3000, false, '3TB'), ('business_pro', 'transfer_gb', 28500, false, '28.5TB'),
  ('business_premium', 'transfer_gb', 350000, false, '350TB'), ('business_max', 'transfer_gb', 500000, false, '500TB'),
  ('basic', 'attachment_mb', 25, false, '25MB'), ('pro', 'attachment_mb', 35, false, '35MB'), ('business', 'attachment_mb', 45, false, '45MB'), ('business_pro', 'attachment_mb', 60, false, '60MB'),
  ('business_premium', 'attachment_mb', 100, false, '100MB'), ('business_max', 'attachment_mb', 250, false, '250MB'),
  ('basic', 'trusted_devices', 2, false, '2'), ('pro', 'trusted_devices', 4, false, '4'), ('business', 'trusted_devices', 10, false, '10'), ('business_pro', 'trusted_devices', 50, false, '50'),
  ('business_premium', 'trusted_devices', null, true, 'No limit'),
  ('business', 'open_tasks', 200, false, '200'), ('business_pro', 'open_tasks', 5000, false, '5,000'),
  ('basic', 'booking_links', 1, false, '1'), ('pro', 'booking_links', 2, false, '2'), ('business', 'booking_links', 20, false, '20'), ('business_pro', 'booking_links', 50, false, '50'),
  ('business_premium', 'booking_links', null, true, 'Unlimited'),
  ('business', 'meeting_rooms', 10, false, '10'), ('business_pro', 'meeting_rooms', 50, false, '50'), ('business_premium', 'meeting_rooms', null, true, 'Unlimited'),
  ('basic', 'support_hours', 72, false, '72 hours'), ('pro', 'support_hours', 48, false, '48 hours'), ('business', 'support_hours', 24, false, '24 hours'), ('business_pro', 'support_hours', 12, false, '12 hours'),
  ('business_premium', 'key_revoke_seconds', 120, false, '2 minutes'), ('business_max', 'key_revoke_seconds', 30, false, '30 seconds'),
  ('business', 'pipelines', 1, false, '1'), ('business_pro', 'pipelines', 3, false, '3'), ('business_premium', 'pipelines', null, true, 'Unlimited'),
  ('business', 'deal_stages', 5, false, '5'), ('business_pro', 'deal_stages', null, true, 'Unlimited'),
  ('business', 'web_forms', 3, false, '3'), ('business_pro', 'web_forms', null, true, 'Unlimited'),
  ('business_pro', 'automation_rules', 50, false, '50'), ('business_premium', 'automation_rules', null, true, 'Unlimited'),
  ('business', 'chat_file_gb', 0.5, false, '500MB'), ('business_pro', 'chat_file_gb', 1.5, false, '1.5GB'), ('business_premium', 'chat_file_gb', 4, false, '4GB'), ('business_max', 'chat_file_gb', 10, false, '10GB'),
  ('business', 'chat_call_people', 8, false, '8'), ('business_pro', 'chat_call_people', 40, false, '40')
on conflict (plan, key) do nothing
$s0042$;
      if ax_done < 42 then ax_done := 42; end if;
    end if;
  end if;
  -- step 43 of 97
  if not ax_stop and (ax_done < 43) then
    if ax_done < 43 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0043$-- the footer technology, his thirteen lines (E280 is the law of these words; this copy is the second witness and the census compares them)
insert into public.package_footer290 (line_no, where_text, what_text) values
  (1,  'Built into your browser', 'A Rust WebAssembly kernel verifies every answer'),
  (2,  'Backend Engine', 'Rust + Tokio + Axum engine · WebTransport primary, HTTP/3 fallback'),
  (3,  'Advance Network Layer', 'WebTransport · QUIC · HTTP/3 · Media over QUIC (IETF MoQ) · Message Signatures with Verified Hashes (RFC 9421) · IETF WIMSE'),
  (4,  'Transport security', 'TLS 1.3 with AES-256-GCM · X25519MLKEM768 post-quantum key exchange'),
  (5,  'Signatures', 'Ed25519 + ML-DSA hybrid signatures · OpenPGP PQC (RFC 9980)'),
  (6,  'Cryptographic proofs', 'SHA-256 + SHA-512 hash chains · Dual-signed responses (Ed25519 + ML-DSA-65) · Merkle logs (RFC 9162)'),
  (7,  'Mail keys', 'Key transparency log, checked on your own device · both key signatures checked (ML-DSA + EdDSA)'),
  (8,  'Mail trust', 'MTA-STS · DMARC (RFC 9989)'),
  (9,  'Sessions', 'Passkeys · DBSC device-bound sessions'),
  (10, 'Data', 'PostgreSQL 17 row-level security · Append-only audit tables'),
  (11, 'Website', 'React 19 · TypeScript · TanStack Router · Vite 8 · Tailwind CSS 4 · Radix / shadcn · Framer Motion · GSAP · Three.js with 3D Cinematic Frontend'),
  (12, 'Files', 'Hetzner Storage Box for attachments · ClamAV virus scanning'),
  (13, 'ANEXOCHAT TECHNOLOGY', 'Strict capability gate · WebCodecs · AV1 · Opus · MLS (RFC 9420 PQ, X25519MLKEM768) · SFrame (RFC 9605) · MLS state sync & offline recovery · Dual-signed delivery receipt hash chain · Coming soon')
on conflict (line_no) do nothing
$s0043$;
      if ax_done < 43 then ax_done := 43; end if;
    end if;
  end if;
  -- step 44 of 97
  if not ax_stop and (ax_done < 44) then
    if ax_done < 44 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0044$-- every area runs on the common lines (kernel, engine, network, transport, signatures, proofs, data, website); some areas have their own line too
insert into public.package_area_tech290 (area, line_no)
select a, n from unnest(array['company', 'mail', 'mail_keys', 'storage', 'sign_in', 'work', 'calendar', 'crm', 'enterprise', 'support', 'chat']) a cross join unnest(array[1, 2, 3, 4, 5, 6, 10, 11]) n
union all values ('mail', 7), ('mail', 8), ('mail', 12), ('mail_keys', 7), ('mail_keys', 8), ('storage', 12), ('sign_in', 9), ('enterprise', 9), ('support', 9), ('chat', 13)
on conflict do nothing
$s0044$;
      if ax_done < 44 then ax_done := 44; end if;
    end if;
  end if;
  -- step 45 of 97
  if not ax_stop and (ax_done < 45) then
    if ax_done < 45 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0045$insert into public.support_scopes290 (scope, allowed, minutes, words) values
  ('metadata', true, 60, 'Message details of one case: sender, time, size and delivery result. Never what the message says.'),
  ('headers', true, 30, 'The technical header lines of the messages of one case. Never what the message says.'),
  ('content', false, 0, 'What a message says is never opened on our server, by anybody.')
on conflict (scope) do nothing
$s0045$;
      if ax_done < 45 then ax_done := 45; end if;
    end if;
  end if;
  -- step 46 of 97
  if not ax_stop and (ax_done < 46) then
    if ax_done < 46 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0046$-- 4) READING: WHAT A PACKAGE HAS (pure reading, one place) ----------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_rank290(p_plan text) returns int language sql stable security definer set search_path = pg_catalog, public as $$
  select l.rank from public.package_ladder290 l where l.plan = p_plan
$$
$s0046$;
      if ax_done < 46 then ax_done := 46; end if;
    end if;
  end if;
  -- step 47 of 97
  if not ax_stop and (ax_done < 47) then
    if ax_done < 47 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0047$-- every feature of the package and of the packages below it. A weaker line gives way to a stronger one of the same kind, but a working line never gives way to one that is only coming.
create or replace function public.package_effective290(p_plan text)
returns table (feat text, area text, words text, from_plan text, stage smallint, replaced boolean) language sql stable security definer set search_path = pg_catalog, public as $$
  with mine as (
    select f.*, l.rank from public.package_features290 f join public.package_ladder290 l on l.plan = f.from_plan where l.rank <= public.package_rank290(p_plan)
  ), judged as (
    select m.*, cardinality(m.slots) > 0 and not exists (
             select 1 from unnest(m.slots) s where not exists (
               select 1 from mine h where h.rank > m.rank and s = any (h.slots) and (h.stage >= 2 or m.stage < 2))) as gone
      from mine m
  )
  select j.feat, j.area, case when j.gone then j.rest else j.words end, j.from_plan, j.stage, j.gone
    from judged j where not j.gone or j.rest is not null
$$
$s0047$;
      if ax_done < 47 then ax_done := 47; end if;
    end if;
  end if;
  -- step 48 of 97
  if not ax_stop and (ax_done < 48) then
    if ax_done < 48 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0048$create or replace function public.package_effective_limits290(p_plan text)
returns table (key text, words text, unit text, value numeric, unlimited boolean, shown text, from_plan text, soon boolean, better text) language sql stable security definer set search_path = pg_catalog, public as $$
  select distinct on (n.key) n.key, n.words, n.unit, x.value, x.unlimited, x.shown, x.plan, n.soon, n.better
    from public.package_limit_names290 n join public.package_limits290 x on x.key = n.key join public.package_ladder290 l on l.plan = x.plan
   where l.rank <= public.package_rank290(p_plan) order by n.key, l.rank desc
$$
$s0048$;
      if ax_done < 48 then ax_done := 48; end if;
    end if;
  end if;
  -- step 49 of 97
  if not ax_stop and (ax_done < 49) then
    if ax_done < 49 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0049$-- a card as the page shows it: "~ " in front of a line that is not on the screens yet, "#~ " in front of a heading when nothing under it is
create or replace function public.package_card290(p_plan text) returns table (pos int, shown text, feat text, screen text) language sql stable security definer set search_path = pg_catalog, public as $$
  with c as (
    select x.*, f.stage, count(*) filter (where x.kind = 'heading') over (order by x.pos) as part from public.package_cards290 x left join public.package_features290 f using (feat) where x.plan = p_plan
  ), p as (select part, bool_and(coalesce(stage, 3) < 3) filter (where kind = 'feature') as all_soon from c group by part)
  select c.pos, case c.kind when 'heading' then case when p.all_soon then '#~ ' else '# ' end when 'feature' then case when c.stage < 3 then '~ ' else '' end else '' end || c.words, c.feat, c.screen
    from c join p using (part) order by c.pos
$$
$s0049$;
      if ax_done < 49 then ax_done := 49; end if;
    end if;
  end if;
  -- step 50 of 97
  if not ax_stop and (ax_done < 50) then
    if ax_done < 50 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0050$create or replace function public.package_prices_json290() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select coalesce(jsonb_agg(jsonb_build_object('group', g.grp, 'rows', g.rows) order by g.first), '[]'::jsonb)
    from (select grp, min(pos) as first, jsonb_agg(jsonb_build_object('label', label, 'cells', jsonb_build_array(basic, pro, business, business_pro, business_premium, business_max)) order by pos) as rows
            from public.package_prices290 group by grp) g
$$
$s0050$;
      if ax_done < 50 then ax_done := 50; end if;
    end if;
  end if;
  -- step 51 of 97
  if not ax_stop and (ax_done < 51) then
    if ax_done < 51 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0051$-- where a package gets a feature from, or nothing at all (a feature it does not have is never explained as closed)
create or replace function public.package_why290(p_plan text, p_feat text) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('feat', f.feat, 'words', f.words, 'from', l.label, 'own', f.from_plan = p_plan, 'stage', f.stage,
                            'step', (array['planned', 'backend ready', 'live', 'on the screens', 'matched with the demo'])[f.stage + 1],
                            'technology', (select jsonb_agg(t.where_text || ': ' || t.what_text order by t.line_no) from public.package_area_tech290 a join public.package_footer290 t using (line_no) where a.area = f.area))
    from public.package_features290 f join public.package_ladder290 l on l.plan = f.from_plan where f.feat = p_feat and l.rank <= public.package_rank290(p_plan)
$$
$s0051$;
      if ax_done < 51 then ax_done := 51; end if;
    end if;
  end if;
  -- step 52 of 97
  if not ax_stop and (ax_done < 52) then
    if ax_done < 52 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0052$-- what a move from one package to another adds (words only, for the offer page)
create or replace function public.package_gain290(p_from text, p_to text) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select case when public.package_rank290(p_to) > public.package_rank290(p_from) then jsonb_build_object('from', p_from, 'to', p_to,
    'adds', (select coalesce(jsonb_agg(jsonb_build_object('area', t.area, 'words', t.words, 'coming', t.stage < 2) order by t.area, t.feat), '[]'::jsonb) from public.package_effective290(p_to) t
              where not exists (select 1 from public.package_effective290(p_from) f where f.feat = t.feat and f.words = t.words)),
    'limits', (select coalesce(jsonb_agg(jsonb_build_object('words', t.words, 'before', f.shown, 'after', t.shown) order by t.key), '[]'::jsonb) from public.package_effective_limits290(p_to) t
                left join public.package_effective_limits290(p_from) f using (key) where not t.soon and f.shown is distinct from t.shown)) end
$$
$s0052$;
      if ax_done < 52 then ax_done := 52; end if;
    end if;
  end if;
  -- step 53 of 97
  if not ax_stop and (ax_done < 53) then
    if ax_done < 53 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0053$-- 5) THE DOORS THE ENGINE ASKS --------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- One feature of one company: yes only when the company holds a package that has it AND it is live. Anything unknown is no.
create or replace function public.package_has290(p_org uuid, p_feat text) returns boolean language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare pl text;
begin
  select x.plan into pl from public.package_seat_plan238(p_org) x;
  return exists (select 1 from public.package_features290 f join public.package_ladder290 l on l.plan = f.from_plan where f.feat = p_feat and f.stage >= 2 and l.rank <= public.package_rank290(pl));
exception when others then return false;
end $$
$s0053$;
      if ax_done < 53 then ax_done := 53; end if;
    end if;
  end if;
  -- step 54 of 97
  if not ax_stop and (ax_done < 54) then
    if ax_done < 54 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0054$create or replace function public.package_limit290(p_org uuid, p_key text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare pl text; r record;
begin
  select x.plan into pl from public.package_seat_plan238(p_org) x;
  select * into r from public.package_effective_limits290(pl) e where e.key = p_key and not e.soon;
  if not found then return jsonb_build_object('has', false); end if;
  return jsonb_build_object('has', true, 'value', r.value, 'unlimited', r.unlimited, 'shown', r.shown, 'unit', r.unit);
end $$
$s0054$;
      if ax_done < 54 then ax_done := 54; end if;
    end if;
  end if;
  -- step 55 of 97
  if not ax_stop and (ax_done < 55) then
    if ax_done < 55 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0055$-- What a company has, for a person who belongs to it. Only what it has: no list of what it does not have, no word that something is closed.
create or replace function public.package_of_company290(p_org uuid, p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public set statement_timeout = '5s' as $$
declare pl text; lb text; h public.package_log290;
begin
  if p_org is null or p_user is null or public.org_role224(p_org, p_user) is null then return jsonb_build_object('ok', false, 'why', 'not_a_member'); end if;
  select x.plan into pl from public.package_seat_plan238(p_org) x;
  select l.label into lb from public.package_ladder290 l where l.plan = pl;
  select * into h from public.package_log290 order by seq desc limit 1;
  return jsonb_build_object('ok', true, 'plan', case when lb is null then null else pl end, 'label', lb,
    'features', (select coalesce(jsonb_agg(jsonb_build_object('feat', e.feat, 'area', e.area, 'words', e.words) order by e.area, e.feat), '[]'::jsonb) from public.package_effective290(pl) e where e.stage >= 2),
    'coming', (select coalesce(jsonb_agg(jsonb_build_object('feat', e.feat, 'area', e.area, 'words', e.words) order by e.area, e.feat), '[]'::jsonb) from public.package_effective290(pl) e where e.stage < 2),
    'limits', (select coalesce(jsonb_object_agg(e.key, jsonb_build_object('words', e.words, 'unit', e.unit, 'shown', e.shown, 'value', case when e.shown = 'Unlimited' then null else e.value end)), '{}'::jsonb)
                 from public.package_effective_limits290(pl) e where not e.soon),
    'record', jsonb_build_object('size', coalesce(h.seq, 0), 'state256', h.state256, 'state512', h.state512, 'line256', h.line256));
end $$
$s0055$;
      if ax_done < 55 then ax_done := 55; end if;
    end if;
  end if;
  -- step 56 of 97
  if not ax_stop and (ax_done < 56) then
    if ax_done < 56 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0056$-- 6) THE STATE AND THE RECORD ------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the whole package state as one canonical text: any change of any cell changes both hashes
create or replace function public.package_state290() returns text language sql stable security definer set search_path = pg_catalog, public as $$
  select concat_ws(E'\n', 'anexo-package-state-v1',
    (select string_agg(concat_ws('|', 'L', rank, plan, label), E'\n' order by rank) from public.package_ladder290),
    (select string_agg(jsonb_build_array('F', feat, area, words, from_plan, slots, rest, stage)::text, E'\n' order by feat collate "C") from public.package_features290),
    (select string_agg(jsonb_build_array('C', plan, pos, kind, feat, words, screen)::text, E'\n' order by plan collate "C", pos) from public.package_cards290),
    (select string_agg(jsonb_build_array('P', pos, grp, label, basic, pro, business, business_pro, business_premium, business_max)::text, E'\n' order by pos) from public.package_prices290),
    (select string_agg(jsonb_build_array('N', key, words, unit, better, soon, held_by)::text, E'\n' order by key collate "C") from public.package_limit_names290),
    (select string_agg(jsonb_build_array('M', plan, key, value, unlimited, shown)::text, E'\n' order by plan collate "C", key collate "C") from public.package_limits290),
    (select string_agg(jsonb_build_array('D', plan, file, version, sha256, sha512, approved)::text, E'\n' order by plan collate "C") from public.package_demos290),
    (select string_agg(jsonb_build_array('T', line_no, where_text, what_text)::text, E'\n' order by line_no) from public.package_footer290),
    (select string_agg(jsonb_build_array('A', area, line_no)::text, E'\n' order by area collate "C", line_no) from public.package_area_tech290),
    (select string_agg(jsonb_build_array('S', scope, allowed, minutes, words)::text, E'\n' order by scope collate "C") from public.support_scopes290))
$$
$s0056$;
      if ax_done < 56 then ax_done := 56; end if;
    end if;
  end if;
  -- step 57 of 97
  if not ax_stop and (ax_done < 57) then
    if ax_done < 57 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0057$create or replace function public.package_note290(p_kind text, p_subject text, p_word text, p_detail jsonb) returns bigint language plpgsql security definer set search_path = pg_catalog, public as $$
declare p public.package_log290; n public.package_log290; st text := public.package_state290();
begin
  perform pg_advisory_xact_lock(hashtextextended('package_log290', 0));
  select * into p from public.package_log290 order by seq desc limit 1;
  n.seq := coalesce(p.seq, 0) + 1; n.at := clock_timestamp(); n.kind := p_kind; n.subject := p_subject; n.word := p_word; n.detail := coalesce(p_detail, '{}'::jsonb);
  n.state256 := encode(sha256(convert_to(st, 'UTF8')), 'hex'); n.state512 := encode(sha512(convert_to(st, 'UTF8')), 'hex');
  n.prev256 := coalesce(p.line256, repeat('0', 64)); n.prev512 := coalesce(p.line512, repeat('0', 128));
  n.line256 := encode(sha256(convert_to(public.package_log_text290(n), 'UTF8')), 'hex'); n.line512 := encode(sha512(convert_to(public.package_log_text290(n), 'UTF8')), 'hex');
  insert into public.package_log290 values (n.*);
  return n.seq;
end $$
$s0057$;
      if ax_done < 57 then ax_done := 57; end if;
    end if;
  end if;
  -- step 58 of 97
  if not ax_stop and (ax_done < 58) then
    if ax_done < 58 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0058$create or replace function public.package_verify290() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare r public.package_log290; p256 text := repeat('0', 64); p512 text := repeat('0', 128); want bigint := 1; st text;
begin
  for r in select * from public.package_log290 order by seq loop
    if r.seq <> want or r.prev256 <> p256 or r.prev512 <> p512 or r.line256 <> encode(sha256(convert_to(public.package_log_text290(r), 'UTF8')), 'hex')
       or r.line512 <> encode(sha512(convert_to(public.package_log_text290(r), 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'broken_at', want); end if;
    p256 := r.line256; p512 := r.line512; want := want + 1;
  end loop;
  if want = 1 then return jsonb_build_object('ok', false, 'broken_at', 0); end if;
  st := public.package_state290();
  return jsonb_build_object('ok', true, 'lines', want - 1, 'state_recorded', r.state256 is not distinct from encode(sha256(convert_to(st, 'UTF8')), 'hex')
                                                                          and r.state512 is not distinct from encode(sha512(convert_to(st, 'UTF8')), 'hex'));
end $$
$s0058$;
      if ax_done < 58 then ax_done := 58; end if;
    end if;
  end if;
  -- step 59 of 97
  if not ax_stop and (ax_done < 59) then
    if ax_done < 59 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0059$-- the RFC 9162 head of the record, and the proof that one line stands inside it (E273 tree, E224 check; asked, never copied)
create or replace function public.package_head290() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('size', count(*), 'root', public.mail_trust_mth273(coalesce(array_agg(line256 order by seq), '{}'::text[])), 'last512', (array_agg(line512 order by seq desc))[1]) from public.package_log290
$$
$s0059$;
      if ax_done < 59 then ax_done := 59; end if;
    end if;
  end if;
  -- step 60 of 97
  if not ax_stop and (ax_done < 60) then
    if ax_done < 60 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0060$create or replace function public.package_proof290(p_seq bigint) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare leaves text[]; n int; path text[]; root text;
begin
  select array_agg(line256 order by seq) into leaves from public.package_log290;
  n := coalesce(cardinality(leaves), 0);
  if p_seq is null or p_seq < 1 or p_seq > n then return jsonb_build_object('ok', false, 'why', 'no_such_line'); end if;
  path := public.mail_trust_path273(leaves, (p_seq - 1)::int); root := public.mail_trust_mth273(leaves);
  return jsonb_build_object('ok', public.org_inclusion_verify224(leaves[p_seq], (p_seq - 1)::int, n, root, path), 'leaf', leaves[p_seq], 'index', p_seq - 1, 'size', n, 'root', root, 'path', to_jsonb(path));
end $$
$s0060$;
      if ax_done < 60 then ax_done := 60; end if;
    end if;
  end if;
  -- step 61 of 97
  if not ax_stop and (ax_done < 61) then
    if ax_done < 61 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0061$-- 7) THE DOORS THAT CHANGE A PACKAGE (open to nobody but the owner of the database; a dry run is the default) -----------------------------------------------------------------------------------------
create or replace function public.package_word_ok290(p text) returns boolean language sql immutable set search_path = pg_catalog as $$ select p is not null and length(btrim(p)) between 10 and 400 $$
$s0061$;
      if ax_done < 61 then ax_done := 61; end if;
    end if;
  end if;
  -- step 62 of 97
  if not ax_stop and (ax_done < 62) then
    if ax_done < 62 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0062$create or replace function public.package_reach290(p_plan text) returns text[] language sql stable security definer set search_path = pg_catalog, public as $$
  select array_agg(l.plan order by l.rank) from public.package_ladder290 l where l.rank >= public.package_rank290(p_plan)
$$
$s0062$;
      if ax_done < 62 then ax_done := 62; end if;
    end if;
  end if;
  -- step 63 of 97
  if not ax_stop and (ax_done < 63) then
    if ax_done < 63 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0063$-- a new feature: given to its lowest package, it stands on that card and reaches every higher package in the same moment
create or replace function public.package_feature_add290(p_feat text, p_area text, p_words text, p_from text, p_slots text[], p_word text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $$
declare reach text[] := public.package_reach290(p_from); n int;
begin
  if not public.package_word_ok290(p_word) then return jsonb_build_object('ok', false, 'why', 'a_written_reason_is_needed'); end if;
  if reach is null then return jsonb_build_object('ok', false, 'why', 'unknown_package'); end if;
  if coalesce(p_feat, '') !~ '^[a-z_]{2,20}\.[a-z0-9_]{2,60}$' or length(coalesce(p_words, '')) not between 3 and 300 or p_words ~ '^[#~]' then return jsonb_build_object('ok', false, 'why', 'shape'); end if;
  if not exists (select 1 from public.package_area_tech290 a where a.area = p_area) then return jsonb_build_object('ok', false, 'why', 'unknown_area'); end if;
  if exists (select 1 from public.package_features290 f where f.feat = p_feat or lower(f.words) = lower(p_words)) then return jsonb_build_object('ok', false, 'why', 'already_there'); end if;
  if not coalesce(p_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'reaches', to_jsonb(reach)); end if;
  perform pg_advisory_xact_lock(hashtextextended('package_log290', 0));
  perform set_config('anexo.p290_door', 'on', true);
  insert into public.package_features290 (feat, area, words, from_plan, slots) values (p_feat, p_area, p_words, p_from, coalesce(p_slots, '{}'));
  select coalesce(max(pos), 0) + 1 into n from public.package_cards290 where plan = p_from;
  insert into public.package_cards290 (plan, pos, kind, feat, words) values (p_from, n, 'feature', p_feat, p_words);
  perform public.package_note290('feature.add', p_feat, btrim(p_word), jsonb_build_object('from', p_from, 'reaches', to_jsonb(reach)));
  perform set_config('anexo.p290_door', '', true);
  return jsonb_build_object('ok', true, 'dry_run', false, 'reaches', to_jsonb(reach));
end $$
$s0063$;
      if ax_done < 63 then ax_done := 63; end if;
    end if;
  end if;
  -- step 64 of 97
  if not ax_stop and (ax_done < 64) then
    if ax_done < 64 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0064$-- his order: one step up at a time; a step back is allowed (a fault found later), and says so in the record
create or replace function public.package_feature_stage290(p_feat text, p_stage int, p_word text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $$
declare f public.package_features290; t timestamptz := clock_timestamp();
begin
  if not public.package_word_ok290(p_word) then return jsonb_build_object('ok', false, 'why', 'a_written_reason_is_needed'); end if;
  if p_stage is null or p_stage not between 0 and 4 then return jsonb_build_object('ok', false, 'why', 'unknown_step'); end if;
  perform pg_advisory_xact_lock(hashtextextended('package_log290', 0));
  select * into f from public.package_features290 where feat = p_feat for update;
  if not found then return jsonb_build_object('ok', false, 'why', 'unknown_feature'); end if;
  if p_stage = f.stage then return jsonb_build_object('ok', true, 'same', true, 'stage', f.stage); end if;
  if p_stage > f.stage + 1 then return jsonb_build_object('ok', false, 'why', 'one_step_at_a_time', 'next', f.stage + 1); end if;
  if not coalesce(p_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'from', f.stage, 'to', p_stage, 'reaches', to_jsonb(public.package_reach290(f.from_plan))); end if;
  perform set_config('anexo.p290_door', 'on', true);
  update public.package_features290 set stage = p_stage,
    backend_at = case when p_stage >= 1 then coalesce(backend_at, t) end, live_at = case when p_stage >= 2 then coalesce(live_at, t) end,
    screen_at = case when p_stage >= 3 then coalesce(screen_at, t) end, matched_at = case when p_stage >= 4 then coalesce(matched_at, t) end where feat = p_feat;
  perform public.package_note290('feature.stage', p_feat, btrim(p_word), jsonb_build_object('from', f.stage, 'to', p_stage));
  perform set_config('anexo.p290_door', '', true);
  return jsonb_build_object('ok', true, 'dry_run', false, 'from', f.stage, 'to', p_stage, 'reaches', to_jsonb(public.package_reach290(f.from_plan)));
end $$
$s0064$;
      if ax_done < 64 then ax_done := 64; end if;
    end if;
  end if;
  -- step 65 of 97
  if not ax_stop and (ax_done < 65) then
    if ax_done < 65 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0065$-- a feature moves to a lower package (more companies get it) or to a higher one; taking a live feature away from a package is refused unless it is said in plain words
create or replace function public.package_feature_package290(p_feat text, p_from text, p_word text, p_takes_away boolean default false, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $$
declare f public.package_features290; was text[]; will text[] := public.package_reach290(p_from); lose text[]; n int;
begin
  if not public.package_word_ok290(p_word) then return jsonb_build_object('ok', false, 'why', 'a_written_reason_is_needed'); end if;
  if will is null then return jsonb_build_object('ok', false, 'why', 'unknown_package'); end if;
  perform pg_advisory_xact_lock(hashtextextended('package_log290', 0));
  select * into f from public.package_features290 where feat = p_feat for update;
  if not found then return jsonb_build_object('ok', false, 'why', 'unknown_feature'); end if;
  if f.from_plan = p_from then return jsonb_build_object('ok', true, 'same', true); end if;
  was := public.package_reach290(f.from_plan);
  select array_agg(x) into lose from unnest(was) x where not (x = any (will));
  if lose is not null and f.feat = 'support.access' then return jsonb_build_object('ok', false, 'why', 'his_word_holds_support_access_with_its_three_packages'); end if;
  if lose is null and f.feat = 'support.access' then return jsonb_build_object('ok', false, 'why', 'his_word_holds_support_access_with_its_three_packages'); end if;
  if lose is not null and f.stage >= 2 and not coalesce(p_takes_away, false) then return jsonb_build_object('ok', false, 'why', 'this_takes_a_live_feature_away', 'from', to_jsonb(lose)); end if;
  if not coalesce(p_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'before', to_jsonb(was), 'after', to_jsonb(will)); end if;
  perform set_config('anexo.p290_door', 'on', true);
  update public.package_features290 set from_plan = p_from where feat = p_feat;
  delete from public.package_cards290 c where c.feat = p_feat and not (c.plan = any (will));
  if not exists (select 1 from public.package_cards290 c where c.plan = p_from and c.feat = p_feat) then
    select coalesce(max(pos), 0) + 1 into n from public.package_cards290 where plan = p_from;
    insert into public.package_cards290 (plan, pos, kind, feat, words) values (p_from, n, 'feature', p_feat, f.words);
  end if;
  perform public.package_note290('feature.package', p_feat, btrim(p_word), jsonb_build_object('before', to_jsonb(was), 'after', to_jsonb(will)));
  perform set_config('anexo.p290_door', '', true);
  return jsonb_build_object('ok', true, 'dry_run', false, 'before', to_jsonb(was), 'after', to_jsonb(will));
end $$
$s0065$;
      if ax_done < 65 then ax_done := 65; end if;
    end if;
  end if;
  -- step 66 of 97
  if not ax_stop and (ax_done < 66) then
    if ax_done < 66 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0066$-- a limit: a higher package never has less than a lower one, and a number held by an older table is changed there first
create or replace function public.package_limit_set290(p_plan text, p_key text, p_value numeric, p_unlimited boolean, p_shown text, p_word text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $$
declare n public.package_limit_names290; bad text; v numeric := case when coalesce(p_unlimited, false) then null else p_value end; old_ jsonb;
begin
  if not public.package_word_ok290(p_word) then return jsonb_build_object('ok', false, 'why', 'a_written_reason_is_needed'); end if;
  select * into n from public.package_limit_names290 where key = p_key;
  if not found or public.package_rank290(p_plan) is null then return jsonb_build_object('ok', false, 'why', 'unknown_limit_or_package'); end if;
  if (coalesce(p_unlimited, false) and p_value is not null) or (not coalesce(p_unlimited, false) and (p_value is null or p_value < 0 or p_value = 'NaN'::numeric)) or length(coalesce(p_shown, '')) not between 1 and 60 then
    return jsonb_build_object('ok', false, 'why', 'shape'); end if;
  if n.held_by <> 'E290' and public.package_older_value290(p_plan, p_key) is distinct from v then return jsonb_build_object('ok', false, 'why', 'change_it_in_' || n.held_by || '_first'); end if;
  perform pg_advisory_xact_lock(hashtextextended('package_log290', 0));
  select string_agg(x.plan, ', ') into bad from public.package_limits290 x where x.key = p_key and x.plan <> p_plan
     and case when public.package_rank290(x.plan) > public.package_rank290(p_plan) then not public.package_at_least290(x.value, v, n.better) else not public.package_at_least290(v, x.value, n.better) end;
  if bad is not null then return jsonb_build_object('ok', false, 'why', 'a_higher_package_would_have_less', 'against', bad); end if;
  select to_jsonb(x) into old_ from public.package_limits290 x where x.plan = p_plan and x.key = p_key;
  if not coalesce(p_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'before', old_); end if;
  perform set_config('anexo.p290_door', 'on', true);
  insert into public.package_limits290 (plan, key, value, unlimited, shown) values (p_plan, p_key, v, v is null, p_shown)
    on conflict (plan, key) do update set value = excluded.value, unlimited = excluded.unlimited, shown = excluded.shown;
  perform public.package_note290('limit.set', p_plan || '.' || p_key, btrim(p_word), jsonb_build_object('before', old_, 'value', v, 'shown', p_shown));
  perform set_config('anexo.p290_door', '', true);
  return jsonb_build_object('ok', true, 'dry_run', false, 'before', old_);
end $$
$s0066$;
      if ax_done < 66 then ax_done := 66; end if;
    end if;
  end if;
  -- step 67 of 97
  if not ax_stop and (ax_done < 67) then
    if ax_done < 67 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0067$-- is a at least as good as b? null = unlimited
create or replace function public.package_at_least290(a numeric, b numeric, better text) returns boolean language sql immutable set search_path = pg_catalog as $$
  select case when better = 'more' then a is null or (b is not null and a >= b) else (a is not null and (b is null or a <= b)) end
$$
$s0067$;
      if ax_done < 67 then ax_done := 67; end if;
    end if;
  end if;
  -- step 68 of 97
  if not ax_stop and (ax_done < 68) then
    if ax_done < 68 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0068$-- the same number as the older table holds it (null when it says unlimited); raises nothing when the older table is not in this database
create or replace function public.package_older_value290(p_plan text, p_key text) returns numeric language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare v numeric;
begin
  if p_key = 'users' then select c.seat_cap into v from public.package_seat_cap c where c.plan = p_plan;
  elsif p_key = 'storage_gb' then select f.storage_gb into v from public.package_fact f where f.plan = p_plan;
  elsif p_key = 'transfer_gb' then select f.pool_gb into v from public.package_fact f where f.plan = p_plan;
  elsif p_key = 'attachment_mb' then select f.attach_mb into v from public.package_fact f where f.plan = p_plan;
  elsif p_key = 'chat_file_gb' then select f.chat_file_gb into v from public.package_fact f where f.plan = p_plan;
  elsif p_key = 'mailboxes' then select case when f.own_domain_mailboxes then null else c.seat_cap end into v from public.package_fact f join public.package_seat_cap c using (plan) where f.plan = p_plan;
  elsif p_key = 'support_hours' and to_regclass('public.package_support_hours230') is not null then execute 'select hours from public.package_support_hours230 where plan = $1' into v using p_plan;
  elsif p_key = 'booking_links' and to_regprocedure('public.booking_link_cap246(text)') is not null then execute 'select public.booking_link_cap246($1)' into v using p_plan;
  elsif p_key = 'meeting_rooms' and to_regprocedure('public.calendar_room_cap_rule248(text)') is not null then execute 'select public.calendar_room_cap_rule248($1)' into v using p_plan;
  end if;
  return v;
end $$
$s0068$;
      if ax_done < 68 then ax_done := 68; end if;
    end if;
  end if;
  -- step 69 of 97
  if not ax_stop and (ax_done < 69) then
    if ax_done < 69 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0069$-- can the older table be asked at all in this database, and does it hold this package?
create or replace function public.package_older_there290(p_plan text, p_key text) returns boolean language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare ok boolean := false;
begin
  if p_key in ('users', 'mailboxes', 'storage_gb', 'transfer_gb', 'attachment_mb', 'chat_file_gb') then
    return exists (select 1 from public.package_fact f join public.package_seat_cap c using (plan) where f.plan = p_plan);
  elsif p_key = 'support_hours' then
    if to_regclass('public.package_support_hours230') is null then return false; end if;
    execute 'select exists (select 1 from public.package_support_hours230 where plan = $1)' into ok using p_plan; return ok;
  elsif p_key = 'booking_links' then
    -- E246 knew only Basic, Pro and Business; E248 taught it the rest. A package the older rule does not know is never compared
    if to_regprocedure('public.booking_link_known246(text)') is null then return false; end if;
    execute 'select public.booking_link_known246($1)' into ok using p_plan; return coalesce(ok, false);
  elsif p_key = 'meeting_rooms' then return to_regprocedure('public.calendar_room_cap_rule248(text)') is not null and public.package_rank290(p_plan) >= 3;
  end if;
  return false;
end $$
$s0069$;
      if ax_done < 69 then ax_done := 69; end if;
    end if;
  end if;
  -- step 70 of 97
  if not ax_stop and (ax_done < 70) then
    if ax_done < 70 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0070$-- 8) SUPPORT ACCESS (his 29 Dec 04:17 decisions, SA-2, SA-3, SA-4 and the database halves of SA-5 and SA-6) ----------------------------------------------------------------------------------------------
-- May support ask this company for this? One pure answer with its reason. It is asked again at the moment of the yes.
create or replace function public.support_access_may290(p_org uuid, p_scope text, p_consent uuid default null) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare open_ boolean := false;
begin
  -- his saved decision of 24 Nov rule 2 and 8: a request whose company is not resolved is never granted; the grant is checked against the company on the request, never an address
  if p_org is null then return jsonb_build_object('ok', false, 'why', 'company_not_resolved'); end if;
  if not exists (select 1 from public.support_scopes290 s where s.scope = p_scope and s.allowed) then return jsonb_build_object('ok', false, 'why', 'scope_never_allowed'); end if;
  if not public.package_has290(p_org, 'support.access') then return jsonb_build_object('ok', false, 'why', 'package_has_no_support_access'); end if;
  if to_regclass('cp.consent_inbox') is not null then
    -- one case at a time: a request that waits (at most a day) or a time that is still open holds the place
    execute 'select exists (select 1 from cp.consent_inbox i where i.org_id = $1 and i.consent_id is distinct from $2
               and ((i.status = ''requested'' and i.requested_at > clock_timestamp() - interval ''24 hours'') or (i.status = ''approved'' and upper(i.access_window) > clock_timestamp())))' into open_ using p_org, p_consent;
  end if;
  if open_ then return jsonb_build_object('ok', false, 'why', 'one_case_at_a_time'); end if;
  return jsonb_build_object('ok', true, 'minutes', (select s.minutes from public.support_scopes290 s where s.scope = p_scope));
end $$
$s0070$;
      if ax_done < 70 then ax_done := 70; end if;
    end if;
  end if;
  -- step 71 of 97
  if not ax_stop and (ax_done < 71) then
    if ax_done < 71 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0071$create or replace function public.support_receipt_add290(p_org uuid, p_consent uuid, p_kind text, p_case text, p_scope text, p_until timestamptz, p_what text) returns bigint
language plpgsql security definer set search_path = pg_catalog, public as $$
declare p public.support_receipts290; n public.support_receipts290;
begin
  perform pg_advisory_xact_lock(hashtextextended('support_receipts290:' || p_org::text, 0));
  select * into p from public.support_receipts290 where org_id = p_org order by seq desc limit 1;
  n.org_id := p_org; n.seq := coalesce(p.seq, 0) + 1; n.at := clock_timestamp(); n.consent_id := p_consent; n.kind := p_kind; n.case_ref := p_case; n.scope := p_scope; n.until_at := p_until; n.what := coalesce(p_what, '');
  n.prev256 := coalesce(p.line256, repeat('0', 64)); n.prev512 := coalesce(p.line512, repeat('0', 128));
  n.line256 := encode(sha256(convert_to(public.support_receipt_text290(n), 'UTF8')), 'hex'); n.line512 := encode(sha512(convert_to(public.support_receipt_text290(n), 'UTF8')), 'hex');
  perform set_config('anexo.p290_support', 'on', true);
  insert into public.support_receipts290 values (n.*);
  perform set_config('anexo.p290_support', '', true);
  return n.seq;
end $$
$s0071$;
      if ax_done < 71 then ax_done := 71; end if;
    end if;
  end if;
  -- step 72 of 97
  if not ax_stop and (ax_done < 72) then
    if ax_done < 72 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0072$-- the wall at the customer's own request table. The database owner's own session (an install with its selftest) is not a request of support; every login of a program is.
create or replace function public.support_wall290() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare a jsonb;
begin
  if pg_has_role(session_user, (select c.relowner from pg_class c where c.oid = tg_relid), 'MEMBER') then return new; end if;
  if tg_op = 'INSERT' or (new.status = 'approved' and old.status is distinct from 'approved') then
    if new.org_id is null then raise exception 'support access refused: company_not_resolved' using errcode = '42501'; end if;
    if nullif(btrim(coalesce(new.case_ref, '')), '') is null then raise exception 'support access refused: no_case' using errcode = '42501'; end if;
    perform pg_advisory_xact_lock(hashtextextended('support_access290:' || new.org_id::text, 0));
    a := public.support_access_may290(new.org_id, new.scope, new.consent_id);
    if not (a ->> 'ok')::boolean then raise exception 'support access refused: %', a ->> 'why' using errcode = '42501'; end if;
  end if;
  return new;
end $$
$s0072$;
      if ax_done < 72 then ax_done := 72; end if;
    end if;
  end if;
  -- step 73 of 97
  if not ax_stop and (ax_done < 73) then
    if ax_done < 73 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0073$create or replace function public.support_receipt290() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if pg_has_role(session_user, (select c.relowner from pg_class c where c.oid = tg_relid), 'MEMBER') then return null; end if;
  if tg_op = 'INSERT' then perform public.support_receipt_add290(new.org_id, new.consent_id, 'asked', new.case_ref, new.scope, null, '');
  elsif new.status is distinct from old.status and new.status in ('approved', 'denied', 'cancelled', 'revoked') then
    perform public.support_receipt_add290(new.org_id, new.consent_id, new.status, new.case_ref, new.scope, case when new.status in ('approved', 'revoked') then upper(new.access_window) end, '');
  end if;
  return null;
end $$
$s0073$;
      if ax_done < 73 then ax_done := 73; end if;
    end if;
  end if;
  -- step 74 of 97
  if not ax_stop and (ax_done < 74) then
    if ax_done < 74 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0074$do $c$ begin
  if to_regclass('cp.consent_inbox') is null then raise notice 'E290: the consent tables (AD25) are not in this database; the support wall is put up when E290 runs after them'; return; end if;
  drop trigger if exists support_wall290 on cp.consent_inbox;
  create trigger support_wall290 before insert or update on cp.consent_inbox for each row execute function public.support_wall290();
  alter table cp.consent_inbox enable always trigger support_wall290;
  drop trigger if exists support_receipt290 on cp.consent_inbox;
  create trigger support_receipt290 after insert or update on cp.consent_inbox for each row execute function public.support_receipt290();
  alter table cp.consent_inbox enable always trigger support_receipt290;
end $c$
$s0074$;
      if ax_done < 74 then ax_done := 74; end if;
    end if;
  end if;
  -- step 75 of 97
  if not ax_stop and (ax_done < 75) then
    if ax_done < 75 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0075$-- a look of support: written BEFORE anything is shown, and refused when the open time is over, ended, or the thing asked for is outside the yes
create or replace function public.support_look290(p_consent uuid, p_what text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record; s bigint;
begin
  if p_what is null or p_what not in ('details', 'headers') then return jsonb_build_object('ok', false, 'why', 'never_allowed'); end if;
  if to_regclass('cp.consent_inbox') is null then return jsonb_build_object('ok', false, 'why', 'not_open'); end if;
  execute 'select i.org_id, i.case_ref, i.scope, i.status, upper(i.access_window) as until_at from cp.consent_inbox i where i.consent_id = $1 for share' into r using p_consent;
  if r.org_id is null or r.status <> 'approved' or r.until_at is null or r.until_at <= clock_timestamp() then return jsonb_build_object('ok', false, 'why', 'not_open'); end if;
  if not public.package_has290(r.org_id, 'support.access') or not exists (select 1 from public.support_scopes290 x where x.scope = r.scope and x.allowed) then return jsonb_build_object('ok', false, 'why', 'not_open'); end if;
  if p_what = 'headers' and r.scope <> 'headers' then return jsonb_build_object('ok', false, 'why', 'outside_the_yes'); end if;
  s := public.support_receipt_add290(r.org_id, p_consent, 'looked', r.case_ref, r.scope, r.until_at, p_what);
  return jsonb_build_object('ok', true, 'line', s, 'until', r.until_at, 'case_ref', r.case_ref);
end $$
$s0075$;
      if ax_done < 75 then ax_done := 75; end if;
    end if;
  end if;
  -- step 76 of 97
  if not ax_stop and (ax_done < 76) then
    if ax_done < 76 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0076$-- the engine's list of requests whose mail to the admins has not gone out, and the stamp that it went (set once)
create or replace function public.support_due290(p_limit int default 20) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select coalesce(jsonb_agg(jsonb_build_object('org', d.org_id, 'line', d.seq, 'case_ref', d.case_ref, 'asked_at', d.at, 'words', d.words, 'to', d.mails) order by d.at), '[]'::jsonb) from (
    select r.org_id, r.seq, r.case_ref, r.at, s.words,
           (select coalesce(jsonb_agg(distinct lower(m.email)), '[]'::jsonb) from public.org_members m where m.org_id = r.org_id and m.email is not null and lower(m.role::text) in ('owner', 'admin') and coalesce(m.status::text, 'active') = 'active') as mails
      from public.support_receipts290 r join public.support_scopes290 s using (scope) where r.kind = 'asked' and r.mailed_at is null and r.at > clock_timestamp() - interval '24 hours'
     order by r.at limit least(greatest(coalesce(p_limit, 20), 1), 100)) d
$$
$s0076$;
      if ax_done < 76 then ax_done := 76; end if;
    end if;
  end if;
  -- step 77 of 97
  if not ax_stop and (ax_done < 77) then
    if ax_done < 77 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0077$-- every line that still waits for the engine's two signatures, with the exact text that is signed (never what a message says)
create or replace function public.support_unsigned290(p_limit int default 50) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select coalesce(jsonb_agg(jsonb_build_object('org', d.org_id, 'line', d.seq, 'text', public.support_receipt_text290(d)) order by d.at), '[]'::jsonb) from (select * from public.support_receipts290 where sig is null order by at limit least(greatest(coalesce(p_limit, 50), 1), 200)) d
$$
$s0077$;
      if ax_done < 77 then ax_done := 77; end if;
    end if;
  end if;
  -- step 78 of 97
  if not ax_stop and (ax_done < 78) then
    if ax_done < 78 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0078$create or replace function public.support_stamp290(p_org uuid, p_seq bigint, p_sig text, p_mailed boolean) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare r public.support_receipts290;
begin
  if p_sig is not null and not coalesce(public.mail_trust_sig_shape273(p_sig), false) then return jsonb_build_object('ok', false, 'why', 'signature_shape'); end if;
  select * into r from public.support_receipts290 where org_id = p_org and seq = p_seq for update;
  if not found then return jsonb_build_object('ok', false, 'why', 'no_such_line'); end if;
  perform set_config('anexo.p290_support', 'on', true);
  update public.support_receipts290 set sig = coalesce(sig, p_sig), mailed_at = case when coalesce(p_mailed, false) then coalesce(mailed_at, clock_timestamp()) else mailed_at end where org_id = p_org and seq = p_seq;
  perform set_config('anexo.p290_support', '', true);
  return jsonb_build_object('ok', true);
end $$
$s0078$;
      if ax_done < 78 then ax_done := 78; end if;
    end if;
  end if;
  -- step 79 of 97
  if not ax_stop and (ax_done < 79) then
    if ax_done < 79 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0079$-- the company's own receipts, for its owner or admin only
create or replace function public.support_receipts_of290(p_org uuid, p_user uuid, p_limit int default 50) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
begin
  if coalesce(public.org_role224(p_org, p_user), '') not in ('owner', 'admin') then return jsonb_build_object('ok', false, 'why', 'owner_or_admin_only'); end if;
  return jsonb_build_object('ok', true, 'verifies', public.support_verify290(p_org), 'lines', (select coalesce(jsonb_agg(jsonb_build_object('line', r.seq, 'at', r.at, 'kind', r.kind, 'case_ref', r.case_ref,
    'scope', r.scope, 'until', r.until_at, 'what', r.what, 'line256', r.line256, 'line512', r.line512, 'sig', r.sig) order by r.seq desc), '[]'::jsonb)
    from (select * from public.support_receipts290 x where x.org_id = p_org order by x.seq desc limit least(greatest(coalesce(p_limit, 50), 1), 200)) r));
end $$
$s0079$;
      if ax_done < 79 then ax_done := 79; end if;
    end if;
  end if;
  -- step 80 of 97
  if not ax_stop and (ax_done < 80) then
    if ax_done < 80 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0080$create or replace function public.support_verify290(p_org uuid) returns boolean language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare r public.support_receipts290; p256 text := repeat('0', 64); p512 text := repeat('0', 128); want bigint := 1;
begin
  for r in select * from public.support_receipts290 where org_id = p_org order by seq loop
    if r.seq <> want or r.prev256 <> p256 or r.prev512 <> p512 or r.line256 <> encode(sha256(convert_to(public.support_receipt_text290(r), 'UTF8')), 'hex')
       or r.line512 <> encode(sha512(convert_to(public.support_receipt_text290(r), 'UTF8')), 'hex') then return false; end if;
    p256 := r.line256; p512 := r.line512; want := want + 1;
  end loop;
  return true;
end $$
$s0080$;
      if ax_done < 80 then ax_done := 80; end if;
    end if;
  end if;
  -- step 81 of 97
  if not ax_stop and (ax_done < 81) then
    if ax_done < 81 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0081$-- 9) THE CENSUS OF DRIFT -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- rights and walls only (asked by the guard after every change of the database, so it stays light and never depends on a data row)
create or replace function public.package_rights290() returns table (what text) language sql stable security definer set search_path = pg_catalog, public as $$
  with t(tbl) as (select unnest(array['package_ladder290', 'package_features290', 'package_cards290', 'package_prices290', 'package_limit_names290', 'package_limits290', 'package_demos290', 'package_footer290',
                                      'package_area_tech290', 'support_scopes290', 'package_log290', 'support_receipts290'])),
  r(role) as (select rolname from pg_roles where rolname in ('anon', 'authenticated', 'service_role', 'cp_lookup', 'cp_consent_customer')),
  open_(sig) as (select unnest(array['package_of_company290', 'package_has290', 'package_limit290', 'package_card290', 'package_prices_json290', 'package_why290', 'package_gain290', 'package_head290', 'package_proof290',
                                     'package_verify290', 'package_census290', 'package_audit290', 'support_access_may290', 'support_look290', 'support_due290', 'support_unsigned290', 'support_stamp290', 'support_receipts_of290']))
  select 'missing:' || t.tbl from t where to_regclass('public.' || t.tbl) is null
  union all select 'right:' || r.role || ' may touch ' || t.tbl from t cross join r where to_regclass('public.' || t.tbl) is not null and has_table_privilege(r.role, 'public.' || t.tbl, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE')
  union all select 'wall:row level security is not forced on ' || c.relname from pg_class c join t on c.oid = to_regclass('public.' || t.tbl) where not (c.relrowsecurity and c.relforcerowsecurity)
  union all select 'wall:the deny policy left ' || t.tbl from t where to_regclass('public.' || t.tbl) is not null and not exists (select 1 from pg_policy p where p.polrelid = to_regclass('public.' || t.tbl) and p.polname = 'deny290' and not p.polpermissive)
  union all select 'wall:' || g.n || ' is off on ' || t.tbl from t cross join (values ('wall290'), ('wall_empty290')) g(n) where to_regclass('public.' || t.tbl) is not null
     and not exists (select 1 from pg_trigger x where x.tgrelid = to_regclass('public.' || t.tbl) and x.tgname = g.n and x.tgenabled = 'A')
  union all select 'wall:' || g.n || ' is off on the support request table' from (values ('support_wall290'), ('support_receipt290')) g(n) where to_regclass('cp.consent_inbox') is not null
     and not exists (select 1 from pg_trigger x where x.tgrelid = to_regclass('cp.consent_inbox') and x.tgname = g.n and x.tgenabled = 'A')
  union all select 'right:' || r.role || ' may run ' || p.proname from pg_proc p cross join r where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(package|support)_.*290$'
     and has_function_privilege(r.role, p.oid, 'EXECUTE') and not (r.role = 'service_role' and p.proname in (select sig from open_))
$$
$s0081$;
      if ax_done < 81 then ax_done := 81; end if;
    end if;
  end if;
  -- step 82 of 97
  if not ax_stop and (ax_done < 82) then
    if ax_done < 82 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0082$create or replace function public.package_drift290() returns table (what text) language sql stable security definer set search_path = pg_catalog, public as $$
  select x.what from public.package_rights290() x
  union all select 'record:' || (v ->> 'broken_at') from (select public.package_verify290() v) q where not (v ->> 'ok')::boolean
  union all select 'state:the packages were changed past their doors' from (select public.package_verify290() v) q where (v ->> 'ok')::boolean and not (v ->> 'state_recorded')::boolean
  -- a higher package never has less (property over every pair)
  union all select 'ladder:' || a.plan || ' lost ' || e.feat || ' of ' || b.plan from public.package_ladder290 a join public.package_ladder290 b on b.rank < a.rank cross join lateral public.package_effective290(b.plan) e
     where not exists (select 1 from public.package_features290 f join public.package_ladder290 l on l.plan = f.from_plan where f.feat = e.feat and l.rank <= a.rank)
  union all select 'ladder:' || a.plan || ' has less ' || x.key || ' than ' || b.plan from public.package_ladder290 a join public.package_ladder290 b on b.rank < a.rank cross join lateral public.package_effective_limits290(b.plan) y
     join lateral public.package_effective_limits290(a.plan) x on x.key = y.key where not public.package_at_least290(x.value, y.value, x.better)
  -- parity with the older tables (only where they are in this database and hold the package)
  union all select 'parity:' || l.plan || ' ' || e.key || ' is ' || coalesce(e.value::text, 'unlimited') || ' here and ' || coalesce(public.package_older_value290(l.plan, e.key)::text, 'unlimited') || ' in ' || n.held_by
     from public.package_ladder290 l cross join lateral public.package_effective_limits290(l.plan) e join public.package_limit_names290 n on n.key = e.key
     where n.held_by <> 'E290' and public.package_older_there290(l.plan, e.key) and public.package_older_value290(l.plan, e.key) is distinct from e.value
  union all select 'cards:' || c.plan || ' line ' || c.pos || ' and its feature differ' from public.package_cards290 c join public.package_features290 f using (feat)
     where c.words <> f.words or public.package_rank290(c.plan) < public.package_rank290(f.from_plan)
  union all select 'cards:' || f.feat || ' stands on no card' from public.package_features290 f where not exists (select 1 from public.package_cards290 c where c.feat = f.feat and c.plan = f.from_plan)
  union all select 'footer:' || x from public.package_footer_diff290() x
  union all select 'support:the content rule left the table' where not exists (select 1 from pg_constraint where conname = 'support_content_never290')
  union all select 'support:support access left its three packages' where (select f.from_plan from public.package_features290 f where f.feat = 'support.access') is distinct from 'business_pro'
  union all select 'support:a broken receipt chain' where exists (select 1 from (select distinct org_id from public.support_receipts290) o where not public.support_verify290(o.org_id))
  union all select 'order:the step rule left the table' where not exists (select 1 from pg_constraint where conname = 'package_order290')
$$
$s0082$;
      if ax_done < 82 then ax_done := 82; end if;
    end if;
  end if;
  -- step 83 of 97
  if not ax_stop and (ax_done < 83) then
    if ax_done < 83 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0083$-- the footer here against E280, word for word (the version number of the database itself is held by E280, which reads it from the running server)
create or replace function public.package_footer_diff290() returns setof text language plpgsql stable security definer set search_path = pg_catalog, public as $$
begin
  if to_regprocedure('public.footer_lines280()') is null then return; end if;
  return query execute 'select ''line '' || coalesce(a.line_no, b.line_no) from public.package_footer290 a full join public.footer_lines280() b using (line_no)
    where a.where_text is distinct from b.where_text or regexp_replace(a.what_text, ''PostgreSQL [0-9]+'', ''PostgreSQL'') is distinct from regexp_replace(b.what_text, ''PostgreSQL [0-9]+'', ''PostgreSQL'')';
end $$
$s0083$;
      if ax_done < 83 then ax_done := 83; end if;
    end if;
  end if;
  -- step 84 of 97
  if not ax_stop and (ax_done < 84) then
    if ax_done < 84 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0084$-- numbers only, for the founder and the Hub: never a name, an address or a company id
create or replace function public.package_census290() returns jsonb language sql stable security definer set search_path = pg_catalog, public set statement_timeout = '20s' as $$
  select jsonb_build_object(
    'packages', (select count(*) from public.package_ladder290), 'features', (select count(*) from public.package_features290), 'card_lines', (select count(*) from public.package_cards290),
    'price_rows', (select count(*) from public.package_prices290),
    'steps', (select jsonb_object_agg(s.stage, s.n) from (select stage, count(*) n from public.package_features290 group by stage) s),
    'companies', (select coalesce(jsonb_object_agg(q.plan, q.n), '{}'::jsonb) from (select coalesce(p.plan, 'none') as plan, count(*) n from public.organisations o left join lateral public.package_seat_plan238(o.id) p on true group by 1) q),
    'support_lines', (select count(*) from public.support_receipts290), 'support_waiting_mail', (select count(*) from public.support_receipts290 where kind = 'asked' and mailed_at is null),
    'drift', (select count(*) from public.package_drift290()))
$$
$s0084$;
      if ax_done < 84 then ax_done := 84; end if;
    end if;
  end if;
  -- step 85 of 97
  if not ax_stop and (ax_done < 85) then
    if ax_done < 85 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0085$create or replace function public.package_audit290() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', v.ok and d.n = 0 and h.ok, 'record', v.ok, 'drift', d.n, 'first', d.first, 'proof', h.ok)
    from (select (public.package_verify290() ->> 'ok')::boolean as ok) v, (select count(*) n, min(what) as first from public.package_drift290()) d,
         (select coalesce((public.package_proof290((select max(seq) from public.package_log290)) ->> 'ok')::boolean, false) as ok) h
$$
$s0085$;
      if ax_done < 85 then ax_done := 85; end if;
    end if;
  end if;
  -- step 86 of 97
  if not ax_stop and (ax_done < 86) then
    if ax_done < 86 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0086$-- 10) THE GUARD: A WALL, A DOOR OR A TABLE OF THIS FILE CHANGES ONLY DURING THE E290 INSTALL ----------------------------------------------------------------------------------------------------------------
create or replace function public.package_ddl_guard290() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record; v text;
begin
  if coalesce(current_setting('anexo.p290_door', true), '') = 'on' and pg_has_role(session_user, (select c.relowner from pg_class c where c.oid = 'public.package_log290'::regclass), 'MEMBER') then return; end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.object_identity ~ '(package_[a-z_]*290|support_[a-z_]*290|(wall|wall_empty|deny|owner)290)' then
      raise exception 'E290 guard: % on % is allowed only during the E290 install', r.command_tag, r.object_identity using errcode = 'P0E90';
    end if;
  end loop;
  -- a GRANT carries no object name, and a wall can be switched off through another name: the rights are read after the statement, and a statement that opened one is refused
  select string_agg(x.what, '; ') into v from public.package_rights290() x;
  if v is not null then raise exception 'E290 guard: this statement would open a right or a wall of the packages (%); it is refused. Run the SQL line again if this was there before.', left(v, 300) using errcode = 'P0E90'; end if;
end $$
$s0086$;
      if ax_done < 86 then ax_done := 86; end if;
    end if;
  end if;
  -- step 87 of 97
  if not ax_stop and (ax_done < 87) then
    if ax_done < 87 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0087$create or replace function public.package_drop_guard290() returns event_trigger language plpgsql set search_path = pg_catalog, public as $$
declare r record;
begin
  if coalesce(current_setting('anexo.p290_door', true), '') = 'on' then return; end if;
  for r in select * from pg_event_trigger_dropped_objects() loop
    if r.object_identity ~ '(package_[a-z_]*290|support_[a-z_]*290|(wall|wall_empty|deny|owner)290)' then
      raise exception 'E290 guard: % may not be dropped outside the E290 install', r.object_identity using errcode = 'P0E90';
    end if;
  end loop;
end $$
$s0087$;
      if ax_done < 87 then ax_done := 87; end if;
    end if;
  end if;
  -- step 88 of 97
  if not ax_stop and (ax_done < 88) then
    if ax_done < 88 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0088$-- 11) RIGHTS (after the last function, through the retry helper: "tuple concurrently updated" is tried again) --------------------------------------------------------------------------------------------------
do $p$ declare fns text; api text; tbls text; who text; begin
  -- one command for all functions and one for all tables: the same rights as before, far fewer wake-ups of the older guards
  select 'public' || coalesce(string_agg(', ' || quote_ident(r), '' order by r), '') into who
    from unnest(array['anon', 'authenticated', 'service_role', 'cp_lookup', 'cp_consent_customer']) r where exists (select 1 from pg_roles where rolname = r);
  select string_agg(p.oid::regprocedure::text, ', ' order by p.oid::regprocedure::text),
         string_agg(p.oid::regprocedure::text, ', ' order by p.oid::regprocedure::text) filter (where p.proname in ('package_of_company290', 'package_has290', 'package_limit290', 'package_card290', 'package_prices_json290', 'package_why290', 'package_gain290', 'package_head290', 'package_proof290', 'package_verify290',
                      'package_census290', 'package_audit290', 'support_access_may290', 'support_look290', 'support_due290', 'support_unsigned290', 'support_stamp290', 'support_receipts_of290'))
    into fns, api from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(package|support)_.*290$';
  perform pg_temp.e290_ddl(format('revoke all on function %s from %s', fns, who));
  if api is not null and exists (select 1 from pg_roles where rolname = 'service_role') then
    perform pg_temp.e290_ddl(format('grant execute on function %s to service_role', api));
  end if;
  select string_agg(format('public.%I', t), ', ') into tbls
    from unnest(array['package_ladder290', 'package_features290', 'package_cards290', 'package_prices290', 'package_limit_names290', 'package_limits290', 'package_demos290', 'package_footer290',
                      'package_area_tech290', 'support_scopes290', 'package_log290', 'support_receipts290']) t;
  perform pg_temp.e290_ddl(format('revoke all on %s from %s', tbls, who));
end $p$
$s0088$;
      if ax_done < 88 then ax_done := 88; end if;
    end if;
  end if;
  -- step 89 of 97
  if not ax_stop and (ax_done < 89) then
    if ax_done < 89 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0089$-- 12) THE INSTALL LINE OF THE RECORD (only when the state is not the last recorded one) -------------------------------------------------------------------------------------------------------------------------
do $l$ declare v jsonb := public.package_verify290(); begin
  if not (v ->> 'ok')::boolean and (v ->> 'broken_at')::int > 0 then raise exception 'E290: the package record is broken at line %; nothing is written over it', v ->> 'broken_at' using errcode = 'P0E90'; end if;
  perform set_config('anexo.p290_past_door', '', false);
  if (v ->> 'ok')::boolean and not (v ->> 'state_recorded')::boolean then
    -- a cell was changed past its door (the walls were off). It is never written into the record as if it were right: the CHECK file names it and a person decides
    perform set_config('anexo.p290_past_door', 'yes', false);
    raise warning 'E290: the packages were changed past their doors since the last record line; nothing is recorded over it, the CHECK file shows it';
  elsif not (v ->> 'ok')::boolean then
    perform public.package_note290('install', 'E290', 'first install: the cards, the price table, the limits, the demos and the footer as they stand',
      jsonb_build_object('features', (select count(*) from public.package_features290), 'card_lines', (select count(*) from public.package_cards290), 'price_rows', (select count(*) from public.package_prices290)));
  end if;
end $l$
$s0089$;
      if ax_done < 89 then ax_done := 89; end if;
    end if;
  end if;
  -- step 90 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 90 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0090$-- 13) SELFTEST WITH REFUSALS (everything it writes is rolled back) -------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e290_ok(b boolean, what text) returns void language plpgsql as $t$ begin if b is not true then raise exception 'E290 selftest failed: %', what; end if; end $t$
$s0090$;
      if ax_done < 90 then ax_done := 90; end if;
    end if;
  end if;
  -- step 91 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 91 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0091$create or replace function pg_temp.e290_no(stmt text, what text) returns void language plpgsql as $t$
begin begin execute stmt; exception when others then return; end; raise exception 'E290 selftest failed: REFUSAL expected for %', what; end $t$
$s0091$;
      if ax_done < 91 then ax_done := 91; end if;
    end if;
  end if;
  -- step 92 of 97
  if not ax_stop and (ax_done < 92) then
    if ax_done < 92 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0092$do $s$
declare a jsonb; n int := 0; o uuid; u uuid; first_ boolean; k text; b text; lv text := (select feat from public.package_features290 where stage = 0 and from_plan = 'business' order by feat limit 1);
begin
  first_ := not exists (select 1 from public.package_log290 where kind <> 'install');
  begin
    -- word for word: the database against the generator's own rows
    perform pg_temp.e290_ok((select count(*) from public.package_ladder290) >= 6, 'the six packages stand'); n := n + 1;
    if first_ then
      perform pg_temp.e290_ok(not exists (select 1 from pkg_seed_card s left join lateral public.package_card290(s.plan) c on c.pos = s.pos where c.shown is distinct from s.shown), 'every card line comes back exactly as the page shows it'); n := n + 1;
      perform pg_temp.e290_ok(not exists ((table pkg_seed_price except table public.package_prices290) union all (table public.package_prices290 except table pkg_seed_price)), 'the price table is word for word the same'); n := n + 1;
      perform pg_temp.e290_ok((select count(*) from public.package_cards290) = (select count(*) from pkg_seed_card), 'no card line more and none less'); n := n + 1;
    end if;
    perform pg_temp.e290_ok(not exists (select 1 from public.package_cards290 c where c.words ~* '\mlocked\M'), 'no line of a card says locked'); n := n + 1;
    -- the packages build on each other
    perform pg_temp.e290_ok(exists (select 1 from public.package_effective290('business_max') where feat = 'calendar.find_a_time_for_everyone'), 'Max has what Basic has'); n := n + 1;
    perform pg_temp.e290_ok(not exists (select 1 from public.package_effective290('basic') where from_plan <> 'basic'), 'Basic never has a line of a higher package'); n := n + 1;
    perform pg_temp.e290_ok((select count(*) from public.package_effective290('business_pro') where area = 'company' and words ~ 'users — no per-user') = 1, 'one line about users, the strongest'); n := n + 1;
    perform pg_temp.e290_ok((select words from public.package_effective290('business_pro') where words ~ 'users — no per-user') like 'Up to 570%', 'and it is the package''s own'); n := n + 1;
    perform pg_temp.e290_ok(exists (select 1 from public.package_effective290('pro') where words = 'Undo send (30s)' and replaced), 'the words that are not a number stay when a number is replaced'); n := n + 1;
    perform pg_temp.e290_ok(not exists (select 1 from public.package_effective290('nothing')), 'an unknown package has nothing'); n := n + 1;
    perform pg_temp.e290_ok((select shown from public.package_effective_limits290('business_max') where key = 'trusted_devices') = 'No limit', 'a limit not written for Max comes from the package below'); n := n + 1;
    perform pg_temp.e290_ok((select value from public.package_effective_limits290('business_premium') where key = 'support_hours') = 12, 'less is better for the answer time'); n := n + 1;
    perform pg_temp.e290_ok(public.package_at_least290(null, 5, 'more') and not public.package_at_least290(5, null, 'more') and public.package_at_least290(12, 24, 'less') and not public.package_at_least290(null, 24, 'less'), 'the comparison knows unlimited'); n := n + 1;
    perform pg_temp.e290_ok(not exists (select 1 from public.package_drift290() where what like 'ladder:%'), 'PROPERTY over every pair: a higher package never has less'); n := n + 1;
    perform pg_temp.e290_ok(not exists (select 1 from public.package_drift290() where what like 'parity:%'), 'PARITY with E201, E230, E246 and E248'); n := n + 1;
    perform pg_temp.e290_ok(not exists (select 1 from public.package_drift290() where what like 'footer:%'), 'PARITY with the footer law E280'); n := n + 1;
    perform pg_temp.e290_ok((select count(*) from public.package_area_tech290 where line_no in (1, 2)) = 22, 'every area runs on the kernel and on WebTransport primary, HTTP/3 fallback'); n := n + 1;
    perform pg_temp.e290_ok(jsonb_array_length(public.package_gain290('business', 'business_pro') -> 'adds') > 20 and public.package_gain290('business_pro', 'business') is null, 'what a move up adds, and nothing for a move down'); n := n + 1;
    perform pg_temp.e290_ok(public.package_why290('basic', 'support.access') is null and public.package_why290('business_max', 'support.access') ->> 'from' = 'Business Pro', 'a feature a package does not have is not explained'); n := n + 1;
    -- the record
    a := public.package_verify290();
    perform pg_temp.e290_ok((a ->> 'ok')::boolean and ((a ->> 'state_recorded')::boolean or current_setting('anexo.p290_past_door', true) = 'yes'), 'the record verifies and holds the hash of the state as it is'); n := n + 1;
    perform pg_temp.e290_ok((public.package_proof290(1) ->> 'ok')::boolean and public.package_proof290(1) ->> 'root' = public.package_head290() ->> 'root', 'RFC 9162: line 1 is proven inside the head'); n := n + 1;
    perform pg_temp.e290_ok(public.package_proof290(999999) ->> 'why' = 'no_such_line' and public.package_proof290(null) ->> 'why' = 'no_such_line', 'no proof for a line that is not there'); n := n + 1;
    -- the doors: dry run, reason, order
    perform set_config('anexo.p290_door', '', true);
    perform pg_temp.e290_ok(public.package_feature_stage290(lv, 1, 'short') ->> 'why' = 'a_written_reason_is_needed', 'no change without a written reason'); n := n + 1;
    perform pg_temp.e290_ok(public.package_feature_stage290(lv, 3, 'a try to skip two steps') ->> 'why' = 'one_step_at_a_time', 'HIS ORDER: no step is skipped'); n := n + 1;
    a := public.package_feature_stage290(lv, 1, 'selftest dry run of the first step');
    perform pg_temp.e290_ok((a ->> 'dry_run')::boolean and (select stage from public.package_features290 where feat = lv) = 0, 'a dry run changes nothing'); n := n + 1;
    a := public.package_feature_stage290(lv, 1, 'selftest: the backend is ready', true);
    perform pg_temp.e290_ok(a ->> 'to' = '1' and (select stage from public.package_features290 where feat = lv) = 1 and (select kind from public.package_log290 order by seq desc limit 1) = 'feature.stage', 'a step is written with its record line'); n := n + 1;
    a := public.package_feature_stage290(lv, 2, 'selftest: the feature is live', true);
    a := public.package_feature_stage290(lv, 3, 'selftest: it is on the screens', true);
    perform pg_temp.e290_ok((select shown from public.package_card290('business') where feat = lv) !~ '^~ ', '"Coming soon" leaves the card when the feature is on the screens'); n := n + 1;
    a := public.package_feature_add290('crm.selftest_new_feature', 'crm', 'Selftest feature for Business and above', 'business', '{}', 'selftest: a new feature is added', true);
    perform pg_temp.e290_ok((select count(*) from public.package_ladder290 l where exists (select 1 from public.package_effective290(l.plan) e where e.feat = 'crm.selftest_new_feature')) = 4, 'one new row reaches four packages by itself'); n := n + 1;
    perform pg_temp.e290_ok(public.package_feature_add290('crm.selftest_two', 'crm', 'SELFTEST feature for business and above', 'pro', '{}', 'selftest: the same words again', true) ->> 'why' = 'already_there', 'the same words twice are refused'); n := n + 1;
    a := public.package_feature_package290('crm.selftest_new_feature', 'pro', 'selftest: Pro gets it too', false, true);
    perform pg_temp.e290_ok(jsonb_array_length(a -> 'after') = 5, 'a feature moved to a lower package reaches one more'); n := n + 1;
    perform pg_temp.e290_ok(public.package_feature_package290('support.access', 'business', 'selftest: a wider support access', false, true) ->> 'why' like 'his_word%', 'support access stays with its three packages'); n := n + 1;
    perform pg_temp.e290_ok(public.package_feature_package290('calendar.meeting_cost', 'business', 'selftest: take it from Pro', false, true) ->> 'why' = 'this_takes_a_live_feature_away', 'a live feature is not taken away by mistake'); n := n + 1;
    perform pg_temp.e290_ok(public.package_limit_set290('business', 'pipelines', 999999, false, '999999', 'selftest: more than Business Pro', true) ->> 'why' = 'a_higher_package_would_have_less', 'a lower package never gets more than a higher one'); n := n + 1;
    if public.package_older_there290('business', 'users') then
      perform pg_temp.e290_ok(public.package_limit_set290('business', 'users', 61, false, '61', 'selftest: past the older table', true) ->> 'why' = 'change_it_in_E201_first', 'a number held by an older table is changed there first'); n := n + 1;
    end if;
    perform pg_temp.e290_ok(public.package_limit_set290('business_premium', 'open_tasks', 'NaN'::numeric, false, 'x', 'selftest: not a number', true) ->> 'why' = 'shape', 'NaN is not a limit'); n := n + 1;
    a := public.package_limit_set290('business', 'web_forms', 4, false, '4', 'selftest: four forms', true);
    perform pg_temp.e290_ok((a ->> 'ok')::boolean and (public.package_verify290() ->> 'ok')::boolean and (select kind from public.package_log290 order by seq desc limit 1) = 'limit.set', 'a limit is set with its record line'); n := n + 1;
    -- refusals of the walls
    perform pg_temp.e290_no('update public.package_features290 set stage = 4', 'a write past the door');
    perform pg_temp.e290_no('delete from public.package_limits290', 'a limit removed past the door');
    perform pg_temp.e290_no('do $x$ begin perform set_config(''anexo.p290_door'', ''on'', true); update public.package_features290 set stage = 4 where stage = 0; end $x$', 'a step skipped even with the switch on: the rule is in the table');
    perform pg_temp.e290_no('do $x$ begin perform set_config(''anexo.p290_door'', ''on'', true); update public.support_scopes290 set allowed = true, minutes = 15 where scope = ''content''; end $x$', 'MESSAGE CONTENT opened even with the switch on');
    perform pg_temp.e290_no('do $x$ begin perform set_config(''anexo.p290_door'', ''on'', true); update public.package_log290 set word = ''changed after the fact''; end $x$', 'a record line changed');
    perform pg_temp.e290_no('do $x$ begin perform set_config(''anexo.p290_door'', ''on'', true); insert into public.package_log290 select seq + 1, at, kind, subject, word, detail, state256, state512, line256, line512, line256, line512 from public.package_log290 order by seq desc limit 1; end $x$', 'a record line with borrowed hashes');
    perform pg_temp.e290_no('truncate public.package_cards290', 'the cards emptied');
    foreach k in array array['anon', 'authenticated', 'service_role'] loop
      if exists (select 1 from pg_roles where rolname = k) then
        perform pg_temp.e290_no(format('do $x$ begin perform set_config(''anexo.p290_door'', ''on'', true); execute ''set local role %s''; update public.package_limits290 set value = 1; end $x$', k), k || ' writing a limit with a forged switch');
        perform pg_temp.e290_no(format('do $x$ begin execute ''set local role %s''; perform public.package_feature_stage290(''support.access'', 4, ''forged by a client role'', true); end $x$', k), k || ' running a changing door');
      end if;
    end loop;
    -- support access rules
    perform pg_temp.e290_ok(public.support_access_may290(gen_random_uuid(), 'content') ->> 'why' = 'scope_never_allowed', 'message content is never allowed, whoever asks'); n := n + 1;
    perform pg_temp.e290_ok(public.support_access_may290(gen_random_uuid(), 'metadata') ->> 'why' = 'package_has_no_support_access', 'an unknown company has no support access'); n := n + 1;
    perform pg_temp.e290_ok(public.support_look290(gen_random_uuid(), 'details') ->> 'why' = 'not_open' and public.support_look290(gen_random_uuid(), 'content') ->> 'why' = 'never_allowed', 'no look without an open yes, and never at content'); n := n + 1;
    perform pg_temp.e290_ok(not public.package_has290(gen_random_uuid(), 'support.access') and not public.package_has290(null, 'mail.email_templates') and not public.package_has290(gen_random_uuid(), null), 'anything unknown is no'); n := n + 1;
    perform pg_temp.e290_ok(public.package_of_company290(gen_random_uuid(), gen_random_uuid()) ->> 'why' = 'not_a_member', 'a stranger learns nothing about a company'); n := n + 1;
    o := gen_random_uuid(); u := gen_random_uuid();
    perform public.support_receipt_add290(o, u, 'asked', 'CASE-0001', 'metadata', null, ''); perform public.support_receipt_add290(o, u, 'approved', 'CASE-0001', 'metadata', now() + interval '1 hour', '');
    perform pg_temp.e290_ok(public.support_verify290(o) and (select count(*) from public.support_receipts290 where org_id = o) = 2, 'receipts chain per company'); n := n + 1;
    perform pg_temp.e290_ok(exists (select 1 from jsonb_array_elements(public.support_unsigned290(200)) x where x ->> 'org' = o::text and (x ->> 'line')::int = 1 and x ->> 'text' like 'anexo-support-access-v1%'), 'a new line waits for the two signatures'); n := n + 1;
    perform pg_temp.e290_ok(public.support_stamp290(o, 1, 'not a signature', false) ->> 'why' = 'signature_shape' and (public.support_stamp290(o, 1, null, true) ->> 'ok')::boolean, 'a false signature is refused, the mail stamp is taken'); n := n + 1;
    perform pg_temp.e290_no(format('do $x$ begin perform set_config(''anexo.p290_support'', ''on'', true); update public.support_receipts290 set kind = ''denied'' where org_id = %L; end $x$', o), 'a receipt changed');
    perform pg_temp.e290_no(format('do $x$ begin perform set_config(''anexo.p290_support'', ''on'', true); update public.support_receipts290 set mailed_at = now() - interval ''1 day'' where org_id = %L and seq = 1; end $x$', o), 'a mail stamp set twice');
    perform pg_temp.e290_no(format('delete from public.support_receipts290 where org_id = %L', o), 'a receipt removed');
    -- a real company of this database, read only
    select m.org_id, m.user_id into o, u from public.org_members m join lateral public.package_seat_plan238(m.org_id) p on p.plan is not null where public.org_role224(m.org_id, m.user_id) is not null limit 1;
    if o is not null then
      a := public.package_of_company290(o, u);
      perform pg_temp.e290_ok((a ->> 'ok')::boolean and jsonb_array_length(a -> 'features') > 10 and not (a::text ~* '\mlocked\M|not included|upgrade'), 'a real company gets only what it has, and no word of what it has not'); n := n + 1;
      perform pg_temp.e290_ok(public.package_has290(o, 'calendar.find_a_time_for_everyone') and not public.package_has290(o, 'enterprise.single_sign_on_saml_oidc_with_your'), 'a live feature is yes, a coming one is no'); n := n + 1;
      b := 'with a real company';
    else b := 'no company with a package in this database'; end if;
    perform pg_temp.e290_ok(n >= 40, 'at least forty facts were asserted');
    raise exception 'rolled back' using errcode = 'P0E9B';
  exception when sqlstate 'P0E9B' then raise warning 'E290 selftest passed (% facts, 20 refusals, %, ROLLBACK)', n, b;
  end;
  perform set_config('anexo.p290_door', 'on', false);
end $s$
$s0092$;
      if ax_done < 92 then ax_done := 92; end if;
    end if;
  end if;
  -- step 93 of 97
  if not ax_stop and (ax_done < 93) then
    if ax_done < 93 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0093$-- 14) THE GUARD IS ARMED AGAIN (ENABLE ALWAYS) AND THE INSTALL LINE ON THE E225 LEDGER (once per body) ------------------------------------------------------------------------------------------------------------------
do $e$ begin
  if not exists (select 1 from pg_event_trigger where evtname = 'package_ddl290') then
    create event trigger package_ddl290 on ddl_command_end
      when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'CREATE TRIGGER', 'ALTER TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION', 'CREATE RULE', 'ALTER DEFAULT PRIVILEGES')
      execute function public.package_ddl_guard290();
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'package_drop290') then create event trigger package_drop290 on sql_drop execute function public.package_drop_guard290(); end if;
  alter event trigger package_ddl290 enable always;
  alter event trigger package_drop290 enable always;
exception when insufficient_privilege then raise notice 'E290: the guard needs the database owner role; the CHECK file shows it'; end $e$
$s0093$;
      if ax_done < 93 then ax_done := 93; end if;
    end if;
  end if;
  -- step 94 of 97
  if not ax_stop and (ax_done < 94) then
    if ax_done < 94 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0094$do $inst$
declare src text; h256 text; h jsonb := public.package_head290();
begin
  select string_agg(p.proname || E'\n' || p.prosrc, E'\n' order by p.proname) into src from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(package|support)_.*290$';
  h256 := encode(sha256(convert_to(src, 'UTF8')), 'hex');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'package.install' and l.payload ->> 'doors256' = h256) then
    perform public.org_ledger_append225('package.install', 'E290', jsonb_build_object('file', 'E290_package_truth.sql', 'doors256', h256, 'doors512', encode(sha512(convert_to(src, 'UTF8')), 'hex'), 'record_size', h -> 'size', 'record_root', h -> 'root'));
  end if;
end $inst$
$s0094$;
      if ax_done < 94 then ax_done := 94; end if;
    end if;
  end if;
  -- step 95 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 95 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0095$drop table if exists pkg_seed_feature, pkg_seed_card, pkg_seed_price, pkg_seed_demo
$s0095$;
      if ax_done < 95 then ax_done := 95; end if;
    end if;
  end if;
  -- step 96 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 96 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0096$select set_config('anexo.p290_door', '', false)
$s0096$;
      if ax_done < 96 then ax_done := 96; end if;
    end if;
  end if;
  -- step 97 of 97 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 97 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0097$select set_config('check_function_bodies', 'on', false)
$s0097$;
      if ax_done < 97 then ax_done := 97; end if;
    end if;
  end if;
  update public.sql_install_steps set step = ax_done, at = now() where name = ax_name;
  update public.sql_install_jobs set src = case when ax_stop then src end, note = case when not ax_stop then 'COMPLETE' when ax_cron then 'running' end, at = now() where name = ax_name;
  if ax_stop then
    -- stopped inside the time of the editor: nothing half open is left behind until the next run
    select coalesce(string_agg(format(', %I', rolname), ''), '') into ax_who from pg_roles where rolname in ('anon', 'authenticated');
    for ax_r in select c.oid::regclass::text as t from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p') and not (c.oid = any(ax_tabs)) and not c.relrowsecurity loop
      begin execute format('alter table %s enable row level security', ax_r.t);
      exception when others then raise notice '%: could not close % until the next run (%)', ax_name, ax_r.t, sqlerrm; end;
    end loop;
    select string_agg(c.oid::regclass::text, ', ') into ax_l from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p') and not (c.oid = any(ax_tabs));
    if ax_l is not null then
      begin execute 'revoke all on table ' || ax_l || ' from public' || ax_who;
      exception when others then raise notice '%: could not close the new tables until the next run (%)', ax_name, sqlerrm; end;
    end if;
    select string_agg(p.oid::regprocedure::text, ', ') into ax_l from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind in ('f', 'p') and not (p.oid = any(ax_fns));
    if ax_l is not null then
      begin execute 'revoke all on routine ' || ax_l || ' from public' || ax_who;
      exception when others then raise notice '%: could not close the new functions until the next run (%)', ax_name, sqlerrm; end;
    end if;
    execute $t0095$drop table if exists pkg_seed_feature, pkg_seed_card, pkg_seed_price, pkg_seed_demo
$t0095$;
    execute $t0096$select set_config('anexo.p290_door', '', false)
$t0096$;
    execute $t0097$select set_config('check_function_bodies', 'on', false)
$t0097$;
    raise notice '%: step % of % is done; run the same file again', ax_name, ax_done, ax_total;
  end if;
  if ax_cron and not ax_stop then perform cron.unschedule(ax_job); end if;
  exception when others then
    if not ax_cron then raise; end if;
    -- inside the scheduler: wait for its turn, or stop for good and keep the error where he can read it
    if sqlstate in ('55P03', '40P01', '40001') or sqlerrm like '%run the older SQL first%' or sqlerrm like '% comes after %' or sqlerrm like '% comes last%' or sqlerrm like '% was not started:%' then
      update public.sql_install_jobs set note = case when sqlerrm like '%older SQL first%' or sqlerrm like '% comes %' then 'STARTED: waiting for the file before it (order E290, E291, E292)' else 'STARTED: waiting for its turn' end, at = now() where name = ax_name;
    else
      update public.sql_install_jobs set note = 'STOPPED: ' || sqlstate || ' ' || left(sqlerrm, 600), at = now() where name = ax_name;
      perform cron.unschedule(ax_job);
    end if;
  end;
end
$one_e290$;
select case when j.note like 'STARTED%' or j.note = 'running' then 'E290 STARTED: the database is now running it by itself (step ' || coalesce(s.step, 0) || ' of 97). Do not press Run again. To see it: select j.name, s.step, s.total, j.note from public.sql_install_jobs j left join public.sql_install_steps s using (name);'
            when j.note like 'STOPPED%' then 'E290 ' || j.note
            when s.step >= s.total then 'E290 COMPLETE: all ' || s.total || ' steps are installed'
            else 'E290 NOT FINISHED YET: step ' || coalesce(s.step, 0) || ' of 97 is done. Run this same file again, as often as needed, until it says COMPLETE' end as result
  from (select 'E290'::text as name) n left join public.sql_install_steps s using (name) left join public.sql_install_jobs j using (name);
