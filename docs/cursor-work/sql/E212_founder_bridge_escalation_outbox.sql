
-- E212 (phase BL-29CC1-F3, SIDE: FOUNDER, his order 2 Dec 2026 00:17 "SHURU KERO ... RULE 52 HYBRID AUR WEB SEARCH"): the SQL half of the founder SENDER of an escalation. A founder escalation is written to a durable OUTBOX first, then sent over the hybrid bridge by the Rust sender, retried with backoff and jitter, and ends as a sent case number or a closed refusal. NEW file on top of E210 and E211; nothing older is touched. FOUNDER tables and doors only (fbridge_esc_*), no Desk table, key or route is named (Desk Isolation law).
-- =====================================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E210 (public.fbridge_crossing with purpose escalate already allowed, fbridge_intent and fbridge_outcome, fbridge_key, fbridge_append_only guard), E211 (file style, doors, rights block, selftest pattern), E102 (public.founder_audit_append, the one writer of the founder audit line), E203 (public.fvault_is_founder).
-- ADVANCE-RESEARCH: [BL-29CC1-F3] docs/claude/F3-BL-29CC1-FEATURE-CHECKLIST-01DEC.md (lines F3-1 to F3-6, F3-17, F3-19). WEB SEARCH 2 Dec 2026 (told to the gate): transactional outbox (durable row before the call, at-least-once, one stable event id, lease claim, exponential backoff WITH jitter and a maximum, quarantine a poison row, immutable payload); IETF WIMSE HTTP signature draft 08 (a retry is a NEW signature with a fresh nonce); IETF Idempotency-Key draft 07 (same key + other payload = conflict); circuit breaker (Rust side). RULE 52 HYBRID: the Rust sender signs every attempt with Ed25519 AND ML-DSA-65 and believes an answer only when both Desk signatures verified; this file never sees a key or a signature.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E212.sql
-- WHAT IT ADDS: public.fbridge_esc_outbox (immutable payload + SHA-256, one row per request id), public.fbridge_esc_event (append-only state log: queued, attempt, waiting, sent, refused, failed, quarantined), public.fbridge_esc_backoff (exponential, jitter up to 25 percent, cap 1 hour), doors fbridge_esc_queue, fbridge_esc_claim (lease, 10 sends a minute, 8 attempts then quarantine), fbridge_esc_result, fbridge_esc_list, fbridge_esc_audit, selftest fbridge_esc_selftest().
-- WHAT IT NEVER DOES: it never calls the Desk, never holds a key or a signature, never puts the note into the founder audit line (words and case numbers only), never lets a payload change after it is queued.
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the doors only; PUBLIC, anon and authenticated have nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: delivery is AT-LEAST-ONCE (a crash after the Desk made the case but before the result is written means one more try, which the Desk answers with the SAME case because the request id is stable); until the owner registers keys on both sides and switches the Desk bridge on, every try ends as the word off and the row simply WAITS (no attempt is burnt).
-- =====================================================================================================================================================================================================

-- 1) THE OUTBOX (immutable) -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_esc_outbox (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  request_id     text NOT NULL UNIQUE CHECK (request_id ~ '^[A-Za-z0-9_-]{16,64}$'),
  company        text NOT NULL CHECK (company ~ '^[A-Za-z0-9_.:-]{3,64}$'),
  reason         text NOT NULL CHECK (reason IN ('payment_not_active','features_missing','limit_reached','grace_period','suspended','cannot_sign_in','mail_not_delivered','attachment_blocked','many_customers','other')),
  priority       text NOT NULL CHECK (priority IN ('urgent', 'high', 'normal')),
  note           text NOT NULL DEFAULT '' CHECK (length(note) <= 280),
  payload_sha256 bytea NOT NULL CHECK (octet_length(payload_sha256) = 32),
  at             timestamptz NOT NULL DEFAULT clock_timestamp()
);
-- 2) THE STATE LOG (append-only) --------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_esc_event (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  outbox_id      bigint NOT NULL REFERENCES public.fbridge_esc_outbox (id),
  kind           text NOT NULL CHECK (kind IN ('queued', 'attempt', 'waiting', 'sent', 'refused', 'failed', 'quarantined')),
  attempt_no     integer CHECK (attempt_no BETWEEN 1 AND 9),
  word           text CHECK (word ~ '^[a-z_]{2,30}$'),
  case_no        text CHECK (case_no ~ '^[A-Za-z0-9_-]{3,40}$'),
  duplicate      boolean,
  target_minutes integer CHECK (target_minutes BETWEEN 1 AND 100000),
  due_at         bigint CHECK (due_at > 0),
  next_at        timestamptz,
  at             timestamptz NOT NULL DEFAULT clock_timestamp(),
  CHECK (kind <> 'sent' OR (case_no IS NOT NULL AND target_minutes IS NOT NULL AND due_at IS NOT NULL AND duplicate IS NOT NULL)),
  CHECK (kind NOT IN ('queued', 'attempt', 'waiting', 'failed') OR next_at IS NOT NULL),
  CHECK (kind <> 'attempt' OR attempt_no IS NOT NULL)
);
CREATE INDEX IF NOT EXISTS fbridge_esc_event_outbox ON public.fbridge_esc_event (outbox_id, id DESC);
DO $t$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['fbridge_esc_outbox', 'fbridge_esc_event'] LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE public.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON public.%I', t || '_ro', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.fbridge_append_only()', t || '_ro', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON public.%I', t || '_tr', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE TRUNCATE ON public.%I FOR EACH STATEMENT EXECUTE FUNCTION public.fbridge_append_only()', t || '_tr', t);
    EXECUTE format('REVOKE ALL ON TABLE public.%I FROM PUBLIC, anon, authenticated, service_role', t);
  END LOOP;
