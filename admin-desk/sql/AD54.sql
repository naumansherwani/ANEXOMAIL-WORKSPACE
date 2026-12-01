
-- AD54 = AD01..AD53 CARRIED FORWARD (builds on AD53 bridge tables, AD52, AD01 laws).
-- AD54 (phase BL-29CC1-D2, SIDE: ADMIN DESK, his order 1 Dec 2026 21:26): the SQL half of the Rust bridge door. NEW file; AD53 is untouched. Desk tables only (fadm_*), the desk_app role; NEVER a founder table, key or code (Desk Isolation law).
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS:
--   1) desk.fadm_bridge_key_fp(key_id): the fingerprint of a LIVE registered bridge key, so the Rust door can bind the two public keys of a request to the registered key (fingerprint = SHA-256(domain || Ed25519 public key || ML-DSA-65 public key), computed in Rust). A retired, unknown or malformed key id, or a bridge that is OFF, gets NULL (least information).
--   2) desk.fadm_bridge_reply (append-only, SHA-256 hash chain, advisory-locked): the Desk's OWN record of every answer the door gave: the digest of the answer, the digest of the request signature base, and the digests of the Desk's TWO answer signatures (Ed25519 and ML-DSA-65, which must differ). One reply per crossing, the crossing must exist and must carry the same key id. The Founder side keeps the mirror image in E210 (fbridge_crossing), so the two ledgers can be reconciled row by row.
--   3) desk.fadm_bridge_reply_note(...): the one writer of that table (desk_app door). desk.fadm_bridge_reply_verify(): recomputes the whole reply chain. desk.fadm_bridge_reply_gap(owner): the owner's read of crossings that never got a reply (the door failed after the crossing was written), counts and words only.
--   4) ledger kind bridge.reply (closed detail: outcome word only).
--   5) RULE 52 HYBRID IN THE ROW: the reply row records BOTH signature digests of the REQUEST (Ed25519 and ML-DSA-65) and BOTH of the ANSWER, the composite algorithm name id-MLDSA65-Ed25519-SHA512 and three flags ed_ok, pq_ok, echo_ok; the table CHECK refuses a row unless all three are true (IETF LAMPS composite rule: valid only if BOTH verify) and the four signature digests are pairwise different.
--   6) RFC 9162 MERKLE TREE over the reply chain (leaf = SHA-256(0x00 || row_hash), node = SHA-256(0x01 || l || r)): bridge_mth, bridge_path, bridge_inclusion_verify (the verifier of section 2.1.3.2), doors fadm_bridge_reply_root and fadm_bridge_reply_proof.
--   7) SIGNED TREE HEADS: fadm_bridge_reply_head (append-only, size + chain head + Merkle root) and fadm_bridge_reply_head_attest (append-only, Desk hybrid attestation digests, CHECK ed_ok AND pq_ok), doors head_take / head_attest / head_audit (every stored root is recomputed from the real rows, every head must be attested).
-- ADVANCE-RESEARCH: [BL-29CC1-D2] docs/claude/anexomail-command-center/admin-desk/ALL-PHASES-IN-ORDER-24NOV.md "BL-29CC1-D2" + D2-BL-29CC1-FEATURE-CHECKLIST-01DEC.md (D2-8, D2-11, D2-13): RFC 9421 keyid bound to a registered key, composite ML-DSA-65 + Ed25519 (a hybrid is valid only if BOTH verify, so both signature digests are recorded), IETF WIMSE wimse-req-nonce (the reply belongs to one request: the reply row is keyed by the request nonce hash), RFC 9162 style append-only hash chain, OWASP Logging (the crossing is written BEFORE the effect by AD53, the reply AFTER it by this file, so a gap is visible), PostgreSQL practice: SECURITY DEFINER with pinned search_path, forced RLS, REVOKE PUBLIC, advisory transaction lock, UNIQUE as the one-reply guard.
-- SCHEMA-FIRST: read before writing: AD53 (fadm_bridge_crossing with its UNIQUE nonce_hash, fadm_bridge_key with fingerprint + retired_at, fadm_bridge_on(), bridge_append_only(), the selftest pattern copied here), AD01 (fadm_owner role owner|agent, fadm_audit), AD02 (fadm_ledger_kind closed list).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD54-check.sql
-- WHAT IT NEVER DOES: it never stores a key, a signature, a nonce or a count: only SHA-256 digests, ids and closed words. It never verifies a signature itself: the Rust door does, SQL records that it was done.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the three doors, never a table right. PUBLIC has nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the digests are what the Rust door reports; a hostile Desk binary could lie, which is why the Founder side keeps its own chain (E210) and compares.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_bridge_crossing') IS NULL OR to_regclass('desk.fadm_bridge_key') IS NULL OR to_regprocedure('desk.fadm_bridge_on()') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL THEN
    RAISE EXCEPTION 'AD54 needs AD53 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('bridge.reply', 'info', 'BL-29CC1-D2 AD54: the Rust bridge door answered a crossing and recorded the digests of the answer (outcome word only)'),
  ('ad54.selftest', 'info', 'AD54')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE KEY FINGERPRINT DOOR -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_key_fp(p_key_id text) RETURNS bytea LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT k.fingerprint FROM desk.fadm_bridge_key k WHERE desk.fadm_bridge_on() AND p_key_id ~ '^[A-Za-z0-9_.:-]{3,64}$' AND k.key_id = p_key_id AND k.retired_at IS NULL
