-- AD83 (Hub phase BL-HUB-MOVEIN = M5 Managed Move-In card, R4-11), 21 Dec 2026 PKT. Desk database.
-- SCHEMA-FIRST: AD01 (fadm_owner, fadm_ledger + chain), AD02 (fadm_authorize, fadm_audit, fadm_unit_id, action customer.lookup), AD13 + AD14 + AD15 (the hourly hash-chained series pattern: advisory lock, frozen triggers, BRIN, chain verify, two-half door), AD82 cp.movein (the shape this file validates and stores).
-- CARRIED FORWARD: AD15 (fadm_deliv_begin / fadm_deliv_record / fadm_deliv_sample): the same two-half door, the same right, the same throttled ledger line and the same APPEND-ONLY SHA-256 chained hourly series; AD15 is not changed.
-- ADVANCE-RESEARCH: [BL-HUB-MOVEIN] Google Workspace Migrate monitor (a count per status), Zendesk SLA (the clock pauses while the customer is waited on): the door re-checks in the DATABASE that the steps add up to the open moves and that the waiting count equals the "theirs" of the steps, so a wrong number can never be stored; an hourly as-of history gives the card a real 24-hour line from day one.
-- DECISION-READ: docs/claude/MOVE-IN-SYSTEM-PLAN-24NOV.md
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD83-check.sql
-- WHAT IT ADDS:
--   1. fadm_movein_sample: APPEND-ONLY HOURLY series (as-of history) of the Move-In totals (own SHA-256 chain gapless under an advisory lock, forced RLS, frozen triggers, BRIN, one row per hour). desk_app has no right on it.
--   2. fadm_movein_valid(d): the PURE rule of a valid answer (closed outcome: true or false). 11 top keys, 12 steps, 6 slot months, 5 look keys, no negative number, steps 0..10 add up to the open moves, theirs adds up to the waiting count,
--      stuck never above ours, step 11 = handed over, slots left = total minus booked (never below zero), due this month never above booked, failing counts never above the open moves.
--   3. fadm_movein_begin(actor): the first half of the door. Only a person who may open a customer (customer.lookup on the Desk department) gets '{}', everyone else NULL. ONE ledger line (kind lookup.company, company "(managed move-in)") at most every ten minutes per person.
--   4. fadm_movein_record(actor, d): the second half. Re-checks the right and the rule, writes this hour once, returns the 24-hour line of open moves and a trend word (closed list: up, steady, down, unknown).
--   5. fadm_movein_chain_verify().
-- Counts only: no company, no address, no person, no money. Every helper is REVOKEd from PUBLIC. desk_app gets the two doors and the verify, never a table, never the writer.

