-- AD81 = AD01..AD80 CARRIED FORWARD (BL-29CC1-D5C part 6, U12 BRIDGE SETUP WIZARD, SIDE: RESOLUTION HUB; his 9 Dec 2026 21:57 word: the demo is final, write the real SQL + Rust + screen with the Rule 52 hybrid; his 22:03 and 22:08 words: the wizard is for the CHAIRMAN (owner) only, sidebar name BRIDGE SETUP WIZARD)
-- WHAT IT IS: the Hub's own proof that the link to Executive Command is set up and works, built ONLY from records the Hub already keeps (the bridge key, the link switch history, the crossing ledger, the arrival line, the case, its closed event, the TEST- tag and the counting rule). It writes three append-only chained tables and invents no number.
--   1) desk.fadm_setup_run: one row per started test run. Code = four hex letters (7F3A), the test company is TEST-<code>. A run lasts 15 minutes. ONE open run per owner: pressing Start twice returns the same run (U12-3). Chained with SHA-256.
--   2) desk.fadm_setup_run_end: one row per finished run (passed or did not pass), written by the Hub itself when the records say so. The row is REFUSED by its own trigger unless desk.setup_stages() (the six stages read from the records) says the same thing, so not even a caller with database rights can write "passed" without a real accepted signed matter, its case, its closed event and the TEST- tag.
--   3) desk.fadm_setup_receipt: one sealed line per PASSED run: five checks (key, pin, signed glance, test escalation, receipt), their times and the run code, the SHA-256 of that body, the digests of the Desk's Ed25519 AND ML-DSA-65 signatures over it (signed by the Rust door), chained to the line before and counted into an RFC 9162 Merkle head (desk.setup_head). The trigger recomputes the body itself and refuses a body that does not match the records.
-- THE SIX STAGES (the plain words of the demo): Arrived, Two signatures, Accepted, Case made, Closed itself, Left out of counts. The first stage that stopped is named. A refusal is read from the arrival record; the plain reason comes from the link's own switch history (desk.bridge_link_on_at, AD77): Window was closed, never a bare 403. Stage six re-runs the Hub's own counting rule on the case (the same predicate as the glance counts) and finds 0.
-- WHAT IT NEVER DOES: it never calls Executive Command or any address (the Hub only answers); it never changes the policy, the window, the alerts or any live setting; it never stores a key, a signature, a nonce, a fingerprint or the network address (only closed words, ids, counts and SHA-256 digests); the network pin is only said set or not set by the Rust door.
-- WHO MAY RUN IT: the owner (Chairman) alone, every door (desk.setup_owner_ok); PUBLIC nothing; the app login only the five doors. Bulkhead: one call in flight per member (slow_down), a limit of 12 runs per hour, one audit line per 10 minutes for looks.
-- ADVANCE-RESEARCH: [BL-29CC1-D5C U12] D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md U12-1..40 (read 9 Dec 2026, honest): Stripe, GitHub, Slack, Twilio, SendGrid, OpenAI, Svix (USA), Adyen, Mollie, GoCardless, Checkout.com (Europe), LINE, Volcengine, ctyun, Kakao, ECPay (Asia) were read for what a setup test shows: a send-test button, a first handshake, a result with the status, a failure table with the fix, duplicates guarded, retries, test kept apart from live, and the sentence that a pass is not a promise. docs/claude/anexomail-command-center/admin-desk/demo/SETUP-WIZARD-DEMO-09DEC.html lists it; the checklist lines U12-1.. of D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md carry every line to the gates.
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD81-check.sql
-- SCHEMA-FIRST: read before writing: AD53 (fadm_bridge_key, fadm_bridge_policy with lease_until, fadm_bridge_crossing purpose glance/escalate, bridge_append_only(), the p_bridge_none policy), AD55/AD56 (fadm_bridge_escalate, fadm_bridge_test_case, fadm_bridge_on, the TEST- tag), AD10/AD67 (fadm_escalation, fadm_escalation_event closed, the counting predicate), AD71 (fadm_bridge_arrival: company, case_no, ed_ok, pq_ok, why), AD76 (bridge_rel_mth, RFC 9162), AD77 (bridge_link_on_at), AD80 (the door style, bulkhead, check with five methods).
-- HONEST LIMITS: while the Hub takes 200 arrival lines in one minute the AD71 flood guard writes no more (the line is 'capped'), so a test sent in that minute reads as "No test arrived"; a request turned away by the network pin (404 in h3.rs) leaves no Hub line, so a run reads it as "No test arrived" after 15 minutes; a refused request from the same key during the run window is read as the run's first refusal when it carries no company or this run's company (a real refusal in the same minute could be read that way); the pin is known only to the Rust process, so the receipt records what the door reported (set, not_set, unknown); the 4 Dec test case and the glances are read from the record, never re-sent.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_bridge_key') IS NULL OR to_regclass('desk.fadm_bridge_policy') IS NULL OR to_regclass('desk.fadm_bridge_crossing') IS NULL OR to_regclass('desk.fadm_bridge_arrival') IS NULL
     OR to_regclass('desk.fadm_bridge_test_case') IS NULL OR to_regclass('desk.fadm_escalation') IS NULL OR to_regclass('desk.fadm_escalation_event') IS NULL OR to_regclass('desk.fadm_owner') IS NULL
     OR to_regprocedure('desk.bridge_link_on_at(timestamptz)') IS NULL OR to_regprocedure('desk.bridge_rel_mth(bytea[])') IS NULL OR to_regprocedure('desk.fadm_bridge_on()') IS NULL
     OR to_regprocedure('desk.bridge_ms(timestamptz)') IS NULL OR to_regprocedure('desk.fadm_bridge_peers(uuid,text,boolean)') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL THEN
    RAISE EXCEPTION 'AD81 needs AD53, AD55, AD56, AD71, AD76, AD77 and AD80 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('bridge.setup_view', 'info', 'BL-29CC1-D5C U12 AD81: the owner looked at the Bridge Setup Wizard (once per 10 minutes; no code, no key, no id)'),
  ('bridge.setup_start', 'info', 'BL-29CC1-D5C U12 AD81: the owner started a test run (the word only; the run code stays out of the ledger)'),
  ('bridge.setup_run_end', 'info', 'BL-29CC1-D5C U12 AD81: a test run finished (outcome word, stopped stage number and reason word only)'),
  ('bridge.setup_receipt', 'info', 'BL-29CC1-D5C U12 AD81: a setup receipt was sealed (its number only)'),
  ('bridge.setup_check', 'info', 'BL-29CC1-D5C U12 AD81: the owner checked the setup record again (result word and row counts only)'),
  ('ad81.selftest', 'info', 'AD81')
ON CONFLICT (kind) DO NOTHING;

-- 0) WHO: the Chairman (the owner role) alone; the Hub's other staff never reach this record (U12-1) ---------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.setup_owner_ok(p uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT p IS NOT NULL AND EXISTS (SELECT 1 FROM desk.fadm_owner o WHERE o.id = p AND o.role = 'owner' AND o.active AND o.status = 'active')
$f$;
-- the age level of a key (his demo: fine, warns at 80 days, critical at 90)
CREATE OR REPLACE FUNCTION desk.setup_key_level(p_days integer) RETURNS text LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE WHEN p_days IS NULL THEN NULL WHEN p_days < 80 THEN 'fine' WHEN p_days < 90 THEN 'warn' ELSE 'critical' END
$f$;
CREATE OR REPLACE FUNCTION desk.setup_us(p timestamptz) RETURNS bigint LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$ SELECT floor(extract(epoch FROM p) * 1000000)::bigint $f$;
CREATE OR REPLACE FUNCTION desk.setup_from_us(p bigint) RETURNS timestamptz LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$ SELECT timestamptz 'epoch' + p * interval '1 microsecond' $f$;

-- 1) THE RUN: append-only chain, one line per started test run -----------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_setup_run (
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  code       text NOT NULL UNIQUE CHECK (code ~ '^[0-9A-F]{4}$'),
  owner      uuid NOT NULL REFERENCES desk.fadm_owner(id),
  key_id     text NOT NULL CHECK (key_id ~ '^[A-Za-z0-9_.:-]{3,64}$'),
  pin_seen   text NOT NULL CHECK (pin_seen IN ('set', 'not_set', 'unknown')),
  started_at timestamptz NOT NULL,
  expires_at timestamptz NOT NULL,
  prev_hash  bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash   bytea NOT NULL CHECK (octet_length(row_hash) = 32),
  CHECK (expires_at = started_at + interval '15 minutes')
);
CREATE INDEX IF NOT EXISTS fadm_setup_run_owner_i ON desk.fadm_setup_run (owner, id DESC);

CREATE OR REPLACE FUNCTION desk.setup_run_hash(p_prev bytea, p_started timestamptz, p_code text, p_owner uuid, p_key text, p_pin text) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || convert_to('AD81.run.v1|' || extract(epoch FROM p_started)::text || '|' || p_code || '|' || p_owner::text || '|' || p_key || '|' || p_pin, 'UTF8'))
$f$;
CREATE OR REPLACE FUNCTION desk.setup_run_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.setup_run_chain', 0));          -- one writer at the head of the chain
  SELECT row_hash INTO prev FROM desk.fadm_setup_run ORDER BY id DESC LIMIT 1;
  NEW.prev_hash := coalesce(prev, decode(repeat('00', 32), 'hex'));
  NEW.started_at := clock_timestamp();
  NEW.expires_at := NEW.started_at + interval '15 minutes';                              -- a run closes itself after 15 minutes: the number is made here, never by a caller
  NEW.row_hash := desk.setup_run_hash(NEW.prev_hash, NEW.started_at, NEW.code, NEW.owner, NEW.key_id, NEW.pin_seen);
  RETURN NEW;
END $f$;

