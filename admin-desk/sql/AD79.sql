-- AD79 = AD01..AD78 CARRIED FORWARD (builds on AD71 arrival record fadm_bridge_arrival and its hash chain, AD53 bridge_append_only, AD77 retire filter and as-of window, AD78 closed-try rule).
-- AD79 (phase BL-29CC1-D5C part 6 U11 follow-up, SIDE: RESOLUTION HUB; his 9 Dec 2026 18:46 words, in anger: "Door par peer tag (RFC 9421), jo Rust door ki tabdeeli hai. TOH KERO JAB BHONK TA HOON"): every arrival line says WHICH PROGRAM sent it. RFC 9421 gives every signature a tag parameter, "an application-specific tag for the signature"; the Rust door already insists on the tag anexo-founder-bridge. This file stores what the door learned from that tag, in a closed list, beside the arrival line, never inside it, so the sealed hash chain of AD71 is not touched by one byte.
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist U11-45..U11-50, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   A) A CLOSED LIST OF PEERS: desk.bridge_peer_ok(word) is true only for the programs the Hub knows (today one: founder-bridge, his own founder program). A new program needs a new migration; a word the list does not know is refused by the writer and by a CHECK.
--   B) THE PEER LINE, APPEND-ONLY, HASH-CHAINED, FORCED RLS: desk.fadm_bridge_arrival_peer holds one row per arrival line (primary key = the arrival id, a FOREIGN KEY to the arrival line); the row hash is SHA-256 over the previous peer hash, the arrival line row hash and the peer word, so a peer row is bound to the exact arrival line it describes and cannot be moved to another. The arrival table and its chain are not altered.
--   C) ONE WRITER, IDEMPOTENT, ADVISORY-LOCKED: desk.fadm_bridge_arrival_peer_note(nonce_hash, peer) finds the newest arrival line with that nonce hash (never older than a minute) and writes its peer row once; the same call twice is success (IDEMPOTENT), a missing line answers no_line, a bad word answers bad_input and writes at most one counts-only ledger line a minute (bridge.peer_refused).
--   D) READ AS OF A MOMENT: desk.bridge_peer_of(arrival id) answers the peer word or the honest word unrecorded for a line that came before AD79 (nothing is guessed back in time); desk.bridge_peer_counts(from, to, test) counts a window by peer, retired lines (AD77) left out, so a screen or an export can show "sent by founder-bridge" and "unrecorded".
--   E) THE CHAIN OF PEER ROWS VERIFIES: desk.fadm_bridge_peer_verify() recomputes every peer hash against the arrival line it names.
--   F) THE RUST DOOR (code in admin-desk/server/src/bridge_door.rs, not in this file): the door maps the RFC 9421 tag of a call it accepted for checking to the peer word and calls the writer in the same background task as the arrival line; a failed note never changes an answer. The founder program (server/founder/src/bridge_reader.rs) keeps sending its tag; a tag outside the list is refused exactly as before.
-- ADVANCE-RESEARCH: [BL-29CC1-D5C U11] docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md U11-45..50 + records (RFC 9421 section 2.3 tag parameter; the IETF transparency work and the Certificate Transparency redaction idea, a second append-only row that names the first by its hash; the Google SRE guide that a signal must say who produced it before an alert may be trusted; Rule 52: the signatures stay Ed25519 AND ML-DSA-65, the peer word is never a proof of identity, only the signed key is).
-- SCHEMA-FIRST: read before writing: AD71 (fadm_bridge_arrival columns id, row_hash, nonce_hash, at; bridge_arrival_hash; the flood guard), AD53 (bridge_append_only, forced RLS pattern p_bridge_none), AD77 (fadm_bridge_arrival_retire filter), AD78 (the grants pattern and the selftest pattern with P0BF9).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD79-check.sql
-- WHAT IT NEVER DOES: it never edits, deletes or re-hashes an arrival line, never guesses a peer for a line that came before this file (it says unrecorded), never treats the peer word as proof of who sent a call (the signature does), never returns a key, nonce, request number or company, never gives the app role a right other than the one writer.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). PUBLIC has nothing; the app role gets only the writer. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: lines written before this file stay unrecorded for ever (a peer is learned from the call, and the call is gone); the tag is a label the sender chooses, so it tells which program the signed key was meant for, and the signature (not the tag) proves it; only one peer exists today, so every new line says founder-bridge until a second program is added by a migration.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_bridge_arrival') IS NULL OR to_regprocedure('desk.fadm_bridge_arrival_note(bytea,text,text,text,text,text,text,timestamptz,integer,boolean,boolean,text)') IS NULL
     OR to_regprocedure('desk.bridge_append_only()') IS NULL OR to_regprocedure('desk.bridge_closed_try(text,text,timestamptz)') IS NULL OR to_regprocedure('desk.bridge_ms(timestamptz)') IS NULL
     OR to_regclass('desk.fadm_bridge_arrival_retire') IS NULL THEN
    RAISE EXCEPTION 'AD79 needs AD53, AD71, AD77 and AD78 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('bridge.peer_refused', 'info', 'BL-29CC1-D5C U11 AD79: a peer word the Hub does not know was refused (counts only, one line a minute; never the word, a key or a request number)'),
  ('ad79.selftest', 'info', 'AD79')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE CLOSED LIST OF PEERS (U11-45) -------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.bridge_peer_ok(p_peer text) RETURNS boolean LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT p_peer IS NOT NULL AND p_peer IN ('founder-bridge')
