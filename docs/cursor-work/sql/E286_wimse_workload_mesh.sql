
-- E286 WIMSE WORKLOAD MESH: OUR OWN PROGRAMS PROVE WHO THEY ARE, NO SHARED SECRET (awam engine + witness programs, K11.4, 28 Dec 2026)
--   His words 28 Dec 2026 00:17 PKT: "AB NEXT PHASE 3b.4 K11.4: WIMSE Agla YEH PHASE KO HIGH LEVEL PE KERO SQL LIKHO 1000+LINES OLD SQL SE CONNECT KERO DUNIYA KA SAB SE
--   ADVANCE WIMSE STACK LIKHO AJJ KI WEB SEARCH KERO 20 WEBSITES UN SE INSPIRATION PONTS LO GATES KO DO AUR ONE GO MAIN YEHLIKHO CODES ... Jab aapka Rust + Tokio + Axum backend
--   engine aapke Hetzner Storage Box, ANEXOChat, ya kisi background worker se baat karega, to WIMSE us internal communication ko 100% zero-trust aur secret-less bana dega."
-- WHAT IT IS (one file, one technology step):
--   1) wimse_workloads286: every program of OUR trust domain (anexomail.com) with its workload identifier (draft-ietf-wimse-identifier-04: wimse://anexomail.com/<path>, no dot
--      segment, no query, fragment, userinfo or port). The engine is one row; every registered witness (E224 org_witnesses224) gets its own row by wimse_witness_sync286.
--   2) wimse_keys286: the WIMSE keys of each workload: Ed25519 (the cnf.jwk of the Workload Identity Token) AND ML-DSA-65 (the second, post-quantum request signature), its own pair,
--      never the cosign keys; the database computes the SHA-256 AND SHA-512 of the ML-DSA-65 key itself; a new key supersedes the old one, history is kept for ever.
--   3) wimse_wits286: every Workload Identity Token the engine issued (draft-ietf-wimse-workload-creds-03: typ wit+jwt, short life, jti), kept only as SHA-256 AND SHA-512, never the
--      token; issued only after the witness proved itself with the keys it already registered (key-bound bootstrap, draft-ietf-wimse-arch-08 direct provisioning); wimse_revoked286
--      withdraws one (draft-ietf-wimse-workload-identity-practices-06: revocation).
--   4) wimse_nonces286: one-time nonces (draft-ietf-wimse-http-signature-09: at least 96 bits; draft-ietf-wimse-wpt-02: replay cache over the validity window), kept as SHA-256.
--   5) wimse_doors286: the policy of every door AS DATA with a ladder observe < ratchet < enforce that only climbs: "ratchet" = the old witness token still opens the door UNTIL the
--      workload proved itself once with WIMSE, then never again (a wall refuses an "ok by token" line after that moment). The checkout door of the Polar engine stays "observe" by
--      his Polar NO TOUCH word at first; his 28 Dec 2026 01:43 word moved it to enforce (section 10b).
--   6) wimse_proofs286: one SHA-256 AND SHA-512 chained line for every proof at a door (ok or refused, by WIMSE or by the old token), checked by the database when written.
--   7) Walls: forced row level security with a RESTRICTIVE deny, ENABLE ALWAYS append-only walls, truncate refusal, doors that only climb, a DDL guard, a drift census, a property
--      proof of the ladder, a bitemporal as-of answer, a self-audit that joins E224 and E225, rights through the catalog race helper, an install line on the E225 ledger.
-- RULE 52: S = the doors are reached only by the engine (service role) on its own machine; the witness reaches the engine over the RFC 9421 signed road (Ed25519 AND ML-DSA-65, the
--   SHA-512 Content-Digest, WebTransport primary, HTTP/3 fallback for the browser; the witness talks to the engine on this machine); M = N/A; L = this file.
-- E-SERIES-READ: E224 (org_witnesses224: witness name, kind, host and the registered cosign keys ed_pub and pq_pub; its retire-only guard idea), E225 (org_ledger_append225 and
--   org_ledger_verify225 for the install, enforce, rotate and revoke lines with SHA-256 AND SHA-512; org_witness_authenticate225 = the old token door this file ratchets away;
--   org_witness_keys225 = the cosign keys that vouch for a new WIMSE key), E282 (attach_vault_cosign282: the witness feed and cosign shape, idempotent door with an advisory lock),
--   E283 (catalog race helper and the "a right is given back only by its door" rule), E284 (forced RLS + RESTRICTIVE deny + ENABLE ALWAYS walls + DDL guard + one-statement install),
--   E285 (one-statement safety in the Supabase editor).
-- SCHEMA-FIRST: org_witnesses224 (witness, kind, host, key_fp, ed_pub, pq_pub, created_at, retired_at), org_system_ledger225 (kind, subject, payload), org_witness_tokens225.
-- ADVANCE-RESEARCH: [K11.4] draft-ietf-wimse-http-signature-09 (20 Nov 2026: covered @method @path @query content-type content-digest workload-identity-token; created, expires,
--   nonce >= 96 bits, tag "wimse-workload-to-workload", wimse-aud; find by tag, two = refused; signed responses with wimse-req-nonce), draft-ietf-wimse-workload-creds-03 (WIT
--   wit+jwt, cnf.jwk with alg, hours), draft-ietf-wimse-identifier-04, draft-ietf-wimse-arch-08, draft-ietf-wimse-wpt-02 (jti replay cache, never log raw tokens),
--   draft-ietf-wimse-workload-identity-practices-06 (short life, rotate before expiry, revocation), draft-ietf-oauth-transaction-tokens-11 (one token per call, unchanged along the
--   chain: the request id travels the same way here), draft-uppalapati-wimse-pq-agent-identity-00 (PQ-R3 the PQ part must verify, PQ-R5 algorithm list is local policy), RFC 9421,
--   RFC 9530 (sha-512 Active), NIST SP 800-207A (identity-tier policy per request), CSA 2026 (rotation failures must be visible, no silent fallback to secrets).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E286.sql
-- IDEMPOTENT: run twice changes nothing; the ledger gets one install line per real change of the doors; every write door takes pg_advisory_xact_lock; a nonce or a jti is accepted once.
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
do $one_e286$
begin
  execute $s0001$select set_config('anexo.e286_install', 'on', false)
$s0001$;
  execute $s0002$select set_config('check_function_bodies', 'off', false)
$s0002$;
  execute $s0003$   -- the doors name each other in either order; every body is proven by the selftest below

-- 00) REPAIR OF TWO OLDER GUARDS (REPO AUDIT 28 Dec, his 00:39 word "REPO AUDIT KERO ... KOI BHI LOOPHOLE MILE SEEDHA AUTOFIX"): the DDL guards of E270 (Settings Center) and
-- E284 (trust package) asked their FULL census on every statement of the whole database, facts in the data included (a setting without a place, a head that differs from its chain).
-- A DDL statement cannot make such a fact, so refusing it protected nothing and would have blocked every later install, this one too. Each guard keeps every wall item and skips
-- only the data items; the census itself and its CHECK rows still report them. Their own install switch is on only inside this one statement; a second run changes nothing.
do $fix$
declare src text; new_src text;
begin
  perform set_config('anexo.e270_install', 'on', true);
  perform set_config('anexo.e284_install', 'on', true);
  if to_regprocedure('public.setting_center_ddl270()') is not null then
    src := replace(pg_get_functiondef(to_regprocedure('public.setting_center_ddl270()')), E'\r', '');   -- Windows line ends (saved from the Supabase editor) accepted
    new_src := replace(src, 'from public.setting_center_drift270();',
      'from public.setting_center_drift270() x where x.problem !~ ''^(the row |the setting |the default of |the personal choice |the group |a head of size )'';');
    if new_src <> src then execute new_src;
    elsif position('x.problem !~' in src) = 0 then raise exception 'E286: the E270 guard does not have the expected line; nothing was changed';
    end if;
  end if;
  if to_regprocedure('public.trust_guard284()') is not null then
    src := replace(pg_get_functiondef(to_regprocedure('public.trust_guard284()')), E'\r', '');   -- Windows line ends (saved from the Supabase editor) accepted
    new_src := replace(src, 'from public.trust_drift284() d;', 'from public.trust_drift284() d where d.item not like ''a head does not equal its chain%'';');
    if new_src <> src then execute new_src;
    elsif position('a head does not equal its chain' in src) = 0 then raise exception 'E286: the E284 guard does not have the expected line; nothing was changed';
    end if;
  end if;
  perform set_config('anexo.e270_install', '', true);
  perform set_config('anexo.e284_install', '', true);
end
$fix$
$s0003$;
  execute $s0004$-- 0) CATALOG RACE HELPER: every rights and row security statement runs through here and is tried again on "tuple concurrently updated"
create or replace function pg_temp.e286_ddl(p_sql text) returns void language plpgsql as $f$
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
$f$
$s0004$;
  execute $s0005$-- 0b) PRE-CHECK: the older files this one stands on (nothing is changed when one is missing)
do $pre$
begin
  if to_regclass('public.org_witnesses224') is null then raise exception 'E286: public.org_witnesses224 is missing (run E224 first); nothing was changed'; end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null or to_regprocedure('public.org_ledger_verify225()') is null then
    raise exception 'E286: run E225 first (org_ledger_append225, org_ledger_verify225); nothing was changed';
  end if;
  if to_regprocedure('public.org_witness_keys225(text)') is null then raise exception 'E286: run E225 first (org_witness_keys225); nothing was changed'; end if;
end
$pre$
$s0005$;
  execute $s0006$-- 1) PURE RULES -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a workload identifier of OUR trust domain (the same rule as wimse2_core.rs workload_ok; a test in the engine keeps the two equal)
create or replace function public.wimse_workload_ok286(p_id text) returns boolean
language sql immutable parallel safe set search_path = pg_catalog as $$
  select p_id is not null and length(p_id) <= 128
     and p_id ~ '^wimse://anexomail\.com/[a-z0-9-]+(/[a-z0-9-]+)*$';
$$
$s0006$;
  execute $s0007$-- the workload identifier of a witness name (wimse2_core.rs witness_workload: dots, colons and underscores become hyphens)
create or replace function public.wimse_witness_workload286(p_witness text) returns text
language sql immutable parallel safe set search_path = pg_catalog as $$
  select case when p_witness ~ '^[a-z0-9][a-z0-9._:-]{0,79}$'
              then 'wimse://anexomail.com/witness-' || translate(p_witness, '._:', '---') end;
$$
$s0007$;
  execute $s0008$create or replace function public.wimse_hex_ok286(p text, p_len integer) returns boolean
language sql immutable parallel safe set search_path = pg_catalog as $$
  select p is not null and length(p) = p_len and p ~ '^[0-9a-f]+$';
$$
$s0008$;
  execute $s0009$-- a nonce or a jti: base64url, 22 to 86 characters (at least 96 bits, draft-ietf-wimse-http-signature-09)
create or replace function public.wimse_nonce_ok286(p text) returns boolean
language sql immutable parallel safe set search_path = pg_catalog as $$
  select p is not null and p ~ '^[A-Za-z0-9_-]{22,86}$';
$$
$s0009$;
  execute $s0010$-- the ladder of a door: observe (1) < ratchet (2) < enforce (3); a door only climbs
create or replace function public.wimse_mode_rank286(p_mode text) returns integer
language sql immutable parallel safe set search_path = pg_catalog as $$
  select case p_mode when 'observe' then 1 when 'ratchet' then 2 when 'enforce' then 3 end;