$f$;

-- 1b) UPGRADE FROM THE FIRST AD54 (v1, 6-argument door, no hybrid columns): the v1 reply table is append-only and was never fed by a live door, so it is replaced when it is EMPTY; if it holds rows the install STOPS (a v1 row has no proof that both request signatures verified, so it is never carried into the hybrid table) -----------------
DO $up$ BEGIN
  IF to_regclass('desk.fadm_bridge_reply') IS NOT NULL AND NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'desk' AND table_name = 'fadm_bridge_reply' AND column_name = 'req_ed_digest') THEN
    IF (SELECT count(*) FROM desk.fadm_bridge_reply) > 0 THEN RAISE EXCEPTION 'AD54: the v1 reply table holds rows without hybrid proof; stop and ask the owner' USING ERRCODE = 'P0BF0'; END IF;
    DROP TABLE desk.fadm_bridge_reply CASCADE;
  END IF;
END $up$;
DROP FUNCTION IF EXISTS desk.fadm_bridge_reply_note(bytea, text, bytea, bytea, bytea, bytea);
DROP FUNCTION IF EXISTS desk.bridge_reply_hash(bytea, timestamptz, text, bytea, bytea, bytea, bytea, bytea);

-- 2) THE REPLY RECORD: append-only hash chain, one reply per crossing ------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_reply (
  id               bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  at               timestamptz NOT NULL DEFAULT clock_timestamp(),
  nonce_hash       bytea NOT NULL REFERENCES desk.fadm_bridge_crossing (nonce_hash) CHECK (octet_length(nonce_hash) = 32),
  key_id           text NOT NULL CHECK (key_id ~ '^[A-Za-z0-9_.:-]{3,64}$'),
  resp_digest      bytea NOT NULL CHECK (octet_length(resp_digest) = 32),     -- SHA-256 of the answer body (the RFC 9530 content digest)
  req_sigbase_hash bytea NOT NULL CHECK (octet_length(req_sigbase_hash) = 32),-- SHA-256 of the RFC 9421 signature base of the request that was verified
  req_ed_digest    bytea NOT NULL CHECK (octet_length(req_ed_digest) = 32),   -- SHA-256 of the REQUEST's Ed25519 signature (the Founder reader's label bed)
  req_pq_digest    bytea NOT NULL CHECK (octet_length(req_pq_digest) = 32),   -- SHA-256 of the REQUEST's ML-DSA-65 signature (label bpq)
  alg              text NOT NULL DEFAULT 'id-MLDSA65-Ed25519-SHA512' CHECK (alg = 'id-MLDSA65-Ed25519-SHA512'),   -- IETF LAMPS composite name
  ed_ok            boolean NOT NULL CHECK (ed_ok),                             -- the Ed25519 half of the request verified
  pq_ok            boolean NOT NULL CHECK (pq_ok),                             -- the ML-DSA-65 half verified (composite = BOTH)
  echo_ok          boolean NOT NULL CHECK (echo_ok),                           -- the answer carries the request nonce (WIMSE wimse-req-nonce echo)
  ed_sig_digest    bytea NOT NULL CHECK (octet_length(ed_sig_digest) = 32),   -- SHA-256 of the Desk's Ed25519 signature over the answer
  pq_sig_digest    bytea NOT NULL CHECK (octet_length(pq_sig_digest) = 32),   -- SHA-256 of the Desk's ML-DSA-65 signature over the same answer
  prev_hash        bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash         bytea NOT NULL CHECK (octet_length(row_hash) = 32),
  CHECK (ed_sig_digest <> pq_sig_digest AND req_ed_digest <> req_pq_digest)    -- two algorithms, two different signatures, both directions
);
CREATE UNIQUE INDEX IF NOT EXISTS fadm_bridge_reply_one_uq ON desk.fadm_bridge_reply (nonce_hash);
CREATE OR REPLACE FUNCTION desk.bridge_reply_hash(p_prev bytea, p_at timestamptz, p_key text, p_nonce bytea, p_resp bytea, p_sigbase bytea, p_red bytea, p_rpq bytea, p_ed bytea, p_pq bytea) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || convert_to('AD54.v2|id-MLDSA65-Ed25519-SHA512|' || extract(epoch FROM p_at)::text || '|' || p_key, 'UTF8') || p_nonce || p_resp || p_sigbase || p_red || p_rpq || p_ed || p_pq)
$f$;
CREATE OR REPLACE FUNCTION desk.bridge_reply_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_reply_chain', 0));   -- one writer at the chain head
  SELECT row_hash INTO prev FROM desk.fadm_bridge_reply ORDER BY id DESC LIMIT 1;
  NEW.prev_hash := coalesce(prev, decode(repeat('00', 32), 'hex'));
  NEW.at := clock_timestamp();
  NEW.row_hash := desk.bridge_reply_hash(NEW.prev_hash, NEW.at, NEW.key_id, NEW.nonce_hash, NEW.resp_digest, NEW.req_sigbase_hash, NEW.req_ed_digest, NEW.req_pq_digest, NEW.ed_sig_digest, NEW.pq_sig_digest);
  RETURN NEW;
