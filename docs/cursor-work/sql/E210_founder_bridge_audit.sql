
-- E210 (phase BL-29CC1-F1, SIDE: FOUNDER, his order 1 Dec 2026 21:06 "RULE 52 HYBRID ADVANCE TECHNOLOGY KE BASED PE DUNIYA KI ADVANCE SQL EDIT KER KE LIKHO"): the FOUNDER's own audit of every crossing to the Admin Desk bridge (the Desk end, AD53, is GREEN). NEW file; nothing older is touched. FOUNDER tables only (fbridge_*), the founder key, NEVER a Desk table, Desk key or Desk code (Desk Isolation law).
-- =====================================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E102 (public.founder_audit + founder_audit_append, the one writer of the founder audit line), E203 (public.fvault_is_founder, file style: forced RLS, SECURITY DEFINER with a pinned search_path, service_role doors only), E208 (append-only guard + selftest rollback pattern this copies), and the Desk end AD53 (fadm_bridge_crossing, fadm_bridge_key: purpose words, key id, one-time nonce hash, created window 60 s / future 5 s, counts-only answer): this side matches that contract.
-- ADVANCE-RESEARCH: [BL-29CC1-F1] docs/claude/BLUEPRINT-ABC-01NOV.md (BL-29CC1-F1 WEB SEARCH RESULT, 1 Dec 2026) + tech-contracts/CURRENT.md "BL-29CC1-F1 FOUNDER CONTRACT". RULE 52 HYBRID: every crossing is signed by BOTH Ed25519 AND ML-DSA-65 (logical AND, never OR): the key row holds both fingerprints, the intent row holds the RFC 9421 signature-base digest + the digest of the hybrid signature pair, the answer is accepted only when the kernel verified BOTH signatures and the response echoes the request nonce (IETF WIMSE wimse-req-nonce). Audit structure: one hash chain per stream with domain separation (E210.v2), PLUS an RFC 9162 Merkle tree over the chain (leaf 0x00, node 0x01) with inclusion proofs and a verifier written exactly as RFC 9162 section 2.1.3.2, signed tree heads (hybrid attestation digests, copied outside the database by the Rust reader in F2), a head audit that recomputes every stored root. OWASP Logging: INTENT before the call, OUTCOME after, a stale intent closed as timeout.
-- WEB SEARCH 1 Dec 2026 (told to the gate, written next to the phase row): (a) IETF LAMPS composite ML-DSA (draft-ietf-lamps-pq-composite-sigs, the datatracker page lists it as RFC 10073): a composite signature is valid only if the ML-DSA signature AND the Ed25519 signature both verify, algorithm id-MLDSA65-Ed25519-SHA512, a fixed prefix + per-algorithm label gives domain separation: E210 keys carry exactly that algorithm name and the table refuses an ok answer unless both flags are true; (b) RFC 9162 sections 2.1.1 to 2.1.3.2: MTH, PATH and the inclusion verifier: written exactly in fbridge_mth / fbridge_path / fbridge_inclusion_verify.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E210.sql
-- WHAT IT ADDS: public.fbridge_key (hybrid key registry: key id + Ed25519 fingerprint + ML-DSA-65 fingerprint, retire once), public.fbridge_crossing (append-only, chain per stream, intent before / outcome after), public.fbridge_head (append-only Merkle tree heads), public.fbridge_head_attest (append-only hybrid attestation digests of a head), public.fbridge_verify_run (append-only verifier runs), 13 doors, selftest fbridge_selftest().
-- WHAT IT NEVER DOES: it never stores a count, a name, a subject, a mail, a key, a private value or a signature itself: rows hold words, ids, SHA-256 digests and times. It never calls the Desk: the Rust reader (BL-29CC1-F2) does, and only after fbridge_intent has written the row.
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the doors only; PUBLIC, anon and authenticated have nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the signatures are verified by the kernel in Rust (F2); SQL stores only the verified yes/no of each algorithm and the digests, it cannot verify ML-DSA itself. The copy of the signed head OUTSIDE the database is the Rust reader's job in F2 (open until then, listed in tech-contracts/CURRENT.md).
-- =====================================================================================================================================================================================================

-- 1) THE FOUNDER'S HYBRID BRIDGE KEYS (fingerprints only; retire once, never changed, never deleted) ------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_key (
  key_id         text PRIMARY KEY CHECK (key_id ~ '^[A-Za-z0-9_.:-]{3,64}$'),
  fp_ed25519     bytea NOT NULL CHECK (octet_length(fp_ed25519) = 32),
  fp_mldsa65     bytea NOT NULL CHECK (octet_length(fp_mldsa65) = 32),
  alg            text NOT NULL DEFAULT 'id-MLDSA65-Ed25519-SHA512' CHECK (alg = 'id-MLDSA65-Ed25519-SHA512'),   -- the composite algorithm of IETF LAMPS (a composite signature is valid only if BOTH components verify)
  at             timestamptz NOT NULL DEFAULT clock_timestamp(),
  retired_at     timestamptz,
  CHECK (fp_ed25519 <> fp_mldsa65)
);
CREATE OR REPLACE FUNCTION public.fbridge_key_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN
  IF TG_OP = 'DELETE' THEN RAISE EXCEPTION 'bridge keys are never deleted' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF OLD.retired_at IS NOT NULL OR NEW.retired_at IS NULL OR (NEW.key_id, NEW.fp_ed25519, NEW.fp_mldsa65, NEW.at) IS DISTINCT FROM (OLD.key_id, OLD.fp_ed25519, OLD.fp_mldsa65, OLD.at) THEN
    RAISE EXCEPTION 'a bridge key may only be retired, once' USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $f$;
CREATE OR REPLACE FUNCTION public.fbridge_append_only() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$ BEGIN RAISE EXCEPTION 'the bridge audit is append-only' USING ERRCODE = 'insufficient_privilege'; END $f$;
ALTER TABLE public.fbridge_key ENABLE ROW LEVEL SECURITY; ALTER TABLE public.fbridge_key FORCE ROW LEVEL SECURITY;
DROP TRIGGER IF EXISTS fbridge_key_ro ON public.fbridge_key;
CREATE TRIGGER fbridge_key_ro BEFORE UPDATE OR DELETE ON public.fbridge_key FOR EACH ROW EXECUTE FUNCTION public.fbridge_key_guard();
DROP TRIGGER IF EXISTS fbridge_key_tr ON public.fbridge_key;
CREATE TRIGGER fbridge_key_tr BEFORE TRUNCATE ON public.fbridge_key FOR EACH STATEMENT EXECUTE FUNCTION public.fbridge_append_only();

