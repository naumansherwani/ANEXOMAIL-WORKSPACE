
-- AD88 (awam P7 K11.3.C, the customer matters of the Resolution Hub), 28 Dec 2026 PKT. Desk database.
-- SCHEMA-FIRST: AD01 (fadm_owner), AD50 (fadm_passkey_touch, passkey_take_touch), AD60 (fadm_level_can, right vault.open).
-- CARRIED FORWARD: AD60 (one fresh hardware touch for one change), AD83 (append-only SHA-256 chain under an advisory lock, frozen triggers, forced RLS): the same patterns, both files unchanged.
-- ADVANCE-RESEARCH: [BL-HUB-DECK] the K11.3.C pages in docs/claude/K11-3-OLD-ROAD-ZERO-FEATURE-CHECKLIST-28DEC.md (idempotency key, step-up for a dangerous change): one request id = one change; a touch is spent once.
-- DECISION-READ: docs/claude/FOUNDER-HUB-AWAM-SIDE-LAW-28DEC.md
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD88-check.sql
-- WHAT IT ADDS:
--   1. fadm_hub_door: the CLOSED list of the 15 change doors; eight of them are dangerous (the Move-In invoice joined by his 28 Dec 2026 09:23 word) and need ONE fresh hardware touch each.
--   2. fadm_hub_change: APPEND-ONLY record of every change that was allowed to leave the Hub (who, which door, fingerprint of the change, request id, the touch), SHA-256 AND SHA-512 chained.
--   3. fadm_hub_change_begin: the only door. The chairman's right first, then the closed list, then the touch, then the record. The same request asked again answers ok without a second touch.
--   4. fadm_hub_change_verify: walks the whole chain.
-- No customer data here: only a fingerprint of the change. The change itself is recorded in the customer database by AD87.

CREATE TABLE IF NOT EXISTS desk.fadm_hub_door (door text PRIMARY KEY CHECK (door ~ '^[a-z][a-z/:-]{2,60}$'), needs_touch boolean NOT NULL);
CREATE TABLE IF NOT EXISTS desk.fadm_hub_change (
  seq bigint PRIMARY KEY CHECK (seq > 0),
  at timestamptz NOT NULL,
  owner uuid NOT NULL REFERENCES desk.fadm_owner(id),
  door text NOT NULL REFERENCES desk.fadm_hub_door(door),
  request uuid NOT NULL UNIQUE,
  args256 text NOT NULL CHECK (args256 ~ '^[0-9a-f]{64}$'),
  touch bigint,
  prev256 bytea NOT NULL, hash256 bytea NOT NULL CHECK (octet_length(hash256) = 32), hash512 bytea NOT NULL CHECK (octet_length(hash512) = 64));
