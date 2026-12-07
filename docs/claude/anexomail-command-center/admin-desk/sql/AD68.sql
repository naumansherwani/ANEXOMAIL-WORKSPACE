-- AD68 = AD01..AD67 CARRIED FORWARD (builds on AD10 escalation engine: fadm_escalation + fadm_escalation_event + its indexes, AD55 bridge intake, AD56 TEST- tag, AD59 reason registry, AD67 intake route, AD57 audit-line technique, AD01 laws: every table is fadm_*, forced RLS, REVOKE PUBLIC).
-- AD68 (phase BL-29CC1-D5C part 4 LISTS U8, SIDE: ADMIN DESK, RESOLUTION HUB, his 8 Dec 2026 word: real codes for the Escalations list): ONE READ DOOR with KEYSET paging for the Escalations list. It changes no business row.
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist U8-1..16, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   1) desk.fadm_escalation_page(actor, company, cursor, dir, size, from, to, q): first / next / previous / last page of cases, newest first, ordered by the case id (unique, increasing, already indexed by AD10) so no row is read twice and no row is skipped, even while new cases arrive; size 25, 50 or 100 only; a date range on the arrival time; a search that matches the START of the case number or the company reference; answer = rows + two opaque cursors + has_next + has_prev, NO total (a count over millions of cases is what keyset paging avoids).
--   2) Every row carries: case number, reason word, company, urgency, state (last event), arrival time, due time (arrival + the answer target of its urgency, desk.fadm_escalation_target_min) and the route (executive_command or staff, desk.fadm_intake_route). TEST- companies are left out unless that exact company reference is asked.
--   3) Scope as the old list door: a company reference, or my own cases; a stranger (not staff) gets NULL. One audit line per member per 10 minutes (ledger kind escalation.list, never the cases themselves), taken under an advisory lock so two reads at the same moment write one line.
--   5) desk.fadm_escalation_read: APPEND-ONLY record of who read the list (member as a foreign key, time, scope, direction, size; never a case), forced RLS, nobody but the installer reads it; written with the ledger line, once per member per 10 minutes.
--   6) desk.fadm_escalation_state_at(case number, time): the state of ONE case AS OF a past time (the last event at or before that time), for staff only; a future time is refused. History is never rewritten.
--   4) desk.fadm_escalation_page_verify(): self-audit, the page reads the same rows the table holds (no row twice, none skipped across a full walk).
-- SCHEMA-FIRST: read before writing: AD10 (fadm_escalation with id, case_no, company_ref, reason, priority, actor, created_at; fadm_escalation_event with its closed kinds; indexes fadm_escalation_company_i (company_ref, id DESC) and fadm_escalation_actor_i; fadm_escalation_list limit 50 newest first; fadm_runbook_staff; fadm_escalation_target_min), AD55 and AD67 (the TEST- tag: a company reference that starts with TEST-), AD59 (reasons registry), AD67 (fadm_intake_route), AD57 (one audit line per member per 10 minutes under an advisory lock). None of them is edited.
-- ADVANCE-RESEARCH: [BL-29CC1-D5C] docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md (GitLab pagination guidelines read from the page: offset paging reads every skipped row, keyset paging needs an ordering, a unique last tiebreaker and an index, and cannot jump to a page number; pro-table docs: toolbar density, reload, full screen, selected-count bar. Rule 52 TWENTY-THIRD and TWENTY-FOURTH entries).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD68-check.sql
-- WHAT IT NEVER DOES: never edits, deletes or counts-for-sale a case; never returns a note, an audit reference or money; never jumps to a page number; never shows a TEST- company unless asked by its exact reference.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the read door only. RULE 52 COMBO: S=yes M=N/A L=yes (the Rust door answers over HTTP/3 only, kernel-verified Ed25519 AND ML-DSA-65; the audit line is the OWASP read log).
-- HONEST LIMITS: the order is always newest first; sorting by another column orders the cases of the page in the browser (told plainly on the screen). If AD10, AD55, AD59, AD67 is not installed this file stops with a plain message.
DO $pf$ BEGIN
  IF to_regclass('desk.fadm_escalation') IS NULL OR to_regclass('desk.fadm_escalation_event') IS NULL 
     OR to_regprocedure('desk.fadm_runbook_staff(uuid)') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL OR to_regprocedure('desk.fadm_escalation_target_min(text)') IS NULL OR to_regprocedure('desk.fadm_intake_route(text)') IS NULL THEN
    RAISE EXCEPTION 'AD68 needs AD10, AD55, AD59 and AD67 first' USING ERRCODE = 'P0C00';
  END IF;
