
-- E298 THE PASSKEY FIRST: MADE BEFORE THE PAYMENT, THE PASSWORD ONLY FOR RECOVERY, A LINK TO THE RECOVERY INBOX, AND THE TWO MAILS OF billing@ (awam, every package, phase AW-PASSKEY-FIRST, order row 3c.3d-3)
--   list docs/claude/AW-PASSKEY-FIRST-FEATURE-CHECKLIST-01JAN.md PF-1 to PF-27
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E298.sql
-- HIS WORD 1 Jan 2027 05:23: "PASSWORD DALNE KE BAAD YEH SIRF RECOVERY PE USE HOGA AUR PASSWORD KI JAGA PE LIKHO PASSKEY", "RECOVERY ACCOUNT PE UDHAR EK MAGIC LINK MILE GA", "SIRF EK SQL LIKHNI HAI BAKI PEHLE SE HI CONNECTED HAI",
--   "CREATE WORKSPACE PE HI USER KO PAKER LE LEKIN AGAR ... MINDCHANGE KIYA ... TOH BINA PAYMENT KE EVEN KE TRAIL ACCOUNT BHI USE KE LIYE SYSTEM DUMMY KER DAI GA".
-- PLAIN FILE (docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md): pasted once, run once. A lock is asked for at most 2 seconds and asked again.
-- SCHEMA-FIRST: read before writing: webauthn_credentials, webauthn_challenges, account_recovery, trial_accounts, billing_intents, signup_flows295, signup_events295, one_policy297, test_accounts, family_accounts,
--   org_invitations, recovery_vault269, passkey_only_policy269, org_system_ledger225, auth.users.
-- E-SERIES-READ: E43 (passkey tables and recovery codes), E67 and E76 (test accounts), E225 (install line), E233 (sessions), E269 (sign-in with the passkey alone, recovery and its alert), E290 (package names), E295 (card to account), E297 (one person, one account).
-- ONE TRUTH, NO COPY: who is paid is asked from E295, who must use his passkey from E269, who is outside the rule from E297. This file keeps none of that a second time, so two answers can never stand against each other.
-- ADVANCE-RESEARCH: [AW-PASSKEY-FIRST] read 1 Jan 2027 and applied here: NIST SP 800-63-4 on recovery (a secret works once, goes to an address the person chose, and every recovery is told to him), MojoAuth on passkey recovery
--   (a link lives minutes, is tied to the browser that asked, and never opens an account alone), Chrome on the WebAuthn Signal API (a passkey nobody will use is told to the device).
-- HOW IT STANDS BESIDE THE OLDER FILES (each answers its own question, and only there):
--   E43   holds the passkeys and the recovery codes of an account        -> the key made before the payment moves into that table, nowhere else
--   E66   holds the signals of a device, already keyed                   -> asked before the payment, never written here
--   E224  holds the people a company invites                             -> an open invitation needs no payment
--   E225  holds the record of installs, switches and days                -> four kinds of lines of this file stand there
--   E250  holds the payments                                             -> only read; nothing of this file can stand in the way of a payment
--   E269  decides who lives with the passkey alone, and sends the alert  -> asked at every recovery; its pause of 24 hours after a recovery stays as it is
--   E290  holds the names of the packages                                -> the sign after the payment takes its name from there
--   E295  holds the way from the card to the account                     -> whose visit, paid or not, joined or not
--   E296  shuts the closed countries                                     -> stands before all of this, unchanged
--   E297  one person, one account, and the stamp of I agree              -> who stands outside, and which account a device carries
-- WHAT WAS WRONG BEFORE THIS FILE:
--   1) a person could pay and was only then asked for a passkey, by a page that stood over his work; a person who never paid could still make an account.
--   2) a person whose device already has an account learned that after his payment, not before it.
--   3) the password alone opened the recovery of an account at once; whoever knew the password could take the account and remove the real passkeys.
--   4) nobody got a word after his payment before he made the account.
--   5) a key was taken also when the device did not say that the finger, the face or the PIN had been checked.
-- Nothing is deleted and no account that exists today is shut. The fingerprint itself never leaves the device: what stands here is the public half of the key. Idempotent: safe to run twice.

do $sw$ begin
  perform set_config('anexo.e298_install', 'on', false);
  perform set_config('client_min_messages', 'warning', false);
  perform set_config('lock_timeout', '2s', false);
  perform set_config('statement_timeout', '15min', false);
end $sw$;

create or replace function pg_temp.e298_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 30 then
        raise exception 'E298 step refused: % -- because: % (sqlstate %)', left(p, 160), sqlerrm, sqlstate using errcode = sqlstate;
      end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$;

do $pre$ declare t text; begin
  if to_regclass('public.one_policy297') is null then
    raise exception 'E298 comes after E297: E297 is not installed yet; nothing was changed';
  end if;
  foreach t in array array['public.webauthn_credentials', 'public.account_recovery', 'public.trial_accounts',
      'public.billing_intents', 'public.signup_flows295', 'public.recovery_vault269', 'public.package_ladder290',
      'public.org_system_ledger225', 'auth.users'] loop
    if to_regclass(t) is null then
      raise exception 'E298: the table % is not in this database; nothing was changed', t;
    end if;
  end loop;
end $pre$;

-- 1) TABLES -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.first_policy298 (
  id int primary key check (id = 1),
  since timestamptz not null,
  pay_first boolean not null,          -- an account needs a paid plan or an invitation
  link_first boolean not null,         -- a recovery needs the link in the recovery inbox
  mails boolean not null,              -- the two mails of billing@
  held_hours int not null check (held_hours between 1 and 336)
);
alter table public.first_policy298 enable row level security;
-- the question a device answers when it makes a key for a visit: works once, five minutes
create table if not exists public.first_asks298 (
  challenge256 text primary key check (challenge256 ~ '^[0-9a-f]{64}$'),
  flow uuid not null,
  rp_id text not null check (char_length(rp_id) between 3 and 253),
  origin text not null check (char_length(origin) between 8 and 300),
  until timestamptz not null
);
create index if not exists first_asks298_flow on public.first_asks298 (flow);
alter table public.first_asks298 enable row level security;
-- the vault of the keys made before the payment: held, then moved to the account, or a dummy when nobody paid (only the two hashes stay)
create table if not exists public.first_keys298 (
  id uuid primary key default gen_random_uuid(),
  flow uuid not null,
  state text not null check (state in ('held', 'moved', 'dummy')),
  cred256 text not null unique check (cred256 ~ '^[0-9a-f]{64}$'),
  cred512 text not null check (cred512 ~ '^[0-9a-f]{128}$'),
  credential_id text check (credential_id is null or char_length(credential_id) between 16 and 1400),
  public_key jsonb check (public_key is null or (jsonb_typeof(public_key) = 'object' and octet_length(public_key::text) <= 9000)),
  sign_count bigint not null default 0 check (sign_count >= 0),
  device_name text not null check (char_length(device_name) between 1 and 120),
  reader text not null default 'this_device' check (reader in ('this_device', 'phone', 'machine')),   -- a laptop or phone itself, a phone beside the laptop, or a fingerprint machine on a cable
  checked boolean not null default true check (checked),                                               -- the device itself says that the finger, the face or the PIN was checked; without it no key is kept
  synced boolean not null default false,                                                               -- the key lives in the person's own cloud keychain, so a lost phone does not lock him out
  user_id uuid,
  at timestamptz not null,
  ended_at timestamptz,
  check ((state = 'held') = (credential_id is not null and public_key is not null and ended_at is null)),
  check ((state = 'moved') = (user_id is not null))
);
create unique index if not exists first_keys298_held on public.first_keys298 (flow) where state = 'held';
create index if not exists first_keys298_flow on public.first_keys298 (flow);
alter table public.first_keys298 enable row level security;
-- a recovery link on its way: only hashes, fifteen minutes, once, tied to the browser that asked
create table if not exists public.first_links298 (
  token256 text primary key check (token256 ~ '^[0-9a-f]{64}$'),
  asker256 text not null check (asker256 ~ '^[0-9a-f]{64}$'),
  user_id uuid not null,
  at timestamptz not null,
  until timestamptz not null,
  wrong int not null default 0 check (wrong between 0 and 5),
  used_at timestamptz
);
create index if not exists first_links298_user on public.first_links298 (user_id, at desc);
alter table public.first_links298 enable row level security;
-- the mails of billing@: each kind once for each purchase and address, for ever
create table if not exists public.first_mails298 (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('paid', 'active')),
  flow uuid not null,
  addr256 text not null check (addr256 ~ '^[0-9a-f]{64}$'),
  address text check (address is null or char_length(address) <= 254),
  state text not null default 'waiting' check (state in ('waiting', 'sent', 'failed')),
  tries int not null default 0 check (tries between 0 and 8),
  next_at timestamptz not null,
  at timestamptz not null,
  sent_at timestamptz,
  note text check (note is null or (char_length(note) <= 200 and position('@' in note) = 0)),
  unique (kind, flow, addr256)
);
create index if not exists first_mails298_due on public.first_mails298 (next_at) where state = 'waiting';
alter table public.first_mails298 enable row level security;
-- how often something was refused, for each day; no name, no address, no network
create table if not exists public.first_refusals298 (
  day date not null,
  why text not null check (why ~ '^[a-z_]{3,40}$'),
  n bigint not null check (n > 0),
  primary key (day, why)
);
alter table public.first_refusals298 enable row level security;
-- what happened, in a chain of both hashes; never an address, a name or a key
create table if not exists public.first_events298 (
  seq bigint primary key check (seq > 0),
  kind text not null check (kind in ('key.held', 'key.moved', 'key.dummy', 'link.asked', 'link.used', 'link.refused', 'mail.sent', 'mail.failed', 'visit.forgotten', 'refused')),
  subject uuid,
  detail jsonb not null check (jsonb_typeof(detail) = 'object' and position('@' in detail::text) = 0 and octet_length(detail::text) <= 1000),
  at timestamptz not null,
  prev256 text not null,
  h256 text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512 text not null,
  h512 text not null check (h512 ~ '^[0-9a-f]{128}$')
);
alter table public.first_events298 enable row level security;

