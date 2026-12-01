
-- E210 (phase BL-29CC1-F1, SIDE: FOUNDER, his order 1 Dec 2026 20:55 "SEEDHA CODES LIKHO ... MUJHE PULL COMMAND DO"): the FOUNDER's own audit of every crossing to the Admin Desk bridge (the Desk end, AD53, is GREEN). NEW file; nothing older is touched. FOUNDER tables only (fbridge_*), the founder key, NEVER a Desk table, Desk key or Desk code (Desk Isolation law).
-- =====================================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E102 (public.founder_audit + founder_audit_append, the one writer of the founder audit line, advisory lock, closed meta size), E203 (public.fvault_is_founder, fvault_note, the file style: forced RLS, SECURITY DEFINER with a pinned search_path, service_role doors only), E208 (fhb_probe append-only guard style this copies, fhb_selftest rollback pattern), and the Desk end AD53 (fadm_bridge_crossing, fadm_bridge_key: the contract this side must match: purpose words glance, key id, one-time nonce hash, created window, counts-only answer).
-- ADVANCE-RESEARCH: [BL-29CC1-F1] docs/claude/BLUEPRINT-ABC-01NOV.md (BL-29CC1-F1 WEB SEARCH RESULT, 1 Dec 2026) + tech-contracts/CURRENT.md "BL-29CC1-F1 FOUNDER CONTRACT": tamper-evident audit table practice (one hash chain PER STREAM, not one global chain; fixed fields + canonical payload + prev_hash; advisory lock around read-last-then-insert; append-only role; read-only verifier that records each run in its own append-only table; periodic chain-head snapshot so a review can verify up to a known point; restore drill), IETF WIMSE HTTP-signature draft (request carries created, expires, nonce; the SIGNED RESPONSE echoes the request nonce as wimse-req-nonce, so an answer is bound to the one request that asked), RFC 9421 (keyid, created, covered components), OWASP Logging (write the intent BEFORE the effect, write the outcome after), RFC 9162 style append-only log.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E210.sql
-- WHAT IT ADDS: public.fbridge_key (the founder's bridge key registry: id + SHA-256 fingerprint, retire once), public.fbridge_crossing (append-only, hash chain per stream glance / escalate, two phases: INTENT written BEFORE the call, OUTCOME after, one outcome per intent), public.fbridge_head (append-only chain-head snapshots), public.fbridge_verify_run (append-only record of every verifier run), doors fbridge_key_register, fbridge_key_retire, fbridge_intent, fbridge_outcome, fbridge_close_stale, fbridge_verify, fbridge_head_take, fbridge_status, selftest fbridge_selftest().
-- WHAT IT NEVER DOES: it never stores a count, a name, a subject, a mail, a key or a signature; a crossing row holds words, ids, SHA-256 hashes (nonce, response digest) and times. It never calls the Desk: the Rust reader (BL-29CC1-F2) does, and only after fbridge_intent has written the row.
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the doors only; PUBLIC, anon and authenticated have nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the chain heads are snapshotted INSIDE the database here; copying the head outside the database (a second protected place) is done by the Rust reader in F2 and is listed in tech-contracts/CURRENT.md as open until then.
-- =====================================================================================================================================================================================================

-- 1) THE FOUNDER'S BRIDGE KEYS (id + fingerprint only; retire once, never changed, never deleted) ---------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_key (
  key_id      text PRIMARY KEY CHECK (key_id ~ '^[A-Za-z0-9_.:-]{3,64}$'),
  fingerprint bytea NOT NULL CHECK (octet_length(fingerprint) = 32),
  at          timestamptz NOT NULL DEFAULT clock_timestamp(),
  retired_at  timestamptz
);
CREATE OR REPLACE FUNCTION public.fbridge_key_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN
  IF TG_OP = 'DELETE' THEN RAISE EXCEPTION 'bridge keys are never deleted' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF OLD.retired_at IS NOT NULL OR NEW.retired_at IS NULL OR (NEW.key_id, NEW.fingerprint, NEW.at) IS DISTINCT FROM (OLD.key_id, OLD.fingerprint, OLD.at) THEN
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

