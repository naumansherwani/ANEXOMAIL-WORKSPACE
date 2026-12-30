
-- E291 CRM SALES ENGINE: ONE TIMELINE, CALLS, NOTES THAT WAIT WITHOUT INTERNET, QUOTES WITH SIGNING, INVOICES, THE CUSTOMER'S OWN PAGE, SUPPORT CASES, SEQUENCES, RULES, CAMPAIGNS, SCORING, REPORTS (awam, phase AW-CRM-SALES, order row 3c.3)
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/TENANT-IDENTITY-CONSENT-DECISION-24NOV.md read line by line: the word consent here is a
--   contact's own yes or no to sales mail (crm_consents291), bound to the company of the signed-in person, never a support grant; no case or company is resolved here.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E291.sql
-- HIS WORD 29 Dec 2026 10:02: "YEH LIST SE JODO MATCH KERO CODES HAI KE NAHI EK EK CODE HONA LAZMI HAI VERNA NO COMMIT". His list: docs/claude/state/CRM-HIS-CODE-LIST.json (rows 1 to 25).
-- PACKAGES: Business, Business Pro, Business Premium, Business Max. What a company has is asked from SQL E290 (package_features290) at every call; no package name is written in a door.
-- SCHEMA-FIRST: read before writing: crm_leads, crm_deals, crm_mentions, crm_activities (phase64), crm_pipelines, crm_pipeline_stages, crm_forms (E92), crm_ctx236 (E236), contacts, contact_tags, contact_tag_map, mail_threads, mail_messages,
--   mail_accounts, org_members, organisations, work_tasks; mail_direction in|out.
-- E-SERIES-READ: E92 (pipelines, stages with their chance, forms, merge), E236 (company context, four eyes, double hash ledger), E224 (org_role224), E225 (install line), E238 (package of a company), E272 (idempotent by request id),
--   E283 (evidence ledgers), E289 (rights step that names its refusal, retry on a catalog race), E290 (packages as data, one step at a time).
-- ADVANCE-RESEARCH: [AW-CRM-SALES] applied from earlier reading (Rule 52): RFC 8058 one-click unsubscribe for sequences and campaigns, SKIP LOCKED leases for a mail queue, optimistic version check for two people editing one quote,
-- RUN-RESEARCH 30 Dec 2026 [AW-SQL-ONE-RUN] web search applied: Supabase KB (pg_cron: NOTICE lines can stall the scheduler, so a scheduled run is silent); Supabase docs Timeouts (the dashboard waits one minute, so the database runs the file itself with pg_cron); Supabase docs Row Level Security checked on E290 to E292 (functions, tables, policies, views).
--   a signature over the exact text the customer saw (SHA-256 AND SHA-512), capability links kept only as a hash.
-- MONEY: Anexomail never holds money (his 06:23 word). An invoice carries the company's own bank words; a payment is only written down.
-- MAIL CONTENT: no door here reads the text of a mail. The timeline and the shared inbox show the subject line, never the text.
-- Idempotent: safe to run twice.
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
-- TIME: the block below is one long statement, so the time limit of the session is lifted before it starts; a wait for a lock stays limited.
set statement_timeout = 0;
set lock_timeout = '60s';
set idle_in_transaction_session_timeout = '120s';
-- RESUMABLE (30 Dec 2026): the Supabase SQL editor waits one minute for a query. Run from there, this file works for 40 seconds, keeps what
-- is done and stops; run the SAME file again and it goes on from that step, until the result line says COMPLETE. The server line runs it whole.
do $one_e291$
-- E291 INSTALL RUN: this line stays inside the block, so a run that is working can be recognised by its text.
declare
  ax_name text := 'E291';
  ax_body text := '7f5dfb7330e6b6e9';
  ax_total int := 173;
  ax_done int := 0;
  ax_t0 timestamptz := clock_timestamp();
  ax_budget interval;
  ax_stop boolean := false;
  ax_tabs oid[];
  ax_fns oid[];
  ax_r record;
  ax_l text;
  ax_who text;
  ax_job text := 'anexo_e291';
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
        raise exception '%', 'E291 was not started: an earlier SQL run is still open (sessions ' || array_to_string(lost, ', ') || ') and this role may not end it. Run the sql-stuck line with MODE=end, then run again; nothing was changed';
      end;
      while w < 20 and exists (select 1 from pg_stat_activity where pid = any(lost)) loop perform pg_sleep(0.5); w := w + 1; end loop;
      raise notice 'E291: ended a lost earlier run (sessions %)', array_to_string(lost, ', ');
    end if;
  end;
  -- ONE RUN AT A TIME: a run that is really still working keeps going; this run stops at once and names it.
  if not pg_try_advisory_xact_lock(hashtextextended('one_awam_sql', 0))
     or (not ax_cron and (exists (select 1 from pg_stat_activity where datname = current_database() and pid <> pg_backend_pid()
                and state in ('active', 'idle in transaction') and query like '%-- E' || '___ %')
     or exists (select 1 from pg_locks l join pg_stat_activity a on a.pid = l.pid where l.pid <> pg_backend_pid() and l.granted
                and l.locktype = 'relation' and l.mode = 'AccessExclusiveLock' and l.database = (select oid from pg_database where datname = current_database())
                ))) then
    raise exception '%', 'E291 was not started: an earlier SQL run is still working in the database (' || coalesce((select format('session %s, %s, %s minutes', a.pid, a.state, (extract(epoch from now() - coalesce(a.xact_start, a.query_start)) / 60)::int)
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
  -- step 1 of 173 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 1 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0001$do $sw$ begin perform set_config('anexo.e291_install', 'on', false); perform set_config('client_min_messages', 'warning', false); end $sw$
$s0001$;
      if ax_done < 1 then ax_done := 1; end if;
    end if;
  end if;
  -- step 2 of 173 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 2 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0002$create or replace function pg_temp.e291_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 30 then
        raise exception 'E291 step refused: % -- because: % (sqlstate %)', left(p, 160), sqlerrm, sqlstate using errcode = sqlstate;
      end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$
$s0002$;
      if ax_done < 2 then ax_done := 2; end if;
    end if;
  end if;
  -- step 3 of 173
  if not ax_stop and (ax_done < 3) then
    if ax_done < 3 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0003$do $pre$
declare t text;
begin
  if to_regclass('public.package_features290') is null then raise exception 'E291 comes after E290: E290 is not installed yet. Run E290, then E291, then E292; nothing was changed'; end if;

  foreach t in array array['public.crm_leads', 'public.crm_deals', 'public.crm_mentions', 'public.crm_pipelines', 'public.crm_pipeline_stages', 'public.crm_forms', 'public.contacts', 'public.contact_tags', 'public.contact_tag_map',
                           'public.mail_threads', 'public.mail_messages', 'public.mail_accounts', 'public.org_members', 'public.organisations', 'public.work_tasks', 'public.package_features290', 'public.package_limits290'] loop
    if to_regclass(t) is null then raise exception 'E291: % is missing; nothing was changed (run the older SQL first)', t; end if;
  end loop;
  foreach t in array array['public.crm_ctx236(uuid)', 'public.package_seat_plan238(uuid)', 'public.package_rank290(text)', 'public.package_effective_limits290(text)', 'public.package_feature_stage290(text,integer,text,boolean)', 'public.org_ledger_append225(text,text,jsonb)'] loop
    if to_regprocedure(t) is null then raise exception 'E291: the function % is missing; nothing was changed (run the older SQL first)', t; end if;
  end loop;
end $pre$
$s0003$;
      if ax_done < 3 then ax_done := 3; end if;
    end if;
  end if;
  -- step 4 of 173
  if not ax_stop and (ax_done < 4) then
    if ax_done < 4 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0004$-- 1) TABLES (every row belongs to one company; no client role may read or write them) ---------------------------------------------------------------------------------------------------------------------
create table if not exists public.crm_sales_log291 (
  org_id uuid not null, seq bigint not null, kind text not null check (kind ~ '^[a-z]+\.[a-z_]+$'), actor text not null, target text, detail jsonb not null default '{}'::jsonb, at timestamptz not null,
  prev256 text not null, h256 text not null, prev512 text not null, h512 text not null, primary key (org_id, seq))
$s0004$;
      if ax_done < 4 then ax_done := 4; end if;
    end if;
  end if;
  -- step 5 of 173
  if not ax_stop and (ax_done < 5) then
    if ax_done < 5 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0005$create table if not exists public.crm_notes291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, client_id text not null check (client_id ~ '^[A-Za-z0-9_-]{8,64}$'), email text, deal_id uuid, body text not null check (length(btrim(body)) between 1 and 8000),
  mentions text[] not null default '{}', author text not null, written_at timestamptz not null, created_at timestamptz not null default now(), check (email is not null or deal_id is not null), unique (org_id, author, client_id))
$s0005$;
      if ax_done < 5 then ax_done := 5; end if;
    end if;
  end if;
  -- step 6 of 173
  if not ax_stop and (ax_done < 6) then
    if ax_done < 6 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0006$create table if not exists public.crm_calls291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, client_id text not null check (client_id ~ '^[A-Za-z0-9_-]{8,64}$'), email text not null, deal_id uuid, direction text not null check (direction in ('in', 'out')),
  outcome text not null check (outcome in ('answered', 'no_answer', 'voicemail', 'busy', 'wrong_number')), minutes int not null default 0 check (minutes between 0 and 1440), said text check (length(said) <= 4000),
  next_step text check (length(next_step) <= 500), actor text not null, called_at timestamptz not null, created_at timestamptz not null default now(), unique (org_id, actor, client_id))
$s0006$;
      if ax_done < 6 then ax_done := 6; end if;
    end if;
  end if;
  -- step 7 of 173
  if not ax_stop and (ax_done < 7) then
    if ax_done < 7 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0007$create table if not exists public.crm_groups291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, name text not null check (length(btrim(name)) between 1 and 60), people text[] not null check (cardinality(people) between 1 and 200), turn bigint not null default 0,
  territory text[] not null default '{}', source text[] not null default '{}', created_at timestamptz not null default now(), unique (org_id, name))
$s0007$;
      if ax_done < 7 then ax_done := 7; end if;
    end if;
  end if;
  -- step 8 of 173
  if not ax_stop and (ax_done < 8) then
    if ax_done < 8 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0008$create table if not exists public.crm_sla_rules291 (
  org_id uuid not null, kind text not null check (kind in ('deal', 'ticket')), hours int not null check (hours between 1 and 2160), warn_hours int not null default 0 check (warn_hours >= 0), primary key (org_id, kind), check (warn_hours < hours))
$s0008$;
      if ax_done < 8 then ax_done := 8; end if;
    end if;
  end if;
  -- step 9 of 173
  if not ax_stop and (ax_done < 9) then
    if ax_done < 9 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0009$create table if not exists public.crm_alerts291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, person text not null, kind text not null, words text not null check (length(words) <= 400), ref text, once_key text not null, at timestamptz not null default now(), read_at timestamptz,
  unique (org_id, person, once_key))
$s0009$;
      if ax_done < 9 then ax_done := 9; end if;
    end if;
  end if;
  -- step 10 of 173
  if not ax_stop and (ax_done < 10) then
    if ax_done < 10 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0010$create table if not exists public.crm_rules291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, name text not null check (length(btrim(name)) between 1 and 80), whenx jsonb not null, ifx jsonb not null default '[]'::jsonb, thenx jsonb not null, is_on boolean not null default true,
  owner text not null, runs bigint not null default 0, last_run timestamptz, created_at timestamptz not null default now(), unique (org_id, name))
$s0010$;
      if ax_done < 10 then ax_done := 10; end if;
    end if;
  end if;
  -- step 11 of 173
  if not ax_stop and (ax_done < 11) then
    if ax_done < 11 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0011$create table if not exists public.crm_rule_runs291 (rule_id uuid not null references public.crm_rules291 (id) on delete cascade, ref text not null, bucket text not null, at timestamptz not null default now(), did jsonb not null, primary key (rule_id, ref, bucket))
$s0011$;
      if ax_done < 11 then ax_done := 11; end if;
    end if;
  end if;
  -- step 12 of 173
  if not ax_stop and (ax_done < 12) then
    if ax_done < 12 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0012$create table if not exists public.crm_sequences291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, name text not null check (length(btrim(name)) between 1 and 80), steps jsonb not null, start_page text check (start_page ~ '^/[A-Za-z0-9/_.~%-]{0,120}$'), is_on boolean not null default true,
  owner text not null, created_at timestamptz not null default now(), unique (org_id, name))
$s0012$;
      if ax_done < 12 then ax_done := 12; end if;
    end if;
  end if;
  -- step 13 of 173
  if not ax_stop and (ax_done < 13) then
    if ax_done < 13 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0013$create table if not exists public.crm_sequence_people291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, sequence_id uuid not null references public.crm_sequences291 (id) on delete cascade, email text not null, deal_id uuid, sender text not null, step int not null default 0,
  started_at timestamptz not null default now(), next_at timestamptz, state text not null default 'running' check (state in ('running', 'done', 'stopped')), why text, unique (sequence_id, email))
$s0013$;
      if ax_done < 13 then ax_done := 13; end if;
    end if;
  end if;
  -- step 14 of 173
  if not ax_stop and (ax_done < 14) then
    if ax_done < 14 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0014$create table if not exists public.crm_consents291 (
  org_id uuid not null, email text not null, kind text not null check (kind in ('marketing', 'visits')), given boolean not null, how text not null check (length(btrim(how)) between 3 and 300), at timestamptz not null default now(),
  token text not null unique default replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''), primary key (org_id, email, kind))
$s0014$;
      if ax_done < 14 then ax_done := 14; end if;
    end if;
  end if;
  -- step 15 of 173
  if not ax_stop and (ax_done < 15) then
    if ax_done < 15 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0015$create table if not exists public.crm_visits291 (id bigint generated always as identity primary key, org_id uuid not null, email text not null, page text not null, at timestamptz not null default now())
$s0015$;
      if ax_done < 15 then ax_done := 15; end if;
    end if;
  end if;
  -- step 16 of 173
  if not ax_stop and (ax_done < 16) then
    if ax_done < 16 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0016$create table if not exists public.crm_company_details291 (
  org_id uuid not null, domain text not null check (domain ~ '^[a-z0-9.-]{3,253}$'), title text, about text, phone text, place text, source_url text not null, read_at timestamptz not null default now(), primary key (org_id, domain))
$s0016$;
      if ax_done < 16 then ax_done := 16; end if;
    end if;
  end if;
  -- step 17 of 173
  if not ax_stop and (ax_done < 17) then
    if ax_done < 17 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0017$alter table public.crm_company_details291 add column if not exists name text, add column if not exists industry text, add column if not exists size text
$s0017$;
      if ax_done < 17 then ax_done := 17; end if;
    end if;
  end if;
  -- step 18 of 173
  if not ax_stop and (ax_done < 18) then
    if ax_done < 18 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0018$create table if not exists public.crm_segments291 (id uuid primary key default gen_random_uuid(), org_id uuid not null, name text not null check (length(btrim(name)) between 1 and 80), rule jsonb not null, owner text not null, created_at timestamptz not null default now(), unique (org_id, name))
$s0018$;
      if ax_done < 18 then ax_done := 18; end if;
    end if;
  end if;
  -- step 19 of 173
  if not ax_stop and (ax_done < 19) then
    if ax_done < 19 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0019$create table if not exists public.crm_templates291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, kind text not null check (kind in ('mail', 'quote', 'contract')), name text not null check (length(btrim(name)) between 1 and 80), subject text not null default '' check (length(subject) <= 200),
  body text not null check (length(body) between 1 and 40000), owner text not null, updated_at timestamptz not null default now(), unique (org_id, kind, name))
$s0019$;
      if ax_done < 19 then ax_done := 19; end if;
    end if;
  end if;
  -- step 20 of 173
  if not ax_stop and (ax_done < 20) then
    if ax_done < 20 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0020$create table if not exists public.crm_quotes291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, no bigint not null, deal_id uuid, email text not null, title text not null check (length(btrim(title)) between 1 and 200), intro text not null default '' check (length(intro) <= 40000),
  lines jsonb not null, currency text not null check (currency ~ '^[A-Z]{3}$'), tax_percent numeric not null default 0 check (tax_percent between 0 and 100), total numeric not null, state text not null default 'draft' check (state in ('draft', 'sent', 'viewed', 'signed', 'declined')),
  valid_until date, renews_on date, version int not null default 1, owner text not null, sent_at timestamptz, viewed_at timestamptz, signed_at timestamptz, signed_name text, text256 text, text512 text, updated_at timestamptz not null default now(),
  created_at timestamptz not null default now(), unique (org_id, no), check ((state = 'signed') = (signed_at is not null and signed_name is not null and text256 is not null and text512 is not null)))
$s0020$;
      if ax_done < 20 then ax_done := 20; end if;
    end if;
  end if;
  -- step 21 of 173
  if not ax_stop and (ax_done < 21) then
    if ax_done < 21 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0021$create table if not exists public.crm_invoices291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, no bigint not null, quote_id uuid references public.crm_quotes291 (id), deal_id uuid, email text not null, title text not null check (length(btrim(title)) between 1 and 200), lines jsonb not null,
  currency text not null check (currency ~ '^[A-Z]{3}$'), tax_percent numeric not null default 0 check (tax_percent between 0 and 100), total numeric not null check (total >= 0), paid numeric not null default 0 check (paid >= 0), pay_words text not null default '' check (length(pay_words) <= 2000),
  due_on date not null, state text not null default 'draft' check (state in ('draft', 'sent', 'paid', 'void')), repeats text not null default 'no' check (repeats in ('no', 'month', 'year')), next_on date, came_from uuid, owner text not null, sent_at timestamptz,
  paid_at timestamptz, created_at timestamptz not null default now(), unique (org_id, no), check (paid <= total))
$s0021$;
      if ax_done < 21 then ax_done := 21; end if;
    end if;
  end if;
  -- step 22 of 173
  if not ax_stop and (ax_done < 22) then
    if ax_done < 22 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0022$create table if not exists public.crm_payments291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, invoice_id uuid not null references public.crm_invoices291 (id), client_id text not null check (client_id ~ '^[A-Za-z0-9_-]{8,64}$'), amount numeric not null check (amount > 0), paid_on date not null, reference text check (length(reference) <= 200),
  written_by text not null, at timestamptz not null default now(), unique (org_id, client_id))
$s0022$;
      if ax_done < 22 then ax_done := 22; end if;
    end if;
  end if;
  -- step 23 of 173
  if not ax_stop and (ax_done < 23) then
    if ax_done < 23 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0023$create table if not exists public.crm_portal291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, email text not null, token256 text not null unique check (token256 ~ '^[0-9a-f]{64}$'), made_by text not null, made_at timestamptz not null default now(), ends_at timestamptz not null, stopped_at timestamptz, opened_at timestamptz)
$s0023$;
      if ax_done < 23 then ax_done := 23; end if;
    end if;
  end if;
  -- step 24 of 173
  if not ax_stop and (ax_done < 24) then
    if ax_done < 24 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0024$create table if not exists public.crm_documents291 (id uuid primary key default gen_random_uuid(), org_id uuid not null, email text not null, title text not null check (length(btrim(title)) between 1 and 200), body text not null check (length(body) between 1 and 40000), owner text not null, at timestamptz not null default now())
$s0024$;
      if ax_done < 24 then ax_done := 24; end if;
    end if;
  end if;
  -- step 25 of 173
  if not ax_stop and (ax_done < 25) then
    if ax_done < 25 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0025$create table if not exists public.crm_tickets291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, no bigint not null, email text not null, subject text not null check (length(btrim(subject)) between 1 and 200), state text not null default 'open' check (state in ('open', 'waiting', 'closed')), owner text,
  opened_at timestamptz not null default now(), first_answer_at timestamptz, due_at timestamptz, closed_at timestamptz, unique (org_id, no))
$s0025$;
      if ax_done < 25 then ax_done := 25; end if;
    end if;
  end if;
  -- step 26 of 173
  if not ax_stop and (ax_done < 26) then
    if ax_done < 26 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0026$create table if not exists public.crm_ticket_lines291 (id uuid primary key default gen_random_uuid(), org_id uuid not null, ticket_id uuid not null references public.crm_tickets291 (id), side text not null check (side in ('customer', 'team', 'inside')), author text not null, body text not null check (length(btrim(body)) between 1 and 8000), at timestamptz not null default now())
$s0026$;
      if ax_done < 26 then ax_done := 26; end if;
    end if;
  end if;
  -- step 27 of 173
  if not ax_stop and (ax_done < 27) then
    if ax_done < 27 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0027$create table if not exists public.crm_campaigns291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, name text not null check (length(btrim(name)) between 1 and 80), segment_id uuid not null references public.crm_segments291 (id), subject text not null check (length(btrim(subject)) between 1 and 200),
  body text not null check (length(btrim(body)) between 1 and 40000), state text not null default 'draft' check (state in ('draft', 'sending', 'done', 'stopped')), owner text not null, started_at timestamptz, people int not null default 0, created_at timestamptz not null default now(), unique (org_id, name))
$s0027$;
      if ax_done < 27 then ax_done := 27; end if;
    end if;
  end if;
  -- step 28 of 173
  if not ax_stop and (ax_done < 28) then
    if ax_done < 28 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0028$create table if not exists public.crm_reports291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, name text not null check (length(btrim(name)) between 1 and 80), def jsonb not null, monday_to text[] not null default '{}' check (cardinality(monday_to) <= 20), tz text not null default 'UTC', last_week text, owner text not null,
  created_at timestamptz not null default now(), unique (org_id, name))
$s0028$;
      if ax_done < 28 then ax_done := 28; end if;
    end if;
  end if;
  -- step 29 of 173
  if not ax_stop and (ax_done < 29) then
    if ax_done < 29 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0029$create table if not exists public.crm_score_rules291 (id uuid primary key default gen_random_uuid(), org_id uuid not null, field text not null, op text not null, val text not null check (length(val) <= 200), points int not null check (points between -100 and 100), unique (org_id, field, op, val))
$s0029$;
      if ax_done < 29 then ax_done := 29; end if;
    end if;
  end if;
  -- step 30 of 173
  if not ax_stop and (ax_done < 30) then
    if ax_done < 30 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0030$create table if not exists public.crm_looks291 (org_id uuid not null, who text not null, kind text not null check (kind in ('contact', 'deal', 'quote', 'invoice', 'ticket', 'sealed')), ref text not null, slot bigint not null, at timestamptz not null default now(), primary key (org_id, kind, ref, who, slot))
$s0030$;
      if ax_done < 30 then ax_done := 30; end if;
    end if;
  end if;
  -- step 31 of 173
  if not ax_stop and (ax_done < 31) then
    if ax_done < 31 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0031$create table if not exists public.crm_inbox291 (org_id uuid not null, address text not null, group_id uuid references public.crm_groups291 (id) on delete set null, primary key (org_id, address))
$s0031$;
      if ax_done < 31 then ax_done := 31; end if;
    end if;
  end if;
  -- step 32 of 173
  if not ax_stop and (ax_done < 32) then
    if ax_done < 32 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0032$create table if not exists public.crm_inbox_owners291 (org_id uuid not null, thread_id uuid not null, owner text not null, given_by text not null, at timestamptz not null default now(), version int not null default 1, primary key (org_id, thread_id))
$s0032$;
      if ax_done < 32 then ax_done := 32; end if;
    end if;
  end if;
  -- step 33 of 173
  if not ax_stop and (ax_done < 33) then
    if ax_done < 33 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0033$create table if not exists public.crm_outbox291 (
  id uuid primary key default gen_random_uuid(), org_id uuid not null, kind text not null check (kind in ('sequence', 'campaign', 'quote', 'invoice', 'report', 'rule', 'portal', 'ticket', 'form')), sender text not null, rcpt text not null, subject text not null, body text not null, link text, stop_token text,
  ref uuid, once_key text not null, state text not null default 'queued' check (state in ('queued', 'sending', 'sent', 'failed', 'dropped')), tries int not null default 0, next_at timestamptz not null default now(), lease_until timestamptz, last_error text, sent_at timestamptz,
  created_at timestamptz not null default now(), unique (org_id, once_key))
$s0033$;
      if ax_done < 33 then ax_done := 33; end if;
    end if;
  end if;
  -- step 34 of 173
  if not ax_stop and (ax_done < 34) then
    if ax_done < 34 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0034$create table if not exists public.crm_counters291 (org_id uuid not null, kind text not null, last bigint not null default 0, primary key (org_id, kind))
$s0034$;
      if ax_done < 34 then ax_done := 34; end if;
    end if;
  end if;
  -- step 35 of 173
  if not ax_stop and (ax_done < 35) then
    if ax_done < 35 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0035$create index if not exists crm_notes_mail291 on public.crm_notes291 (org_id, email, written_at desc)
$s0035$;
      if ax_done < 35 then ax_done := 35; end if;
    end if;
  end if;
  -- step 36 of 173
  if not ax_stop and (ax_done < 36) then
    if ax_done < 36 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0036$create index if not exists crm_calls_mail291 on public.crm_calls291 (org_id, email, called_at desc)
$s0036$;
      if ax_done < 36 then ax_done := 36; end if;
    end if;
  end if;
  -- step 37 of 173
  if not ax_stop and (ax_done < 37) then
    if ax_done < 37 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0037$create index if not exists crm_quotes_mail291 on public.crm_quotes291 (org_id, email, created_at desc)
$s0037$;
      if ax_done < 37 then ax_done := 37; end if;
    end if;
  end if;
  -- step 38 of 173
  if not ax_stop and (ax_done < 38) then
    if ax_done < 38 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0038$create index if not exists crm_invoices_mail291 on public.crm_invoices291 (org_id, email, created_at desc)
$s0038$;
      if ax_done < 38 then ax_done := 38; end if;
    end if;
  end if;
  -- step 39 of 173
  if not ax_stop and (ax_done < 39) then
    if ax_done < 39 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0039$create index if not exists crm_tickets_mail291 on public.crm_tickets291 (org_id, email, opened_at desc)
$s0039$;
      if ax_done < 39 then ax_done := 39; end if;
    end if;
  end if;
  -- step 40 of 173
  if not ax_stop and (ax_done < 40) then
    if ax_done < 40 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0040$create index if not exists crm_out_due291 on public.crm_outbox291 (next_at) where state in ('queued', 'sending')
$s0040$;
      if ax_done < 40 then ax_done := 40; end if;
    end if;
  end if;
  -- step 41 of 173
  if not ax_stop and (ax_done < 41) then
    if ax_done < 41 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0041$create index if not exists crm_seq_due291 on public.crm_sequence_people291 (next_at) where state = 'running'
$s0041$;
      if ax_done < 41 then ax_done := 41; end if;
    end if;
  end if;
  -- step 42 of 173
  if not ax_stop and (ax_done < 42) then
    if ax_done < 42 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0042$create index if not exists crm_visits_mail291 on public.crm_visits291 (org_id, email, at desc)
$s0042$;
      if ax_done < 42 then ax_done := 42; end if;
    end if;
  end if;
  -- step 43 of 173
  if not ax_stop and (ax_done < 43) then
    if ax_done < 43 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0043$-- 2) WALLS ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_log_text291(l public.crm_sales_log291) returns text language sql immutable set search_path = pg_catalog, public as $$
  select concat_ws('|', l.org_id, l.seq, l.kind, l.actor, coalesce(l.target, ''), l.detail::text, to_char(l.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')) $$
$s0043$;
      if ax_done < 43 then ax_done := 43; end if;
    end if;
  end if;
  -- step 44 of 173
  if not ax_stop and (ax_done < 44) then
    if ax_done < 44 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0044$create or replace function public.crm_log_wall291() returns trigger language plpgsql set search_path = pg_catalog, public as $$
declare p record;
begin
  if tg_op <> 'INSERT' then raise exception 'E291: the sales record only grows (% refused)', tg_op using errcode = '42501'; end if;
  select seq, h256, h512 into p from public.crm_sales_log291 where org_id = new.org_id order by seq desc limit 1;
  if new.seq is distinct from coalesce(p.seq, 0) + 1 or new.prev256 is distinct from coalesce(p.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(p.h512, repeat('0', 128))
     or new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || public.crm_log_text291(new), 'UTF8')), 'hex') or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || public.crm_log_text291(new), 'UTF8')), 'hex') then
    raise exception 'E291: a line of the sales record does not follow the line before it' using errcode = '23514'; end if;
  return new;