create or replace function public.first_tables298() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['first_policy298', 'first_asks298', 'first_keys298', 'first_links298', 'first_mails298', 'first_refusals298', 'first_events298'] $$;
create or replace function public.first_doors298() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['first_visit298', 'first_ask298', 'first_take298', 'first_keep298', 'first_move298', 'first_may298',
      'first_known298', 'first_way298', 'first_link_new298', 'first_link_take298', 'first_mail_due298', 'first_mail_mark298',
      'first_day298',
    'first_forget298', 'first_badge298', 'first_history298', 'first_count298'] $$;

-- 2) WALLS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.first_once_wall298() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if tg_op = 'INSERT' and coalesce(current_setting('anexo.e298_door', true), '') = 'on' then
    return new;
  end if;
  raise exception 'E298: % is written once, through its own door, and never changed', tg_table_name using errcode = 'P0E98';
end $$;
create or replace function public.first_door_wall298() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if coalesce(current_setting('anexo.e298_door', true), '') <> 'on' then
    raise exception 'E298: % changes only through its own door', tg_table_name using errcode = 'P0E98';
  end if;
  if tg_table_name = 'first_keys298' then -- apart, because the other tables have no such columns
    if tg_op = 'DELETE' then
      raise exception 'E298: the hashes of a key stay' using errcode = 'P0E98';
    end if;
    if tg_op = 'UPDATE' then
      if old.state <> 'held' or new.cred256 <> old.cred256 or new.cred512 <> old.cred512 or new.flow <> old.flow then
        raise exception 'E298: a key that was moved or became a dummy is never brought back' using errcode = 'P0E98';
        end if;
    end if;
  end if;
  return case when tg_op = 'DELETE' then old else new end;
end $$;
create or replace function public.first_empty_wall298() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin raise exception 'E298: % is never emptied', tg_table_name using errcode = 'P0E98'; end $$;

do $w$ declare t text; fn text; begin
  foreach t in array public.first_tables298() loop
    perform pg_temp.e298_ddl(format('alter table public.%I force row level security', t));
    if not exists (select 1 from pg_policy where polrelid = to_regclass('public.' || t) and polname = 'deny298') then
      perform pg_temp.e298_ddl(format('create policy deny298 on public.%I as restrictive for all to public using (false) with check (false)', t));
      end if;
    fn := case when t = 'first_events298' then 'first_once_wall298' else 'first_door_wall298' end;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'once298') then
      perform pg_temp.e298_ddl(format('create trigger once298 before insert or update or delete on public.%I for each row execute function public.%I()',
          t, fn));
      end if;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'empty298') then
      perform pg_temp.e298_ddl(format('create trigger empty298 before truncate on public.%I for each statement execute function public.first_empty_wall298()',
          t));
      end if;
    if exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname in ('once298', 'empty298') and tgenabled <> 'A') then
      perform pg_temp.e298_ddl(format('alter table public.%I enable always trigger once298, enable always trigger empty298', t));
      end if;
  end loop;
end $w$;

-- 3) THE RECORD --------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.first_no298(p text) returns jsonb language sql immutable
  set search_path = pg_catalog as $$ select jsonb_build_object('ok', false, 'error', p) $$;
create or replace function public.first_hash298(p text) returns text language sql immutable
  set search_path = pg_catalog as $$ select encode(sha256(convert_to(p, 'UTF8')), 'hex') $$;
create or replace function public.first_line298(e public.first_events298) returns text language sql immutable set search_path = pg_catalog as $$
  select concat_ws(E'\x1f', e.seq, e.kind, coalesce(e.subject::text, '-'), e.detail::text, to_char(e.at at time zone 'UTC',
      'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')) $$;
create or replace function public.first_event298(p_kind text, p_subject uuid,
    p_detail jsonb default '{}') returns bigint language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare e public.first_events298;
l public.first_events298;
old text := coalesce(current_setting('anexo.e298_door', true), '');
begin
  perform pg_advisory_xact_lock(hashtextextended('first_events298', 0));
  select * into l from public.first_events298 order by seq desc limit 1;
  e.seq := coalesce(l.seq, 0) + 1;
  e.kind := p_kind;
  e.subject := p_subject;
  e.detail := coalesce(p_detail, '{}');
  e.at := clock_timestamp();
  e.prev256 := coalesce(l.h256, repeat('0', 64)); e.prev512 := coalesce(l.h512, repeat('0', 128));
  e.h256 := encode(sha256(convert_to(e.prev256 || E'\n' || public.first_line298(e), 'UTF8')), 'hex');
  e.h512 := encode(sha512(convert_to(e.prev512 || E'\n' || public.first_line298(e), 'UTF8')), 'hex');
  perform set_config('anexo.e298_door', 'on', true);
  insert into public.first_events298 select e.*;
  perform set_config('anexo.e298_door', old, true);
  return e.seq;
end $$;
create or replace function public.first_verify298() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', min(z.seq) filter (where z.bad) is null, 'lines', count(*), 'broken_at', min(z.seq) filter (where z.bad)) from
    (select c.seq, c.seq <> row_number() over w or c.prev256 <> coalesce(lag(c.h256) over w, repeat('0',
        64)) or c.prev512 <> coalesce(lag(c.h512) over w, repeat('0', 128))
        or c.h256 <> encode(sha256(convert_to(c.prev256 || E'\n' || public.first_line298(c), 'UTF8')), 'hex')
        or c.h512 <> encode(sha512(convert_to(c.prev512 || E'\n' || public.first_line298(c), 'UTF8')), 'hex') bad
            from public.first_events298 c window w as (order by c.seq)) z $$;

-- 4) THE KEY BEFORE THE PAYMENT ------------------------------------------------------------------------------------------------------------------------------------------------------
-- what the page may know about its own visit
create or replace function public.first_visit298(k256 text) returns jsonb language plpgsql stable security definer
  set search_path = pg_catalog, public as $$
declare f public.signup_flows295; begin
  f := public.signup_flow295(k256);
  if f.id is null then return public.first_no298('not_found'); end if;
  return jsonb_build_object('ok', true, 'flow', f.id, 'step', public.signup_step295(f), 'person', f.person, 'email', f.email,
    'has_key', exists (select 1 from public.first_keys298 k where k.flow = f.id and k.state = 'held'));
end $$;
create or replace function public.first_ask298(k256 text, p_challenge256 text, p_rp text,
    p_origin text) returns jsonb language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare f public.signup_flows295; old text := coalesce(current_setting('anexo.e298_door', true), ''); st text;
begin
  f := public.signup_flow295(k256);
  if f.id is null then return public.first_no298('not_found'); end if;
  if coalesce(p_challenge256, '') !~ '^[0-9a-f]{64}$' then
    return public.first_no298('wrong_form');
  end if;
  st := public.signup_step295(f);
  if st in ('joined', 'over') then return public.first_no298(st); end if;
  perform pg_advisory_xact_lock(hashtextextended('first_flow' || f.id::text, 0));
  if (select count(*) from public.first_keys298 k where k.flow = f.id) >= 6 then
    return public.first_no298('too_many_keys');
  end if;
  perform set_config('anexo.e298_door', 'on', true);
  delete from public.first_asks298 a where a.flow = f.id or a.until < now();
  insert into public.first_asks298 (challenge256, flow, rp_id, origin, until)
    values (p_challenge256, f.id, p_rp, p_origin, now() + interval '5 minutes');
  perform set_config('anexo.e298_door', old, true);
  return jsonb_build_object('ok', true, 'flow', f.id, 'person', f.person, 'email', f.email);
end $$;
-- the question is used up before anything is checked, so an answer never works twice
create or replace function public.first_take298(k256 text, p_challenge256 text) returns jsonb language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare f public.signup_flows295;
a public.first_asks298;
old text := coalesce(current_setting('anexo.e298_door', true), '');
begin
  f := public.signup_flow295(k256);
  if f.id is null then return public.first_no298('not_found'); end if;
  perform set_config('anexo.e298_door', 'on', true);
  delete from public.first_asks298 x where x.challenge256 = p_challenge256 and x.flow = f.id returning * into a;
  perform set_config('anexo.e298_door', old, true);
  if a.flow is null or a.until <= now() then return public.first_no298('the_question_is_over'); end if;
  return jsonb_build_object('ok', true, 'rp_id', a.rp_id, 'origin', a.origin);
end $$;
-- which kind of reader answered: the browser names the way the key is reached (WebAuthn transports), we name it in his words
create or replace function public.first_reader298(p_facts jsonb) returns text language sql immutable set search_path = pg_catalog as $$
  select case
    when p_facts ->> 'attachment' = 'platform' then 'this_device'
    when coalesce(p_facts -> 'transports', '[]') ? 'internal' and not coalesce(p_facts -> 'transports', '[]') ? 'hybrid' then 'this_device'
    when coalesce(p_facts -> 'transports', '[]') ?| array['hybrid', 'cable'] then 'phone'
    when coalesce(p_facts -> 'transports', '[]') ?| array['usb', 'nfc', 'ble',
        'smart-card'] or p_facts ->> 'attachment' = 'cross-platform' then 'machine'
    else 'this_device' end $$;
-- one more refusal of today
create or replace function public.first_count298(p_why text) returns void language plpgsql security definer set search_path = pg_catalog, public as $$
declare old text := coalesce(current_setting('anexo.e298_door', true), '');
begin
  if coalesce(p_why, '') !~ '^[a-z_]{3,40}$' then return; end if;
  if (select count(*) from public.first_refusals298 r where r.day = (now() at time zone 'UTC')::date) >= 60
     and not exists (select 1 from public.first_refusals298 r where r.day = (now() at time zone 'UTC')::date and r.why = p_why) then return;
     end if; -- made-up words can not fill the table
  perform set_config('anexo.e298_door', 'on', true);
  insert into public.first_refusals298 as r (day, why, n) values ((now() at time zone 'UTC')::date, p_why, 1)
    on conflict (day, why) do update set n = r.n + 1;
  perform set_config('anexo.e298_door', old, true);
