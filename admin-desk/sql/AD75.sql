-- AD75 = AD01..AD74 CARRIED FORWARD (builds on AD01 desk.fadm_owner (id, display_name, status, active), AD02 desk.fadm_audit + desk.fadm_ledger_kind, AD03 desk.fadm_append_only_guard, AD09 desk.fadm_runbook_staff, AD35 desk.merkle_* (RFC 9162 MTH, audit path, consistency proof, both verifiers), AD53 desk.bridge_append_only, AD74 desk.fadm_photo + the five photo doors + desk.fadm_photo_audit; every older file is untouched)
-- AD75 (phase BL-29CC1-D5C PART 3f COLLEAGUES' PHOTOS, SIDE: RESOLUTION HUB, his 8 Dec 2026 21:21 + 22:27 orders; REWRITTEN to world-class by his 23:46 order 'AD75 sql edit kero duniya ka advance sql phir se likho, websearch se bhi lo, rule 52 advance technology jitni bhi database main dalo'): the Team page and the case timeline show a colleague's picture next to his name; his question 'ID kahan se aaye ga': the id exists, but those two installed signed answers carry NAMES only, so the bridge from a name to a person must be provably safe.
-- THIS FILE IS PLAIN ASCII: every hidden or bidirectional character the skeleton must drop is written as an escape (so GitHub shows no hidden-Unicode warning and the file can be copied without a trap).
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist PP-21 + AD75-1..AD75-14, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   1) LOOKALIKE-PROOF NAME KEY: desk.fadm_name_skeleton(text) = the Unicode UTS #39 confusable skeleton (NFKC, default-ignorable characters removed, prototype mapping of the best-known Cyrillic / Greek / Latin lookalikes and of I | 0 1, lower case, white space collapsed, NFD). Two people whose names look the same to a human (Cyrillic A for Latin A, zero-width space, double space, fullwidth or maths letters) share ONE skeleton.
--   2) desk.fadm_photo_meta(actor) is REPLACED: for every person who has a picture it says the name and whether the name is UNIQUE by SKELETON among the active staff (so a lookalike is NOT unique and the browser shows initials, never a guess), plus an RFC 9162 Merkle ROOT over the whole list and the newest name-log head. Same arguments, same grants as AD74, still no picture bytes, still only for an ACTIVE staff member.
--   3) BITEMPORAL NAME HISTORY: desk.fadm_name_event is an append-only, hash-chained, forced-RLS log of every name and activity state of every person (valid time = when it became true, recorded time = set by the server clock, never by the writer). A trigger on desk.fadm_owner writes it by itself on insert, rename, deactivate and reactivate; existing people are back-filled once. desk.fadm_name_as_of(name, valid, known) answers who held a name at a past moment, as the database knew it at another moment (one / none / ambiguous). Old case-timeline names stay resolvable after a rename.
--   4) TRANSPARENCY LOG (CONIKS / key-transparency practice with RFC 9162): desk.fadm_name_head = hash-chained signed-tree-head records over the event hashes (tree size only grows, root recomputed inside the table), desk.fadm_name_head_audit() proves every root and every consistency proof between consecutive heads; desk.fadm_name_head_attest keeps the HYBRID attestation of a head (Ed25519 64 bytes AND ML-DSA-65 3309 bytes, both or nothing, composite id-MLDSA65-Ed25519-SHA512, bound to the head hash by a composite FOREIGN KEY); the signatures are made and verified by the Rust signer (the database only keeps the shape and the binding).
--   5) SELF-AUDIT (OWASP logging: security-relevant change recorded, tamper detection, no personal data in the line): desk.fadm_photo_names_audit() verifies the event chain and the heads, counts the pictures the bridge must hide, answers with a CLOSED outcome word (all_clear, name_clash, lookalike_clash, invisible_name, head_broken, log_broken) and writes ONE ledger line only when the outcome CHANGES (advisory lock, counts only, never a name). A broken log is written as the high-severity kind photo.names_log_broken.
--   6) HARDENING: every new function pins search_path with pg_catalog first and pg_temp LAST, is closed to PUBLIC and to the app role (the app role keeps exactly the five AD74 doors), every new table is forced-RLS, append-only and closed to PUBLIC and the app role.
-- ADVANCE-RESEARCH: [BL-29CC1-D5C PP-21 + AD75-1..14] web search 8 Dec 2026: (a) audit and activity-feed practice: display names change and repeat, a name join can show the wrong person, the stable actor id is the right key; (b) Unicode UTS #39 section 4 confusable detection: skeleton(X) = NFD, remove Default_Ignorable_Code_Point, replace by prototype, NFD; X and Y are confusable if and only if skeleton(X) = skeleton(Y); a skeleton is for internal comparison only and is not stable across Unicode versions (so the event log stores the skeleton as recorded); restriction levels and mixed-script checks are the next layer; (c) PostgreSQL temporal tables (PG 18 WITHOUT OVERLAPS, PERIOD foreign keys, btree_gist; the docs say system time is not built in and is emulated with triggers): this file keeps both time axes in an event log on any PG 16+; (d) CONIKS (Melara, Blankstein, Bonneau, Freedman, Felten: USENIX Security 2015): a directory that binds names to identities with a Merkle tree, signed roots that include the previous root (a fork shows as a broken chain), consistency checks, monitors, non-equivocation; (e) OWASP Logging Cheat Sheet: log user administration, privilege and configuration changes, no sensitive personal data in the line, built-in tamper detection, structured data; (f) PostgreSQL SECURITY DEFINER guidance (CYBERTEC and the PG docs): set search_path on the function with pg_temp LAST, revoke EXECUTE from PUBLIC. RESULT: the stable key stays the owner id (meta still lists it), the name join is a bridge limited to names that are unique by skeleton, and the next change of the two older signed answers adds the actor id (open item, told to him).
-- NOT APPLIED, TOLD TO HIM: (1) PostgreSQL 18 WITHOUT OVERLAPS / PERIOD foreign keys (his server version is not proven here and btree_gist may be missing; the event log gives the same as-of answers on PG 16+); (2) the full UTS #39 confusables table and the whole-script / mixed-script restriction level (needs the Unicode data file; this file carries the best-known 52 lookalikes + I | 0 1 and the whole UTS pipeline around them); (3) ML-DSA-65 verification inside SQL (no such extension on his server; the Rust signer signs and verifies, the table keeps both signatures and refuses a head that has only one).
-- SCHEMA-FIRST: read before writing: AD01 (desk.fadm_owner id uuid, display_name text 1..80, status invited/active/suspended/left, active follows status, guard trigger fadm_owner_guard), AD02 (desk.fadm_audit(actor, kind, detail) writes the hash-chained ledger, kind must be on desk.fadm_ledger_kind), AD03 (desk.fadm_append_only_guard), AD35 (desk.merkle_leaf / merkle_node / merkle_mth / merkle_path / merkle_subproof / merkle_verify_inclusion / merkle_verify_consistency), AD53 (desk.bridge_append_only), AD74 (desk.fadm_photo versions, kind set/remove, owner_id REFERENCES desk.fadm_owner, trigger fadm_photo_ro, forced RLS; desk.fadm_photo_meta(uuid) as installed on 8 Dec: people = owner, version, sha256).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD75-check.sql
-- LEDGER: photo.names_audit (notice) and photo.names_log_broken (high), counts only, never a name; the selftest line kind ad75.selftest is registered for the harness.
-- WHAT IT NEVER DOES: never returns picture bytes, never returns an email address, never answers a person who is not active staff, never writes a name or an email into the ledger, never calls the founder side.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). The app role keeps exactly the five AD74 doors; PUBLIC gets nothing. It can be run again at any time (every statement is CREATE OR REPLACE / IF NOT EXISTS / ON CONFLICT / NOT EXISTS).

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_owner') IS NULL OR to_regclass('desk.fadm_photo') IS NULL OR to_regprocedure('desk.fadm_photo_meta(uuid)') IS NULL OR to_regprocedure('desk.fadm_runbook_staff(uuid)') IS NULL OR to_regprocedure('desk.fadm_photo_remove(uuid,text)') IS NULL
     OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL OR to_regprocedure('desk.fadm_append_only_guard()') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL
     OR to_regprocedure('desk.merkle_mth(bytea[],integer,integer)') IS NULL OR to_regprocedure('desk.merkle_path(bytea[],integer,integer,integer)') IS NULL OR to_regprocedure('desk.merkle_subproof(bytea[],integer,integer,integer,boolean)') IS NULL
     OR to_regprocedure('desk.merkle_verify_inclusion(bytea,bigint,bigint,bytea[],bytea)') IS NULL OR to_regprocedure('desk.merkle_verify_consistency(bigint,bigint,bytea,bytea,bytea[])') IS NULL THEN
    RAISE EXCEPTION 'AD75 needs AD01, AD02, AD03, AD09, AD35, AD53 and AD74 first' USING ERRCODE = 'P0BF0';
  END IF;
  IF (SELECT pg_encoding_to_char(d.encoding) FROM pg_database d WHERE d.datname = current_database()) <> 'UTF8' THEN
    RAISE EXCEPTION 'AD75 needs a UTF8 database (the name skeleton uses Unicode normalization)' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

