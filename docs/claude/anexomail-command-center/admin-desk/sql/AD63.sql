-- SCHEMA-FIRST: AD01, AD02, AD45, AD48, AD49, AD50, AD51, AD52, AD53, AD61, AD62 (read before writing; none of them is edited)
-- ADVANCE-RESEARCH: [BL-R3A0-MIGRATE MIG-4d part 2] key transition by a signed retirement event (rotate), keys bound to their address (WebAuthn RP ID), append-only hash-chained record; the web search returned result lists only, see Rule 52 ninth entry
-- AD63 = AD01..AD62 CARRIED FORWARD (builds on AD01 desk.fadm_passkey, AD02 fadm_audit + fadm_ledger_kind, AD45 + AD48 desk.key_event_add + fadm_key_event (publish, rotate, revoke), AD49 desk.fadm_key_vault + fadm_key_vault_wrap + key_vault_put,
--   AD50 desk.passkey_take_touch, AD51 desk.key_vault_publish_touch + key_vault_orphans, AD52 desk.fadm_vault_is_owner, AD53 bridge_append_only + p_bridge_none, AD61 desk.fadm_host + fadm_host_served, AD62 keys of the served address only). None of them is edited.
-- AD63 (phase BL-R3A0-MIGRATE DOMAIN, checklist line MIG-4d part 2, SIDE: ADMIN DESK, RESOLUTION HUB): A NEW VAULT ON THE NEW ADDRESS.
-- =====================================================================================================================================================================================================
-- WHY (found by reading the installed SQL, 6 Dec 2026): after the live switch the keys of the old address cannot open the sealed vault (every security key is bound to its address). The present vault is not carried over (his decision):
--   a NEW vault is sealed on the new address. But the key log refuses a second publish while a key is active (AD51 already_published) and key_vault_put accepts only the certificate that is ACTIVE (AD49), so no door could replace the key.
-- WHAT IT ADDS: desk.fadm_vault_renew (APPEND-ONLY, hash-chained, forced RLS, foreign keys to the owner, the touch and the served address: who replaced which key with which fingerprint behind which touch, and how many keys of the served address existed);
--   desk.fadm_vault_renew_touch (the ONE door: burns ONE fresh hardware touch of the Chairman, then writes a ROTATE event in the key log; refused unless the Chairman owns two live keys of the served address AND none of them can open the active sealed vault,
--   so a working vault is never thrown away); desk.fadm_vault_renew_status (read door: what the screen must do next); desk.fadm_vault_renew_audit (self-audit: chain recomputes, every row has its rotate event); ledger words vault.renew, vault.renew.refused.
-- ADVANCE-RESEARCH: NIST SP 800-57 Part 1 key transitions (a key is retired by a signed event and a new key is made, the old key is not reused); the key stays bound to the address where its passkey lives (WebAuthn: credential bound to the RP ID); RFC 9162 style append-only, hash-chained record.
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD63-check.sql
-- WHAT IT NEVER DOES: it never reads, moves or deletes the old sealed vault (it stays as a history row), never opens a vault, never stores a secret, never touches the founder side or the awam database, never runs without a fresh touch. PUBLIC and anon have nothing.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). The door is called only behind the RFC 9421 signed vault prefix; answers leave signed by Ed25519 AND ML-DSA-65. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the new secret key is made and sealed in the browser (Rust kernel), not here; this file only retires the old key and opens the way. The old retirement packet inside the old vault cannot be opened any more; the rotate event is the retirement.
DO $pf$ BEGIN
  IF to_regprocedure('desk.key_event_add(text,text,text,text,bytea)') IS NULL OR to_regprocedure('desk.passkey_take_touch(uuid,bigint)') IS NULL OR to_regprocedure('desk.fadm_vault_is_owner(uuid)') IS NULL
     OR to_regprocedure('desk.fadm_host_served()') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL OR to_regprocedure('desk.key_vault_put(text,bytea,bytea,bytea,jsonb)') IS NULL
     OR to_regprocedure('desk.fadm_passkey_here(uuid,timestamptz)') IS NULL OR to_regclass('desk.fadm_key_vault') IS NULL OR to_regclass('desk.fadm_passkey_touch') IS NULL THEN
    RAISE EXCEPTION 'AD63 needs AD45, AD49, AD50, AD51, AD52, AD53, AD61 and AD62 first' USING ERRCODE = 'P0C30';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('vault.renew', 'high', 'BL-R3A0-MIGRATE AD63: the Chairman replaced the key of a restricted mailbox behind a fresh touch because no key of the served address can open the sealed vault (address and fingerprints only)'),
  ('vault.renew.refused', 'notice', 'BL-R3A0-MIGRATE AD63: a vault renewal was refused with a closed word (never a key)')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE RECORD (append-only, hash-chained) ------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_vault_renew (
  seq             bigint PRIMARY KEY CHECK (seq >= 1),
  owner_id        uuid   NOT NULL REFERENCES desk.fadm_owner (id),
  touch_id        bigint NOT NULL UNIQUE REFERENCES desk.fadm_passkey_touch (id),
  local_part      text   NOT NULL CHECK (local_part ~ '^[a-z0-9._-]{1,40}$'),
  served          text   NOT NULL REFERENCES desk.fadm_host (name),
  old_fingerprint text   NOT NULL CHECK (old_fingerprint ~ '^[0-9a-f]{40}$' OR old_fingerprint ~ '^[0-9a-f]{64}$'),
  new_fingerprint text   NOT NULL CHECK ((new_fingerprint ~ '^[0-9a-f]{40}$' OR new_fingerprint ~ '^[0-9a-f]{64}$') AND new_fingerprint <> old_fingerprint),
  old_version     integer NOT NULL CHECK (old_version >= 1),
  keys_here       integer NOT NULL CHECK (keys_here >= 2),
  at              timestamptz NOT NULL,
  prev_hash       bytea  NOT NULL CHECK (octet_length(prev_hash) = 32),
  hash            bytea  NOT NULL UNIQUE CHECK (octet_length(hash) = 32)
);
CREATE OR REPLACE FUNCTION desk.fadm_vault_renew_hash(p_prev bytea, p_seq bigint, p_owner uuid, p_touch bigint, p_local text, p_served text, p_old text, p_new text, p_ver integer, p_keys integer, p_at timestamptz) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(convert_to('desk.vault_renew.v1', 'UTF8') || p_prev || int8send(p_seq) || convert_to(p_owner::text, 'UTF8') || int8send(p_touch)
    || int4send(octet_length(convert_to(p_local, 'UTF8'))) || convert_to(p_local, 'UTF8') || int4send(octet_length(convert_to(p_served, 'UTF8'))) || convert_to(p_served, 'UTF8')
    || int4send(octet_length(convert_to(p_old, 'UTF8'))) || convert_to(p_old, 'UTF8') || int4send(octet_length(convert_to(p_new, 'UTF8'))) || convert_to(p_new, 'UTF8')
    || int4send(p_ver) || int4send(p_keys) || convert_to(to_char(p_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), 'UTF8'))
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_vault_renew_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE p bytea; n bigint;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_vault_renew'));          -- one writer at a time: the chain never forks
  SELECT seq, hash INTO n, p FROM desk.fadm_vault_renew ORDER BY seq DESC LIMIT 1;
  NEW.seq := coalesce(n, 0) + 1; NEW.prev_hash := coalesce(p, sha256(convert_to('desk.vault_renew.genesis.v1', 'UTF8'))); NEW.at := clock_timestamp();
  NEW.hash := desk.fadm_vault_renew_hash(NEW.prev_hash, NEW.seq, NEW.owner_id, NEW.touch_id, NEW.local_part, NEW.served, NEW.old_fingerprint, NEW.new_fingerprint, NEW.old_version, NEW.keys_here, NEW.at);
  RETURN NEW;