end $$
$s0044$;
      if ax_done < 44 then ax_done := 44; end if;
    end if;
  end if;
  -- step 45 of 173
  if not ax_stop and (ax_done < 45) then
    if ax_done < 45 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0045$-- a signed quote and a paid or void invoice are finished: nothing in them changes any more, also not by a direct statement
create or replace function public.crm_final_wall291() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  if tg_op = 'DELETE' then
    if old.state <> 'draft' then raise exception 'E291: a % that was sent is never deleted', case tg_table_name when 'crm_quotes291' then 'quote' else 'invoice' end using errcode = '42501'; end if;
    return old;
  end if;
  if new.org_id is distinct from old.org_id or new.no is distinct from old.no then raise exception 'E291: the company and the number of a paper never change' using errcode = '42501'; end if;
  if tg_table_name = 'crm_quotes291' and old.state = 'signed' and to_jsonb(new) is distinct from to_jsonb(old) then raise exception 'E291: a signed quote never changes' using errcode = '42501'; end if;
  if tg_table_name = 'crm_invoices291' then
    if old.state in ('paid', 'void') and (to_jsonb(new) - 'next_on') is distinct from (to_jsonb(old) - 'next_on') then raise exception 'E291: a finished invoice never changes' using errcode = '42501'; end if;
    if old.state = 'sent' and (new.lines, new.total, new.currency, new.email) is distinct from (old.lines, old.total, old.currency, old.email) then raise exception 'E291: the amount of a sent invoice never changes' using errcode = '42501'; end if;
  end if;
  return new;
end $$
$s0045$;
      if ax_done < 45 then ax_done := 45; end if;
    end if;
  end if;
  -- step 46 of 173
  if not ax_stop and (ax_done < 46) then
    if ax_done < 46 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0046$create or replace function public.crm_grow_wall291() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin raise exception 'E291: % only grows (% refused)', tg_table_name, tg_op using errcode = '42501'; end $$
$s0046$;
      if ax_done < 46 then ax_done := 46; end if;
    end if;
  end if;
  -- step 47 of 173
  if not ax_stop and (ax_done < 47) then
    if ax_done < 47 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0047$create or replace function public.crm_empty_wall291() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin raise exception 'E291: % is never emptied', tg_table_name using errcode = '42501'; end $$
$s0047$;
      if ax_done < 47 then ax_done := 47; end if;
    end if;
  end if;
  -- step 48 of 173
  if not ax_stop and (ax_done < 48) then
    if ax_done < 48 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0048$create or replace function public.crm_tables291() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['crm_sales_log291', 'crm_notes291', 'crm_calls291', 'crm_groups291', 'crm_sla_rules291', 'crm_alerts291', 'crm_rules291', 'crm_rule_runs291', 'crm_sequences291', 'crm_sequence_people291', 'crm_consents291', 'crm_visits291', 'crm_company_details291',
    'crm_segments291', 'crm_templates291', 'crm_quotes291', 'crm_invoices291', 'crm_payments291', 'crm_portal291', 'crm_documents291', 'crm_tickets291', 'crm_ticket_lines291', 'crm_campaigns291', 'crm_reports291', 'crm_score_rules291', 'crm_looks291', 'crm_inbox291',
    'crm_inbox_owners291', 'crm_outbox291', 'crm_counters291'] $$
$s0048$;
      if ax_done < 48 then ax_done := 48; end if;
    end if;
  end if;
  -- step 49 of 173
  if not ax_stop and (ax_done < 49) then
    if ax_done < 49 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0049$do $w$
declare t text; k record;
begin
  -- only what is not there yet: every statement here wakes every older guard of the database, so a second run makes none
  foreach t in array public.crm_tables291() loop
    if not exists (select 1 from pg_policy where polrelid = to_regclass('public.' || t) and polname = 'deny291' and not polpermissive) then
      if exists (select 1 from pg_policy where polrelid = to_regclass('public.' || t) and polname = 'deny291') then perform pg_temp.e291_ddl(format('drop policy deny291 on public.%I', t)); end if;
      perform pg_temp.e291_ddl(format('create policy deny291 on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t)); end if;
    if not exists (select 1 from pg_policy where polrelid = to_regclass('public.' || t) and polname = 'owner291') then perform pg_temp.e291_ddl(format('create policy owner291 on public.%I as permissive for all to %I using (true) with check (true)', t, current_user)); end if;
  end loop;
  for k in select x.t, 'empty291' tg, 'before truncate' w, 'statement' e, 'crm_empty_wall291' f from unnest(public.crm_tables291()) x(t)
    union all select 'crm_sales_log291', 'wall291', 'before insert or update or delete', 'row', 'crm_log_wall291'
    union all select x.t, 'wall291', 'before update or delete', 'row', 'crm_final_wall291' from unnest(array['crm_quotes291', 'crm_invoices291']) x(t)
    union all select x.t, 'wall291', 'before update or delete', 'row', 'crm_grow_wall291' from unnest(array['crm_payments291', 'crm_ticket_lines291', 'crm_looks291']) x(t) loop
    if exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || k.t) and tgname = k.tg and tgenabled = 'A' and tgfoid = ('public.' || k.f || '()')::regprocedure) then continue; end if;
    perform pg_temp.e291_ddl(format('create or replace trigger %I %s on public.%I for each %s execute function public.%I()', k.tg, k.w, k.t, k.e, k.f));
  end loop;
  -- one ALTER TABLE for each table (every command wakes every older guard): row level security and ENABLE ALWAYS together
  for k in select x.t, concat_ws(', ',
      (select string_agg(format('enable always trigger %I', g.tgname), ', ' order by g.tgname) from pg_trigger g where g.tgrelid = c.oid and g.tgname in ('wall291', 'empty291') and g.tgenabled <> 'A'),
      case when not (c.relrowsecurity and c.relforcerowsecurity) then 'enable row level security, force row level security' end) as w
    from unnest(public.crm_tables291()) x(t) join pg_class c on c.oid = to_regclass('public.' || x.t) loop
    if k.w <> '' then perform pg_temp.e291_ddl(format('alter table public.%I ', k.t) || k.w); end if;
  end loop;
end $w$
$s0049$;
      if ax_done < 49 then ax_done := 49; end if;
    end if;
  end if;
  -- step 50 of 173
  if not ax_stop and (ax_done < 50) then
    if ax_done < 50 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0050$-- 3) WHO MAY, AND THE RECORD ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a company has a feature when its package reaches the lowest package of that feature and the backend of it stands (step 1 or later); read from E290 at every call
create or replace function public.crm_may291(p_org uuid, p_feat text) returns boolean language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare pl text;
begin
  select x.plan into pl from public.package_seat_plan238(p_org) x;
  return exists (select 1 from public.package_features290 f join public.package_ladder290 l on l.plan = f.from_plan where f.feat = p_feat and f.stage >= 1 and l.rank <= public.package_rank290(pl));
exception when others then return false;
end $$
$s0050$;
      if ax_done < 50 then ax_done := 50; end if;
    end if;
  end if;
  -- step 51 of 173
  if not ax_stop and (ax_done < 51) then
    if ax_done < 51 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0051$create or replace function public.crm_cap291(p_org uuid, p_key text) returns bigint language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare pl text; r record;
begin
  select x.plan into pl from public.package_seat_plan238(p_org) x;
  select * into r from public.package_effective_limits290(pl) e where e.key = p_key;
  if not found then return 0; end if;
  return case when r.unlimited or r.shown = 'Unlimited' then 1000000 else coalesce(r.value, 0)::bigint end;
exception when others then return 0;
end $$
$s0051$;
      if ax_done < 51 then ax_done := 51; end if;
    end if;
  end if;
  -- step 52 of 173
  if not ax_stop and (ax_done < 52) then
    if ax_done < 52 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0052$create or replace function public.crm_no291(p text) returns jsonb language sql immutable set search_path = pg_catalog as $$ select jsonb_build_object('ok', false, 'error', p) $$
$s0052$;
      if ax_done < 52 then ax_done := 52; end if;
    end if;
  end if;
  -- step 53 of 173
  if not ax_stop and (ax_done < 53) then
    if ax_done < 53 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0053$create or replace function public.crm_mail291(p text) returns text language sql immutable set search_path = pg_catalog as $$
  select case when lower(btrim(p)) ~ '^[a-z0-9._%+''-]{1,64}@[a-z0-9-]+(\.[a-z0-9-]+)+$' and length(btrim(p)) <= 254 then lower(btrim(p)) end $$
$s0053$;
      if ax_done < 53 then ax_done := 53; end if;
    end if;
  end if;
  -- step 54 of 173
  if not ax_stop and (ax_done < 54) then
    if ax_done < 54 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0054$-- the caller: his company, his address, manager or not; a viewer only reads
create or replace function public.crm_in291(p_user uuid, p_feat text, p_write boolean default false) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user);
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  if not public.crm_may291((c ->> 'org_id')::uuid, p_feat) then return public.crm_no291('not_in_this_package'); end if;
  if p_write and c ->> 'role' = 'viewer' then return public.crm_no291('viewer_only_reads'); end if;
  return c || jsonb_build_object('manager', c ->> 'role' in ('owner', 'admin'));
end $$
$s0054$;
      if ax_done < 54 then ax_done := 54; end if;
    end if;
  end if;
  -- step 55 of 173
  if not ax_stop and (ax_done < 55) then
    if ax_done < 55 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0055$create or replace function public.crm_log291(p_org uuid, p_kind text, p_actor text, p_target text, p_detail jsonb default '{}') returns bigint language plpgsql security definer set search_path = pg_catalog, public as $$
declare p record; l public.crm_sales_log291;
begin
  perform pg_advisory_xact_lock(hashtextextended('crm_sales_log291:' || p_org::text, 0));
  select seq, h256, h512 into p from public.crm_sales_log291 where org_id = p_org order by seq desc limit 1;
  l.org_id := p_org; l.seq := coalesce(p.seq, 0) + 1; l.kind := p_kind; l.actor := p_actor; l.target := p_target; l.detail := coalesce(p_detail, '{}'); l.at := clock_timestamp();
  l.prev256 := coalesce(p.h256, repeat('0', 64)); l.prev512 := coalesce(p.h512, repeat('0', 128));
  l.h256 := encode(sha256(convert_to(l.prev256 || E'\n' || public.crm_log_text291(l), 'UTF8')), 'hex'); l.h512 := encode(sha512(convert_to(l.prev512 || E'\n' || public.crm_log_text291(l), 'UTF8')), 'hex');
  insert into public.crm_sales_log291 select l.*; return l.seq;
end $$
$s0055$;
      if ax_done < 55 then ax_done := 55; end if;
    end if;
  end if;
  -- step 56 of 173
  if not ax_stop and (ax_done < 56) then
    if ax_done < 56 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0056$create or replace function public.crm_verify291(p_org uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare l public.crm_sales_log291; a text := repeat('0', 64); b text := repeat('0', 128); n bigint := 0;
begin
  for l in select * from public.crm_sales_log291 where org_id = p_org order by seq loop
    n := n + 1;
    if l.seq <> n or l.prev256 <> a or l.prev512 <> b or l.h256 <> encode(sha256(convert_to(a || E'\n' || public.crm_log_text291(l), 'UTF8')), 'hex') or l.h512 <> encode(sha512(convert_to(b || E'\n' || public.crm_log_text291(l), 'UTF8')), 'hex') then
      return jsonb_build_object('ok', false, 'broken_at', n); end if;
    a := l.h256; b := l.h512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'h256', a, 'h512', b);
end $$
$s0056$;
      if ax_done < 56 then ax_done := 56; end if;
    end if;
  end if;
  -- step 57 of 173
  if not ax_stop and (ax_done < 57) then
    if ax_done < 57 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0057$create or replace function public.crm_managers291(p_org uuid) returns setof text language sql stable security definer set search_path = pg_catalog, public as $$
  select distinct lower(m.email) from public.org_members m where m.org_id = p_org and m.role in ('owner', 'admin') and coalesce(m.status, 'active') = 'active' and coalesce(m.email, '') <> '' $$
$s0057$;
      if ax_done < 57 then ax_done := 57; end if;
    end if;
  end if;
  -- step 58 of 173
  if not ax_stop and (ax_done < 58) then
    if ax_done < 58 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0058$create or replace function public.crm_member291(p_org uuid, p_email text) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$
  select exists (select 1 from public.org_members m where m.org_id = p_org and lower(m.email) = lower(btrim(p_email)) and coalesce(m.status, 'active') = 'active') $$
$s0058$;
      if ax_done < 58 then ax_done := 58; end if;
    end if;
  end if;
  -- step 59 of 173
  if not ax_stop and (ax_done < 59) then
    if ax_done < 59 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0059$create or replace function public.crm_tell291(p_org uuid, p_person text, p_kind text, p_words text, p_ref text, p_once text) returns void language sql security definer set search_path = pg_catalog, public as $$
  insert into public.crm_alerts291 (org_id, person, kind, words, ref, once_key) values (p_org, lower(p_person), p_kind, left(p_words, 400), p_ref, p_once) on conflict do nothing $$
$s0059$;
      if ax_done < 59 then ax_done := 59; end if;
    end if;
  end if;
  -- step 60 of 173
  if not ax_stop and (ax_done < 60) then
    if ax_done < 60 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0060$create or replace function public.crm_next_no291(p_org uuid, p_kind text) returns bigint language sql security definer set search_path = pg_catalog, public as $$
  insert into public.crm_counters291 as c (org_id, kind, last) values (p_org, p_kind, 1) on conflict (org_id, kind) do update set last = c.last + 1 returning last $$
$s0060$;
      if ax_done < 60 then ax_done := 60; end if;
    end if;
  end if;
  -- step 61 of 173
  if not ax_stop and (ax_done < 61) then
    if ax_done < 61 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0061$create or replace function public.crm_look291(p_org uuid, p_who text, p_kind text, p_ref text) returns void language sql security definer set search_path = pg_catalog, public as $$
  insert into public.crm_looks291 (org_id, who, kind, ref, slot) values (p_org, p_who, p_kind, p_ref, (extract(epoch from now()) / 600)::bigint) on conflict do nothing $$
$s0061$;
      if ax_done < 61 then ax_done := 61; end if;
    end if;
  end if;
  -- step 62 of 173
  if not ax_stop and (ax_done < 62) then
    if ax_done < 62 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0062$create or replace function public.crm_date291(p text) returns date language plpgsql immutable set search_path = pg_catalog as $$
begin if p !~ '^\d{4}-\d{2}-\d{2}$' then return null; end if; return p::date; exception when others then return null; end $$
$s0062$;
      if ax_done < 62 then ax_done := 62; end if;
    end if;
  end if;
  -- step 63 of 173
  if not ax_stop and (ax_done < 63) then
    if ax_done < 63 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0063$create or replace function public.crm_uuid291(p text) returns uuid language sql immutable set search_path = pg_catalog as $$
  select case when p ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then p::uuid end $$
$s0063$;
      if ax_done < 63 then ax_done := 63; end if;
    end if;
  end if;
  -- step 64 of 173
  if not ax_stop and (ax_done < 64) then
    if ax_done < 64 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0064$-- 4) ROW 25: WHO LOOKED (managers see who opened a contact, a deal, a quote, an invoice or a case) ------------------------------------------------------------------------------------------------------------
create or replace function public.crm_looks_of291(p_user uuid, p_kind text, p_ref text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.user_roles_admin_manager_team_member');
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
  return jsonb_build_object('ok', true, 'looks', (select coalesce(jsonb_agg(jsonb_build_object('who', who, 'kind', kind, 'ref', ref, 'at', at) order by at desc), '[]') from
    (select * from public.crm_looks291 where org_id = (c ->> 'org_id')::uuid and (p_kind is null or kind = p_kind) and (p_ref is null or ref = p_ref) order by at desc limit 200) x));
end $$
$s0064$;
      if ax_done < 64 then ax_done := 64; end if;
    end if;
  end if;
  -- step 65 of 173
  if not ax_stop and (ax_done < 65) then
    if ax_done < 65 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0065$-- 5) ROWS 14 AND 16: NOTES, MENTIONS, AND NOTES WRITTEN WITHOUT INTERNET (the device gives each note its own id, so a note that is sent twice is kept once) ----------------------------------------------------
create or replace function public.crm_note_add291(p_user uuid, p_note jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.notes_and_attachments_on_any_contact_or', true); org uuid; me text; em text := public.crm_mail291(p_note ->> 'email'); d uuid := public.crm_uuid291(p_note ->> 'deal_id'); who text[]; w timestamptz; nid uuid; x text; cid text := p_note ->> 'client_id';
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  org := (c ->> 'org_id')::uuid; me := c ->> 'email';
  if coalesce(cid, '') !~ '^[A-Za-z0-9_-]{8,64}$' then return public.crm_no291('client_id_needed'); end if;
  if length(btrim(coalesce(p_note ->> 'body', ''))) not between 1 and 8000 then return public.crm_no291('note_is_empty_or_too_long'); end if;
  if d is not null and not exists (select 1 from public.crm_deals where id = d and org_id = org) then return public.crm_no291('deal_not_found'); end if;
  if em is null and d is null then return public.crm_no291('contact_or_deal_needed'); end if;
  select id into nid from public.crm_notes291 where org_id = org and author = me and client_id = cid;
  if nid is not null then return jsonb_build_object('ok', true, 'id', nid, 'already', true); end if;
  select coalesce(array_agg(distinct lower(m[1])), '{}') into who from regexp_matches(p_note ->> 'body', '@([A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+[A-Za-z0-9])', 'g') m;
  who := array(select u from unnest(who) u where public.crm_member291(org, u) and u <> me limit 20);
  begin w := (p_note ->> 'written_at')::timestamptz; exception when others then w := null; end;
  if w is null or w > now() + interval '5 minutes' or w < now() - interval '90 days' then w := now(); end if;
  insert into public.crm_notes291 (org_id, client_id, email, deal_id, body, mentions, author, written_at) values (org, cid, em, d, btrim(p_note ->> 'body'), who, me, w) on conflict (org_id, author, client_id) do nothing returning id into nid;
  if nid is null then select id into nid from public.crm_notes291 where org_id = org and author = me and client_id = cid; return jsonb_build_object('ok', true, 'id', nid, 'already', true); end if;
  foreach x in array who loop
    insert into public.crm_mentions (org_id, actor, target, context, deal_id) values (org, me, x, left(btrim(p_note ->> 'body'), 200), d);
    perform public.crm_tell291(org, x, 'mention', me || ' mentioned you in a note', nid::text, 'note:' || nid);
  end loop;
  return jsonb_build_object('ok', true, 'id', nid, 'told', to_jsonb(who));
end $$
$s0065$;
      if ax_done < 65 then ax_done := 65; end if;
    end if;
  end if;
  -- step 66 of 173
  if not ax_stop and (ax_done < 66) then
    if ax_done < 66 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0066$create or replace function public.crm_notes_sync291(p_user uuid, p_notes jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare x jsonb; o jsonb := '[]';
begin
  if jsonb_typeof(p_notes) is distinct from 'array' or jsonb_array_length(p_notes) not between 1 and 100 then return public.crm_no291('between_1_and_100_notes'); end if;
  for x in select value from jsonb_array_elements(p_notes) loop o := o || jsonb_build_array(jsonb_build_object('client_id', x ->> 'client_id') || public.crm_note_add291(p_user, x)); end loop;
  return jsonb_build_object('ok', true, 'notes', o);
end $$
$s0066$;
      if ax_done < 66 then ax_done := 66; end if;
    end if;
  end if;
  -- step 67 of 173
  if not ax_stop and (ax_done < 67) then
    if ax_done < 67 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0067$create or replace function public.crm_notes_list291(p_user uuid, p_email text, p_deal uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.notes_and_attachments_on_any_contact_or');
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  return jsonb_build_object('ok', true, 'notes', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'body', body, 'author', author, 'mentions', mentions, 'deal_id', deal_id, 'email', email, 'written_at', written_at) order by written_at desc), '[]') from
    (select * from public.crm_notes291 where org_id = (c ->> 'org_id')::uuid and (p_email is null or email = public.crm_mail291(p_email)) and (p_deal is null or deal_id = p_deal) order by written_at desc limit 200) n));
end $$
$s0067$;
      if ax_done < 67 then ax_done := 67; end if;
    end if;
  end if;
  -- step 68 of 173
  if not ax_stop and (ax_done < 68) then
    if ax_done < 68 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0068$-- 6) ROW 15: THE CALL LOG ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_call_log291(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.call_logging_with_outcome_tracking', true); org uuid; me text; em text := public.crm_mail291(p ->> 'email'); d uuid := public.crm_uuid291(p ->> 'deal_id'); w timestamptz; cid uuid; m int;
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  org := (c ->> 'org_id')::uuid; me := c ->> 'email';
  if em is null then return public.crm_no291('contact_or_deal_needed'); end if;
  if coalesce(p ->> 'client_id', '') !~ '^[A-Za-z0-9_-]{8,64}$' then return public.crm_no291('client_id_needed'); end if;
  if coalesce(p ->> 'outcome', '') not in ('answered', 'no_answer', 'voicemail', 'busy', 'wrong_number') or coalesce(p ->> 'direction', 'out') not in ('in', 'out') then return public.crm_no291('unknown_outcome'); end if;
  if d is not null and not exists (select 1 from public.crm_deals where id = d and org_id = org) then return public.crm_no291('deal_not_found'); end if;
  m := case when p ->> 'minutes' ~ '^\d{1,4}$' then least((p ->> 'minutes')::int, 1440) else 0 end;
  begin w := (p ->> 'called_at')::timestamptz; exception when others then w := null; end;
  if w is null or w > now() + interval '5 minutes' or w < now() - interval '90 days' then w := now(); end if;
  insert into public.crm_calls291 (org_id, client_id, email, deal_id, direction, outcome, minutes, said, next_step, actor, called_at)
    values (org, p ->> 'client_id', em, d, coalesce(p ->> 'direction', 'out'), p ->> 'outcome', m, nullif(left(btrim(p ->> 'said'), 4000), ''), nullif(left(btrim(p ->> 'next_step'), 500), ''), me, w) on conflict (org_id, actor, client_id) do nothing returning id into cid;
  if cid is null then return jsonb_build_object('ok', true, 'already', true); end if;
  if d is not null then update public.crm_deals set updated_at = now(), next_step = coalesce(nullif(left(btrim(p ->> 'next_step'), 500), ''), next_step) where id = d and org_id = org; end if;
  return jsonb_build_object('ok', true, 'id', cid);
end $$
$s0068$;
      if ax_done < 68 then ax_done := 68; end if;
    end if;
  end if;
  -- step 69 of 173
  if not ax_stop and (ax_done < 69) then
    if ax_done < 69 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0069$create or replace function public.crm_calls_list291(p_user uuid, p_email text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.call_logging_with_outcome_tracking');
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  return jsonb_build_object('ok', true, 'calls', (select coalesce(jsonb_agg(to_jsonb(x) - 'org_id' - 'client_id' order by called_at desc), '[]') from
    (select * from public.crm_calls291 where org_id = (c ->> 'org_id')::uuid and (p_email is null or email = public.crm_mail291(p_email)) order by called_at desc limit 200) x));
end $$
$s0069$;
      if ax_done < 69 then ax_done := 69; end if;
    end if;
  end if;
  -- step 70 of 173
  if not ax_stop and (ax_done < 70) then
    if ax_done < 70 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0070$-- 7) ROW 1: ONE TIMELINE OF A PERSON, WITH A FILTER (a mail shows its subject, never its text) ---------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_timeline_kinds291() returns text[] language sql immutable set search_path = pg_catalog as $$ select array['mail', 'note', 'call', 'quote', 'invoice', 'ticket', 'deal'] $$
$s0070$;
      if ax_done < 70 then ax_done := 70; end if;
    end if;
  end if;
  -- step 71 of 173
  if not ax_stop and (ax_done < 71) then
    if ax_done < 71 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0071$create or replace function public.crm_timeline291(p_user uuid, p_email text, p_kinds text[], p_before timestamptz, p_limit int) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.360_contact_timeline_every_email_note_and'); org uuid; em text := public.crm_mail291(p_email); k text[] := coalesce(nullif(p_kinds, '{}'), public.crm_timeline_kinds291()); b timestamptz := coalesce(p_before, 'infinity'); n int := least(greatest(coalesce(p_limit, 50), 1), 200); r jsonb;
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  if em is null then return public.crm_no291('contact_or_deal_needed'); end if;
  if not k <@ public.crm_timeline_kinds291() then return public.crm_no291('unknown_kind'); end if;
  org := (c ->> 'org_id')::uuid;
  select coalesce(jsonb_agg(to_jsonb(t) order by t.at desc), '[]') into r from (
    select * from (
      (select 'mail' kind, m.id::text ref, coalesce(m.subject, '(no subject)') title, case m.direction::text when 'in' then 'received' else 'sent' end note, coalesce(m.from_address, '') who, coalesce(m.sent_at, m.created_at) at from public.mail_messages m
        where 'mail' = any (k) and m.org_id = org and (lower(m.from_address) = em or em = any (m.to_addresses)) and coalesce(m.sent_at, m.created_at) < b order by 6 desc limit n)
      union all (select 'note', id::text, left(body, 300), case when deal_id is null then '' else 'on a deal' end, author, written_at from public.crm_notes291 where 'note' = any (k) and org_id = org and email = em and written_at < b order by 6 desc limit n)
      union all (select 'call', id::text, coalesce(said, ''), direction || ', ' || replace(outcome, '_', ' ') || ', ' || minutes || ' min', actor, called_at from public.crm_calls291 where 'call' = any (k) and org_id = org and email = em and called_at < b order by 6 desc limit n)
      union all (select 'quote', id::text, title, state || ', ' || currency || ' ' || total, owner, coalesce(signed_at, viewed_at, sent_at, created_at) from public.crm_quotes291 where 'quote' = any (k) and org_id = org and email = em and coalesce(signed_at, viewed_at, sent_at, created_at) < b order by 6 desc limit n)
      union all (select 'invoice', id::text, title, state || ', ' || currency || ' ' || total, owner, coalesce(paid_at, sent_at, created_at) from public.crm_invoices291 where 'invoice' = any (k) and org_id = org and email = em and coalesce(paid_at, sent_at, created_at) < b order by 6 desc limit n)
      union all (select 'ticket', id::text, subject, state, coalesce(owner, ''), opened_at from public.crm_tickets291 where 'ticket' = any (k) and org_id = org and email = em and opened_at < b order by 6 desc limit n)
      union all (select 'deal', id::text, title, stage || ', ' || currency || ' ' || value, coalesce(owner, ''), updated_at from public.crm_deals where 'deal' = any (k) and org_id = org and lower(contact_email) = em and updated_at < b order by 6 desc limit n)
    ) u order by at desc limit n) t;
  perform public.crm_look291(org, c ->> 'email', 'contact', em);
  return jsonb_build_object('ok', true, 'email', em, 'kinds', to_jsonb(public.crm_timeline_kinds291()), 'timeline', r);
end $$
$s0071$;
      if ax_done < 71 then ax_done := 71; end if;
    end if;
  end if;
  -- step 72 of 173
  if not ax_stop and (ax_done < 72) then
    if ax_done < 72 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0072$-- 8) ROW 8: A LEAD FROM A MAIL (the sender of the thread becomes a lead once; the text of the mail is not read) ----------------------------------------------------------------------------------------------------
