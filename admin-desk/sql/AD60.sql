-- AD60 = AD01..AD59 CARRIED FORWARD (builds on AD01 desk.fadm_owner and the Desk ledger, AD02 role fixed once created + status + fadm_audit + fadm_ledger_kind, AD09 fadm_runbook_staff, AD50 passkey_take_touch, AD53 bridge_append_only + p_bridge_none, AD54 bridge_mth / bridge_path / bridge_inclusion_verify).
-- AD60 (phase BL-29CC1-EXECWORD, SIDE: ADMIN DESK, name RESOLUTION HUB; his word 4 Dec 2026: write the hierarchy in code in detail so the future is bullet proof, world advanced SQL, Rule 52 hybrid): THE STAFF HIERARCHY OF THE HUB.
-- =====================================================================================================================================================================================================
-- THREE LEVELS, ONE LINE OF COMMAND (checklist LV-1..LV-26, docs/claude/anexomail-command-center/admin-desk/LV-BL-29CC1-EXECWORD-FEATURE-CHECKLIST-04DEC.md):
--   executive (rank 1)       the daily staff member: works the cases of his own queue, answers, notes, hands over, escalates to Executive Command, READS the Bridge screen. No settings, no security.
--   executive_lead (rank 2)  a senior staff member: everything of rank 1 + sees every queue, assigns cases, reads reports. No security.
--   chairman (rank 3)        ONE person: everything of rank 1 and 2 + the Security Vault, the Bridge window, creating and removing staff, setting levels, the key ceremony.
-- WHAT IT ADDS:
--   1) desk.fadm_level: the closed registry of the three levels (word, rank, label, base role, SHA-256 row digest). Append-only, forced RLS.
--   2) desk.fadm_level_right: the closed registry of rights, each with the LOWEST rank that holds it. A level holds every right of the levels under it (hierarchical RBAC, total order), so a right is written once.
--   3) desk.fadm_level_grant: the append-only, SHA-256 hash-chained record of every level change (who, which level, by whom, why, the touch digest). The level of a member is his newest row; with no row it is derived
--      from his fixed role (owner = chairman, agent = executive), so nobody is ever without a level and nothing has to be seeded.
--   4) Table laws by trigger (static separation of duty): the chairman level is only for the owner role and the two staff levels only for the agent role; only the active chairman grants; nobody grants himself;
--      a level row can never be edited, deleted or truncated.
--   5) Doors: fadm_level_of (with AS-OF history), fadm_level_can (the ONE question every later screen asks), fadm_level_me, fadm_level_matrix, fadm_level_roster, fadm_level_review (90 day access review),
--      fadm_level_set (raw, installer only) and fadm_level_set_touch (the app door: burns ONE fresh hardware passkey touch), fadm_level_verify, fadm_level_root + fadm_level_proof (RFC 9162 Merkle root and inclusion proof).
-- SCHEMA-FIRST: read before writing: AD01 (desk.fadm_owner, role owner or agent, fadm_ledger with its chain trigger), AD02 (role is fixed once created, status invited / active / suspended / left, active follows status,
--   fadm_audit, fadm_ledger_kind with severity info / notice / high), AD09 (fadm_runbook_staff = any active member), AD50 (fadm_passkey_touch, passkey_take_touch: 55 s, once), AD53 (bridge_append_only, policy p_bridge_none),
--   AD54 (bridge_mth, bridge_path, bridge_inclusion_verify of RFC 9162), AD56 (the touch wrapper pattern: raw door for the installer, _touch door for the app role), AD59 (registry with digest trigger).
-- ADVANCE-RESEARCH: [BL-29CC1-EXECWORD] docs/claude/anexomail-command-center/admin-desk/LV-BL-29CC1-EXECWORD-FEATURE-CHECKLIST-04DEC.md (NIST RBAC, ANSI INCITS 359: core RBAC, hierarchical RBAC = a partial order
--   where a user gets permissions only through assigned or inherited roles, static separation of duty = relations among roles with respect to user assignments; role best practices of a large identity platform: least privilege,
--   few privileged assignments, recurring access reviews, strong sign-in for privileged changes; standard staff roles of a large help desk: agent, admin = agent with more, ONE account owner).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD60-check.sql
-- WHAT IT NEVER DOES: it never changes fadm_owner.role (fixed by AD02), never edits or deletes a grant, never lets staff grant, never makes a second chairman, never touches a case, a key, the founder side or the awam database.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). The Desk app role gets the read doors and the _touch door only. PUBLIC, anon and authenticated have nothing.
-- RULE 52 COMBO: S=yes M=N/A L=yes (every answer of these doors leaves the Hub inside the envelope signed by Ed25519 AND ML-DSA-65 and is shown only after the browser kernel checked both; every change is a hash-chained ledger line).
-- CLOSED OUTCOME WORDS: ok, not_staff, not_chairman, bad_input, no_such_member, no_change, no_fresh_touch, rate_limited.
DO $pf$ BEGIN
  IF to_regclass('desk.fadm_owner') IS NULL OR to_regclass('desk.fadm_ledger_kind') IS NULL OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL OR to_regprocedure('desk.passkey_take_touch(uuid,bigint)') IS NULL
     OR to_regprocedure('desk.bridge_append_only()') IS NULL OR to_regprocedure('desk.bridge_mth(bytea[])') IS NULL OR to_regprocedure('desk.bridge_path(integer,bytea[])') IS NULL
     OR to_regprocedure('desk.bridge_inclusion_verify(bytea,bigint,bigint,jsonb,bytea)') IS NULL OR to_regprocedure('desk.fadm_runbook_staff(uuid)') IS NULL THEN
    RAISE EXCEPTION 'AD60 needs AD01, AD02, AD09, AD50, AD53 and AD54 first' USING ERRCODE = 'P0C00';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('level.set',     'high',   'BL-29CC1-EXECWORD AD60: the chairman changed the level of a staff member (from, to, grant number; never a name)'),
  ('level.refused', 'notice', 'BL-29CC1-EXECWORD AD60: a level change was refused (closed word only)')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE LEVELS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_level (
  word       text PRIMARY KEY CHECK (word ~ '^[a-z][a-z_]{2,29}$'),
  rank       smallint NOT NULL UNIQUE CHECK (rank BETWEEN 1 AND 9),          -- a total order: no two levels share a rank
  label      text NOT NULL CHECK (length(label) BETWEEN 3 AND 40),
  base_role  text NOT NULL CHECK (base_role IN ('owner', 'agent')),          -- static separation of duty: which fixed role may hold this level
  since      text NOT NULL CHECK (since ~ '^AD[0-9]{2,3}$'),
  row_sha256 bytea NOT NULL CHECK (octet_length(row_sha256) = 32),
  at         timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE OR REPLACE FUNCTION desk.fadm_level_digest() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
BEGIN   -- domain-separated, length-prefixed content digest
  NEW.row_sha256 := sha256(convert_to('desk.level.v1|' || length(NEW.word) || ':' || NEW.word || '|' || NEW.rank::text || '|' || length(NEW.label) || ':' || NEW.label || '|' || NEW.base_role || '|' || NEW.since, 'UTF8'));
  RETURN NEW;
END $f$;
-- 2) THE RIGHTS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_level_right (
  word       text PRIMARY KEY CHECK (word ~ '^[a-z]+(\.[a-z_]+){1,2}$' AND length(word) <= 40),
  min_rank   smallint NOT NULL REFERENCES desk.fadm_level (rank),            -- the LOWEST rank that holds the right; every higher rank inherits it
  note       text NOT NULL CHECK (length(note) BETWEEN 3 AND 120),
  since      text NOT NULL CHECK (since ~ '^AD[0-9]{2,3}$'),
  row_sha256 bytea NOT NULL CHECK (octet_length(row_sha256) = 32),
  at         timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE OR REPLACE FUNCTION desk.fadm_level_right_digest() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
BEGIN
  NEW.row_sha256 := sha256(convert_to('desk.level_right.v1|' || length(NEW.word) || ':' || NEW.word || '|' || NEW.min_rank::text || '|' || length(NEW.note) || ':' || NEW.note || '|' || NEW.since, 'UTF8'));
  RETURN NEW;
END $f$;
-- 3) THE GRANT RECORD (append-only, hash-chained) -----------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_level_grant (
  seq        bigint PRIMARY KEY CHECK (seq >= 1),
  member     uuid NOT NULL REFERENCES desk.fadm_owner (id),
  level      text NOT NULL REFERENCES desk.fadm_level (word),
  granted_by uuid NOT NULL REFERENCES desk.fadm_owner (id),
  reason     text NOT NULL CHECK (length(reason) BETWEEN 3 AND 200 AND reason !~ '[[:cntrl:]]'),
  touch_hash bytea NOT NULL CHECK (octet_length(touch_hash) = 32),
  at         timestamptz NOT NULL DEFAULT clock_timestamp(),
  prev_hash  bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  hash       bytea NOT NULL UNIQUE CHECK (octet_length(hash) = 32),
  CHECK (member <> granted_by)                                              -- nobody grants himself
);
CREATE INDEX IF NOT EXISTS fadm_level_grant_member ON desk.fadm_level_grant (member, seq DESC);
CREATE OR REPLACE FUNCTION desk.fadm_level_grant_hash(p_prev bytea, p_seq bigint, p_member uuid, p_level text, p_by uuid, p_reason text, p_touch bytea, p_at timestamptz) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || convert_to('desk.level_grant.v1|' || p_seq::text || '|' || p_member::text || '|' || length(p_level) || ':' || p_level || '|' || p_by::text || '|' || length(p_reason) || ':' || p_reason || '|'
                                     || encode(p_touch, 'hex') || '|' || (extract(epoch FROM p_at) * 1000000)::bigint::text, 'UTF8'));
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_level_grant_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE lv desk.fadm_level; m desk.fadm_owner; g desk.fadm_owner; p bytea; n bigint;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_level_grant'));          -- one writer at a time: the chain can never fork
  SELECT * INTO lv FROM desk.fadm_level WHERE word = NEW.level;
  SELECT * INTO m FROM desk.fadm_owner WHERE id = NEW.member;
  SELECT * INTO g FROM desk.fadm_owner WHERE id = NEW.granted_by;
  IF lv.word IS NULL OR m.id IS NULL OR g.id IS NULL THEN RAISE EXCEPTION 'level grant: unknown level or member' USING ERRCODE = 'check_violation'; END IF;
  IF m.role <> lv.base_role THEN RAISE EXCEPTION 'level grant: the level % is not for the role %', lv.word, m.role USING ERRCODE = 'check_violation'; END IF;   -- static separation of duty
  IF g.role <> 'owner' OR g.status <> 'active' OR NOT g.active THEN RAISE EXCEPTION 'level grant: only the active chairman grants a level' USING ERRCODE = 'check_violation'; END IF;
  IF m.status = 'left' THEN RAISE EXCEPTION 'level grant: this member has left' USING ERRCODE = 'check_violation'; END IF;
  SELECT seq, hash INTO n, p FROM desk.fadm_level_grant ORDER BY seq DESC LIMIT 1;
  NEW.seq := coalesce(n, 0) + 1; NEW.prev_hash := coalesce(p, sha256(convert_to('desk.level_grant.genesis.v1', 'UTF8'))); NEW.at := clock_timestamp();
  NEW.hash := desk.fadm_level_grant_hash(NEW.prev_hash, NEW.seq, NEW.member, NEW.level, NEW.granted_by, NEW.reason, NEW.touch_hash, NEW.at);
  RETURN NEW;
