
-- E297 ONE PERSON, ONE ACCOUNT, AND THE STAMP OF "I AGREE" (awam, every package, phase AW-ONE-ACCOUNT, order row 3c.3d-2)
--   list docs/claude/AW-ONE-ACCOUNT-FEATURE-CHECKLIST-01JAN.md OA-1 to OA-20
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E297.sql
-- HIS WORD 1 Jan 2027 03:15: "FAISLA TUMHRA HOGA AKHRI MUJHE BUS DUAL ACCOUNT SE ROKHNA HAI", "I AGREE WITH PRIVACY POLICIES TERMS ANC CONDITIONS AUR YEH STAMP HOJAYE DATA BASE KE VAULT MAIN SAVE HO JAYE".
-- HIS WORD 1 Jan 2027 03:25: "KI BHI FAKE AACOUNTS BANYE GA USE KI HASHES SIGNATURES KO MATCH KIYA JAYE GA ... YEH ABUSE ROKNA BHI HAI TOH IS KE LOOPHOLES TUM EK ENGINER CHIEF BAN KE FAISLA KERNA HAI".
-- PLAIN FILE (docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md): pasted once, run once. A lock is asked for at most 2 seconds and asked again.
-- SCHEMA-FIRST: read before writing: identity_signals, identity_vault_policy, account_recovery, device_vault, account_integrity, org_invitations, org_members, org_domains, organisations, test_accounts, family_accounts,
--   signup_flows295, org_system_ledger225, auth.users.
-- E-SERIES-READ: E42 (the vault of devices), E66 and E70 (signals and blocks of people), E224 (role in a company), E225 (install line), E233 and E269 (sign-in roads), E295 (card to account), E296 (closed countries; same walls and record).
-- ADVANCE-RESEARCH: [AW-ONE-ACCOUNT] read 1 Jan 2027 and applied here: Fingerprint and cside on many accounts of one person (several signs together, a look-alike browser is a question and never a verdict),
--   OWASP OAT-019 (a door that makes accounts needs a proof that costs something: here a code in a mailbox the person really opens), Ironclad on click agreements (a box he ticks himself, the text beside it, a record of who, when and which version).
-- WHAT WAS WRONG BEFORE THIS FILE:
--   1) the vault stopped only people who were blocked before; everybody else could open one account after the other on the same device and with the same recovery address.
--   2) the recovery address was believed without a proof: a made-up one opened an account.
--   3) a person could sign up with one recovery address and change it to a used one a minute later; and he could write the address of a stranger there without a proof,
--      so that the stranger could never open an account of his own.
--   4) the vault of devices calls a device "suspicious" on its rough shape alone, so the fourth honest person with an ordinary laptop was marked.
--   5) an account made at the sign-in service itself, past our door, could sign in.
--   6) nobody was asked to agree to anything and nothing was kept.
-- Nothing is deleted and no account that exists today is shut: the rule is for accounts made after this file. Idempotent: safe to run twice.

do $sw$ begin
  perform set_config('anexo.e297_install', 'on', false);
  perform set_config('client_min_messages', 'warning', false);
  perform set_config('lock_timeout', '2s', false);
  perform set_config('statement_timeout', '15min', false);
end $sw$;

create or replace function pg_temp.e297_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 30 then
        raise exception 'E297 step refused: % -- because: % (sqlstate %)', left(p, 160), sqlerrm, sqlstate using errcode = sqlstate;
      end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$;

do $pre$ declare t text; begin
  if to_regclass('public.closed_countries296') is null then raise exception 'E297 comes after E296: E296 is not installed yet; nothing was changed'; end if;
  foreach t in array array['public.identity_signals', 'public.account_recovery', 'public.device_vault', 'public.org_invitations', 'public.org_domains', 'public.test_accounts', 'public.family_accounts', 'public.signup_flows295', 'public.org_system_ledger225', 'auth.users'] loop
    if to_regclass(t) is null then raise exception 'E297: the table % is not in this database; nothing was changed', t; end if;
  end loop;
end $pre$;

-- 1) TABLES -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.one_policy297 (
  id int primary key check (id = 1),
  since timestamptz not null,
  enforce boolean not null,
  proof boolean not null
);
alter table public.one_policy297 enable row level security;
-- a code on its way to a recovery address; the address stands here only as the keyed hash of the vault, the code only as a hash
create table if not exists public.one_codes297 (
  addr bytea primary key check (octet_length(addr) = 32),
  code_h text not null check (code_h ~ '^[0-9a-f]{64}$'),
  until timestamptz not null,
  wrong int not null default 0 check (wrong between 0 and 5),
  sends int not null default 1 check (sends between 1 and 4),
  window_at timestamptz not null
);
alter table public.one_codes297 enable row level security;
-- a sign-up that passed the rule and is being made now: two in the same moment can not both pass
create table if not exists public.one_claims297 (
  id uuid primary key,
  recovery bytea not null check (octet_length(recovery) = 32),
  device bytea check (device is null or octet_length(device) = 32),
  mail256 text not null check (mail256 ~ '^[0-9a-f]{64}$'),
  invite uuid,
  docs jsonb not null,
  alike boolean not null default false,
  at timestamptz not null,
  until timestamptz not null,
  user_id uuid,
  done_at timestamptz,
  check ((user_id is null) = (done_at is null))
);
create index if not exists one_claims297_device on public.one_claims297 (device);
create index if not exists one_claims297_recovery on public.one_claims297 (recovery);
create index if not exists one_claims297_mail on public.one_claims297 (mail256);
create unique index if not exists one_claims297_invite on public.one_claims297 (invite) where done_at is not null;
alter table public.one_claims297 enable row level security;
-- how often the rule said no: numbers only
create table if not exists public.one_refusals297 (
  day date not null,
  reason text not null check (reason in ('recovery_in_use', 'device_in_use', 'another_signup_is_running', 'wrong_code', 'other_road', 'too_many_codes')),
  n bigint not null check (n > 0),
  primary key (day, reason)
);
alter table public.one_refusals297 enable row level security;
-- every version of every text a person can agree to, whole; it can only grow
create table if not exists public.agree_docs297 (
  seq int primary key check (seq > 0),
  doc text not null check (doc in ('terms', 'privacy')),
  version text not null check (version ~ '^20[0-9]{2}-[01][0-9]-[0-3][0-9](\.[1-9])?$'),
  body text not null check (char_length(body) between 400 and 60000),
  sha256 text not null check (sha256 = encode(sha256(convert_to(body, 'UTF8')), 'hex')),
  sha512 text not null check (sha512 = encode(sha512(convert_to(body, 'UTF8')), 'hex')),
  at timestamptz not null,
  prev256 text not null,
  h256 text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512 text not null,
  h512 text not null check (h512 ~ '^[0-9a-f]{128}$'),
  unique (doc, version)
);
alter table public.agree_docs297 enable row level security;
-- the stamps: who (only a number of the account or of the visit), when, and the hash of the very text he saw
create table if not exists public.agree_stamps297 (
  seq bigint primary key check (seq > 0),
  place text not null check (place in ('workspace', 'signup')),
  subject uuid not null,
  docs jsonb not null,
  at timestamptz not null,
  prev256 text not null,
  h256 text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512 text not null,
  h512 text not null check (h512 ~ '^[0-9a-f]{128}$'),
  unique (place, subject, docs)
);
alter table public.agree_stamps297 enable row level security;
create index if not exists account_recovery_canon297 on public.account_recovery (public.identity_canon_email(email));

create or replace function public.one_tables297() returns text[] language sql immutable set search_path = pg_catalog as $$ select array['one_policy297', 'one_codes297', 'one_claims297', 'one_refusals297', 'agree_docs297', 'agree_stamps297'] $$;
create or replace function public.one_doors297() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['one_ask297', 'one_code_new297', 'one_move297', 'one_done297', 'one_free297', 'one_known297', 'one_day297', 'agree_now297', 'agree_visit297', 'agree_visit_ok297'] $$;

-- 2) WALLS OF THE RECORDS --------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.agree_once_wall297() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if tg_op = 'INSERT' and coalesce(current_setting('anexo.e297_door', true), '') = 'on' then return new; end if;
  raise exception 'E297: % is written once, through its own door, and never changed', tg_table_name using errcode = 'P0E97';
end $$;
-- the working tables change only through the doors too
create or replace function public.one_door_wall297() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if coalesce(current_setting('anexo.e297_door', true), '') = 'on' then return case when tg_op = 'DELETE' then old else new end; end if;
  raise exception 'E297: % changes only through its own door', tg_table_name using errcode = 'P0E97';
end $$;
create or replace function public.one_empty_wall297() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin raise exception 'E297: % is never emptied', tg_table_name using errcode = 'P0E97'; end $$;

do $w$ declare t text; fn text; begin
  foreach t in array public.one_tables297() loop
    perform pg_temp.e297_ddl(format('alter table public.%I force row level security', t));
    if not exists (select 1 from pg_policy where polrelid = to_regclass('public.' || t) and polname = 'deny297') then
      perform pg_temp.e297_ddl(format('create policy deny297 on public.%I as restrictive for all to public using (false) with check (false)', t)); end if;
    fn := case when t like 'agree%' then 'agree_once_wall297' else 'one_door_wall297' end;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'once297') then
      perform pg_temp.e297_ddl(format('create trigger once297 before insert or update or delete on public.%I for each row execute function public.%I()', t, fn)); end if;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'empty297') then
      perform pg_temp.e297_ddl(format('create trigger empty297 before truncate on public.%I for each statement execute function public.one_empty_wall297()', t)); end if;
    if exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname in ('once297', 'empty297') and tgenabled <> 'A') then
      perform pg_temp.e297_ddl(format('alter table public.%I enable always trigger once297, enable always trigger empty297', t)); end if;
  end loop;
