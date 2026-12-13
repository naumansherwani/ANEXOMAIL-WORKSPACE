
-- E236 CRM: THE COMPANY FILTER IN THE DATABASE, THE FOUR-EYES APPROVALS DOOR, THE ASSIGN DOOR, A SHA-256 AND SHA-512 LEDGER, THE COMPANY FILLED IN AT THE SOURCE, AND THE WALL (awam, phase BL-AWAM-BASE = P7-BASE wave B, sub-phase B3; 13 Dec 2026).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E236.sql
-- SCHEMA-FIRST: read before writing: the live snapshot of 8 Dec 2026 (crm_activities, crm_audit, crm_shared_items kind inbox|draft, crm_mentions, crm_approvals state default pending, crm_permissions user_id org_id email role can_see_all_deals
--   can_send_as_shared can_approve, crm_evidence with its no-update trigger; every table has a nullable org_id), org_members (org_id, user_id, role org_role, email, status), and HIS LIVE LOOK of 13 Dec 2026 (wave-b-look.sh):
--   no client grant on the CRM tables, crm_audit 17 rows ALL without org_id, crm_activities 2 of 4 without org_id, crm_permissions 0 rows, approvals 0. READ IN CODE: the old Lovable audit route and our own Rust doors
--   (crmd_glue, crmx_glue, people_glue) write crm_audit and crm_activities WITHOUT org_id; that is why the rows have no company.
-- ADVANCE-RESEARCH: [BL-AWAM-BASE] wave B3. Web search of 13 Dec 2026 (result lists only, nothing quoted): the four-eyes principle (the person who asks may not approve; a decision is final), tenant isolation enforced in the database.
--   Applied below: one door for the decision (only pending, never by the requester, only a person allowed to approve), the company filter in every read, the company filled in by the database for every writer.
-- E-SERIES-READ: E223 (walls, RESTRICTIVE deny policies, ENABLE ALWAYS truncate trigger, guard), E225 (SHA-256 AND SHA-512 double chain, install line on org_ledger_append225), E231 (refusals as data, one refused line per window),
--   E234 (per-owner ledger checked by the database, install switch, wall census), E235 (ownership checked again inside the writing door).
--
-- WHY (findings C1 to C7 of docs/claude/AWAM-WAVEB-B0-AUDIT-13DEC.md, decisions D2 and D3 by his word):
--   C1 activities read the newest 200 rows of ALL companies and filtered in server memory; C2 a founder branch inside an awam door (NOT copied); C3 any member decided any approval, the requester his own, a decision could be
--   flipped, can_approve was never looked at; C4 assign trusted a list that always contained the caller and its audit line could silently fail; C6 the audit table has no chain; C7 every database error looked like "no data".
--   Also found: the screen sends {id, assignee} while the old assign route read only assigned_to, so assigning never worked; rows written without a company were invisible to their own company.
-- WHAT THIS FILE DOES:
--   1. crm_org_fill236: a BEFORE INSERT trigger on six CRM tables fills a missing company from the writer's own membership (only when the person belongs to exactly one company) for EVERY writer (Rust, old code).
--   2. a one-time repair of old rows without a company, only where the answer is unambiguous, written as ONE ledger line per company (crm_evidence is never touched, it is immutable).
--   3. crm_events236: append-only ledger per company, SHA-256 AND SHA-512, checked by the database.
--   4. doors (service role only): crm_ctx236, crm_evidence_list236, crm_activities_list236, crm_shared_list236, crm_shared_assign236, crm_mentions_list236, crm_approvals_list236, crm_approval_decide236,
--      crm_audit_list236, crm_permissions_list236.
--   5. the wall, a census, counts, a DDL guard, the install line on the E225 ledger, and a selftest that is rolled back.
-- Idempotent: safe to run twice.

do $sw$ begin perform set_config('anexo.e236_install', 'on', false); end $sw$;

do $pre$
declare t text;
begin
  foreach t in array array['crm_activities','crm_audit','crm_shared_items','crm_mentions','crm_approvals','crm_permissions','crm_evidence','org_members'] loop
    if to_regclass('public.' || t) is null then raise exception 'E236: public.% is missing; nothing was changed', t; end if;
  end loop;
end $pre$;

create index if not exists crm_activities_org236 on public.crm_activities (org_id, created_at desc);
create index if not exists crm_audit_org236 on public.crm_audit (org_id, created_at desc);
create index if not exists crm_shared_org236 on public.crm_shared_items (org_id, created_at desc);
create index if not exists crm_mentions_org236 on public.crm_mentions (org_id, created_at desc);
create index if not exists crm_approvals_org236 on public.crm_approvals (org_id, created_at desc);
create index if not exists org_members_email236 on public.org_members (lower(email));