END $f$;

DO $tg$
DECLARE t text;
BEGIN
  DROP TRIGGER IF EXISTS level_dg ON desk.fadm_level;             CREATE TRIGGER level_dg BEFORE INSERT ON desk.fadm_level FOR EACH ROW EXECUTE FUNCTION desk.fadm_level_digest();
  DROP TRIGGER IF EXISTS level_right_dg ON desk.fadm_level_right; CREATE TRIGGER level_right_dg BEFORE INSERT ON desk.fadm_level_right FOR EACH ROW EXECUTE FUNCTION desk.fadm_level_right_digest();
  DROP TRIGGER IF EXISTS level_grant_ch ON desk.fadm_level_grant; CREATE TRIGGER level_grant_ch BEFORE INSERT ON desk.fadm_level_grant FOR EACH ROW EXECUTE FUNCTION desk.fadm_level_grant_chain();
  FOREACH t IN ARRAY ARRAY['fadm_level', 'fadm_level_right', 'fadm_level_grant'] LOOP   -- APPEND-ONLY: no edit, no delete, no truncate; forced RLS; nobody but the installer reads the tables
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON desk.%I', t || '_ro', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON desk.%I FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only()', t || '_ro', t);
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
ALTER TABLE desk.fadm_level FORCE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_level_right FORCE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_level_grant FORCE ROW LEVEL SECURITY;

