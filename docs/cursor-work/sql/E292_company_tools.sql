
-- E292 COMPANY TOOLS: OFFICE NETWORKS, SEALED FIELDS, WHERE THE DATA IS, API KEYS, EVENT CALLS, OWN LOGO, SEVERAL COMPANIES, UPTIME, LEGAL HOLD, KEEPING TIME PER FOLDER, AND THE EVERYDAY LINES OF THE CRM (awam, phase AW-COMPANY-TOOLS, order row 3c.3)
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/TENANT-IDENTITY-CONSENT-DECISION-24NOV.md read line by line: consent appears here only as the name
--   of an event kind a company may send to its own address (a contact said yes or no to mail); no case, company or support grant is resolved here.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E292.sql
-- HIS WORD 29 Dec 2026 10:18: "AUDIT KERO ... EK EK WORD KO CODES SE MATCH KERO ... EK BHI KAAM HO SEEDHA AUTO FIX KERO. SARAY SQL KO JODO". Rows 26 to 29 of his CRM list and the package lines that had no backend.
-- PACKAGES: what a company has is asked from SQL E290 at every call (crm_in291); no package name is written in a door.
-- SCHEMA-FIRST: read before writing: org_members, organisations, org_domains, org_audit_chain, account_profiles, crm_deals, crm_leads, crm_forms, crm_pipelines, crm_field_defs, contacts, contact_tags, mail_threads (subject only), work_tasks.
-- E-SERIES-READ: E92 (pipelines, fields, forms), E224 (org_audit_chain), E225 (install line), E236 (company context), E238 (package), E271 (keeping time moves to Trash, never deletes), E290 (packages as data), E291 (sales tables, tests, mail queue, alerts).
-- ADVANCE-RESEARCH: [AW-COMPANY-TOOLS] applied from Rule 52 reading: API keys kept only as a hash with an end date (OWASP), event calls signed with HMAC over time and body so an old call can not be sent again, sealed values bound to company, person and field (AES-256-GCM associated data).
-- RUN-RESEARCH 30 Dec 2026 [AW-SQL-ONE-RUN] web search applied: Supabase KB (pg_cron: NOTICE lines can stall the scheduler, so a scheduled run is silent); Supabase docs Timeouts (the dashboard waits one minute, so the database runs the file itself with pg_cron); Supabase docs Row Level Security checked on E290 to E292 (functions, tables, policies, views).
-- NOT IN THIS FILE, HIS WORD NEEDED: sign-in with a company's own identity provider (against the passkey rule E269), open and click tracking in mails, online payment (against his bank decision).
-- MAIL CONTENT: no door here reads the text of a mail. Search looks at the subject line only.
-- Idempotent: safe to run twice.
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
-- TIME: the block below is one long statement, so the time limit of the session is lifted before it starts; a wait for a lock stays limited.
set statement_timeout = 0;
set lock_timeout = '60s';
set idle_in_transaction_session_timeout = '120s';
-- RESUMABLE (30 Dec 2026): the Supabase SQL editor waits one minute for a query. Run from there, this file works for 40 seconds, keeps what
-- is done and stops; run the SAME file again and it goes on from that step, until the result line says COMPLETE. The server line runs it whole.
do $one_e292$
-- E292 INSTALL RUN: this line stays inside the block, so a run that is working can be recognised by its text.
declare
  ax_name text := 'E292';
  ax_body text := '33265ba1279a61d6';
  ax_total int := 93;
  ax_done int := 0;
  ax_t0 timestamptz := clock_timestamp();
  ax_budget interval;
  ax_stop boolean := false;
  ax_tabs oid[];
  ax_fns oid[];
  ax_r record;
  ax_l text;
  ax_who text;
  ax_job text := 'anexo_e292';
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
        raise exception '%', 'E292 was not started: an earlier SQL run is still open (sessions ' || array_to_string(lost, ', ') || ') and this role may not end it. Run the sql-stuck line with MODE=end, then run again; nothing was changed';
      end;
      while w < 20 and exists (select 1 from pg_stat_activity where pid = any(lost)) loop perform pg_sleep(0.5); w := w + 1; end loop;
      raise notice 'E292: ended a lost earlier run (sessions %)', array_to_string(lost, ', ');
    end if;
  end;
  -- ONE RUN AT A TIME: a run that is really still working keeps going; this run stops at once and names it.
  if not pg_try_advisory_xact_lock(hashtextextended('one_awam_sql', 0))
     or (not ax_cron and (exists (select 1 from pg_stat_activity where datname = current_database() and pid <> pg_backend_pid()
                and state in ('active', 'idle in transaction') and query like '%-- E' || '___ %')
     or exists (select 1 from pg_locks l join pg_stat_activity a on a.pid = l.pid where l.pid <> pg_backend_pid() and l.granted
                and l.locktype = 'relation' and l.mode = 'AccessExclusiveLock' and l.database = (select oid from pg_database where datname = current_database())
                ))) then
    raise exception '%', 'E292 was not started: an earlier SQL run is still working in the database (' || coalesce((select format('session %s, %s, %s minutes', a.pid, a.state, (extract(epoch from now() - coalesce(a.xact_start, a.query_start)) / 60)::int)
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
  -- step 1 of 93 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 1 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0001$do $sw$ begin perform set_config('anexo.e292_install', 'on', false); perform set_config('client_min_messages', 'warning', false); end $sw$
$s0001$;
      if ax_done < 1 then ax_done := 1; end if;
    end if;
  end if;
  -- step 2 of 93 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 2 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0002$create or replace function pg_temp.e292_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 30 then
        raise exception 'E292 step refused: % -- because: % (sqlstate %)', left(p, 160), sqlerrm, sqlstate using errcode = sqlstate;
      end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$
$s0002$;
      if ax_done < 2 then ax_done := 2; end if;
    end if;
  end if;
  -- step 3 of 93
  if not ax_stop and (ax_done < 3) then
    if ax_done < 3 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0003$do $pre$ declare t text; begin
  if to_regclass('public.package_features290') is null then raise exception 'E292 comes last: E290 is not installed yet. Run E290, then E291, then E292; nothing was changed'; end if;
  if to_regclass('public.crm_outbox291') is null then raise exception 'E292 comes after E291: E291 is not installed yet. Run E291, then E292; nothing was changed'; end if;

  foreach t in array array['public.crm_deals', 'public.crm_leads', 'public.crm_forms', 'public.crm_pipelines', 'public.crm_field_defs', 'public.contacts', 'public.mail_threads', 'public.org_domains', 'public.org_audit_chain', 'public.account_profiles', 'public.crm_outbox291', 'public.crm_groups291', 'public.package_features290'] loop
    if to_regclass(t) is null then raise exception 'E292: % is missing; nothing was changed (run the older SQL first)', t; end if; end loop;
  foreach t in array array['public.crm_in291(uuid,text,boolean)', 'public.crm_test291(jsonb,jsonb)', 'public.crm_group_next291(uuid,uuid)', 'public.crm_look291(uuid,text,text,text)', 'public.org_ledger_append225(text,text,jsonb)'] loop
    if to_regprocedure(t) is null then raise exception 'E292: the function % is missing; nothing was changed (run the older SQL first)', t; end if; end loop;
end $pre$
$s0003$;
      if ax_done < 3 then ax_done := 3; end if;
    end if;
  end if;
  -- step 4 of 93
  if not ax_stop and (ax_done < 4) then
    if ax_done < 4 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0004$-- 1) TABLES -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.org_networks292 (org_id uuid not null, net cidr not null check (masklen(net) >= case family(net) when 4 then 8 else 24 end), name text not null check (length(btrim(name)) between 1 and 80), by_who text not null, at timestamptz not null default now(), primary key (org_id, net))
$s0004$;
      if ax_done < 4 then ax_done := 4; end if;
    end if;
  end if;
  -- step 5 of 93
  if not ax_stop and (ax_done < 5) then
    if ax_done < 5 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0005$create table if not exists public.org_data_place292 (part text primary key check (part ~ '^[a-z_]{3,30}$'), words text not null, place text not null, country text not null, at timestamptz not null default now())
$s0005$;
      if ax_done < 5 then ax_done := 5; end if;
    end if;
  end if;
  -- step 6 of 93
  if not ax_stop and (ax_done < 6) then
    if ax_done < 6 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0006$create table if not exists public.org_api_keys292 (id uuid primary key default gen_random_uuid(), org_id uuid not null, name text not null check (length(btrim(name)) between 1 and 80), key256 text not null unique check (key256 ~ '^[0-9a-f]{64}$'), tail text not null check (tail ~ '^[A-Za-z0-9]{4}$'),
  by_who text not null, made_at timestamptz not null default now(), ends_at timestamptz not null, stopped_at timestamptz, last_at timestamptz, reads bigint not null default 0, minute timestamptz, in_minute int not null default 0)
$s0006$;
      if ax_done < 6 then ax_done := 6; end if;
    end if;
  end if;
  -- step 7 of 93
  if not ax_stop and (ax_done < 7) then
    if ax_done < 7 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0007$create table if not exists public.org_event_targets292 (id uuid primary key default gen_random_uuid(), org_id uuid not null, url text not null check (url ~ '^https://[a-z0-9.-]+(/[A-Za-z0-9._~/?=&%-]*)?$' and length(url) <= 500), kinds text[] not null check (cardinality(kinds) between 1 and 20),
  sealed text not null check (length(sealed) between 40 and 400), is_on boolean not null default true, last_sales bigint not null default 0, last_audit bigint not null default 0, fails int not null default 0, by_who text not null, at timestamptz not null default now(), unique (org_id, url))
$s0007$;
      if ax_done < 7 then ax_done := 7; end if;
    end if;
  end if;
  -- step 8 of 93
  if not ax_stop and (ax_done < 8) then
    if ax_done < 8 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0008$create table if not exists public.org_event_out292 (id uuid primary key default gen_random_uuid(), org_id uuid not null, target_id uuid not null references public.org_event_targets292 (id) on delete cascade, kind text not null, body jsonb not null, once_key text not null, state text not null default 'queued' check (state in ('queued', 'sending', 'sent', 'failed')),
  tries int not null default 0, next_at timestamptz not null default now(), lease_until timestamptz, last_error text, at timestamptz not null default now(), unique (target_id, once_key))
$s0008$;
      if ax_done < 8 then ax_done := 8; end if;
    end if;
  end if;
  -- step 9 of 93
  if not ax_stop and (ax_done < 9) then
    if ax_done < 9 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0009$create table if not exists public.org_brand292 (org_id uuid primary key, name text not null default '' check (length(name) <= 80), colour text not null default '#1b2f66' check (colour ~ '^#[0-9a-f]{6}$'), logo text check (logo is null or (logo ~ '^data:image/(png|webp|jpeg);base64,[A-Za-z0-9+/]+={0,2}$' and length(logo) <= 200000)), by_who text not null, at timestamptz not null default now())
$s0009$;
      if ax_done < 9 then ax_done := 9; end if;
    end if;
  end if;
  -- step 10 of 93
  if not ax_stop and (ax_done < 10) then
    if ax_done < 10 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0010$create table if not exists public.org_groups292 (owner uuid not null, org_id uuid not null, name text not null check (length(btrim(name)) between 1 and 80), at timestamptz not null default now(), primary key (owner, org_id))
$s0010$;
      if ax_done < 10 then ax_done := 10; end if;
    end if;
  end if;
  -- step 11 of 93
  if not ax_stop and (ax_done < 11) then
    if ax_done < 11 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0011$create table if not exists public.org_uptime292 (part text not null check (part in ('engine', 'database', 'mail')), day date not null, seen bit(1440) not null default repeat('0', 1440)::bit(1440), primary key (part, day))
$s0011$;
      if ax_done < 11 then ax_done := 11; end if;
    end if;
  end if;
  -- step 12 of 93
  if not ax_stop and (ax_done < 12) then
    if ax_done < 12 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0012$create table if not exists public.crm_sealed292 (org_id uuid not null, email text not null, field text not null check (field ~ '^[a-z][a-z0-9_]{0,29}$'), sealed text not null check (length(sealed) between 40 and 8000), by_who text not null, at timestamptz not null default now(), primary key (org_id, email, field))
$s0012$;
      if ax_done < 12 then ax_done := 12; end if;
    end if;
  end if;
  -- step 13 of 93
  if not ax_stop and (ax_done < 13) then
    if ax_done < 13 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0013$create table if not exists public.org_holds292 (id uuid primary key default gen_random_uuid(), org_id uuid not null, email text, reason text not null check (length(btrim(reason)) between 5 and 500), by_who text not null, at timestamptz not null default now(), ended_at timestamptz, ended_by text, ended_why text)
$s0013$;
      if ax_done < 13 then ax_done := 13; end if;
    end if;
  end if;
  -- step 14 of 93
  if not ax_stop and (ax_done < 14) then
    if ax_done < 14 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0014$create table if not exists public.org_keep292 (org_id uuid not null, mailbox text not null default '*', folder text not null check (folder in ('inbox', 'archive', 'sent', '*')), days int not null check (days between 30 and 3650), by_who text not null, at timestamptz not null default now(), primary key (org_id, mailbox, folder))
$s0014$;
      if ax_done < 14 then ax_done := 14; end if;
    end if;
  end if;
  -- step 15 of 93
  if not ax_stop and (ax_done < 15) then
    if ax_done < 15 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0015$create table if not exists public.crm_views292 (id uuid primary key default gen_random_uuid(), org_id uuid not null, who text not null, name text not null check (length(btrim(name)) between 1 and 80), tests jsonb not null, sort text not null default 'updated' check (sort in ('updated', 'value', 'title', 'next')), shared boolean not null default false, at timestamptz not null default now(), unique (org_id, who, name))
$s0015$;
      if ax_done < 15 then ax_done := 15; end if;
    end if;
  end if;
  -- step 16 of 93
  if not ax_stop and (ax_done < 16) then
    if ax_done < 16 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0016$create table if not exists public.crm_reminders292 (id uuid primary key default gen_random_uuid(), org_id uuid not null, who text not null, email text, deal_id uuid, words text not null check (length(btrim(words)) between 1 and 300), due_at timestamptz not null, done_at timestamptz, told_at timestamptz, at timestamptz not null default now(), check (email is not null or deal_id is not null))
$s0016$;
      if ax_done < 16 then ax_done := 16; end if;
    end if;
  end if;
  -- step 17 of 93
  if not ax_stop and (ax_done < 17) then
    if ax_done < 17 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0017$create table if not exists public.crm_digests292 (org_id uuid not null, who text not null, tz text not null default 'UTC', hour int not null default 8 check (hour between 0 and 23), is_on boolean not null default true, last_day date, primary key (org_id, who))
$s0017$;
      if ax_done < 17 then ax_done := 17; end if;
    end if;
  end if;
  -- step 18 of 93
  if not ax_stop and (ax_done < 18) then
    if ax_done < 18 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0018$create table if not exists public.crm_form_extra292 (form_id uuid primary key references public.crm_forms (id) on delete cascade, org_id uuid not null, answer_subject text check (length(answer_subject) <= 200), answer_body text check (length(answer_body) <= 5000), is_on boolean not null default false, on_from timestamptz, sender text, views bigint not null default 0)
$s0018$;
      if ax_done < 18 then ax_done := 18; end if;
    end if;
  end if;
  -- step 19 of 93
  if not ax_stop and (ax_done < 19) then
    if ax_done < 19 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0019$create table if not exists public.crm_form_days292 (form_id uuid not null references public.crm_forms (id) on delete cascade, day date not null, views bigint not null default 0, primary key (form_id, day))
$s0019$;
      if ax_done < 19 then ax_done := 19; end if;
    end if;
  end if;
  -- step 20 of 93
  if not ax_stop and (ax_done < 20) then
    if ax_done < 20 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0020$create table if not exists public.crm_lead_given292 (lead_id uuid primary key, org_id uuid not null, group_id uuid, at timestamptz not null default now())
$s0020$;
      if ax_done < 20 then ax_done := 20; end if;
    end if;
  end if;
  -- step 21 of 93
  if not ax_stop and (ax_done < 21) then
    if ax_done < 21 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0021$create table if not exists public.crm_pipe_teams292 (pipeline_id uuid not null references public.crm_pipelines (id) on delete cascade, group_id uuid not null references public.crm_groups291 (id) on delete cascade, org_id uuid not null, primary key (pipeline_id, group_id))
$s0021$;
      if ax_done < 21 then ax_done := 21; end if;
    end if;
  end if;
  -- step 22 of 93
  if not ax_stop and (ax_done < 22) then
    if ax_done < 22 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0022$create table if not exists public.crm_field_rules292 (org_id uuid not null, entity text not null check (entity in ('deal', 'lead')), field text not null check (field ~ '^(value|custom\.[a-z][a-z0-9_]{0,29})$'), see text[] not null check (see <@ array['owner', 'admin', 'manager', 'member', 'viewer'] and 'owner' = any (see)), primary key (org_id, entity, field))
$s0022$;
      if ax_done < 22 then ax_done := 22; end if;
    end if;
  end if;
  -- step 23 of 93
  if not ax_stop and (ax_done < 23) then
    if ax_done < 23 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0023$create table if not exists public.crm_field_pipes292 (field_id uuid not null references public.crm_field_defs (id) on delete cascade, pipeline_id uuid not null references public.crm_pipelines (id) on delete cascade, org_id uuid not null, primary key (field_id, pipeline_id))
$s0023$;
      if ax_done < 23 then ax_done := 23; end if;
    end if;
  end if;
  -- step 24 of 93
  if not ax_stop and (ax_done < 24) then
    if ax_done < 24 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0024$create table if not exists public.crm_objects292 (id uuid primary key default gen_random_uuid(), org_id uuid not null, name text not null check (length(btrim(name)) between 1 and 60), fields jsonb not null, by_who text not null, at timestamptz not null default now(), unique (org_id, name))
$s0024$;
      if ax_done < 24 then ax_done := 24; end if;
    end if;
  end if;
  -- step 25 of 93
  if not ax_stop and (ax_done < 25) then
    if ax_done < 25 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0025$create table if not exists public.crm_object_rows292 (id uuid primary key default gen_random_uuid(), org_id uuid not null, object_id uuid not null references public.crm_objects292 (id) on delete cascade, email text, deal_id uuid, vals jsonb not null, by_who text not null, version int not null default 1, updated_at timestamptz not null default now())
$s0025$;
      if ax_done < 25 then ax_done := 25; end if;
    end if;
  end if;
  -- step 26 of 93
  if not ax_stop and (ax_done < 26) then
    if ax_done < 26 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0026$create table if not exists public.crm_rooms292 (org_id uuid not null, kind text not null check (kind in ('company', 'deal', 'ticket')), ref text not null, channel_id uuid, at timestamptz not null default now(), primary key (org_id, kind, ref))
$s0026$;
      if ax_done < 26 then ax_done := 26; end if;
    end if;
  end if;
  -- step 27 of 93
  if not ax_stop and (ax_done < 27) then
    if ax_done < 27 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0027$create index if not exists org_event_out292_wait on public.org_event_out292 (next_at) where state in ('queued', 'sending')
$s0027$;
      if ax_done < 27 then ax_done := 27; end if;
    end if;
  end if;
  -- step 28 of 93
  if not ax_stop and (ax_done < 28) then
    if ax_done < 28 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0028$create index if not exists crm_reminders292_due on public.crm_reminders292 (due_at) where done_at is null
$s0028$;
      if ax_done < 28 then ax_done := 28; end if;
    end if;
  end if;
  -- step 29 of 93
  if not ax_stop and (ax_done < 29) then
    if ax_done < 29 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0029$create index if not exists crm_object_rows292_o on public.crm_object_rows292 (object_id, updated_at desc)
$s0029$;
      if ax_done < 29 then ax_done := 29; end if;
    end if;
  end if;
  -- step 30 of 93
  if not ax_stop and (ax_done < 30) then
    if ax_done < 30 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0030$create or replace function public.ent_tables292() returns text[] language sql immutable set search_path = pg_catalog as $$ select array['org_networks292', 'org_data_place292', 'org_api_keys292', 'org_event_targets292', 'org_event_out292', 'org_brand292', 'org_groups292', 'org_uptime292', 'crm_sealed292', 'org_holds292', 'org_keep292', 'crm_views292',
  'crm_reminders292', 'crm_digests292', 'crm_form_extra292', 'crm_form_days292', 'crm_lead_given292', 'crm_pipe_teams292', 'crm_field_rules292', 'crm_field_pipes292', 'crm_objects292', 'crm_object_rows292', 'crm_rooms292'] $$
$s0030$;
      if ax_done < 30 then ax_done := 30; end if;
    end if;
  end if;
  -- step 31 of 93
  if not ax_stop and (ax_done < 31) then
    if ax_done < 31 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0031$create or replace function public.ent_empty_wall292() returns trigger language plpgsql set search_path = pg_catalog, public as $$ begin raise exception 'E292: % can not be emptied', tg_table_name using errcode = 'P0E92'; end $$
$s0031$;
      if ax_done < 31 then ax_done := 31; end if;
    end if;
  end if;
  -- step 32 of 93
  if not ax_stop and (ax_done < 32) then
    if ax_done < 32 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0032$-- a hold can be ended with a reason, never removed or rewritten
create or replace function public.ent_hold_wall292() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  if tg_op = 'DELETE' then raise exception 'E292: a legal hold is ended, never removed' using errcode = 'P0E92'; end if;
  if old.ended_at is not null or (to_jsonb(new) - 'ended_at' - 'ended_by' - 'ended_why') is distinct from (to_jsonb(old) - 'ended_at' - 'ended_by' - 'ended_why') or new.ended_at is null or length(btrim(coalesce(new.ended_why, ''))) < 5 then raise exception 'E292: a legal hold can only be ended, with a reason' using errcode = 'P0E92'; end if;
  return new;
end $$
$s0032$;
      if ax_done < 32 then ax_done := 32; end if;
    end if;
  end if;
  -- step 33 of 93
  if not ax_stop and (ax_done < 33) then
    if ax_done < 33 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0033$do $w$ declare t text; w text; begin
  foreach t in array public.ent_tables292() loop
    if not exists (select 1 from pg_policy where polrelid = to_regclass('public.' || t) and polname = 'deny292' and not polpermissive) then if exists (select 1 from pg_policy where polrelid = to_regclass('public.' || t) and polname = 'deny292') then perform pg_temp.e292_ddl(format('drop policy deny292 on public.%I', t)); end if; perform pg_temp.e292_ddl(format('create policy deny292 on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t)); end if;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'empty292' and tgenabled = 'A') then perform pg_temp.e292_ddl(format('create or replace trigger empty292 before truncate on public.%I for each statement execute function public.ent_empty_wall292()', t)); end if;
    -- one ALTER TABLE for each table (every command wakes every older guard): row level security and ENABLE ALWAYS together
    select concat_ws(', ', case when exists (select 1 from pg_trigger g where g.tgrelid = c.oid and g.tgname = 'empty292' and g.tgenabled <> 'A') then 'enable always trigger empty292' end,
                           case when not (c.relrowsecurity and c.relforcerowsecurity) then 'enable row level security, force row level security' end) into w from pg_class c where c.oid = to_regclass('public.' || t);
    if w <> '' then perform pg_temp.e292_ddl(format('alter table public.%I ', t) || w); end if;
  end loop;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.org_holds292'::regclass and tgname = 'wall292' and tgenabled = 'A') then perform pg_temp.e292_ddl('create or replace trigger wall292 before update or delete on public.org_holds292 for each row execute function public.ent_hold_wall292()'); perform pg_temp.e292_ddl('alter table public.org_holds292 enable always trigger wall292'); end if;
end $w$
$s0033$;
      if ax_done < 33 then ax_done := 33; end if;
    end if;
  end if;
  -- step 34 of 93
  if not ax_stop and (ax_done < 34) then
    if ax_done < 34 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0034$insert into public.org_data_place292 (part, words, place, country) values ('server', 'The programs, the mail server and the stored files', 'Helsinki', 'Finland'), ('database', 'The database', 'Singapore', 'Singapore') on conflict (part) do nothing
$s0034$;
      if ax_done < 34 then ax_done := 34; end if;
    end if;
  end if;
  -- step 35 of 93
  if not ax_stop and (ax_done < 35) then
    if ax_done < 35 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0035$-- 2) THE COMPANY A PERSON CHOSE: a person in several companies always got the CRM of the oldest one, whatever he chose. Now the chosen company counts, and only when he really belongs to it --------------------
do $c$ declare o text := current_setting('anexo.e236_install', true); begin
  perform set_config('anexo.e236_install', 'on', true); perform set_config('anexo.crm236_install', 'on', true);
  execute $f$create or replace function public.crm_ctx236(p_user uuid) returns jsonb language sql stable security definer set search_path to 'public', 'pg_temp' as $x$
  select coalesce((
    select jsonb_build_object('ok', true, 'org_id', m.org_id, 'email', lower(coalesce(m.email, '')), 'role', m.role::text,
      'can_approve', m.role::text in ('owner','admin') or exists (select 1 from public.crm_permissions p where p.org_id = m.org_id and p.user_id = p_user and p.can_approve))
      from public.org_members m where m.user_id = p_user and m.org_id is not null and coalesce(m.status::text, 'active') not in ('revoked', 'removed', 'suspended', 'left')
     order by (m.org_id::text = (select a.preferences ->> 'active_organisation_id' from public.account_profiles a where a.user_id = p_user limit 1)) desc nulls last, m.created_at, m.org_id limit 1), jsonb_build_object('ok', false, 'error', 'no_workspace'))
$x$$f$;
  perform set_config('anexo.e236_install', coalesce(o, ''), true);
end $c$
$s0035$;
      if ax_done < 35 then ax_done := 35; end if;
    end if;
  end if;
  -- step 36 of 93
  if not ax_stop and (ax_done < 36) then
    if ax_done < 36 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0036$-- 3) OFFICE NETWORKS (rows 26, 28 of his list): empty list = everyone may come in. The list can never lock out the person who saves it --------------------------------------------------------------------------
create or replace function public.ent_ip292(p text) returns inet language plpgsql immutable set search_path = pg_catalog as $$ declare i inet; begin i := btrim(p)::inet; if family(i) = 6 and i <<= '::ffff:0:0/96' then i := replace(host(i), '::ffff:', '')::inet; end if; return host(i)::inet; exception when others then return null; end $$
$s0036$;
      if ax_done < 36 then ax_done := 36; end if;
    end if;
  end if;
  -- step 37 of 93
  if not ax_stop and (ax_done < 37) then
    if ax_done < 37 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0037$create or replace function public.ent_net_ok292(p_user uuid, p_ip text) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$
  with o as (select org_id from public.org_members where user_id = p_user and coalesce(status, 'active') = 'active'), n as (select n.* from public.org_networks292 n join o using (org_id) where public.crm_may291(n.org_id, 'enterprise.ip_allowlisting_access_only_from_your_office'))
  select not exists (select 1 from (select distinct org_id from n) z where not exists (select 1 from n where n.org_id = z.org_id and public.ent_ip292(p_ip) <<= n.net)) $$
$s0037$;
      if ax_done < 37 then ax_done := 37; end if;
    end if;
  end if;
  -- step 38 of 93
  if not ax_stop and (ax_done < 38) then
    if ax_done < 38 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0038$-- a refused address is written into the company's own audit chain (E224): who, from where, when; the same person from the same address once in ten minutes, so nobody can flood the record
create or replace function public.ent_net_refused292(p_user uuid, p_ip text) returns int language plpgsql security definer set search_path = pg_catalog, public as $$
declare m record; addr text := host(public.ent_ip292(p_ip)); n int := 0;
begin
  if addr is null or public.ent_net_ok292(p_user, p_ip) then return 0; end if;
  for m in select distinct o.org_id, o.email from public.org_members o where o.user_id = p_user and coalesce(o.status, 'active') = 'active' and exists (select 1 from public.org_networks292 x where x.org_id = o.org_id) and not exists (select 1 from public.org_networks292 x where x.org_id = o.org_id and addr::inet <<= x.net) loop
    perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || m.org_id::text, 0));
    if not exists (select 1 from public.org_audit_chain a where a.org_id = m.org_id and a.action = 'refused:network' and a.actor = m.email and a.target = addr and a.created_at > now() - interval '10 minutes') then
      perform public.org_chain_append(m.email, 'refused:network', addr, addr, m.org_id); n := n + 1;
    end if;
  end loop;
  return n;
