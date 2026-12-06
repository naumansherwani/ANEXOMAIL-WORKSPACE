-- SCHEMA-FIRST: AD01, AD02, AD09, AD53, AD63, AD64 (read before writing; none of them is edited)
-- ADVANCE-RESEARCH: [BL-R3A0-MIGRATE MIG-23] NIST SP 800-63B-4 4.2 account recovery and changing a sign-in identifier: the account keeps its identity (the SAME row), the change is made only by a party that is already strongly authenticated, every change is recorded with time and source and the old identifier is never given to another account; OWASP Logging: a change of a sign-in name is a high-value security event; RFC 9162 style append-only, hash-chained record; PostgreSQL: a trigger may admit one narrow change only when a proof row of the SAME transaction exists (txid_current), so no other writer can set the exception.
-- AD65 = AD01..AD64 CARRIED FORWARD (builds on AD01 desk.fadm_owner, AD02 desk.fadm_owner_guard and desk.fadm_login_lookup, AD09 desk.fadm_runbook_version, AD53 desk.bridge_append_only). None of them is edited.
-- AD65 (phase BL-R3A0-MIGRATE DOMAIN, checklist line MIG-23, SIDE: ADMIN DESK, RESOLUTION HUB): THE SIGN-IN ADDRESS OF THE SAME OWNER ROW, AND THE RUNBOOK WORDING WITHOUT THE WORD OWNER.
-- =====================================================================================================================================================================================================
-- WHY (found by reading the installed SQL, 6 Dec 2026): (1) AD02 fadm_owner_guard says "id and email are fixed", and desk-owner.sh (his gold code) would make a NEW owner row for a new address, which would lose every passkey, session, level and ledger identity.
--   His order: the SAME row keeps everything, ONLY the email is replaced. (2) AD09 holds the runbook line "an owner decision" under a CHECK and in nine frozen versions; staff see that word on the runbook screen. Frozen versions are never edited, so a NEW patch version per runbook carries the new wording.
-- WHAT IT ADDS: desk.fadm_owner_email_change (append-only, hash-chained, forced RLS: one row per change: owner, old, new, why, transaction id); the guard now admits an email change ONLY when such a row of the same transaction exists; desk.fadm_owner_email_set (the ONE door, installer only: same row, owner role only,
--   the new address never used before by anyone, ledger line owner.email_changed, severity high); desk.fadm_owner_email_of (as-of read: which address the row had at a past time); desk.fadm_owner_email_audit (chain recomputes, every change matches the row); runbook wording: the CHECK now accepts the new fixed line (or the old line in frozen history), a trigger refuses the word owner in every NEW version,
--   desk.fadm_runbook_wording (pure word map), and ONE new patch version of every runbook whose current version still carries the word (Draft until the Chairman approves it again: approval is per version, AD09 R5).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD65-check.sql
-- WHAT IT NEVER DOES: it never reads or writes a password, a hash, a passkey, a session or a ledger row of the past; the password is set only by the server script desk-owner-email.sh (typed twice, ARGON2ID); frozen runbook versions are never edited; no data of the founder or the awam database.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the email door is NOT granted to desk_app or PUBLIC. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the e-mail address is replaced only when the script on his server is run by his hands; old sessions of that row stay valid (same row) until they expire, the script makes him sign in again by setting the password; the new runbook versions are drafts until approved.
DO $pf$ BEGIN
  IF to_regclass('desk.fadm_owner') IS NULL OR to_regprocedure('desk.fadm_owner_guard()') IS NULL OR to_regclass('desk.fadm_runbook_version') IS NULL
     OR to_regprocedure('desk.bridge_append_only()') IS NULL OR to_regprocedure('desk.fadm_login_lookup(text)') IS NULL OR to_regclass('desk.fadm_vault_renew') IS NULL THEN
    RAISE EXCEPTION 'AD65 needs AD01, AD02, AD09, AD53 and AD63 first' USING ERRCODE = 'P0C32';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('owner.email_changed', 'high', 'BL-R3A0-MIGRATE AD65: the sign-in address of an owner row was replaced (same row, same keys); old and new address are in the record')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE RECORD (append-only, hash-chained, forced RLS) --------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_owner_email_change (
  seq        bigint PRIMARY KEY CHECK (seq >= 1),
  owner_id   uuid   NOT NULL REFERENCES desk.fadm_owner (id),
  old_email  text   NOT NULL CHECK (old_email = lower(old_email) AND old_email ~ '^[^@\s]+@[^@\s]+$'),
  new_email  text   NOT NULL CHECK (new_email = lower(new_email) AND new_email ~ '^[^@\s]+@[^@\s]+$' AND new_email <> old_email),
  why        text   NOT NULL CHECK (length(why) BETWEEN 3 AND 200),
  txid       bigint NOT NULL,
  at         timestamptz NOT NULL,
  prev_hash  bytea  NOT NULL CHECK (octet_length(prev_hash) = 32),
  hash       bytea  NOT NULL UNIQUE CHECK (octet_length(hash) = 32)
);
CREATE OR REPLACE FUNCTION desk.fadm_owner_email_hash(p_prev bytea, p_seq bigint, p_owner uuid, p_old text, p_new text, p_why text, p_tx bigint, p_at timestamptz) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(convert_to('desk.owner_email.v1', 'UTF8') || p_prev || int8send(p_seq) || convert_to(p_owner::text, 'UTF8')
    || int4send(octet_length(convert_to(p_old, 'UTF8'))) || convert_to(p_old, 'UTF8') || int4send(octet_length(convert_to(p_new, 'UTF8'))) || convert_to(p_new, 'UTF8')
    || int4send(octet_length(convert_to(p_why, 'UTF8'))) || convert_to(p_why, 'UTF8') || int8send(p_tx)
    || convert_to(to_char(p_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), 'UTF8'))
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_owner_email_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE p bytea; n bigint;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_owner_email_change'));
  SELECT seq, hash INTO n, p FROM desk.fadm_owner_email_change ORDER BY seq DESC LIMIT 1;
  NEW.seq := coalesce(n, 0) + 1; NEW.prev_hash := coalesce(p, sha256(convert_to('desk.owner_email.genesis.v1', 'UTF8')));
  NEW.txid := txid_current(); NEW.at := clock_timestamp();
  NEW.hash := desk.fadm_owner_email_hash(NEW.prev_hash, NEW.seq, NEW.owner_id, NEW.old_email, NEW.new_email, NEW.why, NEW.txid, NEW.at);
  RETURN NEW;
