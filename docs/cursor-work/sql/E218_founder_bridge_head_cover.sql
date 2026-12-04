
-- E218 (phase BL-29CC1-LIVEWIRE, SIDE: FOUNDER, his word 4 Dec 2026 20:17: "YEH JO BHI SQL LIKHNA HAI EDIT KERO DUNIYA KA ADVANCE LEVEL SQL LIKHO, PRESENT AUR FUTURE KO BHI COVER KARAY"): the COVER RECORD for bridge heads that never got a signature of their own (the 33 oldest heads made before head signing worked, and any head the worker can ever miss in future).
-- =====================================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E210 (public.fbridge_head with UNIQUE (stream, seq), public.fbridge_head_attest, public.fbridge_crossing, public.fbridge_append_only, fbridge_mth, the doors fbridge_head_take and fbridge_head_attest), E211 (public.fbridge_head_copy; fbridge_consistency_proof and fbridge_consistency_verify = the RFC 9162 section 2.1.4 functions this file REUSES; fbridge_head_list shows only the newest 50 heads and has no offset, which is why the old heads were never reached), E216 (public.fbridge_witness: the hash-chain trigger style, domain separated hash, fbridge_places_status which this file does NOT change), E102 (public.fvault_is_founder, founder_audit_append).
-- ADVANCE-RESEARCH: [BL-29CC1-LIVEWIRE] docs/claude/E218-BL-29CC1-LIVEWIRE-FEATURE-CHECKLIST-04DEC.md (E218-1..E218-16) + docs/claude/BLUEPRINT-ABC-01NOV.md. WEB SEARCH 4 Dec 2026 (told to the gate): RFC 9162 section 2.1.4: a consistency proof between two tree sizes shows the older tree is a PREFIX of the newer one, so a signature over the newer root commits to every row of the older tree; C2SP tlog-witness: a cosigner only ever moves forward and never signs a smaller size, so an old head can NEVER be signed late (a signature made now with an old time would be a false claim, and the witness would refuse the smaller size); the web search of this turn returned only list titles, so the rule here rests on the RFC text already used in E211. DECISION: no backdated signing; an unsigned head is COVERED by the next signed head of its stream, proven in the database, and the record says exactly which signed head commits to it. COVERED IS ITS OWN WORD, NEVER COUNTED AS SIGNED.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E218.sql
-- WHAT IT ADDS: public.fbridge_head_cover (append-only, forced RLS, SHA-256 hash-chained, ONE row per covered head; the table itself refuses a cover unless the head has no attestation of its own, the covering head IS attested, both are on the same stream, the covering head is strictly bigger, and the RFC 9162 consistency proof verifies), fbridge_head_cover_hash (domain separated, length prefixed), fbridge_head_cover_prove, doors fbridge_head_cover_run (oldest first, no limit-50 blind spot, idempotent), fbridge_head_cover_status (honest counts: signed, covered, waiting), fbridge_head_cover_audit (chain recomputes and every proof re-proved against today's rows), selftest, CHECK_E218.
-- WHAT IT NEVER DOES: it never signs anything, never stores a signature, key or note, never writes the head files, never changes E210, E211, E212, E213, E215, E216 or E217 (fbridge_places_status is untouched: the page chip still counts signed heads only). It never touches the Desk.
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the doors only; PUBLIC, anon and authenticated have nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: a cover proves the old head is a prefix of a SIGNED head (so no row it holds was changed afterwards); it is not a signature made at the old time and the page never says so. A head with no later signed head stays "waiting" and is covered by the next round after the next signature. Place 2 (the witness) holds only signed heads, as before.
-- =====================================================================================================================================================================================================

-- 1) THE COVER RECORD (append-only, hash-chained; one cover per head) ------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_head_cover (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  head_id     bigint NOT NULL UNIQUE REFERENCES public.fbridge_head (id),     -- the head that has no signature of its own
  by_head_id  bigint NOT NULL REFERENCES public.fbridge_head (id),            -- the SIGNED head that commits to it
  stream      text NOT NULL CHECK (stream IN ('glance', 'escalate')),
  first_seq   bigint NOT NULL CHECK (first_seq >= 1),                          -- tree size of the covered head
  second_seq  bigint NOT NULL,                                                 -- tree size of the covering head
  proof_ok    boolean NOT NULL CHECK (proof_ok),                               -- true only when the RFC 9162 consistency proof was verified before the row was written
  at          timestamptz NOT NULL DEFAULT clock_timestamp(),
  prev_hash   bytea CHECK (prev_hash IS NULL OR octet_length(prev_hash) = 32),
  row_hash    bytea NOT NULL CHECK (octet_length(row_hash) = 32),
  CHECK (head_id <> by_head_id),
  CHECK (second_seq > first_seq)
);
CREATE INDEX IF NOT EXISTS fbridge_head_cover_by_ix ON public.fbridge_head_cover (by_head_id);

