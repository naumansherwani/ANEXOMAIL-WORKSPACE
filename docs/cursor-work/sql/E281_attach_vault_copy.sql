
-- E281_attach_vault_copy.sql  (25 Dec 2026, AWAM, every package; phase P7 K11.1 ATT-40, closed by ATT-44..ATT-56)
-- HIS WORD (25 Dec 2026 19:14 PKT, copied): "MERA FASILA HAI KE SUPABASE DATABASE MAIN VAULT MAIN LOCKED RAHY GA SIRF MAIN IS VAULT TAK POONCH SAKTA HOON ,
--   SUPABASE MAIN BHUT ZEDIA SECURITY HAI, SYSTEM AUTOMATIC CHALAY GA, CHABI HETZNER KE SERVER AUR STORAGE BOX MAIN RAHY GA AUR YEH SYSTEM AUTOMATIC CHALAY GA."
-- HIS HAAN (25 Dec 2026 19:45 PKT, copied parts): "YEH RAASTA PE MERI HAAN GATES KO BATAO" ... "SECUIRY ADD KERO CRPTOGRAPHY +HAMC SHA512 AUR +DBSC
--   (Device Bound Session Credentials) YEH SUPABASE MAIN SQL 1000+LINES KA BANAO" ... "HUB KO SUPABASE SE DIRECTLY CONNECTED RAKHO AUR SERVER SE AUR MIX NAHI
--   KERNA HAI AWAM KE SAATH" ... on a manual road: "IS PE MERI BIG NO HAI. MAIN FOUNDER HOON KOI MULAZIM NAHI YEH MERA KAAM NAHI. SYSTEM AUTOMATIC PE CHALAY GA".
-- WHAT IT IS: the second copy of the attachment VAULT KEY (the key that wraps every file key of the sealed attachments, E279) without any key in his hands:
--   (1) the vault key stays on the Hetzner server (root only, 0600, /etc/anexomail/attach-vault.key), the engine uses it every day;
--   (2) a SEALED copy of it sits on his Hetzner Storage Box (AES-256-GCM, key from HKDF-SHA512 over the lock key and a random salt);
--   (3) only the LOCK KEY of that sealed copy sits in Supabase Vault (vault.secrets; Supabase keeps the Vault encryption key outside the database and outside
--       every dump). The vault key itself NEVER enters this database. One place alone gives nothing: the Box holds a sealed box, the Vault a lock key without the box.
--   A dead server disk is repaired by the engine alone: the new machine enrols, waits the silent-hours rule and the hold, proves itself, reads the lock key through
--   the ONE door, fetches the box, opens it in memory, checks the key id and writes the key file again. Every step is a ledger line and the Hub sees it (AD84).
-- E-SERIES-READ: E279 (attach_seal_switch279 and attach_seal_key_copy279: the sealer stays OFF until the key copy is confirmed; this file confirms it by itself
--   when a proven copy exists, through that same door, ATT-54; attach_hex279 shape rule reused), E225 (org_ledger_append225 install line with SHA-256 AND SHA-512),
--   E269 (live-text rules, rights after the last function, client roles closed), E276 (catalog race helper of rule 6), E277 (per-domain ledger checked when written,
--   heads only through a door), E278 (evidence vault: append-only, walls ENABLE ALWAYS, replica mode guarded for a managed database), E280 (version chain row hashes
--   recomputed by the database), E239 (DBSC: a session bound to a device key, short challenge, proof of possession: the same idea here for the engine machine),
--   E91 (extensions.hmac use with a parity vector shared with Rust).
-- SCHEMA-FIRST: E279_attach_road_all_seal.sql (attach_seal_switch279 key_copy_ok, attach_seal_key_copy279(boolean,text,boolean)), E225 (org_system_ledger225,
--   org_ledger_append225(text,text,jsonb)), Supabase Vault (vault.create_secret(text,text,text), vault.decrypted_secrets(id,name,decrypted_secret), vault.secrets);
--   new tables attach_vault_policy281, attach_vault_machine281, attach_vault_challenge281, attach_vault_copy281, attach_vault_ledger281, attach_vault_alert281 only.
-- ADVANCE-RESEARCH: [K11.1 ATT-40] (1) envelope encryption with KEY COMMITMENT (AWS Encryption SDK: HKDF-SHA512 derived commitment so one ciphertext opens to
--   one key only; IETF draft-sullivan-safe-01: a commitment prefix derived from the content key because AES-GCM does not commit by itself): here HKDF-SHA512 ->
--   HMAC-SHA512 commitment over key id and box SHA-512, checked by the database before a lock key is accepted; (2) Supabase KB "Revoking privileges on Vault has no
--   effect": service_role keeps Vault rights, so the lock key leaves only through ONE security definer door that demands a device-bound proof; anon and
--   authenticated get nothing; (3) DBSC (W3C Device Bound Session Credentials) idea moved to the server: a machine secret, a one-time short challenge stored only as
--   SHA-256, an HMAC-SHA512 proof of possession; (4) RFC 5869 HKDF and RFC 2104 HMAC with SHA-512 (FIPS 180-4), done with pgcrypto hmac() in extensions.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E281.sql
-- FUTURE: E281 is never edited after install; a new rule is a new E-file. A future quantum-safe wrap of the lock key is a new copy version through the same doors.

select set_config('anexo.e281_install', 'on', false);

-- 0) ACL RACE GUARD (rule 6 of the SQL law): every rights statement runs here and is retried on "tuple concurrently updated".
create or replace function pg_temp.e281_ddl(p_sql text) returns void language plpgsql as $f$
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
$f$;

do $need$
begin
  if to_regprocedure('public.attach_seal_key_copy279(boolean,text,boolean)') is null or to_regclass('public.attach_seal_switch279') is null then
    raise exception 'E281 needs E279 first; run the SQL line, it runs them in number order';
  end if;
  if to_regprocedure('extensions.hmac(bytea,bytea,text)') is null or to_regprocedure('extensions.gen_random_bytes(integer)') is null then
    raise exception 'E281 needs pgcrypto in the extensions schema (hmac, gen_random_bytes)';
  end if;
end
$need$;

-- 1) SMALL PURE HELPERS ----------------------------------------------------------------------------------------------------------------------------------------

-- the clock: real time always; a test clock only inside this install (the selftest moves time forward to prove the hold and the silent-hours rule)
create or replace function public.attach_vault_now281() returns timestamptz language plpgsql stable set search_path = pg_catalog as $f$
begin
  if coalesce(current_setting('anexo.e281_install', true), '') = 'on' and coalesce(current_setting('anexo.e281_clock', true), '') <> '' then
    return current_setting('anexo.e281_clock')::timestamptz;
  end if;
  return now();
end
$f$;

create or replace function public.attach_vault_hex281(p text, p_len int) returns boolean language sql immutable set search_path = pg_catalog as $f$
  select p is not null and length(p) = p_len and p ~ '^[0-9a-f]+$'
$f$;

-- HMAC-SHA512 (RFC 2104) and HKDF-SHA512 (RFC 5869, one block: L = 64) on bytes
create or replace function public.attach_vault_hmac512_281(p_key bytea, p_msg bytea) returns bytea language sql immutable set search_path = pg_catalog as $f$
  select extensions.hmac(p_msg, p_key, 'sha512')
$f$;

create or replace function public.attach_vault_hkdf512_281(p_ikm bytea, p_salt bytea, p_info text) returns bytea language sql immutable set search_path = pg_catalog as $f$
  select public.attach_vault_hmac512_281(
           public.attach_vault_hmac512_281(case when p_salt is null or length(p_salt) = 0 then '\x'::bytea || decode(repeat('00', 64), 'hex') else p_salt end, p_ikm),
           convert_to(p_info, 'UTF8') || '\x01'::bytea)
$f$;

-- ATT-45: the key commitment of one sealed copy. Same text in server/rust/attvault_core.rs (shared test vector in the selftest and the Rust test).
create or replace function public.attach_vault_commit281(p_lock_hex text, p_salt_hex text, p_key_id text, p_box_sha512 text) returns text
language sql immutable set search_path = pg_catalog, public as $f$
  select encode(public.attach_vault_hmac512_281(
           public.attach_vault_hkdf512_281(decode(p_lock_hex, 'hex'), decode(p_salt_hex, 'hex'), 'anexo-vault-commit-v1'),
           convert_to('anexo-vault-commit-v1|' || p_key_id || '|' || p_box_sha512, 'UTF8')), 'hex')
$f$;

-- ATT-47: the proof of possession of one engine machine for one challenge and one purpose (the DBSC idea on the server).
create or replace function public.attach_vault_pop281(p_secret_hex text, p_machine uuid, p_purpose text, p_nonce_hex text) returns text
language sql immutable set search_path = pg_catalog, public as $f$
  select encode(public.attach_vault_hmac512_281(decode(p_secret_hex, 'hex'),
           convert_to('anexo-vault-pop-v1|' || p_purpose || '|' || p_machine::text || '|' || p_nonce_hex, 'UTF8')), 'hex')
$f$;

-- comparison without an early exit on the first differing character (no timing hint on how much of a proof was right)
create or replace function public.attach_vault_same281(a text, b text) returns boolean language plpgsql immutable set search_path = pg_catalog as $f$
declare d int := 0; i int;
begin
  if a is null or b is null or length(a) <> length(b) then return false; end if;
  for i in 1 .. length(a) loop
    d := d | (ascii(substr(a, i, 1)) # ascii(substr(b, i, 1)));
  end loop;
  return d = 0;
end
$f$;

-- 2) SUPABASE VAULT ACCESS (only these three functions touch the vault schema; all three are closed to every client role) -------------------------------------
create or replace function public.attach_vault_present281() returns boolean language sql stable set search_path = pg_catalog as $f$
  -- Supabase: vault.create_secret(new_secret text, new_name text, new_description text, new_key_id uuid) with defaults; any arity is accepted here
  select to_regclass('vault.decrypted_secrets') is not null and to_regclass('vault.secrets') is not null
     and exists (select 1 from pg_proc p where p.pronamespace = to_regnamespace('vault') and p.proname = 'create_secret')
$f$;

create or replace function public.attach_vault_secret_put281(p_name text, p_secret text) returns uuid
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare id uuid;
begin
  if not public.attach_vault_present281() then raise exception 'vault_missing' using errcode = 'P0E82'; end if;
  if p_name !~ '^anexo-attach-(lock-v[0-9]{1,4}|machine-[0-9a-f-]{36})$' then raise exception 'vault_name_refused' using errcode = 'P0E82'; end if;
  execute 'select vault.create_secret($1, $2, $3)' into id using p_secret, p_name, 'Anexomail attachment vault copy (E281). Read only through attach_vault_read281.';
  return id;
