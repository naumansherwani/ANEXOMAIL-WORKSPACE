-- AD74 = AD01..AD73 CARRIED FORWARD (builds on AD01 desk.fadm_owner, AD02 desk.fadm_audit + desk.fadm_ledger_kind + desk.fadm_ledger_verify, AD03 desk.fadm_append_only_guard, AD09 desk.fadm_runbook_staff (the one "active staff member" test), AD53 desk.bridge_append_only (TRUNCATE guard), AD73 the per person server copy of the Hub settings).
-- AD74 (phase BL-29CC1-D5C PART 3f PROFILE PHOTO, SIDE: RESOLUTION HUB, his 8 Dec 2026 17:48 + 18:47 orders: every employee may have a photo, any normal picture up to 10 MB like Facebook, shrunk in the browser): THE SERVER RECORD OF EVERY PERSON'S PHOTO
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist PP-1..PP-9, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   1) desk.fadm_photo (append-only, hash-chained, one writer at a time): every photo a person ever set and every removal is a new VERSION; the newest version is the current photo (a removal row = no photo). Two sizes are kept: big 512 x 512 and small 96 x 96, both made by the BROWSER (EXIF and location gone, sRGB) and
--      both checked again here: the format MAGIC BYTES (WebP RIFF....WEBP or JPEG FF D8 FF), the byte size (big at most 256 KiB, small at most 32 KiB), the SHA-256 the browser sent against the SHA-256 computed here, and the clean answer of the virus scanner (ClamAV, run by the Rust door BEFORE this door is called). The original never leaves the browser. The file has NO name (a random id only), never the person's name.
--   2) STORED IN THE DESK'S OWN DATABASE (Desk isolation law, PP-5): the pictures are a few tens of KiB each, so they live in this table next to their SHA-256, forced RLS, no table right for the app role, never in a public folder, never behind a public address: the browser asks the signed door and the answer is verified by the kernel.
--   3) DOORS for the app role (every one takes the actor and touches only his own rows, except the read doors that any ACTIVE staff member may call, because a colleague's picture is shown next to his actions): fadm_photo_put, fadm_photo_remove, fadm_photo_get, fadm_photo_meta, fadm_photo_audit.
--   4) IDEMPOTENT: a request id on every upload (same id + same picture = the same result, same id + another picture = idempotency_conflict, 422 at the door); at most 10 changes per person per hour (slow_down).
--   5) LEDGER (counts and sizes only, never the picture): photo.set, photo.removed, photo.refused (why only).
-- ADVANCE-RESEARCH: [BL-29CC1-D5C 3f] record rec422: OWASP File Upload Cheat Sheet (content type from the client is not trusted, magic bytes, decode and RE-ENCODE to an allowed format to drop metadata, random server-made file name, size limits, authenticated upload and a check on every read, antivirus, serve through a handler that maps ids to files, never from the web root); IETF Idempotency-Key draft (same key + same payload = same result, other payload = 422); RFC 9162 style hash chain for the version log (as AD73); RFC 9530 Content-Digest checked at the Rust door; RFC 9421 hybrid Ed25519 AND ML-DSA-65 on every door (Rule 52).
-- SCHEMA-FIRST: read before writing: AD01 (desk.fadm_owner id, active), AD02 (desk.fadm_audit(actor, kind, detail) writes the ledger; only words on desk.fadm_ledger_kind), AD03 (desk.fadm_append_only_guard), AD09 (desk.fadm_runbook_staff(uuid)), AD53 (desk.bridge_append_only), AD73 (the pattern of the per person doors, the hash chain and the self audit that this file copies).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD74-check.sql
-- LEDGER: photo.set, photo.removed, photo.refused (kind and sizes only).
-- WHAT IT NEVER DOES: it never calls the founder side, never stores the original picture, never stores a file name, never serves a picture to anybody who is not an active staff member, never lets one person change another person's photo.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). The app role gets only the five doors; PUBLIC gets nothing; the table has forced RLS and the app role has no table right.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_owner') IS NULL OR to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL OR to_regprocedure('desk.fadm_runbook_staff(uuid)') IS NULL OR to_regprocedure('desk.fadm_append_only_guard()') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL OR to_regclass('desk.fadm_setting_key') IS NULL THEN
    RAISE EXCEPTION 'AD74 needs AD01, AD02, AD03, AD09, AD53 and AD73 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

