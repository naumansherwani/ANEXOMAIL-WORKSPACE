-- AD75 = AD01..AD74 CARRIED FORWARD (builds on AD01 desk.fadm_owner (id, display_name, active), AD02 desk.fadm_audit, AD03 desk.fadm_append_only_guard, AD09 desk.fadm_runbook_staff, AD74 desk.fadm_photo + the five photo doors + desk.fadm_photo_audit; every older file is untouched)
-- AD75 (phase BL-29CC1-D5C PART 3f COLLEAGUES' PHOTOS, SIDE: RESOLUTION HUB, his 8 Dec 2026 21:21 + 22:27 orders: the Team page and the case timeline show a colleague's picture next to his name; his question 'ID kahan se aaye ga': the id already exists, but those two installed signed answers carry NAMES only)
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist PP-21, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   1) desk.fadm_photo_meta(actor) is REPLACED by a version that also says, for every person who has a picture, the display name and whether that name is UNIQUE among the active staff (compared without case and without end spaces). Nothing else changes: same arguments, same grants, still no picture bytes, still only for an ACTIVE staff member.
--   2) The browser shows a colleague's picture beside a NAME only when the name is unique. Two people with one name, or any doubt, = initials. A guess is never shown (an audit view that shows the wrong person is worse than no picture).
--   3) No installed answer is touched: the Team page and the case timeline keep the answers they have; the browser joins the name to the picture list it already fetches every two minutes.
--   4) desk.fadm_photo_names_audit() = the SELF-AUDIT of that bridge: it says, with a CLOSED outcome word (all_clear or name_clash), how many pictures the bridge has to hide because two active people share a name, and which names. The installer and the CHECK file run it; the app role does not get it. The owner can then rename one of the two people and both pictures show.
--   5) The table rules of AD74 are asserted again here, so a later change can not loosen them unseen: forced row level security on desk.fadm_photo (re-asserted below, harmless when already set), the foreign key to the owner, the append-only trigger.
-- ADVANCE-RESEARCH: [BL-29CC1-D5C PP-21] web search 8 Dec 2026: audit and activity-feed practice (a support-desk community post 'the Audit Log is not an actual audit log due to wrong actor names', a game-platform forum post on display names used inconsistently in audit logs, activity-feed storage guides): display names change and repeat, so a view that joins by name can show the wrong person; the stable actor id is the right key. RESULT: the stable key stays the owner id inside this file (meta still lists the owner id), the name join is only a bridge for the two older answers and is limited to names that are provably unique; the next change of those two answers adds the actor id (open item, told to him). The self-audit door (item 4) follows the same practice: a join that can silently fail must be able to report how often it does.
-- SCHEMA-FIRST: read before writing: AD01 (desk.fadm_owner id uuid, display_name text 1..80, active boolean), AD03 (desk.fadm_append_only_guard), AD09 (desk.fadm_runbook_staff(uuid) = is this actor active staff), AD74 (desk.fadm_photo versions, kind set/remove, owner_id REFERENCES desk.fadm_owner, trigger fadm_photo_ro, forced RLS; desk.fadm_photo_meta(uuid) as installed on 8 Dec: people = owner, version, sha256).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD75-check.sql
-- LEDGER: none (read doors only; AD74 already writes photo.set, photo.removed, photo.refused).
-- WHAT IT NEVER DOES: never returns picture bytes, never returns an email address, never answers a person who is not active staff, never calls the founder side.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). The app role keeps exactly the five AD74 doors; PUBLIC gets nothing; the self-audit door is for the installer and the CHECK file only.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_owner') IS NULL OR to_regclass('desk.fadm_photo') IS NULL OR to_regprocedure('desk.fadm_photo_meta(uuid)') IS NULL OR to_regprocedure('desk.fadm_runbook_staff(uuid)') IS NULL OR to_regprocedure('desk.fadm_photo_remove(uuid,text)') IS NULL THEN
    RAISE EXCEPTION 'AD75 needs AD01, AD09 and AD74 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