CREATE TABLE IF NOT EXISTS desk.fadm_movein_sample (
  id          bigserial PRIMARY KEY,
  bucket      timestamptz NOT NULL UNIQUE CHECK (bucket = date_trunc('hour', bucket)),
  open_n      int NOT NULL CHECK (open_n >= 0),
  stuck_n     int NOT NULL CHECK (stuck_n >= 0),
  waiting_n   int NOT NULL CHECK (waiting_n >= 0),
  due_n       int NOT NULL CHECK (due_n >= 0),
  waitlist_n  int NOT NULL CHECK (waitlist_n >= 0),
  handed_n    int NOT NULL CHECK (handed_n >= 0),
  look_n      int NOT NULL CHECK (look_n >= 0),
  alarm_n     int NOT NULL CHECK (alarm_n >= 0),
  prev_hash   bytea NOT NULL DEFAULT sha256('x'::bytea),
  hash        bytea NOT NULL DEFAULT sha256('x'::bytea),
  CHECK (stuck_n + waiting_n <= open_n),
  CHECK (octet_length(prev_hash) = 32 AND octet_length(hash) = 32)
);
CREATE INDEX IF NOT EXISTS fadm_movein_sample_brin ON desk.fadm_movein_sample USING brin (bucket);
CREATE OR REPLACE FUNCTION desk.fadm_movein_sample_text(r desk.fadm_movein_sample) RETURNS text LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT (r.bucket AT TIME ZONE 'utc')::text || '|' || r.open_n || '|' || r.stuck_n || '|' || r.waiting_n || '|' || r.due_n || '|' || r.waitlist_n || '|' || r.handed_n || '|' || r.look_n || '|' || r.alarm_n
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_movein_sample_chain() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
DECLARE p bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_movein_sample'));
  SELECT hash INTO p FROM desk.fadm_movein_sample ORDER BY id DESC LIMIT 1;
  IF p IS NULL THEN p := sha256('anexomail-desk-movein-genesis'::bytea); END IF;
  NEW.prev_hash := p;
  NEW.hash := sha256(p || convert_to(desk.fadm_movein_sample_text(NEW), 'UTF8'));
  RETURN NEW;
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_movein_sample_frozen() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog AS $f$
BEGIN RAISE EXCEPTION '% is append-only (% refused)', TG_TABLE_NAME, TG_OP USING ERRCODE = 'insufficient_privilege'; END $f$;
DROP TRIGGER IF EXISTS fadm_movein_sample_chain ON desk.fadm_movein_sample;
CREATE TRIGGER fadm_movein_sample_chain BEFORE INSERT ON desk.fadm_movein_sample FOR EACH ROW EXECUTE FUNCTION desk.fadm_movein_sample_chain();
DROP TRIGGER IF EXISTS fadm_movein_sample_frozen ON desk.fadm_movein_sample;
CREATE TRIGGER fadm_movein_sample_frozen BEFORE UPDATE OR DELETE ON desk.fadm_movein_sample FOR EACH ROW EXECUTE FUNCTION desk.fadm_movein_sample_frozen();
DROP TRIGGER IF EXISTS fadm_movein_sample_frozen_t ON desk.fadm_movein_sample;
CREATE TRIGGER fadm_movein_sample_frozen_t BEFORE TRUNCATE ON desk.fadm_movein_sample FOR EACH STATEMENT EXECUTE FUNCTION desk.fadm_movein_sample_frozen();
DO $$ BEGIN
  ALTER TABLE desk.fadm_movein_sample ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_movein_sample FORCE ROW LEVEL SECURITY;
  REVOKE ALL ON desk.fadm_movein_sample FROM PUBLIC; REVOKE ALL ON desk.fadm_movein_sample FROM desk_app;
  DROP POLICY IF EXISTS p_installer ON desk.fadm_movein_sample; EXECUTE format('CREATE POLICY p_installer ON desk.fadm_movein_sample FOR ALL TO %I USING (true) WITH CHECK (true)', current_user);
END $$;
REVOKE ALL ON SEQUENCE desk.fadm_movein_sample_id_seq FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.fadm_movein_sample_chain(), desk.fadm_movein_sample_frozen(), desk.fadm_movein_sample_text(desk.fadm_movein_sample) FROM PUBLIC;

-- 2) the PURE rule of a valid answer (the same sums the Desk server and the screen check; three layers, one rule)
CREATE OR REPLACE FUNCTION desk.fadm_movein_valid(p_d jsonb) RETURNS boolean LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
DECLARE top text[] := ARRAY['generated_at','open_moves','stuck_ours_24h','waiting_customer','due_this_month','slots_left_month','waitlist','handed_over','steps','slots','look'];
  lk text[] := ARRAY['open_problems','dns_failing','copy_failed','step_without_receipt','paid_without_move'];
  k text; e jsonb; i int := 0; s_cnt bigint := 0; s_ours bigint := 0; s_theirs bigint := 0; opn bigint;