END $t$;

-- 3) BACKOFF: exponential from 5 s, doubling, cap 1 hour, jitter up to 25 percent -------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_esc_backoff(p_attempts integer) RETURNS interval LANGUAGE sql VOLATILE SET search_path = pg_catalog, public AS $f$
  SELECT make_interval(secs => least(3600, 5 * power(2, least(greatest(coalesce(p_attempts, 1), 1), 12))) * (1 + random() * 0.25))
$f$;

-- 4) QUEUE: the outbox row is written BEFORE any call (idempotent by request id; other payload = conflict) ---------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_esc_queue(p_uid uuid, p_request_id text, p_company text, p_reason text, p_priority text, p_note text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE h bytea; ex public.fbridge_esc_outbox; oid bigint;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  p_note := coalesce(p_note, '');
  IF p_request_id IS NULL OR p_request_id !~ '^[A-Za-z0-9_-]{16,64}$' OR p_company IS NULL OR p_company !~ '^[A-Za-z0-9_.:-]{3,64}$'
     OR p_reason IS NULL OR p_reason NOT IN ('payment_not_active','features_missing','limit_reached','grace_period','suspended','cannot_sign_in','mail_not_delivered','attachment_blocked','many_customers','other')
     OR p_priority IS NULL OR p_priority NOT IN ('urgent', 'high', 'normal') OR length(p_note) > 280
     OR p_note ~* '(promise|guarantee|definitely|refund|credit|compensat|discount|invoice|price|amount|iban|card number|[$£€])' THEN
    RETURN jsonb_build_object('why', 'bad_input');
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('fbridge_esc', 0));
  h := sha256(convert_to(p_company || '|' || p_reason || '|' || p_priority || '|' || p_note, 'UTF8'));
  SELECT * INTO ex FROM public.fbridge_esc_outbox WHERE request_id = p_request_id;
  IF FOUND THEN
    IF ex.payload_sha256 <> h THEN RETURN jsonb_build_object('why', 'conflict'); END IF;
    RETURN jsonb_build_object('why', 'ok', 'outbox_id', ex.id, 'duplicate', true);
  END IF;
  INSERT INTO public.fbridge_esc_outbox (request_id, company, reason, priority, note, payload_sha256) VALUES (p_request_id, p_company, p_reason, p_priority, p_note, h) RETURNING id INTO oid;
  INSERT INTO public.fbridge_esc_event (outbox_id, kind, next_at) VALUES (oid, 'queued', clock_timestamp());
  PERFORM public.founder_audit_append(p_uid, 'bridge.esc', 'bridge', 'escalation queued in the outbox, priority word only, never the note', jsonb_build_object('state', 'queued', 'priority', p_priority));
  RETURN jsonb_build_object('why', 'ok', 'outbox_id', oid, 'duplicate', false);
END $f$;

