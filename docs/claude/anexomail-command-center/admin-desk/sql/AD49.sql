-- AD49 (phase 1o, card B12 = BL-48 KEY TRANSPARENCY, step G3v-V1: THE SEALED VAULT TABLE). NEW file on top of AD05, AD45 and AD48; none of them is edited.
-- ======================================================================================================================================================================================================
-- HIS WORD (30 Nov 2026 19:42 PKT): the key of security@anexomail.com stays inside the system and only the founder can open it. The key is made in his browser, wrapped there, and THIS file is where the server keeps the wrapped copy.
-- AD49 = AD01..AD48 CARRIED FORWARD. WHAT AD49 ADDS (the server side holds CIPHERTEXT ONLY, it never holds a key that can open it):
--   1) desk.fadm_key_vault: one append-only row per vault version of a RESTRICTED mailbox: the OpenPGP secret key sealed by the browser with AES-256-GCM under a random data key (secret_iv 12 bytes, secret_ct = the 4-byte magic AXV1 + ciphertext + 16-byte tag).
--      The magic AXV1 has bit 7 clear, so the stored bytes can never parse as an OpenPGP packet stream (and AD48 would refuse a plain secret key at the key log anyway). cert_sha256 BINDS the vault to the public certificate that is ACTIVE in the key log.
--   2) desk.fadm_key_vault_wrap: the data key wrapped once PER PASSKEY (credential id, 32-byte PRF salt, 12-byte IV, 48-byte wrapped key = 32 + 16 tag). A vault needs AT LEAST TWO different passkeys: enforced by the door AND by a deferred constraint trigger, so a lost passkey can never lose the mail.
--   3) doors (closed words): key_vault_put (ok, bad_input, no_such_address, not_restricted, no_matching_key, needs_two_credentials, duplicate_credential), key_vault_get (the active vault as ciphertext, one ledger line per read), key_vault_state (counts only), key_vault_audit.
--   3b) ADVANCE LEVEL 2 (rewritten after his 'duniya ka super advance' order): (a) HASH CHAIN: every vault version carries prev_hash + row_hash (SHA-256 over the previous hash, the AAD, IV and ciphertext), so a removed, swapped or edited version is found by key_vault_audit;
--      (b) AAD BINDING: the database computes aad = SHA-256('AXV1' | address | version | cert_sha256) and hands it to the browser, which MUST use it as AES-GCM additional data, so a ciphertext cannot be moved to another address, version or certificate; (c) SINGLE-USE OPEN TICKET: a read needs a ticket (60 seconds, one use, only its SHA-256 stored) issued by key_vault_ticket after the Rust door verified a fresh passkey touch; max 5 tickets per address per hour (closed word rate_limited), so a stolen session cannot read the vault in a loop.
--   4) both tables are append-only (AD35 freeze triggers), forced RLS deny-all, closed to PUBLIC; the ledger gets vault.put, vault.read, vault.audit with counts only, never bytes.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 forced RLS deny-all, deferred CONSTRAINT TRIGGER, composite checks on exact byte lengths (AES-256-GCM, 12-byte IV, 32-byte PRF salt, 48-byte wrapped key), SECURITY DEFINER doors with pinned search_path + timeouts,
--   advisory lock per address, append-only freeze triggers, closed answer words, rolled-back selftest.
-- SCHEMA-FIRST: read before writing: AD05 (desk.fadm_address with kind and visibility, desk.fadm_mailbox), AD45 (desk.fadm_key_event with cert_sha256, key_current, key_event_add), AD48 (desk.openpgp_scan, key_event_nosecret, the closed-word style),
--   AD35 (desk.ledger_checkpoint_frozen), AD47 (selftest style), AD01/AD02 (desk.fadm_audit, desk.fadm_ledger_kind).
-- ADVANCE-RESEARCH: [1p] B12 step G3v (docs/claude/anexomail-command-center/admin-desk/D6-B12-STEP-G3V-SEALED-VAULT-PLAN-30NOV.md and D6-B12-STEP-G3V-V1-RESEARCH-LIST-30NOV.md): Yubico developer guide to WebAuthn PRF (random data key, one key-encryption key per authenticator derived by HKDF from the PRF output,
--   AES-GCM wrap, IV and ciphertext on the server, a backup authenticator adds its own wrapped copy), NIST SP 800-38D (AES-GCM: 96-bit IV, 128-bit tag), RFC 5869 (HKDF), RFC 9580 / RFC 9980 (the key that is sealed), OWASP Logging (counts only in the ledger).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD49-check.sql
-- WHAT IT ADDS: ledger words vault.put, vault.read, vault.audit, ad49.selftest; tables desk.fadm_key_vault, desk.fadm_key_vault_wrap; functions desk.key_vault_two, desk.key_vault_put, desk.fadm_key_vault_ticket, desk.key_vault_seal, desk.key_vault_ticket_guard, desk.key_vault_ticket, desk.key_vault_get(text,text), desk.key_vault_state, desk.key_vault_audit.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the three doors (put, get, state) only, never a table right. PUBLIC has nothing.
-- HONEST LIMITS: PostgreSQL cannot tell good ciphertext from random bytes; it checks the shape (magic, lengths, two passkeys, binding to the active public certificate). Whether the browser really sealed the key correctly is proven by the kernel (V2) and a wired test with a software authenticator.
--   Whoever can call the doors can store or read the CIPHERTEXT; opening it needs a passkey PRF value that never reaches the server.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_address') IS NULL OR to_regclass('desk.fadm_key_event') IS NULL OR to_regprocedure('desk.openpgp_scan(bytea)') IS NULL OR to_regprocedure('desk.ledger_checkpoint_frozen()') IS NULL OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL THEN
    RAISE EXCEPTION 'AD49 needs AD05, AD45 and AD48 first (desk.fadm_address, desk.fadm_key_event, desk.openpgp_scan, desk.ledger_checkpoint_frozen)' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('vault.put', 'notice', 'B12 AD49: a sealed key vault version was stored (address, version and the number of passkeys only)'),
  ('vault.read', 'notice', 'B12 AD49: the sealed vault ciphertext was handed out (address and version only)'),
  ('vault.ticket', 'notice', 'B12 AD49: a single-use vault open ticket was issued (address only)'),
  ('vault.audit', 'info', 'B12 AD49: vault audit run (counts only)'),
  ('ad49.selftest', 'info', 'AD49')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE SEALED SECRET (ciphertext only) -------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_key_vault (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  local_part  text   NOT NULL REFERENCES desk.fadm_address(local_part),
  version     integer NOT NULL CHECK (version >= 1),
  cert_sha256 bytea  NOT NULL CHECK (octet_length(cert_sha256) = 32),
  secret_iv   bytea  NOT NULL CHECK (octet_length(secret_iv) = 12),
  secret_ct   bytea  NOT NULL CHECK (octet_length(secret_ct) BETWEEN 36 AND 262144 AND substring(secret_ct FROM 1 FOR 4) = decode('41585631', 'hex')),
  aad         bytea  NOT NULL CHECK (octet_length(aad) = 32),
  prev_hash   bytea  NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash    bytea  NOT NULL CHECK (octet_length(row_hash) = 32),
  at          timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (local_part, version)
);
-- 2) THE DATA KEY WRAPPED PER PASSKEY ----------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_key_vault_wrap (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  vault_id     bigint NOT NULL REFERENCES desk.fadm_key_vault(id),
  credential_id bytea NOT NULL CHECK (octet_length(credential_id) BETWEEN 16 AND 1024),
  prf_salt     bytea  NOT NULL CHECK (octet_length(prf_salt) = 32),
  wrap_iv      bytea  NOT NULL CHECK (octet_length(wrap_iv) = 12),
  wrapped_dek  bytea  NOT NULL CHECK (octet_length(wrapped_dek) = 48),
  UNIQUE (vault_id, credential_id)
);
CREATE INDEX IF NOT EXISTS fadm_key_vault_wrap_vault ON desk.fadm_key_vault_wrap (vault_id);

