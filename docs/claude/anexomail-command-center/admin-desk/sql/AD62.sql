-- AD62 = AD01..AD61 CARRIED FORWARD (builds on AD01 desk.fadm_passkey, AD02 fadm_audit + fadm_ledger_kind, AD50 desk.passkey_list, AD52 desk.fadm_vault_status + desk.fadm_vault_unlock + fadm_vault_is_owner,
--   AD53 bridge_append_only + p_bridge_none, AD61 desk.fadm_host + fadm_host_served + fadm_host_as_of + the name on every key). None of them is edited.
-- AD62 (phase BL-R3A0-MIGRATE DOMAIN, checklist line MIG-4d part 1, SIDE: ADMIN DESK, RESOLUTION HUB): THE KEYS OF THE SERVED ADDRESS ONLY.
-- =====================================================================================================================================================================================================
-- WHY (found by reading the installed SQL before the live switch, 6 Dec 2026): a security key works only at the address where it was made. AD61 put the address on every key, but three older doors still
--   looked at the keys of EVERY address: the key list (AD50) and the two key counts of the Vault lock (AD52). On the new address the screen would have asked for a key of the old address (the unlock
--   could never succeed) and would never have offered to add the second key (the count already said two).
-- WHAT IT ADDS:
--   1) desk.passkey_list, desk.fadm_vault_status and desk.fadm_vault_unlock look only at the keys of the SERVED address (desk.fadm_host_served()). They are re-created from their OWN installed source
--      with only that one condition added, so every other line, their rights, owner and settings stay exactly as installed. Fail closed: a door that does not carry the text that was read stops the file.
--   2) desk.fadm_door_scope: an append-only, hash-chained record of every door this file re-pointed (door, served address, SHA-256 of the source before and after). Forced RLS, nobody but the installer reads it.
--   3) desk.fadm_passkey_here(owner, as of): the Chairman's read door: which address is served, how many of his keys work here, how many belong to another address; with AS OF history (the address served
--      and the keys alive at an earlier moment). Closed outcome words: ok, not_owner, bad_input.
--   4) desk.fadm_passkey_scope_audit(): self-audit: the three doors carry the served-address condition, no key names an unregistered address, the record chain recomputes.
-- SCHEMA-FIRST: read before writing: AD01 (fadm_passkey, fadm_owner, fadm_session), AD02 (fadm_audit accepts a NULL actor, fadm_ledger_kind), AD50 (passkey_list: every live key of the owner, no address),
--   AD52 (fadm_vault_status and fadm_vault_unlock count every live key; needs two keys; closed word needs_two_keys), AD53 (bridge_append_only, policy p_bridge_none), AD61 (fadm_host registry, fadm_host_state
--   chain, fadm_host_served, fadm_host_as_of, fadm_host_observe, the foreign key fadm_passkey.rp_id, the table law fadm_passkey_host_guard).
-- ADVANCE-RESEARCH: [BL-R3A0-MIGRATE] docs/claude/anexomail-command-center/domain-migration/BL-R3A0-MIGRATE-DOMAIN-FEATURE-CHECKLIST-05DEC.md (web.dev, RP ID article, read for MIG-3: a passkey is bound to its
--   RP ID when it is made and fails on every origin that does not match it; so a door that offers or counts keys must offer and count only the keys of the address it is served from).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD62-check.sql
-- WHAT IT NEVER DOES: it never edits, moves or deletes a key, never changes the served address, never touches the sealed vault, the founder side or the awam database. PUBLIC and anon have nothing.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). RULE 52 COMBO: S=yes M=N/A L=yes (the doors are called only behind the RFC 9421 signed vault prefix; answers leave signed by Ed25519 AND ML-DSA-65).
-- HONEST LIMITS: if AD50 or AD52 is ever run again their doors go back to every address; AD62-check then says false and this file is run again. The new vault of the new address is part 2 of MIG-4d (not in this file).
DO $pf$ BEGIN
  IF to_regprocedure('desk.passkey_list(uuid)') IS NULL OR to_regprocedure('desk.fadm_vault_status(uuid,bytea)') IS NULL OR to_regprocedure('desk.fadm_vault_unlock(uuid,bigint,bytea,boolean,boolean)') IS NULL
     OR to_regprocedure('desk.fadm_host_served()') IS NULL OR to_regprocedure('desk.fadm_host_as_of(timestamptz)') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL OR to_regclass('desk.fadm_host') IS NULL THEN
    RAISE EXCEPTION 'AD62 needs AD50, AD52, AD53 and AD61 first' USING ERRCODE = 'P0C20';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('passkey.scope', 'high', 'BL-R3A0-MIGRATE AD62: a key door was re-pointed to the keys of the served address only (door name, address, source digests; never a key)')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE RECORD OF RE-POINTED DOORS (append-only, hash-chained) -----------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_door_scope (
  seq           bigint PRIMARY KEY CHECK (seq >= 1),
  door          text  NOT NULL CHECK (door ~ '^desk\.[a-z_]{3,60}\([a-z, ]{0,80}\)$'),
  served        text  NOT NULL REFERENCES desk.fadm_host (name),
  before_sha256 bytea NOT NULL CHECK (octet_length(before_sha256) = 32),
  after_sha256  bytea NOT NULL CHECK (octet_length(after_sha256) = 32 AND after_sha256 <> before_sha256),
  at            timestamptz NOT NULL,
  prev_hash     bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  hash          bytea NOT NULL UNIQUE CHECK (octet_length(hash) = 32)
);
CREATE OR REPLACE FUNCTION desk.fadm_door_scope_hash(p_prev bytea, p_seq bigint, p_door text, p_served text, p_before bytea, p_after bytea, p_at timestamptz) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(convert_to('desk.door_scope.v1', 'UTF8') || p_prev || int8send(p_seq) || int4send(octet_length(convert_to(p_door, 'UTF8'))) || convert_to(p_door, 'UTF8')
    || int4send(octet_length(convert_to(p_served, 'UTF8'))) || convert_to(p_served, 'UTF8') || p_before || p_after || convert_to(to_char(p_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), 'UTF8'))
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_door_scope_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE p bytea; n bigint;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_door_scope'));          -- one writer at a time: the chain never forks
  SELECT seq, hash INTO n, p FROM desk.fadm_door_scope ORDER BY seq DESC LIMIT 1;
  NEW.seq := coalesce(n, 0) + 1; NEW.prev_hash := coalesce(p, sha256(convert_to('desk.door_scope.genesis.v1', 'UTF8'))); NEW.at := clock_timestamp();
  NEW.hash := desk.fadm_door_scope_hash(NEW.prev_hash, NEW.seq, NEW.door, NEW.served, NEW.before_sha256, NEW.after_sha256, NEW.at);
  RETURN NEW;
