-- AD71 = AD01..AD70 CARRIED FORWARD (builds on AD53 crossing + key + bridge_append_only, AD54 reply record, AD55 intake record, AD56 TEST- tag, AD57 bridge screen, AD58 check door, AD09 fadm_runbook_staff, AD02 ledger kinds).
-- AD71 (phase BL-29CC1-D5C part 5 U10, SIDE: ADMIN DESK (RESOLUTION HUB), his 8 Dec 2026 15:45 + 15:51 words: V3 of the refused-crossings demo is approved, EVERY line of it becomes real code): THE ARRIVAL RECORD AND THE REFUSED-CROSSINGS SCREEN DOORS. NEW file; no older AD file is edited.
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist U10-4..U10-26, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   1) desk.fadm_bridge_arrival (append-only, SHA-256 hash chain, advisory-locked, forced RLS): ONE line for EVERY arrival at the bridge door, accepted AND refused: time, purpose, key id, outcome, closed reason word, request number, company, both signature flags (true, false, or NULL = not checked), the answer time in ms, the case number. Until now a refusal was only a ledger word with no request number and no company, so no screen could say WHICH message failed. TEST- companies are tagged by a generated column and left out of every count by default.
--   2) desk.fadm_bridge_arrival_note(...): the ONE writer, called by the Rust door. Flood guard: at most 200 lines a minute, then the word capped and ONE ledger line per minute (a flooding stranger cannot fill the record or the ledger).
--   3) desk.fadm_bridge_refused_screen(actor, as_of, range, from, to, test): the ONE read door of the screen. Six tiles (arrived, accepted share, refused with the 5% limit, still waiting at the sender with the oldest age, answer time p50 / p95 / p99, time since the last arrival), the chart series per bucket, four alert rules (refusal rate above 5% over 10 minutes with its start, a message waiting over 30 minutes, nothing for 24 hours, a key refused even once), the problems grouped by cause (one per request number, or per key for glance) with state Still trying / Held by sender (the sender stops after 8 refused arrivals, E212) / Seen by team / Got through, an 8 hour histogram, the last 12 arrivals as the timeline, and the 100 newest arrivals. AS-OF history up to 90 days back.
--   4) desk.fadm_bridge_problem_seen + desk.fadm_bridge_problem_mark(actor, problem): Mark seen, append-only, one line per staff member and problem; the alert stays until the problem is fixed.
--   5) desk.fadm_bridge_arrival_proof(...): the proof pack (record lines with prev hash and row hash, the chain head and the plain recompute rule), and desk.fadm_bridge_arrival_check(actor) / fadm_bridge_arrival_verify(): the whole chain recomputed.
--   6) ledger words bridge.refused_view, bridge.problem_seen, bridge.proof_export, bridge.arrival_capped, ad71.selftest (closed detail: counts and words, never a request number, key or company).
-- ADVANCE-RESEARCH: [BL-29CC1-D5C U10] docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md U10-4..26 + record rec400 (27 pages of delivery-log, dead-letter, message-trace and alerting practice read 8 Dec 2026): failure rate with answer time p50/p95/p99, status words, problems opened by themselves and grouped by cause with first and last seen, alerts on rate, age of the oldest waiting message and silence, a signed proof instead of a deletable log, OWASP Logging (the line is written for every arrival, refused ones too), NIST SP 800-188 style small-cell care is NOT needed here (counts of transport events, no person), RFC 9162 style append-only hash chain, RFC 9421 keyid + created freshness (the arrival lag is created versus arrival), IETF Idempotency-Key (one problem per request number), PostgreSQL practice: SECURITY DEFINER with pinned search_path, statement and lock timeouts, forced RLS, REVOKE PUBLIC, advisory transaction lock for the chain head, generated column for the TEST- tag.
-- SCHEMA-FIRST: read before writing: AD53 (fadm_bridge_crossing with nonce_hash UNIQUE, fadm_bridge_key, bridge_append_only(), the p_bridge_none policy), AD54 (fadm_bridge_reply), AD55 (fadm_bridge_intake, the closed reason words and the rate words), AD56 (TEST- tag), AD57 (fadm_bridge_screen: the staff test, the as-of rule of 90 days, the one audit line per member per 10 minutes), AD58 (fadm_bridge_check closed answer), AD09 (fadm_runbook_staff), AD02 (fadm_ledger_kind, fadm_audit), AD01 (fadm_owner display_name, role).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD71-check.sql
-- WHAT IT NEVER DOES: it never stores a key, a signature, a nonce or a note (only SHA-256 digests, ids, company reference and closed words); it never lets the screen write anything except the one Mark seen line; there is NO retry door and NO send-again door: the Hub never calls Executive Command (one-way law).
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the note door and the four screen doors, never a table right. PUBLIC has nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: a refusal that happens BEFORE the request shape could be read (garbage bytes) has no key id and is not a line (it never reached the door logic); a refused line whose key is not registered carries signature flags NULL = not checked (the Hub never checks a key it does not know); the Hub does not know the sender's schedule, so it shows the last arrival it saw and never a guessed next try; the arrival record exists from the install of AD71 on (older crossings stay in AD53 and are not invented into it).

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_bridge_crossing') IS NULL OR to_regclass('desk.fadm_bridge_key') IS NULL OR to_regclass('desk.fadm_bridge_intake') IS NULL OR to_regclass('desk.fadm_bridge_reply') IS NULL
     OR to_regprocedure('desk.bridge_append_only()') IS NULL OR to_regprocedure('desk.fadm_runbook_staff(uuid)') IS NULL OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL OR to_regprocedure('desk.fadm_bridge_screen(uuid,timestamptz)') IS NULL THEN
    RAISE EXCEPTION 'AD71 needs AD01, AD02, AD09, AD53, AD54, AD55 and AD57 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('bridge.refused_view', 'info', 'BL-29CC1-D5C U10 AD71: a staff member looked at the refused-crossings screen (once per 10 minutes per member; as_of flag only, never a request number)'),
  ('bridge.problem_seen', 'info', 'BL-29CC1-D5C U10 AD71: a staff member marked a refused-crossing problem as seen (no request number in the line)'),
  ('bridge.proof_export', 'info', 'BL-29CC1-D5C U10 AD71: a staff member exported the proof pack of the arrival record (line count only)'),
  ('bridge.arrival_capped', 'notice', 'BL-29CC1-D5C U10 AD71: the arrival record stopped writing for the rest of a minute because more than 200 arrivals came in (flood guard)'),
  ('ad71.selftest', 'info', 'AD71')
ON CONFLICT (kind) DO NOTHING;

-- 0) SMALL HELPERS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.bridge_ms(p timestamptz) RETURNS bigint LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$ SELECT floor(extract(epoch FROM p) * 1000)::bigint $f$;

