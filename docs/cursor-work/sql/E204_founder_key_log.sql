
-- E204 (phase FV, card B12 = BL-48 KEY TRANSPARENCY, FOUNDER COPY, 1 Dec 2026 PKT): THE FOUNDER'S PROVABLE KEY LOG, THE SIGNED HEAD AND ITS POST-QUANTUM HALF. NEW file on top of E102 and E203; neither is edited.
-- COPY SYSTEM (his 1 Dec 2026 02:05 order: "SQL EDIT KERO, RENAME KERO, FOUNDER KE MUTABIQ LIKH DO"): this file = the Desk files AD35 (Merkle block, lines 427-522) + AD45 + AD46 + AD47, renamed by docs/cursor-work/server/carbon-copy.py (layer sql-keylog)
--   plus the founder adaptations in docs/claude/carbon-copy/sql-keylog.json. The gate COPY SYSTEM fails a hand edit. Desk names -> founder names: desk.fadm_key_* -> public.fkey_*, desk.merkle_* -> public.fkey_merkle_*, desk.keylog_* -> public.fkeylog_*, desk.wkd_* -> public.fkey_wkd_*,
--   desk.fadm_address -> public.fkey_address, desk.fadm_audit -> public.fkey_note (one door into founder_audit_append), desk_app -> service_role.
-- SCHEMA-FIRST: read before writing: E102 (public.founder_accounts(user_id), public.founder_audit_append(uuid,text,text,text,jsonb), public.founder_audit_verify), E203 (public.fvault_frozen pattern, fvault_openpgp_scan, the service_role grant pattern), and the Desk sources AD35, AD45, AD46, AD47.
-- ADVANCE-RESEARCH: [FV] B12 founder copy (docs/claude/anexomail-command-center/admin-desk/D6-B12-KEY-TRANSPARENCY-RESEARCH-LIST-30NOV.md and D6-B12-STEP-E-MLDSA-HYBRID-RESEARCH-LIST-30NOV.md, read again for this copy): RFC 9162 Merkle proofs, C2SP tlog-checkpoint, draft-koch-openpgp-webkey-service-22, RFC 9980, draft-ietf-lamps-pq-composite-sigs, OWASP Logging.
-- DECISION-READ: docs/claude/B12-FOUNDER-COPY-AUDIT-01DEC.md and docs/claude/COPY-SYSTEM-LAW-01DEC.md (which Desk files are copied, what the founder adapts, what stays Desk-only).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E204.sql
-- WHAT IT ADDS: tables public.fkey_address, public.fkey_event, public.fkey_head, public.fkey_head_pq, public.fkey_pq_signer; functions public.fkey_frozen, public.fkey_note, the RFC 9162 Merkle functions public.fkey_merkle_*, the WKD name functions public.fkey_wkd_*, the key log doors public.fkey_event_add, public.fkeylog_head / inclusion / consistency / signed_head / heads / as_of / head_audit, public.fkey_head_put and the post-quantum half doors of the old AD47.
-- WHO MAY RUN IT: the installer role (sql-run.sh). The founder doors (service_role) get the doors only; PUBLIC, anon and authenticated have nothing.
-- RULE 52 COMBO: S=yes M=N/A L=yes. HONEST LIMITS: as the Desk source: the signatures are checked by the Rust verifier and the browser kernel, not by SQL.

DO $fp$ BEGIN
  IF to_regclass('public.founder_accounts') IS NULL OR to_regprocedure('public.founder_audit_append(uuid,text,text,text,jsonb)') IS NULL OR to_regprocedure('public.fvault_frozen()') IS NULL THEN
    RAISE EXCEPTION 'E204 needs E102 (founder_accounts, founder_audit_append) and E203 first' USING ERRCODE = 'P0BC9';
  END IF;
END $fp$;

-- FOUNDER HELPERS the Desk copy leans on (the Desk has them in AD01/AD05/AD35): the append-only freeze, the one audit door, the address list a key may belong to
CREATE OR REPLACE FUNCTION public.fkey_frozen() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN RAISE EXCEPTION 'E204: this table is append-only' USING ERRCODE = 'insufficient_privilege'; END $f$;
CREATE OR REPLACE FUNCTION public.fkey_note(p_actor uuid, p_kind text, p_meta jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
DECLARE a uuid := COALESCE(p_actor, (SELECT user_id FROM public.founder_accounts ORDER BY user_id LIMIT 1));
BEGIN
  IF a IS NULL THEN RAISE EXCEPTION 'E204: no founder account to attribute the key log line to' USING ERRCODE = 'P0BC7'; END IF;
  PERFORM public.founder_audit_append(a, p_kind, 'key-log', 'key log door, closed words and counts only', COALESCE(p_meta, '{}'::jsonb));
END $f$;
CREATE TABLE IF NOT EXISTS public.fkey_address (
  local_part text PRIMARY KEY CHECK (local_part ~ '^[a-z0-9._-]{1,64}$'),
  kind       text NOT NULL CHECK (kind IN ('mailbox', 'forward', 'send_only', 'system')),
  visibility text NOT NULL CHECK (visibility IN ('staff', 'restricted', 'private', 'system')),
  purpose    text NOT NULL CHECK (char_length(purpose) BETWEEN 3 AND 300),
  created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
ALTER TABLE public.fkey_address ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fkey_address FORCE ROW LEVEL SECURITY;
REVOKE ALL ON public.fkey_address FROM PUBLIC, anon, authenticated;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'fkey_address' AND policyname = 'p_fkey_address_none') THEN
    CREATE POLICY p_fkey_address_none ON public.fkey_address FOR ALL USING (false) WITH CHECK (false);
  END IF;
  DROP TRIGGER IF EXISTS fkey_address_frozen ON public.fkey_address;
  CREATE TRIGGER fkey_address_frozen BEFORE UPDATE OR DELETE ON public.fkey_address FOR EACH ROW EXECUTE FUNCTION public.fkey_frozen();
  DROP TRIGGER IF EXISTS fkey_address_frozen_t ON public.fkey_address;
  CREATE TRIGGER fkey_address_frozen_t BEFORE TRUNCATE ON public.fkey_address FOR EACH STATEMENT EXECUTE FUNCTION public.fkey_frozen();
END $p$;

-- E) RFC 9162 MERKLE TREE OVER THE LEDGER (section 2.1: leaf = SHA-256(0x00 || data), node = SHA-256(0x01 || left || right), split at the largest power of two below n) ----------------------------------
-- WHY: the hash chain proves order only if somebody walks all of it. A Merkle root lets an outside monitor check ONE line (inclusion proof, log n hashes) or check that today's head extends yesterday's head (consistency proof)
-- without the whole ledger. Leaf data = the chain hash of ledger line seq, so the Merkle tree is welded to the chain AD01 already guarantees. Tree size n covers ledger lines 1..n.
CREATE OR REPLACE FUNCTION public.fkey_merkle_leaf(p_data bytea) RETURNS bytea LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$ SELECT sha256('\x00'::bytea || p_data) $f$;
CREATE OR REPLACE FUNCTION public.fkey_merkle_node(p_left bytea, p_right bytea) RETURNS bytea LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$ SELECT sha256('\x01'::bytea || p_left || p_right) $f$;
COMMENT ON FUNCTION public.fkey_merkle_leaf(bytea) IS 'AD35: RFC 9162 leaf hash SHA-256(0x00 || data).';
COMMENT ON FUNCTION public.fkey_merkle_node(bytea, bytea) IS 'AD35: RFC 9162 interior hash SHA-256(0x01 || left || right).';

CREATE OR REPLACE FUNCTION public.fkey_merkle_pow2_below(p_n integer) RETURNS integer LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
DECLARE k integer := 1;
BEGIN
  IF p_n IS NULL OR p_n < 2 THEN RAISE EXCEPTION 'AD35: split needs n >= 2' USING ERRCODE = 'P0AX2'; END IF;
  WHILE k * 2 < p_n LOOP k := k * 2; END LOOP;
  RETURN k;
END $f$;
COMMENT ON FUNCTION public.fkey_merkle_pow2_below(integer) IS 'AD35: the largest power of two strictly smaller than n (RFC 9162 split point k).';

-- MTH over leaves lo..hi-1 of a 1-based array of leaf data
CREATE OR REPLACE FUNCTION public.fkey_merkle_mth(p_leaves bytea[], p_lo integer, p_hi integer) RETURNS bytea LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
DECLARE n integer := p_hi - p_lo; k integer;
BEGIN
  IF n < 0 THEN RAISE EXCEPTION 'AD35: bad merkle range' USING ERRCODE = 'P0AX2'; END IF;
  IF n = 0 THEN RETURN sha256(''::bytea); END IF;
  IF n = 1 THEN RETURN public.fkey_merkle_leaf(p_leaves[p_lo + 1]); END IF;
  k := public.fkey_merkle_pow2_below(n);
  RETURN public.fkey_merkle_node(public.fkey_merkle_mth(p_leaves, p_lo, p_lo + k), public.fkey_merkle_mth(p_leaves, p_lo + k, p_hi));
END $f$;
COMMENT ON FUNCTION public.fkey_merkle_mth(bytea[], integer, integer) IS 'AD35: RFC 9162 MTH of leaves lo..hi-1 (empty tree = SHA-256 of the empty string).';

-- audit path for leaf m (0-based inside lo..hi) = RFC 9162 2.1.3.1
CREATE OR REPLACE FUNCTION public.fkey_merkle_path(p_leaves bytea[], p_m integer, p_lo integer, p_hi integer) RETURNS bytea[] LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
DECLARE n integer := p_hi - p_lo; k integer;
BEGIN
  IF n <= 1 THEN RETURN ARRAY[]::bytea[]; END IF;
  k := public.fkey_merkle_pow2_below(n);
  IF p_m < k THEN RETURN public.fkey_merkle_path(p_leaves, p_m, p_lo, p_lo + k) || public.fkey_merkle_mth(p_leaves, p_lo + k, p_hi);
  ELSE RETURN public.fkey_merkle_path(p_leaves, p_m - k, p_lo + k, p_hi) || public.fkey_merkle_mth(p_leaves, p_lo, p_lo + k); END IF;
END $f$;
COMMENT ON FUNCTION public.fkey_merkle_path(bytea[], integer, integer, integer) IS 'AD35: RFC 9162 2.1.3.1 audit path of one leaf.';

-- consistency subproof (RFC 9162 2.1.4.1): first m leaves are a prefix of leaves lo..hi
CREATE OR REPLACE FUNCTION public.fkey_merkle_subproof(p_leaves bytea[], p_m integer, p_lo integer, p_hi integer, p_b boolean) RETURNS bytea[] LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
DECLARE n integer := p_hi - p_lo; k integer;
BEGIN
  IF p_m = n THEN
    IF p_b THEN RETURN ARRAY[]::bytea[]; END IF;
    RETURN ARRAY[public.fkey_merkle_mth(p_leaves, p_lo, p_hi)];
  END IF;
  k := public.fkey_merkle_pow2_below(n);
  IF p_m <= k THEN RETURN public.fkey_merkle_subproof(p_leaves, p_m, p_lo, p_lo + k, p_b) || public.fkey_merkle_mth(p_leaves, p_lo + k, p_hi);
  ELSE RETURN public.fkey_merkle_subproof(p_leaves, p_m - k, p_lo + k, p_hi, false) || public.fkey_merkle_mth(p_leaves, p_lo, p_lo + k); END IF;
END $f$;
COMMENT ON FUNCTION public.fkey_merkle_subproof(bytea[], integer, integer, integer, boolean) IS 'AD35: RFC 9162 2.1.4.1 SUBPROOF.';

-- verifiers: pure, no table access, so an outside monitor can run the same text (RFC 9162 2.1.3.2 and 2.1.4.2)
CREATE OR REPLACE FUNCTION public.fkey_merkle_verify_inclusion(p_data bytea, p_index bigint, p_size bigint, p_path bytea[], p_root bytea) RETURNS boolean LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
DECLARE fn bigint; sn bigint; r bytea; p bytea;
BEGIN
  IF p_data IS NULL OR p_path IS NULL OR p_root IS NULL OR octet_length(p_root) <> 32 OR p_index IS NULL OR p_size IS NULL OR p_index < 0 OR p_size < 1 OR p_index >= p_size OR cardinality(p_path) > 64 THEN RETURN false; END IF;
  fn := p_index; sn := p_size - 1; r := public.fkey_merkle_leaf(p_data);
  FOREACH p IN ARRAY p_path LOOP
    IF p IS NULL OR octet_length(p) <> 32 OR sn = 0 THEN RETURN false; END IF;
    IF (fn & 1) = 1 OR fn = sn THEN
      r := public.fkey_merkle_node(p, r);
      IF (fn & 1) = 0 THEN WHILE (fn & 1) = 0 AND fn <> 0 LOOP fn := fn >> 1; sn := sn >> 1; END LOOP; END IF;
    ELSE r := public.fkey_merkle_node(r, p); END IF;
    fn := fn >> 1; sn := sn >> 1;
  END LOOP;
  RETURN sn = 0 AND r = p_root;