create or replace function public.crm_lead_from_mail291(p_user uuid, p_thread uuid) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.email_to_lead_conversion_every_inbound_email', true); org uuid; t record; em text; lid uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  org := (c ->> 'org_id')::uuid;
  select m.from_address, m.from_name, th.subject into t from public.mail_messages m join public.mail_threads th on th.id = m.thread_id where th.id = p_thread and th.org_id = org and m.direction = 'in' order by m.sent_at limit 1;
  if not found then return public.crm_no291('mail_not_found'); end if;
  em := public.crm_mail291(t.from_address);
  if em is null or public.crm_member291(org, em) or em ~ '^(no-?reply|mailer-daemon|postmaster|bounce)' then return public.crm_no291('not_a_customer_address'); end if;
  perform pg_advisory_xact_lock(hashtextextended('crm_lead291:' || org || em, 0));
  select id into lid from public.crm_leads where org_id = org and lower(email) = em limit 1;
  if lid is not null then return jsonb_build_object('ok', true, 'id', lid, 'already', true); end if;
  insert into public.crm_leads (org_id, email, display_name, company, source, owner, state) values (org, em, nullif(left(btrim(t.from_name), 200), ''), (select name from public.companies where org_id = org and domain = split_part(em, '@', 2) limit 1), 'mail', c ->> 'email', 'new') returning id into lid;
  perform public.crm_log291(org, 'lead.from_mail', c ->> 'email', lid::text, jsonb_build_object('thread', p_thread));
  return jsonb_build_object('ok', true, 'id', lid);
end $$
$s0072$;
      if ax_done < 72 then ax_done := 72; end if;
    end if;
  end if;
  -- step 73 of 173
  if not ax_stop and (ax_done < 73) then
    if ax_done < 73 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0073$-- 9) THE PEOPLE OF A COMPANY AS ONE LIST: used by segments, campaigns, scoring and tidiness -------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_people291(p_org uuid) returns table (email text, name text, company text, source text, score numeric, stage text, value numeric, last_days int, owner text, tags text[], custom jsonb) language sql stable security definer set search_path = pg_catalog, public as $$
  with a as (select lower(primary_address) em from public.contacts where org_id = p_org union select lower(l.email) from public.crm_leads l where org_id = p_org union select lower(contact_email) from public.crm_deals where org_id = p_org and coalesce(contact_email, '') <> '')
  select a.em, coalesce(ct.display_name, l.display_name), coalesce(l.company, d.company, ct.company_domain), l.source, l.score, d.stage::text, d.value,
    (extract(epoch from now() - greatest(cs.last_contact_at, l.last_touch_at, l.created_at, d.updated_at)) / 86400)::int, coalesce(d.owner, l.owner),
    coalesce((select array_agg(lower(g.name) order by g.name) from public.contact_tag_map mp join public.contact_tags g on g.id = mp.tag_id where g.org_id = p_org and mp.contact_id = ct.id), '{}'), coalesce(l.custom, '{}') || coalesce(d.custom, '{}')
  from a left join lateral (select * from public.contacts x where x.org_id = p_org and lower(x.primary_address) = a.em limit 1) ct on true
         left join public.contact_stats cs on cs.contact_id = ct.id
         left join lateral (select * from public.crm_leads x where x.org_id = p_org and lower(x.email) = a.em order by x.created_at limit 1) l on true
         left join lateral (select * from public.crm_deals x where x.org_id = p_org and lower(x.contact_email) = a.em order by x.updated_at desc limit 1) d on true
  where public.crm_mail291(a.em) is not null $$
$s0073$;
      if ax_done < 73 then ax_done := 73; end if;
    end if;
  end if;
  -- step 74 of 173
  if not ax_stop and (ax_done < 74) then
    if ax_done < 74 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0074$create or replace function public.crm_test_ok291(p jsonb) returns boolean language sql immutable set search_path = pg_catalog as $$
  select jsonb_typeof(p) = 'object' and coalesce(p ->> 'field', '') ~ '^(name|company|source|stage|owner|tag|score|value|last_days|domain|custom\.[a-z][a-z0-9_]{0,29})$' and coalesce(p ->> 'op', '') in ('is', 'is_not', 'has', 'at_least', 'at_most', 'empty') and length(coalesce(p ->> 'value', '')) <= 200
    and (p ->> 'op' not in ('at_least', 'at_most') or coalesce(p ->> 'value', '') ~ '^-?\d{1,12}(\.\d{1,4})?$') and (p ->> 'op' <> 'has' or length(btrim(coalesce(p ->> 'value', ''))) > 0) $$
$s0074$;
      if ax_done < 74 then ax_done := 74; end if;
    end if;
  end if;
  -- step 75 of 173
  if not ax_stop and (ax_done < 75) then
    if ax_done < 75 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0075$create or replace function public.crm_test291(r jsonb, p jsonb) returns boolean language plpgsql immutable set search_path = pg_catalog as $$
declare f text := p ->> 'field'; o text := p ->> 'op'; v text := lower(btrim(coalesce(p ->> 'value', ''))); h text; num numeric;
begin
  if f = 'tag' then
    if o = 'empty' then return jsonb_array_length(coalesce(r -> 'tags', '[]')) = 0; end if;
    return case o when 'is_not' then not coalesce(r -> 'tags', '[]') ? v else coalesce(r -> 'tags', '[]') ? v end;
  end if;
  h := case when f = 'domain' then split_part(r ->> 'email', '@', 2) when f like 'custom.%' then r -> 'custom' ->> substr(f, 8) else r ->> f end;
  if o = 'empty' then return coalesce(btrim(h), '') = ''; end if;
  if o in ('at_least', 'at_most') then
    if h is null or h !~ '^-?\d+(\.\d+)?$' then return false; end if;
    num := h::numeric; return case o when 'at_least' then num >= v::numeric else num <= v::numeric end;
  end if;
  h := lower(btrim(coalesce(h, '')));
  return case o when 'is' then h = v when 'is_not' then h <> v else position(v in h) > 0 end;
end $$
$s0075$;
      if ax_done < 75 then ax_done := 75; end if;
    end if;
  end if;
  -- step 76 of 173
  if not ax_stop and (ax_done < 76) then
    if ax_done < 76 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0076$-- 10) ROW 11: SMART SEGMENTS (a rule, not a list: a person enters and leaves by himself) ----------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_rule_ok291(p jsonb) returns boolean language sql immutable set search_path = pg_catalog, public as $$
  select jsonb_typeof(p) = 'object' and coalesce(p ->> 'match', 'all') in ('all', 'any') and jsonb_typeof(p -> 'tests') = 'array' and jsonb_array_length(p -> 'tests') between 1 and 10 and (select bool_and(public.crm_test_ok291(t)) from jsonb_array_elements(p -> 'tests') t) $$
$s0076$;
      if ax_done < 76 then ax_done := 76; end if;
    end if;
  end if;
  -- step 77 of 173
  if not ax_stop and (ax_done < 77) then
    if ax_done < 77 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0077$create or replace function public.crm_segment_emails291(p_org uuid, p_rule jsonb) returns setof text language sql stable security definer set search_path = pg_catalog, public as $$
  select x.email from public.crm_people291(p_org) x where case coalesce(p_rule ->> 'match', 'all') when 'any' then (select bool_or(public.crm_test291(to_jsonb(x), t)) from jsonb_array_elements(p_rule -> 'tests') t) else (select bool_and(public.crm_test291(to_jsonb(x), t)) from jsonb_array_elements(p_rule -> 'tests') t) end $$
$s0077$;
      if ax_done < 77 then ax_done := 77; end if;
    end if;
  end if;
  -- step 78 of 173
  if not ax_stop and (ax_done < 78) then
    if ax_done < 78 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0078$create or replace function public.crm_segments_list291(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.smart_segments_auto_updating_contact_lists_by'); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  return jsonb_build_object('ok', true, 'segments', (select coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'name', s.name, 'rule', s.rule, 'people', (select count(*) from public.crm_segment_emails291(org, s.rule))) order by s.name), '[]') from public.crm_segments291 s where s.org_id = org));
end $$
$s0078$;
      if ax_done < 78 then ax_done := 78; end if;
    end if;
  end if;
  -- step 79 of 173
  if not ax_stop and (ax_done < 79) then
    if ax_done < 79 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0079$create or replace function public.crm_segment_save291(p_user uuid, p_id uuid, p_name text, p_rule jsonb, p_delete boolean default false) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.smart_segments_auto_updating_contact_lists_by', true); org uuid; sid uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p_delete then
    if exists (select 1 from public.crm_campaigns291 where segment_id = p_id and org_id = org) then return public.crm_no291('used_by_a_campaign'); end if;
    delete from public.crm_segments291 where id = p_id and org_id = org; return case when found then '{"ok":true}'::jsonb else public.crm_no291('not_found') end;
  end if;
  if length(btrim(coalesce(p_name, ''))) not between 1 and 80 then return public.crm_no291('name_needed'); end if;
  if not coalesce(public.crm_rule_ok291(p_rule), false) then return public.crm_no291('rule_not_understood'); end if;
  if p_id is null then insert into public.crm_segments291 (org_id, name, rule, owner) values (org, btrim(p_name), p_rule, c ->> 'email') returning id into sid;
  else update public.crm_segments291 set name = btrim(p_name), rule = p_rule where id = p_id and org_id = org returning id into sid; if sid is null then return public.crm_no291('not_found'); end if; end if;
  return jsonb_build_object('ok', true, 'id', sid, 'people', (select count(*) from public.crm_segment_emails291(org, p_rule)));
exception when unique_violation then return public.crm_no291('name_is_used');
end $$
$s0079$;
      if ax_done < 79 then ax_done := 79; end if;
    end if;
  end if;
  -- step 80 of 173
  if not ax_stop and (ax_done < 80) then
    if ax_done < 80 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0080$create or replace function public.crm_segment_people291(p_user uuid, p_id uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.smart_segments_auto_updating_contact_lists_by'); org uuid; r jsonb;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  select rule into r from public.crm_segments291 where id = p_id and org_id = org; if r is null then return public.crm_no291('not_found'); end if;
  return jsonb_build_object('ok', true, 'people', (select coalesce(jsonb_agg(jsonb_build_object('email', p.email, 'name', p.name, 'company', p.company) order by p.email), '[]') from public.crm_people291(org) p where p.email in (select public.crm_segment_emails291(org, r))));
end $$
$s0080$;
      if ax_done < 80 then ax_done := 80; end if;
    end if;
  end if;
  -- step 81 of 173
  if not ax_stop and (ax_done < 81) then
    if ax_done < 81 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0081$-- 11) ROW 9: HOW TIDY THE RECORDS ARE, 0 TO 100, WITH THE REASON OF EVERY LOST POINT -------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_hygiene291(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.duplicate_detection_on_import'); org uuid; n int; a int; b int; o int; s int; d int;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  select count(*), count(*) filter (where coalesce(btrim(name), '') = ''), count(*) filter (where coalesce(btrim(company), '') = ''), count(*) filter (where coalesce(owner, '') = ''), count(*) filter (where last_days > 180) into n, a, b, o, s from public.crm_people291(org);
  select coalesce(sum(k - 1), 0) into d from (select count(*) k from public.crm_leads where org_id = org group by lower(email) having count(*) > 1) q;
  if n = 0 then return jsonb_build_object('ok', true, 'people', 0, 'score', null, 'why', '[]'::jsonb); end if;
  return jsonb_build_object('ok', true, 'people', n, 'score', greatest(0, round(100 - 25.0 * a / n - 20.0 * b / n - 20.0 * o / n - 15.0 * s / n - 20.0 * least(d, n) / n)::int),
    'why', jsonb_build_array(jsonb_build_object('what', 'no name', 'people', a), jsonb_build_object('what', 'no company', 'people', b), jsonb_build_object('what', 'no owner', 'people', o), jsonb_build_object('what', 'no contact for 180 days', 'people', s), jsonb_build_object('what', 'written twice', 'people', d)));
end $$
$s0081$;
      if ax_done < 81 then ax_done := 81; end if;
    end if;
  end if;
  -- step 82 of 173
  if not ax_stop and (ax_done < 82) then
    if ax_done < 82 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0082$-- 12) ROW 10: DETAILS OF A COMPANY FROM ITS OWN WEBSITE (the engine reads the page; only the domain of a known contact is allowed) ----------------------------------------------------------------------------------
create or replace function public.crm_company_details291(p_user uuid, p_domain text, p_found jsonb default null) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.full_crm_with_unlimited_contacts_and_companies', p_found is not null); org uuid; d text := lower(btrim(coalesce(p_domain, ''))); r public.crm_company_details291;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if d !~ '^[a-z0-9-]+(\.[a-z0-9-]+)+$' or not exists (select 1 from public.crm_people291(org) where split_part(email, '@', 2) = d) then return public.crm_no291('no_contact_of_this_company'); end if;
  if p_found is not null then
    insert into public.crm_company_details291 as x (org_id, domain, name, industry, size, title, about, phone, place, source_url) values (org, d, nullif(left(btrim(p_found ->> 'name'), 120), ''), nullif(left(btrim(p_found ->> 'industry'), 120), ''), nullif(left(btrim(p_found ->> 'size'), 40), ''), nullif(left(btrim(p_found ->> 'title'), 200), ''), nullif(left(btrim(p_found ->> 'about'), 1000), ''), nullif(left(btrim(p_found ->> 'phone'), 60), ''), nullif(left(btrim(p_found ->> 'place'), 300), ''), left(p_found ->> 'url', 500))
      on conflict (org_id, domain) do update set name = excluded.name, industry = excluded.industry, size = excluded.size, title = excluded.title, about = excluded.about, phone = excluded.phone, place = excluded.place, source_url = excluded.source_url, read_at = now();
    -- an empty company of a contact is filled with the name the company writes about itself; what a person wrote is never changed
    update public.crm_leads l set company = left(btrim(p_found ->> 'name'), 120) where l.org_id = org and split_part(lower(l.email), '@', 2) = d and coalesce(btrim(l.company), '') = '' and nullif(btrim(p_found ->> 'name'), '') is not null;
  end if;
  select * into r from public.crm_company_details291 where org_id = org and domain = d;
  return jsonb_build_object('ok', true, 'domain', d, 'fresh', coalesce(r.read_at > now() - interval '30 days', false), 'details', case when r.domain is null then null else to_jsonb(r) - 'org_id' end);
end $$
$s0082$;
      if ax_done < 82 then ax_done := 82; end if;
    end if;
  end if;
  -- step 83 of 173
  if not ax_stop and (ax_done < 83) then
    if ax_done < 83 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0083$-- 13) ROW 12: A FORM ANYWHERE (its address; the engine writes the snippet) -------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_form_embed291(p_user uuid, p_form uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.lead_capture_web_forms_drag_and_drop'); f record;
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  select slug, name, active into f from public.crm_forms where id = p_form and org_id = (c ->> 'org_id')::uuid;
  if not found then return public.crm_no291('not_found'); end if;
  return jsonb_build_object('ok', true, 'slug', f.slug, 'name', f.name, 'active', f.active);
end $$
$s0083$;
      if ax_done < 83 then ax_done := 83; end if;
    end if;
  end if;
  -- step 84 of 173
  if not ax_stop and (ax_done < 84) then
    if ax_done < 84 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0084$-- 14) ROW 4 AND 13: THE SHARED INBOX WITH ONE OWNER PER MAIL, AND TAKING TURNS -----------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_group_next291(p_org uuid, p_group uuid) returns text language plpgsql security definer set search_path = pg_catalog, public as $$
declare g record; p text[];
begin
  update public.crm_groups291 set turn = turn + 1 where id = p_group and org_id = p_org returning people, turn into g; if not found then return null; end if;
  p := array(select x.u from unnest(g.people) with ordinality x(u, i) where public.crm_member291(p_org, x.u) order by x.i);
  if cardinality(p) = 0 then return null; end if;
  return p[((g.turn - 1) % cardinality(p)) + 1];
end $$
$s0084$;
      if ax_done < 84 then ax_done := 84; end if;
    end if;
  end if;
  -- step 85 of 173
  if not ax_stop and (ax_done < 85) then
    if ax_done < 85 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0085$-- the teams of a company with whose turn it is next; without this list no screen could show or pick a team
create or replace function public.crm_groups_list291(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.round_robin_email_assignment_to_team_members');
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  return jsonb_build_object('ok', true, 'groups', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'name', name, 'people', to_jsonb(people), 'next', on_[1 + (turn % greatest(cardinality(on_), 1))::int]) order by name), '[]') from (select g.*, array(select w.u from unnest(g.people) with ordinality w(u, i) where public.crm_member291(g.org_id, w.u) order by w.i) on_ from public.crm_groups291 g where g.org_id = (c ->> 'org_id')::uuid) q));
end $$
$s0085$;
      if ax_done < 85 then ax_done := 85; end if;
    end if;
  end if;
  -- step 86 of 173
  if not ax_stop and (ax_done < 86) then
    if ax_done < 86 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0086$create or replace function public.crm_groups_save291(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.round_robin_email_assignment_to_team_members', true); org uuid; pe text[]; gid uuid := public.crm_uuid291(p ->> 'id');
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
  if (p ->> 'delete')::boolean is true then delete from public.crm_groups291 where id = gid and org_id = org; return case when found then '{"ok":true}'::jsonb else public.crm_no291('not_found') end; end if;
  pe := array(select distinct lower(btrim(x)) from jsonb_array_elements_text(case when jsonb_typeof(p -> 'people') = 'array' then p -> 'people' else '[]' end) x);
  if cardinality(pe) not between 1 and 200 or exists (select 1 from unnest(pe) u where not public.crm_member291(org, u)) then return public.crm_no291('person_not_in_company'); end if;
  if length(btrim(coalesce(p ->> 'name', ''))) not between 1 and 60 then return public.crm_no291('name_needed'); end if;
  if gid is null then insert into public.crm_groups291 (org_id, name, people) values (org, btrim(p ->> 'name'), pe) returning id into gid;
  else update public.crm_groups291 set name = btrim(p ->> 'name'), people = pe where id = gid and org_id = org; if not found then return public.crm_no291('not_found'); end if; end if;
  return jsonb_build_object('ok', true, 'id', gid);
exception when unique_violation then return public.crm_no291('name_is_used');
end $$
$s0086$;
      if ax_done < 86 then ax_done := 86; end if;
    end if;
  end if;
  -- step 87 of 173
  if not ax_stop and (ax_done < 87) then
    if ax_done < 87 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0087$create or replace function public.crm_assign_next291(p_user uuid, p_group uuid, p_deal uuid, p_lead uuid) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.round_robin_email_assignment_to_team_members', true); org uuid; w text; ttl text;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if (p_deal is null) = (p_lead is null) then return public.crm_no291('one_deal_or_one_lead'); end if;
  select title into ttl from public.crm_deals where id = p_deal and org_id = org; if p_deal is not null and not found then return public.crm_no291('deal_not_found'); end if;
  if p_lead is not null then select email into ttl from public.crm_leads where id = p_lead and org_id = org; if not found then return public.crm_no291('not_found'); end if; end if;
  w := public.crm_group_next291(org, p_group); if w is null then return public.crm_no291('nobody_in_this_group'); end if;
  update public.crm_deals set owner = w, updated_at = now() where id = p_deal and org_id = org; update public.crm_leads set owner = w where id = p_lead and org_id = org;
  perform public.crm_tell291(org, w, 'given', 'You are now the owner of ' || ttl, coalesce(p_deal, p_lead)::text, 'given:' || coalesce(p_deal, p_lead) || ':' || w || ':' || current_date);
  perform public.crm_log291(org, 'assign.turn', c ->> 'email', coalesce(p_deal, p_lead)::text, jsonb_build_object('owner', w));
  return jsonb_build_object('ok', true, 'owner', w);
end $$
$s0087$;
      if ax_done < 87 then ax_done := 87; end if;
    end if;
  end if;
  -- step 88 of 173
  if not ax_stop and (ax_done < 88) then
    if ax_done < 88 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0088$create or replace function public.crm_inbox_list291(p_user uuid, p_address text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.shared_team_inbox_assign_incoming_emails_like'); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  return jsonb_build_object('ok', true, 'addresses', (select coalesce(jsonb_agg(jsonb_build_object('address', address, 'group_id', group_id) order by address), '[]') from public.crm_inbox291 where org_id = org),
    'mails', (select coalesce(jsonb_agg(to_jsonb(x) order by x.last_message_at desc), '[]') from (select t.id, t.mailbox_address address, t.subject, t.from_name, t.from_address, t.last_message_at, o.owner, coalesce(o.version, 0) version from public.mail_threads t join public.crm_inbox291 i on i.org_id = org and i.address = lower(t.mailbox_address)
       left join public.crm_inbox_owners291 o on o.org_id = org and o.thread_id = t.id where t.org_id = org and t.folder = 'inbox' and (p_address is null or i.address = lower(btrim(p_address))) order by t.last_message_at desc limit 200) x));
end $$
$s0088$;
      if ax_done < 88 then ax_done := 88; end if;
    end if;
  end if;
  -- step 89 of 173
  if not ax_stop and (ax_done < 89) then
    if ax_done < 89 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0089$create or replace function public.crm_inbox_set291(p_user uuid, p_address text, p_group uuid, p_remove boolean default false) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.shared_team_inbox_assign_incoming_emails_like', true); org uuid; a text := public.crm_mail291(p_address);
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
  if p_remove then delete from public.crm_inbox291 where org_id = org and address = a; return '{"ok":true}'; end if;
  if a is null or not exists (select 1 from public.mail_accounts where org_id = org and lower(address) = a) then return public.crm_no291('address_not_in_company'); end if;
  if public.crm_member291(org, a) then return public.crm_no291('that_is_the_mailbox_of_a_person'); end if;
  if p_group is not null and not exists (select 1 from public.crm_groups291 where id = p_group and org_id = org) then return public.crm_no291('not_found'); end if;
  insert into public.crm_inbox291 (org_id, address, group_id) values (org, a, p_group) on conflict (org_id, address) do update set group_id = excluded.group_id;
  perform public.crm_log291(org, 'inbox.shared', c ->> 'email', a, jsonb_build_object('group', p_group)); return '{"ok":true}';
end $$
$s0089$;
      if ax_done < 89 then ax_done := 89; end if;
    end if;
  end if;
  -- step 90 of 173
  if not ax_stop and (ax_done < 90) then
    if ax_done < 90 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0090$create or replace function public.crm_inbox_assign291(p_user uuid, p_thread uuid, p_owner text, p_version int) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.shared_team_inbox_assign_incoming_emails_like', true); org uuid; o public.crm_inbox_owners291; w text := lower(btrim(coalesce(p_owner, ''))); s text;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  select t.subject into s from public.mail_threads t join public.crm_inbox291 i on i.org_id = org and i.address = lower(t.mailbox_address) where t.id = p_thread and t.org_id = org; if not found then return public.crm_no291('mail_not_found'); end if;
  if not public.crm_member291(org, w) then return public.crm_no291('person_not_in_company'); end if;
  perform pg_advisory_xact_lock(hashtextextended('crm_inbox291:' || p_thread, 0));
  select * into o from public.crm_inbox_owners291 where org_id = org and thread_id = p_thread;
  if coalesce(o.version, 0) <> coalesce(p_version, 0) then return public.crm_no291('someone_was_faster') || jsonb_build_object('owner', o.owner, 'version', o.version); end if;
  insert into public.crm_inbox_owners291 (org_id, thread_id, owner, given_by) values (org, p_thread, w, c ->> 'email') on conflict (org_id, thread_id) do update set owner = excluded.owner, given_by = excluded.given_by, at = now(), version = public.crm_inbox_owners291.version + 1 returning * into o;
  if w <> c ->> 'email' then perform public.crm_tell291(org, w, 'given', 'A mail was given to you: ' || coalesce(s, '(no subject)'), p_thread::text, 'mail:' || p_thread || ':' || o.version); end if;
  return jsonb_build_object('ok', true, 'owner', o.owner, 'version', o.version);
end $$
$s0090$;
      if ax_done < 90 then ax_done := 90; end if;
    end if;
  end if;
  -- step 91 of 173
  if not ax_stop and (ax_done < 91) then
    if ax_done < 91 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0091$-- 15) ROW 4: WAITING TIMES (SLA) AND ALERTS -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_sla_save291(p_user uuid, p_kind text, p_hours int, p_warn int) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.sla_timers_on_deals_and_tickets_breach', true); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
  if coalesce(p_kind, '') not in ('deal', 'ticket') then return public.crm_no291('unknown_kind'); end if;
  if p_hours is null then delete from public.crm_sla_rules291 where org_id = org and kind = p_kind; return '{"ok":true}'; end if;
  if p_hours not between 1 and 2160 or coalesce(p_warn, 0) < 0 or coalesce(p_warn, 0) >= p_hours then return public.crm_no291('hours_not_possible'); end if;
  insert into public.crm_sla_rules291 values (org, p_kind, p_hours, coalesce(p_warn, 0)) on conflict (org_id, kind) do update set hours = excluded.hours, warn_hours = excluded.warn_hours; return '{"ok":true}';
end $$
$s0091$;
      if ax_done < 91 then ax_done := 91; end if;
    end if;
  end if;
  -- step 92 of 173
  if not ax_stop and (ax_done < 92) then
    if ax_done < 92 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0092$create or replace function public.crm_open_deals291(p_org uuid) returns table (id uuid, title text, owner text, stage text, value numeric, currency text, source text, email text, updated_at timestamptz, chance numeric) language sql stable security definer set search_path = pg_catalog, public as $$
  select d.id, d.title, d.owner, d.stage::text, d.value, d.currency, (select l.source from public.crm_leads l where l.org_id = p_org and lower(l.email) = lower(d.contact_email) limit 1), lower(d.contact_email), d.updated_at, coalesce(d.probability, s.probability, 0)
    from public.crm_deals d left join public.crm_pipeline_stages s on s.pipeline_id = d.pipeline_id and s.key = d.stage::text where d.org_id = p_org and coalesce(s.kind, case when d.stage::text in ('won', 'lost') then d.stage::text else 'open' end) = 'open' $$
$s0092$;
      if ax_done < 92 then ax_done := 92; end if;
    end if;
  end if;
  -- step 93 of 173
  if not ax_stop and (ax_done < 93) then
    if ax_done < 93 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0093$create or replace function public.crm_sla_state291(p_org uuid) returns table (kind text, ref uuid, title text, owner text, due_at timestamptz, late boolean, soon boolean) language sql stable security definer set search_path = pg_catalog, public as $$
  select 'deal', d.id, d.title, d.owner, d.updated_at + make_interval(hours => r.hours), now() > d.updated_at + make_interval(hours => r.hours), now() > d.updated_at + make_interval(hours => r.hours - r.warn_hours) from public.crm_sla_rules291 r, public.crm_open_deals291(p_org) d where r.org_id = p_org and r.kind = 'deal'
  union all select 'ticket', t.id, t.subject, t.owner, t.due_at, now() > t.due_at, now() > t.due_at - make_interval(hours => r.warn_hours) from public.crm_sla_rules291 r join public.crm_tickets291 t on t.org_id = r.org_id where r.org_id = p_org and r.kind = 'ticket' and t.state = 'open' and t.first_answer_at is null and t.due_at is not null $$
$s0093$;
      if ax_done < 93 then ax_done := 93; end if;
    end if;
  end if;
  -- step 94 of 173
  if not ax_stop and (ax_done < 94) then
    if ax_done < 94 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0094$create or replace function public.crm_sla_list291(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.sla_timers_on_deals_and_tickets_breach'); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  return jsonb_build_object('ok', true, 'rules', (select coalesce(jsonb_agg(jsonb_build_object('kind', kind, 'hours', hours, 'warn_hours', warn_hours)), '[]') from public.crm_sla_rules291 where org_id = org),
    'waiting', (select coalesce(jsonb_agg(to_jsonb(s) order by s.due_at), '[]') from (select * from public.crm_sla_state291(org) order by due_at limit 200) s));
end $$
$s0094$;
      if ax_done < 94 then ax_done := 94; end if;
    end if;
  end if;
  -- step 95 of 173
  if not ax_stop and (ax_done < 95) then
    if ax_done < 95 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0095$create or replace function public.crm_alerts_list291(p_user uuid, p_read uuid[] default null) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.notifications_inbox_alerts_mentions_rule_triggers_in'); org uuid; me text;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; me := c ->> 'email';
  update public.crm_alerts291 set read_at = now() where org_id = org and person = me and id = any (p_read) and read_at is null;
  return jsonb_build_object('ok', true, 'unread', (select count(*) from public.crm_alerts291 where org_id = org and person = me and read_at is null),
    'alerts', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'kind', kind, 'words', words, 'ref', ref, 'at', at, 'read', read_at is not null) order by at desc), '[]') from (select * from public.crm_alerts291 where org_id = org and person = me order by at desc limit 100) a));
