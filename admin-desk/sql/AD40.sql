-- AD40 (phase 1m B13 step Z4b-3, THE CONSENT OUTBOX: the Desk PUSHES a requested consent to the customer's Control Plane and APPLIES the customer's verified answer), 29 Nov 2026 PKT. It carries AD39 (and AD25, AD20) forward: AD39 froze WHICH company a consent was asked for and gave one door that reads the company from the database; AD40 makes the delivery itself reliable and safe: the request and its push are ONE transaction (transactional outbox), the worker claims rows without double-claiming, a push whose company moved is never sent, and a customer decision is applied only while the case and company still match.
-- ======================================================================================================================================================================================================
-- AD40 = AD39 (and AD25, AD20) CARRIED FORWARD. fadm_consent_request is replaced IN PLACE (AD39 body + one INSERT into the outbox, same signature). AD20 fadm_consent_decide / fadm_consent_revoke are CALLED, never copied; AD25 cp.consent_push / cancel / poll stay on the awam database, the Desk cannot approve anything by itself.
-- HOW AD40 ADVANCES IT:
--   1) TRANSACTIONAL OUTBOX (PostgreSQL cookbook pattern): the consent row, its AD39 snapshot and its outbox row commit together or not at all; no dual write, no lost push.
--   2) NO DOUBLE CLAIM: the claim door reads pending rows FOR UPDATE SKIP LOCKED, takes a 60 s lease (next_try), counts the attempt, and gives up after 8 attempts with a ledger line; delivery is at-least-once and the Control Plane push is idempotent by consent id, so a repeat changes nothing.
--   3) MOVED = NEVER SENT: the push arguments are re-read from the database at claim time (AD39 fadm_consent_push_args); if the company is no longer the frozen one the row is voided with the word moved and the consent is never pushed.
--   4) APPLY DOOR (the only way a customer decision reaches the Desk): approve needs a SENT push, a snapshot company that still equals the effective company and a window that has not ended; it calls AD20 decide, so every AD20 rule (frozen facts, window length, statuses) still holds; closed outcome words; idempotent (a second apply = noop).
--   5) CANCEL FOLLOWS CANCEL: a trigger on the consent status queues a cancel to the Control Plane when a pushed request is cancelled (for example by the AD37 correction cleanup), so a wrong company never keeps a waiting request.
--   6) STRUCTURE: append-only outbox with a guard trigger, forced RLS, partial unique indexes (one open row per consent and kind, one sent row per consent and kind), bounded attempts.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 transactional outbox, FOR UPDATE SKIP LOCKED, partial unique indexes, forced RLS, SECURITY DEFINER with pinned search_path, closed outcome words, hash-chained ledger lines, selftest that rolls back (P0BC3 fail / P0BC4 pass).
-- SCHEMA-FIRST: read before writing: AD20 (fadm_consent facts frozen by guard, request / decide / revoke / open / sweep, statuses requested approved denied revoked expired cancelled), AD25 (cp.consent_inbox + cp.consent_ledger on the awam database, cp_lookup may push / cancel / poll, never decide), AD39 (fadm_consent_tenant snapshot, fadm_consent_push_args, consent_isolation_audit, fadm_consent_open fail-closed), AD37 (fadm_case_tenant = effective company, consent_cleanup cancels consents of the wrong company).
-- ADVANCE-RESEARCH: [1m] B13 Z4b-3 (29 Nov 2026 web search; docs/claude/anexomail-command-center/admin-desk/D6-B13-Z4B3-CONSENT-OUTBOX-RESEARCH-LIST-29NOV.md): transactional outbox in PostgreSQL (https://dsbasko.github.io/postgres-cookbook/en/09-writes-eventing-and-server-logic/09-03-transactional-outbox/): same-transaction event row, relay with FOR UPDATE SKIP LOCKED, at-least-once so the receiver is idempotent, network call outside the claiming transaction, partial index on the undelivered tail.
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/TENANT-IDENTITY-CONSENT-DECISION-24NOV.md (read in full, line by line; used: item 5 every grant bound to case + tenant + scope + expiry, item 6 no implicit authorization, item 8 idempotent consent operations + fail closed when the Control Plane is down).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD40-check.sql
-- HONEST LIMITS: the Desk window starts when the decision is applied (at most one poll interval after the customer pressed approve) and AD20 caps its length per scope, so it can end a little later than the Control Plane window; the Control Plane revoke is still read by the next poll. The Rust workers that call these doors are in consent_cp.rs.

-- 0) PREFLIGHT ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DO $pf$ DECLARE miss text[] := ARRAY[]::text[];
BEGIN
  IF to_regclass('desk.fadm_consent_tenant') IS NULL THEN miss := array_append(miss, 'AD39 desk.fadm_consent_tenant'::text); END IF;
  IF to_regprocedure('desk.fadm_consent_push_args(uuid,uuid)') IS NULL THEN miss := array_append(miss, 'AD39 desk.fadm_consent_push_args'::text); END IF;
  IF to_regprocedure('desk.fadm_consent_decide(uuid,text,text,text)') IS NULL THEN miss := array_append(miss, 'AD20 desk.fadm_consent_decide'::text); END IF;
  IF to_regprocedure('desk.fadm_consent_revoke(uuid,text)') IS NULL THEN miss := array_append(miss, 'AD20 desk.fadm_consent_revoke'::text); END IF;
  IF to_regprocedure('desk.fadm_case_tenant(text)') IS NULL THEN miss := array_append(miss, 'AD30/AD37 desk.fadm_case_tenant'::text); END IF;
  IF cardinality(miss) > 0 THEN RAISE EXCEPTION 'AD40 needs AD01..AD39 first, missing: %', array_to_string(miss, ', ') USING ERRCODE = 'P0BC0'; END IF;