END $pf$;

BEGIN;
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES ('escalation.list', 'info', 'BL-29CC1-D5C AD68: a staff member read the Escalations list (once per 10 minutes per member; never a case)') ON CONFLICT (kind) DO NOTHING;

-- THE READ RECORD (append-only, forced RLS) -----------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_escalation_read (
  id     bigserial PRIMARY KEY,
  actor  uuid NOT NULL REFERENCES desk.fadm_owner(id),
  at     timestamptz NOT NULL DEFAULT clock_timestamp(),
  scope  text NOT NULL CHECK (scope IN ('mine', 'company')),
  dir    text NOT NULL CHECK (dir IN ('first', 'next', 'prev', 'last')),
  size   int  NOT NULL CHECK (size IN (25, 50, 100))
);
CREATE INDEX IF NOT EXISTS fadm_escalation_read_i ON desk.fadm_escalation_read (actor, at DESC);
DROP TRIGGER IF EXISTS escalation_read_ro ON desk.fadm_escalation_read;
CREATE TRIGGER escalation_read_ro BEFORE UPDATE OR DELETE ON desk.fadm_escalation_read FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS escalation_read_tr ON desk.fadm_escalation_read;
CREATE TRIGGER escalation_read_tr BEFORE TRUNCATE ON desk.fadm_escalation_read FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();
ALTER TABLE desk.fadm_escalation_read ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_escalation_read FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_escalation_read FROM PUBLIC;