INSERT INTO desk.fadm_level (word, rank, label, base_role, since, row_sha256) VALUES
  ('executive',      1, 'Executive',      'agent', 'AD60', '\x00'),
  ('executive_lead', 2, 'Executive Lead', 'agent', 'AD60', '\x00'),
  ('chairman',       3, 'Chairman',       'owner', 'AD60', '\x00')
ON CONFLICT (word) DO NOTHING;
INSERT INTO desk.fadm_level_right (word, min_rank, note, since, row_sha256) VALUES
  ('case.work',      1, 'Work the cases of his own queue',                     'AD60', '\x00'),
  ('case.reply',     1, 'Answer a customer',                                   'AD60', '\x00'),
  ('case.note',      1, 'Write an internal note',                              'AD60', '\x00'),
  ('case.handover',  1, 'Hand a case over to a colleague',                     'AD60', '\x00'),
  ('escalate.send',  1, 'Escalate a money matter to Executive Command',        'AD60', '\x00'),
  ('bridge.read',    1, 'Read the Bridge screen',                              'AD60', '\x00'),
  ('queue.all',      2, 'See every queue',                                     'AD60', '\x00'),
  ('case.assign',    2, 'Assign a case to a staff member',                     'AD60', '\x00'),
  ('report.read',    2, 'Read the reports',                                    'AD60', '\x00'),
  ('vault.open',     3, 'Open the Security Vault',                             'AD60', '\x00'),
  ('bridge.window',  3, 'Open and close the Bridge window',                    'AD60', '\x00'),
  ('staff.manage',   3, 'Create and remove staff members',                     'AD60', '\x00'),
  ('level.set',      3, 'Set the level of a staff member',                     'AD60', '\x00'),
  ('key.ceremony',   3, 'Compare and register the Bridge keys',                'AD60', '\x00')
ON CONFLICT (word) DO NOTHING;

-- 4) THE QUESTIONS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the level of a member now, or AS OF a past moment (bitemporal read): the newest grant at or before that moment, else the level his fixed role gives him
CREATE OR REPLACE FUNCTION desk.fadm_level_of(p_member uuid, p_as_of timestamptz DEFAULT NULL) RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT coalesce((SELECT g.level FROM desk.fadm_level_grant g WHERE g.member = o.id AND g.at <= coalesce(p_as_of, clock_timestamp()) ORDER BY g.seq DESC LIMIT 1),
                  CASE o.role WHEN 'owner' THEN 'chairman' ELSE 'executive' END)
  FROM desk.fadm_owner o WHERE o.id = p_member;
