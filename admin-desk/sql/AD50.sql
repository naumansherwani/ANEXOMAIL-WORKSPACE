-- AD50 (phase 1o, card B12 = BL-48 KEY TRANSPARENCY, the sealed vault: PASSKEY TOUCH GATE). NEW file on top of AD01, AD02 (desk.fadm_passkey, fadm_passkey_guard) and AD49; none of them is edited.
-- ======================================================================================================================================================================================================
-- HIS WORD (30 Nov 2026): only the founder can reach the security@ key. AD49 stores the sealed vault; AD50 makes the DATABASE refuse to hand out or accept a vault unless a FRESH, VERIFIED passkey touch of that very owner happened seconds before.
-- AD50 = AD01..AD49 CARRIED FORWARD. WHAT AD50 ADDS:
--   1) desk.fadm_passkey_challenge: single-use WebAuthn challenges (32 random bytes, only the SHA-256 stored, 120 s at most, purpose register or assert, thirty per owner per ten minutes).
--   2) desk.fadm_passkey_touch: one row per VERIFIED assertion (the Rust door checked the ECDSA P-256 signature, rpIdHash, origin, user presence and user verification); valid 60 seconds, usable ONCE, by that owner only.
--   3) the existing desk.fadm_passkey gets prf_enabled (the authenticator answered the PRF extension at registration); its public_key holds the 65-byte uncompressed P-256 point; no constraint is added to the old table, the door checks the shape.
--   4) doors (closed words): passkey_challenge, passkey_register, passkey_credential, passkey_assert, key_vault_put_touch (consumes a touch, then AD49 key_vault_put), key_vault_open_ticket (consumes a touch, then AD49 key_vault_ticket), passkey_audit.
--   5) the app role loses EXECUTE on the two AD49 doors that skip the touch (key_vault_put, key_vault_ticket): from now on the only way in is through a fresh touch.
-- ADVANCE TECHNOLOGY BASE: W3C WebAuthn Level 3 (assertion verification steps, signCount, user verification flag, PRF extension), RFC 8152 / SEC1 P-256 point, PostgreSQL 16 forced RLS deny-all, append-only-ish guard triggers (a row may only be marked used, once), SECURITY DEFINER doors with pinned search_path + timeouts, advisory locks, closed answer words, rolled-back selftest.
-- SCHEMA-FIRST: read before writing: AD01 (desk.fadm_owner, desk.fadm_passkey with cred_id, public_key, sign_count, rp_id fixed to admindesk.anexomail.com), AD02 (fadm_passkey_guard: staff need slot + allow-listed AAGUID, an OWNER account is not bound by that list), AD12 (selftest owner rows), AD49 (key_vault_put, key_vault_ticket, key_vault_get, ledger words).
-- ADVANCE-RESEARCH: [1q] B12 vault (D6-B12-STEP-G3V-V1-RESEARCH-LIST-30NOV.md plus the passkey list in D6-B12-STEP-G3V-SEALED-VAULT-PLAN-30NOV.md): W3C WebAuthn L3 section 7.2 (verify an assertion: challenge, origin, rpIdHash, UP, UV, signature over authData || SHA-256(clientDataJSON), signCount rule), Yubico PRF guide, OWASP Logging (counts and ids only), PostgreSQL 16 docs.
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD50-check.sql
-- WHAT IT ADDS: ledger words passkey.challenge, passkey.registered, passkey.touch, passkey.refused, ad50.selftest; tables desk.fadm_passkey_challenge, desk.fadm_passkey_touch; column fadm_passkey.prf_enabled; functions desk.passkey_* (also passkey_list), desk.key_vault_put_touch, desk.key_vault_open_ticket, desk.passkey_audit.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the doors only, never a table right. PUBLIC has nothing.
-- HONEST LIMITS: PostgreSQL cannot check an ECDSA signature itself: the Rust door verifies it BEFORE calling passkey_assert, so whoever can run these doors as desk_app is trusted to have done that; the database still enforces owner, freshness, single use, counter and rate limits. Attestation is not checked (the owner is already signed in with a password session and DBSC when he registers).

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_passkey') IS NULL OR to_regclass('desk.fadm_owner') IS NULL OR to_regprocedure('desk.key_vault_put(text,bytea,bytea,bytea,jsonb)') IS NULL OR to_regprocedure('desk.key_vault_ticket(text)') IS NULL OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL THEN
    RAISE EXCEPTION 'AD50 needs AD01, AD02 and AD49 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('passkey.challenge', 'info', 'B12 AD50: a WebAuthn challenge was issued (owner and purpose only)'),
  ('passkey.registered', 'notice', 'B12 AD50: a passkey was registered for an owner (credential id hash and PRF flag only)'),
  ('passkey.touch', 'notice', 'B12 AD50: a verified passkey touch was recorded (owner and counter only)'),
  ('passkey.refused', 'notice', 'B12 AD50: a passkey door refused (closed word only)'),
  ('ad50.selftest', 'info', 'AD50')
