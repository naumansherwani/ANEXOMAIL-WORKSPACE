
-- E207 (phase FV, FV-14 = FOUNDER SECURITY VAULT RECOVERY, his word 1 Dec 2026): ALL vault passkeys lost -> a 72 hour time-locked recovery. NEW file on top of E203 (and E140/E141 for the phone alerts); nothing older is edited.
-- SCHEMA-FIRST: read before writing: E203 (public.fvault_passkey with its guard trigger: only the counter and revoked_at may change; public.fvault_unlock; public.fvault_is_founder; public.fvault_note = the one audit door; public.fvault_frozen; public.fvault_passkey_register refuses a new passkey while an old one is active and the folder is locked),
--   E140/E141 (public._fh_enqueue(uuid,uuid,text,uuid,text,text,integer,jsonb) and public.founder_push_sub: the phone alert queue, once per (sub, kind, ref); the outbox kind CHECK is widened below), E102 (public.founder_accounts, public.founder_audit_append).
-- ADVANCE-RESEARCH: [FV-14] docs/claude/FV-14-RECOVERY-RESEARCH-AND-PLAN-01DEC.md: Bitkey Delay and Notify recovery (mandatory delay, alerts on every channel, cancel at once, recovery makes NEW keys and never opens the old secret; read as a page), Google and Bitwarden account recovery delay (search titles only),
--   NIST SP 800-63B-4 account recovery (notify the subscriber on every recovery), WebAuthn Level 3 (a credential never leaves its authenticator), PostgreSQL 16 forced row level security + SECURITY DEFINER with a pinned search_path + append-only hash chain.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E207.sql
-- WHAT IT ADDS: table public.fvault_recovery (one row per recovery, hash chained, forward-only), doors fvault_recovery_start / _cancel / _state / _complete / _tick / _audit, helper fvault_recovery_push, selftest fvault_recovery_selftest, four phone alert kinds (vr_started, vr_hourly, vr_cancelled, vr_ready).
-- WHAT IT NEVER DOES: it never opens, reads, changes or deletes a vault, a wrap or a ciphertext. COMPLETING a recovery only revokes the old vault passkeys (so new ones can be registered and a NEW key made); the old sealed key stays unreadable. Email or a phone alert can START nothing and OPEN nothing.
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the doors only; PUBLIC, anon and authenticated have nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- =====================================================================================================================================================================================================
DO $e$ BEGIN
  IF to_regclass('public.fvault_passkey') IS NULL OR to_regclass('public.fvault_unlock') IS NULL OR to_regprocedure('public.fvault_note(uuid,text,jsonb)') IS NULL OR to_regprocedure('public.fvault_is_founder(uuid)') IS NULL OR to_regprocedure('public.fvault_frozen()') IS NULL THEN
    RAISE EXCEPTION 'E207 needs E203 (the founder security vault)' USING ERRCODE = 'P0BF0';
  END IF;
END $e$;

CREATE TABLE IF NOT EXISTS public.fvault_recovery (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id      uuid   NOT NULL REFERENCES public.founder_accounts(user_id),
  state        text   NOT NULL DEFAULT 'open' CHECK (state IN ('open', 'cancelled', 'completed')),
  started_at   timestamptz NOT NULL DEFAULT clock_timestamp(),
  ready_at     timestamptz NOT NULL,
  cancelled_at timestamptz,
  completed_at timestamptz,
  alerts_sent  integer NOT NULL DEFAULT 0 CHECK (alerts_sent BETWEEN 0 AND 72),
  prev_hash    bytea  NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash     bytea  NOT NULL CHECK (octet_length(row_hash) = 32),
  CONSTRAINT fvr_72h   CHECK (ready_at = started_at + interval '72 hours'),
  CONSTRAINT fvr_shape CHECK ((state = 'open' AND cancelled_at IS NULL AND completed_at IS NULL)
                           OR (state = 'cancelled' AND cancelled_at IS NOT NULL AND completed_at IS NULL)
                           OR (state = 'completed' AND completed_at IS NOT NULL AND cancelled_at IS NULL AND completed_at >= ready_at))
);
CREATE UNIQUE INDEX IF NOT EXISTS fvault_recovery_one_open ON public.fvault_recovery (user_id) WHERE state = 'open';