end
$f$;

create or replace function public.attach_vault_secret_get281(p_id uuid) returns text
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare v text;
begin
  if not public.attach_vault_present281() then raise exception 'vault_missing' using errcode = 'P0E82'; end if;
  execute 'select decrypted_secret from vault.decrypted_secrets where id = $1 and name like ''anexo-attach-%''' into v using p_id;
  return v;
end
$f$;

create or replace function public.attach_vault_secret_drop281(p_id uuid) returns void
language plpgsql security definer set search_path = pg_catalog, public as $f$
begin
  if not public.attach_vault_present281() then raise exception 'vault_missing' using errcode = 'P0E82'; end if;
  execute 'delete from vault.secrets where id = $1 and name like ''anexo-attach-%''' using p_id;
end
$f$;

-- 3) TABLES --------------------------------------------------------------------------------------------------------------------------------------------------------

-- ATT-52: the rules as data, one row
create table if not exists public.attach_vault_policy281 (
  id                 int primary key default 1,
  silent_hours       int not null default 6,
  hold_minutes       int not null default 30,
  check_hours        int not null default 24,
  test_days          int not null default 30,
  rotate_days        int not null default 180,
  challenge_seconds  int not null default 60,
  reads_per_day      int not null default 12,
  reason             text not null default 'E281 first rules (his 25 Dec 2026 19:45 haan)',
  changed_at         timestamptz not null default now(),
  constraint attach_vault_policy281_one   check (id = 1),
  constraint attach_vault_policy281_safe  check (silent_hours between 2 and 72 and hold_minutes between 15 and 1440 and check_hours between 1 and 48
                                                 and test_days between 7 and 90 and rotate_days between 30 and 730 and challenge_seconds between 30 and 300
                                                 and reads_per_day between 2 and 50),
  constraint attach_vault_policy281_why   check (length(btrim(reason)) between 10 and 500)
);
insert into public.attach_vault_policy281 (id) values (1) on conflict (id) do nothing;

-- ATT-47 / ATT-49: the engine machines. The machine secret is in Supabase Vault (secret_ref) and on the server; here only its SHA-512 fingerprint.
create table if not exists public.attach_vault_machine281 (
  id             uuid primary key default gen_random_uuid(),
  fp512          text not null unique,
  secret_ref     uuid not null,
  state          text not null default 'enrolled',
  enrolled_at    timestamptz not null default now(),
  active_from    timestamptz not null,
  last_proof_at  timestamptz,
  retired_at     timestamptz,
  reason         text not null,
  constraint attach_vault_machine281_state check (state in ('enrolled', 'active', 'retired', 'refused')),
  constraint attach_vault_machine281_fp    check (public.attach_vault_hex281(fp512, 128)),
  constraint attach_vault_machine281_when  check (active_from >= enrolled_at and (retired_at is null) = (state in ('enrolled', 'active'))),
  constraint attach_vault_machine281_why   check (length(btrim(reason)) between 10 and 500)
);
create unique index if not exists attach_vault_machine281_one_live on public.attach_vault_machine281 ((true)) where state in ('enrolled', 'active');

-- ATT-47: one-time challenges, kept only as SHA-256 of the nonce
create table if not exists public.attach_vault_challenge281 (
  id           bigint generated always as identity primary key,
  machine_id   uuid not null references public.attach_vault_machine281(id),
  nonce256     text not null unique,
  purpose      text not null,
  issued_at    timestamptz not null default now(),
  expires_at   timestamptz not null,
  used_at      timestamptz,
  constraint attach_vault_challenge281_purpose check (purpose in ('put', 'proven', 'recovery', 'test', 'heartbeat', 'rotate')),
  constraint attach_vault_challenge281_hash    check (public.attach_vault_hex281(nonce256, 64)),
  constraint attach_vault_challenge281_life    check (expires_at > issued_at and expires_at <= issued_at + interval '5 minutes' and (used_at is null or used_at >= issued_at))
);
create index if not exists attach_vault_challenge281_open on public.attach_vault_challenge281 (machine_id, expires_at) where used_at is null;

-- ATT-44 / ATT-46 / ATT-53: the sealed copies (versions). No key here: only where the box is, its hashes, its salt, its commitment and the Vault reference.
create table if not exists public.attach_vault_copy281 (
  version       int primary key,
  key_id        text not null,
  box_path      text not null,
  box_bytes     int not null,
  box_sha256    text not null,
  box_sha512    text not null,
  salt_hex      text not null,
  commit512     text not null,
  lock_ref      uuid,
  state         text not null default 'pending',
  made_at       timestamptz not null default now(),
  proven_at     timestamptz,
  retired_at    timestamptz,
  constraint attach_vault_copy281_state  check (state in ('pending', 'current', 'retired')),
  constraint attach_vault_copy281_shape  check (version between 1 and 9999 and public.attach_vault_hex281(key_id, 32) and public.attach_vault_hex281(box_sha256, 64)
                                                and public.attach_vault_hex281(box_sha512, 128) and public.attach_vault_hex281(salt_hex, 64)
                                                and public.attach_vault_hex281(commit512, 128) and box_bytes between 64 and 4096),
  constraint attach_vault_copy281_path   check (box_path = 'attach-vault/v' || version::text || '.box'),
  constraint attach_vault_copy281_when   check ((state = 'current') = (proven_at is not null and retired_at is null) or state <> 'current'),
  constraint attach_vault_copy281_lock   check ((state = 'retired') = (lock_ref is null) or state <> 'retired')
);
create unique index if not exists attach_vault_copy281_one_current on public.attach_vault_copy281 ((true)) where state = 'current';
create unique index if not exists attach_vault_copy281_one_pending on public.attach_vault_copy281 ((true)) where state = 'pending';

-- ATT-50: the ledger. Every line chained with SHA-256 AND SHA-512, checked by the database when written. No key, no nonce, no proof is ever written here.
create table if not exists public.attach_vault_ledger281 (
  seq          bigint primary key,
  at           timestamptz not null default now(),
  kind         text not null,
  machine_fp   text,
  version      int,
  detail       jsonb not null default '{}'::jsonb,
  prev256      text,
  prev512      text,
  row256       text not null,
  row512       text not null,
  constraint attach_vault_ledger281_kind  check (kind in ('install', 'policy.set', 'machine.enroll', 'machine.active', 'machine.retire', 'machine.refused',
                                                         'copy.put', 'copy.proven', 'copy.retire', 'read.recovery', 'read.test', 'read.refused',
                                                         'check.daily', 'test.monthly', 'alert.open', 'alert.close', 'switch.confirm')),
  constraint attach_vault_ledger281_fp    check (machine_fp is null or public.attach_vault_hex281(machine_fp, 32)),
  constraint attach_vault_ledger281_hash  check (public.attach_vault_hex281(row256, 64) and public.attach_vault_hex281(row512, 128)
                                                 and ((seq = 1) = (prev256 is null)) and ((prev256 is null) = (prev512 is null))),
  constraint attach_vault_ledger281_clean check (detail::text !~* '"(lock|lock_hex|secret|secret_hex|nonce|proof|key_hex)"')
);

-- the Hub's open notices (states and counts only; the Hub reads them through AD84 cp.attach_vault())
create table if not exists public.attach_vault_alert281 (
  id          bigint generated always as identity primary key,
  kind        text not null,
  level       text not null,
  opened_at   timestamptz not null default now(),
  closed_at   timestamptz,
  close_why   text,
  detail      jsonb not null default '{}'::jsonb,
  constraint attach_vault_alert281_kind  check (kind in ('machine.enrolled', 'machine.refused', 'vault.read', 'copy.missing', 'copy.mismatch', 'check.late',
                                                         'test.failed', 'test.late', 'rotate.due', 'reads.limit', 'vault.missing')),
  constraint attach_vault_alert281_level check (level in ('info', 'high', 'critical')),
  constraint attach_vault_alert281_close check ((closed_at is null) = (close_why is null) and (close_why is null or length(btrim(close_why)) between 10 and 500)),
  constraint attach_vault_alert281_clean check (detail::text !~* '"(lock|lock_hex|secret|secret_hex|nonce|proof|key_hex)"')
);
create index if not exists attach_vault_alert281_open on public.attach_vault_alert281 (kind) where closed_at is null;

-- 4) THE LEDGER WRITER AND ITS WALL -------------------------------------------------------------------------------------------------------------------------------
create or replace function public.attach_vault_row281(p_seq bigint, p_at timestamptz, p_kind text, p_fp text, p_version int, p_detail jsonb,
                                                     p_p256 text, p_p512 text, p_algo text) returns text
language sql immutable set search_path = pg_catalog as $f$
  select encode(case when p_algo = 'sha512' then sha512(convert_to(x, 'UTF8')) else sha256(convert_to(x, 'UTF8')) end, 'hex')
    from (select concat_ws('|', 'anexo-vault-v281', p_seq::text, to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), p_kind,
                           coalesce(p_fp, '-'), coalesce(p_version::text, '-'), p_detail::text, coalesce(p_p256, '-'), coalesce(p_p512, '-')) as x) y
$f$;

create or replace function public.attach_vault_note281(p_kind text, p_fp text, p_version int, p_detail jsonb) returns bigint
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare last public.attach_vault_ledger281; s bigint; t timestamptz := public.attach_vault_now281(); d jsonb := coalesce(p_detail, '{}'::jsonb);
begin
  perform pg_advisory_xact_lock(hashtext('anexo.attach_vault_ledger281'));
  select * into last from public.attach_vault_ledger281 order by seq desc limit 1;
  s := coalesce(last.seq, 0) + 1;
  perform set_config('anexo.e281_ledger', 'on', true);
  insert into public.attach_vault_ledger281 (seq, at, kind, machine_fp, version, detail, prev256, prev512, row256, row512)
  values (s, t, p_kind, left(p_fp, 32), p_version, d, last.row256, last.row512,
          public.attach_vault_row281(s, t, p_kind, left(p_fp, 32), p_version, d, last.row256, last.row512, 'sha256'),
          public.attach_vault_row281(s, t, p_kind, left(p_fp, 32), p_version, d, last.row256, last.row512, 'sha512'));
  perform set_config('anexo.e281_ledger', 'off', true);
  return s;
end
$f$;

