-- AD77 = AD01..AD76 CARRIED FORWARD (builds on AD71 arrival record, AD53 bridge_append_only and the link switch fadm_bridge_policy with its lease (AD56), AD72 refusal-rate alert, AD76 reliability door, frozen days and Merkle helpers).
-- AD77 (phase BL-29CC1-D5C part 6 U11 follow-up, SIDE: RESOLUTION HUB; his 9 Dec 2026 17:08 words: "Link ki history se asli wajah screen par (SQL AD77) ... DUNIYA KA SUPER ADVANCE ... FUTIRSTIC PROOF BANAO BESHAK WEB SEARCH SE POOCHO", "Un 2 lines (430, 431) ko signed note se retire karna ... RETIRE KERO", "Reliability tab ka ek ghante wala bar: kya wahan bhi 20 arrivals ka usool lagaun ... FURTURISTIC").
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist U11-28..U11-36, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   A) THE TRUE CAUSE FROM THE LINK HISTORY: desk.bridge_link_on_at(t) answers "was the link open at that moment" from the append-only switch history and its lease (the same rule fadm_bridge_on() uses now, replayed at the arrival moment). A refused arrival that the door recorded as
--      "key" while the link was CLOSED (the door cannot look up a key when the link is off, so it writes the least informative word) is SHOWN as "off" (Window was closed) by desk.bridge_arrival_win and so by every screen, tile, chart, alert and problem. The stored record, its hash chain and the proof pack are never rewritten.
--   B) A CAUSE RECEIPT: desk.bridge_link_cause(arrival id) returns the link state at the arrival moment and a SHA-256 receipt that binds the arrival's row hash to the switch row in force (id, enabled, lease end): anyone holding both append-only logs can recompute it, nobody can claim a different cause later.
--   C) RETIRE WITH A SIGNED, CHAINED NOTE (the redaction-leaf pattern): desk.fadm_bridge_arrival_retire is append-only, hash-chained, forced RLS, deny-all. A retire note keeps the arrival's row hash as its leaf, so the arrival chain, the saved days and the proof pack still verify; the line only leaves the counts and charts. Only a REFUSED line with NO customer request may be
--      retired, never one younger than an hour, and a "link_closed" note is accepted only if the link history proves the link was closed at that moment. desk.fadm_bridge_retire_verify() recomputes the chain and every leaf; desk.bridge_retire_head() is the RFC 9162 Merkle head of the notes. One ledger word: bridge.arrivals_retired.
--   D) THE CHART RULE: a history bucket shows a refusal rate only when it holds at least 20 arrivals (desk.bridge_rel_bucket_min(), the same small-cell idea as the Refused Crossings chart); below that the bucket still shows its exact counts, never a percentage, never an over-the-limit mark, never an unusual-point flag from two lines.
--   E) THE SELF-CHECK GROWS: desk.fadm_bridge_reliability_check() now also proves the chart rule, the retire chain, and that a saved day is compared with the lines that were visible when it was saved.
--   F) ONE-TIME RETIRE OF THE TWO LINES 430 AND 431 (key founder-bridge-1, 8 Dec 2026 13:40 UTC, refused before any check, link closed since 4 Dec): guarded by their own facts (id, key, purpose, outcome, no company, the link history), so it does nothing on any other database and nothing twice.
-- ADVANCE-RESEARCH: [BL-29CC1-D5C U11] docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md U11-28..36 + records rec504 (GitLab error-ratio SLIs alert on the Wilson LOWER bound and need a minimum number of requests; Datadog SLO guide minimum request threshold; IETF trans redaction leaf + reason entry so a hidden leaf stays provable; C2SP tlog-cosignature witnesses over a checkpoint; RFC 10073 composite ML-DSA with Ed25519 (Proposed Standard, Nov 2026); anytime-valid confidence sequences (arXiv 2302.10108), studied and NOT applied: about 4 times wider than Wilson at n = 1000, so it is advice only; Tokio JoinSet and CancellationToken day-sealing worker, advice for U13; read 9 Dec 2026).
-- SCHEMA-FIRST: read before writing: AD71 (fadm_bridge_arrival columns, checks and chain trigger, forced RLS and p_bridge_none, bridge_arrival_win, bridge_problems, fadm_bridge_alert_rate, fadm_bridge_refused_screen, fadm_bridge_arrival_note, fadm_bridge_arrival_verify), AD53 and AD56 (fadm_bridge_policy, lease_until, fadm_bridge_on, bridge_append_only), AD72 (ledger kind insert style, the alert trigger), AD76 (bridge_rel_calc, fadm_bridge_reliability_check, bridge_rel_mth, bridge_rel_path, bridge_rel_verify_path, frozen days with frozen_at), AD02 (fadm_ledger_kind, fadm_audit).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD77-check.sql
-- WHAT IT NEVER DOES: it never edits, deletes or hides a stored arrival line (the chain and the saved days stay exactly as written), never retires an accepted line or a line with a customer request, never retires a fresh line, never stores or returns a key, signature, nonce, request number, company or case number in a note, never gives the app role a right on the retire log.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). The Desk app role keeps only the doors it already has; the retire doors and helpers have no grant for PUBLIC or the app role. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the saved day 2026-12-08 stays as it was saved (it still counts the two lines; it was sealed before they were retired, the self-check compares it with what was visible then); the receipt proves the link state from the switch history, it cannot prove WHICH program sent the lines (the lines carry no address); a retire note hides a line from the numbers, it is not a deletion.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_bridge_arrival') IS NULL OR to_regclass('desk.fadm_bridge_policy') IS NULL OR to_regclass('desk.fadm_bridge_rel_day') IS NULL
     OR to_regprocedure('desk.bridge_arrival_win(timestamptz,timestamptz,boolean)') IS NULL OR to_regprocedure('desk.bridge_problems(timestamptz,boolean)') IS NULL
     OR to_regprocedure('desk.fadm_bridge_alert_rate(timestamptz,boolean)') IS NULL OR to_regprocedure('desk.fadm_bridge_refused_screen(uuid,timestamptz,text,timestamptz,timestamptz,boolean)') IS NULL
     OR to_regprocedure('desk.bridge_rel_calc(timestamptz,text,boolean)') IS NULL OR to_regprocedure('desk.fadm_bridge_reliability_check()') IS NULL OR to_regprocedure('desk.bridge_rel_mth(bytea[])') IS NULL
     OR to_regprocedure('desk.bridge_append_only()') IS NULL OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL OR to_regprocedure('desk.fadm_bridge_on()') IS NULL THEN
    RAISE EXCEPTION 'AD77 needs AD02, AD53, AD56, AD71, AD72 and AD76 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('bridge.arrivals_retired', 'notice', 'BL-29CC1-D5C U11 AD77: refused arrival lines were retired from the counts with a chained note (number of lines and the closed reason word only, never a key, request number or company)'),
  ('ad77.selftest', 'info', 'AD77')
ON CONFLICT (kind) DO NOTHING;

