-- AD52 (phase SV-3 = the LOCK of the Security Vault folder, his 1 Dec 2026 15:20 haan: "ONLY HE opens it, fingerprint or QR; one SQL, one install, no subphases"). NEW file on top of AD01, AD01b, AD02, AD12, AD50; none of them is edited.
-- ======================================================================================================================================================================================================
-- HIS WORD: the Admin Desk's Security Health lives in a folder SECURITY VAULT; the folder is LOCKED and ONLY THE OWNER opens it, with a fresh fingerprint / phone-QR passkey touch. Employees (role agent) must never see it open, never reach its doors.
-- AD52 = AD01..AD51 CARRIED FORWARD. WHAT AD52 ADDS:
--   1) desk.fadm_vault_open: one row per OPEN of the folder, bound to the exact Desk session (token hash) and to the ONE passkey touch it burned; valid at most 5 minutes; a row may only be marked locked, once (user / hidden / timeout / signout / replaced). Never deleted.
--   2) doors (closed words): fadm_vault_status, fadm_vault_unlock, fadm_vault_lock, fadm_vault_gate. The gate answers true ONLY for an active OWNER whose session is still live and who has an unexpired, unlocked open row; every other role gets false (the Rust door then answers 404, never 403).
--   3) unlock needs: role owner + active + at least TWO registered passkeys (no single point of failure, no staff recovery) + one FRESH touch of that owner (desk.passkey_take_touch burns it) + not rate limited (10 refusals in 10 minutes).
--   4) ledger words vault.unlock, vault.lock, vault.denied, vault.pq_registered (closed detail: reason word, never a key, challenge or signature).
--   5) desk.fadm_vault_pq: the owner's ML-DSA-65 PUBLIC key (1952 bytes, append-only history, one live key). The private half never exists on any server: the browser kernel derives it from the passkey PRF (HKDF-SHA-256) at every touch. Unlock = the WebAuthn hardware assertion AND an ML-DSA-65 signature over the same one-time challenge (HYBRID AND, verified by the Rust door, recorded here as p_pq_ok).
--   7) desk.fadm_vault_policy (append-only): 'a device-bound session is required' set only WITH a touch and only FROM a device-bound session (no self lock-out); an open row made on a device-bound session closes AT ONCE (lock_reason dbsc_lost) if it is ever found on a session that is not device-bound (revoked or unbound), whatever the rule says.
--   6) the open row records whether the Desk session was DBSC-bound (fadm_session.dbsc_key) at the moment of the open.
-- ADVANCE-RESEARCH: [SV-3] docs/claude/B12-FINAL-PLAN-01DEC.md + the DONE ledger line of 1 Dec 2026 15:25: W3C WebAuthn L3 (userVerification required, step-up per use), NIST SP 800-63B-4 (hardware-bound, phishing-resistant, reauthentication), FIDO high-assurance enterprise paper, RFC 9421 (every vault door is signed hmac-sha512), OWASP Logging; PostgreSQL practice: SECURITY DEFINER doors with pinned search_path + statement_timeout, forced RLS deny-all, once-only guard triggers, REVOKE PUBLIC, a pure gate function the Rust door calls on every request.
-- SCHEMA-FIRST: read before writing: AD01 (desk.fadm_owner role owner|agent + active, desk.fadm_session token_hash + revoked_at + expires_at), AD02 (fadm_audit, fadm_ledger_kind), AD50 (desk.fadm_passkey, desk.fadm_passkey_touch, desk.passkey_take_touch = burns one fresh touch, the ledger-kind insert pattern, the once-only guard and p_pk_none policy pattern), AD12 (the Security Health door that this gate now stands in front of).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD52-check.sql
-- WHAT IT NEVER DOES: it never holds a key, a challenge, a signature or the PRF output; it stores ids, hashes of the session token, times and closed words. The Security Health data itself is not touched.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the four doors only, never a table right. PUBLIC has nothing.
-- HONEST LIMITS: the ML-DSA-65 hybrid touch signature (a seed sealed by the passkey PRF) is NOT in this file: no authenticator signs ML-DSA yet and the PQ part would be software-sealed; the layers that are real today are the hardware-bound WebAuthn touch, the session (DBSC when registered), the RFC 9421 hmac-sha512 signed call and the Rule 52 kernel that verifies every answer (Ed25519 + ML-DSA-65). RULE 52 COMBO: S=yes M=N/A L=yes.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_passkey_touch') IS NULL OR to_regprocedure('desk.passkey_take_touch(uuid,bigint)') IS NULL OR to_regclass('desk.fadm_session') IS NULL OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL THEN
    RAISE EXCEPTION 'AD52 needs AD01, AD02 and AD50 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('vault.unlock', 'notice', 'SV-3 AD52: the Security Vault folder was opened by its owner (fresh passkey touch, 5 minutes)'),
  ('vault.lock', 'info', 'SV-3 AD52: the Security Vault folder was locked (closed reason word only)'),
  ('vault.denied', 'notice', 'SV-3 AD52: an attempt to open the Security Vault was refused (closed reason word only)'),
  ('vault.hold', 'notice', 'SV-3 AD52: the owner kept the open Security Vault from timing out (up to 12 hours; closed words only)'),
  ('vault.policy', 'notice', 'SV-3 AD52: the owner changed the Security Vault session rule (device-bound session required or not; closed words only)'),
  ('vault.pq_registered', 'notice', 'SV-3 AD52: the owner registered the ML-DSA-65 public key of the Security Vault touch (key id only)'),
  ('ad52.selftest', 'info', 'AD52')
ON CONFLICT (kind) DO NOTHING;