-- the table rules of AD74 stay as strict as AD74 made them (re-asserted, harmless when already set)
ALTER TABLE desk.fadm_photo ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_photo FORCE ROW LEVEL SECURITY;

-- who has a photo, which version, under which name, and whether that name is unique among the active staff (no picture bytes, no email)
CREATE OR REPLACE FUNCTION desk.fadm_photo_meta(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  RETURN jsonb_build_object('people', coalesce((SELECT jsonb_agg(jsonb_build_object(
      'owner', o.id, 'version', c.version, 'sha256', encode(c.small_sha, 'hex'),
      'name', o.display_name,
      'unique', (SELECT count(*) FROM desk.fadm_owner q WHERE q.active AND lower(btrim(q.display_name)) = lower(btrim(o.display_name))) = 1) ORDER BY o.id)
    FROM desk.fadm_owner o CROSS JOIN LATERAL (SELECT p.version, p.kind, p.small_sha FROM desk.fadm_photo p WHERE p.owner_id = o.id ORDER BY p.version DESC LIMIT 1) c
    WHERE o.active AND c.kind = 'set'), '[]'::jsonb));
END $f$;

REVOKE ALL ON FUNCTION desk.fadm_photo_meta(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION desk.fadm_photo_meta(uuid) TO desk_app;

-- THE SELF-AUDIT OF THE NAME BRIDGE: how many pictures does the bridge have to hide because two active people share a name? (installer + CHECK only; names are lower-cased keys, nothing else)
CREATE OR REPLACE FUNCTION desk.fadm_photo_names_audit() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
  WITH act AS (SELECT lower(btrim(display_name)) AS k, count(*) AS n FROM desk.fadm_owner WHERE active GROUP BY 1),
       pics AS (SELECT lower(btrim(o.display_name)) AS k FROM desk.fadm_owner o CROSS JOIN LATERAL (SELECT p.kind FROM desk.fadm_photo p WHERE p.owner_id = o.id ORDER BY p.version DESC LIMIT 1) c WHERE o.active AND c.kind = 'set'),
       hid  AS (SELECT p.k FROM pics p JOIN act a ON a.k = p.k WHERE a.n > 1)
  SELECT jsonb_build_object(
    'outcome', CASE WHEN EXISTS (SELECT 1 FROM hid) THEN 'name_clash' ELSE 'all_clear' END,
    'with_photo', (SELECT count(*) FROM pics),
    'hidden_by_name', (SELECT count(*) FROM hid),
    'clashing_names', coalesce((SELECT jsonb_agg(DISTINCT h.k ORDER BY h.k) FROM hid h), '[]'::jsonb))
$f$;

REVOKE ALL ON FUNCTION desk.fadm_photo_names_audit() FROM PUBLIC;

-- SELFTEST (rolled back; P0BFB = success) -------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad75_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD75 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE sfx text := replace(gen_random_uuid()::text, '-', ''); a uuid; b uuid; c uuid; d uuid; e uuid; f uuid; r jsonb; aud jsonb; big bytea; small bytea; x jsonb; nm_a text; nm_b text;
BEGIN
  nm_a := 'Zed Same ' || sfx; nm_b := 'Ayesha Only ' || sfx;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a75-' || sfx || '@selftest.invalid', nm_a, 'agent', NULL, true, 'active', true) RETURNING id INTO a;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('b75-' || sfx || '@selftest.invalid', nm_b, 'agent', NULL, true, 'active', true) RETURNING id INTO b;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('c75-' || sfx || '@selftest.invalid', ' zed same ' || sfx || ' ', 'agent', NULL, true, 'active', true) RETURNING id INTO c;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('d75-' || sfx || '@selftest.invalid', 'Viewer ' || sfx, 'agent', NULL, true, 'active', true) RETURNING id INTO d;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('f75-' || sfx || '@selftest.invalid', 'Ayesha  Only ' || sfx, 'agent', NULL, true, 'active', true) RETURNING id INTO f;   -- one more space INSIDE the name = a different name
  big := '\x52494646'::bytea || '\x00100000'::bytea || '\x57454250'::bytea || decode(repeat('ab', 400), 'hex');
  small := '\x52494646'::bytea || '\x00100000'::bytea || '\x57454250'::bytea || decode(repeat('ef', 200), 'hex');
  PERFORM desk.fadm_photo_put(a, 'req75-aaaaaaaaaaaa' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM desk.fadm_photo_put(b, 'req75-bbbbbbbbbbbb' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  PERFORM desk.fadm_photo_put(c, 'req75-cccccccccccc' || sfx, 'image/webp', big, small, sha256(big), sha256(small), 'clamav_clean');
  -- 1..5 the list itself
  PERFORM pg_temp.ad75_ok(desk.fadm_photo_meta(gen_random_uuid()) IS NULL AND desk.fadm_photo_meta(NULL) IS NULL, 'a stranger gets nothing');
  r := desk.fadm_photo_meta(d);
  SELECT e2 INTO x FROM jsonb_array_elements(r -> 'people') e2 WHERE e2 ->> 'owner' = b::text;
  PERFORM pg_temp.ad75_ok(x ->> 'name' = nm_b AND (x ->> 'unique')::boolean AND (x ->> 'version')::int = 1 AND x ->> 'sha256' = encode(sha256(small), 'hex'), 'a person with a one-off name is listed with the name and unique = true, even beside a differently spelled neighbour (one extra inner space is another name)');
  SELECT e2 INTO x FROM jsonb_array_elements(r -> 'people') e2 WHERE e2 ->> 'owner' = a::text;
  PERFORM pg_temp.ad75_ok(NOT (x ->> 'unique')::boolean, 'two people with one name (case and end spaces ignored) are both NOT unique');
  SELECT e2 INTO x FROM jsonb_array_elements(r -> 'people') e2 WHERE e2 ->> 'owner' = c::text;
  PERFORM pg_temp.ad75_ok(NOT (x ->> 'unique')::boolean, 'the second one with the same name is not unique either');
  PERFORM pg_temp.ad75_ok(NOT (r::text ~* '(b64|@selftest|RIFF|email)'), 'no picture bytes and no email address in the answer');
  PERFORM pg_temp.ad75_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(r -> 'people') e2 WHERE e2 ->> 'owner' IN (d::text, f::text)), 'people without a picture are not listed');
  -- 6..7 the self-audit door while a clash exists
  aud := desk.fadm_photo_names_audit();
  PERFORM pg_temp.ad75_ok(aud ->> 'outcome' = 'name_clash' AND (aud -> 'clashing_names') @> to_jsonb(ARRAY[lower(nm_a)]) AND (aud ->> 'hidden_by_name')::int >= 2, 'the self-audit says name_clash and names the clashing name while two pictures share it');
  PERFORM pg_temp.ad75_ok(NOT ((aud -> 'clashing_names') @> to_jsonb(ARRAY[lower(nm_b)])), 'the self-audit does not accuse a name that is unique');
  -- 8..9 a colleague WITHOUT a picture who shares a name still makes the name not unique (the browser must not guess)
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('e75-' || sfx || '@selftest.invalid', upper(nm_b), 'agent', NULL, true, 'active', true) RETURNING id INTO e;
  SELECT e2 INTO x FROM jsonb_array_elements(desk.fadm_photo_meta(d) -> 'people') e2 WHERE e2 ->> 'owner' = b::text;
  PERFORM pg_temp.ad75_ok(NOT (x ->> 'unique')::boolean, 'a colleague without a picture who shares the name makes the name not unique');
  PERFORM pg_temp.ad75_ok((desk.fadm_photo_names_audit() -> 'clashing_names') @> to_jsonb(ARRAY[lower(nm_b)]), 'the self-audit sees that clash too');
  UPDATE desk.fadm_owner SET status = 'left' WHERE id = e;   -- active follows status (AD01 guard)
  SELECT e2 INTO x FROM jsonb_array_elements(desk.fadm_photo_meta(d) -> 'people') e2 WHERE e2 ->> 'owner' = b::text;
  PERFORM pg_temp.ad75_ok((x ->> 'unique')::boolean, 'when that colleague leaves, the name is unique again');
  -- 10..11 a leaver
  UPDATE desk.fadm_owner SET status = 'left' WHERE id = c;
  r := desk.fadm_photo_meta(d); SELECT e2 INTO x FROM jsonb_array_elements(r -> 'people') e2 WHERE e2 ->> 'owner' = a::text;
  PERFORM pg_temp.ad75_ok((x ->> 'unique')::boolean AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(r -> 'people') e2 WHERE e2 ->> 'owner' = c::text), 'when the other person leaves, the name is unique again and the leaver is not listed');
  PERFORM pg_temp.ad75_ok(NOT ((desk.fadm_photo_names_audit() -> 'clashing_names') @> to_jsonb(ARRAY[lower(nm_a)])), 'the self-audit no longer names it');
  -- 12 a removal takes the person out of the list
  PERFORM desk.fadm_photo_remove(b, 'req75-dddddddddddd' || sfx);
  PERFORM pg_temp.ad75_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(desk.fadm_photo_meta(d) -> 'people') e2 WHERE e2 ->> 'owner' = b::text), 'a person who removed the picture is not listed');
  -- 13..14 the doors: who may call what
  PERFORM pg_temp.ad75_ok(has_function_privilege('desk_app', 'desk.fadm_photo_meta(uuid)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.fadm_photo_meta(uuid)', 'EXECUTE') AND NOT has_table_privilege('desk_app', 'desk.fadm_photo', 'SELECT'), 'grants are the same as AD74: the app role has the door and no table right');
  PERFORM pg_temp.ad75_ok(NOT has_function_privilege('desk_app', 'desk.fadm_photo_names_audit()', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.fadm_photo_names_audit()', 'EXECUTE'), 'the self-audit door is closed to the app role and to PUBLIC');
  -- 15..17 the table rules of AD74 still stand (forced RLS, FOREIGN KEY to the owner, APPEND-ONLY trigger)
  PERFORM pg_temp.ad75_ok((SELECT relforcerowsecurity AND relrowsecurity FROM pg_class WHERE oid = 'desk.fadm_photo'::regclass), 'FORCE ROW LEVEL SECURITY is set on the photo table');
  PERFORM pg_temp.ad75_ok(EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_photo'::regclass AND contype = 'f' AND confrelid = 'desk.fadm_owner'::regclass), 'the photo table has a FOREIGN KEY to the owner table');
  PERFORM pg_temp.ad75_ok(EXISTS (SELECT 1 FROM pg_trigger WHERE tgrelid = 'desk.fadm_photo'::regclass AND tgname = 'fadm_photo_ro' AND tgenabled = 'O'), 'the APPEND-ONLY trigger is on and enabled');
  -- REFUSAL tests: an append-only table refuses a change and a delete
  BEGIN UPDATE desk.fadm_photo SET scan = 'none'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a photo version was changed (APPEND-ONLY broken)'; END IF; END;
  BEGIN DELETE FROM desk.fadm_photo; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD75 selftest: a photo version was deleted (APPEND-ONLY broken)'; END IF; END;
  -- 18..19 the door shape and the chains
  PERFORM pg_temp.ad75_ok((SELECT p.prosecdef AND EXISTS (SELECT 1 FROM unnest(coalesce(p.proconfig, '{}')) cf WHERE cf LIKE 'search_path=%') FROM pg_proc p WHERE p.oid = 'desk.fadm_photo_meta(uuid)'::regprocedure), 'the list door is a SECURITY DEFINER door with a pinned search_path');
  PERFORM pg_temp.ad75_ok(desk.fadm_photo_chain_verify() AND desk.fadm_ledger_verify(), 'the version chain and the ledger still recompute');
  RAISE EXCEPTION 'AD75 selftest passed, rolling back' USING ERRCODE = 'P0BFB';
EXCEPTION WHEN SQLSTATE 'P0BFB' THEN RAISE NOTICE 'AD75 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
