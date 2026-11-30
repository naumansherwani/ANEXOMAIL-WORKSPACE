-- AD46 (phase 1m, card Key Transparency B12, part 2, 30 Nov 2026 PKT): THE SIGNED HEAD CAN BE READ. A small FIX on top of AD45 (installed, CHECK 10 of 10 on his server, not edited): the key log stored signed heads but no door could hand the newest one to the screen and the kernel.
-- ======================================================================================================================================================================================================
-- AD46 = AD01..AD45 CARRIED FORWARD. FOUR functions and one ledger word, no table: desk.keylog_signed_head() (the newest stored head: size, base64 root, the exact C2SP body, key id, base64 Ed25519 signature, time, or {"state":"none"}), desk.keylog_heads(limit) (the recent heads, newest first, for a monitor that wants history), desk.keylog_as_of(time) (AS OF history: which key every company address had published at a past moment, rebuilt from the append-only events) and desk.keylog_head_audit() (SELF-AUDIT: key events not yet covered by a signed head, the age of the newest head, heads out of order, bad key ids; one ledger line per run with counts only).
-- WHY: Key Transparency means a monitor holds a signed head and checks it. The kernel (Rust WASM) needs exactly these bytes: the body that was signed, the key id and the signature; the Desk public key it already trusts (Rule 52).
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 SECURITY DEFINER read door with pinned search_path and statement timeout, forced RLS tables behind it (no table right for the app role), C2SP tlog-checkpoint body, closed answer words, rolled-back selftest.
-- SCHEMA-FIRST: read before writing: AD45 (desk.fadm_key_head: tree_size, root_hash, body, key_id, sig, signed_at; desk.key_head_put; desk.key_head_body; desk.key_event_add), AD05 (desk.fadm_address), AD01/AD02 (desk.fadm_audit, desk.fadm_ledger_verify).
-- ADVANCE-RESEARCH: [1m] Key Transparency B12 (docs/claude/anexomail-command-center/admin-desk/D6-B12-KEY-TRANSPARENCY-RESEARCH-LIST-30NOV.md): RFC 9162 section 4.9 and 4.10 (signed tree head = timestamp, tree size, root hash, signature); C2SP tlog-checkpoint (the signed body is origin, size, base64 root, each line ending in LF).
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/MAILBOX-ROLES-PLAN-22NOV.md (which addresses may hold a key: company mailboxes only; this file does not change that).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD46-check.sql
-- WHAT IT ADDS: ledger word key.audit; functions desk.keylog_signed_head, desk.keylog_heads, desk.keylog_as_of, desk.keylog_head_audit.
-- WHO MAY RUN IT: the Desk app role only (the Rust signed read door /desk/v1/keys/state).
-- HONEST LIMITS: the database does not check the signature (PostgreSQL has no Ed25519); the Rust verifier and the kernel do. The as-of view answers valid time (when the key event was recorded) only, not a second correction time: key events can never be corrected, only followed by a new event, so one time axis is the whole truth here. A head is only as fresh as the last `key-head` run; the audit says how many key events are still uncovered.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_key_head') IS NULL OR to_regclass('desk.fadm_key_event') IS NULL OR to_regprocedure('desk.key_head_put(bigint,text,bytea)') IS NULL THEN RAISE EXCEPTION 'AD46 needs AD45 first (desk.fadm_key_head, desk.fadm_key_event, desk.key_head_put)' USING ERRCODE = 'P0BD0'; END IF;
END $pf$;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES ('key.audit', 'info', 'B12 AD46: the key log self-audit ran; counts only (events not yet in a signed head, heads out of order), never a certificate')
ON CONFLICT (kind) DO NOTHING;

CREATE OR REPLACE FUNCTION desk.keylog_signed_head() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT COALESCE((SELECT jsonb_build_object('state', 'ok', 'tree_size', h.tree_size, 'root_b64', encode(h.root_hash, 'base64'), 'body', h.body, 'key_id', h.key_id, 'sig_b64', encode(h.sig, 'base64'), 'signed_at', h.signed_at)
    FROM desk.fadm_key_head h ORDER BY h.tree_size DESC, h.id DESC LIMIT 1), jsonb_build_object('state', 'none'))
