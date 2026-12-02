-- AD53 (phase BL-29CC1-D1, SIDE: ADMIN DESK, his 1 Dec 2026 19:29 order: contract + research + SQL = ONE phase). NEW file on top of AD01, AD02, AD07, AD10; none of them is edited.
-- ======================================================================================================================================================================================================
-- WHAT IT IS: the Desk's half of the ONE narrow bridge between the Founder side and the Admin Desk (CC1). The Desk stays its OWN security domain: the Founder may only ask for COUNTS through ONE closed door; every crossing is written FIRST.
-- AD53 = AD01..AD52 CARRIED FORWARD. WHAT AD53 ADDS:
--   1) desk.fadm_bridge_policy (append-only): the bridge is OFF until the OWNER switches it on (no row = off). Only an owner-role account may set it; every change is a ledger line.
--   2) desk.fadm_bridge_crossing (append-only, SHA-256 hash chain, advisory-locked): one row per crossing, written BEFORE any count is read. nonce_hash UNIQUE = a replayed one-time nonce can never produce a second answer.
--   3) desk.fadm_bridge_counts(purpose, nonce_hash, key_id): the ONE read door. Closed purpose word 'glance'. Returns COUNTS ONLY: open alerts per severity, open non-restricted cases per queue, escalations of the last 24 h per priority. Never a name, subject, address, company, body or id.
--   4) desk.fadm_bridge_verify(): re-computes the whole crossing chain; true only when no row was touched.
--   5) ledger words bridge.glance, bridge.refused, bridge.policy, bridge.key, ad53.selftest (closed detail: purpose word, outcome word, never a nonce or key).
--   6) desk.fadm_bridge_key (append-only, retire once): the REGISTERED bridge keys (key id + SHA-256 fingerprint of the public key, never the key itself). A call with an unregistered or retired key id is refused (RFC 9421 keyid). Only an owner registers or retires a key.
--   7) FRESHNESS (RFC 9421 'created'): the call carries its created time; older than 60 s or more than 5 s in the future = refused ('stale'). With the one-time nonce this closes replay both by memory and by clock.
--   8) RATE LIMIT: at most 30 accepted crossings per rolling minute, then 'rate' (a flooding Founder side or a stolen key cannot drain the Desk).
--   9) SMALL-CELL SUPPRESSION (privacy, k = 3): a case or escalation group of 1 or 2 is answered as the word "<3", never the number (statistical disclosure control: a count of one can identify a person). Alert counts are system signals and stay exact.
--  10) desk.fadm_bridge_status(owner): the owner's own read of the bridge (on/off, live keys, crossings in the last hour, refusals in the last hour, chain ok); counts and words only.
-- ADVANCE-RESEARCH: [BL-29CC1-D1] docs/claude/anexomail-command-center/admin-desk/ALL-PHASES-IN-ORDER-24NOV.md "BL-29CC1-D1 WEB SEARCH RESULT" + tech-contracts/CURRENT.md "BL-29CC1-D1 CLOSED CONTRACT": RFC 9421 HTTP Message Signatures + IETF WIMSE HTTP-signature draft (the Rust door D2 signs and verifies; the nonce is one-time), RFC 9162 style append-only hash chain (tamper evidence), RFC 9421 keyid + created freshness window, NIST SP 800-188 / small-cell suppression (k-anonymity style minimum group size), OWASP API4 resource consumption (rate limit), NIST SP 800-53 AC-4 information-flow control (one closed door, counts only), OWASP Logging (write the crossing before the effect), PostgreSQL practice: SECURITY DEFINER with pinned search_path, forced RLS, REVOKE PUBLIC, advisory transaction lock for the chain head, UNIQUE constraint as the replay guard.
-- SCHEMA-FIRST: read before writing: AD01 (fadm_owner role owner|agent, fadm_ledger + fadm_audit pattern, p_installer RLS), AD02 (fadm_ledger_kind closed list, fadm_alert severity), AD03 (fadm_alert_state status, closed_at), AD07 (fadm_case queue, status, restricted), AD10 (fadm_escalation priority, created_at), AD52 (the SECURITY DEFINER, p_*_none policy, append-only guard and selftest pattern copied here).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD53-check.sql
-- WHAT IT NEVER DOES: it never reads a restricted case, a mail, a name or a customer; it never lets the bridge write to any Desk table except its own crossing row; it never holds a key or a nonce (only their hash / id word).
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the counts door and the policy door only, never a table right. PUBLIC has nothing.
-- HONEST LIMITS: customers-by-state comes from the Control Plane census in Rust (D2), not from this file; the escalation INTAKE (a write from the Founder side) is D3 with its own bridge principal, not here.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_case') IS NULL OR to_regclass('desk.fadm_escalation') IS NULL OR to_regclass('desk.fadm_alert_state') IS NULL OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL OR to_regclass('desk.fadm_vault_open') IS NULL THEN
    RAISE EXCEPTION 'AD53 needs AD01, AD02, AD03, AD07, AD10 and AD52 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('bridge.glance', 'info', 'BL-29CC1-D1 AD53: the Founder side asked for the Desk counts through the one bridge door (purpose word only)'),
  ('bridge.refused', 'notice', 'BL-29CC1-D1 AD53: a bridge call was refused (closed reason word: off, replay, purpose)'),
  ('bridge.policy', 'notice', 'BL-29CC1-D1 AD53: the owner switched the bridge on or off (closed word only)'),
  ('bridge.key', 'notice', 'BL-29CC1-D1 AD53: the owner registered or retired a bridge key (key id only, never the key)'),
  ('ad53.selftest', 'info', 'AD53')