BEGIN
  IF p_d IS NULL OR jsonb_typeof(p_d) <> 'object' OR (SELECT count(*) FROM jsonb_object_keys(p_d)) <> 11 THEN RETURN false; END IF;
  FOREACH k IN ARRAY top LOOP IF NOT p_d ? k THEN RETURN false; END IF; END LOOP;
  IF jsonb_typeof(p_d->'generated_at') <> 'string' OR length(p_d->>'generated_at') NOT BETWEEN 1 AND 40 THEN RETURN false; END IF;
  FOREACH k IN ARRAY top[2:8] LOOP IF jsonb_typeof(p_d->k) <> 'number' OR (p_d->>k) !~ '^[0-9]{1,9}$' THEN RETURN false; END IF; END LOOP;
  opn := (p_d->>'open_moves')::bigint;
  IF jsonb_typeof(p_d->'steps') <> 'array' OR jsonb_array_length(p_d->'steps') <> 12 OR jsonb_typeof(p_d->'slots') <> 'array' OR jsonb_array_length(p_d->'slots') <> 6
     OR jsonb_typeof(p_d->'look') <> 'object' OR (SELECT count(*) FROM jsonb_object_keys(p_d->'look')) <> 5 THEN RETURN false; END IF;
  FOR e IN SELECT x FROM jsonb_array_elements(p_d->'steps') x LOOP
    IF jsonb_typeof(e) <> 'object' OR (SELECT count(*) FROM jsonb_object_keys(e)) <> 4 OR (e->>'step') IS DISTINCT FROM i::text THEN RETURN false; END IF;
    FOREACH k IN ARRAY ARRAY['count','ours','theirs'] LOOP IF jsonb_typeof(e->k) IS DISTINCT FROM 'number' OR (e->>k) !~ '^[0-9]{1,9}$' THEN RETURN false; END IF; END LOOP;
    IF (e->>'ours')::bigint + (e->>'theirs')::bigint > (e->>'count')::bigint THEN RETURN false; END IF;
    IF i <= 10 THEN s_cnt := s_cnt + (e->>'count')::bigint; s_ours := s_ours + (e->>'ours')::bigint; s_theirs := s_theirs + (e->>'theirs')::bigint;
    ELSIF (e->>'count') <> (p_d->>'handed_over') OR (e->>'ours') <> '0' OR (e->>'theirs') <> '0' THEN RETURN false; END IF;
    i := i + 1;
  END LOOP;
  IF s_cnt <> opn OR s_theirs <> (p_d->>'waiting_customer')::bigint OR (p_d->>'stuck_ours_24h')::bigint > s_ours THEN RETURN false; END IF;
  i := 0;
  FOR e IN SELECT x FROM jsonb_array_elements(p_d->'slots') x LOOP
    IF jsonb_typeof(e) <> 'object' OR (SELECT count(*) FROM jsonb_object_keys(e)) <> 3 OR (e->>'month') IS NULL OR (e->>'month') !~ '^20[0-9]{2}-(0[1-9]|1[0-2])$' THEN RETURN false; END IF;
    FOREACH k IN ARRAY ARRAY['booked','total'] LOOP IF jsonb_typeof(e->k) IS DISTINCT FROM 'number' OR (e->>k) !~ '^[0-9]{1,9}$' THEN RETURN false; END IF; END LOOP;
    IF i = 0 AND ((p_d->>'slots_left_month')::bigint <> greatest((e->>'total')::bigint - (e->>'booked')::bigint, 0) OR (p_d->>'due_this_month')::bigint > (e->>'booked')::bigint) THEN RETURN false; END IF;
    i := i + 1;
  END LOOP;
  FOREACH k IN ARRAY lk LOOP IF jsonb_typeof(p_d->'look'->k) IS DISTINCT FROM 'number' OR (p_d->'look'->>k) !~ '^[0-9]{1,9}$' THEN RETURN false; END IF; END LOOP;
  IF (p_d->'look'->>'dns_failing')::bigint > opn OR (p_d->'look'->>'copy_failed')::bigint > opn THEN RETURN false; END IF;
  RETURN true;