-- 5) CLAIM: one due row, with a lease; 10 sends a minute; the 9th try quarantines the row (it never blocks the others) -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_esc_claim(p_uid uuid, p_lease_s integer) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE oid bigint; n integer; o public.fbridge_esc_outbox; lease integer := least(greatest(coalesce(p_lease_s, 60), 0), 300);
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('fbridge_esc', 0));
  IF (SELECT count(*) FROM public.fbridge_esc_event WHERE kind = 'attempt' AND at > clock_timestamp() - interval '1 minute') >= 10 THEN RETURN jsonb_build_object('why', 'rate'); END IF;
  LOOP
    SELECT ob.id INTO oid FROM public.fbridge_esc_outbox ob
      JOIN LATERAL (SELECT e.kind, e.next_at FROM public.fbridge_esc_event e WHERE e.outbox_id = ob.id ORDER BY e.id DESC LIMIT 1) l ON true
      WHERE l.kind IN ('queued', 'waiting', 'failed', 'attempt') AND l.next_at <= clock_timestamp() ORDER BY l.next_at, ob.id LIMIT 1;
    IF oid IS NULL THEN RETURN jsonb_build_object('why', 'none'); END IF;
    SELECT count(*) INTO n FROM public.fbridge_esc_event WHERE outbox_id = oid AND kind = 'attempt';
    IF n >= 8 THEN
      INSERT INTO public.fbridge_esc_event (outbox_id, kind, word) VALUES (oid, 'quarantined', 'attempts');
      PERFORM public.founder_audit_append(p_uid, 'bridge.esc', 'bridge', 'escalation quarantined after eight attempts, closed word only', jsonb_build_object('state', 'quarantined'));
      oid := NULL; CONTINUE;
    END IF;
    SELECT * INTO o FROM public.fbridge_esc_outbox WHERE id = oid;
    INSERT INTO public.fbridge_esc_event (outbox_id, kind, attempt_no, next_at) VALUES (oid, 'attempt', n + 1, clock_timestamp() + make_interval(secs => lease));
    RETURN jsonb_build_object('why', 'ok', 'outbox_id', oid, 'attempt', n + 1, 'request_id', o.request_id, 'company', o.company, 'reason', o.reason, 'priority', o.priority, 'note', o.note);
  END LOOP;
END $f$;

-- 6) RESULT: the closed word of the try decides the next state (ok = sent, permanent = refused, off/key = wait without burning an attempt, the rest = backoff) -----------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_esc_result(p_uid uuid, p_outbox_id bigint, p_word text, p_case_no text, p_duplicate boolean, p_target_minutes integer, p_due_at bigint) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE l public.fbridge_esc_event; n integer; w text := coalesce(p_word, 'failed'); st text;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('fbridge_esc', 0));
  SELECT * INTO l FROM public.fbridge_esc_event WHERE outbox_id = p_outbox_id ORDER BY id DESC LIMIT 1;
  IF NOT FOUND OR l.kind <> 'attempt' THEN RETURN jsonb_build_object('why', 'not_claimed'); END IF;
  n := l.attempt_no;
  IF w !~ '^[a-z_]{2,30}$' THEN w := 'failed'; END IF;
  IF w = 'ok' THEN
    IF p_case_no IS NULL OR p_case_no !~ '^[A-Za-z0-9_-]{3,40}$' OR p_duplicate IS NULL OR p_target_minutes IS NULL OR p_target_minutes < 1 OR p_due_at IS NULL OR p_due_at < 1 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
    INSERT INTO public.fbridge_esc_event (outbox_id, kind, attempt_no, word, case_no, duplicate, target_minutes, due_at) VALUES (p_outbox_id, 'sent', n, 'ok', p_case_no, p_duplicate, p_target_minutes, p_due_at);
    st := 'sent';
  ELSIF w IN ('bad_input', 'purpose', 'conflict') THEN
    INSERT INTO public.fbridge_esc_event (outbox_id, kind, attempt_no, word) VALUES (p_outbox_id, 'refused', n, w); st := 'refused';
  ELSIF w IN ('off', 'key', 'no_principal') THEN
    INSERT INTO public.fbridge_esc_event (outbox_id, kind, attempt_no, word, next_at) VALUES (p_outbox_id, 'waiting', n, w, clock_timestamp() + interval '5 minutes'); st := 'waiting';
  ELSIF n >= 8 THEN
    INSERT INTO public.fbridge_esc_event (outbox_id, kind, attempt_no, word) VALUES (p_outbox_id, 'quarantined', n, w); st := 'quarantined';
  ELSE
    INSERT INTO public.fbridge_esc_event (outbox_id, kind, attempt_no, word, next_at) VALUES (p_outbox_id, 'failed', n, w, clock_timestamp() + public.fbridge_esc_backoff(n)); st := 'failed';
  END IF;
  PERFORM public.founder_audit_append(p_uid, 'bridge.esc', 'bridge', 'escalation try ended, closed state word and case number only, never the note', jsonb_build_object('state', st, 'word', w, 'case_no', CASE WHEN st = 'sent' THEN p_case_no END));
  RETURN jsonb_build_object('why', 'ok', 'state', st);