ON CONFLICT (kind) DO NOTHING;

-- 1) POLICY: append-only; no row = OFF ------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_policy (
  id      bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  enabled boolean NOT NULL,
  set_by  uuid NOT NULL REFERENCES desk.fadm_owner(id),
  at      timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE OR REPLACE FUNCTION desk.bridge_append_only() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$ BEGIN RAISE EXCEPTION 'bridge history is append-only' USING ERRCODE = 'insufficient_privilege'; END $f$;
ALTER TABLE desk.fadm_bridge_policy ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_bridge_policy FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_bridge_policy FROM PUBLIC;
DROP TRIGGER IF EXISTS bridge_policy_ro ON desk.fadm_bridge_policy;
CREATE TRIGGER bridge_policy_ro BEFORE UPDATE OR DELETE ON desk.fadm_bridge_policy FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS bridge_policy_tr ON desk.fadm_bridge_policy;
CREATE TRIGGER bridge_policy_tr BEFORE TRUNCATE ON desk.fadm_bridge_policy FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

-- 2) CROSSINGS: append-only hash chain ------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_crossing (
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  at         timestamptz NOT NULL DEFAULT clock_timestamp(),
  purpose    text NOT NULL CHECK (purpose IN ('glance')),
  key_id     text NOT NULL CHECK (key_id ~ '^[A-Za-z0-9_.:-]{3,64}$'),
  nonce_hash bytea NOT NULL CHECK (octet_length(nonce_hash) = 32),
  prev_hash  bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash   bytea NOT NULL CHECK (octet_length(row_hash) = 32)
);
CREATE UNIQUE INDEX IF NOT EXISTS fadm_bridge_crossing_nonce_uq ON desk.fadm_bridge_crossing (nonce_hash);
CREATE OR REPLACE FUNCTION desk.bridge_row_hash(p_prev bytea, p_at timestamptz, p_purpose text, p_key text, p_nonce bytea) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || convert_to(extract(epoch FROM p_at)::text || '|' || p_purpose || '|' || p_key, 'UTF8') || p_nonce)
$f$;
CREATE OR REPLACE FUNCTION desk.bridge_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_chain', 0));   -- one writer at the chain head
  SELECT row_hash INTO prev FROM desk.fadm_bridge_crossing ORDER BY id DESC LIMIT 1;
  NEW.prev_hash := coalesce(prev, decode(repeat('00', 32), 'hex'));
  NEW.at := clock_timestamp();
  NEW.row_hash := desk.bridge_row_hash(NEW.prev_hash, NEW.at, NEW.purpose, NEW.key_id, NEW.nonce_hash);
  RETURN NEW;
