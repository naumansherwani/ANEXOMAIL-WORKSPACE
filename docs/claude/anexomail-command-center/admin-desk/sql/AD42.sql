-- AD42 (phase 1m, card B11 / BL-49 step F1: INBOUND SPOOF AND LINK GUARD, the verdict ledger), 29 Nov 2026 PKT. It carries AD07 (cases), AD32 (resolve attempts) and AD01/AD02 (hash-chained ledger + closed kinds) forward.
-- ======================================================================================================================================================================================================
-- AD42 = AD01..AD41 CARRIED FORWARD. Nothing existing changes: one new append-only table, one closed decision function, one writer door, one reader, one self-audit, two ledger kinds.
-- HOW AD42 ADVANCES IT:
--   1) THE DATABASE DECIDES, THE RUST GUARD ONLY REPORTS FACTS: the guard (Rust, F2) sends closed facts (alignment words, restriction level, counts). The verdict word (clean | caution | suspicious | spoof) and the reason words
--      are computed by ONE immutable function desk.mailguard_decide and recomputed by a BEFORE INSERT trigger, so no caller and no direct insert can store a verdict the facts do not give.
--   2) TRUST RULE OF RFC 8601: results of a header that is not from OUR border MTA (authserv-id) are ignored: if trusted is false the table forces dmarc / spf / dkim = unknown and arc = none (a CHECK), the trusted list starts empty.
--   3) DMARC OF RFC 9989 (obsoletes RFC 7489): alignment words aligned_pass | aligned_fail | none | unknown only; the guard never rejects mail by itself (RFC 9989: receivers should not reject only because of p=reject), it shows a warning word.
--   4) UTS #39 (Unicode 17.0.0) FACTS: restriction level word per From domain, mixed-script flag, mixed-number flag, confusable-skeleton-equals-a-known-company-domain flag, and the same as counts for link hosts. The skeleton itself is never stored or shown.
--   5) PRIVACY: remote and tracking image counts are stored (the screen shows them blocked), no URL, no address, no host, no message id: only the SHA-256 of the message id (64 hex) is a key. OWASP Logging: ids and closed words only.
--   6) APPEND-ONLY + HASH-CHAINED: every verdict is also one line of the desk ledger (kind mailguard.verdict, mailguard.refused); update, delete, truncate refused; forced RLS with a deny-all policy; REVOKE PUBLIC.
--   7) SELF-AUDIT: desk.mailguard_audit() counts every violated invariant from the real rows (zero is data); read only.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 append-only table, forced RLS (deny-all policy), IMMUTABLE decision function + recompute trigger, SECURITY DEFINER doors with pinned search_path and statement / lock timeouts, closed outcome words, idempotent writer (advisory lock per message), hash-chained ledger lines, selftest that rolls back.
-- SCHEMA-FIRST: read before writing: AD07 (desk.fadm_case: ref, queue, thread_id, status; desk.fadm_case_event append-only), AD32 (desk.fadm_resolve_attempt + desk.fadm_resolve_log: the idempotent writer pattern copied here, advisory lock per request, one ledger line per attempt), AD01/AD02 (desk.fadm_ledger hash chain, desk.fadm_audit(actor, kind, detail) returns void, desk.fadm_ledger_kind closed list with severity), AD36 (desk.ident_active(uuid)), AD38 (reader pattern: STABLE SECURITY DEFINER, active staff only, no ledger line for a read, bounded input).
-- ADVANCE-RESEARCH: [1m] B11 (29 Nov 2026 web search; docs/claude/anexomail-command-center/admin-desk/D6-B11-SPOOF-LINK-GUARD-RESEARCH-LIST-29NOV.md): (1) RFC 9989 DMARC (May 2026, obsoletes RFC 7489 and RFC 9091): aligned DKIM/SPF identifiers, Tree Walk, receivers should not reject only on p=reject; (2) RFC 8601 Authentication-Results: trust only the own authserv-id, trusted list starts empty, unknown methods and result codes ignored; (3) RFC 8617 ARC: instances 1..50, a failed chain is treated as no chain; (4) Unicode UTS #39 17.0.0 revision 31: skeleton, restriction levels, mixed-script, mixed-number, whole-script check against the TLD; (5) tracker and link guard practice (Privacy International, Mimecast, Proton): block remote images by default, show the real destination, links carry trackers too.
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/TENANT-IDENTITY-CONSENT-DECISION-24NOV.md (identity facts come from the database, never from the caller) and the contract block of docs/claude/tech-contracts/CURRENT.md (B11).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD42-check.sql
-- WHAT IT ADDS: desk.fadm_mailguard_verdict, desk.mailguard_decide(...), desk.mailguard_record(case_ref, msg_ref, facts jsonb) -> closed word, desk.mailguard_for_case(actor, case_ref), desk.mailguard_audit(), ledger kinds mailguard.verdict and mailguard.refused.
-- WHO MAY READ: any ACTIVE staff person (the case card shows the warning to agents). Nobody else gets a row.
-- HONEST LIMITS: the database does not parse mail or URLs (that is the Rust guard, F2) and cannot know whether the facts are true; it guarantees the verdict follows the facts, that nothing is rewritten, and that every verdict is on the chain. The case screen is F3.

