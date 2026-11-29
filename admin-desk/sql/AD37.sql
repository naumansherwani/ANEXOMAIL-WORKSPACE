-- AD37 (phase 1m B13 step T5, DUAL-APPROVED CORRECTION OF A WRONG CASE-TO-COMPANY BINDING), 29 Nov 2026 PKT. It carries AD36 (and AD30, AD20, AD34) forward: AD30 binds a case to ONE company forever (frozen trigger), so a wrong binding could never be fixed and consents issued under it pointed at the wrong company. AD37 adds the ONLY legal fix: a correction that one person proposes and a DIFFERENT person confirms, appended as history, with every consent of the wrong company closed in the same transaction.
-- ======================================================================================================================================================================================================
-- AD37 = AD36 (and AD30, AD20, AD34) CARRIED FORWARD. AD30 fadm_case_binding stays frozen and untouched (the original belief is never edited); AD37 only adds a correction history on top and replaces fadm_case_tenant IN PLACE (same signature) so every existing reader sees the effective company.
-- WHAT AD36 IS (its advance level): a two-person state machine (pending -> one end state, decider <> proposer by CHECK and by word), payload-hash-bound confirmation, one deny ends it, 24 h window, advisory + row lock, ONE writer, REVOKE of direct execute, closed outcome words, ledger lines with closed keys, selftest that rolls back.
-- HOW AD37 ADVANCES IT:
--   1) BITEMPORAL idea (Fowler, Bitemporal History): the original binding is never edited; the later knowledge is APPENDED as a confirmed correction; the old belief stays queryable (case_tenant_as_of, case_binding_history). Effective company = latest confirmed correction, else the binding.
--   2) a correction applies only if its FROM company is STILL the effective company when the second person confirms (`moved` voids the proposal): two corrections can never silently overwrite each other.
--   3) the confirmation CLEANS UP in the same transaction (tenant-misassociation response: revoke what was granted under the wrong company): open consent requests are cancelled, live consent windows are closed now; the counts go to the ledger and to the answer so the notice step can follow.
--   4) the confirmation is bound to the 12-character hash of the exact payload (case, from, to, reason) the checker's screen showed; reason text (20..300 chars) is shown to the checker and NEVER written to the ledger.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 append-only history table, forced RLS, SECURITY DEFINER with pinned search_path and the NOLOGIN least-privilege owner desk_proof_owner, partial unique index, identity ordering, advisory + row locks, SHA-256 payload binding, closed outcome words, selftest that rolls back. NIST AC-5, OWASP ASVS V4 + Logging.
-- SCHEMA-FIRST: read before writing: AD30 (desk.fadm_case_binding: case_id PK, tenant_id, source, actor, reviewer, evidence, bound_at, frozen trigger; fadm_case_bind = the only binding writer; fadm_case_tenant(case ref) returns tenant or NULL; fadm_consent_request refuses an unbound case), AD20 (desk.fadm_consent: statuses requested / approved / denied / revoked / expired / cancelled; guard allows requested -> cancelled and approved -> revoked; fadm_consent_revoke(consent, by_ref) closes a live window now), AD07 (desk.fadm_case: id, ref), AD34 (fadm_bind_proposal state-machine style; fadm_bind_may = the case.assign right), AD36 (ident_proposal_* = the pattern copied here; ident_active; desk_proof_owner grants), AD01/AD02 (fadm_owner, fadm_ledger_kind, fadm_audit).
-- ADVANCE-RESEARCH: [1m] B13 T5 (29 Nov 2026 web search; docs/claude/anexomail-command-center/admin-desk/D6-B13-T5-CORRECTION-RESEARCH-LIST-29NOV.md): (1) Martin Fowler Bitemporal History: the original record is never edited, later knowledge is appended, the old belief stays queryable; (2) B2B tenant-misassociation incident steps: contain, revoke grants, notify the affected organisations, reconstruct from the audit log, move to the right organisation; (3) NIST AC-5 + OWASP ASVS V4 + Snowflake multi-party approval + maker-checker; (4) installed AD36 pattern.
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/TENANT-IDENTITY-CONSENT-DECISION-24NOV.md (T5 = dual-approved correction procedure).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD37-check.sql
-- WHAT IT ADDS (AD01..AD36 unchanged except fadm_case_tenant, replaced in place): desk.fadm_binding_correction (+ guard + partial unique index), ledger kinds casecorr.proposed / confirmed / denied / withdrawn / expired / refused, doors case_correction_propose, case_correction_decide, case_correction_withdraw, case_correction_pending, case_correction_sweep, case_tenant_as_of, case_binding_history, the helper consent_cleanup.
-- WHO MAY DO WHAT: propose, decide, withdraw, pending and history need an ACTIVE person holding case.assign on the desk department (the right AD30 / AD34 / AD36 use); the decider is never the proposer; at most 3 open proposals per proposer; one open proposal per case; a proposal lives 24 hours.
-- HONEST LIMITS: that the NEW company UUID is a real company is proved by the Rust door asking the Control Plane (T4e) before it calls propose; the database refuses only a NULL or nil UUID. Telling the affected companies (notice step) is a human step after the answer; this file only returns the counts.

-- 0) PREFLIGHT ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DO $pf$ DECLARE miss text[] := ARRAY[]::text[];
BEGIN
  IF to_regclass('desk.fadm_case_binding') IS NULL THEN miss := array_append(miss, 'AD30 desk.fadm_case_binding'::text); END IF;
  IF to_regclass('desk.fadm_case') IS NULL THEN miss := array_append(miss, 'AD07 desk.fadm_case'::text); END IF;
  IF to_regclass('desk.fadm_consent') IS NULL THEN miss := array_append(miss, 'AD20 desk.fadm_consent'::text); END IF;
  IF to_regclass('desk.fadm_ident_proposal') IS NULL THEN miss := array_append(miss, 'AD36 desk.fadm_ident_proposal'::text); END IF;
  IF to_regprocedure('desk.fadm_case_tenant(text)') IS NULL THEN miss := array_append(miss, 'AD30 desk.fadm_case_tenant'::text); END IF;
  IF to_regprocedure('desk.fadm_consent_revoke(uuid,text)') IS NULL THEN miss := array_append(miss, 'AD20 desk.fadm_consent_revoke'::text); END IF;
  IF to_regprocedure('desk.fadm_bind_may(uuid)') IS NULL THEN miss := array_append(miss, 'AD34 desk.fadm_bind_may'::text); END IF;
  IF to_regprocedure('desk.ident_active(uuid)') IS NULL THEN miss := array_append(miss, 'AD36 desk.ident_active'::text); END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_proof_owner') THEN miss := array_append(miss, 'AD35 role desk_proof_owner'::text); END IF;
  IF cardinality(miss) > 0 THEN RAISE EXCEPTION 'AD37 needs AD01..AD36 first, missing: %', array_to_string(miss, ', ') USING ERRCODE = 'P0AZ0'; END IF;
