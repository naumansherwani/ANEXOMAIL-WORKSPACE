-- AD70 = AD01..AD69 CARRIED FORWARD (builds on AD69 fadm_escalation_detail + public_no + the chained read record fadm_escalation_read, AD68 fadm_escalation_state_at, AD10 fadm_escalation + fadm_escalation_event + fadm_escalation_chain_verify + fadm_escalation_target_min, AD55 fadm_bridge_intake, AD67 fadm_intake_route, AD60 levels; none of them is edited).
-- AD70 (phase BL-29CC1-D5C part 5 DETAILS U9, SIDE: ADMIN DESK, RESOLUTION HUB, his 8 Dec 2026 words: REAL CODES LIKHO for the case detail page, and the number is ANEXO-M-ESC-...): THE CASE PAGE DOOR AND THE CASE MARK.
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist U9-1..10, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   1) desk.fadm_escalation_mark: the append-only history of the public case mark (forced RLS). The old mark ANEXOM- stays a row, so a number somebody copied yesterday still opens its case; the newest row is the mark of today: ANEXO-M-.
--   2) desk.fadm_escalation.public_no is stored again as ANEXO-M- plus the engine number (generated column, unique index, nobody can write it). The engine number ESC-... is NOT changed (signed links, receipts and records keep working).
--   3) desk.fadm_escalation_no_norm(text): the ONE place that turns what a person typed (any known mark, any letter case) into the engine number, or NULL.
--   4) desk.fadm_escalation_case(actor, number, as of): ONE answer for the whole case page: the case, every event with who did it, the state AS OF any past moment (as-of history), the first answer time against its target, the due time, the route,
--      the crossing that carried it (when it arrived, how many tries), the other cases of the same company, who else opened this case in the last two minutes (so two people do not work it twice), the previous and next case, and whether the event record still recomputes.
--      Closed outcome words only: ok, not_yet, bad_input, unknown_case, slow_down. Never the note, never the audit reference. One chained read row per look, same rate limit as the list (120 a minute).
--   5) desk.fadm_escalation_detail (AD69) is re-created from its own source with the number read through the one place, so it takes the new mark too.
--   6) desk.fadm_escalation_page2_verify (AD69) is re-created with the mark read from the history, and desk.fadm_escalation_case_audit() is the self-audit of this file.
-- SCHEMA-FIRST: read before writing: AD69 (detail door, public_no, read record columns and chain trigger, page2_verify), AD68 (read record, state_at), AD10 (case table and its frozen triggers, event kinds, chain verify, target minutes), AD55 (intake record), AD67 (route), AD60 (owner role = Chairman), AD53 (desk.bridge_append_only).
-- ADVANCE-RESEARCH: [BL-29CC1-D5C] docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md (case page reading of 8 Dec: a header with the next record, a summary of filled fields only, a read-only history, related records, two timers = first response and resolve, a customer side pane with recent cases; a delivery is listed with its tries and is never re-sent by the reader).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD70-check.sql
-- WHAT IT NEVER DOES: never edits or deletes a case, an event, a read row or a mark; never returns a note or an audit reference; never shows a TEST- case to anybody but the Chairman or its maker; never answers for a moment in the future.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the case door only. RULE 52 COMBO: S=yes M=N/A L=yes (the Rust door stays HTTP/3, every answer kernel-verified Ed25519 AND ML-DSA-65; every look is a row of the chained read record = OWASP read log).
-- WORLD-LEVEL EDIT (his 8 Dec 03:15 word: AD70 duniya ka advance likho, edit kero): (7) the record check of the case page is CASE-SCOPED: every event of THIS case is recomputed from its own stored link and its link is checked
--      against the event right before it in the whole chain (index lookups, cost grows with the case, not with the whole table), and a domain-separated, length-prefixed SHA-256 digest of the case events is returned as a short check mark;
--      (8) the server says whether the first answer met its target and whether the case is past its due time (server clock, never the browser); (9) the case door has its own statement_timeout and lock_timeout;
--      (10) the change of the mark writes ONE hash-chained ledger line case.mark (old mark, new mark, number of cases), only when it really changes; (11) an index on (case_id, at) for as-of reads.
-- HONEST LIMITS: "also viewing" is read from the read record of the last two minutes, not a live presence channel; plan and seats of the company are NOT in this answer (they need the audited lookup door).
-- NUMBER EDIT (his 8 Dec 03:45 + 03:53 words: ANEXO-M-ESC- SIRF YEH AYE GA, IS KE BAAD AUTO GENERATE NUMBER; NEW SQL NAHI, EXISTING SQL EDIT KERO): (12) the public number is ANEXO-M-ESC- and the case's own
--      database number (zero-padded to 6 digits, grows past 999999, never cuts a digit); NO date in it. desk.fadm_escalation_public_form(id) is the ONE formula; the number comes from the database sequence, so it is unique,
--      a failed attempt can leave a gap and a number is never reused (reading of 8 Dec: a large help desk numbers tickets sequentially in its database engine and skips the number of a failed attempt; another platform keeps
--      one prefix and padding per table and a reset renumbers only new records). (13) desk.fadm_escalation_numbering = append-only SHA-256 hash-chained history of the scheme (mark_plus_engine, then mark_plus_sequence), forced RLS.
--      (14) every older number somebody copied (ANEXO-M-ESC-YYMMDD-NNNNN, ANEXOM-ESC-..., ESC-...) still opens its case. (15) FUTURE-PROOF FIX found in AD10: the engine number used lpad(id, 5), which CUTS an id of 100000 or more
--      (ids 100000..109999 of one day would collide on the UNIQUE case_no); desk.fadm_escalation_engine_tail(id) never cuts and the AD10 trigger function is re-created with it; every existing engine number stays as it is.
--      (16) desk.fadm_escalation_number_audit() is the self-audit of the number. The engine number ESC-... is still NOT changed (signed links, receipts and records).
DO $pf$ BEGIN
  IF to_regprocedure('desk.fadm_escalation_detail(uuid,text)') IS NULL OR to_regprocedure('desk.fadm_escalation_page2_verify()') IS NULL OR to_regclass('desk.fadm_escalation_read') IS NULL OR to_regclass('desk.fadm_bridge_intake') IS NULL
     OR to_regprocedure('desk.fadm_escalation_chain_verify()') IS NULL OR to_regprocedure('desk.fadm_intake_route(text)') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL THEN
    RAISE EXCEPTION 'AD70 needs AD10, AD53, AD55, AD67 and AD69 first' USING ERRCODE = 'P0C00';
  END IF;