END $f$;
DO $tg$ BEGIN
  DROP TRIGGER IF EXISTS vault_renew_ch ON desk.fadm_vault_renew; CREATE TRIGGER vault_renew_ch BEFORE INSERT ON desk.fadm_vault_renew FOR EACH ROW EXECUTE FUNCTION desk.fadm_vault_renew_chain();
  DROP TRIGGER IF EXISTS fadm_vault_renew_ro ON desk.fadm_vault_renew; CREATE TRIGGER fadm_vault_renew_ro BEFORE UPDATE OR DELETE ON desk.fadm_vault_renew FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();   -- APPEND-ONLY
  DROP TRIGGER IF EXISTS fadm_vault_renew_tr ON desk.fadm_vault_renew; CREATE TRIGGER fadm_vault_renew_tr BEFORE TRUNCATE ON desk.fadm_vault_renew FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();
  ALTER TABLE desk.fadm_vault_renew ENABLE ROW LEVEL SECURITY;
  ALTER TABLE desk.fadm_vault_renew FORCE ROW LEVEL SECURITY;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_vault_renew' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_vault_renew FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $tg$;
REVOKE ALL ON desk.fadm_vault_renew FROM PUBLIC;

-- 2) THE STATE THE SCREEN NEEDS (one function, used by the status door and by the renew door, so the two can never disagree) ---------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_vault_renew_state(p_owner uuid, p_local text) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE srv text := desk.fadm_host_served(); afp text; asha bytea; vid bigint; ver integer; here integer; wrapped integer; st text;
BEGIN
  SELECT e.fingerprint, e.cert_sha256 INTO afp, asha FROM desk.fadm_key_event e WHERE e.local_part = p_local AND e.kind IN ('publish', 'rotate')
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq)
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event nx WHERE nx.local_part = e.local_part AND nx.kind IN ('publish', 'rotate') AND nx.seq > e.seq)
   ORDER BY e.seq DESC LIMIT 1;
  SELECT id, version INTO vid, ver FROM desk.fadm_key_vault WHERE local_part = p_local ORDER BY version DESC LIMIT 1;
  SELECT count(*) INTO here FROM desk.fadm_passkey k WHERE k.owner_id = p_owner AND k.revoked_at IS NULL AND k.rp_id = srv;
  SELECT count(*) INTO wrapped FROM desk.fadm_passkey k WHERE k.owner_id = p_owner AND k.revoked_at IS NULL AND k.rp_id = srv
     AND vid IS NOT NULL AND EXISTS (SELECT 1 FROM desk.fadm_key_vault_wrap w WHERE w.vault_id = vid AND w.credential_id = k.cred_id);
  st := CASE WHEN afp IS NULL THEN 'no_key'
             WHEN vid IS NULL THEN 'no_vault'
             WHEN wrapped > 0 THEN 'openable'
             WHEN here < 2 THEN 'needs_keys'
             ELSE 'renew' END;
  RETURN jsonb_build_object('state', st, 'served', srv, 'keys_here', here, 'wrapped_here', wrapped, 'vault_version', ver, 'active_fingerprint', afp, 'needs_keys', 2);