end $$
$s0038$;
      if ax_done < 38 then ax_done := 38; end if;
    end if;
  end if;
  -- step 39 of 93
  if not ax_stop and (ax_done < 39) then
    if ax_done < 39 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0039$create or replace function public.ent_networks292(p_user uuid, p jsonb, p_ip text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'enterprise.ip_allowlisting_access_only_from_your_office', p ? 'networks'); org uuid; x jsonb; n cidr; ip inet := public.ent_ip292(p_ip); hit boolean := false;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p ? 'networks' then
    if c ->> 'role' <> 'owner' then return public.crm_no291('owner_only'); end if;
    if jsonb_typeof(p -> 'networks') <> 'array' or jsonb_array_length(p -> 'networks') > 100 then return public.crm_no291('network_not_understood'); end if;
    for x in select * from jsonb_array_elements(p -> 'networks') loop
      begin n := network((x ->> 'net')::inet); exception when others then return public.crm_no291('network_not_understood'); end;
      if n is null or masklen(n) < (case family(n) when 4 then 8 else 24 end) or length(btrim(coalesce(x ->> 'name', ''))) not between 1 and 80 then return public.crm_no291('network_not_understood'); end if;
      hit := hit or coalesce(ip <<= n, false);
    end loop;
    if jsonb_array_length(p -> 'networks') > 0 and not hit then return public.crm_no291('you_would_lock_yourself_out') || jsonb_build_object('your_address', host(ip)); end if;
    delete from public.org_networks292 where org_id = org;
    insert into public.org_networks292 (org_id, net, name, by_who) select org, network((y ->> 'net')::inet), btrim(y ->> 'name'), c ->> 'email' from jsonb_array_elements(p -> 'networks') y on conflict do nothing;
    perform public.crm_log291(org, 'networks.saved', c ->> 'email', null, jsonb_build_object('networks', p -> 'networks'));
  end if;
  return jsonb_build_object('ok', true, 'your_address', host(ip), 'networks', (select coalesce(jsonb_agg(jsonb_build_object('net', net::text, 'name', name, 'by', by_who, 'at', at) order by at, net), '[]') from public.org_networks292 where org_id = org));
end $$
$s0039$;
      if ax_done < 39 then ax_done := 39; end if;
    end if;
  end if;
  -- step 40 of 93
  if not ax_stop and (ax_done < 40) then
    if ax_done < 40 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0040$create or replace function public.ent_place292(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); begin if not (c ->> 'ok')::boolean then return c; end if;
  return jsonb_build_object('ok', true, 'places', (select jsonb_agg(jsonb_build_object('what', words, 'place', place, 'country', country) order by part desc) from public.org_data_place292)); end $$
$s0040$;
      if ax_done < 40 then ax_done := 40; end if;
    end if;
  end if;
  -- step 41 of 93
  if not ax_stop and (ax_done < 41) then
    if ax_done < 41 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0041$-- 4) SEALED FIELDS: the engine seals with AES-256-GCM; here stands only the sealed text; every opening is written down ---------------------------------------------------------------------------------------------
