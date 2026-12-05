-- AD61 = AD01..AD60 CARRIED FORWARD (builds on AD01 desk.fadm_owner + desk.fadm_passkey + desk.fadm_session, AD02 fadm_audit + fadm_ledger_kind + fadm_passkey_guard, AD03 fadm_alert_raise, AD50 passkey challenge + touch,
--   AD52 fadm_vault_gate, AD53 bridge_append_only + p_bridge_none, AD54 bridge_mth / bridge_path / bridge_inclusion_verify, AD60 fadm_level_can). None of them is edited.
-- AD61 (phase BL-R3A0-MIGRATE DOMAIN, SIDE: ADMIN DESK (RESOLUTION HUB); his word 5 Dec 2026: Agla kaam MIG-4 key transfer aur naya SQL AD61, duniya ka advance level, old SQL read kar ke us ke upar): THE HOST MOVE AND THE KEY TRANSFER.
-- =====================================================================================================================================================================================================
-- THE PROBLEM: the Hub moves from admindesk.anexomail.com to commandcenteros.anexomail.com (full and final). A passkey is bound to the host it was made on (WebAuthn RP ID), so the Chairman's keys cannot open the Vault
--   on the new name. AD01 even FIXED the column fadm_passkey.rp_id to the old name. A new key on the new name must NOT be bindable by a password session alone (NIST SP 800-63B-4 sec. 4.1.2.1).
-- WHAT IT ADDS (checklist MIG-4 + MIG-11, docs/claude/anexomail-command-center/domain-migration/BL-R3A0-MIGRATE-DOMAIN-FEATURE-CHECKLIST-05DEC.md):
--   1) desk.fadm_host: the closed registry of the names the Hub may ever serve (row digest, append-only, forced RLS). A new name = a new AD file, never an edit.
--   2) desk.fadm_host_state: the append-only, SHA-256 hash-chained record of which name is SERVED and which old name only redirects (as-of history: fadm_host_as_of). The Hub writes a row at start
--      (fadm_host_observe) only when its setting changed, so the database always knows the live name.
--   3) desk.fadm_passkey.rp_id: the AD01 one-name CHECK is replaced by a FOREIGN KEY to desk.fadm_host (only a registered Hub name, never the parent anexomail.com, never the founder name); the default is the SERVED name.
--   4) desk.fadm_key_transfer: the ONE-TIME transfer grant: made on the OLD name with an open Security Vault and a burned hardware touch; 244 random bits, only the SHA-256 kept; at most 10 minutes; single use;
--      bound to the account, the from and the to name; one open grant per account; cancel at once (fadm_key_transfer_cancel).
--   5) desk.fadm_key_transfer_event: the append-only, SHA-256 hash-chained life of every grant (issued, used, cancelled, expired_seen, refused), RFC 9162 Merkle root and inclusion proof doors.
--   6) A TABLE LAW on desk.fadm_passkey (trigger): the FIRST key of an account on a NEW name, while the account has live keys on another name, can only be written inside the transfer door, by a grant that the door
--      closed as used for exactly that credential in the same transaction. No password session, no app role and no other door can bind it.
--   7) Notification (NIST 4.1.2.1): every issue, use and cancel raises a high alert on the Hub alert board and a high ledger line (never the secret, never a key).
-- SCHEMA-FIRST: (his law, SQL-SCHEMA-FIRST-LAW-20NOV.md: the older SQL is read FIRST and the new SQL is built ON TOP of it) read before writing: AD01 (fadm_owner, fadm_passkey with rp_id CHECK = admindesk, fadm_session
--   token_hash), AD02 (fadm_passkey adds label, slot, revoked_at, aaguid; fadm_passkey_guard staff rules; fadm_staff_register_passkey passes p_rp; fadm_audit; fadm_ledger_kind severity info / notice / high),
--   AD03 (fadm_alert_raise, source list security / access / service / mail / case / plan / system, severity notice / high), AD50 (passkey_take_challenge purpose register, passkey_register inserts WITHOUT rp_id so the
--   default decides, passkey_take_touch 55 s once), AD52 (fadm_vault_gate = owner + live session + open vault + DBSC rule), AD53/AD54 (append-only trigger, deny-all policy, Merkle functions), AD60 (fadm_level_can,
--   right key.ceremony = chairman only).
-- ADVANCE-RESEARCH: [BL-R3A0-MIGRATE MIG-4] NIST SP 800-63B-4 sec. 4.1.2.1 (binding an additional authenticator needs authentication at the highest AAL already on the account + a notification on an independent channel),
--   sec. 4.1.2.2 (binding code from an approved random generator, at least 112 bits when no identifier is typed, valid at most 10 minutes, single use, never sent over email, clear way to invalidate a misbinding),
--   sec. 4.1 (record every bound authenticator and the time of every lifecycle event, SHOULD record the source); W3C WebAuthn Level 3 (a passkey is bound to its RP ID; rpIdHash + origin checked by the Rust door);
--   web.dev Related Origin Requests (keeps the OLD RP ID alive forever, Firefox has no support) = NOT used; RFC 9162 (Merkle tree, inclusion proof).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD61-check.sql
-- WHAT IT NEVER DOES: never deletes or edits a passkey (old keys stay as history, revoke stays the AD02 way), never stores the transfer secret, never lets the app role write a table, never touches the founder or awam side.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). The Desk app role gets the doors only (observe, served, as_of, the _touch issue door, enrol, cancel, status, verify, root, proof). PUBLIC, anon, authenticated: nothing.
-- RULE 52 COMBO: S=yes M=N/A L=yes (every door answer leaves the Hub inside the envelope signed by Ed25519 AND ML-DSA-65 and checked by the browser kernel; every change is a hash-chained line; the log never holds a secret).
-- CLOSED OUTCOME WORDS: ok, no_change, bad_input, not_chairman, vault_closed, no_fresh_touch, unknown_host, same_host, already_open, rate_limited, wrong_host, no_grant, expired, bad_challenge, duplicate, too_many, nothing_open.
DO $pf$ BEGIN
  IF to_regclass('desk.fadm_owner') IS NULL OR to_regclass('desk.fadm_passkey') IS NULL OR to_regclass('desk.fadm_session') IS NULL OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL
     OR to_regprocedure('desk.fadm_alert_raise(text,text,text,uuid,jsonb,text)') IS NULL OR to_regprocedure('desk.passkey_take_challenge(uuid,text,text)') IS NULL OR to_regprocedure('desk.passkey_take_touch(uuid,bigint)') IS NULL
     OR to_regprocedure('desk.fadm_vault_gate(uuid,bytea)') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL OR to_regprocedure('desk.bridge_mth(bytea[])') IS NULL
     OR to_regprocedure('desk.bridge_path(integer,bytea[])') IS NULL OR to_regprocedure('desk.bridge_inclusion_verify(bytea,bigint,bigint,jsonb,bytea)') IS NULL OR to_regprocedure('desk.fadm_level_can(uuid,text)') IS NULL THEN
    RAISE EXCEPTION 'AD61 needs AD01, AD02, AD03, AD50, AD52, AD53, AD54 and AD60 first' USING ERRCODE = 'P0C10';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('host.served',          'high',   'BL-R3A0-MIGRATE AD61: the Hub started under another served name or legacy name (names only)'),
  ('key_transfer.issued',  'high',   'BL-R3A0-MIGRATE AD61: the Chairman made a one-time key transfer grant to another Hub name (grant number, names, expiry; never the secret)'),
  ('key_transfer.used',    'high',   'BL-R3A0-MIGRATE AD61: a key was bound on the new Hub name through a transfer grant (grant number, credential id hash)'),
  ('key_transfer.cancelled','high',  'BL-R3A0-MIGRATE AD61: an open key transfer grant was cancelled'),
  ('key_transfer.refused', 'notice', 'BL-R3A0-MIGRATE AD61: a key transfer door refused (closed word only)')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE NAMES -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_host (
  name       text PRIMARY KEY CHECK (name ~ '^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.anexomail\.com$' AND name <> 'founderworkspace.anexomail.com'),   -- one label under anexomail.com, never the parent, never the founder host
  since      text NOT NULL CHECK (since ~ '^AD[0-9]{2,3}$'),
  note       text NOT NULL CHECK (length(note) BETWEEN 3 AND 120),
  row_sha256 bytea NOT NULL CHECK (octet_length(row_sha256) = 32),
  at         timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE OR REPLACE FUNCTION desk.fadm_host_digest() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
BEGIN   -- domain-separated, length-prefixed content digest
  NEW.row_sha256 := sha256(convert_to('desk.host.v1|' || length(NEW.name) || ':' || NEW.name || '|' || NEW.since || '|' || length(NEW.note) || ':' || NEW.note, 'UTF8'));
  RETURN NEW;
END $f$;

-- 2) WHICH NAME IS SERVED (append-only, hash-chained, as-of) -------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_host_state (
  seq        bigint PRIMARY KEY CHECK (seq >= 1),
  served     text NOT NULL REFERENCES desk.fadm_host (name),
  legacy     text REFERENCES desk.fadm_host (name),
  source     text NOT NULL CHECK (source IN ('installer', 'server_start')),
  at         timestamptz NOT NULL DEFAULT clock_timestamp(),
  prev_hash  bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  hash       bytea NOT NULL UNIQUE CHECK (octet_length(hash) = 32),
  CHECK (legacy IS NULL OR legacy <> served)
);
CREATE OR REPLACE FUNCTION desk.fadm_host_state_hash(p_prev bytea, p_seq bigint, p_served text, p_legacy text, p_source text, p_at timestamptz) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || convert_to('desk.host_state.v1|' || p_seq::text || '|' || length(p_served) || ':' || p_served || '|' || coalesce(length(p_legacy) || ':' || p_legacy, '-') || '|' || p_source || '|'
                                     || (extract(epoch FROM p_at) * 1000000)::bigint::text, 'UTF8'));
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_host_state_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE p bytea; n bigint;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_host_state'));          -- one writer at a time: the chain never forks
  SELECT seq, hash INTO n, p FROM desk.fadm_host_state ORDER BY seq DESC LIMIT 1;
  NEW.seq := coalesce(n, 0) + 1; NEW.prev_hash := coalesce(p, sha256(convert_to('desk.host_state.genesis.v1', 'UTF8'))); NEW.at := clock_timestamp();
  NEW.hash := desk.fadm_host_state_hash(NEW.prev_hash, NEW.seq, NEW.served, NEW.legacy, NEW.source, NEW.at);
  RETURN NEW;