END $f$;
COMMENT ON FUNCTION desk.fadm_vault_renew_state(uuid, text) IS 'AD63: what the Vault screen must do next on the served address: no_key, no_vault, openable, needs_keys (add the second key first) or renew (no key of this address can open the sealed vault, so a new one is made).';

CREATE OR REPLACE FUNCTION desk.fadm_vault_renew_status(p_owner uuid, p_local text) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE ak text; vis text;
BEGIN   -- closed outcome words: ok, not_owner, bad_input, no_such_address, not_restricted
  IF p_local IS NULL OR p_local !~ '^[a-z0-9._-]{1,40}$' THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT desk.fadm_vault_is_owner(p_owner) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  SELECT kind, visibility INTO ak, vis FROM desk.fadm_address WHERE local_part = p_local;
  IF ak IS NULL THEN RETURN jsonb_build_object('why', 'no_such_address'); END IF;
  IF ak <> 'mailbox' OR vis <> 'restricted' THEN RETURN jsonb_build_object('why', 'not_restricted'); END IF;
  RETURN jsonb_build_object('why', 'ok') || desk.fadm_vault_renew_state(p_owner, p_local);
END $f$;
COMMENT ON FUNCTION desk.fadm_vault_renew_status(uuid, text) IS 'AD63: the Chairman reads whether the sealed vault can be opened with a key of the served address or must be made new; counts and words only, never a key.';

