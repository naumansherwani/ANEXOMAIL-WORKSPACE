
-- E299 A BLOCK THAT IS FAIR: EVERY BLOCK CAN BE APPEALED, PERMANENT ONLY WITH WRITTEN EVIDENCE AND A PERSON, AN APPEAL STOPS THE DELETION, NOBODY IS FORGOTTEN IN A HOLD (awam, every package, phase AW-FAIR-BLOCKS, order row 3c.3d-4)
--   list docs/claude/AW-FAIR-BLOCKS-PLAN-01JAN.md FB-1 to FB-16
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E299.sql
-- HIS WORD 1 Jan 2027 06:54: "IS MAIN SE KYA LOOPHOLES HAI YA NAHI HAI FINAL FASILA TUM KERO GAY AGAR HAI TOH FIX KER DO"; 07:50: "SAB FAISLAY PE HAAN HAI JO ANEXOMAIL KE INTEREST MAIN BEST HAI WOH KERO".
-- PLAIN FILE (docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md): pasted once, run once. A lock is asked for at most 2 seconds and asked again.
-- SCHEMA-FIRST: read before writing: identity_bans, identity_signals, identity_account_state, identity_signup_appeals, identity_vault_policy, account_integrity, account_integrity_log, account_integrity_notices, device_ban_appeals, device_bans,
--   account_recovery, org_system_ledger225, auth.users.
-- E-SERIES-READ: E66 (the vault of blocked people: bans, lifting, cleaning), E68 (block, release and appeal joined to the vault, the appeal of a person who is not signed in), E70 (the hold, its 30 days, the limits of the first week),
--   E71 (the word to an approved person), E72 (evidence of an appeal), E225 (install line), E297 (one person, one account, the texts on record), E298 (the shape of walls, record and guard of this file)
-- ONE TRUTH, NO COPY: who is blocked stands in E66, who is held in E70, who may decide in safety_can_review. This file holds only what stood nowhere: the written evidence, the mails and the record.
-- ADVANCE-RESEARCH: [AW-FAIR-BLOCKS] his own list of 1 Jan 2027 06:54 was the reading of this step; each point was held against the code. Two pages read 1 Jan 2027 and applied here: GDPR article 22 (no decision by a machine alone: a person, his own words, a way to contest: section 4 and 6),
--   Digital Services Act article 20 (a wrong block is undone at once, and the person is told the decision with its reason: section 5, and the mails review_yes and review_no of section 7)
-- WHAT WAS WRONG BEFORE THIS FILE:
--   1) a severe or permanent block was written as not appealable, and an accepted appeal did not lift it, although the privacy page says that every block can be appealed.
--   2) fraud and severe pattern became permanent by themselves: no person and no written evidence was asked.
--   3) an appeal did not stop the deletion: 72 hours after the block the account was gone although a person had not yet read the appeal; an appeal that was won brought nothing back, and the account stayed blocked.
--   4) a person whose account is on hold could not ask for a review: the answer was "nothing to appeal".
--   5) a person whose review was refused, or whose block was lifted, was never told.
--   6) a hold nobody looked at ended after 30 days against the person, and nobody was warned before, neither he nor we.
-- Nothing is deleted. No block is lifted by this file: a permanent block without evidence gets an end, two years after it began. Idempotent: safe to run twice.

do $sw$ begin
  perform set_config('anexo.e299_install', 'on', false);
  perform set_config('client_min_messages', 'warning', false);
  perform set_config('lock_timeout', '2s', false);
  perform set_config('statement_timeout', '15min', false);
end $sw$;

create or replace function pg_temp.e299_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 30 then
        raise exception 'E299 step refused: % -- because: % (sqlstate %)', left(p, 160), sqlerrm, sqlstate using errcode = sqlstate;
      end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$;

do $pre$ declare t text; begin
  foreach t in array array['public.first_policy298', 'public.identity_bans', 'public.identity_signals', 'public.identity_account_state', 'public.identity_signup_appeals',
      'public.identity_vault_policy', 'public.account_integrity', 'public.account_integrity_log', 'public.device_ban_appeals', 'public.account_recovery',
      'public.org_system_ledger225', 'auth.users'] loop
    if to_regclass(t) is null then
      raise exception 'E299 comes after E298: % is not in this database; nothing was changed', t;
    end if;
  end loop;
end $pre$;

-- 1) TABLES -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.fair_policy299 (
  id int primary key check (id = 1),
  since timestamptz not null,
  keep_days int not null check (keep_days between 30 and 1095),       -- how long a block stands when nobody wrote evidence for more
  export_hours int not null check (export_hours between 72 and 720),  -- the new time to download after an appeal was refused
  warn_days int[] not null check (array_length(warn_days, 1) between 1 and 6)
);
alter table public.fair_policy299 enable row level security;
-- why a block has no end: written by a person, once, never changed
create table if not exists public.fair_evidence299 (
  id uuid primary key default gen_random_uuid(),
  account uuid not null,
  actor uuid not null,
  evidence text not null check (char_length(evidence) between 40 and 4000),
  e256 text not null check (e256 ~ '^[0-9a-f]{64}$'),
  e512 text not null check (e512 ~ '^[0-9a-f]{128}$'),
  at timestamptz not null,
  check (actor <> account)
);
create index if not exists fair_evidence299_account on public.fair_evidence299 (account, at);
alter table public.fair_evidence299 enable row level security;
-- mails that wait: to us about a hold nobody looked at, to the person when his hold ended without a look
create table if not exists public.fair_mails299 (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('hold_waits', 'hold_closed', 'review_yes', 'review_no')),
  account uuid not null,               -- for a review: the number of the review, because a blocked person may have no account
  step int not null check (step between 1 and 365),
  address text check (address is null or char_length(address) <= 254),
  state text not null default 'waiting' check (state in ('waiting', 'sent', 'failed')),
  tries int not null default 0 check (tries between 0 and 8),
  next_at timestamptz not null,
  at timestamptz not null,
  ended_at timestamptz,
  unique (kind, account, step),
  check ((state = 'waiting') = (ended_at is null)),
  check (state = 'waiting' or address is null)
);
create index if not exists fair_mails299_due on public.fair_mails299 (next_at) where state = 'waiting';
alter table public.fair_mails299 enable row level security;
-- what happened, in a chain of both hashes; never an address, a name or the words of an appeal
create table if not exists public.fair_events299 (
  seq bigint primary key check (seq > 0),
  kind text not null check (kind in ('block.limited', 'block.permanent', 'appeal.stops', 'appeal.won', 'appeal.refused', 'hold.review', 'hold.opened', 'mail.sent', 'mail.failed')),
  subject uuid,
  detail jsonb not null check (jsonb_typeof(detail) = 'object' and position('@' in detail::text) = 0 and octet_length(detail::text) <= 1000),
  at timestamptz not null,
  prev256 text not null,
  h256 text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512 text not null,
  h512 text not null check (h512 ~ '^[0-9a-f]{128}$')
);
alter table public.fair_events299 enable row level security;

create or replace function public.fair_tables299() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['fair_policy299', 'fair_evidence299', 'fair_mails299', 'fair_events299'] $$;
create or replace function public.fair_doors299() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['fair_permanent299', 'fair_mail_due299', 'fair_mail_mark299'] $$;
-- the walls this file puts on tables of older files
create or replace function public.fair_outer299() returns table (rel text, trg text) language sql immutable set search_path = pg_catalog as $$
  values ('identity_bans', 'aa_fair299'), ('device_ban_appeals', 'zz_fair299'), ('identity_signup_appeals', 'zz_fair299') $$;

