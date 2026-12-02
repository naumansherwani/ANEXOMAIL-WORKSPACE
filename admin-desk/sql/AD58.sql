-- AD58 = AD01..AD57 CARRIED FORWARD (builds on AD53 policy + crossing chain + verify, AD54 reply chain + verify, AD55 intake verify, AD56 lease window, AD57 Bridge screen door, AD10 escalation engine, AD01 laws).
-- AD58 (phase BL-29CC1-D5b, SIDE: ADMIN DESK, his 2 Dec 2026 21:33 + 21:58 orders): THREE READ DOORS for the Bridge screen. 1) the 24 hour window-open bar of the Overview, 2) the Check records button, 3) the count badge of the Bridge sidebar item. No new table: the history already exists, the policy table is append-only (AD53 + AD56), so the bar is computed from it and cannot be edited afterwards.
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist D5b-1..D5b-14, docs/claude/anexomail-command-center/admin-desk/D5B-BL-29CC1-FEATURE-CHECKLIST-02DEC.md):
--   1) fadm_bridge_avail(actor): 24 hourly buckets (oldest first). Each bucket = seconds the window was open inside that hour, from the append-only policy rows (enabled row with a lease, ending at its lease end or at the next policy row, whichever is first; a legacy row without a lease counts as closed = fail closed like fadm_bridge_on). Future time is never counted. Plus the total open seconds, the observed seconds and the number of windows.
--   2) fadm_bridge_check(actor): re-computes the four chains (crossings AD53, reply record AD54, escalation intake AD55, the Desk ledger AD01) and answers true/false with row counts and the time; ONE hash-chained ledger line (word bridge.check) per member per 30 seconds, advisory lock; read only otherwise.
--   3) fadm_bridge_badge(actor): the two numbers of the sidebar badge (open escalations, breached) and the window state; no audit line (it is polled), no case text.
-- SCHEMA-FIRST: read before writing: AD53 (fadm_bridge_policy id, enabled, set_by, at; fadm_bridge_crossing; fadm_bridge_verify), AD54 (fadm_bridge_reply_verify boolean), AD55 (fadm_bridge_intake_verify jsonb rows/bad, fadm_bridge_intake), AD56 (policy lease_until, touch_hash, key_fp; fadm_bridge_on; fadm_bridge_test_case), AD57 (screen counting rules: open = last event not in closed/decided/returned, at risk = due within 30 minutes, breached = past the answer time, TEST- cases left out), AD10 (fadm_escalation, fadm_escalation_event, fadm_escalation_target_min), AD01 (fadm_ledger, fadm_audit, fadm_ledger_verify, fadm_runbook_staff).
-- ADVANCE-RESEARCH: [BL-29CC1-D5b] docs/claude/anexomail-command-center/admin-desk/D5B-BL-29CC1-FEATURE-CHECKLIST-02DEC.md (status page uptime bars: one segment per period, tooltip with the exact amount, hours with no data stay empty; transparency-log monitors: a verify action recomputes the chain and shows the time of the last check; RFC 9162 tree-head style: size and result shown together).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD58-check.sql
-- WHAT IT NEVER DOES: it never writes a business row (only the one audit line of the check), never edits or deletes a policy row, never returns a key, a signature, a touch, a fingerprint, a founder note or case text; PUBLIC and anon have nothing.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the three read doors. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the bar shows what the policy rows say (a window that was open); it is not a measure of crossings. A bucket before the first policy row is empty (zero seconds), never invented. The check recomputes the whole chains, so it is limited to 5 seconds and one audit line per 30 seconds per member.

DO $pf$ BEGIN
  IF to_regprocedure('desk.fadm_bridge_screen(uuid,timestamptz)') IS NULL OR to_regprocedure('desk.fadm_bridge_reply_verify()') IS NULL OR to_regprocedure('desk.fadm_bridge_intake_verify()') IS NULL OR to_regprocedure('desk.fadm_bridge_verify()') IS NULL OR to_regprocedure('desk.fadm_ledger_verify()') IS NULL THEN
    RAISE EXCEPTION 'AD58 needs AD53, AD54, AD55, AD56 and AD57 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES ('bridge.check', 'info', 'BL-29CC1-D5b AD58: a staff member pressed Check records on the Bridge screen (once per 30 seconds per member; the result word only)') ON CONFLICT (kind) DO NOTHING;