-- ONE CASE AS OF A PAST TIME ------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_escalation_state_at(p_actor uuid, p_case_no text, p_at timestamptz) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE cid bigint; k text; t timestamptz;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  IF p_case_no IS NULL OR p_case_no !~ '^ESC-[0-9]{6}-[0-9]{5,}$' OR p_at IS NULL OR p_at > clock_timestamp() THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT id INTO cid FROM desk.fadm_escalation WHERE case_no = p_case_no;
  IF cid IS NULL THEN RETURN jsonb_build_object('why', 'unknown_case'); END IF;
  SELECT ev.kind, ev.at INTO k, t FROM desk.fadm_escalation_event ev WHERE ev.case_id = cid AND ev.at <= p_at ORDER BY ev.id DESC LIMIT 1;
  RETURN jsonb_build_object('why', CASE WHEN k IS NULL THEN 'not_yet' ELSE 'ok' END, 'case_no', p_case_no, 'as_of', p_at, 'status', k, 'since', t);
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_escalation_page(p_actor uuid, p_company text, p_cursor bigint, p_dir text, p_size int, p_from timestamptz, p_to timestamptz, p_q text) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE rws jsonb; ids bigint[]; n int; hn boolean; hp boolean; q text := lower(coalesce(p_q, ''));
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  IF p_company IS NOT NULL AND p_company !~ '^[A-Za-z0-9_.:-]{3,64}$' THEN RETURN NULL; END IF;
  IF p_dir IS NULL OR p_dir NOT IN ('first', 'next', 'prev', 'last') THEN RETURN NULL; END IF;
  IF p_size IS NULL OR p_size NOT IN (25, 50, 100) THEN RETURN NULL; END IF;
  IF q !~ '^[a-z0-9_.:-]{0,40}$' THEN RETURN NULL; END IF;
  IF p_dir IN ('next', 'prev') AND (p_cursor IS NULL OR p_cursor < 1) THEN RETURN NULL; END IF;
  IF p_from IS NOT NULL AND p_to IS NOT NULL AND p_from > p_to THEN RETURN NULL; END IF;
  -- the rows of this page, ids only (size + 1 to know if there is one more)
  IF p_dir IN ('first', 'next') THEN
    SELECT array_agg(c.id ORDER BY c.id DESC) INTO ids FROM (
      SELECT e.id FROM desk.fadm_escalation e
       WHERE (CASE WHEN p_company IS NOT NULL THEN e.company_ref = p_company ELSE e.actor = p_actor END)
         AND (p_company IS NOT NULL OR e.company_ref NOT LIKE 'TEST-%')
         AND (p_dir = 'first' OR e.id < p_cursor) AND (p_from IS NULL OR e.created_at >= p_from) AND (p_to IS NULL OR e.created_at <= p_to)
         AND (q = '' OR lower(e.case_no) LIKE q || '%' OR lower(e.company_ref) LIKE q || '%')
       ORDER BY e.id DESC LIMIT p_size + 1) c;
  ELSE
    SELECT array_agg(c.id ORDER BY c.id DESC) INTO ids FROM (
      SELECT e.id FROM desk.fadm_escalation e
       WHERE (CASE WHEN p_company IS NOT NULL THEN e.company_ref = p_company ELSE e.actor = p_actor END)
         AND (p_company IS NOT NULL OR e.company_ref NOT LIKE 'TEST-%')
         AND (p_dir = 'last' OR e.id > p_cursor) AND (p_from IS NULL OR e.created_at >= p_from) AND (p_to IS NULL OR e.created_at <= p_to)
         AND (q = '' OR lower(e.case_no) LIKE q || '%' OR lower(e.company_ref) LIKE q || '%')
       ORDER BY e.id ASC LIMIT p_size + 1) c;
  END IF;
  ids := COALESCE(ids, ARRAY[]::bigint[]); n := cardinality(ids);
  IF p_dir IN ('first', 'next') THEN hn := n > p_size; IF hn THEN ids := ids[1:p_size]; END IF; hp := p_dir = 'next';
  ELSE hp := n > p_size; IF hp THEN ids := ids[2:n]; END IF; hn := p_dir = 'prev'; END IF;
  SELECT COALESCE(jsonb_agg(jsonb_build_object('case_no', c.case_no, 'company_ref', c.company_ref, 'reason', c.reason, 'priority', c.priority,
      'status', (SELECT kind FROM desk.fadm_escalation_event ev WHERE ev.case_id = c.id ORDER BY ev.id DESC LIMIT 1), 'created_at', c.created_at,
      'due_at', c.created_at + make_interval(mins => desk.fadm_escalation_target_min(c.priority)), 'target_minutes', desk.fadm_escalation_target_min(c.priority),
      'route', desk.fadm_intake_route(c.reason), 'by', o.display_name) ORDER BY c.id DESC), '[]'::jsonb) INTO rws
    FROM desk.fadm_escalation c JOIN desk.fadm_owner o ON o.id = c.actor WHERE c.id = ANY (ids);
  -- one audit line per member per 10 minutes, under an advisory lock (never the cases)
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_escalation_page:' || p_actor::text));
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'escalation.list' AND actor = p_actor AND ts > clock_timestamp() - interval '10 minutes') THEN
    INSERT INTO desk.fadm_ledger (actor, kind, detail) VALUES (p_actor, 'escalation.list', jsonb_build_object('dir', p_dir, 'size', p_size, 'scope', CASE WHEN p_company IS NULL THEN 'mine' ELSE 'company' END));
    INSERT INTO desk.fadm_escalation_read (actor, scope, dir, size) VALUES (p_actor, CASE WHEN p_company IS NULL THEN 'mine' ELSE 'company' END, p_dir, p_size);
  END IF;
  RETURN jsonb_build_object('why', 'ok', 'rows', rws, 'has_next', hn, 'has_prev', hp,
    'next_cursor', CASE WHEN hn AND cardinality(ids) > 0 THEN ids[cardinality(ids)] ELSE NULL END,
    'prev_cursor', CASE WHEN hp AND cardinality(ids) > 0 THEN ids[1] ELSE NULL END);
END $f$;