END $f$;

-- 3) THE TRANSFER GRANT (immutable except ONE close) ------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_key_transfer (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_id      uuid  NOT NULL REFERENCES desk.fadm_owner (id),
  from_host     text  NOT NULL REFERENCES desk.fadm_host (name),
  to_host       text  NOT NULL REFERENCES desk.fadm_host (name),
  secret_sha256 bytea NOT NULL UNIQUE CHECK (octet_length(secret_sha256) = 32),          -- the secret itself is never stored
  touch_id      bigint NOT NULL UNIQUE REFERENCES desk.fadm_passkey_touch (id),         -- the burned hardware touch that authorised it (one touch, one grant)
  issue_session bytea NOT NULL CHECK (octet_length(issue_session) = 32),                -- the session token hash it was made in (NIST 4.1: the source of the binding)
  issued_at     timestamptz NOT NULL DEFAULT clock_timestamp(),
  expires_at    timestamptz NOT NULL,
  closed_at     timestamptz,
  closed_how    text CHECK (closed_how IS NULL OR closed_how IN ('used', 'cancelled')),
  used_cred_sha256 bytea CHECK (used_cred_sha256 IS NULL OR octet_length(used_cred_sha256) = 32),
  used_session  bytea CHECK (used_session IS NULL OR octet_length(used_session) = 32),
  CHECK (from_host <> to_host),
  CHECK (expires_at > issued_at AND expires_at <= issued_at + interval '10 minutes'),   -- NIST SP 800-63B-4 4.1.2.2: at most 10 minutes
  CHECK ((closed_at IS NULL) = (closed_how IS NULL)),
  CHECK ((closed_how = 'used') = (used_cred_sha256 IS NOT NULL AND used_session IS NOT NULL))
);
CREATE UNIQUE INDEX IF NOT EXISTS fadm_key_transfer_one_open ON desk.fadm_key_transfer (owner_id) WHERE closed_at IS NULL;   -- one open grant per account (expired grants are closed by the next issue)
CREATE OR REPLACE FUNCTION desk.fadm_key_transfer_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN   -- a grant is closed once (used or cancelled); nothing else about it ever changes; never deleted
  IF TG_OP <> 'UPDATE' OR OLD.closed_at IS NOT NULL OR NEW.closed_at IS NULL
     OR to_jsonb(NEW) - ARRAY['closed_at', 'closed_how', 'used_cred_sha256', 'used_session'] IS DISTINCT FROM to_jsonb(OLD) - ARRAY['closed_at', 'closed_how', 'used_cred_sha256', 'used_session'] THEN
    RAISE EXCEPTION 'a key transfer grant can only be closed, once' USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $f$;