-- 1. THE LEDGER (one chain per company)
create table if not exists public.crm_events236 (
  org_id uuid not null,
  seq bigint not null,
  kind text not null check (kind in ('approval.approved','approval.rejected','approval.refused','shared.assign','shared.refused','repair.org')),
  actor text not null,
  target text,
  detail jsonb not null default '{}'::jsonb,
  at timestamptz not null default now(),
  prev256 text not null, h256 text not null, prev512 text not null, h512 text not null,
  primary key (org_id, seq)
);
create index if not exists crm_events236_brake on public.crm_events236 (org_id, kind, actor, target, at desc);
alter table public.crm_events236 enable row level security;
alter table public.crm_events236 force row level security;

create or replace function public.crm_event_text236(p_org uuid, p_seq bigint, p_kind text, p_actor text, p_target text, p_detail jsonb, p_at timestamptz) returns text
language sql immutable set search_path = public, pg_temp as $$
  select p_org::text || '|' || p_seq::text || '|' || p_kind || '|' || p_actor || '|' || coalesce(p_target, '') || '|' || p_detail::text || '|' || to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')
$$;

create or replace function public.crm_event_guard236() returns trigger
language plpgsql set search_path = public, pg_temp as $$
declare t text; l record;
begin
  if tg_op <> 'INSERT' then raise exception 'E236: crm_events236 is append-only (% refused)', tg_op using errcode = '42501'; end if;
  select seq, h256, h512 into l from public.crm_events236 where org_id = new.org_id order by seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E236: ledger line out of order' using errcode = '23514'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then raise exception 'E236: ledger line does not follow the line before it' using errcode = '23514'; end if;
  t := public.crm_event_text236(new.org_id, new.seq, new.kind, new.actor, new.target, new.detail, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E236: ledger line hashes are wrong' using errcode = '23514';
  end if;
  return new;
end $$;
drop trigger if exists crm_events_guard236 on public.crm_events236;
create trigger crm_events_guard236 before insert or update or delete on public.crm_events236 for each row execute function public.crm_event_guard236();
alter table public.crm_events236 enable always trigger crm_events_guard236;

create or replace function public.crm_event_add236(p_org uuid, p_kind text, p_actor text, p_target text, p_detail jsonb) returns bigint
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; v_seq bigint; v_at timestamptz := clock_timestamp(); t text; p256 text; p512 text; d jsonb := coalesce(p_detail, '{}'::jsonb);
begin
  perform pg_advisory_xact_lock(hashtextextended('crm_events236:' || p_org::text, 0));
  select seq, h256, h512 into l from public.crm_events236 where org_id = p_org order by seq desc limit 1;
  v_seq := coalesce(l.seq, 0) + 1; p256 := coalesce(l.h256, repeat('0', 64)); p512 := coalesce(l.h512, repeat('0', 128));
  t := public.crm_event_text236(p_org, v_seq, p_kind, p_actor, p_target, d, v_at);
  insert into public.crm_events236 (org_id, seq, kind, actor, target, detail, at, prev256, h256, prev512, h512)
  values (p_org, v_seq, p_kind, p_actor, p_target, d, v_at, p256, encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex'), p512, encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex'));
  return v_seq;
end $$;

