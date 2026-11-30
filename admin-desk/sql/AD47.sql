-- AD47 (phase 1m, card B12 = BL-48 KEY TRANSPARENCY, step E: THE POST-QUANTUM HALF OF THE SIGNED TREE HEAD). NEW file on top of AD45 and AD46; AD45 and AD46 are NOT edited.
-- ======================================================================================================================================================================================================
-- AD47 = AD01..AD46 CARRIED FORWARD. WHAT AD47 ADDS (the listed technology of BL-48: "ML-DSA + Ed25519 hybrid signature on the tree head"):
--   1) A SECOND, INDEPENDENT SIGNATURE over the exact same C2SP head body: ML-DSA-65 (FIPS 204, 3309-byte signature) beside the Ed25519 one that AD45 stores. Both are checked by the browser kernel and BOTH must pass (the AND-composition of
--      draft-ietf-lamps-pq-composite-sigs: if only one of the two algorithms is ever broken, a forged head still fails the other). Stored in its own append-only table so the installed AD45 head table is not touched.
--   2) THE DATABASE BINDS IT: a post-quantum signature is accepted only for a head that already exists (same size and the same Ed25519 key id), once per head and post-quantum key, with a closed key id (first 8 bytes of SHA-256 of the 1952-byte public key, 16 hex).
--      PostgreSQL cannot check ML-DSA; the Rust signer and the kernel do (same honest limit as Ed25519 in AD45).
--   3) ONE ANSWER FOR THE READER: keylog_signed_head_hybrid() = the AD46 signed head plus the post-quantum signature when there is one, so the browser asks once and the kernel decides. A head with no post-quantum half is shown as classical only, never as hybrid.
--   4) THE SIGNER'S OWN POST-QUANTUM KEYS ARE A LOG TOO: desk.fadm_key_pq_signer is an append-only registry of every ML-DSA-65 public key (1952 bytes) the Desk ever signed heads with; its key id is DERIVED by a trigger (first 8 bytes of SHA-256 of the key), nobody types it,
--      and a head half is accepted only for a REGISTERED key, so a swapped signing key is a new row everyone can see.
--   5) SELF-AUDIT from the real rows: how many heads have no post-quantum half, how many have a bad key id or signature length, one ledger line per run with counts only.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 forced RLS deny-all, SECURITY DEFINER doors with pinned search_path + statement / lock timeouts, advisory locks, append-only freeze triggers (AD35), closed answer words, a foreign key to the real head row,
--   exact length CHECKs for FIPS 204 ML-DSA-65 (public key 1952, signature 3309), rolled-back selftest.
-- SCHEMA-FIRST: read before writing: AD45 (desk.fadm_key_head: id, tree_size, root_hash, body, key_id, sig, UNIQUE (tree_size, key_id); desk.key_head_put; desk.key_refuse; desk.key_head_body), AD46 (desk.keylog_signed_head, desk.keylog_head_audit),
--   AD35 (desk.ledger_checkpoint_frozen), AD01/AD02 (desk.fadm_audit, desk.fadm_ledger_kind).
-- ADVANCE-RESEARCH: [1m] B12 step E (docs/claude/anexomail-command-center/admin-desk/D6-B12-STEP-E-MLDSA-HYBRID-RESEARCH-LIST-30NOV.md): FIPS 204 (ML-DSA-65: public key 1952 bytes, signature 3309 bytes, context string), draft-ietf-lamps-pq-composite-sigs (both
--   signatures must verify), C2SP signed-note (several signatures over one body), RFC 9162 (signed tree head), OWASP Logging (closed words and counts).
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/ML-DSA-HYBRID-GAP-PLAN-23NOV.md (the plan for the Desk: both must verify, either failing = refuse; SLH-DSA is the conservative fallback)
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD47-check.sql
-- WHAT IT ADDS: ledger word key.headpq; tables desk.fadm_key_pq_signer, desk.fadm_key_head_pq; functions desk.key_pq_context, desk.key_pq_signer_register, desk.key_pq_signers, desk.key_head_pq_put, desk.keylog_signed_head_hybrid, desk.keylog_pq_audit.
-- WHO MAY RUN IT: the Desk app role only (the Rust signer command and the signed key doors). PUBLIC has nothing.
-- HONEST LIMITS: the ML-DSA signature itself is verified by the Rust signer's self-check and by the browser kernel, never by SQL. A head made before this file has no post-quantum half until the signer runs again; the screen then says classical only.
--   The post-quantum PUBLIC key is pinned by the browser on first sight from /desk/v1/key (trust on first use, a later change is refused), the same as the Ed25519 key.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_key_head') IS NULL OR to_regprocedure('desk.key_head_put(bigint,text,bytea)') IS NULL OR to_regprocedure('desk.key_refuse(text)') IS NULL OR to_regprocedure('desk.keylog_signed_head()') IS NULL OR to_regprocedure('desk.ledger_checkpoint_frozen()') IS NULL THEN
    RAISE EXCEPTION 'AD47 needs AD45 and AD46 first (desk.fadm_key_head, desk.key_head_put, desk.key_refuse, desk.keylog_signed_head)' USING ERRCODE = 'P0BD0';
  END IF;