-- 0) THE LINK AT THE ARRIVAL MOMENT AND THE CHART MINIMUM (pure reads, no grant) ---------------------------------------------------------------------------------------------------------------------------
-- was the link open at moment t: the newest switch row at or before t is ON and its lease ends after t (fadm_bridge_on() = the same rule at the present moment)
CREATE OR REPLACE FUNCTION desk.bridge_link_on_at(p_t timestamptz) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT coalesce((SELECT p.enabled AND p.lease_until IS NOT NULL AND p.lease_until > p_t FROM desk.fadm_bridge_policy p WHERE p.at <= p_t ORDER BY p.id DESC LIMIT 1), false)
$f$;

-- the fewest arrivals a history bucket needs before it may show a refusal rate (U11-33)
CREATE OR REPLACE FUNCTION desk.bridge_rel_bucket_min() RETURNS integer LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$ SELECT 20 $f$;

-- the cause receipt of one arrival (U11-29): the link state at that moment and a SHA-256 over the arrival's row hash and the switch row in force
CREATE OR REPLACE FUNCTION desk.bridge_link_cause(p_arrival bigint) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE a desk.fadm_bridge_arrival; sw_id bigint; sw_on boolean; sw_at timestamptz; sw_lease timestamptz; on_now boolean;
BEGIN
  SELECT * INTO a FROM desk.fadm_bridge_arrival x WHERE x.id = p_arrival;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'unknown'); END IF;
  SELECT p.id, p.enabled, p.at, p.lease_until INTO sw_id, sw_on, sw_at, sw_lease FROM desk.fadm_bridge_policy p WHERE p.at <= a.at ORDER BY p.id DESC LIMIT 1;
  on_now := desk.bridge_link_on_at(a.at);
  RETURN jsonb_build_object('why', 'ok', 'arrival', a.id, 'recorded_why', a.why, 'link_on', on_now, 'switch', sw_id, 'switch_enabled', sw_on,
    'switch_at', CASE WHEN sw_at IS NOT NULL THEN desk.bridge_ms(sw_at) END, 'lease_until', CASE WHEN sw_lease IS NOT NULL THEN desk.bridge_ms(sw_lease) END,
    'receipt', encode(sha256(a.row_hash || convert_to('AD77.cause.v1|' || coalesce(sw_id::text, 'none') || '|' || coalesce(sw_on::text, 'none') || '|' || coalesce(extract(epoch FROM sw_lease)::text, 'none') || '|' || on_now::text, 'UTF8')), 'hex'));
END $f$;

-- 1) THE RETIRE LOG: append-only, hash-chained, forced RLS, deny-all (the redaction-leaf pattern: the leaf of the retired line stays in the note) -----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_arrival_retire (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  arrival_id    bigint NOT NULL UNIQUE REFERENCES desk.fadm_bridge_arrival (id),
  arrival_hash  bytea NOT NULL CHECK (octet_length(arrival_hash) = 32),        -- the row hash of the retired line, copied by the trigger (the redaction leaf): the arrival chain still proves it
  reason        text NOT NULL CHECK (reason IN ('link_closed', 'unknown_sender', 'test_traffic', 'duplicate')),
  note          text NOT NULL CHECK (length(note) BETWEEN 10 AND 240),
  retired_by    uuid REFERENCES desk.fadm_owner (id),                          -- NULL = the installer under a written order of the chairman
  retired_at    timestamptz NOT NULL DEFAULT clock_timestamp(),
  cause_receipt bytea CHECK (cause_receipt IS NULL OR octet_length(cause_receipt) = 32),
  prev_hash     bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash      bytea NOT NULL CHECK (octet_length(row_hash) = 32)
);
CREATE OR REPLACE FUNCTION desk.bridge_retire_hash(p_prev bytea, p_arrival bigint, p_ahash bytea, p_reason text, p_note text, p_at timestamptz, p_receipt bytea) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || convert_to('AD77.v1|' || p_arrival::text || '|' || encode(p_ahash, 'hex') || '|' || p_reason || '|' || p_note || '|' || extract(epoch FROM p_at)::text || '|' || coalesce(encode(p_receipt, 'hex'), ''), 'UTF8'))
$f$;
-- the chain trigger: one writer at the head, the leaf hash is read from the arrival line here and never taken from the caller, the time is the server clock
CREATE OR REPLACE FUNCTION desk.bridge_retire_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea; ah bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_retire_chain', 0));
  SELECT row_hash INTO prev FROM desk.fadm_bridge_arrival_retire ORDER BY id DESC LIMIT 1;
  SELECT a.row_hash INTO ah FROM desk.fadm_bridge_arrival a WHERE a.id = NEW.arrival_id;
  IF ah IS NULL THEN RAISE EXCEPTION 'the retired line does not exist' USING ERRCODE = 'foreign_key_violation'; END IF;
  NEW.arrival_hash := ah;
  NEW.prev_hash := coalesce(prev, decode(repeat('00', 32), 'hex'));
  NEW.retired_at := clock_timestamp();
  NEW.row_hash := desk.bridge_retire_hash(NEW.prev_hash, NEW.arrival_id, NEW.arrival_hash, NEW.reason, NEW.note, NEW.retired_at, NEW.cause_receipt);
  RETURN NEW;
END $f$;
ALTER TABLE desk.fadm_bridge_arrival_retire ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_bridge_arrival_retire FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_bridge_arrival_retire FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_arrival_retire' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_bridge_arrival_retire FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;
DROP TRIGGER IF EXISTS bridge_retire_chain ON desk.fadm_bridge_arrival_retire;
CREATE TRIGGER bridge_retire_chain BEFORE INSERT ON desk.fadm_bridge_arrival_retire FOR EACH ROW EXECUTE FUNCTION desk.bridge_retire_chain();
DROP TRIGGER IF EXISTS bridge_retire_ro ON desk.fadm_bridge_arrival_retire;
CREATE TRIGGER bridge_retire_ro BEFORE UPDATE OR DELETE ON desk.fadm_bridge_arrival_retire FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS bridge_retire_tr ON desk.fadm_bridge_arrival_retire;
CREATE TRIGGER bridge_retire_tr BEFORE TRUNCATE ON desk.fadm_bridge_arrival_retire FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

-- recompute the retire chain and every leaf (U11-31)
CREATE OR REPLACE FUNCTION desk.fadm_bridge_retire_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
DECLARE r record; prev bytea := decode(repeat('00', 32), 'hex');
BEGIN
  FOR r IN SELECT t.*, a.row_hash AS leaf FROM desk.fadm_bridge_arrival_retire t LEFT JOIN desk.fadm_bridge_arrival a ON a.id = t.arrival_id ORDER BY t.id LOOP
    IF r.prev_hash <> prev OR r.leaf IS NULL OR r.arrival_hash <> r.leaf
       OR r.row_hash <> desk.bridge_retire_hash(r.prev_hash, r.arrival_id, r.arrival_hash, r.reason, r.note, r.retired_at, r.cause_receipt) THEN RETURN false; END IF;
    prev := r.row_hash;
  END LOOP;
  RETURN true;
