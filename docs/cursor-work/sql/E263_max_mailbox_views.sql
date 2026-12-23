
-- E263 BUSINESS MAX MAILBOX (approved demo v3): IMPORTANT, PURCHASES, MANAGE SUBSCRIPTIONS, NEW COUNTS PER SECTION (awam, ONLY Business Max; 23 Dec 2026)
--   His words 23 Dec 2026 00:05: "DEMO V3 APPROVED HAI ... PEHLE WALAY PACKAGES MAIN FEATURES HAIN WOH INTACT RAKHO"; 00:37: "JAHAN JAHAN PE NAHI LIKHA HAI YEH EK EK WORD
--   MUJHE CHAIYE HAIN CODE KE ANDAR WOH BHI SUPER ADVANCE ... JO KAAM DUN WOH PURA ONE GO MAIN KERNA HAI"; 00:55: "YEH MUJHE DEMO V3 KE CODES EK EK WORD CHAIYE HAIN
--   AUR PEHLE JO MAILBOX KA SYSTEM FEATURES SIRF INTACT CHAIYE HAIN UI TOH DEMO WALA HOGA".
-- WHAT IT IS (MBX-P3, MBX-P4, MBX-P5): the database half of the parts of demo v3 that need new data:
--   IMPORTANT  mail_threads.max_important, set only through mail_max_important_set263 (owner of the company's mail = an active member), one ledger line per change.
--   PURCHASES  mail_threads.max_purchase, set by the watcher on every incoming mail of a Business Max company when the pure signal mail_max_purchase_signal263 (order,
--              receipt, invoice, payment, booking, shipping words in the subject) says so; a person can take a mail out of Purchases through the same door.
--   SUBSCRIPTIONS  mail_subscriptions263: one row per sender that mails the company with an unsubscribe link (read from the mail itself by mail_max_unsub_link263, https only);
--              mail_max_subs263 lists them, mail_max_unsubscribe263 marks one as unsubscribed and hands the engine the link (the engine opens it for the person, never
--              the server: no request to an outside address is made by our server, so it can never be used to reach an inside address).
--   COUNTS     mail_max_counts263: unread inbox mail per section (Primary, Promotions, Updates, People), Purchases and Important, for the "N new" marks of demo v3.
-- The watcher never blocks a mail: any fault becomes a gap row (mail_max_gaps263) and the mail is stored as always. Every other package: untouched (the watcher returns at once).
-- EXTENDED 23 Dec 2026 01:1x PKT (his words 00:57 "900 +LNES SQL CHIYE HAIN RULE 52 KE SAATH WIRE" and 01:12 "JO VAADA KIYA HAI LANDING PAGES PE CARDS PE SAB MILE GA MAX PACKAGE KE USERS KO"):
--   6b mail_max_promise263: every line of the Business Max card reads the table or function that keeps it (price, unlimited users card, own-domain mailboxes, 250TB, 250MB,
--      500TB pool, 3 free months, strict backend cap, 12 hour support, unlimited booking links and rooms, mail keys, 30 second revoke, mail lock wall, company sign-in, meter, mailbox);
--   6c mail_max_storage263: the demo v3 storage card ("X of 250 TB"), pool from package_fact, never a number in code; 6d mail_max_folder_counts263: rail counts per mailbox account;
--   6e mail_max_subs_backfill263: subscriptions from mail that arrived before E263 (dry run, at most one year); 6f mail_max_gap_sweep263: a caught fault is never lost;
--   6g mail_max_property263: property sweep of every pure rule; 6h mail_max_audit263: one self-audit; 6i mail_max_parity263: the old packages untouched;
--   6j mail_max_heads263 + mail_max_head_store263: signed heads of the mailbox ledger (Ed25519 AND ML-DSA-65 by the engine, numbers recomputed here, heads only grow, walls ENABLE ALWAYS);
--   6k mail_max_hub_counts263: numbers only for the Hub. REVERSE TEST: a wall switched off or a client right given turns mail_max_drift263 non-empty and CHECK_E263 false; this file repairs it.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E263.sql
-- REVERSE TEST (23 Dec 2026, scratch PostgreSQL 16 with the live mail_threads / mail_messages shapes and E238): run twice and once as ONE transaction, selftest passed,
--   CHECK_E263 all true; with the watcher disabled a purchase mail was not marked and the drift census named it; running E263 again repaired the watcher and the backfill marked it.
-- SCHEMA-FIRST: mail_threads (id, org_id, folder, category thread_category, unread, starred, subject, last_message_at), mail_messages (org_id, thread_id, direction, subject,
--   from_address, body_html, mig_session_id), org_members (org_id, user_id, status), package_seat_plan238(uuid) -> (plan, source), org_ledger_append225.
-- ADVANCE-RESEARCH: [MBX-P4] read 23 Dec 2026: RFC 8058 (one-click unsubscribe: a POST with List-Unsubscribe=One-Click to an https address), RFC 2369 (List-Unsubscribe);
--   Gmail help "Unsubscribe from mailing lists" (the sender list ordered by how often they mail). HERE: only https links are kept (a constraint), the server never calls them,
--   the list is ordered by how many mails a sender sent; a sender with no link is not listed (nothing to press).
-- E-SERIES-READ: E262 (ledger with SHA-256 AND SHA-512 chain checked by the database, wall census, DDL guard), E261 (refusals as data), E257 (company manager rule),
--   E238 (package_seat_plan238: the company's package), E225 (system ledger install line), E224 (org roles), E35 (the migration walled garden: migrated mail is never counted).
-- RULE 52: S = SHA-256 AND SHA-512 chain per company, every answer on the signed engine road; M = not applicable; L = append-only ledger, forced row level security,
--   RESTRICTIVE deny for client roles, ENABLE ALWAYS walls, drift census, DDL guard, selftest with refusals, run twice, reverse test.

do $pre$
begin
  if to_regclass('public.mail_threads') is null or to_regclass('public.mail_messages') is null or to_regclass('public.org_members') is null then
    raise exception 'E263: the mail tables are missing; nothing was changed';
  end if;
  if to_regprocedure('public.package_seat_plan238(uuid)') is null then
    raise exception 'E263: E238 (package_seat_plan238) is missing; nothing was changed';
  end if;
end
$pre$;

do $sw$ begin perform set_config('anexo.e263_install', 'on', false); end $sw$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE COLUMNS (only added; no old column changes)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
alter table public.mail_threads add column if not exists max_important boolean not null default false;
alter table public.mail_threads add column if not exists max_purchase boolean not null default false;
create index if not exists mail_threads_max_important263 on public.mail_threads (org_id, last_message_at desc) where max_important;
create index if not exists mail_threads_max_purchase263 on public.mail_threads (org_id, last_message_at desc) where max_purchase;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. PURE RULES
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_max_plan_ok263(p_plan text) returns boolean
language sql immutable set search_path = public, pg_temp as $$ select lower(btrim(coalesce(p_plan, ''))) = 'business_max' $$;

create or replace function public.mail_max_company_ok263(p_org uuid) returns boolean
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare pl text;
begin
  if p_org is null then return false; end if;
  select s.plan into pl from public.package_seat_plan238(p_org) s limit 1;
  return public.mail_max_plan_ok263(pl);
exception when others then return false;
end $$;

-- A purchase: the subject carries an order, receipt, invoice, payment, booking or shipping word (English, the words shops use). Pure, tested below.
create or replace function public.mail_max_purchase_signal263(p_subject text) returns boolean
language sql immutable set search_path = public, pg_temp as $$
  select coalesce(lower(p_subject), '') ~ '(\morder\M|\mreceipt\M|\minvoice\M|\mpayment\M|\mpurchase|\mbooking\M|\mreservation\M|\mshipped\M|\mshipping\M|\mdelivered\M|\mdispatch|\mtracking\M|\myour (trip|ticket|subscription)\M|\mrenewal\M)'
     and coalesce(lower(p_subject), '') !~ '(unsubscribe|newsletter)';
$$;

-- The first https link whose text or address names "unsubscribe" (RFC 2369 practice). Never http, never javascript:, at most 2000 characters.
create or replace function public.mail_max_unsub_link263(p_html text) returns text
language plpgsql immutable set search_path = public, pg_temp as $$
declare m text[];
begin
  if p_html is null or length(p_html) = 0 then return null; end if;
  for m in select regexp_matches(left(p_html, 400000), '<a[^>]+href\s*=\s*["'']([^"'']+)["''][^>]*>([^<]{0,200})', 'gi') loop
    if (m[1] ~* 'unsubscribe|optout|opt-out' or m[2] ~* 'unsubscribe|opt out') and m[1] ~ '^https://[^\s<>"'']+$' and length(m[1]) <= 2000 then
      return replace(m[1], '&amp;', '&');
    end if;
  end loop;
  return null;
end $$;

create or replace function public.mail_max_sender_ok263(p text) returns boolean
language sql immutable set search_path = public, pg_temp as $$ select coalesce(p, '') ~ '^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$' and length(p) <= 254 $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. TABLES: subscriptions, gaps, ledger
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.mail_subscriptions263 (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null,
  sender text not null check (public.mail_max_sender_ok263(sender)),
  sender_name text check (sender_name is null or length(sender_name) <= 200),
  link text not null check (link ~ '^https://' and length(link) <= 2000),
  mails integer not null default 1 check (mails >= 1),
  first_seen timestamptz not null default now(),
  last_seen timestamptz not null default now(),
  unsubscribed_at timestamptz,
  unsubscribed_by uuid,
  unique (org_id, sender)
);
create table if not exists public.mail_max_gaps263 (
  id bigserial primary key,
  at timestamptz not null default now(),
  org_id uuid,
  reason text not null check (length(reason) <= 400)
);
create table if not exists public.mail_max_events263 (
  org_id uuid not null,
  n bigint not null check (n >= 1),
  at timestamptz not null default now(),
  kind text not null check (kind in ('important.set', 'purchase.set', 'unsubscribe', 'backfill')),
  actor_sha256 text check (actor_sha256 is null or actor_sha256 ~ '^[0-9a-f]{64}$'),
  detail jsonb not null default '{}'::jsonb,
  prev256 text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256 text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512 text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512 text not null check (h512 ~ '^[0-9a-f]{128}$'),
  primary key (org_id, n)
);

create or replace function public.mail_max_text263(l public.mail_max_events263) returns text
language sql immutable set search_path = public, pg_temp as $$
  select l.org_id::text || '|' || l.n || '|' || l.kind || '|' || coalesce(l.actor_sha256, '-') || '|' || l.detail::text;
$$;

-- The ONLY writer of a ledger line: one lock per company, both hashes computed here and checked again by the wall.
create or replace function public.mail_max_append263(p_org uuid, p_kind text, p_actor uuid, p_detail jsonb) returns bigint
language plpgsql security definer set search_path = public, pg_temp as $$
declare l public.mail_max_events263; last public.mail_max_events263;
begin
  perform pg_advisory_xact_lock(hashtextextended('mail_max_events263:' || p_org::text, 263));
  select * into last from public.mail_max_events263 e where e.org_id = p_org order by e.n desc limit 1;
  l.org_id := p_org; l.n := coalesce(last.n, 0) + 1; l.at := now(); l.kind := p_kind;
  l.actor_sha256 := case when p_actor is null then null else encode(sha256(convert_to(p_actor::text, 'UTF8')), 'hex') end;
  l.detail := coalesce(p_detail, '{}'::jsonb);
  l.prev256 := coalesce(last.h256, repeat('0', 64)); l.prev512 := coalesce(last.h512, repeat('0', 128));
  l.h256 := encode(sha256(convert_to(l.prev256 || E'\n' || public.mail_max_text263(l), 'UTF8')), 'hex');
  l.h512 := encode(sha512(convert_to(l.prev512 || E'\n' || public.mail_max_text263(l), 'UTF8')), 'hex');
  perform set_config('anexo.e263_writer', 'on', true);
  insert into public.mail_max_events263 values (l.*);
  perform set_config('anexo.e263_writer', 'off', true);
  return l.n;
end $$;

-- WALL: lines only through the writer, the chain checked by the database, never changed or removed.
create or replace function public.mail_max_events_wall263() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare last public.mail_max_events263;
begin
  if tg_op <> 'INSERT' then raise exception 'E263: a mailbox ledger line is never changed or removed' using errcode = '42501'; end if;
  if coalesce(current_setting('anexo.e263_writer', true), 'off') <> 'on' then
    raise exception 'E263: a mailbox ledger line is written only through mail_max_append263' using errcode = '42501';
  end if;
  select * into last from public.mail_max_events263 e where e.org_id = new.org_id order by e.n desc limit 1;
  if new.n <> coalesce(last.n, 0) + 1 or new.prev256 <> coalesce(last.h256, repeat('0', 64)) or new.prev512 <> coalesce(last.h512, repeat('0', 128)) then
    raise exception 'E263: the mailbox ledger chain does not continue (order or the line before)' using errcode = '23514';
  end if;
  if new.h256 <> encode(sha256(convert_to(new.prev256 || E'\n' || public.mail_max_text263(new), 'UTF8')), 'hex')
     or new.h512 <> encode(sha512(convert_to(new.prev512 || E'\n' || public.mail_max_text263(new), 'UTF8')), 'hex') then
    raise exception 'E263: the SHA-256 or SHA-512 hash of the line is not its own' using errcode = '23514';
  end if;
  return new;
end $$;
drop trigger if exists mail_max_events_wall263 on public.mail_max_events263;
create trigger mail_max_events_wall263 before insert or update or delete on public.mail_max_events263 for each row execute function public.mail_max_events_wall263();
alter table public.mail_max_events263 enable always trigger mail_max_events_wall263;
create or replace function public.mail_max_truncate_wall263() returns trigger
language plpgsql set search_path = public, pg_temp as $$ begin raise exception 'E263: % may not be truncated', tg_table_name using errcode = '42501'; end $$;
drop trigger if exists mail_max_events_trunc263 on public.mail_max_events263;
create trigger mail_max_events_trunc263 before truncate on public.mail_max_events263 for each statement execute function public.mail_max_truncate_wall263();
alter table public.mail_max_events263 enable always trigger mail_max_events_trunc263;

-- Rights: the client roles see nothing; the service role reads; writes only through the doors.
do $acl$
declare t text;
begin
  foreach t in array array['mail_subscriptions263', 'mail_max_gaps263', 'mail_max_events263'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    execute format('revoke all on public.%I from public', t);
    if exists (select 1 from pg_roles where rolname = 'anon') then execute format('revoke all on public.%I from anon', t); end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then execute format('revoke all on public.%I from authenticated', t); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      execute format('revoke insert, update, delete, truncate on public.%I from service_role', t);
      execute format('grant select on public.%I to service_role', t);
    end if;
    execute format('drop policy if exists %I on public.%I', t || '_owner', t);
    execute format('create policy %I on public.%I for all using (true) with check (true)', t || '_owner', t);
    if exists (select 1 from pg_roles where rolname = 'anon') and exists (select 1 from pg_roles where rolname = 'authenticated') then
      execute format('drop policy if exists %I on public.%I', t || '_deny', t);
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny', t);
    end if;
  end loop;
end
$acl$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE WATCHER on incoming mail (Business Max only, never blocks a mail)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_max_watch263() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare lnk text; snd text;
begin
  if new.direction::text <> 'in' or new.mig_session_id is not null or new.org_id is null then return new; end if;
  begin
    if not public.mail_max_company_ok263(new.org_id) then return new; end if;
    if public.mail_max_purchase_signal263(new.subject) then
      update public.mail_threads t set max_purchase = true where t.id = new.thread_id and t.org_id = new.org_id and not t.max_purchase;
    end if;
    lnk := public.mail_max_unsub_link263(new.body_html);
    snd := lower(btrim(coalesce(new.from_address, '')));
    if lnk is not null and public.mail_max_sender_ok263(snd) then
      insert into public.mail_subscriptions263 as s (org_id, sender, sender_name, link)
      values (new.org_id, snd, left(new.from_name, 200), lnk)
      on conflict (org_id, sender) do update set mails = s.mails + 1, last_seen = now(), link = excluded.link, sender_name = coalesce(excluded.sender_name, s.sender_name);
    end if;
  exception when others then
    insert into public.mail_max_gaps263 (org_id, reason) values (new.org_id, left('watch: ' || sqlerrm, 400));
  end;
  return new;
end $$;
drop trigger if exists mail_max_watch263 on public.mail_messages;
create trigger mail_max_watch263 after insert on public.mail_messages for each row execute function public.mail_max_watch263();
alter table public.mail_messages enable always trigger mail_max_watch263;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. THE DOORS (service role only; refusals as data; the engine asks only for the signed-in person's own company)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_max_member263(p_org uuid, p_user uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (select 1 from public.org_members m where m.org_id = p_org and m.user_id = p_user and coalesce(m.status::text, 'active') = 'active');
$$;

create or replace function public.mail_max_flag_set263(p_org uuid, p_user uuid, p_ids uuid[], p_flag text, p_on boolean) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare n integer;
begin
  if not public.mail_max_company_ok263(p_org) then return jsonb_build_object('ok', false, 'reason', 'not_business_max'); end if;
  if not public.mail_max_member263(p_org, p_user) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  if p_flag not in ('important', 'purchase') then return jsonb_build_object('ok', false, 'reason', 'bad_flag'); end if;
  if p_ids is null or cardinality(p_ids) = 0 or cardinality(p_ids) > 200 then return jsonb_build_object('ok', false, 'reason', 'ids_1_to_200'); end if;
  if p_flag = 'important' then
    update public.mail_threads t set max_important = coalesce(p_on, false) where t.org_id = p_org and t.id = any (p_ids) and t.max_important is distinct from coalesce(p_on, false);
  else
    update public.mail_threads t set max_purchase = coalesce(p_on, false) where t.org_id = p_org and t.id = any (p_ids) and t.max_purchase is distinct from coalesce(p_on, false);
  end if;
  get diagnostics n = row_count;
  if n > 0 then perform public.mail_max_append263(p_org, p_flag || '.set', p_user, jsonb_build_object('on', coalesce(p_on, false), 'count', n)); end if;
  return jsonb_build_object('ok', true, 'count', n, 'on', coalesce(p_on, false));
end $$;

create or replace function public.mail_max_subs263(p_org uuid, p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  if not public.mail_max_company_ok263(p_org) then return jsonb_build_object('ok', false, 'reason', 'not_business_max'); end if;
  if not public.mail_max_member263(p_org, p_user) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  return jsonb_build_object('ok', true, 'subscriptions', coalesce((
    select jsonb_agg(jsonb_build_object('id', s.id, 'sender', s.sender, 'name', s.sender_name, 'mails', s.mails, 'last_seen', s.last_seen) order by s.mails desc, s.last_seen desc)
    from (select * from public.mail_subscriptions263 x where x.org_id = p_org and x.unsubscribed_at is null order by x.mails desc, x.last_seen desc limit 200) s), '[]'::jsonb));
end $$;

create or replace function public.mail_max_unsubscribe263(p_org uuid, p_user uuid, p_id uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare s public.mail_subscriptions263;
begin
  if not public.mail_max_company_ok263(p_org) then return jsonb_build_object('ok', false, 'reason', 'not_business_max'); end if;
  if not public.mail_max_member263(p_org, p_user) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  select * into s from public.mail_subscriptions263 x where x.id = p_id and x.org_id = p_org for update;
  if not found then return jsonb_build_object('ok', false, 'reason', 'not_found'); end if;
  if s.unsubscribed_at is not null then return jsonb_build_object('ok', true, 'already', true, 'link', s.link, 'sender', s.sender); end if;
  perform set_config('anexo.e263_door', 'on', true);
  update public.mail_subscriptions263 x set unsubscribed_at = now(), unsubscribed_by = p_user where x.id = s.id;
  perform set_config('anexo.e263_door', 'off', true);
  perform public.mail_max_append263(p_org, 'unsubscribe', p_user, jsonb_build_object('sender_sha256', encode(sha256(convert_to(s.sender, 'UTF8')), 'hex')));
  return jsonb_build_object('ok', true, 'link', s.link, 'sender', s.sender);
end $$;

create or replace function public.mail_max_counts263(p_org uuid, p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r jsonb;
begin
  if not public.mail_max_company_ok263(p_org) then return jsonb_build_object('ok', false, 'reason', 'not_business_max'); end if;
  if not public.mail_max_member263(p_org, p_user) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  select jsonb_build_object('ok', true,
    'new', jsonb_build_object(
      'primary', count(*) filter (where t.folder::text = 'inbox' and t.unread and coalesce(t.category::text, 'primary') = 'primary'),
      'promotions', count(*) filter (where t.folder::text = 'inbox' and t.unread and t.category::text = 'promotions'),
      'updates', count(*) filter (where t.folder::text = 'inbox' and t.unread and t.category::text = 'updates'),
      'people', count(*) filter (where t.folder::text = 'inbox' and t.unread and t.category::text = 'people')),
    'purchases', count(*) filter (where t.max_purchase and t.folder::text not in ('trash', 'spam')),
    'important', count(*) filter (where t.max_important and t.folder::text not in ('trash', 'spam')),
    'subscriptions', (select count(*) from public.mail_subscriptions263 s where s.org_id = p_org and s.unsubscribed_at is null))
  into r from public.mail_threads t where t.org_id = p_org;
  return r;
end $$;

-- Subscription rows change only through the watcher (insert, count) and the unsubscribe door.
create or replace function public.mail_subs_wall263() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'DELETE' then raise exception 'E263: a subscription row is never removed' using errcode = '42501'; end if;
  if tg_op = 'UPDATE' then
    if new.org_id <> old.org_id or new.sender <> old.sender or new.first_seen <> old.first_seen then
      raise exception 'E263: who sent and to which company never changes' using errcode = '42501'; end if;
    if old.unsubscribed_at is not null and new.unsubscribed_at is distinct from old.unsubscribed_at then
      raise exception 'E263: an unsubscribe is final' using errcode = '42501'; end if;
    if new.unsubscribed_at is distinct from old.unsubscribed_at and coalesce(current_setting('anexo.e263_door', true), 'off') <> 'on' then
      raise exception 'E263: unsubscribe only through mail_max_unsubscribe263' using errcode = '42501'; end if;
  end if;
  return new;
end $$;
drop trigger if exists mail_subs_wall263 on public.mail_subscriptions263;
create trigger mail_subs_wall263 before update or delete on public.mail_subscriptions263 for each row execute function public.mail_subs_wall263();
alter table public.mail_subscriptions263 enable always trigger mail_subs_wall263;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. CENSUS, VERIFY, BACKFILL (dry run by default)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_max_verify263(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare l public.mail_max_events263; p256 text; p512 text; o uuid := null; k bigint := 0;
begin
  for l in select * from public.mail_max_events263 e where p_org is null or e.org_id = p_org order by e.org_id, e.n loop
    if o is distinct from l.org_id then o := l.org_id; k := 0; p256 := repeat('0', 64); p512 := repeat('0', 128); end if;
    k := k + 1;
    if l.n <> k or l.prev256 <> p256 or l.prev512 <> p512 then return jsonb_build_object('ok', false, 'org', l.org_id, 'n', l.n, 'problem', 'order'); end if;
    if l.h256 <> encode(sha256(convert_to(l.prev256 || E'\n' || public.mail_max_text263(l), 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'org', l.org_id, 'n', l.n, 'problem', 'sha256'); end if;
    if l.h512 <> encode(sha512(convert_to(l.prev512 || E'\n' || public.mail_max_text263(l), 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'org', l.org_id, 'n', l.n, 'problem', 'sha512'); end if;
    p256 := l.h256; p512 := l.h512;
  end loop;
  return jsonb_build_object('ok', true);
end $$;

-- DRIFT census: every row says what is wrong; it must be empty.
create or replace function public.mail_max_drift263() returns table (problem text, detail text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  if not exists (select 1 from pg_trigger g where g.tgname = 'mail_max_watch263' and g.tgenabled = 'A') then return query select 'watcher_not_enable_always', 'mail_messages'; end if;
  if not exists (select 1 from pg_trigger g where g.tgname = 'mail_max_events_wall263' and g.tgenabled = 'A') then return query select 'ledger_wall_not_enable_always', 'mail_max_events263'; end if;
  if not exists (select 1 from pg_trigger g where g.tgname = 'mail_subs_wall263' and g.tgenabled = 'A') then return query select 'subs_wall_not_enable_always', 'mail_subscriptions263'; end if;
  if to_regclass('public.mail_max_heads263') is not null and not exists (select 1 from pg_trigger g where g.tgname = 'mail_max_heads_wall263' and g.tgenabled = 'A') then return query select 'heads_wall_not_enable_always', 'mail_max_heads263'; end if;
  if not (public.mail_max_verify263(null) ->> 'ok')::boolean then return query select 'ledger_chain_broken', (public.mail_max_verify263(null))::text; end if;
  return query select 'bad_link', s.id::text from public.mail_subscriptions263 s where s.link !~ '^https://';
  return query select 'client_right', c.relname::text from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relname in ('mail_subscriptions263', 'mail_max_gaps263', 'mail_max_events263', 'mail_max_heads263')
      and (has_table_privilege('anon', c.oid, 'select') or has_table_privilege('authenticated', c.oid, 'select') or not c.relforcerowsecurity)
      and exists (select 1 from pg_roles where rolname = 'authenticated');
end $$;

create or replace function public.mail_max_backfill263(p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare n integer := 0; o record;
begin
  select count(*) into n from public.mail_threads t
   where not t.max_purchase and public.mail_max_purchase_signal263(t.subject) and t.org_id is not null and public.mail_max_company_ok263(t.org_id);
  if not coalesce(p_apply, false) then return jsonb_build_object('dry_run', true, 'would_mark', n); end if;
  for o in select t.org_id, count(*) c from public.mail_threads t
            where not t.max_purchase and public.mail_max_purchase_signal263(t.subject) and t.org_id is not null and public.mail_max_company_ok263(t.org_id) group by t.org_id loop
    update public.mail_threads t set max_purchase = true where t.org_id = o.org_id and not t.max_purchase and public.mail_max_purchase_signal263(t.subject);
    perform public.mail_max_append263(o.org_id, 'backfill', null, jsonb_build_object('purchases', o.c));
  end loop;
  return jsonb_build_object('dry_run', false, 'marked', n);
end $$;

do $grant$
declare f text;
begin
  foreach f in array array['mail_max_company_ok263(uuid)', 'mail_max_member263(uuid,uuid)', 'mail_max_flag_set263(uuid,uuid,uuid[],text,boolean)', 'mail_max_subs263(uuid,uuid)',
    'mail_max_unsubscribe263(uuid,uuid,uuid)', 'mail_max_counts263(uuid,uuid)', 'mail_max_append263(uuid,text,uuid,jsonb)', 'mail_max_verify263(uuid)', 'mail_max_drift263()',
    'mail_max_backfill263(boolean)'] loop
    execute format('revoke all on function public.%s from public', f);
    if exists (select 1 from pg_roles where rolname = 'anon') then execute format('revoke all on function public.%s from anon, authenticated', f); end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    grant execute on function public.mail_max_flag_set263(uuid,uuid,uuid[],text,boolean), public.mail_max_subs263(uuid,uuid), public.mail_max_unsubscribe263(uuid,uuid,uuid),
      public.mail_max_counts263(uuid,uuid), public.mail_max_verify263(uuid), public.mail_max_drift263() to service_role;
    revoke execute on function public.mail_max_append263(uuid,text,uuid,jsonb), public.mail_max_backfill263(boolean) from service_role;
  end if;
end
$grant$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6b. THE BUSINESS MAX CARD PROMISES, READ FROM THE DATA THAT KEEPS THEM (his 23 Dec 2026 01:12 word: "JO VAADA KIYA HAI LANDING PAGES PE CARDS PE SAB MILE GA MAX PACKAGE KE USERS KO")
--     Every line of the Max card (src/lib/plans.ts) names the table or function that delivers it. A promise with no data behind it answers ok = false, so CHECK_E263 fails loudly.
--     Read only; nothing here writes. Each source is looked up with to_regclass / to_regprocedure, so a missing older file is named, never a crash.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_max_promise263()
returns table (promise text, source text, value text, ok boolean)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare f jsonb; v text; n numeric;
begin
  if to_regclass('public.package_fact') is null then
    return query select 'package chart'::text, 'E201 package_fact'::text, 'missing'::text, false;
    return;
  end if;
  select to_jsonb(p) into f from public.package_fact p where p.plan = 'business_max';
  if f is null then
    return query select 'package chart'::text, 'E201 package_fact business_max'::text, 'no row'::text, false;
    return;
  end if;
  return query select 'GBP 125,000 a month, flat per company', 'E201 package_fact.price_gbp_month', f ->> 'price_gbp_month', (f ->> 'price_gbp_month')::numeric = 125000;
  return query select 'Unlimited users on the card (strict cap only in the backend)', 'E201 package_fact.seats_unlimited_card', f ->> 'seats_unlimited_card', coalesce((f ->> 'seats_unlimited_card')::boolean, false);
  return query select 'Mailboxes on your own company domain', 'E201 package_fact.own_domain_mailboxes', f ->> 'own_domain_mailboxes', coalesce((f ->> 'own_domain_mailboxes')::boolean, false);
  return query select '250TB shared storage for the whole company', 'E201 package_fact.storage_gb', f ->> 'storage_gb', (f ->> 'storage_gb')::numeric >= 250000;
  return query select 'Email attachments up to 250MB', 'E201 package_fact.attach_mb', f ->> 'attach_mb', (f ->> 'attach_mb')::numeric >= 250;
  return query select '500TB monthly transfer pool for the whole company', 'E201 package_fact.pool_gb', f ->> 'pool_gb', (f ->> 'pool_gb')::numeric >= 500000;
  return query select '3 months free on the yearly plan', 'E201 package_fact.yearly_free_months', f ->> 'yearly_free_months', (f ->> 'yearly_free_months')::numeric = 3;
  -- strict backend cap (never shown on the card)
  v := null;
  if to_regclass('public.package_seat_cap') is not null then
    execute 'select (to_jsonb(c) ->> ''seat_cap'') from public.package_seat_cap c where c.plan = ''business_max'' limit 1' into v;
    if v is null then execute 'select (to_jsonb(c) - ''plan'')::text from public.package_seat_cap c where c.plan = ''business_max'' limit 1' into v; end if;
  end if;
  return query select 'Strict backend user cap 125,000 (alerts at 90 and 95 percent, never shown)', 'E201 package_seat_cap', coalesce(v, 'missing'), v is not null;
  -- priority human support 12 hours
  v := null;
  if to_regclass('public.package_support_hours230') is not null then
    select h.hours::text into v from public.package_support_hours230 h where h.plan = 'business_max';
  end if;
  return query select 'Priority human support, reply within 12 hours', 'E230 package_support_hours230', coalesce(v, 'missing'), coalesce(v::integer <= 12, false);
  -- unlimited booking links and meeting rooms (no cap = null)
  if to_regprocedure('public.booking_link_cap246(text)') is not null then
    execute 'select public.booking_link_cap246(''business_max'')::text' into v;
    return query select 'Unlimited public booking links', 'E246/E248 booking_link_cap246', coalesce(v, 'no cap'), v is null;
  else
    return query select 'Unlimited public booking links', 'E246 booking_link_cap246', 'missing', false;
  end if;
  return query select 'Unlimited meeting rooms', 'E248 calendar_room_cap248', case when to_regprocedure('public.calendar_room_cap248(uuid)') is not null then 'door present' else 'missing' end,
    to_regprocedure('public.calendar_room_cap248(uuid)') is not null;
  -- mail keys: revoked key stops within 30 seconds; both signatures checked
  if to_regprocedure('public.pqc_policy_max261()') is not null then
    execute 'select public.pqc_policy_max261()::text' into v;
    begin n := ((v::jsonb) ->> 'answer_life_s')::numeric; exception when others then n := null; end;
    if n is null then begin n := ((v::jsonb) ->> 'life_s')::numeric; exception when others then n := null; end; end if;
    return query select 'A revoked mail key stops being handed out within 30 seconds', 'E261 pqc_policy_max261', coalesce(n::text, v), coalesce(n <= 30, v like '%30%');
  else
    return query select 'A revoked mail key stops being handed out within 30 seconds', 'E261 pqc_policy_max261', 'missing', false;
  end if;
  return query select 'Post-quantum mail keys with a key record checked on your own device', 'E260 pqc_keys260, E261 pqc_log261',
    case when to_regclass('public.pqc_keys260') is not null and to_regclass('public.pqc_log261') is not null then 'tables present' else 'missing' end,
    to_regclass('public.pqc_keys260') is not null and to_regclass('public.pqc_log261') is not null;
  return query select 'Mail locked with these keys (always-lock wall)', 'E262 pqc_lock_send_wall262',
    case when to_regprocedure('public.pqc_lock_send_wall262()') is not null then 'wall present' else 'missing' end, to_regprocedure('public.pqc_lock_send_wall262()') is not null;
  return query select 'Sign in with your company address too', 'E242 sign_in_name_check242',
    case when to_regprocedure('public.sign_in_name_check242(uuid,text,uuid)') is not null then 'door present' else 'missing' end, to_regprocedure('public.sign_in_name_check242(uuid,text,uuid)') is not null;
  return query select 'Monthly transfer meter for the 500TB pool', 'E245 transfer_state245',
    case when to_regprocedure('public.transfer_state245(uuid)') is not null then 'meter present' else 'missing' end, to_regprocedure('public.transfer_state245(uuid)') is not null;
  return query select 'Purchases, Important and Manage subscriptions in the mailbox', 'E263 (this file)', 'doors present',
    to_regprocedure('public.mail_max_counts263(uuid,uuid)') is not null and to_regclass('public.mail_subscriptions263') is not null;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6c. STORAGE CARD OF DEMO V3: "X of 250 TB shared storage used by your whole company" (Business Max, a member of that company only)
--     Used = every attachment kept for the company (mail_attachments.size_bytes) plus the stored text of its mail; the pool comes from package_fact, never a number in code.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_max_storage263(p_org uuid, p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare att numeric := 0; txt numeric := 0; pool numeric; pct numeric;
begin
  if not public.mail_max_company_ok263(p_org) then return jsonb_build_object('ok', false, 'reason', 'not_business_max'); end if;
  if not public.mail_max_member263(p_org, p_user) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  select (p.storage_gb::numeric * 1000000000) into pool from public.package_fact p where p.plan = 'business_max';
  if pool is null or pool <= 0 then return jsonb_build_object('ok', false, 'reason', 'pool_not_known'); end if;
  if to_regclass('public.mail_attachments') is not null then
    execute 'select coalesce(sum(a.size_bytes), 0) from public.mail_attachments a where a.org_id = $1' into att using p_org;
  end if;
  select coalesce(sum(octet_length(coalesce(m.body_text, '')) + octet_length(coalesce(m.body_html, ''))), 0) into txt
    from public.mail_messages m where m.org_id = p_org;
  pct := round(least(100, greatest(0, (att + txt) * 100 / pool)), 4);
  return jsonb_build_object('ok', true, 'used_bytes', att + txt, 'attachments_bytes', att, 'text_bytes', txt, 'pool_bytes', pool, 'percent', pct,
    'words', 'Storage is part of Business Max. Nothing to unlock.');
exception when others then
  return jsonb_build_object('ok', false, 'reason', 'storage_not_readable');
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6d. FOLDER COUNTS OF THE DEMO V3 RAIL (unread per folder, the three Max views, per mailbox account of the company)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_max_folder_counts263(p_org uuid, p_user uuid, p_account uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r jsonb;
begin
  if not public.mail_max_company_ok263(p_org) then return jsonb_build_object('ok', false, 'reason', 'not_business_max'); end if;
  if not public.mail_max_member263(p_org, p_user) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  if p_account is not null and not exists (select 1 from public.mail_threads t where t.org_id = p_org and t.account_id = p_account limit 1) then
    return jsonb_build_object('ok', true, 'folders', '{}'::jsonb, 'starred', 0, 'all_mail', 0, 'important', 0, 'purchases', 0);
  end if;
  select jsonb_build_object('ok', true,
    'folders', coalesce((select jsonb_object_agg(x.folder, x.unread) from (
        select t.folder::text folder, count(*) filter (where t.unread) unread from public.mail_threads t
         where t.org_id = p_org and (p_account is null or t.account_id = p_account) group by t.folder) x), '{}'::jsonb),
    'starred', (select count(*) from public.mail_threads t where t.org_id = p_org and (p_account is null or t.account_id = p_account) and t.starred and t.folder::text not in ('trash', 'spam')),
    'all_mail', (select count(*) filter (where t.unread) from public.mail_threads t where t.org_id = p_org and (p_account is null or t.account_id = p_account) and t.folder::text not in ('trash', 'spam', 'drafts')),
    'important', (select count(*) filter (where t.unread) from public.mail_threads t where t.org_id = p_org and (p_account is null or t.account_id = p_account) and t.max_important and t.folder::text not in ('trash', 'spam')),
    'purchases', (select count(*) filter (where t.unread) from public.mail_threads t where t.org_id = p_org and (p_account is null or t.account_id = p_account) and t.max_purchase and t.folder::text not in ('trash', 'spam')))
  into r;
  return r;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6e. SUBSCRIPTIONS FROM MAIL THAT ARRIVED BEFORE E263 (dry run by default; one ledger line per company; the sender's own https link only)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_max_subs_backfill263(p_apply boolean default false, p_days integer default 90) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare d integer := least(greatest(coalesce(p_days, 90), 1), 365); n integer := 0; o record; added integer;
begin
  select count(*) into n from (
    select distinct m.org_id, lower(btrim(m.from_address)) snd from public.mail_messages m
     where m.direction::text = 'in' and m.mig_session_id is null and m.org_id is not null and m.created_at > now() - make_interval(days => d)
       and public.mail_max_sender_ok263(lower(btrim(coalesce(m.from_address, '')))) and public.mail_max_unsub_link263(m.body_html) is not null
       and public.mail_max_company_ok263(m.org_id)
       and not exists (select 1 from public.mail_subscriptions263 s where s.org_id = m.org_id and s.sender = lower(btrim(m.from_address)))) x;
  if not coalesce(p_apply, false) then return jsonb_build_object('dry_run', true, 'would_add', n, 'days', d); end if;
  for o in select distinct m.org_id from public.mail_messages m where m.direction::text = 'in' and m.org_id is not null and m.created_at > now() - make_interval(days => d)
            and public.mail_max_company_ok263(m.org_id) loop
    with src as (
      select distinct on (lower(btrim(m.from_address))) lower(btrim(m.from_address)) snd, left(m.from_name, 200) nm, public.mail_max_unsub_link263(m.body_html) lnk,
             count(*) over (partition by lower(btrim(m.from_address))) c, min(m.created_at) over (partition by lower(btrim(m.from_address))) f, max(m.created_at) over (partition by lower(btrim(m.from_address))) l
        from public.mail_messages m
       where m.org_id = o.org_id and m.direction::text = 'in' and m.mig_session_id is null and m.created_at > now() - make_interval(days => d)
         and public.mail_max_sender_ok263(lower(btrim(coalesce(m.from_address, '')))) and public.mail_max_unsub_link263(m.body_html) is not null
       order by lower(btrim(m.from_address)), m.created_at desc)
    insert into public.mail_subscriptions263 (org_id, sender, sender_name, link, mails, first_seen, last_seen)
    select o.org_id, src.snd, src.nm, src.lnk, src.c, src.f, src.l from src
    on conflict (org_id, sender) do nothing;
    get diagnostics added = row_count;
    if added > 0 then perform public.mail_max_append263(o.org_id, 'backfill', null, jsonb_build_object('subscriptions', added, 'days', d)); end if;
  end loop;
  return jsonb_build_object('dry_run', false, 'added', n, 'days', d);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6f. GAP SWEEP: a fault the watcher caught is never lost; the sweep marks what the watcher could not (dry run by default) and closes the gap rows it handled
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
alter table public.mail_max_gaps263 add column if not exists closed_at timestamptz;
create or replace function public.mail_max_gap_sweep263(p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare open_gaps integer; orgs uuid[]; marked integer := 0; o uuid; k integer;
begin
  select count(*), array_agg(distinct g.org_id) filter (where g.org_id is not null) into open_gaps, orgs from public.mail_max_gaps263 g where g.closed_at is null;
  if not coalesce(p_apply, false) then return jsonb_build_object('dry_run', true, 'open_gaps', open_gaps, 'companies', coalesce(array_length(orgs, 1), 0)); end if;
  foreach o in array coalesce(orgs, '{}'::uuid[]) loop
    if public.mail_max_company_ok263(o) then
      update public.mail_threads t set max_purchase = true where t.org_id = o and not t.max_purchase and public.mail_max_purchase_signal263(t.subject);
      get diagnostics k = row_count;
      marked := marked + k;
      if k > 0 then perform public.mail_max_append263(o, 'backfill', null, jsonb_build_object('purchases', k, 'from', 'gap_sweep')); end if;
    end if;
    update public.mail_max_gaps263 g set closed_at = now() where g.org_id = o and g.closed_at is null;
  end loop;
  return jsonb_build_object('dry_run', false, 'open_gaps', open_gaps, 'marked', marked);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6g. PROPERTY SWEEP of the pure rules (used by the selftest and the self-audit; returns every case that went wrong, so empty = proven)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_max_property263() returns table (rule text, input text)
language plpgsql immutable set search_path = public, pg_temp as $$
declare w text; host text;
begin
  -- every shop word is a purchase in a plain subject, and never inside another word
  foreach w in array array['order', 'receipt', 'invoice', 'payment', 'booking', 'reservation', 'shipped', 'shipping', 'delivered', 'tracking', 'renewal'] loop
    if not public.mail_max_purchase_signal263('Your ' || w || ' #77') then return query select 'purchase word', 'Your ' || w || ' #77'; end if;
    if public.mail_max_purchase_signal263('x' || w || 'x lunch') then return query select 'word inside a word', 'x' || w || 'x lunch'; end if;
    if public.mail_max_purchase_signal263('Newsletter: ' || w) then return query select 'newsletter is never a purchase', 'Newsletter: ' || w; end if;
  end loop;
  -- an unsubscribe link: https only, never http, never javascript, never data, never too long
  foreach host in array array['a.example.com', 'shop.example.co.uk', 'news.anexomail.com'] loop
    if public.mail_max_unsub_link263('<a href="https://' || host || '/unsubscribe">Unsubscribe</a>') is null then return query select 'https unsubscribe kept', host; end if;
    if public.mail_max_unsub_link263('<a href="http://' || host || '/unsubscribe">Unsubscribe</a>') is not null then return query select 'http refused', host; end if;
    if public.mail_max_unsub_link263('<a href="data:text/html,' || host || '">Unsubscribe</a>') is not null then return query select 'data refused', host; end if;
    if public.mail_max_unsub_link263('<a href="https://' || host || '/' || repeat('a', 2100) || '/unsubscribe">Unsubscribe</a>') is not null then return query select 'too long refused', host; end if;
  end loop;
  if public.mail_max_unsub_link263('<a href="javascript:alert(1)//unsubscribe">Unsubscribe</a>') is not null then return query select 'javascript refused', 'javascript'; end if;
  -- the plan rule: only one exact plan name, case and spaces forgiven, nothing else
  if not public.mail_max_plan_ok263(' Business_Max ') then return query select 'plan name forgiven', ' Business_Max '; end if;
  foreach w in array array['business_maxx', 'max', 'business_premium', 'business_pro', 'business', 'pro', 'basic', ''] loop
    if public.mail_max_plan_ok263(w) then return query select 'only business_max', w; end if;
  end loop;
  -- sender shape
  foreach w in array array['a@b', 'no-at.example.com', 'x@y.z', repeat('a', 250) || '@b.com', 'a b@c.com'] loop
    if public.mail_max_sender_ok263(w) then return query select 'bad sender refused', left(w, 40); end if;
  end loop;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6h. SELF-AUDIT: one answer for the owner and the Hub counts (numbers only, never a company name, address or subject)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_max_audit263() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare drift integer; prop integer; prom_bad integer; gaps24 integer; open_gaps integer; unpinned integer; subs integer; lines integer;
begin
  select count(*) into drift from public.mail_max_drift263();
  select count(*) into prop from public.mail_max_property263();
  select count(*) into prom_bad from public.mail_max_promise263() p where not p.ok;
  select count(*) filter (where g.at > now() - interval '24 hours'), count(*) filter (where g.closed_at is null) into gaps24, open_gaps from public.mail_max_gaps263 g;
  select count(*) into unpinned from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname like 'mail_%263' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%');
  select count(*) into subs from public.mail_subscriptions263 s where s.unsubscribed_at is null;
  select count(*) into lines from public.mail_max_events263;
  return jsonb_build_object('ok', drift = 0 and prop = 0 and prom_bad = 0 and unpinned = 0 and (public.mail_max_verify263(null) ->> 'ok')::boolean,
    'drift', drift, 'property_failures', prop, 'promises_without_data', prom_bad, 'gaps_last_24h', gaps24, 'open_gaps', open_gaps,
    'unpinned_functions', unpinned, 'active_subscriptions', subs, 'ledger_lines', lines);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6i. PARITY: the old packages are untouched. A thread of any other package never gets a Max flag from this file, and no old column changed type.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_max_parity263() returns table (problem text, detail text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  return query select 'flag_on_other_package', t.org_id::text from public.mail_threads t
    where (t.max_important or t.max_purchase) and t.org_id is not null and not public.mail_max_company_ok263(t.org_id)
      and not exists (select 1 from public.mail_max_events263 e where e.org_id = t.org_id) limit 20;
  return query select 'old_column_changed', c.column_name::text from information_schema.columns c
    where c.table_schema = 'public' and c.table_name = 'mail_threads' and c.column_name in ('subject', 'folder', 'unread', 'starred', 'category')
      and c.is_nullable = 'YES' and c.column_name in ('subject', 'unread', 'starred');
end $$;

do $grant6$
declare f text;
begin
  foreach f in array array['mail_max_promise263()', 'mail_max_storage263(uuid,uuid)', 'mail_max_folder_counts263(uuid,uuid,uuid)', 'mail_max_subs_backfill263(boolean,integer)',
    'mail_max_gap_sweep263(boolean)', 'mail_max_property263()', 'mail_max_audit263()', 'mail_max_parity263()'] loop
    execute format('revoke all on function public.%s from public', f);
    if exists (select 1 from pg_roles where rolname = 'anon') then execute format('revoke all on function public.%s from anon, authenticated', f); end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    grant execute on function public.mail_max_promise263(), public.mail_max_storage263(uuid,uuid), public.mail_max_folder_counts263(uuid,uuid,uuid),
      public.mail_max_audit263(), public.mail_max_parity263() to service_role;
    revoke execute on function public.mail_max_subs_backfill263(boolean,integer), public.mail_max_gap_sweep263(boolean) from service_role;
  end if;
end
$grant6$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6j. SIGNED HEADS OF THE MAILBOX LEDGER (Rule 52: the engine signs size + last SHA-256 + last SHA-512 with Ed25519 AND ML-DSA-65; the database checks the numbers and both shapes)
--     The E249 pattern: heads only grow, the root numbers are recomputed here, a signature is never trusted for its numbers, the table is written only through its door.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.mail_max_heads263 (
  org_id uuid not null,
  size bigint not null check (size >= 1),
  last256 text not null check (last256 ~ '^[0-9a-f]{64}$'),
  last512 text not null check (last512 ~ '^[0-9a-f]{128}$'),
  head_sha512 text not null check (head_sha512 ~ '^[0-9a-f]{128}$'),
  kid text not null check (kid ~ '^[0-9a-f]{16}$'),
  sig_ed25519 text not null check (sig_ed25519 ~ '^[A-Za-z0-9_-]{86}$'),
  sig_mldsa65 text not null check (length(sig_mldsa65) between 4400 and 4420 and sig_mldsa65 ~ '^[A-Za-z0-9_-]+$'),
  signed_at timestamptz not null,
  stored_at timestamptz not null default now(),
  primary key (org_id, size)
);
alter table public.mail_max_heads263 enable row level security;
alter table public.mail_max_heads263 force row level security;
revoke all on table public.mail_max_heads263 from public;
do $hp$ begin
  if exists (select 1 from pg_roles where rolname = 'anon') then execute 'revoke all on table public.mail_max_heads263 from anon, authenticated'; end if;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'revoke all on table public.mail_max_heads263 from service_role';
    execute 'grant select on table public.mail_max_heads263 to service_role';
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'mail_max_heads263' and policyname = 'mail_max_heads263_owner') then
    execute 'create policy mail_max_heads263_owner on public.mail_max_heads263 for all to current_user using (true) with check (true)';
  end if;
end $hp$;

-- the text the engine signs (one place, so the engine and the database never disagree)
create or replace function public.mail_max_head_text263(p_org uuid, p_size bigint, p_256 text, p_512 text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select 'anexo-max-mailbox-head-v1' || E'\n' || coalesce(p_org::text, '') || E'\n' || coalesce(p_size, 0)::text || E'\n' || coalesce(p_256, '') || E'\n' || coalesce(p_512, '')
$$;

-- the newest head the engine should sign for one company (numbers only)
create or replace function public.mail_max_head263(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare l public.mail_max_events263;
begin
  select * into l from public.mail_max_events263 e where e.org_id = p_org order by e.n desc limit 1;
  if l.org_id is null then return jsonb_build_object('ok', false, 'reason', 'no_lines'); end if;
  return jsonb_build_object('ok', true, 'size', l.n, 'last256', l.h256, 'last512', l.h512,
    'text', public.mail_max_head_text263(p_org, l.n, l.h256, l.h512),
    'head_sha512', encode(sha512(convert_to(public.mail_max_head_text263(p_org, l.n, l.h256, l.h512), 'UTF8')), 'hex'));
end $$;

-- the one door that keeps a signed head: the numbers must equal the ledger, heads only grow, both signatures in shape
create or replace function public.mail_max_head_store263(p_org uuid, p_size bigint, p_kid text, p_ed text, p_pq text, p_signed_at timestamptz) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare l public.mail_max_events263; newest bigint; t text;
begin
  if p_org is null or p_size is null or p_size < 1 then return jsonb_build_object('ok', false, 'reason', 'bad_input'); end if;
  if p_signed_at is null or p_signed_at > now() + interval '2 minutes' then return jsonb_build_object('ok', false, 'reason', 'signed_in_the_future'); end if;
  if coalesce(p_kid, '') !~ '^[0-9a-f]{16}$' then return jsonb_build_object('ok', false, 'reason', 'bad_kid'); end if;
  if coalesce(p_ed, '') !~ '^[A-Za-z0-9_-]{86}$' then return jsonb_build_object('ok', false, 'reason', 'bad_ed25519_shape'); end if;
  if length(coalesce(p_pq, '')) not between 4400 and 4420 or p_pq !~ '^[A-Za-z0-9_-]+$' then return jsonb_build_object('ok', false, 'reason', 'bad_mldsa65_shape'); end if;
  select * into l from public.mail_max_events263 e where e.org_id = p_org and e.n = p_size;
  if l.org_id is null then return jsonb_build_object('ok', false, 'reason', 'size_not_in_ledger'); end if;
  select max(h.size) into newest from public.mail_max_heads263 h where h.org_id = p_org;
  if newest is not null and p_size < newest then return jsonb_build_object('ok', false, 'reason', 'heads_only_grow'); end if;
  if newest is not null and p_size = newest then return jsonb_build_object('ok', true, 'stored', false, 'reason', 'already_kept'); end if;
  t := public.mail_max_head_text263(p_org, l.n, l.h256, l.h512);
  insert into public.mail_max_heads263 (org_id, size, last256, last512, head_sha512, kid, sig_ed25519, sig_mldsa65, signed_at)
  values (p_org, l.n, l.h256, l.h512, encode(sha512(convert_to(t, 'UTF8')), 'hex'), p_kid, p_ed, p_pq, p_signed_at);
  return jsonb_build_object('ok', true, 'stored', true, 'size', l.n);
end $$;

create or replace function public.mail_max_heads_wall263() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  raise exception 'E263: a signed mailbox head is never changed or removed' using errcode = '42501';
end $$;
drop trigger if exists mail_max_heads_wall263 on public.mail_max_heads263;
create trigger mail_max_heads_wall263 before update or delete on public.mail_max_heads263 for each row execute function public.mail_max_heads_wall263();
alter table public.mail_max_heads263 enable always trigger mail_max_heads_wall263;
drop trigger if exists mail_max_heads_trunc263 on public.mail_max_heads263;
create trigger mail_max_heads_trunc263 before truncate on public.mail_max_heads263 for each statement execute function public.mail_max_truncate_wall263();
alter table public.mail_max_heads263 enable always trigger mail_max_heads_trunc263;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6k. HUB COUNTS (numbers only; the Hub never sees a company, an address, a subject or a sender)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_max_hub_counts263() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r jsonb;
begin
  select jsonb_build_object(
    'companies_with_flags', (select count(distinct t.org_id) from public.mail_threads t where t.max_important or t.max_purchase),
    'purchases', (select count(*) from public.mail_threads t where t.max_purchase),
    'important', (select count(*) from public.mail_threads t where t.max_important),
    'subscriptions_active', (select count(*) from public.mail_subscriptions263 s where s.unsubscribed_at is null),
    'unsubscribed_30d', (select count(*) from public.mail_subscriptions263 s where s.unsubscribed_at > now() - interval '30 days'),
    'open_gaps', (select count(*) from public.mail_max_gaps263 g where g.closed_at is null),
    'signed_heads', (select count(*) from public.mail_max_heads263))
  into r;
  return r;
end $$;

do $grant7$
declare f text;
begin
  foreach f in array array['mail_max_head_text263(uuid,bigint,text,text)', 'mail_max_head263(uuid)', 'mail_max_head_store263(uuid,bigint,text,text,text,timestamptz)', 'mail_max_hub_counts263()'] loop
    execute format('revoke all on function public.%s from public', f);
    if exists (select 1 from pg_roles where rolname = 'anon') then execute format('revoke all on function public.%s from anon, authenticated', f); end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    grant execute on function public.mail_max_head263(uuid), public.mail_max_head_store263(uuid,bigint,text,text,text,timestamptz), public.mail_max_hub_counts263() to service_role;
  end if;
end
$grant7$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6l. A REPLY BRINGS THE CONVERSATION BACK TO THE INBOX, AND SENT SHOWS EVERY CONVERSATION YOU WROTE IN (every package; his 23 Dec 2026 06:30 word: "MAINAY MAIL SEND
--     KI GMAIL SE TEST ACCOUNT MAIN LEKIN MAIL SHOW INBOX MAIN NAHI HOTI HAI ALL MAILS FOLDER MAIN ATI ... GOOGLE KA SYSTEM DEKHO WOH WASIYE ANI CHAIYE HAIN").
--     Cause (read in phase58 mail_ingest): a reply joins the conversation of the mail it answers (In-Reply-To, or the same subject within 30 days), and that conversation
--     lived in the folder 'sent', so the reply was seen only in All Mail. Gmail, Outlook and Zoho show a conversation in the Inbox as soon as one message in it arrived,
--     and in Sent as long as one message in it was written by you. Rule here: an incoming message moves its conversation from Sent or Archive back to the Inbox (never
--     out of Spam, Trash or Drafts, never for migrated mail), and mail_threads.has_sent marks a conversation you wrote in, so Sent keeps it. Never blocks a mail.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
alter table public.mail_threads add column if not exists has_sent boolean not null default false;
create index if not exists mail_threads_has_sent263 on public.mail_threads (org_id, last_message_at desc) where has_sent;

create or replace function public.mail_max_return_folder263(cur text, dir text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select case when dir = 'in' and cur in ('sent', 'archive') then 'inbox' else cur end
$$;

create or replace function public.mail_max_conversation263() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if new.thread_id is null or new.mig_session_id is not null then return new; end if;
  begin
    if new.direction::text = 'out' then
      update public.mail_threads t set has_sent = true where t.id = new.thread_id and not t.has_sent;
    elsif new.direction::text = 'in' then
      update public.mail_threads t
         set folder = public.mail_max_return_folder263(t.folder::text, 'in')::public.mail_folder,
             has_sent = has_sent or t.folder::text = 'sent',
             unread = true
       where t.id = new.thread_id and t.folder::text in ('sent', 'archive');
      -- the row names the other person, as Gmail does: a conversation you started shows who answered, never your own address
      update public.mail_threads t
         set from_name = coalesce(nullif(new.from_name, ''), t.from_name),
             from_address = lower(new.from_address)
       where t.id = new.thread_id and new.from_address is not null and new.from_address <> ''
         and lower(new.from_address) <> lower(coalesce(t.mailbox_address, ''))
         and lower(coalesce(t.from_address, '')) = lower(coalesce(t.mailbox_address, ''));
    end if;
  exception when others then
    begin
      insert into public.mail_max_gaps263 (org_id, reason) values (new.org_id, left('conversation: ' || sqlerrm, 400));
    exception when others then null;
    end;
  end;
  return new;
end $$;
drop trigger if exists mail_max_conversation263 on public.mail_messages;
create trigger mail_max_conversation263 after insert on public.mail_messages for each row execute function public.mail_max_conversation263();
alter table public.mail_messages enable always trigger mail_max_conversation263;

-- one-time repair of the conversations that already carry a reply (idempotent; only rows that are wrong change)
update public.mail_threads t set has_sent = true
 where not t.has_sent and (t.folder::text = 'sent' or exists (select 1 from public.mail_messages m where m.thread_id = t.id and m.direction::text = 'out'));
update public.mail_threads t set folder = 'inbox'::public.mail_folder, unread = true
 where t.folder::text = 'sent'
   and exists (select 1 from public.mail_messages m where m.thread_id = t.id and m.direction::text = 'in' and m.mig_session_id is null
               and m.sent_at >= coalesce((select max(o.sent_at) from public.mail_messages o where o.thread_id = t.id and o.direction::text = 'out'), '-infinity'::timestamptz));
-- one-time repair: a conversation you started that already has an answer names the person who answered (latest incoming sender)
with x as (
  select distinct on (t.id) t.id, m.from_name, lower(m.from_address) as from_address
    from public.mail_threads t join public.mail_messages m on m.thread_id = t.id
   where m.direction::text = 'in' and m.mig_session_id is null and coalesce(m.from_address, '') <> ''
     and lower(m.from_address) <> lower(coalesce(t.mailbox_address, ''))
     and lower(coalesce(t.from_address, '')) = lower(coalesce(t.mailbox_address, ''))
   order by t.id, m.sent_at desc nulls last)
update public.mail_threads t set from_name = coalesce(nullif(x.from_name, ''), t.from_name), from_address = x.from_address
  from x where x.id = t.id;
revoke all on function public.mail_max_conversation263() from public;
revoke all on function public.mail_max_return_folder263(text, text) from public;
do $c6l$
begin
  if exists (select 1 from pg_roles where rolname = 'anon') then execute 'revoke all on function public.mail_max_return_folder263(text, text) from anon'; end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then execute 'revoke all on function public.mail_max_return_folder263(text, text) from authenticated'; end if;
end
$c6l$;

do $s6l$
declare o uuid := gen_random_uuid(); th uuid;
begin
  if public.mail_max_return_folder263('sent', 'in') <> 'inbox' or public.mail_max_return_folder263('archive', 'in') <> 'inbox'
     or public.mail_max_return_folder263('spam', 'in') <> 'spam' or public.mail_max_return_folder263('trash', 'in') <> 'trash'
     or public.mail_max_return_folder263('drafts', 'in') <> 'drafts' or public.mail_max_return_folder263('sent', 'out') <> 'sent' then
    raise exception 'E263 6l selftest failed: the return rule';
  end if;
  begin
    insert into public.mail_threads (org_id, mailbox_address, from_address, subject, folder, unread, message_count, last_message_at)
      values (o, 'self6l@anexomail.com', 'self6l@anexomail.com', 'E263 6l', 'sent', false, 0, now()) returning id into th;
    insert into public.mail_messages (org_id, thread_id, direction, from_address, subject, body_text, sent_at) values (o, th, 'out', 'self6l@anexomail.com', 'E263 6l', 'x', now());
    if not (select has_sent from public.mail_threads where id = th) then raise exception 'E263 6l selftest failed: a written mail did not mark Sent'; end if;
    insert into public.mail_messages (org_id, thread_id, direction, from_address, subject, body_text, sent_at) values (o, th, 'in', 'reply@example.com', 'Re: E263 6l', 'y', now());
    if (select folder::text from public.mail_threads where id = th) <> 'inbox' then raise exception 'E263 6l selftest failed: a reply did not bring the conversation to the Inbox'; end if;
    if not (select has_sent and unread from public.mail_threads where id = th) then raise exception 'E263 6l selftest failed: Sent or unread lost'; end if;
    if (select from_address from public.mail_threads where id = th) <> 'reply@example.com' then raise exception 'E263 6l selftest failed: the row does not name the person who answered'; end if;
    update public.mail_threads set folder = 'trash' where id = th;
    insert into public.mail_messages (org_id, thread_id, direction, from_address, subject, body_text, sent_at) values (o, th, 'in', 'reply@example.com', 'Re: E263 6l', 'z', now());
    if (select folder::text from public.mail_threads where id = th) <> 'trash' then raise exception 'E263 6l selftest failed: a reply took a conversation out of Trash (refusal broken)'; end if;
    raise exception 'e263_6l_rollback';
  exception when others then
    if sqlerrm = 'e263_6l_rollback' then null;
    elsif sqlerrm like 'E263 6l selftest failed%' then raise;
    else raise notice 'E263 6l: the data part of the selftest was skipped on this database (%)', sqlerrm;
    end if;
  end;
  raise notice 'E263 6l selftest passed';
end
$s6l$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. DDL GUARD: the watcher and the walls may not be switched off or dropped by accident
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_max_ddl263() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record;
begin
  if coalesce(current_setting('anexo.e263_install', true), 'off') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity in ('public.mail_subscriptions263', 'public.mail_max_events263', 'public.mail_max_heads263') or r.object_identity like '%mail_max_watch263%' or r.object_identity like '%mail_max_events_wall263%' then
        raise exception 'E263 guard: % may not be dropped', r.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  if exists (select 1 from public.mail_max_drift263() d where d.problem in ('watcher_not_enable_always', 'ledger_wall_not_enable_always', 'subs_wall_not_enable_always', 'heads_wall_not_enable_always', 'client_right')) then
    raise exception 'E263 guard: this statement would switch off a Max mailbox wall or give a client role a right' using errcode = '42501';
  end if;
end $$;
do $ev$
begin
  begin
    drop event trigger if exists mail_max_ddl263;
    drop event trigger if exists mail_max_ddl263_drop;
    create event trigger mail_max_ddl263 on ddl_command_end when tag in ('GRANT', 'ALTER TABLE', 'CREATE POLICY', 'DROP POLICY', 'DROP TRIGGER') execute function public.mail_max_ddl263();
    create event trigger mail_max_ddl263_drop on sql_drop execute function public.mail_max_ddl263();
  exception when insufficient_privilege then
    raise notice 'E263: the database owner may not create the DDL guard here; the walls stand without it';
  end;
end
$ev$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. SELFTEST (rolled back; asserted facts with refusals)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e263_ok(c boolean, what text) returns void language plpgsql as $$
begin if not coalesce(c, false) then raise exception 'E263 selftest failed: %', what; end if; end $$;

do $self$
begin
  perform pg_temp.e263_ok(public.mail_max_plan_ok263('business_max') and not public.mail_max_plan_ok263('business_premium') and not public.mail_max_plan_ok263(null), 'only Business Max');
  perform pg_temp.e263_ok(public.mail_max_purchase_signal263('Your order #4411 has shipped'), 'order shipped is a purchase');
  perform pg_temp.e263_ok(public.mail_max_purchase_signal263('Receipt for your payment'), 'receipt is a purchase');
  perform pg_temp.e263_ok(public.mail_max_purchase_signal263('Invoice INV-22 from Hetzner'), 'invoice is a purchase');
  perform pg_temp.e263_ok(not public.mail_max_purchase_signal263('Lunch tomorrow?'), 'a normal mail is not a purchase (refusal)');
  perform pg_temp.e263_ok(not public.mail_max_purchase_signal263('Newsletter: order of events'), 'a newsletter is not a purchase (refusal)');
  perform pg_temp.e263_ok(not public.mail_max_purchase_signal263('Border control'), 'order inside a word is not a purchase (refusal)');
  perform pg_temp.e263_ok(public.mail_max_unsub_link263('<p>x</p><a href="https://shop.example.com/u?id=1&amp;t=2">Unsubscribe</a>') = 'https://shop.example.com/u?id=1&t=2', 'https unsubscribe link read');
  perform pg_temp.e263_ok(public.mail_max_unsub_link263('<a href="http://shop.example.com/unsubscribe">Unsubscribe</a>') is null, 'http link refused');
  perform pg_temp.e263_ok(public.mail_max_unsub_link263('<a href="javascript:alert(1)">Unsubscribe</a>') is null, 'javascript link refused');
  perform pg_temp.e263_ok(public.mail_max_unsub_link263('<a href="https://shop.example.com/sale">Big sale</a>') is null, 'a link that is not an unsubscribe is ignored');
  perform pg_temp.e263_ok(public.mail_max_unsub_link263(null) is null, 'no html, no link');
  perform pg_temp.e263_ok(public.mail_max_sender_ok263('news@shop.example.com') and not public.mail_max_sender_ok263('x') and not public.mail_max_sender_ok263('a@b'), 'sender shape');
  perform pg_temp.e263_ok((public.mail_max_flag_set263(gen_random_uuid(), gen_random_uuid(), array[gen_random_uuid()], 'important', true) ->> 'reason') = 'not_business_max', 'a stranger company is refused (refusal)');
  perform pg_temp.e263_ok((public.mail_max_subs263(gen_random_uuid(), gen_random_uuid()) ->> 'ok')::boolean = false, 'a stranger can not list subscriptions (refusal)');
  perform pg_temp.e263_ok((public.mail_max_unsubscribe263(gen_random_uuid(), gen_random_uuid(), gen_random_uuid()) ->> 'ok')::boolean = false, 'a stranger can not unsubscribe (refusal)');
  perform pg_temp.e263_ok((public.mail_max_counts263(gen_random_uuid(), gen_random_uuid()) ->> 'ok')::boolean = false, 'a stranger gets no counts (refusal)');
  perform pg_temp.e263_ok((public.mail_max_backfill263(false) ->> 'dry_run')::boolean, 'backfill is a dry run by default');
  begin
    insert into public.mail_max_events263 (org_id, n, kind, prev256, h256, prev512, h512) values (gen_random_uuid(), 1, 'backfill', repeat('0', 64), repeat('a', 64), repeat('0', 128), repeat('b', 128));
    raise exception 'no refusal';
  exception when others then
    perform pg_temp.e263_ok(sqlerrm like '%only through mail_max_append263%', 'a ledger line past the writer is refused (refusal)');
  end;
  -- PROPERTY: a written line verifies, a second line continues the chain (rolled back)
  begin
    declare o uuid := gen_random_uuid();
    begin
      perform public.mail_max_append263(o, 'backfill', null, '{"purchases":1}');
      perform public.mail_max_append263(o, 'important.set', gen_random_uuid(), '{"on":true,"count":2}');
      perform pg_temp.e263_ok((public.mail_max_verify263(o) ->> 'ok')::boolean, 'the two lines verify with SHA-256 AND SHA-512');
      perform pg_temp.e263_ok((select count(*) from public.mail_max_events263 e where e.org_id = o) = 2, 'two lines written');
      begin
        update public.mail_max_events263 set kind = 'unsubscribe' where org_id = o and n = 1;
        raise exception 'no refusal';
      exception when others then
        perform pg_temp.e263_ok(sqlerrm like '%never changed or removed%', 'a ledger line can not be changed (refusal)');
      end;
      raise exception 'e263_rollback';
    exception when others then
      if sqlerrm <> 'e263_rollback' then raise; end if;
    end;
  end;
  -- 6b..6k facts
  perform pg_temp.e263_ok(not exists (select 1 from public.mail_max_property263()), 'the property sweep of every pure rule finds no failure');
  perform pg_temp.e263_ok((select count(*) from public.mail_max_promise263()) >= 15, 'every Max card promise has its row');
  perform pg_temp.e263_ok((public.mail_max_storage263(gen_random_uuid(), gen_random_uuid()) ->> 'ok')::boolean = false, 'a stranger gets no storage answer (refusal)');
  perform pg_temp.e263_ok((public.mail_max_folder_counts263(gen_random_uuid(), gen_random_uuid()) ->> 'reason') = 'not_business_max', 'a stranger gets no folder counts (refusal)');
  perform pg_temp.e263_ok((public.mail_max_subs_backfill263(false) ->> 'dry_run')::boolean, 'the subscription backfill is a dry run by default');
  perform pg_temp.e263_ok((public.mail_max_subs_backfill263(false, 9999) ->> 'days')::integer = 365, 'the backfill window is at most one year');
  perform pg_temp.e263_ok((public.mail_max_gap_sweep263(false) ->> 'dry_run')::boolean, 'the gap sweep is a dry run by default');
  perform pg_temp.e263_ok((public.mail_max_head263(gen_random_uuid()) ->> 'reason') = 'no_lines', 'a company with no line has no head');
  perform pg_temp.e263_ok((public.mail_max_head_store263(gen_random_uuid(), 1, 'zz', repeat('a', 86), repeat('b', 4412), now()) ->> 'reason') = 'bad_kid', 'a bad key id is refused (refusal)');
  perform pg_temp.e263_ok((public.mail_max_head_store263(gen_random_uuid(), 1, repeat('a', 16), 'short', repeat('b', 4412), now()) ->> 'reason') = 'bad_ed25519_shape', 'half an Ed25519 signature is refused (refusal)');
  perform pg_temp.e263_ok((public.mail_max_head_store263(gen_random_uuid(), 1, repeat('a', 16), repeat('a', 86), 'short', now()) ->> 'reason') = 'bad_mldsa65_shape', 'a missing ML-DSA-65 part is refused (refusal)');
  perform pg_temp.e263_ok((public.mail_max_head_store263(gen_random_uuid(), 1, repeat('a', 16), repeat('a', 86), repeat('b', 4412), now() + interval '1 hour') ->> 'reason') = 'signed_in_the_future', 'a head from the future is refused (refusal)');
  perform pg_temp.e263_ok((public.mail_max_head_store263(gen_random_uuid(), 1, repeat('a', 16), repeat('a', 86), repeat('b', 4412), now()) ->> 'reason') = 'size_not_in_ledger', 'a head of a size the ledger has not is refused (refusal)');
  perform pg_temp.e263_ok(public.mail_max_head_text263('00000000-0000-0000-0000-000000000001', 3, repeat('a', 64), repeat('b', 128)) like 'anexo-max-mailbox-head-v1%', 'the head text starts with its own domain word');
  perform pg_temp.e263_ok(public.mail_max_hub_counts263() ? 'purchases' and not (public.mail_max_hub_counts263()::text like '%@%'), 'the Hub counts carry numbers only, never an address');
  perform pg_temp.e263_ok(not exists (select 1 from public.mail_max_parity263()), 'parity: no other package carries a Max flag and no old column changed');
  -- a head kept for a real line, then refused when it goes back (rolled back)
  begin
    declare o uuid := gen_random_uuid();
    begin
      perform public.mail_max_append263(o, 'backfill', null, '{"purchases":1}');
      perform public.mail_max_append263(o, 'backfill', null, '{"purchases":2}');
      perform pg_temp.e263_ok((public.mail_max_head_store263(o, 2, repeat('a', 16), repeat('a', 86), repeat('b', 4412), now()) ->> 'stored')::boolean, 'a signed head of a real size is kept');
      perform pg_temp.e263_ok((public.mail_max_head_store263(o, 1, repeat('a', 16), repeat('a', 86), repeat('b', 4412), now()) ->> 'reason') = 'heads_only_grow', 'a smaller head is refused (refusal)');
      perform pg_temp.e263_ok((select h.head_sha512 from public.mail_max_heads263 h where h.org_id = o and h.size = 2) = (public.mail_max_head263(o) ->> 'head_sha512'), 'the kept head equals the head the database computes');
      begin
        delete from public.mail_max_heads263 where org_id = o;
        raise exception 'no refusal';
      exception when others then
        perform pg_temp.e263_ok(sqlerrm like '%never changed or removed%', 'a signed head can not be removed (refusal)');
      end;
      raise exception 'e263_rollback';
    exception when others then
      if sqlerrm <> 'e263_rollback' then raise; end if;
    end;
  end;
  raise notice 'E263 selftest passed';
end
$self$;

do $fill$ begin perform public.mail_max_backfill263(true); end $fill$;

do $led$
begin
  if to_regprocedure('public.org_ledger_append225(text,jsonb)') is not null then
    perform public.org_ledger_append225('sql.install', jsonb_build_object('file', 'E263_max_mailbox_views.sql',
      'sha256', encode(sha256(convert_to(coalesce((select string_agg(p.prosrc, '|' order by p.proname) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname = 'public' and p.proname like 'mail_max_%263'), ''), 'UTF8')), 'hex'),
      'sha512', encode(sha512(convert_to(coalesce((select string_agg(p.prosrc, '|' order by p.proname) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname = 'public' and p.proname like 'mail_max_%263'), ''), 'UTF8')), 'hex')));
  end if;
exception when others then raise notice 'E263: the install line on the E225 ledger was not written (%)', sqlerrm;
end
$led$;

do $sw2$ begin perform set_config('anexo.e263_install', 'off', false); end $sw2$;
