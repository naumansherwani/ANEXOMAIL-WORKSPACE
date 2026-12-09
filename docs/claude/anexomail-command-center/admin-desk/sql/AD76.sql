-- AD76 = AD01..AD75 CARRIED FORWARD (builds on AD71 arrival record + helpers bridge_arrival_win / bridge_problems / bridge_ms / bridge_append_only (AD53), AD72 refusal-rate alert, AD09 fadm_runbook_staff, AD02 ledger kinds and fadm_audit).
-- AD76 (phase BL-29CC1-D5C part 6 step 1 U11 RELIABILITY, SIDE: RESOLUTION HUB, his 9 Dec 2026 04:58 word "ONE BY ONE PHASE", his 05:01 word "WEB SEARCH CHINA, JAPAN, TAIWAN, SOUTH KOREA, DUNIYA" and his 05:08 word "DUNIYA KA SUPER ADVANCE AD76 SQL, RULE 52 HYBRID, DATABASE KO LOHA BANANA DO"): THE RELIABILITY OF THE EXECUTIVE COMMAND LINK, MEASURED, FROZEN AND PROVEN. NEW file; no older AD file is edited.
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist U11-1..U11-27, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   A) THE READ DOOR desk.fadm_bridge_reliability(actor, window, test, as_of), window = 24h, 30d, 90d: success and refusal rate against the 5% limit, "limit used" and "budget left" with a plain word, requests that got through (counted per REQUEST NUMBER so retries never inflate failures),
--      latency p50 / p95 / p99 of the signed-to-arrived age and of the Hub's own answer time, slow share, tail ratio, attempts per request, the same per purpose, refusal reasons, the history per bucket, the oldest waiting request, the window before. Test traffic (TEST-) off by default, the 90 day as-of picker of U10 reused.
--   B) HONEST STATISTICS: the Wilson score interval of the refusal rate and a verdict over / under / unclear (one failure of ten lines never makes a loud number); a small-cell rule (3 / 3 / 20 / 100 lines) with "Too few to show"; percentiles ONLY from raw rows (percentile_cont), never averaged; unusual days by the modified z-score (median and MAD, Iglewicz and Hoaglin).
--   C) RULE 52 HYBRID IN THE NUMBERS: the signature health of every arrival by half: both Ed25519 AND ML-DSA-65 right, only one right (one algorithm or one key is failing, called out by name), neither, not checked.
--   D) FROZEN DAYS: one append-only, hash-chained, advisory-locked, forced-RLS line per completed UTC day of real traffic (counts, reasons, hybrid halves, and two DDSketch quantile sketches, relative error 1%, mergeable); frozen lazily by the door itself; an RFC 9162 Merkle tree over the days with head, inclusion path and the RFC verify algorithm, all in SQL.
--   E) BULKHEAD AND SELF-CHECK: one call in flight per member and at most 4 overall (else slow_down); desk.fadm_bridge_reliability_check() (installer only) recomputes everything by a second and a third method and names the first thing that differs.
--   F) ledger words bridge.reliability_view (one line per member per 10 minutes, window word only), bridge.reliability_frozen (days frozen, last day), ad76.selftest. Counts and closed words only, never a request number, company, key or note.
-- ADVANCE-RESEARCH: [BL-29CC1-D5C U11] docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md U11-1..27 + records rec494 (Google SRE Workbook burn rate and the low-traffic caveat; Alibaba Cloud Service Mesh SLO error budget and rolling windows; LY Corporation success and latency SLIs with one summary view; Mercari good over all requests and one alert not two; Bilibili retries distort failure counts and per-API numbers; iThome good over valid events and budget action words; a 2026 percentile-tail article on p95 / p99 per route and the p99 to p50 ratio; the DDSketch paper on mergeable relative-error quantiles; RFC 9162 Merkle trees; Wilson 1927 and Iglewicz and Hoaglin 1993 read 9 Dec 2026). South Korea: no company page found (told to him).
-- SCHEMA-FIRST: read before writing: AD71 (fadm_bridge_arrival columns and checks, the hash-chain trigger, forced RLS with the deny-all policy p_bridge_none, bridge_arrival_win, bridge_problems, bridge_ms, the staff test, the 90 day as-of rule, one audit line per member per 10 minutes, the selftest style), AD53 (bridge_append_only), AD72 (the one deduped refusal-rate alert: it stays the alert, this file only SHOWS the limit), AD75 (RFC 9162 Merkle style, hybrid composite id), AD09 (fadm_runbook_staff), AD02 (fadm_ledger_kind, fadm_audit).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD76-check.sql
-- WHAT IT NEVER DOES: it never stores or returns a key, a signature, a nonce, a request number, a company or a case number (counts and closed words only), never calls Executive Command (one-way law), never guesses a number from too few lines, never lets the app role touch the frozen table.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the ONE door fadm_bridge_reliability and nothing else; PUBLIC has nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the arrival record only exists from the AD71 install onward, so a 90 day window is mostly empty at first (zero is data, shares say Too few to show); percentile_cont over raw rows is exact but reads every row of the window: the record is capped by its own flood guard (200 lines a minute) and the sender stops after 8 refusals, so it stays small, and if a window cannot be answered in 8 seconds the door fails closed (the Rust door says Data unavailable); the frozen days use jsonb text for their hash (stable within a PostgreSQL major version); the multi-window paging rules of the SRE books (14.4 and 6 times burn) are for large traffic and are NOT used, the Hub keeps its own AD72 alert; the SIGNED head of the frozen days is U13 (Export), not here; the bulkhead locks are proven by a second session in the test run, not inside the one-transaction selftest.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_bridge_arrival') IS NULL OR to_regprocedure('desk.bridge_arrival_win(timestamptz,timestamptz,boolean)') IS NULL OR to_regprocedure('desk.bridge_problems(timestamptz,boolean)') IS NULL
     OR to_regprocedure('desk.bridge_ms(timestamptz)') IS NULL OR to_regprocedure('desk.fadm_runbook_staff(uuid)') IS NULL OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL
     OR to_regprocedure('desk.fadm_bridge_alert_rate(timestamptz,boolean)') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL THEN
    RAISE EXCEPTION 'AD76 needs AD02, AD09, AD53, AD71 and AD72 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('bridge.reliability_view', 'info', 'BL-29CC1-D5C U11 AD76: a staff member looked at the reliability tab (once per 10 minutes per member; window word and as-of flag only, never a request number, company or key)'),
  ('bridge.reliability_frozen', 'info', 'BL-29CC1-D5C U11 AD76: completed days of the arrival record were frozen into the reliability log (number of days and the last day only)'),
  ('ad76.selftest', 'info', 'AD76')
ON CONFLICT (kind) DO NOTHING;

-- 0) THE SMALL-CELL RULE AND THE PLAIN HELPERS (pure, no table) ------------------------------------------------------------------------------------------------------------------------------------------
-- the minimum number of lines a number needs before it is shown (U11-10): a share and p50 = 3, p95 = 20, p99 = 100
CREATE OR REPLACE FUNCTION desk.bridge_rel_min(p_kind text) RETURNS integer LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE p_kind WHEN 'share' THEN 3 WHEN 'p50' THEN 3 WHEN 'p95' THEN 20 WHEN 'p99' THEN 100 END
$f$;

-- a share in percent with one decimal; NULL ("Too few to show") when the whole is under the minimum; zero is data
CREATE OR REPLACE FUNCTION desk.bridge_rel_share(p_part bigint, p_all bigint, p_need integer DEFAULT 3) RETURNS numeric LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE WHEN p_all IS NOT NULL AND p_part IS NOT NULL AND p_all > 0 AND p_all >= p_need THEN round(p_part * 1000.0 / p_all) / 10 END
$f$;

-- a percentile of RAW values with percentile_cont (never averaged); NULL when the list is shorter than the minimum
CREATE OR REPLACE FUNCTION desk.bridge_rel_q(p_vals bigint[], p_q double precision, p_need integer) RETURNS integer LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE WHEN p_need > 0 AND coalesce(cardinality(p_vals), 0) >= p_need THEN (SELECT round(percentile_cont(p_q) WITHIN GROUP (ORDER BY v))::int FROM unnest(p_vals) v) END
$f$;

-- the same percentile worked out BY HAND (sort, rank = 1 + q * (n - 1), interpolate): the self-check uses it as the second method
CREATE OR REPLACE FUNCTION desk.bridge_rel_q_hand(p_vals bigint[], p_q double precision) RETURNS integer LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
DECLARE s bigint[]; cnt integer; rk double precision; lo integer; hi integer;
BEGIN
  cnt := coalesce(cardinality(p_vals), 0);
  IF cnt = 0 THEN RETURN NULL; END IF;
  SELECT array_agg(v ORDER BY v) INTO s FROM unnest(p_vals) v;
  rk := 1 + p_q * (cnt - 1); lo := floor(rk)::int; hi := ceil(rk)::int;
  RETURN round(s[lo] + (rk - lo) * (s[hi] - s[lo]))::int;
END $f$;

-- the single value at rank floor(q * (n - 1)) of the sorted list (no interpolation): the value a DDSketch answer is held against
CREATE OR REPLACE FUNCTION desk.bridge_rel_item(p_vals bigint[], p_q double precision) RETURNS bigint LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE WHEN coalesce(cardinality(p_vals), 0) = 0 THEN NULL
         ELSE (SELECT s FROM (SELECT v AS s, row_number() OVER (ORDER BY v) AS rn FROM unnest(p_vals) v) o WHERE o.rn = floor(p_q * (cardinality(p_vals) - 1))::bigint + 1) END
$f$;

-- p99 to p50 ratio: the tail widening early warning; only when both are shown and p50 is above 0
CREATE OR REPLACE FUNCTION desk.bridge_rel_tail(p_p50 integer, p_p99 integer) RETURNS numeric LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE WHEN p_p50 IS NOT NULL AND p_p99 IS NOT NULL AND p_p50 > 0 THEN round(p_p99::numeric / p_p50, 1) END
$f$;

-- LIMIT USED (U11-9, burn-rate style): the refusal rate divided by the 5 percent limit; 1.00 = exactly at the limit; NULL when too few
CREATE OR REPLACE FUNCTION desk.bridge_rel_used(p_refused bigint, p_arrived bigint) RETURNS numeric LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE WHEN p_arrived IS NOT NULL AND p_arrived > 0 AND p_arrived >= desk.bridge_rel_min('share') THEN round(p_refused * 20.0 / p_arrived, 2) END
$f$;

-- BUDGET LEFT (U11-13): 100 minus the limit used in percent; negative when the limit is passed; NULL when too few
CREATE OR REPLACE FUNCTION desk.bridge_rel_left(p_refused bigint, p_arrived bigint) RETURNS numeric LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE WHEN p_arrived IS NOT NULL AND p_arrived > 0 AND p_arrived >= desk.bridge_rel_min('share') THEN round(100 - p_refused * 2000.0 / p_arrived, 1) END
$f$;