END $f$;
ALTER TABLE desk.fadm_bridge_reply ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_bridge_reply FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_bridge_reply FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_reply' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_bridge_reply FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;
DROP TRIGGER IF EXISTS bridge_reply_chain ON desk.fadm_bridge_reply;
CREATE TRIGGER bridge_reply_chain BEFORE INSERT ON desk.fadm_bridge_reply FOR EACH ROW EXECUTE FUNCTION desk.bridge_reply_chain();
DROP TRIGGER IF EXISTS bridge_reply_ro ON desk.fadm_bridge_reply;
CREATE TRIGGER bridge_reply_ro BEFORE UPDATE OR DELETE ON desk.fadm_bridge_reply FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS bridge_reply_tr ON desk.fadm_bridge_reply;
CREATE TRIGGER bridge_reply_tr BEFORE TRUNCATE ON desk.fadm_bridge_reply FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

-- 3) THE DOORS ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the ONE writer: called by the Rust door after it has signed the answer
CREATE OR REPLACE FUNCTION desk.fadm_bridge_reply_note(p_nonce_hash bytea, p_key_id text, p_resp_digest bytea, p_req_sigbase_hash bytea, p_req_ed_digest bytea, p_req_pq_digest bytea, p_ed_sig_digest bytea, p_pq_sig_digest bytea, p_ed_ok boolean, p_pq_ok boolean, p_echo_ok boolean) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF p_nonce_hash IS NULL OR p_key_id IS NULL OR p_resp_digest IS NULL OR p_req_sigbase_hash IS NULL OR p_req_ed_digest IS NULL OR p_req_pq_digest IS NULL OR p_ed_sig_digest IS NULL OR p_pq_sig_digest IS NULL
     OR octet_length(p_nonce_hash) <> 32 OR octet_length(p_resp_digest) <> 32 OR octet_length(p_req_sigbase_hash) <> 32 OR octet_length(p_req_ed_digest) <> 32 OR octet_length(p_req_pq_digest) <> 32 OR octet_length(p_ed_sig_digest) <> 32 OR octet_length(p_pq_sig_digest) <> 32
     OR p_key_id !~ '^[A-Za-z0-9_.:-]{3,64}$' OR p_ed_sig_digest = p_pq_sig_digest OR p_req_ed_digest = p_req_pq_digest
     OR p_ed_ok IS NOT TRUE OR p_pq_ok IS NOT TRUE OR p_echo_ok IS NOT TRUE THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;   -- HYBRID: a reply is recorded only when BOTH request signatures verified and the echo is in the answer
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_crossing WHERE nonce_hash = p_nonce_hash AND key_id = p_key_id) THEN RETURN jsonb_build_object('why', 'no_crossing'); END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_bridge_reply WHERE nonce_hash = p_nonce_hash) THEN RETURN jsonb_build_object('why', 'exists'); END IF;
  INSERT INTO desk.fadm_bridge_reply (nonce_hash, key_id, resp_digest, req_sigbase_hash, req_ed_digest, req_pq_digest, ed_ok, pq_ok, echo_ok, ed_sig_digest, pq_sig_digest, prev_hash, row_hash)
    VALUES (p_nonce_hash, p_key_id, p_resp_digest, p_req_sigbase_hash, p_req_ed_digest, p_req_pq_digest, p_ed_ok, p_pq_ok, p_echo_ok, p_ed_sig_digest, p_pq_sig_digest, decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));   -- the chain trigger sets at, prev_hash, row_hash
  PERFORM desk.fadm_audit(NULL, 'bridge.reply', jsonb_build_object('outcome', 'answered'));
  RETURN jsonb_build_object('why', 'ok');
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_bridge_reply_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE r record; prev bytea := decode(repeat('00', 32), 'hex');
BEGIN
  FOR r IN SELECT * FROM desk.fadm_bridge_reply ORDER BY id LOOP
    IF r.prev_hash <> prev OR r.row_hash <> desk.bridge_reply_hash(r.prev_hash, r.at, r.key_id, r.nonce_hash, r.resp_digest, r.req_sigbase_hash, r.req_ed_digest, r.req_pq_digest, r.ed_sig_digest, r.pq_sig_digest) THEN RETURN false; END IF;
    prev := r.row_hash;
  END LOOP;
  RETURN true;
END $f$;

-- the owner's read: crossings older than 30 s that never got a reply (the door failed after the crossing was written), counts and words only
CREATE OR REPLACE FUNCTION desk.fadm_bridge_reply_gap(p_owner uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active') THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  RETURN jsonb_build_object('why', 'ok',
    'crossings_1h', (SELECT count(*) FROM desk.fadm_bridge_crossing WHERE at > clock_timestamp() - interval '1 hour'),
    'replies_1h', (SELECT count(*) FROM desk.fadm_bridge_reply WHERE at > clock_timestamp() - interval '1 hour'),
    'unanswered_1h', (SELECT count(*) FROM desk.fadm_bridge_crossing c WHERE c.at > clock_timestamp() - interval '1 hour' AND c.at < clock_timestamp() - interval '30 seconds'
                      AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_reply r WHERE r.nonce_hash = c.nonce_hash)),
    'reply_chain_ok', desk.fadm_bridge_reply_verify());
END $f$;