$$
$s0010$;
  execute $s0011$-- the one decision at a door, the same as wimse2_core.rs decide(): a present proof must verify; after the move the old token never opens the door
create or replace function public.wimse_decide286(p_mode text, p_enforced boolean, p_wimse text, p_token_ok boolean) returns text
language sql immutable parallel safe set search_path = pg_catalog as $$
  select case
           when p_wimse = 'ok' then 'by_wimse'
           when p_wimse is not null and p_wimse <> 'absent' then 'refuse'
           when p_mode = 'enforce' then 'refuse'
           when p_mode = 'ratchet' and coalesce(p_enforced, false) then 'refuse'
           when coalesce(p_token_ok, false) then 'by_token'
           else 'refuse'
         end;
$$
$s0011$;
  execute $s0012$-- the text both hashes of a proof line cover (one text, two hash families, the E225 way)
create or replace function public.wimse_proof_text286(p_prev text, p_seq bigint, p_workload text, p_door text, p_outcome text, p_by text, p_ms integer, p_at timestamptz)
returns text language sql immutable set search_path = pg_catalog as $$
  select concat_ws('|', coalesce(p_prev, ''), p_seq::text, p_workload, p_door, p_outcome, p_by, coalesce(p_ms, 0)::text, to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US'));
$$
$s0012$;
  execute $s0013$-- 2) TABLES ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2a) the closed list of outcomes (equal to wimse2_core.rs Fail::all() plus ok; a test keeps them equal)
create table if not exists public.wimse_outcomes286 (
  code   text primary key check (code ~ '^(ok|wimse_[a-z_]{2,40})$'),
  words  text not null check (length(words) between 3 and 160)
)
$s0013$;
  execute $s0014$-- 2b) the policy of every door, AS DATA
create table if not exists public.wimse_doors286 (
  door        text primary key check (door ~ '^[a-z][a-z0-9_.]{2,63}$'),
  caller_kind text not null check (caller_kind in ('witness', 'engine', 'worker')),
  mode        text not null check (mode in ('observe', 'ratchet', 'enforce')),
  floor_mode  text not null check (floor_mode in ('observe', 'ratchet', 'enforce')),
  move_proofs integer not null default 6 check (move_proofs between 1 and 1000),        -- good proofs needed before the old token is closed
  move_seconds integer not null default 1800 check (move_seconds between 0 and 86400),  -- and the first of them this old
  coalesce_seconds integer not null default 300 check (coalesce_seconds between 0 and 3600),   -- one ok line per program, door and way in this window (the record stays small)
  audience    text not null check (public.wimse_workload_ok286(audience)),
  reason      text not null check (length(reason) between 3 and 400),
  updated_at  timestamptz not null default clock_timestamp(),
  check (public.wimse_mode_rank286(mode) >= public.wimse_mode_rank286(floor_mode))
)
$s0014$;
  execute $s0015$-- 2c) the workloads of our trust domain
create table if not exists public.wimse_workloads286 (
  workload       text primary key check (public.wimse_workload_ok286(workload)),
  kind           text not null check (kind in ('engine', 'witness', 'worker')),
  witness        text references public.org_witnesses224 (witness),
  created_at     timestamptz not null default clock_timestamp(),
  enforce_since  timestamptz,
  enforce_door   text,
  retired_at     timestamptz,
  check ((kind = 'witness') = (witness is not null)),
  check ((enforce_since is null) = (enforce_door is null))
)
$s0015$;
  execute $s0016$create unique index if not exists wimse_workloads286_one_per_witness on public.wimse_workloads286 (witness) where witness is not null
$s0016$;
  execute $s0017$-- 2d) the WIMSE keys of a workload (its own pair, never its cosign keys)
create table if not exists public.wimse_keys286 (
  id             bigint generated always as identity primary key,
  workload       text not null references public.wimse_workloads286 (workload),
  ed_pub         text not null check (public.wimse_hex_ok286(ed_pub, 64)),
  pq_pub         text not null check (public.wimse_hex_ok286(pq_pub, 3904)),
  pq_sha256      text not null check (public.wimse_hex_ok286(pq_sha256, 64)),
  pq_sha512      text not null check (public.wimse_hex_ok286(pq_sha512, 128)),
  key_fp         text not null check (public.wimse_hex_ok286(key_fp, 64)),
  created_at     timestamptz not null default clock_timestamp(),
  superseded_at  timestamptz,
  check (pq_sha256 = encode(sha256(decode(pq_pub, 'hex')), 'hex')),
  check (pq_sha512 = encode(sha512(decode(pq_pub, 'hex')), 'hex')),
  check (key_fp = encode(sha256(decode(ed_pub || pq_pub, 'hex')), 'hex'))
)
$s0017$;
  execute $s0018$create unique index if not exists wimse_keys286_one_active on public.wimse_keys286 (workload) where superseded_at is null
$s0018$;
  execute $s0019$create unique index if not exists wimse_keys286_ed_once on public.wimse_keys286 (ed_pub)
$s0019$;
  execute $s0020$-- 2e) every WIT issued (only its hashes)
create table if not exists public.wimse_wits286 (
  jti         text primary key check (public.wimse_nonce_ok286(jti)),
  workload    text not null references public.wimse_workloads286 (workload),
  key_id      bigint not null references public.wimse_keys286 (id),
  iat         bigint not null,
  exp         bigint not null,
  wit_sha256  text not null check (public.wimse_hex_ok286(wit_sha256, 64)),
  wit_sha512  text not null check (public.wimse_hex_ok286(wit_sha512, 128)),
  issued_at   timestamptz not null default clock_timestamp(),
  check (exp > iat and exp - iat between 60 and 3600)
)
$s0020$;
  execute $s0021$create index if not exists wimse_wits286_workload_time on public.wimse_wits286 (workload, issued_at desc)
$s0021$;
  execute $s0022$-- 2f) withdrawn WITs
create table if not exists public.wimse_revoked286 (
  jti         text primary key references public.wimse_wits286 (jti),
  reason      text not null check (length(reason) between 3 and 200),
  revoked_at  timestamptz not null default clock_timestamp()
)
$s0022$;
  execute $s0023$-- 2g) one-time nonces (as SHA-256 only)
create table if not exists public.wimse_nonces286 (
  nonce_hash  text primary key check (public.wimse_hex_ok286(nonce_hash, 64)),
  workload    text not null check (public.wimse_workload_ok286(workload)),
  use_kind    text not null check (use_kind in ('wit_request', 'request')),
  expires_at  timestamptz not null,
  claimed_at  timestamptz not null default clock_timestamp(),
  check (expires_at > claimed_at and expires_at <= claimed_at + interval '15 minutes')
)
$s0023$;
  execute $s0024$create index if not exists wimse_nonces286_expiry on public.wimse_nonces286 (expires_at)
$s0024$;
  execute $s0025$-- 2h) the chained proof ledger
create table if not exists public.wimse_proofs286 (
  seq          bigint primary key check (seq > 0),
  workload     text not null check (public.wimse_workload_ok286(workload)),
  door         text not null check (door ~ '^[a-z][a-z0-9_.]{2,63}$'),
  outcome      text not null references public.wimse_outcomes286 (code),
  by_way       text not null check (by_way in ('wimse', 'token', 'none')),
  ms           integer not null default 0 check (ms between 0 and 600000),
  prev_hash    text check (prev_hash is null or public.wimse_hex_ok286(prev_hash, 64)),
  hash         text not null check (public.wimse_hex_ok286(hash, 64)),
  prev_hash512 text check (prev_hash512 is null or public.wimse_hex_ok286(prev_hash512, 128)),
  hash512      text not null check (public.wimse_hex_ok286(hash512, 128)),
  created_at   timestamptz not null default clock_timestamp(),
  check ((outcome = 'ok') = (by_way <> 'none'))
)
$s0025$;
  execute $s0026$create index if not exists wimse_proofs286_workload_time on public.wimse_proofs286 (workload, created_at desc)
$s0026$;
  execute $s0027$create index if not exists wimse_proofs286_time on public.wimse_proofs286 (created_at desc)
$s0027$;
  execute $s0028$-- 3) WALLS (ENABLE ALWAYS: replica mode cannot pass them) ---------------------------------------------------------------------------------------------------------------------------------
create or replace function public.wimse_frozen286() returns trigger
language plpgsql set search_path = pg_catalog as $$
begin
  if coalesce(current_setting('anexo.e286_install', true), '') = 'on' and tg_op = 'INSERT' then return new; end if;
  raise exception 'E286: % on % is refused (append-only for ever)', tg_op, tg_table_name using errcode = '42501';
end;
$$
$s0028$;
  execute $s0029$-- data tables that change only through their door (or the install)
create or replace function public.wimse_door_only286() returns trigger
language plpgsql set search_path = pg_catalog as $$
begin
  if coalesce(current_setting('anexo.e286_install', true), '') = 'on' or coalesce(current_setting('anexo.e286_door', true), '') = 'on' then
    if tg_op = 'DELETE' then raise exception 'E286: rows of % are never deleted', tg_table_name using errcode = '42501'; end if;
    return new;
  end if;
  raise exception 'E286: % on % only through its door', tg_op, tg_table_name using errcode = '42501';
end;
$$
$s0029$;
  execute $s0030$-- a door policy never goes below its floor and never climbs down
create or replace function public.wimse_door_climb286() returns trigger
language plpgsql set search_path = public, pg_catalog as $$
begin
  if tg_op = 'UPDATE' then
    if new.door <> old.door or new.caller_kind <> old.caller_kind then raise exception 'E286: a door keeps its name and its caller kind' using errcode = '42501'; end if;
    if public.wimse_mode_rank286(new.mode) < public.wimse_mode_rank286(old.mode) then
      raise exception 'E286: the door % may only climb (% -> % refused)', old.door, old.mode, new.mode using errcode = '42501';
    end if;
    if (new.move_proofs <> old.move_proofs or new.move_seconds <> old.move_seconds or new.coalesce_seconds <> old.coalesce_seconds)
       and coalesce(current_setting('anexo.e286_install', true), '') <> 'on' then
      raise exception 'E286: the move rule of door % is changed only by the install', old.door using errcode = '42501';
    end if;
    if public.wimse_mode_rank286(new.floor_mode) < public.wimse_mode_rank286(old.floor_mode) then
      raise exception 'E286: the floor of door % never goes down', old.door using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$
$s0030$;
  execute $s0031$-- a workload: inserted by its door; afterwards only enforce_since (null -> time, with its door) and retired_at (null -> time) may change, once
create or replace function public.wimse_workload_guard286() returns trigger
language plpgsql set search_path = pg_catalog as $$
begin
  if tg_op = 'UPDATE' then
    if (old.workload, old.kind, old.witness, old.created_at) is distinct from (new.workload, new.kind, new.witness, new.created_at) then
      raise exception 'E286: a workload keeps its name, kind, witness and birth' using errcode = '42501';
    end if;
    if old.enforce_since is not null and (new.enforce_since is distinct from old.enforce_since or new.enforce_door is distinct from old.enforce_door) then
      raise exception 'E286: the move of % to WIMSE is for ever (never undone)', old.workload using errcode = '42501';
    end if;
    if old.retired_at is not null and new.retired_at is distinct from old.retired_at then
      raise exception 'E286: a retired workload stays retired' using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$
$s0031$;
  execute $s0032$-- a key: inserted by its door; afterwards only superseded_at null -> time