-- 1) THE 24 HOUR WINDOW-OPEN BAR ----------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_avail(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE n timestamptz := clock_timestamp(); b0 timestamptz; res jsonb; tot bigint; span bigint; wins bigint;
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  b0 := date_trunc('hour', n) - interval '23 hours';
  WITH w AS (   -- one candidate per policy row: from its own time to its lease end or the next policy row, whichever is first (least() skips NULL, so a row with no lease starts from its own time = zero length, never runs to now)
    SELECT p.at AS s, p.enabled, p.lease_until, least(coalesce(p.lease_until, p.at), coalesce(lead(p.at) OVER (ORDER BY p.id), 'infinity'::timestamptz), n) AS e
    FROM desk.fadm_bridge_policy p),
  wm AS (   -- INTERVAL ALGEBRA (PostgreSQL multirange): range_agg merges overlapping windows into one set, so no second is ever counted twice; only an ON row that carries a lease is a window (OFF rows and legacy rows are closed)
    SELECT coalesce(range_agg(tstzrange(s, e)), '{}'::tstzmultirange) AS m FROM w WHERE enabled AND lease_until IS NOT NULL AND e > s AND e > b0),
  hrs AS (SELECT g AS h FROM generate_series(b0, b0 + interval '23 hours', interval '1 hour') g),
  agg AS (
    SELECT hrs.h,
      floor(coalesce((SELECT sum(extract(epoch FROM upper(x) - lower(x))) FROM unnest(wm.m * tstzmultirange(tstzrange(hrs.h, least(hrs.h + interval '1 hour', n)))) x), 0))::bigint AS open_s,
      floor(greatest(0, extract(epoch FROM least(hrs.h + interval '1 hour', n) - hrs.h)))::bigint AS span_s
    FROM hrs CROSS JOIN wm)
  SELECT jsonb_agg(jsonb_build_object('h', floor(extract(epoch FROM h))::bigint, 'open_s', open_s, 'span_s', span_s) ORDER BY h), sum(open_s), sum(span_s) INTO res, tot, span FROM agg;
  SELECT count(*) INTO wins FROM desk.fadm_bridge_policy WHERE enabled AND lease_until IS NOT NULL AND lease_until > b0 AND at <= n;
  RETURN jsonb_build_object('why', 'ok', 'hours', res, 'open_s', coalesce(tot, 0), 'span_s', coalesce(span, 0), 'windows', wins);
END $f$;

-- 2) CHECK RECORDS: the whole bridge record recomputed on demand ------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_check(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE cr boolean; rp boolean; ik jsonb; lg boolean; res text;
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  cr := desk.fadm_bridge_verify(); rp := desk.fadm_bridge_reply_verify(); ik := desk.fadm_bridge_intake_verify(); lg := desk.fadm_ledger_verify();
  res := CASE WHEN cr AND rp AND lg AND (ik ->> 'bad')::bigint = 0 THEN 'ok' ELSE 'broken' END;
  PERFORM pg_advisory_xact_lock(hashtextextended('bridge.check.' || p_actor::text, 0));
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.check' AND actor = p_actor AND ts > clock_timestamp() - interval '30 seconds') THEN
    PERFORM desk.fadm_audit(p_actor, 'bridge.check', jsonb_build_object('result', res));
  END IF;
  RETURN jsonb_build_object('why', 'ok', 'result', res, 'checked_at', floor(extract(epoch FROM clock_timestamp()))::bigint,
    'crossings', jsonb_build_object('ok', cr, 'rows', (SELECT count(*) FROM desk.fadm_bridge_crossing)),
    'replies', jsonb_build_object('ok', rp, 'rows', (SELECT count(*) FROM desk.fadm_bridge_reply)),
    'intake', jsonb_build_object('ok', (ik ->> 'bad')::bigint = 0, 'rows', (ik ->> 'rows')::bigint),
    'ledger', jsonb_build_object('ok', lg));
END $f$;

-- 3) THE SIDEBAR BADGE ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_badge(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE n timestamptz := clock_timestamp(); o bigint; br bigint;
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  WITH c AS (
    SELECT e.created_at, e.priority, (SELECT v.kind FROM desk.fadm_escalation_event v WHERE v.case_id = e.id ORDER BY v.id DESC LIMIT 1) AS st
    FROM desk.fadm_bridge_intake i JOIN desk.fadm_escalation e ON e.case_no = i.case_no
    WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_test_case tc WHERE tc.case_no = i.case_no))
  SELECT count(*) FILTER (WHERE st NOT IN ('closed', 'decided', 'returned')),
         count(*) FILTER (WHERE st NOT IN ('closed', 'decided', 'returned') AND n > created_at + make_interval(mins => desk.fadm_escalation_target_min(priority))) INTO o, br FROM c;
  RETURN jsonb_build_object('why', 'ok', 'open', coalesce(o, 0), 'breached', coalesce(br, 0), 'window_open', desk.fadm_bridge_on());
