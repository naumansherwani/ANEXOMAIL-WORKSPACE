
-- E215 (phase BL-29CC1-F4 part F4-OPEN-2 "S1 receipt", SIDE: FOUNDER, his word 3 Dec 2026: "F4-OPEN-2 ... SHURU KERO CODES ADVANCE LEVEL"): a SIGNED RECEIPT with an RFC 9162 INCLUSION PROOF for every money matter that reached the Anexomail Command Center OS.
-- =====================================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E210 (fbridge_mth, fbridge_path, fbridge_inclusion_verify = the RFC 9162 functions this file REUSES, fbridge_key with its live key, fbridge_append_only, the file style), E212 (public.fbridge_esc_outbox and fbridge_esc_event: the sent event with its case number is the ONLY thing a receipt may be issued for), E213 (the rights block and selftest style), E102 (public.founder_audit_append), E203 (public.fvault_is_founder).
-- ADVANCE-RESEARCH: [BL-29CC1-F4 F4-OPEN-2] docs/claude/F4-BL-29CC1-FEATURE-CHECKLIST-03DEC.md (F4-28..41) + docs/claude/BLUEPRINT-ABC-01NOV.md (F4-OPEN-2 WEB SEARCH RESULT, 3 Dec 2026) + tech-contracts/CURRENT.md "F4-OPEN-2 CONTRACT". WEB SEARCH: RFC 9942 COSE Receipts (June 2026) / IETF SCITT: a receipt is a signed statement that a record is in the log, carrying the signed tree size and root plus the RFC 9162 inclusion path, so anyone verifies it offline with only the signer public key; RFC 9162 section 2.1.3.2 verifier; LAMPS composite rule (both signatures must verify). RULE 52 HYBRID: the Rust founder reader signs every receipt note with Ed25519 AND ML-DSA-65 (own FIPS 204 context); this SQL stores the SHA-256 of both signatures, never a signature.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E215.sql
-- WHAT IT ADDS: public.fbridge_receipt (append-only, forced RLS, SHA-256 hash-chained, one row per delivered escalation), public.fbridge_receipt_attest (append-only hybrid attestation digests), fbridge_receipt_hash (domain separated, length prefixed), doors fbridge_receipt_issue, fbridge_receipt_proof (RFC 9162 Merkle root + inclusion path, checked before it answers), fbridge_receipt_attest, fbridge_receipt_audit, selftest fbridge_receipt_selftest().
-- WHAT IT NEVER DOES: it never stores a note, a company text, a signature or a key (rows hold the request id, the payload SHA-256, the case number, numbers and times); it never changes E210, E211, E212 or E213 or any outbox row; it never calls the Desk.
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the doors only; PUBLIC, anon and authenticated have nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the tree is over the receipts of THIS founder (one chain); the signatures are made and checked in Rust (SQL cannot verify ML-DSA); a receipt proves the founder side recorded that the Command Center answered with that case number, it does not prove what the Desk did afterwards.
-- =====================================================================================================================================================================================================

-- 1) THE RECEIPTS (append-only, hash-chained) ----------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_receipt (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  outbox_id      bigint NOT NULL UNIQUE REFERENCES public.fbridge_esc_outbox (id),
  request_id     text NOT NULL UNIQUE CHECK (request_id ~ '^[A-Za-z0-9_-]{16,64}$'),
  payload_sha256 bytea NOT NULL CHECK (octet_length(payload_sha256) = 32),
  case_no        text NOT NULL CHECK (case_no ~ '^[A-Za-z0-9_-]{3,40}$'),
  target_minutes integer NOT NULL CHECK (target_minutes BETWEEN 1 AND 100000),
  due_at         bigint NOT NULL CHECK (due_at > 0),
  sent_at        timestamptz NOT NULL,
  at             timestamptz NOT NULL DEFAULT clock_timestamp(),
  prev_hash      bytea CHECK (prev_hash IS NULL OR octet_length(prev_hash) = 32),
  row_hash       bytea NOT NULL CHECK (octet_length(row_hash) = 32)
);
CREATE TABLE IF NOT EXISTS public.fbridge_receipt_attest (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  receipt_id    bigint NOT NULL REFERENCES public.fbridge_receipt (id),
  tree_size     bigint NOT NULL CHECK (tree_size >= 1),
  root          bytea NOT NULL CHECK (octet_length(root) = 32),
  key_id        text NOT NULL REFERENCES public.fbridge_key (key_id),
  ed_sig_digest bytea NOT NULL CHECK (octet_length(ed_sig_digest) = 32),   -- SHA-256 of the Ed25519 signature over the receipt note (the signature itself is only in the receipt file)
  pq_sig_digest bytea NOT NULL CHECK (octet_length(pq_sig_digest) = 32),   -- SHA-256 of the ML-DSA-65 signature over the same note
  at            timestamptz NOT NULL DEFAULT clock_timestamp(),
  CHECK (ed_sig_digest <> pq_sig_digest),
  UNIQUE (receipt_id, tree_size, key_id)
);