-- 2) WALLS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.fair_once_wall299() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if tg_op = 'INSERT' and coalesce(current_setting('anexo.e299_door', true), '') = 'on' then
    return new;
  end if;
  raise exception 'E299: % is written once, through its own door, and never changed', tg_table_name using errcode = 'P0E99';
end $$;
create or replace function public.fair_door_wall299() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if coalesce(current_setting('anexo.e299_door', true), '') <> 'on' then
    raise exception 'E299: % changes only through its own door', tg_table_name using errcode = 'P0E99';
  end if;
  return case when tg_op = 'DELETE' then old else new end;
end $$;
create or replace function public.fair_empty_wall299() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin raise exception 'E299: % is never emptied', tg_table_name using errcode = 'P0E99'; end $$;

do $w$ declare t text; fn text; begin
  foreach t in array public.fair_tables299() loop
    perform pg_temp.e299_ddl(format('alter table public.%I force row level security', t));
    if not exists (select 1 from pg_policy where polrelid = to_regclass('public.' || t) and polname = 'deny299') then
      perform pg_temp.e299_ddl(format('create policy deny299 on public.%I as restrictive for all to public using (false) with check (false)', t));
      end if;
    fn := case when t in ('fair_events299', 'fair_evidence299') then 'fair_once_wall299' else 'fair_door_wall299' end;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'once299') then
      perform pg_temp.e299_ddl(format('create trigger once299 before insert or update or delete on public.%I for each row execute function public.%I()',
          t, fn));
      end if;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'empty299') then
      perform pg_temp.e299_ddl(format('create trigger empty299 before truncate on public.%I for each statement execute function public.fair_empty_wall299()',
          t));
      end if;
    if exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname in ('once299', 'empty299') and tgenabled <> 'A') then
      perform pg_temp.e299_ddl(format('alter table public.%I enable always trigger once299, enable always trigger empty299', t));
      end if;
  end loop;
end $w$;

-- 3) THE RECORD --------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.fair_no299(p text) returns jsonb language sql immutable
  set search_path = pg_catalog as $$ select jsonb_build_object('ok', false, 'error', p) $$;
create or replace function public.fair_line299(e public.fair_events299) returns text language sql immutable set search_path = pg_catalog as $$
  select concat_ws(E'\x1f', e.seq, e.kind, coalesce(e.subject::text, '-'), e.detail::text, to_char(e.at at time zone 'UTC',
      'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')) $$;
create or replace function public.fair_event299(p_kind text, p_subject uuid,
    p_detail jsonb default '{}') returns bigint language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare e public.fair_events299;
l public.fair_events299;
old text := coalesce(current_setting('anexo.e299_door', true), '');
begin
  perform pg_advisory_xact_lock(hashtextextended('fair_events299', 0));
  select * into l from public.fair_events299 order by seq desc limit 1;
  e.seq := coalesce(l.seq, 0) + 1;
  e.kind := p_kind;
  e.subject := p_subject;
  e.detail := coalesce(p_detail, '{}');
  e.at := clock_timestamp();
  e.prev256 := coalesce(l.h256, repeat('0', 64)); e.prev512 := coalesce(l.h512, repeat('0', 128));
  e.h256 := encode(sha256(convert_to(e.prev256 || E'\n' || public.fair_line299(e), 'UTF8')), 'hex');
  e.h512 := encode(sha512(convert_to(e.prev512 || E'\n' || public.fair_line299(e), 'UTF8')), 'hex');
  perform set_config('anexo.e299_door', 'on', true);
  insert into public.fair_events299 select e.*;
  perform set_config('anexo.e299_door', old, true);
  return e.seq;
end $$;
create or replace function public.fair_verify299() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', min(z.seq) filter (where z.bad) is null, 'lines', count(*), 'broken_at', min(z.seq) filter (where z.bad)) from
    (select c.seq, c.seq <> row_number() over w or c.prev256 <> coalesce(lag(c.h256) over w, repeat('0',
        64)) or c.prev512 <> coalesce(lag(c.h512) over w, repeat('0', 128))
        or c.h256 <> encode(sha256(convert_to(c.prev256 || E'\n' || public.fair_line299(c), 'UTF8')), 'hex')
        or c.h512 <> encode(sha512(convert_to(c.prev512 || E'\n' || public.fair_line299(c), 'UTF8')), 'hex') bad
            from public.fair_events299 c window w as (order by c.seq)) z $$;

-- 4) A BLOCK HAS AN END AND CAN BE APPEALED, whoever writes it ------------------------------------------------------------------------------------------------------------------------
-- a trigger of E68 swallows every error of the vault, so this wall never refuses: it corrects the row
-- evidence counts only for the block it was written for: a later block of the same person needs its own
create or replace function public.fair_proven299(p_account uuid, p_banned timestamptz) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$
  select exists (select 1 from public.fair_evidence299 e where e.account = p_account and e.at >= p_banned) $$;
create or replace function public.fair_block299() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare d int;
begin
  new.appealable := true;
  -- blocked once more while a block without an end stands: the old block goes on, its evidence with it
  if tg_op = 'UPDATE' and new.lifted_at is null and old.lifted_at is null and old.expires_at is null and public.fair_proven299(old.source_ref, old.banned_at) then
    new.expires_at := null; new.banned_at := old.banned_at;
  end if;
  if new.lifted_at is null and new.expires_at is null
    and not public.fair_proven299(new.source_ref, new.banned_at) then
    select keep_days into d from public.fair_policy299 where id = 1;
    new.expires_at := new.banned_at + make_interval(days => coalesce(d, 730));
    perform public.fair_event299('block.limited', new.source_ref, jsonb_build_object('sign', new.kind, 'reason', new.reason));
  end if;
  return new;
end $$;
-- the one way to a block without an end: a person who may decide, his written evidence, and a dry run first
create or replace function public.fair_permanent299(p_actor uuid, p_account uuid, p_evidence text, p_dry boolean default true)
  returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare t text := btrim(coalesce(p_evidence, '')); n int; old text := coalesce(current_setting('anexo.e299_door', true), '');
begin
  if p_actor is null or p_account is null or p_actor = p_account or not public.safety_can_review(p_actor) then
    return public.fair_no299('not_allowed');
  end if;
  if char_length(t) < 40 or char_length(t) > 4000 then return public.fair_no299('evidence_required'); end if;
  perform pg_advisory_xact_lock(hashtextextended('fair:' || p_account, 0));
    select count(*) into n from public.identity_bans where source_ref = p_account and lifted_at is null;
  if n = 0 then return public.fair_no299('not_blocked'); end if;
  if not exists (select 1 from public.identity_bans where source_ref = p_account and lifted_at is null and expires_at is not null) then
    return public.fair_no299('already_permanent');
  end if;
  if exists (select 1 from public.device_ban_appeals where user_id = p_account and state in ('new', 'reviewing'))
    or exists (select 1 from public.identity_signup_appeals where p_account = any (source_refs) and state = 'new') then
    return public.fair_no299('appeal_waits');
  end if;
  if p_dry is not false then return jsonb_build_object('ok', true, 'dry_run', true, 'signs', n); end if;
  perform set_config('anexo.e299_door', 'on', true);
  insert into public.fair_evidence299 (account, actor, evidence, e256, e512, at)
    values (p_account, p_actor, t, encode(sha256(convert_to(t, 'UTF8')), 'hex'), encode(sha512(convert_to(t, 'UTF8')), 'hex'), clock_timestamp());
  perform set_config('anexo.e299_door', old, true);
  update public.identity_bans set expires_at = null where source_ref = p_account and lifted_at is null;
  perform public.fair_event299('block.permanent', p_account, jsonb_build_object('signs', n, 'actor', p_actor, 'evidence256', encode(sha256(convert_to(t, 'UTF8')), 'hex')));
  return jsonb_build_object('ok', true, 'signs', n);