create or replace function public.wimse_key_guard286() returns trigger
language plpgsql set search_path = pg_catalog as $$
begin
  if tg_op = 'UPDATE' then
    if (old.id, old.workload, old.ed_pub, old.pq_pub, old.pq_sha256, old.pq_sha512, old.key_fp, old.created_at)
       is distinct from (new.id, new.workload, new.ed_pub, new.pq_pub, new.pq_sha256, new.pq_sha512, new.key_fp, new.created_at)
       or old.superseded_at is not null then
      raise exception 'E286: a key never changes; only its end time is written, once' using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$
$s0032$;
  execute $s0033$-- a nonce is deleted only when it has expired and only by the sweep door
create or replace function public.wimse_nonce_guard286() returns trigger
language plpgsql set search_path = pg_catalog as $$
begin
  if tg_op = 'UPDATE' then raise exception 'E286: a nonce is never changed' using errcode = '42501'; end if;
  if tg_op = 'DELETE' then
    if coalesce(current_setting('anexo.e286_sweep', true), '') = 'on' and old.expires_at < clock_timestamp() then return old; end if;
    raise exception 'E286: a nonce is removed only after it expired, by the sweep door' using errcode = '42501';
  end if;
  return new;
end;
$$
$s0033$;
  execute $s0034$-- a proof line: order, the line before and both hashes are checked when written; after the move, an "ok by token" line is refused (the ratchet in the data itself)
create or replace function public.wimse_proof_check286() returns trigger
language plpgsql set search_path = public, pg_catalog as $$
declare last_row public.wimse_proofs286; wl public.wimse_workloads286;
begin
  select * into last_row from public.wimse_proofs286 x order by x.seq desc limit 1;
  if new.seq <> coalesce(last_row.seq, 0) + 1 then raise exception 'E286: proof line % out of order', new.seq using errcode = '23514'; end if;
  if new.prev_hash is distinct from last_row.hash or new.prev_hash512 is distinct from last_row.hash512 then raise exception 'E286: proof line % does not link to the line before', new.seq using errcode = '23514'; end if;
  if new.hash <> encode(sha256(convert_to(public.wimse_proof_text286(new.prev_hash, new.seq, new.workload, new.door, new.outcome, new.by_way, new.ms, new.created_at), 'UTF8')), 'hex')
     or new.hash512 <> encode(sha512(convert_to(public.wimse_proof_text286(new.prev_hash512, new.seq, new.workload, new.door, new.outcome, new.by_way, new.ms, new.created_at), 'UTF8')), 'hex') then
    raise exception 'E286: proof line % has a wrong hash', new.seq using errcode = '23514';
  end if;
  if new.outcome = 'ok' and new.by_way = 'token' then
    select * into wl from public.wimse_workloads286 w where w.workload = new.workload;
    if wl.enforce_since is not null then
      raise exception 'E286: % moved to WIMSE on %; the old token can never open a door for it again', new.workload, wl.enforce_since using errcode = '42501';
    end if;
    if exists (select 1 from public.wimse_doors286 d where d.door = new.door and d.mode = 'enforce') then
      raise exception 'E286: door % is enforced; the old token never opens it', new.door using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$
$s0034$;
  execute $s0035$do $walls$
declare t text;
begin
  -- append-only for ever
  foreach t in array array['wimse_wits286', 'wimse_revoked286', 'wimse_proofs286'] loop
    execute format('drop trigger if exists %I on public.%I', t || '_frozen', t);
    execute format('create trigger %I before update or delete on public.%I for each row execute function public.wimse_frozen286()', t || '_frozen', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_frozen');
  end loop;
  -- truncate refused everywhere
  foreach t in array array['wimse_outcomes286', 'wimse_doors286', 'wimse_workloads286', 'wimse_keys286', 'wimse_wits286', 'wimse_revoked286', 'wimse_nonces286', 'wimse_proofs286'] loop
    execute format('drop trigger if exists %I on public.%I', t || '_notrunc', t);
    execute format('create trigger %I before truncate on public.%I for each statement execute function public.wimse_frozen286()', t || '_notrunc', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_notrunc');
  end loop;
  -- only through a door
  foreach t in array array['wimse_outcomes286', 'wimse_doors286', 'wimse_workloads286', 'wimse_keys286', 'wimse_wits286', 'wimse_revoked286', 'wimse_proofs286'] loop
    execute format('drop trigger if exists %I on public.%I', t || '_door', t);
    execute format('create trigger %I before insert or update or delete on public.%I for each row execute function public.wimse_door_only286()', t || '_door', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_door');
  end loop;
end
$walls$
$s0035$;
  execute $s0036$drop trigger if exists wimse_doors286_climb on public.wimse_doors286
$s0036$;
  execute $s0037$create trigger wimse_doors286_climb before update on public.wimse_doors286 for each row execute function public.wimse_door_climb286()
$s0037$;
  execute $s0038$alter table public.wimse_doors286 enable always trigger wimse_doors286_climb
$s0038$;
  execute $s0039$drop trigger if exists wimse_workloads286_guard on public.wimse_workloads286
$s0039$;
  execute $s0040$create trigger wimse_workloads286_guard before update on public.wimse_workloads286 for each row execute function public.wimse_workload_guard286()
$s0040$;
  execute $s0041$alter table public.wimse_workloads286 enable always trigger wimse_workloads286_guard
$s0041$;
  execute $s0042$drop trigger if exists wimse_keys286_guard on public.wimse_keys286
$s0042$;
  execute $s0043$create trigger wimse_keys286_guard before update on public.wimse_keys286 for each row execute function public.wimse_key_guard286()
$s0043$;
  execute $s0044$alter table public.wimse_keys286 enable always trigger wimse_keys286_guard
$s0044$;
  execute $s0045$drop trigger if exists wimse_nonces286_guard on public.wimse_nonces286
$s0045$;
  execute $s0046$create trigger wimse_nonces286_guard before update or delete on public.wimse_nonces286 for each row execute function public.wimse_nonce_guard286()
$s0046$;
  execute $s0047$alter table public.wimse_nonces286 enable always trigger wimse_nonces286_guard
$s0047$;
  execute $s0048$drop trigger if exists wimse_proofs286_check on public.wimse_proofs286
$s0048$;
  execute $s0049$create trigger wimse_proofs286_check before insert on public.wimse_proofs286 for each row execute function public.wimse_proof_check286()
$s0049$;
  execute $s0050$alter table public.wimse_proofs286 enable always trigger wimse_proofs286_check
$s0050$;
  execute $s0051$-- 4) ROW LEVEL SECURITY: forced, a RESTRICTIVE deny for every client role, the owner alone through the doors ----------------------------------------------------------------------------------
do $rls$
declare t text;
begin
  foreach t in array array['wimse_outcomes286', 'wimse_doors286', 'wimse_workloads286', 'wimse_keys286', 'wimse_wits286', 'wimse_revoked286', 'wimse_nonces286', 'wimse_proofs286'] loop
    perform pg_temp.e286_ddl(format('alter table public.%I enable row level security', t));
    perform pg_temp.e286_ddl(format('alter table public.%I force row level security', t));
    perform pg_temp.e286_ddl(format('drop policy if exists %I on public.%I', t || '_owner', t));
    perform pg_temp.e286_ddl(format('create policy %I on public.%I for all to %I using (true) with check (true)', t || '_owner', t, current_user));
    if exists (select 1 from pg_roles where rolname = 'anon') then
      perform pg_temp.e286_ddl(format('drop policy if exists %I on public.%I', t || '_deny', t));
      perform pg_temp.e286_ddl(format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny', t));
      perform pg_temp.e286_ddl(format('revoke all on public.%I from anon, authenticated', t));
    end if;
    perform pg_temp.e286_ddl(format('revoke all on public.%I from public', t));
    if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e286_ddl(format('revoke all on public.%I from service_role', t)); end if;
  end loop;
end
$rls$
$s0051$;
  execute $s0052$-- 5) SEEDS (the install switch lets them in; a second run changes nothing) -----------------------------------------------------------------------------------------------------------------
insert into public.wimse_outcomes286 (code, words) values
  ('ok', 'Proven program'),
  ('wimse_no_token', 'No identity was sent'), ('wimse_token_shape', 'The identity had a wrong shape'), ('wimse_token_header', 'The identity named another issuer key'),
  ('wimse_token_signature', 'The identity signature did not verify'), ('wimse_token_time', 'The identity was out of its time'), ('wimse_issuer', 'The identity came from another issuer'),
  ('wimse_workload', 'The program name is not one of ours'), ('wimse_cnf', 'The identity was bound to another key'), ('wimse_revoked', 'The identity was withdrawn'),
  ('wimse_no_digest', 'The body fingerprint was missing'), ('wimse_digest', 'The body was changed on the way'), ('wimse_content_type', 'The content type was not the signed one'),
  ('wimse_no_signature_input', 'The signature description was missing'), ('wimse_signature_input', 'The signature description had a wrong shape'),
  ('wimse_no_tagged_signature', 'No signature of our profile was found'), ('wimse_two_tagged_signatures', 'Two signatures of our profile were sent'),
  ('wimse_covered', 'The signature did not cover every required part'), ('wimse_signature_time', 'The signature was out of its time'), ('wimse_nonce', 'The one-time value was too short'),
  ('wimse_audience', 'The request was meant for another program'), ('wimse_replay', 'The same request was sent twice'), ('wimse_no_signature', 'The signature was missing'),
  ('wimse_signature', 'The signature did not verify'), ('wimse_pq_missing', 'The post-quantum signature was missing'), ('wimse_pq_signature', 'The post-quantum signature did not verify'),
  ('wimse_required', 'The old way was tried after the program had moved to the new one'), ('wimse_unavailable', 'The check could not run; nothing was let in')
on conflict (code) do nothing
$s0052$;
  execute $s0053$insert into public.wimse_doors286 (door, caller_kind, mode, floor_mode, audience, reason) values
  ('org.witness.feed', 'witness', 'ratchet', 'ratchet', 'wimse://anexomail.com/awam-engine', 'company audit chain heads for the witness; the old token opens it only until the witness proved itself once'),
  ('org.witness.cosign', 'witness', 'ratchet', 'ratchet', 'wimse://anexomail.com/awam-engine', 'the witness cosignature of a company head; ratchet like the feed'),
  ('attvault.witness.feed', 'witness', 'ratchet', 'ratchet', 'wimse://anexomail.com/awam-engine', 'the attachment key copy record head for witness b; ratchet'),
  ('attvault.witness.cosign', 'witness', 'ratchet', 'ratchet', 'wimse://anexomail.com/awam-engine', 'the witness cosignature of the key copy head; ratchet'),
  ('wkd.witness.feed', 'witness', 'ratchet', 'ratchet', 'wimse://anexomail.com/awam-engine', 'the mail key directory head for the witness; ratchet'),
  ('wkd.witness.cosign', 'witness', 'ratchet', 'ratchet', 'wimse://anexomail.com/awam-engine', 'the witness cosignature of the key directory head; ratchet'),
  ('wimse.wit', 'witness', 'enforce', 'enforce', 'wimse://anexomail.com/awam-engine', 'a workload identity is issued only to a witness that proves itself with the keys it already registered'),
  ('checkout.intent', 'engine', 'enforce', 'enforce', 'wimse://anexomail.com/polar-engine', 'the checkout engine refuses a call without the engine proof (his 28 Dec 2026 01:43 word: the Polar call joins the mesh)')
on conflict (door) do nothing
$s0053$;
  execute $s0054$insert into public.wimse_workloads286 (workload, kind) values ('wimse://anexomail.com/awam-engine', 'engine') on conflict (workload) do nothing
$s0054$;
  execute $s0055$-- 6) DOORS ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6a) every registered witness that is not retired gets its workload row (idempotent)