END $f$;
COMMENT ON FUNCTION public.fkey_merkle_verify_inclusion(bytea, bigint, bigint, bytea[], bytea) IS 'AD35: RFC 9162 2.1.3.2 inclusion verification (index is 0-based).';

CREATE OR REPLACE FUNCTION public.fkey_merkle_verify_consistency(p_first bigint, p_second bigint, p_first_root bytea, p_second_root bytea, p_path bytea[]) RETURNS boolean LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
DECLARE fn bigint; sn bigint; fr bytea; sr bytea; c bytea; pth bytea[]; i integer;
BEGIN
  IF p_first IS NULL OR p_second IS NULL OR p_first < 1 OR p_second < p_first OR p_path IS NULL OR p_first_root IS NULL OR p_second_root IS NULL OR octet_length(p_first_root) <> 32 OR octet_length(p_second_root) <> 32 OR cardinality(p_path) > 64 THEN RETURN false; END IF;
  IF p_first = p_second THEN RETURN cardinality(p_path) = 0 AND p_first_root = p_second_root; END IF;
  pth := p_path;
  IF (p_first & (p_first - 1)) = 0 THEN pth := ARRAY[p_first_root] || pth; END IF;
  IF cardinality(pth) < 1 THEN RETURN false; END IF;
  fn := p_first - 1; sn := p_second - 1;
  WHILE (fn & 1) = 1 LOOP fn := fn >> 1; sn := sn >> 1; END LOOP;
  fr := pth[1]; sr := pth[1];
  IF fr IS NULL OR octet_length(fr) <> 32 THEN RETURN false; END IF;
  FOR i IN 2 .. cardinality(pth) LOOP
    c := pth[i];
    IF c IS NULL OR octet_length(c) <> 32 OR sn = 0 THEN RETURN false; END IF;
    IF (fn & 1) = 1 OR fn = sn THEN
      fr := public.fkey_merkle_node(c, fr); sr := public.fkey_merkle_node(c, sr);
      IF (fn & 1) = 0 THEN WHILE (fn & 1) = 0 AND fn <> 0 LOOP fn := fn >> 1; sn := sn >> 1; END LOOP; END IF;
    ELSE sr := public.fkey_merkle_node(sr, c); END IF;
    fn := fn >> 1; sn := sn >> 1;
  END LOOP;
  RETURN fr = p_first_root AND sr = p_second_root AND sn = 0;
END $f$;
COMMENT ON FUNCTION public.fkey_merkle_verify_consistency(bigint, bigint, bytea, bytea, bytea[]) IS 'AD35: RFC 9162 2.1.4.2 consistency verification: the head of size second extends the head of size first.';
-- E204 (phase 1m, card B12 = BL-48 KEY TRANSPARENCY, step F1, 30 Nov 2026 PKT): THE COMPANY KEY DIRECTORY AND ITS PROVABLE KEY LOG. NEW file on top of AD35; AD35 and older are NOT edited.
-- ======================================================================================================================================================================================================
-- E204 = AD01..AD44 CARRIED FORWARD. WHAT E204 ADDS (each part from a real failure of real key directories):
--   1) KEY EVENTS (publish, rotate, revoke) are an APPEND-ONLY table; every row becomes ONE LEAF of an RFC 9162 Merkle tree, using the AD35 functions (merkle_leaf / merkle_node / merkle_mth / merkle_path / merkle_verify_*), not a copy of them.
--      A directory that can quietly swap a key is the attack Key Transparency exists to stop: here a swap is a NEW leaf that every monitor sees, and the old leaves can never change.
--   2) WEB KEY DIRECTORY NAMES (draft-koch-openpgp-webkey-service-22): wkd_hash = z-base-32(SHA-1(lowercase ASCII local part)). SHA-1 is only the NAME of the file in the directory, never a security function; it is written here in pure SQL (no pgcrypto)
--      and proved against the published test vector. The database derives the hash itself, nobody types it.
--   3) PUBLIC CERTIFICATES ONLY: the table stores the public OpenPGP certificate (binary, as WKD serves it) and its SHA-256; a private key never enters this database. RFC 9980 (OpenPGP post-quantum, v6 keys, ML-KEM-768+X25519, ML-DSA-65+Ed25519) is a closed
--      algo word, so the first post-quantum certificate can be published as it is.
--   4) SIGNED TREE HEADS in the C2SP tlog-checkpoint body form (origin line, size, base64 root), signed by the founder Ed25519 key in Rust and stored here; the database proves the root equals the real tree, a head can never go backwards, and every head must
--      be CONSISTENT with the one before it (RFC 9162 consistency proof checked inside key_head_put).
--   5) ONE ACTIVE KEY per address by construction (publish needs none, rotate needs one, revoke needs the named one); a private, system or unknown address can never get a key.
--   6) AUDIT: every write is one ledger line with closed words and counts (never a certificate); keylog_audit() counts every violated invariant from the real rows.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 forced RLS deny-all, SECURITY DEFINER doors with pinned search_path + statement / lock timeouts, advisory locks to serialise leaf order, append-only freeze triggers, RFC 9162 Merkle proofs, C2SP checkpoints, closed answer words,
--   pure IMMUTABLE functions with a selftest of every branch, rolled-back selftest.
-- SCHEMA-FIRST: read before writing: AD05 (public.fkey_address: local_part, kind mailbox | forward | system | send_only, visibility staff | restricted | private | system), AD35 (merkle_leaf, merkle_node, merkle_mth, merkle_path, merkle_subproof, merkle_verify_inclusion,
--   merkle_verify_consistency, the freeze trigger function public.fkey_frozen, the checkpoint pattern ledger_checkpoint_put), AD01/AD02 (public.fkey_note(actor, kind, detail), desk.fadm_ledger_kind).
-- ADVANCE-RESEARCH: [1m] B12 (docs/claude/anexomail-command-center/admin-desk/D6-B12-KEY-TRANSPARENCY-RESEARCH-LIST-30NOV.md): draft-koch-openpgp-webkey-service-22 (hash, policy, binary key, one User ID), RFC 9980 (PQC OpenPGP, v6), RFC 9162 (leaf 0x00 / node 0x01,
--   inclusion and consistency proofs, signed tree head), C2SP tlog-checkpoint, draft-ietf-keytrans-protocol-05 (the later prefix-tree step, not in E204), OWASP Logging (closed words and counts in the ledger).
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/MAILBOX-ROLES-PLAN-22NOV.md (which addresses exist and which are private or system: those never get a key)
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/E204-check.sql
-- WHAT IT ADDS: ledger kinds key.publish, key.rotate, key.revoke, key.head, key.refused; tables public.fkey_event, public.fkey_head; functions public.fkey_wkd_sha1, public.fkey_wkd_zbase32, public.fkey_wkd_hash, public.fkey_origin, public.fkey_head_body, public.fkey_event_add,
--   public.fkey_wkd_lookup, public.fkey_current, public.fkeylog_leaves, public.fkeylog_head, public.fkeylog_inclusion, public.fkeylog_consistency, public.fkey_head_put, public.fkeylog_audit.
-- WHO MAY RUN IT: the founder service role only (the Rust WKD door and the signed key doors). PUBLIC has nothing.
-- HONEST LIMITS: the signature on a head is checked by the Rust verifier and the kernel, not by SQL (PostgreSQL has no Ed25519); SQL proves the binding of every head to the real tree and to the head before it. Private keys are never stored here.
--   The tree is rebuilt from the rows for a proof (at most 20,000 events per call): fine for a company directory, a later step adds stored interior nodes if the log ever grows past that.

DO $pf$ DECLARE miss text[] := ARRAY[]::text[];
BEGIN
  IF to_regprocedure('public.fkey_merkle_verify_consistency(bigint,bigint,bytea,bytea,bytea[])') IS NULL OR to_regprocedure('public.fkey_merkle_verify_inclusion(bytea,bigint,bigint,bytea[],bytea)') IS NULL THEN miss := array_append(miss, 'merkle functions'::text); END IF;
  IF to_regprocedure('public.fkey_frozen()') IS NULL THEN miss := array_append(miss, 'freeze trigger'::text); END IF;
  IF to_regclass('public.fkey_address') IS NULL THEN miss := array_append(miss, 'public.fkey_address'::text); END IF;
  IF cardinality(miss) > 0 THEN RAISE EXCEPTION 'E204 needs E102, E203 and the key log helpers first, missing: %', array_to_string(miss, ', ') USING ERRCODE = 'P0BC0'; END IF;
END $pf$;

-- A) closed ledger words

-- B) the WKD name: SHA-1 in pure SQL (a name, not a security function), z-base-32, proved against the published vector in the selftest
CREATE OR REPLACE FUNCTION public.fkey_wkd_sha1(p bytea) RETURNS bytea LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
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
COMMENT ON FUNCTION public.fkey_wkd_sha1(bytea) IS 'E204: SHA-1 in pure SQL, used ONLY as the Web Key Directory file name (draft-koch-openpgp-webkey-service), never to protect anything.';

CREATE OR REPLACE FUNCTION public.fkey_wkd_zbase32(p bytea) RETURNS text LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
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
COMMENT ON FUNCTION public.fkey_wkd_zbase32(bytea) IS 'E204: z-base-32 (RFC 6189 section 5.1.6 alphabet) of a byte string; 20 bytes give 32 characters.';