ON CONFLICT (kind) DO NOTHING;

ALTER TABLE desk.fadm_passkey ADD COLUMN IF NOT EXISTS prf_enabled boolean NOT NULL DEFAULT false;

CREATE TABLE IF NOT EXISTS desk.fadm_passkey_challenge (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_id      uuid   NOT NULL REFERENCES desk.fadm_owner(id),
  purpose       text   NOT NULL CHECK (purpose IN ('register', 'assert')),
  challenge_sha256 bytea NOT NULL UNIQUE CHECK (octet_length(challenge_sha256) = 32),
  issued_at     timestamptz NOT NULL DEFAULT clock_timestamp(),
  expires_at    timestamptz NOT NULL,
  used_at       timestamptz,
  CHECK (expires_at > issued_at AND expires_at <= issued_at + interval '120 seconds')
);
CREATE INDEX IF NOT EXISTS fadm_passkey_challenge_owner ON desk.fadm_passkey_challenge (owner_id, issued_at);

CREATE TABLE IF NOT EXISTS desk.fadm_passkey_touch (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_id    uuid   NOT NULL REFERENCES desk.fadm_owner(id),
  passkey_id  uuid   NOT NULL REFERENCES desk.fadm_passkey(id),
  at          timestamptz NOT NULL DEFAULT clock_timestamp(),
  expires_at  timestamptz NOT NULL,
  used_at     timestamptz,
  CHECK (expires_at > at AND expires_at <= at + interval '60 seconds')
);
CREATE INDEX IF NOT EXISTS fadm_passkey_touch_owner ON desk.fadm_passkey_touch (owner_id, at);

-- a challenge or a touch may only be marked used, once; nothing else about the row may change; never deleted
CREATE OR REPLACE FUNCTION desk.passkey_once_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN
  IF TG_OP <> 'UPDATE' OR OLD.used_at IS NOT NULL OR NEW.used_at IS NULL OR to_jsonb(NEW) - 'used_at' IS DISTINCT FROM to_jsonb(OLD) - 'used_at' THEN
    RAISE EXCEPTION 'this row can only be marked used, once' USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $f$;
DO $p$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['fadm_passkey_challenge', 'fadm_passkey_touch'] LOOP
    EXECUTE format('ALTER TABLE desk.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE desk.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('REVOKE ALL ON desk.%I FROM PUBLIC', t);
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = t AND policyname = 'p_pk_none') THEN
      EXECUTE format('CREATE POLICY p_pk_none ON desk.%I FOR ALL USING (false) WITH CHECK (false)', t);
    END IF;
    EXECUTE format('DROP TRIGGER IF EXISTS pk_once ON desk.%I', t);
    EXECUTE format('CREATE TRIGGER pk_once BEFORE UPDATE ON desk.%I FOR EACH ROW EXECUTE FUNCTION desk.passkey_once_guard()', t);
    EXECUTE format('DROP TRIGGER IF EXISTS pk_nodelete ON desk.%I', t);
    EXECUTE format('CREATE TRIGGER pk_nodelete BEFORE DELETE ON desk.%I FOR EACH ROW EXECUTE FUNCTION desk.ledger_checkpoint_frozen()', t);
    EXECUTE format('DROP TRIGGER IF EXISTS pk_notrunc ON desk.%I', t);
    EXECUTE format('CREATE TRIGGER pk_notrunc BEFORE TRUNCATE ON desk.%I FOR EACH STATEMENT EXECUTE FUNCTION desk.ledger_checkpoint_frozen()', t);
  END LOOP;
END $p$;