-- 2) THE CROSSINGS: one hash chain PER STREAM, two phases (intent first, outcome after), hybrid evidence on both -----------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_crossing (
  id               bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  stream           text NOT NULL CHECK (stream IN ('glance', 'escalate')),
  seq              bigint NOT NULL CHECK (seq >= 1),
  at               timestamptz NOT NULL DEFAULT clock_timestamp(),
  phase            text NOT NULL CHECK (phase IN ('intent', 'outcome')),
  intent_id        bigint REFERENCES public.fbridge_crossing(id),
  purpose          text NOT NULL CHECK (purpose IN ('glance', 'escalate')),
  key_id           text NOT NULL REFERENCES public.fbridge_key(key_id),
  nonce_hash       bytea NOT NULL CHECK (octet_length(nonce_hash) = 32),
  created_req      timestamptz,                                   -- the RFC 9421 "created" parameter of the signed request
  sigbase_hash     bytea CHECK (sigbase_hash IS NULL OR octet_length(sigbase_hash) = 32),       -- SHA-256 of the RFC 9421 signature base of the request
  req_sig_digest   bytea CHECK (req_sig_digest IS NULL OR octet_length(req_sig_digest) = 32),   -- SHA-256 of the hybrid signature pair (Ed25519 || ML-DSA-65) of the request
  outcome          text CHECK (outcome IN ('ok', 'refused_off', 'refused_key', 'refused_stale', 'refused_rate', 'refused_replay', 'refused_purpose', 'failed', 'timeout')),
  resp_digest      bytea CHECK (resp_digest IS NULL OR octet_length(resp_digest) = 32),
  resp_sigbase_hash bytea CHECK (resp_sigbase_hash IS NULL OR octet_length(resp_sigbase_hash) = 32),
  resp_sig_digest  bytea CHECK (resp_sig_digest IS NULL OR octet_length(resp_sig_digest) = 32),
  echo_ok          boolean,                                       -- wimse-req-nonce echoed and equal
  ed_ok            boolean,                                       -- the kernel verified the Ed25519 signature of the answer
  pq_ok            boolean,                                       -- the kernel verified the ML-DSA-65 signature of the answer
  prev_hash        bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash         bytea NOT NULL CHECK (octet_length(row_hash) = 32),
  CHECK (stream = purpose),
  CHECK ((phase = 'intent' AND intent_id IS NULL AND created_req IS NOT NULL AND sigbase_hash IS NOT NULL AND req_sig_digest IS NOT NULL
          AND outcome IS NULL AND resp_digest IS NULL AND resp_sigbase_hash IS NULL AND resp_sig_digest IS NULL AND echo_ok IS NULL AND ed_ok IS NULL AND pq_ok IS NULL)
      OR (phase = 'outcome' AND intent_id IS NOT NULL AND outcome IS NOT NULL AND created_req IS NULL AND sigbase_hash IS NULL AND req_sig_digest IS NULL)),
  CHECK (outcome IS DISTINCT FROM 'ok' OR (echo_ok IS TRUE AND ed_ok IS TRUE AND pq_ok IS TRUE AND resp_digest IS NOT NULL AND resp_sigbase_hash IS NOT NULL AND resp_sig_digest IS NOT NULL)),  -- hybrid AND: an ok answer needs BOTH signatures and the echo
  UNIQUE (stream, seq)
);
CREATE UNIQUE INDEX IF NOT EXISTS fbridge_crossing_nonce_uq ON public.fbridge_crossing (nonce_hash) WHERE phase = 'intent';
CREATE UNIQUE INDEX IF NOT EXISTS fbridge_crossing_one_outcome_uq ON public.fbridge_crossing (intent_id) WHERE phase = 'outcome';
CREATE INDEX IF NOT EXISTS fbridge_crossing_at_ix ON public.fbridge_crossing (at DESC);
CREATE INDEX IF NOT EXISTS fbridge_crossing_key_at_ix ON public.fbridge_crossing (key_id, at DESC) WHERE phase = 'intent';

-- the row hash covers EVERY field (domain separation E210.v2, lengths of the digests so no field can slide into another)
CREATE OR REPLACE FUNCTION public.fbridge_row_hash(p public.fbridge_crossing) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p.prev_hash
    || convert_to('E210.v2|' || p.stream || '|' || p.seq::text || '|' || extract(epoch FROM p.at)::text || '|' || p.phase || '|' || coalesce(p.intent_id::text, '-') || '|' || p.purpose || '|' || p.key_id || '|'
        || coalesce(extract(epoch FROM p.created_req)::text, '-') || '|' || coalesce(p.outcome, '-') || '|' || coalesce(p.echo_ok::text, '-') || '|' || coalesce(p.ed_ok::text, '-') || '|' || coalesce(p.pq_ok::text, '-') || '|'
        || coalesce(octet_length(p.sigbase_hash)::text, '-') || coalesce(octet_length(p.req_sig_digest)::text, '-') || coalesce(octet_length(p.resp_digest)::text, '-') || coalesce(octet_length(p.resp_sigbase_hash)::text, '-') || coalesce(octet_length(p.resp_sig_digest)::text, '-'), 'UTF8')
    || p.nonce_hash || coalesce(p.sigbase_hash, ''::bytea) || coalesce(p.req_sig_digest, ''::bytea) || coalesce(p.resp_digest, ''::bytea) || coalesce(p.resp_sigbase_hash, ''::bytea) || coalesce(p.resp_sig_digest, ''::bytea))
$f$;
CREATE OR REPLACE FUNCTION public.fbridge_chain() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
DECLARE lseq bigint; lhash bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('fbridge_chain:' || NEW.stream, 0));   -- one writer per stream: two writers can never share one prev_hash
  SELECT seq, row_hash INTO lseq, lhash FROM public.fbridge_crossing WHERE stream = NEW.stream ORDER BY seq DESC LIMIT 1;
  NEW.seq := coalesce(lseq, 0) + 1;
  NEW.prev_hash := coalesce(lhash, decode(repeat('00', 32), 'hex'));
  NEW.at := clock_timestamp();
  NEW.row_hash := public.fbridge_row_hash(NEW);
  RETURN NEW;
END $f$;
ALTER TABLE public.fbridge_crossing ENABLE ROW LEVEL SECURITY; ALTER TABLE public.fbridge_crossing FORCE ROW LEVEL SECURITY;
DROP TRIGGER IF EXISTS fbridge_chain ON public.fbridge_crossing;
CREATE TRIGGER fbridge_chain BEFORE INSERT ON public.fbridge_crossing FOR EACH ROW EXECUTE FUNCTION public.fbridge_chain();
DROP TRIGGER IF EXISTS fbridge_cross_ro ON public.fbridge_crossing;
CREATE TRIGGER fbridge_cross_ro BEFORE UPDATE OR DELETE ON public.fbridge_crossing FOR EACH ROW EXECUTE FUNCTION public.fbridge_append_only();
DROP TRIGGER IF EXISTS fbridge_cross_tr ON public.fbridge_crossing;
CREATE TRIGGER fbridge_cross_tr BEFORE TRUNCATE ON public.fbridge_crossing FOR EACH STATEMENT EXECUTE FUNCTION public.fbridge_append_only();

-- 3) MERKLE TREE OVER THE CHAIN (RFC 9162 section 2.1: leaf = SHA-256(0x00 || d), node = SHA-256(0x01 || l || r), split at the largest power of two below n) ------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_mth(p_leaves bytea[]) RETURNS bytea LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
DECLARE n integer := coalesce(array_length(p_leaves, 1), 0); k integer := 1;
BEGIN
  IF n = 0 THEN RETURN sha256(''::bytea); END IF;
  IF n = 1 THEN RETURN sha256('\x00'::bytea || p_leaves[1]); END IF;
  WHILE k * 2 < n LOOP k := k * 2; END LOOP;
  RETURN sha256('\x01'::bytea || public.fbridge_mth(p_leaves[1:k]) || public.fbridge_mth(p_leaves[k + 1:n]));
