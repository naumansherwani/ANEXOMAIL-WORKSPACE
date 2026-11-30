
-- E203 (phase FV, FOUNDER SECURITY VAULT). NEW file; it edits nothing older. Moved here from the Command Center OS (AD49 + AD50 + AD51), his word 1 Dec 2026 00:13 PKT.
-- ======================================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E102 (public.founder_accounts(user_id), public.founder_audit_append(uuid,text,text,text,jsonb), the one audit door) and the OS files AD49 (sealed vault: ciphertext, per-passkey wraps,
--   single-use tickets, hash chain, two-passkey rule), AD50 (single-use WebAuthn challenges, verified touches, counter rule), AD51 (publish: here only the PUBLIC certificate is registered; the key log belongs to the OS).
-- ADVANCE-RESEARCH: [FV] W3C WebAuthn Level 3 section 7.2 (assertion: challenge, origin, rpIdHash, user presence, user verification, signCount) and the PRF extension; RFC 9580 + RFC 9980 (OpenPGP v6, ML-DSA-65+Ed25519, ML-KEM-768+X25519);
--   NIST SP 800-38D (AES-256-GCM with AAD); RFC 5869 (HKDF-SHA-256); PostgreSQL 16 forced row level security, SECURITY DEFINER with a pinned search_path, constraint triggers; OWASP Logging (counts only, never ciphertext).
--   Research lines: docs/claude/FOUNDER-SECURITY-VAULT-PLAN-01DEC.md.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E203.sql
-- Technology: SQL (Supabase Postgres, RLS forced, SECURITY DEFINER doors for service_role only, append-only, SHA-256 hash chain, selftest rolled back).
--
-- WHAT IT ADDS (every table is named fvault_*; nothing here touches the OS schema desk):
--   1) fvault_passkey          the founder's VAULT passkeys (P-256 point, counter, PRF flag, label). Separate from the sign-in passkeys on purpose: a vault passkey must answer the PRF extension.
--   2) fvault_challenge        single-use WebAuthn challenges (only the SHA-256 is stored, 120 s, thirty per founder per ten minutes).
--   3) fvault_touch            one row per VERIFIED assertion (the Rust door checked signature, rpIdHash, origin, UP, UV); valid 55 s, usable ONCE.
--   4) fvault_unlock           the folder lock: a verified touch OPENS the Security folder for 5 minutes; the doors refuse while it is locked; fvault_lock ends it at once (page hide).
--   5) fvault_cert             the PUBLIC certificate of the vault key (never a secret key: fvault_openpgp_scan refuses secret key packets and armour). Private key never reaches the database.
--   6) fvault / fvault_wrap    the sealed secret (ciphertext only, magic AXV1) and the data key wrapped once per passkey; at least TWO different passkeys; AAD and hash chain computed by the database.
--   7) fvault_ticket           single-use open tickets (60 s, only the SHA-256 stored, five per hour).
--   8) doors (service_role only): fvault_challenge_new, fvault_passkey_register, fvault_passkey_credential, fvault_passkey_assert, fvault_unlock_open, fvault_lock_now, fvault_state, fvault_put_touch,
--      fvault_open_ticket, fvault_get, fvault_cert_public, fvault_audit, fvault_selftest. Every door answers a closed word, never an error text.
-- IDEMPOTENT: fvault_passkey_register answers ok again for the same founder, credential and key, and takes pg_advisory_xact_lock, so a repeated call writes nothing twice.
-- HONEST LIMITS: PostgreSQL cannot check an ECDSA signature: the Rust door verifies it BEFORE calling fvault_passkey_assert. The database cannot tell good ciphertext from random bytes: it checks the shape and the binding to the
--   public certificate. User verification means fingerprint OR the device PIN; WebAuthn cannot say which. If both passkeys are lost the key is lost (recovery starts a NEW vault, FV-7).
-- WHO MAY RUN IT: sql-run.sh (the installer role). PUBLIC, anon and authenticated have nothing.

DO $pf$ BEGIN
  IF to_regclass('public.founder_accounts') IS NULL OR to_regprocedure('public.founder_audit_append(uuid,text,text,text,jsonb)') IS NULL THEN
    RAISE EXCEPTION 'E203 needs the founder accounts table and founder_audit_append (E102)' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;


-- 0) the append-only helper: a row may only be marked used, once --------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fvault_once_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN
  IF TG_OP <> 'UPDATE' OR OLD.used_at IS NOT NULL OR NEW.used_at IS NULL OR to_jsonb(NEW) - 'used_at' IS DISTINCT FROM to_jsonb(OLD) - 'used_at' THEN
    RAISE EXCEPTION 'E203: this row can only be marked used, once' USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $f$;
CREATE OR REPLACE FUNCTION public.fvault_frozen() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN RAISE EXCEPTION 'E203: this table is append-only' USING ERRCODE = 'insufficient_privilege'; END $f$;

-- 1) passkeys -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fvault_passkey (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     uuid NOT NULL REFERENCES public.founder_accounts(user_id),
  cred_id     bytea NOT NULL UNIQUE CHECK (octet_length(cred_id) BETWEEN 16 AND 1024),
  public_key  bytea NOT NULL CHECK (octet_length(public_key) = 65 AND get_byte(public_key, 0) = 4),
  sign_count  bigint NOT NULL DEFAULT 0 CHECK (sign_count BETWEEN 0 AND 4294967295),
  prf_enabled boolean NOT NULL DEFAULT false,
  label       text NOT NULL CHECK (length(label) BETWEEN 1 AND 60 AND label !~ '[[:cntrl:]]'),
  created_at  timestamptz NOT NULL DEFAULT clock_timestamp(),
  revoked_at  timestamptz
);
CREATE INDEX IF NOT EXISTS fvault_passkey_user ON public.fvault_passkey (user_id) WHERE revoked_at IS NULL;

CREATE OR REPLACE FUNCTION public.fvault_passkey_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN
  IF TG_OP IN ('DELETE', 'TRUNCATE') THEN RAISE EXCEPTION 'E203: a vault passkey is never deleted' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF (NEW.id, NEW.user_id, NEW.cred_id, NEW.public_key, NEW.prf_enabled, NEW.label, NEW.created_at) IS DISTINCT FROM (OLD.id, OLD.user_id, OLD.cred_id, OLD.public_key, OLD.prf_enabled, OLD.label, OLD.created_at)
     OR NEW.sign_count < OLD.sign_count OR (OLD.revoked_at IS NOT NULL AND NEW.revoked_at IS DISTINCT FROM OLD.revoked_at) THEN
    RAISE EXCEPTION 'E203: only the counter (upwards) and the revoke time of a vault passkey may change' USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fvault_passkey_guard ON public.fvault_passkey;
CREATE TRIGGER fvault_passkey_guard BEFORE UPDATE OR DELETE ON public.fvault_passkey FOR EACH ROW EXECUTE FUNCTION public.fvault_passkey_guard();
DROP TRIGGER IF EXISTS fvault_passkey_trunc ON public.fvault_passkey;
CREATE TRIGGER fvault_passkey_trunc BEFORE TRUNCATE ON public.fvault_passkey FOR EACH STATEMENT EXECUTE FUNCTION public.fvault_frozen();