CREATE TABLE IF NOT EXISTS desk.fadm_vault_open (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_id     uuid  NOT NULL REFERENCES desk.fadm_owner(id),
  session_hash bytea NOT NULL CHECK (octet_length(session_hash) = 32),
  touch_id     bigint NOT NULL REFERENCES desk.fadm_passkey_touch(id),
  opened_at    timestamptz NOT NULL DEFAULT clock_timestamp(),
  expires_at   timestamptz NOT NULL,
  dbsc_bound   boolean NOT NULL DEFAULT false,
  keep_open    boolean NOT NULL DEFAULT false,
  locked_at    timestamptz,
  lock_reason  text CHECK (lock_reason IS NULL OR lock_reason IN ('user', 'hidden', 'timeout', 'signout', 'replaced', 'dbsc_lost')),
  CHECK (expires_at > opened_at AND expires_at <= opened_at + CASE WHEN keep_open THEN interval '12 hours' ELSE interval '5 minutes' END),
  CHECK ((locked_at IS NULL) = (lock_reason IS NULL))
);
-- UPGRADE of an already installed AD52 (an earlier version of this file may already be in the database; CREATE TABLE IF NOT EXISTS leaves that table alone): bring column and CHECK up to date, idempotent.
ALTER TABLE desk.fadm_vault_open ADD COLUMN IF NOT EXISTS dbsc_bound boolean NOT NULL DEFAULT false;
ALTER TABLE desk.fadm_vault_open ADD COLUMN IF NOT EXISTS keep_open boolean NOT NULL DEFAULT false;   -- his 1 Dec 2026 16:52 order: an option so the time stops (capped at 12 hours, session-bound, still closed by hide / Lock now)
DO $k$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_vault_open'::regclass AND contype = 'c' AND pg_get_constraintdef(oid) LIKE '%keep_open%' AND pg_get_constraintdef(oid) LIKE '%expires_at%') THEN
    ALTER TABLE desk.fadm_vault_open DROP CONSTRAINT IF EXISTS fadm_vault_open_check;
    ALTER TABLE desk.fadm_vault_open ADD CONSTRAINT fadm_vault_open_check CHECK (expires_at > opened_at AND expires_at <= opened_at + CASE WHEN keep_open THEN interval '12 hours' ELSE interval '5 minutes' END);
  END IF;
END $k$;
DO $u$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_vault_open'::regclass AND conname = 'fadm_vault_open_lock_reason_check' AND pg_get_constraintdef(oid) LIKE '%dbsc_lost%') THEN
    ALTER TABLE desk.fadm_vault_open DROP CONSTRAINT IF EXISTS fadm_vault_open_lock_reason_check;
    ALTER TABLE desk.fadm_vault_open ADD CONSTRAINT fadm_vault_open_lock_reason_check CHECK (lock_reason IS NULL OR lock_reason IN ('user', 'hidden', 'timeout', 'signout', 'replaced', 'dbsc_lost'));
  END IF;
END $u$;
CREATE UNIQUE INDEX IF NOT EXISTS fadm_vault_open_touch_uq ON desk.fadm_vault_open (touch_id);
CREATE INDEX IF NOT EXISTS fadm_vault_open_live_ix ON desk.fadm_vault_open (owner_id, session_hash) WHERE locked_at IS NULL;

-- a row may only be marked locked, once; nothing else may change; never deleted
CREATE OR REPLACE FUNCTION desk.vault_open_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.locked_at IS NULL AND NEW.locked_at IS NULL AND NEW.keep_open AND NOT OLD.keep_open AND (to_jsonb(NEW) - 'keep_open' - 'expires_at') = (to_jsonb(OLD) - 'keep_open' - 'expires_at') THEN RETURN NEW; END IF;   -- the ONE other change a live row allows: HOLD (keep open, only up to opened_at + 12 hours, the CHECK caps it)
  IF TG_OP <> 'UPDATE' OR OLD.locked_at IS NOT NULL OR NEW.locked_at IS NULL OR to_jsonb(NEW) - 'locked_at' - 'lock_reason' IS DISTINCT FROM to_jsonb(OLD) - 'locked_at' - 'lock_reason' THEN
    RAISE EXCEPTION 'a vault open row can only be marked locked, once' USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $f$;
ALTER TABLE desk.fadm_vault_open ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_vault_open FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_vault_open FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_vault_open' AND policyname = 'p_vault_none') THEN
    CREATE POLICY p_vault_none ON desk.fadm_vault_open FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;
DROP TRIGGER IF EXISTS vault_once ON desk.fadm_vault_open;
CREATE TRIGGER vault_once BEFORE UPDATE OR DELETE ON desk.fadm_vault_open FOR EACH ROW EXECUTE FUNCTION desk.vault_open_guard();
CREATE OR REPLACE FUNCTION desk.vault_open_truncate_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$ BEGIN RAISE EXCEPTION 'vault open rows are never deleted' USING ERRCODE = 'insufficient_privilege'; END $f$;
DROP TRIGGER IF EXISTS vault_trunc ON desk.fadm_vault_open;
CREATE TRIGGER vault_trunc BEFORE TRUNCATE ON desk.fadm_vault_open FOR EACH STATEMENT EXECUTE FUNCTION desk.vault_open_truncate_guard();

-- the owner's ML-DSA-65 public key: append-only history, ONE live key (a new key revokes the old one, with a fresh touch)
CREATE TABLE IF NOT EXISTS desk.fadm_vault_pq (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_id      uuid  NOT NULL REFERENCES desk.fadm_owner(id),
  pq_public     bytea NOT NULL CHECK (octet_length(pq_public) = 1952),
  kid           text  NOT NULL CHECK (kid ~ '^[0-9a-f]{16}$'),
  touch_id      bigint NOT NULL REFERENCES desk.fadm_passkey_touch(id),
  registered_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  revoked_at    timestamptz
);
CREATE UNIQUE INDEX IF NOT EXISTS fadm_vault_pq_live_uq ON desk.fadm_vault_pq (owner_id) WHERE revoked_at IS NULL;
CREATE UNIQUE INDEX IF NOT EXISTS fadm_vault_pq_touch_uq ON desk.fadm_vault_pq (touch_id);
CREATE OR REPLACE FUNCTION desk.vault_pq_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN
  IF TG_OP <> 'UPDATE' OR OLD.revoked_at IS NOT NULL OR NEW.revoked_at IS NULL OR to_jsonb(NEW) - 'revoked_at' IS DISTINCT FROM to_jsonb(OLD) - 'revoked_at' THEN
    RAISE EXCEPTION 'a vault key row can only be marked revoked, once' USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $f$;
ALTER TABLE desk.fadm_vault_pq ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_vault_pq FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_vault_pq FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_vault_pq' AND policyname = 'p_vaultpq_none') THEN
    CREATE POLICY p_vaultpq_none ON desk.fadm_vault_pq FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;