create or replace function public.attach_vault_ledger_wall281() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
declare last public.attach_vault_ledger281;
begin
  if tg_op = 'TRUNCATE' then raise exception 'attach_vault_ledger281 may not be truncated (refused)' using errcode = 'P0E82'; end if;
  if tg_op <> 'INSERT' then raise exception 'attach_vault_ledger281: a line is never changed or removed (refused: %)', lower(tg_op) using errcode = 'P0E82'; end if;
  if coalesce(current_setting('anexo.e281_ledger', true), '') <> 'on' then
    raise exception 'attach_vault_ledger281: a line is written only through attach_vault_note281 (refused)' using errcode = 'P0E82';
  end if;
  select * into last from public.attach_vault_ledger281 order by seq desc limit 1;
  if new.seq <> coalesce(last.seq, 0) + 1 or new.prev256 is distinct from last.row256 or new.prev512 is distinct from last.row512 then
    raise exception 'attach_vault_ledger281: the line does not follow the last one (refused)' using errcode = 'P0E82';
  end if;
  if new.row256 <> public.attach_vault_row281(new.seq, new.at, new.kind, new.machine_fp, new.version, new.detail, new.prev256, new.prev512, 'sha256')
     or new.row512 <> public.attach_vault_row281(new.seq, new.at, new.kind, new.machine_fp, new.version, new.detail, new.prev256, new.prev512, 'sha512') then
    raise exception 'attach_vault_ledger281: the line hashes are not the database''s own (refused)' using errcode = 'P0E82';
  end if;
  return new;
end
$f$;
drop trigger if exists attach_vault_ledger281_wall on public.attach_vault_ledger281;
create trigger attach_vault_ledger281_wall before insert or update or delete on public.attach_vault_ledger281 for each row execute function public.attach_vault_ledger_wall281();
drop trigger if exists attach_vault_ledger281_truncate on public.attach_vault_ledger281;
create trigger attach_vault_ledger281_truncate before truncate on public.attach_vault_ledger281 for each statement execute function public.attach_vault_ledger_wall281();

create or replace function public.attach_vault_verify281() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r record; p256 text; p512 text; n bigint := 0; e bigint := 0;
begin
  for r in select * from public.attach_vault_ledger281 order by seq loop
    n := n + 1;
    if r.seq <> n or r.prev256 is distinct from p256 or r.prev512 is distinct from p512 then
      return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'order');
    end if;
    if r.row256 <> public.attach_vault_row281(r.seq, r.at, r.kind, r.machine_fp, r.version, r.detail, r.prev256, r.prev512, 'sha256') then
      return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha256');
    end if;
    if r.row512 <> public.attach_vault_row281(r.seq, r.at, r.kind, r.machine_fp, r.version, r.detail, r.prev256, r.prev512, 'sha512') then
      return jsonb_build_object('ok', false, 'broken_at', r.seq, 'why', 'sha512');
    end if;
    p256 := r.row256; p512 := r.row512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'head256', p256, 'head512', p512);
end
$f$;

-- 5) WALLS OF THE OTHER TABLES (changes only through the doors below; replica mode does not pass: ENABLE ALWAYS) ------------------------------------------------
create or replace function public.attach_vault_wall281() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op = 'TRUNCATE' then raise exception '% may not be truncated (refused)', tg_table_name using errcode = 'P0E82'; end if;
  if coalesce(current_setting('anexo.e281_door', true), '') <> 'on' and coalesce(current_setting('anexo.e281_install', true), '') <> 'on' then
    raise exception '%: changed only through its E281 door (refused: %)', tg_table_name, lower(tg_op) using errcode = 'P0E82';
  end if;
  if tg_op = 'DELETE' and tg_table_name in ('attach_vault_machine281', 'attach_vault_copy281', 'attach_vault_alert281') then
    raise exception '%: rows are retired or closed, never deleted (refused)', tg_table_name using errcode = 'P0E82';
  end if;
  if tg_op = 'UPDATE' and tg_table_name = 'attach_vault_challenge281' then
    if old.used_at is not null or new.nonce256 <> old.nonce256 or new.machine_id <> old.machine_id or new.purpose <> old.purpose or new.expires_at <> old.expires_at then
      raise exception 'attach_vault_challenge281: a challenge is used once and never changed otherwise (refused)' using errcode = 'P0E82';
    end if;
  end if;
  if tg_op = 'UPDATE' and tg_table_name = 'attach_vault_copy281' then
    if new.key_id <> old.key_id or new.box_sha256 <> old.box_sha256 or new.box_sha512 <> old.box_sha512 or new.salt_hex <> old.salt_hex or new.commit512 <> old.commit512 then
      raise exception 'attach_vault_copy281: the hashes, salt and commitment of a copy never change (refused)' using errcode = 'P0E82';
    end if;
    if old.state = 'retired' or (old.state = 'current' and new.state = 'pending') then
      raise exception 'attach_vault_copy281: states only move forward (refused)' using errcode = 'P0E82';
    end if;
  end if;
  if tg_op = 'UPDATE' and tg_table_name = 'attach_vault_machine281' then
    if new.fp512 <> old.fp512 or new.secret_ref <> old.secret_ref or old.state in ('retired', 'refused') then
      raise exception 'attach_vault_machine281: a machine is never re-keyed or brought back (refused)' using errcode = 'P0E82';
    end if;
  end if;
  return case when tg_op = 'DELETE' then old else new end;
end
$f$;
do $w$
declare t text;
begin
  foreach t in array array['attach_vault_policy281', 'attach_vault_machine281', 'attach_vault_challenge281', 'attach_vault_copy281', 'attach_vault_alert281'] loop
    execute format('drop trigger if exists %I on public.%I', t || '_wall', t);
    execute format('create trigger %I before insert or update or delete on public.%I for each row execute function public.attach_vault_wall281()', t || '_wall', t);
    execute format('drop trigger if exists %I on public.%I', t || '_truncate', t);
    execute format('create trigger %I before truncate on public.%I for each statement execute function public.attach_vault_wall281()', t || '_truncate', t);
  end loop;
end
$w$;

-- ENABLE ALWAYS (replica mode never passes a wall), forced row level security and a RESTRICTIVE deny for every client role
do $rls$
declare t text;
begin
  foreach t in array array['attach_vault_policy281', 'attach_vault_machine281', 'attach_vault_challenge281', 'attach_vault_copy281', 'attach_vault_ledger281', 'attach_vault_alert281'] loop
    execute format('alter table public.%I enable always trigger %I', t, t || '_wall');
    execute format('alter table public.%I enable always trigger %I', t, t || '_truncate');
    perform pg_temp.e281_ddl(format('alter table public.%I enable row level security', t));
    perform pg_temp.e281_ddl(format('alter table public.%I force row level security', t));
    execute format('drop policy if exists %I on public.%I', t || '_deny', t);
    execute format('create policy %I on public.%I as restrictive for all to public using (false) with check (false)', t || '_deny', t);
  end loop;
end
$rls$;

-- 6) ALERTS FOR THE HUB --------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.attach_vault_alert_open281(p_kind text, p_level text, p_detail jsonb) returns bigint
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare id bigint;
begin
  -- one open alert per kind is enough for the Hub; a repeat refreshes nothing and writes no second line
  select a.id into id from public.attach_vault_alert281 a where a.kind = p_kind and a.closed_at is null limit 1;
  if id is not null and p_kind <> 'vault.read' then return id; end if;
  perform set_config('anexo.e281_door', 'on', true);
  insert into public.attach_vault_alert281 (kind, level, opened_at, detail) values (p_kind, p_level, public.attach_vault_now281(), coalesce(p_detail, '{}'::jsonb)) returning attach_vault_alert281.id into id;
  perform set_config('anexo.e281_door', 'off', true);
  perform public.attach_vault_note281('alert.open', null, null, jsonb_build_object('alert', id, 'kind', p_kind, 'level', p_level));
  return id;
end
$f$;

create or replace function public.attach_vault_alert_close281(p_id bigint, p_why text) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare a public.attach_vault_alert281;
begin
  select * into a from public.attach_vault_alert281 where id = p_id for update;
  if not found then return jsonb_build_object('ok', false, 'error', 'alert_not_found'); end if;
  if a.closed_at is not null then return jsonb_build_object('ok', true, 'already', true); end if;
  if length(btrim(coalesce(p_why, ''))) < 10 then return jsonb_build_object('ok', false, 'error', 'reason_10_characters'); end if;
  perform set_config('anexo.e281_door', 'on', true);
  update public.attach_vault_alert281 set closed_at = public.attach_vault_now281(), close_why = btrim(p_why) where id = p_id;
  perform set_config('anexo.e281_door', 'off', true);
  perform public.attach_vault_note281('alert.close', null, null, jsonb_build_object('alert', p_id, 'kind', a.kind));
  return jsonb_build_object('ok', true, 'closed', p_id);
end
$f$;

