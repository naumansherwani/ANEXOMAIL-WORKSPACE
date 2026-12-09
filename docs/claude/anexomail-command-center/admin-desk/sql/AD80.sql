-- AD80 = AD01..AD79 CARRIED FORWARD (builds on AD79 peer line + bridge_peer_of + fadm_bridge_peer_verify, AD71 arrival record + bridge_arrival_win + bridge_problems + bridge_ms + fadm_bridge_arrival_verify, AD77 retire log (retired lines are left out), AD76 small-cell helpers bridge_rel_min and bridge_rel_q, AD53 bridge keys, AD09 fadm_runbook_staff, AD02 ledger kinds and fadm_audit). NEW file; no older AD file is edited.
-- AD80 (phase BL-29CC1-D5C part 6 U11 follow-up, SIDE: RESOLUTION HUB, his 9 Dec 2026 19:36 word "V2 INTACT HAI AUR CODES REAL LIKHO ... SHURU KERO ... SIRF YEH PEER WALA PHASE, BAKI U SERIES IS KE BAAD"): THE SENDING PROGRAM ON THE SCREENS (demo V2: PEER-SCREEN-DEMO-V2-09DEC.html). The backend already records the program of every new line (AD79); this file only READS it, for two screens: the program map on Reliability and the program filter and card on Refused Crossings. Nothing new is recorded about a line.
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist U11-51..U11-62, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   A) THE READ DOOR desk.fadm_bridge_peers(actor, window, test): window 24h / 30d / 90d, staff only; per sending program (and per kind of request inside it) how many lines arrived, got through and were refused, and the TYPICAL delay (median of the raw rows, never an average); the program of every open or recent problem (the program of its NEWEST line, how many of its lines carry a program, first and last seen, and whether the key is live, retired or not on the Hub's list); when program labels began; how many program lines exist.
--   B) HONEST NUMBERS: the small-cell rule (a program or a kind with fewer than 3 lines shows NULL = "Too few to show", never a guess; zero is data when there are 3 or more lines); lines of a time before AD79 are counted apart as unrecorded and never given a program; retired lines (AD77) are left out as everywhere; test traffic (TEST-) is off unless asked.
--   C) THE SEAL desk.fadm_bridge_peers_check(actor): recomputes the peer chain AND the arrival chain it is bound to (AD79 fadm_bridge_peer_verify and AD71 fadm_bridge_arrival_verify) and answers ok or broken with the number of program lines; one run per member per 10 seconds.
--   D) BULKHEAD AND AUDIT: one look in flight per member (else slow_down); ledger words bridge.peers_view (one line per member per 10 minutes, window word only) and bridge.peers_check (result word and a number), ad80.selftest. Counts and closed words only, never a key, a request number, a company or a signature.
-- ADVANCE-RESEARCH: [BL-29CC1-D5C U11] docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md U11-51..62 + records rec520 (read 9 Dec 2026: Alibaba Cloud ARMS upstream and downstream analysis = the calling program first, then its interfaces, with the three counts requests, errors and time; the OpenTelemetry service resource = a service names itself with service.name and service.namespace and the page does not say these are verified, so the label is shown as the sender's own word and the two signatures stay the proof). The LY Corporation page opened did not cover service maps and nothing is taken from it; no Tencent, Baidu or Korean page was found (told to him).
-- SCHEMA-FIRST: read before writing: AD79 (fadm_bridge_arrival_peer columns arrival_id, peer, noted_at, prev_hash, row_hash; bridge_peer_of; fadm_bridge_peer_verify; the closed list), AD71 (fadm_bridge_arrival columns, bridge_arrival_win, bridge_problems with q_last_id and q_key_id, bridge_ms, fadm_bridge_arrival_check shape, the audit-once-per-10-minutes pattern), AD77 (the retire log, retired lines out of every window), AD76 (bridge_rel_min = 3 / 3 / 20 / 100, bridge_rel_q percentile with its minimum, the bulkhead try-lock pattern), AD53 (fadm_bridge_key columns key_id, at, retired_at; fadm_bridge_key_register), AD09 (fadm_runbook_staff), AD02 (fadm_ledger_kind, fadm_audit).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD80-check.sql
-- WHAT IT NEVER DOES: it never writes a program line, never edits or deletes an arrival line, never guesses a program for a line from before AD79, never returns a key, a fingerprint, a signature, a nonce, a request number, a company or a case number, never calls Executive Command (one-way law), never treats the program word as proof (the two signatures prove it).
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the TWO doors fadm_bridge_peers and fadm_bridge_peers_check and nothing else; PUBLIC has nothing. FORCE ROW LEVEL SECURITY on the peer line and the arrival table was set by AD79 and AD71 and is re-checked by the selftest below. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the program is the label the sender chose; one program exists today; a line from before AD79 stays unrecorded for ever; the program of a PROBLEM is the program of its newest line (the count of lines that carry a program is returned beside it so a mixed problem is never shown as fully known); the median is taken inside one window, windows are never averaged together.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_bridge_arrival_peer') IS NULL OR to_regprocedure('desk.bridge_peer_of(bigint)') IS NULL OR to_regprocedure('desk.fadm_bridge_peer_verify()') IS NULL
     OR to_regprocedure('desk.bridge_arrival_win(timestamptz,timestamptz,boolean)') IS NULL OR to_regprocedure('desk.bridge_problems(timestamptz,boolean)') IS NULL
     OR to_regprocedure('desk.bridge_rel_min(text)') IS NULL OR to_regprocedure('desk.bridge_rel_q(bigint[],double precision,integer)') IS NULL
     OR to_regclass('desk.fadm_bridge_arrival_retire') IS NULL OR to_regclass('desk.fadm_bridge_key') IS NULL THEN
    RAISE EXCEPTION 'AD80 needs AD53, AD71, AD76, AD77 and AD79 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('bridge.peers_view', 'info', 'BL-29CC1-D5C U11 AD80: a staff member looked at the sending-program numbers (once per 10 minutes per member; window word only, never a key, a request number or a company)'),
  ('bridge.peers_check', 'info', 'BL-29CC1-D5C U11 AD80: a staff member checked the program record (result word and number of program lines only)'),
  ('bridge.peer_days_frozen', 'info', 'BL-29CC1-D5C U11 AD80: finished days of the program record were saved with a Merkle head (number of days and the last day only)'),
  ('ad80.selftest', 'info', 'AD80')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE SMALL-CELL RULE IN ONE PLACE (U11-52): a number built from fewer than 3 lines is NULL = "Too few to show"; zero is data when there are enough lines -----------------------------------------------------
CREATE OR REPLACE FUNCTION desk.bridge_peer_cell(p_whole bigint, p_value bigint) RETURNS bigint LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE WHEN p_whole IS NOT NULL AND p_value IS NOT NULL AND p_whole >= desk.bridge_rel_min('share') THEN p_value END
$f$;

-- 2) THE CALCULATION, AS OF A MOMENT p_t (U11-52, U11-53, U11-54): programs and their kinds, the program of every problem, when labels began ------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.bridge_peer_calc(p_t timestamptz, p_window text, p_test boolean) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '6s' AS $f$
DECLARE wf timestamptz; progs jsonb; probs jsonb; lab jsonb;
BEGIN
  wf := p_t - CASE p_window WHEN '24h' THEN interval '24 hours' WHEN '30d' THEN interval '30 days' ELSE interval '90 days' END;
  WITH w AS (
    SELECT a.id, a.purpose, a.outcome, coalesce(pr.peer, 'unrecorded') AS peer,
           greatest(0, floor(extract(epoch FROM (a.at - a.sent_at)) * 1000))::bigint AS lag_ms
      FROM desk.bridge_arrival_win(wf, p_t, p_test) a LEFT JOIN desk.fadm_bridge_arrival_peer pr ON pr.arrival_id = a.id),
  pp AS (
    SELECT peer, count(*) AS n, count(*) FILTER (WHERE outcome = 'accepted') AS acc, count(*) FILTER (WHERE outcome = 'refused') AS ref,
           coalesce(array_agg(lag_ms) FILTER (WHERE outcome = 'accepted'), '{}'::bigint[]) AS lags
      FROM w GROUP BY peer),
  pk AS (
    SELECT peer, purpose, count(*) AS n, count(*) FILTER (WHERE outcome = 'accepted') AS acc, count(*) FILTER (WHERE outcome = 'refused') AS ref,
           coalesce(array_agg(lag_ms) FILTER (WHERE outcome = 'accepted'), '{}'::bigint[]) AS lags
      FROM w GROUP BY peer, purpose),
  seen AS (
    SELECT coalesce(pr.peer, 'unrecorded') AS peer, min(a.at) AS first_at, max(a.at) AS last_at
      FROM desk.bridge_arrival_win(p_t - interval '120 days', p_t, p_test) a LEFT JOIN desk.fadm_bridge_arrival_peer pr ON pr.arrival_id = a.id GROUP BY 1)
  SELECT coalesce(jsonb_agg(jsonb_build_object(
      'peer', pp.peer, 'small', pp.n < desk.bridge_rel_min('share'),
      'arrived', desk.bridge_peer_cell(pp.n, pp.n), 'accepted', desk.bridge_peer_cell(pp.n, pp.acc), 'refused', desk.bridge_peer_cell(pp.n, pp.ref),
      'typical_ms', desk.bridge_rel_q(pp.lags, 0.5, desk.bridge_rel_min('p50')),
      'first_at', (SELECT desk.bridge_ms(s.first_at) FROM seen s WHERE s.peer = pp.peer), 'last_at', (SELECT desk.bridge_ms(s.last_at) FROM seen s WHERE s.peer = pp.peer),
      'kinds', (SELECT coalesce(jsonb_agg(jsonb_build_object('kind', k.purpose, 'small', k.n < desk.bridge_rel_min('share'),
                  'arrived', desk.bridge_peer_cell(k.n, k.n), 'accepted', desk.bridge_peer_cell(k.n, k.acc), 'refused', desk.bridge_peer_cell(k.n, k.ref),
                  'typical_ms', desk.bridge_rel_q(k.lags, 0.5, desk.bridge_rel_min('p50'))) ORDER BY k.purpose), '[]'::jsonb) FROM pk k WHERE k.peer = pp.peer)
    ) ORDER BY (pp.peer = 'unrecorded'), pp.peer), '[]'::jsonb) INTO progs FROM pp;
  -- the program of each problem the screens list: the newest 100 problems, the program of the newest line of each, and how many of its lines carry a program
  SELECT coalesce(jsonb_object_agg(x.pk, x.j), '{}'::jsonb) INTO probs FROM (
    SELECT p.q_pk AS pk, jsonb_build_object(
        'peer', coalesce(pr.peer, 'unrecorded'), 'lines', p.q_n,
        'recorded', (SELECT count(*) FROM desk.bridge_arrival_win(p_t - interval '30 days', p_t, p_test) a2 JOIN desk.fadm_bridge_arrival_peer p2 ON p2.arrival_id = a2.id WHERE coalesce(a2.request_id, 'glance:' || a2.key_id) = p.q_pk),
        'first_at', (SELECT desk.bridge_ms(min(a3.at)) FROM desk.bridge_arrival_win(p_t - interval '30 days', p_t, p_test) a3 WHERE coalesce(a3.request_id, 'glance:' || a3.key_id) = p.q_pk),
        'last_at', desk.bridge_ms(p.q_last_at),
        'key', CASE WHEN k.key_id IS NULL THEN 'unlisted' WHEN k.retired_at IS NOT NULL THEN 'retired' ELSE 'live' END,
        'key_at', CASE WHEN k.key_id IS NOT NULL THEN desk.bridge_ms(k.at) END) AS j
      FROM (SELECT * FROM desk.bridge_problems(p_t, p_test) ORDER BY q_last_at DESC LIMIT 100) p
      LEFT JOIN desk.fadm_bridge_arrival_peer pr ON pr.arrival_id = p.q_last_id
      LEFT JOIN desk.fadm_bridge_key k ON k.key_id = p.q_key_id) x;
  SELECT jsonb_build_object('begin', desk.bridge_ms(min(noted_at)), 'lines', count(*)) INTO lab FROM desk.fadm_bridge_arrival_peer WHERE noted_at <= p_t;
  RETURN jsonb_build_object('programs', progs, 'problems', probs, 'labels', lab);