END $pf$;

-- A) ledger kinds ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('consent.pushed', 'info', 'B13 Z4b-3: a consent request (or its cancel) reached the Control Plane (ids and the word only)'),
  ('consent.push_gave_up', 'high', 'B13 Z4b-3: the push of a consent request failed 8 times and was given up; the consent stays requested and can expire'),
  ('consent.applied', 'notice', 'B13 Z4b-3: a verified customer decision was applied to a consent (closed outcome word, ids only, never a reason text)')
ON CONFLICT (kind) DO NOTHING;

-- B) the outbox (append-only forward state machine) --------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_consent_outbox (
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  consent_id uuid NOT NULL REFERENCES desk.fadm_consent(id),
  kind       text NOT NULL CHECK (kind IN ('push', 'cancel')),
  state      text NOT NULL DEFAULT 'pending' CHECK (state IN ('pending', 'sent', 'failed', 'void')),
  attempts   integer NOT NULL DEFAULT 0 CHECK (attempts BETWEEN 0 AND 8),
  next_try   timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now(),
  sent_at    timestamptz,
  last_word  text CHECK (last_word IS NULL OR last_word IN ('sent', 'refused', 'unavailable', 'moved', 'gave_up', 'not_requested')),
  CHECK ((state = 'sent') = (sent_at IS NOT NULL))
);
CREATE UNIQUE INDEX IF NOT EXISTS fadm_consent_outbox_one_open ON desk.fadm_consent_outbox (consent_id, kind) WHERE state = 'pending';
CREATE UNIQUE INDEX IF NOT EXISTS fadm_consent_outbox_one_sent ON desk.fadm_consent_outbox (consent_id, kind) WHERE state = 'sent';
CREATE INDEX IF NOT EXISTS fadm_consent_outbox_tail ON desk.fadm_consent_outbox (next_try, id) WHERE state = 'pending';
COMMENT ON TABLE desk.fadm_consent_outbox IS 'AD40: transactional outbox of consent pushes and cancels to the customer Control Plane. Forward-only states, never deleted.';
CREATE OR REPLACE FUNCTION desk.fadm_consent_outbox_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
BEGIN
  IF TG_OP IN ('DELETE', 'TRUNCATE') THEN RAISE EXCEPTION 'desk.fadm_consent_outbox is append-only (% refused)', TG_OP USING ERRCODE = 'insufficient_privilege'; END IF;
  IF NEW.consent_id <> OLD.consent_id OR NEW.kind <> OLD.kind OR NEW.created_at <> OLD.created_at THEN RAISE EXCEPTION 'the facts of an outbox row are frozen' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF OLD.state <> 'pending' THEN RAISE EXCEPTION 'a finished outbox row never changes' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF NEW.attempts < OLD.attempts THEN RAISE EXCEPTION 'attempts only go up' USING ERRCODE = 'check_violation'; END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_consent_outbox_guard ON desk.fadm_consent_outbox;