end $$;
create or replace function public.first_dummy298(p_key uuid, p_why text) returns void language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare f uuid; old text := coalesce(current_setting('anexo.e298_door', true), '');
begin
  perform set_config('anexo.e298_door', 'on', true);
  update public.first_keys298
    set state = 'dummy', credential_id = null, public_key = null, device_name = '-', ended_at = now()
    where id = p_key
    and state = 'held' returning flow into f;
  perform set_config('anexo.e298_door', old, true);
  if f is not null then
    perform public.first_event298('key.dummy', f, jsonb_build_object('why', p_why));
  end if;
end $$;
create or replace function public.first_keep298(k256 text, p_cred text, p_key jsonb, p_count bigint, p_device text,
    p_facts jsonb default '{}') returns jsonb language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare f public.signup_flows295;
h text;
o uuid;
rd text := public.first_reader298(p_facts);
old text := coalesce(current_setting('anexo.e298_door', true), '');
st text;
begin
  f := public.signup_flow295(k256);
  if f.id is null then return public.first_no298('not_found'); end if;
  if coalesce(p_cred, '') !~ '^[A-Za-z0-9_-]+$' or char_length(p_cred) not between 16
    and 1400 or jsonb_typeof(p_key) is distinct
    from 'object' or coalesce(p_count, -1) < 0 then
    return public.first_no298('wrong_form');
  end if;
  if p_facts ->> 'checked' is distinct from 'true' then
    perform public.first_count298('finger_not_checked');
    return public.first_no298('finger_not_checked');
  end if;
  perform pg_advisory_xact_lock(hashtextextended('first_flow' || f.id::text, 0));
  st := public.signup_step295(f);
  if st in ('joined', 'over') then return public.first_no298(st); end if;
  if (select count(*) from public.first_keys298 k where k.flow = f.id) >= 6 then
    return public.first_no298('too_many_keys');
  end if;
  h := public.first_hash298(p_cred);
  if exists (select 1 from public.first_keys298 k where k.cred256 = h) or exists (select 1
      from public.webauthn_credentials w where w.credential_id = p_cred) then
    perform public.first_count298('this_key_is_known');
    return public.first_no298('this_key_is_known');
  end if;
  select id into o from public.first_keys298 k where k.flow = f.id and k.state = 'held';
  if o is not null then perform public.first_dummy298(o, 'made again'); end if;
  perform set_config('anexo.e298_door', 'on', true);
  insert into public.first_keys298 (flow, state, cred256, cred512, credential_id, public_key, sign_count, device_name, reader, checked, synced, at)
    values (f.id, 'held', h, encode(sha512(convert_to(p_cred, 'UTF8')), 'hex'), p_cred, p_key, p_count,
        coalesce(nullif(left(btrim(p_device), 120), ''), 'This device'), rd, true, coalesce((p_facts ->> 'synced')::boolean, false),
        now());
  perform set_config('anexo.e298_door', old, true);
  perform public.first_event298('key.held', f.id, jsonb_build_object('alg', coalesce(p_key -> 'alg', p_key -> 'kty', 'null'::jsonb), 'reader', rd));
  return jsonb_build_object('ok', true, 'reader', rd);
end $$;
-- the plan stands on his account (E295 says so), now the key he made becomes the key of the account
create or replace function public.first_move298(p_user uuid, k256 text) returns jsonb language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare f public.signup_flows295;
k public.first_keys298;
old text := coalesce(current_setting('anexo.e298_door', true), '');
n int;
begin
  f := public.signup_flow295(k256);
  if f.id is null or p_user is null or f.joined_at is null or f.user_id is distinct from p_user then
    return public.first_no298('not_joined');
  end if;
  select * into k from public.first_keys298 x where x.flow = f.id and x.state = 'held' for update;
  if k.id is null then
    return jsonb_build_object('ok', true, 'moved', false, 'ready', exists (select 1 from public.first_keys298 x
        where x.flow = f.id and x.state = 'moved' and x.user_id = p_user));
  end if;
  insert into public.webauthn_credentials (user_id, credential_id, public_key, sign_count, device_name, last_used_at)
    values (p_user, k.credential_id, k.public_key, k.sign_count, k.device_name, now())
    on conflict (credential_id) do nothing;
  get diagnostics n = row_count;
  if n = 0 then
    perform public.first_dummy298(k.id, 'known elsewhere');
    return public.first_no298('this_key_is_known');
  end if;
  perform set_config('anexo.e298_door', 'on', true);
  update public.first_keys298 set state = 'moved', user_id = p_user, credential_id = null, public_key = null, ended_at = now() where id = k.id;
  perform set_config('anexo.e298_door', old, true);
  update public.trial_accounts set passkey_set = true, updated_at = now() where user_id = p_user;
  perform public.first_event298('key.moved', f.id, '{}');
  return jsonb_build_object('ok', true, 'moved', true, 'ready', true);
end $$;

-- he changed his mind before he paid (his word: MINDCHANGE KIYA): his key becomes a dummy at once and not after two days; a visit with a payment is never thrown away
create or replace function public.first_forget298(k256 text) returns jsonb language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare f public.signup_flows295;
st text;
k uuid;
old text := coalesce(current_setting('anexo.e298_door', true), '');
n int := 0;
begin
  f := public.signup_flow295(k256);
  if f.id is null then return public.first_no298('not_found'); end if;
  perform pg_advisory_xact_lock(hashtextextended('first_flow' || f.id::text, 0));
  st := public.signup_step295(f);
  if st in ('paid', 'payment_being_checked') then
    return public.first_no298('a_payment_stands_here');
  end if;
  if st = 'joined' then return public.first_no298('joined'); end if;
  for k in select x.id from public.first_keys298 x where x.flow = f.id and x.state = 'held' loop
    perform public.first_dummy298(k, 'he changed his mind');
    n := n + 1;
  end loop;
  perform set_config('anexo.e298_door', 'on', true);
  delete from public.first_asks298 a where a.flow = f.id;
  perform set_config('anexo.e298_door', old, true);
  if n > 0 then perform public.first_event298('visit.forgotten', f.id, '{}'); end if;
  return jsonb_build_object('ok', true, 'keys', n);
end $$;
-- the sign of his package for the page after the payment: "Basic is activated. Please sign in with your passkey."
create or replace function public.first_badge298(k256 text) returns jsonb language plpgsql stable security definer
  set search_path = pg_catalog, public as $$
declare f public.signup_flows295; st text;
begin
  f := public.signup_flow295(k256);
  if f.id is null then return public.first_no298('not_found'); end if;
  st := public.signup_step295(f);
  return jsonb_build_object(
    'ok', true,
    'plan', f.plan,                                                                        -- the page picks the logo and the colours of this package
    'name', coalesce((select l.label from public.package_ladder290 l where l.plan = f.plan), f.plan),
    'activated', st in ('paid', 'joined'),                                                 -- only a payment that E295 knows makes this true
    'has_account', st = 'joined',
    'has_key', exists (select 1 from public.first_keys298 k where k.flow = f.id and k.state in ('held', 'moved')),
    'reader', (select k.reader from public.first_keys298 k where k.flow = f.id and k.state in ('held', 'moved') order by k.at desc limit 1),
    'company', f.company);
end $$;

-- 5) WHO MAY MAKE AN ACCOUNT -----------------------------------------------------------------------------------------------------------------------------------------------------------
-- a paid plan (E295) or an open invitation; his test accounts and his family stand outside (E297)
create or replace function public.first_may298(k256 text, p_mail text, p_invite text) returns jsonb language plpgsql stable security definer
  set search_path = pg_catalog, public as $$
declare p public.first_policy298; f public.signup_flows295; st text;
begin
  select * into p from public.first_policy298 where id = 1;
  if p.pay_first is false or public.one_exempt297(p_mail) then
    return jsonb_build_object('ok', true, 'why', 'outside');
  end if;
  if coalesce(p_invite, '') ~ '^[0-9a-fA-F-]{36}$' and exists (select 1 from public.org_invitations i join public.organisations o on o.id = i.org_id
      where i.token = p_invite::uuid and i.status = 'pending' and i.expires_at > now() and o.deleted_at is null)
          then return jsonb_build_object('ok', true, 'why', 'invited'); end if;
  if coalesce(k256, '') ~ '^[0-9a-f]{64}$' then
    f := public.signup_flow295(k256);
    if f.id is not null then
      st := public.signup_step295(f);
      if st = 'paid' then
        return jsonb_build_object('ok', true, 'why', 'paid', 'has_key', exists (select 1 from public.first_keys298 k
            where k.flow = f.id and k.state = 'held'));
      end if;
      if st = 'payment_being_checked' then return public.first_no298('payment_being_checked'); end if;
      if st = 'joined' then return public.first_no298('plan_has_an_account'); end if;
    end if;
  end if;
  return public.first_no298('plan_first');
end $$;
-- before he pays: does this device already carry an account? p = the keyed hashes of the vault (E66)
create or replace function public.first_known298(p_signals jsonb) returns boolean language sql stable security definer
  set search_path = pg_catalog, public as $$
  select coalesce((select enforce from public.one_policy297 where id = 1), true)
    and exists (select 1 from public.identity_parse_signals(p_signals) s cross
        join lateral public.one_owners297('device_key', s.hmac) o where s.kind = 'device_key') $$;

-- 6) THE RECOVERY: THE PASSWORD AND THE LINK TOGETHER ---------------------------------------------------------------------------------------------------------------------------------
-- the password was right; E269 says whether the account lives with its passkey alone
create or replace function public.first_way298(p_user uuid) returns jsonb language plpgsql stable security definer
  set search_path = pg_catalog, public as $$
