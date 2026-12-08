-- AD73 = AD01..AD72 CARRIED FORWARD (builds on AD01 desk.fadm_owner + the ledger, AD02 desk.fadm_audit + desk.fadm_ledger_kind, AD03 desk.fadm_append_only_guard, AD09 desk.fadm_runbook_staff (the one "active staff member" test), AD53 desk.bridge_append_only; every older file is untouched)
-- AD73 (phase BL-29CC1-D5C PART 3e APPLY LATER, SIDE: ADMIN DESK (RESOLUTION HUB), his 8 Dec 2026 17:52 order: the founder Settings "Apply later, roll back automatically" moulded for the Hub): THE SERVER COPY OF EVERY PERSON'S HUB SETTINGS AND THE SCHEDULED CHANGES THAT LAND ON IT.
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist AL-1..AL-7, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   1) desk.fadm_setting_key: the CLOSED list of the 21 Hub setting rows (key, kind toggle/choice/text, allowed values, safe default); a value outside it is refused. desk.fadm_setting_value: each person's server copy (the browser keeps a cache), so a change can land with the browser closed.
--   2) desk.fadm_setting_change (immutable): one scheduled change = key, value at scheduling time (from), new value (to), apply time (server clock, 1 minute to 90 days ahead), safety (none, 5 minutes, 1 hour, 24 hours), reason (8 to 300 characters), the client request id and its payload fingerprint (IETF Idempotency-Key: same id + same payload = same answer, same id + other payload = refused).
--   3) desk.fadm_setting_event (append-only, hash-chained, one writer at a time): scheduled, applied, kept, rolled_back, cancelled, skipped_changed, extended. The state of a change is its newest event.
--   4) COMMIT-CONFIRMED (OpenConfig gNMI / Junos): an applied change with a safety timer is reverted BY THE SERVER CLOCK unless the person keeps it; Keep, Cancel (cancels a waiting change or reverts an applied one now) and Extend (REPLACES the remaining timer); ONE open safety window per person.
--   5) NEVER OVERWRITES: when the change is due and the server copy no longer holds the value seen at scheduling time, it is skipped (skipped_changed), and a rollback never undoes something the person changed meanwhile.
--   6) doors for the app role: fadm_setting_put, fadm_setting_pull, fadm_setting_schedule, fadm_setting_list, fadm_setting_act, fadm_setting_tick_all (the worker); the self-audit fadm_setting_audit and fadm_setting_chain_verify. Ledger lines (counts and key only, never a value): setting.scheduled / applied / rolled_back / kept / cancelled / skipped.
-- ADVANCE-RESEARCH: [BL-29CC1-D5C 3e] record rec414: commit-confirmed semantics (OpenConfig gNMI commit-confirmed page: a client id on every action, a rollback duration, expiry reverts, Confirm and Cancel need the id, extending REPLACES the remaining timer, only ONE active commit); IETF Idempotency-Key draft 07 (same key + same payload = same result, other payload = refused); OWASP Logging (ledger line = who, what, when, no secret values).
-- SCHEMA-FIRST: read before writing: AD01 (desk.fadm_owner id, active; desk.fadm_me), AD02 (desk.fadm_audit(actor, kind, detail) writes the ledger; the ledger accepts only words on desk.fadm_ledger_kind), AD03 (desk.fadm_append_only_guard), AD09 (desk.fadm_runbook_staff(owner) = an active member of staff), AD53 (desk.bridge_append_only trigger function), AD72 (the newest file; nothing of it is touched).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD73-check.sql
-- LEDGER: setting.scheduled, setting.applied, setting.rolled_back, setting.kept, setting.cancelled, setting.skipped (key and state only).
-- WHAT IT NEVER DOES: it never calls the founder side, never stores a secret, never changes another person's setting (every door takes the actor and touches only his own rows), never lets a rollback or a scheduled change overwrite a newer change of the person.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). The app role gets only the six doors; PUBLIC gets nothing; the tables have forced RLS and the app role has no table right.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_owner') IS NULL OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL OR to_regprocedure('desk.fadm_runbook_staff(uuid)') IS NULL OR to_regprocedure('desk.fadm_append_only_guard()') IS NULL OR to_regclass('desk.fadm_ledger_kind') IS NULL THEN
    RAISE EXCEPTION 'AD73 needs AD01, AD02, AD03 and AD09 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