$f$;

-- 2) THE PEER LINE: append-only, hash-chained, forced RLS, one row per arrival line (U11-46) -------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_arrival_peer (
  arrival_id bigint PRIMARY KEY REFERENCES desk.fadm_bridge_arrival (id),
  peer       text NOT NULL CHECK (desk.bridge_peer_ok(peer)),
  noted_at   timestamptz NOT NULL DEFAULT clock_timestamp(),
  prev_hash  bytea NOT NULL CHECK (octet_length(prev_hash) = 32),
  row_hash   bytea NOT NULL CHECK (octet_length(row_hash) = 32)
);

CREATE OR REPLACE FUNCTION desk.bridge_peer_hash(p_prev bytea, p_arrival_hash bytea, p_peer text) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(p_prev || p_arrival_hash || convert_to('AD79.v1|' || p_peer, 'UTF8'))
$f$;

CREATE OR REPLACE FUNCTION desk.bridge_peer_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea; ah bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_peer_chain', 0));   -- one writer at the head of the peer chain
  SELECT row_hash INTO prev FROM desk.fadm_bridge_arrival_peer ORDER BY arrival_id DESC LIMIT 1;
  SELECT row_hash INTO ah FROM desk.fadm_bridge_arrival WHERE id = NEW.arrival_id;
  IF ah IS NULL THEN RAISE EXCEPTION 'AD79: the arrival line does not exist' USING ERRCODE = 'foreign_key_violation'; END IF;
  NEW.prev_hash := coalesce(prev, decode(repeat('00', 32), 'hex'));
  NEW.noted_at := clock_timestamp();
  NEW.row_hash := desk.bridge_peer_hash(NEW.prev_hash, ah, NEW.peer);
  RETURN NEW;
END $f$;

ALTER TABLE desk.fadm_bridge_arrival_peer ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_bridge_arrival_peer FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_bridge_arrival_peer FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_arrival_peer' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_bridge_arrival_peer FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;
DROP TRIGGER IF EXISTS bridge_peer_chain ON desk.fadm_bridge_arrival_peer;
CREATE TRIGGER bridge_peer_chain BEFORE INSERT ON desk.fadm_bridge_arrival_peer FOR EACH ROW EXECUTE FUNCTION desk.bridge_peer_chain();
DROP TRIGGER IF EXISTS bridge_peer_ro ON desk.fadm_bridge_arrival_peer;
CREATE TRIGGER bridge_peer_ro BEFORE UPDATE OR DELETE ON desk.fadm_bridge_arrival_peer FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS bridge_peer_tr ON desk.fadm_bridge_arrival_peer;
CREATE TRIGGER bridge_peer_tr BEFORE TRUNCATE ON desk.fadm_bridge_arrival_peer FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();

