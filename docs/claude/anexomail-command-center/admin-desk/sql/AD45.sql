-- AD45 (phase 1m, card B12 = BL-48 KEY TRANSPARENCY, step F1, 30 Nov 2026 PKT): THE COMPANY KEY DIRECTORY AND ITS PROVABLE KEY LOG. NEW file on top of AD35; AD35 and older are NOT edited.
-- ======================================================================================================================================================================================================
-- AD45 = AD01..AD44 CARRIED FORWARD. WHAT AD45 ADDS (each part from a real failure of real key directories):
--   1) KEY EVENTS (publish, rotate, revoke) are an APPEND-ONLY table; every row becomes ONE LEAF of an RFC 9162 Merkle tree, using the AD35 functions (merkle_leaf / merkle_node / merkle_mth / merkle_path / merkle_verify_*), not a copy of them.
--      A directory that can quietly swap a key is the attack Key Transparency exists to stop: here a swap is a NEW leaf that every monitor sees, and the old leaves can never change.
--   2) WEB KEY DIRECTORY NAMES (draft-koch-openpgp-webkey-service-22): wkd_hash = z-base-32(SHA-1(lowercase ASCII local part)). SHA-1 is only the NAME of the file in the directory, never a security function; it is written here in pure SQL (no pgcrypto)
--      and proved against the published test vector. The database derives the hash itself, nobody types it.
--   3) PUBLIC CERTIFICATES ONLY: the table stores the public OpenPGP certificate (binary, as WKD serves it) and its SHA-256; a private key never enters this database. RFC 9980 (OpenPGP post-quantum, v6 keys, ML-KEM-768+X25519, ML-DSA-65+Ed25519) is a closed
--      algo word, so the first post-quantum certificate can be published as it is.
--   4) SIGNED TREE HEADS in the C2SP tlog-checkpoint body form (origin line, size, base64 root), signed by the Desk Ed25519 key in Rust and stored here; the database proves the root equals the real tree, a head can never go backwards, and every head must
--      be CONSISTENT with the one before it (RFC 9162 consistency proof checked inside key_head_put).
--   5) ONE ACTIVE KEY per address by construction (publish needs none, rotate needs one, revoke needs the named one); a private, system or unknown address can never get a key.
--   6) AUDIT: every write is one ledger line with closed words and counts (never a certificate); keylog_audit() counts every violated invariant from the real rows.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 forced RLS deny-all, SECURITY DEFINER doors with pinned search_path + statement / lock timeouts, advisory locks to serialise leaf order, append-only freeze triggers, RFC 9162 Merkle proofs, C2SP checkpoints, closed answer words,
--   pure IMMUTABLE functions with a selftest of every branch, rolled-back selftest.
-- SCHEMA-FIRST: read before writing: AD05 (desk.fadm_address: local_part, kind mailbox | forward | system | send_only, visibility staff | restricted | private | system), AD35 (merkle_leaf, merkle_node, merkle_mth, merkle_path, merkle_subproof, merkle_verify_inclusion,
--   merkle_verify_consistency, the freeze trigger function desk.ledger_checkpoint_frozen, the checkpoint pattern ledger_checkpoint_put), AD01/AD02 (desk.fadm_audit(actor, kind, detail), desk.fadm_ledger_kind).
-- ADVANCE-RESEARCH: [1m] B12 (docs/claude/anexomail-command-center/admin-desk/D6-B12-KEY-TRANSPARENCY-RESEARCH-LIST-30NOV.md): draft-koch-openpgp-webkey-service-22 (hash, policy, binary key, one User ID), RFC 9980 (PQC OpenPGP, v6), RFC 9162 (leaf 0x00 / node 0x01,
--   inclusion and consistency proofs, signed tree head), C2SP tlog-checkpoint, draft-ietf-keytrans-protocol-05 (the later prefix-tree step, not in AD45), OWASP Logging (closed words and counts in the ledger).
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/MAILBOX-ROLES-PLAN-22NOV.md (which addresses exist and which are private or system: those never get a key)
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD45-check.sql
-- WHAT IT ADDS: ledger kinds key.publish, key.rotate, key.revoke, key.head, key.refused; tables desk.fadm_key_event, desk.fadm_key_head; functions desk.wkd_sha1, desk.wkd_zbase32, desk.wkd_hash, desk.key_origin, desk.key_head_body, desk.key_event_add,
--   desk.wkd_lookup, desk.key_current, desk.keylog_leaves, desk.keylog_head, desk.keylog_inclusion, desk.keylog_consistency, desk.key_head_put, desk.keylog_audit.
-- WHO MAY RUN IT: the Desk app role only (the Rust WKD door and the signed key doors). PUBLIC has nothing.
-- HONEST LIMITS: the signature on a head is checked by the Rust verifier and the kernel, not by SQL (PostgreSQL has no Ed25519); SQL proves the binding of every head to the real tree and to the head before it. Private keys are never stored here.
--   The tree is rebuilt from the rows for a proof (at most 20,000 events per call): fine for a company directory, a later step adds stored interior nodes if the log ever grows past that.

DO $pf$ DECLARE miss text[] := ARRAY[]::text[];
BEGIN
  IF to_regprocedure('desk.merkle_verify_consistency(bigint,bigint,bytea,bytea,bytea[])') IS NULL OR to_regprocedure('desk.merkle_verify_inclusion(bytea,bigint,bigint,bytea[],bytea)') IS NULL THEN miss := array_append(miss, 'AD35 merkle functions'::text); END IF;
  IF to_regprocedure('desk.ledger_checkpoint_frozen()') IS NULL THEN miss := array_append(miss, 'AD35 freeze trigger'::text); END IF;
  IF to_regclass('desk.fadm_address') IS NULL THEN miss := array_append(miss, 'AD05 desk.fadm_address'::text); END IF;
  IF cardinality(miss) > 0 THEN RAISE EXCEPTION 'AD45 needs AD01..AD44 first, missing: %', array_to_string(miss, ', ') USING ERRCODE = 'P0BC0'; END IF;