-- 0) LEDGER WORDS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('photo.set', 'info', 'BL-29CC1-D5C 3f AD74: a person set a new profile photo (sizes only)'),
  ('photo.removed', 'info', 'BL-29CC1-D5C 3f AD74: a person removed his profile photo'),
  ('photo.refused', 'notice', 'BL-29CC1-D5C 3f AD74: a photo was refused (the reason only, never the picture)'),
  ('ad74.selftest', 'info', 'BL-29CC1-D5C 3f AD74 selftest line')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE PHOTO VERSIONS (append-only, hash-chained) ----------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_photo (
  id          bigserial PRIMARY KEY,
  owner_id    uuid NOT NULL REFERENCES desk.fadm_owner(id),
  version     integer NOT NULL CHECK (version >= 1),
  kind        text NOT NULL CHECK (kind IN ('set', 'remove')),
  request_id  text NOT NULL CHECK (request_id ~ '^[A-Za-z0-9_-]{16,64}$'),
  req_hash    bytea NOT NULL CHECK (length(req_hash) = 32),
  mime        text CHECK (mime IN ('image/webp', 'image/jpeg')),
  big         bytea CHECK (big IS NULL OR length(big) BETWEEN 100 AND 262144),
  small       bytea CHECK (small IS NULL OR length(small) BETWEEN 100 AND 32768),
  big_sha     bytea CHECK (big_sha IS NULL OR length(big_sha) = 32),
  small_sha   bytea CHECK (small_sha IS NULL OR length(small_sha) = 32),
  scan        text NOT NULL CHECK (scan IN ('clamav_clean', 'none')),
  created_at  timestamptz NOT NULL DEFAULT clock_timestamp(),
  prev_hash   bytea NOT NULL CHECK (length(prev_hash) = 32),
  hash        bytea NOT NULL CHECK (length(hash) = 32),
  UNIQUE (owner_id, version),
  UNIQUE (owner_id, request_id),
  -- a photo row carries both sizes, both digests that match the bytes, the format magic bytes and the clean scan; a removal row carries nothing
  CHECK ((kind = 'remove' AND mime IS NULL AND big IS NULL AND small IS NULL AND big_sha IS NULL AND small_sha IS NULL AND scan = 'none')
      OR (kind = 'set' AND mime IS NOT NULL AND big IS NOT NULL AND small IS NOT NULL AND big_sha IS NOT NULL AND small_sha IS NOT NULL AND scan = 'clamav_clean'
          AND sha256(big) = big_sha AND sha256(small) = small_sha
          AND ((mime = 'image/webp' AND substring(big from 1 for 4) = '\x52494646'::bytea AND substring(big from 9 for 4) = '\x57454250'::bytea AND substring(small from 1 for 4) = '\x52494646'::bytea AND substring(small from 9 for 4) = '\x57454250'::bytea)
            OR (mime = 'image/jpeg' AND substring(big from 1 for 3) = '\xffd8ff'::bytea AND substring(small from 1 for 3) = '\xffd8ff'::bytea))))
);
CREATE INDEX IF NOT EXISTS fadm_photo_owner_ix ON desk.fadm_photo (owner_id, version DESC);
DROP TRIGGER IF EXISTS fadm_photo_ro ON desk.fadm_photo;
CREATE TRIGGER fadm_photo_ro BEFORE UPDATE OR DELETE ON desk.fadm_photo FOR EACH ROW EXECUTE FUNCTION desk.fadm_append_only_guard();
DROP TRIGGER IF EXISTS fadm_photo_tr ON desk.fadm_photo;
CREATE TRIGGER fadm_photo_tr BEFORE TRUNCATE ON desk.fadm_photo FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