-- UPGRADE PATH (the first AD49 may already be on a server): add the level-2 columns to an existing table. An old table is empty (the first version had no door that could be reached before it was replaced); if rows exist the upgrade refuses instead of guessing.
ALTER TABLE desk.fadm_key_vault ADD COLUMN IF NOT EXISTS aad bytea;
ALTER TABLE desk.fadm_key_vault ADD COLUMN IF NOT EXISTS prev_hash bytea;
ALTER TABLE desk.fadm_key_vault ADD COLUMN IF NOT EXISTS row_hash bytea;
DO $u$ BEGIN
  IF EXISTS (SELECT 1 FROM desk.fadm_key_vault WHERE aad IS NULL OR prev_hash IS NULL OR row_hash IS NULL) THEN
    RAISE EXCEPTION 'AD49 upgrade: a vault row without the chain columns exists; stop and ask the founder' USING ERRCODE = 'P0BF1';
  END IF;
  ALTER TABLE desk.fadm_key_vault ALTER COLUMN aad SET NOT NULL, ALTER COLUMN prev_hash SET NOT NULL, ALTER COLUMN row_hash SET NOT NULL;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_key_vault'::regclass AND conname = 'fadm_key_vault_hash_len') THEN
    ALTER TABLE desk.fadm_key_vault ADD CONSTRAINT fadm_key_vault_hash_len CHECK (octet_length(aad) = 32 AND octet_length(prev_hash) = 32 AND octet_length(row_hash) = 32);
  END IF;