end $$
$s0095$;
      if ax_done < 95 then ax_done := 95; end if;
    end if;
  end if;
  -- step 96 of 173
  if not ax_stop and (ax_done < 96) then
    if ax_done < 96 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0096$-- 16) ROW 17 AND 18: TEMPLATES, QUOTES, TWO PEOPLE EDITING, SIGNING, RENEWALS ------------------------------------------------------------------------------------------------------------------------------------------
-- the money of a paper is worked out here and nowhere else: a total that a browser sends is never read
create or replace function public.crm_total291(p_lines jsonb, p_tax numeric) returns numeric language plpgsql immutable set search_path = pg_catalog as $$
declare x jsonb; s numeric := 0; q numeric; u numeric;
begin
  if jsonb_typeof(p_lines) is distinct from 'array' or jsonb_array_length(p_lines) not between 1 and 100 or coalesce(p_tax, 0) not between 0 and 100 then return null; end if;
  for x in select value from jsonb_array_elements(p_lines) loop
    if jsonb_typeof(x) <> 'object' or length(btrim(coalesce(x ->> 'what', ''))) not between 1 and 300 or coalesce(x ->> 'qty', '') !~ '^\d{1,9}(\.\d{1,3})?$' or coalesce(x ->> 'price', '') !~ '^-?\d{1,12}(\.\d{1,2})?$' then return null; end if;
    q := (x ->> 'qty')::numeric; u := (x ->> 'price')::numeric; s := s + round(q * u, 2);
  end loop;
  s := round(s * (1 + coalesce(p_tax, 0) / 100), 2);
  return case when s >= 0 and s < 1000000000000 then s end;
end $$
$s0096$;
      if ax_done < 96 then ax_done := 96; end if;
    end if;
  end if;
  -- step 97 of 173
  if not ax_stop and (ax_done < 97) then
    if ax_done < 97 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0097$create or replace function public.crm_lines291(p jsonb) returns jsonb language sql immutable set search_path = pg_catalog as $$
  select jsonb_agg(jsonb_build_object('what', btrim(x ->> 'what'), 'qty', x ->> 'qty', 'price', x ->> 'price') order by o) from jsonb_array_elements(p) with ordinality e(x, o) $$
$s0097$;
      if ax_done < 97 then ax_done := 97; end if;
    end if;
  end if;
  -- step 98 of 173
  if not ax_stop and (ax_done < 98) then
    if ax_done < 98 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0098$create or replace function public.crm_quote_text291(q public.crm_quotes291) returns text language sql immutable set search_path = pg_catalog, public as $$
  select concat_ws(E'\n', 'anexo-quote-v1', q.org_id, q.id, q.no, q.version, q.email, q.title, q.currency, q.tax_percent, q.total, coalesce(q.valid_until::text, '-'), q.lines::text, q.intro) $$
$s0098$;
      if ax_done < 98 then ax_done := 98; end if;
    end if;
  end if;
  -- step 99 of 173
  if not ax_stop and (ax_done < 99) then
    if ax_done < 99 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0099$create or replace function public.crm_template_save291(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb; org uuid; k text := coalesce(p ->> 'kind', ''); tid uuid := public.crm_uuid291(p ->> 'id');
begin
  c := public.crm_in291(p_user, case k when 'mail' then 'crm.email_templates_with_merge_fields_name_company' else 'crm.quote_templates_library' end, true);
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if (p ->> 'delete')::boolean is true then delete from public.crm_templates291 where id = tid and org_id = org; return case when found then '{"ok":true}'::jsonb else public.crm_no291('not_found') end; end if;
  if k not in ('mail', 'quote', 'contract') then return public.crm_no291('unknown_kind'); end if;
  if length(btrim(coalesce(p ->> 'name', ''))) not between 1 and 80 or length(coalesce(p ->> 'body', '')) not between 1 and 40000 or length(coalesce(p ->> 'subject', '')) > 200 then return public.crm_no291('name_and_text_needed'); end if;
  if tid is null then insert into public.crm_templates291 (org_id, kind, name, subject, body, owner) values (org, k, btrim(p ->> 'name'), coalesce(p ->> 'subject', ''), p ->> 'body', c ->> 'email') returning id into tid;
  else update public.crm_templates291 set name = btrim(p ->> 'name'), subject = coalesce(p ->> 'subject', ''), body = p ->> 'body', updated_at = now() where id = tid and org_id = org and kind = k; if not found then return public.crm_no291('not_found'); end if; end if;
  return jsonb_build_object('ok', true, 'id', tid);
exception when unique_violation then return public.crm_no291('name_is_used');
end $$
$s0099$;
      if ax_done < 99 then ax_done := 99; end if;
    end if;
  end if;
  -- step 100 of 173
  if not ax_stop and (ax_done < 100) then
    if ax_done < 100 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0100$create or replace function public.crm_templates_list291(p_user uuid, p_kind text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.email_templates_with_merge_fields_name_company');
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  return jsonb_build_object('ok', true, 'templates', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'kind', kind, 'name', name, 'subject', subject, 'body', body, 'owner', owner, 'updated_at', updated_at) order by kind, name), '[]') from public.crm_templates291 where org_id = (c ->> 'org_id')::uuid and (p_kind is null or kind = p_kind)));
end $$
$s0100$;
      if ax_done < 100 then ax_done := 100; end if;
    end if;
  end if;
  -- step 101 of 173
  if not ax_stop and (ax_done < 101) then
    if ax_done < 101 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0101$create or replace function public.crm_quote_view291(q public.crm_quotes291) returns jsonb language sql stable set search_path = pg_catalog, public as $$
  select (to_jsonb(q) - 'org_id' - 'text256' - 'text512') || jsonb_build_object('state', case when q.state in ('sent', 'viewed') and q.valid_until < current_date then 'expired' else q.state end, 'text256', coalesce(q.text256, encode(sha256(convert_to(public.crm_quote_text291(q), 'UTF8')), 'hex')), 'text512', q.text512) $$
$s0101$;
      if ax_done < 101 then ax_done := 101; end if;
    end if;
  end if;
  -- step 102 of 173
  if not ax_stop and (ax_done < 102) then
    if ax_done < 102 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0102$create or replace function public.crm_quote_save291(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.quote_and_proposal_builder_branded_linked_to', true); org uuid; q public.crm_quotes291; qid uuid := public.crm_uuid291(p ->> 'id'); em text := public.crm_mail291(p ->> 'email'); d uuid := public.crm_uuid291(p ->> 'deal_id'); tax numeric; tot numeric;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  tax := case when coalesce(p ->> 'tax_percent', '0') ~ '^\d{1,3}(\.\d{1,3})?$' then coalesce(p ->> 'tax_percent', '0')::numeric end; tot := public.crm_total291(p -> 'lines', tax);
  if tax is null or tot is null then return public.crm_no291('lines_not_possible'); end if;
  if em is null or length(btrim(coalesce(p ->> 'title', ''))) not between 1 and 200 or coalesce(p ->> 'currency', '') !~ '^[A-Z]{3}$' or length(coalesce(p ->> 'intro', '')) > 40000 then return public.crm_no291('title_customer_and_currency_needed'); end if;
  if d is not null and not exists (select 1 from public.crm_deals where id = d and org_id = org) then return public.crm_no291('deal_not_found'); end if;
  if qid is null then
    insert into public.crm_quotes291 (org_id, no, deal_id, email, title, intro, lines, currency, tax_percent, total, valid_until, renews_on, owner) values (org, public.crm_next_no291(org, 'quote'), d, em, btrim(p ->> 'title'), coalesce(p ->> 'intro', ''), public.crm_lines291(p -> 'lines'), p ->> 'currency', tax, tot, public.crm_date291(p ->> 'valid_until'), public.crm_date291(p ->> 'renews_on'), c ->> 'email') returning * into q;
    return jsonb_build_object('ok', true, 'quote', public.crm_quote_view291(q));
  end if;
  select * into q from public.crm_quotes291 where id = qid and org_id = org for update; if not found then return public.crm_no291('not_found'); end if;
  if q.state = 'signed' then return public.crm_no291('already_signed'); end if;
  -- two people edit one quote: the second one is told and gets what the first one wrote, nothing is overwritten in silence
  if q.version is distinct from (case when p ->> 'version' ~ '^\d{1,9}$' then (p ->> 'version')::int end) then return public.crm_no291('someone_changed_it') || jsonb_build_object('quote', public.crm_quote_view291(q)); end if;
  update public.crm_quotes291 set deal_id = d, email = em, title = btrim(p ->> 'title'), intro = coalesce(p ->> 'intro', ''), lines = public.crm_lines291(p -> 'lines'), currency = p ->> 'currency', tax_percent = tax, total = tot, valid_until = public.crm_date291(p ->> 'valid_until'), renews_on = public.crm_date291(p ->> 'renews_on'),
    version = version + 1, state = 'draft', sent_at = null, viewed_at = null, updated_at = now() where id = qid returning * into q;
  return jsonb_build_object('ok', true, 'quote', public.crm_quote_view291(q));
end $$
$s0102$;
      if ax_done < 102 then ax_done := 102; end if;
    end if;
  end if;
  -- step 103 of 173
  if not ax_stop and (ax_done < 103) then
    if ax_done < 103 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0103$create or replace function public.crm_quotes_list291(p_user uuid, p_id uuid) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.quote_and_proposal_builder_branded_linked_to'); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p_id is not null and exists (select 1 from public.crm_quotes291 where id = p_id and org_id = org) then perform public.crm_look291(org, c ->> 'email', 'quote', p_id::text); end if;
  return jsonb_build_object('ok', true, 'quotes', (select coalesce(jsonb_agg(public.crm_quote_view291(q) order by q.no desc), '[]') from (select * from public.crm_quotes291 where org_id = org and (p_id is null or id = p_id) order by no desc limit 200) q));
end $$
$s0103$;
      if ax_done < 103 then ax_done := 103; end if;
    end if;
  end if;
  -- step 104 of 173
  if not ax_stop and (ax_done < 104) then
    if ax_done < 104 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0104$-- a link for the customer: only its hash is kept; the clear link lives in the mail that carries it and is wiped when that mail has left
create or replace function public.crm_link_make291(p_org uuid, p_email text, p_by text, p_days int) returns text language plpgsql security definer set search_path = pg_catalog, public as $$
declare t text := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
begin
  insert into public.crm_portal291 (org_id, email, token256, made_by, ends_at) values (p_org, p_email, encode(sha256(convert_to(t, 'UTF8')), 'hex'), p_by, now() + make_interval(days => least(greatest(p_days, 1), 365))); return t;
end $$
$s0104$;
      if ax_done < 104 then ax_done := 104; end if;
    end if;
  end if;
  -- step 105 of 173
  if not ax_stop and (ax_done < 105) then
    if ax_done < 105 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0105$create or replace function public.crm_out291(p_org uuid, p_kind text, p_sender text, p_to text, p_subject text, p_body text, p_once text, p_ref uuid default null, p_link text default null, p_stop text default null) returns uuid language sql security definer set search_path = pg_catalog, public as $$
  insert into public.crm_outbox291 (org_id, kind, sender, rcpt, subject, body, once_key, ref, link, stop_token) values (p_org, p_kind, lower(p_sender), p_to, left(regexp_replace(p_subject, '[\r\n\t]+', ' ', 'g'), 200), p_body, p_once, p_ref, p_link, p_stop) on conflict (org_id, once_key) do nothing returning id $$
$s0105$;
      if ax_done < 105 then ax_done := 105; end if;
    end if;
  end if;
  -- step 106 of 173
  if not ax_stop and (ax_done < 106) then
    if ax_done < 106 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0106$create or replace function public.crm_quote_send291(p_user uuid, p_id uuid, p_version int) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.quote_and_proposal_builder_branded_linked_to', true); org uuid; q public.crm_quotes291; t text;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  select * into q from public.crm_quotes291 where id = p_id and org_id = org for update; if not found then return public.crm_no291('not_found'); end if;
  if q.state <> 'draft' then return public.crm_no291('already_sent'); end if;
  if q.version is distinct from p_version then return public.crm_no291('someone_changed_it') || jsonb_build_object('quote', public.crm_quote_view291(q)); end if;
  if q.valid_until < current_date then return public.crm_no291('date_is_over'); end if;
  t := public.crm_link_make291(org, q.email, c ->> 'email', 90);
  update public.crm_quotes291 set state = 'sent', sent_at = now(), updated_at = now() where id = q.id returning * into q;
  perform public.crm_out291(org, 'quote', c ->> 'email', q.email, 'Quote ' || q.no || ': ' || q.title, 'Please find your quote ' || q.no || ', ' || q.title || ', total ' || q.currency || ' ' || q.total || '.' || E'\n\nYou can read, sign or decline it here:\n{{link}}', 'quote:' || q.id || ':' || q.version, q.id, t);
  perform public.crm_log291(org, 'quote.sent', c ->> 'email', q.id::text, jsonb_build_object('no', q.no, 'version', q.version, 'total', q.total, 'currency', q.currency)); return jsonb_build_object('ok', true, 'quote', public.crm_quote_view291(q));
end $$
$s0106$;
      if ax_done < 106 then ax_done := 106; end if;
    end if;
  end if;
  -- step 107 of 173
  if not ax_stop and (ax_done < 107) then
    if ax_done < 107 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0107$create or replace function public.crm_portal_of291(p_token text) returns public.crm_portal291 language sql stable security definer set search_path = pg_catalog, public as $$
  select * from public.crm_portal291 where p_token ~ '^[0-9a-f]{64}$' and token256 = encode(sha256(convert_to(p_token, 'UTF8')), 'hex') and stopped_at is null and ends_at > now() $$
$s0107$;
      if ax_done < 107 then ax_done := 107; end if;
    end if;
  end if;
  -- step 108 of 173
  if not ax_stop and (ax_done < 108) then
    if ax_done < 108 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0108$-- the customer signs the exact text he saw: his browser sends its hash, and a quote that was changed meanwhile is not signed
create or replace function public.crm_quote_sign291(p_token text, p_id uuid, p_yes boolean, p_name text, p_text256 text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare v public.crm_portal291 := public.crm_portal_of291(p_token); q public.crm_quotes291; t text; n text := btrim(regexp_replace(coalesce(p_name, ''), '[[:cntrl:]]', '', 'g'));
begin
  if v.id is null then return public.crm_no291('link_ended'); end if;
  if not public.crm_may291(v.org_id, 'crm.built_in_e_signature_clients_sign_quotes') then return public.crm_no291('link_ended'); end if;
  select * into q from public.crm_quotes291 where id = p_id and org_id = v.org_id and email = v.email for update; if not found then return public.crm_no291('not_found'); end if;
  if q.state = 'signed' then return public.crm_no291('already_signed'); end if;
  if q.state not in ('sent', 'viewed') then return public.crm_no291('not_open_for_signing'); end if;
  if q.valid_until < current_date then return public.crm_no291('date_is_over'); end if;
  t := public.crm_quote_text291(q);
  if p_yes is not true then
    update public.crm_quotes291 set state = 'declined', updated_at = now() where id = q.id;
    perform public.crm_log291(v.org_id, 'quote.declined', v.email, q.id::text, jsonb_build_object('no', q.no)); perform public.crm_tell291(v.org_id, q.owner, 'quote', 'Quote ' || q.no || ' was declined: ' || q.title, q.id::text, 'declined:' || q.id || ':' || q.version); return jsonb_build_object('ok', true, 'state', 'declined');
  end if;
  if length(n) not between 2 and 120 then return public.crm_no291('name_needed'); end if;
  if lower(coalesce(p_text256, '')) <> encode(sha256(convert_to(t, 'UTF8')), 'hex') then return public.crm_no291('the_quote_changed') || jsonb_build_object('text256', encode(sha256(convert_to(t, 'UTF8')), 'hex')); end if;
  update public.crm_quotes291 set state = 'signed', signed_at = now(), signed_name = n, text256 = encode(sha256(convert_to(t, 'UTF8')), 'hex'), text512 = encode(sha512(convert_to(t, 'UTF8')), 'hex'), updated_at = now() where id = q.id returning * into q;
  perform public.crm_log291(v.org_id, 'quote.signed', v.email, q.id::text, jsonb_build_object('no', q.no, 'version', q.version, 'name', n, 'text256', q.text256, 'text512', q.text512));
  perform public.crm_tell291(v.org_id, q.owner, 'quote', 'Quote ' || q.no || ' is signed by ' || n || ': ' || q.title, q.id::text, 'signed:' || q.id);
  return jsonb_build_object('ok', true, 'state', 'signed', 'signed_at', q.signed_at, 'text256', q.text256, 'text512', q.text512);
end $$
$s0108$;
      if ax_done < 108 then ax_done := 108; end if;
    end if;
  end if;
  -- step 109 of 173
  if not ax_stop and (ax_done < 109) then
    if ax_done < 109 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0109$create or replace function public.crm_renewals291(p_user uuid, p_days int) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.quote_and_proposal_builder_branded_linked_to');
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  return jsonb_build_object('ok', true, 'renewals', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'no', no, 'title', title, 'email', email, 'owner', owner, 'renews_on', renews_on, 'days', renews_on - current_date, 'total', total, 'currency', currency) order by renews_on), '[]') from public.crm_quotes291
    where org_id = (c ->> 'org_id')::uuid and state = 'signed' and renews_on between current_date - 30 and current_date + least(greatest(coalesce(p_days, 90), 1), 730)));