END $f$;
DO $tg$ BEGIN
  DROP TRIGGER IF EXISTS owner_email_ch ON desk.fadm_owner_email_change; CREATE TRIGGER owner_email_ch BEFORE INSERT ON desk.fadm_owner_email_change FOR EACH ROW EXECUTE FUNCTION desk.fadm_owner_email_chain();
  DROP TRIGGER IF EXISTS owner_email_ro ON desk.fadm_owner_email_change; CREATE TRIGGER owner_email_ro BEFORE UPDATE OR DELETE ON desk.fadm_owner_email_change FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
  DROP TRIGGER IF EXISTS owner_email_tr ON desk.fadm_owner_email_change; CREATE TRIGGER owner_email_tr BEFORE TRUNCATE ON desk.fadm_owner_email_change FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();
  ALTER TABLE desk.fadm_owner_email_change ENABLE ROW LEVEL SECURITY;
  ALTER TABLE desk.fadm_owner_email_change FORCE ROW LEVEL SECURITY;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_owner_email_change' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_owner_email_change FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $tg$;
REVOKE ALL ON desk.fadm_owner_email_change FROM PUBLIC;
REVOKE ALL ON desk.fadm_owner_email_change FROM desk_app;

-- 2) THE GUARD: AD02 text kept as it is; the ONE new rule: an email change is admitted only with a record row of THIS transaction for THIS row, old and new equal ---------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_owner_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_timezone_names WHERE name = NEW.timezone) THEN RAISE EXCEPTION 'unknown time zone %', NEW.timezone USING ERRCODE = 'check_violation'; END IF;
  IF TG_OP = 'UPDATE' THEN
    IF OLD.status = 'left' AND NEW.status <> 'left' THEN RAISE EXCEPTION 'a staff member who left cannot come back (create a new record)' USING ERRCODE = 'check_violation'; END IF;
    IF NEW.role <> OLD.role THEN RAISE EXCEPTION 'role is fixed once created' USING ERRCODE = 'check_violation'; END IF;
    IF NEW.id <> OLD.id THEN RAISE EXCEPTION 'id and email are fixed' USING ERRCODE = 'check_violation'; END IF;
    IF NEW.email <> OLD.email AND NOT EXISTS (SELECT 1 FROM desk.fadm_owner_email_change c WHERE c.txid = txid_current() AND c.owner_id = OLD.id AND c.old_email = OLD.email AND c.new_email = NEW.email) THEN
      RAISE EXCEPTION 'id and email are fixed' USING ERRCODE = 'check_violation';
    END IF;
  END IF;
  NEW.active := (NEW.status = 'active'); NEW.updated_at := now();
  IF NEW.status = 'left' AND NEW.left_at IS NULL THEN NEW.left_at := now(); END IF;
  RETURN NEW;