-- 0) LEDGER WORDS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('setting.scheduled', 'info', 'BL-29CC1-D5C 3e AD73: a Hub setting change was scheduled (key only)'),
  ('setting.applied', 'info', 'BL-29CC1-D5C 3e AD73: a scheduled Hub setting change landed (key only)'),
  ('setting.rolled_back', 'notice', 'BL-29CC1-D5C 3e AD73: a Hub setting change was undone by its safety timer or by Cancel (key only)'),
  ('setting.kept', 'info', 'BL-29CC1-D5C 3e AD73: the person kept an applied change, the safety timer ended'),
  ('setting.cancelled', 'info', 'BL-29CC1-D5C 3e AD73: a waiting change was cancelled'),
  ('setting.skipped', 'notice', 'BL-29CC1-D5C 3e AD73: a due change was skipped because the setting changed meanwhile'),
  ('ad73.selftest', 'info', 'BL-29CC1-D5C 3e AD73 selftest line')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE CLOSED LIST OF SETTINGS AND EACH PERSON'S SERVER COPY ----------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_setting_key (
  key      text PRIMARY KEY CHECK (key ~ '^[a-z_]{3,20}\.[a-z_]{3,24}$'),
  kind     text NOT NULL CHECK (kind IN ('toggle', 'choice', 'text')),
  def      text NOT NULL,
  options  text[],
  max_len  integer NOT NULL DEFAULT 60 CHECK (max_len BETWEEN 1 AND 120),
  CHECK (kind <> 'choice' OR (options IS NOT NULL AND def = ANY (options)))
);
INSERT INTO desk.fadm_setting_key (key, kind, def, options, max_len) VALUES
  ('personal.display_name', 'text', '', NULL, 60),
  ('personal.home_city', 'text', '', NULL, 60),
  ('personal.undo_send', 'choice', '30', ARRAY['0','10','30','60']::text[], 60),
  ('personal.send_check', 'toggle', '1', NULL, 60),
  ('workspace.retention', 'choice', '0', ARRAY['0','90','365','1825']::text[], 60),
  ('workspace.flag_external', 'toggle', '1', NULL, 60),
  ('appearance.text', 'choice', '100', ARRAY['100','110','125','150']::text[], 60),
  ('appearance.density', 'choice', 'comfortable', ARRAY['comfortable','compact']::text[], 60),
  ('appearance.effects', 'toggle', '1', NULL, 60),
  ('appearance.reduce', 'toggle', '0', NULL, 60),
  ('appearance.anim', 'choice', 'max', ARRAY['slow','medium','fast','max','none']::text[], 60),
  ('appearance.sidelight', 'toggle', '1', NULL, 60),
  ('appearance.ambient', 'choice', 'aurora', ARRAY['aurora','calm','none']::text[], 60),
  ('appearance.setlight', 'toggle', '1', NULL, 60),
  ('appearance.slim', 'toggle', '0', NULL, 60),
  ('appearance.listlight', 'toggle', '1', NULL, 60),
  ('appearance.focus', 'toggle', '0', NULL, 60),
  ('notifications.quiet', 'toggle', '1', NULL, 60),
  ('notifications.urgent_only', 'toggle', '0', NULL, 60),
  ('notifications.sound', 'toggle', '0', NULL, 60),
  ('privacy.trackers', 'toggle', '1', NULL, 60)
ON CONFLICT (key) DO NOTHING;

CREATE TABLE IF NOT EXISTS desk.fadm_setting_value (
  owner_id   uuid NOT NULL REFERENCES desk.fadm_owner(id),
  key        text NOT NULL REFERENCES desk.fadm_setting_key(key),
  value      text NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  PRIMARY KEY (owner_id, key)
);

-- one value, cleaned by the closed list; NULL = refused
CREATE OR REPLACE FUNCTION desk.fadm_setting_clean(p_key text, p_value text) RETURNS text LANGUAGE plpgsql STABLE SET search_path = pg_catalog, desk AS $f$
DECLARE k desk.fadm_setting_key%ROWTYPE; v text := p_value;
BEGIN
  SELECT * INTO k FROM desk.fadm_setting_key WHERE key = p_key;
  IF NOT FOUND OR v IS NULL THEN RETURN NULL; END IF;
  IF k.kind = 'toggle' THEN RETURN CASE WHEN v IN ('0', '1') THEN v END; END IF;
  IF k.kind = 'choice' THEN RETURN CASE WHEN v = ANY (k.options) THEN v END; END IF;
  IF v ~ '[[:cntrl:]]' OR length(v) > k.max_len THEN RETURN NULL; END IF;
  RETURN v;
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_setting_current(p_owner uuid, p_key text) RETURNS text LANGUAGE sql STABLE SET search_path = pg_catalog, desk AS $f$
  SELECT coalesce((SELECT v.value FROM desk.fadm_setting_value v WHERE v.owner_id = p_owner AND v.key = p_key), (SELECT k.def FROM desk.fadm_setting_key k WHERE k.key = p_key)) $f$;

-- 2) THE SCHEDULED CHANGE (immutable) AND ITS EVENTS (append-only, hash-chained) -------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_setting_change (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id    uuid NOT NULL REFERENCES desk.fadm_owner(id),
  request_id  text NOT NULL CHECK (request_id ~ '^[A-Za-z0-9_-]{16,64}$'),
  req_hash    bytea NOT NULL CHECK (length(req_hash) = 32),
  key         text NOT NULL REFERENCES desk.fadm_setting_key(key),
  from_value  text NOT NULL,
  to_value    text NOT NULL,
  apply_at    timestamptz NOT NULL,
  rollback_s  integer CHECK (rollback_s IS NULL OR rollback_s IN (300, 3600, 86400)),
  reason      text NOT NULL CHECK (length(reason) BETWEEN 8 AND 300),
  created_at  timestamptz NOT NULL DEFAULT clock_timestamp(),
  CHECK (from_value <> to_value),
  UNIQUE (owner_id, request_id)
);
CREATE INDEX IF NOT EXISTS fadm_setting_change_owner_ix ON desk.fadm_setting_change (owner_id, created_at DESC);
DROP TRIGGER IF EXISTS fadm_setting_change_ro ON desk.fadm_setting_change;
CREATE TRIGGER fadm_setting_change_ro BEFORE UPDATE OR DELETE ON desk.fadm_setting_change FOR EACH ROW EXECUTE FUNCTION desk.fadm_append_only_guard();
DROP TRIGGER IF EXISTS fadm_setting_change_tr ON desk.fadm_setting_change;
CREATE TRIGGER fadm_setting_change_tr BEFORE TRUNCATE ON desk.fadm_setting_change FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

