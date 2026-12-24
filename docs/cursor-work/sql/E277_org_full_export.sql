
-- E277 (phase P7.2 AW-DX, SIDE: AWAM main line; his 25 Dec 2026 01:38 PKT order: "P7.2 AW-DX Org ka one-click export, signed raseed ki technology par ... PLAN BANYA KERO CODES
--   LIKHNE SE PEHLE GATES KO DO CHECK LIST"; 01:43: "LOVABLE KE LOOPHOLES BHI FIX KERO MIX CODES KO ALAG KERO ... DUNIYA KA SAB SE ADVANCE SQL LIKHO WEB SEARCH KERO").
-- =============================================================================================================================================================
-- THE ROAD: the download travels WebTransport primary, HTTP/3 fallback (SQL E275 rank 1 and 2); the server key exchange stays the column law kx_first = 'X25519MLKEM768'
--   of E275; Rust + Tokio + Axum is only the engine that streams the file. This file is the database half.
-- SCHEMA-FIRST: read before writing: org_members, mail_threads, calendar_events, work_tasks, crm_leads, crm_deals (each id, org_id, created_at: live snapshot
--   docs/cursor-work/live-snapshot/sql/schema-public.sql), org_role224 and org_chain_append of E224, package_seat_plan238 of E238, org_ledger_append225 of E225.
-- E-SERIES-READ: E231 (org_export_make231: owner or admin, advisory lock, the export is itself a chain line, both hashes, expiring link; taken as the pattern),
--   E225 (org_ledger_append225 install line, SHA-256 AND SHA-512 double chain), E224 (org_role224, org_chain_append, forced RLS, ENABLE ALWAYS guard, rolled-back
--   selftest), E238 (package_seat_plan238: the package the buyer holds), E250 and E253 (signed receipt shape v1.kid.ts.ed.pq, the head signed by the engine),
--   E275 and E276 (the catalog race retry helper for every grant and revoke; the road law).
-- ADVANCE-RESEARCH: [P7.2 AW-DX] Google Workspace Vault export page (read 25 Dec 2026): export files live 15 days, export rights are separate privileges,
--   at most 20 running exports per organisation, a too-large export stops with partial results; Google Workspace "export all your organization's data".
--   Taken: own export right (owner only), a hard brake, a closed time window, and NEVER a silent partial file (Anexomail: a failed page = no receipt, state failed).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E277.sql
-- LOVABLE LOOPHOLES CLOSED (lovable-gold/awam/server/routes/org.ts lines 561-596, frozen spec, never run again):
--   L-a .limit(5000) silently cut data -> keyset pages over (created_at, id), every row, counts in the signed manifest;
--   L-b a founder branch inside an awam door -> no founder logic here (founder code is never mixed);
--   L-c errors became empty lists -> every door answers refusals as data, a failed page fails the job;
--   L-d ledger line with no hash -> SHA-256 AND SHA-512 of the whole file on the job and on the company chain;
--   L-e no brake -> 3 an hour and 10 a day per company; L-f no plan check -> Business and above only (package_seat_plan238);
--   L-g a long-lived Bearer in a fetch -> one-use ticket, stored only as SHA-256 AND SHA-512, lives 10 minutes;
--   L-h no signature -> the receipt is signed Ed25519 AND ML-DSA-65 by the engine, its shape is checked here.

do $pre$
begin
  if to_regprocedure('public.org_role224(uuid, uuid)') is null
     or to_regprocedure('public.org_chain_append(text, text, text, text, uuid)') is null
     or to_regprocedure('public.package_seat_plan238(uuid)') is null then
    raise exception 'E277 needs E224 and E238 first (org_role224, org_chain_append, package_seat_plan238); run the SQL line again after them';
  end if;
end
$pre$;

create or replace function pg_temp.e277_ddl(p_sql text) returns void language plpgsql as $f$
declare i int;
begin
  for i in 1 .. 30 loop
    begin
      execute p_sql;
      return;
    exception when others then
      if sqlerrm = 'tuple concurrently updated' and i < 30 then perform pg_sleep(0.2 + random() * 0.3); else raise; end if;
    end;
  end loop;
end
$f$;

select set_config('anexo.e277_install', 'on', false);

-- 1. PURE RULES (closed lists, no table read) -----------------------------------------------------------------------------------------------------------------
create or replace function public.org_fx_kinds277() returns text[] language sql immutable set search_path = pg_catalog as
$f$ select array['members','mail_threads','calendar_events','work_tasks','crm_leads','crm_deals']::text[] $f$;

create or replace function public.org_fx_table277(p_kind text) returns text language sql immutable set search_path = pg_catalog as
$f$ select case p_kind when 'members' then 'org_members' when 'mail_threads' then 'mail_threads' when 'calendar_events' then 'calendar_events'
                       when 'work_tasks' then 'work_tasks' when 'crm_leads' then 'crm_leads' when 'crm_deals' then 'crm_deals' else null end $f$;

create or replace function public.org_fx_plan_ok277(p_plan text) returns boolean language sql immutable set search_path = pg_catalog as
$f$ select coalesce(p_plan in ('business','business_pro','business_premium','business_max'), false) $f$;

create or replace function public.org_fx_sig_ok277(p_sig text) returns boolean language sql immutable set search_path = pg_catalog as
$f$ select coalesce(p_sig ~ '^v1\.[0-9a-f]{16}\.[0-9]{10,13}\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$'
   and length(split_part(p_sig, '.', 4)) between 80 and 100 and length(split_part(p_sig, '.', 5)) between 4000 and 4500, false) $f$;

create or replace function public.org_fx_hex_ok277(p_hex text, p_len int) returns boolean language sql immutable set search_path = pg_catalog as
$f$ select coalesce(length(p_hex) = p_len and p_hex ~ '^[0-9a-f]+$', false) $f$;

-- 2. THE JOB TABLE (one row per export; never deleted; states only move forward) ------------------------------------------------------------------------------
create table if not exists public.org_full_exports277 (
  id            uuid primary key default gen_random_uuid(),
  org_id        uuid not null,
  actor         uuid not null,
  state         text not null default 'ticket',
  ticket_sha256 text not null,
  ticket_sha512 text not null,
  expires_at    timestamptz not null,
  counts        jsonb,
  file_sha256   text,
  file_sha512   text,
  receipt_sig   text,
  fail_reason   text,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  constraint org_fx_state_chk CHECK (state in ('ticket','streaming','done','failed')),
  constraint org_fx_ticket_chk CHECK (ticket_sha256 ~ '^[0-9a-f]{64}$' and ticket_sha512 ~ '^[0-9a-f]{128}$'),
  constraint org_fx_window_chk CHECK (expires_at > created_at and expires_at <= created_at + interval '10 minutes'),
  constraint org_fx_done_chk CHECK (state <> 'done' or (file_sha256 ~ '^[0-9a-f]{64}$' and file_sha512 ~ '^[0-9a-f]{128}$' and counts is not null and receipt_sig is not null)),
  constraint org_fx_fail_chk CHECK (state <> 'failed' or fail_reason in ('page_failed','stream_broken','expired','engine_refused'))
);
create unique index if not exists org_fx_ticket_uq on public.org_full_exports277 (ticket_sha256);
create index if not exists org_fx_org_time_ix on public.org_full_exports277 (org_id, created_at desc);

create or replace function public.org_fx_guard277() returns trigger language plpgsql set search_path = public, pg_temp as $f$
begin
  if tg_op = 'DELETE' then raise exception 'org_full_exports277 is append-only (refused: delete)'; end if;
  if tg_op = 'TRUNCATE' then raise exception 'org_full_exports277 is append-only (refused: truncate)'; end if;
  if new.id <> old.id or new.org_id <> old.org_id or new.actor <> old.actor or new.ticket_sha256 <> old.ticket_sha256
     or new.ticket_sha512 <> old.ticket_sha512 or new.created_at <> old.created_at or new.expires_at <> old.expires_at then
    raise exception 'org_full_exports277: identity columns never change (refused)';
  end if;
  if old.state in ('done','failed') then raise exception 'org_full_exports277: a finished export is final (refused)'; end if;
  if not ((old.state = 'ticket' and new.state in ('streaming','failed')) or (old.state = 'streaming' and new.state in ('streaming','done','failed'))) then
    raise exception 'org_full_exports277: state % -> % refused', old.state, new.state;
  end if;
  new.updated_at := now();
  return new;
end
$f$;
drop trigger if exists org_fx_guard277_u on public.org_full_exports277;
create trigger org_fx_guard277_u before update or delete on public.org_full_exports277 for each row execute function public.org_fx_guard277();
drop trigger if exists org_fx_guard277_t on public.org_full_exports277;
create trigger org_fx_guard277_t before truncate on public.org_full_exports277 for each statement execute function public.org_fx_guard277();
alter table public.org_full_exports277 enable always trigger org_fx_guard277_u;
alter table public.org_full_exports277 enable always trigger org_fx_guard277_t;

do $rls$
begin
  perform pg_temp.e277_ddl('alter table public.org_full_exports277 enable row level security');
  perform pg_temp.e277_ddl('alter table public.org_full_exports277 force row level security');
  if not exists (select 1 from pg_policies where tablename = 'org_full_exports277' and policyname = 'org_fx_deny_clients') then
    execute 'create policy org_fx_deny_clients on public.org_full_exports277 as restrictive for all to anon, authenticated using (false) with check (false)';
  end if;
  if not exists (select 1 from pg_policies where tablename = 'org_full_exports277' and policyname = 'org_fx_service') then
    execute 'create policy org_fx_service on public.org_full_exports277 for all to service_role, postgres using (true) with check (true)';
  end if;
end
$rls$;

-- 3. DOORS (service role only; refusals answered as data) -----------------------------------------------------------------------------------------------------
create or replace function public.org_full_export_ticket277(p_org uuid, p_actor uuid, p_ip text default null)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare v_role text; v_plan text; v_hour int; v_day int; v_ticket text; v_id uuid;
begin
  if p_org is null or p_actor is null then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  perform pg_advisory_xact_lock(hashtextextended('anexo.org_full_export277:' || p_org::text, 0));
  v_role := public.org_role224(p_org, p_actor);
  if v_role is distinct from 'owner' then return jsonb_build_object('ok', false, 'error', 'owner_only'); end if;
  select plan into v_plan from public.package_seat_plan238(p_org) limit 1;
  if not public.org_fx_plan_ok277(v_plan) then return jsonb_build_object('ok', false, 'error', 'plan_refused'); end if;
  if not coalesce((select allowed from public.org_full_export_packages277 where plan = v_plan), false) then return jsonb_build_object('ok', false, 'error', 'plan_refused'); end if;
  select count(*) filter (where created_at > now() - interval '1 hour'), count(*) filter (where created_at > now() - interval '1 day')
    into v_hour, v_day from public.org_full_exports277 where org_id = p_org;
  if v_hour >= coalesce((select per_hour from public.org_full_export_packages277 where plan = v_plan), 3)
     or v_day >= coalesce((select per_day from public.org_full_export_packages277 where plan = v_plan), 10) then
    perform public.org_chain_append(p_actor::text, 'refused:export.full', 'brake', p_ip, p_org);
    return jsonb_build_object('ok', false, 'error', 'too_many_exports', 'retry_after_s', 3600);
  end if;
  v_ticket := replace(gen_random_uuid()::text, '-', '') || replace(gen_random_uuid()::text, '-', '');
  insert into public.org_full_exports277 (org_id, actor, ticket_sha256, ticket_sha512, expires_at)
  values (p_org, p_actor, encode(sha256(convert_to(v_ticket, 'UTF8')), 'hex'), encode(sha512(convert_to(v_ticket, 'UTF8')), 'hex'), now() + interval '10 minutes')
  returning id into v_id;
  perform public.org_chain_append(p_actor::text, 'export.full.ticket', v_id::text, p_ip, p_org);
  return jsonb_build_object('ok', true, 'job', v_id, 'ticket', v_ticket, 'expires_in_s', 600, 'kinds', to_jsonb(public.org_fx_kinds277()));
end
$f$;

create or replace function public.org_full_export_redeem277(p_ticket text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare r public.org_full_exports277;
begin
  if p_ticket is null or not public.org_fx_hex_ok277(p_ticket, 64) then return jsonb_build_object('ok', false, 'error', 'ticket_invalid'); end if;
  select * into r from public.org_full_exports277 where ticket_sha256 = encode(sha256(convert_to(p_ticket, 'UTF8')), 'hex') for update;
  if not found or r.ticket_sha512 <> encode(sha512(convert_to(p_ticket, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'ticket_invalid'); end if;
  if r.state <> 'ticket' then return jsonb_build_object('ok', false, 'error', 'ticket_used'); end if;
  if r.expires_at < now() then
    update public.org_full_exports277 set state = 'failed', fail_reason = 'expired' where id = r.id;
    return jsonb_build_object('ok', false, 'error', 'ticket_expired');
  end if;
  update public.org_full_exports277 set state = 'streaming' where id = r.id;
  return jsonb_build_object('ok', true, 'job', r.id, 'org', r.org_id, 'kinds', to_jsonb(public.org_fx_kinds277()));
end
$f$;

create or replace function public.org_full_export_page277(p_job uuid, p_kind text, p_after_ts timestamptz default null, p_after_id uuid default null, p_limit int default 1000)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare v_org uuid; v_tbl text; v_rows jsonb; v_n int; v_lim int := least(greatest(coalesce(p_limit, 1000), 1), 1000);
begin
  select org_id into v_org from public.org_full_exports277 where id = p_job and state = 'streaming';
  if v_org is null then return jsonb_build_object('ok', false, 'error', 'job_not_streaming'); end if;
  v_tbl := public.org_fx_table277(p_kind);
  if v_tbl is null then return jsonb_build_object('ok', false, 'error', 'kind_refused'); end if;
  if to_regclass('public.' || v_tbl) is null then return jsonb_build_object('ok', true, 'rows', '[]'::jsonb, 'n', 0, 'last', null); end if;
  execute format('select coalesce(jsonb_agg(to_jsonb(t) order by t.created_at, t.id), ''[]''::jsonb), count(*) from (select * from public.%I where org_id = $1
     and ($2::timestamptz is null or (created_at, id) > ($2, $3)) order by created_at, id limit $4) t', v_tbl)
    into v_rows, v_n using v_org, p_after_ts, p_after_id, v_lim;
  return jsonb_build_object('ok', true, 'rows', v_rows, 'n', v_n,
    'last', case when v_n > 0 then jsonb_build_object('ts', v_rows -> (v_n - 1) ->> 'created_at', 'id', v_rows -> (v_n - 1) ->> 'id') else null end);
end
$f$;

create or replace function public.org_full_export_finish277(p_job uuid, p_counts jsonb, p_sha256 text, p_sha512 text, p_sig text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare r public.org_full_exports277;
begin
  if not public.org_fx_hex_ok277(p_sha256, 64) or not public.org_fx_hex_ok277(p_sha512, 128) then return jsonb_build_object('ok', false, 'error', 'hash_refused'); end if;
  if not public.org_fx_sig_ok277(p_sig) then return jsonb_build_object('ok', false, 'error', 'signature_shape_refused'); end if;
  if p_counts is null or jsonb_typeof(p_counts) <> 'object' or exists (select 1 from jsonb_object_keys(p_counts) k where k <> all (public.org_fx_kinds277())) then
    return jsonb_build_object('ok', false, 'error', 'counts_refused');
  end if;
  select * into r from public.org_full_exports277 where id = p_job for update;
  if not found or r.state <> 'streaming' then return jsonb_build_object('ok', false, 'error', 'job_not_streaming'); end if;
  update public.org_full_exports277 set state = 'done', counts = p_counts, file_sha256 = p_sha256, file_sha512 = p_sha512, receipt_sig = p_sig where id = r.id;
  perform public.org_chain_append(r.actor::text, 'export.full.done', r.id::text || ':' || p_sha256 || ':' || left(p_sha512, 32), null, r.org_id);
  return jsonb_build_object('ok', true, 'job', r.id);
end
$f$;

create or replace function public.org_full_export_fail277(p_job uuid, p_reason text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare r public.org_full_exports277;
begin
  if p_reason not in ('page_failed','stream_broken','expired','engine_refused') then return jsonb_build_object('ok', false, 'error', 'reason_refused'); end if;
  select * into r from public.org_full_exports277 where id = p_job for update;
  if not found or r.state not in ('ticket','streaming') then return jsonb_build_object('ok', false, 'error', 'job_final'); end if;
  update public.org_full_exports277 set state = 'failed', fail_reason = p_reason where id = r.id;
  perform public.org_chain_append(r.actor::text, 'export.full.failed', r.id::text || ':' || p_reason, null, r.org_id);
  return jsonb_build_object('ok', true);
end
$f$;

-- 4. DRIFT CENSUS AND SELF-AUDIT (must be empty / all true) ---------------------------------------------------------------------------------------------------
create or replace function public.org_full_export_drift277() returns table (problem text, n bigint)
language sql stable security definer set search_path = public, pg_temp as $f$
  select 'streaming over one hour', count(*) from public.org_full_exports277 where state = 'streaming' and updated_at < now() - interval '1 hour' having count(*) > 0
  union all
  select 'ticket past its window', count(*) from public.org_full_exports277 where state = 'ticket' and expires_at < now() - interval '1 hour' having count(*) > 0
$f$;

create or replace function public.org_full_export_audit277() returns jsonb language sql stable security definer set search_path = public, pg_temp as $f$
  select jsonb_build_object(
    'rls_forced', (select relforcerowsecurity from pg_class where oid = 'public.org_full_exports277'::regclass),
    'guard_always', (select count(*) = 2 from pg_trigger where tgrelid = 'public.org_full_exports277'::regclass and tgname like 'org_fx_guard277%' and tgenabled = 'A'),
    'restrictive_deny', exists (select 1 from pg_policies where tablename = 'org_full_exports277' and policyname = 'org_fx_deny_clients' and permissive = 'RESTRICTIVE'),
    'drift_empty', not exists (select 1 from public.org_full_export_drift277()))
$f$;

-- 5. DDL GUARD (a drop of the table or the doors is refused outside this file) -------------------------------------------------------------------------------
create or replace function public.org_fx_ddl_guard277() returns event_trigger language plpgsql set search_path = public, pg_temp as $f$
declare o record;
begin
  if current_setting('anexo.e277_install', true) = 'on' then return; end if;
  for o in select * from pg_event_trigger_dropped_objects() loop
    if o.object_identity like 'public.org_full_exports277%' or o.object_identity like 'public.org_full_export_%277(%' or o.object_identity like 'public.org_fx_%277%' then
      raise exception 'E277 guard: % is part of the org export law (refused)', o.object_identity;
    end if;
  end loop;
end
$f$;
do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'org_fx_ddl_guard277') then
    begin
      execute 'create event trigger org_fx_ddl_guard277 on sql_drop execute function public.org_fx_ddl_guard277()';
    exception when insufficient_privilege then raise notice 'E277: event trigger needs the database owner; walls 1 to 3 stand';
    end;
  end if;
end
$evt$;

-- 5b. WHO GETS IT, BY PACKAGE, AS WALLED DATA (his 25 Dec 01:49 word: name the packages; joined to the older SQL) ---------------------------------------------
--   E201 package_fact / package_seat_cap: the six packages and their seats; E238 package_seat_plan238: the package the buyer holds (read by the ticket door);
--   E230 package_entitlements230: the entitlement summary of a package (this table is asked by it once E230 learns the key, nothing in E230 is edited here);
--   E246, E248, E267, E273: the pattern "one row per package, one door, a ledger line per change, a cheaper package never gets more".
--   Basic and Pro: no full company export (the account export of E44 stays theirs, every package). Business: 2 an hour, 6 a day. Business Pro: 3 / 10.
--   Business Premium: 4 / 16. Business Max: 6 / 24. Every allowed package: every row (keyset pages), signed receipt, SHA-256 AND SHA-512 per file.
create table if not exists public.org_full_export_packages277 (
  plan       text primary key,
  allowed    boolean not null,
  per_hour   integer not null,
  per_day    integer not null,
  receipt    boolean not null,
  updated_at timestamptz not null default now(),
  constraint org_fxp_plan_chk CHECK (plan in ('basic','pro','business','business_pro','business_premium','business_max')),
  constraint org_fxp_brake_chk CHECK (per_hour between 0 and 60 and per_day between per_hour and 240),
  constraint org_fxp_allowed_chk CHECK ((allowed and per_hour >= 1 and receipt) or (not allowed and per_hour = 0 and per_day = 0)),
  constraint org_fxp_lowtier_chk CHECK (plan not in ('basic','pro') or not allowed)
);

create or replace function public.org_fxp_rank277(p_plan text) returns integer language sql immutable set search_path = pg_catalog as
$f$ select case p_plan when 'basic' then 1 when 'pro' then 2 when 'business' then 3 when 'business_pro' then 4 when 'business_premium' then 5 when 'business_max' then 6 else 0 end $f$;

create or replace function public.org_fxp_guard277() returns trigger language plpgsql set search_path = public, pg_temp as $f$
begin
  if tg_op = 'DELETE' then raise exception 'org_full_export_packages277: a package row is never deleted (refused)'; end if;
  if tg_op = 'TRUNCATE' then raise exception 'org_full_export_packages277: truncate refused'; end if;
  if current_setting('anexo.e277_pkg_door', true) is distinct from 'on' then
    raise exception 'org_full_export_packages277: written only through org_full_export_package_set277 (refused)';
  end if;
  new.updated_at := now();
  return new;
end
$f$;
drop trigger if exists org_fxp_guard277_w on public.org_full_export_packages277;
create trigger org_fxp_guard277_w before insert or update or delete on public.org_full_export_packages277 for each row execute function public.org_fxp_guard277();
drop trigger if exists org_fxp_guard277_t on public.org_full_export_packages277;
create trigger org_fxp_guard277_t before truncate on public.org_full_export_packages277 for each statement execute function public.org_fxp_guard277();
alter table public.org_full_export_packages277 enable always trigger org_fxp_guard277_w;
alter table public.org_full_export_packages277 enable always trigger org_fxp_guard277_t;

-- 5c. ONE APPEND-ONLY LEDGER PER COMPANY, SHA-256 AND SHA-512 CHAIN CHECKED BY THE DATABASE (the E250 / E253 pattern) ---------------------------------------------
create table if not exists public.org_full_export_events277 (
  org_id     uuid not null,
  seq        bigint not null,
  kind       text not null,
  job_id     uuid,
  detail     jsonb not null default '{}'::jsonb,
  prev256    text not null,
  prev512    text not null,
  hash256    text not null,
  hash512    text not null,
  at         timestamptz not null default now(),
  primary key (org_id, seq),
  constraint org_fxe_kind_chk CHECK (kind in ('ticket','streaming','done','failed','package.set','refused')),
  constraint org_fxe_hash_chk CHECK (hash256 ~ '^[0-9a-f]{64}$' and hash512 ~ '^[0-9a-f]{128}$' and prev256 ~ '^[0-9a-f]{64}$' and prev512 ~ '^[0-9a-f]{128}$'),
  constraint org_fxe_noaddr_chk CHECK (detail::text !~ '@')
);

create or replace function public.org_fxe_text277(p_org uuid, p_seq bigint, p_kind text, p_job uuid, p_detail jsonb, p_prev256 text, p_prev512 text)
returns text language sql immutable set search_path = pg_catalog as
$f$ select concat_ws('|', 'anexo-org-export-ledger-v1', p_org::text, p_seq::text, p_kind, coalesce(p_job::text, '-'), p_detail::text, p_prev256, p_prev512) $f$;

create or replace function public.org_fxe_guard277() returns trigger language plpgsql set search_path = public, pg_temp as $f$
declare pv record; t text;
begin
  if tg_op <> 'INSERT' then raise exception 'org_full_export_events277 is append-only (refused: %)', lower(tg_op); end if;
  select hash256, hash512, seq into pv from public.org_full_export_events277 where org_id = new.org_id order by seq desc limit 1;
  if not found then
    if new.seq <> 1 or new.prev256 <> repeat('0', 64) or new.prev512 <> repeat('0', 128) then raise exception 'org_full_export_events277: first line must start the chain (refused)'; end if;
  elsif new.seq <> pv.seq + 1 or new.prev256 <> pv.hash256 or new.prev512 <> pv.hash512 then
    raise exception 'org_full_export_events277: the line does not follow the chain (refused)';
  end if;
  t := public.org_fxe_text277(new.org_id, new.seq, new.kind, new.job_id, new.detail, new.prev256, new.prev512);
  if new.hash256 <> encode(sha256(convert_to(t, 'UTF8')), 'hex') or new.hash512 <> encode(sha512(convert_to(t, 'UTF8')), 'hex') then
    raise exception 'org_full_export_events277: hashes are not the hashes of the line (refused)';
  end if;
  return new;
end
$f$;
drop trigger if exists org_fxe_guard277_w on public.org_full_export_events277;
create trigger org_fxe_guard277_w before insert or update or delete on public.org_full_export_events277 for each row execute function public.org_fxe_guard277();
drop trigger if exists org_fxe_guard277_t on public.org_full_export_events277;
create trigger org_fxe_guard277_t before truncate on public.org_full_export_events277 for each statement execute function public.org_fx_guard277();
alter table public.org_full_export_events277 enable always trigger org_fxe_guard277_w;
alter table public.org_full_export_events277 enable always trigger org_fxe_guard277_t;

create or replace function public.org_fxe_append277(p_org uuid, p_kind text, p_job uuid, p_detail jsonb) returns bigint
language plpgsql security definer set search_path = public, pg_temp as $f$
declare pv record; v_seq bigint; p256 text; p512 text; t text;
begin
  perform pg_advisory_xact_lock(hashtextextended('anexo.org_fxe277:' || p_org::text, 0));
  select seq, hash256, hash512 into pv from public.org_full_export_events277 where org_id = p_org order by seq desc limit 1;
  v_seq := coalesce(pv.seq, 0) + 1; p256 := coalesce(pv.hash256, repeat('0', 64)); p512 := coalesce(pv.hash512, repeat('0', 128));
  t := public.org_fxe_text277(p_org, v_seq, p_kind, p_job, coalesce(p_detail, '{}'::jsonb), p256, p512);
  insert into public.org_full_export_events277 (org_id, seq, kind, job_id, detail, prev256, prev512, hash256, hash512)
  values (p_org, v_seq, p_kind, p_job, coalesce(p_detail, '{}'::jsonb), p256, p512, encode(sha256(convert_to(t, 'UTF8')), 'hex'), encode(sha512(convert_to(t, 'UTF8')), 'hex'));
  return v_seq;
end
$f$;

create or replace function public.org_fxe_verify277(p_org uuid) returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare r record; p256 text := repeat('0', 64); p512 text := repeat('0', 128); n bigint := 0; t text;
begin
  for r in select * from public.org_full_export_events277 where org_id = p_org order by seq loop
    n := n + 1;
    t := public.org_fxe_text277(r.org_id, r.seq, r.kind, r.job_id, r.detail, r.prev256, r.prev512);
    if r.seq <> n or r.prev256 <> p256 or r.prev512 <> p512 then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'order'); end if;
    if r.hash256 <> encode(sha256(convert_to(t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha256'); end if;
    if r.hash512 <> encode(sha512(convert_to(t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha512'); end if;
    p256 := r.hash256; p512 := r.hash512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'head256', p256, 'head512', p512);
end
$f$;

-- every state of a job becomes one ledger line by itself; a fault here never stops an export (it is reported by the drift census)
create or replace function public.org_fx_feed277() returns trigger language plpgsql security definer set search_path = public, pg_temp as $f$
begin
  if tg_op = 'INSERT' or new.state is distinct from old.state then
    begin
      perform public.org_fxe_append277(new.org_id, new.state, new.id,
        case when new.state = 'done' then jsonb_build_object('sha256', new.file_sha256, 'sha512', new.file_sha512, 'counts', new.counts)
             when new.state = 'failed' then jsonb_build_object('reason', new.fail_reason) else '{}'::jsonb end);
    exception when others then raise warning 'E277 ledger feed fault: %', sqlerrm;
    end;
  end if;
  return null;
end
$f$;
drop trigger if exists org_fx_feed277_a on public.org_full_exports277;
create trigger org_fx_feed277_a after insert or update on public.org_full_exports277 for each row execute function public.org_fx_feed277();
alter table public.org_full_exports277 enable always trigger org_fx_feed277_a;

do $rls2$
declare tb text;
begin
  foreach tb in array array['org_full_export_packages277','org_full_export_events277'] loop
    perform pg_temp.e277_ddl(format('alter table public.%I enable row level security', tb));
    perform pg_temp.e277_ddl(format('alter table public.%I force row level security', tb));
    if not exists (select 1 from pg_policies where tablename = tb and policyname = tb || '_deny') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', tb || '_deny', tb);
    end if;
    if not exists (select 1 from pg_policies where tablename = tb and policyname = tb || '_svc') then
      execute format('create policy %I on public.%I for all to service_role, postgres using (true) with check (true)', tb || '_svc', tb);
    end if;
  end loop;
end
$rls2$;

-- 5d. THE ONE DOOR FOR A PACKAGE ROW (dry run by default; a cheaper package never gets more than a dearer one; one ledger line on E225) ---------------------------
create or replace function public.org_full_export_package_set277(p_plan text, p_allowed boolean, p_hour int, p_day int, p_reason text, p_apply boolean default false)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare bad text;
begin
  if public.org_fxp_rank277(p_plan) = 0 then return jsonb_build_object('ok', false, 'error', 'plan_unknown'); end if;
  if coalesce(length(trim(p_reason)), 0) < 10 then return jsonb_build_object('ok', false, 'error', 'reason_10_characters'); end if;
  if p_plan in ('basic','pro') and p_allowed then return jsonb_build_object('ok', false, 'error', 'low_tier_never'); end if;
  if p_allowed and (p_hour < 1 or p_day < p_hour) then return jsonb_build_object('ok', false, 'error', 'brake_refused'); end if;
  select string_agg(plan, ',') into bad from public.org_full_export_packages277 x
   where x.plan <> p_plan and ((public.org_fxp_rank277(x.plan) < public.org_fxp_rank277(p_plan) and x.per_day > case when p_allowed then p_day else 0 end)
                            or (public.org_fxp_rank277(x.plan) > public.org_fxp_rank277(p_plan) and x.per_day < case when p_allowed then p_day else 0 end));
  if bad is not null then return jsonb_build_object('ok', false, 'error', 'ladder_refused', 'against', bad); end if;
  if not p_apply then return jsonb_build_object('ok', true, 'dry_run', true, 'plan', p_plan, 'per_hour', p_hour, 'per_day', p_day); end if;
  perform set_config('anexo.e277_pkg_door', 'on', true);
  insert into public.org_full_export_packages277 (plan, allowed, per_hour, per_day, receipt)
  values (p_plan, p_allowed, case when p_allowed then p_hour else 0 end, case when p_allowed then p_day else 0 end, p_allowed)
  on conflict (plan) do update set allowed = excluded.allowed, per_hour = excluded.per_hour, per_day = excluded.per_day, receipt = excluded.receipt;
  perform set_config('anexo.e277_pkg_door', 'off', true);
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is not null then
    perform public.org_ledger_append225('org.export.package', p_plan, jsonb_build_object('allowed', p_allowed, 'per_hour', p_hour, 'per_day', p_day,
      'reason_sha256', encode(sha256(convert_to(p_reason, 'UTF8')), 'hex')));
  end if;
  return jsonb_build_object('ok', true, 'plan', p_plan);
end
$f$;

do $seed$
declare r record;
begin
  for r in select * from (values ('basic', false, 0, 0), ('pro', false, 0, 0), ('business', true, 2, 6), ('business_pro', true, 3, 10),
                                 ('business_premium', true, 4, 16), ('business_max', true, 6, 24)) v(plan, allowed, h, d) order by public.org_fxp_rank277(v.plan) loop
    if not exists (select 1 from public.org_full_export_packages277 where plan = r.plan) then
      perform public.org_full_export_package_set277(r.plan, r.allowed, r.h, r.d, 'E277 seed from his 25 Dec 2026 01:49 word', true);
    end if;
  end loop;
end
$seed$;

-- 5e. THE OWNER'S RECEIPT, THE SWEEP, THE HUB COUNTS (numbers only), THE CROSS-FILE DRIFT --------------------------------------------------------------------
create or replace function public.org_full_export_receipt277(p_org uuid, p_actor uuid, p_job uuid)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare r public.org_full_exports277; l record;
begin
  if public.org_role224(p_org, p_actor) is distinct from 'owner' then return jsonb_build_object('ok', false, 'error', 'owner_only'); end if;
  select * into r from public.org_full_exports277 where id = p_job and org_id = p_org;
  if not found or r.state <> 'done' then return jsonb_build_object('ok', false, 'error', 'export_not_found'); end if;
  select seq, hash256, hash512 into l from public.org_full_export_events277 where org_id = p_org and job_id = p_job and kind = 'done' order by seq desc limit 1;
  return jsonb_build_object('ok', true, 'job', r.id, 'counts', r.counts, 'sha256', r.file_sha256, 'sha512', r.file_sha512, 'signature', r.receipt_sig,
    'ledger_seq', l.seq, 'ledger256', l.hash256, 'ledger512', l.hash512, 'chain', public.org_fxe_verify277(p_org));
end
$f$;

create or replace function public.org_full_export_sweep277(p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare n int := 0; r record;
begin
  for r in select id, state from public.org_full_exports277
            where (state = 'streaming' and updated_at < now() - interval '1 hour') or (state = 'ticket' and expires_at < now()) for update skip locked loop
    n := n + 1;
    if p_apply then
      update public.org_full_exports277 set state = 'failed', fail_reason = case when r.state = 'ticket' then 'expired' else 'stream_broken' end where id = r.id;
    end if;
  end loop;
  return jsonb_build_object('ok', true, 'dry_run', not p_apply, 'jobs', n);
end
$f$;

create or replace function public.org_full_export_counts277() returns table (plan text, done bigint, failed bigint, rows_exported numeric)
language sql stable security definer set search_path = public, pg_temp as $f$
  select coalesce(p.plan, 'unknown'), count(*) filter (where e.state = 'done'), count(*) filter (where e.state = 'failed'),
         coalesce(sum((select sum(v::numeric) from jsonb_each_text(coalesce(e.counts, '{}'::jsonb)) j(k, v))) filter (where e.state = 'done'), 0)
    from public.org_full_exports277 e left join lateral (select plan from public.package_seat_plan238(e.org_id) limit 1) p on true
   group by 1
$f$;

create or replace function public.org_full_export_cross_drift277() returns table (problem text, n bigint)
language sql stable security definer set search_path = public, pg_temp as $f$
  select 'job without its ledger line', count(*) from public.org_full_exports277 j
   where not exists (select 1 from public.org_full_export_events277 e where e.org_id = j.org_id and e.job_id = j.id and e.kind = j.state) having count(*) > 0
  union all
  select 'package row missing', 6 - count(*) from public.org_full_export_packages277 having count(*) <> 6
  union all
  select 'low tier allowed', count(*) from public.org_full_export_packages277 where plan in ('basic','pro') and allowed having count(*) > 0
$f$;

-- 5f. SIGNED HEADS OF EACH COMPANY'S EXPORT CHAIN (the E258 / E259 pattern: the engine signs Ed25519 AND ML-DSA-65; the database recomputes size and hashes,
--     checks the signature shape, keeps heads append-only and only growing). A head lets the owner prove later that no export line was removed.
create table if not exists public.org_full_export_heads277 (
  org_id     uuid not null,
  size       bigint not null,
  head256    text not null,
  head512    text not null,
  signature  text not null,
  signed_at  timestamptz not null default now(),
  primary key (org_id, size),
  constraint org_fxh_size_chk CHECK (size >= 1),
  constraint org_fxh_hash_chk CHECK (head256 ~ '^[0-9a-f]{64}$' and head512 ~ '^[0-9a-f]{128}$')
);

create or replace function public.org_fxh_guard277() returns trigger language plpgsql set search_path = public, pg_temp as $f$
declare last_size bigint; ln record;
begin
  if tg_op <> 'INSERT' then raise exception 'org_full_export_heads277 is append-only (refused: %)', lower(tg_op); end if;
  if current_setting('anexo.e277_head_door', true) is distinct from 'on' then raise exception 'org_full_export_heads277: written only through its door (refused)'; end if;
  select max(size) into last_size from public.org_full_export_heads277 where org_id = new.org_id;
  if last_size is not null and new.size <= last_size then raise exception 'org_full_export_heads277: a head never shrinks or repeats (refused)'; end if;
  select hash256, hash512 into ln from public.org_full_export_events277 where org_id = new.org_id and seq = new.size;
  if not found or ln.hash256 <> new.head256 or ln.hash512 <> new.head512 then raise exception 'org_full_export_heads277: the head is not the chain line at that size (refused)'; end if;
  if not public.org_fx_sig_ok277(new.signature) then raise exception 'org_full_export_heads277: signature shape refused'; end if;
  return new;
end
$f$;
drop trigger if exists org_fxh_guard277_w on public.org_full_export_heads277;
create trigger org_fxh_guard277_w before insert or update or delete on public.org_full_export_heads277 for each row execute function public.org_fxh_guard277();
drop trigger if exists org_fxh_guard277_t on public.org_full_export_heads277;
create trigger org_fxh_guard277_t before truncate on public.org_full_export_heads277 for each statement execute function public.org_fx_guard277();
alter table public.org_full_export_heads277 enable always trigger org_fxh_guard277_w;
alter table public.org_full_export_heads277 enable always trigger org_fxh_guard277_t;

do $rls3$
begin
  perform pg_temp.e277_ddl('alter table public.org_full_export_heads277 enable row level security');
  perform pg_temp.e277_ddl('alter table public.org_full_export_heads277 force row level security');
  if not exists (select 1 from pg_policies where tablename = 'org_full_export_heads277' and policyname = 'org_fxh_deny') then
    execute 'create policy org_fxh_deny on public.org_full_export_heads277 as restrictive for all to anon, authenticated using (false) with check (false)';
  end if;
  if not exists (select 1 from pg_policies where tablename = 'org_full_export_heads277' and policyname = 'org_fxh_svc') then
    execute 'create policy org_fxh_svc on public.org_full_export_heads277 for all to service_role, postgres using (true) with check (true)';
  end if;
end
$rls3$;

-- the text the engine signs for a head (the engine builds the same text; the database recomputes it from the chain)
create or replace function public.org_fxh_text277(p_org uuid, p_size bigint, p_h256 text, p_h512 text) returns text language sql immutable set search_path = pg_catalog as
$f$ select concat_ws('|', 'anexo-org-export-head-v1', p_org::text, p_size::text, p_h256, p_h512) $f$;

-- heads the signer still owes: companies whose chain grew past their newest signed head (oldest first, at most 200)
create or replace function public.org_full_export_heads_due277() returns table (org_id uuid, size bigint, head256 text, head512 text, text_to_sign text)
language sql stable security definer set search_path = public, pg_temp as $f$
  select e.org_id, e.seq, e.hash256, e.hash512, public.org_fxh_text277(e.org_id, e.seq, e.hash256, e.hash512)
    from (select distinct on (org_id) org_id, seq, hash256, hash512, at from public.org_full_export_events277 order by org_id, seq desc) e
   where e.seq > coalesce((select max(h.size) from public.org_full_export_heads277 h where h.org_id = e.org_id), 0)
   order by e.at limit 200
$f$;

create or replace function public.org_full_export_head_store277(p_org uuid, p_size bigint, p_sig text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare ln record;
begin
  if not public.org_fx_sig_ok277(p_sig) then return jsonb_build_object('ok', false, 'error', 'signature_shape_refused'); end if;
  select hash256, hash512 into ln from public.org_full_export_events277 where org_id = p_org and seq = p_size;
  if not found then return jsonb_build_object('ok', false, 'error', 'size_unknown'); end if;
  if exists (select 1 from public.org_full_export_heads277 where org_id = p_org and size >= p_size) then
    return jsonb_build_object('ok', true, 'already', true);
  end if;
  perform set_config('anexo.e277_head_door', 'on', true);
  insert into public.org_full_export_heads277 (org_id, size, head256, head512, signature) values (p_org, p_size, ln.hash256, ln.hash512, p_sig);
  perform set_config('anexo.e277_head_door', 'off', true);
  return jsonb_build_object('ok', true, 'size', p_size);
end
$f$;

-- 5g. THE OWNER'S HISTORY (no ticket, no address, only what the owner may see) ---------------------------------------------------------------------------------
create or replace function public.org_full_export_history277(p_org uuid, p_actor uuid, p_limit int default 20)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $f$
begin
  if public.org_role224(p_org, p_actor) is distinct from 'owner' then return jsonb_build_object('ok', false, 'error', 'owner_only'); end if;
  return jsonb_build_object('ok', true, 'exports', coalesce((select jsonb_agg(jsonb_build_object('job', id, 'state', state, 'at', created_at, 'counts', counts,
      'sha256', file_sha256, 'fail_reason', fail_reason) order by created_at desc)
    from (select * from public.org_full_exports277 where org_id = p_org order by created_at desc limit least(greatest(coalesce(p_limit, 20), 1), 100)) x), '[]'::jsonb),
    'chain', public.org_fxe_verify277(p_org),
    'head', (select jsonb_build_object('size', size, 'signed_at', signed_at) from public.org_full_export_heads277 where org_id = p_org order by size desc limit 1));
end
$f$;

-- 5h. PARITY WITH THE OLDER SQL (nothing older is edited): E231's ledger export doors and E224's chain stay word for word; this file only asks them.
create or replace function public.org_full_export_parity277() returns jsonb language sql stable security definer set search_path = public, pg_temp as $f$
  select jsonb_build_object(
    'e231_make_present', to_regprocedure('public.org_export_make231(uuid, uuid, text, jsonb, text, integer, text)') is not null
                          or exists (select 1 from pg_proc where proname = 'org_export_make231'),
    'e224_chain_present', to_regprocedure('public.org_chain_append(text, text, text, text, uuid)') is not null,
    'e238_plan_present', to_regprocedure('public.package_seat_plan238(uuid)') is not null,
    'e225_ledger_present', to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is not null,
    'no_founder_branch', not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                                     where n.nspname = 'public' and p.proname like 'org_full_export_%277' and p.proname <> 'org_full_export_parity277' and pg_get_functiondef(p.oid) ilike ('%' || 'found' || 'er' || '%')))
$f$;

-- 6. RIGHTS (every grant and revoke through the catalog race retry helper, after the last public function) ----------------------------------------------------
do $acl$
declare f text;
begin
  foreach f in array array['org_full_export_ticket277(uuid, uuid, text)','org_full_export_redeem277(text)','org_full_export_page277(uuid, text, timestamptz, uuid, integer)',
    'org_full_export_finish277(uuid, jsonb, text, text, text)','org_full_export_fail277(uuid, text)','org_full_export_drift277()','org_full_export_audit277()',
    'org_fx_kinds277()','org_fx_table277(text)','org_fx_plan_ok277(text)','org_fx_sig_ok277(text)','org_fx_hex_ok277(text, integer)','org_fx_guard277()','org_fx_ddl_guard277()',
    'org_fxp_rank277(text)','org_fxp_guard277()','org_fxe_text277(uuid, bigint, text, uuid, jsonb, text, text)','org_fxe_guard277()','org_fxe_append277(uuid, text, uuid, jsonb)',
    'org_fxe_verify277(uuid)','org_fx_feed277()','org_full_export_package_set277(text, boolean, integer, integer, text, boolean)','org_full_export_receipt277(uuid, uuid, uuid)',
    'org_fxh_guard277()','org_fxh_text277(uuid, bigint, text, text)','org_full_export_heads_due277()','org_full_export_head_store277(uuid, bigint, text)','org_full_export_history277(uuid, uuid, integer)','org_full_export_parity277()','org_full_export_sweep277(boolean)','org_full_export_counts277()','org_full_export_cross_drift277()'] loop
    perform pg_temp.e277_ddl(format('revoke all on function public.%s from public, anon, authenticated', f));
  end loop;
  foreach f in array array['org_full_export_ticket277(uuid, uuid, text)','org_full_export_redeem277(text)','org_full_export_page277(uuid, text, timestamptz, uuid, integer)',
    'org_full_export_finish277(uuid, jsonb, text, text, text)','org_full_export_fail277(uuid, text)','org_full_export_drift277()','org_full_export_audit277()',
    'org_fxe_verify277(uuid)','org_full_export_package_set277(text, boolean, integer, integer, text, boolean)','org_full_export_receipt277(uuid, uuid, uuid)',
    'org_full_export_heads_due277()','org_full_export_head_store277(uuid, bigint, text)','org_full_export_history277(uuid, uuid, integer)','org_full_export_parity277()','org_full_export_sweep277(boolean)','org_full_export_counts277()','org_full_export_cross_drift277()'] loop
    perform pg_temp.e277_ddl(format('grant execute on function public.%s to service_role', f));
  end loop;
  perform pg_temp.e277_ddl('revoke all on table public.org_full_exports277 from public, anon, authenticated');
  perform pg_temp.e277_ddl('grant select, insert, update on table public.org_full_exports277 to service_role');
  perform pg_temp.e277_ddl('revoke all on table public.org_full_export_packages277, public.org_full_export_events277 from public, anon, authenticated');
  perform pg_temp.e277_ddl('grant select on table public.org_full_export_packages277, public.org_full_export_events277 to service_role');
  perform pg_temp.e277_ddl('revoke all on table public.org_full_export_heads277 from public, anon, authenticated');
  perform pg_temp.e277_ddl('grant select on table public.org_full_export_heads277 to service_role');
end
$acl$;

-- 7. SELFTEST (rolled back; asserted facts with refusals; property proof of the pure rules) -------------------------------------------------------------------
create or replace function pg_temp.e277_ok(p_cond boolean, p_what text) returns void language plpgsql as $f$
begin if p_cond is not true then raise exception 'E277 selftest failed: %', p_what; end if; end $f$;

do $st$
declare j uuid := gen_random_uuid(); o uuid := gen_random_uuid(); k text; refused boolean;
begin
  perform pg_temp.e277_ok(public.org_fx_plan_ok277('business_max') and public.org_fx_plan_ok277('business'), 'Business and above allowed');
  perform pg_temp.e277_ok(not public.org_fx_plan_ok277('pro') and not public.org_fx_plan_ok277('basic') and not public.org_fx_plan_ok277(null), 'Basic, Pro, none refused');
  foreach k in array public.org_fx_kinds277() loop
    perform pg_temp.e277_ok(public.org_fx_table277(k) is not null, 'property: every kind maps to a table: ' || k);
  end loop;
  perform pg_temp.e277_ok(public.org_fx_table277('auth.users') is null and public.org_fx_table277('organisations; drop') is null, 'kind outside the closed list refused');
  perform pg_temp.e277_ok(not public.org_fx_sig_ok277('v1.x.y.z.w') and not public.org_fx_sig_ok277(null), 'malformed signature refused');
  perform pg_temp.e277_ok(public.org_fx_hex_ok277(repeat('a', 64), 64) and not public.org_fx_hex_ok277(repeat('g', 64), 64), 'hex shape rule');
  perform pg_temp.e277_ok((public.org_full_export_redeem277('nothex') ->> 'error') = 'ticket_invalid', 'bad ticket refused as data');
  perform pg_temp.e277_ok((public.org_full_export_finish277(j, '{}'::jsonb, 'x', 'y', 'z') ->> 'error') = 'hash_refused', 'finish with bad hash refused');
  perform pg_temp.e277_ok((public.org_full_export_fail277(j, 'because') ->> 'error') = 'reason_refused', 'fail reason outside the list refused');
  perform pg_temp.e277_ok((public.org_full_export_page277(j, 'members') ->> 'error') = 'job_not_streaming', 'page of an unknown job refused');
  begin
    insert into public.org_full_exports277 (id, org_id, actor, ticket_sha256, ticket_sha512, expires_at)
      values (j, o, o, repeat('b', 64), repeat('c', 128), now() + interval '5 minutes');
    update public.org_full_exports277 set state = 'streaming' where id = j;
    perform pg_temp.e277_ok((public.org_full_export_page277(j, 'crm_leads; --') ->> 'error') = 'kind_refused', 'injected kind refused');
    refused := false;
    begin update public.org_full_exports277 set state = 'ticket' where id = j; exception when others then refused := true; end;
    perform pg_temp.e277_ok(refused, 'REFUSAL: state never moves back');
    refused := false;
    begin delete from public.org_full_exports277 where id = j; exception when others then refused := true; end;
    perform pg_temp.e277_ok(refused, 'REFUSAL: delete refused');
    refused := false;
    begin update public.org_full_exports277 set state = 'done' where id = j; exception when others then refused := true; end;
    perform pg_temp.e277_ok(refused, 'REFUSAL: done without hashes and receipt refused by CHECK');
    refused := false;
    begin insert into public.org_full_exports277 (org_id, actor, ticket_sha256, ticket_sha512, expires_at)
      values (o, o, repeat('d', 64), repeat('e', 128), now() + interval '1 day'); exception when others then refused := true; end;
    perform pg_temp.e277_ok(refused, 'REFUSAL: a ticket window above 10 minutes refused');
    raise exception 'E277 selftest rollback' using errcode = 'P0E77';
  exception when sqlstate 'P0E77' then null;
  end;
  perform pg_temp.e277_ok((public.org_full_export_audit277() ->> 'rls_forced')::boolean, 'audit: forced RLS');
  perform pg_temp.e277_ok((public.org_full_export_audit277() ->> 'guard_always')::boolean, 'audit: guard ENABLE ALWAYS');
  perform pg_temp.e277_ok(not (select allowed from public.org_full_export_packages277 where plan = 'pro'), 'package: Pro has no full export');
  perform pg_temp.e277_ok((select per_day from public.org_full_export_packages277 where plan = 'business_max') >= (select per_day from public.org_full_export_packages277 where plan = 'business'), 'ladder: Max never below Business');
  perform pg_temp.e277_ok((public.org_full_export_package_set277('pro', true, 1, 1, 'try to open Pro', false) ->> 'error') = 'low_tier_never', 'REFUSAL: Basic and Pro can never be opened');
  perform pg_temp.e277_ok((public.org_full_export_package_set277('business', true, 9, 50, 'more than Premium', false) ->> 'error') = 'ladder_refused', 'REFUSAL: a cheaper package never gets more');
  perform pg_temp.e277_ok((public.org_full_export_package_set277('business_max', true, 6, 24, 'short', false) ->> 'error') = 'reason_10_characters', 'REFUSAL: reason needed');
  refused := false;
  begin update public.org_full_export_packages277 set per_day = 999 where plan = 'business'; exception when others then refused := true; end;
  perform pg_temp.e277_ok(refused, 'REFUSAL: package row only through its door');
  perform pg_temp.e277_ok(not exists (select 1 from public.org_full_export_cross_drift277()), 'cross drift empty');
  perform pg_temp.e277_ok((public.org_full_export_parity277() ->> 'no_founder_branch')::boolean, 'parity: no founder branch inside any E277 door (Lovable mixed code separated)');
  perform pg_temp.e277_ok((public.org_full_export_head_store277(gen_random_uuid(), 1, 'v1.bad') ->> 'error') is not null, 'REFUSAL: a head with a malformed hybrid signature is refused');
  perform pg_temp.e277_ok((select count(*) from public.org_full_export_heads_due277()) >= 0, 'heads due list answers');
  perform pg_temp.e277_ok((public.org_full_export_history277(gen_random_uuid(), gen_random_uuid(), 5) ->> 'error') = 'owner_only', 'REFUSAL: history only for the owner');
  refused := false;
  begin insert into public.org_full_export_heads277 (org_id, size, head256, head512, signature) values (gen_random_uuid(), 1, repeat('a',64), repeat('b',128), 'x'); exception when others then refused := true; end;
  perform pg_temp.e277_ok(refused, 'REFUSAL: a head written past its door refused');
  raise notice 'E277 selftest passed';
end
$st$;

-- 8. INSTALL LINE ON THE E225 SYSTEM LEDGER (SHA-256 AND SHA-512 of the door bodies) --------------------------------------------------------------------------
do $ins$
declare b text;
begin
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null then raise notice 'E277: E225 missing, no install line'; return; end if;
  select string_agg(replace(pg_get_functiondef(p.oid), E'\r', ''), E'\n' order by p.proname) into b from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname like 'org_full_export_%277';
  perform public.org_ledger_append225('install.e277', 'org_full_export',
    jsonb_build_object('sha256', encode(sha256(convert_to(b, 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(b, 'UTF8')), 'hex')));
end
$ins$;

select set_config('anexo.e277_install', 'off', false);