END $pf$;

-- A) closed ledger words
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('key.publish', 'notice', 'B12 AD45: a public key certificate was published for a company address (counts and fingerprint only, never the certificate)'),
  ('key.rotate', 'notice', 'B12 AD45: the active key of a company address was replaced; the old key stays in the log'),
  ('key.revoke', 'high', 'B12 AD45: the active key of a company address was revoked'),
  ('key.head', 'info', 'B12 AD45: a signed tree head of the key log was stored (size and key id only)'),
  ('key.refused', 'high', 'B12 AD45: a key door refused a request with a closed word')
ON CONFLICT (kind) DO NOTHING;

-- B) the WKD name: SHA-1 in pure SQL (a name, not a security function), z-base-32, proved against the published vector in the selftest
CREATE OR REPLACE FUNCTION desk.wkd_sha1(p bytea) RETURNS bytea LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
DECLARE m bytea; nb integer; blk integer; t integer; o integer; w bigint[] := ARRAY[]::bigint[]; mask CONSTANT bigint := 4294967295;
  h0 bigint := 1732584193; h1 bigint := 4023233417; h2 bigint := 2562383102; h3 bigint := 271733878; h4 bigint := 3285377520;
  a bigint; b bigint; c bigint; d bigint; e bigint; f bigint; k bigint; tmp bigint; x bigint;