create or replace function public.ent_sealed_set292(p_user uuid, p_email text, p_field text, p_sealed text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.field_level_permissions_hide_sensitive_fields_by', true); org uuid; em text := public.crm_mail291(p_email);
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
  if em is null or coalesce(p_field, '') !~ '^[a-z][a-z0-9_]{0,29}$' then return public.crm_no291('contact_or_deal_needed'); end if;
  if p_sealed is null then return jsonb_build_object('ok', true, 'org_id', org, 'email', em, 'field', p_field); end if; -- the engine asks first which company the seal belongs to
  if p_sealed = '' then delete from public.crm_sealed292 where org_id = org and email = em and field = p_field;
  else insert into public.crm_sealed292 values (org, em, p_field, p_sealed, c ->> 'email', now()) on conflict (org_id, email, field) do update set sealed = excluded.sealed, by_who = excluded.by_who, at = now(); end if;
  perform public.crm_log291(org, 'sealed.saved', c ->> 'email', em, jsonb_build_object('field', p_field, 'removed', p_sealed = '')); return '{"ok":true}';
end $$
$s0041$;
      if ax_done < 41 then ax_done := 41; end if;
    end if;
  end if;
  -- step 42 of 93
  if not ax_stop and (ax_done < 42) then
    if ax_done < 42 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0042$create or replace function public.ent_sealed_get292(p_user uuid, p_email text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.field_level_permissions_hide_sensitive_fields_by'); org uuid; em text := public.crm_mail291(p_email);
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
  perform public.crm_look291(org, c ->> 'email', 'sealed', em);
  return jsonb_build_object('ok', true, 'org_id', org, 'email', em, 'fields', (select coalesce(jsonb_agg(jsonb_build_object('field', field, 'sealed', sealed, 'by', by_who, 'at', at) order by field), '[]') from public.crm_sealed292 where org_id = org and email = em));
end $$
$s0042$;
      if ax_done < 42 then ax_done := 42; end if;
    end if;
  end if;
  -- step 43 of 93
  if not ax_stop and (ax_done < 43) then
    if ax_done < 43 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0043$-- 5) API KEYS (read only, an end date, a brake, stopped at once) ---------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.ent_api_keys292(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.api_access_connect_anexomail_to_any_tool', p ? 'key256' or p ? 'stop'); org uuid; d int := case when coalesce(p ->> 'days', '') ~ '^\d{1,3}$' then (p ->> 'days')::int else 90 end;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
  if p ? 'stop' then update public.org_api_keys292 set stopped_at = now() where org_id = org and id = public.crm_uuid291(p ->> 'stop') and stopped_at is null; if not found then return public.crm_no291('not_found'); end if; perform public.crm_log291(org, 'apikey.stopped', c ->> 'email', p ->> 'stop');
  elsif p ? 'key256' then
    if length(btrim(coalesce(p ->> 'name', ''))) not between 1 and 80 then return public.crm_no291('name_needed'); end if;
    if d not between 1 and 365 then return public.crm_no291('hours_not_possible'); end if;
    perform pg_advisory_xact_lock(hashtextextended('org_api_keys292:' || org, 0));
    if (select count(*) from public.org_api_keys292 where org_id = org and stopped_at is null and ends_at > now()) >= 20 then return public.crm_no291('too_many_keys'); end if;
    insert into public.org_api_keys292 (org_id, name, key256, tail, by_who, ends_at) values (org, btrim(p ->> 'name'), p ->> 'key256', p ->> 'tail', c ->> 'email', now() + make_interval(days => d));
    perform public.crm_log291(org, 'apikey.made', c ->> 'email', p ->> 'tail', jsonb_build_object('name', btrim(p ->> 'name'), 'days', d));
  end if;
  return jsonb_build_object('ok', true, 'keys', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'name', name, 'ends_with', tail, 'by', by_who, 'made_at', made_at, 'ends_at', ends_at, 'stopped_at', stopped_at, 'last_at', last_at, 'reads', reads) order by made_at desc), '[]') from public.org_api_keys292 where org_id = org));
end $$
$s0043$;
      if ax_done < 43 then ax_done := 43; end if;
    end if;
  end if;
  -- step 44 of 93
  if not ax_stop and (ax_done < 44) then
    if ax_done < 44 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0044$-- what a role may not see leaves every answer
create or replace function public.ent_hidden292(p_org uuid, p_role text, p_entity text) returns text[] language sql stable security definer set search_path = pg_catalog, public as $$ select coalesce(array_agg(field), '{}') from public.crm_field_rules292 where org_id = p_org and entity = p_entity and not (coalesce(p_role, 'viewer') = any (see)) $$
$s0044$;
      if ax_done < 44 then ax_done := 44; end if;
    end if;
  end if;
  -- step 45 of 93
  if not ax_stop and (ax_done < 45) then
    if ax_done < 45 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0045$create or replace function public.ent_strip292(p jsonb, p_hide text[]) returns jsonb language sql immutable set search_path = pg_catalog as $$
  select case when 'value' = any (p_hide) then p - 'value' else p end || case when p ? 'custom' then jsonb_build_object('custom', coalesce(p -> 'custom', '{}') - array(select substr(x, 8) from unnest(p_hide) x where x like 'custom.%')) else '{}' end $$
$s0045$;
      if ax_done < 45 then ax_done := 45; end if;
    end if;
  end if;
  -- step 46 of 93
  if not ax_stop and (ax_done < 46) then
    if ax_done < 46 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0046$create or replace function public.ent_rows292(p_org uuid, p_role text, p_what text, p_after text, p_limit int) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare r jsonb; l int := least(greatest(coalesce(p_limit, 100), 1), 500); a uuid := public.crm_uuid291(p_after); hd text[] := public.ent_hidden292(p_org, p_role, 'deal'); hl text[] := public.ent_hidden292(p_org, p_role, 'lead');
begin
  case p_what
    when 'contacts' then select jsonb_agg(z.j) into r from (select jsonb_build_object('id', id, 'name', display_name, 'email', primary_address, 'title', title, 'company', company_domain, 'tags', (select coalesce(jsonb_agg(g.name order by g.name), '[]') from public.contact_tag_map m join public.contact_tags g on g.id = m.tag_id where m.contact_id = x.id and g.org_id = p_org), 'last_contact_at', (select s.last_contact_at from public.contact_stats s where s.contact_id = x.id), 'created_at', created_at) j from public.contacts x where org_id = p_org and (a is null or id > a) order by id limit l) z;
    when 'deals' then select jsonb_agg(z.j) into r from (select public.ent_strip292(jsonb_build_object('id', id, 'title', title, 'company', company, 'email', contact_email, 'stage', stage, 'value', value, 'currency', currency, 'probability', probability, 'owner', owner, 'next_step', next_step, 'next_step_due', next_step_due, 'custom', custom, 'pipeline_id', pipeline_id, 'created_at', created_at, 'updated_at', updated_at), hd) j from public.crm_deals where org_id = p_org and (a is null or id > a) order by id limit l) z;
    when 'leads' then select jsonb_agg(z.j) into r from (select public.ent_strip292(jsonb_build_object('id', id, 'email', email, 'name', display_name, 'company', company, 'source', source, 'score', score, 'owner', owner, 'state', state, 'custom', custom, 'created_at', created_at), hl) j from public.crm_leads where org_id = p_org and (a is null or id > a) order by id limit l) z;
    when 'activity' then select jsonb_agg(z.j) into r from (select jsonb_build_object('id', id, 'kind', kind, 'who', actor, 'subject', subject, 'email', contact_email, 'deal_id', deal_id, 'at', created_at) j from public.crm_activities where org_id = p_org and (a is null or id > a) order by id limit l) z;
    else return public.crm_no291('unknown_kind');
  end case;
  return jsonb_build_object('ok', true, 'what', p_what, 'rows', coalesce(r, '[]'), 'next', case when jsonb_array_length(coalesce(r, '[]')) = l then r -> -1 ->> 'id' end);
end $$
$s0046$;
      if ax_done < 46 then ax_done := 46; end if;
    end if;
  end if;
  -- step 47 of 93
  if not ax_stop and (ax_done < 47) then
    if ax_done < 47 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0047$create or replace function public.ent_export292(p_user uuid, p_what text, p_after text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.export_contacts_deals_and_reports_to_csv'); begin
  if not (c ->> 'ok')::boolean then return c; end if; if c ->> 'role' = 'viewer' then return public.crm_no291('viewer_only_reads'); end if;
  if p_after is null then perform public.crm_log291((c ->> 'org_id')::uuid, 'export.made', c ->> 'email', p_what); end if;
  return public.ent_rows292((c ->> 'org_id')::uuid, c ->> 'role', p_what, p_after, 500); end $$
$s0047$;
      if ax_done < 47 then ax_done := 47; end if;
    end if;
  end if;
  -- step 48 of 93
  if not ax_stop and (ax_done < 48) then
    if ax_done < 48 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0048$create or replace function public.ent_api_read292(p_key256 text, p_ip text, p_what text, p_after text, p_limit int) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare k public.org_api_keys292;
begin
  update public.org_api_keys292 set last_at = now(), reads = reads + 1, in_minute = case when minute = date_trunc('minute', now()) then in_minute + 1 else 1 end, minute = date_trunc('minute', now()) where key256 = p_key256 and stopped_at is null and ends_at > now() returning * into k;
  if k.id is null or not public.crm_may291(k.org_id, 'crm.api_access_connect_anexomail_to_any_tool') or not public.crm_member291(k.org_id, k.by_who) then return public.crm_no291('key_not_known'); end if;
  if k.in_minute > 120 then return public.crm_no291('please_wait'); end if;
  if exists (select 1 from public.org_networks292 where org_id = k.org_id) and not exists (select 1 from public.org_networks292 where org_id = k.org_id and public.ent_ip292(p_ip) <<= net) then return public.crm_no291('network_not_allowed'); end if;
  -- a key sees what its maker sees today
  return public.ent_rows292(k.org_id, (select role::text from public.org_members where org_id = k.org_id and lower(email) = lower(k.by_who) limit 1), p_what, p_after, p_limit);
end $$
$s0048$;
      if ax_done < 48 then ax_done := 48; end if;
    end if;
  end if;
  -- step 49 of 93
  if not ax_stop and (ax_done < 49) then
    if ax_done < 49 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0049$-- 6) EVENT CALLS: the sales record, the stage of a deal and (Business Max) the company's audit lines go to the company's own address ----------------------------------------------------------------------------
create or replace function public.ent_event_kinds292() returns text[] language sql immutable set search_path = pg_catalog as $$ select array['deal.stage', 'quote', 'invoice', 'ticket', 'note', 'consent', 'rule', 'audit'] $$
$s0049$;
      if ax_done < 49 then ax_done := 49; end if;
    end if;
  end if;
  -- step 50 of 93
  if not ax_stop and (ax_done < 50) then
    if ax_done < 50 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0050$create or replace function public.ent_events292(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.events_fire_events_to_your_systems_on', p ? 'url' or p ? 'delete'); org uuid; ks text[]; tid uuid := public.crm_uuid291(coalesce(p ->> 'delete', p ->> 'id'));
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
  if p ? 'delete' then delete from public.org_event_targets292 where id = tid and org_id = org; if not found then return public.crm_no291('not_found'); end if; perform public.crm_log291(org, 'eventcall.removed', c ->> 'email', tid::text);
  elsif p ? 'url' then
    ks := array(select distinct x from jsonb_array_elements_text(case when jsonb_typeof(p -> 'kinds') = 'array' then p -> 'kinds' else '[]' end) x);
    if coalesce(cardinality(ks), 0) = 0 or not ks <@ public.ent_event_kinds292() then return public.crm_no291('unknown_kind'); end if;
    if 'audit' = any (ks) and not public.crm_may291(org, 'enterprise.full_audit_log_export_to_your_siem') then return public.crm_no291('not_in_this_package'); end if;
    if coalesce(p ->> 'url', '') !~ '^https://[a-z0-9.-]+(/[A-Za-z0-9._~/?=&%-]*)?$' then return public.crm_no291('address_not_understood'); end if;
    if tid is null then
      perform pg_advisory_xact_lock(hashtextextended('org_event_targets292:' || org, 0)); if (select count(*) from public.org_event_targets292 where org_id = org) >= 10 then return public.crm_no291('too_many_keys'); end if;
      insert into public.org_event_targets292 (org_id, url, kinds, sealed, by_who, last_sales, last_audit) values (org, p ->> 'url', ks, p ->> 'sealed', c ->> 'email', coalesce((select max(seq) from public.crm_sales_log291 where org_id = org), 0), coalesce((select max(seq) from public.org_audit_chain where org_id = org), 0)) returning id into tid;
    else update public.org_event_targets292 set url = p ->> 'url', kinds = ks, is_on = coalesce((p ->> 'is_on')::boolean, true), fails = 0 where id = tid and org_id = org; if not found then return public.crm_no291('not_found'); end if; end if;
    perform public.crm_log291(org, 'eventcall.saved', c ->> 'email', tid::text, jsonb_build_object('url', p ->> 'url', 'kinds', ks));
  end if;
  return jsonb_build_object('ok', true, 'org_id', org, 'id', tid, 'targets', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'url', url, 'kinds', kinds, 'is_on', is_on, 'fails', fails, 'waiting', (select count(*) from public.org_event_out292 o where o.target_id = t.id and state in ('queued', 'sending')), 'last_error', (select last_error from public.org_event_out292 o where o.target_id = t.id and last_error is not null order by at desc limit 1)) order by at), '[]') from public.org_event_targets292 t where org_id = org));
exception when unique_violation then return public.crm_no291('name_is_used');
end $$
$s0050$;
      if ax_done < 50 then ax_done := 50; end if;
    end if;
  end if;
  -- step 51 of 93
  if not ax_stop and (ax_done < 51) then
    if ax_done < 51 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0051$create or replace function public.ent_stage_event292() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if new.stage is distinct from old.stage then
    begin
      insert into public.org_event_out292 (org_id, target_id, kind, body, once_key) select new.org_id, t.id, 'deal.stage', jsonb_build_object('deal_id', new.id, 'from', old.stage, 'to', new.stage, 'at', clock_timestamp()), 'stage:' || new.id || ':' || clock_timestamp() from public.org_event_targets292 t where t.org_id = new.org_id and t.is_on and 'deal.stage' = any (t.kinds) on conflict do nothing;
    exception when others then raise warning 'E292: an event call was not written (%)', sqlstate; end; -- a deal is never held up by a company's own address
  end if; return null;
end $$
$s0051$;
      if ax_done < 51 then ax_done := 51; end if;
    end if;
  end if;
  -- step 52 of 93
  if not ax_stop and (ax_done < 52) then
    if ax_done < 52 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0052$do $t$ begin if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_deals'::regclass and tgname = 'stage292') then perform pg_temp.e292_ddl('create trigger stage292 after update of stage on public.crm_deals for each row execute function public.ent_stage_event292()'); end if; end $t$
$s0052$;
      if ax_done < 52 then ax_done := 52; end if;
    end if;
  end if;
  -- step 53 of 93
  if not ax_stop and (ax_done < 53) then
    if ax_done < 53 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0053$create or replace function public.ent_events_fill292() returns int language plpgsql security definer set search_path = pg_catalog, public as $$
declare t public.org_event_targets292; n int := 0; m int; s bigint; a bigint;
begin
  for t in select * from public.org_event_targets292 where is_on and (kinds <> array['deal.stage']) for update skip locked loop
    if not public.crm_may291(t.org_id, 'crm.events_fire_events_to_your_systems_on') then continue; end if;
    select max(seq) into s from (select seq from public.crm_sales_log291 where org_id = t.org_id and seq > t.last_sales order by seq limit 200) q;
    insert into public.org_event_out292 (org_id, target_id, kind, body, once_key) select t.org_id, t.id, l.kind, jsonb_build_object('seq', l.seq, 'who', l.actor, 'target', l.target, 'detail', l.detail - 'text256' - 'text512', 'at', l.at), 'sales:' || l.seq from public.crm_sales_log291 l where l.org_id = t.org_id and l.seq > t.last_sales and l.seq <= s and split_part(l.kind, '.', 1) = any (t.kinds) on conflict do nothing; get diagnostics m = row_count; n := n + m;
    a := null;
    if 'audit' = any (t.kinds) and public.crm_may291(t.org_id, 'enterprise.full_audit_log_export_to_your_siem') then
      select max(seq) into a from (select seq from public.org_audit_chain where org_id = t.org_id and seq > t.last_audit order by seq limit 200) q;
      insert into public.org_event_out292 (org_id, target_id, kind, body, once_key) select t.org_id, t.id, 'audit', jsonb_build_object('seq', l.seq, 'who', l.actor, 'action', l.action, 'target', l.target, 'hash', l.hash, 'at', l.created_at), 'audit:' || l.seq from public.org_audit_chain l where l.org_id = t.org_id and l.seq > t.last_audit and l.seq <= a on conflict do nothing; get diagnostics m = row_count; n := n + m;
    end if;
    update public.org_event_targets292 set last_sales = greatest(last_sales, coalesce(s, last_sales)), last_audit = greatest(last_audit, coalesce(a, last_audit)) where id = t.id;
  end loop; return n;