END $pf$;

BEGIN;
-- 1) THE MARK HISTORY -------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_escalation_mark (
  id     bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  mark   text NOT NULL UNIQUE CHECK (mark ~ '^[A-Z][A-Z-]{1,10}-$'),
  since  timestamptz NOT NULL DEFAULT clock_timestamp(),
  set_by uuid REFERENCES desk.fadm_owner(id)
);
DROP TRIGGER IF EXISTS escalation_mark_ro ON desk.fadm_escalation_mark;
CREATE TRIGGER escalation_mark_ro BEFORE UPDATE OR DELETE ON desk.fadm_escalation_mark FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();   -- append-only
DROP TRIGGER IF EXISTS escalation_mark_tr ON desk.fadm_escalation_mark;
CREATE TRIGGER escalation_mark_tr BEFORE TRUNCATE ON desk.fadm_escalation_mark FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();
ALTER TABLE desk.fadm_escalation_mark ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_escalation_mark FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_escalation_mark FROM PUBLIC;
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('case.mark', 'notice', 'BL-29CC1-D5C AD70: the public case mark changed (old mark, new mark, number of cases; the engine numbers never change)')
ON CONFLICT (kind) DO NOTHING;
INSERT INTO desk.fadm_escalation_mark (mark) VALUES ('ANEXOM-') ON CONFLICT (mark) DO NOTHING;
INSERT INTO desk.fadm_escalation_mark (mark) VALUES ('ANEXO-M-') ON CONFLICT (mark) DO NOTHING;

CREATE OR REPLACE FUNCTION desk.fadm_escalation_mark_now() RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT m.mark FROM desk.fadm_escalation_mark m ORDER BY m.id DESC LIMIT 1 $f$;

-- 12) THE TWO FORMULAS (immutable, never cut a digit) and 15) the AD10 engine number trigger function re-created with the tail that never cuts --------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_escalation_public_form(p_id bigint) RETURNS text LANGUAGE sql IMMUTABLE STRICT SECURITY DEFINER SET search_path = pg_catalog AS $f$
  SELECT 'ANEXO-M-ESC-' || lpad(p_id::text, greatest(6, length(p_id::text)), '0') $f$;
CREATE OR REPLACE FUNCTION desk.fadm_escalation_engine_tail(p_id bigint) RETURNS text LANGUAGE sql IMMUTABLE STRICT SECURITY DEFINER SET search_path = pg_catalog AS $f$
  SELECT lpad(p_id::text, greatest(5, length(p_id::text)), '0') $f$;
CREATE OR REPLACE FUNCTION desk.fadm_escalation_no() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
BEGIN NEW.case_no := 'ESC-' || to_char(now() AT TIME ZONE 'UTC', 'YYMMDD') || '-' || desk.fadm_escalation_engine_tail(NEW.id); RETURN NEW; END $f$;

-- 13) THE NUMBERING HISTORY (append-only, hash chain, forced RLS) ------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_escalation_numbering (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  scheme    text NOT NULL UNIQUE CHECK (scheme IN ('mark_plus_engine', 'mark_plus_sequence')),
  pattern   text NOT NULL CHECK (length(pattern) BETWEEN 4 AND 80),
  since     timestamptz NOT NULL DEFAULT clock_timestamp(),
  prev_hash bytea,
  row_hash  bytea NOT NULL DEFAULT '\x00'::bytea
);
CREATE OR REPLACE FUNCTION desk.fadm_escalation_numbering_chain() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_escalation_numbering'));
  SELECT n.row_hash INTO NEW.prev_hash FROM desk.fadm_escalation_numbering n ORDER BY n.id DESC LIMIT 1;
  NEW.row_hash := sha256(convert_to('anexo-desk-numbering-v1|', 'UTF8') || coalesce(NEW.prev_hash, '\x'::bytea)
                  || convert_to(length(NEW.scheme)::text || ':' || NEW.scheme || '|' || length(NEW.pattern)::text || ':' || NEW.pattern, 'UTF8'));
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS escalation_numbering_chain ON desk.fadm_escalation_numbering;
CREATE TRIGGER escalation_numbering_chain BEFORE INSERT ON desk.fadm_escalation_numbering FOR EACH ROW EXECUTE FUNCTION desk.fadm_escalation_numbering_chain();
DROP TRIGGER IF EXISTS escalation_numbering_ro ON desk.fadm_escalation_numbering;
CREATE TRIGGER escalation_numbering_ro BEFORE UPDATE OR DELETE ON desk.fadm_escalation_numbering FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();   -- append-only
DROP TRIGGER IF EXISTS escalation_numbering_tr ON desk.fadm_escalation_numbering;
CREATE TRIGGER escalation_numbering_tr BEFORE TRUNCATE ON desk.fadm_escalation_numbering FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();
ALTER TABLE desk.fadm_escalation_numbering ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_escalation_numbering FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_escalation_numbering FROM PUBLIC;
INSERT INTO desk.fadm_escalation_numbering (scheme, pattern) VALUES ('mark_plus_engine', 'ANEXO-M-ESC-YYMMDD-NNNNN') ON CONFLICT (scheme) DO NOTHING;
INSERT INTO desk.fadm_escalation_numbering (scheme, pattern) VALUES ('mark_plus_sequence', 'ANEXO-M-ESC-NNNNNN') ON CONFLICT (scheme) DO NOTHING;
CREATE OR REPLACE FUNCTION desk.fadm_escalation_numbering_verify() RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE r record; p bytea := NULL;
BEGIN
  FOR r IN SELECT * FROM desk.fadm_escalation_numbering ORDER BY id LOOP
    IF r.prev_hash IS DISTINCT FROM p OR r.row_hash <> sha256(convert_to('anexo-desk-numbering-v1|', 'UTF8') || coalesce(r.prev_hash, '\x'::bytea)
       || convert_to(length(r.scheme)::text || ':' || r.scheme || '|' || length(r.pattern)::text || ':' || r.pattern, 'UTF8')) THEN RETURN false; END IF;
    p := r.row_hash;
  END LOOP;
  RETURN true;
END $f$;