CREATE OR REPLACE FUNCTION public.fbridge_head_cover_hash(p_prev bytea, p_head_id bigint, p_by_head_id bigint, p_stream text, p_first bigint, p_second bigint) RETURNS bytea LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT sha256(convert_to('anexo-fbridge-cover-v1', 'UTF8') || '\x00'::bytea || coalesce(p_prev, ''::bytea) || '\x00'::bytea
    || convert_to(p_head_id::text || '|' || p_by_head_id::text || '|' || p_first::text || '|' || p_second::text, 'UTF8') || '\x00'::bytea
    || convert_to(length(p_stream)::text || ':' || p_stream, 'UTF8'))
$f$;

-- the one proof both the door and the table use: true only when the covered head has no attestation, the covering head has one, same stream, strictly bigger, and RFC 9162 2.1.4.2 verifies
CREATE OR REPLACE FUNCTION public.fbridge_head_cover_prove(p_head_id bigint, p_by_head_id bigint) RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '30s' AS $f$
DECLARE h public.fbridge_head; b public.fbridge_head; pr jsonb;
BEGIN
  IF p_head_id IS NULL OR p_by_head_id IS NULL OR p_head_id = p_by_head_id THEN RETURN false; END IF;
  SELECT * INTO h FROM public.fbridge_head WHERE id = p_head_id;  IF NOT FOUND THEN RETURN false; END IF;
  SELECT * INTO b FROM public.fbridge_head WHERE id = p_by_head_id; IF NOT FOUND THEN RETURN false; END IF;
  IF h.stream <> b.stream OR b.seq <= h.seq THEN RETURN false; END IF;
  IF EXISTS (SELECT 1 FROM public.fbridge_head_attest WHERE head_id = h.id) THEN RETURN false; END IF;      -- a signed head needs no cover
  IF NOT EXISTS (SELECT 1 FROM public.fbridge_head_attest WHERE head_id = b.id) THEN RETURN false; END IF;  -- the covering head must carry the hybrid signature
  pr := public.fbridge_consistency_proof(h.stream, h.seq, b.seq);
  RETURN pr ->> 'why' = 'ok' AND public.fbridge_consistency_verify(h.seq, b.seq, pr -> 'proof', h.merkle_root, b.merkle_root);
END $f$;

