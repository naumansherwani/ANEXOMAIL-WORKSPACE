-- AD39 (phase 1m B13 step T6, A CONSENT IS BOUND TO THE SAME CASE AND THE SAME COMPANY, cross-tenant isolation selftest), 29 Nov 2026 PKT. It carries AD38, AD37 and AD30 / AD20 forward: AD30 refuses a consent request for an unbound case, but the consent row itself never remembered WHICH company it was asked for. If the company of the case changed (T5 correction) or a caller passed another company to the Control Plane, nothing in the database could notice. AD39 freezes the company in an append-only snapshot at request time, makes the open refuse when the case or company no longer matches, and gives the Control Plane push ONE door that reads the company from the database only.
-- ======================================================================================================================================================================================================
-- AD39 = AD38 (and AD37, AD30, AD20) CARRIED FORWARD. AD20 fadm_consent stays untouched (its facts are frozen by its own trigger). fadm_consent_request and fadm_consent_open are replaced IN PLACE (same signatures; the Rust doors keep working).
-- HOW AD39 ADVANCES IT:
--   1) SNAPSHOT (Google Access Approval anatomy: a request names its resource scope + expiry): desk.fadm_consent_tenant stores consent -> case -> company at request time in the SAME transaction; append-only, forced RLS, REVOKE PUBLIC, guard trigger.
--   2) OPEN IS FAIL-CLOSED ON FOUR FACTS: approved + window live (AD20), the consent case = the snapshot case, the snapshot company = the EFFECTIVE company now (AD37). No snapshot (a row from before AD39 that could not be backfilled) = refused. The refusal writes a ledger line with a closed reason word (no_snapshot, case_mismatch, moved).
--   3) PUSH ARGUMENTS COME FROM THE DATABASE (cross-tenant test pattern: a spoofed tenant id must not change scope): consent_push_args(actor, consent) returns case ref, scope, reason and the company; the caller passes only the consent id; a requested consent whose company is no longer effective returns nothing.
--   4) BACKFILL IS BITEMPORAL: consents that exist now get the company their case had AT REQUEST TIME (AD37 case_tenant_as_of), not today's; one the history cannot answer stays without a snapshot, so its open stays closed.
--   5) STRUCTURAL ISOLATION: a composite foreign key (consent id, case id) -> fadm_consent makes a snapshot of another case impossible in the database itself, not only in a function.
--   6) CONSISTENT OPEN: the consent row is read FOR SHARE, so a concurrent revoke or cleanup waits for the open to finish and the open sees one consistent consent.
--   7) SELF-AUDIT: desk.consent_isolation_audit() counts violations of every invariant from the real rows (zero is data); read-only, counts only, for the CHECK and for any health page.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 append-only table, forced RLS, SECURITY DEFINER with pinned search_path, closed reason words, hash-chained ledger lines, selftest that rolls back (P0BB3 fail / P0BB4 pass).
-- SCHEMA-FIRST: read before writing: AD20 (fadm_consent facts frozen by guard, fadm_consent_request / decide / revoke / open / sweep, status flow requested -> approved -> revoked | expired), AD25 (cp.consent_inbox: org id validated in cp.consent_push, cp_lookup can push but never decide), AD30 (fadm_case_binding frozen, fadm_consent_request refuses an unbound case), AD37 (fadm_case_tenant = effective company, consent_cleanup closes consents of the wrong company).
-- ADVANCE-RESEARCH: [1m] B13 T6 (29 Nov 2026 web search; docs/claude/anexomail-command-center/admin-desk/D6-B13-T6-CONSENT-TENANT-BOUND-RESEARCH-LIST-29NOV.md): (1) cross-tenant data-leak test patterns (spoofed tenant ids, FORCE RLS, BYPASSRLS roles, missing WITH CHECK, definer functions tested directly); (2) Google Access Approval anatomy of a request (resource scope + justification + expiry; expired at the expiry time).
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/TENANT-IDENTITY-CONSENT-DECISION-24NOV.md (read in full, line by line; points used: 5 consent bound to case_id + tenant_id + scope + expiry, every data-access operation re-verifies tenant match, fail closed, no cross-tenant fallback; T6 = its item 10 isolation tests).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD39-check.sql
-- WHICH OF THE 12 T0 ISOLATION ITEMS THIS SELFTEST PROVES: 1 (push args = the consent's own company), 2 (a binding cannot be moved: frozen trigger), 3 (a grant for case X never opens case Y), 11 (a revoke closes the open), 12 (every refusal and open has a ledger line, chain verifies), plus the new moved / no_snapshot refusals. Already proved by earlier selftests: 4 AD25, 5 AD31, 6 AD26, 7 AD32, 8 AD26 + AD37 as-of, 9 AD34 + AD36 + AD37, 10 Rust consent_cp tests (Control Plane down = fail closed).
-- HONEST LIMITS: the Control Plane inbox (awam database) still validates the org id itself (AD25); AD39 makes sure the Desk never sends a company other than the frozen one. Wiring consent_cp.rs to this door is Z4b-3.

-- 0) PREFLIGHT ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DO $pf$ DECLARE miss text[] := ARRAY[]::text[];
BEGIN
  IF to_regclass('desk.fadm_consent') IS NULL THEN miss := array_append(miss, 'AD20 desk.fadm_consent'::text); END IF;
  IF to_regclass('desk.fadm_case_binding') IS NULL THEN miss := array_append(miss, 'AD30 desk.fadm_case_binding'::text); END IF;
  IF to_regclass('desk.fadm_binding_correction') IS NULL THEN miss := array_append(miss, 'AD37 desk.fadm_binding_correction'::text); END IF;
  IF to_regprocedure('desk.fadm_case_tenant(text)') IS NULL THEN miss := array_append(miss, 'AD30/AD37 desk.fadm_case_tenant'::text); END IF;
  IF to_regprocedure('desk.fadm_consent_open(uuid,uuid)') IS NULL THEN miss := array_append(miss, 'AD20 desk.fadm_consent_open'::text); END IF;
  IF to_regprocedure('desk.case_company_states(uuid,text[])') IS NULL THEN miss := array_append(miss, 'AD38 desk.case_company_states'::text); END IF;
  IF cardinality(miss) > 0 THEN RAISE EXCEPTION 'AD39 needs AD01..AD38 first, missing: %', array_to_string(miss, ', ') USING ERRCODE = 'P0BB0'; END IF;
