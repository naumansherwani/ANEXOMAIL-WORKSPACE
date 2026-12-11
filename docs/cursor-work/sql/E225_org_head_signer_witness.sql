
-- E225 (phase BL-AWAM-ORG, sub-phase ORG-S2, SIDE: AWAM main line; his words 11 Dec 2026 19:59 to 20:06 PKT: S2 shuru kero, the Rust head signer and the witness programs on his own server and Storage Box; the most advanced SQL, web search, make the database iron; give the whole list to the gates; add SHA-512 where it is possible; review for loopholes and autofix).
-- =====================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: docs/cursor-work/sql/E224_org_atomic_doors.sql (org_chain_heads224, org_chain_cosigs224, org_witnesses224, org_head_publish224, org_head_cosign224, org_consistency_proof224,
--   org_anomaly_open224), sql/phase64_org_audit_ledger.sql (org_audit_chain, org_chain_append). Nothing of E224 is edited; E225 only ADDS (tables, columns, functions, guard triggers).
-- ADVANCE-RESEARCH: [BL-AWAM-ORG] checklist ORG-38..ORG-65. The idea is the C2SP tlog-cosignature / tlog-witness model (read 11 Dec 2026): a log owner publishes a signed head; independent witnesses sign "I saw this head" only after they checked
--   that it extends the head they saw before (RFC 9162 consistency); a cosigner never signs a smaller size; the signed statement carries a time. Here every signature is TWO signatures (Ed25519 AND ML-DSA-65). A witness can only be one of our
--   own servers or our own Storage Box (the zero-vendor rule of E224). Two different roots for one size are a SPLIT VIEW and are kept as evidence the moment a witness reports one. SHA-512 (his word): the Merkle tree stays SHA-256 because RFC 9162
--   says so, but everything around it that is a secret or a long-lived commitment also gets SHA-512: the system ledger is a double chain (SHA-256 AND SHA-512), every signed head gets a SHA-512 seal chain, every head key gets a SHA-512
--   fingerprint, and the witness token is stored only as a SHA-512 hash.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E225.sql
-- E225 (11 Dec 2026): HEAD SIGNER AND WITNESS SUPPORT. Additive only: no E224 object is dropped or changed; E224 itself stays exactly as it is.
--
-- FOUND (read in E224): (1) the database accepted any text as a signature and any text as a key id, so a bug or a hostile caller with the service role could publish a head nobody can verify; (2) nothing recorded WHICH keys may
--   sign heads, so a rotation or a stolen key left no trace; (3) a witness had no way to log in and no list of work: the cosign door took whatever the caller said; (4) the cosignature carried no time and no root, so a verifier could not
--   rebuild the signed text and a witness that saw a different root could not be told apart from one that saw the same; (5) nothing decided WHEN a head must be signed, or showed that the signer is late.
--
-- WHAT THIS FILE DOES:
--  1. SYSTEM LEDGER (org_system_ledger225): one append-only DOUBLE hash chain (SHA-256 and SHA-512) of every governance event of this subsystem: key registered or retired, witness token issued, quorum policy set, a witness login flood,
--     a split view. It is the log of the log. Both chains must verify.
--  2. HEAD KEY REGISTRY (org_head_keys225): the public keys that may sign company heads. The key id (first 8 bytes of SHA-256 over the Ed25519 key and the ML-DSA-65 key) and the full SHA-512 fingerprint are DERIVED by the database and
--     a constraint refuses any key row whose id or fingerprint does not match. Insert-only; the one allowed change is the retirement stamp; the last active key can never be retired.
--  3. HEAD GUARD (trigger on org_chain_heads224, ENABLE ALWAYS): a head is stored only if its key is registered and active and both signatures have the exact size of an Ed25519 signature (64 bytes) and of an ML-DSA-65 signature
--     (3309 bytes). The database cannot check a signature (the engine, the witnesses and the browser kernel do), but it refuses every value that cannot be one.
--  4. SHA-512 SEAL CHAIN (org_head_seals225, trigger on the heads table): every stored head gets a seal = SHA-512 over the previous seal and everything the head says (org, size, root, last hash, kid, both signatures). A witness
--     recomputes the seal from what it saw and compares: a second, independent hash family over every published head.
--  5. DUE LIST (oldest unsigned line first, so no company is starved) and CHAIN HASHES: the Rust signer asks which companies need a head, fetches the chain hashes, builds the Merkle root on its own and refuses to sign if its root and the
--     database root differ.
--  6. WITNESS LOGIN: a witness holds a random token; only the SHA-512 of it is stored (org_witness_tokens225, one active token per witness). The login answers the same "denied" for every failure (no name guessing), counts failures per
--     witness per minute and records a flood in the system ledger.
--  7. WITNESS FEED: for one witness, the heads it has not cosigned yet, each with the head it cosigned before, the RFC 9162 consistency proof between them, the SHA-512 seal, and every head key (so it can pin them).
--  8. COSIGN DOOR: the witness sends the root it saw, its time and both signatures. A different root than the published head = SPLIT VIEW: nothing is cosigned, the report is stored as evidence (at most three per witness and size), a
--     high alert opens in the company's alerts and the system ledger records it. Refused too: a retired witness, a wrong key fingerprint, a time more than 10 minutes off, a size that is not above everything this witness signed for the
--     company before (tree sizes never decrease), a second signature for the same head.
--  9. COSIGNATURE GUARD (trigger on org_chain_cosigs224, ENABLE ALWAYS): a cosignature needs its time and root, the root must equal the head root, the signature shapes must be exact, the time may not be in the future or before the head
--     existed, and the size must grow for that witness. The old E224 cosign door (no time, no root) can no longer store anything.
-- 10. QUORUM POLICY (append-only history) and the quorum answer none / partial / full; HEAD STATE and SIGNER HEALTH: the lag in lines, the age of the oldest unsigned line, witnesses that are behind, open split views.
-- 11. SELFTEST inside the file (a rolled-back sub-transaction) and CHECK_E225.sql (read only).
--
-- Needs E224 first: the file stops with a plain line if it is missing. Idempotent: run twice, same result. Every function is SECURITY DEFINER with a fixed search_path; only the service role can run the doors; the ledger append, the
-- scan helper and the guard functions are not executable even by the service role.
-- HONEST LIMITS: a database cannot verify a signature; the engine verifies witness signatures with the registered public keys before it calls the door, the witnesses verify head signatures with the keys they pinned, and the browser kernel will
-- verify both in the next sub-phase. The due scan reads every chain once per round (fine for hundreds of thousands of lines; a counter table is the next step if a company base grows past that).

do $$
begin
  if to_regclass('public.org_chain_heads224') is null or to_regclass('public.org_chain_cosigs224') is null or to_regclass('public.org_witnesses224') is null
     or to_regprocedure('public.org_head_publish224(uuid, integer, text, text, text, text)') is null
     or to_regprocedure('public.org_consistency_proof224(uuid, integer, integer)') is null
     or to_regprocedure('public.org_anomaly_open224(uuid, text, text, text, text)') is null then
    raise exception 'E225 needs E224 first (signed heads, witnesses, cosignatures and the consistency proof)';
  end if;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 0. SMALL TRIGGER FUNCTIONS shared by the append-only tables of this file
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- exact-length lowercase hex (the regular expression engine of PostgreSQL stops at 255 repetitions, so the long ML-DSA values are checked by length)
create or replace function public.org_hexlen225(p text, n integer) returns boolean
language sql immutable parallel safe set search_path = public, pg_temp as $$
  select p is not null and length(p) = n and p ~ '^[0-9a-f]+$';
$$;

create or replace function public.org_e225_frozen() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  raise exception 'this E225 table is append-only (% blocked)', tg_op using errcode = '42501';
end;
$$;

-- the only change a row may ever have: retired_at goes from null to a time
create or replace function public.org_e225_retire_only() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if tg_op = 'UPDATE' and old.retired_at is null and new.retired_at is not null and to_jsonb(new) - 'retired_at' = to_jsonb(old) - 'retired_at' then return new; end if;
  raise exception 'this E225 table only allows the one-time retirement stamp (% blocked)', tg_op using errcode = '42501';
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. SYSTEM LEDGER: the log of the log, a double hash chain
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.org_system_ledger225 (
  seq         bigint primary key check (seq > 0),
  kind        text not null check (kind ~ '^[a-z][a-z0-9_.]{2,63}$'),
  subject     text not null default '' check (length(subject) <= 200),
  payload     jsonb not null default '{}'::jsonb,
  prev_hash   text check (prev_hash is null or prev_hash ~ '^[0-9a-f]{64}$'),
  hash        text not null check (hash ~ '^[0-9a-f]{64}$'),
  prev_hash512 text check (prev_hash512 is null or prev_hash512 ~ '^[0-9a-f]{128}$'),
  hash512     text not null check (hash512 ~ '^[0-9a-f]{128}$'),
  created_at  timestamptz not null default clock_timestamp()
);
drop trigger if exists org_system_ledger225_frozen on public.org_system_ledger225;
create trigger org_system_ledger225_frozen before update or delete on public.org_system_ledger225 for each row execute function public.org_e225_frozen();
drop trigger if exists org_system_ledger225_notrunc on public.org_system_ledger225;
create trigger org_system_ledger225_notrunc before truncate on public.org_system_ledger225 for each statement execute function public.org_e225_frozen();
alter table public.org_system_ledger225 enable always trigger org_system_ledger225_frozen;
alter table public.org_system_ledger225 enable always trigger org_system_ledger225_notrunc;
alter table public.org_system_ledger225 enable row level security;
alter table public.org_system_ledger225 force row level security;
revoke all on public.org_system_ledger225 from public, anon, authenticated;
grant select on public.org_system_ledger225 to service_role;
revoke insert, update, delete, truncate, references, trigger on public.org_system_ledger225 from service_role;   -- only the SECURITY DEFINER append function writes
drop policy if exists org_system_ledger225_service on public.org_system_ledger225;
do $$ begin execute format('create policy org_system_ledger225_service on public.org_system_ledger225 for all to service_role, %I using (true) with check (true)', current_user); end $$;

