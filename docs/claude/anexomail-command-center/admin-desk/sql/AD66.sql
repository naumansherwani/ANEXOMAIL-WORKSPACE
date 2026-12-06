-- SCHEMA-FIRST: AD01, AD02, AD03, AD50, AD52, AD53, AD61, AD62, AD63 (read before writing; none of them is edited)
-- ADVANCE-RESEARCH: [BL-R3A0-MIGRATE MIG-23 REMOVAL FINAL PROCESS FR-6] NIST SP 800-63B-4 sec. 4.5 Invalidation (read from the page pages.nist.gov/800-63-4/sp800-63b/events): invalidation is the removal of the binding between an authenticator and the account; it is done promptly when the binding is no longer wanted; the subscriber should be notified; sec. 4.1: the provider keeps the date and time of lifecycle events. WebAuthn: a credential is bound to its RP ID, so a credential of a name that is no longer served can never be used again and is only a risk if the name ever comes back. RFC 9162 style append-only, hash-chained record; PostgreSQL: a table law (trigger) holds even when a program is wrong; advisory lock = one writer; as-of read from the record.
-- AD66 = AD01..AD65 CARRIED FORWARD (builds on AD61 desk.fadm_host, desk.fadm_host_state, desk.fadm_key_transfer, desk.fadm_key_transfer_event, AD02/AD50 desk.fadm_passkey with revoked_at, AD53 desk.bridge_append_only, AD03 desk.fadm_alert_raise). None of them is edited.
-- AD66 (phase BL-R3A0-MIGRATE DOMAIN, MIG-23 REMOVAL FINAL PROCESS, checklist line FR-6, SIDE: ADMIN DESK, RESOLUTION HUB): A HUB NAME IS RETIRED FOR EVER; ITS SECURITY KEYS ARE INVALIDATED, NEVER DELETED.
-- =====================================================================================================================================================================================================
-- WHY (his order of 6 Dec 2026): the old Hub name is ended for ever. The security keys that were made at the old name are still LIVE rows in desk.fadm_passkey. They cannot be used at the new name (RP ID), but while
--   they are live they count as keys of the account, and if the old name were ever served again they would open the Security Vault. A retired name must take no key, no transfer grant and no served-name record again.
-- WHAT IT ADDS: desk.fadm_host_retired (append-only, hash-chained, forced RLS: one row per retired name: name, why, how many keys were invalidated, how many open grants were closed, the served name at that time);
--   desk.fadm_host_retire (the ONE door, installer only: refuses the served name, refuses while an active account would be left with fewer than two keys at the served name, invalidates every live key of the name
--   (revoked_at, the AD02 way; no row is deleted), closes every open transfer grant that names it, one high ledger line host.retired and one high alert); desk.fadm_host_is_retired (as-of read);
--   A TABLE LAW (trigger desk.fadm_host_retired_guard on three tables): no new key, no transfer grant and no served or legacy record for a retired name; desk.fadm_host_retire_status and desk.fadm_host_retire_audit.
--   At install: when the Hub serves commandcenteros.anexomail.com, the old name admindesk.anexomail.com is retired through the door (idempotent; on a database that still serves the old name nothing is retired).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD66-check.sql
-- WHAT IT NEVER DOES: it never deletes a key, a grant, a session or a ledger row; it never touches a key of the served name; it never reads a secret; no data of the founder or the awam database.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); no door of this file is granted to desk_app or PUBLIC. RULE 52 COMBO: S=yes M=N/A L=yes.
-- CLOSED OUTCOME WORDS: retired, already_done, bad_input, unknown_host, still_served, keys_needed.
-- HONEST LIMITS: after a name is retired the database refuses to record it as served or legacy again, so a rollback to that name is no longer possible (that is his order: the old name ends for ever); the notice of the invalidation is the high alert on the Hub alert board, not a second channel.
DO $pf$ BEGIN
  IF to_regclass('desk.fadm_host') IS NULL OR to_regclass('desk.fadm_host_state') IS NULL OR to_regclass('desk.fadm_key_transfer') IS NULL OR to_regprocedure('desk.fadm_host_served()') IS NULL
     OR to_regprocedure('desk.bridge_append_only()') IS NULL OR to_regprocedure('desk.fadm_alert_raise(text,text,text,uuid,jsonb,text)') IS NULL OR to_regprocedure('desk.fadm_key_transfer_log(bigint,uuid,text,text)') IS NULL
     OR to_regclass('desk.fadm_owner_email_change') IS NULL THEN
    RAISE EXCEPTION 'AD66 needs AD01, AD02, AD03, AD53, AD61 and AD65 first' USING ERRCODE = 'P0C34';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('host.retired', 'high', 'BL-R3A0-MIGRATE AD66: a Hub name was retired for ever; its security keys were invalidated (counts and names only, never a key)')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE RECORD (append-only, hash-chained, forced RLS) --------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_host_retired (
  seq           bigint PRIMARY KEY CHECK (seq >= 1),
  name          text   NOT NULL UNIQUE REFERENCES desk.fadm_host (name),          -- a name is retired once
  why           text   NOT NULL CHECK (length(why) BETWEEN 3 AND 200),
  keys_revoked  integer NOT NULL CHECK (keys_revoked >= 0),
  grants_closed integer NOT NULL CHECK (grants_closed >= 0),
  served_then   text   NOT NULL REFERENCES desk.fadm_host (name),
  at            timestamptz NOT NULL,
  prev_hash     bytea  NOT NULL CHECK (octet_length(prev_hash) = 32),
  hash          bytea  NOT NULL UNIQUE CHECK (octet_length(hash) = 32),
  CHECK (served_then <> name)
);
CREATE OR REPLACE FUNCTION desk.fadm_host_retired_hash(p_prev bytea, p_seq bigint, p_name text, p_why text, p_keys integer, p_grants integer, p_served text, p_at timestamptz) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(convert_to('desk.host_retired.v1', 'UTF8') || p_prev || int8send(p_seq)                                                       -- domain-separated, length-prefixed
    || int4send(octet_length(convert_to(p_name, 'UTF8'))) || convert_to(p_name, 'UTF8') || int4send(octet_length(convert_to(p_why, 'UTF8'))) || convert_to(p_why, 'UTF8')
    || int4send(p_keys) || int4send(p_grants) || int4send(octet_length(convert_to(p_served, 'UTF8'))) || convert_to(p_served, 'UTF8')
    || convert_to(to_char(p_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), 'UTF8'))
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_host_retired_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE p bytea; n bigint;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_host_retired'));          -- one writer at a time: the chain never forks
  SELECT seq, hash INTO n, p FROM desk.fadm_host_retired ORDER BY seq DESC LIMIT 1;
  NEW.seq := coalesce(n, 0) + 1; NEW.prev_hash := coalesce(p, sha256(convert_to('desk.host_retired.genesis.v1', 'UTF8'))); NEW.at := clock_timestamp();
  NEW.hash := desk.fadm_host_retired_hash(NEW.prev_hash, NEW.seq, NEW.name, NEW.why, NEW.keys_revoked, NEW.grants_closed, NEW.served_then, NEW.at);
  RETURN NEW;