END $f$;

-- 7) LIST (no note) and AUDIT -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_esc_list(p_uid uuid, p_limit integer) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
DECLARE r jsonb;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  SELECT coalesce(jsonb_agg(x ORDER BY x_id DESC), '[]'::jsonb) INTO r FROM (
    SELECT ob.id AS x_id, jsonb_build_object('id', ob.id, 'request_id', ob.request_id, 'company', ob.company, 'reason', ob.reason, 'priority', ob.priority, 'state', l.kind, 'word', l.word,
      'attempts', (SELECT count(*) FROM public.fbridge_esc_event a WHERE a.outbox_id = ob.id AND a.kind = 'attempt'), 'case_no', s.case_no, 'duplicate', s.duplicate, 'target_minutes', s.target_minutes, 'due_at', s.due_at, 'at', floor(extract(epoch FROM ob.at))::bigint) AS x
    FROM public.fbridge_esc_outbox ob
    JOIN LATERAL (SELECT e.kind, e.word FROM public.fbridge_esc_event e WHERE e.outbox_id = ob.id ORDER BY e.id DESC LIMIT 1) l ON true
    LEFT JOIN LATERAL (SELECT e.case_no, e.duplicate, e.target_minutes, e.due_at FROM public.fbridge_esc_event e WHERE e.outbox_id = ob.id AND e.kind = 'sent' LIMIT 1) s ON true
    ORDER BY ob.id DESC LIMIT least(greatest(coalesce(p_limit, 50), 1), 200)) q;
  RETURN jsonb_build_object('why', 'ok', 'items', r);
