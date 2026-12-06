
-- AD67 = AD01..AD66 CARRIED FORWARD (builds on AD10 escalation engine with its outbox, AD53 bridge counts, AD55 bridge escalation door and fadm_bridge_test_case, AD59 escalation reason registry with the money flag and its re-create technique, AD01 laws: every Desk table is fadm_*, forced RLS).
-- AD67 (phase BL-29CC1-FO6 = F4-OPEN-6, SIDE: ADMIN DESK, RESOLUTION HUB): THE HUB INTAKE RULE. A case opened by an employee goes to Executive Command ONLY when its reason is a money matter; every other reason stays with the employees (his word: the founder gets only money matters, 90 to 95 percent of cases are fixed at the employees' own level).
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist FO6-1..FO6-14, docs/claude/anexomail-command-center/admin-desk/FO6-BL-29CC1-INTAKE-FEATURE-CHECKLIST-07DEC.md):
--   1) desk.fadm_intake_rule: append-only record of the rule (word money_only, since, SHA-256 row digest), forced RLS, nobody but the installer reads it; desk.fadm_intake_rule_at(time) = AS-OF read.
--   2) desk.fadm_intake_route(reason): executive_command when the registry (AD59) says money, staff when not, NULL for an unknown word. The registry is the ONE source, there is no second list.
--   3) desk.fadm_escalation_create (AD10, as re-created by AD59) is re-created from its OWN installed source: it still opens a numbered case for every registry word, but queues the hand-over (outbox row and queued event) only for the executive_command route; a staff case answers status created and route staff, and leaves one ledger line escalation.kept (case number and reason only).
--   4) Table law: a BEFORE INSERT trigger on the outbox refuses a hand-over row for a staff-route case made after the rule, so a bypass of the door cannot leak a non-money matter to Executive Command.
--   5) desk.fadm_bridge_counts (AD53, as installed) is re-created from its OWN installed source: the escalations Executive Command sees in 24 hours count only money cases (TEST- cases stay out as before).
--   6) desk.fadm_intake_status(actor): staff read door, money cases sent, cases kept, kept share, by reason with plain labels, TEST- left out. desk.fadm_intake_verify(): no staff-route case made after the rule has a hand-over; older cases are only reported as legacy.
-- SCHEMA-FIRST: read before writing: AD10 (fadm_escalation + frozen trigger, fadm_escalation_event with its closed kinds, fadm_escalation_outbox, fadm_escalation_create), AD53 (fadm_bridge_counts, bridge_append_only), AD55 (fadm_bridge_test_case, fadm_bridge_escalate), AD59 (fadm_escalation_reason, the pg_get_functiondef re-create technique, p_bridge_none policy), AD01 (fadm_ledger, fadm_runbook_staff, laws).
-- ADVANCE-RESEARCH: [BL-29CC1-FO6] docs/claude/anexomail-command-center/admin-desk/FO6-BL-29CC1-INTAKE-FEATURE-CHECKLIST-07DEC.md (customer service tiers: tier 1 handles routine and billing questions with documented fixes, escalation needs explicit triggers, a tier 1 resolution benchmark of 70 to 80 percent; OWASP logging cheat sheet: log higher-risk changes and suspicious business-logic activity, routing decisions are not named, so the kept line is our own decision; the money flag is the explicit trigger).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD67-check.sql
-- WHAT IT NEVER DOES: it never edits or deletes a case, an event or an outbox row (older cases stay as they were, reported as legacy), never changes a reason word, a note guard, a signature or a key, never adds a refund, credit, compensation or discount word, never touches the founder side or the awam database. PUBLIC and anon have nothing.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets only the staff read door. RULE 52 COMBO: S=yes M=N/A L=yes (the counts door stays the RFC 9421 signed door over HTTP/3, Ed25519 AND ML-DSA-65, untouched; the kept line is the OWASP logging line).
-- HONEST LIMITS: no screen text changes (the staff form keeps its ten words; the page already knows the status created); the staff-kept share is shown by a read door only, a screen for it is a later demo. If AD10, AD53, AD55 or AD59 is not installed, or one of the two doors does not carry the text that was read, the file stops with nothing changed.
DO $pf$ BEGIN
  IF to_regclass('desk.fadm_escalation') IS NULL OR to_regclass('desk.fadm_escalation_outbox') IS NULL OR to_regclass('desk.fadm_escalation_reason') IS NULL OR to_regclass('desk.fadm_bridge_test_case') IS NULL
     OR to_regprocedure('desk.fadm_escalation_create(uuid,text,text,text,text,text,text,text,text)') IS NULL OR to_regprocedure('desk.fadm_bridge_counts(text,bytea,text,timestamptz)') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL THEN
    RAISE EXCEPTION 'AD67 needs AD10, AD53, AD55 and AD59 first' USING ERRCODE = 'P0C00';
  END IF;
