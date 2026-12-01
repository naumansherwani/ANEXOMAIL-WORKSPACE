
-- E209 (phase FH, FH-2, his word 1 Dec 2026 14:14 + 14:18: "PEHLE SIGNAL WALA FIX KERO ... DUNIYA KA ADVANCE, RULE 52 KE BASE PE"): the founder heartbeat row "Outbound mail" had No signal because the sender runs direct MX (no loopback relay address to ping). The signal now comes from the REAL outbox: four golden signals (latency = age of the oldest due mail, traffic = sent in the last hour, errors = failure ratio, saturation = queue depth and mails stuck in flight), a closed-word reason, and an append-only sample history (trend). Also: the database limit 300 ms -> 600 ms (his database answers 230-380 ms on a normal day, the top-bar dot was amber for no fault).
-- SCHEMA-FIRST: read before writing: E208 (public.fhb_service, fhb_probe, fhb_probe_record, fhb_service_state, the append-only guard style this copies), E167 (public.fmail_outbox: state queued/scheduled/sending/sent/failed/cancelled/undone, not_before, next_attempt, updated_at, finished_at, tls_out, dkim_signed), E177 (fmail_outbox_next_due177: the worker sleeps until the earliest due mail, so an overdue mail means the worker is not working).
-- ADVANCE-RESEARCH: [FH-2] docs/claude/FOUNDER-HEARTBEAT-PLAN-01DEC.md: Google SRE book golden signals (latency, traffic, errors, saturation) applied to a mail queue; the one classic queue alarm (age of the oldest queued message, Postfix/Exim practice) instead of a port ping; SRE multi-window burn-rate idea reduced to one error-ratio window with a minimum sample so one bounce never raises an alarm; OpenTelemetry health semantics (an idle queue is healthy, a missing probe is unknown, never ok); OWASP Logging (a sample row holds numbers and one closed word, never a mail, address, subject or key); RFC 9421 signed answer carries the row to the browser (existing /founder/v1/heartbeat door, unchanged); PostgreSQL practice: pg_try_advisory_xact_lock so two probes never double-count, SET statement_timeout / lock_timeout on the function so a slow database cannot hang the heartbeat, append-only trigger + TRUNCATE guard, forced RLS, REVOKE PUBLIC.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E209.sql
-- WHAT IT ADDS: public.fhb_outbox_sample (append-only, 30 days kept), fhb_mail_out_eval_209() (the pure rule), fhb_mail_out_probe() (reads the outbox, writes one sample row and one fhb_probe row for mail_out), fhb_outbox_sample_prune_209(), selftest fhb_selftest_209(); updates two fhb_service limits (db degraded_ms 600, mail_out degraded_ms 60000).
-- WHAT IT NEVER DOES: it never reads a message body, an address, a subject, a blind index or a key; it counts rows and takes ages. It never sends, changes or deletes a mail.
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the one probe door only; PUBLIC, anon and authenticated have nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- =====================================================================================================================================================================================================
UPDATE public.fhb_service SET degraded_ms = 600 WHERE service = 'db' AND degraded_ms < 600;
UPDATE public.fhb_service SET degraded_ms = 60000 WHERE service = 'mail_out' AND degraded_ms < 60000;

CREATE TABLE IF NOT EXISTS public.fhb_outbox_sample (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  at             timestamptz NOT NULL DEFAULT clock_timestamp(),
  queue_depth    integer NOT NULL CHECK (queue_depth >= 0),             -- queued + scheduled + sending (saturation)
  due_depth      integer NOT NULL CHECK (due_depth >= 0),               -- of those, already due
  overdue_s      integer NOT NULL CHECK (overdue_s BETWEEN 0 AND 86400000),   -- age of the oldest due mail (latency)
  stuck_sending  integer NOT NULL CHECK (stuck_sending >= 0),           -- in "sending" for more than 120 s
  sent_1h        integer NOT NULL CHECK (sent_1h >= 0),                 -- traffic
  failed_1h      integer NOT NULL CHECK (failed_1h >= 0),               -- errors
  last_sent_age_s integer CHECK (last_sent_age_s IS NULL OR last_sent_age_s >= 0),
  verdict        text NOT NULL CHECK (verdict IN ('idle', 'flowing', 'late', 'stuck', 'failing')),
  ok             boolean NOT NULL
);
CREATE INDEX IF NOT EXISTS fhb_outbox_sample_at_ix ON public.fhb_outbox_sample (at DESC);
ALTER TABLE public.fhb_outbox_sample ENABLE ROW LEVEL SECURITY; ALTER TABLE public.fhb_outbox_sample FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS fhb_outbox_sample_deny ON public.fhb_outbox_sample;
CREATE POLICY fhb_outbox_sample_deny ON public.fhb_outbox_sample FOR ALL USING (false) WITH CHECK (false);