-- the text both hashes cover (one text, two hash families)
create or replace function public.org_ledger_text225(p_prev text, p_seq bigint, p_kind text, p_subject text, p_payload jsonb, p_at timestamptz) returns text
language sql immutable set search_path = public, pg_temp as $$
  select concat_ws('|', coalesce(p_prev, ''), p_seq::text, p_kind, p_subject, p_payload::text, to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US'));
$$;

create or replace function public.org_ledger_append225(p_kind text, p_subject text, p_payload jsonb) returns bigint
language plpgsql security definer set search_path = public, pg_temp as $$
declare last_row public.org_system_ledger225; sq bigint; ts timestamptz := clock_timestamp(); pl jsonb := coalesce(p_payload, '{}'::jsonb); sj text := coalesce(p_subject, '');
begin
  perform pg_advisory_xact_lock(hashtextextended('org_system_ledger225', 0));
  select * into last_row from public.org_system_ledger225 x order by x.seq desc limit 1;
  sq := coalesce(last_row.seq, 0) + 1;
  insert into public.org_system_ledger225 (seq, kind, subject, payload, prev_hash, hash, prev_hash512, hash512, created_at)
  values (sq, p_kind, sj, pl, last_row.hash, encode(sha256(convert_to(public.org_ledger_text225(last_row.hash, sq, p_kind, sj, pl, ts), 'UTF8')), 'hex'),
          last_row.hash512, encode(sha512(convert_to(public.org_ledger_text225(last_row.hash512, sq, p_kind, sj, pl, ts), 'UTF8')), 'hex'), ts);
  return sq;
end;
$$;

create or replace function public.org_ledger_verify225() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r public.org_system_ledger225; prev text := null; prev5 text := null; n integer := 0; lastseq bigint := 0; bad text := null;
begin
  for r in select * from public.org_system_ledger225 x order by x.seq loop
    n := n + 1;
    if r.seq <> lastseq + 1 then bad := 'a line is missing before ' || r.seq; exit; end if;
    if r.prev_hash is distinct from prev or r.prev_hash512 is distinct from prev5 then bad := 'link broken at ' || r.seq; exit; end if;
    if r.hash <> encode(sha256(convert_to(public.org_ledger_text225(r.prev_hash, r.seq, r.kind, r.subject, r.payload, r.created_at), 'UTF8')), 'hex') then bad := 'SHA-256 hash wrong at ' || r.seq; exit; end if;
    if r.hash512 <> encode(sha512(convert_to(public.org_ledger_text225(r.prev_hash512, r.seq, r.kind, r.subject, r.payload, r.created_at), 'UTF8')), 'hex') then bad := 'SHA-512 hash wrong at ' || r.seq; exit; end if;
    prev := r.hash; prev5 := r.hash512; lastseq := r.seq;
  end loop;
  return jsonb_build_object('ok', bad is null, 'lines', n, 'head', prev, 'head512', prev5, 'problem', bad);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. HEAD KEY REGISTRY
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.org_head_keys225 (
  kid         text primary key check (kid ~ '^[0-9a-f]{16}$'),
  ed_pub      text not null,
  pq_pub      text not null,
  fp512       text not null,
  note        text not null default '' check (length(note) <= 200),
  ledger_seq  bigint not null,
  created_at  timestamptz not null default clock_timestamp(),
  retired_at  timestamptz,
  constraint org_head_keys225_shape check (case when ed_pub ~ '^[0-9a-f]{64}$' and public.org_hexlen225(pq_pub, 3904)
    then kid = encode(substring(sha256(decode(ed_pub, 'hex') || decode(pq_pub, 'hex')) from 1 for 8), 'hex')
         and fp512 = encode(sha512(decode(ed_pub, 'hex') || decode(pq_pub, 'hex')), 'hex')
    else false end)
);
drop trigger if exists org_head_keys225_guard on public.org_head_keys225;
create trigger org_head_keys225_guard before update or delete on public.org_head_keys225 for each row execute function public.org_e225_retire_only();
drop trigger if exists org_head_keys225_notrunc on public.org_head_keys225;
create trigger org_head_keys225_notrunc before truncate on public.org_head_keys225 for each statement execute function public.org_e225_frozen();
alter table public.org_head_keys225 enable always trigger org_head_keys225_guard;
alter table public.org_head_keys225 enable always trigger org_head_keys225_notrunc;
alter table public.org_head_keys225 enable row level security;
alter table public.org_head_keys225 force row level security;
revoke all on public.org_head_keys225 from public, anon, authenticated;
grant select on public.org_head_keys225 to service_role;
revoke insert, update, delete, truncate, references, trigger on public.org_head_keys225 from service_role;   -- written only by the doors below
drop policy if exists org_head_keys225_service on public.org_head_keys225;
do $$ begin execute format('create policy org_head_keys225_service on public.org_head_keys225 for all to service_role, %I using (true) with check (true)', current_user); end $$;

create or replace function public.org_head_key_register225(p_kid text, p_ed_pub text, p_pq_pub text, p_note text default '') returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare k text := lower(btrim(coalesce(p_kid, ''))); e text := lower(btrim(coalesce(p_ed_pub, ''))); q text := lower(btrim(coalesce(p_pq_pub, ''))); ex public.org_head_keys225; sq bigint; f5 text;
begin
  if e !~ '^[0-9a-f]{64}$' or not public.org_hexlen225(q, 3904) then return jsonb_build_object('ok', false, 'error', 'bad_key'); end if;
  if k !~ '^[0-9a-f]{16}$' or k <> encode(substring(sha256(decode(e, 'hex') || decode(q, 'hex')) from 1 for 8), 'hex') then return jsonb_build_object('ok', false, 'error', 'kid_mismatch'); end if;
  f5 := encode(sha512(decode(e, 'hex') || decode(q, 'hex')), 'hex');
  perform pg_advisory_xact_lock(hashtextextended('org_head_keys225', 0));
  select * into ex from public.org_head_keys225 x where x.kid = k;
  if found then
    if ex.ed_pub = e and ex.pq_pub = q then return jsonb_build_object('ok', true, 'existing', true, 'kid', k, 'fp512', ex.fp512, 'retired', ex.retired_at is not null); end if;
    return jsonb_build_object('ok', false, 'error', 'kid_taken');
  end if;
  sq := public.org_ledger_append225('head_key.registered', k, jsonb_build_object('ed_pub', e, 'fp512', f5, 'note', left(coalesce(p_note, ''), 200)));
  insert into public.org_head_keys225 (kid, ed_pub, pq_pub, fp512, note, ledger_seq) values (k, e, q, f5, left(coalesce(p_note, ''), 200), sq);
  return jsonb_build_object('ok', true, 'existing', false, 'kid', k, 'fp512', f5, 'ledger_seq', sq);
end;
$$;

create or replace function public.org_head_key_retire225(p_kid text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare k text := lower(btrim(coalesce(p_kid, ''))); ex public.org_head_keys225;
begin
  perform pg_advisory_xact_lock(hashtextextended('org_head_keys225', 0));
  select * into ex from public.org_head_keys225 x where x.kid = k;
  if not found then return jsonb_build_object('ok', false, 'error', 'key_not_found'); end if;
  if ex.retired_at is not null then return jsonb_build_object('ok', false, 'error', 'already_retired'); end if;
  if not exists (select 1 from public.org_head_keys225 x where x.kid <> k and x.retired_at is null) then return jsonb_build_object('ok', false, 'error', 'last_active_key'); end if;
  perform public.org_ledger_append225('head_key.retired', k, jsonb_build_object('fp512', ex.fp512));
  update public.org_head_keys225 set retired_at = clock_timestamp() where kid = k;
  return jsonb_build_object('ok', true, 'kid', k);
end;
$$;

-- every key ever registered (public keys only), newest first: the browser and the witnesses pin them from here
create or replace function public.org_head_keys_list225() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_agg(jsonb_build_object('kid', k.kid, 'ed_pub', k.ed_pub, 'pq_pub', k.pq_pub, 'fp512', k.fp512, 'created_at', k.created_at, 'retired_at', k.retired_at, 'ledger_seq', k.ledger_seq) order by k.created_at desc), '[]'::jsonb)
    from public.org_head_keys225 k;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. HEAD GUARD AND THE PUBLISH DOOR THAT ANSWERS WITH A PLAIN CODE
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_head_insert_guard225() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare k public.org_head_keys225;
begin
  select * into k from public.org_head_keys225 x where x.kid = new.kid;
  if not found then raise exception 'org head refused: the key % is not registered', new.kid using errcode = '23514'; end if;
  if k.retired_at is not null then raise exception 'org head refused: the key % is retired', new.kid using errcode = '23514'; end if;
  if new.ed_sig !~ '^[0-9a-f]{128}$' or not public.org_hexlen225(new.pq_sig, 6618) then raise exception 'org head refused: a signature does not have the size of an Ed25519 or an ML-DSA-65 signature' using errcode = '23514'; end if;
  return new;
end;
$$;
drop trigger if exists org_head_insert_guard225 on public.org_chain_heads224;
create trigger org_head_insert_guard225 before insert on public.org_chain_heads224 for each row execute function public.org_head_insert_guard225();
alter table public.org_chain_heads224 enable always trigger org_head_insert_guard225;

create or replace function public.org_head_publish225(p_org uuid, p_tree_size integer, p_root text, p_kid text, p_ed_sig text, p_pq_sig text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare k public.org_head_keys225;
begin
  select * into k from public.org_head_keys225 x where x.kid = lower(btrim(coalesce(p_kid, '')));
  if not found then return jsonb_build_object('ok', false, 'error', 'key_not_registered'); end if;
  if k.retired_at is not null then return jsonb_build_object('ok', false, 'error', 'key_retired'); end if;
  if lower(btrim(coalesce(p_ed_sig, ''))) !~ '^[0-9a-f]{128}$' or not public.org_hexlen225(lower(btrim(coalesce(p_pq_sig, ''))), 6618) then return jsonb_build_object('ok', false, 'error', 'bad_signature_shape'); end if;
  return public.org_head_publish224(p_org, p_tree_size, lower(btrim(coalesce(p_root, ''))), k.kid, lower(btrim(p_ed_sig)), lower(btrim(p_pq_sig)));
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. SHA-512 SEAL CHAIN OVER THE PUBLISHED HEADS
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.org_head_seals225 (
  head_id      uuid primary key references public.org_chain_heads224 (id),
  org_id       uuid not null,
  tree_size    integer not null check (tree_size > 0),
  prev_seal512 text check (prev_seal512 is null or prev_seal512 ~ '^[0-9a-f]{128}$'),
  seal512      text not null check (seal512 ~ '^[0-9a-f]{128}$'),
  created_at   timestamptz not null default clock_timestamp(),
  unique (org_id, tree_size)
);
drop trigger if exists org_head_seals225_frozen on public.org_head_seals225;
create trigger org_head_seals225_frozen before update or delete on public.org_head_seals225 for each row execute function public.org_e225_frozen();
drop trigger if exists org_head_seals225_notrunc on public.org_head_seals225;
create trigger org_head_seals225_notrunc before truncate on public.org_head_seals225 for each statement execute function public.org_e225_frozen();
alter table public.org_head_seals225 enable always trigger org_head_seals225_frozen;
alter table public.org_head_seals225 enable always trigger org_head_seals225_notrunc;
alter table public.org_head_seals225 enable row level security;
alter table public.org_head_seals225 force row level security;
revoke all on public.org_head_seals225 from public, anon, authenticated;
grant select on public.org_head_seals225 to service_role;
revoke insert, update, delete, truncate, references, trigger on public.org_head_seals225 from service_role;
drop policy if exists org_head_seals225_service on public.org_head_seals225;
do $$ begin execute format('create policy org_head_seals225_service on public.org_head_seals225 for all to service_role, %I using (true) with check (true)', current_user); end $$;

-- the ONE text the seal covers (the Rust side builds the same text: orghead_core::seal_text)
create or replace function public.org_head_seal_text225(p_prev text, p_org uuid, p_size integer, p_root text, p_last text, p_kid text, p_ed text, p_pq text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select concat_ws('|', 'anexo-org-seal512-v1', coalesce(p_prev, ''), p_org::text, p_size::text, p_root, p_last, p_kid, p_ed, p_pq);
$$;

create or replace function public.org_head_seal_make225() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare prev text;
begin
  select s.seal512 into prev from public.org_head_seals225 s where s.org_id = new.org_id order by s.tree_size desc limit 1;
  insert into public.org_head_seals225 (head_id, org_id, tree_size, prev_seal512, seal512)
  values (new.id, new.org_id, new.tree_size, prev, encode(sha512(convert_to(public.org_head_seal_text225(prev, new.org_id, new.tree_size, new.root, new.last_hash, new.kid, new.ed_sig, new.pq_sig), 'UTF8')), 'hex'));
  return new;
end;
$$;
drop trigger if exists org_head_seal_make225 on public.org_chain_heads224;
create trigger org_head_seal_make225 after insert on public.org_chain_heads224 for each row execute function public.org_head_seal_make225();
alter table public.org_chain_heads224 enable always trigger org_head_seal_make225;

-- heads that were stored before this file existed get their seals now, oldest first (none exist on a new install)
do $$
declare h record; prev text;
begin
  for h in select x.* from public.org_chain_heads224 x where not exists (select 1 from public.org_head_seals225 s where s.head_id = x.id) order by x.org_id, x.tree_size loop
    select s.seal512 into prev from public.org_head_seals225 s where s.org_id = h.org_id order by s.tree_size desc limit 1;
    insert into public.org_head_seals225 (head_id, org_id, tree_size, prev_seal512, seal512)
    values (h.id, h.org_id, h.tree_size, prev, encode(sha512(convert_to(public.org_head_seal_text225(prev, h.org_id, h.tree_size, h.root, h.last_hash, h.kid, h.ed_sig, h.pq_sig), 'UTF8')), 'hex'));
  end loop;
end $$;

create or replace function public.org_head_seals_verify225(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare h public.org_chain_heads224; s public.org_head_seals225; prev text := null; n integer := 0; bad text := null;
begin
  for h in select * from public.org_chain_heads224 x where x.org_id = p_org order by x.tree_size loop
    n := n + 1;
    select * into s from public.org_head_seals225 y where y.head_id = h.id;
    if not found then bad := 'no seal for size ' || h.tree_size; exit; end if;
    if s.prev_seal512 is distinct from prev then bad := 'seal link broken at size ' || h.tree_size; exit; end if;
    if s.seal512 <> encode(sha512(convert_to(public.org_head_seal_text225(prev, h.org_id, h.tree_size, h.root, h.last_hash, h.kid, h.ed_sig, h.pq_sig), 'UTF8')), 'hex') then bad := 'seal wrong at size ' || h.tree_size; exit; end if;
    prev := s.seal512;
  end loop;
  return jsonb_build_object('ok', bad is null, 'heads', n, 'head_seal512', prev, 'problem', bad);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. WHO NEEDS A HEAD (oldest unsigned line first), AND THE CHAIN HASHES
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_unsigned_scan225() returns table (org_id uuid, n integer, signed integer, first_unsigned timestamptz)
language sql stable security definer set search_path = public, pg_temp as $$
  select o.org_id, o.n, coalesce(h.tree_size, 0)::integer, u.created_at
    from (select c.org_id, count(*)::integer as n from public.org_audit_chain c where c.org_id is not null group by c.org_id) o
    left join lateral (select x.tree_size from public.org_chain_heads224 x where x.org_id = o.org_id order by x.tree_size desc limit 1) h on true
    left join lateral (select c.created_at from public.org_audit_chain c where c.org_id = o.org_id and c.seq = coalesce(h.tree_size, 0) + 1) u on true
   where o.n > coalesce(h.tree_size, 0);
$$;

create or replace function public.org_head_due225(p_min_age_s integer default 120, p_max_lines integer default 50, p_limit integer default 50) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare out jsonb := '[]'::jsonb; r record; lim integer := least(greatest(coalesce(p_limit, 50), 1), 200); maxl integer := greatest(coalesce(p_max_lines, 50), 1); mina integer := greatest(coalesce(p_min_age_s, 120), 0);
begin
  for r in select * from public.org_unsigned_scan225() s
            where (s.n - s.signed) >= maxl or (s.first_unsigned is not null and clock_timestamp() - s.first_unsigned >= make_interval(secs => mina))
            order by s.first_unsigned nulls last, s.org_id
            limit lim
  loop
    out := out || jsonb_build_object('org', r.org_id, 'size', r.n, 'signed_size', r.signed, 'unsigned', r.n - r.signed, 'oldest_unsigned_at', r.first_unsigned,
             'last_hash', (select c.hash from public.org_audit_chain c where c.org_id = r.org_id and c.seq = r.n), 'root', public.org_merkle_root224(r.org_id, r.n));
  end loop;
  return out;
end;
$$;

-- the leaf hashes of one chain up to a size (the signer builds the Merkle root itself and compares); sizes above 50000 are refused, the same ceiling as the proofs
create or replace function public.org_chain_hashes225(p_org uuid, p_size integer) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare cnt integer; hs text[];
begin
  if p_org is null or p_size is null or p_size < 1 or p_size > 50000 then return jsonb_build_object('ok', false, 'error', 'bad_size'); end if;
  select count(*) into cnt from public.org_audit_chain c where c.org_id = p_org;
  if p_size > cnt then return jsonb_build_object('ok', false, 'error', 'bad_size'); end if;
  select array_agg(x.hash order by x.seq) into hs from (select c.hash, c.seq from public.org_audit_chain c where c.org_id = p_org order by c.seq limit p_size) x;
  return jsonb_build_object('ok', true, 'size', p_size, 'hashes', to_jsonb(hs));
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. COSIGNATURE COLUMNS, GUARD, SPLIT-VIEW EVIDENCE
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
alter table public.org_chain_cosigs224 add column if not exists signed_at bigint;
alter table public.org_chain_cosigs224 add column if not exists root text;

create or replace function public.org_cosig_insert_guard225() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare h public.org_chain_heads224; prior integer;
begin
  if new.signed_at is null or new.root is null then raise exception 'cosignature refused: it needs its time and the root it saw' using errcode = '23514'; end if;
  if new.ed_sig !~ '^[0-9a-f]{128}$' or not public.org_hexlen225(new.pq_sig, 6618) then raise exception 'cosignature refused: a signature does not have the size of an Ed25519 or an ML-DSA-65 signature' using errcode = '23514'; end if;
  select * into h from public.org_chain_heads224 x where x.id = new.head_id;
  if not found or h.org_id <> new.org_id or h.tree_size <> new.tree_size then raise exception 'cosignature refused: it does not belong to that head' using errcode = '23514'; end if;
  if new.root <> h.root then raise exception 'cosignature refused: its root differs from the head root (a split view is reported through org_head_cosign225)' using errcode = '23514'; end if;
  if new.signed_at > extract(epoch from clock_timestamp())::bigint + 120 then raise exception 'cosignature refused: its time is in the future' using errcode = '23514'; end if;
  if new.signed_at < extract(epoch from h.created_at)::bigint - 120 then raise exception 'cosignature refused: it was signed before the head existed' using errcode = '23514'; end if;
  select max(s.tree_size) into prior from public.org_chain_cosigs224 s where s.witness = new.witness and s.org_id = new.org_id;
  if prior is not null and new.tree_size <= prior then raise exception 'cosignature refused: a witness never signs a size that is not above its last one' using errcode = '23514'; end if;
  return new;
end;
$$;
drop trigger if exists org_cosig_insert_guard225 on public.org_chain_cosigs224;
create trigger org_cosig_insert_guard225 before insert on public.org_chain_cosigs224 for each row execute function public.org_cosig_insert_guard225();
alter table public.org_chain_cosigs224 enable always trigger org_cosig_insert_guard225;

create table if not exists public.org_split_view225 (
  id          uuid primary key default gen_random_uuid(),
  org_id      uuid not null,
  tree_size   integer not null check (tree_size > 0),
  witness     text not null references public.org_witnesses224 (witness),
  head_root   text not null check (head_root ~ '^[0-9a-f]{64}$'),
  seen_root   text not null check (seen_root ~ '^[0-9a-f]{64}$' and seen_root <> head_root),
  signed_at   bigint not null,
  ed_sig      text not null check (ed_sig ~ '^[0-9a-f]{128}$'),
  pq_sig      text not null check (public.org_hexlen225(pq_sig, 6618)),
  ledger_seq  bigint not null,
  created_at  timestamptz not null default clock_timestamp()
);
create index if not exists org_split_view225_org_idx on public.org_split_view225 (org_id, created_at desc);
drop trigger if exists org_split_view225_frozen on public.org_split_view225;
create trigger org_split_view225_frozen before update or delete on public.org_split_view225 for each row execute function public.org_e225_frozen();
drop trigger if exists org_split_view225_notrunc on public.org_split_view225;
create trigger org_split_view225_notrunc before truncate on public.org_split_view225 for each statement execute function public.org_e225_frozen();
alter table public.org_split_view225 enable always trigger org_split_view225_frozen;
alter table public.org_split_view225 enable always trigger org_split_view225_notrunc;
alter table public.org_split_view225 enable row level security;
alter table public.org_split_view225 force row level security;
revoke all on public.org_split_view225 from public, anon, authenticated;
grant select on public.org_split_view225 to service_role;
revoke insert, update, delete, truncate, references, trigger on public.org_split_view225 from service_role;
drop policy if exists org_split_view225_service on public.org_split_view225;
do $$ begin execute format('create policy org_split_view225_service on public.org_split_view225 for all to service_role, %I using (true) with check (true)', current_user); end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. WITNESS TOKENS (SHA-512 hash only), LOGIN, FAILURE COUNTER
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.org_witness_tokens225 (
  id          uuid primary key default gen_random_uuid(),
  witness     text not null references public.org_witnesses224 (witness),
  token_hash  text not null check (token_hash ~ '^[0-9a-f]{128}$'),
  ledger_seq  bigint not null,
  created_at  timestamptz not null default clock_timestamp(),
  retired_at  timestamptz
);
create unique index if not exists org_witness_tokens225_one_active on public.org_witness_tokens225 (witness) where retired_at is null;
drop trigger if exists org_witness_tokens225_guard on public.org_witness_tokens225;
create trigger org_witness_tokens225_guard before update or delete on public.org_witness_tokens225 for each row execute function public.org_e225_retire_only();
drop trigger if exists org_witness_tokens225_notrunc on public.org_witness_tokens225;
create trigger org_witness_tokens225_notrunc before truncate on public.org_witness_tokens225 for each statement execute function public.org_e225_frozen();
alter table public.org_witness_tokens225 enable always trigger org_witness_tokens225_guard;
alter table public.org_witness_tokens225 enable always trigger org_witness_tokens225_notrunc;
alter table public.org_witness_tokens225 enable row level security;
alter table public.org_witness_tokens225 force row level security;
revoke all on public.org_witness_tokens225 from public, anon, authenticated, service_role;   -- not even the service role reads the token hashes: only the doors below
drop policy if exists org_witness_tokens225_service on public.org_witness_tokens225;
do $$ begin execute format('create policy org_witness_tokens225_service on public.org_witness_tokens225 for all to %I using (true) with check (true)', current_user); end $$;

create table if not exists public.org_witness_auth_fail225 (
  witness  text not null,
  bucket   timestamptz not null,
  n        integer not null check (n > 0),
  primary key (witness, bucket)
);
create or replace function public.org_e225_counter_only() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if tg_op = 'UPDATE' and new.n = old.n + 1 and new.witness = old.witness and new.bucket = old.bucket then return new; end if;
  raise exception 'the failure counter only counts up by one (% blocked)', tg_op using errcode = '42501';
end;
$$;
drop trigger if exists org_witness_auth_fail225_guard on public.org_witness_auth_fail225;
create trigger org_witness_auth_fail225_guard before update or delete on public.org_witness_auth_fail225 for each row execute function public.org_e225_counter_only();
drop trigger if exists org_witness_auth_fail225_notrunc on public.org_witness_auth_fail225;
create trigger org_witness_auth_fail225_notrunc before truncate on public.org_witness_auth_fail225 for each statement execute function public.org_e225_frozen();
alter table public.org_witness_auth_fail225 enable always trigger org_witness_auth_fail225_guard;
alter table public.org_witness_auth_fail225 enable always trigger org_witness_auth_fail225_notrunc;
alter table public.org_witness_auth_fail225 enable row level security;
alter table public.org_witness_auth_fail225 force row level security;
revoke all on public.org_witness_auth_fail225 from public, anon, authenticated, service_role;
drop policy if exists org_witness_auth_fail225_service on public.org_witness_auth_fail225;
do $$ begin execute format('create policy org_witness_auth_fail225_service on public.org_witness_auth_fail225 for all to %I using (true) with check (true)', current_user); end $$;

create or replace function public.org_witness_token_issue225(p_witness text, p_token_hash text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare w text := lower(btrim(coalesce(p_witness, ''))); h text := lower(btrim(coalesce(p_token_hash, ''))); wt public.org_witnesses224; sq bigint;
begin
  if h !~ '^[0-9a-f]{128}$' then return jsonb_build_object('ok', false, 'error', 'bad_token_hash'); end if;
  perform pg_advisory_xact_lock(hashtextextended('org_witness_tokens225:' || w, 0));
  select * into wt from public.org_witnesses224 x where x.witness = w;
  if not found then return jsonb_build_object('ok', false, 'error', 'witness_not_found'); end if;
  if wt.retired_at is not null then return jsonb_build_object('ok', false, 'error', 'witness_retired'); end if;
  if exists (select 1 from public.org_witness_tokens225 t where t.witness = w and t.token_hash = h) then return jsonb_build_object('ok', false, 'error', 'token_reused'); end if;
  update public.org_witness_tokens225 set retired_at = clock_timestamp() where witness = w and retired_at is null;
  sq := public.org_ledger_append225('witness.token_issued', w, jsonb_build_object('kind', wt.kind, 'host', wt.host));
  insert into public.org_witness_tokens225 (witness, token_hash, ledger_seq) values (w, h, sq);
  return jsonb_build_object('ok', true, 'witness', w, 'ledger_seq', sq);
end;
$$;

-- the same "denied" for an unknown witness, a retired one, no token and a wrong token: nothing tells a stranger which names exist. The hash is compared, never the token; the hash of a guess
-- shares no prefix with the stored hash in a way an attacker can steer, so a plain comparison leaks nothing useful.
create or replace function public.org_witness_authenticate225(p_witness text, p_token_hash text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare w text := lower(btrim(coalesce(p_witness, ''))); h text := lower(btrim(coalesce(p_token_hash, ''))); wt public.org_witnesses224; good boolean; recent integer; b timestamptz := date_trunc('minute', clock_timestamp());
begin
  select * into wt from public.org_witnesses224 x where x.witness = w;
  if not found or wt.retired_at is not null then return jsonb_build_object('ok', false, 'error', 'denied'); end if;
  select exists (select 1 from public.org_witness_tokens225 t where t.witness = w and t.retired_at is null and t.token_hash = h) into good;
  if good then return jsonb_build_object('ok', true, 'witness', w, 'kind', wt.kind, 'host', wt.host, 'key_fp', wt.key_fp); end if;
  insert into public.org_witness_auth_fail225 (witness, bucket, n) values (w, b, 1)
    on conflict (witness, bucket) do update set n = public.org_witness_auth_fail225.n + 1;
  select coalesce(sum(f.n), 0)::integer into recent from public.org_witness_auth_fail225 f where f.witness = w and f.bucket >= b - interval '4 minutes';
  if recent >= 20 and not exists (select 1 from public.org_system_ledger225 l where l.kind = 'witness.auth_flood' and l.subject = w and l.created_at > clock_timestamp() - interval '5 minutes') then
    perform public.org_ledger_append225('witness.auth_flood', w, jsonb_build_object('failures_in_5_minutes', recent));
  end if;
  return jsonb_build_object('ok', false, 'error', 'denied');
end;
$$;

-- the registered public keys of one witness (the engine verifies a cosignature with them before it calls the cosign door)
create or replace function public.org_witness_keys225(p_witness text) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select jsonb_build_object('witness', w.witness, 'kind', w.kind, 'host', w.host, 'key_fp', w.key_fp, 'ed_pub', w.ed_pub, 'pq_pub', w.pq_pub, 'retired', w.retired_at is not null)
                     from public.org_witnesses224 w where w.witness = lower(btrim(coalesce(p_witness, '')))), 'null'::jsonb);
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. QUORUM POLICY AND ANSWER
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.org_quorum_policy225 (
  seq           bigint primary key check (seq > 0),
  min_total     integer not null check (min_total between 1 and 10),
  require_kinds text[] not null default '{}' check (require_kinds <@ array['own_server', 'storage_box']::text[]),
  note          text not null default '' check (length(note) <= 200),
  ledger_seq    bigint not null,
  created_at    timestamptz not null default clock_timestamp()
);
drop trigger if exists org_quorum_policy225_frozen on public.org_quorum_policy225;
create trigger org_quorum_policy225_frozen before update or delete on public.org_quorum_policy225 for each row execute function public.org_e225_frozen();
drop trigger if exists org_quorum_policy225_notrunc on public.org_quorum_policy225;
create trigger org_quorum_policy225_notrunc before truncate on public.org_quorum_policy225 for each statement execute function public.org_e225_frozen();
alter table public.org_quorum_policy225 enable always trigger org_quorum_policy225_frozen;
alter table public.org_quorum_policy225 enable always trigger org_quorum_policy225_notrunc;
alter table public.org_quorum_policy225 enable row level security;
alter table public.org_quorum_policy225 force row level security;
revoke all on public.org_quorum_policy225 from public, anon, authenticated;
grant select on public.org_quorum_policy225 to service_role;
revoke insert, update, delete, truncate, references, trigger on public.org_quorum_policy225 from service_role;
drop policy if exists org_quorum_policy225_service on public.org_quorum_policy225;
do $$ begin execute format('create policy org_quorum_policy225_service on public.org_quorum_policy225 for all to service_role, %I using (true) with check (true)', current_user); end $$;

create or replace function public.org_quorum_policy_set225(p_min_total integer, p_require_kinds text[] default '{}', p_note text default '') returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare sq bigint; ps bigint; kinds text[] := coalesce(p_require_kinds, '{}');
begin
  if p_min_total is null or p_min_total < 1 or p_min_total > 10 then return jsonb_build_object('ok', false, 'error', 'bad_min_total'); end if;
  if not (kinds <@ array['own_server', 'storage_box']::text[]) then return jsonb_build_object('ok', false, 'error', 'witness_kind_not_own'); end if;
  if p_min_total < coalesce(array_length(kinds, 1), 0) then return jsonb_build_object('ok', false, 'error', 'min_total_below_required_kinds'); end if;
  perform pg_advisory_xact_lock(hashtextextended('org_quorum_policy225', 0));
  select coalesce(max(x.seq), 0) + 1 into ps from public.org_quorum_policy225 x;
  sq := public.org_ledger_append225('quorum.policy_set', ps::text, jsonb_build_object('min_total', p_min_total, 'require_kinds', to_jsonb(kinds), 'note', left(coalesce(p_note, ''), 200)));
  insert into public.org_quorum_policy225 (seq, min_total, require_kinds, note, ledger_seq) values (ps, p_min_total, kinds, left(coalesce(p_note, ''), 200), sq);
  return jsonb_build_object('ok', true, 'seq', ps);
end;
$$;

-- the first policy: ONE witness is enough until his own policy says more (the Storage Box witness may not exist yet); recorded in the ledger like every later change
do $$
begin
  if not exists (select 1 from public.org_quorum_policy225) then
    perform public.org_quorum_policy_set225(1, '{}'::text[], 'first policy at install: one witness');
  end if;
end $$;

create or replace function public.org_head_quorum225(p_org uuid, p_tree_size integer default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare sz integer := p_tree_size; pol public.org_quorum_policy225; n integer; kinds text[]; status text; ws jsonb; own integer; box integer;
begin
  if sz is null then select max(h.tree_size) into sz from public.org_chain_heads224 h where h.org_id = p_org; end if;
  select * into pol from public.org_quorum_policy225 x order by x.seq desc limit 1;
  if sz is null then
    return jsonb_build_object('tree_size', null, 'count', 0, 'status', 'none', 'min_total', pol.min_total, 'require_kinds', to_jsonb(pol.require_kinds), 'by_kind', jsonb_build_object('own_server', 0, 'storage_box', 0), 'witnesses', '[]'::jsonb);
  end if;
  select count(*)::integer, coalesce(array_agg(distinct w.kind), '{}'), count(*) filter (where w.kind = 'own_server')::integer, count(*) filter (where w.kind = 'storage_box')::integer,
         coalesce(jsonb_agg(jsonb_build_object('witness', s.witness, 'kind', w.kind, 'host', w.host, 'key_fp', s.key_fp, 'signed_at', s.signed_at, 'root', s.root, 'ed_sig', s.ed_sig, 'pq_sig', s.pq_sig) order by s.witness), '[]'::jsonb)
    into n, kinds, own, box, ws
    from public.org_chain_cosigs224 s join public.org_witnesses224 w on w.witness = s.witness
   where s.org_id = p_org and s.tree_size = sz and w.retired_at is null and s.signed_at is not null;
  status := case when n = 0 then 'none' when n >= pol.min_total and pol.require_kinds <@ kinds then 'full' else 'partial' end;
  return jsonb_build_object('tree_size', sz, 'count', n, 'status', status, 'min_total', pol.min_total, 'require_kinds', to_jsonb(pol.require_kinds),
    'by_kind', jsonb_build_object('own_server', own, 'storage_box', box), 'witnesses', ws);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. WITNESS FEED AND THE COSIGN DOOR
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_witness_feed225(p_witness text, p_limit integer default 20) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare w text := lower(btrim(coalesce(p_witness, ''))); wt public.org_witnesses224; lim integer := least(greatest(coalesce(p_limit, 20), 1), 50); out jsonb := '[]'::jsonb; r record; prev record; proof jsonb; sl public.org_head_seals225;
begin
  select * into wt from public.org_witnesses224 x where x.witness = w;
  if not found or wt.retired_at is not null then return jsonb_build_object('ok', false, 'error', 'denied'); end if;
  for r in
    select h.* from public.org_chain_heads224 h
     where h.tree_size = (select max(x.tree_size) from public.org_chain_heads224 x where x.org_id = h.org_id)
       and not exists (select 1 from public.org_chain_cosigs224 s where s.org_id = h.org_id and s.witness = w and s.tree_size >= h.tree_size)
     order by h.created_at, h.org_id
     limit lim
  loop
    select s.tree_size, s.root into prev from public.org_chain_cosigs224 s where s.org_id = r.org_id and s.witness = w and s.signed_at is not null order by s.tree_size desc limit 1;
    proof := null;
    if prev.tree_size is not null then proof := public.org_consistency_proof224(r.org_id, prev.tree_size, r.tree_size); end if;
    select * into sl from public.org_head_seals225 y where y.head_id = r.id;
    out := out || jsonb_build_object('org', r.org_id,
      'head', jsonb_build_object('tree_size', r.tree_size, 'root', r.root, 'last_hash', r.last_hash, 'kid', r.kid, 'ed_sig', r.ed_sig, 'pq_sig', r.pq_sig, 'head_hash', r.head_hash, 'created_at', r.created_at,
                                 'seal512', sl.seal512, 'prev_seal512', sl.prev_seal512),
      'prev', case when prev.tree_size is null then null else jsonb_build_object('tree_size', prev.tree_size, 'root', prev.root) end,
      'proof', case when proof is null then null else jsonb_build_object('ok', coalesce((proof ->> 'ok')::boolean, false), 'path', coalesce(proof -> 'path', '[]'::jsonb), 'error', proof ->> 'error', 'first_root', proof ->> 'first_root', 'second_root', proof ->> 'second_root') end);
  end loop;
  return jsonb_build_object('ok', true, 'witness', w, 'kind', wt.kind, 'key_fp', wt.key_fp, 'now', extract(epoch from clock_timestamp())::bigint, 'keys', public.org_head_keys_list225(), 'heads', out);
end;
$$;

create or replace function public.org_head_cosign225(p_org uuid, p_tree_size integer, p_witness text, p_key_fp text, p_signed_at bigint, p_root text, p_ed_sig text, p_pq_sig text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare w text := lower(btrim(coalesce(p_witness, ''))); wt public.org_witnesses224; h public.org_chain_heads224; rt text := lower(btrim(coalesce(p_root, ''))); es text := lower(btrim(coalesce(p_ed_sig, ''))); ps text := lower(btrim(coalesce(p_pq_sig, '')));
        nowe bigint := extract(epoch from clock_timestamp())::bigint; sq bigint; prior integer; known integer;
begin
  if p_org is null or p_tree_size is null or p_signed_at is null then return jsonb_build_object('ok', false, 'error', 'bad_input'); end if;
  perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || p_org::text, 0));
  select * into wt from public.org_witnesses224 x where x.witness = w;
  if not found then return jsonb_build_object('ok', false, 'error', 'witness_not_allowed'); end if;
  if wt.retired_at is not null then return jsonb_build_object('ok', false, 'error', 'witness_retired'); end if;
  if lower(btrim(coalesce(p_key_fp, ''))) is distinct from wt.key_fp then return jsonb_build_object('ok', false, 'error', 'witness_key_mismatch'); end if;
  if rt !~ '^[0-9a-f]{64}$' or es !~ '^[0-9a-f]{128}$' or not public.org_hexlen225(ps, 6618) then return jsonb_build_object('ok', false, 'error', 'bad_signature_shape'); end if;
  if abs(nowe - p_signed_at) > 600 then return jsonb_build_object('ok', false, 'error', 'bad_time'); end if;
  select * into h from public.org_chain_heads224 x where x.org_id = p_org and x.tree_size = p_tree_size;
  if not found then return jsonb_build_object('ok', false, 'error', 'head_not_found'); end if;
  -- SPLIT VIEW: the witness saw another root for this size than the published head. Nothing is cosigned; its signed statement is kept as evidence (at most three per witness and size) and the company is told once.
  if rt <> h.root then
    select count(*)::integer into known from public.org_split_view225 v where v.org_id = p_org and v.tree_size = p_tree_size and v.witness = w;
    if known >= 3 or exists (select 1 from public.org_split_view225 v where v.org_id = p_org and v.tree_size = p_tree_size and v.witness = w and v.seen_root = rt) then
      return jsonb_build_object('ok', false, 'error', 'split_view', 'recorded', known > 0, 'again', true);
    end if;
    sq := public.org_ledger_append225('split_view.reported', p_org::text, jsonb_build_object('tree_size', p_tree_size, 'witness', w, 'head_root', h.root, 'seen_root', rt));
    insert into public.org_split_view225 (org_id, tree_size, witness, head_root, seen_root, signed_at, ed_sig, pq_sig, ledger_seq) values (p_org, p_tree_size, w, h.root, rt, p_signed_at, es, ps, sq);
    if not exists (select 1 from public.org_split_view225 v where v.org_id = p_org and v.tree_size = p_tree_size and v.witness <> w) and known = 0 then
      perform public.org_anomaly_open224(p_org, 'split_view', 'high', null, 'witness ' || w || ' saw another root than the published head at size ' || p_tree_size);
    end if;
    return jsonb_build_object('ok', false, 'error', 'split_view', 'recorded', true, 'again', false);
  end if;
  if exists (select 1 from public.org_chain_cosigs224 s where s.head_id = h.id and s.witness = w) then return jsonb_build_object('ok', false, 'error', 'witness_already_signed'); end if;
  select max(s.tree_size) into prior from public.org_chain_cosigs224 s where s.org_id = p_org and s.witness = w;
  if prior is not null and p_tree_size <= prior then return jsonb_build_object('ok', false, 'error', 'witness_size_decreases'); end if;
  insert into public.org_chain_cosigs224 (head_id, org_id, tree_size, witness, key_fp, ed_sig, pq_sig, signed_at, root) values (h.id, p_org, h.tree_size, w, wt.key_fp, es, ps, p_signed_at, rt);
  return jsonb_build_object('ok', true, 'tree_size', h.tree_size, 'witness', w, 'kind', wt.kind, 'quorum', public.org_head_quorum225(p_org, h.tree_size));
end;
$$;

create or replace function public.org_split_view_list225(p_org uuid, p_limit integer default 50) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_agg(to_jsonb(v) - 'ledger_seq' order by v.created_at desc), '[]'::jsonb)
    from (select * from public.org_split_view225 x where x.org_id = p_org order by x.created_at desc limit least(greatest(coalesce(p_limit, 50), 1), 200)) v;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. HEAD STATE (what a company screen needs) AND SIGNER HEALTH (what an operator needs)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_head_state225(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare cnt integer; hd public.org_chain_heads224; first_unsigned timestamptz; kr boolean := null;
begin
  select count(*)::integer into cnt from public.org_audit_chain c where c.org_id = p_org;
  select * into hd from public.org_chain_heads224 x where x.org_id = p_org order by x.tree_size desc limit 1;
  if hd.id is not null then select (y.retired_at is not null) into kr from public.org_head_keys225 y where y.kid = hd.kid; end if;
  select c.created_at into first_unsigned from public.org_audit_chain c where c.org_id = p_org and c.seq = coalesce(hd.tree_size, 0) + 1;
  return jsonb_build_object('chain_size', cnt, 'signed_size', coalesce(hd.tree_size, 0), 'unsigned', cnt - coalesce(hd.tree_size, 0),
    'oldest_unsigned_age_s', case when first_unsigned is null then null else extract(epoch from clock_timestamp() - first_unsigned)::bigint end,
    'head', case when hd.id is null then null else jsonb_build_object('tree_size', hd.tree_size, 'root', hd.root, 'kid', hd.kid, 'created_at', hd.created_at, 'key_retired', coalesce(kr, false)) end,
    'quorum', public.org_head_quorum225(p_org, null), 'split_views', (select count(*) from public.org_split_view225 v where v.org_id = p_org),
    'heads_verdict', public.org_heads_verify224(p_org), 'seals_verdict', public.org_head_seals_verify225(p_org));
end;
$$;

create or replace function public.org_signer_health225() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare lag integer; oldest bigint; lastat timestamptz;
begin
  select count(*)::integer, max(extract(epoch from clock_timestamp() - s.first_unsigned)::bigint) into lag, oldest from public.org_unsigned_scan225() s;
  select max(h.created_at) into lastat from public.org_chain_heads224 h;
  return jsonb_build_object('orgs_lagging', coalesce(lag, 0), 'oldest_unsigned_age_s', oldest, 'last_head_at', lastat,
    'active_keys', (select count(*) from public.org_head_keys225 k where k.retired_at is null),
    'active_witnesses', (select count(*) from public.org_witnesses224 w where w.retired_at is null),
    'witness_behind', coalesce((select jsonb_object_agg(w.witness, b.n)
                                  from public.org_witnesses224 w
                                  cross join lateral (select count(*) as n from public.org_chain_heads224 h
                                                       where h.tree_size = (select max(x.tree_size) from public.org_chain_heads224 x where x.org_id = h.org_id)
                                                         and not exists (select 1 from public.org_chain_cosigs224 s where s.org_id = h.org_id and s.witness = w.witness and s.tree_size >= h.tree_size)) b
                                 where w.retired_at is null), '{}'::jsonb),
    'split_views', (select count(*) from public.org_split_view225), 'ledger', public.org_ledger_verify225());
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. RIGHTS: only the service role can run the doors; nobody (not even the service role) can run the ledger append, the scan helper or the guard functions
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $$
declare f text;
begin
  foreach f in array array[
    'org_ledger_verify225()', 'org_head_key_register225(text, text, text, text)', 'org_head_key_retire225(text)', 'org_head_keys_list225()', 'org_head_publish225(uuid, integer, text, text, text, text)',
    'org_head_seals_verify225(uuid)', 'org_head_due225(integer, integer, integer)', 'org_chain_hashes225(uuid, integer)', 'org_witness_token_issue225(text, text)', 'org_witness_authenticate225(text, text)',
    'org_witness_keys225(text)', 'org_quorum_policy_set225(integer, text[], text)', 'org_head_quorum225(uuid, integer)', 'org_witness_feed225(text, integer)',
    'org_head_cosign225(uuid, integer, text, text, bigint, text, text, text)', 'org_split_view_list225(uuid, integer)', 'org_head_state225(uuid)', 'org_signer_health225()'] loop
    execute format('revoke all on function public.%s from public, anon, authenticated', f);
    execute format('grant execute on function public.%s to service_role', f);
  end loop;
  foreach f in array array['org_ledger_append225(text, text, jsonb)', 'org_ledger_text225(text, bigint, text, text, jsonb, timestamptz)', 'org_head_insert_guard225()', 'org_cosig_insert_guard225()',
    'org_head_seal_make225()', 'org_head_seal_text225(text, uuid, integer, text, text, text, text, text)', 'org_unsigned_scan225()', 'org_e225_frozen()', 'org_e225_retire_only()', 'org_e225_counter_only()'] loop
    execute format('revoke all on function public.%s from public, anon, authenticated, service_role', f);
  end loop;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 12. SELFTEST (everything inside a sub-transaction that is rolled back). Signatures are dummy hex of the exact size: the database cannot check a signature, it checks every other rule.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $$
declare
  o uuid := gen_random_uuid(); ed text := repeat('ab', 32); pq text := repeat('cd', 1952); k1 text; k2 text; ed2 text := repeat('12', 32); pq2 text := repeat('34', 1952);
  es text := repeat('e1', 64); ps text := repeat('f2', 3309); r jsonb; root1 text; root7 text; i integer; w1 text := 'selftest-a.anexomail.com'; w2 text := 'selftest-b.your-storagebox.de';
  tok text := 'wt1.' || repeat('a1', 32); tok2 text := 'wt1.' || repeat('b2', 32); fp1 text := repeat('7c', 16); fp2 text := repeat('8d', 16); nowe bigint := extract(epoch from clock_timestamp())::bigint;
  seen text := repeat('9', 64); sv integer; fed jsonb; pth jsonb; h1 text; h2 text; el jsonb;
begin
  begin
    k1 := encode(substring(sha256(decode(ed, 'hex') || decode(pq, 'hex')) from 1 for 8), 'hex');
    k2 := encode(substring(sha256(decode(ed2, 'hex') || decode(pq2, 'hex')) from 1 for 8), 'hex');
    h1 := encode(sha512(convert_to(tok, 'UTF8')), 'hex'); h2 := encode(sha512(convert_to(tok2, 'UTF8')), 'hex');

    -- KEYS: derived id and SHA-512 fingerprint, idempotent, wrong id, the last active key, rotation
    r := public.org_head_key_register225('0000000000000000', ed, pq, 'bad id'); if (r ->> 'error') is distinct from 'kid_mismatch' then raise exception 'E225 selftest: a wrong key id was accepted: %', r; end if;
    r := public.org_head_key_register225(k1, 'ab', pq, ''); if (r ->> 'error') is distinct from 'bad_key' then raise exception 'E225 selftest: a short key was accepted: %', r; end if;
    r := public.org_head_key_register225(k1, ed, pq, 'selftest key'); if not (r ->> 'ok')::boolean or (r ->> 'existing')::boolean or (r ->> 'fp512') <> encode(sha512(decode(ed, 'hex') || decode(pq, 'hex')), 'hex') then raise exception 'E225 selftest: key register: %', r; end if;
    r := public.org_head_key_register225(k1, ed, pq, 'again'); if not (r ->> 'ok')::boolean or not (r ->> 'existing')::boolean then raise exception 'E225 selftest: key register is not idempotent: %', r; end if;
    r := public.org_head_key_retire225(k1); if (r ->> 'error') is distinct from 'last_active_key' then raise exception 'E225 selftest: the last active key was retired: %', r; end if;
    r := public.org_head_key_register225(k2, ed2, pq2, 'rotation key'); if not (r ->> 'ok')::boolean then raise exception 'E225 selftest: second key: %', r; end if;
    r := public.org_head_key_retire225(k2); if not (r ->> 'ok')::boolean then raise exception 'E225 selftest: a key could not be retired while another is active: %', r; end if;
    if not (public.org_ledger_verify225() ->> 'ok')::boolean then raise exception 'E225 selftest: the system ledger does not verify: %', public.org_ledger_verify225(); end if;

    -- A CHAIN OF 3 LINES: due list, hashes
    for i in 1..3 loop perform public.org_chain_append('selftest', 'e225.line' || i, null, null, o); end loop;
    fed := public.org_head_due225(0, 50, 50);
    if not exists (select 1 from jsonb_array_elements(fed) e where (e ->> 'org')::uuid = o and (e ->> 'size')::int = 3 and (e ->> 'unsigned')::int = 3) then raise exception 'E225 selftest: the due list does not show the company: %', fed; end if;
    r := public.org_chain_hashes225(o, 4); if (r ->> 'error') is distinct from 'bad_size' then raise exception 'E225 selftest: hashes above the chain: %', r; end if;
    r := public.org_chain_hashes225(o, 3); if jsonb_array_length(r -> 'hashes') <> 3 then raise exception 'E225 selftest: hashes: %', r; end if;
    root1 := public.org_merkle_root224(o, 1);

    -- THE HEAD GUARD: unregistered key, retired key, wrong signature size, the E224 door cannot get round it, then the real thing
    r := public.org_head_publish225(o, 1, root1, '2222222222222222', es, ps); if (r ->> 'error') is distinct from 'key_not_registered' then raise exception 'E225 selftest: unregistered key: %', r; end if;
    r := public.org_head_publish225(o, 1, root1, k2, es, ps); if (r ->> 'error') is distinct from 'key_retired' then raise exception 'E225 selftest: retired key: %', r; end if;
    r := public.org_head_publish225(o, 1, root1, k1, 'abcd', ps); if (r ->> 'error') is distinct from 'bad_signature_shape' then raise exception 'E225 selftest: short signature: %', r; end if;
    begin perform public.org_head_publish224(o, 1, root1, k1, 'abcd', ps); raise exception 'E225 selftest: the E224 door stored a short signature'; exception when check_violation then null; end;
    begin perform public.org_head_publish224(o, 1, root1, '2222222222222222', es, ps); raise exception 'E225 selftest: the E224 door stored an unregistered key'; exception when check_violation then null; end;
    r := public.org_head_publish225(o, 1, root1, k1, es, ps); if not (r ->> 'ok')::boolean then raise exception 'E225 selftest: publish: %', r; end if;
    r := public.org_head_state225(o); if (r ->> 'signed_size')::int <> 1 or (r ->> 'unsigned')::int <> 2 or (r -> 'quorum' ->> 'status') <> 'none' or not (r -> 'seals_verdict' ->> 'ok')::boolean then raise exception 'E225 selftest: state: %', r; end if;
    if (select count(*) from public.org_head_seals225 where org_id = o) <> 1 then raise exception 'E225 selftest: the head got no SHA-512 seal'; end if;

    -- WITNESSES: registry, token (SHA-512 hash only), login, failures, flood, rotation
    r := public.org_witness_register224(w1, 'own_server', w1, fp1, repeat('ab', 32), 'pqpub'); if not (r ->> 'ok')::boolean then raise exception 'E225 selftest: witness register: %', r; end if;
    r := public.org_witness_register224(w2, 'storage_box', w2, fp2, repeat('ab', 32), 'pqpub'); if not (r ->> 'ok')::boolean then raise exception 'E225 selftest: witness 2 register: %', r; end if;
    r := public.org_witness_token_issue225(w1, 'zz'); if (r ->> 'error') is distinct from 'bad_token_hash' then raise exception 'E225 selftest: bad token hash: %', r; end if;
    r := public.org_witness_token_issue225(w1, encode(sha256(convert_to(tok, 'UTF8')), 'hex')); if (r ->> 'error') is distinct from 'bad_token_hash' then raise exception 'E225 selftest: a SHA-256 token hash was accepted: %', r; end if;
    r := public.org_witness_token_issue225(w1, h1); if not (r ->> 'ok')::boolean then raise exception 'E225 selftest: token issue: %', r; end if;
    r := public.org_witness_authenticate225(w1, h1); if not (r ->> 'ok')::boolean or (r ->> 'kind') <> 'own_server' then raise exception 'E225 selftest: login: %', r; end if;
    r := public.org_witness_authenticate225(w1, encode(sha512(convert_to('wrong', 'UTF8')), 'hex')); if (r ->> 'error') is distinct from 'denied' then raise exception 'E225 selftest: wrong token: %', r; end if;
    r := public.org_witness_authenticate225('nobody.anexomail.com', h1); if (r ->> 'error') is distinct from 'denied' then raise exception 'E225 selftest: unknown witness: %', r; end if;
    if (select coalesce(sum(n), 0) from public.org_witness_auth_fail225 where witness = w1) <> 1 or exists (select 1 from public.org_witness_auth_fail225 where witness = 'nobody.anexomail.com') then raise exception 'E225 selftest: failure counter'; end if;
    for i in 1..22 loop perform public.org_witness_authenticate225(w1, encode(sha512(convert_to('guess' || i, 'UTF8')), 'hex')); end loop;
    if (select count(*) from public.org_system_ledger225 l where l.kind = 'witness.auth_flood' and l.subject = w1) <> 1 then raise exception 'E225 selftest: the login flood was not recorded exactly once'; end if;
    r := public.org_witness_token_issue225(w1, h2); if not (r ->> 'ok')::boolean then raise exception 'E225 selftest: token rotation: %', r; end if;
    r := public.org_witness_authenticate225(w1, h1); if (r ->> 'error') is distinct from 'denied' then raise exception 'E225 selftest: an old token still works: %', r; end if;
    r := public.org_witness_authenticate225(w1, h2); if not (r ->> 'ok')::boolean then raise exception 'E225 selftest: the new token: %', r; end if;
    r := public.org_witness_keys225(w1); if (r ->> 'key_fp') <> fp1 or (r ->> 'ed_pub') is null then raise exception 'E225 selftest: witness keys: %', r; end if;

    -- FEED AND COSIGN: first head
    fed := public.org_witness_feed225(w1, 20);
    select e into el from jsonb_array_elements(fed -> 'heads') e where (e ->> 'org')::uuid = o;
    if not (fed ->> 'ok')::boolean or el is null or (el -> 'prev') <> 'null'::jsonb or jsonb_array_length(fed -> 'keys') < 2 or (el -> 'head' ->> 'seal512') !~ '^[0-9a-f]{128}$' then raise exception 'E225 selftest: first feed: %', left(el::text, 400); end if;
    r := public.org_head_cosign225(o, 1, w1, repeat('00', 16), nowe, root1, es, ps); if (r ->> 'error') is distinct from 'witness_key_mismatch' then raise exception 'E225 selftest: wrong fingerprint: %', r; end if;
    r := public.org_head_cosign225(o, 1, w1, fp1, nowe - 5000, root1, es, ps); if (r ->> 'error') is distinct from 'bad_time' then raise exception 'E225 selftest: old time: %', r; end if;
    r := public.org_head_cosign225(o, 1, w1, fp1, nowe, root1, 'abcd', ps); if (r ->> 'error') is distinct from 'bad_signature_shape' then raise exception 'E225 selftest: short cosignature: %', r; end if;
    r := public.org_head_cosign225(o, 2, w1, fp1, nowe, root1, es, ps); if (r ->> 'error') is distinct from 'head_not_found' then raise exception 'E225 selftest: a size without a head: %', r; end if;
    r := public.org_head_cosign225(o, 1, 'stranger.example.com', fp1, nowe, root1, es, ps); if (r ->> 'error') is distinct from 'witness_not_allowed' then raise exception 'E225 selftest: a stranger cosigned: %', r; end if;
    r := public.org_head_cosign225(o, 1, w1, fp1, nowe, root1, es, ps); if not (r ->> 'ok')::boolean or (r -> 'quorum' ->> 'status') <> 'full' then raise exception 'E225 selftest: cosign: %', r; end if;
    r := public.org_head_cosign225(o, 1, w1, fp1, nowe, root1, es, ps); if (r ->> 'error') is distinct from 'witness_already_signed' then raise exception 'E225 selftest: a second cosignature: %', r; end if;
    fed := public.org_witness_feed225(w1, 20); if exists (select 1 from jsonb_array_elements(fed -> 'heads') e where (e ->> 'org')::uuid = o) then raise exception 'E225 selftest: the feed still lists a cosigned head'; end if;
    r := public.org_quorum_policy_set225(2, array['storage_box'], 'selftest'); if not (r ->> 'ok')::boolean then raise exception 'E225 selftest: policy: %', r; end if;
    r := public.org_head_quorum225(o, 1); if (r ->> 'status') <> 'partial' or (r ->> 'count')::int <> 1 then raise exception 'E225 selftest: policy partial: %', r; end if;
    r := public.org_quorum_policy_set225(1, array['own_server', 'storage_box'], 'selftest'); if (r ->> 'error') is distinct from 'min_total_below_required_kinds' then raise exception 'E225 selftest: policy below kinds: %', r; end if;
    r := public.org_quorum_policy_set225(3, array['cloud'], 'selftest'); if (r ->> 'error') is distinct from 'witness_kind_not_own' then raise exception 'E225 selftest: foreign kind in policy: %', r; end if;

    -- SECOND HEAD with a consistency proof
    for i in 4..7 loop perform public.org_chain_append('selftest', 'e225.line' || i, null, null, o); end loop;
    root7 := public.org_merkle_root224(o, 7);
    r := public.org_head_publish225(o, 7, root7, k1, es, ps); if not (r ->> 'ok')::boolean then raise exception 'E225 selftest: second publish: %', r; end if;
    if not (public.org_head_seals_verify225(o) ->> 'ok')::boolean or (select count(*) from public.org_head_seals225 where org_id = o) <> 2 then raise exception 'E225 selftest: seal chain: %', public.org_head_seals_verify225(o); end if;
    fed := public.org_witness_feed225(w1, 20);
    select e into el from jsonb_array_elements(fed -> 'heads') e where (e ->> 'org')::uuid = o;
    if el is null or (el -> 'prev' ->> 'tree_size')::int <> 1 or not (el -> 'proof' ->> 'ok')::boolean or jsonb_array_length(el -> 'proof' -> 'path') < 1
       or (el -> 'head' ->> 'prev_seal512') is null then raise exception 'E225 selftest: feed with a proof: %', left(el::text, 400); end if;
    pth := el -> 'proof' -> 'path';
    if not public.org_consistency_verify224(1, 7, root1, root7, array(select jsonb_array_elements_text(pth))) then raise exception 'E225 selftest: the feed proof does not verify'; end if;

    -- SPLIT VIEW: the witness saw another root for size 7
    r := public.org_head_cosign225(o, 7, w1, fp1, nowe, seen, es, ps); if (r ->> 'error') is distinct from 'split_view' or not (r ->> 'recorded')::boolean or (r ->> 'again')::boolean then raise exception 'E225 selftest: split view: %', r; end if;
    r := public.org_head_cosign225(o, 7, w1, fp1, nowe, seen, es, ps); if not (r ->> 'again')::boolean then raise exception 'E225 selftest: the same split view was recorded twice: %', r; end if;
    for i in 1..5 loop perform public.org_head_cosign225(o, 7, w1, fp1, nowe, repeat(to_hex(i), 64), es, ps); end loop;
    select count(*) into sv from public.org_split_view225 where org_id = o; if sv <> 3 then raise exception 'E225 selftest: % split view rows (the cap is three per witness and size)', sv; end if;
    if jsonb_array_length(public.org_split_view_list225(o, 10)) <> 3 then raise exception 'E225 selftest: split view list'; end if;
    if (select count(*) from public.org_chain_cosigs224 where org_id = o and tree_size = 7) <> 0 then raise exception 'E225 selftest: a split view stored a cosignature'; end if;
    r := public.org_head_cosign225(o, 7, w1, fp1, nowe, root7, es, ps); if not (r ->> 'ok')::boolean then raise exception 'E225 selftest: cosign after a split view report: %', r; end if;
    r := public.org_head_cosign225(o, 1, w1, fp1, nowe, root1, es, ps); if (r ->> 'error') is null then raise exception 'E225 selftest: a witness went back to a smaller size: %', r; end if;
    -- the Storage Box witness signs size 7, then tries to go back to size 1: refused (tree sizes never decrease); the policy "two witnesses, one of them a storage box" is now met
    r := public.org_head_cosign225(o, 7, w2, fp2, nowe, root7, es, ps); if not (r ->> 'ok')::boolean or (r -> 'quorum' ->> 'status') <> 'full' or (r -> 'quorum' -> 'by_kind' ->> 'storage_box')::int <> 1 then raise exception 'E225 selftest: storage box cosign: %', r; end if;
    r := public.org_head_cosign225(o, 1, w2, fp2, nowe, root1, es, ps); if (r ->> 'error') is distinct from 'witness_size_decreases' then raise exception 'E225 selftest: the storage box witness went back: %', r; end if;

    -- THE COSIGNATURE GUARD stops every direct insert that skips the door, and the old E224 door is dead
    begin
      insert into public.org_chain_cosigs224 (head_id, org_id, tree_size, witness, key_fp, ed_sig, pq_sig) select hh.id, hh.org_id, hh.tree_size, w2, fp2, es, ps from public.org_chain_heads224 hh where hh.org_id = o and hh.tree_size = 1;
      raise exception 'E225 selftest: a cosignature without time and root was stored';
    exception when check_violation then null; end;
    begin perform public.org_head_cosign224(o, 1, w2, fp2, es, ps); raise exception 'E225 selftest: the old E224 cosign door still stores'; exception when check_violation then null; end;
    begin
      insert into public.org_chain_cosigs224 (head_id, org_id, tree_size, witness, key_fp, ed_sig, pq_sig, signed_at, root) select hh.id, hh.org_id, hh.tree_size, w2, fp2, es, ps, nowe, repeat('5', 64) from public.org_chain_heads224 hh where hh.org_id = o and hh.tree_size = 7;
      raise exception 'E225 selftest: a cosignature with a different root was stored';
    exception when check_violation then null; end;

    -- STATE, HEALTH, LEDGER, SEALS
    r := public.org_signer_health225(); if (r ->> 'split_views')::int < 3 or (r ->> 'active_witnesses')::int < 2 or (r ->> 'active_keys')::int < 1 then raise exception 'E225 selftest: health: %', r; end if;
    r := public.org_head_state225(o); if (r ->> 'signed_size')::int <> 7 or (r ->> 'unsigned')::int <> 0 or (r ->> 'split_views')::int <> 3 or not (r -> 'seals_verdict' ->> 'ok')::boolean or not (r -> 'heads_verdict' ->> 'ok')::boolean then raise exception 'E225 selftest: head state: %', r; end if;
    if not (public.org_ledger_verify225() ->> 'ok')::boolean then raise exception 'E225 selftest: the ledger does not verify at the end'; end if;

    -- ATTACKS ON THE TABLES (as the owner running this file, the guard triggers still hold because they are ENABLE ALWAYS)
    begin update public.org_system_ledger225 set kind = 'x.hacked' where seq = 1; raise exception 'E225 selftest: the system ledger could be changed'; exception when insufficient_privilege then null; end;
    begin delete from public.org_split_view225; raise exception 'E225 selftest: split view evidence could be deleted'; exception when insufficient_privilege then null; end;
    begin update public.org_quorum_policy225 set min_total = 9; raise exception 'E225 selftest: the quorum history could be changed'; exception when insufficient_privilege then null; end;
    begin update public.org_head_seals225 set seal512 = repeat('0', 128); raise exception 'E225 selftest: a seal could be changed'; exception when insufficient_privilege then null; end;
    begin update public.org_head_keys225 set ed_pub = repeat('00', 32) where kid = k1; raise exception 'E225 selftest: a registered key could be changed'; exception when insufficient_privilege then null; end;
    begin delete from public.org_head_keys225 where kid = k1; raise exception 'E225 selftest: a registered key could be deleted'; exception when insufficient_privilege then null; end;
    begin insert into public.org_head_keys225 (kid, ed_pub, pq_pub, fp512, ledger_seq) values ('1111111111111111', ed, pq, repeat('0', 128), 1); raise exception 'E225 selftest: a key row with a wrong id was stored'; exception when check_violation then null; end;
    begin update public.org_witness_tokens225 set token_hash = repeat('0', 128) where witness = w1; raise exception 'E225 selftest: a token hash could be changed'; exception when insufficient_privilege then null; end;
    begin update public.org_witness_auth_fail225 set n = 100 where witness = w1; raise exception 'E225 selftest: the failure counter could be set'; exception when insufficient_privilege then null; end;

    -- TAMPER DETECTION: the guards are switched off inside this rolled-back sub-transaction, one stored value is changed, and each verifier must notice
    alter table public.org_system_ledger225 disable trigger org_system_ledger225_frozen;
    update public.org_system_ledger225 set hash512 = repeat('0', 128) where seq = 2;
    r := public.org_ledger_verify225(); if (r ->> 'ok')::boolean or (r ->> 'problem') not like 'SHA-512 hash wrong%' then raise exception 'E225 selftest: a changed SHA-512 ledger hash went unnoticed: %', r; end if;
    alter table public.org_system_ledger225 enable always trigger org_system_ledger225_frozen;
    alter table public.org_head_seals225 disable trigger org_head_seals225_frozen;
    update public.org_head_seals225 set seal512 = repeat('0', 128) where org_id = o and tree_size = 7;
    r := public.org_head_seals_verify225(o); if (r ->> 'ok')::boolean then raise exception 'E225 selftest: a changed seal went unnoticed: %', r; end if;
    alter table public.org_head_seals225 enable always trigger org_head_seals225_frozen;
    raise exception 'E225_SELFTEST_ROLLBACK';
  exception when others then
    if sqlerrm <> 'E225_SELFTEST_ROLLBACK' then raise; end if;
  end;
  raise notice 'E225 selftest passed (keys, heads, seals, witnesses, split view, quorum, ledger, table attacks)';
end $$;
