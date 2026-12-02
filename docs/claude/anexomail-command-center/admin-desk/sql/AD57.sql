-- AD57 = AD01..AD56 CARRIED FORWARD (builds on AD10 escalation engine and events, AD53 crossing + ledger words, AD55 intake record, AD56 lease window and TEST- tag, AD01 laws).
-- AD57 (phase BL-29CC1-D5, SIDE: ADMIN DESK, his 2 Dec 2026 19:33 order "yeh bridge ka UI codes real likho"): ONE READ DOOR for the Bridge screen (Executive Command link). It changes no business row; it reads, in plain words and counts, what the Bridge screen shows, and writes ONE hash-chained ledger line per member per 10 minutes (who looked at the link: OWASP logging).
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist D5-2, D5-4..D5-7, D5-9, D5-17):
--   1) fadm_bridge_screen(actor): for any active STAFF member (the same staff test as the escalation list, fadm_runbook_staff) the window state (open / seconds left), the last crossing time, four KPI numbers (open, at risk, breached, median first answer), the escalation cases that came over the link with case number, company, priority, status and answer due time, the last 30 crossings, and the refusals of the last 24 hours grouped by closed reason word.
--   2) TEST- cases made by the bridge principal are LEFT OUT everywhere (AD56 D4-8); the screen never shows a founder note, a key, a signature or a touch: words and counts only.
--   3) AS-OF history (bitemporal read): an optional second argument shows the link as it was at a past moment (up to 90 days back): cases that had arrived by then, their status then, crossings and refusals then. 4) Advisory lock + ledger word bridge.screen: two tabs of one member never write twice. 5) The answer is one JSON document with a version word (v) so the screen can grow by new fields without a rewrite; unknown fields are ignored by the screen (future-proof, his 19:33 order).
-- SCHEMA-FIRST: read before writing: AD10 (fadm_escalation: case_no, company_ref, reason, priority, created_at; fadm_escalation_event kinds created, queued, received, in_review, decided, returned, closed, stuck; fadm_escalation_target_min 15/60/240; fadm_runbook_staff), AD53 (fadm_bridge_crossing, ledger word bridge.refused with detail.why), AD55 (fadm_bridge_intake: case_no, priority, duplicate, at), AD56 (fadm_bridge_on, fadm_bridge_policy lease_until, fadm_bridge_test_case).
-- ADVANCE-RESEARCH: [BL-29CC1-D5] docs/claude/anexomail-command-center/admin-desk/D5-BL-29CC1-FEATURE-CHECKLIST-02DEC.md (PagerDuty operations console: actionable rows, filters, live state; delivery-log and integration-health dashboards: refusal groups by reason; role-aware panels: each role sees only its job; SLA clocks: due time from intake, breached = open and past due).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD57-check.sql
-- WHAT IT NEVER DOES: it never writes a business row (only the one audit line), never returns a key, a signature, a touch, a founder note or the body of a case; it never lists a TEST- case; PUBLIC and anon have nothing.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the one read door. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: a case with no reply event yet has no first-answer time (it is not counted in the median); a bridge call refused before it could be recorded is not in the refusal groups; counts are read at the moment of the call.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_bridge_intake') IS NULL OR to_regclass('desk.fadm_bridge_test_case') IS NULL OR to_regprocedure('desk.fadm_bridge_on()') IS NULL OR to_regprocedure('desk.fadm_runbook_staff(uuid)') IS NULL OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL THEN
    RAISE EXCEPTION 'AD57 needs AD10, AD53, AD55 and AD56 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES ('bridge.screen', 'info', 'BL-29CC1-D5 AD57: a staff member looked at the Bridge screen (once per 10 minutes per member; as_of flag only, never a case)') ON CONFLICT (kind) DO NOTHING;