end $$
$s0053$;
      if ax_done < 53 then ax_done := 53; end if;
    end if;
  end if;
  -- step 54 of 93
  if not ax_stop and (ax_done < 54) then
    if ax_done < 54 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0054$create or replace function public.ent_event_take292(p_limit int default 20) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare r jsonb; begin
  with d as (select o.id from public.org_event_out292 o join public.org_event_targets292 t on t.id = o.target_id and t.is_on where (o.state = 'queued' and o.next_at <= now()) or (o.state = 'sending' and o.lease_until < now()) order by o.next_at limit least(greatest(p_limit, 1), 100) for update of o skip locked),
  u as (update public.org_event_out292 o set state = 'sending', lease_until = now() + interval '3 minutes', tries = tries + 1 from d where o.id = d.id returning o.*)
  select coalesce(jsonb_agg(jsonb_build_object('id', u.id, 'org_id', u.org_id, 'target_id', t.id, 'kind', u.kind, 'body', u.body, 'at', u.at, 'url', t.url, 'sealed', t.sealed)), '[]') into r from u join public.org_event_targets292 t on t.id = u.target_id; return r; end $$
$s0054$;
      if ax_done < 54 then ax_done := 54; end if;
    end if;
  end if;
  -- step 55 of 93
  if not ax_stop and (ax_done < 55) then
    if ax_done < 55 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0055$create or replace function public.ent_event_done292(p_id uuid, p_ok boolean, p_error text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare o public.org_event_out292; t public.org_event_targets292; m text; begin
  update public.org_event_out292 set state = case when p_ok then 'sent' when tries >= 10 then 'failed' else 'queued' end, lease_until = null, last_error = case when p_ok then null else left(p_error, 200) end, next_at = now() + make_interval(mins => power(2, least(tries, 9))::int) where id = p_id and state = 'sending' returning * into o;
  if not found then return public.crm_no291('not_found'); end if;
  update public.org_event_targets292 set fails = case when p_ok then 0 else fails + 1 end, is_on = is_on and (p_ok or fails < 100) where id = o.target_id returning * into t;
  if not t.is_on and not p_ok then for m in select public.crm_managers291(o.org_id) loop perform public.crm_tell291(o.org_id, m, 'events', 'Your event address does not answer and was switched off: ' || t.url, t.id::text, 'eventoff:' || t.id || ':' || current_date); end loop; end if;
  return jsonb_build_object('ok', true, 'state', o.state); end $$
$s0055$;
      if ax_done < 55 then ax_done := 55; end if;
    end if;
  end if;
  -- step 56 of 93
  if not ax_stop and (ax_done < 56) then
    if ax_done < 56 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0056$-- 7) OWN LOGO AND COLOURS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.ent_brand292(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.portal_branding_with_your_company_logo_and', p ? 'colour' or p ? 'logo' or p ? 'name'); org uuid; lg text := nullif(p ->> 'logo', ''); hx text;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p ? 'colour' or p ? 'logo' or p ? 'name' then
    if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
    if p ? 'colour' and lower(coalesce(p ->> 'colour', '')) !~ '^#[0-9a-f]{6}$' then return public.crm_no291('colour_not_understood'); end if;
    if lg is not null then
      if length(lg) > 200000 or lg !~ '^data:image/(png|webp|jpeg);base64,[A-Za-z0-9+/]+={0,2}$' then return public.crm_no291('picture_not_possible'); end if;
      begin hx := encode(substr(decode(split_part(lg, ',', 2), 'base64'), 1, 12), 'hex'); exception when others then return public.crm_no291('picture_not_possible'); end;
      if not (hx like '89504e470d0a1a0a%' or hx like 'ffd8ff%' or (hx like '52494646%' and substr(hx, 17, 8) = '57454250')) then return public.crm_no291('picture_not_possible'); end if; -- the first bytes decide, not the name
    end if;
    insert into public.org_brand292 as b (org_id, name, colour, logo, by_who) values (org, left(btrim(coalesce(p ->> 'name', '')), 80), lower(coalesce(p ->> 'colour', '#1b2f66')), lg, c ->> 'email')
      on conflict (org_id) do update set name = case when p ? 'name' then excluded.name else b.name end, colour = case when p ? 'colour' then excluded.colour else b.colour end, logo = case when p ? 'logo' then excluded.logo else b.logo end, by_who = excluded.by_who, at = now();
    perform public.crm_log291(org, 'brand.saved', c ->> 'email', null);
  end if;
  return jsonb_build_object('ok', true, 'brand', (select jsonb_build_object('name', name, 'colour', colour, 'logo', logo) from public.org_brand292 where org_id = org));
end $$
$s0056$;
      if ax_done < 56 then ax_done := 56; end if;
    end if;
  end if;
  -- step 57 of 93
  if not ax_stop and (ax_done < 57) then
    if ax_done < 57 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0057$create or replace function public.ent_brand_of292(p_token text) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('name', b.name, 'colour', b.colour, 'logo', b.logo) from public.org_brand292 b where b.org_id = (public.crm_portal_of291(p_token)).org_id and public.crm_may291(b.org_id, 'crm.portal_branding_with_your_company_logo_and') $$
$s0057$;
      if ax_done < 57 then ax_done := 57; end if;
    end if;
  end if;
  -- step 58 of 93
  if not ax_stop and (ax_done < 58) then
    if ax_done < 58 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0058$-- 8) SEVERAL COMPANIES OF ONE OWNER, AND THE UPTIME ----------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.ent_companies292(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'enterprise.multi_domain_management_one_account_many_companies'); o uuid := public.crm_uuid291(p ->> 'org_id2');
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  if o is not null then
    if not exists (select 1 from public.org_members where org_id = o and user_id = p_user and role::text = 'owner' and coalesce(status, 'active') = 'active') then return public.crm_no291('owner_only'); end if;
    if (p ->> 'remove')::boolean is true then delete from public.org_groups292 where owner = p_user and org_id = o;
    else if length(btrim(coalesce(p ->> 'name', ''))) not between 1 and 80 then return public.crm_no291('name_needed'); end if; insert into public.org_groups292 (owner, org_id, name) values (p_user, o, btrim(p ->> 'name')) on conflict (owner, org_id) do update set name = excluded.name; end if;
  end if;
  return jsonb_build_object('ok', true, 'active', c ->> 'org_id', 'companies', (select coalesce(jsonb_agg(jsonb_build_object('id', g.id, 'name', g.name, 'group', x.name, 'role', m.role, 'domains', (select coalesce(jsonb_agg(d.domain order by d.domain), '[]') from public.org_domains d where d.org_id = g.id and d.status = 'verified'), 'people', (select count(*) from public.org_members z where z.org_id = g.id and coalesce(z.status, 'active') = 'active'),
    'open_deals', case when m.role::text in ('owner', 'admin') then (select count(*) from public.crm_deals z where z.org_id = g.id and z.stage not in ('won', 'lost')) end) order by x.name nulls last, g.name), '[]') from public.org_members m join public.organisations g on g.id = m.org_id and g.deleted_at is null left join public.org_groups292 x on x.owner = p_user and x.org_id = g.id where m.user_id = p_user and coalesce(m.status, 'active') = 'active'));
end $$
$s0058$;
      if ax_done < 58 then ax_done := 58; end if;
    end if;
  end if;
  -- step 59 of 93
  if not ax_stop and (ax_done < 59) then
    if ax_done < 59 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0059$create or replace function public.ent_beat292(p_parts text[]) returns void language sql security definer set search_path = pg_catalog, public as $$
  insert into public.org_uptime292 as u (part, day, seen) select x, (now() at time zone 'UTC')::date, set_bit(repeat('0', 1440)::bit(1440), (extract(hour from now() at time zone 'UTC') * 60 + extract(minute from now() at time zone 'UTC'))::int, 1) from unnest(p_parts) x
  on conflict (part, day) do update set seen = u.seen | excluded.seen $$
$s0059$;
      if ax_done < 59 then ax_done := 59; end if;
    end if;
  end if;
  -- step 60 of 93
  if not ax_stop and (ax_done < 60) then
    if ax_done < 60 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0060$create or replace function public.ent_uptime292(p_user uuid, p_days int) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); d int := least(greatest(coalesce(p_days, 30), 1), 366); t timestamp := now() at time zone 'UTC'; m int := (extract(hour from t) * 60 + extract(minute from t))::int;
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  -- counted from the first minute that was ever measured; the running minute is not counted; a day with no line is a day without an answer
  return jsonb_build_object('ok', true, 'measured', 'every minute', 'parts', (select coalesce(jsonb_agg(z.j order by z.j ->> 'part'), '[]') from (
    select jsonb_build_object('part', f.part, 'since', f.d0, 'minutes', sum(q.want), 'answered', sum(q.got), 'percent', case when sum(q.want) > 0 then trunc(100.0 * sum(q.got) / sum(q.want), 4) end) j
      from (select part, min(day) d0 from public.org_uptime292 group by part) f
      cross join lateral (select g::date gd, u.seen, case when g::date = f.d0 then position(B'1' in u.seen) - 1 else 0 end lo, case when g::date = t::date then m else 1440 end hi from generate_series(greatest(f.d0, t::date - d + 1)::timestamp, t::date::timestamp, interval '1 day') g left join public.org_uptime292 u on u.part = f.part and u.day = g::date) y
      cross join lateral (select greatest(y.hi - y.lo, 0) want, case when y.seen is null or y.hi <= y.lo then 0 else least(bit_count(y.seen), greatest(y.hi - y.lo, 0))::int end got) q group by f.part, f.d0) z));
end $$
$s0060$;
      if ax_done < 60 then ax_done := 60; end if;
    end if;
  end if;
  -- step 61 of 93
  if not ax_stop and (ax_done < 61) then
    if ax_done < 61 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0061$-- 9) LEGAL HOLD AND THE KEEPING TIME ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.ent_held292(p_org uuid, p_email text) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$ select exists (select 1 from public.org_holds292 where org_id = p_org and ended_at is null and (email is null or email = lower(btrim(p_email)))) $$
$s0061$;
      if ax_done < 61 then ax_done := 61; end if;
    end if;
  end if;
  -- step 62 of 93
  if not ax_stop and (ax_done < 62) then
    if ax_done < 62 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0062$create or replace function public.ent_hold292(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'enterprise.legal_hold_lock_records_from_deletion_during', p ? 'reason'); org uuid; em text := public.crm_mail291(p ->> 'email'); w text := btrim(coalesce(p ->> 'reason', ''));
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
  if p ? 'reason' then
    if length(w) not between 5 and 500 then return public.crm_no291('reason_needed'); end if;
    if p ? 'end' then if c ->> 'role' <> 'owner' then return public.crm_no291('owner_only'); end if; update public.org_holds292 set ended_at = now(), ended_by = c ->> 'email', ended_why = w where id = public.crm_uuid291(p ->> 'end') and org_id = org and ended_at is null; if not found then return public.crm_no291('not_found'); end if; perform public.crm_log291(org, 'hold.ended', c ->> 'email', p ->> 'end', jsonb_build_object('why', w));
    else if em is null and coalesce(p ->> 'whole_company', '') <> 'true' then return public.crm_no291('contact_or_deal_needed'); end if;
      insert into public.org_holds292 (org_id, email, reason, by_who) values (org, em, w, c ->> 'email'); perform public.crm_log291(org, 'hold.started', c ->> 'email', coalesce(em, 'the whole company'), jsonb_build_object('why', w)); end if;
  end if;
  return jsonb_build_object('ok', true, 'holds', (select coalesce(jsonb_agg(to_jsonb(h) - 'org_id' order by at desc), '[]') from public.org_holds292 h where org_id = org));
end $$
$s0062$;
      if ax_done < 62 then ax_done := 62; end if;
    end if;
  end if;
  -- step 63 of 93
  if not ax_stop and (ax_done < 63) then
    if ax_done < 63 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0063$create or replace function public.ent_hold_guard292() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare e text := case tg_table_name when 'contacts' then to_jsonb(old) ->> 'primary_address' when 'crm_deals' then to_jsonb(old) ->> 'contact_email' when 'crm_leads' then to_jsonb(old) ->> 'email' else to_jsonb(old) ->> 'from_address' end;
begin if public.ent_held292((to_jsonb(old) ->> 'org_id')::uuid, e) then raise exception 'This record is under a legal hold and can not be deleted.' using errcode = 'P0H92'; end if; return old; end $$
$s0063$;
      if ax_done < 63 then ax_done := 63; end if;
    end if;
  end if;
  -- step 64 of 93
  if not ax_stop and (ax_done < 64) then
    if ax_done < 64 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0064$do $t$ declare t text; begin foreach t in array array['contacts', 'crm_deals', 'crm_leads', 'mail_threads'] loop
  if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'hold292' and tgenabled = 'A') then perform pg_temp.e292_ddl(format('create or replace trigger hold292 before delete on public.%I for each row execute function public.ent_hold_guard292()', t)); perform pg_temp.e292_ddl(format('alter table public.%I enable always trigger hold292', t)); end if; end loop; end $t$
$s0064$;
      if ax_done < 64 then ax_done := 64; end if;
    end if;
  end if;
  -- step 65 of 93
  if not ax_stop and (ax_done < 65) then
    if ax_done < 65 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0065$create or replace function public.ent_keep292(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'enterprise.custom_data_retention_policies_per_folder_and', p ? 'folder'); org uuid; mb text := coalesce(public.crm_mail291(p ->> 'mailbox'), case when coalesce(p ->> 'mailbox', '*') = '*' then '*' end);
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p ? 'folder' then
    if c ->> 'role' <> 'owner' then return public.crm_no291('owner_only'); end if;
    if mb is null or coalesce(p ->> 'folder', '') not in ('inbox', 'archive', 'sent', '*') or (mb <> '*' and not exists (select 1 from public.mail_accounts where org_id = org and lower(address) = mb)) then return public.crm_no291('address_not_in_company'); end if;
    if (p ->> 'remove')::boolean is true then delete from public.org_keep292 where org_id = org and mailbox = mb and folder = p ->> 'folder';
    else if coalesce(p ->> 'days', '') !~ '^\d{2,4}$' or (p ->> 'days')::int not between 30 and 3650 then return public.crm_no291('hours_not_possible'); end if;
      insert into public.org_keep292 (org_id, mailbox, folder, days, by_who) values (org, mb, p ->> 'folder', (p ->> 'days')::int, c ->> 'email') on conflict (org_id, mailbox, folder) do update set days = excluded.days, by_who = excluded.by_who, at = now(); end if;
    perform public.crm_log291(org, 'keeping.saved', c ->> 'email', mb, p - 'org_id');
  end if;
  return jsonb_build_object('ok', true, 'would_move_now', (public.ent_keep_sweep292(org, false) ->> 'moved')::int, 'rules', (select coalesce(jsonb_agg(jsonb_build_object('mailbox', mailbox, 'folder', folder, 'days', days, 'by', by_who, 'at', at) order by mailbox, folder), '[]') from public.org_keep292 where org_id = org));
end $$
$s0065$;
      if ax_done < 65 then ax_done := 65; end if;
    end if;
  end if;
  -- step 66 of 93
  if not ax_stop and (ax_done < 66) then
    if ax_done < 66 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0066$-- the most exact rule counts; Trash first and never a deletion; a star, a hold and Drafts are never touched; a dry run is the default