-- 2) THE STORED PUBLIC NUMBER CARRIES THE MARK OF TODAY (only when it does not already) ----------------------------------------------------------------------------------------------------------
DO $m$
DECLARE cur text;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_escalation_mark'));
  SELECT pg_get_expr(d.adbin, d.adrelid) INTO cur FROM pg_attrdef d JOIN pg_attribute a ON a.attrelid = d.adrelid AND a.attnum = d.adnum
    WHERE d.adrelid = to_regclass('desk.fadm_escalation') AND a.attname = 'public_no' AND NOT a.attisdropped;
  IF cur IS NULL OR position('ANEXO-M-ESC-' IN cur) = 0 OR position('lpad' IN cur) = 0 THEN
    -- his 8 Dec 03:45 word: ANEXO-M-ESC- and one auto number, no date (the old forms keep opening their case through the one place below)
    ALTER TABLE desk.fadm_escalation DROP COLUMN IF EXISTS public_no;
    ALTER TABLE desk.fadm_escalation ADD COLUMN public_no text GENERATED ALWAYS AS ('ANEXO-M-ESC-' || lpad(id::text, greatest(6, length(id::text)), '0')) STORED;
    PERFORM desk.fadm_audit(NULL, 'case.mark', jsonb_build_object('old_form', CASE WHEN cur IS NULL THEN NULL WHEN position('ANEXO-M-' IN cur) > 0 THEN 'ANEXO-M-ESC-YYMMDD-NNNNN' ELSE 'ANEXOM-ESC-YYMMDD-NNNNN' END,
      'new_form', 'ANEXO-M-ESC-NNNNNN', 'scheme', 'mark_plus_sequence', 'cases', (SELECT count(*) FROM desk.fadm_escalation)));
  ELSIF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind = 'case.mark' AND l.detail ->> 'scheme' = 'mark_plus_sequence') THEN
    -- the change is real but its ledger line is missing (an editor run that did not keep one transaction): recorded now, honestly marked as recorded late, once
    PERFORM desk.fadm_audit(NULL, 'case.mark', jsonb_build_object('old_form', 'ANEXO-M-ESC-YYMMDD-NNNNN', 'new_form', 'ANEXO-M-ESC-NNNNNN', 'scheme', 'mark_plus_sequence', 'cases', (SELECT count(*) FROM desk.fadm_escalation), 'recorded_late', true));
  END IF;
END $m$;
CREATE UNIQUE INDEX IF NOT EXISTS fadm_escalation_public_no_u ON desk.fadm_escalation (public_no);
CREATE INDEX IF NOT EXISTS fadm_escalation_public_no_lower_i ON desk.fadm_escalation (lower(public_no) text_pattern_ops);
CREATE INDEX IF NOT EXISTS fadm_escalation_read_digest_i ON desk.fadm_escalation_read (page_digest, at DESC);
CREATE INDEX IF NOT EXISTS fadm_escalation_event_case_at_i ON desk.fadm_escalation_event (case_id, at, id);

-- TIME ZONE LAW OF THE PROOF (found by his live editor run, 8 Dec 03:23): the AD10 event hash covers the time AS TEXT, and that text depends on the session time zone, so the same untouched chain read true
-- in one session and false in another (proven: true under UTC, false under Asia/Karachi). Every row is written by the Desk app in UTC (the database default), so every proof of AD70 is pinned to UTC
-- by its own function setting (SET TimeZone = 'UTC'), which also covers the AD10 check it calls. The answer no longer depends on who reads it or from where. AD10 is not edited.
-- 7) THE CASE-SCOPED RECORD PROOF ------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Each event of the case: its hash recomputes from its own stored prev_hash (the AD10 formula), and its prev_hash equals the hash of the event right before it in the whole chain (or the genesis value for the first event).
-- Together this proves every row of the case is intact AND sits exactly where it was written, without walking the whole table. The digest = SHA-256 over 'anexo-desk-case-proof-v1', the case id and every event hash, each length-prefixed.
CREATE OR REPLACE FUNCTION desk.fadm_escalation_case_proof(p_case bigint) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET TimeZone = 'UTC' AS $f$
DECLARE r record; before bytea; n int := 0; ok boolean := true; acc bytea := convert_to('anexo-desk-case-proof-v1|' || length(p_case::text) || ':' || p_case::text, 'UTF8');
BEGIN
  FOR r IN SELECT * FROM desk.fadm_escalation_event WHERE case_id = p_case ORDER BY id LOOP
    SELECT e.hash INTO before FROM desk.fadm_escalation_event e WHERE e.id < r.id ORDER BY e.id DESC LIMIT 1;
    IF before IS NULL THEN before := sha256('anexomail-desk-case-genesis'::bytea); END IF;
    IF r.prev_hash <> before OR r.hash <> sha256(r.prev_hash || convert_to(r.case_id || '|' || r.kind || '|' || COALESCE(r.actor::text, '-') || '|' || r.detail::text || '|' || r.at::text, 'UTF8')) THEN ok := false; END IF;
    acc := acc || convert_to('|32:', 'UTF8') || r.hash; n := n + 1;
  END LOOP;
  RETURN jsonb_build_object('ok', ok, 'events', n, 'digest', encode(sha256(acc), 'hex'));
END $f$;

-- 3) THE ONE PLACE THAT READS A TYPED NUMBER -------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_escalation_no_norm(p_no text) RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT CASE
    WHEN s.u ~ '^ANEXO-M-ESC-[0-9]{6,19}$' THEN (SELECT e.case_no FROM desk.fadm_escalation e WHERE e.public_no = s.u)   -- the number of today
    ELSE (SELECT CASE WHEN t.x ~ '^ESC-[0-9]{6}-[0-9]{5,12}$' THEN t.x END                                              -- every older number somebody copied
          FROM (SELECT coalesce((SELECT substr(s.u, length(m.mark) + 1) FROM desk.fadm_escalation_mark m WHERE left(s.u, length(m.mark)) = m.mark ORDER BY length(m.mark) DESC LIMIT 1), s.u) AS x) t)
  END
  FROM (SELECT upper(btrim(coalesce(p_no, ''))) AS u) s $f$;

