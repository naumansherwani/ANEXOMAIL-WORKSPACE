
-- E211 (phase BL-29CC1-F2, SIDE: FOUNDER, his order 1 Dec 2026 23:15 "SHURU KERO SQL KI TECHNOLOGY BHI WEBSEARCH BHI ... RULE 52 AUR WEB SEARCH HYBRID"): the SQL half of the founder reader. It records the copy of every signed bridge head OUTSIDE the database and proves that history only grew (RFC 9162 consistency). NEW file on top of E210; nothing older is touched. FOUNDER tables and doors only (fbridge_*), no Desk table, no Desk key.
-- =====================================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E210 (public.fbridge_crossing with its hash chain per stream, public.fbridge_head + public.fbridge_head_attest, fbridge_mth / fbridge_path / fbridge_inclusion_verify, fbridge_append_only guard, fbridge_key, the doors fbridge_head_take and fbridge_head_attest and fbridge_head_audit), E102 (public.founder_audit_append, the one writer of the founder audit line), E203 (public.fvault_is_founder, forced RLS, SECURITY DEFINER with a pinned search_path, service_role doors only) and CHECK_E210 (the shape of the CHECK file and the selftest-as-last-row).
-- ADVANCE-RESEARCH: [BL-29CC1-F2] docs/claude/F2-BL-29CC1-FEATURE-CHECKLIST-01DEC.md (lines F2-11 to F2-15) + docs/claude/BLUEPRINT-ABC-01NOV.md (BL-29CC1-F2 WEB SEARCH RESULT, 1 Dec 2026). RULE 52 HYBRID: a head can be copied ONLY after it carries its hybrid attestation (Ed25519 AND ML-DSA-65 digests, E210 refuses one without both), so no unsigned or half-signed head ever leaves the database.
-- WEB SEARCH 1 Dec 2026 (told to the gate): (a) C2SP tlog-cosignature: a cosigner's tree sizes for one log must never decrease, a witness verifies a CONSISTENCY proof against the last head it saw, the signed message is a label line + time + origin + size + root; (b) RFC 9162 section 2.1.4.1 SUBPROOF and 2.1.4.2 (the verifier of a consistency proof): written here exactly as fbridge_subproof / fbridge_consistency_proof / fbridge_consistency_verify; (c) no third-party witness (vendor ban): the witness is the copy file on his own Storage Box, recorded here by SHA-256 of its line.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E211.sql
-- WHAT IT ADDS: public.fbridge_head_copy (append-only, forced RLS, one copy per head and kind, foreign key to the head), fbridge_subproof + fbridge_consistency_proof + fbridge_consistency_verify (RFC 9162 2.1.4), doors fbridge_head_list, fbridge_head_copy_note, fbridge_head_copy_gap, fbridge_head_copy_audit, selftest fbridge_copy_selftest() (proves every pair of tree sizes).
-- WHAT IT NEVER DOES: it never stores a signature, a key, a count, a name or the text of a head: only the SHA-256 of the copy line, ids, words and times. It never writes the file itself: the Rust reader (F2) does, then calls fbridge_head_copy_note.
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the doors only; PUBLIC, anon and authenticated have nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: SQL cannot see the file: it holds the digest the Rust reader reports; the Rust copy verifier (F2) re-reads the file and compares. A hostile root user on the same server could rewrite both, which is why the copy lives on the Storage Box mount and the Desk keeps its own chain (AD54).
-- =====================================================================================================================================================================================================

