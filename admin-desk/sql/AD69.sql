-- AD69 = AD01..AD68 CARRIED FORWARD (builds on AD68 fadm_escalation_page + fadm_escalation_read + fadm_escalation_state_at, AD54/AD58 RFC 9162 Merkle helpers desk.bridge_mth, desk.bridge_path, desk.bridge_inclusion_verify, AD10 escalation engine and indexes, AD67 intake route, AD60 levels (the Chairman is the owner role), AD57 audit-line technique, AD01 laws: every table is fadm_*, forced RLS, REVOKE PUBLIC).
-- AD69 (phase BL-29CC1-D5C part 4 LISTS U8, SIDE: ADMIN DESK, RESOLUTION HUB, his 8 Dec 2026 01:10 + 01:12 words: sort across the WHOLE history, all companies in one list, and SQL at the world's advance level): THE SECOND PAGE DOOR AND THE EVIDENCE AROUND IT. AD68 stays installed and untouched; this file is added on top of it and changes no case, event or outbox row.
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS (checklist U8-17..24, docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md):
--   1) desk.fadm_escalation_sortkey(case id, sort): the ONE place that makes the sort value of a case (arrival, due time, urgency, company, reason, state). Paging and cursors both use it, so a cursor can never disagree with the order.
--   2) desk.fadm_escalation_page2(actor, company, all, sort, asc, cursor, dir, size, from, to, q): KEYSET paging on the composite key (sort value, then the unique case id), PostgreSQL row-value comparison (k, id) > (ck, cid), first / next / previous / last, opaque cursor text, no offset, no total. A sort orders the WHOLE history, not one page.
--   3) all = true (every company in one list) is allowed for the Chairman (the owner role, the top level of AD60) ONLY; TEST- companies stay out unless that exact company reference is asked; all together with a company is refused.
--   4) READ EVIDENCE (OWASP: log reads of sensitive data, never the data): the read record fadm_escalation_read (AD68) becomes a SHA-256 hash chain with a domain-separated, length-prefixed row hash and a page digest (a hash of the case numbers shown, never the cases), written for EVERY page read; chain trigger under an advisory lock; desk.fadm_escalation_read_verify() recomputes the whole chain (rows written before AD69 are reported as legacy, never rewritten).
--   5) RFC 9162 Merkle tree head over the read record (desk.fadm_escalation_read_root) and an inclusion proof for one read (desk.fadm_escalation_read_proof, verified by the existing desk.bridge_inclusion_verify): a signed head can later prove which reads exist and that none was removed.
--   6) Read rate limit (OWASP API4): at most 120 page reads a minute per member; over it the door answers slow_down and writes one ledger line. A scraper cannot walk the whole history in seconds.
--   7) desk.fadm_escalation_facets(...): the counts for the same filter by state, urgency and route, plus how many open cases are late; capped at 10000 rows (capped = true) so a huge table never makes the count slow; same permission rules as the page door.
--   9) The PUBLIC case number is STORED: desk.fadm_escalation.public_no = ANEXOM- plus the engine number, a generated column (nobody can write it), unique and indexed; the page door returns it and a search by it works. The engine number ESC-... is not changed.
--  10) desk.fadm_escalation_detail(actor, number): ONE case with its whole timeline of events for the detail page; accepts the public or the engine number; a TEST- case opens only for the Chairman or its maker; never the note or the audit reference; one chained read row per look.
--  11) desk.fadm_escalation_read_head: append-only Merkle heads of the read record (size, RFC 9162 root); desk.fadm_escalation_read_head_take stores a head when the chain grew (idempotent, advisory lock); desk.fadm_escalation_read_heads_verify recomputes EVERY stored head from the rows.
--   8) desk.fadm_escalation_page2_verify(): self-audit, the case id is unique, every sort key is defined for every case, the read chain verifies.
-- SCHEMA-FIRST: read before writing: AD68 (the page door, the read record with its closed scope words, state_at, the audit technique), AD10 (fadm_escalation, indexes (company_ref, id) and (actor, created_at), fadm_escalation_event closed kinds, fadm_escalation_target_min), AD67 (fadm_intake_route), AD60 (the owner role is the Chairman), AD54 and AD58 (bridge_mth, bridge_path, bridge_inclusion_verify, the leaf and node rules of RFC 9162, the policy_root pattern over append-only rows), AD59 (reasons), AD01 (laws). The AD68 scope CHECK is replaced by a wider one; no row is touched.
-- ADVANCE-RESEARCH: [BL-29CC1-D5C] docs/claude/anexomail-command-center/admin-desk/D5C-BL-29CC1-FEATURE-CHECKLIST-07DEC.md (GitLab pagination guidelines read from the page: keyset paging needs an ordering, a UNIQUE last tiebreaker and an index, a non-unique sort column needs the id as the last column; Rule 52 TWENTY-THIRD and TWENTY-FOURTH entries; RFC 9162 Merkle tree and inclusion proof; OWASP Logging Cheat Sheet: log reads of sensitive data without the data; OWASP API4 rate limits).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD69-check.sql
-- WHAT IT NEVER DOES: never edits or deletes a case, an event or a read record row; never returns a note or an audit reference; never jumps to a page number; never lets a non-Chairman read all companies; never shows a TEST- company unless asked by its exact reference; never trusts a cursor: it is checked by shape and used only as a lower or upper bound.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the page, facets and as-of read doors only. RULE 52 COMBO: S=yes M=N/A L=yes (the Rust door stays HTTP/3, every answer kernel-verified Ed25519 AND ML-DSA-65; the read chain and its Merkle head are the OWASP read log).
-- HONEST LIMITS: sorting by state and by due time computes the key per row, so on a very large table those two orders are slower than by arrival (the answer is still one page); the Merkle head is taken on demand, a signed head of it is a later piece; rows of the read record written before this file have no page digest and are reported as legacy. If AD68, AD67, AD60 or the Merkle helpers are missing, this file stops with a plain message.
DO $pf$ BEGIN
  IF to_regprocedure('desk.fadm_escalation_page(uuid,text,bigint,text,int,timestamptz,timestamptz,text)') IS NULL OR to_regclass('desk.fadm_escalation_read') IS NULL
     OR to_regprocedure('desk.fadm_escalation_state_at(uuid,text,timestamptz)') IS NULL OR to_regprocedure('desk.fadm_intake_route(text)') IS NULL OR to_regprocedure('desk.fadm_escalation_target_min(text)') IS NULL
     OR to_regprocedure('desk.bridge_mth(bytea[])') IS NULL OR to_regprocedure('desk.bridge_path(integer,bytea[])') IS NULL OR to_regprocedure('desk.bridge_inclusion_verify(bytea,bigint,bigint,jsonb,bytea)') IS NULL OR to_regprocedure('desk.bridge_append_only()') IS NULL THEN
    RAISE EXCEPTION 'AD69 needs AD54, AD58, AD60, AD67 and AD68 first' USING ERRCODE = 'P0C00';
  END IF;
END $pf$;

BEGIN;
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES ('escalation.list.slow', 'notice', 'BL-29CC1-D5C AD69: a staff member read the Escalations list faster than 120 pages a minute and was told to slow down (never a case)') ON CONFLICT (kind) DO NOTHING;