declare m jsonb; r record; begin
  m := public.signin_mode269(p_user, null);
  select a.email, a.hint into r from public.account_recovery a where a.user_id = p_user;
  if m ->> 'mode' is distinct from 'passkey_only' or (select link_first from public.first_policy298 where id = 1) is false then
    return jsonb_build_object('ok', true, 'way', 'direct', 'mode', m ->> 'mode');
  end if;
  if r.email is null then
    return jsonb_build_object('ok', true, 'way', 'direct', 'mode', m ->> 'mode', 'no_inbox', true);
  end if;
  return jsonb_build_object('ok', true, 'way', 'link', 'inbox', r.email, 'hint', r.hint);
end $$;
create or replace function public.first_link_new298(p_user uuid, p_token256 text, p_asker256 text) returns jsonb language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare old text := coalesce(current_setting('anexo.e298_door', true), '');
begin
  if p_user is null or coalesce(p_token256, '') !~ '^[0-9a-f]{64}$' or coalesce(p_asker256, '') !~ '^[0-9a-f]{64}$' then
    return public.first_no298('wrong_form');
  end if;
  perform pg_advisory_xact_lock(hashtextextended('first_link' || p_user::text, 0));
  if (select count(*) from public.first_links298 l where l.user_id = p_user and l.at > now() - interval '1 hour') >= 4 then
    perform public.first_event298('link.refused', p_user, jsonb_build_object('why', 'too many'));
    return public.first_no298('too_many_links');
    end if;
  perform set_config('anexo.e298_door', 'on', true);
  update public.first_links298 set until = now() where user_id = p_user and used_at is null and until > now(); -- only the newest link works
  insert into public.first_links298 (token256, asker256, user_id, at, until)
    values (p_token256, p_asker256, p_user, now(), now() + interval '15 minutes');
  perform set_config('anexo.e298_door', old, true);
  perform public.first_event298('link.asked', p_user, '{}');
  return jsonb_build_object('ok', true, 'minutes', 15);
end $$;
-- another browser may use the link only together with the password (p_proved = the account whose password was right just now)
create or replace function public.first_link_take298(p_token256 text, p_asker256 text,
    p_proved uuid default null) returns jsonb language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare l public.first_links298; old text := coalesce(current_setting('anexo.e298_door', true), ''); m text;
begin
  select * into l from public.first_links298 x where x.token256 = p_token256 for update;
  if l.token256 is null or l.used_at is not null or l.until <= now() or l.wrong >= 5 then
    return public.first_no298('link_is_over');
  end if;
  if l.asker256 is distinct from p_asker256 and p_proved is distinct from l.user_id then
    if p_proved is not null then
      perform set_config('anexo.e298_door', 'on', true);
      update public.first_links298 set wrong = wrong + 1 where token256 = l.token256;
      perform set_config('anexo.e298_door', old, true);
      perform public.first_event298('link.refused', l.user_id, jsonb_build_object('why', 'another account'));
      return public.first_no298('link_is_over');
    end if;
    return public.first_no298('other_browser');
  end if;
  select lower(u.email) into m from auth.users u where u.id = l.user_id;
  if m is null then return public.first_no298('link_is_over'); end if;
  perform set_config('anexo.e298_door', 'on', true);
  update public.first_links298 set used_at = now() where token256 = l.token256;
  perform set_config('anexo.e298_door', old, true);
  perform public.first_event298('link.used', l.user_id, jsonb_build_object('same_browser', l.asker256 is not distinct from p_asker256));
  return jsonb_build_object('ok', true, 'user', l.user_id, 'email', m);
end $$;

-- what happened with the recovery of his own account, for his own Account page: when, and whether it was the same browser; never a link
create or replace function public.first_history298(p_user uuid) returns jsonb language sql stable security definer
  set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', true, 'lines', coalesce(jsonb_agg(
      jsonb_build_object(
        'at', z.at,
        'what', case z.kind when 'link.asked' then 'A recovery link was asked for' when 'link.used'
            then 'A recovery link opened the account' else 'A recovery was refused' end,
        'same_browser', z.detail -> 'same_browser') order by z.seq desc), '[]'))
    from (select e.seq, e.at, e.kind, e.detail from public.first_events298 e
           where e.subject = p_user and e.kind in ('link.asked', 'link.used', 'link.refused') order by e.seq desc limit 20) z $$;
create index if not exists first_events298_subject on public.first_events298 (subject, seq desc);

-- 7) THE TWO MAILS OF billing@ ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- the payment tables are only read: nothing of this file can ever stand in the way of a payment
create or replace function public.first_mail_due298(p_limit int default 10) returns jsonb language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare p public.first_policy298;
old text := coalesce(current_setting('anexo.e298_door', true), '');
out jsonb;
busy boolean;
begin
  select * into p from public.first_policy298 where id = 1;
  busy := exists (select 1 from public.signup_flows295 f join public.billing_intents i on i.id = f.intent_id
      where f.joined_at is null and f.updated_at > now() - interval '2 hours' and i.state in ('open', 'paid', 'entitled', 'stuck'))
       or exists (select 1 from public.first_mails298 m where m.state = 'waiting' and m.next_at < now() + interval '1 minute');
  if p.mails is not true then
    return jsonb_build_object('ok', true, 'from', 'billing@anexomail.com', 'due', '[]'::jsonb, 'busy', false);
  end if;
  if not pg_try_advisory_xact_lock(hashtextextended('first_mails298', 0)) then
    return jsonb_build_object('ok', true, 'from', 'billing@anexomail.com', 'due', '[]'::jsonb, 'busy', true);
  end if;
  perform set_config('anexo.e298_door', 'on', true);
  insert into public.first_mails298 (kind, flow, addr256, address, next_at, at)
    select 'paid', f.id, public.first_hash298(lower(f.email)), lower(f.email), now(), now()
      from public.signup_flows295 f
      join public.billing_intents i on i.id = f.intent_id
     where f.created_at > now() - interval '35 days'
       and f.email is not null
       and i.state in ('paid', 'entitled')
       and coalesce(i.paid_at, i.updated_at) >= p.since
       and not exists (select 1 from public.first_mails298 m where m.kind = 'paid' and m.flow = f.id)
    on conflict do nothing;
  insert into public.first_mails298 (kind, flow, addr256, address, next_at, at)
    select 'active', f.id, public.first_hash298(z.a), z.a, now(), now()
      from public.signup_flows295 f
      join auth.users u on u.id = f.user_id
      left join public.account_recovery r on r.user_id = f.user_id
      cross join lateral (select distinct lower(x) a from unnest(array[coalesce(r.email, f.email), u.email::text]) x where x is not null) z
     where f.joined_at >= p.since
       and f.joined_at > now() - interval '3 days'
       and not exists (select 1 from public.first_mails298 m where m.kind = 'active' and m.flow = f.id and m.addr256 = public.first_hash298(z.a))
    on conflict do nothing;
  update public.first_mails298 set state = 'failed', note = 'nobody said how it ended' where state = 'waiting' and tries >= 8 and next_at <= now();
  with d as (select m.id from public.first_mails298 m where m.state = 'waiting' and m.next_at <= now()
      order by m.at limit least(greatest(coalesce(p_limit, 10), 1), 50) for update skip locked),
       u as (update public.first_mails298 m set tries = m.tries + 1, next_at = now() + interval '3 minutes' from d where m.id = d.id returning m.*)
  select coalesce(jsonb_agg(jsonb_build_object('id', u.id, 'kind', u.kind, 'to', u.address, 'person', f.person, 'company',
      f.company, 'plan', coalesce(l.label, f.plan), 'mail', x.email) order by u.at), '[]') into out
    from u join public.signup_flows295 f on f.id = u.flow
      left join public.package_ladder290 l on l.plan = f.plan
      left join auth.users x on x.id = f.user_id;
  perform set_config('anexo.e298_door', old, true);
  return jsonb_build_object('ok', true, 'from', 'billing@anexomail.com', 'due', out, 'busy', busy or out <> '[]'::jsonb);
end $$;
create or replace function public.first_mail_mark298(p_id uuid, p_ok boolean,
    p_note text default null) returns jsonb language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare m public.first_mails298; old text := coalesce(current_setting('anexo.e298_door', true), '');
begin
  select * into m from public.first_mails298 x where x.id = p_id for update;
  if m.id is null or m.state <> 'waiting' then return public.first_no298('not_waiting'); end if;
  perform set_config('anexo.e298_door', 'on', true);
  if p_ok then update public.first_mails298 set state = 'sent', sent_at = now(), address = null, note = null where id = m.id;
  else update public.first_mails298
    set state = case when m.tries >= 8 then 'failed' else 'waiting' end, next_at = now() + make_interval(mins => least(60, (2 ^ m.tries)::int)),
         note = left(replace(coalesce(p_note, ''), '@', ' at '), 200) where id = m.id; end if;
  perform set_config('anexo.e298_door', old, true);
  if p_ok or m.tries >= 8 then
    perform public.first_event298(case when p_ok then 'mail.sent' else 'mail.failed' end, m.flow, jsonb_build_object('kind', m.kind));
  end if;
  return jsonb_build_object('ok', true);
end $$;