-- the hash covers the version facts and BOTH digests (never the bytes themselves; the bytes are bound through their digests and the CHECK above)
CREATE OR REPLACE FUNCTION desk.fadm_photo_hash(p_owner uuid, p_version integer, p_kind text, p_request text, p_req_hash bytea, p_mime text, p_big_sha bytea, p_small_sha bytea, p_scan text, p_at timestamptz, p_prev bytea) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(convert_to('anexomail.desk.photo.v1' || chr(31) || p_owner::text || chr(31) || p_version::text || chr(31) || p_kind || chr(31) || p_request || chr(31) || encode(p_req_hash, 'hex') || chr(31) || coalesce(p_mime, '-') || chr(31) ||
    coalesce(encode(p_big_sha, 'hex'), '-') || chr(31) || coalesce(encode(p_small_sha, 'hex'), '-') || chr(31) || p_scan || chr(31) || ((extract(epoch FROM p_at) * 1000000)::bigint)::text || chr(31) || encode(p_prev, 'hex'), 'UTF8')) $f$;

CREATE OR REPLACE FUNCTION desk.fadm_photo_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_photo.chain'));   -- one writer at a time, so the chain has no fork
  SELECT p.hash INTO prev FROM desk.fadm_photo p ORDER BY p.id DESC LIMIT 1;
  NEW.prev_hash := coalesce(prev, sha256(convert_to('anexomail.desk.photo.genesis.v1', 'UTF8')));
  NEW.hash := desk.fadm_photo_hash(NEW.owner_id, NEW.version, NEW.kind, NEW.request_id, NEW.req_hash, NEW.mime, NEW.big_sha, NEW.small_sha, NEW.scan, NEW.created_at, NEW.prev_hash);
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_photo_chain ON desk.fadm_photo;
CREATE TRIGGER fadm_photo_chain BEFORE INSERT ON desk.fadm_photo FOR EACH ROW EXECUTE FUNCTION desk.fadm_photo_chain();

CREATE OR REPLACE FUNCTION desk.fadm_photo_chain_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE e record; prev bytea := sha256(convert_to('anexomail.desk.photo.genesis.v1', 'UTF8'));
BEGIN
  FOR e IN SELECT * FROM desk.fadm_photo ORDER BY id LOOP
    IF e.prev_hash <> prev OR e.hash <> desk.fadm_photo_hash(e.owner_id, e.version, e.kind, e.request_id, e.req_hash, e.mime, e.big_sha, e.small_sha, e.scan, e.created_at, e.prev_hash) THEN RETURN false; END IF;
    IF e.kind = 'set' AND (sha256(e.big) <> e.big_sha OR sha256(e.small) <> e.small_sha) THEN RETURN false; END IF;
    prev := e.hash;
  END LOOP;
  RETURN true;
END $f$;

ALTER TABLE desk.fadm_photo ENABLE ROW LEVEL SECURITY; ALTER TABLE desk.fadm_photo FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_photo FROM PUBLIC;
REVOKE ALL ON desk.fadm_photo FROM desk_app;
REVOKE ALL ON SEQUENCE desk.fadm_photo_id_seq FROM PUBLIC;
REVOKE ALL ON SEQUENCE desk.fadm_photo_id_seq FROM desk_app;

-- 2) THE DOORS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the CURRENT photo of one person: the newest version, none when that version is a removal
CREATE OR REPLACE FUNCTION desk.fadm_photo_current(p_owner uuid) RETURNS desk.fadm_photo LANGUAGE sql STABLE SET search_path = pg_catalog, desk AS $f$
  SELECT p FROM desk.fadm_photo p WHERE p.owner_id = p_owner ORDER BY p.version DESC LIMIT 1 $f$;

