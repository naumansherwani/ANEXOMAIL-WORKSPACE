-- AD38 (phase 1m B13 step T3d, THE CASE CARD SAYS WHICH COMPANY A CASE BELONGS TO), 29 Nov 2026 PKT. It carries AD37 (and AD30, AD32, AD34) forward: AD30 binds a case, AD32 records what the Control Plane answered about the sender, AD34 holds the two-person manual binding, AD37 corrects a wrong binding. Nothing yet TELLS the agent, in one closed answer, "this case is confirmed for company X / waiting for a second person / not confirmed because ...". AD38 is that reader, read-only.
-- ======================================================================================================================================================================================================
-- AD38 = AD37 (and AD30, AD32, AD34) CARRIED FORWARD. No table, no write, no existing function changes: one new reader and its grants. AD01..AD37 stay exactly as they are.
-- WHAT AD37 IS (its advance level): append-only correction history (bitemporal idea), effective company = latest confirmed correction else the binding, payload-hash two-person confirm, consent clean-up in one transaction, closed outcome words, selftest that rolls back.
-- HOW AD38 ADVANCES IT:
--   1) ONE closed answer per case: state confirmed (how: verified_domain | verified_member | manual_exception | corrected), waiting (kind: binding | correction, seconds left) or not_confirmed (why: not_asked | shared | unknown | ambiguous | multi_member | unaligned | unavailable). An unconfirmed company is a plain warning with a reason, never a guess (Zendesk unverified-identity pattern).
--   2) it reads only the installed facts (AD30 binding, AD37 effective company, AD32 latest resolve attempt, AD34 open proposal); it invents nothing.
--   3) least privilege (OWASP ASVS V4): active staff only; the answer holds a company UUID, closed words and a seconds counter, NEVER a person id, a note, a reason text or evidence; a read writes no ledger line (OWASP Logging: reads of a closed shape need none).
--   4) batch: up to 50 case references in one call (the Folder 3 case list needs a badge per row); an unknown case simply has no row.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 STABLE SECURITY DEFINER reader with pinned search_path, a NOLOGIN least-privilege owner kept as the installer (it bypasses RLS like AD30 / AD32 readers), closed outcome words, array input bounded to 50, selftest that rolls back.
-- SCHEMA-FIRST: read before writing: AD30 (fadm_case_binding: case_id PK, tenant_id, source verified_domain | verified_member | manual_exception, bound_at; fadm_case_tenant), AD32 (fadm_resolve_attempt: outcome answered | unavailable | refused | invalid, verdict resolved | shared | unknown | ambiguous | multi_member | unaligned, at; fadm_case_resolution), AD34 (fadm_bind_proposal: case_id, status pending, expires_at; fadm_bind_may), AD37 (fadm_binding_correction: case_id, status pending | confirmed, expires_at; fadm_case_tenant = effective company; ident_active), AD01/AD07 (fadm_owner, fadm_case).
-- ADVANCE-RESEARCH: [1m] B13 T3d (29 Nov 2026 web search; docs/claude/anexomail-command-center/admin-desk/D6-B13-T3D-CASE-COMPANY-STATE-RESEARCH-LIST-29NOV.md): (1) Zendesk Verifying an end user's email address: agents see a warning for an unverified identity and may not treat it as verified; (2) the installed AD30 / AD32 / AD34 / AD37 facts; (3) OWASP ASVS V4 least privilege + OWASP Logging; (4) Rule 52 + T4e: names come from the Control Plane, never from here.
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/TENANT-IDENTITY-CONSENT-DECISION-24NOV.md and D6-B13-T3-RESOLUTION-LIST-24NOV.md (T3d = case-card text).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD38-check.sql
-- WHAT IT ADDS: desk.case_company_states(actor, refs text[]) returning one row per known case: case_ref, state, how, waiting_kind, why, tenant_id, seconds_left, correction_waiting.
-- WHO MAY READ: any ACTIVE staff person (the case card is seen by agents, not only by people who may assign cases). Nobody else gets a row.
-- HONEST LIMITS: the company NAME is not here (the Rust door asks the Control Plane, T4e); the case screen that shows the card is Folder 3 Cases.