END $pf$;

-- A) ledger kinds ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('casecorr.proposed', 'notice', 'B13 T5: a correction of a wrong case-to-company binding was proposed (ids and a 12-character hash only, never the reason text)'),
  ('casecorr.confirmed', 'high', 'B13 T5: a second person confirmed the correction; the effective company changed and consents of the old company were closed (counts only)'),
  ('casecorr.denied', 'notice', 'B13 T5: a second person denied the correction'),
  ('casecorr.withdrawn', 'info', 'B13 T5: the proposer took the correction back'),
  ('casecorr.expired', 'info', 'B13 T5: a correction proposal passed its 24 hours'),
  ('casecorr.refused', 'high', 'B13 T5: a propose / decide / withdraw call was refused (closed reason word)')
ON CONFLICT (kind) DO NOTHING;

-- B) the correction history (append-only: pending -> one end state) ------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_binding_correction (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  seq          bigint GENERATED ALWAYS AS IDENTITY,
  case_id      uuid NOT NULL REFERENCES desk.fadm_case(id),
  from_tenant  uuid NOT NULL,
  to_tenant    uuid NOT NULL,
  reason       text NOT NULL CHECK (length(reason) BETWEEN 20 AND 300 AND reason !~ E'[\\r\\n]'),
  payload_hash text NOT NULL CHECK (payload_hash ~ '^[0-9a-f]{12}$'),
  proposer     uuid NOT NULL REFERENCES desk.fadm_owner(id),
  proposed_at  timestamptz NOT NULL DEFAULT now(),
  expires_at   timestamptz NOT NULL DEFAULT now() + interval '24 hours',
  status       text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'denied', 'expired', 'withdrawn', 'void')),
  decided_by   uuid REFERENCES desk.fadm_owner(id),
  decided_at   timestamptz,
  consents_cancelled integer CHECK (consents_cancelled IS NULL OR consents_cancelled BETWEEN 0 AND 100000),
  consents_revoked   integer CHECK (consents_revoked IS NULL OR consents_revoked BETWEEN 0 AND 100000),
  CONSTRAINT binding_correction_tenants CHECK (from_tenant <> to_tenant AND to_tenant <> '00000000-0000-0000-0000-000000000000'::uuid AND from_tenant <> '00000000-0000-0000-0000-000000000000'::uuid),
  CONSTRAINT binding_correction_window CHECK (expires_at > proposed_at AND expires_at <= proposed_at + interval '24 hours'),
  CONSTRAINT binding_correction_two_people CHECK (status NOT IN ('confirmed', 'denied') OR (decided_by IS NOT NULL AND decided_by <> proposer)),
  CONSTRAINT binding_correction_withdraw_by_proposer CHECK (status <> 'withdrawn' OR decided_by = proposer),
  CONSTRAINT binding_correction_system_end CHECK (status NOT IN ('pending', 'expired', 'void') OR decided_by IS NULL),
  CONSTRAINT binding_correction_decided_at CHECK ((status = 'pending') = (decided_at IS NULL)),
  CONSTRAINT binding_correction_no_late_confirm CHECK (status <> 'confirmed' OR decided_at <= expires_at),
  CONSTRAINT binding_correction_counts_only_confirmed CHECK ((status = 'confirmed') = (consents_cancelled IS NOT NULL AND consents_revoked IS NOT NULL))
);
CREATE UNIQUE INDEX IF NOT EXISTS binding_correction_one_open ON desk.fadm_binding_correction (case_id) WHERE status = 'pending';
CREATE INDEX IF NOT EXISTS binding_correction_effective ON desk.fadm_binding_correction (case_id, seq DESC) WHERE status = 'confirmed';
CREATE INDEX IF NOT EXISTS binding_correction_open_by ON desk.fadm_binding_correction (proposer) WHERE status = 'pending';
ALTER TABLE desk.fadm_binding_correction ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_binding_correction FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_binding_correction FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_binding_correction' AND policyname = 'p_binding_correction_none') THEN
    CREATE POLICY p_binding_correction_none ON desk.fadm_binding_correction FOR ALL USING (false) WITH CHECK (false);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_binding_correction' AND policyname = 'p_proof_owner') THEN
    CREATE POLICY p_proof_owner ON desk.fadm_binding_correction FOR ALL TO desk_proof_owner USING (true) WITH CHECK (true);
  END IF;
END $p$;
COMMENT ON TABLE desk.fadm_binding_correction IS 'AD37: corrections of a wrong case-to-company binding. The original binding (AD30) is never edited; a confirmed correction is appended. One open per case; 24 h life; pending -> exactly one end state (guard trigger); decider <> proposer (CHECK); payload bound by a 12-character hash; never read or written by a client role.';

CREATE OR REPLACE FUNCTION desk.binding_correction_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog AS $f$
BEGIN
  IF TG_OP IN ('DELETE', 'TRUNCATE') THEN RAISE EXCEPTION 'desk.fadm_binding_correction is append-only (% refused)', TG_OP USING ERRCODE = 'insufficient_privilege'; END IF;
  IF OLD.status <> 'pending' THEN RAISE EXCEPTION 'a decided correction never changes' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF NEW.status = 'pending' THEN RAISE EXCEPTION 'a pending correction may only move to an end state' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF (NEW.id, NEW.seq, NEW.case_id, NEW.from_tenant, NEW.to_tenant, NEW.reason, NEW.payload_hash, NEW.proposer, NEW.proposed_at, NEW.expires_at)
     IS DISTINCT FROM (OLD.id, OLD.seq, OLD.case_id, OLD.from_tenant, OLD.to_tenant, OLD.reason, OLD.payload_hash, OLD.proposer, OLD.proposed_at, OLD.expires_at)
    THEN RAISE EXCEPTION 'only the end state may change' USING ERRCODE = 'insufficient_privilege'; END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS binding_correction_guard ON desk.fadm_binding_correction;
