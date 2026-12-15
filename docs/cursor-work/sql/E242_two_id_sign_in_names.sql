
-- E242 TWO-ID: ONE ACCOUNT, TWO SIGN-IN NAMES (name@anexomail.com, and after a verified domain name@yourcompany.com), WALLED, PROVEN AND LEDGERED
--   (awam, P7-AUTH AW-SIGNIN sub-phase S5 TWO-ID; 15 Dec 2026; his words 14 Dec 04:07 PKT: TWO IDS LOG IN TO ONE ACCOUNT, WRITTEN IN THE DATABASE AT ANY COST, AFTER SIGN-IN EVERYTHING
--   THE SAME, THE CHOICE IS THE USER'S, BASIC AND PRO @anexomail.com MANDATORY, OTHERS OPTIONAL BUT THE COMPANY ADDRESS ONLY AFTER THE FIRST LOGIN; 15 Dec 03:45: after the domain is verified
--   name@yourcompany.com, the user must have two ways to sign in; 15 Dec 04:00: MERI HAAN LEKIN PASSKEY MAIN RULE 52 KI DUNIYA KI SAB SE ADVANCE TECHNOLOGY USE HOGI, BAKI SQL DUNIYA KI
--   SUPER ADVANCE LIKHO 800+ LINES RULE 52 KI TECHNOLOGY BHAR DO; the @anexomail.com suffix stays printed by default, Basic and Pro mandatory, the other packages may edit or remove it;
--   BAKI OLD SQL SARI READ KERO EK BHI NAHI CHODO SAMNE RAKH KE KERO).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E242.sql
-- SCHEMA-FIRST: read before writing: the live snapshot of 8 Dec 2026: public.org_domains (id, org_id FK organisations ON DELETE CASCADE, domain lower + label regex, status
--   pending | verified | removed, verify_token, dkim_selector, dkim_public, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok, last_checked_at, verified_at, created_at; unique domain where status
--   <> removed), public.org_addresses (id, org_id FK, domain_id FK org_domains ON DELETE CASCADE, local_part lower + regex, address, kind mailbox | shared | alias, owner_user_id,
--   alias_target, active, created_at; unique address where active), public.org_members (org_id, user_id, email, role org_role enum, status), public.organisations (id, owner_id),
--   auth.users (id, email, last_sign_in_at), public.signin_events233 (E233: user_id, seq, kind session.seen | ...). Our own Rust (server/rust/loginx_core.rs anexomail_identity) maps
--   ANY typed text to local@anexomail.com today, so a company address can not sign in: this file adds the database half of the fix; the Rust half asks sign_in_name_resolve242 first.
--   Our own passkey code (server/rust/passkey_glue.rs) signs in with an EMPTY allowCredentials list and makes the passkey with residentKey required and user.id = the account id: a
--   passkey belongs to the ACCOUNT, never to a sign-in name, so nothing here touches passkeys and one passkey opens the account whichever name the person uses.
-- ADVANCE-RESEARCH: [S5 TWO-ID] web search 15 Dec 2026 (pages read, own words, nothing quoted): (1) Microsoft Entra "email as an alternate login ID": ONE identity, a SECOND sign-in name
--   that resolves to it, never a second account; the alternate name must be unique in the tenant and may not equal another user's primary name. APPLIED: one active second name per
--   account, unique for ever while active, never equal to any account's primary address (sign_in_name_check242 refuses taken_as_account), resolved to the primary address only.
--   (2) Chrome developer page on the WebAuthn Signal API: signalCurrentUserDetails tells the passkey manager that the name shown for a passkey changed; signalAllAcceptedCredentials lists the
--   passkeys the site still accepts so removed ones vanish; signalUnknownCredential marks a passkey the site no longer knows (Chrome 132, Edge 132, Safari 26; not Firefox). APPLIED IN THE
--   BROWSER (src/lib/passkey-signal.ts): this file only answers the names the browser shows (signin_names_list242 returns display_name = the company address when one is active).
--   (3) Google Workspace secondary domains and Zoho domain aliases (result lists only, not read): a second address of a user lives on a VERIFIED domain only. APPLIED: all five ticks.
--   NOT APPLIED, TOLD: an ML-DSA passkey (the COSE ML-DSA draft): no shipping authenticator makes one; the account answers are already signed Ed25519 AND ML-DSA-65 by the engine.
--   RULE 52: S = every add, remove, switch-off and refusal is a line on an append-only SHA-256 AND SHA-512 double chain checked by the database when written, its head is served for the
--   Rust signer (Ed25519 AND ML-DSA-65), the install line rides the E225 governance chain; M = not applicable; L = forced RLS, RESTRICTIVE deny, ENABLE ALWAYS walls, DDL guard, census.
-- E-SERIES-READ: E76 (account_class: one email = one class; the second name must be of the SAME class as the account, never a test name on a real account or the other way), E222 and E223
--   (the money wall pattern: quiet refusal there; here every refusal is an answer row, never an error, because the caller is a service door), E224 (org_members: role is the org_role enum,
--   compared as text; the history trigger is AFTER, so a sweep here is AFTER too and never blocks a people change), E225 (org_ledger_append225 + org_system_ledger225: the install line),
--   E233 (signin_events233: the FIRST sign-in is a session.seen line; the account names of the sign-in area; refusals as plain sentences; the brake of ten in ten minutes with ONE refused
--   line), E237 (his package table is the only truth; Business, Business Pro, Business Premium, Business Max are the Business set), E238 (package_seat_plan238: the LARGEST valid package of
--   the BUYER, read from entitlement_state, trial_accounts and the E201 subscription; a company with no package gets no second name), E239 (the ledger, the key wall and the DDL guard this
--   file copies: text of a line, a guard that recomputes both hashes, one writer, verify, head, install switch, wall census, final demand), E240 (class_of_user240, class_lock240: one
--   advisory lock per address, so a second-name add and a class change never race; FOUNDER NO LIMIT: nothing here counts companies), E241 (archive first, nothing deleted: a second
--   name is never deleted, it is switched off or removed and stays as evidence).
--
-- WHAT THIS FILE DOES (no row of any older table is changed):
--   1. Pure rules: sign_in_name_norm242, sign_in_name_shape242 (the address shape), sign_in_name_business242 (the Business set), sign_in_name_words242 (plain English for every reason).
--   2. public.sign_in_names242: one row per second name; ONE active name per account, ONE owner per address while active; identity never changes; off and removed are final (a new add is a
--      new row); never deleted, never truncated.
--   3. public.sign_in_name_events242: the append-only SHA-256 AND SHA-512 ledger; an address is NEVER written into it (only its SHA-256 and SHA-512); a line with an @ in its detail is refused.
--   4. sign_in_name_check242(account, address): every live condition in one place: own active mailbox, VERIFIED domain with all five ticks in the same company, an active member or the
--      owner, a Business package, the first sign-in done, not an @anexomail.com address, not any account's primary address, the same class as the account.
--   5. The doors (service role only, refusals as data): add, remove, resolve (re-checks live, switches a failed name off and answers nothing), list (names, candidates, the display name for
--      the passkey manager), the switch-off sweep, census, numbers.
--   6. Switch-off triggers (AFTER, never blocking): a domain that loses a tick or is removed, a mailbox that goes inactive or changes owner, a member who leaves.
--   7. Walls: forced row level security, RESTRICTIVE deny for the client roles, ENABLE ALWAYS triggers, a DDL guard, a wall census that must be EMPTY.
--   8. Selftest with refusals (rolled back, SQLSTATE P0E42), the install line on the E225 ledger, the final demand.

do $pre$
declare t text;
begin
  perform set_config('anexo.e242_install', 'on', false);
  foreach t in array array['organisations', 'org_members', 'org_domains', 'org_addresses'] loop
    if to_regclass('public.' || t) is null then raise exception 'E242: public.% is missing; nothing was changed', t; end if;
  end loop;
  if to_regprocedure('public.account_class(text)') is null then raise exception 'E242: account_class (E76) is missing; nothing was changed'; end if;
  if to_regprocedure('public.class_of_user240(uuid, text)') is null or to_regprocedure('public.class_lock240(text)') is null then raise exception 'E242: E240 is missing; run it first; nothing was changed'; end if;
  if to_regprocedure('public.package_seat_plan238(uuid)') is null then raise exception 'E242: package_seat_plan238 (E238) is missing; nothing was changed'; end if;
  if not exists (select 1 from pg_extension where extname = 'pgcrypto') and to_regprocedure('public.digest(text, text)') is null and to_regprocedure('extensions.digest(text, text)') is null then
    raise notice 'E242: pgcrypto is not listed; sha256() and sha512() of PostgreSQL 11+ are used, nothing more is needed';
  end if;