-- 8) EVERY DAY, LISTS, SWITCHES, GUARD ----------------------------------------------------------------------------------------------------------------------------------------------------
-- nobody paid in time: his key becomes a dummy; old questions and links are forgotten; one line of the day goes into the system record
create or replace function public.first_day298() returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare p public.first_policy298;
k record;
n int := 0;
a int;
b int;
c int;
d date := (now() at time zone 'UTC')::date - 1;
old text := coalesce(current_setting('anexo.e298_door', true), '');
j jsonb;
begin
  perform pg_advisory_xact_lock(hashtextextended('first_day298', 0));
  select * into p from public.first_policy298 where id = 1;
  for k in select x.id
    from public.first_keys298 x
    join public.signup_flows295 f on f.id = x.flow
    where x.state = 'held'
    and x.at < now() - make_interval(hours => p.held_hours)
      and public.signup_step295(f) in ('details', 'over', 'checkout') limit 1000 for update of x skip locked loop
    perform public.first_dummy298(k.id, 'nobody paid'); n := n + 1;
  end loop;
  for k in select x.id
    from public.first_keys298 x
    where x.state = 'held'
    and not exists (select 1 from public.signup_flows295 f
        where f.id = x.flow) limit 1000 loop perform public.first_dummy298(k.id, 'the visit is gone'); n := n + 1; end loop;
  perform set_config('anexo.e298_door', 'on', true);
  delete from public.first_asks298 where until < now(); get diagnostics a = row_count;
  delete from public.first_links298 where at < now() - interval '2 days'; get diagnostics b = row_count;
  delete from public.first_refusals298 where day < (now() at time zone 'UTC')::date - 400;
  update public.first_mails298 set address = null where state = 'failed' and address is not null and at < now() - interval '3 days';
  get diagnostics c = row_count;
  perform set_config('anexo.e298_door', old, true);
  if exists (select 1 from public.org_system_ledger225 where kind = 'passkeyfirst.day' and subject = d::text) then
    return jsonb_build_object('ok', true, 'already', true, 'dummies', n);
  end if;
  j := jsonb_build_object('dummies', n, 'forgotten', a + b + c, 'lines', (select count(*) from public.first_events298),
      'head256', (select h256 from public.first_events298 order by seq desc limit 1),
    'head512', (select h512 from public.first_events298 order by seq desc limit 1), 'chain',
        public.first_verify298() -> 'ok', 'refused', (select coalesce(jsonb_object_agg(r.why, r.n), '{}')
        from public.first_refusals298 r where r.day = d),
    'open_walls', (select count(*) from public.first_drift298()));
  perform public.org_ledger_append225('passkeyfirst.day', d::text, j);
  return jsonb_build_object('ok', true, 'day', d, 'dummies', n, 'line', j);
end $$;
-- the older doors this file asks; it keeps no copy of any of them, so each must stand where it stood
create or replace function public.first_joins298() returns table (door text, file text, why text) language sql immutable
  set search_path = pg_catalog as $$
  values
    ('public.signup_flow295(text)',                     'E295', 'whose visit it is'),
    ('public.signup_step295(public.signup_flows295)',   'E295', 'whether he has paid'),
    ('public.signup_join295(uuid, text)',               'E295', 'the plan goes to his account'),
    ('public.signin_mode269(uuid, text)',               'E269', 'whether the account lives with its passkey alone'),
    ('public.one_exempt297(text)',                      'E297', 'who stands outside: test accounts and family'),
    ('public.one_exempt_user297(uuid)',                 'E297', 'the same, asked by account'),
    ('public.one_owners297(text, bytea)',               'E297', 'which account a device already carries'),
    ('public.identity_parse_signals(jsonb)',            'E66',  'the signals of a device, already keyed'),
    ('public.org_ledger_append225(text, text, jsonb)',  'E225', 'the record of installs and days') $$;
create or replace function public.first_drift298() returns table (what text) language sql stable security definer
  set search_path = pg_catalog, public as $$
  select t || ': the table is missing' from unnest(public.first_tables298()) t where to_regclass('public.' || t) is null
  union all select t || ': the row wall is not forced'
    from unnest(public.first_tables298()) t
    join pg_class c on c.oid = to_regclass('public.' || t)
    where not (c.relrowsecurity and c.relforcerowsecurity)
  union all select t || ': the deny rule is missing'
    from unnest(public.first_tables298()) t
    where not exists (select 1 from pg_policy p where p.polrelid = to_regclass('public.' || t) and p.polname = 'deny298' and not p.polpermissive)
  union all select t || ': the wall ' || w || ' is off'
    from unnest(public.first_tables298()) t
      cross join unnest(array['empty298', 'once298']) w
    where not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = w and g.tgenabled = 'A')
  union all select 'first_policy298: the rule has no line' where not exists (select 1 from public.first_policy298 where id = 1)
  union all select g.table_name || ': ' || g.grantee || ' has ' || g.privilege_type
    from information_schema.role_table_grants g
    where g.table_schema = 'public'
    and g.table_name = any (public.first_tables298())
    and g.grantee in ('PUBLIC', 'anon', 'authenticated', 'service_role')
  union all select p.proname || ': ' || r.rolname || ' may run it'
    from pg_proc p
      cross join pg_roles r
    where p.pronamespace = 'public'::regnamespace
    and p.proname ~ '^first_[a-z_]*298$'
    and r.rolname in ('anon', 'authenticated')
    and has_function_privilege(r.oid, p.oid, 'EXECUTE')
  union all select p.proname || ': service_role may run it'
    from pg_proc p
    where p.pronamespace = 'public'::regnamespace
    and p.proname ~ '^first_[a-z_]*298$'
    and not (p.proname = any (public.first_doors298()))
    and exists (select 1 from pg_roles where rolname = 'service_role')
    and has_function_privilege('service_role', p.oid, 'EXECUTE')
  union all select p.proname || ': the search path is open'
    from pg_proc p
    where p.pronamespace = 'public'::regnamespace
    and p.proname ~ '^first_[a-z_]*298$'
    and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) x where x like 'search_path=%')
  union all select j.door || ': the older door of ' || j.file || ' is missing (' || j.why || ')'
    from public.first_joins298() j
    where to_regprocedure(j.door) is null
  union all select d || ': the door is missing'
    from unnest(public.first_doors298()) d
    where not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = d) $$;
create or replace function public.first_census298() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('since', p.since, 'pay_first', p.pay_first, 'link_first', p.link_first, 'mails', p.mails,
      'held_hours', p.held_hours, 'keys', (select coalesce(jsonb_object_agg(state, n), '{}') from (select state, count(*) n
      from public.first_keys298 group by state) z),
    'readers', (select coalesce(jsonb_object_agg(reader, n), '{}') from (select reader, count(*) n from public.first_keys298
        where state <> 'dummy' group by reader) z),
    'refused_today', (select coalesce(jsonb_object_agg(r.why, r.n), '{}') from public.first_refusals298 r
        where r.day = (now() at time zone 'UTC')::date),
    'mails_by_state', (select coalesce(jsonb_object_agg(state, n), '{}') from (select state, count(*) n
        from public.first_mails298 group by state) z), 'chain', public.first_verify298() -> 'ok', 'drift', (select count(*)
        from public.first_drift298()),
    'accounts_without_a_passkey', (select count(*) from auth.users u where not public.one_exempt_user297(u.id)
        and not exists (select 1 from public.webauthn_credentials w where w.user_id = u.id)),
    'accounts_without_a_recovery_inbox', (select count(*) from auth.users u where not public.one_exempt_user297(u.id)
        and not exists (select 1 from public.account_recovery r where r.user_id = u.id))) from public.first_policy298 p
        where p.id = 1 $$;
-- "why can he not come in": the steps of one address as yes and no, for the owner of the database only
create or replace function public.first_why298(p_mail text) returns table (step text, answer text) language plpgsql stable security definer
  set search_path = pg_catalog, public as $$
declare u uuid; m text := lower(btrim(coalesce(p_mail, ''))); w jsonb;
begin
  select x.id into u from auth.users x where lower(x.email) = m;
  return query select 'an account with this address', case when u is null then 'no' else 'yes' end;
  return query select 'stands outside the rule (test account, family)', case when public.one_exempt297(m) then 'yes' else 'no' end;
  return query select 'visits started with this address', (select count(*)::text from public.signup_flows295 f where lower(f.email) = m);
  return query select 'visits with a payment', (select count(*)::text from public.signup_flows295 f where lower(f.email) = m
      and public.signup_step295(f) in ('paid', 'joined'));
  return query select 'a key waits for the payment', case when exists (select 1 from public.first_keys298 k
      join public.signup_flows295 f on f.id = k.flow where lower(f.email) = m and k.state = 'held') then 'yes' else 'no' end;
  if u is null then return; end if;
  w := public.first_way298(u);
  return query select 'passkeys on the account', (select count(*)::text from public.webauthn_credentials c where c.user_id = u);
  return query select 'recovery inbox', case when exists (select 1 from public.account_recovery a where a.user_id = u
      and a.email is not null) then 'yes' else 'no' end;
  return query select 'his recovery goes', case when w ->> 'way' = 'link' then 'password, then a link to the recovery inbox'
      else 'password, then a new passkey' end;
  return query select 'links asked for in the last hour', (select count(*)::text from public.first_links298 l
      where l.user_id = u and l.at > now() - interval '1 hour');
end $$;
-- the switches; only the owner of the database, each change is a line of the system record
create or replace function public.first_set298(p_pay_first boolean, p_link_first boolean, p_mails boolean,
    p_dry boolean default true) returns jsonb language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare was public.first_policy298; old text := coalesce(current_setting('anexo.e298_door', true), '');
begin
  if p_pay_first is null or p_link_first is null or p_mails is null then
    raise exception 'E298: say yes or no for all three' using errcode = 'P0E98';
  end if;
  select * into was from public.first_policy298 where id = 1 for update;
  if p_dry then return jsonb_build_object('ok', true, 'dry_run', true, 'before', to_jsonb(was)); end if;
  perform set_config('anexo.e298_door', 'on', true);
  update public.first_policy298 set pay_first = p_pay_first, link_first = p_link_first, mails = p_mails where id = 1;
  perform set_config('anexo.e298_door', old, true);
  perform public.org_ledger_append225('passkeyfirst.rule', 'E298', jsonb_build_object('pay_first', p_pay_first,
      'link_first', p_link_first, 'mails', p_mails, 'before', to_jsonb(was)));
  return jsonb_build_object('ok', true);
end $$;
create or replace function public.first_ddl_guard298() returns event_trigger language plpgsql security definer
  set search_path = pg_catalog, public as $$