end $w$;

-- 3) THE TEXTS AND THEIR ONE DOOR ------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.agree_doc_line297(d public.agree_docs297) returns text language sql immutable set search_path = pg_catalog as $$
  select concat_ws(E'\x1f', d.seq, d.doc, d.version, d.sha256, d.sha512, to_char(d.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')) $$;
create or replace function public.agree_publish297(p_doc text, p_version text, p_body text, p_dry boolean default true) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare d public.agree_docs297; l public.agree_docs297; old text := coalesce(current_setting('anexo.e297_door', true), '');
begin
  p_body := replace(replace(p_body, E'\r\n', E'\n'), E'\r', E'\n'); -- the database editor in a browser keeps other line ends; the text is the same text
  perform pg_advisory_xact_lock(hashtextextended('agree_docs297', 0));
  select * into l from public.agree_docs297 where doc = p_doc and version = p_version;
  if found then
    if l.body = p_body then return jsonb_build_object('ok', true, 'already', true, 'sha256', l.sha256); end if;
    raise exception 'E297: version % of % is on record with other words; a new text needs a new version', p_version, p_doc using errcode = 'P0E97';
  end if;
  if exists (select 1 from public.agree_docs297 where doc = p_doc and version > p_version) then raise exception 'E297: a newer version of % is on record', p_doc using errcode = 'P0E97'; end if;
  if p_dry then return jsonb_build_object('ok', true, 'dry_run', true, 'doc', p_doc, 'version', p_version, 'letters', char_length(p_body)); end if;
  select * into l from public.agree_docs297 order by seq desc limit 1;
  d.seq := coalesce(l.seq, 0) + 1; d.doc := p_doc; d.version := p_version; d.body := p_body; d.at := clock_timestamp();
  d.sha256 := encode(sha256(convert_to(p_body, 'UTF8')), 'hex'); d.sha512 := encode(sha512(convert_to(p_body, 'UTF8')), 'hex');
  d.prev256 := coalesce(l.h256, repeat('0', 64)); d.prev512 := coalesce(l.h512, repeat('0', 128));
  d.h256 := encode(sha256(convert_to(d.prev256 || E'\n' || public.agree_doc_line297(d), 'UTF8')), 'hex');
  d.h512 := encode(sha512(convert_to(d.prev512 || E'\n' || public.agree_doc_line297(d), 'UTF8')), 'hex');
  perform set_config('anexo.e297_door', 'on', true);
  insert into public.agree_docs297 select d.*;
  perform set_config('anexo.e297_door', old, true);
  perform public.org_ledger_append225('oneaccount.text', p_doc, jsonb_build_object('version', p_version, 'sha256', d.sha256, 'sha512', d.sha512, 'head', d.h256));
  return jsonb_build_object('ok', true, 'seq', d.seq, 'sha256', d.sha256);
end $$;
-- the version that counts today, for the signed answer of the engine
create or replace function public.agree_now297() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select coalesce(jsonb_object_agg(z.doc, jsonb_build_object('version', z.version, 'sha256', z.sha256, 'sha512', z.sha512)), '{}')
  from (select distinct on (doc) doc, version, sha256, sha512 from public.agree_docs297 order by doc, seq desc) z $$;
-- what the browser says he saw against the text on record: the hash decides, not the word "yes"
create or replace function public.agree_seen297(p jsonb) returns text language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.agree_now297(); k text;
begin
  if c = '{}'::jsonb then return 'policy_changed'; end if;
  if jsonb_typeof(p) is distinct from 'object' then return 'please_agree'; end if;
  for k in select jsonb_object_keys(c) loop
    if coalesce(p #>> array[k, 'sha256'], '') = '' then return 'please_agree'; end if;
    if (p #>> array[k, 'sha256']) is distinct from (c #>> array[k, 'sha256']) or (p #>> array[k, 'version']) is distinct from (c #>> array[k, 'version']) then return 'policy_changed'; end if;
  end loop;
  return 'ok';
end $$;

-- 4) THE STAMP -------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.agree_line297(s public.agree_stamps297) returns text language sql immutable set search_path = pg_catalog as $$
  select concat_ws(E'\x1f', s.seq, s.place, s.subject, s.docs::text, to_char(s.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')) $$;
create or replace function public.agree_stamp297(p_place text, p_subject uuid) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare s public.agree_stamps297; l public.agree_stamps297; d jsonb := public.agree_now297(); old text := coalesce(current_setting('anexo.e297_door', true), '');
begin
  perform pg_advisory_xact_lock(hashtextextended('agree_stamps297', 0));
  select * into l from public.agree_stamps297 where place = p_place and subject = p_subject and docs = d;
  if found then return jsonb_build_object('ok', true, 'already', true, 'seq', l.seq, 'at', l.at); end if;
  select * into l from public.agree_stamps297 order by seq desc limit 1;
  s.seq := coalesce(l.seq, 0) + 1; s.place := p_place; s.subject := p_subject; s.docs := d; s.at := clock_timestamp();
  s.prev256 := coalesce(l.h256, repeat('0', 64)); s.prev512 := coalesce(l.h512, repeat('0', 128));
  s.h256 := encode(sha256(convert_to(s.prev256 || E'\n' || public.agree_line297(s), 'UTF8')), 'hex');
  s.h512 := encode(sha512(convert_to(s.prev512 || E'\n' || public.agree_line297(s), 'UTF8')), 'hex');
  perform set_config('anexo.e297_door', 'on', true);
  insert into public.agree_stamps297 select s.*;
  perform set_config('anexo.e297_door', old, true);
  return jsonb_build_object('ok', true, 'seq', s.seq, 'at', s.at, 'h256', s.h256);
end $$;
-- both chains in both hashes; not a part of the drift list, because the guard asks that one on every change of the database and these records grow
create or replace function public.agree_verify297() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', a.bad is null and b.bad is null, 'texts', a.n, 'stamps', b.n, 'broken_text', a.bad, 'broken_stamp', b.bad) from
    (select count(*) n, min(z.seq) filter (where z.bad) bad from (select c.seq, c.seq <> row_number() over w or c.prev256 <> coalesce(lag(c.h256) over w, repeat('0', 64)) or c.prev512 <> coalesce(lag(c.h512) over w, repeat('0', 128))
        or c.sha256 <> encode(sha256(convert_to(c.body, 'UTF8')), 'hex') or c.h256 <> encode(sha256(convert_to(c.prev256 || E'\n' || public.agree_doc_line297(c), 'UTF8')), 'hex')
        or c.h512 <> encode(sha512(convert_to(c.prev512 || E'\n' || public.agree_doc_line297(c), 'UTF8')), 'hex') bad from public.agree_docs297 c window w as (order by c.seq)) z) a,
    (select count(*) n, min(z.seq) filter (where z.bad) bad from (select c.seq, c.seq <> row_number() over w or c.prev256 <> coalesce(lag(c.h256) over w, repeat('0', 64)) or c.prev512 <> coalesce(lag(c.h512) over w, repeat('0', 128))
        or c.h256 <> encode(sha256(convert_to(c.prev256 || E'\n' || public.agree_line297(c), 'UTF8')), 'hex')
        or c.h512 <> encode(sha512(convert_to(c.prev512 || E'\n' || public.agree_line297(c), 'UTF8')), 'hex') bad from public.agree_stamps297 c window w as (order by c.seq)) z) b $$;
-- Create your workspace: the visit is known by the two hashes of its key (E295)
create or replace function public.agree_visit297(k256 text, p_docs jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare f uuid; w text := public.agree_seen297(p_docs);
begin
  if w <> 'ok' then return jsonb_build_object('ok', false, 'error', w); end if;
  select id into f from public.signup_flows295 where key256 = k256;
  if f is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  return public.agree_stamp297('workspace', f);
end $$;
create or replace function public.agree_visit_ok297(k256 text) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$
  select exists (select 1 from public.signup_flows295 f join public.agree_stamps297 s on s.place = 'workspace' and s.subject = f.id where f.key256 = k256 and s.docs = public.agree_now297()) $$;

-- 5) THE RULE: ONE PERSON, ONE ACCOUNT ---------------------------------------------------------------------------------------------------------------------------------------------
-- his own test accounts, his family and he himself stand outside the rule, and an account of theirs never blocks a customer
create or replace function public.one_exempt297(p_mail text) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$
  select exists (select 1 from public.test_accounts t where lower(t.email) = lower(p_mail)) or exists (select 1 from public.family_accounts t where lower(t.email) = lower(p_mail)) $$;
create or replace function public.one_exempt_user297(p_user uuid) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$
  select coalesce(public.identity_is_founder(p_user), false) or coalesce((select public.one_exempt297(u.email::text) from auth.users u where u.id = p_user), false) $$;
create or replace function public.one_count297(p_reason text) returns void language plpgsql security definer set search_path = pg_catalog, public as $$
declare old text := coalesce(current_setting('anexo.e297_door', true), '');
begin
  perform set_config('anexo.e297_door', 'on', true);
  insert into public.one_refusals297 as r (day, reason, n) values ((now() at time zone 'UTC')::date, p_reason, 1) on conflict (day, reason) do update set n = r.n + 1;
  perform set_config('anexo.e297_door', old, true);
end $$;
create or replace function public.one_no297(p_reason text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if p_reason in ('recovery_in_use', 'device_in_use', 'another_signup_is_running', 'wrong_code', 'other_road', 'too_many_codes') then perform public.one_count297(p_reason); end if;
  return jsonb_build_object('ok', false, 'error', p_reason);
end $$;
-- the accounts that carry this keyed hash; a sign-up of the last days counts too, even when the vault has not written it yet
create or replace function public.one_owners297(p_kind text, p_hmac bytea) returns setof uuid language sql stable security definer set search_path = pg_catalog, public as $$
  select z.a from (select s.account_id a from public.identity_signals s where s.kind = p_kind and s.hmac = p_hmac
    union select c.user_id from public.one_claims297 c join auth.users u on u.id = c.user_id where c.done_at is not null and case p_kind when 'device_key' then c.device = p_hmac when 'recovery' then c.recovery = p_hmac else false end) z
  where not public.one_exempt_user297(z.a) $$;
-- an invitation of a company whose internet name is verified lifts the rule of the device once, for one person; the recovery address stays one for each account
create or replace function public.one_invite297(p_token uuid) returns uuid language sql stable security definer set search_path = pg_catalog, public as $$
  select i.id from public.org_invitations i join public.organisations o on o.id = i.org_id
  where i.token = p_token and i.status = 'pending' and i.expires_at > now() and o.deleted_at is null
    and (o.domain_verified_at is not null or exists (select 1 from public.org_domains d where d.org_id = o.id and d.status = 'verified'))
    and public.org_role224(i.org_id, i.invited_by) in ('owner', 'admin') and not exists (select 1 from public.one_claims297 c where c.invite = i.id and c.done_at is not null) $$;
-- the same browser with the same machine on the same network as one other account: a question for a person, never a refusal
create or replace function public.one_alike297(p_signals jsonb) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$
  select exists (select 1 from public.identity_parse_signals(p_signals) p join public.identity_signals s on s.kind = p.kind and s.hmac = p.hmac
    where (public.identity_kind_fp(p.kind) or p.kind = 'network') and not public.one_exempt_user297(s.account_id)
    group by s.account_id having count(distinct p.kind) filter (where public.identity_kind_fp(p.kind)) >= 3 and bool_or(p.kind = 'network')) $$;

-- a new code for a recovery address: at most four in an hour for one address
create or replace function public.one_code_new297(p_addr text, p_code_h text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare a bytea; r public.one_codes297; old text := coalesce(current_setting('anexo.e297_door', true), '');
begin
  if coalesce(p_addr, '') !~ '^[0-9a-f]{64}$' or coalesce(p_code_h, '') !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'error', 'wrong_form'); end if;
  a := decode(p_addr, 'hex');
  perform pg_advisory_xact_lock(hashtextextended('one_code' || p_addr, 0));
  select * into r from public.one_codes297 where addr = a;
  if found and r.window_at > now() - interval '1 hour' and r.sends >= 4 then return public.one_no297('too_many_codes'); end if;
  perform set_config('anexo.e297_door', 'on', true);
  insert into public.one_codes297 as c (addr, code_h, until, wrong, sends, window_at) values (a, p_code_h, now() + interval '15 minutes', 0, 1, now())
  on conflict (addr) do update set code_h = excluded.code_h, until = excluded.until, wrong = 0,
    sends = case when c.window_at > now() - interval '1 hour' then c.sends + 1 else 1 end, window_at = case when c.window_at > now() - interval '1 hour' then c.window_at else now() end;
  perform set_config('anexo.e297_door', old, true);
  return jsonb_build_object('ok', true, 'minutes', 15);
end $$;

-- p: signals (keyed hashes), mail, recovery, code_h (or nothing), invite (or nothing), docs (what he saw)
create or replace function public.one_ask297(p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare pol public.one_policy297; w text; rec bytea; dev bytea; m text := lower(btrim(coalesce(p ->> 'mail', ''))); m256 text; inv uuid; c public.one_codes297; q public.one_claims297; id uuid := gen_random_uuid(); k text;
  old text := coalesce(current_setting('anexo.e297_door', true), ''); ex boolean;
begin
  if position('@' in m) < 2 then return public.one_no297('wrong_form'); end if;
  w := public.agree_seen297(p -> 'docs');
  if w <> 'ok' then return public.one_no297(w); end if;
  select * into pol from public.one_policy297 where one_policy297.id = 1;
  m256 := encode(sha256(convert_to(m, 'UTF8')), 'hex');
  ex := public.one_exempt297(m);
  if ex or not pol.enforce then
    perform set_config('anexo.e297_door', 'on', true);
    insert into public.one_claims297 (id, recovery, device, mail256, docs, at, until) values (id, sha256(convert_to('exempt' || id::text, 'UTF8')), null, m256, p -> 'docs', now(), now() + interval '5 minutes');
    perform set_config('anexo.e297_door', old, true);
    return jsonb_build_object('ok', true, 'claim', id, 'exempt', ex);
  end if;
  select s.hmac into rec from public.identity_parse_signals(p -> 'signals') s where s.kind = 'recovery' limit 1;
  select s.hmac into dev from public.identity_parse_signals(p -> 'signals') s where s.kind = 'device_key' limit 1;
  if rec is null then return public.one_no297('wrong_form'); end if;
  if coalesce(p ->> 'invite', '') ~ '^[0-9a-fA-F-]{36}$' then inv := public.one_invite297((p ->> 'invite')::uuid); end if;
  -- one line for each address and for each device: two sign-ups of the same moment stand behind each other
  for k in select x from unnest(array['r' || encode(rec, 'hex'), 'd' || encode(dev, 'hex')]) x where x is not null order by 1 loop perform pg_advisory_xact_lock(hashtextextended('one297' || k, 0)); end loop;
  if dev is not null and inv is null and exists (select 1 from public.one_owners297('device_key', dev)) then return public.one_no297('device_in_use'); end if;
  if pol.proof then
    if coalesce(p ->> 'code_h', '') = '' then return jsonb_build_object('ok', false, 'error', 'code_needed'); end if;
    select * into c from public.one_codes297 where addr = rec for update;
    if not found or c.until < now() or c.wrong >= 5 then return jsonb_build_object('ok', false, 'error', 'code_is_over'); end if;
    if c.code_h <> p ->> 'code_h' then
      perform set_config('anexo.e297_door', 'on', true);
      update public.one_codes297 set wrong = wrong + 1 where addr = rec;
      perform set_config('anexo.e297_door', old, true);
      return public.one_no297('wrong_code');
    end if;
  end if;
  -- only now, after he proved that the address is his, is he told that it has an account: a stranger can not find out who is a customer
  if exists (select 1 from public.one_owners297('recovery', rec)) or exists (select 1 from public.account_recovery r where public.identity_canon_email(r.email) = public.identity_canon_email(p ->> 'recovery') and not public.one_exempt_user297(r.user_id)) then
    return public.one_no297('recovery_in_use'); end if;
  select * into q from public.one_claims297 z where z.done_at is null and z.until > now() and z.mail256 <> m256 and (z.recovery = rec or (inv is null and z.device = dev)) limit 1;
  if found then return public.one_no297('another_signup_is_running'); end if;
  perform set_config('anexo.e297_door', 'on', true);
  delete from public.one_claims297 z where z.done_at is null and z.mail256 = m256 and z.recovery = rec;
  insert into public.one_claims297 (id, recovery, device, mail256, invite, docs, alike, at, until) values (id, rec, dev, m256, inv, p -> 'docs', inv is null and public.one_alike297(p -> 'signals'), now(), now() + interval '5 minutes');
  perform set_config('anexo.e297_door', old, true);
  return jsonb_build_object('ok', true, 'claim', id, 'invited', inv is not null);
end $$;
-- the account exists: the claim becomes his, his agreement is stamped, and the vault of devices is put right
create or replace function public.one_done297(p_claim uuid, p_user uuid) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare q public.one_claims297; s jsonb; n int; old text := coalesce(current_setting('anexo.e297_door', true), '');
begin
  select * into q from public.one_claims297 where id = p_claim for update;
  if not found or not exists (select 1 from auth.users u where u.id = p_user and encode(sha256(convert_to(lower(u.email::text), 'UTF8')), 'hex') = q.mail256) then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if q.done_at is not null and q.user_id <> p_user then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if q.done_at is null then
    perform set_config('anexo.e297_door', 'on', true);
    -- the same invitation in two hands: the second one keeps his account and loses the exception of the device, a person looks
    if q.invite is not null and exists (select 1 from public.one_claims297 z where z.invite = q.invite and z.done_at is not null) then q.invite := null; q.alike := true; end if;
    update public.one_claims297 set user_id = p_user, done_at = now(), invite = q.invite, alike = q.alike where id = p_claim;
    delete from public.one_codes297 where addr = q.recovery;
    perform set_config('anexo.e297_door', old, true);
  end if;
  s := public.agree_stamp297('signup', p_user);
  if q.device is not null then
    select count(distinct z.a) into n from (select public.one_owners297('device_key', q.device) a) z;
    -- a rough shape (browser, screen, clock) is shared by thousands; only the device key says that it is the same device. A person invited by a verified company is never marked.
    if n < 3 or q.invite is not null then update public.device_vault set state = 'pending', reasons = '[]'::jsonb where user_id = p_user and state = 'suspicious'; end if;
  end if;
  if q.alike then perform public.identity_flag_suspicious(p_user, 'looks like another account'); end if;
  return jsonb_build_object('ok', true, 'stamp', s -> 'seq', 'marked', q.alike);
end $$;
-- an account changes its recovery address: the same code proves that he can open it, and only then is he told whether it belongs to somebody
create or replace function public.one_move297(p_user uuid, p_addr text, p_recovery text, p_code_h text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c public.one_codes297; rec bytea; old text := coalesce(current_setting('anexo.e297_door', true), '');
begin
  if p_user is null or coalesce(p_addr, '') !~ '^[0-9a-f]{64}$' or public.identity_canon_email(p_recovery) is null then return public.one_no297('wrong_form'); end if;
  if not coalesce((select enforce and proof from public.one_policy297 where id = 1), true) then return jsonb_build_object('ok', true); end if;
  if coalesce(p_code_h, '') = '' then return jsonb_build_object('ok', false, 'error', 'code_needed'); end if;
  rec := decode(p_addr, 'hex');
  perform pg_advisory_xact_lock(hashtextextended('one297r' || p_addr, 0));
  select * into c from public.one_codes297 where addr = rec for update;
  if not found or c.until < now() or c.wrong >= 5 then return jsonb_build_object('ok', false, 'error', 'code_is_over'); end if;
  if c.code_h <> p_code_h then
    perform set_config('anexo.e297_door', 'on', true);
    update public.one_codes297 set wrong = wrong + 1 where addr = rec;
    perform set_config('anexo.e297_door', old, true);
    return public.one_no297('wrong_code');
  end if;
  if not public.one_exempt_user297(p_user) and (exists (select 1 from public.one_owners297('recovery', rec) z where z <> p_user) or exists (select 1 from public.one_claims297 z where z.done_at is null and z.until > now() and z.recovery = rec)
      or exists (select 1 from public.account_recovery r where public.identity_canon_email(r.email) = public.identity_canon_email(p_recovery) and r.user_id <> p_user and not public.one_exempt_user297(r.user_id))) then
    return public.one_no297('recovery_in_use'); end if;
  -- the address is his from now on, also after he changes it again
  insert into public.identity_signals (account_id, kind, hmac, key_id, retain_until) values (p_user, 'recovery', rec, coalesce((select key_id from public.identity_vault_policy where id = 1), 1), null) on conflict (account_id, kind, hmac) do nothing;
  perform set_config('anexo.e297_door', 'on', true);
  delete from public.one_codes297 where addr = rec;
  perform set_config('anexo.e297_door', old, true);
  return jsonb_build_object('ok', true);
end $$;
create or replace function public.one_free297(p_claim uuid) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare old text := coalesce(current_setting('anexo.e297_door', true), '');
begin
  perform set_config('anexo.e297_door', 'on', true);
  delete from public.one_claims297 where id = p_claim and done_at is null;
  perform set_config('anexo.e297_door', old, true);
  return jsonb_build_object('ok', true);
end $$;
-- at every sign-in: did this account come in through our door? An account from before this file did; one made past the door did not.
create or replace function public.one_known297(p_user uuid) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare pol public.one_policy297; u record; q uuid;
begin
  select * into pol from public.one_policy297 where id = 1;
  select a.created_at, lower(a.email::text) mail into u from auth.users a where a.id = p_user;
  if not found then return public.one_no297('other_road'); end if;
  if u.created_at < pol.since or not pol.enforce or exists (select 1 from public.agree_stamps297 where place = 'signup' and subject = p_user) or public.one_exempt_user297(p_user) then return jsonb_build_object('ok', true); end if;
  -- the last step of a sign-up was lost on its way: it is finished now
  select z.id into q from public.one_claims297 z where z.done_at is null and z.mail256 = encode(sha256(convert_to(u.mail, 'UTF8')), 'hex') and u.created_at between z.at - interval '1 minute' and z.until + interval '1 minute' order by z.at desc limit 1;
  if q is not null and (public.one_done297(q, p_user) ->> 'ok')::boolean then return jsonb_build_object('ok', true, 'healed', true); end if;
  -- our sign-up never makes an account without a recovery address, and nobody but our engine can write one: an account that has one came through our door
  -- (a customer who signed up between this file and the new engine is never shut out by it)
  if exists (select 1 from public.account_recovery r where r.user_id = p_user) then return jsonb_build_object('ok', true, 'stamp', false); end if;
  return public.one_no297('other_road');
end $$;
-- three or more companies made within 24 hours by one person or from one device: a person looks. Nothing is refused, and a fault here never stops a company.
create or replace function public.one_spaces297() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare n int;
begin
  begin
    if new.owner_id is null or public.one_exempt_user297(new.owner_id) then return null; end if;
    select count(distinct o.id) into n from public.organisations o where o.created_at > now() - interval '24 hours' and (o.owner_id = new.owner_id
      or o.owner_id in (select b.account_id from public.identity_signals a join public.identity_signals b on b.kind = a.kind and b.hmac = a.hmac where a.kind = 'device_key' and a.account_id = new.owner_id));
    if n >= 3 and not exists (select 1 from public.organisations o where o.owner_id = new.owner_id and (o.domain_verified_at is not null or exists (select 1 from public.org_domains d where d.org_id = o.id and d.status = 'verified'))) then
      perform public.identity_flag_suspicious(new.owner_id, 'three companies in one day');
    end if;
  exception when others then raise warning 'E297: the count of new companies did not run (%)', sqlstate;
  end;
  return null;
end $$;

-- 6) THE WALL OF THE RECOVERY ADDRESS: whatever door writes it, one address belongs to one account ------------------------------------------------------------------------------------
create or replace function public.one_recovery_wall297() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare c text := public.identity_canon_email(new.email);
begin
  if c is null or (tg_op = 'UPDATE' and new.user_id = old.user_id and c is not distinct from public.identity_canon_email(old.email)) then return new; end if;
  if not coalesce((select enforce from public.one_policy297 where id = 1), true) or public.one_exempt_user297(new.user_id) then return new; end if;
  perform pg_advisory_xact_lock(hashtextextended('one_recovery' || c, 0));
  if exists (select 1 from public.account_recovery r where public.identity_canon_email(r.email) = c and r.user_id <> new.user_id and not public.one_exempt_user297(r.user_id)) then
    raise exception 'recovery_in_use' using errcode = 'P0E97'; end if;
  return new;
end $$;

-- 7) NUMBERS, DRIFT, DAY, GUARD --------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.one_drift297() returns table (what text) language sql stable security definer set search_path = pg_catalog, public as $$
  select t || ': the table is missing' from unnest(public.one_tables297()) t where to_regclass('public.' || t) is null
  union all select t || ': the row wall is not forced' from unnest(public.one_tables297()) t join pg_class c on c.oid = to_regclass('public.' || t) where not (c.relrowsecurity and c.relforcerowsecurity)
  union all select t || ': the deny rule is missing' from unnest(public.one_tables297()) t where not exists (select 1 from pg_policy p where p.polrelid = to_regclass('public.' || t) and p.polname = 'deny297' and not p.polpermissive)
  union all select t || ': the wall ' || w || ' is off' from unnest(public.one_tables297()) t cross join unnest(array['empty297', 'once297']) w where not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = w and g.tgenabled = 'A')
  union all select 'account_recovery: the wall of the one address is off' where not exists (select 1 from pg_trigger g where g.tgrelid = 'public.account_recovery'::regclass and g.tgname = 'aa_one297' and g.tgenabled = 'A' and g.tgfoid = 'public.one_recovery_wall297()'::regprocedure)
  union all select 'organisations: nobody counts new companies' where not exists (select 1 from pg_trigger g where g.tgrelid = 'public.organisations'::regclass and g.tgname = 'zz_spaces297' and g.tgenabled = 'A')
  union all select 'one_policy297: the rule has no line, so it has no wall' where not exists (select 1 from public.one_policy297 where id = 1)
  union all select d || ': there is no text on record, so it is a wall for everybody' from unnest(array['terms', 'privacy']) d where not exists (select 1 from public.agree_docs297 x where x.doc = d)
  union all select g.table_name || ': ' || g.grantee || ' has ' || g.privilege_type from information_schema.role_table_grants g where g.table_schema = 'public' and g.table_name = any (public.one_tables297()) and g.grantee in ('PUBLIC', 'anon', 'authenticated', 'service_role')
  union all select p.proname || ': ' || r.rolname || ' may run it' from pg_proc p cross join pg_roles r where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(one|agree)_[a-z_]*297$' and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'EXECUTE')
  union all select p.proname || ': service_role may run it' from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(one|agree)_[a-z_]*297$' and not (p.proname = any (public.one_doors297())) and exists (select 1 from pg_roles where rolname = 'service_role') and has_function_privilege('service_role', p.oid, 'EXECUTE')
  union all select p.proname || ': the search path is open' from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(one|agree)_[a-z_]*297$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) x where x like 'search_path=%')
  union all select d || ': the door is missing' from unnest(public.one_doors297()) d where not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = d) $$;
-- numbers for him, never a name
create or replace function public.one_census297() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('since', p.since, 'enforce', p.enforce, 'proof', p.proof, 'texts', public.agree_now297(), 'stamps', (select count(*) from public.agree_stamps297), 'chains', public.agree_verify297() -> 'ok', 'drift', (select count(*) from public.one_drift297()),
    'accounts_since', (select count(*) from auth.users u where u.created_at >= p.since), 'accounts_since_without_a_stamp', (select count(*) from auth.users u where u.created_at >= p.since and not public.one_exempt_user297(u.id) and not exists (select 1 from public.agree_stamps297 s where s.place = 'signup' and s.subject = u.id)),
    'recovery_addresses_shared_before', (select count(*) from (select 1 from public.account_recovery r where not public.one_exempt_user297(r.user_id) group by public.identity_canon_email(r.email) having count(*) > 1) z),
    'refusals', (select coalesce(jsonb_object_agg(z.reason, z.n), '{}') from (select reason, sum(n) n from public.one_refusals297 group by reason) z)) from public.one_policy297 p where p.id = 1 $$;
-- once a day: the heads of both records and the refusals become one line of the system record; what is over is forgotten
create or replace function public.one_day297() returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare d date := (now() at time zone 'UTC')::date - 1; j jsonb; a int; b int; old text := coalesce(current_setting('anexo.e297_door', true), '');
begin
  perform pg_advisory_xact_lock(hashtextextended('one_day297', 0));
  perform set_config('anexo.e297_door', 'on', true);
  delete from public.one_codes297 where window_at < now() - interval '2 hours'; get diagnostics a = row_count;
  -- a finished sign-up is in the vault by now; of a used invitation only its number stays, so that it stays used
  delete from public.one_claims297 where at < now() - interval '7 days' and (done_at is null or invite is null); get diagnostics b = row_count;
  update public.one_claims297 set recovery = sha256(convert_to('used' || id::text, 'UTF8')), device = null, mail256 = encode(sha256(convert_to('used' || id::text, 'UTF8')), 'hex'), docs = '{}'
    where at < now() - interval '7 days' and docs <> '{}';
  perform set_config('anexo.e297_door', old, true);
  if exists (select 1 from public.org_system_ledger225 where kind = 'oneaccount.day' and subject = d::text) then return jsonb_build_object('ok', true, 'already', true, 'forgotten', a + b); end if;
  j := jsonb_build_object('refused', (select coalesce(jsonb_object_agg(reason, n), '{}') from public.one_refusals297 where day = d), 'stamps', (select count(*) from public.agree_stamps297),
    'stamp_head256', (select h256 from public.agree_stamps297 order by seq desc limit 1), 'stamp_head512', (select h512 from public.agree_stamps297 order by seq desc limit 1), 'text_head256', (select h256 from public.agree_docs297 order by seq desc limit 1),
    'chains', public.agree_verify297() -> 'ok', 'open_walls', (select count(*) from public.one_drift297()));
  perform public.org_ledger_append225('oneaccount.day', d::text, j);
  return jsonb_build_object('ok', true, 'day', d, 'line', j, 'forgotten', a + b);
end $$;
-- the two switches of the rule; only the owner of the database, each change is a line of the record
create or replace function public.one_set297(p_enforce boolean, p_proof boolean, p_dry boolean default true) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare old text := coalesce(current_setting('anexo.e297_door', true), ''); was public.one_policy297;
begin
  if p_enforce is null or p_proof is null then raise exception 'E297: say yes or no for both' using errcode = 'P0E97'; end if;
  select * into was from public.one_policy297 where id = 1 for update;
  if p_dry then return jsonb_build_object('ok', true, 'dry_run', true, 'before', to_jsonb(was), 'enforce', p_enforce, 'proof', p_proof); end if;
  perform set_config('anexo.e297_door', 'on', true);
  update public.one_policy297 set enforce = p_enforce, proof = p_proof where id = 1;
  perform set_config('anexo.e297_door', old, true);
  perform public.org_ledger_append225('oneaccount.rule', 'E297', jsonb_build_object('enforce', p_enforce, 'proof', p_proof, 'before', to_jsonb(was)));
  return jsonb_build_object('ok', true);
end $$;
create or replace function public.one_ddl_guard297() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record; v text; pt text := '((one|agree)_[a-z_]*297|(deny|empty|once)297)';
begin
  if coalesce(current_setting('anexo.e297_install', true), '') = 'on' and pg_has_role(session_user, (select c.relowner from pg_class c where c.oid = 'public.one_policy297'::regclass), 'MEMBER') then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ pt or r.object_identity ~ '(aa_one297|zz_spaces297)' then raise exception 'E297 guard: % may not be dropped outside the E297 install', r.object_identity using errcode = 'P0E97'; end if;
    end loop;
    return;
  end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.object_identity ~ pt then raise exception 'E297 guard: % on % is allowed only during the E297 install', r.command_tag, r.object_identity using errcode = 'P0E97'; end if;
  end loop;
  if exists (select 1 from pg_event_trigger_ddl_commands() where command_tag in ('GRANT', 'ALTER TABLE', 'ALTER DEFAULT PRIVILEGES')) then
    select string_agg(d.what, '; ') into v from public.one_drift297() d where d.what ~ '(has |may run it|wall|deny rule|not forced)';
    if v is not null then raise exception 'E297 guard: this statement would open a right or a wall (%); it is refused', left(v, 300) using errcode = 'P0E97'; end if;
  end if;
end $$;

-- 8) THE RULE GETS ITS LINE, THE TEXTS GO ON RECORD, THE WALL STANDS, RIGHTS, GUARD ------------------------------------------------------------------------------------------------------
do $r$ begin
  perform set_config('anexo.e297_door', 'on', true);
  insert into public.one_policy297 (id, since, enforce, proof) values (1, now(), true, true) on conflict (id) do nothing;
  perform set_config('anexo.e297_door', '', true);
  if not exists (select 1 from pg_trigger where tgrelid = 'public.account_recovery'::regclass and tgname = 'aa_one297') then
    perform pg_temp.e297_ddl('create trigger aa_one297 before insert or update on public.account_recovery for each row execute function public.one_recovery_wall297()'); end if;
  if exists (select 1 from pg_trigger where tgrelid = 'public.account_recovery'::regclass and tgname = 'aa_one297' and tgenabled <> 'A') then
    perform pg_temp.e297_ddl('alter table public.account_recovery enable always trigger aa_one297'); end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.organisations'::regclass and tgname = 'zz_spaces297') then
    perform pg_temp.e297_ddl('create trigger zz_spaces297 after insert on public.organisations for each row execute function public.one_spaces297()'); end if;
  if exists (select 1 from pg_trigger where tgrelid = 'public.organisations'::regclass and tgname = 'zz_spaces297' and tgenabled <> 'A') then
    perform pg_temp.e297_ddl('alter table public.organisations enable always trigger zz_spaces297'); end if;
end $r$;
select public.agree_publish297('terms', '2027-01-01', $terms$# Terms of use
version 2027-01-01

These are the rules between you and ANEXOMAIL. They are written in plain words so that you can read them before you agree.

## 1. What you agree to
- These terms. You agree to them when you tick the box and open a workspace or an account.
- Privacy & account integrity. It says what we check when an account is opened, how long we keep it and how you can appeal.
- Billing & Seats Policy. It says what each plan costs, when it renews, how people are counted and why payments are not refunded.
- A record of your agreement. We keep the date, the time and the exact version you saw. The record cannot be changed later, by you or by us.

## 2. Who can open an account
- You can make a contract. You are old enough to do so where you live, and if you open a workspace for a company you are allowed to act for it.
- Your country is on the list. ANEXOMAIL is not offered in every country. The country list at sign-up shows where it is available. Give your real country.
- Your details are true. Use your own name and a recovery address that you can open.

## 3. One person, one account
- One account each. A recovery address or a device key that already belongs to an account cannot open a second one.
- Teams are different. People you invite into your company each get their own account, inside the number of people your plan includes.
- No way around it. Do not open accounts in other people's names, sell accounts, or hide who you are to get past a block.

## 4. Keeping your account safe
- Your passkey and password are yours. Do not share them. ANEXOMAIL never asks for your password by email or by phone.
- Tell us quickly. If you think someone else is in your account, sign out your other devices and write to resolved@anexomail.com.

## 5. What is not allowed
- Spam and fraud. No unwanted bulk mail, no phishing, no pretending to be another person or company.
- Harmful files. No viruses and nothing made to damage or enter other people's systems.
- Attacks on the service. No attempt to break in, overload it, or read data that is not yours. If you find a weakness, write to security@anexomail.com.
- Anything against the law. This includes the law of your own country.

## 6. Your mail and your files
- They belong to you. You keep every right to what you write, receive and upload. We handle it only to run the service for you.
- No advertising. We do not use your mail or files for advertising.
- You are responsible for them. You need the right to send and store what you put into your workspace.

## 7. Plans and payment
- Price. You see the price and the period before you pay. Taxes are added at checkout.
- Payment partner. Polar takes the payment and is the merchant of record, so its name may appear on your statement.
- The details. Renewal, late payment, cancelling and refunds are explained in the Billing & Seats Policy.

## 8. The service
- It changes. We improve ANEXOMAIL all the time. Features marked Coming soon are not part of what you buy today.
- It can pause. Maintenance and faults can interrupt it. The status page shows how it is running.

## 9. Ending it
- By you. You can cancel your plan or delete your account from your account pages.
- By us. We can block an account that breaks these terms. The steps, the 72-hour export and your right to appeal are on the Privacy & account integrity page.

## 10. Changes to these terms
- Every version has a date. It stands at the top of this page. The version you agreed to stays on record as the one you saw.
- Questions. Write to resolved@anexomail.com.
$terms$, false) as terms;
select public.agree_publish297('privacy', '2027-01-01', $privacy$# Privacy & account integrity
version 2027-01-01

One person, one account. ANEXOMAIL is a business mail and calendar service, and it only works if a person who has been removed for abuse cannot simply return under a new name.

## What we check
We compare each new sign-up with the accounts that already exist and with the records of people who have been blocked.
- Account details: your sign-in address, your recovery address and, if you subscribe, your payment method reference.
- Your recovery address is really yours: we send it a code, and the account opens only with that code.
- A device key: a cryptographic key your browser creates for itself. Its private half never leaves your browser.
- Technical characteristics of your browser and computer: for example platform, screen size, the capability limits of the graphics hardware, which system fonts are installed, how the browser renders text and audio, time zone and language. These are technical settings, not biometric data, and nothing is read from your body, camera, microphone or contacts.
- Your country: the country you choose, the clock of your device and the ending of your address, because ANEXOMAIL is not offered in every country.
- The network a sign-up comes from: to notice many accounts being created in a short time.
- Temporary email addresses: they are not accepted as a recovery address.

## How it is protected
- Reduced on your device: your browser turns the graphics, font, sound and hardware characteristics into one-way digests, and their raw values never leave your device. Only a rough outline is sent as it is: the name of the browser, the size of the screen, the clock and the language.
- Locked on our servers: every value is then protected with a secret key that exists only on our servers, so what we store cannot be turned back into the original information and cannot be matched by anyone without that key.
- One purpose only: to stop abuse, spam and fraud at sign-up. It is not used for advertising, profiling or tracking you across other sites.
- In your hands: you can see and revoke your own devices at any time, and revoking one ends its live sessions immediately.

## How long we keep it
| What | How long |
| Device and browser records | 180 days |
| Network records | 30 days |
| Records tied to an address, recovery address or payment method | As long as the account. Deleted with it. |
| The code sent to your recovery address | It works for 15 minutes and is erased within two days |
| Records of a blocked person | 2 years by default. Permanently only for severe abuse. |
| Files you send with an appeal | 90 days after the decision |
| Export of a blocked account | 72 hours. After that the data is permanently deleted. |
| The record that you agreed to our terms | Kept as proof. It holds no name and no address. |

## What happens when something matches
- You already have an account: a recovery address or a device key that belongs to an existing account cannot open a second one. You are asked to sign in instead. If you are a different person on a shared computer, write to resolved@anexomail.com.
- A detail of a blocked person: a sign-up that reuses the same email, recovery address, payment method or device key is refused. The person can appeal in writing and a human reads it.
- Only the browser looks alike: browser and hardware characteristics alone never block anyone, because many people own identical devices. A sign-up that closely resembles a blocked person's browser is created but kept on hold until a member of our team reviews it. A held account cannot be used and cannot sign in. If a review is not completed within 30 days, the hold is closed and the account stays locked.
- Privacy-focused browsers: some deliberately hide these characteristics. A sign-up from such a browser may also be placed in review. If your account is approved, we email you at your recovery address.
- The first 7 days: a new account has limits: messages to up to 20 people at a time, up to 50 messages a day, and no invitations, public links or bulk imports. The limits end after 7 days, or immediately when you subscribe to a plan.
- Your right to appeal: every block can be appealed in writing, up to 20,000 characters, with up to five evidence files (screenshots, PDF, text, email or Office documents). Files are scanned and visible only to the reviewers who decide your appeal. Every reviewer download is logged.

## Fair use and your data on exit
- Marked for review: an unverified device used to reach 3 or more accounts, or to create 3 or more separate workspaces within 24 hours, is marked for review (excluding verified organization admins provisioning team seats).
- One written warning: a confirmed violation receives one written final warning before any account is blocked.
- Repeat violation: it blocks the account, and a severe pattern adds the device to the ban list so it cannot create new accounts.
- Your export: a blocked account keeps full export access for 72 hours. After that window the data is permanently deleted, as committed.
- Nobody else reads it: your conversations are never sent to any AI or third-party moderation service. File safety runs on our own infrastructure. The checks above never read the content of your mail or calendar.
$privacy$, false) as privacy;
do $p$ declare p record; tb text; ro text; begin
  select string_agg('public.' || quote_ident(t), ', ') into tb from unnest(public.one_tables297()) t;
  select 'public' || coalesce(', ' || string_agg(quote_ident(rolname), ', '), '') into ro from pg_roles where rolname in ('anon', 'authenticated', 'service_role');
  perform pg_temp.e297_ddl('revoke all on table ' || tb || ' from ' || ro);
  select string_agg(x.oid::regprocedure::text, ', ') f, string_agg(x.oid::regprocedure::text, ', ') filter (where x.proname = any (public.one_doors297())) d into p from pg_proc x where x.pronamespace = 'public'::regnamespace and x.proname ~ '^(one|agree)_[a-z_]*297$';
  perform pg_temp.e297_ddl('revoke all on function ' || p.f || ' from ' || ro);
  if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e297_ddl('grant execute on function ' || p.d || ' to service_role'); end if;
end $p$;
revoke all on function public.one_set297(boolean, boolean, boolean), public.agree_publish297(text, text, text, boolean) from public;
do $g$ begin
  if not exists (select 1 from pg_event_trigger where evtname = 'one_ddl297') then create event trigger one_ddl297 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION', 'ALTER DEFAULT PRIVILEGES') execute function public.one_ddl_guard297(); end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'one_drop297') then create event trigger one_drop297 on sql_drop execute function public.one_ddl_guard297(); end if;
  alter event trigger one_ddl297 enable always; alter event trigger one_drop297 enable always;
exception when insufficient_privilege then raise notice 'E297: this database does not let an install make an event rule; the drift list still names every open wall';
end $g$;

-- 9) SELFTEST (made-up people; all rolled back) ---------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e297_ok(b boolean, what text) returns void language plpgsql as $t$ begin if b is not true then raise exception 'E297 selftest failed: %', what; end if; end $t$;
create or replace function pg_temp.e297_no(stmt text, what text) returns void language plpgsql as $t$ begin begin execute stmt; exception when others then return; end; raise exception 'E297 selftest failed: % was not refused', what; end $t$;
create or replace function pg_temp.e297_sig(rec text, dev text, fp text, net text) returns jsonb language sql as $t$
  select jsonb_agg(jsonb_build_object('kind', k, 'hmac', encode(sha256(convert_to(k || v, 'UTF8')), 'hex'))) from (values ('recovery', rec), ('device_key', dev), ('fp_hw', fp), ('fp_gpu', fp), ('fp_font', fp), ('network', net)) z(k, v) where v is not null $t$;