-- 1) THE ARRIVAL RECORD: append-only hash chain, one line per arrival (accepted or refused) -------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_arrival (
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  at         timestamptz NOT NULL DEFAULT clock_timestamp(),
  purpose    text NOT NULL CHECK (purpose IN ('glance', 'escalate')),
  key_id     text NOT NULL CHECK (key_id ~ '^[A-Za-z0-9_.:-]{3,64}$'),
  nonce_hash bytea NOT NULL CHECK (octet_length(nonce_hash) = 32),
  outcome    text NOT NULL CHECK (outcome IN ('accepted', 'refused')),
  why        text NOT NULL CHECK (why IN ('ok', 'off', 'key', 'sig', 'stale', 'replay', 'rate', 'purpose', 'bad_input', 'digest', 'conflict', 'no_principal', 'no_signer', 'db_unavailable', 'audit_unavailable', 'refused')),
  request_id text CHECK (request_id IS NULL OR request_id ~ '^[A-Za-z0-9_-]{16,64}$'),
  company    text CHECK (company IS NULL OR company ~ '^[A-Za-z0-9_.:-]{3,64}$'),
  is_test    boolean GENERATED ALWAYS AS (company IS NOT NULL AND company LIKE 'TEST-%') STORED,
  sent_at    timestamptz NOT NULL,                                   -- the RFC 9421 created time of the call: arrival lag = at minus sent_at
  answer_ms  integer CHECK (answer_ms IS NULL OR answer_ms BETWEEN 0 AND 600000),
  ed_ok      boolean,                                                -- Ed25519 half: true, false, or NULL = not checked (key unknown)
  pq_ok      boolean,                                                -- ML-DSA-65 half: the same
  case_no    text CHECK (case_no IS NULL OR length(case_no) BETWEEN 3 AND 40),
  prev_hash  bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash   bytea NOT NULL CHECK (octet_length(row_hash) = 32),
  CHECK ((outcome = 'accepted') = (why = 'ok')),
  CHECK (outcome <> 'accepted' OR (ed_ok IS TRUE AND pq_ok IS TRUE)),   -- HYBRID: an accepted line needs BOTH signatures right
  CHECK (purpose = 'escalate' OR (request_id IS NULL AND company IS NULL))
);
CREATE INDEX IF NOT EXISTS fadm_bridge_arrival_at_i ON desk.fadm_bridge_arrival (at);
CREATE INDEX IF NOT EXISTS fadm_bridge_arrival_req_i ON desk.fadm_bridge_arrival (request_id) WHERE request_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS fadm_bridge_arrival_key_i ON desk.fadm_bridge_arrival (key_id, at);

CREATE OR REPLACE FUNCTION desk.bridge_arrival_hash(p_prev bytea, p_at timestamptz, p_purpose text, p_key text, p_outcome text, p_why text, p_req text, p_co text, p_sent timestamptz, p_ms integer, p_ed boolean, p_pq boolean, p_case text, p_nonce bytea) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || convert_to('AD71.v1|' || extract(epoch FROM p_at)::text || '|' || p_purpose || '|' || p_key || '|' || p_outcome || '|' || p_why || '|' || coalesce(p_req, '') || '|' || coalesce(p_co, '') || '|' || extract(epoch FROM p_sent)::text || '|' || coalesce(p_ms::text, '') || '|' || coalesce(p_ed::text, 'n') || '|' || coalesce(p_pq::text, 'n') || '|' || coalesce(p_case, ''), 'UTF8') || p_nonce)
$f$;
CREATE OR REPLACE FUNCTION desk.bridge_arrival_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_arrival_chain', 0));   -- one writer at the chain head
  SELECT row_hash INTO prev FROM desk.fadm_bridge_arrival ORDER BY id DESC LIMIT 1;
  NEW.prev_hash := coalesce(prev, decode(repeat('00', 32), 'hex'));
  NEW.at := clock_timestamp();
  NEW.row_hash := desk.bridge_arrival_hash(NEW.prev_hash, NEW.at, NEW.purpose, NEW.key_id, NEW.outcome, NEW.why, NEW.request_id, NEW.company, NEW.sent_at, NEW.answer_ms, NEW.ed_ok, NEW.pq_ok, NEW.case_no, NEW.nonce_hash);
  RETURN NEW;
END $f$;
ALTER TABLE desk.fadm_bridge_arrival ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_bridge_arrival FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_bridge_arrival FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_arrival' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_bridge_arrival FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;
DROP TRIGGER IF EXISTS bridge_arrival_chain ON desk.fadm_bridge_arrival;
CREATE TRIGGER bridge_arrival_chain BEFORE INSERT ON desk.fadm_bridge_arrival FOR EACH ROW EXECUTE FUNCTION desk.bridge_arrival_chain();
DROP TRIGGER IF EXISTS bridge_arrival_ro ON desk.fadm_bridge_arrival;
CREATE TRIGGER bridge_arrival_ro BEFORE UPDATE OR DELETE ON desk.fadm_bridge_arrival FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS bridge_arrival_tr ON desk.fadm_bridge_arrival;
CREATE TRIGGER bridge_arrival_tr BEFORE TRUNCATE ON desk.fadm_bridge_arrival FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

-- 1b) MARK SEEN: append-only, one line per staff member and problem -------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_problem_seen (
  id      bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  problem text NOT NULL CHECK (problem ~ '^[A-Za-z0-9_.:-]{3,80}$'),
  actor   uuid NOT NULL REFERENCES desk.fadm_owner (id),
  at      timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (problem, actor)
);
ALTER TABLE desk.fadm_bridge_problem_seen ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_bridge_problem_seen FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_bridge_problem_seen FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_problem_seen' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_bridge_problem_seen FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;
DROP TRIGGER IF EXISTS bridge_seen_ro ON desk.fadm_bridge_problem_seen;
CREATE TRIGGER bridge_seen_ro BEFORE UPDATE OR DELETE ON desk.fadm_bridge_problem_seen FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS bridge_seen_tr ON desk.fadm_bridge_problem_seen;
CREATE TRIGGER bridge_seen_tr BEFORE TRUNCATE ON desk.fadm_bridge_problem_seen FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

-- 2) THE ONE WRITER (called by the Rust door; fail-open on the Rust side, so a failed note never blocks an answer) ---------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_arrival_note(p_nonce_hash bytea, p_purpose text, p_key_id text, p_outcome text, p_why text, p_request_id text, p_company text, p_sent_at timestamptz, p_answer_ms integer, p_ed_ok boolean, p_pq_ok boolean, p_case_no text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE s timestamptz;
BEGIN
  IF p_nonce_hash IS NULL OR octet_length(p_nonce_hash) <> 32 OR p_purpose IS NULL OR p_purpose NOT IN ('glance', 'escalate') OR p_key_id IS NULL OR p_key_id !~ '^[A-Za-z0-9_.:-]{3,64}$'
     OR p_outcome IS NULL OR p_outcome NOT IN ('accepted', 'refused') OR p_why IS NULL OR p_sent_at IS NULL
     OR p_why NOT IN ('ok', 'off', 'key', 'sig', 'stale', 'replay', 'rate', 'purpose', 'bad_input', 'digest', 'conflict', 'no_principal', 'no_signer', 'db_unavailable', 'audit_unavailable', 'refused')
     OR (p_outcome = 'accepted') <> (p_why = 'ok') OR (p_outcome = 'accepted' AND (p_ed_ok IS NOT TRUE OR p_pq_ok IS NOT TRUE))
     OR (p_answer_ms IS NOT NULL AND (p_answer_ms < 0 OR p_answer_ms > 600000)) THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF p_outcome = 'accepted' AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_crossing WHERE nonce_hash = p_nonce_hash AND key_id = p_key_id) THEN RETURN jsonb_build_object('why', 'no_crossing'); END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_arrival_note', 0));
  IF (SELECT count(*) FROM desk.fadm_bridge_arrival WHERE at > clock_timestamp() - interval '1 minute') >= 200 THEN   -- the flood guard
    IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.arrival_capped' AND ts > clock_timestamp() - interval '1 minute') THEN PERFORM desk.fadm_audit(NULL, 'bridge.arrival_capped', jsonb_build_object('why', 'flood')); END IF;
    RETURN jsonb_build_object('why', 'capped');
  END IF;
  s := least(greatest(p_sent_at, clock_timestamp() - interval '30 days'), clock_timestamp() + interval '1 day');
  INSERT INTO desk.fadm_bridge_arrival (purpose, key_id, nonce_hash, outcome, why, request_id, company, sent_at, answer_ms, ed_ok, pq_ok, case_no, prev_hash, row_hash)
  VALUES (p_purpose, p_key_id, p_nonce_hash, p_outcome, p_why,
          CASE WHEN p_purpose = 'escalate' AND p_request_id ~ '^[A-Za-z0-9_-]{16,64}$' THEN p_request_id END,
          CASE WHEN p_purpose = 'escalate' AND p_company ~ '^[A-Za-z0-9_.:-]{3,64}$' THEN p_company END,
          s, p_answer_ms, p_ed_ok, p_pq_ok, CASE WHEN length(p_case_no) BETWEEN 3 AND 40 THEN p_case_no END,
          decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));   -- the chain trigger sets at, prev_hash, row_hash
  RETURN jsonb_build_object('why', 'ok');