-- 5) THE AD69 DETAIL DOOR, re-created from its own source: only the number is now read through the one place ------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_escalation_detail(p_actor uuid, p_no text) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE c desk.fadm_escalation%ROWTYPE; no text := desk.fadm_escalation_no_norm(p_no); chair boolean; ev jsonb; recent int;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  IF no IS NULL THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT count(*) INTO recent FROM desk.fadm_escalation_read r WHERE r.actor = p_actor AND r.at > clock_timestamp() - interval '1 minute';
  IF recent >= 120 THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  SELECT * INTO c FROM desk.fadm_escalation e WHERE e.case_no = no;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'unknown_case'); END IF;
  chair := EXISTS (SELECT 1 FROM desk.fadm_owner o WHERE o.id = p_actor AND o.role = 'owner' AND o.active);
  IF c.company_ref LIKE 'TEST-%' AND NOT chair AND c.actor <> p_actor THEN RETURN jsonb_build_object('why', 'unknown_case'); END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object('kind', e.kind, 'at', e.at) ORDER BY e.id), '[]'::jsonb) INTO ev FROM desk.fadm_escalation_event e WHERE e.case_id = c.id;
  INSERT INTO desk.fadm_escalation_read (actor, scope, dir, size, sort, page_digest)
    VALUES (p_actor, CASE WHEN chair THEN 'all' ELSE 'company' END, 'first', 25, 'created', sha256(convert_to('detail|' || c.case_no, 'UTF8')));
  RETURN jsonb_build_object('why', 'ok', 'case_no', c.case_no, 'public_no', c.public_no, 'company_ref', c.company_ref, 'reason', c.reason, 'priority', c.priority,
    'status', coalesce(ev -> (jsonb_array_length(ev) - 1) ->> 'kind', 'created'), 'created_at', c.created_at,
    'due_at', c.created_at + make_interval(mins => desk.fadm_escalation_target_min(c.priority)), 'target_minutes', desk.fadm_escalation_target_min(c.priority),
    'route', desk.fadm_intake_route(c.reason), 'by', (SELECT o.display_name FROM desk.fadm_owner o WHERE o.id = c.actor), 'by_id', c.actor, 'events', ev);
END $f$;

-- 4) THE CASE PAGE DOOR ----------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_escalation_case(p_actor uuid, p_no text, p_as_of timestamptz) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' SET TimeZone = 'UTC' AS $f$
DECLARE c desk.fadm_escalation%ROWTYPE; no text := desk.fadm_escalation_no_norm(p_no); chair boolean; recent int; t timestamptz := coalesce(p_as_of, clock_timestamp());
  ev jsonb; st text; seen timestamptz; closed_at timestamptz; tgt int; rel jsonb; n_open int; n_closed int; xing jsonb; viewers jsonb; vids jsonb; pv text; nx text; dg bytea; proof jsonb;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  IF no IS NULL OR t > clock_timestamp() + interval '5 seconds' THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT count(*) INTO recent FROM desk.fadm_escalation_read r WHERE r.actor = p_actor AND r.at > clock_timestamp() - interval '1 minute';
  IF recent >= 120 THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  SELECT * INTO c FROM desk.fadm_escalation e WHERE e.case_no = no;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'unknown_case'); END IF;
  chair := EXISTS (SELECT 1 FROM desk.fadm_owner o WHERE o.id = p_actor AND o.role = 'owner' AND o.active);
  IF c.company_ref LIKE 'TEST-%' AND NOT chair AND c.actor <> p_actor THEN RETURN jsonb_build_object('why', 'unknown_case'); END IF;
  dg := sha256(convert_to('detail|' || c.case_no, 'UTF8'));
  -- who else opened this case in the last two minutes (read BEFORE this look is written)
  SELECT coalesce(jsonb_agg(v.display_name ORDER BY v.display_name, v.id), '[]'::jsonb), coalesce(jsonb_agg(v.id ORDER BY v.display_name, v.id), '[]'::jsonb) INTO viewers, vids   -- the names for the old screen and the stable ids in the same order (his 9 Dec 2026 order)
    FROM (SELECT DISTINCT o.id, o.display_name FROM desk.fadm_escalation_read r JOIN desk.fadm_owner o ON o.id = r.actor
          WHERE r.page_digest = dg AND r.actor <> p_actor AND r.at > clock_timestamp() - interval '2 minutes' ORDER BY o.display_name, o.id LIMIT 5) v;
  INSERT INTO desk.fadm_escalation_read (actor, scope, dir, size, sort, page_digest) VALUES (p_actor, CASE WHEN chair THEN 'all' ELSE 'company' END, 'first', 25, 'created', dg);
  tgt := desk.fadm_escalation_target_min(c.priority);
  -- as-of history: a moment before the case existed has nothing to show
  IF t < c.created_at THEN RETURN jsonb_build_object('why', 'not_yet', 'public_no', c.public_no, 'created_at', c.created_at, 'as_of', t); END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object('kind', e.kind, 'at', e.at, 'by', coalesce(o.display_name, 'System'), 'by_id', e.actor) ORDER BY e.id), '[]'::jsonb),
         min(e.at) FILTER (WHERE e.kind IN ('received', 'in_review', 'decided', 'returned', 'closed')), max(e.at) FILTER (WHERE e.kind = 'closed')
    INTO ev, seen, closed_at FROM desk.fadm_escalation_event e LEFT JOIN desk.fadm_owner o ON o.id = e.actor WHERE e.case_id = c.id AND e.at <= t;
  st := coalesce(ev -> (jsonb_array_length(ev) - 1) ->> 'kind', 'created');
  -- the other cases of the same company, newest first, with their state of now
  SELECT coalesce(jsonb_agg(jsonb_build_object('public_no', x.public_no, 'reason', x.reason, 'status', x.st) ORDER BY x.id DESC) FILTER (WHERE x.rn <= 5), '[]'::jsonb),
         count(*) FILTER (WHERE x.st <> 'closed'), count(*) FILTER (WHERE x.st = 'closed' AND x.created_at > clock_timestamp() - interval '90 days')
    INTO rel, n_open, n_closed
    FROM (SELECT e.id, e.public_no, e.reason, e.created_at, row_number() OVER (ORDER BY e.id DESC) AS rn,
                 coalesce((SELECT k.kind FROM desk.fadm_escalation_event k WHERE k.case_id = e.id ORDER BY k.id DESC LIMIT 1), 'created') AS st
          FROM desk.fadm_escalation e WHERE e.company_ref = c.company_ref AND e.id <> c.id) x;
  -- the crossing that carried it (only a case that arrived over the signed connection has one)
  SELECT jsonb_build_object('at', min(i.at), 'tries', count(*)) INTO xing FROM desk.fadm_bridge_intake i WHERE i.case_no = c.case_no HAVING count(*) > 0;
  -- previous and next case of the list this member may see
  SELECT e.public_no INTO pv FROM desk.fadm_escalation e WHERE e.id < c.id AND CASE WHEN chair AND c.company_ref NOT LIKE 'TEST-%' THEN e.company_ref NOT LIKE 'TEST-%' ELSE e.company_ref = c.company_ref END ORDER BY e.id DESC LIMIT 1;
  SELECT e.public_no INTO nx FROM desk.fadm_escalation e WHERE e.id > c.id AND CASE WHEN chair AND c.company_ref NOT LIKE 'TEST-%' THEN e.company_ref NOT LIKE 'TEST-%' ELSE e.company_ref = c.company_ref END ORDER BY e.id LIMIT 1;
  proof := desk.fadm_escalation_case_proof(c.id);   -- proves every event of THIS case, also the ones after the as-of moment
  RETURN jsonb_build_object('why', 'ok', 'case_no', c.case_no, 'public_no', c.public_no, 'company_ref', c.company_ref, 'reason', c.reason, 'priority', c.priority, 'status', st,
    'created_at', c.created_at, 'as_of', t, 'live', p_as_of IS NULL, 'target_minutes', tgt, 'due_at', c.created_at + make_interval(mins => tgt),
    'first_seen_at', seen, 'route', desk.fadm_intake_route(c.reason), 'by', (SELECT o.display_name FROM desk.fadm_owner o WHERE o.id = c.actor), 'by_id', c.actor,
    'guide', c.runbook_key, 'events', ev, 'related', rel, 'related_open', n_open, 'related_closed_90', n_closed, 'crossing', xing,
    'viewers', viewers, 'viewer_ids', vids, 'prev_no', pv, 'next_no', nx, 'record_ok', (proof ->> 'ok')::boolean, 'events_checked', jsonb_array_length(ev),
    'proof_events', (proof ->> 'events')::int, 'proof_digest', left(proof ->> 'digest', 16),
    'first_answer_met', CASE WHEN seen IS NULL THEN NULL ELSE seen <= c.created_at + make_interval(mins => tgt) END,
    'past_due', CASE WHEN closed_at IS NOT NULL THEN closed_at > c.created_at + make_interval(mins => tgt) ELSE t > c.created_at + make_interval(mins => tgt) END);
