
-- E216 (phase BL-29CC1-F4 part F4-OPEN-3 "S3 saved in two places", SIDE: FOUNDER, his word 3 Dec 2026: "F4-OPEN-3 ... SHURU KERO CODES"): the record of the SECOND PLACE of every signed bridge head, written by a SEPARATE witness identity on his own Storage Box.
-- =====================================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E210 (public.fbridge_head, fbridge_head_attest, fbridge_crossing, fbridge_key, fbridge_append_only, fbridge_mth, the file style), E211 (public.fbridge_head_copy = place 1; fbridge_consistency_proof and fbridge_consistency_verify = the RFC 9162 section 2.1.4 functions this file REUSES; fbridge_head_list), E215 (the chain trigger and domain separated hash style), E102 (public.founder_audit_append), E203 (public.fvault_is_founder).
-- ADVANCE-RESEARCH: [BL-29CC1-F4 F4-OPEN-3] docs/claude/F4-BL-29CC1-FEATURE-CHECKLIST-03DEC.md (F4-48..F4-62) + docs/claude/BLUEPRINT-ABC-01NOV.md (F4-OPEN-3 WEB SEARCH RESULT, 3 Dec 2026) + tech-contracts/CURRENT.md "F4-OPEN-3 CONTRACT". WEB SEARCH: C2SP tlog-witness add-checkpoint: the witness keeps ONLY the latest head it cosigned per origin, refuses a smaller size, demands the same root for the same size, demands an RFC 9162 consistency proof from the stored head for a bigger size, and persists the new head before it answers (size check and store are one atomic step); C2SP tlog-cosignature: a cosignature signs label + origin + size + root + time; IETF LAMPS composite: ML-DSA AND Ed25519 must both verify (done in Rust, SQL cannot verify ML-DSA). RULE 52 HYBRID: the witness has its OWN Ed25519 AND ML-DSA-65 keys (not the bridge keys), the Rust witness signs and the SQL here records only digests, ids and words; no outside witness exists (vendor ban): his server is the witness.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E216.sql
-- WHAT IT ADDS: public.fbridge_witness (append-only, forced RLS, SHA-256 hash-chained, ONE row per head: the head must already be attested AND copied to place 1, the witness must have seen exactly the copy line of place 1, the head must be consistent with the last head witnessed on its stream), fbridge_witness_hash (domain separated, length prefixed), doors fbridge_witness_note, fbridge_places_status (how many places hold the heads: 2 of 2), fbridge_witness_audit (the chain and every consecutive pair re-proved), selftest fbridge_witness_selftest().
-- WHAT IT NEVER DOES: it never stores a signature, a key, a note or a count of customers: rows hold ids, the SHA-256 of the witness line and of the line the witness saw, and times. It never changes E210, E211, E212, E213 or E215. It never calls the Desk. The witness file itself and the witness keys live ONLY on his server (Rust).
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the doors only; PUBLIC, anon and authenticated have nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: place 2 sits on the same Storage Box account as place 1 but in its own folder under its own keys: it proves no head was rewritten or forked after the witness saw it, it does not protect against someone who holds the server root AND the witness seeds; the signatures are made and checked in Rust.
-- =====================================================================================================================================================================================================