-- 0) LEDGER WORDS (the closed list of AD02) ---------------------------------------------------------------------------------------------------------------------------------------------------------
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('photo.names_audit', 'notice', 'BL-29CC1-D5C 3f AD75: the self-audit of the name-to-picture bridge changed its outcome (a closed word and counts, never a name)'),
  ('photo.names_log_broken', 'high', 'BL-29CC1-D5C 3f AD75: the name history chain or a transparency-log head failed its proof (tamper evidence)'),
  ('ad75.selftest', 'info', 'BL-29CC1-D5C 3f AD75 selftest line')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE NAME SKELETON (Unicode UTS #39 section 4, partial table) --------------------------------------------------------------------------------------------------------------------------------------
-- the two strings are kept as functions so a test can prove they are aligned (translate() would silently DELETE a character that has no partner)
CREATE OR REPLACE FUNCTION desk.fadm_name_confusable_from() RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, pg_temp AS $f$
  SELECT U&'\0430\0441\0435\043E\0440\0445\0443\0456\0458\0455\0501\04BB\051B\051D\04CF\0475\0410\0412\0415\041A\041C\041D\041E\0420\0421\0422\0423\0425\0406\0408\0405\03BF\03BD\03C1\0391\0392\0395\0396\0397\0399\039A\039C\039D\039F\03A1\03A4\03A5\03A7\0131\0251\0261\01C0' || 'I|01'
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_name_confusable_to() RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, pg_temp AS $f$
  SELECT 'aceopxyijsdhqwlvabekmhopctyxljsovpabezhlkmnoptyxiagl' || 'llol'
$f$;
CREATE OR REPLACE FUNCTION desk.fadm_name_skeleton(p_name text) RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE STRICT SET search_path = pg_catalog, pg_temp AS $f$
  SELECT normalize(
           btrim(regexp_replace(
             lower(translate(
               regexp_replace(normalize(p_name, NFKC), '[\u00AD\u034F\u061C\u115F\u1160\u17B4\u17B5\u180B-\u180F\u200B-\u200F\u202A-\u202E\u2060-\u206F\u3164\uFE00-\uFE0F\uFEFF\uFFA0\U000E0000-\U000E0FFF]', '', 'g'),
               desk.fadm_name_confusable_from(), desk.fadm_name_confusable_to())),
             '\s+', ' ', 'g')),
           NFD)
$f$;
COMMENT ON FUNCTION desk.fadm_name_skeleton(text) IS 'AD75: Unicode UTS #39 confusable skeleton (partial prototype table): NFKC, drop default-ignorable characters, map lookalikes, lower case, collapse white space, NFD. Equal skeleton = a human may confuse the two names. For internal comparison only, never for display.';

-- 2) THE BITEMPORAL, APPEND-ONLY, HASH-CHAINED NAME HISTORY ---------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_name_event (
  id          bigserial PRIMARY KEY,
  owner_id    uuid NOT NULL REFERENCES desk.fadm_owner(id),
  kind        text NOT NULL CHECK (kind IN ('seen', 'renamed', 'deactivated', 'reactivated')),
  name        text NOT NULL CHECK (length(name) BETWEEN 1 AND 80),
  skeleton    text NOT NULL CHECK (length(skeleton) <= 2000),
  active      boolean NOT NULL,
  valid_from  timestamptz NOT NULL,
  recorded_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  prev_hash   bytea NOT NULL CHECK (length(prev_hash) = 32),
  hash        bytea NOT NULL CHECK (length(hash) = 32),
  CHECK ((kind = 'seen' AND active) OR (kind = 'deactivated' AND NOT active) OR (kind = 'reactivated' AND active) OR kind = 'renamed'),
  CHECK (valid_from <= recorded_at)
);
CREATE INDEX IF NOT EXISTS fadm_name_event_asof_ix ON desk.fadm_name_event (owner_id, valid_from DESC, id DESC);
DROP TRIGGER IF EXISTS fadm_name_event_ro ON desk.fadm_name_event;
CREATE TRIGGER fadm_name_event_ro BEFORE UPDATE OR DELETE ON desk.fadm_name_event FOR EACH ROW EXECUTE FUNCTION desk.fadm_append_only_guard();
DROP TRIGGER IF EXISTS fadm_name_event_tr ON desk.fadm_name_event;
CREATE TRIGGER fadm_name_event_tr BEFORE TRUNCATE ON desk.fadm_name_event FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

CREATE OR REPLACE FUNCTION desk.fadm_name_event_hash(p_owner uuid, p_kind text, p_name text, p_skeleton text, p_active boolean, p_valid timestamptz, p_recorded timestamptz, p_prev bytea) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog, pg_temp AS $f$
  SELECT sha256(convert_to('anexomail.desk.nameevent.v1' || chr(31) || p_owner::text || chr(31) || p_kind || chr(31) || p_name || chr(31) || p_skeleton || chr(31) || p_active::text || chr(31) ||
    ((extract(epoch FROM p_valid) * 1000000)::bigint)::text || chr(31) || ((extract(epoch FROM p_recorded) * 1000000)::bigint)::text || chr(31) || encode(p_prev, 'hex'), 'UTF8'))
$f$;

-- the server clock sets the recorded time (a writer can never choose it); one writer at a time so the chain has no fork
CREATE OR REPLACE FUNCTION desk.fadm_name_event_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
DECLARE prev bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_name_event.chain'));
  SELECT e.hash INTO prev FROM desk.fadm_name_event e ORDER BY e.id DESC LIMIT 1;
  NEW.recorded_at := clock_timestamp();
  NEW.prev_hash := coalesce(prev, sha256(convert_to('anexomail.desk.nameevent.genesis.v1', 'UTF8')));
  NEW.hash := desk.fadm_name_event_hash(NEW.owner_id, NEW.kind, NEW.name, NEW.skeleton, NEW.active, NEW.valid_from, NEW.recorded_at, NEW.prev_hash);
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_name_event_chain ON desk.fadm_name_event;
CREATE TRIGGER fadm_name_event_chain BEFORE INSERT ON desk.fadm_name_event FOR EACH ROW EXECUTE FUNCTION desk.fadm_name_event_chain();

CREATE OR REPLACE FUNCTION desk.fadm_name_event_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '30s' AS $f$
DECLARE e record; prev bytea := sha256(convert_to('anexomail.desk.nameevent.genesis.v1', 'UTF8'));
BEGIN
  FOR e IN SELECT * FROM desk.fadm_name_event ORDER BY id LOOP
    IF e.prev_hash <> prev OR e.hash <> desk.fadm_name_event_hash(e.owner_id, e.kind, e.name, e.skeleton, e.active, e.valid_from, e.recorded_at, e.prev_hash) THEN RETURN false; END IF;
    prev := e.hash;
  END LOOP;
  RETURN true;
END $f$;

-- the owner table writes its own history: insert, rename, deactivate, reactivate (anything else adds nothing)
CREATE OR REPLACE FUNCTION desk.fadm_name_event_from_owner() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
DECLARE k text;
BEGIN
  IF TG_OP = 'INSERT' THEN k := CASE WHEN NEW.active THEN 'seen' ELSE 'deactivated' END;
  ELSIF NEW.display_name IS DISTINCT FROM OLD.display_name THEN k := 'renamed';
  ELSIF NEW.active IS DISTINCT FROM OLD.active THEN k := CASE WHEN NEW.active THEN 'reactivated' ELSE 'deactivated' END;
  ELSE RETURN NULL; END IF;
  INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) VALUES (NEW.id, k, NEW.display_name, desk.fadm_name_skeleton(NEW.display_name), NEW.active, clock_timestamp());
  RETURN NULL;
END $f$;
DROP TRIGGER IF EXISTS fadm_owner_name_event ON desk.fadm_owner;
CREATE TRIGGER fadm_owner_name_event AFTER INSERT OR UPDATE ON desk.fadm_owner FOR EACH ROW EXECUTE FUNCTION desk.fadm_name_event_from_owner();