END $f$;
DO $tg$ BEGIN
  DROP TRIGGER IF EXISTS door_scope_ch ON desk.fadm_door_scope; CREATE TRIGGER door_scope_ch BEFORE INSERT ON desk.fadm_door_scope FOR EACH ROW EXECUTE FUNCTION desk.fadm_door_scope_chain();
  DROP TRIGGER IF EXISTS fadm_door_scope_ro ON desk.fadm_door_scope; CREATE TRIGGER fadm_door_scope_ro BEFORE UPDATE OR DELETE ON desk.fadm_door_scope FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();   -- APPEND-ONLY
  DROP TRIGGER IF EXISTS fadm_door_scope_tr ON desk.fadm_door_scope; CREATE TRIGGER fadm_door_scope_tr BEFORE TRUNCATE ON desk.fadm_door_scope FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();
  ALTER TABLE desk.fadm_door_scope ENABLE ROW LEVEL SECURITY;
  ALTER TABLE desk.fadm_door_scope FORCE ROW LEVEL SECURITY;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_door_scope' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_door_scope FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $tg$;
REVOKE ALL ON desk.fadm_door_scope FROM PUBLIC;

-- 2) THE THREE DOORS: ONLY THE KEYS OF THE SERVED ADDRESS ------------------------------------------------------------------------------------------------------------------------------------------------
DO $d$
DECLARE fn regprocedure; src text; b bytea; a bytea; i int;
  doors regprocedure[] := ARRAY['desk.passkey_list(uuid)'::regprocedure, 'desk.fadm_vault_status(uuid,bytea)'::regprocedure, 'desk.fadm_vault_unlock(uuid,bigint,bytea,boolean,boolean)'::regprocedure];
  olds text[] := ARRAY[$q$FROM desk.fadm_passkey WHERE owner_id = p_owner AND revoked_at IS NULL$q$, $q$SELECT count(*) INTO keys FROM desk.fadm_passkey WHERE owner_id = p_owner AND revoked_at IS NULL;$q$, $q$SELECT count(*) INTO keys FROM desk.fadm_passkey WHERE owner_id = p_owner AND revoked_at IS NULL;$q$];
  news text[] := ARRAY[$q$FROM desk.fadm_passkey WHERE owner_id = p_owner AND revoked_at IS NULL AND rp_id = desk.fadm_host_served()$q$, $q$SELECT count(*) INTO keys FROM desk.fadm_passkey WHERE owner_id = p_owner AND revoked_at IS NULL AND rp_id = desk.fadm_host_served();$q$, $q$SELECT count(*) INTO keys FROM desk.fadm_passkey WHERE owner_id = p_owner AND revoked_at IS NULL AND rp_id = desk.fadm_host_served();$q$];
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_door_scope.repoint'));   -- two installers never re-point at the same time
  FOR i IN 1 .. 3 LOOP
    fn := doors[i]; src := pg_get_functiondef(fn);
    IF position(news[i] IN src) > 0 THEN CONTINUE; END IF;   -- already looks only at the served address (same answer twice = success)
    IF (length(src) - length(replace(src, olds[i], ''))) / length(olds[i]) <> 1 THEN RAISE EXCEPTION 'AD62: % does not carry, exactly once, the condition that was read (schema-first); nothing changed', fn USING ERRCODE = 'P0C21'; END IF;
    b := sha256(convert_to(src, 'UTF8'));
    EXECUTE replace(src, olds[i], news[i]);
    a := sha256(convert_to(pg_get_functiondef(fn), 'UTF8'));
    INSERT INTO desk.fadm_door_scope (door, served, before_sha256, after_sha256, prev_hash, hash) VALUES (replace(fn::text, ' ', ''), desk.fadm_host_served(), b, a, '\x00', '\x00');
    PERFORM desk.fadm_audit(NULL, 'passkey.scope', jsonb_build_object('door', fn::text, 'served', desk.fadm_host_served(), 'before', encode(b, 'hex'), 'after', encode(a, 'hex')));
  END LOOP;