declare r record; v text; pt text := '(first_[a-z_]*298|(deny|empty|once)298)';
begin
  if coalesce(current_setting('anexo.e298_install', true), '') = 'on'
    and pg_has_role(session_user, (select c.relowner from pg_class c where c.oid = 'public.first_policy298'::regclass), 'MEMBER') then
    return;
  end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ pt then
        raise exception 'E298 guard: % may not be dropped outside the E298 install', r.object_identity using errcode = 'P0E98';
      end if;
    end loop;
    return;
  end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.object_identity ~ pt then
      raise exception 'E298 guard: % on % is allowed only during the E298 install', r.command_tag, r.object_identity using errcode = 'P0E98';
    end if;
  end loop;
  if exists (select 1 from pg_event_trigger_ddl_commands() where command_tag in ('GRANT', 'ALTER TABLE', 'ALTER DEFAULT PRIVILEGES')) then
    select string_agg(d.what, '; ') into v from public.first_drift298() d where d.what ~ '(has |may run it|wall|deny rule|not forced)';
    if v is not null then
      raise exception 'E298 guard: this statement would open a right or a wall (%); it is refused', left(v, 300) using errcode = 'P0E98';
    end if;
  end if;
end $$;

-- 9) THE RULE GETS ITS LINE, RIGHTS, GUARD --------------------------------------------------------------------------------------------------------------------------------------------------
do $r$ declare t text; p record; ro text; begin
  perform set_config('anexo.e298_door', 'on', true);
  insert into public.first_policy298 (id, since, pay_first, link_first, mails, held_hours)
    values (1, now(), true, true, true, 48)
    on conflict (id) do nothing;
  perform set_config('anexo.e298_door', '', true);
  select string_agg('public.' || quote_ident(x), ', ') into t from unnest(public.first_tables298()) x;
  select 'public' || coalesce(', ' || string_agg(quote_ident(rolname), ', '), '') into ro
    from pg_roles
    where rolname in ('anon', 'authenticated', 'service_role');
  perform pg_temp.e298_ddl('revoke all on table ' || t || ' from ' || ro);
  select string_agg(x.oid::regprocedure::text, ', ') f, string_agg(x.oid::regprocedure::text,
      ', ') filter (where x.proname = any (public.first_doors298())) d into p
    from pg_proc x
    where x.pronamespace = 'public'::regnamespace
    and x.proname ~ '^first_[a-z_]*298$';
  perform pg_temp.e298_ddl('revoke all on function ' || p.f || ' from ' || ro);
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    perform pg_temp.e298_ddl('grant execute on function ' || p.d || ' to service_role');
  end if;
end $r$;
revoke all on function public.first_set298(boolean, boolean, boolean, boolean), public.first_event298(text, uuid, jsonb),
    public.first_dummy298(uuid, text), public.first_why298(text)
  from public;
do $g$ begin
  if not exists (select 1 from pg_event_trigger where evtname = 'first_ddl298') then
    create event trigger first_ddl298 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY',
        'ALTER POLICY', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION',
        'ALTER DEFAULT PRIVILEGES') execute function public.first_ddl_guard298();
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'first_drop298') then
    create event trigger first_drop298 on sql_drop execute function public.first_ddl_guard298();
  end if;
  alter event trigger first_ddl298 enable always; alter event trigger first_drop298 enable always;
exception when insufficient_privilege then raise warning 'E298: this role may not make the guard; every other wall stands';
end $g$;

-- 10) SELFTEST: made-up people, everything is rolled back --------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e298_ok(b boolean, what text) returns void language plpgsql as $t$ begin if b is not true
    then raise exception 'E298 selftest failed: %', what; end if; end $t$;
create or replace function pg_temp.e298_is(j jsonb, e text, what text) returns void language plpgsql as $t$ begin if j ->> 'error' is distinct
  from e then raise exception 'E298 selftest failed: % (got %)', what, left(j::text, 300); end if; end $t$;
create or replace function pg_temp.e298_no(stmt text,
    what text) returns void language plpgsql as $t$ begin begin execute stmt; exception when others
    then return; end; raise exception 'E298 selftest failed: % was not refused', what; end $t$;
create or replace function pg_temp.e298_pay(k text, k5 text, mail text, paid boolean) returns uuid language plpgsql as $t$
declare i uuid; pk text; amt numeric; r jsonb; begin
  select b.product_key, b.amount_gbp into pk, amt
    from public.billing_price_book b
    where b.kind = 'plan'
    and b.plan = 'business'
    and b.billing_cycle = 'monthly'
    and b.active;
  r := public.signup_open295(k, k5, jsonb_build_object('plan', 'business', 'cycle', 'monthly', 'person', 'Sara Khan',
      'company', 'E298 Test Ltd', 'email', mail, 'country', 'pk', 'zone', 'Asia/Karachi'));
  if not (r ->> 'ok')::boolean then
    raise exception 'E298 selftest: the visit did not start: %', r;
  end if;
  if paid is null then return null; end if;
  select g.intent_id into i from public.billing_guest_intent_open('plan', 'business', null, pk, 'prod_e298', 1, amt, 'GBP', mail) g;
  r := public.signup_checkout295(k, i);
  if paid then
    r := public.billing_paid_confirm250('evt_e298_' || left(k, 6), i, null, 'ord_e298_' || left(k, 6), null, 'prod_e298',
        null, (amt * 100)::bigint, 'GBP', now(), 'paid', 'live', 'arrived_via_event', 'selftest');
  end if;
  return i;
end $t$;
do $s$
declare a text := repeat('a8', 32);
a5 text := repeat('a8', 64);
b text := repeat('b8', 32);
b5 text := repeat('b8', 64);
u uuid := gen_random_uuid();
x uuid := gen_random_uuid();
r jsonb;
q text := repeat('c1', 32);
pk jsonb := '{"kty":"EC","alg":"ES256","x":"AA","y":"BB"}';
i uuid;
n int;
t1 text := repeat('d1', 32);
t2 text := repeat('d2', 32);
w1 text := repeat('e1', 32);
w2 text := repeat('e2', 32);
  ok jsonb := '{"checked": true, "attachment": "platform", "transports": ["internal"]}';
  c text := repeat('c8', 32);
  c5 text := repeat('c8', 64);
  g record;
  m text;
  inv uuid;