-- 1) THE COPY RECORD (append-only; one copy per head and kind; only a head that is already attested can be copied) ----------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_head_copy (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  head_id     bigint NOT NULL REFERENCES public.fbridge_head (id),
  kind        text NOT NULL CHECK (kind IN ('file')),                           -- 'file' = the append-only copy file on the Storage Box mount
  line_sha256 bytea NOT NULL CHECK (octet_length(line_sha256) = 32),            -- SHA-256 of the exact copy line (label, origin, size, root and both signatures)
  at          timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (head_id, kind)
);
ALTER TABLE public.fbridge_head_copy ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fbridge_head_copy FORCE ROW LEVEL SECURITY;
DROP TRIGGER IF EXISTS fbridge_head_copy_ro ON public.fbridge_head_copy;
CREATE TRIGGER fbridge_head_copy_ro BEFORE UPDATE OR DELETE ON public.fbridge_head_copy FOR EACH ROW EXECUTE FUNCTION public.fbridge_append_only();
DROP TRIGGER IF EXISTS fbridge_head_copy_tr ON public.fbridge_head_copy;
CREATE TRIGGER fbridge_head_copy_tr BEFORE TRUNCATE ON public.fbridge_head_copy FOR EACH STATEMENT EXECUTE FUNCTION public.fbridge_append_only();

-- 2) RFC 9162 SECTION 2.1.4: CONSISTENCY PROOF (the older tree is a prefix of the newer one) -----------------------------------------------------------------------------------------------------------
-- SUBPROOF(m, D[n], b) of 2.1.4.1, leaves are the chain row hashes, the tree is the one of E210 (fbridge_mth)
CREATE OR REPLACE FUNCTION public.fbridge_subproof(p_m integer, p_leaves bytea[], p_b boolean) RETURNS bytea[] LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog, public AS $f$
DECLARE n integer := coalesce(array_length(p_leaves, 1), 0); k integer := 1;
BEGIN
  IF p_m = n THEN IF p_b THEN RETURN ARRAY[]::bytea[]; ELSE RETURN ARRAY[public.fbridge_mth(p_leaves)]; END IF; END IF;
  WHILE k * 2 < n LOOP k := k * 2; END LOOP;
  IF p_m <= k THEN RETURN public.fbridge_subproof(p_m, p_leaves[1:k], p_b) || ARRAY[public.fbridge_mth(p_leaves[k + 1:n])];
  ELSE RETURN public.fbridge_subproof(p_m - k, p_leaves[k + 1:n], false) || ARRAY[public.fbridge_mth(p_leaves[1:k])]; END IF;
END $f$;

-- the proof door: hex hashes, bottom to top, plus both roots so a verifier needs nothing else
CREATE OR REPLACE FUNCTION public.fbridge_consistency_proof(p_stream text, p_first bigint, p_second bigint) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '30s' AS $f$
DECLARE leaves bytea[]; path bytea[]; h bytea; out jsonb := '[]'::jsonb;
BEGIN
  IF p_stream IS NULL OR p_stream NOT IN ('glance', 'escalate') OR p_first IS NULL OR p_second IS NULL OR p_first < 1 OR p_first > p_second OR p_second > 50000 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  SELECT array_agg(row_hash ORDER BY seq) INTO leaves FROM public.fbridge_crossing WHERE stream = p_stream AND seq <= p_second;
  IF coalesce(array_length(leaves, 1), 0) <> p_second THEN RETURN jsonb_build_object('why', 'no_such_tree'); END IF;
  path := public.fbridge_subproof(p_first::integer, leaves, true);
  FOREACH h IN ARRAY path LOOP out := out || to_jsonb(encode(h, 'hex')); END LOOP;
  RETURN jsonb_build_object('why', 'ok', 'first', p_first, 'second', p_second, 'first_root', encode(public.fbridge_mth(leaves[1:p_first::integer]), 'hex'), 'second_root', encode(public.fbridge_mth(leaves), 'hex'), 'proof', out);
END $f$;

