
-- E208 (phase FH, FH-1 = FOUNDER HEARTBEAT, his word 1 Dec 2026 01:39: "founder ko heartbeat wala do jaise Admin Desk mein hai"): one row per service per probe, the state of every service, ONE read door. NEW file; nothing older is touched.
-- SCHEMA-FIRST: read before writing: E102 (public.founder_accounts, the founder identity), E203/E207 (the file style: forced RLS, SECURITY DEFINER with a pinned search_path, service_role doors only), and the Desk's AD03 (desk.fadm_service, fadm_probe, fadm_service_state) which is the MODEL only: the founder tables are named fhb_*, nothing is shared with the Desk (DESK ISOLATION LAW).
-- ADVANCE-RESEARCH: [FH-1] docs/claude/FOUNDER-HEARTBEAT-PLAN-01DEC.md: heartbeat staleness (a result older than 3 probe intervals = 12 s is UNKNOWN, never green), the four golden signals (Google SRE book: latency, traffic, errors, saturation), OpenTelemetry health semantics (a missing probe is unknown, not ok), OWASP Logging (probe rows hold ids, words and numbers only), PostgreSQL 16 forced row level security with a pinned search_path.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E208.sql
-- WHAT IT ADDS: public.fhb_service (the list), public.fhb_probe (append-only, 30 days kept), fhb_service_state(), fhb_probe_record(), fhb_status() (the one read door), fhb_probe_prune(), selftest fhb_selftest().
-- WHAT IT NEVER DOES: it never reads mail, keys or vault data; a probe row holds a service word, ok yes/no and a latency number.
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the doors only; PUBLIC, anon and authenticated have nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- =====================================================================================================================================================================================================
CREATE TABLE IF NOT EXISTS public.fhb_service (
  service       text PRIMARY KEY CHECK (service ~ '^[a-z0-9_]{2,24}$'),
  label         text NOT NULL CHECK (length(label) BETWEEN 3 AND 80),
  critical      boolean NOT NULL DEFAULT true,
  probe_every_s integer NOT NULL CHECK (probe_every_s BETWEEN 1 AND 3600),
  degraded_ms   integer NOT NULL CHECK (degraded_ms BETWEEN 1 AND 600000),
  sort_ix       integer NOT NULL DEFAULT 0
);
INSERT INTO public.fhb_service (service, label, critical, probe_every_s, degraded_ms, sort_ix) VALUES
  ('h3_edge','HTTP/3 QUIC edge (UDP 443)',true,4,800,1),('db','Founder database',true,4,300,2),('signer','Founder answer signer (Ed25519)',true,4,300,3),
  ('ledger','Audit hash chain',true,300,2000,4),('mail_in','Inbound mail',true,60,3000,5),('mail_out','Outbound mail',true,60,3000,6),('clamav','ClamAV scanner',false,60,2000,7)
ON CONFLICT (service) DO NOTHING;
CREATE TABLE IF NOT EXISTS public.fhb_probe (
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  service    text NOT NULL REFERENCES public.fhb_service(service),
  at         timestamptz NOT NULL DEFAULT clock_timestamp(),
  ok         boolean NOT NULL,
  latency_ms integer CHECK (latency_ms IS NULL OR latency_ms BETWEEN 0 AND 600000)
);
CREATE INDEX IF NOT EXISTS fhb_probe_svc_at_ix ON public.fhb_probe (service, at DESC);
ALTER TABLE public.fhb_service ENABLE ROW LEVEL SECURITY; ALTER TABLE public.fhb_service FORCE ROW LEVEL SECURITY;
ALTER TABLE public.fhb_probe ENABLE ROW LEVEL SECURITY;   ALTER TABLE public.fhb_probe FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS fhb_service_deny ON public.fhb_service; CREATE POLICY fhb_service_deny ON public.fhb_service FOR ALL USING (false) WITH CHECK (false);
DROP POLICY IF EXISTS fhb_probe_deny ON public.fhb_probe;     CREATE POLICY fhb_probe_deny ON public.fhb_probe FOR ALL USING (false) WITH CHECK (false);

CREATE OR REPLACE FUNCTION public.fhb_probe_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN
  IF TG_OP = 'DELETE' AND current_setting('fhb.prune', true) = 'on' AND OLD.at < now() - interval '30 days' THEN RETURN OLD; END IF;
  RAISE EXCEPTION 'fhb_probe is append-only' USING ERRCODE = 'insufficient_privilege';