-- 4) THE LIFE OF EVERY GRANT (append-only, hash-chained) ---------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_key_transfer_event (
  seq        bigint PRIMARY KEY CHECK (seq >= 1),
  transfer   bigint REFERENCES desk.fadm_key_transfer (id),
  owner_id   uuid NOT NULL REFERENCES desk.fadm_owner (id),
  event      text NOT NULL CHECK (event IN ('issued', 'used', 'cancelled', 'expired_seen', 'refused')),
  word       text NOT NULL CHECK (word ~ '^[a-z_]{2,20}$'),
  at         timestamptz NOT NULL DEFAULT clock_timestamp(),
  prev_hash  bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  hash       bytea NOT NULL UNIQUE CHECK (octet_length(hash) = 32)
);
CREATE INDEX IF NOT EXISTS fadm_key_transfer_event_owner ON desk.fadm_key_transfer_event (owner_id, at);
CREATE OR REPLACE FUNCTION desk.fadm_key_transfer_event_hash(p_prev bytea, p_seq bigint, p_transfer bigint, p_owner uuid, p_event text, p_word text, p_at timestamptz) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || convert_to('desk.key_transfer_event.v1|' || p_seq::text || '|' || coalesce(p_transfer::text, '-') || '|' || p_owner::text || '|' || p_event || '|' || p_word || '|'
                                     || (extract(epoch FROM p_at) * 1000000)::bigint::text, 'UTF8'));
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_key_transfer_event_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE p bytea; n bigint;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_key_transfer_event'));
  SELECT seq, hash INTO n, p FROM desk.fadm_key_transfer_event ORDER BY seq DESC LIMIT 1;
  NEW.seq := coalesce(n, 0) + 1; NEW.prev_hash := coalesce(p, sha256(convert_to('desk.key_transfer_event.genesis.v1', 'UTF8'))); NEW.at := clock_timestamp();
  NEW.hash := desk.fadm_key_transfer_event_hash(NEW.prev_hash, NEW.seq, NEW.transfer, NEW.owner_id, NEW.event, NEW.word, NEW.at);
  RETURN NEW;
END $f$;

DO $tg$
DECLARE t text;
BEGIN
  DROP TRIGGER IF EXISTS host_dg ON desk.fadm_host;                     CREATE TRIGGER host_dg BEFORE INSERT ON desk.fadm_host FOR EACH ROW EXECUTE FUNCTION desk.fadm_host_digest();
  DROP TRIGGER IF EXISTS host_state_ch ON desk.fadm_host_state;         CREATE TRIGGER host_state_ch BEFORE INSERT ON desk.fadm_host_state FOR EACH ROW EXECUTE FUNCTION desk.fadm_host_state_chain();
  DROP TRIGGER IF EXISTS key_transfer_ev_ch ON desk.fadm_key_transfer_event; CREATE TRIGGER key_transfer_ev_ch BEFORE INSERT ON desk.fadm_key_transfer_event FOR EACH ROW EXECUTE FUNCTION desk.fadm_key_transfer_event_chain();
  FOREACH t IN ARRAY ARRAY['fadm_host', 'fadm_host_state', 'fadm_key_transfer_event'] LOOP   -- APPEND-ONLY: no edit, no delete, no truncate
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON desk.%I', t || '_ro', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON desk.%I FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only()', t || '_ro', t);
  END LOOP;
  DROP TRIGGER IF EXISTS fadm_key_transfer_once ON desk.fadm_key_transfer;
  CREATE TRIGGER fadm_key_transfer_once BEFORE UPDATE OR DELETE ON desk.fadm_key_transfer FOR EACH ROW EXECUTE FUNCTION desk.fadm_key_transfer_guard();
  FOREACH t IN ARRAY ARRAY['fadm_host', 'fadm_host_state', 'fadm_key_transfer', 'fadm_key_transfer_event'] LOOP   -- forced RLS, deny-all, nobody but the installer reads the tables
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON desk.%I', t || '_tr', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE TRUNCATE ON desk.%I FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only()', t || '_tr', t);
    EXECUTE format('ALTER TABLE desk.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE desk.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('REVOKE ALL ON desk.%I FROM PUBLIC', t);
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = t AND policyname = 'p_bridge_none') THEN
      EXECUTE format('CREATE POLICY p_bridge_none ON desk.%I FOR ALL USING (false) WITH CHECK (false)', t);
    END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN EXECUTE format('REVOKE ALL ON desk.%I FROM anon', t); END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN EXECUTE format('REVOKE ALL ON desk.%I FROM authenticated', t); END IF;
  END LOOP;
END $tg$;

INSERT INTO desk.fadm_host (name, since, note, row_sha256) VALUES
  ('admindesk.anexomail.com',       'AD01', 'the first Hub name; after the move it answers only a 308 to the served name', '\x00'),
  ('commandcenteros.anexomail.com', 'AD61', 'the Hub name by his word of 5 Dec 2026, full and final',                       '\x00')
ON CONFLICT (name) DO NOTHING;

-- 5) THE SERVED NAME, AS-OF AND OBSERVE --------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_host_served() RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT coalesce((SELECT served FROM desk.fadm_host_state ORDER BY seq DESC LIMIT 1), 'admindesk.anexomail.com');   -- no row yet = today's name, exactly as before AD61
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_host_as_of(p_at timestamptz DEFAULT NULL) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT coalesce((SELECT jsonb_build_object('served', served, 'legacy', legacy, 'since', at, 'seq', seq) FROM desk.fadm_host_state WHERE at <= coalesce(p_at, clock_timestamp()) ORDER BY seq DESC LIMIT 1),
                  jsonb_build_object('served', 'admindesk.anexomail.com', 'legacy', NULL, 'since', NULL, 'seq', 0));
$f$;
-- the Hub calls this once at start with its own checked setting (hostcfg.rs); a row is written only when the served or legacy name changed
CREATE OR REPLACE FUNCTION desk.fadm_host_observe(p_served text, p_legacy text, p_source text DEFAULT 'server_start') RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE cur desk.fadm_host_state;
BEGIN
  IF p_served IS NULL OR p_source NOT IN ('installer', 'server_start') OR p_served = p_legacy
     OR NOT EXISTS (SELECT 1 FROM desk.fadm_host WHERE name = p_served) OR (p_legacy IS NOT NULL AND NOT EXISTS (SELECT 1 FROM desk.fadm_host WHERE name = p_legacy)) THEN RETURN 'bad_input'; END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_host_state'));
  SELECT * INTO cur FROM desk.fadm_host_state ORDER BY seq DESC LIMIT 1;
  IF cur.seq IS NOT NULL AND cur.served = p_served AND cur.legacy IS NOT DISTINCT FROM p_legacy THEN RETURN 'no_change'; END IF;
  IF cur.seq IS NULL AND p_served = 'admindesk.anexomail.com' AND p_legacy IS NULL THEN RETURN 'no_change'; END IF;   -- the first start under today's name changes nothing and writes nothing
  INSERT INTO desk.fadm_host_state (served, legacy, source, prev_hash, hash) VALUES (p_served, p_legacy, p_source, '\x00', '\x00');
  PERFORM desk.fadm_audit(NULL, 'host.served', jsonb_build_object('served', p_served, 'legacy', p_legacy, 'source', p_source));
  PERFORM desk.fadm_alert_raise('security', 'high', 'host.served', NULL, jsonb_build_object('served', p_served, 'legacy', p_legacy), 'host.served:' || p_served || ':' || coalesce(p_legacy, '-'));
  RETURN 'ok';
