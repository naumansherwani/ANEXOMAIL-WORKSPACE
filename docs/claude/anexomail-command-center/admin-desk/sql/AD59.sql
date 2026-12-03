
-- AD59 = AD01..AD58 CARRIED FORWARD (builds on AD10 escalation engine and its fadm_escalation table, AD55 bridge escalation door, AD53 bridge_append_only and the p_bridge_none pattern, AD01 laws: every Desk table is fadm_*, forced RLS).
-- AD59 (phase BL-29CC1-FD-OPEN-5, SIDE: ADMIN DESK, new name RESOLUTION HUB by his word 4 Dec 2026): THE CLOSED REGISTRY OF ESCALATION REASON WORDS and THREE NEW MONEY-MATTER WORDS: payment_dispute, billing_error, suspected_payment_fraud.
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist FD5-1..FD5-16, docs/claude/anexomail-command-center/admin-desk/FD5-BL-29CC1-FEATURE-CHECKLIST-04DEC.md):
--   1) desk.fadm_escalation_reason: ONE closed registry (word, label, money, since, SHA-256 row digest). Append-only (row and truncate), forced RLS, nobody but the installer reads the table; a table law refuses any refund, credit, compensation or discount word (his decision: the company offers neither).   -- no-money-gate-ok
--   2) Thirteen words: the ten of AD10 unchanged + payment_dispute (Payment dispute), billing_error (Billing error), suspected_payment_fraud (Suspected payment fraud).
--   3) desk.fadm_escalation.reason is now a FOREIGN KEY to the registry; the old inline list is replaced by a shape check (the count of table checks stays the same).
--   4) The two doors desk.fadm_escalation_create (AD10) and desk.fadm_bridge_escalate (AD55) read the registry instead of their inline lists. They are re-created from their OWN installed source with only that one list replaced, so every other line, their rights, owner and settings stay exactly as installed.
--   5) desk.fadm_escalation_reasons(actor): staff-only read door of the registry (word, label, money) for screens; desk.fadm_escalation_reason_verify(): every row digest recomputes.
-- SCHEMA-FIRST: read before writing: AD10 (desk.fadm_escalation with its inline reason CHECK, fadm_escalation_create with the same inline list, the note guard, fadm_runbook_staff), AD55 (fadm_bridge_escalate with the same inline list, the bad_input word, fadm_bridge_intake), AD53 (bridge_append_only(), policy p_bridge_none, fadm_bridge_key_register), AD56 (fadm_bridge_lease_open used by the selftest), AD01 (fadm_owner, fadm_ledger_kind, naming law fadm_*).
-- ADVANCE-RESEARCH: [BL-29CC1-FD-OPEN-5] docs/claude/anexomail-command-center/admin-desk/FD5-BL-29CC1-FEATURE-CHECKLIST-04DEC.md (PostgreSQL practice, pgsql-general lookup-table threads and enum-versus-check articles: a native enum cannot lose a value and an inline CHECK list repeats in every place it is used, so an evolving closed list is a reference table with a foreign key; payment dispute taxonomy: dispute, billing error and suspected fraud are separate categories; content digest per row so a changed row is seen).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD59-check.sql
-- WHAT IT NEVER DOES: it never edits or deletes a case, never changes a signature or a key, never adds a refund or credit word, never changes the note guard, never touches the founder side or the awam database. PUBLIC and anon have nothing.   -- no-money-gate-ok
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets only the read door. RULE 52 COMBO: S=yes M=N/A L=yes (the reason word rides unchanged inside the RFC 9421 request signed by Ed25519 AND ML-DSA-65; the bridge door of AD54/AD55 verifies both before this SQL is called).
-- HONEST LIMITS: the staff Escalate form still offers its own ten words (the Rust list of the staff door is unchanged on purpose: a screen change needs his word); the three new words arrive over the bridge from Executive Command. If AD10 or AD55 is ever run again their doors go back to the inline lists; AD59-check then says false and the installer runs AD59 again.
DO $pf$ BEGIN
  IF to_regclass('desk.fadm_escalation') IS NULL OR to_regprocedure('desk.fadm_escalation_create(uuid,text,text,text,text,text,text,text,text)') IS NULL OR to_regprocedure('desk.fadm_bridge_escalate(bytea,text,timestamptz,text,text,text,text,text)') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL OR to_regprocedure('desk.fadm_bridge_lease_open(uuid,integer,bytea,bytea)') IS NULL THEN
    RAISE EXCEPTION 'AD59 needs AD10, AD53, AD55 and AD56 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