-- the hash chain of the starts (per founder); the state changes are in the audit ledger as well
CREATE OR REPLACE FUNCTION public.fvault_recovery_chain() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
DECLARE prev bytea;
BEGIN
  SELECT row_hash INTO prev FROM public.fvault_recovery WHERE user_id = NEW.user_id ORDER BY id DESC LIMIT 1;
  NEW.prev_hash := coalesce(prev, decode(repeat('00', 32), 'hex'));
  NEW.row_hash := sha256(NEW.prev_hash || convert_to(NEW.id::text || '|' || NEW.user_id::text || '|' || NEW.started_at::text || '|' || NEW.ready_at::text, 'UTF8'));
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fvault_recovery_chain ON public.fvault_recovery;
CREATE TRIGGER fvault_recovery_chain BEFORE INSERT ON public.fvault_recovery FOR EACH ROW EXECUTE FUNCTION public.fvault_recovery_chain();

-- forward only: open -> cancelled or completed (completed only after the 72 hours), the alert counter only goes up, nothing else ever changes, nothing is deleted
CREATE OR REPLACE FUNCTION public.fvault_recovery_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN
  IF TG_OP IN ('DELETE', 'TRUNCATE') THEN RAISE EXCEPTION 'E207: a recovery row is never deleted' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF (NEW.id, NEW.user_id, NEW.started_at, NEW.ready_at, NEW.prev_hash, NEW.row_hash) IS DISTINCT FROM (OLD.id, OLD.user_id, OLD.started_at, OLD.ready_at, OLD.prev_hash, OLD.row_hash) THEN
    RAISE EXCEPTION 'E207: only the state, its time and the alert counter of a recovery may change' USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF NEW.alerts_sent < OLD.alerts_sent THEN RAISE EXCEPTION 'E207: the alert counter only goes up' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF OLD.state <> 'open' AND (NEW.state, NEW.cancelled_at, NEW.completed_at) IS DISTINCT FROM (OLD.state, OLD.cancelled_at, OLD.completed_at) THEN
    RAISE EXCEPTION 'E207: a finished recovery never changes' USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF OLD.state = 'open' AND NEW.state = 'completed' AND clock_timestamp() < OLD.ready_at THEN
    RAISE EXCEPTION 'E207: a recovery cannot be completed before its 72 hours are over' USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fvault_recovery_guard ON public.fvault_recovery;
CREATE TRIGGER fvault_recovery_guard BEFORE UPDATE OR DELETE ON public.fvault_recovery FOR EACH ROW EXECUTE FUNCTION public.fvault_recovery_guard();
DROP TRIGGER IF EXISTS fvault_recovery_trunc ON public.fvault_recovery;
CREATE TRIGGER fvault_recovery_trunc BEFORE TRUNCATE ON public.fvault_recovery FOR EACH STATEMENT EXECUTE FUNCTION public.fvault_frozen();

-- the phone alert kinds (E140/E141 outbox); only when that table exists (a database without the push line simply sends no phone alert)
DO $k$ BEGIN
  IF to_regclass('public.founder_push_outbox') IS NOT NULL THEN
    ALTER TABLE public.founder_push_outbox DROP CONSTRAINT IF EXISTS founder_push_outbox_kind_check;
    ALTER TABLE public.founder_push_outbox ADD CONSTRAINT founder_push_outbox_kind_check CHECK (kind IN ('confirm', 'test', 't3_begun', 't3_approved', 't3_cancelled', 't3_reminder', 'vr_started', 'vr_hourly', 'vr_cancelled', 'vr_ready'));
  END IF;
END $k$;

-- one phone alert per confirmed phone; advice only: it may never break or delay a recovery step. Returns how many were queued.
CREATE OR REPLACE FUNCTION public.fvault_recovery_push(p_uid uuid, p_kind text, p_ref uuid, p_urgency text) RETURNS integer LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
DECLARE s record; n integer := 0;
BEGIN
  BEGIN
    IF to_regclass('public.founder_push_sub') IS NULL OR to_regprocedure('public._fh_enqueue(uuid,uuid,text,uuid,text,text,integer,jsonb)') IS NULL THEN RETURN 0; END IF;
    FOR s IN SELECT id FROM public.founder_push_sub WHERE user_id = p_uid AND removed_at IS NULL AND confirmed_at IS NOT NULL LOOP
      IF public._fh_enqueue(p_uid, s.id, p_kind, p_ref, 'vr:' || left(replace(p_ref::text, '-', ''), 8), p_urgency, 3600, jsonb_build_object('k', p_kind, 'r', p_ref)) IS NOT NULL THEN n := n + 1; END IF;
    END LOOP;
  EXCEPTION WHEN OTHERS THEN RETURN n;
  END;
  RETURN n;