END $pf$;

-- A) ledger kinds ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('consent.refused_company', 'high', 'B13 T6: an open was refused because the consent case or company no longer matches what was asked for (closed reason word: no_snapshot, case_mismatch, moved); ids only, no case content')
ON CONFLICT (kind) DO NOTHING;

-- B) the snapshot (append-only) ----------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE UNIQUE INDEX IF NOT EXISTS fadm_consent_id_case ON desk.fadm_consent (id, case_id);      -- target of the composite foreign key below
CREATE TABLE IF NOT EXISTS desk.fadm_consent_tenant (
  consent_id uuid PRIMARY KEY,
  case_id    uuid NOT NULL REFERENCES desk.fadm_case(id),
  FOREIGN KEY (consent_id, case_id) REFERENCES desk.fadm_consent (id, case_id),      -- composite FK (tenant-isolation pattern): a snapshot can NEVER name another case than its consent, the database refuses it
  tenant_id  uuid NOT NULL CHECK (tenant_id <> '00000000-0000-0000-0000-000000000000'),
  bound_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS fadm_consent_tenant_case ON desk.fadm_consent_tenant (case_id, tenant_id);
COMMENT ON TABLE desk.fadm_consent_tenant IS 'AD39: the case and the company a consent was asked for, frozen at request time (append-only). Open and push compare against it.';
CREATE OR REPLACE FUNCTION desk.fadm_consent_tenant_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
BEGIN RAISE EXCEPTION 'desk.fadm_consent_tenant is append-only (% refused)', TG_OP USING ERRCODE = 'insufficient_privilege'; END $f$;
DROP TRIGGER IF EXISTS fadm_consent_tenant_guard ON desk.fadm_consent_tenant;
CREATE TRIGGER fadm_consent_tenant_guard BEFORE UPDATE OR DELETE ON desk.fadm_consent_tenant FOR EACH ROW EXECUTE FUNCTION desk.fadm_consent_tenant_guard();
DROP TRIGGER IF EXISTS fadm_consent_tenant_guard_t ON desk.fadm_consent_tenant;
CREATE TRIGGER fadm_consent_tenant_guard_t BEFORE TRUNCATE ON desk.fadm_consent_tenant FOR EACH STATEMENT EXECUTE FUNCTION desk.fadm_consent_tenant_guard();
ALTER TABLE desk.fadm_consent_tenant ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_consent_tenant FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_consent_tenant FROM PUBLIC;
DO $$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN REVOKE ALL ON desk.fadm_consent_tenant FROM desk_app; END IF; END $$;

-- C) backfill (BITEMPORAL, AD37 case_tenant_as_of): a consent that exists now gets the company its case had AT THE MOMENT IT WAS ASKED, never today's company (a later correction must not rewrite what was asked) ------------------------------------------------------------------------------------
INSERT INTO desk.fadm_consent_tenant (consent_id, case_id, tenant_id)
  SELECT k.id, k.case_id, desk.case_tenant_as_of(c.ref, k.requested_at) FROM desk.fadm_consent k JOIN desk.fadm_case c ON c.id = k.case_id
  WHERE desk.case_tenant_as_of(c.ref, k.requested_at) IS NOT NULL AND NOT EXISTS (SELECT 1 FROM desk.fadm_consent_tenant s WHERE s.consent_id = k.id);