-- 4) RFC 9162 MERKLE TREE OVER THE REPLY CHAIN + SIGNED TREE HEADS ---------------------------------------------------------------------------------------------------------------------------------
-- leaf = SHA-256(0x00 || row_hash), node = SHA-256(0x01 || left || right), split at the largest power of two below n (RFC 9162 section 2.1.1); own Desk functions, nothing shared with the Founder side
CREATE OR REPLACE FUNCTION desk.bridge_mth(p_leaves bytea[]) RETURNS bytea LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
DECLARE n integer := coalesce(array_length(p_leaves, 1), 0); k integer := 1;
BEGIN
  IF n = 0 THEN RETURN sha256(''::bytea); END IF;
  IF n = 1 THEN RETURN sha256('\x00'::bytea || p_leaves[1]); END IF;
  WHILE k * 2 < n LOOP k := k * 2; END LOOP;
  RETURN sha256('\x01'::bytea || desk.bridge_mth(p_leaves[1:k]) || desk.bridge_mth(p_leaves[k + 1:n]));
END $f$;
CREATE OR REPLACE FUNCTION desk.bridge_path(p_m integer, p_leaves bytea[]) RETURNS bytea[] LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
DECLARE n integer := coalesce(array_length(p_leaves, 1), 0); k integer := 1;
BEGIN
  IF n <= 1 THEN RETURN ARRAY[]::bytea[]; END IF;
  WHILE k * 2 < n LOOP k := k * 2; END LOOP;
  IF p_m < k THEN RETURN desk.bridge_path(p_m, p_leaves[1:k]) || ARRAY[desk.bridge_mth(p_leaves[k + 1:n])];
  ELSE RETURN desk.bridge_path(p_m - k, p_leaves[k + 1:n]) || ARRAY[desk.bridge_mth(p_leaves[1:k])]; END IF;
END $f$;
-- the verifier of RFC 9162 section 2.1.3.2, step for step (p_leaf = the reply row_hash)
CREATE OR REPLACE FUNCTION desk.bridge_inclusion_verify(p_leaf bytea, p_index bigint, p_size bigint, p_proof jsonb, p_root bytea) RETURNS boolean LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
DECLARE fnn bigint := p_index; snn bigint := p_size - 1; r bytea; e jsonb; p bytea;
BEGIN
  IF p_leaf IS NULL OR octet_length(p_leaf) <> 32 OR p_root IS NULL OR p_index < 0 OR p_size < 1 OR p_index >= p_size OR jsonb_typeof(p_proof) <> 'array' THEN RETURN false; END IF;
  r := sha256('\x00'::bytea || p_leaf);
  FOR e IN SELECT value FROM jsonb_array_elements(p_proof) LOOP
    IF snn = 0 OR jsonb_typeof(e) <> 'string' THEN RETURN false; END IF;
    BEGIN p := decode(e #>> '{}', 'hex'); EXCEPTION WHEN OTHERS THEN RETURN false; END;
    IF p IS NULL OR octet_length(p) <> 32 THEN RETURN false; END IF;
    IF (fnn & 1) = 1 OR fnn = snn THEN
      r := sha256('\x01'::bytea || p || r);
      IF (fnn & 1) = 0 THEN
        WHILE (fnn & 1) = 0 AND fnn <> 0 LOOP fnn := fnn >> 1; snn := snn >> 1; END LOOP;
      END IF;
    ELSE
      r := sha256('\x01'::bytea || r || p);
    END IF;
    fnn := fnn >> 1; snn := snn >> 1;
  END LOOP;
  RETURN snn = 0 AND r = p_root;
END $f$;

-- heads: the tree size, the chain head and the Merkle root at that moment (append-only); the attestation = the Desk's hybrid signature DIGESTS over the head (signature bytes stay outside the database)
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_reply_head (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  size        bigint NOT NULL UNIQUE CHECK (size >= 1 AND size <= 50000),
  head_hash   bytea NOT NULL CHECK (octet_length(head_hash) = 32),
  merkle_root bytea NOT NULL CHECK (octet_length(merkle_root) = 32),
  at          timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_reply_head_attest (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  head_id       bigint NOT NULL UNIQUE REFERENCES desk.fadm_bridge_reply_head (id),
  alg           text NOT NULL DEFAULT 'id-MLDSA65-Ed25519-SHA512' CHECK (alg = 'id-MLDSA65-Ed25519-SHA512'),
  ed_ok         boolean NOT NULL CHECK (ed_ok),
  pq_ok         boolean NOT NULL CHECK (pq_ok),
  ed_sig_digest bytea NOT NULL CHECK (octet_length(ed_sig_digest) = 32),
  pq_sig_digest bytea NOT NULL CHECK (octet_length(pq_sig_digest) = 32),
  at            timestamptz NOT NULL DEFAULT clock_timestamp(),
  CHECK (ed_sig_digest <> pq_sig_digest)
);
DO $h$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['fadm_bridge_reply_head', 'fadm_bridge_reply_head_attest'] LOOP
    EXECUTE format('ALTER TABLE desk.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE desk.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('REVOKE ALL ON desk.%I FROM PUBLIC', t);
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = t AND policyname = 'p_bridge_none') THEN
      EXECUTE format('CREATE POLICY p_bridge_none ON desk.%I FOR ALL USING (false) WITH CHECK (false)', t);
    END IF;
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON desk.%I', t || '_ro', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON desk.%I FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only()', t || '_ro', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON desk.%I', t || '_tr', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE TRUNCATE ON desk.%I FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only()', t || '_tr', t);
  END LOOP;
END $h$;

CREATE OR REPLACE FUNCTION desk.fadm_bridge_reply_root(p_size bigint) RETURNS bytea LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE leaves bytea[];
BEGIN
  IF p_size IS NULL OR p_size < 1 OR p_size > 50000 THEN RETURN NULL; END IF;
  SELECT array_agg(row_hash ORDER BY id) INTO leaves FROM (SELECT id, row_hash FROM desk.fadm_bridge_reply ORDER BY id LIMIT p_size) x;
  IF coalesce(array_length(leaves, 1), 0) <> p_size THEN RETURN NULL; END IF;
  RETURN desk.bridge_mth(leaves);
END $f$;

-- the inclusion proof of reply number p_seq (1-based) inside the tree of p_size replies
CREATE OR REPLACE FUNCTION desk.fadm_bridge_reply_proof(p_seq bigint, p_size bigint) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE leaves bytea[]; path bytea[]; out jsonb := '[]'::jsonb; x bytea;
BEGIN
  IF p_seq IS NULL OR p_size IS NULL OR p_seq < 1 OR p_size < p_seq OR p_size > 50000 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT array_agg(row_hash ORDER BY id) INTO leaves FROM (SELECT id, row_hash FROM desk.fadm_bridge_reply ORDER BY id LIMIT p_size) y;
  IF coalesce(array_length(leaves, 1), 0) <> p_size THEN RETURN jsonb_build_object('why', 'no_such_size'); END IF;
  path := desk.bridge_path((p_seq - 1)::integer, leaves);
  FOREACH x IN ARRAY path LOOP out := out || to_jsonb(encode(x, 'hex')); END LOOP;
  RETURN jsonb_build_object('why', 'ok', 'index', p_seq - 1, 'size', p_size, 'leaf', encode(leaves[p_seq], 'hex'), 'root', encode(desk.bridge_mth(leaves), 'hex'), 'proof', out);
END $f$;

-- take a new head when the chain has grown since the last head (the Rust worker calls it)
CREATE OR REPLACE FUNCTION desk.fadm_bridge_reply_head_take() RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE n bigint; hh bytea; root bytea; hid bigint;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_reply_head', 0));
  SELECT count(*) INTO n FROM desk.fadm_bridge_reply;
  IF n < 1 THEN RETURN jsonb_build_object('why', 'empty'); END IF;
  IF n > 50000 THEN RETURN jsonb_build_object('why', 'too_big'); END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_bridge_reply_head WHERE size = n) THEN RETURN jsonb_build_object('why', 'unchanged'); END IF;
  SELECT row_hash INTO hh FROM desk.fadm_bridge_reply ORDER BY id LIMIT 1 OFFSET (n - 1);
  root := desk.fadm_bridge_reply_root(n);
  INSERT INTO desk.fadm_bridge_reply_head (size, head_hash, merkle_root) VALUES (n, hh, root) RETURNING id INTO hid;
  RETURN jsonb_build_object('why', 'ok', 'head_id', hid, 'size', n, 'root', encode(root, 'hex'));