-- upload: the Rust door has already checked the signed request, the Content-Digest, the size and the dimensions and has had the virus scanner say clean (p_scanned = 'clamav_clean')
CREATE OR REPLACE FUNCTION desk.fadm_photo_put(p_actor uuid, p_request_id text, p_mime text, p_big bytea, p_small bytea, p_big_sha bytea, p_small_sha bytea, p_scanned text) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '8s' AS $f$
DECLARE rh bytea; old desk.fadm_photo%ROWTYPE; v integer; why text := NULL;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  IF p_request_id IS NULL OR p_request_id !~ '^[A-Za-z0-9_-]{16,64}$' OR p_mime IS NULL OR p_mime NOT IN ('image/webp', 'image/jpeg') OR p_big IS NULL OR p_small IS NULL OR p_big_sha IS NULL OR p_small_sha IS NULL THEN why := 'bad_input';
  ELSIF p_scanned IS DISTINCT FROM 'clamav_clean' THEN why := 'not_scanned';
  ELSIF length(p_big) NOT BETWEEN 100 AND 262144 OR length(p_small) NOT BETWEEN 100 AND 32768 THEN why := 'too_big';
  ELSIF sha256(p_big) <> p_big_sha OR sha256(p_small) <> p_small_sha THEN why := 'digest_mismatch';
  ELSIF NOT ((p_mime = 'image/webp' AND substring(p_big from 1 for 4) = '\x52494646'::bytea AND substring(p_big from 9 for 4) = '\x57454250'::bytea AND substring(p_small from 1 for 4) = '\x52494646'::bytea AND substring(p_small from 9 for 4) = '\x57454250'::bytea)
          OR (p_mime = 'image/jpeg' AND substring(p_big from 1 for 3) = '\xffd8ff'::bytea AND substring(p_small from 1 for 3) = '\xffd8ff'::bytea)) THEN why := 'not_a_picture';
  END IF;
  IF why IS NOT NULL THEN
    PERFORM desk.fadm_audit(p_actor, 'photo.refused', jsonb_build_object('why', why));
    RETURN jsonb_build_object('why', why);
  END IF;
  rh := sha256(convert_to('anexomail.desk.photo.req.v1' || chr(31) || 'set' || chr(31) || p_mime || chr(31) || encode(p_big_sha, 'hex') || chr(31) || encode(p_small_sha, 'hex'), 'UTF8'));
  SELECT * INTO old FROM desk.fadm_photo WHERE owner_id = p_actor AND request_id = p_request_id;
  IF FOUND THEN
    IF old.req_hash = rh THEN RETURN jsonb_build_object('ok', true, 'duplicate', true, 'version', old.version); END IF;
    RETURN jsonb_build_object('why', 'idempotency_conflict');
  END IF;
  IF (SELECT count(*) FROM desk.fadm_photo WHERE owner_id = p_actor AND created_at > clock_timestamp() - interval '1 hour') >= 10 THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  v := coalesce((SELECT max(version) FROM desk.fadm_photo WHERE owner_id = p_actor), 0) + 1;
  INSERT INTO desk.fadm_photo (owner_id, version, kind, request_id, req_hash, mime, big, small, big_sha, small_sha, scan, prev_hash, hash)
    VALUES (p_actor, v, 'set', p_request_id, rh, p_mime, p_big, p_small, p_big_sha, p_small_sha, 'clamav_clean', decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));
  PERFORM desk.fadm_audit(p_actor, 'photo.set', jsonb_build_object('version', v, 'big_bytes', length(p_big), 'small_bytes', length(p_small)));
  RETURN jsonb_build_object('ok', true, 'duplicate', false, 'version', v);
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_photo_remove(p_actor uuid, p_request_id text) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE rh bytea; old desk.fadm_photo%ROWTYPE; cur desk.fadm_photo%ROWTYPE; v integer;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  IF p_request_id IS NULL OR p_request_id !~ '^[A-Za-z0-9_-]{16,64}$' THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  rh := sha256(convert_to('anexomail.desk.photo.req.v1' || chr(31) || 'remove', 'UTF8'));
  SELECT * INTO old FROM desk.fadm_photo WHERE owner_id = p_actor AND request_id = p_request_id;
  IF FOUND THEN
    IF old.req_hash = rh THEN RETURN jsonb_build_object('ok', true, 'duplicate', true, 'version', old.version); END IF;
    RETURN jsonb_build_object('why', 'idempotency_conflict');
  END IF;
  cur := desk.fadm_photo_current(p_actor);
  IF cur.id IS NULL OR cur.kind = 'remove' THEN RETURN jsonb_build_object('why', 'no_photo'); END IF;
  IF (SELECT count(*) FROM desk.fadm_photo WHERE owner_id = p_actor AND created_at > clock_timestamp() - interval '1 hour') >= 10 THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  v := cur.version + 1;
  INSERT INTO desk.fadm_photo (owner_id, version, kind, request_id, req_hash, scan, prev_hash, hash)
    VALUES (p_actor, v, 'remove', p_request_id, rh, 'none', decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));
  PERFORM desk.fadm_audit(p_actor, 'photo.removed', jsonb_build_object('version', v));
  RETURN jsonb_build_object('ok', true, 'duplicate', false, 'version', v);