end $$;

-- 5) AN APPEAL STOPS THE DELETION --------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.fair_waits299(p_account uuid) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$
  select exists (select 1 from public.device_ban_appeals where user_id = p_account and state in ('new', 'reviewing'))
      or exists (select 1 from public.identity_signup_appeals where p_account = any (source_refs) and state = 'new') $$;
create or replace function public.fair_settle299(p_account uuid, p_won boolean, p_actor uuid) returns void language plpgsql security definer set search_path = pg_catalog, public as $$
declare r public.account_integrity; h int;
begin
  select * into r from public.account_integrity where user_id = p_account for update;
  if not found or r.state <> 'blocked' or r.purged_at is not null then return; end if;
  if p_won is null then
    if r.purge_after is null then return; end if;
    update public.account_integrity set purge_after = null, export_until = null, updated_at = now() where user_id = p_account;
    perform public.fair_event299('appeal.stops', p_account);
  elsif p_won then
    update public.account_integrity set state = 'released', reason = 'the appeal was accepted', released_at = now(), blocked_at = null, warned_at = null,
      purge_after = null, export_until = null, updated_at = now() where user_id = p_account;
    insert into public.account_integrity_log (user_id, event, actor, actor_user, reason) values (p_account, 'released', 'human', p_actor, 'the appeal was accepted');
    perform public.fair_event299('appeal.won', p_account);
  elsif not public.fair_waits299(p_account) then
    select export_hours into h from public.fair_policy299 where id = 1;
    update public.account_integrity set export_until = now() + make_interval(hours => h), purge_after = now() + make_interval(hours => h), updated_at = now()
      where user_id = p_account;
    -- he hears the new time by mail, through the mail of E68's block
    perform public._ai_notice_enqueue(p_account, 'blocked', 'Your appeal was read and not accepted.', now() + make_interval(hours => h));
    perform public.fair_event299('appeal.refused', p_account, jsonb_build_object('hours', h));
  end if;
end $$;
create or replace function public.fair_appeal299() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare a uuid; who uuid[]; won boolean;
begin
  if tg_op = 'UPDATE' and new.state is not distinct from old.state then return null; end if;
  won := case new.state when 'granted' then true when 'denied' then false end;
  who := case when tg_table_name = 'device_ban_appeals' then array[(to_jsonb(new) ->> 'user_id')::uuid]
              else array(select jsonb_array_elements_text(to_jsonb(new) -> 'source_refs')::uuid) end;
  foreach a in array coalesce(who, '{}') loop perform public.fair_settle299(a, won, new.decided_by); end loop;
  return null;
end $$;

-- 6) A PERSON ON HOLD CAN ASK FOR A REVIEW (the two doors of E68 and E72, same names, same answers, one more case) --------------------------------------------------------------------------------
create or replace function public.identity_signup_appeal_open(p_contact text, p_statement text, p_email text, p_recovery text, p_device_key text,
    p_shape text, p_network text, p_key text) returns jsonb language plpgsql set search_path = pg_catalog, public set statement_timeout = '10s' as $$
declare s jsonb := public.identity_signals_raw(p_email, p_recovery, p_device_key, p_shape, p_network, p_key); refs uuid[]; held uuid[]; hit boolean; id uuid;
begin
  if char_length(btrim(coalesce(p_statement, ''))) < 20 then return jsonb_build_object('ok', false, 'error', 'statement_required'); end if;
  if public.identity_canon_email(p_contact) is null then return jsonb_build_object('ok', false, 'error', 'contact_required'); end if;
  if jsonb_array_length(s) = 0 then return jsonb_build_object('ok', false, 'error', 'nothing_to_appeal'); end if;
  select array_agg(distinct b.source_ref) filter (where b.source_ref is not null), count(*) > 0 into refs, hit
    from public.identity_parse_signals(s) x
    join public.identity_bans b on b.kind = x.kind and b.hmac = x.hmac and b.lifted_at is null and (b.expires_at is null or b.expires_at > now())
    where public.identity_kind_strong(x.kind);
  -- an account on hold, or closed after one: its address AND its recovery address together, so a stranger can neither learn of a hold nor stand in the way of a review
  select array_agg(distinct g.account_id) into held
    from public.identity_signals g
    join public.identity_signals v on v.account_id = g.account_id and v.kind = 'recovery'
      and v.hmac = decode(public.identity_hmac_hex('recovery', public.identity_canon_email(p_contact), p_key), 'hex')
    join public.identity_account_state h on h.account_id = g.account_id and h.state in ('pending', 'rejected')
    where g.kind = 'email' and g.hmac = decode(public.identity_hmac_hex('email', public.identity_canon_email(p_email), p_key), 'hex');
  if not hit and held is null then return jsonb_build_object('ok', false, 'error', 'nothing_to_appeal'); end if;
  perform pg_advisory_xact_lock(hashtextextended('fair:contact:' || lower(btrim(p_contact)), 0));
  if exists (select 1 from public.identity_signup_appeals a where a.state = 'new'
      and (a.contact = lower(btrim(p_contact)) or (held is not null and a.source_refs && held))) then
    return jsonb_build_object('ok', false, 'error', 'appeal_already_open');
  end if;
  insert into public.identity_signup_appeals (contact, statement, source_refs)
    values (lower(btrim(p_contact)), btrim(p_statement), array(select distinct z from unnest(coalesce(refs, '{}') || coalesce(held, '{}')) z))
    returning identity_signup_appeals.id into id;
  return jsonb_build_object('ok', true, 'appeal_id', id);
end $$;
create or replace function public.identity_signup_appeal_decide(p_actor uuid, p_appeal uuid, p_decision text, p_reason text)
  returns jsonb language plpgsql security definer set search_path = pg_catalog, public set statement_timeout = '10s' as $$