-- 3) THE ONE DOOR THAT RETIRES THE KEY -------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_vault_renew_touch(p_owner uuid, p_touch bigint, p_local text, p_fingerprint text, p_cert bytea) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '8s' SET lock_timeout = '2s' AS $f$
DECLARE ak text; vis text; s jsonb; w text; srv text;
BEGIN   -- closed answer words: ok, bad_input, not_owner, no_such_address, not_restricted, no_active_key, no_vault, vault_openable_here, needs_two_keys, no_fresh_touch, same_key, secret_key, armored, refused
  IF p_owner IS NULL OR p_touch IS NULL OR p_local IS NULL OR p_fingerprint IS NULL OR p_cert IS NULL OR p_local !~ '^[a-z0-9._-]{1,40}$' OR p_fingerprint !~ '^[0-9a-f]{64}$' OR octet_length(p_cert) NOT BETWEEN 64 AND 262144 THEN RETURN 'bad_input'; END IF;
  IF NOT desk.fadm_vault_is_owner(p_owner) THEN RETURN 'not_owner'; END IF;
  SELECT kind, visibility INTO ak, vis FROM desk.fadm_address WHERE local_part = p_local;
  IF ak IS NULL THEN RETURN 'no_such_address'; END IF;
  IF ak <> 'mailbox' OR vis <> 'restricted' THEN RETURN 'not_restricted'; END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_key_vault'));
  s := desk.fadm_vault_renew_state(p_owner, p_local); srv := s ->> 'served';
  IF s ->> 'state' = 'no_key' THEN RETURN 'no_active_key'; END IF;
  IF s ->> 'state' = 'no_vault' THEN RETURN 'no_vault'; END IF;
  IF s ->> 'state' = 'openable' THEN PERFORM desk.fadm_audit(p_owner, 'vault.renew.refused', jsonb_build_object('local', p_local, 'why', 'vault_openable_here')); RETURN 'vault_openable_here'; END IF;
  IF s ->> 'state' <> 'renew' THEN PERFORM desk.fadm_audit(p_owner, 'vault.renew.refused', jsonb_build_object('local', p_local, 'why', 'needs_two_keys')); RETURN 'needs_two_keys'; END IF;
  IF NOT desk.passkey_take_touch(p_owner, p_touch) THEN RETURN 'no_fresh_touch'; END IF;
  w := desk.key_event_add(p_local, 'rotate', 'v6_pqc', p_fingerprint, p_cert);
  IF w <> 'ok' THEN RETURN CASE WHEN w IN ('same_key', 'secret_key', 'armored', 'bad_input') THEN w ELSE 'refused' END; END IF;
  INSERT INTO desk.fadm_vault_renew (owner_id, touch_id, local_part, served, old_fingerprint, new_fingerprint, old_version, keys_here, prev_hash, hash, at)
    VALUES (p_owner, p_touch, p_local, srv, s ->> 'active_fingerprint', p_fingerprint, (s ->> 'vault_version')::int, (s ->> 'keys_here')::int, '\x00', '\x00', clock_timestamp());
  PERFORM desk.fadm_audit(p_owner, 'vault.renew', jsonb_build_object('local', p_local, 'served', srv, 'old', s ->> 'active_fingerprint', 'new', p_fingerprint));
  RETURN 'ok';
END $f$;
COMMENT ON FUNCTION desk.fadm_vault_renew_touch(uuid, bigint, text, text, bytea) IS 'AD63: ONE fresh touch of the Chairman retires the key of a restricted mailbox (rotate event in the key log) when two keys of the served address exist and none can open the sealed vault; the new vault is then sealed by key_vault_put.';

-- 4) SELF-AUDIT ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_vault_renew_audit() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
DECLARE broken bigint; norotate bigint;
BEGIN
  SELECT count(*) INTO broken FROM (SELECT s.*, lag(s.hash) OVER (ORDER BY s.seq) AS lh FROM desk.fadm_vault_renew s) q
    WHERE q.prev_hash IS DISTINCT FROM coalesce(q.lh, sha256(convert_to('desk.vault_renew.genesis.v1', 'UTF8')))
       OR q.hash <> desk.fadm_vault_renew_hash(q.prev_hash, q.seq, q.owner_id, q.touch_id, q.local_part, q.served, q.old_fingerprint, q.new_fingerprint, q.old_version, q.keys_here, q.at);
  SELECT count(*) INTO norotate FROM desk.fadm_vault_renew r WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_key_event e WHERE e.local_part = r.local_part AND e.kind = 'rotate' AND e.fingerprint = r.new_fingerprint);
  RETURN jsonb_build_object('rows', (SELECT count(*) FROM desk.fadm_vault_renew), 'broken_rows', broken, 'rows_without_rotate_event', norotate, 'ok', broken = 0 AND norotate = 0);
