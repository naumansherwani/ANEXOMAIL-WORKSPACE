-- AD72 = AD01..AD71 CARRIED FORWARD (builds on AD71 fadm_bridge_arrival + fadm_bridge_alert_rate + bridge_ms, AD03 fadm_alert_raise + the alert lifecycle fadm_alert / fadm_alert_state / fadm_alert_event, AD02 fadm_alert_guard + the alert bell, AD53 bridge_append_only; AD71 and every older file are left untouched.
-- AD72 (phase BL-29CC1-D5C part 5 U10, SIDE: ADMIN DESK (RESOLUTION HUB), his 8 Dec 2026 16:3x order: the refusal-rate alert on the screen must really reach the alert feed): THE REFUSAL-RATE ALERT REALLY REACHES THE URGENT ALERTS CARD (his 16:53 word: the Hub already says Urgent alerts, so that is the word on the screen: 'Active since T. Shown in Urgent alerts.').
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist U10-28, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   1) desk.bridge_arrival_alert(): an AFTER INSERT trigger function on desk.fadm_bridge_arrival. When a REFUSED arrival of real traffic (never a TEST- company) lands and the refusal rate of the last 10 minutes is above 5% (the very rule of fadm_bridge_alert_rate, read through that function so the screen and the bell can never disagree),
--      it raises ONE alert through the existing AD03 door desk.fadm_alert_raise('system', 'high', 'bridge.refusal_rate', ...) with the dedupe key 'bridge.refusal_rate': while that alert is open, every further refusal only counts as seen again (no flood of alerts); when staff close it and the rate is still high, a new one opens.
--   2) The trigger can NEVER stop an arrival from being written: any error inside it is swallowed (the record line is the proof, the alert is the courtesy). It writes no request number, key or company into the alert detail: only the rate, the two counts and the window in minutes.
--   3) desk.fadm_bridge_alert_audit(): the self-audit (trigger present, function pinned, no PUBLIC execute).
-- ADVANCE-RESEARCH: [BL-29CC1-D5C U10] record rec400 + the V3 demo wording: delivery-failure alerting in the best delivery logs fires on a rate over a short window, opens ONE incident that later failures only add to (deduplication), and carries counts and a window, never payloads (OWASP Logging: no secrets in alert text). RULE 52 COMBO: S=yes M=N/A L=yes.
-- SCHEMA-FIRST: read before writing: AD71 (fadm_bridge_arrival columns outcome, is_test generated; fadm_bridge_alert_rate(timestamptz, boolean) returns jsonb with state/pct/arrived/refused), AD03 (fadm_alert_raise(source, severity, kind, owner, detail, dedupe) returns bigint; closed source list security, access, service, mail, case, plan, system; severity ladder includes high; 300 per source+kind per day flood cap; dedupe on an open alert), AD02 (fadm_alert guard: an alert can only be acknowledged once).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD72-check.sql
-- LEDGER: one hash-chained line 'bridge.refusal_alert_raised' (counts only) each time an alert opens; a pg advisory lock serializes the decision.
-- WHAT IT NEVER DOES: it never changes an arrival line, never reads a key or a signature, never calls the founder side, never raises an alert for test traffic, never raises more than one open alert of this kind.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). PUBLIC and the app role get nothing on the new functions (the trigger runs as its owner).

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_bridge_arrival') IS NULL OR to_regprocedure('desk.fadm_bridge_alert_rate(timestamptz,boolean)') IS NULL OR to_regprocedure('desk.fadm_alert_raise(text,text,text,uuid,jsonb,text)') IS NULL OR to_regprocedure('desk.bridge_ms(timestamptz)') IS NULL OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL THEN
    RAISE EXCEPTION 'AD72 needs AD02, AD03 and AD71 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

-- 0) THE LEDGER WORD (the ledger accepts only words on its closed list) ------------------------------------------------------------------------------------------------------------------------------------
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('bridge.refusal_alert_raised', 'notice', 'BL-29CC1-D5C U10 AD72: the refusal-rate alert opened (counts only: percent, arrivals, refused; never a request number, key or company)'),
  ('ad72.selftest', 'info', 'BL-29CC1-D5C U10 AD72 selftest line')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE TRIGGER FUNCTION ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.bridge_arrival_alert() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE r jsonb; was_open boolean;