-- the verifier of 2.1.4.2, step for step (pure: it needs no table)
CREATE OR REPLACE FUNCTION public.fbridge_consistency_verify(p_first bigint, p_second bigint, p_proof jsonb, p_first_hash bytea, p_second_hash bytea) RETURNS boolean LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog, public AS $f$
DECLARE fnn bigint; snn bigint; fr bytea; sr bytea; e jsonb; c bytea; path bytea[] := ARRAY[]::bytea[]; i integer;
BEGIN
  IF p_first IS NULL OR p_second IS NULL OR p_first < 1 OR p_first > p_second OR p_first_hash IS NULL OR p_second_hash IS NULL OR octet_length(p_first_hash) <> 32 OR octet_length(p_second_hash) <> 32 OR p_proof IS NULL OR jsonb_typeof(p_proof) <> 'array' THEN RETURN false; END IF;
  IF p_first = p_second THEN RETURN jsonb_array_length(p_proof) = 0 AND p_first_hash = p_second_hash; END IF;
  FOR e IN SELECT value FROM jsonb_array_elements(p_proof) LOOP
    IF jsonb_typeof(e) <> 'string' THEN RETURN false; END IF;
    BEGIN c := decode(e #>> '{}', 'hex'); EXCEPTION WHEN OTHERS THEN RETURN false; END;
    IF c IS NULL OR octet_length(c) <> 32 THEN RETURN false; END IF;
    path := path || c;
  END LOOP;
  IF (p_first & (p_first - 1)) = 0 THEN path := ARRAY[p_first_hash] || path; END IF;                  -- step 1: the first tree is a complete subtree
  IF coalesce(array_length(path, 1), 0) = 0 THEN RETURN false; END IF;
  fnn := p_first - 1; snn := p_second - 1;                                                             -- step 2
  WHILE (fnn & 1) = 1 LOOP fnn := fnn >> 1; snn := snn >> 1; END LOOP;                                 -- step 3
  fr := path[1]; sr := path[1];                                                                        -- step 4
  FOR i IN 2..array_length(path, 1) LOOP                                                               -- step 5
    c := path[i];
    IF snn = 0 THEN RETURN false; END IF;
    IF (fnn & 1) = 1 OR fnn = snn THEN
      fr := sha256('\x01'::bytea || c || fr); sr := sha256('\x01'::bytea || c || sr);
      IF (fnn & 1) = 0 THEN WHILE (fnn & 1) = 0 AND fnn <> 0 LOOP fnn := fnn >> 1; snn := snn >> 1; END LOOP; END IF;
    ELSE
      sr := sha256('\x01'::bytea || sr || c);
    END IF;
    fnn := fnn >> 1; snn := snn >> 1;
  END LOOP;
  RETURN fr = p_first_hash AND sr = p_second_hash AND snn = 0;                                         -- step 6
END $f$;

-- 3) DOORS (founder only: public.fvault_is_founder) ----------------------------------------------------------------------------------------------------------------------------------------------------------
-- the work list of the Rust reader: heads newest first, with the two facts it needs (attested? copied?). Hex hashes and ids only.
CREATE OR REPLACE FUNCTION public.fbridge_head_list(p_uid uuid, p_limit integer) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_limit IS NULL OR p_limit < 1 OR p_limit > 50 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  RETURN jsonb_build_object('why', 'ok', 'heads', coalesce((SELECT jsonb_agg(x ORDER BY (x ->> 'id')::bigint DESC) FROM (
    SELECT jsonb_build_object('id', h.id, 'stream', h.stream, 'size', h.seq, 'head_hash', encode(h.head_hash, 'hex'), 'root', encode(h.merkle_root, 'hex'), 'at', floor(extract(epoch FROM h.at))::bigint,
      'attested', EXISTS (SELECT 1 FROM public.fbridge_head_attest a WHERE a.head_id = h.id), 'copied', EXISTS (SELECT 1 FROM public.fbridge_head_copy c WHERE c.head_id = h.id AND c.kind = 'file')) AS x
    FROM public.fbridge_head h ORDER BY h.id DESC LIMIT p_limit) q), '[]'::jsonb));
END $f$;