-- 2) THE CROSSINGS: one hash chain PER STREAM, two phases (intent first, outcome after) -------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_crossing (
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  stream     text NOT NULL CHECK (stream IN ('glance', 'escalate')),
  seq        bigint NOT NULL CHECK (seq >= 1),
  at         timestamptz NOT NULL DEFAULT clock_timestamp(),
  phase      text NOT NULL CHECK (phase IN ('intent', 'outcome')),
  intent_id  bigint REFERENCES public.fbridge_crossing(id),
  purpose    text NOT NULL CHECK (purpose IN ('glance', 'escalate')),
  key_id     text NOT NULL REFERENCES public.fbridge_key(key_id),
  nonce_hash bytea NOT NULL CHECK (octet_length(nonce_hash) = 32),
  outcome    text CHECK (outcome IN ('ok', 'refused_off', 'refused_key', 'refused_stale', 'refused_rate', 'refused_replay', 'refused_purpose', 'failed', 'timeout')),
  resp_digest bytea CHECK (resp_digest IS NULL OR octet_length(resp_digest) = 32),
  echo_ok    boolean,
  prev_hash  bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash   bytea NOT NULL CHECK (octet_length(row_hash) = 32),
  CHECK (stream = purpose),
  CHECK ((phase = 'intent' AND intent_id IS NULL AND outcome IS NULL AND resp_digest IS NULL AND echo_ok IS NULL) OR (phase = 'outcome' AND intent_id IS NOT NULL AND outcome IS NOT NULL)),
  UNIQUE (stream, seq)
);
CREATE UNIQUE INDEX IF NOT EXISTS fbridge_crossing_nonce_uq ON public.fbridge_crossing (nonce_hash) WHERE phase = 'intent';
CREATE UNIQUE INDEX IF NOT EXISTS fbridge_crossing_one_outcome_uq ON public.fbridge_crossing (intent_id) WHERE phase = 'outcome';
CREATE INDEX IF NOT EXISTS fbridge_crossing_at_ix ON public.fbridge_crossing (at DESC);
CREATE OR REPLACE FUNCTION public.fbridge_row_hash(p_prev bytea, p_stream text, p_seq bigint, p_at timestamptz, p_phase text, p_intent bigint, p_purpose text, p_key text, p_outcome text, p_nonce bytea, p_resp bytea, p_echo boolean) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || convert_to(p_stream || '|' || p_seq::text || '|' || extract(epoch FROM p_at)::text || '|' || p_phase || '|' || coalesce(p_intent::text, '') || '|' || p_purpose || '|' || p_key || '|' || coalesce(p_outcome, '') || '|' || coalesce(p_echo::text, ''), 'UTF8') || p_nonce || coalesce(p_resp, ''::bytea))
$f$;
CREATE OR REPLACE FUNCTION public.fbridge_chain() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
DECLARE lseq bigint; lhash bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('fbridge_chain:' || NEW.stream, 0));   -- one writer per stream: two writers can never share one prev_hash
  SELECT seq, row_hash INTO lseq, lhash FROM public.fbridge_crossing WHERE stream = NEW.stream ORDER BY seq DESC LIMIT 1;
  NEW.seq := coalesce(lseq, 0) + 1;
  NEW.prev_hash := coalesce(lhash, decode(repeat('00', 32), 'hex'));
  NEW.at := clock_timestamp();
  NEW.row_hash := public.fbridge_row_hash(NEW.prev_hash, NEW.stream, NEW.seq, NEW.at, NEW.phase, NEW.intent_id, NEW.purpose, NEW.key_id, NEW.outcome, NEW.nonce_hash, NEW.resp_digest, NEW.echo_ok);
  RETURN NEW;
END $f$;
ALTER TABLE public.fbridge_crossing ENABLE ROW LEVEL SECURITY; ALTER TABLE public.fbridge_crossing FORCE ROW LEVEL SECURITY;
DROP TRIGGER IF EXISTS fbridge_chain ON public.fbridge_crossing;
CREATE TRIGGER fbridge_chain BEFORE INSERT ON public.fbridge_crossing FOR EACH ROW EXECUTE FUNCTION public.fbridge_chain();
DROP TRIGGER IF EXISTS fbridge_cross_ro ON public.fbridge_crossing;
CREATE TRIGGER fbridge_cross_ro BEFORE UPDATE OR DELETE ON public.fbridge_crossing FOR EACH ROW EXECUTE FUNCTION public.fbridge_append_only();
DROP TRIGGER IF EXISTS fbridge_cross_tr ON public.fbridge_crossing;
CREATE TRIGGER fbridge_cross_tr BEFORE TRUNCATE ON public.fbridge_crossing FOR EACH STATEMENT EXECUTE FUNCTION public.fbridge_append_only();