end
$pre$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. PURE RULES
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.sign_in_name_norm242(p text) returns text
language sql immutable set search_path = pg_catalog as $$
  select lower(btrim(coalesce(p, '')));
$$;

-- the shape of a second name: local@domain, the local part as org_addresses allows it, the domain as org_domains allows it, at most 254 characters, never @anexomail.com
create or replace function public.sign_in_name_shape242(p text) returns text
language plpgsql immutable set search_path = pg_catalog as $$
declare a text := public.sign_in_name_norm242(p); l text; d text;
begin
  if a = '' then return 'address_required'; end if;
  if length(a) > 254 or a !~ '^[^@\s]+@[^@\s]+$' then return 'bad_address'; end if;
  l := split_part(a, '@', 1); d := split_part(a, '@', 2);
  if l !~ '^[a-z0-9]([a-z0-9._-]{0,62}[a-z0-9])?$' then return 'bad_address'; end if;
  if d !~ '^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)+$' then return 'bad_address'; end if;
  if d = 'anexomail.com' or d like '%.anexomail.com' then return 'anexomail_address'; end if;
  return 'ok';
end;
$$;

-- the Business set of his package table (E237): only these packages may add a company sign-in name; Basic and Pro keep @anexomail.com only (his 14 Dec 04:07 word)
create or replace function public.sign_in_name_business242(p_plan text) returns boolean
language sql immutable set search_path = pg_catalog as $$
  select coalesce(lower(btrim(p_plan)) in ('business', 'business_pro', 'business_premium', 'business_max'), false);
$$;

create or replace function public.sign_in_name_h256_242(p text) returns text
language sql immutable set search_path = pg_catalog as $$
  select encode(sha256(convert_to(public.sign_in_name_norm242(p), 'UTF8')), 'hex');
$$;
create or replace function public.sign_in_name_h512_242(p text) returns text
language sql immutable set search_path = pg_catalog as $$
  select encode(sha512(convert_to(public.sign_in_name_norm242(p), 'UTF8')), 'hex');
$$;

-- plain English for every answer of the doors (the Account page shows these words; no technology word, no address of another person)
create or replace function public.sign_in_name_words242(p_reason text) returns text
language sql immutable set search_path = pg_catalog as $$
  select case p_reason
    when 'ok'                     then 'Done.'
    when 'address_required'       then 'Choose your company address first.'
    when 'bad_address'            then 'That is not a valid email address.'
    when 'anexomail_address'      then 'Your @anexomail.com name already works. Add your company address instead.'
    when 'not_your_mailbox'       then 'You can only add a company address that is your own mailbox.'
    when 'domain_not_verified'    then 'Verify your domain first. Then you can add your company address here.'
    when 'no_own_mailbox'         then 'Your domain is verified. Create your own mailbox on it first (Domains page), then add it here.'
    when 'not_a_member'           then 'You are not an active member of this company.'
    when 'package_not_business'   then 'Company sign-in names come with Business, Business Pro, Business Premium and Business Max.'
    when 'first_sign_in_needed'   then 'Sign in once with your @anexomail.com name first.'
    when 'taken_as_account'       then 'This address cannot be used as a sign-in name.'
    when 'taken'                  then 'This address cannot be used as a sign-in name.'
    when 'class_mismatch'         then 'This address cannot be used as a sign-in name.'
    when 'already_has_one'        then 'You already have a company sign-in name. Remove it first to add another.'
    when 'unknown_account'        then 'Sign in again, then try once more.'
    when 'not_found'              then 'That sign-in name was not found.'
    when 'too_many'               then 'Too many tries. Wait a few minutes, then try again.'
    else 'Something went wrong. Try again in a minute.' end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE TABLES
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.sign_in_names242 (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null,
  address     text not null check (address = lower(address) and public.sign_in_name_shape242(address) = 'ok'),
  addr256     text not null check (addr256 ~ '^[0-9a-f]{64}$'),
  addr512     text not null check (addr512 ~ '^[0-9a-f]{128}$'),
  org_id      uuid not null,
  address_id  uuid not null,
  domain_id   uuid not null,
  state       text not null default 'active' check (state in ('active', 'off', 'removed')),
  off_reason  text check (off_reason is null or off_reason ~ '^[a-z_]{2,40}$'),
  created_at  timestamptz not null default clock_timestamp(),
  changed_at  timestamptz,
  add_seq     bigint,
  constraint sign_in_names242_hash_fits check (addr256 = encode(sha256(convert_to(address, 'UTF8')), 'hex') and addr512 = encode(sha512(convert_to(address, 'UTF8')), 'hex')),
  constraint sign_in_names242_state_fits check ((state = 'active' and off_reason is null and changed_at is null) or (state <> 'active' and off_reason is not null and changed_at is not null))
);
create unique index if not exists sign_in_names242_one_active_per_account on public.sign_in_names242 (user_id) where state = 'active';
create unique index if not exists sign_in_names242_one_owner_per_address on public.sign_in_names242 (address) where state = 'active';
create index if not exists sign_in_names242_org on public.sign_in_names242 (org_id) where state = 'active';
create index if not exists sign_in_names242_user_at on public.sign_in_names242 (user_id, created_at desc);

create table if not exists public.sign_in_name_events242 (
  seq      bigint primary key,
  kind     text not null check (kind in ('add', 'remove', 'off', 'refused', 'resolve.off')),
  name_id  uuid,
  user_id  uuid,
  detail   jsonb not null default '{}'::jsonb check (position('@' in detail::text) = 0),
  at       timestamptz not null,
  prev256  text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256     text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512  text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512     text not null check (h512 ~ '^[0-9a-f]{128}$')
);
create index if not exists sign_in_name_events242_user_at on public.sign_in_name_events242 (user_id, at desc);
create index if not exists sign_in_name_events242_kind_at on public.sign_in_name_events242 (kind, at desc);

-- the brake: tries per account in the current window (an add that fails counts too); one row per account, the window starts again after an hour
create table if not exists public.sign_in_name_brake242 (
  user_id      uuid primary key,
  window_start timestamptz not null,
  tries        integer not null default 0 check (tries >= 0)
);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE LEDGER: text of a line, the guard that recomputes both hashes when a line is written, the one writer, the verifier, the head for the signer
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.sign_in_name_event_text242(p_seq bigint, p_kind text, p_name uuid, p_user uuid, p_detail jsonb, p_at timestamptz) returns text
language sql immutable set search_path = public, pg_temp as $$
  select concat_ws(E'\n', 'anexo-signin-name-event-v1', p_seq::text, p_kind, coalesce(p_name::text, '-'), coalesce(p_user::text, '-'), p_detail::text,
                   to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));
$$;