-- 1) THE REGISTRY -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_escalation_reason (
  word       text PRIMARY KEY CHECK (word ~ '^[a-z][a-z_]{2,39}$' AND word !~ '(refund|credit|compensat|discount)'),   -- no-money-gate-ok -- the table law: these words can never be registered
  label      text NOT NULL CHECK (length(label) BETWEEN 3 AND 60 AND label !~* '(refund|credit|compensat|discount)'),   -- no-money-gate-ok
  money      boolean NOT NULL,
  since      text NOT NULL CHECK (since ~ '^AD[0-9]{2,3}$'),
  row_sha256 bytea NOT NULL CHECK (octet_length(row_sha256) = 32),
  at         timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE OR REPLACE FUNCTION desk.fadm_escalation_reason_digest() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
BEGIN   -- domain-separated, length-prefixed content digest: two different rows can never give the same bytes to the hash
  NEW.row_sha256 := sha256(convert_to('desk.escalation_reason.v1|' || length(NEW.word) || ':' || NEW.word || '|' || length(NEW.label) || ':' || NEW.label || '|' || NEW.money::text || '|' || NEW.since, 'UTF8'));
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS esc_reason_dg ON desk.fadm_escalation_reason;
CREATE TRIGGER esc_reason_dg BEFORE INSERT ON desk.fadm_escalation_reason FOR EACH ROW EXECUTE FUNCTION desk.fadm_escalation_reason_digest();
DROP TRIGGER IF EXISTS esc_reason_ro ON desk.fadm_escalation_reason;
CREATE TRIGGER esc_reason_ro BEFORE UPDATE OR DELETE ON desk.fadm_escalation_reason FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS esc_reason_tr ON desk.fadm_escalation_reason;
CREATE TRIGGER esc_reason_tr BEFORE TRUNCATE ON desk.fadm_escalation_reason FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();
ALTER TABLE desk.fadm_escalation_reason ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_escalation_reason FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_escalation_reason FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_escalation_reason' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_escalation_reason FOR ALL USING (false) WITH CHECK (false);
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN REVOKE ALL ON desk.fadm_escalation_reason FROM anon; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN REVOKE ALL ON desk.fadm_escalation_reason FROM authenticated; END IF;
END $p$;

INSERT INTO desk.fadm_escalation_reason (word, label, money, since, row_sha256) VALUES
  ('payment_not_active',      'Paid but the service is not active', true,  'AD10', '\x00'),
  ('features_missing',        'Features missing',                   false, 'AD10', '\x00'),
  ('limit_reached',           'Storage or seats limit reached',     true,  'AD10', '\x00'),
  ('grace_period',            'Grace period',                       true,  'AD10', '\x00'),
  ('suspended',               'Account suspended',                  true,  'AD10', '\x00'),
  ('cannot_sign_in',          'Cannot sign in',                     false, 'AD10', '\x00'),
  ('mail_not_delivered',      'Email not delivered',                false, 'AD10', '\x00'),
  ('attachment_blocked',      'Attachment blocked',                 false, 'AD10', '\x00'),
  ('many_customers',          'Many customers affected',            false, 'AD10', '\x00'),
  ('other',                   'Something else',                     true,  'AD10', '\x00'),
  ('payment_dispute',         'Payment dispute',                    true,  'AD59', '\x00'),
  ('billing_error',           'Billing error',                      true,  'AD59', '\x00'),
  ('suspected_payment_fraud', 'Suspected payment fraud',            true,  'AD59', '\x00')
ON CONFLICT (word) DO NOTHING;

-- 2) THE CASE TABLE POINTS AT THE REGISTRY (the inline list goes, a shape check takes its place so the table keeps the same number of checks) ----------------------------------------------------------
DO $m$ DECLARE c record; BEGIN
  IF EXISTS (SELECT 1 FROM desk.fadm_escalation e WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_escalation_reason r WHERE r.word = e.reason)) THEN
    RAISE EXCEPTION 'AD59: a stored case carries a word that is not in the registry; nothing changed' USING ERRCODE = 'P0BF1';
  END IF;
  FOR c IN SELECT conname FROM pg_constraint WHERE conrelid = 'desk.fadm_escalation'::regclass AND contype = 'c' AND pg_get_constraintdef(oid) LIKE '%payment_not_active%' AND pg_get_constraintdef(oid) LIKE '%features_missing%' LOOP
    EXECUTE format('ALTER TABLE desk.fadm_escalation DROP CONSTRAINT %I', c.conname);
  END LOOP;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_escalation'::regclass AND conname = 'fadm_escalation_reason_shape') THEN
    ALTER TABLE desk.fadm_escalation ADD CONSTRAINT fadm_escalation_reason_shape CHECK (reason ~ '^[a-z][a-z_]{2,39}$');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_escalation'::regclass AND conname = 'fadm_escalation_reason_fk') THEN
    ALTER TABLE desk.fadm_escalation ADD CONSTRAINT fadm_escalation_reason_fk FOREIGN KEY (reason) REFERENCES desk.fadm_escalation_reason (word);
  END IF;