END $f$;

-- the hybrid attestation of a head: BOTH signature digests, both verified flags (the table refuses anything else)
CREATE OR REPLACE FUNCTION desk.fadm_bridge_reply_head_attest(p_head_id bigint, p_ed_sig_digest bytea, p_pq_sig_digest bytea, p_ed_ok boolean, p_pq_ok boolean) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF p_head_id IS NULL OR p_ed_sig_digest IS NULL OR p_pq_sig_digest IS NULL OR octet_length(p_ed_sig_digest) <> 32 OR octet_length(p_pq_sig_digest) <> 32
     OR p_ed_sig_digest = p_pq_sig_digest OR p_ed_ok IS NOT TRUE OR p_pq_ok IS NOT TRUE THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_reply_head WHERE id = p_head_id) THEN RETURN jsonb_build_object('why', 'no_head'); END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_bridge_reply_head_attest WHERE head_id = p_head_id) THEN RETURN jsonb_build_object('why', 'exists'); END IF;
  INSERT INTO desk.fadm_bridge_reply_head_attest (head_id, ed_ok, pq_ok, ed_sig_digest, pq_sig_digest) VALUES (p_head_id, p_ed_ok, p_pq_ok, p_ed_sig_digest, p_pq_sig_digest);
  RETURN jsonb_build_object('why', 'ok');
END $f$;

-- the audit: every stored head is recomputed from the real replies (chain head and Merkle root must match), and every head must carry its hybrid attestation
CREATE OR REPLACE FUNCTION desk.fadm_bridge_reply_head_audit() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '60s' AS $f$
DECLARE h record; bad integer := 0; unatt integer := 0; n integer := 0; hh bytea;
BEGIN
  FOR h IN SELECT * FROM desk.fadm_bridge_reply_head ORDER BY id LOOP
    n := n + 1;
    SELECT row_hash INTO hh FROM desk.fadm_bridge_reply ORDER BY id LIMIT 1 OFFSET (h.size - 1);
    IF hh IS DISTINCT FROM h.head_hash OR desk.fadm_bridge_reply_root(h.size) IS DISTINCT FROM h.merkle_root THEN bad := bad + 1; END IF;
    IF NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_reply_head_attest a WHERE a.head_id = h.id AND a.ed_ok AND a.pq_ok) THEN unatt := unatt + 1; END IF;
  END LOOP;
  RETURN jsonb_build_object('why', 'ok', 'heads', n, 'bad', bad, 'unattested', unatt, 'ok', bad = 0);