END $f$;

-- the right: the SAME as the plan lookup (customer.lookup on the Desk department)
CREATE OR REPLACE FUNCTION desk.fadm_movein_allowed(p_actor uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT COALESCE((SELECT allowed FROM desk.fadm_authorize(p_actor, 'customer.lookup', desk.fadm_unit_id('department','desk'), NULL)), false)
$f$;

-- 3) first half of the door: right check and ONE throttled ledger line
CREATE OR REPLACE FUNCTION desk.fadm_movein_begin(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
BEGIN
  IF NOT desk.fadm_movein_allowed(p_actor) THEN RETURN NULL; END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE actor = p_actor AND kind = 'lookup.company' AND detail->>'company' = '(managed move-in)' AND ts > now() - interval '10 minutes') THEN
    PERFORM desk.fadm_audit(p_actor, 'lookup.company', jsonb_build_object('company', '(managed move-in)', 'reason', 'managed move-in board opened', 'fields', '[]'::jsonb));
  END IF;
  RETURN '{}'::jsonb;
END $f$;

-- 4) second half: validate the answer the Desk already verified, write this hour once, answer the 24-hour line
CREATE OR REPLACE FUNCTION desk.fadm_movein_record(p_actor uuid, p_d jsonb) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE hb timestamptz := date_trunc('hour', now()); sp jsonb; cur int; prv int; tr text;
BEGIN
  IF NOT desk.fadm_movein_allowed(p_actor) THEN RETURN NULL; END IF;
  IF NOT desk.fadm_movein_valid(p_d) THEN RAISE EXCEPTION 'AD83: the answer is not a valid Move-In count set (shape, a negative number, or sums that do not add up)' USING ERRCODE = 'check_violation'; END IF;
  IF pg_try_advisory_xact_lock(hashtext('desk.fadm_movein_sample.take')) AND NOT EXISTS (SELECT 1 FROM desk.fadm_movein_sample WHERE bucket = hb) THEN
    INSERT INTO desk.fadm_movein_sample (bucket, open_n, stuck_n, waiting_n, due_n, waitlist_n, handed_n, look_n, alarm_n)
    VALUES (hb, (p_d->>'open_moves')::int, (p_d->>'stuck_ours_24h')::int, (p_d->>'waiting_customer')::int, (p_d->>'due_this_month')::int, (p_d->>'waitlist')::int, (p_d->>'handed_over')::int,
            (p_d->'look'->>'open_problems')::int + (p_d->'look'->>'dns_failing')::int + (p_d->'look'->>'copy_failed')::int,
            (p_d->'look'->>'step_without_receipt')::int + (p_d->'look'->>'paid_without_move')::int);
  END IF;
  SELECT COALESCE(jsonb_agg(z.v ORDER BY z.g), '[]'::jsonb) INTO sp FROM (SELECT g, (SELECT s.open_n FROM desk.fadm_movein_sample s WHERE s.bucket = hb - make_interval(hours => 23 - g)) AS v FROM generate_series(0, 23) g) z;
  cur := (p_d->>'open_moves')::int;
  SELECT s.open_n INTO prv FROM desk.fadm_movein_sample s WHERE s.bucket BETWEEN hb - interval '25 hours' AND hb - interval '23 hours' ORDER BY abs(extract(epoch FROM s.bucket - (hb - interval '24 hours'))) LIMIT 1;
  tr := CASE WHEN prv IS NULL THEN 'unknown' WHEN cur > prv THEN 'up' WHEN cur < prv THEN 'down' ELSE 'steady' END;
  RETURN jsonb_build_object('spark', sp, 'trend', tr);
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_movein_chain_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '15s' AS $f$
DECLARE p bytea := sha256('anexomail-desk-movein-genesis'::bytea); r desk.fadm_movein_sample;
BEGIN
  FOR r IN SELECT * FROM desk.fadm_movein_sample ORDER BY id LOOP
    IF r.prev_hash <> p OR r.hash <> sha256(p || convert_to(desk.fadm_movein_sample_text(r), 'UTF8')) THEN RETURN false; END IF;
    p := r.hash;
  END LOOP;
  RETURN true;