END $f$;
CREATE OR REPLACE FUNCTION public.fbridge_path(p_m integer, p_leaves bytea[]) RETURNS bytea[] LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
DECLARE n integer := coalesce(array_length(p_leaves, 1), 0); k integer := 1;
BEGIN
  IF n <= 1 THEN RETURN ARRAY[]::bytea[]; END IF;
  WHILE k * 2 < n LOOP k := k * 2; END LOOP;
  IF p_m < k THEN RETURN public.fbridge_path(p_m, p_leaves[1:k]) || ARRAY[public.fbridge_mth(p_leaves[k + 1:n])];
  ELSE RETURN public.fbridge_path(p_m - k, p_leaves[k + 1:n]) || ARRAY[public.fbridge_mth(p_leaves[1:k])]; END IF;
END $f$;
-- the verifier of RFC 9162 section 2.1.3.2, step for step (p_leaf = the row_hash, the tree leaf is SHA-256(0x00 || row_hash))
CREATE OR REPLACE FUNCTION public.fbridge_inclusion_verify(p_leaf bytea, p_index bigint, p_size bigint, p_proof jsonb, p_root bytea) RETURNS boolean LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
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

-- 4) HEADS, HYBRID ATTESTATIONS, VERIFIER RUNS (all append-only) ----------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_head (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  stream      text NOT NULL CHECK (stream IN ('glance', 'escalate')),
  seq         bigint NOT NULL CHECK (seq >= 1),                    -- = the tree size (number of crossing rows of the stream at that moment)
  head_hash   bytea NOT NULL CHECK (octet_length(head_hash) = 32), -- the chain head (row_hash of the last row)
  merkle_root bytea NOT NULL CHECK (octet_length(merkle_root) = 32),
  at          timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (stream, seq)
);
CREATE TABLE IF NOT EXISTS public.fbridge_head_attest (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  head_id       bigint NOT NULL REFERENCES public.fbridge_head(id),
  key_id        text NOT NULL REFERENCES public.fbridge_key(key_id),
  ed_sig_digest bytea NOT NULL CHECK (octet_length(ed_sig_digest) = 32),    -- SHA-256 of the Ed25519 signature over the head (signed by the Rust reader, the signature itself is kept outside the database)
  pq_sig_digest bytea NOT NULL CHECK (octet_length(pq_sig_digest) = 32),    -- SHA-256 of the ML-DSA-65 signature over the same head
  at            timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (head_id, key_id)
);
CREATE TABLE IF NOT EXISTS public.fbridge_verify_run (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  at            timestamptz NOT NULL DEFAULT clock_timestamp(),
  stream        text NOT NULL CHECK (stream IN ('glance', 'escalate')),
  rows_checked  bigint NOT NULL CHECK (rows_checked >= 0),
  ok            boolean NOT NULL,
  first_bad_seq bigint,
  verifier      text NOT NULL DEFAULT 'E210.v2',
  CHECK (ok = (first_bad_seq IS NULL))
);
DO $g$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['fbridge_head', 'fbridge_head_attest', 'fbridge_verify_run'] LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE public.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON public.%I', t || '_ro', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.fbridge_append_only()', t || '_ro', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON public.%I', t || '_tr', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE TRUNCATE ON public.%I FOR EACH STATEMENT EXECUTE FUNCTION public.fbridge_append_only()', t || '_tr', t);
  END LOOP;
END $g$;