END $f$;

-- 6) SELF-AUDIT --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_escalation_page2_verify() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT jsonb_build_object('duplicate_ids', (SELECT count(*) - count(DISTINCT id) FROM desk.fadm_escalation),
    'undefined_keys', (SELECT count(*) FROM desk.fadm_escalation e, unnest(ARRAY['created', 'due', 'urgency', 'company', 'reason', 'state']) s WHERE desk.fadm_escalation_sortkey(e.id, s) IS NULL),
    'read_chain_ok', (desk.fadm_escalation_read_verify() ->> 'ok')::boolean,
    'read_heads_ok', (desk.fadm_escalation_read_heads_verify() ->> 'ok')::boolean,
    'public_no_ok', NOT EXISTS (SELECT 1 FROM desk.fadm_escalation e WHERE e.public_no IS DISTINCT FROM desk.fadm_escalation_public_form(e.id))) $f$;

CREATE OR REPLACE FUNCTION desk.fadm_escalation_case_audit() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET TimeZone = 'UTC' AS $f$
  SELECT jsonb_build_object(
    'mark', desk.fadm_escalation_mark_now(),
    'marks', (SELECT count(*) FROM desk.fadm_escalation_mark),
    'public_no_ok', NOT EXISTS (SELECT 1 FROM desk.fadm_escalation e WHERE e.public_no IS DISTINCT FROM desk.fadm_escalation_public_form(e.id)),
    'every_number_reads_back', NOT EXISTS (SELECT 1 FROM desk.fadm_escalation e WHERE desk.fadm_escalation_no_norm(e.public_no) IS DISTINCT FROM e.case_no),
    'old_mark_reads_back', NOT EXISTS (SELECT 1 FROM desk.fadm_escalation e, desk.fadm_escalation_mark m WHERE desk.fadm_escalation_no_norm(m.mark || e.case_no) IS DISTINCT FROM e.case_no),
    'event_chain_ok', desk.fadm_escalation_chain_verify(),
    'every_case_proof_ok', NOT EXISTS (SELECT 1 FROM desk.fadm_escalation e WHERE NOT (desk.fadm_escalation_case_proof(e.id) ->> 'ok')::boolean),
    'mark_change_in_ledger', EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind = 'case.mark')) $f$;

CREATE OR REPLACE FUNCTION desk.fadm_escalation_number_audit() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT jsonb_build_object(
    'scheme', (SELECT n.scheme FROM desk.fadm_escalation_numbering n ORDER BY n.id DESC LIMIT 1),
    'numbering_chain_ok', desk.fadm_escalation_numbering_verify(),
    'public_no_ok', NOT EXISTS (SELECT 1 FROM desk.fadm_escalation e WHERE e.public_no IS DISTINCT FROM desk.fadm_escalation_public_form(e.id)),
    'no_date_in_number', NOT EXISTS (SELECT 1 FROM desk.fadm_escalation e WHERE e.public_no !~ '^ANEXO-M-ESC-[0-9]{6,19}$'),
    'every_number_reads_back', NOT EXISTS (SELECT 1 FROM desk.fadm_escalation e WHERE desk.fadm_escalation_no_norm(e.public_no) IS DISTINCT FROM e.case_no),
    'old_numbers_read_back', NOT EXISTS (SELECT 1 FROM desk.fadm_escalation e WHERE desk.fadm_escalation_no_norm('ANEXO-M-' || e.case_no) IS DISTINCT FROM e.case_no OR desk.fadm_escalation_no_norm(e.case_no) IS DISTINCT FROM e.case_no),
    'engine_numbers_unchanged', NOT EXISTS (SELECT 1 FROM desk.fadm_escalation e WHERE e.case_no !~ ('-' || desk.fadm_escalation_engine_tail(e.id) || '$')),
    'change_in_ledger', EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind = 'case.mark' AND l.detail ->> 'scheme' = 'mark_plus_sequence')) $f$;