END $f$;

COMMENT ON TABLE desk.fadm_movein_sample IS 'AD83: append-only hourly Managed Move-In counts, SHA-256 chained under an advisory lock; frozen against UPDATE, DELETE and TRUNCATE; forced RLS; desk_app has no right on it.';
COMMENT ON FUNCTION desk.fadm_movein_valid(jsonb) IS 'AD83: the pure rule of a valid Move-In answer (closed key lists, no negative number, sums that add up).';
COMMENT ON FUNCTION desk.fadm_movein_begin(uuid) IS 'AD83 door 1: the customer.lookup right, one ledger line per ten minutes, 5 s statement / 2 s lock timeout.';
COMMENT ON FUNCTION desk.fadm_movein_record(uuid, jsonb) IS 'AD83 door 2: validates the signed counts, writes this hour once, returns the 24-hour line of open moves, 5 s statement / 2 s lock timeout.';
COMMENT ON FUNCTION desk.fadm_movein_chain_verify() IS 'AD83: re-walks the SHA-256 chain of the series; false on any broken link.';
REVOKE ALL ON FUNCTION desk.fadm_movein_valid(jsonb), desk.fadm_movein_allowed(uuid), desk.fadm_movein_begin(uuid), desk.fadm_movein_record(uuid, jsonb), desk.fadm_movein_chain_verify() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION desk.fadm_movein_begin(uuid), desk.fadm_movein_record(uuid, jsonb), desk.fadm_movein_chain_verify() TO desk_app;