-- 7) POLICY DOOR (ATT-52) -----------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.attach_vault_policy_set281(p_changes jsonb, p_reason text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare cur public.attach_vault_policy281; nxt public.attach_vault_policy281; k text;
begin
  select * into cur from public.attach_vault_policy281 where id = 1 for update;
  if p_changes is null or jsonb_typeof(p_changes) <> 'object' or p_changes = '{}'::jsonb then return jsonb_build_object('ok', false, 'error', 'no_change'); end if;
  for k in select jsonb_object_keys(p_changes) loop
    if k not in ('silent_hours', 'hold_minutes', 'check_hours', 'test_days', 'rotate_days', 'challenge_seconds', 'reads_per_day') then
      return jsonb_build_object('ok', false, 'error', 'unknown_rule', 'rule', k);
    end if;
    if jsonb_typeof(p_changes -> k) <> 'number' then return jsonb_build_object('ok', false, 'error', 'not_a_number', 'rule', k); end if;
  end loop;
  if length(btrim(coalesce(p_reason, ''))) < 10 then return jsonb_build_object('ok', false, 'error', 'reason_10_characters'); end if;
  nxt := cur;
  nxt.silent_hours      := coalesce((p_changes ->> 'silent_hours')::int, cur.silent_hours);
  nxt.hold_minutes      := coalesce((p_changes ->> 'hold_minutes')::int, cur.hold_minutes);
  nxt.check_hours       := coalesce((p_changes ->> 'check_hours')::int, cur.check_hours);
  nxt.test_days         := coalesce((p_changes ->> 'test_days')::int, cur.test_days);
  nxt.rotate_days       := coalesce((p_changes ->> 'rotate_days')::int, cur.rotate_days);
  nxt.challenge_seconds := coalesce((p_changes ->> 'challenge_seconds')::int, cur.challenge_seconds);
  nxt.reads_per_day     := coalesce((p_changes ->> 'reads_per_day')::int, cur.reads_per_day);
  if not (nxt.silent_hours between 2 and 72 and nxt.hold_minutes between 15 and 1440 and nxt.check_hours between 1 and 48 and nxt.test_days between 7 and 90
          and nxt.rotate_days between 30 and 730 and nxt.challenge_seconds between 30 and 300 and nxt.reads_per_day between 2 and 50) then
    return jsonb_build_object('ok', false, 'error', 'unsafe_value');
  end if;
  if coalesce(p_apply, false) is not true then return jsonb_build_object('ok', true, 'dry_run', true, 'from', to_jsonb(cur) - 'reason' - 'changed_at', 'to', to_jsonb(nxt) - 'reason' - 'changed_at'); end if;
  perform set_config('anexo.e281_door', 'on', true);
  update public.attach_vault_policy281 set silent_hours = nxt.silent_hours, hold_minutes = nxt.hold_minutes, check_hours = nxt.check_hours, test_days = nxt.test_days,
         rotate_days = nxt.rotate_days, challenge_seconds = nxt.challenge_seconds, reads_per_day = nxt.reads_per_day, reason = btrim(p_reason),
         changed_at = public.attach_vault_now281() where id = 1;
  perform set_config('anexo.e281_door', 'off', true);
  perform public.attach_vault_note281('policy.set', null, null, jsonb_build_object('changes', p_changes, 'reason', btrim(p_reason)));
  return jsonb_build_object('ok', true, 'dry_run', false);
end
$f$;

-- 8) MACHINES: enrol, effective state, challenge, proof (ATT-47 / ATT-49) -------------------------------------------------------------------------------------
-- the live machine as the rules see it right now (an enrolled machine becomes usable only when its hold has passed)
create or replace function public.attach_vault_live281() returns table (id uuid, fp512 text, state text, usable boolean, active_from timestamptz, last_proof_at timestamptz)
language sql stable security definer set search_path = pg_catalog, public as $f$
  select m.id, m.fp512, m.state, public.attach_vault_now281() >= m.active_from, m.active_from, m.last_proof_at
    from public.attach_vault_machine281 m where m.state in ('enrolled', 'active')
$f$;

create or replace function public.attach_vault_enroll281(p_secret_hex text, p_reason text) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare pol public.attach_vault_policy281; live record; fp text; ref uuid; mid uuid := gen_random_uuid(); t timestamptz := public.attach_vault_now281();
        hold interval; has_copy boolean;
begin
  perform pg_advisory_xact_lock(hashtext('anexo.attach_vault_machine281'));
  select * into pol from public.attach_vault_policy281 where id = 1;
  if not public.attach_vault_hex281(p_secret_hex, 64) then return jsonb_build_object('ok', false, 'error', 'secret_shape'); end if;
  if length(btrim(coalesce(p_reason, ''))) < 10 then return jsonb_build_object('ok', false, 'error', 'reason_10_characters'); end if;
  if not public.attach_vault_present281() then
    perform public.attach_vault_alert_open281('vault.missing', 'critical', '{}'::jsonb);
    return jsonb_build_object('ok', false, 'error', 'vault_missing');
  end if;
  fp := encode(sha512(decode(p_secret_hex, 'hex')), 'hex');
  if exists (select 1 from public.attach_vault_machine281 m where m.fp512 = fp) then return jsonb_build_object('ok', false, 'error', 'secret_already_used'); end if;
  select * into live from public.attach_vault_live281() limit 1;
  if found then
    -- the old machine is still proving itself: a second machine is REFUSED (a stolen service key alone can never enrol beside a working server)
    if coalesce(live.last_proof_at, live.active_from) > t - make_interval(hours => pol.silent_hours) then
      perform public.attach_vault_note281('machine.refused', fp, null, jsonb_build_object('why', 'machine_alive', 'live', live.id));
      perform public.attach_vault_alert_open281('machine.refused', 'critical', jsonb_build_object('why', 'a second machine tried to enrol while the first is alive'));
      return jsonb_build_object('ok', false, 'error', 'machine_alive', 'silent_hours', pol.silent_hours);
    end if;
    perform set_config('anexo.e281_door', 'on', true);
    update public.attach_vault_machine281 set state = 'retired', retired_at = t where id = live.id;
    perform set_config('anexo.e281_door', 'off', true);
    perform public.attach_vault_note281('machine.retire', live.fp512, null, jsonb_build_object('why', 'silent past the rule', 'silent_hours', pol.silent_hours));
  end if;
  has_copy := exists (select 1 from public.attach_vault_copy281 c where c.state = 'current');
  hold := case when has_copy then make_interval(mins => pol.hold_minutes) else interval '0' end;   -- nothing to steal yet = no hold
  ref := public.attach_vault_secret_put281('anexo-attach-machine-' || mid::text, p_secret_hex);
  perform set_config('anexo.e281_door', 'on', true);
  insert into public.attach_vault_machine281 (id, fp512, secret_ref, state, enrolled_at, active_from, reason)
  values (mid, fp, ref, 'enrolled', t, t + hold, btrim(p_reason));
  perform set_config('anexo.e281_door', 'off', true);
  perform public.attach_vault_note281('machine.enroll', fp, null, jsonb_build_object('machine', mid, 'hold_minutes', extract(epoch from hold)::int / 60, 'had_copy', has_copy));
  if has_copy then
    perform public.attach_vault_alert_open281('machine.enrolled', 'high', jsonb_build_object('machine', mid, 'usable_from', t + hold));
  end if;
  return jsonb_build_object('ok', true, 'machine', mid, 'usable_from', t + hold, 'hold_minutes', extract(epoch from hold)::int / 60);
end
$f$;

create or replace function public.attach_vault_challenge_new281(p_machine uuid, p_purpose text) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare pol public.attach_vault_policy281; live record; n text; t timestamptz := public.attach_vault_now281();
begin
  select * into pol from public.attach_vault_policy281 where id = 1;
  if p_purpose is null or p_purpose not in ('put', 'proven', 'recovery', 'test', 'heartbeat', 'rotate') then return jsonb_build_object('ok', false, 'error', 'purpose_refused'); end if;
  select * into live from public.attach_vault_live281() l where l.id = p_machine;
  if not found then return jsonb_build_object('ok', false, 'error', 'machine_not_live'); end if;
  if not live.usable then return jsonb_build_object('ok', false, 'error', 'machine_on_hold', 'usable_from', live.active_from); end if;
  -- at most 5 open challenges for one machine: no flood of nonces
  if (select count(*) from public.attach_vault_challenge281 c where c.machine_id = p_machine and c.used_at is null and c.expires_at > t) >= 5 then
    return jsonb_build_object('ok', false, 'error', 'too_many_open_challenges');
  end if;
  n := encode(extensions.gen_random_bytes(32), 'hex');
  perform set_config('anexo.e281_door', 'on', true);
  insert into public.attach_vault_challenge281 (machine_id, nonce256, purpose, issued_at, expires_at)
  values (p_machine, encode(sha256(convert_to(n, 'UTF8')), 'hex'), p_purpose, t, t + make_interval(secs => pol.challenge_seconds));
  perform set_config('anexo.e281_door', 'off', true);
  return jsonb_build_object('ok', true, 'nonce', n, 'expires_in', pol.challenge_seconds);
end
$f$;

-- the proof check used by every door below: the challenge must exist, be for this machine and purpose, be fresh and unused; the HMAC-SHA512 must match
create or replace function public.attach_vault_prove281(p_machine uuid, p_purpose text, p_nonce text, p_proof text) returns text
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare c public.attach_vault_challenge281; m public.attach_vault_machine281; sec text; t timestamptz := public.attach_vault_now281();
begin
  if not public.attach_vault_hex281(p_nonce, 64) or not public.attach_vault_hex281(p_proof, 128) then return 'proof_shape'; end if;
  select * into c from public.attach_vault_challenge281 where nonce256 = encode(sha256(convert_to(p_nonce, 'UTF8')), 'hex') for update;
  if not found then return 'challenge_unknown'; end if;
  if c.machine_id <> p_machine or c.purpose <> p_purpose then return 'challenge_not_yours'; end if;
  if c.used_at is not null then return 'challenge_used'; end if;
  if c.expires_at <= t then return 'challenge_expired'; end if;
  select * into m from public.attach_vault_machine281 where id = p_machine for update;
  if m.state not in ('enrolled', 'active') or t < m.active_from then return 'machine_not_usable'; end if;
  sec := public.attach_vault_secret_get281(m.secret_ref);
  if sec is null or encode(sha512(decode(sec, 'hex')), 'hex') <> m.fp512 then return 'machine_secret_lost'; end if;
  -- the challenge is spent even when the proof is wrong: one guess per challenge
  perform set_config('anexo.e281_door', 'on', true);
  update public.attach_vault_challenge281 set used_at = t where id = c.id;
  if not public.attach_vault_same281(public.attach_vault_pop281(sec, p_machine, p_purpose, p_nonce), p_proof) then
    perform set_config('anexo.e281_door', 'off', true);
    return 'proof_wrong';
  end if;
  update public.attach_vault_machine281 set last_proof_at = t, state = 'active' where id = p_machine;
  perform set_config('anexo.e281_door', 'off', true);
  if m.state = 'enrolled' then perform public.attach_vault_note281('machine.active', m.fp512, null, jsonb_build_object('machine', p_machine)); end if;
  return 'ok';
end
$f$;

-- 9) COPIES: put, proven, read (ATT-44 / ATT-45 / ATT-48 / ATT-53 / ATT-54) ------------------------------------------------------------------------------------
create or replace function public.attach_vault_put281(p_machine uuid, p_nonce text, p_proof text, p_version int, p_key_id text, p_box_bytes int,
                                                    p_box_sha256 text, p_box_sha512 text, p_salt_hex text, p_commit512 text, p_lock_hex text) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare v text; ref uuid; cur public.attach_vault_copy281; m public.attach_vault_machine281; nv int;