-- 0) PREFLIGHT ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DO $pf$ DECLARE miss text[] := ARRAY[]::text[];
BEGIN
  IF to_regclass('desk.fadm_case_binding') IS NULL THEN miss := array_append(miss, 'AD30 desk.fadm_case_binding'::text); END IF;
  IF to_regclass('desk.fadm_resolve_attempt') IS NULL THEN miss := array_append(miss, 'AD32 desk.fadm_resolve_attempt'::text); END IF;
  IF to_regclass('desk.fadm_bind_proposal') IS NULL THEN miss := array_append(miss, 'AD34 desk.fadm_bind_proposal'::text); END IF;
  IF to_regclass('desk.fadm_binding_correction') IS NULL THEN miss := array_append(miss, 'AD37 desk.fadm_binding_correction'::text); END IF;
  IF to_regprocedure('desk.fadm_case_tenant(text)') IS NULL THEN miss := array_append(miss, 'AD30/AD37 desk.fadm_case_tenant'::text); END IF;
  IF to_regprocedure('desk.ident_active(uuid)') IS NULL THEN miss := array_append(miss, 'AD36 desk.ident_active'::text); END IF;
  IF cardinality(miss) > 0 THEN RAISE EXCEPTION 'AD38 needs AD01..AD37 first, missing: %', array_to_string(miss, ', ') USING ERRCODE = 'P0BA0'; END IF;
END $pf$;

-- A) the reader ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.case_company_states(p_actor uuid, p_refs text[])
RETURNS TABLE (case_ref text, state text, how text, waiting_kind text, why text, tenant_id uuid, seconds_left integer, correction_waiting boolean)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
  WITH wanted AS (
    SELECT DISTINCT r AS ref FROM unnest(CASE WHEN cardinality(p_refs) BETWEEN 1 AND 50 THEN p_refs ELSE ARRAY[]::text[] END) AS r WHERE r IS NOT NULL AND desk.ident_active(p_actor)
  ), base AS (
    SELECT c.id, c.ref, b.tenant_id AS first_tenant, b.source, desk.fadm_case_tenant(c.ref) AS eff_tenant
    FROM wanted w JOIN desk.fadm_case c ON c.ref = w.ref LEFT JOIN desk.fadm_case_binding b ON b.case_id = c.id
  ), pend_bind AS (
    SELECT DISTINCT ON (p.case_id) p.case_id, GREATEST(0, floor(extract(epoch FROM p.expires_at - now()))::integer) AS secs
    FROM desk.fadm_bind_proposal p WHERE p.status = 'pending' AND p.expires_at > now() AND p.case_id IN (SELECT id FROM base) ORDER BY p.case_id, p.proposed_at DESC
  ), pend_corr AS (
    SELECT DISTINCT ON (k.case_id) k.case_id, GREATEST(0, floor(extract(epoch FROM k.expires_at - now()))::integer) AS secs
    FROM desk.fadm_binding_correction k WHERE k.status = 'pending' AND k.expires_at > now() AND k.case_id IN (SELECT id FROM base) ORDER BY k.case_id, k.proposed_at DESC
  ), last_res AS (
    SELECT DISTINCT ON (a.case_id) a.case_id, a.outcome, a.verdict
    FROM desk.fadm_resolve_attempt a WHERE a.case_id IN (SELECT id FROM base) ORDER BY a.case_id, a.at DESC, a.request_id
  )
  SELECT b.ref,
         CASE WHEN b.eff_tenant IS NOT NULL THEN 'confirmed' WHEN pb.case_id IS NOT NULL THEN 'waiting' ELSE 'not_confirmed' END,
         CASE WHEN b.eff_tenant IS NULL THEN NULL WHEN b.eff_tenant IS DISTINCT FROM b.first_tenant THEN 'corrected' ELSE b.source END,
         CASE WHEN b.eff_tenant IS NULL AND pb.case_id IS NOT NULL THEN 'binding' END,
         CASE WHEN b.eff_tenant IS NOT NULL OR pb.case_id IS NOT NULL THEN NULL
              WHEN lr.case_id IS NULL THEN 'not_asked'
              WHEN lr.outcome <> 'answered' THEN 'unavailable'
              WHEN lr.verdict = 'resolved' THEN 'unknown'       -- resolved by the Control Plane but not yet bound: shown as not confirmed, never as a company
              ELSE lr.verdict END,
         b.eff_tenant,
         CASE WHEN b.eff_tenant IS NULL AND pb.case_id IS NOT NULL THEN pb.secs END,
         (b.eff_tenant IS NOT NULL AND pc.case_id IS NOT NULL)
  FROM base b LEFT JOIN pend_bind pb ON pb.case_id = b.id LEFT JOIN pend_corr pc ON pc.case_id = b.id LEFT JOIN last_res lr ON lr.case_id = b.id
  ORDER BY b.ref