-- 2) THE RUN'S END: written by the Hub when the records say so, refused when they do not -----------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_setup_run_end (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  run_id    bigint NOT NULL UNIQUE REFERENCES desk.fadm_setup_run(id),
  ended_at  timestamptz NOT NULL,
  outcome   text NOT NULL CHECK (outcome IN ('passed', 'did_not_pass')),
  stopped   smallint CHECK (stopped BETWEEN 1 AND 6),
  reason    text NOT NULL CHECK (reason IN ('ok', 'window_closed', 'key', 'sig', 'stale', 'replay', 'digest', 'none', 'other')),
  why       text NOT NULL CHECK (why ~ '^[a-z_]{2,24}$'),
  half      text CHECK (half IN ('classic', 'quantum', 'both')),
  case_no   text CHECK (case_no IS NULL OR length(case_no) BETWEEN 3 AND 40),
  whole_ms  integer CHECK (whole_ms IS NULL OR whole_ms BETWEEN 0 AND 3600000),
  stages    jsonb NOT NULL CHECK (jsonb_typeof(stages) = 'array' AND jsonb_array_length(stages) = 6),
  prev_hash bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash  bytea NOT NULL CHECK (octet_length(row_hash) = 32),
  CHECK ((outcome = 'passed') = (stopped IS NULL)),
  CHECK ((outcome = 'passed') = (reason = 'ok')),
  CHECK (outcome <> 'passed' OR (case_no IS NOT NULL AND whole_ms IS NOT NULL)),
  CHECK (half IS NULL OR reason = 'sig')
);

-- the plain word for a refusal, in one place (U12-7): the link's own history decides Window was closed ---------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.setup_reason(p_why text, p_link_on boolean) RETURNS text LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE
    WHEN p_why = 'off' THEN 'window_closed'
    WHEN p_why = 'key' AND p_link_on IS NOT TRUE THEN 'window_closed'
    WHEN p_why IN ('key', 'sig', 'stale', 'replay', 'digest') THEN p_why
    ELSE 'other' END
$f$;

-- THE SIX STAGES, read from the records as of a moment (U12-4, U12-5, U12-6, U12-8) -----------------------------------------------------------------------------------------------------------------------
-- state: open (waiting), passed, did_not_pass. The stage words: done, refused, missing, waiting, next, not_reached. at_ms is the offset from the first line the Hub wrote for this run and exists only where the Hub has a time.
CREATE OR REPLACE FUNCTION desk.setup_stages(p_run bigint, p_now timestamptz DEFAULT clock_timestamp()) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '4s' AS $f$
DECLARE r desk.fadm_setup_run; co text; a desk.fadm_bridge_arrival; rf desk.fadm_bridge_arrival; e desk.fadm_escalation; cl timestamptz; tc timestamptz; counted bigint := 0; t0 timestamptz; lim timestamptz; expired boolean;
  dn boolean[] := ARRAY[false, false, false, false, false, false]; off integer[] := ARRAY[NULL, NULL, NULL, NULL, NULL, NULL]::integer[]; st text[] := ARRAY['next', 'next', 'next', 'next', 'next', 'next'];
  names text[] := ARRAY['arrived', 'signatures', 'accepted', 'case', 'closed', 'left_out']; state text := 'open'; stopped smallint; reason text := 'ok'; why text := 'ok'; half text; link_on boolean;
  first_nd integer := 0; i integer; stages jsonb := '[]'::jsonb; whole integer; have_case boolean := false;
BEGIN
  SELECT * INTO r FROM desk.fadm_setup_run x WHERE x.id = p_run;
  IF NOT FOUND THEN RETURN NULL; END IF;
  co := 'TEST-' || r.code; expired := p_now > r.expires_at; lim := least(p_now, r.expires_at + interval '30 seconds');
  SELECT * INTO a FROM desk.fadm_bridge_arrival x WHERE x.purpose = 'escalate' AND x.outcome = 'accepted' AND x.company = co AND x.at >= r.started_at AND x.at <= lim ORDER BY x.id LIMIT 1;
  IF a.id IS NOT NULL THEN
    dn[1] := true; dn[2] := true; dn[3] := true;                                       -- one accepted line is written only when BOTH signatures checked (AD71 CHECK), so stages 1 to 3 stand on it
    SELECT * INTO e FROM desk.fadm_escalation x WHERE x.case_no = a.case_no AND x.company_ref = co;
    have_case := FOUND;
    IF have_case THEN
      dn[4] := true;
      SELECT min(v.at) INTO cl FROM desk.fadm_escalation_event v WHERE v.case_id = e.id AND v.kind = 'closed';
      SELECT t.at INTO tc FROM desk.fadm_bridge_test_case t WHERE t.case_no = e.case_no;
      SELECT count(*) INTO counted FROM desk.fadm_escalation c WHERE c.case_no = e.case_no AND c.company_ref NOT LIKE 'TEST-%' AND c.case_no NOT IN (SELECT t2.case_no FROM desk.fadm_bridge_test_case t2);   -- the Hub's own counting rule
      dn[5] := cl IS NOT NULL;
      dn[6] := tc IS NOT NULL AND counted = 0 AND e.company_ref LIKE 'TEST-%';
    END IF;
    t0 := least(a.at, coalesce(e.created_at, a.at));
    off[1] := floor(extract(epoch FROM (a.at - t0)) * 1000)::integer; off[2] := off[1]; off[3] := off[1];
    IF dn[4] THEN off[4] := floor(extract(epoch FROM (e.created_at - t0)) * 1000)::integer; END IF;
    IF dn[5] THEN off[5] := floor(extract(epoch FROM (cl - t0)) * 1000)::integer; END IF;
    IF dn[6] THEN off[6] := floor(extract(epoch FROM (tc - t0)) * 1000)::integer; END IF;
    IF dn[1] AND dn[2] AND dn[3] AND dn[4] AND dn[5] AND dn[6] THEN state := 'passed';
    ELSIF expired THEN
      state := 'did_not_pass'; reason := 'other'; why := 'incomplete';
      FOR i IN 1..6 LOOP IF NOT dn[i] THEN first_nd := i; EXIT; END IF; END LOOP;
      stopped := first_nd;
    END IF;
  ELSE
    SELECT * INTO rf FROM desk.fadm_bridge_arrival x WHERE x.purpose = 'escalate' AND x.outcome = 'refused' AND x.key_id = r.key_id AND x.at >= r.started_at AND x.at <= lim AND (x.company IS NULL OR x.company = co) ORDER BY x.id LIMIT 1;
    IF rf.id IS NOT NULL THEN
      link_on := desk.bridge_link_on_at(rf.at);
      why := rf.why; reason := desk.setup_reason(rf.why, link_on); state := 'did_not_pass';
      IF rf.why = 'sig' THEN
        stopped := 2; dn[1] := true; off[1] := 0;
        half := CASE WHEN rf.ed_ok IS FALSE AND rf.pq_ok IS FALSE THEN 'both' WHEN rf.ed_ok IS FALSE THEN 'classic' WHEN rf.pq_ok IS FALSE THEN 'quantum' END;
      ELSE stopped := 1; END IF;
    ELSIF expired THEN state := 'did_not_pass'; stopped := 1; reason := 'none'; why := 'none';
    END IF;
  END IF;
  -- the stage words, from what is done and how the run ended
  FOR i IN 1..6 LOOP IF NOT dn[i] THEN first_nd := i; EXIT; END IF; END LOOP;
  FOR i IN 1..6 LOOP
    st[i] := CASE
      WHEN dn[i] THEN 'done'
      WHEN state = 'passed' THEN 'done'
      WHEN state = 'open' THEN CASE WHEN i = first_nd THEN 'waiting' ELSE 'next' END
      WHEN i = stopped THEN CASE WHEN reason IN ('none', 'other') THEN 'missing' ELSE 'refused' END
      ELSE 'not_reached' END;
  END LOOP;
  IF state = 'passed' THEN SELECT max(x) INTO whole FROM unnest(off) x; END IF;
  FOR i IN 1..6 LOOP stages := stages || jsonb_build_array(jsonb_build_object('n', i, 'k', names[i], 'st', st[i], 'at_ms', CASE WHEN st[i] = 'done' THEN off[i] END)); END LOOP;
  RETURN jsonb_build_object('state', state, 'stopped', stopped, 'reason', reason, 'why', why, 'half', half, 'case_no', CASE WHEN a.id IS NOT NULL THEN a.case_no END, 'whole_ms', whole, 'stages', stages);
END $f$;

-- THE END ROW'S GUARD AND CHAIN (U12-9): the Hub's own reading must say the same thing, and the line binds the run line it ends ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.setup_end_hash(p_prev bytea, p_run_hash bytea, p_ended timestamptz, p_outcome text, p_stopped smallint, p_reason text, p_why text, p_half text, p_case text, p_whole integer, p_stages jsonb) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || p_run_hash || convert_to('AD81.end.v1|' || extract(epoch FROM p_ended)::text || '|' || p_outcome || '|' || coalesce(p_stopped::text, '-') || '|' || p_reason || '|' || p_why || '|' || coalesce(p_half, '-') || '|' || coalesce(p_case, '-') || '|' || coalesce(p_whole::text, '-') || '|' || encode(sha256(convert_to(p_stages::text, 'UTF8')), 'hex'), 'UTF8'))
$f$;
CREATE OR REPLACE FUNCTION desk.setup_end_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea; rr desk.fadm_setup_run; st jsonb;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.setup_end_chain', 0));
  SELECT * INTO rr FROM desk.fadm_setup_run WHERE id = NEW.run_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'a run end names a run that does not exist' USING ERRCODE = 'insufficient_privilege'; END IF;
  NEW.ended_at := clock_timestamp();
  st := desk.setup_stages(NEW.run_id, NEW.ended_at);
  IF st IS NULL OR (st ->> 'state') IS DISTINCT FROM NEW.outcome OR ((st ->> 'stopped')::smallint) IS DISTINCT FROM NEW.stopped OR (st ->> 'reason') IS DISTINCT FROM NEW.reason
     OR (st ->> 'case_no') IS DISTINCT FROM NEW.case_no OR (st -> 'stages') IS DISTINCT FROM NEW.stages THEN
    RAISE EXCEPTION 'a setup run may only be ended with what the Hub records show' USING ERRCODE = 'insufficient_privilege';
  END IF;
  SELECT row_hash INTO prev FROM desk.fadm_setup_run_end ORDER BY id DESC LIMIT 1;
  NEW.prev_hash := coalesce(prev, decode(repeat('00', 32), 'hex'));
  NEW.row_hash := desk.setup_end_hash(NEW.prev_hash, rr.row_hash, NEW.ended_at, NEW.outcome, NEW.stopped, NEW.reason, NEW.why, NEW.half, NEW.case_no, NEW.whole_ms, NEW.stages);
  RETURN NEW;