-- D) the request now writes the snapshot (replaced in place, AD30 body + one INSERT) ----------------------------------------------------------------------------------------------------------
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
  INSERT INTO desk.fadm_consent_tenant (consent_id, case_id, tenant_id) VALUES (id, c.id, t);     -- same transaction: a consent without its company can not exist
  PERFORM desk.fadm_audit(p_actor, 'consent.requested', jsonb_build_object('consent', id, 'case', c.ref, 'scope', p_scope));
  RETURN id;
END $f$;

-- E) the open is fail-closed on the case and the company (replaced in place, AD20 body + the snapshot check) ------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_consent_open(p_actor uuid, p_consent uuid) RETURNS TABLE (case_id uuid, scope text, seconds_left integer) LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE r desk.fadm_consent; s desk.fadm_consent_tenant; cref text; w text;
BEGIN
  PERFORM desk.fadm_consent_sweep();
  SELECT * INTO r FROM desk.fadm_consent WHERE id = p_consent FOR SHARE;      -- one consistent consent while the open decides
  IF NOT FOUND OR r.requested_by <> p_actor OR r.status <> 'approved' OR NOT (now() <@ r.access_window)
     OR NOT EXISTS (SELECT 1 FROM desk.fadm_owner o WHERE o.id = p_actor AND o.status = 'active') THEN
    PERFORM desk.fadm_audit(p_actor, 'consent.refused', jsonb_build_object('consent', p_consent));
    RETURN;
  END IF;
  SELECT * INTO s FROM desk.fadm_consent_tenant WHERE consent_id = r.id;
  SELECT ref INTO cref FROM desk.fadm_case WHERE id = r.case_id;
  w := CASE WHEN s.consent_id IS NULL THEN 'no_snapshot' WHEN s.case_id <> r.case_id THEN 'case_mismatch' WHEN desk.fadm_case_tenant(cref) IS DISTINCT FROM s.tenant_id THEN 'moved' ELSE NULL END;
  IF w IS NOT NULL THEN
    PERFORM desk.fadm_audit(p_actor, 'consent.refused_company', jsonb_build_object('consent', r.id, 'why', w));
    RETURN;
  END IF;
  PERFORM desk.fadm_audit(p_actor, 'consent.opened', jsonb_build_object('consent', r.id, 'scope', r.scope));   -- the line is written BEFORE anything is returned
  RETURN QUERY SELECT r.case_id, r.scope, greatest(0, floor(extract(epoch FROM upper(r.access_window) - now()))::integer);
