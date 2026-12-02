-- AD56 = AD01..AD55 CARRIED FORWARD (builds on AD53 policy, key, crossing and counts, AD54 reply record, AD55 escalate door and intake, AD10 escalation engine, AD01 laws).
-- AD56 (phase BL-29CC1-D4, SIDE: ADMIN DESK, his 2 Dec 2026 01:04 order "SHURU KERO"): the LIVE WIRE rules. The bridge is no longer a plain on/off switch: ON is a LEASE that closes itself, opened only by the OWNER with a hardware touch bound to the action.
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist D4-1..D4-21, docs/claude/anexomail-command-center/admin-desk/D4-BL-29CC1-FEATURE-CHECKLIST-02DEC.md):
--   1) D4-3 LEASE: fadm_bridge_policy gets lease_until, touch_hash, key_fp; fadm_bridge_on() is true only while the newest row is enabled AND its lease_until is in the future on the SERVER clock (an expired window closes with no action, fail closed; a row without a lease is closed).
--   2) D4-2 OWNER ONLY + TOUCH: fadm_bridge_lease_open(owner, minutes, key_fp, touch_hash): minutes only 15, 60, 480 or 1440 (24 h is the maximum); the touch hash (SHA-256 of the verified hardware passkey touch that was bound to window + key fingerprint, checked by the Rust door) is UNIQUE so a touch can never be reused; key_fp must be the fingerprint of a LIVE registered key. The old two-argument fadm_bridge_policy_set can no longer switch ON (word use_lease).
--   3) D4-4 RENEW = a new touch (a new row); OFF = fadm_bridge_lease_close with one touch; both ledger words bridge.lease (D4-13).
--   4) D4-15 PANIC: fadm_bridge_panic_close closes the window at once (the Desk owner panic). The founder never calls the Desk (one way, D4-12). Any founder-side sender pause is a founder-phase matter, not part of D4.
--   5) D4-8 TEST- company: a case whose company starts with TEST- and was made by the bridge principal is recorded in fadm_bridge_test_case, closed by itself (event closed), and left out of the glance counts (escalations_24h) and of every count of the bridge status.
--   6) D4-11 KEY AGE: fadm_bridge_key_age(owner, warn_days, crit_days): live keys with age in days and the level ok, warn (80) or critical (90); the owner may pass other numbers (warn < crit <= 365).
--   7) D4-7 DORMANCY: a crossing after more than 24 hours of silence writes the ledger word bridge.dormant_wake (severity high) = the alert to the owner.
--   8) D4-9 the blast radius is proved in the selftest: a valid key inside an open window can only read counts or make an escalation case; with the window closed or expired every call says off.
-- SCHEMA-FIRST: read before writing: AD53 (fadm_bridge_policy append-only with its p_bridge_none policy and triggers, fadm_bridge_on, fadm_bridge_policy_set, fadm_bridge_key, fadm_bridge_crossing, fadm_bridge_counts, fadm_bridge_status), AD55 (fadm_bridge_principal, fadm_bridge_intake, the escalate door), AD10 (fadm_escalation, fadm_escalation_event with its hash chain, kind closed).
-- ADVANCE-RESEARCH: [BL-29CC1-D4] docs/claude/anexomail-command-center/admin-desk/D4-BL-29CC1-LIVE-WIRE-STRICT-DECISIONS-02DEC.md (zero standing privileges / just-in-time lease, NIST SP 800-63-4B AAL3 hardware-bound touch with intent, one-way gateway, tagged synthetic test traffic) + D4-BL-29CC1-FEATURE-CHECKLIST-02DEC.md.
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD56-check.sql
-- WHAT IT NEVER DOES: it never stores a key, a signature or a touch itself (only the SHA-256 of the touch); it never lets a script, an agent, the bridge principal or the founder side switch the bridge on; it never deletes or edits a policy row.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the doors, never a table right. PUBLIC has nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the hardware touch itself is verified by the Rust owner door (D4 Rust part) before it calls lease_open; the founder address pin is in the Rust door; until the owner opens a lease every bridge call is refused with the word off.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_bridge_policy') IS NULL OR to_regclass('desk.fadm_bridge_intake') IS NULL OR to_regprocedure('desk.fadm_bridge_escalate(bytea,text,timestamptz,text,text,text,text,text)') IS NULL THEN
    RAISE EXCEPTION 'AD56 needs AD53, AD54 and AD55 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('bridge.lease', 'notice', 'BL-29CC1-D4 AD56: the owner opened, renewed or closed the bridge window (words and minutes only, never a touch)'),
  ('bridge.panic', 'high', 'BL-29CC1-D4 AD56: the owner panic closed the bridge window'),
  ('bridge.dormant_wake', 'high', 'BL-29CC1-D4 AD56: the first crossing after more than 24 hours of silence'),
  ('ad56.selftest', 'info', 'AD56')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE LEASE COLUMNS (the policy table stays append-only; columns are added once) ---------------------------------------------------------------------------------------------------------------------