-- the reader wrote the copy line: record its SHA-256. Refused: not the founder, bad input, no such head, a head that carries NO hybrid attestation yet, a second copy of the same kind.
CREATE OR REPLACE FUNCTION public.fbridge_head_copy_note(p_uid uuid, p_head_id bigint, p_kind text, p_line_sha256 bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_head_id IS NULL OR p_kind IS NULL OR p_kind <> 'file' OR p_line_sha256 IS NULL OR octet_length(p_line_sha256) <> 32 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('fbridge_head_copy', p_head_id));
  IF NOT EXISTS (SELECT 1 FROM public.fbridge_head WHERE id = p_head_id) THEN RETURN jsonb_build_object('why', 'no_head'); END IF;
  IF NOT EXISTS (SELECT 1 FROM public.fbridge_head_attest WHERE head_id = p_head_id) THEN RETURN jsonb_build_object('why', 'not_attested'); END IF;
  IF EXISTS (SELECT 1 FROM public.fbridge_head_copy WHERE head_id = p_head_id AND kind = p_kind) THEN RETURN jsonb_build_object('why', 'exists'); END IF;
  INSERT INTO public.fbridge_head_copy (head_id, kind, line_sha256) VALUES (p_head_id, p_kind, p_line_sha256);
  PERFORM public.founder_audit_append(p_uid, 'bridge.copy', 'bridge', 'bridge head copied outside the database, digest only', jsonb_build_object('head_id', p_head_id, 'kind', p_kind));
  RETURN jsonb_build_object('why', 'ok');
END $f$;

-- the gap door: heads older than p_age_s seconds that are not attested, or attested but not copied. Counts and ages only; zero is real data.
CREATE OR REPLACE FUNCTION public.fbridge_head_copy_gap(p_uid uuid, p_age_s integer) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_age_s IS NULL OR p_age_s < 0 OR p_age_s > 86400 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  RETURN jsonb_build_object('why', 'ok',
    'heads', (SELECT count(*) FROM public.fbridge_head),
    'copied', (SELECT count(*) FROM public.fbridge_head_copy WHERE kind = 'file'),
    'unattested_old', (SELECT count(*) FROM public.fbridge_head h WHERE h.at <= clock_timestamp() - make_interval(secs => p_age_s) AND NOT EXISTS (SELECT 1 FROM public.fbridge_head_attest a WHERE a.head_id = h.id)),
    'uncopied_old', (SELECT count(*) FROM public.fbridge_head h WHERE h.at <= clock_timestamp() - make_interval(secs => p_age_s) AND EXISTS (SELECT 1 FROM public.fbridge_head_attest a WHERE a.head_id = h.id) AND NOT EXISTS (SELECT 1 FROM public.fbridge_head_copy c WHERE c.head_id = h.id AND c.kind = 'file')),
    'oldest_open_s', (SELECT round(extract(epoch FROM clock_timestamp() - min(h.at)))::int FROM public.fbridge_head h WHERE NOT EXISTS (SELECT 1 FROM public.fbridge_head_copy c WHERE c.head_id = h.id AND c.kind = 'file')));
END $f$;

-- the audit: for one stream, every pair of CONSECUTIVE copied heads must be consistent (the older tree is a prefix of the newer), and every copied head must still equal what the rows say today
CREATE OR REPLACE FUNCTION public.fbridge_head_copy_audit(p_uid uuid, p_stream text) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '60s' AS $f$
DECLARE h record; pseq bigint; proot bytea; n integer := 0; pairs integer := 0; bad bigint; pr jsonb;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_stream IS NULL OR p_stream NOT IN ('glance', 'escalate') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  FOR h IN SELECT hd.* FROM public.fbridge_head hd WHERE hd.stream = p_stream AND EXISTS (SELECT 1 FROM public.fbridge_head_copy c WHERE c.head_id = hd.id AND c.kind = 'file') ORDER BY hd.seq LOOP
    n := n + 1;
    IF h.head_hash IS DISTINCT FROM (SELECT row_hash FROM public.fbridge_crossing WHERE stream = p_stream AND seq = h.seq) OR h.merkle_root IS DISTINCT FROM public.fbridge_merkle_root(p_stream, h.seq) THEN bad := h.seq; EXIT; END IF;
    IF pseq IS NOT NULL THEN
      pairs := pairs + 1;
      pr := public.fbridge_consistency_proof(p_stream, pseq, h.seq);
      IF pr ->> 'why' <> 'ok' OR NOT public.fbridge_consistency_verify(pseq, h.seq, pr -> 'proof', proot, h.merkle_root) THEN bad := h.seq; EXIT; END IF;
    END IF;
    pseq := h.seq; proot := h.merkle_root;
  END LOOP;
  RETURN jsonb_build_object('why', 'ok', 'stream', p_stream, 'copied_heads', n, 'pairs_checked', pairs, 'ok', bad IS NULL, 'first_bad_seq', bad);