END $f$;

-- START: only a founder with at least one active vault passkey (otherwise there is nothing to recover: registering is free); one open recovery at a time
CREATE OR REPLACE FUNCTION public.fvault_recovery_start(p_uid uuid) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
DECLARE v_now timestamptz := clock_timestamp(); rid bigint;
BEGIN
  IF p_uid IS NULL THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('fvault_recovery:' || p_uid::text));
  IF NOT EXISTS (SELECT 1 FROM public.fvault_passkey WHERE user_id = p_uid AND revoked_at IS NULL) THEN RETURN jsonb_build_object('why', 'nothing_to_recover'); END IF;
  IF EXISTS (SELECT 1 FROM public.fvault_recovery WHERE user_id = p_uid AND state = 'open') THEN RETURN jsonb_build_object('why', 'already_open'); END IF;
  INSERT INTO public.fvault_recovery (user_id, started_at, ready_at) VALUES (p_uid, v_now, v_now + interval '72 hours') RETURNING id INTO rid;
  PERFORM public.fvault_note(p_uid, 'vault.recovery.start', jsonb_build_object('recovery', rid, 'ready_in_hours', 72));
  PERFORM public.fvault_recovery_push(p_uid, 'vr_started', md5('fvr:' || rid || ':start')::uuid, 'high');
  RETURN public.fvault_recovery_state(p_uid);
END $f$;

-- CANCEL: at any time while it is open (one click); the old passkeys stay exactly as they were
CREATE OR REPLACE FUNCTION public.fvault_recovery_cancel(p_uid uuid) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
DECLARE rid bigint;
BEGIN
  IF p_uid IS NULL THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('fvault_recovery:' || p_uid::text));
  UPDATE public.fvault_recovery SET state = 'cancelled', cancelled_at = clock_timestamp() WHERE user_id = p_uid AND state = 'open' RETURNING id INTO rid;
  IF rid IS NULL THEN RETURN jsonb_build_object('why', 'no_open_recovery'); END IF;
  PERFORM public.fvault_note(p_uid, 'vault.recovery.cancel', jsonb_build_object('recovery', rid));
  PERFORM public.fvault_recovery_push(p_uid, 'vr_cancelled', md5('fvr:' || rid || ':cancel')::uuid, 'normal');
  RETURN public.fvault_recovery_state(p_uid);
END $f$;

CREATE OR REPLACE FUNCTION public.fvault_recovery_state(p_uid uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
DECLARE r record;
BEGIN
  IF p_uid IS NULL OR NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  SELECT * INTO r FROM public.fvault_recovery WHERE user_id = p_uid ORDER BY id DESC LIMIT 1;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'ok', 'state', 'none'); END IF;
  RETURN jsonb_build_object('why', 'ok', 'state', r.state, 'started_at', r.started_at, 'ready_at', r.ready_at,
    'hours_left', CASE WHEN r.state = 'open' THEN greatest(0, ceil(extract(epoch FROM (r.ready_at - clock_timestamp())) / 3600.0))::int ELSE 0 END,
    'can_complete', r.state = 'open' AND clock_timestamp() >= r.ready_at, 'alerts_sent', r.alerts_sent);
END $f$;