declare a public.identity_signup_appeals; n int := 0; m int := 0; rsn text := btrim(coalesce(p_reason, '')); d int; old text := coalesce(current_setting('anexo.e299_door', true), '');
begin
  if not public.safety_can_review(p_actor) then return jsonb_build_object('ok', false, 'error', 'not_allowed'); end if;
  if p_decision is null or p_decision not in ('granted', 'denied') then return jsonb_build_object('ok', false, 'error', 'bad_decision'); end if;
  if char_length(rsn) < 12 then return jsonb_build_object('ok', false, 'error', 'reason_required'); end if;
  select * into a from public.identity_signup_appeals where id = p_appeal for update;
  if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if a.state <> 'new' then return jsonb_build_object('ok', false, 'error', 'already_decided', 'state', a.state); end if;
  if p_actor = any (a.source_refs) then return jsonb_build_object('ok', false, 'error', 'not_allowed'); end if;
  update public.identity_signup_appeals set state = p_decision, decided_by = p_actor, decided_at = now(), decision_reason = left(rsn, 1000) where id = p_appeal;
  if p_decision = 'granted' then
    update public.identity_bans set lifted_at = now(), lifted_by = p_actor where source_ref = any (a.source_refs) and lifted_at is null;
    get diagnostics n = row_count;
    select probation_days into d from public.identity_vault_policy where id = 1;
    -- the hold ends as if a person had said yes in E70; E71 writes the good word to him
    with o as (update public.identity_account_state set state = 'approved', decided_at = now(), decided_by = p_actor, note = 'the review was accepted',
        notify_state = null, notified_at = null, notify_attempts = 0, notify_last_at = null,
        probation_until = case when d > 0 then now() + make_interval(days => d) end
        where account_id = any (a.source_refs) and state in ('pending', 'rejected') returning account_id),
      u as (update auth.users set banned_until = null where id in (select account_id from o) returning id)
    select count(*) into m from u;
    insert into public.identity_vault_audit (event, detail) values ('lift', jsonb_build_object('lifted', n, 'holds', m, 'via', 'signup_appeal'));
    if m > 0 then perform public.fair_event299('hold.opened', null, jsonb_build_object('holds', m)); end if;
  end if;
  if m = 0 then -- he hears the decision with its reason; an account that was opened gets the word of E71
    perform set_config('anexo.e299_door', 'on', true);
    insert into public.fair_mails299 (kind, account, step, address, next_at, at)
      values (case when p_decision = 'granted' then 'review_yes' else 'review_no' end, a.id, 1, a.contact, now(), now()) on conflict do nothing;
    perform set_config('anexo.e299_door', old, true);
  end if;
  return jsonb_build_object('ok', true, 'state', p_decision, 'lifted', n, 'holds', m);
end $$;

-- 7) NOBODY IS FORGOTTEN IN A HOLD -----------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.fair_mail_due299(p_limit int default 10) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare p public.fair_policy299; old text := coalesce(current_setting('anexo.e299_door', true), ''); out jsonb;
begin
  select * into p from public.fair_policy299 where id = 1;
  if not pg_try_advisory_xact_lock(hashtextextended('fair_mails299', 0)) then return jsonb_build_object('ok', true, 'due', '[]'::jsonb); end if;
  perform set_config('anexo.e299_door', 'on', true);
  -- to us: the newest step a waiting hold has reached, one mail for each step
  insert into public.fair_mails299 (kind, account, step, address, next_at, at)
    select 'hold_waits', s.account_id, z.d, 'security@anexomail.com', now(), now()
      from public.identity_account_state s
      cross join lateral (select max(d) d from unnest(p.warn_days) d where s.held_at <= now() - make_interval(days => d)) z
      where s.state = 'pending' and z.d is not null
    on conflict do nothing;
  -- to the person: his hold ended and nobody had looked; how he asks again
  insert into public.fair_mails299 (kind, account, step, address, next_at, at)
    select 'hold_closed', s.account_id, 1, lower(r.email), now(), now()
      from public.identity_account_state s
      join public.account_recovery r on r.user_id = s.account_id
      where s.state = 'rejected' and s.decided_by is null and s.decided_at >= p.since
    on conflict do nothing;
  update public.fair_mails299 set state = 'failed', address = null, ended_at = now() where state = 'waiting' and tries >= 8 and next_at <= now();
  with d as (select m.id from public.fair_mails299 m where m.state = 'waiting' and m.next_at <= now()
      order by m.at limit least(greatest(coalesce(p_limit, 10), 1), 50) for update skip locked),
    u as (update public.fair_mails299 m set tries = m.tries + 1, next_at = now() + make_interval(mins => 5 * (1 << least(m.tries, 7)))
      from d where m.id = d.id returning m.*)
  select coalesce(jsonb_agg(jsonb_build_object('id', u.id, 'kind', u.kind, 'to', u.address, 'step', u.step,
      'left', greatest(0, (select hold_expire_days from public.identity_vault_policy where id = 1) - u.step),
      'reason', case when u.kind = 'review_no' then (select left(a.decision_reason, 1000) from public.identity_signup_appeals a where a.id = u.account) end,
      'waiting', (select count(*) from public.identity_account_state where state = 'pending'))), '[]'::jsonb) into out from u;
  perform set_config('anexo.e299_door', old, true);
  return jsonb_build_object('ok', true, 'due', out);
end $$;
create or replace function public.fair_mail_mark299(p_id uuid, p_ok boolean) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare m public.fair_mails299; old text := coalesce(current_setting('anexo.e299_door', true), ''); fin boolean;
begin
  select * into m from public.fair_mails299 where id = p_id for update;
  if not found or m.state <> 'waiting' then return public.fair_no299('not_waiting'); end if;
  fin := p_ok is true or m.tries >= 8;
  if not fin then return jsonb_build_object('ok', true, 'state', 'waiting'); end if;
  perform set_config('anexo.e299_door', 'on', true);
  update public.fair_mails299 set state = case when p_ok is true then 'sent' else 'failed' end, address = null, ended_at = now() where id = p_id;
  perform set_config('anexo.e299_door', old, true);
  perform public.fair_event299(case when p_ok is true then 'mail.sent' else 'mail.failed' end, m.account, jsonb_build_object('kind', m.kind, 'step', m.step));
  return jsonb_build_object('ok', true, 'state', case when p_ok is true then 'sent' else 'failed' end);
end $$;

-- the mail "24 hours are left" of E46 comes once for each time to download, so it comes again after an appeal was refused
do $c$ declare f text := replace(pg_get_functiondef('public.account_integrity_notice_claim(integer)'::regprocedure), E'\r', ''); a text := 'n.kind = ''reminder_24h'')'; begin
  if position('fair299' in f) = 0 then
    if (length(f) - length(replace(f, a, ''))) / length(a) <> 1 then
      raise exception 'E299: the reminder of E46 has another shape than the one that was read; nothing was guessed';
    end if;
    execute replace(f, a, 'n.kind = ''reminder_24h'' and n.created_at > i.export_until - interval ''25 hours'') -- fair299');
  end if;
end $c$;