END $f$;

-- 3) THE RECEIPT: one sealed line per passed run, chained, counted into a Merkle head --------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_setup_receipt (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  run_id        bigint NOT NULL UNIQUE REFERENCES desk.fadm_setup_run_end(run_id),
  sealed_at     timestamptz NOT NULL,
  as_of         timestamptz NOT NULL,
  body          jsonb NOT NULL CHECK (jsonb_typeof(body) = 'object'),
  body_hash     bytea NOT NULL CHECK (octet_length(body_hash) = 32),
  ed_sig_digest bytea NOT NULL CHECK (octet_length(ed_sig_digest) = 32),                   -- SHA-256 of the Desk's Ed25519 signature over the receipt (signed by the Rust door; the signature itself is never stored)
  pq_sig_digest bytea NOT NULL CHECK (octet_length(pq_sig_digest) = 32),                   -- SHA-256 of the Desk's ML-DSA-65 signature over the same receipt
  prev_hash     bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash      bytea NOT NULL CHECK (octet_length(row_hash) = 32),
  CHECK (ed_sig_digest <> pq_sig_digest)                                                    -- two algorithms, two different signatures
);

-- the five checks as of a moment: only records, plus the pin word the Rust door reports (U12-10 .. U12-16) -------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.setup_checks(p_pin text, p_as_of timestamptz) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '4s' AS $f$
DECLARE k desk.fadm_bridge_key; g bigint; gfirst timestamptz; gnew timestamptz; xnew timestamptz; tcase text; tat timestamptz; n bigint; rat timestamptz; days integer; keyj jsonb; testj jsonb; recj jsonb; setup_ms bigint;
BEGIN
  SELECT * INTO k FROM desk.fadm_bridge_key x WHERE x.retired_at IS NULL AND x.at <= p_as_of ORDER BY x.at DESC LIMIT 1;
  IF k.key_id IS NOT NULL THEN
    days := greatest(0, floor(extract(epoch FROM (p_as_of - k.at)) / 86400)::integer);
    keyj := jsonb_build_object('state', 'live', 'id', k.key_id, 'registered_ms', desk.bridge_ms(k.at), 'age_days', days, 'level', desk.setup_key_level(days));
  ELSE keyj := jsonb_build_object('state', 'none'); END IF;
  SELECT count(*) FILTER (WHERE c.purpose = 'glance'), min(c.at) FILTER (WHERE c.purpose = 'glance'), max(c.at) FILTER (WHERE c.purpose = 'glance'), max(c.at) INTO g, gfirst, gnew, xnew FROM desk.fadm_bridge_crossing c WHERE c.at <= p_as_of;
  SELECT t.case_no, t.at INTO tcase, tat FROM desk.fadm_bridge_test_case t WHERE t.at <= p_as_of ORDER BY t.at DESC LIMIT 1;
  testj := CASE WHEN tcase IS NULL THEN jsonb_build_object('state', 'none') ELSE jsonb_build_object('state', 'passed', 'case', tcase, 'at_ms', desk.bridge_ms(tat), 'counted', false) END;
  SELECT count(*), max(r.sealed_at) INTO n, rat FROM desk.fadm_setup_receipt r WHERE r.sealed_at <= p_as_of;
  recj := CASE WHEN n = 0 THEN jsonb_build_object('state', 'none') ELSE jsonb_build_object('state', 'sealed', 'n', n, 'sealed_ms', desk.bridge_ms(rat)) END;
  -- "Set up on": the day the last of key, first signed glance and first test case came true
  setup_ms := CASE WHEN k.key_id IS NOT NULL AND gfirst IS NOT NULL AND tat IS NOT NULL THEN desk.bridge_ms(greatest(k.at, gfirst, (SELECT min(t3.at) FROM desk.fadm_bridge_test_case t3 WHERE t3.at <= p_as_of))) END;
  RETURN jsonb_build_object('key', keyj,
    'pin', jsonb_build_object('seen', p_pin, 'proof_ms', CASE WHEN xnew IS NOT NULL THEN desk.bridge_ms(xnew) END),
    'glance', jsonb_build_object('state', CASE WHEN g > 0 THEN 'passed' ELSE 'none' END, 'accepted', g, 'newest_ms', CASE WHEN gnew IS NOT NULL THEN desk.bridge_ms(gnew) END),
    'test', testj, 'receipt', recj, 'set_up_ms', setup_ms);
END $f$;

-- the link switch, in the Hub's own words (U12-17): on or closed, and since when ---------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.setup_link() RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE pol desk.fadm_bridge_policy; on_now boolean;
BEGIN
  on_now := desk.fadm_bridge_on();
  SELECT * INTO pol FROM desk.fadm_bridge_policy p ORDER BY p.id DESC LIMIT 1;
  IF on_now THEN RETURN jsonb_build_object('on', true, 'left_s', greatest(0, floor(extract(epoch FROM (pol.lease_until - clock_timestamp())))::bigint), 'closed_ms', NULL); END IF;
  RETURN jsonb_build_object('on', false, 'left_s', 0, 'closed_ms', CASE WHEN pol.id IS NULL THEN NULL WHEN pol.enabled AND pol.lease_until IS NOT NULL THEN desk.bridge_ms(least(pol.lease_until, clock_timestamp())) ELSE desk.bridge_ms(pol.at) END);
END $f$;

-- the receipt body: the five checks, their times and the run code, as of a moment; the same call is made again at the seal and must give the same text (U12-20, U12-21) ------------------------------------------
CREATE OR REPLACE FUNCTION desk.setup_receipt_body(p_run bigint, p_as_of timestamptz) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '4s' AS $f$
DECLARE r desk.fadm_setup_run; en desk.fadm_setup_run_end; c jsonb;
BEGIN
  SELECT * INTO r FROM desk.fadm_setup_run x WHERE x.id = p_run;
  IF NOT FOUND THEN RETURN NULL; END IF;
  SELECT * INTO en FROM desk.fadm_setup_run_end x WHERE x.run_id = p_run AND x.outcome = 'passed';
  IF NOT FOUND OR p_as_of < en.ended_at THEN RETURN NULL; END IF;
  c := desk.setup_checks(r.pin_seen, p_as_of) - 'receipt' - 'set_up_ms';
  RETURN jsonb_build_object('v', 1, 'as_of_ms', desk.bridge_ms(p_as_of), 'run', r.code, 'checks', c,
    'test_run', jsonb_build_object('case', en.case_no, 'whole_ms', en.whole_ms, 'ended_ms', desk.bridge_ms(en.ended_at), 'stages', en.stages));
END $f$;

CREATE OR REPLACE FUNCTION desk.setup_receipt_hash(p_prev bytea, p_end_hash bytea, p_sealed timestamptz, p_as_of timestamptz, p_body_hash bytea, p_ed bytea, p_pq bytea) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || p_end_hash || convert_to('AD81.receipt.v1|' || extract(epoch FROM p_sealed)::text || '|' || extract(epoch FROM p_as_of)::text || '|' || encode(p_body_hash, 'hex') || '|' || encode(p_ed, 'hex') || '|' || encode(p_pq, 'hex'), 'UTF8'))
$f$;
CREATE OR REPLACE FUNCTION desk.setup_receipt_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea; en desk.fadm_setup_run_end; b jsonb;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.setup_receipt_chain', 0));
  SELECT * INTO en FROM desk.fadm_setup_run_end WHERE run_id = NEW.run_id AND outcome = 'passed';
  IF NOT FOUND THEN RAISE EXCEPTION 'a setup receipt may only seal a passed run' USING ERRCODE = 'insufficient_privilege'; END IF;
  b := desk.setup_receipt_body(NEW.run_id, NEW.as_of);
  IF b IS NULL OR b IS DISTINCT FROM NEW.body OR NEW.body_hash IS DISTINCT FROM sha256(convert_to(NEW.body::text, 'UTF8')) THEN
    RAISE EXCEPTION 'a setup receipt body must be what the Hub records show' USING ERRCODE = 'insufficient_privilege';
  END IF;
  NEW.sealed_at := clock_timestamp();
  SELECT row_hash INTO prev FROM desk.fadm_setup_receipt ORDER BY id DESC LIMIT 1;
  NEW.prev_hash := coalesce(prev, decode(repeat('00', 32), 'hex'));
  NEW.row_hash := desk.setup_receipt_hash(NEW.prev_hash, en.row_hash, NEW.sealed_at, NEW.as_of, NEW.body_hash, NEW.ed_sig_digest, NEW.pq_sig_digest);
  RETURN NEW;
END $f$;

-- the triggers, row level security and append-only guards (U12-22) --------------------------------------------------------------------------------------------------------------------------------------
DROP TRIGGER IF EXISTS setup_run_tr ON desk.fadm_setup_run;
CREATE TRIGGER setup_run_tr BEFORE INSERT ON desk.fadm_setup_run FOR EACH ROW EXECUTE FUNCTION desk.setup_run_chain();
DROP TRIGGER IF EXISTS setup_end_tr ON desk.fadm_setup_run_end;
CREATE TRIGGER setup_end_tr BEFORE INSERT ON desk.fadm_setup_run_end FOR EACH ROW EXECUTE FUNCTION desk.setup_end_chain();
DROP TRIGGER IF EXISTS setup_receipt_tr ON desk.fadm_setup_receipt;
CREATE TRIGGER setup_receipt_tr BEFORE INSERT ON desk.fadm_setup_receipt FOR EACH ROW EXECUTE FUNCTION desk.setup_receipt_chain();
DO $p$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['fadm_setup_run', 'fadm_setup_run_end', 'fadm_setup_receipt'] LOOP
    EXECUTE format('ALTER TABLE desk.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE desk.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('REVOKE ALL ON desk.%I FROM PUBLIC', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON desk.%I', t || '_ro', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON desk.%I FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only()', t || '_ro', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON desk.%I', t || '_tr', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE TRUNCATE ON desk.%I FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only()', t || '_tr', t);
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = t AND policyname = 'p_bridge_none') THEN
      EXECUTE format('CREATE POLICY p_bridge_none ON desk.%I FOR ALL USING (false) WITH CHECK (false)', t);
    END IF;
  END LOOP;