create or replace function public.crm_events_verify236(p_org uuid default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; o uuid := null; h256 text; h512 text; n bigint := 0; t text;
begin
  for r in select * from public.crm_events236 where p_org is null or org_id = p_org order by org_id, seq loop
    if o is distinct from r.org_id then o := r.org_id; h256 := repeat('0', 64); h512 := repeat('0', 128); end if;
    t := public.crm_event_text236(r.org_id, r.seq, r.kind, r.actor, r.target, r.detail, r.at);
    if r.prev256 <> h256 or r.h256 <> encode(sha256(convert_to(r.prev256 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'org_id', r.org_id, 'seq', r.seq); end if;
    if r.prev512 <> h512 or r.h512 <> encode(sha512(convert_to(r.prev512 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'org_id', r.org_id, 'seq', r.seq); end if;
    h256 := r.h256; h512 := r.h512; n := n + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n);
end $$;

-- 2. THE COMPANY OF A WRITER, ONLY WHEN IT IS UNAMBIGUOUS
create or replace function public.crm_org_of_email236(p_email text) returns uuid
language sql stable security definer set search_path = public, pg_temp as $$
  select case when count(distinct m.org_id) = 1 then min(m.org_id::text)::uuid end
    from public.org_members m where lower(m.email) = lower(btrim(coalesce(p_email, ''))) and btrim(coalesce(p_email, '')) <> ''
     and coalesce(m.status::text, 'active') not in ('revoked', 'removed', 'suspended', 'left')
$$;

create or replace function public.crm_org_fill236() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare who text;
begin
  if new.org_id is not null then return new; end if;
  who := case tg_table_name when 'crm_approvals' then to_jsonb(new) ->> 'requested_by' else to_jsonb(new) ->> 'actor' end;
  new.org_id := public.crm_org_of_email236(who);
  return new;
exception when others then return new;   -- never blocks a writer; the census counts rows left without a company
end $$;

do $fill$
declare t text;
begin
  foreach t in array array['crm_activities','crm_audit','crm_mentions','crm_approvals','crm_evidence','crm_shared_items'] loop
    execute format('drop trigger if exists crm_org_fill236 on public.%I', t);
    execute format('create trigger crm_org_fill236 before insert on public.%I for each row execute function public.crm_org_fill236()', t);
    execute format('alter table public.%I enable always trigger crm_org_fill236', t);
  end loop;
end $fill$;

-- one-time repair of old rows (unambiguous only; crm_evidence is immutable and already carries its company)
do $repair$
declare r record;
begin
  for r in
    with a as (update public.crm_audit x set org_id = public.crm_org_of_email236(x.actor) where x.org_id is null and public.crm_org_of_email236(x.actor) is not null returning x.org_id, 'crm_audit'::text tbl),
         b as (update public.crm_activities x set org_id = public.crm_org_of_email236(x.actor) where x.org_id is null and public.crm_org_of_email236(x.actor) is not null returning x.org_id, 'crm_activities'::text tbl),
         c as (update public.crm_mentions x set org_id = public.crm_org_of_email236(x.actor) where x.org_id is null and public.crm_org_of_email236(x.actor) is not null returning x.org_id, 'crm_mentions'::text tbl),
         d as (update public.crm_approvals x set org_id = public.crm_org_of_email236(x.requested_by) where x.org_id is null and public.crm_org_of_email236(x.requested_by) is not null returning x.org_id, 'crm_approvals'::text tbl)
    select org_id, jsonb_object_agg(tbl, n) counts from (select org_id, tbl, count(*) n from (select * from a union all select * from b union all select * from c union all select * from d) u group by org_id, tbl) g group by org_id
  loop
    perform public.crm_event_add236(r.org_id, 'repair.org', 'E236', null, jsonb_build_object('rows_given_their_company', r.counts));
  end loop;
end $repair$;

-- 3. CONTEXT: the caller's company, email and right to approve
create or replace function public.crm_ctx236(p_user uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((
    select jsonb_build_object('ok', true, 'org_id', m.org_id, 'email', lower(coalesce(m.email, '')), 'role', m.role::text,
      'can_approve', m.role::text in ('owner','admin') or exists (select 1 from public.crm_permissions p where p.org_id = m.org_id and p.user_id = p_user and p.can_approve))
      from public.org_members m where m.user_id = p_user and m.org_id is not null and coalesce(m.status::text, 'active') not in ('revoked', 'removed', 'suspended', 'left')
     order by m.created_at limit 1), jsonb_build_object('ok', false, 'error', 'no_workspace'))
$$;

-- 4. READ DOORS: the company filter in the database, then the limit (C1); an error stays an error (C7)
create or replace function public.crm_evidence_list236(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare c jsonb := public.crm_ctx236(p_user);
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  return jsonb_build_object('ok', true, 'entries', coalesce((select jsonb_agg(jsonb_build_object('id', e.id, 'actor', e.actor, 'decision', e.decision, 'why', e.why, 'source_table', e.source_table, 'source_id', e.source_id,
    'action', e.action, 'result', e.result, 'created_at', e.created_at) order by e.created_at desc) from (select * from public.crm_evidence where org_id = (c ->> 'org_id')::uuid order by created_at desc limit 100) e), '[]'::jsonb));
end $$;

create or replace function public.crm_activities_list236(p_user uuid, p_deal uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare c jsonb := public.crm_ctx236(p_user);
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  return jsonb_build_object('ok', true, 'activities', coalesce((select jsonb_agg(jsonb_build_object('id', a.id, 'kind', a.kind, 'actor', a.actor, 'subject', a.subject, 'body', a.body, 'deal_id', a.deal_id,
    'contact_email', a.contact_email, 'created_at', a.created_at) order by a.created_at desc)
    from (select * from public.crm_activities where org_id = (c ->> 'org_id')::uuid and (p_deal is null or deal_id = p_deal) order by created_at desc limit 200) a), '[]'::jsonb));
end $$;

create or replace function public.crm_shared_list236(p_user uuid, p_kind text default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare c jsonb := public.crm_ctx236(p_user); k text := nullif(btrim(coalesce(p_kind, '')), '');
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  if k is not null and k not in ('inbox','draft') then return jsonb_build_object('ok', false, 'error', 'bad_kind'); end if;
  return jsonb_build_object('ok', true, 'items', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'kind', s.kind, 'subject', s.subject, 'preview', coalesce(s.preview, ''), 'from_address', coalesce(s.from_address, ''),
    'assigned_to', s.assigned_to, 'state', s.state, 'thread_id', s.thread_id, 'created_at', s.created_at) order by s.created_at desc)
    from (select * from public.crm_shared_items where org_id = (c ->> 'org_id')::uuid and (k is null or kind = k) order by created_at desc limit 200) s), '[]'::jsonb));
end $$;

create or replace function public.crm_mentions_list236(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare c jsonb := public.crm_ctx236(p_user);
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  return jsonb_build_object('ok', true, 'mentions', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'actor', x.actor, 'target', x.target, 'context', x.context, 'thread_id', x.thread_id, 'deal_id', x.deal_id,
    'read', x.read, 'created_at', x.created_at) order by x.created_at desc) from (select * from public.crm_mentions where org_id = (c ->> 'org_id')::uuid order by created_at desc limit 200) x), '[]'::jsonb));
end $$;

create or replace function public.crm_approvals_list236(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare c jsonb := public.crm_ctx236(p_user); me text;
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  me := c ->> 'email';
  return jsonb_build_object('ok', true, 'approvals', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'requested_by', x.requested_by, 'subject', x.subject, 'reason', x.reason, 'amount', x.amount, 'currency', x.currency,
    'state', x.state, 'decided_by', x.decided_by, 'decided_at', x.decided_at, 'created_at', x.created_at,
    'can_decide', x.state = 'pending' and (c ->> 'can_approve')::boolean and lower(x.requested_by) <> me) order by x.created_at desc)
    from (select * from public.crm_approvals where org_id = (c ->> 'org_id')::uuid order by created_at desc limit 200) x), '[]'::jsonb));