$f$;
COMMENT ON FUNCTION desk.keylog_signed_head() IS 'AD46: the newest signed head of the key log (size, root, the exact signed body, key id, signature) or {"state":"none"}.';

CREATE OR REPLACE FUNCTION desk.keylog_heads(p_limit integer DEFAULT 10) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' AS $f$
  SELECT COALESCE(jsonb_agg(jsonb_build_object('tree_size', x.tree_size, 'root_b64', encode(x.root_hash, 'base64'), 'key_id', x.key_id, 'signed_at', x.signed_at) ORDER BY x.tree_size DESC, x.id DESC), '[]'::jsonb)
  FROM (SELECT * FROM desk.fadm_key_head ORDER BY tree_size DESC, id DESC LIMIT GREATEST(1, LEAST(COALESCE(p_limit, 10), 50))) x
$f$;
COMMENT ON FUNCTION desk.keylog_heads(integer) IS 'AD46: the newest signed heads, newest first; the limit is clamped to 1..50 (NULL means 10).';

-- AS OF history: the key of every company address at a past moment, from the append-only events (valid time = the time the event was recorded)
CREATE OR REPLACE FUNCTION desk.keylog_as_of(p_at timestamptz) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
  SELECT CASE WHEN p_at IS NULL THEN jsonb_build_object('state', 'bad_time') ELSE jsonb_build_object('state', 'ok', 'as_of', p_at, 'keys', COALESCE((
    SELECT jsonb_agg(jsonb_build_object('local_part', e.local_part, 'algo', e.algo, 'fingerprint', e.fingerprint, 'wkd_hash', e.wkd_hash, 'since', e.at) ORDER BY e.local_part)
    FROM desk.fadm_key_event e
    WHERE e.at <= p_at AND e.kind IN ('publish', 'rotate')
      AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq AND r.at <= p_at)
      AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event n WHERE n.local_part = e.local_part AND n.kind IN ('publish', 'rotate') AND n.seq > e.seq AND n.at <= p_at)), '[]'::jsonb)) END
$f$;
COMMENT ON FUNCTION desk.keylog_as_of(timestamptz) IS 'AD46: AS OF view of the key directory: which key each company address had published at that moment ({"state":"bad_time"} for NULL).';

-- SELF-AUDIT from the real rows; one ledger line per run (counts only)
CREATE OR REPLACE FUNCTION desk.keylog_head_audit() RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
DECLARE ev bigint; hs bigint; newest bigint; age bigint; bad_kid int; disorder int; r jsonb;
BEGIN
  SELECT count(*) INTO ev FROM desk.fadm_key_event;
  SELECT count(*), COALESCE(max(tree_size), 0), COALESCE(extract(epoch FROM clock_timestamp() - max(signed_at))::bigint, -1) INTO hs, newest, age FROM desk.fadm_key_head;
  SELECT count(*) INTO bad_kid FROM desk.fadm_key_head WHERE key_id !~ '^[0-9a-f]{16}$' OR octet_length(sig) <> 64;
  SELECT count(*) INTO disorder FROM (SELECT tree_size, lag(tree_size) OVER (ORDER BY id) AS prev FROM desk.fadm_key_head) q WHERE prev IS NOT NULL AND tree_size < prev;
  r := jsonb_build_object('events', ev, 'heads', hs, 'newest_head_size', newest, 'events_not_in_a_signed_head', GREATEST(ev - newest, 0), 'newest_head_age_seconds', age, 'heads_with_bad_key_or_signature', bad_kid, 'heads_out_of_order', disorder);
  PERFORM desk.fadm_audit(NULL, 'key.audit', jsonb_build_object('events', ev, 'uncovered', GREATEST(ev - newest, 0), 'heads', hs, 'bad', bad_kid + disorder));
  RETURN r;
END $f$;
COMMENT ON FUNCTION desk.keylog_head_audit() IS 'AD46: how many key events are not yet in a signed head, the age of the newest head, heads out of order or with a bad key id or signature; writes one ledger line (counts only).';