END $f$;
COMMENT ON FUNCTION desk.fadm_host_observe(text, text, text) IS 'AD61: records, append-only and hash-chained, the name the Hub serves and the old name that only redirects; writes only on a change.';

-- 6) THE PASSKEY NAME: the AD01 one-name CHECK becomes a foreign key to the registry; the default is the served name ---------------------------------------------------------------------------------------
DO $rp$
DECLARE c text;
BEGIN
  FOR c IN SELECT conname FROM pg_constraint WHERE conrelid = 'desk.fadm_passkey'::regclass AND contype = 'c' AND pg_get_constraintdef(oid) LIKE '%rp_id%admindesk.anexomail.com%' LOOP
    EXECUTE format('ALTER TABLE desk.fadm_passkey DROP CONSTRAINT %I', c);
  END LOOP;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_passkey'::regclass AND conname = 'fadm_passkey_rp_host_fk') THEN
    ALTER TABLE desk.fadm_passkey ADD CONSTRAINT fadm_passkey_rp_host_fk FOREIGN KEY (rp_id) REFERENCES desk.fadm_host (name);
  END IF;
END $rp$;
ALTER TABLE desk.fadm_passkey ALTER COLUMN rp_id SET DEFAULT desk.fadm_host_served();

-- 7) THE TABLE LAW: the first key on a new name only through a used transfer grant (NIST SP 800-63B-4 4.1.2.1) -------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_passkey_host_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN
  IF NEW.revoked_at IS NULL
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_passkey p WHERE p.owner_id = NEW.owner_id AND p.rp_id = NEW.rp_id AND p.revoked_at IS NULL)
     AND EXISTS (SELECT 1 FROM desk.fadm_passkey p WHERE p.owner_id = NEW.owner_id AND p.rp_id <> NEW.rp_id AND p.revoked_at IS NULL)
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_transfer g WHERE g.owner_id = NEW.owner_id AND g.to_host = NEW.rp_id AND g.closed_how = 'used'
                     AND g.used_cred_sha256 = sha256(NEW.cred_id) AND g.closed_at = now()) THEN   -- now() = this transaction: only the transfer door closes a grant and writes the key in ONE transaction
    RAISE EXCEPTION 'the first key on a new Hub name needs a key transfer made on the old name' USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_passkey_host_guard ON desk.fadm_passkey;
CREATE TRIGGER fadm_passkey_host_guard BEFORE INSERT ON desk.fadm_passkey FOR EACH ROW EXECUTE FUNCTION desk.fadm_passkey_host_guard();

-- internal: one event line
CREATE OR REPLACE FUNCTION desk.fadm_key_transfer_log(p_transfer bigint, p_owner uuid, p_event text, p_word text) RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  INSERT INTO desk.fadm_key_transfer_event (transfer, owner_id, event, word, prev_hash, hash) VALUES (p_transfer, p_owner, p_event, p_word, '\x00', '\x00');
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_key_transfer_refuse(p_owner uuid, p_transfer bigint, p_word text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN
  IF p_owner IS NOT NULL AND EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner) THEN
    PERFORM desk.fadm_key_transfer_log(p_transfer, p_owner, 'refused', p_word);
    PERFORM desk.fadm_audit(p_owner, 'key_transfer.refused', jsonb_build_object('why', p_word));
  END IF;
  RETURN jsonb_build_object('why', p_word);
END $f$;

