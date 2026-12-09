-- AD78 = AD01..AD77 CARRIED FORWARD (builds on AD71 arrival record and fadm_bridge_alert_rate, AD72 refusal-rate alert trigger, AD77 bridge_link_on_at and the window that shows a closed-link refusal as "off").
-- AD78 (phase BL-29CC1-D5C part 6 U11 follow-up, SIDE: RESOLUTION HUB; his 9 Dec 2026 18:09 words: "DONO SIDE KA MASLA SOLVE KERO. DONO KA BEACH ACCURATE UNDERSTANDING BANAO." after the journal look showed that his own founder program asked for the daily glance while the link was CLOSED and the Hub raised a refusal alert at 100 percent of 1).
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist U11-37..U11-42, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   A) THE ONE TRUE DEFINITION OF A CLOSED TRY: desk.bridge_closed_try(outcome, why, at) is true for a REFUSED line whose cause was a closed link: the window already shows it as "off" (AD77), and a line the door stored as "key" counts as the same thing when the link history says the link was closed at that moment (desk.bridge_link_on_at). One rule, used by the alert and by the count below, so the two can never disagree.
--   B) NO FALSE ALARM: desk.fadm_bridge_alert_rate (and so the alert trigger of AD72, the Refused Crossings alert strip and the Overview) counts a closed try neither as arrived nor as refused. A closed link is a state the administrator chose, not a refusal rate to page about. A refusal with the link OPEN (wrong key, bad signature, stale, replay, rate) counts exactly as before.
--   C) COUNTED APART, NEVER HIDDEN: desk.bridge_closed_tries(from, to, test) counts the closed tries of a window. The lines stay in the record, in the window and on the Refused Crossings screen with their true words ("Window was closed"); nothing is deleted, retired or rewritten.
--   C2) ONE HASH-CHAINED LEDGER LINE PER 10 MINUTES (word bridge.closed_try_seen, counts only, one advisory lock so two tabs write once): the AD72 trigger now says "a try met a closed link" in the audit trail instead of opening an alert; the count can be read as of any past moment because the window has a from and a to.
--   D) THE FOUNDER SIDE KNOCKS RARELY (his 18:09 word, the other half of the same fix, code in server/founder/src/bridge_reader.rs): once the Hub answers "off", the founder program remembers it for 30 s, then 60 s, then 120 s at most, and answers its own page from that memory. The first good answer clears it. So a closed link is probed rarely, and the Hub never reads a probe as a refusal.
-- ADVANCE-RESEARCH: [BL-29CC1-D5C U11] docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md U11-37..42 + records (the Google SRE Workbook and the GitLab and Datadog guides alert on error ratios only over requests that could have succeeded and only above a minimum count; a scheduled maintenance window is excluded from the error budget and counted apart: WHERE IT BECAME CODE: bridge_closed_try excluded from the alert and bridge_closed_tries counted apart; the RFC 9110 and RFC 8555 style client back-off with a growing wait after a refused try: WHERE IT BECAME CODE: the founder closed-link wait 30/60/120 s; NOT APPLIED: a signed "link closed" word in the answer, because the Hub gives the least information to a caller it has not yet matched to a registered key (AD54), so the founder reads closed from the refusal and the Hub reads closed from its own switch history).
-- SCHEMA-FIRST: read before writing: AD71 (fadm_bridge_arrival columns outcome, why, at, is_test; fadm_bridge_alert_rate), AD72 (the AFTER INSERT alert trigger that calls it), AD77 (bridge_link_on_at, bridge_arrival_win, the retire filter), AD56 (fadm_bridge_policy).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD78-check.sql
-- WHAT IT NEVER DOES: it never edits, deletes, hides or retires a stored arrival line, never changes a count of accepted lines, never silences a refusal that met an OPEN link, never gives the app role a right it did not have, never returns a key, nonce, request number or company.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). The two new helpers have no grant for PUBLIC or the app role. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the Reliability tab still counts a closed try among its reasons ("Window was closed") and its totals; only the alert changes here, because the alert is what raised the false alarm; a closed try the Hub cannot tell from a wrong key while the link was open is read from the switch history, which is exact for the moment of arrival.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_bridge_arrival') IS NULL OR to_regprocedure('desk.bridge_link_on_at(timestamptz)') IS NULL OR to_regprocedure('desk.bridge_arrival_win(timestamptz,timestamptz,boolean)') IS NULL
     OR to_regprocedure('desk.fadm_bridge_alert_rate(timestamptz,boolean)') IS NULL OR to_regprocedure('desk.bridge_arrival_alert()') IS NULL OR to_regprocedure('desk.bridge_ms(timestamptz)') IS NULL THEN
    RAISE EXCEPTION 'AD78 needs AD71, AD72 and AD77 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('bridge.closed_try_seen', 'info', 'BL-29CC1-D5C U11 AD78: a try met a closed link (counts only: how many in the last 10 minutes; never a key, request number or company)'),
  ('ad78.selftest', 'info', 'AD78')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE DEFINITION OF A CLOSED TRY (U11-37) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