-- SELFTEST (rolls back; success is the exception P0AM2). It runs on the LIVE database too, so it only tests DELTAS and its own synthetic rows.
CREATE FUNCTION pg_temp.ad83_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD83 selftest: %', msg USING ERRCODE = 'P0AM1'; END IF; END $f$;
DO $$
DECLARE o uuid; a1 uuid; sfx text := substr(md5(random()::text), 1, 8); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RoYXNo';
  d jsonb; r2 jsonb; b0 timestamptz := date_trunc('hour', now()); led0 bigint; led1 bigint; st jsonb;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, timezone) VALUES ('o83-' || sfx || '@selftest.invalid', 'AD83 Owner', 'owner', h, 'UTC') RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a83-' || sfx || '@selftest.invalid', 'AD83 Agent', 'agent', NULL, true, 'UTC') RETURNING id INTO a1;
  -- a valid answer: 5 open (step 0: 1 on hold ours; step 2: 2, one ours one theirs; step 6: 2 ours), 3 handed over, this month 2 slots with 2 booked
  SELECT jsonb_agg(jsonb_build_object('step', g, 'count', CASE g WHEN 0 THEN 1 WHEN 2 THEN 2 WHEN 6 THEN 2 WHEN 11 THEN 3 ELSE 0 END, 'ours', CASE g WHEN 0 THEN 1 WHEN 2 THEN 1 WHEN 6 THEN 2 ELSE 0 END, 'theirs', CASE g WHEN 2 THEN 1 ELSE 0 END) ORDER BY g) INTO st FROM generate_series(0, 11) g;
  d := jsonb_build_object('generated_at', '2026-12-21T05:00:00Z', 'open_moves', 5, 'stuck_ours_24h', 2, 'waiting_customer', 1, 'due_this_month', 1, 'slots_left_month', 0, 'waitlist', 4, 'handed_over', 3, 'steps', st,
    'slots', (SELECT jsonb_agg(jsonb_build_object('month', to_char(date '2026-12-01' + make_interval(months => g), 'YYYY-MM'), 'booked', CASE g WHEN 0 THEN 2 ELSE 0 END, 'total', 2) ORDER BY g) FROM generate_series(0, 5) g),
    'look', jsonb_build_object('open_problems', 7, 'dns_failing', 1, 'copy_failed', 2, 'step_without_receipt', 0, 'paid_without_move', 0));
  PERFORM pg_temp.ad83_ok(desk.fadm_movein_valid(d), 'the good answer is valid');
  PERFORM pg_temp.ad83_ok(NOT desk.fadm_movein_valid(NULL) AND NOT desk.fadm_movein_valid('{}'::jsonb) AND NOT desk.fadm_movein_valid('[]'::jsonb), 'null, an empty object and an array are not valid');
  PERFORM pg_temp.ad83_ok(NOT desk.fadm_movein_valid(jsonb_set(d, '{open_moves}', '6')), 'steps 0..10 must add up to the open moves');
  PERFORM pg_temp.ad83_ok(NOT desk.fadm_movein_valid(jsonb_set(d, '{waiting_customer}', '2')), 'the waiting count must equal the theirs of the steps');
  PERFORM pg_temp.ad83_ok(NOT desk.fadm_movein_valid(jsonb_set(d, '{stuck_ours_24h}', '5')), 'stuck can never be above ours');
  PERFORM pg_temp.ad83_ok(NOT desk.fadm_movein_valid(jsonb_set(d, '{handed_over}', '4')), 'step 11 must equal handed over');
  PERFORM pg_temp.ad83_ok(NOT desk.fadm_movein_valid(jsonb_set(d, '{slots_left_month}', '1')), 'slots left must be total minus booked');
  PERFORM pg_temp.ad83_ok(NOT desk.fadm_movein_valid(jsonb_set(d, '{due_this_month}', '3')), 'due this month can never be above booked');
  PERFORM pg_temp.ad83_ok(NOT desk.fadm_movein_valid(jsonb_set(d, '{look,dns_failing}', '6')) AND NOT desk.fadm_movein_valid(jsonb_set(d, '{look,copy_failed}', '9')), 'failing moves can never be above the open moves');
  PERFORM pg_temp.ad83_ok(NOT desk.fadm_movein_valid(jsonb_set(d, '{waitlist}', '-1')) AND NOT desk.fadm_movein_valid(jsonb_set(d, '{waitlist}', '"4"')) AND NOT desk.fadm_movein_valid(jsonb_set(d, '{waitlist}', '1.5')), 'a negative number, a string and a fraction are refused');
  PERFORM pg_temp.ad83_ok(NOT desk.fadm_movein_valid(d || '{"company": "Acme"}'::jsonb) AND NOT desk.fadm_movein_valid(jsonb_set(d, '{look,name}', '"x"')) AND NOT desk.fadm_movein_valid(jsonb_set(d, '{steps,3,title}', '"x"')), 'no extra key anywhere: a company, a name or a title is refused');
  PERFORM pg_temp.ad83_ok(NOT desk.fadm_movein_valid(d - 'look') AND NOT desk.fadm_movein_valid(jsonb_set(d, '{steps}', (d->'steps') - 11)) AND NOT desk.fadm_movein_valid(jsonb_set(d, '{slots,0,month}', '"December"')), 'a missing part, eleven steps or a month that is not YYYY-MM are refused');
  PERFORM pg_temp.ad83_ok(NOT desk.fadm_movein_valid(jsonb_set(d, '{steps,2,ours}', '2')), 'ours plus theirs can never be above the count of a step');
  PERFORM pg_temp.ad83_ok(desk.fadm_movein_begin(a1) IS NULL AND desk.fadm_movein_begin(gen_random_uuid()) IS NULL, 'a person without the lookup right and an unknown person get NULL');
  SELECT count(*) INTO led0 FROM desk.fadm_ledger WHERE kind = 'lookup.company' AND detail->>'company' = '(managed move-in)';
  PERFORM pg_temp.ad83_ok(desk.fadm_movein_begin(o) = '{}'::jsonb, 'an owner gets the empty input object');
  PERFORM desk.fadm_movein_begin(o);
  SELECT count(*) INTO led1 FROM desk.fadm_ledger WHERE kind = 'lookup.company' AND detail->>'company' = '(managed move-in)';
  PERFORM pg_temp.ad83_ok(led1 - led0 = 1, 'two openings inside ten minutes write ONE ledger line');
  PERFORM pg_temp.ad83_ok(desk.fadm_movein_record(a1, d) IS NULL AND desk.fadm_movein_record(gen_random_uuid(), d) IS NULL, 'record: a person without the right and an unknown person get NULL');
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_movein_sample WHERE bucket = b0) THEN
    r2 := desk.fadm_movein_record(o, d);
    PERFORM pg_temp.ad83_ok(r2 IS NOT NULL AND jsonb_array_length(r2->'spark') = 24 AND r2->>'trend' IN ('up','steady','down','unknown') AND (r2->'spark'->23)::int = 5, 'the owner gets a 24-point line whose last point is this hour (5 open) and a trend word');
    PERFORM desk.fadm_movein_record(o, jsonb_set(jsonb_set(d, '{waitlist}', '9'), '{generated_at}', '"later"'));
    PERFORM pg_temp.ad83_ok((SELECT count(*) FROM desk.fadm_movein_sample WHERE bucket = b0) = 1 AND (SELECT waitlist_n FROM desk.fadm_movein_sample WHERE bucket = b0) = 4 AND (SELECT look_n FROM desk.fadm_movein_sample WHERE bucket = b0) = 10, 'this hour holds exactly ONE row, the first value stays, the look total is stored');
  END IF;
  BEGIN PERFORM desk.fadm_movein_record(o, jsonb_set(d, '{open_moves}', '9')); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN PERFORM desk.fadm_movein_record(o, '{"open_moves": -1}'::jsonb); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN UPDATE desk.fadm_movein_sample SET open_n = 1; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN DELETE FROM desk.fadm_movein_sample; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN TRUNCATE desk.fadm_movein_sample; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN INSERT INTO desk.fadm_movein_sample (bucket, open_n, stuck_n, waiting_n, due_n, waitlist_n, handed_n, look_n, alarm_n) VALUES (b0 - interval '90 minutes', 1, 0, 0, 0, 0, 0, 0, 0); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN INSERT INTO desk.fadm_movein_sample (bucket, open_n, stuck_n, waiting_n, due_n, waitlist_n, handed_n, look_n, alarm_n) VALUES (b0 - interval '3 hours', 1, 1, 1, 0, 0, 0, 0, 0); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN check_violation THEN NULL; END;
  PERFORM pg_temp.ad83_ok(desk.fadm_movein_chain_verify(), 'the Move-In series chain verifies');
  PERFORM pg_temp.ad83_ok(has_function_privilege('desk_app', 'desk.fadm_movein_begin(uuid)', 'EXECUTE') AND has_function_privilege('desk_app', 'desk.fadm_movein_record(uuid,jsonb)', 'EXECUTE') AND NOT has_function_privilege('desk_app', 'desk.fadm_movein_allowed(uuid)', 'EXECUTE')
    AND NOT has_table_privilege('desk_app', 'desk.fadm_movein_sample', 'SELECT') AND NOT has_table_privilege('desk_app', 'desk.fadm_movein_sample', 'INSERT'), 'desk_app has the two doors and the verify, never the right check, never the series table');
  PERFORM pg_temp.ad83_ok(desk.fadm_ledger_verify(), 'the main ledger chain still verifies');
  RAISE EXCEPTION 'AD83 selftest passed, rolling back' USING ERRCODE = 'P0AM2';
EXCEPTION WHEN SQLSTATE 'P0AM2' THEN RAISE NOTICE 'AD83 selftest: ALL RULES PASSED (rows rolled back)';
END $$;