create or replace function public.wimse_witness_sync286() returns jsonb
language plpgsql security definer set search_path = public, pg_catalog as $$
declare n integer := 0; w record;
begin
  perform set_config('anexo.e286_door', 'on', true);
  perform pg_advisory_xact_lock(hashtextextended('wimse_workloads286', 0));
  for w in select x.witness, public.wimse_witness_workload286(x.witness) as id from public.org_witnesses224 x where x.retired_at is null loop
    if w.id is null then continue; end if;
    insert into public.wimse_workloads286 (workload, kind, witness) values (w.id, 'witness', w.witness) on conflict (workload) do nothing;
    if found then n := n + 1; end if;
  end loop;
  update public.wimse_workloads286 k set retired_at = clock_timestamp()
    from public.org_witnesses224 x where x.witness = k.witness and x.retired_at is not null and k.retired_at is null;
  perform set_config('anexo.e286_door', '', true);
  return jsonb_build_object('ok', true, 'added', n, 'witness_workloads', (select count(*) from public.wimse_workloads286 where kind = 'witness'));
end;
$$
$s0055$;
  execute $s0056$-- 6b) one-time nonce (true = first use)
create or replace function public.wimse_nonce_claim286(p_workload text, p_nonce_hash text, p_use text, p_expires_at timestamptz) returns boolean
language plpgsql security definer set search_path = public, pg_catalog as $$
declare ok boolean;
begin
  if not public.wimse_workload_ok286(p_workload) or not public.wimse_hex_ok286(p_nonce_hash, 64) or p_use not in ('wit_request', 'request')
     or p_expires_at is null or p_expires_at <= clock_timestamp() or p_expires_at > clock_timestamp() + interval '15 minutes' then
    return false;
  end if;
  insert into public.wimse_nonces286 (nonce_hash, workload, use_kind, expires_at) values (p_nonce_hash, p_workload, p_use, p_expires_at) on conflict (nonce_hash) do nothing;
  ok := found;
  -- FINAL AUDIT 28 Dec (growth): every claim also removes up to 200 nonces whose time is over, so the table can never grow without end and no timer can be forgotten
  perform set_config('anexo.e286_sweep', 'on', true);
  delete from public.wimse_nonces286 x where x.nonce_hash in (select y.nonce_hash from public.wimse_nonces286 y where y.expires_at < clock_timestamp() order by y.expires_at limit 200);
  perform set_config('anexo.e286_sweep', '', true);
  return ok;
end;
$$
$s0056$;
  execute $s0057$-- 6c) issue a WIT: the engine already checked the request signatures with the witness cosign keys; the database checks every fact again, stores the key and the token hashes
create or replace function public.wimse_wit_issue286(p_witness text, p_ed_pub text, p_pq_pub text, p_jti text, p_iat bigint, p_exp bigint,
                                                     p_wit_sha256 text, p_wit_sha512 text, p_nonce_hash text) returns jsonb
language plpgsql security definer set search_path = public, pg_catalog as $$
declare w text := lower(btrim(coalesce(p_witness, ''))); wt public.org_witnesses224; wl text; k public.wimse_keys286; kid bigint; nowe bigint := extract(epoch from clock_timestamp())::bigint;
        recent integer; rotated boolean := false;
begin
  select * into wt from public.org_witnesses224 x where x.witness = w;
  if not found or wt.retired_at is not null then return jsonb_build_object('ok', false, 'error', 'witness_not_allowed'); end if;
  wl := public.wimse_witness_workload286(w);
  if wl is null then return jsonb_build_object('ok', false, 'error', 'wimse_workload'); end if;
  if not public.wimse_hex_ok286(p_ed_pub, 64) or not public.wimse_hex_ok286(p_pq_pub, 3904) then return jsonb_build_object('ok', false, 'error', 'wimse_cnf'); end if;
  if p_ed_pub = lower(btrim(wt.ed_pub)) or p_pq_pub = lower(btrim(wt.pq_pub)) then return jsonb_build_object('ok', false, 'error', 'key_reused'); end if;
  if not public.wimse_nonce_ok286(p_jti) or not public.wimse_hex_ok286(p_wit_sha256, 64) or not public.wimse_hex_ok286(p_wit_sha512, 128) then
    return jsonb_build_object('ok', false, 'error', 'wimse_token_shape');
  end if;
  if p_iat is null or p_exp is null or abs(p_iat - nowe) > 60 or p_exp - p_iat < 60 or p_exp - p_iat > 3600 then return jsonb_build_object('ok', false, 'error', 'wimse_token_time'); end if;
  perform set_config('anexo.e286_door', 'on', true);
  perform pg_advisory_xact_lock(hashtextextended('wimse_wits286:' || wl, 0));
  perform public.wimse_witness_sync286();
  perform set_config('anexo.e286_door', 'on', true);
  if not public.wimse_nonce_claim286(wl, p_nonce_hash, 'wit_request', clock_timestamp() + interval '5 minutes') then
    perform set_config('anexo.e286_door', '', true);
    return jsonb_build_object('ok', false, 'error', 'wimse_replay');
  end if;
  select count(*)::integer into recent from public.wimse_wits286 x where x.workload = wl and x.issued_at > clock_timestamp() - interval '1 hour';
  if recent >= 60 then perform set_config('anexo.e286_door', '', true); return jsonb_build_object('ok', false, 'error', 'too_many'); end if;
  select * into k from public.wimse_keys286 x where x.workload = wl and x.superseded_at is null;
  if found and k.ed_pub = p_ed_pub and k.pq_pub = p_pq_pub then
    kid := k.id;
  else
    if exists (select 1 from public.wimse_keys286 x where x.ed_pub = p_ed_pub) then
      perform set_config('anexo.e286_door', '', true);
      return jsonb_build_object('ok', false, 'error', 'key_reused');
    end if;
    if found then update public.wimse_keys286 set superseded_at = clock_timestamp() where id = k.id; rotated := true; end if;
    insert into public.wimse_keys286 (workload, ed_pub, pq_pub, pq_sha256, pq_sha512, key_fp)
    values (wl, p_ed_pub, p_pq_pub, encode(sha256(decode(p_pq_pub, 'hex')), 'hex'), encode(sha512(decode(p_pq_pub, 'hex')), 'hex'),
            encode(sha256(decode(p_ed_pub || p_pq_pub, 'hex')), 'hex'))
    returning id into kid;
    perform public.org_ledger_append225(case when rotated then 'wimse.key_rotated' else 'wimse.key_first' end, wl,
      jsonb_build_object('key_fp', (select key_fp from public.wimse_keys286 where id = kid), 'witness', w));
  end if;
  insert into public.wimse_wits286 (jti, workload, key_id, iat, exp, wit_sha256, wit_sha512) values (p_jti, wl, kid, p_iat, p_exp, p_wit_sha256, p_wit_sha512);
  perform set_config('anexo.e286_door', '', true);
  return jsonb_build_object('ok', true, 'workload', wl, 'key_id', kid, 'pq_sha256', (select pq_sha256 from public.wimse_keys286 where id = kid), 'rotated', rotated);
exception when unique_violation then
  perform set_config('anexo.e286_door', '', true);
  return jsonb_build_object('ok', false, 'error', 'wimse_replay');
end;
$$
$s0057$;
  execute $s0058$-- 6d) what the receiver needs for one WIT (by its jti): the workload, its keys, the times and whether it was withdrawn
create or replace function public.wimse_wit_lookup286(p_jti text) returns jsonb
language sql stable security definer set search_path = public, pg_catalog as $$
  select coalesce((select jsonb_build_object('ok', true, 'workload', t.workload, 'witness', w.witness, 'kind', w.kind, 'ed_pub', k.ed_pub, 'pq_pub', k.pq_pub,
                                            'pq_sha256', k.pq_sha256, 'iat', t.iat, 'exp', t.exp, 'wit_sha256', t.wit_sha256,
                                            'revoked', exists (select 1 from public.wimse_revoked286 r where r.jti = t.jti),
                                            'retired', w.retired_at is not null or exists (select 1 from public.org_witnesses224 o where o.witness = w.witness and o.retired_at is not null),
                                            'key_superseded', k.superseded_at is not null)
                     from public.wimse_wits286 t join public.wimse_keys286 k on k.id = t.key_id join public.wimse_workloads286 w on w.workload = t.workload
                    where t.jti = p_jti), jsonb_build_object('ok', false, 'error', 'wimse_revoked'));
$$
$s0058$;
  execute $s0059$-- 6e) must this workload prove itself with WIMSE at this door now? (an unknown door is closed)
create or replace function public.wimse_required286(p_workload text, p_door text) returns boolean
language sql stable security definer set search_path = public, pg_catalog as $$
  select case d.mode
           when 'enforce' then true
           when 'ratchet' then coalesce((select w.enforce_since is not null from public.wimse_workloads286 w where w.workload = p_workload), false)
           else false end
    from (select coalesce((select x.mode from public.wimse_doors286 x where x.door = p_door), 'enforce') as mode) d;
$$
$s0059$;
  execute $s0060$-- 6f) one proof at a door: the chained line, and the ratchet on the first WIMSE success at a ratchet door
create or replace function public.wimse_prove286(p_workload text, p_door text, p_outcome text, p_by text, p_ms integer) returns jsonb
language plpgsql security definer set search_path = public, pg_catalog as $$
declare last_row public.wimse_proofs286; sq bigint; ts timestamptz := clock_timestamp(); wl public.wimse_workloads286; dm text; moved boolean := false; by_way text := coalesce(p_by, 'none');
        outc text := coalesce(p_outcome, 'wimse_unavailable');