create or replace function public.sign_in_name_events_guard242() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; t text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E242: the sign-in name ledger is never truncated' using errcode = '42501'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E242: a sign-in name ledger line is never changed or removed' using errcode = '42501'; end if;
  perform pg_advisory_xact_lock(hashtextextended('signin_name242:ledger', 0));
  select e.seq, e.h256, e.h512 into l from public.sign_in_name_events242 e order by e.seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E242: ledger line out of order' using errcode = '23514'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then
    raise exception 'E242: ledger line does not follow the line before' using errcode = '23514';
  end if;
  t := public.sign_in_name_event_text242(new.seq, new.kind, new.name_id, new.user_id, new.detail, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E242: ledger line hash is wrong' using errcode = '23514';
  end if;
  return new;
end;
$$;

create or replace function public.sign_in_name_event_append242(p_kind text, p_name uuid, p_user uuid, p_detail jsonb) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; v_seq bigint; v_p256 text; v_p512 text; v_h256 text; v_h512 text; v_at timestamptz := clock_timestamp(); t text; d jsonb := coalesce(p_detail, '{}'::jsonb);
begin
  perform pg_advisory_xact_lock(hashtextextended('signin_name242:ledger', 0));
  select e.seq, e.h256, e.h512 into l from public.sign_in_name_events242 e order by e.seq desc limit 1;
  v_seq := coalesce(l.seq, 0) + 1; v_p256 := coalesce(l.h256, repeat('0', 64)); v_p512 := coalesce(l.h512, repeat('0', 128));
  t := public.sign_in_name_event_text242(v_seq, p_kind, p_name, p_user, d, v_at);
  v_h256 := encode(sha256(convert_to(v_p256 || E'\n' || t, 'UTF8')), 'hex'); v_h512 := encode(sha512(convert_to(v_p512 || E'\n' || t, 'UTF8')), 'hex');
  insert into public.sign_in_name_events242 (seq, kind, name_id, user_id, detail, at, prev256, h256, prev512, h512) values (v_seq, p_kind, p_name, p_user, d, v_at, v_p256, v_h256, v_p512, v_h512);
  return jsonb_build_object('seq', v_seq, 'h256', v_h256, 'h512', v_h512);
end;
$$;

create or replace function public.sign_in_name_events_verify242() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r record; v_seq bigint := 0; v_h256 text := repeat('0', 64); v_h512 text := repeat('0', 128); t text; n bigint := 0;
begin
  for r in select * from public.sign_in_name_events242 e order by e.seq loop
    t := public.sign_in_name_event_text242(r.seq, r.kind, r.name_id, r.user_id, r.detail, r.at);
    if r.seq <> v_seq + 1 then return jsonb_build_object('ok', false, 'error', 'gap_or_reorder', 'seq', r.seq); end if;
    if r.prev256 <> v_h256 or r.h256 <> encode(sha256(convert_to(r.prev256 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'seq', r.seq); end if;
    if r.prev512 <> v_h512 or r.h512 <> encode(sha512(convert_to(r.prev512 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'seq', r.seq); end if;
    v_seq := r.seq; v_h256 := r.h256; v_h512 := r.h512; n := n + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n);
end;
$$;

-- the head of the ledger for the Rust signer (Ed25519 AND ML-DSA-65): the number of lines and both hashes of the last one
create or replace function public.sign_in_name_head242() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select jsonb_build_object('seq', e.seq, 'h256', e.h256, 'h512', e.h512) from public.sign_in_name_events242 e order by e.seq desc limit 1),
                  jsonb_build_object('seq', 0, 'h256', repeat('0', 64), 'h512', repeat('0', 128)));
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE NAME WALL: a name is never removed from the table, its identity never changes, off and removed are final, the add line is written once
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.sign_in_names_guard242() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E242: the sign-in names are never truncated' using errcode = '42501'; end if;
  if tg_op = 'DELETE' then raise exception 'E242: a sign-in name row is never removed (it is switched off or removed by state)' using errcode = '42501'; end if;
  if tg_op = 'INSERT' then
    if new.state <> 'active' then raise exception 'E242: a new sign-in name starts active' using errcode = '23514'; end if;
    if coalesce(current_setting('anexo.e242_door', true), '') <> 'add' then raise exception 'E242: a sign-in name is added only through sign_in_name_add242' using errcode = '42501'; end if;
    return new;
  end if;
  if new.id is distinct from old.id or new.user_id is distinct from old.user_id or new.address is distinct from old.address or new.addr256 is distinct from old.addr256
     or new.addr512 is distinct from old.addr512 or new.org_id is distinct from old.org_id or new.address_id is distinct from old.address_id or new.domain_id is distinct from old.domain_id
     or new.created_at is distinct from old.created_at then
    raise exception 'E242: the identity of a sign-in name never changes' using errcode = '42501';
  end if;
  if old.state <> 'active' and (new.state is distinct from old.state or new.off_reason is distinct from old.off_reason or new.changed_at is distinct from old.changed_at) then
    raise exception 'E242: a switched-off or removed sign-in name is final (add it again as a new name)' using errcode = '42501';
  end if;
  if old.add_seq is not null and new.add_seq is distinct from old.add_seq then raise exception 'E242: the ledger line of an add never changes' using errcode = '42501'; end if;
  return new;
end;
$$;

create or replace function public.sign_in_name_brake_guard242() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E242: the brake is never truncated' using errcode = '42501'; end if;
  if tg_op = 'DELETE' then raise exception 'E242: a brake row is never removed' using errcode = '42501'; end if;
  return new;
end;
$$;

do $trg$
declare w record;
begin
  for w in select * from (values
      ('public.sign_in_name_events242', 'sign_in_name_events_guard242', 'before insert or update or delete', 'row',       'sign_in_name_events_guard242'),
      ('public.sign_in_name_events242', 'sign_in_name_events_trunc242', 'before truncate',                   'statement', 'sign_in_name_events_guard242'),
      ('public.sign_in_names242',       'sign_in_names_guard242',       'before insert or update or delete', 'row',       'sign_in_names_guard242'),
      ('public.sign_in_names242',       'sign_in_names_trunc242',       'before truncate',                   'statement', 'sign_in_names_guard242'),
      ('public.sign_in_name_brake242',  'sign_in_name_brake_guard242',  'before delete',                     'row',       'sign_in_name_brake_guard242'),
      ('public.sign_in_name_brake242',  'sign_in_name_brake_trunc242',  'before truncate',                   'statement', 'sign_in_name_brake_guard242')) v(t, n, ev, lvl, fn) loop
    if not exists (select 1 from pg_trigger where tgrelid = w.t::regclass and tgname = w.n) then
      execute format('create trigger %I %s on %s for each %s execute function public.%I()', w.n, w.ev, w.t, w.lvl, w.fn);
    end if;
    execute format('alter table %s enable always trigger %I', w.t, w.n);
  end loop;
end
$trg$;

-- rights: no client role holds anything; the service role may only read (the doors write); forced row level security with a RESTRICTIVE deny for the client roles
do $acl$
declare t text;
begin
  foreach t in array array['public.sign_in_names242', 'public.sign_in_name_events242', 'public.sign_in_name_brake242'] loop
    execute format('alter table %s enable row level security', t);
    execute format('alter table %s force row level security', t);
    execute format('revoke all on %s from public', t);
    execute format('revoke all on %s from anon, authenticated', t);
    execute format('revoke all on %s from service_role', t);
    if not exists (select 1 from pg_policy where polrelid = t::regclass and polname = 'signin_name242_service') then
      execute format('create policy signin_name242_service on %s for all to service_role, %I using (true) with check (true)', t, current_user);
    end if;
    if not exists (select 1 from pg_policy where polrelid = t::regclass and polname = 'signin_name242_deny_client') then
      execute format('create policy signin_name242_deny_client on %s as restrictive for all to anon, authenticated using (false) with check (false)', t);
    end if;
  end loop;
  grant select on public.sign_in_names242, public.sign_in_name_events242 to service_role;
end
$acl$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. THE LIVE CHECK: every condition of his rules in one place; answers 'ok' or ONE reason (the first that fails, in this order)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the first sign-in: an E233 session.seen line, else the auth service's own last sign-in time (two witnesses, either is enough; none means not yet)
create or replace function public.sign_in_name_first_done242(p_user uuid) returns boolean
language plpgsql stable security definer set search_path = public, auth, pg_temp as $$
declare ok boolean := false;
begin
  if p_user is null then return false; end if;
  if to_regclass('public.signin_events233') is not null then
    execute 'select exists (select 1 from public.signin_events233 e where e.user_id = $1 and e.kind = ''session.seen'')' into ok using p_user;
    if ok then return true; end if;
  end if;
  if exists (select 1 from information_schema.columns c where c.table_schema = 'auth' and c.table_name = 'users' and c.column_name = 'last_sign_in_at') then
    execute 'select exists (select 1 from auth.users u where u.id = $1 and u.last_sign_in_at is not null)' into ok using p_user;
  end if;
  return coalesce(ok, false);
end;
$$;

-- an active member of the company, or its owner (the role is the org_role enum of E224: compared as text)
create or replace function public.sign_in_name_member242(p_org uuid, p_user uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (select 1 from public.organisations g where g.id = p_org and g.owner_id = p_user)
      or exists (select 1 from public.org_members m where m.org_id = p_org and m.user_id = p_user and coalesce(m.status::text, 'active') = 'active');
$$;

-- the package of the company, as E238 reads it for the buyer (the largest valid package); null = no package
create or replace function public.sign_in_name_plan242(p_org uuid) returns text
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare p text;
begin
  select s.plan into p from public.package_seat_plan238(p_org) s limit 1;
  return p;
exception when others then
  return null;
end;
$$;

create or replace function public.sign_in_name_check242(p_user uuid, p_address text, p_skip_name uuid default null) returns text
language plpgsql stable security definer set search_path = public, auth, pg_temp as $$
declare a text := public.sign_in_name_norm242(p_address); s text; r record; d record; primary_email text;
begin
  if p_user is null then return 'unknown_account'; end if;
  select lower(u.email) into primary_email from auth.users u where u.id = p_user;
  if primary_email is null then return 'unknown_account'; end if;
  s := public.sign_in_name_shape242(a);
  if s <> 'ok' then return s; end if;
  select o.id, o.org_id, o.domain_id, o.kind, o.owner_user_id, o.active into r from public.org_addresses o where lower(o.address) = a and o.active order by o.created_at limit 1;
  if r.id is null or r.kind <> 'mailbox' or r.owner_user_id is distinct from p_user then return 'not_your_mailbox'; end if;
  select x.id, x.org_id, x.domain, x.status, x.txt_ok, x.mx_ok, x.spf_ok, x.dkim_ok, x.dmarc_ok into d from public.org_domains x where x.id = r.domain_id;
  if d.id is null or d.org_id is distinct from r.org_id or d.status <> 'verified' or not (d.txt_ok and d.mx_ok and d.spf_ok and d.dkim_ok and d.dmarc_ok) or split_part(a, '@', 2) <> d.domain then
    return 'domain_not_verified';
  end if;
  if not public.sign_in_name_member242(r.org_id, p_user) then return 'not_a_member'; end if;
  if not public.sign_in_name_business242(public.sign_in_name_plan242(r.org_id)) then return 'package_not_business'; end if;
  if not public.sign_in_name_first_done242(p_user) then return 'first_sign_in_needed'; end if;
  if exists (select 1 from auth.users u where lower(u.email) = a) then return 'taken_as_account'; end if;
  if exists (select 1 from public.sign_in_names242 n where n.address = a and n.state = 'active' and n.user_id <> p_user and n.id is distinct from p_skip_name) then return 'taken'; end if;
  if public.account_class(a) is distinct from public.class_of_user240(p_user, null) then return 'class_mismatch'; end if;
  return 'ok';
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE DOORS (service role only; every refusal is an answer, never an error)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- ONE refused line per account and reason in ten minutes; the brake counts every try
create or replace function public.sign_in_name_refused242(p_user uuid, p_reason text) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if not exists (select 1 from public.sign_in_name_events242 e where e.user_id is not distinct from p_user and e.kind = 'refused' and e.detail ->> 'reason' = p_reason
                    and e.at > clock_timestamp() - interval '10 minutes') then
    perform public.sign_in_name_event_append242('refused', null, p_user, jsonb_build_object('reason', p_reason));
  end if;
end;
$$;

create or replace function public.sign_in_name_brake_take242(p_user uuid) returns boolean
language plpgsql security definer set search_path = public, pg_temp as $$
declare b record; now_ts timestamptz := clock_timestamp();
begin
  if p_user is null then return false; end if;
  insert into public.sign_in_name_brake242 (user_id, window_start, tries) values (p_user, now_ts, 0) on conflict (user_id) do nothing;
  select * into b from public.sign_in_name_brake242 x where x.user_id = p_user for update;
  if b.window_start < now_ts - interval '1 hour' then
    update public.sign_in_name_brake242 set window_start = now_ts, tries = 1 where user_id = p_user;
    return true;
  end if;
  if b.tries >= 10 then return false; end if;
  update public.sign_in_name_brake242 set tries = b.tries + 1 where user_id = p_user;
  return true;
end;
$$;

create or replace function public.sign_in_name_answer242(p_ok boolean, p_reason text, p_extra jsonb default '{}'::jsonb) returns jsonb
language sql immutable set search_path = public, pg_temp as $$
  select jsonb_build_object('ok', p_ok, 'reason', p_reason, 'words', public.sign_in_name_words242(p_reason)) || coalesce(p_extra, '{}'::jsonb);
$$;

-- ADD: one transaction; locks the account and the address (class_lock240 is the same lock a class change takes); the brake; one active name per account; every live condition; ONE ledger line
create or replace function public.sign_in_name_add242(p_user uuid, p_address text) returns jsonb
language plpgsql security definer set search_path = public, auth, pg_temp as $$
declare a text := public.sign_in_name_norm242(p_address); why text; r record; v_id uuid := gen_random_uuid(); led jsonb;
begin
  if p_user is null then return public.sign_in_name_answer242(false, 'unknown_account'); end if;
  perform pg_advisory_xact_lock(hashtextextended('signin_name242:user:' || p_user::text, 242));
  perform public.class_lock240(a);
  if not public.sign_in_name_brake_take242(p_user) then
    perform public.sign_in_name_refused242(p_user, 'too_many');
    return public.sign_in_name_answer242(false, 'too_many');
  end if;
  if exists (select 1 from public.sign_in_names242 n where n.user_id = p_user and n.state = 'active') then
    perform public.sign_in_name_refused242(p_user, 'already_has_one');
    return public.sign_in_name_answer242(false, 'already_has_one');
  end if;
  why := public.sign_in_name_check242(p_user, a);
  if why <> 'ok' then
    perform public.sign_in_name_refused242(p_user, why);
    return public.sign_in_name_answer242(false, why);
  end if;
  select o.id, o.org_id, o.domain_id into r from public.org_addresses o where lower(o.address) = a and o.active order by o.created_at limit 1;
  perform set_config('anexo.e242_door', 'add', true);
  insert into public.sign_in_names242 (id, user_id, address, addr256, addr512, org_id, address_id, domain_id)
  values (v_id, p_user, a, public.sign_in_name_h256_242(a), public.sign_in_name_h512_242(a), r.org_id, r.id, r.domain_id);
  perform set_config('anexo.e242_door', '', true);
  led := public.sign_in_name_event_append242('add', v_id, p_user, jsonb_build_object('addr256', public.sign_in_name_h256_242(a), 'addr512', public.sign_in_name_h512_242(a), 'org', r.org_id));
  update public.sign_in_names242 set add_seq = (led ->> 'seq')::bigint where id = v_id;
  return public.sign_in_name_answer242(true, 'ok', jsonb_build_object('id', v_id, 'address', a, 'seq', (led ->> 'seq')::bigint));
end;
$$;

-- REMOVE: the person's own active name; the answer is the same for a missing name and a name of another account (nothing is told)
create or replace function public.sign_in_name_remove242(p_user uuid, p_id uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare n record;
begin
  if p_user is null then return public.sign_in_name_answer242(false, 'unknown_account'); end if;
  perform pg_advisory_xact_lock(hashtextextended('signin_name242:user:' || p_user::text, 242));
  select * into n from public.sign_in_names242 x where x.id = p_id and x.user_id = p_user and x.state = 'active' for update;
  if n.id is null then
    perform public.sign_in_name_refused242(p_user, 'not_found');
    return public.sign_in_name_answer242(false, 'not_found');
  end if;
  update public.sign_in_names242 set state = 'removed', off_reason = 'removed_by_person', changed_at = clock_timestamp() where id = n.id;
  perform public.sign_in_name_event_append242('remove', n.id, p_user, jsonb_build_object('addr256', n.addr256, 'addr512', n.addr512));
  return public.sign_in_name_answer242(true, 'ok', jsonb_build_object('id', n.id));
end;
$$;

-- SWITCH OFF one name for a reason (inner: the sweep, resolve and the triggers use it); a name already off stays as it is
create or replace function public.sign_in_name_off242(p_id uuid, p_reason text, p_kind text default 'off') returns boolean
language plpgsql security definer set search_path = public, pg_temp as $$
declare n record;
begin
  select * into n from public.sign_in_names242 x where x.id = p_id and x.state = 'active' for update;
  if n.id is null then return false; end if;
  update public.sign_in_names242 set state = 'off', off_reason = left(regexp_replace(coalesce(p_reason, 'unknown'), '[^a-z_]', '_', 'g'), 40), changed_at = clock_timestamp() where id = n.id;
  perform public.sign_in_name_event_append242(case when p_kind = 'resolve.off' then 'resolve.off' else 'off' end, n.id, n.user_id,
                                               jsonb_build_object('addr256', n.addr256, 'reason', p_reason));
  return true;
end;
$$;

-- RESOLVE (called by the sign-in doors before the password goes to the auth service): typed text -> the account's primary address, or nothing.
--   An @anexomail.com address or a bare name answers nothing (the caller keeps its old rule). A company name is re-checked LIVE; a failed one is switched off and answers nothing.
--   The answer never says why (a sign-in must not tell anybody which addresses exist).
create or replace function public.sign_in_name_resolve242(p_typed text) returns text
language plpgsql security definer set search_path = public, auth, pg_temp as $$
declare a text := public.sign_in_name_norm242(p_typed); n record; why text; e text;
begin
  if public.sign_in_name_shape242(a) <> 'ok' then return null; end if;
  select * into n from public.sign_in_names242 x where x.address = a and x.state = 'active';
  if n.id is null then return null; end if;
  why := public.sign_in_name_check242(n.user_id, a, n.id);
  if why <> 'ok' then
    perform public.sign_in_name_off242(n.id, why, 'resolve.off');
    return null;
  end if;
  select lower(u.email) into e from auth.users u where u.id = n.user_id;
  return e;
end;
$$;

-- WHY there is nothing to add when the person owns NO mailbox (15 Dec 2026, his 05:50 word: the hint must say the real reason): a verified domain with all five ticks
-- in one of his companies means his own mailbox is what is missing ('no_own_mailbox'); otherwise the domain is what is missing ('domain_not_verified')
create or replace function public.sign_in_name_no_mailbox_why242(p_user uuid) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select case when exists (select 1 from public.org_domains d where d.status = 'verified' and d.txt_ok and d.mx_ok and d.spf_ok and d.dkim_ok and d.dmarc_ok
                              and public.sign_in_name_member242(d.org_id, p_user))
              then 'no_own_mailbox' else 'domain_not_verified' end;
$$;
revoke all on function public.sign_in_name_no_mailbox_why242(uuid) from public;
revoke all on function public.sign_in_name_no_mailbox_why242(uuid) from anon, authenticated;
grant execute on function public.sign_in_name_no_mailbox_why242(uuid) to service_role;

-- LIST (the Account page): the names of ONE account, the mailboxes it could add, whether the Add button shows, and the name the passkey manager should show (WebAuthn Signal API)
create or replace function public.sign_in_names_list242(p_user uuid) returns jsonb
language plpgsql security definer set search_path = public, auth, pg_temp as $$
declare names jsonb; cands jsonb := '[]'::jsonb; primary_email text; act record; c record; why text; first_why text;
begin
  select lower(u.email) into primary_email from auth.users u where u.id = p_user;
  if primary_email is null then return public.sign_in_name_answer242(false, 'unknown_account'); end if;
  -- a name whose conditions no longer hold is switched off before it is shown (the page never shows a name that would not sign in)
  for act in select x.id, x.address from public.sign_in_names242 x where x.user_id = p_user and x.state = 'active' loop
    why := public.sign_in_name_check242(p_user, act.address, act.id);
    if why <> 'ok' then perform public.sign_in_name_off242(act.id, why); end if;
  end loop;
  select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'address', x.address, 'state', x.state, 'off_reason', x.off_reason, 'off_words',
           case when x.state = 'off' then public.sign_in_name_words242(x.off_reason) end, 'since', x.created_at, 'changed_at', x.changed_at) order by (x.state = 'active') desc, x.created_at desc), '[]'::jsonb)
    into names from (select * from public.sign_in_names242 y where y.user_id = p_user order by y.created_at desc limit 20) x;
  select n.address into act from public.sign_in_names242 n where n.user_id = p_user and n.state = 'active';
  if act.address is null then
    for c in select lower(o.address) as address from public.org_addresses o where o.owner_user_id = p_user and o.active and o.kind = 'mailbox' order by o.created_at limit 20 loop
      why := public.sign_in_name_check242(p_user, c.address);
      if why = 'ok' then cands := cands || to_jsonb(c.address); elsif first_why is null then first_why := why; end if;
    end loop;
  end if;
  return jsonb_build_object('ok', true, 'primary', primary_email, 'active', act.address, 'names', names, 'candidates', cands,
    'can_add', act.address is null and jsonb_array_length(cands) > 0,
    'add_hint', case when act.address is null and jsonb_array_length(cands) = 0 then public.sign_in_name_words242(coalesce(first_why, public.sign_in_name_no_mailbox_why242(p_user))) end,
    'display_name', coalesce(act.address, primary_email));
end;
$$;

-- SWEEP one company (or every company when null): every active name is re-checked; a failed one is switched off with its reason. Returns how many were switched off.
create or replace function public.sign_in_name_sweep242(p_org uuid default null) returns integer
language plpgsql security definer set search_path = public, pg_temp as $$
declare n record; why text; k integer := 0;
begin
  for n in select x.id, x.user_id, x.address from public.sign_in_names242 x where x.state = 'active' and (p_org is null or x.org_id = p_org) loop
    why := public.sign_in_name_check242(n.user_id, n.address, n.id);
    if why <> 'ok' and public.sign_in_name_off242(n.id, why) then k := k + 1; end if;
  end loop;
  return k;
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. SWITCH-OFF TRIGGERS: AFTER the change, never blocking it (any fault is a warning; resolve re-checks live in any case)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.sign_in_name_watch242() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_org uuid;
begin
  v_org := case when tg_op = 'DELETE' then old.org_id else coalesce(new.org_id, old.org_id) end;
  if v_org is null or to_regclass('public.sign_in_names242') is null then return null; end if;
  if not exists (select 1 from public.sign_in_names242 x where x.org_id = v_org and x.state = 'active') then return null; end if;
  begin
    perform public.sign_in_name_sweep242(v_org);
    if tg_op = 'UPDATE' and new.org_id is distinct from old.org_id then perform public.sign_in_name_sweep242(old.org_id); end if;
  exception when others then
    raise warning 'E242: the sign-in name sweep after a change of % could not run (%); resolve re-checks live in any case', tg_table_name, sqlstate;
  end;
  return null;
end;
$$;

do $watch$
declare w record;
begin
  for w in select * from (values
      ('public.org_domains',   'sign_in_name_watch_domains242',   'after update or delete'),
      ('public.org_addresses', 'sign_in_name_watch_addresses242', 'after update or delete'),
      ('public.org_members',   'sign_in_name_watch_members242',   'after update or delete')) v(t, n, ev) loop
    if not exists (select 1 from pg_trigger where tgrelid = w.t::regclass and tgname = w.n) then
      execute format('create trigger %I %s on %s for each row execute function public.sign_in_name_watch242()', w.n, w.ev, w.t);
    end if;
    execute format('alter table %s enable always trigger %I', w.t, w.n);
  end loop;
end
$watch$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. THE CENSUS (numbers only: no account id, no address) and the drift lists (must be EMPTY)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.sign_in_names_counts242() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'active', (select count(*) from public.sign_in_names242 where state = 'active'),
    'off', (select count(*) from public.sign_in_names242 where state = 'off'),
    'removed', (select count(*) from public.sign_in_names242 where state = 'removed'),
    'companies_with_names', (select count(distinct org_id) from public.sign_in_names242 where state = 'active'),
    'ledger_lines', (select count(*) from public.sign_in_name_events242),
    'refused_lines_24h', (select count(*) from public.sign_in_name_events242 where kind = 'refused' and at > clock_timestamp() - interval '24 hours'),
    'off_by_reason', coalesce((select jsonb_object_agg(r, c) from (select off_reason r, count(*) c from public.sign_in_names242 where state = 'off' group by 1) z), '{}'::jsonb));