END $f$;
DROP TRIGGER IF EXISTS fhb_probe_guard ON public.fhb_probe;
CREATE TRIGGER fhb_probe_guard BEFORE UPDATE OR DELETE ON public.fhb_probe FOR EACH ROW EXECUTE FUNCTION public.fhb_probe_guard();
CREATE OR REPLACE FUNCTION public.fhb_probe_truncate_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN RAISE EXCEPTION 'fhb_probe is append-only' USING ERRCODE = 'insufficient_privilege'; END $f$;
DROP TRIGGER IF EXISTS fhb_probe_truncate ON public.fhb_probe;
CREATE TRIGGER fhb_probe_truncate BEFORE TRUNCATE ON public.fhb_probe FOR EACH STATEMENT EXECUTE FUNCTION public.fhb_probe_truncate_guard();

CREATE OR REPLACE FUNCTION public.fhb_probe_prune() RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
DECLARE n integer;
BEGIN PERFORM set_config('fhb.prune', 'on', true); DELETE FROM public.fhb_probe WHERE at < now() - interval '30 days'; GET DIAGNOSTICS n = ROW_COUNT; PERFORM set_config('fhb.prune', 'off', true); RETURN n; END $f$;

-- state: unknown (no probe, or the last one is older than 3 intervals = 12 s for the live ones), outage (last 3 failed), degraded (last failed or slower than the limit), operational
CREATE OR REPLACE FUNCTION public.fhb_service_state(p_service text, p_at timestamptz DEFAULT clock_timestamp()) RETURNS text LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
DECLARE sv record; last record; fails integer;
BEGIN
  SELECT * INTO sv FROM public.fhb_service WHERE service = p_service;
  IF NOT FOUND THEN RETURN 'unknown'; END IF;
  SELECT * INTO last FROM public.fhb_probe WHERE service = p_service AND at <= p_at ORDER BY at DESC, id DESC LIMIT 1;
  IF NOT FOUND OR last.at < p_at - make_interval(secs => sv.probe_every_s * 3) THEN RETURN 'unknown'; END IF;
  SELECT count(*) FILTER (WHERE NOT ok) INTO fails FROM (SELECT ok FROM public.fhb_probe WHERE service = p_service AND at <= p_at ORDER BY at DESC, id DESC LIMIT 3) t;
  IF fails = 3 THEN RETURN 'outage'; END IF;
  IF NOT last.ok OR coalesce(last.latency_ms, 0) > sv.degraded_ms THEN RETURN 'degraded'; END IF;
  RETURN 'operational';
END $f$;

CREATE OR REPLACE FUNCTION public.fhb_probe_record(p_service text, p_ok boolean, p_latency_ms integer DEFAULT NULL) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
DECLARE before text; after text; fu uuid;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.fhb_service WHERE service = p_service) THEN RAISE EXCEPTION 'unknown service' USING ERRCODE = 'foreign_key_violation'; END IF;
  before := public.fhb_service_state(p_service);
  INSERT INTO public.fhb_probe (service, ok, latency_ms) VALUES (p_service, p_ok, least(greatest(coalesce(p_latency_ms, 0), 0), 600000));
  after := public.fhb_service_state(p_service);
  SELECT user_id INTO fu FROM public.founder_accounts ORDER BY user_id LIMIT 1;   -- the audit chain needs a founder actor; no founder yet = no audit line, the probe still counts
  IF fu IS NOT NULL AND after = 'outage' AND before <> 'outage' THEN PERFORM public.fvault_note(fu, 'heartbeat.outage', jsonb_build_object('service', p_service)); END IF;
  IF fu IS NOT NULL AND before = 'outage' AND after <> 'outage' THEN PERFORM public.fvault_note(fu, 'heartbeat.recovered', jsonb_build_object('service', p_service)); END IF;
  RETURN after;
END $f$;