-- the old one-argument door of the first AD57 draft is replaced by the two-argument door (as-of)
DROP FUNCTION IF EXISTS desk.fadm_bridge_screen(uuid);
CREATE OR REPLACE FUNCTION desk.fadm_bridge_screen(p_actor uuid, p_as_of timestamptz DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE pol desk.fadm_bridge_policy; win jsonb; cases jsonb; kpi jsonb; act jsonb; ref jsonb; t timestamptz;
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  IF p_as_of IS NOT NULL AND (p_as_of > clock_timestamp() OR p_as_of < clock_timestamp() - interval '90 days') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  t := coalesce(p_as_of, clock_timestamp());
  -- one audit line per member per 10 minutes; the advisory lock makes two tabs of one member write once
  PERFORM pg_advisory_xact_lock(hashtextextended('bridge.screen.' || p_actor::text, 0));
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.screen' AND actor = p_actor AND ts > clock_timestamp() - interval '10 minutes') THEN
    PERFORM desk.fadm_audit(p_actor, 'bridge.screen', jsonb_build_object('as_of', p_as_of IS NOT NULL));
  END IF;
  SELECT * INTO pol FROM desk.fadm_bridge_policy ORDER BY id DESC LIMIT 1;
  win := jsonb_build_object('open', p_as_of IS NULL AND desk.fadm_bridge_on(), 'seconds_left', CASE WHEN p_as_of IS NULL AND desk.fadm_bridge_on() THEN greatest(0, floor(extract(epoch FROM (pol.lease_until - clock_timestamp()))))::bigint ELSE 0 END);
  -- the cases that had come over the link by t: newest 50, TEST- cases left out
  SELECT COALESCE(jsonb_agg(q.x ORDER BY q.n DESC), '[]'::jsonb) INTO cases FROM (
    SELECT i.id AS n, jsonb_build_object('case_no', e.case_no, 'company_ref', e.company_ref, 'reason', e.reason, 'priority', e.priority,
      'status', (SELECT v.kind FROM desk.fadm_escalation_event v WHERE v.case_id = e.id AND v.at <= t ORDER BY v.id DESC LIMIT 1),
      'arrived_at', i.at, 'due_at', e.created_at + make_interval(mins => desk.fadm_escalation_target_min(e.priority)),
      'target_minutes', desk.fadm_escalation_target_min(e.priority), 'duplicate', i.duplicate) AS x
    FROM desk.fadm_bridge_intake i JOIN desk.fadm_escalation e ON e.case_no = i.case_no
    WHERE i.at <= t AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_test_case tc WHERE tc.case_no = i.case_no)
    ORDER BY i.id DESC LIMIT 50) q;
  WITH c AS (
    SELECT e.id, e.created_at, e.priority, i.at AS arrived,
      (SELECT v.kind FROM desk.fadm_escalation_event v WHERE v.case_id = e.id AND v.at <= t ORDER BY v.id DESC LIMIT 1) AS st,
      (SELECT min(v.at) FROM desk.fadm_escalation_event v WHERE v.case_id = e.id AND v.at <= t AND v.kind IN ('in_review', 'decided', 'returned')) AS first_reply
    FROM desk.fadm_bridge_intake i JOIN desk.fadm_escalation e ON e.case_no = i.case_no
    WHERE i.at <= t AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_test_case tc WHERE tc.case_no = i.case_no))
  SELECT jsonb_build_object(
    'open', count(*) FILTER (WHERE st NOT IN ('closed', 'decided', 'returned')),
    'at_risk', count(*) FILTER (WHERE st NOT IN ('closed', 'decided', 'returned') AND t <= created_at + make_interval(mins => desk.fadm_escalation_target_min(priority)) AND t > created_at + make_interval(mins => desk.fadm_escalation_target_min(priority)) - interval '30 minutes'),
    'breached', count(*) FILTER (WHERE st NOT IN ('closed', 'decided', 'returned') AND t > created_at + make_interval(mins => desk.fadm_escalation_target_min(priority))),
    'arrived_today', count(*) FILTER (WHERE arrived >= date_trunc('day', t)),
    'median_first_answer_s', (SELECT round(percentile_cont(0.5) WITHIN GROUP (ORDER BY extract(epoch FROM (first_reply - created_at))))::bigint FROM c WHERE first_reply IS NOT NULL AND created_at > t - interval '7 days')) INTO kpi FROM c;
  SELECT COALESCE(jsonb_agg(jsonb_build_object('at', r.at, 'purpose', r.purpose, 'outcome', 'accepted') ORDER BY r.id DESC), '[]'::jsonb) INTO act FROM (SELECT id, at, purpose FROM desk.fadm_bridge_crossing WHERE at <= t ORDER BY id DESC LIMIT 30) r;
  SELECT COALESCE(jsonb_object_agg(w, n), '{}'::jsonb) INTO ref FROM (SELECT COALESCE(detail ->> 'why', 'other') AS w, count(*) AS n FROM desk.fadm_ledger WHERE kind = 'bridge.refused' AND ts <= t AND ts > t - interval '24 hours' GROUP BY 1) g;
  RETURN jsonb_build_object('why', 'ok', 'v', 1, 'window', win, 'last_crossing_at', (SELECT max(at) FROM desk.fadm_bridge_crossing WHERE at <= t), 'kpi', kpi, 'cases', cases, 'activity', act, 'refused_24h', ref, 'as_of', p_as_of);
END $f$;

REVOKE ALL ON FUNCTION desk.fadm_bridge_screen(uuid, timestamptz) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN GRANT EXECUTE ON FUNCTION desk.fadm_bridge_screen(uuid, timestamptz) TO desk_app; END IF; END $g$;