CREATE OR REPLACE FUNCTION public.fkey_wkd_hash(p_local text) RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, public AS $f$
  SELECT CASE WHEN p_local IS NULL OR p_local = '' OR octet_length(p_local) > 64 THEN NULL
    ELSE public.fkey_wkd_zbase32(public.fkey_wkd_sha1(convert_to(translate(p_local, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'), 'UTF8'))) END
$f$;
COMMENT ON FUNCTION public.fkey_wkd_hash(text) IS 'E204: the WKD name of a local part: ASCII upper case mapped to lower case, SHA-1, z-base-32 (32 characters). Non-ASCII characters are left as they are, as the draft says.';

-- C) the key log
CREATE OR REPLACE FUNCTION public.fkey_origin() RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $f$ SELECT 'founderworkspace.anexomail.com/keylog'::text $f$;

CREATE TABLE IF NOT EXISTS public.fkey_event (
  seq         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  local_part  text   NOT NULL REFERENCES public.fkey_address(local_part),
  kind        text   NOT NULL CHECK (kind IN ('publish', 'rotate', 'revoke')),
  algo        text   NOT NULL CHECK (algo IN ('v6_pqc', 'v6_classic', 'v4_classic')),
  fingerprint text   NOT NULL CHECK (fingerprint ~ '^[0-9a-f]{40}$' OR fingerprint ~ '^[0-9a-f]{64}$'),
  cert        bytea  NOT NULL CHECK (octet_length(cert) BETWEEN 64 AND 262144),
  cert_sha256 bytea  NOT NULL CHECK (octet_length(cert_sha256) = 32),
  wkd_hash    text   NOT NULL CHECK (wkd_hash ~ '^[ybndrfg8ejkmcpqxot1uwisza345h769]{32}$'),
  leaf_data   bytea  NOT NULL CHECK (octet_length(leaf_data) BETWEEN 40 AND 400),
  at          timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS fkey_event_addr ON public.fkey_event (local_part, seq DESC);
CREATE INDEX IF NOT EXISTS fkey_event_wkd ON public.fkey_event (wkd_hash, seq DESC);

CREATE TABLE IF NOT EXISTS public.fkey_head (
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
  FOREACH t IN ARRAY ARRAY['fkey_event', 'fkey_head'] LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE public.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('REVOKE ALL ON public.%I FROM PUBLIC', t);
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = t AND policyname = 'p_key_none') THEN
      EXECUTE format('CREATE POLICY p_key_none ON public.%I FOR ALL USING (false) WITH CHECK (false)', t);
    END IF;
    EXECUTE format('DROP TRIGGER IF EXISTS key_frozen ON public.%I', t);
    EXECUTE format('CREATE TRIGGER key_frozen BEFORE UPDATE OR DELETE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.fkey_frozen()', t);
    EXECUTE format('DROP TRIGGER IF EXISTS key_frozen_t ON public.%I', t);
    EXECUTE format('CREATE TRIGGER key_frozen_t BEFORE TRUNCATE ON public.%I FOR EACH STATEMENT EXECUTE FUNCTION public.fkey_frozen()', t);
  END LOOP;
END $p$;

-- the insert guard: the database derives wkd_hash, cert_sha256 and the Merkle leaf; nothing the caller types for them is kept
CREATE OR REPLACE FUNCTION public.fkey_event_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
BEGIN
  NEW.wkd_hash := public.fkey_wkd_hash(NEW.local_part);
  NEW.cert_sha256 := sha256(NEW.cert);
  NEW.leaf_data := convert_to('keylog-v1|' || NEW.kind || '|' || NEW.local_part || '|' || NEW.algo || '|' || NEW.fingerprint || '|' || encode(NEW.cert_sha256, 'hex'), 'UTF8');
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS key_event_guard ON public.fkey_event;
CREATE TRIGGER key_event_guard BEFORE INSERT ON public.fkey_event FOR EACH ROW EXECUTE FUNCTION public.fkey_event_guard();

CREATE OR REPLACE FUNCTION public.fkey_refuse(p_word text) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
BEGIN PERFORM public.fkey_note(NULL, 'key.refused', jsonb_build_object('why', p_word)); RETURN p_word; END $f$;

-- D) the write door: publish, rotate, revoke; closed words ok, bad_input, no_such_address, already_published, no_active_key, same_key, unknown_key
CREATE OR REPLACE FUNCTION public.fkey_event_add(p_local text, p_kind text, p_algo text, p_fingerprint text, p_cert bytea) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE act text; ak text; vis text;
BEGIN
  IF p_local IS NULL OR p_kind IS NULL OR p_algo IS NULL OR p_fingerprint IS NULL OR p_cert IS NULL OR p_kind NOT IN ('publish', 'rotate', 'revoke')
     OR p_algo NOT IN ('v6_pqc', 'v6_classic', 'v4_classic') OR (p_fingerprint !~ '^[0-9a-f]{40}$' AND p_fingerprint !~ '^[0-9a-f]{64}$') OR octet_length(p_cert) NOT BETWEEN 64 AND 262144 THEN
    RETURN public.fkey_refuse('bad_input');
  END IF;
  SELECT kind, visibility INTO ak, vis FROM public.fkey_address WHERE local_part = p_local;
  IF ak IS NULL OR ak NOT IN ('mailbox', 'forward', 'send_only') OR vis IN ('private', 'system') THEN RETURN public.fkey_refuse('no_such_address'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('public.fkey_event'));
  SELECT e.fingerprint INTO act FROM public.fkey_event e WHERE e.local_part = p_local AND e.kind IN ('publish', 'rotate')
     AND NOT EXISTS (SELECT 1 FROM public.fkey_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq)
     AND NOT EXISTS (SELECT 1 FROM public.fkey_event n WHERE n.local_part = e.local_part AND n.kind IN ('publish', 'rotate') AND n.seq > e.seq)
   ORDER BY e.seq DESC LIMIT 1;
  IF p_kind = 'publish' AND act IS NOT NULL THEN RETURN public.fkey_refuse('already_published'); END IF;
  IF p_kind = 'rotate' AND act IS NULL THEN RETURN public.fkey_refuse('no_active_key'); END IF;
  IF p_kind = 'rotate' AND act = p_fingerprint THEN RETURN public.fkey_refuse('same_key'); END IF;
  IF p_kind = 'revoke' AND act IS NULL THEN RETURN public.fkey_refuse('no_active_key'); END IF;
  IF p_kind = 'revoke' AND act <> p_fingerprint THEN RETURN public.fkey_refuse('unknown_key'); END IF;
  INSERT INTO public.fkey_event (local_part, kind, algo, fingerprint, cert, cert_sha256, wkd_hash, leaf_data) VALUES (p_local, p_kind, p_algo, p_fingerprint, p_cert, '\x00'::bytea, 'y', '\x00'::bytea);
  PERFORM public.fkey_note(NULL, 'key.' || p_kind, jsonb_build_object('fingerprint', p_fingerprint, 'algo', p_algo));
  RETURN 'ok';
END $f$;
COMMENT ON FUNCTION public.fkey_event_add(text, text, text, text, bytea) IS 'E204: publish, rotate or revoke the key of a company address; one active key per address; private, system and unknown addresses are refused. The caller is the signed Rust door.';

-- E) reads: the WKD answer, the current key of an address, the tree
CREATE OR REPLACE FUNCTION public.fkey_wkd_lookup(p_hash text) RETURNS bytea LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
  SELECT e.cert FROM public.fkey_event e
   WHERE p_hash ~ '^[ybndrfg8ejkmcpqxot1uwisza345h769]{32}$' AND e.wkd_hash = p_hash AND e.kind IN ('publish', 'rotate')
     AND NOT EXISTS (SELECT 1 FROM public.fkey_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq)
     AND NOT EXISTS (SELECT 1 FROM public.fkey_event n WHERE n.local_part = e.local_part AND n.kind IN ('publish', 'rotate') AND n.seq > e.seq)
   ORDER BY e.seq DESC LIMIT 1
$f$;
COMMENT ON FUNCTION public.fkey_wkd_lookup(text) IS 'E204: the binary public certificate WKD serves for a 32-character hash, or NULL (no key, revoked, wrong shape). Reads nothing else.';

CREATE OR REPLACE FUNCTION public.fkey_current(p_local text) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
  SELECT COALESCE((SELECT jsonb_build_object('state', 'active', 'local_part', e.local_part, 'algo', e.algo, 'fingerprint', e.fingerprint, 'wkd_hash', e.wkd_hash, 'since', e.at, 'leaf_no', (SELECT count(*) FROM public.fkey_event x WHERE x.seq <= e.seq))
    FROM public.fkey_event e WHERE e.local_part = p_local AND e.kind IN ('publish', 'rotate')
     AND NOT EXISTS (SELECT 1 FROM public.fkey_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq)
     AND NOT EXISTS (SELECT 1 FROM public.fkey_event n WHERE n.local_part = e.local_part AND n.kind IN ('publish', 'rotate') AND n.seq > e.seq)
    ORDER BY e.seq DESC LIMIT 1), jsonb_build_object('state', 'none'))
$f$;

CREATE OR REPLACE FUNCTION public.fkeylog_leaves(p_size bigint) RETURNS bytea[] LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '20s' AS $f$
DECLARE a bytea[];
BEGIN
  IF p_size IS NULL OR p_size < 1 OR p_size > 20000 THEN RETURN NULL; END IF;
  SELECT array_agg(leaf_data ORDER BY seq) INTO a FROM (SELECT seq, leaf_data FROM public.fkey_event ORDER BY seq LIMIT p_size) s;
  IF a IS NULL OR cardinality(a) <> p_size THEN RETURN NULL; END IF;
  RETURN a;
END $f$;
COMMENT ON FUNCTION public.fkeylog_leaves(bigint) IS 'E204: the leaf data of the first p_size key events in log order (position = event order), NULL if the log is shorter. Internal helper.';

CREATE OR REPLACE FUNCTION public.fkeylog_head() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '25s' AS $f$
DECLARE n bigint; a bytea[];
BEGIN
  SELECT count(*) INTO n FROM public.fkey_event;
  IF n = 0 THEN RETURN jsonb_build_object('state', 'empty', 'tree_size', 0); END IF;
  IF n > 20000 THEN RETURN jsonb_build_object('state', 'too_large', 'tree_size', n); END IF;
  a := public.fkeylog_leaves(n);
  RETURN jsonb_build_object('state', 'ok', 'tree_size', n, 'root_b64', encode(public.fkey_merkle_mth(a, 0, n::integer), 'base64'), 'origin', public.fkey_origin());
END $f$;

CREATE OR REPLACE FUNCTION public.fkeylog_inclusion(p_leaf_no bigint, p_size bigint) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '25s' AS $f$
DECLARE a bytea[]; path bytea[]; x bytea; arr jsonb := '[]'::jsonb;
BEGIN
  IF p_leaf_no IS NULL OR p_size IS NULL OR p_leaf_no < 1 OR p_size < p_leaf_no THEN RETURN jsonb_build_object('state', 'bad_range'); END IF;
  a := public.fkeylog_leaves(p_size);
  IF a IS NULL THEN RETURN jsonb_build_object('state', 'no_leaf'); END IF;
  path := public.fkey_merkle_path(a, (p_leaf_no - 1)::integer, 0, p_size::integer);
  FOREACH x IN ARRAY path LOOP arr := arr || to_jsonb(encode(x, 'base64')); END LOOP;
  RETURN jsonb_build_object('state', 'ok', 'leaf_no', p_leaf_no, 'tree_size', p_size, 'leaf_data_b64', encode(a[p_leaf_no::integer], 'base64'), 'path_b64', arr, 'root_b64', encode(public.fkey_merkle_mth(a, 0, p_size::integer), 'base64'));
END $f$;

CREATE OR REPLACE FUNCTION public.fkeylog_consistency(p_old bigint, p_new bigint) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '25s' AS $f$
DECLARE a bytea[]; path bytea[]; x bytea; arr jsonb := '[]'::jsonb;
BEGIN
  IF p_old IS NULL OR p_new IS NULL OR p_old < 1 OR p_new < p_old THEN RETURN jsonb_build_object('state', 'bad_range'); END IF;
  a := public.fkeylog_leaves(p_new);
  IF a IS NULL THEN RETURN jsonb_build_object('state', 'no_leaf'); END IF;
  IF p_old < p_new THEN path := public.fkey_merkle_subproof(a, p_old::integer, 0, p_new::integer, true); ELSE path := ARRAY[]::bytea[]; END IF;
  FOREACH x IN ARRAY path LOOP arr := arr || to_jsonb(encode(x, 'base64')); END LOOP;
  RETURN jsonb_build_object('state', 'ok', 'old_size', p_old, 'new_size', p_new, 'path_b64', arr, 'old_root_b64', encode(public.fkey_merkle_mth(a, 0, p_old::integer), 'base64'), 'new_root_b64', encode(public.fkey_merkle_mth(a, 0, p_new::integer), 'base64'));
END $f$;

-- F) signed tree heads
CREATE OR REPLACE FUNCTION public.fkey_head_body(p_size bigint, p_root bytea) RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $f$
  SELECT public.fkey_origin() || E'\n' || p_size::text || E'\n' || encode(p_root, 'base64') || E'\n'
$f$;
COMMENT ON FUNCTION public.fkey_head_body(bigint, bytea) IS 'E204: the exact C2SP checkpoint body of the key log that the founder signer signs.';

CREATE OR REPLACE FUNCTION public.fkey_head_put(p_size bigint, p_key_id text, p_sig bytea) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '25s' SET lock_timeout = '2s' AS $f$
DECLARE a bytea[]; r bytea; prev_size bigint; prev_root bytea; path bytea[];
BEGIN
  IF p_size IS NULL OR p_size < 1 THEN RETURN public.fkey_refuse('bad_size'); END IF;
  IF p_key_id IS NULL OR p_key_id !~ '^[0-9a-f]{16}$' THEN RETURN public.fkey_refuse('bad_key'); END IF;
  IF p_sig IS NULL OR octet_length(p_sig) <> 64 THEN RETURN public.fkey_refuse('bad_sig'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('public.fkey_head'));
  a := public.fkeylog_leaves(p_size);
  IF a IS NULL THEN RETURN public.fkey_refuse('no_leaf'); END IF;
  r := public.fkey_merkle_mth(a, 0, p_size::integer);
  IF EXISTS (SELECT 1 FROM public.fkey_head WHERE tree_size = p_size AND key_id = p_key_id) THEN RETURN 'already'; END IF;
  SELECT tree_size, root_hash INTO prev_size, prev_root FROM public.fkey_head ORDER BY tree_size DESC, id DESC LIMIT 1;
  IF prev_size IS NOT NULL THEN
    IF p_size < prev_size THEN RETURN public.fkey_refuse('stale'); END IF;
    IF p_size = prev_size AND r <> prev_root THEN RETURN public.fkey_refuse('fork'); END IF;
    IF p_size > prev_size THEN
      path := public.fkey_merkle_subproof(a, prev_size::integer, 0, p_size::integer, true);
      IF NOT public.fkey_merkle_verify_consistency(prev_size, p_size, prev_root, r, path) THEN RETURN public.fkey_refuse('not_consistent'); END IF;
    END IF;
  END IF;
  INSERT INTO public.fkey_head (tree_size, root_hash, body, key_id, sig) VALUES (p_size, r, public.fkey_head_body(p_size, r), p_key_id, p_sig);
  PERFORM public.fkey_note(NULL, 'key.head', jsonb_build_object('tree_size', p_size, 'key_id', p_key_id));
  RETURN 'recorded';
END $f$;
COMMENT ON FUNCTION public.fkey_head_put(bigint, text, bytea) IS 'E204: store the founder signer''s Ed25519 signature over the derived head body. Closed words recorded, already, bad_size, bad_key, bad_sig, no_leaf, stale, fork, not_consistent. SQL proves root = real tree and consistency with the head before; Rust and the kernel prove the signature.';

-- G) audit from the real rows
CREATE OR REPLACE FUNCTION public.fkeylog_audit() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '25s' AS $f$
DECLARE bad_hash int; bad_leaf int; bad_addr int; multi int; bad_head int := 0; bad_cons int := 0; h record; a bytea[]; have_prev boolean := false; ps bigint; pr bytea; n bigint;
BEGIN
  SELECT count(*) INTO bad_hash FROM public.fkey_event WHERE wkd_hash IS DISTINCT FROM public.fkey_wkd_hash(local_part) OR cert_sha256 IS DISTINCT FROM sha256(cert);
  SELECT count(*) INTO bad_leaf FROM public.fkey_event WHERE leaf_data IS DISTINCT FROM convert_to('keylog-v1|' || kind || '|' || local_part || '|' || algo || '|' || fingerprint || '|' || encode(cert_sha256, 'hex'), 'UTF8');
  SELECT count(*) INTO bad_addr FROM public.fkey_event e JOIN public.fkey_address a ON a.local_part = e.local_part WHERE a.kind NOT IN ('mailbox', 'forward', 'send_only') OR a.visibility IN ('private', 'system');
  SELECT count(*) INTO multi FROM (SELECT e.local_part FROM public.fkey_event e WHERE e.kind IN ('publish', 'rotate')
     AND NOT EXISTS (SELECT 1 FROM public.fkey_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq)
     AND NOT EXISTS (SELECT 1 FROM public.fkey_event n WHERE n.local_part = e.local_part AND n.kind IN ('publish', 'rotate') AND n.seq > e.seq) GROUP BY e.local_part HAVING count(*) > 1) q;
  SELECT count(*) INTO n FROM public.fkey_event;
  FOR h IN SELECT * FROM public.fkey_head ORDER BY tree_size, id LOOP
    a := public.fkeylog_leaves(h.tree_size);
    IF a IS NULL OR public.fkey_merkle_mth(a, 0, h.tree_size::integer) <> h.root_hash OR h.body <> public.fkey_head_body(h.tree_size, h.root_hash) THEN bad_head := bad_head + 1; END IF;
    IF have_prev AND a IS NOT NULL AND h.tree_size > ps AND NOT public.fkey_merkle_verify_consistency(ps, h.tree_size, pr, h.root_hash, public.fkey_merkle_subproof(a, ps::integer, 0, h.tree_size::integer, true)) THEN bad_cons := bad_cons + 1; END IF;
    have_prev := true; ps := h.tree_size; pr := h.root_hash;
  END LOOP;
  RETURN jsonb_build_object('events', n, 'heads', (SELECT count(*) FROM public.fkey_head), 'wkd_hash_or_cert_mismatch', bad_hash, 'leaf_mismatch', bad_leaf, 'key_on_wrong_address', bad_addr, 'addresses_with_two_active_keys', multi, 'heads_not_matching_tree', bad_head, 'heads_not_consistent', bad_cons);