create or replace function pg_temp.e297_ask(mail text, rec text, dev text, fp text default null, net text default null, inv uuid default null, code text default 'c', d jsonb default public.agree_now297()) returns jsonb language plpgsql as $t$
begin return public.one_ask297(jsonb_build_object('mail', mail, 'recovery', rec, 'signals', pg_temp.e297_sig(rec, dev, fp, net), 'code_h', case when code is null then '' else encode(sha256(convert_to(code, 'UTF8')), 'hex') end, 'invite', inv, 'docs', d)); end $t$;
create or replace function pg_temp.e297_code(rec text) returns jsonb language sql as $t$ select public.one_code_new297(encode(sha256(convert_to('recovery' || rec, 'UTF8')), 'hex'), encode(sha256(convert_to('c', 'UTF8')), 'hex')) $t$;
-- a whole sign-up the way the engine does it
create or replace function pg_temp.e297_join(mail text, rec text, dev text, fp text default null, net text default null, inv uuid default null) returns uuid language plpgsql as $t$
declare u uuid := gen_random_uuid(); j jsonb; begin
  perform pg_temp.e297_code(rec); j := pg_temp.e297_ask(mail, rec, dev, fp, net, inv);
  if not (j ->> 'ok')::boolean then raise exception 'E297 selftest failed: % could not sign up: %', mail, j; end if;
  insert into auth.users (id, email, created_at) values (u, mail, now());
  insert into public.account_recovery (user_id, kind, email, hint) values (u, 'gmail', rec, 'x');
  insert into public.identity_signals (account_id, kind, hmac, key_id, retain_until) select u, s.kind, s.hmac, 1, case when s.kind = 'recovery' then null else now() + interval '30 days' end from public.identity_parse_signals(pg_temp.e297_sig(rec, dev, fp, net)) s;
  j := public.one_done297((j ->> 'claim')::uuid, u);
  if not (j ->> 'ok')::boolean then raise exception 'E297 selftest failed: % was not finished: %', mail, j; end if;
  return u;