-- 0) PREFLIGHT -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DO $pf$ DECLARE miss text[] := ARRAY[]::text[];
BEGIN
  IF to_regclass('desk.fadm_case') IS NULL THEN miss := array_append(miss, 'AD07 desk.fadm_case'::text); END IF;
  IF to_regclass('desk.fadm_ledger_kind') IS NULL THEN miss := array_append(miss, 'AD02 desk.fadm_ledger_kind'::text); END IF;
  IF to_regprocedure('desk.fadm_audit(uuid,text,jsonb)') IS NULL THEN miss := array_append(miss, 'AD02 desk.fadm_audit'::text); END IF;
  IF to_regprocedure('desk.ident_active(uuid)') IS NULL THEN miss := array_append(miss, 'AD36 desk.ident_active'::text); END IF;
  IF cardinality(miss) > 0 THEN RAISE EXCEPTION 'AD42 needs AD01..AD41 first, missing: %', array_to_string(miss, ', ') USING ERRCODE = 'P0BA0'; END IF;
END $pf$;

-- A) ledger kinds ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('mailguard.verdict', 'info', 'B11: the spoof and link guard stored a verdict for one inbound message (closed words and counts, never an address, host or URL)'),
  ('mailguard.refused', 'notice', 'B11: a guard report was refused (closed reason word); nothing was stored')
ON CONFLICT (kind) DO NOTHING;

-- B) the table ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_mailguard_verdict (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  case_id       uuid NOT NULL REFERENCES desk.fadm_case(id),
  msg_ref       text NOT NULL CHECK (msg_ref ~ '^[0-9a-f]{64}$'),
  at            timestamptz NOT NULL DEFAULT clock_timestamp(),
  trusted       boolean NOT NULL,
  dmarc         text NOT NULL CHECK (dmarc IN ('aligned_pass', 'aligned_fail', 'none', 'unknown')),
  spf           text NOT NULL CHECK (spf IN ('pass', 'fail', 'none', 'unknown')),
  dkim          text NOT NULL CHECK (dkim IN ('pass', 'fail', 'none', 'unknown')),
  arc           text NOT NULL CHECK (arc IN ('pass', 'fail', 'none')),
  from_level    text NOT NULL CHECK (from_level IN ('ascii', 'single', 'highly', 'moderately', 'minimally', 'unrestricted')),
  from_mixed    boolean NOT NULL,
  from_confusable boolean NOT NULL,
  links         integer NOT NULL CHECK (links BETWEEN 0 AND 500),
  link_mixed    integer NOT NULL CHECK (link_mixed BETWEEN 0 AND 500),
  link_confusable integer NOT NULL CHECK (link_confusable BETWEEN 0 AND 500),
  link_userinfo integer NOT NULL CHECK (link_userinfo BETWEEN 0 AND 500),
  link_ip       integer NOT NULL CHECK (link_ip BETWEEN 0 AND 500),
  link_punycode integer NOT NULL CHECK (link_punycode BETWEEN 0 AND 500),
  link_wrapped  integer NOT NULL CHECK (link_wrapped BETWEEN 0 AND 500),
  link_http     integer NOT NULL CHECK (link_http BETWEEN 0 AND 500),
  images_remote integer NOT NULL CHECK (images_remote BETWEEN 0 AND 500),
  images_tracker integer NOT NULL CHECK (images_tracker BETWEEN 0 AND 500),
  verdict       text NOT NULL CHECK (verdict IN ('clean', 'caution', 'suspicious', 'spoof')),
  reasons       text[] NOT NULL CHECK (cardinality(reasons) <= 20),
  UNIQUE (case_id, msg_ref),
  CONSTRAINT mailguard_untrusted_is_unknown CHECK (trusted OR (dmarc = 'unknown' AND spf = 'unknown' AND dkim = 'unknown' AND arc = 'none')),   -- RFC 8601: a header that is not ours says nothing
  CONSTRAINT mailguard_link_counts_fit CHECK (link_mixed <= links AND link_confusable <= links AND link_userinfo <= links AND link_ip <= links AND link_punycode <= links AND link_wrapped <= links AND link_http <= links),
  CONSTRAINT mailguard_tracker_is_remote CHECK (images_tracker <= images_remote),
  CONSTRAINT mailguard_ascii_is_not_mixed CHECK (from_level <> 'ascii' OR NOT from_mixed)   -- an ASCII-only name can never be mixed-script; it CAN be a lookalike (paypa1.com), the most common spoof
);
CREATE INDEX IF NOT EXISTS fadm_mailguard_verdict_case ON desk.fadm_mailguard_verdict (case_id, at DESC);
ALTER TABLE desk.fadm_mailguard_verdict ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_mailguard_verdict FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_mailguard_verdict FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_mailguard_verdict' AND policyname = 'p_mailguard_none') THEN
    CREATE POLICY p_mailguard_none ON desk.fadm_mailguard_verdict FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;