END $f$;
ALTER TABLE desk.fadm_bridge_crossing ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_bridge_crossing FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_bridge_crossing FROM PUBLIC;
DROP TRIGGER IF EXISTS bridge_chain ON desk.fadm_bridge_crossing;
CREATE TRIGGER bridge_chain BEFORE INSERT ON desk.fadm_bridge_crossing FOR EACH ROW EXECUTE FUNCTION desk.bridge_chain();
DROP TRIGGER IF EXISTS bridge_cross_ro ON desk.fadm_bridge_crossing;
CREATE TRIGGER bridge_cross_ro BEFORE UPDATE OR DELETE ON desk.fadm_bridge_crossing FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS bridge_cross_tr ON desk.fadm_bridge_crossing;
CREATE TRIGGER bridge_cross_tr BEFORE TRUNCATE ON desk.fadm_bridge_crossing FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

-- 2b) KEYS: registered bridge keys (id + fingerprint only); a key may be retired once, never changed, never deleted ---------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_key (
  key_id        text PRIMARY KEY CHECK (key_id ~ '^[A-Za-z0-9_.:-]{3,64}$'),
  fingerprint   bytea NOT NULL CHECK (octet_length(fingerprint) = 32),
  registered_by uuid NOT NULL REFERENCES desk.fadm_owner(id),
  at            timestamptz NOT NULL DEFAULT clock_timestamp(),
  retired_at    timestamptz,
  retired_by    uuid REFERENCES desk.fadm_owner(id),
  CHECK ((retired_at IS NULL) = (retired_by IS NULL))
);
CREATE OR REPLACE FUNCTION desk.bridge_key_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
BEGIN
  IF TG_OP = 'DELETE' THEN RAISE EXCEPTION 'bridge keys are never deleted' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF OLD.retired_at IS NOT NULL OR NEW.retired_at IS NULL OR (NEW.key_id, NEW.fingerprint, NEW.registered_by, NEW.at) IS DISTINCT FROM (OLD.key_id, OLD.fingerprint, OLD.registered_by, OLD.at) THEN
    RAISE EXCEPTION 'a bridge key may only be retired, once' USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $f$;
ALTER TABLE desk.fadm_bridge_key ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_bridge_key FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_bridge_key FROM PUBLIC;
DROP TRIGGER IF EXISTS bridge_key_ro ON desk.fadm_bridge_key;
CREATE TRIGGER bridge_key_ro BEFORE UPDATE OR DELETE ON desk.fadm_bridge_key FOR EACH ROW EXECUTE FUNCTION desk.bridge_key_guard();
DROP TRIGGER IF EXISTS bridge_key_tr ON desk.fadm_bridge_key;
CREATE TRIGGER bridge_key_tr BEFORE TRUNCATE ON desk.fadm_bridge_key FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_key' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_bridge_key FOR ALL USING (false) WITH CHECK (false);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_policy' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_bridge_policy FOR ALL USING (false) WITH CHECK (false);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_crossing' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_bridge_crossing FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;

-- 3) DOORS ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_on() RETURNS boolean LANGUAGE sql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT coalesce((SELECT enabled FROM desk.fadm_bridge_policy ORDER BY id DESC LIMIT 1), false)
$f$;