end $$
$s0109$;
      if ax_done < 109 then ax_done := 109; end if;
    end if;
  end if;
  -- step 110 of 173
  if not ax_stop and (ax_done < 110) then
    if ax_done < 110 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0110$-- 17) ROW 19: INVOICES AND PAYMENTS THAT ARE WRITTEN DOWN (the money goes straight into the company's own bank) -------------------------------------------------------------------------------------------------------
create or replace function public.crm_invoice_view291(i public.crm_invoices291) returns jsonb language sql stable set search_path = pg_catalog, public as $$
  select (to_jsonb(i) - 'org_id') || jsonb_build_object('left', i.total - i.paid, 'state', case when i.state = 'sent' and i.due_on < current_date then 'overdue' else i.state end) $$
$s0110$;
      if ax_done < 110 then ax_done := 110; end if;
    end if;
  end if;
  -- step 111 of 173
  if not ax_stop and (ax_done < 111) then
    if ax_done < 111 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0111$create or replace function public.crm_invoice_save291(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.invoicing_create_and_send_invoices_straight_from', true); org uuid; i public.crm_invoices291; iid uuid := public.crm_uuid291(p ->> 'id'); em text; q public.crm_quotes291; tax numeric; tot numeric; ln jsonb; cur text; ttl text; d uuid; due date := public.crm_date291(p ->> 'due_on'); rep text := coalesce(p ->> 'repeats', 'no');
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if public.crm_uuid291(p ->> 'quote_id') is not null then
    select * into q from public.crm_quotes291 where id = (p ->> 'quote_id')::uuid and org_id = org; if not found then return public.crm_no291('not_found'); end if;
    if q.state <> 'signed' then return public.crm_no291('quote_is_not_signed'); end if;
    em := q.email; ln := q.lines; cur := q.currency; tax := q.tax_percent; ttl := q.title; d := q.deal_id;
  else
    em := public.crm_mail291(p ->> 'email'); ln := p -> 'lines'; cur := p ->> 'currency'; ttl := btrim(coalesce(p ->> 'title', '')); d := public.crm_uuid291(p ->> 'deal_id'); tax := case when coalesce(p ->> 'tax_percent', '0') ~ '^\d{1,3}(\.\d{1,3})?$' then coalesce(p ->> 'tax_percent', '0')::numeric end;
    if d is not null and not exists (select 1 from public.crm_deals where id = d and org_id = org) then return public.crm_no291('deal_not_found'); end if;
  end if;
  tot := public.crm_total291(ln, tax);
  if tax is null or tot is null then return public.crm_no291('lines_not_possible'); end if;
  if em is null or length(ttl) not between 1 and 200 or coalesce(cur, '') !~ '^[A-Z]{3}$' then return public.crm_no291('title_customer_and_currency_needed'); end if;
  if due is null or due < current_date - 366 or due > current_date + 730 then return public.crm_no291('due_date_needed'); end if;
  if rep not in ('no', 'month', 'year') then return public.crm_no291('unknown_kind'); end if;
  if rep <> 'no' and not public.crm_may291(org, 'crm.recurring_invoices_for_retainers_and_subscriptions') then return public.crm_no291('not_in_this_package'); end if;
  if iid is null then
    insert into public.crm_invoices291 (org_id, no, quote_id, deal_id, email, title, lines, currency, tax_percent, total, pay_words, due_on, repeats, owner) values (org, public.crm_next_no291(org, 'invoice'), q.id, d, em, ttl, public.crm_lines291(ln), cur, tax, tot, left(coalesce(p ->> 'pay_words', ''), 2000), due, rep, c ->> 'email') returning * into i;
  else
    update public.crm_invoices291 set quote_id = q.id, deal_id = d, email = em, title = ttl, lines = public.crm_lines291(ln), currency = cur, tax_percent = tax, total = tot, pay_words = left(coalesce(p ->> 'pay_words', ''), 2000), due_on = due, repeats = rep where id = iid and org_id = org and state = 'draft' returning * into i;
    if not found then return public.crm_no291(case when exists (select 1 from public.crm_invoices291 where id = iid and org_id = org) then 'already_sent' else 'not_found' end); end if;
  end if;
  return jsonb_build_object('ok', true, 'invoice', public.crm_invoice_view291(i));
end $$
$s0111$;
      if ax_done < 111 then ax_done := 111; end if;
    end if;
  end if;
  -- step 112 of 173
  if not ax_stop and (ax_done < 112) then
    if ax_done < 112 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0112$create or replace function public.crm_invoice_mail291(i public.crm_invoices291, p_by text) returns void language sql security definer set search_path = pg_catalog, public as $$
  select public.crm_out291(i.org_id, 'invoice', p_by, i.email, 'Invoice ' || i.no || ': ' || i.title, 'Invoice ' || i.no || ', ' || i.title || E'.\nAmount: ' || i.currency || ' ' || i.total || E'\nPlease pay by ' || i.due_on || '.' || case when btrim(i.pay_words) <> '' then E'\n\n' || i.pay_words else '' end || E'\n\nYou can see it here:\n{{link}}', 'invoice:' || i.id, i.id, public.crm_link_make291(i.org_id, i.email, p_by, 180)) $$
$s0112$;
      if ax_done < 112 then ax_done := 112; end if;
    end if;
  end if;
  -- step 113 of 173
  if not ax_stop and (ax_done < 113) then
    if ax_done < 113 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0113$create or replace function public.crm_invoice_send291(p_user uuid, p_id uuid) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.invoicing_create_and_send_invoices_straight_from', true); org uuid; i public.crm_invoices291;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  select * into i from public.crm_invoices291 where id = p_id and org_id = org for update; if not found then return public.crm_no291('not_found'); end if;
  if i.state <> 'draft' then return public.crm_no291('already_sent'); end if;
  update public.crm_invoices291 set state = 'sent', sent_at = now(), next_on = case repeats when 'month' then (current_date + interval '1 month')::date when 'year' then (current_date + interval '1 year')::date end where id = i.id returning * into i;
  perform public.crm_invoice_mail291(i, c ->> 'email'); perform public.crm_log291(org, 'invoice.sent', c ->> 'email', i.id::text, jsonb_build_object('no', i.no, 'total', i.total, 'currency', i.currency)); return jsonb_build_object('ok', true, 'invoice', public.crm_invoice_view291(i));
end $$
$s0113$;
      if ax_done < 113 then ax_done := 113; end if;
    end if;
  end if;
  -- step 114 of 173
  if not ax_stop and (ax_done < 114) then
    if ax_done < 114 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0114$create or replace function public.crm_invoice_paid291(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.payment_status_tracking_paid_pending_overdue', true); org uuid; i public.crm_invoices291; a numeric; dn date := coalesce(public.crm_date291(p ->> 'paid_on'), current_date);
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if coalesce(p ->> 'client_id', '') !~ '^[A-Za-z0-9_-]{8,64}$' then return public.crm_no291('client_id_needed'); end if;
  select * into i from public.crm_invoices291 where id = public.crm_uuid291(p ->> 'id') and org_id = org for update; if not found then return public.crm_no291('not_found'); end if;
  if exists (select 1 from public.crm_payments291 where org_id = org and client_id = p ->> 'client_id') then return jsonb_build_object('ok', true, 'already', true, 'invoice', public.crm_invoice_view291(i)); end if;
  if i.state <> 'sent' then return public.crm_no291('not_waiting_for_money'); end if;
  a := case when coalesce(p ->> 'amount', '') = '' then i.total - i.paid when p ->> 'amount' ~ '^\d{1,12}(\.\d{1,2})?$' then (p ->> 'amount')::numeric end;
  if a is null or a <= 0 or a > i.total - i.paid or dn > current_date then return public.crm_no291('amount_not_possible') || jsonb_build_object('left', i.total - i.paid); end if;
  insert into public.crm_payments291 (org_id, invoice_id, client_id, amount, paid_on, reference, written_by) values (org, i.id, p ->> 'client_id', a, dn, left(p ->> 'reference', 200), c ->> 'email');
  update public.crm_invoices291 set paid = paid + a, state = case when paid + a = total then 'paid' else state end, paid_at = case when paid + a = total then now() end where id = i.id returning * into i;
  perform public.crm_log291(org, 'invoice.paid', c ->> 'email', i.id::text, jsonb_build_object('no', i.no, 'amount', a, 'left', i.total - i.paid, 'currency', i.currency)); return jsonb_build_object('ok', true, 'invoice', public.crm_invoice_view291(i));
end $$
$s0114$;
      if ax_done < 114 then ax_done := 114; end if;
    end if;
  end if;
  -- step 115 of 173
  if not ax_stop and (ax_done < 115) then
    if ax_done < 115 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0115$create or replace function public.crm_invoice_void291(p_user uuid, p_id uuid, p_stop_repeat boolean) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.invoicing_create_and_send_invoices_straight_from', true); org uuid; i public.crm_invoices291;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  select * into i from public.crm_invoices291 where id = p_id and org_id = org for update; if not found then return public.crm_no291('not_found'); end if;
  if p_stop_repeat then update public.crm_invoices291 set next_on = null where id = i.id returning * into i; return jsonb_build_object('ok', true, 'invoice', public.crm_invoice_view291(i)); end if;
  if i.state <> 'sent' or i.paid > 0 then return public.crm_no291('cannot_be_void'); end if;
  update public.crm_invoices291 set state = 'void', next_on = null where id = i.id returning * into i; perform public.crm_log291(org, 'invoice.void', c ->> 'email', i.id::text, jsonb_build_object('no', i.no)); return jsonb_build_object('ok', true, 'invoice', public.crm_invoice_view291(i));
end $$
$s0115$;
      if ax_done < 115 then ax_done := 115; end if;
    end if;
  end if;
  -- step 116 of 173
  if not ax_stop and (ax_done < 116) then
    if ax_done < 116 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0116$create or replace function public.crm_invoices_list291(p_user uuid, p_id uuid) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.invoicing_create_and_send_invoices_straight_from'); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p_id is not null and exists (select 1 from public.crm_invoices291 where id = p_id and org_id = org) then perform public.crm_look291(org, c ->> 'email', 'invoice', p_id::text); end if;
  return jsonb_build_object('ok', true, 'invoices', (select coalesce(jsonb_agg(public.crm_invoice_view291(i) order by i.no desc), '[]') from (select * from public.crm_invoices291 where org_id = org and (p_id is null or id = p_id) order by no desc limit 200) i),
    'payments', case when p_id is null then null else (select coalesce(jsonb_agg(jsonb_build_object('amount', amount, 'paid_on', paid_on, 'reference', reference, 'written_by', written_by) order by at), '[]') from public.crm_payments291 where org_id = org and invoice_id = p_id) end);
end $$
$s0116$;
      if ax_done < 116 then ax_done := 116; end if;
    end if;
  end if;
  -- step 117 of 173
  if not ax_stop and (ax_done < 117) then
    if ax_done < 117 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0117$-- 18) ROW 20: SUPPORT CASES AND THE CUSTOMER'S OWN PAGE ----------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_ticket_open291(p_org uuid, p_email text, p_subject text, p_body text, p_side text, p_author text) returns uuid language plpgsql security definer set search_path = pg_catalog, public as $$
declare tid uuid; n bigint; h int;
begin
  select hours into h from public.crm_sla_rules291 where org_id = p_org and kind = 'ticket'; n := public.crm_next_no291(p_org, 'ticket');
  insert into public.crm_tickets291 (org_id, no, email, subject, due_at) values (p_org, n, p_email, left(btrim(p_subject), 200), case when h is not null then now() + make_interval(hours => h) end) returning id into tid;
  insert into public.crm_ticket_lines291 (org_id, ticket_id, side, author, body) values (p_org, tid, p_side, p_author, btrim(p_body));
  perform public.crm_tell291(p_org, m, 'ticket', 'New case ' || n || ' from ' || p_email || ': ' || left(btrim(p_subject), 200), tid::text, 'ticket:' || tid) from public.crm_managers291(p_org) m; return tid;
end $$
$s0117$;
      if ax_done < 117 then ax_done := 117; end if;
    end if;
  end if;
  -- step 118 of 173
  if not ax_stop and (ax_done < 118) then
    if ax_done < 118 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0118$create or replace function public.crm_ticket_save291(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.support_ticketing_built_into_the_same_contact', true); org uuid; tk public.crm_tickets291; em text; tid uuid := public.crm_uuid291(p ->> 'id'); b text := btrim(coalesce(p ->> 'body', '')); ins boolean := coalesce((p ->> 'inside')::boolean, false); w text := lower(btrim(coalesce(p ->> 'owner', '')));
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if length(b) > 8000 then return public.crm_no291('note_is_empty_or_too_long'); end if;
  if w <> '' and not public.crm_member291(org, w) then return public.crm_no291('person_not_in_company'); end if;
  if tid is null then
    em := public.crm_mail291(p ->> 'email'); if em is null or length(btrim(coalesce(p ->> 'subject', ''))) not between 1 and 200 or b = '' then return public.crm_no291('customer_subject_and_text_needed'); end if;
    tid := public.crm_ticket_open291(org, em, p ->> 'subject', b, case when ins then 'inside' else 'team' end, c ->> 'email'); if w <> '' then update public.crm_tickets291 set owner = w where id = tid; end if; return jsonb_build_object('ok', true, 'id', tid);
  end if;
  select * into tk from public.crm_tickets291 where id = tid and org_id = org for update; if not found then return public.crm_no291('not_found'); end if;
  if p ? 'state' and coalesce(p ->> 'state', '') not in ('open', 'waiting', 'closed') then return public.crm_no291('unknown_kind'); end if;
  if b <> '' then
    insert into public.crm_ticket_lines291 (org_id, ticket_id, side, author, body) values (org, tid, case when ins then 'inside' else 'team' end, c ->> 'email', b);
    -- an inside note is never mailed and never stops the clock; an answer does both
    if not ins then
      update public.crm_tickets291 set first_answer_at = coalesce(first_answer_at, now()), state = 'waiting' where id = tid;
      perform public.crm_out291(org, 'ticket', c ->> 'email', tk.email, 'Your request ' || tk.no || ': ' || tk.subject, b || E'\n\nYou can answer here:\n{{link}}', 'ticket:' || tid || ':' || (select count(*) from public.crm_ticket_lines291 where ticket_id = tid), tid, public.crm_link_make291(org, tk.email, c ->> 'email', 90));
    end if;
  end if;
  update public.crm_tickets291 set owner = case when w <> '' then w else owner end, state = coalesce(p ->> 'state', state), closed_at = case when coalesce(p ->> 'state', state) = 'closed' then coalesce(closed_at, now()) end where id = tid;
  if w <> '' and w <> c ->> 'email' then perform public.crm_tell291(org, w, 'given', 'Case ' || tk.no || ' is yours: ' || tk.subject, tid::text, 'case:' || tid || ':' || w); end if; return jsonb_build_object('ok', true, 'id', tid);
end $$
$s0118$;
      if ax_done < 118 then ax_done := 118; end if;
    end if;
  end if;
  -- step 119 of 173
  if not ax_stop and (ax_done < 119) then
    if ax_done < 119 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0119$create or replace function public.crm_tickets_list291(p_user uuid, p_id uuid) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.support_ticketing_built_into_the_same_contact'); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p_id is not null and exists (select 1 from public.crm_tickets291 where id = p_id and org_id = org) then perform public.crm_look291(org, c ->> 'email', 'ticket', p_id::text); end if;
  return jsonb_build_object('ok', true, 'tickets', (select coalesce(jsonb_agg((to_jsonb(t) - 'org_id') || jsonb_build_object('late', t.first_answer_at is null and t.due_at < now()) order by t.opened_at desc), '[]') from (select * from public.crm_tickets291 where org_id = org and (p_id is null or id = p_id) order by opened_at desc limit 200) t),
    'lines', case when p_id is null then null else (select coalesce(jsonb_agg(jsonb_build_object('side', side, 'author', author, 'body', body, 'at', at) order by at), '[]') from public.crm_ticket_lines291 where org_id = org and ticket_id = p_id) end);
end $$
$s0119$;
      if ax_done < 119 then ax_done := 119; end if;
    end if;
  end if;
  -- step 120 of 173
  if not ax_stop and (ax_done < 120) then
    if ax_done < 120 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0120$create or replace function public.crm_portal_link291(p_user uuid, p_email text, p_stop boolean, p_document jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.client_portal_clients_sign_in_to_see', true); org uuid; em text := public.crm_mail291(p_email); n int;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; if em is null then return public.crm_no291('contact_or_deal_needed'); end if;
  if p_stop then update public.crm_portal291 set stopped_at = now() where org_id = org and email = em and stopped_at is null; get diagnostics n = row_count; perform public.crm_log291(org, 'portal.stopped', c ->> 'email', em, jsonb_build_object('links', n)); return jsonb_build_object('ok', true, 'stopped', n); end if;
  if p_document is not null then
    if length(btrim(coalesce(p_document ->> 'title', ''))) not between 1 and 200 or length(coalesce(p_document ->> 'body', '')) not between 1 and 40000 then return public.crm_no291('name_and_text_needed'); end if;
    insert into public.crm_documents291 (org_id, email, title, body, owner) values (org, em, btrim(p_document ->> 'title'), p_document ->> 'body', c ->> 'email'); end if;
  if (select count(*) from public.crm_portal291 where org_id = org and email = em and made_at > now() - interval '1 hour') >= 5 then return public.crm_no291('too_many_links'); end if;
  perform public.crm_out291(org, 'portal', c ->> 'email', em, 'Your page with us', E'Here you find your quotes, invoices, requests and documents:\n{{link}}', 'portal:' || em || ':' || gen_random_uuid(), null, public.crm_link_make291(org, em, c ->> 'email', 90));
  perform public.crm_log291(org, 'portal.link', c ->> 'email', em); return jsonb_build_object('ok', true);
end $$
$s0120$;
      if ax_done < 120 then ax_done := 120; end if;
    end if;
  end if;
  -- step 121 of 173
  if not ax_stop and (ax_done < 121) then
    if ax_done < 121 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0121$create or replace function public.crm_portal_open291(p_token text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare v public.crm_portal291 := public.crm_portal_of291(p_token); q record;
begin
  if v.id is null or not public.crm_may291(v.org_id, 'crm.quote_and_proposal_builder_branded_linked_to') then return public.crm_no291('link_ended'); end if;
  update public.crm_portal291 set opened_at = coalesce(opened_at, now()) where id = v.id;
  for q in update public.crm_quotes291 set state = 'viewed', viewed_at = now() where org_id = v.org_id and email = v.email and state = 'sent' and (valid_until is null or valid_until >= current_date) returning id, no, version, owner, title loop
    perform public.crm_tell291(v.org_id, q.owner, 'quote', 'The customer opened quote ' || q.no || ': ' || q.title, q.id::text, 'viewed:' || q.id || ':' || q.version); end loop;
  return jsonb_build_object('ok', true, 'company', (select name from public.organisations where id = v.org_id), 'email', v.email, 'ends_at', v.ends_at,
    'quotes', (select coalesce(jsonb_agg(public.crm_quote_view291(x) - 'owner' - 'deal_id' - 'renews_on' order by x.no desc), '[]') from public.crm_quotes291 x where x.org_id = v.org_id and x.email = v.email and x.state <> 'draft'),
    'invoices', (select coalesce(jsonb_agg(public.crm_invoice_view291(x) - 'owner' - 'deal_id' - 'came_from' - 'next_on' - 'repeats' order by x.no desc), '[]') from public.crm_invoices291 x where x.org_id = v.org_id and x.email = v.email and x.state <> 'draft'),
    'documents', (select coalesce(jsonb_agg(jsonb_build_object('title', title, 'body', body, 'at', at) order by at desc), '[]') from public.crm_documents291 where org_id = v.org_id and email = v.email),
    'requests', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'no', t.no, 'subject', t.subject, 'state', t.state, 'opened_at', t.opened_at, 'lines', (select jsonb_agg(jsonb_build_object('side', l.side, 'body', l.body, 'at', l.at) order by l.at) from public.crm_ticket_lines291 l where l.ticket_id = t.id and l.side <> 'inside')) order by t.opened_at desc), '[]') from public.crm_tickets291 t where t.org_id = v.org_id and t.email = v.email));
end $$
$s0121$;
      if ax_done < 121 then ax_done := 121; end if;
    end if;
  end if;
  -- step 122 of 173
  if not ax_stop and (ax_done < 122) then
    if ax_done < 122 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0122$create or replace function public.crm_portal_ticket291(p_token text, p_id uuid, p_subject text, p_body text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare v public.crm_portal291 := public.crm_portal_of291(p_token); tk public.crm_tickets291; tid uuid;
begin
  if v.id is null or not public.crm_may291(v.org_id, 'crm.support_ticketing_built_into_the_same_contact') then return public.crm_no291('link_ended'); end if;
  if length(btrim(coalesce(p_body, ''))) not between 1 and 8000 then return public.crm_no291('note_is_empty_or_too_long'); end if;
  if (select count(*) from public.crm_ticket_lines291 where org_id = v.org_id and author = v.email and at > now() - interval '1 hour') >= 20 then return public.crm_no291('please_wait'); end if;
  if p_id is null then if length(btrim(coalesce(p_subject, ''))) not between 1 and 200 then return public.crm_no291('customer_subject_and_text_needed'); end if; tid := public.crm_ticket_open291(v.org_id, v.email, p_subject, p_body, 'customer', v.email); return jsonb_build_object('ok', true, 'id', tid); end if;
  select * into tk from public.crm_tickets291 where id = p_id and org_id = v.org_id and email = v.email for update; if not found then return public.crm_no291('not_found'); end if;
  insert into public.crm_ticket_lines291 (org_id, ticket_id, side, author, body) values (v.org_id, tk.id, 'customer', v.email, btrim(p_body)); update public.crm_tickets291 set state = 'open', closed_at = null where id = tk.id;
  if tk.owner is not null then perform public.crm_tell291(v.org_id, tk.owner, 'ticket', 'The customer answered case ' || tk.no || ': ' || tk.subject, tk.id::text, 'answer:' || tk.id || ':' || extract(epoch from now())::bigint); end if; return jsonb_build_object('ok', true, 'id', tk.id);
end $$
$s0122$;
      if ax_done < 122 then ax_done := 122; end if;
    end if;
  end if;
  -- step 123 of 173
  if not ax_stop and (ax_done < 123) then
    if ax_done < 123 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0123$-- 19) ROW 7: PERMISSION FIRST, THEN A PAGE VISIT COUNTS (without a yes for visits nothing is stored about a visitor) ------------------------------------------------------------------------------------------------------------
create or replace function public.crm_consent_set291(p_user uuid, p_email text, p_kind text, p_given boolean, p_how text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.email_sequences_automated_drip_campaigns_on_a', true); org uuid; em text := public.crm_mail291(p_email); k public.crm_consents291;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if em is null or coalesce(p_kind, '') not in ('marketing', 'visits') or p_given is null or length(btrim(coalesce(p_how, ''))) not between 3 and 300 then return public.crm_no291('say_how_the_yes_was_given'); end if;
  select * into k from public.crm_consents291 where org_id = org and email = em and kind = p_kind;
  if k.how like 'the person stopped it%' and not k.given and p_given then return public.crm_no291('the_person_said_no'); end if;
  insert into public.crm_consents291 (org_id, email, kind, given, how) values (org, em, p_kind, p_given, btrim(p_how) || ' (written by ' || (c ->> 'email') || ')') on conflict (org_id, email, kind) do update set given = excluded.given, how = excluded.how, at = now();
  if not p_given and p_kind = 'visits' then delete from public.crm_visits291 where org_id = org and email = em; end if;
  perform public.crm_log291(org, 'consent.set', c ->> 'email', em, jsonb_build_object('kind', p_kind, 'given', p_given)); return '{"ok":true}';
end $$
$s0123$;
      if ax_done < 123 then ax_done := 123; end if;
    end if;
  end if;
  -- step 124 of 173
  if not ax_stop and (ax_done < 124) then
    if ax_done < 124 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0124$create or replace function public.crm_stop_token291(p_org uuid, p_email text) returns text language sql security definer set search_path = pg_catalog, public as $$
  insert into public.crm_consents291 as k (org_id, email, kind, given, how) values (p_org, p_email, 'marketing', true, 'no stop was asked yet') on conflict (org_id, email, kind) do update set email = k.email returning token $$
$s0124$;
      if ax_done < 124 then ax_done := 124; end if;
    end if;
  end if;
  -- step 125 of 173
  if not ax_stop and (ax_done < 125) then
    if ax_done < 125 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0125$create or replace function public.crm_mail_allowed291(p_org uuid, p_email text) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$
  select not exists (select 1 from public.crm_consents291 where org_id = p_org and email = p_email and kind = 'marketing' and not given) $$
$s0125$;
      if ax_done < 125 then ax_done := 125; end if;
    end if;
  end if;
  -- step 126 of 173
  if not ax_stop and (ax_done < 126) then
    if ax_done < 126 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0126$-- the person himself says stop (one click, RFC 8058): every sequence ends and every waiting mail of this kind is dropped
create or replace function public.crm_stop291(p_token text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare k public.crm_consents291;
begin
  update public.crm_consents291 set given = false, how = 'the person stopped it with the link in a mail', at = now() where token = p_token and p_token ~ '^[0-9a-f]{64}$' returning * into k;
  if k.org_id is null then return public.crm_no291('link_ended'); end if;
  if k.kind = 'visits' then delete from public.crm_visits291 where org_id = k.org_id and email = k.email;
  else
    update public.crm_sequence_people291 set state = 'stopped', why = 'the person asked to stop', next_at = null where org_id = k.org_id and email = k.email and state = 'running';
    update public.crm_outbox291 set state = 'dropped', last_error = 'the person asked to stop' where org_id = k.org_id and rcpt = k.email and kind in ('sequence', 'campaign') and state = 'queued';
  end if;
  perform public.crm_log291(k.org_id, 'consent.stopped', 'the person', k.email, jsonb_build_object('kind', k.kind)); return '{"ok":true}';
end $$
$s0126$;
      if ax_done < 126 then ax_done := 126; end if;
    end if;
  end if;
  -- step 127 of 173
  if not ax_stop and (ax_done < 127) then
    if ax_done < 127 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0127$create or replace function public.crm_visit291(p_token text, p_page text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare k public.crm_consents291; pg text := split_part(split_part(coalesce(p_page, ''), '?', 1), '#', 1); s record; n int := 0;
begin
  select * into k from public.crm_consents291 where token = p_token and p_token ~ '^[0-9a-f]{64}$' and kind = 'visits' and given;
  if k.org_id is null or pg !~ '^/[A-Za-z0-9/_.~%-]{0,120}$' or not public.crm_may291(k.org_id, 'crm.email_sequences_automated_drip_campaigns_on_a') then return public.crm_no291('nothing_was_stored'); end if;
  if (select count(*) from public.crm_visits291 where org_id = k.org_id and email = k.email and at > now() - interval '1 hour') >= 60 then return public.crm_no291('please_wait'); end if;
  insert into public.crm_visits291 (org_id, email, page) values (k.org_id, k.email, pg);
  for s in select * from public.crm_sequences291 where org_id = k.org_id and is_on and start_page = pg loop if public.crm_enroll291(k.org_id, s.id, k.email, s.owner, null) = 'added' then n := n + 1; end if; end loop;
  return jsonb_build_object('ok', true, 'started', n);
end $$
$s0127$;
      if ax_done < 127 then ax_done := 127; end if;
    end if;
  end if;
  -- step 128 of 173
  if not ax_stop and (ax_done < 128) then
    if ax_done < 128 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0128$-- 20) ROW 6: SEQUENCES (day 1, day 3 and so on; a reply, a stop or a finished deal ends them) -----------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_steps_ok291(p jsonb) returns boolean language sql immutable set search_path = pg_catalog as $$
  select jsonb_typeof(p) = 'array' and jsonb_array_length(p) between 1 and 20 and (select bool_and(coalesce(x ->> 'day', '') ~ '^\d{1,3}$' and length(btrim(coalesce(x ->> 'subject', ''))) between 1 and 200 and length(btrim(coalesce(x ->> 'body', ''))) between 1 and 20000) from jsonb_array_elements(p) x)
    and (select bool_and(d > lag_d) from (select (x ->> 'day')::int d, coalesce(lag((x ->> 'day')::int) over (order by o), -1) lag_d from jsonb_array_elements(p) with ordinality e(x, o) where x ->> 'day' ~ '^\d{1,3}$') q) $$
$s0128$;
      if ax_done < 128 then ax_done := 128; end if;
    end if;
  end if;
  -- step 129 of 173
  if not ax_stop and (ax_done < 129) then
    if ax_done < 129 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0129$create or replace function public.crm_enroll291(p_org uuid, p_seq uuid, p_email text, p_sender text, p_deal uuid) returns text language plpgsql security definer set search_path = pg_catalog, public as $$
declare s public.crm_sequences291;
begin
  select * into s from public.crm_sequences291 where id = p_seq and org_id = p_org and is_on; if not found then return 'not_found'; end if;
  if not public.crm_mail_allowed291(p_org, p_email) then return 'the_person_said_no'; end if;
  if public.crm_member291(p_org, p_email) then return 'not_a_customer_address'; end if;
  insert into public.crm_sequence_people291 (org_id, sequence_id, email, deal_id, sender, next_at) values (p_org, p_seq, p_email, p_deal, lower(p_sender), now() + make_interval(days => (s.steps -> 0 ->> 'day')::int)) on conflict (sequence_id, email) do nothing;
  return case when found then 'added' else 'already_there' end;
end $$
$s0129$;
      if ax_done < 129 then ax_done := 129; end if;
    end if;
  end if;
  -- step 130 of 173
  if not ax_stop and (ax_done < 130) then
    if ax_done < 130 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0130$create or replace function public.crm_sequence_save291(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.email_sequences_automated_drip_campaigns_on_a', true); org uuid; sid uuid := public.crm_uuid291(p ->> 'id'); pg text := nullif(btrim(coalesce(p ->> 'start_page', '')), '');
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if (p ->> 'delete')::boolean is true then delete from public.crm_sequences291 where id = sid and org_id = org; return case when found then '{"ok":true}'::jsonb else public.crm_no291('not_found') end; end if;
  if length(btrim(coalesce(p ->> 'name', ''))) not between 1 and 80 then return public.crm_no291('name_needed'); end if;
  if not coalesce(public.crm_steps_ok291(p -> 'steps'), false) then return public.crm_no291('steps_not_understood'); end if;
  if pg !~ '^/[A-Za-z0-9/_.~%-]{0,120}$' then return public.crm_no291('page_not_understood'); end if;
  if sid is null then insert into public.crm_sequences291 (org_id, name, steps, start_page, is_on, owner) values (org, btrim(p ->> 'name'), p -> 'steps', pg, coalesce((p ->> 'is_on')::boolean, true), c ->> 'email') returning id into sid;
  else update public.crm_sequences291 set name = btrim(p ->> 'name'), steps = p -> 'steps', start_page = pg, is_on = coalesce((p ->> 'is_on')::boolean, is_on) where id = sid and org_id = org; if not found then return public.crm_no291('not_found'); end if; end if;
  return jsonb_build_object('ok', true, 'id', sid);
exception when unique_violation then return public.crm_no291('name_is_used');
end $$
$s0130$;
      if ax_done < 130 then ax_done := 130; end if;
    end if;
  end if;
  -- step 131 of 173
  if not ax_stop and (ax_done < 131) then
    if ax_done < 131 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0131$create or replace function public.crm_sequences_list291(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.email_sequences_automated_drip_campaigns_on_a'); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  return jsonb_build_object('ok', true, 'sequences', (select coalesce(jsonb_agg((to_jsonb(s) - 'org_id') || (select jsonb_build_object('running', count(*) filter (where state = 'running'), 'done', count(*) filter (where state = 'done'), 'stopped', count(*) filter (where state = 'stopped')) from public.crm_sequence_people291 where sequence_id = s.id) order by s.name), '[]') from public.crm_sequences291 s where s.org_id = org));
end $$
$s0131$;
      if ax_done < 131 then ax_done := 131; end if;
    end if;
  end if;
  -- step 132 of 173
  if not ax_stop and (ax_done < 132) then
    if ax_done < 132 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0132$create or replace function public.crm_sequence_enroll291(p_user uuid, p_seq uuid, p_emails text[], p_deal uuid, p_stop boolean default false) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.email_sequences_automated_drip_campaigns_on_a', true); org uuid; e text; r jsonb := '{}'; w text;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if coalesce(cardinality(p_emails), 0) not between 1 and 200 then return public.crm_no291('between_1_and_200_people'); end if;
  if p_deal is not null and not exists (select 1 from public.crm_deals where id = p_deal and org_id = org) then return public.crm_no291('deal_not_found'); end if;
  foreach e in array p_emails loop
    if public.crm_mail291(e) is null then w := 'not_an_address';
    elsif p_stop then update public.crm_sequence_people291 set state = 'stopped', why = 'stopped by ' || (c ->> 'email'), next_at = null where org_id = org and sequence_id = p_seq and email = public.crm_mail291(e) and state = 'running'; w := case when found then 'stopped' else 'not_found' end;
    else w := public.crm_enroll291(org, p_seq, public.crm_mail291(e), c ->> 'email', p_deal); end if;
    r := r || jsonb_build_object(left(e, 254), w);
  end loop;
  return jsonb_build_object('ok', true, 'people', r);
end $$
$s0132$;
      if ax_done < 132 then ax_done := 132; end if;
    end if;
  end if;
  -- step 133 of 173
  if not ax_stop and (ax_done < 133) then
    if ax_done < 133 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0133$create or replace function public.crm_fill291(p_org uuid, p_text text, p_email text, p_sender text) returns text language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare n text; co text;
begin
  select name, company into n, co from public.crm_people291(p_org) where email = p_email limit 1;
  return replace(replace(replace(replace(p_text, '{{name}}', coalesce(nullif(btrim(n), ''), 'there')), '{{company}}', coalesce(nullif(btrim(co), ''), 'your company')), '{{sender}}', coalesce((select display_name from public.org_members where org_id = p_org and lower(email) = p_sender limit 1), p_sender)), '{{link}}', '');
end $$
$s0133$;
      if ax_done < 133 then ax_done := 133; end if;
    end if;
  end if;
  -- step 134 of 173
  if not ax_stop and (ax_done < 134) then
    if ax_done < 134 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0134$create or replace function public.crm_sequence_due291(p_limit int) returns int language plpgsql security definer set search_path = pg_catalog, public as $$
declare e public.crm_sequence_people291; s public.crm_sequences291; x jsonb; w text; n int := 0;
begin
  for e in select * from public.crm_sequence_people291 where state = 'running' and next_at <= now() order by next_at limit p_limit for update skip locked loop
    select * into s from public.crm_sequences291 where id = e.sequence_id; w := null;
    if not s.is_on then update public.crm_sequence_people291 set next_at = now() + interval '1 day' where id = e.id; continue; end if;
    if not public.crm_may291(e.org_id, 'crm.email_sequences_automated_drip_campaigns_on_a') then w := 'the package has no sequences';
    elsif not public.crm_mail_allowed291(e.org_id, e.email) then w := 'the person asked to stop';
    elsif not public.crm_member291(e.org_id, e.sender) then w := 'the sender left the company';
    elsif exists (select 1 from public.mail_messages m where m.org_id = e.org_id and m.direction = 'in' and lower(m.from_address) = e.email and coalesce(m.sent_at, m.created_at) > e.started_at) then w := 'the person answered';
    elsif e.deal_id is not null and not exists (select 1 from public.crm_open_deals291(e.org_id) d where d.id = e.deal_id) then w := 'the deal is finished'; end if;
    if w is not null then update public.crm_sequence_people291 set state = 'stopped', why = w, next_at = null where id = e.id; continue; end if;
    x := s.steps -> e.step;
    if x is null then update public.crm_sequence_people291 set state = 'done', next_at = null where id = e.id; continue; end if;
    perform public.crm_out291(e.org_id, 'sequence', e.sender, e.email, public.crm_fill291(e.org_id, x ->> 'subject', e.email, e.sender), public.crm_fill291(e.org_id, x ->> 'body', e.email, e.sender), 'seq:' || e.id || ':' || e.step, e.id, null, public.crm_stop_token291(e.org_id, e.email));
    update public.crm_sequence_people291 set step = step + 1, state = case when s.steps -> (e.step + 1) is null then 'done' else 'running' end, next_at = case when s.steps -> (e.step + 1) is not null then greatest(now(), e.started_at + make_interval(days => (s.steps -> (e.step + 1) ->> 'day')::int)) end where id = e.id; n := n + 1;
  end loop;
  return n;
end $$
$s0134$;
      if ax_done < 134 then ax_done := 134; end if;
    end if;
  end if;
  -- step 135 of 173
  if not ax_stop and (ax_done < 135) then
    if ax_done < 135 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0135$-- 21) ROW 21: CAMPAIGNS (one mail to a segment; a person who said stop never gets it) -------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_campaign_save291(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.bulk_email_send_to_segments', true); org uuid; cid uuid := public.crm_uuid291(p ->> 'id'); sg uuid := public.crm_uuid291(p ->> 'segment_id');
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if (p ->> 'delete')::boolean is true then delete from public.crm_campaigns291 where id = cid and org_id = org and state = 'draft'; return case when found then '{"ok":true}'::jsonb else public.crm_no291('not_found') end; end if;
  if not exists (select 1 from public.crm_segments291 where id = sg and org_id = org) then return public.crm_no291('segment_needed'); end if;
  if length(btrim(coalesce(p ->> 'name', ''))) not between 1 and 80 or length(btrim(coalesce(p ->> 'subject', ''))) not between 1 and 200 or length(btrim(coalesce(p ->> 'body', ''))) not between 1 and 40000 then return public.crm_no291('name_and_text_needed'); end if;
  if cid is null then insert into public.crm_campaigns291 (org_id, name, segment_id, subject, body, owner) values (org, btrim(p ->> 'name'), sg, btrim(p ->> 'subject'), p ->> 'body', c ->> 'email') returning id into cid;
  else update public.crm_campaigns291 set name = btrim(p ->> 'name'), segment_id = sg, subject = btrim(p ->> 'subject'), body = p ->> 'body' where id = cid and org_id = org and state = 'draft'; if not found then return public.crm_no291('already_sent'); end if; end if;
  return jsonb_build_object('ok', true, 'id', cid);
exception when unique_violation then return public.crm_no291('name_is_used');
end $$
$s0135$;
      if ax_done < 135 then ax_done := 135; end if;
    end if;
  end if;
  -- step 136 of 173
  if not ax_stop and (ax_done < 136) then
    if ax_done < 136 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0136$create or replace function public.crm_campaign_start291(p_user uuid, p_id uuid, p_people int, p_stop boolean default false) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.bulk_email_send_to_segments', true); org uuid; k public.crm_campaigns291; em text[]; e text; n int := 0;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  select * into k from public.crm_campaigns291 where id = p_id and org_id = org for update; if not found then return public.crm_no291('not_found'); end if;
  if p_stop then update public.crm_outbox291 set state = 'dropped', last_error = 'the campaign was stopped' where org_id = org and kind = 'campaign' and ref = k.id and state = 'queued'; get diagnostics n = row_count; update public.crm_campaigns291 set state = 'stopped' where id = k.id and state = 'sending'; return jsonb_build_object('ok', true, 'dropped', n); end if;
  if k.state <> 'draft' then return public.crm_no291('already_sent'); end if;
  em := array(select x from public.crm_segments291 s, public.crm_segment_emails291(org, s.rule) x where s.id = k.segment_id and public.crm_mail_allowed291(org, x) and not public.crm_member291(org, x) order by x limit 20001);
  if cardinality(em) = 0 then return public.crm_no291('nobody_in_this_group'); end if;
  if cardinality(em) > 20000 then return public.crm_no291('at_most_20000_people'); end if;
  -- the person who presses start says how many people he expects: a rule that suddenly holds far more people does not send
  if p_people is distinct from cardinality(em) then return public.crm_no291('the_number_changed') || jsonb_build_object('people', cardinality(em)); end if;
  foreach e in array em loop
    n := n + 1; perform public.crm_out291(org, 'campaign', c ->> 'email', e, public.crm_fill291(org, k.subject, e, c ->> 'email'), public.crm_fill291(org, k.body, e, c ->> 'email'), 'camp:' || k.id || ':' || e, k.id, null, public.crm_stop_token291(org, e));
  end loop;
  update public.crm_campaigns291 set state = 'sending', started_at = now(), people = n where id = k.id; perform public.crm_log291(org, 'campaign.started', c ->> 'email', k.id::text, jsonb_build_object('people', n)); return jsonb_build_object('ok', true, 'people', n);
end $$
$s0136$;
      if ax_done < 136 then ax_done := 136; end if;
    end if;
  end if;
  -- step 137 of 173
  if not ax_stop and (ax_done < 137) then
    if ax_done < 137 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0137$create or replace function public.crm_campaigns_list291(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.bulk_email_send_to_segments'); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  return jsonb_build_object('ok', true, 'campaigns', (select coalesce(jsonb_agg((to_jsonb(k) - 'org_id') || (select jsonb_build_object('sent', count(*) filter (where state = 'sent'), 'waiting', count(*) filter (where state in ('queued', 'sending')), 'failed', count(*) filter (where state = 'failed'), 'dropped', count(*) filter (where state = 'dropped')) from public.crm_outbox291 o where o.org_id = org and o.kind = 'campaign' and o.ref = k.id) order by k.created_at desc), '[]') from public.crm_campaigns291 k where k.org_id = org));
end $$
$s0137$;
      if ax_done < 137 then ax_done := 137; end if;
    end if;
  end if;
  -- step 138 of 173
  if not ax_stop and (ax_done < 138) then
    if ax_done < 138 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0138$-- 22) ROW 24: LEAD SCORING BY HAND-WRITTEN POINTS (no guess, every point has its reason) ----------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_score291(p_org uuid) returns int language plpgsql security definer set search_path = pg_catalog, public as $$
declare n int;
begin
  with p as (select x.email, coalesce(sum(r.points), 0) pts, string_agg(r.field || ' ' || replace(r.op, '_', ' ') || ' ' || r.val || ': ' || case when r.points > 0 then '+' else '' end || r.points, '; ' order by abs(r.points) desc, r.field) why from public.crm_people291(p_org) x left join public.crm_score_rules291 r on r.org_id = p_org and public.crm_test291(to_jsonb(x), jsonb_build_object('field', r.field, 'op', r.op, 'value', r.val)) group by x.email)
  update public.crm_leads l set score = p.pts, score_reason = left(p.why, 500) from p where l.org_id = p_org and lower(l.email) = p.email and (l.score, coalesce(l.score_reason, '')) is distinct from (p.pts::numeric, coalesce(left(p.why, 500), ''));
  get diagnostics n = row_count; return n;
end $$
$s0138$;
      if ax_done < 138 then ax_done := 138; end if;
    end if;
  end if;
  -- step 139 of 173
  if not ax_stop and (ax_done < 139) then
    if ax_done < 139 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0139$create or replace function public.crm_score_save291(p_user uuid, p_rules jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.manual_lead_scoring_assign_points_by_industry', p_rules is not null); org uuid; n int := 0;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p_rules is not null then
    if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
    if jsonb_typeof(p_rules) <> 'array' or jsonb_array_length(p_rules) > 100 or exists (select 1 from jsonb_array_elements(p_rules) x where not coalesce(public.crm_test_ok291(x), false) or x ->> 'field' = 'score' or coalesce(x ->> 'points', '') !~ '^-?\d{1,3}$' or abs((x ->> 'points')::int) > 100) then return public.crm_no291('rule_not_understood'); end if;
    delete from public.crm_score_rules291 where org_id = org;
    insert into public.crm_score_rules291 (org_id, field, op, val, points) select org, x ->> 'field', x ->> 'op', coalesce(x ->> 'value', ''), (x ->> 'points')::int from jsonb_array_elements(p_rules) x on conflict (org_id, field, op, val) do update set points = excluded.points; n := public.crm_score291(org);
  end if;
  return jsonb_build_object('ok', true, 'changed', n, 'rules', (select coalesce(jsonb_agg(jsonb_build_object('field', field, 'op', op, 'value', val, 'points', points) order by points desc, field), '[]') from public.crm_score_rules291 where org_id = org));
end $$
$s0139$;
      if ax_done < 139 then ax_done := 139; end if;
    end if;
  end if;
  -- step 140 of 173
  if not ax_stop and (ax_done < 140) then
    if ax_done < 140 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0140$-- 23) ROW 5: IF THIS THEN THAT ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_when_ok291(p jsonb) returns boolean language sql immutable set search_path = pg_catalog as $$
  select case p ->> 'kind' when 'deal_idle' then coalesce(p ->> 'days', '') ~ '^[1-9]\d{0,2}$' when 'stage' then coalesce(p ->> 'stage', '') ~ '^[a-z][a-z0-9_]{0,29}$' when 'visit' then coalesce(p ->> 'page', '') ~ '^/[A-Za-z0-9/_.~%-]{0,120}$'
    when 'lead_new' then true when 'quote_viewed' then true when 'quote_signed' then true when 'invoice_overdue' then true when 'ticket_late' then true else false end $$
$s0140$;
      if ax_done < 140 then ax_done := 140; end if;
    end if;
  end if;
  -- step 141 of 173
  if not ax_stop and (ax_done < 141) then
    if ax_done < 141 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0141$create or replace function public.crm_then_ok291(p_org uuid, p jsonb) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_typeof(p) = 'array' and jsonb_array_length(p) between 1 and 5 and (select bool_and(coalesce(case x ->> 'do' when 'tell_manager' then true when 'mail_manager' then true when 'tell_owner' then true when 'task' then length(btrim(x ->> 'title')) between 1 and 200
    when 'mail' then length(btrim(x ->> 'subject')) between 1 and 200 and length(btrim(x ->> 'body')) between 1 and 20000 when 'sequence' then exists (select 1 from public.crm_sequences291 s where s.org_id = p_org and s.id = public.crm_uuid291(x ->> 'id')) when 'turn' then exists (select 1 from public.crm_groups291 g where g.org_id = p_org and g.id = public.crm_uuid291(x ->> 'id')) else false end, false)) from jsonb_array_elements(p) x) $$
$s0141$;
      if ax_done < 141 then ax_done := 141; end if;
    end if;
  end if;
  -- step 142 of 173
  if not ax_stop and (ax_done < 142) then
    if ax_done < 142 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0142$create or replace function public.crm_rule_save291(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.if_then_automation_builder_if_deal_idle', true); org uuid; rid uuid := public.crm_uuid291(p ->> 'id'); iff jsonb := coalesce(p -> 'if', '[]');
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
  if (p ->> 'delete')::boolean is true then delete from public.crm_rules291 where id = rid and org_id = org; return case when found then '{"ok":true}'::jsonb else public.crm_no291('not_found') end; end if;
  if length(btrim(coalesce(p ->> 'name', ''))) not between 1 and 80 then return public.crm_no291('name_needed'); end if;
  if not coalesce(public.crm_when_ok291(p -> 'when'), false) or jsonb_typeof(iff) <> 'array' or jsonb_array_length(iff) > 10 or exists (select 1 from jsonb_array_elements(iff) x where not coalesce(public.crm_test_ok291(x), false)) or not coalesce(public.crm_then_ok291(org, p -> 'then'), false) then return public.crm_no291('rule_not_understood'); end if;
  perform pg_advisory_xact_lock(hashtextextended('crm_rules291:' || org, 0));
  if rid is null and (select count(*) from public.crm_rules291 where org_id = org) >= public.crm_cap291(org, 'automation_rules') then return public.crm_no291('no_more_rules_in_this_package'); end if;
  if rid is null then insert into public.crm_rules291 (org_id, name, whenx, ifx, thenx, is_on, owner) values (org, btrim(p ->> 'name'), p -> 'when', iff, p -> 'then', coalesce((p ->> 'is_on')::boolean, true), c ->> 'email') returning id into rid;
  else update public.crm_rules291 set name = btrim(p ->> 'name'), whenx = p -> 'when', ifx = iff, thenx = p -> 'then', is_on = coalesce((p ->> 'is_on')::boolean, is_on) where id = rid and org_id = org; if not found then return public.crm_no291('not_found'); end if; end if;
  perform public.crm_log291(org, 'rule.saved', c ->> 'email', rid::text, jsonb_build_object('name', btrim(p ->> 'name'))); return jsonb_build_object('ok', true, 'id', rid);
exception when unique_violation then return public.crm_no291('name_is_used');
end $$
$s0142$;
      if ax_done < 142 then ax_done := 142; end if;
    end if;
  end if;
  -- step 143 of 173
  if not ax_stop and (ax_done < 143) then
    if ax_done < 143 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0143$create or replace function public.crm_rules_list291(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.if_then_automation_builder_if_deal_idle'); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  return jsonb_build_object('ok', true, 'most', public.crm_cap291(org, 'automation_rules'), 'rules', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'name', name, 'when', whenx, 'if', ifx, 'then', thenx, 'is_on', is_on, 'owner', owner, 'runs', runs, 'last_run', last_run) order by name), '[]') from public.crm_rules291 where org_id = org));
end $$
$s0143$;
      if ax_done < 143 then ax_done := 143; end if;
    end if;
  end if;
  -- step 144 of 173
  if not ax_stop and (ax_done < 144) then
    if ax_done < 144 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0144$-- what a rule looks at. bucket = one happening: the same happening never fires a rule twice, a new one does
create or replace function public.crm_rule_hits291(r public.crm_rules291) returns table (ref text, bucket text, title text, email text, owner text, deal_id uuid, lead_id uuid) language sql stable security definer set search_path = pg_catalog, public as $$
  select d.id::text, 'idle:' || extract(epoch from d.updated_at)::bigint, d.title, d.email, d.owner, d.id, null::uuid from public.crm_open_deals291(r.org_id) d where r.whenx ->> 'kind' = 'deal_idle' and d.updated_at < now() - make_interval(days => (r.whenx ->> 'days')::int)
  union all select d.id::text, 'stage:' || d.stage::text || ':' || extract(epoch from d.updated_at)::bigint, d.title, lower(d.contact_email), d.owner, d.id, null from public.crm_deals d where r.whenx ->> 'kind' = 'stage' and d.org_id = r.org_id and d.stage::text = r.whenx ->> 'stage' and d.updated_at > r.created_at
     and not exists (select 1 from public.crm_rule_runs291 q where q.rule_id = r.id and q.ref = d.id::text and q.bucket like 'stage:' || d.stage::text || ':%' and q.at > now() - interval '30 days')
  union all select l.id::text, 'new', coalesce(l.display_name, l.email), lower(l.email), l.owner, null, l.id from public.crm_leads l where r.whenx ->> 'kind' = 'lead_new' and l.org_id = r.org_id and l.created_at > r.created_at
  union all select q.id::text, 'viewed:' || q.version, q.title, q.email, q.owner, q.deal_id, null from public.crm_quotes291 q where r.whenx ->> 'kind' = 'quote_viewed' and q.org_id = r.org_id and q.viewed_at > r.created_at
  union all select q.id::text, 'signed', q.title, q.email, q.owner, q.deal_id, null from public.crm_quotes291 q where r.whenx ->> 'kind' = 'quote_signed' and q.org_id = r.org_id and q.signed_at > r.created_at
  union all select i.id::text, 'overdue', i.title, i.email, i.owner, i.deal_id, null from public.crm_invoices291 i where r.whenx ->> 'kind' = 'invoice_overdue' and i.org_id = r.org_id and i.state = 'sent' and i.due_on < current_date
  union all select s.ref::text, 'late', s.title, (select t.email from public.crm_tickets291 t where t.id = s.ref), s.owner, null, null from public.crm_sla_state291(r.org_id) s where r.whenx ->> 'kind' = 'ticket_late' and s.kind = 'ticket' and s.late
  union all select v.id::text, 'visit', v.page, v.email, null, null, null from public.crm_visits291 v where r.whenx ->> 'kind' = 'visit' and v.org_id = r.org_id and v.page = r.whenx ->> 'page' and v.at > r.created_at $$
$s0144$;
      if ax_done < 144 then ax_done := 144; end if;
    end if;
  end if;
  -- step 145 of 173
  if not ax_stop and (ax_done < 145) then
    if ax_done < 145 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0145$create or replace function public.crm_rules_run291(p_org uuid, p_limit int default 200) returns int language plpgsql security definer set search_path = pg_catalog, public as $$
declare r public.crm_rules291; h record; x jsonb; did jsonb; per jsonb; own text; n int := 0; m text; w text;
begin
  if not public.crm_may291(p_org, 'crm.if_then_automation_builder_if_deal_idle') then return 0; end if;
  for r in select * from public.crm_rules291 where org_id = p_org and is_on order by created_at loop
    for h in select z.* from public.crm_rule_hits291(r) z where not exists (select 1 from public.crm_rule_runs291 q where q.rule_id = r.id and q.ref = z.ref and q.bucket = z.bucket) limit p_limit - n loop
      select to_jsonb(p) into per from public.crm_people291(p_org) p where p.email = h.email;
      if h.deal_id is not null then select coalesce(per, '{}') || jsonb_build_object('stage', d.stage::text, 'value', d.value, 'owner', d.owner) into per from public.crm_deals d where d.id = h.deal_id; end if;
      did := '[]';
      if (select coalesce(bool_and(public.crm_test291(coalesce(per, '{}'), t)), true) from jsonb_array_elements(r.ifx) t) then
        w := r.name || ': ' || h.title; own := coalesce(h.owner, r.owner);
        for x in select value from jsonb_array_elements(r.thenx) loop
          case x ->> 'do'
            when 'tell_manager' then for m in select public.crm_managers291(p_org) loop perform public.crm_tell291(p_org, m, 'rule', w, h.ref, 'rule:' || r.id || ':' || h.ref || ':' || h.bucket); end loop;
            when 'tell_owner' then perform public.crm_tell291(p_org, own, 'rule', w, h.ref, 'rule:' || r.id || ':' || h.ref || ':' || h.bucket);
            when 'mail_manager' then for m in select public.crm_managers291(p_org) loop perform public.crm_out291(p_org, 'rule', r.owner, m, w, w || E'\nOwner: ' || own, 'rule:' || r.id || ':' || h.ref || ':' || h.bucket || ':' || m, r.id); end loop;
            when 'task' then insert into public.work_tasks (org_id, title, status, owner, due_at, source, source_deal_id) values (p_org, left((x ->> 'title') || ': ' || h.title, 300), 'todo', own, now() + interval '1 day', 'manual', h.deal_id);
            when 'mail' then if h.email is not null and public.crm_mail_allowed291(p_org, h.email) and not public.crm_member291(p_org, h.email) and public.crm_member291(p_org, own) then
                perform public.crm_out291(p_org, 'rule', own, h.email, public.crm_fill291(p_org, x ->> 'subject', h.email, own), public.crm_fill291(p_org, x ->> 'body', h.email, own), 'rulemail:' || r.id || ':' || h.ref || ':' || h.bucket, r.id, null, public.crm_stop_token291(p_org, h.email)); end if;
            when 'sequence' then if h.email is not null then perform public.crm_enroll291(p_org, (x ->> 'id')::uuid, h.email, own, h.deal_id); end if;
            when 'turn' then m := public.crm_group_next291(p_org, (x ->> 'id')::uuid);
              if m is not null then if h.lead_id is not null then update public.crm_leads set owner = m where id = h.lead_id; elsif h.deal_id is not null then update public.crm_deals set owner = m where id = h.deal_id; end if; perform public.crm_tell291(p_org, m, 'given', 'You are now the owner of ' || h.title, h.ref, 'turn:' || r.id || ':' || h.ref || ':' || h.bucket); end if;
          end case;
          did := did || jsonb_build_array(x ->> 'do');
        end loop;
      end if;
      insert into public.crm_rule_runs291 (rule_id, ref, bucket, did) values (r.id, h.ref, h.bucket, did) on conflict do nothing;
      if did <> '[]' then n := n + 1; update public.crm_rules291 set runs = runs + 1, last_run = now() where id = r.id; end if;
      exit when n >= p_limit;
    end loop;
    exit when n >= p_limit;
  end loop;
  return n;
end $$
$s0145$;
      if ax_done < 145 then ax_done := 145; end if;
    end if;
  end if;
  -- step 146 of 173
  if not ax_stop and (ax_done < 146) then
    if ax_done < 146 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0146$-- 24) ROWS 22 AND 23: THE NUMBERS, THE FORECAST, THE LEADERBOARD, OWN REPORTS, THE MONDAY MAIL -------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_deal_kind291(p_org uuid) returns table (id uuid, kind text, stage text, label text, pos int, value numeric, currency text, owner text, chance numeric, created_at timestamptz, updated_at timestamptz, due timestamptz, source text) language sql stable security definer set search_path = pg_catalog, public as $$
  select d.id, coalesce(s.kind, case when d.stage::text in ('won', 'lost') then d.stage::text else 'open' end), d.stage::text, coalesce(s.label, d.stage::text), coalesce(s.position, 0), d.value, d.currency, coalesce(d.owner, 'nobody'), coalesce(d.probability, s.probability, 0), d.created_at, d.updated_at, d.next_step_due,
    coalesce((select l.source from public.crm_leads l where l.org_id = p_org and lower(l.email) = lower(d.contact_email) limit 1), 'not known') from public.crm_deals d left join public.crm_pipeline_stages s on s.pipeline_id = d.pipeline_id and s.key = d.stage::text where d.org_id = p_org $$
$s0146$;
      if ax_done < 146 then ax_done := 146; end if;
    end if;
  end if;
  -- step 147 of 173
  if not ax_stop and (ax_done < 147) then
    if ax_done < 147 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0147$create or replace function public.crm_sales291(p_user uuid, p_days int) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.basic_dashboard_open_deals_won_deals_pipeline'); org uuid; f timestamptz := now() - make_interval(days => least(greatest(coalesce(p_days, 90), 1), 1095));
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  -- money of different currencies is never added together
  return jsonb_build_object('ok', true, 'money', (select coalesce(jsonb_agg(to_jsonb(x) order by x.currency), '[]') from (select currency, coalesce(sum(value) filter (where kind = 'open'), 0) open_value, coalesce(round(sum(value * chance / 100) filter (where kind = 'open'), 2), 0) weighted, coalesce(sum(value) filter (where kind = 'won' and updated_at >= f), 0) won, round(avg(value) filter (where kind = 'won' and updated_at >= f), 2) average from public.crm_deal_kind291(org) group by currency) x),
    'monthly', (select coalesce(jsonb_object_agg(currency, v), '{}') from (select currency, round(sum(case repeats when 'month' then total else total / 12 end), 2) v from public.crm_invoices291 where org_id = org and repeats <> 'no' and next_on is not null group by currency) q),
    'won', (select count(*) from public.crm_deal_kind291(org) where kind = 'won' and updated_at >= f), 'lost', (select count(*) from public.crm_deal_kind291(org) where kind = 'lost' and updated_at >= f),
    'win_rate', (select round(100.0 * count(*) filter (where kind = 'won') / nullif(count(*), 0), 1) from public.crm_deal_kind291(org) where kind in ('won', 'lost') and updated_at >= f),
    'stages', (select coalesce(jsonb_agg(jsonb_build_object('stage', label, 'deals', n, 'idle_days', idle) order by pos), '[]') from (select label, min(pos) pos, count(*) n, round(avg(extract(epoch from now() - updated_at) / 86400)::numeric, 1) idle from public.crm_deal_kind291(org) where kind = 'open' group by label) z));
end $$
$s0147$;
      if ax_done < 147 then ax_done := 147; end if;
    end if;
  end if;
  -- step 148 of 173
  if not ax_stop and (ax_done < 148) then
    if ax_done < 148 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0148$create or replace function public.crm_forecast291(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.forecast_view_expected_revenue_by_month_per'); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  return jsonb_build_object('ok', true, 'months', (select coalesce(jsonb_agg(to_jsonb(x) order by x.month nulls last, x.currency), '[]') from (select to_char(due, 'YYYY-MM') as month, currency, count(*) deals, sum(value) as all_value, round(sum(value * chance / 100), 2) expected from public.crm_deal_kind291(org) where kind = 'open' group by 1, 2) x),
    'teams', (select coalesce(jsonb_agg(to_jsonb(x) order by x.expected desc), '[]') from (select coalesce(nullif(btrim(m.department), ''), 'no team') team, d.currency, round(sum(d.value * d.chance / 100), 2) expected from public.crm_deal_kind291(org) d left join public.org_members m on m.org_id = org and lower(m.email) = lower(d.owner) where d.kind = 'open' group by 1, 2) x));
end $$
$s0148$;
      if ax_done < 148 then ax_done := 148; end if;
    end if;
  end if;
  -- step 149 of 173
  if not ax_stop and (ax_done < 149) then
    if ax_done < 149 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0149$create or replace function public.crm_leaders291(p_user uuid, p_days int) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.sales_leaderboard_calls_emails_deals_won_per'); org uuid; f timestamptz := now() - make_interval(days => least(greatest(coalesce(p_days, 30), 1), 366));
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  return jsonb_build_object('ok', true, 'people', (select coalesce(jsonb_agg(to_jsonb(x) order by x.won desc, x.calls desc, x.person), '[]') from (select lower(m.email) person, m.display_name as name, (select count(*) from public.crm_deal_kind291(org) d where lower(d.owner) = lower(m.email) and d.kind = 'won' and d.updated_at >= f) won,
    (select count(*) from public.crm_calls291 k where k.org_id = org and k.actor = lower(m.email) and k.called_at >= f) calls, (select count(*) from public.mail_messages g where g.org_id = org and g.direction = 'out' and lower(g.from_address) = lower(m.email) and coalesce(g.sent_at, g.created_at) >= f) mails,
    (select count(*) from public.crm_quotes291 q where q.org_id = org and q.owner = lower(m.email) and q.signed_at >= f) signed from public.org_members m where m.org_id = org and coalesce(m.status, 'active') = 'active' and m.email is not null) x where x.won + x.calls + x.mails + x.signed > 0));
end $$
$s0149$;
      if ax_done < 149 then ax_done := 149; end if;
    end if;
  end if;
  -- step 150 of 173
  if not ax_stop and (ax_done < 150) then
    if ax_done < 150 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0150$create or replace function public.crm_def_ok291(p jsonb) returns boolean language sql immutable set search_path = pg_catalog as $$
  select coalesce(p ->> 'what', '') in ('deals', 'leads', 'calls', 'quotes', 'invoices', 'tickets') and coalesce(p ->> 'group', '') in ('state', 'owner', 'month', 'source') and coalesce(p ->> 'measure', '') in ('count', 'value') and coalesce(p ->> 'days', '') ~ '^[1-9]\d{0,3}$'
    and (p ->> 'measure' = 'count' or p ->> 'what' in ('deals', 'quotes', 'invoices')) and (p ->> 'group' <> 'source' or p ->> 'what' in ('deals', 'leads')) $$
$s0150$;
      if ax_done < 150 then ax_done := 150; end if;
    end if;
  end if;
  -- step 151 of 173
  if not ax_stop and (ax_done < 151) then
    if ax_done < 151 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0151$create or replace function public.crm_report_rows291(p_org uuid, p jsonb) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  with f as (select now() - make_interval(days => (p ->> 'days')::int) t), a as (
    select label state, owner, updated_at at, source, value v, currency cur from public.crm_deal_kind291(p_org), f where p ->> 'what' = 'deals' and updated_at >= f.t
    union all select state, coalesce(owner, 'nobody'), created_at, source, null, '' from public.crm_leads, f where p ->> 'what' = 'leads' and org_id = p_org and created_at >= f.t
    union all select replace(outcome, '_', ' '), actor, called_at, '', null, '' from public.crm_calls291, f where p ->> 'what' = 'calls' and org_id = p_org and called_at >= f.t
    union all select state, owner, created_at, '', total, currency from public.crm_quotes291, f where p ->> 'what' = 'quotes' and org_id = p_org and created_at >= f.t
    union all select state, owner, created_at, '', total, currency from public.crm_invoices291, f where p ->> 'what' = 'invoices' and org_id = p_org and created_at >= f.t
    union all select state, coalesce(owner, 'nobody'), opened_at, '', null, '' from public.crm_tickets291, f where p ->> 'what' = 'tickets' and org_id = p_org and opened_at >= f.t)
  select coalesce(jsonb_agg(jsonb_build_object('name', g, 'currency', nullif(cur, ''), 'number', n) order by g, cur), '[]') from (select case p ->> 'group' when 'state' then state when 'owner' then owner when 'month' then to_char(at, 'YYYY-MM') else source end g, case when p ->> 'measure' = 'value' then cur else '' end cur, case when p ->> 'measure' = 'value' then sum(v) else count(*) end n from a group by 1, 2 order by 1, 2 limit 500) z $$
$s0151$;
      if ax_done < 151 then ax_done := 151; end if;
    end if;
  end if;
  -- step 152 of 173
  if not ax_stop and (ax_done < 152) then
    if ax_done < 152 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0152$create or replace function public.crm_report_save291(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.custom_report_builder_drag_the_fields_you', true); org uuid; rid uuid := public.crm_uuid291(p ->> 'id'); mt text[]; z text := coalesce(p ->> 'tz', 'UTC');
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if (p ->> 'delete')::boolean is true then delete from public.crm_reports291 where id = rid and org_id = org; return case when found then '{"ok":true}'::jsonb else public.crm_no291('not_found') end; end if;
  if length(btrim(coalesce(p ->> 'name', ''))) not between 1 and 80 then return public.crm_no291('name_needed'); end if;
  if not coalesce(public.crm_def_ok291(p -> 'def'), false) then return public.crm_no291('report_not_understood'); end if;
  mt := array(select distinct lower(btrim(x)) from jsonb_array_elements_text(case when jsonb_typeof(p -> 'monday_to') = 'array' then p -> 'monday_to' else '[]' end) x);
  if cardinality(mt) > 20 or exists (select 1 from unnest(mt) u where not public.crm_member291(org, u)) then return public.crm_no291('person_not_in_company'); end if;
  if cardinality(mt) > 0 and not public.crm_may291(org, 'crm.scheduled_reports_management_gets_numbers_by_email') then return public.crm_no291('not_in_this_package'); end if;
  if not exists (select 1 from pg_timezone_names where name = z) then return public.crm_no291('time_zone_not_known'); end if;
  if rid is null then insert into public.crm_reports291 (org_id, name, def, monday_to, tz, owner) values (org, btrim(p ->> 'name'), p -> 'def', mt, z, c ->> 'email') returning id into rid;
  else update public.crm_reports291 set name = btrim(p ->> 'name'), def = p -> 'def', monday_to = mt, tz = z where id = rid and org_id = org; if not found then return public.crm_no291('not_found'); end if; end if;
  return jsonb_build_object('ok', true, 'id', rid);
exception when unique_violation then return public.crm_no291('name_is_used');
end $$
$s0152$;
      if ax_done < 152 then ax_done := 152; end if;
    end if;
  end if;
  -- step 153 of 173
  if not ax_stop and (ax_done < 153) then
    if ax_done < 153 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0153$create or replace function public.crm_reports_list291(p_user uuid, p_run uuid, p_def jsonb) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.custom_report_builder_drag_the_fields_you'); org uuid; d jsonb := p_def;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p_run is not null then select def into d from public.crm_reports291 where id = p_run and org_id = org; if d is null then return public.crm_no291('not_found'); end if; end if;
  if d is not null then if not coalesce(public.crm_def_ok291(d), false) then return public.crm_no291('report_not_understood'); end if; return jsonb_build_object('ok', true, 'def', d, 'rows', public.crm_report_rows291(org, d)); end if;
  return jsonb_build_object('ok', true, 'reports', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'name', name, 'def', def, 'monday_to', monday_to, 'tz', tz, 'owner', owner) order by name), '[]') from public.crm_reports291 where org_id = org));
end $$
$s0153$;
      if ax_done < 153 then ax_done := 153; end if;
    end if;
  end if;
  -- step 154 of 173
  if not ax_stop and (ax_done < 154) then
    if ax_done < 154 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0154$create or replace function public.crm_reports_due291(p_now timestamptz default now()) returns int language plpgsql security definer set search_path = pg_catalog, public as $$
declare r public.crm_reports291; w text; l timestamp; x text; b text; n int := 0;
begin
  for r in select * from public.crm_reports291 where cardinality(monday_to) > 0 for update skip locked loop
    l := p_now at time zone r.tz; w := to_char(l, 'IYYY-IW');
    if extract(isodow from l) <> 1 or extract(hour from l) < 8 or r.last_week = w or not public.crm_may291(r.org_id, 'crm.scheduled_reports_management_gets_numbers_by_email') then continue; end if;
    select r.name || E'\n\n' || coalesce(string_agg((v ->> 'name') || ': ' || case when v ->> 'currency' is not null then (v ->> 'currency') || ' ' else '' end || (v ->> 'number'), E'\n'), 'No numbers in this time.') into b from jsonb_array_elements(public.crm_report_rows291(r.org_id, r.def)) v;
    foreach x in array r.monday_to loop if public.crm_member291(r.org_id, x) then perform public.crm_out291(r.org_id, 'report', r.owner, x, 'Your Monday report: ' || r.name, b, 'report:' || r.id || ':' || w || ':' || x, r.id); n := n + 1; end if; end loop;
    update public.crm_reports291 set last_week = w where id = r.id;
  end loop;
  return n;
end $$
$s0154$;
      if ax_done < 154 then ax_done := 154; end if;
    end if;
  end if;
  -- step 155 of 173
  if not ax_stop and (ax_done < 155) then
    if ax_done < 155 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0155$-- 25) THE CLOCK: everything that happens by itself, once a minute, one company never stops another ---------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_tick291() returns jsonb language plpgsql security definer set search_path = pg_catalog, public set statement_timeout = '55s' as $$
declare o uuid; s record; i public.crm_invoices291; k public.crm_invoices291; r jsonb := '{}'; a int := 0; b int := 0; inv int := 0; f int := 0; t record; w text; m text;
begin
  if not pg_try_advisory_xact_lock(hashtextextended('crm_tick291', 0)) then return '{"ok":true,"busy":true}'; end if;
  for o in select distinct org_id from (select org_id from public.crm_rules291 where is_on union select org_id from public.crm_sla_rules291 union select org_id from public.crm_inbox291 where group_id is not null union select org_id from public.crm_score_rules291) q loop
    begin
      a := a + public.crm_rules_run291(o);
      if public.crm_may291(o, 'crm.sla_timers_on_deals_and_tickets_breach') then
        for s in select * from public.crm_sla_state291(o) where soon or late loop
          w := case when s.late then 'Too late: ' else 'Soon too late: ' end || s.title; if s.owner is not null then perform public.crm_tell291(o, s.owner, 'waiting', w, s.ref::text, 'sla:' || s.kind || ':' || s.ref || ':' || s.late || ':' || extract(epoch from s.due_at)::bigint); end if;
          if s.late then for m in select public.crm_managers291(o) loop perform public.crm_tell291(o, m, 'waiting', w, s.ref::text, 'sla:' || s.kind || ':' || s.ref || ':true:' || extract(epoch from s.due_at)::bigint); end loop; end if; b := b + 1;
        end loop;
      end if;
      if public.crm_may291(o, 'crm.round_robin_email_assignment_to_team_members') then
        for t in select th.id, th.subject, x.group_id from public.mail_threads th join public.crm_inbox291 x on x.org_id = o and x.address = lower(th.mailbox_address) and x.group_id is not null where th.org_id = o and th.folder = 'inbox' and th.last_message_at > now() - interval '7 days' and not exists (select 1 from public.crm_inbox_owners291 y where y.org_id = o and y.thread_id = th.id) order by th.last_message_at limit 100 loop
          m := public.crm_group_next291(o, t.group_id); exit when m is null;
          insert into public.crm_inbox_owners291 (org_id, thread_id, owner, given_by) values (o, t.id, m, 'taking turns') on conflict do nothing; perform public.crm_tell291(o, m, 'given', 'A mail was given to you: ' || coalesce(t.subject, '(no subject)'), t.id::text, 'mail:' || t.id || ':1');
        end loop;
      end if;
      if public.crm_may291(o, 'crm.manual_lead_scoring_assign_points_by_industry') then perform public.crm_score291(o); end if;
    exception when others then f := f + 1; raise warning 'E291 tick: a company was skipped (%)', sqlstate; end;
  end loop;
  for i in select * from public.crm_invoices291 where next_on <= current_date and repeats <> 'no' and state in ('sent', 'paid') order by next_on limit 200 for update skip locked loop
    begin
      if not public.crm_may291(i.org_id, 'crm.recurring_invoices_for_retainers_and_subscriptions') or not public.crm_member291(i.org_id, i.owner) then update public.crm_invoices291 set next_on = null where id = i.id; perform public.crm_tell291(i.org_id, m2, 'invoice', 'The repeating invoice ' || i.no || ' stopped, please look at it', i.id::text, 'repeat:' || i.id) from public.crm_managers291(i.org_id) m2; continue; end if;
      insert into public.crm_invoices291 (org_id, no, deal_id, email, title, lines, currency, tax_percent, total, pay_words, due_on, state, repeats, next_on, came_from, owner, sent_at)
        values (i.org_id, public.crm_next_no291(i.org_id, 'invoice'), i.deal_id, i.email, i.title, i.lines, i.currency, i.tax_percent, i.total, i.pay_words, i.next_on + greatest(i.due_on - i.sent_at::date, 0), 'sent', i.repeats, (i.next_on + case i.repeats when 'month' then interval '1 month' else interval '1 year' end)::date, i.id, i.owner, now()) returning * into k;
      update public.crm_invoices291 set next_on = null where id = i.id; perform public.crm_invoice_mail291(k, i.owner); perform public.crm_log291(i.org_id, 'invoice.sent', 'the clock', k.id::text, jsonb_build_object('no', k.no, 'total', k.total, 'currency', k.currency, 'repeats', i.no)); inv := inv + 1;
    exception when others then f := f + 1; raise warning 'E291 tick: a repeating invoice was skipped (%)', sqlstate; end;
  end loop;
  perform public.crm_tell291(q.org_id, q.owner, 'renewal', 'Quote ' || q.no || ' renews on ' || q.renews_on || ': ' || q.title, q.id::text, 'renew:' || q.id || ':' || q.renews_on) from public.crm_quotes291 q where q.state = 'signed' and q.renews_on between current_date and current_date + 30;
  update public.crm_campaigns291 cp set state = 'done' where cp.state = 'sending' and not exists (select 1 from public.crm_outbox291 x where x.org_id = cp.org_id and x.kind = 'campaign' and x.ref = cp.id and x.state in ('queued', 'sending'));
  return jsonb_build_object('ok', true, 'rules', a, 'waiting', b, 'mails', public.crm_sequence_due291(500), 'invoices', inv, 'reports', public.crm_reports_due291(), 'skipped', f);
end $$
$s0155$;
      if ax_done < 155 then ax_done := 155; end if;
    end if;
  end if;
  -- step 156 of 173
  if not ax_stop and (ax_done < 156) then
    if ax_done < 156 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0156$-- 26) THE MAIL QUEUE (the engine takes a lease, sends, and says what happened; a crash gives the mail back, a link is wiped when the mail has left) ---------------------------------------------------------------------------------
create or replace function public.crm_out_take291(p_limit int default 20) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare r jsonb; x record;
begin
  -- a mail leaves only in the name of a mailbox that belongs to the company and a person who still works there
  for x in update public.crm_outbox291 o set state = 'failed', link = null, last_error = 'the sender has no mailbox in this company' where o.state = 'queued' and o.next_at <= now()
      and not (exists (select 1 from public.mail_accounts a where a.org_id = o.org_id and lower(a.address) = o.sender) and public.crm_member291(o.org_id, o.sender)) returning o.* loop
    perform public.crm_tell291(x.org_id, m, 'mail', 'A mail was not sent, its sender has no mailbox here: ' || x.subject, x.id::text, 'nosender:' || x.id) from public.crm_managers291(x.org_id) m; end loop;
  with d as (select id from public.crm_outbox291 where (state = 'queued' and next_at <= now()) or (state = 'sending' and lease_until < now()) order by (kind = 'campaign'), next_at limit least(greatest(p_limit, 1), 100) for update skip locked),
  u as (update public.crm_outbox291 o set state = case when tries >= 8 then 'failed' else 'sending' end, lease_until = now() + interval '5 minutes', tries = tries + 1 from d where o.id = d.id returning o.*)
  select coalesce(jsonb_agg(jsonb_build_object('id', u.id, 'org_id', u.org_id, 'kind', u.kind, 'sender', u.sender, 'name', (select display_name from public.org_members m where m.org_id = u.org_id and lower(m.email) = u.sender limit 1), 'to', u.rcpt, 'subject', u.subject, 'body', u.body, 'link', u.link, 'stop', u.stop_token, 'try', u.tries)), '[]') into r from u where u.state = 'sending';
  return r;
end $$
$s0156$;
      if ax_done < 156 then ax_done := 156; end if;
    end if;
  end if;
  -- step 157 of 173
  if not ax_stop and (ax_done < 157) then
    if ax_done < 157 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0157$create or replace function public.crm_out_done291(p_id uuid, p_ok boolean, p_error text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare x public.crm_outbox291;
begin
  update public.crm_outbox291 set state = case when p_ok then 'sent' when tries >= 8 then 'failed' else 'queued' end, sent_at = case when p_ok then now() end, link = case when p_ok or tries >= 8 then null else link end, lease_until = null, last_error = case when p_ok then null else left(p_error, 300) end, next_at = now() + make_interval(mins => power(2, least(tries, 8))::int) where id = p_id and state = 'sending' returning * into x;
  if not found then return public.crm_no291('not_found'); end if;
  if x.state = 'failed' then perform public.crm_tell291(x.org_id, x.sender, 'mail', 'A mail to ' || x.rcpt || ' could not be sent: ' || x.subject, x.id::text, 'failed:' || x.id); end if;
  return jsonb_build_object('ok', true, 'state', x.state);
end $$
$s0157$;
      if ax_done < 157 then ax_done := 157; end if;
    end if;
  end if;
  -- step 158 of 173
  if not ax_stop and (ax_done < 158) then
    if ax_done < 158 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0158$-- 27) WATCHING ITSELF -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_doors291() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['crm_may291', 'crm_looks_of291', 'crm_note_add291', 'crm_notes_sync291', 'crm_notes_list291', 'crm_call_log291', 'crm_calls_list291', 'crm_timeline291', 'crm_lead_from_mail291', 'crm_segments_list291', 'crm_segment_save291', 'crm_segment_people291', 'crm_hygiene291', 'crm_company_details291', 'crm_form_embed291',
    'crm_groups_list291', 'crm_groups_save291', 'crm_assign_next291', 'crm_inbox_list291', 'crm_inbox_set291', 'crm_inbox_assign291', 'crm_sla_save291', 'crm_sla_list291', 'crm_alerts_list291', 'crm_template_save291', 'crm_templates_list291', 'crm_quote_save291', 'crm_quotes_list291', 'crm_quote_send291', 'crm_quote_sign291', 'crm_renewals291',
    'crm_invoice_save291', 'crm_invoice_send291', 'crm_invoice_paid291', 'crm_invoice_void291', 'crm_invoices_list291', 'crm_ticket_save291', 'crm_tickets_list291', 'crm_portal_link291', 'crm_portal_open291', 'crm_portal_ticket291', 'crm_consent_set291', 'crm_stop291', 'crm_visit291', 'crm_sequence_save291', 'crm_sequences_list291',
    'crm_sequence_enroll291', 'crm_campaign_save291', 'crm_campaign_start291', 'crm_campaigns_list291', 'crm_score_save291', 'crm_rule_save291', 'crm_rules_list291', 'crm_sales291', 'crm_forecast291', 'crm_leaders291', 'crm_report_save291', 'crm_reports_list291', 'crm_tick291', 'crm_out_take291', 'crm_out_done291', 'crm_verify291', 'crm_census291'] $$
$s0158$;
      if ax_done < 158 then ax_done := 158; end if;
    end if;
  end if;
  -- step 159 of 173
  if not ax_stop and (ax_done < 159) then
    if ax_done < 159 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0159$create or replace function public.crm_drift291() returns table (what text) language sql stable security definer set search_path = pg_catalog, public as $$
  select t || ': the table is missing' from unnest(public.crm_tables291()) t where to_regclass('public.' || t) is null
  union all select t || ': the row wall is not forced' from unnest(public.crm_tables291()) t join pg_class c on c.oid = to_regclass('public.' || t) where not (c.relrowsecurity and c.relforcerowsecurity)
  union all select t || ': the deny rule is missing' from unnest(public.crm_tables291()) t where not exists (select 1 from pg_policy p where p.polrelid = to_regclass('public.' || t) and p.polname = 'deny291' and not p.polpermissive)
  union all select t || ': the wall against emptying is off' from unnest(public.crm_tables291()) t where not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = 'empty291' and g.tgenabled = 'A')
  union all select t || ': the wall against changes is off' from unnest(array['crm_sales_log291', 'crm_quotes291', 'crm_invoices291', 'crm_payments291', 'crm_ticket_lines291', 'crm_looks291']) t where not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = 'wall291' and g.tgenabled = 'A')
  union all select g.table_name || ': ' || g.grantee || ' has ' || g.privilege_type from information_schema.role_table_grants g where g.table_schema = 'public' and g.table_name = any (public.crm_tables291()) and g.grantee in ('PUBLIC', 'anon', 'authenticated', 'service_role')
  union all select p.proname || ': ' || r.rolname || ' may run it' from pg_proc p cross join pg_roles r where p.pronamespace = 'public'::regnamespace and p.proname ~ '^crm_.*291$' and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'EXECUTE')
  union all select p.proname || ': the search path is open' from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^crm_.*291$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) x where x like 'search_path=%')
  union all select d || ': the door is missing' from unnest(public.crm_doors291()) d where not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = d) $$