END $f$;

-- H) grants: the founder service role only, nobody else
DO $g$ DECLARE fn text; BEGIN
  FOREACH fn IN ARRAY ARRAY['public.fkey_event_add(text,text,text,text,bytea)', 'public.fkey_wkd_lookup(text)', 'public.fkey_current(text)', 'public.fkeylog_head()', 'public.fkeylog_inclusion(bigint,bigint)', 'public.fkeylog_consistency(bigint,bigint)', 'public.fkey_head_put(bigint,text,bytea)', 'public.fkeylog_audit()',
    'public.fkeylog_leaves(bigint)', 'public.fkey_refuse(text)', 'public.fkey_event_guard()'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC', fn);
  END LOOP;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    FOREACH fn IN ARRAY ARRAY['public.fkey_event_add(text,text,text,text,bytea)', 'public.fkey_wkd_lookup(text)', 'public.fkey_current(text)', 'public.fkeylog_head()', 'public.fkeylog_inclusion(bigint,bigint)', 'public.fkeylog_consistency(bigint,bigint)', 'public.fkey_head_put(bigint,text,bytea)', 'public.fkeylog_audit()'] LOOP
      EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', fn);
    END LOOP;
  END IF;
END $g$;

-- I) SELFTEST (rolled back): the SHA-1 and z-base-32 vectors, the full life of a key, every refusal, the proofs, the heads
-- HARDENING (found on his real Supabase database 1 Dec 2026): Supabase gives anon, authenticated and service_role rights on every NEW table and function by default. This helper takes them all away from the key log objects and gives service_role the doors only. It is run again at the end of each of E204, E205 and E206, so a later file can never leave a default right behind.
CREATE OR REPLACE FUNCTION public.fkey_harden() RETURNS integer LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
DECLARE r record; n integer := 0;
  doors oid[] := ARRAY(SELECT to_regprocedure(d)::oid FROM unnest(ARRAY['public.fkey_event_add(text,text,text,text,bytea)', 'public.fkey_wkd_lookup(text)', 'public.fkey_current(text)', 'public.fkeylog_head()', 'public.fkeylog_inclusion(bigint,bigint)', 'public.fkeylog_consistency(bigint,bigint)', 'public.fkey_head_put(bigint,text,bytea)', 'public.fkeylog_audit()', 'public.fkeylog_signed_head()', 'public.fkeylog_heads(integer)', 'public.fkeylog_as_of(timestamptz)', 'public.fkeylog_head_audit()', 'public.fkey_pq_context()', 'public.fkey_pq_signer_register(bytea)', 'public.fkey_pq_signers()', 'public.fkey_head_pq_put(bigint,text,text,bytea)', 'public.fkeylog_signed_head_hybrid()', 'public.fkeylog_pq_audit()', 'public.fkey_custody_audit()', 'public.fkey_openpgp_scan(bytea)', 'public.fkey_vault_publish_touch(uuid,bigint,text,text,bytea)', 'public.fkey_vault_orphans()']) AS d WHERE to_regprocedure(d) IS NOT NULL);
BEGIN
  FOR r IN SELECT c.relname, c.relkind FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relkind IN ('r', 'S', 'v', 'm', 'p') AND (c.relname LIKE 'fkey\_%' OR c.relname LIKE 'fkeylog\_%') LOOP
    IF r.relkind = 'S' THEN EXECUTE format('REVOKE ALL ON SEQUENCE public.%I FROM PUBLIC', r.relname);
    ELSE EXECUTE format('REVOKE ALL ON TABLE public.%I FROM PUBLIC', r.relname); END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN EXECUTE format('REVOKE ALL ON %s public.%I FROM anon', CASE WHEN r.relkind = 'S' THEN 'SEQUENCE' ELSE 'TABLE' END, r.relname); END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN EXECUTE format('REVOKE ALL ON %s public.%I FROM authenticated', CASE WHEN r.relkind = 'S' THEN 'SEQUENCE' ELSE 'TABLE' END, r.relname); END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN EXECUTE format('REVOKE ALL ON %s public.%I FROM service_role', CASE WHEN r.relkind = 'S' THEN 'SEQUENCE' ELSE 'TABLE' END, r.relname); END IF;
    n := n + 1;
  END LOOP;
  FOR r IN SELECT p.oid AS oid, p.oid::regprocedure::text AS sig FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.prokind = 'f' AND (p.proname LIKE 'fkey\_%' OR p.proname LIKE 'fkeylog\_%') LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC', r.sig);
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN EXECUTE format('REVOKE ALL ON FUNCTION %s FROM anon', r.sig); END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN EXECUTE format('REVOKE ALL ON FUNCTION %s FROM authenticated', r.sig); END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
      EXECUTE format('REVOKE ALL ON FUNCTION %s FROM service_role', r.sig);
      IF r.oid = ANY (doors) THEN EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', r.sig); END IF;
    END IF;
    n := n + 1;
  END LOOP;
  RETURN n;
END $f$;
REVOKE ALL ON FUNCTION public.fkey_harden() FROM PUBLIC;
DO $h$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN REVOKE ALL ON FUNCTION public.fkey_harden() FROM anon; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN REVOKE ALL ON FUNCTION public.fkey_harden() FROM authenticated; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN REVOKE ALL ON FUNCTION public.fkey_harden() FROM service_role; END IF;
END $h$;
SELECT public.fkey_harden();
CREATE FUNCTION pg_temp.ad45_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'E204 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE r text; ok boolean; hd jsonb; inc jsonb; cons jsonb; p bytea[]; s1 text; cert1 bytea := decode(repeat('ab', 100), 'hex'); cert2 bytea := decode(repeat('cd', 100), 'hex'); cert3 bytea := decode(repeat('ef', 100), 'hex');
  fp1 text := repeat('a', 40); fp2 text := repeat('b', 64); fp3 text := repeat('c', 40); fpx text := repeat('d', 40); loc text; n0 bigint; root1 bytea; root2 bytea; i integer;