CREATE TRIGGER binding_correction_guard BEFORE UPDATE OR DELETE ON desk.fadm_binding_correction FOR EACH ROW EXECUTE FUNCTION desk.binding_correction_guard();
DROP TRIGGER IF EXISTS binding_correction_guard_t ON desk.fadm_binding_correction;
CREATE TRIGGER binding_correction_guard_t BEFORE TRUNCATE ON desk.fadm_binding_correction FOR EACH STATEMENT EXECUTE FUNCTION desk.binding_correction_guard();

-- C) the EFFECTIVE company: latest confirmed correction, else the original binding (same signature as AD30, replaced in place) -------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_case_tenant(p_case text) RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT COALESCE((SELECT k.to_tenant FROM desk.fadm_binding_correction k WHERE k.case_id = c.id AND k.status = 'confirmed' ORDER BY k.seq DESC LIMIT 1), b.tenant_id)
  FROM desk.fadm_case c JOIN desk.fadm_case_binding b ON b.case_id = c.id WHERE c.ref = p_case
$f$;
COMMENT ON FUNCTION desk.fadm_case_tenant(text) IS 'AD37 (replaces AD30 in place): the EFFECTIVE company of a case = the latest confirmed correction, else the original binding; NULL = unresolved (consent requests stay closed).';

-- the company the case was bound to at a moment in time (the old belief stays queryable) ---------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.case_tenant_as_of(p_case text, p_at timestamptz) RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT CASE WHEN b.bound_at > p_at THEN NULL
              ELSE COALESCE((SELECT k.to_tenant FROM desk.fadm_binding_correction k WHERE k.case_id = c.id AND k.status = 'confirmed' AND k.decided_at <= p_at ORDER BY k.seq DESC LIMIT 1), b.tenant_id) END
  FROM desk.fadm_case c JOIN desk.fadm_case_binding b ON b.case_id = c.id WHERE c.ref = p_case
$f$;
COMMENT ON FUNCTION desk.case_tenant_as_of(text, timestamptz) IS 'AD37: who the case was bound to at a given time (NULL = not yet bound / unknown case).';

-- D) helpers ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.correction_payload_hash(p_case text, p_from uuid, p_to uuid, p_reason text) RETURNS text LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT left(encode(sha256(convert_to(concat_ws('|', 'corr', COALESCE(p_case, ''), COALESCE(p_from::text, ''), COALESCE(p_to::text, ''), COALESCE(p_reason, '')), 'UTF8')), 'hex'), 12)
$f$;
CREATE OR REPLACE FUNCTION desk.case_correction_refuse(p_actor uuid, p_step text, p_word text) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN PERFORM desk.fadm_audit(p_actor, 'casecorr.refused', jsonb_build_object('step', p_step, 'why', p_word)); RETURN p_word; END $f$;

-- consent_cleanup: close what was granted under the WRONG company (open requests -> cancelled, live windows -> revoked now). Returns the two counts. Runs only inside the confirm transaction. ---
CREATE OR REPLACE FUNCTION desk.consent_cleanup(p_case uuid) RETURNS TABLE (cancelled integer, revoked integer) LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE r record; nc integer := 0; nr integer := 0;
BEGIN
  FOR r IN SELECT id, status FROM desk.fadm_consent WHERE case_id = p_case AND status IN ('requested', 'approved') ORDER BY requested_at FOR UPDATE LOOP
    IF r.status = 'requested' THEN
      UPDATE desk.fadm_consent SET status = 'cancelled' WHERE id = r.id;
      nc := nc + 1;
    ELSIF desk.fadm_consent_revoke(r.id, 'case-corrected') THEN
      nr := nr + 1;
    END IF;
  END LOOP;
  cancelled := nc; revoked := nr; RETURN NEXT;
END $f$;
COMMENT ON FUNCTION desk.consent_cleanup(uuid) IS 'AD37: closes every open consent request (cancelled) and every live consent window (revoked now) of one case; used only by case_correction_decide.';

-- expire the stale open proposals; every expiry is a ledger line; returns how many ---------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.case_correction_sweep() RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE r record; n integer := 0;
BEGIN
  FOR r IN SELECT * FROM desk.fadm_binding_correction WHERE status = 'pending' AND expires_at <= now() ORDER BY expires_at LIMIT 200 FOR UPDATE SKIP LOCKED LOOP
    UPDATE desk.fadm_binding_correction SET status = 'expired', decided_at = now() WHERE id = r.id;
    PERFORM desk.fadm_audit(NULL, 'casecorr.expired', jsonb_build_object('proposal', r.id));
    n := n + 1;
  END LOOP;
  RETURN n;
END $f$;