DROP TRIGGER IF EXISTS vaultpq_once ON desk.fadm_vault_pq;
CREATE TRIGGER vaultpq_once BEFORE UPDATE OR DELETE ON desk.fadm_vault_pq FOR EACH ROW EXECUTE FUNCTION desk.vault_pq_guard();
CREATE OR REPLACE FUNCTION desk.vault_pq_truncate_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$ BEGIN RAISE EXCEPTION 'vault key rows are never deleted' USING ERRCODE = 'insufficient_privilege'; END $f$;
DROP TRIGGER IF EXISTS vaultpq_trunc ON desk.fadm_vault_pq;
CREATE TRIGGER vaultpq_trunc BEFORE TRUNCATE ON desk.fadm_vault_pq FOR EACH STATEMENT EXECUTE FUNCTION desk.vault_pq_truncate_guard();

-- the owner test: an ACTIVE account with role owner. Anybody else (agent, unknown, null) is not.
CREATE OR REPLACE FUNCTION desk.fadm_vault_is_owner(p_owner uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active AND status = 'active')
$f$;

-- the live-session test: this exact Desk session token, not revoked, not expired, of that owner
CREATE OR REPLACE FUNCTION desk.fadm_vault_session_ok(p_owner uuid, p_th bytea) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT p_th IS NOT NULL AND EXISTS (SELECT 1 FROM desk.fadm_session s WHERE s.owner_id = p_owner AND s.token_hash = p_th AND s.aud = 'desk' AND s.revoked_at IS NULL AND s.expires_at > now())
$f$;