BEGIN
  BEGIN
    IF NEW.outcome = 'refused' AND NOT NEW.is_test THEN
      PERFORM pg_advisory_xact_lock(hashtext('bridge.refusal_rate'));   -- two refusals at the same moment cannot both decide 'no alert is open'
      r := desk.fadm_bridge_alert_rate(clock_timestamp(), false);
      IF r ->> 'state' = 'firing' THEN
        was_open := EXISTS (SELECT 1 FROM desk.fadm_alert a JOIN desk.fadm_alert_state s ON s.alert_id = a.id WHERE a.source = 'system' AND a.kind = 'bridge.refusal_rate' AND s.closed_at IS NULL);
        PERFORM desk.fadm_alert_raise('system', 'high', 'bridge.refusal_rate', NULL,
          jsonb_build_object('pct', r -> 'pct', 'arrived', r -> 'arrived', 'refused', r -> 'refused', 'window_minutes', 10), 'bridge.refusal_rate');
        IF NOT was_open THEN PERFORM desk.fadm_audit(NULL, 'bridge.refusal_alert_raised', jsonb_build_object('pct', r -> 'pct', 'arrived', r -> 'arrived', 'refused', r -> 'refused')); END IF;   -- one hash-chained ledger line per alert that opens
      END IF;
    END IF;
  EXCEPTION WHEN OTHERS THEN NULL;   -- the alert is a courtesy: the arrival line (the proof) is never lost because of it
  END;
  RETURN NULL;
END $f$;

DROP TRIGGER IF EXISTS fadm_bridge_arrival_alert ON desk.fadm_bridge_arrival;
CREATE TRIGGER fadm_bridge_arrival_alert AFTER INSERT ON desk.fadm_bridge_arrival FOR EACH ROW EXECUTE FUNCTION desk.bridge_arrival_alert();

-- 2) THE SELF-AUDIT ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_alert_audit() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT jsonb_build_object(
    'trigger_present', EXISTS (SELECT 1 FROM pg_trigger WHERE tgrelid = to_regclass('desk.fadm_bridge_arrival') AND tgname = 'fadm_bridge_arrival_alert' AND NOT tgisinternal),
    'function_pinned', coalesce((SELECT p.prosecdef AND p.proconfig IS NOT NULL AND EXISTS (SELECT 1 FROM unnest(p.proconfig) c WHERE c LIKE 'search_path=%') FROM pg_proc p WHERE p.oid = to_regprocedure('desk.bridge_arrival_alert()')), false),
    'no_public_execute', NOT has_function_privilege('public', 'desk.bridge_arrival_alert()', 'EXECUTE'),
    'open_alerts_of_kind', (SELECT count(*) FROM desk.fadm_alert a JOIN desk.fadm_alert_state s ON s.alert_id = a.id WHERE a.source = 'system' AND a.kind = 'bridge.refusal_rate' AND s.closed_at IS NULL));
$f$;

REVOKE ALL ON FUNCTION desk.bridge_arrival_alert(), desk.fadm_bridge_alert_audit() FROM PUBLIC;