-- 2) challenges, touches, unlocks ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fvault_challenge (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id       uuid NOT NULL REFERENCES public.founder_accounts(user_id),
  purpose       text NOT NULL CHECK (purpose IN ('register', 'assert')),
  challenge_sha256 bytea NOT NULL UNIQUE CHECK (octet_length(challenge_sha256) = 32),
  issued_at     timestamptz NOT NULL DEFAULT clock_timestamp(),
  expires_at    timestamptz NOT NULL,
  used_at       timestamptz,
  CHECK (expires_at > issued_at AND expires_at <= issued_at + interval '120 seconds')
);
CREATE INDEX IF NOT EXISTS fvault_challenge_user ON public.fvault_challenge (user_id, issued_at);
CREATE TABLE IF NOT EXISTS public.fvault_touch (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     uuid NOT NULL REFERENCES public.founder_accounts(user_id),
  passkey_id  uuid NOT NULL REFERENCES public.fvault_passkey(id),
  at          timestamptz NOT NULL DEFAULT clock_timestamp(),
  expires_at  timestamptz NOT NULL,
  used_at     timestamptz,
  CHECK (expires_at > at AND expires_at <= at + interval '60 seconds')
);
CREATE INDEX IF NOT EXISTS fvault_touch_user ON public.fvault_touch (user_id, at);
CREATE TABLE IF NOT EXISTS public.fvault_unlock (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     uuid NOT NULL REFERENCES public.founder_accounts(user_id),
  opened_at   timestamptz NOT NULL DEFAULT clock_timestamp(),
  expires_at  timestamptz NOT NULL,
  used_at     timestamptz,   -- the time the folder was locked again (by the page, or by the clock)
  CHECK (expires_at > opened_at AND expires_at <= opened_at + interval '5 minutes')
);
CREATE INDEX IF NOT EXISTS fvault_unlock_user ON public.fvault_unlock (user_id, opened_at);

-- 3) the public certificate, the sealed secret, the wraps, the tickets --------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fvault_cert (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     uuid NOT NULL REFERENCES public.founder_accounts(user_id),
  label       text NOT NULL CHECK (label ~ '^[a-z][a-z0-9_.-]{0,30}$'),
  fingerprint text NOT NULL CHECK (fingerprint ~ '^[0-9a-f]{40,64}$'),
  cert        bytea NOT NULL CHECK (octet_length(cert) BETWEEN 64 AND 65536),
  cert_sha256 bytea NOT NULL CHECK (octet_length(cert_sha256) = 32),
  at          timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (user_id, label, cert_sha256)
);
CREATE TABLE IF NOT EXISTS public.fvault (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     uuid   NOT NULL REFERENCES public.founder_accounts(user_id),
  label       text   NOT NULL CHECK (label ~ '^[a-z][a-z0-9_.-]{0,30}$'),
  version     integer NOT NULL CHECK (version >= 1),
  cert_sha256 bytea  NOT NULL CHECK (octet_length(cert_sha256) = 32),
  secret_iv   bytea  NOT NULL CHECK (octet_length(secret_iv) = 12),
  secret_ct   bytea  NOT NULL CHECK (octet_length(secret_ct) BETWEEN 36 AND 262144 AND substring(secret_ct FROM 1 FOR 4) = decode('41585631', 'hex')),
  aad         bytea  NOT NULL CHECK (octet_length(aad) = 32),
  prev_hash   bytea  NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash    bytea  NOT NULL CHECK (octet_length(row_hash) = 32),
  at          timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (user_id, label, version)
);
CREATE TABLE IF NOT EXISTS public.fvault_wrap (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  vault_id     bigint NOT NULL REFERENCES public.fvault(id),
  credential_id bytea NOT NULL CHECK (octet_length(credential_id) BETWEEN 16 AND 1024),
  prf_salt     bytea  NOT NULL CHECK (octet_length(prf_salt) = 32),
  wrap_iv      bytea  NOT NULL CHECK (octet_length(wrap_iv) = 12),
  wrapped_dek  bytea  NOT NULL CHECK (octet_length(wrapped_dek) = 48),
  UNIQUE (vault_id, credential_id)
);
CREATE INDEX IF NOT EXISTS fvault_wrap_vault ON public.fvault_wrap (vault_id);
CREATE TABLE IF NOT EXISTS public.fvault_ticket (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     uuid   NOT NULL REFERENCES public.founder_accounts(user_id),
  label       text   NOT NULL,
  token_sha256 bytea NOT NULL UNIQUE CHECK (octet_length(token_sha256) = 32),
  issued_at   timestamptz NOT NULL DEFAULT clock_timestamp(),
  expires_at  timestamptz NOT NULL,
  used_at     timestamptz,
  CHECK (expires_at > issued_at AND expires_at <= issued_at + interval '120 seconds')
);
CREATE INDEX IF NOT EXISTS fvault_ticket_user ON public.fvault_ticket (user_id, issued_at);

-- the database, not the caller, computes the AAD and the hash chain (same formula as the browser: SHA-256("AXV1" || label || 0x00 || version || 0x00 || cert_sha256))
CREATE OR REPLACE FUNCTION public.fvault_seal() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
DECLARE prev bytea;
BEGIN
  SELECT row_hash INTO prev FROM public.fvault WHERE user_id = NEW.user_id AND label = NEW.label ORDER BY version DESC LIMIT 1;
  NEW.prev_hash := coalesce(prev, decode(repeat('00', 32), 'hex'));
  NEW.aad := sha256(decode('41585631', 'hex') || convert_to(NEW.label, 'UTF8') || decode('00', 'hex') || convert_to(NEW.version::text, 'UTF8') || decode('00', 'hex') || NEW.cert_sha256);
  NEW.row_hash := sha256(NEW.prev_hash || NEW.aad || NEW.secret_iv || NEW.secret_ct);
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fvault_seal ON public.fvault;
CREATE TRIGGER fvault_seal BEFORE INSERT ON public.fvault FOR EACH ROW EXECUTE FUNCTION public.fvault_seal();

-- a vault with fewer than two different passkeys can never be committed, by any route
CREATE OR REPLACE FUNCTION public.fvault_two() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN
  IF (SELECT count(DISTINCT credential_id) FROM public.fvault_wrap WHERE vault_id = NEW.id) < 2 THEN
    RAISE EXCEPTION 'E203: a key vault needs at least two different passkeys' USING ERRCODE = 'check_violation';
  END IF;
  RETURN NULL;
END $f$;
DROP TRIGGER IF EXISTS fvault_two ON public.fvault;
CREATE CONSTRAINT TRIGGER fvault_two AFTER INSERT ON public.fvault DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION public.fvault_two();

DO $p$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['fvault_passkey', 'fvault_challenge', 'fvault_touch', 'fvault_unlock', 'fvault_cert', 'fvault', 'fvault_wrap', 'fvault_ticket'] LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE public.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('REVOKE ALL ON public.%I FROM PUBLIC', t);
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN EXECUTE format('REVOKE ALL ON public.%I FROM anon', t); END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN EXECUTE format('REVOKE ALL ON public.%I FROM authenticated', t); END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = t AND policyname = 'p_fvault_none') THEN
      EXECUTE format('CREATE POLICY p_fvault_none ON public.%I FOR ALL USING (false) WITH CHECK (false)', t);
    END IF;
    IF t IN ('fvault_challenge', 'fvault_touch', 'fvault_unlock', 'fvault_ticket') THEN
      EXECUTE format('DROP TRIGGER IF EXISTS fvault_once ON public.%I', t);
      EXECUTE format('CREATE TRIGGER fvault_once BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.fvault_once_guard()', t);
    END IF;
    IF t <> 'fvault_passkey' THEN
      EXECUTE format('DROP TRIGGER IF EXISTS fvault_nodel ON public.%I', t);
      EXECUTE format('CREATE TRIGGER fvault_nodel BEFORE DELETE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.fvault_frozen()', t);
      EXECUTE format('DROP TRIGGER IF EXISTS fvault_notrunc ON public.%I', t);
      EXECUTE format('CREATE TRIGGER fvault_notrunc BEFORE TRUNCATE ON public.%I FOR EACH STATEMENT EXECUTE FUNCTION public.fvault_frozen()', t);
    END IF;
    IF t IN ('fvault_cert', 'fvault', 'fvault_wrap') THEN
      EXECUTE format('DROP TRIGGER IF EXISTS fvault_noupd ON public.%I', t);
      EXECUTE format('CREATE TRIGGER fvault_noupd BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.fvault_frozen()', t);
    END IF;
  END LOOP;