END $f$;
COMMENT ON FUNCTION desk.fadm_vault_renew_audit() IS 'AD63: the record recomputes and every renewal row has its rotate event in the key log.';

REVOKE ALL ON FUNCTION desk.fadm_vault_renew_hash(bytea,bigint,uuid,bigint,text,text,text,text,integer,integer,timestamptz), desk.fadm_vault_renew_chain(), desk.fadm_vault_renew_state(uuid,text), desk.fadm_vault_renew_status(uuid,text),
  desk.fadm_vault_renew_touch(uuid,bigint,text,text,bytea), desk.fadm_vault_renew_audit() FROM PUBLIC;
DO $g$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN GRANT EXECUTE ON FUNCTION desk.fadm_vault_renew_status(uuid,text), desk.fadm_vault_renew_touch(uuid,bigint,text,text,bytea), desk.fadm_vault_renew_audit() TO desk_app; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN REVOKE ALL ON FUNCTION desk.fadm_vault_renew_status(uuid,text), desk.fadm_vault_renew_touch(uuid,bigint,text,text,bytea), desk.fadm_vault_renew_audit() FROM anon; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN REVOKE ALL ON FUNCTION desk.fadm_vault_renew_status(uuid,text), desk.fadm_vault_renew_touch(uuid,bigint,text,text,bytea), desk.fadm_vault_renew_audit() FROM authenticated; END IF;
END $g$;