$$;

-- an active name that would not pass the live check now (the hash of the address only, never the address)
create or replace function public.sign_in_names_drift242() returns table (addr256 text, reason text)
language sql stable security definer set search_path = public, pg_temp as $$
  select n.addr256, public.sign_in_name_check242(n.user_id, n.address, n.id) from public.sign_in_names242 n
   where n.state = 'active' and public.sign_in_name_check242(n.user_id, n.address, n.id) <> 'ok';
$$;

-- an active name without its add line on the ledger, or a line that names a lost row (must be EMPTY)
create or replace function public.sign_in_names_ledger_drift242() returns table (item text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'active name without its add line: ' || n.addr256 from public.sign_in_names242 n
   where n.state = 'active' and (n.add_seq is null or not exists (select 1 from public.sign_in_name_events242 e where e.seq = n.add_seq and e.kind = 'add' and e.name_id = n.id))
  union all select 'ledger line names a missing name: ' || e.seq from public.sign_in_name_events242 e
   where e.name_id is not null and not exists (select 1 from public.sign_in_names242 n where n.id = e.name_id)
  union all select 'two active names on one account' from public.sign_in_names242 n where n.state = 'active' group by n.user_id having count(*) > 1;
$$;

create or replace function public.sign_in_names_wall_drift242() returns table (item text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'client right: ' || r || ' ' || pr || ' on ' || t
    from unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) pr,
         unnest(array['public.sign_in_names242', 'public.sign_in_name_events242', 'public.sign_in_name_brake242']) t
   where has_table_privilege(r, t, pr)
  union all select 'service role may write ' || t || ' directly (' || pr || ')' from unnest(array['insert', 'update', 'delete', 'truncate']) pr,
         unnest(array['public.sign_in_names242', 'public.sign_in_name_events242', 'public.sign_in_name_brake242']) t
   where has_table_privilege('service_role', t, pr)
  union all select 'row level security off or not forced: ' || c.relname from pg_class c
   where c.oid in ('public.sign_in_names242'::regclass, 'public.sign_in_name_events242'::regclass, 'public.sign_in_name_brake242'::regclass) and not (c.relrowsecurity and c.relforcerowsecurity)
  union all select 'wall trigger missing or not ENABLE ALWAYS: ' || w.n from (values
      ('public.sign_in_name_events242'::regclass, 'sign_in_name_events_guard242'), ('public.sign_in_name_events242'::regclass, 'sign_in_name_events_trunc242'),
      ('public.sign_in_names242'::regclass, 'sign_in_names_guard242'), ('public.sign_in_names242'::regclass, 'sign_in_names_trunc242'),
      ('public.sign_in_name_brake242'::regclass, 'sign_in_name_brake_guard242'), ('public.sign_in_name_brake242'::regclass, 'sign_in_name_brake_trunc242'),
      ('public.org_domains'::regclass, 'sign_in_name_watch_domains242'), ('public.org_addresses'::regclass, 'sign_in_name_watch_addresses242'),
      ('public.org_members'::regclass, 'sign_in_name_watch_members242')) w(t, n)
   where not exists (select 1 from pg_trigger g where g.tgrelid = w.t and g.tgname = w.n and g.tgenabled = 'A')
  union all select 'deny policy missing on ' || t::regclass::text
    from unnest(array['public.sign_in_names242'::regclass, 'public.sign_in_name_events242'::regclass, 'public.sign_in_name_brake242'::regclass]) t
   where not exists (select 1 from pg_policy p where p.polrelid = t and p.polname = 'signin_name242_deny_client' and not p.polpermissive)
  union all select 'unique index missing: ' || i.n from (values ('sign_in_names242_one_active_per_account'), ('sign_in_names242_one_owner_per_address')) i(n)
   where not exists (select 1 from pg_indexes x where x.schemaname = 'public' and x.indexname = i.n and x.indexdef ilike '%unique%')
  union all select 'a client role may run: ' || p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname ~ '^sign_in_name.*242$'
     and p.proname not in ('sign_in_name_norm242', 'sign_in_name_shape242', 'sign_in_name_business242', 'sign_in_name_h256_242', 'sign_in_name_h512_242', 'sign_in_name_words242',
                           'sign_in_name_event_text242', 'sign_in_name_answer242')
     and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))
  union all select 'the service role may run an inner writer: ' || p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname in ('sign_in_name_event_append242', 'sign_in_name_off242', 'sign_in_name_refused242', 'sign_in_name_brake_take242')
     and has_function_privilege('service_role', p.oid, 'execute');