$s0159$;
      if ax_done < 159 then ax_done := 159; end if;
    end if;
  end if;
  -- step 160 of 173
  if not ax_stop and (ax_done < 160) then
    if ax_done < 160 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0160$create or replace function public.crm_census291() returns jsonb language sql stable security definer set search_path = pg_catalog, public set statement_timeout = '20s' as $$
  select jsonb_build_object('quotes', (select count(*) from public.crm_quotes291), 'signed', (select count(*) from public.crm_quotes291 where state = 'signed'), 'invoices', (select count(*) from public.crm_invoices291), 'cases', (select count(*) from public.crm_tickets291), 'rules', (select count(*) from public.crm_rules291), 'sequences', (select count(*) from public.crm_sequences291),
    'mails_waiting', (select count(*) from public.crm_outbox291 where state in ('queued', 'sending')), 'mails_failed', (select count(*) from public.crm_outbox291 where state = 'failed'), 'oldest_waiting_minutes', (select coalesce(round(extract(epoch from now() - min(created_at)) / 60)::int, 0) from public.crm_outbox291 where state in ('queued', 'sending')),
    'signed_text_changed', (select count(*) from public.crm_quotes291 q where state = 'signed' and text256 <> encode(sha256(convert_to(public.crm_quote_text291(q), 'UTF8')), 'hex')), 'broken_records', (select count(*) from (select distinct org_id from public.crm_sales_log291) z where not (public.crm_verify291(z.org_id) ->> 'ok')::boolean), 'drift', (select count(*) from public.crm_drift291())) $$