CREATE OR REPLACE FUNCTION public.fhb_outbox_sample_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN
  IF TG_OP = 'DELETE' AND current_setting('fhb.prune209', true) = 'on' AND OLD.at < now() - interval '30 days' THEN RETURN OLD; END IF;
  RAISE EXCEPTION 'fhb_outbox_sample is append-only' USING ERRCODE = 'insufficient_privilege';
END $f$;
DROP TRIGGER IF EXISTS fhb_outbox_sample_guard ON public.fhb_outbox_sample;
CREATE TRIGGER fhb_outbox_sample_guard BEFORE UPDATE OR DELETE ON public.fhb_outbox_sample FOR EACH ROW EXECUTE FUNCTION public.fhb_outbox_sample_guard();
CREATE OR REPLACE FUNCTION public.fhb_outbox_sample_truncate_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN RAISE EXCEPTION 'fhb_outbox_sample is append-only' USING ERRCODE = 'insufficient_privilege'; END $f$;
DROP TRIGGER IF EXISTS fhb_outbox_sample_truncate ON public.fhb_outbox_sample;
CREATE TRIGGER fhb_outbox_sample_truncate BEFORE TRUNCATE ON public.fhb_outbox_sample FOR EACH STATEMENT EXECUTE FUNCTION public.fhb_outbox_sample_truncate_guard();

CREATE OR REPLACE FUNCTION public.fhb_outbox_sample_prune_209() RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
DECLARE n integer;
BEGIN PERFORM set_config('fhb.prune209', 'on', true); DELETE FROM public.fhb_outbox_sample WHERE at < now() - interval '30 days'; GET DIAGNOSTICS n = ROW_COUNT; PERFORM set_config('fhb.prune209', 'off', true); RETURN n; END $f$;

-- THE RULE, pure (no table read, so it is fully testable): the closed word and the ok flag.
--   stuck   = a mail in "sending" for more than 120 s (the sender died in flight)          -> not ok
--   late    = the oldest due mail waited more than 300 s (the worker sleeps until due)      -> not ok; 60..300 s = ok but the number shows it
--   failing = at least 5 finished mails in the hour and at least half of them failed        -> not ok (one bounce never raises it)
--   idle    = nothing waits, nothing sent in the hour (healthy); flowing = traffic and healthy
CREATE OR REPLACE FUNCTION public.fhb_mail_out_eval_209(p_overdue_s double precision, p_stuck integer, p_sent_1h integer, p_failed_1h integer, OUT ok boolean, OUT verdict text, OUT lag_ms integer)
RETURNS record LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog, public AS $f$
DECLARE od double precision := greatest(coalesce(p_overdue_s, 0), 0); st integer := greatest(coalesce(p_stuck, 0), 0); s integer := greatest(coalesce(p_sent_1h, 0), 0); f integer := greatest(coalesce(p_failed_1h, 0), 0);
BEGIN
  lag_ms := least(round(od * 1000), 600000)::integer;
  IF st > 0 THEN ok := false; verdict := 'stuck';
  ELSIF od > 300 THEN ok := false; verdict := 'late';
  ELSIF s + f >= 5 AND f * 2 >= s + f THEN ok := false; verdict := 'failing';
  ELSIF s + f = 0 AND od = 0 THEN ok := true; verdict := 'idle';
  ELSE ok := true; verdict := 'flowing'; END IF;