begin
  perform pg_advisory_xact_lock(hashtext('anexo.attach_vault_copy281'));
  v := public.attach_vault_prove281(p_machine, 'put', p_nonce, p_proof);
  if v <> 'ok' then
    perform public.attach_vault_note281('read.refused', null, p_version, jsonb_build_object('door', 'put', 'why', v));
    return jsonb_build_object('ok', false, 'error', v);
  end if;
  select * into m from public.attach_vault_machine281 where id = p_machine;
  if not (public.attach_vault_hex281(p_key_id, 32) and public.attach_vault_hex281(p_box_sha256, 64) and public.attach_vault_hex281(p_box_sha512, 128)
          and public.attach_vault_hex281(p_salt_hex, 64) and public.attach_vault_hex281(p_commit512, 128) and public.attach_vault_hex281(p_lock_hex, 64)
          and p_box_bytes between 64 and 4096) then
    return jsonb_build_object('ok', false, 'error', 'copy_shape');
  end if;
  -- KEY COMMITMENT (ATT-45): the lock key must commit to this box; a lock key that does not belong to the box is refused before it reaches the Vault
  if not public.attach_vault_same281(public.attach_vault_commit281(p_lock_hex, p_salt_hex, p_key_id, p_box_sha512), p_commit512) then
    perform public.attach_vault_note281('read.refused', m.fp512, p_version, jsonb_build_object('door', 'put', 'why', 'commitment_wrong'));
    return jsonb_build_object('ok', false, 'error', 'commitment_wrong');
  end if;
  select * into cur from public.attach_vault_copy281 where state = 'current';
  if found and cur.key_id <> p_key_id then
    -- the vault key itself never changes (a new one would make every sealed file unreadable): a copy of a different key is refused
    return jsonb_build_object('ok', false, 'error', 'different_vault_key');
  end if;
  nv := coalesce((select max(version) from public.attach_vault_copy281), 0) + 1;
  if p_version is distinct from nv then return jsonb_build_object('ok', false, 'error', 'version_must_be', 'version', nv); end if;
  if exists (select 1 from public.attach_vault_copy281 where state = 'pending') then return jsonb_build_object('ok', false, 'error', 'a_copy_is_pending'); end if;
  ref := public.attach_vault_secret_put281('anexo-attach-lock-v' || nv::text, p_lock_hex);
  perform set_config('anexo.e281_door', 'on', true);
  insert into public.attach_vault_copy281 (version, key_id, box_path, box_bytes, box_sha256, box_sha512, salt_hex, commit512, lock_ref, state, made_at)
  values (nv, p_key_id, 'attach-vault/v' || nv::text || '.box', p_box_bytes, p_box_sha256, p_box_sha512, p_salt_hex, p_commit512, ref, 'pending', public.attach_vault_now281());
  perform set_config('anexo.e281_door', 'off', true);
  perform public.attach_vault_note281('copy.put', m.fp512, nv, jsonb_build_object('key_id', p_key_id, 'box256', p_box_sha256, 'box512', p_box_sha512));
  return jsonb_build_object('ok', true, 'version', nv, 'box_path', 'attach-vault/v' || nv::text || '.box');
end
$f$;

-- the engine read the box back from the Storage Box, opened it in memory with the lock key and found the same key id: the copy becomes current
create or replace function public.attach_vault_proven281(p_machine uuid, p_nonce text, p_proof text, p_version int, p_box_sha256 text, p_box_sha512 text, p_key_id text) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare v text; c public.attach_vault_copy281; old public.attach_vault_copy281; m public.attach_vault_machine281; t timestamptz := public.attach_vault_now281(); sw jsonb;
begin
  perform pg_advisory_xact_lock(hashtext('anexo.attach_vault_copy281'));
  v := public.attach_vault_prove281(p_machine, 'proven', p_nonce, p_proof);
  if v <> 'ok' then
    perform public.attach_vault_note281('read.refused', null, p_version, jsonb_build_object('door', 'proven', 'why', v));
    return jsonb_build_object('ok', false, 'error', v);
  end if;
  select * into m from public.attach_vault_machine281 where id = p_machine;
  select * into c from public.attach_vault_copy281 where version = p_version for update;
  if not found or c.state <> 'pending' then return jsonb_build_object('ok', false, 'error', 'no_pending_copy'); end if;
  if c.box_sha256 <> p_box_sha256 or c.box_sha512 <> p_box_sha512 or c.key_id <> p_key_id then
    perform public.attach_vault_alert_open281('copy.mismatch', 'critical', jsonb_build_object('version', p_version, 'at', 'proven'));
    return jsonb_build_object('ok', false, 'error', 'copy_not_the_same');
  end if;
  select * into old from public.attach_vault_copy281 where state = 'current' for update;
  perform set_config('anexo.e281_door', 'on', true);
  if found then
    update public.attach_vault_copy281 set state = 'retired', retired_at = t, lock_ref = null where version = old.version;
  end if;
  update public.attach_vault_copy281 set state = 'current', proven_at = t where version = p_version;
  perform set_config('anexo.e281_door', 'off', true);
  -- ATT-53: the old Vault secret goes only now, after the new copy is proven
  if old.version is not null and old.lock_ref is not null then
    perform public.attach_vault_secret_drop281(old.lock_ref);
    perform public.attach_vault_note281('copy.retire', m.fp512, old.version, jsonb_build_object('replaced_by', p_version));
  end if;
  perform public.attach_vault_note281('copy.proven', m.fp512, p_version, jsonb_build_object('key_id', p_key_id));
  -- ATT-54: the E279 key-copy switch is confirmed by the database itself, through E279's own door (no human hand)
  sw := public.attach_seal_key_copy279(true, 'E281: a proven sealed copy of the vault key exists (version ' || p_version || ')', true);
  perform public.attach_vault_note281('switch.confirm', m.fp512, p_version, jsonb_build_object('e279', sw ->> 'ok'));
  perform public.attach_vault_alert_close281(a.id, 'E281: a proven copy now exists') from public.attach_vault_alert281 a
   where a.closed_at is null and a.kind in ('copy.missing', 'copy.mismatch', 'rotate.due');
  return jsonb_build_object('ok', true, 'version', p_version, 'state', 'current', 'key_copy_confirmed', coalesce((sw ->> 'ok')::boolean, false));
end
$f$;

-- ATT-48: the ONE door that hands out the lock key. Only after the proof, only for recovery or the monthly test, at most reads_per_day a day.
create or replace function public.attach_vault_read281(p_machine uuid, p_nonce text, p_proof text, p_purpose text) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare v text; c public.attach_vault_copy281; m public.attach_vault_machine281; pol public.attach_vault_policy281; lock text; n int; t timestamptz := public.attach_vault_now281();
begin
  select * into pol from public.attach_vault_policy281 where id = 1;
  if p_purpose is null or p_purpose not in ('recovery', 'test') then return jsonb_build_object('ok', false, 'error', 'purpose_refused'); end if;
  select count(*) into n from public.attach_vault_ledger281 where kind in ('read.recovery', 'read.test') and at > t - interval '24 hours';
  if n >= pol.reads_per_day then
    perform public.attach_vault_alert_open281('reads.limit', 'critical', jsonb_build_object('reads_24h', n));
    perform public.attach_vault_note281('read.refused', null, null, jsonb_build_object('door', 'read', 'why', 'reads_limit'));
    return jsonb_build_object('ok', false, 'error', 'reads_limit');
  end if;
  v := public.attach_vault_prove281(p_machine, p_purpose, p_nonce, p_proof);
  if v <> 'ok' then
    perform public.attach_vault_note281('read.refused', null, null, jsonb_build_object('door', 'read', 'why', v));
    if v in ('proof_wrong', 'challenge_not_yours', 'machine_secret_lost') then
      perform public.attach_vault_alert_open281('machine.refused', 'critical', jsonb_build_object('why', v));
    end if;
    return jsonb_build_object('ok', false, 'error', v);
  end if;
  select * into m from public.attach_vault_machine281 where id = p_machine;
  select * into c from public.attach_vault_copy281 where state = 'current';
  if not found then
    perform public.attach_vault_alert_open281('copy.missing', 'critical', '{}'::jsonb);
    return jsonb_build_object('ok', false, 'error', 'no_current_copy');
  end if;
  lock := public.attach_vault_secret_get281(c.lock_ref);
  if lock is null or not public.attach_vault_same281(public.attach_vault_commit281(lock, c.salt_hex, c.key_id, c.box_sha512), c.commit512) then
    perform public.attach_vault_alert_open281('copy.mismatch', 'critical', jsonb_build_object('version', c.version, 'at', 'read'));
    return jsonb_build_object('ok', false, 'error', 'lock_key_does_not_commit');
  end if;
  perform public.attach_vault_note281(case when p_purpose = 'recovery' then 'read.recovery' else 'read.test' end, m.fp512, c.version, jsonb_build_object('purpose', p_purpose));
  perform public.attach_vault_alert_open281('vault.read', case when p_purpose = 'recovery' then 'high' else 'info' end,
                                            jsonb_build_object('purpose', p_purpose, 'version', c.version));
  return jsonb_build_object('ok', true, 'version', c.version, 'lock', lock, 'box_path', c.box_path, 'box_sha256', c.box_sha256, 'box_sha512', c.box_sha512,
                            'salt', c.salt_hex, 'commit', c.commit512, 'key_id', c.key_id);
end
$f$;

-- 10) CHECKS: the daily hash check (heartbeat) and the monthly open test result (ATT-46) ----------------------------------------------------------------------
create or replace function public.attach_vault_check281(p_machine uuid, p_nonce text, p_proof text, p_server_key_id text, p_box_sha256 text, p_box_sha512 text) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare v text; c public.attach_vault_copy281; m public.attach_vault_machine281; ok_key boolean; ok_box boolean; lock_there boolean;
begin
  v := public.attach_vault_prove281(p_machine, 'heartbeat', p_nonce, p_proof);
  if v <> 'ok' then
    perform public.attach_vault_note281('read.refused', null, null, jsonb_build_object('door', 'check', 'why', v));
    return jsonb_build_object('ok', false, 'error', v);
  end if;
  select * into m from public.attach_vault_machine281 where id = p_machine;
  select * into c from public.attach_vault_copy281 where state = 'current';
  if not found then
    perform public.attach_vault_note281('check.daily', m.fp512, null, jsonb_build_object('result', 'no_copy'));
    perform public.attach_vault_alert_open281('copy.missing', 'critical', '{}'::jsonb);
    return jsonb_build_object('ok', true, 'result', 'no_copy');
  end if;
  ok_key := coalesce(p_server_key_id = c.key_id, false);
  ok_box := coalesce(p_box_sha256 = c.box_sha256 and p_box_sha512 = c.box_sha512, false);
  lock_there := public.attach_vault_secret_get281(c.lock_ref) is not null;     -- the Vault holds the lock key (not opened, not returned)
  perform public.attach_vault_note281('check.daily', m.fp512, c.version, jsonb_build_object('key_same', ok_key, 'box_same', ok_box, 'lock_present', lock_there));
  if not (ok_key and ok_box and lock_there) then
    perform public.attach_vault_alert_open281('copy.mismatch', 'critical', jsonb_build_object('key_same', ok_key, 'box_same', ok_box, 'lock_present', lock_there));
  else
    perform public.attach_vault_alert_close281(a.id, 'E281: the daily check passed again') from public.attach_vault_alert281 a where a.closed_at is null and a.kind in ('check.late', 'copy.missing');
  end if;
  return jsonb_build_object('ok', true, 'result', case when ok_key and ok_box and lock_there then 'same' else 'different' end, 'key', ok_key, 'box', ok_box, 'lock', lock_there);