END $u$;
DROP FUNCTION IF EXISTS desk.key_vault_get(text);

CREATE TABLE IF NOT EXISTS desk.fadm_key_vault_ticket (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  local_part  text   NOT NULL REFERENCES desk.fadm_address(local_part),
  token_sha256 bytea NOT NULL UNIQUE CHECK (octet_length(token_sha256) = 32),
  issued_at   timestamptz NOT NULL DEFAULT clock_timestamp(),
  expires_at  timestamptz NOT NULL,
  used_at     timestamptz,
  CHECK (expires_at > issued_at AND expires_at <= issued_at + interval '120 seconds')
);
CREATE INDEX IF NOT EXISTS fadm_key_vault_ticket_addr ON desk.fadm_key_vault_ticket (local_part, issued_at);

-- the database, not the caller, computes the AAD and the hash chain
CREATE OR REPLACE FUNCTION desk.key_vault_seal() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea;
BEGIN
  SELECT row_hash INTO prev FROM desk.fadm_key_vault WHERE local_part = NEW.local_part ORDER BY version DESC LIMIT 1;
  NEW.prev_hash := coalesce(prev, decode(repeat('00', 32), 'hex'));
  NEW.aad := sha256(decode('41585631', 'hex') || convert_to(NEW.local_part, 'UTF8') || decode('00', 'hex') || convert_to(NEW.version::text, 'UTF8') || decode('00', 'hex') || NEW.cert_sha256);
  NEW.row_hash := sha256(NEW.prev_hash || NEW.aad || NEW.secret_iv || NEW.secret_ct);
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS key_vault_seal ON desk.fadm_key_vault;
CREATE TRIGGER key_vault_seal BEFORE INSERT ON desk.fadm_key_vault FOR EACH ROW EXECUTE FUNCTION desk.key_vault_seal();

-- a ticket may only be marked used, once; nothing else about it may change
CREATE OR REPLACE FUNCTION desk.key_vault_ticket_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN
  IF TG_OP <> 'UPDATE' OR OLD.used_at IS NOT NULL OR NEW.used_at IS NULL OR (NEW.id, NEW.local_part, NEW.token_sha256, NEW.issued_at, NEW.expires_at) IS DISTINCT FROM (OLD.id, OLD.local_part, OLD.token_sha256, OLD.issued_at, OLD.expires_at) THEN
    RAISE EXCEPTION 'a vault ticket can only be marked used, once' USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS ticket_once ON desk.fadm_key_vault_ticket;
CREATE TRIGGER ticket_once BEFORE UPDATE ON desk.fadm_key_vault_ticket FOR EACH ROW EXECUTE FUNCTION desk.key_vault_ticket_guard();
DROP TRIGGER IF EXISTS ticket_nodelete ON desk.fadm_key_vault_ticket;
CREATE TRIGGER ticket_nodelete BEFORE DELETE ON desk.fadm_key_vault_ticket FOR EACH ROW EXECUTE FUNCTION desk.ledger_checkpoint_frozen();
DROP TRIGGER IF EXISTS ticket_notrunc ON desk.fadm_key_vault_ticket;
CREATE TRIGGER ticket_notrunc BEFORE TRUNCATE ON desk.fadm_key_vault_ticket FOR EACH STATEMENT EXECUTE FUNCTION desk.ledger_checkpoint_frozen();