-- SELFTEST (rolled back; P0BF7 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad57_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD57 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; o2 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  k text := 'bridge-key-57'; fp bytea := sha256(convert_to('fp-' || sfx, 'UTF8')); r jsonb; cn text; s jsonb; c0 bigint; ok boolean;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o57-' || sfx || '@selftest.invalid', 'AD57 Owner', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a57-' || sfx || '@selftest.invalid', 'AD57 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  IF desk.fadm_bridge_screen(gen_random_uuid()) ->> 'why' = 'ok' THEN RAISE EXCEPTION 'no refusal'; END IF;   -- a stranger must be refused
  PERFORM pg_temp.ad57_ok(desk.fadm_bridge_screen(gen_random_uuid()) ->> 'why' = 'not_staff', 'a stranger gets nothing');
  s := desk.fadm_bridge_screen(o2);
  PERFORM pg_temp.ad57_ok(s ->> 'why' = 'ok' AND (s -> 'window' ->> 'open')::boolean IS FALSE AND (s ->> 'v')::int = 1, 'an agent reads the closed window in the versioned shape');
  PERFORM pg_temp.ad57_ok(jsonb_typeof(s -> 'cases') = 'array' AND jsonb_array_length(s -> 'cases') >= 0 AND jsonb_typeof(s -> 'kpi') = 'object', 'cases and KPI have their types even when empty');
  PERFORM pg_temp.ad57_ok(desk.fadm_bridge_key_register(o, k, fp) ->> 'why' = 'ok' AND desk.fadm_bridge_lease_open(o, 60, fp, sha256(convert_to('t-' || sfx, 'UTF8'))) ->> 'why' = 'ok', 'a window is open');
  r := desk.fadm_bridge_escalate(sha256(convert_to('a' || sfx, 'UTF8')), k, clock_timestamp(), 'rq' || substr(sfx, 1, 20), 'company-real-' || substr(sfx, 1, 8), 'other', 'urgent', '');
  cn := r ->> 'case_no';
  PERFORM pg_temp.ad57_ok(r ->> 'why' = 'ok' AND cn IS NOT NULL, 'a real escalation makes a case');
  r := desk.fadm_bridge_escalate(sha256(convert_to('b' || sfx, 'UTF8')), k, clock_timestamp(), 'rt' || substr(sfx, 1, 20), 'TEST-' || substr(sfx, 1, 8), 'other', 'normal', '');
  s := desk.fadm_bridge_screen(o2);
  PERFORM pg_temp.ad57_ok((s -> 'window' ->> 'open')::boolean AND (s -> 'window' ->> 'seconds_left')::bigint BETWEEN 3400 AND 3600, 'the open window shows its seconds left');
  PERFORM pg_temp.ad57_ok(EXISTS (SELECT 1 FROM jsonb_array_elements(s -> 'cases') c WHERE c ->> 'case_no' = cn AND c ->> 'priority' = 'urgent' AND (c ->> 'target_minutes')::int = 15), 'the real case is listed with its answer target');
  PERFORM pg_temp.ad57_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(s -> 'cases') c WHERE c ->> 'company_ref' LIKE 'TEST-%'), 'a TEST- case is never listed');
  PERFORM pg_temp.ad57_ok((s -> 'kpi' ->> 'open')::int >= 1 AND (s -> 'kpi' ->> 'arrived_today')::int >= 1, 'the open and arrived KPI numbers count the real case');
  PERFORM pg_temp.ad57_ok(jsonb_typeof(s -> 'activity') = 'array' AND jsonb_typeof(s -> 'refused_24h') = 'object', 'activity and refusal groups are present');
  PERFORM pg_temp.ad57_ok(s::text NOT LIKE '%touch%' AND s::text NOT LIKE '%key_fp%' AND s::text NOT LIKE '%signature%', 'no key, touch or signature word leaves the door');
  -- AS-OF history: an hour ago the case had not arrived yet; the future and more than 90 days back are refused
  s := desk.fadm_bridge_screen(o2, clock_timestamp() - interval '1 hour');
  PERFORM pg_temp.ad57_ok(s ->> 'why' = 'ok' AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(s -> 'cases') c WHERE c ->> 'case_no' = cn) AND (s -> 'window' ->> 'open')::boolean IS FALSE, 'as of an hour ago the case is not there and the window shows closed');
  PERFORM pg_temp.ad57_ok(desk.fadm_bridge_screen(o2, clock_timestamp() + interval '1 hour') ->> 'why' = 'bad_input' AND desk.fadm_bridge_screen(o2, clock_timestamp() - interval '91 days') ->> 'why' = 'bad_input', 'the future and more than 90 days back are refused');
  -- AUDIT: one line per member per 10 minutes, even with many calls
  c0 := (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.screen' AND actor = o2);
  PERFORM desk.fadm_bridge_screen(o2); PERFORM desk.fadm_bridge_screen(o2);
  PERFORM pg_temp.ad57_ok(c0 = 1 AND (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.screen' AND actor = o2) = 1, 'one hash-chained ledger line per member per 10 minutes');
  PERFORM pg_temp.ad57_ok(desk.fadm_ledger_verify(), 'the ledger chain still recomputes after the audit line');
  ok := false; BEGIN UPDATE desk.fadm_ledger SET kind = 'x' WHERE kind = 'bridge.screen'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad57_ok(ok, 'the audit line cannot be edited');
  PERFORM pg_temp.ad57_ok(desk.fadm_bridge_verify(), 'the crossing chain still recomputes');
  RAISE EXCEPTION 'AD57 selftest passed, rolling back' USING ERRCODE = 'P0BF7';
EXCEPTION WHEN SQLSTATE 'P0BF7' THEN RAISE NOTICE 'AD57 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