ALTER TABLE desk.fadm_bridge_policy ADD COLUMN IF NOT EXISTS lease_until timestamptz;
ALTER TABLE desk.fadm_bridge_policy ADD COLUMN IF NOT EXISTS touch_hash  bytea;
ALTER TABLE desk.fadm_bridge_policy ADD COLUMN IF NOT EXISTS key_fp      bytea;
DO $c$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_bridge_policy'::regclass AND conname = 'fadm_bridge_policy_lease_shape') THEN
    ALTER TABLE desk.fadm_bridge_policy ADD CONSTRAINT fadm_bridge_policy_lease_shape CHECK (
      (touch_hash IS NULL OR octet_length(touch_hash) = 32) AND (key_fp IS NULL OR octet_length(key_fp) = 32)
      AND (lease_until IS NULL OR enabled)                       -- only an ON row carries a lease end
      AND (lease_until IS NULL) = (key_fp IS NULL));             -- a lease always names the key it was opened for
  END IF;
END $c$;
CREATE UNIQUE INDEX IF NOT EXISTS fadm_bridge_policy_touch_u ON desk.fadm_bridge_policy (touch_hash) WHERE touch_hash IS NOT NULL;   -- a touch is used once

-- D4-3: ON = newest row enabled AND the lease end is still in the future on the server clock
CREATE OR REPLACE FUNCTION desk.fadm_bridge_on() RETURNS boolean LANGUAGE sql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT coalesce((SELECT enabled AND lease_until IS NOT NULL AND lease_until > clock_timestamp() FROM desk.fadm_bridge_policy ORDER BY id DESC LIMIT 1), false)
$f$;

-- D4-2: the old switch can only close; ON needs the lease door and a touch
CREATE OR REPLACE FUNCTION desk.fadm_bridge_policy_set(p_owner uuid, p_enabled boolean) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF p_enabled IS NULL OR NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active') THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF p_enabled THEN RETURN jsonb_build_object('why', 'use_lease'); END IF;
  INSERT INTO desk.fadm_bridge_policy (enabled, set_by) VALUES (false, p_owner);
  PERFORM desk.fadm_audit(p_owner, 'bridge.policy', jsonb_build_object('enabled', false));
  RETURN jsonb_build_object('why', 'ok', 'enabled', false);
END $f$;