-- 1) CHALLENGE -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.passkey_challenge(p_owner uuid, p_purpose text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE ch text;
BEGIN
  IF p_owner IS NULL OR p_purpose IS NULL OR p_purpose NOT IN ('register', 'assert') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_passkey_challenge'));
  IF (SELECT count(*) FROM desk.fadm_passkey_challenge WHERE owner_id = p_owner AND issued_at > clock_timestamp() - interval '10 minutes') >= 30 THEN RETURN jsonb_build_object('why', 'rate_limited'); END IF;
  ch := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
  INSERT INTO desk.fadm_passkey_challenge (owner_id, purpose, challenge_sha256, expires_at) VALUES (p_owner, p_purpose, sha256(decode(ch, 'hex')), clock_timestamp() + interval '110 seconds');
  PERFORM desk.fadm_audit(p_owner, 'passkey.challenge', jsonb_build_object('purpose', p_purpose));
  RETURN jsonb_build_object('why', 'ok', 'challenge', ch);
END $f$;
COMMENT ON FUNCTION desk.passkey_challenge(uuid, text) IS 'AD50: issues a single-use 32-byte WebAuthn challenge (only its SHA-256 is stored, 120 s, thirty per owner per ten minutes) for an active owner account.';

-- internal: consume a challenge; true only when it exists, belongs to the owner, has the purpose, is fresh and unused
CREATE OR REPLACE FUNCTION desk.passkey_take_challenge(p_owner uuid, p_purpose text, p_challenge text) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE cid bigint;
BEGIN
  IF p_challenge IS NULL OR p_challenge !~ '^[0-9a-f]{64}$' THEN RETURN false; END IF;
  SELECT id INTO cid FROM desk.fadm_passkey_challenge WHERE challenge_sha256 = sha256(decode(p_challenge, 'hex')) AND owner_id = p_owner AND purpose = p_purpose AND used_at IS NULL AND expires_at > clock_timestamp() FOR UPDATE;
  IF cid IS NULL THEN RETURN false; END IF;
  UPDATE desk.fadm_passkey_challenge SET used_at = clock_timestamp() WHERE id = cid;
  RETURN true;
END $f$;

-- 2) REGISTER ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.passkey_register(p_owner uuid, p_cred bytea, p_pub bytea, p_prf boolean, p_label text, p_challenge text) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
BEGIN
  IF p_owner IS NULL OR p_cred IS NULL OR octet_length(p_cred) NOT BETWEEN 16 AND 1024 OR p_pub IS NULL OR octet_length(p_pub) <> 65 OR get_byte(p_pub, 0) <> 4 OR p_prf IS NULL
     OR p_label IS NULL OR length(p_label) NOT BETWEEN 1 AND 60 OR p_label ~ '[[:cntrl:]]' THEN RETURN 'bad_input'; END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active) THEN RETURN 'not_owner'; END IF;
  IF NOT desk.passkey_take_challenge(p_owner, 'register', p_challenge) THEN RETURN 'bad_challenge'; END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_passkey_register'));
  -- IDEMPOTENT: the same owner registering the same credential with the same key again gets ok (nothing is written twice); any other clash is a duplicate
  IF EXISTS (SELECT 1 FROM desk.fadm_passkey WHERE cred_id = p_cred AND owner_id = p_owner AND public_key = p_pub AND revoked_at IS NULL) THEN RETURN 'ok'; END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_passkey WHERE cred_id = p_cred) THEN RETURN 'duplicate'; END IF;
  IF (SELECT count(*) FROM desk.fadm_passkey WHERE owner_id = p_owner AND revoked_at IS NULL) >= 8 THEN RETURN 'too_many'; END IF;
  INSERT INTO desk.fadm_passkey (owner_id, cred_id, public_key, sign_count, prf_enabled, label) VALUES (p_owner, p_cred, p_pub, 0, p_prf, p_label);
  PERFORM desk.fadm_audit(p_owner, 'passkey.registered', jsonb_build_object('cred_sha256', encode(sha256(p_cred), 'hex'), 'prf', p_prf));
  RETURN 'ok';
END $f$;
COMMENT ON FUNCTION desk.passkey_register(uuid, bytea, bytea, boolean, text, text) IS 'AD50: stores a passkey (65-byte P-256 point) for an active owner, only with a fresh single-use register challenge; at most 8 live keys.';