END $f$;

-- RULE 52 (S): the bar is built from the append-only policy rows; this door gives the RFC 9162 Merkle tree head (MTH, leaf 0x00 / node 0x01 via desk.bridge_mth) over the first p_size rows, each leaf = SHA-256 of a domain-separated, length-prefixed row text, so a head that was written down once can later prove no row was changed, dropped or inserted before it (same method as the reply record in AD54).
CREATE OR REPLACE FUNCTION desk.fadm_bridge_policy_root(p_size bigint) RETURNS bytea LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE leaves bytea[];
BEGIN
  IF p_size IS NULL OR p_size < 1 OR p_size > 50000 THEN RETURN NULL; END IF;
  SELECT array_agg(sha256(convert_to('anexomail.desk.bridge.policy.v1' || chr(31) || length(t)::text || ':' || t, 'UTF8')) ORDER BY id) INTO leaves
  FROM (SELECT id, id::text || '|' || enabled::text || '|' || set_by::text || '|' || (extract(epoch FROM at) * 1000000)::bigint::text || '|' || coalesce((extract(epoch FROM lease_until) * 1000000)::bigint::text, '-') AS t FROM desk.fadm_bridge_policy ORDER BY id LIMIT p_size) x;
  IF coalesce(array_length(leaves, 1), 0) <> p_size THEN RETURN NULL; END IF;
  RETURN desk.bridge_mth(leaves);
END $f$;
REVOKE ALL ON FUNCTION desk.fadm_bridge_policy_root(bigint) FROM PUBLIC;

REVOKE ALL ON FUNCTION desk.fadm_bridge_avail(uuid), desk.fadm_bridge_check(uuid), desk.fadm_bridge_badge(uuid) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN GRANT EXECUTE ON FUNCTION desk.fadm_bridge_avail(uuid), desk.fadm_bridge_check(uuid), desk.fadm_bridge_badge(uuid) TO desk_app; END IF; END $g$;