END $f$;

-- the RFC 9162 Merkle head over the retire notes (U11-31): lets a witness hold one 32-byte value for the whole retire log
CREATE OR REPLACE FUNCTION desk.bridge_retire_head() RETURNS bytea LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
  SELECT desk.bridge_rel_mth(coalesce((SELECT array_agg(t.row_hash ORDER BY t.id) FROM desk.fadm_bridge_arrival_retire t), '{}'::bytea[]))
$f$;

-- 2) THE RETIRE DOOR: all checks first, then all writes, one ledger line (U11-30) --------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.bridge_arrival_retire_do(p_ids bigint[], p_reason text, p_note text, p_actor uuid, p_min_age interval) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' SET lock_timeout = '3s' AS $f$
DECLARE i bigint; a desk.fadm_bridge_arrival; n integer := 0;
BEGIN
  IF p_ids IS NULL OR cardinality(p_ids) NOT BETWEEN 1 AND 50 OR p_reason IS NULL OR p_reason NOT IN ('link_closed', 'unknown_sender', 'test_traffic', 'duplicate')
     OR p_note IS NULL OR length(p_note) NOT BETWEEN 10 AND 240 OR p_min_age IS NULL OR cardinality(p_ids) <> (SELECT count(DISTINCT x) FROM unnest(p_ids) x) THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_retire_door', 0));
  FOREACH i IN ARRAY p_ids LOOP                                   -- pass 1: every line must pass, nothing is written before that
    SELECT * INTO a FROM desk.fadm_bridge_arrival x WHERE x.id = i;
    IF NOT FOUND THEN RETURN jsonb_build_object('why', 'unknown', 'id', i); END IF;
    IF a.outcome <> 'refused' OR a.company IS NOT NULL OR a.request_id IS NOT NULL THEN RETURN jsonb_build_object('why', 'not_retirable', 'id', i); END IF;
    IF a.at > clock_timestamp() - p_min_age THEN RETURN jsonb_build_object('why', 'too_new', 'id', i); END IF;
    IF EXISTS (SELECT 1 FROM desk.fadm_bridge_arrival_retire z WHERE z.arrival_id = i) THEN RETURN jsonb_build_object('why', 'already', 'id', i); END IF;
    IF p_reason = 'link_closed' AND desk.bridge_link_on_at(a.at) THEN RETURN jsonb_build_object('why', 'link_was_open', 'id', i); END IF;
  END LOOP;
  FOREACH i IN ARRAY p_ids LOOP                                   -- pass 2: write
    INSERT INTO desk.fadm_bridge_arrival_retire (arrival_id, arrival_hash, reason, note, retired_by, cause_receipt, prev_hash, row_hash)
      VALUES (i, decode(repeat('00', 32), 'hex'), p_reason, p_note, p_actor, decode(desk.bridge_link_cause(i) ->> 'receipt', 'hex'), decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));
    n := n + 1;
  END LOOP;
  PERFORM desk.fadm_audit(p_actor, 'bridge.arrivals_retired', jsonb_build_object('n', n, 'reason', p_reason));
  RETURN jsonb_build_object('why', 'ok', 'retired', n);
END $f$;
-- the public form of the door: a line must be at least one hour old
CREATE OR REPLACE FUNCTION desk.bridge_arrival_retire(p_ids bigint[], p_reason text, p_note text, p_actor uuid DEFAULT NULL) RETURNS jsonb LANGUAGE sql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
  SELECT desk.bridge_arrival_retire_do(p_ids, p_reason, p_note, p_actor, interval '1 hour')
$f$;

-- 3) WHAT THE SCREENS READ: the window shows the TRUE cause and leaves retired lines out; the problems, the alert, the screen door, the calc and the self-check follow ---------------------------------------
-- the stored line is never changed: only what is SHOWN says "off" when the link history proves the link was closed (U11-28)
CREATE OR REPLACE FUNCTION desk.bridge_arrival_win(p_from timestamptz, p_to timestamptz, p_test boolean) RETURNS SETOF desk.fadm_bridge_arrival LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT a.id, a.at, a.purpose, a.key_id, a.nonce_hash, a.outcome,
         CASE WHEN a.outcome = 'refused' AND a.why = 'key' AND NOT desk.bridge_link_on_at(a.at) THEN 'off' ELSE a.why END,
         a.request_id, a.company, a.is_test, a.sent_at, a.answer_ms, a.ed_ok, a.pq_ok, a.case_no, a.prev_hash, a.row_hash
    FROM desk.fadm_bridge_arrival a
   WHERE a.at >= p_from AND a.at <= p_to AND (p_test OR NOT a.is_test)
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_arrival_retire z WHERE z.arrival_id = a.id)
   ORDER BY a.id
$f$;

-- the problems read the window, so they show the true cause and never a retired line (the last 30 days before p_t, as before)
CREATE OR REPLACE FUNCTION desk.bridge_problems(p_t timestamptz, p_test boolean) RETURNS TABLE (q_pk text, q_n bigint, q_nref bigint, q_first_ref timestamptz, q_last_at timestamptz, q_last_id bigint, q_why text, q_company text, q_purpose text, q_key_id text, q_ed_ok boolean, q_pq_ok boolean, q_case_no text, q_state text, q_seen_at timestamptz)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  WITH pa AS (
    SELECT a.*, coalesce(a.request_id, 'glance:' || a.key_id) AS pk FROM desk.bridge_arrival_win(p_t - interval '30 days', p_t, p_test) a
    WHERE a.at > p_t - interval '30 days'),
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

CREATE OR REPLACE FUNCTION desk.fadm_bridge_alert_rate(p_t timestamptz, p_test boolean) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE n integer; rf integer; cur boolean; run timestamptz;
BEGIN
  SELECT count(*), count(*) FILTER (WHERE outcome = 'refused') INTO n, rf FROM desk.bridge_arrival_win(p_t - interval '10 minutes', p_t, p_test);
  cur := n > 0 AND rf > 0 AND rf * 100 > 5 * n;
  IF cur THEN
    WITH m AS (SELECT g AS mk FROM generate_series(date_trunc('minute', p_t) - interval '24 hours', date_trunc('minute', p_t), interval '1 minute') g),
    f AS (SELECT mk,
      (SELECT count(*) FROM desk.fadm_bridge_arrival x WHERE x.at > mk - interval '10 minutes' AND x.at <= mk AND (p_test OR NOT x.is_test) AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_arrival_retire z WHERE z.arrival_id = x.id)) AS n2,
      (SELECT count(*) FROM desk.fadm_bridge_arrival x WHERE x.at > mk - interval '10 minutes' AND x.at <= mk AND x.outcome = 'refused' AND (p_test OR NOT x.is_test) AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_arrival_retire z WHERE z.arrival_id = x.id)) AS r2 FROM m),
    l AS (SELECT max(mk) AS lastok FROM f WHERE NOT (n2 > 0 AND r2 > 0 AND r2 * 100 > 5 * n2))
    SELECT min(f.mk) INTO run FROM f, l WHERE l.lastok IS NULL OR f.mk > l.lastok;
    run := coalesce(run, date_trunc('minute', p_t));
  END IF;
  RETURN jsonb_build_object('id', 'rate', 'state', CASE WHEN cur THEN 'firing' ELSE 'fine' END, 'since', CASE WHEN cur THEN desk.bridge_ms(run) END,
    'pct', CASE WHEN n > 0 THEN round(rf * 1000.0 / n) / 10 END, 'arrived', n, 'refused', rf);