END $d$;

-- 3) THE CHAIRMAN'S READ DOOR (with AS OF history) AND THE SELF-AUDIT ---------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_passkey_here(p_owner uuid, p_at timestamptz DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE t timestamptz := coalesce(p_at, clock_timestamp()); srv text;
BEGIN   -- closed outcome words: ok, not_owner, bad_input
  IF NOT desk.fadm_vault_is_owner(p_owner) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF t > clock_timestamp() + interval '5 seconds' THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  srv := coalesce(desk.fadm_host_as_of(t) ->> 'served', desk.fadm_host_served());
  RETURN jsonb_build_object('why', 'ok', 'served', srv, 'as_of', t,
    'keys_here',      (SELECT count(*) FROM desk.fadm_passkey k WHERE k.owner_id = p_owner AND k.rp_id = srv  AND k.created_at <= t AND (k.revoked_at IS NULL OR k.revoked_at > t)),
    'prf_here',       (SELECT count(*) FROM desk.fadm_passkey k WHERE k.owner_id = p_owner AND k.rp_id = srv  AND k.prf_enabled AND k.created_at <= t AND (k.revoked_at IS NULL OR k.revoked_at > t)),
    'keys_elsewhere', (SELECT count(*) FROM desk.fadm_passkey k WHERE k.owner_id = p_owner AND k.rp_id <> srv AND k.created_at <= t AND (k.revoked_at IS NULL OR k.revoked_at > t)),
    'needs_keys', 2);
END $f$;
COMMENT ON FUNCTION desk.fadm_passkey_here(uuid, timestamptz) IS 'AD62: the Chairman reads which address is served and how many of his keys work here and elsewhere, now or as of an earlier moment; counts only, never a key.';

CREATE OR REPLACE FUNCTION desk.fadm_passkey_scope_audit() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
DECLARE scoped int; orphans bigint; broken bigint;
BEGIN
  SELECT count(*) INTO scoped FROM unnest(ARRAY['desk.passkey_list(uuid)'::regprocedure, 'desk.fadm_vault_status(uuid,bytea)'::regprocedure, 'desk.fadm_vault_unlock(uuid,bigint,bytea,boolean,boolean)'::regprocedure]) AS d(fn)
    WHERE position('rp_id = desk.fadm_host_served()' IN pg_get_functiondef(d.fn)) > 0;
  SELECT count(*) INTO orphans FROM desk.fadm_passkey k WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_host h WHERE h.name = k.rp_id);
  SELECT count(*) INTO broken FROM (SELECT s.*, lag(s.hash) OVER (ORDER BY s.seq) AS lh FROM desk.fadm_door_scope s) q
    WHERE q.prev_hash IS DISTINCT FROM coalesce(q.lh, sha256(convert_to('desk.door_scope.genesis.v1', 'UTF8'))) OR q.hash <> desk.fadm_door_scope_hash(q.prev_hash, q.seq, q.door, q.served, q.before_sha256, q.after_sha256, q.at);
  RETURN jsonb_build_object('doors_scoped', scoped, 'keys_of_unknown_address', orphans, 'broken_record_rows', broken, 'record_rows', (SELECT count(*) FROM desk.fadm_door_scope), 'ok', scoped = 3 AND orphans = 0 AND broken = 0);