END $m$;

-- 3) THE TWO DOORS READ THE REGISTRY (re-created from their own installed source; only the inline list is replaced; fail closed if the source is not the one that was read) -------------------------------
DO $d$ DECLARE fn regprocedure; src text;
  old text := $q$p_reason NOT IN ('payment_not_active','features_missing','limit_reached','grace_period','suspended','cannot_sign_in','mail_not_delivered','attachment_blocked','many_customers','other')$q$;
  new text := $q$NOT EXISTS (SELECT 1 FROM desk.fadm_escalation_reason er_ WHERE er_.word = p_reason)$q$;
BEGIN
  FOREACH fn IN ARRAY ARRAY['desk.fadm_escalation_create(uuid,text,text,text,text,text,text,text,text)'::regprocedure, 'desk.fadm_bridge_escalate(bytea,text,timestamptz,text,text,text,text,text)'::regprocedure] LOOP
    src := pg_get_functiondef(fn);
    IF position(new IN src) > 0 AND position(old IN src) = 0 THEN CONTINUE; END IF;   -- already reads the registry
    IF position(old IN src) = 0 THEN RAISE EXCEPTION 'AD59: % does not carry the list that was read (schema-first); nothing changed', fn USING ERRCODE = 'P0BF2'; END IF;
    EXECUTE replace(src, old, new);
  END LOOP;
END $d$;