END $f$;
DO $tg$ BEGIN
  DROP TRIGGER IF EXISTS host_retired_ch ON desk.fadm_host_retired; CREATE TRIGGER host_retired_ch BEFORE INSERT ON desk.fadm_host_retired FOR EACH ROW EXECUTE FUNCTION desk.fadm_host_retired_chain();
  DROP TRIGGER IF EXISTS host_retired_ro ON desk.fadm_host_retired; CREATE TRIGGER host_retired_ro BEFORE UPDATE OR DELETE ON desk.fadm_host_retired FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
  DROP TRIGGER IF EXISTS host_retired_tr ON desk.fadm_host_retired; CREATE TRIGGER host_retired_tr BEFORE TRUNCATE ON desk.fadm_host_retired FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();
  ALTER TABLE desk.fadm_host_retired ENABLE ROW LEVEL SECURITY;
  ALTER TABLE desk.fadm_host_retired FORCE ROW LEVEL SECURITY;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_host_retired' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_host_retired FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $tg$;
REVOKE ALL ON desk.fadm_host_retired FROM PUBLIC;
REVOKE ALL ON desk.fadm_host_retired FROM desk_app;

-- 2) AS-OF READ: was this name retired (now, or at a past time) ------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_host_is_retired(p_name text, p_as_of timestamptz DEFAULT NULL) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT EXISTS (SELECT 1 FROM desk.fadm_host_retired r WHERE r.name = p_name AND r.at <= coalesce(p_as_of, clock_timestamp()))
$f$;