CREATE TRIGGER fadm_consent_outbox_guard BEFORE UPDATE OR DELETE ON desk.fadm_consent_outbox FOR EACH ROW EXECUTE FUNCTION desk.fadm_consent_outbox_guard();
DROP TRIGGER IF EXISTS fadm_consent_outbox_guard_t ON desk.fadm_consent_outbox;
CREATE TRIGGER fadm_consent_outbox_guard_t BEFORE TRUNCATE ON desk.fadm_consent_outbox FOR EACH STATEMENT EXECUTE FUNCTION desk.fadm_consent_outbox_guard();
ALTER TABLE desk.fadm_consent_outbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_consent_outbox FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_consent_outbox FROM PUBLIC;
DO $$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN REVOKE ALL ON desk.fadm_consent_outbox FROM desk_app; END IF; END $$;

-- C) the request writes the outbox row in the same transaction (AD39 body + one INSERT) -------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_consent_request(p_actor uuid, p_case text, p_scope text, p_reason text) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE c record; id uuid; t uuid;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner o WHERE o.id = p_actor AND o.status = 'active') THEN RAISE EXCEPTION 'not allowed: not an active staff person' USING ERRCODE = 'insufficient_privilege'; END IF;
  SELECT * INTO c FROM desk.fadm_case WHERE ref = p_case;
  IF NOT FOUND THEN RAISE EXCEPTION 'no such case' USING ERRCODE = 'no_data_found'; END IF;
  t := desk.fadm_case_tenant(c.ref);
  IF t IS NULL THEN RAISE EXCEPTION 'the case is not bound to a company yet' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF c.restricted AND p_scope = 'content' THEN RAISE EXCEPTION 'a restricted case never opens its content' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF (SELECT count(*) FROM desk.fadm_consent WHERE requested_by = p_actor AND status = 'requested') >= 5 THEN RAISE EXCEPTION 'too many requests are waiting' USING ERRCODE = 'insufficient_privilege'; END IF;
  INSERT INTO desk.fadm_consent (case_id, requested_by, scope, reason) VALUES (c.id, p_actor, p_scope, p_reason) RETURNING fadm_consent.id INTO id;
  INSERT INTO desk.fadm_consent_tenant (consent_id, case_id, tenant_id) VALUES (id, c.id, t);
  INSERT INTO desk.fadm_consent_outbox (consent_id, kind) VALUES (id, 'push');      -- same transaction: no request without its push, no push without its request
  PERFORM desk.fadm_audit(p_actor, 'consent.requested', jsonb_build_object('consent', id, 'case', c.ref, 'scope', p_scope));
  RETURN id;
END $f$;

-- D) a cancelled request that was pushed queues its cancel -------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_consent_outbox_on_cancel() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN
  IF EXISTS (SELECT 1 FROM desk.fadm_consent_outbox o WHERE o.consent_id = NEW.id AND o.kind = 'push' AND o.state = 'sent') THEN
    INSERT INTO desk.fadm_consent_outbox (consent_id, kind) VALUES (NEW.id, 'cancel') ON CONFLICT DO NOTHING;
  ELSE
    UPDATE desk.fadm_consent_outbox SET state = 'void', last_word = 'not_requested' WHERE consent_id = NEW.id AND kind = 'push' AND state = 'pending';   -- never pushed: close the push
  END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_consent_outbox_on_cancel ON desk.fadm_consent;
CREATE TRIGGER fadm_consent_outbox_on_cancel AFTER UPDATE OF status ON desk.fadm_consent FOR EACH ROW WHEN (NEW.status = 'cancelled' AND OLD.status <> 'cancelled') EXECUTE FUNCTION desk.fadm_consent_outbox_on_cancel();