END $f$;

-- F) the push arguments come from the database only ------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_consent_push_args(p_actor uuid, p_consent uuid) RETURNS TABLE (case_ref text, tenant_id uuid, scope text, reason text) LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
  SELECT c.ref, s.tenant_id, k.scope, k.reason
  FROM desk.fadm_consent k JOIN desk.fadm_consent_tenant s ON s.consent_id = k.id JOIN desk.fadm_case c ON c.id = k.case_id
  WHERE k.id = p_consent AND k.requested_by = p_actor AND k.status = 'requested' AND s.case_id = k.case_id
    AND desk.fadm_case_tenant(c.ref) IS NOT DISTINCT FROM s.tenant_id
    AND EXISTS (SELECT 1 FROM desk.fadm_owner o WHERE o.id = p_actor AND o.status = 'active')
$f$;
COMMENT ON FUNCTION desk.fadm_consent_push_args(uuid, uuid) IS 'AD39: what the Desk sends to the Control Plane for a requested consent. The caller passes only the consent id; the company is the frozen snapshot and must still be the effective company, else nothing is returned.';

-- F2) self-audit: every invariant counted from the real rows (read-only, counts only, no ids) ------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.consent_isolation_audit() RETURNS TABLE (rule text, violations bigint) LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
  SELECT 'consent without a snapshot while its case company is readable', count(*) FROM desk.fadm_consent k JOIN desk.fadm_case c ON c.id = k.case_id
    WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_consent_tenant s WHERE s.consent_id = k.id) AND desk.case_tenant_as_of(c.ref, k.requested_at) IS NOT NULL
  UNION ALL SELECT 'snapshot names another case than its consent', count(*) FROM desk.fadm_consent_tenant s JOIN desk.fadm_consent k ON k.id = s.consent_id WHERE s.case_id <> k.case_id
  UNION ALL SELECT 'approved live consent whose company moved (it can not open)', count(*) FROM desk.fadm_consent k JOIN desk.fadm_consent_tenant s ON s.consent_id = k.id JOIN desk.fadm_case c ON c.id = k.case_id
    WHERE k.status = 'approved' AND now() <@ k.access_window AND desk.fadm_case_tenant(c.ref) IS DISTINCT FROM s.tenant_id
$f$;
COMMENT ON FUNCTION desk.consent_isolation_audit() IS 'AD39: counts of violated isolation invariants (read-only, counts only). Zero is the healthy value.';

-- G) grants ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
REVOKE ALL ON FUNCTION desk.fadm_consent_tenant_guard(), desk.fadm_consent_push_args(uuid, uuid), desk.consent_isolation_audit() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  REVOKE EXECUTE ON FUNCTION desk.fadm_consent_tenant_guard() FROM desk_app;
  GRANT EXECUTE ON FUNCTION desk.fadm_consent_push_args(uuid, uuid), desk.consent_isolation_audit() TO desk_app;
END IF; END $g$;

-- SELFTEST (rolls back; success is the exception P0BB4) ----------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad39_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD39 selftest: %', msg USING ERRCODE = 'P0BB3'; END IF; END $f$;
DO $$
DECLARE sfx text := substr(md5(random()::text), 1, 8); adr text; a1 uuid; a2 uuid; unit uuid := desk.fadm_unit_id('department', 'desk'); t1 uuid := gen_random_uuid(); t2 uuid := gen_random_uuid();
  cA text; cB text; cAid uuid; cBid uuid; kA uuid; kB uuid; kC uuid; n integer; pa record; opened integer; rs text := 'AD39 selftest: the case belongs to another company, signed contract.';