-- E) PROPOSE -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.case_correction_propose(p_actor uuid, p_case text, p_to uuid, p_reason text)
RETURNS TABLE (outcome text, proposal_id uuid, payload_hash text) LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE why text; c record; cur uuid; nid uuid; h text; rs text;
BEGIN
  rs := btrim(COALESCE(p_reason, ''));
  IF NOT desk.ident_active(p_actor) THEN why := 'not_active_staff';
  ELSIF NOT desk.fadm_bind_may(p_actor) THEN why := 'no_right';
  ELSIF p_to IS NULL OR p_to = '00000000-0000-0000-0000-000000000000'::uuid THEN why := 'bad_tenant';
  ELSIF length(rs) < 20 OR length(rs) > 300 OR rs ~ E'[\\r\\n]' THEN why := 'bad_reason';
  END IF;
  IF why IS NULL THEN
    SELECT * INTO c FROM desk.fadm_case WHERE ref = p_case;
    IF NOT FOUND THEN why := 'no_case'; END IF;
  END IF;
  IF why IS NULL THEN
    PERFORM pg_advisory_xact_lock(hashtextextended('desk.case_correction:' || c.id::text, 37));
    cur := desk.fadm_case_tenant(c.ref);
    IF cur IS NULL THEN why := 'not_bound';
    ELSIF cur = p_to THEN why := 'same_tenant';
    ELSE
      PERFORM desk.case_correction_sweep();                                   -- a stale open proposal must not block a new one
      IF EXISTS (SELECT 1 FROM desk.fadm_binding_correction x WHERE x.case_id = c.id AND x.status = 'pending') THEN why := 'already_open';
      ELSIF (SELECT count(*) FROM desk.fadm_binding_correction x WHERE x.proposer = p_actor AND x.status = 'pending') >= 3 THEN why := 'too_many_open';
      END IF;
    END IF;
  END IF;
  IF why IS NOT NULL THEN outcome := desk.case_correction_refuse(p_actor, 'propose', why); proposal_id := NULL; payload_hash := NULL; RETURN NEXT; RETURN; END IF;
  h := desk.correction_payload_hash(c.ref, cur, p_to, rs);
  INSERT INTO desk.fadm_binding_correction (case_id, from_tenant, to_tenant, reason, payload_hash, proposer) VALUES (c.id, cur, p_to, rs, h, p_actor) RETURNING id INTO nid;
  PERFORM desk.fadm_audit(p_actor, 'casecorr.proposed', jsonb_build_object('proposal', nid, 'case', c.ref, 'from', cur, 'to', p_to, 'hash', h));   -- the reason text is NEVER written to the ledger
  outcome := 'proposed'; proposal_id := nid; payload_hash := h; RETURN NEXT;
END $f$;
COMMENT ON FUNCTION desk.case_correction_propose(uuid, text, uuid, text) IS 'AD37: propose that a bound case really belongs to ANOTHER company. Closed words: proposed, not_active_staff, no_right, bad_tenant, bad_reason, no_case, not_bound, same_tenant, already_open, too_many_open.';

-- F) DECIDE (confirm or deny) -------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.case_correction_decide(p_actor uuid, p_proposal uuid, p_confirm boolean, p_seen text)
RETURNS TABLE (outcome text, from_tenant uuid, consents_cancelled integer, consents_revoked integer) LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE p record; why text; cref text; cur uuid; cl record;
BEGIN
  outcome := NULL; from_tenant := NULL; consents_cancelled := NULL; consents_revoked := NULL;
  IF p_confirm IS NULL THEN why := 'bad_call';
  ELSIF NOT desk.ident_active(p_actor) THEN why := 'not_active_staff';
  ELSIF NOT desk.fadm_bind_may(p_actor) THEN why := 'no_right';
  END IF;
  IF why IS NULL THEN
    PERFORM pg_advisory_xact_lock(hashtextextended('desk.case_correction_decide:' || COALESCE(p_proposal::text, '-'), 37));
    SELECT * INTO p FROM desk.fadm_binding_correction WHERE id = p_proposal FOR UPDATE;     -- row lock + advisory lock: confirm and deny on one proposal run one after the other, the first wins
    IF NOT FOUND THEN why := 'no_proposal';
    ELSIF p.status <> 'pending' THEN why := 'already_decided';
    ELSIF p.expires_at <= now() THEN
      UPDATE desk.fadm_binding_correction SET status = 'expired', decided_at = now() WHERE id = p.id;
      PERFORM desk.fadm_audit(NULL, 'casecorr.expired', jsonb_build_object('proposal', p.id));
      outcome := 'expired'; RETURN NEXT; RETURN;
    ELSIF p.proposer = p_actor THEN why := 'same_person';
    ELSE
      SELECT ref INTO cref FROM desk.fadm_case WHERE id = p.case_id;
      IF p_confirm AND (p_seen IS NULL OR p_seen <> p.payload_hash OR p.payload_hash <> desk.correction_payload_hash(cref, p.from_tenant, p.to_tenant, p.reason)) THEN why := 'payload_changed';   -- the checker confirms only what his screen showed
      END IF;
    END IF;
  END IF;
  IF why IS NOT NULL THEN outcome := desk.case_correction_refuse(p_actor, 'decide', why); RETURN NEXT; RETURN; END IF;
  IF NOT p_confirm THEN
    UPDATE desk.fadm_binding_correction SET status = 'denied', decided_by = p_actor, decided_at = now() WHERE id = p.id;       -- one deny ends it
    PERFORM desk.fadm_audit(p_actor, 'casecorr.denied', jsonb_build_object('proposal', p.id, 'case', cref));
    outcome := 'denied'; RETURN NEXT; RETURN;
  END IF;
  -- `moved`: the company the proposal wanted to leave must STILL be the effective company; two corrections never silently overwrite each other
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.case_correction:' || p.case_id::text, 37));
  cur := desk.fadm_case_tenant(cref);
  IF cur IS DISTINCT FROM p.from_tenant THEN
    UPDATE desk.fadm_binding_correction SET status = 'void', decided_at = now() WHERE id = p.id;
    PERFORM desk.fadm_audit(p_actor, 'casecorr.refused', jsonb_build_object('step', 'decide', 'proposal', p.id, 'why', 'moved'));
    outcome := 'moved'; RETURN NEXT; RETURN;
  END IF;
  SELECT * INTO cl FROM desk.consent_cleanup(p.case_id);                      -- the same transaction: what was granted under the wrong company is closed
  UPDATE desk.fadm_binding_correction SET status = 'confirmed', decided_by = p_actor, decided_at = now(), consents_cancelled = cl.cancelled, consents_revoked = cl.revoked WHERE id = p.id;
  PERFORM desk.fadm_audit(p_actor, 'casecorr.confirmed', jsonb_build_object('proposal', p.id, 'case', cref, 'from', p.from_tenant, 'to', p.to_tenant, 'cancelled', cl.cancelled, 'revoked', cl.revoked));
  outcome := 'confirmed'; from_tenant := p.from_tenant; consents_cancelled := cl.cancelled; consents_revoked := cl.revoked; RETURN NEXT;