begin
  if not public.wimse_workload_ok286(p_workload) then return jsonb_build_object('ok', false, 'error', 'wimse_workload'); end if;
  if not exists (select 1 from public.wimse_outcomes286 o where o.code = outc) then outc := 'wimse_unavailable'; end if;
  if outc <> 'ok' then by_way := 'none'; elsif by_way not in ('wimse', 'token') then return jsonb_build_object('ok', false, 'error', 'bad_way'); end if;
  if p_door is null or not exists (select 1 from public.wimse_doors286 x where x.door = p_door) then return jsonb_build_object('ok', false, 'error', 'bad_door'); end if;
  perform set_config('anexo.e286_door', 'on', true);
  if p_workload like 'wimse://anexomail.com/witness-%' then perform public.wimse_witness_sync286(); perform set_config('anexo.e286_door', 'on', true); end if;
  perform pg_advisory_xact_lock(hashtextextended('wimse_proofs286', 0));
  -- AUDIT 28 Dec (race): the old token after the move is refused HERE too, under the lock, so a login that read "not moved" a moment before the move can never be recorded as ok
  if outc = 'ok' and by_way = 'token' and (exists (select 1 from public.wimse_workloads286 w where w.workload = p_workload and w.enforce_since is not null)
       or exists (select 1 from public.wimse_doors286 d where d.door = p_door and d.mode = 'enforce')) then
    raise exception 'E286: % moved to WIMSE; the old token can never open a door for it again', p_workload using errcode = '42501';
  end if;
  -- AUDIT 28 Dec (growth): one ok line per program, door and way per window; the first one is always written
  if outc = 'ok' and exists (select 1 from public.wimse_proofs286 x, public.wimse_doors286 d where d.door = p_door and d.coalesce_seconds > 0 and x.workload = p_workload and x.door = p_door
                              and x.outcome = 'ok' and x.by_way = (case when p_by in ('wimse', 'token') then p_by else 'none' end) and x.created_at > ts - make_interval(secs => d.coalesce_seconds)) then
    perform set_config('anexo.e286_door', '', true);
    return jsonb_build_object('ok', true, 'coalesced', true, 'moved', false, 'enforced', public.wimse_required286(p_workload, p_door));
  end if;
  if outc <> 'ok' and (select count(*) from public.wimse_proofs286 x where x.workload = p_workload and x.outcome <> 'ok' and x.created_at > ts - interval '1 minute') >= 60 then
    perform set_config('anexo.e286_door', '', true);
    return jsonb_build_object('ok', true, 'capped', true, 'moved', false, 'enforced', public.wimse_required286(p_workload, p_door));
  end if;
  select * into last_row from public.wimse_proofs286 x order by x.seq desc limit 1;
  sq := coalesce(last_row.seq, 0) + 1;
  insert into public.wimse_proofs286 (seq, workload, door, outcome, by_way, ms, prev_hash, hash, prev_hash512, hash512, created_at)
  values (sq, p_workload, p_door, outc, by_way, greatest(0, least(coalesce(p_ms, 0), 600000)), last_row.hash,
          encode(sha256(convert_to(public.wimse_proof_text286(last_row.hash, sq, p_workload, p_door, outc, by_way, greatest(0, least(coalesce(p_ms, 0), 600000)), ts), 'UTF8')), 'hex'),
          last_row.hash512,
          encode(sha512(convert_to(public.wimse_proof_text286(last_row.hash512, sq, p_workload, p_door, outc, by_way, greatest(0, least(coalesce(p_ms, 0), 600000)), ts), 'UTF8')), 'hex'), ts);
  select x.mode into dm from public.wimse_doors286 x where x.door = p_door;
  if outc = 'ok' and by_way = 'wimse' and dm = 'ratchet' then
    select * into wl from public.wimse_workloads286 w where w.workload = p_workload for update;
    if found and wl.enforce_since is null
       and exists (select 1 from public.wimse_doors286 d,
                     lateral (select count(*) as n, min(x.created_at) as first_at from public.wimse_proofs286 x
                               where x.workload = p_workload and x.outcome = 'ok' and x.by_way = 'wimse') q
                    where d.door = p_door and q.n >= d.move_proofs and q.first_at <= ts - make_interval(secs => d.move_seconds)) then
      update public.wimse_workloads286 set enforce_since = ts, enforce_door = p_door where workload = p_workload;
      -- FINAL AUDIT 28 Dec (root): the shared token of this witness is retired in E225 at the same moment, so the secret itself stops existing as a
      -- credential (org_witness_authenticate225 answers "denied" for it from now on); nothing is left to steal or to fall back to
      if wl.witness is not null and to_regclass('public.org_witness_tokens225') is not null then
        update public.org_witness_tokens225 set retired_at = ts where witness = wl.witness and retired_at is null;
      end if;
      perform public.org_ledger_append225('wimse.enforced', p_workload, jsonb_build_object('door', p_door, 'proof_seq', sq, 'old_token_retired', true));
      moved := true;
    end if;
  end if;
  perform set_config('anexo.e286_door', '', true);
  return jsonb_build_object('ok', true, 'seq', sq, 'moved', moved, 'enforced', public.wimse_required286(p_workload, p_door));
end;
$$
$s0060$;
  execute $s0061$-- 6g) withdraw one WIT (dry run first by default)
create or replace function public.wimse_revoke286(p_jti text, p_reason text, p_dry_run boolean default true) returns jsonb
language plpgsql security definer set search_path = public, pg_catalog as $$
declare t public.wimse_wits286;
begin
  select * into t from public.wimse_wits286 x where x.jti = p_jti;
  if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if exists (select 1 from public.wimse_revoked286 r where r.jti = p_jti) then return jsonb_build_object('ok', true, 'already', true); end if;
  if p_reason is null or length(btrim(p_reason)) < 3 then return jsonb_build_object('ok', false, 'error', 'reason_needed'); end if;
  if coalesce(p_dry_run, true) then return jsonb_build_object('ok', true, 'dry_run', true, 'workload', t.workload); end if;
  perform set_config('anexo.e286_door', 'on', true);
  insert into public.wimse_revoked286 (jti, reason) values (p_jti, left(btrim(p_reason), 200));
  perform public.org_ledger_append225('wimse.revoked', t.workload, jsonb_build_object('wit_sha256', t.wit_sha256, 'reason', left(btrim(p_reason), 200)));
  perform set_config('anexo.e286_door', '', true);
  return jsonb_build_object('ok', true, 'revoked', true, 'workload', t.workload);
end;
$$
$s0061$;
  execute $s0062$-- 6h) a door policy may only climb (dry run first, an E225 line for every real change)
create or replace function public.wimse_door_set286(p_door text, p_mode text, p_reason text, p_dry_run boolean default true) returns jsonb
language plpgsql security definer set search_path = public, pg_catalog as $$
declare d public.wimse_doors286;
begin
  select * into d from public.wimse_doors286 x where x.door = p_door;
  if not found then return jsonb_build_object('ok', false, 'error', 'unknown_door'); end if;
  if public.wimse_mode_rank286(p_mode) is null then return jsonb_build_object('ok', false, 'error', 'bad_mode'); end if;
  if public.wimse_mode_rank286(p_mode) < public.wimse_mode_rank286(d.mode) then return jsonb_build_object('ok', false, 'error', 'only_climbs', 'now', d.mode); end if;
  if p_mode = d.mode then return jsonb_build_object('ok', true, 'same', true); end if;
  if p_reason is null or length(btrim(p_reason)) < 3 then return jsonb_build_object('ok', false, 'error', 'reason_needed'); end if;
  if coalesce(p_dry_run, true) then return jsonb_build_object('ok', true, 'dry_run', true, 'from', d.mode, 'to', p_mode); end if;
  perform set_config('anexo.e286_door', 'on', true);
  update public.wimse_doors286 set mode = p_mode, floor_mode = p_mode, reason = left(btrim(p_reason), 400), updated_at = clock_timestamp() where door = p_door;
  perform public.org_ledger_append225('wimse.door_set', p_door, jsonb_build_object('from', d.mode, 'to', p_mode));
  perform set_config('anexo.e286_door', '', true);
  return jsonb_build_object('ok', true, 'from', d.mode, 'to', p_mode);
end;
$$
$s0062$;
  execute $s0063$-- 6i) the sweep of expired nonces (dry run by default)
create or replace function public.wimse_sweep286(p_dry_run boolean default true) returns jsonb
language plpgsql security definer set search_path = public, pg_catalog as $$
declare n integer;
begin
  select count(*)::integer into n from public.wimse_nonces286 x where x.expires_at < clock_timestamp();
  if coalesce(p_dry_run, true) or n = 0 then return jsonb_build_object('ok', true, 'dry_run', coalesce(p_dry_run, true), 'expired', n); end if;
  perform set_config('anexo.e286_sweep', 'on', true);
  delete from public.wimse_nonces286 x where x.expires_at < clock_timestamp();
  perform set_config('anexo.e286_sweep', '', true);
  return jsonb_build_object('ok', true, 'removed', n);
end;
$$
$s0063$;
  execute $s0064$-- 7) READERS --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7a) the proof ledger verifies line by line in both hash families
create or replace function public.wimse_verify286(p_last integer default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_catalog as $$
declare r public.wimse_proofs286; prev text := null; prev5 text := null; n integer := 0; lastseq bigint := 0; bad text := null; from_seq bigint := 1;
begin
  -- p_last = only the newest lines (linked to the line before them), so the every-minute checks stay fast when the record is long; null = every line
  if p_last is not null and p_last > 0 then
    select greatest(1, coalesce(max(x.seq), 0) - p_last + 1) into from_seq from public.wimse_proofs286 x;
    if from_seq > 1 then select x.hash, x.hash512, x.seq into prev, prev5, lastseq from public.wimse_proofs286 x where x.seq = from_seq - 1; end if;
  end if;
  for r in select * from public.wimse_proofs286 x where x.seq >= from_seq order by x.seq loop
    n := n + 1;
    if r.seq <> lastseq + 1 then bad := 'a line is missing before ' || r.seq; exit; end if;
    if r.prev_hash is distinct from prev or r.prev_hash512 is distinct from prev5 then bad := 'link broken at ' || r.seq; exit; end if;
    if r.hash <> encode(sha256(convert_to(public.wimse_proof_text286(r.prev_hash, r.seq, r.workload, r.door, r.outcome, r.by_way, r.ms, r.created_at), 'UTF8')), 'hex') then bad := 'SHA-256 wrong at ' || r.seq; exit; end if;
    if r.hash512 <> encode(sha512(convert_to(public.wimse_proof_text286(r.prev_hash512, r.seq, r.workload, r.door, r.outcome, r.by_way, r.ms, r.created_at), 'UTF8')), 'hex') then bad := 'SHA-512 wrong at ' || r.seq; exit; end if;
    prev := r.hash; prev5 := r.hash512; lastseq := r.seq;
  end loop;
  return jsonb_build_object('ok', bad is null, 'lines', n, 'from', from_seq, 'head', prev, 'head512', prev5, 'problem', bad);
end;
$$
$s0064$;
  execute $s0065$-- 7b) numbers for the Hub (no key, no token, no address)
create or replace function public.wimse_census286() returns jsonb
language sql stable security definer set search_path = public, pg_catalog as $$
  select jsonb_build_object(
    'workloads', (select count(*) from public.wimse_workloads286 where retired_at is null),
    'moved_to_wimse', (select count(*) from public.wimse_workloads286 where enforce_since is not null and retired_at is null),
    'still_on_old_token', (select count(*) from public.wimse_workloads286 w where w.kind = 'witness' and w.enforce_since is null and w.retired_at is null),
    'active_keys', (select count(*) from public.wimse_keys286 where superseded_at is null),
    'identities_24h', (select count(*) from public.wimse_wits286 where issued_at > clock_timestamp() - interval '24 hours'),
    'withdrawn', (select count(*) from public.wimse_revoked286),
    'proofs_24h', (select count(*) from public.wimse_proofs286 where created_at > clock_timestamp() - interval '24 hours'),
    'refused_24h', (select count(*) from public.wimse_proofs286 where outcome <> 'ok' and created_at > clock_timestamp() - interval '24 hours'),
    'by_wimse_24h', (select count(*) from public.wimse_proofs286 where by_way = 'wimse' and created_at > clock_timestamp() - interval '24 hours'),
    'by_token_24h', (select count(*) from public.wimse_proofs286 where by_way = 'token' and created_at > clock_timestamp() - interval '24 hours'),
    'refusals', coalesce((select jsonb_object_agg(outcome, n) from (select outcome, count(*) as n from public.wimse_proofs286 where outcome <> 'ok' and created_at > clock_timestamp() - interval '24 hours' group by outcome) q), '{}'::jsonb),
    'doors', coalesce((select jsonb_object_agg(mode, n) from (select mode, count(*) as n from public.wimse_doors286 group by mode) q), '{}'::jsonb),
    'ledger_ok', (public.wimse_verify286(5000) ->> 'ok')::boolean);
$$
$s0065$;
  execute $s0066$-- 7c) the footer measure: the doors where a program can still get in without WIMSE (an observe door, or a ratchet door a witness has not moved on yet), named honestly
