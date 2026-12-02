
-- E213 (phase BL-29CC1-D4a, SIDE: FOUNDER, his order 2 Dec 2026 16:57 + 17:20 "FOUNDER AND ANEXOMAIL OS ... DUNIYA KA ADVANCE WEBSEARCH KE BAAD RULE 52 HYBRID"): the SQL of the FOUNDER half of the live wire between the Founder OS and the Anexomail Command Center OS (the Desk half, AD56, is GREEN). NEW file; E210, E211, E212 are NOT touched. FOUNDER tables only (fbridge_*), never a Desk name.
-- =====================================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E210 (public.fbridge_key with its two fingerprints and retire-once guard, fbridge_key_register, fbridge_append_only, the file style), E211 (doors and rights block), E212 (public.fbridge_esc_outbox and fbridge_esc_event: the sender state this file only READS), E102 (public.founder_audit_append, the one writer of the founder audit line), E203 (public.fvault_is_founder, the founder check every door starts with).
-- ADVANCE-RESEARCH: [BL-29CC1-D4a] docs/claude/D4-BL-29CC1D4A-FEATURE-CHECKLIST-02DEC.md + docs/claude/BLUEPRINT-ABC-01NOV.md (BL-29CC1-D4a WEB SEARCH RESULT, 2 Dec 2026) + tech-contracts/CURRENT.md "BL-29CC1-D4a FOUNDER CONTRACT". RULE 52 HYBRID: the founder key is the composite id-MLDSA65-Ed25519-SHA512 (both halves must verify, E210); this file records the out-of-band ceremony for BOTH fingerprints and keeps a persisted, hash-chained kill switch for the sender. WEB SEARCH 2 Dec 2026 (told to the gate): (a) RFC 7638 JWK thumbprint + key fingerprint verification study (arXiv 2306.04574): a fingerprint is a SHA-256 hash over a canonical form of the key, compared OUT OF BAND at full length; (b) persisted kill switch: an emergency stop that survives a restart and is written to an append-only audit; (c) NIST SP 800-57 Part 1 cryptoperiod: a key has a defined life and an alert before it ends (80 days warn, 90 days critical).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E213.sql
-- WHAT IT ADDS: public.fbridge_ceremony (append-only record that the founder compared the two fingerprints for a LIVE key), public.fbridge_pause (append-only SHA-256 hash-chained pause and resume ledger, closed words panic / owner / resume), doors fbridge_pause_set, fbridge_pause_state, fbridge_pause_audit, fbridge_pause_root, fbridge_ceremony_record, fbridge_key_age, fbridge_wire_status, and fbridge_wire_selftest.
-- WORLD-CLASS PARTS (2 Dec 2026, after his 17:55 question): (1) the pause hash is domain-separated and length-prefixed (anexo-fbridge-pause-v1); (2) fbridge_pause_root gives the RFC 9162 Merkle root and an inclusion proof over the pause ledger, reusing the E210 functions, so a copy outside the database proves nothing was removed; (3) FAIL CLOSED ceremony gate: fbridge_pause_state answers paused (reason ceremony) while a live key has no recorded out-of-band comparison.
-- WHAT IT NEVER DOES: it never stores a key, a seed or a signature (rows hold words, ids, SHA-256 digests and times), never calls the Desk, never touches E210, E211 or E212, never changes an outbox row.
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the doors only; PUBLIC, anon and authenticated have nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the comparison of the two fingerprints is made by the founder with his eyes (out of band); SQL records that he said it matched, it cannot see it. A pause stops the sender on the founder side only; the Desk window is closed by the Desk owner (AD56). The key age counts from the day the key was registered here.
-- =====================================================================================================================================================================================================

-- 1) THE KEY CEREMONY RECORD (append-only; one row per confirmation) -----------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_ceremony (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  key_id    text NOT NULL REFERENCES public.fbridge_key (key_id),
  own_fp    bytea NOT NULL CHECK (octet_length(own_fp) = 32),
  peer_fp   bytea NOT NULL CHECK (octet_length(peer_fp) = 32),
  by_uid    uuid NOT NULL,
  at        timestamptz NOT NULL DEFAULT clock_timestamp(),
  CHECK (own_fp <> peer_fp)
);