-- E) claim: IDEMPOTENT (a claim repeated while the 60 s lease runs returns nothing and changes nothing), no double claim (row lock SKIP LOCKED + a per-row transaction advisory lock as a second layer), lease, bounded attempts, the company is re-read from the database ----------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.consent_outbox_claim(p_limit integer DEFAULT 5) RETURNS TABLE (outbox_id bigint, kind text, consent_id uuid, employee uuid, case_ref text, tenant_id uuid, scope text, reason text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
#variable_conflict use_column
DECLARE o record; a record; who uuid;
BEGIN
  IF p_limit IS NULL OR p_limit < 1 OR p_limit > 20 THEN p_limit := 5; END IF;
  FOR o IN SELECT x.* FROM desk.fadm_consent_outbox x WHERE x.state = 'pending' AND x.next_try <= now() ORDER BY x.id FOR UPDATE SKIP LOCKED LIMIT p_limit LOOP
    IF NOT pg_try_advisory_xact_lock(hashtextextended('consent_outbox:' || o.id::text, 0)) THEN CONTINUE; END IF;      -- second layer beside SKIP LOCKED: another transaction already holds this row
    IF o.attempts >= 8 THEN
      UPDATE desk.fadm_consent_outbox SET state = 'failed', last_word = 'gave_up' WHERE id = o.id;
      PERFORM desk.fadm_audit(NULL, 'consent.push_gave_up', jsonb_build_object('consent', o.consent_id, 'kind', o.kind));
      CONTINUE;
    END IF;
    SELECT k.requested_by INTO who FROM desk.fadm_consent k WHERE k.id = o.consent_id;
    IF o.kind = 'push' THEN
      SELECT * INTO a FROM desk.fadm_consent_push_args(who, o.consent_id);
      IF NOT FOUND THEN
        UPDATE desk.fadm_consent_outbox SET state = 'void', last_word = 'moved' WHERE id = o.id;      -- the company is no longer the frozen one (or the consent is no longer waiting): NEVER sent
        PERFORM desk.fadm_audit(NULL, 'consent.refused_company', jsonb_build_object('consent', o.consent_id, 'why', 'moved'));
        CONTINUE;
      END IF;
      UPDATE desk.fadm_consent_outbox SET attempts = attempts + 1, next_try = now() + interval '60 seconds' WHERE id = o.id;
      RETURN QUERY SELECT o.id, 'push'::text, o.consent_id, who, a.case_ref, a.tenant_id, a.scope, a.reason;
    ELSE
      UPDATE desk.fadm_consent_outbox SET attempts = attempts + 1, next_try = now() + interval '60 seconds' WHERE id = o.id;
      RETURN QUERY SELECT o.id, 'cancel'::text, o.consent_id, who, NULL::text, NULL::uuid, NULL::text, NULL::text;
    END IF;
  END LOOP;
END $f$;

-- F) done: closed words, exponential backoff ----------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.consent_outbox_done(p_id bigint, p_word text) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE o desk.fadm_consent_outbox;
BEGIN
  IF p_id IS NULL OR p_word IS NULL OR p_word NOT IN ('sent', 'refused', 'unavailable') THEN RETURN 'bad_call'; END IF;
  SELECT * INTO o FROM desk.fadm_consent_outbox WHERE id = p_id FOR UPDATE;
  IF NOT FOUND OR o.state <> 'pending' THEN RETURN 'noop'; END IF;
  IF p_word = 'sent' THEN
    UPDATE desk.fadm_consent_outbox SET state = 'sent', sent_at = now(), last_word = 'sent' WHERE id = o.id;
    PERFORM desk.fadm_audit(NULL, 'consent.pushed', jsonb_build_object('consent', o.consent_id, 'kind', o.kind));
  ELSIF p_word = 'refused' THEN
    UPDATE desk.fadm_consent_outbox SET state = 'void', last_word = 'refused' WHERE id = o.id;
  ELSE
    UPDATE desk.fadm_consent_outbox SET last_word = 'unavailable', next_try = now() + make_interval(secs => least(300, 15 * power(2, o.attempts))::integer) WHERE id = o.id;
  END IF;
  RETURN p_word;
END $f$;