create or replace function public.wimse_footer286() returns jsonb
language sql stable security definer set search_path = public, pg_catalog as $$
  with open_doors as (
    select d.door, d.mode, d.reason from public.wimse_doors286 d where d.mode = 'observe'
    union all
    select d.door, d.mode, 'witness ' || w.witness || ' has not proven itself with WIMSE yet' from public.wimse_doors286 d
      join public.wimse_workloads286 w on w.kind = d.caller_kind and w.enforce_since is null and w.retired_at is null where d.mode = 'ratchet')
  select jsonb_build_object('open', (select count(distinct door) from open_doors), 'doors', coalesce((select jsonb_agg(jsonb_build_object('door', door, 'mode', mode, 'why', reason) order by door) from open_doors), '[]'::jsonb));
$$
$s0066$;
  execute $s0067$-- 7d) as-of: who had moved to WIMSE at a past moment and which key was active then (bitemporal look back)
create or replace function public.wimse_as_of286(p_at timestamptz) returns jsonb
language sql stable security definer set search_path = public, pg_catalog as $$
  select coalesce(jsonb_agg(jsonb_build_object('workload', w.workload, 'kind', w.kind,
           'existed', w.created_at <= p_at,
           'moved', w.enforce_since is not null and w.enforce_since <= p_at,
           'key_fp', (select k.key_fp from public.wimse_keys286 k where k.workload = w.workload and k.created_at <= p_at and (k.superseded_at is null or k.superseded_at > p_at) order by k.id desc limit 1))
         order by w.workload), '[]'::jsonb)
    from public.wimse_workloads286 w;
$$
$s0067$;
  execute $s0068$-- 7g) AUTO AUDIT (his 28 Dec 2026 00:31 word: "JAHAN PE AUDIT KI ZARUART HAI GATES KO BOLO AUTO AUDIT KERO"; CSA 2026: identity programs fail quietly, so every quiet failure is
-- named): read only, worked out at every ask, never stored. Levels: critical, high, watch.
create or replace function public.wimse_health286(p_now timestamptz default null) returns table (level text, finding text, workload text, detail text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_now timestamptz := coalesce(p_now, clock_timestamp());
begin
  -- a program that moved and then fell silent
  return query
    select 'high'::text, 'a proven program has been silent for over 15 minutes'::text, w.workload, 'last proof ' || coalesce(to_char(max(p.created_at) at time zone 'UTC', 'YYYY-MM-DD HH24:MI'), 'never')
      from public.wimse_workloads286 w left join public.wimse_proofs286 p on p.workload = w.workload and p.outcome = 'ok'
     where w.enforce_since is not null and w.retired_at is null
     group by w.workload having coalesce(max(p.created_at), '-infinity') < v_now - interval '15 minutes';
  -- a program whose identity ran out and was not renewed
  return query
    select 'high'::text, 'the identity ran out and was not renewed'::text, w.workload, 'last identity ended ' || to_char(to_timestamp(max(t.exp)) at time zone 'UTC', 'YYYY-MM-DD HH24:MI')
      from public.wimse_workloads286 w join public.wimse_wits286 t on t.workload = w.workload
     where w.retired_at is null group by w.workload having max(t.exp) < extract(epoch from v_now)::bigint - 600;
  -- a key that should have been changed long ago
  return query
    select 'watch'::text, 'the program key is older than 180 days'::text, k.workload, 'made ' || to_char(k.created_at at time zone 'UTC', 'YYYY-MM-DD')
      from public.wimse_keys286 k join public.wimse_workloads286 w on w.workload = k.workload
     where k.superseded_at is null and w.retired_at is null and k.created_at < v_now - interval '180 days';
  -- a burst of refusals
  return query
    select 'critical'::text, 'many refused requests from one program in the last hour'::text, p.workload, count(*)::text || ' refused'
      from public.wimse_proofs286 p where p.outcome <> 'ok' and p.created_at > v_now - interval '1 hour' group by p.workload having count(*) >= 20;
  -- replays and old-way attempts after the move are never normal
  return query
    select 'critical'::text, case p.outcome when 'wimse_replay' then 'the same request was sent twice' else 'the old way was tried after the move' end, p.workload, count(*)::text || ' times in 24 hours'
      from public.wimse_proofs286 p where p.outcome in ('wimse_replay', 'wimse_required') and p.created_at > v_now - interval '24 hours' group by p.workload, p.outcome;
  -- a witness that still comes with the old token a day after its workload was made
  return query
    select 'watch'::text, 'a witness still uses the old token'::text, w.workload, 'registered ' || to_char(w.created_at at time zone 'UTC', 'YYYY-MM-DD')
      from public.wimse_workloads286 w where w.kind = 'witness' and w.enforce_since is null and w.retired_at is null and w.created_at < v_now - interval '24 hours';
  -- the retired shared token was tried after the move (E225 counts it; the token door refuses before this file's own line is written)
  if to_regclass('public.org_witness_auth_fail225') is not null then
    return query
      select 'critical'::text, 'the retired shared token or a wrong one was tried after the move'::text, w.workload, sum(f.n)::text || ' times in 24 hours'
        from public.wimse_workloads286 w join public.org_witness_auth_fail225 f on f.witness = w.witness
       where w.enforce_since is not null and f.bucket >= date_trunc('minute', w.enforce_since) and f.bucket > v_now - interval '24 hours' group by w.workload;
  end if;
  -- the walls and the two ledgers
  return query select 'critical'::text, 'a wall or a record is not whole'::text, ''::text, d.item from public.wimse_drift286() d;
end;
$$
$s0068$;
  execute $s0069$-- 7e) WALLS only (structure): this is what the DDL guard reads, so a fact in the data (a retired witness) never blocks unrelated statements
create or replace function public.wimse_walls286() returns table (item text)
language plpgsql stable security definer set search_path = public, pg_catalog as $$
declare t text; tg text;
begin
  foreach t in array array['wimse_outcomes286', 'wimse_doors286', 'wimse_workloads286', 'wimse_keys286', 'wimse_wits286', 'wimse_revoked286', 'wimse_nonces286', 'wimse_proofs286'] loop
    if to_regclass('public.' || t) is null then item := 'table missing: ' || t; return next; continue; end if;
    if not exists (select 1 from pg_class c where c.oid = ('public.' || t)::regclass and c.relrowsecurity and c.relforcerowsecurity) then item := 'row security not forced: ' || t; return next; end if;
    if exists (select 1 from information_schema.role_table_grants g where g.table_schema = 'public' and g.table_name = t and g.grantee in ('anon', 'authenticated', 'service_role', 'PUBLIC')) then
      item := 'a client role has a right on ' || t; return next;
    end if;
    if exists (select 1 from pg_roles where rolname = 'anon') and not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and not p.polpermissive) then
      item := 'the restrictive deny is missing on ' || t; return next;
    end if;
  end loop;
  foreach tg in array array['wimse_wits286_frozen', 'wimse_revoked286_frozen', 'wimse_proofs286_frozen', 'wimse_proofs286_check', 'wimse_workloads286_guard', 'wimse_keys286_guard',
                            'wimse_nonces286_guard', 'wimse_doors286_climb', 'wimse_doors286_door', 'wimse_workloads286_door', 'wimse_keys286_door', 'wimse_outcomes286_door', 'wimse_proofs286_notrunc'] loop
    if not exists (select 1 from pg_trigger x where x.tgname = tg and x.tgenabled = 'A') then item := 'wall not ENABLE ALWAYS: ' || tg; return next; end if;
  end loop;
  if exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace cross join pg_roles r
              where n.nspname = 'public' and p.proname ~ '^wimse_.*286$' and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'execute')) then
    item := 'a client role may run a WIMSE function'; return next;
  end if;
  if exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace cross join pg_roles r
              where n.nspname = 'public' and p.proname in ('wimse_door_set286', 'wimse_revoke286') and r.rolname = 'service_role' and has_function_privilege(r.oid, p.oid, 'execute')) then
    item := 'the engine may change a door or withdraw an identity'; return next;
  end if;
  if exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^wimse_.*286$' and p.prosecdef
              and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then
    item := 'a door has no pinned search_path'; return next;
  end if;
  begin
    if exists (select 1 from pg_event_trigger e where e.evtname in ('wimse_ddl286', 'wimse_ddl286_drop') and e.evtenabled <> 'A') then item := 'the DDL guard is not ENABLE ALWAYS'; return next; end if;
  exception when insufficient_privilege then null;
  end;
end;
$$
$s0069$;
  execute $s0070$-- 7e2) drift census: the walls plus the facts in the data
create or replace function public.wimse_drift286() returns table (item text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  return query select w.item from public.wimse_walls286() w;
  if exists (select 1 from public.wimse_doors286 d where public.wimse_mode_rank286(d.mode) < public.wimse_mode_rank286(d.floor_mode)) then item := 'a door is below its floor'; return next; end if;
  if exists (select 1 from public.wimse_doors286 d where d.door in ('org.witness.feed', 'org.witness.cosign', 'attvault.witness.feed', 'attvault.witness.cosign', 'wkd.witness.feed', 'wkd.witness.cosign')
              and public.wimse_mode_rank286(d.mode) < 2) then item := 'a witness door went below ratchet'; return next; end if;
  if exists (select 1 from public.wimse_doors286 d where d.door = 'wimse.wit' and d.mode <> 'enforce') then item := 'the identity door is not enforced'; return next; end if;
  if (select count(*) from public.wimse_outcomes286) <> 28 then item := 'the outcome list is not the 28 closed words'; return next; end if;
  if exists (select 1 from public.wimse_proofs286 p join public.wimse_workloads286 w on w.workload = p.workload
              where p.by_way = 'token' and p.outcome = 'ok' and w.enforce_since is not null and p.created_at > w.enforce_since) then
    item := 'an ok-by-token line after the move exists'; return next;
  end if;
  if (public.wimse_verify286(5000) ->> 'ok')::boolean is not true then item := 'the proof ledger does not verify'; return next; end if;
  if exists (select 1 from public.wimse_wits286 t join public.wimse_keys286 k on k.id = t.key_id where k.workload <> t.workload) then item := 'an identity points at the key of another program'; return next; end if;
  if to_regclass('public.org_witness_tokens225') is not null and exists (select 1 from public.wimse_workloads286 w join public.org_witness_tokens225 t on t.witness = w.witness
              where w.enforce_since is not null and t.retired_at is null) then
    item := 'a witness that moved to WIMSE still has a live shared token'; return next;
  end if;
  if exists (select 1 from public.wimse_workloads286 w join public.org_witnesses224 x on x.witness = w.witness where x.retired_at is not null and w.retired_at is null) then
    item := 'a retired witness still has a live workload'; return next;
  end if;
end;
$$
$s0070$;
  execute $s0071$-- 7f) self-audit: this file, E225 and E224 together
create or replace function public.wimse_audit286() returns jsonb
language sql stable security definer set search_path = public, pg_catalog as $$
  select jsonb_build_object(
    'ok', (select count(*) = 0 from public.wimse_drift286()) and (public.wimse_verify286() ->> 'ok')::boolean and (public.org_ledger_verify225() ->> 'ok')::boolean,
    'drift', coalesce((select jsonb_agg(item) from public.wimse_drift286()), '[]'::jsonb),
    'proofs', public.wimse_verify286(),
    'ledger225_ok', (public.org_ledger_verify225() ->> 'ok')::boolean,
    'witnesses_active', (select count(*) from public.org_witnesses224 where retired_at is null),
    'witness_workloads', (select count(*) from public.wimse_workloads286 where kind = 'witness' and retired_at is null),
    'install_line', exists (select 1 from public.org_system_ledger225 l where l.kind = 'wimse.install'));