-- 2) THE PERSISTED KILL SWITCH (append-only, hash-chained) -----------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_pause (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  paused    boolean NOT NULL,
  reason    text NOT NULL CHECK (reason IN ('panic', 'owner', 'resume')),
  by_uid    uuid NOT NULL,
  at        timestamptz NOT NULL DEFAULT clock_timestamp(),
  prev_hash bytea CHECK (prev_hash IS NULL OR octet_length(prev_hash) = 32),
  row_hash  bytea NOT NULL CHECK (octet_length(row_hash) = 32),
  CHECK (paused = (reason <> 'resume'))
);
CREATE OR REPLACE FUNCTION public.fbridge_pause_hash(p_prev bytea, p_paused boolean, p_reason text, p_uid uuid, p_at timestamptz) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  -- domain separation (label + version) and a length prefix on every text field, so two different rows can never share one byte string
  SELECT sha256(convert_to('anexo-fbridge-pause-v1', 'UTF8') || '\x00'::bytea || coalesce(p_prev, ''::bytea) || '\x00'::bytea
    || convert_to(p_paused::text, 'UTF8') || '\x00'::bytea || convert_to(length(p_reason)::text || ':' || p_reason, 'UTF8') || '\x00'::bytea
    || convert_to(p_uid::text, 'UTF8') || '\x00'::bytea || convert_to(extract(epoch FROM p_at)::text, 'UTF8'))
$f$;
CREATE OR REPLACE FUNCTION public.fbridge_pause_chain() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
DECLARE p bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('fbridge_pause'));
  SELECT row_hash INTO p FROM public.fbridge_pause ORDER BY id DESC LIMIT 1;
  NEW.prev_hash := p;
  NEW.row_hash := public.fbridge_pause_hash(p, NEW.paused, NEW.reason, NEW.by_uid, NEW.at);
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fbridge_pause_chain_tr ON public.fbridge_pause;
CREATE TRIGGER fbridge_pause_chain_tr BEFORE INSERT ON public.fbridge_pause FOR EACH ROW EXECUTE FUNCTION public.fbridge_pause_chain();

DO $t$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['fbridge_ceremony', 'fbridge_pause'] LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE public.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON public.%I', t || '_ro', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.fbridge_append_only()', t || '_ro', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON public.%I', t || '_tr', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE TRUNCATE ON public.%I FOR EACH STATEMENT EXECUTE FUNCTION public.fbridge_append_only()', t || '_tr', t);
    EXECUTE format('REVOKE ALL ON TABLE public.%I FROM PUBLIC, anon, authenticated, service_role', t);
  END LOOP;
END $t$;

-- 3) DOORS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_pause_set(p_uid uuid, p_paused boolean, p_reason text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE cur boolean;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_paused IS NULL OR p_reason IS NULL OR p_reason NOT IN ('panic', 'owner', 'resume') OR p_paused <> (p_reason <> 'resume') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('fbridge_pause'));
  SELECT paused INTO cur FROM public.fbridge_pause ORDER BY id DESC LIMIT 1;
  IF coalesce(cur, false) = p_paused THEN RETURN jsonb_build_object('why', 'ok', 'paused', p_paused, 'changed', false); END IF;
  INSERT INTO public.fbridge_pause (paused, reason, by_uid) VALUES (p_paused, p_reason, p_uid);
  PERFORM public.founder_audit_append(p_uid, 'bridge.pause', 'bridge', 'founder bridge sender pause or resume, word only', jsonb_build_object('what', p_reason, 'paused', p_paused));
  RETURN jsonb_build_object('why', 'ok', 'paused', p_paused, 'changed', true);
END $f$;

CREATE OR REPLACE FUNCTION public.fbridge_pause_state() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
  -- FAIL CLOSED: the sender is paused when the ledger says so OR when a live key exists whose fingerprints were never compared out of band (ceremony)
  WITH l AS (SELECT paused, reason, extract(epoch FROM at)::bigint AS at FROM public.fbridge_pause ORDER BY id DESC LIMIT 1),
       k AS (SELECT key_id FROM public.fbridge_key WHERE retired_at IS NULL ORDER BY at DESC LIMIT 1)
  SELECT CASE
    WHEN (SELECT paused FROM l) IS TRUE THEN jsonb_build_object('paused', true, 'reason', (SELECT reason FROM l), 'at', (SELECT at FROM l))
    WHEN EXISTS (SELECT 1 FROM k) AND NOT EXISTS (SELECT 1 FROM public.fbridge_ceremony c JOIN k ON k.key_id = c.key_id) THEN jsonb_build_object('paused', true, 'reason', 'ceremony', 'at', 0)
    ELSE jsonb_build_object('paused', false, 'reason', coalesce((SELECT reason FROM l), 'none'), 'at', coalesce((SELECT at FROM l), 0)) END