END $f$;

-- 4) RIGHTS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
REVOKE ALL ON TABLE public.fbridge_head_copy FROM PUBLIC, anon, authenticated, service_role;
DO $g$ DECLARE f text; BEGIN
  FOREACH f IN ARRAY ARRAY['public.fbridge_subproof(integer,bytea[],boolean)', 'public.fbridge_consistency_proof(text,bigint,bigint)', 'public.fbridge_consistency_verify(bigint,bigint,jsonb,bytea,bytea)', 'public.fbridge_head_list(uuid,integer)',
    'public.fbridge_head_copy_note(uuid,bigint,text,bytea)', 'public.fbridge_head_copy_gap(uuid,integer)', 'public.fbridge_head_copy_audit(uuid,text)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
  END LOOP;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    GRANT EXECUTE ON FUNCTION public.fbridge_consistency_proof(text,bigint,bigint), public.fbridge_consistency_verify(bigint,bigint,jsonb,bytea,bytea), public.fbridge_head_list(uuid,integer), public.fbridge_head_copy_note(uuid,bigint,text,bytea),
      public.fbridge_head_copy_gap(uuid,integer), public.fbridge_head_copy_audit(uuid,text) TO service_role;
  END IF;
END $g$;

-- 5) SELFTEST: rolls back through an exception, leaves no row behind -------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_copy_selftest() RETURNS text LANGUAGE plpgsql SET search_path = pg_catalog, public AS $t$
DECLARE fu uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); k text := 'zz-copy-key';
  fe bytea := sha256(convert_to('ce-' || sfx, 'UTF8')); fq bytea := sha256(convert_to('cq-' || sfx, 'UTF8')); sb bytea := sha256(convert_to('sb-' || sfx, 'UTF8')); sd bytea := sha256(convert_to('sd-' || sfx, 'UTF8'));
  r jsonb; i integer; a integer; b integer; sizes bigint[] := ARRAY[]::bigint[]; roots bytea[] := ARRAY[]::bytea[]; hids bigint[] := ARRAY[]::bigint[]; pr jsonb; ok boolean; base bigint; pj jsonb; ln bytea := sha256(convert_to('line-' || sfx, 'UTF8'));
  g jsonb; au jsonb; lst jsonb;