-- 8) ISSUE: raw door (installer and the _touch door only) + the app door that needs an open Vault and burns ONE hardware touch -------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_key_transfer_issue(p_owner uuid, p_touch bigint, p_th bytea, p_to text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE frm text := desk.fadm_host_served(); sec text; gid bigint; ex timestamptz; old record;
BEGIN
  IF p_owner IS NULL OR p_touch IS NULL OR p_th IS NULL OR octet_length(p_th) <> 32 OR p_to IS NULL THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT desk.fadm_level_can(p_owner, 'key.ceremony') THEN RETURN desk.fadm_key_transfer_refuse(p_owner, NULL, 'not_chairman'); END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_host WHERE name = p_to) THEN RETURN desk.fadm_key_transfer_refuse(p_owner, NULL, 'unknown_host'); END IF;
  IF p_to = frm THEN RETURN desk.fadm_key_transfer_refuse(p_owner, NULL, 'same_host'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_key_transfer'));
  IF (SELECT count(*) FROM desk.fadm_key_transfer WHERE owner_id = p_owner AND issued_at > clock_timestamp() - interval '1 hour') >= 5 THEN RETURN desk.fadm_key_transfer_refuse(p_owner, NULL, 'rate_limited'); END IF;
  -- an expired open grant is closed first (seen expired); a live one blocks a second
  FOR old IN SELECT id FROM desk.fadm_key_transfer WHERE owner_id = p_owner AND closed_at IS NULL AND expires_at <= clock_timestamp() FOR UPDATE LOOP
    UPDATE desk.fadm_key_transfer SET closed_at = clock_timestamp(), closed_how = 'cancelled' WHERE id = old.id;
    PERFORM desk.fadm_key_transfer_log(old.id, p_owner, 'expired_seen', 'expired');
  END LOOP;
  IF EXISTS (SELECT 1 FROM desk.fadm_key_transfer WHERE owner_id = p_owner AND closed_at IS NULL) THEN RETURN desk.fadm_key_transfer_refuse(p_owner, NULL, 'already_open'); END IF;
  IF NOT desk.passkey_take_touch(p_owner, p_touch) THEN RETURN desk.fadm_key_transfer_refuse(p_owner, NULL, 'no_fresh_touch'); END IF;
  sec := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');   -- 64 hex = two random UUIDs = 244 random bits (NIST: at least 112)
  ex := clock_timestamp() + interval '10 minutes' - interval '1 second';
  INSERT INTO desk.fadm_key_transfer (owner_id, from_host, to_host, secret_sha256, touch_id, issue_session, expires_at)
    VALUES (p_owner, frm, p_to, sha256(decode(sec, 'hex')), p_touch, p_th, ex) RETURNING id INTO gid;
  PERFORM desk.fadm_key_transfer_log(gid, p_owner, 'issued', 'ok');
  PERFORM desk.fadm_audit(p_owner, 'key_transfer.issued', jsonb_build_object('grant', gid, 'from', frm, 'to', p_to, 'expires_at', ex));
  PERFORM desk.fadm_alert_raise('security', 'high', 'key_transfer.issued', p_owner, jsonb_build_object('grant', gid, 'to', p_to), 'key_transfer:' || gid);
  RETURN jsonb_build_object('why', 'ok', 'grant', gid, 'secret', sec, 'to', p_to, 'expires_at', ex);
END $f$;
COMMENT ON FUNCTION desk.fadm_key_transfer_issue(uuid, bigint, bytea, text) IS 'AD61 RAW: makes a one-time key transfer grant (244 bits, SHA-256 kept, 10 minutes, single use); burns the given touch. Installer only; the app uses the _touch door.';
CREATE OR REPLACE FUNCTION desk.fadm_key_transfer_issue_touch(p_owner uuid, p_touch bigint, p_th bytea, p_to text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
BEGIN
  IF p_owner IS NULL OR p_th IS NULL THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT desk.fadm_vault_gate(p_owner, p_th) THEN RETURN desk.fadm_key_transfer_refuse(p_owner, NULL, 'vault_closed'); END IF;   -- the Security Vault of THIS session must be open
  RETURN desk.fadm_key_transfer_issue(p_owner, p_touch, p_th, p_to);
END $f$;

-- 9) ENROL on the new name: consumes the grant and the register challenge, closes the grant as used for THIS credential, writes the key (the table law checks the closed grant) --------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_key_transfer_enrol(p_owner uuid, p_secret text, p_th bytea, p_cred bytea, p_pub bytea, p_prf boolean, p_label text, p_challenge text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE g desk.fadm_key_transfer; srv text := desk.fadm_host_served(); fails int;
BEGIN
  IF p_owner IS NULL OR p_secret IS NULL OR p_secret !~ '^[0-9a-f]{64}$' OR p_th IS NULL OR octet_length(p_th) <> 32 OR p_cred IS NULL OR octet_length(p_cred) NOT BETWEEN 16 AND 1024
     OR p_pub IS NULL OR octet_length(p_pub) <> 65 OR get_byte(p_pub, 0) <> 4 OR p_prf IS NULL OR p_label IS NULL OR length(p_label) NOT BETWEEN 1 AND 60 OR p_label ~ '[[:cntrl:]]' THEN
    RETURN jsonb_build_object('why', 'bad_input');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner AND role = 'owner' AND active) THEN RETURN jsonb_build_object('why', 'not_chairman'); END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_session WHERE owner_id = p_owner AND token_hash = p_th AND revoked_at IS NULL AND expires_at > now()) THEN RETURN desk.fadm_key_transfer_refuse(p_owner, NULL, 'bad_input'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_key_transfer'));
  -- brute-force stop: five wrong secrets inside ten minutes cancel every open grant of the account (the secret has 244 bits; this is depth, not the defence)
  fails := (SELECT count(*) FROM desk.fadm_key_transfer_event WHERE owner_id = p_owner AND event = 'refused' AND word = 'no_grant' AND at > clock_timestamp() - interval '10 minutes');
  SELECT * INTO g FROM desk.fadm_key_transfer WHERE secret_sha256 = sha256(decode(p_secret, 'hex')) FOR UPDATE;
  IF g.id IS NULL OR g.owner_id <> p_owner THEN
    IF fails + 1 >= 5 THEN
      UPDATE desk.fadm_key_transfer SET closed_at = clock_timestamp(), closed_how = 'cancelled' WHERE owner_id = p_owner AND closed_at IS NULL;
      PERFORM desk.fadm_alert_raise('security', 'high', 'key_transfer.cancelled', p_owner, jsonb_build_object('why', 'too_many_wrong_secrets'), 'key_transfer_brute:' || p_owner::text);
    END IF;
    RETURN desk.fadm_key_transfer_refuse(p_owner, NULL, 'no_grant');
  END IF;
  IF g.closed_at IS NOT NULL THEN RETURN desk.fadm_key_transfer_refuse(p_owner, g.id, 'no_grant'); END IF;
  IF g.expires_at <= clock_timestamp() THEN RETURN desk.fadm_key_transfer_refuse(p_owner, g.id, 'expired'); END IF;
  IF g.to_host <> srv THEN RETURN desk.fadm_key_transfer_refuse(p_owner, g.id, 'wrong_host'); END IF;   -- the grant opens only on the name it was made for, after the Hub serves that name
  IF NOT desk.passkey_take_challenge(p_owner, 'register', p_challenge) THEN RETURN desk.fadm_key_transfer_refuse(p_owner, g.id, 'bad_challenge'); END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_passkey WHERE cred_id = p_cred) THEN RETURN desk.fadm_key_transfer_refuse(p_owner, g.id, 'duplicate'); END IF;
  IF (SELECT count(*) FROM desk.fadm_passkey WHERE owner_id = p_owner AND revoked_at IS NULL) >= 16 THEN RETURN desk.fadm_key_transfer_refuse(p_owner, g.id, 'too_many'); END IF;
  UPDATE desk.fadm_key_transfer SET closed_at = now(), closed_how = 'used', used_cred_sha256 = sha256(p_cred), used_session = p_th WHERE id = g.id;
  INSERT INTO desk.fadm_passkey (owner_id, cred_id, public_key, sign_count, prf_enabled, label, rp_id) VALUES (p_owner, p_cred, p_pub, 0, p_prf, p_label, g.to_host);
  PERFORM desk.fadm_key_transfer_log(g.id, p_owner, 'used', 'ok');
  PERFORM desk.fadm_audit(p_owner, 'key_transfer.used', jsonb_build_object('grant', g.id, 'to', g.to_host, 'cred_sha256', encode(sha256(p_cred), 'hex')));
  PERFORM desk.fadm_audit(p_owner, 'passkey.registered', jsonb_build_object('cred_sha256', encode(sha256(p_cred), 'hex'), 'prf', p_prf, 'via', 'key_transfer'));
  PERFORM desk.fadm_alert_raise('security', 'high', 'key_transfer.used', p_owner, jsonb_build_object('grant', g.id, 'to', g.to_host), 'key_transfer_used:' || g.id);
  RETURN jsonb_build_object('why', 'ok', 'grant', g.id, 'host', g.to_host);
END $f$;
COMMENT ON FUNCTION desk.fadm_key_transfer_enrol(uuid, text, bytea, bytea, bytea, boolean, text, text) IS 'AD61: binds the first key on the new Hub name with a one-time grant; the Rust door has ALREADY checked the WebAuthn create ceremony (rpIdHash + origin of the NEW name).';