create or replace function public.ent_keep_sweep292(p_org uuid default null, p_apply boolean default false) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare n int := 0; o uuid; k int; begin
  for o in select distinct org_id from public.org_keep292 where p_org is null or org_id = p_org loop
    if not public.crm_may291(o, 'enterprise.custom_data_retention_policies_per_folder_and') then continue; end if;
    with h as (select t.id from public.mail_threads t cross join lateral (select r.days from public.org_keep292 r where r.org_id = o and r.mailbox in ('*', lower(coalesce(t.mailbox_address, ''))) and r.folder in ('*', t.folder::text) order by (r.mailbox <> '*') desc, (r.folder <> '*') desc limit 1) r
      where t.org_id = o and t.folder::text in ('inbox', 'archive', 'sent') and not coalesce(t.starred, false) and t.last_message_at < now() - make_interval(days => r.days) and not public.ent_held292(o, t.from_address) order by t.last_message_at limit 500 for update of t skip locked),
    u as (update public.mail_threads t set folder = 'trash' from h where t.id = h.id and p_apply returning t.id) select case when p_apply then (select count(*) from u) else (select count(*) from h) end into k;
    n := n + k; if p_apply and k > 0 then perform public.crm_log291(o, 'keeping.moved', 'the clock', null, jsonb_build_object('conversations', k)); end if;
  end loop; return jsonb_build_object('ok', true, 'moved', n, 'dry_run', not p_apply); end $$
$s0066$;
      if ax_done < 66 then ax_done := 66; end if;
    end if;
  end if;
  -- step 67 of 93
  if not ax_stop and (ax_done < 67) then
    if ax_done < 67 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0067$-- 10) THE EVERYDAY LINES: views, reminders, daily mail, search, forms, teams, field rights, own objects ----------------------------------------------------------------------------------------------------------
create or replace function public.ent_views292(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.advanced_filters_and_saved_views_on_the'); org uuid; ts jsonb := coalesce(p -> 'tests', '[]'); vid uuid := public.crm_uuid291(coalesce(p ->> 'delete', p ->> 'id')); srt text := coalesce(p ->> 'sort', 'updated'); hd text[];
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; hd := public.ent_hidden292(org, c ->> 'role', 'deal');
  if p ? 'delete' then delete from public.crm_views292 where id = vid and org_id = org and who = c ->> 'email'; return case when found then '{"ok":true}'::jsonb else public.crm_no291('not_found') end; end if;
  if p ? 'open' then select tests, sort into ts, srt from public.crm_views292 where id = public.crm_uuid291(p ->> 'open') and org_id = org and (who = c ->> 'email' or shared); if not found then return public.crm_no291('not_found'); end if; end if;
  if p ? 'tests' or p ? 'open' then
    if jsonb_typeof(ts) <> 'array' or jsonb_array_length(ts) > 12 or exists (select 1 from jsonb_array_elements(ts) x where not coalesce(public.crm_test_ok291(x), false)) or srt not in ('updated', 'value', 'title', 'next') then return public.crm_no291('rule_not_understood'); end if;
    -- a filter on a hidden field would give it away
    if exists (select 1 from jsonb_array_elements(ts) x where x ->> 'field' = any (hd)) or (srt = 'value' and 'value' = any (hd)) then return public.crm_no291('field_is_hidden'); end if;
    if p ? 'name' then
      if length(btrim(coalesce(p ->> 'name', ''))) not between 1 and 80 then return public.crm_no291('name_needed'); end if;
      if (select count(*) from public.crm_views292 where org_id = org and who = c ->> 'email') >= 100 then return public.crm_no291('too_many_keys'); end if;
      insert into public.crm_views292 (org_id, who, name, tests, sort, shared) values (org, c ->> 'email', btrim(p ->> 'name'), ts, srt, coalesce((p ->> 'shared')::boolean, false)) on conflict (org_id, who, name) do update set tests = excluded.tests, sort = excluded.sort, shared = excluded.shared;
    end if;
    return jsonb_build_object('ok', true, 'deals', (select coalesce(jsonb_agg(z.j), '[]') from (select public.ent_strip292(jsonb_build_object('id', d.id, 'title', d.title, 'company', d.company, 'email', d.contact_email, 'stage', d.stage::text, 'value', d.value, 'currency', d.currency, 'owner', d.owner, 'next_step_due', d.next_step_due, 'custom', d.custom, 'updated_at', d.updated_at), hd) j from public.crm_deals d
      cross join lateral (select jsonb_build_object('name', d.title, 'company', d.company, 'stage', d.stage::text, 'owner', d.owner, 'value', d.value, 'custom', d.custom, 'email', d.contact_email, 'last_days', (extract(epoch from now() - d.updated_at) / 86400)::int, 'tags', '[]'::jsonb) r) q
      where d.org_id = org and (d.pipeline_id is null or d.pipeline_id <> all (public.ent_hidden_pipes292(org, c ->> 'email', c ->> 'role'))) and not exists (select 1 from jsonb_array_elements(ts) x where not coalesce(public.crm_test291(q.r, x), false))
      order by case when srt = 'value' then d.value end desc nulls last, case when srt = 'title' then lower(d.title) end, case when srt = 'next' then d.next_step_due end nulls last, d.updated_at desc limit 500) z));
  end if;
  return jsonb_build_object('ok', true, 'views', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'name', name, 'tests', tests, 'sort', sort, 'shared', shared, 'mine', who = c ->> 'email') order by name), '[]') from public.crm_views292 where org_id = org and (who = c ->> 'email' or shared)));
end $$
$s0067$;
      if ax_done < 67 then ax_done := 67; end if;
    end if;
  end if;
  -- step 68 of 93
  if not ax_stop and (ax_done < 68) then
    if ax_done < 68 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0068$create or replace function public.ent_reminders292(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.follow_up_reminders_per_contact_and_per', p ? 'words' or p ? 'done'); org uuid; em text := public.crm_mail291(p ->> 'email'); d uuid := public.crm_uuid291(p ->> 'deal_id'); t timestamptz; f timestamptz; z timestamptz;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  begin t := (p ->> 'due_at')::timestamptz; f := coalesce((p ->> 'from')::timestamptz, now() - interval '30 days'); z := least(coalesce((p ->> 'to')::timestamptz, now() + interval '60 days'), f + interval '370 days'); exception when others then return public.crm_no291('due_date_needed'); end;
  if p ? 'done' then update public.crm_reminders292 set done_at = now() where id = public.crm_uuid291(p ->> 'done') and org_id = org and who = c ->> 'email' and done_at is null; if not found then return public.crm_no291('not_found'); end if;
  elsif p ? 'words' then
    if d is not null and not exists (select 1 from public.crm_deals where id = d and org_id = org) then return public.crm_no291('deal_not_found'); end if;
    if em is null and d is null then return public.crm_no291('contact_or_deal_needed'); end if;
    if t is null or t < now() - interval '1 hour' or t > now() + interval '3 years' then return public.crm_no291('due_date_needed'); end if;
    if length(btrim(coalesce(p ->> 'words', ''))) not between 1 and 300 then return public.crm_no291('note_is_empty_or_too_long'); end if;
    insert into public.crm_reminders292 (org_id, who, email, deal_id, words, due_at) values (org, c ->> 'email', em, d, btrim(p ->> 'words'), t);
  end if;
  return jsonb_build_object('ok', true, 'from', f, 'to', z, 'items', (select coalesce(jsonb_agg(q.j order by q.at), '[]') from (
    select due_at at, jsonb_build_object('kind', 'reminder', 'id', id, 'words', words, 'email', email, 'deal_id', deal_id, 'at', due_at, 'done', done_at is not null) j from public.crm_reminders292 where org_id = org and who = c ->> 'email' and due_at between f and z
    union all select next_step_due, jsonb_build_object('kind', 'next step', 'id', id, 'words', coalesce(nullif(next_step, ''), title), 'email', contact_email, 'deal_id', id, 'at', next_step_due, 'done', false) from public.crm_deals where org_id = org and lower(owner) = c ->> 'email' and stage not in ('won', 'lost') and next_step_due between f and z order by 1 limit 1000) q));
end $$
$s0068$;
      if ax_done < 68 then ax_done := 68; end if;
    end if;
  end if;
  -- step 69 of 93
  if not ax_stop and (ax_done < 69) then
    if ax_done < 69 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0069$create or replace function public.ent_digest292(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.daily_email_digest_of_your_pipeline_and'); org uuid; h int := case when coalesce(p ->> 'hour', '') ~ '^\d{1,2}$' then (p ->> 'hour')::int else 8 end; z text := coalesce(p ->> 'tz', 'UTC');
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p ->> 'is_on' in ('true', 'false') then
    if h not between 0 and 23 then return public.crm_no291('hours_not_possible'); end if; if not exists (select 1 from pg_timezone_names where name = z) then return public.crm_no291('time_zone_not_known'); end if;
    insert into public.crm_digests292 (org_id, who, tz, hour, is_on, last_day) values (org, c ->> 'email', z, h, (p ->> 'is_on')::boolean, (now() at time zone z)::date) on conflict (org_id, who) do update set tz = excluded.tz, hour = excluded.hour, is_on = excluded.is_on;
  end if;
  return jsonb_build_object('ok', true, 'daily_mail', (select jsonb_build_object('is_on', is_on, 'hour', hour, 'tz', tz) from public.crm_digests292 where org_id = org and who = c ->> 'email'));
end $$
$s0069$;
      if ax_done < 69 then ax_done := 69; end if;
    end if;
  end if;
  -- step 70 of 93
  if not ax_stop and (ax_done < 70) then
    if ax_done < 70 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0070$create or replace function public.ent_search292(p_user uuid, p_q text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public set statement_timeout = '5s' as $$
declare c jsonb := public.crm_in291(p_user, 'crm.search_across_contacts_deals_emails_and_notes'); org uuid; q text := btrim(regexp_replace(coalesce(p_q, ''), '[[:cntrl:]]', '', 'g')); k text; me text; al boolean;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; me := c ->> 'email'; al := (c ->> 'manager')::boolean;
  if length(q) not between 2 and 100 then return public.crm_no291('write_two_letters'); end if;
  k := '%' || replace(replace(replace(q, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  return jsonb_build_object('ok', true,
    'contacts', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'name', display_name, 'email', primary_address)), '[]') from (select * from public.contacts where org_id = org and (display_name ilike k or primary_address ilike k or company_domain ilike k) order by (select s.last_contact_at from public.contact_stats s where s.contact_id = contacts.id) desc nulls last limit 20) x),
    'deals', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'title', title, 'company', company, 'stage', stage)), '[]') from (select * from public.crm_deals where org_id = org and (title ilike k or company ilike k or contact_email ilike k) and (pipeline_id is null or pipeline_id <> all (public.ent_hidden_pipes292(org, me, c ->> 'role'))) order by updated_at desc limit 20) x),
    'notes', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'email', email, 'deal_id', deal_id, 'words', left(body, 160), 'by', author)), '[]') from (select * from public.crm_notes291 where org_id = org and body ilike k order by created_at desc limit 20) x),
    -- the subject line only, and only of the person's own mailboxes and the shared ones
    'mails', (select coalesce(jsonb_agg(jsonb_build_object('thread_id', id, 'subject', subject, 'from', from_address, 'at', last_message_at)), '[]') from (select * from public.mail_threads t where t.org_id = org and (t.subject ilike k or t.from_address ilike k) and (lower(t.mailbox_address) = me or exists (select 1 from public.crm_inbox291 i where i.org_id = org and i.address = lower(t.mailbox_address))) order by last_message_at desc limit 20) x));
end $$
$s0070$;
      if ax_done < 70 then ax_done := 70; end if;
    end if;
  end if;
  -- step 71 of 93
  if not ax_stop and (ax_done < 71) then
    if ax_done < 71 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0071$create or replace function public.ent_form292(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.form_auto_responder_emails', p ? 'subject'); org uuid; f public.crm_forms; begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p ? 'subject' then
    select * into f from public.crm_forms where id = public.crm_uuid291(p ->> 'form_id') and org_id = org; if not found then return public.crm_no291('not_found'); end if;
    if length(btrim(coalesce(p ->> 'subject', ''))) not between 1 and 200 or length(btrim(coalesce(p ->> 'body', ''))) not between 1 and 5000 then return public.crm_no291('name_and_text_needed'); end if;
    if not exists (select 1 from public.mail_accounts where org_id = org and lower(address) = c ->> 'email') then return public.crm_no291('address_not_in_company'); end if;
    insert into public.crm_form_extra292 as e (form_id, org_id, answer_subject, answer_body, is_on, on_from, sender) values (f.id, org, btrim(p ->> 'subject'), p ->> 'body', coalesce((p ->> 'is_on')::boolean, true), now(), c ->> 'email')
      on conflict (form_id) do update set answer_subject = excluded.answer_subject, answer_body = excluded.answer_body, is_on = excluded.is_on, on_from = case when e.is_on then e.on_from else now() end, sender = excluded.sender;
  end if;
  return jsonb_build_object('ok', true, 'forms', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'name', x.name, 'active', x.active, 'views', coalesce(e.views, 0), 'sent', x.submissions, 'percent', case when coalesce(e.views, 0) > 0 then round(100.0 * least(x.submissions, e.views) / e.views, 1) end, 'answer', case when e.answer_subject is not null then jsonb_build_object('subject', e.answer_subject, 'body', e.answer_body, 'is_on', e.is_on) end,
    'days', (select coalesce(jsonb_agg(jsonb_build_object('day', y.day, 'views', y.views, 'sent', (select count(*) from public.crm_leads l where l.org_id = org and l.source = 'form:' || x.slug and l.created_at::date = y.day)) order by y.day), '[]') from public.crm_form_days292 y where y.form_id = x.id and y.day > current_date - 30)) order by x.name), '[]') from public.crm_forms x left join public.crm_form_extra292 e on e.form_id = x.id where x.org_id = org)); end $$
$s0071$;
      if ax_done < 71 then ax_done := 71; end if;
    end if;
  end if;
  -- step 72 of 93
  if not ax_stop and (ax_done < 72) then
    if ax_done < 72 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0072$create or replace function public.ent_form_seen292(p_slug text) returns void language plpgsql security definer set search_path = pg_catalog, public as $$
declare f record; begin select id, org_id into f from public.crm_forms where slug = p_slug and active and org_id is not null; if not found then return; end if;
  insert into public.crm_form_extra292 as e (form_id, org_id, views) values (f.id, f.org_id, 1) on conflict (form_id) do update set views = e.views + 1;
  insert into public.crm_form_days292 as y (form_id, day, views) values (f.id, current_date, 1) on conflict (form_id, day) do update set views = y.views + 1; end $$
$s0072$;
      if ax_done < 72 then ax_done := 72; end if;
    end if;
  end if;
  -- step 73 of 93
  if not ax_stop and (ax_done < 73) then
    if ax_done < 73 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0073$create or replace function public.ent_hidden_pipes292(p_org uuid, p_email text, p_role text) returns uuid[] language sql stable security definer set search_path = pg_catalog, public as $$
  select case when p_role in ('owner', 'admin') then '{}' else coalesce(array_agg(distinct t.pipeline_id) filter (where not exists (select 1 from public.crm_pipe_teams292 y join public.crm_groups291 g on g.id = y.group_id where y.pipeline_id = t.pipeline_id and lower(p_email) = any (g.people))), '{}') end from public.crm_pipe_teams292 t where t.org_id = p_org $$