-- who held this name at a past moment, as the database knew it at another moment (bitemporal AS OF; one / none / ambiguous, ambiguous = a lookalike or a twin, never a guess)
CREATE OR REPLACE FUNCTION desk.fadm_name_as_of(p_name text, p_valid timestamptz, p_known timestamptz DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE known timestamptz := coalesce(p_known, clock_timestamp()); sk text; n integer; o uuid;
BEGIN
  IF p_name IS NULL OR p_valid IS NULL OR length(p_name) > 200 THEN RETURN jsonb_build_object('outcome', 'bad_input'); END IF;
  sk := desk.fadm_name_skeleton(p_name);
  IF sk = '' THEN RETURN jsonb_build_object('outcome', 'none'); END IF;
  SELECT count(*), min(c.owner_id::text)::uuid INTO n, o
    FROM (SELECT DISTINCT ON (e.owner_id) e.owner_id, e.skeleton, e.active FROM desk.fadm_name_event e WHERE e.valid_from <= p_valid AND e.recorded_at <= known ORDER BY e.owner_id, e.valid_from DESC, e.id DESC) c
   WHERE c.active AND c.skeleton = sk;
  RETURN CASE WHEN n = 1 THEN jsonb_build_object('outcome', 'one', 'owner', o) WHEN n = 0 THEN jsonb_build_object('outcome', 'none') ELSE jsonb_build_object('outcome', 'ambiguous') END;
END $f$;

-- 3) THE TRANSPARENCY LOG OVER THE EVENT HASHES (RFC 9162 tree, CONIKS-style chained heads) --------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_name_leaves(p_size bigint) RETURNS bytea[] LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
  SELECT coalesce(array_agg(s.hash ORDER BY s.id), ARRAY[]::bytea[]) FROM (SELECT e.id, e.hash FROM desk.fadm_name_event e ORDER BY e.id LIMIT greatest(p_size, 0)) s
$f$;

CREATE TABLE IF NOT EXISTS desk.fadm_name_head (
  id          bigserial PRIMARY KEY,
  tree_size   bigint NOT NULL UNIQUE CHECK (tree_size >= 1),
  root        bytea NOT NULL CHECK (length(root) = 32),
  prev_hash   bytea NOT NULL CHECK (length(prev_hash) = 32),
  hash        bytea NOT NULL CHECK (length(hash) = 32),
  recorded_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (id, hash)
);
DROP TRIGGER IF EXISTS fadm_name_head_ro ON desk.fadm_name_head;
CREATE TRIGGER fadm_name_head_ro BEFORE UPDATE OR DELETE ON desk.fadm_name_head FOR EACH ROW EXECUTE FUNCTION desk.fadm_append_only_guard();
DROP TRIGGER IF EXISTS fadm_name_head_tr ON desk.fadm_name_head;
CREATE TRIGGER fadm_name_head_tr BEFORE TRUNCATE ON desk.fadm_name_head FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

CREATE OR REPLACE FUNCTION desk.fadm_name_head_hash(p_size bigint, p_root bytea, p_prev bytea, p_recorded timestamptz) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog, pg_temp AS $f$
  SELECT sha256(convert_to('anexomail.desk.namehead.v1' || chr(31) || p_size::text || chr(31) || encode(p_root, 'hex') || chr(31) || encode(p_prev, 'hex') || chr(31) || ((extract(epoch FROM p_recorded) * 1000000)::bigint)::text, 'UTF8'))
$f$;

-- the table itself refuses a head whose tree does not grow, is larger than the log, or whose root is not the RFC 9162 MTH of the event hashes
CREATE OR REPLACE FUNCTION desk.fadm_name_head_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
DECLARE prev record; lv bytea[];
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_name_head.chain'));
  SELECT h.tree_size, h.hash INTO prev FROM desk.fadm_name_head h ORDER BY h.id DESC LIMIT 1;
  IF prev.tree_size IS NOT NULL AND NEW.tree_size <= prev.tree_size THEN RAISE EXCEPTION 'AD75: a name-log head must be larger than the one before (% <= %)', NEW.tree_size, prev.tree_size USING ERRCODE = 'check_violation'; END IF;
  lv := desk.fadm_name_leaves(NEW.tree_size);
  IF cardinality(lv) <> NEW.tree_size THEN RAISE EXCEPTION 'AD75: a name-log head cannot be larger than the log' USING ERRCODE = 'check_violation'; END IF;
  IF desk.merkle_mth(lv, 0, NEW.tree_size::integer) <> NEW.root THEN RAISE EXCEPTION 'AD75: the root is not the Merkle tree hash of the log' USING ERRCODE = 'check_violation'; END IF;
  NEW.recorded_at := clock_timestamp();
  NEW.prev_hash := coalesce(prev.hash, sha256(convert_to('anexomail.desk.namehead.genesis.v1', 'UTF8')));
  NEW.hash := desk.fadm_name_head_hash(NEW.tree_size, NEW.root, NEW.prev_hash, NEW.recorded_at);
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_name_head_chain ON desk.fadm_name_head;
CREATE TRIGGER fadm_name_head_chain BEFORE INSERT ON desk.fadm_name_head FOR EACH ROW EXECUTE FUNCTION desk.fadm_name_head_chain();

-- extend the log: one new head when (and only when) the event log has grown since the last head
CREATE OR REPLACE FUNCTION desk.fadm_name_head_record() RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '20s' SET lock_timeout = '3s' AS $f$
DECLARE n bigint; last_size bigint; lv bytea[]; r bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_name_event.chain'));   -- the same lock the event writer takes: the count and the leaves cannot move while we read them
  SELECT count(*) INTO n FROM desk.fadm_name_event;
  SELECT h.tree_size INTO last_size FROM desk.fadm_name_head h ORDER BY h.id DESC LIMIT 1;
  IF n = 0 THEN RETURN jsonb_build_object('outcome', 'empty', 'new', false); END IF;
  lv := desk.fadm_name_leaves(n); r := desk.merkle_mth(lv, 0, n::integer);
  IF last_size IS NOT NULL AND last_size >= n THEN RETURN jsonb_build_object('outcome', 'unchanged', 'new', false, 'size', last_size, 'root', encode((SELECT h.root FROM desk.fadm_name_head h ORDER BY h.id DESC LIMIT 1), 'hex')); END IF;
  INSERT INTO desk.fadm_name_head (tree_size, root, prev_hash, hash) VALUES (n, r, sha256(''::bytea), sha256(''::bytea));   -- prev_hash and hash are placeholders, the BEFORE INSERT trigger sets both
  RETURN jsonb_build_object('outcome', 'recorded', 'new', true, 'size', n, 'root', encode(r, 'hex'));
END $f$;

-- prove the whole log: every head chain link, every root recomputed from the event hashes, every consecutive pair consistent (RFC 9162 2.1.4)
CREATE OR REPLACE FUNCTION desk.fadm_name_head_audit() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '20s' AS $f$
DECLARE h record; prevhash bytea := sha256(convert_to('anexomail.desk.namehead.genesis.v1', 'UTF8')); lv bytea[]; path bytea[]; n integer := 0; have_prev boolean := false; prev_size bigint; prev_root bytea;
BEGIN
  FOR h IN SELECT * FROM desk.fadm_name_head ORDER BY id LOOP
    n := n + 1;
    IF h.prev_hash <> prevhash OR h.hash <> desk.fadm_name_head_hash(h.tree_size, h.root, h.prev_hash, h.recorded_at) THEN RETURN jsonb_build_object('ok', false, 'heads', n, 'why', 'head_chain'); END IF;
    lv := desk.fadm_name_leaves(h.tree_size);
    IF cardinality(lv) <> h.tree_size OR desk.merkle_mth(lv, 0, h.tree_size::integer) <> h.root THEN RETURN jsonb_build_object('ok', false, 'heads', n, 'why', 'root'); END IF;
    IF have_prev THEN
      IF h.tree_size <= prev_size THEN RETURN jsonb_build_object('ok', false, 'heads', n, 'why', 'size'); END IF;
      path := desk.merkle_subproof(lv, prev_size::integer, 0, h.tree_size::integer, true);
      IF NOT desk.merkle_verify_consistency(prev_size, h.tree_size, prev_root, h.root, path) THEN RETURN jsonb_build_object('ok', false, 'heads', n, 'why', 'consistency'); END IF;
    END IF;
    have_prev := true; prev_size := h.tree_size; prev_root := h.root; prevhash := h.hash;
  END LOOP;
  RETURN jsonb_build_object('ok', true, 'heads', n, 'why', NULL);
END $f$;