$$
$s0071$;
  execute $s0072$-- 8) DDL GUARD ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.wimse_guard286() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare v text; o record;
begin
  if coalesce(current_setting('anexo.e286_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for o in select * from pg_event_trigger_dropped_objects() loop
      if o.object_identity ~ 'wimse_[a-z_0-9]*286' then
        raise exception 'E286 guard: % is part of the WIMSE mesh and is never dropped', o.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.wimse_proofs286') is null then return; end if;
  select string_agg(d.item, '; ') into v from public.wimse_walls286() d where d.item not like 'the DDL guard%';
  if v is not null then raise exception 'E286 guard: this statement would open a wall of the WIMSE mesh (%); it is refused', v using errcode = '42501'; end if;
end
$f$
$s0072$;
  execute $s0073$do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'wimse_ddl286') then
      create event trigger wimse_ddl286 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER', 'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION')
        execute function public.wimse_guard286();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'wimse_ddl286_drop') then
      create event trigger wimse_ddl286_drop on sql_drop execute function public.wimse_guard286();
    end if;
    alter event trigger wimse_ddl286 enable always;
    alter event trigger wimse_ddl286_drop enable always;
  exception when insufficient_privilege then
    raise notice 'E286: the database owner may not make event triggers here; the walls above stand without the DDL guard';
  end;
end
$et$
$s0073$;
  execute $s0074$-- 9) RIGHTS (after the last function; through the catalog race helper) ---------------------------------------------------------------------------------------------------------------------
do $acl$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^wimse_.*286$' loop
    perform pg_temp.e286_ddl(format('revoke all on function %s from public', f));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e286_ddl(format('revoke all on function %s from anon, authenticated', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e286_ddl(format('revoke all on function %s from service_role', f)); end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace
              where n.nspname = 'public' and p.proname in ('wimse_witness_sync286', 'wimse_nonce_claim286', 'wimse_wit_issue286', 'wimse_wit_lookup286', 'wimse_required286',
                                                          'wimse_prove286', 'wimse_census286', 'wimse_footer286', 'wimse_as_of286', 'wimse_verify286', 'wimse_audit286', 'wimse_sweep286', 'wimse_drift286', 'wimse_health286') loop
      perform pg_temp.e286_ddl(format('grant execute on function %s to service_role', f));
    end loop;
  end if;
end
$acl$
$s0074$;
  execute $s0075$-- 10b) HIS 28 Dec 2026 01:43 WORD ("MAINAY BOLA THA MERI HAAN HAI YEH BHI JODO ABHI KE ABHI"): the checkout door climbs observe -> enforce on a database
-- that installed the first version of this file; a door only climbs, so a second run changes nothing
do $climb$
begin
  if exists (select 1 from public.wimse_doors286 where door = 'checkout.intent' and mode <> 'enforce') then
    perform public.wimse_door_set286('checkout.intent', 'enforce', 'his 28 Dec 2026 01:43 word: the checkout call joins the mesh and is refused without the engine proof', false);
  end if;
end
$climb$
$s0075$;
  execute $s0076$-- 10) SELFTEST (rolled back: SQLSTATE P0E86) ------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e286_ok(c boolean, what text) returns void language plpgsql as $f$
begin if c is not true then raise exception 'E286 selftest failed: %', what; end if; end $f$
$s0076$;
  execute $s0077$do $st$
declare i integer; j jsonb; r text; refused boolean; data_ok boolean := true; a text; b text; e boolean; t boolean; ed1 text; pq1 text; ed2 text; pq2 text; wl text; n0 text; jti1 text; jti2 text;
        nowe bigint := extract(epoch from clock_timestamp())::bigint; facts integer := 0; refusals integer := 0;