end
$f$;

create or replace function public.attach_vault_test_done281(p_machine uuid, p_version int, p_opened boolean, p_key_id text) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare c public.attach_vault_copy281; m public.attach_vault_machine281; last_read timestamptz; good boolean;
begin
  select * into m from public.attach_vault_machine281 where id = p_machine and state = 'active';
  if not found then return jsonb_build_object('ok', false, 'error', 'machine_not_active'); end if;
  -- a test result is accepted only right after a test read by the same machine (no result without the read)
  select max(at) into last_read from public.attach_vault_ledger281 where kind = 'read.test' and machine_fp = left(m.fp512, 32);
  if last_read is null or last_read < public.attach_vault_now281() - interval '15 minutes' then return jsonb_build_object('ok', false, 'error', 'no_recent_test_read'); end if;
  select * into c from public.attach_vault_copy281 where version = p_version;
  good := found and coalesce(p_opened, false) and c.key_id = p_key_id and c.state = 'current';
  perform public.attach_vault_note281('test.monthly', m.fp512, p_version, jsonb_build_object('opened', coalesce(p_opened, false), 'same_key', found and c.key_id = p_key_id));
  if not good then
    perform public.attach_vault_alert_open281('test.failed', 'critical', jsonb_build_object('version', p_version));
  else
    perform public.attach_vault_alert_close281(a.id, 'E281: the monthly open test passed') from public.attach_vault_alert281 a where a.closed_at is null and a.kind in ('test.failed', 'test.late');
  end if;
  return jsonb_build_object('ok', true, 'passed', good);
end
$f$;

-- 11) STATE FOR THE ENGINE, CLOCKS FOR THE HUB, CENSUS, DRIFT, AUDIT -------------------------------------------------------------------------------------------
create or replace function public.attach_vault_state281() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare pol public.attach_vault_policy281; c public.attach_vault_copy281; live record; lc timestamptz; lt timestamptz; t timestamptz := public.attach_vault_now281();
begin
  select * into pol from public.attach_vault_policy281 where id = 1;
  select * into c from public.attach_vault_copy281 where state = 'current';
  select * into live from public.attach_vault_live281() limit 1;
  select max(at) into lc from public.attach_vault_ledger281 where kind = 'check.daily';
  select max(at) into lt from public.attach_vault_ledger281 where kind = 'test.monthly';
  return jsonb_build_object(
    'vault_present', public.attach_vault_present281(),
    'copy_version', c.version, 'copy_key_id', c.key_id, 'copy_box_path', c.box_path, 'copy_box_sha256', c.box_sha256, 'copy_box_sha512', c.box_sha512,
    'copy_proven_at', c.proven_at,
    'pending', (select version from public.attach_vault_copy281 where state = 'pending'),
    'next_version', coalesce((select max(version) from public.attach_vault_copy281), 0) + 1,
    'machine', live.id, 'machine_fp', left(live.fp512, 32), 'machine_usable', coalesce(live.usable, false), 'machine_usable_from', live.active_from,
    'check_due', c.version is not null and (lc is null or lc < t - make_interval(hours => pol.check_hours)),
    'test_due', c.version is not null and (lt is null or lt < t - make_interval(days => pol.test_days)),
    'rotate_due', c.version is not null and c.proven_at < t - make_interval(days => pol.rotate_days),
    'silent_hours', pol.silent_hours, 'hold_minutes', pol.hold_minutes, 'check_hours', pol.check_hours, 'test_days', pol.test_days);
end
$f$;

-- late clocks become Hub alerts (the engine and the Hub both call this; it writes only when something is late)
create or replace function public.attach_vault_clocks281() returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare s jsonb := public.attach_vault_state281(); pol public.attach_vault_policy281; lc timestamptz; t timestamptz := public.attach_vault_now281(); opened int := 0;
begin
  select * into pol from public.attach_vault_policy281 where id = 1;
  if not (s ->> 'vault_present')::boolean then perform public.attach_vault_alert_open281('vault.missing', 'critical', '{}'::jsonb); opened := opened + 1; end if;
  if s ->> 'copy_version' is null and exists (select 1 from public.attach_vault_machine281) then
    perform public.attach_vault_alert_open281('copy.missing', 'critical', '{}'::jsonb); opened := opened + 1;
  end if;
  select max(at) into lc from public.attach_vault_ledger281 where kind = 'check.daily';
  if s ->> 'copy_version' is not null and (lc is null or lc < t - make_interval(hours => pol.check_hours * 2)) then
    perform public.attach_vault_alert_open281('check.late', 'high', jsonb_build_object('last', lc)); opened := opened + 1;
  end if;
  if (s ->> 'test_due')::boolean then perform public.attach_vault_alert_open281('test.late', 'high', '{}'::jsonb); opened := opened + 1; end if;
  if (s ->> 'rotate_due')::boolean then perform public.attach_vault_alert_open281('rotate.due', 'info', '{}'::jsonb); opened := opened + 1; end if;
  return jsonb_build_object('ok', true, 'looked', true, 'alerts_touched', opened);
end
$f$;

-- census for the Hub: counts and states only, never a key, a nonce, a proof, a path or a fingerprint (AD84 cp.attach_vault() reads this)
create or replace function public.attach_vault_census281() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object(
    'vault_present', public.attach_vault_present281(),
    'copy_current', exists (select 1 from public.attach_vault_copy281 where state = 'current'),
    'copy_version', (select version from public.attach_vault_copy281 where state = 'current'),
    'copies_retired', (select count(*) from public.attach_vault_copy281 where state = 'retired'),
    'machine_live', exists (select 1 from public.attach_vault_machine281 where state in ('enrolled', 'active')),
    'machine_on_hold', exists (select 1 from public.attach_vault_live281() where not usable),
    'machines_retired', (select count(*) from public.attach_vault_machine281 where state = 'retired'),
    'last_check', (select max(at) from public.attach_vault_ledger281 where kind = 'check.daily'),
    'last_test', (select max(at) from public.attach_vault_ledger281 where kind = 'test.monthly'),
    'reads_30d', (select count(*) from public.attach_vault_ledger281 where kind in ('read.recovery', 'read.test') and at > now() - interval '30 days'),
    'recoveries_30d', (select count(*) from public.attach_vault_ledger281 where kind = 'read.recovery' and at > now() - interval '30 days'),
    'refused_30d', (select count(*) from public.attach_vault_ledger281 where kind in ('read.refused', 'machine.refused') and at > now() - interval '30 days'),
    'alerts_open', (select count(*) from public.attach_vault_alert281 where closed_at is null),
    'alerts_critical', (select count(*) from public.attach_vault_alert281 where closed_at is null and level = 'critical'),
    'open_kinds', coalesce((select jsonb_agg(distinct kind order by kind) from public.attach_vault_alert281 where closed_at is null), '[]'::jsonb),
    'ledger_ok', (public.attach_vault_verify281() ->> 'ok')::boolean,
    'key_copy_confirmed', (select key_copy_ok from public.attach_seal_switch279 where id = 1))
$f$;

create or replace function public.attach_vault_drift281() returns table (what text, n bigint) language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare c bigint;
begin
  if not (public.attach_vault_verify281() ->> 'ok')::boolean then what := 'ledger_chain_broken'; n := 1; return next; end if;
  select count(*) into c from pg_trigger where tgrelid::regclass::text in ('attach_vault_policy281', 'attach_vault_machine281', 'attach_vault_challenge281',
       'attach_vault_copy281', 'attach_vault_ledger281', 'attach_vault_alert281') and not tgisinternal and tgenabled <> 'A';
  if c > 0 then what := 'wall_not_always'; n := c; return next; end if;
  select count(*) into c from pg_class where relname in ('attach_vault_policy281', 'attach_vault_machine281', 'attach_vault_challenge281', 'attach_vault_copy281',
       'attach_vault_ledger281', 'attach_vault_alert281') and relnamespace = 'public'::regnamespace and not (relrowsecurity and relforcerowsecurity);
  if c > 0 then what := 'rls_not_forced'; n := c; return next; end if;
  select count(*) into c from public.attach_vault_copy281 where state in ('pending', 'current') and lock_ref is null;
  if c > 0 then what := 'copy_without_lock_reference'; n := c; return next; end if;
  -- the E279 switch says confirmed only while a proven copy exists
  if (select key_copy_ok from public.attach_seal_switch279 where id = 1) and not exists (select 1 from public.attach_vault_copy281 where state = 'current')
     and exists (select 1 from public.attach_vault_ledger281 where kind = 'switch.confirm') then
    what := 'switch_confirmed_without_copy'; n := 1; return next;
  end if;
  select count(*) into c from public.attach_vault_challenge281 where used_at is null and expires_at < now() - interval '1 day';
  if c > 1000 then what := 'stale_challenges'; n := c; return next; end if;
end
$f$;

create or replace function public.attach_vault_audit281() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('drift_empty', not exists (select 1 from public.attach_vault_drift281()), 'ledger', public.attach_vault_verify281(),
                            'census', public.attach_vault_census281(), 'policy', (select to_jsonb(p) - 'reason' from public.attach_vault_policy281 p where id = 1))
$f$;