END $f$;

-- 3) THE CHAIN VERIFIER AND THE CHECK DOOR ------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_arrival_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE r record; prev bytea := decode(repeat('00', 32), 'hex');
BEGIN
  FOR r IN SELECT * FROM desk.fadm_bridge_arrival ORDER BY id LOOP
    IF r.prev_hash <> prev OR r.row_hash <> desk.bridge_arrival_hash(r.prev_hash, r.at, r.purpose, r.key_id, r.outcome, r.why, r.request_id, r.company, r.sent_at, r.answer_ms, r.ed_ok, r.pq_ok, r.case_no, r.nonce_hash) THEN RETURN false; END IF;
    prev := r.row_hash;
  END LOOP;
  RETURN true;
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_bridge_arrival_check(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE ok boolean; n bigint; h bytea;
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  ok := desk.fadm_bridge_arrival_verify();
  SELECT count(*) INTO n FROM desk.fadm_bridge_arrival;
  SELECT row_hash INTO h FROM desk.fadm_bridge_arrival ORDER BY id DESC LIMIT 1;
  RETURN jsonb_build_object('why', 'ok', 'result', CASE WHEN ok THEN 'ok' ELSE 'broken' END, 'rows', n, 'head', coalesce(left(encode(h, 'hex'), 16), ''), 'checked_at', desk.bridge_ms(clock_timestamp()));
END $f$;

-- 4) THE WINDOW AND THE PROBLEMS (helpers, not granted to the app role) ----------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.bridge_arrival_win(p_from timestamptz, p_to timestamptz, p_test boolean) RETURNS SETOF desk.fadm_bridge_arrival LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT a.* FROM desk.fadm_bridge_arrival a WHERE a.at >= p_from AND a.at <= p_to AND (p_test OR NOT a.is_test) ORDER BY a.id
$f$;

-- one problem = one request number (escalate) or one key (glance); the last 30 days before p_t; only problems with at least one refused arrival
CREATE OR REPLACE FUNCTION desk.bridge_problems(p_t timestamptz, p_test boolean) RETURNS TABLE (q_pk text, q_n bigint, q_nref bigint, q_first_ref timestamptz, q_last_at timestamptz, q_last_id bigint, q_why text, q_company text, q_purpose text, q_key_id text, q_ed_ok boolean, q_pq_ok boolean, q_case_no text, q_state text, q_seen_at timestamptz)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  WITH pa AS (
    SELECT a.*, coalesce(a.request_id, 'glance:' || a.key_id) AS pk FROM desk.fadm_bridge_arrival a
    WHERE a.at <= p_t AND a.at > p_t - interval '30 days' AND (p_test OR NOT a.is_test)),
  pg AS (
    SELECT pk, count(*) AS n, count(*) FILTER (WHERE outcome = 'refused') AS nref, min(at) FILTER (WHERE outcome = 'refused') AS first_ref, max(at) AS last_at,
      (array_agg(outcome ORDER BY id DESC))[1] AS last_out, max(id) AS last_id,
      (array_agg(why ORDER BY id DESC) FILTER (WHERE outcome = 'refused'))[1] AS why,
      (array_agg(company ORDER BY id DESC))[1] AS company, (array_agg(purpose ORDER BY id DESC))[1] AS purpose, (array_agg(key_id ORDER BY id DESC))[1] AS key_id,
      (array_agg(ed_ok ORDER BY id DESC))[1] AS ed_ok, (array_agg(pq_ok ORDER BY id DESC))[1] AS pq_ok,
      (array_agg(case_no ORDER BY id DESC) FILTER (WHERE case_no IS NOT NULL))[1] AS case_no
    FROM pa GROUP BY pk HAVING count(*) FILTER (WHERE outcome = 'refused') > 0)
  SELECT pg.pk, pg.n, pg.nref, pg.first_ref, pg.last_at, pg.last_id, pg.why, pg.company, pg.purpose, pg.key_id, pg.ed_ok, pg.pq_ok, pg.case_no,
    CASE WHEN pg.last_out = 'accepted' THEN 'through' WHEN pg.purpose = 'escalate' AND pg.nref >= 8 THEN 'held' ELSE 'trying' END,
    (SELECT max(s.at) FROM desk.fadm_bridge_problem_seen s WHERE s.problem = pg.pk AND s.at <= p_t)
  FROM pg
$f$;

-- the refusal-rate alert: rate over the last 10 minutes above 5%; its start is the first minute of the unbroken run (looks back 24 hours)
CREATE OR REPLACE FUNCTION desk.fadm_bridge_alert_rate(p_t timestamptz, p_test boolean) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE n integer; rf integer; cur boolean; run timestamptz;
BEGIN
  SELECT count(*), count(*) FILTER (WHERE outcome = 'refused') INTO n, rf FROM desk.bridge_arrival_win(p_t - interval '10 minutes', p_t, p_test);
  cur := n > 0 AND rf > 0 AND rf * 100 > 5 * n;
  IF cur THEN
    WITH m AS (SELECT g AS mk FROM generate_series(date_trunc('minute', p_t) - interval '24 hours', date_trunc('minute', p_t), interval '1 minute') g),
    f AS (SELECT mk,
      (SELECT count(*) FROM desk.fadm_bridge_arrival x WHERE x.at > mk - interval '10 minutes' AND x.at <= mk AND (p_test OR NOT x.is_test)) AS n2,
      (SELECT count(*) FROM desk.fadm_bridge_arrival x WHERE x.at > mk - interval '10 minutes' AND x.at <= mk AND x.outcome = 'refused' AND (p_test OR NOT x.is_test)) AS r2 FROM m),
    l AS (SELECT max(mk) AS lastok FROM f WHERE NOT (n2 > 0 AND r2 > 0 AND r2 * 100 > 5 * n2))
    SELECT min(f.mk) INTO run FROM f, l WHERE l.lastok IS NULL OR f.mk > l.lastok;
    run := coalesce(run, date_trunc('minute', p_t));
  END IF;
  RETURN jsonb_build_object('id', 'rate', 'state', CASE WHEN cur THEN 'firing' ELSE 'fine' END, 'since', CASE WHEN cur THEN desk.bridge_ms(run) END,
    'pct', CASE WHEN n > 0 THEN round(rf * 1000.0 / n) / 10 END, 'arrived', n, 'refused', rf);