-- COMPLETE: only after the 72 hours. Revokes the old vault passkeys and ends any open folder session. Never touches fvault, fvault_wrap or any ciphertext: the old key is NOT recovered, a NEW key is made with new passkeys.
CREATE OR REPLACE FUNCTION public.fvault_recovery_complete(p_uid uuid) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE r record; n integer;
BEGIN
  IF p_uid IS NULL THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('fvault_recovery:' || p_uid::text));
  SELECT * INTO r FROM public.fvault_recovery WHERE user_id = p_uid AND state = 'open' FOR UPDATE;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'no_open_recovery'); END IF;
  IF clock_timestamp() < r.ready_at THEN RETURN jsonb_build_object('why', 'not_ready', 'hours_left', ceil(extract(epoch FROM (r.ready_at - clock_timestamp())) / 3600.0)::int); END IF;
  UPDATE public.fvault_passkey SET revoked_at = clock_timestamp() WHERE user_id = p_uid AND revoked_at IS NULL;
  GET DIAGNOSTICS n = ROW_COUNT;
  UPDATE public.fvault_unlock SET used_at = clock_timestamp() WHERE user_id = p_uid AND used_at IS NULL;
  UPDATE public.fvault_recovery SET state = 'completed', completed_at = clock_timestamp() WHERE id = r.id;
  PERFORM public.fvault_note(p_uid, 'vault.recovery.complete', jsonb_build_object('recovery', r.id, 'passkeys_revoked', n));
  RETURN jsonb_build_object('why', 'ok', 'state', 'completed', 'passkeys_revoked', n);
END $f$;

-- TICK (the server calls it every pass of its phone sender): the hourly alert of every open recovery (one per hour, at most 72) and one "ready" alert after the 72 hours; both once per phone by the outbox rule
CREATE OR REPLACE FUNCTION public.fvault_recovery_tick() RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '10s' AS $f$
DECLARE r record; n integer := 0; due integer;
BEGIN
  FOR r IN SELECT * FROM public.fvault_recovery WHERE state = 'open' ORDER BY id LOOP
    due := least(72, floor(extract(epoch FROM (clock_timestamp() - r.started_at)) / 3600.0))::int;
    IF r.alerts_sent < due THEN
      UPDATE public.fvault_recovery SET alerts_sent = r.alerts_sent + 1 WHERE id = r.id;
      n := n + public.fvault_recovery_push(r.user_id, 'vr_hourly', md5('fvr:' || r.id || ':h:' || (r.alerts_sent + 1))::uuid, 'high');
    END IF;
    IF clock_timestamp() >= r.ready_at THEN n := n + public.fvault_recovery_push(r.user_id, 'vr_ready', md5('fvr:' || r.id || ':ready')::uuid, 'high'); END IF;
  END LOOP;
  RETURN n;
END $f$;

CREATE OR REPLACE FUNCTION public.fvault_recovery_audit() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '10s' AS $f$
DECLARE r record; prev bytea; breaks integer := 0; total integer := 0; u uuid := NULL;
BEGIN
  FOR r IN SELECT * FROM public.fvault_recovery ORDER BY user_id, id LOOP
    total := total + 1;
    IF u IS DISTINCT FROM r.user_id THEN u := r.user_id; prev := decode(repeat('00', 32), 'hex'); END IF;
    IF r.prev_hash <> prev OR r.row_hash <> sha256(r.prev_hash || convert_to(r.id::text || '|' || r.user_id::text || '|' || r.started_at::text || '|' || r.ready_at::text, 'UTF8')) THEN breaks := breaks + 1; END IF;
    prev := r.row_hash;
  END LOOP;
  RETURN jsonb_build_object('recoveries', total, 'chain_breaks', breaks, 'open', (SELECT count(*) FROM public.fvault_recovery WHERE state = 'open'));
END $f$;