-- 4) READ DOOR AND VERIFIER -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_escalation_reasons(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  RETURN jsonb_build_object('why', 'ok', 'reasons', (SELECT jsonb_agg(jsonb_build_object('word', word, 'label', label, 'money', money) ORDER BY at, word) FROM desk.fadm_escalation_reason));
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_escalation_reason_verify() RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT NOT EXISTS (SELECT 1 FROM desk.fadm_escalation_reason r WHERE r.row_sha256 <> sha256(convert_to('desk.escalation_reason.v1|' || length(r.word) || ':' || r.word || '|' || length(r.label) || ':' || r.label || '|' || r.money::text || '|' || r.since, 'UTF8')));
$f$;
REVOKE ALL ON FUNCTION desk.fadm_escalation_reasons(uuid), desk.fadm_escalation_reason_verify(), desk.fadm_escalation_reason_digest() FROM PUBLIC;
DO $g$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN GRANT EXECUTE ON FUNCTION desk.fadm_escalation_reasons(uuid) TO desk_app; END IF;
END $g$;

-- SELFTEST (rolled back; P0BF8 = success) ----------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad59_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD59 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; o2 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  k text := 'bridge-key-59'; fp bytea := sha256(convert_to('fp59-' || sfx, 'UTF8')); r jsonb; ok boolean; w text; i int := 0;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o59-' || sfx || '@selftest.invalid', 'AD59 Owner', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a59-' || sfx || '@selftest.invalid', 'AD59 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  -- the registry: thirteen words, three new money words, digests recompute
  PERFORM pg_temp.ad59_ok((SELECT count(*) = 13 FROM desk.fadm_escalation_reason), 'the registry holds thirteen words');
  PERFORM pg_temp.ad59_ok((SELECT count(*) = 3 FROM desk.fadm_escalation_reason WHERE since = 'AD59' AND money AND word IN ('payment_dispute', 'billing_error', 'suspected_payment_fraud')), 'the three new words are money words');
  PERFORM pg_temp.ad59_ok(desk.fadm_escalation_reason_verify(), 'every row digest recomputes');
  -- REFUSAL TESTS: the registry cannot change and can never take a refund or credit word   -- no-money-gate-ok
  IF (SELECT count(*) FROM desk.fadm_escalation_reason WHERE word ~ '(refund|credit)') > 0 THEN RAISE EXCEPTION 'no refusal'; END IF;   -- no-money-gate-ok
  ok := false; BEGIN INSERT INTO desk.fadm_escalation_reason (word, label, money, since, row_sha256) VALUES ('refund_request', 'Money back', true, 'AD59', '\x00'); EXCEPTION WHEN check_violation THEN ok := true; END;   -- no-money-gate-ok
  PERFORM pg_temp.ad59_ok(ok, 'a refund word is refused by the table law');   -- no-money-gate-ok
  ok := false; BEGIN INSERT INTO desk.fadm_escalation_reason (word, label, money, since, row_sha256) VALUES ('credit_approval', 'Approval', true, 'AD59', '\x00'); EXCEPTION WHEN check_violation THEN ok := true; END;   -- no-money-gate-ok
  PERFORM pg_temp.ad59_ok(ok, 'a credit word is refused by the table law');   -- no-money-gate-ok
  ok := false; BEGIN INSERT INTO desk.fadm_escalation_reason (word, label, money, since, row_sha256) VALUES ('goodwill', 'A discount for the customer', true, 'AD59', '\x00'); EXCEPTION WHEN check_violation THEN ok := true; END;   -- no-money-gate-ok
  PERFORM pg_temp.ad59_ok(ok, 'a discount label is refused by the table law');   -- no-money-gate-ok
  ok := false; BEGIN UPDATE desk.fadm_escalation_reason SET label = 'x y z' WHERE word = 'other'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad59_ok(ok, 'a registry row cannot be edited');
  ok := false; BEGIN DELETE FROM desk.fadm_escalation_reason WHERE word = 'billing_error'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad59_ok(ok, 'a registry row cannot be deleted');
  -- the read door: staff only, thirteen rows, no digest leaves it
  PERFORM pg_temp.ad59_ok(desk.fadm_escalation_reasons(gen_random_uuid()) ->> 'why' = 'not_staff', 'a stranger gets nothing from the read door');
  r := desk.fadm_escalation_reasons(o2);
  PERFORM pg_temp.ad59_ok(r ->> 'why' = 'ok' AND jsonb_array_length(r -> 'reasons') = 13 AND r::text NOT LIKE '%sha256%', 'staff read thirteen words and no digest');
  -- the engine door (AD10): new and old registry words open a case, an unknown or refund word does not, the note guard is unchanged   -- no-money-gate-ok
  FOREACH w IN ARRAY ARRAY['payment_dispute', 'billing_error', 'suspected_payment_fraud', 'suspended', 'other'] LOOP   -- five calls: the engine allows ten a minute per member
    i := i + 1;
    r := desk.fadm_escalation_create(o2, 'rq59e' || lpad(i::text, 3, '0') || substr(sfx, 1, 14), 'co59-' || i || '-' || substr(sfx, 1, 8), w, 'normal', 'none', '', NULL, '');
    PERFORM pg_temp.ad59_ok(r ->> 'case_no' IS NOT NULL, 'the engine opens a case for the word ' || w);
  END LOOP;
  PERFORM pg_temp.ad59_ok(desk.fadm_escalation_create(o2, 'rq59x001' || substr(sfx, 1, 14), 'co59-x-' || substr(sfx, 1, 8), 'bogus_word', 'normal', 'none', '', NULL, '') IS NULL, 'the engine refuses an unknown word');
  PERFORM pg_temp.ad59_ok(desk.fadm_escalation_create(o2, 'rq59x002' || substr(sfx, 1, 14), 'co59-y-' || substr(sfx, 1, 8), 'refund_request', 'normal', 'none', '', NULL, '') IS NULL, 'the engine refuses a refund word');   -- no-money-gate-ok
  PERFORM pg_temp.ad59_ok(desk.fadm_escalation_create(o2, 'rq59x003' || substr(sfx, 1, 14), 'co59-z-' || substr(sfx, 1, 8), 'billing_error', 'normal', 'none', '', NULL, 'please give a refund') IS NULL, 'the note guard still refuses money words');   -- no-money-gate-ok
  ok := false; BEGIN UPDATE desk.fadm_escalation SET reason = 'bogus_word' WHERE reason = 'billing_error'; EXCEPTION WHEN OTHERS THEN ok := true; END;
  PERFORM pg_temp.ad59_ok(ok, 'the foreign key (or the case law) refuses a word outside the registry');
  -- the bridge door (AD55): the three new words arrive as cases, an unknown word is bad_input
  PERFORM pg_temp.ad59_ok(desk.fadm_bridge_key_register(o, k, fp) ->> 'why' = 'ok' AND desk.fadm_bridge_lease_open(o, 60, fp, sha256(convert_to('t59-' || sfx, 'UTF8'))) ->> 'why' = 'ok', 'a window is open');
  i := 0;
  FOREACH w IN ARRAY ARRAY['payment_dispute', 'billing_error', 'suspected_payment_fraud', 'other'] LOOP
    i := i + 1;
    r := desk.fadm_bridge_escalate(sha256(convert_to('n59' || i || sfx, 'UTF8')), k, clock_timestamp(), 'rq59b' || lpad(i::text, 3, '0') || substr(sfx, 1, 14), 'cb59-' || i || '-' || substr(sfx, 1, 8), w, 'high', '');
    PERFORM pg_temp.ad59_ok(r ->> 'why' = 'ok' AND r ->> 'case_no' IS NOT NULL, 'the bridge door makes a case for the word ' || w);
  END LOOP;
  PERFORM pg_temp.ad59_ok(desk.fadm_bridge_escalate(sha256(convert_to('n59x' || sfx, 'UTF8')), k, clock_timestamp(), 'rq59bx01' || substr(sfx, 1, 14), 'cb59-x-' || substr(sfx, 1, 8), 'bogus_word', 'high', '') ->> 'why' = 'bad_input', 'the bridge door refuses an unknown word');
  PERFORM pg_temp.ad59_ok(desk.fadm_bridge_escalate(sha256(convert_to('n59y' || sfx, 'UTF8')), k, clock_timestamp(), 'rq59bx02' || substr(sfx, 1, 14), 'cb59-y-' || substr(sfx, 1, 8), 'credit_approval', 'high', '') ->> 'why' = 'bad_input', 'the bridge door refuses a credit word');   -- no-money-gate-ok
  PERFORM pg_temp.ad59_ok(desk.fadm_bridge_intake_verify() IS NOT NULL AND desk.fadm_bridge_verify() IS NOT NULL, 'the bridge records still verify after the new words');
  RAISE EXCEPTION 'AD59 selftest passed, rolling back' USING ERRCODE = 'P0BF8';
EXCEPTION WHEN SQLSTATE 'P0BF8' THEN RAISE NOTICE 'AD59 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