END $f$;

-- 3) THE ONE DOOR (installer only; same row; owner role only; an address once used by anyone is never given to another row) -------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_owner_email_set(p_old text, p_new text, p_why text DEFAULT 'sign-in address replaced by the Chairman on the server') RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '3s' AS $f$
DECLARE o record; n text := lower(btrim(coalesce(p_new, ''))); a text := lower(btrim(coalesce(p_old, '')));
BEGIN
  IF n !~ '^[^@\s]+@[^@\s]+$' OR a !~ '^[^@\s]+@[^@\s]+$' OR n = a OR length(n) > 120 THEN RETURN jsonb_build_object('ok', false, 'why', 'bad_input'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_owner_email_set'));
  SELECT * INTO o FROM desk.fadm_owner WHERE email = a FOR UPDATE;
  IF NOT FOUND THEN
    IF EXISTS (SELECT 1 FROM desk.fadm_owner WHERE email = n) THEN RETURN jsonb_build_object('ok', true, 'why', 'already_done'); END IF;   -- run twice: the second run changes nothing
    RETURN jsonb_build_object('ok', false, 'why', 'no_such_owner');
  END IF;
  IF o.role <> 'owner' OR o.status <> 'active' THEN RETURN jsonb_build_object('ok', false, 'why', 'not_owner'); END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_owner WHERE email = n) OR EXISTS (SELECT 1 FROM desk.fadm_owner_email_change c WHERE (c.old_email = n OR c.new_email = n) AND c.owner_id <> o.id) THEN
    RETURN jsonb_build_object('ok', false, 'why', 'address_used');
  END IF;
  INSERT INTO desk.fadm_owner_email_change (owner_id, old_email, new_email, why, txid, at, prev_hash, hash) VALUES (o.id, a, n, left(btrim(coalesce(p_why, 'change')), 200), 0, now(), sha256('x'::bytea), sha256('y'::bytea));
  UPDATE desk.fadm_owner SET email = n WHERE id = o.id;
  INSERT INTO desk.fadm_ledger (actor, kind, detail) VALUES (o.id, 'owner.email_changed', jsonb_build_object('role', o.role, 'old', a, 'new', n));
  RETURN jsonb_build_object('ok', true, 'why', 'changed');
END $f$;

-- 4) AS-OF READ + SELF-AUDIT ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_owner_email_of(p_owner uuid, p_as_of timestamptz DEFAULT NULL) RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT coalesce(
    (SELECT c.new_email FROM desk.fadm_owner_email_change c WHERE c.owner_id = p_owner AND c.at <= coalesce(p_as_of, clock_timestamp()) ORDER BY c.seq DESC LIMIT 1),
    (SELECT c.old_email FROM desk.fadm_owner_email_change c WHERE c.owner_id = p_owner ORDER BY c.seq LIMIT 1),
    (SELECT o.email FROM desk.fadm_owner o WHERE o.id = p_owner))
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_owner_email_audit() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE r record; p bytea := sha256(convert_to('desk.owner_email.genesis.v1', 'UTF8')); n bigint := 0; bad int := 0;
BEGIN
  FOR r IN SELECT * FROM desk.fadm_owner_email_change ORDER BY seq LOOP
    n := n + 1;
    IF r.seq <> n OR r.prev_hash <> p OR r.hash <> desk.fadm_owner_email_hash(r.prev_hash, r.seq, r.owner_id, r.old_email, r.new_email, r.why, r.txid, r.at) THEN bad := bad + 1; END IF;
    p := r.hash;
  END LOOP;
  -- the newest change of every row must be the address the row has now
  bad := bad + (SELECT count(*) FROM desk.fadm_owner o WHERE EXISTS (SELECT 1 FROM desk.fadm_owner_email_change c WHERE c.owner_id = o.id)
                  AND o.email <> (SELECT c.new_email FROM desk.fadm_owner_email_change c WHERE c.owner_id = o.id ORDER BY c.seq DESC LIMIT 1));
  RETURN jsonb_build_object('ok', bad = 0, 'rows', n, 'bad', bad);
END $f$;

-- 5) RUNBOOK WORDING (his order: the word owner is not shown to staff) -----------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_runbook_wording(t text) RETURNS text LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT replace(replace(replace(replace(replace(replace(t,
    'an owner decision', 'a decision of the Chairman'),
    'the owner''s upgrade route', 'the upgrade route of the Chairman'),
    'an owner case', 'an Executive Command case'),
    'owner case', 'Executive Command case'),
    'handled by the owner', 'handled by our management'),
    'decided by the owner', 'decided by our management')