-- C) the ONE decision function (the database decides) ------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.mailguard_decide(
  p_trusted boolean, p_dmarc text, p_spf text, p_dkim text, p_arc text, p_level text, p_from_mixed boolean, p_from_conf boolean,
  p_links integer, p_l_mixed integer, p_l_conf integer, p_l_user integer, p_l_ip integer, p_l_puny integer, p_l_http integer, p_img_tracker integer)
RETURNS TABLE (verdict text, reasons text[]) LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog AS $f$
DECLARE r text[] := ARRAY[]::text[]; v text := 'clean';
BEGIN
  IF NOT p_trusted THEN r := array_append(r, 'auth_untrusted'::text); END IF;
  IF p_dmarc = 'aligned_fail' THEN r := array_append(r, 'dmarc_fail'::text); ELSIF p_dmarc = 'none' THEN r := array_append(r, 'dmarc_none'::text); END IF;
  IF p_spf = 'fail' THEN r := array_append(r, 'spf_fail'::text); END IF;
  IF p_dkim = 'fail' THEN r := array_append(r, 'dkim_fail'::text); END IF;
  IF p_arc = 'fail' THEN r := array_append(r, 'arc_fail'::text); END IF;
  IF p_from_conf THEN r := array_append(r, 'from_lookalike'::text); END IF;
  IF p_from_mixed THEN r := array_append(r, 'from_mixed_script'::text); END IF;
  IF p_level = 'unrestricted' THEN r := array_append(r, 'from_unrestricted'::text); END IF;
  IF p_l_conf > 0 THEN r := array_append(r, 'link_lookalike'::text); END IF;
  IF p_l_mixed > 0 THEN r := array_append(r, 'link_mixed_script'::text); END IF;
  IF p_l_user > 0 THEN r := array_append(r, 'link_userinfo'::text); END IF;
  IF p_l_ip > 0 THEN r := array_append(r, 'link_ip'::text); END IF;
  IF p_l_puny > 0 THEN r := array_append(r, 'link_punycode'::text); END IF;
  IF p_l_http > 0 THEN r := array_append(r, 'link_http'::text); END IF;
  IF p_img_tracker > 0 THEN r := array_append(r, 'tracker_images'::text); END IF;
  -- caution: weak or missing proof, or a weak link
  IF NOT p_trusted OR p_dmarc IN ('none', 'unknown') OR p_spf = 'fail' OR p_dkim = 'fail' OR p_arc = 'fail' OR p_l_ip > 0 OR p_l_puny > 0 OR p_l_http > 0 THEN v := 'caution'; END IF;
  -- suspicious: a failed alignment, an odd From domain or a lookalike / userinfo link
  IF p_dmarc = 'aligned_fail' OR p_from_mixed OR p_level = 'unrestricted' OR p_l_conf > 0 OR p_l_mixed > 0 OR p_l_user > 0 THEN v := 'suspicious'; END IF;
  -- spoof: the From domain looks like a known company domain and the sender did not prove it, or a failed alignment on an odd domain
  IF (p_from_conf AND p_dmarc <> 'aligned_pass') OR (p_dmarc = 'aligned_fail' AND (p_from_mixed OR p_from_conf)) THEN v := 'spoof'; END IF;
  verdict := v; reasons := r;
  RETURN NEXT;
END $f$;
COMMENT ON FUNCTION desk.mailguard_decide(boolean, text, text, text, text, text, boolean, boolean, integer, integer, integer, integer, integer, integer, integer, integer) IS 'AD42: the ONLY place a verdict word is decided: clean | caution | suspicious | spoof plus closed reason words, from closed facts. Tracker images are a privacy word, never a danger word.';

-- D) append-only guard + recompute trigger ------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_mailguard_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
DECLARE d record;
BEGIN
  IF TG_OP IN ('UPDATE', 'DELETE', 'TRUNCATE') THEN RAISE EXCEPTION 'desk.fadm_mailguard_verdict is append-only (% refused): a verdict is history', TG_OP USING ERRCODE = 'insufficient_privilege'; END IF;
  SELECT * INTO d FROM desk.mailguard_decide(NEW.trusted, NEW.dmarc, NEW.spf, NEW.dkim, NEW.arc, NEW.from_level, NEW.from_mixed, NEW.from_confusable, NEW.links, NEW.link_mixed, NEW.link_confusable, NEW.link_userinfo, NEW.link_ip, NEW.link_punycode, NEW.link_http, NEW.images_tracker);
  IF NEW.verdict IS DISTINCT FROM d.verdict OR NEW.reasons IS DISTINCT FROM d.reasons THEN
    RAISE EXCEPTION 'a stored verdict must follow its facts (the database decides)' USING ERRCODE = 'check_violation';
  END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS fadm_mailguard_guard ON desk.fadm_mailguard_verdict;