DO $p$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['fadm_key_vault', 'fadm_key_vault_wrap', 'fadm_key_vault_ticket'] LOOP
    EXECUTE format('ALTER TABLE desk.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE desk.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('REVOKE ALL ON desk.%I FROM PUBLIC', t);
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = t AND policyname = 'p_vault_none') THEN
      EXECUTE format('CREATE POLICY p_vault_none ON desk.%I FOR ALL USING (false) WITH CHECK (false)', t);
    END IF;
    IF t <> 'fadm_key_vault_ticket' THEN
      EXECUTE format('DROP TRIGGER IF EXISTS vault_frozen ON desk.%I', t);
      EXECUTE format('CREATE TRIGGER vault_frozen BEFORE UPDATE OR DELETE ON desk.%I FOR EACH ROW EXECUTE FUNCTION desk.ledger_checkpoint_frozen()', t);
      EXECUTE format('DROP TRIGGER IF EXISTS vault_frozen_t ON desk.%I', t);
      EXECUTE format('CREATE TRIGGER vault_frozen_t BEFORE TRUNCATE ON desk.%I FOR EACH STATEMENT EXECUTE FUNCTION desk.ledger_checkpoint_frozen()', t);
    END IF;
  END LOOP;
END $p$;

-- a vault with fewer than two passkeys can never be committed, by any route
CREATE OR REPLACE FUNCTION desk.key_vault_two() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN
  IF (SELECT count(DISTINCT credential_id) FROM desk.fadm_key_vault_wrap WHERE vault_id = NEW.id) < 2 THEN
    RAISE EXCEPTION 'a key vault needs at least two different passkeys' USING ERRCODE = 'check_violation';
  END IF;
  RETURN NULL;
END $f$;
DROP TRIGGER IF EXISTS key_vault_two ON desk.fadm_key_vault;
CREATE CONSTRAINT TRIGGER key_vault_two AFTER INSERT ON desk.fadm_key_vault DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION desk.key_vault_two();

-- 3) THE DOORS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- p_wraps = [{"cred":"<hex>","salt":"<hex 32 bytes>","iv":"<hex 12 bytes>","wrapped":"<hex 48 bytes>"}, ...]
CREATE OR REPLACE FUNCTION desk.key_vault_put(p_local text, p_cert_sha256 bytea, p_secret_iv bytea, p_secret_ct bytea, p_wraps jsonb) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE vis text; ak text; active_sha bytea; ver integer; vid bigint; w jsonb; n integer := 0; creds bytea[] := '{}'; c bytea;
BEGIN
  IF p_local IS NULL OR p_cert_sha256 IS NULL OR octet_length(p_cert_sha256) <> 32 OR p_secret_iv IS NULL OR octet_length(p_secret_iv) <> 12 OR p_secret_ct IS NULL OR octet_length(p_secret_ct) NOT BETWEEN 36 AND 262144
     OR substring(p_secret_ct FROM 1 FOR 4) <> decode('41585631', 'hex') OR p_wraps IS NULL OR jsonb_typeof(p_wraps) <> 'array' OR jsonb_array_length(p_wraps) > 16 THEN
    RETURN 'bad_input';
  END IF;
  SELECT kind, visibility INTO ak, vis FROM desk.fadm_address WHERE local_part = p_local;
  IF ak IS NULL THEN RETURN 'no_such_address'; END IF;
  IF ak <> 'mailbox' OR vis <> 'restricted' THEN RETURN 'not_restricted'; END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_key_vault'));
  SELECT e.cert_sha256 INTO active_sha FROM desk.fadm_key_event e WHERE e.local_part = p_local AND e.kind IN ('publish', 'rotate')
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq)
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event nx WHERE nx.local_part = e.local_part AND nx.kind IN ('publish', 'rotate') AND nx.seq > e.seq)
   ORDER BY e.seq DESC LIMIT 1;
  IF active_sha IS NULL OR active_sha <> p_cert_sha256 THEN RETURN 'no_matching_key'; END IF;
  FOR w IN SELECT * FROM jsonb_array_elements(p_wraps) LOOP
    IF jsonb_typeof(w) <> 'object' OR (w ->> 'cred') !~ '^[0-9a-f]+$' OR length(w ->> 'cred') NOT BETWEEN 32 AND 2048 OR length(w ->> 'cred') % 2 <> 0 OR (w ->> 'salt') !~ '^[0-9a-f]{64}$' OR (w ->> 'iv') !~ '^[0-9a-f]{24}$' OR (w ->> 'wrapped') !~ '^[0-9a-f]{96}$' THEN RETURN 'bad_input'; END IF;
    c := decode(w ->> 'cred', 'hex');
    IF c = ANY (creds) THEN RETURN 'duplicate_credential'; END IF;
    creds := creds || c; n := n + 1;
  END LOOP;
  IF n < 2 THEN RETURN 'needs_two_credentials'; END IF;
  SELECT coalesce(max(version), 0) + 1 INTO ver FROM desk.fadm_key_vault WHERE local_part = p_local;
  INSERT INTO desk.fadm_key_vault (local_part, version, cert_sha256, secret_iv, secret_ct) VALUES (p_local, ver, p_cert_sha256, p_secret_iv, p_secret_ct) RETURNING id INTO vid;
  FOR w IN SELECT * FROM jsonb_array_elements(p_wraps) LOOP
    INSERT INTO desk.fadm_key_vault_wrap (vault_id, credential_id, prf_salt, wrap_iv, wrapped_dek) VALUES (vid, decode(w ->> 'cred', 'hex'), decode(w ->> 'salt', 'hex'), decode(w ->> 'iv', 'hex'), decode(w ->> 'wrapped', 'hex'));
  END LOOP;
  PERFORM desk.fadm_audit(NULL, 'vault.put', jsonb_build_object('address', p_local, 'version', ver, 'passkeys', n));
  RETURN 'ok';