-- 3) THE TABLE LAW: a retired name takes no new key, no transfer grant and no served or legacy record ---------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_host_retired_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN
  IF TG_TABLE_NAME = 'fadm_passkey' THEN
    IF NEW.revoked_at IS NULL AND EXISTS (SELECT 1 FROM desk.fadm_host_retired r WHERE r.name = NEW.rp_id) THEN
      RAISE EXCEPTION 'this Hub name is retired: it takes no security key' USING ERRCODE = 'check_violation';
    END IF;
  ELSIF TG_TABLE_NAME = 'fadm_key_transfer' THEN
    IF EXISTS (SELECT 1 FROM desk.fadm_host_retired r WHERE r.name IN (NEW.from_host, NEW.to_host)) THEN
      RAISE EXCEPTION 'this Hub name is retired: no key transfer names it' USING ERRCODE = 'check_violation';
    END IF;
  ELSIF TG_TABLE_NAME = 'fadm_host_state' THEN
    IF EXISTS (SELECT 1 FROM desk.fadm_host_retired r WHERE r.name = NEW.served OR r.name = NEW.legacy) THEN
      RAISE EXCEPTION 'this Hub name is retired: it is never served or redirected again' USING ERRCODE = 'check_violation';
    END IF;
  END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_host_retired_pk ON desk.fadm_passkey;
CREATE TRIGGER fadm_host_retired_pk BEFORE INSERT ON desk.fadm_passkey FOR EACH ROW EXECUTE FUNCTION desk.fadm_host_retired_guard();
DROP TRIGGER IF EXISTS fadm_host_retired_kt ON desk.fadm_key_transfer;
CREATE TRIGGER fadm_host_retired_kt BEFORE INSERT ON desk.fadm_key_transfer FOR EACH ROW EXECUTE FUNCTION desk.fadm_host_retired_guard();
DROP TRIGGER IF EXISTS fadm_host_retired_hs ON desk.fadm_host_state;
CREATE TRIGGER fadm_host_retired_hs BEFORE INSERT ON desk.fadm_host_state FOR EACH ROW EXECUTE FUNCTION desk.fadm_host_retired_guard();