CREATE OR REPLACE FUNCTION public.fvault_recovery_selftest() RETURNS text LANGUAGE plpgsql SET search_path = pg_catalog, public AS $t$
DECLARE uid uuid; r jsonb; ok boolean; rid bigint; vh text; wc bigint; pk bytea := decode('04', 'hex') || decode(repeat('11', 64), 'hex'); c1 bytea := decode(repeat('b1', 32), 'hex');
BEGIN
  SELECT user_id INTO uid FROM public.founder_accounts LIMIT 1;
  IF uid IS NULL THEN RETURN 'E207 selftest SKIP: founder_accounts is empty'; END IF;
  BEGIN
    -- state independent: a live founder may already own passkeys or an open recovery; both are set aside INSIDE this rolled-back block (revoke and cancel are the only moves the guards allow)
    UPDATE public.fvault_passkey SET revoked_at = clock_timestamp() WHERE user_id = uid AND revoked_at IS NULL;
    UPDATE public.fvault_recovery SET state = 'cancelled', cancelled_at = clock_timestamp() WHERE user_id = uid AND state = 'open';
    r := public.fvault_recovery_start(uid);
    IF r ->> 'why' <> 'nothing_to_recover' THEN RAISE EXCEPTION 'E207 selftest: no passkey = nothing to recover (%)', r; END IF;
    INSERT INTO public.fvault_passkey (user_id, cred_id, public_key, prf_enabled, label) VALUES (uid, c1, pk, true, 'selftest');
    vh := coalesce((SELECT string_agg(encode(row_hash, 'hex'), ',' ORDER BY id) FROM public.fvault), ''); wc := (SELECT count(*) FROM public.fvault_wrap);
    r := public.fvault_recovery_start(uid);
    IF r ->> 'state' <> 'open' OR (r ->> 'hours_left')::int <> 72 OR (r ->> 'can_complete')::boolean THEN RAISE EXCEPTION 'E207 selftest: a started recovery is open with 72 hours left (%)', r; END IF;
    IF public.fvault_recovery_start(uid) ->> 'why' <> 'already_open' THEN RAISE EXCEPTION 'E207 selftest: only one open recovery'; END IF;
    IF public.fvault_recovery_complete(uid) ->> 'why' <> 'not_ready' THEN RAISE EXCEPTION 'E207 selftest: complete before 72 hours must be refused'; END IF;
    ok := false; BEGIN UPDATE public.fvault_recovery SET state = 'completed', completed_at = clock_timestamp() WHERE user_id = uid AND state = 'open'; EXCEPTION WHEN insufficient_privilege OR check_violation THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E207 selftest: a direct early completion must be refused'; END IF;
    ok := false; BEGIN UPDATE public.fvault_recovery SET ready_at = clock_timestamp() WHERE user_id = uid AND state = 'open'; EXCEPTION WHEN insufficient_privilege OR check_violation THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E207 selftest: the 72 hours cannot be shortened'; END IF;
    ok := false; BEGIN DELETE FROM public.fvault_recovery; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E207 selftest: delete must be refused'; END IF;
    ok := false; BEGIN TRUNCATE public.fvault_recovery; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E207 selftest: truncate must be refused'; END IF;
    PERFORM public.fvault_recovery_tick();
    IF public.fvault_recovery_cancel(uid) ->> 'state' <> 'cancelled' THEN RAISE EXCEPTION 'E207 selftest: cancel'; END IF;
    IF public.fvault_recovery_cancel(uid) ->> 'why' <> 'no_open_recovery' THEN RAISE EXCEPTION 'E207 selftest: a second cancel finds nothing'; END IF;
    IF NOT EXISTS (SELECT 1 FROM public.fvault_passkey WHERE user_id = uid AND revoked_at IS NULL) THEN RAISE EXCEPTION 'E207 selftest: a cancelled recovery leaves the passkeys alone'; END IF;
    ok := false; BEGIN UPDATE public.fvault_recovery SET state = 'open', cancelled_at = NULL WHERE user_id = uid; EXCEPTION WHEN insufficient_privilege OR check_violation THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E207 selftest: a finished recovery never reopens'; END IF;
    -- a recovery whose 72 hours are over (inserted 73 hours in the past, the way the clock would have run)
    INSERT INTO public.fvault_recovery (user_id, started_at, ready_at) VALUES (uid, clock_timestamp() - interval '73 hours', clock_timestamp() - interval '1 hour') RETURNING id INTO rid;
    r := public.fvault_recovery_state(uid);
    IF NOT (r ->> 'can_complete')::boolean OR r ->> 'state' <> 'open' THEN RAISE EXCEPTION 'E207 selftest: an old recovery can be completed (%)', r; END IF;
    PERFORM public.fvault_recovery_tick();
    IF (SELECT alerts_sent FROM public.fvault_recovery WHERE id = rid) <> 1 THEN RAISE EXCEPTION 'E207 selftest: one hourly alert per tick'; END IF;
    r := public.fvault_recovery_complete(uid);
    IF r ->> 'why' <> 'ok' OR (r ->> 'passkeys_revoked')::int < 1 THEN RAISE EXCEPTION 'E207 selftest: complete after 72 hours (%)', r; END IF;
    IF EXISTS (SELECT 1 FROM public.fvault_passkey WHERE user_id = uid AND revoked_at IS NULL) THEN RAISE EXCEPTION 'E207 selftest: complete revokes every old vault passkey'; END IF;
    IF coalesce((SELECT string_agg(encode(row_hash, 'hex'), ',' ORDER BY id) FROM public.fvault), '') <> vh OR (SELECT count(*) FROM public.fvault_wrap) <> wc THEN RAISE EXCEPTION 'E207 selftest: recovery must never touch the vault or its wraps'; END IF;
    IF (public.fvault_recovery_audit() ->> 'chain_breaks')::int <> 0 THEN RAISE EXCEPTION 'E207 selftest: the recovery chain is unbroken'; END IF;
    IF public.fvault_recovery_start(uid) ->> 'why' <> 'nothing_to_recover' THEN RAISE EXCEPTION 'E207 selftest: after completion there is no passkey to recover'; END IF;
    RAISE EXCEPTION 'E207 selftest passed, rolling back' USING ERRCODE = 'P0BF2';
  EXCEPTION WHEN SQLSTATE 'P0BF2' THEN
    RETURN 'E207 selftest: ALL RULES PASSED (rows rolled back)';
  END;