-- 3) HEAD SNAPSHOTS + VERIFIER RUNS (both append-only) ---------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_head (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  stream    text NOT NULL CHECK (stream IN ('glance', 'escalate')),
  seq       bigint NOT NULL CHECK (seq >= 1),
  head_hash bytea NOT NULL CHECK (octet_length(head_hash) = 32),
  at        timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (stream, seq)
);
CREATE TABLE IF NOT EXISTS public.fbridge_verify_run (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  at          timestamptz NOT NULL DEFAULT clock_timestamp(),
  stream      text NOT NULL CHECK (stream IN ('glance', 'escalate')),
  rows_checked bigint NOT NULL CHECK (rows_checked >= 0),
  ok          boolean NOT NULL,
  first_bad_seq bigint,
  verifier    text NOT NULL DEFAULT 'E210',
  CHECK (ok = (first_bad_seq IS NULL))
);
DO $g$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['fbridge_head', 'fbridge_verify_run'] LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE public.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON public.%I', t || '_ro', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.fbridge_append_only()', t || '_ro', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON public.%I', t || '_tr', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE TRUNCATE ON public.%I FOR EACH STATEMENT EXECUTE FUNCTION public.fbridge_append_only()', t || '_tr', t);
  END LOOP;
END $g$;

-- 4) DOORS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_key_register(p_uid uuid, p_key_id text, p_fingerprint bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_key_id IS NULL OR p_key_id !~ '^[A-Za-z0-9_.:-]{3,64}$' OR p_fingerprint IS NULL OR octet_length(p_fingerprint) <> 32 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF EXISTS (SELECT 1 FROM public.fbridge_key WHERE key_id = p_key_id) THEN RETURN jsonb_build_object('why', 'exists'); END IF;
  INSERT INTO public.fbridge_key (key_id, fingerprint) VALUES (p_key_id, p_fingerprint);
  PERFORM public.founder_audit_append(p_uid, 'bridge.key', 'bridge', 'bridge key registered, key id only, never the key', jsonb_build_object('what', 'registered', 'key_id', p_key_id));
  RETURN jsonb_build_object('why', 'ok');
END $f$;

CREATE OR REPLACE FUNCTION public.fbridge_key_retire(p_uid uuid, p_key_id text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  UPDATE public.fbridge_key SET retired_at = clock_timestamp() WHERE key_id = p_key_id AND retired_at IS NULL;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'no_live_key'); END IF;
  PERFORM public.founder_audit_append(p_uid, 'bridge.key', 'bridge', 'bridge key retired, key id only, never the key', jsonb_build_object('what', 'retired', 'key_id', p_key_id));
  RETURN jsonb_build_object('why', 'ok');
END $f$;

-- INTENT: written BEFORE the Rust reader calls the Desk. Refuses an unknown purpose, a bad nonce, an unregistered or retired key, a nonce used before (replay), and more than 60 intents a minute.
CREATE OR REPLACE FUNCTION public.fbridge_intent(p_uid uuid, p_purpose text, p_nonce_hash bytea, p_key_id text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE id bigint; w text;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('fbridge_door', 0));
  IF p_purpose IS NULL OR p_purpose NOT IN ('glance', 'escalate') OR p_nonce_hash IS NULL OR octet_length(p_nonce_hash) <> 32 OR p_key_id IS NULL THEN w := 'purpose';
  ELSIF NOT EXISTS (SELECT 1 FROM public.fbridge_key WHERE key_id = p_key_id AND retired_at IS NULL) THEN w := 'key';
  ELSIF EXISTS (SELECT 1 FROM public.fbridge_crossing WHERE phase = 'intent' AND nonce_hash = p_nonce_hash) THEN w := 'replay';
  ELSIF (SELECT count(*) FROM public.fbridge_crossing WHERE phase = 'intent' AND at > clock_timestamp() - interval '1 minute') >= 60 THEN w := 'rate';
  END IF;
  IF w IS NOT NULL THEN
    PERFORM public.founder_audit_append(p_uid, 'bridge.refused', 'bridge', 'bridge intent refused before any call, closed word only', jsonb_build_object('why', w));
    RETURN jsonb_build_object('why', w);
  END IF;
  INSERT INTO public.fbridge_crossing (stream, seq, phase, purpose, key_id, nonce_hash, prev_hash, row_hash) VALUES (p_purpose, 1, 'intent', p_purpose, p_key_id, p_nonce_hash, decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex')) RETURNING fbridge_crossing.id INTO id;   -- the chain trigger sets seq, prev_hash, at and row_hash
  PERFORM public.founder_audit_append(p_uid, 'bridge.intent', 'bridge', 'bridge crossing intent written before the call, purpose word only', jsonb_build_object('purpose', p_purpose));
  RETURN jsonb_build_object('why', 'ok', 'intent_id', id);
END $f$;

-- OUTCOME: after the call. An ok answer must echo the request nonce (WIMSE wimse-req-nonce): a different echo is stored as failed with echo_ok false.
CREATE OR REPLACE FUNCTION public.fbridge_outcome(p_uid uuid, p_intent bigint, p_outcome text, p_resp_digest bytea, p_echo_nonce_hash bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE i public.fbridge_crossing%ROWTYPE; echo boolean; o text := p_outcome;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF o IS NULL OR o NOT IN ('ok', 'refused_off', 'refused_key', 'refused_stale', 'refused_rate', 'refused_replay', 'refused_purpose', 'failed', 'timeout') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF p_resp_digest IS NOT NULL AND octet_length(p_resp_digest) <> 32 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT * INTO i FROM public.fbridge_crossing WHERE id = p_intent AND phase = 'intent';
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'no_intent'); END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('fbridge_door', 0));
  IF EXISTS (SELECT 1 FROM public.fbridge_crossing WHERE phase = 'outcome' AND intent_id = p_intent) THEN RETURN jsonb_build_object('why', 'already_closed'); END IF;
  IF o = 'ok' THEN
    echo := (p_echo_nonce_hash IS NOT NULL AND p_echo_nonce_hash = i.nonce_hash);
    IF NOT echo OR p_resp_digest IS NULL THEN o := 'failed'; END IF;
  END IF;
  INSERT INTO public.fbridge_crossing (stream, seq, phase, intent_id, purpose, key_id, nonce_hash, outcome, resp_digest, echo_ok, prev_hash, row_hash)
    VALUES (i.stream, 1, 'outcome', i.id, i.purpose, i.key_id, i.nonce_hash, o, p_resp_digest, echo, decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));
  PERFORM public.founder_audit_append(p_uid, 'bridge.outcome', 'bridge', 'bridge crossing outcome written after the call, closed word only', jsonb_build_object('purpose', i.purpose, 'outcome', o));
  RETURN jsonb_build_object('why', CASE WHEN o = 'failed' AND p_outcome = 'ok' THEN 'echo_mismatch' ELSE 'ok' END, 'outcome', o);