END $p$;

-- THE MERKLE HEAD of the receipts (RFC 9162): the leaves are the row hashes in order ------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.setup_head() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
  SELECT jsonb_build_object('size', count(*), 'root', encode(desk.bridge_rel_mth(coalesce(array_agg(r.row_hash ORDER BY r.id), '{}'::bytea[])), 'hex')) FROM desk.fadm_setup_receipt r
$f$;

-- THE CHAINS, recomputed (U12-23): the first chain that fails names itself ------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_setup_verify() RETURNS text LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '60s' AS $f$
DECLARE prev bytea := decode(repeat('00', 32), 'hex'); x record; en bytea;
BEGIN
  FOR x IN SELECT * FROM desk.fadm_setup_run ORDER BY id LOOP
    IF x.prev_hash <> prev OR x.row_hash <> desk.setup_run_hash(x.prev_hash, x.started_at, x.code, x.owner, x.key_id, x.pin_seen) THEN RETURN 'run_chain'; END IF;
    prev := x.row_hash;
  END LOOP;
  prev := decode(repeat('00', 32), 'hex');
  FOR x IN SELECT e.*, r.row_hash AS run_hash FROM desk.fadm_setup_run_end e JOIN desk.fadm_setup_run r ON r.id = e.run_id ORDER BY e.id LOOP
    IF x.prev_hash <> prev OR x.row_hash <> desk.setup_end_hash(x.prev_hash, x.run_hash, x.ended_at, x.outcome, x.stopped, x.reason, x.why, x.half, x.case_no, x.whole_ms, x.stages) THEN RETURN 'end_chain'; END IF;
    prev := x.row_hash;
  END LOOP;
  prev := decode(repeat('00', 32), 'hex');
  FOR x IN SELECT c.*, e.row_hash AS end_hash FROM desk.fadm_setup_receipt c JOIN desk.fadm_setup_run_end e ON e.run_id = c.run_id ORDER BY c.id LOOP
    IF x.prev_hash <> prev OR x.row_hash <> desk.setup_receipt_hash(x.prev_hash, x.end_hash, x.sealed_at, x.as_of, x.body_hash, x.ed_sig_digest, x.pq_sig_digest) OR x.body_hash <> sha256(convert_to(x.body::text, 'UTF8')) THEN RETURN 'receipt_chain'; END IF;
    prev := x.row_hash;
  END LOOP;
  RETURN 'ok';
END $f$;

-- THE COHERENCE AUDIT (U12-24): every passed run still stands on its records, every receipt belongs to a passed run, no run ended before it began ------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.setup_audit() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
  SELECT jsonb_build_object('ends', count(*),
    'unsupported', count(*) FILTER (WHERE e.outcome = 'passed' AND (desk.setup_stages(e.run_id, e.ended_at) ->> 'state') IS DISTINCT FROM 'passed'),
    'backwards', count(*) FILTER (WHERE e.ended_at < r.started_at),
    'ok', count(*) FILTER (WHERE (e.outcome = 'passed' AND (desk.setup_stages(e.run_id, e.ended_at) ->> 'state') IS DISTINCT FROM 'passed') OR e.ended_at < r.started_at) = 0)
  FROM desk.fadm_setup_run_end e JOIN desk.fadm_setup_run r ON r.id = e.run_id
$f$;

-- THE RUN CLOSES ITSELF (U12-9): the first look after the records say so writes the end line; fail soft ---------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.setup_run_close(p_run bigint) RETURNS text LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '6s' AS $f$
DECLARE st jsonb; ow uuid;
BEGIN
  IF EXISTS (SELECT 1 FROM desk.fadm_setup_run_end WHERE run_id = p_run) THEN RETURN 'closed'; END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('bridge.setup.close.' || p_run::text, 0));
  IF EXISTS (SELECT 1 FROM desk.fadm_setup_run_end WHERE run_id = p_run) THEN RETURN 'closed'; END IF;
  st := desk.setup_stages(p_run, clock_timestamp());
  IF st IS NULL THEN RETURN 'unknown'; END IF;
  IF (st ->> 'state') NOT IN ('passed', 'did_not_pass') THEN RETURN 'open'; END IF;
  SELECT owner INTO ow FROM desk.fadm_setup_run WHERE id = p_run;
  BEGIN
    INSERT INTO desk.fadm_setup_run_end (run_id, ended_at, outcome, stopped, reason, why, half, case_no, whole_ms, stages, prev_hash, row_hash)
      VALUES (p_run, clock_timestamp(), st ->> 'state', (st ->> 'stopped')::smallint, st ->> 'reason', st ->> 'why', st ->> 'half', st ->> 'case_no', (st ->> 'whole_ms')::integer, st -> 'stages', decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));
  EXCEPTION WHEN OTHERS THEN RETURN 'open';                                              -- the records moved between the reading and the writing: the next look decides
  END;
  PERFORM desk.fadm_audit(ow, 'bridge.setup_run_end', jsonb_build_object('outcome', st ->> 'state', 'stopped', st -> 'stopped', 'reason', st ->> 'reason'));
  RETURN st ->> 'state';
END $f$;

-- the JSON of a finished run (from its end line) and of an open run (from the live reading) -------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.setup_run_json(p_run bigint) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '4s' AS $f$
DECLARE r desk.fadm_setup_run; en desk.fadm_setup_run_end; st jsonb;
BEGIN
  SELECT * INTO r FROM desk.fadm_setup_run x WHERE x.id = p_run;
  IF NOT FOUND THEN RETURN NULL; END IF;
  SELECT * INTO en FROM desk.fadm_setup_run_end x WHERE x.run_id = p_run;
  IF FOUND THEN
    RETURN jsonb_build_object('code', r.code, 'company', 'TEST-' || r.code, 'started_ms', desk.bridge_ms(r.started_at), 'expires_ms', desk.bridge_ms(r.expires_at), 'ended_ms', desk.bridge_ms(en.ended_at), 'left_s', 0,
      'state', en.outcome, 'stopped', en.stopped, 'reason', en.reason, 'why', en.why, 'half', en.half, 'case_no', en.case_no, 'whole_ms', en.whole_ms, 'stages', en.stages);
  END IF;
  st := desk.setup_stages(p_run, clock_timestamp());
  RETURN jsonb_build_object('code', r.code, 'company', 'TEST-' || r.code, 'started_ms', desk.bridge_ms(r.started_at), 'expires_ms', desk.bridge_ms(r.expires_at), 'ended_ms', NULL, 'left_s', greatest(0, floor(extract(epoch FROM (r.expires_at - clock_timestamp())))::bigint),
    'state', st ->> 'state', 'stopped', st -> 'stopped', 'reason', st ->> 'reason', 'why', st ->> 'why', 'half', st ->> 'half', 'case_no', st ->> 'case_no', 'whole_ms', st -> 'whole_ms', 'stages', st -> 'stages');
END $f$;

-- 4) THE STATE DOOR (U12-2): everything the screen draws, in one closed answer ----------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_setup_state(p_actor uuid, p_pin text DEFAULT 'unknown') RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '15s' SET lock_timeout = '2s' AS $f$
DECLARE t timestamptz; x record; cur bigint; lastr bigint; chk jsonb; rcpt jsonb; due boolean; setup_ms bigint; head jsonb;
BEGIN
  IF NOT desk.setup_owner_ok(p_actor) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF p_pin IS NULL OR p_pin NOT IN ('set', 'not_set', 'unknown') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT pg_try_advisory_xact_lock(hashtextextended('bridge.setup.run.' || p_actor::text, 0)) THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  t := clock_timestamp();
  PERFORM pg_advisory_xact_lock(hashtextextended('bridge.setup_view.' || p_actor::text, 0));
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.setup_view' AND actor = p_actor AND ts > clock_timestamp() - interval '10 minutes') THEN
    PERFORM desk.fadm_audit(p_actor, 'bridge.setup_view', '{}'::jsonb);
  END IF;
  -- the runs of this owner that the records have already decided are closed now (fail soft: a failed close never stops the screen)
  FOR x IN SELECT r.id FROM desk.fadm_setup_run r WHERE r.owner = p_actor AND NOT EXISTS (SELECT 1 FROM desk.fadm_setup_run_end e WHERE e.run_id = r.id) AND r.started_at > t - interval '2 days' ORDER BY r.id LIMIT 20 LOOP
    BEGIN PERFORM desk.setup_run_close(x.id); EXCEPTION WHEN OTHERS THEN NULL; END;
  END LOOP;
  SELECT r.id INTO cur FROM desk.fadm_setup_run r WHERE r.owner = p_actor AND NOT EXISTS (SELECT 1 FROM desk.fadm_setup_run_end e WHERE e.run_id = r.id) AND r.expires_at > clock_timestamp() ORDER BY r.id DESC LIMIT 1;
  SELECT e.run_id INTO lastr FROM desk.fadm_setup_run_end e JOIN desk.fadm_setup_run r ON r.id = e.run_id WHERE r.owner = p_actor ORDER BY e.id DESC LIMIT 1;
  chk := desk.setup_checks(p_pin, t);
  SELECT jsonb_build_object('n', c.id, 'sealed_ms', desk.bridge_ms(c.sealed_at), 'body_hash', encode(c.body_hash, 'hex'), 'run', r.code) INTO rcpt FROM desk.fadm_setup_receipt c JOIN desk.fadm_setup_run r ON r.id = c.run_id ORDER BY c.id DESC LIMIT 1;
  due := EXISTS (SELECT 1 FROM desk.fadm_setup_run_end e WHERE e.outcome = 'passed' AND NOT EXISTS (SELECT 1 FROM desk.fadm_setup_receipt c WHERE c.run_id = e.run_id));
  head := desk.setup_head();
  RETURN jsonb_build_object('why', 'ok', 'v', 1, 'now', desk.bridge_ms(t), 'link', desk.setup_link(), 'checks', chk - 'set_up_ms', 'set_up_ms', chk -> 'set_up_ms',
    'run', CASE WHEN cur IS NOT NULL THEN desk.setup_run_json(cur) END, 'last', CASE WHEN lastr IS NOT NULL AND lastr IS DISTINCT FROM cur THEN desk.setup_run_json(lastr) END,
    'receipt', rcpt, 'receipt_due', due, 'head', head, 'limits', jsonb_build_object('run_minutes', 15, 'runs_per_hour', 12, 'min_age_warn', 80, 'min_age_critical', 90));