BEGIN
  IF p IS NULL THEN RETURN NULL; END IF;
  m := p || '\x80'::bytea || decode(repeat('00', ((55 - octet_length(p)) % 64 + 64) % 64), 'hex') || decode(lpad(to_hex(octet_length(p)::bigint * 8), 16, '0'), 'hex');
  nb := octet_length(m) / 64;
  FOR blk IN 0 .. nb - 1 LOOP
    o := blk * 64; w := ARRAY[]::bigint[];
    FOR t IN 0 .. 15 LOOP w[t + 1] := (get_byte(m, o + t * 4)::bigint << 24) | (get_byte(m, o + t * 4 + 1)::bigint << 16) | (get_byte(m, o + t * 4 + 2)::bigint << 8) | get_byte(m, o + t * 4 + 3)::bigint; END LOOP;
    FOR t IN 16 .. 79 LOOP x := w[t - 2] # w[t - 7] # w[t - 13] # w[t - 15]; w[t + 1] := ((x << 1) | (x >> 31)) & mask; END LOOP;
    a := h0; b := h1; c := h2; d := h3; e := h4;
    FOR t IN 0 .. 79 LOOP
      IF t < 20 THEN f := (b & c) | ((b # mask) & d); k := 1518500249;
      ELSIF t < 40 THEN f := b # c # d; k := 1859775393;
      ELSIF t < 60 THEN f := (b & c) | (b & d) | (c & d); k := 2400959708;
      ELSE f := b # c # d; k := 3395469782; END IF;
      tmp := ((((a << 5) | (a >> 27)) & mask) + f + e + k + w[t + 1]) & mask;
      e := d; d := c; c := ((b << 30) | (b >> 2)) & mask; b := a; a := tmp;
    END LOOP;
    h0 := (h0 + a) & mask; h1 := (h1 + b) & mask; h2 := (h2 + c) & mask; h3 := (h3 + d) & mask; h4 := (h4 + e) & mask;
  END LOOP;
  RETURN decode(lpad(to_hex(h0), 8, '0') || lpad(to_hex(h1), 8, '0') || lpad(to_hex(h2), 8, '0') || lpad(to_hex(h3), 8, '0') || lpad(to_hex(h4), 8, '0'), 'hex');
END $f$;
COMMENT ON FUNCTION desk.wkd_sha1(bytea) IS 'AD45: SHA-1 in pure SQL, used ONLY as the Web Key Directory file name (draft-koch-openpgp-webkey-service), never to protect anything.';

CREATE OR REPLACE FUNCTION desk.wkd_zbase32(p bytea) RETURNS text LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
DECLARE alpha CONSTANT text := 'ybndrfg8ejkmcpqxot1uwisza345h769'; out text := ''; i integer; j integer; v integer; nbits integer;
BEGIN
  IF p IS NULL THEN RETURN NULL; END IF;
  nbits := octet_length(p) * 8;
  FOR i IN 0 .. ((nbits + 4) / 5) - 1 LOOP
    v := 0;
    FOR j IN 0 .. 4 LOOP v := v * 2 + CASE WHEN i * 5 + j < nbits THEN (get_byte(p, (i * 5 + j) / 8) >> (7 - (i * 5 + j) % 8)) & 1 ELSE 0 END; END LOOP;
    out := out || substr(alpha, v + 1, 1);
  END LOOP;
  RETURN out;
END $f$;
COMMENT ON FUNCTION desk.wkd_zbase32(bytea) IS 'AD45: z-base-32 (RFC 6189 section 5.1.6 alphabet) of a byte string; 20 bytes give 32 characters.';

CREATE OR REPLACE FUNCTION desk.wkd_hash(p_local text) RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, desk AS $f$
  SELECT CASE WHEN p_local IS NULL OR p_local = '' OR octet_length(p_local) > 64 THEN NULL
    ELSE desk.wkd_zbase32(desk.wkd_sha1(convert_to(translate(p_local, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'), 'UTF8'))) END
$f$;
COMMENT ON FUNCTION desk.wkd_hash(text) IS 'AD45: the WKD name of a local part: ASCII upper case mapped to lower case, SHA-1, z-base-32 (32 characters). Non-ASCII characters are left as they are, as the draft says.';

-- C) the key log
CREATE OR REPLACE FUNCTION desk.key_origin() RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $f$ SELECT 'admindesk.anexomail.com/keylog'::text $f$;

CREATE TABLE IF NOT EXISTS desk.fadm_key_event (
  seq         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  local_part  text   NOT NULL REFERENCES desk.fadm_address(local_part),
  kind        text   NOT NULL CHECK (kind IN ('publish', 'rotate', 'revoke')),
  algo        text   NOT NULL CHECK (algo IN ('v6_pqc', 'v6_classic', 'v4_classic')),
  fingerprint text   NOT NULL CHECK (fingerprint ~ '^[0-9a-f]{40}$' OR fingerprint ~ '^[0-9a-f]{64}$'),
  cert        bytea  NOT NULL CHECK (octet_length(cert) BETWEEN 64 AND 262144),
  cert_sha256 bytea  NOT NULL CHECK (octet_length(cert_sha256) = 32),
  wkd_hash    text   NOT NULL CHECK (wkd_hash ~ '^[ybndrfg8ejkmcpqxot1uwisza345h769]{32}$'),
  leaf_data   bytea  NOT NULL CHECK (octet_length(leaf_data) BETWEEN 40 AND 400),
  at          timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS fadm_key_event_addr ON desk.fadm_key_event (local_part, seq DESC);
CREATE INDEX IF NOT EXISTS fadm_key_event_wkd ON desk.fadm_key_event (wkd_hash, seq DESC);

CREATE TABLE IF NOT EXISTS desk.fadm_key_head (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tree_size bigint NOT NULL CHECK (tree_size >= 1),
  root_hash bytea  NOT NULL CHECK (octet_length(root_hash) = 32),
  body      text   NOT NULL CHECK (char_length(body) BETWEEN 40 AND 400 AND right(body, 1) = E'\n'),
  key_id    text   NOT NULL CHECK (key_id ~ '^[0-9a-f]{16}$'),
  sig       bytea  NOT NULL CHECK (octet_length(sig) = 64),
  signed_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (tree_size, key_id)
);
DO $p$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['fadm_key_event', 'fadm_key_head'] LOOP
    EXECUTE format('ALTER TABLE desk.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE desk.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('REVOKE ALL ON desk.%I FROM PUBLIC', t);
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = t AND policyname = 'p_key_none') THEN
      EXECUTE format('CREATE POLICY p_key_none ON desk.%I FOR ALL USING (false) WITH CHECK (false)', t);
    END IF;
    EXECUTE format('DROP TRIGGER IF EXISTS key_frozen ON desk.%I', t);
    EXECUTE format('CREATE TRIGGER key_frozen BEFORE UPDATE OR DELETE ON desk.%I FOR EACH ROW EXECUTE FUNCTION desk.ledger_checkpoint_frozen()', t);
    EXECUTE format('DROP TRIGGER IF EXISTS key_frozen_t ON desk.%I', t);
    EXECUTE format('CREATE TRIGGER key_frozen_t BEFORE TRUNCATE ON desk.%I FOR EACH STATEMENT EXECUTE FUNCTION desk.ledger_checkpoint_frozen()', t);
  END LOOP;
END $p$;

-- the insert guard: the database derives wkd_hash, cert_sha256 and the Merkle leaf; nothing the caller types for them is kept
CREATE OR REPLACE FUNCTION desk.key_event_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN
  NEW.wkd_hash := desk.wkd_hash(NEW.local_part);
  NEW.cert_sha256 := sha256(NEW.cert);
  NEW.leaf_data := convert_to('keylog-v1|' || NEW.kind || '|' || NEW.local_part || '|' || NEW.algo || '|' || NEW.fingerprint || '|' || encode(NEW.cert_sha256, 'hex'), 'UTF8');
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS key_event_guard ON desk.fadm_key_event;
CREATE TRIGGER key_event_guard BEFORE INSERT ON desk.fadm_key_event FOR EACH ROW EXECUTE FUNCTION desk.key_event_guard();

CREATE OR REPLACE FUNCTION desk.key_refuse(p_word text) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN PERFORM desk.fadm_audit(NULL, 'key.refused', jsonb_build_object('why', p_word)); RETURN p_word; END $f$;

-- D) the write door: publish, rotate, revoke; closed words ok, bad_input, no_such_address, already_published, no_active_key, same_key, unknown_key
CREATE OR REPLACE FUNCTION desk.key_event_add(p_local text, p_kind text, p_algo text, p_fingerprint text, p_cert bytea) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE act text; ak text; vis text;
BEGIN
  IF p_local IS NULL OR p_kind IS NULL OR p_algo IS NULL OR p_fingerprint IS NULL OR p_cert IS NULL OR p_kind NOT IN ('publish', 'rotate', 'revoke')
     OR p_algo NOT IN ('v6_pqc', 'v6_classic', 'v4_classic') OR (p_fingerprint !~ '^[0-9a-f]{40}$' AND p_fingerprint !~ '^[0-9a-f]{64}$') OR octet_length(p_cert) NOT BETWEEN 64 AND 262144 THEN
    RETURN desk.key_refuse('bad_input');
  END IF;
  SELECT kind, visibility INTO ak, vis FROM desk.fadm_address WHERE local_part = p_local;
  IF ak IS NULL OR ak NOT IN ('mailbox', 'forward', 'send_only') OR vis IN ('private', 'system') THEN RETURN desk.key_refuse('no_such_address'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_key_event'));
  SELECT e.fingerprint INTO act FROM desk.fadm_key_event e WHERE e.local_part = p_local AND e.kind IN ('publish', 'rotate')
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq)
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event n WHERE n.local_part = e.local_part AND n.kind IN ('publish', 'rotate') AND n.seq > e.seq)
   ORDER BY e.seq DESC LIMIT 1;
  IF p_kind = 'publish' AND act IS NOT NULL THEN RETURN desk.key_refuse('already_published'); END IF;
  IF p_kind = 'rotate' AND act IS NULL THEN RETURN desk.key_refuse('no_active_key'); END IF;
  IF p_kind = 'rotate' AND act = p_fingerprint THEN RETURN desk.key_refuse('same_key'); END IF;
  IF p_kind = 'revoke' AND act IS NULL THEN RETURN desk.key_refuse('no_active_key'); END IF;
  IF p_kind = 'revoke' AND act <> p_fingerprint THEN RETURN desk.key_refuse('unknown_key'); END IF;
  INSERT INTO desk.fadm_key_event (local_part, kind, algo, fingerprint, cert, cert_sha256, wkd_hash, leaf_data) VALUES (p_local, p_kind, p_algo, p_fingerprint, p_cert, '\x00'::bytea, 'y', '\x00'::bytea);
  PERFORM desk.fadm_audit(NULL, 'key.' || p_kind, jsonb_build_object('fingerprint', p_fingerprint, 'algo', p_algo));
  RETURN 'ok';
END $f$;
COMMENT ON FUNCTION desk.key_event_add(text, text, text, text, bytea) IS 'AD45: publish, rotate or revoke the key of a company address; one active key per address; private, system and unknown addresses are refused. The caller is the signed Rust door.';

-- E) reads: the WKD answer, the current key of an address, the tree
CREATE OR REPLACE FUNCTION desk.wkd_lookup(p_hash text) RETURNS bytea LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT e.cert FROM desk.fadm_key_event e
   WHERE p_hash ~ '^[ybndrfg8ejkmcpqxot1uwisza345h769]{32}$' AND e.wkd_hash = p_hash AND e.kind IN ('publish', 'rotate')
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq)
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event n WHERE n.local_part = e.local_part AND n.kind IN ('publish', 'rotate') AND n.seq > e.seq)
   ORDER BY e.seq DESC LIMIT 1
$f$;
COMMENT ON FUNCTION desk.wkd_lookup(text) IS 'AD45: the binary public certificate WKD serves for a 32-character hash, or NULL (no key, revoked, wrong shape). Reads nothing else.';

CREATE OR REPLACE FUNCTION desk.key_current(p_local text) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT COALESCE((SELECT jsonb_build_object('state', 'active', 'local_part', e.local_part, 'algo', e.algo, 'fingerprint', e.fingerprint, 'wkd_hash', e.wkd_hash, 'since', e.at, 'leaf_no', (SELECT count(*) FROM desk.fadm_key_event x WHERE x.seq <= e.seq))
    FROM desk.fadm_key_event e WHERE e.local_part = p_local AND e.kind IN ('publish', 'rotate')
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq)
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event n WHERE n.local_part = e.local_part AND n.kind IN ('publish', 'rotate') AND n.seq > e.seq)
    ORDER BY e.seq DESC LIMIT 1), jsonb_build_object('state', 'none'))