CREATE TRIGGER fadm_mailguard_guard BEFORE INSERT OR UPDATE OR DELETE ON desk.fadm_mailguard_verdict FOR EACH ROW EXECUTE FUNCTION desk.fadm_mailguard_guard();
DROP TRIGGER IF EXISTS fadm_mailguard_guard_t ON desk.fadm_mailguard_verdict;
CREATE TRIGGER fadm_mailguard_guard_t BEFORE TRUNCATE ON desk.fadm_mailguard_verdict FOR EACH STATEMENT EXECUTE FUNCTION desk.fadm_mailguard_guard();

-- E) the writer door (idempotent per case + message) ----------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.mailguard_record(p_case text, p_msg text, p_facts jsonb) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE c record; k text; n integer; old record; d record; w text := NULL;
  f_tr boolean; f_dm text; f_sp text; f_dk text; f_arc text; f_lv text; f_fm boolean; f_fc boolean;
  i_l integer; i_lm integer; i_lc integer; i_lu integer; i_li integer; i_lp integer; i_lw integer; i_lh integer; i_ir integer; i_it integer;
  allowed text[] := ARRAY['trusted','dmarc','spf','dkim','arc','from_level','from_mixed','from_confusable','links','link_mixed','link_confusable','link_userinfo','link_ip','link_punycode','link_wrapped','link_http','images_remote','images_tracker'];
BEGIN
  SELECT * INTO c FROM desk.fadm_case WHERE ref = p_case;
  IF NOT FOUND THEN PERFORM desk.fadm_audit(NULL, 'mailguard.refused', jsonb_build_object('why', 'unknown_case')); RETURN 'unknown_case'; END IF;
  IF p_msg IS NULL OR p_msg !~ '^[0-9a-f]{64}$' OR p_facts IS NULL OR jsonb_typeof(p_facts) <> 'object' THEN w := 'bad_shape';
  ELSE
    n := 0; FOR k IN SELECT jsonb_object_keys(p_facts) LOOP n := n + 1; IF NOT (k = ANY (allowed)) THEN w := 'bad_shape'; END IF; END LOOP;
    IF n <> cardinality(allowed) THEN w := 'bad_shape'; END IF;
  END IF;
  IF w IS NULL THEN
    BEGIN
      f_tr := (p_facts ->> 'trusted')::boolean; f_dm := p_facts ->> 'dmarc'; f_sp := p_facts ->> 'spf'; f_dk := p_facts ->> 'dkim'; f_arc := p_facts ->> 'arc'; f_lv := p_facts ->> 'from_level';
      f_fm := (p_facts ->> 'from_mixed')::boolean; f_fc := (p_facts ->> 'from_confusable')::boolean;
      i_l := (p_facts ->> 'links')::integer; i_lm := (p_facts ->> 'link_mixed')::integer; i_lc := (p_facts ->> 'link_confusable')::integer; i_lu := (p_facts ->> 'link_userinfo')::integer;
      i_li := (p_facts ->> 'link_ip')::integer; i_lp := (p_facts ->> 'link_punycode')::integer; i_lw := (p_facts ->> 'link_wrapped')::integer; i_lh := (p_facts ->> 'link_http')::integer;
      i_ir := (p_facts ->> 'images_remote')::integer; i_it := (p_facts ->> 'images_tracker')::integer;
      IF jsonb_typeof(p_facts -> 'trusted') <> 'boolean' OR jsonb_typeof(p_facts -> 'from_mixed') <> 'boolean' OR jsonb_typeof(p_facts -> 'from_confusable') <> 'boolean' THEN w := 'bad_shape'; END IF;
      IF f_tr IS NULL OR f_fm IS NULL OR f_fc IS NULL OR i_l IS NULL OR i_lm IS NULL OR i_lc IS NULL OR i_lu IS NULL OR i_li IS NULL OR i_lp IS NULL OR i_lw IS NULL OR i_lh IS NULL OR i_ir IS NULL OR i_it IS NULL THEN w := 'bad_shape'; END IF;
    EXCEPTION WHEN OTHERS THEN w := 'bad_shape';
    END;
  END IF;
  IF w IS NULL THEN
    IF f_dm NOT IN ('aligned_pass', 'aligned_fail', 'none', 'unknown') OR f_sp NOT IN ('pass', 'fail', 'none', 'unknown') OR f_dk NOT IN ('pass', 'fail', 'none', 'unknown') OR f_arc NOT IN ('pass', 'fail', 'none')
       OR f_lv NOT IN ('ascii', 'single', 'highly', 'moderately', 'minimally', 'unrestricted') THEN w := 'bad_word'; END IF;
    IF w IS NULL AND (least(i_l, i_lm, i_lc, i_lu, i_li, i_lp, i_lw, i_lh, i_ir, i_it) < 0 OR greatest(i_l, i_ir) > 500) THEN w := 'bad_count'; END IF;
    IF w IS NULL AND (i_lm > i_l OR i_lc > i_l OR i_lu > i_l OR i_li > i_l OR i_lp > i_l OR i_lw > i_l OR i_lh > i_l OR i_it > i_ir) THEN w := 'bad_count'; END IF;
    IF w IS NULL AND NOT f_tr AND NOT (f_dm = 'unknown' AND f_sp = 'unknown' AND f_dk = 'unknown' AND f_arc = 'none') THEN w := 'untrusted_claims'; END IF;
    IF w IS NULL AND f_lv = 'ascii' AND f_fm THEN w := 'bad_word'; END IF;
  END IF;
  IF w IS NOT NULL THEN PERFORM desk.fadm_audit(NULL, 'mailguard.refused', jsonb_build_object('case', p_case, 'why', w)); RETURN w; END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.mailguard_record:' || c.id::text || ':' || p_msg, 42));   -- two reports of one message wait for each other
  SELECT * INTO d FROM desk.mailguard_decide(f_tr, f_dm, f_sp, f_dk, f_arc, f_lv, f_fm, f_fc, i_l, i_lm, i_lc, i_lu, i_li, i_lp, i_lh, i_it);
  SELECT * INTO old FROM desk.fadm_mailguard_verdict WHERE case_id = c.id AND msg_ref = p_msg;
  IF FOUND THEN
    IF (old.trusted, old.dmarc, old.spf, old.dkim, old.arc, old.from_level, old.from_mixed, old.from_confusable, old.links, old.link_mixed, old.link_confusable, old.link_userinfo, old.link_ip, old.link_punycode, old.link_wrapped, old.link_http, old.images_remote, old.images_tracker)
       IS NOT DISTINCT FROM (f_tr, f_dm, f_sp, f_dk, f_arc, f_lv, f_fm, f_fc, i_l, i_lm, i_lc, i_lu, i_li, i_lp, i_lw, i_lh, i_ir, i_it) THEN RETURN 'duplicate'; END IF;   -- the same report again writes nothing
    PERFORM desk.fadm_audit(NULL, 'mailguard.refused', jsonb_build_object('case', p_case, 'why', 'msg_reused'));
    RETURN 'msg_reused';
  END IF;
  PERFORM desk.fadm_audit(NULL, 'mailguard.verdict', jsonb_build_object('case', p_case, 'msg', p_msg, 'verdict', d.verdict, 'reasons', to_jsonb(d.reasons)));
  INSERT INTO desk.fadm_mailguard_verdict (case_id, msg_ref, trusted, dmarc, spf, dkim, arc, from_level, from_mixed, from_confusable, links, link_mixed, link_confusable, link_userinfo, link_ip, link_punycode, link_wrapped, link_http, images_remote, images_tracker, verdict, reasons)
  VALUES (c.id, p_msg, f_tr, f_dm, f_sp, f_dk, f_arc, f_lv, f_fm, f_fc, i_l, i_lm, i_lc, i_lu, i_li, i_lp, i_lw, i_lh, i_ir, i_it, d.verdict, d.reasons);
  RETURN 'ok';