$$;

do $facl$
declare f record;
begin
  for f in select p.oid::regprocedure as sig, p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^sign_in_name.*242$' loop
    execute format('revoke all on function %s from public', f.sig);
    execute format('revoke all on function %s from anon, authenticated', f.sig);
    if f.proname in ('sign_in_name_event_append242', 'sign_in_name_off242', 'sign_in_name_refused242', 'sign_in_name_brake_take242', 'sign_in_name_events_guard242',
                     'sign_in_names_guard242', 'sign_in_name_brake_guard242', 'sign_in_name_watch242') then
      execute format('revoke all on function %s from service_role', f.sig);
    else
      execute format('grant execute on function %s to service_role', f.sig);
    end if;
  end loop;
end
$facl$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. THE DDL GUARD: a later GRANT, a disabled wall, a dropped policy, a looser body of a door or a drop is refused
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.sign_in_name_guard242() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; pr record; v text;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity in ('public.sign_in_names242', 'public.sign_in_name_events242', 'public.sign_in_name_brake242'))
         or (r.object_type = 'function' and r.object_identity ~ '^public\.sign_in_name_(check|add|resolve|events_guard|event_append|watch|off|sweep)242\(')
         or (r.object_type = 'function' and r.object_identity ~ '^public\.sign_in_names_(guard|list|wall_drift)242\(') then
        raise exception 'E242 guard: % may not be dropped (company sign-in names need it); disable the event trigger sign_in_name_guard242_drop on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  for r in select objid from pg_event_trigger_ddl_commands() where object_type = 'function' loop
    select p.proname, p.prosrc, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
    if pr.nspname = 'public' and pr.proname = 'sign_in_name_check242' and (pr.prosrc not like '%verified%' or pr.prosrc not like '%dmarc_ok%' or pr.prosrc not like '%sign_in_name_business242%'
       or pr.prosrc not like '%sign_in_name_first_done242%' or pr.prosrc not like '%account_class%' or pr.prosrc not like '%owner_user_id%' or pr.prosrc not like '%taken_as_account%') then
      raise exception 'E242 guard: sign_in_name_check242 must keep every condition (own mailbox, verified domain with five ticks, Business package, first sign-in, same class, not an account address)' using errcode = '42501';
    end if;
    if pr.nspname = 'public' and pr.proname = 'sign_in_name_resolve242' and pr.prosrc not like '%sign_in_name_check242%' then
      raise exception 'E242 guard: sign_in_name_resolve242 must re-check every condition live' using errcode = '42501';
    end if;
    if pr.nspname = 'public' and pr.proname = 'sign_in_name_add242' and (pr.prosrc not like '%sign_in_name_check242%' or pr.prosrc not like '%class_lock240%' or pr.prosrc not like '%already_has_one%'
       or pr.prosrc not like '%sign_in_name_brake_take242%' or pr.prosrc not like '%sign_in_name_event_append242%') then
      raise exception 'E242 guard: sign_in_name_add242 must keep the check, the address lock, one name per account, the brake and its ledger line' using errcode = '42501';
    end if;
    if pr.nspname = 'public' and pr.proname = 'sign_in_name_business242' and (pr.prosrc like '%''basic''%' or pr.prosrc like '%''pro''%') then
      raise exception 'E242 guard: Basic and Pro keep @anexomail.com only (his word); sign_in_name_business242 may not name them' using errcode = '42501';
    end if;
    if pr.nspname = 'public' and pr.proname = 'sign_in_name_events_guard242' and (pr.prosrc not like '%sha512%' or pr.prosrc not like '%sha256%' or pr.prosrc not like '%never changed or removed%') then
      raise exception 'E242 guard: sign_in_name_events_guard242 must keep the SHA-256 AND SHA-512 check and the append-only rule' using errcode = '42501';
    end if;
    if pr.nspname = 'public' and pr.proname = 'sign_in_names_guard242' and (pr.prosrc not like '%never removed%' or pr.prosrc not like '%never changes%' or pr.prosrc not like '%is final%') then
      raise exception 'E242 guard: sign_in_names_guard242 must keep the name wall' using errcode = '42501';
    end if;
  end loop;
  if coalesce(current_setting('anexo.e242_install', true), '') = 'on' then return; end if;
  if to_regclass('public.sign_in_names242') is not null and to_regprocedure('public.sign_in_names_wall_drift242()') is not null then
    select string_agg(d.item, '; ') into v from public.sign_in_names_wall_drift242() d;
    if v is not null then raise exception 'E242 guard: this statement would open a sign-in name wall (%); it is refused', v using errcode = '42501'; end if;
  end if;