END $t$;

DO $p$ BEGIN
  ALTER TABLE public.fvault_recovery ENABLE ROW LEVEL SECURITY;
  ALTER TABLE public.fvault_recovery FORCE ROW LEVEL SECURITY;
  REVOKE ALL ON public.fvault_recovery FROM PUBLIC;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN REVOKE ALL ON public.fvault_recovery FROM anon; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN REVOKE ALL ON public.fvault_recovery FROM authenticated; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN REVOKE ALL ON public.fvault_recovery FROM service_role; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'fvault_recovery' AND policyname = 'p_fvault_none') THEN
    CREATE POLICY p_fvault_none ON public.fvault_recovery FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;
REVOKE ALL ON FUNCTION public.fvault_recovery_chain(), public.fvault_recovery_guard(), public.fvault_recovery_push(uuid, text, uuid, text), public.fvault_recovery_start(uuid), public.fvault_recovery_cancel(uuid), public.fvault_recovery_state(uuid),
  public.fvault_recovery_complete(uuid), public.fvault_recovery_tick(), public.fvault_recovery_audit(), public.fvault_recovery_selftest() FROM PUBLIC;
DO $g$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    EXECUTE 'REVOKE ALL ON FUNCTION public.fvault_recovery_chain(), public.fvault_recovery_guard(), public.fvault_recovery_push(uuid, text, uuid, text), public.fvault_recovery_start(uuid), public.fvault_recovery_cancel(uuid), public.fvault_recovery_state(uuid), public.fvault_recovery_complete(uuid), public.fvault_recovery_tick(), public.fvault_recovery_audit(), public.fvault_recovery_selftest() FROM anon';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
    EXECUTE 'REVOKE ALL ON FUNCTION public.fvault_recovery_chain(), public.fvault_recovery_guard(), public.fvault_recovery_push(uuid, text, uuid, text), public.fvault_recovery_start(uuid), public.fvault_recovery_cancel(uuid), public.fvault_recovery_state(uuid), public.fvault_recovery_complete(uuid), public.fvault_recovery_tick(), public.fvault_recovery_audit(), public.fvault_recovery_selftest() FROM authenticated';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    EXECUTE 'REVOKE ALL ON FUNCTION public.fvault_recovery_chain(), public.fvault_recovery_guard(), public.fvault_recovery_push(uuid, text, uuid, text) FROM service_role';
    EXECUTE 'GRANT EXECUTE ON FUNCTION public.fvault_recovery_start(uuid), public.fvault_recovery_cancel(uuid), public.fvault_recovery_state(uuid), public.fvault_recovery_complete(uuid), public.fvault_recovery_tick(), public.fvault_recovery_audit(), public.fvault_recovery_selftest() TO service_role';
  END IF;
END $g$;
COMMENT ON TABLE public.fvault_recovery IS 'E207: the 72 hour time-locked recovery of the security vault passkeys: one row per recovery, hash chained, forward only. It never opens or changes a vault.';