-- 4) THE ONE DOOR (installer only) ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_host_retire(p_name text, p_why text DEFAULT 'the Hub name was ended for ever by the Chairman') RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' SET lock_timeout = '5s' AS $f$
DECLARE srv text; k integer := 0; g integer := 0; t record; w text := left(btrim(coalesce(p_why, '')), 200);
BEGIN
  IF p_name IS NULL OR length(w) < 3 THEN RETURN jsonb_build_object('ok', false, 'why', 'bad_input'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_host_retire'));                                   -- two runs at the same moment: the second waits and then answers already_done
  IF EXISTS (SELECT 1 FROM desk.fadm_host_retired WHERE name = p_name) THEN RETURN jsonb_build_object('ok', true, 'why', 'already_done'); END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_host WHERE name = p_name) THEN RETURN jsonb_build_object('ok', false, 'why', 'unknown_host'); END IF;
  srv := desk.fadm_host_served();
  IF srv = p_name THEN RETURN jsonb_build_object('ok', false, 'why', 'still_served'); END IF;      -- the name the Hub lives at is never retired
  -- nobody is locked out: every ACTIVE account that still has a live key at this name must already hold two live keys at the served name
  IF EXISTS (SELECT 1 FROM desk.fadm_owner o WHERE o.status = 'active'
               AND EXISTS (SELECT 1 FROM desk.fadm_passkey p WHERE p.owner_id = o.id AND p.rp_id = p_name AND p.revoked_at IS NULL)
               AND (SELECT count(*) FROM desk.fadm_passkey p WHERE p.owner_id = o.id AND p.rp_id = srv AND p.revoked_at IS NULL) < 2) THEN
    RETURN jsonb_build_object('ok', false, 'why', 'keys_needed');
  END IF;
  -- open transfer grants that name it are closed (never deleted), each with its own chained event
  FOR t IN UPDATE desk.fadm_key_transfer SET closed_at = clock_timestamp(), closed_how = 'cancelled' WHERE closed_at IS NULL AND (from_host = p_name OR to_host = p_name) RETURNING id, owner_id LOOP
    PERFORM desk.fadm_key_transfer_log(t.id, t.owner_id, 'cancelled', 'host_retired'); g := g + 1;
  END LOOP;
  -- the keys of the name are invalidated the AD02 way (revoked_at); the rows stay as history
  UPDATE desk.fadm_passkey SET revoked_at = clock_timestamp() WHERE rp_id = p_name AND revoked_at IS NULL;
  GET DIAGNOSTICS k = ROW_COUNT;
  INSERT INTO desk.fadm_host_retired (seq, name, why, keys_revoked, grants_closed, served_then, at, prev_hash, hash) VALUES (1, p_name, w, k, g, srv, now(), sha256('x'::bytea), sha256(convert_to(p_name, 'UTF8')));
  INSERT INTO desk.fadm_ledger (actor, kind, detail) VALUES (NULL, 'host.retired', jsonb_build_object('name', p_name, 'served', srv, 'keys_revoked', k, 'grants_closed', g));
  PERFORM desk.fadm_alert_raise('security', 'high', 'host.retired', NULL, jsonb_build_object('name', p_name, 'keys_revoked', k), 'host.retired:' || p_name);
  RETURN jsonb_build_object('ok', true, 'why', 'retired', 'keys_revoked', k, 'grants_closed', g, 'served', srv);
END $f$;

-- 5) STATUS + SELF-AUDIT ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_host_retire_status() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT jsonb_build_object('served', desk.fadm_host_served(),
    'retired', coalesce((SELECT jsonb_agg(jsonb_build_object('name', r.name, 'at', r.at, 'keys_revoked', r.keys_revoked, 'grants_closed', r.grants_closed) ORDER BY r.seq) FROM desk.fadm_host_retired r), '[]'::jsonb),
    'live_keys_on_retired', (SELECT count(*) FROM desk.fadm_passkey p WHERE p.revoked_at IS NULL AND EXISTS (SELECT 1 FROM desk.fadm_host_retired r WHERE r.name = p.rp_id)))
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_host_retire_audit() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE r record; p bytea := sha256(convert_to('desk.host_retired.genesis.v1', 'UTF8')); n bigint := 0; bad int := 0;
BEGIN
  FOR r IN SELECT * FROM desk.fadm_host_retired ORDER BY seq LOOP
    n := n + 1;
    IF r.seq <> n OR r.prev_hash <> p OR r.hash <> desk.fadm_host_retired_hash(r.prev_hash, r.seq, r.name, r.why, r.keys_revoked, r.grants_closed, r.served_then, r.at) THEN bad := bad + 1; END IF;
    p := r.hash;
  END LOOP;
  bad := bad + (SELECT count(*) FROM desk.fadm_passkey k WHERE k.revoked_at IS NULL AND EXISTS (SELECT 1 FROM desk.fadm_host_retired x WHERE x.name = k.rp_id));                       -- no live key at a retired name
  bad := bad + (SELECT count(*) FROM desk.fadm_key_transfer g WHERE g.closed_at IS NULL AND EXISTS (SELECT 1 FROM desk.fadm_host_retired x WHERE x.name IN (g.from_host, g.to_host)));  -- no open grant names one
  bad := bad + (SELECT count(*) FROM desk.fadm_host_retired x WHERE x.name = desk.fadm_host_served());                                                                               -- the served name is never retired
  RETURN jsonb_build_object('ok', bad = 0, 'rows', n, 'bad', bad);