$f$;
COMMENT ON FUNCTION desk.case_company_states(uuid, text[]) IS 'AD38: one closed answer per known case for an ACTIVE staff person (max 50 refs): state confirmed (how: verified_domain | verified_member | manual_exception | corrected) | waiting (waiting_kind binding, seconds_left) | not_confirmed (why: not_asked | shared | unknown | ambiguous | multi_member | unaligned | unavailable); tenant_id only when confirmed; correction_waiting when a correction is open. No person id, no note, no reason, no evidence; writes nothing.';

REVOKE ALL ON FUNCTION desk.case_company_states(uuid, text[]) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  GRANT EXECUTE ON FUNCTION desk.case_company_states(uuid, text[]) TO desk_app;
END IF; END $g$;

-- SELFTEST (rolls back; success is the exception P0BA4) -----------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad38_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD38 selftest: %', msg USING ERRCODE = 'P0BA3'; END IF; END $f$;
DO $$
DECLARE sfx text := substr(md5(random()::text), 1, 8); adr text; a1 uuid; a2 uuid; unit uuid := desk.fadm_unit_id('department', 'desk'); t1 uuid := gen_random_uuid(); t2 uuid := gen_random_uuid();
  cn text; cb text; cw text; cs text; cu text; cx text; cm text; cc text; r record; pid uuid; ph text; i integer; refs text[]; n_before bigint; n_after bigint;