-- SELFTEST (rolled back; P0BFA = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad72_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD72 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE sfx text := replace(gen_random_uuid()::text, '-', ''); k text := 'bridge-key-72'; i integer; a0 integer; a1 integer; r jsonb; au jsonb;
BEGIN
  a0 := (SELECT count(*) FROM desk.fadm_alert WHERE source = 'system' AND kind = 'bridge.refusal_rate');
  -- test traffic never raises the alert
  FOR i IN 1..12 LOOP PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('t72' || i || sfx, 'UTF8')), 'escalate', k, 'refused', 'key', 'req72t' || i || substr(sfx, 1, 10), 'TEST-72', now(), 2, NULL, NULL, NULL); END LOOP;
  PERFORM pg_temp.ad72_ok((SELECT count(*) FROM desk.fadm_alert WHERE source = 'system' AND kind = 'bridge.refusal_rate') = a0, 'test traffic never raises the alert');
  -- real refusals: if the rate rule is firing now, exactly one open alert of the kind exists after them (and a second refusal only counts as seen again)
  FOR i IN 1..12 LOOP PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('r72' || i || sfx, 'UTF8')), 'escalate', k, 'refused', 'key', 'req72r' || i || substr(sfx, 1, 10), 'Real72-' || substr(sfx, 1, 6), now(), 2, NULL, NULL, NULL); END LOOP;
  r := desk.fadm_bridge_alert_rate(clock_timestamp(), false);
  PERFORM pg_temp.ad72_ok(r ->> 'state' = 'firing', 'twelve refusals in a row put the rate above 5%');
  PERFORM pg_temp.ad72_ok((SELECT count(*) FROM desk.fadm_alert a JOIN desk.fadm_alert_state s ON s.alert_id = a.id WHERE a.source = 'system' AND a.kind = 'bridge.refusal_rate' AND s.closed_at IS NULL) = 1, 'ONE open alert reaches the bell, not twelve');
  a1 := (SELECT count(*) FROM desk.fadm_alert WHERE source = 'system' AND kind = 'bridge.refusal_rate');
  PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('x72' || sfx, 'UTF8')), 'escalate', k, 'refused', 'key', 'req72x' || substr(sfx, 1, 10), 'Real72-' || substr(sfx, 1, 6), now(), 2, NULL, NULL, NULL);
  PERFORM pg_temp.ad72_ok((SELECT count(*) FROM desk.fadm_alert WHERE source = 'system' AND kind = 'bridge.refusal_rate') = a1, 'a further refusal opens no second alert while one is open');
  PERFORM pg_temp.ad72_ok((SELECT detail ?& ARRAY['pct', 'arrived', 'refused', 'window_minutes'] AND NOT (detail::text ~* '(req72|Real72|bridge-key)') FROM desk.fadm_alert WHERE source = 'system' AND kind = 'bridge.refusal_rate' ORDER BY id DESC LIMIT 1), 'the alert carries counts and the window only, never a request number, company or key');
  PERFORM pg_temp.ad72_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.refusal_alert_raised' AND ts > clock_timestamp() - interval '1 minute') = 1, 'ONE hash-chained ledger line for the alert that opened, not one per refusal');
  PERFORM pg_temp.ad72_ok((SELECT NOT (detail::text ~* '(req72|Real72|bridge-key)') AND detail ?& ARRAY['pct', 'arrived', 'refused'] FROM desk.fadm_ledger WHERE kind = 'bridge.refusal_alert_raised' ORDER BY seq DESC LIMIT 1), 'the ledger line carries counts only');
  PERFORM pg_temp.ad72_ok((SELECT pg_get_triggerdef(oid) LIKE '%AFTER INSERT%' AND pg_get_triggerdef(oid) LIKE '%FOR EACH ROW%' FROM pg_trigger WHERE tgrelid = to_regclass('desk.fadm_bridge_arrival') AND tgname = 'fadm_bridge_arrival_alert'), 'the trigger runs AFTER INSERT, once per row');
  PERFORM pg_temp.ad72_ok((SELECT prosrc LIKE '%pg_advisory_xact_lock%' FROM pg_proc WHERE oid = to_regprocedure('desk.bridge_arrival_alert()')), 'the decision is under an advisory lock');
  PERFORM pg_temp.ad72_ok((SELECT EXISTS (SELECT 1 FROM unnest(proconfig) c WHERE c LIKE 'statement_timeout=%') FROM pg_proc WHERE oid = to_regprocedure('desk.bridge_arrival_alert()')), 'the trigger function has its own time limit');
  PERFORM pg_temp.ad72_ok((SELECT prorettype = 'trigger'::regtype FROM pg_proc WHERE oid = to_regprocedure('desk.bridge_arrival_alert()')), 'the function is a trigger function');
  BEGIN PERFORM desk.fadm_alert_raise('system', 'nuclear', 'bridge.refusal_rate', NULL, '{}', NULL); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD72 selftest: an alert of a made-up severity was raised'; END IF; END;
  a1 := (SELECT count(*) FROM desk.fadm_alert WHERE source = 'system' AND kind = 'bridge.refusal_rate');
  PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('ok72' || sfx, 'UTF8')), 'escalate', k, 'accepted', 'ok', 'req72ok' || substr(sfx, 1, 10), 'Real72-' || substr(sfx, 1, 6), now(), 2, true, true, NULL);
  PERFORM pg_temp.ad72_ok((SELECT count(*) FROM desk.fadm_alert WHERE source = 'system' AND kind = 'bridge.refusal_rate') = a1, 'an accepted arrival never raises the alert');
  -- the audit
  au := desk.fadm_bridge_alert_audit();
  PERFORM pg_temp.ad72_ok((au ->> 'trigger_present')::boolean AND (au ->> 'function_pinned')::boolean AND (au ->> 'no_public_execute')::boolean AND (au ->> 'open_alerts_of_kind')::int = 1, 'the self-audit is whole');
  -- refusals: the record stays append-only, a broken trigger never loses an arrival, the function is closed to strangers
  BEGIN UPDATE desk.fadm_bridge_arrival SET company = 'EVIL-72'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD72 selftest: an arrival line was edited'; END IF; END;
  BEGIN DELETE FROM desk.fadm_bridge_arrival; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD72 selftest: an arrival line was deleted'; END IF; END;
  BEGIN PERFORM desk.fadm_alert_raise('badsource', 'high', 'bridge.refusal_rate', NULL, '{}', NULL); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD72 selftest: an alert of a made-up source was raised'; END IF; END;
  PERFORM pg_temp.ad72_ok(NOT has_function_privilege('public', 'desk.fadm_bridge_alert_audit()', 'EXECUTE'), 'PUBLIC cannot run the audit');
  PERFORM pg_temp.ad72_ok(desk.fadm_bridge_arrival_verify() AND desk.fadm_ledger_verify(), 'the arrival chain and the ledger still recompute');
  RAISE EXCEPTION 'AD72 selftest passed, rolling back' USING ERRCODE = 'P0BFA';
EXCEPTION WHEN SQLSTATE 'P0BFA' THEN RAISE NOTICE 'AD72 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