END $p$;

-- 4) pure helpers --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- fvault_openpgp_scan: walks the top-level OpenPGP packets of a binary certificate. 'ok' only if every packet is a PUBLIC kind; 'secret_key' for tags 5 or 7 (and the legacy secret tags), 'armored' for text armour, 'bad' otherwise.
CREATE OR REPLACE FUNCTION public.fvault_openpgp_scan(p_bytes bytea) RETURNS text LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog, public AS $f$
DECLARE n integer; i integer := 0; b integer; tag integer; len integer; hdr integer; b2 integer; seen_pub boolean := false;
BEGIN
  IF p_bytes IS NULL OR octet_length(p_bytes) < 8 THEN RETURN 'bad'; END IF;
  IF position('\x2d2d2d2d2d424547494e'::bytea IN p_bytes) > 0 THEN RETURN 'armored'; END IF;
  n := octet_length(p_bytes);
  WHILE i < n LOOP
    b := get_byte(p_bytes, i);
    IF b < 128 THEN RETURN 'bad'; END IF;
    IF (b & 64) <> 0 THEN                                   -- new format header
      tag := b & 63;
      IF i + 1 >= n THEN RETURN 'bad'; END IF;
      b2 := get_byte(p_bytes, i + 1);
      IF b2 < 192 THEN len := b2; hdr := 2;
      ELSIF b2 < 224 THEN IF i + 2 >= n THEN RETURN 'bad'; END IF; len := ((b2 - 192) << 8) + get_byte(p_bytes, i + 2) + 192; hdr := 3;
      ELSIF b2 = 255 THEN IF i + 5 >= n THEN RETURN 'bad'; END IF; len := (get_byte(p_bytes, i + 2) << 24) + (get_byte(p_bytes, i + 3) << 16) + (get_byte(p_bytes, i + 4) << 8) + get_byte(p_bytes, i + 5); hdr := 6;
      ELSE RETURN 'bad'; END IF;
    ELSE                                                     -- old format header
      tag := (b >> 2) & 15;
      CASE b & 3
        WHEN 0 THEN IF i + 1 >= n THEN RETURN 'bad'; END IF; len := get_byte(p_bytes, i + 1); hdr := 2;
        WHEN 1 THEN IF i + 2 >= n THEN RETURN 'bad'; END IF; len := (get_byte(p_bytes, i + 1) << 8) + get_byte(p_bytes, i + 2); hdr := 3;
        WHEN 2 THEN IF i + 4 >= n THEN RETURN 'bad'; END IF; len := (get_byte(p_bytes, i + 1) << 24) + (get_byte(p_bytes, i + 2) << 16) + (get_byte(p_bytes, i + 3) << 8) + get_byte(p_bytes, i + 4); hdr := 5;
        ELSE RETURN 'bad';
      END CASE;
    END IF;
    IF tag IN (5, 7) THEN RETURN 'secret_key'; END IF;
    IF tag = 6 THEN seen_pub := true; END IF;
    IF tag NOT IN (2, 6, 12, 13, 14, 17, 20) THEN RETURN 'bad'; END IF;   -- signature, public key, trust, user id, public subkey, user attribute, (reserved AEAD kinds are not allowed in a certificate)
    IF len < 0 OR i + hdr + len > n THEN RETURN 'bad'; END IF;
    i := i + hdr + len;
  END LOOP;
  IF NOT seen_pub THEN RETURN 'bad'; END IF;
  RETURN 'ok';
END $f$;

-- internal gates -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fvault_is_founder(p_uid uuid) RETURNS boolean LANGUAGE sql STABLE SET search_path = pg_catalog, public AS $f$
  SELECT p_uid IS NOT NULL AND EXISTS (SELECT 1 FROM public.founder_accounts WHERE user_id = p_uid)
$f$;
CREATE OR REPLACE FUNCTION public.fvault_is_unlocked(p_uid uuid) RETURNS boolean LANGUAGE sql STABLE SET search_path = pg_catalog, public AS $f$
  SELECT EXISTS (SELECT 1 FROM public.fvault_unlock WHERE user_id = p_uid AND used_at IS NULL AND expires_at > clock_timestamp())
$f$;
CREATE OR REPLACE FUNCTION public.fvault_take_challenge(p_uid uuid, p_purpose text, p_challenge text) RETURNS boolean LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
DECLARE cid bigint;
BEGIN
  IF p_challenge IS NULL OR p_challenge !~ '^[0-9a-f]{64}$' THEN RETURN false; END IF;
  SELECT id INTO cid FROM public.fvault_challenge WHERE challenge_sha256 = sha256(decode(p_challenge, 'hex')) AND user_id = p_uid AND purpose = p_purpose AND used_at IS NULL AND expires_at > clock_timestamp() FOR UPDATE;
  IF cid IS NULL THEN RETURN false; END IF;
  UPDATE public.fvault_challenge SET used_at = clock_timestamp() WHERE id = cid;
  RETURN true;
END $f$;
CREATE OR REPLACE FUNCTION public.fvault_take_touch(p_uid uuid, p_touch bigint) RETURNS boolean LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
DECLARE tid bigint;
BEGIN
  IF p_uid IS NULL OR p_touch IS NULL THEN RETURN false; END IF;
  SELECT id INTO tid FROM public.fvault_touch WHERE id = p_touch AND user_id = p_uid AND used_at IS NULL AND expires_at > clock_timestamp() FOR UPDATE;
  IF tid IS NULL THEN RETURN false; END IF;
  UPDATE public.fvault_touch SET used_at = clock_timestamp() WHERE id = tid;
  RETURN true;
END $f$;
CREATE OR REPLACE FUNCTION public.fvault_note(p_uid uuid, p_action text, p_meta jsonb) RETURNS void LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN
  PERFORM public.founder_audit_append(p_uid, p_action, 'security-vault', 'security vault door, closed words and counts only', p_meta);
END $f$;

-- 5) THE DOORS -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fvault_challenge_new(p_uid uuid, p_purpose text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
DECLARE ch text;
BEGIN
  IF p_purpose IS NULL OR p_purpose NOT IN ('register', 'assert') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('fvault_challenge'));
  IF (SELECT count(*) FROM public.fvault_challenge WHERE user_id = p_uid AND issued_at > clock_timestamp() - interval '10 minutes') >= 30 THEN RETURN jsonb_build_object('why', 'rate_limited'); END IF;
  ch := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
  INSERT INTO public.fvault_challenge (user_id, purpose, challenge_sha256, expires_at) VALUES (p_uid, p_purpose, sha256(decode(ch, 'hex')), clock_timestamp() + interval '110 seconds');
  RETURN jsonb_build_object('why', 'ok', 'challenge', ch);
END $f$;

-- first passkey may be registered while locked (nothing exists yet to unlock with; he is already signed in as the founder); every later one needs the folder open
CREATE OR REPLACE FUNCTION public.fvault_passkey_register(p_uid uuid, p_cred bytea, p_pub bytea, p_prf boolean, p_label text, p_challenge text) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
BEGIN
  IF p_uid IS NULL OR p_cred IS NULL OR octet_length(p_cred) NOT BETWEEN 16 AND 1024 OR p_pub IS NULL OR octet_length(p_pub) <> 65 OR get_byte(p_pub, 0) <> 4 OR p_prf IS NULL
     OR p_label IS NULL OR length(p_label) NOT BETWEEN 1 AND 60 OR p_label ~ '[[:cntrl:]]' THEN RETURN 'bad_input'; END IF;
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN 'not_founder'; END IF;
  IF EXISTS (SELECT 1 FROM public.fvault_passkey WHERE user_id = p_uid AND revoked_at IS NULL) AND NOT public.fvault_is_unlocked(p_uid) THEN RETURN 'locked'; END IF;
  IF NOT public.fvault_take_challenge(p_uid, 'register', p_challenge) THEN RETURN 'bad_challenge'; END IF;
  PERFORM pg_advisory_xact_lock(hashtext('fvault_passkey_register'));
  IF EXISTS (SELECT 1 FROM public.fvault_passkey WHERE cred_id = p_cred AND user_id = p_uid AND public_key = p_pub AND revoked_at IS NULL) THEN RETURN 'ok'; END IF;
  IF EXISTS (SELECT 1 FROM public.fvault_passkey WHERE cred_id = p_cred) THEN RETURN 'duplicate'; END IF;
  IF (SELECT count(*) FROM public.fvault_passkey WHERE user_id = p_uid AND revoked_at IS NULL) >= 8 THEN RETURN 'too_many'; END IF;
  INSERT INTO public.fvault_passkey (user_id, cred_id, public_key, sign_count, prf_enabled, label) VALUES (p_uid, p_cred, p_pub, 0, p_prf, p_label);
  PERFORM public.fvault_note(p_uid, 'vault.passkey.register', jsonb_build_object('cred_sha256', encode(sha256(p_cred), 'hex'), 'prf', p_prf));
  RETURN 'ok';