-- 3) THE CREDENTIAL THE RUST DOOR VERIFIES AGAINST ---------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.passkey_credential(p_owner uuid, p_cred bytea) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT coalesce((SELECT jsonb_build_object('why', 'ok', 'public_key', encode(public_key, 'hex'), 'sign_count', sign_count, 'prf', prf_enabled) FROM desk.fadm_passkey
                    WHERE owner_id = p_owner AND cred_id = p_cred AND revoked_at IS NULL), jsonb_build_object('why', 'no_credential'))
$f$;

-- 4) A VERIFIED TOUCH ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.passkey_assert(p_owner uuid, p_cred bytea, p_new_count bigint, p_challenge text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE pk record; tid bigint;
BEGIN
  IF p_owner IS NULL OR p_cred IS NULL OR p_new_count IS NULL OR p_new_count < 0 OR p_new_count > 4294967295 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT desk.passkey_take_challenge(p_owner, 'assert', p_challenge) THEN PERFORM desk.fadm_audit(p_owner, 'passkey.refused', jsonb_build_object('why', 'bad_challenge')); RETURN jsonb_build_object('why', 'bad_challenge'); END IF;
  SELECT * INTO pk FROM desk.fadm_passkey WHERE owner_id = p_owner AND cred_id = p_cred AND revoked_at IS NULL FOR UPDATE;
  IF NOT FOUND THEN PERFORM desk.fadm_audit(p_owner, 'passkey.refused', jsonb_build_object('why', 'no_credential')); RETURN jsonb_build_object('why', 'no_credential'); END IF;
  -- WebAuthn L3 7.2 step 21: a counter that did not go up (both zero is allowed: some authenticators never count) means a cloned authenticator
  IF NOT (p_new_count > pk.sign_count OR (p_new_count = 0 AND pk.sign_count = 0)) THEN PERFORM desk.fadm_audit(p_owner, 'passkey.refused', jsonb_build_object('why', 'counter_back')); RETURN jsonb_build_object('why', 'counter_back'); END IF;
  UPDATE desk.fadm_passkey SET sign_count = p_new_count WHERE id = pk.id;
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (p_owner, pk.id, clock_timestamp() + interval '55 seconds') RETURNING id INTO tid;
  PERFORM desk.fadm_audit(p_owner, 'passkey.touch', jsonb_build_object('touch', tid, 'counter', p_new_count));
  RETURN jsonb_build_object('why', 'ok', 'touch', tid);
END $f$;
COMMENT ON FUNCTION desk.passkey_assert(uuid, bytea, bigint, text) IS 'AD50: records a passkey touch the Rust door has ALREADY verified (ECDSA, rpIdHash, origin, UP, UV); the database checks the single-use challenge, the credential and that the counter went up.';

-- internal: consume one touch of this owner (fresh, unused)
CREATE OR REPLACE FUNCTION desk.passkey_take_touch(p_owner uuid, p_touch bigint) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE tid bigint;
BEGIN
  IF p_owner IS NULL OR p_touch IS NULL THEN RETURN false; END IF;
  SELECT id INTO tid FROM desk.fadm_passkey_touch WHERE id = p_touch AND owner_id = p_owner AND used_at IS NULL AND expires_at > clock_timestamp() FOR UPDATE;
  IF tid IS NULL THEN RETURN false; END IF;
  UPDATE desk.fadm_passkey_touch SET used_at = clock_timestamp() WHERE id = tid;
  RETURN true;
END $f$;

-- 5) THE TWO VAULT DOORS THAT NEED A TOUCH ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.key_vault_put_touch(p_owner uuid, p_touch bigint, p_local text, p_cert_sha256 bytea, p_secret_iv bytea, p_secret_ct bytea, p_wraps jsonb) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '8s' AS $f$
BEGIN
  IF NOT desk.passkey_take_touch(p_owner, p_touch) THEN RETURN 'no_fresh_touch'; END IF;
  RETURN desk.key_vault_put(p_local, p_cert_sha256, p_secret_iv, p_secret_ct, p_wraps);