-- 8) DRIFT, NUMBERS, GUARD -----------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.fair_drift299() returns table (what text) language sql stable security definer
  set search_path = pg_catalog, public as $$
  select t || ': the table is missing' from unnest(public.fair_tables299()) t where to_regclass('public.' || t) is null
  union all select t || ': the row wall is not forced'
    from unnest(public.fair_tables299()) t
    join pg_class c on c.oid = to_regclass('public.' || t)
    where not (c.relrowsecurity and c.relforcerowsecurity)
  union all select t || ': the deny rule is missing'
    from unnest(public.fair_tables299()) t
    where not exists (select 1 from pg_policy p where p.polrelid = to_regclass('public.' || t) and p.polname = 'deny299' and not p.polpermissive)
  union all select t || ': the wall ' || w || ' is off'
    from unnest(public.fair_tables299()) t
      cross join unnest(array['empty299', 'once299']) w
    where not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = w and g.tgenabled = 'A')
  union all select 'fair_policy299: the rule has no line' where not exists (select 1 from public.fair_policy299 where id = 1)
  union all select g.table_name || ': ' || g.grantee || ' has ' || g.privilege_type
    from information_schema.role_table_grants g
    where g.table_schema = 'public'
    and g.table_name = any (public.fair_tables299())
    and g.grantee in ('PUBLIC', 'anon', 'authenticated', 'service_role')
  union all select p.proname || ': ' || r.rolname || ' may run it'
    from pg_proc p
      cross join pg_roles r
    where p.pronamespace = 'public'::regnamespace
    and p.proname ~ '^fair_[a-z_]*299$'
    and r.rolname in ('anon', 'authenticated')
    and has_function_privilege(r.oid, p.oid, 'EXECUTE')
  union all select p.proname || ': service_role may run it'
    from pg_proc p
    where p.pronamespace = 'public'::regnamespace
    and p.proname ~ '^fair_[a-z_]*299$'
    and not (p.proname = any (public.fair_doors299()))
    and exists (select 1 from pg_roles where rolname = 'service_role')
    and has_function_privilege('service_role', p.oid, 'EXECUTE')
  union all select p.proname || ': the search path is open'
    from pg_proc p
    where p.pronamespace = 'public'::regnamespace
    and p.proname ~ '^fair_[a-z_]*299$'
    and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) x where x like 'search_path=%')
  union all select o.rel || ': the wall ' || o.trg || ' is off'
    from public.fair_outer299() o
    where not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || o.rel) and g.tgname = o.trg and g.tgenabled = 'A')
  union all select 'identity_bans: a block can not be appealed' where exists (select 1 from public.identity_bans where not appealable and lifted_at is null)
  union all select 'identity_bans: a block has no end and no evidence'
    where exists (select 1 from public.identity_bans b where b.lifted_at is null and b.expires_at is null
      and not public.fair_proven299(b.source_ref, b.banned_at))
  union all select 'account_integrity: an account waits for its deletion while its appeal waits for a person'
    where exists (select 1 from public.account_integrity i where i.state = 'blocked' and i.purge_after is not null and i.purged_at is null and public.fair_waits299(i.user_id))
  union all select 'identity_signup_appeal_open: the door no longer knows a person on hold'
    where not exists (select 1 from pg_proc where oid = to_regprocedure('public.identity_signup_appeal_open(text,text,text,text,text,text,text,text)') and prosrc like '%h.state in (''pending'', ''rejected'')%')
  union all select d || ': the door is missing'
    from unnest(public.fair_doors299()) d
    where not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = d) $$;
create or replace function public.fair_census299() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('keep_days', p.keep_days, 'export_hours', p.export_hours, 'warn_days', p.warn_days,
      'blocks', (select count(*) from public.identity_bans where lifted_at is null), 'permanent', (select count(*) from public.fair_evidence299),
      'holds_waiting', (select count(*) from public.identity_account_state where state = 'pending'),
      'appeals_waiting', (select count(*) from public.device_ban_appeals where state in ('new', 'reviewing')) + (select count(*) from public.identity_signup_appeals where state = 'new'),
      'mails', (select coalesce(jsonb_object_agg(state, n), '{}') from (select state, count(*) n from public.fair_mails299 group by state) z),
      'chain', public.fair_verify299() -> 'ok', 'drift', (select count(*) from public.fair_drift299())) from public.fair_policy299 p where p.id = 1 $$;
create or replace function public.fair_ddl_guard299() returns event_trigger language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare r record; v text; pt text := '(fair_[a-z_]*299|(deny|empty|once|aa_fair|zz_fair)299)';
begin
  if coalesce(current_setting('anexo.e299_install', true), '') = 'on'
    and pg_has_role(session_user, (select c.relowner from pg_class c where c.oid = 'public.fair_policy299'::regclass), 'MEMBER') then
    return;
  end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ pt then
        raise exception 'E299 guard: % may not be dropped outside the E299 install', r.object_identity using errcode = 'P0E99';
      end if;
    end loop;
    return;
  end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.object_identity ~ pt then
      raise exception 'E299 guard: % on % is allowed only during the E299 install', r.command_tag, r.object_identity using errcode = 'P0E99';
    end if;
  end loop;
  if exists (select 1 from pg_event_trigger_ddl_commands() where command_tag in ('GRANT', 'ALTER TABLE', 'ALTER DEFAULT PRIVILEGES')) then
    select string_agg(d.what, '; ') into v from public.fair_drift299() d where d.what ~ '(has |may run it|wall|deny rule|not forced)';
    if v is not null then
      raise exception 'E299 guard: this statement would open a right or a wall (%); it is refused', left(v, 300) using errcode = 'P0E99';
    end if;
  end if;
end $$;

-- 9) THE RULE GETS ITS LINE, RIGHTS, OUTER WALLS, GUARD ---------------------------------------------------------------------------------------------------------------------------------
do $r$ declare t text; p record; ro text; begin
  perform set_config('anexo.e299_door', 'on', true);
  insert into public.fair_policy299 (id, since, keep_days, export_hours, warn_days) values (1, now(), 730, 72, '{7,14,25}') on conflict (id) do nothing;
  perform set_config('anexo.e299_door', '', true);
  select string_agg('public.' || quote_ident(x), ', ') into t from unnest(public.fair_tables299()) x;
  select 'public' || coalesce(', ' || string_agg(quote_ident(rolname), ', '), '') into ro
    from pg_roles
    where rolname in ('anon', 'authenticated', 'service_role');
  perform pg_temp.e299_ddl('revoke all on table ' || t || ' from ' || ro);
  select string_agg(x.oid::regprocedure::text, ', ') f, string_agg(x.oid::regprocedure::text,
      ', ') filter (where x.proname = any (public.fair_doors299())) d into p
    from pg_proc x
    where x.pronamespace = 'public'::regnamespace
    and x.proname ~ '^fair_[a-z_]*299$';
  perform pg_temp.e299_ddl('revoke all on function ' || p.f || ' from ' || ro);
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    perform pg_temp.e299_ddl('grant execute on function ' || p.d || ' to service_role');
  end if;
end $r$;
do $o$ declare o record; begin
  for o in select * from public.fair_outer299() loop
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || o.rel) and tgname = o.trg) then
      perform pg_temp.e299_ddl(format(case when o.trg = 'aa_fair299' then 'create trigger %I before insert or update on public.%I for each row execute function public.fair_block299()'
        else 'create trigger %I after insert or update of state on public.%I for each row execute function public.fair_appeal299()' end, o.trg, o.rel));
    end if;
    if exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || o.rel) and tgname = o.trg and tgenabled <> 'A') then
      perform pg_temp.e299_ddl(format('alter table public.%I enable always trigger %I', o.rel, o.trg));
    end if;
  end loop;
end $o$;
-- what stands already: every block gets its appeal and its end; an appeal that waits stops its deletion
update public.identity_bans set appealable = true where lifted_at is null and (not appealable or (expires_at is null
  and not public.fair_proven299(source_ref, banned_at)));
do $f$ declare u uuid; begin
  for u in select user_id from public.account_integrity where state = 'blocked' and purge_after is not null and purged_at is null and public.fair_waits299(user_id) loop
    perform public.fair_settle299(u, null, null);
  end loop;
end $f$;
revoke all on function public.fair_permanent299(uuid, uuid, text, boolean), public.fair_event299(text, uuid, jsonb),
    public.fair_settle299(uuid, boolean, uuid), public.fair_census299()
  from public;