BEGIN
  BEGIN
    SELECT user_id INTO fu FROM public.founder_accounts ORDER BY user_id LIMIT 1;
    IF fu IS NULL THEN RAISE EXCEPTION 'E211 selftest: needs a founder account (E102)'; END IF;
    IF public.fbridge_key_register(fu, k, fe, fq) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E211 selftest: the founder registers a hybrid key'; END IF;
    SELECT coalesce(max(seq), 0) INTO base FROM public.fbridge_crossing WHERE stream = 'glance';
    -- build 12 growing trees of the glance stream: one intent row, one head each time
    FOR i IN 1..12 LOOP
      r := public.fbridge_intent(fu, 'glance', sha256(convert_to('n' || i || sfx, 'UTF8')), k, clock_timestamp(), sb, sd);
      IF r ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E211 selftest: an intent must be written (round %)', i; END IF;
      PERFORM public.fbridge_head_take();
    END LOOP;
    SELECT array_agg(h.seq ORDER BY h.seq), array_agg(h.merkle_root ORDER BY h.seq), array_agg(h.id ORDER BY h.seq) INTO sizes, roots, hids FROM public.fbridge_head h WHERE h.stream = 'glance' AND h.seq > base;
    IF coalesce(array_length(sizes, 1), 0) <> 12 THEN RAISE EXCEPTION 'E211 selftest: twelve heads were taken'; END IF;
    -- RFC 9162 2.1.4: every pair of sizes proves and verifies; a changed hash, size or proof is refused
    FOR a IN 1..12 LOOP FOR b IN a..12 LOOP
      pr := public.fbridge_consistency_proof('glance', sizes[a], sizes[b]);
      IF pr ->> 'why' <> 'ok' OR NOT public.fbridge_consistency_verify(sizes[a], sizes[b], pr -> 'proof', roots[a], roots[b]) THEN RAISE EXCEPTION 'E211 selftest: consistency of % and % must verify', sizes[a], sizes[b]; END IF;
      IF a < b THEN
        IF public.fbridge_consistency_verify(sizes[a], sizes[b], pr -> 'proof', sha256('x'::bytea), roots[b]) OR public.fbridge_consistency_verify(sizes[a], sizes[b], pr -> 'proof', roots[a], sha256('x'::bytea)) THEN RAISE EXCEPTION 'E211 selftest: a wrong root must be refused'; END IF;
        IF public.fbridge_consistency_verify(sizes[a], sizes[b], pr -> 'proof' || to_jsonb(encode(sha256('extra'::bytea), 'hex')), roots[a], roots[b]) THEN RAISE EXCEPTION 'E211 selftest: an extended proof must be refused'; END IF;
        IF jsonb_array_length(pr -> 'proof') > 0 AND public.fbridge_consistency_verify(sizes[a], sizes[b], (pr -> 'proof') - (jsonb_array_length(pr -> 'proof') - 1), roots[a], roots[b]) THEN RAISE EXCEPTION 'E211 selftest: a cut proof must be refused'; END IF;
        IF jsonb_array_length(pr -> 'proof') > 0 AND public.fbridge_consistency_verify(sizes[a], sizes[b], jsonb_set(pr -> 'proof', '{0}', to_jsonb(encode(sha256('bent'::bytea), 'hex'))), roots[a], roots[b]) THEN RAISE EXCEPTION 'E211 selftest: a bent proof must be refused'; END IF;
        IF public.fbridge_consistency_verify(sizes[a], sizes[b] + 4096, pr -> 'proof', roots[a], roots[b]) THEN RAISE EXCEPTION 'E211 selftest: a second size beyond the proof must be refused'; END IF;
      END IF;
    END LOOP; END LOOP;
    IF public.fbridge_consistency_verify(sizes[5], sizes[3], '[]'::jsonb, roots[5], roots[3]) THEN RAISE EXCEPTION 'E211 selftest: first larger than second must be refused'; END IF;
    IF public.fbridge_consistency_proof('glance', sizes[3], sizes[2]) ->> 'why' <> 'bad_input' OR public.fbridge_consistency_proof('nope', 1, 2) ->> 'why' <> 'bad_input' OR public.fbridge_consistency_proof('glance', 1, sizes[12] + 100) ->> 'why' <> 'no_such_tree' THEN RAISE EXCEPTION 'E211 selftest: the proof door refuses bad numbers'; END IF;
    -- the copy record: refusals first
    IF public.fbridge_head_copy_note(gen_random_uuid(), hids[1], 'file', ln) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E211 selftest: a non-founder must not record a copy'; END IF;
    IF public.fbridge_head_copy_note(fu, hids[1], 'file', decode('00', 'hex')) ->> 'why' <> 'bad_input' OR public.fbridge_head_copy_note(fu, hids[1], 'cloud', ln) ->> 'why' <> 'bad_input' OR public.fbridge_head_copy_note(fu, NULL, 'file', ln) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E211 selftest: bad input must be refused'; END IF;
    IF public.fbridge_head_copy_note(fu, -5, 'file', ln) ->> 'why' <> 'no_head' THEN RAISE EXCEPTION 'E211 selftest: a missing head must be refused'; END IF;
    IF public.fbridge_head_copy_note(fu, hids[1], 'file', ln) ->> 'why' <> 'not_attested' THEN RAISE EXCEPTION 'E211 selftest: a head without the hybrid attestation must not be copied'; END IF;
    g := public.fbridge_head_copy_gap(fu, 0);
    IF g ->> 'why' <> 'ok' OR (g ->> 'unattested_old')::int < 12 THEN RAISE EXCEPTION 'E211 selftest: the gap door sees the unattested heads'; END IF;
    IF public.fbridge_head_copy_gap(fu, -1) ->> 'why' <> 'bad_input' OR public.fbridge_head_copy_gap(gen_random_uuid(), 0) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E211 selftest: the gap door refuses bad input and non-founders'; END IF;
    FOR i IN 1..12 LOOP
      IF public.fbridge_head_attest(fu, hids[i], k, sha256(convert_to('ed' || i || sfx, 'UTF8')), sha256(convert_to('pq' || i || sfx, 'UTF8'))) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E211 selftest: the head is attested (E210)'; END IF;
    END LOOP;
    -- copy heads 2, 5, 9 and 12 (not consecutive on purpose)
    FOREACH a IN ARRAY ARRAY[2, 5, 9, 12] LOOP
      IF public.fbridge_head_copy_note(fu, hids[a], 'file', sha256(convert_to('line' || a || sfx, 'UTF8'))) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E211 selftest: an attested head is copied'; END IF;
    END LOOP;
    IF public.fbridge_head_copy_note(fu, hids[5], 'file', ln) ->> 'why' <> 'exists' THEN RAISE EXCEPTION 'E211 selftest: one copy per head and kind'; END IF;
    g := public.fbridge_head_copy_gap(fu, 0);
    IF (g ->> 'unattested_old')::int <> (SELECT count(*) FROM public.fbridge_head h WHERE NOT EXISTS (SELECT 1 FROM public.fbridge_head_attest a WHERE a.head_id = h.id)) OR (g ->> 'uncopied_old')::int < 8 THEN RAISE EXCEPTION 'E211 selftest: the gap door counts the uncopied heads'; END IF;
    lst := public.fbridge_head_list(fu, 50);
    IF lst ->> 'why' <> 'ok' OR NOT EXISTS (SELECT 1 FROM jsonb_array_elements(lst -> 'heads') x WHERE (x ->> 'id')::bigint = hids[5] AND (x ->> 'copied')::boolean AND (x ->> 'attested')::boolean) OR NOT EXISTS (SELECT 1 FROM jsonb_array_elements(lst -> 'heads') x WHERE (x ->> 'id')::bigint = hids[6] AND NOT (x ->> 'copied')::boolean AND (x ->> 'attested')::boolean) THEN RAISE EXCEPTION 'E211 selftest: the list door shows attested and copied'; END IF;
    IF public.fbridge_head_list(fu, 0) ->> 'why' <> 'bad_input' OR public.fbridge_head_list(gen_random_uuid(), 5) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E211 selftest: the list door refuses bad input and non-founders'; END IF;
    au := public.fbridge_head_copy_audit(fu, 'glance');
    IF au ->> 'why' <> 'ok' OR NOT (au ->> 'ok')::boolean OR (au ->> 'pairs_checked')::int < 3 THEN RAISE EXCEPTION 'E211 selftest: the audit proves consistency between copied heads'; END IF;
    IF public.fbridge_head_copy_audit(fu, 'nope') ->> 'why' <> 'bad_input' OR public.fbridge_head_copy_audit(gen_random_uuid(), 'glance') ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E211 selftest: the audit refuses bad input and non-founders'; END IF;
    -- append-only: the copy record can be neither changed nor deleted nor truncated
    ok := false; BEGIN UPDATE public.fbridge_head_copy SET line_sha256 = ln; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E211 selftest: a copy row must not change'; END IF;
    ok := false; BEGIN DELETE FROM public.fbridge_head_copy; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E211 selftest: a copy row must not be deleted'; END IF;
    RAISE EXCEPTION 'E211 SELFTEST PASSED' USING ERRCODE = 'P0BF3';
  EXCEPTION WHEN SQLSTATE 'P0BF3' THEN RETURN 'E211 selftest ALL RULES PASSED';
  END;
END $t$;
REVOKE ALL ON FUNCTION public.fbridge_copy_selftest() FROM PUBLIC, anon, authenticated, service_role;
SELECT public.fbridge_copy_selftest();