BEGIN
  -- 1) vectors: SHA-1 of abc and of the empty string (FIPS 180), the WKD name of Joe.Doe (draft example), and a long message across a block border
  PERFORM pg_temp.ad45_ok(encode(public.fkey_wkd_sha1('abc'::bytea), 'hex') = 'a9993e364706816aba3e25717850c26c9cd0d89d', 'sha1 abc');
  PERFORM pg_temp.ad45_ok(encode(public.fkey_wkd_sha1(''::bytea), 'hex') = 'da39a3ee5e6b4b0d3255bfef95601890afd80709', 'sha1 empty');
  PERFORM pg_temp.ad45_ok(encode(public.fkey_wkd_sha1(convert_to('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq', 'UTF8')), 'hex') = '84983e441c3bd26ebaae4aa1f95129e5e54670f1', 'sha1 two blocks');
  PERFORM pg_temp.ad45_ok(encode(public.fkey_wkd_sha1(convert_to(repeat('a', 1000), 'UTF8')), 'hex') = '291e9a6c66994949b57ba5e650361e98fc36b1ba', 'sha1 1000 bytes');
  PERFORM pg_temp.ad45_ok(public.fkey_wkd_hash('Joe.Doe') = 'iy9q119eutrkn8s1mk4r39qejnbu3n5q' AND public.fkey_wkd_hash('joe.doe') = public.fkey_wkd_hash('JOE.DOE'), 'wkd hash of Joe.Doe is the published vector and is case-blind');
  PERFORM pg_temp.ad45_ok(public.fkey_wkd_hash(NULL) IS NULL AND public.fkey_wkd_hash('') IS NULL AND length(public.fkey_wkd_hash('x')) = 32, 'wkd hash edge cases');
  -- 2) an address with no key, a private address, a system address
  INSERT INTO public.fkey_address (local_part, kind, visibility, purpose) VALUES ('kltest', 'mailbox', 'staff', 'selftest'), ('klprivate', 'mailbox', 'private', 'selftest'), ('klsystem', 'system', 'system', 'selftest') ON CONFLICT DO NOTHING; loc := 'kltest';
  PERFORM pg_temp.ad45_ok(loc IS NOT NULL, 'the selftest needs one real company mailbox');
  PERFORM pg_temp.ad45_ok(public.fkey_current(loc) ->> 'state' = 'none' OR public.fkey_current(loc) ->> 'state' = 'active', 'current state is a closed word');
  PERFORM pg_temp.ad45_ok(public.fkey_event_add('nobody-here', 'publish', 'v6_pqc', fp1, cert1) = 'no_such_address', 'unknown address refused');
  ok := false; BEGIN INSERT INTO public.fkey_event (local_part, kind, algo, fingerprint, cert, cert_sha256, wkd_hash, leaf_data) VALUES ('nobody-here', 'publish', 'v6_pqc', fp1, cert1, '\x00'::bytea, 'y', '\x00'::bytea); EXCEPTION WHEN foreign_key_violation THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  PERFORM pg_temp.ad45_ok(ok, 'the table itself refuses an address that does not exist');
  FOR s1 IN SELECT local_part FROM public.fkey_address WHERE kind = 'system' OR visibility IN ('private', 'system') LOOP
    PERFORM pg_temp.ad45_ok(public.fkey_event_add(s1, 'publish', 'v6_pqc', fp1, cert1) = 'no_such_address', 'private or system address refused: ' || s1);
  END LOOP;
  PERFORM pg_temp.ad45_ok(public.fkey_event_add(loc, 'bogus', 'v6_pqc', fp1, cert1) = 'bad_input' AND public.fkey_event_add(loc, 'publish', 'rsa', fp1, cert1) = 'bad_input' AND public.fkey_event_add(loc, 'publish', 'v6_pqc', 'XYZ', cert1) = 'bad_input'
    AND public.fkey_event_add(loc, 'publish', 'v6_pqc', fp1, '\x01'::bytea) = 'bad_input' AND public.fkey_event_add(NULL, 'publish', 'v6_pqc', fp1, cert1) = 'bad_input', 'bad shapes refused');
  -- 3) the life of a key
  SELECT count(*) INTO n0 FROM public.fkey_event;
  IF public.fkey_current(loc) ->> 'state' = 'active' THEN
    RAISE EXCEPTION 'E204 selftest: the scratch database must start with no key for %', loc;
  END IF;
  PERFORM pg_temp.ad45_ok(public.fkey_event_add(loc, 'rotate', 'v6_pqc', fp1, cert1) = 'no_active_key' AND public.fkey_event_add(loc, 'revoke', 'v6_pqc', fp1, cert1) = 'no_active_key', 'rotate or revoke without a key refused');
  PERFORM pg_temp.ad45_ok(public.fkey_event_add(loc, 'publish', 'v6_pqc', fp1, cert1) = 'ok', 'publish');
  PERFORM pg_temp.ad45_ok(public.fkey_event_add(loc, 'publish', 'v6_classic', fp2, cert2) = 'already_published', 'a second publish is refused');
  PERFORM pg_temp.ad45_ok(public.fkey_wkd_lookup(public.fkey_wkd_hash(loc)) = cert1 AND public.fkey_current(loc) ->> 'fingerprint' = fp1 AND public.fkey_current(loc) ->> 'algo' = 'v6_pqc', 'the directory serves the published certificate');
  PERFORM pg_temp.ad45_ok(public.fkey_event_add(loc, 'rotate', 'v6_pqc', fp1, cert1) = 'same_key', 'rotate to the same key refused');
  PERFORM pg_temp.ad45_ok(public.fkey_event_add(loc, 'revoke', 'v6_pqc', fp2, cert2) = 'unknown_key', 'revoke of a key that is not the active one refused');
  PERFORM pg_temp.ad45_ok(public.fkey_event_add(loc, 'rotate', 'v6_classic', fp2, cert2) = 'ok', 'rotate');
  PERFORM pg_temp.ad45_ok(public.fkey_wkd_lookup(public.fkey_wkd_hash(loc)) = cert2, 'rotate replaces the served certificate');
  PERFORM pg_temp.ad45_ok(public.fkey_event_add(loc, 'revoke', 'v6_classic', fp2, cert2) = 'ok', 'revoke');
  PERFORM pg_temp.ad45_ok(public.fkey_wkd_lookup(public.fkey_wkd_hash(loc)) IS NULL AND public.fkey_current(loc) ->> 'state' = 'none', 'revoke removes it from the directory');
  PERFORM pg_temp.ad45_ok(public.fkey_event_add(loc, 'publish', 'v4_classic', fp3, cert3) = 'ok', 'publish again');
  PERFORM pg_temp.ad45_ok(public.fkey_wkd_lookup(public.fkey_wkd_hash(loc)) = cert3, 'a new key can be published after a revoke');
  PERFORM pg_temp.ad45_ok(public.fkey_wkd_lookup('short') IS NULL AND public.fkey_wkd_lookup(NULL) IS NULL AND public.fkey_wkd_lookup(repeat('y', 32)) IS NULL, 'a wrong or unknown hash serves nothing');
  PERFORM pg_temp.ad45_ok((SELECT count(*) FROM public.fkey_event) = n0 + 4, 'four events, refusals left no row');
  -- 4) append-only
  ok := false; BEGIN UPDATE public.fkey_event SET kind = 'revoke'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad45_ok(ok, 'update refused');
  ok := false; BEGIN DELETE FROM public.fkey_event; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad45_ok(ok, 'delete refused');
  ok := false; BEGIN TRUNCATE public.fkey_event CASCADE; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad45_ok(ok, 'truncate refused');
  -- 5) the tree: head, inclusion of every leaf, consistency between sizes, a tampered proof fails
  hd := public.fkeylog_head();
  PERFORM pg_temp.ad45_ok(hd ->> 'state' = 'ok' AND (hd ->> 'tree_size')::bigint = n0 + 4 AND hd ->> 'origin' = 'founderworkspace.anexomail.com/keylog', 'head is ok');
  FOR i IN 1 .. (hd ->> 'tree_size')::int LOOP
    inc := public.fkeylog_inclusion(i, (hd ->> 'tree_size')::bigint);
    SELECT array_agg(decode(x, 'base64')) INTO p FROM jsonb_array_elements_text(inc -> 'path_b64') x;
    PERFORM pg_temp.ad45_ok(public.fkey_merkle_verify_inclusion(decode(inc ->> 'leaf_data_b64', 'base64'), i - 1, (hd ->> 'tree_size')::bigint, COALESCE(p, ARRAY[]::bytea[]), decode(hd ->> 'root_b64', 'base64')), 'inclusion of leaf ' || i);
  END LOOP;
  inc := public.fkeylog_inclusion(1, (hd ->> 'tree_size')::bigint);
  SELECT array_agg(decode(x, 'base64')) INTO p FROM jsonb_array_elements_text(inc -> 'path_b64') x;
  PERFORM pg_temp.ad45_ok(NOT public.fkey_merkle_verify_inclusion(decode(inc ->> 'leaf_data_b64', 'base64') || '\x00'::bytea, 0, (hd ->> 'tree_size')::bigint, p, decode(hd ->> 'root_b64', 'base64')), 'a tampered leaf fails its proof');
  PERFORM pg_temp.ad45_ok(public.fkeylog_inclusion(0, 1) ->> 'state' = 'bad_range' AND public.fkeylog_inclusion(99999, 99999) ->> 'state' = 'no_leaf' AND public.fkeylog_consistency(5, 2) ->> 'state' = 'bad_range', 'bad ranges are closed words');
  -- 6) signed heads: the first head, then growth with a consistency proof, refusals
  PERFORM pg_temp.ad45_ok(public.fkey_head_put(0, repeat('a', 16), decode(repeat('11', 64), 'hex')) = 'bad_size' AND public.fkey_head_put(1, 'zz', decode(repeat('11', 64), 'hex')) = 'bad_key' AND public.fkey_head_put(1, repeat('a', 16), '\x01'::bytea) = 'bad_sig'
    AND public.fkey_head_put(99999, repeat('a', 16), decode(repeat('11', 64), 'hex')) = 'no_leaf', 'head refusals');
  PERFORM pg_temp.ad45_ok(public.fkey_head_put(n0 + 2, repeat('a', 16), decode(repeat('11', 64), 'hex')) = 'recorded' AND public.fkey_head_put(n0 + 2, repeat('a', 16), decode(repeat('11', 64), 'hex')) = 'already', 'first head recorded, repeat is already');
  PERFORM pg_temp.ad45_ok(public.fkey_head_put(n0 + 4, repeat('a', 16), decode(repeat('22', 64), 'hex')) = 'recorded', 'a larger head with a good consistency proof is recorded');
  PERFORM pg_temp.ad45_ok(public.fkey_head_put(n0 + 3, repeat('a', 16), decode(repeat('33', 64), 'hex')) = 'stale', 'a head smaller than the newest is stale');
  SELECT body INTO s1 FROM public.fkey_head WHERE tree_size = n0 + 4;
  PERFORM pg_temp.ad45_ok(s1 = 'founderworkspace.anexomail.com/keylog' || E'\n' || (n0 + 4)::text || E'\n' || (hd ->> 'root_b64') || E'\n', 'the stored body is the derived C2SP body');
  ok := false; BEGIN UPDATE public.fkey_head SET sig = decode(repeat('44', 64), 'hex'); EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad45_ok(ok, 'heads are append-only');
  -- 7) audit and grants
  hd := public.fkeylog_audit();
  PERFORM pg_temp.ad45_ok((hd ->> 'wkd_hash_or_cert_mismatch')::int = 0 AND (hd ->> 'leaf_mismatch')::int = 0 AND (hd ->> 'key_on_wrong_address')::int = 0 AND (hd ->> 'addresses_with_two_active_keys')::int = 0 AND (hd ->> 'heads_not_matching_tree')::int = 0 AND (hd ->> 'heads_not_consistent')::int = 0 AND (hd ->> 'heads')::int = 2, 'the audit finds nothing: ' || hd::text);
  PERFORM pg_temp.ad45_ok((public.founder_audit_verify() IS NULL), 'the ledger chain still verifies');
  PERFORM pg_temp.ad45_ok(NOT has_function_privilege('public', 'public.fkey_event_add(text,text,text,text,bytea)', 'EXECUTE') AND NOT has_function_privilege('public', 'public.fkey_wkd_lookup(text)', 'EXECUTE') AND NOT has_function_privilege('public', 'public.fkey_head_put(bigint,text,bytea)', 'EXECUTE')
    AND NOT has_table_privilege('public', 'public.fkey_event', 'SELECT') AND NOT has_table_privilege('public', 'public.fkey_head', 'SELECT'), 'PUBLIC has no right');
  PERFORM pg_temp.ad45_ok(NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') OR (has_function_privilege('service_role', 'public.fkey_wkd_lookup(text)', 'EXECUTE') AND has_function_privilege('service_role', 'public.fkey_event_add(text,text,text,text,bytea)', 'EXECUTE') AND NOT has_function_privilege('service_role', 'public.fkeylog_leaves(bigint)', 'EXECUTE')
    AND NOT has_table_privilege('service_role', 'public.fkey_event', 'SELECT') AND NOT has_table_privilege('service_role', 'public.fkey_head', 'INSERT')), 'the app role runs the doors only');
  RAISE EXCEPTION 'E204 selftest passed, rolling back' USING ERRCODE = 'P0BC6';
EXCEPTION WHEN SQLSTATE 'P0BC6' THEN RAISE NOTICE 'E204 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

-- E204 (phase 1m, card Key Transparency B12, part 2, 30 Nov 2026 PKT): THE SIGNED HEAD CAN BE READ. A small FIX on top of E204 (installed, CHECK 10 of 10 on his server, not edited): the key log stored signed heads but no door could hand the newest one to the screen and the kernel.
-- ======================================================================================================================================================================================================
-- E204 = AD01..E204 CARRIED FORWARD. FOUR functions and one ledger word, no table: public.fkeylog_signed_head() (the newest stored head: size, base64 root, the exact C2SP body, key id, base64 Ed25519 signature, time, or {"state":"none"}), public.fkeylog_heads(limit) (the recent heads, newest first, for a monitor that wants history), public.fkeylog_as_of(time) (AS OF history: which key every company address had published at a past moment, rebuilt from the append-only events) and public.fkeylog_head_audit() (SELF-AUDIT: key events not yet covered by a signed head, the age of the newest head, heads out of order, bad key ids; one ledger line per run with counts only).
-- WHY: Key Transparency means a monitor holds a signed head and checks it. The kernel (Rust WASM) needs exactly these bytes: the body that was signed, the key id and the signature; the founder public key it already trusts (Rule 52).
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 SECURITY DEFINER read door with pinned search_path and statement timeout, forced RLS tables behind it (no table right for the app role), C2SP tlog-checkpoint body, closed answer words, rolled-back selftest.
-- SCHEMA-FIRST: read before writing: E204 (public.fkey_head: tree_size, root_hash, body, key_id, sig, signed_at; public.fkey_head_put; public.fkey_head_body; public.fkey_event_add), AD05 (public.fkey_address), AD01/AD02 (desk.fadm_audit, desk.fadm_ledger_verify).
-- ADVANCE-RESEARCH: [1m] Key Transparency B12 (docs/claude/anexomail-command-center/admin-desk/D6-B12-KEY-TRANSPARENCY-RESEARCH-LIST-30NOV.md): RFC 9162 section 4.9 and 4.10 (signed tree head = timestamp, tree size, root hash, signature); C2SP tlog-checkpoint (the signed body is origin, size, base64 root, each line ending in LF).
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/MAILBOX-ROLES-PLAN-22NOV.md (which addresses may hold a key: company mailboxes only; this file does not change that).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/E204-check.sql
-- WHAT IT ADDS: ledger word key.audit; functions public.fkeylog_signed_head, public.fkeylog_heads, public.fkeylog_as_of, public.fkeylog_head_audit.
-- WHO MAY RUN IT: the founder service role only (the Rust signed read door /desk/v1/keys/state).
-- HONEST LIMITS: the database does not check the signature (PostgreSQL has no Ed25519); the Rust verifier and the kernel do. The as-of view answers valid time (when the key event was recorded) only, not a second correction time: key events can never be corrected, only followed by a new event, so one time axis is the whole truth here. A head is only as fresh as the last `key-head` run; the audit says how many key events are still uncovered.

DO $pf$ BEGIN
  IF to_regclass('public.fkey_head') IS NULL OR to_regclass('public.fkey_event') IS NULL OR to_regprocedure('public.fkey_head_put(bigint,text,bytea)') IS NULL THEN RAISE EXCEPTION 'E204 needs E204 first (public.fkey_head, public.fkey_event, public.fkey_head_put)' USING ERRCODE = 'P0BD0'; END IF;
END $pf$;