END $f$;

CREATE OR REPLACE FUNCTION public.fvault_passkey_credential(p_uid uuid, p_cred bytea) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
  SELECT coalesce((SELECT jsonb_build_object('why', 'ok', 'public_key', encode(public_key, 'hex'), 'sign_count', sign_count, 'prf', prf_enabled) FROM public.fvault_passkey
                    WHERE user_id = p_uid AND cred_id = p_cred AND revoked_at IS NULL), jsonb_build_object('why', 'no_credential'))
$f$;

CREATE OR REPLACE FUNCTION public.fvault_passkey_assert(p_uid uuid, p_cred bytea, p_new_count bigint, p_challenge text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
DECLARE pk record; tid bigint;
BEGIN
  IF p_uid IS NULL OR p_cred IS NULL OR p_new_count IS NULL OR p_new_count < 0 OR p_new_count > 4294967295 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF NOT public.fvault_take_challenge(p_uid, 'assert', p_challenge) THEN RETURN jsonb_build_object('why', 'bad_challenge'); END IF;
  SELECT * INTO pk FROM public.fvault_passkey WHERE user_id = p_uid AND cred_id = p_cred AND revoked_at IS NULL FOR UPDATE;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'no_credential'); END IF;
  -- WebAuthn L3 7.2 step 21: a counter that did not go up (both zero is allowed: some authenticators never count) means a cloned authenticator
  IF NOT (p_new_count > pk.sign_count OR (p_new_count = 0 AND pk.sign_count = 0)) THEN
    PERFORM public.fvault_note(p_uid, 'vault.passkey.refused', jsonb_build_object('why', 'counter_back'));
    RETURN jsonb_build_object('why', 'counter_back');
  END IF;
  UPDATE public.fvault_passkey SET sign_count = p_new_count WHERE id = pk.id;
  INSERT INTO public.fvault_touch (user_id, passkey_id, expires_at) VALUES (p_uid, pk.id, clock_timestamp() + interval '55 seconds') RETURNING id INTO tid;
  PERFORM public.fvault_note(p_uid, 'vault.touch', jsonb_build_object('touch', tid, 'counter', p_new_count));
  RETURN jsonb_build_object('why', 'ok', 'touch', tid);
END $f$;

-- OPEN the Security folder: burns one fresh touch, opens for 5 minutes (one open session at a time)
CREATE OR REPLACE FUNCTION public.fvault_unlock_open(p_uid uuid, p_touch bigint) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
DECLARE exp timestamptz;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF NOT public.fvault_take_touch(p_uid, p_touch) THEN RETURN jsonb_build_object('why', 'no_fresh_touch'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('fvault_unlock'));
  UPDATE public.fvault_unlock SET used_at = clock_timestamp() WHERE user_id = p_uid AND used_at IS NULL;
  exp := clock_timestamp() + interval '5 minutes';
  INSERT INTO public.fvault_unlock (user_id, expires_at) VALUES (p_uid, exp);
  PERFORM public.fvault_note(p_uid, 'vault.unlock', jsonb_build_object('seconds', 300));
  RETURN jsonb_build_object('why', 'ok', 'seconds', 300);
END $f$;
CREATE OR REPLACE FUNCTION public.fvault_lock_now(p_uid uuid) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
DECLARE n integer;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN 'not_founder'; END IF;
  UPDATE public.fvault_unlock SET used_at = clock_timestamp() WHERE user_id = p_uid AND used_at IS NULL;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n > 0 THEN PERFORM public.fvault_note(p_uid, 'vault.lock', jsonb_build_object('closed', n)); END IF;
  RETURN 'ok';
END $f$;

-- the state: while LOCKED it tells nothing but "locked" (not even how many passkeys exist), except that a founder with no passkey yet is told to register the first one
CREATE OR REPLACE FUNCTION public.fvault_state(p_uid uuid, p_label text) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
DECLARE v record; pks jsonb; u record;
BEGIN
  IF p_label IS NULL OR p_label !~ '^[a-z][a-z0-9_.-]{0,30}$' THEN RETURN jsonb_build_object('state', 'bad_input'); END IF;
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('state', 'not_founder'); END IF;
  IF NOT EXISTS (SELECT 1 FROM public.fvault_passkey WHERE user_id = p_uid AND revoked_at IS NULL) THEN RETURN jsonb_build_object('state', 'no_passkeys', 'passkeys', '[]'::jsonb); END IF;
  SELECT * INTO u FROM public.fvault_unlock WHERE user_id = p_uid AND used_at IS NULL AND expires_at > clock_timestamp() ORDER BY id DESC LIMIT 1;
  IF NOT FOUND THEN RETURN jsonb_build_object('state', 'locked'); END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object('cred', encode(cred_id, 'hex'), 'prf', prf_enabled, 'label', label) ORDER BY created_at), '[]'::jsonb) INTO pks FROM public.fvault_passkey WHERE user_id = p_uid AND revoked_at IS NULL;
  SELECT * INTO v FROM public.fvault WHERE user_id = p_uid AND label = p_label ORDER BY version DESC LIMIT 1;
  IF NOT FOUND THEN RETURN jsonb_build_object('state', 'open', 'vault', jsonb_build_object('state', 'none'), 'passkeys', pks, 'seconds_left', floor(extract(epoch from (u.expires_at - clock_timestamp())))); END IF;
  RETURN jsonb_build_object('state', 'open', 'passkeys', pks, 'seconds_left', floor(extract(epoch from (u.expires_at - clock_timestamp()))),
    'vault', jsonb_build_object('state', 'active', 'version', v.version, 'cert_sha256', encode(v.cert_sha256, 'hex'), 'aad', encode(v.aad, 'hex'), 'row_hash', encode(v.row_hash, 'hex'),
       'wraps', (SELECT count(*) FROM public.fvault_wrap w WHERE w.vault_id = v.id)));
END $f$;

-- the PUBLIC certificate registered with the vault (the founder adds it to the key log of the OS by his own hands)
CREATE OR REPLACE FUNCTION public.fvault_cert_public(p_uid uuid, p_label text) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '3s' AS $f$
DECLARE c record;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF NOT public.fvault_is_unlocked(p_uid) THEN RETURN jsonb_build_object('why', 'locked'); END IF;
  SELECT * INTO c FROM public.fvault_cert WHERE user_id = p_uid AND label = p_label ORDER BY id DESC LIMIT 1;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'none'); END IF;
  RETURN jsonb_build_object('why', 'ok', 'fingerprint', c.fingerprint, 'cert_sha256', encode(c.cert_sha256, 'hex'), 'cert', encode(c.cert, 'base64'));
END $f$;