END $f$;

REVOKE ALL ON FUNCTION desk.fadm_bridge_key_fp(text), desk.bridge_reply_hash(bytea, timestamptz, text, bytea, bytea, bytea, bytea, bytea, bytea, bytea), desk.bridge_reply_chain(), desk.fadm_bridge_reply_note(bytea, text, bytea, bytea, bytea, bytea, bytea, bytea, boolean, boolean, boolean), desk.fadm_bridge_reply_verify(), desk.fadm_bridge_reply_gap(uuid), desk.bridge_mth(bytea[]), desk.bridge_path(integer, bytea[]), desk.bridge_inclusion_verify(bytea, bigint, bigint, jsonb, bytea), desk.fadm_bridge_reply_root(bigint), desk.fadm_bridge_reply_proof(bigint, bigint), desk.fadm_bridge_reply_head_take(), desk.fadm_bridge_reply_head_attest(bigint, bytea, bytea, boolean, boolean), desk.fadm_bridge_reply_head_audit() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  GRANT EXECUTE ON FUNCTION desk.fadm_bridge_key_fp(text), desk.fadm_bridge_reply_note(bytea, text, bytea, bytea, bytea, bytea, bytea, bytea, boolean, boolean, boolean), desk.fadm_bridge_reply_verify(), desk.fadm_bridge_reply_gap(uuid), desk.fadm_bridge_reply_root(bigint), desk.fadm_bridge_reply_proof(bigint, bigint), desk.fadm_bridge_reply_head_take(), desk.fadm_bridge_reply_head_attest(bigint, bytea, bytea, boolean, boolean), desk.fadm_bridge_reply_head_audit() TO desk_app;
END IF; END $g$;

-- SELFTEST (rolled back; P0BF5 = success) -------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad54_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD54 selftest: %', msg; END IF; END $f$;
CREATE FUNCTION pg_temp.ad54_note(n bytea, k text, rd bytea, sb bytea, ed bytea, pq bytea) RETURNS jsonb LANGUAGE sql AS $f$
  SELECT desk.fadm_bridge_reply_note(n, k, rd, sb, sha256('re'::bytea || sb), sha256('rp'::bytea || sb), ed, pq, true, true, true)