-- 1) THE WITNESS RECORD (append-only, hash-chained; one cosignature per head) -----------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_witness (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  head_id      bigint NOT NULL UNIQUE REFERENCES public.fbridge_head (id),
  wkey         text NOT NULL CHECK (wkey ~ '^[A-Za-z0-9_-]{4,64}$'),                    -- the WITNESS key id (its own hybrid key, never a bridge key)
  line_sha256  bytea NOT NULL CHECK (octet_length(line_sha256) = 32),                     -- SHA-256 of the exact cosignature line in the witness file
  saw_sha256   bytea NOT NULL CHECK (octet_length(saw_sha256) = 32),                      -- SHA-256 of the exact place-1 copy line the witness looked at (equals fbridge_head_copy.line_sha256)
  prev_head_id bigint REFERENCES public.fbridge_head (id),                                -- the head witnessed before this one on the same stream (NULL for the first)
  consistent   boolean NOT NULL CHECK (consistent),                                       -- true only when the RFC 9162 consistency proof (or the same root at the same size) was checked in SQL before the row was written
  at           timestamptz NOT NULL DEFAULT clock_timestamp(),
  prev_hash    bytea CHECK (prev_hash IS NULL OR octet_length(prev_hash) = 32),
  row_hash     bytea NOT NULL CHECK (octet_length(row_hash) = 32),
  CHECK (line_sha256 <> saw_sha256)
);
CREATE OR REPLACE FUNCTION public.fbridge_witness_hash(p_prev bytea, p_head_id bigint, p_wkey text, p_line bytea, p_saw bytea, p_prev_head bigint) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(convert_to('anexo-fbridge-witness-v1', 'UTF8') || '\x00'::bytea || coalesce(p_prev, ''::bytea) || '\x00'::bytea
    || convert_to(p_head_id::text || '|' || coalesce(p_prev_head::text, '-'), 'UTF8') || '\x00'::bytea
    || convert_to(length(p_wkey)::text || ':' || p_wkey, 'UTF8') || '\x00'::bytea || p_line || '\x00'::bytea || p_saw)
$f$;
CREATE OR REPLACE FUNCTION public.fbridge_witness_chain() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
DECLARE p bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('fbridge_witness'));   -- one writer: two writers can never share one prev_hash
  SELECT row_hash INTO p FROM public.fbridge_witness ORDER BY id DESC LIMIT 1;
  NEW.prev_hash := p;
  NEW.row_hash := public.fbridge_witness_hash(p, NEW.head_id, NEW.wkey, NEW.line_sha256, NEW.saw_sha256, NEW.prev_head_id);
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fbridge_witness_chain_tr ON public.fbridge_witness;
CREATE TRIGGER fbridge_witness_chain_tr BEFORE INSERT ON public.fbridge_witness FOR EACH ROW EXECUTE FUNCTION public.fbridge_witness_chain();

ALTER TABLE public.fbridge_witness ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fbridge_witness FORCE ROW LEVEL SECURITY;
DROP TRIGGER IF EXISTS fbridge_witness_ro ON public.fbridge_witness;
CREATE TRIGGER fbridge_witness_ro BEFORE UPDATE OR DELETE ON public.fbridge_witness FOR EACH ROW EXECUTE FUNCTION public.fbridge_append_only();
DROP TRIGGER IF EXISTS fbridge_witness_tr ON public.fbridge_witness;
CREATE TRIGGER fbridge_witness_tr BEFORE TRUNCATE ON public.fbridge_witness FOR EACH STATEMENT EXECUTE FUNCTION public.fbridge_append_only();
REVOKE ALL ON TABLE public.fbridge_witness FROM PUBLIC, anon, authenticated, service_role;