begin
  begin
    -- pure rules
    perform pg_temp.e286_ok(public.wimse_workload_ok286('wimse://anexomail.com/awam-engine'), 'engine id'); facts := facts + 1;
    perform pg_temp.e286_ok(not public.wimse_workload_ok286('wimse://evil.com/x'), 'foreign domain'); facts := facts + 1;
    perform pg_temp.e286_ok(not public.wimse_workload_ok286('wimse://anexomail.com/a/../b'), 'dot segment'); facts := facts + 1;
    perform pg_temp.e286_ok(not public.wimse_workload_ok286('wimse://anexomail.com/a?x=1'), 'query'); facts := facts + 1;
    perform pg_temp.e286_ok(not public.wimse_workload_ok286('wimse://anexomail.com:443/a'), 'port'); facts := facts + 1;
    perform pg_temp.e286_ok(public.wimse_witness_workload286('w-a.anexomail.com') = 'wimse://anexomail.com/witness-w-a-anexomail-com', 'witness id equals the Rust rule'); facts := facts + 1;
    perform pg_temp.e286_ok(public.wimse_witness_workload286('Bad Name') is null, 'bad witness name'); facts := facts + 1;
    perform pg_temp.e286_ok(public.wimse_nonce_ok286('n0123456789abcdefghijk') and not public.wimse_nonce_ok286('short'), 'nonce of 96 bits or more'); facts := facts + 1;
    -- PROPERTY: the ladder, every pair (a door only climbs), and the decision table
    foreach a in array array['observe', 'ratchet', 'enforce'] loop
      foreach b in array array['observe', 'ratchet', 'enforce'] loop
        perform pg_temp.e286_ok((public.wimse_mode_rank286(b) >= public.wimse_mode_rank286(a)) = (a = b or (a = 'observe') or (a = 'ratchet' and b = 'enforce')), 'ladder ' || a || ' ' || b);
        facts := facts + 1;
        foreach e in array array[false, true] loop
          foreach t in array array[false, true] loop
            r := public.wimse_decide286(a, e, 'absent', t);
            perform pg_temp.e286_ok(r = case when a = 'enforce' then 'refuse' when a = 'ratchet' and e then 'refuse' when t then 'by_token' else 'refuse' end, 'decide absent ' || a);
            perform pg_temp.e286_ok(public.wimse_decide286(a, e, 'ok', t) = 'by_wimse', 'decide ok ' || a);
            perform pg_temp.e286_ok(public.wimse_decide286(a, e, 'wimse_signature', t) = 'refuse', 'a failed proof is never rescued by the token ' || a);
            facts := facts + 3;
          end loop;
        end loop;
      end loop;
    end loop;
    perform pg_temp.e286_ok((select count(*) from public.wimse_outcomes286) = 28, 'outcome list'); facts := facts + 1;
    perform pg_temp.e286_ok((select mode from public.wimse_doors286 where door = 'checkout.intent') = 'enforce', 'the checkout door is enforced by his 28 Dec 01:43 word'); facts := facts + 1;

    -- REFUSALS on the walls (the install switch is turned off for them)
    perform set_config('anexo.e286_install', '', true);
    refused := false; begin update public.wimse_doors286 set mode = 'observe' where door = 'org.witness.feed'; exception when others then refused := true; end;
    perform pg_temp.e286_ok(refused, 'a door edited by hand'); refusals := refusals + 1;
    refused := false; begin insert into public.wimse_outcomes286 values ('wimse_fake_word', 'fake'); exception when others then refused := true; end;
    perform pg_temp.e286_ok(refused, 'an outcome added by hand'); refusals := refusals + 1;
    refused := false; begin delete from public.wimse_workloads286 where kind = 'engine'; exception when others then refused := true; end;
    perform pg_temp.e286_ok(refused, 'a workload deleted'); refusals := refusals + 1;
    refused := false; begin perform public.wimse_door_set286('org.witness.feed', 'observe', 'weaker please', false); exception when others then refused := true; end;
    perform pg_temp.e286_ok(refused or (public.wimse_door_set286('org.witness.feed', 'observe', 'weaker please', false) ->> 'error') = 'only_climbs', 'a door may not climb down'); refusals := refusals + 1;
    perform pg_temp.e286_ok(public.wimse_nonce_claim286('wimse://anexomail.com/awam-engine', repeat('a', 64), 'request', clock_timestamp() + interval '1 minute'), 'first nonce'); facts := facts + 1;
    perform pg_temp.e286_ok(not public.wimse_nonce_claim286('wimse://anexomail.com/awam-engine', repeat('a', 64), 'request', clock_timestamp() + interval '1 minute'), 'a replayed nonce'); refusals := refusals + 1;
    perform pg_temp.e286_ok(not public.wimse_nonce_claim286('wimse://anexomail.com/awam-engine', repeat('b', 64), 'request', clock_timestamp() + interval '1 hour'), 'a nonce that lives too long'); refusals := refusals + 1;
    perform set_config('anexo.e286_install', 'on', true);
    insert into public.wimse_nonces286 (nonce_hash, workload, use_kind, expires_at, claimed_at) values (repeat('c', 64), 'wimse://anexomail.com/awam-engine', 'request', clock_timestamp() - interval '1 minute', clock_timestamp() - interval '3 minutes');
    perform set_config('anexo.e286_install', '', true);
    perform pg_temp.e286_ok(public.wimse_nonce_claim286('wimse://anexomail.com/awam-engine', repeat('d', 64), 'request', clock_timestamp() + interval '1 minute'), 'another nonce'); facts := facts + 1;
    perform pg_temp.e286_ok(not exists (select 1 from public.wimse_nonces286 where nonce_hash = repeat('c', 64)), 'an expired nonce is removed by the next claim'); facts := facts + 1;
    refused := false; begin delete from public.wimse_nonces286 where nonce_hash = repeat('a', 64); exception when others then refused := true; end;
    perform pg_temp.e286_ok(refused, 'a live nonce deleted'); refusals := refusals + 1;
    j := public.wimse_prove286('wimse://anexomail.com/awam-engine', 'checkout.intent', 'wimse_signature', 'wimse', 3);
    perform pg_temp.e286_ok((j ->> 'ok')::boolean and not (j ->> 'moved')::boolean, 'a refused proof is a line and moves nothing'); facts := facts + 1;
    refused := false; begin update public.wimse_proofs286 set ms = 9 where seq = (j ->> 'seq')::bigint; exception when others then refused := true; end;
    perform pg_temp.e286_ok(refused, 'a proof line changed'); refusals := refusals + 1;
    refused := false; begin set local session_replication_role = replica; delete from public.wimse_proofs286 where seq = (j ->> 'seq')::bigint; exception when insufficient_privilege then refused := true; when others then refused := true; end;
    perform pg_temp.e286_ok(refused, 'replica mode passes no wall'); refusals := refusals + 1;
    perform pg_temp.e286_ok((public.wimse_verify286() ->> 'ok')::boolean, 'the proof ledger verifies'); facts := facts + 1;
    perform pg_temp.e286_ok(public.wimse_required286('wimse://anexomail.com/awam-engine', 'no.such.door'), 'an unknown door is closed'); facts := facts + 1;
    perform pg_temp.e286_ok(public.wimse_required286('wimse://anexomail.com/awam-engine', 'wimse.wit'), 'the identity door is enforced'); facts := facts + 1;
    perform pg_temp.e286_ok(public.wimse_required286('wimse://anexomail.com/awam-engine', 'checkout.intent'), 'the checkout door asks the proof'); facts := facts + 1;

    -- DATA PART: a made-up witness, its identity, the ratchet, a rotation and a withdrawal (all rolled back)
    begin
      perform set_config('anexo.e286_install', 'on', true);
      insert into public.org_witnesses224 (witness, kind, host, key_fp, ed_pub, pq_pub)
      values ('e286-selftest.anexomail.com', 'own_server', 'e286-selftest.anexomail.com', repeat('c', 16), repeat('1', 64), repeat('2', 3904));
      perform set_config('anexo.e286_install', '', true);
    exception when others then data_ok := false; perform set_config('anexo.e286_install', '', true);
      raise notice 'E286 selftest: the live schema refused a made-up witness (%); the data part is skipped', sqlerrm;
    end;
    if data_ok then
      wl := 'wimse://anexomail.com/witness-e286-selftest-anexomail-com';
      ed1 := repeat('3', 64); pq1 := repeat('4', 3904); ed2 := repeat('5', 64); pq2 := repeat('6', 3904);
      jti1 := 'j0123456789abcdefghijk1'; jti2 := 'j0123456789abcdefghijk2';
      j := public.wimse_wit_issue286('e286-selftest.anexomail.com', repeat('1', 64), pq1, jti1, nowe, nowe + 3600, repeat('d', 64), repeat('e', 128), repeat('f', 64));
      perform pg_temp.e286_ok(j ->> 'error' = 'key_reused', 'the cosign key may not be the WIMSE key'); refusals := refusals + 1;
      j := public.wimse_wit_issue286('e286-selftest.anexomail.com', ed1, pq1, jti1, nowe, nowe + 7200, repeat('d', 64), repeat('e', 128), repeat('f', 64));
      perform pg_temp.e286_ok(j ->> 'error' = 'wimse_token_time', 'an identity that lives two hours'); refusals := refusals + 1;
      j := public.wimse_wit_issue286('e286-selftest.anexomail.com', ed1, pq1, jti1, nowe, nowe + 3600, repeat('d', 64), repeat('e', 128), repeat('f', 64));
      perform pg_temp.e286_ok((j ->> 'ok')::boolean and j ->> 'workload' = wl and j ->> 'pq_sha256' = encode(sha256(decode(pq1, 'hex')), 'hex'), 'first identity: ' || j::text); facts := facts + 1;
      j := public.wimse_wit_issue286('e286-selftest.anexomail.com', ed1, pq1, jti2, nowe, nowe + 3600, repeat('d', 64), repeat('e', 128), repeat('f', 64));
      perform pg_temp.e286_ok(j ->> 'error' = 'wimse_replay', 'the same request nonce twice'); refusals := refusals + 1;
      j := public.wimse_wit_lookup286(jti1);
      perform pg_temp.e286_ok((j ->> 'ok')::boolean and j ->> 'ed_pub' = ed1 and not (j ->> 'revoked')::boolean, 'lookup'); facts := facts + 1;
      perform pg_temp.e286_ok((public.org_witness_token_issue225('e286-selftest.anexomail.com', repeat('ab', 64)) ->> 'ok')::boolean, 'the old shared token exists before the move'); facts := facts + 1;
      -- before the move the old token still opens a ratchet door
      j := public.wimse_prove286(wl, 'org.witness.feed', 'ok', 'token', 5);
      perform pg_temp.e286_ok((j ->> 'ok')::boolean and not (j ->> 'enforced')::boolean, 'token before the move'); facts := facts + 1;
      j := public.wimse_prove286(wl, 'org.witness.feed', 'ok', 'token', 5);
      perform pg_temp.e286_ok((j ->> 'coalesced')::boolean and (select count(*) from public.wimse_proofs286 where workload = wl) = 1, 'a second ok in the window writes no second line'); facts := facts + 1;
      perform pg_temp.e286_ok((public.wimse_verify286(1) ->> 'ok')::boolean and (public.wimse_verify286(1) ->> 'lines')::integer = 1, 'the newest lines verify on their own'); facts := facts + 1;
      -- one good proof is not yet the move; a steady run of them is
      j := public.wimse_prove286(wl, 'org.witness.feed', 'ok', 'wimse', 7);
      perform pg_temp.e286_ok(not (j ->> 'moved')::boolean and not (j ->> 'enforced')::boolean, 'one proof does not close the old way'); facts := facts + 1;
      j := public.wimse_prove286(wl, 'no.such.door', 'ok', 'token', 1);
      perform pg_temp.e286_ok(j ->> 'error' = 'bad_door', 'an unknown door gets no line'); refusals := refusals + 1;
      perform set_config('anexo.e286_install', 'on', true);
      update public.wimse_doors286 set move_proofs = 2, move_seconds = 0, coalesce_seconds = 0 where door = 'org.witness.feed';
      perform set_config('anexo.e286_install', '', true);
      j := public.wimse_prove286(wl, 'org.witness.feed', 'ok', 'wimse', 7);
      perform pg_temp.e286_ok((j ->> 'moved')::boolean and (j ->> 'enforced')::boolean, 'the ratchet'); facts := facts + 1;
      perform pg_temp.e286_ok(public.wimse_required286(wl, 'org.witness.cosign'), 'every ratchet door now asks WIMSE'); facts := facts + 1;
      perform pg_temp.e286_ok((public.org_witness_authenticate225('e286-selftest.anexomail.com', repeat('ab', 64)) ->> 'ok')::boolean is not true, 'the shared token died at the move'); refusals := refusals + 1;
      perform pg_temp.e286_ok(not exists (select 1 from public.wimse_drift286()), 'no drift after the move'); facts := facts + 1;
      perform pg_temp.e286_ok(exists (select 1 from public.wimse_health286() h where h.workload = wl and h.finding like 'the retired shared token%'), 'auto audit names the retired token being tried'); facts := facts + 1;
      refused := false; begin perform public.wimse_prove286(wl, 'org.witness.cosign', 'ok', 'token', 5); exception when others then refused := true; end;
      perform pg_temp.e286_ok(refused, 'the old token after the move'); refusals := refusals + 1;
      refused := false; begin update public.wimse_workloads286 set enforce_since = null, enforce_door = null where workload = wl; exception when others then refused := true; end;
      perform pg_temp.e286_ok(refused, 'the move undone by hand'); refusals := refusals + 1;
      perform pg_temp.e286_ok((public.wimse_as_of286(clock_timestamp() - interval '1 hour') -> 0 ->> 'moved')::boolean is not true, 'as-of before the move'); facts := facts + 1;
      -- rotation: a new pair supersedes the old one, the history stays
      j := public.wimse_wit_issue286('e286-selftest.anexomail.com', ed2, pq2, jti2, nowe, nowe + 3600, repeat('d', 64), repeat('e', 128), repeat('9', 64));
      perform pg_temp.e286_ok((j ->> 'ok')::boolean and (j ->> 'rotated')::boolean, 'rotation'); facts := facts + 1;
      perform pg_temp.e286_ok((select count(*) from public.wimse_keys286 where workload = wl) = 2 and (select count(*) from public.wimse_keys286 where workload = wl and superseded_at is null) = 1, 'key history'); facts := facts + 1;
      perform pg_temp.e286_ok((public.wimse_wit_lookup286(jti1) ->> 'key_superseded')::boolean, 'the old identity names its old key'); facts := facts + 1;
      -- withdrawal
      perform pg_temp.e286_ok((public.wimse_revoke286(jti2, 'selftest withdraw', true) ->> 'dry_run')::boolean, 'dry run first'); facts := facts + 1;
      perform pg_temp.e286_ok((public.wimse_revoke286(jti2, 'selftest withdraw', false) ->> 'revoked')::boolean, 'withdraw'); facts := facts + 1;
      perform pg_temp.e286_ok((public.wimse_wit_lookup286(jti2) ->> 'revoked')::boolean, 'lookup says withdrawn'); facts := facts + 1;
      refused := false; begin delete from public.wimse_revoked286 where jti = jti2; exception when others then refused := true; end;
      perform pg_temp.e286_ok(refused, 'a withdrawal undone'); refusals := refusals + 1;
      perform pg_temp.e286_ok((public.wimse_verify286() ->> 'ok')::boolean and (public.org_ledger_verify225() ->> 'ok')::boolean, 'both ledgers verify'); facts := facts + 1;
      perform pg_temp.e286_ok(exists (select 1 from public.org_system_ledger225 where kind = 'wimse.enforced' and subject = wl), 'the move is an E225 line'); facts := facts + 1;
      perform pg_temp.e286_ok((public.wimse_census286() ->> 'moved_to_wimse')::integer >= 1, 'census'); facts := facts + 1;
      perform pg_temp.e286_ok(exists (select 1 from public.wimse_health286(clock_timestamp() + interval '2 hours') h where h.workload = wl and h.level = 'high' and h.finding like 'a proven program%'), 'auto audit names a silent program'); facts := facts + 1;
      perform pg_temp.e286_ok(exists (select 1 from public.wimse_health286(clock_timestamp() + interval '3 hours') h where h.workload = wl and h.finding like 'the identity ran out%'), 'auto audit names an identity that was not renewed'); facts := facts + 1;
      perform pg_temp.e286_ok(exists (select 1 from public.wimse_health286(clock_timestamp() + interval '200 days') h where h.workload = wl and h.finding like 'the program key is older%'), 'auto audit names an old key'); facts := facts + 1;
      perform pg_temp.e286_ok(not exists (select 1 from public.wimse_health286() h where h.workload = wl and h.finding like 'many refused%'), 'no burst before the refusals'); facts := facts + 1;
      for i in 1 .. 65 loop j := public.wimse_prove286(wl, 'org.witness.feed', 'wimse_signature', 'wimse', 1); end loop;
      perform pg_temp.e286_ok((j ->> 'capped')::boolean, 'refused lines are capped'); refusals := refusals + 1;
      perform pg_temp.e286_ok(exists (select 1 from public.wimse_health286() h where h.workload = wl and h.level = 'critical' and h.finding like 'many refused%'), 'auto audit names a burst of refusals'); facts := facts + 1;
    end if;
    perform pg_temp.e286_ok(facts >= 70 and refusals >= 10, format('enough facts (%s) and refusals (%s)', facts, refusals));
    raise notice 'E286 selftest: % facts, % refusals, data part %', facts, refusals, case when data_ok then 'run' else 'skipped' end;
    raise exception 'E286 selftest passed' using errcode = 'P0E86';
  exception when sqlstate 'P0E86' then
    raise notice 'E286 selftest passed (data part: %)', case when data_ok then 'run' else 'skipped' end;
  end;
end
$st$
$s0077$;
  execute $s0078$-- 11) REPAIR ON EVERY RUN: the witness workloads follow the witness registry; a retired witness retires its workload ------------------------------------------------------------------------
do $sync$
begin
  perform public.wimse_witness_sync286();   -- adds new witnesses and retires the workloads of retired ones
end
$sync$
$s0078$;
  execute $s0079$-- 12) INSTALL LINE on the E225 ledger (once per body hash of the doors) -------------------------------------------------------------------------------------------------------------------------
do $inst$
declare src text; h256 text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into src from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname ~ '^wimse_.*286$';
  h256 := encode(sha256(convert_to(src, 'UTF8')), 'hex');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'wimse.install' and l.payload ->> 'doors256' = h256) then
    perform public.org_ledger_append225('wimse.install', 'E286', jsonb_build_object('file', 'E286_wimse_workload_mesh.sql', 'doors256', h256, 'doors512', encode(sha512(convert_to(src, 'UTF8')), 'hex')));
  end if;
end
$inst$
$s0079$;
  execute $s0080$select set_config('anexo.e286_install', '', false)
$s0080$;
  execute $s0081$select set_config('check_function_bodies', 'on', false)
$s0081$;
end
$one_e286$;
select 'E286 installed in one statement' as result;