-- the ONE read door: every service with its state, the age of the last probe in seconds, the last latency; words and numbers only
CREATE OR REPLACE FUNCTION public.fhb_status() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
  SELECT jsonb_build_object('why', 'ok', 'services', coalesce(jsonb_agg(jsonb_build_object(
    'service', s.service, 'label', s.label, 'critical', s.critical, 'state', public.fhb_service_state(s.service),
    'age_s', (SELECT round(extract(epoch FROM clock_timestamp() - p.at))::int FROM public.fhb_probe p WHERE p.service = s.service ORDER BY p.at DESC, p.id DESC LIMIT 1),
    'latency_ms', (SELECT p.latency_ms FROM public.fhb_probe p WHERE p.service = s.service ORDER BY p.at DESC, p.id DESC LIMIT 1)
  ) ORDER BY s.sort_ix), '[]'::jsonb)) FROM public.fhb_service s
$f$;

-- RIGHTS: service_role gets the three doors only; PUBLIC, anon, authenticated nothing; the tables are closed to everybody but the owner
REVOKE ALL ON TABLE public.fhb_service, public.fhb_probe FROM PUBLIC, anon, authenticated, service_role;
DO $g$ DECLARE f text; BEGIN
  FOREACH f IN ARRAY ARRAY['public.fhb_probe_guard()','public.fhb_probe_truncate_guard()','public.fhb_probe_prune()','public.fhb_service_state(text,timestamptz)','public.fhb_probe_record(text,boolean,integer)','public.fhb_status()'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
  END LOOP;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    GRANT EXECUTE ON FUNCTION public.fhb_probe_record(text,boolean,integer), public.fhb_status(), public.fhb_probe_prune() TO service_role;
  END IF;
END $g$;

-- SELFTEST: rolls back through an exception, leaves no row behind
CREATE OR REPLACE FUNCTION public.fhb_selftest() RETURNS text LANGUAGE plpgsql SET search_path = pg_catalog, public AS $t$
DECLARE ok boolean; st text;
BEGIN
  BEGIN
    -- two private test services: the selftest never depends on what the live worker already probed (a live db probe made 'no probe' false on the real server); the exception below rolls every test row back
    INSERT INTO public.fhb_service (service, label, critical, probe_every_s, degraded_ms, sort_ix) VALUES ('zz_selftest_a','Selftest service A',true,4,300,90),('zz_selftest_b','Selftest service B',true,4,300,91);
    IF public.fhb_service_state('zz_selftest_a') <> 'unknown' THEN RAISE EXCEPTION 'E208 selftest: no probe = unknown'; END IF;
    IF public.fhb_probe_record('zz_selftest_a', true, 20) <> 'operational' THEN RAISE EXCEPTION 'E208 selftest: a fresh fast ok probe = operational'; END IF;
    IF public.fhb_probe_record('zz_selftest_a', true, 5000) <> 'degraded' THEN RAISE EXCEPTION 'E208 selftest: slow = degraded'; END IF;
    PERFORM public.fhb_probe_record('zz_selftest_b', false, 1); PERFORM public.fhb_probe_record('zz_selftest_b', false, 1);
    IF public.fhb_probe_record('zz_selftest_b', false, 1) <> 'outage' THEN RAISE EXCEPTION 'E208 selftest: three failures = outage'; END IF;
    IF public.fhb_probe_record('zz_selftest_b', true, 1) = 'outage' THEN RAISE EXCEPTION 'E208 selftest: one pass must lift the outage'; END IF;
    IF jsonb_array_length(public.fhb_status() -> 'services') <> (SELECT count(*) FROM public.fhb_service) THEN RAISE EXCEPTION 'E208 selftest: status lists every service'; END IF;
    ok := false; BEGIN UPDATE public.fhb_probe SET ok = true; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E208 selftest: update must be refused'; END IF;
    ok := false; BEGIN DELETE FROM public.fhb_probe; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E208 selftest: delete must be refused'; END IF;
    ok := false; BEGIN TRUNCATE public.fhb_probe; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E208 selftest: truncate must be refused'; END IF;
    ok := false; BEGIN PERFORM public.fhb_probe_record('nope', true, 1); EXCEPTION WHEN foreign_key_violation THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E208 selftest: unknown service must be refused'; END IF;
    RAISE EXCEPTION 'E208 SELFTEST PASSED' USING ERRCODE = 'P0BF2';
  EXCEPTION WHEN SQLSTATE 'P0BF2' THEN st := 'E208 selftest ALL RULES PASSED';
  END;
  RETURN st;
END $t$;
REVOKE ALL ON FUNCTION public.fhb_selftest() FROM PUBLIC, anon, authenticated, service_role;
SELECT public.fhb_selftest();