CREATE TABLE IF NOT EXISTS desk.fadm_setting_event (
  id           bigserial PRIMARY KEY,
  change_id    uuid NOT NULL REFERENCES desk.fadm_setting_change(id),
  owner_id     uuid NOT NULL REFERENCES desk.fadm_owner(id),
  event        text NOT NULL CHECK (event IN ('scheduled', 'applied', 'kept', 'rolled_back', 'cancelled', 'skipped_changed', 'extended')),
  at           timestamptz NOT NULL DEFAULT clock_timestamp(),
  key          text NOT NULL,
  value        text,
  rollback_due timestamptz,
  detail       text NOT NULL DEFAULT '' CHECK (length(detail) <= 80),
  prev_hash    bytea NOT NULL CHECK (length(prev_hash) = 32),
  hash         bytea NOT NULL CHECK (length(hash) = 32)
);
CREATE INDEX IF NOT EXISTS fadm_setting_event_change_ix ON desk.fadm_setting_event (change_id, id DESC);
CREATE INDEX IF NOT EXISTS fadm_setting_event_owner_ix ON desk.fadm_setting_event (owner_id, id);
DROP TRIGGER IF EXISTS fadm_setting_event_ro ON desk.fadm_setting_event;
CREATE TRIGGER fadm_setting_event_ro BEFORE UPDATE OR DELETE ON desk.fadm_setting_event FOR EACH ROW EXECUTE FUNCTION desk.fadm_append_only_guard();
DROP TRIGGER IF EXISTS fadm_setting_event_tr ON desk.fadm_setting_event;
CREATE TRIGGER fadm_setting_event_tr BEFORE TRUNCATE ON desk.fadm_setting_event FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

CREATE OR REPLACE FUNCTION desk.fadm_setting_event_hash(p_change uuid, p_owner uuid, p_event text, p_at timestamptz, p_key text, p_value text, p_due timestamptz, p_detail text, p_prev bytea) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(convert_to('anexomail.desk.setting.event.v1' || chr(31) || p_change::text || chr(31) || p_owner::text || chr(31) || p_event || chr(31) ||
    ((extract(epoch FROM p_at) * 1000000)::bigint)::text || chr(31) || length(p_key)::text || ':' || p_key || chr(31) || coalesce(length(p_value)::text || ':' || p_value, '-') || chr(31) ||
    coalesce(((extract(epoch FROM p_due) * 1000000)::bigint)::text, '-') || chr(31) || length(p_detail)::text || ':' || p_detail || chr(31) || encode(p_prev, 'hex'), 'UTF8')) $f$;

CREATE OR REPLACE FUNCTION desk.fadm_setting_event_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_setting_event.chain'));   -- one writer at a time, so the chain has no fork
  SELECT e.hash INTO prev FROM desk.fadm_setting_event e ORDER BY e.id DESC LIMIT 1;
  NEW.prev_hash := coalesce(prev, sha256(convert_to('anexomail.desk.setting.event.genesis.v1', 'UTF8')));
  NEW.hash := desk.fadm_setting_event_hash(NEW.change_id, NEW.owner_id, NEW.event, NEW.at, NEW.key, NEW.value, NEW.rollback_due, NEW.detail, NEW.prev_hash);
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_setting_event_chain ON desk.fadm_setting_event;
CREATE TRIGGER fadm_setting_event_chain BEFORE INSERT ON desk.fadm_setting_event FOR EACH ROW EXECUTE FUNCTION desk.fadm_setting_event_chain();

CREATE OR REPLACE FUNCTION desk.fadm_setting_chain_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE e record; prev bytea := sha256(convert_to('anexomail.desk.setting.event.genesis.v1', 'UTF8'));
BEGIN
  FOR e IN SELECT * FROM desk.fadm_setting_event ORDER BY id LOOP
    IF e.prev_hash <> prev OR e.hash <> desk.fadm_setting_event_hash(e.change_id, e.owner_id, e.event, e.at, e.key, e.value, e.rollback_due, e.detail, e.prev_hash) THEN RETURN false; END IF;
    prev := e.hash;
  END LOOP;
  RETURN true;
END $f$;

ALTER TABLE desk.fadm_setting_key ENABLE ROW LEVEL SECURITY;    ALTER TABLE desk.fadm_setting_key FORCE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_setting_value ENABLE ROW LEVEL SECURITY;  ALTER TABLE desk.fadm_setting_value FORCE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_setting_change ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_setting_change FORCE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_setting_event ENABLE ROW LEVEL SECURITY;  ALTER TABLE desk.fadm_setting_event FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_setting_key, desk.fadm_setting_value, desk.fadm_setting_change, desk.fadm_setting_event FROM PUBLIC;
REVOKE ALL ON desk.fadm_setting_key, desk.fadm_setting_value, desk.fadm_setting_change, desk.fadm_setting_event FROM desk_app;