END $f$;

-- THE PROBE: reads counts and ages only, writes ONE sample row and ONE fhb_probe row. A second probe in the same second is skipped (advisory lock), a slow database cannot hang it (timeouts).
CREATE OR REPLACE FUNCTION public.fhb_mail_out_probe() RETURNS text LANGUAGE plpgsql SECURITY DEFINER
  SET search_path = pg_catalog, public SET statement_timeout = '3s' SET lock_timeout = '1s' AS $f$
DECLARE od double precision; due integer; depth integer; st integer; s1 integer; f1 integer; ls double precision; e record;
BEGIN
  IF NOT pg_try_advisory_xact_lock(hashtextextended('fhb_mail_out_probe', 209)) THEN RETURN public.fhb_service_state('mail_out'); END IF;
  SELECT count(*) FILTER (WHERE state IN ('queued', 'scheduled', 'sending')),
         count(*) FILTER (WHERE state IN ('queued', 'scheduled') AND greatest(not_before, coalesce(next_attempt, not_before)) <= now()),
         max(extract(epoch FROM now() - greatest(not_before, coalesce(next_attempt, not_before)))) FILTER (WHERE state IN ('queued', 'scheduled') AND greatest(not_before, coalesce(next_attempt, not_before)) <= now()),
         count(*) FILTER (WHERE state = 'sending' AND updated_at < now() - interval '120 seconds'),
         count(*) FILTER (WHERE state = 'sent' AND finished_at > now() - interval '1 hour'),
         count(*) FILTER (WHERE state = 'failed' AND finished_at > now() - interval '1 hour'),
         extract(epoch FROM now() - max(finished_at) FILTER (WHERE state = 'sent'))
    INTO depth, due, od, st, s1, f1, ls
    FROM public.fmail_outbox WHERE created_at > now() - interval '90 days' OR state IN ('queued', 'scheduled', 'sending');
  SELECT * INTO e FROM public.fhb_mail_out_eval_209(od, st, s1, f1);
  INSERT INTO public.fhb_outbox_sample (queue_depth, due_depth, overdue_s, stuck_sending, sent_1h, failed_1h, last_sent_age_s, verdict, ok)
    VALUES (coalesce(depth, 0), coalesce(due, 0), least(greatest(round(coalesce(od, 0)), 0), 86400000)::integer, coalesce(st, 0), coalesce(s1, 0), coalesce(f1, 0),
            CASE WHEN ls IS NULL THEN NULL ELSE least(round(ls), 2147483647)::integer END, e.verdict, e.ok);
  RETURN public.fhb_probe_record('mail_out', e.ok, e.lag_ms);
END $f$;

