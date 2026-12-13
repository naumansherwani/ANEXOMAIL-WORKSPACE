
-- E239 DEVICE BOUND SESSIONS (DBSC): ONE DEVICE KEY PER SIGN-IN SESSION, FIRST KEY WINS, EVERY BINDING IS A LEDGER LINE WITH A SERVER RECEIPT SIGNED BY Ed25519 AND ML-DSA-65
--   (awam, phase BL-AWAM-AUTH = P7-AUTH AW-SIGNIN, sub-phase T7; 14 Dec 2026; his words 13 Dec 03:30 and 14 Dec 02:26 / 02:34: DBSC YES, CHROME BOUND, FIREFOX AND SAFARI NEVER BLOCKED,
--    RECORD FIRST, LOCK LATER ON HIS WORD; THE ORIGINAL WAY OF THE STANDARD, NOT THE HUB WAY; THE WORLD'S ADVANCED SQL; ADD THE SIGNATURE SYSTEM).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E239.sql
-- SCHEMA-FIRST: read before writing: E233 (public.account_sessions with the column sid = the sign-in session id; auth.sessions is the truth of a living sign-in session; signin_events233),
--   E53 (auth_session_alive), his live look of 13 Dec 2026 (auth-signin-look.sh: the door owner may read auth.sessions). This file creates its own three tables and changes no row of his.
-- ADVANCE-RESEARCH: [BL-AWAM-AUTH] AW-SIGNIN T7. Pages read 14 Dec 2026 (own words, nothing quoted): the W3C Device Bound Session Credentials draft (registration header with path, challenge and
--   authorization; proof JWT typ dbsc+jwt with the key on registration and no key on refresh, jti = the challenge; Secure-Session-Challenge with the session id; session instructions as JSON,
--   continue false ends a session) and the Chrome developer page (short-lived cookie, 403 with a challenge, then the proof). RFC 7638 (JWK thumbprint: the canonical members crv, kty, x, y in that order).
--   This file's own rules, claimed from no page: FIRST KEY WINS (a second device that tries to bind the same sign-in session is refused and recorded: a theft signal), a challenge is used once
--   (its SHA-256 is kept until it expires), the thumbprint is computed BY THE DATABASE (SHA-256 AND SHA-512), the server receipt over the ledger head.
-- E-SERIES-READ: E233 (the per-line checked SHA-256 AND SHA-512 chain, doors that answer refusals as data, the install switch so a re-run can repair a wall, the wall census demanded at the end),
--   E223 (four walls: revoke, RESTRICTIVE deny policy, ENABLE ALWAYS triggers, a DDL guard), E225 (org_ledger_append225 for the install line with both hashes, signed heads),
--   E231 (the brake that writes ONE refused line), E238 (dry facts as counts only, never a name or an address), E53 (auth_session_alive).
--
-- WHAT THIS FILE DOES (additive; observe first: nothing here signs anybody out):
--   1. dbsc_keys239: the public device key of a sign-in session (ES256, P-256). One ACTIVE key per session. The key columns never change, a row is never removed.
--   2. dbsc_jti239: every challenge is used once.
--   3. dbsc_events239: ONE append-only ledger, SHA-256 AND SHA-512 chain, every line checked by the database when written; no address can be written into it.
--   4. doors (service role only, refusals as data): dbsc_register239, dbsc_key239, dbsc_refresh239, dbsc_refused239, dbsc_receipt239, dbsc_bound239.
--   5. dbsc_head239 (the head the Rust signer signs), dbsc_counts239 (bound / not bound per browser, numbers only), dbsc_wall_drift239 (must be empty), a DDL guard,
--      the install line on the E225 ledger, a selftest that is rolled back.
-- Idempotent: safe to run twice.

do $sw$ begin perform set_config('anexo.e239_install', 'on', false); end $sw$;

do $pre$
begin
  if to_regclass('auth.sessions') is null then raise exception 'E239: auth.sessions is missing; nothing was changed'; end if;
  if to_regclass('public.account_sessions') is null or not exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'account_sessions' and column_name = 'sid') then
    raise exception 'E239: run E233 first (account_sessions.sid is missing); nothing was changed';
  end if;
end
$pre$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. PURE RULES: the shape of a P-256 coordinate, the RFC 7638 thumbprint computed by the database (SHA-256 AND SHA-512)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.dbsc_coord_ok239(p text) returns boolean
language sql immutable set search_path = public, pg_temp as $$ select p is not null and p ~ '^[A-Za-z0-9_-]{43}$' $$;

create or replace function public.dbsc_jwk_text239(p_x text, p_y text) returns text
language sql immutable set search_path = public, pg_temp as $$ select '{"crv":"P-256","kty":"EC","x":"' || p_x || '","y":"' || p_y || '"}' $$;

create or replace function public.dbsc_thumb256_239(p_x text, p_y text) returns text
language sql immutable set search_path = public, pg_temp as $$ select encode(sha256(convert_to(public.dbsc_jwk_text239(p_x, p_y), 'UTF8')), 'hex') $$;

create or replace function public.dbsc_thumb512_239(p_x text, p_y text) returns text
language sql immutable set search_path = public, pg_temp as $$ select encode(sha512(convert_to(public.dbsc_jwk_text239(p_x, p_y), 'UTF8')), 'hex') $$;

-- a server receipt has the shape of a signed answer header: v1 . key id . time . Ed25519 signature (64 bytes) . ML-DSA-65 signature (3309 bytes), both base64url
create or replace function public.dbsc_receipt_ok239(p text) returns boolean
language sql immutable set search_path = public, pg_temp as $$
  select p is not null and length(p) < 4600 and array_length(string_to_array(p, '.'), 1) = 5 and split_part(p, '.', 1) = 'v1' and split_part(p, '.', 2) ~ '^[0-9a-f]{16}$' and split_part(p, '.', 3) ~ '^[0-9]{9,11}$'
     and split_part(p, '.', 4) ~ '^[A-Za-z0-9_-]{86}$' and length(split_part(p, '.', 5)) = 4412 and split_part(p, '.', 5) ~ '^[A-Za-z0-9_-]+$'
$$;