-- 10) CANCEL, STATUS, VERIFY, ROOT, PROOF ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_key_transfer_cancel(p_owner uuid, p_th bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE gid bigint;
BEGIN
  IF p_owner IS NULL OR p_th IS NULL OR NOT EXISTS (SELECT 1 FROM desk.fadm_session WHERE owner_id = p_owner AND token_hash = p_th AND revoked_at IS NULL AND expires_at > now()) THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT desk.fadm_level_can(p_owner, 'key.ceremony') THEN RETURN desk.fadm_key_transfer_refuse(p_owner, NULL, 'not_chairman'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_key_transfer'));
  UPDATE desk.fadm_key_transfer SET closed_at = clock_timestamp(), closed_how = 'cancelled' WHERE owner_id = p_owner AND closed_at IS NULL RETURNING id INTO gid;   -- a cancel needs no touch: stopping is always allowed
  IF gid IS NULL THEN RETURN jsonb_build_object('why', 'nothing_open'); END IF;
  PERFORM desk.fadm_key_transfer_log(gid, p_owner, 'cancelled', 'ok');
  PERFORM desk.fadm_audit(p_owner, 'key_transfer.cancelled', jsonb_build_object('grant', gid));
  PERFORM desk.fadm_alert_raise('security', 'high', 'key_transfer.cancelled', p_owner, jsonb_build_object('grant', gid), 'key_transfer_cancel:' || gid);
  RETURN jsonb_build_object('why', 'ok', 'grant', gid);
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_key_transfer_status(p_owner uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
DECLARE g desk.fadm_key_transfer; srv text := desk.fadm_host_served();
BEGIN
  IF NOT desk.fadm_level_can(p_owner, 'key.ceremony') THEN RETURN jsonb_build_object('why', 'not_chairman'); END IF;
  SELECT * INTO g FROM desk.fadm_key_transfer WHERE owner_id = p_owner AND closed_at IS NULL AND expires_at > clock_timestamp() ORDER BY id DESC LIMIT 1;
  RETURN jsonb_build_object('why', 'ok', 'served', srv, 'open', g.id IS NOT NULL, 'grant', g.id, 'to', g.to_host, 'expires_at', g.expires_at,
    'keys_here', (SELECT count(*) FROM desk.fadm_passkey WHERE owner_id = p_owner AND rp_id = srv AND revoked_at IS NULL),
    'keys_elsewhere', (SELECT count(*) FROM desk.fadm_passkey WHERE owner_id = p_owner AND rp_id <> srv AND revoked_at IS NULL));
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_key_transfer_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE r record; p bytea; okk boolean := true;
BEGIN
  IF EXISTS (SELECT 1 FROM desk.fadm_host WHERE row_sha256 <> sha256(convert_to('desk.host.v1|' || length(name) || ':' || name || '|' || since || '|' || length(note) || ':' || note, 'UTF8'))) THEN RETURN false; END IF;
  p := sha256(convert_to('desk.host_state.genesis.v1', 'UTF8'));
  FOR r IN SELECT * FROM desk.fadm_host_state ORDER BY seq LOOP
    IF r.prev_hash <> p OR r.hash <> desk.fadm_host_state_hash(r.prev_hash, r.seq, r.served, r.legacy, r.source, r.at) THEN RETURN false; END IF; p := r.hash;
  END LOOP;
  p := sha256(convert_to('desk.key_transfer_event.genesis.v1', 'UTF8'));
  FOR r IN SELECT * FROM desk.fadm_key_transfer_event ORDER BY seq LOOP
    IF r.prev_hash <> p OR r.hash <> desk.fadm_key_transfer_event_hash(r.prev_hash, r.seq, r.transfer, r.owner_id, r.event, r.word, r.at) THEN RETURN false; END IF; p := r.hash;
  END LOOP;
  -- every used grant points at a key that exists on the grant's target name
  IF EXISTS (SELECT 1 FROM desk.fadm_key_transfer g WHERE g.closed_how = 'used' AND NOT EXISTS (SELECT 1 FROM desk.fadm_passkey k WHERE k.owner_id = g.owner_id AND sha256(k.cred_id) = g.used_cred_sha256 AND k.rp_id = g.to_host)) THEN RETURN false; END IF;
  RETURN okk;
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_key_transfer_root(p_owner uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE a bytea[];
BEGIN
  IF NOT desk.fadm_level_can(p_owner, 'key.ceremony') THEN RETURN jsonb_build_object('why', 'not_chairman'); END IF;
  SELECT coalesce(array_agg(hash ORDER BY seq), ARRAY[]::bytea[]) INTO a FROM desk.fadm_key_transfer_event;
  RETURN jsonb_build_object('why', 'ok', 'size', coalesce(array_length(a, 1), 0), 'root', encode(desk.bridge_mth(a), 'hex'), 'verified', desk.fadm_key_transfer_verify());
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_key_transfer_proof(p_owner uuid, p_seq bigint) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE a bytea[]; n integer; root bytea; pf jsonb; leaf bytea;
BEGIN
  IF NOT desk.fadm_level_can(p_owner, 'key.ceremony') THEN RETURN jsonb_build_object('why', 'not_chairman'); END IF;
  SELECT coalesce(array_agg(hash ORDER BY seq), ARRAY[]::bytea[]) INTO a FROM desk.fadm_key_transfer_event;
  n := coalesce(array_length(a, 1), 0);
  IF p_seq IS NULL OR p_seq < 1 OR p_seq > n THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  root := desk.bridge_mth(a); leaf := a[p_seq];
  SELECT coalesce(jsonb_agg(encode(x, 'hex') ORDER BY ord), '[]'::jsonb) INTO pf FROM unnest(desk.bridge_path((p_seq - 1)::integer, a)) WITH ORDINALITY AS u(x, ord);
  IF NOT desk.bridge_inclusion_verify(leaf, p_seq - 1, n, pf, root) THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;   -- the door proves its own answer before it leaves
  RETURN jsonb_build_object('why', 'ok', 'event', p_seq, 'size', n, 'leaf', encode(leaf, 'hex'), 'path', pf, 'root', encode(root, 'hex'));
END $f$;

REVOKE ALL ON FUNCTION desk.fadm_host_digest(), desk.fadm_host_state_hash(bytea,bigint,text,text,text,timestamptz), desk.fadm_host_state_chain(), desk.fadm_host_served(), desk.fadm_host_as_of(timestamptz),
  desk.fadm_host_observe(text,text,text), desk.fadm_passkey_host_guard(), desk.fadm_key_transfer_guard(), desk.fadm_key_transfer_event_hash(bytea,bigint,bigint,uuid,text,text,timestamptz),
  desk.fadm_key_transfer_event_chain(), desk.fadm_key_transfer_log(bigint,uuid,text,text), desk.fadm_key_transfer_refuse(uuid,bigint,text), desk.fadm_key_transfer_issue(uuid,bigint,bytea,text),
  desk.fadm_key_transfer_issue_touch(uuid,bigint,bytea,text), desk.fadm_key_transfer_enrol(uuid,text,bytea,bytea,bytea,boolean,text,text), desk.fadm_key_transfer_cancel(uuid,bytea),
  desk.fadm_key_transfer_status(uuid), desk.fadm_key_transfer_verify(), desk.fadm_key_transfer_root(uuid), desk.fadm_key_transfer_proof(uuid,bigint) FROM PUBLIC;
DO $g$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
    GRANT EXECUTE ON FUNCTION desk.fadm_host_served(), desk.fadm_host_as_of(timestamptz), desk.fadm_host_observe(text,text,text), desk.fadm_key_transfer_issue_touch(uuid,bigint,bytea,text),
      desk.fadm_key_transfer_enrol(uuid,text,bytea,bytea,bytea,boolean,text,text), desk.fadm_key_transfer_cancel(uuid,bytea), desk.fadm_key_transfer_status(uuid), desk.fadm_key_transfer_verify(),
      desk.fadm_key_transfer_root(uuid), desk.fadm_key_transfer_proof(uuid,bigint) TO desk_app;
    REVOKE ALL ON FUNCTION desk.fadm_key_transfer_issue(uuid,bigint,bytea,text) FROM desk_app;   -- the raw door stays with the installer: the app makes a grant only with an open Vault and a burned touch
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN REVOKE ALL ON FUNCTION desk.fadm_key_transfer_issue_touch(uuid,bigint,bytea,text), desk.fadm_key_transfer_enrol(uuid,text,bytea,bytea,bytea,boolean,text,text), desk.fadm_host_observe(text,text,text) FROM anon; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN REVOKE ALL ON FUNCTION desk.fadm_key_transfer_issue_touch(uuid,bigint,bytea,text), desk.fadm_key_transfer_enrol(uuid,text,bytea,bytea,bytea,boolean,text,text), desk.fadm_host_observe(text,text,text) FROM authenticated; END IF;
END $g$;

-- SELFTEST (rolled back; P0C18 = success) ----------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad61_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD61 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; a1 uuid; a2 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  th bytea := sha256(convert_to('t61-' || sfx, 'UTF8')); th2 bytea := sha256(convert_to('t61b-' || sfx, 'UTF8')); pub bytea := decode('04' || repeat('11', 64), 'hex');
  k1 uuid; t1 bigint; t2 bigint; r jsonb; sec text; ch text; ok boolean; i int; n0 bigint; s0 text := desk.fadm_host_served(); OLDH text := 'admindesk.anexomail.com'; NEWH text := 'commandcenteros.anexomail.com';
BEGIN
  n0 := (SELECT count(*) FROM desk.fadm_key_transfer_event);
  -- the registry and the default
  PERFORM pg_temp.ad61_ok((SELECT count(*) >= 2 FROM desk.fadm_host WHERE name IN (OLDH, NEWH)), 'both Hub names are registered');
  BEGIN INSERT INTO desk.fadm_host (name, since, note, row_sha256) VALUES ('anexomail.com', 'AD61', 'the parent domain', '\x00'); RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0C11'; EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN INSERT INTO desk.fadm_host (name, since, note, row_sha256) VALUES ('founderworkspace.anexomail.com', 'AD61', 'the founder host', '\x00'); RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0C11'; EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN UPDATE desk.fadm_host SET note = 'changed' WHERE name = NEWH; RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0C11'; EXCEPTION WHEN insufficient_privilege OR raise_exception THEN NULL; END;
  -- observe: today's name at first start writes nothing; a switch writes one chained row; the same setting again writes nothing
  IF s0 = OLDH THEN
    PERFORM pg_temp.ad61_ok(desk.fadm_host_observe(OLDH, NULL) = 'no_change', 'starting under today''s name writes nothing');
  END IF;
  PERFORM pg_temp.ad61_ok(desk.fadm_host_observe('evil.example', NULL) = 'bad_input' AND desk.fadm_host_observe(NEWH, NEWH) = 'bad_input', 'an unknown name or a self-redirect is refused');
  -- the account: one live key on the OLD name, a session, an open vault
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o61-' || sfx || '@selftest.invalid', 'AD61 Chairman', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a61-' || sfx || '@selftest.invalid', 'AD61 Executive', 'agent', NULL, true, 'active', true) RETURNING id INTO a1;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('p61-' || sfx || '@selftest.invalid', 'AD61 Second', 'owner', h, 'suspended', false) RETURNING id INTO a2;
  INSERT INTO desk.fadm_session (owner_id, token_hash, expires_at) VALUES (o, th, now() + interval '1 hour');
  INSERT INTO desk.fadm_passkey (owner_id, cred_id, public_key, rp_id) VALUES (o, decode(repeat('c1', 32), 'hex'), pub, OLDH) RETURNING id INTO k1;
  PERFORM pg_temp.ad61_ok((SELECT rp_id FROM desk.fadm_passkey WHERE id = k1) = OLDH, 'a key made on the old name carries the old name');
  BEGIN INSERT INTO desk.fadm_passkey (owner_id, cred_id, public_key, rp_id) VALUES (a2, decode(repeat('c9', 32), 'hex'), pub, 'anexomail.com'); RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0C11'; EXCEPTION WHEN foreign_key_violation THEN NULL; END;   -- an account with no key at all: only the foreign key can refuse
  -- THE TABLE LAW: the first key on the new name cannot be written directly (not by the installer, not by passkey_register)
  BEGIN INSERT INTO desk.fadm_passkey (owner_id, cred_id, public_key, rp_id) VALUES (o, decode(repeat('c2', 32), 'hex'), pub, NEWH); RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0C11'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k1, clock_timestamp() + interval '50 seconds') RETURNING id INTO t1;
  -- issue: refusals first
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_issue_touch(o, t1, th, NEWH) ->> 'why' = 'vault_closed', 'the app door needs an open Security Vault');
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_issue(a1, t1, th, NEWH) ->> 'why' = 'not_chairman', 'an Executive cannot make a grant');
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_issue(o, t1, th, 'nowhere.anexomail.com') ->> 'why' = 'unknown_host', 'an unknown target is refused');
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_issue(o, t1, th, desk.fadm_host_served()) ->> 'why' = 'same_host', 'a grant to the served name itself is refused');
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_issue(o, 999999999, th, NEWH) ->> 'why' = 'no_fresh_touch', 'no fresh touch, no grant');
  INSERT INTO desk.fadm_vault_open (owner_id, session_hash, touch_id, expires_at) VALUES (o, th, t1, clock_timestamp() + interval '4 minutes');
  PERFORM pg_sleep(1.2);   -- a slow install (remote database): the transaction is older than a second here, the grant clock is the wall clock, not the transaction clock
  r := desk.fadm_key_transfer_issue_touch(o, t1, th, NEWH);
  PERFORM pg_temp.ad61_ok(r ->> 'why' = 'ok' AND (r ->> 'secret') ~ '^[0-9a-f]{64}$' AND (r ->> 'expires_at')::timestamptz <= clock_timestamp() + interval '10 minutes', 'with an open vault and a touch the Chairman gets a 64-hex grant for at most 10 minutes');
  sec := r ->> 'secret';
  PERFORM pg_temp.ad61_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_key_transfer WHERE secret_sha256 = convert_to(sec, 'UTF8') OR encode(secret_sha256, 'hex') = sec), 'the secret itself is not stored');
  PERFORM pg_temp.ad61_ok(EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'key_transfer.issued' AND actor = o) AND EXISTS (SELECT 1 FROM desk.fadm_alert WHERE kind = 'key_transfer.issued' AND owner_id = o), 'the issue is in the ledger and on the alert board (notification)');
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_issue(o, t1, th, NEWH) ->> 'why' IN ('already_open', 'no_fresh_touch'), 'the same touch cannot make a second grant');
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k1, clock_timestamp() + interval '50 seconds') RETURNING id INTO t2;
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_issue(o, t2, th, NEWH) ->> 'why' = 'already_open', 'one open grant per account');
  -- enrol BEFORE the Hub serves the new name: wrong_host
  ch := (desk.passkey_challenge(o, 'register') ->> 'challenge');
  IF desk.fadm_host_served() <> NEWH THEN
    PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_enrol(o, sec, th, decode(repeat('c3', 32), 'hex'), pub, false, 'new key', ch) ->> 'why' = 'wrong_host', 'the grant opens only after the Hub serves the new name');
  END IF;
  -- the switch (as the Hub start would write it)
  PERFORM pg_temp.ad61_ok(desk.fadm_host_observe(NEWH, OLDH) IN ('ok', 'no_change'), 'the switch is accepted');
  PERFORM pg_temp.ad61_ok(desk.fadm_host_served() = NEWH AND desk.fadm_host_as_of() ->> 'legacy' = OLDH, 'the switch is recorded: served new, legacy old');
  PERFORM pg_temp.ad61_ok(desk.fadm_host_observe(NEWH, OLDH) = 'no_change', 'the same setting again writes nothing');
  PERFORM pg_temp.ad61_ok(desk.fadm_host_as_of(now() - interval '100 years') ->> 'served' = OLDH, 'as-of before any switch answers the old name');
  -- a plain register on the new name is refused by the table law (the AD50 door is not a way around it)
  BEGIN PERFORM desk.passkey_register(o, decode(repeat('c4', 32), 'hex'), pub, false, 'sneak', (desk.passkey_challenge(o, 'register') ->> 'challenge')); RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0C11'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  -- enrol refusals
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_enrol(o, repeat('0', 64), th, decode(repeat('c3', 32), 'hex'), pub, false, 'new key', ch) ->> 'why' = 'no_grant', 'a wrong secret finds nothing');
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_enrol(o, sec, th2, decode(repeat('c3', 32), 'hex'), pub, false, 'new key', ch) ->> 'why' = 'bad_input', 'a session that is not the account''s live session is refused');
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_enrol(o, sec, th, decode(repeat('c3', 32), 'hex'), pub, false, 'new key', repeat('a', 64)) ->> 'why' = 'bad_challenge', 'a challenge that was never issued is refused');
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_enrol(o, sec, th, decode(repeat('c1', 32), 'hex'), pub, false, 'new key', ch) ->> 'why' = 'duplicate', 'an existing credential id is refused');
  -- the good path
  ch := (desk.passkey_challenge(o, 'register') ->> 'challenge');
  r := desk.fadm_key_transfer_enrol(o, sec, th, decode(repeat('c3', 32), 'hex'), pub, true, 'key on new name', ch);
  PERFORM pg_temp.ad61_ok(r ->> 'why' = 'ok' AND r ->> 'host' = NEWH, 'the grant binds the first key on the new name');
  PERFORM pg_temp.ad61_ok((SELECT rp_id FROM desk.fadm_passkey WHERE cred_id = decode(repeat('c3', 32), 'hex')) = NEWH, 'the new key carries the new name');
  PERFORM pg_temp.ad61_ok((SELECT closed_how FROM desk.fadm_key_transfer WHERE secret_sha256 = sha256(decode(sec, 'hex'))) = 'used', 'the grant is closed as used');
  ch := (desk.passkey_challenge(o, 'register') ->> 'challenge');
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_enrol(o, sec, th, decode(repeat('c5', 32), 'hex'), pub, false, 'again', ch) ->> 'why' = 'no_grant', 'the grant is single use');
  -- once a key lives on the new name, a second key there follows the normal AD50 way
  PERFORM pg_temp.ad61_ok(desk.passkey_register(o, decode(repeat('c6', 32), 'hex'), pub, false, 'second new', (desk.passkey_challenge(o, 'register') ->> 'challenge')) = 'ok', 'a second key on the new name uses the normal door');
  PERFORM pg_temp.ad61_ok((SELECT rp_id FROM desk.fadm_passkey WHERE cred_id = decode(repeat('c6', 32), 'hex')) = NEWH, 'the default gives the served name');
  BEGIN UPDATE desk.fadm_key_transfer SET to_host = OLDH WHERE owner_id = o; RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0C11'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN DELETE FROM desk.fadm_key_transfer_event WHERE owner_id = o; RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0C11'; EXCEPTION WHEN insufficient_privilege OR raise_exception THEN NULL; END;
  -- cancel, status
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_cancel(o, th) ->> 'why' = 'nothing_open', 'nothing to cancel after use');
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_status(a1) ->> 'why' = 'not_chairman' AND (desk.fadm_key_transfer_status(o) ->> 'keys_here')::int = 2 AND (desk.fadm_key_transfer_status(o) ->> 'keys_elsewhere')::int = 1, 'status counts the keys per name, only for the Chairman');
  -- brute force: five wrong secrets cancel an open grant
  INSERT INTO desk.fadm_passkey_touch (owner_id, passkey_id, expires_at) VALUES (o, k1, clock_timestamp() + interval '50 seconds') RETURNING id INTO t2;
  PERFORM desk.fadm_host_observe(OLDH, NULL);
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_issue(o, t2, th, NEWH) ->> 'why' = 'ok', 'a second grant after the first is closed');
  FOR i IN 1 .. 5 LOOP PERFORM desk.fadm_key_transfer_enrol(o, md5(i::text) || md5((i + 9)::text), th, decode(repeat('c7', 32), 'hex'), pub, false, 'x', repeat('a', 64)); END LOOP;
  PERFORM pg_temp.ad61_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_key_transfer WHERE owner_id = o AND closed_at IS NULL), 'five wrong secrets cancel every open grant');
  -- the record
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_verify(), 'the names, the served chain, the event chain and every used grant verify');
  r := desk.fadm_key_transfer_root(o);
  PERFORM pg_temp.ad61_ok(r ->> 'why' = 'ok' AND (r ->> 'size')::bigint > n0 AND (r ->> 'verified')::boolean, 'the Merkle root covers every event');
  FOR i IN 1 .. (r ->> 'size')::int LOOP
    PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_proof(o, i) ->> 'root' = r ->> 'root', 'the inclusion proof of event ' || i || ' leads to the root');
  END LOOP;
  PERFORM pg_temp.ad61_ok(desk.fadm_key_transfer_proof(o, 0) ->> 'why' = 'bad_input' AND desk.fadm_key_transfer_proof(a1, 1) ->> 'why' = 'not_chairman', 'a proof outside the record or for an Executive is refused');
  RAISE EXCEPTION 'AD61 selftest passed, rolling back' USING ERRCODE = 'P0C18';
EXCEPTION WHEN SQLSTATE 'P0C18' THEN RAISE NOTICE 'AD61 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