end;
$$;
revoke all on function public.sign_in_name_guard242() from public;
revoke all on function public.sign_in_name_guard242() from anon, authenticated, service_role;
do $guard$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'sign_in_name_guard242') then
      create event trigger sign_in_name_guard242 on ddl_command_end when tag in ('GRANT', 'ALTER TABLE', 'DROP POLICY', 'ALTER POLICY', 'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION', 'DROP INDEX')
        execute function public.sign_in_name_guard242();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'sign_in_name_guard242_drop') then
      create event trigger sign_in_name_guard242_drop on sql_drop execute function public.sign_in_name_guard242();
    end if;
  exception when insufficient_privilege then
    raise notice 'E242: the database owner cannot create event triggers here; the table walls stand, the DDL guard is not armed';
  end;
end
$guard$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. SELFTEST (every write is undone with SQLSTATE P0E42). The pure rules always; the data part when the live tables accept made-up rows (else a notice).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e242_ok(p_ok boolean, p_what text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'E242 selftest FAILED: %', p_what; end if;
end;
$$;
-- the first sign-in of a made-up account, written the way the live system writes it: the E233 writer, else the auth service's own column, else a plain line
create or replace function pg_temp.e242_seen(p_user uuid) returns void language plpgsql as $$
declare s uuid := gen_random_uuid();
begin
  if to_regprocedure('public.signin_event_append233(uuid, text, uuid, uuid, jsonb)') is not null then
    execute 'select public.signin_event_append233($1, ''session.seen'', $2, $2, ''{}''::jsonb)' using p_user, s;
  elsif exists (select 1 from information_schema.columns c where c.table_schema = 'auth' and c.table_name = 'users' and c.column_name = 'last_sign_in_at') then
    execute 'update auth.users set last_sign_in_at = now() where id = $1' using p_user;
  else
    execute 'insert into public.signin_events233 (user_id, seq, kind) values ($1, 1, ''session.seen'')' using p_user;
  end if;
end;
$$;
do $test$
declare u1 uuid := gen_random_uuid(); u2 uuid := gen_random_uuid(); u3 uuid := gen_random_uuid(); o1 uuid := gen_random_uuid(); o2 uuid := gen_random_uuid();
        d1 uuid := gen_random_uuid(); d2 uuid := gen_random_uuid(); a1 uuid := gen_random_uuid(); a2 uuid := gen_random_uuid(); a3 uuid := gen_random_uuid();
        tag text := substr(replace(gen_random_uuid()::text, '-', ''), 1, 10); dom1 text; dom2 text; e1 text; e2 text; e3 text; m1 text; m2 text; m3 text;
        j jsonb; n_id uuid; seeded boolean := true; i int; refused boolean; v text; lines bigint;
begin
  -- the pure rules (always)
  perform pg_temp.e242_ok(public.sign_in_name_shape242('Ali@Example.COM') = 'ok', 'shape: a company address is accepted, case folded');
  perform pg_temp.e242_ok(public.sign_in_name_shape242('ali@anexomail.com') = 'anexomail_address', 'shape: an @anexomail.com address is never a second name');
  perform pg_temp.e242_ok(public.sign_in_name_shape242('ali@mail.anexomail.com') = 'anexomail_address', 'shape: a sub-domain of anexomail.com is refused too');
  perform pg_temp.e242_ok(public.sign_in_name_shape242('') = 'address_required', 'shape: empty');
  perform pg_temp.e242_ok(public.sign_in_name_shape242('ali') = 'bad_address', 'shape: a bare name');
  perform pg_temp.e242_ok(public.sign_in_name_shape242('a@b@c.com') = 'bad_address', 'shape: two @');
  perform pg_temp.e242_ok(public.sign_in_name_shape242('-ali@example.com') = 'bad_address', 'shape: a local part that starts with a dash');
  perform pg_temp.e242_ok(public.sign_in_name_shape242('ali@localhost') = 'bad_address', 'shape: a domain without a dot');
  perform pg_temp.e242_ok(public.sign_in_name_shape242(repeat('a', 60) || '@' || repeat('b', 200) || '.com') = 'bad_address', 'shape: longer than 254');
  perform pg_temp.e242_ok(public.sign_in_name_business242('business') and public.sign_in_name_business242('business_pro') and public.sign_in_name_business242('business_premium')
                          and public.sign_in_name_business242('Business_Max'), 'the four Business packages get a second name');
  perform pg_temp.e242_ok(not public.sign_in_name_business242('basic') and not public.sign_in_name_business242('pro') and not public.sign_in_name_business242(null)
                          and not public.sign_in_name_business242('enterprise'), 'Basic, Pro, no package and an unknown plan get none (his word)');
  perform pg_temp.e242_ok(length(public.sign_in_name_h256_242('X@Y.com')) = 64 and length(public.sign_in_name_h512_242('X@Y.com')) = 128
                          and public.sign_in_name_h256_242('X@Y.com') = public.sign_in_name_h256_242(' x@y.com '), 'both hashes of a normalised address');
  perform pg_temp.e242_ok(public.sign_in_name_words242('domain_not_verified') = 'Verify your domain first. Then you can add your company address here.', 'his accepted words');
  perform pg_temp.e242_ok(public.sign_in_name_words242('no_own_mailbox') like 'Your domain is verified. Create your own mailbox%', 'the real reason when the domain is verified and the person owns no mailbox');
  perform pg_temp.e242_ok(public.sign_in_name_no_mailbox_why242(gen_random_uuid()) = 'domain_not_verified', 'a person in no company is told to verify a domain, never told a mailbox is missing');
  perform pg_temp.e242_ok(public.sign_in_name_words242('taken') = public.sign_in_name_words242('class_mismatch') and public.sign_in_name_words242('taken') = public.sign_in_name_words242('taken_as_account'),
                          'a taken, internal or other-account address gets the SAME words (nothing is told)');
  perform pg_temp.e242_ok(public.sign_in_name_resolve242('ali') is null and public.sign_in_name_resolve242('ali@anexomail.com') is null, 'resolve leaves a bare name and @anexomail.com to the old rule');

  -- the data part: two companies of a real Business buyer and a Basic buyer, made-up rows only, everything rolled back at the end
  dom1 := 'e242a' || tag || '.example.com'; dom2 := 'e242b' || tag || '.example.com';
  e1 := 'e242u1' || tag || '@anexomail.com'; e2 := 'e242u2' || tag || '@anexomail.com'; e3 := 'e242u3' || tag || '@anexomail.com';
  m1 := 'ali' || tag || '@' || dom1; m2 := 'sara' || tag || '@' || dom1; m3 := 'omar' || tag || '@' || dom2;
  begin
    begin
      insert into auth.users (id, email) values (u1, e1), (u2, e2), (u3, e3);
      insert into public.organisations (id, name, slug, owner_id) values (o1, 'E242 A', 'e242-a-' || tag, u1), (o2, 'E242 B', 'e242-b-' || tag, u3);
      insert into public.entitlement_state (user_id, plan, active_until) values (u1, 'business', null), (u3, 'basic', null);
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, u1, e1, 'owner', 'active'), (o1, u2, e2, 'member', 'active'), (o2, u3, e3, 'owner', 'active');
      insert into public.org_domains (id, org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok, verified_at) values (d1, o1, dom1, 'verified', true, true, true, true, true, now()),
                                                                                                                       (d2, o2, dom2, 'verified', true, true, true, true, true, now());
      insert into public.org_addresses (id, org_id, domain_id, local_part, address, kind, owner_user_id, active) values
        (a1, o1, d1, split_part(m1, '@', 1), m1, 'mailbox', u1, true), (a2, o1, d1, split_part(m2, '@', 1), m2, 'mailbox', u2, true), (a3, o2, d2, split_part(m3, '@', 1), m3, 'mailbox', u3, true);
    exception when others then
      seeded := false;
      raise notice 'E242 selftest: the live tables refused made-up rows (% %); the data part is skipped, the pure rules passed', sqlstate, sqlerrm;
    end;

    if seeded then
      -- refusals first
      j := public.sign_in_name_add242(u1, m1);
      perform pg_temp.e242_ok((j ->> 'reason') = 'first_sign_in_needed', 'before the first sign-in nothing is added: ' || j::text);
      perform pg_temp.e242_seen(u1);
      perform pg_temp.e242_ok(public.sign_in_name_first_done242(u1), 'the first sign-in is seen');
      j := public.sign_in_name_add242(u1, m2);
      perform pg_temp.e242_ok((j ->> 'reason') = 'not_your_mailbox', 'a colleague''s mailbox is never your sign-in name');
      j := public.sign_in_name_add242(u1, e1);
      perform pg_temp.e242_ok((j ->> 'reason') = 'anexomail_address', 'the @anexomail.com name is never added again');
      update public.org_domains set dmarc_ok = false where id = d1;
      j := public.sign_in_name_add242(u1, m1);
      perform pg_temp.e242_ok((j ->> 'reason') = 'domain_not_verified', 'one missing tick (DMARC) refuses the add');
      update public.org_domains set dmarc_ok = true where id = d1;
      -- 15 Dec 2026: a person in a company with a verified domain but no mailbox of his own is told the REAL reason, never "verify your domain"
      update public.org_addresses set owner_user_id = null where id = a2;
      j := public.sign_in_names_list242(u2);
      perform pg_temp.e242_ok((j ->> 'add_hint') = public.sign_in_name_words242('no_own_mailbox') and not (j ->> 'can_add')::boolean, 'no own mailbox on a verified domain: the hint says create your mailbox: ' || j::text);
      update public.org_addresses set owner_user_id = u2 where id = a2;
      -- the good path
      j := public.sign_in_name_add242(u1, upper(m1));
      perform pg_temp.e242_ok((j ->> 'ok')::boolean and (j ->> 'address') = m1, 'a real Business owner adds his own verified mailbox: ' || j::text);
      n_id := (j ->> 'id')::uuid;
      perform pg_temp.e242_ok(public.sign_in_name_resolve242(' ' || upper(m1) || ' ') = e1, 'the company address resolves to the SAME account');
      perform pg_temp.e242_ok(public.sign_in_name_resolve242(m2) is null, 'an address that is not a sign-in name resolves to nothing');
      j := public.sign_in_names_list242(u1);
      perform pg_temp.e242_ok((j ->> 'active') = m1 and (j ->> 'display_name') = m1 and (j ->> 'primary') = e1 and not (j ->> 'can_add')::boolean, 'the list: company address first, the passkey name, no second Add');
      j := public.sign_in_name_add242(u1, m1);
      perform pg_temp.e242_ok((j ->> 'reason') = 'already_has_one', 'ONE company name per account');
      -- the ledger carries no address, only both hashes
      perform pg_temp.e242_ok(not exists (select 1 from public.sign_in_name_events242 e where position('@' in e.detail::text) > 0), 'no address in any ledger line');
      perform pg_temp.e242_ok(exists (select 1 from public.sign_in_name_events242 e where e.kind = 'add' and e.name_id = n_id and e.detail ->> 'addr512' = public.sign_in_name_h512_242(m1)), 'the add line carries the SHA-512');
      begin
        insert into public.sign_in_name_events242 (seq, kind, user_id, detail, at, prev256, h256, prev512, h512) values (999999, 'add', u1, '{"a":"x@y.com"}', now(), repeat('0',64), repeat('0',64), repeat('0',128), repeat('0',128));
        refused := false;
      exception when others then refused := true; end;
      perform pg_temp.e242_ok(refused, 'an address can not be written into the ledger');
      -- the walls
      begin delete from public.sign_in_names242 where id = n_id; refused := false; exception when others then refused := true; end;
      perform pg_temp.e242_ok(refused, 'a name row is never deleted');
      begin update public.sign_in_names242 set address = m2, addr256 = public.sign_in_name_h256_242(m2), addr512 = public.sign_in_name_h512_242(m2) where id = n_id; refused := false; exception when others then refused := true; end;
      perform pg_temp.e242_ok(refused, 'the address of a name never changes');
      begin
        insert into public.sign_in_names242 (user_id, address, addr256, addr512, org_id, address_id, domain_id) values (u2, m2, public.sign_in_name_h256_242(m2), public.sign_in_name_h512_242(m2), o1, a2, d1);
        refused := false;
      exception when others then refused := true; end;
      perform pg_temp.e242_ok(refused, 'a name is written only through the add door');
      begin update public.sign_in_name_events242 set kind = 'remove' where seq = (select max(seq) from public.sign_in_name_events242); refused := false; exception when others then refused := true; end;
      perform pg_temp.e242_ok(refused, 'a ledger line is never changed');
      -- the switch-off triggers: a domain that loses a tick switches the name off at once
      update public.org_domains set spf_ok = false where id = d1;
      perform pg_temp.e242_ok((select state from public.sign_in_names242 where id = n_id) = 'off' and (select off_reason from public.sign_in_names242 where id = n_id) = 'domain_not_verified',
                              'a lost tick switches the name off by itself');
      perform pg_temp.e242_ok(public.sign_in_name_resolve242(m1) is null, 'a name that is off resolves to nothing');
      begin update public.sign_in_names242 set state = 'active', off_reason = null, changed_at = null where id = n_id; refused := false; exception when others then refused := true; end;
      perform pg_temp.e242_ok(refused, 'off is final: a name is never switched on again by hand');
      update public.org_domains set spf_ok = true where id = d1;
      j := public.sign_in_name_add242(u1, m1);
      perform pg_temp.e242_ok((j ->> 'ok')::boolean, 'after the domain is fixed the person adds the name again as a NEW row: ' || j::text);
      n_id := (j ->> 'id')::uuid;
      -- a mailbox that changes owner switches the name off
      update public.org_addresses set owner_user_id = u2 where id = a1;
      perform pg_temp.e242_ok((select state from public.sign_in_names242 where id = n_id) = 'off', 'a mailbox given to another person switches the name off');
      update public.org_addresses set owner_user_id = u1 where id = a1;
      j := public.sign_in_name_add242(u1, m1); n_id := (j ->> 'id')::uuid;
      perform pg_temp.e242_ok((j ->> 'ok')::boolean, 'the name is added again: ' || j::text);
      -- a package that is no longer Business: resolve re-checks live and switches it off
      update public.entitlement_state set plan = 'pro' where user_id = u1;
      v := public.sign_in_name_resolve242(m1);
      perform pg_temp.e242_ok(v is null, 'a downgrade to Pro: resolve answers nothing');
      perform pg_temp.e242_ok((select state from public.sign_in_names242 where id = n_id) = 'off'
                              and exists (select 1 from public.sign_in_name_events242 e where e.kind = 'resolve.off' and e.name_id = n_id), 'a downgrade to Pro: resolve switches the name off with its own ledger line');
      update public.entitlement_state set plan = 'business' where user_id = u1;
      -- remove: own name only; the same answer for a missing one
      j := public.sign_in_name_add242(u1, m1); n_id := (j ->> 'id')::uuid;
      perform pg_temp.e242_ok((j ->> 'ok')::boolean, 'the name is added again: ' || j::text);
      j := public.sign_in_name_remove242(u2, n_id);
      perform pg_temp.e242_ok((j ->> 'reason') = 'not_found', 'another person can not remove my name, and is not told it exists');
      j := public.sign_in_name_remove242(u1, n_id);
      perform pg_temp.e242_ok((j ->> 'ok')::boolean and (select state from public.sign_in_names242 where id = n_id) = 'removed', 'the person removes his own name');
      perform pg_temp.e242_ok(public.sign_in_name_resolve242(m1) is null, 'a removed name resolves to nothing; the @anexomail.com name keeps working (it never depended on this table)');
      -- Basic: his word, @anexomail.com only
      perform pg_temp.e242_seen(u3);
      j := public.sign_in_name_add242(u3, m3);
      perform pg_temp.e242_ok((j ->> 'reason') = 'package_not_business', 'a Basic company never gets a second name (his word): ' || j::text);
      -- a member who leaves: the name goes off
      perform pg_temp.e242_seen(u2);
      j := public.sign_in_name_add242(u2, m2);
      perform pg_temp.e242_ok((j ->> 'ok')::boolean, 'a member adds her own verified mailbox: ' || j::text);
      n_id := (j ->> 'id')::uuid;
      update public.org_members set status = 'revoked' where org_id = o1 and user_id = u2;
      perform pg_temp.e242_ok((select state from public.sign_in_names242 where id = n_id) = 'off' and (select off_reason from public.sign_in_names242 where id = n_id) = 'not_a_member',
                              'a member who leaves loses the company name at once');
      -- the brake: the eleventh try in an hour is refused with ONE refused line
      for i in 1 .. 12 loop j := public.sign_in_name_add242(u3, m3); end loop;
      perform pg_temp.e242_ok((j ->> 'reason') = 'too_many', 'the brake holds after ten tries');
      perform pg_temp.e242_ok((select count(*) from public.sign_in_name_events242 e where e.user_id = u3 and e.kind = 'refused' and e.detail ->> 'reason' = 'too_many') = 1, 'ONE refused line per reason in ten minutes');
      -- the chain
      j := public.sign_in_name_events_verify242();
      perform pg_temp.e242_ok((j ->> 'ok')::boolean, 'the ledger verifies with SHA-256 AND SHA-512: ' || j::text);
      perform pg_temp.e242_ok(not exists (select 1 from public.sign_in_names_ledger_drift242()), 'every active name has its add line');
    end if;

    raise exception using errcode = 'P0E42', message = 'E242 selftest rollback';
  exception when sqlstate 'P0E42' then
    null;
  end;
  raise notice 'E242 selftest passed%', case when seeded then ' (data part included)' else '' end;