-- 4) THE READ RECORD BECOMES A HASH CHAIN ------------------------------------------------------------------------------------------------------------------------------------------------------
-- the closed lists of two columns grow (no row is touched) and four columns are added; rows written by AD68 keep chain_v = 0 (legacy) and are never rewritten
ALTER TABLE desk.fadm_escalation_read DROP CONSTRAINT IF EXISTS fadm_escalation_read_scope_check;
ALTER TABLE desk.fadm_escalation_read ADD CONSTRAINT fadm_escalation_read_scope_check CHECK (scope IN ('mine', 'company', 'all'));
ALTER TABLE desk.fadm_escalation_read ADD COLUMN IF NOT EXISTS sort text NOT NULL DEFAULT 'created' CHECK (sort IN ('created', 'due', 'urgency', 'company', 'reason', 'state'));
ALTER TABLE desk.fadm_escalation_read ADD COLUMN IF NOT EXISTS chain_v smallint NOT NULL DEFAULT 0 CHECK (chain_v IN (0, 1));
ALTER TABLE desk.fadm_escalation_read ADD COLUMN IF NOT EXISTS page_digest bytea CHECK (page_digest IS NULL OR length(page_digest) = 32);
ALTER TABLE desk.fadm_escalation_read ADD COLUMN IF NOT EXISTS prev_hash bytea NOT NULL DEFAULT sha256('x'::bytea);
ALTER TABLE desk.fadm_escalation_read ADD COLUMN IF NOT EXISTS hash bytea NOT NULL DEFAULT sha256('x'::bytea);

-- the row hash: domain separation, every field length-prefixed so two different rows can never give the same text, the previous hash inside
CREATE OR REPLACE FUNCTION desk.fadm_escalation_read_hash(p_id bigint, p_actor uuid, p_at timestamptz, p_scope text, p_dir text, p_size int, p_sort text, p_digest bytea, p_prev bytea) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(convert_to('anexomail.desk.escalation.read.v1' || chr(31) ||
    length(p_id::text)::text || ':' || p_id::text || chr(31) || length(p_actor::text)::text || ':' || p_actor::text || chr(31) ||
    length(((extract(epoch FROM p_at) * 1000000)::bigint)::text)::text || ':' || ((extract(epoch FROM p_at) * 1000000)::bigint)::text || chr(31) ||
    length(p_scope)::text || ':' || p_scope || chr(31) || length(p_dir)::text || ':' || p_dir || chr(31) || length(p_size::text)::text || ':' || p_size::text || chr(31) ||
    length(p_sort)::text || ':' || p_sort || chr(31) || '64:' || coalesce(encode(p_digest, 'hex'), repeat('-', 64)) || chr(31) || '64:' || encode(p_prev, 'hex'), 'UTF8')) $f$;

CREATE OR REPLACE FUNCTION desk.fadm_escalation_read_chain() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE prev bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_escalation_read.chain'));   -- one writer at a time, so the chain has no fork
  SELECT r.hash INTO prev FROM desk.fadm_escalation_read r WHERE r.chain_v = 1 ORDER BY r.id DESC LIMIT 1;
  NEW.chain_v := 1; NEW.prev_hash := coalesce(prev, sha256(convert_to('anexomail.desk.escalation.read.genesis.v1', 'UTF8')));
  NEW.hash := desk.fadm_escalation_read_hash(NEW.id, NEW.actor, NEW.at, NEW.scope, NEW.dir, NEW.size, NEW.sort, NEW.page_digest, NEW.prev_hash);
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS escalation_read_chain ON desk.fadm_escalation_read;
CREATE TRIGGER escalation_read_chain BEFORE INSERT ON desk.fadm_escalation_read FOR EACH ROW EXECUTE FUNCTION desk.fadm_escalation_read_chain();

-- self-audit of the chain: every chained row recomputes and points at the hash before it
CREATE OR REPLACE FUNCTION desk.fadm_escalation_read_verify() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE r record; prev bytea := sha256(convert_to('anexomail.desk.escalation.read.genesis.v1', 'UTF8')); n bigint := 0; bad bigint := 0; legacy bigint;
BEGIN
  SELECT count(*) INTO legacy FROM desk.fadm_escalation_read WHERE chain_v = 0;
  FOR r IN SELECT * FROM desk.fadm_escalation_read WHERE chain_v = 1 ORDER BY id LOOP
    n := n + 1;
    IF r.prev_hash IS DISTINCT FROM prev OR r.hash IS DISTINCT FROM desk.fadm_escalation_read_hash(r.id, r.actor, r.at, r.scope, r.dir, r.size, r.sort, r.page_digest, r.prev_hash) THEN bad := bad + 1; END IF;
    prev := r.hash;
  END LOOP;
  RETURN jsonb_build_object('chained_rows', n, 'broken_rows', bad, 'legacy_rows', legacy, 'ok', bad = 0);
END $f$;

-- 5) RFC 9162 MERKLE HEAD AND INCLUSION PROOF OVER THE READ RECORD ------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_escalation_read_root(p_size bigint) RETURNS bytea LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE leaves bytea[];
BEGIN
  IF p_size IS NULL OR p_size < 1 OR p_size > 50000 THEN RETURN NULL; END IF;
  SELECT array_agg(y.hash ORDER BY y.id) INTO leaves FROM (SELECT id, hash FROM desk.fadm_escalation_read WHERE chain_v = 1 ORDER BY id LIMIT p_size) y;
  IF coalesce(array_length(leaves, 1), 0) <> p_size THEN RETURN NULL; END IF;
  RETURN desk.bridge_mth(leaves);
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_escalation_read_proof(p_index bigint, p_size bigint) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE leaves bytea[]; path bytea[]; out jsonb := '[]'::jsonb; x bytea; root bytea;
BEGIN
  IF p_index IS NULL OR p_size IS NULL OR p_index < 1 OR p_size < p_index OR p_size > 50000 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT array_agg(y.hash ORDER BY y.id) INTO leaves FROM (SELECT id, hash FROM desk.fadm_escalation_read WHERE chain_v = 1 ORDER BY id LIMIT p_size) y;
  IF coalesce(array_length(leaves, 1), 0) <> p_size THEN RETURN jsonb_build_object('why', 'no_such_size'); END IF;
  path := desk.bridge_path((p_index - 1)::integer, leaves); root := desk.bridge_mth(leaves);
  FOREACH x IN ARRAY path LOOP out := out || to_jsonb(encode(x, 'hex')); END LOOP;
  -- the proof is checked here before it is given: a proof that does not verify is never handed out
  IF NOT desk.bridge_inclusion_verify(leaves[p_index], p_index - 1, p_size, out, root) THEN RETURN jsonb_build_object('why', 'proof_failed'); END IF;
  RETURN jsonb_build_object('why', 'ok', 'index', p_index - 1, 'size', p_size, 'leaf', encode(leaves[p_index], 'hex'), 'root', encode(root, 'hex'), 'proof', out);
END $f$;

-- 9) THE PUBLIC CASE NUMBER, STORED (his 8 Dec word: ANEXOM-ESC-261201-00768) -----------------------------------------------------------------------------------------------------------------
-- The case number of the engine (ESC-...) stays as it is: the signed link, the receipts and the records of both sides carry it. The number people see is now STORED beside it,
-- made by the database itself from the case number (a generated column: nobody can write it, it can never disagree), unique and indexed, so a search by it is an index search.
ALTER TABLE desk.fadm_escalation ADD COLUMN IF NOT EXISTS public_no text GENERATED ALWAYS AS ('ANEXOM-' || case_no) STORED;
CREATE UNIQUE INDEX IF NOT EXISTS fadm_escalation_public_no_u ON desk.fadm_escalation (public_no);
CREATE INDEX IF NOT EXISTS fadm_escalation_public_no_lower_i ON desk.fadm_escalation (lower(public_no) text_pattern_ops);
-- the all-companies list with a date range walks by arrival time: one index for it
CREATE INDEX IF NOT EXISTS fadm_escalation_created_id_i ON desk.fadm_escalation (created_at, id);