-- SELFTEST (rolled back; P0C31 = success) ----------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad63_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD63 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; a1 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  pub bytea := decode('04' || repeat('11', 64), 'hex'); n1 bytea := decode(repeat('b1', 32), 'hex'); n2 bytea := decode(repeat('b2', 32), 'hex');
  certA bytea := decode('c646', 'hex') || decode(repeat('22', 70), 'hex'); certB bytea := decode('c646', 'hex') || decode(repeat('44', 70), 'hex'); certC bytea := decode('c646', 'hex') || decode(repeat('55', 70), 'hex');
  fpA text := repeat('a', 64); fpB text := repeat('b', 64); fpC text := repeat('c', 64); c text; t1 bigint; t2 bigint; t3 bigint; r text; s jsonb; asha bytea; ok boolean; n0 bigint;
  sec bytea := decode('c548', 'hex') || decode(repeat('33', 72), 'hex');
  wr_old jsonb := jsonb_build_array(jsonb_build_object('cred', repeat('d1', 32), 'salt', repeat('01', 32), 'iv', repeat('02', 12), 'wrapped', repeat('03', 48)), jsonb_build_object('cred', repeat('d2', 32), 'salt', repeat('04', 32), 'iv', repeat('05', 12), 'wrapped', repeat('06', 48)));
  wr_new jsonb := jsonb_build_array(jsonb_build_object('cred', repeat('b1', 32), 'salt', repeat('07', 32), 'iv', repeat('08', 12), 'wrapped', repeat('09', 48)), jsonb_build_object('cred', repeat('b2', 32), 'salt', repeat('0a', 32), 'iv', repeat('0b', 12), 'wrapped', repeat('0c', 48)));
  ct bytea := decode('41585631', 'hex') || decode(repeat('7e', 48), 'hex');
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o63-' || sfx || '@selftest.invalid', 'AD63 Chairman', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a63-' || sfx || '@selftest.invalid', 'AD63 Executive', 'agent', NULL, true, 'active', true) RETURNING id INTO a1;
  -- an active key and a sealed vault whose keys are strangers to this owner (the keys of the old address)
  IF desk.key_current('security') ->> 'state' = 'none' THEN PERFORM pg_temp.ad63_ok(desk.key_event_add('security', 'publish', 'v6_pqc', fpA, certA) = 'ok', 'a test key is published'); END IF;
  SELECT e.cert_sha256 INTO asha FROM desk.fadm_key_event e WHERE e.local_part = 'security' AND e.kind IN ('publish', 'rotate')
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event nx WHERE nx.local_part = e.local_part AND nx.seq > e.seq AND nx.kind IN ('publish', 'rotate', 'revoke')) ORDER BY e.seq DESC LIMIT 1;
  PERFORM pg_temp.ad63_ok(asha IS NOT NULL, 'an active key exists');
  PERFORM pg_temp.ad63_ok(desk.key_vault_put('security', asha, decode(repeat('02', 12), 'hex'), ct, wr_old) = 'ok', 'a sealed vault of the old address exists');
  -- one key here
  c := desk.passkey_challenge(o, 'register') ->> 'challenge'; PERFORM pg_temp.ad63_ok(desk.passkey_register(o, n1, pub, true, 'Key one', c) = 'ok', 'the first key of this address is registered');
  c := desk.passkey_challenge(o, 'assert') ->> 'challenge'; t1 := (desk.passkey_assert(o, n1, 1, c) ->> 'touch')::bigint;
  s := desk.fadm_vault_renew_status(o, 'security');
  PERFORM pg_temp.ad63_ok(s ->> 'why' = 'ok' AND s ->> 'state' = 'needs_keys' AND (s ->> 'keys_here')::int = 1 AND (s ->> 'wrapped_here')::int = 0, 'with one key the screen is told to add the second key first');
  PERFORM pg_temp.ad63_ok(desk.fadm_vault_renew_touch(o, t1, 'security', fpB, certB) = 'needs_two_keys', 'one key is not enough');
  PERFORM pg_temp.ad63_ok(desk.fadm_vault_renew_status(a1, 'security') ->> 'why' = 'not_owner' AND desk.fadm_vault_renew_status(NULL, 'security') ->> 'why' = 'not_owner' AND desk.fadm_vault_renew_status(o, 'X!') ->> 'why' = 'bad_input', 'closed words for an Executive, nobody and a bad name');
  c := desk.passkey_challenge(o, 'register') ->> 'challenge'; PERFORM pg_temp.ad63_ok(desk.passkey_register(o, n2, pub, true, 'Key two', c) = 'ok', 'the second key is registered');
  s := desk.fadm_vault_renew_status(o, 'security');
  PERFORM pg_temp.ad63_ok(s ->> 'state' = 'renew' AND (s ->> 'keys_here')::int = 2, 'two keys here and none opens the vault: renew');
  -- refusals before the touch is used
  PERFORM pg_temp.ad63_ok(desk.fadm_vault_renew_touch(o, t1, 'security', 'xyz', certB) = 'bad_input' AND desk.fadm_vault_renew_touch(NULL, t1, 'security', fpB, certB) = 'bad_input', 'bad input is refused');
  PERFORM pg_temp.ad63_ok(desk.fadm_vault_renew_touch(a1, t1, 'security', fpB, certB) = 'not_owner', 'an Executive cannot renew');
  PERFORM pg_temp.ad63_ok(desk.fadm_vault_renew_touch(o, t1, 'nobody-here', fpB, certB) = 'no_such_address', 'an unknown address is refused');
  PERFORM pg_temp.ad63_ok(desk.fadm_vault_renew_touch(o, 999999999, 'security', fpB, certB) = 'no_fresh_touch', 'no touch, no renew');
  c := desk.passkey_challenge(o, 'assert') ->> 'challenge'; t2 := (desk.passkey_assert(o, n1, 2, c) ->> 'touch')::bigint;
  PERFORM pg_temp.ad63_ok(desk.fadm_vault_renew_touch(o, t2, 'security', fpB, sec) = 'secret_key', 'a secret key packet is refused');
  c := desk.passkey_challenge(o, 'assert') ->> 'challenge'; t2 := (desk.passkey_assert(o, n1, 3, c) ->> 'touch')::bigint;
  r := desk.fadm_vault_renew_touch(o, t2, 'security', fpB, certB);
  PERFORM pg_temp.ad63_ok(r = 'ok', 'one fresh touch renews the key (answer ' || r || ')');
  PERFORM pg_temp.ad63_ok(desk.fadm_vault_renew_touch(o, t2, 'security', fpC, certC) IN ('no_fresh_touch', 'no_vault'), 'a touch works once');
  PERFORM pg_temp.ad63_ok(desk.key_current('security') ->> 'state' <> 'none', 'the key log has the new key');
  PERFORM pg_temp.ad63_ok((SELECT count(*) = 1 FROM desk.fadm_key_event WHERE local_part = 'security' AND kind = 'rotate' AND fingerprint = fpB), 'the rotate event is in the key log');
  PERFORM pg_temp.ad63_ok((SELECT count(*) = 1 FROM desk.fadm_vault_renew WHERE owner_id = o AND touch_id = t2 AND new_fingerprint = fpB AND keys_here = 2), 'the renewal is recorded with its owner and its touch');
  PERFORM pg_temp.ad63_ok((SELECT count(*) >= 1 FROM desk.fadm_ledger WHERE kind = 'vault.renew'), 'a ledger line was written');
  PERFORM pg_temp.ad63_ok(desk.key_vault_orphans() -> 'orphans' ? 'security', 'the new key has no vault yet: the orphan audit says so, the screen seals the new vault next');
  -- the new vault wraps the two keys of this address
  PERFORM pg_temp.ad63_ok(desk.key_vault_put('security', (SELECT e.cert_sha256 FROM desk.fadm_key_event e WHERE e.local_part = 'security' AND e.kind = 'rotate' AND e.fingerprint = fpB), decode(repeat('0d', 12), 'hex'), ct, wr_new) = 'ok', 'the new vault is sealed for the two keys of this address');
  s := desk.fadm_vault_renew_status(o, 'security');
  PERFORM pg_temp.ad63_ok(s ->> 'state' = 'openable' AND (s ->> 'wrapped_here')::int = 2, 'now the keys of this address open the vault');
  c := desk.passkey_challenge(o, 'assert') ->> 'challenge'; t3 := (desk.passkey_assert(o, n2, 1, c) ->> 'touch')::bigint;
  PERFORM pg_temp.ad63_ok(desk.fadm_vault_renew_touch(o, t3, 'security', fpC, certC) = 'vault_openable_here', 'a working vault is never thrown away');
  -- record: append-only, hash chain, audit
  PERFORM pg_temp.ad63_ok((desk.fadm_vault_renew_audit() ->> 'ok')::boolean, 'the audit is clean');
  ok := false; BEGIN UPDATE desk.fadm_vault_renew SET local_part = local_part; EXCEPTION WHEN OTHERS THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  ok := false; BEGIN DELETE FROM desk.fadm_vault_renew; EXCEPTION WHEN OTHERS THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  ok := false; BEGIN TRUNCATE desk.fadm_vault_renew; EXCEPTION WHEN OTHERS THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  ok := false; BEGIN INSERT INTO desk.fadm_vault_renew (owner_id, touch_id, local_part, served, old_fingerprint, new_fingerprint, old_version, keys_here, prev_hash, hash, at) VALUES (o, t3, 'security', desk.fadm_host_served(), fpA, fpA, 1, 2, '\x00', '\x00', now()); EXCEPTION WHEN check_violation THEN ok := true; END; PERFORM pg_temp.ad63_ok(ok, 'the same fingerprint twice is refused by the table');
  ok := false; BEGIN INSERT INTO desk.fadm_vault_renew (owner_id, touch_id, local_part, served, old_fingerprint, new_fingerprint, old_version, keys_here, prev_hash, hash, at) VALUES (o, t3, 'security', desk.fadm_host_served(), fpA, fpC, 1, 1, '\x00', '\x00', now()); EXCEPTION WHEN check_violation THEN ok := true; END; PERFORM pg_temp.ad63_ok(ok, 'fewer than two keys is refused by the table');
  PERFORM pg_temp.ad63_ok(NOT has_function_privilege('public', 'desk.fadm_vault_renew_touch(uuid,bigint,text,text,bytea)', 'EXECUTE'), 'PUBLIC cannot call the door');
  RAISE EXCEPTION 'AD63 selftest passed, rolling back' USING ERRCODE = 'P0C31';
EXCEPTION WHEN SQLSTATE 'P0C31' THEN RAISE NOTICE 'AD63 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