END $f$;

-- 5) THE ONE READ DOOR OF THE SCREEN --------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_refused_screen(p_actor uuid, p_as_of timestamptz DEFAULT NULL, p_range text DEFAULT '24h', p_from timestamptz DEFAULT NULL, p_to timestamptz DEFAULT NULL, p_test boolean DEFAULT false)
RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE t timestamptz; span interval; wf timestamptz; wt timestamptz; bk integer; nb integer;
  n_all bigint; n_acc bigint; n_ref bigint; n_prev bigint; p50 integer; p95 integer; p99 integer; n_ms bigint; last_at timestamptz; last_any timestamptz;
  w_n integer; w_oldest timestamptz; keyseen timestamptz; series jsonb; probs jsonb; arr jsonb; al jsonb; a_rate jsonb; a_wait jsonb; a_sil jsonb; a_key jsonb; more boolean;
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  IF p_test IS NULL OR p_range IS NULL OR p_range NOT IN ('1h', '24h', '7d', '30d', 'custom') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF p_as_of IS NOT NULL AND (p_as_of > clock_timestamp() OR p_as_of < clock_timestamp() - interval '90 days') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  t := coalesce(p_as_of, clock_timestamp());
  IF p_range = 'custom' THEN
    IF p_from IS NULL OR p_to IS NULL OR p_from >= p_to OR p_to - p_from > interval '90 days' OR p_from < clock_timestamp() - interval '120 days' THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
    wf := p_from; wt := least(p_to, t); span := p_to - p_from;
    IF wf >= wt THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
    bk := CASE WHEN span <= interval '2 days' THEN 3600 WHEN span <= interval '14 days' THEN 21600 ELSE 86400 END;
  ELSE
    span := CASE p_range WHEN '1h' THEN interval '1 hour' WHEN '24h' THEN interval '24 hours' WHEN '7d' THEN interval '7 days' ELSE interval '30 days' END;
    wf := t - span; wt := t;
    bk := CASE p_range WHEN '1h' THEN 300 WHEN '24h' THEN 3600 WHEN '7d' THEN 21600 ELSE 86400 END;
  END IF;
  nb := greatest(1, ceil(extract(epoch FROM span) / bk))::int;
  -- one audit line per member per 10 minutes (the advisory lock makes two tabs write once)
  PERFORM pg_advisory_xact_lock(hashtextextended('bridge.refused_view.' || p_actor::text, 0));
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.refused_view' AND actor = p_actor AND ts > clock_timestamp() - interval '10 minutes') THEN
    PERFORM desk.fadm_audit(p_actor, 'bridge.refused_view', jsonb_build_object('as_of', p_as_of IS NOT NULL));
  END IF;
  -- the six tiles
  SELECT count(*), count(*) FILTER (WHERE outcome = 'accepted'), count(*) FILTER (WHERE outcome = 'refused'),
         round(percentile_cont(0.5) WITHIN GROUP (ORDER BY answer_ms) FILTER (WHERE outcome = 'accepted' AND answer_ms IS NOT NULL))::int,
         round(percentile_cont(0.95) WITHIN GROUP (ORDER BY answer_ms) FILTER (WHERE outcome = 'accepted' AND answer_ms IS NOT NULL))::int,
         round(percentile_cont(0.99) WITHIN GROUP (ORDER BY answer_ms) FILTER (WHERE outcome = 'accepted' AND answer_ms IS NOT NULL))::int,
         count(*) FILTER (WHERE outcome = 'accepted' AND answer_ms IS NOT NULL)
    INTO n_all, n_acc, n_ref, p50, p95, p99, n_ms FROM desk.bridge_arrival_win(wf, wt, p_test);
  SELECT count(*) INTO n_prev FROM desk.bridge_arrival_win(wf - span, wf, p_test) x WHERE x.at < wf;
  SELECT max(x.at) INTO last_at FROM desk.bridge_arrival_win(t - interval '120 days', t, p_test) x;
  SELECT count(*), min(q_first_ref) INTO w_n, w_oldest FROM desk.bridge_problems(t, p_test) WHERE q_state IN ('trying', 'held');
  SELECT max(x.at) INTO keyseen FROM desk.bridge_arrival_win(t - interval '7 days', t, p_test) x WHERE x.why = 'key';
  -- the chart: accepted and refused per bucket
  SELECT coalesce(jsonb_agg(jsonb_build_object('t', floor(extract(epoch FROM wf))::bigint + i * bk, 'acc', coalesce(c.acc, 0), 'ref', coalesce(c.ref, 0)) ORDER BY i), '[]'::jsonb) INTO series
  FROM generate_series(0, nb - 1) i
  LEFT JOIN (SELECT floor((extract(epoch FROM x.at) - extract(epoch FROM wf)) / bk)::int AS b, count(*) FILTER (WHERE x.outcome = 'accepted') AS acc, count(*) FILTER (WHERE x.outcome = 'refused') AS ref
             FROM desk.bridge_arrival_win(wf, wt, p_test) x GROUP BY 1) c ON c.b = i;
  -- the four alert rules
  a_rate := desk.fadm_bridge_alert_rate(t, p_test);
  a_wait := jsonb_build_object('id', 'wait', 'state', CASE WHEN w_oldest IS NOT NULL AND t - w_oldest > interval '30 minutes' THEN 'firing' ELSE 'fine' END,
    'oldest_s', CASE WHEN w_oldest IS NOT NULL THEN floor(extract(epoch FROM (t - w_oldest)))::bigint END, 'waiting', w_n);
  a_sil := jsonb_build_object('id', 'silence', 'state', CASE WHEN last_at IS NOT NULL AND t - last_at > interval '24 hours' THEN 'firing' ELSE 'fine' END,
    'last_at', CASE WHEN last_at IS NOT NULL THEN desk.bridge_ms(last_at) END);
  a_key := jsonb_build_object('id', 'key', 'state', CASE WHEN keyseen IS NOT NULL THEN 'seen' ELSE 'fine' END, 'last_at', CASE WHEN keyseen IS NOT NULL THEN desk.bridge_ms(keyseen) END);
  al := jsonb_build_array(a_rate, a_wait, a_sil, a_key);
  -- the problems: the open ones and the ones with an arrival inside the window, newest 50
  SELECT coalesce(jsonb_agg(x.j ORDER BY x.last_at DESC), '[]'::jsonb) INTO probs FROM (
    SELECT p.q_last_at AS last_at, jsonb_build_object(
      'pk', p.q_pk, 'request_id', CASE WHEN p.q_pk LIKE 'glance:%' THEN NULL ELSE p.q_pk END, 'why', p.q_why, 'company', p.q_company, 'purpose', p.q_purpose, 'key_id', p.q_key_id,
      'n', p.q_n, 'refused_n', p.q_nref, 'first_at', desk.bridge_ms(p.q_first_ref), 'last_at', desk.bridge_ms(p.q_last_at), 'state', p.q_state, 'line', p.q_last_id,
      'seen_at', CASE WHEN p.q_seen_at IS NOT NULL THEN desk.bridge_ms(p.q_seen_at) END,
      'seen_by', (SELECT string_agg(DISTINCT o.display_name, ', ') FROM desk.fadm_bridge_problem_seen s JOIN desk.fadm_owner o ON o.id = s.actor WHERE s.problem = p.q_pk AND s.at <= t),
      'ed_ok', p.q_ed_ok, 'pq_ok', p.q_pq_ok, 'case_no', p.q_case_no, 'test', coalesce(p.q_company LIKE 'TEST-%', false),
      'spark', (SELECT coalesce(jsonb_agg(coalesce(h.c, 0) ORDER BY g.k DESC), '[]'::jsonb) FROM generate_series(0, 7) g(k)
                LEFT JOIN (SELECT floor(extract(epoch FROM (t - a.at)) / 3600)::int AS k, count(*) AS c FROM desk.fadm_bridge_arrival a
                           WHERE coalesce(a.request_id, 'glance:' || a.key_id) = p.q_pk AND a.at <= t AND a.at > t - interval '8 hours' GROUP BY 1) h ON h.k = g.k),
      'timeline', (SELECT coalesce(jsonb_agg(jsonb_build_object('at', desk.bridge_ms(q.at), 'outcome', q.outcome, 'why', q.why, 'sent_at', desk.bridge_ms(q.sent_at),
                     'age_ms', greatest(0, round(extract(epoch FROM (q.at - q.sent_at)) * 1000))::bigint) ORDER BY q.id), '[]'::jsonb)
                   FROM (SELECT a.* FROM desk.fadm_bridge_arrival a WHERE coalesce(a.request_id, 'glance:' || a.key_id) = p.q_pk AND a.at <= t ORDER BY a.id DESC LIMIT 12) q)
    ) AS j
    FROM desk.bridge_problems(t, p_test) p
    WHERE p.q_state IN ('trying', 'held') OR (p.q_last_at >= wf AND p.q_last_at <= wt)
    ORDER BY p.q_last_at DESC LIMIT 50) x;
  -- every arrival: the newest 100 inside the window
  SELECT coalesce(jsonb_agg(jsonb_build_object('id', q.id, 'at', desk.bridge_ms(q.at), 'purpose', q.purpose, 'key_id', q.key_id, 'outcome', q.outcome, 'why', q.why, 'request_id', q.request_id, 'company', q.company,
      'test', q.is_test, 'age_ms', greatest(0, round(extract(epoch FROM (q.at - q.sent_at)) * 1000))::bigint, 'answer_ms', q.answer_ms, 'ed_ok', q.ed_ok, 'pq_ok', q.pq_ok, 'case_no', q.case_no) ORDER BY q.id DESC), '[]'::jsonb)
    INTO arr FROM (SELECT * FROM desk.bridge_arrival_win(wf, wt, p_test) ORDER BY id DESC LIMIT 100) q;
  more := n_all > 100;
  RETURN jsonb_build_object('why', 'ok', 'v', 1, 'now', desk.bridge_ms(clock_timestamp()), 'as_of', CASE WHEN p_as_of IS NOT NULL THEN desk.bridge_ms(p_as_of) END, 'range', p_range, 'test', p_test,
    'window', jsonb_build_object('from', desk.bridge_ms(wf), 'to', desk.bridge_ms(wt), 'bucket_s', bk),
    'tiles', jsonb_build_object('arrived', n_all, 'accepted', n_acc, 'refused', n_ref, 'arrived_prev', n_prev,
      'rate_pct', CASE WHEN n_all > 0 THEN round(n_ref * 1000.0 / n_all) / 10 END, 'limit_pct', 5,
      'waiting', w_n, 'oldest_waiting_s', CASE WHEN w_oldest IS NOT NULL THEN floor(extract(epoch FROM (t - w_oldest)))::bigint END,
      'p50_ms', p50, 'p95_ms', p95, 'p99_ms', p99, 'answers', n_ms,
      'last_at', CASE WHEN last_at IS NOT NULL THEN desk.bridge_ms(last_at) END, 'since_last_s', CASE WHEN last_at IS NOT NULL THEN floor(extract(epoch FROM (t - last_at)))::bigint END),
    'series', series, 'alerts', al, 'problems', probs, 'arrivals', arr, 'arrivals_more', more);