-- 10) ONE CASE, WITH ITS WHOLE TIMELINE (the server side of the detail page) ---------------------------------------------------------------------------------------------------------------
-- Staff may open a case of their own or of a company they name; the Chairman may open any case. The answer holds the public number, the six columns, the route,
-- the due time, and every event in order (what happened, when). It never holds the note or the audit reference. One chained read row is written for the look.
CREATE OR REPLACE FUNCTION desk.fadm_escalation_detail(p_actor uuid, p_no text) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE c desk.fadm_escalation%ROWTYPE; no text := upper(coalesce(p_no, '')); chair boolean; ev jsonb; recent int;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  IF no LIKE 'ANEXOM-%' THEN no := substr(no, 8); END IF;
  IF no !~ '^ESC-[0-9]{6}-[0-9]{5,}$' THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT count(*) INTO recent FROM desk.fadm_escalation_read r WHERE r.actor = p_actor AND r.at > clock_timestamp() - interval '1 minute';
  IF recent >= 120 THEN RETURN jsonb_build_object('why', 'slow_down'); END IF;
  SELECT * INTO c FROM desk.fadm_escalation e WHERE e.case_no = no;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'unknown_case'); END IF;
  chair := EXISTS (SELECT 1 FROM desk.fadm_owner o WHERE o.id = p_actor AND o.role = 'owner' AND o.active);
  -- a TEST- case is opened by the Chairman or by the member who made it, nobody else
  IF c.company_ref LIKE 'TEST-%' AND NOT chair AND c.actor <> p_actor THEN RETURN jsonb_build_object('why', 'unknown_case'); END IF;
  SELECT coalesce(jsonb_agg(jsonb_build_object('kind', e.kind, 'at', e.at) ORDER BY e.id), '[]'::jsonb) INTO ev FROM desk.fadm_escalation_event e WHERE e.case_id = c.id;
  INSERT INTO desk.fadm_escalation_read (actor, scope, dir, size, sort, page_digest)
    VALUES (p_actor, CASE WHEN chair THEN 'all' ELSE 'company' END, 'first', 25, 'created', sha256(convert_to('detail|' || c.case_no, 'UTF8')));
  RETURN jsonb_build_object('why', 'ok', 'case_no', c.case_no, 'public_no', c.public_no, 'company_ref', c.company_ref, 'reason', c.reason, 'priority', c.priority,
    'status', coalesce(ev -> (jsonb_array_length(ev) - 1) ->> 'kind', 'created'), 'created_at', c.created_at,
    'due_at', c.created_at + make_interval(mins => desk.fadm_escalation_target_min(c.priority)), 'target_minutes', desk.fadm_escalation_target_min(c.priority),
    'route', desk.fadm_intake_route(c.reason), 'by', (SELECT o.display_name FROM desk.fadm_owner o WHERE o.id = c.actor), 'events', ev);
END $f$;

-- 11) SIGNED-HEAD READY: Merkle heads of the read record, kept for ever ---------------------------------------------------------------------------------------------------------------------
-- A head is the size of the read chain and its RFC 9162 root at a moment. Heads are append-only. The check below recomputes every stored head from the rows:
-- if a read row were ever removed or changed, an older head would no longer recompute. (The signature over a head is made by the Rust worker in a later piece.)
CREATE TABLE IF NOT EXISTS desk.fadm_escalation_read_head (
  id       bigserial PRIMARY KEY,
  size     bigint NOT NULL CHECK (size >= 1),
  root     bytea  NOT NULL CHECK (length(root) = 32),
  taken_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  taken_by uuid REFERENCES desk.fadm_owner(id),
  UNIQUE (size)
);
DROP TRIGGER IF EXISTS escalation_read_head_ro ON desk.fadm_escalation_read_head;
CREATE TRIGGER escalation_read_head_ro BEFORE UPDATE OR DELETE ON desk.fadm_escalation_read_head FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS escalation_read_head_tr ON desk.fadm_escalation_read_head;
CREATE TRIGGER escalation_read_head_tr BEFORE TRUNCATE ON desk.fadm_escalation_read_head FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();
ALTER TABLE desk.fadm_escalation_read_head ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_escalation_read_head FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_escalation_read_head FROM PUBLIC;

-- take a head when the chain has grown since the last one (idempotent: the same size is never stored twice; a twin call waits on the advisory lock)
CREATE OR REPLACE FUNCTION desk.fadm_escalation_read_head_take(p_actor uuid) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '30s' AS $f$
DECLARE n bigint; lastn bigint; rt bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_escalation_read_head'));
  SELECT count(*) INTO n FROM desk.fadm_escalation_read WHERE chain_v = 1;
  SELECT max(size) INTO lastn FROM desk.fadm_escalation_read_head;
  IF n < 1 THEN RETURN jsonb_build_object('why', 'empty'); END IF;
  IF n > 50000 THEN RETURN jsonb_build_object('why', 'too_large'); END IF;
  IF lastn IS NOT NULL AND lastn >= n THEN RETURN jsonb_build_object('why', 'no_growth', 'size', lastn); END IF;
  rt := desk.fadm_escalation_read_root(n);
  IF rt IS NULL THEN RETURN jsonb_build_object('why', 'no_root'); END IF;
  INSERT INTO desk.fadm_escalation_read_head (size, root, taken_by) VALUES (n, rt, p_actor);
  RETURN jsonb_build_object('why', 'ok', 'size', n, 'root', encode(rt, 'hex'));
END $f$;

-- every stored head must still recompute from the rows (FACT over the real rows)
CREATE OR REPLACE FUNCTION desk.fadm_escalation_read_heads_verify() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '60s' AS $f$
DECLARE h record; n bigint := 0; bad bigint := 0;
BEGIN
  FOR h IN SELECT size, root FROM desk.fadm_escalation_read_head ORDER BY size LOOP
    n := n + 1;
    IF desk.fadm_escalation_read_root(h.size) IS DISTINCT FROM h.root THEN bad := bad + 1; END IF;
  END LOOP;
  RETURN jsonb_build_object('heads', n, 'broken_heads', bad, 'ok', bad = 0);
END $f$;

-- 1) THE SORT VALUE, ONE PLACE --------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_escalation_sortkey(p_id bigint, p_sort text) RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT (CASE p_sort
      WHEN 'created' THEN lpad(e.id::text, 20, '0')
      WHEN 'due' THEN lpad(((extract(epoch FROM e.created_at + make_interval(mins => desk.fadm_escalation_target_min(e.priority))) * 1000000)::bigint)::text, 20, '0')
      WHEN 'urgency' THEN CASE e.priority WHEN 'urgent' THEN '0' WHEN 'high' THEN '1' ELSE '2' END
      WHEN 'company' THEN e.company_ref
      WHEN 'reason' THEN e.reason
      WHEN 'state' THEN coalesce((SELECT ev.kind FROM desk.fadm_escalation_event ev WHERE ev.case_id = e.id ORDER BY ev.id DESC LIMIT 1), 'created')
    END)::text FROM desk.fadm_escalation e WHERE e.id = p_id $f$;