END $f$;

-- 3) THE READ DOOR OF THE TWO SCREENS (U11-51) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_peers(p_actor uuid, p_window text DEFAULT '24h', p_test boolean DEFAULT false) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '8s' SET lock_timeout = '2s' AS $f$
DECLARE t timestamptz; r jsonb;
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  IF p_test IS NULL OR p_window IS NULL OR p_window NOT IN ('24h', '30d', '90d') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  -- THE BULKHEAD (U11-51): one look in flight per member, so one stuck tab can never pile reads on the database; the lock ends with the call
  IF NOT pg_try_advisory_xact_lock(hashtextextended('bridge.peers.run.' || p_actor::text, 0)) THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  t := clock_timestamp();
  -- one audit line per member per 10 minutes (the advisory lock makes two tabs write once): the window word, nothing else
  PERFORM pg_advisory_xact_lock(hashtextextended('bridge.peers_view.' || p_actor::text, 0));
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.peers_view' AND actor = p_actor AND ts > clock_timestamp() - interval '10 minutes') THEN
    PERFORM desk.fadm_audit(p_actor, 'bridge.peers_view', jsonb_build_object('window', p_window));
  END IF;
  -- the finished days of the program record are sealed lazily by the first look after midnight UTC; a failure here never blocks the answer
  BEGIN PERFORM desk.bridge_peer_freeze_due(p_actor, 7); EXCEPTION WHEN OTHERS THEN NULL; END;
  r := desk.bridge_peer_calc(t, p_window, p_test);
  RETURN jsonb_build_object('why', 'ok', 'v', 1, 'now', desk.bridge_ms(t), 'test', p_test,
    'window', jsonb_build_object('name', p_window, 'from', desk.bridge_ms(t - CASE p_window WHEN '24h' THEN interval '24 hours' WHEN '30d' THEN interval '30 days' ELSE interval '90 days' END), 'to', desk.bridge_ms(t)),
    'min_n', desk.bridge_rel_min('share')) || r;