END $f$;
CREATE OR REPLACE FUNCTION public.fbridge_esc_audit(p_uid uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  RETURN jsonb_build_object('why', 'ok', 'rows', (SELECT count(*) FROM public.fbridge_esc_outbox),
    'bad', (SELECT count(*) FROM public.fbridge_esc_outbox ob WHERE ob.payload_sha256 <> sha256(convert_to(ob.company || '|' || ob.reason || '|' || ob.priority || '|' || ob.note, 'UTF8'))
      OR (SELECT e.kind FROM public.fbridge_esc_event e WHERE e.outbox_id = ob.id ORDER BY e.id ASC LIMIT 1) IS DISTINCT FROM 'queued'
      OR (SELECT count(*) FROM public.fbridge_esc_event e WHERE e.outbox_id = ob.id AND e.kind IN ('sent', 'refused', 'quarantined')) > 1));
END $f$;

-- 8) RIGHTS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DO $g$ DECLARE f text; BEGIN
  FOREACH f IN ARRAY ARRAY['public.fbridge_esc_backoff(integer)', 'public.fbridge_esc_queue(uuid,text,text,text,text,text)', 'public.fbridge_esc_claim(uuid,integer)', 'public.fbridge_esc_result(uuid,bigint,text,text,boolean,integer,bigint)', 'public.fbridge_esc_list(uuid,integer)', 'public.fbridge_esc_audit(uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
  END LOOP;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    GRANT EXECUTE ON FUNCTION public.fbridge_esc_queue(uuid,text,text,text,text,text), public.fbridge_esc_claim(uuid,integer), public.fbridge_esc_result(uuid,bigint,text,text,boolean,integer,bigint), public.fbridge_esc_list(uuid,integer), public.fbridge_esc_audit(uuid) TO service_role;
  END IF;
END $g$;

-- 9) SELFTEST (rolled back; P0BF4 = success) ----------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_esc_selftest() RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public AS $t$
DECLARE fu uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); rid text := 'rq' || substr(sfx, 1, 20); r jsonb; c jsonb; oid bigint; i integer; ok boolean; b interval;
BEGIN
  BEGIN
    SELECT user_id INTO fu FROM public.founder_accounts ORDER BY user_id LIMIT 1;
    IF fu IS NULL THEN RAISE EXCEPTION 'E212 selftest: needs a founder account (E102)'; END IF;
    IF public.fbridge_esc_queue(gen_random_uuid(), rid, 'company-1', 'other', 'normal', '') ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E212 selftest: a non-founder must not queue'; END IF;
    IF public.fbridge_esc_queue(fu, 'short', 'company-1', 'other', 'normal', '') ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E212 selftest: a short request id must be refused'; END IF;
    IF public.fbridge_esc_queue(fu, rid, 'company-1', 'bogus', 'normal', '') ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E212 selftest: an unknown reason must be refused'; END IF;
    IF public.fbridge_esc_queue(fu, rid, 'company-1', 'other', 'critical', '') ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E212 selftest: an unknown priority must be refused'; END IF;
    IF public.fbridge_esc_queue(fu, rid, 'company-1', 'other', 'normal', repeat('a', 281)) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E212 selftest: a long note must be refused'; END IF;
    IF public.fbridge_esc_queue(fu, rid, 'company-1', 'other', 'normal', 'we promise a fix') ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E212 selftest: a promise word must be refused'; END IF;   -- no-money-gate-ok
    r := public.fbridge_esc_queue(fu, rid, 'company-' || sfx, 'cannot_sign_in', 'urgent', 'Customer cannot sign in');
    IF r ->> 'why' <> 'ok' OR (r ->> 'duplicate')::boolean THEN RAISE EXCEPTION 'E212 selftest: a good queue call must be accepted'; END IF;
    oid := (r ->> 'outbox_id')::bigint;
    r := public.fbridge_esc_queue(fu, rid, 'company-' || sfx, 'cannot_sign_in', 'urgent', 'Customer cannot sign in');
    IF r ->> 'why' <> 'ok' OR NOT (r ->> 'duplicate')::boolean OR (r ->> 'outbox_id')::bigint <> oid THEN RAISE EXCEPTION 'E212 selftest: the same request id and payload must give the same row'; END IF;
    IF public.fbridge_esc_queue(fu, rid, 'company-' || sfx, 'cannot_sign_in', 'high', 'Customer cannot sign in') ->> 'why' <> 'conflict' THEN RAISE EXCEPTION 'E212 selftest: the same request id with another payload must be a conflict'; END IF;
    -- backoff bounds
    FOR i IN 1..12 LOOP b := public.fbridge_esc_backoff(i); IF b < interval '5 seconds' OR b > interval '4500 seconds' THEN RAISE EXCEPTION 'E212 selftest: backoff out of bounds at %', i; END IF; END LOOP;
    -- claim: the row is handed out once, the lease keeps the twin away
    c := public.fbridge_esc_claim(fu, 60);
    IF c ->> 'why' <> 'ok' OR (c ->> 'outbox_id')::bigint <> oid OR (c ->> 'attempt')::int <> 1 OR c ->> 'request_id' <> rid THEN RAISE EXCEPTION 'E212 selftest: claim must hand out the queued row as attempt 1'; END IF;
    IF public.fbridge_esc_claim(fu, 60) ->> 'why' <> 'none' THEN RAISE EXCEPTION 'E212 selftest: a leased row must not be claimed twice'; END IF;
    -- off waits without burning more than the one attempt, then the lease of 0 lets it be claimed again as attempt 2
    IF public.fbridge_esc_result(fu, oid, 'off', NULL, NULL, NULL, NULL) ->> 'state' <> 'waiting' THEN RAISE EXCEPTION 'E212 selftest: off must wait'; END IF;
    IF public.fbridge_esc_result(fu, oid, 'off', NULL, NULL, NULL, NULL) ->> 'why' <> 'not_claimed' THEN RAISE EXCEPTION 'E212 selftest: a result needs a claim'; END IF;
    IF public.fbridge_esc_claim(fu, 0) ->> 'why' <> 'none' THEN RAISE EXCEPTION 'E212 selftest: a waiting row must not be claimed before its time'; END IF;
    -- a transient word leaves the row failed with a future time
    r := public.fbridge_esc_queue(fu, 'rt' || substr(sfx, 1, 20), 'company-b-' || sfx, 'suspended', 'high', '');
    c := public.fbridge_esc_claim(fu, 0);
    IF c ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E212 selftest: the second row must be claimable'; END IF;
    IF public.fbridge_esc_result(fu, (c ->> 'outbox_id')::bigint, 'timeout', NULL, NULL, NULL, NULL) ->> 'state' <> 'failed' THEN RAISE EXCEPTION 'E212 selftest: timeout must be a failed try'; END IF;
    IF public.fbridge_esc_claim(fu, 0) ->> 'why' <> 'none' THEN RAISE EXCEPTION 'E212 selftest: a failed row waits for its backoff'; END IF;
    -- a permanent word is terminal
    r := public.fbridge_esc_queue(fu, 'rp' || substr(sfx, 1, 20), 'company-c-' || sfx, 'other', 'normal', '');
    c := public.fbridge_esc_claim(fu, 0);
    IF public.fbridge_esc_result(fu, (c ->> 'outbox_id')::bigint, 'conflict', NULL, NULL, NULL, NULL) ->> 'state' <> 'refused' THEN RAISE EXCEPTION 'E212 selftest: conflict must be refused for good'; END IF;
    -- ok needs a real case number, then the row is sent and never claimed again
    r := public.fbridge_esc_queue(fu, 'ro' || substr(sfx, 1, 20), 'company-d-' || sfx, 'other', 'normal', '');
    c := public.fbridge_esc_claim(fu, 0);
    IF public.fbridge_esc_result(fu, (c ->> 'outbox_id')::bigint, 'ok', NULL, false, 240, 1800000000) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E212 selftest: ok without a case number must be refused'; END IF;
    IF public.fbridge_esc_result(fu, (c ->> 'outbox_id')::bigint, 'ok', 'CASE-0001', false, 240, 1800000000) ->> 'state' <> 'sent' THEN RAISE EXCEPTION 'E212 selftest: ok with a case number must be sent'; END IF;
    IF public.fbridge_esc_claim(fu, 0) ->> 'why' <> 'none' THEN RAISE EXCEPTION 'E212 selftest: a sent row must not be claimed again'; END IF;
    -- eight lost tries (old, so they do not count for the rate) quarantine the row; the ninth claim never hands it out and it never blocks the others
    r := public.fbridge_esc_queue(fu, 'rq8' || substr(sfx, 1, 19), 'company-e-' || sfx, 'other', 'normal', '');
    oid := (r ->> 'outbox_id')::bigint;
    FOR i IN 1..8 LOOP
      INSERT INTO public.fbridge_esc_event (outbox_id, kind, attempt_no, next_at, at) VALUES (oid, 'attempt', i, clock_timestamp() - interval '9 minutes', clock_timestamp() - interval '10 minutes');
    END LOOP;
    IF public.fbridge_esc_claim(fu, 0) ->> 'why' <> 'none' THEN RAISE EXCEPTION 'E212 selftest: a row with eight tries must not be handed out'; END IF;
    IF (SELECT kind FROM public.fbridge_esc_event WHERE outbox_id = oid ORDER BY id DESC LIMIT 1) <> 'quarantined' THEN RAISE EXCEPTION 'E212 selftest: eight tries must quarantine the row'; END IF;
    -- ten tries inside one minute stop the sender (10 sends a minute)
    r := public.fbridge_esc_queue(fu, 'rr' || substr(sfx, 1, 20), 'company-f-' || sfx, 'other', 'normal', '');
    FOR i IN 1..10 LOOP
      INSERT INTO public.fbridge_esc_event (outbox_id, kind, attempt_no, next_at) VALUES ((r ->> 'outbox_id')::bigint, 'attempt', 1, clock_timestamp() + interval '1 hour');
    END LOOP;
    IF public.fbridge_esc_claim(fu, 0) ->> 'why' <> 'rate' THEN RAISE EXCEPTION 'E212 selftest: ten tries a minute must stop the sender'; END IF;
    -- the audit finds no violation, and the list never shows a note
    IF (public.fbridge_esc_audit(fu) ->> 'bad')::int <> 0 THEN RAISE EXCEPTION 'E212 selftest: the audit must find no violation'; END IF;
    IF public.fbridge_esc_list(fu, 50)::text LIKE '%cannot sign in%' THEN RAISE EXCEPTION 'E212 selftest: the list must never show a note'; END IF;
    -- the tables cannot change
    ok := false; BEGIN UPDATE public.fbridge_esc_outbox SET priority = 'normal'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E212 selftest: an outbox row must not change'; END IF;
    ok := false; BEGIN DELETE FROM public.fbridge_esc_event; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E212 selftest: a state row must not be deleted'; END IF;
    RAISE EXCEPTION 'E212 SELFTEST PASSED' USING ERRCODE = 'P0BF4';
  EXCEPTION WHEN SQLSTATE 'P0BF4' THEN RETURN 'E212 selftest ALL RULES PASSED';
  END;
END $t$;
REVOKE ALL ON FUNCTION public.fbridge_esc_selftest() FROM PUBLIC, anon, authenticated, service_role;
SELECT public.fbridge_esc_selftest();