END $f$;
COMMENT ON FUNCTION desk.fadm_passkey_scope_audit() IS 'AD62: self-audit: the three key doors look only at the served address, no key names an unregistered address, the record of re-pointed doors recomputes.';

REVOKE ALL ON FUNCTION desk.fadm_door_scope_hash(bytea,bigint,text,text,bytea,bytea,timestamptz), desk.fadm_door_scope_chain(), desk.fadm_passkey_here(uuid,timestamptz), desk.fadm_passkey_scope_audit() FROM PUBLIC;
DO $g$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN GRANT EXECUTE ON FUNCTION desk.fadm_passkey_here(uuid,timestamptz), desk.fadm_passkey_scope_audit() TO desk_app; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN REVOKE ALL ON FUNCTION desk.fadm_passkey_here(uuid,timestamptz), desk.fadm_passkey_scope_audit() FROM anon; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN REVOKE ALL ON FUNCTION desk.fadm_passkey_here(uuid,timestamptz), desk.fadm_passkey_scope_audit() FROM authenticated; END IF;
END $g$;

-- SELFTEST (rolled back; P0C28 = success) ----------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad62_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD62 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; a1 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  th bytea := sha256(convert_to('t62-' || sfx, 'UTF8')); pub bytea := decode('04' || repeat('11', 64), 'hex'); r jsonb; t0 timestamptz; n0 bigint; ok boolean;
  SRV text := desk.fadm_host_served(); OTH text;