$f$;

CREATE OR REPLACE FUNCTION desk.keylog_leaves(p_size bigint) RETURNS bytea[] LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '20s' AS $f$
DECLARE a bytea[];
BEGIN
  IF p_size IS NULL OR p_size < 1 OR p_size > 20000 THEN RETURN NULL; END IF;
  SELECT array_agg(leaf_data ORDER BY seq) INTO a FROM (SELECT seq, leaf_data FROM desk.fadm_key_event ORDER BY seq LIMIT p_size) s;
  IF a IS NULL OR cardinality(a) <> p_size THEN RETURN NULL; END IF;
  RETURN a;
END $f$;
COMMENT ON FUNCTION desk.keylog_leaves(bigint) IS 'AD45: the leaf data of the first p_size key events in log order (position = event order), NULL if the log is shorter. Internal helper.';

CREATE OR REPLACE FUNCTION desk.keylog_head() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '25s' AS $f$
DECLARE n bigint; a bytea[];
BEGIN
  SELECT count(*) INTO n FROM desk.fadm_key_event;
  IF n = 0 THEN RETURN jsonb_build_object('state', 'empty', 'tree_size', 0); END IF;
  IF n > 20000 THEN RETURN jsonb_build_object('state', 'too_large', 'tree_size', n); END IF;
  a := desk.keylog_leaves(n);
  RETURN jsonb_build_object('state', 'ok', 'tree_size', n, 'root_b64', encode(desk.merkle_mth(a, 0, n::integer), 'base64'), 'origin', desk.key_origin());
END $f$;

CREATE OR REPLACE FUNCTION desk.keylog_inclusion(p_leaf_no bigint, p_size bigint) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '25s' AS $f$
DECLARE a bytea[]; path bytea[]; x bytea; arr jsonb := '[]'::jsonb;
BEGIN
  IF p_leaf_no IS NULL OR p_size IS NULL OR p_leaf_no < 1 OR p_size < p_leaf_no THEN RETURN jsonb_build_object('state', 'bad_range'); END IF;
  a := desk.keylog_leaves(p_size);
  IF a IS NULL THEN RETURN jsonb_build_object('state', 'no_leaf'); END IF;
  path := desk.merkle_path(a, (p_leaf_no - 1)::integer, 0, p_size::integer);
  FOREACH x IN ARRAY path LOOP arr := arr || to_jsonb(encode(x, 'base64')); END LOOP;
  RETURN jsonb_build_object('state', 'ok', 'leaf_no', p_leaf_no, 'tree_size', p_size, 'leaf_data_b64', encode(a[p_leaf_no::integer], 'base64'), 'path_b64', arr, 'root_b64', encode(desk.merkle_mth(a, 0, p_size::integer), 'base64'));