-- 2) DOORS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- NOTE: the Rust witness wrote its line and stored its latest head; record it. Refused: not the founder, bad input, no such head, a head not copied to place 1, a witness that saw another line than place 1 holds,
-- a second cosignature of one head, a head smaller than the last witnessed head of its stream, the same size with another root, a bigger head with no valid RFC 9162 consistency proof.
CREATE OR REPLACE FUNCTION public.fbridge_witness_note(p_uid uuid, p_head_id bigint, p_wkey text, p_line_sha256 bytea, p_saw_sha256 bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '30s' AS $f$
DECLARE h public.fbridge_head; cp bytea; ph public.fbridge_head; pr jsonb;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_head_id IS NULL OR p_wkey IS NULL OR p_wkey !~ '^[A-Za-z0-9_-]{4,64}$' OR p_line_sha256 IS NULL OR p_saw_sha256 IS NULL OR octet_length(p_line_sha256) <> 32 OR octet_length(p_saw_sha256) <> 32 OR p_line_sha256 = p_saw_sha256 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('fbridge_witness'));
  SELECT * INTO h FROM public.fbridge_head WHERE id = p_head_id;
  IF NOT FOUND THEN RETURN jsonb_build_object('why', 'no_head'); END IF;
  SELECT line_sha256 INTO cp FROM public.fbridge_head_copy WHERE head_id = p_head_id AND kind = 'file';
  IF cp IS NULL THEN RETURN jsonb_build_object('why', 'not_copied'); END IF;
  IF cp <> p_saw_sha256 THEN RETURN jsonb_build_object('why', 'saw_other_line'); END IF;
  IF EXISTS (SELECT 1 FROM public.fbridge_witness WHERE head_id = p_head_id) THEN RETURN jsonb_build_object('why', 'exists'); END IF;
  SELECT hd.* INTO ph FROM public.fbridge_witness w JOIN public.fbridge_head hd ON hd.id = w.head_id WHERE hd.stream = h.stream ORDER BY hd.seq DESC, w.id DESC LIMIT 1;
  IF FOUND THEN
    IF h.seq < ph.seq THEN RETURN jsonb_build_object('why', 'shrank'); END IF;
    IF h.seq = ph.seq THEN
      IF h.merkle_root IS DISTINCT FROM ph.merkle_root THEN RETURN jsonb_build_object('why', 'fork'); END IF;
    ELSE
      pr := public.fbridge_consistency_proof(h.stream, ph.seq, h.seq);
      IF pr ->> 'why' <> 'ok' OR NOT public.fbridge_consistency_verify(ph.seq, h.seq, pr -> 'proof', ph.merkle_root, h.merkle_root) THEN RETURN jsonb_build_object('why', 'inconsistent'); END IF;
    END IF;
  END IF;
  INSERT INTO public.fbridge_witness (head_id, wkey, line_sha256, saw_sha256, prev_head_id, consistent) VALUES (p_head_id, p_wkey, p_line_sha256, p_saw_sha256, ph.id, true);
  PERFORM public.founder_audit_append(p_uid, 'bridge.witness', 'bridge', 'bridge head cosigned by the witness in a second place, digest only', jsonb_build_object('head_id', p_head_id, 'wkey', p_wkey));
  RETURN jsonb_build_object('why', 'ok');
END $f$;