END $pf$;

BEGIN;
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES ('escalation.kept', 'notice', 'a case stayed with the employees by the intake rule (not a money matter)') ON CONFLICT (kind) DO NOTHING;

-- 1) THE RULE RECORD ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_intake_rule (
  id         bigserial PRIMARY KEY,
  rule       text NOT NULL UNIQUE CHECK (rule IN ('money_only')),
  since      timestamptz NOT NULL DEFAULT now(),   -- the transaction start: every case made after the install began is under the rule
  note       text NOT NULL CHECK (length(note) BETWEEN 10 AND 200),
  row_sha256 bytea NOT NULL CHECK (octet_length(row_sha256) = 32)
);
CREATE OR REPLACE FUNCTION desk.fadm_intake_rule_digest() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
BEGIN   -- domain-separated, length-prefixed digest of the rule row
  NEW.row_sha256 := sha256(convert_to('desk.intake_rule.v1|' || length(NEW.rule) || ':' || NEW.rule || '|' || length(NEW.note) || ':' || NEW.note || '|' || to_char(NEW.since AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US'), 'UTF8'));
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS intake_rule_dg ON desk.fadm_intake_rule;
CREATE TRIGGER intake_rule_dg BEFORE INSERT ON desk.fadm_intake_rule FOR EACH ROW EXECUTE FUNCTION desk.fadm_intake_rule_digest();
DROP TRIGGER IF EXISTS intake_rule_ro ON desk.fadm_intake_rule;
CREATE TRIGGER intake_rule_ro BEFORE UPDATE OR DELETE ON desk.fadm_intake_rule FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS intake_rule_tr ON desk.fadm_intake_rule;
CREATE TRIGGER intake_rule_tr BEFORE TRUNCATE ON desk.fadm_intake_rule FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();
ALTER TABLE desk.fadm_intake_rule ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_intake_rule FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_intake_rule FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_intake_rule' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_intake_rule FOR ALL USING (false) WITH CHECK (false);
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN REVOKE ALL ON desk.fadm_intake_rule FROM anon; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN REVOKE ALL ON desk.fadm_intake_rule FROM authenticated; END IF;
END $p$;
INSERT INTO desk.fadm_intake_rule (rule, note) VALUES ('money_only', 'Only money matters go to Executive Command; every other reason stays with the employees.') ON CONFLICT (rule) DO NOTHING;

CREATE OR REPLACE FUNCTION desk.fadm_intake_rule_at(p_at timestamptz) RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT (SELECT rule FROM desk.fadm_intake_rule WHERE since <= p_at ORDER BY since DESC, id DESC LIMIT 1)   -- AS-OF: which rule stood at that time (null before the first rule)
$f$;

-- 2) THE ROUTE: the registry is the ONE source ------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_intake_route(p_reason text) RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT (SELECT CASE WHEN money THEN 'executive_command' ELSE 'staff' END FROM desk.fadm_escalation_reason WHERE word = p_reason)
$f$;

-- 3) THE STAFF DOOR AND THE COUNTS DOOR, re-created from their OWN installed source, only the named lines replaced (fail closed) --------------------------------------------------------------------------
DO $d$ DECLARE fn regprocedure; src text; a1 text; b1 text; a2 text; b2 text; a3 text; b3 text; a4 text; b4 text; a5 text; b5 text;
BEGIN
  fn := 'desk.fadm_escalation_create(uuid,text,text,text,text,text,text,text,text)'::regprocedure; src := pg_get_functiondef(fn);
  IF position('fadm_intake_route' IN src) = 0 THEN
    a1 := $q$INSERT INTO desk.fadm_escalation_outbox (case_id, payload) VALUES (c.id, pay);$q$;
    b1 := $q$IF desk.fadm_intake_route(p_reason) = 'executive_command' THEN INSERT INTO desk.fadm_escalation_outbox (case_id, payload) VALUES (c.id, pay); ELSE INSERT INTO desk.fadm_ledger (actor, kind, detail) VALUES (p_owner, 'escalation.kept', jsonb_build_object('case_no', c.case_no, 'reason', c.reason)); END IF;$q$;
    a2 := $q$INSERT INTO desk.fadm_escalation_event (case_id, kind, actor) VALUES (c.id, 'queued', p_owner);$q$;
    b2 := $q$IF desk.fadm_intake_route(p_reason) = 'executive_command' THEN INSERT INTO desk.fadm_escalation_event (case_id, kind, actor) VALUES (c.id, 'queued', p_owner); END IF;$q$;
    a3 := $q$RETURN jsonb_build_object('case_no', c.case_no, 'status', 'queued', 'duplicate', false);$q$;
    b3 := $q$RETURN jsonb_build_object('case_no', c.case_no, 'status', CASE WHEN desk.fadm_intake_route(p_reason) = 'executive_command' THEN 'queued' ELSE 'created' END, 'route', desk.fadm_intake_route(p_reason), 'duplicate', false);$q$;
    IF (length(src) - length(replace(src, a1, ''))) / length(a1) <> 1 OR (length(src) - length(replace(src, a2, ''))) / length(a2) <> 1 OR (length(src) - length(replace(src, a3, ''))) / length(a3) <> 1 THEN
      RAISE EXCEPTION 'AD67: % does not carry the text that was read (schema-first); nothing changed', fn USING ERRCODE = 'P0C01';
    END IF;
    EXECUTE replace(replace(replace(src, a1, b1), a2, b2), a3, b3);
  END IF;
  -- the same door takes an advisory lock per request id (own guard, so a file already installed is upgraded too)
  fn := 'desk.fadm_escalation_create(uuid,text,text,text,text,text,text,text,text)'::regprocedure; src := pg_get_functiondef(fn);
  IF position($q$pg_advisory_xact_lock(hashtext('desk.fadm_escalation_create:'$q$ IN src) = 0 THEN
    a5 := $q$-- idempotent: the same request id is the same case$q$;
    b5 := $q$PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_escalation_create:' || p_request_id));   -- two calls with the same request id wait for each other, so one case and one ledger line$q$ || E'\n  ' || a5;
    IF (length(src) - length(replace(src, a5, ''))) / length(a5) <> 1 THEN
      RAISE EXCEPTION 'AD67: % does not carry the text that was read (schema-first); nothing changed', fn USING ERRCODE = 'P0C01';
    END IF;
    EXECUTE replace(src, a5, b5);
  END IF;
  fn := 'desk.fadm_bridge_counts(text,bytea,text,timestamptz)'::regprocedure; src := pg_get_functiondef(fn);
  IF position('fadm_escalation_reason er_' IN src) = 0 THEN
    a4 := $q$AND case_no NOT IN (SELECT case_no FROM desk.fadm_bridge_test_case) GROUP BY priority) x;$q$;
    b4 := $q$AND case_no NOT IN (SELECT case_no FROM desk.fadm_bridge_test_case) AND EXISTS (SELECT 1 FROM desk.fadm_escalation_reason er_ WHERE er_.word = desk.fadm_escalation.reason AND er_.money) GROUP BY priority) x;$q$;
    IF (length(src) - length(replace(src, a4, ''))) / length(a4) <> 1 THEN
      RAISE EXCEPTION 'AD67: % does not carry the text that was read (schema-first); nothing changed', fn USING ERRCODE = 'P0C01';
    END IF;
    EXECUTE replace(src, a4, b4);
  END IF;
END $d$;

-- 4) TABLE LAW: no hand-over row for a staff-route case made after the rule ---------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_intake_outbox_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE r text; made timestamptz; since timestamptz;
BEGIN
  SELECT desk.fadm_intake_route(e.reason), e.created_at INTO r, made FROM desk.fadm_escalation e WHERE e.id = NEW.case_id;
  SELECT i.since INTO since FROM desk.fadm_intake_rule i WHERE i.rule = 'money_only';
  IF since IS NOT NULL AND made >= since AND r = 'staff' THEN
    RAISE EXCEPTION 'AD67: a case that stays with the employees is never handed over to Executive Command' USING ERRCODE = 'P0C02';
  END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_intake_outbox_guard ON desk.fadm_escalation_outbox;