-- 2) + 3) + 6) THE SECOND PAGE DOOR --------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_escalation_page2(p_actor uuid, p_company text, p_all boolean, p_sort text, p_asc boolean, p_cursor text, p_dir text, p_size int, p_from timestamptz, p_to timestamptz, p_q text) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
DECLARE ids bigint[]; disp bigint[]; rws jsonb; n int; hn boolean; hp boolean; q text := lower(coalesce(p_q, '')); ck text; cid bigint; up boolean; fwd boolean; scope text; nc text; pc text; dg bytea; recent int;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  IF p_company IS NOT NULL AND p_company !~ '^[A-Za-z0-9_.:-]{3,64}$' THEN RETURN NULL; END IF;
  IF p_sort IS NULL OR p_sort NOT IN ('created', 'due', 'urgency', 'company', 'reason', 'state') OR p_asc IS NULL OR p_all IS NULL THEN RETURN NULL; END IF;
  IF p_dir IS NULL OR p_dir NOT IN ('first', 'next', 'prev', 'last') OR p_size IS NULL OR p_size NOT IN (25, 50, 100) OR q !~ '^[a-z0-9_.:-]{0,40}$' THEN RETURN NULL; END IF;
  IF p_from IS NOT NULL AND p_to IS NOT NULL AND p_from > p_to THEN RETURN NULL; END IF;
  IF p_all AND (p_company IS NOT NULL OR NOT EXISTS (SELECT 1 FROM desk.fadm_owner o WHERE o.id = p_actor AND o.role = 'owner' AND o.active)) THEN RETURN jsonb_build_object('why', 'not_allowed'); END IF;
  IF p_dir IN ('next', 'prev') THEN
    IF p_cursor IS NULL OR p_cursor !~ '^[A-Za-z0-9_.:-]{1,64}\|[0-9]{1,18}$' THEN RETURN NULL; END IF;
    ck := split_part(p_cursor, '|', 1); cid := split_part(p_cursor, '|', 2)::bigint;
  END IF;
  -- 6) read rate limit: 120 pages a minute per member, one ledger line a minute when it bites
  SELECT count(*) INTO recent FROM desk.fadm_escalation_read r WHERE r.actor = p_actor AND r.at > clock_timestamp() - interval '1 minute';
  IF recent >= 120 THEN
    IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'escalation.list.slow' AND actor = p_actor AND ts > clock_timestamp() - interval '1 minute') THEN
      INSERT INTO desk.fadm_ledger (actor, kind, detail) VALUES (p_actor, 'escalation.list.slow', jsonb_build_object('per_minute', recent));
    END IF;
    RETURN jsonb_build_object('why', 'slow_down');
  END IF;
  scope := CASE WHEN p_all THEN 'all' WHEN p_company IS NULL THEN 'mine' ELSE 'company' END;
  fwd := p_dir IN ('first', 'next'); up := CASE WHEN fwd THEN p_asc ELSE NOT p_asc END;   -- up = the comparison and the order of THIS fetch
  SELECT array_agg(s.id ORDER BY CASE WHEN up THEN s.k END ASC, CASE WHEN NOT up THEN s.k END DESC, CASE WHEN up THEN s.id END ASC, CASE WHEN NOT up THEN s.id END DESC) INTO ids FROM (
    SELECT c.id, c.k FROM (
      SELECT e.id, desk.fadm_escalation_sortkey(e.id, p_sort) COLLATE "C" AS k FROM desk.fadm_escalation e
       WHERE (CASE WHEN p_all THEN true WHEN p_company IS NOT NULL THEN e.company_ref = p_company ELSE e.actor = p_actor END)
         AND (p_company IS NOT NULL OR e.company_ref NOT LIKE 'TEST-%')
         AND (p_from IS NULL OR e.created_at >= p_from) AND (p_to IS NULL OR e.created_at <= p_to)
         AND (q = '' OR lower(e.case_no) LIKE q || '%' OR lower(e.company_ref) LIKE q || '%' OR lower(e.public_no) LIKE q || '%')) c
     WHERE p_dir IN ('first', 'last') OR (up AND (c.k, c.id) > (ck COLLATE "C", cid)) OR (NOT up AND (c.k, c.id) < (ck COLLATE "C", cid))
     ORDER BY CASE WHEN up THEN c.k END ASC, CASE WHEN NOT up THEN c.k END DESC, CASE WHEN up THEN c.id END ASC, CASE WHEN NOT up THEN c.id END DESC LIMIT p_size + 1) s;
  ids := COALESCE(ids, ARRAY[]::bigint[]); n := cardinality(ids);
  IF fwd THEN hn := n > p_size; hp := p_dir = 'next'; ELSE hp := n > p_size; hn := p_dir = 'prev'; END IF;
  IF n > p_size THEN ids := ids[1:p_size]; END IF;
  -- displayed order: a backward fetch is turned round
  IF fwd THEN disp := ids; ELSE SELECT COALESCE(array_agg(x ORDER BY ord DESC), ARRAY[]::bigint[]) INTO disp FROM unnest(ids) WITH ORDINALITY t(x, ord); END IF;
  SELECT COALESCE(jsonb_agg(jsonb_build_object('case_no', c.case_no, 'public_no', c.public_no, 'company_ref', c.company_ref, 'reason', c.reason, 'priority', c.priority,
      'status', (SELECT kind FROM desk.fadm_escalation_event ev WHERE ev.case_id = c.id ORDER BY ev.id DESC LIMIT 1), 'created_at', c.created_at,
      'due_at', c.created_at + make_interval(mins => desk.fadm_escalation_target_min(c.priority)), 'target_minutes', desk.fadm_escalation_target_min(c.priority),
      'route', desk.fadm_intake_route(c.reason), 'by', o.display_name) ORDER BY d.ord), '[]'::jsonb),
    sha256(convert_to(p_sort || '|' || scope || '|' || coalesce(string_agg(c.case_no, ',' ORDER BY d.ord), ''), 'UTF8')) INTO rws, dg
    FROM unnest(disp) WITH ORDINALITY d(id, ord) JOIN desk.fadm_escalation c ON c.id = d.id JOIN desk.fadm_owner o ON o.id = c.actor;
  IF cardinality(disp) > 0 THEN
    nc := CASE WHEN hn THEN desk.fadm_escalation_sortkey(disp[cardinality(disp)], p_sort) || '|' || disp[cardinality(disp)] END;
    pc := CASE WHEN hp THEN desk.fadm_escalation_sortkey(disp[1], p_sort) || '|' || disp[1] END;
  END IF;
  -- 4) the read evidence: one chained row for EVERY page, holding a digest of the case numbers shown and never the cases; the ledger line stays once per ten minutes
  INSERT INTO desk.fadm_escalation_read (actor, scope, dir, size, sort, page_digest) VALUES (p_actor, scope, p_dir, p_size, p_sort, dg);
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_escalation_page2:' || p_actor::text));
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'escalation.list' AND actor = p_actor AND ts > clock_timestamp() - interval '10 minutes') THEN
    INSERT INTO desk.fadm_ledger (actor, kind, detail) VALUES (p_actor, 'escalation.list', jsonb_build_object('dir', p_dir, 'size', p_size, 'scope', scope, 'sort', p_sort));
  END IF;
  RETURN jsonb_build_object('why', 'ok', 'rows', rws, 'has_next', hn, 'has_prev', hp, 'next_cursor', nc, 'prev_cursor', pc, 'sort', p_sort, 'asc', p_asc, 'scope', scope);