END $f$;

-- an intent with no outcome for 30 seconds is closed as timeout (the Rust reader calls this on its timer): no crossing stays open for ever
CREATE OR REPLACE FUNCTION public.fbridge_close_stale(p_uid uuid) RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE r record; n integer := 0;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN 0; END IF;
  FOR r IN SELECT i.id FROM public.fbridge_crossing i WHERE i.phase = 'intent' AND i.at < clock_timestamp() - interval '30 seconds'
           AND NOT EXISTS (SELECT 1 FROM public.fbridge_crossing o WHERE o.phase = 'outcome' AND o.intent_id = i.id) ORDER BY i.id LIMIT 100 LOOP
    PERFORM public.fbridge_outcome(p_uid, r.id, 'timeout', NULL, NULL);
    n := n + 1;
  END LOOP;
  RETURN n;
END $f$;

-- VERIFIER: recomputes every row of one stream, records the run (append-only)
CREATE OR REPLACE FUNCTION public.fbridge_verify(p_stream text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '30s' AS $f$
DECLARE r record; prev bytea := decode(repeat('00', 32), 'hex'); n bigint := 0; bad bigint; expect bigint := 1;
BEGIN
  IF p_stream IS NULL OR p_stream NOT IN ('glance', 'escalate') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  FOR r IN SELECT * FROM public.fbridge_crossing WHERE stream = p_stream ORDER BY seq LOOP
    n := n + 1;
    IF r.seq <> expect OR r.prev_hash <> prev OR r.row_hash <> public.fbridge_row_hash(r.prev_hash, r.stream, r.seq, r.at, r.phase, r.intent_id, r.purpose, r.key_id, r.outcome, r.nonce_hash, r.resp_digest, r.echo_ok) THEN bad := r.seq; EXIT; END IF;
    prev := r.row_hash; expect := expect + 1;
  END LOOP;
  INSERT INTO public.fbridge_verify_run (stream, rows_checked, ok, first_bad_seq) VALUES (p_stream, n, bad IS NULL, bad);
  RETURN jsonb_build_object('why', 'ok', 'stream', p_stream, 'rows', n, 'chain_ok', bad IS NULL);
END $f$;

-- HEAD SNAPSHOT: copies the current head of each stream when it moved since the last snapshot (idempotent); the Rust timer copies it outside the database in F2
CREATE OR REPLACE FUNCTION public.fbridge_head_take() RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE s text; h record; n integer := 0;
BEGIN
  FOREACH s IN ARRAY ARRAY['glance', 'escalate'] LOOP
    PERFORM pg_advisory_xact_lock(hashtextextended('fbridge_chain:' || s, 0));
    SELECT seq, row_hash INTO h FROM public.fbridge_crossing WHERE stream = s ORDER BY seq DESC LIMIT 1;
    IF FOUND AND NOT EXISTS (SELECT 1 FROM public.fbridge_head WHERE stream = s AND seq = h.seq) THEN INSERT INTO public.fbridge_head (stream, seq, head_hash) VALUES (s, h.seq, h.row_hash); n := n + 1; END IF;
  END LOOP;
  RETURN n;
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
    'last_head_age_s', (SELECT round(extract(epoch FROM clock_timestamp() - at))::int FROM public.fbridge_head ORDER BY id DESC LIMIT 1));