-- the plain word of the budget (U11-13): comfortable over 50 left, tight 10 to 50, low under 10 but not spent, over below 0
CREATE OR REPLACE FUNCTION desk.bridge_rel_band(p_left numeric) RETURNS text LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE WHEN p_left IS NULL THEN NULL WHEN p_left > 50 THEN 'comfortable' WHEN p_left >= 10 THEN 'tight' WHEN p_left >= 0 THEN 'low' ELSE 'over' END
$f$;

-- 0b) HONEST STATISTICS (U11-18, U11-21) ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the Wilson score interval of a share, in percent with one decimal, as {low, high}; z = 1.959964 is the 95 percent level; NULL when the whole is 0 or the part is impossible
CREATE OR REPLACE FUNCTION desk.bridge_rel_wilson(p_part bigint, p_all bigint, p_z double precision DEFAULT 1.959964) RETURNS numeric[] LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE WHEN p_all IS NULL OR p_part IS NULL OR p_all <= 0 OR p_part < 0 OR p_part > p_all THEN NULL
    ELSE ARRAY[
      round((100 * greatest(0::double precision, (c.ph + c.z2 / (2 * c.n) - c.z * sqrt(c.ph * (1 - c.ph) / c.n + c.z2 / (4 * c.n * c.n))) / (1 + c.z2 / c.n)))::numeric, 1),
      round((100 * least(1::double precision,    (c.ph + c.z2 / (2 * c.n) + c.z * sqrt(c.ph * (1 - c.ph) / c.n + c.z2 / (4 * c.n * c.n))) / (1 + c.z2 / c.n)))::numeric, 1)] END
  FROM (SELECT p_part::double precision / nullif(p_all, 0) AS ph, p_all::double precision AS n, p_z AS z, p_z * p_z AS z2) c
$f$;

-- the verdict against the 5 percent limit: over when the LOW end of the interval is above 5, under when the HIGH end is below 5, else unclear; NULL under the minimum
CREATE OR REPLACE FUNCTION desk.bridge_rel_verdict(p_refused bigint, p_arrived bigint) RETURNS text LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE WHEN p_arrived IS NULL OR p_arrived < desk.bridge_rel_min('share') THEN NULL
              WHEN (desk.bridge_rel_wilson(p_refused, p_arrived))[1] > 5 THEN 'over'
              WHEN (desk.bridge_rel_wilson(p_refused, p_arrived))[2] < 5 THEN 'under'
              ELSE 'unclear' END
$f$;

-- UNUSUAL POINTS (modified z-score of Iglewicz and Hoaglin 1993): 0.6745 * (x - median) / MAD above 3.5; when MAD is 0 the mean absolute deviation takes its place, (x - median) / (1.253314 * meanAD);
-- upward only (a better day is not an alarm); needs 7 points that are not NULL, else nothing is flagged; the answer has one flag per position
CREATE OR REPLACE FUNCTION desk.bridge_rel_unusual(p_vals numeric[]) RETURNS boolean[] LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
DECLARE cnt integer := coalesce(cardinality(p_vals), 0); known integer; med double precision; mad double precision; mean_ad double precision; flags boolean[] := ARRAY[]::boolean[]; i integer; z double precision;
BEGIN
  FOR i IN 1..cnt LOOP flags := flags || false; END LOOP;
  SELECT count(*) INTO known FROM unnest(p_vals) v WHERE v IS NOT NULL;
  IF known < 7 THEN RETURN flags; END IF;
  SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY v::double precision) INTO med FROM unnest(p_vals) v WHERE v IS NOT NULL;
  SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY abs(v::double precision - med)), avg(abs(v::double precision - med)) INTO mad, mean_ad FROM unnest(p_vals) v WHERE v IS NOT NULL;
  IF mad = 0 AND mean_ad = 0 THEN RETURN flags; END IF;
  FOR i IN 1..cnt LOOP
    IF p_vals[i] IS NOT NULL THEN
      z := CASE WHEN mad > 0 THEN 0.6745 * (p_vals[i]::double precision - med) / mad ELSE (p_vals[i]::double precision - med) / (1.253314 * mean_ad) END;
      flags[i] := z > 3.5;
    END IF;
  END LOOP;
  RETURN flags;
END $f$;

-- 0c) DDSKETCH (Masson, Rim, Lee, VLDB 2019): relative error 1 percent, mergeable (U11-22) ---------------------------------------------------------------------------------------------------------------
-- a sketch is {"a": 0.01, "n": all values, "z": values of 0, "b": {bucket index: count}}; gamma = 1.01 / 0.99; the value v > 0 goes to bucket ceil(ln v / ln gamma); the bucket i answers 2 * gamma^i / (gamma + 1)
CREATE OR REPLACE FUNCTION desk.bridge_rel_sk_make(p_vals bigint[]) RETURNS jsonb LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT jsonb_build_object('a', 0.01, 'n', coalesce(cardinality(p_vals), 0), 'z', coalesce((SELECT count(*) FROM unnest(p_vals) v WHERE v <= 0), 0),
    'b', coalesce((SELECT jsonb_object_agg(g.i::text, g.c)
                     FROM (SELECT ceil(ln(v::double precision) / ln(1.01::double precision / 0.99::double precision))::int AS i, count(*) AS c FROM unnest(p_vals) v WHERE v > 0 GROUP BY 1) g), '{}'::jsonb))
$f$;

-- two sketches merged are the sketch of the two lists joined: the counts of the same bucket add up
CREATE OR REPLACE FUNCTION desk.bridge_rel_sk_merge(p_a jsonb, p_b jsonb) RETURNS jsonb LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT CASE WHEN p_a IS NULL THEN p_b WHEN p_b IS NULL THEN p_a
    ELSE jsonb_build_object('a', 0.01, 'n', (p_a ->> 'n')::bigint + (p_b ->> 'n')::bigint, 'z', (p_a ->> 'z')::bigint + (p_b ->> 'z')::bigint,
      'b', coalesce((SELECT jsonb_object_agg(m.k, m.c)
                       FROM (SELECT u.k, sum(u.c)::bigint AS c
                               FROM (SELECT e.key AS k, e.value::text::bigint AS c FROM jsonb_each(p_a -> 'b') e UNION ALL SELECT e.key, e.value::text::bigint FROM jsonb_each(p_b -> 'b') e) u GROUP BY u.k) m), '{}'::jsonb)) END
$f$;

-- the quantile of a sketch: walk the buckets upward until the count passes rank floor(q * (n - 1)); within 1 percent of the true value at that rank
CREATE OR REPLACE FUNCTION desk.bridge_rel_sk_q(p_sk jsonb, p_q double precision) RETURNS integer LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
DECLARE cnt bigint; zero_n bigint; rk bigint; cum bigint; r record; g double precision := 1.01::double precision / 0.99;
BEGIN
  IF p_sk IS NULL THEN RETURN NULL; END IF;
  cnt := (p_sk ->> 'n')::bigint;
  IF cnt IS NULL OR cnt <= 0 THEN RETURN NULL; END IF;
  zero_n := (p_sk ->> 'z')::bigint; rk := floor(p_q * (cnt - 1))::bigint;
  IF rk < zero_n THEN RETURN 0; END IF;
  cum := zero_n;
  FOR r IN SELECT e.key::int AS i, e.value::text::bigint AS c FROM jsonb_each(p_sk -> 'b') e ORDER BY e.key::int LOOP
    cum := cum + r.c;
    IF cum > rk THEN RETURN round(2 * power(g, r.i) / (g + 1))::int; END IF;
  END LOOP;
  RETURN NULL;
END $f$;

-- 0d) RFC 9162 MERKLE TREE (U11-24): tree head, inclusion path, and the verify algorithm of section 2.1.3.2, on SHA-256 with the 0x00 leaf and 0x01 node prefixes -------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.bridge_rel_mth(p_leaves bytea[]) RETURNS bytea LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
DECLARE cnt integer := coalesce(cardinality(p_leaves), 0); k integer;
BEGIN
  IF cnt = 0 THEN RETURN sha256(''::bytea); END IF;
  IF cnt = 1 THEN RETURN sha256('\x00'::bytea || p_leaves[1]); END IF;
  k := 1; WHILE k * 2 < cnt LOOP k := k * 2; END LOOP;                    -- the largest power of two smaller than the count
  RETURN sha256('\x01'::bytea || desk.bridge_rel_mth(p_leaves[1:k]) || desk.bridge_rel_mth(p_leaves[k + 1:cnt]));
END $f$;

-- the audit path of the leaf at index p_m (counted from 0)
CREATE OR REPLACE FUNCTION desk.bridge_rel_path(p_leaves bytea[], p_m integer) RETURNS bytea[] LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
DECLARE cnt integer := coalesce(cardinality(p_leaves), 0); k integer;
BEGIN
  IF p_m IS NULL OR p_m < 0 OR p_m >= cnt THEN RETURN NULL; END IF;
  IF cnt = 1 THEN RETURN ARRAY[]::bytea[]; END IF;
  k := 1; WHILE k * 2 < cnt LOOP k := k * 2; END LOOP;
  IF p_m < k THEN RETURN desk.bridge_rel_path(p_leaves[1:k], p_m) || ARRAY[desk.bridge_rel_mth(p_leaves[k + 1:cnt])];
  ELSE RETURN desk.bridge_rel_path(p_leaves[k + 1:cnt], p_m - k) || ARRAY[desk.bridge_rel_mth(p_leaves[1:k])]; END IF;
END $f$;

-- the verification of RFC 9162 2.1.3.2: p_leaf is the leaf DATA (the row hash of a frozen day), p_n the tree size, p_root the tree head
CREATE OR REPLACE FUNCTION desk.bridge_rel_verify_path(p_leaf bytea, p_m integer, p_n integer, p_path bytea[], p_root bytea) RETURNS boolean LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
DECLARE fn integer; sn integer; r bytea; p bytea;
BEGIN
  IF p_leaf IS NULL OR p_m IS NULL OR p_n IS NULL OR p_root IS NULL OR p_m < 0 OR p_m >= p_n THEN RETURN false; END IF;
  fn := p_m; sn := p_n - 1; r := sha256('\x00'::bytea || p_leaf);
  FOREACH p IN ARRAY coalesce(p_path, ARRAY[]::bytea[]) LOOP
    IF sn = 0 THEN RETURN false; END IF;
    IF (fn & 1) = 1 OR fn = sn THEN
      r := sha256('\x01'::bytea || p || r);
      IF (fn & 1) = 0 THEN
        WHILE (fn & 1) = 0 AND fn <> 0 LOOP fn := fn >> 1; sn := sn >> 1; END LOOP;
      END IF;
    ELSE
      r := sha256('\x01'::bytea || r || p);
    END IF;
    fn := fn >> 1; sn := sn >> 1;
  END LOOP;
  RETURN sn = 0 AND r = p_root;
END $f$;