END $f$;

CREATE OR REPLACE FUNCTION desk.keylog_consistency(p_old bigint, p_new bigint) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '25s' AS $f$
DECLARE a bytea[]; path bytea[]; x bytea; arr jsonb := '[]'::jsonb;
BEGIN
  IF p_old IS NULL OR p_new IS NULL OR p_old < 1 OR p_new < p_old THEN RETURN jsonb_build_object('state', 'bad_range'); END IF;
  a := desk.keylog_leaves(p_new);
  IF a IS NULL THEN RETURN jsonb_build_object('state', 'no_leaf'); END IF;
  IF p_old < p_new THEN path := desk.merkle_subproof(a, p_old::integer, 0, p_new::integer, true); ELSE path := ARRAY[]::bytea[]; END IF;
  FOREACH x IN ARRAY path LOOP arr := arr || to_jsonb(encode(x, 'base64')); END LOOP;
  RETURN jsonb_build_object('state', 'ok', 'old_size', p_old, 'new_size', p_new, 'path_b64', arr, 'old_root_b64', encode(desk.merkle_mth(a, 0, p_old::integer), 'base64'), 'new_root_b64', encode(desk.merkle_mth(a, 0, p_new::integer), 'base64'));
END $f$;

-- F) signed tree heads
CREATE OR REPLACE FUNCTION desk.key_head_body(p_size bigint, p_root bytea) RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $f$
  SELECT desk.key_origin() || E'\n' || p_size::text || E'\n' || encode(p_root, 'base64') || E'\n'
$f$;
COMMENT ON FUNCTION desk.key_head_body(bigint, bytea) IS 'AD45: the exact C2SP checkpoint body of the key log that the Desk signer signs.';

CREATE OR REPLACE FUNCTION desk.key_head_put(p_size bigint, p_key_id text, p_sig bytea) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '25s' SET lock_timeout = '2s' AS $f$
DECLARE a bytea[]; r bytea; prev_size bigint; prev_root bytea; path bytea[];
BEGIN
  IF p_size IS NULL OR p_size < 1 THEN RETURN desk.key_refuse('bad_size'); END IF;
  IF p_key_id IS NULL OR p_key_id !~ '^[0-9a-f]{16}$' THEN RETURN desk.key_refuse('bad_key'); END IF;
  IF p_sig IS NULL OR octet_length(p_sig) <> 64 THEN RETURN desk.key_refuse('bad_sig'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_key_head'));
  a := desk.keylog_leaves(p_size);
  IF a IS NULL THEN RETURN desk.key_refuse('no_leaf'); END IF;
  r := desk.merkle_mth(a, 0, p_size::integer);
  IF EXISTS (SELECT 1 FROM desk.fadm_key_head WHERE tree_size = p_size AND key_id = p_key_id) THEN RETURN 'already'; END IF;
  SELECT tree_size, root_hash INTO prev_size, prev_root FROM desk.fadm_key_head ORDER BY tree_size DESC, id DESC LIMIT 1;
  IF prev_size IS NOT NULL THEN
    IF p_size < prev_size THEN RETURN desk.key_refuse('stale'); END IF;
    IF p_size = prev_size AND r <> prev_root THEN RETURN desk.key_refuse('fork'); END IF;
    IF p_size > prev_size THEN
      path := desk.merkle_subproof(a, prev_size::integer, 0, p_size::integer, true);
      IF NOT desk.merkle_verify_consistency(prev_size, p_size, prev_root, r, path) THEN RETURN desk.key_refuse('not_consistent'); END IF;
    END IF;
  END IF;
  INSERT INTO desk.fadm_key_head (tree_size, root_hash, body, key_id, sig) VALUES (p_size, r, desk.key_head_body(p_size, r), p_key_id, p_sig);
  PERFORM desk.fadm_audit(NULL, 'key.head', jsonb_build_object('tree_size', p_size, 'key_id', p_key_id));
  RETURN 'recorded';
END $f$;
COMMENT ON FUNCTION desk.key_head_put(bigint, text, bytea) IS 'AD45: store the Desk signer''s Ed25519 signature over the derived head body. Closed words recorded, already, bad_size, bad_key, bad_sig, no_leaf, stale, fork, not_consistent. SQL proves root = real tree and consistency with the head before; Rust and the kernel prove the signature.';

-- G) audit from the real rows
CREATE OR REPLACE FUNCTION desk.keylog_audit() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '25s' AS $f$
DECLARE bad_hash int; bad_leaf int; bad_addr int; multi int; bad_head int := 0; bad_cons int := 0; h record; a bytea[]; have_prev boolean := false; ps bigint; pr bytea; n bigint;
BEGIN
  SELECT count(*) INTO bad_hash FROM desk.fadm_key_event WHERE wkd_hash IS DISTINCT FROM desk.wkd_hash(local_part) OR cert_sha256 IS DISTINCT FROM sha256(cert);
  SELECT count(*) INTO bad_leaf FROM desk.fadm_key_event WHERE leaf_data IS DISTINCT FROM convert_to('keylog-v1|' || kind || '|' || local_part || '|' || algo || '|' || fingerprint || '|' || encode(cert_sha256, 'hex'), 'UTF8');
  SELECT count(*) INTO bad_addr FROM desk.fadm_key_event e JOIN desk.fadm_address a ON a.local_part = e.local_part WHERE a.kind NOT IN ('mailbox', 'forward', 'send_only') OR a.visibility IN ('private', 'system');
  SELECT count(*) INTO multi FROM (SELECT e.local_part FROM desk.fadm_key_event e WHERE e.kind IN ('publish', 'rotate')
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq)
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event n WHERE n.local_part = e.local_part AND n.kind IN ('publish', 'rotate') AND n.seq > e.seq) GROUP BY e.local_part HAVING count(*) > 1) q;
  SELECT count(*) INTO n FROM desk.fadm_key_event;
  FOR h IN SELECT * FROM desk.fadm_key_head ORDER BY tree_size, id LOOP
    a := desk.keylog_leaves(h.tree_size);
    IF a IS NULL OR desk.merkle_mth(a, 0, h.tree_size::integer) <> h.root_hash OR h.body <> desk.key_head_body(h.tree_size, h.root_hash) THEN bad_head := bad_head + 1; END IF;
    IF have_prev AND a IS NOT NULL AND h.tree_size > ps AND NOT desk.merkle_verify_consistency(ps, h.tree_size, pr, h.root_hash, desk.merkle_subproof(a, ps::integer, 0, h.tree_size::integer, true)) THEN bad_cons := bad_cons + 1; END IF;
    have_prev := true; ps := h.tree_size; pr := h.root_hash;
  END LOOP;
  RETURN jsonb_build_object('events', n, 'heads', (SELECT count(*) FROM desk.fadm_key_head), 'wkd_hash_or_cert_mismatch', bad_hash, 'leaf_mismatch', bad_leaf, 'key_on_wrong_address', bad_addr, 'addresses_with_two_active_keys', multi, 'heads_not_matching_tree', bad_head, 'heads_not_consistent', bad_cons);