REVOKE ALL ON TABLE public.fhb_outbox_sample FROM PUBLIC, anon, authenticated, service_role;
DO $g$ DECLARE f text; BEGIN
  FOREACH f IN ARRAY ARRAY['public.fhb_outbox_sample_guard()','public.fhb_outbox_sample_truncate_guard()','public.fhb_outbox_sample_prune_209()','public.fhb_mail_out_eval_209(double precision,integer,integer,integer)','public.fhb_mail_out_probe()'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
  END LOOP;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN GRANT EXECUTE ON FUNCTION public.fhb_mail_out_probe(), public.fhb_outbox_sample_prune_209() TO service_role; END IF;
END $g$;

CREATE OR REPLACE FUNCTION public.fhb_selftest_209() RETURNS text LANGUAGE plpgsql SET search_path = pg_catalog, public AS $t$
DECLARE e record; ok boolean;
BEGIN
  SELECT * INTO e FROM public.fhb_mail_out_eval_209(NULL, NULL, NULL, NULL);  IF NOT (e.ok AND e.verdict = 'idle' AND e.lag_ms = 0) THEN RAISE EXCEPTION 'E209 selftest: an idle queue is healthy'; END IF;
  SELECT * INTO e FROM public.fhb_mail_out_eval_209(0.05, 0, 3, 0);           IF NOT (e.ok AND e.verdict = 'flowing' AND e.lag_ms = 50) THEN RAISE EXCEPTION 'E209 selftest: 50 ms late with traffic is flowing'; END IF;
  SELECT * INTO e FROM public.fhb_mail_out_eval_209(0, 0, 10, 0);             IF NOT (e.ok AND e.verdict = 'flowing') THEN RAISE EXCEPTION 'E209 selftest: traffic and nothing waiting is flowing'; END IF;
  SELECT * INTO e FROM public.fhb_mail_out_eval_209(300, 0, 0, 0);            IF NOT e.ok THEN RAISE EXCEPTION 'E209 selftest: 300 s late is the limit, still ok'; END IF;
  SELECT * INTO e FROM public.fhb_mail_out_eval_209(301, 0, 0, 0);            IF e.ok OR e.verdict <> 'late' THEN RAISE EXCEPTION 'E209 selftest: over 300 s late = late'; END IF;
  SELECT * INTO e FROM public.fhb_mail_out_eval_209(0, 1, 0, 0);              IF e.ok OR e.verdict <> 'stuck' THEN RAISE EXCEPTION 'E209 selftest: stuck in sending = stuck'; END IF;
  SELECT * INTO e FROM public.fhb_mail_out_eval_209(500, 1, 0, 0);            IF e.verdict <> 'stuck' THEN RAISE EXCEPTION 'E209 selftest: stuck outranks late'; END IF;
  SELECT * INTO e FROM public.fhb_mail_out_eval_209(0, 0, 1, 3);              IF NOT e.ok THEN RAISE EXCEPTION 'E209 selftest: 4 finished mails are too few to alarm'; END IF;
  SELECT * INTO e FROM public.fhb_mail_out_eval_209(0, 0, 2, 3);              IF e.ok OR e.verdict <> 'failing' THEN RAISE EXCEPTION 'E209 selftest: 3 of 5 failed = failing'; END IF;
  SELECT * INTO e FROM public.fhb_mail_out_eval_209(0, 0, 3, 2);              IF NOT e.ok THEN RAISE EXCEPTION 'E209 selftest: 2 of 5 failed is below half'; END IF;
  SELECT * INTO e FROM public.fhb_mail_out_eval_209(9e9, 0, 0, 0);            IF e.lag_ms <> 600000 THEN RAISE EXCEPTION 'E209 selftest: the number is capped at 600000'; END IF;
  SELECT * INTO e FROM public.fhb_mail_out_eval_209(-5, -1, -1, -1);          IF NOT (e.ok AND e.lag_ms = 0) THEN RAISE EXCEPTION 'E209 selftest: negative input never alarms'; END IF;
  BEGIN
    INSERT INTO public.fhb_outbox_sample (queue_depth, due_depth, overdue_s, stuck_sending, sent_1h, failed_1h, verdict, ok) VALUES (0, 0, 0, 0, 0, 0, 'idle', true);
    ok := false; BEGIN UPDATE public.fhb_outbox_sample SET ok = false; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E209 selftest: update must be refused'; END IF;
    ok := false; BEGIN DELETE FROM public.fhb_outbox_sample; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E209 selftest: delete must be refused'; END IF;
    ok := false; BEGIN TRUNCATE public.fhb_outbox_sample; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E209 selftest: truncate must be refused'; END IF;
    ok := false; BEGIN INSERT INTO public.fhb_outbox_sample (queue_depth, due_depth, overdue_s, stuck_sending, sent_1h, failed_1h, verdict, ok) VALUES (0, 0, 0, 0, 0, 0, 'bogus', true); EXCEPTION WHEN check_violation THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E209 selftest: a verdict outside the closed words must be refused'; END IF;
    RAISE EXCEPTION 'E209 SELFTEST PASSED' USING ERRCODE = 'P0BF3';
  EXCEPTION WHEN SQLSTATE 'P0BF3' THEN NULL;
  END;
  RETURN 'E209 selftest ALL RULES PASSED';
END $t$;
REVOKE ALL ON FUNCTION public.fhb_selftest_209() FROM PUBLIC, anon, authenticated, service_role;
SELECT public.fhb_selftest_209();