END $f$;
COMMENT ON FUNCTION desk.case_correction_decide(uuid, uuid, boolean, text) IS 'AD37: a DIFFERENT person confirms (only with the payload hash his screen showed) or denies; first decision wins. Confirm re-checks from = effective company (moved voids), closes the consents of the old company in the same transaction and returns the old company and the two counts. Closed words: confirmed, denied, expired, no_proposal, already_decided, same_person, no_right, not_active_staff, payload_changed, moved, bad_call.';

-- G) WITHDRAW (proposer only) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.case_correction_withdraw(p_actor uuid, p_proposal uuid) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE p record; why text;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.case_correction_decide:' || COALESCE(p_proposal::text, '-'), 37));
  SELECT * INTO p FROM desk.fadm_binding_correction WHERE id = p_proposal FOR UPDATE;
  IF NOT desk.ident_active(p_actor) THEN why := 'not_active_staff';
  ELSIF NOT FOUND THEN why := 'no_proposal';
  ELSIF p.proposer <> p_actor THEN why := 'not_proposer';
  ELSIF p.status <> 'pending' THEN why := 'already_decided';
  END IF;
  IF why IS NOT NULL THEN RETURN desk.case_correction_refuse(p_actor, 'withdraw', why); END IF;
  UPDATE desk.fadm_binding_correction SET status = 'withdrawn', decided_by = p_actor, decided_at = now() WHERE id = p.id;
  PERFORM desk.fadm_audit(p_actor, 'casecorr.withdrawn', jsonb_build_object('proposal', p.id));
  RETURN 'withdrawn';
END $f$;
COMMENT ON FUNCTION desk.case_correction_withdraw(uuid, uuid) IS 'AD37: the proposer takes a pending correction back. Closed words: withdrawn, not_active_staff, no_proposal, not_proposer, already_decided.';

-- H) READERS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.case_correction_pending(p_actor uuid)
RETURNS TABLE (proposal_id uuid, case_ref text, from_tenant uuid, to_tenant uuid, reason text, payload_hash text, proposer_role text, seconds_left integer, mine boolean)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
  SELECT p.id, c.ref, p.from_tenant, p.to_tenant, p.reason, p.payload_hash, o.role, GREATEST(0, floor(extract(epoch FROM p.expires_at - now()))::integer), p.proposer = p_actor
  FROM desk.fadm_binding_correction p
  JOIN desk.fadm_case c ON c.id = p.case_id
  JOIN desk.fadm_owner o ON o.id = p.proposer
  WHERE p.status = 'pending' AND p.expires_at > now() AND desk.ident_active(p_actor) AND desk.fadm_bind_may(p_actor)
  ORDER BY p.proposed_at DESC LIMIT 100
$f$;
COMMENT ON FUNCTION desk.case_correction_pending(uuid) IS 'AD37: open correction proposals for a person with case.assign: the exact case, the company it leaves and the company it joins, the reason the checker must read, the payload hash to send back when confirming, seconds left, whether it is mine. No person ids.';

CREATE OR REPLACE FUNCTION desk.case_binding_history(p_actor uuid, p_case text)
RETURNS TABLE (step integer, what text, tenant_id uuid, at timestamptz, source text) LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
  SELECT 0, 'bound'::text, b.tenant_id, b.bound_at, b.source
  FROM desk.fadm_case c JOIN desk.fadm_case_binding b ON b.case_id = c.id WHERE c.ref = p_case AND desk.ident_active(p_actor) AND desk.fadm_bind_may(p_actor)
  UNION ALL
  SELECT (row_number() OVER (ORDER BY k.seq))::integer, 'corrected'::text, k.to_tenant, k.decided_at, 'correction'::text
  FROM desk.fadm_binding_correction k JOIN desk.fadm_case c ON c.id = k.case_id WHERE c.ref = p_case AND k.status = 'confirmed' AND desk.ident_active(p_actor) AND desk.fadm_bind_may(p_actor)
  ORDER BY 1
$f$;
COMMENT ON FUNCTION desk.case_binding_history(uuid, text) IS 'AD37: the original binding first, then every confirmed correction in order (the old belief stays queryable). Needs case.assign.';

-- I) ownership and grants ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
GRANT SELECT, INSERT, UPDATE ON desk.fadm_binding_correction TO desk_proof_owner;
GRANT SELECT ON desk.fadm_case, desk.fadm_case_binding TO desk_proof_owner;
GRANT EXECUTE ON FUNCTION desk.correction_payload_hash(text, uuid, uuid, text) TO desk_proof_owner;
DO $a$ DECLARE f text; BEGIN
  FOREACH f IN ARRAY ARRAY[
    'desk.binding_correction_guard()', 'desk.case_correction_refuse(uuid, text, text)', 'desk.case_correction_sweep()', 'desk.case_correction_propose(uuid, text, uuid, text)',
    'desk.case_correction_decide(uuid, uuid, boolean, text)', 'desk.case_correction_withdraw(uuid, uuid)', 'desk.case_correction_pending(uuid)', 'desk.case_binding_history(uuid, text)', 'desk.case_tenant_as_of(text, timestamptz)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC', f);
  END LOOP;
  EXECUTE 'REVOKE ALL ON FUNCTION desk.correction_payload_hash(text, uuid, uuid, text) FROM PUBLIC';
  EXECUTE 'REVOKE ALL ON FUNCTION desk.consent_cleanup(uuid) FROM PUBLIC';
END $a$;
-- the effective-company readers and the doors the app role needs; consent_cleanup is NEVER granted to the app role (only the decide door calls it)
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  REVOKE EXECUTE ON FUNCTION desk.consent_cleanup(uuid) FROM desk_app;
  GRANT EXECUTE ON FUNCTION desk.case_correction_sweep(), desk.case_correction_propose(uuid, text, uuid, text), desk.case_correction_decide(uuid, uuid, boolean, text),
    desk.case_correction_withdraw(uuid, uuid), desk.case_correction_pending(uuid), desk.case_binding_history(uuid, text), desk.case_tenant_as_of(text, timestamptz) TO desk_app;
END IF; END $g$;