END $f$;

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
                LEFT JOIN (SELECT floor(extract(epoch FROM (t - a.at)) / 3600)::int AS k, count(*) AS c FROM desk.bridge_arrival_win(t - interval '8 hours', t, p_test) a
                           WHERE coalesce(a.request_id, 'glance:' || a.key_id) = p.q_pk AND a.at > t - interval '8 hours' GROUP BY 1) h ON h.k = g.k),
      'timeline', (SELECT coalesce(jsonb_agg(jsonb_build_object('at', desk.bridge_ms(q.at), 'outcome', q.outcome, 'why', q.why, 'sent_at', desk.bridge_ms(q.sent_at),
                     'age_ms', greatest(0, round(extract(epoch FROM (q.at - q.sent_at)) * 1000))::bigint) ORDER BY q.id), '[]'::jsonb)
                   FROM (SELECT a.* FROM desk.bridge_arrival_win(t - interval '30 days', t, p_test) a WHERE coalesce(a.request_id, 'glance:' || a.key_id) = p.q_pk ORDER BY a.id DESC LIMIT 12) q)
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

CREATE OR REPLACE FUNCTION desk.bridge_rel_calc(p_t timestamptz, p_window text, p_test boolean) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '8s' AS $f$
DECLARE span interval; bk integer; nb integer; wf timestamptz; cur jsonb; prv jsonb; hist jsonb := '[]'::jsonb; over_n integer; unusual_n integer; w_n integer; w_oldest timestamptz; i integer;
  b_t bigint[]; b_n bigint[]; b_r bigint[]; b_rate numeric[]; b_p95 numeric[]; f_rate boolean[]; f_p95 boolean[];
BEGIN
  IF p_window IS NULL OR p_window NOT IN ('24h', '30d', '90d') OR p_test IS NULL OR p_t IS NULL THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  span := CASE p_window WHEN '24h' THEN interval '24 hours' WHEN '30d' THEN interval '30 days' ELSE interval '90 days' END;
  bk := CASE p_window WHEN '24h' THEN 3600 ELSE 86400 END;
  wf := p_t - span; nb := ceil(extract(epoch FROM span) / bk)::int;
  cur := desk.bridge_rel_sum(wf, p_t, p_test);
  prv := desk.bridge_rel_sum(wf - span, wf - interval '1 microsecond', p_test);
  -- the history: one point per bucket from the raw rows of THAT bucket (the right edge belongs to the last bucket)
  SELECT array_agg(floor(extract(epoch FROM wf))::bigint + g.i * bk ORDER BY g.i), array_agg(coalesce(c.cnt, 0) ORDER BY g.i), array_agg(coalesce(c.ref, 0) ORDER BY g.i),
         array_agg(CASE WHEN coalesce(c.cnt, 0) >= desk.bridge_rel_bucket_min() THEN desk.bridge_rel_share(coalesce(c.ref, 0), coalesce(c.cnt, 0)) END ORDER BY g.i),
         array_agg(desk.bridge_rel_q(coalesce(c.lags, '{}'::bigint[]), 0.95, desk.bridge_rel_min('p95'))::numeric ORDER BY g.i)
    INTO b_t, b_n, b_r, b_rate, b_p95
    FROM generate_series(0, nb - 1) g(i)
    LEFT JOIN (SELECT least(nb - 1, floor((extract(epoch FROM x.at) - extract(epoch FROM wf)) / bk)::int) AS b, count(*) AS cnt, count(*) FILTER (WHERE x.outcome = 'refused') AS ref,
                      array_agg(greatest(0, floor(extract(epoch FROM (x.at - x.sent_at)) * 1000))::bigint) FILTER (WHERE x.outcome = 'accepted') AS lags
                 FROM desk.bridge_arrival_win(wf, p_t, p_test) x GROUP BY 1) c ON c.b = g.i;
  f_rate := desk.bridge_rel_unusual(b_rate); f_p95 := desk.bridge_rel_unusual(b_p95);
  FOR i IN 1..nb LOOP
    hist := hist || jsonb_build_array(jsonb_build_object('t', b_t[i], 'arrived', b_n[i], 'refused', b_r[i], 'rate_pct', b_rate[i], 'p95_ms', b_p95[i], 'unusual_rate', f_rate[i], 'unusual_p95', f_p95[i]));
  END LOOP;
  SELECT count(*) FILTER (WHERE (h ->> 'rate_pct')::numeric > 5), count(*) FILTER (WHERE (h ->> 'unusual_rate')::boolean OR (h ->> 'unusual_p95')::boolean) INTO over_n, unusual_n FROM jsonb_array_elements(hist) h;
  SELECT count(*), min(q_first_ref) INTO w_n, w_oldest FROM desk.bridge_problems(p_t, p_test) WHERE q_state IN ('trying', 'held');
  RETURN jsonb_build_object('why', 'ok', 'window', jsonb_build_object('name', p_window, 'from', desk.bridge_ms(wf), 'to', desk.bridge_ms(p_t), 'bucket_s', bk, 'buckets', nb))
    || cur
    || jsonb_build_object('waiting', jsonb_build_object('count', w_n, 'oldest_s', CASE WHEN w_oldest IS NOT NULL THEN floor(extract(epoch FROM (p_t - w_oldest)))::bigint END),
         'history', hist, 'over_limit_buckets', over_n, 'unusual_buckets', unusual_n,
         'previous', jsonb_build_object('arrived', prv -> 'success' -> 'arrived', 'refused', prv -> 'success' -> 'refused', 'success_pct', prv -> 'success' -> 'success_pct',
           'refused_pct', prv -> 'success' -> 'refused_pct', 'lag_p50_ms', prv -> 'latency' -> 'lag' -> 'p50_ms', 'lag_p95_ms', prv -> 'latency' -> 'lag' -> 'p95_ms'),
         'min_n', jsonb_build_object('share', desk.bridge_rel_min('share'), 'p50', desk.bridge_rel_min('p50'), 'p95', desk.bridge_rel_min('p95'), 'p99', desk.bridge_rel_min('p99')));
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_bridge_reliability_check() RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '120s' AS $f$
DECLARE w text; t timestamptz; span interval; r jsonb; bad text := NULL; windows integer := 0; fz integer := 0;
  d_all bigint; d_acc bigint; d_ref bigint; d_lag bigint[]; d_ans bigint[]; h_arr bigint; h_ref bigint; re_n bigint; pp_n bigint; l50 integer; l95 integer; l99 integer; a50 integer; a95 integer; a99 integer;
  hy jsonb; ci jsonb; fr record; leaves bytea[]; head bytea; m integer; day_from timestamptz; day_to timestamptz; rc_all bigint; rc_acc bigint; rc_ref bigint; sk jsonb; x_lag bigint[]; ex bigint; sv integer; q double precision;