END $f$;

-- 3b) THE SAVED DAYS OF THE PROGRAM RECORD (U11-56): a finished UTC day is sealed with the number of program lines, the count by program and an RFC 9162 Merkle head over the row hashes of that day ------------------------------------
-- WHY: the chain of AD79 proves an edited or moved row, but a row cut off the END of the chain leaves the chain valid. A saved day remembers what the day held, so a later cut, edit or insert inside a finished day no longer matches its seal. Append-only, hash-chained, forced RLS; the numbers are made by the trigger, never taken from the caller.
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_peer_day (
  the_day       date PRIMARY KEY,                                                       -- the UTC day this line seals (the day the program lines were noted)
  n             bigint NOT NULL CHECK (n > 0),                                          -- program lines noted that day
  by_peer       jsonb NOT NULL CHECK (jsonb_typeof(by_peer) = 'object'),                -- lines per program word
  first_arrival bigint NOT NULL,
  last_arrival  bigint NOT NULL CHECK (last_arrival >= first_arrival),
  head          bytea NOT NULL CHECK (octet_length(head) = 32),                         -- RFC 9162 section 2.1.1 Merkle tree hash over the row hashes of that day, in arrival order
  prev_hash     bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash      bytea NOT NULL CHECK (octet_length(row_hash) = 32),
  frozen_at     timestamptz NOT NULL DEFAULT clock_timestamp()
);

-- the direct count of one day: the ONE place where the numbers of a day are made (the trigger seals them, the verifier recounts them)
CREATE OR REPLACE FUNCTION desk.bridge_peer_day_calc(p_day date) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '8s' AS $f$
  SELECT CASE WHEN count(*) = 0 THEN NULL ELSE jsonb_build_object(
      'n', count(*), 'first', min(arrival_id), 'last', max(arrival_id),
      'by_peer', (SELECT jsonb_object_agg(q.peer, q.c) FROM (SELECT peer, count(*) AS c FROM desk.fadm_bridge_arrival_peer WHERE (noted_at AT TIME ZONE 'UTC')::date = p_day GROUP BY peer) q),
      'head', encode(desk.bridge_rel_mth(array_agg(row_hash ORDER BY arrival_id)), 'hex')) END
    FROM desk.fadm_bridge_arrival_peer WHERE (noted_at AT TIME ZONE 'UTC')::date = p_day
$f$;

CREATE OR REPLACE FUNCTION desk.bridge_peer_day_hash(p_prev bytea, p_day date, p_n bigint, p_by_peer jsonb, p_first bigint, p_last bigint, p_head bytea) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || convert_to('AD80.v1|' || p_day::text || '|' || p_n::text || '|' || p_by_peer::text || '|' || p_first::text || '|' || p_last::text, 'UTF8') || p_head)
$f$;

-- the chain trigger: one writer at the head, a day is sealed only after it is over, days only move forward and none with program lines is skipped, the numbers and hashes are made HERE
CREATE OR REPLACE FUNCTION desk.bridge_peer_day_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea; last_day date; c jsonb;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_peer_day_chain', 0));
  IF NEW.the_day >= (clock_timestamp() AT TIME ZONE 'UTC')::date THEN RAISE EXCEPTION 'AD80: a day is sealed only after it is over' USING ERRCODE = 'check_violation'; END IF;
  SELECT the_day, row_hash INTO last_day, prev FROM desk.fadm_bridge_peer_day ORDER BY the_day DESC LIMIT 1;
  IF last_day IS NOT NULL AND NEW.the_day <= last_day THEN RAISE EXCEPTION 'AD80: sealed days only move forward' USING ERRCODE = 'check_violation'; END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_bridge_arrival_peer WHERE (noted_at AT TIME ZONE 'UTC')::date < NEW.the_day AND (last_day IS NULL OR (noted_at AT TIME ZONE 'UTC')::date > last_day)) THEN
    RAISE EXCEPTION 'AD80: an earlier day with program lines is not sealed yet' USING ERRCODE = 'check_violation';
  END IF;
  c := desk.bridge_peer_day_calc(NEW.the_day);
  IF c IS NULL THEN RAISE EXCEPTION 'AD80: that day holds no program lines' USING ERRCODE = 'check_violation'; END IF;
  NEW.n := (c ->> 'n')::bigint; NEW.first_arrival := (c ->> 'first')::bigint; NEW.last_arrival := (c ->> 'last')::bigint; NEW.by_peer := c -> 'by_peer'; NEW.head := decode(c ->> 'head', 'hex');
  NEW.prev_hash := coalesce(prev, decode(repeat('00', 32), 'hex'));
  NEW.frozen_at := clock_timestamp();
  NEW.row_hash := desk.bridge_peer_day_hash(NEW.prev_hash, NEW.the_day, NEW.n, NEW.by_peer, NEW.first_arrival, NEW.last_arrival, NEW.head);
  RETURN NEW;
END $f$;

ALTER TABLE desk.fadm_bridge_peer_day ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_bridge_peer_day FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_bridge_peer_day FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_peer_day' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_bridge_peer_day FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;
DROP TRIGGER IF EXISTS bridge_peer_day_chain ON desk.fadm_bridge_peer_day;
CREATE TRIGGER bridge_peer_day_chain BEFORE INSERT ON desk.fadm_bridge_peer_day FOR EACH ROW EXECUTE FUNCTION desk.bridge_peer_day_chain();
DROP TRIGGER IF EXISTS bridge_peer_day_ro ON desk.fadm_bridge_peer_day;
CREATE TRIGGER bridge_peer_day_ro BEFORE UPDATE OR DELETE ON desk.fadm_bridge_peer_day FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS bridge_peer_day_tr ON desk.fadm_bridge_peer_day;
CREATE TRIGGER bridge_peer_day_tr BEFORE TRUNCATE ON desk.fadm_bridge_peer_day FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