-- 3) THE TICK: due changes land, expired safety timers revert. Under one advisory lock; p_owner NULL = everybody (the worker), otherwise only that person (every door ticks his own rows first). -----------
CREATE OR REPLACE FUNCTION desk.fadm_setting_event_add(p_change uuid, p_owner uuid, p_event text, p_key text, p_value text, p_due timestamptz, p_detail text) RETURNS void LANGUAGE sql VOLATILE SET search_path = pg_catalog, desk AS $f$
  INSERT INTO desk.fadm_setting_event (change_id, owner_id, event, key, value, rollback_due, detail, prev_hash, hash) VALUES (p_change, p_owner, p_event, p_key, p_value, p_due, coalesce(p_detail, ''), decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex')) $f$;

CREATE OR REPLACE FUNCTION desk.fadm_setting_put_raw(p_owner uuid, p_key text, p_value text) RETURNS void LANGUAGE sql VOLATILE SET search_path = pg_catalog, desk AS $f$
  INSERT INTO desk.fadm_setting_value (owner_id, key, value, updated_at) VALUES (p_owner, p_key, p_value, clock_timestamp())
  ON CONFLICT (owner_id, key) DO UPDATE SET value = EXCLUDED.value, updated_at = EXCLUDED.updated_at $f$;

CREATE OR REPLACE FUNCTION desk.fadm_setting_tick(p_owner uuid) RETURNS integer LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
DECLARE c record; n integer := 0; cur text;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_setting.tick'));
  -- (a) due changes that are still waiting
  FOR c IN SELECT ch.* FROM desk.fadm_setting_change ch
            JOIN LATERAL (SELECT e.event FROM desk.fadm_setting_event e WHERE e.change_id = ch.id ORDER BY e.id DESC LIMIT 1) l ON true
           WHERE l.event = 'scheduled' AND ch.apply_at <= clock_timestamp() AND (p_owner IS NULL OR ch.owner_id = p_owner) ORDER BY ch.apply_at, ch.created_at LOOP
    cur := desk.fadm_setting_current(c.owner_id, c.key);
    IF cur IS DISTINCT FROM c.from_value THEN
      PERFORM desk.fadm_setting_event_add(c.id, c.owner_id, 'skipped_changed', c.key, NULL, NULL, 'changed meanwhile');
      PERFORM desk.fadm_audit(c.owner_id, 'setting.skipped', jsonb_build_object('key', c.key));
    ELSE
      PERFORM desk.fadm_setting_put_raw(c.owner_id, c.key, c.to_value);
      PERFORM desk.fadm_setting_event_add(c.id, c.owner_id, 'applied', c.key, c.to_value, CASE WHEN c.rollback_s IS NULL THEN NULL ELSE clock_timestamp() + make_interval(secs => c.rollback_s) END, '');
      PERFORM desk.fadm_audit(c.owner_id, 'setting.applied', jsonb_build_object('key', c.key, 'safety', c.rollback_s IS NOT NULL));
    END IF;
    n := n + 1;
  END LOOP;
  -- (b) applied changes whose safety timer has run out (never undoes something the person changed meanwhile)
  FOR c IN SELECT ch.*, l.rollback_due AS due FROM desk.fadm_setting_change ch
            JOIN LATERAL (SELECT e.event, e.rollback_due FROM desk.fadm_setting_event e WHERE e.change_id = ch.id ORDER BY e.id DESC LIMIT 1) l ON true
           WHERE l.event IN ('applied', 'extended') AND l.rollback_due IS NOT NULL AND l.rollback_due <= clock_timestamp() AND (p_owner IS NULL OR ch.owner_id = p_owner) ORDER BY l.rollback_due LOOP
    cur := desk.fadm_setting_current(c.owner_id, c.key);
    IF cur = c.to_value THEN
      PERFORM desk.fadm_setting_put_raw(c.owner_id, c.key, c.from_value);
      PERFORM desk.fadm_setting_event_add(c.id, c.owner_id, 'rolled_back', c.key, c.from_value, NULL, 'timer ran out');
    ELSE
      PERFORM desk.fadm_setting_event_add(c.id, c.owner_id, 'rolled_back', c.key, NULL, NULL, 'changed meanwhile, left as it is');
    END IF;
    PERFORM desk.fadm_audit(c.owner_id, 'setting.rolled_back', jsonb_build_object('key', c.key, 'why', 'timer'));
    n := n + 1;
  END LOOP;
  RETURN n;
END $f$;

-- 4) THE DOORS ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the browser writes every row it changes (so the server copy is the one the scheduled change compares against)
CREATE OR REPLACE FUNCTION desk.fadm_setting_put(p_actor uuid, p_key text, p_value text) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE v text;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  v := desk.fadm_setting_clean(p_key, p_value);
  IF v IS NULL THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF (SELECT count(*) FROM desk.fadm_setting_value WHERE owner_id = p_actor AND updated_at > clock_timestamp() - interval '1 minute') >= 120 THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  PERFORM desk.fadm_setting_tick(p_actor);
  PERFORM desk.fadm_setting_put_raw(p_actor, p_key, v);
  RETURN jsonb_build_object('ok', true);
END $f$;