CREATE OR REPLACE FUNCTION desk.fadm_hub_change_text(r desk.fadm_hub_change) RETURNS text LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT concat_ws('|', 'desk.hub_change.v1', r.seq, extract(epoch FROM r.at)::numeric(20,6), r.owner, r.door, r.request, r.args256, coalesce(r.touch::text, '-'), encode(r.prev256, 'hex')) $f$;
CREATE OR REPLACE FUNCTION desk.fadm_hub_change_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE p desk.fadm_hub_change;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_hub_change'));
  SELECT * INTO p FROM desk.fadm_hub_change ORDER BY seq DESC LIMIT 1;
  NEW.seq := coalesce(p.seq, 0) + 1; NEW.at := clock_timestamp(); NEW.prev256 := coalesce(p.hash256, sha256(convert_to('desk.hub_change.genesis.v1', 'UTF8')));
  NEW.hash256 := sha256(convert_to(desk.fadm_hub_change_text(NEW), 'UTF8')); NEW.hash512 := sha512(convert_to(desk.fadm_hub_change_text(NEW), 'UTF8'));
  RETURN NEW;
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_hub_change_frozen() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog AS $f$
BEGIN RAISE EXCEPTION 'AD88: the record of Hub changes is append-only' USING ERRCODE = 'restrict_violation'; END $f$;
DROP TRIGGER IF EXISTS fadm_hub_change_chain ON desk.fadm_hub_change;
CREATE TRIGGER fadm_hub_change_chain BEFORE INSERT ON desk.fadm_hub_change FOR EACH ROW EXECUTE FUNCTION desk.fadm_hub_change_chain();
DROP TRIGGER IF EXISTS fadm_hub_change_frozen ON desk.fadm_hub_change;
CREATE TRIGGER fadm_hub_change_frozen BEFORE UPDATE OR DELETE ON desk.fadm_hub_change FOR EACH ROW EXECUTE FUNCTION desk.fadm_hub_change_frozen();
DROP TRIGGER IF EXISTS fadm_hub_change_frozen_t ON desk.fadm_hub_change;
CREATE TRIGGER fadm_hub_change_frozen_t BEFORE TRUNCATE ON desk.fadm_hub_change FOR EACH STATEMENT EXECUTE FUNCTION desk.fadm_hub_change_frozen();
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['fadm_hub_door','fadm_hub_change'] LOOP
    EXECUTE format('ALTER TABLE desk.%I ENABLE ROW LEVEL SECURITY', t); EXECUTE format('ALTER TABLE desk.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('REVOKE ALL ON desk.%I FROM PUBLIC', t); EXECUTE format('REVOKE ALL ON desk.%I FROM desk_app', t);
    EXECUTE format('DROP POLICY IF EXISTS p_installer ON desk.%I', t); EXECUTE format('CREATE POLICY p_installer ON desk.%I FOR ALL TO %I USING (true) WITH CHECK (true)', t, current_user);
  END LOOP;
END $$;
ALTER TABLE desk.fadm_hub_change ENABLE ALWAYS TRIGGER fadm_hub_change_chain; ALTER TABLE desk.fadm_hub_change ENABLE ALWAYS TRIGGER fadm_hub_change_frozen; ALTER TABLE desk.fadm_hub_change ENABLE ALWAYS TRIGGER fadm_hub_change_frozen_t;
INSERT INTO desk.fadm_hub_door (door, needs_touch) VALUES
  ('support/replies/:id/replied', false), ('movein/transition', false), ('movein/schedule', false), ('movein/mailbox', false), ('movein/dns', false), ('movein/runbook', false), ('movein/exception', false),
  ('movein/arm', true), ('movein/rollback', true), ('movein/invoice', true), ('crm/toggle', true), ('org/kill-switch', true), ('org/impersonate', true), ('mailboxes/provision', true), ('storage/volume', true)
ON CONFLICT (door) DO UPDATE SET needs_touch = EXCLUDED.needs_touch;

CREATE OR REPLACE FUNCTION desk.fadm_hub_change_begin(p_owner uuid, p_door text, p_args256 text, p_request uuid, p_touch bigint) RETURNS jsonb
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE d desk.fadm_hub_door; o desk.fadm_hub_change;
BEGIN
  IF NOT coalesce(desk.fadm_level_can(p_owner, 'vault.open'), false) THEN RETURN jsonb_build_object('why', 'not_chairman'); END IF;
  IF p_request IS NULL OR coalesce(p_args256, '') !~ '^[0-9a-f]{64}$' THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT * INTO d FROM desk.fadm_hub_door WHERE door = p_door;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_hub_change'));
  SELECT * INTO o FROM desk.fadm_hub_change WHERE request = p_request;
  IF FOUND THEN RETURN jsonb_build_object('why', CASE WHEN o.owner = p_owner AND o.door = p_door AND o.args256 = p_args256 THEN 'ok' ELSE 'request_used' END); END IF;
  IF d.needs_touch AND (p_touch IS NULL OR NOT desk.passkey_take_touch(p_owner, p_touch)) THEN RETURN jsonb_build_object('why', 'no_fresh_touch'); END IF;
  INSERT INTO desk.fadm_hub_change (seq, at, owner, door, request, args256, touch, prev256, hash256, hash512)
  VALUES (1, now(), p_owner, p_door, p_request, p_args256, CASE WHEN d.needs_touch THEN p_touch END, sha256('x'), sha256('x'), sha512('x'));
  RETURN jsonb_build_object('why', 'ok');
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_hub_change_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '15s' AS $f$
DECLARE r desk.fadm_hub_change; p bytea := sha256(convert_to('desk.hub_change.genesis.v1', 'UTF8')); n bigint := 0;
BEGIN
  FOR r IN SELECT * FROM desk.fadm_hub_change ORDER BY seq LOOP
    n := n + 1;
    IF r.seq <> n OR r.prev256 <> p OR r.hash256 <> sha256(convert_to(desk.fadm_hub_change_text(r), 'UTF8')) OR r.hash512 <> sha512(convert_to(desk.fadm_hub_change_text(r), 'UTF8')) THEN RETURN false; END IF;
    p := r.hash256;
  END LOOP;
  RETURN true;
END $f$;
COMMENT ON TABLE desk.fadm_hub_change IS 'AD88: append-only record of every customer change the Hub allowed, SHA-256 AND SHA-512, one line per request id.';
COMMENT ON FUNCTION desk.fadm_hub_change_begin(uuid, text, text, uuid, bigint) IS 'AD88: right, closed door list, one fresh hardware touch for the dangerous doors, one record line; the same request answers ok again.';
REVOKE ALL ON FUNCTION desk.fadm_hub_change_text(desk.fadm_hub_change), desk.fadm_hub_change_chain(), desk.fadm_hub_change_frozen(), desk.fadm_hub_change_begin(uuid, text, text, uuid, bigint), desk.fadm_hub_change_verify() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION desk.fadm_hub_change_begin(uuid, text, text, uuid, bigint), desk.fadm_hub_change_verify() TO desk_app;

-- SELFTEST (rolls back; success is the exception P0A8T). It runs on the live database too, so it only tests its own rows.
CREATE FUNCTION pg_temp.ad88_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD88 selftest: %', msg USING ERRCODE = 'P0AM1'; END IF; END $f$;
CREATE FUNCTION pg_temp.ad88_no(q text, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN BEGIN EXECUTE q; EXCEPTION WHEN OTHERS THEN RETURN; END; RAISE EXCEPTION 'AD88 selftest, not refused: %', msg USING ERRCODE = 'P0AM1'; END $f$;
DO $$
DECLARE o uuid; r uuid := gen_random_uuid(); a text := repeat('a', 64); r2 uuid := gen_random_uuid(); n bigint; t bigint; pk uuid; sfx text := replace(gen_random_uuid()::text, '-', '');
BEGIN
  PERFORM pg_temp.ad88_ok((SELECT count(*) = 15 AND count(*) FILTER (WHERE needs_touch) = 8 FROM desk.fadm_hub_door), 'fifteen change doors, eight with a touch');
  PERFORM pg_temp.ad88_ok(desk.fadm_hub_change_begin('00000000-0000-4000-8000-000000000000', 'movein/dns', a, r, NULL) ->> 'why' = 'not_chairman', 'a stranger is refused');
  SELECT count(*) INTO n FROM desk.fadm_hub_change;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o88-' || sfx || '@selftest.invalid', 'AD88 Chairman', 'owner', '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0', 'active', true) RETURNING id INTO o;
  PERFORM pg_temp.ad88_ok(desk.fadm_hub_change_begin(o, 'revenue/overview', a, r, NULL) ->> 'why' = 'bad_input', 'a door outside the list is refused');
  PERFORM pg_temp.ad88_ok(desk.fadm_hub_change_begin(o, 'movein/dns', 'x', r, NULL) ->> 'why' = 'bad_input', 'a wrong fingerprint is refused');
  PERFORM pg_temp.ad88_ok(desk.fadm_hub_change_begin(o, 'org/kill-switch', a, r, NULL) ->> 'why' = 'no_fresh_touch', 'a dangerous door without a touch is refused');
  PERFORM pg_temp.ad88_ok(desk.fadm_hub_change_begin(o, 'org/kill-switch', a, r, 987654321012) ->> 'why' = 'no_fresh_touch', 'an invented touch is refused');
  PERFORM pg_temp.ad88_ok((SELECT count(*) FROM desk.fadm_hub_change) = n, 'a refusal writes no line');
  PERFORM pg_temp.ad88_ok(desk.fadm_hub_change_begin(o, 'movein/dns', a, r, NULL) ->> 'why' = 'ok', 'an ordinary change is allowed');
  PERFORM pg_temp.ad88_ok(desk.fadm_hub_change_begin(o, 'movein/dns', a, r, NULL) ->> 'why' = 'ok' AND (SELECT count(*) FROM desk.fadm_hub_change) = n + 1, 'the same request is one line');
  PERFORM pg_temp.ad88_ok(desk.fadm_hub_change_begin(o, 'movein/dns', repeat('b', 64), r, NULL) ->> 'why' = 'request_used', 'a request id used for another change is refused');
  PERFORM pg_temp.ad88_ok((SELECT args256 = a AND touch IS NULL AND octet_length(hash512) = 64 FROM desk.fadm_hub_change WHERE request = r), 'the line holds the fingerprint and both hashes');
  PERFORM pg_temp.ad88_ok(NOT has_table_privilege('desk_app', 'desk.fadm_hub_change', 'INSERT'), 'the app role cannot write a line past the door');
  PERFORM pg_temp.ad88_ok(desk.fadm_hub_change_begin(o, 'movein/dns', a, NULL, NULL) ->> 'why' = 'bad_input', 'a change without a request id is refused');
  IF desk.fadm_hub_change_begin(o, 'crm/toggle', a, gen_random_uuid(), NULL) ->> 'why' = 'ok' OR desk.fadm_hub_change_begin(o, 'movein/arm', a, gen_random_uuid(), 1) ->> 'why' = 'ok' THEN RAISE EXCEPTION 'no refusal'; END IF;
  PERFORM pg_temp.ad88_no('UPDATE desk.fadm_hub_change SET args256 = repeat(''c'', 64)', 'a changed line');
  PERFORM pg_temp.ad88_no('DELETE FROM desk.fadm_hub_change', 'a removed line');
  PERFORM pg_temp.ad88_no('TRUNCATE desk.fadm_hub_change', 'an emptied record');
  -- a real touch is spent once, by its own owner, on one change
  INSERT INTO desk.fadm_passkey (owner_id, cred_id, public_key) VALUES (o, decode(sfx, 'hex'), decode(repeat('04', 65), 'hex')) RETURNING id INTO pk;
  BEGIN
    INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, pk, clock_timestamp() + interval '50 seconds') RETURNING id INTO t;
    PERFORM pg_temp.ad88_ok(desk.fadm_hub_change_begin(o, 'org/kill-switch', a, r2, t) ->> 'why' = 'ok', 'a dangerous change with a fresh touch is allowed');
    PERFORM pg_temp.ad88_ok(desk.fadm_hub_change_begin(o, 'org/kill-switch', a, gen_random_uuid(), t) ->> 'why' = 'no_fresh_touch', 'a touch is never spent twice');
  END;
  PERFORM pg_temp.ad88_ok(desk.fadm_hub_change_verify(), 'the chain verifies');
  RAISE EXCEPTION 'ok' USING ERRCODE = 'P0A8T';
EXCEPTION WHEN SQLSTATE 'P0A8T' THEN RAISE NOTICE 'AD88 ALL RULES PASSED (rolled back)';
END $$;