$s0073$;
      if ax_done < 73 then ax_done := 73; end if;
    end if;
  end if;
  -- step 74 of 93
  if not ax_stop and (ax_done < 74) then
    if ax_done < 74 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0074$create or replace function public.ent_rights292(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; pid uuid := public.crm_uuid291(p ->> 'pipeline_id'); fid uuid := public.crm_uuid291(p ->> 'field_id'); gs uuid[]; ps uuid[]; se text[];
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p ? 'teams' or p ? 'see' or p ? 'pipelines' then
    if c ->> 'role' not in ('owner', 'admin') then return public.crm_no291('managers_only'); end if;
    if p ? 'teams' then
      if not public.crm_may291(org, 'crm.multi_team_management_with_separate_pipelines_per') then return public.crm_no291('not_in_this_package'); end if;
      gs := array(select public.crm_uuid291(x) from jsonb_array_elements_text(p -> 'teams') x);
      if not exists (select 1 from public.crm_pipelines where id = pid and scope = org::text) or exists (select 1 from unnest(gs) g where not exists (select 1 from public.crm_groups291 where id = g and org_id = org)) then return public.crm_no291('not_found'); end if;
      delete from public.crm_pipe_teams292 where pipeline_id = pid and org_id = org; insert into public.crm_pipe_teams292 select pid, g, org from unnest(gs) g on conflict do nothing;
    elsif p ? 'see' then
      if not public.crm_may291(org, 'crm.field_level_permissions_hide_sensitive_fields_by') then return public.crm_no291('not_in_this_package'); end if;
      se := array(select distinct x from jsonb_array_elements_text(p -> 'see') x union select 'owner');
      if coalesce(p ->> 'entity', '') not in ('deal', 'lead') or coalesce(p ->> 'field', '') !~ '^(value|custom\.[a-z][a-z0-9_]{0,29})$' or not se <@ array['owner', 'admin', 'manager', 'member', 'viewer'] then return public.crm_no291('rule_not_understood'); end if;
      if se @> array['owner', 'admin', 'manager', 'member', 'viewer'] then delete from public.crm_field_rules292 where org_id = org and entity = p ->> 'entity' and field = p ->> 'field';
      else insert into public.crm_field_rules292 values (org, p ->> 'entity', p ->> 'field', se) on conflict (org_id, entity, field) do update set see = excluded.see; end if;
    else
      if not public.crm_may291(org, 'crm.custom_pipeline_fields_per_pipeline') then return public.crm_no291('not_in_this_package'); end if;
      ps := array(select public.crm_uuid291(x) from jsonb_array_elements_text(p -> 'pipelines') x);
      if not exists (select 1 from public.crm_field_defs where id = fid and scope = org::text and entity = 'deal') or exists (select 1 from unnest(ps) g where not exists (select 1 from public.crm_pipelines where id = g and scope = org::text)) then return public.crm_no291('not_found'); end if;
      delete from public.crm_field_pipes292 where field_id = fid and org_id = org; insert into public.crm_field_pipes292 select fid, g, org from unnest(ps) g on conflict do nothing;
    end if;
    perform public.crm_log291(org, 'rights.saved', c ->> 'email', coalesce(pid::text, p ->> 'field', fid::text), p - 'org_id');
  end if;
  return jsonb_build_object('ok', true, 'hidden_pipelines', to_jsonb(public.ent_hidden_pipes292(org, c ->> 'email', c ->> 'role')), 'hidden_deal_fields', to_jsonb(public.ent_hidden292(org, c ->> 'role', 'deal')), 'hidden_lead_fields', to_jsonb(public.ent_hidden292(org, c ->> 'role', 'lead')),
    'fields_of_pipelines', (select coalesce(jsonb_object_agg(field_id, ids), '{}') from (select field_id, jsonb_agg(pipeline_id) ids from public.crm_field_pipes292 where org_id = org group by 1) x),
    'teams', case when c ->> 'role' in ('owner', 'admin') then (select coalesce(jsonb_agg(jsonb_build_object('pipeline_id', pipeline_id, 'group_id', group_id)), '[]') from public.crm_pipe_teams292 where org_id = org) end, 'rules', case when c ->> 'role' in ('owner', 'admin') then (select coalesce(jsonb_agg(to_jsonb(r) - 'org_id'), '[]') from public.crm_field_rules292 r where org_id = org) end);
end $$
$s0074$;
      if ax_done < 74 then ax_done := 74; end if;
    end if;
  end if;
  -- step 75 of 93
  if not ax_stop and (ax_done < 75) then
    if ax_done < 75 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0075$create or replace function public.ent_vals_ok292(p_fields jsonb, p_vals jsonb) returns boolean language sql immutable set search_path = pg_catalog as $$
  select jsonb_typeof(p_vals) = 'object' and not exists (select 1 from jsonb_each(p_vals) v where not exists (select 1 from jsonb_array_elements(p_fields) f where f ->> 'key' = v.key and case f ->> 'kind' when 'number' then v.value #>> '{}' ~ '^-?\d{1,15}(\.\d{1,6})?$' when 'date' then v.value #>> '{}' ~ '^\d{4}-\d{2}-\d{2}$' when 'yesno' then jsonb_typeof(v.value) = 'boolean' else jsonb_typeof(v.value) = 'string' and length(v.value #>> '{}') <= 2000 end))
    and not exists (select 1 from jsonb_array_elements(p_fields) f where (f ->> 'required')::boolean is true and coalesce(btrim(p_vals ->> (f ->> 'key')), '') = '') $$
$s0075$;
      if ax_done < 75 then ax_done := 75; end if;
    end if;
  end if;
  -- step 76 of 93
  if not ax_stop and (ax_done < 76) then
    if ax_done < 76 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0076$create or replace function public.ent_objects292(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.custom_objects_track_anything_beyond_contacts_and', p ? 'fields' or p ? 'vals' or p ? 'delete_row'); org uuid; o public.crm_objects292; f jsonb := p -> 'fields'; oid uuid := public.crm_uuid291(p ->> 'object_id'); rid uuid := public.crm_uuid291(coalesce(p ->> 'delete_row', p ->> 'row_id')); d uuid := public.crm_uuid291(p ->> 'deal_id');
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p ? 'fields' then
    if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
    if length(btrim(coalesce(p ->> 'name', ''))) not between 1 and 60 then return public.crm_no291('name_needed'); end if;
    if jsonb_typeof(f) <> 'array' or jsonb_array_length(f) not between 1 and 40 or exists (select 1 from jsonb_array_elements(f) x where coalesce(x ->> 'key', '') !~ '^[a-z][a-z0-9_]{0,29}$' or length(btrim(coalesce(x ->> 'label', ''))) not between 1 and 60 or coalesce(x ->> 'kind', '') not in ('text', 'number', 'date', 'yesno')) or (select count(distinct x ->> 'key') from jsonb_array_elements(f) x) <> jsonb_array_length(f) then return public.crm_no291('rule_not_understood'); end if;
    if oid is null then if (select count(*) from public.crm_objects292 where org_id = org) >= 50 then return public.crm_no291('too_many_keys'); end if; insert into public.crm_objects292 (org_id, name, fields, by_who) values (org, btrim(p ->> 'name'), f, c ->> 'email') returning id into oid;
    else update public.crm_objects292 set name = btrim(p ->> 'name'), fields = f where id = oid and org_id = org; if not found then return public.crm_no291('not_found'); end if; end if;
  end if;
  if oid is not null then
    select * into o from public.crm_objects292 where id = oid and org_id = org; if not found then return public.crm_no291('not_found'); end if;
    if p ? 'delete_row' then delete from public.crm_object_rows292 where id = rid and org_id = org and object_id = oid; if not found then return public.crm_no291('not_found'); end if;
    elsif p ? 'vals' then
      if not coalesce(public.ent_vals_ok292(o.fields, p -> 'vals'), false) then return public.crm_no291('rule_not_understood'); end if;
      if d is not null and not exists (select 1 from public.crm_deals where id = d and org_id = org) then return public.crm_no291('deal_not_found'); end if;
      if rid is null then insert into public.crm_object_rows292 (org_id, object_id, email, deal_id, vals, by_who) values (org, oid, public.crm_mail291(p ->> 'email'), d, p -> 'vals', c ->> 'email') returning id into rid;
      else update public.crm_object_rows292 set vals = p -> 'vals', email = public.crm_mail291(p ->> 'email'), deal_id = d, version = version + 1, updated_at = now(), by_who = c ->> 'email' where id = rid and org_id = org and object_id = oid and version = coalesce(nullif(p ->> 'version', '')::int, -1); if not found then return public.crm_no291('someone_changed_it'); end if; end if;
    end if;
    return jsonb_build_object('ok', true, 'object', to_jsonb(o) - 'org_id', 'row_id', rid, 'rows', (select coalesce(jsonb_agg(to_jsonb(r) - 'org_id' - 'object_id'), '[]') from (select * from public.crm_object_rows292 where object_id = oid and org_id = org order by updated_at desc limit 500) r));
  end if;
  return jsonb_build_object('ok', true, 'objects', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'name', name, 'fields', fields, 'rows', (select count(*) from public.crm_object_rows292 r where r.object_id = x.id)) order by name), '[]') from public.crm_objects292 x where org_id = org));
exception when unique_violation then return public.crm_no291('name_is_used');
end $$
$s0076$;
      if ax_done < 76 then ax_done := 76; end if;
    end if;
  end if;
  -- step 77 of 93
  if not ax_stop and (ax_done < 77) then
    if ax_done < 77 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0077$-- 10b) THE COMMAND CENTRE (his 29 Dec 2026 10:40 word: ANEXOChat becomes the nervous system of the CRM: every deal, mail, call and alert in one place). The stream works today; the room of ANEXOChat stands reserved and says coming soon ----
create or replace function public.ent_center292(p_user uuid, p jsonb) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public set statement_timeout = '5s' as $$
declare c jsonb := public.crm_in291(p_user, 'crm.team_activity_feed_who_did_what_when'); org uuid; me text; mg boolean; b timestamptz; hp uuid[]; hd text[]; ks text[] := case when jsonb_typeof(p -> 'kinds') = 'array' then array(select jsonb_array_elements_text(p -> 'kinds')) end;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; me := c ->> 'email'; mg := (c ->> 'manager')::boolean; hp := public.ent_hidden_pipes292(org, me, c ->> 'role'); hd := public.ent_hidden292(org, c ->> 'role', 'deal');
  begin b := coalesce((p ->> 'before')::timestamptz, now() + interval '1 minute'); exception when others then return public.crm_no291('rule_not_understood'); end;
  return jsonb_build_object('ok', true, 'items', (select coalesce(jsonb_agg(z.j order by z.at desc), '[]') from (select * from (
      (select at, jsonb_build_object('kind', 'alert', 'at', at, 'words', words, 'ref', ref, 'new', read_at is null) j, 'alert' k from public.crm_alerts291 where org_id = org and person = me and at < b order by at desc limit 100)
      union all (select called_at, jsonb_build_object('kind', 'call', 'at', called_at, 'who', actor, 'email', email, 'deal_id', deal_id, 'words', direction || ' ' || outcome), 'call' from public.crm_calls291 x where org_id = org and called_at < b and (mg or actor = me) order by called_at desc limit 100)
      union all (select updated_at, jsonb_build_object('kind', 'deal', 'at', updated_at, 'who', owner, 'deal_id', id, 'words', title || ': ' || stage) || case when 'value' = any (hd) then '{}'::jsonb else jsonb_build_object('value', value, 'currency', currency) end, 'deal' from public.crm_deals where org_id = org and updated_at < b and (pipeline_id is null or pipeline_id <> all (hp)) order by updated_at desc limit 100)
      union all (select last_message_at, jsonb_build_object('kind', 'mail', 'at', last_message_at, 'thread_id', id, 'from', from_address, 'words', subject), 'mail' from public.mail_threads t where t.org_id = org and last_message_at < b and (lower(t.mailbox_address) = me or exists (select 1 from public.crm_inbox291 i where i.org_id = org and i.address = lower(t.mailbox_address))) order by last_message_at desc limit 100)
      union all (select l.at, jsonb_build_object('kind', 'record', 'at', l.at, 'who', l.actor, 'words', l.kind, 'ref', l.target), 'record' from public.crm_sales_log291 l where org_id = org and l.at < b and mg order by seq desc limit 100)) y where ks is null or y.k = any (ks) order by at desc limit 100) z),
    'room', jsonb_build_object('name', 'ANEXOChat', 'state', case when exists (select 1 from public.crm_rooms292 where org_id = org and kind = 'company' and channel_id is not null) then 'open' else 'coming soon' end, 'will_hold', jsonb_build_array('messages', 'video calls', 'files', 'live alerts')));
end $$
$s0077$;
      if ax_done < 77 then ax_done := 77; end if;
    end if;
  end if;
  -- step 78 of 93
  if not ax_stop and (ax_done < 78) then
    if ax_done < 78 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0078$-- 11) THE CLOCK OF THIS FILE (once a minute) ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.ent_tick292() returns jsonb language plpgsql security definer set search_path = pg_catalog, public set statement_timeout = '50s' as $$
declare r record; n1 int := 0; n2 int := 0; n3 int := 0; n4 int := 0; f int := 0; g uuid; w text; b text;
begin
  if not pg_try_advisory_xact_lock(hashtextextended('ent_tick292', 0)) then return '{"ok":true,"busy":true}'; end if;
  perform public.ent_beat292(array['engine', 'database']);
  for r in update public.crm_reminders292 set told_at = now() where id in (select id from public.crm_reminders292 where done_at is null and told_at is null and due_at <= now() order by due_at limit 500 for update skip locked) returning * loop perform public.crm_tell291(r.org_id, r.who, 'reminder', r.words, coalesce(r.deal_id::text, r.email), 'remind:' || r.id); n1 := n1 + 1; end loop;
  for r in select d.*, (now() at time zone d.tz) lt from public.crm_digests292 d where d.is_on and (d.last_day is null or d.last_day < (now() at time zone d.tz)::date) and extract(hour from now() at time zone d.tz) >= d.hour limit 500 loop
    begin
      update public.crm_digests292 set last_day = r.lt::date where org_id = r.org_id and who = r.who;
      if not public.crm_member291(r.org_id, r.who) or not public.crm_may291(r.org_id, 'crm.daily_email_digest_of_your_pipeline_and') then continue; end if;
      select string_agg(x, E'\n') into w from (select '- ' || coalesce(nullif(next_step, ''), title) || ' (' || title || ')' x from public.crm_deals where org_id = r.org_id and lower(owner) = r.who and stage not in ('won', 'lost') and next_step_due < (r.lt::date + 1)::timestamp at time zone r.tz order by next_step_due limit 20) q;
      select string_agg(x, E'\n') into b from (select '- ' || words x from public.crm_reminders292 where org_id = r.org_id and who = r.who and done_at is null and due_at < (r.lt::date + 1)::timestamp at time zone r.tz order by due_at limit 20) q;
      if w is null and b is null then continue; end if; -- an empty day sends nothing
      if public.crm_out291(r.org_id, 'report', r.who, r.who, 'Your day', 'Good morning.' || coalesce(E'\n\nNext steps that are due:\n' || w, '') || coalesce(E'\n\nReminders:\n' || b, ''), 'day:' || r.who || ':' || r.lt::date) is not null then n2 := n2 + 1; end if;
    exception when others then f := f + 1; end;
  end loop;
  for r in select e.*, l.id lead, l.email em, l.org_id lo from public.crm_form_extra292 e join public.crm_forms x on x.id = e.form_id and x.active join public.crm_leads l on l.org_id = e.org_id and l.source = 'form:' || x.slug and l.created_at >= e.on_from and l.created_at > now() - interval '1 day' where e.is_on and not exists (select 1 from public.crm_outbox291 o where o.org_id = e.org_id and o.once_key = 'form:' || l.id) limit 200 loop
    -- one answer to one address in a day, whatever is typed into the form, so the form can not be used to flood somebody
    if public.crm_may291(r.org_id, 'crm.form_auto_responder_emails') and public.crm_mail291(r.em) is not null and not exists (select 1 from public.crm_outbox291 o where o.org_id = r.org_id and o.kind = 'form' and o.rcpt = lower(r.em) and o.created_at > now() - interval '1 day') then perform public.crm_out291(r.org_id, 'form', r.sender, lower(r.em), r.answer_subject, r.answer_body, 'form:' || r.lead); n3 := n3 + 1; end if;
  end loop;
  for r in select l.id, l.org_id, l.email, l.source, l.custom from public.crm_leads l where l.created_at > now() - interval '1 day' and l.org_id in (select org_id from public.crm_groups291 where cardinality(territory) + cardinality(source) > 0) and not exists (select 1 from public.crm_lead_given292 x where x.lead_id = l.id) order by l.created_at limit 300 loop
    g := null; if public.crm_may291(r.org_id, 'crm.deal_assignment_rules_by_territory_or_source') then
      select x.id into g from public.crm_groups291 x where x.org_id = r.org_id and (exists (select 1 from unnest(x.source) s where lower(r.source) = lower(s) or lower(r.source) like lower(s) || ':%') or exists (select 1 from unnest(x.territory) t where lower(r.email) like '%.' || lower(ltrim(t, '.')) or lower(r.custom ->> 'country') = lower(t))) order by x.created_at limit 1; end if;
    insert into public.crm_lead_given292 (lead_id, org_id, group_id) values (r.id, r.org_id, g) on conflict do nothing;
    if g is not null then w := public.crm_group_next291(r.org_id, g); if w is not null then update public.crm_leads set owner = w where id = r.id; perform public.crm_tell291(r.org_id, w, 'given', 'A new lead was given to you: ' || r.email, r.id::text, 'lead:' || r.id); n4 := n4 + 1; end if; end if;
  end loop;
  return jsonb_build_object('ok', true, 'reminders', n1, 'daily', n2, 'answers', n3, 'given', n4, 'events', public.ent_events_fill292(), 'skipped', f);