$f$;
ALTER TABLE desk.fadm_runbook_version DROP CONSTRAINT IF EXISTS runbook_never_line;
ALTER TABLE desk.fadm_runbook_version DROP CONSTRAINT IF EXISTS runbook_never_line_v2;
ALTER TABLE desk.fadm_runbook_version ADD CONSTRAINT runbook_never_line_v2 CHECK (
  position('Never promise a date, a refund, a credit, an upgrade or a decision of the Chairman.' in parts->>'never') > 0   -- no-money-gate-ok
  OR position('Never promise a date, a refund, a credit, an upgrade or an owner decision.' in parts->>'never') > 0);   -- no-money-gate-ok  (the old line stays valid ONLY for the frozen history rows; the trigger below refuses it in every new row)
CREATE OR REPLACE FUNCTION desk.fadm_runbook_no_owner_word() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
BEGIN
  IF (NEW.parts::text || NEW.steps::text || NEW.say_text) ~* '\mowner\M' THEN RAISE EXCEPTION 'a new runbook version may not carry the word owner (use Chairman or Executive Command)' USING ERRCODE = 'check_violation'; END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_runbook_no_owner_word ON desk.fadm_runbook_version;
CREATE TRIGGER fadm_runbook_no_owner_word BEFORE INSERT ON desk.fadm_runbook_version FOR EACH ROW EXECUTE FUNCTION desk.fadm_runbook_no_owner_word();

-- one new patch version for every runbook whose CURRENT version still carries the word (idempotent: the second run finds none)
DO $rw$ DECLARE v record; np jsonb; ns jsonb; nsay text; made int := 0;
BEGIN
  FOR v IN SELECT DISTINCT ON (runbook_key) * FROM desk.fadm_runbook_version ORDER BY runbook_key, major DESC, minor DESC, patch DESC LOOP
    IF (v.parts::text || v.steps::text || v.say_text) ~* '\mowner\M' THEN
      np := desk.fadm_runbook_wording(v.parts::text)::jsonb; ns := desk.fadm_runbook_wording(v.steps::text)::jsonb; nsay := desk.fadm_runbook_wording(v.say_text);
      IF (np::text || ns::text || nsay) ~* '\mowner\M' THEN RAISE EXCEPTION 'AD65: runbook % still carries the word owner after the word map (an unknown phrase): stop, nothing changed', v.runbook_key USING ERRCODE = 'P0C33'; END IF;
      INSERT INTO desk.fadm_runbook_version (runbook_key, major, minor, patch, parts, steps, say_text, changelog, changed_by)
        VALUES (v.runbook_key, v.major, v.minor, v.patch + 1, np, ns, nsay, 'Wording only: owner became Chairman or Executive Command, the meaning is the same. Waiting for the Chairman to approve.', NULL);
      INSERT INTO desk.fadm_ledger (actor, kind, detail) VALUES (NULL, 'runbook.version_added', jsonb_build_object('key', v.runbook_key, 'version', v.major || '.' || v.minor || '.' || (v.patch + 1), 'via', 'AD65 wording'));
      made := made + 1;
    END IF;
  END LOOP;
  RAISE NOTICE 'AD65: % runbook(s) got a new wording version', made;
END $rw$;

REVOKE ALL ON FUNCTION desk.fadm_owner_email_set(text,text,text), desk.fadm_owner_email_of(uuid,timestamptz), desk.fadm_owner_email_audit(), desk.fadm_runbook_wording(text), desk.fadm_owner_email_hash(bytea,bigint,uuid,text,text,text,bigint,timestamptz) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.fadm_owner_email_chain(), desk.fadm_runbook_no_owner_word() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.fadm_owner_email_set(text,text,text), desk.fadm_owner_email_of(uuid,timestamptz), desk.fadm_owner_email_audit() FROM desk_app;   -- installer only