-- THE SESSION RULE (DBSC): is a device-bound session REQUIRED to open the vault? Append-only history, the newest row is the rule, no row = not required (observe: the Desk's own DBSC mode stays the first line of defence).
-- Changing it needs the owner, a live session and ONE fresh touch (burned). A vault that was opened on a device-bound session closes AT ONCE if that binding is lost, whatever this rule says.
CREATE TABLE IF NOT EXISTS desk.fadm_vault_policy (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_id    uuid  NOT NULL REFERENCES desk.fadm_owner(id),
  require_dbsc boolean NOT NULL,
  touch_id    bigint NOT NULL REFERENCES desk.fadm_passkey_touch(id),
  set_at      timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE UNIQUE INDEX IF NOT EXISTS fadm_vault_policy_touch_uq ON desk.fadm_vault_policy (touch_id);
CREATE INDEX IF NOT EXISTS fadm_vault_policy_owner_ix ON desk.fadm_vault_policy (owner_id, id DESC);
CREATE OR REPLACE FUNCTION desk.vault_policy_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$ BEGIN RAISE EXCEPTION 'the vault rule history is append-only' USING ERRCODE = 'insufficient_privilege'; END $f$;
ALTER TABLE desk.fadm_vault_policy ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_vault_policy FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_vault_policy FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_vault_policy' AND policyname = 'p_vaultpolicy_none') THEN
    CREATE POLICY p_vaultpolicy_none ON desk.fadm_vault_policy FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;
DROP TRIGGER IF EXISTS vaultpolicy_row ON desk.fadm_vault_policy;
CREATE TRIGGER vaultpolicy_row BEFORE UPDATE OR DELETE ON desk.fadm_vault_policy FOR EACH ROW EXECUTE FUNCTION desk.vault_policy_guard();
DROP TRIGGER IF EXISTS vaultpolicy_trunc ON desk.fadm_vault_policy;
CREATE TRIGGER vaultpolicy_trunc BEFORE TRUNCATE ON desk.fadm_vault_policy FOR EACH STATEMENT EXECUTE FUNCTION desk.vault_policy_guard();

CREATE OR REPLACE FUNCTION desk.fadm_vault_require_dbsc(p_owner uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT coalesce((SELECT require_dbsc FROM desk.fadm_vault_policy WHERE owner_id = p_owner ORDER BY id DESC LIMIT 1), false)
$f$;
-- is THIS Desk session bound to the device (the browser registered its DBSC key)?
CREATE OR REPLACE FUNCTION desk.fadm_vault_dbsc_ok(p_owner uuid, p_th bytea) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT p_th IS NOT NULL AND EXISTS (SELECT 1 FROM desk.fadm_session s WHERE s.owner_id = p_owner AND s.token_hash = p_th AND s.dbsc_key IS NOT NULL AND s.revoked_at IS NULL )   -- bound = the browser registered its device key (frozen once set). The LIVE proof (the bound cookie on every call) is Rust enforce_ok in the door guard; a refresh timestamp is NOT used here: in observe mode it is not kept fresh (found live 1 Dec 2026 16:36)
$f$;

-- THE GATE (pure read, called on every request by the Rust door): true only for the owner, in a live session, with an unexpired unlocked open row
CREATE OR REPLACE FUNCTION desk.fadm_vault_gate(p_owner uuid, p_th bytea) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT desk.fadm_vault_is_owner(p_owner) AND desk.fadm_vault_session_ok(p_owner, p_th)
     AND EXISTS (SELECT 1 FROM desk.fadm_vault_open v WHERE v.owner_id = p_owner AND v.session_hash = p_th AND v.locked_at IS NULL AND v.expires_at > clock_timestamp()
                 AND (NOT v.dbsc_bound OR desk.fadm_vault_dbsc_ok(p_owner, p_th)))          -- binding lost = closed at once
     AND (NOT desk.fadm_vault_require_dbsc(p_owner) OR desk.fadm_vault_dbsc_ok(p_owner, p_th))   -- the rule: device-bound session required
$f$;

-- STATUS: who is asking? {owner:false} for everybody but the owner (the folder is then simply not there); for the owner: open or locked, seconds left, how many passkeys. Expired rows are marked locked/timeout here (ledger line once).
CREATE OR REPLACE FUNCTION desk.fadm_vault_status(p_owner uuid, p_th bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE n integer; keys integer; secs integer; ex integer;
BEGIN
  IF NOT desk.fadm_vault_is_owner(p_owner) THEN RETURN jsonb_build_object('owner', false); END IF;
  UPDATE desk.fadm_vault_open SET locked_at = clock_timestamp(), lock_reason = 'timeout' WHERE owner_id = p_owner AND session_hash = p_th AND locked_at IS NULL AND expires_at <= clock_timestamp();
  GET DIAGNOSTICS ex = ROW_COUNT;
  IF ex > 0 THEN PERFORM desk.fadm_audit(p_owner, 'vault.lock', jsonb_build_object('why', 'timeout')); END IF;
  UPDATE desk.fadm_vault_open v SET locked_at = clock_timestamp(), lock_reason = 'dbsc_lost' WHERE v.owner_id = p_owner AND v.session_hash = p_th AND v.locked_at IS NULL AND v.dbsc_bound AND NOT desk.fadm_vault_dbsc_ok(p_owner, p_th);
  GET DIAGNOSTICS ex = ROW_COUNT;
  IF ex > 0 THEN PERFORM desk.fadm_audit(p_owner, 'vault.lock', jsonb_build_object('why', 'dbsc_lost')); END IF;
  SELECT count(*) INTO keys FROM desk.fadm_passkey WHERE owner_id = p_owner AND revoked_at IS NULL;
  SELECT greatest(0, ceil(extract(epoch FROM max(expires_at) - clock_timestamp()))::int) INTO secs FROM desk.fadm_vault_open WHERE owner_id = p_owner AND session_hash = p_th AND locked_at IS NULL AND expires_at > clock_timestamp();
  n := coalesce(secs, 0);
  RETURN jsonb_build_object('owner', true, 'open', n > 0 AND desk.fadm_vault_gate(p_owner, p_th), 'seconds_left', n, 'dbsc', desk.fadm_vault_dbsc_ok(p_owner, p_th), 'dbsc_required', desk.fadm_vault_require_dbsc(p_owner), 'keep_open', EXISTS (SELECT 1 FROM desk.fadm_vault_open WHERE owner_id = p_owner AND session_hash = p_th AND locked_at IS NULL AND keep_open AND expires_at > clock_timestamp()), 'keys', keys, 'needs_keys', 2, 'pq_key', EXISTS (SELECT 1 FROM desk.fadm_vault_pq WHERE owner_id = p_owner AND revoked_at IS NULL));
END $f$;

-- PQ KEY: register (or rotate) the owner's ML-DSA-65 public key. Owner + live session + ONE fresh touch (burned) + a well-formed key; the old live key is revoked, never deleted. Closed words.
CREATE OR REPLACE FUNCTION desk.fadm_vault_pq_register(p_owner uuid, p_touch bigint, p_th bytea, p_pub bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE k text;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.vault_pq:' || coalesce(p_owner::text, ''), 0));   -- one writer per owner: two parallel registrations cannot both win
  IF NOT desk.fadm_vault_is_owner(p_owner) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF NOT desk.fadm_vault_session_ok(p_owner, p_th) THEN RETURN jsonb_build_object('why', 'no_session'); END IF;
  IF p_pub IS NULL OR octet_length(p_pub) <> 1952 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_vault_pq WHERE owner_id = p_owner AND revoked_at IS NULL AND pq_public = p_pub) THEN   -- IDEMPOTENT: the same live key twice is success, no touch burned, nothing written
    RETURN jsonb_build_object('why', 'ok', 'kid', substr(encode(sha256(p_pub), 'hex'), 1, 16), 'again', true);
  END IF;
  IF NOT desk.passkey_take_touch(p_owner, p_touch) THEN PERFORM desk.fadm_audit(p_owner, 'vault.denied', jsonb_build_object('why', 'no_fresh_touch')); RETURN jsonb_build_object('why', 'no_fresh_touch'); END IF;
  k := substr(encode(sha256(p_pub), 'hex'), 1, 16);
  UPDATE desk.fadm_vault_pq SET revoked_at = clock_timestamp() WHERE owner_id = p_owner AND revoked_at IS NULL;
  INSERT INTO desk.fadm_vault_pq (owner_id, pq_public, kid, touch_id) VALUES (p_owner, p_pub, k, p_touch);
  PERFORM desk.fadm_audit(p_owner, 'vault.pq_registered', jsonb_build_object('kid', k));
  RETURN jsonb_build_object('why', 'ok', 'kid', k);
END $f$;

-- PQ KEY read: the live public key (hex) of this owner, for the Rust door to verify the ML-DSA half of the touch; NULL when none.
CREATE OR REPLACE FUNCTION desk.fadm_vault_pq_get(p_owner uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT CASE WHEN NOT desk.fadm_vault_is_owner(p_owner) THEN jsonb_build_object('why', 'not_owner')
              ELSE coalesce((SELECT jsonb_build_object('why', 'ok', 'pq_public', encode(pq_public, 'hex'), 'kid', kid) FROM desk.fadm_vault_pq WHERE owner_id = p_owner AND revoked_at IS NULL), jsonb_build_object('why', 'no_pq_key')) END
$f$;

-- POLICY set: owner + live session + ONE fresh touch (burned). IDEMPOTENT: the same rule twice is success, nothing written, no touch burned. One writer per owner.
CREATE OR REPLACE FUNCTION desk.fadm_vault_policy_set(p_owner uuid, p_touch bigint, p_th bytea, p_require boolean) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.vault_policy:' || coalesce(p_owner::text, ''), 0));
  IF NOT desk.fadm_vault_is_owner(p_owner) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF NOT desk.fadm_vault_session_ok(p_owner, p_th) THEN RETURN jsonb_build_object('why', 'no_session'); END IF;
  IF p_require IS NULL THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF p_require AND NOT desk.fadm_vault_dbsc_ok(p_owner, p_th) THEN RETURN jsonb_build_object('why', 'needs_dbsc'); END IF;   -- never lock yourself out: you can require a device-bound session only FROM a device-bound session
  IF desk.fadm_vault_require_dbsc(p_owner) = p_require AND EXISTS (SELECT 1 FROM desk.fadm_vault_policy WHERE owner_id = p_owner) THEN RETURN jsonb_build_object('why', 'ok', 'require_dbsc', p_require, 'again', true); END IF;
  IF NOT desk.passkey_take_touch(p_owner, p_touch) THEN PERFORM desk.fadm_audit(p_owner, 'vault.denied', jsonb_build_object('why', 'no_fresh_touch')); RETURN jsonb_build_object('why', 'no_fresh_touch'); END IF;
  INSERT INTO desk.fadm_vault_policy (owner_id, require_dbsc, touch_id) VALUES (p_owner, p_require, p_touch);
  PERFORM desk.fadm_audit(p_owner, 'vault.policy', jsonb_build_object('require_dbsc', p_require));
  RETURN jsonb_build_object('why', 'ok', 'require_dbsc', p_require);
END $f$;

-- UNLOCK (HYBRID AND): owner + live session + not rate limited + two passkeys + a registered ML-DSA key + the Rust door verified BOTH the WebAuthn assertion (touch) and the ML-DSA-65 signature (p_pq_ok) + ONE fresh touch (burned) -> a new open row, 5 minutes, bound to this session. Closed words.
DROP FUNCTION IF EXISTS desk.fadm_vault_unlock(uuid, bigint, bytea, boolean);   -- the old 4-argument form is replaced by the 5-argument one (keep option)
CREATE OR REPLACE FUNCTION desk.fadm_vault_unlock(p_owner uuid, p_touch bigint, p_th bytea, p_pq_ok boolean, p_keep boolean DEFAULT false) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE keys integer; w text; bound boolean; t0 timestamptz; keep boolean := coalesce(p_keep, false); span interval;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.vault_open:' || coalesce(p_owner::text, ''), 0));   -- one opener per owner: two parallel unlocks cannot both write a live open row
  IF NOT desk.fadm_vault_is_owner(p_owner) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;   -- an agent leaves no trace here: the Rust door answers 404 before it ever calls this
  IF NOT desk.fadm_vault_session_ok(p_owner, p_th) THEN RETURN jsonb_build_object('why', 'no_session'); END IF;
  IF (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'vault.denied' AND actor = p_owner AND ts > clock_timestamp() - interval '10 minutes') >= 10 THEN RETURN jsonb_build_object('why', 'rate_limited'); END IF;
  SELECT count(*) INTO keys FROM desk.fadm_passkey WHERE owner_id = p_owner AND revoked_at IS NULL;
  IF keys < 2 THEN w := 'needs_two_keys';
  ELSIF NOT EXISTS (SELECT 1 FROM desk.fadm_vault_pq WHERE owner_id = p_owner AND revoked_at IS NULL) THEN w := 'needs_pq_key';
  ELSIF p_pq_ok IS NOT TRUE THEN w := 'bad_pq';
  ELSIF desk.fadm_vault_require_dbsc(p_owner) AND NOT desk.fadm_vault_dbsc_ok(p_owner, p_th) THEN w := 'needs_dbsc';
  ELSIF NOT desk.passkey_take_touch(p_owner, p_touch) THEN w := 'no_fresh_touch'; END IF;
  IF w IS NOT NULL THEN PERFORM desk.fadm_audit(p_owner, 'vault.denied', jsonb_build_object('why', w)); RETURN jsonb_build_object('why', w); END IF;
  SELECT s.dbsc_key IS NOT NULL INTO bound FROM desk.fadm_session s WHERE s.token_hash = p_th AND s.owner_id = p_owner;
  UPDATE desk.fadm_vault_open SET locked_at = clock_timestamp(), lock_reason = 'replaced' WHERE owner_id = p_owner AND session_hash = p_th AND locked_at IS NULL;
  t0 := clock_timestamp();   -- ONE clock reading for both columns: two readings can differ by a microsecond and the 5 minute CHECK would refuse the row (found on his server, 1 Dec 2026 15:46)
  span := CASE WHEN keep THEN interval '12 hours' ELSE interval '5 minutes' END;
  INSERT INTO desk.fadm_vault_open (owner_id, session_hash, touch_id, opened_at, expires_at, dbsc_bound, keep_open) VALUES (p_owner, p_th, p_touch, t0, t0 + span, coalesce(bound, false), keep);
  PERFORM desk.fadm_audit(p_owner, 'vault.unlock', jsonb_build_object('minutes', CASE WHEN keep THEN 720 ELSE 5 END, 'keep_open', keep, 'keys', keys, 'hybrid', true, 'dbsc_bound', coalesce(bound, false), 'pq_kid', (SELECT kid FROM desk.fadm_vault_pq WHERE owner_id = p_owner AND revoked_at IS NULL)));
  RETURN jsonb_build_object('why', 'ok', 'seconds_left', CASE WHEN keep THEN 43200 ELSE 300 END, 'keep_open', keep);
END $f$;

-- HOLD (his 1 Dec 2026 17:19 order: the option is INSIDE the open vault, not on the locked screen): an open vault of this owner's live session may be kept from timing out, up to 12 hours after it opened. No new touch (the hybrid touch already opened it). IDEMPOTENT: holding twice is success, nothing written twice. One writer per owner.
CREATE OR REPLACE FUNCTION desk.fadm_vault_keep(p_owner uuid, p_th bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE n integer; secs integer;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.vault_open:' || coalesce(p_owner::text, ''), 0));
  IF NOT desk.fadm_vault_is_owner(p_owner) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  IF NOT desk.fadm_vault_gate(p_owner, p_th) THEN RETURN jsonb_build_object('why', 'locked'); END IF;
  UPDATE desk.fadm_vault_open SET keep_open = true, expires_at = opened_at + interval '12 hours' WHERE owner_id = p_owner AND session_hash = p_th AND locked_at IS NULL AND NOT keep_open AND expires_at > clock_timestamp();
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n > 0 THEN PERFORM desk.fadm_audit(p_owner, 'vault.hold', jsonb_build_object('hours', 12)); END IF;
  SELECT greatest(0, ceil(extract(epoch FROM max(expires_at) - clock_timestamp()))::int) INTO secs FROM desk.fadm_vault_open WHERE owner_id = p_owner AND session_hash = p_th AND locked_at IS NULL;
  RETURN jsonb_build_object('why', 'ok', 'keep_open', true, 'seconds_left', coalesce(secs, 0));
END $f$;

-- LOCK: closes this session's open rows with a closed reason (user, hidden, timeout, signout)
CREATE OR REPLACE FUNCTION desk.fadm_vault_lock(p_owner uuid, p_th bytea, p_reason text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE n integer; r text := CASE WHEN p_reason IN ('user', 'hidden', 'timeout', 'signout') THEN p_reason ELSE 'user' END;
BEGIN
  IF NOT desk.fadm_vault_is_owner(p_owner) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  UPDATE desk.fadm_vault_open SET locked_at = clock_timestamp(), lock_reason = r WHERE owner_id = p_owner AND session_hash = p_th AND locked_at IS NULL;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n > 0 THEN PERFORM desk.fadm_audit(p_owner, 'vault.lock', jsonb_build_object('why', r)); END IF;
  RETURN jsonb_build_object('why', 'ok', 'locked', n);
END $f$;

REVOKE ALL ON FUNCTION desk.vault_open_guard(), desk.vault_open_truncate_guard(), desk.fadm_vault_is_owner(uuid), desk.fadm_vault_session_ok(uuid, bytea), desk.fadm_vault_gate(uuid, bytea), desk.fadm_vault_status(uuid, bytea), desk.fadm_vault_unlock(uuid, bigint, bytea, boolean, boolean), desk.fadm_vault_lock(uuid, bytea, text), desk.fadm_vault_keep(uuid, bytea), desk.fadm_vault_pq_register(uuid, bigint, bytea, bytea), desk.fadm_vault_pq_get(uuid), desk.vault_pq_guard(), desk.vault_pq_truncate_guard(), desk.vault_policy_guard(), desk.fadm_vault_require_dbsc(uuid), desk.fadm_vault_dbsc_ok(uuid, bytea), desk.fadm_vault_policy_set(uuid, bigint, bytea, boolean) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  GRANT EXECUTE ON FUNCTION desk.fadm_vault_gate(uuid, bytea), desk.fadm_vault_status(uuid, bytea), desk.fadm_vault_unlock(uuid, bigint, bytea, boolean, boolean), desk.fadm_vault_lock(uuid, bytea, text), desk.fadm_vault_keep(uuid, bytea), desk.fadm_vault_pq_register(uuid, bigint, bytea, bytea), desk.fadm_vault_pq_get(uuid), desk.fadm_vault_policy_set(uuid, bigint, bytea, boolean) TO desk_app;
END IF; END $g$;

-- SELFTEST (rolled back; P0BF5 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad52_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD52 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; o2 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  pub bytea := decode('04' || repeat('11', 64), 'hex'); k1 uuid; k2 uuid; th bytea := sha256(convert_to('ad52-' || sfx, 'UTF8')); th2 bytea := sha256(convert_to('ad52b-' || sfx, 'UTF8'));
  t1 bigint; tr bigint; tp bigint; t0x timestamptz; th3 bytea := sha256(convert_to('ad52c-' || replace(gen_random_uuid()::text, '-', ''), 'UTF8')); pqk bytea := decode(repeat('5a', 1952), 'hex'); t2 bigint; t3 bigint; t4 bigint; r jsonb; ok boolean; i integer; res text;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash) VALUES ('o52-' || sfx || '@selftest.invalid', 'AD52 Owner', 'owner', h) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a52-' || sfx || '@selftest.invalid', 'AD52 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  INSERT INTO desk.fadm_session (owner_id, token_hash, expires_at) VALUES (o, th, now() + interval '1 hour');
  INSERT INTO desk.fadm_passkey (owner_id, cred_id, public_key) VALUES (o, decode(repeat('a1', 32), 'hex'), pub) RETURNING id INTO k1;
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k1, clock_timestamp() + interval '50 seconds') RETURNING id INTO t1;
  -- everybody but the owner is outside
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_gate(o2, th2) IS FALSE AND desk.fadm_vault_gate(NULL, NULL) IS FALSE AND desk.fadm_vault_gate(o, th) IS FALSE, 'the gate is closed for an agent, for nobody, and for the owner before an open');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_status(o2, th2) = jsonb_build_object('owner', false) AND desk.fadm_vault_status(NULL, NULL) = jsonb_build_object('owner', false), 'an agent and nobody see {owner:false}');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_unlock(o2, t1, th2, true) ->> 'why' = 'not_owner' AND desk.fadm_vault_unlock(NULL, NULL, NULL, true) ->> 'why' = 'not_owner', 'an agent cannot unlock');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_lock(o2, th2, 'user') ->> 'why' = 'not_owner', 'an agent cannot lock either (nothing to do)');
  PERFORM pg_temp.ad52_ok((desk.fadm_vault_status(o, th) ->> 'owner')::boolean AND NOT (desk.fadm_vault_status(o, th) ->> 'open')::boolean AND (desk.fadm_vault_status(o, th) ->> 'keys')::int = 1, 'the owner sees a locked folder and one key');
  -- two keys minimum
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_unlock(o, t1, th, true) ->> 'why' = 'needs_two_keys', 'one passkey is not enough (no single point of failure)');
  PERFORM pg_temp.ad52_ok(EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'vault.denied' AND actor = o), 'a refusal is written to the ledger');
  INSERT INTO desk.fadm_passkey (owner_id, cred_id, public_key) VALUES (o, decode(repeat('b2', 32), 'hex'), pub) RETURNING id INTO k2;
  -- the post-quantum half: no ML-DSA key registered = no open; a bad signature = no open (and the touch is NOT burned)
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_unlock(o, t1, th, true) ->> 'why' = 'needs_pq_key', 'two passkeys but no ML-DSA-65 key: no open');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_pq_register(o2, t1, th2, pqk) ->> 'why' = 'not_owner', 'an agent cannot register a vault key');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_pq_register(o, t1, th, decode('00', 'hex')) ->> 'why' = 'bad_input', 'a malformed ML-DSA key is refused');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_pq_register(o, 999999999, th, pqk) ->> 'why' = 'no_fresh_touch', 'registering a key needs a fresh touch');
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k1, clock_timestamp() + interval '50 seconds') RETURNING id INTO tr;
  r := desk.fadm_vault_pq_register(o, tr, th, pqk);
  PERFORM pg_temp.ad52_ok(r ->> 'why' = 'ok' AND (r ->> 'kid') ~ '^[0-9a-f]{16}$' AND EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'vault.pq_registered' AND actor = o), 'the owner registers the ML-DSA key with a touch, and it is in the ledger');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_pq_get(o) ->> 'why' = 'ok' AND desk.fadm_vault_pq_get(o2) ->> 'why' = 'not_owner', 'only the owner can read the live public key');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_unlock(o, t1, th, false) ->> 'why' = 'bad_pq', 'a failed ML-DSA check refuses (HYBRID AND)');
  -- no touch, no open
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_unlock(o, 999999999, th, true) ->> 'why' = 'no_fresh_touch', 'no touch, no open');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_unlock(o, t1, sha256(convert_to('other', 'UTF8')), true) ->> 'why' = 'no_session', 'a session that is not the owner''s cannot open');
  -- a fresh touch opens
  r := desk.fadm_vault_unlock(o, t1, th, true);
  PERFORM pg_temp.ad52_ok(r ->> 'why' = 'ok' AND (r ->> 'seconds_left')::int = 300, 'a fresh touch opens for 5 minutes');
  PERFORM pg_temp.ad52_ok((SELECT expires_at - opened_at FROM desk.fadm_vault_open WHERE owner_id = o AND locked_at IS NULL) = interval '5 minutes', 'an open row lasts exactly 5 minutes (one clock reading, never 1 microsecond more)');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_gate(o, th) IS TRUE AND desk.fadm_vault_gate(o, th2) IS FALSE, 'the gate is open for this session only');
  PERFORM pg_temp.ad52_ok((desk.fadm_vault_status(o, th) ->> 'open')::boolean AND (desk.fadm_vault_status(o, th) ->> 'seconds_left')::int BETWEEN 1 AND 300, 'status says open with the seconds left');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_unlock(o, t1, th, true) ->> 'why' = 'no_fresh_touch', 'a touch works once');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_keep(o, th2) ->> 'why' = 'locked' AND desk.fadm_vault_keep(o2, th) ->> 'why' = 'not_owner', 'hold: another session finds it locked, an agent is not the owner');
  r := desk.fadm_vault_keep(o, th);
  PERFORM pg_temp.ad52_ok(r ->> 'why' = 'ok' AND (SELECT keep_open AND expires_at = opened_at + interval '12 hours' FROM desk.fadm_vault_open WHERE owner_id = o AND locked_at IS NULL), 'hold keeps the open vault up to 12 hours after it opened, no new touch');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_keep(o, th) ->> 'why' = 'ok' AND (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'vault.hold' AND actor = o) = 1, 'hold twice is success and writes one ledger line (IDEMPOTENT)');
  ok := false; BEGIN UPDATE desk.fadm_vault_open SET expires_at = expires_at + interval '1 hour' WHERE owner_id = o AND locked_at IS NULL; EXCEPTION WHEN insufficient_privilege OR check_violation THEN ok := true; END; PERFORM pg_temp.ad52_ok(ok, 'a held row cannot be stretched further');
  -- a second touch replaces the first open
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k2, clock_timestamp() + interval '50 seconds') RETURNING id INTO t2;
  r := desk.fadm_vault_unlock(o, t2, th, true);   -- (own statement: a sub-select in the same statement would not see the function's writes)
  PERFORM pg_temp.ad52_ok(r ->> 'why' = 'ok' AND (SELECT count(*) FROM desk.fadm_vault_open WHERE owner_id = o AND locked_at IS NULL) = 1 AND (SELECT count(*) FROM desk.fadm_vault_open WHERE owner_id = o AND lock_reason = 'replaced') = 1, 'a new open replaces the old one');
  PERFORM pg_temp.ad52_ok((SELECT dbsc_bound FROM desk.fadm_vault_open WHERE owner_id = o AND locked_at IS NULL) IS FALSE AND EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'vault.unlock' AND actor = o AND detail ->> 'hybrid' = 'true' AND detail ->> 'dbsc_bound' = 'false'), 'the open row and the ledger record that the session was NOT DBSC-bound');
  r := desk.fadm_vault_pq_register(o, 999999999, th, pqk);
  PERFORM pg_temp.ad52_ok(r ->> 'why' = 'ok' AND r ->> 'again' = 'true' AND (SELECT count(*) FROM desk.fadm_vault_pq WHERE owner_id = o) = 1, 'registering the same live key twice is success and writes nothing (idempotent)');
  -- a rotated key revokes the old one; history stays
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k2, clock_timestamp() + interval '50 seconds') RETURNING id INTO tr;
  r := desk.fadm_vault_pq_register(o, tr, th, decode(repeat('6b', 1952), 'hex'));
  PERFORM pg_temp.ad52_ok(r ->> 'why' = 'ok' AND (SELECT count(*) FROM desk.fadm_vault_pq WHERE owner_id = o) = 2 AND (SELECT count(*) FROM desk.fadm_vault_pq WHERE owner_id = o AND revoked_at IS NULL) = 1, 'a new key revokes the old, history stays');
  ok := false; BEGIN DELETE FROM desk.fadm_vault_pq; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad52_ok(ok, 'a vault key row cannot be deleted');
  ok := false; BEGIN UPDATE desk.fadm_vault_pq SET kid = 'ffffffffffffffff'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad52_ok(ok, 'a vault key row can only be revoked');
  ok := false; BEGIN TRUNCATE desk.fadm_vault_pq; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad52_ok(ok, 'the key table cannot be truncated');
  -- lock
  r := desk.fadm_vault_lock(o, th, 'hidden');
  PERFORM pg_temp.ad52_ok(r ->> 'locked' = '1' AND desk.fadm_vault_gate(o, th) IS FALSE, 'lock closes the gate at once');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_lock(o, th, 'user') ->> 'locked' = '0', 'locking twice changes nothing');
  PERFORM pg_temp.ad52_ok(EXISTS (SELECT 1 FROM desk.fadm_vault_open WHERE owner_id = o AND lock_reason = 'hidden'), 'the reason word is kept');
  -- the session ends, the vault ends
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k1, clock_timestamp() + interval '50 seconds') RETURNING id INTO t3;
  r := desk.fadm_vault_unlock(o, t3, th, true);
  PERFORM pg_temp.ad52_ok(r ->> 'why' = 'ok' AND desk.fadm_vault_gate(o, th) IS TRUE, 'opened again');
  UPDATE desk.fadm_session SET revoked_at = now() WHERE token_hash = th;
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_gate(o, th) IS FALSE, 'a signed-out session closes the vault');
  UPDATE desk.fadm_session SET revoked_at = NULL WHERE token_hash = th;
  -- the five minutes are a hard limit: an old open row never passes
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k2, clock_timestamp() + interval '50 seconds') RETURNING id INTO t4;
  UPDATE desk.fadm_vault_open SET locked_at = clock_timestamp(), lock_reason = 'user' WHERE owner_id = o AND locked_at IS NULL;
  INSERT INTO desk.fadm_vault_open (owner_id, session_hash, touch_id, opened_at, expires_at) VALUES (o, th, t4, clock_timestamp() - interval '10 minutes', clock_timestamp() - interval '6 minutes');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_gate(o, th) IS FALSE, 'an expired open never passes');
  r := desk.fadm_vault_status(o, th);
  PERFORM pg_temp.ad52_ok(r ->> 'open' = 'false' AND EXISTS (SELECT 1 FROM desk.fadm_vault_open WHERE owner_id = o AND lock_reason = 'timeout'), 'status marks the expired open as timeout');
  ok := false; BEGIN INSERT INTO desk.fadm_vault_open (owner_id, session_hash, touch_id, opened_at, expires_at) VALUES (o, th, 1, clock_timestamp(), clock_timestamp() + interval '6 minutes'); EXCEPTION WHEN check_violation THEN ok := true; END; PERFORM pg_temp.ad52_ok(ok, 'more than 5 minutes cannot even be written');
  ok := false; BEGIN INSERT INTO desk.fadm_vault_open (owner_id, session_hash, touch_id, opened_at, expires_at, keep_open) VALUES (o, th, 1, clock_timestamp(), clock_timestamp() + interval '13 hours', true); EXCEPTION WHEN check_violation THEN ok := true; END; PERFORM pg_temp.ad52_ok(ok, 'even the keep-open option cannot be written past 12 hours');
  PERFORM pg_temp.ad52_ok(NOT EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'desk' AND p.proname = 'fadm_vault_unlock' AND p.pronargs = 4), 'only one unlock function exists (the 5-argument one with the keep option)');
  -- DBSC: an open on a bound session closes AT ONCE when the binding is lost; the rule can be required only from a bound session
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_policy_set(o, 999999999, th, true) ->> 'why' = 'needs_dbsc', 'a device-bound session cannot be required from an unbound one (no self lock-out)');
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_policy_set(o2, 1, th2, true) ->> 'why' = 'not_owner', 'an agent cannot set the rule');
  UPDATE desk.fadm_session SET dbsc_key = '{"kty":"EC","crv":"P-256","x":"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA","y":"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"}'::jsonb, dbsc_registered_at = now(), dbsc_last_refresh_at = now() WHERE token_hash = th;
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_dbsc_ok(o, th) AND NOT desk.fadm_vault_dbsc_ok(o, th2), 'the session now counts as device-bound');
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k1, clock_timestamp() + interval '50 seconds') RETURNING id INTO tp;
  r := desk.fadm_vault_policy_set(o, tp, th, true);
  PERFORM pg_temp.ad52_ok(r ->> 'why' = 'ok' AND desk.fadm_vault_require_dbsc(o) AND EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'vault.policy' AND actor = o), 'the rule is set with a touch and is in the ledger');
  r := desk.fadm_vault_policy_set(o, 999999999, th, true);
  PERFORM pg_temp.ad52_ok(r ->> 'why' = 'ok' AND r ->> 'again' = 'true' AND (SELECT count(*) FROM desk.fadm_vault_policy WHERE owner_id = o) = 1, 'the same rule twice is success and writes nothing (idempotent)');
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k1, clock_timestamp() + interval '50 seconds') RETURNING id INTO tp;
  r := desk.fadm_vault_unlock(o, tp, th, true);
  PERFORM pg_temp.ad52_ok(r ->> 'why' = 'ok' AND (SELECT dbsc_bound FROM desk.fadm_vault_open WHERE owner_id = o AND locked_at IS NULL) AND desk.fadm_vault_gate(o, th) IS TRUE, 'opened on a device-bound session');
  -- th3 setup: a session that is NOT device-bound, with an open row that claims it was (the doors never write that; it proves the gate does not trust the row alone)
  INSERT INTO desk.fadm_session (owner_id, token_hash, expires_at) VALUES (o, th3, now() + interval '1 hour');
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k2, clock_timestamp() + interval '50 seconds') RETURNING id INTO tp;
  t0x := clock_timestamp(); INSERT INTO desk.fadm_vault_open (owner_id, session_hash, touch_id, opened_at, expires_at, dbsc_bound) VALUES (o, th3, tp, t0x, t0x + interval '5 minutes', true);
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_gate(o, th3) IS FALSE, 'an open row that claims a device-bound session on an unbound one never passes the gate');
  r := desk.fadm_vault_status(o, th3);   -- (own statement: a sub-select in the same statement would not see the function's writes)
  PERFORM pg_temp.ad52_ok((r ->> 'open')::boolean IS FALSE AND EXISTS (SELECT 1 FROM desk.fadm_vault_open WHERE owner_id = o AND lock_reason = 'dbsc_lost'), 'status marks the open row dbsc_lost');
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k2, clock_timestamp() + interval '50 seconds') RETURNING id INTO tp;
  PERFORM pg_temp.ad52_ok(desk.fadm_vault_unlock(o, tp, th3, true) ->> 'why' = 'needs_dbsc', 'with the rule on, an unbound session cannot open (the touch is not burned)');
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k1, clock_timestamp() + interval '50 seconds') RETURNING id INTO tp;
  r := desk.fadm_vault_policy_set(o, tp, th, false);
  PERFORM pg_temp.ad52_ok(r ->> 'why' = 'ok' AND NOT desk.fadm_vault_require_dbsc(o), 'the rule can be switched off again from a bound session, with a touch');
  ok := false; BEGIN UPDATE desk.fadm_vault_policy SET require_dbsc = true; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad52_ok(ok, 'the rule history cannot be edited');
  ok := false; BEGIN DELETE FROM desk.fadm_vault_policy; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad52_ok(ok, 'the rule history cannot be deleted');
  ok := false; BEGIN TRUNCATE desk.fadm_vault_policy; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad52_ok(ok, 'the rule table cannot be truncated');
  -- rate limit: ten refusals in ten minutes
  FOR i IN 1..12 LOOP res := desk.fadm_vault_unlock(o, 999999999, th, true) ->> 'why'; END LOOP;
  PERFORM pg_temp.ad52_ok(res = 'rate_limited', 'too many refusals are rate limited');
  -- the rows are append-only
  ok := false; BEGIN UPDATE desk.fadm_vault_open SET expires_at = expires_at + interval '1 second'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad52_ok(ok, 'an open row cannot be stretched');
  ok := false; BEGIN DELETE FROM desk.fadm_vault_open; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad52_ok(ok, 'an open row cannot be deleted');
  ok := false; BEGIN TRUNCATE desk.fadm_vault_open; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; PERFORM pg_temp.ad52_ok(ok, 'the table cannot be truncated');
  -- refusal proof (the test must see a refusal; if the agent could open, this raises)
  IF desk.fadm_vault_unlock(o2, t1, th2, true) ->> 'why' = 'ok' THEN RAISE EXCEPTION 'no refusal'; END IF;
  RAISE EXCEPTION 'AD52 selftest passed, rolling back' USING ERRCODE = 'P0BF5';
EXCEPTION WHEN SQLSTATE 'P0BF5' THEN RAISE NOTICE 'AD52 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