CREATE TRIGGER fadm_intake_outbox_guard BEFORE INSERT ON desk.fadm_escalation_outbox FOR EACH ROW EXECUTE FUNCTION desk.fadm_intake_outbox_guard();

-- 5) READ DOOR AND SELF-AUDIT --------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_intake_status(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE sent int; kept int; since timestamptz;
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  SELECT i.since INTO since FROM desk.fadm_intake_rule i WHERE i.rule = 'money_only';
  SELECT count(*) FILTER (WHERE r.money), count(*) FILTER (WHERE NOT r.money) INTO sent, kept
    FROM desk.fadm_escalation e JOIN desk.fadm_escalation_reason r ON r.word = e.reason
   WHERE e.created_at > clock_timestamp() - interval '24 hours' AND e.company_ref NOT LIKE 'TEST-%' AND e.case_no NOT IN (SELECT case_no FROM desk.fadm_bridge_test_case);
  RETURN jsonb_build_object('why', 'ok', 'rule', 'money_only', 'since', since, 'last_24h', jsonb_build_object('sent_to_executive_command', sent, 'kept_by_staff', kept,
    'kept_percent', CASE WHEN sent + kept = 0 THEN NULL ELSE round(100.0 * kept / (sent + kept))::int END),
    'by_reason', COALESCE((SELECT jsonb_agg(jsonb_build_object('word', x.word, 'label', x.label, 'route', x.route, 'n', x.n) ORDER BY x.n DESC, x.word) FROM (
        SELECT r.word, r.label, CASE WHEN r.money THEN 'executive_command' ELSE 'staff' END AS route, count(*) AS n
          FROM desk.fadm_escalation e JOIN desk.fadm_escalation_reason r ON r.word = e.reason
         WHERE e.created_at > clock_timestamp() - interval '24 hours' AND e.company_ref NOT LIKE 'TEST-%' AND e.case_no NOT IN (SELECT case_no FROM desk.fadm_bridge_test_case) GROUP BY r.word, r.label, r.money) x), '[]'::jsonb));
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_intake_verify() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT jsonb_build_object(
    'violations', (SELECT count(*) FROM desk.fadm_escalation e, desk.fadm_intake_rule i WHERE i.rule = 'money_only' AND e.created_at >= i.since AND desk.fadm_intake_route(e.reason) = 'staff'
                    AND (EXISTS (SELECT 1 FROM desk.fadm_escalation_outbox o WHERE o.case_id = e.id) OR EXISTS (SELECT 1 FROM desk.fadm_escalation_event v WHERE v.case_id = e.id AND v.kind = 'queued'))),
    'legacy',     (SELECT count(*) FROM desk.fadm_escalation e, desk.fadm_intake_rule i WHERE i.rule = 'money_only' AND e.created_at < i.since AND desk.fadm_intake_route(e.reason) = 'staff'
                    AND EXISTS (SELECT 1 FROM desk.fadm_escalation_outbox o WHERE o.case_id = e.id)),
    'rule_row_ok', (SELECT count(*) = 1 FROM desk.fadm_intake_rule i WHERE i.rule = 'money_only' AND i.row_sha256 = sha256(convert_to('desk.intake_rule.v1|' || length(i.rule) || ':' || i.rule || '|' || length(i.note) || ':' || i.note || '|' || to_char(i.since AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US'), 'UTF8'))))
$f$;
REVOKE ALL ON FUNCTION desk.fadm_intake_rule_at(timestamptz), desk.fadm_intake_route(text), desk.fadm_intake_status(uuid), desk.fadm_intake_verify(), desk.fadm_intake_outbox_guard(), desk.fadm_intake_rule_digest() FROM PUBLIC;
DO $g$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN GRANT EXECUTE ON FUNCTION desk.fadm_intake_status(uuid) TO desk_app; END IF;
END $g$;

-- SELFTEST (rolled back; P0C0F = success) -------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad67_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD67 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; o2 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  k text := 'bridge-key-67'; fp bytea := sha256(convert_to('fp67-' || sfx, 'UTF8')); r jsonb; r2 jsonb; ok boolean; cid bigint; s0 jsonb; s1 jsonb;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o67-' || sfx || '@selftest.invalid', 'AD67 Owner', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a67-' || sfx || '@selftest.invalid', 'AD67 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  -- the rule record and the route
  PERFORM pg_temp.ad67_ok((SELECT count(*) = 1 FROM desk.fadm_intake_rule WHERE rule = 'money_only') AND desk.fadm_intake_rule_at(clock_timestamp()) = 'money_only' AND desk.fadm_intake_rule_at('2000-01-01') IS NULL, 'the rule is recorded once and the as-of read knows it');
  PERFORM pg_temp.ad67_ok(desk.fadm_intake_route('suspended') = 'executive_command' AND desk.fadm_intake_route('payment_dispute') = 'executive_command' AND desk.fadm_intake_route('features_missing') = 'staff' AND desk.fadm_intake_route('mail_not_delivered') = 'staff' AND desk.fadm_intake_route('bogus_word') IS NULL, 'the route follows the registry money flag');
  ok := false; BEGIN UPDATE desk.fadm_intake_rule SET note = 'changed note for the rule row'; EXCEPTION WHEN OTHERS THEN ok := true; END;
  PERFORM pg_temp.ad67_ok(ok, 'the rule row cannot be edited');
  ok := false; BEGIN DELETE FROM desk.fadm_intake_rule; EXCEPTION WHEN OTHERS THEN ok := true; END;
  PERFORM pg_temp.ad67_ok(ok, 'the rule row cannot be deleted');
  ok := false; BEGIN INSERT INTO desk.fadm_intake_rule (rule, note) VALUES ('money_only', 'a second row of the same rule'); EXCEPTION WHEN unique_violation THEN ok := true; END;
  PERFORM pg_temp.ad67_ok(ok, 'the rule exists once only');
  -- a money case is handed over
  r := desk.fadm_escalation_create(o2, 'rq67m001' || substr(sfx, 1, 14), 'co67-m-' || substr(sfx, 1, 8), 'suspended', 'normal', 'none', '', NULL, '');
  PERFORM pg_temp.ad67_ok(r ->> 'status' = 'queued' AND r ->> 'route' = 'executive_command' AND r ->> 'case_no' IS NOT NULL, 'a money case is queued to Executive Command');
  SELECT id INTO cid FROM desk.fadm_escalation WHERE case_no = r ->> 'case_no';
  PERFORM pg_temp.ad67_ok(EXISTS (SELECT 1 FROM desk.fadm_escalation_outbox WHERE case_id = cid) AND EXISTS (SELECT 1 FROM desk.fadm_escalation_event WHERE case_id = cid AND kind = 'queued'), 'a money case has its hand-over row and queued event');
  -- a non-money case stays with the employees
  r := desk.fadm_escalation_create(o2, 'rq67s001' || substr(sfx, 1, 14), 'co67-s-' || substr(sfx, 1, 8), 'features_missing', 'normal', 'none', '', NULL, '');
  PERFORM pg_temp.ad67_ok(r ->> 'status' = 'created' AND r ->> 'route' = 'staff' AND r ->> 'case_no' IS NOT NULL, 'a staff case is a real numbered case with status created');
  SELECT id INTO cid FROM desk.fadm_escalation WHERE case_no = r ->> 'case_no';
  PERFORM pg_temp.ad67_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_escalation_outbox WHERE case_id = cid) AND NOT EXISTS (SELECT 1 FROM desk.fadm_escalation_event WHERE case_id = cid AND kind = 'queued') AND EXISTS (SELECT 1 FROM desk.fadm_escalation_event WHERE case_id = cid AND kind = 'created'), 'a staff case has no hand-over row and no queued event');
  PERFORM pg_temp.ad67_ok((SELECT count(*) = 1 FROM desk.fadm_ledger WHERE kind = 'escalation.kept' AND detail ->> 'case_no' = r ->> 'case_no' AND detail ->> 'reason' = 'features_missing' AND NOT (detail ? 'company_ref') AND NOT (detail ? 'note')), 'one ledger line says the case stayed with staff, without company or note');
  r2 := desk.fadm_escalation_create(o2, 'rq67s001' || substr(sfx, 1, 14), 'co67-s-' || substr(sfx, 1, 8), 'features_missing', 'normal', 'none', '', NULL, '');
  PERFORM pg_temp.ad67_ok((r2 ->> 'duplicate')::boolean AND r2 ->> 'case_no' = r ->> 'case_no' AND (SELECT count(*) = 1 FROM desk.fadm_ledger WHERE kind = 'escalation.kept' AND detail ->> 'case_no' = r ->> 'case_no'), 'the same request id is the same case and writes no second line');
  -- the table law
  ok := false; BEGIN INSERT INTO desk.fadm_escalation_outbox (case_id, payload) VALUES (cid, '{}'::jsonb); EXCEPTION WHEN SQLSTATE 'P0C02' THEN ok := true; END;
  PERFORM pg_temp.ad67_ok(ok, 'a hand-over row for a staff case is refused by the table law');
  BEGIN INSERT INTO desk.fadm_escalation_outbox (case_id, payload) VALUES (cid, '{"again":true}'::jsonb); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN SQLSTATE 'P0C02' THEN NULL; END;
  PERFORM pg_temp.ad67_ok(pg_get_functiondef('desk.fadm_escalation_create(uuid,text,text,text,text,text,text,text,text)'::regprocedure) LIKE '%pg_advisory_xact_lock(hashtext(''desk.fadm_escalation_create:''%', 'the staff door waits for a twin call with the same request id (advisory lock)');
  -- unknown word and refund word still refused
  PERFORM pg_temp.ad67_ok(desk.fadm_escalation_create(o2, 'rq67x001' || substr(sfx, 1, 14), 'co67-x-' || substr(sfx, 1, 8), 'bogus_word', 'normal', 'none', '', NULL, '') IS NULL, 'an unknown word is still refused');
  PERFORM pg_temp.ad67_ok(desk.fadm_escalation_create(o2, 'rq67x002' || substr(sfx, 1, 14), 'co67-y-' || substr(sfx, 1, 8), 'suspended', 'normal', 'none', '', NULL, 'please give a refund') IS NULL, 'the note guard is unchanged');   -- no-money-gate-ok
  -- TEST- company: counted nowhere
  s0 := desk.fadm_intake_status(o2);
  r := desk.fadm_escalation_create(o2, 'rq67t001' || substr(sfx, 1, 14), 'TEST-67-' || substr(sfx, 1, 8), 'suspended', 'normal', 'none', '', NULL, '');
  s1 := desk.fadm_intake_status(o2);
  PERFORM pg_temp.ad67_ok(r ->> 'case_no' IS NOT NULL AND s0 -> 'last_24h' = s1 -> 'last_24h', 'a TEST- case does not change the status counts');
  -- the status door
  PERFORM pg_temp.ad67_ok(desk.fadm_intake_status(gen_random_uuid()) ->> 'why' = 'not_staff', 'a stranger gets nothing from the status door');
  PERFORM pg_temp.ad67_ok(s1 ->> 'why' = 'ok' AND (s1 #>> '{last_24h,sent_to_executive_command}')::int >= 1 AND (s1 #>> '{last_24h,kept_by_staff}')::int >= 1 AND (s1 #>> '{last_24h,kept_percent}')::int BETWEEN 1 AND 99 AND jsonb_typeof(s1 -> 'by_reason') = 'array' AND s1::text NOT LIKE '%company%', 'staff read sent, kept, the share and the reasons, no company');
  -- the self-audit
  r := desk.fadm_intake_verify();
  PERFORM pg_temp.ad67_ok((r ->> 'violations')::int = 0 AND (r ->> 'rule_row_ok')::boolean, 'the self-audit finds no leak and the rule row recomputes');
  -- the counts door sees only money cases
  PERFORM pg_temp.ad67_ok(desk.fadm_bridge_key_register(o, k, fp) ->> 'why' = 'ok' AND desk.fadm_bridge_lease_open(o, 60, fp, sha256(convert_to('t67-' || sfx, 'UTF8'))) ->> 'why' = 'ok', 'a window is opened for the counts test');
  r := desk.fadm_bridge_counts('glance', sha256(convert_to('nc67' || sfx, 'UTF8')), k, clock_timestamp());
  PERFORM pg_temp.ad67_ok(r ->> 'why' = 'ok' AND r ? 'escalations_24h' AND pg_get_functiondef('desk.fadm_bridge_counts(text,bytea,text,timestamptz)'::regprocedure) LIKE '%er_.money%', 'the counts door still answers and counts money cases only');
  RAISE EXCEPTION 'AD67 selftest passed, rolling back' USING ERRCODE = 'P0C0F';
EXCEPTION WHEN SQLSTATE 'P0C0F' THEN RAISE NOTICE 'AD67 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