END $f$;

-- 7) FACETS: the counts for the same filter ------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_escalation_facets(p_actor uuid, p_company text, p_all boolean, p_from timestamptz, p_to timestamptz, p_q text) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
DECLARE q text := lower(coalesce(p_q, '')); total int; capped boolean; st jsonb; ur jsonb; rt jsonb; late int;
BEGIN
  IF p_actor IS NULL OR NOT desk.fadm_runbook_staff(p_actor) THEN RETURN NULL; END IF;
  IF p_company IS NOT NULL AND p_company !~ '^[A-Za-z0-9_.:-]{3,64}$' THEN RETURN NULL; END IF;
  IF p_all IS NULL OR q !~ '^[a-z0-9_.:-]{0,40}$' OR (p_from IS NOT NULL AND p_to IS NOT NULL AND p_from > p_to) THEN RETURN NULL; END IF;
  IF p_all AND (p_company IS NOT NULL OR NOT EXISTS (SELECT 1 FROM desk.fadm_owner o WHERE o.id = p_actor AND o.role = 'owner' AND o.active)) THEN RETURN jsonb_build_object('why', 'not_allowed'); END IF;
  WITH f AS MATERIALIZED (
    SELECT e.id,
           desk.fadm_escalation_sortkey(e.id, 'state') AS st,
           e.priority AS pr,
           desk.fadm_intake_route(e.reason) AS rt,
           e.created_at + make_interval(mins => desk.fadm_escalation_target_min(e.priority)) AS due
      FROM desk.fadm_escalation e
     WHERE (CASE WHEN p_all THEN true WHEN p_company IS NOT NULL THEN e.company_ref = p_company ELSE e.actor = p_actor END)
       AND (p_company IS NOT NULL OR e.company_ref NOT LIKE 'TEST-%')
       AND (p_from IS NULL OR e.created_at >= p_from) AND (p_to IS NULL OR e.created_at <= p_to)
       AND (q = '' OR lower(e.case_no) LIKE q || '%' OR lower(e.company_ref) LIKE q || '%' OR lower(e.public_no) LIKE q || '%')
     ORDER BY e.id DESC LIMIT 10001),
  g AS MATERIALIZED (SELECT * FROM f ORDER BY id DESC LIMIT 10000)
  SELECT (SELECT count(*) FROM g)::int,
         (SELECT count(*) FROM f) > 10000,
         coalesce((SELECT jsonb_object_agg(x.st, x.c) FROM (SELECT g.st, count(*) c FROM g GROUP BY g.st) x), '{}'::jsonb),
         coalesce((SELECT jsonb_object_agg(x.pr, x.c) FROM (SELECT g.pr, count(*) c FROM g GROUP BY g.pr) x), '{}'::jsonb),
         coalesce((SELECT jsonb_object_agg(x.rt, x.c) FROM (SELECT g.rt, count(*) c FROM g GROUP BY g.rt) x), '{}'::jsonb),
         (SELECT count(*) FROM g WHERE g.st IN ('created', 'queued', 'received', 'in_review', 'stuck') AND g.due < clock_timestamp())::int
    INTO total, capped, st, ur, rt, late;
  RETURN jsonb_build_object('why', 'ok', 'total', total, 'capped', capped, 'by_state', st, 'by_urgency', ur, 'by_route', rt, 'late', late);
END $f$;

CREATE OR REPLACE FUNCTION desk.fadm_escalation_page2_verify() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT jsonb_build_object('duplicate_ids', (SELECT count(*) - count(DISTINCT id) FROM desk.fadm_escalation),
    'undefined_keys', (SELECT count(*) FROM desk.fadm_escalation e, unnest(ARRAY['created', 'due', 'urgency', 'company', 'reason', 'state']) s WHERE desk.fadm_escalation_sortkey(e.id, s) IS NULL),
    'read_chain_ok', (desk.fadm_escalation_read_verify() ->> 'ok')::boolean,
    'read_heads_ok', (desk.fadm_escalation_read_heads_verify() ->> 'ok')::boolean,
    'public_no_ok', NOT EXISTS (SELECT 1 FROM desk.fadm_escalation e WHERE e.public_no IS DISTINCT FROM 'ANEXOM-' || e.case_no)) $f$;

REVOKE ALL ON FUNCTION desk.fadm_escalation_read_hash(bigint,uuid,timestamptz,text,text,int,text,bytea,bytea), desk.fadm_escalation_read_chain(), desk.fadm_escalation_read_verify(), desk.fadm_escalation_read_root(bigint), desk.fadm_escalation_read_proof(bigint,bigint),
  desk.fadm_escalation_sortkey(bigint,text), desk.fadm_escalation_page2(uuid,text,boolean,text,boolean,text,text,int,timestamptz,timestamptz,text), desk.fadm_escalation_facets(uuid,text,boolean,timestamptz,timestamptz,text), desk.fadm_escalation_page2_verify(),
  desk.fadm_escalation_detail(uuid,text), desk.fadm_escalation_read_head_take(uuid), desk.fadm_escalation_read_heads_verify() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION desk.fadm_escalation_page2(uuid,text,boolean,text,boolean,text,text,int,timestamptz,timestamptz,text), desk.fadm_escalation_facets(uuid,text,boolean,timestamptz,timestamptz,text), desk.fadm_escalation_detail(uuid,text) TO desk_app;