-- PUT: burns a touch, needs the folder open, registers the PUBLIC certificate, stores a new sealed version bound to it
-- p_wraps = [{"cred":"<hex>","salt":"<hex 32 bytes>","iv":"<hex 12 bytes>","wrapped":"<hex 48 bytes>"}, ...]
CREATE OR REPLACE FUNCTION public.fvault_put_touch(p_uid uuid, p_touch bigint, p_label text, p_fingerprint text, p_cert bytea, p_secret_iv bytea, p_secret_ct bytea, p_wraps jsonb) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE sha bytea; ver integer; vid bigint; w jsonb; n integer := 0; creds bytea[] := '{}'; c bytea; scan text;
BEGIN
  IF p_label IS NULL OR p_label !~ '^[a-z][a-z0-9_.-]{0,30}$' OR p_fingerprint IS NULL OR p_fingerprint !~ '^[0-9a-f]{40,64}$' OR p_cert IS NULL OR octet_length(p_cert) NOT BETWEEN 64 AND 65536
     OR p_secret_iv IS NULL OR octet_length(p_secret_iv) <> 12 OR p_secret_ct IS NULL OR octet_length(p_secret_ct) NOT BETWEEN 36 AND 262144 OR substring(p_secret_ct FROM 1 FOR 4) <> decode('41585631', 'hex')
     OR p_wraps IS NULL OR jsonb_typeof(p_wraps) <> 'array' OR jsonb_array_length(p_wraps) > 16 THEN RETURN 'bad_input'; END IF;
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN 'not_founder'; END IF;
  IF NOT public.fvault_is_unlocked(p_uid) THEN RETURN 'locked'; END IF;
  scan := public.fvault_openpgp_scan(p_cert);
  IF scan = 'secret_key' THEN PERFORM public.fvault_note(p_uid, 'vault.refused', jsonb_build_object('why', 'secret_key')); RETURN 'secret_key'; END IF;
  IF scan = 'armored' THEN RETURN 'armored'; END IF;
  IF scan <> 'ok' THEN RETURN 'bad_cert'; END IF;
  FOR w IN SELECT * FROM jsonb_array_elements(p_wraps) LOOP
    IF jsonb_typeof(w) <> 'object' OR (w ->> 'cred') !~ '^[0-9a-f]+$' OR length(w ->> 'cred') NOT BETWEEN 32 AND 2048 OR length(w ->> 'cred') % 2 <> 0 OR (w ->> 'salt') !~ '^[0-9a-f]{64}$'
       OR (w ->> 'iv') !~ '^[0-9a-f]{24}$' OR (w ->> 'wrapped') !~ '^[0-9a-f]{96}$' THEN RETURN 'bad_input'; END IF;
    c := decode(w ->> 'cred', 'hex');
    IF c = ANY (creds) THEN RETURN 'duplicate_credential'; END IF;
    IF NOT EXISTS (SELECT 1 FROM public.fvault_passkey WHERE user_id = p_uid AND cred_id = c AND revoked_at IS NULL AND prf_enabled) THEN RETURN 'unknown_credential'; END IF;
    creds := creds || c; n := n + 1;
  END LOOP;
  IF n < 2 THEN RETURN 'needs_two_credentials'; END IF;
  IF NOT public.fvault_take_touch(p_uid, p_touch) THEN RETURN 'no_fresh_touch'; END IF;
  PERFORM pg_advisory_xact_lock(hashtext('fvault_put'));
  sha := sha256(p_cert);
  INSERT INTO public.fvault_cert (user_id, label, fingerprint, cert, cert_sha256) VALUES (p_uid, p_label, p_fingerprint, p_cert, sha) ON CONFLICT (user_id, label, cert_sha256) DO NOTHING;
  SELECT coalesce(max(version), 0) + 1 INTO ver FROM public.fvault WHERE user_id = p_uid AND label = p_label;
  INSERT INTO public.fvault (user_id, label, version, cert_sha256, secret_iv, secret_ct) VALUES (p_uid, p_label, ver, sha, p_secret_iv, p_secret_ct) RETURNING id INTO vid;
  FOR w IN SELECT * FROM jsonb_array_elements(p_wraps) LOOP
    INSERT INTO public.fvault_wrap (vault_id, credential_id, prf_salt, wrap_iv, wrapped_dek) VALUES (vid, decode(w ->> 'cred', 'hex'), decode(w ->> 'salt', 'hex'), decode(w ->> 'iv', 'hex'), decode(w ->> 'wrapped', 'hex'));
  END LOOP;
  PERFORM public.fvault_note(p_uid, 'vault.put', jsonb_build_object('label', p_label, 'version', ver, 'passkeys', n));
  RETURN 'ok';
END $f$;