-- true for a refused line that met a closed link: the word "off" (as the window shows it) or the stored word "key" while the link history says the link was closed at that moment
CREATE OR REPLACE FUNCTION desk.bridge_closed_try(p_outcome text, p_why text, p_at timestamptz) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT p_outcome = 'refused' AND p_why IN ('off', 'key') AND NOT desk.bridge_link_on_at(p_at)
$f$;

-- 2) NO FALSE ALARM (U11-38): the alert counts only tries that met an open link ---------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_alert_rate(p_t timestamptz, p_test boolean) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE n integer; rf integer; cur boolean; run timestamptz;
BEGIN
  SELECT count(*), count(*) FILTER (WHERE outcome = 'refused') INTO n, rf FROM desk.bridge_arrival_win(p_t - interval '10 minutes', p_t, p_test) w WHERE NOT desk.bridge_closed_try(w.outcome, w.why, w.at);   -- AD78: a try that met a closed link is not a refusal rate
  cur := n > 0 AND rf > 0 AND rf * 100 > 5 * n;
  IF cur THEN
    WITH m AS (SELECT g AS mk FROM generate_series(date_trunc('minute', p_t) - interval '24 hours', date_trunc('minute', p_t), interval '1 minute') g),
    f AS (SELECT mk,
      (SELECT count(*) FROM desk.fadm_bridge_arrival x WHERE x.at > mk - interval '10 minutes' AND x.at <= mk AND (p_test OR NOT x.is_test) AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_arrival_retire z WHERE z.arrival_id = x.id) AND NOT desk.bridge_closed_try(x.outcome, x.why, x.at)) AS n2,
      (SELECT count(*) FROM desk.fadm_bridge_arrival x WHERE x.at > mk - interval '10 minutes' AND x.at <= mk AND x.outcome = 'refused' AND (p_test OR NOT x.is_test) AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_arrival_retire z WHERE z.arrival_id = x.id) AND NOT desk.bridge_closed_try(x.outcome, x.why, x.at)) AS r2 FROM m),
    l AS (SELECT max(mk) AS lastok FROM f WHERE NOT (n2 > 0 AND r2 > 0 AND r2 * 100 > 5 * n2))
    SELECT min(f.mk) INTO run FROM f, l WHERE l.lastok IS NULL OR f.mk > l.lastok;
    run := coalesce(run, date_trunc('minute', p_t));
  END IF;
  RETURN jsonb_build_object('id', 'rate', 'state', CASE WHEN cur THEN 'firing' ELSE 'fine' END, 'since', CASE WHEN cur THEN desk.bridge_ms(run) END,
    'pct', CASE WHEN n > 0 THEN round(rf * 1000.0 / n) / 10 END, 'arrived', n, 'refused', rf);
END $f$;

-- 3) COUNTED APART (U11-39) ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.bridge_closed_tries(p_from timestamptz, p_to timestamptz, p_test boolean) RETURNS bigint LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
  SELECT count(*) FROM desk.bridge_arrival_win(p_from, p_to, p_test) w WHERE desk.bridge_closed_try(w.outcome, w.why, w.at)
$f$;


-- 2b) THE ALERT TRIGGER (AD72) SAYS WHAT HAPPENED (U11-40): a closed try writes one counts-only ledger line per 10 minutes and opens no alert; every other refusal goes the old way ------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.bridge_arrival_alert() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE r jsonb; was_open boolean;
BEGIN
  BEGIN
    IF NEW.outcome = 'refused' AND NOT NEW.is_test THEN
      IF desk.bridge_closed_try(NEW.outcome, NEW.why, NEW.at) THEN
        PERFORM pg_advisory_xact_lock(hashtext('bridge.closed_try_seen'));   -- two closed tries at the same moment write one line
        IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.closed_try_seen' AND ts > clock_timestamp() - interval '10 minutes') THEN
          PERFORM desk.fadm_audit(NULL, 'bridge.closed_try_seen', jsonb_build_object('tries', desk.bridge_closed_tries(clock_timestamp() - interval '10 minutes', clock_timestamp(), false), 'window_minutes', 10));
        END IF;
      ELSE
        PERFORM pg_advisory_xact_lock(hashtext('bridge.refusal_rate'));   -- two refusals at the same moment cannot both decide 'no alert is open'
        r := desk.fadm_bridge_alert_rate(clock_timestamp(), false);
        IF r ->> 'state' = 'firing' THEN
          was_open := EXISTS (SELECT 1 FROM desk.fadm_alert a JOIN desk.fadm_alert_state s ON s.alert_id = a.id WHERE a.source = 'system' AND a.kind = 'bridge.refusal_rate' AND s.closed_at IS NULL);
          PERFORM desk.fadm_alert_raise('system', 'high', 'bridge.refusal_rate', NULL,
            jsonb_build_object('pct', r -> 'pct', 'arrived', r -> 'arrived', 'refused', r -> 'refused', 'window_minutes', 10), 'bridge.refusal_rate');
          IF NOT was_open THEN PERFORM desk.fadm_audit(NULL, 'bridge.refusal_alert_raised', jsonb_build_object('pct', r -> 'pct', 'arrived', r -> 'arrived', 'refused', r -> 'refused')); END IF;
        END IF;
      END IF;
    END IF;
  EXCEPTION WHEN OTHERS THEN NULL;   -- the alert is a courtesy: the arrival line (the proof) is never lost because of it
  END;
  RETURN NULL;