-- the row hash: domain separation (label + version), a length prefix on every text field, fixed binary parts, so two different rows can never share one byte string
CREATE OR REPLACE FUNCTION public.fbridge_receipt_hash(p_prev bytea, p_request_id text, p_payload bytea, p_case_no text, p_target integer, p_due bigint, p_sent timestamptz) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(convert_to('anexo-fbridge-receipt-v1', 'UTF8') || '\x00'::bytea || coalesce(p_prev, ''::bytea) || '\x00'::bytea
    || convert_to(length(p_request_id)::text || ':' || p_request_id, 'UTF8') || '\x00'::bytea || p_payload || '\x00'::bytea
    || convert_to(length(p_case_no)::text || ':' || p_case_no, 'UTF8') || '\x00'::bytea
    || convert_to(p_target::text || '|' || p_due::text || '|' || extract(epoch FROM p_sent)::text, 'UTF8'))
$f$;
CREATE OR REPLACE FUNCTION public.fbridge_receipt_chain() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
DECLARE p bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('fbridge_receipt'));   -- one writer: two writers can never share one prev_hash
  SELECT row_hash INTO p FROM public.fbridge_receipt ORDER BY id DESC LIMIT 1;
  NEW.prev_hash := p;
  NEW.row_hash := public.fbridge_receipt_hash(p, NEW.request_id, NEW.payload_sha256, NEW.case_no, NEW.target_minutes, NEW.due_at, NEW.sent_at);
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fbridge_receipt_chain_tr ON public.fbridge_receipt;
CREATE TRIGGER fbridge_receipt_chain_tr BEFORE INSERT ON public.fbridge_receipt FOR EACH ROW EXECUTE FUNCTION public.fbridge_receipt_chain();

DO $t$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['fbridge_receipt', 'fbridge_receipt_attest'] LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE public.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON public.%I', t || '_ro', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.fbridge_append_only()', t || '_ro', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON public.%I', t || '_tr', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE TRUNCATE ON public.%I FOR EACH STATEMENT EXECUTE FUNCTION public.fbridge_append_only()', t || '_tr', t);
    EXECUTE format('REVOKE ALL ON TABLE public.%I FROM PUBLIC, anon, authenticated, service_role', t);
  END LOOP;
END $t$;

-- 2) DOORS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- ISSUE: a receipt exists only for a request with a SENT event (a case number came back); asking again returns the SAME receipt
CREATE OR REPLACE FUNCTION public.fbridge_receipt_issue(p_uid uuid, p_request_id text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '10s' AS $f$
DECLARE o public.fbridge_esc_outbox; s public.fbridge_esc_event; r public.fbridge_receipt;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_request_id IS NULL OR p_request_id !~ '^[A-Za-z0-9_-]{16,64}$' THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT * INTO o FROM public.fbridge_esc_outbox WHERE request_id = p_request_id;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'no_such_request'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('fbridge_receipt'));
  SELECT * INTO r FROM public.fbridge_receipt WHERE outbox_id = o.id;
  IF FOUND THEN RETURN jsonb_build_object('why', 'ok', 'receipt_id', r.id, 'issued_now', false); END IF;
  SELECT * INTO s FROM public.fbridge_esc_event WHERE outbox_id = o.id AND kind = 'sent' ORDER BY id LIMIT 1;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'not_delivered'); END IF;
  INSERT INTO public.fbridge_receipt (outbox_id, request_id, payload_sha256, case_no, target_minutes, due_at, sent_at) VALUES (o.id, o.request_id, o.payload_sha256, s.case_no, s.target_minutes, s.due_at, s.at) RETURNING * INTO r;
  PERFORM public.founder_audit_append(p_uid, 'bridge.receipt', 'bridge', 'founder receipt issued for a delivered escalation, case number only', jsonb_build_object('what', 'issued', 'case_no', r.case_no));
  RETURN jsonb_build_object('why', 'ok', 'receipt_id', r.id, 'issued_now', true);