END $f$;

-- RIGHTS: service_role gets the doors only; the tables are closed to everybody but the owner
REVOKE ALL ON TABLE public.fbridge_key, public.fbridge_crossing, public.fbridge_head, public.fbridge_verify_run FROM PUBLIC, anon, authenticated, service_role;
DO $g$ DECLARE f text; BEGIN
  FOREACH f IN ARRAY ARRAY['public.fbridge_key_guard()', 'public.fbridge_append_only()', 'public.fbridge_row_hash(bytea,text,bigint,timestamptz,text,bigint,text,text,text,bytea,bytea,boolean)', 'public.fbridge_chain()',
    'public.fbridge_key_register(uuid,text,bytea)', 'public.fbridge_key_retire(uuid,text)', 'public.fbridge_intent(uuid,text,bytea,text)', 'public.fbridge_outcome(uuid,bigint,text,bytea,bytea)', 'public.fbridge_close_stale(uuid)',
    'public.fbridge_verify(text)', 'public.fbridge_head_take()', 'public.fbridge_status(uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
  END LOOP;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    GRANT EXECUTE ON FUNCTION public.fbridge_key_register(uuid,text,bytea), public.fbridge_key_retire(uuid,text), public.fbridge_intent(uuid,text,bytea,text), public.fbridge_outcome(uuid,bigint,text,bytea,bytea),
      public.fbridge_close_stale(uuid), public.fbridge_verify(text), public.fbridge_head_take(), public.fbridge_status(uuid) TO service_role;
  END IF;
END $g$;

-- SELFTEST: rolls back through an exception, leaves no row behind ------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_selftest() RETURNS text LANGUAGE plpgsql SET search_path = pg_catalog, public AS $t$
DECLARE fu uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); k text := 'zz-selftest-key'; fp bytea := sha256(convert_to('fp-' || sfx, 'UTF8')); n1 bytea := sha256(convert_to('n1-' || sfx, 'UTF8'));
  n2 bytea := sha256(convert_to('n2-' || sfx, 'UTF8')); d bytea := sha256(convert_to('resp-' || sfx, 'UTF8')); r jsonb; i1 bigint; i2 bigint; ok boolean; i integer; st text;