end $$
$s0078$;
      if ax_done < 78 then ax_done := 78; end if;
    end if;
  end if;
  -- step 79 of 93
  if not ax_stop and (ax_done < 79) then
    if ax_done < 79 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0079$-- 12) CENSUS, DRIFT, GUARD, RIGHTS --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.ent_doors292() returns text[] language sql immutable set search_path = pg_catalog as $$ select array['ent_net_ok292', 'ent_net_refused292', 'ent_networks292', 'ent_place292', 'ent_sealed_set292', 'ent_sealed_get292', 'ent_api_keys292', 'ent_api_read292', 'ent_export292', 'ent_events292', 'ent_event_take292', 'ent_event_done292', 'ent_brand292', 'ent_brand_of292', 'ent_companies292', 'ent_beat292', 'ent_uptime292',
  'ent_hold292', 'ent_keep292', 'ent_keep_sweep292', 'ent_views292', 'ent_reminders292', 'ent_digest292', 'ent_search292', 'ent_form292', 'ent_form_seen292', 'ent_rights292', 'ent_objects292', 'ent_center292', 'ent_tick292', 'ent_census292'] $$
$s0079$;
      if ax_done < 79 then ax_done := 79; end if;
    end if;
  end if;
  -- step 80 of 93
  if not ax_stop and (ax_done < 80) then
    if ax_done < 80 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0080$create or replace function public.ent_drift292() returns table (what text) language sql stable security definer set search_path = pg_catalog, public as $$
  select t || ': the table is missing' from unnest(public.ent_tables292()) t where to_regclass('public.' || t) is null
  union all select t || ': the row wall is not forced' from unnest(public.ent_tables292()) t join pg_class c on c.oid = to_regclass('public.' || t) where not (c.relrowsecurity and c.relforcerowsecurity)
  union all select t || ': the deny rule is missing' from unnest(public.ent_tables292()) t where not exists (select 1 from pg_policy p where p.polrelid = to_regclass('public.' || t) and p.polname = 'deny292' and not p.polpermissive)
  union all select t || ': the wall against emptying is off' from unnest(public.ent_tables292()) t where not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = 'empty292' and g.tgenabled = 'A')
  union all select 'org_holds292: the wall against changes is off' where not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.org_holds292') and tgname = 'wall292' and tgenabled = 'A')
  union all select t || ': the legal hold wall is off' from unnest(array['contacts', 'crm_deals', 'crm_leads', 'mail_threads']) t where not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = 'hold292' and g.tgenabled = 'A')
  union all select g.table_name || ': ' || g.grantee || ' has ' || g.privilege_type from information_schema.role_table_grants g where g.table_schema = 'public' and g.table_name = any (public.ent_tables292()) and g.grantee in ('PUBLIC', 'anon', 'authenticated', 'service_role')
  union all select p.proname || ': ' || r.rolname || ' may run it' from pg_proc p cross join pg_roles r where p.pronamespace = 'public'::regnamespace and p.proname ~ '^ent_.*292$' and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'EXECUTE')
  union all select p.proname || ': the search path is open' from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^ent_.*292$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) x where x like 'search_path=%')
  union all select d || ': the door is missing' from unnest(public.ent_doors292()) d where not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = d) $$
$s0080$;
      if ax_done < 80 then ax_done := 80; end if;
    end if;
  end if;
  -- step 81 of 93
  if not ax_stop and (ax_done < 81) then
    if ax_done < 81 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0081$create or replace function public.ent_census292() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('companies_with_networks', (select count(distinct org_id) from public.org_networks292), 'keys', (select count(*) from public.org_api_keys292 where stopped_at is null and ends_at > now()), 'event_addresses', (select count(*) from public.org_event_targets292 where is_on), 'events_waiting', (select count(*) from public.org_event_out292 where state in ('queued', 'sending')),
    'holds', (select count(*) from public.org_holds292 where ended_at is null), 'reminders', (select count(*) from public.crm_reminders292 where done_at is null), 'drift', (select count(*) from public.ent_drift292())) $$
$s0081$;
      if ax_done < 81 then ax_done := 81; end if;
    end if;
  end if;
  -- step 82 of 93
  if not ax_stop and (ax_done < 82) then
    if ax_done < 82 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0082$create or replace function public.ent_ddl_guard292() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record; v text; pt text := '((ent|org|crm)_[a-z_]*292|(wall|empty|deny|hold|stage)292)';
begin
  if coalesce(current_setting('anexo.e292_install', true), '') = 'on' and pg_has_role(session_user, (select c.relowner from pg_class c where c.oid = 'public.org_holds292'::regclass), 'MEMBER') then return; end if;
  if tg_event = 'sql_drop' then for r in select * from pg_event_trigger_dropped_objects() loop if r.object_identity ~ pt then raise exception 'E292 guard: % may not be dropped outside the E292 install', r.object_identity using errcode = 'P0E92'; end if; end loop; return; end if;
  for r in select * from pg_event_trigger_ddl_commands() loop if r.object_identity ~ pt then raise exception 'E292 guard: % on % is allowed only during the E292 install', r.command_tag, r.object_identity using errcode = 'P0E92'; end if; end loop;
  if exists (select 1 from pg_event_trigger_ddl_commands() where command_tag in ('GRANT', 'ALTER TABLE', 'ALTER DEFAULT PRIVILEGES')) then select string_agg(what, '; ') into v from public.ent_drift292() d where d.what ~ '(has |may run it|wall|deny rule|not forced)' /* walls and rights only, never a missing part or a data fact, so a later install is never blocked */; if v is not null then raise exception 'E292 guard: this statement would open a right or a wall (%); it is refused', left(v, 300) using errcode = 'P0E92'; end if; end if;
end $$
$s0082$;
      if ax_done < 82 then ax_done := 82; end if;
    end if;
  end if;
  -- step 83 of 93
  if not ax_stop and (ax_done < 83) then
    if ax_done < 83 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0083$do $p$ declare al text; dr text; tb text; ro text; begin
  select string_agg(p.oid::regprocedure::text, ', '), string_agg(p.oid::regprocedure::text, ', ') filter (where p.proname = any (public.ent_doors292())) into al, dr from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^ent_.*292$';
  select string_agg('public.' || quote_ident(t), ', ') into tb from unnest(public.ent_tables292()) t; select 'public' || coalesce(', ' || string_agg(quote_ident(rolname), ', '), '') into ro from pg_roles where rolname in ('anon', 'authenticated', 'service_role');
  perform pg_temp.e292_ddl('revoke all on function ' || al || ' from ' || ro); perform pg_temp.e292_ddl('revoke all on table ' || tb || ' from ' || ro);
  if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e292_ddl('grant execute on function ' || dr || ' to service_role'); end if;
end $p$
$s0083$;
      if ax_done < 83 then ax_done := 83; end if;
    end if;
  end if;
  -- step 84 of 93
  if not ax_stop and (ax_done < 84) then
    if ax_done < 84 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0084$revoke all on function public.ent_census292() from public
$s0084$;
      if ax_done < 84 then ax_done := 84; end if;
    end if;
  end if;
  -- step 85 of 93
  if not ax_stop and (ax_done < 85) then
    if ax_done < 85 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0085$-- 13) THE PACKAGES LEARN THAT THE BACKEND STANDS (step 0 to 1, each with the door that proves it; a line whose door is missing stops the install) ----------------------------------------------------------------------
do $st$ declare x record; r jsonb; begin
  for x in select * from (values
    ('enterprise.ip_allowlisting_access_only_from_your_office', 'ent_networks292'), ('enterprise.full_audit_log_export_to_your_siem', 'ent_events_fill292'), ('enterprise.legal_hold_lock_records_from_deletion_during', 'ent_hold292'), ('enterprise.custom_data_retention_policies_per_folder_and', 'ent_keep292'), ('enterprise.multi_domain_management_one_account_many_companies', 'ent_companies292'),
    ('crm.api_access_connect_anexomail_to_any_tool', 'ent_api_read292'), ('crm.full_contact_deal_and_activity_export_api', 'ent_api_read292'), ('crm.events_fire_events_to_your_systems_on', 'ent_event_take292'), ('crm.field_level_permissions_hide_sensitive_fields_by', 'ent_rights292'), ('crm.multi_team_management_with_separate_pipelines_per', 'ent_rights292'), ('crm.portal_branding_with_your_company_logo_and', 'ent_brand292'), ('crm.custom_objects_track_anything_beyond_contacts_and', 'ent_objects292'),
    ('crm.unlimited_pipelines_stages_and_automation_rules', 'crm_pipeline_save'), ('crm.advanced_filters_and_saved_views_on_the', 'ent_views292'), ('crm.custom_pipeline_fields_per_pipeline', 'ent_rights292'), ('crm.deal_assignment_rules_by_territory_or_source', 'ent_tick292'), ('crm.export_contacts_deals_and_reports_to_csv', 'ent_export292'), ('crm.form_auto_responder_emails', 'ent_form292'), ('crm.web_form_analytics_views_submissions_conversion_rate', 'ent_form_seen292'),
    ('crm.comments_thread_per_deal_team_discussion_without', 'crm_notes_list291'), ('crm.deal_activity_timeline_with_full_history', 'crm_timeline291'), ('crm.post_call_note_form_with_structured_fields', 'crm_call_log291'), ('crm.unlimited_deal_stages_and_up_to_3', 'crm_pipeline_save'),
    ('crm.calendar_view_of_follow_ups_and_reminders', 'ent_reminders292'), ('crm.follow_up_reminders_per_contact_and_per', 'ent_reminders292'), ('crm.daily_email_digest_of_your_pipeline_and', 'ent_digest292'), ('crm.search_across_contacts_deals_emails_and_notes', 'ent_search292'), ('crm.team_activity_feed_who_did_what_when', 'ent_center292'),
    ('crm.contact_tags_and_custom_fields', 'crm_field_save'), ('crm.up_to_3_live_web_forms_at', 'crm_form_save'), ('crm.up_to_5_custom_deal_stages_one', 'crm_pipeline_save'), ('crm.visual_kanban_sales_pipeline_drag_deals_between', 'crm_ensure_default_pipeline')) v(f, d) loop
    if not exists (select 1 from pg_proc where pronamespace = 'public'::regnamespace and proname = x.d) then raise exception 'E292: % has no door %', x.f, x.d; end if;
    if not exists (select 1 from public.package_features290 where feat = x.f) then raise exception 'E292: the feature % is not in E290', x.f; end if;
    if (select stage from public.package_features290 where feat = x.f) = 0 then r := public.package_feature_stage290(x.f, 1, 'the backend of this line stands: ' || x.d || ' (his word of 29 Dec 2026)', true); if not (r ->> 'ok')::boolean then raise exception 'E292: % did not move to step 1: %', x.f, r; end if; end if;
  end loop;
end $st$
$s0085$;
      if ax_done < 85 then ax_done := 85; end if;
    end if;
  end if;
  -- step 86 of 93
  if not ax_stop and (ax_done < 86) then
    if ax_done < 86 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0086$-- 13b) HIS 29 DEC 2026 10:45 WORD: "JAB BACKEND PURA COMPLETE HOGA DEMO SCREENS KA BACKEND DATA WIRE HOGA ... SCREENS PE WOH FEATURES NAZAR AYE GA": the screens of these parts come with the same install, so they go to step 2 (live) and 3 (on the screens), one step at a time ---
do $lv$ declare f text; k int; r jsonb; begin
  -- three lines that already worked before E290: their engine doors are older than this file
  for f, k in select * from (values ('crm.bulk_contact_import_csv_upload_in_seconds: people.import and crm.leadsImport', 1), ('crm.meeting_scheduler_link_clients_book_straight_into: booking.public.book', 1), ('crm.mobile_friendly_full_crm_in_the_browser: every CRM page measured at 390 px', 1)) v(a, b) loop
    if (select stage from public.package_features290 where feat = split_part(f, ':', 1)) = 0 then
      r := public.package_feature_stage290(split_part(f, ':', 1), 1, 'worked before this file:' || split_part(f, ':', 2), true); if not (r ->> 'ok')::boolean then raise exception 'E292: % did not move to step 1: %', f, r; end if;
    end if;
  end loop;
  for f in select feat from public.package_features290 where stage in (1, 2) and area in ('crm', 'enterprise') order by feat loop
    for k in (select stage + 1 from public.package_features290 where feat = f)..3 loop
      r := public.package_feature_stage290(f, k, case k when 2 then 'live: its engine door and its screen come with one install (his word of 29 Dec 2026, 10:45)' else 'on the screens: src/components/app/tools and the CRM pages (his word of 29 Dec 2026, 10:45)' end, true);
      if not (r ->> 'ok')::boolean then raise exception 'E292: % did not move to step %: %', f, k, r; end if;
    end loop;
  end loop;
end $lv$
$s0086$;
      if ax_done < 86 then ax_done := 86; end if;
    end if;
  end if;
  -- step 87 of 93 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 87 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0087$-- 14) SELFTEST (two made-up companies, rolled back) ------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e292_ok(b boolean, what text) returns void language plpgsql as $t$ begin if b is not true then raise exception 'E292 selftest failed: %', what; end if; end $t$
$s0087$;
      if ax_done < 87 then ax_done := 87; end if;
    end if;
  end if;
  -- step 88 of 93 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 88 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0088$create or replace function pg_temp.e292_is(j jsonb, e text, what text) returns void language plpgsql as $t$ begin if j ->> 'error' is distinct from e then raise exception 'E292 selftest failed: % (got %)', what, left(j::text, 300); end if; end $t$
$s0088$;
      if ax_done < 88 then ax_done := 88; end if;
    end if;
  end if;
  -- step 89 of 93 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 89 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0089$create or replace function pg_temp.e292_no(stmt text, what text) returns void language plpgsql as $t$ begin begin execute stmt; exception when others then return; end; raise exception 'E292 selftest failed: % was not refused', what; end $t$
$s0089$;
      if ax_done < 89 then ax_done := 89; end if;
    end if;
  end if;
  -- step 90 of 93
  if not ax_stop and (ax_done < 90) then
    if ax_done < 90 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0090$do $s$