END $f$;
COMMENT ON FUNCTION desk.mailguard_record(text, text, jsonb) IS 'AD42: the ONLY writer of a spoof / link verdict. Closed facts in (18 keys, all required), one closed word out: ok | duplicate | unknown_case | bad_shape | bad_word | bad_count | untrusted_claims | msg_reused. The verdict is decided here, every verdict is a ledger line.';

-- F) the reader (active staff only, bounded, writes nothing) ---------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.mailguard_for_case(p_actor uuid, p_case text)
RETURNS TABLE (msg_ref text, at timestamptz, verdict text, reasons text[], trusted boolean, dmarc text, spf text, dkim text, arc text, from_level text, links integer, link_wrapped integer, images_remote integer, images_tracker integer)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
  SELECT v.msg_ref, v.at, v.verdict, v.reasons, v.trusted, v.dmarc, v.spf, v.dkim, v.arc, v.from_level, v.links, v.link_wrapped, v.images_remote, v.images_tracker
  FROM desk.fadm_case c JOIN desk.fadm_mailguard_verdict v ON v.case_id = c.id
  WHERE c.ref = p_case AND desk.ident_active(p_actor)
  ORDER BY v.at DESC, v.msg_ref LIMIT 200
$f$;
COMMENT ON FUNCTION desk.mailguard_for_case(uuid, text) IS 'AD42: the newest 200 verdicts of one case for an ACTIVE staff person; closed words and counts only (no URL, host, address or message id text); a read writes no ledger line.';

-- G) the self-audit (read only; zero is data) -----------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.mailguard_audit() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
  SELECT jsonb_build_object(
    'rows', (SELECT count(*) FROM desk.fadm_mailguard_verdict),
    'verdict_mismatch', (SELECT count(*) FROM desk.fadm_mailguard_verdict v, LATERAL desk.mailguard_decide(v.trusted, v.dmarc, v.spf, v.dkim, v.arc, v.from_level, v.from_mixed, v.from_confusable, v.links, v.link_mixed, v.link_confusable, v.link_userinfo, v.link_ip, v.link_punycode, v.link_http, v.images_tracker) d WHERE d.verdict <> v.verdict OR d.reasons <> v.reasons),
    'no_ledger_line', (SELECT count(*) FROM desk.fadm_mailguard_verdict v WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind = 'mailguard.verdict' AND l.detail ->> 'msg' = v.msg_ref AND l.detail ->> 'verdict' = v.verdict)),
    'untrusted_with_claims', (SELECT count(*) FROM desk.fadm_mailguard_verdict v WHERE NOT v.trusted AND (v.dmarc <> 'unknown' OR v.spf <> 'unknown' OR v.dkim <> 'unknown' OR v.arc <> 'none')),
    'spoof_without_reason', (SELECT count(*) FROM desk.fadm_mailguard_verdict v WHERE v.verdict = 'spoof' AND NOT (v.reasons && ARRAY['from_lookalike', 'dmarc_fail'])))