BEGIN
  SELECT local_part INTO adr FROM desk.fadm_address LIMIT 1;
  PERFORM pg_temp.ad39_ok(adr IS NOT NULL, 'a mailbox address exists to hang test cases on');
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a39a-' || sfx || '@selftest.invalid', 'AD39 A', 'agent', NULL, true, 'UTC') RETURNING id INTO a1;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a39b-' || sfx || '@selftest.invalid', 'AD39 B', 'agent', NULL, true, 'UTC') RETURNING id INTO a2;
  INSERT INTO desk.fadm_case (queue, address, thread_id, subject) VALUES ('support', adr, 'thr-ad39a-' || sfx, 'AD39 case A') RETURNING ref INTO cA;
  INSERT INTO desk.fadm_case (queue, address, thread_id, subject) VALUES ('support', adr, 'thr-ad39b-' || sfx, 'AD39 case B') RETURNING ref INTO cB;
  cAid := (SELECT id FROM desk.fadm_case WHERE ref = cA); cBid := (SELECT id FROM desk.fadm_case WHERE ref = cB);
  PERFORM pg_temp.ad39_ok(desk.fadm_case_bind(cA, t1, 'verified_domain', NULL, NULL, '{}'::jsonb) AND desk.fadm_case_bind(cB, t2, 'verified_domain', NULL, NULL, '{}'::jsonb), 'case A is bound to company 1, case B to company 2');
  -- the snapshot is written with the request (item 1)
  kA := desk.fadm_consent_request(a1, cA, 'metadata', 'AD39 selftest request for case A, long enough');
  kB := desk.fadm_consent_request(a2, cB, 'metadata', 'AD39 selftest request for case B, long enough');
  PERFORM pg_temp.ad39_ok((SELECT tenant_id FROM desk.fadm_consent_tenant WHERE consent_id = kA) = t1 AND (SELECT case_id FROM desk.fadm_consent_tenant WHERE consent_id = kA) = cAid, 'the snapshot of consent A holds case A and company 1');
  PERFORM pg_temp.ad39_ok((SELECT tenant_id FROM desk.fadm_consent_tenant WHERE consent_id = kB) = t2, 'the snapshot of consent B holds company 2, never company 1');
  SELECT * INTO pa FROM desk.fadm_consent_push_args(a1, kA);
  PERFORM pg_temp.ad39_ok(pa.tenant_id = t1 AND pa.case_ref = cA AND pa.scope = 'metadata', 'push arguments of consent A name company 1 and case A');
  PERFORM pg_temp.ad39_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_consent_push_args(a2, kA)), 'another person gets no push arguments of consent A');
  PERFORM pg_temp.ad39_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_consent_push_args(a1, gen_random_uuid())), 'an unknown consent id returns nothing');
  PERFORM pg_temp.ad39_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_consent_push_args(a1, kB)), 'push arguments of consent B are not given to the person who asked for A (no cross-person leak)');
  -- structural: a snapshot naming another case than its consent is refused by the database itself (composite foreign key)
  INSERT INTO desk.fadm_consent (case_id, requested_by, scope, reason) VALUES (cBid, a2, 'headers', 'AD39 selftest consent row for the foreign-key proof') RETURNING id INTO kC;
  BEGIN INSERT INTO desk.fadm_consent_tenant (consent_id, case_id, tenant_id) VALUES (kC, cAid, t1); RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0BB1';
  EXCEPTION WHEN foreign_key_violation THEN NULL; END;
  PERFORM pg_temp.ad39_ok((SELECT violations FROM desk.consent_isolation_audit() WHERE rule LIKE 'snapshot names another case%') = 0, 'the self-audit finds no snapshot of another case');
  -- the snapshot is append-only
  BEGIN UPDATE desk.fadm_consent_tenant SET tenant_id = t2 WHERE consent_id = kA; RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0BB1'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN DELETE FROM desk.fadm_consent_tenant WHERE consent_id = kA; RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0BB1'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  -- item 2: a binding can not be moved
  BEGIN UPDATE desk.fadm_case_binding SET tenant_id = t2 WHERE case_id = cAid; RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0BB1'; EXCEPTION WHEN insufficient_privilege OR check_violation OR raise_exception THEN
    IF SQLSTATE = 'P0BB1' THEN RAISE EXCEPTION 'AD39 selftest: the binding was moved' USING ERRCODE = 'P0BB3'; END IF; END;
  -- the approved consent opens only its own case (item 3)
  PERFORM desk.fadm_consent_decide(kA, 'approved', 'ad39-ref-' || sfx, 'ad39-approver');
  PERFORM desk.fadm_consent_decide(kB, 'approved', 'ad39-refb-' || sfx, 'ad39-approver');
  SELECT count(*) INTO opened FROM desk.fadm_consent_open(a1, kA) o WHERE o.case_id = cAid;
  PERFORM pg_temp.ad39_ok(opened = 1, 'consent A opens case A');
  PERFORM pg_temp.ad39_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_consent_open(a1, kB)), 'the grant of person B never opens for person A');
  PERFORM pg_temp.ad39_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_consent_open(a1, kA) o WHERE o.case_id = cBid), 'consent A never opens case B');
  PERFORM pg_temp.ad39_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_consent_push_args(a1, kA)), 'an approved consent is not pushed again');
  -- moved: the effective company changes without the cleanup (made through the owner role, as no door can) -> the open is refused
  SET LOCAL ROLE desk_proof_owner;
  INSERT INTO desk.fadm_binding_correction (case_id, from_tenant, to_tenant, reason, payload_hash, proposer, status, decided_by, decided_at, consents_cancelled, consents_revoked, proposed_at, expires_at)
    VALUES (cAid, t1, t2, rs, desk.correction_payload_hash(cA, t1, t2, rs), a1, 'confirmed', a2, now(), 0, 0, now() - interval '1 hour', now() + interval '23 hours');
  RESET ROLE;
  PERFORM pg_temp.ad39_ok(desk.fadm_case_tenant(cA) = t2, 'the effective company of case A is now company 2');
  PERFORM pg_temp.ad39_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_consent_open(a1, kA)), 'consent A no longer opens: its company moved');
  PERFORM pg_temp.ad39_ok((SELECT violations FROM desk.consent_isolation_audit() WHERE rule LIKE 'approved live consent whose company moved%') >= 1, 'the self-audit counts the live consent whose company moved');
  PERFORM pg_temp.ad39_ok(EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind = 'consent.refused_company' AND l.detail->>'why' = 'moved' AND l.detail->>'consent' = kA::text), 'the moved refusal has a ledger line with a closed word');
  -- no snapshot = closed (a consent row that skipped the request door)
  SET LOCAL ROLE desk_proof_owner; RESET ROLE;
  PERFORM desk.fadm_consent_decide(kC, 'approved', 'ad39-refc-' || sfx, 'ad39-approver');
  PERFORM pg_temp.ad39_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_consent_open(a2, kC)), 'a consent without a snapshot never opens');
  PERFORM pg_temp.ad39_ok(EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind = 'consent.refused_company' AND l.detail->>'why' = 'no_snapshot'), 'the no-snapshot refusal has a ledger line');
  -- item 11: a revoke closes the open
  PERFORM desk.fadm_consent_revoke(kB, 'ad39-revoker-' || sfx);
  PERFORM pg_temp.ad39_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_consent_open(a2, kB)), 'a revoked consent never opens');
  -- no company id or person text in the new ledger lines (item 12)
  PERFORM pg_temp.ad39_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind = 'consent.refused_company' AND (l.detail::text LIKE '%' || t1::text || '%' OR l.detail::text LIKE '%' || t2::text || '%' OR l.detail::text LIKE '%signed contract%')), 'the refusal lines hold no company id and no text');
  PERFORM pg_temp.ad39_ok(desk.fadm_ledger_verify(), 'the ledger chain still verifies');
  RAISE EXCEPTION 'AD39 selftest passed, rolling back' USING ERRCODE = 'P0BB4';
EXCEPTION WHEN SQLSTATE 'P0BB4' THEN RAISE NOTICE 'AD39 selftest: ALL RULES PASSED (rows rolled back)';
END $$;