END $f$;

-- PROOF: the receipt fields, the leaf (= its row hash), the RFC 9162 tree over ALL receipts (size, root) and the inclusion path; the path is verified here (2.1.3.2) BEFORE the door answers
CREATE OR REPLACE FUNCTION public.fbridge_receipt_proof(p_uid uuid, p_request_id text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '15s' AS $f$
DECLARE i jsonb; r public.fbridge_receipt; leaves bytea[]; n integer; root bytea; path bytea[]; h bytea; prf jsonb := '[]'::jsonb; idx integer; ok boolean;
BEGIN
  i := public.fbridge_receipt_issue(p_uid, p_request_id);
  IF i ->> 'why' <> 'ok' THEN RETURN jsonb_build_object('why', i ->> 'why'); END IF;
  SELECT * INTO r FROM public.fbridge_receipt WHERE id = (i ->> 'receipt_id')::bigint;
  SELECT array_agg(row_hash ORDER BY id) INTO leaves FROM public.fbridge_receipt;
  n := coalesce(array_length(leaves, 1), 0);
  IF n < 1 OR n > 50000 THEN RETURN jsonb_build_object('why', 'no_such_tree'); END IF;
  SELECT count(*) - 1 INTO idx FROM public.fbridge_receipt WHERE id <= r.id;
  root := public.fbridge_mth(leaves);
  path := public.fbridge_path(idx, leaves);
  FOREACH h IN ARRAY path LOOP prf := prf || to_jsonb(encode(h, 'hex')); END LOOP;
  ok := public.fbridge_inclusion_verify(r.row_hash, idx, n, prf, root);
  IF NOT ok THEN RETURN jsonb_build_object('why', 'proof_failed'); END IF;
  RETURN jsonb_build_object('why', 'ok', 'receipt_id', r.id, 'request_id', r.request_id, 'payload_sha256', encode(r.payload_sha256, 'hex'), 'case_no', r.case_no, 'target_minutes', r.target_minutes, 'due_at', r.due_at,
    'sent_at', extract(epoch FROM r.sent_at)::bigint, 'issued_at', extract(epoch FROM r.at)::bigint, 'leaf', encode(r.row_hash, 'hex'), 'index', idx, 'size', n, 'root', encode(root, 'hex'), 'proof', prf, 'verified', true);
END $f$;

-- ATTEST: the Rust reader signed the receipt note with BOTH algorithms; SQL keeps the two digests (one per receipt, tree size and key; the key must be live)
CREATE OR REPLACE FUNCTION public.fbridge_receipt_attest(p_uid uuid, p_receipt_id bigint, p_size bigint, p_root bytea, p_key_id text, p_ed_sig_digest bytea, p_pq_sig_digest bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_receipt_id IS NULL OR p_size IS NULL OR p_size < 1 OR p_root IS NULL OR p_key_id IS NULL OR p_ed_sig_digest IS NULL OR p_pq_sig_digest IS NULL
     OR octet_length(p_root) <> 32 OR octet_length(p_ed_sig_digest) <> 32 OR octet_length(p_pq_sig_digest) <> 32 OR p_ed_sig_digest = p_pq_sig_digest THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT EXISTS (SELECT 1 FROM public.fbridge_receipt WHERE id = p_receipt_id) THEN RETURN jsonb_build_object('why', 'no_receipt'); END IF;
  IF NOT EXISTS (SELECT 1 FROM public.fbridge_key WHERE key_id = p_key_id AND retired_at IS NULL) THEN RETURN jsonb_build_object('why', 'key'); END IF;
  IF p_size > (SELECT count(*) FROM public.fbridge_receipt) THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF EXISTS (SELECT 1 FROM public.fbridge_receipt_attest WHERE receipt_id = p_receipt_id AND tree_size = p_size AND key_id = p_key_id) THEN RETURN jsonb_build_object('why', 'exists'); END IF;
  INSERT INTO public.fbridge_receipt_attest (receipt_id, tree_size, root, key_id, ed_sig_digest, pq_sig_digest) VALUES (p_receipt_id, p_size, p_root, p_key_id, p_ed_sig_digest, p_pq_sig_digest);
  RETURN jsonb_build_object('why', 'ok');
END $f$;

-- AUDIT: recompute every row hash and every link; every attested root must equal the root of the tree of that size today
CREATE OR REPLACE FUNCTION public.fbridge_receipt_audit(p_uid uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '30s' AS $f$
DECLARE bad bigint; a record; leaves bytea[]; bad_att bigint;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  SELECT c.id INTO bad FROM (SELECT p.id, p.row_hash, p.prev_hash, lag(p.row_hash) OVER (ORDER BY p.id) AS before, p.request_id, p.payload_sha256, p.case_no, p.target_minutes, p.due_at, p.sent_at FROM public.fbridge_receipt p) c
   WHERE c.prev_hash IS DISTINCT FROM c.before OR c.row_hash <> public.fbridge_receipt_hash(c.before, c.request_id, c.payload_sha256, c.case_no, c.target_minutes, c.due_at, c.sent_at) ORDER BY c.id LIMIT 1;
  SELECT array_agg(row_hash ORDER BY id) INTO leaves FROM public.fbridge_receipt;
  FOR a IN SELECT id, tree_size, root FROM public.fbridge_receipt_attest ORDER BY id LOOP
    IF a.tree_size > coalesce(array_length(leaves, 1), 0) OR a.root IS DISTINCT FROM public.fbridge_mth(leaves[1:a.tree_size::integer]) THEN bad_att := a.id; EXIT; END IF;
  END LOOP;
  RETURN jsonb_build_object('why', 'ok', 'receipts', (SELECT count(*) FROM public.fbridge_receipt), 'attestations', (SELECT count(*) FROM public.fbridge_receipt_attest), 'first_bad_receipt', bad, 'first_bad_attestation', bad_att, 'ok', bad IS NULL AND bad_att IS NULL);
END $f$;

-- 3) RIGHTS -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DO $g$ DECLARE f text; BEGIN
  FOREACH f IN ARRAY ARRAY['public.fbridge_receipt_hash(bytea,text,bytea,text,integer,bigint,timestamptz)', 'public.fbridge_receipt_issue(uuid,text)', 'public.fbridge_receipt_proof(uuid,text)', 'public.fbridge_receipt_attest(uuid,bigint,bigint,bytea,text,bytea,bytea)', 'public.fbridge_receipt_audit(uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
  END LOOP;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    GRANT EXECUTE ON FUNCTION public.fbridge_receipt_issue(uuid,text), public.fbridge_receipt_proof(uuid,text), public.fbridge_receipt_attest(uuid,bigint,bigint,bytea,text,bytea,bytea), public.fbridge_receipt_audit(uuid) TO service_role;
  END IF;
END $g$;

-- 4) SELFTEST (rolled back; P0BF8 = success) ----------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_receipt_selftest() RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public AS $t$
DECLARE fu uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); kid text := 'k215-' || substr(sfx, 1, 12); rid text[] := ARRAY['r215a' || substr(sfx, 1, 14), 'r215b' || substr(sfx, 1, 14), 'r215c' || substr(sfx, 1, 14), 'r215d' || substr(sfx, 1, 14)];
        oid bigint; r jsonb; r1 jsonb; r3 jsonb; ok boolean; i integer; fa bytea := sha256('a'::bytea); fb bytea := sha256('b'::bytea); fc bytea := sha256('c'::bytea); before_n bigint;
BEGIN
  BEGIN
    SELECT user_id INTO fu FROM public.founder_accounts ORDER BY user_id LIMIT 1;
    IF fu IS NULL THEN RAISE EXCEPTION 'E215 selftest: needs a founder account (E102)'; END IF;
    SELECT count(*) INTO before_n FROM public.fbridge_receipt;
    IF public.fbridge_receipt_issue(gen_random_uuid(), rid[1]) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E215 selftest: a non-founder must not issue'; END IF;
    IF public.fbridge_receipt_issue(fu, 'short') ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E215 selftest: a bad request id must be refused'; END IF;
    IF public.fbridge_receipt_issue(fu, rid[1]) ->> 'why' <> 'no_such_request' THEN RAISE EXCEPTION 'E215 selftest: an unknown request must be refused'; END IF;
    -- a queued but undelivered request gets NO receipt
    IF public.fbridge_esc_queue(fu, rid[1], 'e215-test', 'other', 'normal', 'selftest') ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E215 selftest: the test request must queue'; END IF;
    IF public.fbridge_receipt_issue(fu, rid[1]) ->> 'why' <> 'not_delivered' THEN RAISE EXCEPTION 'E215 selftest: an undelivered request must get no receipt'; END IF;
    -- four delivered requests = four receipts
    FOR i IN 1..4 LOOP
      IF i > 1 THEN PERFORM public.fbridge_esc_queue(fu, rid[i], 'e215-test', 'other', 'normal', 'selftest'); END IF;
      SELECT id INTO oid FROM public.fbridge_esc_outbox WHERE request_id = rid[i];
      INSERT INTO public.fbridge_esc_event (outbox_id, kind, attempt_no, word, case_no, duplicate, target_minutes, due_at) VALUES (oid, 'sent', 1, 'ok', 'CASE-215-' || i, false, 60, 1900000000 + i);
      IF public.fbridge_receipt_issue(fu, rid[i]) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E215 selftest: a delivered request must get a receipt'; END IF;
    END LOOP;
    r1 := public.fbridge_receipt_proof(fu, rid[1]);
    IF r1 ->> 'why' <> 'ok' OR NOT (r1 ->> 'verified')::boolean OR (r1 ->> 'case_no') <> 'CASE-215-1' THEN RAISE EXCEPTION 'E215 selftest: the first receipt must carry a verified proof: %', r1; END IF;
    IF (r1 ->> 'size')::bigint <> before_n + 4 THEN RAISE EXCEPTION 'E215 selftest: the tree must hold every receipt'; END IF;
    -- asking again returns the SAME receipt
    IF (public.fbridge_receipt_issue(fu, rid[1]) ->> 'issued_now')::boolean OR (public.fbridge_receipt_issue(fu, rid[1]) ->> 'receipt_id') <> (r1 ->> 'receipt_id') THEN RAISE EXCEPTION 'E215 selftest: a second ask must return the same receipt'; END IF;
    r3 := public.fbridge_receipt_proof(fu, rid[4]);
    IF NOT (r3 ->> 'verified')::boolean OR (r3 ->> 'index')::bigint <> before_n + 3 OR r3 ->> 'root' <> r1 ->> 'root' THEN RAISE EXCEPTION 'E215 selftest: the newest receipt must verify in the same tree'; END IF;
    -- RFC 9162: the verifier accepts the right leaf and refuses a wrong leaf, a wrong index and a wrong root
    IF NOT public.fbridge_inclusion_verify(decode(r3 ->> 'leaf', 'hex'), (r3 ->> 'index')::bigint, (r3 ->> 'size')::bigint, r3 -> 'proof', decode(r3 ->> 'root', 'hex')) THEN RAISE EXCEPTION 'E215 selftest: the right leaf must verify'; END IF;
    IF public.fbridge_inclusion_verify(sha256('x'::bytea), (r3 ->> 'index')::bigint, (r3 ->> 'size')::bigint, r3 -> 'proof', decode(r3 ->> 'root', 'hex')) THEN RAISE EXCEPTION 'E215 selftest: a wrong leaf must not verify'; END IF;
    IF public.fbridge_inclusion_verify(decode(r3 ->> 'leaf', 'hex'), (r3 ->> 'index')::bigint - 1, (r3 ->> 'size')::bigint, r3 -> 'proof', decode(r3 ->> 'root', 'hex')) AND (r3 ->> 'index')::bigint > 0 THEN RAISE EXCEPTION 'E215 selftest: a wrong index must not verify'; END IF;
    IF public.fbridge_inclusion_verify(decode(r3 ->> 'leaf', 'hex'), (r3 ->> 'index')::bigint, (r3 ->> 'size')::bigint, r3 -> 'proof', fa) THEN RAISE EXCEPTION 'E215 selftest: a wrong root must not verify'; END IF;
    -- attestation: needs a live key, two different digests, a real size; one per receipt, size and key
    IF public.fbridge_receipt_attest(fu, (r1 ->> 'receipt_id')::bigint, (r1 ->> 'size')::bigint, decode(r1 ->> 'root', 'hex'), kid, fa, fb) ->> 'why' <> 'key' THEN RAISE EXCEPTION 'E215 selftest: an unknown key must be refused'; END IF;
    IF public.fbridge_key_register(fu, kid, fa, fc) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E215 selftest: the test key must register'; END IF;
    IF public.fbridge_receipt_attest(fu, (r1 ->> 'receipt_id')::bigint, (r1 ->> 'size')::bigint, decode(r1 ->> 'root', 'hex'), kid, fa, fa) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E215 selftest: equal digests must be refused'; END IF;
    IF public.fbridge_receipt_attest(fu, (r1 ->> 'receipt_id')::bigint, (r1 ->> 'size')::bigint + 5, decode(r1 ->> 'root', 'hex'), kid, fa, fb) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E215 selftest: a tree larger than the receipts must be refused'; END IF;
    IF public.fbridge_receipt_attest(fu, (r1 ->> 'receipt_id')::bigint, (r1 ->> 'size')::bigint, decode(r1 ->> 'root', 'hex'), kid, fa, fb) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E215 selftest: a good attestation must be stored'; END IF;
    IF public.fbridge_receipt_attest(fu, (r1 ->> 'receipt_id')::bigint, (r1 ->> 'size')::bigint, decode(r1 ->> 'root', 'hex'), kid, fa, fb) ->> 'why' <> 'exists' THEN RAISE EXCEPTION 'E215 selftest: a second attestation must be refused'; END IF;
    r := public.fbridge_receipt_audit(fu);
    IF NOT (r ->> 'ok')::boolean OR (r ->> 'receipts')::bigint < 4 THEN RAISE EXCEPTION 'E215 selftest: the audit must pass: %', r; END IF;
    -- a wrong attested root is caught by the audit (inserted directly, rolled back with the test)
    INSERT INTO public.fbridge_receipt_attest (receipt_id, tree_size, root, key_id, ed_sig_digest, pq_sig_digest) VALUES ((r1 ->> 'receipt_id')::bigint, 1, fc, kid, fa, fb);
    IF (public.fbridge_receipt_audit(fu) ->> 'ok')::boolean THEN RAISE EXCEPTION 'E215 selftest: a false attested root must fail the audit'; END IF;
    -- the tables cannot change
    ok := false; BEGIN UPDATE public.fbridge_receipt SET case_no = 'HACKED'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E215 selftest: a receipt must not change'; END IF;
    ok := false; BEGIN DELETE FROM public.fbridge_receipt_attest; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E215 selftest: an attestation must not be deleted'; END IF;
    RAISE EXCEPTION 'E215 SELFTEST PASSED' USING ERRCODE = 'P0BF8';
  EXCEPTION WHEN SQLSTATE 'P0BF8' THEN RETURN 'E215 selftest ALL RULES PASSED';
  END;
END $t$;
REVOKE ALL ON FUNCTION public.fbridge_receipt_selftest() FROM PUBLIC, anon, authenticated, service_role;
SELECT public.fbridge_receipt_selftest();