END $f$;

-- 4) GRANTS: nothing for PUBLIC, nothing for the app role ------------------------------------------------------------------------------------------------------------------------------------------------------------
REVOKE ALL ON FUNCTION desk.bridge_closed_try(text, text, timestamptz), desk.bridge_closed_tries(timestamptz, timestamptz, boolean) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  REVOKE ALL ON FUNCTION desk.bridge_closed_try(text, text, timestamptz), desk.bridge_closed_tries(timestamptz, timestamptz, boolean) FROM desk_app;
END IF; END $g$;

-- SELFTEST (rolled back; P0BF9 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad78_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD78 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE sfx text := replace(gen_random_uuid()::text, '-', ''); t0 timestamptz := clock_timestamp(); i integer; r0 jsonb; r1 jsonb; r2 jsonb; link_open boolean; c0 bigint; ledgers bigint; seen0 bigint; seen1 bigint; alerts0 bigint; alerts1 bigint; tp timestamptz; id1 bigint;
BEGIN
  link_open := desk.fadm_bridge_on();
  -- the pure rule (U11-37)
  PERFORM pg_temp.ad78_ok(desk.bridge_closed_try('refused', 'off', clock_timestamp()) = NOT desk.bridge_link_on_at(clock_timestamp()) AND desk.bridge_closed_try('refused', 'key', clock_timestamp()) = NOT desk.fadm_bridge_on(), 'the rule follows the link at that moment');
  PERFORM pg_temp.ad78_ok(NOT desk.bridge_closed_try('accepted', 'ok', clock_timestamp()) AND NOT desk.bridge_closed_try('refused', 'sig', clock_timestamp()) AND NOT desk.bridge_closed_try('refused', 'rate', clock_timestamp()) AND NOT desk.bridge_closed_try('refused', 'stale', clock_timestamp())
    AND NOT desk.bridge_closed_try('refused', 'replay', clock_timestamp()), 'an accepted line and every refusal that is not about the key are never a closed try');
  PERFORM pg_temp.ad78_ok(desk.bridge_closed_try('refused', 'key', timestamptz '2000-01-01 00:00:00+00') AND desk.bridge_closed_try('refused', 'off', timestamptz '2000-01-01 00:00:00+00'), 'before any switch the link was closed, so key and off are closed tries');
  r0 := desk.fadm_bridge_alert_rate(clock_timestamp(), false);
  SELECT count(*) INTO seen0 FROM desk.fadm_ledger WHERE kind = 'bridge.closed_try_seen';
  SELECT count(*) INTO alerts0 FROM desk.fadm_alert WHERE kind = 'bridge.refusal_rate';
  c0 := desk.bridge_closed_tries(t0 - interval '1 minute', clock_timestamp(), false);
  -- eight "key" refusals through the real writer (the word the door writes while the link is closed) and two "sig" refusals
  FOR i IN 1..8 LOOP PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('78k' || i || sfx, 'UTF8')), 'glance', 'glance-key-78', 'refused', 'key', NULL, NULL, clock_timestamp(), NULL, NULL, NULL, NULL); END LOOP;
  r1 := desk.fadm_bridge_alert_rate(clock_timestamp(), false);
  tp := clock_timestamp();
  SELECT count(*) INTO seen1 FROM desk.fadm_ledger WHERE kind = 'bridge.closed_try_seen';
  SELECT count(*) INTO alerts1 FROM desk.fadm_alert WHERE kind = 'bridge.refusal_rate';
  IF NOT link_open THEN
    -- U11-38: the link is closed, so the eight lines change neither the arrived count nor the refused count nor the state of the alert
    PERFORM pg_temp.ad78_ok((r1 ->> 'arrived')::int = (r0 ->> 'arrived')::int AND (r1 ->> 'refused')::int = (r0 ->> 'refused')::int AND r1 ->> 'state' = r0 ->> 'state', 'eight refusals that met a closed link change nothing in the alert');
    -- U11-40: the audit trail says a try met a closed link (at most one line per 10 minutes, counts only) and no refusal alert was opened by it
    PERFORM pg_temp.ad78_ok(seen1 - seen0 <= 1 AND EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.closed_try_seen' AND ts > clock_timestamp() - interval '10 minutes'), 'one counts-only ledger line per 10 minutes says a try met a closed link');
    PERFORM pg_temp.ad78_ok(alerts1 = alerts0, 'eight closed tries opened no refusal alert');
    PERFORM pg_temp.ad78_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.closed_try_seen' AND ts > t0 AND detail::text ~* '(glance-key-78|key_id|nonce|request|company)'), 'the ledger line holds counts only');
    -- U11-39: they are counted apart, not hidden, and the count can be read as of a past moment
    PERFORM pg_temp.ad78_ok(desk.bridge_closed_tries(t0 - interval '1 minute', t0, false) = c0, 'as of a moment before the lines the count is still what it was');
    PERFORM pg_temp.ad78_ok(desk.bridge_closed_tries(t0 - interval '1 minute', clock_timestamp(), false) = c0 + 8, 'the eight lines are counted as closed tries');
    PERFORM pg_temp.ad78_ok((SELECT count(*) = 8 FROM desk.bridge_arrival_win(t0, clock_timestamp(), false) w WHERE w.key_id = 'glance-key-78' AND w.why = 'off' AND w.outcome = 'refused'), 'the lines are still in the window with their true word, off');
  ELSE
    -- with the link open the same lines are real refusals and the alert counts them exactly as before
    PERFORM pg_temp.ad78_ok((r1 ->> 'refused')::int = (r0 ->> 'refused')::int + 8 AND (r1 ->> 'arrived')::int = (r0 ->> 'arrived')::int + 8, 'with the link open a refused key still counts');
    PERFORM pg_temp.ad78_ok(desk.bridge_closed_tries(t0 - interval '1 minute', clock_timestamp(), false) = c0, 'with the link open nothing is a closed try');
  END IF;
  -- U11-40: a refusal that is not about the key counts whatever the link does
  FOR i IN 1..2 LOOP PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('78s' || i || sfx, 'UTF8')), 'glance', 'glance-sig-78', 'refused', 'sig', NULL, NULL, clock_timestamp(), NULL, false, false, NULL); END LOOP;
  r2 := desk.fadm_bridge_alert_rate(clock_timestamp(), false);
  PERFORM pg_temp.ad78_ok((r2 ->> 'refused')::int = (r1 ->> 'refused')::int + 2 AND (r2 ->> 'arrived')::int = (r1 ->> 'arrived')::int + 2, 'a refused signature counts in the alert with the link closed or open');
  -- nothing is rewritten and the chains still verify (U11-41): the record refuses a change, a delete and a truncate
  SELECT min(id) INTO id1 FROM desk.fadm_bridge_arrival WHERE key_id = 'glance-key-78' AND at >= t0;
  BEGIN UPDATE desk.fadm_bridge_arrival SET why = 'off' WHERE id = id1; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD78 selftest: an arrival line was changed'; END IF; END;
  BEGIN DELETE FROM desk.fadm_bridge_arrival WHERE id = id1; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD78 selftest: an arrival line was deleted'; END IF; END;
  BEGIN TRUNCATE desk.fadm_bridge_arrival; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD78 selftest: the arrival record was truncated'; END IF; END;
  PERFORM pg_temp.ad78_ok((SELECT count(*) = 8 FROM desk.fadm_bridge_arrival WHERE key_id = 'glance-key-78' AND at >= t0 AND why = 'key'), 'the stored lines still say key (the record is never rewritten)');
  PERFORM pg_temp.ad78_ok(desk.fadm_bridge_arrival_verify(), 'the arrival chain still recomputes after the refused changes');
  PERFORM pg_temp.ad78_ok(desk.fadm_ledger_verify(), 'the ledger chain still recomputes');
  -- rights (U11-42)
  PERFORM pg_temp.ad78_ok(NOT has_function_privilege('public', 'desk.bridge_closed_try(text,text,timestamptz)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.bridge_closed_tries(timestamptz,timestamptz,boolean)', 'EXECUTE'), 'PUBLIC has nothing on the new helpers');
  PERFORM pg_temp.ad78_ok(NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR (NOT has_function_privilege('desk_app', 'desk.bridge_closed_try(text,text,timestamptz)', 'EXECUTE') AND NOT has_function_privilege('desk_app', 'desk.bridge_closed_tries(timestamptz,timestamptz,boolean)', 'EXECUTE')), 'the app role has nothing on the new helpers');
  RAISE EXCEPTION 'AD78 selftest passed, rolling back' USING ERRCODE = 'P0BF9';
EXCEPTION WHEN SQLSTATE 'P0BF9' THEN RAISE NOTICE 'AD78 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