-- 1) THE FROZEN DAYS (U11-23): one append-only, hash-chained line per completed UTC day of REAL traffic -----------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_rel_day (
  seq       bigint GENERATED ALWAYS AS IDENTITY UNIQUE,                 -- the order of the chain
  the_day   date PRIMARY KEY,                                           -- the UTC day this line freezes
  arrived   bigint NOT NULL CHECK (arrived >= 0),
  accepted  bigint NOT NULL CHECK (accepted >= 0),
  refused   bigint NOT NULL CHECK (refused >= 0),
  requests  bigint NOT NULL CHECK (requests >= 0),                      -- distinct request numbers that arrived this day
  through   bigint NOT NULL CHECK (through >= 0),                       -- of them, those with at least one accepted arrival this day
  reasons   jsonb NOT NULL CHECK (jsonb_typeof(reasons) = 'object'),    -- the refusal words with their counts
  hybrid    jsonb NOT NULL CHECK (jsonb_typeof(hybrid) = 'object'),     -- both_ok / ed_only / pq_only / neither / unchecked
  lag_sk    jsonb NOT NULL CHECK (jsonb_typeof(lag_sk) = 'object'),     -- DDSketch of the signed-to-arrived age (ms) of the accepted arrivals
  ans_sk    jsonb NOT NULL CHECK (jsonb_typeof(ans_sk) = 'object'),     -- DDSketch of the Hub's own answer time (ms) of the accepted arrivals
  frozen_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  prev_hash bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash  bytea NOT NULL CHECK (octet_length(row_hash) = 32),
  CHECK (arrived = accepted + refused),
  CHECK (through <= requests)
);

CREATE OR REPLACE FUNCTION desk.bridge_rel_day_hash(p_prev bytea, p_day date, p_arrived bigint, p_accepted bigint, p_refused bigint, p_requests bigint, p_through bigint, p_reasons jsonb, p_hybrid jsonb, p_lag jsonb, p_ans jsonb) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || convert_to('AD76.v1|' || p_day::text || '|' || p_arrived || '|' || p_accepted || '|' || p_refused || '|' || p_requests || '|' || p_through || '|' || p_reasons::text || '|' || p_hybrid::text || '|' || p_lag::text || '|' || p_ans::text, 'UTF8'))
$f$;

-- the chain trigger: one writer at the head, days follow one another, a day freezes only after it is over, the hashes are made here and never taken from the caller
CREATE OR REPLACE FUNCTION desk.bridge_rel_day_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea; last_day date;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_rel_day_chain', 0));
  IF NEW.the_day >= (clock_timestamp() AT TIME ZONE 'UTC')::date THEN RAISE EXCEPTION 'a day is frozen only after it is over' USING ERRCODE = 'check_violation'; END IF;
  SELECT d.row_hash, d.the_day INTO prev, last_day FROM desk.fadm_bridge_rel_day d ORDER BY d.seq DESC LIMIT 1;
  IF last_day IS NOT NULL AND NEW.the_day <> last_day + 1 THEN RAISE EXCEPTION 'frozen days follow one another' USING ERRCODE = 'check_violation'; END IF;
  NEW.prev_hash := coalesce(prev, decode(repeat('00', 32), 'hex'));
  NEW.frozen_at := clock_timestamp();
  NEW.row_hash := desk.bridge_rel_day_hash(NEW.prev_hash, NEW.the_day, NEW.arrived, NEW.accepted, NEW.refused, NEW.requests, NEW.through, NEW.reasons, NEW.hybrid, NEW.lag_sk, NEW.ans_sk);
  RETURN NEW;
END $f$;

ALTER TABLE desk.fadm_bridge_rel_day ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_bridge_rel_day FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_bridge_rel_day FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_rel_day' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_bridge_rel_day FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;
DROP TRIGGER IF EXISTS bridge_rel_day_chain ON desk.fadm_bridge_rel_day;
CREATE TRIGGER bridge_rel_day_chain BEFORE INSERT ON desk.fadm_bridge_rel_day FOR EACH ROW EXECUTE FUNCTION desk.bridge_rel_day_chain();
DROP TRIGGER IF EXISTS bridge_rel_day_ro ON desk.fadm_bridge_rel_day;
CREATE TRIGGER bridge_rel_day_ro BEFORE UPDATE OR DELETE ON desk.fadm_bridge_rel_day FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS bridge_rel_day_tr ON desk.fadm_bridge_rel_day;
CREATE TRIGGER bridge_rel_day_tr BEFORE TRUNCATE ON desk.fadm_bridge_rel_day FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

-- what one UTC day of REAL traffic (no TEST- lines) looks like: counts, requests, reasons, hybrid halves, the two sketches
CREATE OR REPLACE FUNCTION desk.bridge_rel_day_calc(p_day date) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '8s' AS $f$
DECLARE d_from timestamptz; d_to timestamptz; n_all bigint; n_acc bigint; n_ref bigint; rq bigint; rq_thr bigint; reasons jsonb; lag_v bigint[]; ans_v bigint[];
  h_both bigint; h_ed bigint; h_pq bigint; h_none bigint; h_unchecked bigint;
BEGIN
  d_from := p_day::timestamp AT TIME ZONE 'UTC'; d_to := d_from + interval '1 day' - interval '1 microsecond';
  SELECT count(*), count(*) FILTER (WHERE x.outcome = 'accepted'), count(*) FILTER (WHERE x.outcome = 'refused'),
         coalesce(array_agg(greatest(0, floor(extract(epoch FROM (x.at - x.sent_at)) * 1000))::bigint) FILTER (WHERE x.outcome = 'accepted'), '{}'::bigint[]),
         coalesce(array_agg(x.answer_ms::bigint) FILTER (WHERE x.outcome = 'accepted' AND x.answer_ms IS NOT NULL), '{}'::bigint[]),
         count(*) FILTER (WHERE x.ed_ok IS TRUE AND x.pq_ok IS TRUE), count(*) FILTER (WHERE x.ed_ok IS TRUE AND x.pq_ok IS FALSE),
         count(*) FILTER (WHERE x.ed_ok IS FALSE AND x.pq_ok IS TRUE), count(*) FILTER (WHERE x.ed_ok IS FALSE AND x.pq_ok IS FALSE),
         count(*) FILTER (WHERE x.ed_ok IS NULL OR x.pq_ok IS NULL)
    INTO n_all, n_acc, n_ref, lag_v, ans_v, h_both, h_ed, h_pq, h_none, h_unchecked FROM desk.bridge_arrival_win(d_from, d_to, false) x;
  SELECT count(*), count(*) FILTER (WHERE r.thr) INTO rq, rq_thr
    FROM (SELECT x.request_id, bool_or(x.outcome = 'accepted') AS thr FROM desk.bridge_arrival_win(d_from, d_to, false) x WHERE x.request_id IS NOT NULL GROUP BY x.request_id) r;
  SELECT coalesce(jsonb_object_agg(g.why, g.c), '{}'::jsonb) INTO reasons
    FROM (SELECT x.why, count(*) AS c FROM desk.bridge_arrival_win(d_from, d_to, false) x WHERE x.outcome = 'refused' GROUP BY x.why) g;
  RETURN jsonb_build_object('arrived', n_all, 'accepted', n_acc, 'refused', n_ref, 'requests', rq, 'through', rq_thr, 'reasons', reasons,
    'hybrid', jsonb_build_object('both_ok', h_both, 'ed_only', h_ed, 'pq_only', h_pq, 'neither', h_none, 'unchecked', h_unchecked),
    'lag_sk', desk.bridge_rel_sk_make(lag_v), 'ans_sk', desk.bridge_rel_sk_make(ans_v));
END $f$;

-- one line into the frozen log (the trigger makes the hashes and checks the order)
CREATE OR REPLACE FUNCTION desk.bridge_rel_day_put(p_day date, p_v jsonb) RETURNS void LANGUAGE sql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  INSERT INTO desk.fadm_bridge_rel_day (the_day, arrived, accepted, refused, requests, through, reasons, hybrid, lag_sk, ans_sk, prev_hash, row_hash)
  VALUES (p_day, (p_v ->> 'arrived')::bigint, (p_v ->> 'accepted')::bigint, (p_v ->> 'refused')::bigint, (p_v ->> 'requests')::bigint, (p_v ->> 'through')::bigint,
          p_v -> 'reasons', p_v -> 'hybrid', p_v -> 'lag_sk', p_v -> 'ans_sk', decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'))
$f$;

-- freeze every completed day that is not frozen yet, oldest first, at most p_max days a call; zero days in between are data too; returns the number of days written
CREATE OR REPLACE FUNCTION desk.bridge_rel_freeze_due(p_actor uuid, p_max integer DEFAULT 7) RETURNS integer LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '8s' AS $f$
DECLARE last_day date; first_day date; cur_day date; written integer := 0; today date := (clock_timestamp() AT TIME ZONE 'UTC')::date;
BEGIN
  IF NOT pg_try_advisory_xact_lock(hashtextextended('desk.bridge_rel_freeze', 0)) THEN RETURN 0; END IF;          -- someone else is freezing: the days will be there on the next look
  SELECT max(d.the_day) INTO last_day FROM desk.fadm_bridge_rel_day d;
  IF last_day IS NULL THEN
    SELECT (min(a.at) AT TIME ZONE 'UTC')::date INTO first_day FROM desk.fadm_bridge_arrival a WHERE NOT a.is_test;
    IF first_day IS NULL THEN RETURN 0; END IF;
    cur_day := first_day;
  ELSE
    cur_day := last_day + 1;
  END IF;
  WHILE cur_day < today AND written < least(greatest(coalesce(p_max, 7), 1), 14) LOOP
    PERFORM desk.bridge_rel_day_put(cur_day, desk.bridge_rel_day_calc(cur_day));
    written := written + 1; cur_day := cur_day + 1;
  END LOOP;
  IF written > 0 AND p_actor IS NOT NULL THEN
    PERFORM desk.fadm_audit(p_actor, 'bridge.reliability_frozen', jsonb_build_object('days', written, 'last_day', (cur_day - 1)::text));
  END IF;
  RETURN written;
END $f$;

-- the chain recomputed from the first day: every hash, every link, the day order
CREATE OR REPLACE FUNCTION desk.fadm_bridge_rel_frozen_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE r record; prev bytea := decode(repeat('00', 32), 'hex'); prev_day date := NULL;
BEGIN
  FOR r IN SELECT * FROM desk.fadm_bridge_rel_day ORDER BY seq LOOP
    IF r.prev_hash <> prev OR (prev_day IS NOT NULL AND r.the_day <> prev_day + 1)
       OR r.row_hash <> desk.bridge_rel_day_hash(prev, r.the_day, r.arrived, r.accepted, r.refused, r.requests, r.through, r.reasons, r.hybrid, r.lag_sk, r.ans_sk) THEN RETURN false; END IF;
    prev := r.row_hash; prev_day := r.the_day;
  END LOOP;
  RETURN true;
END $f$;

-- the Merkle head of the frozen days and the state of the chain (U11-24)
CREATE OR REPLACE FUNCTION desk.bridge_rel_frozen_head() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE leaves bytea[]; cnt integer; first_day date; last_day date;
BEGIN
  SELECT coalesce(array_agg(d.row_hash ORDER BY d.seq), ARRAY[]::bytea[]), count(*), min(d.the_day), max(d.the_day) INTO leaves, cnt, first_day, last_day FROM desk.fadm_bridge_rel_day d;
  RETURN jsonb_build_object('days', cnt, 'first_day', first_day, 'last_day', last_day, 'head', encode(desk.bridge_rel_mth(leaves), 'hex'), 'chain_ok', desk.fadm_bridge_rel_frozen_verify(), 'rule', 'RFC 9162 section 2.1.1 on SHA-256, leaf = row_hash');
END $f$;

-- 2) THE SUMMARY OF ONE WINDOW (internal; counts, shares, percentiles; the raw rows of THIS window only) --------------------------------------------------------------------------------------------------
-- p_from and p_to are both inclusive (the window helper of AD71); the caller shifts the end of an earlier window by one microsecond so no line is counted twice
CREATE OR REPLACE FUNCTION desk.bridge_rel_sum(p_from timestamptz, p_to timestamptz, p_test boolean) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '8s' AS $f$
DECLARE
  n_all bigint; n_acc bigint; n_ref bigint; lag_v bigint[]; ans_v bigint[]; slow_n bigint;
  h_both bigint; h_ed bigint; h_pq bigint; h_none bigint; h_unchecked bigint; q_noans bigint; q_ahead bigint;
  rq bigint; rq_thr bigint; rq_retry bigint; att_avg numeric; att_max bigint;
  l50 integer; l95 integer; l99 integer; a50 integer; a95 integer; a99 integer;
  used numeric; lft numeric; wil numeric[]; ci jsonb; per jsonb := '{}'::jsonb; reasons jsonb; pr text;
  p_all bigint; p_acc bigint; p_ref bigint; p_lag bigint[]; p_l50 integer; p_l95 integer; checked bigint;