-- 6) SELFTEST (rolls back) --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DO $t$ DECLARE sfx text := substr(md5(random()::text), 1, 8); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0c2VsZg'; o uuid; r jsonb; t0 timestamptz; v record; failed boolean;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash) VALUES ('e1-' || sfx || '@selftest.invalid', 'Selftest Owner', 'owner', h) RETURNING id INTO o;
  t0 := clock_timestamp();
  failed := false; BEGIN UPDATE desk.fadm_owner SET email = 'e2-' || sfx || '@selftest.invalid' WHERE id = o; EXCEPTION WHEN check_violation THEN failed := true; END;
  IF NOT failed THEN RAISE EXCEPTION 'AD65 selftest: a plain email update was NOT refused'; END IF;
  failed := false; BEGIN INSERT INTO desk.fadm_owner_email_change (owner_id, old_email, new_email, why, txid, at, prev_hash, hash) VALUES (o, 'e1-' || sfx || '@selftest.invalid', 'e3-' || sfx || '@selftest.invalid', 'forged', 0, now(), sha256('a'::bytea), sha256('b'::bytea)); UPDATE desk.fadm_owner SET email = 'e9-' || sfx || '@selftest.invalid' WHERE id = o; EXCEPTION WHEN check_violation THEN failed := true; END;
  IF NOT failed THEN RAISE EXCEPTION 'AD65 selftest: an update that does not match its record was NOT refused'; END IF;
  r := desk.fadm_owner_email_set('e1-' || sfx || '@selftest.invalid', 'e2-' || sfx || '@selftest.invalid');
  IF r->>'why' <> 'changed' THEN RAISE EXCEPTION 'AD65 selftest: the door refused a good change: %', r; END IF;
  IF (SELECT id FROM desk.fadm_owner WHERE email = 'e2-' || sfx || '@selftest.invalid') <> o THEN RAISE EXCEPTION 'AD65 selftest: it is not the SAME row'; END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_login_lookup('e1-' || sfx || '@selftest.invalid')) THEN RAISE EXCEPTION 'AD65 selftest: the old address still signs in'; END IF;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_login_lookup('e2-' || sfx || '@selftest.invalid')) THEN RAISE EXCEPTION 'AD65 selftest: the new address does not sign in'; END IF;
  IF desk.fadm_owner_email_of(o, t0) <> 'e1-' || sfx || '@selftest.invalid' THEN RAISE EXCEPTION 'AD65 selftest: as-of before the change must give the old address'; END IF;
  IF desk.fadm_owner_email_of(o) <> 'e2-' || sfx || '@selftest.invalid' THEN RAISE EXCEPTION 'AD65 selftest: as-of now must give the new address'; END IF;
  IF desk.fadm_owner_email_set('e1-' || sfx || '@selftest.invalid', 'e2-' || sfx || '@selftest.invalid')->>'why' <> 'already_done' THEN RAISE EXCEPTION 'AD65 selftest: a second run must change nothing'; END IF;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash) VALUES ('x1-' || sfx || '@selftest.invalid', 'Selftest Owner Two', 'owner', h);
  IF desk.fadm_owner_email_set('x1-' || sfx || '@selftest.invalid', 'e1-' || sfx || '@selftest.invalid')->>'why' <> 'address_used' THEN RAISE EXCEPTION 'AD65 selftest: an address once used by another row was given away'; END IF;
  IF NOT (desk.fadm_owner_email_audit()->>'ok')::boolean THEN RAISE EXCEPTION 'AD65 selftest: the audit is not clean'; END IF;
  failed := false; BEGIN UPDATE desk.fadm_owner_email_change SET why = 'edited' WHERE owner_id = o; EXCEPTION WHEN insufficient_privilege THEN failed := true; END;
  IF NOT failed THEN RAISE EXCEPTION 'AD65 selftest: the record was edited'; END IF;
  -- runbooks: a new version with the word owner is refused, the current versions carry none
  SELECT * INTO v FROM desk.fadm_runbook_version ORDER BY id DESC LIMIT 1;
  failed := false; BEGIN INSERT INTO desk.fadm_runbook_version (runbook_key, major, minor, patch, parts, steps, say_text, changelog) VALUES (v.runbook_key, v.major + 50, 0, 0, jsonb_set(v.parts, '{escalate}', '"owner case"'), v.steps, v.say_text, 'selftest'); EXCEPTION WHEN check_violation THEN failed := true; END;
  IF NOT failed THEN RAISE EXCEPTION 'AD65 selftest: a new runbook version with the word owner was NOT refused'; END IF;
  IF EXISTS (SELECT 1 FROM (SELECT DISTINCT ON (runbook_key) * FROM desk.fadm_runbook_version ORDER BY runbook_key, major DESC, minor DESC, patch DESC) c WHERE (c.parts::text || c.steps::text || c.say_text) ~* '\mowner\M') THEN RAISE EXCEPTION 'AD65 selftest: a current runbook still carries the word owner'; END IF;
  IF NOT desk.fadm_runbook_chain_verify() THEN RAISE EXCEPTION 'AD65 selftest: the runbook chain does not recompute'; END IF;
  RAISE EXCEPTION 'AD65 selftest passed, rolling back' USING ERRCODE = 'P0C33';
EXCEPTION WHEN SQLSTATE 'P0C33' THEN RAISE NOTICE 'AD65 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