$f$;
COMMENT ON FUNCTION desk.mailguard_audit() IS 'AD42: counts every violated invariant from the real rows; every number except rows must be 0.';

REVOKE ALL ON FUNCTION desk.mailguard_decide(boolean, text, text, text, text, text, boolean, boolean, integer, integer, integer, integer, integer, integer, integer, integer), desk.fadm_mailguard_guard(), desk.mailguard_record(text, text, jsonb), desk.mailguard_for_case(uuid, text), desk.mailguard_audit() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  GRANT EXECUTE ON FUNCTION desk.mailguard_record(text, text, jsonb), desk.mailguard_for_case(uuid, text), desk.mailguard_audit() TO desk_app;
END IF; END $g$;

-- SELFTEST (rolls back; success is the exception P0BA4) -------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad42_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD42 selftest: %', msg USING ERRCODE = 'P0BA3'; END IF; END $f$;
CREATE FUNCTION pg_temp.ad42_facts(p_over jsonb) RETURNS jsonb LANGUAGE sql AS $f$
  SELECT jsonb_build_object('trusted', true, 'dmarc', 'aligned_pass', 'spf', 'pass', 'dkim', 'pass', 'arc', 'none', 'from_level', 'ascii', 'from_mixed', false, 'from_confusable', false,
    'links', 3, 'link_mixed', 0, 'link_confusable', 0, 'link_userinfo', 0, 'link_ip', 0, 'link_punycode', 0, 'link_wrapped', 0, 'link_http', 0, 'images_remote', 2, 'images_tracker', 1) || COALESCE(p_over, '{}'::jsonb) $f$;
DO $$
DECLARE sfx text := substr(md5(random()::text), 1, 8); adr text; a1 uuid; cref text; cref2 text; m1 text := encode(sha256(convert_to('m1' || sfx, 'UTF8')), 'hex'); m2 text := encode(sha256(convert_to('m2' || sfx, 'UTF8')), 'hex');
  m text; res text; r record; s0 bigint; n1 bigint; n2 bigint; au jsonb; i integer; ok boolean;