-- G) poll list + apply (the ONLY way a customer decision reaches the Desk) -----------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.consent_poll_list() RETURNS TABLE (consent_id uuid, employee uuid) LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
  SELECT k.id, k.requested_by FROM desk.fadm_consent k
  WHERE k.status IN ('requested', 'approved') AND EXISTS (SELECT 1 FROM desk.fadm_consent_outbox o WHERE o.consent_id = k.id AND o.kind = 'push' AND o.state = 'sent')
  ORDER BY k.requested_at LIMIT 50
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_consent_apply(p_consent uuid, p_act text, p_decision_ref text, p_window_end timestamptz) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE r desk.fadm_consent; s desk.fadm_consent_tenant; cref text; w text; ok boolean;
BEGIN
  IF p_consent IS NULL OR p_act IS NULL OR p_act NOT IN ('approve', 'deny', 'revoke', 'expire', 'cancelled') THEN RETURN 'bad_call'; END IF;
  IF p_act IN ('approve', 'deny') AND (p_decision_ref IS NULL OR p_decision_ref !~ '^[0-9a-f]{64}$') THEN RETURN 'bad_call'; END IF;
  SELECT * INTO r FROM desk.fadm_consent WHERE id = p_consent FOR UPDATE;
  IF NOT FOUND THEN RETURN 'no_consent'; END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_consent_outbox o WHERE o.consent_id = r.id AND o.kind = 'push' AND o.state = 'sent') THEN RETURN 'no_consent'; END IF;      -- a consent that was never pushed can not be answered
  IF p_act IN ('expire', 'cancelled') THEN RETURN 'noop'; END IF;      -- the Desk expires and cancels by its own clock and doors
  IF p_act = 'revoke' THEN
    ok := desk.fadm_consent_revoke(r.id, 'customer');
    IF ok THEN PERFORM desk.fadm_audit(r.requested_by, 'consent.applied', jsonb_build_object('consent', r.id, 'word', 'revoked')); RETURN 'applied'; END IF;
    RETURN 'noop';
  END IF;
  IF r.status <> 'requested' THEN RETURN 'noop'; END IF;      -- idempotent: a second apply changes nothing
  IF p_act = 'deny' THEN
    ok := desk.fadm_consent_decide(r.id, 'denied', p_decision_ref, 'customer-admin');
    IF ok THEN PERFORM desk.fadm_audit(r.requested_by, 'consent.applied', jsonb_build_object('consent', r.id, 'word', 'denied')); RETURN 'applied'; END IF;
    RETURN 'noop';
  END IF;
  -- approve: the case and the company must still be the ones that were asked, and the Control Plane window must not have ended
  SELECT * INTO s FROM desk.fadm_consent_tenant WHERE consent_id = r.id;
  SELECT c.ref INTO cref FROM desk.fadm_case c WHERE c.id = r.case_id;
  w := CASE WHEN s.consent_id IS NULL THEN 'no_snapshot' WHEN s.case_id <> r.case_id THEN 'case_mismatch' WHEN desk.fadm_case_tenant(cref) IS DISTINCT FROM s.tenant_id THEN 'moved' ELSE NULL END;
  IF w IS NOT NULL THEN
    PERFORM desk.fadm_audit(r.requested_by, 'consent.refused_company', jsonb_build_object('consent', r.id, 'why', w));
    UPDATE desk.fadm_consent SET status = 'cancelled' WHERE id = r.id;      -- never approved for another company; the trigger queues the cancel to the Control Plane
    RETURN 'moved';
  END IF;
  IF p_window_end IS NULL OR p_window_end <= now() THEN RETURN 'expired'; END IF;
  ok := desk.fadm_consent_decide(r.id, 'approved', p_decision_ref, 'customer-admin');
  IF ok THEN PERFORM desk.fadm_audit(r.requested_by, 'consent.applied', jsonb_build_object('consent', r.id, 'word', 'approved')); RETURN 'applied'; END IF;
  RETURN 'noop';
END $f$;
COMMENT ON FUNCTION desk.fadm_consent_apply(uuid, text, text, timestamptz) IS 'AD40: applies a customer decision that the Rust worker has ALREADY verified (signature, freshness, shape). Approve needs a sent push, the same case and company, a live Control Plane window. Closed words: applied, noop, moved, expired, no_consent, bad_call.';

-- H) grants ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
REVOKE ALL ON FUNCTION desk.fadm_consent_outbox_guard(), desk.fadm_consent_outbox_on_cancel(), desk.consent_outbox_claim(integer), desk.consent_outbox_done(bigint, text), desk.consent_poll_list(), desk.fadm_consent_apply(uuid, text, text, timestamptz) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  REVOKE EXECUTE ON FUNCTION desk.fadm_consent_outbox_guard(), desk.fadm_consent_outbox_on_cancel() FROM desk_app;
  GRANT EXECUTE ON FUNCTION desk.consent_outbox_claim(integer), desk.consent_outbox_done(bigint, text), desk.consent_poll_list(), desk.fadm_consent_apply(uuid, text, text, timestamptz) TO desk_app;