END $f$;
CREATE OR REPLACE FUNCTION desk.key_vault_open_ticket(p_owner uuid, p_touch bigint, p_local text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT desk.passkey_take_touch(p_owner, p_touch) THEN RETURN jsonb_build_object('why', 'no_fresh_touch'); END IF;
  RETURN desk.key_vault_ticket(p_local);
END $f$;
COMMENT ON FUNCTION desk.key_vault_open_ticket(uuid, bigint, text) IS 'AD50: the ONLY way for the app role to get a vault open ticket: it burns one fresh touch of that owner first.';

-- the owner's own live passkeys (credential id, PRF flag, label): the browser needs this to ask the right authenticators
CREATE OR REPLACE FUNCTION desk.passkey_list(p_owner uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT coalesce(jsonb_agg(jsonb_build_object('cred', encode(cred_id, 'hex'), 'prf', prf_enabled, 'label', label) ORDER BY created_at), '[]'::jsonb) FROM desk.fadm_passkey WHERE owner_id = p_owner AND revoked_at IS NULL
$f$;

CREATE OR REPLACE FUNCTION desk.passkey_audit() RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
DECLARE r jsonb;
BEGIN
  r := jsonb_build_object('passkeys', (SELECT count(*) FROM desk.fadm_passkey WHERE revoked_at IS NULL), 'prf_passkeys', (SELECT count(*) FROM desk.fadm_passkey WHERE revoked_at IS NULL AND prf_enabled),
        'touches_last_hour', (SELECT count(*) FROM desk.fadm_passkey_touch WHERE at > clock_timestamp() - interval '1 hour'),
        'open_challenges', (SELECT count(*) FROM desk.fadm_passkey_challenge WHERE used_at IS NULL AND expires_at > clock_timestamp()));
  PERFORM desk.fadm_audit(NULL, 'vault.audit', r);
  RETURN r;
END $f$;

REVOKE ALL ON FUNCTION desk.passkey_once_guard() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.passkey_challenge(uuid, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.passkey_take_challenge(uuid, text, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.passkey_register(uuid, bytea, bytea, boolean, text, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.passkey_credential(uuid, bytea) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.passkey_assert(uuid, bytea, bigint, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.passkey_take_touch(uuid, bigint) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.key_vault_put_touch(uuid, bigint, text, bytea, bytea, bytea, jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.key_vault_open_ticket(uuid, bigint, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.passkey_audit() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.passkey_list(uuid) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  REVOKE EXECUTE ON FUNCTION desk.key_vault_put(text, bytea, bytea, bytea, jsonb) FROM desk_app;
  REVOKE EXECUTE ON FUNCTION desk.key_vault_ticket(text) FROM desk_app;
  GRANT EXECUTE ON FUNCTION desk.passkey_challenge(uuid, text) TO desk_app;
  GRANT EXECUTE ON FUNCTION desk.passkey_register(uuid, bytea, bytea, boolean, text, text) TO desk_app;
  GRANT EXECUTE ON FUNCTION desk.passkey_credential(uuid, bytea) TO desk_app;
  GRANT EXECUTE ON FUNCTION desk.passkey_list(uuid) TO desk_app;
  GRANT EXECUTE ON FUNCTION desk.passkey_assert(uuid, bytea, bigint, text) TO desk_app;
  GRANT EXECUTE ON FUNCTION desk.key_vault_put_touch(uuid, bigint, text, bytea, bytea, bytea, jsonb) TO desk_app;
  GRANT EXECUTE ON FUNCTION desk.key_vault_open_ticket(uuid, bigint, text) TO desk_app;
END IF; END $g$;

-- 6) SELFTEST (rolled back; P0BF4 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad50_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD50 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; o2 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  c1 text; c2 text; c3 text; r jsonb; pub bytea := decode('04' || repeat('11', 64), 'hex'); cred bytea := decode(repeat('a5', 32), 'hex'); cred2 bytea := decode(repeat('b6', 32), 'hex');
  tid bigint; sha bytea; pubcert bytea := decode('c646', 'hex') || decode(repeat('22', 70), 'hex'); iv bytea := decode(repeat('0a', 12), 'hex'); ct bytea := decode('41585631', 'hex') || decode(repeat('5c', 200), 'hex'); ws jsonb; ok boolean; i integer; res text;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash) VALUES ('o50-' || sfx || '@selftest.invalid', 'AD50 Owner', 'owner', h) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a50-' || sfx || '@selftest.invalid', 'AD50 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  PERFORM pg_temp.ad50_ok(desk.passkey_challenge(NULL, 'assert') ->> 'why' = 'bad_input' AND desk.passkey_challenge(o, 'login') ->> 'why' = 'bad_input', 'bad challenge input is refused');
  PERFORM pg_temp.ad50_ok(desk.passkey_challenge(o2, 'assert') ->> 'why' = 'not_owner', 'an agent account gets no challenge');
  c1 := desk.passkey_challenge(o, 'register') ->> 'challenge';
  PERFORM pg_temp.ad50_ok(c1 ~ '^[0-9a-f]{64}$', 'a register challenge is issued');
  PERFORM pg_temp.ad50_ok(desk.passkey_register(o, cred, pub, true, 'Key one', repeat('0', 64)) = 'bad_challenge', 'a made-up challenge is refused');
  PERFORM pg_temp.ad50_ok(desk.passkey_register(o, cred, decode('05' || repeat('11', 64), 'hex'), true, 'Key one', c1) = 'bad_input', 'a public key that is not an uncompressed P-256 point is refused');
  c1 := desk.passkey_challenge(o, 'register') ->> 'challenge';
  PERFORM pg_temp.ad50_ok(desk.passkey_register(o2, cred, pub, true, 'Key one', c1) = 'not_owner', 'an agent cannot register');
  c1 := desk.passkey_challenge(o, 'register') ->> 'challenge';
  PERFORM pg_temp.ad50_ok(desk.passkey_register(o, cred, pub, true, 'Key one', c1) = 'ok', 'a passkey is registered');
  PERFORM pg_temp.ad50_ok(desk.passkey_register(o, cred, pub, true, 'Key one', c1) = 'bad_challenge', 'a challenge works once');
  c1 := desk.passkey_challenge(o, 'register') ->> 'challenge';
  PERFORM pg_temp.ad50_ok(desk.passkey_register(o, cred, pub, true, 'Key again', c1) = 'ok' AND (SELECT count(*) FROM desk.fadm_passkey WHERE cred_id = cred) = 1, 'the same credential and key twice is ok and writes nothing twice (idempotent)');
  c1 := desk.passkey_challenge(o, 'register') ->> 'challenge';
  PERFORM pg_temp.ad50_ok(desk.passkey_register(o, cred, decode('04' || repeat('33', 64), 'hex'), true, 'Key other', c1) = 'duplicate', 'the same credential id with another key is a duplicate');
  c1 := desk.passkey_challenge(o, 'register') ->> 'challenge';
  PERFORM pg_temp.ad50_ok(desk.passkey_register(o, cred2, pub, true, 'Key two', c1) = 'ok', 'a second passkey is registered');
  r := desk.passkey_credential(o, cred);
  PERFORM pg_temp.ad50_ok(r ->> 'why' = 'ok' AND (r ->> 'prf')::boolean AND (r ->> 'sign_count')::int = 0 AND desk.passkey_credential(o2, cred) ->> 'why' = 'no_credential', 'the credential is shown to its owner only');
  -- a challenge of the wrong purpose does not work
  c2 := desk.passkey_challenge(o, 'register') ->> 'challenge';
  PERFORM pg_temp.ad50_ok(desk.passkey_assert(o, cred, 1, c2) ->> 'why' = 'bad_challenge', 'a register challenge cannot open an assertion');
  c2 := desk.passkey_challenge(o, 'assert') ->> 'challenge';
  PERFORM pg_temp.ad50_ok(desk.passkey_assert(o, cred2, 5, c2) ->> 'why' = 'ok', 'a touch is recorded (second key)');
  c3 := desk.passkey_challenge(o, 'assert') ->> 'challenge';
  PERFORM pg_temp.ad50_ok(desk.passkey_assert(o, cred2, 5, c3) ->> 'why' = 'counter_back', 'a counter that did not go up is refused (cloned authenticator)');
  c3 := desk.passkey_challenge(o, 'assert') ->> 'challenge';
  PERFORM pg_temp.ad50_ok(desk.passkey_assert(o2, cred, 1, c3) ->> 'why' = 'bad_challenge', 'another owner cannot use my challenge');
  c3 := desk.passkey_challenge(o, 'assert') ->> 'challenge';
  PERFORM pg_temp.ad50_ok(desk.passkey_assert(o, decode(repeat('c7', 32), 'hex'), 1, c3) ->> 'why' = 'no_credential', 'an unknown credential is refused');
  c3 := desk.passkey_challenge(o, 'assert') ->> 'challenge';
  r := desk.passkey_assert(o, cred, 0, c3);
  PERFORM pg_temp.ad50_ok(r ->> 'why' = 'ok', 'counter 0 stays allowed for an authenticator that never counts');
  tid := (r ->> 'touch')::bigint;
  -- the vault doors need a touch
  IF desk.key_current('security') ->> 'state' = 'none' THEN PERFORM pg_temp.ad50_ok(desk.key_event_add('security', 'publish', 'v6_pqc', repeat('9', 40), pubcert) = 'ok', 'a public certificate for security@ (selftest)'); END IF;
  SELECT e.cert_sha256 INTO sha FROM desk.fadm_key_event e WHERE e.local_part = 'security' AND e.kind IN ('publish', 'rotate') ORDER BY e.seq DESC LIMIT 1;
  ws := jsonb_build_array(jsonb_build_object('cred', repeat('a5', 32), 'salt', repeat('b2', 32), 'iv', repeat('c3', 12), 'wrapped', repeat('d4', 48)), jsonb_build_object('cred', repeat('b6', 32), 'salt', repeat('f6', 32), 'iv', repeat('07', 12), 'wrapped', repeat('18', 48)));
  PERFORM pg_temp.ad50_ok(desk.key_vault_put_touch(o, 999999999, 'security', sha, iv, ct, ws) = 'no_fresh_touch', 'no touch, no vault write');
  PERFORM pg_temp.ad50_ok(desk.key_vault_put_touch(o2, tid, 'security', sha, iv, ct, ws) = 'no_fresh_touch', 'a touch of another owner is useless');
  PERFORM pg_temp.ad50_ok(desk.key_vault_put_touch(o, tid, 'security', sha, iv, ct, ws) = 'ok', 'a fresh touch writes the vault');
  PERFORM pg_temp.ad50_ok(desk.key_vault_put_touch(o, tid, 'security', sha, iv, ct, ws) = 'no_fresh_touch', 'a touch works once');
  c3 := desk.passkey_challenge(o, 'assert') ->> 'challenge';
  tid := (desk.passkey_assert(o, cred, 3, c3) ->> 'touch')::bigint;
  r := desk.key_vault_open_ticket(o, tid, 'security');
  PERFORM pg_temp.ad50_ok(r ->> 'why' = 'ok' AND (r ->> 'ticket') ~ '^[0-9a-f]{64}$', 'a fresh touch opens a ticket');
  PERFORM pg_temp.ad50_ok(desk.key_vault_open_ticket(o, tid, 'security') ->> 'why' = 'no_fresh_touch', 'the same touch cannot open a second ticket');
  PERFORM pg_temp.ad50_ok(desk.key_vault_get('security', r ->> 'ticket') ->> 'state' = 'active', 'the ticket reads the vault');
  PERFORM pg_temp.ad50_ok((desk.passkey_audit() ->> 'prf_passkeys')::int >= 2, 'the audit counts the passkeys');
  PERFORM pg_temp.ad50_ok(jsonb_array_length(desk.passkey_list(o)) = 2 AND jsonb_array_length(desk.passkey_list(o2)) = 0, 'the list shows the owner his own passkeys only');
  -- challenge rate limit
  FOR i IN 1..32 LOOP res := desk.passkey_challenge(o, 'assert') ->> 'why'; END LOOP;
  PERFORM pg_temp.ad50_ok(res = 'rate_limited', 'the thirty-first challenge in ten minutes is refused');
  -- refusals
  ok := false; BEGIN UPDATE desk.fadm_passkey_touch SET expires_at = expires_at + interval '1 second'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  ok := false; BEGIN UPDATE desk.fadm_passkey_challenge SET used_at = now() WHERE used_at IS NOT NULL; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  ok := false; BEGIN DELETE FROM desk.fadm_passkey_touch; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  ok := false; BEGIN TRUNCATE desk.fadm_passkey_challenge; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  RAISE EXCEPTION 'AD50 selftest passed, rolling back' USING ERRCODE = 'P0BF4';
EXCEPTION WHEN SQLSTATE 'P0BF4' THEN RAISE NOTICE 'AD50 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