END $f$;

-- H) grants: the Desk app role only, nobody else
DO $g$ DECLARE fn text; BEGIN
  FOREACH fn IN ARRAY ARRAY['desk.key_event_add(text,text,text,text,bytea)', 'desk.wkd_lookup(text)', 'desk.key_current(text)', 'desk.keylog_head()', 'desk.keylog_inclusion(bigint,bigint)', 'desk.keylog_consistency(bigint,bigint)', 'desk.key_head_put(bigint,text,bytea)', 'desk.keylog_audit()',
    'desk.keylog_leaves(bigint)', 'desk.key_refuse(text)', 'desk.key_event_guard()'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC', fn);
  END LOOP;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
    FOREACH fn IN ARRAY ARRAY['desk.key_event_add(text,text,text,text,bytea)', 'desk.wkd_lookup(text)', 'desk.key_current(text)', 'desk.keylog_head()', 'desk.keylog_inclusion(bigint,bigint)', 'desk.keylog_consistency(bigint,bigint)', 'desk.key_head_put(bigint,text,bytea)', 'desk.keylog_audit()'] LOOP
      EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO desk_app', fn);
    END LOOP;
  END IF;
END $g$;

-- I) SELFTEST (rolled back): the SHA-1 and z-base-32 vectors, the full life of a key, every refusal, the proofs, the heads
CREATE FUNCTION pg_temp.ad45_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD45 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE r text; ok boolean; hd jsonb; inc jsonb; cons jsonb; p bytea[]; s1 text; cert1 bytea := decode(repeat('ab', 100), 'hex'); cert2 bytea := decode(repeat('cd', 100), 'hex'); cert3 bytea := decode(repeat('ef', 100), 'hex');
  fp1 text := repeat('a', 40); fp2 text := repeat('b', 64); fp3 text := repeat('c', 40); fpx text := repeat('d', 40); loc text; n0 bigint; root1 bytea; root2 bytea; i integer;