CREATE OR REPLACE FUNCTION public.fkeylog_signed_head() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
  SELECT COALESCE((SELECT jsonb_build_object('state', 'ok', 'tree_size', h.tree_size, 'root_b64', encode(h.root_hash, 'base64'), 'body', h.body, 'key_id', h.key_id, 'sig_b64', encode(h.sig, 'base64'), 'signed_at', h.signed_at)
    FROM public.fkey_head h ORDER BY h.tree_size DESC, h.id DESC LIMIT 1), jsonb_build_object('state', 'none'))
$f$;
COMMENT ON FUNCTION public.fkeylog_signed_head() IS 'E204: the newest signed head of the key log (size, root, the exact signed body, key id, signature) or {"state":"none"}.';

CREATE OR REPLACE FUNCTION public.fkeylog_heads(p_limit integer DEFAULT 10) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
  SELECT COALESCE(jsonb_agg(jsonb_build_object('tree_size', x.tree_size, 'root_b64', encode(x.root_hash, 'base64'), 'key_id', x.key_id, 'signed_at', x.signed_at) ORDER BY x.tree_size DESC, x.id DESC), '[]'::jsonb)
  FROM (SELECT * FROM public.fkey_head ORDER BY tree_size DESC, id DESC LIMIT GREATEST(1, LEAST(COALESCE(p_limit, 10), 50))) x
$f$;
COMMENT ON FUNCTION public.fkeylog_heads(integer) IS 'E204: the newest signed heads, newest first; the limit is clamped to 1..50 (NULL means 10).';

-- AS OF history: the key of every company address at a past moment, from the append-only events (valid time = the time the event was recorded)
CREATE OR REPLACE FUNCTION public.fkeylog_as_of(p_at timestamptz) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
  SELECT CASE WHEN p_at IS NULL THEN jsonb_build_object('state', 'bad_time') ELSE jsonb_build_object('state', 'ok', 'as_of', p_at, 'keys', COALESCE((
    SELECT jsonb_agg(jsonb_build_object('local_part', e.local_part, 'algo', e.algo, 'fingerprint', e.fingerprint, 'wkd_hash', e.wkd_hash, 'since', e.at) ORDER BY e.local_part)
    FROM public.fkey_event e
    WHERE e.at <= p_at AND e.kind IN ('publish', 'rotate')
      AND NOT EXISTS (SELECT 1 FROM public.fkey_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq AND r.at <= p_at)
      AND NOT EXISTS (SELECT 1 FROM public.fkey_event n WHERE n.local_part = e.local_part AND n.kind IN ('publish', 'rotate') AND n.seq > e.seq AND n.at <= p_at)), '[]'::jsonb)) END
$f$;
COMMENT ON FUNCTION public.fkeylog_as_of(timestamptz) IS 'E204: AS OF view of the key directory: which key each company address had published at that moment ({"state":"bad_time"} for NULL).';

-- SELF-AUDIT from the real rows; one ledger line per run (counts only)
CREATE OR REPLACE FUNCTION public.fkeylog_head_audit() RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '10s' AS $f$
DECLARE ev bigint; hs bigint; newest bigint; age bigint; bad_kid int; disorder int; r jsonb;
BEGIN
  SELECT count(*) INTO ev FROM public.fkey_event;
  SELECT count(*), COALESCE(max(tree_size), 0), COALESCE(extract(epoch FROM clock_timestamp() - max(signed_at))::bigint, -1) INTO hs, newest, age FROM public.fkey_head;
  SELECT count(*) INTO bad_kid FROM public.fkey_head WHERE key_id !~ '^[0-9a-f]{16}$' OR octet_length(sig) <> 64;
  SELECT count(*) INTO disorder FROM (SELECT tree_size, lag(tree_size) OVER (ORDER BY id) AS prev FROM public.fkey_head) q WHERE prev IS NOT NULL AND tree_size < prev;
  r := jsonb_build_object('events', ev, 'heads', hs, 'newest_head_size', newest, 'events_not_in_a_signed_head', GREATEST(ev - newest, 0), 'newest_head_age_seconds', age, 'heads_with_bad_key_or_signature', bad_kid, 'heads_out_of_order', disorder);
  PERFORM public.fkey_note(NULL, 'key.audit', jsonb_build_object('events', ev, 'uncovered', GREATEST(ev - newest, 0), 'heads', hs, 'bad', bad_kid + disorder));
  RETURN r;
END $f$;
COMMENT ON FUNCTION public.fkeylog_head_audit() IS 'E204: how many key events are not yet in a signed head, the age of the newest head, heads out of order or with a bad key id or signature; writes one ledger line (counts only).';

REVOKE ALL ON FUNCTION public.fkeylog_signed_head() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.fkeylog_heads(integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.fkeylog_as_of(timestamptz) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.fkeylog_head_audit() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
  GRANT EXECUTE ON FUNCTION public.fkeylog_signed_head() TO service_role; GRANT EXECUTE ON FUNCTION public.fkeylog_heads(integer) TO service_role; GRANT EXECUTE ON FUNCTION public.fkeylog_as_of(timestamptz) TO service_role; GRANT EXECUTE ON FUNCTION public.fkeylog_head_audit() TO service_role;
END IF; END $g$;

-- SELFTEST (rolled back)
SELECT public.fkey_harden();
CREATE FUNCTION pg_temp.ad46_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'E204 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE loc text; j jsonb; ok boolean; hd jsonb; t0 timestamptz := clock_timestamp(); t1 timestamptz; t2 timestamptz; n0 bigint; a jsonb; lines0 bigint; fp1 text := repeat('1', 40); fp2 text := repeat('2', 40);
BEGIN
  INSERT INTO public.fkey_address (local_part, kind, visibility, purpose) VALUES ('kltest', 'mailbox', 'staff', 'selftest'), ('klprivate', 'mailbox', 'private', 'selftest'), ('klsystem', 'system', 'system', 'selftest') ON CONFLICT DO NOTHING; loc := 'kltest';
  PERFORM pg_temp.ad46_ok(loc IS NOT NULL, 'one company mailbox is needed');
  PERFORM pg_temp.ad46_ok(public.fkeylog_as_of(NULL) ->> 'state' = 'bad_time' AND public.fkeylog_as_of(t0) ->> 'state' = 'ok', 'as-of answers closed states');
  PERFORM pg_temp.ad46_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(public.fkeylog_as_of(t0) -> 'keys') k WHERE k ->> 'local_part' = loc), 'the test address has no key before the test');
  PERFORM pg_temp.ad46_ok(public.fkeylog_heads(NULL) IS NOT NULL AND jsonb_typeof(public.fkeylog_heads(0)) = 'array' AND jsonb_array_length(public.fkeylog_heads(1000)) <= 50, 'the heads list is an array clamped to 50');
  SELECT count(*) INTO n0 FROM public.fkey_event;
  PERFORM pg_temp.ad46_ok(public.fkey_event_add(loc, 'publish', 'v6_pqc', fp1, decode(repeat('ab', 100), 'hex')) = 'ok', 'publish for the selftest');
  t1 := clock_timestamp();
  PERFORM pg_temp.ad46_ok(public.fkey_event_add(loc, 'rotate', 'v6_classic', fp2, decode(repeat('cd', 100), 'hex')) = 'ok', 'rotate for the selftest');
  t2 := clock_timestamp();
  PERFORM pg_temp.ad46_ok((SELECT k ->> 'fingerprint' FROM jsonb_array_elements(public.fkeylog_as_of(t1) -> 'keys') k WHERE k ->> 'local_part' = loc) = fp1, 'as of before the rotate the first key was the one');
  PERFORM pg_temp.ad46_ok((SELECT k ->> 'fingerprint' FROM jsonb_array_elements(public.fkeylog_as_of(t2) -> 'keys') k WHERE k ->> 'local_part' = loc) = fp2, 'as of after the rotate the second key is the one');
  PERFORM pg_temp.ad46_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(public.fkeylog_as_of(t0) -> 'keys') k WHERE k ->> 'local_part' = loc), 'as of before the first publish there is no key');
  PERFORM pg_temp.ad46_ok(public.fkey_event_add(loc, 'revoke', 'v6_classic', fp2, decode(repeat('cd', 100), 'hex')) = 'ok', 'revoke for the selftest');
  PERFORM pg_temp.ad46_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(public.fkeylog_as_of(clock_timestamp()) -> 'keys') k WHERE k ->> 'local_part' = loc), 'as of now the revoked key is gone');
  a := public.fkeylog_head_audit();
  PERFORM pg_temp.ad46_ok((a ->> 'events_not_in_a_signed_head')::bigint >= 3 AND (a ->> 'heads_out_of_order')::int = 0 AND (a ->> 'heads_with_bad_key_or_signature')::int = 0, 'the audit counts the events no head covers yet: ' || a::text);
  hd := public.fkeylog_head();
  PERFORM pg_temp.ad46_ok(public.fkey_head_put((hd ->> 'tree_size')::bigint, repeat('c', 16), decode(repeat('55', 64), 'hex')) IN ('recorded', 'already'), 'a head is stored');
  j := public.fkeylog_signed_head();
  PERFORM pg_temp.ad46_ok(j ->> 'state' = 'ok' AND (j ->> 'tree_size')::bigint = (hd ->> 'tree_size')::bigint AND length(decode(j ->> 'sig_b64', 'base64')) = 64 AND j ->> 'key_id' = repeat('c', 16), 'the newest head has size, key id and a 64-byte signature');
  PERFORM pg_temp.ad46_ok(j ->> 'body' = public.fkey_origin() || E'\n' || (j ->> 'tree_size') || E'\n' || (j ->> 'root_b64') || E'\n', 'the body is the derived C2SP body');
  PERFORM pg_temp.ad46_ok((public.fkeylog_heads(5) -> 0 ->> 'tree_size')::bigint = (hd ->> 'tree_size')::bigint, 'the heads list starts with the newest');
  a := public.fkeylog_head_audit();
  PERFORM pg_temp.ad46_ok((a ->> 'events_not_in_a_signed_head')::bigint = 0 AND (a ->> 'newest_head_age_seconds')::bigint >= 0, 'after the head nothing is uncovered: ' || a::text);
  SELECT count(*) INTO lines0 FROM public.founder_audit WHERE action = 'key.audit';
  PERFORM public.fkeylog_head_audit();
  PERFORM pg_temp.ad46_ok((SELECT count(*) FROM public.founder_audit WHERE action = 'key.audit') = lines0 + 1, 'every audit run writes exactly one ledger line');
  PERFORM pg_temp.ad46_ok(NOT EXISTS (SELECT 1 FROM public.founder_audit WHERE action = 'key.audit' AND meta::text LIKE '%' || fp1 || '%'), 'the ledger line holds counts only, no fingerprint');
  ok := false; BEGIN UPDATE public.fkey_head SET sig = decode(repeat('66', 64), 'hex'); EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  PERFORM pg_temp.ad46_ok(ok, 'heads stay append-only');
  PERFORM pg_temp.ad46_ok((SELECT count(*) FROM pg_proc WHERE oid IN ('public.fkeylog_signed_head()'::regprocedure, 'public.fkeylog_heads(integer)'::regprocedure, 'public.fkeylog_as_of(timestamptz)'::regprocedure, 'public.fkeylog_head_audit()'::regprocedure) AND prosecdef AND proconfig::text LIKE '%search_path%') = 4, 'all four doors are SECURITY DEFINER with a pinned search_path');
  PERFORM pg_temp.ad46_ok(NOT has_function_privilege('public', 'public.fkeylog_signed_head()', 'EXECUTE') AND NOT has_function_privilege('public', 'public.fkeylog_heads(integer)', 'EXECUTE') AND NOT has_function_privilege('public', 'public.fkeylog_as_of(timestamptz)', 'EXECUTE') AND NOT has_function_privilege('public', 'public.fkeylog_head_audit()', 'EXECUTE'), 'PUBLIC runs none of them');
  PERFORM pg_temp.ad46_ok(NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') OR (has_function_privilege('service_role', 'public.fkeylog_head_audit()', 'EXECUTE') AND has_function_privilege('service_role', 'public.fkeylog_as_of(timestamptz)', 'EXECUTE') AND NOT has_table_privilege('service_role', 'public.fkey_head', 'SELECT') AND NOT has_table_privilege('service_role', 'public.fkey_event', 'SELECT')), 'the app role runs the doors and has no table right');
  PERFORM pg_temp.ad46_ok((public.founder_audit_verify() IS NULL), 'the ledger chain verifies');
  RAISE EXCEPTION 'E204 selftest passed, rolling back' USING ERRCODE = 'P0BD6';
EXCEPTION WHEN SQLSTATE 'P0BD6' THEN RAISE NOTICE 'E204 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

-- E204 (phase 1m, card B12 = BL-48 KEY TRANSPARENCY, step E: THE POST-QUANTUM HALF OF THE SIGNED TREE HEAD). NEW file on top of E204 and E204; E204 and E204 are NOT edited.
-- ======================================================================================================================================================================================================
-- E204 = AD01..E204 CARRIED FORWARD. WHAT E204 ADDS (the listed technology of BL-48: "ML-DSA + Ed25519 hybrid signature on the tree head"):
--   1) A SECOND, INDEPENDENT SIGNATURE over the exact same C2SP head body: ML-DSA-65 (FIPS 204, 3309-byte signature) beside the Ed25519 one that E204 stores. Both are checked by the browser kernel and BOTH must pass (the AND-composition of
--      draft-ietf-lamps-pq-composite-sigs: if only one of the two algorithms is ever broken, a forged head still fails the other). Stored in its own append-only table so the installed E204 head table is not touched.
--   2) THE DATABASE BINDS IT: a post-quantum signature is accepted only for a head that already exists (same size and the same Ed25519 key id), once per head and post-quantum key, with a closed key id (first 8 bytes of SHA-256 of the 1952-byte public key, 16 hex).
--      PostgreSQL cannot check ML-DSA; the Rust signer and the kernel do (same honest limit as Ed25519 in E204).
--   3) ONE ANSWER FOR THE READER: keylog_signed_head_hybrid() = the E204 signed head plus the post-quantum signature when there is one, so the browser asks once and the kernel decides. A head with no post-quantum half is shown as classical only, never as hybrid.
--   4) THE SIGNER'S OWN POST-QUANTUM KEYS ARE A LOG TOO: public.fkey_pq_signer is an append-only registry of every ML-DSA-65 public key (1952 bytes) the founder ever signed heads with; its key id is DERIVED by a trigger (first 8 bytes of SHA-256 of the key), nobody types it,
--      and a head half is accepted only for a REGISTERED key, so a swapped signing key is a new row everyone can see.
--   5) SELF-AUDIT from the real rows: how many heads have no post-quantum half, how many have a bad key id or signature length, one ledger line per run with counts only.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 forced RLS deny-all, SECURITY DEFINER doors with pinned search_path + statement / lock timeouts, advisory locks, append-only freeze triggers (AD35), closed answer words, a foreign key to the real head row,
--   exact length CHECKs for FIPS 204 ML-DSA-65 (public key 1952, signature 3309), rolled-back selftest.
-- SCHEMA-FIRST: read before writing: E204 (public.fkey_head: id, tree_size, root_hash, body, key_id, sig, UNIQUE (tree_size, key_id); public.fkey_head_put; public.fkey_refuse; public.fkey_head_body), E204 (public.fkeylog_signed_head, public.fkeylog_head_audit),
--   AD35 (public.fkey_frozen), AD01/AD02 (desk.fadm_audit, desk.fadm_ledger_kind).
-- ADVANCE-RESEARCH: [1m] B12 step E (docs/claude/anexomail-command-center/admin-desk/D6-B12-STEP-E-MLDSA-HYBRID-RESEARCH-LIST-30NOV.md): FIPS 204 (ML-DSA-65: public key 1952 bytes, signature 3309 bytes, context string), draft-ietf-lamps-pq-composite-sigs (both
--   signatures must verify), C2SP signed-note (several signatures over one body), RFC 9162 (signed tree head), OWASP Logging (closed words and counts).
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/ML-DSA-HYBRID-GAP-PLAN-23NOV.md (the plan for the founder: both must verify, either failing = refuse; SLH-DSA is the conservative fallback)
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/E204-check.sql
-- WHAT IT ADDS: ledger word key.headpq; tables public.fkey_pq_signer, public.fkey_head_pq; functions public.fkey_pq_context, public.fkey_pq_signer_register, public.fkey_pq_signers, public.fkey_head_pq_put, public.fkeylog_signed_head_hybrid, public.fkeylog_pq_audit.
-- WHO MAY RUN IT: the founder service role only (the Rust signer command and the signed key doors). PUBLIC has nothing.
-- HONEST LIMITS: the ML-DSA signature itself is verified by the Rust signer's self-check and by the browser kernel, never by SQL. A head made before this file has no post-quantum half until the signer runs again; the screen then says classical only.
--   The post-quantum PUBLIC key is pinned by the browser on first sight from /desk/v1/key (trust on first use, a later change is refused), the same as the Ed25519 key.