BEGIN
  -- ONE pass over the rows of the window for everything that is a count or a list
  SELECT count(*), count(*) FILTER (WHERE x.outcome = 'accepted'), count(*) FILTER (WHERE x.outcome = 'refused'),
         coalesce(array_agg(greatest(0, floor(extract(epoch FROM (x.at - x.sent_at)) * 1000))::bigint) FILTER (WHERE x.outcome = 'accepted'), '{}'::bigint[]),
         coalesce(array_agg(x.answer_ms::bigint) FILTER (WHERE x.outcome = 'accepted' AND x.answer_ms IS NOT NULL), '{}'::bigint[]),
         count(*) FILTER (WHERE x.outcome = 'accepted' AND x.at - x.sent_at > interval '5 seconds'),
         count(*) FILTER (WHERE x.ed_ok IS TRUE AND x.pq_ok IS TRUE), count(*) FILTER (WHERE x.ed_ok IS TRUE AND x.pq_ok IS FALSE),
         count(*) FILTER (WHERE x.ed_ok IS FALSE AND x.pq_ok IS TRUE), count(*) FILTER (WHERE x.ed_ok IS FALSE AND x.pq_ok IS FALSE),
         count(*) FILTER (WHERE x.ed_ok IS NULL OR x.pq_ok IS NULL),
         count(*) FILTER (WHERE x.outcome = 'accepted' AND x.answer_ms IS NULL), count(*) FILTER (WHERE x.sent_at > x.at)
    INTO n_all, n_acc, n_ref, lag_v, ans_v, slow_n, h_both, h_ed, h_pq, h_none, h_unchecked, q_noans, q_ahead FROM desk.bridge_arrival_win(p_from, p_to, p_test) x;
  l50 := desk.bridge_rel_q(lag_v, 0.5, desk.bridge_rel_min('p50')); l95 := desk.bridge_rel_q(lag_v, 0.95, desk.bridge_rel_min('p95')); l99 := desk.bridge_rel_q(lag_v, 0.99, desk.bridge_rel_min('p99'));
  a50 := desk.bridge_rel_q(ans_v, 0.5, desk.bridge_rel_min('p50')); a95 := desk.bridge_rel_q(ans_v, 0.95, desk.bridge_rel_min('p95')); a99 := desk.bridge_rel_q(ans_v, 0.99, desk.bridge_rel_min('p99'));
  used := desk.bridge_rel_used(n_ref, n_all); lft := desk.bridge_rel_left(n_ref, n_all);
  -- the Wilson interval of the refusal rate: shown only when the share itself is shown
  wil := desk.bridge_rel_wilson(n_ref, n_all);
  ci := CASE WHEN wil IS NOT NULL AND n_all >= desk.bridge_rel_min('share') THEN jsonb_build_object('low', wil[1], 'high', wil[2], 'level', 95) END;
  -- REQUESTS THAT GOT THROUGH (U11-14): one request number = one request, however many times it arrived; a request refused three times and then accepted is ONE that got through
  SELECT count(*), count(*) FILTER (WHERE r.thr), count(*) FILTER (WHERE r.cnt > 1), max(r.cnt), avg(r.cnt)
    INTO rq, rq_thr, rq_retry, att_max, att_avg
    FROM (SELECT x.request_id, count(*) AS cnt, bool_or(x.outcome = 'accepted') AS thr FROM desk.bridge_arrival_win(p_from, p_to, p_test) x WHERE x.request_id IS NOT NULL GROUP BY x.request_id) r;
  -- PER PURPOSE (U11-15): one global number never hides a slow door
  FOREACH pr IN ARRAY ARRAY['glance', 'escalate'] LOOP
    SELECT count(*), count(*) FILTER (WHERE x.outcome = 'accepted'), count(*) FILTER (WHERE x.outcome = 'refused'),
           coalesce(array_agg(greatest(0, floor(extract(epoch FROM (x.at - x.sent_at)) * 1000))::bigint) FILTER (WHERE x.outcome = 'accepted'), '{}'::bigint[])
      INTO p_all, p_acc, p_ref, p_lag FROM desk.bridge_arrival_win(p_from, p_to, p_test) x WHERE x.purpose = pr;
    p_l50 := desk.bridge_rel_q(p_lag, 0.5, desk.bridge_rel_min('p50')); p_l95 := desk.bridge_rel_q(p_lag, 0.95, desk.bridge_rel_min('p95'));
    per := per || jsonb_build_object(pr, jsonb_build_object('arrived', p_all, 'accepted', p_acc, 'refused', p_ref,
      'success_pct', desk.bridge_rel_share(p_acc, p_all), 'refused_pct', desk.bridge_rel_share(p_ref, p_all),
      'lag_p50_ms', p_l50, 'lag_p95_ms', p_l95, 'answers', p_acc,
      'attempts_avg', CASE WHEN pr = 'escalate' AND rq >= desk.bridge_rel_min('share') THEN round(att_avg, 2) END, 'attempts_max', CASE WHEN pr = 'escalate' THEN att_max END));
  END LOOP;
  -- the refusal reasons in the closed words, with count and share of the refused
  SELECT coalesce(jsonb_agg(jsonb_build_object('why', r.why, 'n', r.cnt, 'share_pct', desk.bridge_rel_share(r.cnt, n_ref)) ORDER BY r.cnt DESC, r.why), '[]'::jsonb) INTO reasons
    FROM (SELECT x.why, count(*) AS cnt FROM desk.bridge_arrival_win(p_from, p_to, p_test) x WHERE x.outcome = 'refused' GROUP BY x.why) r;
  checked := n_all - h_unchecked;
  RETURN jsonb_build_object(
    'success', jsonb_build_object('arrived', n_all, 'accepted', n_acc, 'refused', n_ref,
      'success_pct', desk.bridge_rel_share(n_acc, n_all), 'refused_pct', desk.bridge_rel_share(n_ref, n_all), 'refused_ci', ci, 'limit_verdict', desk.bridge_rel_verdict(n_ref, n_all),
      'limit_pct', 5, 'limit_used', used, 'budget_left_pct', lft, 'band', desk.bridge_rel_band(lft),
      'requests', jsonb_build_object('total', rq, 'through', rq_thr, 'never_through', rq - rq_thr, 'through_pct', desk.bridge_rel_share(rq_thr, rq))),
    'latency', jsonb_build_object(
      'lag', jsonb_build_object('n', n_acc, 'p50_ms', l50, 'p95_ms', l95, 'p99_ms', l99),
      'answer', jsonb_build_object('n', cardinality(ans_v), 'p50_ms', a50, 'p95_ms', a95, 'p99_ms', a99),
      'tail_ratio', desk.bridge_rel_tail(l50, l99), 'slow_ms', 5000, 'slow_n', slow_n, 'slow_pct', desk.bridge_rel_share(slow_n, n_acc)),
    'attempts', jsonb_build_object('requests', rq, 'avg', CASE WHEN rq >= desk.bridge_rel_min('share') THEN round(att_avg, 2) END, 'max', att_max,
      'retried', rq_retry, 'retried_pct', desk.bridge_rel_share(rq_retry, rq)),
    'hybrid', jsonb_build_object('alg', 'id-MLDSA65-Ed25519-SHA512', 'checked', checked, 'both_ok', h_both, 'ed_only', h_ed, 'pq_only', h_pq, 'neither', h_none, 'unchecked', h_unchecked,
      'half_failure_n', h_ed + h_pq, 'half_failure_pct', desk.bridge_rel_share(h_ed + h_pq, checked),
      'state', CASE WHEN h_ed + h_pq > 0 THEN 'one_half_failing' WHEN checked >= desk.bridge_rel_min('share') THEN 'clean' ELSE 'too_few' END),
    'quality', jsonb_build_object('accepted_without_answer_time', q_noans, 'clock_ahead', q_ahead, 'clean', q_noans = 0 AND q_ahead = 0),
    'per_purpose', per, 'reasons', reasons);
END $f$;

-- 3) THE WHOLE ANSWER FOR ONE WINDOW AT ONE MOMENT (internal): the summary, the history per bucket with its unusual points, the oldest waiting request, the window before ----------------------------------------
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
         array_agg(desk.bridge_rel_share(coalesce(c.ref, 0), coalesce(c.cnt, 0)) ORDER BY g.i),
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