do $g$ begin
  if not exists (select 1 from pg_event_trigger where evtname = 'fair_ddl299') then
    create event trigger fair_ddl299 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY',
        'ALTER POLICY', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION',
        'ALTER DEFAULT PRIVILEGES') execute function public.fair_ddl_guard299();
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'fair_drop299') then
    create event trigger fair_drop299 on sql_drop execute function public.fair_ddl_guard299();
  end if;
  alter event trigger fair_ddl299 enable always; alter event trigger fair_drop299 enable always;
exception when insufficient_privilege then raise warning 'E299: this role may not make the guard; every other wall stands';
end $g$;

-- 10) SELFTEST: made-up people, everything is rolled back --------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e299_ok(b boolean, what text) returns void language plpgsql as $t$ begin if b is not true
    then raise exception 'E299 selftest failed: %', what; end if; end $t$;
create or replace function pg_temp.e299_no(stmt text, what text) returns void language plpgsql as $t$ begin begin execute stmt; exception when others
    then return; end; raise exception 'E299 selftest failed: % was not refused', what; end $t$;
do $s$
declare a uuid := gen_random_uuid(); b uuid := gen_random_uuid(); c uuid := gen_random_uuid(); rev uuid; j jsonb; id uuid; i int; x timestamptz;
  ev text := 'Three chargebacks with a stolen card, case file 2027-001, looked at by a person.';
  key text := 'selftest-key'; r record; old_install text := coalesce(current_setting('anexo.e299_install', true), '');