-- seal every finished day that is not sealed yet, oldest first, at most p_max days a call; one writer at a time (someone else sealing = the days will be there on the next look); returns the number of days written
CREATE OR REPLACE FUNCTION desk.bridge_peer_freeze_due(p_actor uuid, p_max integer DEFAULT 7) RETURNS integer LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '20s' SET lock_timeout = '2s' AS $f$
DECLARE last_day date; nxt date; written integer := 0; today date := (clock_timestamp() AT TIME ZONE 'UTC')::date;
BEGIN
  IF p_max IS NULL OR p_max < 1 OR p_max > 31 THEN RETURN 0; END IF;
  IF NOT pg_try_advisory_xact_lock(hashtextextended('desk.bridge_peer_freeze', 0)) THEN RETURN 0; END IF;
  LOOP
    EXIT WHEN written >= p_max;
    SELECT max(the_day) INTO last_day FROM desk.fadm_bridge_peer_day;
    SELECT min((noted_at AT TIME ZONE 'UTC')::date) INTO nxt FROM desk.fadm_bridge_arrival_peer WHERE (noted_at AT TIME ZONE 'UTC')::date < today AND (last_day IS NULL OR (noted_at AT TIME ZONE 'UTC')::date > last_day);
    EXIT WHEN nxt IS NULL;
    INSERT INTO desk.fadm_bridge_peer_day (the_day, n, by_peer, first_arrival, last_arrival, head, prev_hash, row_hash) VALUES (nxt, 1, '{}'::jsonb, 0, 0, decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));   -- the trigger makes every number and hash
    written := written + 1;
  END LOOP;
  IF written > 0 THEN PERFORM desk.fadm_audit(p_actor, 'bridge.peer_days_frozen', jsonb_build_object('days', written, 'last_day', (SELECT max(the_day) FROM desk.fadm_bridge_peer_day)::text)); END IF;
  RETURN written;
END $f$;

-- the chain of sealed days recomputes AND every sealed day equals a direct recount of its own day (this is what catches a row cut off the end of a finished day)
CREATE OR REPLACE FUNCTION desk.fadm_bridge_peer_day_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE r record; c jsonb; prev bytea := decode(repeat('00', 32), 'hex');
BEGIN
  FOR r IN SELECT * FROM desk.fadm_bridge_peer_day ORDER BY the_day LOOP
    IF r.prev_hash <> prev OR r.row_hash <> desk.bridge_peer_day_hash(r.prev_hash, r.the_day, r.n, r.by_peer, r.first_arrival, r.last_arrival, r.head) THEN RETURN false; END IF;
    c := desk.bridge_peer_day_calc(r.the_day);
    IF c IS NULL OR (c ->> 'n')::bigint <> r.n OR (c ->> 'first')::bigint <> r.first_arrival OR (c ->> 'last')::bigint <> r.last_arrival OR (c -> 'by_peer') <> r.by_peer OR decode(c ->> 'head', 'hex') <> r.head THEN RETURN false; END IF;
    prev := r.row_hash;
  END LOOP;
  RETURN true;
END $f$;

-- the coherence audit (U11-57): facts that must hold for every program line, whatever the chains say
--   bad_word: a program word outside the closed list; early: a line noted before the arrival it names (more than 5 seconds, a clock slack); late: a line noted more than 5 minutes after its arrival (the writer never waits that long)
CREATE OR REPLACE FUNCTION desk.bridge_peer_audit() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
  SELECT jsonb_build_object('rows', count(*),
    'bad_word', count(*) FILTER (WHERE NOT desk.bridge_peer_ok(p.peer)),
    'early', count(*) FILTER (WHERE p.noted_at < a.at - interval '5 seconds'),
    'late', count(*) FILTER (WHERE p.noted_at > a.at + interval '5 minutes'),
    'ok', count(*) FILTER (WHERE NOT desk.bridge_peer_ok(p.peer) OR p.noted_at < a.at - interval '5 seconds' OR p.noted_at > a.at + interval '5 minutes') = 0)
  FROM desk.fadm_bridge_arrival_peer p JOIN desk.fadm_bridge_arrival a ON a.id = p.arrival_id
$f$;