-- 4) THE ONE READ DOOR OF THE TAB ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_reliability(p_actor uuid, p_window text DEFAULT '24h', p_test boolean DEFAULT false, p_as_of timestamptz DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '8s' SET lock_timeout = '2s' AS $f$
DECLARE t timestamptz; r jsonb; slot integer := NULL; i integer; fz_ok boolean := true;
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  IF p_test IS NULL OR p_window IS NULL OR p_window NOT IN ('24h', '30d', '90d') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF p_as_of IS NOT NULL AND (p_as_of > clock_timestamp() OR p_as_of < clock_timestamp() - interval '90 days') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  -- THE BULKHEAD (U11-25): one call in flight per member and at most 4 at once overall, so one stuck tab or a crowd can never pile heavy reads on the database; the locks end with the call
  IF NOT pg_try_advisory_xact_lock(hashtextextended('bridge.reliability.run.' || p_actor::text, 0)) THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  FOR i IN 0..3 LOOP
    IF pg_try_advisory_xact_lock(hashtextextended('bridge.reliability.slot.' || i::text, 0)) THEN slot := i; EXIT; END IF;
  END LOOP;
  IF slot IS NULL THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  t := coalesce(p_as_of, clock_timestamp());
  -- one audit line per member per 10 minutes (the advisory lock makes two tabs write once): the window word and the as-of flag, nothing else
  PERFORM pg_advisory_xact_lock(hashtextextended('bridge.reliability_view.' || p_actor::text, 0));
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.reliability_view' AND actor = p_actor AND ts > clock_timestamp() - interval '10 minutes') THEN
    PERFORM desk.fadm_audit(p_actor, 'bridge.reliability_view', jsonb_build_object('window', p_window, 'as_of', p_as_of IS NOT NULL));
  END IF;
  -- the completed days freeze lazily, by the first look after midnight UTC; a failure here never blocks the answer (the state says so)
  BEGIN
    PERFORM desk.bridge_rel_freeze_due(p_actor, 7);
  EXCEPTION WHEN OTHERS THEN fz_ok := false;
  END;
  r := desk.bridge_rel_calc(t, p_window, p_test);
  RETURN r || jsonb_build_object('v', 1, 'now', desk.bridge_ms(clock_timestamp()), 'as_of', CASE WHEN p_as_of IS NOT NULL THEN desk.bridge_ms(p_as_of) END, 'test', p_test,
    'frozen', desk.bridge_rel_frozen_head() || jsonb_build_object('freezing_ok', fz_ok));
END $f$;

-- 5) THE SELF-CHECK (installer only, U11-11 and U11-26): every window recomputed a second and a third time by other methods -------------------------------------------------------------------------------------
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
      INTO d_all, d_acc, d_ref, d_lag, d_ans FROM desk.fadm_bridge_arrival a WHERE a.at >= t - span AND a.at <= t AND NOT a.is_test;
    IF bad IS NULL AND ((r -> 'success' ->> 'arrived')::bigint <> d_all OR (r -> 'success' ->> 'accepted')::bigint <> d_acc OR (r -> 'success' ->> 'refused')::bigint <> d_ref) THEN bad := w || ': the counts differ from a direct count of the table'; END IF;
    SELECT coalesce(sum((h ->> 'arrived')::bigint), 0), coalesce(sum((h ->> 'refused')::bigint), 0) INTO h_arr, h_ref FROM jsonb_array_elements(r -> 'history') h;
    IF bad IS NULL AND (h_arr <> d_all OR h_ref <> d_ref) THEN bad := w || ': the history does not add up to the totals'; END IF;
    IF bad IS NULL AND jsonb_array_length(r -> 'history') <> (r -> 'window' ->> 'buckets')::int THEN bad := w || ': the history has the wrong number of buckets'; END IF;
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
        FROM desk.fadm_bridge_arrival a WHERE a.at >= day_from AND a.at <= day_to AND NOT a.is_test;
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
  RETURN jsonb_build_object('ok', bad IS NULL, 'windows', windows, 'frozen_days', fz, 'first_difference', bad);
END $f$;

-- 6) GRANTS: the app role gets the ONE door, nothing else; the frozen table has no right for anyone but its owner ------------------------------------------------------------------------------------------------
REVOKE ALL ON FUNCTION desk.bridge_rel_min(text), desk.bridge_rel_share(bigint, bigint, integer), desk.bridge_rel_q(bigint[], double precision, integer), desk.bridge_rel_q_hand(bigint[], double precision),
  desk.bridge_rel_item(bigint[], double precision), desk.bridge_rel_tail(integer, integer), desk.bridge_rel_used(bigint, bigint), desk.bridge_rel_left(bigint, bigint), desk.bridge_rel_band(numeric),
  desk.bridge_rel_wilson(bigint, bigint, double precision), desk.bridge_rel_verdict(bigint, bigint), desk.bridge_rel_unusual(numeric[]),
  desk.bridge_rel_sk_make(bigint[]), desk.bridge_rel_sk_merge(jsonb, jsonb), desk.bridge_rel_sk_q(jsonb, double precision),
  desk.bridge_rel_mth(bytea[]), desk.bridge_rel_path(bytea[], integer), desk.bridge_rel_verify_path(bytea, integer, integer, bytea[], bytea),
  desk.bridge_rel_day_hash(bytea, date, bigint, bigint, bigint, bigint, bigint, jsonb, jsonb, jsonb, jsonb), desk.bridge_rel_day_chain(), desk.bridge_rel_day_calc(date), desk.bridge_rel_day_put(date, jsonb),
  desk.bridge_rel_freeze_due(uuid, integer), desk.fadm_bridge_rel_frozen_verify(), desk.bridge_rel_frozen_head(),
  desk.bridge_rel_sum(timestamptz, timestamptz, boolean), desk.bridge_rel_calc(timestamptz, text, boolean),
  desk.fadm_bridge_reliability(uuid, text, boolean, timestamptz), desk.fadm_bridge_reliability_check() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  REVOKE ALL ON desk.fadm_bridge_rel_day FROM desk_app;
  GRANT EXECUTE ON FUNCTION desk.fadm_bridge_reliability(uuid, text, boolean, timestamptz) TO desk_app;
END IF; END $g$;