begin
  begin
    perform set_config('anexo.e299_install', '', true);
    insert into auth.users (id, email, created_at) values (a, 'e299a@selftest.example', now() - interval '60 days'), (b, 'e299b@selftest.example', now() - interval '60 days'),
      (c, 'e299c@selftest.example', now() - interval '60 days');
    -- a person who may decide: the founder's own table, a made-up row, rolled back with the rest
    rev := c;
    insert into public.founder_accounts (user_id, email) values (rev, 'e299c@selftest.example');
    perform pg_temp.e299_ok(public.safety_can_review(rev) and not public.safety_can_review(a), 'who may decide and who may not');

    -- a block by the older door, severe: it has an end and can be appealed
    perform public.identity_register_raw(a, 'e299a@selftest.example', 'e299a@home.example', repeat('ab', 32), null, null, key);
    for r in select unnest(array['severe_pattern', 'fraud', 'abuse']) why loop
      perform public.identity_ban_account(a, r.why, r.why = 'severe_pattern', null);
      perform pg_temp.e299_ok((select count(*) > 0 and bool_and(appealable and expires_at is not null and expires_at <= banned_at + interval '731 days')
        from public.identity_bans where source_ref = a and lifted_at is null), 'PROPERTY: a block for ' || r.why || ' has an end and an appeal');
    end loop;
    perform pg_temp.e299_ok(public.identity_signup_decide(public.identity_signals_raw('e299a@selftest.example', null, null, null, null, key), 'selftest.example') ->> 'decision' = 'deny',
      'the block still blocks');

    -- permanent: who may, what evidence, dry run first
    perform pg_temp.e299_ok(public.fair_permanent299(b, a, ev, false) ->> 'error' = 'not_allowed', 'REFUSED: a stranger makes a block permanent');
    perform pg_temp.e299_ok(public.fair_permanent299(null, a, ev, false) ->> 'error' = 'not_allowed', 'REFUSED: nobody makes a block permanent');
    perform pg_temp.e299_ok(public.fair_permanent299(rev, a, 'because', false) ->> 'error' = 'evidence_required', 'REFUSED: permanent without evidence');
    perform pg_temp.e299_ok(public.fair_permanent299(rev, b, ev, false) ->> 'error' = 'not_blocked', 'REFUSED: permanent for a person who is not blocked');
    insert into public.device_ban_appeals (device_hash, user_id, statement) values (repeat('ef', 32), a, 'Please look at my case first.') returning device_ban_appeals.id into id;
    perform pg_temp.e299_ok(public.fair_permanent299(rev, a, ev, false) ->> 'error' = 'appeal_waits', 'REFUSED: permanent while an appeal waits');
    delete from public.device_ban_appeals d where d.user_id = a;
    perform pg_temp.e299_ok((public.fair_permanent299(rev, a, ev) ->> 'dry_run')::boolean and not exists (select 1 from public.fair_evidence299 where account = a), 'a dry run writes nothing');
    j := public.fair_permanent299(rev, a, ev, false);
    perform pg_temp.e299_ok((j ->> 'ok')::boolean and (select bool_and(expires_at is null and appealable) from public.identity_bans
      where source_ref = a and lifted_at is null), 'with a person and evidence a block has no end, and still its appeal');
    perform pg_temp.e299_ok(public.fair_permanent299(rev, a, ev, false) ->> 'error' = 'already_permanent', 'the evidence is written once');
    perform pg_temp.e299_ok((select e256 = encode(sha256(convert_to(evidence, 'UTF8')), 'hex') and e512 = encode(sha512(convert_to(evidence, 'UTF8')), 'hex')
      from public.fair_evidence299 where account = a), 'the evidence carries both hashes');

    perform public.identity_ban_account(a, 'spam', false, rev);
    perform pg_temp.e299_ok((select bool_and(expires_at is null) from public.identity_bans where source_ref = a and lifted_at is null), 'a smaller block later does not shorten a proven one');

    -- the deletion waits for the appeal
    insert into public.account_integrity (user_id, state, reason) values (a, 'warned', 'selftest warning')
      on conflict (user_id) do update set state = 'warned', reason = excluded.reason;
    update public.account_integrity set state = 'blocked', blocked_at = now(), blocked_by = rev, export_until = now() + interval '72 hours', purge_after = now() + interval '72 hours' where user_id = a;
    insert into public.device_ban_appeals (device_hash, user_id, statement) values (repeat('cd', 32), a, 'This was not me, please look again at the case.') returning device_ban_appeals.id into id;
    perform pg_temp.e299_ok((select purge_after is null and export_until is null and state = 'blocked' from public.account_integrity where user_id = a), 'an appeal stops the deletion and leaves the download open');
    perform public.device_appeal_decide(rev, id, 'denied', 'The card company confirmed the case.');
    select purge_after into x from public.account_integrity where user_id = a;
    perform pg_temp.e299_ok(x between now() + interval '71 hours' and now() + interval '73 hours', 'a refusal starts 72 new hours');
    insert into public.account_integrity_notices (subject_user, kind, subject, body, created_at) values (a, 'reminder_24h', 's', 'b', now() - interval '3 days');
    update public.account_integrity set export_until = now() + interval '23 hours' where user_id = a;
    perform public.account_integrity_notice_claim(1);
    perform public.account_integrity_notice_claim(1);
    perform pg_temp.e299_ok((select count(*) = 2 from public.account_integrity_notices where subject_user = a and kind = 'reminder_24h') or cardinality(public._ai_notice_addrs(a)) = 0,
      'the reminder of the last day comes again for the new time, once');
    insert into public.device_ban_appeals (device_hash, user_id, statement) values (repeat('cd', 32), a, 'Here is the letter of my bank, please look.') returning device_ban_appeals.id into id;
    perform public.device_appeal_decide(rev, id, 'granted', 'The bank letter shows a mistake.');
    perform pg_temp.e299_ok((select state = 'released' and purge_after is null from public.account_integrity where user_id = a), 'an appeal that is won brings the account back');
    perform pg_temp.e299_ok(not exists (select 1 from public.identity_bans where source_ref = a and lifted_at is null), 'an appeal that is won lifts a permanent block too');

    insert into public.identity_bans (kind, hmac, reason, source_ref, banned_at) values ('email', decode(repeat('77', 32), 'hex'), 'fraud', a, clock_timestamp());
    perform pg_temp.e299_ok((select expires_at is not null from public.identity_bans where source_ref = a and lifted_at is null), 'an old evidence makes no new block permanent');

    -- a person who takes back his own device is never blocked for it
    insert into public.device_vault (user_id, device_hash, state) values (b, repeat('bd', 32), 'trusted');
    update public.device_vault set state = 'revoked' where user_id = b;
    perform pg_temp.e299_ok(not exists (select 1 from public.identity_bans where source_ref = b) and not exists (select 1 from public.device_bans where device_hash = repeat('bd', 32))
      and not exists (select 1 from public.account_integrity where user_id = b and state in ('warned', 'blocked')), 'taking back an own device blocks nobody');

    -- the hold: found, warned, asked, opened
    perform public.identity_register_raw(b, 'e299b@selftest.example', 'e299b@home.example', null, null, null, key);
    insert into public.account_recovery (user_id, kind, email, hint) values (b, 'other_email', 'e299b@home.example', 'e2***@home.example');
    perform public.identity_hold_apply(b, 'match', 'selftest');
    j := public.fair_mail_due299(50);
    perform pg_temp.e299_ok(not exists (select 1 from public.fair_mails299 where account = b), 'a hold of today warns nobody');
    for i in select unnest(array[7, 14, 25]) loop
      update public.identity_account_state set held_at = now() - make_interval(days => i, mins => 1) where account_id = b;
      perform public.fair_mail_due299(50); perform public.fair_mail_due299(50);
      perform pg_temp.e299_ok((select count(*) = 1 from public.fair_mails299 where account = b and step = i and address = 'security@anexomail.com'), 'one warning to us on day ' || i);
    end loop;
    perform pg_temp.e299_ok(public.identity_signup_appeal_open('x@y.example', 'I never used this service before.', 'nobody@selftest.example', null, null, null, null, key) ->> 'error' = 'nothing_to_appeal',
      'REFUSED: a review for an address nobody holds');
    j := public.identity_signup_appeal_open('e299b@home.example', 'I am a new customer, please look at my account.', 'e299b@selftest.example', null, null, null, null, key);
    perform pg_temp.e299_ok((j ->> 'ok')::boolean, 'a person on hold can ask for a review');
    perform pg_temp.e299_ok(public.identity_signup_appeal_open('other@home.example', 'I am a new customer, please look at my account.', 'e299b@selftest.example', null, null, null, null, key) ->> 'error' = 'nothing_to_appeal',
      'REFUSED: a stranger learns of a hold');
    perform pg_temp.e299_ok(public.identity_signup_appeal_open('e299b@home.example', 'I am a new customer, please look at my account.', 'e299b@selftest.example', null, null, null, null, key) ->> 'error' = 'appeal_already_open',
      'REFUSED: a second review for the same account');
    update public.identity_account_state set held_at = now() - interval '31 days' where account_id = b;
    perform public.identity_hold_sweep();
    perform public.fair_mail_due299(50);
    perform pg_temp.e299_ok((select count(*) = 1 from public.fair_mails299 where account = b and kind = 'hold_closed' and address = 'e299b@home.example'), 'a hold that ended by itself writes to the person');
    perform pg_temp.e299_ok(public.identity_signup_appeal_decide(b, (j ->> 'appeal_id')::uuid, 'granted', 'I say so myself, of course.') ->> 'error' = 'not_allowed', 'REFUSED: he decides his own review');
    j := public.identity_signup_appeal_decide(rev, (j ->> 'appeal_id')::uuid, 'granted', 'Looked at, a new customer indeed.');
    perform pg_temp.e299_ok((j ->> 'holds')::int = 1 and (select state = 'approved' and probation_until > now() from public.identity_account_state where account_id = b)
      and (select banned_until is null from auth.users where auth.users.id = b), 'a review that is won opens the account');
    j := public.identity_signup_appeal_open('e299c@home.example', 'This was my brother and not me, please look.', 'e299a@selftest.example', null, null, null, null, key);
    perform pg_temp.e299_ok(j ->> 'error' = 'nothing_to_appeal' or (j ->> 'ok')::boolean, 'a review of a block');
    insert into public.identity_signup_appeals (contact, statement) values ('e299d@home.example', 'This was my brother and not me, please look.') returning identity_signup_appeals.id into id;
    perform public.identity_signup_appeal_decide(rev, id, 'denied', 'The same card was used twice.');
    j := public.fair_mail_due299(50);
    perform pg_temp.e299_ok(exists (select 1 from jsonb_array_elements(j -> 'due') z where z ->> 'kind' = 'review_no' and z ->> 'to' = 'e299d@home.example' and z ->> 'reason' = 'The same card was used twice.'),
      'a person hears a no, with its reason');
    select m.id into id from public.fair_mails299 m where m.account = b and m.kind = 'hold_closed';
    j := public.fair_mail_mark299(id, true);
    perform pg_temp.e299_ok(j ->> 'state' = 'sent' and (select address is null from public.fair_mails299 m where m.account = b and m.kind = 'hold_closed'), 'a sent mail forgets the address');
    perform pg_temp.e299_ok(public.fair_mail_mark299(id, true) ->> 'error' = 'not_waiting', 'a mail is marked once');

    perform pg_temp.e299_ok((public.fair_verify299() ->> 'ok')::boolean and (public.fair_verify299() ->> 'lines')::int >= 9, 'the record verifies in both hashes');
    perform pg_temp.e299_no('update public.fair_evidence299 set evidence = evidence || ''x''', 'refused: evidence is changed');
    perform pg_temp.e299_no('delete from public.fair_events299', 'refused: the record is shortened');
    perform pg_temp.e299_no('truncate public.fair_mails299', 'refused: the mails are emptied');
    perform pg_temp.e299_no('update public.fair_policy299 set keep_days = 90', 'refused: the rule is changed past the install');
    perform pg_temp.e299_ok((select count(*) from public.fair_drift299()) = 0, 'DRIFT: nothing is open in the middle of the story');
    raise exception 'E299_ROLLBACK';
  exception when others then
    if sqlerrm <> 'E299_ROLLBACK' then raise; end if;
  end;
  perform set_config('anexo.e299_install', old_install, true);
  perform pg_temp.e299_ok(not exists (select 1 from auth.users where email like 'e299_@selftest.example'), 'nothing of the selftest stays');
end $s$;

-- 11) THE INSTALL LINE, AND THE GUARD TRIED ---------------------------------------------------------------------------------------------------------------------------------------------------
do $l$ begin
  if not exists (select 1 from public.org_system_ledger225 where kind = 'fairblocks.install') then
    perform public.org_ledger_append225('fairblocks.install', 'E299', jsonb_build_object('since', (select since
        from public.fair_policy299 where id = 1), 'tables', to_jsonb(public.fair_tables299())));
  end if;