END $f$;

-- 5) THE START DOOR (U12-3): one open run per owner; refuses while the window is closed or no key is live ----------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_setup_start(p_actor uuid, p_pin text DEFAULT 'unknown') RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' SET lock_timeout = '2s' AS $f$
DECLARE k desk.fadm_bridge_key; cur bigint; c text; i integer; nid bigint; n bigint;
BEGIN
  IF NOT desk.setup_owner_ok(p_actor) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF p_pin IS NULL OR p_pin NOT IN ('set', 'not_set', 'unknown') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT pg_try_advisory_xact_lock(hashtextextended('bridge.setup.start.' || p_actor::text, 0)) THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  -- decided runs are closed first, so an ended run never counts as the open one
  FOR cur IN SELECT r.id FROM desk.fadm_setup_run r WHERE r.owner = p_actor AND NOT EXISTS (SELECT 1 FROM desk.fadm_setup_run_end e WHERE e.run_id = r.id) AND r.started_at > clock_timestamp() - interval '2 days' ORDER BY r.id LIMIT 20 LOOP
    BEGIN PERFORM desk.setup_run_close(cur); EXCEPTION WHEN OTHERS THEN NULL; END;
  END LOOP;
  SELECT r.id INTO cur FROM desk.fadm_setup_run r WHERE r.owner = p_actor AND NOT EXISTS (SELECT 1 FROM desk.fadm_setup_run_end e WHERE e.run_id = r.id) AND r.expires_at > clock_timestamp() ORDER BY r.id DESC LIMIT 1;
  IF cur IS NOT NULL THEN RETURN jsonb_build_object('why', 'ok', 'same', true, 'run', desk.setup_run_json(cur)); END IF;            -- pressing Start twice gives the same open run, never a second one
  IF NOT desk.fadm_bridge_on() THEN RETURN jsonb_build_object('why', 'window_closed'); END IF;
  SELECT * INTO k FROM desk.fadm_bridge_key x WHERE x.retired_at IS NULL ORDER BY x.at DESC LIMIT 1;
  IF k.key_id IS NULL THEN RETURN jsonb_build_object('why', 'no_key'); END IF;
  SELECT count(*) INTO n FROM desk.fadm_setup_run r WHERE r.owner = p_actor AND r.started_at > clock_timestamp() - interval '1 hour';
  IF n >= 12 THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  FOR i IN 1..40 LOOP
    c := upper(substr(encode(sha256(convert_to(gen_random_uuid()::text, 'UTF8')), 'hex'), 1, 4));
    EXIT WHEN NOT EXISTS (SELECT 1 FROM desk.fadm_setup_run WHERE code = c);
    c := NULL;
  END LOOP;
  IF c IS NULL THEN RETURN jsonb_build_object('why', 'data_unavailable'); END IF;
  INSERT INTO desk.fadm_setup_run (code, owner, key_id, pin_seen, started_at, expires_at, prev_hash, row_hash)
    VALUES (c, p_actor, k.key_id, p_pin, clock_timestamp(), clock_timestamp() + interval '15 minutes', decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex')) RETURNING id INTO nid;
  PERFORM desk.fadm_audit(p_actor, 'bridge.setup_start', '{}'::jsonb);
  RETURN jsonb_build_object('why', 'ok', 'same', false, 'run', desk.setup_run_json(nid));
END $f$;

-- 6) THE RECEIPT DOORS (U12-18, U12-19, U12-20): ask what is due, the Rust door signs the body hash with BOTH algorithms, then the Hub seals it -------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_setup_receipt_due(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '8s' AS $f$
DECLARE e desk.fadm_setup_run_end; t timestamptz; b jsonb;
BEGIN
  IF NOT desk.setup_owner_ok(p_actor) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  SELECT * INTO e FROM desk.fadm_setup_run_end x WHERE x.outcome = 'passed' AND NOT EXISTS (SELECT 1 FROM desk.fadm_setup_receipt c WHERE c.run_id = x.run_id) ORDER BY x.id LIMIT 1;
  IF e.id IS NULL THEN RETURN jsonb_build_object('why', 'ok', 'due', false); END IF;
  t := date_trunc('milliseconds', clock_timestamp());
  b := desk.setup_receipt_body(e.run_id, t);
  IF b IS NULL THEN RETURN jsonb_build_object('why', 'ok', 'due', false); END IF;
  RETURN jsonb_build_object('why', 'ok', 'due', true, 'run', e.run_id, 'as_of_us', desk.setup_us(t), 'body_hash', encode(sha256(convert_to(b::text, 'UTF8')), 'hex'));
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_setup_seal(p_actor uuid, p_run bigint, p_as_of_us bigint, p_body_hash bytea, p_ed bytea, p_pq bytea) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '8s' SET lock_timeout = '2s' AS $f$
DECLARE t timestamptz; b jsonb; n bigint;
BEGIN
  IF NOT desk.setup_owner_ok(p_actor) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF p_run IS NULL OR p_as_of_us IS NULL OR p_body_hash IS NULL OR p_ed IS NULL OR p_pq IS NULL OR octet_length(p_body_hash) <> 32 OR octet_length(p_ed) <> 32 OR octet_length(p_pq) <> 32 OR p_ed = p_pq THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  t := desk.setup_from_us(p_as_of_us);
  IF t > clock_timestamp() OR t < clock_timestamp() - interval '120 seconds' THEN RETURN jsonb_build_object('why', 'stale'); END IF;   -- the body hash must be fresh: signed within the last two minutes
  PERFORM pg_advisory_xact_lock(hashtextextended('bridge.setup.seal.' || p_run::text, 0));
  SELECT c.id INTO n FROM desk.fadm_setup_receipt c WHERE c.run_id = p_run;
  IF n IS NOT NULL THEN RETURN jsonb_build_object('why', 'ok', 'n', n, 'same', true); END IF;
  b := desk.setup_receipt_body(p_run, t);
  IF b IS NULL THEN RETURN jsonb_build_object('why', 'unknown'); END IF;
  IF sha256(convert_to(b::text, 'UTF8')) <> p_body_hash THEN RETURN jsonb_build_object('why', 'moved'); END IF;                  -- the records moved since the hash was signed: ask again
  BEGIN
    INSERT INTO desk.fadm_setup_receipt (run_id, sealed_at, as_of, body, body_hash, ed_sig_digest, pq_sig_digest, prev_hash, row_hash)
      VALUES (p_run, clock_timestamp(), t, b, p_body_hash, p_ed, p_pq, decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex')) RETURNING id INTO n;
  EXCEPTION WHEN OTHERS THEN RETURN jsonb_build_object('why', 'refused');
  END;
  PERFORM desk.fadm_audit(p_actor, 'bridge.setup_receipt', jsonb_build_object('n', n));
  RETURN jsonb_build_object('why', 'ok', 'n', n, 'same', false);
END $f$;

-- 7) THE CHECK DOOR (U12-23, U12-24): five methods, the first that fails names itself in the ledger (a closed word), the screen only hears ok or broken -------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_setup_check(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '90s' SET lock_timeout = '2s' AS $f$
DECLARE why text := 'ok'; v text; au jsonb; nr bigint; ne bigint; nc bigint; tot bigint; prev_tot bigint; h jsonb;
BEGIN
  IF NOT desk.setup_owner_ok(p_actor) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF NOT pg_try_advisory_xact_lock(hashtextextended('bridge.setup_check.' || p_actor::text, 0)) THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.setup_check' AND actor = p_actor AND ts > clock_timestamp() - interval '10 seconds') THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  SELECT count(*) INTO nr FROM desk.fadm_setup_run; SELECT count(*) INTO ne FROM desk.fadm_setup_run_end; SELECT count(*) INTO nc FROM desk.fadm_setup_receipt;
  tot := nr + ne + nc;
  SELECT (detail ->> 'rows')::bigint INTO prev_tot FROM desk.fadm_ledger WHERE kind = 'bridge.setup_check' AND detail -> 'rows' IS NOT NULL ORDER BY seq DESC LIMIT 1;
  v := desk.fadm_setup_verify(); au := desk.setup_audit(); h := desk.setup_head();
  IF v <> 'ok' THEN why := v;                                                           -- run_chain, end_chain or receipt_chain
  ELSIF (au ->> 'ok')::boolean IS NOT TRUE THEN why := 'coherence';
  ELSIF prev_tot IS NOT NULL AND tot < prev_tot THEN why := 'shrunk';                    -- the count of lines only ever grows: a smaller count means a line was cut off the end of a chain
  END IF;
  PERFORM desk.fadm_audit(p_actor, 'bridge.setup_check', jsonb_build_object('result', CASE WHEN why = 'ok' THEN 'ok' ELSE 'broken' END, 'rows', tot, 'why', why));
  RETURN jsonb_build_object('why', 'ok', 'result', CASE WHEN why = 'ok' THEN 'ok' ELSE 'broken' END, 'runs', nr, 'ends', ne, 'receipts', nc, 'head', h, 'checked_at', desk.bridge_ms(clock_timestamp()));
END $f$;

-- 8) WHO MAY RUN WHAT (U12-22): PUBLIC nothing; the app login only the five doors ----------------------------------------------------------------------------------------------------------------------------
REVOKE ALL ON FUNCTION desk.setup_owner_ok(uuid), desk.setup_key_level(integer), desk.setup_us(timestamptz), desk.setup_from_us(bigint), desk.setup_run_hash(bytea, timestamptz, text, uuid, text, text), desk.setup_run_chain(),
  desk.setup_reason(text, boolean), desk.setup_stages(bigint, timestamptz), desk.setup_end_hash(bytea, bytea, timestamptz, text, smallint, text, text, text, text, integer, jsonb), desk.setup_end_chain(),
  desk.setup_checks(text, timestamptz), desk.setup_link(), desk.setup_receipt_body(bigint, timestamptz), desk.setup_receipt_hash(bytea, bytea, timestamptz, timestamptz, bytea, bytea, bytea), desk.setup_receipt_chain(),
  desk.setup_head(), desk.fadm_setup_verify(), desk.setup_audit(), desk.setup_run_close(bigint), desk.setup_run_json(bigint),
  desk.fadm_setup_state(uuid, text), desk.fadm_setup_start(uuid, text), desk.fadm_setup_receipt_due(uuid), desk.fadm_setup_seal(uuid, bigint, bigint, bytea, bytea, bytea), desk.fadm_setup_check(uuid) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  REVOKE ALL ON FUNCTION desk.setup_owner_ok(uuid), desk.setup_key_level(integer), desk.setup_us(timestamptz), desk.setup_from_us(bigint), desk.setup_run_hash(bytea, timestamptz, text, uuid, text, text), desk.setup_run_chain(),
    desk.setup_reason(text, boolean), desk.setup_stages(bigint, timestamptz), desk.setup_end_hash(bytea, bytea, timestamptz, text, smallint, text, text, text, text, integer, jsonb), desk.setup_end_chain(),
    desk.setup_checks(text, timestamptz), desk.setup_link(), desk.setup_receipt_body(bigint, timestamptz), desk.setup_receipt_hash(bytea, bytea, timestamptz, timestamptz, bytea, bytea, bytea), desk.setup_receipt_chain(),
    desk.setup_head(), desk.fadm_setup_verify(), desk.setup_audit(), desk.setup_run_close(bigint), desk.setup_run_json(bigint) FROM desk_app;
  REVOKE ALL ON desk.fadm_setup_run, desk.fadm_setup_run_end, desk.fadm_setup_receipt FROM desk_app;
  GRANT EXECUTE ON FUNCTION desk.fadm_setup_state(uuid, text), desk.fadm_setup_start(uuid, text), desk.fadm_setup_receipt_due(uuid), desk.fadm_setup_seal(uuid, bigint, bigint, bytea, bytea, bytea), desk.fadm_setup_check(uuid) TO desk_app;
END IF; END $g$;

-- SELFTEST (rolled back; P0BF9 = success). Every fact below is true on ANY database, empty or full of real traffic (his 9 Dec rule learned from AD76) ---------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad81_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD81 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE sfx text := replace(gen_random_uuid()::text, '-', ''); o uuid; o2 uuid; h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  k text := 'bridge-key-81'; fp bytea := sha256(convert_to('fp-' || sfx, 'UTF8')); t1 bytea := sha256(convert_to('u1-' || sfx, 'UTF8')); t2 bytea := sha256(convert_to('u2-' || sfx, 'UTF8')); t3 bytea := sha256(convert_to('u3-' || sfx, 'UTF8')); t4 bytea := sha256(convert_to('u4-' || sfx, 'UTF8'));
  r jsonb; v jsonb; c1 text; c2 text; c3 text; run1 bigint; run2 bigint; run3 bigint; st jsonb; nh bytea; cn text; due jsonb; sl jsonb; us bigint; ed bytea := sha256(convert_to('ed-' || sfx, 'UTF8')); pq bytea := sha256(convert_to('pq-' || sfx, 'UTF8'));
  cls text; can_rep boolean; rcpt_before bigint; n0 bigint; bad boolean; zero32 bytea := decode(repeat('00', 32), 'hex'); sv desk.fadm_setup_receipt%ROWTYPE; hd jsonb;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o81-' || sfx || '@selftest.invalid', 'AD81 Owner', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a81-' || sfx || '@selftest.invalid', 'AD81 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  -- WHO (U12-1): the owner alone, on every door; a stranger and an agent get the closed word and nothing else
  PERFORM pg_temp.ad81_ok(desk.fadm_setup_state(o2) ->> 'why' = 'not_owner' AND desk.fadm_setup_start(o2) ->> 'why' = 'not_owner' AND desk.fadm_setup_check(o2) ->> 'why' = 'not_owner' AND desk.fadm_setup_receipt_due(o2) ->> 'why' = 'not_owner'
    AND desk.fadm_setup_seal(o2, 1, 1, ed, ed, pq) ->> 'why' = 'not_owner' AND desk.fadm_setup_state(gen_random_uuid()) ->> 'why' = 'not_owner' AND desk.fadm_setup_state(NULL) ->> 'why' = 'not_owner', 'only the owner reaches any of the five doors');
  PERFORM pg_temp.ad81_ok(desk.fadm_setup_state(o, 'maybe') ->> 'why' = 'bad_input' AND desk.fadm_setup_start(o, NULL) ->> 'why' = 'bad_input', 'a pin word outside set, not_set, unknown is refused');
  PERFORM pg_temp.ad81_ok(desk.setup_key_level(0) = 'fine' AND desk.setup_key_level(79) = 'fine' AND desk.setup_key_level(80) = 'warn' AND desk.setup_key_level(89) = 'warn' AND desk.setup_key_level(90) = 'critical' AND desk.setup_key_level(NULL) IS NULL, 'the key age level warns at 80 and is critical at 90');
  PERFORM pg_temp.ad81_ok(desk.setup_reason('off', true) = 'window_closed' AND desk.setup_reason('key', false) = 'window_closed' AND desk.setup_reason('key', true) = 'key' AND desk.setup_reason('sig', true) = 'sig' AND desk.setup_reason('stale', true) = 'stale'
    AND desk.setup_reason('replay', true) = 'replay' AND desk.setup_reason('digest', true) = 'digest' AND desk.setup_reason('rate', true) = 'other' AND desk.setup_reason(NULL, true) = 'other', 'the plain reason comes from the link history and a word outside the list is other');
  IF (SELECT count(*) FROM desk.fadm_bridge_arrival WHERE at > clock_timestamp() - interval '1 minute') >= 150 THEN
    RAISE EXCEPTION 'AD81 selftest: the Hub took 150 or more arrival lines in the last minute (the AD71 flood guard stops at 200); run it again in a minute';
  END IF;
  PERFORM desk.fadm_bridge_lease_close(o, sha256(convert_to('u0-' || sfx, 'UTF8')));          -- the test starts with the link window closed, whatever it was before (rolled back with the test)
  PERFORM pg_temp.ad81_ok(NOT desk.fadm_bridge_on(), 'the test starts with the link window closed');
  -- the first look: closed link, the closed answer shape, nothing written to the records but one ledger line per 10 minutes (U12-2)
  PERFORM desk.fadm_bridge_key_register(o, k, fp);
  n0 := (SELECT count(*) FROM desk.fadm_setup_run);
  v := desk.fadm_setup_state(o);
  PERFORM pg_temp.ad81_ok(v ->> 'why' = 'ok' AND (v ->> 'v')::int = 1 AND (v -> 'link' ->> 'on')::boolean IS FALSE AND v -> 'run' = 'null'::jsonb AND jsonb_typeof(v -> 'checks') = 'object' AND (v -> 'checks' -> 'key' ->> 'state') = 'live' AND (v -> 'checks' -> 'key' ->> 'id') = k
    AND (v -> 'checks' -> 'key' ->> 'level') = 'fine' AND (v -> 'checks' -> 'pin' ->> 'seen') = 'unknown' AND (v -> 'head' ->> 'size') IS NOT NULL AND (SELECT count(*) FROM desk.fadm_setup_run) = n0, 'the first look answers the closed shape and writes no run');
  PERFORM desk.fadm_setup_state(o); PERFORM desk.fadm_setup_state(o);
  PERFORM pg_temp.ad81_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.setup_view' AND actor = o) = 1 AND NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.setup_view' AND actor = o AND detail::text <> '{}'), 'three looks write ONE ledger line and it names nothing');
  PERFORM pg_temp.ad81_ok(v::text !~* '(fingerprint|nonce|signature|secret|touch|pw_hash)' AND v::text NOT LIKE '%' || sfx || '%', 'the answer names no fingerprint, nonce, signature, touch or id of this test');
  -- START (U12-3): refused while the window is closed; one open run; the same run twice; no second run
  PERFORM pg_temp.ad81_ok(desk.fadm_setup_start(o) ->> 'why' = 'window_closed', 'Start is refused while the link window is closed');
  PERFORM pg_temp.ad81_ok(desk.fadm_bridge_lease_open(o, 60, fp, t1) ->> 'why' = 'ok' AND desk.fadm_bridge_on(), 'the owner opens a window for this test');
  r := desk.fadm_setup_start(o, 'set');
  c1 := r -> 'run' ->> 'code';
  PERFORM pg_temp.ad81_ok(r ->> 'why' = 'ok' AND (r ->> 'same')::boolean IS FALSE AND c1 ~ '^[0-9A-F]{4}$' AND (r -> 'run' ->> 'company') = 'TEST-' || c1 AND (r -> 'run' ->> 'state') = 'open' AND (r -> 'run' ->> 'left_s')::int BETWEEN 880 AND 900, 'Start makes one run with a four letter code, its TEST- company and 15 minutes');
  r := desk.fadm_setup_start(o, 'set');
  PERFORM pg_temp.ad81_ok(r ->> 'why' = 'ok' AND (r ->> 'same')::boolean IS TRUE AND (r -> 'run' ->> 'code') = c1 AND (SELECT count(*) FROM desk.fadm_setup_run) = n0 + 1, 'pressing Start twice gives the same run and never a second one');
  SELECT id INTO run1 FROM desk.fadm_setup_run WHERE code = c1;
  PERFORM pg_temp.ad81_ok((SELECT pin_seen FROM desk.fadm_setup_run WHERE id = run1) = 'set' AND (SELECT expires_at - started_at FROM desk.fadm_setup_run WHERE id = run1) = interval '15 minutes', 'the run records the pin word and its own 15 minutes (made by the database)');
  st := desk.setup_stages(run1);
  PERFORM pg_temp.ad81_ok(st ->> 'state' = 'open' AND st -> 'stages' -> 0 ->> 'st' = 'waiting' AND st -> 'stages' -> 1 ->> 'st' = 'next' AND st -> 'stages' -> 5 ->> 'st' = 'next', 'an open run waits at stage one and the others say next');
  PERFORM pg_temp.ad81_ok((desk.setup_stages(run1, clock_timestamp() + interval '16 minutes') ->> 'state') = 'did_not_pass' AND (desk.setup_stages(run1, clock_timestamp() + interval '16 minutes') ->> 'reason') = 'none' AND (desk.setup_stages(run1, clock_timestamp() + interval '16 minutes') -> 'stages' -> 0 ->> 'st') = 'missing' AND (desk.setup_stages(run1, clock_timestamp() + interval '16 minutes') -> 'stages' -> 1 ->> 'st') = 'not_reached', 'a run nothing reaches in 15 minutes says none: No test arrived, stage one missing, the rest not reached');
  -- THE REAL PATH: a signed TEST- matter crosses, becomes a case, closes itself and stays out of the counts (the AD56 door), then the Hub's own line for it
  nh := sha256(convert_to('esc1' || sfx, 'UTF8'));
  r := desk.fadm_bridge_escalate(nh, k, clock_timestamp(), 'rq' || substr(sfx, 1, 20), 'TEST-' || c1, 'other', 'normal', '');
  cn := r ->> 'case_no';
  PERFORM pg_temp.ad81_ok(r ->> 'why' = 'ok' AND cn IS NOT NULL, 'the TEST- matter makes a case');
  st := desk.setup_stages(run1);
  PERFORM pg_temp.ad81_ok(st ->> 'state' = 'open' AND st -> 'stages' -> 0 ->> 'st' = 'waiting', 'a case alone is not an arrival: the stages wait for the arrival line the Hub writes');
  PERFORM desk.fadm_bridge_arrival_note(nh, 'escalate', k, 'accepted', 'ok', 'rq' || substr(sfx, 1, 20), 'TEST-' || c1, clock_timestamp() - interval '30 milliseconds', 12, true, true, cn);
  st := desk.setup_stages(run1);
  PERFORM pg_temp.ad81_ok(st ->> 'state' = 'passed' AND (st ->> 'case_no') = cn AND (SELECT bool_and(x ->> 'st' = 'done') FROM jsonb_array_elements(st -> 'stages') x) AND (st ->> 'whole_ms')::int BETWEEN 0 AND 60000 AND st ->> 'stopped' IS NULL, 'the six stages are done and the run passes');
  PERFORM pg_temp.ad81_ok((SELECT count(*) FROM desk.fadm_escalation c WHERE c.case_no = cn AND c.company_ref NOT LIKE 'TEST-%' AND c.case_no NOT IN (SELECT t.case_no FROM desk.fadm_bridge_test_case t)) = 0, 'stage six: the Hub counting rule finds the test case 0 times');
  PERFORM pg_temp.ad81_ok((SELECT count(*) FROM jsonb_array_elements(st -> 'stages') x WHERE x ->> 'at_ms' IS NOT NULL) = 6 AND (st -> 'stages' -> 3 ->> 'at_ms')::int >= 0, 'every stage that is done carries a real time from a record');
  -- the first look after the records say so ends the run by itself; the end line carries the same stages; nothing is invented
  v := desk.fadm_setup_state(o);
  PERFORM pg_temp.ad81_ok((SELECT outcome FROM desk.fadm_setup_run_end WHERE run_id = run1) = 'passed' AND (v -> 'last' ->> 'state') = 'passed' AND (v -> 'last' ->> 'code') = c1 AND v -> 'run' = 'null'::jsonb AND (v ->> 'receipt_due')::boolean IS TRUE
    AND (SELECT stages FROM desk.fadm_setup_run_end WHERE run_id = run1) = st -> 'stages', 'the look closed the passed run with the same stages and says a receipt is due');
  PERFORM pg_temp.ad81_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.setup_run_end' AND actor IS NOT DISTINCT FROM o) = 1, 'the end of the run wrote one counts-only ledger line');
  -- THE RECEIPT (U12-18..21): due, signed by the Rust door (here: two different digests), sealed, chained, counted into a Merkle head
  due := desk.fadm_setup_receipt_due(o);
  PERFORM pg_temp.ad81_ok((due ->> 'due')::boolean IS TRUE AND (due ->> 'run')::bigint = run1 AND length(due ->> 'body_hash') = 64, 'the receipt is due with a body hash to sign');
  us := (due ->> 'as_of_us')::bigint;
  PERFORM pg_temp.ad81_ok(desk.fadm_setup_seal(o, run1, us, decode(due ->> 'body_hash', 'hex'), ed, ed) ->> 'why' = 'bad_input', 'two equal digests (one algorithm twice) are refused: both algorithms or no seal');
  PERFORM pg_temp.ad81_ok(desk.fadm_setup_seal(o, run1, us, sha256('wrong'::bytea), ed, pq) ->> 'why' = 'moved', 'a body hash that is not the Hub body is refused');
  PERFORM pg_temp.ad81_ok(desk.fadm_setup_seal(o, run1, us - 400000000, decode(due ->> 'body_hash', 'hex'), ed, pq) ->> 'why' = 'stale', 'a body hash signed too long ago is refused');
  r := desk.fadm_setup_seal(o, run1, us, decode(due ->> 'body_hash', 'hex'), ed, pq);
  PERFORM pg_temp.ad81_ok(r ->> 'why' = 'ok' AND (r ->> 'same')::boolean IS FALSE AND (SELECT count(*) FROM desk.fadm_setup_receipt WHERE run_id = run1) = 1, 'the receipt is sealed once');
  PERFORM pg_temp.ad81_ok(desk.fadm_setup_seal(o, run1, us, decode(due ->> 'body_hash', 'hex'), ed, pq) ->> 'same' = 'true' AND (SELECT count(*) FROM desk.fadm_setup_receipt WHERE run_id = run1) = 1, 'sealing again is idempotent and writes no second receipt');
  PERFORM pg_temp.ad81_ok((SELECT body ->> 'run' FROM desk.fadm_setup_receipt WHERE run_id = run1) = c1 AND (SELECT jsonb_typeof(body -> 'checks' -> 'key') FROM desk.fadm_setup_receipt WHERE run_id = run1) = 'object' AND (SELECT body -> 'checks' -> 'pin' ->> 'seen' FROM desk.fadm_setup_receipt WHERE run_id = run1) = 'set'
    AND (SELECT body_hash FROM desk.fadm_setup_receipt WHERE run_id = run1) = sha256(convert_to((SELECT body::text FROM desk.fadm_setup_receipt WHERE run_id = run1), 'UTF8')), 'the receipt carries the five checks, the pin word and its own body hash');
  PERFORM pg_temp.ad81_ok((desk.fadm_setup_receipt_due(o) ->> 'due')::boolean IS FALSE AND (desk.fadm_setup_state(o) ->> 'receipt_due')::boolean IS FALSE, 'nothing is due after the seal');
  hd := desk.setup_head();
  PERFORM pg_temp.ad81_ok((hd ->> 'size')::bigint >= 1 AND length(hd ->> 'root') = 64 AND (hd ->> 'root') = encode(desk.bridge_rel_mth((SELECT array_agg(row_hash ORDER BY id) FROM desk.fadm_setup_receipt)), 'hex'), 'the Merkle head counts every receipt (RFC 9162)');
  -- THE CHECK DOOR (U12-23, U12-24)
  PERFORM pg_temp.ad81_ok(desk.fadm_setup_verify() = 'ok' AND (desk.setup_audit() ->> 'ok') = 'true', 'on a healthy record the three chains verify and the coherence audit is clean');
  v := desk.fadm_setup_check(o);
  PERFORM pg_temp.ad81_ok(v ->> 'why' = 'ok' AND v ->> 'result' = 'ok' AND (v ->> 'receipts')::bigint >= 1 AND (v -> 'head' ->> 'root') = (hd ->> 'root'), 'the check recomputes everything and says ok with the head');
  PERFORM pg_temp.ad81_ok(desk.fadm_setup_check(o) ->> 'why' = 'slow_down', 'a second check inside 10 seconds is told to slow down');
  PERFORM pg_temp.ad81_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.setup_check' AND actor = o AND detail::text ~ '"result": "ok"') = 1, 'the check wrote one counts-only ledger line');
  -- A FAILURE, WITH THE LINK'S OWN HISTORY (U12-7): the window closes mid-run, the sender is turned away, the plain reason is Window was closed
  PERFORM pg_temp.ad81_ok(desk.fadm_bridge_lease_close(o, t2) ->> 'why' = 'ok' AND NOT desk.fadm_bridge_on(), 'the owner closes the window');
  PERFORM pg_temp.ad81_ok(desk.fadm_setup_start(o) ->> 'why' = 'window_closed', 'a new Start is refused again while the window is closed');
  PERFORM desk.fadm_bridge_lease_open(o, 60, fp, t3);
  r := desk.fadm_setup_start(o, 'set'); c2 := r -> 'run' ->> 'code'; SELECT id INTO run2 FROM desk.fadm_setup_run WHERE code = c2;
  PERFORM desk.fadm_bridge_lease_close(o, t4);
  PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('closed' || sfx, 'UTF8')), 'escalate', k, 'refused', 'key', NULL, NULL, clock_timestamp(), 1, NULL, NULL, NULL);
  st := desk.setup_stages(run2);
  PERFORM pg_temp.ad81_ok(st ->> 'state' = 'did_not_pass' AND st ->> 'reason' = 'window_closed' AND (st ->> 'stopped')::int = 1 AND st -> 'stages' -> 0 ->> 'st' = 'refused' AND st -> 'stages' -> 1 ->> 'st' = 'not_reached' AND st ->> 'why' = 'key', 'a refusal while the link was closed reads Window was closed at stage one, not a bare key word');
  cls := desk.setup_run_close(run2);                                                       -- a separate statement: the row the closer writes is read by the next one, never by the same one
  PERFORM pg_temp.ad81_ok(cls = 'did_not_pass' AND (SELECT reason FROM desk.fadm_setup_run_end WHERE run_id = run2) = 'window_closed' AND (SELECT half FROM desk.fadm_setup_run_end WHERE run_id = run2) IS NULL, 'the failed run is closed with the plain reason');
  -- a signature failure names the half (U12-7): reopen, a new run, the quantum-safe half failed
  PERFORM desk.fadm_bridge_lease_open(o, 60, fp, sha256(convert_to('u5-' || sfx, 'UTF8')));
  r := desk.fadm_setup_start(o); c3 := r -> 'run' ->> 'code'; SELECT id INTO run3 FROM desk.fadm_setup_run WHERE code = c3;
  PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('sig' || sfx, 'UTF8')), 'escalate', k, 'refused', 'sig', NULL, NULL, clock_timestamp(), 1, true, false, NULL);
  st := desk.setup_stages(run3);
  PERFORM pg_temp.ad81_ok(st ->> 'state' = 'did_not_pass' AND st ->> 'reason' = 'sig' AND st ->> 'half' = 'quantum' AND (st ->> 'stopped')::int = 2 AND st -> 'stages' -> 0 ->> 'st' = 'done' AND st -> 'stages' -> 1 ->> 'st' = 'refused', 'a signature failure stops at stage two and names the quantum-safe half');
  PERFORM desk.setup_run_close(run3);
  -- the run's end refuses a lie (U12-9): a passed end for a run with no evidence, a wrong reason, a second end, and a receipt for a failed run
  bad := false; BEGIN INSERT INTO desk.fadm_setup_run_end (run_id, ended_at, outcome, stopped, reason, why, case_no, whole_ms, stages, prev_hash, row_hash) SELECT run3, clock_timestamp(), 'passed', NULL, 'ok', 'ok', 'ESC-1', 1, st -> 'stages', zero32, zero32; EXCEPTION WHEN OTHERS THEN bad := true; END;
  PERFORM pg_temp.ad81_ok(bad, 'a passed end for a run that did not pass is refused by the table itself');
  bad := false; BEGIN INSERT INTO desk.fadm_setup_receipt (run_id, sealed_at, as_of, body, body_hash, ed_sig_digest, pq_sig_digest, prev_hash, row_hash) VALUES (run3, clock_timestamp(), clock_timestamp(), '{}'::jsonb, sha256('{}'::bytea), ed, pq, zero32, zero32); EXCEPTION WHEN OTHERS THEN bad := true; END;
  PERFORM pg_temp.ad81_ok(bad, 'a receipt for a run that did not pass is refused by the table itself');
  bad := false; BEGIN INSERT INTO desk.fadm_setup_receipt (run_id, sealed_at, as_of, body, body_hash, ed_sig_digest, pq_sig_digest, prev_hash, row_hash) VALUES (run1, clock_timestamp(), clock_timestamp(), '{"v":1}'::jsonb, sha256(convert_to('{"v": 1}', 'UTF8')), ed, pq, zero32, zero32); EXCEPTION WHEN OTHERS THEN bad := true; END;
  PERFORM pg_temp.ad81_ok(bad, 'a second or hand-made receipt body is refused');
  -- append-only (U12-22): no update, no delete, no truncate on any of the three
  BEGIN UPDATE desk.fadm_setup_run SET code = 'FFFF'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD81 selftest: a run was edited'; END IF; END;
  BEGIN DELETE FROM desk.fadm_setup_run_end; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD81 selftest: a run end was deleted'; END IF; END;
  BEGIN UPDATE desk.fadm_setup_receipt SET body = '{}'::jsonb; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD81 selftest: a receipt was edited'; END IF; END;
  BEGIN TRUNCATE desk.fadm_setup_receipt; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD81 selftest: the receipts were truncated'; END IF; END;
  -- rights and rows (U12-22)
  PERFORM pg_temp.ad81_ok((SELECT bool_and(relrowsecurity AND relforcerowsecurity) FROM pg_class WHERE oid IN ('desk.fadm_setup_run'::regclass, 'desk.fadm_setup_run_end'::regclass, 'desk.fadm_setup_receipt'::regclass))
    AND NOT has_table_privilege('public', 'desk.fadm_setup_run', 'SELECT') AND NOT has_table_privilege('public', 'desk.fadm_setup_receipt', 'INSERT') AND NOT has_function_privilege('public', 'desk.fadm_setup_state(uuid,text)', 'EXECUTE')
    AND NOT has_function_privilege('public', 'desk.setup_stages(bigint,timestamptz)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.fadm_setup_seal(uuid,bigint,bigint,bytea,bytea,bytea)', 'EXECUTE'), 'forced row level security on all three tables and PUBLIC has nothing');
  PERFORM pg_temp.ad81_ok(NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR (has_function_privilege('desk_app', 'desk.fadm_setup_state(uuid,text)', 'EXECUTE') AND has_function_privilege('desk_app', 'desk.fadm_setup_start(uuid,text)', 'EXECUTE') AND has_function_privilege('desk_app', 'desk.fadm_setup_receipt_due(uuid)', 'EXECUTE')
    AND has_function_privilege('desk_app', 'desk.fadm_setup_seal(uuid,bigint,bigint,bytea,bytea,bytea)', 'EXECUTE') AND has_function_privilege('desk_app', 'desk.fadm_setup_check(uuid)', 'EXECUTE')
    AND NOT has_function_privilege('desk_app', 'desk.setup_stages(bigint,timestamptz)', 'EXECUTE') AND NOT has_function_privilege('desk_app', 'desk.setup_receipt_body(bigint,timestamptz)', 'EXECUTE') AND NOT has_table_privilege('desk_app', 'desk.fadm_setup_run_end', 'SELECT')), 'the app login may run only the five doors');
  -- the cuts, the way a person with database rights could make them (inside this rolled back test) (U12-23)
  can_rep := (SELECT rolsuper FROM pg_roles WHERE rolname = current_user);
  IF can_rep THEN
    SELECT * INTO sv FROM desk.fadm_setup_receipt WHERE run_id = run1;
    PERFORM set_config('session_replication_role', 'replica', true);
    UPDATE desk.fadm_setup_receipt SET ed_sig_digest = sha256('forged'::bytea) WHERE run_id = run1;
    PERFORM set_config('session_replication_role', 'origin', true);
    PERFORM pg_temp.ad81_ok(desk.fadm_setup_verify() = 'receipt_chain', 'a receipt edited by hand breaks the receipt chain');
    v := desk.fadm_setup_check(o2);
    PERFORM set_config('session_replication_role', 'replica', true);
    UPDATE desk.fadm_setup_receipt SET ed_sig_digest = sv.ed_sig_digest WHERE run_id = run1;
    PERFORM set_config('session_replication_role', 'origin', true);
    PERFORM pg_temp.ad81_ok(desk.fadm_setup_verify() = 'ok', 'the receipt is put back and the chains verify again');
    PERFORM set_config('session_replication_role', 'replica', true);
    UPDATE desk.fadm_setup_run SET key_id = 'bridge-key-evil' WHERE id = run1;
    PERFORM set_config('session_replication_role', 'origin', true);
    PERFORM pg_temp.ad81_ok(desk.fadm_setup_verify() = 'run_chain', 'a run edited by hand breaks the run chain');
    PERFORM set_config('session_replication_role', 'replica', true);
    UPDATE desk.fadm_setup_run SET key_id = k WHERE id = run1;
    PERFORM set_config('session_replication_role', 'origin', true);
    PERFORM pg_temp.ad81_ok(desk.fadm_setup_verify() = 'ok', 'the run is put back and the chains verify again');
    PERFORM set_config('session_replication_role', 'replica', true);
    UPDATE desk.fadm_setup_run_end SET outcome = 'did_not_pass', stopped = 1, reason = 'none' WHERE run_id = run1;
    PERFORM set_config('session_replication_role', 'origin', true);
    PERFORM pg_temp.ad81_ok(desk.fadm_setup_verify() = 'end_chain', 'a run end turned from passed to failed by hand breaks the end chain');
    PERFORM set_config('session_replication_role', 'replica', true);
    UPDATE desk.fadm_setup_run_end SET outcome = 'passed', stopped = NULL, reason = 'ok' WHERE run_id = run1;
    PERFORM set_config('session_replication_role', 'origin', true);
    PERFORM pg_temp.ad81_ok(desk.fadm_setup_verify() = 'ok', 'the end line is put back and the chains verify again');
    -- a passed end whose records are gone (the case closed event removed) is found by the coherence audit even though every chain is whole
    PERFORM set_config('session_replication_role', 'replica', true);
    DELETE FROM desk.fadm_bridge_test_case WHERE case_no = cn;
    PERFORM set_config('session_replication_role', 'origin', true);
    PERFORM pg_temp.ad81_ok((desk.setup_audit() ->> 'unsupported')::int >= 1 AND desk.fadm_setup_verify() = 'ok', 'a passed run whose test tag was removed is found by the coherence audit though the chains are whole');
  ELSE
    RAISE NOTICE 'AD81 selftest: the cutting tests were skipped (needs a superuser)';
  END IF;
  PERFORM desk.fadm_audit(NULL, 'ad81.selftest', jsonb_build_object('ok', true));
  RAISE EXCEPTION 'AD81 selftest passed' USING ERRCODE = 'P0BF9';
EXCEPTION WHEN SQLSTATE 'P0BF9' THEN RAISE NOTICE 'AD81 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