END $f$;

-- read one picture: any ACTIVE staff member may see a colleague's photo (it is shown next to his actions); NULL = the caller is not staff; {"none": true} = that person has no photo
CREATE OR REPLACE FUNCTION desk.fadm_photo_get(p_actor uuid, p_target uuid, p_size text) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE cur desk.fadm_photo%ROWTYPE; b bytea;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  IF p_target IS NULL OR p_size IS NULL OR p_size NOT IN ('small', 'big') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT desk.fadm_runbook_staff(p_target) THEN RETURN jsonb_build_object('none', true); END IF;
  cur := desk.fadm_photo_current(p_target);
  IF cur.id IS NULL OR cur.kind = 'remove' THEN RETURN jsonb_build_object('none', true); END IF;
  b := CASE p_size WHEN 'big' THEN cur.big ELSE cur.small END;
  RETURN jsonb_build_object('ok', true, 'owner', p_target, 'version', cur.version, 'mime', cur.mime, 'size', p_size, 'sha256', encode(CASE p_size WHEN 'big' THEN cur.big_sha ELSE cur.small_sha END, 'hex'), 'b64', translate(encode(b, 'base64'), E'\n', ''));
END $f$;

-- who has a photo and which version (no picture bytes): the browser uses it to fetch only what changed
CREATE OR REPLACE FUNCTION desk.fadm_photo_meta(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  RETURN jsonb_build_object('people', coalesce((SELECT jsonb_agg(jsonb_build_object('owner', o.id, 'version', c.version, 'sha256', encode(c.small_sha, 'hex')) ORDER BY o.id)
    FROM desk.fadm_owner o CROSS JOIN LATERAL (SELECT p.version, p.kind, p.small_sha FROM desk.fadm_photo p WHERE p.owner_id = o.id ORDER BY p.version DESC LIMIT 1) c
    WHERE o.active AND c.kind = 'set'), '[]'::jsonb));
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_photo_audit() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT jsonb_build_object(
    'versions', (SELECT count(*) FROM desk.fadm_photo),
    'with_photo', (SELECT count(*) FROM (SELECT DISTINCT ON (owner_id) owner_id, kind FROM desk.fadm_photo ORDER BY owner_id, version DESC) x WHERE x.kind = 'set'),
    'chain_ok', desk.fadm_photo_chain_verify(),
    'forced_rls', (SELECT count(*) FROM pg_class c WHERE c.oid = to_regclass('desk.fadm_photo') AND c.relrowsecurity AND c.relforcerowsecurity)) $f$;

-- 3) GRANTS: the app role gets exactly the five doors; every inner function is closed -----------------------------------------------------------------------------------------------------------------
REVOKE ALL ON FUNCTION desk.fadm_photo_hash(uuid,integer,text,text,bytea,text,bytea,bytea,text,timestamptz,bytea), desk.fadm_photo_chain(), desk.fadm_photo_chain_verify(), desk.fadm_photo_current(uuid),
  desk.fadm_photo_put(uuid,text,text,bytea,bytea,bytea,bytea,text), desk.fadm_photo_remove(uuid,text), desk.fadm_photo_get(uuid,uuid,text), desk.fadm_photo_meta(uuid), desk.fadm_photo_audit() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.fadm_photo_hash(uuid,integer,text,text,bytea,text,bytea,bytea,text,timestamptz,bytea), desk.fadm_photo_chain(), desk.fadm_photo_chain_verify(), desk.fadm_photo_current(uuid) FROM desk_app;