end $l$;
do $sw$ begin perform set_config('anexo.e299_install', '', false); perform set_config('anexo.e299_door', '', false); end $sw$;
do $a$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'fair_ddl299' and evtenabled = 'A') then
    perform pg_temp.e299_no('alter table public.identity_bans disable trigger aa_fair299', 'refused: the wall of the blocks is switched off');
    perform pg_temp.e299_no('alter table public.device_ban_appeals disable trigger zz_fair299', 'refused: an appeal no longer stops the deletion');
    perform pg_temp.e299_no('grant select on public.fair_evidence299 to authenticated', 'refused: a browser right on the evidence');
    perform pg_temp.e299_no('alter function public.fair_block299() set search_path = public', 'refused: the rule is changed past the install');
    perform pg_temp.e299_no('drop table public.fair_events299', 'refused: the record is dropped');
  end if;
  perform pg_temp.e299_ok((select count(*) from public.fair_drift299()) = 0 and (select count(*) from public.first_drift298()) = 0 and (select count(*) from public.one_drift297()) = 0,
    'nothing is open at the end');
end $a$;

-- 12) THE PRIVACY PAGE OF THIS DAY: now every sentence of it stands in the database. The same letters as the page; E297 keeps both hashes and refuses other words under the same version.
select public.agree_publish297('privacy', '2027-01-01.3', $privacy$# Privacy & account integrity
version 2027-01-01.3

One person, one account. ANEXOMAIL is a business mail and calendar service, and it only works if a person who has been removed for abuse cannot simply return under a new name.

## What we check
We compare each new sign-up with the accounts that already exist and with the records of people who have been blocked.
- Never your mail: none of these checks reads the content of your mail, your files or your calendar.
- Account details: your sign-in address, your recovery address and, if you subscribe, your payment method reference.
- Your recovery address is really yours: we send it a code, and the account opens only with that code.
- Your passkey: you can make it before you pay. Your fingerprint, your face and your PIN stay on your device and never reach us. We keep the public half of the key, which can only check a sign-in and can open nothing.
- A device key: a cryptographic key your browser creates for itself. Its private half never leaves your browser.
- Technical characteristics of your browser and computer: for example platform, screen size, the capability limits of the graphics hardware, which system fonts are installed, how the browser renders text and audio, time zone and language. These are technical settings, not biometric data. Together they can recognise a browser that comes back, so we treat them as personal data and protect them. Nothing is read from your body, camera, microphone or contacts.
- Your country: the country you choose, the clock of your device and the ending of your address, because ANEXOMAIL is not offered in every country. The clock and the address ending only support what you chose; neither of them proves where you are.
- The network a sign-up comes from: to notice many accounts being created in a short time.
- Temporary email addresses: they are not accepted as a recovery address.

## How it is protected
- Reduced on your device: your browser turns the graphics, font, sound and hardware characteristics into one-way digests, and their raw values never leave your device. Only a rough outline is sent as it is: the name of the browser, the size of the screen, the clock and the language.
- Locked on our servers: every value is then protected with a secret key that exists only on our servers, so what we store cannot be turned back into the original information and cannot be matched by anyone without that key. What remains is a pseudonymised security identifier, not your data in readable form.
- One purpose only: to stop abuse, spam and fraud at sign-up. It is not used for advertising, profiling or tracking you across other sites.
- In your hands: you can see and revoke your own devices at any time, and revoking one ends its live sessions immediately. Taking back your own device never blocks you.
- Recovery needs two things: your password and a link that we send to your recovery address. The password alone opens nothing once you have a passkey, and we write to you after every recovery.

## How long we keep it
| What | How long |
| Device and browser records | 180 days |
| Network records | 30 days |
| Records tied to an address, recovery address or payment method | As long as the account. Deleted with it. |
| The code sent to your recovery address | It works for 15 minutes and is erased within two days |
| A passkey made before a payment that never came | Removed when you ask, or by itself within three days. Only a one-way mark of it stays, so that the same key is not used twice. |
| The link of an account recovery | It works once, for 15 minutes, and is erased within three days |
| Records of a blocked person | 2 years. Without an end only for severe abuse, with written evidence and the decision of a person. |
| Files you send with an appeal | 90 days after the decision |
| Export of a blocked account | 72 hours, then the data is permanently deleted. An appeal stops this clock until a person has decided; if it is refused, you get 72 new hours. |
| The record that you agreed to our terms | Kept as proof. It holds no name and no address. |
| Anything longer than this table | Only if a law or a court requires it. The reason, the person who decided and the end date are written down first. |

## What happens when something matches
- You already have an account: a recovery address or a device key that belongs to an existing account cannot open a second one. You are asked to sign in instead. If you are a different person on a shared computer, write to resolved@anexomail.com.
- A detail of a blocked person: a sign-up that reuses the same email, recovery address, payment method or device key is refused. The person can appeal in writing and a human reads it.
- Only the browser looks alike: browser and hardware characteristics alone never block anyone, because many people own identical devices. A sign-up that closely resembles a blocked person's browser is created but kept on hold until a member of our team reviews it. Our team is reminded after 7, 14 and 25 days. A held account cannot be used and cannot sign in. If a review is not completed within 30 days, the account stays locked, we write to your recovery address, and you can ask for a review.
- Privacy-focused browsers: some deliberately hide these characteristics. A sign-up from such a browser may also be placed in review. This is looked at when you sign up, not each time you sign in. If your account is approved, we email you at your recovery address.
- The first 7 days: a new account has limits: messages to up to 20 people at a time, up to 50 messages a day, and no invitations, public links or bulk imports. The limits end after 7 days, or immediately when your payment is confirmed. A payment method of a blocked person does not end them; it can place a new account in review.
- Your right to appeal: every block and every hold can be appealed in writing, also a block without an end. An appeal can have up to 20,000 characters. If you can still sign in, you can add up to five evidence files (screenshots, PDF, text, email or Office documents). While your appeal waits, nothing of a blocked account is deleted. Files are scanned and visible only to the reviewers who decide your appeal. Every reviewer download is logged, and the files are deleted 90 days after the decision.

## Additional account integrity safeguards
- Independent review and false-match protection: ANEXOMAIL does not treat a device fingerprint, browser similarity, IP address or geographic location as conclusive proof of a person's identity.
- Technical matches alone: a match involving technical characteristics alone may trigger additional verification, but cannot independently establish abuse or justify a permanent personal ban.
- Accounts on hold: where an account is placed on hold, only an authorised human reviewer can release it.
- Incorrect matches: you may request a review of an incorrect match, including cases involving shared computers, shared networks, organisation-managed devices or privacy-focused browsers.
- Permanent restrictions: permanent account-integrity restrictions require documented evidence of severe abuse and an authorised decision.
- Retention exceptions: retention periods are subject to applicable legal obligations, valid preservation requests and documented security requirements. Where information must be retained beyond its ordinary deletion period, access is restricted and the reason for extended retention is recorded.
- Regular cleaning: expired security records are removed regularly, so that information is not kept longer than necessary.

## Fair use and your data on exit
- Marked for review: an unverified device used to reach 3 or more accounts, or to create 3 or more separate workspaces within 24 hours, is marked for review (excluding verified organization admins provisioning team seats).
- One written warning: a confirmed violation receives one written final warning before any account is blocked.
- Repeat violation: it blocks the account, and a severe pattern adds the device to the ban list so it cannot create new accounts.
- Your export: a blocked account keeps full export access for 72 hours. After that window the data is permanently deleted, as committed. We remind you one day before, and an appeal stops the clock until it is decided.
- Nobody else reads it: your conversations are never sent to any AI or third-party moderation service. File safety runs on our own infrastructure. The checks above never read the content of your mail or calendar.
$privacy$, false) ->> 'ok' as privacy_page_on_record;
select 'E299 installed' as result, public.fair_census299() as census;