BEGIN
  FOREACH w IN ARRAY ARRAY['24h', '30d', '90d'] LOOP
    t := clock_timestamp(); span := CASE w WHEN '24h' THEN interval '24 hours' WHEN '30d' THEN interval '30 days' ELSE interval '90 days' END;
    r := desk.bridge_rel_calc(t, w, false); windows := windows + 1;
    -- method 2: straight from the table, no helper of the first method
    SELECT count(*), count(*) FILTER (WHERE a.outcome = 'accepted'), count(*) FILTER (WHERE a.outcome = 'refused'),
           coalesce(array_agg(greatest(0, floor(extract(epoch FROM (a.at - a.sent_at)) * 1000))::bigint) FILTER (WHERE a.outcome = 'accepted'), '{}'::bigint[]),
           coalesce(array_agg(a.answer_ms::bigint) FILTER (WHERE a.outcome = 'accepted' AND a.answer_ms IS NOT NULL), '{}'::bigint[])
      INTO d_all, d_acc, d_ref, d_lag, d_ans FROM desk.fadm_bridge_arrival a WHERE a.at >= t - span AND a.at <= t AND NOT a.is_test AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_arrival_retire z WHERE z.arrival_id = a.id);
    IF bad IS NULL AND ((r -> 'success' ->> 'arrived')::bigint <> d_all OR (r -> 'success' ->> 'accepted')::bigint <> d_acc OR (r -> 'success' ->> 'refused')::bigint <> d_ref) THEN bad := w || ': the counts differ from a direct count of the table'; END IF;
    SELECT coalesce(sum((h ->> 'arrived')::bigint), 0), coalesce(sum((h ->> 'refused')::bigint), 0) INTO h_arr, h_ref FROM jsonb_array_elements(r -> 'history') h;
    IF bad IS NULL AND (h_arr <> d_all OR h_ref <> d_ref) THEN bad := w || ': the history does not add up to the totals'; END IF;
    IF bad IS NULL AND jsonb_array_length(r -> 'history') <> (r -> 'window' ->> 'buckets')::int THEN bad := w || ': the history has the wrong number of buckets'; END IF;
    IF bad IS NULL AND EXISTS (SELECT 1 FROM jsonb_array_elements(r -> 'history') h WHERE (h ->> 'arrived')::bigint < desk.bridge_rel_bucket_min() AND jsonb_typeof(h -> 'rate_pct') <> 'null') THEN bad := w || ': a bucket below the minimum shows a rate'; END IF;
    SELECT coalesce(sum((x ->> 'n')::bigint), 0) INTO re_n FROM jsonb_array_elements(r -> 'reasons') x;
    IF bad IS NULL AND re_n <> d_ref THEN bad := w || ': the reasons do not add up to the refused'; END IF;
    SELECT coalesce(sum((x.value ->> 'arrived')::bigint), 0) INTO pp_n FROM jsonb_each(r -> 'per_purpose') x;
    IF bad IS NULL AND pp_n <> d_all THEN bad := w || ': the two purposes do not add up to the arrivals'; END IF;
    IF bad IS NULL AND (r -> 'success' -> 'requests' ->> 'through')::bigint > (r -> 'success' -> 'requests' ->> 'total')::bigint THEN bad := w || ': more requests got through than there were'; END IF;
    hy := r -> 'hybrid';
    IF bad IS NULL AND ((hy ->> 'both_ok')::bigint + (hy ->> 'ed_only')::bigint + (hy ->> 'pq_only')::bigint + (hy ->> 'neither')::bigint + (hy ->> 'unchecked')::bigint <> d_all) THEN bad := w || ': the hybrid halves do not add up to the arrivals'; END IF;
    ci := r -> 'success' -> 'refused_ci';
    IF bad IS NULL AND d_all >= 3 AND (ci IS NULL OR (ci ->> 'low')::numeric > (r -> 'success' ->> 'refused_pct')::numeric + 0.05 OR (ci ->> 'high')::numeric < (r -> 'success' ->> 'refused_pct')::numeric - 0.05) THEN bad := w || ': the interval does not hold the refusal rate'; END IF;
    l50 := (r -> 'latency' -> 'lag' ->> 'p50_ms')::int; l95 := (r -> 'latency' -> 'lag' ->> 'p95_ms')::int; l99 := (r -> 'latency' -> 'lag' ->> 'p99_ms')::int;
    a50 := (r -> 'latency' -> 'answer' ->> 'p50_ms')::int; a95 := (r -> 'latency' -> 'answer' ->> 'p95_ms')::int; a99 := (r -> 'latency' -> 'answer' ->> 'p99_ms')::int;
    IF bad IS NULL AND ((l50 IS NOT NULL AND l95 IS NOT NULL AND l50 > l95) OR (l95 IS NOT NULL AND l99 IS NOT NULL AND l95 > l99) OR (a50 IS NOT NULL AND a95 IS NOT NULL AND a50 > a95) OR (a95 IS NOT NULL AND a99 IS NOT NULL AND a95 > a99)) THEN bad := w || ': p50 is not below p95 and p99'; END IF;
    IF bad IS NULL AND (l50 IS DISTINCT FROM CASE WHEN cardinality(d_lag) >= 3 THEN desk.bridge_rel_q_hand(d_lag, 0.5) END OR l95 IS DISTINCT FROM CASE WHEN cardinality(d_lag) >= 20 THEN desk.bridge_rel_q_hand(d_lag, 0.95) END
        OR a50 IS DISTINCT FROM CASE WHEN cardinality(d_ans) >= 3 THEN desk.bridge_rel_q_hand(d_ans, 0.5) END OR a95 IS DISTINCT FROM CASE WHEN cardinality(d_ans) >= 20 THEN desk.bridge_rel_q_hand(d_ans, 0.95) END) THEN bad := w || ': a percentile differs from the hand-worked one'; END IF;
    IF bad IS NULL AND d_all < 3 AND (r -> 'success' ->> 'success_pct') IS NOT NULL THEN bad := w || ': a share is shown with fewer than 3 lines'; END IF;
    IF bad IS NULL AND cardinality(d_lag) < 20 AND l95 IS NOT NULL THEN bad := w || ': a p95 is shown with fewer than 20 lines'; END IF;
    IF bad IS NULL AND cardinality(d_lag) < 100 AND l99 IS NOT NULL THEN bad := w || ': a p99 is shown with fewer than 100 lines'; END IF;
  END LOOP;
  -- method 3: the frozen days. The chain and the day order recompute, every frozen day equals a direct recount of its own day, the Merkle proofs verify, and the merged sketches agree with the raw rows within 1.5 percent
  SELECT count(*) INTO fz FROM desk.fadm_bridge_rel_day;
  IF bad IS NULL AND NOT desk.fadm_bridge_rel_frozen_verify() THEN bad := 'frozen: the chain or the order of the days does not recompute'; END IF;
  IF bad IS NULL AND fz > 0 THEN
    FOR fr IN SELECT * FROM desk.fadm_bridge_rel_day ORDER BY seq DESC LIMIT 400 LOOP
      day_from := fr.the_day::timestamp AT TIME ZONE 'UTC'; day_to := day_from + interval '1 day' - interval '1 microsecond';
      SELECT count(*), count(*) FILTER (WHERE a.outcome = 'accepted'), count(*) FILTER (WHERE a.outcome = 'refused') INTO rc_all, rc_acc, rc_ref
        FROM desk.fadm_bridge_arrival a WHERE a.at >= day_from AND a.at <= day_to AND NOT a.is_test AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_arrival_retire z WHERE z.arrival_id = a.id AND z.retired_at <= fr.frozen_at);
      IF rc_all <> fr.arrived OR rc_acc <> fr.accepted OR rc_ref <> fr.refused THEN bad := 'frozen day ' || fr.the_day::text || ': the counts differ from a direct recount'; EXIT; END IF;
      IF (SELECT coalesce(sum(e.value::text::bigint), 0) FROM jsonb_each(fr.reasons) e) <> fr.refused THEN bad := 'frozen day ' || fr.the_day::text || ': the reasons do not add up'; EXIT; END IF;
      IF (SELECT coalesce(sum(e.value::text::bigint), 0) FROM jsonb_each(fr.hybrid) e) <> fr.arrived THEN bad := 'frozen day ' || fr.the_day::text || ': the hybrid halves do not add up'; EXIT; END IF;
      IF (fr.lag_sk ->> 'n')::bigint <> fr.accepted THEN bad := 'frozen day ' || fr.the_day::text || ': the sketch does not hold every accepted line'; EXIT; END IF;
    END LOOP;
    IF bad IS NULL THEN
      SELECT array_agg(d.row_hash ORDER BY d.seq) INTO leaves FROM desk.fadm_bridge_rel_day d; head := desk.bridge_rel_mth(leaves);
      FOREACH m IN ARRAY ARRAY[0, (fz - 1) / 2, fz - 1] LOOP
        IF NOT desk.bridge_rel_verify_path(leaves[m + 1], m, fz, desk.bridge_rel_path(leaves, m), head) THEN bad := 'frozen: the inclusion proof of day number ' || (m + 1)::text || ' does not verify'; EXIT; END IF;
      END LOOP;
    END IF;
    IF bad IS NULL THEN
      SELECT NULL::jsonb INTO sk;
      SELECT desk.bridge_rel_sk_merge(NULL, NULL) INTO sk;
      FOR fr IN SELECT * FROM desk.fadm_bridge_rel_day ORDER BY seq LOOP sk := desk.bridge_rel_sk_merge(sk, fr.lag_sk); END LOOP;
      SELECT coalesce(array_agg(greatest(0, floor(extract(epoch FROM (a.at - a.sent_at)) * 1000))::bigint), '{}'::bigint[]) INTO x_lag
        FROM desk.fadm_bridge_arrival a
       WHERE a.outcome = 'accepted' AND NOT a.is_test AND a.at >= (SELECT min(d.the_day)::timestamp AT TIME ZONE 'UTC' FROM desk.fadm_bridge_rel_day d)
         AND a.at < (SELECT (max(d.the_day) + 1)::timestamp AT TIME ZONE 'UTC' FROM desk.fadm_bridge_rel_day d);
      IF cardinality(x_lag) > 0 THEN
        FOREACH q IN ARRAY ARRAY[0.5::double precision, 0.95::double precision] LOOP
          ex := desk.bridge_rel_item(x_lag, q); sv := desk.bridge_rel_sk_q(sk, q);
          IF sv IS NULL OR abs(sv - ex) > 0.015 * ex + 1 THEN bad := 'frozen: the merged sketch answers ' || coalesce(sv::text, 'nothing') || ' where the raw rows say ' || ex::text || ' at q ' || q::text; EXIT; END IF;
        END LOOP;
      END IF;
    END IF;
  END IF;
  -- method 4 (AD77): the retire notes. The chain and every leaf hash recompute, only refused lines with no customer request were retired, and the Merkle head of the notes verifies for the first, middle and last note
  IF bad IS NULL AND NOT desk.fadm_bridge_retire_verify() THEN bad := 'retired: the chain or the leaf hash of a retire note does not recompute'; END IF;
  IF bad IS NULL AND EXISTS (SELECT 1 FROM desk.fadm_bridge_arrival_retire z JOIN desk.fadm_bridge_arrival a ON a.id = z.arrival_id WHERE a.outcome <> 'refused' OR a.company IS NOT NULL) THEN bad := 'retired: a line that may not be retired was retired'; END IF;
  RETURN jsonb_build_object('ok', bad IS NULL, 'windows', windows, 'frozen_days', fz, 'retired_notes', (SELECT count(*) FROM desk.fadm_bridge_arrival_retire), 'first_difference', bad);