-- OPEN: burns a touch, needs the folder open, issues a single-use ticket (60 s, max 5 per hour) and reads the vault in the same call (the ticket never reaches the browser)
CREATE OR REPLACE FUNCTION public.fvault_open_ticket(p_uid uuid, p_touch bigint, p_label text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE tok text;
BEGIN
  IF p_label IS NULL OR p_label !~ '^[a-z][a-z0-9_.-]{0,30}$' THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF NOT public.fvault_is_unlocked(p_uid) THEN RETURN jsonb_build_object('why', 'locked'); END IF;
  IF NOT public.fvault_take_touch(p_uid, p_touch) THEN RETURN jsonb_build_object('why', 'no_fresh_touch'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('fvault_ticket'));
  IF (SELECT count(*) FROM public.fvault_ticket WHERE user_id = p_uid AND issued_at > clock_timestamp() - interval '1 hour') >= 5 THEN RETURN jsonb_build_object('why', 'rate_limited'); END IF;
  tok := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
  INSERT INTO public.fvault_ticket (user_id, label, token_sha256, expires_at) VALUES (p_uid, p_label, sha256(convert_to(tok, 'UTF8')), clock_timestamp() + interval '60 seconds');
  PERFORM public.fvault_note(p_uid, 'vault.ticket', jsonb_build_object('label', p_label));
  RETURN jsonb_build_object('why', 'ok', 'ticket', tok, 'seconds', 60);
END $f$;

CREATE OR REPLACE FUNCTION public.fvault_get(p_uid uuid, p_label text, p_ticket text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE v record; wr jsonb; tid bigint;
BEGIN
  IF p_uid IS NULL OR p_label IS NULL OR p_ticket IS NULL OR p_ticket !~ '^[0-9a-f]{64}$' THEN RETURN jsonb_build_object('state', 'bad_ticket'); END IF;
  IF NOT public.fvault_is_unlocked(p_uid) THEN RETURN jsonb_build_object('state', 'locked'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('fvault_ticket'));
  SELECT id INTO tid FROM public.fvault_ticket WHERE user_id = p_uid AND label = p_label AND token_sha256 = sha256(convert_to(p_ticket, 'UTF8')) AND used_at IS NULL AND expires_at > clock_timestamp();
  IF tid IS NULL THEN RETURN jsonb_build_object('state', 'bad_ticket'); END IF;
  UPDATE public.fvault_ticket SET used_at = clock_timestamp() WHERE id = tid;
  SELECT * INTO v FROM public.fvault WHERE user_id = p_uid AND label = p_label ORDER BY version DESC LIMIT 1;
  IF NOT FOUND THEN RETURN jsonb_build_object('state', 'none'); END IF;
  SELECT jsonb_agg(jsonb_build_object('cred', encode(credential_id, 'hex'), 'salt', encode(prf_salt, 'hex'), 'iv', encode(wrap_iv, 'hex'), 'wrapped', encode(wrapped_dek, 'hex')) ORDER BY id) INTO wr FROM public.fvault_wrap WHERE vault_id = v.id;
  PERFORM public.fvault_note(p_uid, 'vault.read', jsonb_build_object('label', p_label, 'version', v.version));
  RETURN jsonb_build_object('state', 'active', 'version', v.version, 'cert_sha256', encode(v.cert_sha256, 'hex'), 'aad', encode(v.aad, 'hex'), 'row_hash', encode(v.row_hash, 'hex'),
    'secret_iv', encode(v.secret_iv, 'hex'), 'secret_ct', encode(v.secret_ct, 'base64'), 'wraps', coalesce(wr, '[]'::jsonb));
END $f$;

CREATE OR REPLACE FUNCTION public.fvault_audit() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '10s' AS $f$
DECLARE n bigint; few bigint; unbound bigint; broken bigint;
BEGIN
  SELECT count(*) INTO n FROM public.fvault;
  SELECT count(*) INTO few FROM public.fvault v WHERE (SELECT count(DISTINCT credential_id) FROM public.fvault_wrap w WHERE w.vault_id = v.id) < 2;
  SELECT count(*) INTO unbound FROM public.fvault v WHERE NOT EXISTS (SELECT 1 FROM public.fvault_cert c WHERE c.user_id = v.user_id AND c.label = v.label AND c.cert_sha256 = v.cert_sha256);
  SELECT count(*) INTO broken FROM (SELECT v.*, lag(v.row_hash) OVER (PARTITION BY v.user_id, v.label ORDER BY v.version) AS lh FROM public.fvault v) q
    WHERE q.prev_hash IS DISTINCT FROM coalesce(q.lh, decode(repeat('00', 32), 'hex')) OR q.row_hash <> sha256(q.prev_hash || q.aad || q.secret_iv || q.secret_ct)
       OR q.aad <> sha256(decode('41585631', 'hex') || convert_to(q.label, 'UTF8') || decode('00', 'hex') || convert_to(q.version::text, 'UTF8') || decode('00', 'hex') || q.cert_sha256);
  RETURN jsonb_build_object('vaults', n, 'chain_breaks', broken, 'with_fewer_than_two_passkeys', few, 'without_matching_cert', unbound,
    'passkeys', (SELECT count(*) FROM public.fvault_passkey WHERE revoked_at IS NULL), 'prf_passkeys', (SELECT count(*) FROM public.fvault_passkey WHERE revoked_at IS NULL AND prf_enabled));
END $f$;

REVOKE ALL ON FUNCTION public.fvault_once_guard(), public.fvault_frozen(), public.fvault_passkey_guard(), public.fvault_seal(), public.fvault_two() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.fvault_openpgp_scan(bytea), public.fvault_is_founder(uuid), public.fvault_is_unlocked(uuid), public.fvault_take_challenge(uuid, text, text), public.fvault_take_touch(uuid, bigint), public.fvault_note(uuid, text, jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.fvault_challenge_new(uuid, text), public.fvault_passkey_register(uuid, bytea, bytea, boolean, text, text), public.fvault_passkey_credential(uuid, bytea),
  public.fvault_passkey_assert(uuid, bytea, bigint, text), public.fvault_unlock_open(uuid, bigint), public.fvault_lock_now(uuid), public.fvault_state(uuid, text), public.fvault_cert_public(uuid, text),
  public.fvault_put_touch(uuid, bigint, text, text, bytea, bytea, bytea, jsonb), public.fvault_open_ticket(uuid, bigint, text), public.fvault_get(uuid, text, text), public.fvault_audit() FROM PUBLIC;
DO $g$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    EXECUTE 'REVOKE ALL ON FUNCTION public.fvault_challenge_new(uuid, text), public.fvault_passkey_register(uuid, bytea, bytea, boolean, text, text), public.fvault_passkey_credential(uuid, bytea), public.fvault_passkey_assert(uuid, bytea, bigint, text), public.fvault_unlock_open(uuid, bigint), public.fvault_lock_now(uuid), public.fvault_state(uuid, text), public.fvault_cert_public(uuid, text), public.fvault_put_touch(uuid, bigint, text, text, bytea, bytea, bytea, jsonb), public.fvault_open_ticket(uuid, bigint, text), public.fvault_get(uuid, text, text), public.fvault_audit() FROM anon';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
    EXECUTE 'REVOKE ALL ON FUNCTION public.fvault_challenge_new(uuid, text), public.fvault_passkey_register(uuid, bytea, bytea, boolean, text, text), public.fvault_passkey_credential(uuid, bytea), public.fvault_passkey_assert(uuid, bytea, bigint, text), public.fvault_unlock_open(uuid, bigint), public.fvault_lock_now(uuid), public.fvault_state(uuid, text), public.fvault_cert_public(uuid, text), public.fvault_put_touch(uuid, bigint, text, text, bytea, bytea, bytea, jsonb), public.fvault_open_ticket(uuid, bigint, text), public.fvault_get(uuid, text, text), public.fvault_audit() FROM authenticated';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    EXECUTE 'GRANT EXECUTE ON FUNCTION public.fvault_challenge_new(uuid, text), public.fvault_passkey_register(uuid, bytea, bytea, boolean, text, text), public.fvault_passkey_credential(uuid, bytea), public.fvault_passkey_assert(uuid, bytea, bigint, text), public.fvault_unlock_open(uuid, bigint), public.fvault_lock_now(uuid), public.fvault_state(uuid, text), public.fvault_cert_public(uuid, text), public.fvault_put_touch(uuid, bigint, text, text, bytea, bytea, bytea, jsonb), public.fvault_open_ticket(uuid, bigint, text), public.fvault_get(uuid, text, text), public.fvault_audit() TO service_role';
  END IF;
END $g$;

COMMENT ON TABLE public.fvault IS 'E203: sealed security vault versions, ciphertext only (AXV1), AAD and hash chain by the database, at least two different passkeys, append-only.';
COMMENT ON TABLE public.fvault_unlock IS 'E203: the Security folder lock: a verified touch opens it for at most 5 minutes; a row is only ever marked used (locked again).';
COMMENT ON FUNCTION public.fvault_openpgp_scan(bytea) IS 'E203: walks top-level OpenPGP packets; ok only for a public certificate; secret_key for tags 5 and 7; armored for text armour; bad otherwise.';


-- 6) SELFTEST (rolled back; P0BF2 = success). One door, no change to any real row. ---------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fvault_selftest() RETURNS text LANGUAGE plpgsql SET search_path = pg_catalog, public AS $t$
DECLARE
  uid uuid; ok boolean; i integer; r jsonb; tk text; ch text; t1 bigint; t2 bigint; t3 bigint; t4 bigint; t5 bigint; t6 bigint; tt bigint;
  c1 bytea := decode(repeat('a1', 32), 'hex'); c2 bytea := decode(repeat('e5', 32), 'hex'); c3 bytea := decode(repeat('9c', 32), 'hex');
  pub bytea := decode('04', 'hex') || decode(repeat('11', 64), 'hex');
  -- a tiny public certificate: v6 public key packet (tag 6, 4 bytes body) + user id (tag 13) + signature (tag 2), new format
  cert bytea := decode('c604' || '06010203' || 'cd04' || '41424344' || 'c240', 'hex') || decode(repeat('00', 64), 'hex');
  sec  bytea := decode('c504' || '06010203' || 'cd04' || '41424344' || 'c240', 'hex') || decode(repeat('00', 64), 'hex');
  iv bytea := decode(repeat('0a', 12), 'hex'); ct bytea := decode('41585631', 'hex') || decode(repeat('5c', 200), 'hex'); sha bytea;
  w1 jsonb; w2 jsonb; ws jsonb; st jsonb; g jsonb; au jsonb; n0 bigint; v1 bigint; fp text := repeat('7', 40);
BEGIN
  -- the scan
  IF public.fvault_openpgp_scan(cert) <> 'ok' THEN RAISE EXCEPTION 'E203 selftest: a public certificate must pass the scan (got %)', public.fvault_openpgp_scan(cert); END IF;
  IF public.fvault_openpgp_scan(sec) <> 'secret_key' THEN RAISE EXCEPTION 'E203 selftest: a secret key packet must be refused'; END IF;
  IF public.fvault_openpgp_scan(convert_to('-----BEGIN PGP PRIVATE KEY BLOCK-----', 'UTF8') || decode(repeat('00', 8), 'hex')) <> 'armored' THEN RAISE EXCEPTION 'E203 selftest: armour must be refused'; END IF;
  IF public.fvault_openpgp_scan(decode('0102030405060708', 'hex')) <> 'bad' OR public.fvault_openpgp_scan(NULL) <> 'bad' THEN RAISE EXCEPTION 'E203 selftest: junk must be bad'; END IF;
  sha := sha256(cert);
  SELECT user_id INTO uid FROM public.founder_accounts LIMIT 1;
  IF uid IS NULL THEN RETURN 'E203 selftest SKIP: founder_accounts is empty'; END IF;
  BEGIN
    SELECT count(*) INTO n0 FROM public.fvault_passkey WHERE user_id = uid AND revoked_at IS NULL;
    IF n0 > 0 THEN RETURN 'E203 selftest SKIP: the founder already has vault passkeys (the test needs a clean start)'; END IF;
    -- not a founder
    IF public.fvault_challenge_new(gen_random_uuid(), 'register') ->> 'why' <> 'not_founder' OR public.fvault_challenge_new(uid, 'nope') ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E203 selftest: challenge refusals'; END IF;
    -- registering the first passkey while locked is allowed; the second is refused while locked
    ch := public.fvault_challenge_new(uid, 'register') ->> 'challenge';
    IF ch !~ '^[0-9a-f]{64}$' THEN RAISE EXCEPTION 'E203 selftest: a challenge is issued'; END IF;
    IF public.fvault_passkey_register(uid, c1, pub, true, 'phone', repeat('0', 64)) <> 'bad_challenge' THEN RAISE EXCEPTION 'E203 selftest: a wrong challenge is refused'; END IF;
    IF public.fvault_passkey_register(uid, c1, pub, true, 'phone', ch) <> 'ok' THEN RAISE EXCEPTION 'E203 selftest: the first passkey registers while locked'; END IF;
    IF public.fvault_passkey_register(uid, c1, pub, true, 'phone', ch) <> 'locked' THEN RAISE EXCEPTION 'E203 selftest: after the first passkey the folder is locked for registering'; END IF;
    ch := public.fvault_challenge_new(uid, 'register') ->> 'challenge';
    IF public.fvault_passkey_register(uid, c2, pub, true, 'computer', ch) <> 'locked' THEN RAISE EXCEPTION 'E203 selftest: a second passkey needs the folder open'; END IF;
    -- state: locked tells nothing
    st := public.fvault_state(uid, 'security');
    IF st ->> 'state' <> 'locked' OR st ? 'passkeys' THEN RAISE EXCEPTION 'E203 selftest: a locked folder tells nothing (%)', st; END IF;
    -- a touch, then unlock
    ch := public.fvault_challenge_new(uid, 'assert') ->> 'challenge';
    r := public.fvault_passkey_assert(uid, c1, 5, ch);
    IF r ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E203 selftest: a verified touch is recorded (%)', r; END IF;
    t1 := (r ->> 'touch')::bigint;
    IF public.fvault_passkey_assert(uid, c1, 5, ch) ->> 'why' <> 'bad_challenge' THEN RAISE EXCEPTION 'E203 selftest: an assertion challenge works once'; END IF;
    ch := public.fvault_challenge_new(uid, 'assert') ->> 'challenge';
    IF public.fvault_passkey_assert(uid, c1, 5, ch) ->> 'why' <> 'counter_back' THEN RAISE EXCEPTION 'E203 selftest: a counter that did not go up is refused'; END IF;
    IF public.fvault_unlock_open(uid, t1 + 9999) ->> 'why' <> 'no_fresh_touch' THEN RAISE EXCEPTION 'E203 selftest: an unknown touch cannot open the folder'; END IF;
    IF public.fvault_unlock_open(uid, t1) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E203 selftest: a fresh touch opens the folder'; END IF;
    IF public.fvault_unlock_open(uid, t1) ->> 'why' <> 'no_fresh_touch' THEN RAISE EXCEPTION 'E203 selftest: a touch works once'; END IF;
    st := public.fvault_state(uid, 'security');
    IF st ->> 'state' <> 'open' OR (st ->> 'seconds_left')::int NOT BETWEEN 200 AND 300 THEN RAISE EXCEPTION 'E203 selftest: open for about five minutes (%)', st; END IF;
    -- the second passkey (now unlocked)
    ch := public.fvault_challenge_new(uid, 'register') ->> 'challenge';
    IF public.fvault_passkey_register(uid, c2, pub, true, 'computer', ch) <> 'ok' THEN RAISE EXCEPTION 'E203 selftest: a second passkey registers when open'; END IF;
    ch := public.fvault_challenge_new(uid, 'register') ->> 'challenge';
    IF public.fvault_passkey_register(uid, c3, pub, false, 'no prf key', ch) <> 'ok' THEN RAISE EXCEPTION 'E203 selftest: a passkey without PRF registers (it just cannot wrap)'; END IF;
    -- vault put refusals (each burns nothing it should not)
    w1 := jsonb_build_object('cred', encode(c1, 'hex'), 'salt', repeat('b2', 32), 'iv', repeat('c3', 12), 'wrapped', repeat('d4', 48));
    w2 := jsonb_build_object('cred', encode(c2, 'hex'), 'salt', repeat('f6', 32), 'iv', repeat('07', 12), 'wrapped', repeat('18', 48));
    ws := jsonb_build_array(w1, w2);
    FOR i IN 1..6 LOOP
      ch := public.fvault_challenge_new(uid, 'assert') ->> 'challenge';
      r := public.fvault_passkey_assert(uid, CASE WHEN i % 2 = 1 THEN c1 ELSE c2 END, 10 + i, ch);
      IF r ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E203 selftest: touch %', i; END IF;
      IF i = 1 THEN t1 := (r ->> 'touch')::bigint; ELSIF i = 2 THEN t2 := (r ->> 'touch')::bigint; ELSIF i = 3 THEN t3 := (r ->> 'touch')::bigint; ELSIF i = 4 THEN t4 := (r ->> 'touch')::bigint; ELSIF i = 5 THEN t5 := (r ->> 'touch')::bigint; ELSE t6 := (r ->> 'touch')::bigint; END IF;
    END LOOP;
    IF public.fvault_put_touch(uid, t1, 'Bad Label', fp, cert, iv, ct, ws) <> 'bad_input' OR public.fvault_put_touch(uid, t1, 'security', fp, cert, decode('0a', 'hex'), ct, ws) <> 'bad_input' THEN RAISE EXCEPTION 'E203 selftest: bad input is refused'; END IF;
    IF public.fvault_put_touch(uid, t1, 'security', fp, sec, iv, ct, ws) <> 'secret_key' THEN RAISE EXCEPTION 'E203 selftest: a secret key is never stored'; END IF;
    IF public.fvault_put_touch(uid, t1, 'security', fp, cert, iv, ct, jsonb_build_array(w1)) <> 'needs_two_credentials' THEN RAISE EXCEPTION 'E203 selftest: one passkey is refused'; END IF;
    IF public.fvault_put_touch(uid, t1, 'security', fp, cert, iv, ct, jsonb_build_array(w1, w1)) <> 'duplicate_credential' THEN RAISE EXCEPTION 'E203 selftest: the same passkey twice is refused'; END IF;
    IF public.fvault_put_touch(uid, t1, 'security', fp, cert, iv, ct, jsonb_build_array(w1, jsonb_build_object('cred', encode(c3, 'hex'), 'salt', repeat('f6', 32), 'iv', repeat('07', 12), 'wrapped', repeat('18', 48)))) <> 'unknown_credential' THEN RAISE EXCEPTION 'E203 selftest: a passkey without PRF cannot wrap'; END IF;
    IF public.fvault_put_touch(uid, t1, 'security', fp, cert, iv, ct, jsonb_build_array(w1, w2 || '{"salt":"zz"}'::jsonb)) <> 'bad_input' THEN RAISE EXCEPTION 'E203 selftest: a bad wrap is refused'; END IF;
    IF public.fvault_put_touch(uid, t1 + 9999, 'security', fp, cert, iv, ct, ws) <> 'no_fresh_touch' THEN RAISE EXCEPTION 'E203 selftest: a put needs a fresh touch'; END IF;
    IF public.fvault_put_touch(uid, t1, 'security', fp, cert, iv, ct, ws) <> 'ok' THEN RAISE EXCEPTION 'E203 selftest: a sealed vault with two passkeys is stored'; END IF;
    IF public.fvault_put_touch(uid, t1, 'security', fp, cert, iv, ct, ws) <> 'no_fresh_touch' THEN RAISE EXCEPTION 'E203 selftest: the touch of a put works once'; END IF;
    st := public.fvault_state(uid, 'security');
    IF st #>> '{vault,state}' <> 'active' OR (st #>> '{vault,wraps}')::int <> 2 OR st #>> '{vault,cert_sha256}' <> encode(sha, 'hex') OR st::text ~ 'secret_ct' THEN RAISE EXCEPTION 'E203 selftest: the state shows the vault and no ciphertext (%)', st; END IF;
    r := public.fvault_cert_public(uid, 'security');
    IF r ->> 'why' <> 'ok' OR decode(r ->> 'cert', 'base64') <> cert OR r ->> 'fingerprint' <> fp THEN RAISE EXCEPTION 'E203 selftest: the public certificate is handed out'; END IF;
    -- open: ticket then get
    IF public.fvault_open_ticket(uid, t2 + 9999, 'security') ->> 'why' <> 'no_fresh_touch' THEN RAISE EXCEPTION 'E203 selftest: a ticket needs a fresh touch'; END IF;
    r := public.fvault_open_ticket(uid, t2, 'security');
    tk := r ->> 'ticket';
    IF tk !~ '^[0-9a-f]{64}$' THEN RAISE EXCEPTION 'E203 selftest: a ticket is issued'; END IF;
    g := public.fvault_get(uid, 'security', tk);
    IF g ->> 'state' <> 'active' OR jsonb_array_length(g -> 'wraps') <> 2 OR decode(g ->> 'secret_ct', 'base64') <> ct OR g ->> 'aad' <> st #>> '{vault,aad}' THEN RAISE EXCEPTION 'E203 selftest: the vault is read with a ticket (%)', g; END IF;
    IF public.fvault_get(uid, 'security', tk) ->> 'state' <> 'bad_ticket' OR public.fvault_get(uid, 'security', repeat('0', 64)) ->> 'state' <> 'bad_ticket' OR public.fvault_get(uid, 'security', NULL) ->> 'state' <> 'bad_ticket' THEN RAISE EXCEPTION 'E203 selftest: a ticket works once, junk is refused'; END IF;
    -- the AAD is the formula the browser uses
    IF g ->> 'aad' <> encode(sha256(decode('41585631', 'hex') || convert_to('security', 'UTF8') || decode('00', 'hex') || convert_to(g ->> 'version', 'UTF8') || decode('00', 'hex') || sha), 'hex') THEN RAISE EXCEPTION 'E203 selftest: the AAD formula'; END IF;
    -- rate limit: five tickets per hour (one used above)
    FOR i IN 1..4 LOOP PERFORM public.fvault_open_ticket(uid, (CASE i WHEN 1 THEN t3 WHEN 2 THEN t4 WHEN 3 THEN t5 ELSE t6 END), 'security'); END LOOP;
    ch := public.fvault_challenge_new(uid, 'assert') ->> 'challenge';
    r := public.fvault_passkey_assert(uid, c1, 100, ch); tt := (r ->> 'touch')::bigint;
    IF public.fvault_open_ticket(uid, tt, 'security') ->> 'why' <> 'rate_limited' THEN RAISE EXCEPTION 'E203 selftest: the sixth ticket in an hour is refused'; END IF;
    -- a second version chains to the first
    ch := public.fvault_challenge_new(uid, 'assert') ->> 'challenge';
    r := public.fvault_passkey_assert(uid, c2, 101, ch); tt := (r ->> 'touch')::bigint;
    IF public.fvault_put_touch(uid, tt, 'security', fp, cert, iv, ct, ws) <> 'ok' THEN RAISE EXCEPTION 'E203 selftest: a second version is accepted'; END IF;
    au := public.fvault_audit();
    IF (au ->> 'vaults')::int < 2 OR (au ->> 'chain_breaks')::int <> 0 OR (au ->> 'with_fewer_than_two_passkeys')::int <> 0 OR (au ->> 'without_matching_cert')::int <> 0 THEN RAISE EXCEPTION 'E203 selftest: the audit finds no weak vault (%)', au; END IF;
    -- lock again
    IF public.fvault_lock_now(uid) <> 'ok' THEN RAISE EXCEPTION 'E203 selftest: lock now'; END IF;
    st := public.fvault_state(uid, 'security');
    IF st ->> 'state' <> 'locked' THEN RAISE EXCEPTION 'E203 selftest: the folder is locked again (%)', st; END IF;
    r := public.fvault_open_ticket(uid, tt, 'security');
    IF r ->> 'why' <> 'locked' THEN RAISE EXCEPTION 'E203 selftest: a locked folder refuses a ticket (%)', r; END IF;
    r := public.fvault_cert_public(uid, 'security');
    IF r ->> 'why' <> 'locked' THEN RAISE EXCEPTION 'E203 selftest: a locked folder hides the certificate (%)', r; END IF;
    r := public.fvault_get(uid, 'security', repeat('1', 64));
    IF r ->> 'state' <> 'locked' THEN RAISE EXCEPTION 'E203 selftest: a locked folder refuses a read (%)', r; END IF;
    -- refusals of the tables themselves
    ok := false; BEGIN UPDATE public.fvault SET secret_iv = iv; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E203 selftest: no refusal (update vault)'; END IF;
    ok := false; BEGIN DELETE FROM public.fvault_wrap; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E203 selftest: no refusal (delete wrap)'; END IF;
    ok := false; BEGIN TRUNCATE public.fvault_wrap; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E203 selftest: no refusal (truncate wrap)'; END IF;
    ok := false; BEGIN DELETE FROM public.fvault_passkey; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E203 selftest: no refusal (delete passkey)'; END IF;
    ok := false; BEGIN UPDATE public.fvault_passkey SET label = 'x'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E203 selftest: no refusal (edit passkey)'; END IF;
    ok := false; BEGIN UPDATE public.fvault_passkey SET sign_count = 0 WHERE sign_count > 0; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E203 selftest: no refusal (counter back)'; END IF;
    ok := false; BEGIN UPDATE public.fvault_touch SET expires_at = expires_at + interval '1 second'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E203 selftest: no refusal (edit touch)'; END IF;
    ok := false; BEGIN DELETE FROM public.fvault_unlock; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'E203 selftest: no refusal (delete unlock)'; END IF;
    ok := false; BEGIN INSERT INTO public.fvault (user_id, label, version, cert_sha256, secret_iv, secret_ct) VALUES (uid, 'security', 99, sha, iv, ct); SET CONSTRAINTS ALL IMMEDIATE; EXCEPTION WHEN check_violation THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E203 selftest: no refusal (a vault row without two passkeys)'; END IF;
    RAISE EXCEPTION 'E203 selftest passed, rolling back' USING ERRCODE = 'P0BF2';
  EXCEPTION WHEN SQLSTATE 'P0BF2' THEN
    RETURN 'E203 selftest: ALL RULES PASSED (rows rolled back)';
  END;
END $t$;
REVOKE ALL ON FUNCTION public.fvault_selftest() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN GRANT EXECUTE ON FUNCTION public.fvault_selftest() TO service_role; END IF; END $g$;
SELECT public.fvault_selftest();