-- 3) THE ONE WRITER, IDEMPOTENT (U11-47) ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_arrival_peer_note(p_nonce_hash bytea, p_peer text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE aid bigint;
BEGIN
  IF p_nonce_hash IS NULL OR octet_length(p_nonce_hash) <> 32 OR NOT desk.bridge_peer_ok(p_peer) THEN
    IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.peer_refused' AND ts > clock_timestamp() - interval '1 minute') THEN PERFORM desk.fadm_audit(NULL, 'bridge.peer_refused', jsonb_build_object('why', 'bad_input')); END IF;
    RETURN jsonb_build_object('why', 'bad_input');
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_peer_note', 0));
  SELECT id INTO aid FROM desk.fadm_bridge_arrival WHERE nonce_hash = p_nonce_hash AND at > clock_timestamp() - interval '1 minute' ORDER BY id DESC LIMIT 1;
  IF aid IS NULL THEN RETURN jsonb_build_object('why', 'no_line'); END IF;
  INSERT INTO desk.fadm_bridge_arrival_peer (arrival_id, peer, prev_hash, row_hash) VALUES (aid, p_peer, decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex')) ON CONFLICT (arrival_id) DO NOTHING;   -- IDEMPOTENT: the same call twice is success
  RETURN jsonb_build_object('why', 'ok');
END $f$;

-- 4) READ AS OF A MOMENT (U11-48) -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.bridge_peer_of(p_arrival_id bigint) RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT coalesce((SELECT peer FROM desk.fadm_bridge_arrival_peer WHERE arrival_id = p_arrival_id), 'unrecorded')
$f$;

CREATE OR REPLACE FUNCTION desk.bridge_peer_counts(p_from timestamptz, p_to timestamptz, p_test boolean) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
  SELECT coalesce(jsonb_object_agg(k, n), '{}'::jsonb) FROM (
    SELECT desk.bridge_peer_of(a.id) AS k, count(*) AS n
      FROM desk.fadm_bridge_arrival a
     WHERE a.at >= p_from AND a.at < p_to AND (p_test OR NOT a.is_test)
       AND NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_arrival_retire r WHERE r.arrival_id = a.id)   -- a retired line (AD77) is out of the count, as everywhere
     GROUP BY 1) s
$f$;

-- 5) THE CHAIN OF PEER ROWS VERIFIES (U11-49) --------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_peer_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE r record; prev bytea := decode(repeat('00', 32), 'hex'); ah bytea;
BEGIN
  FOR r IN SELECT * FROM desk.fadm_bridge_arrival_peer ORDER BY arrival_id LOOP
    SELECT row_hash INTO ah FROM desk.fadm_bridge_arrival WHERE id = r.arrival_id;
    IF ah IS NULL OR r.row_hash <> desk.bridge_peer_hash(r.prev_hash, ah, r.peer) THEN RETURN false; END IF;
    IF r.prev_hash <> prev THEN RETURN false; END IF;
    prev := r.row_hash;
  END LOOP;
  RETURN true;
END $f$;

-- 6) GRANTS: nothing for PUBLIC, the app role gets only the one writer (U11-50) -------------------------------------------------------------------------------------------------------------------------------
REVOKE ALL ON FUNCTION desk.bridge_peer_ok(text), desk.bridge_peer_hash(bytea, bytea, text), desk.bridge_peer_chain(), desk.fadm_bridge_arrival_peer_note(bytea, text), desk.bridge_peer_of(bigint),
  desk.bridge_peer_counts(timestamptz, timestamptz, boolean), desk.fadm_bridge_peer_verify() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  REVOKE ALL ON FUNCTION desk.bridge_peer_of(bigint), desk.bridge_peer_counts(timestamptz, timestamptz, boolean), desk.fadm_bridge_peer_verify() FROM desk_app;
  GRANT EXECUTE ON FUNCTION desk.fadm_bridge_arrival_peer_note(bytea, text) TO desk_app;
END IF; END $g$;