$s0160$;
      if ax_done < 160 then ax_done := 160; end if;
    end if;
  end if;
  -- step 161 of 173
  if not ax_stop and (ax_done < 161) then
    if ax_done < 161 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0161$create or replace function public.crm_ddl_guard291() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record; v text;
begin
  if coalesce(current_setting('anexo.e291_install', true), '') = 'on' and pg_has_role(session_user, (select c.relowner from pg_class c where c.oid = 'public.crm_sales_log291'::regclass), 'MEMBER') then return; end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.object_identity ~ '(crm_[a-z_]*291|(wall|empty|deny|owner)291)' then raise exception 'E291 guard: % on % is allowed only during the E291 install', r.command_tag, r.object_identity using errcode = 'P0E91'; end if;
  end loop;
  if exists (select 1 from pg_event_trigger_ddl_commands() where command_tag in ('GRANT', 'ALTER TABLE', 'ALTER DEFAULT PRIVILEGES')) then
    select string_agg(what, '; ') into v from public.crm_drift291() d where d.what ~ '(has |may run it|wall|deny rule|not forced)' /* walls and rights only, never a missing part or a data fact, so a later install is never blocked */;
    if v is not null then raise exception 'E291 guard: this statement would open a right or a wall of the sales tables (%); it is refused', left(v, 300) using errcode = 'P0E91'; end if;
  end if;
end $$
$s0161$;
      if ax_done < 161 then ax_done := 161; end if;
    end if;
  end if;
  -- step 162 of 173
  if not ax_stop and (ax_done < 162) then
    if ax_done < 162 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0162$create or replace function public.crm_drop_guard291() returns event_trigger language plpgsql set search_path = pg_catalog, public as $$
declare r record;
begin
  if coalesce(current_setting('anexo.e291_install', true), '') = 'on' then return; end if;
  for r in select * from pg_event_trigger_dropped_objects() loop
    if r.object_identity ~ '(crm_[a-z_]*291|(wall|empty|deny|owner)291)' then raise exception 'E291 guard: % may not be dropped outside the E291 install', r.object_identity using errcode = 'P0E91'; end if;
  end loop;
end $$
$s0162$;
      if ax_done < 162 then ax_done := 162; end if;
    end if;
  end if;
  -- step 163 of 173
  if not ax_stop and (ax_done < 163) then
    if ax_done < 163 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0163$create or replace function public.crm_features291() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['crm.full_crm_with_unlimited_contacts_and_companies', 'crm.360_contact_timeline_every_email_note_and', 'crm.email_to_lead_conversion_every_inbound_email', 'crm.lead_capture_web_forms_drag_and_drop', 'crm.smart_segments_auto_updating_contact_lists_by', 'crm.deal_values_and_weighted_pipeline_total', 'crm.call_logging_with_outcome_tracking',
    'crm.basic_dashboard_open_deals_won_deals_pipeline', 'crm.user_roles_admin_manager_team_member', 'crm.duplicate_detection_on_import', 'crm.notes_and_attachments_on_any_contact_or', 'crm.email_sequences_automated_drip_campaigns_on_a', 'crm.if_then_automation_builder_if_deal_idle', 'crm.up_to_50_automation_rules',
    'crm.shared_team_inbox_assign_incoming_emails_like', 'crm.round_robin_email_assignment_to_team_members', 'crm.quote_and_proposal_builder_branded_linked_to', 'crm.built_in_e_signature_clients_sign_quotes', 'crm.quote_status_tracking_sent_viewed_signed_expired', 'crm.quote_templates_library', 'crm.internal_notes_and_mentions_on_any_deal',
    'crm.sales_leaderboard_calls_emails_deals_won_per', 'crm.email_templates_with_merge_fields_name_company', 'crm.template_library_shared_across_the_team', 'crm.bulk_email_send_to_segments', 'crm.pipeline_conversion_report_where_deals_stall', 'crm.notifications_inbox_alerts_mentions_rule_triggers_in',
    'crm.invoicing_create_and_send_invoices_straight_from', 'crm.payment_status_tracking_paid_pending_overdue', 'crm.recurring_invoices_for_retainers_and_subscriptions', 'crm.client_portal_clients_sign_in_to_see', 'crm.support_ticketing_built_into_the_same_contact', 'crm.manual_lead_scoring_assign_points_by_industry',
    'crm.rotating_lead_assignment_across_sales_teams', 'crm.sla_timers_on_deals_and_tickets_breach', 'crm.escalation_rules_auto_escalate_idle_deals_to', 'crm.custom_report_builder_drag_the_fields_you', 'crm.scheduled_reports_management_gets_numbers_by_email', 'crm.revenue_dashboard_mrr_win_rate_average_deal', 'crm.forecast_view_expected_revenue_by_month_per'] $$
$s0163$;
      if ax_done < 163 then ax_done := 163; end if;
    end if;
  end if;
  -- step 164 of 173
  if not ax_stop and (ax_done < 164) then
    if ax_done < 164 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0164$-- 28) RIGHTS (after the last function; the retry helper tries "tuple concurrently updated" again) -----------------------------------------------------------------------------------------------------------------------------------------
do $p$ declare al text; dr text; tb text; ro text; begin
  select string_agg(p.oid::regprocedure::text, ', '), string_agg(p.oid::regprocedure::text, ', ') filter (where p.proname = any (public.crm_doors291())) into al, dr from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^crm_.*291$';
  select string_agg('public.' || quote_ident(t), ', ') into tb from unnest(public.crm_tables291()) t;
  select 'public' || coalesce(', ' || string_agg(quote_ident(rolname), ', '), '') into ro from pg_roles where rolname in ('anon', 'authenticated', 'service_role');
  perform pg_temp.e291_ddl('revoke all on function ' || al || ' from ' || ro); perform pg_temp.e291_ddl('revoke all on table ' || tb || ' from ' || ro);
  if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e291_ddl('grant execute on function ' || dr || ' to service_role'); end if;
end $p$
$s0164$;
      if ax_done < 164 then ax_done := 164; end if;
    end if;
  end if;
  -- step 165 of 173
  if not ax_stop and (ax_done < 165) then
    if ax_done < 165 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0165$revoke all on function public.crm_census291() from public
$s0165$;
      if ax_done < 165 then ax_done := 165; end if;
    end if;
  end if;
  -- step 166 of 173
  if not ax_stop and (ax_done < 166) then
    if ax_done < 166 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0166$-- 29) THE PACKAGES LEARN THAT THE BACKEND STANDS (step 0 to step 1 through the one door of E290; customers still read "coming" until his word brings a feature to step 2) ---------------------------------------------------------------------
do $st$ declare f text; r jsonb; begin
  foreach f in array public.crm_features291() loop
    if (select stage from public.package_features290 where feat = f) = 0 then r := public.package_feature_stage290(f, 1, 'the backend of this line stands in SQL E291 (his word of 29 Dec 2026)', true); if not (r ->> 'ok')::boolean then raise exception 'E291: % did not move to step 1: %', f, r; end if;
    elsif not exists (select 1 from public.package_features290 where feat = f) then raise exception 'E291: the feature % is not in E290', f; end if;
  end loop;
end $st$
$s0166$;
      if ax_done < 166 then ax_done := 166; end if;
    end if;
  end if;
  -- step 167 of 173 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 167 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0167$-- 30) SELFTEST: THE WHOLE STORY WITH REFUSALS (rolled back) -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e291_ok(b boolean, what text) returns void language plpgsql as $t$ begin if b is not true then raise exception 'E291 selftest failed: %', what; end if; end $t$
$s0167$;
      if ax_done < 167 then ax_done := 167; end if;
    end if;
  end if;
  -- step 168 of 173 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 168 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0168$create or replace function pg_temp.e291_is(j jsonb, e text, what text) returns void language plpgsql as $t$ begin if j ->> 'error' is distinct from e then raise exception 'E291 selftest failed: % (got %)', what, left(j::text, 300); end if; end $t$
$s0168$;
      if ax_done < 168 then ax_done := 168; end if;
    end if;
  end if;
  -- step 169 of 173 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 169 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0169$create or replace function pg_temp.e291_no(stmt text, what text) returns void language plpgsql as $t$
begin begin execute stmt; exception when others then return; end; raise exception 'E291 selftest failed: % was not refused', what; end $t$
$s0169$;
      if ax_done < 169 then ax_done := 169; end if;
    end if;
  end if;
  -- step 170 of 173
  if not ax_stop and (ax_done < 170) then
    if ax_done < 170 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0170$do $s$