$f$;
-- THE ONE QUESTION every door and every later screen asks: may this member do this? Fail closed: unknown member, inactive member or unknown right = false.
CREATE OR REPLACE FUNCTION desk.fadm_level_can(p_member uuid, p_right text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT coalesce((SELECT l.rank >= r.min_rank FROM desk.fadm_owner o JOIN desk.fadm_level l ON l.word = desk.fadm_level_of(o.id) JOIN desk.fadm_level_right r ON r.word = p_right
                   WHERE o.id = p_member AND o.active AND o.status = 'active'), false);
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_level_me(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE l desk.fadm_level;
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  SELECT * INTO l FROM desk.fadm_level WHERE word = desk.fadm_level_of(p_actor);
  RETURN jsonb_build_object('why', 'ok', 'level', l.word, 'label', l.label, 'rank', l.rank,
    'rights', (SELECT coalesce(jsonb_agg(r.word ORDER BY r.min_rank, r.word), '[]'::jsonb) FROM desk.fadm_level_right r WHERE r.min_rank <= l.rank));
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_level_matrix(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT desk.fadm_runbook_staff(p_actor) THEN RETURN jsonb_build_object('why', 'not_staff'); END IF;
  RETURN jsonb_build_object('why', 'ok',
    'levels', (SELECT jsonb_agg(jsonb_build_object('level', l.word, 'label', l.label, 'rank', l.rank) ORDER BY l.rank) FROM desk.fadm_level l),
    'rights', (SELECT jsonb_agg(jsonb_build_object('right', r.word, 'from_rank', r.min_rank, 'note', r.note) ORDER BY r.min_rank, r.word) FROM desk.fadm_level_right r));
END $f$;
-- the chairman's list: every member with his level, since when, and who is due for the access review (a raised level older than p_days)
CREATE OR REPLACE FUNCTION desk.fadm_level_roster(p_owner uuid, p_days integer DEFAULT 90) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT desk.fadm_level_can(p_owner, 'level.set') THEN RETURN jsonb_build_object('why', 'not_chairman'); END IF;
  IF p_days IS NULL OR p_days NOT BETWEEN 1 AND 3650 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  RETURN (WITH m AS (
      SELECT o.id, o.display_name, o.status, l.word AS level, l.label, l.rank,
             (SELECT g.at FROM desk.fadm_level_grant g WHERE g.member = o.id ORDER BY g.seq DESC LIMIT 1) AS since
      FROM desk.fadm_owner o JOIN desk.fadm_level l ON l.word = desk.fadm_level_of(o.id) WHERE o.status <> 'left')
    SELECT jsonb_build_object('why', 'ok', 'review_days', p_days,
      'members', coalesce(jsonb_agg(jsonb_build_object('member', m.id, 'name', m.display_name, 'status', m.status, 'level', m.level, 'label', m.label, 'rank', m.rank, 'since', m.since,
                 'review_due', (m.rank = 2 AND m.since < clock_timestamp() - make_interval(days => p_days))) ORDER BY m.rank DESC, m.display_name), '[]'::jsonb),
      'chairmen', count(*) FILTER (WHERE m.rank = 3), 'leads', count(*) FILTER (WHERE m.rank = 2), 'executives', count(*) FILTER (WHERE m.rank = 1),
      'review_due', count(*) FILTER (WHERE m.rank = 2 AND m.since < clock_timestamp() - make_interval(days => p_days))) FROM m);
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_level_review(p_owner uuid, p_days integer DEFAULT 90) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE r jsonb := desk.fadm_level_roster(p_owner, p_days);
BEGIN
  IF r ->> 'why' <> 'ok' THEN RETURN r; END IF;
  RETURN jsonb_build_object('why', 'ok', 'review_days', p_days, 'due', (SELECT coalesce(jsonb_agg(e), '[]'::jsonb) FROM jsonb_array_elements(r -> 'members') e WHERE (e ->> 'review_due')::boolean));
END $f$;

-- 5) THE CHANGE ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- raw door (installer only; the app role never gets it): every rule, one advisory lock, a closed word for every refusal, the refusal itself is a ledger line
CREATE OR REPLACE FUNCTION desk.fadm_level_set(p_owner uuid, p_staff uuid, p_level text, p_reason text, p_touch_hash bytea) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE was text; n bigint; w text;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_level_set'));
  IF NOT desk.fadm_level_can(p_owner, 'level.set') THEN w := 'not_chairman';
  ELSIF p_staff IS NULL OR p_level IS NULL OR p_reason IS NULL OR length(btrim(p_reason)) NOT BETWEEN 3 AND 200 OR p_reason ~ '[[:cntrl:]]' OR p_touch_hash IS NULL OR octet_length(p_touch_hash) <> 32 OR p_staff = p_owner
        OR NOT EXISTS (SELECT 1 FROM desk.fadm_level WHERE word = p_level AND base_role = 'agent') THEN w := 'bad_input';       -- the chairman level is never granted: it belongs to the owner role alone
  ELSIF NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_staff AND role = 'agent' AND status IN ('invited', 'active', 'suspended')) THEN w := 'no_such_member';
  ELSIF (SELECT count(*) FROM desk.fadm_level_grant WHERE granted_by = p_owner AND at > clock_timestamp() - interval '1 minute') >= 10 THEN w := 'rate_limited';
  ELSE
    was := desk.fadm_level_of(p_staff);
    IF was = p_level THEN w := 'no_change'; END IF;
  END IF;
  IF w IS NOT NULL THEN
    IF p_owner IS NOT NULL AND EXISTS (SELECT 1 FROM desk.fadm_owner WHERE id = p_owner) THEN PERFORM desk.fadm_audit(p_owner, 'level.refused', jsonb_build_object('why', w)); END IF;
    RETURN jsonb_build_object('why', w);
  END IF;
  INSERT INTO desk.fadm_level_grant (seq, member, level, granted_by, reason, touch_hash, prev_hash, hash) VALUES (1, p_staff, p_level, p_owner, btrim(p_reason), p_touch_hash, '\x00', '\x00') RETURNING seq INTO n;
  PERFORM desk.fadm_audit(p_owner, 'level.set', jsonb_build_object('from', was, 'to', p_level, 'grant', n));
  RETURN jsonb_build_object('why', 'ok', 'level', p_level, 'was', was, 'grant', n);
END $f$;
-- the app door: ONE fresh hardware passkey touch of the chairman is burned first (AD50: 55 s, once); the touch digest is bound to this exact change
CREATE OR REPLACE FUNCTION desk.fadm_level_set_touch(p_owner uuid, p_touch bigint, p_staff uuid, p_level text, p_reason text) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT desk.fadm_level_can(p_owner, 'level.set') THEN RETURN jsonb_build_object('why', 'not_chairman'); END IF;
  IF p_touch IS NULL OR p_staff IS NULL OR p_level IS NULL THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT desk.passkey_take_touch(p_owner, p_touch) THEN RETURN jsonb_build_object('why', 'no_fresh_touch'); END IF;
  RETURN desk.fadm_level_set(p_owner, p_staff, p_level, p_reason, sha256(convert_to('level-set|' || p_touch::text || '|' || p_owner::text || '|' || p_staff::text || '|' || p_level, 'UTF8')));
END $f$;

-- 6) THE PROOFS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- self-audit: every registry digest and every link of the grant chain recomputes, the numbers have no gap, every grant still obeys the table laws
CREATE OR REPLACE FUNCTION desk.fadm_level_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE r desk.fadm_level_grant; p bytea := sha256(convert_to('desk.level_grant.genesis.v1', 'UTF8')); n bigint := 0;
BEGIN
  IF EXISTS (SELECT 1 FROM desk.fadm_level l WHERE l.row_sha256 <> sha256(convert_to('desk.level.v1|' || length(l.word) || ':' || l.word || '|' || l.rank::text || '|' || length(l.label) || ':' || l.label || '|' || l.base_role || '|' || l.since, 'UTF8'))) THEN RETURN false; END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_level_right x WHERE x.row_sha256 <> sha256(convert_to('desk.level_right.v1|' || length(x.word) || ':' || x.word || '|' || x.min_rank::text || '|' || length(x.note) || ':' || x.note || '|' || x.since, 'UTF8'))) THEN RETURN false; END IF;
  FOR r IN SELECT * FROM desk.fadm_level_grant ORDER BY seq LOOP
    n := n + 1;
    IF r.seq <> n OR r.prev_hash <> p OR r.hash <> desk.fadm_level_grant_hash(p, r.seq, r.member, r.level, r.granted_by, r.reason, r.touch_hash, r.at) THEN RETURN false; END IF;
    p := r.hash;
  END LOOP;
  RETURN NOT EXISTS (SELECT 1 FROM desk.fadm_level_grant g JOIN desk.fadm_owner o ON o.id = g.member JOIN desk.fadm_level l ON l.word = g.level WHERE o.role <> l.base_role);