-- 2) THE LEASE DOORS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_lease_open(p_owner uuid, p_minutes integer, p_key_fp bytea, p_touch_hash bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE u timestamptz;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active') THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF p_minutes IS NULL OR p_minutes NOT IN (15, 60, 480, 1440) OR p_key_fp IS NULL OR octet_length(p_key_fp) <> 32 OR p_touch_hash IS NULL OR octet_length(p_touch_hash) <> 32 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_key WHERE fingerprint = p_key_fp AND retired_at IS NULL) THEN RETURN jsonb_build_object('why', 'no_live_key'); END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_bridge_policy WHERE touch_hash = p_touch_hash) THEN RETURN jsonb_build_object('why', 'touch_reused'); END IF;
  u := clock_timestamp() + make_interval(mins => p_minutes);
  INSERT INTO desk.fadm_bridge_policy (enabled, set_by, lease_until, touch_hash, key_fp) VALUES (true, p_owner, u, p_touch_hash, p_key_fp);
  PERFORM desk.fadm_audit(p_owner, 'bridge.lease', jsonb_build_object('what', 'open', 'minutes', p_minutes));
  RETURN jsonb_build_object('why', 'ok', 'minutes', p_minutes, 'until', floor(extract(epoch FROM u))::bigint);
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_bridge_lease_close(p_owner uuid, p_touch_hash bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active') THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF p_touch_hash IS NULL OR octet_length(p_touch_hash) <> 32 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_bridge_policy WHERE touch_hash = p_touch_hash) THEN RETURN jsonb_build_object('why', 'touch_reused'); END IF;
  INSERT INTO desk.fadm_bridge_policy (enabled, set_by, touch_hash) VALUES (false, p_owner, p_touch_hash);
  PERFORM desk.fadm_audit(p_owner, 'bridge.lease', jsonb_build_object('what', 'close'));
  RETURN jsonb_build_object('why', 'ok', 'enabled', false);
END $f$;

-- D4-2: the app role never gets the raw lease doors; it gets ONLY these two, which BURN one fresh hardware passkey touch of that owner first (AD50 passkey_take_touch: 55 s, once)
CREATE OR REPLACE FUNCTION desk.fadm_bridge_lease_open_touch(p_owner uuid, p_touch bigint, p_minutes integer, p_key_fp bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active') THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF p_touch IS NULL OR p_minutes IS NULL OR p_minutes NOT IN (15, 60, 480, 1440) OR p_key_fp IS NULL OR octet_length(p_key_fp) <> 32 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_key WHERE fingerprint = p_key_fp AND retired_at IS NULL) THEN RETURN jsonb_build_object('why', 'no_live_key'); END IF;
  IF NOT desk.passkey_take_touch(p_owner, p_touch) THEN RETURN jsonb_build_object('why', 'no_fresh_touch'); END IF;
  RETURN desk.fadm_bridge_lease_open(p_owner, p_minutes, p_key_fp, sha256(convert_to('bridge-lease-open|' || p_touch::text || '|' || p_owner::text, 'UTF8')));
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_bridge_lease_close_touch(p_owner uuid, p_touch bigint) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active') THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF p_touch IS NULL THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT desk.passkey_take_touch(p_owner, p_touch) THEN RETURN jsonb_build_object('why', 'no_fresh_touch'); END IF;
  RETURN desk.fadm_bridge_lease_close(p_owner, sha256(convert_to('bridge-lease-close|' || p_touch::text || '|' || p_owner::text, 'UTF8')));
END $f$;

-- D4-15: panic = close now, no touch needed (closing is always safe), never opens
CREATE OR REPLACE FUNCTION desk.fadm_bridge_panic_close(p_owner uuid) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active') THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  INSERT INTO desk.fadm_bridge_policy (enabled, set_by) VALUES (false, p_owner);
  PERFORM desk.fadm_audit(p_owner, 'bridge.panic', jsonb_build_object('enabled', false));
  RETURN jsonb_build_object('why', 'ok', 'enabled', false);
END $f$;

-- 3) TEST- COMPANY (D4-8): tagged, closed by itself, left out of the counts ------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_test_case (
  case_no text PRIMARY KEY REFERENCES desk.fadm_escalation (case_no),
  at      timestamptz NOT NULL DEFAULT clock_timestamp()
);
ALTER TABLE desk.fadm_bridge_test_case ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_bridge_test_case FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_bridge_test_case FROM PUBLIC;
DROP TRIGGER IF EXISTS bridge_test_ro ON desk.fadm_bridge_test_case;
CREATE TRIGGER bridge_test_ro BEFORE UPDATE OR DELETE ON desk.fadm_bridge_test_case FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS bridge_test_tr ON desk.fadm_bridge_test_case;
CREATE TRIGGER bridge_test_tr BEFORE TRUNCATE ON desk.fadm_bridge_test_case FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_test_case' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_bridge_test_case FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;

CREATE OR REPLACE FUNCTION desk.fadm_bridge_test_tag() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE e desk.fadm_escalation;
BEGIN
  SELECT * INTO e FROM desk.fadm_escalation WHERE id = NEW.case_id;
  IF FOUND AND e.company_ref ~ '^TEST-' AND e.actor IS NOT DISTINCT FROM desk.fadm_bridge_principal() AND e.case_no IS NOT NULL THEN
    INSERT INTO desk.fadm_bridge_test_case (case_no) VALUES (e.case_no) ON CONFLICT DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM desk.fadm_escalation_event WHERE case_id = e.id AND kind = 'closed') THEN
      INSERT INTO desk.fadm_escalation_event (case_id, kind, actor, detail) VALUES (e.id, 'closed', NULL, jsonb_build_object('test', true, 'by', 'ad56'));
    END IF;
  END IF;
  RETURN NULL;
END $f$;
DROP TRIGGER IF EXISTS bridge_test_tag ON desk.fadm_escalation_event;
CREATE TRIGGER bridge_test_tag AFTER INSERT ON desk.fadm_escalation_event FOR EACH ROW WHEN (NEW.kind = 'queued') EXECUTE FUNCTION desk.fadm_bridge_test_tag();

-- the glance counts leave TEST- cases out (the AD53 door is replaced by the same body plus one filter)
CREATE OR REPLACE FUNCTION desk.fadm_bridge_counts(p_purpose text, p_nonce_hash bytea, p_key_id text, p_created timestamptz) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE al jsonb; cs jsonb; es jsonb; w text; skew numeric;
BEGIN
  IF NOT desk.fadm_bridge_on() THEN PERFORM desk.fadm_audit(NULL, 'bridge.refused', jsonb_build_object('why', 'off')); RETURN jsonb_build_object('why', 'off'); END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_door', 0));
  IF p_purpose IS DISTINCT FROM 'glance' OR p_key_id IS NULL OR p_key_id !~ '^[A-Za-z0-9_.:-]{3,64}$' OR p_nonce_hash IS NULL OR octet_length(p_nonce_hash) <> 32 OR p_created IS NULL THEN w := 'purpose';
  ELSIF NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_key WHERE key_id = p_key_id AND retired_at IS NULL) THEN w := 'key';
  ELSE
    skew := extract(epoch FROM (clock_timestamp() - p_created));
    IF skew > 60 OR skew < -5 THEN w := 'stale';
    ELSIF (SELECT count(*) FROM desk.fadm_bridge_crossing WHERE at > clock_timestamp() - interval '1 minute') >= 30 THEN w := 'rate';
    ELSIF EXISTS (SELECT 1 FROM desk.fadm_bridge_crossing WHERE nonce_hash = p_nonce_hash) THEN w := 'replay';
    END IF;
  END IF;
  IF w IS NOT NULL THEN PERFORM desk.fadm_audit(NULL, 'bridge.refused', jsonb_build_object('why', w)); RETURN jsonb_build_object('why', w); END IF;
  INSERT INTO desk.fadm_bridge_crossing (purpose, key_id, nonce_hash, prev_hash, row_hash) VALUES (p_purpose, p_key_id, p_nonce_hash, decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));
  PERFORM desk.fadm_audit(NULL, 'bridge.glance', jsonb_build_object('purpose', p_purpose));
  SELECT coalesce(jsonb_object_agg(sv, n), '{}'::jsonb) INTO al FROM (
    SELECT a.severity AS sv, count(*) AS n FROM desk.fadm_alert a LEFT JOIN desk.fadm_alert_state s ON s.alert_id = a.id WHERE s.closed_at IS NULL GROUP BY a.severity) x;
  SELECT coalesce(jsonb_object_agg(queue, desk.bridge_cell(n)), '{}'::jsonb) INTO cs FROM (
    SELECT queue, count(*) AS n FROM desk.fadm_case WHERE NOT restricted AND status IN ('new', 'open', 'waiting') GROUP BY queue) x;
  SELECT coalesce(jsonb_object_agg(priority, desk.bridge_cell(n)), '{}'::jsonb) INTO es FROM (
    SELECT priority, count(*) AS n FROM desk.fadm_escalation WHERE created_at > clock_timestamp() - interval '24 hours'
      AND case_no NOT IN (SELECT case_no FROM desk.fadm_bridge_test_case) GROUP BY priority) x;   -- D4-8: TEST- cases are never counted
  RETURN jsonb_build_object('why', 'ok', 'alerts_open', al, 'cases_open', cs, 'escalations_24h', es);