END $f$;

-- 6) MARK SEEN ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_problem_mark(p_actor uuid, p_problem text) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE who text; at0 timestamptz;
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  IF p_problem IS NULL OR p_problem !~ '^[A-Za-z0-9_.:-]{3,80}$' THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('bridge.problem_seen.' || p_actor::text, 0));
  IF (SELECT count(*) FROM desk.fadm_bridge_problem_seen WHERE actor = p_actor AND at > clock_timestamp() - interval '10 minutes') >= 60 THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.bridge_problems(clock_timestamp(), true) WHERE q_pk = p_problem) THEN RETURN jsonb_build_object('why', 'unknown'); END IF;
  INSERT INTO desk.fadm_bridge_problem_seen (problem, actor) VALUES (p_problem, p_actor) ON CONFLICT (problem, actor) DO NOTHING RETURNING at INTO at0;
  IF at0 IS NOT NULL THEN PERFORM desk.fadm_audit(p_actor, 'bridge.problem_seen', jsonb_build_object('seen', true)); END IF;
  SELECT display_name INTO who FROM desk.fadm_owner WHERE id = p_actor;
  RETURN jsonb_build_object('why', 'ok', 'seen_by', who, 'at', desk.bridge_ms(coalesce(at0, (SELECT max(at) FROM desk.fadm_bridge_problem_seen WHERE problem = p_problem AND actor = p_actor))), 'again', at0 IS NULL);
END $f$;

-- 7) THE PROOF PACK ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_arrival_proof(p_actor uuid, p_from timestamptz, p_to timestamptz, p_problem text DEFAULT NULL, p_test boolean DEFAULT false)
RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' SET lock_timeout = '2s' AS $f$
DECLARE lines jsonb; n bigint; head bytea; total bigint;
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  IF p_from IS NULL OR p_to IS NULL OR p_from >= p_to OR p_to - p_from > interval '90 days' OR p_test IS NULL OR (p_problem IS NOT NULL AND p_problem !~ '^[A-Za-z0-9_.:-]{3,80}$') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT count(*) INTO n FROM desk.bridge_arrival_win(p_from, p_to, p_test) x WHERE p_problem IS NULL OR coalesce(x.request_id, 'glance:' || x.key_id) = p_problem;
  SELECT coalesce(jsonb_agg(jsonb_build_object('line', q.id, 'at', desk.bridge_ms(q.at), 'at_epoch', extract(epoch FROM q.at)::text, 'purpose', q.purpose, 'key_id', q.key_id, 'outcome', q.outcome, 'why', q.why,
      'request_id', q.request_id, 'company', q.company, 'sent_at_epoch', extract(epoch FROM q.sent_at)::text, 'answer_ms', q.answer_ms, 'ed_ok', q.ed_ok, 'pq_ok', q.pq_ok, 'case_no', q.case_no,
      'nonce_hash', encode(q.nonce_hash, 'hex'), 'prev_hash', encode(q.prev_hash, 'hex'), 'row_hash', encode(q.row_hash, 'hex')) ORDER BY q.id), '[]'::jsonb) INTO lines
  FROM (SELECT x.* FROM desk.bridge_arrival_win(p_from, p_to, p_test) x WHERE p_problem IS NULL OR coalesce(x.request_id, 'glance:' || x.key_id) = p_problem ORDER BY x.id LIMIT 500) q;
  SELECT row_hash INTO head FROM desk.fadm_bridge_arrival ORDER BY id DESC LIMIT 1;
  SELECT count(*) INTO total FROM desk.fadm_bridge_arrival;
  PERFORM desk.fadm_audit(p_actor, 'bridge.proof_export', jsonb_build_object('lines', least(n, 500)));
  RETURN jsonb_build_object('why', 'ok', 'v', 1, 'lines', lines, 'count', least(n, 500), 'more', n > 500, 'rows_total', total, 'head', coalesce(encode(head, 'hex'), ''),
    'rule', 'row_hash = SHA-256(prev_hash || UTF-8("AD71.v1|" at_epoch "|" purpose "|" key_id "|" outcome "|" why "|" request_id "|" company "|" sent_at_epoch "|" answer_ms "|" ed_ok "|" pq_ok "|" case_no) || nonce_hash); empty text for NULL, n for an unchecked signature flag; the first prev_hash is 32 zero bytes',
    'exported_at', desk.bridge_ms(clock_timestamp()));