-- SELFTEST (rolled back; P0BF9 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad76_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD76 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o2 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); k text := 'bridge-key-76'; gk text := 'glance-key-76'; co text := 'TEST-76-' || substr(sfx, 1, 6);
  t0 timestamptz; t1 timestamptz; i integer; s jsonb; v jsonb; r jsonb; base jsonb; q text; ok boolean; ctr integer; w numeric[]; vals bigint[]; half_a bigint[]; half_b bigint[]; fl boolean[];
  leaves bytea[]; head bytea; hand bytea; pth bytea[]; today date := (clock_timestamp() AT TIME ZONE 'UTC')::date; fz0 integer; zero32 bytea := decode(repeat('00', 32), 'hex'); cal jsonb; cal0 jsonb; ex bigint; sv integer; qq double precision;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a76-' || sfx || '@selftest.invalid', 'AD76 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  -- the pure helpers, exact numbers --------------------------------------------------------------------------------------------------------------------------------------------------------------
  PERFORM pg_temp.ad76_ok(desk.bridge_rel_min('share') = 3 AND desk.bridge_rel_min('p50') = 3 AND desk.bridge_rel_min('p95') = 20 AND desk.bridge_rel_min('p99') = 100 AND desk.bridge_rel_min('bogus') IS NULL, 'the minimums are 3, 3, 20 and 100');
  PERFORM pg_temp.ad76_ok(desk.bridge_rel_share(1, 10) = 10.0 AND desk.bridge_rel_share(1, 2) IS NULL AND desk.bridge_rel_share(0, 5) = 0.0 AND desk.bridge_rel_share(0, 0) IS NULL AND desk.bridge_rel_share(5, 20, 20) = 25.0 AND desk.bridge_rel_share(5, 19, 20) IS NULL, 'a share needs its minimum and zero is data');
  PERFORM pg_temp.ad76_ok(desk.bridge_rel_q(ARRAY(SELECT generate_series(1, 100))::bigint[], 0.99, 100) = 99 AND desk.bridge_rel_q(ARRAY(SELECT generate_series(1, 99))::bigint[], 0.99, 100) IS NULL
    AND desk.bridge_rel_q(ARRAY(SELECT generate_series(1, 20))::bigint[], 0.95, 20) = 19 AND desk.bridge_rel_q(ARRAY(SELECT generate_series(1, 19))::bigint[], 0.95, 20) IS NULL AND desk.bridge_rel_q('{}'::bigint[], 0.5, 3) IS NULL AND desk.bridge_rel_q(NULL, 0.5, 3) IS NULL, 'a percentile needs its minimum (p99 of 99 lines is NULL, of 100 lines is shown)');
  PERFORM pg_temp.ad76_ok(desk.bridge_rel_q('{5,1,9}'::bigint[], 0.5, 3) = 5 AND desk.bridge_rel_q_hand('{5,1,9}'::bigint[], 0.5) = 5 AND desk.bridge_rel_q_hand(ARRAY(SELECT generate_series(1, 100))::bigint[], 0.99) = 99 AND desk.bridge_rel_q_hand('{}'::bigint[], 0.5) IS NULL
    AND desk.bridge_rel_item('{50,10,30,20,40}'::bigint[], 0.5) = 30 AND desk.bridge_rel_item('{50,10,30,20,40}'::bigint[], 1.0) = 50 AND desk.bridge_rel_item('{}'::bigint[], 0.5) IS NULL, 'the hand-worked percentile agrees with percentile_cont and the rank item is the sorted value');
  PERFORM pg_temp.ad76_ok(desk.bridge_rel_tail(100, 450) = 4.5 AND desk.bridge_rel_tail(NULL, 450) IS NULL AND desk.bridge_rel_tail(100, NULL) IS NULL AND desk.bridge_rel_tail(0, 450) IS NULL, 'the tail ratio is shown only when p50 and p99 are both shown');
  PERFORM pg_temp.ad76_ok(desk.bridge_rel_used(1, 100) = 0.20 AND desk.bridge_rel_used(5, 100) = 1.00 AND desk.bridge_rel_used(6, 35) = 3.43 AND desk.bridge_rel_used(1, 2) IS NULL AND desk.bridge_rel_used(0, 10) = 0.00, 'limit used is the refusal rate over the 5 percent limit');
  PERFORM pg_temp.ad76_ok(desk.bridge_rel_left(1, 100) = 80.0 AND desk.bridge_rel_left(5, 100) = 0.0 AND desk.bridge_rel_left(6, 35) = -242.9 AND desk.bridge_rel_left(1, 2) IS NULL, 'budget left is 100 minus the limit used, negative past the limit');
  PERFORM pg_temp.ad76_ok(desk.bridge_rel_band(80) = 'comfortable' AND desk.bridge_rel_band(50.1) = 'comfortable' AND desk.bridge_rel_band(50) = 'tight' AND desk.bridge_rel_band(10) = 'tight' AND desk.bridge_rel_band(9.9) = 'low' AND desk.bridge_rel_band(0) = 'low' AND desk.bridge_rel_band(-0.1) = 'over' AND desk.bridge_rel_band(NULL) IS NULL, 'the budget words are comfortable, tight, low and over');
  -- the Wilson interval and its verdict (U11-18) --------------------------------------------------------------------------------------------------------------------------------------------------------
  w := desk.bridge_rel_wilson(1, 10);
  PERFORM pg_temp.ad76_ok(w[1] = 1.8 AND w[2] = 40.4, 'Wilson 1 of 10 is 1.8 to 40.4 percent (one failure of ten is not a loud number)');
  w := desk.bridge_rel_wilson(0, 10);
  PERFORM pg_temp.ad76_ok(w[1] = 0.0 AND w[2] = 27.8, 'Wilson 0 of 10 is 0 to 27.8 percent');
  w := desk.bridge_rel_wilson(50, 100);
  PERFORM pg_temp.ad76_ok(w[1] = 40.4 AND w[2] = 59.6, 'Wilson 50 of 100 is 40.4 to 59.6 percent');
  PERFORM pg_temp.ad76_ok(desk.bridge_rel_wilson(1, 0) IS NULL AND desk.bridge_rel_wilson(5, 3) IS NULL AND desk.bridge_rel_wilson(-1, 3) IS NULL AND desk.bridge_rel_wilson(NULL, 3) IS NULL, 'an impossible share has no interval');
  PERFORM pg_temp.ad76_ok(desk.bridge_rel_verdict(6, 35) = 'over' AND desk.bridge_rel_verdict(1, 10) = 'unclear' AND desk.bridge_rel_verdict(0, 100) = 'under' AND desk.bridge_rel_verdict(1, 2) IS NULL AND desk.bridge_rel_verdict(0, 3) = 'unclear', 'the verdict over, unclear, under and Too few to show');
  -- unusual points (U11-21) -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
  fl := desk.bridge_rel_unusual(ARRAY[10, 11, 9, 10, 12, 10, 11, 50]::numeric[]);
  PERFORM pg_temp.ad76_ok(fl = ARRAY[false, false, false, false, false, false, false, true], 'a spike of 50 among values near 10 is unusual and nothing else is');
  fl := desk.bridge_rel_unusual(ARRAY[5, 5, 5, 5, 5, 5, 5, 6]::numeric[]);
  PERFORM pg_temp.ad76_ok(fl = ARRAY[false, false, false, false, false, false, false, true], 'when MAD is 0 the mean absolute deviation takes over');
  fl := desk.bridge_rel_unusual(ARRAY[5, 5, 5, 5, 5, 5, 5, 5]::numeric[]);
  PERFORM pg_temp.ad76_ok(NOT (true = ANY (fl)), 'a flat line has no unusual point');
  fl := desk.bridge_rel_unusual(ARRAY[10, 11, 9, 10, 1, 10, 11, 12]::numeric[]);
  PERFORM pg_temp.ad76_ok(NOT (true = ANY (fl)), 'a better value is never an alarm');
  fl := desk.bridge_rel_unusual(ARRAY[10, 11, 9, 100, 12, 10]::numeric[]);
  PERFORM pg_temp.ad76_ok(NOT (true = ANY (fl)) AND cardinality(fl) = 6, 'under 7 points nothing is flagged');
  fl := desk.bridge_rel_unusual(ARRAY[10, NULL, 11, 9, NULL, 10, 12, 10, 11, 90]::numeric[]);
  PERFORM pg_temp.ad76_ok(fl[10] AND NOT fl[2] AND NOT fl[5] AND cardinality(fl) = 10, 'NULL points stay unflagged and the spike is found');
  -- the DDSketch (U11-22) -------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  vals := ARRAY(SELECT ((g * 37) % 5000) + 1 FROM generate_series(1, 2000) g);
  s := desk.bridge_rel_sk_make(vals);
  PERFORM pg_temp.ad76_ok((s ->> 'n')::int = 2000 AND (s ->> 'z')::int = 0 AND (s ->> 'a')::numeric = 0.01, 'the sketch counts its values');
  FOREACH qq IN ARRAY ARRAY[0.1::double precision, 0.5::double precision, 0.95::double precision, 0.99::double precision] LOOP
    ex := desk.bridge_rel_item(vals, qq); sv := desk.bridge_rel_sk_q(s, qq);
    PERFORM pg_temp.ad76_ok(sv IS NOT NULL AND abs(sv - ex) <= 0.012 * ex + 1, 'the sketch answers within 1 percent at q ' || qq::text || ': ' || coalesce(sv::text, 'null') || ' against ' || ex::text);
  END LOOP;
  half_a := vals[1:1200]; half_b := vals[1201:2000];
  PERFORM pg_temp.ad76_ok(desk.bridge_rel_sk_merge(desk.bridge_rel_sk_make(half_a), desk.bridge_rel_sk_make(half_b)) = s AND desk.bridge_rel_sk_merge(NULL, s) = s AND desk.bridge_rel_sk_merge(s, NULL) = s AND desk.bridge_rel_sk_merge(NULL, NULL) IS NULL,
    'two sketches merged are the sketch of the lists joined');
  s := desk.bridge_rel_sk_make(ARRAY[0, 0, 0, 100, 200]::bigint[]);
  PERFORM pg_temp.ad76_ok((s ->> 'z')::int = 3 AND desk.bridge_rel_sk_q(s, 0.2) = 0 AND desk.bridge_rel_sk_q(s, 1.0) BETWEEN 197 AND 203 AND desk.bridge_rel_sk_q(desk.bridge_rel_sk_make('{}'::bigint[]), 0.5) IS NULL AND desk.bridge_rel_sk_q(NULL, 0.5) IS NULL, 'zero values keep their own count and an empty sketch has no quantile');
  -- the Merkle tree of RFC 9162 (U11-24): the head of three leaves worked out by hand, then every inclusion proof ---------------------------------------------------------------------------------------
  leaves := ARRAY[sha256('d0'::bytea), sha256('d1'::bytea), sha256('d2'::bytea)];
  hand := sha256('\x01'::bytea || sha256('\x01'::bytea || sha256('\x00'::bytea || leaves[1]) || sha256('\x00'::bytea || leaves[2])) || sha256('\x00'::bytea || leaves[3]));
  head := desk.bridge_rel_mth(leaves);
  PERFORM pg_temp.ad76_ok(head = hand AND desk.bridge_rel_mth(ARRAY[]::bytea[]) = sha256(''::bytea) AND desk.bridge_rel_mth(ARRAY[leaves[1]]) = sha256('\x00'::bytea || leaves[1]), 'the tree head of 0, 1 and 3 leaves follows RFC 9162 worked out by hand');
  FOR i IN 0..2 LOOP
    pth := desk.bridge_rel_path(leaves, i);
    PERFORM pg_temp.ad76_ok(desk.bridge_rel_verify_path(leaves[i + 1], i, 3, pth, head), 'the inclusion proof of leaf ' || i::text || ' verifies');
    PERFORM pg_temp.ad76_ok(NOT desk.bridge_rel_verify_path(sha256('other'::bytea), i, 3, pth, head) AND NOT desk.bridge_rel_verify_path(leaves[i + 1], (i + 1) % 3, 3, pth, head), 'a wrong leaf or a wrong index does not verify');
  END LOOP;
  leaves := ARRAY(SELECT sha256(convert_to('leaf' || g, 'UTF8')) FROM generate_series(1, 13) g);
  head := desk.bridge_rel_mth(leaves); ok := true;
  FOR i IN 0..12 LOOP ok := ok AND desk.bridge_rel_verify_path(leaves[i + 1], i, 13, desk.bridge_rel_path(leaves, i), head); END LOOP;
  PERFORM pg_temp.ad76_ok(ok AND desk.bridge_rel_path(leaves, 13) IS NULL AND desk.bridge_rel_path(leaves, -1) IS NULL AND NOT desk.bridge_rel_verify_path(leaves[1], 0, 13, desk.bridge_rel_path(leaves, 0), sha256('x'::bytea)), 'all 13 inclusion proofs of a 13 leaf tree verify, a wrong head does not');
  -- strangers and bad input -------------------------------------------------------------------------------------------------------------------------------------------------------------------
  PERFORM pg_temp.ad76_ok(desk.fadm_bridge_reliability(gen_random_uuid()) ->> 'why' = 'not_staff', 'a stranger gets nothing');
  PERFORM pg_temp.ad76_ok(desk.fadm_bridge_reliability(o2, '7d') ->> 'why' = 'bad_input' AND desk.fadm_bridge_reliability(o2, NULL) ->> 'why' = 'bad_input' AND desk.fadm_bridge_reliability(o2, '24h', NULL) ->> 'why' = 'bad_input'
    AND desk.fadm_bridge_reliability(o2, '24h', false, clock_timestamp() + interval '1 hour') ->> 'why' = 'bad_input' AND desk.fadm_bridge_reliability(o2, '24h', false, clock_timestamp() - interval '91 days') ->> 'why' = 'bad_input', 'an unknown window, a missing flag, the future and more than 90 days back are refused');
  -- real lines through the real writer (all inside this rolled back test) ---------------------------------------------------------------------------------------------------------------------
  base := desk.bridge_rel_sum(clock_timestamp() - interval '2 hours', clock_timestamp(), true);
  t0 := clock_timestamp();
  -- request 1: refused three times (stale) and then through; requests 2 to 25: through at once; the 25th arrives 6 seconds late (a slow one)
  FOR i IN 1..3 LOOP PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('s' || i || sfx, 'UTF8')), 'escalate', k, 'refused', 'stale', 'rq76-01-' || sfx, co, clock_timestamp() - interval '71 seconds', 1, NULL, NULL, NULL); END LOOP;
  FOR i IN 1..25 LOOP
    INSERT INTO desk.fadm_bridge_crossing (purpose, key_id, nonce_hash, prev_hash, row_hash) VALUES ('escalate', k, sha256(convert_to('a' || i || sfx, 'UTF8')), zero32, zero32);
    s := desk.fadm_bridge_arrival_note(sha256(convert_to('a' || i || sfx, 'UTF8')), 'escalate', k, 'accepted', 'ok', 'rq76-' || lpad(i::text, 2, '0') || '-' || sfx, co,
      clock_timestamp() - CASE WHEN i = 25 THEN interval '6 seconds' ELSE (i * 40) * interval '1 millisecond' END, i * 10, true, true, 'ANEXO-M-ESC-0076' || lpad(i::text, 2, '0'));
    PERFORM pg_temp.ad76_ok(s ->> 'why' = 'ok', 'an accepted arrival is written');
  END LOOP;
  -- request 26: refused twice for an unknown key and never through
  FOR i IN 1..2 LOOP PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('k' || i || sfx, 'UTF8')), 'escalate', k, 'refused', 'key', 'rq76-26-' || sfx, co, clock_timestamp(), 1, NULL, NULL, NULL); END LOOP;
  -- glance: four accepted (answer 5, 6, 7, 8 ms) and one refused (second signature half wrong); a glance carries no request number and no company
  FOR i IN 1..4 LOOP
    INSERT INTO desk.fadm_bridge_crossing (purpose, key_id, nonce_hash, prev_hash, row_hash) VALUES ('glance', gk, sha256(convert_to('g' || i || sfx, 'UTF8')), zero32, zero32);
    PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('g' || i || sfx, 'UTF8')), 'glance', gk, 'accepted', 'ok', NULL, NULL, clock_timestamp() - interval '30 milliseconds', 4 + i, true, true, NULL);
  END LOOP;
  PERFORM desk.fadm_bridge_arrival_note(sha256(convert_to('gx' || sfx, 'UTF8')), 'glance', gk, 'refused', 'sig', NULL, NULL, clock_timestamp(), 1, true, false, NULL);
  t1 := clock_timestamp();
  -- the summary of exactly these lines (35 arrivals, 29 accepted, 6 refused) -------------------------------------------------------------------------------------------------------------
  s := desk.bridge_rel_sum(t0, t1, true);
  PERFORM pg_temp.ad76_ok((s -> 'success' ->> 'arrived')::int = 35 AND (s -> 'success' ->> 'accepted')::int = 29 AND (s -> 'success' ->> 'refused')::int = 6, 'the counts of the 35 lines');
  PERFORM pg_temp.ad76_ok((s -> 'success' ->> 'success_pct')::numeric = 82.9 AND (s -> 'success' ->> 'refused_pct')::numeric = 17.1 AND (s -> 'success' ->> 'limit_pct')::int = 5, 'the success and refusal share');
  PERFORM pg_temp.ad76_ok((s -> 'success' ->> 'limit_used')::numeric = 3.43 AND (s -> 'success' ->> 'budget_left_pct')::numeric = -242.9 AND s -> 'success' ->> 'band' = 'over', 'limit used, budget left and the word over');
  PERFORM pg_temp.ad76_ok((s -> 'success' -> 'refused_ci' ->> 'low')::numeric > 5 AND (s -> 'success' -> 'refused_ci' ->> 'low')::numeric < 17.1 AND (s -> 'success' -> 'refused_ci' ->> 'high')::numeric > 17.1 AND (s -> 'success' -> 'refused_ci' ->> 'level')::int = 95
    AND s -> 'success' ->> 'limit_verdict' = 'over', 'the interval holds the rate and its low end is above the limit, so the verdict is over');
  PERFORM pg_temp.ad76_ok((s -> 'success' -> 'requests' ->> 'total')::int = 26 AND (s -> 'success' -> 'requests' ->> 'through')::int = 25 AND (s -> 'success' -> 'requests' ->> 'never_through')::int = 1 AND (s -> 'success' -> 'requests' ->> 'through_pct')::numeric = 96.2,
    'a request refused three times and then accepted is ONE that got through: 25 of 26 requests, not 25 of 35 arrivals');
  PERFORM pg_temp.ad76_ok((s -> 'attempts' ->> 'requests')::int = 26 AND (s -> 'attempts' ->> 'avg')::numeric = 1.15 AND (s -> 'attempts' ->> 'max')::int = 4 AND (s -> 'attempts' ->> 'retried')::int = 2 AND (s -> 'attempts' ->> 'retried_pct')::numeric = 7.7, 'attempts per request: average 1.15, most 4, two retried');
  PERFORM pg_temp.ad76_ok((s -> 'latency' -> 'answer' ->> 'n')::int = 29 AND (s -> 'latency' -> 'answer' ->> 'p50_ms')::int = 110 AND (s -> 'latency' -> 'answer' ->> 'p95_ms')::int = 236 AND (s -> 'latency' -> 'answer') -> 'p99_ms' = 'null'::jsonb,
    'the answer time p50 and p95 are exact over the raw rows and p99 says Too few to show with 29 lines');
  PERFORM pg_temp.ad76_ok((s -> 'latency' -> 'lag' ->> 'n')::int = 29 AND (s -> 'latency' -> 'lag' ->> 'p50_ms')::int BETWEEN 50 AND 2000 AND (s -> 'latency' -> 'lag' ->> 'p95_ms')::int >= (s -> 'latency' -> 'lag' ->> 'p50_ms')::int AND (s -> 'latency' -> 'lag') -> 'p99_ms' = 'null'::jsonb AND s -> 'latency' -> 'tail_ratio' = 'null'::jsonb,
    'the signed-to-arrived age has p50 and p95, no p99 and so no tail ratio');
  PERFORM pg_temp.ad76_ok((s -> 'latency' ->> 'slow_n')::int = 1 AND (s -> 'latency' ->> 'slow_pct')::numeric = 3.4 AND (s -> 'latency' ->> 'slow_ms')::int = 5000, 'one late arrival of 29 is the slow share 3.4');
  PERFORM pg_temp.ad76_ok((s -> 'per_purpose' -> 'glance' ->> 'arrived')::int = 5 AND (s -> 'per_purpose' -> 'glance' ->> 'accepted')::int = 4 AND (s -> 'per_purpose' -> 'glance' ->> 'refused')::int = 1 AND (s -> 'per_purpose' -> 'glance') -> 'attempts_avg' = 'null'::jsonb
    AND (s -> 'per_purpose' -> 'escalate' ->> 'arrived')::int = 30 AND (s -> 'per_purpose' -> 'escalate' ->> 'accepted')::int = 25 AND (s -> 'per_purpose' -> 'escalate' ->> 'refused')::int = 5 AND (s -> 'per_purpose' -> 'escalate' ->> 'attempts_avg')::numeric = 1.15 AND (s -> 'per_purpose' -> 'escalate' ->> 'attempts_max')::int = 4,
    'the same numbers per purpose, the two add up to the whole');
  PERFORM pg_temp.ad76_ok(jsonb_array_length(s -> 'reasons') = 3 AND s -> 'reasons' -> 0 ->> 'why' = 'stale' AND (s -> 'reasons' -> 0 ->> 'n')::int = 3 AND (s -> 'reasons' -> 0 ->> 'share_pct')::numeric = 50.0
    AND s -> 'reasons' -> 1 ->> 'why' = 'key' AND (s -> 'reasons' -> 1 ->> 'share_pct')::numeric = 33.3 AND s -> 'reasons' -> 2 ->> 'why' = 'sig' AND (s -> 'reasons' -> 2 ->> 'share_pct')::numeric = 16.7, 'the reasons in closed words with count and share');
  -- RULE 52 hybrid halves (U11-19): 29 with both signatures right, 1 with only Ed25519 right, 5 not checked
  PERFORM pg_temp.ad76_ok((s -> 'hybrid' ->> 'both_ok')::int = 29 AND (s -> 'hybrid' ->> 'ed_only')::int = 1 AND (s -> 'hybrid' ->> 'pq_only')::int = 0 AND (s -> 'hybrid' ->> 'neither')::int = 0 AND (s -> 'hybrid' ->> 'unchecked')::int = 5 AND (s -> 'hybrid' ->> 'checked')::int = 30
    AND (s -> 'hybrid' ->> 'half_failure_n')::int = 1 AND (s -> 'hybrid' ->> 'half_failure_pct')::numeric = 3.3 AND s -> 'hybrid' ->> 'state' = 'one_half_failing' AND s -> 'hybrid' ->> 'alg' = 'id-MLDSA65-Ed25519-SHA512',
    'one half failing is called out: 29 both right, 1 only Ed25519 right, 5 not checked');
  PERFORM pg_temp.ad76_ok(desk.bridge_rel_sum(t0, t0, true) -> 'hybrid' ->> 'state' = 'too_few', 'an empty window says too few for the hybrid halves');
  -- data quality (U11-20)
  PERFORM pg_temp.ad76_ok((s -> 'quality' ->> 'accepted_without_answer_time')::int = 0 AND (s -> 'quality' ->> 'clock_ahead')::int = 0 AND (s -> 'quality' ->> 'clean')::boolean, 'no accepted line without an answer time and no clock ahead');
  -- TEST- traffic is left out by default: only the five glance lines carry no company
  s := desk.bridge_rel_sum(t0, t1, false);
  PERFORM pg_temp.ad76_ok((s -> 'success' ->> 'arrived')::int = 5 AND (s -> 'success' -> 'requests' ->> 'total')::int = 0 AND (s -> 'success' -> 'requests') -> 'through_pct' = 'null'::jsonb, 'TEST- traffic is left out without the switch; no requests means Too few to show');
  PERFORM pg_temp.ad76_ok(desk.bridge_rel_sum(t0, t0, true) -> 'success' ->> 'arrived' = '0' AND (desk.bridge_rel_sum(t0, t0, true) -> 'success') -> 'success_pct' = 'null'::jsonb AND (desk.bridge_rel_sum(t0, t0, true) -> 'success') -> 'budget_left_pct' = 'null'::jsonb
    AND (desk.bridge_rel_sum(t0, t0, true) -> 'success') -> 'refused_ci' = 'null'::jsonb, 'an empty window says zero, never a made-up percentage');
  -- the door, three windows ----------------------------------------------------------------------------------------------------------------------------------------------------------------------
  v := desk.fadm_bridge_reliability(o2, '24h', true);
  PERFORM pg_temp.ad76_ok(v ->> 'why' = 'ok' AND (v ->> 'v')::int = 1 AND v -> 'window' ->> 'name' = '24h' AND (v -> 'window' ->> 'bucket_s')::int = 3600 AND (v -> 'window' ->> 'buckets')::int = 24 AND jsonb_array_length(v -> 'history') = 24 AND (v ->> 'test')::boolean, 'the 24 hour door answers in the versioned shape with 24 hourly buckets');
  PERFORM pg_temp.ad76_ok((v -> 'success' ->> 'arrived')::int >= 35 AND (SELECT sum((h ->> 'arrived')::int) FROM jsonb_array_elements(v -> 'history') h) = (v -> 'success' ->> 'arrived')::int
    AND (SELECT sum((h ->> 'refused')::int) FROM jsonb_array_elements(v -> 'history') h) = (v -> 'success' ->> 'refused')::int AND (SELECT sum((x ->> 'n')::int) FROM jsonb_array_elements(v -> 'reasons') x) = (v -> 'success' ->> 'refused')::int, 'the history and the reasons add up to the totals');
  PERFORM pg_temp.ad76_ok((v -> 'history' -> 23 ->> 'arrived')::int >= 35 AND (v -> 'history' -> 23 ->> 'refused')::int >= 6 AND (v -> 'history' -> 23 ->> 'rate_pct') IS NOT NULL AND (v ->> 'over_limit_buckets')::int >= 0 AND (v -> 'history' -> 0 ->> 'refused') IS NOT NULL AND v ? 'unusual_buckets' AND (v -> 'history' -> 0) ? 'unusual_p95' AND (v -> 'history' -> 0) ? 'unusual_rate',
    'the newest bucket holds the lines, shows its rate and counts as over the limit; every point carries its unusual flags');
  v := desk.fadm_bridge_reliability(o2, '30d', true);
  PERFORM pg_temp.ad76_ok((v -> 'window' ->> 'buckets')::int = 30 AND jsonb_array_length(v -> 'history') = 30 AND (v -> 'window' ->> 'bucket_s')::int = 86400 AND v -> 'previous' ? 'arrived', 'the 30 day door has 30 daily buckets and the window before');
  v := desk.fadm_bridge_reliability(o2, '90d', true);
  PERFORM pg_temp.ad76_ok((v -> 'window' ->> 'buckets')::int = 90 AND jsonb_array_length(v -> 'history') = 90 AND (v -> 'min_n' ->> 'p99')::int = 100 AND v -> 'waiting' ? 'count' AND v -> 'waiting' ? 'oldest_s', 'the 90 day door has 90 daily buckets, the minimums and the oldest waiting request');
  PERFORM pg_temp.ad76_ok(v -> 'frozen' ? 'head' AND v -> 'frozen' ? 'days' AND (v -> 'frozen' ->> 'chain_ok')::boolean AND (v -> 'frozen' ->> 'freezing_ok')::boolean AND length(v -> 'frozen' ->> 'head') = 64, 'the door shows the frozen days: count, Merkle head, chain state');
  v := desk.fadm_bridge_reliability(o2, '24h', false, clock_timestamp() - interval '1 hour');
  PERFORM pg_temp.ad76_ok(v ->> 'why' = 'ok' AND v ->> 'as_of' IS NOT NULL AND NOT EXISTS (SELECT 1 FROM desk.bridge_arrival_win(clock_timestamp() - interval '26 hours', clock_timestamp() - interval '59 minutes', true) x WHERE x.key_id IN (k, gk))
    AND (v -> 'success' ->> 'arrived')::int <= (desk.bridge_rel_sum(clock_timestamp() - interval '25 hours', clock_timestamp() - interval '59 minutes', false) -> 'success' ->> 'arrived')::int, 'as of an hour ago today''s lines are not there');
  -- the answer never carries a request number, a company, a key or a note
  v := desk.fadm_bridge_reliability(o2, '24h', true);
  q := v::text;
  PERFORM pg_temp.ad76_ok(position(sfx IN q) = 0 AND position(co IN q) = 0 AND position(k IN q) = 0 AND position(gk IN q) = 0 AND position('ANEXO-M-ESC' IN q) = 0 AND position('request_id' IN q) = 0, 'the answer carries counts and closed words only: no request number, company, key or case number');
  -- one ledger line per member per 10 minutes, the window word only
  SELECT count(*) INTO ctr FROM desk.fadm_ledger WHERE kind = 'bridge.reliability_view' AND actor = o2;
  PERFORM pg_temp.ad76_ok(ctr = 1 AND NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.reliability_view' AND actor = o2 AND (detail::text LIKE '%' || sfx || '%' OR detail::text LIKE '%' || co || '%')), 'six looks write ONE ledger line and it holds no request number or company');
  -- the second and third method agree with the first (the frozen log is checked below, once it holds days)
  r := desk.fadm_bridge_reliability_check();
  PERFORM pg_temp.ad76_ok((r ->> 'ok')::boolean AND (r ->> 'windows')::int = 3 AND r -> 'first_difference' = 'null'::jsonb, 'the self-check recomputes the three windows by the other methods and finds no difference: ' || coalesce(r ->> 'first_difference', ''));
  -- the FROZEN DAYS (U11-23, U11-27): tested on an empty log (a log that already holds real days is proven by the check function instead) ---------------------------------------------------------------
  SELECT count(*) INTO fz0 FROM desk.fadm_bridge_rel_day;
  IF fz0 = 0 THEN
    cal := desk.bridge_rel_day_calc(today);                                  -- today's real lines (partial day), used as the content of a synthetic frozen day
    cal0 := desk.bridge_rel_day_calc(today - 400);                           -- a day with no line at all: zero is data
    PERFORM pg_temp.ad76_ok((cal ->> 'arrived')::int >= 5 AND (cal ->> 'arrived')::int = (cal ->> 'accepted')::int + (cal ->> 'refused')::int AND (cal0 ->> 'arrived')::int = 0 AND (cal0 -> 'lag_sk' ->> 'n')::int = 0
      AND (SELECT coalesce(sum(e.value::text::bigint), 0) FROM jsonb_each(cal -> 'hybrid') e) = (cal ->> 'arrived')::bigint, 'a day is worked out from the real lines: the parts add up, an empty day is all zero');
    PERFORM pg_temp.ad76_ok(desk.fadm_bridge_rel_frozen_verify() AND (desk.bridge_rel_frozen_head() ->> 'days')::int = 0 AND desk.bridge_rel_frozen_head() ->> 'head' = encode(sha256(''::bytea), 'hex'), 'an empty log verifies and its head is the hash of nothing');
    PERFORM desk.bridge_rel_day_put(today - 3, cal); PERFORM desk.bridge_rel_day_put(today - 2, cal0); PERFORM desk.bridge_rel_day_put(today - 1, cal);
    PERFORM pg_temp.ad76_ok((SELECT count(*) FROM desk.fadm_bridge_rel_day) = 3 AND desk.fadm_bridge_rel_frozen_verify() AND (SELECT prev_hash = zero32 FROM desk.fadm_bridge_rel_day WHERE the_day = today - 3)
      AND (SELECT d2.prev_hash = d1.row_hash FROM desk.fadm_bridge_rel_day d1, desk.fadm_bridge_rel_day d2 WHERE d1.the_day = today - 3 AND d2.the_day = today - 2), 'three days are frozen, chained to one another from 32 zero bytes, and the chain recomputes');
    SELECT array_agg(d.row_hash ORDER BY d.seq) INTO leaves FROM desk.fadm_bridge_rel_day d;
    v := desk.bridge_rel_frozen_head();
    PERFORM pg_temp.ad76_ok((v ->> 'days')::int = 3 AND v ->> 'head' = encode(desk.bridge_rel_mth(leaves), 'hex') AND (v ->> 'chain_ok')::boolean AND (v ->> 'first_day') = (today - 3)::text AND (v ->> 'last_day') = (today - 1)::text, 'the Merkle head of the frozen days is the RFC 9162 head of their row hashes');
    FOR i IN 0..2 LOOP PERFORM pg_temp.ad76_ok(desk.bridge_rel_verify_path(leaves[i + 1], i, 3, desk.bridge_rel_path(leaves, i), desk.bridge_rel_mth(leaves)), 'the frozen day ' || i::text || ' is proven to be in the head'); END LOOP;
    PERFORM pg_temp.ad76_ok((SELECT lag_sk = cal -> 'lag_sk' FROM desk.fadm_bridge_rel_day WHERE the_day = today - 3) AND (SELECT reasons = cal -> 'reasons' AND (reasons ->> 'sig')::int >= 1 AND hybrid = cal -> 'hybrid' FROM desk.fadm_bridge_rel_day WHERE the_day = today - 3), 'a frozen day keeps its sketch, its refusal words and its hybrid halves exactly (real traffic only: the five glance lines, TEST- lines are left out)');
    -- the door freezes lazily and writes one ledger line; nothing to freeze here (the lines are of today)
    PERFORM pg_temp.ad76_ok(desk.bridge_rel_freeze_due(o2, 7) = 0, 'the first look freezes only days that are over: today is not over');
    -- tamper tests: the log cannot be changed, deleted, emptied, reordered or written ahead of time
    ok := false; BEGIN UPDATE desk.fadm_bridge_rel_day SET arrived = arrived + 1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    PERFORM pg_temp.ad76_ok(ok, 'a frozen day cannot change');
    ok := false; BEGIN DELETE FROM desk.fadm_bridge_rel_day; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    PERFORM pg_temp.ad76_ok(ok, 'a frozen day cannot be deleted');
    ok := false; BEGIN TRUNCATE desk.fadm_bridge_rel_day; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    PERFORM pg_temp.ad76_ok(ok, 'the frozen log cannot be emptied');
    ok := false; BEGIN PERFORM desk.bridge_rel_day_put(today - 1, cal); EXCEPTION WHEN unique_violation OR check_violation THEN ok := true; END;
    PERFORM pg_temp.ad76_ok(ok, 'a day cannot be frozen twice');
    ok := false; BEGIN PERFORM desk.bridge_rel_day_put(today - 5, cal); EXCEPTION WHEN check_violation THEN ok := true; END;
    PERFORM pg_temp.ad76_ok(ok, 'a day out of order is refused (frozen days follow one another)');
    ok := false; BEGIN PERFORM desk.bridge_rel_day_put(today, cal); EXCEPTION WHEN check_violation THEN ok := true; END;
    PERFORM pg_temp.ad76_ok(ok, 'today cannot be frozen before it is over');
    ok := false; BEGIN INSERT INTO desk.fadm_bridge_rel_day (the_day, arrived, accepted, refused, requests, through, reasons, hybrid, lag_sk, ans_sk, prev_hash, row_hash) VALUES (today - 400, 5, 1, 1, 0, 0, '{}', '{}', '{}', '{}', zero32, zero32); EXCEPTION WHEN check_violation THEN ok := true; END;
    PERFORM pg_temp.ad76_ok(ok, 'a day whose parts do not add up is refused by the table itself');
    ok := false; BEGIN INSERT INTO desk.fadm_bridge_rel_day (the_day, arrived, accepted, refused, requests, through, reasons, hybrid, lag_sk, ans_sk, prev_hash, row_hash) VALUES (today - 400, 0, 0, 0, 1, 2, '{}', '{}', '{}', '{}', zero32, zero32); EXCEPTION WHEN check_violation THEN ok := true; END;
    PERFORM pg_temp.ad76_ok(ok, 'more requests through than requests is refused by the table itself');
    PERFORM pg_temp.ad76_ok(desk.fadm_bridge_rel_frozen_verify(), 'the log still recomputes after the refused attempts');
    -- the self-check must CATCH a frozen day that disagrees with the real lines (these three days carry the content of today, not of their own day)
    r := desk.fadm_bridge_reliability_check();
    PERFORM pg_temp.ad76_ok(NOT (r ->> 'ok')::boolean AND (r ->> 'first_difference') LIKE 'frozen day %: the counts differ from a direct recount', 'the self-check catches a frozen day whose counts are not the counts of its own day: ' || coalesce(r ->> 'first_difference', 'nothing found'));
  ELSE
    RAISE NOTICE 'AD76 selftest: the frozen log already holds % real days, the tamper tests on a fresh log are skipped (the check function proves the real days)', fz0;
  END IF;
  -- one refusal that holds on a fresh log AND on a log that already holds real days: the frozen log cannot be emptied (U11-27)
  BEGIN TRUNCATE desk.fadm_bridge_rel_day; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD76 selftest: the frozen log was emptied'; END IF; END;
  -- the rights: the log is closed to PUBLIC and to the app role, forced RLS with a deny-all policy ------------------------------------------------------------------------------------------------------
  PERFORM pg_temp.ad76_ok((SELECT relrowsecurity AND relforcerowsecurity FROM pg_class WHERE oid = to_regclass('desk.fadm_bridge_rel_day')) AND EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_rel_day' AND policyname = 'p_bridge_none' AND qual = 'false'),
    'the frozen log has forced RLS and a deny-all policy');
  PERFORM pg_temp.ad76_ok(NOT has_table_privilege('public', 'desk.fadm_bridge_rel_day', 'SELECT') AND NOT EXISTS (SELECT 1 FROM pg_roles r WHERE r.rolname = 'desk_app' AND (has_table_privilege('desk_app', 'desk.fadm_bridge_rel_day', 'SELECT') OR has_table_privilege('desk_app', 'desk.fadm_bridge_rel_day', 'INSERT')
    OR has_table_privilege('desk_app', 'desk.fadm_bridge_rel_day', 'UPDATE') OR has_table_privilege('desk_app', 'desk.fadm_bridge_rel_day', 'DELETE'))), 'neither PUBLIC nor the app role has any right on the frozen log');
  -- the door writes nothing except its ledger lines, and the arrival record still recomputes
  PERFORM pg_temp.ad76_ok(desk.fadm_bridge_arrival_verify(), 'the arrival chain still recomputes after the new lines');
  PERFORM pg_temp.ad76_ok(desk.fadm_ledger_verify(), 'the ledger chain still recomputes after the new lines');
  RAISE EXCEPTION 'AD76 selftest passed, rolling back' USING ERRCODE = 'P0BF9';
EXCEPTION WHEN SQLSTATE 'P0BF9' THEN RAISE NOTICE 'AD76 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