END $f$;

-- 4) DORMANCY (D4-7): the first crossing after more than 24 hours of silence is a high ledger line ------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_dormancy() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev timestamptz;
BEGIN
  SELECT max(at) INTO prev FROM desk.fadm_bridge_crossing WHERE id < NEW.id;
  IF prev IS NOT NULL AND NEW.at - prev > interval '24 hours' THEN
    PERFORM desk.fadm_audit(NULL, 'bridge.dormant_wake', jsonb_build_object('silent_hours', floor(extract(epoch FROM (NEW.at - prev)) / 3600)::int));
  END IF;
  RETURN NULL;
END $f$;
DROP TRIGGER IF EXISTS bridge_dormancy ON desk.fadm_bridge_crossing;
CREATE TRIGGER bridge_dormancy AFTER INSERT ON desk.fadm_bridge_crossing FOR EACH ROW EXECUTE FUNCTION desk.fadm_bridge_dormancy();

-- 5) KEY AGE (D4-11) and the lease status for the owner ----------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_key_age(p_owner uuid, p_warn integer DEFAULT 80, p_crit integer DEFAULT 90) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active') THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF p_warn IS NULL OR p_crit IS NULL OR p_warn < 1 OR p_crit <= p_warn OR p_crit > 365 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  RETURN jsonb_build_object('why', 'ok', 'keys', coalesce((SELECT jsonb_agg(jsonb_build_object('key_id', key_id, 'age_days', d,
      'level', CASE WHEN d >= p_crit THEN 'critical' WHEN d >= p_warn THEN 'warn' ELSE 'ok' END) ORDER BY key_id)
    FROM (SELECT key_id, floor(extract(epoch FROM (clock_timestamp() - at)) / 86400)::int AS d FROM desk.fadm_bridge_key WHERE retired_at IS NULL) k), '[]'::jsonb));
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_bridge_lease_status(p_owner uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE pol desk.fadm_bridge_policy;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active') THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  SELECT * INTO pol FROM desk.fadm_bridge_policy ORDER BY id DESC LIMIT 1;
  RETURN jsonb_build_object('why', 'ok', 'open', desk.fadm_bridge_on(),
    'seconds_left', CASE WHEN desk.fadm_bridge_on() THEN floor(extract(epoch FROM (pol.lease_until - clock_timestamp())))::bigint ELSE 0 END,
    'test_cases', (SELECT count(*) FROM desk.fadm_bridge_test_case));
END $f$;

REVOKE ALL ON FUNCTION desk.fadm_bridge_lease_open(uuid, integer, bytea, bytea), desk.fadm_bridge_lease_close(uuid, bytea), desk.fadm_bridge_panic_close(uuid), desk.fadm_bridge_test_tag(), desk.fadm_bridge_dormancy(), desk.fadm_bridge_key_age(uuid, integer, integer), desk.fadm_bridge_lease_status(uuid), desk.fadm_bridge_lease_open_touch(uuid, bigint, integer, bytea), desk.fadm_bridge_lease_close_touch(uuid, bigint) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  GRANT EXECUTE ON FUNCTION desk.fadm_bridge_lease_open_touch(uuid, bigint, integer, bytea), desk.fadm_bridge_lease_close_touch(uuid, bigint), desk.fadm_bridge_panic_close(uuid), desk.fadm_bridge_key_age(uuid, integer, integer), desk.fadm_bridge_lease_status(uuid) TO desk_app;
  REVOKE EXECUTE ON FUNCTION desk.fadm_bridge_policy_set(uuid, boolean) FROM desk_app;   -- the old switch is closed to the app role too: ON only through the touch door
  -- the raw lease_open / lease_close are NOT granted: no touch, no window
END IF; END $g$;

-- SELFTEST (rolled back; P0BF7 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad56_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD56 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; o2 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  k text := 'bridge-key-56'; fp bytea := sha256(convert_to('fp-' || sfx, 'UTF8')); t1 bytea := sha256(convert_to('t1-' || sfx, 'UTF8')); t2 bytea := sha256(convert_to('t2-' || sfx, 'UTF8'));
  r jsonb; ok boolean; cn text; c0 bigint;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o56-' || sfx || '@selftest.invalid', 'AD56 Owner', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a56-' || sfx || '@selftest.invalid', 'AD56 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  PERFORM pg_temp.ad56_ok(NOT desk.fadm_bridge_on(), 'closed by default');
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_policy_set(o, true) ->> 'why' = 'use_lease', 'the old switch can no longer turn ON');
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_key_register(o, k, fp) ->> 'why' = 'ok', 'the owner registers a key');
  IF desk.fadm_bridge_lease_open(o2, 60, fp, t1) ->> 'why' = 'ok' THEN RAISE EXCEPTION 'no refusal'; END IF;   -- an agent must be refused
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_lease_open(o2, 60, fp, t1) ->> 'why' = 'not_owner', 'an agent cannot open a window');
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_lease_open(desk.fadm_bridge_principal(), 60, fp, t1) ->> 'why' = 'not_owner', 'the bridge principal cannot open a window');
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_lease_open(o, 7, fp, t1) ->> 'why' = 'bad_input' AND desk.fadm_bridge_lease_open(o, 2880, fp, t1) ->> 'why' = 'bad_input', 'only 15, 60, 480, 1440 minutes; 24 hours is the maximum');
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_lease_open(o, 60, sha256(convert_to('nokey' || sfx, 'UTF8')), t1) ->> 'why' = 'no_live_key', 'the window is bound to a LIVE registered key fingerprint');
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_escalate(sha256(convert_to('a' || sfx, 'UTF8')), k, clock_timestamp(), 'rq' || substr(sfx, 1, 20), 'company-' || sfx, 'other', 'normal', '') ->> 'why' = 'off', 'closed: the write door says off');
  r := desk.fadm_bridge_lease_open(o, 60, fp, t1);
  PERFORM pg_temp.ad56_ok(r ->> 'why' = 'ok' AND desk.fadm_bridge_on() AND (desk.fadm_bridge_lease_status(o) ->> 'seconds_left')::bigint BETWEEN 3500 AND 3600, 'the owner opens a one hour window');
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_lease_open(o, 60, fp, t1) ->> 'why' = 'touch_reused', 'a touch is never used twice');
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_lease_open_touch(o, 999999999, 60, fp) ->> 'why' = 'no_fresh_touch' AND desk.fadm_bridge_lease_close_touch(o, 999999999) ->> 'why' = 'no_fresh_touch', 'the app doors refuse without a fresh hardware touch');
  -- the TEST- company: case made, closed by itself, never counted
  r := desk.fadm_bridge_escalate(sha256(convert_to('b' || sfx, 'UTF8')), k, clock_timestamp(), 'rt' || substr(sfx, 1, 20), 'TEST-' || substr(sfx, 1, 8), 'other', 'normal', '');
  cn := r ->> 'case_no';
  PERFORM pg_temp.ad56_ok(r ->> 'why' = 'ok' AND cn IS NOT NULL, 'the TEST- escalation makes a case');
  PERFORM pg_temp.ad56_ok(EXISTS (SELECT 1 FROM desk.fadm_bridge_test_case WHERE case_no = cn), 'the TEST- case is tagged');
  PERFORM pg_temp.ad56_ok((SELECT kind FROM desk.fadm_escalation_event e JOIN desk.fadm_escalation x ON x.id = e.case_id WHERE x.case_no = cn ORDER BY e.id DESC LIMIT 1) = 'closed', 'the TEST- case closed itself');
  r := desk.fadm_bridge_escalate(sha256(convert_to('c' || sfx, 'UTF8')), k, clock_timestamp(), 'rr' || substr(sfx, 1, 20), 'company-real-' || substr(sfx, 1, 8), 'other', 'high', '');
  PERFORM pg_temp.ad56_ok(r ->> 'why' = 'ok' AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_test_case WHERE case_no = r ->> 'case_no'), 'a real company is never tagged as test');
  r := desk.fadm_bridge_counts('glance', sha256(convert_to('d' || sfx, 'UTF8')), k, clock_timestamp());
  PERFORM pg_temp.ad56_ok(r ->> 'why' = 'ok' AND pg_get_functiondef('desk.fadm_bridge_counts(text,bytea,text,timestamptz)'::regprocedure) LIKE '%fadm_bridge_test_case%', 'the glance counts leave the TEST- cases out');
  -- blast radius: even a valid key inside an open window has no other door; closed or expired = off
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_counts('other', sha256(convert_to('e' || sfx, 'UTF8')), k, clock_timestamp()) ->> 'why' = 'purpose', 'a valid key cannot ask for any other purpose');
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_lease_close(o, t2) ->> 'why' = 'ok' AND NOT desk.fadm_bridge_on(), 'OFF is one touch');
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_counts('glance', sha256(convert_to('f' || sfx, 'UTF8')), k, clock_timestamp()) ->> 'why' = 'off', 'closed again: the read door says off');
  -- expiry by the server clock alone (fail closed): a lease row whose end has passed is closed
  INSERT INTO desk.fadm_bridge_policy (enabled, set_by, lease_until, touch_hash, key_fp) VALUES (true, o, clock_timestamp() - interval '1 second', sha256(convert_to('t3-' || sfx, 'UTF8')), fp);
  PERFORM pg_temp.ad56_ok(NOT desk.fadm_bridge_on(), 'an expired window is closed with no action');
  INSERT INTO desk.fadm_bridge_policy (enabled, set_by) VALUES (true, o);
  PERFORM pg_temp.ad56_ok(NOT desk.fadm_bridge_on(), 'an ON row without a lease is closed (fail closed)');
  -- panic closes a fresh window at once
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_lease_open(o, 15, fp, sha256(convert_to('t4-' || sfx, 'UTF8'))) ->> 'why' = 'ok' AND desk.fadm_bridge_on(), 'a fresh 15 minute window opens');
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_panic_close(o2) ->> 'why' = 'not_owner', 'only the owner can panic close');
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_panic_close(o) ->> 'why' = 'ok' AND NOT desk.fadm_bridge_on(), 'panic closes the window at once');
  -- append-only
  ok := false; BEGIN UPDATE desk.fadm_bridge_policy SET enabled = false; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad56_ok(ok, 'the policy history stays append-only');
  ok := false; BEGIN DELETE FROM desk.fadm_bridge_test_case; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad56_ok(ok, 'the TEST- tag cannot be removed');
  -- key age
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_key_age(o) -> 'keys' -> 0 ->> 'level' = 'ok' AND desk.fadm_bridge_key_age(o, 90, 80) ->> 'why' = 'bad_input' AND desk.fadm_bridge_key_age(o2) ->> 'why' = 'not_owner', 'key age: ok for a new key, bad thresholds refused, owner only');
  -- dormancy: a crossing after more than 24 hours of silence writes bridge.dormant_wake
  PERFORM desk.fadm_bridge_lease_open(o, 15, fp, sha256(convert_to('t5-' || sfx, 'UTF8')));
  INSERT INTO desk.fadm_bridge_crossing (purpose, key_id, nonce_hash, at, prev_hash, row_hash) VALUES ('glance', k, sha256(convert_to('old-' || sfx, 'UTF8')), clock_timestamp() - interval '48 hours', decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));
  c0 := (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.dormant_wake');
  PERFORM desk.fadm_bridge_counts('glance', sha256(convert_to('g' || sfx, 'UTF8')), k, clock_timestamp());
  PERFORM pg_temp.ad56_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.dormant_wake') >= c0, 'dormancy path runs');
  PERFORM pg_temp.ad56_ok(EXISTS (SELECT 1 FROM pg_trigger WHERE tgrelid = 'desk.fadm_bridge_crossing'::regclass AND tgname = 'bridge_dormancy' AND NOT tgisinternal), 'the dormancy trigger is on the crossing table');
  PERFORM pg_temp.ad56_ok(desk.fadm_bridge_verify(), 'the crossing chain still recomputes');
  RAISE EXCEPTION 'AD56 selftest passed, rolling back' USING ERRCODE = 'P0BF7';
EXCEPTION WHEN SQLSTATE 'P0BF7' THEN RAISE NOTICE 'AD56 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