declare o uuid := gen_random_uuid(); o2 uuid := gen_random_uuid(); u uuid := gen_random_uuid(); u2 uuid := gen_random_uuid(); v uuid := gen_random_uuid(); d uuid; r jsonb; q jsonb; h text := encode(sha256('selftest292'::bytea), 'hex'); me text := 'owner292@example.test'; id1 uuid; g uuid; pp uuid; fs text := repeat('a', 60); x int; th uuid := gen_random_uuid();
begin
  perform pg_temp.e292_ok((select count(*) from public.ent_drift292()) = 0, 'a wall or a right is open: ' || coalesce((select string_agg(what, '; ') from public.ent_drift292()), ''));
  perform pg_temp.e292_ok(public.ent_ip292('::ffff:10.1.2.3') = '10.1.2.3' and public.ent_ip292('x') is null and public.ent_ip292('2001:db8::1') is not null, 'an address is read');
  perform pg_temp.e292_ok(public.ent_strip292('{"value":5,"title":"a","custom":{"margin":1,"b":2}}', array['value', 'custom.margin']) = '{"title":"a","custom":{"b":2}}', 'a hidden field leaves the answer');
  perform pg_temp.e292_ok(public.ent_vals_ok292('[{"key":"a","kind":"number","required":true}]', '{"a":"5"}') and not public.ent_vals_ok292('[{"key":"a","kind":"number"}]', '{"a":"x"}') and not public.ent_vals_ok292('[{"key":"a","kind":"text","required":true}]', '{}') and not public.ent_vals_ok292('[{"key":"a","kind":"text"}]', '{"z":"1"}'), 'own fields are checked');
  begin
    insert into auth.users (id, email) values (u, me), (u2, 'other292@example.test');
    insert into public.organisations (id, name, slug, domain, owner_id) values (o, 'Selftest 292', 'selftest-292-' || left(o::text, 8), 'a292.test', u), (o2, 'Other 292', 'other-292-' || left(o2::text, 8), 'b292.test', u2);
    insert into public.trial_accounts (user_id, plan) values (u, 'business_max'), (u2, 'business');
    if not exists (select 1 from public.org_members where org_id = o and user_id = u) then insert into public.org_members (org_id, user_id, email, role, status) values (o, u, me, 'owner', 'active'); end if;
    if not exists (select 1 from public.org_members where org_id = o2 and user_id = u2) then insert into public.org_members (org_id, user_id, email, role, status) values (o2, u2, 'other292@example.test', 'owner', 'active'); end if;
    update public.org_members set role = 'owner', status = 'active', email = case when user_id = u then me else 'other292@example.test' end where org_id in (o, o2);
    insert into auth.users (id, email) values (v, 'seller292@example.test');
    insert into public.org_members (org_id, user_id, email, role, status) values (o, v, 'seller292@example.test', 'member', 'active');
    insert into public.mail_accounts (id, org_id, address) values (gen_random_uuid(), o, me);
    insert into public.crm_deals (org_id, title, contact_email, stage, value, currency, owner, probability, custom, next_step, next_step_due) values (o, 'Deal 292', 'client292@shop.test', 'new', 900, 'GBP', me, 40, '{"margin":"33"}', 'Call', now()) returning id into d;
    -- networks: no lock-out, only the owner, a company outside the package is never blocked
    perform pg_temp.e292_ok(public.ent_net_ok292(u, '1.2.3.4'), 'without a list everyone may come in');
    perform pg_temp.e292_is(public.ent_networks292(u, '{"networks":[{"net":"10.0.0.0/8","name":"Office"}]}', '9.9.9.9'), 'you_would_lock_yourself_out', 'a list without the own address');
    perform pg_temp.e292_is(public.ent_networks292(u, '{"networks":[{"net":"0.0.0.0/0","name":"All"}]}', '9.9.9.9'), 'network_not_understood', 'the whole internet as an office');
    perform pg_temp.e292_is(public.ent_networks292(v, '{"networks":[]}', '9.9.9.9'), 'owner_only', 'a seller changing the networks');
    r := public.ent_networks292(u, '{"networks":[{"net":"9.9.9.0/24","name":"Office"}]}', '9.9.9.9'); perform pg_temp.e292_ok((r ->> 'ok')::boolean and public.ent_net_ok292(u, '::ffff:9.9.9.77') and not public.ent_net_ok292(v, '8.8.8.8') and not public.ent_net_ok292(v, 'x') and public.ent_net_ok292(u2, '8.8.8.8'), 'the list holds for this company only');
    perform pg_temp.e292_ok(public.ent_net_refused292(v, '8.8.8.8') = 1 and public.ent_net_refused292(v, '8.8.8.8') = 0 and public.ent_net_refused292(v, '9.9.9.77') = 0 and public.ent_net_refused292(u2, '8.8.8.8') = 0, 'a refused address is written once, the office and another company never');
    perform pg_temp.e292_is(public.ent_networks292(u2, '{"networks":[]}', '1.1.1.1'), 'not_in_this_package', 'a smaller package');
    -- keys
    r := public.ent_api_keys292(u, jsonb_build_object('name', 'Shop', 'key256', h, 'tail', 'abcd', 'days', '30')); perform pg_temp.e292_ok((r ->> 'ok')::boolean and r::text not like '%' || h || '%', 'a key is made and its hash is not shown');
    perform pg_temp.e292_is(public.ent_api_read292(h, '8.8.8.8', 'deals', null, 10), 'network_not_allowed', 'a key from outside the office');
    r := public.ent_api_read292(h, '9.9.9.1', 'deals', null, 10); perform pg_temp.e292_ok(jsonb_array_length(r -> 'rows') = 1, 'a key reads its own company');
    perform pg_temp.e292_is(public.ent_api_read292(repeat('0', 64), '9.9.9.1', 'deals', null, 10), 'key_not_known', 'an unknown key');
    perform pg_temp.e292_is(public.ent_api_read292(h, '9.9.9.1', 'org_members', null, 10), 'unknown_kind', 'another table by key');
    perform public.ent_api_keys292(u, jsonb_build_object('stop', (select id from public.org_api_keys292 where org_id = o))); perform pg_temp.e292_is(public.ent_api_read292(h, '9.9.9.1', 'deals', null, 10), 'key_not_known', 'a stopped key');
    -- hidden fields
    perform pg_temp.e292_ok((public.ent_rights292(u, '{"entity":"deal","field":"value","see":["owner","admin"]}') ->> 'ok')::boolean, 'a field is hidden'); perform public.ent_rights292(u, '{"entity":"deal","field":"custom.margin","see":["owner"]}');
    perform pg_temp.e292_ok(public.ent_export292(v, 'deals', null)::text not like '%900%' and public.ent_export292(v, 'deals', null)::text not like '%margin%' and public.ent_export292(u, 'deals', null)::text like '%900%', 'a seller does not get the hidden values in an export');
    perform pg_temp.e292_is(public.ent_views292(v, '{"tests":[{"field":"value","op":"at_least","value":"800"}]}'), 'field_is_hidden', 'finding out a hidden value with a filter'); perform pg_temp.e292_is(public.ent_views292(v, '{"tests":[],"sort":"value"}'), 'field_is_hidden', 'sorting by a hidden value');
    perform pg_temp.e292_ok(jsonb_array_length(public.ent_views292(u, '{"name":"Big","tests":[{"field":"value","op":"at_least","value":"800"}]}') -> 'deals') = 1, 'a saved view finds the deal');
    perform pg_temp.e292_is(public.ent_rights292(v, '{"entity":"deal","field":"value","see":["member"]}'), 'managers_only', 'a seller giving himself a right');
    -- the centre
    r := public.ent_center292(v, '{}'); perform pg_temp.e292_ok(r #>> '{room,state}' = 'coming soon' and r::text not like '%900%' and r::text like '%Deal 292%', 'the centre shows the deal, hides the value and says the room is coming soon');
    perform pg_temp.e292_ok(public.ent_center292(u2, '{}')::text not like '%Deal 292%', 'the centre of another company');
    -- sealed
    r := public.ent_sealed_set292(u, 'client292@shop.test', 'passport', null); perform pg_temp.e292_ok(r ->> 'org_id' = o::text, 'the engine learns the company of the seal'); perform public.ent_sealed_set292(u, 'client292@shop.test', 'passport', fs);
    r := public.ent_sealed_get292(u, 'client292@shop.test'); perform pg_temp.e292_ok(r #>> '{fields,0,sealed}' = fs and exists (select 1 from public.crm_looks291 where org_id = o and kind = 'sealed'), 'a sealed value comes back and the look is written'); perform pg_temp.e292_is(public.ent_sealed_get292(v, 'client292@shop.test'), 'managers_only', 'a seller opening a sealed value');
    -- hold
    perform pg_temp.e292_is(public.ent_hold292(u, '{"reason":"court case"}'), 'contact_or_deal_needed', 'a hold on nobody'); perform public.ent_hold292(u, '{"reason":"court case","email":"client292@shop.test"}');
    perform pg_temp.e292_no(format('delete from public.crm_deals where id = %L', d), 'deleting a held deal'); perform pg_temp.e292_no(format('delete from public.org_holds292 where org_id = %L', o), 'removing a hold'); perform pg_temp.e292_no(format('update public.org_holds292 set reason = %L where org_id = %L', 'other reason', o), 'rewriting a hold');
    -- keeping time
    insert into public.mail_threads (id, org_id, subject, from_address, folder, mailbox_address, last_message_at) values (th, o, 'Old 292', 'client292@shop.test', 'inbox', me, now() - interval '400 days'), (gen_random_uuid(), o, 'Old free 292', 'free@shop.test', 'inbox', me, now() - interval '400 days');
    r := public.ent_keep292(u, '{"folder":"inbox","days":"365"}'); perform pg_temp.e292_ok((r ->> 'would_move_now')::int = 1 and not exists (select 1 from public.mail_threads where org_id = o and folder::text = 'trash'), 'a dry run moves nothing and a held mail is not counted (' || r::text || ')');
    perform public.ent_keep_sweep292(o, true); perform pg_temp.e292_ok((select folder::text from public.mail_threads where id = th) = 'inbox' and (select count(*) from public.mail_threads where org_id = o and folder::text = 'trash') = 1, 'the old mail goes to Trash and the held one stays');
    perform public.ent_hold292(u, jsonb_build_object('end', (select id from public.org_holds292 where org_id = o), 'reason', 'the case is over')); perform pg_temp.e292_ok(not public.ent_held292(o, 'client292@shop.test'), 'a hold ends with a reason');
    -- event calls
    perform pg_temp.e292_is(public.ent_events292(u, jsonb_build_object('url', 'http://a.test', 'kinds', '["quote"]'::jsonb, 'sealed', fs)), 'address_not_understood', 'an open address'); r := public.ent_events292(u, jsonb_build_object('url', 'https://a292.test/in', 'kinds', '["deal.stage","rule","audit","note"]'::jsonb, 'sealed', fs)); perform pg_temp.e292_ok((r ->> 'ok')::boolean and r::text not like '%' || fs || '%', 'an address is saved and its secret is not shown');
    update public.crm_deals set stage = 'won' where id = d; r := public.ent_event_take292(10); perform pg_temp.e292_ok(jsonb_array_length(r) = 1 and r #>> '{0,body,to}' = 'won', 'the stage of a deal leaves as one call'); perform public.ent_event_done292((r #>> '{0,id}')::uuid, false, 'no answer'); perform pg_temp.e292_ok((select state from public.org_event_out292 where org_id = o) = 'queued', 'a call that failed waits');
    -- own objects, reminders, search, uptime, companies, form answer
    r := public.ent_objects292(u, '{"name":"Machines","fields":[{"key":"serial","label":"Serial","kind":"text","required":true}]}'); id1 := (r ->> 'row_id')::uuid; g := (r #>> '{object,id}')::uuid; r := public.ent_objects292(u, jsonb_build_object('object_id', g, 'vals', '{"serial":"A1"}'::jsonb)); perform pg_temp.e292_ok(jsonb_array_length(r -> 'rows') = 1, 'an own object keeps a row');
    perform pg_temp.e292_is(public.ent_objects292(u, jsonb_build_object('object_id', g, 'row_id', r ->> 'row_id', 'version', '7', 'vals', '{"serial":"A2"}'::jsonb)), 'someone_changed_it', 'an old version'); perform pg_temp.e292_is(public.ent_objects292(u2, jsonb_build_object('object_id', g)), 'not_in_this_package', 'another company and its object');
    perform public.ent_reminders292(u, jsonb_build_object('words', 'Call him', 'deal_id', d, 'due_at', now() - interval '1 minute')); perform public.ent_tick292(); perform pg_temp.e292_ok(exists (select 1 from public.crm_alerts291 where org_id = o and kind = 'reminder' and person = me), 'a reminder reaches the person');
    perform pg_temp.e292_ok(jsonb_array_length(public.ent_search292(u, 'Deal 292') -> 'deals') = 1 and jsonb_array_length(public.ent_search292(u, '%%') -> 'deals') = 0 and jsonb_array_length(public.ent_search292(u2, 'Deal 292') -> 'deals') = 0 and jsonb_array_length(public.ent_search292(v, 'Old 292') -> 'mails') = 0, 'search finds, a percent sign is only a letter, and another person finds no mail of the owner');
    perform pg_temp.e292_ok((select sum(bit_count(seen)) from public.org_uptime292 where part = 'engine') >= 1 and (public.ent_uptime292(u, 30) ->> 'ok')::boolean, 'a minute is counted');
    perform pg_temp.e292_is(public.ent_companies292(u, jsonb_build_object('org_id2', o2, 'name', 'Mine')), 'owner_only', 'putting the company of somebody else into the own group');
    insert into public.org_members (org_id, user_id, email, role, status, created_at) values (o2, u, me, 'admin', 'active', now() + interval '1 second'); perform pg_temp.e292_ok(public.crm_ctx236(u) ->> 'org_id' = o::text, 'without a choice the first company');
    update public.account_profiles set preferences = coalesce(preferences, '{}') || jsonb_build_object('active_organisation_id', o2) where user_id = u; if not found then insert into public.account_profiles (user_id, preferences, email, legal_name, display_name) values (u, jsonb_build_object('active_organisation_id', o2), me, 'x', 'x'); end if; perform pg_temp.e292_ok(public.crm_ctx236(u) ->> 'org_id' = o2::text, 'the chosen company counts'); update public.org_members set status = 'removed' where org_id = o2 and user_id = u; perform pg_temp.e292_ok(public.crm_ctx236(u) ->> 'org_id' = o::text, 'a choice never opens a company he left');
    perform pg_temp.e292_no('truncate public.org_api_keys292', 'emptying a table');
    raise exception 'E292_ROLLBACK' using errcode = 'P0R92';
  exception when sqlstate 'P0R92' then raise warning 'E292 selftest passed (whole story with refusals, rolled back)'; end;
end $s$
$s0090$;
      if ax_done < 90 then ax_done := 90; end if;
    end if;
  end if;
  -- step 91 of 93
  if not ax_stop and (ax_done < 91) then
    if ax_done < 91 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0091$do $g$ begin
  if not exists (select 1 from pg_event_trigger where evtname = 'ent_ddl292') then execute 'create event trigger ent_ddl292 on ddl_command_end execute function public.ent_ddl_guard292()'; end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'ent_drop292') then execute 'create event trigger ent_drop292 on sql_drop execute function public.ent_ddl_guard292()'; end if;
  execute 'alter event trigger ent_ddl292 enable always'; execute 'alter event trigger ent_drop292 enable always';
end $g$
$s0091$;
      if ax_done < 91 then ax_done := 91; end if;
    end if;
  end if;
  -- step 92 of 93
  if not ax_stop and (ax_done < 92) then
    if ax_done < 92 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0092$do $l$ begin if not exists (select 1 from public.org_system_ledger225 where kind = 'tools.install') then perform public.org_ledger_append225('tools.install', 'E292', jsonb_build_object('tables', cardinality(public.ent_tables292()), 'doors', cardinality(public.ent_doors292()))); end if; end $l$
$s0092$;
      if ax_done < 92 then ax_done := 92; end if;
    end if;
  end if;
  -- step 93 of 93 (session step, runs in every run)
  if not ax_stop and (true) then
    if ax_done < 93 and ax_budget is not null and clock_timestamp() - ax_t0 > ax_budget then ax_stop := true;
    else
      execute $s0093$do $sw$ begin perform set_config('anexo.e292_install', '', false); perform set_config('client_min_messages', 'notice', false); end $sw$
$s0093$;
      if ax_done < 93 then ax_done := 93; end if;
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
    execute $t0093$do $sw$ begin perform set_config('anexo.e292_install', '', false); perform set_config('client_min_messages', 'notice', false); end $sw$
$t0093$;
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
$one_e292$;
select case when j.note like 'STARTED%' or j.note = 'running' then 'E292 STARTED: the database is now running it by itself (step ' || coalesce(s.step, 0) || ' of 93). Do not press Run again. To see it: select j.name, s.step, s.total, j.note from public.sql_install_jobs j left join public.sql_install_steps s using (name);'
            when j.note like 'STOPPED%' then 'E292 ' || j.note
            when s.step >= s.total then 'E292 COMPLETE: all ' || s.total || ' steps are installed'
            else 'E292 NOT FINISHED YET: step ' || coalesce(s.step, 0) || ' of 93 is done. Run this same file again, as often as needed, until it says COMPLETE' end as result
  from (select 'E292'::text as name) n left join public.sql_install_steps s using (name) left join public.sql_install_jobs j using (name);