-- the browser family for the census: a closed list, anything else is "other" (never the raw agent text)
create or replace function public.dbsc_family239(p text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select case when p is null then 'other' when lower(p) like '%edg%' then 'edge' when lower(p) like '%chrom%' then 'chrome' when lower(p) like '%firefox%' then 'firefox' when lower(p) like '%safari%' then 'safari' else 'other' end
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE TABLES
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.dbsc_keys239 (
  bid             uuid primary key default gen_random_uuid(),
  sid             uuid not null,
  user_id         uuid not null,
  alg             text not null default 'ES256' check (alg = 'ES256'),
  jwk_x           text not null check (public.dbsc_coord_ok239(jwk_x)),
  jwk_y           text not null check (public.dbsc_coord_ok239(jwk_y)),
  thumb256        text not null check (thumb256 ~ '^[0-9a-f]{64}$'),
  thumb512        text not null check (thumb512 ~ '^[0-9a-f]{128}$'),
  family          text not null default 'other' check (family in ('chrome', 'edge', 'firefox', 'safari', 'other')),
  created_at      timestamptz not null default clock_timestamp(),
  bind_seq        bigint,
  last_refresh_at timestamptz,
  refresh_count   bigint not null default 0 check (refresh_count >= 0),
  refused_count   bigint not null default 0 check (refused_count >= 0),
  revoked_at      timestamptz,
  revoked_why     text check (revoked_why is null or revoked_why in ('session_gone', 'support', 'key_suspect')),
  receipt         text check (receipt is null or public.dbsc_receipt_ok239(receipt)),
  constraint dbsc_keys239_thumb_is_computed check (thumb256 = public.dbsc_thumb256_239(jwk_x, jwk_y) and thumb512 = public.dbsc_thumb512_239(jwk_x, jwk_y)),
  constraint dbsc_keys239_revoke_pair check ((revoked_at is null) = (revoked_why is null))
);
create unique index if not exists dbsc_keys239_one_active_per_session on public.dbsc_keys239 (sid) where revoked_at is null;
create index if not exists dbsc_keys239_user on public.dbsc_keys239 (user_id, created_at desc);

create table if not exists public.dbsc_jti239 (
  jti_hash text primary key check (jti_hash ~ '^[0-9a-f]{64}$'),
  step     text not null check (step in ('r', 'f')),
  exp      timestamptz not null
);
create index if not exists dbsc_jti239_exp on public.dbsc_jti239 (exp);

create table if not exists public.dbsc_events239 (
  id       bigint generated always as identity primary key,
  seq      bigint not null unique check (seq >= 1),
  kind     text not null check (kind in ('bind', 'bind.refused', 'refresh.refused', 'key.revoke', 'receipt')),
  bid      uuid,
  user_id  uuid,
  detail   jsonb not null default '{}'::jsonb check (jsonb_typeof(detail) = 'object' and length(detail::text) <= 1000 and detail::text !~ '@'),
  at       timestamptz not null default clock_timestamp(),
  prev256  text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256     text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512  text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512     text not null check (h512 ~ '^[0-9a-f]{128}$')
);
create index if not exists dbsc_events239_user_at on public.dbsc_events239 (user_id, at desc);
create index if not exists dbsc_events239_kind_at on public.dbsc_events239 (kind, at desc);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE LEDGER: text of a line, the guard that checks every line when it is written, the one writer, the verifier, the head for the signer
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.dbsc_event_text239(p_seq bigint, p_kind text, p_bid uuid, p_user uuid, p_detail jsonb, p_at timestamptz) returns text
language sql immutable set search_path = public, pg_temp as $$
  select concat_ws(E'\n', 'anexo-dbsc-event-v1', p_seq::text, p_kind, coalesce(p_bid::text, '-'), coalesce(p_user::text, '-'), p_detail::text, to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));
$$;