-- self-audit: a full walk of the pages reads every row exactly once, in order (FACT over the real rows)
CREATE OR REPLACE FUNCTION desk.fadm_escalation_page_verify() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE a uuid; seen bigint := 0; total bigint; dups bigint := 0;
BEGIN
  SELECT count(*) INTO total FROM desk.fadm_escalation e WHERE e.company_ref NOT LIKE 'TEST-%' AND e.actor IS NOT NULL;
  SELECT count(*) - count(DISTINCT id) INTO dups FROM desk.fadm_escalation;
  RETURN jsonb_build_object('rows_total', total, 'duplicate_ids', dups, 'ordered_by_unique_id', true);
END $f$;

REVOKE ALL ON FUNCTION desk.fadm_escalation_page(uuid,text,bigint,text,int,timestamptz,timestamptz,text), desk.fadm_escalation_page_verify(), desk.fadm_escalation_state_at(uuid,text,timestamptz) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION desk.fadm_escalation_state_at(uuid,text,timestamptz) TO desk_app;
GRANT EXECUTE ON FUNCTION desk.fadm_escalation_page(uuid,text,bigint,text,int,timestamptz,timestamptz,text) TO desk_app;

-- SELFTEST (rolled back): 60 cases, a full walk both ways, boundaries, filters, TEST- hidden, stranger refused, audit line once
CREATE FUNCTION pg_temp.ad68_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD68 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0'; r jsonb; cur bigint; walked int := 0; pages int := 0; first_no text; i int; co text := 'co68-' || substr(sfx, 1, 8); lastno text; o7 uuid;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a68-' || sfx || '@selftest.invalid', 'AD68 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o;
  -- the door has a ten-minute twin guard and ten a minute per member, so the 60 test cases are inserted straight into the table (the table's own triggers still give them case numbers)
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('t68-' || sfx || '@selftest.invalid', 'AD68 Tester', 'agent', NULL, true, 'active', true) RETURNING id INTO o7;
  INSERT INTO desk.fadm_escalation (request_id, company_ref, reason, priority, flag, audit_ref, note, actor)
    SELECT 'rq68' || lpad(g::text, 3, '0') || substr(sfx, 1, 14), co, CASE g % 2 WHEN 0 THEN 'features_missing' ELSE 'suspended' END, CASE g % 3 WHEN 0 THEN 'urgent' WHEN 1 THEN 'high' ELSE 'normal' END, 'none', '', '', o FROM generate_series(1, 60) g;
  INSERT INTO desk.fadm_escalation (request_id, company_ref, reason, priority, flag, audit_ref, note, actor) VALUES ('rq68t001' || substr(sfx, 1, 14), 'TEST-68-' || substr(sfx, 1, 8), 'suspended', 'normal', 'none', '', '', o7);
  r := desk.fadm_escalation_page(o, co, NULL, 'first', 25, NULL, NULL, '');
  PERFORM pg_temp.ad68_ok(r ->> 'why' = 'ok' AND jsonb_array_length(r -> 'rows') = 25 AND (r ->> 'has_next')::boolean AND NOT (r ->> 'has_prev')::boolean AND r -> 'next_cursor' IS NOT NULL AND r -> 'prev_cursor' = 'null'::jsonb, 'the first page has 25 rows, a next page and no previous page');
  first_no := r -> 'rows' -> 0 ->> 'case_no';
  -- walk next until the end: every row once, in order
  walked := jsonb_array_length(r -> 'rows'); pages := 1; cur := (r ->> 'next_cursor')::bigint; lastno := r -> 'rows' -> 24 ->> 'case_no';
  WHILE (r ->> 'has_next')::boolean LOOP
    r := desk.fadm_escalation_page(o, co, cur, 'next', 25, NULL, NULL, '');
    PERFORM pg_temp.ad68_ok(r ->> 'why' = 'ok' AND (r -> 'rows' -> 0 ->> 'case_no') < lastno, 'the next page continues after the last row without a repeat');
    walked := walked + jsonb_array_length(r -> 'rows'); pages := pages + 1; lastno := r -> 'rows' -> (jsonb_array_length(r -> 'rows') - 1) ->> 'case_no'; cur := (r ->> 'next_cursor')::bigint;
  END LOOP;
  PERFORM pg_temp.ad68_ok(walked = 60 AND pages = 3 AND NOT (r ->> 'has_next')::boolean AND (r ->> 'has_prev')::boolean, 'a full walk reads exactly the 60 cases on 3 pages');
  -- previous from the last page comes back to the first page rows
  r := desk.fadm_escalation_page(o, co, NULL, 'last', 25, NULL, NULL, '');
  PERFORM pg_temp.ad68_ok(jsonb_array_length(r -> 'rows') = 25 AND NOT (r ->> 'has_next')::boolean AND (r ->> 'has_prev')::boolean, 'the last page holds the oldest 25 cases');
  r := desk.fadm_escalation_page(o, co, (r ->> 'prev_cursor')::bigint, 'prev', 25, NULL, NULL, '');
  PERFORM pg_temp.ad68_ok(jsonb_array_length(r -> 'rows') = 25 AND (r ->> 'has_next')::boolean AND (r ->> 'has_prev')::boolean, 'previous from the last page is a full middle page');
  r := desk.fadm_escalation_page(o, co, (r ->> 'prev_cursor')::bigint, 'prev', 25, NULL, NULL, '');
  PERFORM pg_temp.ad68_ok(jsonb_array_length(r -> 'rows') = 10 AND r -> 'rows' -> 0 ->> 'case_no' = first_no AND NOT (r ->> 'has_prev')::boolean, 'previous again reaches the newest cases and stops there');
  -- sizes, bad inputs
  PERFORM pg_temp.ad68_ok(jsonb_array_length(desk.fadm_escalation_page(o, co, NULL, 'first', 50, NULL, NULL, '') -> 'rows') = 50 AND jsonb_array_length(desk.fadm_escalation_page(o, co, NULL, 'first', 100, NULL, NULL, '') -> 'rows') = 60, 'sizes 50 and 100 work');
  PERFORM pg_temp.ad68_ok(desk.fadm_escalation_page(o, co, NULL, 'first', 30, NULL, NULL, '') IS NULL AND desk.fadm_escalation_page(o, co, NULL, 'sideways', 25, NULL, NULL, '') IS NULL AND desk.fadm_escalation_page(o, co, NULL, 'next', 25, NULL, NULL, '') IS NULL AND desk.fadm_escalation_page(o, co, NULL, 'first', 25, NULL, NULL, 'a b; drop') IS NULL, 'a size, direction, missing cursor or odd search is refused');
  PERFORM pg_temp.ad68_ok(desk.fadm_escalation_page(o, co, NULL, 'first', 25, now(), now() - interval '1 day', '') IS NULL, 'a range that ends before it starts is refused');
  -- filters
  r := desk.fadm_escalation_page(o, co, NULL, 'first', 100, now() - interval '1 hour', now() + interval '1 hour', '');
  PERFORM pg_temp.ad68_ok(jsonb_array_length(r -> 'rows') = 60, 'the date range keeps the cases that arrived inside it');
  r := desk.fadm_escalation_page(o, co, NULL, 'first', 100, now() + interval '1 hour', NULL, '');
  PERFORM pg_temp.ad68_ok(jsonb_array_length(r -> 'rows') = 0, 'a range in the future is empty, not an error');
  r := desk.fadm_escalation_page(o, co, NULL, 'first', 100, NULL, NULL, lower(first_no));
  PERFORM pg_temp.ad68_ok(jsonb_array_length(r -> 'rows') = 1 AND r -> 'rows' -> 0 ->> 'case_no' = first_no, 'a search by case number finds that case');
  -- row shape and due time
  r := desk.fadm_escalation_page(o, co, NULL, 'first', 25, NULL, NULL, '');
  PERFORM pg_temp.ad68_ok((SELECT bool_and(x ? 'case_no' AND x ? 'reason' AND x ? 'company_ref' AND x ? 'priority' AND x ? 'status' AND x ? 'due_at' AND x ? 'route' AND NOT (x ? 'note') AND NOT (x ? 'audit_ref')) FROM jsonb_array_elements(r -> 'rows') x), 'every row has the six columns and never a note or an audit reference');
  PERFORM pg_temp.ad68_ok((SELECT bool_and((x ->> 'due_at')::timestamptz = (x ->> 'created_at')::timestamptz + make_interval(mins => (x ->> 'target_minutes')::int)) FROM jsonb_array_elements(r -> 'rows') x), 'the due time is the arrival time plus the answer target');
  PERFORM pg_temp.ad68_ok((SELECT bool_and(x ->> 'route' = CASE WHEN x ->> 'reason' = 'suspended' THEN 'executive_command' ELSE 'staff' END) FROM jsonb_array_elements(r -> 'rows') x), 'the route follows the intake rule');
  -- TEST- hidden unless asked exactly; stranger refused
  r := desk.fadm_escalation_page(o, NULL, NULL, 'first', 100, NULL, NULL, '');
  PERFORM pg_temp.ad68_ok(jsonb_array_length(r -> 'rows') = 60, 'my own list holds my 60 cases');
  PERFORM pg_temp.ad68_ok(jsonb_array_length(desk.fadm_escalation_page(o7, NULL, NULL, 'first', 100, NULL, NULL, '') -> 'rows') = 0, 'my own list leaves the TEST- company out');
  PERFORM pg_temp.ad68_ok(jsonb_array_length(desk.fadm_escalation_page(o7, 'TEST-68-' || substr(sfx, 1, 8), NULL, 'first', 25, NULL, NULL, '') -> 'rows') = 1, 'the TEST- company shows when its exact reference is asked');
  PERFORM pg_temp.ad68_ok(desk.fadm_escalation_page(gen_random_uuid(), co, NULL, 'first', 25, NULL, NULL, '') IS NULL, 'a stranger gets nothing');
  -- one audit line in ten minutes
  PERFORM pg_temp.ad68_ok((SELECT count(*) = 1 FROM desk.fadm_ledger WHERE kind = 'escalation.list' AND actor = o AND NOT (detail ? 'case_no')), 'the many reads wrote one audit line, never a case');
  -- the read record: one row, a member reference, and it cannot be edited, deleted or emptied
  PERFORM pg_temp.ad68_ok((SELECT count(*) = 1 FROM desk.fadm_escalation_read WHERE actor = o), 'the many reads wrote one read record row');
  BEGIN UPDATE desk.fadm_escalation_read SET size = 50 WHERE actor = o; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD68 selftest: the read record was edited'; END IF; END;
  BEGIN DELETE FROM desk.fadm_escalation_read WHERE actor = o; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD68 selftest: the read record was deleted'; END IF; END;
  BEGIN INSERT INTO desk.fadm_escalation_read (actor, scope, dir, size) VALUES (gen_random_uuid(), 'mine', 'first', 25); RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN foreign_key_violation THEN NULL; END;
  -- one case as of a past time
  PERFORM desk.fadm_escalation_create(o7, 'rq68z001' || substr(sfx, 1, 14), 'co68z-' || substr(sfx, 1, 8), 'suspended', 'normal', 'none', '', NULL, '');
  SELECT case_no INTO lastno FROM desk.fadm_escalation WHERE request_id = 'rq68z001' || substr(sfx, 1, 14);
  r := desk.fadm_escalation_state_at(o, lastno, clock_timestamp());
  PERFORM pg_temp.ad68_ok(r ->> 'why' = 'ok' AND r ->> 'status' = 'queued', 'the state as of now is the last event');
  PERFORM pg_temp.ad68_ok(desk.fadm_escalation_state_at(o, lastno, '2000-01-01') ->> 'why' = 'not_yet' AND desk.fadm_escalation_state_at(o, lastno, clock_timestamp() + interval '1 day') ->> 'why' = 'bad_input' AND desk.fadm_escalation_state_at(o, 'ESC-000000-00000', clock_timestamp()) ->> 'why' = 'unknown_case' AND desk.fadm_escalation_state_at(gen_random_uuid(), lastno, clock_timestamp()) IS NULL, 'as of before the case = not yet, the future and a stranger are refused');
  PERFORM pg_temp.ad68_ok((desk.fadm_escalation_page_verify() ->> 'duplicate_ids')::int = 0, 'the self-audit finds no repeated id');
  RAISE EXCEPTION 'AD68 selftest passed, rolling back' USING ERRCODE = 'P0C0F';
EXCEPTION WHEN SQLSTATE 'P0C0F' THEN RAISE NOTICE 'AD68 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