-- the browser asks what happened on the server since the last event it saw
CREATE OR REPLACE FUNCTION desk.fadm_setting_pull(p_actor uuid, p_after bigint) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE ev jsonb; lastid bigint;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  IF p_after IS NULL OR p_after < 0 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  PERFORM desk.fadm_setting_tick(p_actor);
  SELECT coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'key', x.key, 'event', x.event, 'value', x.value) ORDER BY x.id), '[]'::jsonb), coalesce(max(x.id), p_after) INTO ev, lastid
    FROM (SELECT e.id, e.key, e.event, e.value FROM desk.fadm_setting_event e WHERE e.owner_id = p_actor AND e.id > p_after AND e.event IN ('applied', 'rolled_back') AND e.value IS NOT NULL ORDER BY e.id LIMIT 100) x;
  RETURN jsonb_build_object('events', ev, 'last_id', lastid, 'at', clock_timestamp());
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_setting_schedule(p_actor uuid, p_request_id text, p_key text, p_to text, p_apply_at timestamptz, p_rollback_s integer, p_reason text) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE v text; cur text; h bytea; ex desk.fadm_setting_change%ROWTYPE; id uuid; why text := btrim(coalesce(p_reason, ''));
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  IF p_request_id IS NULL OR p_request_id !~ '^[A-Za-z0-9_-]{16,64}$' THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  v := desk.fadm_setting_clean(p_key, p_to);
  IF v IS NULL OR p_apply_at IS NULL OR (p_rollback_s IS NOT NULL AND p_rollback_s NOT IN (300, 3600, 86400)) OR length(why) < 8 OR length(why) > 300 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_setting.schedule.' || p_actor::text));   -- a twin request waits and then sees the first one
  h := sha256(convert_to(p_key || chr(31) || v || chr(31) || ((extract(epoch FROM p_apply_at) * 1000)::bigint)::text || chr(31) || coalesce(p_rollback_s::text, '-') || chr(31) || why, 'UTF8'));
  SELECT * INTO ex FROM desk.fadm_setting_change WHERE owner_id = p_actor AND request_id = p_request_id;
  IF FOUND THEN
    IF ex.req_hash = h THEN RETURN jsonb_build_object('ok', true, 'id', ex.id, 'duplicate', true); END IF;
    RETURN jsonb_build_object('why', 'idempotency_conflict');   -- the same id with another payload (Idempotency-Key draft)
  END IF;
  PERFORM desk.fadm_setting_tick(p_actor);
  IF p_apply_at < clock_timestamp() + interval '1 minute' OR p_apply_at > clock_timestamp() + interval '90 days' THEN RETURN jsonb_build_object('why', 'bad_time'); END IF;
  IF (SELECT count(*) FROM desk.fadm_setting_change c WHERE c.owner_id = p_actor AND c.created_at > clock_timestamp() - interval '1 minute') >= 10 THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  cur := desk.fadm_setting_current(p_actor, p_key);
  IF cur = v THEN RETURN jsonb_build_object('why', 'same_value'); END IF;
  IF (SELECT count(*) FROM desk.fadm_setting_change c JOIN LATERAL (SELECT e.event FROM desk.fadm_setting_event e WHERE e.change_id = c.id ORDER BY e.id DESC LIMIT 1) l ON true
       WHERE c.owner_id = p_actor AND l.event = 'scheduled') >= 20 THEN RETURN jsonb_build_object('why', 'too_many'); END IF;
  IF p_rollback_s IS NOT NULL AND EXISTS (SELECT 1 FROM desk.fadm_setting_change c JOIN LATERAL (SELECT e.event, e.rollback_due FROM desk.fadm_setting_event e WHERE e.change_id = c.id ORDER BY e.id DESC LIMIT 1) l ON true
       WHERE c.owner_id = p_actor AND c.rollback_s IS NOT NULL AND (l.event = 'scheduled' OR (l.event IN ('applied', 'extended') AND l.rollback_due IS NOT NULL))) THEN RETURN jsonb_build_object('why', 'one_safety_window'); END IF;
  INSERT INTO desk.fadm_setting_change (owner_id, request_id, req_hash, key, from_value, to_value, apply_at, rollback_s, reason) VALUES (p_actor, p_request_id, h, p_key, cur, v, p_apply_at, p_rollback_s, why) RETURNING desk.fadm_setting_change.id INTO id;
  PERFORM desk.fadm_setting_event_add(id, p_actor, 'scheduled', p_key, NULL, NULL, '');
  PERFORM desk.fadm_audit(p_actor, 'setting.scheduled', jsonb_build_object('key', p_key, 'safety', p_rollback_s IS NOT NULL));
  RETURN jsonb_build_object('ok', true, 'id', id, 'duplicate', false);
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_setting_list(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  PERFORM desk.fadm_setting_tick(p_actor);
  RETURN jsonb_build_object('now', clock_timestamp(), 'items', coalesce((
    SELECT jsonb_agg(jsonb_build_object('id', c.id, 'key', c.key, 'from', c.from_value, 'to', c.to_value, 'apply_at', c.apply_at, 'safety_s', c.rollback_s, 'reason', c.reason, 'created_at', c.created_at,
             'state', l.event, 'rollback_due', CASE WHEN l.event IN ('applied', 'extended') THEN l.rollback_due END, 'at', l.at) ORDER BY c.created_at DESC)
      FROM (SELECT * FROM desk.fadm_setting_change WHERE owner_id = p_actor ORDER BY created_at DESC LIMIT 50) c
      JOIN LATERAL (SELECT e.event, e.rollback_due, e.at FROM desk.fadm_setting_event e WHERE e.change_id = c.id ORDER BY e.id DESC LIMIT 1) l ON true), '[]'::jsonb));
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_setting_act(p_actor uuid, p_id uuid, p_action text, p_extend_s integer) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE c desk.fadm_setting_change%ROWTYPE; l record; cur text;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  IF p_id IS NULL OR p_action IS NULL OR p_action NOT IN ('keep', 'cancel', 'extend') OR (p_action = 'extend' AND (p_extend_s IS NULL OR p_extend_s NOT IN (300, 3600, 86400))) THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_setting.schedule.' || p_actor::text));
  PERFORM desk.fadm_setting_tick(p_actor);
  SELECT * INTO c FROM desk.fadm_setting_change WHERE id = p_id AND owner_id = p_actor;   -- only his own
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'unknown_change'); END IF;
  SELECT e.event, e.rollback_due INTO l FROM desk.fadm_setting_event e WHERE e.change_id = c.id ORDER BY e.id DESC LIMIT 1;
  IF p_action = 'cancel' AND l.event = 'scheduled' THEN
    PERFORM desk.fadm_setting_event_add(c.id, p_actor, 'cancelled', c.key, NULL, NULL, '');
    PERFORM desk.fadm_audit(p_actor, 'setting.cancelled', jsonb_build_object('key', c.key));
    RETURN jsonb_build_object('ok', true, 'state', 'cancelled');
  END IF;
  IF l.event NOT IN ('applied', 'extended') OR l.rollback_due IS NULL THEN RETURN jsonb_build_object('why', 'not_pending'); END IF;
  IF p_action = 'keep' THEN
    PERFORM desk.fadm_setting_event_add(c.id, p_actor, 'kept', c.key, NULL, NULL, '');
    PERFORM desk.fadm_audit(p_actor, 'setting.kept', jsonb_build_object('key', c.key));
    RETURN jsonb_build_object('ok', true, 'state', 'kept');
  ELSIF p_action = 'extend' THEN
    PERFORM desk.fadm_setting_event_add(c.id, p_actor, 'extended', c.key, NULL, clock_timestamp() + make_interval(secs => p_extend_s), 'timer replaced');   -- REPLACES the remaining time, never adds
    RETURN jsonb_build_object('ok', true, 'state', 'applied');
  ELSE   -- cancel an applied change = revert it now (OpenConfig CommitCancel inside the window)
    cur := desk.fadm_setting_current(p_actor, c.key);
    IF cur = c.to_value THEN PERFORM desk.fadm_setting_put_raw(p_actor, c.key, c.from_value); END IF;
    PERFORM desk.fadm_setting_event_add(c.id, p_actor, 'rolled_back', c.key, CASE WHEN cur = c.to_value THEN c.from_value END, NULL, 'cancelled by the person');
    PERFORM desk.fadm_audit(p_actor, 'setting.rolled_back', jsonb_build_object('key', c.key, 'why', 'cancel'));
    RETURN jsonb_build_object('ok', true, 'state', 'rolled_back');
  END IF;
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_setting_tick_all() RETURNS integer LANGUAGE sql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$ SELECT desk.fadm_setting_tick(NULL) $f$;