END $f$;
COMMENT ON FUNCTION desk.key_vault_put(text, bytea, bytea, bytea, jsonb) IS 'AD49: stores a new sealed vault version (ciphertext only) of a restricted mailbox, bound to the ACTIVE public certificate, with the data key wrapped for at least two different passkeys.';

CREATE OR REPLACE FUNCTION desk.key_vault_ticket(p_local text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE tok text; ak text; vis text;
BEGIN
  IF p_local IS NULL THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT kind, visibility INTO ak, vis FROM desk.fadm_address WHERE local_part = p_local;
  IF ak IS NULL THEN RETURN jsonb_build_object('why', 'no_such_address'); END IF;
  IF ak <> 'mailbox' OR vis <> 'restricted' THEN RETURN jsonb_build_object('why', 'not_restricted'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_key_vault_ticket'));
  IF (SELECT count(*) FROM desk.fadm_key_vault_ticket WHERE local_part = p_local AND issued_at > clock_timestamp() - interval '1 hour') >= 5 THEN RETURN jsonb_build_object('why', 'rate_limited'); END IF;
  tok := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
  INSERT INTO desk.fadm_key_vault_ticket (local_part, token_sha256, expires_at) VALUES (p_local, sha256(convert_to(tok, 'UTF8')), clock_timestamp() + interval '60 seconds');
  PERFORM desk.fadm_audit(NULL, 'vault.ticket', jsonb_build_object('address', p_local));
  RETURN jsonb_build_object('why', 'ok', 'ticket', tok, 'seconds', 60);
END $f$;
COMMENT ON FUNCTION desk.key_vault_ticket(text) IS 'AD49: issues a single-use vault open ticket (60 s, only its SHA-256 is stored, max 5 per address per hour); called by the Rust door only after a fresh passkey touch was verified.';

CREATE OR REPLACE FUNCTION desk.key_vault_get(p_local text, p_ticket text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE v record; wr jsonb; tid bigint;
BEGIN
  IF p_local IS NULL OR p_ticket IS NULL OR p_ticket !~ '^[0-9a-f]{64}$' THEN RETURN jsonb_build_object('state', 'bad_ticket'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_key_vault_ticket'));
  SELECT id INTO tid FROM desk.fadm_key_vault_ticket WHERE local_part = p_local AND token_sha256 = sha256(convert_to(p_ticket, 'UTF8')) AND used_at IS NULL AND expires_at > clock_timestamp();
  IF tid IS NULL THEN RETURN jsonb_build_object('state', 'bad_ticket'); END IF;
  UPDATE desk.fadm_key_vault_ticket SET used_at = clock_timestamp() WHERE id = tid;
  SELECT * INTO v FROM desk.fadm_key_vault WHERE local_part = p_local ORDER BY version DESC LIMIT 1;
  IF NOT FOUND THEN RETURN jsonb_build_object('state', 'none'); END IF;
  SELECT jsonb_agg(jsonb_build_object('cred', encode(credential_id, 'hex'), 'salt', encode(prf_salt, 'hex'), 'iv', encode(wrap_iv, 'hex'), 'wrapped', encode(wrapped_dek, 'hex')) ORDER BY id) INTO wr FROM desk.fadm_key_vault_wrap WHERE vault_id = v.id;
  PERFORM desk.fadm_audit(NULL, 'vault.read', jsonb_build_object('address', p_local, 'version', v.version));
  RETURN jsonb_build_object('state', 'active', 'version', v.version, 'cert_sha256', encode(v.cert_sha256, 'hex'), 'aad', encode(v.aad, 'hex'), 'row_hash', encode(v.row_hash, 'hex'), 'secret_iv', encode(v.secret_iv, 'hex'), 'secret_ct', encode(v.secret_ct, 'base64'), 'wraps', wr);
END $f$;
COMMENT ON FUNCTION desk.key_vault_get(text, text) IS 'AD49: the newest sealed vault as ciphertext plus the AAD the browser must use; only with a valid single-use ticket; every read leaves one ledger line (address and version).';

CREATE OR REPLACE FUNCTION desk.key_vault_state(p_local text) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT coalesce((SELECT jsonb_build_object('state', 'active', 'version', v.version, 'passkeys', (SELECT count(*) FROM desk.fadm_key_vault_wrap w WHERE w.vault_id = v.id), 'cert_sha256', encode(v.cert_sha256, 'hex'), 'aad', encode(v.aad, 'hex'), 'since', v.at)
    FROM desk.fadm_key_vault v WHERE v.local_part = p_local ORDER BY v.version DESC LIMIT 1), jsonb_build_object('state', 'none'))
$f$;
COMMENT ON FUNCTION desk.key_vault_state(text) IS 'AD49: state of the vault of an address (none or active, version, number of passkeys); no ciphertext, no ledger line.';

CREATE OR REPLACE FUNCTION desk.key_vault_audit() RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
DECLARE n bigint; few bigint; unbound bigint; broken bigint; r jsonb;
BEGIN
  SELECT count(*) INTO n FROM desk.fadm_key_vault;
  SELECT count(*) INTO few FROM desk.fadm_key_vault v WHERE (SELECT count(DISTINCT credential_id) FROM desk.fadm_key_vault_wrap w WHERE w.vault_id = v.id) < 2;
  SELECT count(*) INTO unbound FROM desk.fadm_key_vault v WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_key_event e WHERE e.local_part = v.local_part AND e.cert_sha256 = v.cert_sha256);
  SELECT count(*) INTO broken FROM (SELECT v.*, lag(v.row_hash) OVER (PARTITION BY v.local_part ORDER BY v.version) AS lh FROM desk.fadm_key_vault v) q
    WHERE q.prev_hash IS DISTINCT FROM coalesce(q.lh, decode(repeat('00', 32), 'hex')) OR q.row_hash <> sha256(q.prev_hash || q.aad || q.secret_iv || q.secret_ct)
       OR q.aad <> sha256(decode('41585631', 'hex') || convert_to(q.local_part, 'UTF8') || decode('00', 'hex') || convert_to(q.version::text, 'UTF8') || decode('00', 'hex') || q.cert_sha256);
  r := jsonb_build_object('chain_breaks', broken, 'vaults', n, 'with_fewer_than_two_passkeys', few, 'without_matching_key_event', unbound);
  PERFORM desk.fadm_audit(NULL, 'vault.audit', r);
  RETURN r;
END $f$;
COMMENT ON FUNCTION desk.key_vault_audit() IS 'AD49: counts vaults, vaults with fewer than two passkeys and vaults whose public certificate is not in the key log (all must be 0 except the first); one ledger line, counts only.';

REVOKE ALL ON FUNCTION desk.key_vault_two() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.key_vault_put(text, bytea, bytea, bytea, jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.key_vault_get(text, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.key_vault_ticket(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.key_vault_seal() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.key_vault_ticket_guard() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.key_vault_state(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.key_vault_audit() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  GRANT EXECUTE ON FUNCTION desk.key_vault_get(text, text) TO desk_app;
  -- key_vault_put and key_vault_ticket are NOT granted to the app role: AD50 gives it the touch doors that call them (an installed first AD49 had the grants; AD50 revokes them)
  GRANT EXECUTE ON FUNCTION desk.key_vault_state(text) TO desk_app;
  GRANT EXECUTE ON FUNCTION desk.key_vault_audit() TO desk_app;
END IF; END $g$;

-- 4) SELFTEST (rolled back; P0BF2 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad49_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD49 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE sha bytea; pub bytea := decode('c646', 'hex') || decode(repeat('11', 70), 'hex'); iv bytea := decode(repeat('0a', 12), 'hex'); ct bytea := decode('41585631', 'hex') || decode(repeat('5c', 200), 'hex');
  i integer; tk text; w1 jsonb; w2 jsonb; ws jsonb; st jsonb; g jsonb; au jsonb; ok boolean; l0 bigint; v1 bigint;
BEGIN
  IF desk.key_current('security') ->> 'state' = 'none' THEN
    PERFORM pg_temp.ad49_ok(desk.key_event_add('security', 'publish', 'v6_pqc', repeat('7', 40), pub) = 'ok', 'a public certificate for security@ (selftest)');
  END IF;
  SELECT e.cert_sha256 INTO sha FROM desk.fadm_key_event e WHERE e.local_part = 'security' AND e.kind IN ('publish', 'rotate') ORDER BY e.seq DESC LIMIT 1;
  PERFORM pg_temp.ad49_ok(sha IS NOT NULL, 'security@ has a certificate in the key log');
  w1 := jsonb_build_object('cred', repeat('a1', 32), 'salt', repeat('b2', 32), 'iv', repeat('c3', 12), 'wrapped', repeat('d4', 48));
  w2 := jsonb_build_object('cred', repeat('e5', 32), 'salt', repeat('f6', 32), 'iv', repeat('07', 12), 'wrapped', repeat('18', 48));
  ws := jsonb_build_array(w1, w2);
  PERFORM pg_temp.ad49_ok(desk.key_vault_put(NULL, sha, iv, ct, ws) = 'bad_input' AND desk.key_vault_put('security', sha, decode('0a', 'hex'), ct, ws) = 'bad_input' AND desk.key_vault_put('security', sha, iv, decode(repeat('5c', 200), 'hex'), ws) = 'bad_input', 'bad shapes and a ciphertext without the magic are refused');
  PERFORM pg_temp.ad49_ok(desk.key_vault_put('nobody', sha, iv, ct, ws) = 'no_such_address', 'an unknown address is refused');
  PERFORM pg_temp.ad49_ok(desk.key_vault_put('hello', sha, iv, ct, ws) = 'not_restricted', 'a staff mailbox cannot hold a vault');
  PERFORM pg_temp.ad49_ok(desk.key_vault_put('security', decode(repeat('00', 32), 'hex'), iv, ct, ws) = 'no_matching_key', 'a vault must be bound to the ACTIVE public certificate');
  PERFORM pg_temp.ad49_ok(desk.key_vault_put('security', sha, iv, ct, jsonb_build_array(w1)) = 'needs_two_credentials', 'one passkey is refused');
  PERFORM pg_temp.ad49_ok(desk.key_vault_put('security', sha, iv, ct, jsonb_build_array(w1, w1)) = 'duplicate_credential', 'the same passkey twice is refused');
  PERFORM pg_temp.ad49_ok(desk.key_vault_put('security', sha, iv, ct, jsonb_build_array(w1, w2 || '{"salt":"zz"}'::jsonb)) = 'bad_input', 'a bad wrap is refused');
  SELECT count(*) INTO l0 FROM desk.fadm_ledger WHERE kind IN ('vault.put', 'vault.read');
  PERFORM pg_temp.ad49_ok(desk.key_vault_put('security', sha, iv, ct, ws) = 'ok', 'a sealed vault with two passkeys is stored');
  st := desk.key_vault_state('security');
  PERFORM pg_temp.ad49_ok(st ->> 'state' = 'active' AND (st ->> 'passkeys')::int = 2 AND st ->> 'cert_sha256' = encode(sha, 'hex') AND NOT (st ? 'secret_ct'), 'the state shows the vault and no ciphertext');
  tk := desk.key_vault_ticket('security') ->> 'ticket';
  PERFORM pg_temp.ad49_ok(tk ~ '^[0-9a-f]{64}$', 'a ticket is issued');
  g := desk.key_vault_get('security', tk);
  PERFORM pg_temp.ad49_ok(g ->> 'state' = 'active' AND jsonb_array_length(g -> 'wraps') = 2 AND decode(g ->> 'secret_ct', 'base64') = ct AND (g ->> 'aad') ~ '^[0-9a-f]{64}$' AND g ->> 'aad' = desk.key_vault_state('security') ->> 'aad', 'the vault is handed out as the same ciphertext with its AAD');
  PERFORM pg_temp.ad49_ok(desk.key_vault_get('security', tk) ->> 'state' = 'bad_ticket', 'a ticket works only once');
  PERFORM pg_temp.ad49_ok(desk.key_vault_get('security', repeat('0', 64)) ->> 'state' = 'bad_ticket' AND desk.key_vault_get('security', NULL) ->> 'state' = 'bad_ticket' AND desk.key_vault_get('nobody', tk) ->> 'state' = 'bad_ticket', 'a wrong, empty or foreign ticket is refused');
  FOR i IN 1..4 LOOP PERFORM desk.key_vault_ticket('security'); END LOOP;
  PERFORM pg_temp.ad49_ok(desk.key_vault_ticket('security') ->> 'why' = 'rate_limited', 'the sixth ticket in an hour is refused');
  PERFORM pg_temp.ad49_ok(desk.key_vault_ticket('hello') ->> 'why' = 'not_restricted' AND desk.key_vault_ticket('nobody') ->> 'why' = 'no_such_address', 'tickets only for a restricted mailbox');
  PERFORM pg_temp.ad49_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind IN ('vault.put', 'vault.read')) = l0 + 2, 'one ledger line for the put and one for the read');
  PERFORM pg_temp.ad49_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind IN ('vault.put', 'vault.read') AND detail::text ~* '5c5c5c'), 'the ledger holds no ciphertext');
  PERFORM pg_temp.ad49_ok(desk.key_vault_put('security', sha, iv, ct, ws) = 'ok', 'a second put is accepted');
  PERFORM pg_temp.ad49_ok((desk.key_vault_state('security') ->> 'version')::int = (st ->> 'version')::int + 1 AND (SELECT count(*) FROM desk.fadm_key_vault WHERE local_part = 'security') >= 2, 'a second put is a new version, the old one stays');
  au := desk.key_vault_audit();
  PERFORM pg_temp.ad49_ok((au ->> 'vaults')::int >= 2 AND (au ->> 'chain_breaks')::int = 0 AND (au ->> 'with_fewer_than_two_passkeys')::int = 0 AND (au ->> 'without_matching_key_event')::int = 0, 'the audit finds no weak vault');
  -- refusals
  ok := false; BEGIN UPDATE desk.fadm_key_vault_ticket SET expires_at = expires_at + interval '1 second'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  ok := false; BEGIN UPDATE desk.fadm_key_vault_ticket SET used_at = now() WHERE used_at IS NOT NULL; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  ok := false; BEGIN DELETE FROM desk.fadm_key_vault_ticket; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  ok := false; BEGIN UPDATE desk.fadm_key_vault SET secret_iv = iv; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  ok := false; BEGIN DELETE FROM desk.fadm_key_vault_wrap; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  ok := false; BEGIN TRUNCATE desk.fadm_key_vault_wrap; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  ok := false; BEGIN INSERT INTO desk.fadm_key_vault (local_part, version, cert_sha256, secret_iv, secret_ct) VALUES ('security', 99, sha, iv, decode(repeat('5c', 200), 'hex')); EXCEPTION WHEN check_violation THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  ok := false;
  BEGIN
    INSERT INTO desk.fadm_key_vault (local_part, version, cert_sha256, secret_iv, secret_ct) VALUES ('security', 98, sha, iv, ct) RETURNING id INTO v1;
    INSERT INTO desk.fadm_key_vault_wrap (vault_id, credential_id, prf_salt, wrap_iv, wrapped_dek) VALUES (v1, decode(repeat('a1', 32), 'hex'), decode(repeat('b2', 32), 'hex'), decode(repeat('c3', 12), 'hex'), decode(repeat('d4', 48), 'hex'));
    SET CONSTRAINTS ALL IMMEDIATE;
  EXCEPTION WHEN check_violation THEN ok := true; END;
  IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  RAISE EXCEPTION 'AD49 selftest passed, rolling back' USING ERRCODE = 'P0BF2';
EXCEPTION WHEN SQLSTATE 'P0BF2' THEN RAISE NOTICE 'AD49 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