CREATE OR REPLACE FUNCTION desk.fadm_bridge_policy_set(p_owner uuid, p_enabled boolean) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF p_enabled IS NULL OR NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active') THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  INSERT INTO desk.fadm_bridge_policy (enabled, set_by) VALUES (p_enabled, p_owner);
  PERFORM desk.fadm_audit(p_owner, 'bridge.policy', jsonb_build_object('enabled', p_enabled));
  RETURN jsonb_build_object('why', 'ok', 'enabled', p_enabled);
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_bridge_key_register(p_owner uuid, p_key_id text, p_fingerprint bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active') THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF p_key_id IS NULL OR p_key_id !~ '^[A-Za-z0-9_.:-]{3,64}$' OR p_fingerprint IS NULL OR octet_length(p_fingerprint) <> 32 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_bridge_key WHERE key_id = p_key_id) THEN RETURN jsonb_build_object('why', 'exists'); END IF;
  INSERT INTO desk.fadm_bridge_key (key_id, fingerprint, registered_by) VALUES (p_key_id, p_fingerprint, p_owner);
  PERFORM desk.fadm_audit(p_owner, 'bridge.key', jsonb_build_object('what', 'registered', 'key_id', p_key_id));
  RETURN jsonb_build_object('why', 'ok');
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_bridge_key_retire(p_owner uuid, p_key_id text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active') THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  UPDATE desk.fadm_bridge_key SET retired_at = clock_timestamp(), retired_by = p_owner WHERE key_id = p_key_id AND retired_at IS NULL;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'no_live_key'); END IF;
  PERFORM desk.fadm_audit(p_owner, 'bridge.key', jsonb_build_object('what', 'retired', 'key_id', p_key_id));
  RETURN jsonb_build_object('why', 'ok');
END $f$;

-- small-cell suppression: a group of 1 or 2 is the word "<3", never the number
CREATE OR REPLACE FUNCTION desk.bridge_cell(p_n bigint) RETURNS jsonb LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE WHEN p_n BETWEEN 1 AND 2 THEN to_jsonb('<3'::text) ELSE to_jsonb(p_n) END
$f$;

-- THE ONE READ DOOR. Order: off? -> purpose/format? -> registered live key? -> fresh? -> rate? -> replay? -> WRITE THE CROSSING -> only then read the counts. Counts only, restricted cases never counted, small cells suppressed.
CREATE OR REPLACE FUNCTION desk.fadm_bridge_counts(p_purpose text, p_nonce_hash bytea, p_key_id text, p_created timestamptz) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE al jsonb; cs jsonb; es jsonb; w text; skew numeric;
BEGIN
  IF NOT desk.fadm_bridge_on() THEN PERFORM desk.fadm_audit(NULL, 'bridge.refused', jsonb_build_object('why', 'off')); RETURN jsonb_build_object('why', 'off'); END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_door', 0));   -- one call at a time through the door: the rate count and the replay check cannot race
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
  INSERT INTO desk.fadm_bridge_crossing (purpose, key_id, nonce_hash, prev_hash, row_hash) VALUES (p_purpose, p_key_id, p_nonce_hash, decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));   -- the chain trigger sets the real hashes
  PERFORM desk.fadm_audit(NULL, 'bridge.glance', jsonb_build_object('purpose', p_purpose));
  SELECT coalesce(jsonb_object_agg(sv, n), '{}'::jsonb) INTO al FROM (
    SELECT a.severity AS sv, count(*) AS n FROM desk.fadm_alert a LEFT JOIN desk.fadm_alert_state s ON s.alert_id = a.id WHERE s.closed_at IS NULL GROUP BY a.severity) x;
  SELECT coalesce(jsonb_object_agg(queue, desk.bridge_cell(n)), '{}'::jsonb) INTO cs FROM (
    SELECT queue, count(*) AS n FROM desk.fadm_case WHERE NOT restricted AND status IN ('new', 'open', 'waiting') GROUP BY queue) x;
  SELECT coalesce(jsonb_object_agg(priority, desk.bridge_cell(n)), '{}'::jsonb) INTO es FROM (
    SELECT priority, count(*) AS n FROM desk.fadm_escalation WHERE created_at > clock_timestamp() - interval '24 hours' GROUP BY priority) x;
  RETURN jsonb_build_object('why', 'ok', 'alerts_open', al, 'cases_open', cs, 'escalations_24h', es);
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_bridge_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE r record; prev bytea := decode(repeat('00', 32), 'hex');
BEGIN
  FOR r IN SELECT * FROM desk.fadm_bridge_crossing ORDER BY id LOOP
    IF r.prev_hash <> prev OR r.row_hash <> desk.bridge_row_hash(r.prev_hash, r.at, r.purpose, r.key_id, r.nonce_hash) THEN RETURN false; END IF;
    prev := r.row_hash;
  END LOOP;
  RETURN true;
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_bridge_status(p_owner uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active') THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  RETURN jsonb_build_object('why', 'ok', 'enabled', desk.fadm_bridge_on(),
    'live_keys', (SELECT count(*) FROM desk.fadm_bridge_key WHERE retired_at IS NULL),
    'crossings_1h', (SELECT count(*) FROM desk.fadm_bridge_crossing WHERE at > clock_timestamp() - interval '1 hour'),
    'refusals_1h', (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.refused' AND ts > clock_timestamp() - interval '1 hour'),
    'chain_ok', desk.fadm_bridge_verify());
END $f$;

REVOKE ALL ON FUNCTION desk.bridge_append_only(), desk.bridge_row_hash(bytea, timestamptz, text, text, bytea), desk.bridge_chain(), desk.fadm_bridge_on(), desk.fadm_bridge_policy_set(uuid, boolean), desk.fadm_bridge_counts(text, bytea, text, timestamptz), desk.fadm_bridge_verify(), desk.bridge_key_guard(), desk.bridge_cell(bigint), desk.fadm_bridge_key_register(uuid, text, bytea), desk.fadm_bridge_key_retire(uuid, text), desk.fadm_bridge_status(uuid) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  GRANT EXECUTE ON FUNCTION desk.fadm_bridge_counts(text, bytea, text, timestamptz), desk.fadm_bridge_policy_set(uuid, boolean), desk.fadm_bridge_verify(), desk.fadm_bridge_key_register(uuid, text, bytea), desk.fadm_bridge_key_retire(uuid, text), desk.fadm_bridge_status(uuid) TO desk_app;
END IF; END $g$;

-- SELFTEST (rolled back; P0BF5 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad53_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD53 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; o2 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  n1 bytea := sha256(convert_to('n1-' || sfx, 'UTF8')); n2 bytea := sha256(convert_to('n2-' || sfx, 'UTF8')); fp bytea := sha256(convert_to('fp-' || sfx, 'UTF8'));
  k text := 'bridge-key-1'; r jsonb; ok boolean; c0 bigint; i integer;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o53-' || sfx || '@selftest.invalid', 'AD53 Owner', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a53-' || sfx || '@selftest.invalid', 'AD53 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  c0 := (SELECT count(*) FROM desk.fadm_bridge_crossing);
  -- OFF by default, owner only
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_counts('glance', n1, k, clock_timestamp()) ->> 'why' = 'off', 'the bridge is OFF by default');
  PERFORM pg_temp.ad53_ok((SELECT count(*) FROM desk.fadm_bridge_crossing) = c0, 'an off call writes no crossing');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_policy_set(o2, true) ->> 'why' = 'not_owner', 'an agent cannot switch the bridge on');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_policy_set(o, true) ->> 'why' = 'ok' AND desk.fadm_bridge_on(), 'the owner switches it on');
  -- KEYS: an unregistered key is refused; only an owner registers; a retired key is refused
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_counts('glance', n1, k, clock_timestamp()) ->> 'why' = 'key', 'an unregistered key is refused');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_key_register(o2, k, fp) ->> 'why' = 'not_owner', 'an agent cannot register a key');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_key_register(o, k, decode('00', 'hex')) ->> 'why' = 'bad_input', 'a short fingerprint is refused');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_key_register(o, k, fp) ->> 'why' = 'ok', 'the owner registers a key');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_key_register(o, k, fp) ->> 'why' = 'exists', 'the same key id twice is refused');
  -- purpose / format
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_counts('everything', n1, k, clock_timestamp()) ->> 'why' = 'purpose', 'an unknown purpose is refused');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_counts('glance', decode('00', 'hex'), k, clock_timestamp()) ->> 'why' = 'purpose', 'a short nonce hash is refused');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_counts('glance', n1, k, NULL) ->> 'why' = 'purpose', 'a call without a created time is refused');
  -- FRESHNESS (RFC 9421 created)
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_counts('glance', n1, k, clock_timestamp() - interval '61 seconds') ->> 'why' = 'stale', 'an old created time is refused');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_counts('glance', n1, k, clock_timestamp() + interval '10 seconds') ->> 'why' = 'stale', 'a created time in the future is refused');
  -- a good call
  r := desk.fadm_bridge_counts('glance', n1, k, clock_timestamp());
  PERFORM pg_temp.ad53_ok(r ->> 'why' = 'ok' AND r ? 'alerts_open' AND r ? 'cases_open' AND r ? 'escalations_24h', 'a good call answers counts');
  PERFORM pg_temp.ad53_ok((SELECT count(*) FROM desk.fadm_bridge_crossing) = c0 + 1, 'the crossing row was written');
  PERFORM pg_temp.ad53_ok(NOT (r::text ~* '(@|subject|email|company|body)'), 'the answer carries counts only, no text fields');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_counts('glance', n2, k, clock_timestamp()) ->> 'why' = 'ok', 'a second nonce works');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_verify(), 'the crossing chain verifies');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_counts('glance', n1, k, clock_timestamp()) ->> 'why' = 'replay', 'the same nonce twice is a replay');
  -- SMALL-CELL SUPPRESSION
  PERFORM pg_temp.ad53_ok(desk.bridge_cell(0) = to_jsonb(0::bigint) AND desk.bridge_cell(1) = to_jsonb('<3'::text) AND desk.bridge_cell(2) = to_jsonb('<3'::text) AND desk.bridge_cell(3) = to_jsonb(3::bigint) AND desk.bridge_cell(250) = to_jsonb(250::bigint), 'groups of 1 and 2 are hidden, 0 and 3 or more are exact');
  -- RATE LIMIT: 30 accepted crossings a minute, the next is refused
  FOR i IN 1..40 LOOP
    r := desk.fadm_bridge_counts('glance', sha256(convert_to('r' || i || '-' || sfx, 'UTF8')), k, clock_timestamp());
    EXIT WHEN r ->> 'why' <> 'ok';
  END LOOP;
  PERFORM pg_temp.ad53_ok(r ->> 'why' = 'rate', 'the 31st crossing in a minute is refused');
  -- append-only
  ok := false; BEGIN UPDATE desk.fadm_bridge_crossing SET key_id = 'tampered-key' WHERE nonce_hash = n1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad53_ok(ok, 'a crossing row cannot be changed');
  ok := false; BEGIN DELETE FROM desk.fadm_bridge_crossing WHERE nonce_hash = n1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad53_ok(ok, 'a crossing row cannot be deleted');
  ok := false; BEGIN TRUNCATE desk.fadm_bridge_crossing; EXCEPTION WHEN insufficient_privilege OR feature_not_supported THEN ok := true; END;  -- feature_not_supported = a later table (AD54 reply) points at it with a foreign key, so the truncate is refused even earlier PERFORM pg_temp.ad53_ok(ok, 'the crossing table cannot be truncated');
  ok := false; BEGIN UPDATE desk.fadm_bridge_policy SET enabled = false; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad53_ok(ok, 'the policy history is append-only');
  ok := false; BEGIN UPDATE desk.fadm_bridge_key SET fingerprint = sha256('x'::bytea) WHERE key_id = k; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad53_ok(ok, 'a bridge key cannot be changed, only retired');
  ok := false; BEGIN DELETE FROM desk.fadm_bridge_key WHERE key_id = k; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad53_ok(ok, 'a bridge key cannot be deleted');
  -- STATUS door: owner only
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_status(o2) ->> 'why' = 'not_owner' AND desk.fadm_bridge_status(o) ->> 'why' = 'ok' AND (desk.fadm_bridge_status(o) ->> 'chain_ok')::boolean, 'the status door answers the owner only, chain ok');
  -- RETIRE: a retired key is refused, retire twice is refused
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_key_retire(o2, k) ->> 'why' = 'not_owner', 'an agent cannot retire a key');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_key_retire(o, k) ->> 'why' = 'ok' AND desk.fadm_bridge_key_retire(o, k) ->> 'why' = 'no_live_key', 'the owner retires a key once');
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_counts('glance', sha256(convert_to('n9-' || sfx, 'UTF8')), k, clock_timestamp()) ->> 'why' = 'key', 'a retired key is refused');
  -- OFF again
  PERFORM pg_temp.ad53_ok(desk.fadm_bridge_policy_set(o, false) ->> 'why' = 'ok' AND desk.fadm_bridge_counts('glance', sha256(convert_to('n8-' || sfx, 'UTF8')), k, clock_timestamp()) ->> 'why' = 'off', 'switched off again, the door refuses');
  PERFORM pg_temp.ad53_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind IN ('bridge.glance', 'bridge.refused', 'bridge.policy', 'bridge.key') AND ts > clock_timestamp() - interval '1 minute') >= 10, 'every call and change left a ledger line');
  -- refusal proof (the test must see a refusal; if a replayed nonce were answered, this raises)
  IF desk.fadm_bridge_counts('glance', n1, k, clock_timestamp()) ->> 'why' = 'ok' THEN RAISE EXCEPTION 'no refusal'; END IF;
  RAISE EXCEPTION 'AD53 selftest passed, rolling back' USING ERRCODE = 'P0BF5';
EXCEPTION WHEN SQLSTATE 'P0BF5' THEN RAISE NOTICE 'AD53 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