-- the table guard + chain: no path (not even the installer) can write a cover that was not proven
CREATE OR REPLACE FUNCTION public.fbridge_head_cover_chain() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
DECLARE h public.fbridge_head; b public.fbridge_head; p bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('fbridge_head_cover'));   -- one writer: two writers can never share one prev_hash
  SELECT * INTO h FROM public.fbridge_head WHERE id = NEW.head_id;
  SELECT * INTO b FROM public.fbridge_head WHERE id = NEW.by_head_id;
  IF h.id IS NULL OR b.id IS NULL OR NEW.stream <> h.stream OR NEW.stream <> b.stream OR NEW.first_seq <> h.seq OR NEW.second_seq <> b.seq THEN RAISE EXCEPTION 'fbridge_head_cover: the row must equal the two heads' USING ERRCODE = 'check_violation'; END IF;
  IF NOT public.fbridge_head_cover_prove(NEW.head_id, NEW.by_head_id) THEN RAISE EXCEPTION 'fbridge_head_cover: the cover is not proven (signed head, same stream, bigger, RFC 9162 consistency)' USING ERRCODE = 'check_violation'; END IF;
  SELECT row_hash INTO p FROM public.fbridge_head_cover ORDER BY id DESC LIMIT 1;
  NEW.prev_hash := p;
  NEW.row_hash := public.fbridge_head_cover_hash(p, NEW.head_id, NEW.by_head_id, NEW.stream, NEW.first_seq, NEW.second_seq);
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fbridge_head_cover_chain_tr ON public.fbridge_head_cover;
CREATE TRIGGER fbridge_head_cover_chain_tr BEFORE INSERT ON public.fbridge_head_cover FOR EACH ROW EXECUTE FUNCTION public.fbridge_head_cover_chain();

ALTER TABLE public.fbridge_head_cover ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fbridge_head_cover FORCE ROW LEVEL SECURITY;
DROP TRIGGER IF EXISTS fbridge_head_cover_ro ON public.fbridge_head_cover;
CREATE TRIGGER fbridge_head_cover_ro BEFORE UPDATE OR DELETE ON public.fbridge_head_cover FOR EACH ROW EXECUTE FUNCTION public.fbridge_append_only();
DROP TRIGGER IF EXISTS fbridge_head_cover_tr ON public.fbridge_head_cover;
CREATE TRIGGER fbridge_head_cover_tr BEFORE TRUNCATE ON public.fbridge_head_cover FOR EACH STATEMENT EXECUTE FUNCTION public.fbridge_append_only();
REVOKE ALL ON TABLE public.fbridge_head_cover FROM PUBLIC, anon, authenticated, service_role;

-- 2) DOORS (founder only) -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- RUN: every head with no signature and no cover, OLDEST FIRST (no newest-50 blind spot), each covered by the NEXT signed head of its stream. A head with no later signed head stays waiting. Idempotent: a second run covers nothing new.
CREATE OR REPLACE FUNCTION public.fbridge_head_cover_run(p_uid uuid, p_limit integer) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '60s' AS $f$
DECLARE h record; b bigint; n integer := 0; w integer := 0; x integer := 0;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  IF p_limit IS NULL OR p_limit < 1 OR p_limit > 200 THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('fbridge_head_cover_run'));
  FOR h IN SELECT hd.id, hd.stream, hd.seq FROM public.fbridge_head hd
    WHERE NOT EXISTS (SELECT 1 FROM public.fbridge_head_attest a WHERE a.head_id = hd.id) AND NOT EXISTS (SELECT 1 FROM public.fbridge_head_cover c WHERE c.head_id = hd.id)
    ORDER BY hd.id LIMIT p_limit LOOP
    SELECT bh.id INTO b FROM public.fbridge_head bh WHERE bh.stream = h.stream AND bh.seq > h.seq AND EXISTS (SELECT 1 FROM public.fbridge_head_attest a WHERE a.head_id = bh.id) ORDER BY bh.seq LIMIT 1;
    IF b IS NULL THEN w := w + 1; CONTINUE; END IF;
    IF public.fbridge_head_cover_prove(h.id, b) THEN
      INSERT INTO public.fbridge_head_cover (head_id, by_head_id, stream, first_seq, second_seq, proof_ok) SELECT h.id, b, h.stream, h.seq, bh.seq, true FROM public.fbridge_head bh WHERE bh.id = b;
      n := n + 1;
    ELSE x := x + 1; END IF;
  END LOOP;
  IF n > 0 OR x > 0 THEN
    PERFORM public.founder_audit_append(p_uid, 'bridge.cover', 'bridge', 'unsigned bridge heads covered by a later signed head (RFC 9162 consistency proof), counts only', jsonb_build_object('covered', n, 'failed', x, 'waiting', w));
  END IF;
  RETURN jsonb_build_object('why', 'ok', 'covered', n, 'waiting_for_signed_head', w, 'failed_proof', x);