END $f$;

-- 8) GRANTS: the app role gets the note door and the four screen doors, nothing else --------------------------------------------------------------------------------------------------------------------------------
REVOKE ALL ON FUNCTION desk.bridge_ms(timestamptz), desk.bridge_arrival_hash(bytea, timestamptz, text, text, text, text, text, text, timestamptz, integer, boolean, boolean, text, bytea), desk.bridge_arrival_chain(),
  desk.fadm_bridge_arrival_note(bytea, text, text, text, text, text, text, timestamptz, integer, boolean, boolean, text), desk.fadm_bridge_arrival_verify(), desk.fadm_bridge_arrival_check(uuid),
  desk.bridge_arrival_win(timestamptz, timestamptz, boolean), desk.bridge_problems(timestamptz, boolean), desk.fadm_bridge_alert_rate(timestamptz, boolean),
  desk.fadm_bridge_refused_screen(uuid, timestamptz, text, timestamptz, timestamptz, boolean), desk.fadm_bridge_problem_mark(uuid, text), desk.fadm_bridge_arrival_proof(uuid, timestamptz, timestamptz, text, boolean) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  GRANT EXECUTE ON FUNCTION desk.fadm_bridge_arrival_note(bytea, text, text, text, text, text, text, timestamptz, integer, boolean, boolean, text), desk.fadm_bridge_arrival_check(uuid),
    desk.fadm_bridge_refused_screen(uuid, timestamptz, text, timestamptz, timestamptz, boolean), desk.fadm_bridge_problem_mark(uuid, text), desk.fadm_bridge_arrival_proof(uuid, timestamptz, timestamptz, text, boolean) TO desk_app;
END IF; END $g$;