DO $pf$ BEGIN
  IF to_regclass('public.fkey_head') IS NULL OR to_regprocedure('public.fkey_head_put(bigint,text,bytea)') IS NULL OR to_regprocedure('public.fkey_refuse(text)') IS NULL OR to_regprocedure('public.fkeylog_signed_head()') IS NULL OR to_regprocedure('public.fkey_frozen()') IS NULL THEN
    RAISE EXCEPTION 'E204 needs E204 and E204 first (public.fkey_head, public.fkey_head_put, public.fkey_refuse, public.fkeylog_signed_head)' USING ERRCODE = 'P0BD0';
  END IF;
END $pf$;


CREATE TABLE IF NOT EXISTS public.fkey_pq_signer (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  pq_key_id text   NOT NULL UNIQUE CHECK (pq_key_id ~ '^[0-9a-f]{16}$'),
  pub       bytea  NOT NULL UNIQUE CHECK (octet_length(pub) = 1952),
  alg       text   NOT NULL DEFAULT 'ml-dsa-65' CHECK (alg = 'ml-dsa-65'),
  first_seen timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE OR REPLACE FUNCTION public.fkey_pq_signer_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog AS $f$
BEGIN NEW.pq_key_id := substr(encode(sha256(NEW.pub), 'hex'), 1, 16); NEW.alg := 'ml-dsa-65'; NEW.first_seen := clock_timestamp(); RETURN NEW; END $f$;
DROP TRIGGER IF EXISTS key_pq_signer_guard ON public.fkey_pq_signer;
CREATE TRIGGER key_pq_signer_guard BEFORE INSERT ON public.fkey_pq_signer FOR EACH ROW EXECUTE FUNCTION public.fkey_pq_signer_guard();
DO $p$ BEGIN
  ALTER TABLE public.fkey_pq_signer ENABLE ROW LEVEL SECURITY; ALTER TABLE public.fkey_pq_signer FORCE ROW LEVEL SECURITY; REVOKE ALL ON public.fkey_pq_signer FROM PUBLIC;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'fkey_pq_signer' AND policyname = 'p_key_none') THEN CREATE POLICY p_key_none ON public.fkey_pq_signer FOR ALL USING (false) WITH CHECK (false); END IF;
  DROP TRIGGER IF EXISTS key_frozen ON public.fkey_pq_signer; CREATE TRIGGER key_frozen BEFORE UPDATE OR DELETE ON public.fkey_pq_signer FOR EACH ROW EXECUTE FUNCTION public.fkey_frozen();
  DROP TRIGGER IF EXISTS key_frozen_t ON public.fkey_pq_signer; CREATE TRIGGER key_frozen_t BEFORE TRUNCATE ON public.fkey_pq_signer FOR EACH STATEMENT EXECUTE FUNCTION public.fkey_frozen();
END $p$;

CREATE TABLE IF NOT EXISTS public.fkey_head_pq (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  head_id   bigint NOT NULL REFERENCES public.fkey_head (id),
  tree_size bigint NOT NULL CHECK (tree_size >= 1),
  ed_key_id text   NOT NULL CHECK (ed_key_id ~ '^[0-9a-f]{16}$'),
  pq_key_id text   NOT NULL REFERENCES public.fkey_pq_signer (pq_key_id),
  pq_sig    bytea  NOT NULL CHECK (octet_length(pq_sig) = 3309),
  signed_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (tree_size, ed_key_id, pq_key_id)
);
CREATE INDEX IF NOT EXISTS fkey_head_pq_head ON public.fkey_head_pq (head_id);
DO $p$ BEGIN
  ALTER TABLE public.fkey_head_pq ENABLE ROW LEVEL SECURITY; ALTER TABLE public.fkey_head_pq FORCE ROW LEVEL SECURITY; REVOKE ALL ON public.fkey_head_pq FROM PUBLIC;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'fkey_head_pq' AND policyname = 'p_key_none') THEN CREATE POLICY p_key_none ON public.fkey_head_pq FOR ALL USING (false) WITH CHECK (false); END IF;
  DROP TRIGGER IF EXISTS key_frozen ON public.fkey_head_pq; CREATE TRIGGER key_frozen BEFORE UPDATE OR DELETE ON public.fkey_head_pq FOR EACH ROW EXECUTE FUNCTION public.fkey_frozen();
  DROP TRIGGER IF EXISTS key_frozen_t ON public.fkey_head_pq; CREATE TRIGGER key_frozen_t BEFORE TRUNCATE ON public.fkey_head_pq FOR EACH STATEMENT EXECUTE FUNCTION public.fkey_frozen();
END $p$;

-- the FIPS 204 context string both signer and kernel use (domain separation from the device proofs and every other ML-DSA use)
CREATE OR REPLACE FUNCTION public.fkey_pq_context() RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $f$ SELECT 'anexo-founder-keylog-v1'::text $f$;
COMMENT ON FUNCTION public.fkey_pq_context() IS 'E204: the FIPS 204 context string of the key log head signature; the Rust signer and the kernel carry the same text.';

CREATE OR REPLACE FUNCTION public.fkey_pq_signer_register(p_pub bytea) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE kid text;
BEGIN
  IF p_pub IS NULL OR octet_length(p_pub) <> 1952 THEN RETURN public.fkey_refuse('bad_pub'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('public.fkey_pq_signer'));
  IF EXISTS (SELECT 1 FROM public.fkey_pq_signer WHERE pub = p_pub) THEN RETURN 'already'; END IF;
  INSERT INTO public.fkey_pq_signer (pq_key_id, pub) VALUES ('0000000000000000', p_pub) RETURNING pq_key_id INTO kid;
  PERFORM public.fkey_note(NULL, 'key.headpq', jsonb_build_object('registered_pq_key_id', kid));
  RETURN 'recorded';
END $f$;
COMMENT ON FUNCTION public.fkey_pq_signer_register(bytea) IS 'E204: IDEMPOTENT (the same key twice answers already, under an advisory lock): record a public ML-DSA-65 signing key of the founder (exactly 1952 bytes); its id is derived. Closed words recorded, already, bad_pub.';

CREATE OR REPLACE FUNCTION public.fkey_pq_signers() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
  SELECT COALESCE(jsonb_agg(jsonb_build_object('key_id', s.pq_key_id, 'alg', s.alg, 'first_seen', s.first_seen) ORDER BY s.id), '[]'::jsonb) FROM public.fkey_pq_signer s
$f$;
COMMENT ON FUNCTION public.fkey_pq_signers() IS 'E204: every post-quantum signing key id the founder ever used, oldest first (a swapped key is a new entry).';

CREATE OR REPLACE FUNCTION public.fkey_head_pq_put(p_size bigint, p_ed_key_id text, p_pq_key_id text, p_sig bytea) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '10s' SET lock_timeout = '2s' AS $f$
DECLARE hid bigint;
BEGIN
  IF p_size IS NULL OR p_size < 1 THEN RETURN public.fkey_refuse('bad_size'); END IF;
  IF p_ed_key_id IS NULL OR p_ed_key_id !~ '^[0-9a-f]{16}$' OR p_pq_key_id IS NULL OR p_pq_key_id !~ '^[0-9a-f]{16}$' THEN RETURN public.fkey_refuse('bad_key'); END IF;
  IF p_sig IS NULL OR octet_length(p_sig) <> 3309 THEN RETURN public.fkey_refuse('bad_sig'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('public.fkey_head_pq'));
  SELECT id INTO hid FROM public.fkey_head WHERE tree_size = p_size AND key_id = p_ed_key_id;
  IF hid IS NULL THEN RETURN public.fkey_refuse('no_head'); END IF;
  IF NOT EXISTS (SELECT 1 FROM public.fkey_pq_signer WHERE pq_key_id = p_pq_key_id) THEN RETURN public.fkey_refuse('unknown_pq_key'); END IF;
  IF EXISTS (SELECT 1 FROM public.fkey_head_pq WHERE tree_size = p_size AND ed_key_id = p_ed_key_id AND pq_key_id = p_pq_key_id) THEN RETURN 'already'; END IF;
  INSERT INTO public.fkey_head_pq (head_id, tree_size, ed_key_id, pq_key_id, pq_sig) VALUES (hid, p_size, p_ed_key_id, p_pq_key_id, p_sig);
  PERFORM public.fkey_note(NULL, 'key.headpq', jsonb_build_object('tree_size', p_size, 'ed_key_id', p_ed_key_id, 'pq_key_id', p_pq_key_id));
  RETURN 'recorded';
END $f$;
COMMENT ON FUNCTION public.fkey_head_pq_put(bigint, text, text, bytea) IS 'E204: store the ML-DSA-65 signature over the body of an EXISTING head. Closed words recorded, already, bad_size, bad_key, bad_sig, no_head, unknown_pq_key. SQL binds it to the real head row; the signature itself is checked in Rust and in the kernel.';