-- SELFTEST (rolls back; success is the exception P0AZ4) -----------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad37_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD37 selftest: %', msg USING ERRCODE = 'P0AZ3'; END IF; END $f$;
DO $$
DECLARE sfx text := substr(md5(random()::text), 1, 8); adr text; a1 uuid; a2 uuid; a3 uuid; unit uuid := desk.fadm_unit_id('department', 'desk'); t1 uuid := gen_random_uuid(); t2 uuid := gen_random_uuid(); t3 uuid := gen_random_uuid();
  c1 text; c2 text; c3 text; cid uuid; c3id uuid; wid uuid; r record; pid uuid; pid2 uuid; ph text; w text; k1 uuid; k2 uuid; k3 uuid; rs text := 'The sender domain belongs to another company, proven by the signed contract.'; ts0 timestamptz; i integer;
BEGIN
  SELECT local_part INTO adr FROM desk.fadm_address LIMIT 1;
  PERFORM pg_temp.ad37_ok(adr IS NOT NULL, 'a mailbox address exists to hang test cases on');
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a37a-' || sfx || '@selftest.invalid', 'AD37 A', 'agent', NULL, true, 'UTC') RETURNING id INTO a1;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a37b-' || sfx || '@selftest.invalid', 'AD37 B', 'agent', NULL, true, 'UTC') RETURNING id INTO a2;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a37c-' || sfx || '@selftest.invalid', 'AD37 C', 'agent', NULL, true, 'UTC') RETURNING id INTO a3;
  INSERT INTO desk.fadm_rel (object_type, object_id, relation, subject_type, subject_id, created_by) VALUES ('unit', unit, 'lead', 'owner', a1, a1), ('unit', unit, 'lead', 'owner', a2, a1);   -- a1 and a2 hold case.assign; a3 does not
  INSERT INTO desk.fadm_case (queue, address, thread_id, subject) VALUES ('support', adr, 'thr-ad37a-' || sfx, 'AD37 case A') RETURNING ref INTO c1;
  INSERT INTO desk.fadm_case (queue, address, thread_id, subject) VALUES ('support', adr, 'thr-ad37b-' || sfx, 'AD37 unbound case') RETURNING ref INTO c2;
  INSERT INTO desk.fadm_case (queue, address, thread_id, subject) VALUES ('support', adr, 'thr-ad37c-' || sfx, 'AD37 case C') RETURNING ref INTO c3;
  cid := (SELECT id FROM desk.fadm_case WHERE ref = c1);
  PERFORM pg_temp.ad37_ok(desk.fadm_case_bind(c1, t1, 'verified_domain', NULL, NULL, '{}'::jsonb) AND desk.fadm_case_bind(c3, t1, 'verified_domain', NULL, NULL, '{}'::jsonb), 'two cases are bound to company 1');
  PERFORM pg_temp.ad37_ok(desk.fadm_case_tenant(c1) = t1, 'before any correction the effective company is the binding');
  -- refusals
  SELECT * INTO r FROM desk.case_correction_propose(a3, c1, t2, rs); PERFORM pg_temp.ad37_ok(r.outcome = 'no_right' AND r.proposal_id IS NULL, 'a person without case.assign can not propose');
  SELECT * INTO r FROM desk.case_correction_propose(NULL, c1, t2, rs); PERFORM pg_temp.ad37_ok(r.outcome = 'not_active_staff', 'no actor is refused');
  SELECT * INTO r FROM desk.case_correction_propose(a1, c1, NULL, rs); PERFORM pg_temp.ad37_ok(r.outcome = 'bad_tenant', 'no company is refused');
  SELECT * INTO r FROM desk.case_correction_propose(a1, c1, '00000000-0000-0000-0000-000000000000'::uuid, rs); PERFORM pg_temp.ad37_ok(r.outcome = 'bad_tenant', 'the nil UUID is refused');
  SELECT * INTO r FROM desk.case_correction_propose(a1, c1, t2, 'too short'); PERFORM pg_temp.ad37_ok(r.outcome = 'bad_reason', 'a short reason is refused');
  SELECT * INTO r FROM desk.case_correction_propose(a1, c1, t2, E'a reason that is long enough\nbut has a new line'); PERFORM pg_temp.ad37_ok(r.outcome = 'bad_reason', 'a reason with a line break is refused');
  SELECT * INTO r FROM desk.case_correction_propose(a1, 'C-NOPE99', t2, rs); PERFORM pg_temp.ad37_ok(r.outcome = 'no_case', 'an unknown case is refused');
  SELECT * INTO r FROM desk.case_correction_propose(a1, c2, t2, rs); PERFORM pg_temp.ad37_ok(r.outcome = 'not_bound', 'an unbound case has nothing to correct');
  SELECT * INTO r FROM desk.case_correction_propose(a1, c1, t1, rs); PERFORM pg_temp.ad37_ok(r.outcome = 'same_tenant', 'a correction to the same company is refused');
  -- consents to be cleaned: one open request, one live window
  PERFORM pg_temp.ad37_ok(EXISTS (SELECT 1 FROM desk.fadm_consent WHERE case_id = cid) IS NOT TRUE, 'the new case has no consent yet');
  PERFORM desk.fadm_consent_request(a3, c1, 'metadata', 'AD37 selftest: a request that stays open');
  w := '';
  PERFORM desk.fadm_consent_decide(desk.fadm_consent_request(a3, c1, 'headers', 'AD37 selftest: a request that gets approved'), 'approved', 'ad37-consent-' || sfx, 'ad37-appr-' || sfx);
  PERFORM pg_temp.ad37_ok((SELECT count(*) FROM desk.fadm_consent WHERE case_id = cid AND status = 'requested') = 1 AND (SELECT count(*) FROM desk.fadm_consent WHERE case_id = cid AND status = 'approved') = 1, 'one open request and one live window exist before the correction');
  -- propose
  SELECT * INTO r FROM desk.case_correction_propose(a1, c1, t2, rs); pid := r.proposal_id; ph := r.payload_hash;
  PERFORM pg_temp.ad37_ok(r.outcome = 'proposed' AND pid IS NOT NULL AND ph ~ '^[0-9a-f]{12}$', 'a correction is stored with its payload hash');
  PERFORM pg_temp.ad37_ok(desk.fadm_case_tenant(c1) = t1 AND (SELECT count(*) FROM desk.fadm_consent WHERE case_id = cid AND status IN ('requested', 'approved')) = 2, 'a proposal alone changes nothing');
  SELECT * INTO r FROM desk.case_correction_propose(a2, c1, t3, rs); PERFORM pg_temp.ad37_ok(r.outcome = 'already_open', 'one open correction per case');
  PERFORM pg_temp.ad37_ok((SELECT count(*) FROM desk.case_correction_pending(a2) WHERE proposal_id = pid AND case_ref = c1 AND from_tenant = t1 AND to_tenant = t2 AND payload_hash = ph AND reason = rs AND NOT mine) = 1 AND (SELECT count(*) FROM desk.case_correction_pending(a1) WHERE proposal_id = pid AND mine) = 1 AND (SELECT count(*) FROM desk.case_correction_pending(a3)) = 0, 'the pending reader shows the exact payload to the checker, marks mine, shows nothing without the right');
  -- decide refusals
  SELECT * INTO r FROM desk.case_correction_decide(a1, pid, true, ph); PERFORM pg_temp.ad37_ok(r.outcome = 'same_person', 'the proposer can not confirm his own proposal');
  SELECT * INTO r FROM desk.case_correction_decide(a3, pid, true, ph); PERFORM pg_temp.ad37_ok(r.outcome = 'no_right', 'a person without case.assign can not confirm');
  SELECT * INTO r FROM desk.case_correction_decide(a2, pid, true, NULL); PERFORM pg_temp.ad37_ok(r.outcome = 'payload_changed', 'a confirmation needs the hash the checker saw');
  SELECT * INTO r FROM desk.case_correction_decide(a2, pid, true, 'ffffffffffff'); PERFORM pg_temp.ad37_ok(r.outcome = 'payload_changed', 'a wrong hash is refused');
  SELECT * INTO r FROM desk.case_correction_decide(a2, gen_random_uuid(), true, ph); PERFORM pg_temp.ad37_ok(r.outcome = 'no_proposal', 'an unknown proposal is refused');
  SELECT * INTO r FROM desk.case_correction_decide(a2, pid, NULL, ph); PERFORM pg_temp.ad37_ok(r.outcome = 'bad_call', 'a missing choice is refused');
  PERFORM pg_temp.ad37_ok((SELECT status FROM desk.fadm_binding_correction WHERE id = pid) = 'pending' AND desk.fadm_case_tenant(c1) = t1, 'refusals left the proposal pending and the company unchanged');
  -- confirm
  ts0 := clock_timestamp();
  SELECT * INTO r FROM desk.case_correction_decide(a2, pid, true, ph);
  PERFORM pg_temp.ad37_ok(r.outcome = 'confirmed' AND r.from_tenant = t1 AND r.consents_cancelled = 1 AND r.consents_revoked = 1, 'a different person confirms with the hash he saw; the answer carries the old company and the two counts: ' || COALESCE(r.outcome, '-'));
  PERFORM pg_temp.ad37_ok(desk.fadm_case_tenant(c1) = t2, 'the effective company is now the corrected one');
  PERFORM pg_temp.ad37_ok((SELECT tenant_id FROM desk.fadm_case_binding WHERE case_id = cid) = t1, 'the ORIGINAL binding row is untouched (the old belief is never edited)');
  PERFORM pg_temp.ad37_ok(desk.fadm_case_tenant(c3) = t1, 'another case of company 1 is not touched');
  PERFORM pg_temp.ad37_ok((SELECT count(*) FROM desk.fadm_consent WHERE case_id = cid AND status = 'cancelled') = 1 AND (SELECT count(*) FROM desk.fadm_consent WHERE case_id = cid AND status = 'revoked') = 1 AND (SELECT count(*) FROM desk.fadm_consent WHERE case_id = cid AND status IN ('requested', 'approved')) = 0, 'the open request is cancelled and the live window is revoked');
  PERFORM pg_temp.ad37_ok((SELECT consents_cancelled = 1 AND consents_revoked = 1 AND decided_by = a2 FROM desk.fadm_binding_correction WHERE id = pid), 'the correction row keeps the counts and both people');
  SELECT * INTO r FROM desk.case_correction_decide(a2, pid, true, ph); PERFORM pg_temp.ad37_ok(r.outcome = 'already_decided', 'one approval = one execution');
  SELECT * INTO r FROM desk.case_correction_decide(a2, pid, false, ph); PERFORM pg_temp.ad37_ok(r.outcome = 'already_decided', 'a decided correction never changes');
  PERFORM pg_temp.ad37_ok(desk.case_tenant_as_of(c1, now() + interval '1 second') = t2 AND desk.case_tenant_as_of(c1, now()) = t2 AND desk.case_tenant_as_of(c1, now() - interval '10 days') IS NULL AND desk.case_tenant_as_of('C-NOPE99', now()) IS NULL, 'as-of answers the effective company at a moment, nothing before the binding existed (one transaction cannot separate bind and correction in time; the reader is proved by the live look)');
  PERFORM pg_temp.ad37_ok((SELECT count(*) FROM desk.case_binding_history(a1, c1)) = 2 AND (SELECT tenant_id FROM desk.case_binding_history(a1, c1) WHERE step = 0) = t1 AND (SELECT tenant_id FROM desk.case_binding_history(a1, c1) WHERE step = 1) = t2 AND (SELECT count(*) FROM desk.case_binding_history(a3, c1)) = 0, 'history = binding first, then corrections; nothing without the right');
  -- a second correction chains from the new company
  SELECT * INTO r FROM desk.case_correction_propose(a2, c1, t1, rs); pid2 := r.proposal_id; PERFORM pg_temp.ad37_ok(r.outcome = 'proposed', 'a second correction starts from the effective company');
  SELECT * INTO r FROM desk.case_correction_decide(a1, pid2, false, NULL); PERFORM pg_temp.ad37_ok(r.outcome = 'denied' AND desk.fadm_case_tenant(c1) = t2, 'one deny ends it and changes nothing');
  -- moved: a proposal whose FROM company is no longer effective is voided (made old through the owner role, as no door can)
  c3id := (SELECT id FROM desk.fadm_case WHERE ref = c3);
  SELECT * INTO r FROM desk.case_correction_propose(a1, c3, t3, rs); pid := r.proposal_id; ph := r.payload_hash;
  SET LOCAL ROLE desk_proof_owner;
  INSERT INTO desk.fadm_binding_correction (case_id, from_tenant, to_tenant, reason, payload_hash, proposer, status, decided_by, decided_at, consents_cancelled, consents_revoked, proposed_at, expires_at)
    VALUES (c3id, t1, t2, rs, desk.correction_payload_hash(c3, t1, t2, rs), a1, 'confirmed', a2, now(), 0, 0, now() - interval '1 hour', now() + interval '23 hours');
  RESET ROLE;
  PERFORM pg_temp.ad37_ok(desk.fadm_case_tenant(c3) = t2, 'a newer confirmed correction moved the case meanwhile');
  SELECT * INTO r FROM desk.case_correction_decide(a2, pid, true, ph); PERFORM pg_temp.ad37_ok(r.outcome = 'moved', 'a stale from-company answers moved: ' || COALESCE(r.outcome, '-'));
  PERFORM pg_temp.ad37_ok((SELECT status FROM desk.fadm_binding_correction WHERE id = pid) = 'void' AND desk.fadm_case_tenant(c3) = t2, 'the stale proposal is void and nothing was overwritten');
  -- withdraw
  SELECT * INTO r FROM desk.case_correction_propose(a1, c3, t3, rs); pid2 := r.proposal_id;
  PERFORM pg_temp.ad37_ok(desk.case_correction_withdraw(a2, pid2) = 'not_proposer' AND desk.case_correction_withdraw(a1, pid2) = 'withdrawn' AND desk.case_correction_withdraw(a1, pid2) = 'already_decided' AND desk.case_correction_withdraw(a1, gen_random_uuid()) = 'no_proposal', 'only the proposer withdraws, once');
  -- too many open (3 per person)
  FOR i IN 1 .. 3 LOOP
    INSERT INTO desk.fadm_case (queue, address, thread_id, subject) VALUES ('support', adr, 'thr-ad37x' || i::text || '-' || sfx, 'AD37 many ' || i::text) RETURNING ref INTO w;
    PERFORM desk.fadm_case_bind(w, t1, 'verified_domain', NULL, NULL, '{}'::jsonb);
    PERFORM desk.case_correction_propose(a1, w, t3, rs);
  END LOOP;
  INSERT INTO desk.fadm_case (queue, address, thread_id, subject) VALUES ('support', adr, 'thr-ad37y-' || sfx, 'AD37 many 4') RETURNING ref INTO w;
  PERFORM desk.fadm_case_bind(w, t1, 'verified_domain', NULL, NULL, '{}'::jsonb);
  SELECT * INTO r FROM desk.case_correction_propose(a1, w, t3, rs); PERFORM pg_temp.ad37_ok(r.outcome = 'too_many_open', 'at most 3 open corrections per person');
  -- expiry
  wid := (SELECT id FROM desk.fadm_case WHERE ref = w);
  SET LOCAL ROLE desk_proof_owner;
  INSERT INTO desk.fadm_binding_correction (case_id, from_tenant, to_tenant, reason, payload_hash, proposer, proposed_at, expires_at)
    VALUES (wid, t1, t2, rs, desk.correction_payload_hash(w, t1, t2, rs), a2, now() - interval '25 hours', now() - interval '1 hour') RETURNING id INTO pid2;
  RESET ROLE;
  SELECT * INTO r FROM desk.case_correction_decide(a1, pid2, true, 'ffffffffffff'); PERFORM pg_temp.ad37_ok(r.outcome = 'expired', 'a late confirmation answers expired: ' || COALESCE(r.outcome, '-'));
  PERFORM pg_temp.ad37_ok((SELECT status FROM desk.fadm_binding_correction WHERE id = pid2) = 'expired' AND desk.case_correction_sweep() >= 0, 'the proposal is expired and the sweep answers a count');
  -- guard: nothing but the end state changes, nothing is deleted
  BEGIN UPDATE desk.fadm_binding_correction SET reason = 'HACKED reason that is long enough' WHERE id = pid; PERFORM pg_temp.ad37_ok(false, 'a decided correction never changes'); EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN DELETE FROM desk.fadm_binding_correction WHERE id = pid; PERFORM pg_temp.ad37_ok(false, 'a correction can not be deleted'); EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN UPDATE desk.fadm_case_binding SET tenant_id = t3 WHERE case_id = cid; PERFORM pg_temp.ad37_ok(false, 'the original binding stays frozen'); EXCEPTION WHEN OTHERS THEN NULL; END;
  PERFORM pg_temp.ad37_ok(NOT has_function_privilege('desk_app', 'desk.consent_cleanup(uuid)', 'EXECUTE') OR NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app'), 'the app role can not run the consent clean-up itself');
  -- the ledger: closed keys, never the reason
  PERFORM pg_temp.ad37_ok(EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'casecorr.proposed') AND EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'casecorr.confirmed') AND EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'casecorr.denied') AND EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'casecorr.withdrawn') AND EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'casecorr.refused'), 'every step wrote its ledger line');
  PERFORM pg_temp.ad37_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l, jsonb_object_keys(l.detail) k WHERE l.kind LIKE 'casecorr.%' AND k NOT IN ('proposal', 'case', 'from', 'to', 'hash', 'cancelled', 'revoked', 'step', 'why')), 'casecorr ledger lines carry only the closed keys');
  PERFORM pg_temp.ad37_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind LIKE 'casecorr.%' AND l.detail::text LIKE '%signed contract%'), 'the reason text never reaches the ledger');
  PERFORM pg_temp.ad37_ok(desk.fadm_ledger_verify(), 'the ledger chain still verifies');
  RAISE EXCEPTION 'AD37 selftest passed, rolling back' USING ERRCODE = 'P0AZ4';
EXCEPTION WHEN SQLSTATE 'P0AZ4' THEN RAISE NOTICE 'AD37 selftest: ALL RULES PASSED (rows rolled back)';
END $$;