END $f$;

REVOKE ALL ON FUNCTION desk.fadm_host_retire(text,text), desk.fadm_host_is_retired(text,timestamptz), desk.fadm_host_retire_status(), desk.fadm_host_retire_audit(),
  desk.fadm_host_retired_hash(bytea,bigint,text,text,integer,integer,text,timestamptz), desk.fadm_host_retired_chain(), desk.fadm_host_retired_guard() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.fadm_host_retire(text,text), desk.fadm_host_is_retired(text,timestamptz), desk.fadm_host_retire_status(), desk.fadm_host_retire_audit() FROM desk_app;   -- installer only
DO $g$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN REVOKE ALL ON FUNCTION desk.fadm_host_retire(text,text), desk.fadm_host_retire_status(), desk.fadm_host_retire_audit() FROM anon; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN REVOKE ALL ON FUNCTION desk.fadm_host_retire(text,text), desk.fadm_host_retire_status(), desk.fadm_host_retire_audit() FROM authenticated; END IF;
END $g$;

-- 6) SELFTEST (rolls back; two test names, so it runs the same on a database that serves the old or the new name) -------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad66_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD66 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE sfx text := substr(replace(gen_random_uuid()::text, '-', ''), 1, 10); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  hn1 text; hn2 text; o uuid; o2 uuid; o3 uuid; th bytea; pub bytea := decode('04' || repeat('22', 64), 'hex'); k1 uuid; k2 uuid; k3 uuid; t1 bigint; t2 bigint; t3 bigint;
  r jsonb; sec text; ch text; t0 timestamptz; failed boolean;