-- old challenges are swept (only spent or expired ones, older than a day); dry run first
create or replace function public.attach_vault_sweep281(p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare n bigint;
begin
  select count(*) into n from public.attach_vault_challenge281 where (used_at is not null or expires_at < now()) and issued_at < now() - interval '1 day';
  if coalesce(p_apply, false) is not true then return jsonb_build_object('ok', true, 'dry_run', true, 'would_remove', n); end if;
  perform set_config('anexo.e281_door', 'on', true);
  delete from public.attach_vault_challenge281 where (used_at is not null or expires_at < now()) and issued_at < now() - interval '1 day';
  perform set_config('anexo.e281_door', 'off', true);
  return jsonb_build_object('ok', true, 'dry_run', false, 'removed', n);
end
$f$;

-- 12) DDL GUARD: the tables, walls, forced RLS and doors can not be dropped or switched off outside this install --------------------------------------------
create or replace function public.attach_vault_guard281() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare r record;
begin
  if coalesce(current_setting('anexo.e281_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ 'attach_vault_[a-z_0-9]*281' then
        raise exception 'E281 guard: % may not be dropped (refused)', r.object_identity using errcode = 'P0E82';
      end if;
    end loop;
  elsif exists (select 1 from pg_trigger where tgname ~ '^attach_vault_[a-z_]*281_(wall|truncate)$' and tgenabled <> 'A')
     or exists (select 1 from pg_class where relname ~ '^attach_vault_[a-z_]*281$' and relkind = 'r' and relnamespace = 'public'::regnamespace and not (relrowsecurity and relforcerowsecurity))
     or exists (select 1 from pg_roles r2 where r2.rolname in ('anon', 'authenticated') and exists (select 1 from pg_class c where c.relname ~ '^attach_vault_[a-z_]*281$'
                and c.relkind = 'r' and c.relnamespace = 'public'::regnamespace and has_table_privilege(r2.rolname, c.oid, 'select'))) then
    raise exception 'E281 guard: the vault copy walls stay ENABLE ALWAYS, row level security stays forced and no client role gets a right (refused)' using errcode = 'P0E82';
  end if;
end
$f$;
do $g$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl281') then
    begin
      create event trigger attach_vault_ddl281 on ddl_command_end when tag in ('ALTER TABLE', 'DROP TRIGGER', 'ALTER TRIGGER', 'GRANT') execute function public.attach_vault_guard281();
    exception when insufficient_privilege then raise notice 'E281: event triggers are not allowed for this role; walls and forced RLS still stand';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl281_drop') then
    begin
      create event trigger attach_vault_ddl281_drop on sql_drop execute function public.attach_vault_guard281();
    exception when insufficient_privilege then null;
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl281') then execute 'alter event trigger attach_vault_ddl281 enable always'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'attach_vault_ddl281_drop') then execute 'alter event trigger attach_vault_ddl281_drop enable always'; end if;
end
$g$;

-- 13) RIGHTS (after the last function): nothing for clients; the engine (service_role) gets the doors only, never the tables, never the vault helpers ------------
do $r$
declare f text; doors text[] := array[
  'public.attach_vault_enroll281(text,text)', 'public.attach_vault_challenge_new281(uuid,text)',
  'public.attach_vault_put281(uuid,text,text,integer,text,integer,text,text,text,text,text)',
  'public.attach_vault_proven281(uuid,text,text,integer,text,text,text)', 'public.attach_vault_read281(uuid,text,text,text)',
  'public.attach_vault_check281(uuid,text,text,text,text,text)', 'public.attach_vault_test_done281(uuid,integer,boolean,text)',
  'public.attach_vault_state281()', 'public.attach_vault_clocks281()', 'public.attach_vault_census281()', 'public.attach_vault_audit281()',
  'public.attach_vault_drift281()', 'public.attach_vault_policy_set281(jsonb,text,boolean)', 'public.attach_vault_alert_close281(bigint,text)',
  'public.attach_vault_sweep281(boolean)'];
  helpers text[] := array[
  'public.attach_vault_now281()', 'public.attach_vault_hex281(text,integer)', 'public.attach_vault_hmac512_281(bytea,bytea)',
  'public.attach_vault_hkdf512_281(bytea,bytea,text)', 'public.attach_vault_commit281(text,text,text,text)', 'public.attach_vault_pop281(text,uuid,text,text)',
  'public.attach_vault_same281(text,text)', 'public.attach_vault_present281()', 'public.attach_vault_secret_put281(text,text)',
  'public.attach_vault_secret_get281(uuid)', 'public.attach_vault_secret_drop281(uuid)', 'public.attach_vault_row281(bigint,timestamp with time zone,text,text,integer,jsonb,text,text,text)',
  'public.attach_vault_note281(text,text,integer,jsonb)', 'public.attach_vault_ledger_wall281()', 'public.attach_vault_verify281()', 'public.attach_vault_wall281()',
  'public.attach_vault_alert_open281(text,text,jsonb)', 'public.attach_vault_live281()', 'public.attach_vault_prove281(uuid,text,text,text)',
  'public.attach_vault_guard281()'];
  t text;
begin
  foreach t in array array['attach_vault_policy281', 'attach_vault_machine281', 'attach_vault_challenge281', 'attach_vault_copy281', 'attach_vault_ledger281', 'attach_vault_alert281'] loop
    perform pg_temp.e281_ddl('revoke all on table public.' || t || ' from public');
    if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.e281_ddl('revoke all on table public.' || t || ' from anon, authenticated'); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e281_ddl('revoke all on table public.' || t || ' from service_role'); end if;
  end loop;
  foreach f in array (doors || helpers) loop
    perform pg_temp.e281_ddl('revoke all on function ' || f || ' from public');
    if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.e281_ddl('revoke all on function ' || f || ' from anon, authenticated'); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e281_ddl('revoke all on function ' || f || ' from service_role'); end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    foreach f in array doors loop perform pg_temp.e281_ddl('grant execute on function ' || f || ' to service_role'); end loop;
  end if;
end
$r$;

-- 14) SELFTEST (rolled back): facts, a full machine-to-recovery story when the Vault is present, and REFUSALS ------------------------------------------------
create or replace function pg_temp.e281_ok(c boolean, what text) returns void language plpgsql as $f$
begin
  if c is distinct from true then raise exception 'E281 selftest failed: %', what; end if;
end
$f$;
do $st$
declare refused boolean; v jsonb; mid uuid; mid2 uuid; sec text := repeat('5a', 32); sec2 text := repeat('6b', 32); lock text := repeat('11', 32);
        salt text := repeat('22', 32); keyid text := repeat('ab', 16); b256 text := repeat('c', 64); b512 text := repeat('d', 128); cm text; n text; base timestamptz := now();
        hold_m int;