-- 4) THE HYBRID ATTESTATION OF A HEAD (Rule 52: Ed25519 AND ML-DSA-65, both or nothing; the Rust signer signs and verifies, the table keeps the shape and the binding) ---------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_name_head_attest (
  id          bigserial PRIMARY KEY,
  head_id     bigint NOT NULL UNIQUE,
  head_hash   bytea NOT NULL CHECK (length(head_hash) = 32),
  alg         text NOT NULL CHECK (alg = 'id-MLDSA65-Ed25519-SHA512'),
  key_id      text NOT NULL CHECK (key_id ~ '^[A-Za-z0-9_.:-]{8,64}$'),
  ed_sig      bytea NOT NULL CHECK (length(ed_sig) = 64),
  pq_sig      bytea NOT NULL CHECK (length(pq_sig) = 3309),
  attested_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  FOREIGN KEY (head_id, head_hash) REFERENCES desk.fadm_name_head (id, hash)
);
DROP TRIGGER IF EXISTS fadm_name_head_attest_ro ON desk.fadm_name_head_attest;
CREATE TRIGGER fadm_name_head_attest_ro BEFORE UPDATE OR DELETE ON desk.fadm_name_head_attest FOR EACH ROW EXECUTE FUNCTION desk.fadm_append_only_guard();
DROP TRIGGER IF EXISTS fadm_name_head_attest_tr ON desk.fadm_name_head_attest;
CREATE TRIGGER fadm_name_head_attest_tr BEFORE TRUNCATE ON desk.fadm_name_head_attest FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

CREATE OR REPLACE FUNCTION desk.fadm_name_head_attest_put(p_head bigint, p_key text, p_ed bytea, p_pq bytea) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE hh bytea;
BEGIN
  IF p_head IS NULL OR p_key IS NULL OR p_ed IS NULL OR p_pq IS NULL OR length(p_ed) <> 64 OR length(p_pq) <> 3309 OR p_key !~ '^[A-Za-z0-9_.:-]{8,64}$' THEN RETURN jsonb_build_object('ok', false, 'why', 'bad_input'); END IF;
  SELECT h.hash INTO hh FROM desk.fadm_name_head h WHERE h.id = p_head;
  IF hh IS NULL THEN RETURN jsonb_build_object('ok', false, 'why', 'no_such_head'); END IF;
  INSERT INTO desk.fadm_name_head_attest (head_id, head_hash, alg, key_id, ed_sig, pq_sig) VALUES (p_head, hh, 'id-MLDSA65-Ed25519-SHA512', p_key, p_ed, p_pq) ON CONFLICT (head_id) DO NOTHING;
  RETURN jsonb_build_object('ok', true, 'duplicate', NOT FOUND);
END $f$;

-- 5) THE PICTURE LIST (the door the Hub already calls) ----------------------------------------------------------------------------------------------------------------------------------------------------
ALTER TABLE desk.fadm_photo ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_photo FORCE ROW LEVEL SECURITY;   -- AD74 rule, asserted again so a later change can not loosen it unseen

-- the internal list: who has a current picture, the name, and whether the name is UNIQUE BY SKELETON among the active staff (a lookalike is not unique); one RFC 9162 leaf per person
CREATE OR REPLACE FUNCTION desk.fadm_photo_list_rows() RETURNS TABLE (owner_id uuid, person_name text, version integer, sha text, sk text, uq boolean, leaf bytea) LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp AS $f$
  WITH act AS (SELECT o.id, o.display_name AS nm, desk.fadm_name_skeleton(o.display_name) AS sk FROM desk.fadm_owner o WHERE o.active),
       cnt AS (SELECT a.sk, count(*) AS n FROM act a GROUP BY a.sk),
       pic AS (SELECT a.id, a.nm, a.sk, c.version, c.small_sha FROM act a CROSS JOIN LATERAL (SELECT p.version, p.kind, p.small_sha FROM desk.fadm_photo p WHERE p.owner_id = a.id ORDER BY p.version DESC LIMIT 1) c WHERE c.kind = 'set')
  SELECT p.id, p.nm, p.version, encode(p.small_sha, 'hex'), p.sk, (p.sk <> '' AND k.n = 1),
         convert_to('anexomail.desk.photolist.v1' || chr(31) || p.id::text || chr(31) || p.version::text || chr(31) || encode(p.small_sha, 'hex') || chr(31) || p.sk || chr(31) || (p.sk <> '' AND k.n = 1)::text, 'UTF8')
    FROM pic p JOIN cnt k ON k.sk = p.sk ORDER BY p.id
$f$;

-- who has a photo, which version, under which name, whether that name is unique, the Merkle root of the whole list, the newest log head (no picture bytes, no email)
CREATE OR REPLACE FUNCTION desk.fadm_photo_meta(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE ppl jsonb; lv bytea[]; n integer; lg jsonb;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object('owner', r.owner_id, 'version', r.version, 'sha256', r.sha, 'name', r.person_name, 'unique', r.uq) ORDER BY r.owner_id), '[]'::jsonb),
         coalesce(array_agg(r.leaf ORDER BY r.owner_id), ARRAY[]::bytea[])
    INTO ppl, lv FROM desk.fadm_photo_list_rows() r;
  n := coalesce(cardinality(lv), 0);
  SELECT jsonb_build_object('size', h.tree_size, 'root', encode(h.root, 'hex')) INTO lg FROM desk.fadm_name_head h ORDER BY h.id DESC LIMIT 1;
  RETURN jsonb_build_object('people', ppl, 'size', n, 'root', encode(desk.merkle_mth(lv, 0, n), 'hex'), 'log', lg);
END $f$;

-- the RFC 9162 inclusion proof of one person in that list (for the kernel and for an outside monitor; closed to the app role until a Rust door asks for it)
CREATE OR REPLACE FUNCTION desk.fadm_photo_list_inclusion(p_actor uuid, p_owner uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE lv bytea[]; ow uuid[]; n integer; i integer; path bytea[]; x bytea; arr jsonb := '[]'::jsonb;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  SELECT coalesce(array_agg(r.leaf ORDER BY r.owner_id), ARRAY[]::bytea[]), coalesce(array_agg(r.owner_id ORDER BY r.owner_id), ARRAY[]::uuid[]) INTO lv, ow FROM desk.fadm_photo_list_rows() r;
  n := coalesce(cardinality(lv), 0);
  i := array_position(ow, p_owner);
  IF p_owner IS NULL OR i IS NULL THEN RETURN jsonb_build_object('outcome', 'not_listed'); END IF;
  path := desk.merkle_path(lv, i - 1, 0, n);
  FOREACH x IN ARRAY path LOOP arr := arr || to_jsonb(encode(x, 'hex')); END LOOP;
  RETURN jsonb_build_object('outcome', 'ok', 'index', i - 1, 'size', n, 'root', encode(desk.merkle_mth(lv, 0, n), 'hex'), 'leaf', encode(lv[i], 'hex'), 'path', arr);
END $f$;

-- 6) THE SELF-AUDIT OF THE NAME BRIDGE (closed outcome words, one ledger line per CHANGE, counts only) --------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_photo_names_classify(p_exact integer, p_look integer, p_invisible integer, p_log_ok boolean, p_head_ok boolean) RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, pg_temp AS $f$
  SELECT CASE WHEN p_log_ok IS NOT TRUE THEN 'log_broken' WHEN p_head_ok IS NOT TRUE THEN 'head_broken' WHEN coalesce(p_exact, 0) > 0 THEN 'name_clash'
              WHEN coalesce(p_look, 0) > 0 THEN 'lookalike_clash' WHEN coalesce(p_invisible, 0) > 0 THEN 'invisible_name' ELSE 'all_clear' END
$f$;