REVOKE ALL ON FUNCTION desk.keylog_signed_head() FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.keylog_heads(integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.keylog_as_of(timestamptz) FROM PUBLIC;
REVOKE ALL ON FUNCTION desk.keylog_head_audit() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  GRANT EXECUTE ON FUNCTION desk.keylog_signed_head() TO desk_app; GRANT EXECUTE ON FUNCTION desk.keylog_heads(integer) TO desk_app; GRANT EXECUTE ON FUNCTION desk.keylog_as_of(timestamptz) TO desk_app; GRANT EXECUTE ON FUNCTION desk.keylog_head_audit() TO desk_app;
END IF; END $g$;

-- SELFTEST (rolled back)
CREATE FUNCTION pg_temp.ad46_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD46 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE loc text; j jsonb; ok boolean; hd jsonb; t0 timestamptz := clock_timestamp(); t1 timestamptz; t2 timestamptz; n0 bigint; a jsonb; lines0 bigint; fp1 text := repeat('1', 40); fp2 text := repeat('2', 40);
BEGIN
  SELECT local_part INTO loc FROM desk.fadm_address WHERE kind = 'mailbox' AND visibility <> 'private' ORDER BY local_part DESC LIMIT 1;
  PERFORM pg_temp.ad46_ok(loc IS NOT NULL, 'one company mailbox is needed');
  PERFORM pg_temp.ad46_ok(desk.keylog_as_of(NULL) ->> 'state' = 'bad_time' AND desk.keylog_as_of(t0) ->> 'state' = 'ok', 'as-of answers closed states');
  PERFORM pg_temp.ad46_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(desk.keylog_as_of(t0) -> 'keys') k WHERE k ->> 'local_part' = loc), 'the test address has no key before the test');
  PERFORM pg_temp.ad46_ok(desk.keylog_heads(NULL) IS NOT NULL AND jsonb_typeof(desk.keylog_heads(0)) = 'array' AND jsonb_array_length(desk.keylog_heads(1000)) <= 50, 'the heads list is an array clamped to 50');
  SELECT count(*) INTO n0 FROM desk.fadm_key_event;
  PERFORM pg_temp.ad46_ok(desk.key_event_add(loc, 'publish', 'v6_pqc', fp1, decode(repeat('ab', 100), 'hex')) = 'ok', 'publish for the selftest');
  t1 := clock_timestamp();
  PERFORM pg_temp.ad46_ok(desk.key_event_add(loc, 'rotate', 'v6_classic', fp2, decode(repeat('cd', 100), 'hex')) = 'ok', 'rotate for the selftest');
  t2 := clock_timestamp();
  PERFORM pg_temp.ad46_ok((SELECT k ->> 'fingerprint' FROM jsonb_array_elements(desk.keylog_as_of(t1) -> 'keys') k WHERE k ->> 'local_part' = loc) = fp1, 'as of before the rotate the first key was the one');
  PERFORM pg_temp.ad46_ok((SELECT k ->> 'fingerprint' FROM jsonb_array_elements(desk.keylog_as_of(t2) -> 'keys') k WHERE k ->> 'local_part' = loc) = fp2, 'as of after the rotate the second key is the one');
  PERFORM pg_temp.ad46_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(desk.keylog_as_of(t0) -> 'keys') k WHERE k ->> 'local_part' = loc), 'as of before the first publish there is no key');
  PERFORM pg_temp.ad46_ok(desk.key_event_add(loc, 'revoke', 'v6_classic', fp2, decode(repeat('cd', 100), 'hex')) = 'ok', 'revoke for the selftest');
  PERFORM pg_temp.ad46_ok(NOT EXISTS (SELECT 1 FROM jsonb_array_elements(desk.keylog_as_of(clock_timestamp()) -> 'keys') k WHERE k ->> 'local_part' = loc), 'as of now the revoked key is gone');
  a := desk.keylog_head_audit();
  PERFORM pg_temp.ad46_ok((a ->> 'events_not_in_a_signed_head')::bigint >= 3 AND (a ->> 'heads_out_of_order')::int = 0 AND (a ->> 'heads_with_bad_key_or_signature')::int = 0, 'the audit counts the events no head covers yet: ' || a::text);
  hd := desk.keylog_head();
  PERFORM pg_temp.ad46_ok(desk.key_head_put((hd ->> 'tree_size')::bigint, repeat('c', 16), decode(repeat('55', 64), 'hex')) IN ('recorded', 'already'), 'a head is stored');
  j := desk.keylog_signed_head();
  PERFORM pg_temp.ad46_ok(j ->> 'state' = 'ok' AND (j ->> 'tree_size')::bigint = (hd ->> 'tree_size')::bigint AND length(decode(j ->> 'sig_b64', 'base64')) = 64 AND j ->> 'key_id' = repeat('c', 16), 'the newest head has size, key id and a 64-byte signature');
  PERFORM pg_temp.ad46_ok(j ->> 'body' = desk.key_origin() || E'\n' || (j ->> 'tree_size') || E'\n' || (j ->> 'root_b64') || E'\n', 'the body is the derived C2SP body');
  PERFORM pg_temp.ad46_ok((desk.keylog_heads(5) -> 0 ->> 'tree_size')::bigint = (hd ->> 'tree_size')::bigint, 'the heads list starts with the newest');
  a := desk.keylog_head_audit();
  PERFORM pg_temp.ad46_ok((a ->> 'events_not_in_a_signed_head')::bigint = 0 AND (a ->> 'newest_head_age_seconds')::bigint >= 0, 'after the head nothing is uncovered: ' || a::text);
  SELECT count(*) INTO lines0 FROM desk.fadm_ledger WHERE kind = 'key.audit';
  PERFORM desk.keylog_head_audit();
  PERFORM pg_temp.ad46_ok((SELECT count(*) FROM desk.fadm_ledger WHERE kind = 'key.audit') = lines0 + 1, 'every audit run writes exactly one ledger line');
  PERFORM pg_temp.ad46_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'key.audit' AND detail::text LIKE '%' || fp1 || '%'), 'the ledger line holds counts only, no fingerprint');
  ok := false; BEGIN UPDATE desk.fadm_key_head SET sig = decode(repeat('66', 64), 'hex'); EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
  PERFORM pg_temp.ad46_ok(ok, 'heads stay append-only');
  PERFORM pg_temp.ad46_ok((SELECT count(*) FROM pg_proc WHERE oid IN ('desk.keylog_signed_head()'::regprocedure, 'desk.keylog_heads(integer)'::regprocedure, 'desk.keylog_as_of(timestamptz)'::regprocedure, 'desk.keylog_head_audit()'::regprocedure) AND prosecdef AND proconfig::text LIKE '%search_path%') = 4, 'all four doors are SECURITY DEFINER with a pinned search_path');
  PERFORM pg_temp.ad46_ok(NOT has_function_privilege('public', 'desk.keylog_signed_head()', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.keylog_heads(integer)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.keylog_as_of(timestamptz)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.keylog_head_audit()', 'EXECUTE'), 'PUBLIC runs none of them');
  PERFORM pg_temp.ad46_ok(NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR (has_function_privilege('desk_app', 'desk.keylog_head_audit()', 'EXECUTE') AND has_function_privilege('desk_app', 'desk.keylog_as_of(timestamptz)', 'EXECUTE') AND NOT has_table_privilege('desk_app', 'desk.fadm_key_head', 'SELECT') AND NOT has_table_privilege('desk_app', 'desk.fadm_key_event', 'SELECT')), 'the app role runs the doors and has no table right');
  PERFORM pg_temp.ad46_ok(desk.fadm_ledger_verify(), 'the ledger chain verifies');
  RAISE EXCEPTION 'AD46 selftest passed, rolling back' USING ERRCODE = 'P0BD6';
EXCEPTION WHEN SQLSTATE 'P0BD6' THEN RAISE NOTICE 'AD46 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;