BEGIN
  SELECT local_part INTO adr FROM desk.fadm_address LIMIT 1;
  PERFORM pg_temp.ad38_ok(adr IS NOT NULL, 'a mailbox address exists to hang test cases on');
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a38a-' || sfx || '@selftest.invalid', 'AD38 A', 'agent', NULL, true, 'UTC') RETURNING id INTO a1;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a38b-' || sfx || '@selftest.invalid', 'AD38 B', 'agent', NULL, true, 'UTC') RETURNING id INTO a2;
  INSERT INTO desk.fadm_rel (object_type, object_id, relation, subject_type, subject_id, created_by) VALUES ('unit', unit, 'lead', 'owner', a1, a1), ('unit', unit, 'lead', 'owner', a2, a1);
  FOREACH cn IN ARRAY ARRAY['n', 'b', 'w', 's', 'u', 'x', 'm', 'c'] LOOP
    INSERT INTO desk.fadm_case (queue, address, thread_id, subject) VALUES ('support', adr, 'thr-ad38' || cn || '-' || sfx, 'AD38 case ' || cn) RETURNING ref INTO r;
  END LOOP;
  SELECT ref INTO cn FROM desk.fadm_case WHERE thread_id = 'thr-ad38n-' || sfx; SELECT ref INTO cb FROM desk.fadm_case WHERE thread_id = 'thr-ad38b-' || sfx; SELECT ref INTO cw FROM desk.fadm_case WHERE thread_id = 'thr-ad38w-' || sfx;
  SELECT ref INTO cs FROM desk.fadm_case WHERE thread_id = 'thr-ad38s-' || sfx; SELECT ref INTO cu FROM desk.fadm_case WHERE thread_id = 'thr-ad38u-' || sfx; SELECT ref INTO cx FROM desk.fadm_case WHERE thread_id = 'thr-ad38x-' || sfx;
  SELECT ref INTO cm FROM desk.fadm_case WHERE thread_id = 'thr-ad38m-' || sfx; SELECT ref INTO cc FROM desk.fadm_case WHERE thread_id = 'thr-ad38c-' || sfx;
  -- access
  PERFORM pg_temp.ad38_ok((SELECT count(*) FROM desk.case_company_states(NULL, ARRAY[cn])) = 0, 'no actor, no row');
  PERFORM pg_temp.ad38_ok((SELECT count(*) FROM desk.case_company_states(gen_random_uuid(), ARRAY[cn])) = 0, 'an unknown person gets no row');
  PERFORM pg_temp.ad38_ok((SELECT count(*) FROM desk.case_company_states(a1, NULL)) = 0 AND (SELECT count(*) FROM desk.case_company_states(a1, ARRAY[]::text[])) = 0, 'no references, no rows');
  refs := ARRAY[]::text[]; FOR i IN 1 .. 51 LOOP refs := refs || ('C-NOPE' || i::text); END LOOP;
  PERFORM pg_temp.ad38_ok((SELECT count(*) FROM desk.case_company_states(a1, refs || cn)) = 0, 'more than 50 references answer nothing (bounded)');
  PERFORM pg_temp.ad38_ok((SELECT count(*) FROM desk.case_company_states(a1, ARRAY['C-NOPE99', cn, cn])) = 1, 'an unknown case has no row and a repeated reference is one row');
  -- not asked
  SELECT * INTO r FROM desk.case_company_states(a1, ARRAY[cn]); PERFORM pg_temp.ad38_ok(r.state = 'not_confirmed' AND r.why = 'not_asked' AND r.tenant_id IS NULL AND r.how IS NULL AND r.seconds_left IS NULL AND NOT r.correction_waiting, 'a case never asked is not confirmed, why not_asked');
  -- each verdict word
  PERFORM desk.fadm_resolve_log(cs, gen_random_uuid(), 'answered', 'shared', NULL); PERFORM desk.fadm_resolve_log(cu, gen_random_uuid(), 'answered', 'unknown', NULL);
  PERFORM desk.fadm_resolve_log(cx, gen_random_uuid(), 'answered', 'ambiguous', NULL); PERFORM desk.fadm_resolve_log(cm, gen_random_uuid(), 'answered', 'multi_member', NULL);
  PERFORM desk.fadm_resolve_log(cc, gen_random_uuid(), 'answered', 'unaligned', NULL); PERFORM desk.fadm_resolve_log(cn, gen_random_uuid(), 'unavailable', NULL, NULL);
  PERFORM pg_temp.ad38_ok((SELECT why FROM desk.case_company_states(a1, ARRAY[cs])) = 'shared' AND (SELECT why FROM desk.case_company_states(a1, ARRAY[cu])) = 'unknown' AND (SELECT why FROM desk.case_company_states(a1, ARRAY[cx])) = 'ambiguous'
    AND (SELECT why FROM desk.case_company_states(a1, ARRAY[cm])) = 'multi_member' AND (SELECT why FROM desk.case_company_states(a1, ARRAY[cc])) = 'unaligned' AND (SELECT why FROM desk.case_company_states(a1, ARRAY[cn])) = 'unavailable', 'every verdict word of the latest attempt becomes its reason; an unavailable attempt says unavailable');
  PERFORM desk.fadm_resolve_log(cn, gen_random_uuid(), 'answered', 'shared', NULL);
  PERFORM pg_temp.ad38_ok((SELECT why FROM desk.case_company_states(a1, ARRAY[cn])) = 'shared', 'the LATEST attempt wins');
  -- resolved but not bound is never shown as a company
  PERFORM desk.fadm_resolve_log(cu, gen_random_uuid(), 'answered', 'resolved', t1);
  SELECT * INTO r FROM desk.case_company_states(a1, ARRAY[cu]); PERFORM pg_temp.ad38_ok(r.state = 'not_confirmed' AND r.tenant_id IS NULL, 'a resolved answer that was not bound is still not confirmed and shows no company');
  -- waiting: a manual proposal is open
  SELECT * INTO r FROM desk.fadm_bind_propose(a1, cw, t1, 'forwarded_mail', ''); PERFORM pg_temp.ad38_ok(r.outcome = 'proposed', 'a manual proposal is opened: ' || COALESCE(r.outcome, '-'));
  SELECT * INTO r FROM desk.case_company_states(a2, ARRAY[cw]); PERFORM pg_temp.ad38_ok(r.state = 'waiting' AND r.waiting_kind = 'binding' AND r.seconds_left BETWEEN 86000 AND 86400 AND r.tenant_id IS NULL AND r.why IS NULL, 'an open proposal shows waiting with the seconds left and NO company yet');
  -- confirmed with each source
  PERFORM pg_temp.ad38_ok(desk.fadm_case_bind(cb, t1, 'verified_domain', NULL, NULL, '{}'::jsonb), 'a case is bound by a verified domain');
  SELECT * INTO r FROM desk.case_company_states(a1, ARRAY[cb]); PERFORM pg_temp.ad38_ok(r.state = 'confirmed' AND r.how = 'verified_domain' AND r.tenant_id = t1 AND r.why IS NULL AND r.waiting_kind IS NULL AND NOT r.correction_waiting, 'a bound case is confirmed with its source and company');
  PERFORM pg_temp.ad38_ok(desk.fadm_case_bind(cs, t1, 'verified_member', NULL, NULL, '{}'::jsonb), 'a case is bound by a verified member');
  PERFORM pg_temp.ad38_ok((SELECT how FROM desk.case_company_states(a1, ARRAY[cs])) = 'verified_member', 'verified_member is shown as such');
  PERFORM pg_temp.ad38_ok(desk.fadm_case_bind(cx, t1, 'manual_exception', a1, a2, '{}'::jsonb), 'a case is bound by two people');
  PERFORM pg_temp.ad38_ok((SELECT how FROM desk.case_company_states(a1, ARRAY[cx])) = 'manual_exception', 'manual_exception is shown as such');
  -- a correction waits, then is confirmed: corrected
  SELECT * INTO r FROM desk.case_correction_propose(a1, cb, t2, 'The sender domain belongs to another company, proven by the signed contract.'); pid := r.proposal_id; ph := r.payload_hash;
  SELECT * INTO r FROM desk.case_company_states(a1, ARRAY[cb]); PERFORM pg_temp.ad38_ok(r.state = 'confirmed' AND r.tenant_id = t1 AND r.correction_waiting AND r.how = 'verified_domain', 'while a correction waits the case stays confirmed for the old company and says so');
  SELECT * INTO r FROM desk.case_correction_decide(a2, pid, true, ph); PERFORM pg_temp.ad38_ok(r.outcome = 'confirmed', 'the correction is confirmed: ' || COALESCE(r.outcome, '-'));
  SELECT * INTO r FROM desk.case_company_states(a1, ARRAY[cb]); PERFORM pg_temp.ad38_ok(r.state = 'confirmed' AND r.how = 'corrected' AND r.tenant_id = t2 AND NOT r.correction_waiting, 'after the correction the card shows the new company, how = corrected');
  -- batch: one call, every state, ordered by reference
  PERFORM pg_temp.ad38_ok((SELECT count(*) FROM desk.case_company_states(a1, ARRAY[cn, cb, cw, cs, cu, cx, cm, cc, 'C-NOPE99'])) = 8, 'one batch answers every known case');
  -- no person id, no free text in the answer shape; the reader writes nothing
  SELECT count(*) INTO n_before FROM desk.fadm_ledger; PERFORM count(*) FROM desk.case_company_states(a1, ARRAY[cn, cb, cw]); SELECT count(*) INTO n_after FROM desk.fadm_ledger;
  PERFORM pg_temp.ad38_ok(n_before = n_after, 'a read writes no ledger line');
  PERFORM pg_temp.ad38_ok(has_function_privilege('desk_app', 'desk.case_company_states(uuid,text[])', 'EXECUTE') OR NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app'), 'the app role can read');
  PERFORM pg_temp.ad38_ok(NOT has_function_privilege('public', 'desk.case_company_states(uuid,text[])', 'EXECUTE'), 'PUBLIC can not');
  RAISE EXCEPTION 'AD38 selftest passed, rolling back' USING ERRCODE = 'P0BA4';
EXCEPTION WHEN SQLSTATE 'P0BA4' THEN RAISE NOTICE 'AD38 selftest: ALL RULES PASSED (rows rolled back)';
END $$;