-- 5) DOORS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_key_register(p_uid uuid, p_key_id text, p_fp_ed25519 bytea, p_fp_mldsa65 bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_key_id IS NULL OR p_key_id !~ '^[A-Za-z0-9_.:-]{3,64}$' OR p_fp_ed25519 IS NULL OR p_fp_mldsa65 IS NULL OR octet_length(p_fp_ed25519) <> 32 OR octet_length(p_fp_mldsa65) <> 32 OR p_fp_ed25519 = p_fp_mldsa65 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF EXISTS (SELECT 1 FROM public.fbridge_key WHERE key_id = p_key_id) THEN RETURN jsonb_build_object('why', 'exists'); END IF;
  INSERT INTO public.fbridge_key (key_id, fp_ed25519, fp_mldsa65) VALUES (p_key_id, p_fp_ed25519, p_fp_mldsa65);
  PERFORM public.founder_audit_append(p_uid, 'bridge.key', 'bridge', 'hybrid bridge key registered, key id only, never the key', jsonb_build_object('what', 'registered', 'key_id', p_key_id, 'alg', 'ed25519+ml-dsa-65'));
  RETURN jsonb_build_object('why', 'ok');
END $f$;

CREATE OR REPLACE FUNCTION public.fbridge_key_retire(p_uid uuid, p_key_id text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  UPDATE public.fbridge_key SET retired_at = clock_timestamp() WHERE key_id = p_key_id AND retired_at IS NULL;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'no_live_key'); END IF;
  PERFORM public.founder_audit_append(p_uid, 'bridge.key', 'bridge', 'hybrid bridge key retired, key id only, never the key', jsonb_build_object('what', 'retired', 'key_id', p_key_id));
  RETURN jsonb_build_object('why', 'ok');
END $f$;

-- INTENT: written BEFORE the Rust reader calls the Desk. Refuses malformed input, an unknown purpose, an unregistered or retired key, a request whose RFC 9421 "created" is older than 60 s or more than 5 s in the future (the same window as the Desk), a nonce used before (replay) and more than 60 intents a minute PER KEY.
CREATE OR REPLACE FUNCTION public.fbridge_intent(p_uid uuid, p_purpose text, p_nonce_hash bytea, p_key_id text, p_created timestamptz, p_sigbase_hash bytea, p_req_sig_digest bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE id bigint; w text;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('fbridge_door', 0));
  IF p_purpose IS NULL OR p_nonce_hash IS NULL OR octet_length(p_nonce_hash) <> 32 OR p_key_id IS NULL OR p_created IS NULL OR p_sigbase_hash IS NULL OR octet_length(p_sigbase_hash) <> 32 OR p_req_sig_digest IS NULL OR octet_length(p_req_sig_digest) <> 32 THEN w := 'bad_input';
  ELSIF p_purpose NOT IN ('glance', 'escalate') THEN w := 'purpose';
  ELSIF NOT EXISTS (SELECT 1 FROM public.fbridge_key WHERE key_id = p_key_id AND retired_at IS NULL) THEN w := 'key';
  ELSIF p_created < clock_timestamp() - interval '60 seconds' OR p_created > clock_timestamp() + interval '5 seconds' THEN w := 'stale';
  ELSIF EXISTS (SELECT 1 FROM public.fbridge_crossing WHERE phase = 'intent' AND nonce_hash = p_nonce_hash) THEN w := 'replay';
  ELSIF (SELECT count(*) FROM public.fbridge_crossing WHERE phase = 'intent' AND key_id = p_key_id AND at > clock_timestamp() - interval '1 minute') >= 60 THEN w := 'rate';
  END IF;
  IF w IS NOT NULL THEN
    PERFORM public.founder_audit_append(p_uid, 'bridge.refused', 'bridge', 'bridge intent refused before any call, closed word only', jsonb_build_object('why', w));
    RETURN jsonb_build_object('why', w);
  END IF;
  INSERT INTO public.fbridge_crossing (stream, seq, phase, purpose, key_id, nonce_hash, created_req, sigbase_hash, req_sig_digest, prev_hash, row_hash)
    VALUES (p_purpose, 1, 'intent', p_purpose, p_key_id, p_nonce_hash, p_created, p_sigbase_hash, p_req_sig_digest, decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex')) RETURNING fbridge_crossing.id INTO id;   -- the chain trigger sets seq, prev_hash, at and row_hash
  PERFORM public.founder_audit_append(p_uid, 'bridge.intent', 'bridge', 'bridge crossing intent written before the call, purpose word only', jsonb_build_object('purpose', p_purpose));
  RETURN jsonb_build_object('why', 'ok', 'intent_id', id);
END $f$;

-- OUTCOME: after the call. An ok answer needs (1) the echoed request nonce (WIMSE wimse-req-nonce), (2) the Ed25519 signature verified AND (3) the ML-DSA-65 signature verified (hybrid AND), (4) the response digests. Anything less is stored as failed, with the flags as they were.
CREATE OR REPLACE FUNCTION public.fbridge_outcome(p_uid uuid, p_intent bigint, p_outcome text, p_resp_digest bytea, p_echo_nonce_hash bytea, p_resp_sigbase_hash bytea, p_resp_sig_digest bytea, p_ed_ok boolean, p_pq_ok boolean) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE i public.fbridge_crossing%ROWTYPE; echo boolean; o text := p_outcome; why text := 'ok';
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF o IS NULL OR o NOT IN ('ok', 'refused_off', 'refused_key', 'refused_stale', 'refused_rate', 'refused_replay', 'refused_purpose', 'failed', 'timeout') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF (p_resp_digest IS NOT NULL AND octet_length(p_resp_digest) <> 32) OR (p_resp_sigbase_hash IS NOT NULL AND octet_length(p_resp_sigbase_hash) <> 32) OR (p_resp_sig_digest IS NOT NULL AND octet_length(p_resp_sig_digest) <> 32) THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT * INTO i FROM public.fbridge_crossing WHERE id = p_intent AND phase = 'intent';
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'no_intent'); END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('fbridge_door', 0));
  IF EXISTS (SELECT 1 FROM public.fbridge_crossing WHERE phase = 'outcome' AND intent_id = p_intent) THEN RETURN jsonb_build_object('why', 'already_closed'); END IF;
  IF o = 'ok' THEN
    echo := (p_echo_nonce_hash IS NOT NULL AND p_echo_nonce_hash = i.nonce_hash);
    IF NOT echo THEN o := 'failed'; why := 'echo_mismatch';
    ELSIF p_ed_ok IS NOT TRUE OR p_pq_ok IS NOT TRUE THEN o := 'failed'; why := 'sig_not_hybrid';
    ELSIF p_resp_digest IS NULL OR p_resp_sigbase_hash IS NULL OR p_resp_sig_digest IS NULL THEN o := 'failed'; why := 'bad_input';
    END IF;
  END IF;
  INSERT INTO public.fbridge_crossing (stream, seq, phase, intent_id, purpose, key_id, nonce_hash, outcome, resp_digest, resp_sigbase_hash, resp_sig_digest, echo_ok, ed_ok, pq_ok, prev_hash, row_hash)
    VALUES (i.stream, 1, 'outcome', i.id, i.purpose, i.key_id, i.nonce_hash, o, p_resp_digest, p_resp_sigbase_hash, p_resp_sig_digest, echo, p_ed_ok, p_pq_ok, decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));
  PERFORM public.founder_audit_append(p_uid, 'bridge.outcome', 'bridge', 'bridge crossing outcome written after the call, closed word only', jsonb_build_object('purpose', i.purpose, 'outcome', o));
  RETURN jsonb_build_object('why', why, 'outcome', o);
END $f$;

-- an intent with no outcome for 30 seconds is closed as timeout (the Rust reader calls this on its timer): no crossing stays open for ever
CREATE OR REPLACE FUNCTION public.fbridge_close_stale(p_uid uuid) RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE r record; n integer := 0;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN 0; END IF;
  FOR r IN SELECT i.id FROM public.fbridge_crossing i WHERE i.phase = 'intent' AND i.at < clock_timestamp() - interval '30 seconds'
           AND NOT EXISTS (SELECT 1 FROM public.fbridge_crossing o WHERE o.phase = 'outcome' AND o.intent_id = i.id) ORDER BY i.id LIMIT 100 LOOP
    PERFORM public.fbridge_outcome(p_uid, r.id, 'timeout', NULL, NULL, NULL, NULL, NULL, NULL);
    n := n + 1;
  END LOOP;
  RETURN n;
END $f$;