end
$test$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. THE INSTALL LINE on the system ledger of E225 (SHA-256 AND SHA-512 of the check that is running). Only when E225 is there, and once per body.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $led$
declare h text; h5 text;
begin
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null or to_regclass('public.org_system_ledger225') is null then return; end if;
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex'), encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') into h, h5
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'sign_in_name_check242';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'signin.names.install' and l.payload ->> 'check_sha256' = h) then
    perform public.org_ledger_append225('signin.names.install', 'E242', jsonb_build_object('check_sha256', h, 'check_sha512', h5,
      'what', 'one account, two sign-in names: a company address only after a verified domain, Business packages only, first sign-in done, same class, every change a ledger line'));
  end if;
end
$led$;

create or replace function public.sign_in_names_install_ok242() returns boolean
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare h text; ok boolean;
begin
  if to_regclass('public.org_system_ledger225') is null then return true; end if;
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex') into h from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'sign_in_name_check242';
  execute 'select exists (select 1 from public.org_system_ledger225 l where l.kind = ''signin.names.install'' and l.payload ->> ''check_sha256'' = $1 and length(l.payload ->> ''check_sha512'') = 128)' into ok using h;
  return coalesce(ok, false);
end;
$$;
revoke all on function public.sign_in_names_install_ok242() from public;
revoke all on function public.sign_in_names_install_ok242() from anon, authenticated;
grant execute on function public.sign_in_names_install_ok242() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 12. THE END: the install switch goes back, and the file demands that every wall stands
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $sw$ begin perform set_config('anexo.e242_install', 'off', false); end $sw$;
do $fin$
declare v text;
begin
  select string_agg(d.item, '; ') into v from public.sign_in_names_wall_drift242() d;
  if v is not null then raise exception 'E242: a sign-in name wall does not stand after the install: %', v; end if;
  select string_agg(d.item, '; ') into v from public.sign_in_names_ledger_drift242() d;
  if v is not null then raise exception 'E242: the sign-in name ledger does not fit the names: %', v; end if;
end
$fin$;