-- SELFTEST (rolled back; P0BF9 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad71_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD71 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o2 uuid; o3 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  k text := 'bridge-key-71'; r jsonb; i integer; ok boolean; n0 bigint; r1 text := 'req71a' || substr(sfx, 1, 20); r2 text := 'req71b' || substr(sfx, 1, 20); r3 text := 'req71t' || substr(sfx, 1, 20); p jsonb; v jsonb; ln jsonb;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a71-' || sfx || '@selftest.invalid', 'AD71 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('b71-' || sfx || '@selftest.invalid', 'AD71 Second', 'agent', NULL, true, 'active', true) RETURNING id INTO o3;
  n0 := (SELECT count(*) FROM desk.fadm_bridge_arrival);
  -- strangers get nothing
  PERFORM pg_temp.ad71_ok(desk.fadm_bridge_refused_screen(gen_random_uuid()) ->> 'why' = 'not_staff' AND desk.fadm_bridge_problem_mark(gen_random_uuid(), r1) ->> 'why' = 'not_staff'
    AND desk.fadm_bridge_arrival_check(gen_random_uuid()) ->> 'why' = 'not_staff' AND desk.fadm_bridge_arrival_proof(gen_random_uuid(), now() - interval '1 day', now()) ->> 'why' = 'not_staff', 'a stranger gets nothing from any of the four doors');
  -- the writer refuses bad input
  PERFORM pg_temp.ad71_ok(desk.fadm_bridge_arrival_note(decode('00', 'hex'), 'glance', k, 'refused', 'key', NULL, NULL, now(), 5, NULL, NULL, NULL) ->> 'why' = 'bad_input', 'a short nonce hash is refused');
  PERFORM pg_temp.ad71_ok(desk.fadm_bridge_arrival_note(sha256('x'), 'glance', k, 'accepted', 'key', NULL, NULL, now(), 5, true, true, NULL) ->> 'why' = 'bad_input', 'accepted with a refusal word is refused');
  PERFORM pg_temp.ad71_ok(desk.fadm_bridge_arrival_note(sha256('x'), 'glance', k, 'accepted', 'ok', NULL, NULL, now(), 5, true, false, NULL) ->> 'why' = 'bad_input', 'accepted needs BOTH signatures right');
  PERFORM pg_temp.ad71_ok(desk.fadm_bridge_arrival_note(sha256('x'), 'glance', k, 'accepted', 'ok', NULL, NULL, now(), 5, true, true, NULL) ->> 'why' = 'no_crossing', 'accepted needs a real crossing');
  PERFORM pg_temp.ad71_ok(desk.fadm_bridge_arrival_note(sha256('x'), 'other', k, 'refused', 'key', NULL, NULL, now(), 5, NULL, NULL, NULL) ->> 'why' = 'bad_input' AND desk.fadm_bridge_arrival_note(sha256('x'), 'glance', k, 'refused', 'bogus', NULL, NULL, now(), 5, NULL, NULL, NULL) ->> 'why' = 'bad_input', 'an unknown purpose or reason word is refused');
  PERFORM pg_temp.ad71_ok((SELECT count(*) FROM desk.fadm_bridge_arrival) = n0, 'refused notes write nothing');
  -- problem 1: a request refused 8 times for an unknown key, never got through (held by the sender)
  FOR i IN 1..8 LOOP
    PERFORM pg_temp.ad71_ok(desk.fadm_bridge_arrival_note(sha256(convert_to('a' || i || sfx, 'UTF8')), 'escalate', k, 'refused', 'key', r1, 'Northwind-' || substr(sfx, 1, 6), now() - interval '1 second', 3, NULL, NULL, NULL) ->> 'why' = 'ok', 'a refused arrival is written');
  END LOOP;
  -- problem 2: two late arrivals, then it got through and opened a case (the story closes itself)
  PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('b1' || sfx, 'UTF8')), 'escalate', k, 'refused', 'stale', r2, 'Acme-' || substr(sfx, 1, 6), now() - interval '71 seconds', 1, NULL, NULL, NULL);
  PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('b2' || sfx, 'UTF8')), 'escalate', k, 'refused', 'stale', r2, 'Acme-' || substr(sfx, 1, 6), now() - interval '64 seconds', 1, true, true, NULL);
  INSERT INTO desk.fadm_bridge_crossing (purpose, key_id, nonce_hash, prev_hash, row_hash) VALUES ('escalate', k, sha256(convert_to('b3' || sfx, 'UTF8')), decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));
  PERFORM pg_temp.ad71_ok(desk.fadm_bridge_arrival_note(sha256(convert_to('b3' || sfx, 'UTF8')), 'escalate', k, 'accepted', 'ok', r2, 'Acme-' || substr(sfx, 1, 6), now(), 120, true, true, 'ANEXO-M-ESC-000071') ->> 'why' = 'ok', 'an accepted arrival with its crossing is written');
  -- a TEST- request and a refused glance
  PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('t1' || sfx, 'UTF8')), 'escalate', k, 'refused', 'key', r3, 'TEST-71-' || substr(sfx, 1, 6), now(), 2, NULL, NULL, NULL);
  PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('g1' || sfx, 'UTF8')), 'glance', 'glance-key-71', 'refused', 'sig', r1, 'Leak-Co', now(), 2, true, false, NULL);
  PERFORM pg_temp.ad71_ok((SELECT request_id IS NULL AND company IS NULL FROM desk.fadm_bridge_arrival WHERE key_id = 'glance-key-71'), 'a glance line never carries a request number or a company');
  PERFORM pg_temp.ad71_ok((SELECT is_test FROM desk.fadm_bridge_arrival WHERE request_id = r3) AND NOT (SELECT bool_or(is_test) FROM desk.fadm_bridge_arrival WHERE request_id = r1), 'the TEST- tag is generated from the company');
  -- the screen, without test traffic
  v := desk.fadm_bridge_refused_screen(o2);
  PERFORM pg_temp.ad71_ok(v ->> 'why' = 'ok' AND (v ->> 'v')::int = 1 AND (v -> 'tiles' ->> 'limit_pct')::int = 5, 'the screen answers in the versioned shape');
  PERFORM pg_temp.ad71_ok((v -> 'tiles' ->> 'arrived')::int >= 12 AND (v -> 'tiles' ->> 'accepted')::int >= 1 AND (v -> 'tiles' ->> 'refused')::int >= 10, 'the tiles count the arrivals');
  PERFORM pg_temp.ad71_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v -> 'arrivals') a WHERE (a ->> 'test')::boolean) AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v -> 'problems') a WHERE a ->> 'pk' = r3), 'TEST- traffic is left out by default');
  v := desk.fadm_bridge_refused_screen(o2, NULL, '24h', NULL, NULL, true);
  PERFORM pg_temp.ad71_ok(EXISTS (SELECT 1 FROM jsonb_array_elements(v -> 'problems') a WHERE a ->> 'pk' = r3 AND (a ->> 'test')::boolean), 'the test switch shows TEST- traffic marked test');
  v := desk.fadm_bridge_refused_screen(o2);
  SELECT a INTO p FROM jsonb_array_elements(v -> 'problems') a WHERE a ->> 'pk' = r1;
  PERFORM pg_temp.ad71_ok(p ->> 'state' = 'held' AND (p ->> 'n')::int = 8 AND (p ->> 'refused_n')::int = 8 AND p ->> 'why' = 'key' AND jsonb_array_length(p -> 'spark') = 8 AND jsonb_array_length(p -> 'timeline') = 8 AND p ->> 'seen_at' IS NULL, 'eight refused arrivals = held by the sender, 8 hour histogram, timeline');
  SELECT a INTO p FROM jsonb_array_elements(v -> 'problems') a WHERE a ->> 'pk' = r2;
  PERFORM pg_temp.ad71_ok(p ->> 'state' = 'through' AND p ->> 'case_no' = 'ANEXO-M-ESC-000071' AND (p ->> 'n')::int = 3 AND (p ->> 'refused_n')::int = 2 AND p ->> 'why' = 'stale', 'a refused request that got through closes itself and links to its case');
  PERFORM pg_temp.ad71_ok((SELECT (a ->> 'age_ms')::int >= 60000 FROM jsonb_array_elements(p -> 'timeline') a WHERE a ->> 'outcome' = 'refused' LIMIT 1), 'the timeline carries the arrival lag in ms');
  SELECT a INTO p FROM jsonb_array_elements(v -> 'problems') a WHERE a ->> 'pk' = 'glance:glance-key-71';
  PERFORM pg_temp.ad71_ok(p ->> 'request_id' IS NULL AND p ->> 'why' = 'sig' AND (p ->> 'ed_ok')::boolean AND NOT (p ->> 'pq_ok')::boolean, 'a glance problem is grouped by key and shows which signature half failed');
  PERFORM pg_temp.ad71_ok((v -> 'tiles' ->> 'waiting')::int >= 2 AND (v -> 'tiles' ->> 'oldest_waiting_s')::bigint >= 0 AND (v -> 'tiles' ->> 'p50_ms')::int >= 0 AND (v -> 'tiles' ->> 'p99_ms')::int >= (v -> 'tiles' ->> 'p50_ms')::int AND (v -> 'tiles' ->> 'answers')::int >= 1 AND (v -> 'tiles' ->> 'since_last_s')::bigint BETWEEN 0 AND 60, 'waiting, answer time p50 p95 p99 and the time since the last arrival come from the record');
  PERFORM pg_temp.ad71_ok(jsonb_array_length(v -> 'series') = 24 AND (SELECT sum((s ->> 'ref')::int) FROM jsonb_array_elements(v -> 'series') s) = (v -> 'tiles' ->> 'refused')::int, 'the chart has 24 hourly buckets that add up to the tiles');
  PERFORM pg_temp.ad71_ok(jsonb_array_length(desk.fadm_bridge_refused_screen(o2, NULL, '1h') -> 'series') = 12 AND jsonb_array_length(desk.fadm_bridge_refused_screen(o2, NULL, '7d') -> 'series') = 28 AND jsonb_array_length(desk.fadm_bridge_refused_screen(o2, NULL, '30d') -> 'series') = 30, 'the ranges 1 h, 7 days and 30 days have 12, 28 and 30 buckets');
  v := desk.fadm_bridge_refused_screen(o2, NULL, 'custom', now() - interval '3 days', now());
  PERFORM pg_temp.ad71_ok(v ->> 'why' = 'ok' AND jsonb_array_length(v -> 'series') = 12 AND desk.fadm_bridge_refused_screen(o2, NULL, 'custom', now(), now() - interval '1 day') ->> 'why' = 'bad_input' AND desk.fadm_bridge_refused_screen(o2, NULL, 'custom', now() - interval '200 days', now()) ->> 'why' = 'bad_input', 'picked dates work and a bad pick is refused');
  v := desk.fadm_bridge_refused_screen(o2);
  -- the four alerts
  SELECT a INTO p FROM jsonb_array_elements(v -> 'alerts') a WHERE a ->> 'id' = 'rate';
  PERFORM pg_temp.ad71_ok(p ->> 'state' = 'firing' AND (p ->> 'pct')::numeric > 5 AND (p ->> 'since')::bigint <= (v ->> 'now')::bigint, 'the refusal rate above 5% fires and says since when');
  SELECT a INTO p FROM jsonb_array_elements(v -> 'alerts') a WHERE a ->> 'id' = 'key';
  PERFORM pg_temp.ad71_ok(p ->> 'state' = 'seen' AND p ->> 'last_at' IS NOT NULL, 'a key refused even once is seen');
  SELECT a INTO p FROM jsonb_array_elements(v -> 'alerts') a WHERE a ->> 'id' = 'wait';
  PERFORM pg_temp.ad71_ok(p ->> 'state' IN ('fine', 'firing') AND (p ->> 'waiting')::int >= 2 AND (p ->> 'oldest_s')::bigint >= 0, 'the waiting rule counts the open problems and the age of the oldest');
  SELECT a INTO p FROM jsonb_array_elements(v -> 'alerts') a WHERE a ->> 'id' = 'silence';
  PERFORM pg_temp.ad71_ok(p ->> 'state' = 'fine' AND jsonb_array_length(v -> 'alerts') = 4, 'a recent arrival means no silence alarm; the four rules are all there');
  -- AS-OF history
  v := desk.fadm_bridge_refused_screen(o2, clock_timestamp() - interval '1 hour');
  PERFORM pg_temp.ad71_ok(v ->> 'why' = 'ok' AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v -> 'problems') a WHERE a ->> 'pk' IN (r1, r2)) AND v ->> 'as_of' IS NOT NULL, 'as of an hour ago the problems of today are not there');
  PERFORM pg_temp.ad71_ok(desk.fadm_bridge_refused_screen(o2, clock_timestamp() + interval '1 hour') ->> 'why' = 'bad_input' AND desk.fadm_bridge_refused_screen(o2, clock_timestamp() - interval '91 days') ->> 'why' = 'bad_input', 'the future and more than 90 days back are refused');
  PERFORM pg_temp.ad71_ok(desk.fadm_bridge_refused_screen(o2, NULL, 'bogus') ->> 'why' = 'bad_input', 'an unknown range is refused');
  -- Mark seen
  PERFORM pg_temp.ad71_ok(desk.fadm_bridge_problem_mark(o2, 'nothing-here-71') ->> 'why' = 'unknown' AND desk.fadm_bridge_problem_mark(o2, 'bad pk!') ->> 'why' = 'bad_input', 'an unknown or malformed problem cannot be marked');
  r := desk.fadm_bridge_problem_mark(o2, r1);
  PERFORM pg_temp.ad71_ok(r ->> 'why' = 'ok' AND r ->> 'seen_by' = 'AD71 Agent' AND NOT (r ->> 'again')::boolean AND (desk.fadm_bridge_problem_mark(o2, r1) ->> 'again')::boolean AND desk.fadm_bridge_problem_mark(o3, r1) ->> 'why' = 'ok', 'Mark seen is one line per member and problem');
  v := desk.fadm_bridge_refused_screen(o2);
  SELECT a INTO p FROM jsonb_array_elements(v -> 'problems') a WHERE a ->> 'pk' = r1;
  PERFORM pg_temp.ad71_ok(p ->> 'seen_at' IS NOT NULL AND p ->> 'seen_by' LIKE '%AD71 Agent%' AND p ->> 'seen_by' LIKE '%AD71 Second%' AND p ->> 'state' = 'held', 'the problem shows who saw it and stays held (the alert stays until it is fixed)');
  PERFORM pg_temp.ad71_ok(EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.problem_seen' AND actor = o2) AND NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind IN ('bridge.problem_seen', 'bridge.refused_view', 'bridge.proof_export') AND detail::text LIKE '%' || r1 || '%'), 'the ledger lines carry no request number');
  ok := false; BEGIN UPDATE desk.fadm_bridge_problem_seen SET problem = 'x-evil-71'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad71_ok(ok, 'a seen line cannot change');
  -- the proof pack and the chain check
  p := desk.fadm_bridge_arrival_proof(o2, now() - interval '1 day', now() + interval '1 minute', r1);
  PERFORM pg_temp.ad71_ok(p ->> 'why' = 'ok' AND (p ->> 'count')::int = 8 AND NOT (p ->> 'more')::boolean AND length(p ->> 'head') = 64 AND p ->> 'rule' LIKE 'row_hash = SHA-256(prev_hash%', 'the proof pack of one problem holds its eight lines, the head and the rule');
  ln := p -> 'lines' -> 0;
  PERFORM pg_temp.ad71_ok(encode(desk.bridge_arrival_hash(decode(ln ->> 'prev_hash', 'hex'), (SELECT at FROM desk.fadm_bridge_arrival WHERE id = (ln ->> 'line')::bigint), ln ->> 'purpose', ln ->> 'key_id', ln ->> 'outcome', ln ->> 'why', ln ->> 'request_id', ln ->> 'company',
    (SELECT sent_at FROM desk.fadm_bridge_arrival WHERE id = (ln ->> 'line')::bigint), (ln ->> 'answer_ms')::int, (ln ->> 'ed_ok')::boolean, (ln ->> 'pq_ok')::boolean, ln ->> 'case_no', decode(ln ->> 'nonce_hash', 'hex')), 'hex') = ln ->> 'row_hash', 'a line of the pack recomputes to its row hash');
  PERFORM pg_temp.ad71_ok(desk.fadm_bridge_arrival_proof(o2, now() - interval '100 days', now()) ->> 'why' = 'bad_input' AND desk.fadm_bridge_arrival_proof(o2, now(), now() - interval '1 day') ->> 'why' = 'bad_input', 'a proof range of more than 90 days or backwards is refused');
  r := desk.fadm_bridge_arrival_check(o2);
  PERFORM pg_temp.ad71_ok(r ->> 'why' = 'ok' AND r ->> 'result' = 'ok' AND (r ->> 'rows')::int >= 13 AND length(r ->> 'head') = 16, 'the check recomputes the whole chain');
  PERFORM pg_temp.ad71_ok(desk.fadm_bridge_arrival_verify(), 'the arrival chain recomputes');
  ok := false; BEGIN UPDATE desk.fadm_bridge_arrival SET why = 'ok'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad71_ok(ok, 'an arrival line cannot change');
  ok := false; BEGIN DELETE FROM desk.fadm_bridge_arrival; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad71_ok(ok, 'an arrival line cannot be deleted');
  BEGIN UPDATE desk.fadm_bridge_arrival SET company = 'EVIL-71'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD71 selftest: an arrival line was edited'; END IF; END;
  BEGIN DELETE FROM desk.fadm_bridge_arrival; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD71 selftest: an arrival line was deleted'; END IF; END;
  BEGIN INSERT INTO desk.fadm_bridge_arrival (purpose, key_id, nonce_hash, outcome, why, sent_at, prev_hash, row_hash) VALUES ('glance', k, sha256('bad71'), 'refused', 'made-up-word', now(), decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex')); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD71 selftest: a made-up reason word was stored'; END IF; END;
  BEGIN UPDATE desk.fadm_bridge_problem_seen SET actor = actor; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD71 selftest: a seen line was edited'; END IF; END;
  ok := false; BEGIN INSERT INTO desk.fadm_bridge_arrival (purpose, key_id, nonce_hash, outcome, why, sent_at, ed_ok, pq_ok, prev_hash, row_hash) VALUES ('glance', k, sha256('hy'), 'accepted', 'ok', now(), true, false, decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex')); EXCEPTION WHEN check_violation THEN ok := true; END;
  PERFORM pg_temp.ad71_ok(ok, 'the table itself refuses an accepted line without BOTH signatures');
  PERFORM pg_temp.ad71_ok(desk.fadm_ledger_verify(), 'the ledger chain still recomputes after the new lines');
  -- the flood guard: more than 200 lines a minute are not written, one ledger line says so
  FOR i IN 1..205 LOOP r := desk.fadm_bridge_arrival_note(sha256(convert_to('f' || i || sfx, 'UTF8')), 'glance', 'flood-key-71', 'refused', 'rate', NULL, NULL, now(), 1, NULL, NULL, NULL); EXIT WHEN r ->> 'why' = 'capped'; END LOOP;
  PERFORM pg_temp.ad71_ok(r ->> 'why' = 'capped' AND (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.arrival_capped' AND ts > now() - interval '1 minute') = 1, 'the flood guard stops the record at 200 lines a minute and writes one ledger line');
  RAISE EXCEPTION 'AD71 selftest passed, rolling back' USING ERRCODE = 'P0BF9';
EXCEPTION WHEN SQLSTATE 'P0BF9' THEN RAISE NOTICE 'AD71 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