BEGIN
  OTH := CASE WHEN SRV = 'commandcenteros.anexomail.com' THEN 'admindesk.anexomail.com' ELSE 'commandcenteros.anexomail.com' END;
  r := desk.fadm_passkey_scope_audit();
  PERFORM pg_temp.ad62_ok((r ->> 'doors_scoped')::int = 3, 'the three key doors look only at the served address');
  PERFORM pg_temp.ad62_ok((r ->> 'ok')::boolean AND (r ->> 'keys_of_unknown_address')::int = 0 AND (r ->> 'broken_record_rows')::int = 0, 'the self-audit is clean');
  PERFORM pg_temp.ad62_ok((r ->> 'record_rows')::int >= 3, 'every re-pointed door left a record row');
  PERFORM pg_temp.ad62_ok((SELECT count(*) >= 3 FROM desk.fadm_ledger WHERE kind = 'passkey.scope'), 'every re-pointed door left a ledger line');
  -- the record is append-only
  BEGIN UPDATE desk.fadm_door_scope SET door = door; RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0C22'; EXCEPTION WHEN insufficient_privilege OR raise_exception THEN IF SQLSTATE = 'P0C22' THEN RAISE; END IF; END;
  BEGIN DELETE FROM desk.fadm_door_scope; RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0C22'; EXCEPTION WHEN insufficient_privilege OR raise_exception THEN IF SQLSTATE = 'P0C22' THEN RAISE; END IF; END;
  BEGIN INSERT INTO desk.fadm_door_scope (door, served, before_sha256, after_sha256, prev_hash, hash) VALUES ('desk.x_door()', 'anexomail.com', sha256('a'), sha256('b'), '\x00', '\x00'); RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0C22'; EXCEPTION WHEN foreign_key_violation THEN NULL; END;
  BEGIN INSERT INTO desk.fadm_door_scope (door, served, before_sha256, after_sha256, prev_hash, hash) VALUES ('desk.x_door()', SRV, sha256('a'), sha256('a'), '\x00', '\x00'); RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0C22'; EXCEPTION WHEN check_violation THEN NULL; END;
  n0 := (SELECT count(*) FROM desk.fadm_door_scope);
  INSERT INTO desk.fadm_door_scope (door, served, before_sha256, after_sha256, prev_hash, hash) VALUES ('desk.x_door()', SRV, sha256('a'), sha256('b'), '\x00', '\x00');
  PERFORM pg_temp.ad62_ok((SELECT seq = n0 + 1 AND hash = desk.fadm_door_scope_hash(prev_hash, seq, door, served, before_sha256, after_sha256, at) FROM desk.fadm_door_scope ORDER BY seq DESC LIMIT 1), 'a new record row takes the next number and its hash recomputes');
  PERFORM pg_temp.ad62_ok((desk.fadm_passkey_scope_audit() ->> 'broken_record_rows')::int = 0, 'the chain still recomputes after a new row');
  -- an account with two keys on the served address
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o62-' || sfx || '@selftest.invalid', 'AD62 Chairman', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a62-' || sfx || '@selftest.invalid', 'AD62 Executive', 'agent', NULL, true, 'active', true) RETURNING id INTO a1;
  INSERT INTO desk.fadm_session (owner_id, token_hash, expires_at) VALUES (o, th, now() + interval '1 hour');
  INSERT INTO desk.fadm_passkey (owner_id, cred_id, public_key, prf_enabled, label, rp_id) VALUES (o, decode(repeat('e1', 32), 'hex'), pub, true, 'Key one', SRV), (o, decode(repeat('e2', 32), 'hex'), pub, true, 'Key two', SRV);
  PERFORM pg_temp.ad62_ok(jsonb_array_length(desk.passkey_list(o)) = 2, 'the key list shows the two keys of the served address');
  PERFORM pg_temp.ad62_ok((desk.fadm_vault_status(o, th) ->> 'keys')::int = 2, 'the lock counts the two keys of the served address');
  r := desk.fadm_passkey_here(o);
  PERFORM pg_temp.ad62_ok(r ->> 'why' = 'ok' AND r ->> 'served' = SRV AND (r ->> 'keys_here')::int = 2 AND (r ->> 'prf_here')::int = 2 AND (r ->> 'keys_elsewhere')::int = 0, 'the Chairman reads two keys here and none elsewhere');
  PERFORM pg_temp.ad62_ok(desk.fadm_passkey_here(a1) ->> 'why' = 'not_owner' AND desk.fadm_passkey_here(NULL) ->> 'why' = 'not_owner', 'an Executive or nobody gets the closed word not_owner');
  PERFORM pg_temp.ad62_ok(desk.fadm_passkey_here(o, clock_timestamp() + interval '1 day') ->> 'why' = 'bad_input', 'a moment in the future is refused');
  -- the Hub starts under the other address: the same keys now belong to another address
  t0 := clock_timestamp(); PERFORM pg_sleep(0.05);
  PERFORM pg_temp.ad62_ok(desk.fadm_host_observe(OTH, SRV, 'installer') = 'ok', 'the Hub starts under the other address inside the test');
  PERFORM pg_temp.ad62_ok(desk.fadm_host_served() = OTH, 'the served address changed inside the test');
  PERFORM pg_temp.ad62_ok(jsonb_array_length(desk.passkey_list(o)) = 0, 'on the other address the key list offers no key of the first address');
  PERFORM pg_temp.ad62_ok((desk.fadm_vault_status(o, th) ->> 'keys')::int = 0 AND (desk.fadm_vault_status(o, th) ->> 'needs_keys')::int = 2, 'on the other address the lock counts no key, so the screen offers Add');
  PERFORM pg_temp.ad62_ok(desk.fadm_vault_unlock(o, 0, th, true) ->> 'why' = 'needs_two_keys', 'on the other address the unlock is refused until two keys of that address exist');
  r := desk.fadm_passkey_here(o);
  PERFORM pg_temp.ad62_ok(r ->> 'served' = OTH AND (r ->> 'keys_here')::int = 0 AND (r ->> 'keys_elsewhere')::int = 2, 'the Chairman reads no key here and two elsewhere');
  r := desk.fadm_passkey_here(o, t0);
  PERFORM pg_temp.ad62_ok(r ->> 'served' = SRV AND (r ->> 'keys_here')::int = 2 AND (r ->> 'keys_elsewhere')::int = 0, 'AS OF the moment before the change the two keys were here');
  -- a revoked key is counted nowhere now, but was alive as of before
  UPDATE desk.fadm_passkey SET revoked_at = clock_timestamp() WHERE owner_id = o AND cred_id = decode(repeat('e2', 32), 'hex');
  PERFORM pg_temp.ad62_ok((desk.fadm_passkey_here(o) ->> 'keys_elsewhere')::int = 1 AND (desk.fadm_passkey_here(o, t0) ->> 'keys_here')::int = 2, 'a retired key leaves the count of now and stays in the count as of before');
  ok := false; BEGIN TRUNCATE desk.fadm_door_scope; EXCEPTION WHEN insufficient_privilege OR raise_exception THEN ok := true; END;
  PERFORM pg_temp.ad62_ok(ok, 'the record cannot be emptied');
  RAISE EXCEPTION 'AD62 selftest passed, rolling back' USING ERRCODE = 'P0C28';
EXCEPTION WHEN SQLSTATE 'P0C28' THEN RAISE NOTICE 'AD62 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