GRANT EXECUTE ON FUNCTION desk.fadm_photo_put(uuid,text,text,bytea,bytea,bytea,bytea,text), desk.fadm_photo_remove(uuid,text), desk.fadm_photo_get(uuid,uuid,text), desk.fadm_photo_meta(uuid), desk.fadm_photo_audit() TO desk_app;

-- SELFTEST (rolled back; P0BFB = success) -------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad74_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD74 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE sfx text := replace(gen_random_uuid()::text, '-', ''); a uuid; b uuid; r jsonb; n integer; big bytea; small bytea; big2 bytea; jbig bytea; jsmall bytea; i integer;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a74-' || sfx || '@selftest.invalid', 'Selftest A', 'agent', NULL, true, 'active', true) RETURNING id INTO a;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('b74-' || sfx || '@selftest.invalid', 'Selftest B', 'agent', NULL, true, 'active', true) RETURNING id INTO b;
  -- WebP-shaped test bytes: RIFF + 4 length bytes + WEBP + filler (the real format check is the magic bytes; the real decode happens in the browser and in the Rust door)
  big := '\x52494646'::bytea || '\x00100000'::bytea || '\x57454250'::bytea || decode(repeat('ab', 400), 'hex');
  big2 := '\x52494646'::bytea || '\x00100000'::bytea || '\x57454250'::bytea || decode(repeat('cd', 400), 'hex');
  small := '\x52494646'::bytea || '\x00100000'::bytea || '\x57454250'::bytea || decode(repeat('ef', 200), 'hex');
  jbig := '\xffd8ff'::bytea || decode(repeat('12', 400), 'hex'); jsmall := '\xffd8ff'::bytea || decode(repeat('34', 200), 'hex');
  PERFORM pg_temp.ad74_ok(desk.fadm_photo_put(gen_random_uuid(), 'req74-aaaaaaaaaaaa' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean') IS NULL, 'a stranger gets nothing');
  r := desk.fadm_photo_put(a, 'req74-aaaaaaaaaaaa' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM pg_temp.ad74_ok((r ->> 'ok')::boolean AND NOT (r ->> 'duplicate')::boolean AND (r ->> 'version')::int = 1, 'a photo is stored as version 1');
  r := desk.fadm_photo_put(a, 'req74-aaaaaaaaaaaa' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM pg_temp.ad74_ok((r ->> 'duplicate')::boolean AND (SELECT count(*) FROM desk.fadm_photo WHERE owner_id = a) = 1, 'the same request id and picture = the same result, nothing added');
  PERFORM pg_temp.ad74_ok(desk.fadm_photo_put(a, 'req74-aaaaaaaaaaaa' || sfx, 'image/webp', big2, small, sha256(big2), sha256(small), 'clamav_clean') ->> 'why' = 'idempotency_conflict', 'the same request id with another picture is refused');
  PERFORM pg_temp.ad74_ok(desk.fadm_photo_put(a, 'req74-bbbbbbbbbbbb' || sfx, 'image/webp', big, small, sha256(big), sha256(small), NULL) ->> 'why' = 'not_scanned', 'a picture the scanner did not clear is refused');
  PERFORM pg_temp.ad74_ok(desk.fadm_photo_put(a, 'req74-bbbbbbbbbbbb' || sfx, 'image/webp', big, small, sha256(small), sha256(small), 'clamav_clean') ->> 'why' = 'digest_mismatch', 'a wrong SHA-256 is refused');
  PERFORM pg_temp.ad74_ok(desk.fadm_photo_put(a, 'req74-bbbbbbbbbbbb' || sfx, 'image/webp', '\x4d5a'::bytea || decode(repeat('00', 400), 'hex'), small, sha256('\x4d5a'::bytea || decode(repeat('00', 400), 'hex')), sha256(small), 'clamav_clean') ->> 'why' = 'not_a_picture', 'wrong magic bytes (an exe) are refused');
  PERFORM pg_temp.ad74_ok(desk.fadm_photo_put(a, 'req74-bbbbbbbbbbbb' || sfx, 'image/gif', big, small, sha256(big), sha256(small), 'clamav_clean') ->> 'why' = 'bad_input', 'a format outside the list is refused');
  PERFORM pg_temp.ad74_ok(desk.fadm_photo_put(a, 'req74-bbbbbbbbbbbb' || sfx, 'image/webp', big || decode(repeat('00', 270000), 'hex'), small, sha256(big || decode(repeat('00', 270000), 'hex')), sha256(small), 'clamav_clean') ->> 'why' = 'too_big', 'a big picture over 256 KiB is refused');
  PERFORM pg_temp.ad74_ok(desk.fadm_photo_put(a, 'short', 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean') ->> 'why' = 'bad_input', 'a short request id is refused');
  -- a new version (jpeg this time) and the read doors
  r := desk.fadm_photo_put(a, 'req74-cccccccccccc' || sfx, 'image/jpeg', jbig, jsmall, sha256(jbig), sha256(jsmall), 'clamav_clean');
  PERFORM pg_temp.ad74_ok((r ->> 'version')::int = 2, 'a second photo is version 2');
  r := desk.fadm_photo_get(b, a, 'small');
  PERFORM pg_temp.ad74_ok((r ->> 'ok')::boolean AND r ->> 'mime' = 'image/jpeg' AND decode(r ->> 'b64', 'base64') = jsmall AND r ->> 'sha256' = encode(sha256(jsmall), 'hex') AND (r ->> 'version')::int = 2, 'a colleague reads the newest small picture, bytes and digest equal');
  r := desk.fadm_photo_get(b, a, 'big');
  PERFORM pg_temp.ad74_ok(decode(r ->> 'b64', 'base64') = jbig, 'the big picture is the one that was stored');
  PERFORM pg_temp.ad74_ok(desk.fadm_photo_get(gen_random_uuid(), a, 'small') IS NULL, 'a stranger can not read a picture');
  PERFORM pg_temp.ad74_ok(desk.fadm_photo_get(b, a, 'huge') ->> 'why' = 'bad_input' AND (desk.fadm_photo_get(a, b, 'small') ->> 'none')::boolean, 'a bad size is refused and a person with no photo answers none');
  PERFORM pg_temp.ad74_ok((SELECT count(*) FROM jsonb_array_elements(desk.fadm_photo_meta(b) -> 'people') x WHERE x ->> 'owner' = a::text) = 1 AND NOT (desk.fadm_photo_meta(b)::text ~* 'b64'), 'the meta list names who has a photo and carries no picture bytes');
  -- remove
  PERFORM pg_temp.ad74_ok(desk.fadm_photo_remove(b, 'req74-dddddddddddd' || sfx) ->> 'why' = 'no_photo', 'a person without a photo can not remove one');
  r := desk.fadm_photo_remove(a, 'req74-eeeeeeeeeeee' || sfx);
  PERFORM pg_temp.ad74_ok((r ->> 'ok')::boolean AND (r ->> 'version')::int = 3 AND (desk.fadm_photo_get(b, a, 'small') ->> 'none')::boolean AND (SELECT count(*) FROM jsonb_array_elements(desk.fadm_photo_meta(b) -> 'people') x WHERE x ->> 'owner' = a::text) = 0, 'removal is a new version and the picture is gone for everybody');
  PERFORM pg_temp.ad74_ok((desk.fadm_photo_remove(a, 'req74-eeeeeeeeeeee' || sfx) ->> 'duplicate')::boolean, 'the same removal request twice = the same result');
  -- rate limit: ten changes an hour
  FOR i IN 1..8 LOOP
    r := desk.fadm_photo_put(a, 'req74-rate' || lpad(i::text, 2, '0') || '00000000' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  END LOOP;
  PERFORM pg_temp.ad74_ok(desk.fadm_photo_put(a, 'req74-ratezzzzzzzz' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean') ->> 'why' = 'slow_down', 'more than ten changes an hour are refused');
  -- table facts: no row may carry bytes that do not match its digest, a bad row is refused by the table itself
  BEGIN INSERT INTO desk.fadm_photo (owner_id, version, kind, request_id, req_hash, mime, big, small, big_sha, small_sha, scan, prev_hash, hash) VALUES (b, 1, 'set', 'req74-ffffffffffff' || sfx, sha256('x'), 'image/webp', big, small, sha256(small), sha256(small), 'clamav_clean', sha256('x'), sha256('x')); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN INSERT INTO desk.fadm_photo (owner_id, version, kind, request_id, req_hash, mime, big, small, big_sha, small_sha, scan, prev_hash, hash) VALUES (b, 1, 'set', 'req74-gggggggggggg' || sfx, sha256('x'), 'image/webp', big, small, sha256(big), sha256(small), 'none', sha256('x'), sha256('x')); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN check_violation THEN NULL; END;
  -- ledger, chain, immutability, privileges, forced RLS
  PERFORM pg_temp.ad74_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'photo.set') >= 2 AND (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'photo.removed') >= 1 AND (SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'photo.refused') >= 5
    AND NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind LIKE 'photo.%' AND detail::text ~* '(b64|RIFF|abab)'), 'every step leaves a ledger line with sizes and reasons only, never the picture');
  PERFORM pg_temp.ad74_ok(desk.fadm_photo_chain_verify() AND desk.fadm_ledger_verify(), 'the version chain and the ledger recompute');
  n := (SELECT count(*) FROM desk.fadm_photo);
  BEGIN UPDATE desk.fadm_photo SET scan = 'none'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD74 selftest: a photo version was changed'; END IF; END;
  BEGIN DELETE FROM desk.fadm_photo; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD74 selftest: a photo version was deleted'; END IF; END;
  PERFORM pg_temp.ad74_ok((SELECT count(*) FROM desk.fadm_photo) = n, 'photo versions can not be changed or removed');
  PERFORM pg_temp.ad74_ok(NOT has_function_privilege('public', 'desk.fadm_photo_put(uuid,text,text,bytea,bytea,bytea,bytea,text)', 'EXECUTE') AND NOT has_table_privilege('desk_app', 'desk.fadm_photo', 'SELECT') AND NOT has_table_privilege('desk_app', 'desk.fadm_photo', 'INSERT')
    AND has_function_privilege('desk_app', 'desk.fadm_photo_get(uuid,uuid,text)', 'EXECUTE') AND NOT has_function_privilege('desk_app', 'desk.fadm_photo_current(uuid)', 'EXECUTE'), 'the app role has the five doors and no table right');
  PERFORM pg_temp.ad74_ok((desk.fadm_photo_audit() ->> 'forced_rls')::int = 1 AND (desk.fadm_photo_audit() ->> 'chain_ok')::boolean, 'the self-audit door answers whole');
  RAISE EXCEPTION 'AD74 selftest passed, rolling back' USING ERRCODE = 'P0BFB';
EXCEPTION WHEN SQLSTATE 'P0BFB' THEN RAISE NOTICE 'AD74 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