CREATE OR REPLACE FUNCTION desk.fadm_setting_audit() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT jsonb_build_object(
    'keys', (SELECT count(*) FROM desk.fadm_setting_key),
    'chain_ok', desk.fadm_setting_chain_verify(),
    'forced_rls', (SELECT count(*) FROM pg_class c WHERE c.oid IN (to_regclass('desk.fadm_setting_key'), to_regclass('desk.fadm_setting_value'), to_regclass('desk.fadm_setting_change'), to_regclass('desk.fadm_setting_event')) AND c.relrowsecurity AND c.relforcerowsecurity),
    'overdue', (SELECT count(*) FROM desk.fadm_setting_change ch JOIN LATERAL (SELECT e.event FROM desk.fadm_setting_event e WHERE e.change_id = ch.id ORDER BY e.id DESC LIMIT 1) l ON true WHERE l.event = 'scheduled' AND ch.apply_at < clock_timestamp() - interval '2 minutes')) $f$;

-- 5) GRANTS: the app role gets exactly the doors; every inner function is closed ---------------------------------------------------------------------------------------------------------------------------
REVOKE ALL ON FUNCTION desk.fadm_setting_clean(text,text), desk.fadm_setting_current(uuid,text), desk.fadm_setting_event_hash(uuid,uuid,text,timestamptz,text,text,timestamptz,text,bytea), desk.fadm_setting_event_chain(), desk.fadm_setting_chain_verify(),
  desk.fadm_setting_event_add(uuid,uuid,text,text,text,timestamptz,text), desk.fadm_setting_put_raw(uuid,text,text), desk.fadm_setting_tick(uuid), desk.fadm_setting_put(uuid,text,text), desk.fadm_setting_pull(uuid,bigint),
  desk.fadm_setting_schedule(uuid,text,text,text,timestamptz,integer,text), desk.fadm_setting_list(uuid), desk.fadm_setting_act(uuid,uuid,text,integer), desk.fadm_setting_tick_all(), desk.fadm_setting_audit() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.fadm_setting_clean(text,text), desk.fadm_setting_current(uuid,text), desk.fadm_setting_event_hash(uuid,uuid,text,timestamptz,text,text,timestamptz,text,bytea), desk.fadm_setting_event_chain(), desk.fadm_setting_chain_verify(),
  desk.fadm_setting_event_add(uuid,uuid,text,text,text,timestamptz,text), desk.fadm_setting_put_raw(uuid,text,text), desk.fadm_setting_tick(uuid), desk.fadm_setting_audit() FROM desk_app;
GRANT EXECUTE ON FUNCTION desk.fadm_setting_put(uuid,text,text), desk.fadm_setting_pull(uuid,bigint), desk.fadm_setting_schedule(uuid,text,text,text,timestamptz,integer,text), desk.fadm_setting_list(uuid), desk.fadm_setting_act(uuid,uuid,text,integer), desk.fadm_setting_tick_all() TO desk_app;