-- =====================================================================================================================================================================================================
-- SELFTEST (rolled back). 60 cases, every sort in both directions, the whole read evidence, the all-companies rule, the rate limit, cursor safety.
-- =====================================================================================================================================================================================================
CREATE FUNCTION pg_temp.ad69_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD69 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; chair uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0'; r jsonb; walked int; co text := 'co69-' || substr(sfx, 1, 8); s text; a boolean; seen text[]; prevk text; k text; x jsonb; ok boolean; rid bigint; n0 bigint; rt jsonb; pr jsonb; lf bytea;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a69-' || sfx || '@selftest.invalid', 'AD69 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('c69-' || sfx || '@selftest.invalid', 'AD69 Chair', 'owner', h, 'active', true) RETURNING id INTO chair;
  -- the table law of the engine allows ten a minute through its door, so the 60 test cases go straight into the table (its own triggers still number them)
  INSERT INTO desk.fadm_escalation (request_id, company_ref, reason, priority, flag, audit_ref, note, actor)
    SELECT 'rq69' || lpad(g::text, 3, '0') || substr(sfx, 1, 14), co || '-' || (g % 4), (ARRAY['suspended', 'features_missing', 'other', 'cannot_sign_in'])[g % 4 + 1], (ARRAY['urgent', 'high', 'normal'])[g % 3 + 1], 'none', '', '', o FROM generate_series(1, 60) g;
  INSERT INTO desk.fadm_escalation (request_id, company_ref, reason, priority, flag, audit_ref, note, actor) VALUES ('rq69t001' || substr(sfx, 1, 14), 'TEST-69-' || substr(sfx, 1, 8), 'suspended', 'normal', 'none', '', '', chair);
  -- 1) the sort key is one place and every key is defined for every case
  PERFORM pg_temp.ad69_ok(
    (SELECT count(*) = 0 FROM desk.fadm_escalation e, unnest(ARRAY['created', 'due', 'urgency', 'company', 'reason', 'state']) q2 WHERE e.company_ref LIKE co || '%' AND desk.fadm_escalation_sortkey(e.id, q2) IS NULL),
    'every sort key is defined for every case');
  PERFORM pg_temp.ad69_ok(
    desk.fadm_escalation_sortkey((SELECT min(id) FROM desk.fadm_escalation WHERE company_ref LIKE co || '%'), 'urgency') IN ('0', '1', '2') AND desk.fadm_escalation_sortkey(-1, 'due') IS NULL,
    'the urgency key is 0, 1 or 2 and an unknown case has no key');
  -- 2) every sort, both ways: a full walk reads the 60 cases once each, in key order across the pages
  FOREACH s IN ARRAY ARRAY['created', 'due', 'urgency', 'company', 'reason', 'state'] LOOP
    FOREACH a IN ARRAY ARRAY[true, false] LOOP
      r := desk.fadm_escalation_page2(o, NULL, false, s, a, NULL, 'first', 25, NULL, NULL, ''); walked := 0; seen := ARRAY[]::text[]; prevk := NULL;
      PERFORM pg_temp.ad69_ok(r ->> 'why' = 'ok' AND NOT (r ->> 'has_prev')::boolean, 'the first page of every sort has no previous page (' || s || ')');
      LOOP
        FOR x IN SELECT * FROM jsonb_array_elements(r -> 'rows') LOOP
          walked := walked + 1; seen := seen || (x ->> 'case_no');
          k := CASE s WHEN 'created' THEN x ->> 'case_no' WHEN 'due' THEN x ->> 'due_at' WHEN 'urgency' THEN (CASE x ->> 'priority' WHEN 'urgent' THEN '0' WHEN 'high' THEN '1' ELSE '2' END) WHEN 'company' THEN x ->> 'company_ref' WHEN 'reason' THEN x ->> 'reason' ELSE x ->> 'status' END;
          IF prevk IS NOT NULL THEN PERFORM pg_temp.ad69_ok((a AND k COLLATE "C" >= prevk COLLATE "C") OR (NOT a AND k COLLATE "C" <= prevk COLLATE "C"), 'the order holds across pages (' || s || ' ' || a || ')'); END IF;
          prevk := k;
        END LOOP;
        EXIT WHEN NOT (r ->> 'has_next')::boolean;
        r := desk.fadm_escalation_page2(o, NULL, false, s, a, r ->> 'next_cursor', 'next', 25, NULL, NULL, '');
        PERFORM pg_temp.ad69_ok(r ->> 'why' = 'ok' AND (r ->> 'has_prev')::boolean, 'a next page has a previous page (' || s || ')');
      END LOOP;
      PERFORM pg_temp.ad69_ok(walked = 60 AND (SELECT count(DISTINCT v) FROM unnest(seen) v) = 60, 'a full walk reads the 60 cases once each (' || s || ' ' || a || ')');
    END LOOP;
  END LOOP;
  -- the last page and the way back
  r := desk.fadm_escalation_page2(o, NULL, false, 'company', true, NULL, 'last', 25, NULL, NULL, '');
  PERFORM pg_temp.ad69_ok(
    jsonb_array_length(r -> 'rows') = 25 AND NOT (r ->> 'has_next')::boolean AND (r ->> 'has_prev')::boolean,
    'the last page of a sort is a full page at the end');
  r := desk.fadm_escalation_page2(o, NULL, false, 'company', true, r ->> 'prev_cursor', 'prev', 25, NULL, NULL, '');
  PERFORM pg_temp.ad69_ok(
    jsonb_array_length(r -> 'rows') = 25 AND (r ->> 'has_next')::boolean AND (r ->> 'has_prev')::boolean,
    'previous is a full middle page');
  r := desk.fadm_escalation_page2(o, NULL, false, 'company', true, r ->> 'prev_cursor', 'prev', 25, NULL, NULL, '');
  PERFORM pg_temp.ad69_ok(jsonb_array_length(r -> 'rows') = 10 AND NOT (r ->> 'has_prev')::boolean, 'previous again reaches the top and stops');
  -- filters keep working with the new door
  r := desk.fadm_escalation_page2(o, NULL, false, 'due', true, NULL, 'first', 100, now() - interval '1 hour', now() + interval '1 hour', '');
  PERFORM pg_temp.ad69_ok(jsonb_array_length(r -> 'rows') = 60, 'the date range keeps the cases that arrived inside it');
  PERFORM pg_temp.ad69_ok(
    jsonb_array_length(desk.fadm_escalation_page2(o, NULL, false, 'due', true, NULL, 'first', 100, now() + interval '1 hour', NULL, '') -> 'rows') = 0,
    'a range in the future is empty, not an error');
  r := desk.fadm_escalation_page2(o, NULL, false, 'created', false, NULL, 'first', 25, NULL, NULL, '');
  PERFORM pg_temp.ad69_ok(
    jsonb_array_length(desk.fadm_escalation_page2(o, NULL, false, 'created', false, NULL, 'first', 100, NULL, NULL, lower(r -> 'rows' -> 0 ->> 'case_no')) -> 'rows') = 1,
    'a search by case number finds that case');
  -- 3) all companies: the Chairman only, never with a company, TEST- stays out
  PERFORM pg_temp.ad69_ok(
    desk.fadm_escalation_page2(o, NULL, true, 'created', false, NULL, 'first', 25, NULL, NULL, '') ->> 'why' = 'not_allowed',
    'an Executive cannot read all companies');
  PERFORM pg_temp.ad69_ok(
    desk.fadm_escalation_page2(chair, co || '-1', true, 'created', false, NULL, 'first', 25, NULL, NULL, '') ->> 'why' = 'not_allowed',
    'all together with one company is refused');
  r := desk.fadm_escalation_page2(chair, NULL, true, 'created', false, NULL, 'first', 100, NULL, NULL, '');
  PERFORM pg_temp.ad69_ok(
    r ->> 'why' = 'ok' AND r ->> 'scope' = 'all' AND (SELECT bool_and(x2 ->> 'company_ref' NOT LIKE 'TEST-%') FROM jsonb_array_elements(r -> 'rows') x2) AND jsonb_array_length(r -> 'rows') >= 60,
    'the Chairman reads all companies and never a TEST- one');
  PERFORM pg_temp.ad69_ok(
    jsonb_array_length(desk.fadm_escalation_page2(chair, 'TEST-69-' || substr(sfx, 1, 8), false, 'created', false, NULL, 'first', 25, NULL, NULL, '') -> 'rows') = 1,
    'a TEST- company shows only by its exact reference');
  -- bad input and cursor safety
  PERFORM pg_temp.ad69_ok(
    desk.fadm_escalation_page2(o, NULL, false, 'bogus', true, NULL, 'first', 25, NULL, NULL, '') IS NULL AND desk.fadm_escalation_page2(o, NULL, false, 'due', true, NULL, 'next', 25, NULL, NULL, '') IS NULL AND desk.fadm_escalation_page2(o, NULL, false, 'due', true, 'x; drop|1', 'next', 25, NULL, NULL, '') IS NULL AND desk.fadm_escalation_page2(o, NULL, false, 'due', true, NULL, 'first', 30, NULL, NULL, '') IS NULL AND desk.fadm_escalation_page2(o, NULL, false, 'due', true, NULL, 'sideways', 25, NULL, NULL, '') IS NULL AND desk.fadm_escalation_page2(o, NULL, false, 'due', true, NULL, 'first', 25, NULL, NULL, 'a b; drop') IS NULL AND desk.fadm_escalation_page2(gen_random_uuid(), NULL, false, 'due', true, NULL, 'first', 25, NULL, NULL, '') IS NULL,
    'a sort, cursor, size, direction, search or stranger that is not allowed gets nothing');
  PERFORM pg_temp.ad69_ok(
    desk.fadm_escalation_page2(o, NULL, false, 'due', true, NULL, 'first', 25, now(), now() - interval '1 day', '') IS NULL,
    'a range that ends before it starts is refused');
  -- a cursor from a forged value still returns only rows inside the filter (it is only a bound)
  r := desk.fadm_escalation_page2(o, NULL, false, 'company', true, 'zzzz|999999999', 'next', 25, NULL, NULL, '');
  PERFORM pg_temp.ad69_ok(
    r ->> 'why' = 'ok' AND jsonb_array_length(r -> 'rows') = 0,
    'a forged cursor past the end gives an empty page and no foreign row');
  -- 4) the read evidence: every read is a chained row with a digest, never the cases
  PERFORM pg_temp.ad69_ok(
    (SELECT count(*) >= 40 FROM desk.fadm_escalation_read WHERE actor = o AND chain_v = 1 AND page_digest IS NOT NULL AND length(hash) = 32),
    'every page read wrote a chained read row with a page digest');
  PERFORM pg_temp.ad69_ok(
    (desk.fadm_escalation_read_verify() ->> 'ok')::boolean AND (desk.fadm_escalation_read_verify() ->> 'chained_rows')::int >= 40,
    'the whole read chain recomputes');
  PERFORM pg_temp.ad69_ok(
    (SELECT count(*) = 1 FROM desk.fadm_ledger WHERE kind = 'escalation.list' AND actor = o AND NOT (detail ? 'case_no')),
    'the ledger line stays once per ten minutes and never names a case');
  ok := false; BEGIN UPDATE desk.fadm_escalation_read SET size = 50 WHERE actor = o; EXCEPTION WHEN OTHERS THEN ok := true; END;
  PERFORM pg_temp.ad69_ok(ok, 'a read record row cannot be edited');
  ok := false; BEGIN DELETE FROM desk.fadm_escalation_read WHERE actor = o; EXCEPTION WHEN OTHERS THEN ok := true; END;
  PERFORM pg_temp.ad69_ok(ok, 'a read record row cannot be deleted');
  ok := false; BEGIN TRUNCATE desk.fadm_escalation_read; EXCEPTION WHEN OTHERS THEN ok := true; END;
  PERFORM pg_temp.ad69_ok(ok, 'the read record cannot be emptied');
  ok := false; BEGIN INSERT INTO desk.fadm_escalation_read (actor, scope, dir, size, sort) VALUES (gen_random_uuid(), 'mine', 'first', 25, 'due'); EXCEPTION WHEN foreign_key_violation THEN ok := true; END;
  PERFORM pg_temp.ad69_ok(ok, 'a read row for a member that does not exist is refused');
  -- a forged hash is caught by the self-audit (the trigger recomputes the hash itself, so a forged one is replaced; the audit stays true)
  INSERT INTO desk.fadm_escalation_read (actor, scope, dir, size, sort, page_digest, hash) VALUES (o, 'mine', 'first', 25, 'due', sha256('x'::bytea), sha256('forged'::bytea)) RETURNING id INTO rid;
  PERFORM pg_temp.ad69_ok(
    (SELECT hash = desk.fadm_escalation_read_hash(id, actor, at, scope, dir, size, sort, page_digest, prev_hash) FROM desk.fadm_escalation_read WHERE id = rid),
    'the chain trigger writes the hash itself, a forged hash is replaced');
  -- 5) RFC 9162: a Merkle head and an inclusion proof for one read, verified by the existing verifier
  n0 := (SELECT count(*) FROM desk.fadm_escalation_read WHERE chain_v = 1);
  PERFORM pg_temp.ad69_ok(
    desk.fadm_escalation_read_root(n0) IS NOT NULL AND desk.fadm_escalation_read_root(n0 + 1) IS NULL AND desk.fadm_escalation_read_root(0) IS NULL,
    'the Merkle head exists for the real size and not for a size that is not there');
  rt := desk.fadm_escalation_read_proof(n0 / 2 + 1, n0);
  PERFORM pg_temp.ad69_ok(
    rt ->> 'why' = 'ok' AND length(rt ->> 'root') = 64 AND jsonb_array_length(rt -> 'proof') >= 1,
    'an inclusion proof is given for a read in the middle');
  PERFORM pg_temp.ad69_ok(
    desk.bridge_inclusion_verify(decode(rt ->> 'leaf', 'hex'), (rt ->> 'index')::bigint, n0, rt -> 'proof', decode(rt ->> 'root', 'hex')),
    'the existing RFC 9162 verifier accepts the proof');
  PERFORM pg_temp.ad69_ok(
    NOT desk.bridge_inclusion_verify(sha256('another leaf'::bytea), (rt ->> 'index')::bigint, n0, rt -> 'proof', decode(rt ->> 'root', 'hex')),
    'the verifier refuses another leaf');
  PERFORM pg_temp.ad69_ok(
    desk.fadm_escalation_read_proof(0, n0) ->> 'why' = 'bad_input' AND desk.fadm_escalation_read_proof(1, n0 + 5) ->> 'why' = 'no_such_size',
    'a proof for an index or size that is not there is refused');
  -- 9) the public number is stored, unique, cannot be written, and a search by it finds the case
  PERFORM pg_temp.ad69_ok(
    (SELECT bool_and(e.public_no = 'ANEXOM-' || e.case_no) FROM desk.fadm_escalation e WHERE e.company_ref LIKE co || '%'),
    'every case stores ANEXOM- plus its engine number');
  ok := false; BEGIN UPDATE desk.fadm_escalation SET public_no = 'ANEXOM-ESC-000000-00001' WHERE company_ref LIKE co || '%'; EXCEPTION WHEN OTHERS THEN ok := true; END;
  PERFORM pg_temp.ad69_ok(ok, 'the public number cannot be written by anyone');
  r := desk.fadm_escalation_page2(o, NULL, false, 'created', false, NULL, 'first', 25, NULL, NULL, '');
  PERFORM pg_temp.ad69_ok(
    r -> 'rows' -> 0 ->> 'public_no' = 'ANEXOM-' || (r -> 'rows' -> 0 ->> 'case_no'),
    'the page door returns the public number');
  PERFORM pg_temp.ad69_ok(
    jsonb_array_length(desk.fadm_escalation_page2(o, NULL, false, 'created', false, NULL, 'first', 25, NULL, NULL, lower(r -> 'rows' -> 0 ->> 'public_no')) -> 'rows') = 1,
    'a search by the public number finds that case');
  -- 10) the detail door
  pr := desk.fadm_escalation_detail(o, r -> 'rows' -> 0 ->> 'public_no');
  PERFORM pg_temp.ad69_ok(
    pr ->> 'why' = 'ok' AND pr ->> 'case_no' = r -> 'rows' -> 0 ->> 'case_no' AND pr ? 'events' AND pr ? 'due_at' AND pr ? 'route' AND NOT (pr ? 'note') AND NOT (pr ? 'audit_ref'),
    'the detail door opens a case by its public number and never gives the note');
  PERFORM pg_temp.ad69_ok(
    desk.fadm_escalation_detail(o, r -> 'rows' -> 0 ->> 'case_no') ->> 'why' = 'ok',
    'the detail door also takes the engine number');
  PERFORM pg_temp.ad69_ok(
    desk.fadm_escalation_detail(o, 'ANEXOM-ESC-000000-00000') ->> 'why' = 'unknown_case' AND desk.fadm_escalation_detail(o, 'x; drop') ->> 'why' = 'bad_input' AND desk.fadm_escalation_detail(gen_random_uuid(), r -> 'rows' -> 0 ->> 'case_no') IS NULL,
    'an unknown number, a bad number and a stranger get nothing');
  PERFORM pg_temp.ad69_ok(
    desk.fadm_escalation_detail(o, (SELECT case_no FROM desk.fadm_escalation WHERE company_ref = 'TEST-69-' || substr(sfx, 1, 8))) ->> 'why' = 'unknown_case' AND desk.fadm_escalation_detail(chair, (SELECT case_no FROM desk.fadm_escalation WHERE company_ref = 'TEST-69-' || substr(sfx, 1, 8))) ->> 'why' = 'ok',
    'a TEST- case opens for the Chairman and not for another member');
  -- 11) Merkle heads of the read record
  rt := desk.fadm_escalation_read_head_take(chair);
  PERFORM pg_temp.ad69_ok(rt ->> 'why' = 'ok' AND length(rt ->> 'root') = 64, 'a head of the read record is taken');
  PERFORM pg_temp.ad69_ok(desk.fadm_escalation_read_head_take(chair) ->> 'why' = 'no_growth', 'the same size is never stored twice');
  PERFORM desk.fadm_escalation_detail(o, r -> 'rows' -> 0 ->> 'case_no');
  rt := desk.fadm_escalation_read_head_take(chair);
  PERFORM pg_temp.ad69_ok(rt ->> 'why' = 'ok', 'after one more read a second head is taken');
  pr := desk.fadm_escalation_read_heads_verify();
  PERFORM pg_temp.ad69_ok((pr ->> 'heads')::int >= 2 AND (pr ->> 'ok')::boolean, 'every stored head recomputes from the rows');
  ok := false; BEGIN UPDATE desk.fadm_escalation_read_head SET root = sha256('x'::bytea); EXCEPTION WHEN OTHERS THEN ok := true; END;
  PERFORM pg_temp.ad69_ok(ok, 'a stored head cannot be edited');
  BEGIN DELETE FROM desk.fadm_escalation_read_head; RAISE EXCEPTION 'no refusal'; EXCEPTION WHEN OTHERS THEN IF SQLERRM = 'no refusal' THEN RAISE EXCEPTION 'AD69 selftest: a stored head was deleted'; END IF; END;
  -- 6) the rate limit: 120 pages a minute
  INSERT INTO desk.fadm_escalation_read (actor, scope, dir, size, sort, page_digest) SELECT chair, 'mine', 'first', 25, 'due', sha256(g::text::bytea) FROM generate_series(1, 120) g;
  r := desk.fadm_escalation_page2(chair, NULL, false, 'created', false, NULL, 'first', 25, NULL, NULL, '');
  PERFORM pg_temp.ad69_ok(r ->> 'why' = 'slow_down' AND r ? 'rows' = false, 'over 120 reads a minute the door says slow_down and gives no case');
  PERFORM pg_temp.ad69_ok(
    (SELECT count(*) = 1 FROM desk.fadm_ledger WHERE kind = 'escalation.list.slow' AND actor = chair),
    'the slow-down wrote one ledger line');
  r := desk.fadm_escalation_page2(chair, NULL, false, 'created', false, NULL, 'first', 25, NULL, NULL, '');
  PERFORM pg_temp.ad69_ok(
    (SELECT count(*) = 1 FROM desk.fadm_ledger WHERE kind = 'escalation.list.slow' AND actor = chair),
    'the slow-down line is written once a minute, not for every refused call');
  PERFORM pg_temp.ad69_ok(
    desk.fadm_escalation_page2(o, NULL, false, 'created', false, NULL, 'first', 25, NULL, NULL, '') ->> 'why' = 'ok',
    'the limit is per member: another member is not slowed');
  -- 7) facets
  r := desk.fadm_escalation_facets(o, NULL, false, NULL, NULL, '');
  PERFORM pg_temp.ad69_ok(
    r ->> 'why' = 'ok' AND (r ->> 'total')::int = 60 AND NOT (r ->> 'capped')::boolean,
    'the facets count the 60 cases of the member');
  PERFORM pg_temp.ad69_ok(
    (SELECT sum(value::int) FROM jsonb_each_text(r -> 'by_urgency')) = 60 AND (SELECT sum(value::int) FROM jsonb_each_text(r -> 'by_route')) = 60 AND (SELECT sum(value::int) FROM jsonb_each_text(r -> 'by_state')) = 60,
    'every facet adds up to the total');
  PERFORM pg_temp.ad69_ok(
    (r #>> '{by_urgency,urgent}')::int = 20 AND (r #>> '{by_urgency,high}')::int = 20 AND (r #>> '{by_urgency,normal}')::int = 20,
    'the urgency facet is 20, 20, 20 for the test cases');
  PERFORM pg_temp.ad69_ok((r ->> 'late')::int = 0, 'nothing is late for cases that just arrived');
  PERFORM pg_temp.ad69_ok(
    (desk.fadm_escalation_facets(o, NULL, false, now() + interval '1 hour', NULL, '') ->> 'total')::int = 0,
    'the facets follow the date range');
  PERFORM pg_temp.ad69_ok(
    (desk.fadm_escalation_facets(o, NULL, false, NULL, NULL, lower(co || '-1')) ->> 'total')::int = 15,
    'the facets follow the search');
  PERFORM pg_temp.ad69_ok(
    desk.fadm_escalation_facets(o, NULL, true, NULL, NULL, '') ->> 'why' = 'not_allowed' AND desk.fadm_escalation_facets(gen_random_uuid(), NULL, false, NULL, NULL, '') IS NULL,
    'the facets obey the same permission rules');
  PERFORM pg_temp.ad69_ok(
    (desk.fadm_escalation_facets(chair, NULL, true, NULL, NULL, '') ->> 'total')::int >= 60,
    'the Chairman facets cover all companies');
  -- 8) the self-audit
  r := desk.fadm_escalation_page2_verify();
  PERFORM pg_temp.ad69_ok(
    (r ->> 'duplicate_ids')::int = 0 AND (r ->> 'undefined_keys')::int = 0 AND (r ->> 'read_chain_ok')::boolean AND (r ->> 'read_heads_ok')::boolean AND (r ->> 'public_no_ok')::boolean,
    'the self-audit finds no repeated id, no undefined sort key, a good read chain, good heads and good public numbers');
  RAISE EXCEPTION 'AD69 selftest passed, rolling back' USING ERRCODE = 'P0C0F';
EXCEPTION WHEN SQLSTATE 'P0C0F' THEN RAISE NOTICE 'AD69 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