-- SELFTEST (rolled back; P0BF9 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad79_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD79 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE sfx text := replace(gen_random_uuid()::text, '-', ''); t0 timestamptz := clock_timestamp(); nh1 bytea; nh2 bytea; nh3 bytea; id1 bigint; id2 bigint; id3 bigint; r jsonb; c0 jsonb; c1 jsonb; rows0 bigint; ledgers bigint;
BEGIN
  nh1 := sha256(convert_to('79a' || sfx, 'UTF8')); nh2 := sha256(convert_to('79b' || sfx, 'UTF8')); nh3 := sha256(convert_to('79c' || sfx, 'UTF8'));
  -- the closed list (U11-45)
  PERFORM pg_temp.ad79_ok(desk.bridge_peer_ok('founder-bridge') AND NOT desk.bridge_peer_ok('someone-else') AND NOT desk.bridge_peer_ok('') AND NOT desk.bridge_peer_ok(NULL), 'the closed list knows the founder program and nothing else');
  PERFORM pg_temp.ad79_ok(EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_bridge_arrival_peer'::regclass AND contype = 'c' AND pg_get_constraintdef(oid) LIKE '%bridge_peer_ok%'), 'the table itself refuses a word outside the list (CHECK)');
  PERFORM pg_temp.ad79_ok((SELECT relrowsecurity AND relforcerowsecurity FROM pg_class WHERE oid = 'desk.fadm_bridge_arrival_peer'::regclass), 'forced row level security is on the peer line');
  PERFORM pg_temp.ad79_ok(NOT has_table_privilege('public', 'desk.fadm_bridge_arrival_peer', 'SELECT') AND NOT has_function_privilege('public', 'desk.fadm_bridge_arrival_peer_note(bytea,text)', 'EXECUTE'), 'PUBLIC has nothing on the peer line or its writer');
  -- three arrival lines, written by the one arrival door
  PERFORM desk.fadm_bridge_arrival_note(nh1, 'glance', 'glance-peer-79', 'refused', 'sig', NULL, NULL, clock_timestamp(), NULL, false, false, NULL);
  PERFORM desk.fadm_bridge_arrival_note(nh2, 'glance', 'glance-peer-79', 'refused', 'sig', NULL, NULL, clock_timestamp(), NULL, false, false, NULL);
  PERFORM desk.fadm_bridge_arrival_note(nh3, 'glance', 'glance-peer-79', 'refused', 'sig', NULL, NULL, clock_timestamp(), NULL, false, false, NULL);
  SELECT id INTO id1 FROM desk.fadm_bridge_arrival WHERE nonce_hash = nh1; SELECT id INTO id2 FROM desk.fadm_bridge_arrival WHERE nonce_hash = nh2; SELECT id INTO id3 FROM desk.fadm_bridge_arrival WHERE nonce_hash = nh3;
  PERFORM pg_temp.ad79_ok(id1 IS NOT NULL AND id2 IS NOT NULL AND id3 IS NOT NULL, 'the three arrival lines were written');
  -- before any peer row the honest word is unrecorded (U11-48)
  PERFORM pg_temp.ad79_ok(desk.bridge_peer_of(id1) = 'unrecorded', 'a line with no peer row says unrecorded, a peer is never guessed');
  c0 := desk.bridge_peer_counts(t0 - interval '1 second', clock_timestamp() + interval '1 second', false);
  PERFORM pg_temp.ad79_ok((c0 ->> 'unrecorded')::int >= 3, 'the window counts the unrecorded lines apart');
  -- the writer (U11-47)
  r := desk.fadm_bridge_arrival_peer_note(nh1, 'founder-bridge');
  PERFORM pg_temp.ad79_ok(r ->> 'why' = 'ok' AND desk.bridge_peer_of(id1) = 'founder-bridge', 'the writer stores the peer of the line named by its nonce hash');
  r := desk.fadm_bridge_arrival_peer_note(nh1, 'founder-bridge');
  PERFORM pg_temp.ad79_ok(r ->> 'why' = 'ok' AND (SELECT count(*) FROM desk.fadm_bridge_arrival_peer WHERE arrival_id = id1) = 1, 'the same call twice is success and writes one row (IDEMPOTENT)');
  PERFORM desk.fadm_bridge_arrival_peer_note(nh2, 'founder-bridge');
  PERFORM pg_temp.ad79_ok((desk.fadm_bridge_arrival_peer_note(sha256(convert_to('none' || sfx, 'UTF8')), 'founder-bridge') ->> 'why') = 'no_line', 'a nonce hash with no arrival line answers no_line and writes nothing');
  SELECT count(*) INTO ledgers FROM desk.fadm_ledger WHERE kind = 'bridge.peer_refused';
  PERFORM pg_temp.ad79_ok((desk.fadm_bridge_arrival_peer_note(nh3, 'someone-else') ->> 'why') = 'bad_input' AND desk.bridge_peer_of(id3) = 'unrecorded', 'a peer word outside the list is refused and nothing is written');
  PERFORM pg_temp.ad79_ok((desk.fadm_bridge_arrival_peer_note(NULL, 'founder-bridge') ->> 'why') = 'bad_input' AND (desk.fadm_bridge_arrival_peer_note('\x00'::bytea, 'founder-bridge') ->> 'why') = 'bad_input', 'a missing or short nonce hash is refused');
  PERFORM pg_temp.ad79_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'bridge.peer_refused') <= ledgers + 1 AND NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.peer_refused' AND ts > t0 AND detail::text ~* '(someone-else|glance-peer-79|nonce|request|company)'), 'at most one counts-only ledger line a minute for refused words, and it names no word, key or company');
  -- the counts as of a moment (U11-48)
  c1 := desk.bridge_peer_counts(t0 - interval '1 second', clock_timestamp() + interval '1 second', false);
  PERFORM pg_temp.ad79_ok((c1 ->> 'founder-bridge')::int >= 2 AND (c1 ->> 'unrecorded')::int = (c0 ->> 'unrecorded')::int - 2, 'two lines moved from unrecorded to founder-bridge and the total did not change');
  PERFORM pg_temp.ad79_ok(desk.bridge_peer_counts(t0 - interval '1 hour', t0 - interval '1 second', false) ->> 'founder-bridge' IS NULL, 'as of a moment before the lines, they are not in the count');
  -- the chain binds the peer row to the exact arrival line (U11-49)
  PERFORM pg_temp.ad79_ok(desk.fadm_bridge_peer_verify() AND desk.fadm_bridge_arrival_verify(), 'both chains verify');
  PERFORM pg_temp.ad79_ok((SELECT row_hash = desk.bridge_peer_hash(prev_hash, (SELECT row_hash FROM desk.fadm_bridge_arrival WHERE id = id1), 'founder-bridge') FROM desk.fadm_bridge_arrival_peer WHERE arrival_id = id1), 'the peer row hash is the arrival line hash plus the word: bound to that line');
  -- nothing is rewritten: update, delete, truncate and a hand-made row are refused
  BEGIN UPDATE desk.fadm_bridge_arrival_peer SET peer = 'founder-bridge' WHERE arrival_id = id1; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD79 selftest: a peer row was changed'; END IF; END;
  BEGIN DELETE FROM desk.fadm_bridge_arrival_peer WHERE arrival_id = id1; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD79 selftest: a peer row was deleted'; END IF; END;
  BEGIN TRUNCATE desk.fadm_bridge_arrival_peer; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD79 selftest: the peer line was truncated'; END IF; END;
  BEGIN INSERT INTO desk.fadm_bridge_arrival_peer (arrival_id, peer, prev_hash, row_hash) VALUES (id3, 'invented', decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex')); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD79 selftest: a word outside the list was inserted'; END IF; END;
  BEGIN INSERT INTO desk.fadm_bridge_arrival_peer (arrival_id, peer, prev_hash, row_hash) VALUES (-5, 'founder-bridge', decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex')); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD79 selftest: a peer row for a line that does not exist was inserted'; END IF; END;
  -- the arrival table and its chain were not touched by one byte
  SELECT count(*) INTO rows0 FROM desk.fadm_bridge_arrival WHERE id IN (id1, id2, id3);
  PERFORM pg_temp.ad79_ok(rows0 = 3 AND desk.fadm_bridge_arrival_verify(), 'the arrival lines are still three and their chain still verifies');
  PERFORM desk.fadm_audit(NULL, 'ad79.selftest', jsonb_build_object('ok', true));
  RAISE EXCEPTION 'AD79 selftest passed' USING ERRCODE = 'P0BF9';
EXCEPTION WHEN SQLSTATE 'P0BF9' THEN RAISE NOTICE 'AD79 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