end $$;

create or replace function public.crm_audit_list236(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare c jsonb := public.crm_ctx236(p_user);
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  return jsonb_build_object('ok', true, 'entries', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'actor', x.actor, 'action', x.action, 'target', x.target, 'ip', x.ip, 'created_at', x.created_at) order by x.created_at desc)
    from (select * from public.crm_audit where org_id = (c ->> 'org_id')::uuid order by created_at desc limit 200) x), '[]'::jsonb));
end $$;

create or replace function public.crm_permissions_list236(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare c jsonb := public.crm_ctx236(p_user);
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  return jsonb_build_object('ok', true, 'members', coalesce((select jsonb_agg(jsonb_build_object('user_id', p.user_id, 'email', coalesce(p.email, ''), 'role', coalesce(p.role, 'member'),
    'can_see_all_deals', p.can_see_all_deals, 'can_send_as_shared', p.can_send_as_shared, 'can_approve', p.can_approve) order by p.email)
    from public.crm_permissions p where p.org_id = (c ->> 'org_id')::uuid), '[]'::jsonb));
end $$;

-- 5. WRITE DOORS
-- assign (C4): the item and the person must both belong to the caller's company; a done item is closed; one transaction with the audit line and the ledger line
create or replace function public.crm_shared_assign236(p_user uuid, p_item uuid, p_assignee text, p_ip text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; who text := lower(btrim(coalesce(p_assignee, ''))); it record; ip text := left(nullif(btrim(coalesce(p_ip, '')), ''), 64);
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  org := (c ->> 'org_id')::uuid;
  if p_item is null or who = '' then return jsonb_build_object('ok', false, 'error', 'item_id_and_assignee_required'); end if;
  if not exists (select 1 from public.org_members m where m.org_id = org and lower(m.email) = who and coalesce(m.status::text, 'active') not in ('revoked', 'removed', 'suspended', 'left')) then
    return jsonb_build_object('ok', false, 'error', 'assignee_not_in_workspace');
  end if;
  select * into it from public.crm_shared_items where id = p_item and org_id = org for update;
  if not found then return jsonb_build_object('ok', false, 'error', 'item_not_found'); end if;
  if it.state = 'done' then return jsonb_build_object('ok', false, 'error', 'item_closed'); end if;
  if it.assigned_to is not distinct from who and it.state = 'assigned' then return jsonb_build_object('ok', true, 'unchanged', true); end if;
  update public.crm_shared_items set assigned_to = who, state = 'assigned' where id = p_item;
  insert into public.crm_audit (org_id, actor, action, target, ip) values (org, c ->> 'email', 'shared.assign', p_item::text || '->' || who, ip);
  perform public.crm_event_add236(org, 'shared.assign', c ->> 'email', p_item::text, jsonb_build_object('from', it.assigned_to, 'to', who));
  return jsonb_build_object('ok', true);
end $$;

-- decide (C3, four eyes): only pending; never the requester; only a person allowed to approve (can_approve, owner, admin); final once decided;
-- a refused try is ONE ledger line per person and approval in ten minutes
create or replace function public.crm_approval_decide236(p_user uuid, p_id uuid, p_decision text, p_ip text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; me text; a record; why text := null; ip text := left(nullif(btrim(coalesce(p_ip, '')), ''), 64);
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  org := (c ->> 'org_id')::uuid; me := c ->> 'email';
  if p_id is null or p_decision is null or p_decision not in ('approved','rejected') then return jsonb_build_object('ok', false, 'error', 'approval_id_and_decision_required'); end if;
  select * into a from public.crm_approvals where id = p_id and org_id = org for update;
  if not found then return jsonb_build_object('ok', false, 'error', 'approval_not_found'); end if;
  if a.state <> 'pending' then why := 'already_decided';
  elsif lower(a.requested_by) = me then why := 'requester_cannot_decide';
  elsif not (c ->> 'can_approve')::boolean then why := 'not_allowed_to_approve';
  end if;
  if why is not null then
    if not exists (select 1 from public.crm_events236 e where e.org_id = org and e.kind = 'approval.refused' and e.actor = me and e.target = p_id::text and e.at > now() - interval '10 minutes') then
      perform public.crm_event_add236(org, 'approval.refused', me, p_id::text, jsonb_build_object('reason', why, 'asked', p_decision));
    end if;
    return jsonb_build_object('ok', false, 'error', why);
  end if;
  update public.crm_approvals set state = p_decision, decided_by = me, decided_at = clock_timestamp() where id = p_id;
  insert into public.crm_audit (org_id, actor, action, target, ip) values (org, me, 'approval.' || p_decision, p_id::text, ip);
  perform public.crm_event_add236(org, 'approval.' || p_decision, me, p_id::text, jsonb_build_object('requested_by', a.requested_by, 'amount', a.amount, 'currency', a.currency));
  return jsonb_build_object('ok', true, 'state', p_decision);
end $$;

-- a decided approval can never be changed again, also not by a direct statement (the door is not the only guard)
create or replace function public.crm_approval_final236() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if tg_op = 'DELETE' then
    if old.state <> 'pending' then raise exception 'E236: a decided approval cannot be deleted' using errcode = '42501'; end if;
    return old;
  end if;
  if old.state <> 'pending' and (new.state is distinct from old.state or new.decided_by is distinct from old.decided_by or new.decided_at is distinct from old.decided_at) then
    raise exception 'E236: a decided approval is final' using errcode = '42501';
  end if;
  if old.state = 'pending' and new.state <> 'pending' and (new.decided_by is null or lower(new.decided_by) = lower(old.requested_by)) then
    raise exception 'E236: the person who asked cannot decide (four eyes)' using errcode = '42501';
  end if;
  return new;
end $$;
drop trigger if exists crm_approval_final236 on public.crm_approvals;
create trigger crm_approval_final236 before update or delete on public.crm_approvals for each row execute function public.crm_approval_final236();
alter table public.crm_approvals enable always trigger crm_approval_final236;

-- 6. THE WALL
create or replace function public.crm_truncate_wall236() returns trigger language plpgsql set search_path = public, pg_temp as $$
begin raise exception 'E236: % cannot be emptied', tg_table_name using errcode = '42501'; end $$;

do $wall$
declare t text; op text;
begin
  foreach t in array array['crm_activities','crm_audit','crm_shared_items','crm_mentions','crm_approvals','crm_permissions','crm_evidence','crm_events236'] loop
    execute format('revoke all on public.%I from anon', t);
    execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from authenticated', t);
    execute format('alter table public.%I enable row level security', t);
    foreach op in array array['insert','update','delete'] loop
      execute format('drop policy if exists deny_client_%s236 on public.%I', op, t);
      if op = 'insert' then execute format('create policy deny_client_%s236 on public.%I as restrictive for insert to anon, authenticated with check (false)', op, t);
      else execute format('create policy deny_client_%s236 on public.%I as restrictive for %s to anon, authenticated using (false)', op, t, op); end if;
    end loop;
    execute format('drop trigger if exists truncate_wall236 on public.%I', t);
    execute format('create trigger truncate_wall236 before truncate on public.%I for each statement execute function public.crm_truncate_wall236()', t);
    execute format('alter table public.%I enable always trigger truncate_wall236', t);
  end loop;
  revoke all on public.crm_events236 from authenticated;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    revoke update, delete, truncate, references, trigger on public.crm_events236 from service_role;
    grant select, insert on public.crm_events236 to service_role;
    drop policy if exists service_all236 on public.crm_events236;
    create policy service_all236 on public.crm_events236 for all to service_role using (true) with check (true);
  end if;
  execute 'drop policy if exists owner_all236 on public.crm_events236';
  execute format('create policy owner_all236 on public.crm_events236 for all to %I using (true) with check (true)', current_user);
end $wall$;

do $acl$
declare f text;
begin
  foreach f in array array['crm_event_add236(uuid,text,text,text,jsonb)','crm_events_verify236(uuid)','crm_org_of_email236(text)','crm_ctx236(uuid)','crm_evidence_list236(uuid)','crm_activities_list236(uuid,uuid)',
    'crm_shared_list236(uuid,text)','crm_mentions_list236(uuid)','crm_approvals_list236(uuid)','crm_audit_list236(uuid)','crm_permissions_list236(uuid)','crm_shared_assign236(uuid,uuid,text,text)',
    'crm_approval_decide236(uuid,uuid,text,text)'] loop
    execute format('revoke all on function public.%s from public', f);
    if exists (select 1 from pg_roles where rolname = 'anon') then execute format('revoke all on function public.%s from anon, authenticated', f); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') and f not like 'crm_event_add236%' then execute format('grant execute on function public.%s to service_role', f); end if;
  end loop;
end $acl$;

-- 7. CENSUS + COUNTS
create or replace function public.crm_wall_drift236() returns table (item text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'client write right: ' || g.grantee || ' ' || g.privilege_type || ' on ' || g.table_name from information_schema.role_table_grants g
   where g.table_schema = 'public' and g.table_name in ('crm_activities','crm_audit','crm_shared_items','crm_mentions','crm_approvals','crm_permissions','crm_evidence','crm_events236')
     and g.grantee in ('anon','authenticated') and (g.privilege_type in ('INSERT','UPDATE','DELETE','TRUNCATE','REFERENCES','TRIGGER') or g.grantee = 'anon')
  union all
  select 'row level security off: ' || c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname in ('crm_activities','crm_audit','crm_shared_items','crm_mentions','crm_approvals','crm_permissions','crm_evidence','crm_events236') and not c.relrowsecurity
  union all
  select 'deny policy missing: ' || t.n || ' ' || o.op from (values ('crm_activities'),('crm_audit'),('crm_shared_items'),('crm_mentions'),('crm_approvals'),('crm_permissions'),('crm_evidence'),('crm_events236')) t(n), (values ('insert'),('update'),('delete')) o(op)
   where not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t.n)::regclass and p.polname = 'deny_client_' || o.op || '236' and not p.polpermissive)
  union all
  select 'truncate wall missing or not ALWAYS: ' || t.n from (values ('crm_activities'),('crm_audit'),('crm_shared_items'),('crm_mentions'),('crm_approvals'),('crm_permissions'),('crm_evidence'),('crm_events236')) t(n)
   where not exists (select 1 from pg_trigger g where g.tgrelid = ('public.' || t.n)::regclass and g.tgname = 'truncate_wall236' and g.tgenabled = 'A')
  union all
  select 'company fill missing or not ALWAYS: ' || t.n from (values ('crm_activities'),('crm_audit'),('crm_mentions'),('crm_approvals'),('crm_evidence'),('crm_shared_items')) t(n)
   where not exists (select 1 from pg_trigger g where g.tgrelid = ('public.' || t.n)::regclass and g.tgname = 'crm_org_fill236' and g.tgenabled = 'A')
  union all
  select 'approval final guard missing or not ALWAYS' where not exists (select 1 from pg_trigger g where g.tgrelid = 'public.crm_approvals'::regclass and g.tgname = 'crm_approval_final236' and g.tgenabled = 'A')
  union all
  select 'ledger guard missing or not ALWAYS' where not exists (select 1 from pg_trigger g where g.tgrelid = 'public.crm_events236'::regclass and g.tgname = 'crm_events_guard236' and g.tgenabled = 'A')
$$;

create or replace function public.crm_counts236() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('ledger_lines', (select count(*) from public.crm_events236),
    'without_company', jsonb_build_object('crm_audit', (select count(*) from public.crm_audit where org_id is null), 'crm_activities', (select count(*) from public.crm_activities where org_id is null),
      'crm_mentions', (select count(*) from public.crm_mentions where org_id is null), 'crm_approvals', (select count(*) from public.crm_approvals where org_id is null)),
    'pending_approvals', (select count(*) from public.crm_approvals where state = 'pending'), 'approvers', (select count(*) from public.crm_permissions where can_approve))
$$;
revoke all on function public.crm_wall_drift236() from public;
revoke all on function public.crm_counts236() from public;
do $g$ begin
  if exists (select 1 from pg_roles where rolname = 'anon') then revoke all on function public.crm_wall_drift236() from anon, authenticated; revoke all on function public.crm_counts236() from anon, authenticated; end if;
  if exists (select 1 from pg_roles where rolname = 'service_role') then grant execute on function public.crm_wall_drift236() to service_role; grant execute on function public.crm_counts236() to service_role; end if;
end $g$;

-- 8. DDL GUARD
create or replace function public.crm_guard236() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare v text; b text;
begin
  if coalesce(current_setting('anexo.e236_install', true), '') = 'on' then return; end if;
  if to_regclass('public.crm_events236') is null or to_regprocedure('public.crm_approval_decide236(uuid,uuid,text,text)') is null or to_regprocedure('public.crm_ctx236(uuid)') is null
     or to_regprocedure('public.crm_shared_assign236(uuid,uuid,text,text)') is null then
    raise exception 'E236 guard: a CRM door or the ledger may not be dropped' using errcode = '42501';
  end if;
  select string_agg(item, '; ') into v from public.crm_wall_drift236();
  if v is not null then raise exception 'E236 guard: this statement would open the CRM wall (%)', left(v, 300) using errcode = '42501'; end if;
  b := pg_get_functiondef('public.crm_approval_decide236(uuid,uuid,text,text)'::regprocedure);
  if position('requester_cannot_decide' in b) = 0 or position('not_allowed_to_approve' in b) = 0 or position('already_decided' in b) = 0 then
    raise exception 'E236 guard: the approvals door must keep the four-eyes rule' using errcode = '42501';
  end if;
end $$;
do $ev$
begin
  drop event trigger if exists crm_guard236;
  drop event trigger if exists crm_guard236_drop;
  create event trigger crm_guard236 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER', 'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION')
    execute function public.crm_guard236();
  create event trigger crm_guard236_drop on sql_drop execute function public.crm_guard236();
exception when insufficient_privilege then
  raise notice 'E236: the DDL guard needs the database owner; the walls and doors stand without it';
end $ev$;

-- 9. INSTALL LINE on the E225 governance ledger
do $led$
declare v text;
begin
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise notice 'E236: E225 ledger not present, install line skipped'; return; end if;
  v := encode(sha512(convert_to(pg_get_functiondef('public.crm_approval_decide236(uuid,uuid,text,text)'::regprocedure) || pg_get_functiondef('public.crm_ctx236(uuid)'::regprocedure), 'UTF8')), 'hex');
  if to_regclass('public.org_sys_ledger225') is not null and exists (select 1 from public.org_sys_ledger225 where kind = 'crm.install' and payload ->> 'sha512' = v) then return; end if;
  perform public.org_ledger_append225('crm.install', 'E236',
    jsonb_build_object('sha512', v, 'sha256', encode(sha256(convert_to(pg_get_functiondef('public.crm_approval_decide236(uuid,uuid,text,text)'::regprocedure), 'UTF8')), 'hex')));
exception when others then raise notice 'E236: install line not written (%), nothing else is affected', sqlerrm;
end $led$;

-- 10. SELFTEST (rolled back; asserted facts with refusals)
do $st$
declare o1 uuid := gen_random_uuid(); o2 uuid := gen_random_uuid(); owner_u uuid := gen_random_uuid(); req_u uuid := gen_random_uuid(); mem_u uuid := gen_random_uuid(); appr_u uuid := gen_random_uuid(); other_u uuid := gen_random_uuid();
  ap uuid; ap2 uuid; it uuid; r jsonb; n int := 0; v text; i int;
begin
  begin
    begin
      insert into public.org_members (org_id, user_id, role, email, status) values
        (o1, owner_u, 'owner', 'owner236@example.test', 'active'), (o1, req_u, 'member', 'req236@example.test', 'active'), (o1, mem_u, 'member', 'mem236@example.test', 'active'),
        (o1, appr_u, 'member', 'appr236@example.test', 'active'), (o2, other_u, 'owner', 'other236@example.test', 'active');
      insert into public.crm_permissions (user_id, org_id, email, role, can_approve) values (appr_u, o1, 'appr236@example.test', 'member', true);
    exception when foreign_key_violation or not_null_violation or check_violation then
      raise notice 'E236 selftest: org rows need real accounts on this database; data part skipped (walls and census are still checked)';
      raise exception using errcode = 'P0E36';
    end;
    assert public.crm_ctx236(gen_random_uuid()) ->> 'error' = 'no_workspace', 'F1 REFUSAL: a person without a company'; n := n + 1;
    insert into public.crm_audit (actor, action, target) values ('req236@example.test', 'test.action', 'x');
    assert (select org_id from public.crm_audit where actor = 'req236@example.test' and action = 'test.action') = o1, 'F2 a writer that forgets the company gets it filled in by the database'; n := n + 1;
    insert into public.crm_activities (kind, actor, subject) values ('note', 'nobody236@example.test', 'stray');
    assert (select org_id from public.crm_activities where actor = 'nobody236@example.test') is null, 'F3 an unknown writer stays without a company (never guessed)'; n := n + 1;
    for i in 1..250 loop insert into public.crm_activities (org_id, kind, actor, subject) values (o2, 'note', 'other236@example.test', 'noise'); end loop;
    insert into public.crm_activities (org_id, kind, actor, subject) values (o1, 'note', 'mem236@example.test', 'mine');
    r := public.crm_activities_list236(mem_u, null);
    assert jsonb_array_length(r -> 'activities') = 1 and (r -> 'activities' -> 0 ->> 'subject') = 'mine' and not (r -> 'activities')::text like '%noise%', 'F4 activities: the own company only, never pushed out by another company (C1)'; n := n + 1;
    insert into public.crm_approvals (org_id, requested_by, subject, reason, amount) values (o1, 'req236@example.test', 'Discount', 'Big client', 500) returning id into ap;
    assert public.crm_approval_decide236(req_u, ap, 'approved') ->> 'error' = 'requester_cannot_decide', 'F5 REFUSAL: the requester cannot decide his own (four eyes)'; n := n + 1;
    assert public.crm_approval_decide236(mem_u, ap, 'approved') ->> 'error' = 'not_allowed_to_approve', 'F6 REFUSAL: a member without the right to approve'; n := n + 1;
    assert public.crm_approval_decide236(other_u, ap, 'approved') ->> 'error' = 'approval_not_found', 'F7 REFUSAL: another company cannot see or decide it'; n := n + 1;
    assert public.crm_approval_decide236(appr_u, ap, 'maybe') ->> 'error' = 'approval_id_and_decision_required', 'F8 REFUSAL: a decision outside approved and rejected'; n := n + 1;
    assert (public.crm_approval_decide236(appr_u, ap, 'approved') ->> 'ok')::boolean, 'F9 a person with can_approve decides'; n := n + 1;
    assert public.crm_approval_decide236(owner_u, ap, 'rejected') ->> 'error' = 'already_decided', 'F10 REFUSAL: a decision is final, not even the owner flips it'; n := n + 1;
    begin update public.crm_approvals set state = 'rejected' where id = ap; assert false, 'F11'; exception when insufficient_privilege then n := n + 1; end;
    insert into public.crm_approvals (org_id, requested_by, subject, reason) values (o1, 'req236@example.test', 'Second', 'x') returning id into ap2;
    begin update public.crm_approvals set state = 'approved', decided_by = 'req236@example.test' where id = ap2; assert false, 'F12'; exception when insufficient_privilege then n := n + 1; end;
    assert (public.crm_approval_decide236(owner_u, ap2, 'rejected') ->> 'ok')::boolean, 'F13 the owner may decide'; n := n + 1;
    perform public.crm_approval_decide236(mem_u, ap2, 'approved'); perform public.crm_approval_decide236(mem_u, ap2, 'approved');
    assert (select count(*) from public.crm_events236 where org_id = o1 and kind = 'approval.refused' and actor = 'mem236@example.test' and target = ap2::text) = 1, 'F14 refused tries leave ONE line per window'; n := n + 1;
    assert (select bool_and((x ->> 'can_decide')::boolean = false) from jsonb_array_elements(public.crm_approvals_list236(req_u) -> 'approvals') x), 'F15 the list tells the requester he cannot decide'; n := n + 1;
    insert into public.crm_shared_items (org_id, kind, subject) values (o1, 'inbox', 'Hello') returning id into it;
    assert public.crm_shared_assign236(mem_u, it, 'other236@example.test') ->> 'error' = 'assignee_not_in_workspace', 'F16 REFUSAL: a person of another company'; n := n + 1;
    assert public.crm_shared_assign236(other_u, it, 'other236@example.test') ->> 'error' = 'item_not_found', 'F17 REFUSAL: another company cannot touch the item'; n := n + 1;
    r := public.crm_shared_assign236(mem_u, it, 'APPR236@example.test');
    assert (r ->> 'ok')::boolean and (select assigned_to from public.crm_shared_items where id = it) = 'appr236@example.test', format('F18 assign works, names are compared without case (%s)', r); n := n + 1;
    assert (select count(*) from public.crm_audit where org_id = o1 and action = 'shared.assign') = 1, 'F19 the audit line carries the company'; n := n + 1;
    assert public.crm_shared_list236(mem_u, 'spam') ->> 'error' = 'bad_kind', 'F20 REFUSAL: an unknown kind'; n := n + 1;
    assert jsonb_array_length(public.crm_audit_list236(other_u) -> 'entries') = 0 and jsonb_array_length(public.crm_audit_list236(mem_u) -> 'entries') >= 3, 'F21 audit is per company (no founder branch)'; n := n + 1;
    assert (public.crm_permissions_list236(mem_u) -> 'members' -> 0 ->> 'can_approve')::boolean, 'F22 permissions show can_approve'; n := n + 1;
    assert (public.crm_events_verify236(o1) ->> 'ok')::boolean, 'F23 the company ledger verifies (SHA-256 and SHA-512)'; n := n + 1;
    begin update public.crm_events236 set kind = 'shared.assign' where org_id = o1; assert false, 'F24'; exception when insufficient_privilege then n := n + 1; end;
    begin delete from public.crm_events236 where org_id = o1; assert false, 'F25'; exception when insufficient_privilege then n := n + 1; end;
    begin truncate public.crm_audit; assert false, 'F26'; exception when insufficient_privilege then n := n + 1; end;
    raise notice 'E236 selftest: % facts passed', n;
    raise exception using errcode = 'P0E36';
  exception when sqlstate 'P0E36' then null;
  end;
  select string_agg(item, '; ') into v from public.crm_wall_drift236();
  if v is not null then raise exception 'E236: the wall census is not empty: %', v; end if;
end $st$;

do $sw$ begin perform set_config('anexo.e236_install', 'off', false); end $sw$;