END $f$;

-- 4) GRANTS: nothing new for PUBLIC and nothing for the app role (it reaches all of this only through the doors it already has, which run as their owner) -----------------------------------------------------
REVOKE ALL ON FUNCTION desk.bridge_link_on_at(timestamptz), desk.bridge_rel_bucket_min(), desk.bridge_link_cause(bigint), desk.bridge_retire_hash(bytea, bigint, bytea, text, text, timestamptz, bytea),
  desk.bridge_retire_chain(), desk.fadm_bridge_retire_verify(), desk.bridge_retire_head(), desk.bridge_arrival_retire_do(bigint[], text, text, uuid, interval), desk.bridge_arrival_retire(bigint[], text, text, uuid) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  REVOKE ALL ON desk.fadm_bridge_arrival_retire FROM desk_app;
  REVOKE ALL ON FUNCTION desk.bridge_link_on_at(timestamptz), desk.bridge_link_cause(bigint), desk.fadm_bridge_retire_verify(), desk.bridge_retire_head(), desk.bridge_arrival_retire_do(bigint[], text, text, uuid, interval), desk.bridge_arrival_retire(bigint[], text, text, uuid) FROM desk_app;
END IF; END $g$;

-- 5) THE ONE-TIME RETIRE OF THE LINES 430 AND 431 (his 9 Dec 2026 17:08 word "RETIRE KERO") -----------------------------------------------------------------------------------------------------------------------
-- guarded by the facts of those two lines (id, key, purpose, outcome, no company, the minute, the link history): on any other database, and a second time, it finds nothing and does nothing
DO $m$
DECLARE ids bigint[]; r jsonb;
BEGIN
  SELECT array_agg(a.id ORDER BY a.id) INTO ids FROM desk.fadm_bridge_arrival a
   WHERE a.id IN (430, 431) AND a.key_id = 'founder-bridge-1' AND a.purpose = 'glance' AND a.outcome = 'refused' AND a.why = 'key' AND a.company IS NULL AND a.request_id IS NULL
     AND a.at >= timestamptz '2026-12-08 13:40:00+00' AND a.at < timestamptz '2026-12-08 13:41:00+00' AND NOT desk.bridge_link_on_at(a.at)
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_arrival_retire z WHERE z.arrival_id = a.id);
  IF ids IS NOT NULL THEN
    r := desk.bridge_arrival_retire(ids, 'link_closed', 'Retired on the chairman order of 9 Dec 2026: a program we could not identify sent these while the link was closed; refused before any check, no data crossed.', NULL);
    IF r ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'AD77: the two lines could not be retired: %', r ->> 'why' USING ERRCODE = 'P0BF1'; END IF;
    RAISE NOTICE 'AD77: retired % arrival line(s) of the closed link (their hashes stay in the chain)', r ->> 'retired';
  END IF;