BEGIN
  BEGIN
    SELECT user_id INTO fu FROM public.founder_accounts ORDER BY user_id LIMIT 1;
    IF fu IS NULL THEN RAISE EXCEPTION 'E210 selftest: needs a founder account (E102)'; END IF;
    IF public.fbridge_key_register(gen_random_uuid(), k, fp) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E210 selftest: a non-founder must not register a key'; END IF;
    IF public.fbridge_key_register(fu, k, decode('00', 'hex')) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E210 selftest: a short fingerprint must be refused'; END IF;
    IF public.fbridge_key_register(fu, k, fp) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E210 selftest: the founder registers a key'; END IF;
    IF public.fbridge_key_register(fu, k, fp) ->> 'why' <> 'exists' THEN RAISE EXCEPTION 'E210 selftest: the same key id twice must be refused'; END IF;
    IF public.fbridge_intent(gen_random_uuid(), 'glance', n1, k) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E210 selftest: a non-founder must not write an intent'; END IF;
    IF public.fbridge_intent(fu, 'everything', n1, k) ->> 'why' <> 'purpose' THEN RAISE EXCEPTION 'E210 selftest: an unknown purpose must be refused'; END IF;
    IF public.fbridge_intent(fu, 'glance', n1, 'zz-unknown-key') ->> 'why' <> 'key' THEN RAISE EXCEPTION 'E210 selftest: an unregistered key must be refused'; END IF;
    r := public.fbridge_intent(fu, 'glance', n1, k);
    IF r ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E210 selftest: a good intent must be written'; END IF;
    i1 := (r ->> 'intent_id')::bigint;
    IF public.fbridge_intent(fu, 'glance', n1, k) ->> 'why' <> 'replay' THEN RAISE EXCEPTION 'E210 selftest: the same nonce twice is a replay'; END IF;
    IF public.fbridge_outcome(fu, i1, 'ok', d, n2) ->> 'why' <> 'echo_mismatch' THEN RAISE EXCEPTION 'E210 selftest: a wrong nonce echo must be stored as failed'; END IF;
    IF (SELECT outcome FROM public.fbridge_crossing WHERE phase = 'outcome' AND intent_id = i1) <> 'failed' OR (SELECT echo_ok FROM public.fbridge_crossing WHERE phase = 'outcome' AND intent_id = i1) IS NOT FALSE THEN RAISE EXCEPTION 'E210 selftest: echo mismatch row'; END IF;
    IF public.fbridge_outcome(fu, i1, 'ok', d, n1) ->> 'why' <> 'already_closed' THEN RAISE EXCEPTION 'E210 selftest: one outcome per intent'; END IF;
    r := public.fbridge_intent(fu, 'glance', n2, k); i2 := (r ->> 'intent_id')::bigint;
    r := public.fbridge_outcome(fu, i2, 'ok', d, n2);
    IF r ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E210 selftest: a good outcome with the right echo'; END IF;
    IF (SELECT echo_ok FROM public.fbridge_crossing WHERE phase = 'outcome' AND intent_id = i2) IS NOT TRUE THEN RAISE EXCEPTION 'E210 selftest: the echo is recorded true'; END IF;
    IF public.fbridge_outcome(fu, 999999999, 'ok', d, n2) ->> 'why' <> 'no_intent' THEN RAISE EXCEPTION 'E210 selftest: an unknown intent must be refused'; END IF;
    IF public.fbridge_outcome(fu, i2, 'bogus', d, n2) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E210 selftest: an unknown outcome word must be refused'; END IF;
    IF (SELECT count(*) FROM public.fbridge_crossing WHERE stream = 'glance' AND key_id = k) <> 4 THEN RAISE EXCEPTION 'E210 selftest: two intents + two outcomes'; END IF;
    IF (SELECT array_agg(seq ORDER BY seq) FROM public.fbridge_crossing WHERE stream = 'glance' AND key_id = k) <> ARRAY[(SELECT min(seq) FROM public.fbridge_crossing WHERE stream = 'glance' AND key_id = k)::bigint + 0, (SELECT min(seq) + 1 FROM public.fbridge_crossing WHERE stream = 'glance' AND key_id = k), (SELECT min(seq) + 2 FROM public.fbridge_crossing WHERE stream = 'glance' AND key_id = k), (SELECT min(seq) + 3 FROM public.fbridge_crossing WHERE stream = 'glance' AND key_id = k)] THEN RAISE EXCEPTION 'E210 selftest: the sequence has no gap'; END IF;
    -- a second stream has its own chain
    IF (public.fbridge_intent(fu, 'escalate', sha256(convert_to('n3-' || sfx, 'UTF8')), k) ->> 'why') <> 'ok' THEN RAISE EXCEPTION 'E210 selftest: the escalate stream works'; END IF;
    IF (SELECT seq FROM public.fbridge_crossing WHERE stream = 'escalate' AND key_id = k) <> (SELECT coalesce(max(seq), 0) FROM public.fbridge_crossing WHERE stream = 'escalate' AND key_id = k) THEN RAISE EXCEPTION 'E210 selftest: escalate chain'; END IF;
    -- verifier, heads, status
    IF NOT (public.fbridge_verify('glance') ->> 'chain_ok')::boolean OR NOT (public.fbridge_verify('escalate') ->> 'chain_ok')::boolean THEN RAISE EXCEPTION 'E210 selftest: the chains must verify'; END IF;
    IF public.fbridge_head_take() < 1 OR public.fbridge_head_take() <> 0 THEN RAISE EXCEPTION 'E210 selftest: head snapshot is taken once and is idempotent'; END IF;
    IF public.fbridge_verify('nope') ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E210 selftest: unknown stream must be refused'; END IF;
    IF public.fbridge_status(gen_random_uuid()) ->> 'why' <> 'not_founder' OR public.fbridge_status(fu) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E210 selftest: the status door answers the founder only'; END IF;
    IF (public.fbridge_status(fu) ->> 'open_intents')::int < 1 THEN RAISE EXCEPTION 'E210 selftest: the escalate intent is still open'; END IF;
    -- append-only
    ok := false; BEGIN UPDATE public.fbridge_crossing SET key_id = k WHERE id = i1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E210 selftest: a crossing row cannot be changed'; END IF;
    ok := false; BEGIN DELETE FROM public.fbridge_crossing WHERE id = i1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E210 selftest: a crossing row cannot be deleted'; END IF;
    ok := false; BEGIN UPDATE public.fbridge_head SET seq = seq; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E210 selftest: heads are append-only'; END IF;
    ok := false; BEGIN DELETE FROM public.fbridge_verify_run; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E210 selftest: verifier runs are append-only'; END IF;
    ok := false; BEGIN UPDATE public.fbridge_key SET fingerprint = sha256('x'::bytea) WHERE key_id = k; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E210 selftest: a key cannot be changed, only retired'; END IF;
    -- key retire: refused afterwards
    IF public.fbridge_key_retire(fu, k) ->> 'why' <> 'ok' OR public.fbridge_key_retire(fu, k) ->> 'why' <> 'no_live_key' THEN RAISE EXCEPTION 'E210 selftest: retire once'; END IF;
    IF public.fbridge_intent(fu, 'glance', sha256(convert_to('n4-' || sfx, 'UTF8')), k) ->> 'why' <> 'key' THEN RAISE EXCEPTION 'E210 selftest: a retired key is refused'; END IF;
    -- rate limit (a fresh live key)
    IF public.fbridge_key_register(fu, k || '-2', fp) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E210 selftest: second key'; END IF;
    FOR i IN 1..70 LOOP
      r := public.fbridge_intent(fu, 'glance', sha256(convert_to('r' || i || '-' || sfx, 'UTF8')), k || '-2');
      EXIT WHEN r ->> 'why' <> 'ok';
    END LOOP;
    IF r ->> 'why' <> 'rate' THEN RAISE EXCEPTION 'E210 selftest: the 61st intent in a minute must be refused'; END IF;
    -- tamper proof: the stored hash must change when any covered field changes (the verifier compares exactly this)
    IF NOT EXISTS (SELECT 1 FROM public.fbridge_crossing c WHERE c.id = i1 AND c.row_hash = public.fbridge_row_hash(c.prev_hash, c.stream, c.seq, c.at, c.phase, c.intent_id, c.purpose, c.key_id, c.outcome, c.nonce_hash, c.resp_digest, c.echo_ok)) THEN RAISE EXCEPTION 'E210 selftest: the stored hash recomputes'; END IF;
    IF EXISTS (SELECT 1 FROM public.fbridge_crossing c WHERE c.id = i1 AND c.row_hash = public.fbridge_row_hash(c.prev_hash, c.stream, c.seq, c.at, c.phase, c.intent_id, c.purpose, k || '-2', c.outcome, c.nonce_hash, c.resp_digest, c.echo_ok)) THEN RAISE EXCEPTION 'E210 selftest: a changed key id must change the hash'; END IF;
    RAISE EXCEPTION 'E210 SELFTEST PASSED' USING ERRCODE = 'P0BF2';
  EXCEPTION WHEN SQLSTATE 'P0BF2' THEN st := 'E210 selftest ALL RULES PASSED';
  END;
  RETURN st;
END $t$;
REVOKE ALL ON FUNCTION public.fbridge_selftest() FROM PUBLIC, anon, authenticated, service_role;
SELECT public.fbridge_selftest();