BEGIN
  SELECT local_part INTO adr FROM desk.fadm_address LIMIT 1;
  PERFORM pg_temp.ad42_ok(adr IS NOT NULL, 'a mailbox address exists to hang a test case on');
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a42a-' || sfx || '@selftest.invalid', 'AD42 A', 'agent', NULL, true, 'UTC') RETURNING id INTO a1;
  INSERT INTO desk.fadm_case (queue, address, thread_id, subject) VALUES ('support', adr, 'thr-ad42a-' || sfx, 'AD42 case a') RETURNING ref INTO cref;
  INSERT INTO desk.fadm_case (queue, address, thread_id, subject) VALUES ('support', adr, 'thr-ad42b-' || sfx, 'AD42 case b') RETURNING ref INTO cref2;
  -- the decision function, rule by rule
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.mailguard_decide(true,'aligned_pass','pass','pass','none','ascii',false,false,3,0,0,0,0,0,0,1)) = 'clean', 'a fully proven plain message is clean (a tracker image alone is not a danger)');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.mailguard_decide(true,'none','pass','pass','none','ascii',false,false,0,0,0,0,0,0,0,0)) = 'caution', 'no DMARC result is caution');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.mailguard_decide(false,'unknown','unknown','unknown','none','ascii',false,false,0,0,0,0,0,0,0,0)) = 'caution', 'an untrusted header is caution');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.mailguard_decide(true,'aligned_pass','fail','pass','none','ascii',false,false,0,0,0,0,0,0,0,0)) = 'caution', 'an SPF fail is caution');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.mailguard_decide(true,'aligned_pass','pass','pass','none','ascii',false,false,2,0,0,0,1,0,0,0)) = 'caution', 'an IP-literal link is caution');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.mailguard_decide(true,'aligned_pass','pass','pass','none','ascii',false,false,2,0,0,0,0,0,1,0)) = 'caution', 'an http link is caution');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.mailguard_decide(true,'aligned_fail','pass','pass','none','ascii',false,false,0,0,0,0,0,0,0,0)) = 'suspicious', 'a failed alignment is suspicious');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.mailguard_decide(true,'aligned_pass','pass','pass','none','single',false,false,2,0,0,1,0,0,0,0)) = 'suspicious', 'a user-info link (a@b trick) is suspicious');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.mailguard_decide(true,'aligned_pass','pass','pass','none','single',false,false,2,0,1,0,0,0,0,0)) = 'suspicious', 'a lookalike link host is suspicious');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.mailguard_decide(true,'aligned_pass','pass','pass','none','unrestricted',true,false,0,0,0,0,0,0,0,0)) = 'suspicious', 'an unrestricted mixed-script From domain is suspicious');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.mailguard_decide(true,'none','pass','pass','none','single',false,true,0,0,0,0,0,0,0,0)) = 'spoof', 'a lookalike From domain without proof is spoof');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.mailguard_decide(true,'aligned_pass','pass','pass','none','single',false,true,0,0,0,0,0,0,0,0)) <> 'spoof', 'a lookalike that proves its own domain (aligned pass) is not called spoof');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.mailguard_decide(true,'aligned_fail','fail','fail','fail','single',true,false,0,0,0,0,0,0,0,0)) = 'spoof', 'a failed alignment on a mixed-script From domain is spoof');
  PERFORM pg_temp.ad42_ok((SELECT 'tracker_images' = ANY (reasons) FROM desk.mailguard_decide(true,'aligned_pass','pass','pass','none','ascii',false,false,0,0,0,0,0,0,0,2)), 'a tracker image is a reason word');
  -- the writer door: good report
  s0 := (SELECT coalesce(max(seq), 0) FROM desk.fadm_ledger);
  res := desk.mailguard_record(cref, m1, pg_temp.ad42_facts(NULL)); PERFORM pg_temp.ad42_ok(res = 'ok', 'a good report is stored: ' || res);
  PERFORM pg_temp.ad42_ok((SELECT count(*) FROM desk.fadm_ledger WHERE seq > s0 AND kind = 'mailguard.verdict' AND detail ->> 'msg' = m1) = 1, 'one ledger line for the verdict');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m1, pg_temp.ad42_facts(NULL)) = 'duplicate', 'the same report again is a duplicate and writes nothing');
  PERFORM pg_temp.ad42_ok((SELECT count(*) FROM desk.fadm_ledger WHERE seq > s0 AND kind = 'mailguard.verdict' AND detail ->> 'msg' = m1) = 1, 'a duplicate adds no ledger line');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m1, pg_temp.ad42_facts('{"dmarc":"aligned_fail"}')) = 'msg_reused', 'the same message id with other facts is refused (history is never rewritten)');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref2, m1, pg_temp.ad42_facts(NULL)) = 'ok', 'the same message id in another case is its own row');
  -- refusals, each closed word
  PERFORM pg_temp.ad42_ok(desk.mailguard_record('C-NOPE99', m2, pg_temp.ad42_facts(NULL)) = 'unknown_case', 'unknown case');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, 'not-a-hash', pg_temp.ad42_facts(NULL)) = 'bad_shape', 'a message key that is not 64 hex is refused');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m2, NULL) = 'bad_shape' AND desk.mailguard_record(cref, m2, '[]'::jsonb) = 'bad_shape', 'null or non-object facts are refused');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m2, pg_temp.ad42_facts('{"extra":1}')) = 'bad_shape', 'an extra key is refused (no URL or address can ride along)');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m2, pg_temp.ad42_facts(NULL) - 'arc') = 'bad_shape', 'a missing key is refused');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m2, pg_temp.ad42_facts('{"trusted":"yes"}')) = 'bad_shape', 'a wrong type is refused');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m2, pg_temp.ad42_facts('{"links":"many"}')) = 'bad_shape', 'a non-number count is refused');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m2, pg_temp.ad42_facts('{"dmarc":"pass"}')) = 'bad_word', 'a word outside the closed list is refused');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m2, pg_temp.ad42_facts('{"links":501,"images_remote":1}')) = 'bad_count', 'more than 500 links is refused');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m2, pg_temp.ad42_facts('{"link_ip":4}')) = 'bad_count', 'more IP links than links is refused');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m2, pg_temp.ad42_facts('{"images_tracker":3}')) = 'bad_count', 'more tracker images than remote images is refused');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m2, pg_temp.ad42_facts('{"links":-1}')) = 'bad_count', 'a negative count is refused');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m2, pg_temp.ad42_facts('{"trusted":false}')) = 'untrusted_claims', 'a header that is not ours may not carry results (RFC 8601)');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m2, pg_temp.ad42_facts('{"trusted":false,"dmarc":"unknown","spf":"unknown","dkim":"unknown","arc":"none"}')) = 'ok', 'an untrusted header with no claims is stored (as caution)');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.fadm_mailguard_verdict WHERE case_id = (SELECT id FROM desk.fadm_case WHERE ref = cref) AND msg_ref = m2) = 'caution', 'the untrusted message is caution');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, encode(sha256('x1'::bytea), 'hex'), pg_temp.ad42_facts('{"from_level":"ascii","from_mixed":true}')) = 'bad_word', 'an ASCII-only From domain can not be mixed-script');
  PERFORM pg_temp.ad42_ok((SELECT count(*) FROM desk.fadm_ledger WHERE seq > s0 AND kind = 'mailguard.refused') >= 12, 'every refusal is a ledger line');
  -- an ASCII lookalike (paypa1.com style) is stored and decided spoof when the sender proves nothing
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, encode(sha256('ascii-lookalike'::bytea), 'hex'), pg_temp.ad42_facts('{"dmarc":"none","from_confusable":true}')) = 'ok', 'an ASCII lookalike From domain is accepted');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.fadm_mailguard_verdict WHERE msg_ref = encode(sha256('ascii-lookalike'::bytea), 'hex') AND case_id = (SELECT id FROM desk.fadm_case WHERE ref = cref)) = 'spoof', 'the ASCII lookalike without proof is spoof');
  -- a spoof is recorded as spoof
  m := encode(sha256('spoof1'::bytea), 'hex');
  PERFORM pg_temp.ad42_ok(desk.mailguard_record(cref, m, pg_temp.ad42_facts('{"dmarc":"aligned_fail","from_level":"single","from_confusable":true,"links":5,"link_confusable":2}')) = 'ok', 'a spoof report is stored');
  PERFORM pg_temp.ad42_ok((SELECT verdict FROM desk.fadm_mailguard_verdict WHERE msg_ref = m AND case_id = (SELECT id FROM desk.fadm_case WHERE ref = cref)) = 'spoof', 'the database decided spoof');
  -- no caller can store a lying verdict, rewrite, delete or truncate
  ok := false; BEGIN INSERT INTO desk.fadm_mailguard_verdict (case_id, msg_ref, trusted, dmarc, spf, dkim, arc, from_level, from_mixed, from_confusable, links, link_mixed, link_confusable, link_userinfo, link_ip, link_punycode, link_wrapped, link_http, images_remote, images_tracker, verdict, reasons)
    VALUES ((SELECT id FROM desk.fadm_case WHERE ref = cref), encode(sha256('liar'::bytea), 'hex'), true, 'aligned_fail', 'fail', 'fail', 'none', 'single', true, true, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 'clean', ARRAY[]::text[]);
  EXCEPTION WHEN check_violation THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad42_ok(ok, 'a direct insert of a verdict the facts do not give is refused');
  ok := false; BEGIN UPDATE desk.fadm_mailguard_verdict SET verdict = 'clean'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad42_ok(ok, 'update refused');
  ok := false; BEGIN DELETE FROM desk.fadm_mailguard_verdict; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad42_ok(ok, 'delete refused');
  ok := false; BEGIN TRUNCATE desk.fadm_mailguard_verdict; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad42_ok(ok, 'truncate refused');
  -- the reader
  PERFORM pg_temp.ad42_ok((SELECT count(*) FROM desk.mailguard_for_case(NULL, cref)) = 0 AND (SELECT count(*) FROM desk.mailguard_for_case(gen_random_uuid(), cref)) = 0, 'no actor or an unknown person gets no row');
  PERFORM pg_temp.ad42_ok((SELECT count(*) FROM desk.mailguard_for_case(a1, cref)) = 4, 'an active person reads the case verdicts: ' || (SELECT count(*) FROM desk.mailguard_for_case(a1, cref))::text);
  PERFORM pg_temp.ad42_ok((SELECT count(*) FROM desk.mailguard_for_case(a1, 'C-NOPE99')) = 0, 'an unknown case has no rows');
  SELECT count(*) INTO n1 FROM desk.fadm_ledger; PERFORM count(*) FROM desk.mailguard_for_case(a1, cref); SELECT count(*) INTO n2 FROM desk.fadm_ledger; PERFORM pg_temp.ad42_ok(n1 = n2, 'a read writes no ledger line');
  -- the self-audit and the chain
  au := desk.mailguard_audit();
  PERFORM pg_temp.ad42_ok((au ->> 'verdict_mismatch')::int = 0 AND (au ->> 'no_ledger_line')::int = 0 AND (au ->> 'untrusted_with_claims')::int = 0 AND (au ->> 'spoof_without_reason')::int = 0, 'the self-audit finds no violation: ' || au::text);
  PERFORM pg_temp.ad42_ok(desk.fadm_ledger_verify(), 'the ledger chain still verifies');
  -- grants
  PERFORM pg_temp.ad42_ok(NOT has_function_privilege('public', 'desk.mailguard_record(text,text,jsonb)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.mailguard_for_case(uuid,text)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.mailguard_audit()', 'EXECUTE'), 'PUBLIC can run none of the doors');
  PERFORM pg_temp.ad42_ok(NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR (has_function_privilege('desk_app', 'desk.mailguard_record(text,text,jsonb)', 'EXECUTE') AND NOT has_table_privilege('desk_app', 'desk.fadm_mailguard_verdict', 'SELECT')), 'the app role has the doors and no direct table right');
  RAISE EXCEPTION 'AD42 selftest passed, rolling back' USING ERRCODE = 'P0BA4';
EXCEPTION WHEN SQLSTATE 'P0BA4' THEN RAISE NOTICE 'AD42 selftest: ALL RULES PASSED (rows rolled back)';
END $$;
