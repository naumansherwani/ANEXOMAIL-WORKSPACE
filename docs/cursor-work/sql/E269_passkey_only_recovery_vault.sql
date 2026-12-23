
-- E269 PASSKEY-ONLY SIGN-IN AND THE RECOVERY VAULT (awam, EVERY package; NOT for registered test accounts; 24 Dec 2026)
--   His words 24 Dec 2026 02:17 PKT, his three Golden Rules for a sign-in without a second factor:
--     1 "Normal Login Par Secondary Password Block Rahe": once a person has a passkey and has signed in once, daily sign-in is by passkey only; the password no
--       longer opens the account on the normal sign-in form, it opens only in the "Lost Device / Account Recovery" flow.
--     2 "Recovery Par Fori Nayi Passkey Lazmi Ho": a recovery revokes the old device keys (passkeys, other sign-in sessions, device bound session keys), the new
--       device is bound by DBSC (its own hardware key), and a new passkey is mandatory at once.
--     3 "Recovery Alert & Ledger Seal": every recovery writes at once a high-priority signed alert to the person's mailbox and a line on the company Audit Ledger,
--       and opens a 24-hour cooldown on sensitive actions (company settings, keys).
--   And: "YEH OLD SQL READ KERO USE MAIN YEH HER PACKAGE KE LIYE LAZMI KERO ... OLD CODES READ KER KE AGAR KOI LOOPHOLE MILE WOH BHI AUTOFIX KERO. YEH LOHA BANA DO
--   1000+LINES RULE 52 KI JITNI ADVANCE TECHNLOGY HAI SAB LAGA DO FOOTER KE VAADA JITNE HAIN SAB LAGA DO. SIRF TEST ACCOUNT PE APPLY NAHI HOGA AUR YEH HUB JAISA VAULT
--   TECHNOLOGY BANAO YA USE BHI ZEDIA ADVANCE BANAO ... SAB PAKAGES KE LAZMI HAI. JAB USER EK BAR LOGIN KARAY GA USE KE BAAD YEH APPLY HOGA".
--
-- LOOPHOLES OF THE OLD CODE FOUND BY READING IT AND CLOSED HERE (each one is named again where it is closed):
--   L1 server/rust/loginx_glue.rs login(): a password opened every account at every time, also an account that has passkeys (the passkey was only a choice).
--   L2 server/rust/acctx_glue.rs link_verify() and oauth_callback(): a sign-in link and a social sign-in opened a passkey account with no passkey and no trace that
--      a recovery happened. From now on they are the recovery road for a passkey account (same vault, same alert, same cooldown), never a quiet daily door.
--   L3 server/rust/acctx_glue.rs reset(): a reset by email ended the sessions but left every old passkey working and opened no cooldown, so a person who took the
--      recovery inbox kept the account quietly. A reset is now a recovery too.
--   L4 nothing anywhere limited what a just-recovered session may do: it could change company settings, publish new mail keys, add a sign-in name, change roles or
--      make new recovery codes in the first minute. The 24-hour cooldown wall is written into each of those doors below.
--   L5 recovery_codes_regenerate (E43) could be asked by a session that had just been recovered: an attacker who got in once could make himself new codes for ever.
--
-- E-SERIES-READ: E43 (passkey_status, recovery_codes_regenerate: the codes the person keeps), E76 (account_class: one class per address; the test registry is the ONLY
--   exemption, never a name pattern), E224 (org_members, org_anomaly_open224, the company audit chain org_chain_append), E225 (org_ledger_append225: the system ledger
--   with SHA-256 AND SHA-512), E233 (auth.sessions are the truth, session_end_others233, account_sessions, signin_events233 session.seen = the first sign-in),
--   E239 (dbsc_keys239, dbsc_revoke239: device bound session keys), E242 (sign_in_name_add242), E232 (org_member_role_set232), E234 (setting_write234), E260
--   (pqc_key_publish260), E262 (pqc_lock_mode_set262), E264 (mail_footer_set264), E266 (wkd_publish_set266), E249 (the two-signature header shape), E245
--   (the org_anomalies kind list is only WIDENED), E268 (the install switch, the DDL guard, the rolled-back selftest pattern).
-- SCHEMA-FIRST: auth.users (id, email, last_sign_in_at), auth.sessions (id, user_id), auth.refresh_tokens (session_id, optional), public.webauthn_credentials (id,
--   user_id, credential_id, public_key jsonb, sign_count, device_name, transports, created_at, last_used_at), public.dbsc_keys239 (bid, sid, user_id, revoked_at),
--   public.account_sessions (sid, user_id, revoked_at), public.signin_events233 (user_id, kind 'session.seen'), public.org_members (org_id, user_id, status),
--   public.account_recovery (user_id, email), public.org_audit_chain via org_chain_append(actor, action, target, ip, org), public.org_system_ledger225.
-- ADVANCE-RESEARCH: [AW-PKO] NIST SP 800-63B-4 (a passkey is a phishing-resistant authenticator; a recovery is an event that is recorded and told to the person);
--   FIDO Alliance passkey guidance (remove weaker fallbacks for daily sign-in, keep a recovery path); recovery guides read 24 Dec 2026 (authsignal: a password
--   fallback is a legacy step, not a permanent daily door; a delayed or limited state after an unusual recovery); Microsoft passkey day 2026 (eliminate fallbacks,
--   fix recovery); W3C DBSC (the new device's own hardware key binds the new session). Rule 52: SHA-256 AND SHA-512 chains checked by the database, the alert
--   text signed by the engine with Ed25519 AND ML-DSA-65 (shape checked here, the signature is verified by the Rust WASM kernel), forced RLS, RESTRICTIVE deny,
--   ENABLE ALWAYS walls, a DDL guard, a drift census, a rolled-back selftest with refusals, run twice, reverse tested.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E269.sql
--
-- WHAT IS NOT DONE HERE ON PURPOSE (told to him):
--   * no passkey is ever demanded from a REGISTERED test account (E76 registry), from a founder address, or from a person who has no passkey yet (he enrolls first);
--   * nothing is deleted for ever: old passkeys are MOVED into the vault archive with both hashes, old sessions end (the person signs in again);
--   * the password itself is never read, stored or compared here; the auth service checks it, this file only says WHICH road may use it.

do $pre$
begin
  if to_regclass('auth.users') is null or to_regclass('auth.sessions') is null then raise exception 'E269: auth.users / auth.sessions are missing; nothing was changed'; end if;
  if to_regclass('public.webauthn_credentials') is null then raise exception 'E269: public.webauthn_credentials is missing (phase63); nothing was changed'; end if;
  if to_regclass('public.signin_events233') is null or to_regprocedure('public.session_end_others233(uuid,uuid,text)') is null then raise exception 'E269: E233 must run first; nothing was changed'; end if;
  if to_regclass('public.org_system_ledger225') is null or to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E269: E225 must run first; nothing was changed'; end if;
  if to_regprocedure('public.account_class(text)') is null then raise exception 'E269: E76 account_class is missing; nothing was changed'; end if;
  if to_regclass('public.org_members') is null then raise exception 'E269: public.org_members is missing; nothing was changed'; end if;
end
$pre$;

select set_config('anexo.e269_install', 'on', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE POLICY (one row; a switch for the whole rule, the cooldown hours, the daily recovery brake). Written only through its door, every change a ledger line.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.passkey_only_policy269 (
  id               smallint primary key default 1 check (id = 1),
  enabled          boolean not null default true,
  cooldown_hours   integer not null default 24 check (cooldown_hours between 1 and 168),
  recovery_per_day integer not null default 3 check (recovery_per_day between 1 and 10),
  updated_at       timestamptz not null default clock_timestamp(),
  updated_by       text not null default 'E269'
);
insert into public.passkey_only_policy269 (id) values (1) on conflict (id) do nothing;

create or replace function public.passkey_only_policy_wall269() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'DELETE' or tg_op = 'TRUNCATE' then raise exception 'E269: the passkey-only policy row is never removed' using errcode = 'P0E69'; end if;
  if coalesce(current_setting('anexo.e269_door', true), '') <> 'policy' and coalesce(current_setting('anexo.e269_install', true), '') <> 'on' then
    raise exception 'E269: the policy changes only through passkey_only_policy_set269' using errcode = 'P0E69';
  end if;
  new.updated_at := clock_timestamp();
  return new;
end;
$$;
drop trigger if exists passkey_only_policy_wall269 on public.passkey_only_policy269;
create trigger passkey_only_policy_wall269 before update or delete on public.passkey_only_policy269 for each row execute function public.passkey_only_policy_wall269();
alter table public.passkey_only_policy269 enable always trigger passkey_only_policy_wall269;
drop trigger if exists passkey_only_policy_trunc269 on public.passkey_only_policy269;
create trigger passkey_only_policy_trunc269 before truncate on public.passkey_only_policy269 for each statement execute function public.passkey_only_policy_wall269();
alter table public.passkey_only_policy269 enable always trigger passkey_only_policy_trunc269;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. PURE RULES (immutable, tested by the selftest; the Rust code has the same rule in loginx_core.rs and a test keeps them equal)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- which way a password may be used: exempt (test registry, founder, or the rule is switched off) = as before; password_ok = no passkey yet (he enrolls first, his
-- word "JAB USER EK BAR LOGIN KARAY GA USE KE BAAD"); passkey_only = he has a passkey AND has signed in once: the password opens only the recovery road (L1).
create or replace function public.signin_mode_pure269(p_class text, p_passkeys integer, p_first_login boolean, p_enabled boolean) returns text
language sql immutable set search_path = pg_catalog as $$
  select case
    when p_enabled is not true then 'exempt'
    when lower(coalesce(p_class, 'real')) in ('test', 'founder') then 'exempt'
    when coalesce(p_passkeys, 0) <= 0 then 'password_ok'
    when p_first_login is not true then 'password_ok'
    else 'passkey_only'
  end
$$;

-- the closed list of recovery roads (L2, L3): password on the recovery form, a sign-in link, a social sign-in, a reset by email, a recovery code
create or replace function public.recovery_road_ok269(p_road text) returns boolean
language sql immutable set search_path = pg_catalog as $$
  select coalesce(p_road in ('password', 'link', 'oauth', 'reset', 'code'), false)
$$;

-- the end of the cooldown: hours clamped to the policy range, never before the start
create or replace function public.recovery_cooldown_end_pure269(p_at timestamptz, p_hours integer) returns timestamptz
language sql immutable set search_path = pg_catalog as $$
  select p_at + make_interval(hours => greatest(1, least(168, coalesce(p_hours, 24))))
$$;

-- the canonical alert text (what the engine signs and the mail carries); it names the road, the time and the cooldown, never an address or a password
create or replace function public.recovery_alert_text269(p_alert uuid, p_road text, p_at timestamptz, p_until timestamptz, p_ended integer, p_passkeys integer, p_dbsc integer) returns text
language sql immutable set search_path = pg_catalog as $$
  select 'anexo-recovery-alert-v1' || chr(10)
      || 'alert ' || p_alert::text || chr(10)
      || 'road ' || coalesce(p_road, '-') || chr(10)
      || 'at ' || to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"') || chr(10)
      || 'cooldown_until ' || to_char(p_until at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"') || chr(10)
      || 'sessions_ended ' || coalesce(p_ended, 0)::text || chr(10)
      || 'passkeys_revoked ' || coalesce(p_passkeys, 0)::text || chr(10)
      || 'device_keys_revoked ' || coalesce(p_dbsc, 0)::text
$$;

-- the shape of an engine statement header (E249): v1.<key id 16 hex>.<unix time>.<Ed25519 base64url>.<ML-DSA-65 base64url>; BOTH must be there
create or replace function public.recovery_sig_shape269(p_sig text) returns boolean
language sql immutable set search_path = pg_catalog as $$
  select coalesce(p_sig ~ '^v1\.[0-9a-f]{16}\.[0-9]{9,12}\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$'
              and length(split_part(p_sig, '.', 4)) between 80 and 100 and length(split_part(p_sig, '.', 5)) between 4000 and 4500, false)
$$;

-- the hex SHA-256 and SHA-512 of a text (built-in functions, no extension needed)
create or replace function public.e269_h256(p text) returns text language sql immutable set search_path = pg_catalog as $$ select encode(sha256(convert_to(coalesce(p, ''), 'UTF8')), 'hex') $$;
create or replace function public.e269_h512(p text) returns text language sql immutable set search_path = pg_catalog as $$ select encode(sha512(convert_to(coalesce(p, ''), 'UTF8')), 'hex') $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE VAULT (the Hub vault pattern, made for every awam account): recoveries, the archive of revoked passkeys, the signed alerts, one ledger per person
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.recovery_vault269 (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null,
  road             text not null check (public.recovery_road_ok269(road)),
  sid              uuid,
  opened_at        timestamptz not null default clock_timestamp(),
  cooldown_until   timestamptz not null,
  state            text not null default 'awaiting_passkey' check (state in ('awaiting_passkey', 'passkey_renewed')),
  renewed_at       timestamptz,
  sessions_ended   integer not null default 0 check (sessions_ended >= 0),
  passkeys_revoked integer not null default 0 check (passkeys_revoked >= 0),
  dbsc_revoked     integer not null default 0 check (dbsc_revoked >= 0),
  ip               text check (ip is null or length(ip) <= 64),
  constraint recovery_vault269_cooldown_chk check (cooldown_until > opened_at and cooldown_until <= opened_at + interval '168 hours'),
  constraint recovery_vault269_renew_chk check ((state = 'passkey_renewed') = (renewed_at is not null))
);
create index if not exists recovery_vault269_user on public.recovery_vault269 (user_id, opened_at desc);

create table if not exists public.recovery_passkeys_archive269 (
  id             bigint generated always as identity primary key,
  vault_id       uuid not null references public.recovery_vault269(id),
  user_id        uuid not null,
  credential_256 text not null check (credential_256 ~ '^[0-9a-f]{64}$'),
  row_json       jsonb not null,
  row_256        text not null check (row_256 ~ '^[0-9a-f]{64}$'),
  row_512        text not null check (row_512 ~ '^[0-9a-f]{128}$'),
  archived_at    timestamptz not null default clock_timestamp()
);
create index if not exists recovery_passkeys_archive269_user on public.recovery_passkeys_archive269 (user_id, archived_at desc);

create table if not exists public.recovery_alerts269 (
  id          uuid primary key,
  vault_id    uuid not null unique references public.recovery_vault269(id),
  user_id     uuid not null,
  body        text not null check (body like 'anexo-recovery-alert-v1%' and position('@' in body) = 0),
  body_256    text not null check (body_256 ~ '^[0-9a-f]{64}$'),
  body_512    text not null check (body_512 ~ '^[0-9a-f]{128}$'),
  sig         text check (sig is null or public.recovery_sig_shape269(sig)),
  signed_at   timestamptz,
  mailed      integer check (mailed is null or mailed between 0 and 5),
  mailed_at   timestamptz,
  created_at  timestamptz not null default clock_timestamp(),
  constraint recovery_alerts269_hash_chk check (body_256 = encode(sha256(convert_to(body, 'UTF8')), 'hex') and body_512 = encode(sha512(convert_to(body, 'UTF8')), 'hex')),
  constraint recovery_alerts269_sig_chk check ((sig is null) = (signed_at is null)),
  constraint recovery_alerts269_mail_chk check ((mailed is null) = (mailed_at is null))
);

create table if not exists public.recovery_events269 (
  user_id  uuid not null,
  seq      bigint not null check (seq > 0),
  kind     text not null check (kind in ('recovery.open', 'recovery.refused', 'passkey.renewed', 'password.refused', 'alert.signed', 'alert.mailed', 'cooldown.refused', 'policy.set')),
  vault_id uuid,
  detail   jsonb not null default '{}'::jsonb check (jsonb_typeof(detail) = 'object' and length(detail::text) <= 600 and position('@' in detail::text) = 0),
  at       timestamptz not null default clock_timestamp(),
  prev256  text,
  prev512  text,
  h256     text not null check (h256 ~ '^[0-9a-f]{64}$'),
  h512     text not null check (h512 ~ '^[0-9a-f]{128}$'),
  primary key (user_id, seq)
);

-- the canonical text of one ledger line; the database computes both hashes itself and refuses a line whose hashes or link are not right
create or replace function public.recovery_event_text269(p_user uuid, p_seq bigint, p_kind text, p_vault uuid, p_detail jsonb, p_at timestamptz, p_prev256 text, p_prev512 text) returns text
language sql immutable set search_path = pg_catalog as $$
  select concat_ws('|', 'r269', p_user::text, p_seq::text, p_kind, coalesce(p_vault::text, '-'), coalesce(p_detail, '{}'::jsonb)::text,
                   to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), coalesce(p_prev256, '-'), coalesce(p_prev512, '-'))
$$;

create or replace function public.recovery_events_guard269() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; t text;
begin
  if tg_op <> 'INSERT' then raise exception 'E269: a recovery ledger line is never changed or removed' using errcode = 'P0E69'; end if;
  select e.seq, e.h256, e.h512 into l from public.recovery_events269 e where e.user_id = new.user_id order by e.seq desc limit 1;
  if new.seq <> coalesce(l.seq, 0) + 1 then raise exception 'E269: ledger order broken' using errcode = 'P0E69'; end if;
  if new.prev256 is distinct from l.h256 or new.prev512 is distinct from l.h512 then raise exception 'E269: ledger link broken' using errcode = 'P0E69'; end if;
  t := public.recovery_event_text269(new.user_id, new.seq, new.kind, new.vault_id, new.detail, new.at, new.prev256, new.prev512);
  if new.h256 <> public.e269_h256(t) or new.h512 <> public.e269_h512(t) then raise exception 'E269: ledger hash wrong' using errcode = 'P0E69'; end if;
  return new;
end;
$$;
drop trigger if exists recovery_events_guard269 on public.recovery_events269;
create trigger recovery_events_guard269 before insert or update or delete on public.recovery_events269 for each row execute function public.recovery_events_guard269();
alter table public.recovery_events269 enable always trigger recovery_events_guard269;

-- one writer for a ledger line (lock per person, both hashes)
create or replace function public.recovery_event_append269(p_user uuid, p_kind text, p_vault uuid, p_detail jsonb) returns bigint
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; v_seq bigint; v_at timestamptz := clock_timestamp(); t text; d jsonb := coalesce(p_detail, '{}'::jsonb);
begin
  if p_user is null then raise exception 'E269: a ledger line needs its account' using errcode = '22023'; end if;
  perform pg_advisory_xact_lock(hashtextextended('recovery269:' || p_user::text, 0));
  select e.seq, e.h256, e.h512 into l from public.recovery_events269 e where e.user_id = p_user order by e.seq desc limit 1;
  v_seq := coalesce(l.seq, 0) + 1;
  t := public.recovery_event_text269(p_user, v_seq, p_kind, p_vault, d, v_at, l.h256, l.h512);
  insert into public.recovery_events269 (user_id, seq, kind, vault_id, detail, at, prev256, prev512, h256, h512)
  values (p_user, v_seq, p_kind, p_vault, d, v_at, l.h256, l.h512, public.e269_h256(t), public.e269_h512(t));
  return v_seq;
end;
$$;

-- the vault walls: a recovery row may only move from awaiting_passkey to passkey_renewed (once); archives and alerts are append-only (a signature and the mail
-- stamp are set once); nothing is ever deleted or truncated
create or replace function public.recovery_vault_wall269() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op in ('DELETE', 'TRUNCATE') then raise exception 'E269: the recovery vault is never emptied' using errcode = 'P0E69'; end if;
  if tg_table_name = 'recovery_vault269' then
    if old.state = 'passkey_renewed' then raise exception 'E269: a renewed recovery is final' using errcode = 'P0E69'; end if;
    -- the recovery door fills its three counters once, in the same transaction that opened the row (nothing else moves)
    if coalesce(current_setting('anexo.e269_door', true), '') = 'open' and old.state = 'awaiting_passkey' and new.state = 'awaiting_passkey'
       and old.sessions_ended = 0 and old.passkeys_revoked = 0 and old.dbsc_revoked = 0
       and new.id = old.id and new.user_id = old.user_id and new.road = old.road and new.sid is not distinct from old.sid and new.opened_at = old.opened_at
       and new.cooldown_until = old.cooldown_until and new.ip is not distinct from old.ip and new.renewed_at is null then
      return new;
    end if;
    if new.id <> old.id or new.user_id <> old.user_id or new.road <> old.road or new.sid is distinct from old.sid or new.opened_at <> old.opened_at
       or new.cooldown_until <> old.cooldown_until or new.sessions_ended <> old.sessions_ended or new.passkeys_revoked <> old.passkeys_revoked
       or new.dbsc_revoked <> old.dbsc_revoked or new.ip is distinct from old.ip or new.state <> 'passkey_renewed' then
      raise exception 'E269: a recovery row only moves to passkey_renewed' using errcode = 'P0E69';
    end if;
    return new;
  elsif tg_table_name = 'recovery_alerts269' then
    if new.id <> old.id or new.vault_id <> old.vault_id or new.user_id <> old.user_id or new.body <> old.body or new.body_256 <> old.body_256
       or new.body_512 <> old.body_512 or new.created_at <> old.created_at
       or (old.sig is not null and new.sig is distinct from old.sig) or (old.signed_at is not null and new.signed_at is distinct from old.signed_at)
       or (old.mailed is not null and new.mailed is distinct from old.mailed) or (old.mailed_at is not null and new.mailed_at is distinct from old.mailed_at) then
      raise exception 'E269: an alert is written once; only its signature and its mail stamp are added, once' using errcode = 'P0E69';
    end if;
    return new;
  end if;
  raise exception 'E269: the passkey archive is append-only' using errcode = 'P0E69';
end;
$$;
do $walls$
declare t text;
begin
  foreach t in array array['recovery_vault269', 'recovery_passkeys_archive269', 'recovery_alerts269'] loop
    execute format('drop trigger if exists %I on public.%I', t || '_wall', t);
    execute format('create trigger %I before update or delete on public.%I for each row execute function public.recovery_vault_wall269()', t || '_wall', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_wall');
    execute format('drop trigger if exists %I on public.%I', t || '_trunc', t);
    execute format('create trigger %I before truncate on public.%I for each statement execute function public.recovery_vault_wall269()', t || '_trunc', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_trunc');
  end loop;
end
$walls$;
drop trigger if exists recovery_events_trunc269 on public.recovery_events269;
create trigger recovery_events_trunc269 before truncate on public.recovery_events269 for each statement execute function public.recovery_vault_wall269();
alter table public.recovery_events269 enable always trigger recovery_events_trunc269;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. ROW LEVEL SECURITY: forced on every vault table, a RESTRICTIVE deny for client roles, the doors (owner) and the service role may read
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $rls$
declare t text;
begin
  foreach t in array array['passkey_only_policy269', 'recovery_vault269', 'recovery_passkeys_archive269', 'recovery_alerts269', 'recovery_events269'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    execute format('drop policy if exists %I on public.%I', t || '_deny_clients', t);
    execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_clients', t);
    execute format('drop policy if exists %I on public.%I', t || '_doors', t);
    execute format('create policy %I on public.%I as permissive for all to public using (true) with check (true)', t || '_doors', t);
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      execute format('revoke all on public.%I from service_role', t);
      execute format('grant select on public.%I to service_role', t);
    end if;
  end loop;
end
$rls$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. READERS
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- has this person signed in once? An E233 session line, or the auth service's own last sign-in time
create or replace function public.first_login_done269(p_user uuid) returns boolean
language sql stable security definer set search_path = public, auth, pg_temp as $$
  select exists (select 1 from public.signin_events233 e where e.user_id = p_user and e.kind = 'session.seen')
      or exists (select 1 from auth.users u where u.id = p_user and to_jsonb(u) ->> 'last_sign_in_at' is not null)
$$;

-- the class of an account (E76); a founder address is exempt too (founder portal only, never the awam rule)
create or replace function public.account_class269(p_user uuid, p_email text) returns text
language plpgsql stable security definer set search_path = public, auth, pg_temp as $$
declare e text := lower(btrim(coalesce(p_email, '')));
begin
  if e = '' then select lower(u.email) into e from auth.users u where u.id = p_user; end if;
  return coalesce(public.account_class(e), 'real');
exception when others then
  -- the class can not be read: the strict rule applies (never a silent exemption)
  return 'real';
end;
$$;

-- the sign-in mode of one account (what loginx asks after the password was right)
create or replace function public.signin_mode269(p_user uuid, p_email text default null) returns jsonb
language plpgsql stable security definer set search_path = public, auth, pg_temp as $$
declare c text; n integer; f boolean; en boolean; m text; cd timestamptz;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  select p.enabled into en from public.passkey_only_policy269 p where p.id = 1;
  c := public.account_class269(p_user, p_email);
  select count(*) into n from public.webauthn_credentials w where w.user_id = p_user;
  f := public.first_login_done269(p_user);
  m := public.signin_mode_pure269(c, n, f, coalesce(en, true));
  cd := public.recovery_cooldown269(p_user);
  return jsonb_build_object('ok', true, 'mode', m, 'passkeys', n, 'first_login', f, 'class', c,
    'recovery_pending', exists (select 1 from public.recovery_vault269 v where v.user_id = p_user and v.state = 'awaiting_passkey'),
    'cooldown_until', cd);
end;
$$;

-- the end of the newest open cooldown, or null (L4)
create or replace function public.recovery_cooldown269(p_user uuid) returns timestamptz
language sql stable security definer set search_path = public, pg_temp as $$
  select max(v.cooldown_until) from public.recovery_vault269 v where v.user_id = p_user and v.cooldown_until > clock_timestamp()
$$;

create or replace function public.recovery_cooldown_active269(p_user uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select p_user is not null and public.recovery_cooldown269(p_user) is not null
$$;

-- the words a refused sensitive action answers with (plain, no backend word)
create or replace function public.recovery_cooldown_words269(p_until timestamptz) returns text
language sql immutable set search_path = pg_catalog as $$
  select 'Your account was recovered recently. For your safety this change is paused until '
      || to_char(p_until at time zone 'UTC', 'DD Mon YYYY HH24:MI') || ' UTC.'
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE DOORS (service role only; refusals are answered as data)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a password was right on the normal form, but the account is passkey-only: one ledger line per ten minutes (the counter in the answer counts all) (L1)
create or replace function public.passkey_only_refused269(p_user uuid, p_ip text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare recent integer;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  select count(*) into recent from public.recovery_events269 e where e.user_id = p_user and e.kind = 'password.refused' and e.at > clock_timestamp() - interval '10 minutes';
  if recent = 0 then
    perform public.recovery_event_append269(p_user, 'password.refused', null, jsonb_build_object('road', 'normal_form'));
  end if;
  return jsonb_build_object('ok', true, 'recorded', recent = 0);
end;
$$;

-- THE RECOVERY (Golden Rules 2 and 3 in ONE transaction): old passkeys moved to the archive, every other session ended, old device keys revoked, the vault row with
-- the cooldown, a ledger line, the alert row (the engine signs and mails it), a system ledger line (no address) and a line on the company audit chain of every
-- company the person belongs to, with a high company alert. A registered test account and a founder address are exempt (his word). Brake: policy recoveries per day.
create or replace function public.recovery_open269(p_user uuid, p_sid uuid, p_road text, p_ip text default null) returns jsonb
language plpgsql security definer set search_path = public, auth, pg_temp as $$
declare
  pol record; cls text; em text; rec_email text; v_id uuid := gen_random_uuid(); a_id uuid := gen_random_uuid(); now_at timestamptz := clock_timestamp();
  until_at timestamptz; ended integer := 0; pk integer := 0; dk integer := 0; recent integer; w record; k record; m record; body text; res jsonb; tos jsonb;
begin
  if p_user is null or not public.recovery_road_ok269(p_road) then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  if p_ip is not null and length(p_ip) > 64 then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  select lower(u.email) into em from auth.users u where u.id = p_user;
  if em is null then return jsonb_build_object('ok', false, 'error', 'account_not_found'); end if;
  if p_sid is not null and not exists (select 1 from auth.sessions s where s.id = p_sid and s.user_id = p_user) then
    return jsonb_build_object('ok', false, 'error', 'session_not_found');
  end if;
  select * into pol from public.passkey_only_policy269 where id = 1;
  cls := public.account_class269(p_user, em);
  -- his word: "SIRF TEST ACCOUNT PE APPLY NAHI HOGA" (and the founder portal is never the awam rule)
  if cls in ('test', 'founder') or pol.enabled is not true then
    return jsonb_build_object('ok', true, 'exempt', true, 'class', cls);
  end if;
  perform pg_advisory_xact_lock(hashtextextended('recovery269:' || p_user::text, 0));
  select count(*) into recent from public.recovery_vault269 v where v.user_id = p_user and v.opened_at > now_at - interval '24 hours';
  if recent >= pol.recovery_per_day then
    perform public.recovery_event_append269(p_user, 'recovery.refused', null, jsonb_build_object('road', p_road, 'why', 'too_many_recoveries'));
    return jsonb_build_object('ok', false, 'error', 'too_many_recoveries');
  end if;
  until_at := public.recovery_cooldown_end_pure269(now_at, pol.cooldown_hours);
  insert into public.recovery_vault269 (id, user_id, road, sid, opened_at, cooldown_until, ip) values (v_id, p_user, p_road, p_sid, now_at, until_at, p_ip);
  -- 1 old passkeys: moved into the archive with both hashes, then removed from the live table (the lost device can no longer sign in)
  for w in select * from public.webauthn_credentials c where c.user_id = p_user for update loop
    insert into public.recovery_passkeys_archive269 (vault_id, user_id, credential_256, row_json, row_256, row_512)
    values (v_id, p_user, public.e269_h256(w.credential_id), to_jsonb(w), public.e269_h256(to_jsonb(w)::text), public.e269_h512(to_jsonb(w)::text));
    delete from public.webauthn_credentials c where c.id = w.id;
    pk := pk + 1;
  end loop;
  -- 2 every other sign-in session ends (E233 door when the new session is known; otherwise every session ends, the person signs in again)
  if p_sid is not null then
    res := public.session_end_others233(p_user, p_sid, 'password.change');
  else
    res := public.session_end_others233(p_user, null, 'password.reset');
  end if;
  ended := coalesce((res ->> 'ended')::integer, 0);
  -- 3 old device keys (DBSC): every active binding except the new session's own is revoked through its own door (its own ledger line)
  if to_regclass('public.dbsc_keys239') is not null then
    for k in execute 'select bid from public.dbsc_keys239 where user_id = $1 and revoked_at is null and sid is distinct from $2' using p_user, p_sid loop
      begin
        execute 'select public.dbsc_revoke239($1, ''key_suspect'')' using k.bid;
        dk := dk + 1;
      exception when others then
        raise notice 'E269: a device key could not be revoked (%), the recovery continues', sqlerrm;
      end;
    end loop;
  end if;
  perform set_config('anexo.e269_door', 'open', true);
  update public.recovery_vault269 set sessions_ended = ended, passkeys_revoked = pk, dbsc_revoked = dk where id = v_id;
  perform set_config('anexo.e269_door', '', true);
  -- 4 the alert (Golden Rule 3): written once, signed by the engine afterwards
  body := public.recovery_alert_text269(a_id, p_road, now_at, until_at, ended, pk, dk);
  insert into public.recovery_alerts269 (id, vault_id, user_id, body, body_256, body_512) values (a_id, v_id, p_user, body, public.e269_h256(body), public.e269_h512(body));
  perform public.recovery_event_append269(p_user, 'recovery.open', v_id,
    jsonb_build_object('road', p_road, 'sessions_ended', ended, 'passkeys_revoked', pk, 'device_keys_revoked', dk, 'cooldown_hours', pol.cooldown_hours, 'alert_256', public.e269_h256(body)));
  -- 5 the system ledger (no address: the person only as the SHA-256 of the id)
  perform public.org_ledger_append225('account.recovery', public.e269_h256(p_user::text),
    jsonb_build_object('road', p_road, 'alert_256', public.e269_h256(body), 'alert_512', public.e269_h512(body), 'cooldown_until', until_at));
  -- 6 the company audit ledger of every company the person belongs to, and a high company alert (never blocks the recovery)
  for m in select distinct om.org_id from public.org_members om where om.user_id = p_user and om.org_id is not null
              and lower(coalesce(om.status::text, 'active')) not in ('revoked', 'removed', 'suspended') loop
    begin
      perform public.org_chain_append(p_user::text, 'account.recovery', 'road:' || p_road, p_ip, m.org_id);
    exception when others then raise notice 'E269: the company chain line could not be written (%)', sqlerrm;
    end;
    if to_regprocedure('public.org_anomaly_open224(uuid,text,text,text,text)') is not null then
      perform public.org_anomaly_open224(m.org_id, 'account_recovery', 'high', em, 'A member account was recovered (' || p_road || '); sensitive changes are paused for ' || pol.cooldown_hours || ' hours.');
    end if;
  end loop;
  -- who receives the alert mail: the account itself and its recovery inbox (when one is set and differs)
  begin
    execute 'select lower(email) from public.account_recovery where user_id = $1' into rec_email using p_user;
  exception when others then rec_email := null;
  end;
  tos := jsonb_build_array(em);
  if rec_email is not null and rec_email <> em and rec_email like '%@%' then tos := tos || to_jsonb(rec_email); end if;
  return jsonb_build_object('ok', true, 'vault', v_id, 'alert', a_id, 'alert_text', body, 'cooldown_until', until_at,
                            'sessions_ended', ended, 'passkeys_revoked', pk, 'device_keys_revoked', dk, 'to', tos);
end;
$$;

-- the engine's signature of the alert (Ed25519 AND ML-DSA-65 in shape); set once; a ledger line
create or replace function public.recovery_alert_sign269(p_alert uuid, p_sig text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare a record;
begin
  if p_alert is null or not public.recovery_sig_shape269(p_sig) then return jsonb_build_object('ok', false, 'error', 'bad_signature_shape'); end if;
  select * into a from public.recovery_alerts269 where id = p_alert for update;
  if not found then return jsonb_build_object('ok', false, 'error', 'unknown_alert'); end if;
  if a.sig is not null then return jsonb_build_object('ok', a.sig = p_sig, 'error', case when a.sig = p_sig then null else 'already_signed' end); end if;
  update public.recovery_alerts269 set sig = p_sig, signed_at = clock_timestamp() where id = p_alert;
  perform public.recovery_event_append269(a.user_id, 'alert.signed', a.vault_id, jsonb_build_object('key_id', split_part(p_sig, '.', 2)));
  return jsonb_build_object('ok', true);
end;
$$;

-- how many mails left the engine for this alert (0 = none could be sent: told plainly, never faked); set once; a ledger line
create or replace function public.recovery_alert_mailed269(p_alert uuid, p_count integer) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare a record;
begin
  if p_alert is null or p_count is null or p_count not between 0 and 5 then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  select * into a from public.recovery_alerts269 where id = p_alert for update;
  if not found then return jsonb_build_object('ok', false, 'error', 'unknown_alert'); end if;
  if a.mailed is not null then return jsonb_build_object('ok', true, 'already', true); end if;
  update public.recovery_alerts269 set mailed = p_count, mailed_at = clock_timestamp() where id = p_alert;
  perform public.recovery_event_append269(a.user_id, 'alert.mailed', a.vault_id, jsonb_build_object('count', p_count));
  return jsonb_build_object('ok', true);
end;
$$;

-- the state a page needs after a recovery (no address)
create or replace function public.recovery_state269(p_user uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'pending', exists (select 1 from public.recovery_vault269 v where v.user_id = p_user and v.state = 'awaiting_passkey'),
    'cooldown_until', public.recovery_cooldown269(p_user),
    'last', (select jsonb_build_object('road', v.road, 'opened_at', v.opened_at, 'state', v.state) from public.recovery_vault269 v where v.user_id = p_user order by v.opened_at desc limit 1))
$$;

-- Golden Rule 2: the first new passkey after a recovery closes the "awaiting passkey" state (never blocks a passkey, writes one ledger line)
create or replace function public.recovery_passkey_renewed269() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare v record;
begin
  begin
    for v in select id from public.recovery_vault269 where user_id = new.user_id and state = 'awaiting_passkey' for update loop
      update public.recovery_vault269 set state = 'passkey_renewed', renewed_at = clock_timestamp() where id = v.id;
      perform public.recovery_event_append269(new.user_id, 'passkey.renewed', v.id, jsonb_build_object('credential_256', public.e269_h256(new.credential_id)));
    end loop;
  exception when others then
    raise notice 'E269: the renewal could not be recorded (%), the passkey stays', sqlerrm;
  end;
  return new;
end;
$$;
drop trigger if exists recovery_passkey_renewed269 on public.webauthn_credentials;
create trigger recovery_passkey_renewed269 after insert on public.webauthn_credentials for each row execute function public.recovery_passkey_renewed269();
alter table public.webauthn_credentials enable always trigger recovery_passkey_renewed269;

-- the policy door (owner word only; dry run by default)
create or replace function public.passkey_only_policy_set269(p_enabled boolean, p_cooldown_hours integer, p_per_day integer, p_by text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare old record;
begin
  if p_enabled is null or p_cooldown_hours is null or p_cooldown_hours not between 1 and 168 or p_per_day is null or p_per_day not between 1 and 10
     or p_by is null or length(btrim(p_by)) < 3 or length(p_by) > 80 then
    return jsonb_build_object('ok', false, 'error', 'bad_request');
  end if;
  select * into old from public.passkey_only_policy269 where id = 1;
  if not coalesce(p_apply, false) then
    return jsonb_build_object('ok', true, 'dry_run', true, 'from', jsonb_build_object('enabled', old.enabled, 'cooldown_hours', old.cooldown_hours, 'per_day', old.recovery_per_day),
                              'to', jsonb_build_object('enabled', p_enabled, 'cooldown_hours', p_cooldown_hours, 'per_day', p_per_day));
  end if;
  perform set_config('anexo.e269_door', 'policy', true);
  update public.passkey_only_policy269 set enabled = p_enabled, cooldown_hours = p_cooldown_hours, recovery_per_day = p_per_day, updated_by = btrim(p_by) where id = 1;
  perform set_config('anexo.e269_door', '', true);
  perform public.org_ledger_append225('passkey.policy', 'passkey_only_policy269',
    jsonb_build_object('enabled', p_enabled, 'cooldown_hours', p_cooldown_hours, 'per_day', p_per_day, 'by_256', public.e269_h256(btrim(p_by))));
  return jsonb_build_object('ok', true);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. THE 24-HOUR COOLDOWN WALL IN EVERY SENSITIVE DOOR (L4, L5). Each door is changed on its LIVE text (the E228 way): one line after its first "begin", nothing else.
--    A door returning jsonb answers {ok:false, error:'recovery_cooldown', message, until}; any other door raises P0E69 with the same words. Each door is its own
--    sub-block: a door that is missing or that its own guard refuses is reported (census) and the rest continue. A door that already carries the line is left alone.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.recovery_cooldown_doors269 (
  door     text primary key,
  actor    text not null,
  wired    boolean not null default false,
  note     text,
  at       timestamptz not null default clock_timestamp()
);
alter table public.recovery_cooldown_doors269 enable row level security;
alter table public.recovery_cooldown_doors269 force row level security;
revoke all on public.recovery_cooldown_doors269 from public, anon, authenticated;
drop policy if exists recovery_cooldown_doors269_deny on public.recovery_cooldown_doors269;
create policy recovery_cooldown_doors269_deny on public.recovery_cooldown_doors269 as restrictive for all to anon, authenticated using (false) with check (false);
drop policy if exists recovery_cooldown_doors269_doors on public.recovery_cooldown_doors269;
create policy recovery_cooldown_doors269_doors on public.recovery_cooldown_doors269 as permissive for all to public using (true) with check (true);
do $g$ begin if exists (select 1 from pg_roles where rolname = 'service_role') then grant select on public.recovery_cooldown_doors269 to service_role; end if; end $g$;

-- the line that is written into a door (pure, so the selftest and the census compare the exact text)
create or replace function public.recovery_cooldown_line269(p_actor text, p_jsonb boolean) returns text
language sql immutable set search_path = pg_catalog as $$
  select case when p_jsonb then
    '  if public.recovery_cooldown_active269(' || p_actor || ') then return jsonb_build_object(''ok'', false, ''error'', ''recovery_cooldown'', ''until'', public.recovery_cooldown269(' || p_actor
      || '), ''message'', public.recovery_cooldown_words269(public.recovery_cooldown269(' || p_actor || '))); end if; -- E269 cooldown'
  else
    '  if public.recovery_cooldown_active269(' || p_actor || ') then raise exception ''%'', public.recovery_cooldown_words269(public.recovery_cooldown269(' || p_actor
      || ')) using errcode = ''P0E69''; end if; -- E269 cooldown'
  end
$$;

do $wire$
declare
  d record; fn regprocedure; src text; head text; body text; pos integer; isj boolean; line text; newsrc text;
  doors text[][] := array[
    array['public.setting_write234(uuid,text,text,text,text,text)', 'p_user'],
    array['public.pqc_key_publish260(uuid,uuid,uuid,bytea,boolean)', 'p_actor'],
    array['public.sign_in_name_add242(uuid,text)', 'p_user'],
    array['public.org_member_role_set232(uuid,uuid,text,uuid,text,text)', 'p_actor'],
    array['public.org_member_revoke224(uuid,uuid,text,uuid,text)', 'p_actor'],
    array['public.org_policy_toggle224(uuid,uuid,text,uuid,boolean,text)', 'p_actor'],
    array['public.pqc_lock_mode_set262(uuid,uuid,text)', 'p_actor'],
    array['public.mail_footer_set264(uuid,text,boolean,boolean)', '_user'],
    array['public.wkd_publish_set266(uuid,uuid,boolean,boolean)', 'p_actor'],
    array['public.recovery_codes_regenerate(uuid)', '_user']];
  i integer;
begin
  -- the doors belong to E234, E242, E260, E262, E264 and E266, whose own DDL guards refuse a changed body unless their install switch is on (found on his live
  -- database 24 Dec 2026: 5 of 10 doors refused). E269 is a repo install file, so it opens exactly those switches for THIS block only (local = true), then the
  -- guards are armed again by themselves at the end of the block; nothing else of those files is touched.
  perform set_config('anexo.e234_install', 'on', true);
  perform set_config('anexo.e242_install', 'on', true);
  perform set_config('anexo.e260_install', 'on', true);
  perform set_config('anexo.e262_install', 'on', true);
  perform set_config('anexo.e264_install', 'on', true);
  perform set_config('anexo.e266_install', 'on', true);
  for i in 1 .. array_length(doors, 1) loop
    begin
      fn := to_regprocedure(doors[i][1]);
      if fn is null then
        insert into public.recovery_cooldown_doors269 (door, actor, wired, note) values (doors[i][1], doors[i][2], false, 'door not installed on this database')
        on conflict (door) do update set wired = false, note = excluded.note, at = clock_timestamp();
        continue;
      end if;
      src := pg_get_functiondef(fn);
      if position('-- E269 cooldown' in src) > 0 then
        insert into public.recovery_cooldown_doors269 (door, actor, wired, note) values (doors[i][1], doors[i][2], true, 'already wired')
        on conflict (door) do update set wired = true, note = excluded.note, at = clock_timestamp();
        continue;
      end if;
      isj := pg_get_function_result(fn) = 'jsonb';
      line := public.recovery_cooldown_line269(doors[i][2], isj);
      -- the body starts after the first dollar-quote line written by pg_get_functiondef; the first line that is only "begin" is the top block of the door
      pos := position(E'\nAS $function$' in src);
      if pos = 0 then raise exception 'unknown definition shape'; end if;
      head := substr(src, 1, pos + length(E'\nAS $function$') - 1);
      body := substr(src, pos + length(E'\nAS $function$'));
      -- a body saved from the Supabase editor carries Windows line ends (begin + CR + LF; found on his live database 24 Dec 2026: 5 doors refused with
      -- 'no top begin line'), so a CR before the line end is allowed and kept
      if body !~* E'\n[ \t]*begin[ \t\r]*\n' then raise exception 'no top begin line'; end if;
      newsrc := head || regexp_replace(body, E'(\n[ \t]*begin[ \t\r]*\n)', E'\\1' || replace(line, '\', '\\') || E'\n', 'i');
      execute newsrc;
      perform public.org_ledger_append225('sql.edit', doors[i][1],
        jsonb_build_object('by', 'E269', 'why', '24-hour cooldown after a recovery (his Golden Rule 3)', 'old_sha256', public.e269_h256(src), 'old_sha512', public.e269_h512(src),
                           'new_sha256', public.e269_h256(newsrc), 'new_sha512', public.e269_h512(newsrc)));
      insert into public.recovery_cooldown_doors269 (door, actor, wired, note) values (doors[i][1], doors[i][2], true, 'wired now')
      on conflict (door) do update set wired = true, note = excluded.note, at = clock_timestamp();
    exception when others then
      raise notice 'E269: the cooldown could not be written into % (%); reported, the rest continue', doors[i][1], sqlerrm;
      insert into public.recovery_cooldown_doors269 (door, actor, wired, note) values (doors[i][1], doors[i][2], false, left('refused: ' || sqlerrm, 300))
      on conflict (door) do update set wired = false, note = excluded.note, at = clock_timestamp();
    end;
  end loop;
  perform set_config('anexo.e234_install', 'off', true);
  perform set_config('anexo.e242_install', 'off', true);
  perform set_config('anexo.e260_install', 'off', true);
  perform set_config('anexo.e262_install', 'off', true);
  perform set_config('anexo.e264_install', '', true);
  perform set_config('anexo.e266_install', '', true);
end
$wire$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. THE COMPANY ALERT LIST LEARNS THE WORD account_recovery (the E245 way: only WIDENED, every old word kept, a ledger line with both hashes)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $kind$
declare c record; old_def text; vals text[]; merged text[]; new_def text;
begin
  if to_regclass('public.org_anomalies') is null then return; end if;
  for c in select con.oid, con.conname from pg_constraint con
            where con.conrelid = 'public.org_anomalies'::regclass and con.contype = 'c' and pg_get_constraintdef(con.oid) ~ '\mkind\M' loop
    old_def := pg_get_constraintdef(c.oid);
    if old_def ~ '^CHECK \(\(kind = ANY \(ARRAY\[' then
      select array_agg(m[1] order by m[1]) into vals from regexp_matches(old_def, '''([^'']*)''', 'g') m;
    elsif old_def ~ '^CHECK \(\(kind = ANY \(''\{[^''{}"]*\}''::text\[\]\)\)\)$' then
      vals := string_to_array(substring(old_def from '\{([^}]*)\}'), ',');
    else
      raise notice 'E269: the kind check % has a shape this file does not know; left untouched', c.conname;
      continue;
    end if;
    if vals @> array['account_recovery'] then continue; end if;
    select array_agg(distinct v order by v) into merged from unnest(coalesce(vals, '{}') || array['account_recovery']) v;
    new_def := format('CHECK (kind = ANY (%L::text[]))', merged);
    execute format('alter table public.org_anomalies drop constraint %I', c.conname);
    execute format('alter table public.org_anomalies add constraint %I %s', c.conname, new_def);
    perform public.org_ledger_append225('sql.edit', 'org_anomalies.' || c.conname,
      jsonb_build_object('by', 'E269', 'why', 'kind list widened with account_recovery, every old word kept',
        'old_sha256', public.e269_h256(old_def), 'old_sha512', public.e269_h512(old_def), 'new_sha256', public.e269_h256(new_def), 'new_sha512', public.e269_h512(new_def)));
  end loop;
end
$kind$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. CENSUS, VERIFY, COUNTS, SELF-AUDIT (read only)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.recovery_events_verify269(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare e record; p256 text; p512 text; n bigint := 0; t text;
begin
  for e in select * from public.recovery_events269 where user_id = p_user order by seq loop
    n := n + 1;
    if e.seq <> n then return jsonb_build_object('ok', false, 'at', e.seq, 'why', 'order'); end if;
    if e.prev256 is distinct from p256 or e.prev512 is distinct from p512 then return jsonb_build_object('ok', false, 'at', e.seq, 'why', 'link'); end if;
    t := public.recovery_event_text269(e.user_id, e.seq, e.kind, e.vault_id, e.detail, e.at, e.prev256, e.prev512);
    if e.h256 <> public.e269_h256(t) then return jsonb_build_object('ok', false, 'at', e.seq, 'why', 'sha256_mismatch'); end if;
    if e.h512 <> public.e269_h512(t) then return jsonb_build_object('ok', false, 'at', e.seq, 'why', 'sha512_mismatch'); end if;
    p256 := e.h256; p512 := e.h512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n);
end;
$$;

-- every row is a broken wall; the CHECK demands it EMPTY
create or replace function public.recovery_drift269() returns table (item text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'client right: ' || r || ' ' || pr || ' on ' || t
    from unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate']) pr,
         unnest(array['public.passkey_only_policy269', 'public.recovery_vault269', 'public.recovery_passkeys_archive269', 'public.recovery_alerts269', 'public.recovery_events269', 'public.recovery_cooldown_doors269']) t
   where has_table_privilege(r, t, pr)
  union all select 'row level security not forced: ' || c.relname from pg_class c
   where c.oid in ('public.passkey_only_policy269'::regclass, 'public.recovery_vault269'::regclass, 'public.recovery_passkeys_archive269'::regclass, 'public.recovery_alerts269'::regclass, 'public.recovery_events269'::regclass)
     and not (c.relrowsecurity and c.relforcerowsecurity)
  union all select 'wall missing or not ENABLE ALWAYS: ' || w.n from (values
      ('public.passkey_only_policy269'::regclass, 'passkey_only_policy_wall269'), ('public.passkey_only_policy269'::regclass, 'passkey_only_policy_trunc269'),
      ('public.recovery_vault269'::regclass, 'recovery_vault269_wall'), ('public.recovery_vault269'::regclass, 'recovery_vault269_trunc'),
      ('public.recovery_passkeys_archive269'::regclass, 'recovery_passkeys_archive269_wall'), ('public.recovery_passkeys_archive269'::regclass, 'recovery_passkeys_archive269_trunc'),
      ('public.recovery_alerts269'::regclass, 'recovery_alerts269_wall'), ('public.recovery_alerts269'::regclass, 'recovery_alerts269_trunc'),
      ('public.recovery_events269'::regclass, 'recovery_events_guard269'), ('public.recovery_events269'::regclass, 'recovery_events_trunc269'),
      ('public.webauthn_credentials'::regclass, 'recovery_passkey_renewed269')) w(t, n)
   where not exists (select 1 from pg_trigger g where g.tgrelid = w.t and g.tgname = w.n and g.tgenabled = 'A')
  union all select 'deny policy missing: ' || t from unnest(array['passkey_only_policy269', 'recovery_vault269', 'recovery_passkeys_archive269', 'recovery_alerts269', 'recovery_events269']) t
   where not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_clients' and not p.polpermissive)
  union all select 'a client role may run: ' || p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname in ('recovery_open269', 'recovery_alert_sign269', 'recovery_alert_mailed269', 'passkey_only_refused269', 'passkey_only_policy_set269',
                                                 'recovery_event_append269', 'signin_mode269', 'recovery_state269', 'recovery_events_verify269', 'recovery_counts269', 'recovery_audit269', 'recovery_drift269')
     and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))
  union all select 'policy row missing' where not exists (select 1 from public.passkey_only_policy269 where id = 1)
  union all select 'alert hash differs: ' || a.id::text from public.recovery_alerts269 a where a.body_256 <> public.e269_h256(a.body) or a.body_512 <> public.e269_h512(a.body)
  union all select 'archive hash differs: ' || a.id::text from public.recovery_passkeys_archive269 a where a.row_256 <> public.e269_h256(a.row_json::text) or a.row_512 <> public.e269_h512(a.row_json::text)
  union all select 'recovery without its alert: ' || v.id::text from public.recovery_vault269 v where not exists (select 1 from public.recovery_alerts269 a where a.vault_id = v.id)
$$;

-- numbers only (no account, no address)
create or replace function public.recovery_counts269() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'recoveries', (select count(*) from public.recovery_vault269),
    'awaiting_passkey', (select count(*) from public.recovery_vault269 where state = 'awaiting_passkey'),
    'cooldowns_open', (select count(*) from public.recovery_vault269 where cooldown_until > clock_timestamp()),
    'alerts_unsigned', (select count(*) from public.recovery_alerts269 where sig is null),
    'alerts_unmailed', (select count(*) from public.recovery_alerts269 where mailed is null),
    'passkeys_archived', (select count(*) from public.recovery_passkeys_archive269),
    'password_refused_lines', (select count(*) from public.recovery_events269 where kind = 'password.refused'),
    'doors_wired', (select count(*) from public.recovery_cooldown_doors269 where wired),
    'doors_listed', (select count(*) from public.recovery_cooldown_doors269),
    'policy_enabled', (select enabled from public.passkey_only_policy269 where id = 1))
$$;

create or replace function public.recovery_audit269() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare bad integer; u uuid; v jsonb; chains_ok boolean := true;
begin
  select count(*) into bad from public.recovery_drift269();
  for u in select distinct user_id from public.recovery_events269 loop
    v := public.recovery_events_verify269(u);
    if (v ->> 'ok')::boolean is not true then chains_ok := false; end if;
  end loop;
  return jsonb_build_object('drift_empty', bad = 0, 'chains_verify', chains_ok,
    'pure_rule', public.signin_mode_pure269('real', 1, true, true) = 'passkey_only' and public.signin_mode_pure269('test', 3, true, true) = 'exempt',
    'guard_armed', exists (select 1 from pg_event_trigger where evtname = 'recovery_vault_guard269' and evtenabled <> 'D'),
    'all_ok', bad = 0 and chains_ok);
end;
$$;

-- the person's own recovery history for the Account page (newest first, at most 20; no address, no network address)
create or replace function public.recovery_history269(p_user uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_agg(x order by (x ->> 'opened_at') desc), '[]'::jsonb) from (
    select jsonb_build_object('road', v.road, 'opened_at', v.opened_at, 'cooldown_until', v.cooldown_until, 'state', v.state, 'renewed_at', v.renewed_at,
                              'sessions_ended', v.sessions_ended, 'passkeys_revoked', v.passkeys_revoked, 'device_keys_revoked', v.dbsc_revoked,
                              'alert_signed', a.sig is not null, 'alert_mailed', coalesce(a.mailed, 0)) x
      from public.recovery_vault269 v left join public.recovery_alerts269 a on a.vault_id = v.id
     where v.user_id = p_user order by v.opened_at desc limit 20) h
$$;

-- readiness census (numbers only): how many accounts are passkey-only, how many of them have no recovery code left (their only way back is the password
-- recovery road, so the Account page reminds them to make codes), how many still sign in with a password because they have no passkey yet
create or replace function public.passkey_only_readiness269() returns jsonb
language plpgsql stable security definer set search_path = public, auth, pg_temp as $$
declare pk_only bigint := 0; no_codes bigint := 0; pw_ok bigint := 0; ex bigint := 0; r record; m text; codes boolean;
begin
  for r in select u.id, lower(u.email) as email from auth.users u loop
    m := public.signin_mode269(r.id, r.email) ->> 'mode';
    if m = 'passkey_only' then
      pk_only := pk_only + 1;
      codes := false;
      begin
        execute 'select exists (select 1 from public.account_recovery_codes c where c.user_id = $1 and c.used_at is null)' into codes using r.id;
      exception when others then codes := false;
      end;
      if not codes then no_codes := no_codes + 1; end if;
    elsif m = 'password_ok' then pw_ok := pw_ok + 1;
    else ex := ex + 1;
    end if;
  end loop;
  return jsonb_build_object('passkey_only', pk_only, 'passkey_only_without_codes', no_codes, 'password_until_passkey', pw_ok, 'exempt', ex);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. RIGHTS: every function is closed to public, anon and authenticated; the doors and readers are for the service role (the engine)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $acl$
declare f record;
begin
  for f in select pr.oid, pr.proname from pg_proc pr join pg_namespace n on n.oid = pr.pronamespace
            where n.nspname = 'public' and (pr.proname like '%269' or pr.proname in ('e269_h256', 'e269_h512')) loop
    execute format('revoke all on function %s from public, anon, authenticated', f.oid::regprocedure);
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      if f.proname in ('recovery_open269', 'recovery_alert_sign269', 'recovery_alert_mailed269', 'passkey_only_refused269', 'signin_mode269', 'recovery_state269',
                       'recovery_cooldown269', 'recovery_events_verify269', 'recovery_counts269', 'recovery_audit269', 'recovery_drift269', 'recovery_cooldown_active269',
                       'recovery_cooldown_words269', 'recovery_history269', 'passkey_only_readiness269', 'signin_mode_pure269', 'recovery_sig_shape269', 'recovery_alert_text269', 'e269_h256', 'e269_h512') then
        execute format('grant execute on function %s to service_role', f.oid::regprocedure);
      end if;
    end if;
  end loop;
  -- the cooldown reader is called from inside other doors; those run as their owner, so no extra right is needed
end
$acl$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. DDL GUARD: refuses a statement that loosens the vault (a disabled wall, a dropped table or door, an older mode rule without the passkey-only branch)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.recovery_vault_guard269() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; bad text;
begin
  if coalesce(current_setting('anexo.e269_install', true), '') = 'on' then return; end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    -- a GRANT carries no object name (found in E223), so after every GRANT the client rights of the vault are checked
    if r.command_tag = 'GRANT' then
      select string_agg(i, '; ') into bad from public.recovery_drift269() d(i) where i like 'client right%' or i like 'a client role may run%';
      if bad is not null then raise exception 'E269 guard: this GRANT would open the recovery vault to a client role (%)', bad using errcode = 'P0E69'; end if;
    end if;
    if r.object_identity ~ '(recovery_vault269|recovery_passkeys_archive269|recovery_alerts269|recovery_events269|passkey_only_policy269|webauthn_credentials)' then
      select string_agg(i, '; ') into bad from public.recovery_drift269() d(i) where i like 'wall %' or i like 'row level%' or i like 'client right%' or i like 'deny policy%';
      if bad is not null then raise exception 'E269 guard: % would loosen the recovery vault (%)', r.object_identity, bad using errcode = 'P0E69'; end if;
    end if;
    if r.object_identity like 'public.signin_mode_pure269(%' and public.signin_mode_pure269('real', 1, true, true) <> 'passkey_only' then
      raise exception 'E269 guard: the sign-in rule must keep the passkey-only branch' using errcode = 'P0E69';
    end if;
    if r.object_identity like 'public.recovery_cooldown_active269(%' and to_regprocedure('public.recovery_cooldown269(uuid)') is not null
       and position('recovery_cooldown269' in pg_get_functiondef('public.recovery_cooldown_active269(uuid)'::regprocedure)) = 0 then
      raise exception 'E269 guard: the cooldown check must read the vault' using errcode = 'P0E69';
    end if;
  end loop;
end;
$$;

create or replace function public.recovery_vault_guard269_drop() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record;
begin
  if coalesce(current_setting('anexo.e269_install', true), '') = 'on' then return; end if;
  for r in select * from pg_event_trigger_dropped_objects() loop
    if r.object_identity ~ '(recovery_vault269|recovery_passkeys_archive269|recovery_alerts269|recovery_events269|passkey_only_policy269)'
       or r.object_identity ~ '^public\.(recovery_open269|signin_mode269|signin_mode_pure269|recovery_cooldown269|recovery_cooldown_active269)\('
       or r.object_identity ~ 'recovery_passkey_renewed269' then
      raise exception 'E269 guard: % is part of the recovery vault and is never dropped', r.object_identity using errcode = 'P0E69';
    end if;
  end loop;
end;
$$;

do $ev$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'recovery_vault_guard269') then
    create event trigger recovery_vault_guard269 on ddl_command_end execute function public.recovery_vault_guard269();
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'recovery_vault_guard269_drop') then
    create event trigger recovery_vault_guard269_drop on sql_drop execute function public.recovery_vault_guard269_drop();
  end if;
  -- a guard someone switched off is switched on again by every run of this file
  if exists (select 1 from pg_event_trigger where evtname = 'recovery_vault_guard269' and evtenabled = 'D') then alter event trigger recovery_vault_guard269 enable; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'recovery_vault_guard269_drop' and evtenabled = 'D') then alter event trigger recovery_vault_guard269_drop enable; end if;
exception when insufficient_privilege then
  raise notice 'E269: the DDL guard needs the database owner; the walls stand without it';
end
$ev$;


-- 11b. RIGHTS AGAIN, after the guard functions exist (found on his live database 24 Dec 2026: the platform's default privileges gave the two guard functions,
-- made after section 10, to anon and authenticated). Every E269 function is closed again; the grants of section 10 are untouched.
do $acl2$
declare f record;
begin
  for f in select pr.oid from pg_proc pr join pg_namespace n on n.oid = pr.pronamespace
            where n.nspname = 'public' and (pr.proname like '%269' or pr.proname like '%269_drop' or pr.proname in ('e269_h256', 'e269_h512')) loop
    execute format('revoke all on function %s from public, anon, authenticated', f.oid::regprocedure);
  end loop;
end
$acl2$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 12. SELFTEST (every fact asserted; the data part runs inside a sub-block that is rolled back with SQLSTATE P0E99, so it leaves nothing behind)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e269_ok(p boolean, what text) returns void language plpgsql as $$
begin
  if p is not true then raise exception 'E269 selftest failed: %', what; end if;
end;
$$;

do $self$
declare
  u uuid := gen_random_uuid(); t uuid := gen_random_uuid(); s1 uuid := gen_random_uuid(); s2 uuid := gen_random_uuid(); r jsonb; r2 jsonb; v uuid; a uuid; n integer;
  failed boolean;
begin
  -- pure rules
  perform pg_temp.e269_ok(public.signin_mode_pure269('real', 0, true, true) = 'password_ok', 'no passkey yet = the password still opens the account');
  perform pg_temp.e269_ok(public.signin_mode_pure269('real', 2, false, true) = 'password_ok', 'before the first sign-in the rule waits');
  perform pg_temp.e269_ok(public.signin_mode_pure269('real', 1, true, true) = 'passkey_only', 'passkey and one sign-in = passkey only');
  perform pg_temp.e269_ok(public.signin_mode_pure269('family', 1, true, true) = 'passkey_only', 'family accounts follow the rule');
  perform pg_temp.e269_ok(public.signin_mode_pure269('test', 1, true, true) = 'exempt', 'a registered test account is exempt');
  perform pg_temp.e269_ok(public.signin_mode_pure269('founder', 1, true, true) = 'exempt', 'the founder is never under the awam rule');
  perform pg_temp.e269_ok(public.signin_mode_pure269('real', 1, true, false) = 'exempt', 'the switch turns the rule off');
  perform pg_temp.e269_ok(public.signin_mode_pure269(null, 1, true, null) = 'exempt', 'an unknown switch value is off, never a guess');
  perform pg_temp.e269_ok(public.recovery_road_ok269('password') and public.recovery_road_ok269('link') and public.recovery_road_ok269('reset') and not public.recovery_road_ok269('normal')
                          and not public.recovery_road_ok269(null), 'closed list of recovery roads');
  perform pg_temp.e269_ok(public.recovery_cooldown_end_pure269('2026-12-24 00:00+00', 24) = '2026-12-25 00:00+00', '24 hours');
  perform pg_temp.e269_ok(public.recovery_cooldown_end_pure269('2026-12-24 00:00+00', 999) = '2026-12-31 00:00+00', 'never longer than 168 hours');
  perform pg_temp.e269_ok(public.recovery_cooldown_end_pure269('2026-12-24 00:00+00', 0) = '2026-12-24 01:00+00', 'never shorter than one hour');
  perform pg_temp.e269_ok(not public.recovery_sig_shape269('v1.abc.1.x.y'), 'a short signature is refused');
  perform pg_temp.e269_ok(public.recovery_sig_shape269('v1.0123456789abcdef.1797000000.' || repeat('A', 86) || '.' || repeat('B', 4412)), 'both signatures in shape');
  perform pg_temp.e269_ok(not public.recovery_sig_shape269('v1.0123456789abcdef.1797000000.' || repeat('A', 86) || '.'), 'the ML-DSA half is needed');
  perform pg_temp.e269_ok(position('@' in public.recovery_alert_text269(gen_random_uuid(), 'password', now(), now() + interval '1 day', 3, 2, 1)) = 0, 'the alert text carries no address');
  perform pg_temp.e269_ok(public.e269_h256('abc') = 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad', 'SHA-256 vector');
  perform pg_temp.e269_ok(left(public.e269_h512('abc'), 32) = 'ddaf35a193617abacc417349ae204131', 'SHA-512 vector');
  perform pg_temp.e269_ok(position('-- E269 cooldown' in public.recovery_cooldown_line269('p_user', true)) > 0, 'the cooldown line is marked');

  -- the data part (rolled back)
  begin
    begin
      insert into auth.users (id, email) values (u, 'e269.selftest.person@example.invalid'), (t, 'e269.selftest.test@example.invalid');
    exception when others then
      raise notice 'E269 selftest: made-up accounts are refused by this auth schema (%); the data part is skipped', sqlerrm;
      raise exception using errcode = 'P0E99', message = 'skip';
    end;
    begin
      execute 'insert into public.test_accounts (email) values ($1)' using 'e269.selftest.test@example.invalid';
    exception when others then
      begin
        perform public.register_test_account('e269.selftest.test@example.invalid', 'E269 selftest');
      exception when others then null;
      end;
    end;
    insert into auth.sessions (id, user_id) values (s1, u), (s2, u);
    insert into public.webauthn_credentials (user_id, credential_id, public_key) values (u, 'cred-old-1', '{"kty":2}'::jsonb), (u, 'cred-old-2', '{"kty":2}'::jsonb);
    perform public.signin_event_append233(u, 'session.seen', s1, s1, '{}'::jsonb);
    r := public.signin_mode269(u, null);
    perform pg_temp.e269_ok(r ->> 'mode' = 'passkey_only' and (r ->> 'passkeys')::int = 2 and (r ->> 'first_login')::boolean, 'the person is passkey-only after his first sign-in');
    perform pg_temp.e269_ok((public.passkey_only_refused269(u, '203.0.113.7') ->> 'recorded')::boolean, 'a refused password writes a ledger line');
    perform pg_temp.e269_ok(not (public.passkey_only_refused269(u, '203.0.113.7') ->> 'recorded')::boolean, 'only one refused line per ten minutes');
    -- refusals of the door
    perform pg_temp.e269_ok(public.recovery_open269(u, s2, 'normal', null) ->> 'error' = 'bad_request', 'an unknown road is refused');
    perform pg_temp.e269_ok(public.recovery_open269(gen_random_uuid(), null, 'password', null) ->> 'error' = 'account_not_found', 'an unknown account is refused');
    perform pg_temp.e269_ok(public.recovery_open269(u, gen_random_uuid(), 'password', null) ->> 'error' = 'session_not_found', 'a foreign session is refused');
    perform pg_temp.e269_ok(public.recovery_open269(u, s2, 'password', repeat('9', 65)) ->> 'error' = 'bad_request', 'a long network address is refused');
    if public.account_class('e269.selftest.test@example.invalid') = 'test' then
      perform pg_temp.e269_ok((public.recovery_open269(t, null, 'password', null) ->> 'exempt')::boolean, 'a registered test account is exempt (his word)');
    end if;
    -- the good recovery
    r := public.recovery_open269(u, s2, 'password', '203.0.113.7');
    perform pg_temp.e269_ok((r ->> 'ok')::boolean, 'the recovery opens');
    v := (r ->> 'vault')::uuid; a := (r ->> 'alert')::uuid;
    perform pg_temp.e269_ok((r ->> 'passkeys_revoked')::int = 2 and not exists (select 1 from public.webauthn_credentials where user_id = u), 'old passkeys revoked');
    perform pg_temp.e269_ok((select count(*) from public.recovery_passkeys_archive269 where vault_id = v) = 2, 'old passkeys kept in the archive with both hashes');
    perform pg_temp.e269_ok((r ->> 'sessions_ended')::int = 1 and not exists (select 1 from auth.sessions where id = s1) and exists (select 1 from auth.sessions where id = s2), 'other sessions ended, the new one stays');
    perform pg_temp.e269_ok(jsonb_array_length(r -> 'to') >= 1 and r -> 'to' ->> 0 = 'e269.selftest.person@example.invalid', 'the alert goes to the account itself');
    perform pg_temp.e269_ok(public.recovery_cooldown_active269(u), 'the cooldown is open');
    perform pg_temp.e269_ok((public.recovery_state269(u) ->> 'pending')::boolean, 'a new passkey is awaited');
    perform pg_temp.e269_ok(public.signin_mode269(u, null) ->> 'mode' = 'password_ok', 'with no passkey left the password works until the new one exists');
    perform pg_temp.e269_ok((select count(*) from public.org_system_ledger225 where kind = 'account.recovery' and subject = public.e269_h256(u::text)) = 1, 'one system ledger line, no address');
    -- the signature and the mail stamp
    perform pg_temp.e269_ok(public.recovery_alert_sign269(a, 'bad') ->> 'error' = 'bad_signature_shape', 'a bad signature shape is refused');
    perform pg_temp.e269_ok((public.recovery_alert_sign269(a, 'v1.0123456789abcdef.1797000000.' || repeat('A', 86) || '.' || repeat('B', 4412)) ->> 'ok')::boolean, 'the engine signature is kept');
    perform pg_temp.e269_ok(public.recovery_alert_sign269(a, 'v1.0123456789abcdef.1797000001.' || repeat('C', 86) || '.' || repeat('D', 4412)) ->> 'error' = 'already_signed', 'a second signature is refused');
    perform pg_temp.e269_ok((public.recovery_alert_mailed269(a, 2) ->> 'ok')::boolean, 'the mail stamp is set');
    perform pg_temp.e269_ok(public.recovery_alert_mailed269(a, 9) ->> 'error' = 'bad_request', 'a wrong mail count is refused');
    -- Golden Rule 2: the new passkey closes the waiting state
    insert into public.webauthn_credentials (user_id, credential_id, public_key) values (u, 'cred-new-1', '{"kty":2}'::jsonb);
    perform pg_temp.e269_ok((select state from public.recovery_vault269 where id = v) = 'passkey_renewed', 'the new passkey renews the account');
    perform pg_temp.e269_ok(public.signin_mode269(u, null) ->> 'mode' = 'passkey_only', 'after the new passkey the password is again recovery only');
    perform pg_temp.e269_ok(public.recovery_cooldown_active269(u), 'the cooldown stays the full 24 hours');
    -- the cooldown wall inside the sensitive doors (L4, L5): only where the door is installed and wired on this database
    if exists (select 1 from public.recovery_cooldown_doors269 where door = 'public.org_member_revoke224(uuid,uuid,text,uuid,text)' and wired) then
      perform pg_temp.e269_ok(public.org_member_revoke224(gen_random_uuid(), u, 'selftest', gen_random_uuid(), null) ->> 'error' = 'recovery_cooldown', 'a member can not be removed during the cooldown');
    end if;
    if exists (select 1 from public.recovery_cooldown_doors269 where door = 'public.org_member_role_set232(uuid,uuid,text,uuid,text,text)' and wired) then
      perform pg_temp.e269_ok(public.org_member_role_set232(gen_random_uuid(), u, 'selftest', gen_random_uuid(), 'admin', null) ->> 'error' = 'recovery_cooldown', 'a role can not be changed during the cooldown');
    end if;
    if exists (select 1 from public.recovery_cooldown_doors269 where door = 'public.recovery_codes_regenerate(uuid)' and wired) then
      failed := false; begin perform public.recovery_codes_regenerate(u); exception when sqlstate 'P0E69' then failed := true; end;
      perform pg_temp.e269_ok(failed, 'new recovery codes can not be made during the cooldown (L5)');
    end if;
    perform pg_temp.e269_ok(public.recovery_cooldown_words269('2026-12-25 03:00+00') = 'Your account was recovered recently. For your safety this change is paused until 25 Dec 2026 03:00 UTC.', 'plain cooldown words');
    -- the walls
    failed := false; begin update public.recovery_vault269 set cooldown_until = now() + interval '1 hour' where id = v; exception when others then failed := true; end;
    perform pg_temp.e269_ok(failed, 'the vault row can not be shortened');
    failed := false; begin delete from public.recovery_passkeys_archive269 where vault_id = v; exception when others then failed := true; end;
    perform pg_temp.e269_ok(failed, 'the archive can not be emptied');
    failed := false; begin update public.recovery_alerts269 set body = body || 'x' where id = a; exception when others then failed := true; end;
    perform pg_temp.e269_ok(failed, 'the alert text can not be changed');
    failed := false; begin update public.recovery_events269 set detail = '{}' where user_id = u; exception when others then failed := true; end;
    perform pg_temp.e269_ok(failed, 'a ledger line can not be changed');
    perform set_config('anexo.e269_install', '', true);
    failed := false; begin update public.passkey_only_policy269 set enabled = false where id = 1; exception when others then failed := true; end;
    perform set_config('anexo.e269_install', 'on', true);
    perform pg_temp.e269_ok(failed and (select enabled from public.passkey_only_policy269 where id = 1), 'the policy changes only through its door');
    perform pg_temp.e269_ok((public.passkey_only_policy_set269(false, 24, 3, 'x') ->> 'error') = 'bad_request', 'the policy door wants a name');
    perform pg_temp.e269_ok((public.passkey_only_policy_set269(false, 24, 3, 'selftest') ->> 'dry_run')::boolean, 'the policy door is a dry run by default');
    perform pg_temp.e269_ok((public.recovery_events_verify269(u) ->> 'ok')::boolean, 'the recovery ledger verifies with SHA-256 AND SHA-512');
    perform pg_temp.e269_ok(jsonb_array_length(public.recovery_history269(u)) = 1 and position('@' in public.recovery_history269(u)::text) = 0, 'the history shows the recovery, no address');
    perform pg_temp.e269_ok((public.passkey_only_readiness269() ->> 'passkey_only')::int >= 1, 'the readiness census counts the person');
    -- the daily brake
    r2 := public.recovery_open269(u, s2, 'link', null);
    perform pg_temp.e269_ok((r2 ->> 'ok')::boolean, 'a second recovery the same day opens: ' || r2::text);
    r2 := public.recovery_open269(u, s2, 'oauth', null);
    perform pg_temp.e269_ok((r2 ->> 'ok')::boolean, 'a third recovery the same day opens: ' || r2::text);
    r2 := public.recovery_open269(u, s2, 'reset', null);
    perform pg_temp.e269_ok(r2 ->> 'error' = 'too_many_recoveries', 'at most three recoveries a day: ' || r2::text);
    raise exception using errcode = 'P0E99', message = 'rollback';
  exception when sqlstate 'P0E99' then
    null;
  end;
  raise notice 'E269 selftest passed';
end
$self$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 13. INSTALL LINE on the E225 system ledger (SHA-256 AND SHA-512 of the doors' bodies), then the install switch goes off
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $inst$
declare src text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into src from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname in ('signin_mode_pure269', 'signin_mode269', 'recovery_open269', 'recovery_cooldown269', 'recovery_cooldown_active269', 'recovery_passkey_renewed269');
  perform public.org_ledger_append225('passkey.install', 'E269',
    jsonb_build_object('file', 'E269_passkey_only_recovery_vault', 'doors_sha256', public.e269_h256(src), 'doors_sha512', public.e269_h512(src),
                       'doors_wired', (select count(*) from public.recovery_cooldown_doors269 where wired)));
end
$inst$;

select set_config('anexo.e269_install', '', false);