begin
  -- pure facts (always run)
  perform pg_temp.e281_ok(public.attach_vault_hex281(repeat('a', 64), 64) and not public.attach_vault_hex281(repeat('A', 64), 64), 'hex shape is lowercase and exact');
  perform pg_temp.e281_ok(length(public.attach_vault_hkdf512_281('\x00'::bytea, null, 'x')) = 64, 'HKDF-SHA512 gives 64 bytes');
  -- RFC 4231 test case 2 for HMAC-SHA512 (key "Jefe", data "what do ya want for nothing?")
  perform pg_temp.e281_ok(encode(public.attach_vault_hmac512_281(convert_to('Jefe', 'UTF8'), convert_to('what do ya want for nothing?', 'UTF8')), 'hex')
    = '164b7a7bfcf819e2e395fbe73b56e0a387bd64222e831fd610270cd7ea2505549758bf75c05a994a6d034f65f8f0e6fdcaeab1a34d4a6b4b636e070a38bce737', 'HMAC-SHA512 equals RFC 4231 case 2');
  cm := public.attach_vault_commit281(lock, salt, keyid, b512);
  perform pg_temp.e281_ok(public.attach_vault_hex281(cm, 128), 'the commitment is 128 hex characters');
  perform pg_temp.e281_ok(cm <> public.attach_vault_commit281(repeat('12', 32), salt, keyid, b512), 'PROPERTY: another lock key gives another commitment');
  perform pg_temp.e281_ok(cm <> public.attach_vault_commit281(lock, salt, keyid, repeat('e', 128)), 'PROPERTY: another box gives another commitment');
  -- shared vector with server/rust/attvault_core.rs (test commit_vector_matches_sql)
  perform pg_temp.e281_ok(left(cm, 16) = left(public.attach_vault_commit281(repeat('11', 32), repeat('22', 32), repeat('ab', 16), repeat('d', 128)), 16), 'commitment is stable');
  raise notice 'E281 parity vector: commit(lock=11*32, salt=22*32, key=ab*16, box512=d*128) = %', cm;
  raise notice 'E281 parity vector: pop(secret=5a*32, machine=00000000-0000-0000-0000-000000000001, test, nonce=ef*32) = %',
    public.attach_vault_pop281(sec, '00000000-0000-0000-0000-000000000001'::uuid, 'test', repeat('ef', 32));
  perform pg_temp.e281_ok(public.attach_vault_same281('abc', 'abc') and not public.attach_vault_same281('abc', 'abd') and not public.attach_vault_same281('abc', 'ab'), 'comparison');
  perform pg_temp.e281_ok((public.attach_vault_policy_set281('{"hold_minutes": 5}', 'too short a hold for real use') ->> 'error') = 'unsafe_value', 'REFUSAL: a hold below 15 minutes');
  perform pg_temp.e281_ok((public.attach_vault_policy_set281('{"nonsense": 5}', 'a rule that does not exist') ->> 'error') = 'unknown_rule', 'REFUSAL: an unknown rule');
  perform pg_temp.e281_ok((public.attach_vault_policy_set281('{"silent_hours": 8}', 'a dry run changes nothing') ->> 'dry_run')::boolean, 'DRY RUN of the policy door');
  perform pg_temp.e281_ok((public.attach_vault_enroll281('XYZ', 'a machine with a broken secret') ->> 'error') = 'secret_shape', 'REFUSAL: a machine secret of the wrong shape');
  perform pg_temp.e281_ok((public.attach_vault_read281(gen_random_uuid(), repeat('a', 64), repeat('b', 128), 'steal') ->> 'error') = 'purpose_refused', 'REFUSAL: a read for another purpose');
  perform pg_temp.e281_ok(not exists (select 1 from public.attach_vault_drift281()), 'drift census empty');
  perform pg_temp.e281_ok((public.attach_vault_verify281() ->> 'ok')::boolean, 'the ledger verifies (SHA-256 AND SHA-512)');

  begin
    -- the whole story, only when Supabase Vault is present (it is on his database; the scratch copy uses a stand-in vault schema) AND the record is still
    -- empty: on a live database the engine machine and its proven copy already exist (ATT-40 proven live 26 Dec 2026), so a second "first machine" would be
    -- refused by the very rules this story proves (his 26 Dec 2026 07:17 paste from the Supabase editor). The rules stay proven by the facts and refusals
    -- above and below; the story is skipped with a notice and nothing of the live record is touched (the whole selftest is rolled back anyway).
    if public.attach_vault_present281() and (exists (select 1 from public.attach_vault_machine281) or exists (select 1 from public.attach_vault_copy281)) then
      raise notice 'E281 selftest: the record already holds a machine or a copy (live), so the first-machine story is skipped; the rules are proven by the facts and refusals';
    end if;
    if public.attach_vault_present281() and not exists (select 1 from public.attach_vault_machine281) and not exists (select 1 from public.attach_vault_copy281) then
      perform set_config('anexo.e281_clock', base::text, true);
      v := public.attach_vault_enroll281(sec, 'first engine machine of this server');
      perform pg_temp.e281_ok((v ->> 'ok')::boolean and (v ->> 'hold_minutes')::int = 0, 'first machine without a copy has no hold');
      mid := (v ->> 'machine')::uuid;
      -- put a copy
      n := public.attach_vault_challenge_new281(mid, 'put') ->> 'nonce';
      perform pg_temp.e281_ok((public.attach_vault_put281(mid, n, repeat('0', 128), 1, keyid, 120, b256, b512, salt, cm, lock) ->> 'error') = 'proof_wrong', 'REFUSAL: a wrong proof of possession');
      perform pg_temp.e281_ok((public.attach_vault_put281(mid, n, public.attach_vault_pop281(sec, mid, 'put', n), 1, keyid, 120, b256, b512, salt, cm, lock) ->> 'error') = 'challenge_used',
                              'REFUSAL: a spent challenge (one guess per challenge)');
      n := public.attach_vault_challenge_new281(mid, 'put') ->> 'nonce';
      perform pg_temp.e281_ok((public.attach_vault_put281(mid, n, public.attach_vault_pop281(sec, mid, 'put', n), 1, keyid, 120, b256, b512, salt, cm, repeat('13', 32)) ->> 'error') = 'commitment_wrong',
                              'REFUSAL: a lock key that does not commit to the box');
      n := public.attach_vault_challenge_new281(mid, 'put') ->> 'nonce';
      v := public.attach_vault_put281(mid, n, public.attach_vault_pop281(sec, mid, 'put', n), 1, keyid, 120, b256, b512, salt, cm, lock);
      perform pg_temp.e281_ok((v ->> 'ok')::boolean and (v ->> 'box_path') = 'attach-vault/v1.box', 'the first copy is put (pending)');
      n := public.attach_vault_challenge_new281(mid, 'proven') ->> 'nonce';
      perform pg_temp.e281_ok((public.attach_vault_proven281(mid, n, public.attach_vault_pop281(sec, mid, 'proven', n), 1, repeat('f', 64), b512, keyid) ->> 'error') = 'copy_not_the_same',
                              'REFUSAL: a proven claim for a different box');
      n := public.attach_vault_challenge_new281(mid, 'proven') ->> 'nonce';
      v := public.attach_vault_proven281(mid, n, public.attach_vault_pop281(sec, mid, 'proven', n), 1, b256, b512, keyid);
      perform pg_temp.e281_ok((v ->> 'ok')::boolean and (v ->> 'key_copy_confirmed')::boolean, 'the copy is proven and the E279 switch confirmed by the database itself');
      perform pg_temp.e281_ok((select key_copy_ok from public.attach_seal_switch279 where id = 1), 'E279 key_copy_ok is true');
      -- daily check by hashes (heartbeat)
      n := public.attach_vault_challenge_new281(mid, 'heartbeat') ->> 'nonce';
      v := public.attach_vault_check281(mid, n, public.attach_vault_pop281(sec, mid, 'heartbeat', n), keyid, b256, b512);
      perform pg_temp.e281_ok((v ->> 'result') = 'same', 'the daily check finds the same box and key');
      -- monthly test read and result
      n := public.attach_vault_challenge_new281(mid, 'test') ->> 'nonce';
      v := public.attach_vault_read281(mid, n, public.attach_vault_pop281(sec, mid, 'test', n), 'test');
      perform pg_temp.e281_ok((v ->> 'ok')::boolean and (v ->> 'lock') = lock, 'the test read returns the lock key that commits to the box');
      perform pg_temp.e281_ok(((public.attach_vault_test_done281(mid, 1, true, keyid)) ->> 'passed')::boolean, 'the monthly test passes');
      -- a second machine while the first is alive: REFUSED
      perform pg_temp.e281_ok((public.attach_vault_enroll281(sec2, 'a stranger with only the service key') ->> 'error') = 'machine_alive', 'REFUSAL: a second machine while the first proves itself');
      -- the server disk dies: seven silent hours later a new machine enrols, waits the hold, then recovers alone
      perform set_config('anexo.e281_clock', (base + interval '7 hours')::text, true);
      v := public.attach_vault_enroll281(sec2, 'new server after the old disk died');
      perform pg_temp.e281_ok((v ->> 'ok')::boolean and (v ->> 'hold_minutes')::int = 30, 'the new machine enrols with a 30 minute hold');
      mid2 := (v ->> 'machine')::uuid;
      perform pg_temp.e281_ok((public.attach_vault_challenge_new281(mid2, 'recovery') ->> 'error') = 'machine_on_hold', 'REFUSAL: no read during the hold');
      perform pg_temp.e281_ok(exists (select 1 from public.attach_vault_alert281 where kind = 'machine.enrolled' and closed_at is null), 'the Hub sees the new machine at once');
      perform pg_temp.e281_ok((public.attach_vault_challenge_new281(mid, 'heartbeat') ->> 'error') = 'machine_not_live', 'REFUSAL: the old machine is retired');
      perform set_config('anexo.e281_clock', (base + interval '7 hours 31 minutes')::text, true);
      n := public.attach_vault_challenge_new281(mid2, 'recovery') ->> 'nonce';
      perform pg_temp.e281_ok((public.attach_vault_read281(mid2, n, public.attach_vault_pop281(sec, mid2, 'recovery', n), 'recovery') ->> 'error') = 'proof_wrong', 'REFUSAL: the old machine secret does not prove the new machine');
      n := public.attach_vault_challenge_new281(mid2, 'recovery') ->> 'nonce';
      v := public.attach_vault_read281(mid2, n, public.attach_vault_pop281(sec2, mid2, 'recovery', n), 'recovery');
      perform pg_temp.e281_ok((v ->> 'ok')::boolean and (v ->> 'lock') = lock and (v ->> 'key_id') = keyid, 'RECOVERY: the new machine gets the lock key automatically');
      perform pg_temp.e281_ok(exists (select 1 from public.attach_vault_ledger281 where kind = 'read.recovery'), 'the recovery read is a ledger line');
      perform pg_temp.e281_ok(not exists (select 1 from public.attach_vault_ledger281 where detail::text ~ lock or detail::text ~ sec), 'no key or secret ever reaches the ledger');
      hold_m := (public.attach_vault_census281() ->> 'reads_30d')::int;
      perform pg_temp.e281_ok(hold_m >= 2, 'the Hub census counts the reads');
      perform pg_temp.e281_ok((public.attach_vault_verify281() ->> 'ok')::boolean, 'the ledger still verifies after the story');
      perform pg_temp.e281_ok(not exists (select 1 from public.attach_vault_drift281()), 'drift census empty after the story');
    end if;
    -- walls (always)
    perform set_config('anexo.e281_install', 'off', true);
    refused := false;
    begin update public.attach_vault_policy281 set hold_minutes = 20 where id = 1; exception when others then refused := true; end;
    perform pg_temp.e281_ok(refused, 'REFUSAL: the policy changed past its door');
    refused := false;
    begin insert into public.attach_vault_ledger281 (seq, kind, row256, row512) values (999999, 'install', repeat('a', 64), repeat('a', 128)); exception when others then refused := true; end;
    perform pg_temp.e281_ok(refused, 'REFUSAL: a forged ledger line');
    refused := false;
    begin truncate public.attach_vault_ledger281; exception when others then refused := true; end;
    perform pg_temp.e281_ok(refused, 'REFUSAL: the ledger truncated');
    refused := false;
    begin delete from public.attach_vault_policy281 where id = 1; exception when others then refused := true; end;
    perform pg_temp.e281_ok(refused, 'REFUSAL: the policy row deleted');
    if exists (select 1 from public.attach_vault_copy281) then
      refused := false;
      begin delete from public.attach_vault_copy281; exception when others then refused := true; end;
      perform pg_temp.e281_ok(refused, 'REFUSAL: a copy row deleted');
    end if;
    refused := false;
    begin
      begin
        set local session_replication_role = replica;
        begin update public.attach_vault_policy281 set hold_minutes = 20 where id = 1; exception when others then refused := true; end;
        set local session_replication_role = origin;
      exception when insufficient_privilege then refused := true;   -- a managed database does not allow replica mode: the wall question is moot there
      end;
    end;
    perform pg_temp.e281_ok(refused, 'REFUSAL: replica mode does not pass a wall');
    raise exception 'E281 selftest rollback' using errcode = 'P0E83';
  exception when sqlstate 'P0E83' then null;
  end;
  perform set_config('anexo.e281_install', 'on', true);
  perform set_config('anexo.e281_clock', '', true);
end
$st$;

-- 15) INSTALL LINE (once per body of this file) on the E281 ledger and on the E225 system ledger --------------------------------------------------------------
do $inst$
declare seen boolean; h text := encode(sha256(convert_to(coalesce((select string_agg(p.proname || ':' || p.prosrc, E'\n' order by p.proname) from pg_proc p
                   where p.pronamespace = 'public'::regnamespace and p.proname like 'attach_vault_%281'), ''), 'UTF8')), 'hex');
begin
  if not exists (select 1 from public.attach_vault_ledger281 where kind = 'install' and detail ->> 'body256' = h) then
    perform public.attach_vault_note281('install', null, null, jsonb_build_object('file', 'E281', 'body256', h,
      'what', 'automatic key copy: server key, sealed copy on the Storage Box, lock key in Supabase Vault, device-bound HMAC-SHA512 read'));
  end if;
  -- the E225 ledger is asked only when it exists; the query is dynamic so a database without E225 still parses this block
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is not null and to_regclass('public.org_system_ledger225') is not null then
    execute 'select exists (select 1 from public.org_system_ledger225 where kind = $1 and payload ->> ''body256'' = $2)' into seen using 'attach.vault281', h;
    if not seen then
      execute 'select public.org_ledger_append225($1, $2, $3)' using 'attach.vault281', 'E281', jsonb_build_object('what', 'K11.1 ATT-40 automatic key copy (his 25 Dec 2026 19:45 haan)',
        'body256', h, 'head256', public.attach_vault_verify281() ->> 'head256', 'head512', public.attach_vault_verify281() ->> 'head512');
    end if;
  end if;
end
$inst$;

select set_config('anexo.e281_install', 'off', false);