$f$;
DO $t$
DECLARE o uuid; o2 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  n1 bytea := sha256(convert_to('n1-' || sfx, 'UTF8')); n2 bytea := sha256(convert_to('n2-' || sfx, 'UTF8')); n3 bytea := sha256(convert_to('n3-' || sfx, 'UTF8')); fp bytea := sha256(convert_to('fp-' || sfx, 'UTF8'));
  rd bytea := sha256(convert_to('rd-' || sfx, 'UTF8')); sb bytea := sha256(convert_to('sb-' || sfx, 'UTF8')); ed bytea := sha256(convert_to('ed-' || sfx, 'UTF8')); pq bytea := sha256(convert_to('pq-' || sfx, 'UTF8'));
  k text := 'bridge-key-54'; r jsonb; ok boolean; g jsonb; n4 bytea := sha256(convert_to('n4-' || sfx, 'UTF8')); hd jsonb; pr jsonb; sz bigint; i integer; root bytea;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o54-' || sfx || '@selftest.invalid', 'AD54 Owner', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a54-' || sfx || '@selftest.invalid', 'AD54 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  -- the fingerprint door gives nothing while the bridge is OFF, nothing for an unknown or malformed id
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_key_fp(k) IS NULL, 'no fingerprint while the bridge is off');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_policy_set(o, true) ->> 'why' = 'ok' AND desk.fadm_bridge_key_register(o, k, fp) ->> 'why' = 'ok', 'the owner switches the bridge on and registers a key');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_key_fp(k) = fp, 'a live key gives its fingerprint');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_key_fp('no-such-key') IS NULL AND desk.fadm_bridge_key_fp('bad key!') IS NULL AND desk.fadm_bridge_key_fp(NULL) IS NULL, 'an unknown or malformed key id gives nothing');
  -- a reply needs a crossing
  PERFORM pg_temp.ad54_ok(pg_temp.ad54_note(n1, k, rd, sb, ed, pq) ->> 'why' = 'no_crossing', 'a reply without a crossing is refused');
  r := desk.fadm_bridge_counts('glance', n1, k, clock_timestamp());
  PERFORM pg_temp.ad54_ok(r ->> 'why' = 'ok', 'a good crossing is written first');
  PERFORM pg_temp.ad54_ok(pg_temp.ad54_note(n1, 'other-key-id', rd, sb, ed, pq) ->> 'why' = 'no_crossing', 'a reply under another key id is refused');
  PERFORM pg_temp.ad54_ok(pg_temp.ad54_note(n1, k, decode('00', 'hex'), sb, ed, pq) ->> 'why' = 'bad_input', 'a short digest is refused');
  PERFORM pg_temp.ad54_ok(pg_temp.ad54_note(n1, k, rd, sb, ed, ed) ->> 'why' = 'bad_input', 'two equal signature digests are not two algorithms');
  PERFORM pg_temp.ad54_ok(pg_temp.ad54_note(NULL::bytea, k, rd, sb, ed, pq) ->> 'why' = 'bad_input', 'a missing nonce hash is refused');
  PERFORM pg_temp.ad54_ok(pg_temp.ad54_note(n1, k, rd, sb, ed, pq) ->> 'why' = 'ok', 'the reply is recorded');
  PERFORM pg_temp.ad54_ok(pg_temp.ad54_note(n1, k, rd, sb, ed, pq) ->> 'why' = 'exists', 'one reply per crossing');
  -- the chain
  r := desk.fadm_bridge_counts('glance', n2, k, clock_timestamp());
  PERFORM pg_temp.ad54_ok(pg_temp.ad54_note(n2, k, sha256('rd2'::bytea), sb, ed, pq) ->> 'why' = 'ok', 'a second reply');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_reply_verify(), 'the reply chain verifies');
  PERFORM pg_temp.ad54_ok((SELECT count(*) FROM desk.fadm_bridge_reply WHERE key_id = k) = 2 AND (SELECT prev_hash FROM desk.fadm_bridge_reply WHERE nonce_hash = n2) = (SELECT row_hash FROM desk.fadm_bridge_reply WHERE nonce_hash = n1), 'the second reply links to the first');
  -- the gap door: a crossing with no reply
  r := desk.fadm_bridge_counts('glance', n3, k, clock_timestamp());
  g := desk.fadm_bridge_reply_gap(o);
  PERFORM pg_temp.ad54_ok(g ->> 'why' = 'ok' AND (g ->> 'reply_chain_ok')::boolean AND (g ->> 'crossings_1h')::int >= 3 AND (g ->> 'replies_1h')::int >= 2, 'the gap door counts crossings and replies');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_reply_gap(o2) ->> 'why' = 'not_owner', 'an agent cannot read the gap door');
  -- append-only
  ok := false; BEGIN UPDATE desk.fadm_bridge_reply SET key_id = 'tampered-key' WHERE nonce_hash = n1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad54_ok(ok, 'a reply row cannot be changed');
  ok := false; BEGIN DELETE FROM desk.fadm_bridge_reply WHERE nonce_hash = n1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad54_ok(ok, 'a reply row cannot be deleted');
  ok := false; BEGIN TRUNCATE desk.fadm_bridge_reply; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad54_ok(ok, 'the reply table cannot be truncated');
  -- tamper proof: the stored hash recomputes and changes when a field changes
  PERFORM pg_temp.ad54_ok(EXISTS (SELECT 1 FROM desk.fadm_bridge_reply x WHERE x.nonce_hash = n1 AND x.row_hash = desk.bridge_reply_hash(x.prev_hash, x.at, x.key_id, x.nonce_hash, x.resp_digest, x.req_sigbase_hash, x.req_ed_digest, x.req_pq_digest, x.ed_sig_digest, x.pq_sig_digest)), 'the stored hash recomputes');
  PERFORM pg_temp.ad54_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_reply x WHERE x.nonce_hash = n1 AND x.row_hash = desk.bridge_reply_hash(x.prev_hash, x.at, x.key_id, x.nonce_hash, sha256('forged'::bytea), x.req_sigbase_hash, x.req_ed_digest, x.req_pq_digest, x.ed_sig_digest, x.pq_sig_digest)), 'a changed answer digest changes the hash');
  -- RULE 52 HYBRID in the row: the door refuses a reply unless BOTH request signatures verified and the echo is in the answer; request digests must differ
  r := desk.fadm_bridge_counts('glance', n4, k, clock_timestamp());
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_reply_note(n4, k, rd, sb, sha256('a'::bytea), sha256('b'::bytea), ed, pq, true, false, true) ->> 'why' = 'bad_input', 'ML-DSA failed: no reply record (composite needs BOTH)');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_reply_note(n4, k, rd, sb, sha256('a'::bytea), sha256('b'::bytea), ed, pq, false, true, true) ->> 'why' = 'bad_input', 'Ed25519 failed: no reply record');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_reply_note(n4, k, rd, sb, sha256('a'::bytea), sha256('b'::bytea), ed, pq, true, true, false) ->> 'why' = 'bad_input', 'echo missing: no reply record');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_reply_note(n4, k, rd, sb, sha256('a'::bytea), sha256('a'::bytea), ed, pq, true, true, true) ->> 'why' = 'bad_input', 'equal request signature digests are not two algorithms');
  ok := false; BEGIN INSERT INTO desk.fadm_bridge_reply (nonce_hash, key_id, resp_digest, req_sigbase_hash, req_ed_digest, req_pq_digest, ed_ok, pq_ok, echo_ok, ed_sig_digest, pq_sig_digest, prev_hash, row_hash)
    VALUES (n4, k, rd, sb, sha256('a'::bytea), sha256('b'::bytea), true, false, true, ed, pq, rd, rd); EXCEPTION WHEN check_violation THEN ok := true; END;
  PERFORM pg_temp.ad54_ok(ok, 'the table CHECK itself refuses pq_ok = false (not only the door)');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_reply_note(n4, k, rd, sb, sha256('a'::bytea), sha256('b'::bytea), ed, pq, true, true, true) ->> 'why' = 'ok', 'both verified + echo: recorded');
  PERFORM pg_temp.ad54_ok((SELECT alg = 'id-MLDSA65-Ed25519-SHA512' AND ed_ok AND pq_ok AND echo_ok FROM desk.fadm_bridge_reply WHERE nonce_hash = n4), 'the row carries the composite algorithm name and three true flags');
  -- RFC 9162 Merkle: every reply has an inclusion proof that verifies; a wrong leaf, index or root is refused
  sz := (SELECT count(*) FROM desk.fadm_bridge_reply);
  root := desk.fadm_bridge_reply_root(sz);
  PERFORM pg_temp.ad54_ok(root IS NOT NULL AND desk.fadm_bridge_reply_root(0) IS NULL AND desk.fadm_bridge_reply_root(sz + 1) IS NULL, 'the root exists only for a real size');
  FOR i IN 1..sz LOOP
    pr := desk.fadm_bridge_reply_proof(i, sz);
    PERFORM pg_temp.ad54_ok(pr ->> 'why' = 'ok' AND desk.bridge_inclusion_verify(decode(pr ->> 'leaf', 'hex'), (pr ->> 'index')::bigint, sz, pr -> 'proof', root), 'inclusion proof verifies for reply ' || i);
  END LOOP;
  pr := desk.fadm_bridge_reply_proof(1, sz);
  PERFORM pg_temp.ad54_ok(NOT desk.bridge_inclusion_verify(sha256('x'::bytea), 0, sz, pr -> 'proof', root), 'a wrong leaf is refused');
  PERFORM pg_temp.ad54_ok(NOT desk.bridge_inclusion_verify(decode(pr ->> 'leaf', 'hex'), 1, sz, pr -> 'proof', root), 'a wrong index is refused');
  PERFORM pg_temp.ad54_ok(NOT desk.bridge_inclusion_verify(decode(pr ->> 'leaf', 'hex'), 0, sz, pr -> 'proof', sha256('r'::bytea)), 'a wrong root is refused');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_reply_proof(0, sz) ->> 'why' = 'bad_input' AND desk.fadm_bridge_reply_proof(1, sz + 5) ->> 'why' = 'no_such_size', 'proof door refuses bad numbers');
  -- signed tree heads
  hd := desk.fadm_bridge_reply_head_take();
  PERFORM pg_temp.ad54_ok(hd ->> 'why' = 'ok' AND (hd ->> 'size')::bigint = sz AND hd ->> 'root' = encode(root, 'hex'), 'a head is taken at the real size with the real root');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_reply_head_take() ->> 'why' = 'unchanged', 'no second head for the same size');
  PERFORM pg_temp.ad54_ok((desk.fadm_bridge_reply_head_audit() ->> 'unattested')::int = 1 AND (desk.fadm_bridge_reply_head_audit() ->> 'bad')::int = 0, 'audit: root recomputes, the head is still unattested');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_reply_head_attest((hd ->> 'head_id')::bigint, ed, pq, true, false) ->> 'why' = 'bad_input' AND desk.fadm_bridge_reply_head_attest((hd ->> 'head_id')::bigint, ed, ed, true, true) ->> 'why' = 'bad_input', 'a head attestation needs BOTH verified and two different digests');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_reply_head_attest(-1, ed, pq, true, true) ->> 'why' = 'no_head', 'attesting a missing head is refused');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_reply_head_attest((hd ->> 'head_id')::bigint, ed, pq, true, true) ->> 'why' = 'ok' AND desk.fadm_bridge_reply_head_attest((hd ->> 'head_id')::bigint, ed, pq, true, true) ->> 'why' = 'exists', 'one hybrid attestation per head');
  PERFORM pg_temp.ad54_ok((desk.fadm_bridge_reply_head_audit() ->> 'unattested')::int = 0 AND (desk.fadm_bridge_reply_head_audit() ->> 'ok')::boolean, 'audit: every head attested, every root recomputes');
  ok := false; BEGIN UPDATE desk.fadm_bridge_reply_head SET size = size + 1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad54_ok(ok, 'a head cannot be changed');
  ok := false; BEGIN DELETE FROM desk.fadm_bridge_reply_head_attest; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad54_ok(ok, 'an attestation cannot be deleted');
  ok := false; BEGIN TRUNCATE desk.fadm_bridge_reply_head; EXCEPTION WHEN insufficient_privilege OR feature_not_supported THEN ok := true; END; PERFORM pg_temp.ad54_ok(ok, 'the head table cannot be truncated');
  -- a retired key gives no fingerprint any more
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_key_retire(o, k) ->> 'why' = 'ok', 'the owner retires the key');
  PERFORM pg_temp.ad54_ok(desk.fadm_bridge_key_fp(k) IS NULL, 'a retired key gives no fingerprint');
  PERFORM pg_temp.ad54_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.reply' AND ts > clock_timestamp() - interval '1 minute') >= 2, 'the ledger holds the reply lines');
  -- refusal proof
  IF pg_temp.ad54_note(n1, k, rd, sb, ed, pq) ->> 'why' = 'ok' THEN RAISE EXCEPTION 'no refusal'; END IF;
  RAISE EXCEPTION 'AD54 selftest passed, rolling back' USING ERRCODE = 'P0BF5';
EXCEPTION WHEN SQLSTATE 'P0BF5' THEN RAISE NOTICE 'AD54 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