-- SELFTEST (rolled back; P0BF7 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad58_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD58 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; o2 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  k text := 'bridge-key-58'; fp bytea := sha256(convert_to('fp58-' || sfx, 'UTF8')); r jsonb; a jsonb; c0 bigint; ok boolean; cn text;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o58-' || sfx || '@selftest.invalid', 'AD58 Owner', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a58-' || sfx || '@selftest.invalid', 'AD58 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  -- a stranger gets nothing from any of the three doors
  IF desk.fadm_bridge_avail(gen_random_uuid()) ->> 'why' = 'ok' OR desk.fadm_bridge_check(gen_random_uuid()) ->> 'why' = 'ok' OR desk.fadm_bridge_badge(gen_random_uuid()) ->> 'why' = 'ok' THEN RAISE EXCEPTION 'no refusal'; END IF;
  PERFORM pg_temp.ad58_ok(desk.fadm_bridge_avail(gen_random_uuid()) ->> 'why' = 'not_staff' AND desk.fadm_bridge_check(gen_random_uuid()) ->> 'why' = 'not_staff' AND desk.fadm_bridge_badge(gen_random_uuid()) ->> 'why' = 'not_staff', 'a stranger is refused by all three doors');
  -- the bar: always 24 buckets, oldest first, no secret word, open seconds never above the observed seconds; a new window supersedes an older one at its own time
  a := desk.fadm_bridge_avail(o2);
  PERFORM pg_temp.ad58_ok(a ->> 'why' = 'ok' AND jsonb_array_length(a -> 'hours') = 24, 'the bar has 24 hourly buckets');
  PERFORM pg_temp.ad58_ok((SELECT bool_and((x ->> 'open_s')::bigint <= (x ->> 'span_s')::bigint AND (x ->> 'open_s')::bigint >= 0) FROM jsonb_array_elements(a -> 'hours') x), 'a bucket never shows more open time than time that has passed');
  PERFORM pg_temp.ad58_ok((SELECT bool_and((a -> 'hours' -> i ->> 'h')::bigint < (a -> 'hours' -> (i + 1) ->> 'h')::bigint) FROM generate_series(0, 22) i), 'the buckets run oldest first');
  PERFORM pg_temp.ad58_ok(a::text NOT LIKE '%touch%' AND a::text NOT LIKE '%key_fp%' AND a::text NOT LIKE '%fingerprint%' AND a::text NOT LIKE '%signature%', 'no key, touch or signature word leaves the bar door');
  -- open a one hour window: the current bucket shows open time, the total grows, a window is counted
  PERFORM pg_temp.ad58_ok(desk.fadm_bridge_key_register(o, k, fp) ->> 'why' = 'ok' AND desk.fadm_bridge_lease_open(o, 60, fp, sha256(convert_to('t58-' || sfx, 'UTF8'))) ->> 'why' = 'ok', 'a window is open');
  r := desk.fadm_bridge_avail(o2);
  PERFORM pg_temp.ad58_ok((r ->> 'windows')::bigint >= 1, 'an open window is counted as a window');
  PERFORM pg_temp.ad58_ok((r ->> 'open_s')::bigint <= (r ->> 'span_s')::bigint AND (r ->> 'open_s')::bigint >= 0, 'the total open time never passes the time that has passed');
  PERFORM pg_temp.ad58_ok((r -> 'hours' -> 23 ->> 'span_s')::bigint BETWEEN 0 AND 3600, 'the newest bucket only counts the time that has passed');
  -- the check: all four chains true now, one audit line per member per 30 seconds
  r := desk.fadm_bridge_check(o2);
  PERFORM pg_temp.ad58_ok(r ->> 'why' = 'ok' AND r ->> 'result' = 'ok' AND (r -> 'crossings' ->> 'ok')::boolean AND (r -> 'replies' ->> 'ok')::boolean AND (r -> 'intake' ->> 'ok')::boolean AND (r -> 'ledger' ->> 'ok')::boolean, 'all four records recompute true');
  PERFORM pg_temp.ad58_ok((r -> 'crossings' ->> 'rows')::bigint >= 0 AND (r ->> 'checked_at')::bigint > 0, 'row counts and the time are shown with the result');
  c0 := (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.check' AND actor = o2);
  PERFORM desk.fadm_bridge_check(o2); PERFORM desk.fadm_bridge_check(o2);
  PERFORM pg_temp.ad58_ok(c0 = 1 AND (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.check' AND actor = o2) = 1, 'one ledger line per member per 30 seconds');
  PERFORM pg_temp.ad58_ok(desk.fadm_ledger_verify(), 'the ledger chain recomputes after the check line');
  ok := false; BEGIN UPDATE desk.fadm_ledger SET kind = 'x' WHERE kind = 'bridge.check'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad58_ok(ok, 'the check line cannot be edited');
  -- REFUSAL TEST: a tampered policy row is refused (append only), so the bar cannot be rewritten
  ok := false; BEGIN UPDATE desk.fadm_bridge_policy SET lease_until = lease_until + interval '1 day'; EXCEPTION WHEN OTHERS THEN ok := true; END;
  PERFORM pg_temp.ad58_ok(ok, 'the history behind the bar cannot be edited');
  -- the badge: counts a real case, leaves a TEST- case out, shows the window state
  r := desk.fadm_bridge_escalate(sha256(convert_to('a58' || sfx, 'UTF8')), k, clock_timestamp(), 'rq58' || substr(sfx, 1, 18), 'company-real-' || substr(sfx, 1, 8), 'other', 'urgent', '');
  cn := r ->> 'case_no';
  PERFORM pg_temp.ad58_ok(r ->> 'why' = 'ok' AND cn IS NOT NULL, 'a real escalation makes a case');
  PERFORM desk.fadm_bridge_escalate(sha256(convert_to('b58' || sfx, 'UTF8')), k, clock_timestamp(), 'rt58' || substr(sfx, 1, 18), 'TEST-' || substr(sfx, 1, 8), 'other', 'normal', '');
  r := desk.fadm_bridge_badge(o2);
  PERFORM pg_temp.ad58_ok((r ->> 'open')::bigint >= 1 AND (r ->> 'breached')::bigint >= 0 AND (r ->> 'window_open')::boolean, 'the badge counts the real case and shows the open window');
  PERFORM pg_temp.ad58_ok(r = desk.fadm_bridge_badge(o2) AND (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.badge') = 0, 'the badge is polled and writes nothing');
  PERFORM pg_temp.ad58_ok(r::text NOT LIKE '%company%' AND r::text NOT LIKE '%case_no%', 'the badge carries numbers only, no case text');
  PERFORM desk.fadm_bridge_lease_close(o, sha256(convert_to('c58' || sfx, 'UTF8')));
  PERFORM pg_temp.ad58_ok(NOT (desk.fadm_bridge_badge(o2) ->> 'window_open')::boolean, 'a closed window shows closed on the badge');
  -- his live look 2 Dec: a CLOSED link showed 23.6 open hours (least() skipped the NULL lease). After the close the open total must stand still while time passes.
  PERFORM set_config('ad58.t0', (desk.fadm_bridge_avail(o2) ->> 'open_s'), true);
  PERFORM pg_sleep(2.2);
  PERFORM pg_temp.ad58_ok((desk.fadm_bridge_avail(o2) ->> 'open_s')::bigint - current_setting('ad58.t0')::bigint <= 0, 'after the close the open time stands still (a closed or lease-less row is never counted)');
  -- RULE 52 Merkle head over the policy rows: a size that does not exist is refused, the head of size 1 is the leaf, a later row changes the head, the same size gives the same head
  PERFORM pg_temp.ad58_ok(desk.fadm_bridge_policy_root(0) IS NULL AND desk.fadm_bridge_policy_root((SELECT count(*) + 1 FROM desk.fadm_bridge_policy)) IS NULL, 'a Merkle head for a size that does not exist is refused');
  PERFORM pg_temp.ad58_ok(desk.fadm_bridge_policy_root((SELECT count(*) FROM desk.fadm_bridge_policy)) = desk.fadm_bridge_policy_root((SELECT count(*) FROM desk.fadm_bridge_policy)) AND octet_length(desk.fadm_bridge_policy_root((SELECT count(*) FROM desk.fadm_bridge_policy))) = 32, 'the policy Merkle head is 32 bytes and repeatable');
  PERFORM pg_temp.ad58_ok(desk.fadm_bridge_policy_root((SELECT count(*) FROM desk.fadm_bridge_policy) - 1) IS DISTINCT FROM desk.fadm_bridge_policy_root((SELECT count(*) FROM desk.fadm_bridge_policy)), 'one more row changes the head (an inserted or dropped row is seen)');
  RAISE EXCEPTION 'AD58 selftest passed, rolling back' USING ERRCODE = 'P0BF7';
EXCEPTION WHEN SQLSTATE 'P0BF7' THEN RAISE NOTICE 'AD58 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