-- PLACES: how many places hold the attested heads. Counts and ages only; zero is real data (nothing yet = 0 of 2, never "not measured").
CREATE OR REPLACE FUNCTION public.fbridge_places_status(p_uid uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE lh public.fbridge_head; lk integer := 0; n_att integer; n_two integer; n_one integer; n_open integer; oldest integer;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  SELECT hd.* INTO lh FROM public.fbridge_head hd WHERE EXISTS (SELECT 1 FROM public.fbridge_head_attest a WHERE a.head_id = hd.id) ORDER BY hd.id DESC LIMIT 1;
  IF FOUND THEN
    lk := (EXISTS (SELECT 1 FROM public.fbridge_head_copy c WHERE c.head_id = lh.id AND c.kind = 'file'))::int + (EXISTS (SELECT 1 FROM public.fbridge_witness w WHERE w.head_id = lh.id))::int;
  END IF;
  SELECT count(*), count(*) FILTER (WHERE c.head_id IS NOT NULL AND w.head_id IS NOT NULL), count(*) FILTER (WHERE (c.head_id IS NOT NULL) <> (w.head_id IS NOT NULL)), count(*) FILTER (WHERE c.head_id IS NOT NULL AND w.head_id IS NULL)
    INTO n_att, n_two, n_one, n_open
    FROM public.fbridge_head hd JOIN public.fbridge_head_attest a ON a.head_id = hd.id
    LEFT JOIN public.fbridge_head_copy c ON c.head_id = hd.id AND c.kind = 'file' LEFT JOIN public.fbridge_witness w ON w.head_id = hd.id;
  SELECT round(extract(epoch FROM clock_timestamp() - min(hd.at)))::int INTO oldest FROM public.fbridge_head hd JOIN public.fbridge_head_copy c ON c.head_id = hd.id AND c.kind = 'file'
    WHERE NOT EXISTS (SELECT 1 FROM public.fbridge_witness w WHERE w.head_id = hd.id);
  RETURN jsonb_build_object('why', 'ok', 'of', 2, 'latest_kept', lk, 'heads', coalesce(n_att, 0), 'in_two_places', coalesce(n_two, 0), 'in_one_place', coalesce(n_one, 0), 'waiting_for_witness', coalesce(n_open, 0), 'oldest_waiting_s', coalesce(oldest, 0));
END $f$;

-- AUDIT: the chain recomputes, every witnessed head still equals the rows, and every consecutive pair on a stream is consistent (RFC 9162 re-proved)
CREATE OR REPLACE FUNCTION public.fbridge_witness_audit(p_uid uuid, p_stream text) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '60s' AS $f$
DECLARE r record; prev bytea; n integer := 0; pairs integer := 0; bad bigint := NULL; ps bigint; proot bytea; pr jsonb;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_stream IS NULL OR p_stream NOT IN ('glance', 'escalate') THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  FOR r IN SELECT w.*, hd.stream, hd.seq, hd.merkle_root, hd.head_hash FROM public.fbridge_witness w JOIN public.fbridge_head hd ON hd.id = w.head_id ORDER BY w.id LOOP
    IF r.prev_hash IS DISTINCT FROM prev OR r.row_hash <> public.fbridge_witness_hash(r.prev_hash, r.head_id, r.wkey, r.line_sha256, r.saw_sha256, r.prev_head_id) THEN bad := r.id; EXIT; END IF;
    prev := r.row_hash;
    IF r.head_hash IS DISTINCT FROM (SELECT row_hash FROM public.fbridge_crossing WHERE stream = r.stream AND seq = r.seq) THEN bad := r.id; EXIT; END IF;
    IF r.stream = p_stream THEN
      n := n + 1;
      IF ps IS NOT NULL THEN
        IF r.seq < ps THEN bad := r.id; EXIT; END IF;
        IF r.seq = ps THEN IF r.merkle_root IS DISTINCT FROM proot THEN bad := r.id; EXIT; END IF;
        ELSE
          pr := public.fbridge_consistency_proof(p_stream, ps, r.seq);
          IF pr ->> 'why' <> 'ok' OR NOT public.fbridge_consistency_verify(ps, r.seq, pr -> 'proof', proot, r.merkle_root) THEN bad := r.id; EXIT; END IF;
          pairs := pairs + 1;
        END IF;
      END IF;
      ps := r.seq; proot := r.merkle_root;
    END IF;
  END LOOP;
  RETURN jsonb_build_object('why', 'ok', 'ok', bad IS NULL, 'rows', n, 'pairs_checked', pairs, 'first_bad_id', bad);
END $f$;

DO $g$ DECLARE f text; BEGIN
  FOREACH f IN ARRAY ARRAY['public.fbridge_witness_hash(bytea,bigint,text,bytea,bytea,bigint)', 'public.fbridge_witness_note(uuid,bigint,text,bytea,bytea)', 'public.fbridge_places_status(uuid)', 'public.fbridge_witness_audit(uuid,text)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
  END LOOP;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    GRANT EXECUTE ON FUNCTION public.fbridge_witness_note(uuid,bigint,text,bytea,bytea), public.fbridge_places_status(uuid), public.fbridge_witness_audit(uuid,text) TO service_role;
  END IF;
END $g$;

-- 3) SELFTEST: rolls back through an exception, leaves no row behind -----------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_witness_selftest() RETURNS text LANGUAGE plpgsql SET search_path = pg_catalog, public AS $t$
DECLARE fu uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); k text := 'zz-witness-key'; wk text := 'zz-witness-w1';
  sb bytea := sha256(convert_to('sb-' || sfx, 'UTF8')); sd bytea := sha256(convert_to('sd-' || sfx, 'UTF8'));
  r jsonb; i integer; hids bigint[] := ARRAY[]::bigint[]; sizes bigint[] := ARRAY[]::bigint[]; base bigint; ok boolean; st jsonb; au jsonb;
  cl bytea[] := ARRAY[]::bytea[]; wl bytea[] := ARRAY[]::bytea[];