CREATE OR REPLACE FUNCTION desk.fadm_photo_names_audit() RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk, pg_temp SET statement_timeout = '25s' SET lock_timeout = '3s' AS $f$
DECLARE log_ok boolean; head_ok boolean; hd jsonb; ex integer; lk integer; iv integer; wp integer; hid integer; oc text; last_oc text; names jsonb; ev bigint; lg jsonb; logged boolean := false;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_photo_names_audit'));   -- two auditors at once write one line, not two
  log_ok := desk.fadm_name_event_verify();
  IF log_ok THEN PERFORM desk.fadm_name_head_record(); END IF;              -- every audit extends the transparency log when the history grew
  hd := desk.fadm_name_head_audit(); head_ok := (hd ->> 'ok')::boolean;
  WITH act AS (SELECT o.id, lower(btrim(o.display_name)) AS raw, desk.fadm_name_skeleton(o.display_name) AS sk FROM desk.fadm_owner o WHERE o.active),
       grp AS (SELECT a.sk, count(*) AS n, count(DISTINCT a.raw) AS raws FROM act a GROUP BY a.sk),
       pic AS (SELECT a.id, a.sk FROM act a WHERE EXISTS (SELECT 1 FROM desk.fadm_photo p WHERE p.owner_id = a.id AND p.version = (SELECT max(p2.version) FROM desk.fadm_photo p2 WHERE p2.owner_id = a.id) AND p.kind = 'set')),
       cls AS (SELECT p.id, p.sk, g.n, g.raws FROM pic p JOIN grp g ON g.sk = p.sk)
  SELECT count(*) FILTER (WHERE c.sk <> '' AND c.n > 1 AND c.raws = 1), count(*) FILTER (WHERE c.sk <> '' AND c.n > 1 AND c.raws > 1), count(*) FILTER (WHERE c.sk = ''), count(*),
         count(*) FILTER (WHERE c.sk = '' OR c.n > 1), coalesce(jsonb_agg(DISTINCT c.sk ORDER BY c.sk) FILTER (WHERE c.sk <> '' AND c.n > 1), '[]'::jsonb)
    INTO ex, lk, iv, wp, hid, names FROM cls c;
  oc := desk.fadm_photo_names_classify(ex, lk, iv, log_ok, head_ok);
  SELECT l.detail ->> 'outcome' INTO last_oc FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken') ORDER BY l.seq DESC LIMIT 1;
  SELECT count(*) INTO ev FROM desk.fadm_name_event;
  SELECT jsonb_build_object('size', h.tree_size, 'root', encode(h.root, 'hex')) INTO lg FROM desk.fadm_name_head h ORDER BY h.id DESC LIMIT 1;
  IF last_oc IS DISTINCT FROM oc THEN
    PERFORM desk.fadm_audit(NULL, CASE WHEN oc IN ('log_broken', 'head_broken') THEN 'photo.names_log_broken' ELSE 'photo.names_audit' END,
      jsonb_build_object('outcome', oc, 'with_photo', wp, 'hidden_by_name', hid, 'exact_hidden', ex, 'lookalike_hidden', lk, 'invisible_hidden', iv, 'log_events', ev, 'head_size', lg -> 'size'));
    logged := true;
  END IF;
  RETURN jsonb_build_object('outcome', oc, 'with_photo', wp, 'hidden_by_name', hid, 'exact_hidden', ex, 'lookalike_hidden', lk, 'invisible_hidden', iv, 'clashing_names', names, 'log_events', ev, 'head', lg, 'logged', logged);
END $f$;

COMMENT ON TABLE desk.fadm_name_event IS 'AD75: bitemporal, append-only, hash-chained history of every name and activity state of every staff member (valid time + server-set recorded time).';
COMMENT ON TABLE desk.fadm_name_head IS 'AD75: RFC 9162 signed-tree-head records over the name event hashes (size only grows, root recomputed by the table, chained).';
COMMENT ON TABLE desk.fadm_name_head_attest IS 'AD75: hybrid attestation of a head, Ed25519 (64 bytes) AND ML-DSA-65 (3309 bytes), id-MLDSA65-Ed25519-SHA512, bound to the head hash; the Rust signer verifies, the table keeps shape and binding.';
COMMENT ON FUNCTION desk.fadm_photo_meta(uuid) IS 'AD75: picture list with name, unique-by-skeleton flag, RFC 9162 root of the list and the newest name-log head.';
COMMENT ON FUNCTION desk.fadm_photo_names_audit() IS 'AD75: self-audit of the name-to-picture bridge: closed outcome word, counts only, one ledger line per change (installer and CHECK only).';
COMMENT ON FUNCTION desk.fadm_name_as_of(text, timestamptz, timestamptz) IS 'AD75: who held this name at a past valid time, as known at a past recorded time (one, none, ambiguous).';

-- 7) PRIVILEGES (the app role keeps exactly the five AD74 doors; nothing new is open to it or to PUBLIC) ---------------------------------------------------------------------------------------------------
ALTER TABLE desk.fadm_name_event ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_name_event FORCE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_name_head ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_name_head FORCE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_name_head_attest ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_name_head_attest FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_name_event, desk.fadm_name_head, desk.fadm_name_head_attest FROM PUBLIC;
REVOKE ALL ON desk.fadm_name_event, desk.fadm_name_head, desk.fadm_name_head_attest FROM desk_app;
REVOKE ALL ON SEQUENCE desk.fadm_name_event_id_seq, desk.fadm_name_head_id_seq, desk.fadm_name_head_attest_id_seq FROM PUBLIC;
REVOKE ALL ON SEQUENCE desk.fadm_name_event_id_seq, desk.fadm_name_head_id_seq, desk.fadm_name_head_attest_id_seq FROM desk_app;
REVOKE ALL ON FUNCTION desk.fadm_name_confusable_from(), desk.fadm_name_confusable_to(), desk.fadm_name_skeleton(text), desk.fadm_name_event_hash(uuid, text, text, text, boolean, timestamptz, timestamptz, bytea), desk.fadm_name_event_chain(), desk.fadm_name_event_verify(),
  desk.fadm_name_event_from_owner(), desk.fadm_name_as_of(text, timestamptz, timestamptz), desk.fadm_name_leaves(bigint), desk.fadm_name_head_hash(bigint, bytea, bytea, timestamptz), desk.fadm_name_head_chain(), desk.fadm_name_head_record(), desk.fadm_name_head_audit(),
  desk.fadm_name_head_attest_put(bigint, text, bytea, bytea), desk.fadm_photo_list_rows(), desk.fadm_photo_list_inclusion(uuid, uuid), desk.fadm_photo_names_classify(integer, integer, integer, boolean, boolean), desk.fadm_photo_names_audit() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.fadm_name_confusable_from(), desk.fadm_name_confusable_to(), desk.fadm_name_skeleton(text), desk.fadm_name_event_hash(uuid, text, text, text, boolean, timestamptz, timestamptz, bytea), desk.fadm_name_event_chain(), desk.fadm_name_event_verify(),
  desk.fadm_name_event_from_owner(), desk.fadm_name_as_of(text, timestamptz, timestamptz), desk.fadm_name_leaves(bigint), desk.fadm_name_head_hash(bigint, bytea, bytea, timestamptz), desk.fadm_name_head_chain(), desk.fadm_name_head_record(), desk.fadm_name_head_audit(),
  desk.fadm_name_head_attest_put(bigint, text, bytea, bytea), desk.fadm_photo_list_rows(), desk.fadm_photo_list_inclusion(uuid, uuid), desk.fadm_photo_names_classify(integer, integer, integer, boolean, boolean), desk.fadm_photo_names_audit() FROM desk_app;
REVOKE ALL ON FUNCTION desk.fadm_photo_meta(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION desk.fadm_photo_meta(uuid) TO desk_app;

-- 8) INSTALL: back-fill the history of the people who exist now (once), extend the log, write the first audit line ----------------------------------------------------------------------------------------
INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from)
  SELECT o.id, CASE WHEN o.active THEN 'seen' ELSE 'deactivated' END, o.display_name, desk.fadm_name_skeleton(o.display_name), o.active, least(o.created_at, clock_timestamp())
    FROM desk.fadm_owner o WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_name_event e WHERE e.owner_id = o.id) ORDER BY o.created_at, o.id;
SELECT desk.fadm_photo_names_audit();

-- SELFTEST (rolled back; P0BFB = success) -------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad75_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD75 selftest: %', msg; END IF; END $f$;
CREATE FUNCTION pg_temp.ad75_person(r jsonb, o uuid) RETURNS jsonb LANGUAGE sql AS $f$ SELECT e FROM jsonb_array_elements(r -> 'people') e WHERE e ->> 'owner' = o::text $f$;
DO $t$
DECLARE sfx text := replace(gen_random_uuid()::text, '-', ''); a uuid; b uuid; c uuid; d uuid; e uuid; f uuid; g uuid; h uuid; k uuid; r jsonb; x jsonb; aud jsonb; big bytea; small bytea; small2 bytea; big2 bytea;
  t1 timestamptz; t2 timestamptz; nm_a text; nm_b text; nm_g text; nm_h text; nm_k text; lv bytea[]; sz bigint; ev1 bigint; idx bigint; pth bytea[]; rt bytea; hd1 jsonb; hd2 jsonb; n0 bigint; n1 bigint; n2 bigint; n3 bigint; cnt integer; head_id bigint; rows_n bigint; lastdetail jsonb;