END $f$;

-- STATUS: honest counts, zero is real data. signed and covered are separate words; covered is never counted as signed.
CREATE OR REPLACE FUNCTION public.fbridge_head_cover_status(p_uid uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE t integer; s integer; c integer;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  SELECT count(*) INTO t FROM public.fbridge_head;
  SELECT count(*) INTO s FROM public.fbridge_head hd WHERE EXISTS (SELECT 1 FROM public.fbridge_head_attest a WHERE a.head_id = hd.id);
  SELECT count(*) INTO c FROM public.fbridge_head_cover;
  RETURN jsonb_build_object('why', 'ok', 'heads', t, 'signed', s, 'covered', c, 'waiting', greatest(t - s - c, 0));
END $f$;

-- AUDIT: the chain recomputes and EVERY cover is re-proved against today's rows (a rewritten history cannot hide behind the cover)
CREATE OR REPLACE FUNCTION public.fbridge_head_cover_audit(p_uid uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '120s' AS $f$
DECLARE r record; prev bytea; n integer := 0; bad bigint := NULL;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  FOR r IN SELECT * FROM public.fbridge_head_cover ORDER BY id LOOP
    n := n + 1;
    IF r.prev_hash IS DISTINCT FROM prev OR r.row_hash <> public.fbridge_head_cover_hash(r.prev_hash, r.head_id, r.by_head_id, r.stream, r.first_seq, r.second_seq) THEN bad := r.id; EXIT; END IF;
    prev := r.row_hash;
    IF NOT public.fbridge_head_cover_prove(r.head_id, r.by_head_id) THEN bad := r.id; EXIT; END IF;
  END LOOP;
  RETURN jsonb_build_object('why', 'ok', 'ok', bad IS NULL, 'rows', n, 'first_bad_id', bad);
END $f$;

DO $g$ DECLARE f text; BEGIN
  FOREACH f IN ARRAY ARRAY['public.fbridge_head_cover_hash(bytea,bigint,bigint,text,bigint,bigint)', 'public.fbridge_head_cover_prove(bigint,bigint)', 'public.fbridge_head_cover_run(uuid,integer)', 'public.fbridge_head_cover_status(uuid)', 'public.fbridge_head_cover_audit(uuid)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
  END LOOP;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
    GRANT EXECUTE ON FUNCTION public.fbridge_head_cover_run(uuid,integer), public.fbridge_head_cover_status(uuid), public.fbridge_head_cover_audit(uuid) TO service_role;
  END IF;
END $g$;

-- 3) SELFTEST: rolls back through an exception, leaves no row behind ---------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_head_cover_selftest() RETURNS text LANGUAGE plpgsql SET search_path = pg_catalog, public AS $t$
DECLARE fu uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); k text := 'zz-cover-key';
  sb bytea := sha256(convert_to('sb-' || sfx, 'UTF8')); sd bytea := sha256(convert_to('sd-' || sfx, 'UTF8'));
  r jsonb; i integer; hids bigint[] := ARRAY[]::bigint[]; ok boolean; st jsonb; au jsonb; by1 bigint;
BEGIN
  BEGIN
    SELECT user_id INTO fu FROM public.founder_accounts ORDER BY user_id LIMIT 1;
    IF fu IS NULL THEN RAISE EXCEPTION 'E218 selftest: needs a founder account (E102)'; END IF;
    IF public.fbridge_key_register(fu, k, sha256(convert_to('ce-' || sfx, 'UTF8')), sha256(convert_to('cq-' || sfx, 'UTF8'))) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E218 selftest: the founder registers a hybrid key'; END IF;
    FOR i IN 1..8 LOOP
      r := public.fbridge_intent(fu, 'glance', sha256(convert_to('n' || i || sfx, 'UTF8')), k, clock_timestamp(), sb, sd);
      IF r ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E218 selftest: an intent must be written (round %)', i; END IF;
      PERFORM public.fbridge_head_take();
    END LOOP;
    SELECT array_agg(h.id ORDER BY h.seq) INTO hids FROM (SELECT * FROM public.fbridge_head WHERE stream = 'glance' ORDER BY seq DESC LIMIT 8) h;
    IF coalesce(array_length(hids, 1), 0) <> 8 THEN RAISE EXCEPTION 'E218 selftest: eight heads exist'; END IF;
    -- sign heads 3, 5 and 8 only; 1, 2, 4, 6, 7 stay unsigned
    FOREACH i IN ARRAY ARRAY[3, 5, 8] LOOP
      IF public.fbridge_head_attest(fu, hids[i], k, sha256(convert_to('ed' || i || sfx, 'UTF8')), sha256(convert_to('pq' || i || sfx, 'UTF8'))) ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E218 selftest: attested'; END IF;
    END LOOP;
    -- refusals first
    IF public.fbridge_head_cover_run(gen_random_uuid(), 10) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E218 selftest: a non-founder must not run the cover'; END IF;
    IF public.fbridge_head_cover_run(fu, 0) ->> 'why' <> 'bad_input' OR public.fbridge_head_cover_run(fu, 201) ->> 'why' <> 'bad_input' OR public.fbridge_head_cover_run(fu, NULL) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E218 selftest: a bad limit must be refused'; END IF;
    IF public.fbridge_head_cover_status(gen_random_uuid()) ->> 'why' <> 'not_founder' OR public.fbridge_head_cover_audit(gen_random_uuid()) ->> 'why' <> 'not_founder' THEN RAISE EXCEPTION 'E218 selftest: status and audit refuse non-founders'; END IF;
    -- the table refuses an unproven cover whatever path writes it
    ok := false; BEGIN INSERT INTO public.fbridge_head_cover (head_id, by_head_id, stream, first_seq, second_seq, proof_ok) SELECT hids[3], hids[5], 'glance', a.seq, b.seq, true FROM public.fbridge_head a, public.fbridge_head b WHERE a.id = hids[3] AND b.id = hids[5]; EXCEPTION WHEN check_violation THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E218 selftest: a SIGNED head must not be covered'; END IF;
    ok := false; BEGIN INSERT INTO public.fbridge_head_cover (head_id, by_head_id, stream, first_seq, second_seq, proof_ok) SELECT hids[2], hids[4], 'glance', a.seq, b.seq, true FROM public.fbridge_head a, public.fbridge_head b WHERE a.id = hids[2] AND b.id = hids[4]; EXCEPTION WHEN check_violation THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E218 selftest: an UNSIGNED head must not cover'; END IF;
    ok := false; BEGIN INSERT INTO public.fbridge_head_cover (head_id, by_head_id, stream, first_seq, second_seq, proof_ok) SELECT hids[4], hids[3], 'glance', a.seq, b.seq, true FROM public.fbridge_head a, public.fbridge_head b WHERE a.id = hids[4] AND b.id = hids[3]; EXCEPTION WHEN check_violation THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E218 selftest: a SMALLER head must not cover a bigger one'; END IF;
    ok := false; BEGIN INSERT INTO public.fbridge_head_cover (head_id, by_head_id, stream, first_seq, second_seq, proof_ok) SELECT hids[2], hids[3], 'glance', a.seq, b.seq, false FROM public.fbridge_head a, public.fbridge_head b WHERE a.id = hids[2] AND b.id = hids[3]; EXCEPTION WHEN check_violation THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E218 selftest: the table must refuse proof_ok = false'; END IF;
    -- the real run (limit 200 reaches every old head too, oldest first)
    r := public.fbridge_head_cover_run(fu, 200);
    IF r ->> 'why' <> 'ok' OR (r ->> 'failed_proof')::int <> 0 OR (r ->> 'covered')::int < 5 THEN RAISE EXCEPTION 'E218 selftest: the run covers every unsigned head that has a later signed head: %', r; END IF;
    -- each test head is covered by the NEXT signed head of its stream
    FOREACH i IN ARRAY ARRAY[1, 2] LOOP
      SELECT by_head_id INTO by1 FROM public.fbridge_head_cover WHERE head_id = hids[i];
      IF by1 IS DISTINCT FROM hids[3] THEN RAISE EXCEPTION 'E218 selftest: head % is covered by head 3', i; END IF;
    END LOOP;
    SELECT by_head_id INTO by1 FROM public.fbridge_head_cover WHERE head_id = hids[4]; IF by1 IS DISTINCT FROM hids[5] THEN RAISE EXCEPTION 'E218 selftest: head 4 is covered by head 5'; END IF;
    FOREACH i IN ARRAY ARRAY[6, 7] LOOP
      SELECT by_head_id INTO by1 FROM public.fbridge_head_cover WHERE head_id = hids[i];
      IF by1 IS DISTINCT FROM hids[8] THEN RAISE EXCEPTION 'E218 selftest: head % is covered by head 8', i; END IF;
    END LOOP;
    IF EXISTS (SELECT 1 FROM public.fbridge_head_cover WHERE head_id IN (hids[3], hids[5], hids[8])) THEN RAISE EXCEPTION 'E218 selftest: a signed head never has a cover'; END IF;
    -- idempotent: a second run covers nothing new
    r := public.fbridge_head_cover_run(fu, 200);
    IF (r ->> 'covered')::int <> 0 OR (r ->> 'failed_proof')::int <> 0 THEN RAISE EXCEPTION 'E218 selftest: a second run covers nothing new: %', r; END IF;
    -- FUTURE: a new head with no signature yet waits, then is covered after the next signature (the same door, no special case)
    r := public.fbridge_intent(fu, 'glance', sha256(convert_to('n9' || sfx, 'UTF8')), k, clock_timestamp(), sb, sd);
    PERFORM public.fbridge_head_take();
    r := public.fbridge_head_cover_run(fu, 200);
    IF (r ->> 'waiting_for_signed_head')::int < 1 THEN RAISE EXCEPTION 'E218 selftest: a newest unsigned head waits: %', r; END IF;
    st := public.fbridge_head_cover_status(fu);
    IF st ->> 'why' <> 'ok' OR (st ->> 'covered')::int < 5 OR (st ->> 'signed')::int < 3 OR (st ->> 'waiting')::int < 1 OR (st ->> 'heads')::int <> (st ->> 'signed')::int + (st ->> 'covered')::int + (st ->> 'waiting')::int THEN RAISE EXCEPTION 'E218 selftest: honest counts (signed, covered, waiting are separate words): %', st; END IF;
    au := public.fbridge_head_cover_audit(fu);
    IF au ->> 'why' <> 'ok' OR NOT (au ->> 'ok')::boolean OR (au ->> 'rows')::int < 5 THEN RAISE EXCEPTION 'E218 selftest: the audit proves the chain and every proof: %', au; END IF;
    -- append-only
    ok := false; BEGIN UPDATE public.fbridge_head_cover SET stream = 'escalate'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E218 selftest: a cover row must not change'; END IF;
    ok := false; BEGIN DELETE FROM public.fbridge_head_cover; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E218 selftest: a cover row must not be deleted'; END IF;
    RAISE EXCEPTION 'E218 SELFTEST PASSED' USING ERRCODE = 'P0BF4';
  EXCEPTION WHEN SQLSTATE 'P0BF4' THEN RETURN 'E218 selftest ALL RULES PASSED';
  END;
END $t$;
REVOKE ALL ON FUNCTION public.fbridge_head_cover_selftest() FROM PUBLIC, anon, authenticated, service_role;
SELECT public.fbridge_head_cover_selftest();