BEGIN
  BEGIN
    SELECT user_id INTO fu FROM public.founder_accounts ORDER BY user_id LIMIT 1;
    IF fu IS NULL THEN RAISE EXCEPTION 'E216 selftest: needs a founder account (E102)'; END IF;
    IF public.fbridge_key_register(fu, k, sha256(convert_to('ce-' || sfx, 'UTF8')), sha256(convert_to('cq-' || sfx, 'UTF8'))) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E216 selftest: the founder registers a hybrid key'; END IF;
    FOR i IN 1..8 LOOP
      r := public.fbridge_intent(fu, 'glance', sha256(convert_to('n' || i || sfx, 'UTF8')), k, clock_timestamp(), sb, sd);
      IF r ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E216 selftest: an intent must be written (round %)', i; END IF;
      PERFORM public.fbridge_head_take();
    END LOOP;
    SELECT array_agg(h.id ORDER BY h.seq), array_agg(h.seq ORDER BY h.seq) INTO hids, sizes FROM (SELECT * FROM public.fbridge_head WHERE stream = 'glance' ORDER BY seq DESC LIMIT 8) h;
    IF coalesce(array_length(hids, 1), 0) <> 8 THEN RAISE EXCEPTION 'E216 selftest: eight heads exist'; END IF;
    FOR i IN 1..8 LOOP
      cl := cl || sha256(convert_to('copy' || i || sfx, 'UTF8')); wl := wl || sha256(convert_to('wit' || i || sfx, 'UTF8'));
      IF public.fbridge_head_attest(fu, hids[i], k, sha256(convert_to('ed' || i || sfx, 'UTF8')), sha256(convert_to('pq' || i || sfx, 'UTF8'))) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E216 selftest: attested'; END IF;
    END LOOP;
    -- the places door before any witness: nothing yet is 0 witnessed, never "not measured"
    st := public.fbridge_places_status(fu);
    IF st ->> 'why' <> 'ok' OR (st ->> 'of')::int <> 2 OR (st ->> 'in_two_places')::int <> 0 OR (st ->> 'latest_kept')::int <> 0 THEN RAISE EXCEPTION 'E216 selftest: places before any copy'; END IF;
    -- refusals first
    IF public.fbridge_witness_note(gen_random_uuid(), hids[1], wk, wl[1], cl[1]) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E216 selftest: a non-founder must not record'; END IF;
    IF public.fbridge_witness_note(fu, hids[1], 'x', wl[1], cl[1]) ->> 'why' <> 'bad_input' OR public.fbridge_witness_note(fu, NULL, wk, wl[1], cl[1]) ->> 'why' <> 'bad_input' OR public.fbridge_witness_note(fu, hids[1], wk, decode('00', 'hex'), cl[1]) ->> 'why' <> 'bad_input' OR public.fbridge_witness_note(fu, hids[1], wk, cl[1], cl[1]) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E216 selftest: bad input must be refused'; END IF;
    IF public.fbridge_witness_note(fu, -7, wk, wl[1], cl[1]) ->> 'why' <> 'no_head' THEN RAISE EXCEPTION 'E216 selftest: a missing head must be refused'; END IF;
    IF public.fbridge_witness_note(fu, hids[1], wk, wl[1], cl[1]) ->> 'why' <> 'not_copied' THEN RAISE EXCEPTION 'E216 selftest: a head without place 1 must not be witnessed'; END IF;
    FOR i IN 1..8 LOOP
      IF public.fbridge_head_copy_note(fu, hids[i], 'file', cl[i]) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E216 selftest: copied'; END IF;
    END LOOP;
    st := public.fbridge_places_status(fu);
    IF (st ->> 'latest_kept')::int <> 1 OR (st ->> 'in_two_places')::int <> 0 OR (st ->> 'waiting_for_witness')::int < 8 THEN RAISE EXCEPTION 'E216 selftest: places with place 1 only'; END IF;
    IF public.fbridge_witness_note(fu, hids[2], wk, wl[2], cl[3]) ->> 'why' <> 'saw_other_line' THEN RAISE EXCEPTION 'E216 selftest: a witness that saw another line must be refused'; END IF;
    -- witness heads 2, 4, 5 and 8 (not consecutive on purpose: every jump needs its consistency proof)
    IF public.fbridge_witness_note(fu, hids[2], wk, wl[2], cl[2]) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E216 selftest: first witness'; END IF;
    IF public.fbridge_witness_note(fu, hids[2], wk, wl[2], cl[2]) ->> 'why' <> 'exists' THEN RAISE EXCEPTION 'E216 selftest: one cosignature per head'; END IF;
    IF public.fbridge_witness_note(fu, hids[4], wk, wl[4], cl[4]) ->> 'why' <> 'ok' OR public.fbridge_witness_note(fu, hids[5], wk, wl[5], cl[5]) ->> 'why' <> 'ok' OR public.fbridge_witness_note(fu, hids[8], wk, wl[8], cl[8]) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E216 selftest: later witnesses with a consistency proof'; END IF;
    IF public.fbridge_witness_note(fu, hids[3], wk, wl[3], cl[3]) ->> 'why' <> 'shrank' THEN RAISE EXCEPTION 'E216 selftest: a smaller head after a bigger one must be refused'; END IF;
    st := public.fbridge_places_status(fu);
    IF (st ->> 'latest_kept')::int <> 2 OR (st ->> 'in_two_places')::int <> 4 OR (st ->> 'waiting_for_witness')::int < 4 OR (st ->> 'oldest_waiting_s')::int < 0 THEN RAISE EXCEPTION 'E216 selftest: places count 4 heads in two places'; END IF;
    IF public.fbridge_places_status(gen_random_uuid()) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E216 selftest: the places door refuses non-founders'; END IF;
    au := public.fbridge_witness_audit(fu, 'glance');
    IF au ->> 'why' <> 'ok' OR NOT (au ->> 'ok')::boolean OR (au ->> 'pairs_checked')::int < 3 OR (au ->> 'rows')::int < 4 THEN RAISE EXCEPTION 'E216 selftest: the audit proves the chain and every pair'; END IF;
    IF public.fbridge_witness_audit(fu, 'nope') ->> 'why' <> 'bad_input' OR public.fbridge_witness_audit(gen_random_uuid(), 'glance') ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E216 selftest: the audit refuses bad input and non-founders'; END IF;
    -- the table refuses a row that did not check consistency, and is append-only
    ok := false; BEGIN INSERT INTO public.fbridge_witness (head_id, wkey, line_sha256, saw_sha256, consistent) VALUES (hids[6], wk, wl[6], cl[6], false); EXCEPTION WHEN check_violation THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E216 selftest: the table must refuse consistent = false'; END IF;
    ok := false; BEGIN UPDATE public.fbridge_witness SET wkey = 'zz-other-key'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E216 selftest: a witness row must not change'; END IF;
    ok := false; BEGIN DELETE FROM public.fbridge_witness; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E216 selftest: a witness row must not be deleted'; END IF;
    RAISE EXCEPTION 'E216 SELFTEST PASSED' USING ERRCODE = 'P0BF4';
  EXCEPTION WHEN SQLSTATE 'P0BF4' THEN RETURN 'E216 selftest ALL RULES PASSED';
  END;
END $t$;
REVOKE ALL ON FUNCTION public.fbridge_witness_selftest() FROM PUBLIC, anon, authenticated, service_role;
SELECT public.fbridge_witness_selftest();