CREATE OR REPLACE FUNCTION public.fkeylog_signed_head_hybrid() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
DECLARE j jsonb; q record;
BEGIN
  j := public.fkeylog_signed_head();
  IF j ->> 'state' <> 'ok' THEN RETURN j; END IF;
  SELECT p.pq_key_id, p.pq_sig INTO q FROM public.fkey_head_pq p WHERE p.tree_size = (j ->> 'tree_size')::bigint AND p.ed_key_id = j ->> 'key_id' ORDER BY p.id DESC LIMIT 1;
  IF q.pq_key_id IS NULL THEN RETURN j || jsonb_build_object('pq', 'none'); END IF;
  RETURN j || jsonb_build_object('pq', jsonb_build_object('alg', 'ml-dsa-65', 'key_id', q.pq_key_id, 'ctx', public.fkey_pq_context(), 'sig_b64', replace(replace(encode(q.pq_sig, 'base64'), E'\n', ''), E'\r', '')));
END $f$;
COMMENT ON FUNCTION public.fkeylog_signed_head_hybrid() IS 'E204: the newest signed head (E204) plus its ML-DSA-65 half: pq = {alg, key_id, ctx, sig_b64 without line breaks} or the word none.';

CREATE OR REPLACE FUNCTION public.fkeylog_pq_audit() RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '10s' AS $f$
DECLARE hs bigint; withpq bigint; nopq bigint; bad bigint; r jsonb;
BEGIN
  SELECT count(*) INTO hs FROM public.fkey_head;
  SELECT count(DISTINCT head_id) INTO withpq FROM public.fkey_head_pq;
  nopq := hs - withpq;
  SELECT count(*) INTO bad FROM public.fkey_head_pq p WHERE octet_length(p.pq_sig) <> 3309 OR p.pq_key_id !~ '^[0-9a-f]{16}$' OR NOT EXISTS (SELECT 1 FROM public.fkey_head h WHERE h.id = p.head_id AND h.tree_size = p.tree_size AND h.key_id = p.ed_key_id);
  r := jsonb_build_object('heads', hs, 'heads_with_pq', withpq, 'heads_without_pq', nopq, 'pq_rows_bad', bad);
  PERFORM public.fkey_note(NULL, 'key.audit', jsonb_build_object('heads', hs, 'without_pq', nopq, 'bad', bad));
  RETURN r;
END $f$;
COMMENT ON FUNCTION public.fkeylog_pq_audit() IS 'E204: how many heads carry no post-quantum half and how many post-quantum rows do not match their head; writes one ledger line (counts only).';

REVOKE ALL ON FUNCTION public.fkey_pq_context() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.fkey_pq_signer_register(bytea) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.fkey_pq_signers() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.fkey_head_pq_put(bigint, text, text, bytea) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.fkeylog_signed_head_hybrid() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.fkeylog_pq_audit() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
  GRANT EXECUTE ON FUNCTION public.fkey_pq_context() TO service_role; GRANT EXECUTE ON FUNCTION public.fkey_pq_signer_register(bytea) TO service_role; GRANT EXECUTE ON FUNCTION public.fkey_pq_signers() TO service_role; GRANT EXECUTE ON FUNCTION public.fkey_head_pq_put(bigint, text, text, bytea) TO service_role; GRANT EXECUTE ON FUNCTION public.fkeylog_signed_head_hybrid() TO service_role; GRANT EXECUTE ON FUNCTION public.fkeylog_pq_audit() TO service_role;
END IF; END $g$;

-- SELFTEST (rolled back)
SELECT public.fkey_harden();
CREATE FUNCTION pg_temp.ad47_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'E204 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE loc text; hd jsonb; j jsonb; a jsonb; ok boolean; sig bytea := decode(repeat('7a', 3309), 'hex'); kid text := repeat('d', 16); pub1 bytea := decode(repeat('11', 1952), 'hex'); pub2 bytea := decode(repeat('22', 1952), 'hex'); pid text; pid2 text; lines0 bigint; size0 bigint;
BEGIN
  INSERT INTO public.fkey_address (local_part, kind, visibility, purpose) VALUES ('kltest', 'mailbox', 'staff', 'selftest'), ('klprivate', 'mailbox', 'private', 'selftest'), ('klsystem', 'system', 'system', 'selftest') ON CONFLICT DO NOTHING; loc := 'kltest';
  PERFORM pg_temp.ad47_ok(loc IS NOT NULL, 'one company mailbox is needed');
  PERFORM pg_temp.ad47_ok(public.fkey_pq_context() = 'anexo-founder-keylog-v1', 'the context string is the agreed one');
  pid := substr(encode(sha256(pub1), 'hex'), 1, 16); pid2 := substr(encode(sha256(pub2), 'hex'), 1, 16);
  PERFORM pg_temp.ad47_ok(public.fkey_pq_signer_register(NULL) = 'bad_pub' AND public.fkey_pq_signer_register(decode('aabb', 'hex')) = 'bad_pub', 'a public key that is not exactly 1952 bytes is refused');
  PERFORM pg_temp.ad47_ok(public.fkey_pq_signer_register(pub1) = 'recorded', 'a signing key is registered');
  PERFORM pg_temp.ad47_ok(public.fkey_pq_signer_register(pub1) = 'already', 'registering it again answers already');
  PERFORM pg_temp.ad47_ok((SELECT pq_key_id FROM public.fkey_pq_signer WHERE pub = pub1) = pid AND public.fkey_pq_signers() @> jsonb_build_array(jsonb_build_object('key_id', pid, 'alg', 'ml-dsa-65')), 'the key id is derived from the key and listed');
  PERFORM pg_temp.ad47_ok(public.fkey_pq_signer_register(pub2) = 'recorded', 'a second signing key is accepted');
  PERFORM pg_temp.ad47_ok(jsonb_array_length(public.fkey_pq_signers()) >= 2, 'a second signing key is a new entry in the list');
  PERFORM pg_temp.ad47_ok(public.fkey_head_pq_put(1, kid, pid, sig) = 'no_head' AND public.fkey_head_pq_put(0, kid, pid, sig) = 'bad_size' AND public.fkey_head_pq_put(NULL, kid, pid, sig) = 'bad_size', 'a size with no head and a bad size are refused');
  PERFORM pg_temp.ad47_ok(public.fkey_event_add(loc, 'publish', 'v6_pqc', repeat('3', 40), decode(repeat('ab', 120), 'hex')) = 'ok', 'a key event for the selftest');
  hd := public.fkeylog_head(); size0 := (hd ->> 'tree_size')::bigint;
  PERFORM pg_temp.ad47_ok(public.fkey_head_put(size0, kid, decode(repeat('55', 64), 'hex')) IN ('recorded', 'already'), 'a classical head for the selftest');
  j := public.fkeylog_signed_head_hybrid();
  PERFORM pg_temp.ad47_ok(j ->> 'state' = 'ok' AND j ->> 'pq' = 'none', 'a head with no post-quantum half is shown as none, never as hybrid');
  PERFORM pg_temp.ad47_ok(public.fkey_head_pq_put(size0, 'zz', pid, sig) = 'bad_key' AND public.fkey_head_pq_put(size0, kid, 'short', sig) = 'bad_key', 'bad key ids are refused');
  PERFORM pg_temp.ad47_ok(public.fkey_head_pq_put(size0, kid, pid, decode(repeat('7a', 64), 'hex')) = 'bad_sig' AND public.fkey_head_pq_put(size0, kid, pid, NULL) = 'bad_sig' AND public.fkey_head_pq_put(size0, kid, pid, decode(repeat('7a', 3310), 'hex')) = 'bad_sig', 'a signature that is not exactly 3309 bytes is refused');
  PERFORM pg_temp.ad47_ok(public.fkey_head_pq_put(size0, repeat('0', 16), pid, sig) = 'no_head', 'a post-quantum signature for a head of another Ed25519 key is refused');
  a := public.fkeylog_pq_audit();
  PERFORM pg_temp.ad47_ok((a ->> 'heads_without_pq')::bigint >= 1 AND (a ->> 'pq_rows_bad')::bigint = 0, 'the audit counts the head without a post-quantum half: ' || a::text);
  PERFORM pg_temp.ad47_ok(public.fkey_head_pq_put(size0, kid, pid, sig) = 'recorded', 'the post-quantum half of the head is stored');
  PERFORM pg_temp.ad47_ok(public.fkey_head_pq_put(size0, kid, pid, sig) = 'already', 'storing it twice answers already');
  j := public.fkeylog_signed_head_hybrid();
  PERFORM pg_temp.ad47_ok(j #>> '{pq,alg}' = 'ml-dsa-65' AND j #>> '{pq,key_id}' = pid AND j #>> '{pq,ctx}' = public.fkey_pq_context(), 'the hybrid head carries the algorithm, key id and context');
  PERFORM pg_temp.ad47_ok(length(decode(j #>> '{pq,sig_b64}', 'base64')) = 3309 AND position(E'\n' in j #>> '{pq,sig_b64}') = 0, 'the signature comes back as one line of base64 with exactly 3309 bytes');
  PERFORM pg_temp.ad47_ok(j ->> 'body' = public.fkey_head_body(size0, decode(j ->> 'root_b64', 'base64')), 'the body both signatures cover is the derived C2SP body');
  a := public.fkeylog_pq_audit();
  PERFORM pg_temp.ad47_ok((a ->> 'pq_rows_bad')::bigint = 0 AND (a ->> 'heads_with_pq')::bigint >= 1, 'after storing, the audit sees the post-quantum half: ' || a::text);
  SELECT count(*) INTO lines0 FROM public.founder_audit WHERE action = 'key.headpq';
  PERFORM pg_temp.ad47_ok(public.fkey_head_pq_put(size0, kid, repeat('f', 16), sig) = 'unknown_pq_key', 'a post-quantum key that was never registered is refused');
  PERFORM pg_temp.ad47_ok(public.fkey_head_pq_put(size0, kid, pid2, sig) = 'recorded', 'a second registered key can also sign the same head');
  PERFORM pg_temp.ad47_ok((SELECT count(*) FROM public.founder_audit WHERE action = 'key.headpq') = lines0 + 1, 'every stored half is exactly one ledger line');
  PERFORM pg_temp.ad47_ok(NOT EXISTS (SELECT 1 FROM public.founder_audit WHERE action = 'key.headpq' AND meta::text LIKE '%7a7a7a%'), 'the ledger holds key ids and sizes only, never a signature');
  ok := false; BEGIN UPDATE public.fkey_head_pq SET pq_sig = decode(repeat('00', 3309), 'hex'); EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  PERFORM pg_temp.ad47_ok(ok, 'post-quantum halves stay append-only');
  PERFORM pg_temp.ad47_ok((SELECT count(*) FROM pg_proc WHERE oid IN ('public.fkey_head_pq_put(bigint,text,text,bytea)'::regprocedure, 'public.fkeylog_signed_head_hybrid()'::regprocedure, 'public.fkeylog_pq_audit()'::regprocedure, 'public.fkey_pq_signer_register(bytea)'::regprocedure, 'public.fkey_pq_signers()'::regprocedure) AND prosecdef AND proconfig::text LIKE '%search_path%') = 5, 'the five doors are SECURITY DEFINER with a pinned search_path');
  PERFORM pg_temp.ad47_ok(NOT has_function_privilege('public', 'public.fkey_head_pq_put(bigint,text,text,bytea)', 'EXECUTE') AND NOT has_function_privilege('public', 'public.fkeylog_signed_head_hybrid()', 'EXECUTE') AND NOT has_function_privilege('public', 'public.fkeylog_pq_audit()', 'EXECUTE') AND NOT has_table_privilege('public', 'public.fkey_head_pq', 'SELECT'), 'PUBLIC runs none of them and reads no table');
  ok := false; BEGIN UPDATE public.fkey_pq_signer SET pub = decode(repeat('33', 1952), 'hex'); EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  PERFORM pg_temp.ad47_ok(ok, 'the signer key list stays append-only');
  PERFORM pg_temp.ad47_ok(NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') OR (has_function_privilege('service_role', 'public.fkey_head_pq_put(bigint,text,text,bytea)', 'EXECUTE') AND NOT has_table_privilege('service_role', 'public.fkey_head_pq', 'SELECT') AND NOT has_table_privilege('service_role', 'public.fkey_head_pq', 'INSERT')), 'the app role runs the doors only');
  PERFORM pg_temp.ad47_ok((public.founder_audit_verify() IS NULL), 'the ledger chain verifies');
  RAISE EXCEPTION 'E204 selftest passed, rolling back' USING ERRCODE = 'P0BD7';
EXCEPTION WHEN SQLSTATE 'P0BD7' THEN RAISE NOTICE 'E204 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

SELECT public.fkey_harden();