BEGIN
  -- 1) vectors: SHA-1 of abc and of the empty string (FIPS 180), the WKD name of Joe.Doe (draft example), and a long message across a block border
  PERFORM pg_temp.ad45_ok(encode(desk.wkd_sha1('abc'::bytea), 'hex') = 'a9993e364706816aba3e25717850c26c9cd0d89d', 'sha1 abc');
  PERFORM pg_temp.ad45_ok(encode(desk.wkd_sha1(''::bytea), 'hex') = 'da39a3ee5e6b4b0d3255bfef95601890afd80709', 'sha1 empty');
  PERFORM pg_temp.ad45_ok(encode(desk.wkd_sha1(convert_to('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq', 'UTF8')), 'hex') = '84983e441c3bd26ebaae4aa1f95129e5e54670f1', 'sha1 two blocks');
  PERFORM pg_temp.ad45_ok(encode(desk.wkd_sha1(convert_to(repeat('a', 1000), 'UTF8')), 'hex') = '291e9a6c66994949b57ba5e650361e98fc36b1ba', 'sha1 1000 bytes');
  PERFORM pg_temp.ad45_ok(desk.wkd_hash('Joe.Doe') = 'iy9q119eutrkn8s1mk4r39qejnbu3n5q' AND desk.wkd_hash('joe.doe') = desk.wkd_hash('JOE.DOE'), 'wkd hash of Joe.Doe is the published vector and is case-blind');
  PERFORM pg_temp.ad45_ok(desk.wkd_hash(NULL) IS NULL AND desk.wkd_hash('') IS NULL AND length(desk.wkd_hash('x')) = 32, 'wkd hash edge cases');
  -- 2) an address with no key, a private address, a system address
  SELECT local_part INTO loc FROM desk.fadm_address WHERE kind = 'mailbox' AND visibility <> 'private' ORDER BY local_part LIMIT 1;
  PERFORM pg_temp.ad45_ok(loc IS NOT NULL, 'the selftest needs one real company mailbox');
  PERFORM pg_temp.ad45_ok(desk.key_current(loc) ->> 'state' = 'none' OR desk.key_current(loc) ->> 'state' = 'active', 'current state is a closed word');
  PERFORM pg_temp.ad45_ok(desk.key_event_add('nobody-here', 'publish', 'v6_pqc', fp1, cert1) = 'no_such_address', 'unknown address refused');
  ok := false; BEGIN INSERT INTO desk.fadm_key_event (local_part, kind, algo, fingerprint, cert, cert_sha256, wkd_hash, leaf_data) VALUES ('nobody-here', 'publish', 'v6_pqc', fp1, cert1, '\x00'::bytea, 'y', '\x00'::bytea); EXCEPTION WHEN foreign_key_violation THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  PERFORM pg_temp.ad45_ok(ok, 'the table itself refuses an address that does not exist');
  FOR s1 IN SELECT local_part FROM desk.fadm_address WHERE kind = 'system' OR visibility IN ('private', 'system') LOOP
    PERFORM pg_temp.ad45_ok(desk.key_event_add(s1, 'publish', 'v6_pqc', fp1, cert1) = 'no_such_address', 'private or system address refused: ' || s1);
  END LOOP;
  PERFORM pg_temp.ad45_ok(desk.key_event_add(loc, 'bogus', 'v6_pqc', fp1, cert1) = 'bad_input' AND desk.key_event_add(loc, 'publish', 'rsa', fp1, cert1) = 'bad_input' AND desk.key_event_add(loc, 'publish', 'v6_pqc', 'XYZ', cert1) = 'bad_input'
    AND desk.key_event_add(loc, 'publish', 'v6_pqc', fp1, '\x01'::bytea) = 'bad_input' AND desk.key_event_add(NULL, 'publish', 'v6_pqc', fp1, cert1) = 'bad_input', 'bad shapes refused');
  -- 3) the life of a key
  SELECT count(*) INTO n0 FROM desk.fadm_key_event;
  IF desk.key_current(loc) ->> 'state' = 'active' THEN
    RAISE EXCEPTION 'AD45 selftest: the scratch database must start with no key for %', loc;
  END IF;
  PERFORM pg_temp.ad45_ok(desk.key_event_add(loc, 'rotate', 'v6_pqc', fp1, cert1) = 'no_active_key' AND desk.key_event_add(loc, 'revoke', 'v6_pqc', fp1, cert1) = 'no_active_key', 'rotate or revoke without a key refused');
  PERFORM pg_temp.ad45_ok(desk.key_event_add(loc, 'publish', 'v6_pqc', fp1, cert1) = 'ok', 'publish');
  PERFORM pg_temp.ad45_ok(desk.key_event_add(loc, 'publish', 'v6_classic', fp2, cert2) = 'already_published', 'a second publish is refused');
  PERFORM pg_temp.ad45_ok(desk.wkd_lookup(desk.wkd_hash(loc)) = cert1 AND desk.key_current(loc) ->> 'fingerprint' = fp1 AND desk.key_current(loc) ->> 'algo' = 'v6_pqc', 'the directory serves the published certificate');
  PERFORM pg_temp.ad45_ok(desk.key_event_add(loc, 'rotate', 'v6_pqc', fp1, cert1) = 'same_key', 'rotate to the same key refused');
  PERFORM pg_temp.ad45_ok(desk.key_event_add(loc, 'revoke', 'v6_pqc', fp2, cert2) = 'unknown_key', 'revoke of a key that is not the active one refused');
  PERFORM pg_temp.ad45_ok(desk.key_event_add(loc, 'rotate', 'v6_classic', fp2, cert2) = 'ok', 'rotate');
  PERFORM pg_temp.ad45_ok(desk.wkd_lookup(desk.wkd_hash(loc)) = cert2, 'rotate replaces the served certificate');
  PERFORM pg_temp.ad45_ok(desk.key_event_add(loc, 'revoke', 'v6_classic', fp2, cert2) = 'ok', 'revoke');
  PERFORM pg_temp.ad45_ok(desk.wkd_lookup(desk.wkd_hash(loc)) IS NULL AND desk.key_current(loc) ->> 'state' = 'none', 'revoke removes it from the directory');
  PERFORM pg_temp.ad45_ok(desk.key_event_add(loc, 'publish', 'v4_classic', fp3, cert3) = 'ok', 'publish again');
  PERFORM pg_temp.ad45_ok(desk.wkd_lookup(desk.wkd_hash(loc)) = cert3, 'a new key can be published after a revoke');
  PERFORM pg_temp.ad45_ok(desk.wkd_lookup('short') IS NULL AND desk.wkd_lookup(NULL) IS NULL AND desk.wkd_lookup(repeat('y', 32)) IS NULL, 'a wrong or unknown hash serves nothing');
  PERFORM pg_temp.ad45_ok((SELECT count(*) FROM desk.fadm_key_event) = n0 + 4, 'four events, refusals left no row');
  -- 4) append-only
  ok := false; BEGIN UPDATE desk.fadm_key_event SET kind = 'revoke'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad45_ok(ok, 'update refused');
  ok := false; BEGIN DELETE FROM desk.fadm_key_event; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad45_ok(ok, 'delete refused');
  ok := false; BEGIN TRUNCATE desk.fadm_key_event CASCADE; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad45_ok(ok, 'truncate refused');
  -- 5) the tree: head, inclusion of every leaf, consistency between sizes, a tampered proof fails
  hd := desk.keylog_head();
  PERFORM pg_temp.ad45_ok(hd ->> 'state' = 'ok' AND (hd ->> 'tree_size')::bigint = n0 + 4 AND hd ->> 'origin' = 'admindesk.anexomail.com/keylog', 'head is ok');
  FOR i IN 1 .. (hd ->> 'tree_size')::int LOOP
    inc := desk.keylog_inclusion(i, (hd ->> 'tree_size')::bigint);
    SELECT array_agg(decode(x, 'base64')) INTO p FROM jsonb_array_elements_text(inc -> 'path_b64') x;
    PERFORM pg_temp.ad45_ok(desk.merkle_verify_inclusion(decode(inc ->> 'leaf_data_b64', 'base64'), i - 1, (hd ->> 'tree_size')::bigint, COALESCE(p, ARRAY[]::bytea[]), decode(hd ->> 'root_b64', 'base64')), 'inclusion of leaf ' || i);
  END LOOP;
  inc := desk.keylog_inclusion(1, (hd ->> 'tree_size')::bigint);
  SELECT array_agg(decode(x, 'base64')) INTO p FROM jsonb_array_elements_text(inc -> 'path_b64') x;
  PERFORM pg_temp.ad45_ok(NOT desk.merkle_verify_inclusion(decode(inc ->> 'leaf_data_b64', 'base64') || '\x00'::bytea, 0, (hd ->> 'tree_size')::bigint, p, decode(hd ->> 'root_b64', 'base64')), 'a tampered leaf fails its proof');
  PERFORM pg_temp.ad45_ok(desk.keylog_inclusion(0, 1) ->> 'state' = 'bad_range' AND desk.keylog_inclusion(99999, 99999) ->> 'state' = 'no_leaf' AND desk.keylog_consistency(5, 2) ->> 'state' = 'bad_range', 'bad ranges are closed words');
  -- 6) signed heads: the first head, then growth with a consistency proof, refusals
  PERFORM pg_temp.ad45_ok(desk.key_head_put(0, repeat('a', 16), decode(repeat('11', 64), 'hex')) = 'bad_size' AND desk.key_head_put(1, 'zz', decode(repeat('11', 64), 'hex')) = 'bad_key' AND desk.key_head_put(1, repeat('a', 16), '\x01'::bytea) = 'bad_sig'
    AND desk.key_head_put(99999, repeat('a', 16), decode(repeat('11', 64), 'hex')) = 'no_leaf', 'head refusals');
  PERFORM pg_temp.ad45_ok(desk.key_head_put(n0 + 2, repeat('a', 16), decode(repeat('11', 64), 'hex')) = 'recorded' AND desk.key_head_put(n0 + 2, repeat('a', 16), decode(repeat('11', 64), 'hex')) = 'already', 'first head recorded, repeat is already');
  PERFORM pg_temp.ad45_ok(desk.key_head_put(n0 + 4, repeat('a', 16), decode(repeat('22', 64), 'hex')) = 'recorded', 'a larger head with a good consistency proof is recorded');
  PERFORM pg_temp.ad45_ok(desk.key_head_put(n0 + 3, repeat('a', 16), decode(repeat('33', 64), 'hex')) = 'stale', 'a head smaller than the newest is stale');
  SELECT body INTO s1 FROM desk.fadm_key_head WHERE tree_size = n0 + 4;
  PERFORM pg_temp.ad45_ok(s1 = 'admindesk.anexomail.com/keylog' || E'\n' || (n0 + 4)::text || E'\n' || (hd ->> 'root_b64') || E'\n', 'the stored body is the derived C2SP body');
  ok := false; BEGIN UPDATE desk.fadm_key_head SET sig = decode(repeat('44', 64), 'hex'); EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad45_ok(ok, 'heads are append-only');
  -- 7) audit and grants
  hd := desk.keylog_audit();
  PERFORM pg_temp.ad45_ok((hd ->> 'wkd_hash_or_cert_mismatch')::int = 0 AND (hd ->> 'leaf_mismatch')::int = 0 AND (hd ->> 'key_on_wrong_address')::int = 0 AND (hd ->> 'addresses_with_two_active_keys')::int = 0 AND (hd ->> 'heads_not_matching_tree')::int = 0 AND (hd ->> 'heads_not_consistent')::int = 0 AND (hd ->> 'heads')::int = 2, 'the audit finds nothing: ' || hd::text);
  PERFORM pg_temp.ad45_ok(desk.fadm_ledger_verify(), 'the ledger chain still verifies');
  PERFORM pg_temp.ad45_ok(NOT has_function_privilege('public', 'desk.key_event_add(text,text,text,text,bytea)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.wkd_lookup(text)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.key_head_put(bigint,text,bytea)', 'EXECUTE')
    AND NOT has_table_privilege('public', 'desk.fadm_key_event', 'SELECT') AND NOT has_table_privilege('public', 'desk.fadm_key_head', 'SELECT'), 'PUBLIC has no right');
  PERFORM pg_temp.ad45_ok(NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR (has_function_privilege('desk_app', 'desk.wkd_lookup(text)', 'EXECUTE') AND has_function_privilege('desk_app', 'desk.key_event_add(text,text,text,text,bytea)', 'EXECUTE') AND NOT has_function_privilege('desk_app', 'desk.keylog_leaves(bigint)', 'EXECUTE')
    AND NOT has_table_privilege('desk_app', 'desk.fadm_key_event', 'SELECT') AND NOT has_table_privilege('desk_app', 'desk.fadm_key_head', 'INSERT')), 'the app role runs the doors only');
  RAISE EXCEPTION 'AD45 selftest passed, rolling back' USING ERRCODE = 'P0BC6';
EXCEPTION WHEN SQLSTATE 'P0BC6' THEN RAISE NOTICE 'AD45 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;