create or replace function public.dbsc_events_guard239() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; t text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E239: the device binding ledger is never truncated' using errcode = '42501'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E239: a device binding ledger line is never changed or removed' using errcode = '42501'; end if;
  perform pg_advisory_xact_lock(hashtextextended('dbsc239:ledger', 0));
  select e.seq, e.h256, e.h512 into l from public.dbsc_events239 e order by e.seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E239: ledger line out of order' using errcode = '23514'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then raise exception 'E239: ledger line does not follow the line before' using errcode = '23514'; end if;
  t := public.dbsc_event_text239(new.seq, new.kind, new.bid, new.user_id, new.detail, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E239: ledger line hash is wrong' using errcode = '23514';
  end if;
  return new;
end;
$$;

create or replace function public.dbsc_event_append239(p_kind text, p_bid uuid, p_user uuid, p_detail jsonb) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; v_seq bigint; v_p256 text; v_p512 text; v_h256 text; v_h512 text; v_at timestamptz := clock_timestamp(); t text; d jsonb := coalesce(p_detail, '{}'::jsonb);
begin
  perform pg_advisory_xact_lock(hashtextextended('dbsc239:ledger', 0));
  select e.seq, e.h256, e.h512 into l from public.dbsc_events239 e order by e.seq desc limit 1;
  v_seq := coalesce(l.seq, 0) + 1; v_p256 := coalesce(l.h256, repeat('0', 64)); v_p512 := coalesce(l.h512, repeat('0', 128));
  t := public.dbsc_event_text239(v_seq, p_kind, p_bid, p_user, d, v_at);
  v_h256 := encode(sha256(convert_to(v_p256 || E'\n' || t, 'UTF8')), 'hex'); v_h512 := encode(sha512(convert_to(v_p512 || E'\n' || t, 'UTF8')), 'hex');
  insert into public.dbsc_events239 (seq, kind, bid, user_id, detail, at, prev256, h256, prev512, h512) values (v_seq, p_kind, p_bid, p_user, d, v_at, v_p256, v_h256, v_p512, v_h512);
  return jsonb_build_object('seq', v_seq, 'h256', v_h256, 'h512', v_h512);
end;
$$;

create or replace function public.dbsc_events_verify239() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r record; v_seq bigint := 0; v_h256 text := repeat('0', 64); v_h512 text := repeat('0', 128); t text; n bigint := 0;
begin
  for r in select * from public.dbsc_events239 e order by e.seq loop
    t := public.dbsc_event_text239(r.seq, r.kind, r.bid, r.user_id, r.detail, r.at);
    if r.seq <> v_seq + 1 then return jsonb_build_object('ok', false, 'error', 'gap_or_reorder', 'seq', r.seq); end if;
    if r.prev256 <> v_h256 or r.h256 <> encode(sha256(convert_to(r.prev256 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'seq', r.seq); end if;
    if r.prev512 <> v_h512 or r.h512 <> encode(sha512(convert_to(r.prev512 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'seq', r.seq); end if;
    v_seq := r.seq; v_h256 := r.h256; v_h512 := r.h512; n := n + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n);
end;
$$;

-- the head of the ledger, for the Rust signer (Ed25519 AND ML-DSA-65): the number of lines and both hashes of the last one
create or replace function public.dbsc_head239() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select jsonb_build_object('seq', e.seq, 'h256', e.h256, 'h512', e.h512) from public.dbsc_events239 e order by e.seq desc limit 1),
                  jsonb_build_object('seq', 0, 'h256', repeat('0', 64), 'h512', repeat('0', 128)));
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE KEY WALL: a key row is never removed, its key never changes, a revoke and a receipt are set once
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.dbsc_keys_guard239() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E239: the device keys are never truncated' using errcode = '42501'; end if;
  if tg_op = 'DELETE' then raise exception 'E239: a device key row is never removed (it is revoked)' using errcode = '42501'; end if;
  if new.bid is distinct from old.bid or new.sid is distinct from old.sid or new.user_id is distinct from old.user_id or new.alg is distinct from old.alg or new.jwk_x is distinct from old.jwk_x
     or new.jwk_y is distinct from old.jwk_y or new.thumb256 is distinct from old.thumb256 or new.thumb512 is distinct from old.thumb512 or new.family is distinct from old.family or new.created_at is distinct from old.created_at then
    raise exception 'E239: the key of a binding never changes' using errcode = '42501';
  end if;
  if old.revoked_at is not null and (new.revoked_at is distinct from old.revoked_at or new.revoked_why is distinct from old.revoked_why) then raise exception 'E239: a revoke is final' using errcode = '42501'; end if;
  if old.receipt is not null and new.receipt is distinct from old.receipt then raise exception 'E239: a receipt is written once' using errcode = '42501'; end if;
  if old.bind_seq is not null and new.bind_seq is distinct from old.bind_seq then raise exception 'E239: the ledger line of a binding never changes' using errcode = '42501'; end if;
  if new.refresh_count < old.refresh_count or new.refused_count < old.refused_count then raise exception 'E239: a counter never goes back' using errcode = '42501'; end if;
  return new;
end;
$$;
create or replace function public.dbsc_jti_guard239() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E239: the used challenges are never truncated' using errcode = '42501'; end if;
  if tg_op = 'UPDATE' then raise exception 'E239: a used challenge is never changed' using errcode = '42501'; end if;
  if old.exp > now() then raise exception 'E239: a used challenge is kept until it has expired' using errcode = '42501'; end if;
  return old;
end;
$$;
do $trg$
declare w record;
begin
  for w in select * from (values
      ('public.dbsc_events239', 'dbsc_events_guard239',  'before insert or update or delete', 'row',       'dbsc_events_guard239'),
      ('public.dbsc_events239', 'dbsc_events_trunc239',  'before truncate',                   'statement', 'dbsc_events_guard239'),
      ('public.dbsc_keys239',   'dbsc_keys_guard239',    'before update or delete',           'row',       'dbsc_keys_guard239'),
      ('public.dbsc_keys239',   'dbsc_keys_trunc239',    'before truncate',                   'statement', 'dbsc_keys_guard239'),
      ('public.dbsc_jti239',    'dbsc_jti_guard239',     'before update or delete',           'row',       'dbsc_jti_guard239'),
      ('public.dbsc_jti239',    'dbsc_jti_trunc239',     'before truncate',                   'statement', 'dbsc_jti_guard239')) v(t, n, ev, lvl, fn) loop
    if not exists (select 1 from pg_trigger where tgrelid = w.t::regclass and tgname = w.n) then
      execute format('create trigger %I %s on %s for each %s execute function public.%I()', w.n, w.ev, w.t, w.lvl, w.fn);
    end if;
    execute format('alter table %s enable always trigger %I', w.t, w.n);
  end loop;
end
$trg$;

-- rights: no client role holds anything; the service role may only read keys and ledger (the doors write); forced row level security with a RESTRICTIVE deny for the client roles
do $acl$
declare t text;
begin
  foreach t in array array['public.dbsc_keys239', 'public.dbsc_jti239', 'public.dbsc_events239'] loop
    execute format('alter table %s enable row level security', t);
    execute format('alter table %s force row level security', t);
    execute format('revoke all on %s from public', t);
    execute format('revoke all on %s from anon, authenticated', t);
    execute format('revoke all on %s from service_role', t);
    if not exists (select 1 from pg_policy where polrelid = t::regclass and polname = 'dbsc239_service') then
      execute format('create policy dbsc239_service on %s for all to service_role, %I using (true) with check (true)', t, current_user);
    end if;
    if not exists (select 1 from pg_policy where polrelid = t::regclass and polname = 'dbsc239_deny_client') then
      execute format('create policy dbsc239_deny_client on %s as restrictive for all to anon, authenticated using (false) with check (false)', t);
    end if;
  end loop;
  grant select on public.dbsc_keys239, public.dbsc_events239 to service_role;
end
$acl$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. THE DOORS (service role only; every refusal is an answer, never an error)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a challenge is used once: true = this was its first use
create or replace function public.dbsc_jti_use239(p_jti_hash text, p_step text) returns boolean
language plpgsql security definer set search_path = public, pg_temp as $$
declare n int;
begin
  delete from public.dbsc_jti239 j where j.exp < now() - interval '10 minutes';
  insert into public.dbsc_jti239 (jti_hash, step, exp) values (p_jti_hash, p_step, now() + interval '10 minutes') on conflict (jti_hash) do nothing;
  get diagnostics n = row_count;
  return n = 1;
end;
$$;

-- ONE refused line per subject and reason in ten minutes (a flood never floods the ledger); the counter on the key row still counts every refusal
create or replace function public.dbsc_refused239(p_bid uuid, p_sid uuid, p_why text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare k record; v_user uuid; v_kind text; v_subject text; wrote boolean := false;
begin
  if p_why is null or p_why not in ('already_bound', 'bad_signature', 'bad_proof', 'challenge_replayed', 'too_many', 'key_in_refresh') or (p_bid is null and p_sid is null) then
    return jsonb_build_object('ok', false, 'error', 'bad_request');
  end if;
  if p_bid is not null then
    select * into k from public.dbsc_keys239 x where x.bid = p_bid;
    if not found then return jsonb_build_object('ok', false, 'error', 'unknown_binding'); end if;
    update public.dbsc_keys239 set refused_count = refused_count + 1 where bid = p_bid;
    v_user := k.user_id; v_kind := 'refresh.refused'; v_subject := p_bid::text;
  else
    select s.user_id into v_user from auth.sessions s where s.id = p_sid;
    v_kind := 'bind.refused'; v_subject := encode(sha256(convert_to('anexo-dbsc-sid-v1:' || p_sid::text, 'UTF8')), 'hex');
  end if;
  perform pg_advisory_xact_lock(hashtextextended('dbsc239:refused:' || v_subject, 0));
  if not exists (select 1 from public.dbsc_events239 e where e.kind = v_kind and e.detail ->> 'subject' = v_subject and e.detail ->> 'why' = p_why and e.at > now() - interval '10 minutes') then
    perform public.dbsc_event_append239(v_kind, p_bid, v_user, jsonb_build_object('subject', v_subject, 'why', p_why));
    wrote := true;
  end if;
  return jsonb_build_object('ok', true, 'line', wrote);
end;
$$;

-- THE BINDING DOOR. The sign-in session must be alive; the challenge is used once; FIRST KEY WINS; ten bindings per account in ten minutes; one ledger line.
create or replace function public.dbsc_register239(p_sid uuid, p_x text, p_y text, p_jti_hash text, p_agent text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_user uuid; k record; v_bid uuid; l jsonb; v_t256 text; v_t512 text; v_fam text; n bigint;
begin
  if p_sid is null or not public.dbsc_coord_ok239(p_x) or not public.dbsc_coord_ok239(p_y) or p_jti_hash is null or p_jti_hash !~ '^[0-9a-f]{64}$' then
    return jsonb_build_object('ok', false, 'error', 'bad_request');
  end if;
  select s.user_id into v_user from auth.sessions s where s.id = p_sid;
  if v_user is null then return jsonb_build_object('ok', false, 'error', 'session_not_found'); end if;
  perform pg_advisory_xact_lock(hashtextextended('dbsc239:user:' || v_user::text, 0));
  if not public.dbsc_jti_use239(p_jti_hash, 'r') then
    perform public.dbsc_refused239(null, p_sid, 'challenge_replayed');
    return jsonb_build_object('ok', false, 'error', 'challenge_replayed');
  end if;
  v_t256 := public.dbsc_thumb256_239(p_x, p_y); v_t512 := public.dbsc_thumb512_239(p_x, p_y);
  select * into k from public.dbsc_keys239 x where x.sid = p_sid and x.revoked_at is null;
  if found then
    if k.thumb256 = v_t256 then
      return jsonb_build_object('ok', true, 'same', true, 'bid', k.bid, 'thumb256', k.thumb256, 'thumb512', k.thumb512, 'bind_seq', k.bind_seq, 'has_receipt', k.receipt is not null);
    end if;
    -- already_bound: another key asks for a session that is bound. The first key wins; this is recorded as a theft signal.
    perform public.dbsc_refused239(null, p_sid, 'already_bound');
    update public.dbsc_keys239 set refused_count = refused_count + 1 where bid = k.bid;
    return jsonb_build_object('ok', false, 'error', 'already_bound');
  end if;
  select count(*) into n from public.dbsc_keys239 x where x.user_id = v_user and x.created_at > now() - interval '10 minutes';
  if n >= 10 then
    perform public.dbsc_refused239(null, p_sid, 'too_many');
    return jsonb_build_object('ok', false, 'error', 'too_many');
  end if;
  v_fam := public.dbsc_family239(coalesce(p_agent, (select a.browser from public.account_sessions a where a.sid = p_sid limit 1)));
  insert into public.dbsc_keys239 (sid, user_id, jwk_x, jwk_y, thumb256, thumb512, family) values (p_sid, v_user, p_x, p_y, v_t256, v_t512, v_fam) returning bid into v_bid;
  l := public.dbsc_event_append239('bind', v_bid, v_user, jsonb_build_object('thumb256', v_t256, 'thumb512', v_t512, 'family', v_fam, 'alg', 'ES256'));
  update public.dbsc_keys239 set bind_seq = (l ->> 'seq')::bigint where bid = v_bid;
  return jsonb_build_object('ok', true, 'same', false, 'bid', v_bid, 'thumb256', v_t256, 'thumb512', v_t512, 'bind_seq', (l ->> 'seq')::bigint, 'h256', l ->> 'h256', 'h512', l ->> 'h512', 'has_receipt', false,
                            'receipt_text', public.dbsc_receipt_text239(v_bid));
end;
$$;

-- the exact text the server signs for a binding (Ed25519 AND ML-DSA-65): the binding, both thumbprints, and the ledger line of the binding with both of its hashes
create or replace function public.dbsc_receipt_text239(p_bid uuid) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select concat_ws(E'\n', 'anexo-awam-dbsc-bind-v1', k.bid::text, k.thumb256, k.thumb512, e.seq::text, e.h256, e.h512)
    from public.dbsc_keys239 k join public.dbsc_events239 e on e.seq = k.bind_seq and e.kind = 'bind' and e.bid = k.bid where k.bid = p_bid;
$$;

-- the server receipt is stored once; its line carries both hashes of the receipt, so the ledger also proves which signature was given
create or replace function public.dbsc_receipt239(p_bid uuid, p_receipt text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare k record;
begin
  if p_bid is null or p_receipt is null or not public.dbsc_receipt_ok239(p_receipt) then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  select * into k from public.dbsc_keys239 x where x.bid = p_bid for update;
  if not found then return jsonb_build_object('ok', false, 'error', 'unknown_binding'); end if;
  if k.receipt is not null then return jsonb_build_object('ok', false, 'error', 'receipt_exists'); end if;
  update public.dbsc_keys239 set receipt = p_receipt where bid = p_bid;
  perform public.dbsc_event_append239('receipt', p_bid, k.user_id, jsonb_build_object('kid', split_part(p_receipt, '.', 2), 'alg', 'ed25519+ml-dsa-65',
          'sha256', encode(sha256(convert_to(p_receipt, 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(p_receipt, 'UTF8')), 'hex')));
  return jsonb_build_object('ok', true);
end;
$$;

-- the stored key of a binding, for a refresh. A binding whose sign-in session is gone is revoked here (one ledger line) and answers session_gone.
create or replace function public.dbsc_key239(p_bid uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare k record;
begin
  if p_bid is null then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  select * into k from public.dbsc_keys239 x where x.bid = p_bid for update;
  if not found then return jsonb_build_object('ok', false, 'error', 'unknown_binding'); end if;
  if k.revoked_at is not null then return jsonb_build_object('ok', false, 'error', case when k.revoked_why = 'session_gone' then 'session_gone' else 'revoked' end); end if;
  if not exists (select 1 from auth.sessions s where s.id = k.sid) then
    update public.dbsc_keys239 set revoked_at = now(), revoked_why = 'session_gone' where bid = p_bid;
    perform public.dbsc_event_append239('key.revoke', p_bid, k.user_id, jsonb_build_object('why', 'session_gone'));
    return jsonb_build_object('ok', false, 'error', 'session_gone');
  end if;
  return jsonb_build_object('ok', true, 'bid', k.bid, 'sid', k.sid, 'x', k.jwk_x, 'y', k.jwk_y, 'thumb256', k.thumb256);
end;
$$;

-- a good refresh: the challenge is used once, the counter moves; no ledger line (a refresh happens every few minutes; the refusals are the lines)
create or replace function public.dbsc_refresh239(p_bid uuid, p_jti_hash text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare k record;
begin
  if p_bid is null or p_jti_hash is null or p_jti_hash !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  select * into k from public.dbsc_keys239 x where x.bid = p_bid for update;
  if not found then return jsonb_build_object('ok', false, 'error', 'unknown_binding'); end if;
  if k.revoked_at is not null then return jsonb_build_object('ok', false, 'error', 'revoked'); end if;
  if not public.dbsc_jti_use239(p_jti_hash, 'f') then
    perform public.dbsc_refused239(p_bid, null, 'challenge_replayed');
    return jsonb_build_object('ok', false, 'error', 'challenge_replayed');
  end if;
  update public.dbsc_keys239 set last_refresh_at = now(), refresh_count = refresh_count + 1 where bid = p_bid;
  return jsonb_build_object('ok', true, 'refresh_count', k.refresh_count + 1);
end;
$$;

-- support revokes a binding (the Hub lane calls this door later; a revoke is final and a ledger line)
create or replace function public.dbsc_revoke239(p_bid uuid, p_why text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare k record;
begin
  if p_bid is null or p_why is null or p_why not in ('support', 'key_suspect') then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  select * into k from public.dbsc_keys239 x where x.bid = p_bid for update;
  if not found then return jsonb_build_object('ok', false, 'error', 'unknown_binding'); end if;
  if k.revoked_at is not null then return jsonb_build_object('ok', false, 'error', 'revoked'); end if;
  update public.dbsc_keys239 set revoked_at = now(), revoked_why = p_why where bid = p_bid;
  perform public.dbsc_event_append239('key.revoke', p_bid, k.user_id, jsonb_build_object('why', p_why));
  return jsonb_build_object('ok', true);
end;
$$;

-- the sign-in sessions of ONE account that are bound to a device (for the Devices list; ids of that account's own sessions only)
create or replace function public.dbsc_bound239(p_user uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_agg(k.sid::text order by k.created_at), '[]'::jsonb) from public.dbsc_keys239 k
   where k.user_id = p_user and k.revoked_at is null and exists (select 1 from auth.sessions s where s.id = k.sid);
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE CENSUS (numbers only: no account, no address, no key) and the wall census (must be empty)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.dbsc_counts239() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  with live as (select s.id, coalesce((select k.family from public.dbsc_keys239 k where k.sid = s.id and k.revoked_at is null), public.dbsc_family239((select a.browser from public.account_sessions a where a.sid = s.id limit 1))) fam,
                       exists (select 1 from public.dbsc_keys239 k where k.sid = s.id and k.revoked_at is null) bound from auth.sessions s)
  select jsonb_build_object(
    'sessions_alive', (select count(*) from live), 'bound', (select count(*) from live where bound), 'not_bound', (select count(*) from live where not bound),
    'by_browser', coalesce((select jsonb_object_agg(fam, jsonb_build_object('bound', b, 'not_bound', nb)) from (select fam, count(*) filter (where bound) b, count(*) filter (where not bound) nb from live group by fam) g), '{}'::jsonb),
    'keys_total', (select count(*) from public.dbsc_keys239), 'keys_revoked', (select count(*) from public.dbsc_keys239 where revoked_at is not null),
    'keys_without_receipt', (select count(*) from public.dbsc_keys239 where receipt is null),
    'refreshed_24h', (select count(*) from public.dbsc_keys239 where last_refresh_at > now() - interval '24 hours'),
    'refused_lines_24h', (select count(*) from public.dbsc_events239 where kind in ('bind.refused', 'refresh.refused') and at > now() - interval '24 hours'),
    'second_device_tried_24h', (select count(*) from public.dbsc_events239 where kind = 'bind.refused' and detail ->> 'why' = 'already_bound' and at > now() - interval '24 hours'),
    'ledger', public.dbsc_head239() -> 'seq');
$$;

create or replace function public.dbsc_wall_drift239() returns table (item text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'client right: ' || r || ' ' || pr || ' on ' || t
    from unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) pr, unnest(array['public.dbsc_keys239', 'public.dbsc_jti239', 'public.dbsc_events239']) t
   where has_table_privilege(r, t, pr)
  union all select 'service role may write ' || t || ' directly (' || pr || ')' from unnest(array['insert', 'update', 'delete', 'truncate']) pr, unnest(array['public.dbsc_keys239', 'public.dbsc_jti239', 'public.dbsc_events239']) t
   where has_table_privilege('service_role', t, pr)
  union all select 'row level security off or not forced: ' || c.relname from pg_class c
   where c.oid in ('public.dbsc_keys239'::regclass, 'public.dbsc_jti239'::regclass, 'public.dbsc_events239'::regclass) and not (c.relrowsecurity and c.relforcerowsecurity)
  union all select 'wall trigger missing or not ENABLE ALWAYS: ' || w.n from (values ('public.dbsc_events239'::regclass, 'dbsc_events_guard239'), ('public.dbsc_events239'::regclass, 'dbsc_events_trunc239'),
      ('public.dbsc_keys239'::regclass, 'dbsc_keys_guard239'), ('public.dbsc_keys239'::regclass, 'dbsc_keys_trunc239'), ('public.dbsc_jti239'::regclass, 'dbsc_jti_guard239'), ('public.dbsc_jti239'::regclass, 'dbsc_jti_trunc239')) w(t, n)
   where not exists (select 1 from pg_trigger g where g.tgrelid = w.t and g.tgname = w.n and g.tgenabled = 'A')
  union all select 'deny policy missing on ' || t::regclass::text from unnest(array['public.dbsc_keys239'::regclass, 'public.dbsc_jti239'::regclass, 'public.dbsc_events239'::regclass]) t
   where not exists (select 1 from pg_policy p where p.polrelid = t and p.polname = 'dbsc239_deny_client' and not p.polpermissive)
  union all select 'one active key per session index missing' where not exists (select 1 from pg_indexes i where i.schemaname = 'public' and i.indexname = 'dbsc_keys239_one_active_per_session' and i.indexdef ilike '%unique%')
  union all select 'a client role may run: ' || p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname ~ '^dbsc_.*239$' and p.proname not in ('dbsc_coord_ok239', 'dbsc_jwk_text239', 'dbsc_thumb256_239', 'dbsc_thumb512_239', 'dbsc_family239', 'dbsc_event_text239', 'dbsc_receipt_ok239')
     and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))
  union all select 'the service role may run an inner writer: ' || p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname in ('dbsc_event_append239', 'dbsc_jti_use239') and has_function_privilege('service_role', p.oid, 'execute');
$$;

do $facl$
declare f record;
begin
  for f in select p.oid::regprocedure as sig, p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and (p.proname ~ '^dbsc_.*239$' or p.proname in ('dbsc_thumb256_239', 'dbsc_thumb512_239')) loop
    execute format('revoke all on function %s from public', f.sig);
    execute format('revoke all on function %s from anon, authenticated', f.sig);
    if f.proname in ('dbsc_event_append239', 'dbsc_jti_use239', 'dbsc_events_guard239', 'dbsc_keys_guard239', 'dbsc_jti_guard239') then
      execute format('revoke all on function %s from service_role', f.sig);
    else
      execute format('grant execute on function %s to service_role', f.sig);
    end if;
  end loop;
end
$facl$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. THE DDL GUARD: a later GRANT, a disabled wall, a dropped policy, an older body of a door or a drop is refused
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.dbsc_guard239() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; pr record; v text;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity in ('public.dbsc_keys239', 'public.dbsc_events239', 'public.dbsc_jti239'))
         or (r.object_type = 'function' and r.object_identity ~ '^public\.dbsc_(register|key|refresh|refused|receipt|events_guard|keys_guard|jti_guard|event_append|wall_drift|head)239\(') then
        raise exception 'E239 guard: % may not be dropped (device bound sessions need it); disable the event trigger dbsc_guard239_drop on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  for r in select objid from pg_event_trigger_ddl_commands() where object_type = 'function' loop
    select p.proname, p.prosrc, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
    if pr.nspname = 'public' and pr.proname = 'dbsc_register239' and (pr.prosrc not like '%already_bound%' or pr.prosrc not like '%dbsc_jti_use239%' or pr.prosrc not like '%too_many%' or pr.prosrc not like '%dbsc_event_append239%' or pr.prosrc not like '%auth.sessions%') then
      raise exception 'E239 guard: dbsc_register239 must keep FIRST KEY WINS, the one-use challenge, the brake, the living session and its ledger line (run E239 again after an older body)' using errcode = '42501';
    end if;
    if pr.nspname = 'public' and pr.proname = 'dbsc_events_guard239' and (pr.prosrc not like '%sha512%' or pr.prosrc not like '%sha256%' or pr.prosrc not like '%never changed or removed%') then
      raise exception 'E239 guard: dbsc_events_guard239 must keep the SHA-256 AND SHA-512 check and the append-only rule' using errcode = '42501';
    end if;
    if pr.nspname = 'public' and pr.proname = 'dbsc_keys_guard239' and (pr.prosrc not like '%never removed%' or pr.prosrc not like '%never changes%' or pr.prosrc not like '%revoke is final%') then
      raise exception 'E239 guard: dbsc_keys_guard239 must keep the key wall (no removal, no key change, a final revoke)' using errcode = '42501';
    end if;
    if pr.nspname = 'public' and pr.proname = 'dbsc_refresh239' and pr.prosrc not like '%dbsc_jti_use239%' then
      raise exception 'E239 guard: dbsc_refresh239 must keep the one-use challenge' using errcode = '42501';
    end if;
  end loop;
  if coalesce(current_setting('anexo.e239_install', true), '') = 'on' then return; end if;
  if to_regclass('public.dbsc_keys239') is not null and to_regprocedure('public.dbsc_wall_drift239()') is not null then
    select string_agg(d.item, '; ') into v from public.dbsc_wall_drift239() d;
    if v is not null then raise exception 'E239 guard: this statement would open a device binding wall (%); it is refused', v using errcode = '42501'; end if;
  end if;
end;
$$;
revoke all on function public.dbsc_guard239() from public;
revoke all on function public.dbsc_guard239() from anon, authenticated, service_role;
do $guard$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'dbsc_guard239') then
      create event trigger dbsc_guard239 on ddl_command_end when tag in ('GRANT', 'ALTER TABLE', 'DROP POLICY', 'ALTER POLICY', 'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION') execute function public.dbsc_guard239();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'dbsc_guard239_drop') then
      create event trigger dbsc_guard239_drop on sql_drop execute function public.dbsc_guard239();
    end if;
  exception when insufficient_privilege then
    raise notice 'E239: the database owner cannot create event triggers here; the table walls stand, the DDL guard is not armed';
  end;
end
$guard$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. SELFTEST (every write is undone with SQLSTATE P0E39). Refusals first, then the real path, then the walls.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e239_ok(p_ok boolean, p_what text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'E239 selftest FAILED: %', p_what; end if;
end;
$$;
-- the selftest's challenge hashes are made from its own random account id, so they can never meet a real one
create or replace function pg_temp.e239_jh(p uuid, p_n text) returns text language sql as $$ select encode(sha256(convert_to(p::text || ':' || p_n, 'UTF8')), 'hex') $$;
do $test$
declare u1 uuid := gen_random_uuid(); u2 uuid := gen_random_uuid(); s1 uuid := gen_random_uuid(); s2 uuid := gen_random_uuid(); s3 uuid := gen_random_uuid(); sx uuid := gen_random_uuid();
        x1 text := rpad('', 43, 'A'); y1 text := rpad('', 43, 'B'); x2 text := rpad('', 43, 'C'); y2 text := rpad('', 43, 'D');
        j jsonb; b1 uuid; b2 uuid; n bigint; m bigint; refused boolean; seeded boolean := true; i int; rc text := 'v1.' || repeat('0a', 8) || '.1800000000.' || repeat('E', 86) || '.' || repeat('P', 4412);
begin
  begin
    begin
      insert into auth.users (id) values (u1), (u2);
      insert into auth.sessions (id, user_id) values (s1, u1), (s2, u1), (s3, u2);
    exception when others then seeded := false;
    end;
    -- pure rules
    perform pg_temp.e239_ok(public.dbsc_coord_ok239(x1) and not public.dbsc_coord_ok239('short') and not public.dbsc_coord_ok239(rpad('', 43, '+')), 'a coordinate is 43 base64url characters');
    perform pg_temp.e239_ok(public.dbsc_jwk_text239('X', 'Y') = '{"crv":"P-256","kty":"EC","x":"X","y":"Y"}', 'the RFC 7638 member order');
    perform pg_temp.e239_ok(length(public.dbsc_thumb256_239(x1, y1)) = 64 and length(public.dbsc_thumb512_239(x1, y1)) = 128 and public.dbsc_thumb256_239(x1, y1) <> public.dbsc_thumb256_239(x2, y2), 'both thumbprints');
    perform pg_temp.e239_ok(public.dbsc_family239('Chrome') = 'chrome' and public.dbsc_family239('Edg/130') = 'edge' and public.dbsc_family239('Firefox') = 'firefox' and public.dbsc_family239(null) = 'other', 'browser families are a closed list');
    if seeded then
      -- REFUSALS as data
      j := public.dbsc_register239(null, x1, y1, pg_temp.e239_jh(u1, 'a'));                 perform pg_temp.e239_ok(j ->> 'error' = 'bad_request', 'refusal: no session');
      j := public.dbsc_register239(s1, 'bad', y1, pg_temp.e239_jh(u1, 'a'));                perform pg_temp.e239_ok(j ->> 'error' = 'bad_request', 'refusal: a key of the wrong shape');
      j := public.dbsc_register239(s1, x1, y1, 'nothex');                          perform pg_temp.e239_ok(j ->> 'error' = 'bad_request', 'refusal: a challenge hash of the wrong shape');
      j := public.dbsc_register239(sx, x1, y1, pg_temp.e239_jh(u1, 'a'));                   perform pg_temp.e239_ok(j ->> 'error' = 'session_not_found', 'refusal: a session that does not live');
      select count(*) into n from public.dbsc_keys239 where user_id in (u1, u2);   perform pg_temp.e239_ok(n = 0, 'refusals write no key');
      -- the real path
      j := public.dbsc_register239(s1, x1, y1, pg_temp.e239_jh(u1, 'a'), 'Chrome');         perform pg_temp.e239_ok((j ->> 'ok')::boolean and not (j ->> 'same')::boolean, 'a first key binds');
      b1 := (j ->> 'bid')::uuid;
      perform pg_temp.e239_ok(j ->> 'thumb256' = public.dbsc_thumb256_239(x1, y1) and length(j ->> 'h512') = 128 and (j ->> 'receipt_text') like 'anexo-awam-dbsc-bind-v1%' || (j ->> 'h512'), 'the binding answers its thumbprints, its ledger line and the receipt text');
      perform pg_temp.e239_ok((select family = 'chrome' and bind_seq = (j ->> 'bind_seq')::bigint from public.dbsc_keys239 where bid = b1), 'the key row knows its family and its ledger line');
      j := public.dbsc_register239(s1, x1, y1, pg_temp.e239_jh(u1, 'a'));                   perform pg_temp.e239_ok(j ->> 'error' = 'challenge_replayed', 'refusal: a challenge is used once');
      j := public.dbsc_register239(s1, x1, y1, pg_temp.e239_jh(u1, 'b'));                   perform pg_temp.e239_ok((j ->> 'same')::boolean and (j ->> 'bid')::uuid = b1, 'the same key again is the same binding');
      j := public.dbsc_register239(s1, x2, y2, pg_temp.e239_jh(u1, 'c'));                   perform pg_temp.e239_ok(j ->> 'error' = 'already_bound', 'refusal: FIRST KEY WINS, a second key is refused');
      j := public.dbsc_register239(s1, x2, y2, pg_temp.e239_jh(u1, 'd'));                   perform pg_temp.e239_ok(j ->> 'error' = 'already_bound', 'refusal: a second key again');
      select count(*) into n from public.dbsc_events239 where kind = 'bind.refused' and user_id = u1 and detail ->> 'why' = 'already_bound';
      perform pg_temp.e239_ok(n = 1, 'two refused second keys leave ONE ledger line');
      perform pg_temp.e239_ok((select refused_count = 2 from public.dbsc_keys239 where bid = b1), 'but the counter counts both');
      perform pg_temp.e239_ok((select count(*) = 1 from public.dbsc_keys239 where sid = s1), 'the session still has exactly one key');
      -- receipt: once, shape checked
      j := public.dbsc_receipt239(b1, 'v1.short');                                 perform pg_temp.e239_ok(j ->> 'error' = 'bad_request', 'refusal: a receipt of the wrong shape');
      j := public.dbsc_receipt239(gen_random_uuid(), rc);                          perform pg_temp.e239_ok(j ->> 'error' = 'unknown_binding', 'refusal: a receipt for no binding');
      j := public.dbsc_receipt239(b1, rc);                                         perform pg_temp.e239_ok((j ->> 'ok')::boolean, 'a receipt is stored');
      j := public.dbsc_receipt239(b1, rc);                                         perform pg_temp.e239_ok(j ->> 'error' = 'receipt_exists', 'refusal: a receipt is stored once');
      perform pg_temp.e239_ok(exists (select 1 from public.dbsc_events239 where kind = 'receipt' and bid = b1 and length(detail ->> 'sha512') = 128 and detail ->> 'alg' = 'ed25519+ml-dsa-65'), 'the receipt line carries both hashes of the receipt');
      -- refresh
      j := public.dbsc_key239(b1);                                                 perform pg_temp.e239_ok((j ->> 'ok')::boolean and j ->> 'x' = x1 and (j ->> 'sid')::uuid = s1, 'the stored key is read for a refresh');
      j := public.dbsc_key239(gen_random_uuid());                                  perform pg_temp.e239_ok(j ->> 'error' = 'unknown_binding', 'refusal: an unknown binding');
      j := public.dbsc_refresh239(b1, pg_temp.e239_jh(u1, 'e'));                            perform pg_temp.e239_ok((j ->> 'ok')::boolean and (j ->> 'refresh_count')::int = 1, 'a refresh moves the counter');
      j := public.dbsc_refresh239(b1, pg_temp.e239_jh(u1, 'e'));                            perform pg_temp.e239_ok(j ->> 'error' = 'challenge_replayed', 'refusal: a refresh challenge is used once');
      j := public.dbsc_refused239(b1, null, 'bad_signature');                      perform pg_temp.e239_ok((j ->> 'line')::boolean, 'a bad signature is a ledger line');
      j := public.dbsc_refused239(b1, null, 'bad_signature');                      perform pg_temp.e239_ok(not (j ->> 'line')::boolean, 'the next one in ten minutes is only counted');
      j := public.dbsc_refused239(b1, null, 'made up');                            perform pg_temp.e239_ok(j ->> 'error' = 'bad_request', 'refusal: a reason outside the list');
      -- the Devices list and the census
      perform pg_temp.e239_ok(public.dbsc_bound239(u1) = jsonb_build_array(s1::text) and public.dbsc_bound239(u2) = '[]'::jsonb, 'bound sessions are listed per account, never another account''s');
      j := public.dbsc_counts239();
      perform pg_temp.e239_ok((j ->> 'bound')::int >= 1 and (j ->> 'not_bound')::int >= 2 and (j ->> 'second_device_tried_24h')::int >= 1 and j::text !~ '@', 'the census counts bound and not bound, numbers only');
      -- another account, then the brake: ten bindings in ten minutes, the eleventh is refused with ONE line
      j := public.dbsc_register239(s3, x2, y2, pg_temp.e239_jh(u1, 'f'), 'Firefox');        perform pg_temp.e239_ok((j ->> 'ok')::boolean, 'another account binds its own session'); b2 := (j ->> 'bid')::uuid;
      for i in 1..9 loop
        insert into auth.sessions (id, user_id) values (gen_random_uuid(), u2) returning id into sx;
        j := public.dbsc_register239(sx, x2, y2, encode(sha256(convert_to('t' || i, 'UTF8')), 'hex'));
        perform pg_temp.e239_ok((j ->> 'ok')::boolean, 'binding ' || (i + 1) || ' of ten');
      end loop;
      insert into auth.sessions (id, user_id) values (gen_random_uuid(), u2) returning id into sx;
      j := public.dbsc_register239(sx, x2, y2, pg_temp.e239_jh(u1, '1'));                   perform pg_temp.e239_ok(j ->> 'error' = 'too_many', 'refusal: the eleventh binding in ten minutes');
      -- a session that ends: the binding is revoked at the next refresh, once
      delete from auth.sessions where id = s1;
      j := public.dbsc_key239(b1);                                                 perform pg_temp.e239_ok(j ->> 'error' = 'session_gone', 'a binding whose session is gone answers session_gone');
      j := public.dbsc_key239(b1);                                                 perform pg_temp.e239_ok(j ->> 'error' = 'session_gone', 'and again, without a second line');
      select count(*) into n from public.dbsc_events239 where kind = 'key.revoke' and bid = b1;   perform pg_temp.e239_ok(n = 1, 'the revoke is ONE ledger line');
      j := public.dbsc_refresh239(b1, pg_temp.e239_jh(u1, '2'));                            perform pg_temp.e239_ok(j ->> 'error' = 'revoked', 'refusal: a revoked binding does not refresh');
      perform pg_temp.e239_ok(public.dbsc_bound239(u1) = '[]'::jsonb, 'an ended session is no longer listed as bound');
      j := public.dbsc_revoke239(b2, 'because');                                   perform pg_temp.e239_ok(j ->> 'error' = 'bad_request', 'refusal: a revoke reason outside the list');
      j := public.dbsc_revoke239(b2, 'support');                                   perform pg_temp.e239_ok((j ->> 'ok')::boolean, 'support revokes a binding');
      j := public.dbsc_revoke239(b2, 'support');                                   perform pg_temp.e239_ok(j ->> 'error' = 'revoked', 'refusal: a revoke is final');
      -- the key wall
      refused := false; begin update public.dbsc_keys239 set jwk_x = x2 where bid = b1; exception when others then refused := true; end;          perform pg_temp.e239_ok(refused, 'wall: a key never changes');
      refused := false; begin update public.dbsc_keys239 set revoked_at = null, revoked_why = null where bid = b1; exception when others then refused := true; end;   perform pg_temp.e239_ok(refused, 'wall: a revoke is never undone');
      refused := false; begin update public.dbsc_keys239 set receipt = null where bid = b1; exception when others then refused := true; end;       perform pg_temp.e239_ok(refused, 'wall: a receipt is never taken away');
      refused := false; begin delete from public.dbsc_keys239 where bid = b1; exception when others then refused := true; end;                     perform pg_temp.e239_ok(refused, 'wall: a key row is never removed');
      refused := false; begin insert into public.dbsc_keys239 (sid, user_id, jwk_x, jwk_y, thumb256, thumb512) values (s2, u1, x1, y1, repeat('0', 64), repeat('0', 128)); exception when others then refused := true; end;
      perform pg_temp.e239_ok(refused, 'wall: a thumbprint that the database did not compute is refused');
      refused := false; begin delete from public.dbsc_jti239 where jti_hash = pg_temp.e239_jh(u1, 'a'); exception when others then refused := true; end;    perform pg_temp.e239_ok(refused, 'wall: a used challenge is kept until it expires');
    end if;
    -- the ledger walls (with or without seeded data)
    perform public.dbsc_event_append239('bind.refused', null, null, jsonb_build_object('subject', 'selftest', 'why', 'bad_proof'));
    perform pg_temp.e239_ok((public.dbsc_events_verify239() ->> 'ok')::boolean, 'the chain verifies (SHA-256 AND SHA-512)');
    select (public.dbsc_head239() ->> 'seq')::bigint into m;   perform pg_temp.e239_ok(m >= 1 and length(public.dbsc_head239() ->> 'h512') = 128, 'the head answers its number and both hashes');
    refused := false; begin update public.dbsc_events239 set detail = '{}'::jsonb where seq = m; exception when others then refused := true; end;   perform pg_temp.e239_ok(refused, 'wall: a ledger line is never changed');
    refused := false; begin delete from public.dbsc_events239 where seq = m; exception when others then refused := true; end;                      perform pg_temp.e239_ok(refused, 'wall: a ledger line is never removed');
    refused := false; begin truncate public.dbsc_events239; exception when others then refused := true; end;                                       perform pg_temp.e239_ok(refused, 'wall: the ledger is never truncated');
    refused := false; begin truncate public.dbsc_keys239; exception when others then refused := true; end;                                         perform pg_temp.e239_ok(refused, 'wall: the keys are never truncated');
    refused := false; begin perform public.dbsc_event_append239('bind.refused', null, null, jsonb_build_object('who', 'a@b.example')); exception when others then refused := true; end;
    perform pg_temp.e239_ok(refused, 'wall: an address can not be written into the ledger');
    refused := false; begin insert into public.dbsc_events239 (seq, kind, detail, prev256, h256, prev512, h512) values (m + 1, 'bind', '{}'::jsonb, repeat('0', 64), repeat('0', 64), repeat('0', 128), repeat('0', 128)); exception when others then refused := true; end;
    perform pg_temp.e239_ok(refused, 'wall: a line with a wrong hash is refused, whoever writes it');
    raise exception 'e239 selftest done' using errcode = 'P0E39';
  exception when sqlstate 'P0E39' then null;
  end;
  if not seeded then raise notice 'E239 selftest: this database refused made-up sign-in sessions, so the data part was skipped; the pure rules and the ledger walls passed'; end if;
  raise notice 'E239 selftest passed%', case when seeded then ' (data part included)' else '' end;
end
$test$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. THE INSTALL LINE on the system ledger of E225 (SHA-256 AND SHA-512 of the binding door that is running). Only when E225 is there, and once per body.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $led$
declare h text; h5 text;
begin
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null or to_regclass('public.org_system_ledger225') is null then return; end if;
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex'), encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') into h, h5 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'dbsc_register239';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'dbsc.install' and l.payload ->> 'bind_door_sha256' = h) then
    perform public.org_ledger_append225('dbsc.install', 'E239', jsonb_build_object('bind_door_sha256', h, 'bind_door_sha512', h5, 'what', 'one device key per sign-in session, first key wins, every binding is a ledger line'));
  end if;
end
$led$;

create or replace function public.dbsc_install_ok239() returns boolean
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare h text; ok boolean;
begin
  if to_regclass('public.org_system_ledger225') is null then return true; end if;
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex') into h from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'dbsc_register239';
  execute 'select exists (select 1 from public.org_system_ledger225 l where l.kind = ''dbsc.install'' and l.payload ->> ''bind_door_sha256'' = $1 and length(l.payload ->> ''bind_door_sha512'') = 128)' into ok using h;
  return coalesce(ok, false);
end;
$$;
revoke all on function public.dbsc_install_ok239() from public;
revoke all on function public.dbsc_install_ok239() from anon, authenticated;
grant execute on function public.dbsc_install_ok239() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. THE END: the install switch goes back, and the file demands that every wall stands
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $sw$ begin perform set_config('anexo.e239_install', 'off', false); end $sw$;
do $fin$
declare v text;
begin
  select string_agg(d.item, '; ') into v from public.dbsc_wall_drift239() d;
  if v is not null then raise exception 'E239: a device binding wall does not stand after the install: %', v; end if;
end
$fin$;