-- 4) THE SEAL (U11-55): recompute the peer chain and the arrival chain it is bound to --------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_peers_check(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '60s' SET lock_timeout = '2s' AS $f$
DECLARE n bigint; prev_n bigint; why text := 'ok'; au jsonb;
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  IF NOT pg_try_advisory_xact_lock(hashtextextended('bridge.peers_check.' || p_actor::text, 0)) THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.peers_check' AND actor = p_actor AND ts > clock_timestamp() - interval '10 seconds') THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  BEGIN PERFORM desk.bridge_peer_freeze_due(p_actor, 31); EXCEPTION WHEN OTHERS THEN NULL; END;     -- seal what is due first, so the check covers the newest finished day
  SELECT count(*) INTO n FROM desk.fadm_bridge_arrival_peer;
  -- the row count only ever grows: the ledger (itself append-only and chained) remembers the count of the last look, and a smaller count now means a row was cut off the end of the chain
  SELECT (detail ->> 'rows')::bigint INTO prev_n FROM desk.fadm_ledger WHERE kind = 'bridge.peers_check' AND detail -> 'rows' IS NOT NULL ORDER BY seq DESC LIMIT 1;
  au := desk.bridge_peer_audit();
  -- five methods, the first that fails names itself (a closed word in the ledger, never on the screen): the peer chain, the arrival chain it is bound to, the sealed days, the coherence facts, the row count
  IF NOT desk.fadm_bridge_peer_verify() THEN why := 'peer_chain';
  ELSIF NOT desk.fadm_bridge_arrival_verify() THEN why := 'arrival_chain';
  ELSIF NOT desk.fadm_bridge_peer_day_verify() THEN why := 'saved_days';
  ELSIF (au ->> 'ok')::boolean IS NOT TRUE THEN why := 'coherence';
  ELSIF prev_n IS NOT NULL AND n < prev_n THEN why := 'shrunk';
  END IF;
  PERFORM desk.fadm_audit(p_actor, 'bridge.peers_check', jsonb_build_object('result', CASE WHEN why = 'ok' THEN 'ok' ELSE 'broken' END, 'rows', n, 'why', why));
  RETURN jsonb_build_object('why', 'ok', 'result', CASE WHEN why = 'ok' THEN 'ok' ELSE 'broken' END, 'rows', n, 'checked_at', desk.bridge_ms(clock_timestamp()));
END $f$;

-- 5) WHO MAY RUN WHAT (U11-51): PUBLIC nothing; the app role only the two doors ------------------------------------------------------------------------------------------------------------------------------
REVOKE ALL ON FUNCTION desk.bridge_peer_cell(bigint, bigint), desk.bridge_peer_calc(timestamptz, text, boolean), desk.fadm_bridge_peers(uuid, text, boolean), desk.fadm_bridge_peers_check(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.bridge_peer_day_calc(date), desk.bridge_peer_day_hash(bytea, date, bigint, jsonb, bigint, bigint, bytea), desk.bridge_peer_day_chain(), desk.bridge_peer_freeze_due(uuid, integer), desk.fadm_bridge_peer_day_verify(), desk.bridge_peer_audit() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  REVOKE ALL ON FUNCTION desk.bridge_peer_cell(bigint, bigint), desk.bridge_peer_calc(timestamptz, text, boolean) FROM desk_app;
  REVOKE ALL ON FUNCTION desk.bridge_peer_day_calc(date), desk.bridge_peer_day_hash(bytea, date, bigint, jsonb, bigint, bigint, bytea), desk.bridge_peer_day_chain(), desk.bridge_peer_freeze_due(uuid, integer), desk.fadm_bridge_peer_day_verify(), desk.bridge_peer_audit() FROM desk_app;
  REVOKE ALL ON desk.fadm_bridge_peer_day FROM desk_app;
  GRANT EXECUTE ON FUNCTION desk.fadm_bridge_peers(uuid, text, boolean), desk.fadm_bridge_peers_check(uuid) TO desk_app;
END IF; END $g$;

-- SELFTEST (rolled back; P0BF9 = success). Every fact below is true on ANY database, empty or full of real traffic (his 9 Dec rule learned from AD76). --------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad80_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD80 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE sfx text := replace(gen_random_uuid()::text, '-', ''); o uuid; o2 uuid; kl text := 'bridge-key-80l'; kr text := 'bridge-key-80r'; gk text := 'glance-key-80'; gu text := 'glance-key-80u';
  t0 timestamptz := clock_timestamp(); tt timestamptz; i integer; v jsonb; r jsonb; pg jsonb; kd jsonb; d_all bigint; d_acc bigint; d_ref bigint; led0 bigint; led1 bigint; nh bytea; bad boolean; zero32 bytea := decode(repeat('00', 32), 'hex');
  o3 uuid; o4 uuid; sv desk.fadm_bridge_arrival_peer%ROWTYPE; can_rep boolean; dd date := date '2026-11-20'; hc bytea; lv bytea[]; why1 text; n0 bigint; wr integer;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a80o-' || sfx || '@selftest.invalid', 'AD80 Owner', 'owner', NULL, true, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a80-' || sfx || '@selftest.invalid', 'AD80 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a80c-' || sfx || '@selftest.invalid', 'AD80 Checker C', 'agent', NULL, true, 'active', true) RETURNING id INTO o3;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a80d-' || sfx || '@selftest.invalid', 'AD80 Checker D', 'agent', NULL, true, 'active', true) RETURNING id INTO o4;
  -- the small-cell rule (U11-52): 3 lines show a number, 2 lines show nothing, zero is data
  PERFORM pg_temp.ad80_ok(desk.bridge_peer_cell(3, 5) = 5 AND desk.bridge_peer_cell(2, 5) IS NULL AND desk.bridge_peer_cell(3, 0) = 0 AND desk.bridge_peer_cell(0, 0) IS NULL AND desk.bridge_peer_cell(NULL, 4) IS NULL AND desk.bridge_peer_cell(4, NULL) IS NULL, 'a number needs 3 lines, 2 lines show nothing, and zero is data');
  -- who may call (U11-51)
  PERFORM pg_temp.ad80_ok(desk.fadm_bridge_peers(gen_random_uuid()) ->> 'why' = 'not_staff' AND desk.fadm_bridge_peers_check(gen_random_uuid()) ->> 'why' = 'not_staff', 'a stranger gets nothing from either door');
  PERFORM pg_temp.ad80_ok(desk.fadm_bridge_peers(o2, '7d') ->> 'why' = 'bad_input' AND desk.fadm_bridge_peers(o2, NULL) ->> 'why' = 'bad_input' AND desk.fadm_bridge_peers(o2, '24h', NULL) ->> 'why' = 'bad_input', 'an unknown window and a missing flag are refused');
  PERFORM pg_temp.ad80_ok(NOT has_function_privilege('public', 'desk.fadm_bridge_peers(uuid,text,boolean)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.fadm_bridge_peers_check(uuid)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.bridge_peer_calc(timestamptz,text,boolean)', 'EXECUTE'), 'PUBLIC has nothing on the doors or the calculation');
  PERFORM pg_temp.ad80_ok((SELECT relrowsecurity AND relforcerowsecurity FROM pg_class WHERE oid = 'desk.fadm_bridge_arrival_peer'::regclass) AND (SELECT relrowsecurity AND relforcerowsecurity FROM pg_class WHERE oid = 'desk.fadm_bridge_arrival'::regclass), 'forced row level security is still on the peer line and the arrival table');
  -- two keys: one live, one retired; lines written by the one arrival door
  PERFORM desk.fadm_bridge_key_register(o, kl, sha256(convert_to('fp-l' || sfx, 'UTF8')));
  PERFORM desk.fadm_bridge_key_register(o, kr, sha256(convert_to('fp-r' || sfx, 'UTF8')));
  PERFORM desk.fadm_bridge_key_retire(o, kr);
  -- five lines of the founder program (3 accepted, 2 refused), a glance problem with a LIVE key
  FOR i IN 1..3 LOOP
    nh := sha256(convert_to('acc' || i || sfx, 'UTF8'));
    INSERT INTO desk.fadm_bridge_crossing (purpose, key_id, nonce_hash, prev_hash, row_hash) VALUES ('glance', kl, nh, zero32, zero32);   -- an accepted line needs its real crossing (AD71)
    PERFORM desk.fadm_bridge_arrival_note(nh, 'glance', kl, 'accepted', 'ok', NULL, NULL, clock_timestamp() - interval '40 milliseconds', 6, true, true, NULL);
    PERFORM desk.fadm_bridge_arrival_peer_note(nh, 'founder-bridge');
  END LOOP;
  FOR i IN 1..2 LOOP
    nh := sha256(convert_to('ref' || i || sfx, 'UTF8'));
    PERFORM desk.fadm_bridge_arrival_note(nh, 'glance', kl, 'refused', 'sig', NULL, NULL, clock_timestamp(), 1, true, false, NULL);
    PERFORM desk.fadm_bridge_arrival_peer_note(nh, 'founder-bridge');
  END LOOP;
  -- two refused lines with NO program (a line from before AD79) on a RETIRED key, and two more on a key the Hub does not list (nine lines in all)
  FOR i IN 1..2 LOOP PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('old' || i || sfx, 'UTF8')), 'glance', kr, 'refused', 'key', NULL, NULL, clock_timestamp(), 1, NULL, NULL, NULL); END LOOP;
  FOR i IN 1..2 LOOP PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('unl' || i || sfx, 'UTF8')), 'glance', gu, 'refused', 'key', NULL, NULL, clock_timestamp(), 1, NULL, NULL, NULL); END LOOP;
  tt := clock_timestamp();
  v := desk.bridge_peer_calc(tt, '24h', true);
  -- the program table agrees with a direct count of the tables (U11-52)
  SELECT count(*), count(*) FILTER (WHERE a.outcome = 'accepted'), count(*) FILTER (WHERE a.outcome = 'refused') INTO d_all, d_acc, d_ref
    FROM desk.bridge_arrival_win(tt - interval '24 hours', tt, true) a JOIN desk.fadm_bridge_arrival_peer p ON p.arrival_id = a.id WHERE p.peer = 'founder-bridge';
  SELECT x INTO pg FROM jsonb_array_elements(v -> 'programs') x WHERE x ->> 'peer' = 'founder-bridge';
  PERFORM pg_temp.ad80_ok(pg IS NOT NULL AND (pg ->> 'arrived')::bigint = d_all AND (pg ->> 'accepted')::bigint = d_acc AND (pg ->> 'refused')::bigint = d_ref AND d_all >= 5 AND d_acc >= 3 AND d_ref >= 2, 'the founder program row equals a direct count of the arrival and peer tables');
  SELECT x INTO kd FROM jsonb_array_elements(pg -> 'kinds') x WHERE x ->> 'kind' = 'glance';
  PERFORM pg_temp.ad80_ok(kd IS NOT NULL AND (kd ->> 'arrived')::bigint = d_all AND (kd ->> 'small')::boolean IS FALSE AND (kd ->> 'typical_ms')::bigint >= 40 AND (kd ->> 'typical_ms')::bigint < 60000, 'a kind of request sits inside its program with a typical delay taken from the raw accepted rows');
  PERFORM pg_temp.ad80_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v -> 'programs') x WHERE ((x ->> 'small')::boolean) <> ((x -> 'arrived') = 'null'::jsonb) OR (((x ->> 'small')::boolean) AND ((x -> 'accepted') <> 'null'::jsonb OR (x -> 'refused') <> 'null'::jsonb OR (x -> 'typical_ms') <> 'null'::jsonb))), 'on every program a small row shows nothing and an ordinary row shows numbers');
  PERFORM pg_temp.ad80_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v -> 'programs') x, jsonb_array_elements(x -> 'kinds') k WHERE ((k ->> 'small')::boolean) <> ((k -> 'arrived') = 'null'::jsonb)), 'the same holds for every kind inside a program');
  PERFORM pg_temp.ad80_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v -> 'programs') x WHERE x ->> 'peer' NOT IN ('founder-bridge', 'unrecorded')), 'no program word outside the closed list is ever shown');
  -- the program of a problem (U11-53)
  PERFORM pg_temp.ad80_ok((v -> 'problems' -> ('glance:' || kl) ->> 'peer') = 'founder-bridge' AND (v -> 'problems' -> ('glance:' || kl) ->> 'recorded')::int = 5 AND (v -> 'problems' -> ('glance:' || kl) ->> 'lines')::int = 5 AND (v -> 'problems' -> ('glance:' || kl) ->> 'key') = 'live', 'a problem shows the program of its newest line, 5 of 5 lines carry it, and a live key says live');
  PERFORM pg_temp.ad80_ok((v -> 'problems' -> ('glance:' || kr) ->> 'peer') = 'unrecorded' AND (v -> 'problems' -> ('glance:' || kr) ->> 'recorded')::int = 0 AND (v -> 'problems' -> ('glance:' || kr) ->> 'key') = 'retired', 'a problem whose lines carry no program says unrecorded, 0 of its lines carry one, and a retired key says retired');
  PERFORM pg_temp.ad80_ok((v -> 'problems' -> ('glance:' || gu) ->> 'key') = 'unlisted' AND (v -> 'problems' -> ('glance:' || gu) ->> 'peer') = 'unrecorded' AND (v -> 'problems' -> ('glance:' || gu) ->> 'first_at')::bigint <= (v -> 'problems' -> ('glance:' || gu) ->> 'last_at')::bigint, 'a key the Hub does not list says unlisted and its first sight is not after its last');
  -- when labels began and how many program lines exist (U11-54)
  PERFORM pg_temp.ad80_ok((v -> 'labels' ->> 'lines')::bigint >= 5 AND (v -> 'labels' ->> 'begin')::bigint <= (extract(epoch FROM tt) * 1000)::bigint, 'the labels ruler knows when program lines began and how many there are');
  -- a lines from before AD79 is never given a program (U11-48 kept)
  PERFORM pg_temp.ad80_ok(desk.bridge_peer_of((SELECT id FROM desk.fadm_bridge_arrival WHERE nonce_hash = sha256(convert_to('old1' || sfx, 'UTF8')))) = 'unrecorded', 'a line with no program line is still unrecorded after the screens exist');
  -- the door itself (U11-51): one ledger line per 10 minutes, window word only, nothing else
  SELECT count(*) INTO led0 FROM desk.fadm_ledger WHERE kind = 'bridge.peers_view' AND actor = o2;
  FOR i IN 1..4 LOOP r := desk.fadm_bridge_peers(o2, '24h', true); END LOOP;
  SELECT count(*) INTO led1 FROM desk.fadm_ledger WHERE kind = 'bridge.peers_view' AND actor = o2;
  PERFORM pg_temp.ad80_ok(r ->> 'why' = 'ok' AND led1 = led0 + 1 AND NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.peers_view' AND actor = o2 AND (detail::text LIKE '%' || kl || '%' OR detail::text LIKE '%' || sfx || '%')), 'four looks write ONE ledger line and it names no key and no id');
  PERFORM pg_temp.ad80_ok((r -> 'window' ->> 'name') = '24h' AND (r ->> 'min_n')::int = 3 AND (r ->> 'v')::int = 1 AND (r ->> 'test')::boolean IS TRUE AND jsonb_typeof(r -> 'programs') = 'array' AND jsonb_typeof(r -> 'problems') = 'object', 'the answer has its closed top-level shape');
  -- the whole answer names no secret word (closed words and numbers only)
  PERFORM pg_temp.ad80_ok(r::text !~* '(fingerprint|nonce|signature|secret|touch|pw_hash)' AND r::text NOT LIKE '%' || sfx || '%', 'the answer carries no key fingerprint, nonce, signature or id of this test');
  -- the seal (U11-55)
  v := desk.fadm_bridge_peers_check(o2);
  PERFORM pg_temp.ad80_ok(v ->> 'why' = 'ok' AND v ->> 'result' = 'ok' AND (v ->> 'rows')::bigint >= 5, 'the seal recomputes both chains and counts the program lines');
  PERFORM pg_temp.ad80_ok(desk.fadm_bridge_peers_check(o2) ->> 'why' = 'slow_down', 'a second check inside 10 seconds is told to slow down');
  PERFORM pg_temp.ad80_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.peers_check' AND actor = o2 AND detail::text ~ '"result": "ok"') = 1, 'the check wrote one counts-only ledger line with the result word');
  -- nothing was written to the record by reading it (U11-51 never writes)
  PERFORM pg_temp.ad80_ok((SELECT count(*) FROM desk.fadm_bridge_arrival WHERE at >= t0) = 9 AND desk.fadm_bridge_arrival_verify() AND desk.fadm_bridge_peer_verify(), 'the arrival lines are still the 9 written here and both chains still verify');
  -- ===== THE HARDENING (U11-56, U11-57): the saved days, the coherence audit and the row count. The cuts below are made the way a person with database rights could make them (triggers off, inside this rolled back test) =====
  can_rep := (SELECT rolsuper FROM pg_roles WHERE rolname = current_user);
  PERFORM pg_temp.ad80_ok((SELECT relrowsecurity AND relforcerowsecurity FROM pg_class WHERE oid = 'desk.fadm_bridge_peer_day'::regclass) AND NOT has_table_privilege('public', 'desk.fadm_bridge_peer_day', 'SELECT') AND NOT has_table_privilege('public', 'desk.fadm_bridge_peer_day', 'INSERT')
    AND NOT has_function_privilege('public', 'desk.bridge_peer_freeze_due(uuid,integer)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.bridge_peer_audit()', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.fadm_bridge_peer_day_verify()', 'EXECUTE')
    AND NOT has_function_privilege('public', 'desk.bridge_peer_day_calc(date)', 'EXECUTE'), 'the saved days have forced row level security and PUBLIC has nothing on the table or its functions');
  PERFORM pg_temp.ad80_ok(NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR (NOT has_table_privilege('desk_app', 'desk.fadm_bridge_peer_day', 'SELECT') AND NOT has_function_privilege('desk_app', 'desk.bridge_peer_freeze_due(uuid,integer)', 'EXECUTE') AND NOT has_function_privilege('desk_app', 'desk.bridge_peer_audit()', 'EXECUTE')), 'the app role cannot touch the saved days or call their functions directly');
  -- a day that is not over cannot be sealed, not even by hand
  BEGIN INSERT INTO desk.fadm_bridge_peer_day (the_day, n, by_peer, first_arrival, last_arrival, head, prev_hash, row_hash) VALUES ((clock_timestamp() AT TIME ZONE 'UTC')::date, 1, '{}'::jsonb, 0, 0, zero32, zero32, zero32); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD80 selftest: a day that is not over was sealed'; END IF; END;
  PERFORM pg_temp.ad80_ok(desk.bridge_peer_freeze_due(o, 0) = 0 AND desk.bridge_peer_freeze_due(o, NULL) = 0 AND desk.bridge_peer_freeze_due(o, 99) = 0, 'a freeze call with a silly size writes nothing');
  PERFORM desk.bridge_peer_freeze_due(o, 7);
  PERFORM pg_temp.ad80_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_peer_day WHERE the_day >= (clock_timestamp() AT TIME ZONE 'UTC')::date), 'today is never sealed by the freeze, only finished days');
  PERFORM pg_temp.ad80_ok(desk.fadm_bridge_peer_day_verify() AND (desk.bridge_peer_audit() ->> 'ok') = 'true' AND (desk.bridge_peer_audit() ->> 'rows')::bigint >= 5, 'on a healthy record the saved days verify and the coherence audit is clean');
  PERFORM pg_temp.ad80_ok(desk.bridge_peer_day_calc(date '2001-01-01') IS NULL, 'a day with no program lines has no numbers (no empty day is ever sealed)');
  IF can_rep AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_peer_day WHERE the_day >= dd) THEN
    -- (a) a row cut off the END of the chain: both chains stay valid, only the row count can see it
    SELECT * INTO sv FROM desk.fadm_bridge_arrival_peer ORDER BY arrival_id DESC LIMIT 1;
    PERFORM set_config('session_replication_role', 'replica', true);
    DELETE FROM desk.fadm_bridge_arrival_peer WHERE arrival_id = sv.arrival_id;
    PERFORM set_config('session_replication_role', 'origin', true);
    PERFORM pg_temp.ad80_ok(desk.fadm_bridge_peer_verify() AND desk.fadm_bridge_arrival_verify(), 'a row cut off the end of the chain leaves both chains valid: the very gap this section closes');
    v := desk.fadm_bridge_peers_check(o);
    SELECT detail ->> 'why' INTO why1 FROM desk.fadm_ledger WHERE kind = 'bridge.peers_check' AND actor = o ORDER BY seq DESC LIMIT 1;
    PERFORM pg_temp.ad80_ok(v ->> 'result' = 'broken' AND why1 = 'shrunk', 'the row count of the last look catches a row cut off the end of the chain (the ledger names the closed word shrunk)');
    PERFORM set_config('session_replication_role', 'replica', true);
    INSERT INTO desk.fadm_bridge_arrival_peer (arrival_id, peer, noted_at, prev_hash, row_hash) VALUES (sv.arrival_id, sv.peer, sv.noted_at, sv.prev_hash, sv.row_hash);
    PERFORM set_config('session_replication_role', 'origin', true);
    PERFORM pg_temp.ad80_ok(desk.fadm_bridge_peer_verify() AND (SELECT count(*) FROM desk.fadm_bridge_arrival_peer WHERE arrival_id = sv.arrival_id) = 1, 'the cut row is put back and the chain verifies again');
    -- (b) a program line dated before the arrival it names, and a finished day sealed with a Merkle head
    PERFORM set_config('session_replication_role', 'replica', true);
    UPDATE desk.fadm_bridge_arrival_peer SET noted_at = timestamptz '2026-11-20 10:00:00+00' WHERE arrival_id IN (SELECT id FROM desk.fadm_bridge_arrival WHERE at >= t0);
    PERFORM set_config('session_replication_role', 'origin', true);
    PERFORM pg_temp.ad80_ok((desk.bridge_peer_audit() ->> 'early')::bigint >= 5 AND (desk.bridge_peer_audit() ->> 'ok') = 'false', 'a program line dated before the arrival it names is found by the coherence audit');
    v := desk.fadm_bridge_peers_check(o3);
    SELECT detail ->> 'why' INTO why1 FROM desk.fadm_ledger WHERE kind = 'bridge.peers_check' AND actor = o3 ORDER BY seq DESC LIMIT 1;
    PERFORM pg_temp.ad80_ok(v ->> 'result' = 'broken' AND why1 = 'coherence', 'the seal reports broken and the ledger names the closed word coherence');
    PERFORM pg_temp.ad80_ok(EXISTS (SELECT 1 FROM desk.fadm_bridge_peer_day WHERE the_day = dd AND n = 5 AND by_peer = '{"founder-bridge": 5}'::jsonb AND first_arrival < last_arrival AND octet_length(head) = 32 AND octet_length(row_hash) = 32), 'the finished day was sealed with its number of lines, its count by program and a Merkle head');
    SELECT array_agg(row_hash ORDER BY arrival_id) INTO lv FROM desk.fadm_bridge_arrival_peer WHERE (noted_at AT TIME ZONE 'UTC')::date = dd;
    hc := sha256('\x01'::bytea || sha256('\x01'::bytea || sha256('\x01'::bytea || sha256('\x00'::bytea || lv[1]) || sha256('\x00'::bytea || lv[2])) || sha256('\x01'::bytea || sha256('\x00'::bytea || lv[3]) || sha256('\x00'::bytea || lv[4]))) || sha256('\x00'::bytea || lv[5]));
    PERFORM pg_temp.ad80_ok(cardinality(lv) = 5 AND (SELECT head FROM desk.fadm_bridge_peer_day WHERE the_day = dd) = hc, 'the head equals an RFC 9162 tree hash of the five row hashes written out by hand (not made with the same function)');
    PERFORM pg_temp.ad80_ok(desk.fadm_bridge_peer_day_verify() AND (SELECT count(*) FROM desk.fadm_bridge_peer_day WHERE the_day = dd) = 1, 'the sealed days verify as they were written');
    -- (c) a row cut off the end of a SEALED day: the chain is still valid, the seal is not
    SELECT * INTO sv FROM desk.fadm_bridge_arrival_peer WHERE (noted_at AT TIME ZONE 'UTC')::date = dd ORDER BY arrival_id DESC LIMIT 1;
    PERFORM set_config('session_replication_role', 'replica', true);
    DELETE FROM desk.fadm_bridge_arrival_peer WHERE arrival_id = sv.arrival_id;
    PERFORM set_config('session_replication_role', 'origin', true);
    PERFORM pg_temp.ad80_ok(desk.fadm_bridge_peer_verify() AND desk.fadm_bridge_arrival_verify() AND NOT desk.fadm_bridge_peer_day_verify(), 'a row cut off the end of a sealed day leaves the chain valid but no longer matches its seal');
    v := desk.fadm_bridge_peers_check(o4);
    SELECT detail ->> 'why' INTO why1 FROM desk.fadm_ledger WHERE kind = 'bridge.peers_check' AND actor = o4 ORDER BY seq DESC LIMIT 1;
    PERFORM pg_temp.ad80_ok(v ->> 'result' = 'broken' AND why1 = 'saved_days' AND (v ->> 'rows')::bigint = (SELECT count(*) FROM desk.fadm_bridge_arrival_peer), 'the seal reports broken and the ledger names the closed word saved_days');
    PERFORM set_config('session_replication_role', 'replica', true);
    INSERT INTO desk.fadm_bridge_arrival_peer (arrival_id, peer, noted_at, prev_hash, row_hash) VALUES (sv.arrival_id, sv.peer, sv.noted_at, sv.prev_hash, sv.row_hash);
    PERFORM set_config('session_replication_role', 'origin', true);
    PERFORM pg_temp.ad80_ok(desk.fadm_bridge_peer_day_verify() AND desk.fadm_bridge_peer_verify(), 'the cut row is put back and the sealed day matches its seal again');
    -- a row moved to another day (its date edited by hand) no longer fits the day it was sealed in, although the chain cannot see the date
    PERFORM set_config('session_replication_role', 'replica', true);
    UPDATE desk.fadm_bridge_arrival_peer SET noted_at = timestamptz '2026-11-21 10:00:00+00' WHERE arrival_id = sv.arrival_id;
    PERFORM set_config('session_replication_role', 'origin', true);
    PERFORM pg_temp.ad80_ok(desk.fadm_bridge_peer_verify() AND NOT desk.fadm_bridge_peer_day_verify(), 'a row moved to another day keeps the chain valid but no longer fits its sealed day');
  ELSE
    RAISE NOTICE 'AD80 selftest: the cutting tests were skipped (needs a superuser and no sealed day on or after 2026-11-20)';
  END IF;
  -- the sealed days are append-only: no update, no delete, no truncate
  IF EXISTS (SELECT 1 FROM desk.fadm_bridge_peer_day) THEN
    BEGIN UPDATE desk.fadm_bridge_peer_day SET n = n + 1; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD80 selftest: a sealed day was edited'; END IF; END;
    BEGIN DELETE FROM desk.fadm_bridge_peer_day; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD80 selftest: a sealed day was deleted'; END IF; END;
  END IF;
  BEGIN TRUNCATE desk.fadm_bridge_peer_day; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD80 selftest: the sealed days were truncated'; END IF; END;
  -- a closed list is a closed list: a word outside it is refused by the writer, and a hand-made row by the table
  bad := false;
  BEGIN PERFORM desk.fadm_bridge_peers_check(NULL); EXCEPTION WHEN OTHERS THEN bad := true; END;
  PERFORM pg_temp.ad80_ok(bad IS FALSE AND desk.fadm_bridge_peers_check(NULL) ->> 'why' = 'not_staff', 'a missing member answers not_staff and does not raise');
  BEGIN INSERT INTO desk.fadm_bridge_arrival_peer (arrival_id, peer, prev_hash, row_hash) VALUES (-8, 'invented', decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex')); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD80 selftest: a hand-made program line was accepted'; END IF; END;
  BEGIN UPDATE desk.fadm_bridge_arrival_peer SET peer = 'founder-bridge' WHERE arrival_id = (SELECT id FROM desk.fadm_bridge_arrival WHERE nonce_hash = sha256(convert_to('acc1' || sfx, 'UTF8'))); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD80 selftest: a program line was edited'; END IF; END;
  PERFORM desk.fadm_audit(NULL, 'ad80.selftest', jsonb_build_object('ok', true));
  RAISE EXCEPTION 'AD80 selftest passed' USING ERRCODE = 'P0BF9';
EXCEPTION WHEN SQLSTATE 'P0BF9' THEN RAISE NOTICE 'AD80 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