REVOKE ALL ON FUNCTION desk.fadm_escalation_public_form(bigint), desk.fadm_escalation_engine_tail(bigint), desk.fadm_escalation_numbering_verify(), desk.fadm_escalation_number_audit() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.fadm_escalation_case_proof(bigint), desk.fadm_escalation_mark_now(), desk.fadm_escalation_no_norm(text), desk.fadm_escalation_case(uuid,text,timestamptz), desk.fadm_escalation_case_audit(), desk.fadm_escalation_detail(uuid,text), desk.fadm_escalation_page2_verify() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION desk.fadm_escalation_case(uuid,text,timestamptz), desk.fadm_escalation_detail(uuid,text) TO desk_app;

-- =====================================================================================================================================================================================================
-- SELFTEST (rolled back).
-- =====================================================================================================================================================================================================
CREATE FUNCTION pg_temp.ad70_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD70 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE tz0 text := current_setting('TimeZone'); o uuid; o2 uuid; chair uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0'; co text := 'co70-' || substr(sfx, 1, 8);
  a bigint; b bigint; c3 bigint; tc bigint; na text; nb text; pa text; r jsonb; t0 timestamptz; n0 bigint;
BEGIN
  PERFORM set_config('TimeZone', 'UTC', true);   -- the selftest writes its rows like the Desk app does: in UTC
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a70-' || sfx || '@selftest.invalid', 'AD70 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('b70-' || sfx || '@selftest.invalid', 'AD70 Second', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('c70-' || sfx || '@selftest.invalid', 'AD70 Chair', 'owner', h, 'active', true) RETURNING id INTO chair;
  INSERT INTO desk.fadm_escalation (request_id, company_ref, reason, priority, flag, audit_ref, note, actor) VALUES ('rq70a' || substr(sfx, 1, 16), co, 'other', 'high', 'none', 'audit:secret70', 'a private note', o) RETURNING id, case_no, public_no INTO a, na, pa;
  INSERT INTO desk.fadm_escalation (request_id, company_ref, reason, priority, flag, audit_ref, note, actor, created_at) VALUES ('rq70b' || substr(sfx, 1, 16), co, 'suspended', 'normal', 'none', '', '', o, now() - interval '1 hour') RETURNING id, case_no INTO b, nb;
  INSERT INTO desk.fadm_escalation (request_id, company_ref, reason, priority, flag, audit_ref, note, actor, created_at) VALUES ('rq70c' || substr(sfx, 1, 16), co, 'cannot_sign_in', 'urgent', 'none', '', '', o, now() - interval '1 hour') RETURNING id INTO c3;
  INSERT INTO desk.fadm_escalation (request_id, company_ref, reason, priority, flag, audit_ref, note, actor) VALUES ('rq70t' || substr(sfx, 1, 16), 'TEST-70-' || substr(sfx, 1, 8), 'other', 'normal', 'none', '', '', chair) RETURNING id INTO tc;
  SELECT created_at INTO t0 FROM desk.fadm_escalation WHERE id = b;
  INSERT INTO desk.fadm_escalation_event (case_id, kind, actor) VALUES (b, 'created', o), (b, 'queued', NULL), (b, 'received', o2), (b, 'in_review', o2);   -- the AD10 trigger stamps every event with the clock of the transaction
  INSERT INTO desk.fadm_escalation_event (case_id, kind, actor) VALUES (c3, 'created', o), (c3, 'closed', o2);
  -- the mark
  PERFORM pg_temp.ad70_ok(desk.fadm_escalation_mark_now() = 'ANEXO-M-' AND pa = desk.fadm_escalation_public_form(a) AND pa ~ '^ANEXO-M-ESC-[0-9]{6,19}$', 'the stored public number is ANEXO-M-ESC- and its own auto number, no date');
  PERFORM pg_temp.ad70_ok(desk.fadm_escalation_no_norm(pa) = na AND desk.fadm_escalation_no_norm(lower(pa)) = na AND desk.fadm_escalation_no_norm('ANEXOM-' || na) = na AND desk.fadm_escalation_no_norm(na) = na, 'the new mark, the old mark, small letters and the engine number all read back to the same case');
  PERFORM pg_temp.ad70_ok(desk.fadm_escalation_no_norm('XX-' || na) IS NULL AND desk.fadm_escalation_no_norm('x; drop') IS NULL AND desk.fadm_escalation_no_norm(NULL) IS NULL AND desk.fadm_escalation_no_norm('ANEXO-M-ESC-1-2') IS NULL, 'an unknown mark and a bad number read as nothing');
  BEGIN UPDATE desk.fadm_escalation_mark SET mark = 'EVIL-' WHERE mark = 'ANEXOM-'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD70 selftest: a mark was edited'; END IF; END;
  BEGIN DELETE FROM desk.fadm_escalation_mark; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD70 selftest: a mark was deleted'; END IF; END;
  BEGIN INSERT INTO desk.fadm_escalation_mark (mark) VALUES ('bad mark'); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD70 selftest: a badly shaped mark was stored'; END IF; END;
  BEGIN UPDATE desk.fadm_escalation SET public_no = 'ANEXO-M-ESC-000000-00001' WHERE id = a; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD70 selftest: the public number was written by hand'; END IF; END;
  -- the case door
  SELECT count(*) INTO n0 FROM desk.fadm_escalation_read;
  r := desk.fadm_escalation_case(o, 'ANEXO-M-' || nb, NULL);
  PERFORM pg_temp.ad70_ok(r ->> 'why' = 'ok' AND r ->> 'case_no' = nb AND r ->> 'public_no' = desk.fadm_escalation_public_form(b) AND r ->> 'status' = 'in_review' AND (r ->> 'live')::boolean, 'the case opens by its public number with its state of now');
  PERFORM pg_temp.ad70_ok(NOT (r ? 'note') AND NOT (r ? 'audit_ref') AND r::text NOT LIKE '%secret70%' AND r::text NOT LIKE '%private note%', 'the answer never holds the note or the audit reference');
  PERFORM pg_temp.ad70_ok(jsonb_array_length(r -> 'events') = 4 AND r -> 'events' -> 1 ->> 'by' = 'System' AND r -> 'events' -> 2 ->> 'by' = 'AD70 Second' AND (r ->> 'events_checked')::int = 4, 'every event comes with who did it, a step without a person says System');
  PERFORM pg_temp.ad70_ok(r ->> 'by_id' = o::text AND r -> 'events' -> 0 ->> 'by_id' = o::text AND r -> 'events' -> 1 -> 'by_id' = 'null'::jsonb AND r -> 'events' -> 2 ->> 'by_id' = o2::text AND jsonb_array_length(r -> 'viewer_ids') = 0, 'the case and every event carry the stable actor id (a step without a person has a null id), so the screen never joins by name');
  PERFORM pg_temp.ad70_ok((r ->> 'first_seen_at')::timestamptz = now() AND (r ->> 'target_minutes')::int = 240 AND (r ->> 'due_at')::timestamptz = t0 + interval '240 minutes', 'the first answer time, the target and the due time are right');
  PERFORM pg_temp.ad70_ok((r ->> 'related_open')::int = 1 AND (r ->> 'related_closed_90')::int = 1 AND jsonb_array_length(r -> 'related') = 2 AND r -> 'related' -> 0 ->> 'status' = 'closed', 'the other cases of the company are counted by their state of now');
  PERFORM pg_temp.ad70_ok(r ->> 'prev_no' = pa AND r ->> 'next_no' = (SELECT public_no FROM desk.fadm_escalation WHERE id = c3), 'previous and next are the neighbours inside the same company for staff');
  PERFORM pg_temp.ad70_ok((r ->> 'proof_events')::int = 4 AND r ->> 'proof_digest' ~ '^[0-9a-f]{16}$' AND r ->> 'proof_digest' = left(desk.fadm_escalation_case_proof(b) ->> 'digest', 16), 'the case-scoped proof covers the four events and its short mark is the digest');
  PERFORM pg_temp.ad70_ok((r ->> 'first_answer_met')::boolean AND NOT (r ->> 'past_due')::boolean, 'the server says the first answer met its target and the case is not past due');
  PERFORM pg_temp.ad70_ok((desk.fadm_escalation_case_proof(b) ->> 'digest') <> (desk.fadm_escalation_case_proof(c3) ->> 'digest') AND (desk.fadm_escalation_case_proof(a) ->> 'events')::int = 0 AND (desk.fadm_escalation_case_proof(a) ->> 'ok')::boolean, 'two cases have two digests, a case without events proves empty');
  PERFORM pg_temp.ad70_ok((SELECT p.proconfig::text LIKE '%statement_timeout=5s%' AND p.proconfig::text LIKE '%lock_timeout=2s%' FROM pg_proc p WHERE p.oid = 'desk.fadm_escalation_case(uuid,text,timestamptz)'::regprocedure), 'the case door carries its own time limits');
  PERFORM pg_temp.ad70_ok(desk.fadm_escalation_case(o, (SELECT case_no FROM desk.fadm_escalation WHERE id = c3), NULL) ->> 'first_answer_met' = 'false' AND desk.fadm_escalation_case(o, (SELECT case_no FROM desk.fadm_escalation WHERE id = c3), NULL) ->> 'past_due' = 'true', 'an urgent case first touched and closed an hour after it opened missed its 15 minute target and is past due');
  PERFORM pg_temp.ad70_ok(r -> 'crossing' = 'null'::jsonb AND (r ->> 'record_ok')::boolean AND r ->> 'route' = desk.fadm_intake_route('suspended') AND jsonb_array_length(r -> 'viewers') = 0, 'a case made by staff has no crossing, the record recomputes, nobody else is viewing');
  PERFORM pg_temp.ad70_ok((SELECT count(*) FROM desk.fadm_escalation_read) = n0 + 3 AND (desk.fadm_escalation_read_verify() ->> 'ok')::boolean, 'one chained read row is written for every look (three here) and the chain still recomputes');
  -- who else is viewing
  r := desk.fadm_escalation_case(o2, nb, NULL);
  PERFORM pg_temp.ad70_ok(r -> 'viewers' = jsonb_build_array('AD70 Agent') AND r -> 'viewer_ids' = jsonb_build_array(o::text), 'the second member is told that the first one has the case open, by name and by id');
  -- as-of history
  r := desk.fadm_escalation_case(o, nb, t0 + interval '13 minutes');
  PERFORM pg_temp.ad70_ok(r ->> 'why' = 'ok' AND r ->> 'status' = 'created' AND jsonb_array_length(r -> 'events') = 0 AND r ->> 'first_seen_at' IS NULL AND NOT (r ->> 'live')::boolean, 'as of minute 13 the case existed, nothing had happened yet and nobody had seen it');
  r := desk.fadm_escalation_case(o, nb, now());
  PERFORM pg_temp.ad70_ok(r ->> 'status' = 'in_review' AND jsonb_array_length(r -> 'events') = 4 AND (r ->> 'as_of')::timestamptz = now(), 'as of the moment of the events the case shows all four');
  PERFORM pg_temp.ad70_ok(desk.fadm_escalation_case(o, nb, t0 - interval '1 hour') ->> 'why' = 'not_yet' AND desk.fadm_escalation_case(o, nb, clock_timestamp() + interval '1 day') ->> 'why' = 'bad_input', 'a moment before the case says not yet, a moment in the future is refused');
  -- closed words and strangers
  PERFORM pg_temp.ad70_ok(desk.fadm_escalation_case(o, 'ANEXO-M-ESC-000000-00000', NULL) ->> 'why' = 'unknown_case' AND desk.fadm_escalation_case(o, 'x; drop', NULL) ->> 'why' = 'bad_input' AND desk.fadm_escalation_case(gen_random_uuid(), nb, NULL) IS NULL AND desk.fadm_escalation_case(NULL, nb, NULL) IS NULL, 'an unknown number, a bad number and a stranger get nothing');
  -- TEST- cases
  PERFORM pg_temp.ad70_ok(desk.fadm_escalation_case(o, (SELECT case_no FROM desk.fadm_escalation WHERE id = tc), NULL) ->> 'why' = 'unknown_case' AND desk.fadm_escalation_case(chair, (SELECT case_no FROM desk.fadm_escalation WHERE id = tc), NULL) ->> 'why' = 'ok', 'a TEST- case opens for the Chairman and not for staff');
  r := desk.fadm_escalation_case(chair, nb, NULL);
  PERFORM pg_temp.ad70_ok(r ->> 'why' = 'ok' AND coalesce(r ->> 'next_no', '') NOT IN (SELECT public_no FROM desk.fadm_escalation WHERE company_ref LIKE 'TEST-%') AND coalesce(r ->> 'prev_no', '') NOT IN (SELECT public_no FROM desk.fadm_escalation WHERE company_ref LIKE 'TEST-%'), 'the Chairman walks every company but never lands on a TEST- case from a real one');
  -- the old detail door takes the new mark, and the audits
  PERFORM pg_temp.ad70_ok(desk.fadm_escalation_detail(o, pa) ->> 'why' = 'ok' AND desk.fadm_escalation_detail(o, 'ANEXOM-' || na) ->> 'case_no' = na AND desk.fadm_escalation_detail(o, pa) ->> 'by_id' = o::text, 'the AD69 detail door opens by the new and by the old mark and carries the maker id');
  r := desk.fadm_escalation_case_audit();
  -- FIX after his live editor run (8 Dec 03:23): the selftest judged facts about the WHOLE real table (old chain, every real case) and stopped the install on one of them without saying which.
  -- Now the selftest proves only what it made itself and the mark; facts about the real table are separate named lines of AD70-check, and a failing line names itself.
  PERFORM pg_temp.ad70_ok(r ->> 'mark' = 'ANEXO-M-' AND (r ->> 'marks')::int >= 2, 'the mark of today is ANEXO-M- and the old mark is kept: ' || r::text);
  PERFORM pg_temp.ad70_ok((desk.fadm_escalation_case_proof(b) ->> 'ok')::boolean AND (desk.fadm_escalation_case_proof(c3) ->> 'ok')::boolean, 'the cases made by this selftest prove on their own: ' || r::text);
  PERFORM pg_temp.ad70_ok(EXISTS (SELECT 1 FROM desk.fadm_escalation e WHERE e.id IN (a, b, c3) AND e.public_no = desk.fadm_escalation_public_form(e.id) AND desk.fadm_escalation_no_norm(e.public_no) = e.case_no AND desk.fadm_escalation_no_norm('ANEXOM-' || e.case_no) = e.case_no), 'the selftest cases store and read back both marks: ' || r::text);
  PERFORM pg_temp.ad70_ok(r ?& ARRAY['public_no_ok', 'every_number_reads_back', 'old_mark_reads_back', 'event_chain_ok', 'every_case_proof_ok', 'mark_change_in_ledger'], 'the self-audit answers every named fact: ' || r::text);
  PERFORM pg_temp.ad70_ok((desk.fadm_escalation_page2_verify() ->> 'public_no_ok')::boolean, 'the AD69 self-audit agrees with the new mark');
  -- the proof does not depend on the time zone of the person who reads it
  PERFORM set_config('TimeZone', 'Asia/Karachi', true);
  PERFORM pg_temp.ad70_ok((desk.fadm_escalation_case_proof(b) ->> 'ok')::boolean AND (desk.fadm_escalation_case(o, nb, NULL) ->> 'record_ok')::boolean AND (desk.fadm_escalation_case_audit() ->> 'every_case_proof_ok')::boolean, 'a reader in another time zone gets the same proof');
  PERFORM set_config('TimeZone', 'America/Los_Angeles', true);
  PERFORM pg_temp.ad70_ok((desk.fadm_escalation_case_proof(c3) ->> 'ok')::boolean AND (desk.fadm_escalation_case_audit() ->> 'event_chain_ok')::boolean, 'a reader on the other side of the world gets the same proof');
  PERFORM set_config('TimeZone', 'UTC', true);
  -- the number of today (his 8 Dec word): ANEXO-M-ESC- and one auto number
  PERFORM pg_temp.ad70_ok(desk.fadm_escalation_public_form(37) = 'ANEXO-M-ESC-000037' AND desk.fadm_escalation_public_form(1234567) = 'ANEXO-M-ESC-1234567', 'the form pads to six digits and never cuts a digit');
  PERFORM pg_temp.ad70_ok(desk.fadm_escalation_engine_tail(37) = '00037' AND desk.fadm_escalation_engine_tail(123456) = '123456' AND desk.fadm_escalation_engine_tail(100001) <> desk.fadm_escalation_engine_tail(100002), 'the engine tail never cuts an id of 100000 or more (no collision)');
  PERFORM pg_temp.ad70_ok(na ~ ('^ESC-[0-9]{6}-' || desk.fadm_escalation_engine_tail(a) || '$') AND position(to_char(now() AT TIME ZONE 'UTC', 'YYMMDD') IN pa) = 0, 'the engine number keeps its shape and the public number carries no date');
  PERFORM pg_temp.ad70_ok(desk.fadm_escalation_no_norm('ANEXO-M-' || na) = na AND desk.fadm_escalation_no_norm('  ' || lower(pa) || ' ') = na AND desk.fadm_escalation_no_norm('ANEXO-M-ESC-999999999999') IS NULL AND desk.fadm_escalation_no_norm('ANEXO-M-ESC-12') IS NULL, 'the new number and every older form open the case, an unknown number opens nothing');
  BEGIN UPDATE desk.fadm_escalation_numbering SET pattern = 'X-0000' WHERE scheme = 'mark_plus_sequence'; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD70 selftest: the numbering history was edited'; END IF; END;
  BEGIN DELETE FROM desk.fadm_escalation_numbering; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD70 selftest: the numbering history was deleted'; END IF; END;
  r := desk.fadm_escalation_number_audit();
  PERFORM pg_temp.ad70_ok(r ->> 'scheme' = 'mark_plus_sequence' AND (r ->> 'numbering_chain_ok')::boolean AND r ?& ARRAY['public_no_ok', 'no_date_in_number', 'every_number_reads_back', 'old_numbers_read_back', 'engine_numbers_unchanged', 'change_in_ledger'], 'the number self-audit answers every named fact: ' || r::text);
  -- the rate limit
  INSERT INTO desk.fadm_escalation_read (actor, scope, dir, size) SELECT o, 'mine', 'first', 25 FROM generate_series(1, 120);
  PERFORM pg_temp.ad70_ok(desk.fadm_escalation_case(o, nb, NULL) ->> 'why' = 'slow_down', 'more than 120 looks a minute are told to slow down');
  RAISE EXCEPTION 'AD70 selftest passed, rolling back' USING ERRCODE = 'P0C0F';
EXCEPTION WHEN SQLSTATE 'P0C0F' THEN PERFORM set_config('TimeZone', tz0, true); RAISE NOTICE 'AD70 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