BEGIN
  nm_a := 'Zed Same ' || sfx; nm_b := 'Ayesha Only ' || sfx; nm_g := 'Anaya Lookalike ' || sfx; nm_h := U&'\0410naya Lookalike ' || sfx; nm_k := 'Kamran Unique ' || sfx;
  -- 1..11 the skeleton (UTS #39)
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('Ayesha') = desk.fadm_name_skeleton(U&'\0410yesha'), 'a Cyrillic A and a Latin A have one skeleton');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('Ayesha') = desk.fadm_name_skeleton(U&'\FF21yesha') AND desk.fadm_name_skeleton('Ayesha') = desk.fadm_name_skeleton(U&'\+01D400yesha'), 'fullwidth and mathematical bold letters fold to the plain letter (NFKC)');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('Ayesha') = desk.fadm_name_skeleton(U&'Ayes\200Bha') AND desk.fadm_name_skeleton('Ayesha') = desk.fadm_name_skeleton(U&'Ayes\202Eha'), 'zero-width and bidi control characters are dropped (Default_Ignorable)');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('Ian') = desk.fadm_name_skeleton('lan') AND desk.fadm_name_skeleton('B0b') = desk.fadm_name_skeleton('Bob'), 'capital I = l and 0 = o as in UTS #39');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('Ayesha  Only') = desk.fadm_name_skeleton(' ayesha only '), 'case, end spaces and double spaces do not make a different name');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton('Ayesha') <> desk.fadm_name_skeleton('Aysha') AND desk.fadm_name_skeleton('Jose') <> desk.fadm_name_skeleton('Jos' || U&'\00E9'), 'different names and accents stay different (UTS keeps marks)');
  PERFORM pg_temp.ad75_ok(length(desk.fadm_name_confusable_from()) = length(desk.fadm_name_confusable_to()) AND length(desk.fadm_name_confusable_from()) = 56, 'the lookalike map is aligned (translate would silently delete a character without a partner)');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton(NULL) IS NULL AND desk.fadm_name_skeleton(U&'\200B\200B') = '', 'NULL stays NULL and an all-invisible name has an empty skeleton');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_skeleton(desk.fadm_name_skeleton('Zo' || U&'\00EB' || ' ' || U&'\0410yesha  \200B')) = desk.fadm_name_skeleton('Zo' || U&'\00EB' || ' ' || U&'\0410yesha  \200B'), 'the skeleton of a skeleton is the same skeleton');
  -- people and pictures
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a75-' || sfx || '@selftest.invalid', nm_a, 'agent', NULL, true, 'active', true) RETURNING id INTO a;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('b75-' || sfx || '@selftest.invalid', nm_b, 'agent', NULL, true, 'active', true) RETURNING id INTO b;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('c75-' || sfx || '@selftest.invalid', ' zed same ' || sfx || ' ', 'agent', NULL, true, 'active', true) RETURNING id INTO c;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('d75-' || sfx || '@selftest.invalid', 'Viewer ' || sfx, 'agent', NULL, true, 'active', true) RETURNING id INTO d;
  t1 := clock_timestamp();
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('e75-' || sfx || '@selftest.invalid', 'Lifecycle ' || sfx, 'agent', NULL, true, 'active', true) RETURNING id INTO e;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('f75-' || sfx || '@selftest.invalid', 'Ayesha  Only ' || sfx, 'agent', NULL, true, 'active', true) RETURNING id INTO f;   -- a double space inside: looks the same
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('g75-' || sfx || '@selftest.invalid', nm_g, 'agent', NULL, true, 'active', true) RETURNING id INTO g;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('h75-' || sfx || '@selftest.invalid', nm_h, 'agent', NULL, true, 'active', true) RETURNING id INTO h;   -- Cyrillic A: the impersonation
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('k75-' || sfx || '@selftest.invalid', nm_k, 'agent', NULL, true, 'active', true) RETURNING id INTO k;
  big := '\x52494646'::bytea || '\x00100000'::bytea || '\x57454250'::bytea || decode(repeat('ab', 400), 'hex');
  small := '\x52494646'::bytea || '\x00100000'::bytea || '\x57454250'::bytea || decode(repeat('ef', 200), 'hex');
  PERFORM desk.fadm_photo_put(a, 'req75-aaaaaaaaaaaa' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM desk.fadm_photo_put(b, 'req75-bbbbbbbbbbbb' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM desk.fadm_photo_put(c, 'req75-cccccccccccc' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM desk.fadm_photo_put(g, 'req75-gggggggggggg' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM desk.fadm_photo_put(h, 'req75-hhhhhhhhhhhh' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM desk.fadm_photo_put(k, 'req75-kkkkkkkkkkkk' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  -- 12..19 the history writes itself and is bitemporal
  PERFORM pg_temp.ad75_ok((SELECT count(*) FROM desk.fadm_name_event ev WHERE ev.owner_id IN (a, b, c, d, f, g, h, k) AND ev.kind = 'seen') = 8, 'every new person got exactly one seen event from the owner trigger');
  UPDATE desk.fadm_owner SET status = 'suspended' WHERE id = e; UPDATE desk.fadm_owner SET status = 'active' WHERE id = e;
  PERFORM pg_temp.ad75_ok((SELECT array_agg(ev.kind ORDER BY ev.id) FROM desk.fadm_name_event ev WHERE ev.owner_id = e) = ARRAY['seen', 'deactivated', 'reactivated'], 'suspend and come back = deactivated then reactivated');
  UPDATE desk.fadm_owner SET passkey_required = passkey_required WHERE id = e;
  PERFORM pg_temp.ad75_ok((SELECT count(*) FROM desk.fadm_name_event ev WHERE ev.owner_id = e) = 3, 'a change that is not a name or activity change adds no event');
  t1 := clock_timestamp();
  UPDATE desk.fadm_owner SET display_name = 'Viewer Two ' || sfx WHERE id = d;
  t2 := clock_timestamp();
  PERFORM pg_temp.ad75_ok((SELECT ev.kind || '/' || ev.name FROM desk.fadm_name_event ev WHERE ev.owner_id = d ORDER BY ev.id DESC LIMIT 1) = 'renamed/Viewer Two ' || sfx, 'a rename is recorded with the new name');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_as_of('Viewer ' || sfx, t1) = jsonb_build_object('outcome', 'one', 'owner', d) AND desk.fadm_name_as_of('Viewer ' || sfx, t2) = jsonb_build_object('outcome', 'none'), 'AS OF the valid time: the old name belonged to him before the rename and to nobody after it');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_as_of('Viewer Two ' || sfx, t2) = jsonb_build_object('outcome', 'one', 'owner', d) AND desk.fadm_name_as_of('Viewer Two ' || sfx, t1) = jsonb_build_object('outcome', 'none'), 'the new name belongs to him only from the rename on');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_as_of('Viewer Two ' || sfx, t2, t1) = jsonb_build_object('outcome', 'none') AND desk.fadm_name_as_of('Viewer Two ' || sfx, t2) = jsonb_build_object('outcome', 'one', 'owner', d), 'the second time axis: as the database KNEW it at t1 the rename did not exist yet');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_as_of(nm_a, clock_timestamp()) = jsonb_build_object('outcome', 'ambiguous') AND desk.fadm_name_as_of(nm_h, clock_timestamp()) = jsonb_build_object('outcome', 'ambiguous') AND desk.fadm_name_as_of('Nobody ' || sfx, clock_timestamp()) = jsonb_build_object('outcome', 'none') AND desk.fadm_name_as_of(NULL, clock_timestamp()) = jsonb_build_object('outcome', 'bad_input'), 'twins and lookalikes are ambiguous (never a guess), unknown is none, bad input is bad_input');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_event_verify(), 'the name event chain recomputes');
  -- 20..27 refusals: append-only, FOREIGN KEY, CHECK
  BEGIN UPDATE desk.fadm_name_event SET name = 'x'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a name event was changed (APPEND-ONLY broken)'; END IF; END;
  BEGIN DELETE FROM desk.fadm_name_event; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a name event was deleted (APPEND-ONLY broken)'; END IF; END;
  BEGIN TRUNCATE desk.fadm_name_event; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: the name event log was truncated (APPEND-ONLY broken)'; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) VALUES (gen_random_uuid(), 'seen', 'Ghost', 'ghost', true, clock_timestamp()); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: an event for a person who does not exist was accepted (FOREIGN KEY broken)'; ELSIF SQLSTATE <> '23503' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) VALUES (a, 'bogus', 'x', 'x', true, clock_timestamp()); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a kind outside the closed list was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) VALUES (a, 'seen', 'x', 'x', false, clock_timestamp()); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a seen event that is not active was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) VALUES (a, 'renamed', 'x', 'x', true, clock_timestamp() + interval '1 day'); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a fact valid in the future of its own recording was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  PERFORM pg_temp.ad75_ok((SELECT bool_and(c2.relforcerowsecurity AND c2.relrowsecurity) FROM pg_class c2 WHERE c2.oid = ANY (ARRAY['desk.fadm_name_event'::regclass, 'desk.fadm_name_head'::regclass, 'desk.fadm_name_head_attest'::regclass, 'desk.fadm_photo'::regclass])), 'FORCE ROW LEVEL SECURITY is set on the three new tables and still on the photo table');
  -- 28..36 the transparency log
  hd1 := desk.fadm_name_head_record();
  SELECT count(*) INTO sz FROM desk.fadm_name_event;
  PERFORM pg_temp.ad75_ok((hd1 ->> 'size')::bigint = sz AND (hd1 ->> 'root') = encode(desk.merkle_mth(desk.fadm_name_leaves(sz), 0, sz::integer), 'hex'), 'a head covers the whole log and its root is the RFC 9162 tree hash of the event hashes');
  SELECT ev.id INTO ev1 FROM desk.fadm_name_event ev WHERE ev.owner_id = k AND ev.kind = 'seen';
  SELECT count(*) INTO idx FROM desk.fadm_name_event ev WHERE ev.id < ev1;
  lv := desk.fadm_name_leaves(sz); rt := desk.merkle_mth(lv, 0, sz::integer); pth := desk.merkle_path(lv, idx::integer, 0, sz::integer);
  PERFORM pg_temp.ad75_ok(desk.merkle_verify_inclusion((SELECT ev.hash FROM desk.fadm_name_event ev WHERE ev.id = ev1), idx, sz, pth, rt) AND NOT desk.merkle_verify_inclusion('\x00'::bytea || sha256('x'), idx, sz, pth, rt), 'an event is proven to be in the log by its audit path, and a different event is not');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_head_record() ->> 'outcome' = 'unchanged', 'no new head while the log did not grow');
  UPDATE desk.fadm_owner SET display_name = 'Lifecycle Two ' || sfx WHERE id = e;
  hd2 := desk.fadm_name_head_record();
  PERFORM pg_temp.ad75_ok((hd2 ->> 'new')::boolean AND (hd2 ->> 'size')::bigint = sz + 1 AND (desk.fadm_name_head_audit() ->> 'ok')::boolean AND (desk.fadm_name_head_audit() ->> 'heads')::int >= 2, 'a grown log gets a larger head and the whole log audits (chain, every root, every consistency proof)');
  BEGIN INSERT INTO desk.fadm_name_head (tree_size, root, prev_hash, hash) VALUES (sz, rt, sha256('a'), sha256('b')); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a head that does not grow was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_head (tree_size, root, prev_hash, hash) VALUES (sz + 5, sha256('wrong'), sha256('a'), sha256('b')); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a head larger than the log was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN UPDATE desk.fadm_name_head SET root = sha256('forged'); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a head was changed (APPEND-ONLY broken)'; END IF; END;
  SELECT hh.id INTO head_id FROM desk.fadm_name_head hh ORDER BY hh.id DESC LIMIT 1;
  -- 37..41 the hybrid attestation of a head
  PERFORM pg_temp.ad75_ok((desk.fadm_name_head_attest_put(head_id, 'ad75-key-' || substr(sfx, 1, 8), decode(repeat('cd', 64), 'hex'), decode(repeat('ab', 3309), 'hex')) ->> 'ok')::boolean AND (desk.fadm_name_head_attest_put(head_id, 'ad75-key-' || substr(sfx, 1, 8), decode(repeat('cd', 64), 'hex'), decode(repeat('ab', 3309), 'hex')) ->> 'duplicate')::boolean, 'a head takes ONE hybrid attestation (Ed25519 64 bytes AND ML-DSA-65 3309 bytes) and a second try is a duplicate, not a second row');
  PERFORM pg_temp.ad75_ok(desk.fadm_name_head_attest_put(head_id + 100000, 'ad75-key-' || substr(sfx, 1, 8), decode(repeat('cd', 64), 'hex'), decode(repeat('ab', 3309), 'hex')) ->> 'why' = 'no_such_head' AND desk.fadm_name_head_attest_put(head_id, 'ad75-key-' || substr(sfx, 1, 8), decode(repeat('cd', 64), 'hex'), decode(repeat('ab', 100), 'hex')) ->> 'why' = 'bad_input', 'an unknown head and a short post-quantum signature are refused by the door');
  BEGIN INSERT INTO desk.fadm_name_head_attest (head_id, head_hash, alg, key_id, ed_sig, pq_sig) VALUES (head_id, sha256('not the head'), 'id-MLDSA65-Ed25519-SHA512', 'ad75-key-12345678', decode(repeat('cd', 64), 'hex'), decode(repeat('ab', 3309), 'hex')); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: an attestation bound to another hash was accepted (composite FOREIGN KEY broken)'; ELSIF SQLSTATE <> '23503' AND SQLSTATE <> '23505' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN INSERT INTO desk.fadm_name_head_attest (head_id, head_hash, alg, key_id, ed_sig, pq_sig) VALUES (head_id + 1, sha256('x'), 'id-MLDSA65-Ed25519-SHA512', 'ad75-key-12345678', decode(repeat('cd', 64), 'hex'), decode(repeat('ab', 10), 'hex')); RAISE EXCEPTION 'no refusal';
  EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a head with only the classical half of the hybrid signature was accepted'; ELSIF SQLSTATE <> '23514' THEN RAISE EXCEPTION 'AD75 selftest: refused for the wrong reason (%)', SQLSTATE; END IF; END;
  BEGIN UPDATE desk.fadm_name_head_attest SET key_id = 'changed-key-id'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: an attestation was changed (APPEND-ONLY broken)'; END IF; END;
  -- 42..52 the picture list: skeleton uniqueness, the Merkle root, the proof
  r := desk.fadm_photo_meta(d);
  PERFORM pg_temp.ad75_ok(desk.fadm_photo_meta(gen_random_uuid()) IS NULL AND desk.fadm_photo_meta(NULL) IS NULL, 'a stranger gets nothing');
  x := pg_temp.ad75_person(r, k);
  PERFORM pg_temp.ad75_ok(x ->> 'name' = nm_k AND (x ->> 'unique')::boolean AND (x ->> 'version')::int = 1 AND x ->> 'sha256' = encode(sha256(small), 'hex'), 'a person with a one-off name is listed with the name and unique = true');
  PERFORM pg_temp.ad75_ok(NOT (pg_temp.ad75_person(r, a) ->> 'unique')::boolean AND NOT (pg_temp.ad75_person(r, c) ->> 'unique')::boolean, 'two people with one name (case and end spaces ignored) are both NOT unique');
  PERFORM pg_temp.ad75_ok(NOT (pg_temp.ad75_person(r, b) ->> 'unique')::boolean, 'a colleague with a double space inside the name (no picture) still makes the name not unique: it looks the same on screen');
  PERFORM pg_temp.ad75_ok(NOT (pg_temp.ad75_person(r, g) ->> 'unique')::boolean AND NOT (pg_temp.ad75_person(r, h) ->> 'unique')::boolean AND lower(btrim(nm_g)) <> lower(btrim(nm_h)), 'the Cyrillic-A impersonation: the two names differ byte for byte, both are NOT unique, the browser will show initials for both');
  PERFORM pg_temp.ad75_ok(position('@' IN r::text) = 0 AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(r -> 'people') e2 CROSS JOIN LATERAL jsonb_object_keys(e2) ky WHERE ky NOT IN ('owner', 'version', 'sha256', 'name', 'unique')) AND NOT EXISTS (SELECT 1 FROM jsonb_object_keys(r) ky2 WHERE ky2 NOT IN ('people', 'size', 'root', 'log')) AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(r -> 'people') e2 WHERE e2 ->> 'owner' IN (d::text, f::text)), 'no picture bytes, no email address (only the closed key list, a random hex string can never trip it), and people without a picture are not listed');
  SELECT count(*), array_agg(rr.leaf ORDER BY rr.owner_id) INTO cnt, lv FROM desk.fadm_photo_list_rows() rr;
  PERFORM pg_temp.ad75_ok((r ->> 'size')::int = cnt AND r ->> 'root' = encode(desk.merkle_mth(lv, 0, cnt), 'hex') AND r -> 'log' ->> 'root' = (SELECT encode(hh.root, 'hex') FROM desk.fadm_name_head hh ORDER BY hh.id DESC LIMIT 1), 'the answer carries the RFC 9162 root of the whole list and the newest log head');
  x := desk.fadm_photo_list_inclusion(d, k);
  PERFORM pg_temp.ad75_ok(x ->> 'outcome' = 'ok' AND desk.merkle_verify_inclusion(decode(x ->> 'leaf', 'hex'), (x ->> 'index')::bigint, (x ->> 'size')::bigint, ARRAY(SELECT decode(p.v, 'hex') FROM jsonb_array_elements_text(x -> 'path') WITH ORDINALITY p(v, o) ORDER BY p.o), decode(x ->> 'root', 'hex')), 'the inclusion proof of one person verifies against the root');
  PERFORM pg_temp.ad75_ok(NOT desk.merkle_verify_inclusion('\x00'::bytea || sha256('forged'), (x ->> 'index')::bigint, (x ->> 'size')::bigint, ARRAY(SELECT decode(p.v, 'hex') FROM jsonb_array_elements_text(x -> 'path') WITH ORDINALITY p(v, o) ORDER BY p.o), decode(x ->> 'root', 'hex')) AND desk.fadm_photo_list_inclusion(d, d) ->> 'outcome' = 'not_listed' AND desk.fadm_photo_list_inclusion(gen_random_uuid(), k) IS NULL, 'a forged leaf does not verify, a person without a picture is not listed, a stranger gets nothing');
  big2 := '\x52494646'::bytea || '\x00100000'::bytea || '\x57454250'::bytea || decode(repeat('12', 400), 'hex'); small2 := '\x52494646'::bytea || '\x00100000'::bytea || '\x57454250'::bytea || decode(repeat('34', 200), 'hex');
  PERFORM desk.fadm_photo_put(k, 'req75-kkkkkkkkkkk2' || sfx, 'image/webp', big2, small2, sha256(big2), sha256(small2), 'clamav_clean');
  PERFORM pg_temp.ad75_ok(desk.fadm_photo_meta(d) ->> 'root' <> r ->> 'root', 'a new picture version changes the root of the list');
  -- 53..60 the self-audit
  PERFORM pg_temp.ad75_ok(desk.fadm_photo_names_classify(0, 0, 0, true, true) = 'all_clear' AND desk.fadm_photo_names_classify(1, 0, 0, true, true) = 'name_clash' AND desk.fadm_photo_names_classify(0, 2, 0, true, true) = 'lookalike_clash' AND desk.fadm_photo_names_classify(0, 0, 1, true, true) = 'invisible_name', 'the closed outcome words for a clean list, a twin, a lookalike and an invisible name');
  PERFORM pg_temp.ad75_ok(desk.fadm_photo_names_classify(0, 0, 0, false, true) = 'log_broken' AND desk.fadm_photo_names_classify(0, 0, 0, true, false) = 'head_broken' AND desk.fadm_photo_names_classify(3, 2, 1, false, false) = 'log_broken' AND desk.fadm_photo_names_classify(3, 2, 1, true, true) = 'name_clash' AND desk.fadm_photo_names_classify(NULL, NULL, NULL, NULL, NULL) = 'log_broken', 'broken evidence beats a clash, a clash beats a lookalike, an unknown input is never all_clear');
  SELECT count(*) INTO n0 FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken');
  aud := desk.fadm_photo_names_audit();
  SELECT count(*) INTO n1 FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken');
  PERFORM pg_temp.ad75_ok(aud ->> 'outcome' = 'name_clash' AND (aud ->> 'exact_hidden')::int >= 2 AND (aud ->> 'lookalike_hidden')::int >= 2 AND (aud -> 'clashing_names') @> to_jsonb(ARRAY[desk.fadm_name_skeleton(nm_a)]) AND (aud -> 'clashing_names') @> to_jsonb(ARRAY[desk.fadm_name_skeleton(nm_g)]) AND NOT ((aud -> 'clashing_names') @> to_jsonb(ARRAY[desk.fadm_name_skeleton(nm_k)])), 'the self-audit says name_clash, counts the exact twins and the lookalikes and names only the skeletons that clash');
  aud := desk.fadm_photo_names_audit();
  SELECT count(*) INTO n2 FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken');
  PERFORM pg_temp.ad75_ok(n1 - n0 IN (0, 1) AND n2 = n1 AND NOT (aud ->> 'logged')::boolean, 'the same outcome twice writes ONE ledger line (or none when the last line already said it), never a second');
  UPDATE desk.fadm_owner SET status = 'left' WHERE id IN (a, c);   -- the exact twins leave: only the lookalikes are left
  aud := desk.fadm_photo_names_audit();
  SELECT count(*) INTO n3 FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken');
  SELECT l.detail INTO lastdetail FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken') ORDER BY l.seq DESC LIMIT 1;
  PERFORM pg_temp.ad75_ok(aud ->> 'outcome' = 'lookalike_clash' AND (aud ->> 'logged')::boolean AND n3 = n2 + 1 AND lastdetail ->> 'outcome' = 'lookalike_clash', 'when the outcome changes a new ledger line is written');
  PERFORM pg_temp.ad75_ok(lastdetail::text NOT LIKE '%' || sfx || '%' AND lastdetail::text !~* '(@|selftest|anaya)' AND desk.fadm_ledger_verify(), 'the ledger line holds counts and a word, never a name or an email, and the ledger chain still recomputes');
  -- 61..63 the install part is idempotent, the grants are closed, the definers are hardened
  INSERT INTO desk.fadm_name_event (owner_id, kind, name, skeleton, active, valid_from) SELECT o.id, 'seen', o.display_name, desk.fadm_name_skeleton(o.display_name), o.active, o.created_at FROM desk.fadm_owner o WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_name_event ev WHERE ev.owner_id = o.id);
  GET DIAGNOSTICS rows_n = ROW_COUNT;
  PERFORM pg_temp.ad75_ok(rows_n = 0, 'the back-fill adds nothing the second time (every person already has a history)');
  PERFORM pg_temp.ad75_ok(has_function_privilege('desk_app', 'desk.fadm_photo_meta(uuid)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.fadm_photo_meta(uuid)', 'EXECUTE') AND NOT has_table_privilege('desk_app', 'desk.fadm_photo', 'SELECT')
    AND NOT EXISTS (SELECT 1 FROM pg_proc p WHERE p.pronamespace = 'desk'::regnamespace AND p.proname IN ('fadm_name_skeleton', 'fadm_name_as_of', 'fadm_name_event_verify', 'fadm_name_head_record', 'fadm_name_head_audit', 'fadm_name_head_attest_put', 'fadm_photo_list_rows', 'fadm_photo_list_inclusion', 'fadm_photo_names_audit', 'fadm_photo_names_classify', 'fadm_name_leaves') AND (has_function_privilege('desk_app', p.oid, 'EXECUTE') OR has_function_privilege('public', p.oid, 'EXECUTE')))
    AND NOT EXISTS (SELECT 1 FROM unnest(ARRAY['desk.fadm_name_event', 'desk.fadm_name_head', 'desk.fadm_name_head_attest']) t(n) WHERE has_table_privilege('desk_app', t.n, 'SELECT, INSERT, UPDATE, DELETE') OR has_table_privilege('public', t.n, 'SELECT')), 'REVOKE PUBLIC: the app role keeps the picture list door and nothing else; every new function and table is closed to the app role and to PUBLIC');
  PERFORM pg_temp.ad75_ok((SELECT count(*) FROM pg_proc p WHERE p.pronamespace = 'desk'::regnamespace AND p.proname IN ('fadm_photo_meta', 'fadm_photo_list_rows', 'fadm_photo_list_inclusion', 'fadm_photo_names_audit', 'fadm_name_as_of', 'fadm_name_event_chain', 'fadm_name_event_from_owner', 'fadm_name_head_chain', 'fadm_name_head_record', 'fadm_name_head_audit', 'fadm_name_head_attest_put', 'fadm_name_event_verify', 'fadm_name_leaves') AND p.prosecdef AND (SELECT bool_or(cf = 'search_path=pg_catalog, desk, pg_temp') FROM unnest(coalesce(p.proconfig, '{}')) cf)) = 13, 'all 13 SECURITY DEFINER doors pin search_path = pg_catalog, desk, pg_temp (pg_temp LAST)');
  -- 64 tamper evidence (last: it breaks the chain on purpose; everything is rolled back)
  ALTER TABLE desk.fadm_name_event DISABLE TRIGGER fadm_name_event_ro;
  UPDATE desk.fadm_name_event SET name = 'tampered' WHERE owner_id = k AND kind = 'seen';
  ALTER TABLE desk.fadm_name_event ENABLE TRIGGER fadm_name_event_ro;
  aud := desk.fadm_photo_names_audit();
  PERFORM pg_temp.ad75_ok(NOT desk.fadm_name_event_verify() AND aud ->> 'outcome' = 'log_broken' AND (SELECT l.kind FROM desk.fadm_ledger l WHERE l.kind IN ('photo.names_audit', 'photo.names_log_broken') ORDER BY l.seq DESC LIMIT 1) = 'photo.names_log_broken', 'a rewritten event is caught by the chain, the audit says log_broken and writes the high-severity line');
  RAISE EXCEPTION 'AD75 selftest passed, rolling back' USING ERRCODE = 'P0BFB';
EXCEPTION WHEN SQLSTATE 'P0BFB' THEN RAISE NOTICE 'AD75 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