-- VERIFIER: recomputes every row of one stream (sequence without a gap, prev link, full row hash), records the run (append-only)
CREATE OR REPLACE FUNCTION public.fbridge_verify(p_stream text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '30s' AS $f$
DECLARE r public.fbridge_crossing%ROWTYPE; prev bytea := decode(repeat('00', 32), 'hex'); n bigint := 0; bad bigint; expect bigint := 1;
BEGIN
  IF p_stream IS NULL OR p_stream NOT IN ('glance', 'escalate') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  FOR r IN SELECT * FROM public.fbridge_crossing WHERE stream = p_stream ORDER BY seq LOOP
    n := n + 1;
    IF r.seq <> expect OR r.prev_hash <> prev OR r.row_hash <> public.fbridge_row_hash(r) THEN bad := r.seq; EXIT; END IF;
    prev := r.row_hash; expect := expect + 1;
  END LOOP;
  INSERT INTO public.fbridge_verify_run (stream, rows_checked, ok, first_bad_seq) VALUES (p_stream, n, bad IS NULL, bad);
  RETURN jsonb_build_object('why', 'ok', 'stream', p_stream, 'rows', n, 'chain_ok', bad IS NULL);
END $f$;

-- MERKLE ROOT of the first p_size rows of a stream (RFC 9162 MTH); size at most 50000 per call
CREATE OR REPLACE FUNCTION public.fbridge_merkle_root(p_stream text, p_size bigint) RETURNS bytea LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '30s' AS $f$
DECLARE leaves bytea[];
BEGIN
  IF p_stream IS NULL OR p_stream NOT IN ('glance', 'escalate') OR p_size IS NULL OR p_size < 1 OR p_size > 50000 THEN RETURN NULL; END IF;
  SELECT array_agg(row_hash ORDER BY seq) INTO leaves FROM public.fbridge_crossing WHERE stream = p_stream AND seq <= p_size;
  IF coalesce(array_length(leaves, 1), 0) <> p_size THEN RETURN NULL; END IF;
  RETURN public.fbridge_mth(leaves);
END $f$;

-- INCLUSION PROOF of row p_seq in the tree of size p_size (RFC 9162 section 2.1.3.1 PATH): hex hashes, bottom to top
CREATE OR REPLACE FUNCTION public.fbridge_inclusion_proof(p_stream text, p_seq bigint, p_size bigint) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '30s' AS $f$
DECLARE leaves bytea[]; path bytea[]; h bytea; out jsonb := '[]'::jsonb;
BEGIN
  IF p_stream IS NULL OR p_stream NOT IN ('glance', 'escalate') OR p_seq IS NULL OR p_size IS NULL OR p_seq < 1 OR p_seq > p_size OR p_size > 50000 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT array_agg(row_hash ORDER BY seq) INTO leaves FROM public.fbridge_crossing WHERE stream = p_stream AND seq <= p_size;
  IF coalesce(array_length(leaves, 1), 0) <> p_size THEN RETURN jsonb_build_object('why', 'no_such_tree'); END IF;
  path := public.fbridge_path((p_seq - 1)::integer, leaves);
  FOREACH h IN ARRAY path LOOP out := out || to_jsonb(encode(h, 'hex')); END LOOP;
  RETURN jsonb_build_object('why', 'ok', 'index', p_seq - 1, 'size', p_size, 'leaf', encode(leaves[p_seq], 'hex'), 'root', encode(public.fbridge_mth(leaves), 'hex'), 'proof', out);
END $f$;

-- HEAD SNAPSHOT: stores the chain head AND the Merkle root of each stream when it moved since the last snapshot (idempotent); the Rust timer signs it hybrid and copies it outside the database in F2
CREATE OR REPLACE FUNCTION public.fbridge_head_take() RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '30s' AS $f$
DECLARE s text; h record; n integer := 0; root bytea;
BEGIN
  FOREACH s IN ARRAY ARRAY['glance', 'escalate'] LOOP
    PERFORM pg_advisory_xact_lock(hashtextextended('fbridge_chain:' || s, 0));
    SELECT seq, row_hash INTO h FROM public.fbridge_crossing WHERE stream = s ORDER BY seq DESC LIMIT 1;
    IF FOUND AND h.seq <= 50000 AND NOT EXISTS (SELECT 1 FROM public.fbridge_head WHERE stream = s AND seq = h.seq) THEN
      root := public.fbridge_merkle_root(s, h.seq);
      INSERT INTO public.fbridge_head (stream, seq, head_hash, merkle_root) VALUES (s, h.seq, h.row_hash, root); n := n + 1;
    END IF;
  END LOOP;
  RETURN n;
END $f$;

-- HEAD ATTESTATION: the Rust reader signed the head with BOTH algorithms; SQL records the two digests (one per head and key, the key must be live)
CREATE OR REPLACE FUNCTION public.fbridge_head_attest(p_uid uuid, p_head_id bigint, p_key_id text, p_ed_sig_digest bytea, p_pq_sig_digest bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_head_id IS NULL OR p_key_id IS NULL OR p_ed_sig_digest IS NULL OR p_pq_sig_digest IS NULL OR octet_length(p_ed_sig_digest) <> 32 OR octet_length(p_pq_sig_digest) <> 32 OR p_ed_sig_digest = p_pq_sig_digest THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT EXISTS (SELECT 1 FROM public.fbridge_head WHERE id = p_head_id) THEN RETURN jsonb_build_object('why', 'no_head'); END IF;
  IF NOT EXISTS (SELECT 1 FROM public.fbridge_key WHERE key_id = p_key_id AND retired_at IS NULL) THEN RETURN jsonb_build_object('why', 'key'); END IF;
  IF EXISTS (SELECT 1 FROM public.fbridge_head_attest WHERE head_id = p_head_id AND key_id = p_key_id) THEN RETURN jsonb_build_object('why', 'exists'); END IF;
  INSERT INTO public.fbridge_head_attest (head_id, key_id, ed_sig_digest, pq_sig_digest) VALUES (p_head_id, p_key_id, p_ed_sig_digest, p_pq_sig_digest);
  PERFORM public.founder_audit_append(p_uid, 'bridge.head', 'bridge', 'bridge tree head attested with the hybrid signature, digests only', jsonb_build_object('head_id', p_head_id, 'key_id', p_key_id));
  RETURN jsonb_build_object('why', 'ok');
END $f$;

-- HEAD AUDIT: every stored head must still equal what the rows say today (chain head AND Merkle root at that size): a rewritten history cannot hide behind a later head
CREATE OR REPLACE FUNCTION public.fbridge_head_audit(p_stream text) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '30s' AS $f$
DECLARE h record; n integer := 0; bad bigint;
BEGIN
  IF p_stream IS NULL OR p_stream NOT IN ('glance', 'escalate') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  FOR h IN SELECT * FROM public.fbridge_head WHERE stream = p_stream ORDER BY seq LOOP
    n := n + 1;
    IF h.head_hash IS DISTINCT FROM (SELECT row_hash FROM public.fbridge_crossing WHERE stream = p_stream AND seq = h.seq) OR h.merkle_root IS DISTINCT FROM public.fbridge_merkle_root(p_stream, h.seq) THEN bad := h.seq; EXIT; END IF;
  END LOOP;
  RETURN jsonb_build_object('why', 'ok', 'stream', p_stream, 'heads', n, 'heads_ok', bad IS NULL, 'first_bad_seq', bad);
END $f$;

-- THE ONE READ DOOR: counts and words only
CREATE OR REPLACE FUNCTION public.fbridge_status(p_uid uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  RETURN jsonb_build_object('why', 'ok',
    'live_keys', (SELECT count(*) FROM public.fbridge_key WHERE retired_at IS NULL),
    'intents_1h', (SELECT count(*) FROM public.fbridge_crossing WHERE phase = 'intent' AND at > clock_timestamp() - interval '1 hour'),
    'outcomes_1h', (SELECT coalesce(jsonb_object_agg(outcome, n), '{}'::jsonb) FROM (SELECT outcome, count(*) AS n FROM public.fbridge_crossing WHERE phase = 'outcome' AND at > clock_timestamp() - interval '1 hour' GROUP BY outcome) x),
    'open_intents', (SELECT count(*) FROM public.fbridge_crossing i WHERE i.phase = 'intent' AND NOT EXISTS (SELECT 1 FROM public.fbridge_crossing o WHERE o.phase = 'outcome' AND o.intent_id = i.id)),
    'last_verify_ok', (SELECT ok FROM public.fbridge_verify_run ORDER BY id DESC LIMIT 1),
    'last_head_age_s', (SELECT round(extract(epoch FROM clock_timestamp() - at))::int FROM public.fbridge_head ORDER BY id DESC LIMIT 1),
    'unattested_heads', (SELECT count(*) FROM public.fbridge_head h WHERE NOT EXISTS (SELECT 1 FROM public.fbridge_head_attest a WHERE a.head_id = h.id)));
END $f$;

-- RIGHTS: service_role gets the doors only; the tables and the helper functions are closed to everybody but the owner
REVOKE ALL ON TABLE public.fbridge_key, public.fbridge_crossing, public.fbridge_head, public.fbridge_head_attest, public.fbridge_verify_run FROM PUBLIC, anon, authenticated, service_role;
DO $g$ DECLARE f text; BEGIN
  FOREACH f IN ARRAY ARRAY['public.fbridge_key_guard()', 'public.fbridge_append_only()', 'public.fbridge_row_hash(public.fbridge_crossing)', 'public.fbridge_chain()', 'public.fbridge_mth(bytea[])', 'public.fbridge_path(integer,bytea[])',
    'public.fbridge_inclusion_verify(bytea,bigint,bigint,jsonb,bytea)', 'public.fbridge_merkle_root(text,bigint)', 'public.fbridge_inclusion_proof(text,bigint,bigint)',
    'public.fbridge_key_register(uuid,text,bytea,bytea)', 'public.fbridge_key_retire(uuid,text)', 'public.fbridge_intent(uuid,text,bytea,text,timestamptz,bytea,bytea)', 'public.fbridge_outcome(uuid,bigint,text,bytea,bytea,bytea,bytea,boolean,boolean)',
    'public.fbridge_close_stale(uuid)', 'public.fbridge_verify(text)', 'public.fbridge_head_take()', 'public.fbridge_head_attest(uuid,bigint,text,bytea,bytea)', 'public.fbridge_head_audit(text)', 'public.fbridge_status(uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
  END LOOP;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    GRANT EXECUTE ON FUNCTION public.fbridge_key_register(uuid,text,bytea,bytea), public.fbridge_key_retire(uuid,text), public.fbridge_intent(uuid,text,bytea,text,timestamptz,bytea,bytea), public.fbridge_outcome(uuid,bigint,text,bytea,bytea,bytea,bytea,boolean,boolean),
      public.fbridge_close_stale(uuid), public.fbridge_verify(text), public.fbridge_head_take(), public.fbridge_head_attest(uuid,bigint,text,bytea,bytea), public.fbridge_head_audit(text),
      public.fbridge_merkle_root(text,bigint), public.fbridge_inclusion_proof(text,bigint,bigint), public.fbridge_inclusion_verify(bytea,bigint,bigint,jsonb,bytea), public.fbridge_status(uuid) TO service_role;
  END IF;
END $g$;

-- SELFTEST: rolls back through an exception, leaves no row behind ------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_selftest() RETURNS text LANGUAGE plpgsql SET search_path = pg_catalog, public AS $t$
DECLARE fu uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); k text := 'zz-selftest-key';
  fe bytea := sha256(convert_to('fe-' || sfx, 'UTF8')); fq bytea := sha256(convert_to('fq-' || sfx, 'UTF8'));
  n1 bytea := sha256(convert_to('n1-' || sfx, 'UTF8')); n2 bytea := sha256(convert_to('n2-' || sfx, 'UTF8')); n3 bytea := sha256(convert_to('n3-' || sfx, 'UTF8')); n4 bytea := sha256(convert_to('n4-' || sfx, 'UTF8'));
  sb bytea := sha256(convert_to('sb-' || sfx, 'UTF8')); sd bytea := sha256(convert_to('sd-' || sfx, 'UTF8')); d bytea := sha256(convert_to('resp-' || sfx, 'UTF8'));
  rb bytea := sha256(convert_to('rb-' || sfx, 'UTF8')); rs bytea := sha256(convert_to('rs-' || sfx, 'UTF8'));
  r jsonb; pr jsonb; i1 bigint; i2 bigint; i3 bigint; ok boolean; rr integer; st text; n bigint; m bigint; root bytea; leaf bytea; hid bigint; badproof jsonb;
BEGIN
  BEGIN
    SELECT user_id INTO fu FROM public.founder_accounts ORDER BY user_id LIMIT 1;
    IF fu IS NULL THEN RAISE EXCEPTION 'E210 selftest: needs a founder account (E102)'; END IF;
    -- keys: hybrid only
    IF public.fbridge_key_register(gen_random_uuid(), k, fe, fq) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E210 selftest: a non-founder must not register a key'; END IF;
    IF public.fbridge_key_register(fu, k, decode('00', 'hex'), fq) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E210 selftest: a short fingerprint must be refused'; END IF;
    IF public.fbridge_key_register(fu, k, fe, fe) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E210 selftest: one fingerprint for both algorithms is not hybrid'; END IF;
    IF public.fbridge_key_register(fu, k, fe, NULL) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E210 selftest: the ML-DSA fingerprint is required'; END IF;
    IF public.fbridge_key_register(fu, k, fe, fq) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E210 selftest: the founder registers a hybrid key'; END IF;
    IF public.fbridge_key_register(fu, k, fe, fq) ->> 'why' <> 'exists' THEN RAISE EXCEPTION 'E210 selftest: the same key id twice must be refused'; END IF;
    -- intents: refusals first
    IF public.fbridge_intent(gen_random_uuid(), 'glance', n1, k, clock_timestamp(), sb, sd) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E210 selftest: a non-founder must not write an intent'; END IF;
    IF public.fbridge_intent(fu, 'everything', n1, k, clock_timestamp(), sb, sd) ->> 'why' <> 'purpose' THEN RAISE EXCEPTION 'E210 selftest: an unknown purpose must be refused'; END IF;
    IF public.fbridge_intent(fu, 'glance', n1, 'zz-unknown-key', clock_timestamp(), sb, sd) ->> 'why' <> 'key' THEN RAISE EXCEPTION 'E210 selftest: an unregistered key must be refused'; END IF;
    IF public.fbridge_intent(fu, 'glance', n1, k, clock_timestamp(), NULL, sd) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E210 selftest: the signature base digest is required'; END IF;
    IF public.fbridge_intent(fu, 'glance', n1, k, clock_timestamp() - interval '2 minutes', sb, sd) ->> 'why' <> 'stale' THEN RAISE EXCEPTION 'E210 selftest: an old created must be refused'; END IF;
    IF public.fbridge_intent(fu, 'glance', n1, k, clock_timestamp() + interval '1 minute', sb, sd) ->> 'why' <> 'stale' THEN RAISE EXCEPTION 'E210 selftest: a created in the future must be refused'; END IF;
    r := public.fbridge_intent(fu, 'glance', n1, k, clock_timestamp(), sb, sd);
    IF r ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E210 selftest: a good intent must be written'; END IF;
    i1 := (r ->> 'intent_id')::bigint;
    IF public.fbridge_intent(fu, 'glance', n1, k, clock_timestamp(), sb, sd) ->> 'why' <> 'replay' THEN RAISE EXCEPTION 'E210 selftest: the same nonce twice is a replay'; END IF;
    -- outcomes: echo, then hybrid AND
    IF public.fbridge_outcome(fu, i1, 'ok', d, n2, rb, rs, true, true) ->> 'why' <> 'echo_mismatch' THEN RAISE EXCEPTION 'E210 selftest: a wrong nonce echo must be stored as failed'; END IF;
    IF (SELECT outcome FROM public.fbridge_crossing WHERE phase = 'outcome' AND intent_id = i1) <> 'failed' OR (SELECT echo_ok FROM public.fbridge_crossing WHERE phase = 'outcome' AND intent_id = i1) IS NOT FALSE THEN RAISE EXCEPTION 'E210 selftest: echo mismatch row'; END IF;
    IF public.fbridge_outcome(fu, i1, 'ok', d, n1, rb, rs, true, true) ->> 'why' <> 'already_closed' THEN RAISE EXCEPTION 'E210 selftest: one outcome per intent'; END IF;
    r := public.fbridge_intent(fu, 'glance', n2, k, clock_timestamp(), sb, sd); i2 := (r ->> 'intent_id')::bigint;
    IF public.fbridge_outcome(fu, i2, 'ok', d, n2, rb, rs, true, false) ->> 'why' <> 'sig_not_hybrid' THEN RAISE EXCEPTION 'E210 selftest: Ed25519 alone must not make an ok answer'; END IF;
    IF (SELECT pq_ok FROM public.fbridge_crossing WHERE phase = 'outcome' AND intent_id = i2) IS NOT FALSE THEN RAISE EXCEPTION 'E210 selftest: the failed ML-DSA flag is stored'; END IF;
    r := public.fbridge_intent(fu, 'glance', n3, k, clock_timestamp(), sb, sd); i3 := (r ->> 'intent_id')::bigint;
    IF public.fbridge_outcome(fu, i3, 'ok', d, n3, rb, rs, false, true) ->> 'why' <> 'sig_not_hybrid' THEN RAISE EXCEPTION 'E210 selftest: ML-DSA alone must not make an ok answer'; END IF;
    r := public.fbridge_intent(fu, 'glance', n4, k, clock_timestamp(), sb, sd); i3 := (r ->> 'intent_id')::bigint;
    IF public.fbridge_outcome(fu, i3, 'ok', d, n4, NULL, rs, true, true) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E210 selftest: an ok answer needs its signature base digest'; END IF;
    r := public.fbridge_intent(fu, 'glance', sha256(convert_to('n5-' || sfx, 'UTF8')), k, clock_timestamp(), sb, sd); i3 := (r ->> 'intent_id')::bigint;
    r := public.fbridge_outcome(fu, i3, 'ok', d, sha256(convert_to('n5-' || sfx, 'UTF8')), rb, rs, true, true);
    IF r ->> 'why' <> 'ok' OR r ->> 'outcome' <> 'ok' THEN RAISE EXCEPTION 'E210 selftest: a good hybrid outcome with the right echo'; END IF;
    IF (SELECT echo_ok AND ed_ok AND pq_ok FROM public.fbridge_crossing WHERE phase = 'outcome' AND intent_id = i3) IS NOT TRUE THEN RAISE EXCEPTION 'E210 selftest: the three proofs are recorded true'; END IF;
    IF public.fbridge_outcome(fu, 999999999, 'ok', d, n2, rb, rs, true, true) ->> 'why' <> 'no_intent' THEN RAISE EXCEPTION 'E210 selftest: an unknown intent must be refused'; END IF;
    IF public.fbridge_outcome(fu, i3, 'bogus', d, n2, rb, rs, true, true) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E210 selftest: an unknown outcome word must be refused'; END IF;
    -- the escalate stream has its own chain
    IF (public.fbridge_intent(fu, 'escalate', sha256(convert_to('n6-' || sfx, 'UTF8')), k, clock_timestamp(), sb, sd) ->> 'why') <> 'ok' THEN RAISE EXCEPTION 'E210 selftest: the escalate stream works'; END IF;
    -- chain verifier
    IF NOT (public.fbridge_verify('glance') ->> 'chain_ok')::boolean OR NOT (public.fbridge_verify('escalate') ->> 'chain_ok')::boolean THEN RAISE EXCEPTION 'E210 selftest: the chains must verify'; END IF;
    IF public.fbridge_verify('nope') ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E210 selftest: unknown stream must be refused'; END IF;
    -- Merkle (RFC 9162): the root of one leaf, every inclusion proof, and the forged ones
    SELECT max(seq) INTO n FROM public.fbridge_crossing WHERE stream = 'glance';
    IF n < 4 THEN RAISE EXCEPTION 'E210 selftest: the glance stream has rows'; END IF;
    IF public.fbridge_merkle_root('glance', 1) <> sha256('\x00'::bytea || (SELECT row_hash FROM public.fbridge_crossing WHERE stream = 'glance' AND seq = 1)) THEN RAISE EXCEPTION 'E210 selftest: the root of one leaf is SHA-256(0x00 || leaf)'; END IF;
    IF public.fbridge_merkle_root('glance', n + 1) IS NOT NULL OR public.fbridge_merkle_root('nope', 1) IS NOT NULL THEN RAISE EXCEPTION 'E210 selftest: a tree that does not exist has no root'; END IF;
    root := public.fbridge_merkle_root('glance', n);
    FOR m IN 1..n LOOP
      pr := public.fbridge_inclusion_proof('glance', m, n);
      IF pr ->> 'why' <> 'ok' OR decode(pr ->> 'root', 'hex') <> root THEN RAISE EXCEPTION 'E210 selftest: the proof door answers with the same root'; END IF;
      leaf := decode(pr ->> 'leaf', 'hex');
      IF NOT public.fbridge_inclusion_verify(leaf, m - 1, n, pr -> 'proof', root) THEN RAISE EXCEPTION 'E210 selftest: inclusion proof % of % must verify', m, n; END IF;
      IF public.fbridge_inclusion_verify(leaf, m - 1, n, pr -> 'proof', sha256('x'::bytea)) THEN RAISE EXCEPTION 'E210 selftest: a wrong root must fail'; END IF;
      IF public.fbridge_inclusion_verify(sha256('y'::bytea), m - 1, n, pr -> 'proof', root) THEN RAISE EXCEPTION 'E210 selftest: a wrong leaf must fail'; END IF;
      IF n > 1 AND public.fbridge_inclusion_verify(leaf, (m % n), n, pr -> 'proof', root) THEN RAISE EXCEPTION 'E210 selftest: a wrong index must fail'; END IF;
      IF jsonb_array_length(pr -> 'proof') > 0 THEN
        badproof := jsonb_set(pr -> 'proof', '{0}', to_jsonb(encode(sha256('z'::bytea), 'hex')));
        IF public.fbridge_inclusion_verify(leaf, m - 1, n, badproof, root) THEN RAISE EXCEPTION 'E210 selftest: a forged proof element must fail'; END IF;
        IF public.fbridge_inclusion_verify(leaf, m - 1, n, (pr -> 'proof') || to_jsonb(encode(sha256('q'::bytea), 'hex')), root) THEN RAISE EXCEPTION 'E210 selftest: a proof that is too long must fail'; END IF;
      END IF;
    END LOOP;
    IF public.fbridge_inclusion_proof('glance', n + 1, n) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E210 selftest: a row beyond the tree must be refused'; END IF;
    -- heads: taken once, audited, attested hybrid
    IF public.fbridge_head_take() < 1 OR public.fbridge_head_take() <> 0 THEN RAISE EXCEPTION 'E210 selftest: head snapshot is taken once and is idempotent'; END IF;
    IF NOT (public.fbridge_head_audit('glance') ->> 'heads_ok')::boolean THEN RAISE EXCEPTION 'E210 selftest: every stored head recomputes'; END IF;
    SELECT id INTO hid FROM public.fbridge_head WHERE stream = 'glance' ORDER BY id DESC LIMIT 1;
    IF (SELECT merkle_root FROM public.fbridge_head WHERE id = hid) <> public.fbridge_merkle_root('glance', (SELECT seq FROM public.fbridge_head WHERE id = hid)) THEN RAISE EXCEPTION 'E210 selftest: the head carries the Merkle root'; END IF;
    IF public.fbridge_head_attest(gen_random_uuid(), hid, k, fe, fq) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E210 selftest: a non-founder must not attest'; END IF;
    IF public.fbridge_head_attest(fu, hid, k, fe, fe) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E210 selftest: the two signature digests must differ (two algorithms)'; END IF;
    IF public.fbridge_head_attest(fu, 999999999, k, fe, fq) ->> 'why' <> 'no_head' THEN RAISE EXCEPTION 'E210 selftest: an unknown head must be refused'; END IF;
    IF public.fbridge_head_attest(fu, hid, 'zz-unknown-key', fe, fq) ->> 'why' <> 'key' THEN RAISE EXCEPTION 'E210 selftest: an unknown key must be refused'; END IF;
    IF public.fbridge_head_attest(fu, hid, k, fe, fq) ->> 'why' <> 'ok' OR public.fbridge_head_attest(fu, hid, k, fe, fq) ->> 'why' <> 'exists' THEN RAISE EXCEPTION 'E210 selftest: one attestation per head and key'; END IF;
    -- status
    IF public.fbridge_status(gen_random_uuid()) ->> 'why' <> 'not_founder' OR public.fbridge_status(fu) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E210 selftest: the status door answers the founder only'; END IF;
    IF (public.fbridge_status(fu) ->> 'open_intents')::int < 1 THEN RAISE EXCEPTION 'E210 selftest: the escalate intent is still open'; END IF;
    -- append-only everywhere
    ok := false; BEGIN UPDATE public.fbridge_crossing SET key_id = k WHERE id = i1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E210 selftest: a crossing row cannot be changed'; END IF;
    ok := false; BEGIN DELETE FROM public.fbridge_crossing WHERE id = i1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E210 selftest: a crossing row cannot be deleted'; END IF;
    ok := false; BEGIN UPDATE public.fbridge_head SET seq = seq; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E210 selftest: heads are append-only'; END IF;
    ok := false; BEGIN DELETE FROM public.fbridge_head_attest; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E210 selftest: attestations are append-only'; END IF;
    ok := false; BEGIN DELETE FROM public.fbridge_verify_run; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E210 selftest: verifier runs are append-only'; END IF;
    ok := false; BEGIN UPDATE public.fbridge_key SET fp_ed25519 = sha256('x'::bytea) WHERE key_id = k; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E210 selftest: a key cannot be changed, only retired'; END IF;
    -- the CHECK constraint itself: an ok row without the ML-DSA proof cannot exist even if a door were bypassed
    ok := false; BEGIN INSERT INTO public.fbridge_crossing (stream, seq, phase, intent_id, purpose, key_id, nonce_hash, outcome, resp_digest, resp_sigbase_hash, resp_sig_digest, echo_ok, ed_ok, pq_ok, prev_hash, row_hash)
      VALUES ('glance', 1, 'outcome', i1, 'glance', k, n1, 'ok', d, rb, rs, true, true, false, fe, fe); EXCEPTION WHEN check_violation THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E210 selftest: the table itself refuses an ok row without both signatures'; END IF;
    -- tamper proof: the stored hash recomputes, and changes when any covered field changes (the verifier compares exactly this)
    IF NOT EXISTS (SELECT 1 FROM public.fbridge_crossing c WHERE c.id = i1 AND c.row_hash = public.fbridge_row_hash(c)) THEN RAISE EXCEPTION 'E210 selftest: the stored hash recomputes'; END IF;
    IF EXISTS (SELECT 1 FROM public.fbridge_crossing c WHERE c.id = i1 AND c.row_hash = public.fbridge_row_hash(jsonb_populate_record(c, jsonb_build_object('key_id', k || '-x')))) THEN RAISE EXCEPTION 'E210 selftest: a changed key id must change the hash'; END IF;
    IF EXISTS (SELECT 1 FROM public.fbridge_crossing c WHERE c.id = i1 AND c.row_hash = public.fbridge_row_hash(jsonb_populate_record(c, jsonb_build_object('sigbase_hash', encode(sha256('t'::bytea), 'hex'))))) THEN RAISE EXCEPTION 'E210 selftest: a changed signature base must change the hash'; END IF;
    IF EXISTS (SELECT 1 FROM public.fbridge_crossing c WHERE c.intent_id = i3 AND c.row_hash = public.fbridge_row_hash(jsonb_populate_record(c, jsonb_build_object('pq_ok', false)))) THEN RAISE EXCEPTION 'E210 selftest: a changed ML-DSA flag must change the hash'; END IF;
    -- key retire, then rate limit per key (a fresh live key)
    IF public.fbridge_key_retire(fu, k) ->> 'why' <> 'ok' OR public.fbridge_key_retire(fu, k) ->> 'why' <> 'no_live_key' THEN RAISE EXCEPTION 'E210 selftest: retire once'; END IF;
    IF public.fbridge_intent(fu, 'glance', sha256(convert_to('n7-' || sfx, 'UTF8')), k, clock_timestamp(), sb, sd) ->> 'why' <> 'key' THEN RAISE EXCEPTION 'E210 selftest: a retired key is refused'; END IF;
    IF public.fbridge_head_attest(fu, hid, k, sha256('1'::bytea), sha256('2'::bytea)) ->> 'why' <> 'key' THEN RAISE EXCEPTION 'E210 selftest: a retired key cannot attest'; END IF;
    IF public.fbridge_key_register(fu, k || '-2', fq, fe) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E210 selftest: second key'; END IF;
    FOR rr IN 1..70 LOOP
      r := public.fbridge_intent(fu, 'glance', sha256(convert_to('r' || rr || '-' || sfx, 'UTF8')), k || '-2', clock_timestamp(), sb, sd);
      EXIT WHEN r ->> 'why' <> 'ok';
    END LOOP;
    IF r ->> 'why' <> 'rate' OR rr <> 61 THEN RAISE EXCEPTION 'E210 selftest: the 61st intent of one key in a minute must be refused'; END IF;
    RAISE EXCEPTION 'E210 SELFTEST PASSED' USING ERRCODE = 'P0BF2';
  EXCEPTION WHEN SQLSTATE 'P0BF2' THEN st := 'E210 selftest ALL RULES PASSED';
  END;
  RETURN st;
END $t$;
REVOKE ALL ON FUNCTION public.fbridge_selftest() FROM PUBLIC, anon, authenticated, service_role;
SELECT public.fbridge_selftest();