end $t$;
do $s$
declare a uuid; b uuid; x uuid; o uuid; t uuid := gen_random_uuid(); j jsonb; n bigint; now_docs jsonb := public.agree_now297(); r record;
begin
  perform pg_temp.e297_ok((select count(*) from public.one_drift297()) = 0, 'a wall, a right or a part is open: ' || coalesce((select string_agg(what, '; ') from public.one_drift297()), ''));
  perform pg_temp.e297_ok((select count(*) from public.closed_drift296()) = 0 and (select count(*) from public.signup_drift295()) = 0, 'E295 and E296 stand as they were');
  perform pg_temp.e297_ok(now_docs ? 'terms' and now_docs ? 'privacy', 'both texts are on record');
  begin
    -- agreeing: the hash decides
    perform pg_temp.e297_ok(pg_temp.e297_ask('sara297@anexomail.com', 'sara@gmail.com', 'd1', d => null) ->> 'error' = 'please_agree' and pg_temp.e297_ask('sara297@anexomail.com', 'sara@gmail.com', 'd1', d => '{"terms":true,"privacy":true}') ->> 'error' = 'please_agree', 'a sign-up without his yes');
    perform pg_temp.e297_ok(pg_temp.e297_ask('sara297@anexomail.com', 'sara@gmail.com', 'd1', d => jsonb_set(now_docs, '{terms,sha256}', to_jsonb(repeat('a', 64)))) ->> 'error' = 'policy_changed', 'a yes to other words');
    -- the code of the recovery address
    perform pg_temp.e297_ok(pg_temp.e297_ask('sara297@anexomail.com', 'sara@gmail.com', 'd1', code => null) ->> 'error' = 'code_needed', 'an address nobody proved');
    perform pg_temp.e297_ok(pg_temp.e297_ask('sara297@anexomail.com', 'sara@gmail.com', 'd1') ->> 'error' = 'code_is_over', 'a code that was never sent');
    perform pg_temp.e297_code('sara@gmail.com');
    for i in 1..5 loop perform pg_temp.e297_ok(pg_temp.e297_ask('sara297@anexomail.com', 'sara@gmail.com', 'd1', code => 'guess') ->> 'error' = 'wrong_code', 'a guessed code'); end loop;
    perform pg_temp.e297_ok(pg_temp.e297_ask('sara297@anexomail.com', 'sara@gmail.com', 'd1') ->> 'error' = 'code_is_over', 'after five guesses even the right code is over');
    for i in 1..3 loop perform pg_temp.e297_ok((pg_temp.e297_code('sara@gmail.com') ->> 'ok')::boolean, 'a new code'); end loop;
    perform pg_temp.e297_ok(pg_temp.e297_code('sara@gmail.com') ->> 'error' = 'too_many_codes', 'the fifth mail in an hour');
    perform pg_temp.e297_ok(public.one_code_new297('x', 'y') ->> 'error' = 'wrong_form', 'a code of a wrong form');
    -- the first account, and the second one of the same person in every way he may try
    j := pg_temp.e297_ask('sara297@anexomail.com', 'sara@gmail.com', 'd1', 'f1', 'n1');
    perform pg_temp.e297_ok((j ->> 'ok')::boolean, 'a new person comes in');
    perform pg_temp.e297_code('sara2@gmail.com');
    perform pg_temp.e297_ok(pg_temp.e297_ask('sara298@anexomail.com', 'sara2@gmail.com', 'd1') ->> 'error' = 'another_signup_is_running', 'the same device twice in the same moment');
    perform public.one_free297((j ->> 'claim')::uuid);
    a := pg_temp.e297_join('ali297@anexomail.com', 'ali@gmail.com', 'd2', 'f2', 'n2');
    perform pg_temp.e297_ok((select count(*) = 1 from public.agree_stamps297 where place = 'signup' and subject = a and docs = now_docs), 'his yes is stamped once');
    perform pg_temp.e297_code('new@gmail.com');
    perform pg_temp.e297_ok(pg_temp.e297_ask('ali298@anexomail.com', 'new@gmail.com', 'd2') ->> 'error' = 'device_in_use', 'a second account on the same device');
    perform pg_temp.e297_ok(pg_temp.e297_ask('ali298@anexomail.com', 'ali@gmail.com', 'd3', code => null) ->> 'error' = 'code_needed', 'a stranger is not told that this address has an account');
    perform pg_temp.e297_code('ali@gmail.com');
    perform pg_temp.e297_ok(pg_temp.e297_ask('ali298@anexomail.com', 'ali@gmail.com', 'd3') ->> 'error' = 'recovery_in_use', 'a second account with the same recovery address');
    perform pg_temp.e297_code('A.li+two@googlemail.com');
    perform pg_temp.e297_ok(pg_temp.e297_ask('ali298@anexomail.com', 'A.li+two@googlemail.com', 'd3') ->> 'error' = 'recovery_in_use', 'the same mailbox written another way');
    -- the look-alike comes in and is marked; another person does not
    b := pg_temp.e297_join('omar297@anexomail.com', 'omar@gmail.com', 'd4', 'f2', 'n2');
    perform pg_temp.e297_ok((select alike from public.one_claims297 where user_id = b), 'a look-alike on the same network is marked');
    b := pg_temp.e297_join('noor297@anexomail.com', 'noor@gmail.com', 'd5', 'f2', 'n9');
    perform pg_temp.e297_ok((select not alike from public.one_claims297 where user_id = b), 'the same laptop in another office is not marked');
    -- the recovery address is changed later
    perform pg_temp.e297_no(format('update public.account_recovery set email = ''al.i@gmail.com'' where user_id = %L', b), 'refused: the address of another account');
    perform pg_temp.e297_no(format('set local session_replication_role = replica; update public.account_recovery set email = ''ali@gmail.com'' where user_id = %L', b), 'refused: the wall is walked around');
    update public.account_recovery set email = 'noor.two@gmail.com' where user_id = b;
    perform pg_temp.e297_ok((select email = 'noor.two@gmail.com' from public.account_recovery where user_id = b), 'his own new address is taken');
    perform pg_temp.e297_ok(public.one_move297(b, encode(sha256(convert_to('recoveryvictim@gmail.com', 'UTF8')), 'hex'), 'victim@gmail.com', '') ->> 'error' = 'code_needed', 'the address of a stranger without his code');
    perform pg_temp.e297_code('victim@gmail.com');
    perform pg_temp.e297_ok(public.one_move297(b, encode(sha256(convert_to('recoveryvictim@gmail.com', 'UTF8')), 'hex'), 'victim@gmail.com', repeat('a', 64)) ->> 'error' = 'wrong_code', 'a guessed code at the change');
    perform pg_temp.e297_ok((public.one_move297(b, encode(sha256(convert_to('recoveryvictim@gmail.com', 'UTF8')), 'hex'), 'victim@gmail.com', encode(sha256(convert_to('c', 'UTF8')), 'hex')) ->> 'ok')::boolean, 'the change with the code');
    perform pg_temp.e297_ok(public.one_move297(b, encode(sha256(convert_to('recoveryvictim@gmail.com', 'UTF8')), 'hex'), 'victim@gmail.com', encode(sha256(convert_to('c', 'UTF8')), 'hex')) ->> 'error' = 'code_is_over', 'the same code a second time');
    perform pg_temp.e297_code('ali@gmail.com');
    perform pg_temp.e297_ok(public.one_move297(b, encode(sha256(convert_to('recoveryali@gmail.com', 'UTF8')), 'hex'), 'ali@gmail.com', encode(sha256(convert_to('c', 'UTF8')), 'hex')) ->> 'error' = 'recovery_in_use', 'the address of another account, with its code');
    -- the team: one invitation of a verified company, one person
    insert into public.organisations (name, slug, owner_id) values ('E297 Ltd', 'e297-' || left(t::text, 8), a) returning id into o;
    insert into public.org_members (org_id, user_id, role, email) values (o, a, 'owner', 'ali297@anexomail.com') on conflict do nothing;
    insert into public.entitlement_state (user_id, plan) values (a, 'business') on conflict (user_id) do update set plan = 'business';
    insert into public.org_invitations (org_id, email, role, token, status, invited_by, expires_at) values (o, 'team@e297.test', 'member', t, 'pending', a, now() + interval '3 days');
    perform pg_temp.e297_ok(public.one_invite297(t) is null, 'an invitation of a company nobody verified lifts nothing');
    insert into public.org_domains (org_id, domain, status, verify_token) values (o, 'e297-company.com', 'verified', 'x');
    perform pg_temp.e297_ok(public.one_invite297(t) is not null and public.one_invite297(gen_random_uuid()) is null, 'the invitation of a verified company counts, a made-up one does not');
    x := pg_temp.e297_join('team297@anexomail.com', 'team@gmail.com', 'd2', 'f2', 'n2', t);
    perform pg_temp.e297_ok((select not alike and invite is not null from public.one_claims297 where user_id = x), 'the colleague on the same device comes in without a mark');
    perform pg_temp.e297_code('team2@gmail.com');
    perform pg_temp.e297_ok(pg_temp.e297_ask('team298@anexomail.com', 'team2@gmail.com', 'd2', inv => t) ->> 'error' = 'device_in_use', 'the same invitation a second time');
    -- the vault of devices is put right
    insert into public.device_vault (user_id, device_hash, state, retain_until) select b, 'h297', 'suspicious', now() + interval '1 day';
    perform public.one_done297((select id from public.one_claims297 where user_id = b), b);
    perform pg_temp.e297_ok((select state = 'pending' from public.device_vault where user_id = b and device_hash = 'h297'), 'an ordinary laptop is not called suspicious');
    -- every other road
    x := gen_random_uuid(); insert into auth.users (id, email, created_at) values (x, 'ghost297@anexomail.com', now());
    perform pg_temp.e297_ok(public.one_known297(x) ->> 'error' = 'other_road' and (public.one_known297(a) ->> 'ok')::boolean, 'an account made past the door does not come in');
    insert into public.account_recovery (user_id, kind, email, hint) values (x, 'gmail', 'between@gmail.com', 'x');
    perform pg_temp.e297_ok((public.one_known297(x) ->> 'ok')::boolean, 'a customer of the hour between this file and the new engine comes in');
    delete from public.account_recovery where user_id = x;
    perform pg_temp.e297_ok(public.one_known297(x) ->> 'error' = 'other_road', 'without a recovery address he does not');
    for i in 1..3 loop insert into public.organisations (name, slug, owner_id) values ('S', 'e297s-' || i || left(x::text, 8), x); end loop;
    perform pg_temp.e297_ok(exists (select 1 from public.account_integrity i where i.user_id = x and i.state = 'suspicious'), 'three companies in one day are looked at');
    update auth.users set created_at = (select since - interval '1 day' from public.one_policy297) where id = x;
    perform pg_temp.e297_ok((public.one_known297(x) ->> 'ok')::boolean, 'an account from before this file comes in as always');
    perform pg_temp.e297_code('lost@gmail.com'); j := pg_temp.e297_ask('lost297@anexomail.com', 'lost@gmail.com', 'd8');
    perform pg_temp.e297_ok((j ->> 'ok')::boolean, 'the sign-up whose last step is lost: ' || j::text);
    x := gen_random_uuid(); insert into auth.users (id, email, created_at) values (x, 'lost297@anexomail.com', now());
    perform pg_temp.e297_ok((public.one_known297(x) ->> 'healed')::boolean, 'a last step lost on its way is finished at the sign-in');
    perform pg_temp.e297_ok(exists (select 1 from public.agree_stamps297 where subject = x), 'and his yes is stamped then');
    perform pg_temp.e297_ok(public.one_done297((j ->> 'claim')::uuid, a) ->> 'error' = 'not_found', 'the claim of another person');
    insert into public.test_accounts (email, note) values ('try297@anexomail.com', 'E297');
    perform pg_temp.e297_ok((pg_temp.e297_ask('try297@anexomail.com', 'ali@gmail.com', 'd2', code => null) ->> 'exempt')::boolean, 'his own test accounts stand outside the rule');
    -- Create your workspace
    perform pg_temp.e297_ok(public.agree_visit297(repeat('d4', 32), now_docs) ->> 'error' = 'not_found' and not public.agree_visit_ok297(repeat('d4', 32)), 'a visit that does not exist');
    perform public.signup_open295(repeat('d4', 32), repeat('d4', 64), '{"plan":"business","cycle":"monthly","person":"Sara","company":"E297 Ltd","email":"s297@example.test","country":"PK"}');
    perform pg_temp.e297_ok(public.agree_visit297(repeat('d4', 32), '{}') ->> 'error' = 'please_agree' and not public.agree_visit_ok297(repeat('d4', 32)), 'a visit without his yes');
    perform pg_temp.e297_ok((public.agree_visit297(repeat('d4', 32), now_docs) ->> 'ok')::boolean, 'his yes on Create your workspace is taken');
    perform pg_temp.e297_ok((public.agree_visit297(repeat('d4', 32), now_docs) ->> 'already')::boolean and public.agree_visit_ok297(repeat('d4', 32)), 'his yes on Create your workspace is stamped once');
    -- the records
    perform pg_temp.e297_ok((public.agree_verify297() ->> 'ok')::boolean, 'both records verify in both hashes');
    perform pg_temp.e297_no('update public.agree_stamps297 set at = now()', 'refused: a stamp is changed');
    perform pg_temp.e297_no('delete from public.agree_stamps297', 'refused: a stamp is taken away');
    perform pg_temp.e297_no('set local session_replication_role = replica; delete from public.agree_stamps297', 'refused: the wall of the stamps is walked around');
    perform pg_temp.e297_no('truncate public.agree_stamps297', 'refused: the stamps are emptied');
    perform pg_temp.e297_no('set local anexo.e297_door = ''on''; update public.agree_stamps297 set at = now()', 'refused: a stamp is changed with the word of the door');
    perform pg_temp.e297_no('update public.agree_docs297 set body = body || ''x''', 'refused: a text is changed');
    perform pg_temp.e297_no('insert into public.agree_docs297 select 99, doc, ''2030-01-01'', body, sha256, sha512, at, prev256, h256, prev512, h512 from public.agree_docs297 limit 1', 'refused: a text past the door');
    perform pg_temp.e297_no(format('select public.agree_publish297(''terms'', %L, repeat(''other words '', 60), false)', now_docs #>> '{terms,version}'), 'refused: other words under the same version');
    perform pg_temp.e297_no('select public.agree_publish297(''terms'', ''2020-01-01'', repeat(''old words '', 60), false)', 'refused: an old version after a new one');
    perform pg_temp.e297_ok((public.agree_publish297('terms', '2030-01-01', repeat('new words ', 60)) ->> 'dry_run')::boolean, 'a dry run only says');
    perform public.agree_publish297('terms', '2030-01-01', repeat('new words ', 60), false);
    perform pg_temp.e297_ok(not public.agree_visit_ok297(repeat('d4', 32)) and public.agree_visit297(repeat('d4', 32), now_docs) ->> 'error' = 'policy_changed', 'a new version asks for a new yes');
    perform pg_temp.e297_no('update public.one_policy297 set enforce = false', 'refused: the rule is switched off by hand');
    perform pg_temp.e297_no('delete from public.one_policy297', 'refused: the rule loses its line');
    perform pg_temp.e297_ok((public.one_set297(true, false) ->> 'dry_run')::boolean and (select proof from public.one_policy297), 'a dry run of the switch');
    perform pg_temp.e297_no('set local role anon; select * from public.agree_stamps297', 'refused: a browser role reads the stamps');
    perform pg_temp.e297_no('set local role authenticated; select public.one_ask297(''{}'')', 'refused: a browser role asks the rule');
    perform pg_temp.e297_no('set local role service_role; select public.one_set297(false, false, false)', 'refused: the engine switches the rule off');
    perform pg_temp.e297_no('set local role service_role; select public.agree_publish297(''terms'', ''2031-01-01'', repeat(''x'', 500), false)', 'refused: the engine writes a text');
    perform pg_temp.e297_ok((public.one_day297() ->> 'ok')::boolean and (public.one_day297() ->> 'already')::boolean, 'the day is written once');
    perform pg_temp.e297_ok((select payload ? 'stamp_head512' from public.org_system_ledger225 where kind = 'oneaccount.day' order by seq desc limit 1), 'the day carries the head of the stamps');
    perform set_config('anexo.e297_door', 'on', true); update public.one_claims297 set at = now() - interval '8 days'; perform set_config('anexo.e297_door', '', true);
    perform public.one_day297();
    perform pg_temp.e297_ok((select count(*) = 1 and bool_and(invite is not null and device is null and docs = '{}') from public.one_claims297), 'after a week only the number of a used invitation stays');
    perform pg_temp.e297_ok((select sum(z.n) >= 10 from public.one_refusals297 z), 'the refusals are counted');
    raise exception 'E297_ROLLBACK' using errcode = 'P0R97';
  exception when sqlstate 'P0R97' then null; end;
end $s$;

-- 10) THE INSTALL LINE AND THE SWITCH OFF ------------------------------------------------------------------------------------------------------------------------------------------------
do $l$ begin
  if not exists (select 1 from public.org_system_ledger225 where kind = 'oneaccount.install') then
    perform public.org_ledger_append225('oneaccount.install', 'E297', jsonb_build_object('texts', public.agree_now297(), 'since', (select since from public.one_policy297 where id = 1)));
  end if;
end $l$;
do $sw$ begin perform set_config('anexo.e297_install', '', false); perform set_config('anexo.e297_door', '', false); end $sw$;
do $a$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'one_ddl297' and evtenabled = 'A') then
    perform pg_temp.e297_no('alter table public.account_recovery disable trigger aa_one297', 'refused: the wall of the addresses is switched off');
    perform pg_temp.e297_no('drop trigger aa_one297 on public.account_recovery', 'refused: the wall of the addresses is dropped');
    perform pg_temp.e297_no('alter table public.agree_stamps297 disable trigger once297', 'refused: the wall of the stamps is switched off');
    perform pg_temp.e297_no('grant select on public.agree_stamps297 to authenticated', 'refused: a browser right on the stamps');
    perform pg_temp.e297_no('grant execute on function public.one_set297(boolean, boolean, boolean) to service_role', 'refused: the switch gets a second door');
    perform pg_temp.e297_no('create or replace function public.one_known297(p_user uuid) returns jsonb language sql as ''select ''''{"ok":true}''''::jsonb''', 'refused: the rule is replaced');
    perform pg_temp.e297_no('drop table public.agree_stamps297', 'refused: the stamps are dropped');
  end if;
  perform pg_temp.e297_ok((select count(*) from public.one_drift297()) = 0 and (select count(*) from public.closed_drift296()) = 0, 'nothing is open at the end');
end $a$;
do $r$ declare p text; ro text; begin
  select coalesce(string_agg(', ' || quote_ident(rolname), ''), '') into ro from pg_roles where rolname in ('anon', 'authenticated');
  select string_agg(x.oid::regprocedure::text, ', ') into p from pg_proc x where x.pronamespace = 'public'::regnamespace and x.proname ~ '^(one|agree)_[a-z_]*297$';
  perform pg_temp.e297_ddl('revoke all on function ' || p || ' from public' || ro);
end $r$;
select 'E297 installed' as result, public.one_census297() as census;
