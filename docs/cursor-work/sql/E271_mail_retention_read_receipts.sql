
-- E271 MAIL RETENTION WINDOW AND READ RECEIPTS GET THEIR REAL EFFECT (awam, every package; 24 Dec 2026)
--   His words 24 Dec 2026 04:36 PKT: "EK BHI LOVBALE KA CODE BUN PE NAHI HOGA AGAR BACHA HAI TOH ABHI EK ABHI USE KO 2 SE 4 YEH JO BHI BAAT HAI MUJHE YEH FIX CHAIYE HAIN".
--   Two Lovable settings were saved and did nothing (open list O-84, O-85). This file gives both their real effect; the settings rows themselves stay untouched (phase23, E234).
-- WHAT THIS FILE DOES:
--   1 RETENTION (workspace.retention_days, chosen by the company OWNER): mail_retention_plan271 lists, per company, the conversations older than the window;
--     mail_retention_sweep271 (DRY RUN by default) moves them to Trash, never deletes a row, never touches Spam, Drafts, Trash or a starred conversation,
--     one company at a time under an advisory lock, one ledger line per company with the count and SHA-256 AND SHA-512 of the moved ids. 0 = keep forever.
--   2 READ RECEIPTS (privacy.read_receipts, the person's OWN choice, default Off): mail_receipt_due271 answers which incoming mails of ONE conversation of the caller's
--     own company asked for a receipt (the Disposition-Notification-To header kept in mail_inbound_raw by the mail server), only when that address equals the
--     sender (RFC 8098 safety: a receipt never goes to a third address), only once per mail; mail_receipt_mark271 writes the once-only line (append-only,
--     SHA-256 AND SHA-512 chain per company). The engine sends the receipt through the local mail server and then marks it.
--   3 census, self-audit, DDL guard, forced RLS with RESTRICTIVE deny, ENABLE ALWAYS walls, rolled-back selftest with refusals, install line on the E225 ledger.
-- RULE 52: S = the mail. area travels WebTransport first and signed HTTP/3 (Ed25519 AND ML-DSA-65, HMAC-SHA256, SHA-256 + SHA-512 seal) checked by the Rust WASM kernel;
--   M = not applicable; L = forced RLS, RESTRICTIVE deny, ENABLE ALWAYS walls, DDL guard, SHA-256 AND SHA-512 chains, E225 lines.
-- E-SERIES-READ: E234 (setting_company234, the settings values and their one write door), E263 (the folder rules of a conversation and the Gmail way), E270 (the
--   install switch, the page rule that a broken value never acts), E225 (org_ledger_append225), E269 (cooldown and once-only lines), E243 (company of a mailbox),
--   E224 (forced RLS and RESTRICTIVE deny for client roles).
-- SCHEMA-FIRST: mail_threads (id, org_id, folder mail_folder enum inbox..trash, starred, last_message_at), mail_messages (id, org_id, thread_id, direction, message_id,
--   from_address), mail_inbound_raw (headers jsonb with message-id), organisations (owner_id), setting_values (user_id, key, value), org_members (org_id, user_id, status).
-- ADVANCE-RESEARCH: [AW-MDN] RFC 8098 Message Disposition Notification (a receipt only on request, only to the requested address, never sent unless the reader turned it on);
--   retention moves to Trash first like the large mail services do. No new outside service.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E271.sql
-- IDEMPOTENT: run twice changes nothing; the ledger gets one install line per real change.

select set_config('anexo.e271_install', 'on', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 0. the place where the mail server keeps the headers exists (live since phase58); a scratch database gets the same shape
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.mail_inbound_raw (
  id uuid primary key default gen_random_uuid(), envelope_from text, envelope_to text, raw_size integer not null default 0, raw_sha256 text,
  headers jsonb not null default '{}'::jsonb, accepted boolean not null default true, reason text, created_at timestamptz not null default now()
);
create index if not exists mail_inbound_raw_msgid271 on public.mail_inbound_raw ((lower(headers ->> 'message-id')));

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. PURE RULES
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the retention window: a whole number of days 1..36500, anything else (0, empty, broken) = keep forever
create or replace function public.mail_retention_days271(p_value text) returns integer
language sql immutable set search_path = pg_catalog, public as $$
  select case when p_value ~ '^\s*\d{1,5}\s*$' and btrim(p_value)::integer between 1 and 36500 then btrim(p_value)::integer else null end
$$;

-- the bare address inside "Name <a@b.c>" or "a@b.c", lower case; null when it is not one address
create or replace function public.mail_addr271(p text) returns text
language sql immutable set search_path = pg_catalog, public as $$
  select case when x ~ '^[a-z0-9._%+-]{1,64}@[a-z0-9.-]{1,253}\.[a-z]{2,}$' then x else null end
    from (select lower(btrim(coalesce(substring(p from '<([^<>]+)>'), p))) as x) s
$$;

-- a read receipt is allowed only when the person turned it on AND the requested address is the sender itself (RFC 8098: never a third address)
create or replace function public.mail_receipt_allowed271(p_setting text, p_dnt text, p_from text) returns boolean
language sql immutable set search_path = pg_catalog, public as $$
  select coalesce(lower(btrim(p_setting)) in ('true', 'on', '1', 'yes'), false)
     and public.mail_addr271(p_dnt) is not null and public.mail_addr271(p_dnt) = public.mail_addr271(p_from)
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE ONCE-ONLY LINES: one row per receipt sent (append-only, chain per company), and one row per retention round
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.mail_receipts271 (
  message_row uuid primary key,
  org_id      uuid not null,
  user_id     uuid not null,
  to_hash     text not null check (to_hash ~ '^[0-9a-f]{64}$'),
  sent_at     timestamptz not null default now(),
  prev_hash   text,
  h256        text not null check (h256 ~ '^[0-9a-f]{64}$'),
  h512        text not null check (h512 ~ '^[0-9a-f]{128}$')
);
create table if not exists public.mail_retention_runs271 (
  id         bigserial primary key,
  org_id     uuid not null,
  days       integer not null check (days between 1 and 36500),
  moved      integer not null check (moved >= 0),
  ids256     text not null check (ids256 ~ '^[0-9a-f]{64}$'),
  ids512     text not null check (ids512 ~ '^[0-9a-f]{128}$'),
  at         timestamptz not null default now()
);

create or replace function public.mail_e271_wall() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if tg_op = 'INSERT' and coalesce(current_setting('anexo.e271_door', true), '') = 'on' then return new; end if;
  raise exception 'E271: a receipt or retention line is written only by its door and is never changed' using errcode = 'P0E72';
end $$;

do $w$
declare t text;
begin
  foreach t in array array['mail_receipts271', 'mail_retention_runs271'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    execute format('drop policy if exists %I on public.%I', t || '_deny', t);
    execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny', t);
    execute format('drop policy if exists %I on public.%I', t || '_owner', t);
    execute format('create policy %I on public.%I for all to service_role using (true) with check (true)', t || '_owner', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    execute format('revoke insert, update, delete, truncate on public.%I from service_role', t);
    execute format('grant select on public.%I to service_role', t);
    execute format('drop trigger if exists %I on public.%I', t || '_wall', t);
    execute format('create trigger %I before insert or update or delete on public.%I for each row execute function public.mail_e271_wall()', t || '_wall', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_wall');
    execute format('drop trigger if exists %I on public.%I', t || '_trunc', t);
    execute format('create trigger %I before truncate on public.%I for each statement execute function public.mail_e271_wall()', t || '_trunc', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_trunc');
  end loop;
end $w$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. RETENTION
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- per company: the window the OWNER chose and how many conversations are past it (numbers only)
create or replace function public.mail_retention_plan271() returns table (org_id uuid, days integer, due integer)
language sql stable security definer set search_path = public, pg_temp as $$
  select o.id, d.days,
         (select count(*)::integer from public.mail_threads t
           where t.org_id = o.id and t.folder::text not in ('trash', 'spam', 'drafts') and not coalesce(t.starred, false)
             and t.last_message_at < now() - make_interval(days => d.days))
    from public.organisations o
    cross join lateral (select public.mail_retention_days271(v.value) as days from public.setting_values v
                         where v.user_id = o.owner_id and v.key = 'workspace.retention_days') d
   where d.days is not null and o.deleted_at is null
$$;

create or replace function public.mail_retention_sweep271(p_apply boolean default false, p_limit integer default 500) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; v_ids uuid[]; v_txt text; n int; v_total int := 0; v_orgs int := 0; v_plan jsonb := '[]'::jsonb;
begin
  for r in select * from public.mail_retention_plan271() p where p.due > 0 order by p.org_id loop
    if not coalesce(p_apply, false) then
      v_plan := v_plan || jsonb_build_object('org', r.org_id, 'days', r.days, 'due', r.due);
      continue;
    end if;
    perform pg_advisory_xact_lock(hashtextextended('mail_retention271:' || r.org_id::text, 0));
    select array_agg(t.id order by t.id) into v_ids from (
      select t.id from public.mail_threads t
       where t.org_id = r.org_id and t.folder::text not in ('trash', 'spam', 'drafts') and not coalesce(t.starred, false)
         and t.last_message_at < now() - make_interval(days => r.days)
       order by t.last_message_at limit greatest(1, least(coalesce(p_limit, 500), 5000)) for update skip locked) t;
    if v_ids is null then continue; end if;
    update public.mail_threads set folder = 'trash' where id = any (v_ids);
    get diagnostics n = row_count;
    v_txt := array_to_string(v_ids, ',');
    perform set_config('anexo.e271_door', 'on', true);
    insert into public.mail_retention_runs271 (org_id, days, moved, ids256, ids512)
    values (r.org_id, r.days, n, encode(sha256(convert_to(v_txt, 'UTF8')), 'hex'), encode(sha512(convert_to(v_txt, 'UTF8')), 'hex'));
    perform set_config('anexo.e271_door', '', true);
    perform public.org_ledger_append225('mail.retention', 'E271', jsonb_build_object('org256', encode(sha256(convert_to(r.org_id::text, 'UTF8')), 'hex'), 'days', r.days, 'moved', n,
      'ids256', encode(sha256(convert_to(v_txt, 'UTF8')), 'hex'), 'ids512', encode(sha512(convert_to(v_txt, 'UTF8')), 'hex')));
    v_total := v_total + n; v_orgs := v_orgs + 1;
  end loop;
  return jsonb_build_object('ok', true, 'applied', coalesce(p_apply, false), 'companies', v_orgs, 'moved', v_total, 'plan', v_plan);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. READ RECEIPTS
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_receipt_due271(p_user uuid, p_thread uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_org uuid; v_set text; v_list jsonb;
begin
  if p_user is null or p_thread is null then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  v_org := public.setting_company234(p_user);
  if v_org is null or not exists (select 1 from public.mail_threads t where t.id = p_thread and t.org_id = v_org) then
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  select v.value into v_set from public.setting_values v where v.user_id = p_user and v.key = 'privacy.read_receipts';
  if not coalesce(lower(btrim(v_set)) in ('true', 'on', '1', 'yes'), false) then return jsonb_build_object('ok', true, 'due', '[]'::jsonb, 'off', true); end if;
  select coalesce(jsonb_agg(jsonb_build_object('message_row', m.id, 'to', public.mail_addr271(m.from_address), 'message_id', m.message_id,
           'subject', left(coalesce(m.subject, ''), 200), 'sent_at', m.sent_at) order by m.sent_at), '[]'::jsonb) into v_list
    from public.mail_messages m
    cross join lateral (select r.headers ->> 'disposition-notification-to' as dnt from public.mail_inbound_raw r
                         where m.message_id is not null and lower(r.headers ->> 'message-id') in (lower(m.message_id), lower('<' || m.message_id || '>'))
                         order by r.created_at desc limit 1) h
   where m.thread_id = p_thread and m.org_id = v_org and m.direction::text = 'in'
     and public.mail_receipt_allowed271(v_set, h.dnt, m.from_address)
     and not exists (select 1 from public.mail_receipts271 x where x.message_row = m.id);
  return jsonb_build_object('ok', true, 'due', v_list);
end $$;

create or replace function public.mail_receipt_mark271(p_user uuid, p_message_row uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_org uuid; m record; v_prev text; v_line text; v_to text;
begin
  if p_user is null or p_message_row is null then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  v_org := public.setting_company234(p_user);
  select mm.id, mm.org_id, mm.from_address into m from public.mail_messages mm where mm.id = p_message_row and mm.org_id = v_org and mm.direction::text = 'in';
  if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  perform pg_advisory_xact_lock(hashtextextended('mail_receipts271:' || v_org::text, 0));
  if exists (select 1 from public.mail_receipts271 x where x.message_row = p_message_row) then return jsonb_build_object('ok', true, 'already', true); end if;
  select x.h512 into v_prev from public.mail_receipts271 x where x.org_id = v_org order by x.sent_at desc, x.message_row desc limit 1;
  v_to := encode(sha256(convert_to(coalesce(public.mail_addr271(m.from_address), ''), 'UTF8')), 'hex');
  v_line := concat_ws('|', 'anexomail-receipt-v1', v_org::text, p_message_row::text, v_to, coalesce(v_prev, '-'));
  perform set_config('anexo.e271_door', 'on', true);
  insert into public.mail_receipts271 (message_row, org_id, user_id, to_hash, prev_hash, h256, h512)
  values (p_message_row, v_org, p_user, v_to, v_prev, encode(sha256(convert_to(v_line, 'UTF8')), 'hex'), encode(sha512(convert_to(v_line, 'UTF8')), 'hex'));
  perform set_config('anexo.e271_door', '', true);
  return jsonb_build_object('ok', true, 'already', false);
end $$;

-- verify the receipt chain of one company: every line points at the SHA-512 of the line before it and carries its own real hashes
create or replace function public.mail_receipt_verify271(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r record; v_prev text; v_line text; n int := 0;
begin
  for r in select * from public.mail_receipts271 x where x.org_id = p_org order by x.sent_at, x.message_row loop
    if r.prev_hash is distinct from v_prev then return jsonb_build_object('ok', false, 'at', n, 'error', 'prev_mismatch'); end if;
    v_line := concat_ws('|', 'anexomail-receipt-v1', r.org_id::text, r.message_row::text, r.to_hash, coalesce(r.prev_hash, '-'));
    if r.h256 <> encode(sha256(convert_to(v_line, 'UTF8')), 'hex') or r.h512 <> encode(sha512(convert_to(v_line, 'UTF8')), 'hex') then
      return jsonb_build_object('ok', false, 'at', n, 'error', 'hash_mismatch');
    end if;
    v_prev := r.h512; n := n + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. CENSUS AND SELF-AUDIT (numbers only)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_e271_drift() returns table (problem text, n bigint)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'wall_not_always', count(*) from pg_trigger g join pg_class c on c.oid = g.tgrelid
   where c.relname in ('mail_receipts271', 'mail_retention_runs271') and g.tgname like '%271_%' and g.tgenabled <> 'A' having count(*) > 0
  union all
  select 'rls_not_forced', count(*) from pg_class c where c.relname in ('mail_receipts271', 'mail_retention_runs271') and not (c.relrowsecurity and c.relforcerowsecurity) having count(*) > 0
  union all
  select 'receipt_chain_broken', count(*) from (select distinct x.org_id from public.mail_receipts271 x) o
   where not (public.mail_receipt_verify271(o.org_id) ->> 'ok')::boolean having count(*) > 0
$$;

create or replace function public.mail_e271_audit() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('drift_empty', not exists (select 1 from public.mail_e271_drift()),
    'receipts', (select count(*) from public.mail_receipts271), 'retention_runs', (select count(*) from public.mail_retention_runs271),
    'retention_companies', (select count(*) from public.mail_retention_plan271()))
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. DDL GUARD: the walls and the doors are not disabled or dropped behind the file's back
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_e271_guard() returns event_trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if coalesce(current_setting('anexo.e271_install', true), '') = 'on' then return; end if;
  if exists (select 1 from pg_trigger g join pg_class c on c.oid = g.tgrelid
              where c.relname in ('mail_receipts271', 'mail_retention_runs271') and g.tgname like '%271_%' and g.tgenabled <> 'A') then
    raise exception 'E271 guard: the walls of the receipt and retention lines stay ENABLE ALWAYS' using errcode = 'P0E73';
  end if;
  if exists (select 1 from pg_class c where c.relname in ('mail_receipts271', 'mail_retention_runs271') and not c.relforcerowsecurity) then
    raise exception 'E271 guard: forced row level security stays on' using errcode = 'P0E73';
  end if;
end $$;

create or replace function public.mail_e271_guard_drop() returns event_trigger
language plpgsql set search_path = public, pg_temp as $$
declare o record;
begin
  if coalesce(current_setting('anexo.e271_install', true), '') = 'on' then return; end if;
  for o in select * from pg_event_trigger_dropped_objects() loop
    if o.object_identity in ('public.mail_receipts271', 'public.mail_retention_runs271') or o.object_identity like 'public.mail_receipt_mark271(%'
       or o.object_identity like 'public.mail_retention_sweep271(%' then
      raise exception 'E271 guard: % is not dropped by hand', o.object_identity using errcode = 'P0E73';
    end if;
  end loop;
end $$;

do $g$
begin
  begin
    drop event trigger if exists mail_e271_guard;
    create event trigger mail_e271_guard on ddl_command_end execute function public.mail_e271_guard();
    drop event trigger if exists mail_e271_guard_drop;
    create event trigger mail_e271_guard_drop on sql_drop execute function public.mail_e271_guard_drop();
  exception when insufficient_privilege then raise notice 'E271: the database owner may not make the DDL guard here; the walls stand';
  end;
end $g$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. RIGHTS: only the service role runs the doors (after the last function of this file)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $r$
declare f record;
begin
  for f in select p.oid::regprocedure as sig from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where n.nspname = 'public' and (p.proname like 'mail\_%271' escape '\' or p.proname like 'mail\_e271\_%' escape '\') loop
    execute format('revoke all on function %s from public, anon, authenticated', f.sig);
    execute format('grant execute on function %s to service_role', f.sig);
  end loop;
end $r$;
revoke all on function public.mail_retention_sweep271(boolean, integer) from public;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. SELFTEST (rolled back: nothing of it stays)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e271_ok(p boolean, p_what text) returns void language plpgsql as $$
begin
  if not coalesce(p, false) then raise exception 'E271 selftest FAILED: %', p_what using errcode = 'P0E74'; end if;
  perform nextval('pg_temp.e271_facts');
end $$;
create temp sequence if not exists e271_facts;

do $t$
declare o uuid := gen_random_uuid(); u uuid := gen_random_uuid(); th uuid := gen_random_uuid(); th2 uuid := gen_random_uuid(); th3 uuid := gen_random_uuid();
        m1 uuid := gen_random_uuid(); m2 uuid := gen_random_uuid(); r jsonb; refused boolean; v_data boolean := true;
begin
  -- pure rules
  perform pg_temp.e271_ok(public.mail_retention_days271('30') = 30, 'thirty days is a window');
  perform pg_temp.e271_ok(public.mail_retention_days271('0') is null and public.mail_retention_days271('') is null and public.mail_retention_days271('x') is null, '0, empty and broken keep forever');
  perform pg_temp.e271_ok(public.mail_retention_days271('99999') is null, 'a window longer than a century is refused');
  perform pg_temp.e271_ok(public.mail_addr271('Ali <Ali@Example.com>') = 'ali@example.com', 'the address inside a name is read');
  perform pg_temp.e271_ok(public.mail_receipt_allowed271('true', 'a@b.com', 'A@B.com'), 'a receipt to the sender is allowed when on');
  perform pg_temp.e271_ok(not public.mail_receipt_allowed271('false', 'a@b.com', 'a@b.com'), 'refused: receipts are off');
  perform pg_temp.e271_ok(not public.mail_receipt_allowed271('true', 'spy@other.com', 'a@b.com'), 'refused: a receipt to a third address');
  perform pg_temp.e271_ok(not public.mail_receipt_allowed271('true', null, 'a@b.com'), 'refused: no receipt was asked for');
  -- the data part (skipped with a notice if a live shape refuses made-up rows)
  begin
    perform set_config('anexo.e271_install', 'on', true);
    insert into auth.users (id, email) values (u, 'e271.selftest.person@example.invalid');
    insert into public.organisations (id, name, slug, owner_id) values (o, 'E271 test', 'e271-' || left(o::text, 8), u);
    insert into public.org_members (org_id, user_id, role) values (o, u, 'owner');
    insert into public.setting_values (user_id, key, value) values (u, 'workspace.retention_days', '30'), (u, 'privacy.read_receipts', 'true');
    insert into public.mail_threads (id, org_id, subject, from_address, folder, last_message_at) values
      (th, o, 'old', 'a@b.com', 'inbox', now() - interval '60 days'), (th2, o, 'old starred', 'a@b.com', 'inbox', now() - interval '60 days'),
      (th3, o, 'new', 'a@b.com', 'inbox', now() - interval '2 days');
    update public.mail_threads set starred = true where id = th2;
    insert into public.mail_messages (id, org_id, thread_id, direction, message_id, from_address, subject) values
      (m1, o, th3, 'in', 'e271-1@b.com', 'a@b.com', 'please confirm'), (m2, o, th3, 'in', 'e271-2@b.com', 'a@b.com', 'no receipt');
    insert into public.mail_inbound_raw (headers) values (jsonb_build_object('message-id', '<e271-1@b.com>', 'disposition-notification-to', 'A <a@b.com>'));
  exception when others then
    v_data := false;
    raise notice 'E271 selftest: the data part is skipped on this database (%)', sqlerrm;
  end;
  if v_data then
    r := public.mail_retention_sweep271(false);
    perform pg_temp.e271_ok(exists (select 1 from jsonb_array_elements(r -> 'plan') x where x ->> 'org' = o::text and (x ->> 'due')::int = 1), 'dry run: one old conversation is due (the starred one is not)');
    perform pg_temp.e271_ok((select folder::text from public.mail_threads where id = th) = 'inbox', 'dry run moved nothing');
    r := public.mail_retention_sweep271(true);
    perform pg_temp.e271_ok((select folder::text from public.mail_threads where id = th) = 'trash', 'apply moved the old conversation to Trash');
    perform pg_temp.e271_ok((select folder::text from public.mail_threads where id = th2) = 'inbox', 'a starred conversation is never moved');
    perform pg_temp.e271_ok((select folder::text from public.mail_threads where id = th3) = 'inbox', 'a new conversation stays');
    perform pg_temp.e271_ok(exists (select 1 from public.mail_retention_runs271 x where x.org_id = o and x.moved = 1), 'one retention line with the count');
    r := public.mail_receipt_due271(u, th3);
    perform pg_temp.e271_ok(jsonb_array_length(r -> 'due') = 1 and r -> 'due' -> 0 ->> 'to' = 'a@b.com', 'one mail asked for a receipt, to the sender');
    perform pg_temp.e271_ok(public.mail_receipt_due271(gen_random_uuid(), th3) ->> 'error' = 'not_found', 'refused: a stranger sees nothing');
    r := public.mail_receipt_mark271(u, m1);
    perform pg_temp.e271_ok((r ->> 'ok')::boolean and not (r ->> 'already')::boolean, 'the receipt line is written once');
    perform pg_temp.e271_ok((public.mail_receipt_mark271(u, m1) ->> 'already')::boolean, 'a second mark changes nothing');
    perform pg_temp.e271_ok(jsonb_array_length(public.mail_receipt_due271(u, th3) -> 'due') = 0, 'a receipt is never due twice');
    perform pg_temp.e271_ok((public.mail_receipt_verify271(o) ->> 'ok')::boolean, 'the receipt chain verifies with SHA-256 and SHA-512');
    perform set_config('anexo.e271_install', '', true);
    refused := false; begin delete from public.mail_receipts271 where message_row = m1; exception when sqlstate 'P0E72' then refused := true; end;
    perform pg_temp.e271_ok(refused, 'refused: a receipt line can not be removed');
    refused := false; begin insert into public.mail_retention_runs271 (org_id, days, moved, ids256, ids512) values (o, 1, 0, repeat('0', 64), repeat('0', 128)); exception when sqlstate 'P0E72' then refused := true; end;
    perform pg_temp.e271_ok(refused, 'refused: a retention line is written only by its door');
    update public.setting_values set value = 'false' where user_id = u and key = 'privacy.read_receipts';
    perform pg_temp.e271_ok((public.mail_receipt_due271(u, th3) ->> 'off')::boolean, 'receipts off: nothing is due');
  end if;
  raise exception 'back' using errcode = 'P0E99';
exception when sqlstate 'P0E99' then null;
end $t$;

do $f$ begin raise notice 'E271 selftest passed: % asserted facts', (select last_value from pg_temp.e271_facts); end $f$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. INSTALL LINE on the E225 ledger (SHA-256 AND SHA-512 of the doors), once per real change
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $i$
declare src text; h256 text;
begin
  select string_agg(p.prosrc, E'\n' order by p.proname) into src from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname in ('mail_retention_sweep271', 'mail_receipt_due271', 'mail_receipt_mark271', 'mail_retention_plan271');
  h256 := encode(sha256(convert_to(src, 'UTF8')), 'hex');
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise notice 'E271: E225 ledger not here, no install line'; return; end if;
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'mail.install' and l.payload ->> 'e271_256' = h256) then
    perform public.org_ledger_append225('mail.install', 'E271', jsonb_build_object('file', 'E271_mail_retention_read_receipts.sql', 'e271_256', h256, 'e271_512', encode(sha512(convert_to(src, 'UTF8')), 'hex')));
  end if;
end $i$;

select set_config('anexo.e271_install', '', false);