begin
  perform pg_temp.e298_ok((select count(*) from public.first_drift298()) = 0,
    'a wall, a right or a part is open: ' || coalesce((select string_agg(what, '; ') from public.first_drift298()), ''));
  perform pg_temp.e298_ok((select count(*) from public.one_drift297()) = 0 and (select count(*) from public.signup_drift295()) = 0,
    'E295 and E297 stand as they were');
  -- which reader: every way a browser can name it
  perform pg_temp.e298_ok(public.first_reader298('{"attachment": "platform"}') = 'this_device',
    'the laptop or the phone itself');
  perform pg_temp.e298_ok(public.first_reader298('{"transports": ["internal"]}') = 'this_device',
    'the device itself, named by its way');
  perform pg_temp.e298_ok(public.first_reader298('{"transports": ["hybrid", "internal"]}') = 'phone',
    'a phone beside the laptop');
  perform pg_temp.e298_ok(public.first_reader298('{"attachment": "cross-platform", "transports": ["hybrid"]}') = 'phone',
    'a phone, also when the browser calls it another device');
  perform pg_temp.e298_ok(public.first_reader298('{"attachment": "cross-platform", "transports": ["usb"]}') = 'machine',
    'a fingerprint machine on a cable');
  perform pg_temp.e298_ok(public.first_reader298('{"transports": ["nfc", "usb"]}') = 'machine', 'a key that is held near');
  perform pg_temp.e298_ok(public.first_reader298('{}') = 'this_device' and public.first_reader298(null) = 'this_device',
    'a browser that says nothing');
  -- and every mix of ways there is, against the same rule written in another form
  for g in select z.a, (select coalesce(jsonb_agg(w.w), '[]') from unnest(array['internal', 'hybrid', 'usb', 'nfc', 'ble',
      'smart-card']) with ordinality w(w, o) where (z.b >> (w.o::int - 1)) & 1 = 1) t, z.b
             from (values (null::text), ('platform'), ('cross-platform')) q(a) cross join lateral (select q.a, generate_series(0, 63) b) z loop
    perform pg_temp.e298_ok(public.first_reader298(jsonb_build_object('attachment', g.a, 'transports', g.t)) =
      case when g.a = 'platform' then 'this_device'
           when g.b & 2 = 2 then 'phone'
           when g.b & 1 = 1 then 'this_device'
           when g.b & 60 > 0 or g.a = 'cross-platform' then 'machine'
           else 'this_device' end, 'the reader of ' || g::text);
  end loop;
  -- the rule of E269 and the way of this file say the same for every account that stands here today (read only)
  for g in select au.id, public.signin_mode269(au.id, null) ->> 'mode' md, (select ar.email from public.account_recovery ar
      where ar.user_id = au.id) bx
    from auth.users au
    order by au.created_at desc limit 500 loop
    perform pg_temp.e298_ok((public.first_way298(g.id) ->> 'way') = case when g.md = 'passkey_only' and g.bx is not null
        and (select link_first from public.first_policy298 where id = 1) then 'link' else 'direct' end,
      'an account goes another way than E269 says');
  end loop;
  begin
    insert into auth.users (id, email, created_at) values (u, 'sara298@anexomail.com', now()), (x, 'other298@anexomail.com', now());
    -- the key before the payment
    perform pg_temp.e298_is(public.first_ask298(a, q, 'anexomail.com', 'https://anexomail.com'), 'not_found',
      'refused: a visit nobody started');
    perform pg_temp.e298_pay(a, a5, 'sara298@example.test', null);
    perform pg_temp.e298_pay(b, b5, 'late298@example.test', null);
    r := public.first_ask298(a, q, 'anexomail.com', 'https://anexomail.com');
    perform pg_temp.e298_ok((r ->> 'ok')::boolean and r ->> 'person' = 'Sara Khan',
      'the question for his device: ' || r::text);
    perform pg_temp.e298_is(public.first_take298(b, q), 'the_question_is_over', 'refused: the question of another visit');
    r := public.first_take298(a, q); perform pg_temp.e298_ok(r ->> 'rp_id' = 'anexomail.com', 'taken once');
    perform pg_temp.e298_is(public.first_take298(a, q), 'the_question_is_over', 'refused: the same answer a second time');
    perform public.first_ask298(a, repeat('c2', 32), 'anexomail.com', 'https://anexomail.com');
    perform set_config('anexo.e298_door', 'on', true);
    update public.first_asks298 set until = now() - interval '1 second' where challenge256 = repeat('c2', 32);
    perform set_config('anexo.e298_door', '', true);
    perform pg_temp.e298_is(public.first_take298(a, repeat('c2', 32)), 'the_question_is_over',
      'refused: an answer after five minutes');
    perform pg_temp.e298_is(public.first_keep298(a, 'short', pk, 0, 'x', ok), 'wrong_form', 'refused: a key that is no key');
    perform pg_temp.e298_ok((public.first_keep298(a, repeat('A', 43), pk, 0, 'Chrome on Windows', ok) ->> 'ok')::boolean,
      'his key is held');
    perform pg_temp.e298_is(public.first_keep298(b, repeat('A', 43), pk, 0, 'x', ok), 'this_key_is_known',
      'refused: one key for two people');
    r := public.first_keep298(a, repeat('B', 43), pk, 0, 'Chrome on Windows', ok);
    perform pg_temp.e298_ok((r ->> 'ok')::boolean and (select state = 'dummy' and public_key is null
        and credential_id is null from public.first_keys298 where cred256 = public.first_hash298(repeat('A', 43)))
        and (select state = 'held' from public.first_keys298 where cred256 = public.first_hash298(repeat('B', 43))),
      'made again: the first one is a dummy and only its hashes stay');
    perform pg_temp.e298_ok((public.first_keep298(b, repeat('C', 43), pk, 0, 'Phone', ok) ->> 'ok')::boolean,
      'the second visitor made one too');
    perform pg_temp.e298_is(public.first_keep298(b, repeat('D', 43), pk, 0, 'x', '{"checked": false}'), 'finger_not_checked',
      'refused: a key without a checked finger');
    perform pg_temp.e298_is(public.first_keep298(b, repeat('D', 43), pk, 0, 'x'), 'finger_not_checked',
      'refused: a key that says nothing about the finger');
    perform pg_temp.e298_ok((select r1.n from public.first_refusals298 r1 where r1.why = 'finger_not_checked'
        and r1.day = (now() at time zone 'UTC')::date) >= 2,
      'refusals are counted');
    -- he changed his mind
    perform pg_temp.e298_pay(c, c5, 'mind298@example.test', null);
    r := public.first_keep298(c, repeat('E', 43), pk, 0, 'Reader',
        '{"checked": true, "attachment": "cross-platform", "transports": ["usb"], "synced": false}');
    perform pg_temp.e298_ok(r ->> 'reader' = 'machine', 'a fingerprint machine is taken: ' || r::text);
    r := public.first_badge298(c);
    perform pg_temp.e298_ok(not (r ->> 'activated')::boolean and (r ->> 'has_key')::boolean and r ->> 'plan' = 'business',
      'nothing is activated before a payment: ' || r::text);
    r := public.first_forget298(c);
    perform pg_temp.e298_ok((r ->> 'keys')::int = 1 and (select state = 'dummy' and public_key is null
        from public.first_keys298 where cred256 = public.first_hash298(repeat('E', 43))),
      'he changed his mind: a dummy at once');
    perform pg_temp.e298_ok((public.first_forget298(c) ->> 'keys')::int = 0, 'asked twice, nothing more happens');
    perform pg_temp.e298_is(public.first_forget298(repeat('f9', 32)), 'not_found', 'refused: a visit nobody started');
    -- no account without a payment
    perform pg_temp.e298_is(public.first_may298(null, 'a298@anexomail.com', null), 'plan_first',
      'refused: an account without a plan');
    perform pg_temp.e298_is(public.first_may298(b, 'a298@anexomail.com', gen_random_uuid()::text), 'plan_first',
      'refused: a made-up invitation and no payment');
    perform pg_temp.e298_is(public.first_move298(u, a), 'not_joined', 'refused: the key moves before the plan is his');
    -- who stands outside: his test accounts (E297 says so), and a person whom a company invited
    select t.email into m from public.test_accounts t where public.one_exempt297(t.email) limit 1;
    if m is not null then
      perform pg_temp.e298_ok(public.first_may298(null, m, null) ->> 'why' = 'outside', 'a test account needs no payment');
    end if;
    begin
      insert into public.organisations (id, name, owner_id) values (x, 'E298 Test Ltd', x);
      insert into public.org_invitations (org_id, email, role, status, expires_at)
        values (x, 'guest298@example.test', 'member', 'pending', now() + interval '1 day') returning token into inv;
    exception when others then
      inv := null; -- a wall of the seats stood before the made-up company; the rest of the test goes on
      raise notice 'E298 selftest: no made-up invitation here (%)', sqlerrm;
    end;
    if inv is not null then
      perform pg_temp.e298_ok(public.first_may298(null, 'guest298@anexomail.com', inv::text) ->> 'why' = 'invited',
        'an invited person needs no payment');
      update public.org_invitations set expires_at = now() - interval '1 minute' where token = inv;
      perform pg_temp.e298_is(public.first_may298(null, 'guest298@anexomail.com', inv::text), 'plan_first',
        'refused: an invitation that is over');
    end if;
    -- the three switches, each alone, and each change is a line of the system record
    perform pg_temp.e298_ok((public.first_set298(false, true, true) ->> 'dry_run')::boolean and (select pay_first
        from public.first_policy298 where id = 1),
      'a dry run changes nothing');
    n := (select count(*) from public.org_system_ledger225 where kind = 'passkeyfirst.rule');
    perform public.first_set298(false, true, true, false);
    perform pg_temp.e298_ok(public.first_may298(null, 'a298@anexomail.com', null) ->> 'why' = 'outside',
      'the payment rule is off: a sign-up goes through');
    perform public.first_set298(true, false, true, false);
    perform pg_temp.e298_ok(public.first_way298(u) ->> 'way' = 'direct', 'the link rule is off: the way of E269 alone');
    perform public.first_set298(true, true, false, false);
    perform pg_temp.e298_ok(public.first_mail_due298(20) -> 'due' = '[]'::jsonb, 'the mails are off: nothing is due');
    perform public.first_set298(true, true, true, false);
    perform pg_temp.e298_ok((select count(*) from public.org_system_ledger225 where kind = 'passkeyfirst.rule') = n + 4,
      'four changes, four lines');
    perform pg_temp.e298_no('select public.first_set298(null, true, true, false)', 'refused: a switch without an answer');
    perform pg_temp.e298_no('update public.first_policy298 set pay_first = false',
      'refused: the rule is changed past its door');
    perform pg_temp.e298_no('delete from public.first_policy298', 'refused: the rule is taken away');
    perform pg_temp.e298_ok((select pay_first and link_first and mails from public.first_policy298 where id = 1),
      'all three are on again');
    i := pg_temp.e298_pay(a, a5, 'sara298@example.test', true);
    r := public.first_may298(a, 'sara298@anexomail.com', null);
    perform pg_temp.e298_ok(r ->> 'why' = 'paid' and (r ->> 'has_key')::boolean, 'he paid: ' || r::text);
    r := public.first_badge298(a);
    perform pg_temp.e298_ok((r ->> 'activated')::boolean and not (r ->> 'has_account')::boolean
        and r ->> 'name' = (select l.label from public.package_ladder290 l where l.plan = 'business'),
      'the sign of his package: ' || r::text);
    perform pg_temp.e298_is(public.first_forget298(a), 'a_payment_stands_here', 'refused: a paid visit is thrown away');
    -- the mail after the payment: once
    r := public.first_mail_due298(20);
    perform pg_temp.e298_ok((select count(*) = 1 and bool_and(y ->> 'kind' = 'paid') from jsonb_array_elements(r -> 'due') y
        where y ->> 'to' = 'sara298@example.test') and r ->> 'from' = 'billing@anexomail.com',
      'one mail after the payment: ' || r::text);
    perform pg_temp.e298_ok(not exists (select 1 from public.first_mails298 where addr256 = public.first_hash298('late298@example.test')),
      'who did not pay gets no mail');
    perform public.first_mail_mark298((select id from public.first_mails298 where kind = 'paid'
        and addr256 = public.first_hash298('sara298@example.test')), true);
    perform pg_temp.e298_ok(not exists (select 1 from jsonb_array_elements(public.first_mail_due298(20) -> 'due') y
        where y ->> 'to' = 'sara298@example.test') and (select state = 'sent' and address is null from public.first_mails298
        where addr256 = public.first_hash298('sara298@example.test')),
      'never twice, and the address is forgotten');
    -- the account: the key moves, two mails say that it is active
    perform pg_temp.e298_ok((public.signup_join295(u, a) ->> 'ok')::boolean, 'the plan is his');
    perform pg_temp.e298_is(public.first_move298(x, a), 'not_joined', 'refused: another account takes his key');
    r := public.first_move298(u, a);
    perform pg_temp.e298_ok((r ->> 'moved')::boolean and (select count(*) = 1 from public.webauthn_credentials
        where user_id = u and credential_id = repeat('B', 43)),
      'the key opens his account: ' || r::text);
    r := public.first_move298(u, a);
    perform pg_temp.e298_ok(not (r ->> 'moved')::boolean and (r ->> 'ready')::boolean and (select count(*) = 1
        from public.webauthn_credentials where user_id = u),
      'asked twice, moved once');
    perform pg_temp.e298_is(public.first_may298(a, 'second298@anexomail.com', null), 'plan_has_an_account',
      'refused: one payment, two accounts');
    r := public.first_mail_due298(20);
    perform pg_temp.e298_ok((select count(*) = 2 and bool_and(y ->> 'kind' = 'active')
        from jsonb_array_elements(r -> 'due') y where y ->> 'to' in ('sara298@example.test', 'sara298@anexomail.com')),
      'active: one to the recovery inbox, one to the new mailbox: ' || r::text);
    for n in 1..8 loop
      perform public.first_mail_mark298((select id from public.first_mails298 where kind = 'active'
          and addr256 = public.first_hash298('sara298@anexomail.com')), false, 'box of sara298@anexomail.com is full');
      perform set_config('anexo.e298_door', 'on', true);
      update public.first_mails298 set next_at = now() where state = 'waiting';
      perform set_config('anexo.e298_door', '', true);
      perform public.first_mail_due298(20);
    end loop;
    perform pg_temp.e298_ok((select state = 'failed' and position('@' in note) = 0 from public.first_mails298
        where kind = 'active' and addr256 = public.first_hash298('sara298@anexomail.com')),
      'a mail that can not be delivered stops after eight tries, its note carries no address');
    -- the recovery: password and link
    insert into public.account_recovery (user_id, kind, email, hint)
      values (u, 'gmail', 'sara298@example.test', 's***@example.test')
      on conflict do nothing;
    r := public.first_way298(u);
    perform pg_temp.e298_ok(r ->> 'way' = case when public.signin_mode269(u, null) ->> 'mode' = 'passkey_only' then 'link' else 'direct' end,
      'E269 decides who needs the link: ' || r::text);
    perform pg_temp.e298_ok((public.first_link_new298(u, t1, w1) ->> 'ok')::boolean, 'a link');
    perform pg_temp.e298_is(public.first_link_take298(t1, w2), 'other_browser',
      'refused: another browser without the password');
    perform pg_temp.e298_is(public.first_link_take298(t1, w2, x), 'link_is_over',
      'refused: another browser with the password of another account');
    perform pg_temp.e298_is(public.first_link_take298(t2, w1), 'link_is_over', 'refused: a made-up link');
    r := public.first_link_take298(t1, w1);
    perform pg_temp.e298_ok((r ->> 'user')::uuid = u and r ->> 'email' = 'sara298@anexomail.com', 'it opens his account');
    perform pg_temp.e298_is(public.first_link_take298(t1, w1), 'link_is_over', 'refused: the same link twice');
    perform public.first_link_new298(u, t2, w1); perform public.first_link_new298(u, repeat('d3', 32), w1);
    perform pg_temp.e298_is(public.first_link_take298(t2, w1), 'link_is_over', 'refused: an older link after a newer one');
    perform pg_temp.e298_ok((public.first_link_take298(repeat('d3', 32), w2, u) ->> 'ok')::boolean,
      'another device with the right password');
    perform public.first_link_new298(u, repeat('d4', 32), w1);
    perform pg_temp.e298_is(public.first_link_new298(u, repeat('d5', 32), w1), 'too_many_links',
      'refused: the fifth link of an hour');
    perform set_config('anexo.e298_door', 'on', true);
    update public.first_links298 set until = now() - interval '1 second' where token256 = repeat('d4', 32);
    perform set_config('anexo.e298_door', '', true);
    perform pg_temp.e298_is(public.first_link_take298(repeat('d4', 32), w1), 'link_is_over',
      'refused: a link after its fifteen minutes');
    r := public.first_history298(u);
    perform pg_temp.e298_ok(jsonb_array_length(r -> 'lines') between 5 and 20 and position('@' in r::text) = 0 and position(t1 in r::text) = 0,
      'his own history, without a link or an address: ' || left(r::text, 200));
    perform pg_temp.e298_ok(jsonb_array_length(public.first_history298(x) -> 'lines') = 0,
      'nobody sees the history of another person');
    perform pg_temp.e298_ok((select count(*) from public.first_why298('sara298@anexomail.com')) = 9 and (select count(*)
        from public.first_why298('nobody298@example.test')) = 5,
      'the steps of one address');
    -- nobody paid: a dummy
    perform set_config('anexo.e298_door', 'on', true);
    update public.first_keys298 set at = now() - interval '49 hours' where cred256 = public.first_hash298(repeat('C', 43));
    perform set_config('anexo.e298_door', '', true);
    perform public.first_day298();
    perform pg_temp.e298_ok((select state = 'dummy' and credential_id is null and public_key is null
        from public.first_keys298 where cred256 = public.first_hash298(repeat('C', 43))) and not exists (select 1
        from public.webauthn_credentials where credential_id = repeat('C', 43)),
      'who did not pay leaves only two hashes');
    -- the day a second time: no second line
    n := (select count(*) from public.org_system_ledger225 where kind = 'passkeyfirst.day');
    perform pg_temp.e298_ok((public.first_day298() ->> 'already')::boolean and (select count(*)
        from public.org_system_ledger225 where kind = 'passkeyfirst.day') = n,
      'one line for each day');
    perform pg_temp.e298_ok((select j.subject is not null and (j.payload ->> 'chain')::boolean
        from public.org_system_ledger225 j where j.kind = 'passkeyfirst.day' order by j.seq desc limit 1),
      'the day carries the head of the record');
    perform pg_temp.e298_no('update public.first_keys298 set state = ''held'' where state = ''dummy''',
      'refused: a dummy comes back');
    perform set_config('anexo.e298_door', 'on', true);
    perform pg_temp.e298_no('update public.first_keys298 set state = ''held'', credential_id = repeat(''C'', 43), public_key = ''{}'', ended_at = null where state = ''dummy''',
      'refused: a dummy comes back through the door');
    perform pg_temp.e298_no('delete from public.first_events298', 'refused: a line of the record is taken out');
    perform set_config('anexo.e298_door', '', true);
    perform pg_temp.e298_no('insert into public.first_links298 values (repeat(''f'', 64), repeat(''f'', 64), gen_random_uuid(), now(), now())',
      'refused: a link past its door');
    perform pg_temp.e298_no('truncate public.first_keys298', 'refused: the vault is emptied');
    perform pg_temp.e298_ok((public.first_verify298() ->> 'ok')::boolean and (select count(*) from public.first_events298
        where position('sara298' in detail::text) > 0) = 0,
      'the record verifies and carries no address');
    raise exception 'E298_ROLLBACK' using errcode = 'P0R98';
  exception when sqlstate 'P0R98' then null; end;