declare o uuid; u uuid; me text; n int := 0; r jsonb; q jsonb; d uuid; tk text; e text := 'client291@example.test'; h text; sg uuid; sq uuid; gid uuid; iid text; tid uuid; ln jsonb := '[{"what":"Work","qty":"3","price":"99.99"},{"what":"Discount","qty":"1","price":"-10.00"}]'; x record; o2 uuid := gen_random_uuid(); u2 uuid := gen_random_uuid(); mv uuid := gen_random_uuid(); th uuid := gen_random_uuid(); mm uuid := gen_random_uuid(); pl text;
begin
  -- pure facts, on every database
  perform pg_temp.e291_ok(public.crm_total291(ln, 20) = 347.96 and public.crm_total291(ln, 0) = 289.97, 'the total is worked out to the penny'); n := n + 1;
  perform pg_temp.e291_ok(public.crm_total291('[{"what":"x","qty":"1e9","price":"1"}]', 0) is null and public.crm_total291('[]', 0) is null and public.crm_total291('[{"what":"x","qty":"1","price":"-5"}]', 0) is null and public.crm_total291('[{"what":"x","qty":"1","price":"NaN"}]', 0) is null, 'odd numbers have no total'); n := n + 1;
  perform pg_temp.e291_ok(public.crm_mail291(' A@B.Test ') = 'a@b.test' and public.crm_mail291('a@b.test' || chr(10) || 'Bcc: x@y.z') is null and public.crm_mail291('a@b') is null, 'an address is one clean address'); n := n + 1;
  perform pg_temp.e291_ok(public.crm_steps_ok291('[{"day":"1","subject":"a","body":"b"},{"day":"3","subject":"a","body":"b"}]') and not coalesce(public.crm_steps_ok291('[{"day":"3","subject":"a","body":"b"},{"day":"3","subject":"a","body":"b"}]'), false) and not coalesce(public.crm_steps_ok291('[]'), false), 'the days of a sequence go forward'); n := n + 1;
  perform pg_temp.e291_ok(public.crm_test291('{"value":7,"tags":["vip"],"custom":{"size":"50"},"email":"a@acme.test"}', '{"field":"custom.size","op":"at_least","value":"20"}') and not public.crm_test291('{"value":"x"}', '{"field":"value","op":"at_least","value":"1"}') and public.crm_test291('{"email":"a@acme.test"}', '{"field":"domain","op":"is","value":"ACME.test"}'), 'a test reads the right field'); n := n + 1;
  perform pg_temp.e291_ok((select count(*) from public.crm_drift291()) = 0, 'no wall and no right is open: ' || coalesce((select string_agg(what, '; ') from public.crm_drift291()), '')); n := n + 1;
  -- its own company, made here and gone at the end: the people and the papers of a real company are never touched
  begin
    o := gen_random_uuid(); u := gen_random_uuid(); me := 'owner291@example.test';
    begin
      insert into auth.users (id, email) values (u, me);
      insert into public.organisations (id, name, slug, domain, owner_id) values (o, 'Selftest 291', 'selftest-291-' || left(o::text, 8), 'example.test', u);
      insert into public.trial_accounts (user_id, plan) values (u, 'business_max');
      if not exists (select 1 from public.org_members where org_id = o and user_id = u) then insert into public.org_members (org_id, user_id, email, role, status) values (o, u, me, 'owner', 'active'); end if;
      update public.org_members set role = 'owner', email = me, status = 'active' where org_id = o and user_id = u;
    exception when others then raise exception 'E291 selftest: its own company could not be made (%)', sqlerrm; end;
    perform pg_temp.e291_ok(public.crm_may291(o, 'crm.support_ticketing_built_into_the_same_contact') and not public.crm_may291(o, 'enterprise.single_sign_on_saml_oidc_with_your'), 'the company has what its package has, and a line without a backend stays closed'); n := n + 1;
    insert into auth.users (id, email) values (u2, 'seller291@example.test'), (mv, 'viewer291@example.test');
    insert into public.org_members (org_id, user_id, email, role, status) values (o, u2, 'seller291@example.test', 'member', 'active');
    -- a read-only role exists only where the role list of the database has it (the live list is owner, admin, member)
    if exists (select 1 from pg_attribute a join pg_type t on t.oid = a.atttypid where a.attrelid = 'public.org_members'::regclass and a.attname = 'role' and (t.typtype <> 'e' or exists (select 1 from pg_enum v where v.enumtypid = t.oid and v.enumlabel = 'viewer'))) then
      insert into public.org_members (org_id, user_id, email, role, status) values (o, mv, 'viewer291@example.test', 'viewer', 'active'); end if;
    insert into public.crm_deals (org_id, title, contact_email, stage, value, currency, owner, probability, updated_at) values (o, 'Deal 291', e, 'new', 5000, 'GBP', me, 40, now() - interval '9 days') returning id into d;
    -- notes, calls, viewer, repeated notes
    r := public.crm_notes_sync291(u, jsonb_build_array(jsonb_build_object('client_id', 'offline-0001', 'email', e, 'body', 'Spoke today @seller291@example.test', 'written_at', now() - interval '2 hours'), jsonb_build_object('client_id', 'offline-0001', 'email', e, 'body', 'Spoke today')));
    perform pg_temp.e291_ok((r -> 'notes' -> 0 ->> 'ok')::boolean and (r -> 'notes' -> 1 ->> 'already')::boolean and (select count(*) from public.crm_notes291 where org_id = o and client_id = 'offline-0001') = 1, 'a note written offline and sent twice is kept once'); n := n + 1;
    perform pg_temp.e291_ok(exists (select 1 from public.crm_alerts291 where org_id = o and person = 'seller291@example.test' and kind = 'mention'), 'the mentioned person is told'); n := n + 1;
    if exists (select 1 from public.org_members where org_id = o and user_id = mv) then
      perform pg_temp.e291_is(public.crm_note_add291(mv, jsonb_build_object('client_id', 'viewer-0001', 'email', e, 'body', 'x')), 'viewer_only_reads', 'a viewer writes nothing'); n := n + 1;
    end if;
    perform pg_temp.e291_is(public.crm_note_add291(gen_random_uuid(), '{}'), 'no_workspace', 'a stranger gets nothing'); n := n + 1;
    r := public.crm_call_log291(u, jsonb_build_object('client_id', 'call-00001', 'email', e, 'deal_id', d, 'outcome', 'answered', 'minutes', '12', 'next_step', 'Send the quote')); perform pg_temp.e291_ok((r ->> 'ok')::boolean and (select next_step from public.crm_deals where id = d) = 'Send the quote', 'a call is kept and moves the next step'); n := n + 1;
    -- quote: two people, sending, changed text, signing, finished
    q := public.crm_quote_save291(u, jsonb_build_object('email', e, 'deal_id', d, 'title', 'Website', 'currency', 'GBP', 'tax_percent', '20', 'lines', ln, 'total', '1', 'valid_until', (current_date + 10)::text, 'renews_on', (current_date + 20)::text)) -> 'quote';
    perform pg_temp.e291_ok((q ->> 'total')::numeric = 347.96, 'a total sent by a browser is not read'); n := n + 1;
    r := public.crm_quote_save291(u2, jsonb_build_object('id', q ->> 'id', 'version', '1', 'email', e, 'title', 'Website two', 'currency', 'GBP', 'lines', ln, 'valid_until', (current_date + 10)::text, 'renews_on', (current_date + 20)::text)); perform pg_temp.e291_ok((r -> 'quote' ->> 'version')::int = 2, 'the second person writes on top of what he saw'); n := n + 1;
    perform pg_temp.e291_is(public.crm_quote_save291(u, jsonb_build_object('id', q ->> 'id', 'version', '1', 'email', e, 'title', 'Old', 'currency', 'GBP', 'lines', ln)), 'someone_changed_it', 'the first person does not overwrite in silence'); n := n + 1;
    perform pg_temp.e291_is(public.crm_quote_send291(u, (q ->> 'id')::uuid, 1), 'someone_changed_it', 'an old version is not sent'); n := n + 1;
    perform pg_temp.e291_ok((public.crm_quote_send291(u, (q ->> 'id')::uuid, 2) ->> 'ok')::boolean, 'the quote is sent'); n := n + 1;
    select link into tk from public.crm_outbox291 where org_id = o and kind = 'quote' and ref = (q ->> 'id')::uuid; perform pg_temp.e291_ok(tk ~ '^[0-9a-f]{64}$' and not exists (select 1 from public.crm_portal291 where token256 = tk), 'only the hash of a link is kept beside the customer'); n := n + 1;
    r := public.crm_portal_open291(tk); h := r -> 'quotes' -> 0 ->> 'text256'; perform pg_temp.e291_ok(r -> 'quotes' -> 0 ->> 'state' = 'viewed' and not r::text ~ 'owner', 'the customer sees his quote and nothing of our side'); n := n + 1;
    perform pg_temp.e291_is(public.crm_portal_open291(repeat('a', 64)), 'link_ended', 'a guessed link opens nothing'); n := n + 1;
    perform pg_temp.e291_is(public.crm_quote_sign291(tk, (q ->> 'id')::uuid, true, 'Ada Client', repeat('0', 64)), 'the_quote_changed', 'another text is not signed'); n := n + 1;
    perform pg_temp.e291_is(public.crm_quote_sign291(tk, (q ->> 'id')::uuid, true, ' ', h), 'name_needed', 'a signature has a name'); n := n + 1;
    r := public.crm_quote_sign291(tk, (q ->> 'id')::uuid, true, 'Ada Client', h); perform pg_temp.e291_ok((r ->> 'ok')::boolean and r ->> 'text256' = h and length(r ->> 'text512') = 128, 'the exact text is signed'); n := n + 1;
    perform pg_temp.e291_is(public.crm_quote_sign291(tk, (q ->> 'id')::uuid, false, '', h), 'already_signed', 'a signed quote is not declined'); n := n + 1;
    perform pg_temp.e291_no(format('update public.crm_quotes291 set total = 1 where id = %L', q ->> 'id'), 'a change of a signed quote'); perform pg_temp.e291_no(format('delete from public.crm_quotes291 where id = %L', q ->> 'id'), 'removing a signed quote'); n := n + 2;
    -- invoice: from the signed quote, half paid, too much, repeated once, paid
    r := public.crm_invoice_save291(u, jsonb_build_object('quote_id', q ->> 'id', 'due_on', (current_date + 14)::text, 'repeats', 'month', 'pay_words', 'Bank words')); iid := r -> 'invoice' ->> 'id'; perform pg_temp.e291_ok((r -> 'invoice' ->> 'total')::numeric = 289.97, 'the invoice carries the signed amount'); n := n + 1;
    perform pg_temp.e291_is(public.crm_invoice_paid291(u, jsonb_build_object('id', iid, 'client_id', 'pay-00001')), 'not_waiting_for_money', 'a draft takes no money'); n := n + 1;
    perform public.crm_invoice_send291(u, iid::uuid); perform pg_temp.e291_no(format('update public.crm_invoices291 set total = 1 where id = %L', iid), 'another amount on a sent invoice'); n := n + 1;
    perform public.crm_invoice_paid291(u, jsonb_build_object('id', iid, 'client_id', 'pay-00001', 'amount', '100')); r := public.crm_invoice_paid291(u, jsonb_build_object('id', iid, 'client_id', 'pay-00001', 'amount', '100')); perform pg_temp.e291_ok((r ->> 'already')::boolean and (r -> 'invoice' ->> 'left')::numeric = 189.97, 'a payment sent twice counts once'); n := n + 1;
    perform pg_temp.e291_is(public.crm_invoice_paid291(u, jsonb_build_object('id', iid, 'client_id', 'pay-00002', 'amount', '500')), 'amount_not_possible', 'more than the rest is not written'); n := n + 1;
    r := public.crm_invoice_paid291(u, jsonb_build_object('id', iid, 'client_id', 'pay-00003')); perform pg_temp.e291_ok(r -> 'invoice' ->> 'state' = 'paid', 'the rest closes it'); n := n + 1;
    perform pg_temp.e291_no('update public.crm_payments291 set amount = 1', 'a change of a payment'); n := n + 1;
    update public.crm_invoices291 set next_on = current_date where id = iid::uuid;
    -- groups, turns, rules, waiting times
    r := public.crm_groups_save291(u, jsonb_build_object('name', 'Sales 291', 'people', jsonb_build_array(me, 'seller291@example.test'))); gid := (r ->> 'id')::uuid; perform pg_temp.e291_ok(public.crm_assign_next291(u, gid, d, null) ->> 'owner' <> public.crm_assign_next291(u, gid, d, null) ->> 'owner', 'two turns are two people'); n := n + 1;
    perform pg_temp.e291_ok((select count(*) = 1 and bool_and(gg ->> 'next' = any (array(select jsonb_array_elements_text(gg -> 'people')))) from jsonb_array_elements(public.crm_groups_list291(u) -> 'groups') gg where gg ->> 'id' = gid::text), 'the list of teams names the team and who is next');
    perform pg_temp.e291_is(public.crm_groups_save291(u, '{"name":"x","people":["stranger@example.test"]}'), 'person_not_in_company', 'a stranger gets no turn'); perform pg_temp.e291_is(public.crm_groups_save291(u2, '{"name":"x","people":["a@b.test"]}'), 'managers_only', 'a member makes no group'); n := n + 2;
    r := public.crm_sequence_save291(u, jsonb_build_object('name', 'Follow 291', 'start_page', '/pricing', 'steps', '[{"day":"0","subject":"Hello {{name}}","body":"One"},{"day":"3","subject":"Again","body":"Two"}]'::jsonb)); sq := (r ->> 'id')::uuid;
    perform pg_temp.e291_is(public.crm_sequence_save291(u, '{"name":"Bad page","start_page":"/a b","steps":[{"day":"0","subject":"s","body":"b"}]}'), 'page_not_understood', 'a page with a space is refused');
    perform pg_temp.e291_ok((public.crm_sequence_save291(u, '{"name":"Real page 291","start_page":"/price_list-v2.html","steps":[{"day":"0","subject":"s","body":"b"}]}') ->> 'ok')::boolean, 'a real page address with dots and underscores is taken');
    r := public.crm_sequence_enroll291(u, sq, array[e, 'seller291@example.test', 'no'], d); perform pg_temp.e291_ok(r -> 'people' ->> e = 'added' and r -> 'people' ->> 'seller291@example.test' = 'not_a_customer_address' and r -> 'people' ->> 'no' = 'not_an_address', 'only customers enter a sequence'); n := n + 1;
    update public.crm_deals set updated_at = now() - interval '9 days', value = 5000 where id = d;
    r := public.crm_rule_save291(u, jsonb_build_object('name', 'Idle 291', 'when', '{"kind":"deal_idle","days":"7"}'::jsonb, 'if', '[{"field":"value","op":"at_least","value":"1000"}]'::jsonb, 'then', '[{"do":"tell_manager"},{"do":"task","title":"Call"},{"do":"mail_manager"}]'::jsonb)); perform pg_temp.e291_ok((r ->> 'ok')::boolean, 'a rule is kept: ' || r::text); n := n + 1;
    perform pg_temp.e291_is(public.crm_rule_save291(u, '{"name":"Bad","when":{"kind":"deal_idle","days":"0"},"then":[{"do":"tell_manager"}]}'), 'rule_not_understood', 'a rule nobody understands'); perform pg_temp.e291_is(public.crm_rule_save291(u, '{"name":"Bad","when":{"kind":"lead_new"},"then":[{"do":"drop table"}]}'), 'rule_not_understood', 'an unknown action'); n := n + 2;
    perform public.crm_sla_save291(u, 'ticket', 4, 1); r := public.crm_tick291(); perform pg_temp.e291_ok((r ->> 'rules')::int >= 1 and (r ->> 'mails')::int >= 1 and (r ->> 'invoices')::int >= 1 and (r ->> 'skipped')::int = 0, 'the clock runs rules, sequences and invoices: ' || r::text); n := n + 1;
    perform pg_temp.e291_ok(exists (select 1 from public.crm_alerts291 where org_id = o and person = me and kind = 'rule') and exists (select 1 from public.work_tasks where org_id = o and source_deal_id = d and status = 'todo'), 'the manager is told and a task stands'); r := public.crm_tick291(); perform pg_temp.e291_ok((r ->> 'rules')::int = 0 and (r ->> 'invoices')::int = 0, 'the same happening fires once: ' || r::text); n := n + 2;
    -- stop, permission, visits
    select stop_token into tk from public.crm_outbox291 where org_id = o and kind = 'sequence' and rcpt = e limit 1; perform public.crm_stop291(tk); perform pg_temp.e291_ok((select state from public.crm_sequence_people291 where sequence_id = sq and email = e) = 'stopped' and (select state from public.crm_outbox291 where org_id = o and kind = 'sequence' and rcpt = e limit 1) = 'dropped', 'one click ends everything'); n := n + 1;
    perform pg_temp.e291_is(public.crm_consent_set291(u, e, 'marketing', true, 'he said yes'), 'the_person_said_no', 'nobody turns a no into a yes'); n := n + 1;
    perform pg_temp.e291_is(public.crm_visit291(tk, '/pricing'), 'nothing_was_stored', 'a visit without a yes is not stored'); n := n + 1;
    perform public.crm_consent_set291(u, 'visitor291@example.test', 'visits', true, 'form on the website'); select token into tk from public.crm_consents291 where org_id = o and email = 'visitor291@example.test' and kind = 'visits'; r := public.crm_visit291(tk, '/pricing?x=1'); perform pg_temp.e291_ok((r ->> 'started')::int = 1 and (select page from public.crm_visits291 where org_id = o limit 1) = '/pricing', 'with a yes the price page starts the sequence and the query is cut'); n := n + 1;
    -- segments, campaigns, scoring, reports
    insert into public.crm_leads (org_id, email, display_name, company, source, owner, state) values (o, 'lead291@acme291.test', 'Lea', 'Acme', 'form', me, 'new');
    r := public.crm_segment_save291(u, null, 'Acme 291', '{"match":"all","tests":[{"field":"domain","op":"is","value":"acme291.test"}]}'); sg := (r ->> 'id')::uuid; perform pg_temp.e291_ok((r ->> 'people')::int = 1, 'the rule finds the person'); perform pg_temp.e291_is(public.crm_segment_save291(u, null, 'x', '{"tests":[{"field":"password","op":"is","value":"x"}]}'), 'rule_not_understood', 'an unknown field'); n := n + 2;
    r := public.crm_campaign_save291(u, jsonb_build_object('name', 'News 291', 'segment_id', sg, 'subject', 'Hi {{name}}', 'body', 'For {{company}}')); perform pg_temp.e291_is(public.crm_campaign_start291(u, (r ->> 'id')::uuid, 500), 'the_number_changed', 'a surprise number does not send'); r := public.crm_campaign_start291(u, (r ->> 'id')::uuid, 1); perform pg_temp.e291_ok((r ->> 'people')::int = 1 and exists (select 1 from public.crm_outbox291 where org_id = o and kind = 'campaign' and subject = 'Hi Lea' and body = 'For Acme' and stop_token is not null), 'the campaign is filled and carries a stop'); n := n + 2;
    perform public.crm_score_save291(u, '[{"field":"source","op":"is","value":"form","points":"30"},{"field":"company","op":"empty","points":"-10"}]'); perform pg_temp.e291_ok((select score from public.crm_leads where org_id = o and email = 'lead291@acme291.test') = 30, 'the points stand on the lead'); n := n + 1;
    r := public.crm_report_save291(u, jsonb_build_object('name', 'Monday 291', 'def', '{"what":"invoices","group":"owner","measure":"value","days":"30"}'::jsonb, 'monday_to', jsonb_build_array(me), 'tz', 'Europe/London')); perform pg_temp.e291_ok((r ->> 'ok')::boolean and public.crm_reports_due291('2027-01-04 08:30+00') >= 1 and public.crm_reports_due291('2027-01-04 09:30+00') = 0 and public.crm_reports_due291('2027-01-05 09:30+00') = 0, 'the Monday mail comes once'); n := n + 1;
    perform pg_temp.e291_is(public.crm_report_save291(u, '{"name":"y","def":{"what":"org_members","group":"owner","measure":"count","days":"30"}}'), 'report_not_understood', 'a report over another table'); perform pg_temp.e291_is(public.crm_report_save291(u, '{"name":"y","def":{"what":"leads","group":"owner","measure":"count","days":"30"},"monday_to":["stranger@example.test"]}'), 'person_not_in_company', 'numbers for a stranger'); n := n + 2;
    perform pg_temp.e291_ok((public.crm_sales291(u, 90) ->> 'ok')::boolean and (public.crm_forecast291(u) ->> 'ok')::boolean and jsonb_array_length(public.crm_leaders291(u, 30) -> 'people') >= 1 and (public.crm_hygiene291(u) ->> 'score')::int between 0 and 100 and jsonb_array_length(public.crm_renewals291(u, 60) -> 'renewals') = 1, 'the numbers answer'); n := n + 1;
    -- a lead from a mail, the shared inbox, one owner
    insert into public.mail_threads (id, org_id, subject, from_address, folder, mailbox_address, last_message_at) values (th, o, 'Price please', 'buyer291@example.test', 'inbox', 'sales291@example.test', now()); insert into public.mail_messages (id, org_id, thread_id, direction, from_address, from_name, subject, body_text, sent_at) values (mm, o, th, 'in', 'buyer291@example.test', 'Bo Buyer', 'Price please', 'secret words 291', now());
    insert into public.mail_accounts (id, org_id, address) values (gen_random_uuid(), o, 'sales291@example.test');
    r := public.crm_lead_from_mail291(u, th); perform pg_temp.e291_ok((r ->> 'ok')::boolean and (public.crm_lead_from_mail291(u, th) ->> 'already')::boolean, 'a mail becomes one lead'); n := n + 1;
    perform pg_temp.e291_is(public.crm_inbox_set291(u, me, null), case when exists (select 1 from public.mail_accounts where org_id = o and lower(address) = me) then 'that_is_the_mailbox_of_a_person' else 'address_not_in_company' end, 'the mailbox of a person is never shared'); perform public.crm_inbox_set291(u, 'sales291@example.test', null); n := n + 1;
    r := public.crm_inbox_assign291(u, th, 'seller291@example.test', 0); perform pg_temp.e291_ok((r ->> 'version')::int = 1, 'one owner'); perform pg_temp.e291_is(public.crm_inbox_assign291(u2, th, me, 0), 'someone_was_faster', 'two people at once: the second is told'); n := n + 2;
    r := public.crm_timeline291(u, e, null, null, 100); perform pg_temp.e291_ok((select count(distinct v ->> 'kind') from jsonb_array_elements(r -> 'timeline') v) >= 5, 'one timeline with note, call, quote, invoice, deal: ' || left(r::text, 200)); perform pg_temp.e291_ok(not (public.crm_timeline291(u, 'buyer291@example.test', array['mail'], null, 10) || public.crm_inbox_list291(u, null))::text ~ 'secret words', 'the text of a mail is never shown'); perform pg_temp.e291_is(public.crm_timeline291(u, e, array['password'], null, 1), 'unknown_kind', 'an unknown kind'); n := n + 3;
    -- cases and the customer page, inside notes stay inside
    r := public.crm_portal_link291(u, e, false, '{"title":"Terms","body":"Text"}'); select link into tk from public.crm_outbox291 where org_id = o and kind = 'portal' order by created_at desc limit 1; r := public.crm_portal_ticket291(tk, null, 'Help', 'It is broken'); tid := (r ->> 'id')::uuid;
    perform public.crm_ticket_save291(u2, jsonb_build_object('id', tid, 'body', 'inside only 291', 'inside', true)); perform pg_temp.e291_ok((select first_answer_at from public.crm_tickets291 where id = tid) is null and not public.crm_portal_open291(tk)::text ~ 'inside only', 'an inside note stays inside and does not stop the clock'); perform public.crm_ticket_save291(u2, jsonb_build_object('id', tid, 'body', 'We look at it')); perform pg_temp.e291_ok((select first_answer_at from public.crm_tickets291 where id = tid) is not null and public.crm_portal_open291(tk)::text ~ 'We look at it' and public.crm_portal_open291(tk)::text ~ 'Terms', 'the answer and the document reach the customer'); n := n + 2;
    perform public.crm_portal_link291(u, e, true, null); perform pg_temp.e291_is(public.crm_portal_open291(tk), 'link_ended', 'a stopped link is dead at once'); n := n + 1;
    perform pg_temp.e291_ok(jsonb_array_length(public.crm_looks_of291(u, 'contact', e) -> 'looks') >= 1, 'who looked is written'); perform pg_temp.e291_is(public.crm_looks_of291(u2, null, null), 'managers_only', 'a member does not see who looked'); n := n + 2;
    -- another company sees nothing
    insert into auth.users (id, email) values (mm, 'other291@example.test'); insert into public.organisations (id, name, slug, domain, owner_id) values (o2, 'Other 291', 'other-291-' || left(o2::text, 8), 'other291.test', mm); insert into public.trial_accounts (user_id, plan) values (mm, 'business_max');
    if not exists (select 1 from public.org_members where org_id = o2 and user_id = mm) then insert into public.org_members (org_id, user_id, email, role, status) values (o2, mm, 'other291@example.test', 'owner', 'active'); end if;
    perform pg_temp.e291_ok(public.crm_quotes_list291(mm, (q ->> 'id')::uuid) -> 'quotes' = '[]' and public.crm_invoices_list291(mm, iid::uuid) -> 'invoices' = '[]' and public.crm_tickets_list291(mm, tid) -> 'lines' = '[]' and public.crm_timeline291(mm, e, null, null, 50) -> 'timeline' = '[]', 'another company with the same package sees nothing of the first one');
    perform pg_temp.e291_is(public.crm_invoice_void291(mm, iid::uuid, true), 'not_found', 'another company stops no invoice'); perform pg_temp.e291_is(public.crm_ticket_save291(mm, jsonb_build_object('id', tid, 'state', 'closed')), 'not_found', 'another company closes no case'); perform pg_temp.e291_is(public.crm_note_add291(mm, jsonb_build_object('client_id', 'other-0001', 'deal_id', d, 'body', 'x')), 'deal_not_found', 'another company writes on no deal'); n := n + 4;
    -- the queue: no mailbox no mail, a lease, a wiped link
    insert into public.crm_outbox291 (org_id, kind, sender, rcpt, subject, body, once_key) values (o, 'rule', 'seller291@example.test', e, 'no box', 'x', 'nobox291');
    insert into public.mail_accounts (id, org_id, address) values (gen_random_uuid(), o, me);
    r := public.crm_out_take291(100); perform pg_temp.e291_ok((select state from public.crm_outbox291 where org_id = o and once_key = 'nobox291') = 'failed', 'a sender without a mailbox sends nothing'); n := n + 1; perform pg_temp.e291_ok(jsonb_array_length(r) >= 3 and jsonb_array_length(public.crm_out_take291(100)) = 0, 'two workers never send one mail'); n := n + 1;
    select * into x from public.crm_outbox291 where org_id = o and kind = 'quote' limit 1; perform public.crm_out_done291(x.id, true, null); perform pg_temp.e291_ok((select link from public.crm_outbox291 where id = x.id) is null, 'the link is wiped when the mail has left'); n := n + 1;
    perform pg_temp.e291_ok((public.crm_verify291(o) ->> 'ok')::boolean and (public.crm_verify291(o) ->> 'lines')::int >= 8, 'the record verifies'); perform pg_temp.e291_no('update public.crm_sales_log291 set actor = ''x''', 'a change of the record'); perform pg_temp.e291_no('truncate public.crm_notes291', 'emptying a table'); n := n + 3;
    perform pg_temp.e291_ok((public.crm_census291() ->> 'signed_text_changed')::int = 0 and (public.crm_census291() ->> 'broken_records')::int = 0, 'the census finds nothing broken'); n := n + 1;
    raise exception 'rolled back' using errcode = 'P0E9C';
  exception when sqlstate 'P0E9C' then raise warning 'E291 selftest passed (% facts and refusals with a real company, ROLLBACK)', n;
  end;
end $s$
$s0170$;
      if ax_done < 170 then ax_done := 170; end if;
    end if;
  end if;
  -- step 171 of 173
  if not ax_stop and (ax_done < 171) then
    if ax_done < 171 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0171$-- 31) THE GUARD IS ARMED (ENABLE ALWAYS) AND THE INSTALL LINE ON THE E225 LEDGER (once per body) ---------------------------------------------------------------------------------------------------------------------------------------------
do $e$ begin
  if not exists (select 1 from pg_event_trigger where evtname = 'crm_ddl291') then create event trigger crm_ddl291 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'CREATE TRIGGER', 'ALTER TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION', 'CREATE RULE') execute function public.crm_ddl_guard291(); end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'crm_drop291') then create event trigger crm_drop291 on sql_drop execute function public.crm_drop_guard291(); end if;
  alter event trigger crm_ddl291 enable always; alter event trigger crm_drop291 enable always;
exception when insufficient_privilege then raise notice 'E291: the guard needs the database owner role; the CHECK file shows it'; end $e$
$s0171$;
      if ax_done < 171 then ax_done := 171; end if;
    end if;
  end if;
  -- step 172 of 173
  if not ax_stop and (ax_done < 172) then
    if ax_done < 172 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0172$do $inst$
declare src text; h256 text;
begin
  select string_agg(p.proname || E'\n' || p.prosrc, E'\n' order by p.proname, p.oid::regprocedure::text) into src from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^crm_.*291$';
  h256 := encode(sha256(convert_to(src, 'UTF8')), 'hex');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'crm.install' and l.payload ->> 'doors256' = h256) then
    perform public.org_ledger_append225('crm.install', 'E291', jsonb_build_object('file', 'E291_crm_sales_engine.sql', 'doors256', h256, 'doors512', encode(sha512(convert_to(src, 'UTF8')), 'hex'), 'doors', cardinality(public.crm_doors291()), 'tables', cardinality(public.crm_tables291()))); end if;
end $inst$
$s0172$;
      if ax_done < 172 then ax_done := 172; end if;
    end if;
  end if;
  -- step 173 of 173 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 173 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0173$do $sw$ begin perform set_config('anexo.e291_install', 'off', false); end $sw$
$s0173$;
      if ax_done < 173 then ax_done := 173; end if;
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
    execute $t0173$do $sw$ begin perform set_config('anexo.e291_install', 'off', false); end $sw$
$t0173$;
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
$one_e291$;
select case when j.note like 'STARTED%' or j.note = 'running' then 'E291 STARTED: the database is now running it by itself (step ' || coalesce(s.step, 0) || ' of 173). Do not press Run again. To see it: select j.name, s.step, s.total, j.note from public.sql_install_jobs j left join public.sql_install_steps s using (name);'
            when j.note like 'STOPPED%' then 'E291 ' || j.note
            when s.step >= s.total then 'E291 COMPLETE: all ' || s.total || ' steps are installed'
            else 'E291 NOT FINISHED YET: step ' || coalesce(s.step, 0) || ' of 173 is done. Run this same file again, as often as needed, until it says COMPLETE' end as result
  from (select 'E291'::text as name) n left join public.sql_install_steps s using (name) left join public.sql_install_jobs j using (name);