END $f$;
-- RFC 9162 Merkle tree over the grant hashes: one root commits to the whole record; a proof shows one grant is inside it
CREATE OR REPLACE FUNCTION desk.fadm_level_root(p_owner uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE a bytea[];
BEGIN
  IF NOT desk.fadm_level_can(p_owner, 'level.set') THEN RETURN jsonb_build_object('why', 'not_chairman'); END IF;
  SELECT coalesce(array_agg(hash ORDER BY seq), ARRAY[]::bytea[]) INTO a FROM desk.fadm_level_grant;
  RETURN jsonb_build_object('why', 'ok', 'size', coalesce(array_length(a, 1), 0), 'root', encode(desk.bridge_mth(a), 'hex'), 'verified', desk.fadm_level_verify());
END $f$;
CREATE OR REPLACE FUNCTION desk.fadm_level_proof(p_owner uuid, p_seq bigint) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE a bytea[]; n integer; root bytea; pf jsonb; leaf bytea;
BEGIN
  IF NOT desk.fadm_level_can(p_owner, 'level.set') THEN RETURN jsonb_build_object('why', 'not_chairman'); END IF;
  SELECT coalesce(array_agg(hash ORDER BY seq), ARRAY[]::bytea[]) INTO a FROM desk.fadm_level_grant;
  n := coalesce(array_length(a, 1), 0);
  IF p_seq IS NULL OR p_seq < 1 OR p_seq > n THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  root := desk.bridge_mth(a); leaf := a[p_seq];
  SELECT coalesce(jsonb_agg(encode(x, 'hex') ORDER BY ord), '[]'::jsonb) INTO pf FROM unnest(desk.bridge_path((p_seq - 1)::integer, a)) WITH ORDINALITY AS u(x, ord);
  IF NOT desk.bridge_inclusion_verify(leaf, p_seq - 1, n, pf, root) THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;   -- the door proves its own answer before it leaves
  RETURN jsonb_build_object('why', 'ok', 'grant', p_seq, 'size', n, 'leaf', encode(leaf, 'hex'), 'path', pf, 'root', encode(root, 'hex'));
END $f$;

REVOKE ALL ON FUNCTION desk.fadm_level_digest(), desk.fadm_level_right_digest(), desk.fadm_level_grant_chain(), desk.fadm_level_grant_hash(bytea,bigint,uuid,text,uuid,text,bytea,timestamptz),
  desk.fadm_level_of(uuid,timestamptz), desk.fadm_level_can(uuid,text), desk.fadm_level_me(uuid), desk.fadm_level_matrix(uuid), desk.fadm_level_roster(uuid,integer), desk.fadm_level_review(uuid,integer),
  desk.fadm_level_set(uuid,uuid,text,text,bytea), desk.fadm_level_set_touch(uuid,bigint,uuid,text,text), desk.fadm_level_verify(), desk.fadm_level_root(uuid), desk.fadm_level_proof(uuid,bigint) FROM PUBLIC;
DO $g$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
    GRANT EXECUTE ON FUNCTION desk.fadm_level_can(uuid,text), desk.fadm_level_me(uuid), desk.fadm_level_matrix(uuid), desk.fadm_level_roster(uuid,integer), desk.fadm_level_review(uuid,integer),
      desk.fadm_level_set_touch(uuid,bigint,uuid,text,text), desk.fadm_level_verify(), desk.fadm_level_root(uuid), desk.fadm_level_proof(uuid,bigint) TO desk_app;
    REVOKE ALL ON FUNCTION desk.fadm_level_set(uuid,uuid,text,text,bytea) FROM desk_app;   -- the raw door stays with the installer: the app can only change a level through a burned touch
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN REVOKE ALL ON FUNCTION desk.fadm_level_can(uuid,text), desk.fadm_level_me(uuid), desk.fadm_level_set_touch(uuid,bigint,uuid,text,text) FROM anon; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN REVOKE ALL ON FUNCTION desk.fadm_level_can(uuid,text), desk.fadm_level_me(uuid), desk.fadm_level_set_touch(uuid,bigint,uuid,text,text) FROM authenticated; END IF;
END $g$;

-- SELFTEST (rolled back; P0C08 = success) ----------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad60_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD60 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; a1 uuid; a2 uuid; gone uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  th bytea := sha256(convert_to('t60-' || sfx, 'UTF8')); r jsonb; ok boolean; n0 bigint; l0 bigint; t0 timestamptz; i int;
BEGIN
  n0 := (SELECT count(*) FROM desk.fadm_level_grant);
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o60-' || sfx || '@selftest.invalid', 'AD60 Chairman', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a60-' || sfx || '@selftest.invalid', 'AD60 One', 'agent', NULL, true, 'active', true) RETURNING id INTO a1;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('b60-' || sfx || '@selftest.invalid', 'AD60 Two', 'agent', NULL, true, 'active', true) RETURNING id INTO a2;
  -- the registries
  PERFORM pg_temp.ad60_ok((SELECT count(*) = 3 AND count(DISTINCT rank) = 3 FROM desk.fadm_level), 'three levels, three different ranks');
  PERFORM pg_temp.ad60_ok((SELECT count(*) = 14 FROM desk.fadm_level_right), 'fourteen rights');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_verify(), 'the registries and the chain verify at the start');
  -- the derived levels: nobody is without a level
  PERFORM pg_temp.ad60_ok(desk.fadm_level_of(o) = 'chairman' AND desk.fadm_level_of(a1) = 'executive' AND desk.fadm_level_of(gen_random_uuid()) IS NULL, 'owner is chairman, a new staff member is executive, a stranger has no level');
  -- inheritance: a level holds every right of the levels under it and none above it
  PERFORM pg_temp.ad60_ok(desk.fadm_level_can(a1, 'case.work') AND desk.fadm_level_can(a1, 'bridge.read') AND desk.fadm_level_can(a1, 'escalate.send'), 'an executive holds the rank 1 rights');
  PERFORM pg_temp.ad60_ok(NOT desk.fadm_level_can(a1, 'queue.all') AND NOT desk.fadm_level_can(a1, 'report.read') AND NOT desk.fadm_level_can(a1, 'vault.open') AND NOT desk.fadm_level_can(a1, 'level.set'), 'an executive holds nothing above rank 1');
  PERFORM pg_temp.ad60_ok((SELECT bool_and(desk.fadm_level_can(o, word)) FROM desk.fadm_level_right), 'the chairman holds every right');
  PERFORM pg_temp.ad60_ok(NOT desk.fadm_level_can(a1, 'no.such_right') AND NOT desk.fadm_level_can(gen_random_uuid(), 'case.work') AND NOT desk.fadm_level_can(NULL, 'case.work'), 'an unknown right or member is refused (fail closed)');
  -- REFUSAL TESTS of the change door
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set(a1, a2, 'executive_lead', 'staff tries', th) ->> 'why' = 'not_chairman', 'a staff member cannot set a level');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set(gen_random_uuid(), a2, 'executive_lead', 'stranger tries', th) ->> 'why' = 'not_chairman', 'a stranger cannot set a level');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set(o, a1, 'chairman', 'second chairman', th) ->> 'why' = 'bad_input', 'the chairman level can never be granted');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set(o, o, 'executive_lead', 'self grant', th) ->> 'why' = 'bad_input', 'nobody sets his own level');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set(o, a1, 'director', 'unknown level', th) ->> 'why' = 'bad_input', 'an unknown level is refused');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set(o, a1, 'executive_lead', 'x', th) ->> 'why' = 'bad_input', 'a reason shorter than three letters is refused');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set(o, a1, 'executive_lead', 'good reason', '\x0102'::bytea) ->> 'why' = 'bad_input', 'a touch digest of the wrong length is refused');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set(o, gen_random_uuid(), 'executive_lead', 'nobody there', th) ->> 'why' = 'no_such_member', 'an unknown member is refused');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set(o, a1, 'executive', 'already there', th) ->> 'why' = 'no_change', 'the same level is no change');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set_touch(o, 987654321012, a1, 'executive_lead', 'no touch') ->> 'why' = 'no_fresh_touch', 'the app door refuses without a fresh hardware touch');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set_touch(a1, 1, a2, 'executive_lead', 'staff touch') ->> 'why' = 'not_chairman', 'the app door refuses a staff member before any touch is spent');
  IF desk.fadm_level_set(a1, o, 'executive_lead', 'staff lowers the chairman', th) ->> 'why' = 'ok' OR desk.fadm_level_set(a2, a1, 'executive_lead', 'staff raises staff', th) ->> 'why' = 'ok' THEN RAISE EXCEPTION 'no refusal'; END IF;
  PERFORM pg_temp.ad60_ok((SELECT count(*) = n0 FROM desk.fadm_level_grant), 'no refusal wrote a grant');
  PERFORM pg_temp.ad60_ok((SELECT count(*) >= 5 FROM desk.fadm_ledger WHERE kind = 'level.refused' AND actor IN (o, a1)), 'every refusal of a known member is a ledger line');
  -- a real promotion and a real demotion
  l0 := (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'level.set');
  r := desk.fadm_level_set(o, a1, 'executive_lead', 'Senior on the money queue', th);
  PERFORM pg_temp.ad60_ok(r ->> 'why' = 'ok' AND r ->> 'was' = 'executive' AND r ->> 'level' = 'executive_lead', 'the chairman raises a staff member');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_of(a1) = 'executive_lead' AND desk.fadm_level_can(a1, 'queue.all') AND desk.fadm_level_can(a1, 'case.assign') AND desk.fadm_level_can(a1, 'case.work'), 'the lead holds rank 2 and rank 1 rights');
  PERFORM pg_temp.ad60_ok(NOT desk.fadm_level_can(a1, 'vault.open') AND NOT desk.fadm_level_can(a1, 'bridge.window') AND NOT desk.fadm_level_can(a1, 'staff.manage') AND NOT desk.fadm_level_can(a1, 'level.set'), 'the lead holds no security right');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set(a1, a2, 'executive_lead', 'lead tries', th) ->> 'why' = 'not_chairman', 'a lead cannot raise anyone');
  PERFORM pg_temp.ad60_ok((SELECT count(*) = l0 + 1 FROM desk.fadm_ledger WHERE kind = 'level.set') AND (SELECT detail::text NOT LIKE '%AD60 One%' FROM desk.fadm_ledger WHERE kind = 'level.set' ORDER BY seq DESC LIMIT 1), 'the change is one ledger line without a name');
  -- AS-OF history
  t0 := (SELECT at - interval '1 microsecond' FROM desk.fadm_level_grant WHERE member = a1 ORDER BY seq DESC LIMIT 1);
  PERFORM pg_temp.ad60_ok(desk.fadm_level_of(a1, t0) = 'executive' AND desk.fadm_level_of(a1, clock_timestamp()) = 'executive_lead', 'as of before the change he was an executive');
  r := desk.fadm_level_set(o, a1, 'executive', 'Back to the daily queue', th);
  PERFORM pg_temp.ad60_ok(r ->> 'why' = 'ok' AND desk.fadm_level_of(a1) = 'executive' AND NOT desk.fadm_level_can(a1, 'queue.all'), 'the chairman lowers him again and the rights are gone at once');
  -- an inactive member holds nothing, whatever his level
  PERFORM desk.fadm_level_set(o, a2, 'executive_lead', 'Lead of the second shift', th);
  UPDATE desk.fadm_owner SET status = 'suspended' WHERE id = a2;
  PERFORM pg_temp.ad60_ok(desk.fadm_level_of(a2) = 'executive_lead' AND NOT desk.fadm_level_can(a2, 'case.work') AND NOT desk.fadm_level_can(a2, 'queue.all'), 'a suspended member holds no right');
  UPDATE desk.fadm_owner SET status = 'active' WHERE id = a2;
  -- TABLE LAWS: the trigger refuses what the door would also refuse (defence in depth)
  ok := false; BEGIN INSERT INTO desk.fadm_level_grant (seq, member, level, granted_by, reason, touch_hash, prev_hash, hash) VALUES (1, a1, 'chairman', o, 'direct insert', th, '\x00', '\x00'); EXCEPTION WHEN check_violation THEN ok := true; END;
  PERFORM pg_temp.ad60_ok(ok, 'the table refuses the chairman level for a staff role');
  ok := false; BEGIN INSERT INTO desk.fadm_level_grant (seq, member, level, granted_by, reason, touch_hash, prev_hash, hash) VALUES (1, o, 'executive', a1, 'direct insert', th, '\x00', '\x00'); EXCEPTION WHEN check_violation THEN ok := true; END;
  PERFORM pg_temp.ad60_ok(ok, 'the table refuses a staff level for the owner role');
  ok := false; BEGIN INSERT INTO desk.fadm_level_grant (seq, member, level, granted_by, reason, touch_hash, prev_hash, hash) VALUES (1, a2, 'executive', a1, 'direct insert', th, '\x00', '\x00'); EXCEPTION WHEN check_violation THEN ok := true; END;
  PERFORM pg_temp.ad60_ok(ok, 'the table refuses a grant that does not come from the chairman');
  ok := false; BEGIN INSERT INTO desk.fadm_level_grant (seq, member, level, granted_by, reason, touch_hash, prev_hash, hash) VALUES (1, o, 'chairman', o, 'direct insert', th, '\x00', '\x00'); EXCEPTION WHEN check_violation THEN ok := true; END;
  PERFORM pg_temp.ad60_ok(ok, 'the table refuses a self grant');
  ok := false; BEGIN UPDATE desk.fadm_level_grant SET level = 'executive_lead' WHERE member = a1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad60_ok(ok, 'a grant cannot be edited');
  ok := false; BEGIN DELETE FROM desk.fadm_level_grant WHERE member = a1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad60_ok(ok, 'a grant cannot be deleted');
  ok := false; BEGIN UPDATE desk.fadm_level SET rank = 9 WHERE word = 'executive'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad60_ok(ok, 'a level cannot be edited');
  ok := false; BEGIN DELETE FROM desk.fadm_level_right WHERE word = 'vault.open'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad60_ok(ok, 'a right cannot be deleted');
  ok := false; BEGIN INSERT INTO desk.fadm_level (word, rank, label, base_role, since, row_sha256) VALUES ('second_boss', 3, 'Second Boss', 'owner', 'AD60', '\x00'); EXCEPTION WHEN unique_violation THEN ok := true; END;
  PERFORM pg_temp.ad60_ok(ok, 'two levels can never share a rank');
  -- a member who left can never be raised
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('c60-' || sfx || '@selftest.invalid', 'AD60 Gone', 'agent', NULL, true, 'active', true) RETURNING id INTO gone;
  UPDATE desk.fadm_owner SET status = 'left' WHERE id = gone;
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set(o, gone, 'executive_lead', 'after leaving', th) ->> 'why' = 'no_such_member', 'a member who left cannot be raised');
  -- the read doors
  r := desk.fadm_level_me(a2);
  PERFORM pg_temp.ad60_ok(r ->> 'why' = 'ok' AND r ->> 'level' = 'executive_lead' AND (r ->> 'rank')::int = 2 AND jsonb_array_length(r -> 'rights') = 9 AND r::text NOT LIKE '%vault.open%', 'a lead reads his own level and nine rights');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_me(gen_random_uuid()) ->> 'why' = 'not_staff' AND desk.fadm_level_matrix(gen_random_uuid()) ->> 'why' = 'not_staff', 'a stranger reads nothing');
  r := desk.fadm_level_matrix(a1);
  PERFORM pg_temp.ad60_ok(r ->> 'why' = 'ok' AND jsonb_array_length(r -> 'levels') = 3 AND jsonb_array_length(r -> 'rights') = 14 AND r::text NOT LIKE '%sha256%', 'staff read the matrix and no digest');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_roster(a2) ->> 'why' = 'not_chairman' AND desk.fadm_level_review(a2) ->> 'why' = 'not_chairman' AND desk.fadm_level_root(a2) ->> 'why' = 'not_chairman' AND desk.fadm_level_proof(a2, 1) ->> 'why' = 'not_chairman', 'a lead cannot read the roster, the review, the root or a proof');
  r := desk.fadm_level_roster(o);
  PERFORM pg_temp.ad60_ok(r ->> 'why' = 'ok' AND (r ->> 'leads')::int >= 1 AND (r ->> 'chairmen')::int >= 1 AND r::text NOT LIKE '%selftest.invalid%' AND r::text NOT LIKE '%AD60 Gone%', 'the chairman reads the roster: no e-mail address, nobody who left');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_roster(o, 0) ->> 'why' = 'bad_input', 'a review window of zero days is refused');
  PERFORM pg_temp.ad60_ok(jsonb_array_length(desk.fadm_level_review(o, 90) -> 'due') = 0, 'a fresh lead is not due for review');
  -- the chain, the Merkle root and every inclusion proof
  PERFORM pg_temp.ad60_ok(desk.fadm_level_verify(), 'the chain verifies after the changes');
  r := desk.fadm_level_root(o);
  PERFORM pg_temp.ad60_ok(r ->> 'why' = 'ok' AND (r ->> 'size')::bigint = n0 + 3 AND (r ->> 'verified')::boolean AND length(r ->> 'root') = 64, 'the Merkle root covers every grant');
  FOR i IN 1 .. (r ->> 'size')::int LOOP
    PERFORM pg_temp.ad60_ok((desk.fadm_level_proof(o, i) ->> 'why') = 'ok' AND desk.fadm_level_proof(o, i) ->> 'root' = r ->> 'root', 'the inclusion proof of grant ' || i || ' leads to the root');
  END LOOP;
  PERFORM pg_temp.ad60_ok(desk.fadm_level_proof(o, 0) ->> 'why' = 'bad_input' AND desk.fadm_level_proof(o, (r ->> 'size')::bigint + 1) ->> 'why' = 'bad_input', 'a proof outside the record is refused');
  -- the rate limit: the eleventh change inside a minute is refused
  FOR i IN 1 .. 7 LOOP PERFORM desk.fadm_level_set(o, a1, CASE WHEN i % 2 = 1 THEN 'executive_lead' ELSE 'executive' END, 'rate test ' || i, th); END LOOP;
  PERFORM pg_temp.ad60_ok(desk.fadm_level_set(o, a1, 'executive', 'rate test eleven', th) ->> 'why' = 'rate_limited', 'the eleventh change inside a minute is refused');
  PERFORM pg_temp.ad60_ok(desk.fadm_level_verify(), 'the chain verifies at the end');
  RAISE EXCEPTION 'AD60 selftest passed, rolling back' USING ERRCODE = 'P0C08';
EXCEPTION WHEN SQLSTATE 'P0C08' THEN RAISE NOTICE 'AD60 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