end $s$;

-- 11) THE INSTALL LINE AND THE SWITCH OFF ----------------------------------------------------------------------------------------------------------------------------------------------------
do $l$ begin
  if not exists (select 1 from public.org_system_ledger225 where kind = 'passkeyfirst.install') then
    perform public.org_ledger_append225('passkeyfirst.install', 'E298', jsonb_build_object('since', (select since
        from public.first_policy298 where id = 1), 'tables', to_jsonb(public.first_tables298())));
  end if;
end $l$;
do $sw$ begin perform set_config('anexo.e298_install', '', false); perform set_config('anexo.e298_door', '', false); end $sw$;
do $a$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'first_ddl298' and evtenabled = 'A') then
    perform pg_temp.e298_no('alter table public.first_keys298 disable trigger once298',
      'refused: the wall of the vault is switched off');
    perform pg_temp.e298_no('grant select on public.first_keys298 to authenticated',
      'refused: a browser right on the vault');
    perform pg_temp.e298_no('grant execute on function public.first_why298(text) to service_role',
      'refused: the steps of an address get a second door');
    perform pg_temp.e298_no('grant execute on function public.first_set298(boolean, boolean, boolean, boolean) to service_role',
      'refused: the switches get a second door');
    perform pg_temp.e298_no('alter function public.first_way298(uuid) set search_path = public', 'refused: the rule is changed past the install');
    perform pg_temp.e298_no('drop table public.first_events298', 'refused: the record is dropped');
  end if;
  perform pg_temp.e298_ok((select count(*) from public.first_drift298()) = 0 and (select count(*) from public.one_drift297()) = 0,
    'nothing is open at the end');
end $a$;
-- THE PRIVACY PAGE SAYS THE SAME IN ITS SENTENCE AND IN ITS TABLE (his 1 Jan 2027 06:20 word): the files of an appeal are deleted 90 days after the decision, E72 keeps
-- that day. 06:34: what belongs to the passkey is said as well (PF-27). A new text is a new version; the older one stays on record (E297). The WEB line that brings the page goes right after this file.
select public.agree_publish297('privacy', '2027-01-01.2', $privacy$# Privacy & account integrity
version 2027-01-01.2

One person, one account. ANEXOMAIL is a business mail and calendar service, and it only works if a person who has been removed for abuse cannot simply return under a new name.

## What we check
We compare each new sign-up with the accounts that already exist and with the records of people who have been blocked.
- Account details: your sign-in address, your recovery address and, if you subscribe, your payment method reference.
- Your recovery address is really yours: we send it a code, and the account opens only with that code.
- Your passkey: you can make it before you pay. Your fingerprint, your face and your PIN stay on your device and never reach us. We keep the public half of the key, which can only check a sign-in and can open nothing.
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
- Recovery needs two things: your password and a link that we send to your recovery address. The password alone opens nothing once you have a passkey, and we write to you after every recovery.

## How long we keep it
| What | How long |
| Device and browser records | 180 days |
| Network records | 30 days |
| Records tied to an address, recovery address or payment method | As long as the account. Deleted with it. |
| The code sent to your recovery address | It works for 15 minutes and is erased within two days |
| A passkey made before a payment that never came | Removed when you ask, or by itself within three days. Only a one-way mark of it stays, so that the same key is not used twice. |
| The link of an account recovery | It works once, for 15 minutes, and is erased within three days |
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
- Your right to appeal: every block can be appealed in writing, up to 20,000 characters, with up to five evidence files (screenshots, PDF, text, email or Office documents). Files are scanned and visible only to the reviewers who decide your appeal. Every reviewer download is logged, and the files are deleted 90 days after the decision.

## Fair use and your data on exit
- Marked for review: an unverified device used to reach 3 or more accounts, or to create 3 or more separate workspaces within 24 hours, is marked for review (excluding verified organization admins provisioning team seats).
- One written warning: a confirmed violation receives one written final warning before any account is blocked.
- Repeat violation: it blocks the account, and a severe pattern adds the device to the ban list so it cannot create new accounts.
- Your export: a blocked account keeps full export access for 72 hours. After that window the data is permanently deleted, as committed.
- Nobody else reads it: your conversations are never sent to any AI or third-party moderation service. File safety runs on our own infrastructure. The checks above never read the content of your mail or calendar.
$privacy$, false) ->> 'ok' as privacy_page_on_record;
select 'E298 installed' as result, public.first_census298() as census;