-- SELFTEST (rolled back; P0BFB = success) -------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad73_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD73 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE sfx text := replace(gen_random_uuid()::text, '-', ''); a uuid; b uuid; r jsonb; cid uuid; cid2 uuid; n integer; t1 timestamptz; h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RoYXNo';
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a73-' || sfx || '@selftest.invalid', 'Selftest A', 'agent', NULL, true, 'active', true) RETURNING id INTO a;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('b73-' || sfx || '@selftest.invalid', 'Selftest B', 'agent', NULL, true, 'active', true) RETURNING id INTO b;
  PERFORM pg_temp.ad73_ok((SELECT count(*) FROM desk.fadm_setting_key) = 21, 'the closed list holds the 21 Hub rows');
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_clean('appearance.anim', 'fast') = 'fast' AND desk.fadm_setting_clean('appearance.anim', 'warp') IS NULL AND desk.fadm_setting_clean('appearance.slim', '1') = '1' AND desk.fadm_setting_clean('appearance.slim', 'yes') IS NULL AND desk.fadm_setting_clean('nosuch.key', '1') IS NULL, 'a value outside the closed list is refused');
  r := desk.fadm_setting_put(a, 'appearance.slim', '1');
  PERFORM pg_temp.ad73_ok(r ->> 'ok' = 'true' AND desk.fadm_setting_current(a, 'appearance.slim') = '1' AND desk.fadm_setting_current(b, 'appearance.slim') = '0', 'the server copy is per person');
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_put(a, 'appearance.slim', 'maybe') ->> 'why' = 'bad_input', 'a bad value is refused by the door');
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_put(gen_random_uuid(), 'appearance.slim', '1') IS NULL, 'a stranger gets nothing');
  -- schedule
  t1 := clock_timestamp() + interval '2 hours';
  r := desk.fadm_setting_schedule(a, 'req73-aaaaaaaaaaaa' || sfx, 'appearance.ambient', 'calm', t1, 300, 'Quieter glow for the night shift');
  PERFORM pg_temp.ad73_ok((r ->> 'ok')::boolean AND NOT (r ->> 'duplicate')::boolean, 'a change is scheduled'); cid := (r ->> 'id')::uuid;
  r := desk.fadm_setting_schedule(a, 'req73-aaaaaaaaaaaa' || sfx, 'appearance.ambient', 'calm', t1, 300, 'Quieter glow for the night shift');
  PERFORM pg_temp.ad73_ok((r ->> 'duplicate')::boolean AND (r ->> 'id')::uuid = cid AND (SELECT count(*) FROM desk.fadm_setting_change WHERE owner_id = a) = 1, 'the same request id and payload = the same answer, no second row');
  r := desk.fadm_setting_schedule(a, 'req73-aaaaaaaaaaaa' || sfx, 'appearance.ambient', 'none', t1, 300, 'Quieter glow for the night shift');
  PERFORM pg_temp.ad73_ok(r ->> 'why' = 'idempotency_conflict', 'the same request id with another payload is refused');
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_schedule(a, 'req73-bbbbbbbbbbbb' || sfx, 'appearance.density', 'compact', clock_timestamp() + interval '3 hours', 3600, 'Second safety window not allowed') ->> 'why' = 'one_safety_window', 'only ONE open safety window per person');
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_schedule(a, 'req73-cccccccccccc' || sfx, 'appearance.density', 'compact', clock_timestamp() + interval '30 seconds', NULL, 'Too soon to schedule') ->> 'why' = 'bad_time', 'less than a minute ahead is refused');
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_schedule(a, 'req73-dddddddddddd' || sfx, 'appearance.density', 'compact', clock_timestamp() + interval '91 days', NULL, 'Too far ahead to schedule') ->> 'why' = 'bad_time', 'more than 90 days ahead is refused');
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_schedule(a, 'req73-eeeeeeeeeeee' || sfx, 'appearance.density', 'compact', clock_timestamp() + interval '3 hours', NULL, 'short') ->> 'why' = 'bad_input', 'a reason under 8 characters is refused');
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_schedule(a, 'req73-ffffffffffff' || sfx, 'appearance.slim', '1', clock_timestamp() + interval '3 hours', NULL, 'Already the value now') ->> 'why' = 'same_value', 'a change to the value already held is refused');
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_act(b, cid, 'cancel', NULL) ->> 'why' = 'unknown_change', 'nobody else can touch his change');
  -- apply on the clock: move the apply time into the past the only way a test can (installer rights inside the file; the table is append-only for everybody else)
  ALTER TABLE desk.fadm_setting_change DISABLE TRIGGER fadm_setting_change_ro;
  UPDATE desk.fadm_setting_change SET apply_at = clock_timestamp() - interval '1 second' WHERE id = cid;
  ALTER TABLE desk.fadm_setting_change ENABLE TRIGGER fadm_setting_change_ro;
  r := desk.fadm_setting_list(a);
  PERFORM pg_temp.ad73_ok((r -> 'items' -> 0 ->> 'state') = 'applied' AND desk.fadm_setting_current(a, 'appearance.ambient') = 'calm' AND (r -> 'items' -> 0 ->> 'rollback_due') IS NOT NULL, 'a due change lands and its safety timer starts');
  r := desk.fadm_setting_pull(a, 0);
  PERFORM pg_temp.ad73_ok(jsonb_array_length(r -> 'events') = 1 AND (r -> 'events' -> 0 ->> 'value') = 'calm' AND (r -> 'events' -> 0 ->> 'key') = 'appearance.ambient', 'the browser pull carries the landed value');
  PERFORM pg_temp.ad73_ok(jsonb_array_length(desk.fadm_setting_pull(a, (r ->> 'last_id')::bigint) -> 'events') = 0, 'a second pull after the last id is empty');
  -- extend REPLACES the remaining timer
  r := desk.fadm_setting_act(a, cid, 'extend', 86400);
  PERFORM pg_temp.ad73_ok(r ->> 'ok' = 'true' AND (SELECT rollback_due FROM desk.fadm_setting_event WHERE change_id = cid ORDER BY id DESC LIMIT 1) > clock_timestamp() + interval '23 hours', 'extend replaces the remaining timer');
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_act(a, cid, 'extend', 77) ->> 'why' = 'bad_input', 'a timer length outside the list is refused');
  -- the timer runs out on the server clock and puts the value back
  INSERT INTO desk.fadm_setting_event (change_id, owner_id, event, key, rollback_due, detail, prev_hash, hash) VALUES (cid, a, 'extended', 'appearance.ambient', clock_timestamp() - interval '1 second', 'test clock', decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));
  r := desk.fadm_setting_list(a);
  PERFORM pg_temp.ad73_ok((r -> 'items' -> 0 ->> 'state') = 'rolled_back' AND desk.fadm_setting_current(a, 'appearance.ambient') = 'aurora', 'an unconfirmed change is reverted by the server clock');
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_act(a, cid, 'keep', NULL) ->> 'why' = 'not_pending', 'Keep after the revert is refused');
  -- keep
  r := desk.fadm_setting_schedule(a, 'req73-gggggggggggg' || sfx, 'appearance.density', 'compact', clock_timestamp() + interval '2 hours', 300, 'Compact lists for the shift'); cid2 := (r ->> 'id')::uuid;
  PERFORM pg_temp.ad73_ok((r ->> 'ok')::boolean, 'a new change is allowed once the window is closed');
  ALTER TABLE desk.fadm_setting_change DISABLE TRIGGER fadm_setting_change_ro; UPDATE desk.fadm_setting_change SET apply_at = clock_timestamp() - interval '1 second' WHERE id = cid2; ALTER TABLE desk.fadm_setting_change ENABLE TRIGGER fadm_setting_change_ro;
  PERFORM desk.fadm_setting_list(a);
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_act(a, cid2, 'keep', NULL) ->> 'state' = 'kept' AND desk.fadm_setting_current(a, 'appearance.density') = 'compact', 'Keep ends the safety timer and the value stays');
  -- never overwrites a newer change of the person
  r := desk.fadm_setting_schedule(a, 'req73-hhhhhhhhhhhh' || sfx, 'appearance.effects', '0', clock_timestamp() + interval '2 hours', NULL, 'Effects off after lunch'); cid := (r ->> 'id')::uuid;
  PERFORM desk.fadm_setting_put(a, 'appearance.effects', '0'); PERFORM desk.fadm_setting_put(a, 'appearance.effects', '1');
  PERFORM desk.fadm_setting_put_raw(a, 'appearance.effects', '0');   -- the person changed it meanwhile
  ALTER TABLE desk.fadm_setting_change DISABLE TRIGGER fadm_setting_change_ro; UPDATE desk.fadm_setting_change SET apply_at = clock_timestamp() - interval '1 second' WHERE id = cid; ALTER TABLE desk.fadm_setting_change ENABLE TRIGGER fadm_setting_change_ro;
  PERFORM desk.fadm_setting_list(a);
  PERFORM pg_temp.ad73_ok((SELECT event FROM desk.fadm_setting_event WHERE change_id = cid ORDER BY id DESC LIMIT 1) = 'skipped_changed', 'a due change never overwrites a newer change of the person');
  -- cancel a waiting change
  r := desk.fadm_setting_schedule(a, 'req73-iiiiiiiiiiii' || sfx, 'appearance.reduce', '1', clock_timestamp() + interval '5 hours', NULL, 'Reduce motion later today'); cid := (r ->> 'id')::uuid;
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_act(a, cid, 'cancel', NULL) ->> 'state' = 'cancelled' AND desk.fadm_setting_current(a, 'appearance.reduce') = '0', 'Cancel stops a waiting change');
  -- ledger, chain, privileges, forced RLS
  PERFORM pg_temp.ad73_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind IN ('setting.scheduled', 'setting.applied', 'setting.kept', 'setting.rolled_back', 'setting.cancelled', 'setting.skipped') AND ts > clock_timestamp() - interval '1 minute') >= 6
    AND NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind LIKE 'setting.%' AND detail::text ~* '(Quieter|calm|compact)'), 'every step leaves a ledger line with the key only, never a value');
  PERFORM pg_temp.ad73_ok(desk.fadm_setting_chain_verify() AND desk.fadm_ledger_verify(), 'the event chain and the ledger recompute');
  n := (SELECT count(*) FROM desk.fadm_setting_event);
  BEGIN UPDATE desk.fadm_setting_event SET detail = 'x'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD73 selftest: an event line was changed'; END IF; END;
  BEGIN DELETE FROM desk.fadm_setting_change; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD73 selftest: a scheduled change was deleted'; END IF; END;
  BEGIN INSERT INTO desk.fadm_setting_value (owner_id, key, value) VALUES (a, 'no.suchkey', '1'); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN foreign_key_violation THEN NULL; END;
  PERFORM pg_temp.ad73_ok((SELECT count(*) FROM desk.fadm_setting_event) = n, 'event lines can not be changed or removed');
  PERFORM pg_temp.ad73_ok(NOT has_function_privilege('public', 'desk.fadm_setting_schedule(uuid,text,text,text,timestamptz,integer,text)', 'EXECUTE') AND NOT has_table_privilege('desk_app', 'desk.fadm_setting_value', 'INSERT') AND NOT has_function_privilege('desk_app', 'desk.fadm_setting_tick(uuid)', 'EXECUTE'), 'PUBLIC and the app role have no direct right');
  PERFORM pg_temp.ad73_ok((desk.fadm_setting_audit() ->> 'forced_rls')::int = 4 AND (desk.fadm_setting_audit() ->> 'chain_ok')::boolean, 'the self-audit door answers whole');
  RAISE EXCEPTION 'AD73 selftest passed, rolling back' USING ERRCODE = 'P0BFB';
EXCEPTION WHEN SQLSTATE 'P0BFB' THEN RAISE NOTICE 'AD73 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