BEGIN
  hn1 := 'st66a' || sfx || '.anexomail.com'; hn2 := 'st66b' || sfx || '.anexomail.com'; th := sha256(convert_to('t66-' || sfx, 'UTF8'));
  INSERT INTO desk.fadm_host (name, since, note, row_sha256) VALUES (hn1, 'AD66', 'selftest name one', '\x00'), (hn2, 'AD66', 'selftest name two', '\x00');
  PERFORM pg_temp.ad66_ok(desk.fadm_host_observe(hn1, NULL, 'installer') = 'ok', 'the selftest can serve its first test name');
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o66-' || sfx || '@selftest.invalid', 'AD66 Chairman', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('p66-' || sfx || '@selftest.invalid', 'AD66 Second', 'owner', h, 'active', true) RETURNING id INTO o2;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('q66-' || sfx || '@selftest.invalid', 'AD66 Third', 'owner', h, 'active', true) RETURNING id INTO o3;
  INSERT INTO desk.fadm_session (owner_id, token_hash, expires_at) VALUES (o, th, now() + interval '1 hour');
  INSERT INTO desk.fadm_passkey (owner_id, cred_id, public_key, rp_id) VALUES (o, sha256(convert_to('c1' || sfx, 'UTF8')), pub, hn1) RETURNING id INTO k1;
  INSERT INTO desk.fadm_passkey (owner_id, cred_id, public_key, rp_id) VALUES (o2, sha256(convert_to('c2' || sfx, 'UTF8')), pub, hn1) RETURNING id INTO k2;
  -- the account moves to the second test name the real way: a grant with a burned touch and an open vault, then the switch, then two keys there
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k1, clock_timestamp() + interval '50 seconds') RETURNING id INTO t1;
  INSERT INTO desk.fadm_vault_open (owner_id, session_hash, touch_id, expires_at) VALUES (o, th, t1, clock_timestamp() + interval '4 minutes');
  r := desk.fadm_key_transfer_issue_touch(o, t1, th, hn2);
  PERFORM pg_temp.ad66_ok(r ->> 'why' = 'ok', 'the selftest grant is made (' || coalesce(r ->> 'why', 'null') || ')'); sec := r ->> 'secret';
  PERFORM pg_temp.ad66_ok(desk.fadm_host_observe(hn2, hn1, 'installer') = 'ok', 'the selftest switch is accepted');
  ch := (desk.passkey_challenge(o, 'register') ->> 'challenge');
  r := desk.fadm_key_transfer_enrol(o, sec, th, sha256(convert_to('c3' || sfx, 'UTF8')), pub, true, 'first key at the new test name', ch);
  PERFORM pg_temp.ad66_ok(r ->> 'why' = 'ok', 'the first key at the new test name is bound (' || coalesce(r ->> 'why', 'null') || ')');
  -- refusals before anything is retired
  PERFORM pg_temp.ad66_ok(desk.fadm_host_retire(hn2) ->> 'why' = 'still_served', 'the served name is never retired');
  PERFORM pg_temp.ad66_ok(desk.fadm_host_retire('nowhere-' || sfx || '.anexomail.com') ->> 'why' = 'unknown_host', 'an unknown name is refused');
  PERFORM pg_temp.ad66_ok(desk.fadm_host_retire(hn1, 'x') ->> 'why' = 'bad_input', 'a reason is needed');
  PERFORM pg_temp.ad66_ok(desk.fadm_host_retire(hn1) ->> 'why' = 'keys_needed', 'an active account with ONE key at the served name is not locked out: refused');
  PERFORM pg_temp.ad66_ok(desk.passkey_register(o, sha256(convert_to('c4' || sfx, 'UTF8')), pub, false, 'second key', (desk.passkey_challenge(o, 'register') ->> 'challenge')) = 'ok', 'a second key at the new test name');
  PERFORM pg_temp.ad66_ok(desk.fadm_host_retire(hn1) ->> 'why' = 'keys_needed', 'another active account that has keys only at the old name still blocks it');
  UPDATE desk.fadm_passkey SET revoked_at = clock_timestamp() WHERE id = k2;
  PERFORM pg_temp.ad66_ok(desk.fadm_host_observe(hn2, NULL, 'installer') = 'ok', 'the redirect of the old test name is taken away');
  -- an open grant that names the old test name
  SELECT id INTO k3 FROM desk.fadm_passkey WHERE cred_id = sha256(convert_to('c3' || sfx, 'UTF8'));
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k3, clock_timestamp() + interval '50 seconds') RETURNING id INTO t2;
  r := desk.fadm_key_transfer_issue_touch(o, t2, th, hn1);
  PERFORM pg_temp.ad66_ok(r ->> 'why' = 'ok', 'an open grant to the old test name exists (' || coalesce(r ->> 'why', 'null') || ')');
  t0 := clock_timestamp(); PERFORM pg_sleep(0.05);
  -- THE RETIREMENT
  r := desk.fadm_host_retire(hn1, 'selftest: the old test name ends');
  PERFORM pg_temp.ad66_ok(r ->> 'why' = 'retired' AND (r ->> 'keys_revoked')::int = 1 AND (r ->> 'grants_closed')::int = 1, 'the old test name is retired: one key invalidated, one grant closed (' || r::text || ')');
  PERFORM pg_temp.ad66_ok((SELECT revoked_at IS NOT NULL FROM desk.fadm_passkey WHERE id = k1), 'the key of the old name is invalidated');
  PERFORM pg_temp.ad66_ok((SELECT count(*) FROM desk.fadm_passkey WHERE id IN (k1, k2)) = 2, 'no key row was deleted');
  PERFORM pg_temp.ad66_ok((SELECT count(*) FROM desk.fadm_passkey WHERE owner_id = o AND rp_id = hn2 AND revoked_at IS NULL) = 2, 'the keys of the served name are untouched');
  PERFORM pg_temp.ad66_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_key_transfer WHERE closed_at IS NULL AND hn1 IN (from_host, to_host)), 'no open grant names the retired name');
  PERFORM pg_temp.ad66_ok(desk.fadm_host_is_retired(hn1) AND NOT desk.fadm_host_is_retired(hn2) AND NOT desk.fadm_host_is_retired(hn1, t0), 'as-of: retired now, not retired before, the served name never');
  PERFORM pg_temp.ad66_ok(desk.fadm_host_retire(hn1) ->> 'why' = 'already_done', 'a second run changes nothing');
  PERFORM pg_temp.ad66_ok(EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'host.retired' AND detail ->> 'name' = hn1) AND EXISTS (SELECT 1 FROM desk.fadm_alert WHERE kind = 'host.retired'), 'the retirement is in the ledger and on the alert board');
  -- THE TABLE LAW
  BEGIN
    INSERT INTO desk.fadm_passkey (owner_id, cred_id, public_key, rp_id) VALUES (o3, sha256(convert_to('c5' || sfx, 'UTF8')), pub, hn1);
    RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0C36';
  EXCEPTION WHEN check_violation THEN NULL;                                   -- refused by the table law: right (P0C36 = it was not refused = the selftest fails)
  END;
  failed := false; BEGIN PERFORM desk.fadm_host_observe(hn1, NULL, 'installer'); EXCEPTION WHEN check_violation THEN failed := true; END;
  PERFORM pg_temp.ad66_ok(failed, 'a retired name is never recorded as served again');
  failed := false; BEGIN PERFORM desk.fadm_host_observe(hn2, hn1, 'installer'); EXCEPTION WHEN check_violation THEN failed := true; END;
  PERFORM pg_temp.ad66_ok(failed, 'a retired name is never recorded as a redirect again');
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k3, clock_timestamp() + interval '50 seconds') RETURNING id INTO t3;
  failed := false; BEGIN PERFORM desk.fadm_key_transfer_issue_touch(o, t3, th, hn1); EXCEPTION WHEN check_violation THEN failed := true; END;
  PERFORM pg_temp.ad66_ok(failed, 'no key transfer can name a retired name');
  failed := false; BEGIN UPDATE desk.fadm_host_retired SET why = 'edited' WHERE name = hn1; EXCEPTION WHEN insufficient_privilege OR raise_exception THEN failed := true; END;
  PERFORM pg_temp.ad66_ok(failed, 'the record cannot be edited');
  failed := false; BEGIN DELETE FROM desk.fadm_host_retired WHERE name = hn1; EXCEPTION WHEN insufficient_privilege OR raise_exception THEN failed := true; END;
  PERFORM pg_temp.ad66_ok(failed, 'the record cannot be deleted');
  PERFORM pg_temp.ad66_ok((desk.fadm_host_retire_audit() ->> 'ok')::boolean, 'the audit is clean');
  PERFORM pg_temp.ad66_ok((desk.fadm_host_retire_status() ->> 'live_keys_on_retired')::int = 0, 'the status shows no live key at a retired name');
  PERFORM pg_temp.ad66_ok(desk.fadm_key_transfer_verify(), 'the AD61 chains still recompute');
  RAISE EXCEPTION 'AD66 selftest passed, rolling back' USING ERRCODE = 'P0C35';
EXCEPTION WHEN SQLSTATE 'P0C35' THEN RAISE NOTICE 'AD66 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

-- 7) THE REAL RETIREMENT (idempotent): only when the Hub lives at the new name ----------------------------------------------------------------------------------------------------------------------------------
DO $go$ DECLARE r jsonb;
BEGIN
  IF desk.fadm_host_served() = 'commandcenteros.anexomail.com' THEN
    r := desk.fadm_host_retire('admindesk.anexomail.com', 'MIG-23 REMOVAL FINAL PROCESS FR-6: the old Hub name is ended for ever by the word of the Chairman (6 Dec 2026)');
    IF NOT (r ->> 'ok')::boolean THEN RAISE EXCEPTION 'AD66: the old Hub name could not be retired (%): nothing was changed', r ->> 'why' USING ERRCODE = 'P0C34'; END IF;
    RAISE NOTICE 'AD66: old Hub name: %', r;
  ELSE
    RAISE NOTICE 'AD66: this database still serves %, nothing is retired here', desk.fadm_host_served();
  END IF;
END $go$;

COMMIT;