END $pf$;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES ('key.headpq', 'info', 'B12 AD47: the post-quantum (ML-DSA-65) signature of a key log head was stored (size and key ids only)')
ON CONFLICT (kind) DO NOTHING;

CREATE TABLE IF NOT EXISTS desk.fadm_key_pq_signer (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  pq_key_id text   NOT NULL UNIQUE CHECK (pq_key_id ~ '^[0-9a-f]{16}$'),
  pub       bytea  NOT NULL UNIQUE CHECK (octet_length(pub) = 1952),
  alg       text   NOT NULL DEFAULT 'ml-dsa-65' CHECK (alg = 'ml-dsa-65'),
  first_seen timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE OR REPLACE FUNCTION desk.key_pq_signer_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog AS $f$
BEGIN NEW.pq_key_id := substr(encode(sha256(NEW.pub), 'hex'), 1, 16); NEW.alg := 'ml-dsa-65'; NEW.first_seen := clock_timestamp(); RETURN NEW; END $f$;
DROP TRIGGER IF EXISTS key_pq_signer_guard ON desk.fadm_key_pq_signer;
CREATE TRIGGER key_pq_signer_guard BEFORE INSERT ON desk.fadm_key_pq_signer FOR EACH ROW EXECUTE FUNCTION desk.key_pq_signer_guard();
DO $p$ BEGIN
  ALTER TABLE desk.fadm_key_pq_signer ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_key_pq_signer FORCE ROW LEVEL SECURITY; REVOKE ALL ON desk.fadm_key_pq_signer FROM PUBLIC;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_key_pq_signer' AND policyname = 'p_key_none') THEN CREATE POLICY p_key_none ON desk.fadm_key_pq_signer FOR ALL USING (false) WITH CHECK (false); END IF;
  DROP TRIGGER IF EXISTS key_frozen ON desk.fadm_key_pq_signer; CREATE TRIGGER key_frozen BEFORE UPDATE OR DELETE ON desk.fadm_key_pq_signer FOR EACH ROW EXECUTE FUNCTION desk.ledger_checkpoint_frozen();
  DROP TRIGGER IF EXISTS key_frozen_t ON desk.fadm_key_pq_signer; CREATE TRIGGER key_frozen_t BEFORE TRUNCATE ON desk.fadm_key_pq_signer FOR EACH STATEMENT EXECUTE FUNCTION desk.ledger_checkpoint_frozen();
END $p$;

CREATE TABLE IF NOT EXISTS desk.fadm_key_head_pq (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  head_id   bigint NOT NULL REFERENCES desk.fadm_key_head (id),
  tree_size bigint NOT NULL CHECK (tree_size >= 1),
  ed_key_id text   NOT NULL CHECK (ed_key_id ~ '^[0-9a-f]{16}$'),
  pq_key_id text   NOT NULL REFERENCES desk.fadm_key_pq_signer (pq_key_id),
  pq_sig    bytea  NOT NULL CHECK (octet_length(pq_sig) = 3309),
  signed_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (tree_size, ed_key_id, pq_key_id)
);
CREATE INDEX IF NOT EXISTS fadm_key_head_pq_head ON desk.fadm_key_head_pq (head_id);
DO $p$ BEGIN
  ALTER TABLE desk.fadm_key_head_pq ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_key_head_pq FORCE ROW LEVEL SECURITY; REVOKE ALL ON desk.fadm_key_head_pq FROM PUBLIC;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_key_head_pq' AND policyname = 'p_key_none') THEN CREATE POLICY p_key_none ON desk.fadm_key_head_pq FOR ALL USING (false) WITH CHECK (false); END IF;
  DROP TRIGGER IF EXISTS key_frozen ON desk.fadm_key_head_pq; CREATE TRIGGER key_frozen BEFORE UPDATE OR DELETE ON desk.fadm_key_head_pq FOR EACH ROW EXECUTE FUNCTION desk.ledger_checkpoint_frozen();
  DROP TRIGGER IF EXISTS key_frozen_t ON desk.fadm_key_head_pq; CREATE TRIGGER key_frozen_t BEFORE TRUNCATE ON desk.fadm_key_head_pq FOR EACH STATEMENT EXECUTE FUNCTION desk.ledger_checkpoint_frozen();
END $p$;

-- the FIPS 204 context string both signer and kernel use (domain separation from the device proofs and every other ML-DSA use)
CREATE OR REPLACE FUNCTION desk.key_pq_context() RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $f$ SELECT 'anexo-desk-keylog-v1'::text $f$;
COMMENT ON FUNCTION desk.key_pq_context() IS 'AD47: the FIPS 204 context string of the key log head signature; the Rust signer and the kernel carry the same text.';

CREATE OR REPLACE FUNCTION desk.key_pq_signer_register(p_pub bytea) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE kid text;
BEGIN
  IF p_pub IS NULL OR octet_length(p_pub) <> 1952 THEN RETURN desk.key_refuse('bad_pub'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_key_pq_signer'));
  IF EXISTS (SELECT 1 FROM desk.fadm_key_pq_signer WHERE pub = p_pub) THEN RETURN 'already'; END IF;
  INSERT INTO desk.fadm_key_pq_signer (pq_key_id, pub) VALUES ('0000000000000000', p_pub) RETURNING pq_key_id INTO kid;
  PERFORM desk.fadm_audit(NULL, 'key.headpq', jsonb_build_object('registered_pq_key_id', kid));
  RETURN 'recorded';
END $f$;
COMMENT ON FUNCTION desk.key_pq_signer_register(bytea) IS 'AD47: IDEMPOTENT (the same key twice answers already, under an advisory lock): record a public ML-DSA-65 signing key of the Desk (exactly 1952 bytes); its id is derived. Closed words recorded, already, bad_pub.';

CREATE OR REPLACE FUNCTION desk.key_pq_signers() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT COALESCE(jsonb_agg(jsonb_build_object('key_id', s.pq_key_id, 'alg', s.alg, 'first_seen', s.first_seen) ORDER BY s.id), '[]'::jsonb) FROM desk.fadm_key_pq_signer s
$f$;
COMMENT ON FUNCTION desk.key_pq_signers() IS 'AD47: every post-quantum signing key id the Desk ever used, oldest first (a swapped key is a new entry).';

CREATE OR REPLACE FUNCTION desk.key_head_pq_put(p_size bigint, p_ed_key_id text, p_pq_key_id text, p_sig bytea) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' SET lock_timeout = '2s' AS $f$
DECLARE hid bigint;
BEGIN
  IF p_size IS NULL OR p_size < 1 THEN RETURN desk.key_refuse('bad_size'); END IF;
  IF p_ed_key_id IS NULL OR p_ed_key_id !~ '^[0-9a-f]{16}$' OR p_pq_key_id IS NULL OR p_pq_key_id !~ '^[0-9a-f]{16}$' THEN RETURN desk.key_refuse('bad_key'); END IF;
  IF p_sig IS NULL OR octet_length(p_sig) <> 3309 THEN RETURN desk.key_refuse('bad_sig'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_key_head_pq'));
  SELECT id INTO hid FROM desk.fadm_key_head WHERE tree_size = p_size AND key_id = p_ed_key_id;
  IF hid IS NULL THEN RETURN desk.key_refuse('no_head'); END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_key_pq_signer WHERE pq_key_id = p_pq_key_id) THEN RETURN desk.key_refuse('unknown_pq_key'); END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_key_head_pq WHERE tree_size = p_size AND ed_key_id = p_ed_key_id AND pq_key_id = p_pq_key_id) THEN RETURN 'already'; END IF;
  INSERT INTO desk.fadm_key_head_pq (head_id, tree_size, ed_key_id, pq_key_id, pq_sig) VALUES (hid, p_size, p_ed_key_id, p_pq_key_id, p_sig);
  PERFORM desk.fadm_audit(NULL, 'key.headpq', jsonb_build_object('tree_size', p_size, 'ed_key_id', p_ed_key_id, 'pq_key_id', p_pq_key_id));
  RETURN 'recorded';
END $f$;
COMMENT ON FUNCTION desk.key_head_pq_put(bigint, text, text, bytea) IS 'AD47: store the ML-DSA-65 signature over the body of an EXISTING head. Closed words recorded, already, bad_size, bad_key, bad_sig, no_head, unknown_pq_key. SQL binds it to the real head row; the signature itself is checked in Rust and in the kernel.';

CREATE OR REPLACE FUNCTION desk.keylog_signed_head_hybrid() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE j jsonb; q record;
BEGIN
  j := desk.keylog_signed_head();
  IF j ->> 'state' <> 'ok' THEN RETURN j; END IF;
  SELECT p.pq_key_id, p.pq_sig INTO q FROM desk.fadm_key_head_pq p WHERE p.tree_size = (j ->> 'tree_size')::bigint AND p.ed_key_id = j ->> 'key_id' ORDER BY p.id DESC LIMIT 1;
  IF q.pq_key_id IS NULL THEN RETURN j || jsonb_build_object('pq', 'none'); END IF;
  RETURN j || jsonb_build_object('pq', jsonb_build_object('alg', 'ml-dsa-65', 'key_id', q.pq_key_id, 'ctx', desk.key_pq_context(), 'sig_b64', replace(replace(encode(q.pq_sig, 'base64'), E'\n', ''), E'\r', '')));
END $f$;
COMMENT ON FUNCTION desk.keylog_signed_head_hybrid() IS 'AD47: the newest signed head (AD46) plus its ML-DSA-65 half: pq = {alg, key_id, ctx, sig_b64 without line breaks} or the word none.';

CREATE OR REPLACE FUNCTION desk.keylog_pq_audit() RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
DECLARE hs bigint; withpq bigint; nopq bigint; bad bigint; r jsonb;
BEGIN
  SELECT count(*) INTO hs FROM desk.fadm_key_head;
  SELECT count(DISTINCT head_id) INTO withpq FROM desk.fadm_key_head_pq;
  nopq := hs - withpq;
  SELECT count(*) INTO bad FROM desk.fadm_key_head_pq p WHERE octet_length(p.pq_sig) <> 3309 OR p.pq_key_id !~ '^[0-9a-f]{16}$' OR NOT EXISTS (SELECT 1 FROM desk.fadm_key_head h WHERE h.id = p.head_id AND h.tree_size = p.tree_size AND h.key_id = p.ed_key_id);
  r := jsonb_build_object('heads', hs, 'heads_with_pq', withpq, 'heads_without_pq', nopq, 'pq_rows_bad', bad);
  PERFORM desk.fadm_audit(NULL, 'key.audit', jsonb_build_object('heads', hs, 'without_pq', nopq, 'bad', bad));
  RETURN r;
END $f$;
COMMENT ON FUNCTION desk.keylog_pq_audit() IS 'AD47: how many heads carry no post-quantum half and how many post-quantum rows do not match their head; writes one ledger line (counts only).';

REVOKE ALL ON FUNCTION desk.key_pq_context() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.key_pq_signer_register(bytea) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.key_pq_signers() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.key_head_pq_put(bigint, text, text, bytea) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.keylog_signed_head_hybrid() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.keylog_pq_audit() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  GRANT EXECUTE ON FUNCTION desk.key_pq_context() TO desk_app; GRANT EXECUTE ON FUNCTION desk.key_pq_signer_register(bytea) TO desk_app; GRANT EXECUTE ON FUNCTION desk.key_pq_signers() TO desk_app; GRANT EXECUTE ON FUNCTION desk.key_head_pq_put(bigint, text, text, bytea) TO desk_app; GRANT EXECUTE ON FUNCTION desk.keylog_signed_head_hybrid() TO desk_app; GRANT EXECUTE ON FUNCTION desk.keylog_pq_audit() TO desk_app;
END IF; END $g$;

-- SELFTEST (rolled back)
CREATE FUNCTION pg_temp.ad47_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD47 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE loc text; hd jsonb; j jsonb; a jsonb; ok boolean; sig bytea := decode(repeat('7a', 3309), 'hex'); kid text := repeat('d', 16); pub1 bytea := decode(repeat('11', 1952), 'hex'); pub2 bytea := decode(repeat('22', 1952), 'hex'); pid text; pid2 text; lines0 bigint; size0 bigint;
BEGIN
  SELECT local_part INTO loc FROM desk.fadm_address WHERE kind = 'mailbox' AND visibility <> 'private' ORDER BY local_part DESC LIMIT 1;
  PERFORM pg_temp.ad47_ok(loc IS NOT NULL, 'one company mailbox is needed');
  PERFORM pg_temp.ad47_ok(desk.key_pq_context() = 'anexo-desk-keylog-v1', 'the context string is the agreed one');
  pid := substr(encode(sha256(pub1), 'hex'), 1, 16); pid2 := substr(encode(sha256(pub2), 'hex'), 1, 16);
  PERFORM pg_temp.ad47_ok(desk.key_pq_signer_register(NULL) = 'bad_pub' AND desk.key_pq_signer_register(decode('aabb', 'hex')) = 'bad_pub', 'a public key that is not exactly 1952 bytes is refused');
  PERFORM pg_temp.ad47_ok(desk.key_pq_signer_register(pub1) = 'recorded', 'a signing key is registered');
  PERFORM pg_temp.ad47_ok(desk.key_pq_signer_register(pub1) = 'already', 'registering it again answers already');
  PERFORM pg_temp.ad47_ok((SELECT pq_key_id FROM desk.fadm_key_pq_signer WHERE pub = pub1) = pid AND desk.key_pq_signers() @> jsonb_build_array(jsonb_build_object('key_id', pid, 'alg', 'ml-dsa-65')), 'the key id is derived from the key and listed');
  PERFORM pg_temp.ad47_ok(desk.key_pq_signer_register(pub2) = 'recorded', 'a second signing key is accepted');
  PERFORM pg_temp.ad47_ok(jsonb_array_length(desk.key_pq_signers()) >= 2, 'a second signing key is a new entry in the list');
  PERFORM pg_temp.ad47_ok(desk.key_head_pq_put(1, kid, pid, sig) = 'no_head' AND desk.key_head_pq_put(0, kid, pid, sig) = 'bad_size' AND desk.key_head_pq_put(NULL, kid, pid, sig) = 'bad_size', 'a size with no head and a bad size are refused');
  PERFORM pg_temp.ad47_ok(desk.key_event_add(loc, 'publish', 'v6_pqc', repeat('3', 40), decode(repeat('ab', 120), 'hex')) = 'ok', 'a key event for the selftest');
  hd := desk.keylog_head(); size0 := (hd ->> 'tree_size')::bigint;
  PERFORM pg_temp.ad47_ok(desk.key_head_put(size0, kid, decode(repeat('55', 64), 'hex')) IN ('recorded', 'already'), 'a classical head for the selftest');
  j := desk.keylog_signed_head_hybrid();
  PERFORM pg_temp.ad47_ok(j ->> 'state' = 'ok' AND j ->> 'pq' = 'none', 'a head with no post-quantum half is shown as none, never as hybrid');
  PERFORM pg_temp.ad47_ok(desk.key_head_pq_put(size0, 'zz', pid, sig) = 'bad_key' AND desk.key_head_pq_put(size0, kid, 'short', sig) = 'bad_key', 'bad key ids are refused');
  PERFORM pg_temp.ad47_ok(desk.key_head_pq_put(size0, kid, pid, decode(repeat('7a', 64), 'hex')) = 'bad_sig' AND desk.key_head_pq_put(size0, kid, pid, NULL) = 'bad_sig' AND desk.key_head_pq_put(size0, kid, pid, decode(repeat('7a', 3310), 'hex')) = 'bad_sig', 'a signature that is not exactly 3309 bytes is refused');
  PERFORM pg_temp.ad47_ok(desk.key_head_pq_put(size0, repeat('0', 16), pid, sig) = 'no_head', 'a post-quantum signature for a head of another Ed25519 key is refused');
  a := desk.keylog_pq_audit();
  PERFORM pg_temp.ad47_ok((a ->> 'heads_without_pq')::bigint >= 1 AND (a ->> 'pq_rows_bad')::bigint = 0, 'the audit counts the head without a post-quantum half: ' || a::text);
  PERFORM pg_temp.ad47_ok(desk.key_head_pq_put(size0, kid, pid, sig) = 'recorded', 'the post-quantum half of the head is stored');
  PERFORM pg_temp.ad47_ok(desk.key_head_pq_put(size0, kid, pid, sig) = 'already', 'storing it twice answers already');
  j := desk.keylog_signed_head_hybrid();
  PERFORM pg_temp.ad47_ok(j #>> '{pq,alg}' = 'ml-dsa-65' AND j #>> '{pq,key_id}' = pid AND j #>> '{pq,ctx}' = desk.key_pq_context(), 'the hybrid head carries the algorithm, key id and context');
  PERFORM pg_temp.ad47_ok(length(decode(j #>> '{pq,sig_b64}', 'base64')) = 3309 AND position(E'\n' in j #>> '{pq,sig_b64}') = 0, 'the signature comes back as one line of base64 with exactly 3309 bytes');
  PERFORM pg_temp.ad47_ok(j ->> 'body' = desk.key_head_body(size0, decode(j ->> 'root_b64', 'base64')), 'the body both signatures cover is the derived C2SP body');
  a := desk.keylog_pq_audit();
  PERFORM pg_temp.ad47_ok((a ->> 'pq_rows_bad')::bigint = 0 AND (a ->> 'heads_with_pq')::bigint >= 1, 'after storing, the audit sees the post-quantum half: ' || a::text);
  SELECT count(*) INTO lines0 FROM desk.fadm_ledger WHERE kind = 'key.headpq';
  PERFORM pg_temp.ad47_ok(desk.key_head_pq_put(size0, kid, repeat('f', 16), sig) = 'unknown_pq_key', 'a post-quantum key that was never registered is refused');
  PERFORM pg_temp.ad47_ok(desk.key_head_pq_put(size0, kid, pid2, sig) = 'recorded', 'a second registered key can also sign the same head');
  PERFORM pg_temp.ad47_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'key.headpq') = lines0 + 1, 'every stored half is exactly one ledger line');
  PERFORM pg_temp.ad47_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'key.headpq' AND detail::text LIKE '%7a7a7a%'), 'the ledger holds key ids and sizes only, never a signature');
  ok := false; BEGIN UPDATE desk.fadm_key_head_pq SET pq_sig = decode(repeat('00', 3309), 'hex'); EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  PERFORM pg_temp.ad47_ok(ok, 'post-quantum halves stay append-only');
  PERFORM pg_temp.ad47_ok((SELECT count(*) FROM pg_proc WHERE oid IN ('desk.key_head_pq_put(bigint,text,text,bytea)'::regprocedure, 'desk.keylog_signed_head_hybrid()'::regprocedure, 'desk.keylog_pq_audit()'::regprocedure, 'desk.key_pq_signer_register(bytea)'::regprocedure, 'desk.key_pq_signers()'::regprocedure) AND prosecdef AND proconfig::text LIKE '%search_path%') = 5, 'the five doors are SECURITY DEFINER with a pinned search_path');
  PERFORM pg_temp.ad47_ok(NOT has_function_privilege('public', 'desk.key_head_pq_put(bigint,text,text,bytea)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.keylog_signed_head_hybrid()', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.keylog_pq_audit()', 'EXECUTE') AND NOT has_table_privilege('public', 'desk.fadm_key_head_pq', 'SELECT'), 'PUBLIC runs none of them and reads no table');
  ok := false; BEGIN UPDATE desk.fadm_key_pq_signer SET pub = decode(repeat('33', 1952), 'hex'); EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  PERFORM pg_temp.ad47_ok(ok, 'the signer key list stays append-only');
  PERFORM pg_temp.ad47_ok(NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR (has_function_privilege('desk_app', 'desk.key_head_pq_put(bigint,text,text,bytea)', 'EXECUTE') AND NOT has_table_privilege('desk_app', 'desk.fadm_key_head_pq', 'SELECT') AND NOT has_table_privilege('desk_app', 'desk.fadm_key_head_pq', 'INSERT')), 'the app role runs the doors only');
  PERFORM pg_temp.ad47_ok(desk.fadm_ledger_verify(), 'the ledger chain verifies');
  RAISE EXCEPTION 'AD47 selftest passed, rolling back' USING ERRCODE = 'P0BD7';
EXCEPTION WHEN SQLSTATE 'P0BD7' THEN RAISE NOTICE 'AD47 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;