$f$;

CREATE OR REPLACE FUNCTION public.fbridge_pause_audit(p_uid uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  RETURN jsonb_build_object('why', 'ok', 'rows', (SELECT count(*) FROM public.fbridge_pause),
    'bad', (SELECT count(*) FROM (SELECT p.id, p.row_hash, p.prev_hash, lag(p.row_hash) OVER (ORDER BY p.id) AS before, p.paused, p.reason, p.by_uid, p.at FROM public.fbridge_pause p) c
            WHERE c.prev_hash IS DISTINCT FROM c.before OR c.row_hash <> public.fbridge_pause_hash(c.before, c.paused, c.reason, c.by_uid, c.at)));
END $f$;

-- RFC 9162 Merkle root + inclusion proof over the pause ledger (the E210 functions fbridge_mth / fbridge_path / fbridge_inclusion_verify are reused, not copied): a copy of the root held outside the database proves no pause row was removed or rewritten
CREATE OR REPLACE FUNCTION public.fbridge_pause_root(p_uid uuid, p_seq bigint DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '10s' AS $f$
DECLARE leaves bytea[]; n integer; root bytea; path bytea[]; h bytea; prf jsonb := '[]'::jsonb; sq bigint;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  SELECT array_agg(row_hash ORDER BY id) INTO leaves FROM public.fbridge_pause;
  n := coalesce(array_length(leaves, 1), 0);
  IF n = 0 THEN RETURN jsonb_build_object('why', 'ok', 'size', 0, 'root', encode(public.fbridge_mth(ARRAY[]::bytea[]), 'hex')); END IF;
  root := public.fbridge_mth(leaves); sq := coalesce(p_seq, n);
  IF sq < 1 OR sq > n THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  path := public.fbridge_path((sq - 1)::integer, leaves);
  FOREACH h IN ARRAY path LOOP prf := prf || to_jsonb(encode(h, 'hex')); END LOOP;
  RETURN jsonb_build_object('why', 'ok', 'size', n, 'root', encode(root, 'hex'), 'index', sq - 1, 'leaf', encode(leaves[sq], 'hex'), 'proof', prf, 'verified', public.fbridge_inclusion_verify(leaves[sq], sq - 1, n, prf, root));
END $f$;

CREATE OR REPLACE FUNCTION public.fbridge_ceremony_record(p_uid uuid, p_key_id text, p_own_fp bytea, p_peer_fp bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_key_id IS NULL OR p_own_fp IS NULL OR p_peer_fp IS NULL OR octet_length(p_own_fp) <> 32 OR octet_length(p_peer_fp) <> 32 OR p_own_fp = p_peer_fp THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT EXISTS (SELECT 1 FROM public.fbridge_key WHERE key_id = p_key_id AND retired_at IS NULL) THEN RETURN jsonb_build_object('why', 'no_live_key'); END IF;
  INSERT INTO public.fbridge_ceremony (key_id, own_fp, peer_fp, by_uid) VALUES (p_key_id, p_own_fp, p_peer_fp, p_uid);
  PERFORM public.founder_audit_append(p_uid, 'bridge.ceremony', 'bridge', 'founder compared the two key fingerprints out of band, key id only', jsonb_build_object('what', 'compared', 'key_id', p_key_id));
  RETURN jsonb_build_object('why', 'ok');
END $f$;

CREATE OR REPLACE FUNCTION public.fbridge_key_age(p_uid uuid, p_warn integer DEFAULT 80, p_crit integer DEFAULT 90) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
DECLARE k record; d integer;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_warn IS NULL OR p_crit IS NULL OR p_warn < 1 OR p_crit <= p_warn OR p_crit > 365 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT key_id, at INTO k FROM public.fbridge_key WHERE retired_at IS NULL ORDER BY at DESC LIMIT 1;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'ok', 'level', 'none'); END IF;
  d := floor(extract(epoch FROM (clock_timestamp() - k.at)) / 86400)::integer;
  RETURN jsonb_build_object('why', 'ok', 'key_id', k.key_id, 'age_days', d, 'level', CASE WHEN d >= p_crit THEN 'critical' WHEN d >= p_warn THEN 'warn' ELSE 'ok' END);
END $f$;

CREATE OR REPLACE FUNCTION public.fbridge_wire_status(p_uid uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
DECLARE k text;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  SELECT key_id INTO k FROM public.fbridge_key WHERE retired_at IS NULL ORDER BY at DESC LIMIT 1;
  RETURN jsonb_build_object('why', 'ok', 'key_registered', k IS NOT NULL, 'key_id', k,
    'ceremony_done', EXISTS (SELECT 1 FROM public.fbridge_ceremony c WHERE c.key_id = k),
    'paused', (public.fbridge_pause_state() ->> 'paused')::boolean,
    'key_level', public.fbridge_key_age(p_uid) ->> 'level',
    'escalations_waiting', (SELECT count(*) FROM public.fbridge_esc_outbox o WHERE NOT EXISTS (SELECT 1 FROM public.fbridge_esc_event e WHERE e.outbox_id = o.id AND e.kind IN ('sent', 'refused', 'quarantined'))));
END $f$;

-- 4) RIGHTS -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DO $g$ DECLARE f text; BEGIN
  FOREACH f IN ARRAY ARRAY['public.fbridge_pause_hash(bytea,boolean,text,uuid,timestamptz)', 'public.fbridge_pause_set(uuid,boolean,text)', 'public.fbridge_pause_state()', 'public.fbridge_pause_audit(uuid)', 'public.fbridge_pause_root(uuid,bigint)', 'public.fbridge_ceremony_record(uuid,text,bytea,bytea)', 'public.fbridge_key_age(uuid,integer,integer)', 'public.fbridge_wire_status(uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
  END LOOP;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    GRANT EXECUTE ON FUNCTION public.fbridge_pause_set(uuid,boolean,text), public.fbridge_pause_state(), public.fbridge_pause_audit(uuid), public.fbridge_pause_root(uuid,bigint), public.fbridge_ceremony_record(uuid,text,bytea,bytea), public.fbridge_key_age(uuid,integer,integer), public.fbridge_wire_status(uuid) TO service_role;
  END IF;
END $g$;

-- 5) SELFTEST (rolled back; P0BF8 = success) ----------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_wire_selftest() RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public AS $t$
DECLARE fu uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); kid text := 'k213-' || substr(sfx, 1, 12); r jsonb; ok boolean; fa bytea := sha256('a'::bytea); fb bytea := sha256('b'::bytea); fc bytea := sha256('c'::bytea);
BEGIN
  BEGIN
    SELECT user_id INTO fu FROM public.founder_accounts ORDER BY user_id LIMIT 1;
    IF fu IS NULL THEN RAISE EXCEPTION 'E213 selftest: needs a founder account (E102)'; END IF;
    IF public.fbridge_pause_set(gen_random_uuid(), true, 'panic') ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E213 selftest: a non-founder must not pause'; END IF;
    IF public.fbridge_pause_set(fu, true, 'bogus') ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E213 selftest: an unknown word must be refused'; END IF;
    IF public.fbridge_pause_set(fu, false, 'panic') ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E213 selftest: a pause word with paused false must be refused'; END IF;
    IF public.fbridge_pause_set(fu, true, 'resume') ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E213 selftest: resume with paused true must be refused'; END IF;
    r := public.fbridge_pause_set(fu, true, 'panic');
    IF r ->> 'why' <> 'ok' OR NOT (r ->> 'changed')::boolean OR NOT (public.fbridge_pause_state() ->> 'paused')::boolean OR public.fbridge_pause_state() ->> 'reason' <> 'panic' THEN RAISE EXCEPTION 'E213 selftest: a panic pause must stick'; END IF;
    r := public.fbridge_pause_set(fu, true, 'owner');
    IF r ->> 'why' <> 'ok' OR (r ->> 'changed')::boolean THEN RAISE EXCEPTION 'E213 selftest: pausing twice must change nothing'; END IF;
    r := public.fbridge_pause_set(fu, false, 'resume');
    IF r ->> 'why' <> 'ok' OR NOT (r ->> 'changed')::boolean OR (public.fbridge_pause_state() ->> 'paused')::boolean THEN RAISE EXCEPTION 'E213 selftest: resume must release the pause'; END IF;
    IF (public.fbridge_pause_audit(fu) ->> 'bad')::int <> 0 OR (public.fbridge_pause_audit(fu) ->> 'rows')::int < 2 THEN RAISE EXCEPTION 'E213 selftest: the pause chain must verify'; END IF;
    -- RFC 9162: the Merkle root and the inclusion proof of the newest and the first pause row verify; a tampered leaf does not
    r := public.fbridge_pause_root(fu);
    IF r ->> 'why' <> 'ok' OR NOT (r ->> 'verified')::boolean OR (r ->> 'size')::int < 2 THEN RAISE EXCEPTION 'E213 selftest: the pause Merkle proof must verify'; END IF;
    IF NOT (public.fbridge_pause_root(fu, 1) ->> 'verified')::boolean THEN RAISE EXCEPTION 'E213 selftest: the first pause row must be provable'; END IF;
    IF public.fbridge_inclusion_verify(sha256('x'::bytea), (r ->> 'index')::bigint, (r ->> 'size')::bigint, r -> 'proof', decode(r ->> 'root', 'hex')) THEN RAISE EXCEPTION 'E213 selftest: a wrong leaf must not verify'; END IF;
    IF public.fbridge_pause_root(fu, 0) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E213 selftest: a bad index must be refused'; END IF;
    -- the ceremony needs a LIVE key and two different fingerprints
    IF public.fbridge_ceremony_record(fu, kid, fa, fb) ->> 'why' <> 'no_live_key' THEN RAISE EXCEPTION 'E213 selftest: no ceremony for an unknown key'; END IF;
    IF public.fbridge_key_register(fu, kid, fa, fc) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E213 selftest: the test key must register'; END IF;
    IF public.fbridge_ceremony_record(fu, kid, fa, fa) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E213 selftest: equal fingerprints must be refused'; END IF;
    -- fail closed: a live key with no ceremony pauses the sender with the word ceremony; after the ceremony it runs
    IF public.fbridge_pause_state() ->> 'reason' <> 'ceremony' OR NOT (public.fbridge_pause_state() ->> 'paused')::boolean THEN RAISE EXCEPTION 'E213 selftest: a live key without a ceremony must pause the sender'; END IF;
    IF public.fbridge_ceremony_record(fu, kid, fa, fb) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E213 selftest: a ceremony for a live key must be recorded'; END IF;
    IF (public.fbridge_pause_state() ->> 'paused')::boolean THEN RAISE EXCEPTION 'E213 selftest: after the ceremony the sender may run'; END IF;
    IF NOT (public.fbridge_wire_status(fu) ->> 'ceremony_done')::boolean OR NOT (public.fbridge_wire_status(fu) ->> 'key_registered')::boolean THEN RAISE EXCEPTION 'E213 selftest: the status must show key and ceremony'; END IF;
    -- key age: a fresh key is ok, numbers are checked
    IF public.fbridge_key_age(fu) ->> 'level' <> 'ok' THEN RAISE EXCEPTION 'E213 selftest: a fresh key is ok'; END IF;
    IF public.fbridge_key_age(fu, 90, 80) ->> 'why' <> 'bad_input' OR public.fbridge_key_age(fu, 0, 10) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E213 selftest: warn and critical must be checked'; END IF;
    IF public.fbridge_key_age(fu, 1, 2) ->> 'level' <> 'ok' THEN RAISE EXCEPTION 'E213 selftest: age 0 days with warn 1 is still ok'; END IF;
    IF public.fbridge_key_age(gen_random_uuid()) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E213 selftest: a non-founder must not read the age'; END IF;
    -- the tables cannot change
    ok := false; BEGIN UPDATE public.fbridge_pause SET reason = 'owner'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E213 selftest: a pause row must not change'; END IF;
    ok := false; BEGIN DELETE FROM public.fbridge_ceremony; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E213 selftest: a ceremony row must not be deleted'; END IF;
    RAISE EXCEPTION 'E213 SELFTEST PASSED' USING ERRCODE = 'P0BF8';
  EXCEPTION WHEN SQLSTATE 'P0BF8' THEN RETURN 'E213 selftest ALL RULES PASSED';
  END;
END $t$;
REVOKE ALL ON FUNCTION public.fbridge_wire_selftest() FROM PUBLIC, anon, authenticated, service_role;
SELECT public.fbridge_wire_selftest();