END IF; END $g$;

-- SELFTEST (rolls back; success is the exception P0BC4) ----------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad40_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD40 selftest: %', msg USING ERRCODE = 'P0BC3'; END IF; END $f$;
DO $$
DECLARE sfx text := substr(md5(random()::text), 1, 8); adr text; a1 uuid; a2 uuid; t1 uuid := gen_random_uuid(); t2 uuid := gen_random_uuid(); cA text; cB text; cAid uuid; cBid uuid; kA uuid; kB uuid; ob bigint; r record; w text; n integer; i integer;
  dref text := repeat('ab', 32); rs text := 'AD40 selftest: the case belongs to another company, signed contract.';
BEGIN
  SELECT local_part INTO adr FROM desk.fadm_address LIMIT 1;
  PERFORM pg_temp.ad40_ok(adr IS NOT NULL, 'a mailbox address exists to hang test cases on');
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a40a-' || sfx || '@selftest.invalid', 'AD40 A', 'agent', NULL, true, 'UTC') RETURNING id INTO a1;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a40b-' || sfx || '@selftest.invalid', 'AD40 B', 'agent', NULL, true, 'UTC') RETURNING id INTO a2;
  INSERT INTO desk.fadm_case (queue, address, thread_id, subject) VALUES ('support', adr, 'thr-ad40a-' || sfx, 'AD40 case A') RETURNING ref INTO cA;
  INSERT INTO desk.fadm_case (queue, address, thread_id, subject) VALUES ('support', adr, 'thr-ad40b-' || sfx, 'AD40 case B') RETURNING ref INTO cB;
  cAid := (SELECT id FROM desk.fadm_case WHERE ref = cA); cBid := (SELECT id FROM desk.fadm_case WHERE ref = cB);
  PERFORM pg_temp.ad40_ok(desk.fadm_case_bind(cA, t1, 'verified_domain', NULL, NULL, '{}'::jsonb) AND desk.fadm_case_bind(cB, t1, 'verified_domain', NULL, NULL, '{}'::jsonb), 'both cases are bound to company 1');
  -- the request and its push are one transaction
  kA := desk.fadm_consent_request(a1, cA, 'metadata', 'AD40 selftest request for case A, long enough');
  PERFORM pg_temp.ad40_ok((SELECT count(*) FROM desk.fadm_consent_outbox WHERE consent_id = kA AND kind = 'push' AND state = 'pending') = 1, 'the request wrote exactly one pending push');
  -- claim: arguments come from the database, a lease is taken, no second claim while leased
  SELECT * INTO r FROM desk.consent_outbox_claim(5) WHERE consent_id = kA;
  PERFORM pg_temp.ad40_ok(r.kind = 'push' AND r.tenant_id = t1 AND r.case_ref = cA AND r.employee = a1 AND r.scope = 'metadata', 'the claim returns the frozen company and the case of consent A'); ob := r.outbox_id;
  PERFORM pg_temp.ad40_ok(NOT EXISTS (SELECT 1 FROM desk.consent_outbox_claim(5) WHERE consent_id = kA), 'a leased row is not claimed twice');
  PERFORM pg_temp.ad40_ok((SELECT attempts FROM desk.fadm_consent_outbox WHERE id = ob) = 1, 'the claim counted the attempt');
  -- unavailable keeps it pending with a backoff; bad words are refused
  w := desk.consent_outbox_done(ob, 'unavailable');      -- the door runs first, its effect is read by the NEXT statement (one statement sees one snapshot)
  PERFORM pg_temp.ad40_ok(w = 'unavailable' AND (SELECT state FROM desk.fadm_consent_outbox WHERE id = ob) = 'pending' AND (SELECT next_try FROM desk.fadm_consent_outbox WHERE id = ob) > now(), 'unavailable keeps the row pending with a backoff');
  PERFORM pg_temp.ad40_ok(desk.consent_outbox_done(ob, 'banana') = 'bad_call' AND desk.consent_outbox_done(-1, 'sent') = 'noop', 'odd words and unknown ids are closed answers');
  -- an apply before the push was sent answers no_consent
  PERFORM pg_temp.ad40_ok(desk.fadm_consent_apply(kA, 'approve', dref, now() + interval '10 minutes') = 'no_consent', 'a consent that was never pushed can not be approved');
  w := desk.consent_outbox_done(ob, 'sent');      -- the door runs first, its effect is read by the NEXT statement (one statement sees one snapshot)
  PERFORM pg_temp.ad40_ok(w = 'sent' AND (SELECT state FROM desk.fadm_consent_outbox WHERE id = ob) = 'sent', 'sent closes the row');
  PERFORM pg_temp.ad40_ok(desk.consent_outbox_done(ob, 'sent') = 'noop', 'a second done is a noop (idempotent)');
  PERFORM pg_temp.ad40_ok(EXISTS (SELECT 1 FROM desk.consent_poll_list() WHERE consent_id = kA), 'a pushed consent is on the poll list');
  -- apply: bad refs, then approve, then idempotent
  PERFORM pg_temp.ad40_ok(desk.fadm_consent_apply(kA, 'approve', 'short', now() + interval '10 minutes') = 'bad_call' AND desk.fadm_consent_apply(kA, 'dance', dref, NULL) = 'bad_call', 'a bad decision ref or act is refused');
  PERFORM pg_temp.ad40_ok(desk.fadm_consent_apply(kA, 'approve', dref, now() - interval '1 minute') = 'expired', 'an approval whose Control Plane window ended is not applied');
  w := desk.fadm_consent_apply(kA, 'approve', dref, now() + interval '10 minutes');      -- the door runs first, its effect is read by the NEXT statement (one statement sees one snapshot)
  PERFORM pg_temp.ad40_ok(w = 'applied' AND (SELECT status FROM desk.fadm_consent WHERE id = kA) = 'approved', 'approve is applied through AD20 decide');
  PERFORM pg_temp.ad40_ok(desk.fadm_consent_apply(kA, 'approve', dref, now() + interval '10 minutes') = 'noop', 'a second approve changes nothing');
  PERFORM pg_temp.ad40_ok(EXISTS (SELECT 1 FROM desk.fadm_consent_open(a1, kA) o WHERE o.case_id = cAid), 'the approved consent opens its case (AD39 open still holds)');
  w := desk.fadm_consent_apply(kA, 'revoke', NULL, NULL);      -- the door runs first, its effect is read by the NEXT statement (one statement sees one snapshot)
  PERFORM pg_temp.ad40_ok(w = 'applied' AND NOT EXISTS (SELECT 1 FROM desk.fadm_consent_open(a1, kA)), 'a customer revoke closes the open');
  -- deny path
  kB := desk.fadm_consent_request(a2, cB, 'headers', 'AD40 selftest request for case B, long enough');
  SELECT * INTO r FROM desk.consent_outbox_claim(5) WHERE consent_id = kB; PERFORM desk.consent_outbox_done(r.outbox_id, 'sent');
  w := desk.fadm_consent_apply(kB, 'deny', dref, NULL);      -- the door runs first, its effect is read by the NEXT statement (one statement sees one snapshot)
  PERFORM pg_temp.ad40_ok(w = 'applied' AND (SELECT status FROM desk.fadm_consent WHERE id = kB) = 'denied', 'deny is applied');
  -- moved: the company changes (made through the owner role, as no door can) before the push / before the approve
  kA := desk.fadm_consent_request(a1, cA, 'metadata', 'AD40 selftest second request for case A, long');
  SET LOCAL ROLE desk_proof_owner;
  INSERT INTO desk.fadm_binding_correction (case_id, from_tenant, to_tenant, reason, payload_hash, proposer, status, decided_by, decided_at, consents_cancelled, consents_revoked, proposed_at, expires_at)
    VALUES (cAid, t1, t2, rs, desk.correction_payload_hash(cA, t1, t2, rs), a1, 'confirmed', a2, now(), 0, 0, now() - interval '1 hour', now() + interval '23 hours');
  RESET ROLE;
  PERFORM pg_temp.ad40_ok(NOT EXISTS (SELECT 1 FROM desk.consent_outbox_claim(20) WHERE consent_id = kA), 'a push whose company moved is never claimed');
  PERFORM pg_temp.ad40_ok((SELECT state || ':' || last_word FROM desk.fadm_consent_outbox WHERE consent_id = kA AND kind = 'push') = 'void:moved', 'its outbox row is void with the word moved');
  -- an approved-in-flight answer for a moved company: push was sent, then the company moved, then the approve arrives
  kB := desk.fadm_consent_request(a2, cB, 'content', 'AD40 selftest third request for case B, long enough');
  SELECT * INTO r FROM desk.consent_outbox_claim(5) WHERE consent_id = kB; PERFORM desk.consent_outbox_done(r.outbox_id, 'sent');
  SET LOCAL ROLE desk_proof_owner;
  INSERT INTO desk.fadm_binding_correction (case_id, from_tenant, to_tenant, reason, payload_hash, proposer, status, decided_by, decided_at, consents_cancelled, consents_revoked, proposed_at, expires_at)
    VALUES (cBid, t1, t2, rs, desk.correction_payload_hash(cB, t1, t2, rs), a1, 'confirmed', a2, now(), 0, 0, now() - interval '1 hour', now() + interval '23 hours');
  RESET ROLE;
  PERFORM pg_temp.ad40_ok(desk.fadm_consent_apply(kB, 'approve', dref, now() + interval '10 minutes') = 'moved', 'an approve for a company that moved answers moved');
  PERFORM pg_temp.ad40_ok((SELECT status FROM desk.fadm_consent WHERE id = kB) = 'cancelled', 'and the consent is cancelled, never approved');
  PERFORM pg_temp.ad40_ok(EXISTS (SELECT 1 FROM desk.fadm_consent_outbox WHERE consent_id = kB AND kind = 'cancel' AND state = 'pending'), 'the cancel to the Control Plane was queued by the trigger');
  -- the attempt ceiling: 8 unavailable tries, then the push is given up with a ledger line
  kA := desk.fadm_consent_request(a2, cB, 'metadata', 'AD40 selftest ceiling request, long enough');
  FOR i IN 1..8 LOOP
    UPDATE desk.fadm_consent_outbox SET next_try = now() WHERE consent_id = kA AND kind = 'push' AND state = 'pending';
    SELECT * INTO r FROM desk.consent_outbox_claim(20) WHERE consent_id = kA;
    PERFORM pg_temp.ad40_ok(r.outbox_id IS NOT NULL, 'try ' || i || ' is claimed');
    PERFORM desk.consent_outbox_done(r.outbox_id, 'unavailable');
  END LOOP;
  UPDATE desk.fadm_consent_outbox SET next_try = now() WHERE consent_id = kA AND kind = 'push' AND state = 'pending';
  PERFORM pg_temp.ad40_ok(NOT EXISTS (SELECT 1 FROM desk.consent_outbox_claim(20) WHERE consent_id = kA), 'after 8 tries nothing is claimed any more');
  PERFORM pg_temp.ad40_ok((SELECT state || ':' || last_word FROM desk.fadm_consent_outbox WHERE consent_id = kA AND kind = 'push') = 'failed:gave_up', 'the row is failed with the word gave_up');
  PERFORM pg_temp.ad40_ok(EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind = 'consent.push_gave_up' AND l.detail->>'consent' = kA::text), 'the give-up has a ledger line');
  -- append-only
  BEGIN DELETE FROM desk.fadm_consent_outbox WHERE id = ob; RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0BC1'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN UPDATE desk.fadm_consent_outbox SET state = 'pending', sent_at = NULL WHERE id = ob; RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0BC1'; EXCEPTION WHEN insufficient_privilege OR check_violation THEN NULL; END;
  PERFORM pg_temp.ad40_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind IN ('consent.pushed', 'consent.applied', 'consent.push_gave_up') AND (l.detail::text LIKE '%signed contract%' OR l.detail::text LIKE '%' || t1::text || '%')), 'the ledger lines hold no reason text and no company id');
  PERFORM pg_temp.ad40_ok(desk.fadm_ledger_verify(), 'the ledger chain still verifies');
  RAISE EXCEPTION 'AD40 selftest passed, rolling back' USING ERRCODE = 'P0BC4';
EXCEPTION WHEN SQLSTATE 'P0BC4' THEN RAISE NOTICE 'AD40 selftest: ALL RULES PASSED (rows rolled back)';
END $$;