END $m$;

-- SELFTEST (rolled back; P0BF9 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad77_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD77 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o2 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); t0 timestamptz := clock_timestamp(); i integer; r jsonb; ids bigint[]; ids_sig bigint[]; id_co bigint; link_open boolean; n0 integer; led0 bigint; bad boolean; h bytea; leaves bytea[]; pth bytea[]; v jsonb;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a77-' || sfx || '@selftest.invalid', 'AD77 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  -- the pure helpers ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  PERFORM pg_temp.ad77_ok(desk.bridge_rel_bucket_min() = 20, 'the chart minimum is 20 arrivals');
  PERFORM pg_temp.ad77_ok(NOT desk.bridge_link_on_at(timestamptz '2000-01-01 00:00:00+00'), 'before any switch the link was closed');
  PERFORM pg_temp.ad77_ok(desk.bridge_link_on_at(clock_timestamp()) = desk.fadm_bridge_on(), 'the link at this moment equals the present rule');
  link_open := desk.fadm_bridge_on();
  -- five lines written through the real writer: three "key" refusals, two "sig" refusals, one refusal that carries a request number and a TEST company
  FOR i IN 1..3 LOOP PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('77k' || i || sfx, 'UTF8')), 'glance', 'glance-key-77', 'refused', 'key', NULL, NULL, clock_timestamp(), NULL, NULL, NULL, NULL); END LOOP;
  FOR i IN 1..2 LOOP PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('77s' || i || sfx, 'UTF8')), 'glance', 'glance-sig-77', 'refused', 'sig', NULL, NULL, clock_timestamp(), NULL, false, false, NULL); END LOOP;
  PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('77c' || sfx, 'UTF8')), 'escalate', 'glance-co-77', 'refused', 'rate', 'REQ77' || substr(sfx, 1, 14), 'TEST-77-' || substr(sfx, 1, 6), clock_timestamp(), NULL, NULL, NULL, NULL);
  SELECT array_agg(id ORDER BY id) INTO ids FROM desk.fadm_bridge_arrival WHERE key_id = 'glance-key-77' AND at >= t0;
  SELECT array_agg(id ORDER BY id) INTO ids_sig FROM desk.fadm_bridge_arrival WHERE key_id = 'glance-sig-77' AND at >= t0;
  SELECT id INTO id_co FROM desk.fadm_bridge_arrival WHERE key_id = 'glance-co-77' AND at >= t0;
  PERFORM pg_temp.ad77_ok(cardinality(ids) = 3 AND cardinality(ids_sig) = 2 AND id_co IS NOT NULL, 'the six test lines were written');
  -- the true cause (U11-28): the stored line stays "key"; the window says "off" while the link was closed
  PERFORM pg_temp.ad77_ok((SELECT count(*) = 3 FROM desk.fadm_bridge_arrival WHERE key_id = 'glance-key-77' AND at >= t0 AND why = 'key'), 'the stored lines still say key (the record is never rewritten)');
  IF NOT link_open THEN
    PERFORM pg_temp.ad77_ok((SELECT count(*) = 3 FROM desk.bridge_arrival_win(t0, clock_timestamp(), true) w WHERE w.key_id = 'glance-key-77' AND w.why = 'off'), 'with the link closed the window shows Window was closed, not key');
    PERFORM pg_temp.ad77_ok((SELECT q_why = 'off' FROM desk.bridge_problems(clock_timestamp(), true) WHERE q_pk = 'glance:glance-key-77'), 'the problem row says off too');
  ELSE
    PERFORM pg_temp.ad77_ok((SELECT count(*) = 3 FROM desk.bridge_arrival_win(t0, clock_timestamp(), true) w WHERE w.key_id = 'glance-key-77' AND w.why = 'key'), 'with the link open a refused key stays key');
  END IF;
  PERFORM pg_temp.ad77_ok((SELECT count(*) = 2 FROM desk.bridge_arrival_win(t0, clock_timestamp(), true) w WHERE w.key_id = 'glance-sig-77' AND w.why = 'sig'), 'a different refusal word is never touched');
  -- the cause receipt (U11-29)
  r := desk.bridge_link_cause(ids[1]);
  PERFORM pg_temp.ad77_ok(r ->> 'why' = 'ok' AND length(r ->> 'receipt') = 64 AND (r ->> 'link_on')::boolean = link_open AND (r ->> 'recorded_why') = 'key', 'the cause receipt names the stored word and the link state');
  PERFORM pg_temp.ad77_ok(desk.bridge_link_cause(ids[1]) ->> 'receipt' = r ->> 'receipt' AND desk.bridge_link_cause(ids[2]) ->> 'receipt' <> r ->> 'receipt' AND desk.bridge_link_cause(-1) ->> 'why' = 'unknown', 'the receipt is repeatable, differs per line and an unknown line says unknown');
  -- the retire door refuses what it must (U11-30)
  PERFORM pg_temp.ad77_ok(desk.bridge_arrival_retire(ids, 'link_closed', 'a fresh line is never retired', o2) ->> 'why' = 'too_new', 'a line younger than an hour is refused');
  PERFORM pg_temp.ad77_ok(desk.bridge_arrival_retire_do(ARRAY[id_co], 'test_traffic', 'a line with a customer request', o2, interval '0 seconds') ->> 'why' = 'not_retirable', 'a line with a request number and a company cannot be retired');
  PERFORM pg_temp.ad77_ok(desk.bridge_arrival_retire_do(ARRAY[-5]::bigint[], 'duplicate', 'there is no such line', o2, interval '0 seconds') ->> 'why' = 'unknown', 'an unknown line is refused');
  PERFORM pg_temp.ad77_ok(desk.bridge_arrival_retire_do(ids, 'bogus', 'a reason that is not on the list', o2, interval '0 seconds') ->> 'why' = 'bad_input' AND desk.bridge_arrival_retire_do(ids, 'duplicate', 'short', o2, interval '0 seconds') ->> 'why' = 'bad_input'
    AND desk.bridge_arrival_retire_do(ARRAY[ids[1], ids[1]], 'duplicate', 'the same line twice in one call', o2, interval '0 seconds') ->> 'why' = 'bad_input', 'a bad reason, a short note and a repeated id are refused');
  n0 := (SELECT count(*) FROM desk.fadm_bridge_arrival_retire); led0 := (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.arrivals_retired');
  IF link_open THEN
    PERFORM pg_temp.ad77_ok(desk.bridge_arrival_retire_do(ids, 'link_closed', 'the link was open at that moment', o2, interval '0 seconds') ->> 'why' = 'link_was_open' AND (SELECT count(*) FROM desk.fadm_bridge_arrival_retire) = n0, 'a link_closed note is refused while the history says open, and nothing was written');
    PERFORM pg_temp.ad77_ok(desk.bridge_arrival_retire_do(ids, 'unknown_sender', 'sender not identified, refused at the door', o2, interval '0 seconds') ->> 'why' = 'ok', 'another reason can be written');
  ELSE
    r := desk.bridge_arrival_retire_do(ids, 'link_closed', 'the link was closed when these arrived', o2, interval '0 seconds');
    PERFORM pg_temp.ad77_ok(r ->> 'why' = 'ok' AND (r ->> 'retired')::int = 3, 'three lines retired with the history proof');
  END IF;
  PERFORM pg_temp.ad77_ok((SELECT count(*) = n0 + 3 FROM desk.fadm_bridge_arrival_retire) AND desk.bridge_arrival_retire_do(ids, 'duplicate', 'the same lines a second time', o2, interval '0 seconds') ->> 'why' = 'already', 'a second retire of the same line is refused');
  -- what the screens see after the notes
  PERFORM pg_temp.ad77_ok(NOT EXISTS (SELECT 1 FROM desk.bridge_arrival_win(t0, clock_timestamp(), true) w WHERE w.key_id = 'glance-key-77') AND (SELECT count(*) = 2 FROM desk.bridge_arrival_win(t0, clock_timestamp(), true) w WHERE w.key_id = 'glance-sig-77'), 'the retired lines leave the window and the others stay');
  PERFORM pg_temp.ad77_ok(NOT EXISTS (SELECT 1 FROM desk.bridge_problems(clock_timestamp(), true) WHERE q_pk = 'glance:glance-key-77') AND EXISTS (SELECT 1 FROM desk.bridge_problems(clock_timestamp(), true) WHERE q_pk = 'glance:glance-sig-77'), 'a problem made only of retired lines is gone, the others stay');
  PERFORM pg_temp.ad77_ok((SELECT count(*) = 3 FROM desk.fadm_bridge_arrival WHERE key_id = 'glance-key-77' AND at >= t0), 'the retired lines are still in the record');
  PERFORM pg_temp.ad77_ok(desk.fadm_bridge_arrival_verify(), 'the arrival chain still recomputes with the retired lines in it');
  PERFORM pg_temp.ad77_ok(desk.fadm_bridge_retire_verify(), 'the retire chain and every leaf recompute');
  -- append-only (U11-31)
  BEGIN UPDATE desk.fadm_bridge_arrival_retire SET note = 'changed note text here'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD77 selftest: a retire note was changed'; END IF; END;
  BEGIN DELETE FROM desk.fadm_bridge_arrival_retire; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD77 selftest: a retire note was deleted'; END IF; END;
  BEGIN TRUNCATE desk.fadm_bridge_arrival_retire; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD77 selftest: the retire log was truncated'; END IF; END;
  PERFORM pg_temp.ad77_ok((SELECT count(*) FROM desk.fadm_bridge_arrival_retire) >= 3 AND desk.fadm_bridge_retire_verify(), 'after the tamper attempts every note is still there and the chain still recomputes');
  -- the Merkle head of the notes and an inclusion proof of the newest one (U11-31)
  SELECT array_agg(t.row_hash ORDER BY t.id) INTO leaves FROM desk.fadm_bridge_arrival_retire t; h := desk.bridge_retire_head();
  PERFORM pg_temp.ad77_ok(octet_length(h) = 32 AND h = desk.bridge_rel_mth(leaves), 'the retire head is the RFC 9162 Merkle head of the notes');
  pth := desk.bridge_rel_path(leaves, cardinality(leaves) - 1);
  PERFORM pg_temp.ad77_ok(desk.bridge_rel_verify_path(leaves[cardinality(leaves)], cardinality(leaves) - 1, cardinality(leaves), pth, h), 'the inclusion proof of the newest note verifies against the head');
  -- the ledger word, one line, counts and a closed word only
  PERFORM pg_temp.ad77_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.arrivals_retired') > led0 AND NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.arrivals_retired' AND (NOT detail ? 'n' OR NOT detail ? 'reason' OR detail ? 'key_id' OR detail ? 'request_id')), 'the retire wrote its ledger word with a count and a reason only');
  PERFORM pg_temp.ad77_ok(desk.fadm_ledger_verify(), 'the ledger chain still recomputes');
  -- the chart rule (U11-33): a bucket under the minimum never shows a rate; a bucket at or over it does
  v := desk.bridge_rel_calc(clock_timestamp(), '24h', true);
  PERFORM pg_temp.ad77_ok(jsonb_array_length(v -> 'history') = 24 AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v -> 'history') x WHERE (x ->> 'arrived')::int < 20 AND jsonb_typeof(x -> 'rate_pct') <> 'null')
    AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v -> 'history') x WHERE (x ->> 'arrived')::int >= 20 AND jsonb_typeof(x -> 'rate_pct') = 'null'), 'no bucket under 20 arrivals shows a rate and every bucket of 20 or more does');
  PERFORM pg_temp.ad77_ok((v ->> 'over_limit_buckets')::int = (SELECT count(*) FROM jsonb_array_elements(v -> 'history') x WHERE jsonb_typeof(x -> 'rate_pct') = 'number' AND (x ->> 'rate_pct')::numeric > 5), 'only buckets that show a rate can count as over the limit');
  -- the self-check still passes with the new rules (U11-34)
  PERFORM pg_temp.ad77_ok((desk.fadm_bridge_reliability_check() ->> 'ok')::boolean, 'the reliability self-check passes: ' || coalesce(desk.fadm_bridge_reliability_check() ->> 'first_difference', 'nothing'));
  -- rights (U11-35)
  PERFORM pg_temp.ad77_ok((SELECT relrowsecurity AND relforcerowsecurity FROM pg_class WHERE oid = to_regclass('desk.fadm_bridge_arrival_retire')) AND EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_arrival_retire' AND policyname = 'p_bridge_none' AND qual = 'false'), 'the retire log has forced RLS and a deny-all policy');
  PERFORM pg_temp.ad77_ok(NOT has_table_privilege('public', 'desk.fadm_bridge_arrival_retire', 'SELECT') AND NOT has_function_privilege('public', 'desk.bridge_arrival_retire(bigint[],text,text,uuid)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.bridge_link_cause(bigint)', 'EXECUTE'), 'PUBLIC has nothing on the retire log or the doors');
  RAISE EXCEPTION 'AD77 selftest passed, rolling back' USING ERRCODE = 'P0BF9';
EXCEPTION WHEN SQLSTATE 'P0BF9' THEN RAISE NOTICE 'AD77 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
