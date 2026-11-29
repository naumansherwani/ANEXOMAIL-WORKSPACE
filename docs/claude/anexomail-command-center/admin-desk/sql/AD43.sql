-- AD43 (phase 1m, card B11-M step F1: THE DESK INBOUND MAIL DOOR, the real caller of the spoof guard), 30 Nov 2026 PKT. It carries AD42 (guard verdicts), AD07 (cases, fadm_case_ingest) and AD05 (fadm_route_inbound) forward.
-- ======================================================================================================================================================================================================
-- AD43 = AD01..AD42 CARRIED FORWARD. Nothing existing is dropped: AD42's old decision function stays (its CHECK names it); AD43 adds a second decision function, replaces the AD42 trigger / writer / audit bodies IN PLACE
-- (same names, same grants) and adds the inbound table, the ingest door, the signed-receipt door and an audit.
-- HOW AD43 ADVANCES IT:
--   1) ONE TRANSACTION, ONE DOOR: desk.mail_ingest = route (AD05) + case ingest (AD07) + guard verdict (AD42) + inbound row + ledger line, all or nothing. The Rust LMTP server answers 250 only AFTER this transaction committed (RFC 2033: a 2xx
--      means the server owns the message); any error rolls back and the MTA retries (451).
--   2) IDEMPOTENT: the same message key to the same address again changes nothing and returns the first answer (an MTA retry after a lost 250 never makes a second case).
--   3) QUARANTINE, NOT BOUNCE: an infected message (clamd said FOUND) makes NO case and no staff-visible subject; only a closed ledger line and a counted row (no backscatter to a forged sender).
--   4) HYBRID AUTHENTICATION (Rule 52 M): the guard takes the border MTA's Authentication-Results (RFC 8601) AND an independent DKIM verification; a disagreement is the reason word auth_disagree and the verdict is at least caution.
--      The AD42 tables, trigger and writer are extended in place for that one word (a column with a CHECK that only a trusted header can disagree).
--   5) SIGNED RECEIPT (Rule 52 S): the Rust door signs (Ed25519, the Desk's own signer) a receipt over the outcome and hands the signature to desk.mail_receipt_store, one row per message, a ledger line each; the audit counts messages
--      without a receipt after 10 minutes. The database stores and chains the signature; the key and the verification are Rust (honest limit).
--   6) PRIVACY (OWASP Logging): no address, no subject text, no body in the ledger or the inbound table; the case subject (needed by staff) lives only in AD07's case row, cleaned of control characters and cut to 200.
--   7) SELF-AUDIT: desk.mail_inbound_audit() counts every violated invariant from the real rows (zero is data); read only.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 append-only tables, forced RLS (deny-all), SECURITY DEFINER doors with pinned search_path + statement / lock timeouts, advisory locks per message, composite uniqueness for idempotency, closed outcome words, hash-chained ledger lines, IMMUTABLE decision function, selftest that rolls back.
-- SCHEMA-FIRST: read before writing: AD05 (desk.fadm_address local_part PK, kind, visibility; desk.fadm_route_inbound(local) -> queue, label, deliver_to, restricted), AD07 (desk.fadm_case, desk.fadm_case_ingest(address, thread, subject, company_ref, priority) -> uuid, idempotent per address + thread; thread_id 6..200 chars, no space), AD42 (desk.fadm_mailguard_verdict, mailguard_decide 16 args, fadm_mailguard_guard trigger, mailguard_record(case_ref, msg_key, facts jsonb) with 18 closed keys, mailguard_audit), AD01/AD02 (desk.fadm_audit(actor, kind, detail) -> void, desk.fadm_ledger_kind).
-- ADVANCE-RESEARCH: [1m] B11-M (30 Nov 2026 web search; docs/claude/anexomail-command-center/admin-desk/D6-B11M-INBOUND-MAIL-DOOR-RESEARCH-LIST-30NOV.md): (1) RFC 2033 LMTP: one reply per accepted recipient, 2xx = the server owns the message, no queueing, a temporary failure is retried by the client; (2) Postfix lmtp transport for chosen addresses only; (3) mail-parser, clamd INSTREAM (OK / FOUND / size limit); (4) hybrid verification with mail-auth against the border MTA's own Authentication-Results (RFC 8601, RFC 9989).
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/TENANT-IDENTITY-CONSENT-DECISION-24NOV.md (the company of a mail is resolved later by the Control Plane, T3; this door sets no company).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD43-check.sql
-- WHAT IT ADDS: column fadm_mailguard_verdict.auth_disagree, desk.mailguard_decide2(...), tables desk.fadm_inbound_message and desk.fadm_inbound_receipt, doors desk.mail_ingest(...) and desk.mail_receipt_store(...), desk.mail_inbound_audit(), four ledger kinds.
-- WHO MAY RUN IT: the Desk app role only (the Rust LMTP server on a Unix socket, peer uid = Postfix). No staff screen calls it.
-- HONEST LIMITS: the database cannot know that a scan or a signature is real; it makes sure that nothing is stored without one, that nothing is stored twice, and that every step is on the chain. SPF is not checked at the LMTP hop (no client IP): it stays the border MTA's word.

-- 0) PREFLIGHT -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
DO $pf$ DECLARE miss text[] := ARRAY[]::text[];
BEGIN
  IF to_regclass('desk.fadm_mailguard_verdict') IS NULL THEN miss := array_append(miss, 'AD42 desk.fadm_mailguard_verdict'::text); END IF;
  IF to_regprocedure('desk.mailguard_record(text,text,jsonb)') IS NULL THEN miss := array_append(miss, 'AD42 desk.mailguard_record'::text); END IF;
  IF to_regprocedure('desk.fadm_case_ingest(text,text,text,text,boolean)') IS NULL THEN miss := array_append(miss, 'AD07 desk.fadm_case_ingest'::text); END IF;
  IF to_regprocedure('desk.fadm_route_inbound(text)') IS NULL THEN miss := array_append(miss, 'AD05 desk.fadm_route_inbound'::text); END IF;
  IF cardinality(miss) > 0 THEN RAISE EXCEPTION 'AD43 needs AD01..AD42 first, missing: %', array_to_string(miss, ', ') USING ERRCODE = 'P0BA0'; END IF;
END $pf$;

-- A) ledger kinds ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('mail.ingested', 'info', 'B11-M: one inbound message became (or joined) a case with a guard verdict; ids, counts and closed words only'),
  ('mail.quarantined', 'notice', 'B11-M: the scanner found a signature in an inbound message; no case was made, nothing staff can read was stored'),
  ('mail.refused', 'notice', 'B11-M: an inbound hand-over was refused (closed reason word); nothing was stored'),
  ('mail.receipt', 'info', 'B11-M: the signed receipt of one inbound message was stored (signature and key id only)')
ON CONFLICT (kind) DO NOTHING;

-- B) the AD42 guard learns the hybrid word (extended in place) ------------------------------------------------------------------------------------------------------------------------------------------
ALTER TABLE desk.fadm_mailguard_verdict ADD COLUMN IF NOT EXISTS auth_disagree boolean NOT NULL DEFAULT false;
DO $c$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_mailguard_verdict'::regclass AND conname = 'mailguard_disagree_needs_trust') THEN
    ALTER TABLE desk.fadm_mailguard_verdict ADD CONSTRAINT mailguard_disagree_needs_trust CHECK (NOT auth_disagree OR trusted);   -- only a trusted border header can disagree with our own check
  END IF;
END $c$;

CREATE OR REPLACE FUNCTION desk.mailguard_decide2(
  p_trusted boolean, p_dmarc text, p_spf text, p_dkim text, p_arc text, p_level text, p_from_mixed boolean, p_from_conf boolean,
  p_links integer, p_l_mixed integer, p_l_conf integer, p_l_user integer, p_l_ip integer, p_l_puny integer, p_l_http integer, p_img_tracker integer, p_disagree boolean)
RETURNS TABLE (verdict text, reasons text[]) LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog, desk AS $f$
DECLARE d record; r text[]; v text;
BEGIN
  SELECT * INTO d FROM desk.mailguard_decide(p_trusted, p_dmarc, p_spf, p_dkim, p_arc, p_level, p_from_mixed, p_from_conf, p_links, p_l_mixed, p_l_conf, p_l_user, p_l_ip, p_l_puny, p_l_http, p_img_tracker);
  r := d.reasons; v := d.verdict;
  IF p_disagree THEN
    r := array_append(r, 'auth_disagree'::text);
    IF v = 'clean' THEN v := 'caution'; END IF;   -- two checks that disagree are never "clean"; a worse verdict stays as it is
  END IF;
  verdict := v; reasons := r; RETURN NEXT;
END $f$;
COMMENT ON FUNCTION desk.mailguard_decide2(boolean, text, text, text, text, text, boolean, boolean, integer, integer, integer, integer, integer, integer, integer, integer, boolean) IS 'AD43: AD42 decision plus the hybrid word: the border MTA and our own DKIM check disagree = reason auth_disagree and at least caution.';

CREATE OR REPLACE FUNCTION desk.fadm_mailguard_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, desk AS $f$
DECLARE d record;
BEGIN
  IF TG_OP IN ('UPDATE', 'DELETE', 'TRUNCATE') THEN RAISE EXCEPTION 'desk.fadm_mailguard_verdict is append-only (% refused): a verdict is history', TG_OP USING ERRCODE = 'insufficient_privilege'; END IF;
  SELECT * INTO d FROM desk.mailguard_decide2(NEW.trusted, NEW.dmarc, NEW.spf, NEW.dkim, NEW.arc, NEW.from_level, NEW.from_mixed, NEW.from_confusable, NEW.links, NEW.link_mixed, NEW.link_confusable, NEW.link_userinfo, NEW.link_ip, NEW.link_punycode, NEW.link_http, NEW.images_tracker, NEW.auth_disagree);
  IF NEW.verdict IS DISTINCT FROM d.verdict OR NEW.reasons IS DISTINCT FROM d.reasons THEN
    RAISE EXCEPTION 'a stored verdict must follow its facts (the database decides)' USING ERRCODE = 'check_violation';
  END IF;
  RETURN NEW;
END $f$;

CREATE OR REPLACE FUNCTION desk.mailguard_record(p_case text, p_msg text, p_facts jsonb) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE c record; k text; n integer; old record; d record; w text := NULL; f_dis boolean := false;
  f_tr boolean; f_dm text; f_sp text; f_dk text; f_arc text; f_lv text; f_fm boolean; f_fc boolean;
  i_l integer; i_lm integer; i_lc integer; i_lu integer; i_li integer; i_lp integer; i_lw integer; i_lh integer; i_ir integer; i_it integer;
  allowed text[] := ARRAY['trusted','dmarc','spf','dkim','arc','from_level','from_mixed','from_confusable','links','link_mixed','link_confusable','link_userinfo','link_ip','link_punycode','link_wrapped','link_http','images_remote','images_tracker','auth_disagree'];
BEGIN
  SELECT * INTO c FROM desk.fadm_case WHERE ref = p_case;
  IF NOT FOUND THEN PERFORM desk.fadm_audit(NULL, 'mailguard.refused', jsonb_build_object('why', 'unknown_case')); RETURN 'unknown_case'; END IF;
  IF p_msg IS NULL OR p_msg !~ '^[0-9a-f]{64}$' OR p_facts IS NULL OR jsonb_typeof(p_facts) <> 'object' THEN w := 'bad_shape';
  ELSE
    n := 0; FOR k IN SELECT jsonb_object_keys(p_facts) LOOP n := n + 1; IF NOT (k = ANY (allowed)) THEN w := 'bad_shape'; END IF; END LOOP;
    IF NOT (n = 18 OR (n = 19 AND p_facts ? 'auth_disagree')) THEN w := 'bad_shape'; END IF;   -- the 18 AD42 keys, plus the optional hybrid word
  END IF;
  IF w IS NULL THEN
    BEGIN
      f_tr := (p_facts ->> 'trusted')::boolean; f_dm := p_facts ->> 'dmarc'; f_sp := p_facts ->> 'spf'; f_dk := p_facts ->> 'dkim'; f_arc := p_facts ->> 'arc'; f_lv := p_facts ->> 'from_level';
      f_fm := (p_facts ->> 'from_mixed')::boolean; f_fc := (p_facts ->> 'from_confusable')::boolean;
      i_l := (p_facts ->> 'links')::integer; i_lm := (p_facts ->> 'link_mixed')::integer; i_lc := (p_facts ->> 'link_confusable')::integer; i_lu := (p_facts ->> 'link_userinfo')::integer;
      i_li := (p_facts ->> 'link_ip')::integer; i_lp := (p_facts ->> 'link_punycode')::integer; i_lw := (p_facts ->> 'link_wrapped')::integer; i_lh := (p_facts ->> 'link_http')::integer;
      i_ir := (p_facts ->> 'images_remote')::integer; i_it := (p_facts ->> 'images_tracker')::integer;
      IF p_facts ? 'auth_disagree' THEN IF jsonb_typeof(p_facts -> 'auth_disagree') <> 'boolean' THEN w := 'bad_shape'; ELSE f_dis := (p_facts ->> 'auth_disagree')::boolean; END IF; END IF;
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
    IF w IS NULL AND f_dis AND NOT f_tr THEN w := 'untrusted_claims'; END IF;   -- an untrusted header has nothing to disagree with
  END IF;
  IF w IS NOT NULL THEN PERFORM desk.fadm_audit(NULL, 'mailguard.refused', jsonb_build_object('case', p_case, 'why', w)); RETURN w; END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.mailguard_record:' || c.id::text || ':' || p_msg, 42));
  SELECT * INTO d FROM desk.mailguard_decide2(f_tr, f_dm, f_sp, f_dk, f_arc, f_lv, f_fm, f_fc, i_l, i_lm, i_lc, i_lu, i_li, i_lp, i_lh, i_it, f_dis);
  SELECT * INTO old FROM desk.fadm_mailguard_verdict WHERE case_id = c.id AND msg_ref = p_msg;
  IF FOUND THEN
    IF (old.trusted, old.dmarc, old.spf, old.dkim, old.arc, old.from_level, old.from_mixed, old.from_confusable, old.links, old.link_mixed, old.link_confusable, old.link_userinfo, old.link_ip, old.link_punycode, old.link_wrapped, old.link_http, old.images_remote, old.images_tracker, old.auth_disagree)
       IS NOT DISTINCT FROM (f_tr, f_dm, f_sp, f_dk, f_arc, f_lv, f_fm, f_fc, i_l, i_lm, i_lc, i_lu, i_li, i_lp, i_lw, i_lh, i_ir, i_it, f_dis) THEN RETURN 'duplicate'; END IF;
    PERFORM desk.fadm_audit(NULL, 'mailguard.refused', jsonb_build_object('case', p_case, 'why', 'msg_reused'));
    RETURN 'msg_reused';
  END IF;
  PERFORM desk.fadm_audit(NULL, 'mailguard.verdict', jsonb_build_object('case', p_case, 'msg', p_msg, 'verdict', d.verdict, 'reasons', to_jsonb(d.reasons)));
  INSERT INTO desk.fadm_mailguard_verdict (case_id, msg_ref, trusted, dmarc, spf, dkim, arc, from_level, from_mixed, from_confusable, links, link_mixed, link_confusable, link_userinfo, link_ip, link_punycode, link_wrapped, link_http, images_remote, images_tracker, auth_disagree, verdict, reasons)
  VALUES (c.id, p_msg, f_tr, f_dm, f_sp, f_dk, f_arc, f_lv, f_fm, f_fc, i_l, i_lm, i_lc, i_lu, i_li, i_lp, i_lw, i_lh, i_ir, i_it, f_dis, d.verdict, d.reasons);
  RETURN 'ok';
END $f$;
COMMENT ON FUNCTION desk.mailguard_record(text, text, jsonb) IS 'AD42 + AD43: the ONLY writer of a spoof / link verdict. Closed facts in (18 keys, plus the optional hybrid key auth_disagree), one closed word out: ok | duplicate | unknown_case | bad_shape | bad_word | bad_count | untrusted_claims | msg_reused. The verdict is decided here, every verdict is a ledger line.';

CREATE OR REPLACE FUNCTION desk.mailguard_audit() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
  SELECT jsonb_build_object(
    'rows', (SELECT count(*) FROM desk.fadm_mailguard_verdict),
    'verdict_mismatch', (SELECT count(*) FROM desk.fadm_mailguard_verdict v, LATERAL desk.mailguard_decide2(v.trusted, v.dmarc, v.spf, v.dkim, v.arc, v.from_level, v.from_mixed, v.from_confusable, v.links, v.link_mixed, v.link_confusable, v.link_userinfo, v.link_ip, v.link_punycode, v.link_http, v.images_tracker, v.auth_disagree) d WHERE d.verdict <> v.verdict OR d.reasons <> v.reasons),
    'no_ledger_line', (SELECT count(*) FROM desk.fadm_mailguard_verdict v WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind = 'mailguard.verdict' AND l.detail ->> 'msg' = v.msg_ref AND l.detail ->> 'verdict' = v.verdict)),
    'untrusted_with_claims', (SELECT count(*) FROM desk.fadm_mailguard_verdict v WHERE NOT v.trusted AND (v.dmarc <> 'unknown' OR v.spf <> 'unknown' OR v.dkim <> 'unknown' OR v.arc <> 'none')),
    'spoof_without_reason', (SELECT count(*) FROM desk.fadm_mailguard_verdict v WHERE v.verdict = 'spoof' AND NOT (v.reasons && ARRAY['from_lookalike', 'dmarc_fail'])))
$f$;

-- C) the inbound tables (append-only, forced RLS, deny-all policy) ---------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_inbound_message (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  local_part  text NOT NULL REFERENCES desk.fadm_address(local_part),
  msg_ref     text NOT NULL CHECK (msg_ref ~ '^[0-9a-f]{64}$'),
  thread_ref  text NOT NULL CHECK (thread_ref ~ '^[0-9a-f]{64}$'),
  case_id     uuid REFERENCES desk.fadm_case(id),
  received_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  size_bytes  integer NOT NULL CHECK (size_bytes BETWEEN 1 AND 26214400),
  scan        text NOT NULL CHECK (scan IN ('clean', 'infected')),
  outcome     text NOT NULL CHECK (outcome IN ('ingested', 'quarantined')),
  UNIQUE (local_part, msg_ref),
  CONSTRAINT inbound_case_iff_ingested CHECK ((outcome = 'ingested') = (case_id IS NOT NULL)),
  CONSTRAINT inbound_scan_matches_outcome CHECK ((outcome = 'quarantined') = (scan = 'infected'))
);
CREATE INDEX IF NOT EXISTS fadm_inbound_message_case ON desk.fadm_inbound_message (case_id) WHERE case_id IS NOT NULL;
CREATE TABLE IF NOT EXISTS desk.fadm_inbound_receipt (
  inbound_id  uuid PRIMARY KEY REFERENCES desk.fadm_inbound_message(id),
  payload_hash text NOT NULL CHECK (payload_hash ~ '^[0-9a-f]{64}$'),   -- SHA-256 of the canonical receipt text the Rust door signed (mail_receipt_payload)
  signature   text NOT NULL CHECK (signature ~ '^[0-9a-f]{128}$'),
  key_id      text NOT NULL CHECK (key_id ~ '^[0-9a-f]{16,64}$'),
  signed_at   timestamptz NOT NULL DEFAULT clock_timestamp()
);
DO $t$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['fadm_inbound_message', 'fadm_inbound_receipt'] LOOP
    EXECUTE format('ALTER TABLE desk.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE desk.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('REVOKE ALL ON desk.%I FROM PUBLIC', t);
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = t AND policyname = 'p_inbound_none') THEN
      EXECUTE format('CREATE POLICY p_inbound_none ON desk.%I FOR ALL USING (false) WITH CHECK (false)', t);
    END IF;
  END LOOP;
END $t$;
CREATE OR REPLACE FUNCTION desk.fadm_inbound_frozen() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog AS $f$
BEGIN RAISE EXCEPTION '% is append-only (% refused): an inbound message is history', TG_TABLE_NAME, TG_OP USING ERRCODE = 'insufficient_privilege'; END $f$;
DROP TRIGGER IF EXISTS fadm_inbound_message_frozen ON desk.fadm_inbound_message;
CREATE TRIGGER fadm_inbound_message_frozen BEFORE UPDATE OR DELETE ON desk.fadm_inbound_message FOR EACH ROW EXECUTE FUNCTION desk.fadm_inbound_frozen();
DROP TRIGGER IF EXISTS fadm_inbound_message_frozen_t ON desk.fadm_inbound_message;
CREATE TRIGGER fadm_inbound_message_frozen_t BEFORE TRUNCATE ON desk.fadm_inbound_message FOR EACH STATEMENT EXECUTE FUNCTION desk.fadm_inbound_frozen();
DROP TRIGGER IF EXISTS fadm_inbound_receipt_frozen ON desk.fadm_inbound_receipt;
CREATE TRIGGER fadm_inbound_receipt_frozen BEFORE UPDATE OR DELETE ON desk.fadm_inbound_receipt FOR EACH ROW EXECUTE FUNCTION desk.fadm_inbound_frozen();
DROP TRIGGER IF EXISTS fadm_inbound_receipt_frozen_t ON desk.fadm_inbound_receipt;
CREATE TRIGGER fadm_inbound_receipt_frozen_t BEFORE TRUNCATE ON desk.fadm_inbound_receipt FOR EACH STATEMENT EXECUTE FUNCTION desk.fadm_inbound_frozen();

-- C2) closed limits and the canonical receipt text (pure, IMMUTABLE: the same input is the same text forever) ----------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.mail_rate_limit(p_scope text) RETURNS integer LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
  SELECT CASE p_scope WHEN 'address_per_minute' THEN 120 WHEN 'all_per_minute' THEN 600 ELSE NULL END $f$;   -- a flood is answered 451 (the MTA retries later), never dropped
COMMENT ON FUNCTION desk.mail_rate_limit(text) IS 'AD43: the two flood limits as constants (one address 120 per minute, the whole door 600 per minute); a limit change is a new SQL file, never a runtime knob.';
CREATE OR REPLACE FUNCTION desk.mail_receipt_text(p_local text, p_msg text, p_outcome text, p_case text, p_verdict text) RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
  SELECT 'ANXMAIL1|' || p_local || '|' || p_msg || '|' || p_outcome || '|' || coalesce(p_case, '-') || '|' || coalesce(p_verdict, '-') $f$;
COMMENT ON FUNCTION desk.mail_receipt_text(text, text, text, text, text) IS 'AD43: the canonical line the Rust door signs with Ed25519 (domain tag ANXMAIL1, fields separated by |, nothing else).';
CREATE OR REPLACE FUNCTION desk.mail_receipt_payload(p_local text, p_msg text) RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
  SELECT desk.mail_receipt_text(m.local_part, m.msg_ref, m.outcome, c.ref, v.verdict)
    FROM desk.fadm_inbound_message m LEFT JOIN desk.fadm_case c ON c.id = m.case_id LEFT JOIN desk.fadm_mailguard_verdict v ON v.case_id = m.case_id AND v.msg_ref = m.msg_ref
   WHERE m.local_part = p_local AND m.msg_ref = p_msg $f$;
COMMENT ON FUNCTION desk.mail_receipt_payload(text, text) IS 'AD43: the exact text to sign for one stored message (NULL when the message is unknown); built from the stored rows, never from caller input.';

-- D) the ingest door ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.mail_ingest(p_local text, p_msg text, p_thread text, p_subject text, p_size integer, p_scan text, p_facts jsonb)
RETURNS TABLE (outcome text, case_ref text, verdict text, inbound_id uuid)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' SET lock_timeout = '3s' AS $f$
DECLARE r record; old record; cid uuid; cref text; w text; gv text; iid uuid; subj text; n_addr bigint; n_all bigint;
BEGIN
  IF p_local IS NULL OR p_local !~ '^[a-z0-9._-]{1,60}$' OR p_msg IS NULL OR p_msg !~ '^[0-9a-f]{64}$' OR p_thread IS NULL OR p_thread !~ '^[0-9a-f]{64}$'
     OR p_size IS NULL OR p_size NOT BETWEEN 1 AND 26214400 OR p_scan IS NULL OR p_scan NOT IN ('clean', 'infected') OR (p_scan = 'clean' AND (p_facts IS NULL OR jsonb_typeof(p_facts) <> 'object')) THEN
    PERFORM desk.fadm_audit(NULL, 'mail.refused', jsonb_build_object('why', 'bad_shape')); outcome := 'bad_shape'; RETURN NEXT; RETURN;
  END IF;
  SELECT * INTO r FROM desk.fadm_route_inbound(p_local);
  IF NOT FOUND THEN PERFORM desk.fadm_audit(NULL, 'mail.refused', jsonb_build_object('why', 'no_such_address')); outcome := 'no_such_address'; RETURN NEXT; RETURN; END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.mail_ingest:' || p_local || ':' || p_msg, 43));   -- two hand-overs of one message wait for each other
  SELECT m.* INTO old FROM desk.fadm_inbound_message m WHERE m.local_part = p_local AND m.msg_ref = p_msg;
  IF FOUND THEN   -- IDEMPOTENT: the MTA retried after a lost 250; the first answer stands, nothing is written
    SELECT c.ref INTO cref FROM desk.fadm_case c WHERE c.id = old.case_id;
    SELECT v.verdict INTO gv FROM desk.fadm_mailguard_verdict v WHERE v.case_id = old.case_id AND v.msg_ref = p_msg;
    outcome := 'duplicate'; case_ref := cref; verdict := gv; inbound_id := old.id; RETURN NEXT; RETURN;
  END IF;
  SELECT count(*) FILTER (WHERE m.local_part = p_local), count(*) INTO n_addr, n_all FROM desk.fadm_inbound_message m WHERE m.received_at > clock_timestamp() - interval '1 minute';
  IF n_addr >= desk.mail_rate_limit('address_per_minute') OR n_all >= desk.mail_rate_limit('all_per_minute') THEN   -- FLOOD: nothing stored, the MTA keeps the mail and retries (451)
    PERFORM desk.fadm_audit(NULL, 'mail.refused', jsonb_build_object('why', 'rate_limited'));
    outcome := 'rate_limited'; RETURN NEXT; RETURN;
  END IF;
  IF p_scan = 'infected' THEN
    INSERT INTO desk.fadm_inbound_message (local_part, msg_ref, thread_ref, case_id, size_bytes, scan, outcome) VALUES (p_local, p_msg, p_thread, NULL, p_size, 'infected', 'quarantined') RETURNING id INTO iid;
    PERFORM desk.fadm_audit(NULL, 'mail.quarantined', jsonb_build_object('msg', p_msg, 'size', p_size));
    outcome := 'quarantined'; inbound_id := iid; RETURN NEXT; RETURN;
  END IF;
  subj := btrim(regexp_replace(coalesce(p_subject, ''), '[\x01-\x1f\x7f]+', ' ', 'g'));
  cid := desk.fadm_case_ingest(p_local, 't-' || p_thread, left(subj, 200));
  SELECT c.ref INTO cref FROM desk.fadm_case c WHERE c.id = cid;
  w := desk.mailguard_record(cref, p_msg, p_facts);
  IF w NOT IN ('ok', 'duplicate') THEN RAISE EXCEPTION 'the guard refused the facts (%)', w USING ERRCODE = 'check_violation'; END IF;   -- all or nothing: the whole hand-over rolls back and the MTA retries
  SELECT v.verdict INTO gv FROM desk.fadm_mailguard_verdict v WHERE v.case_id = cid AND v.msg_ref = p_msg;
  INSERT INTO desk.fadm_inbound_message (local_part, msg_ref, thread_ref, case_id, size_bytes, scan, outcome) VALUES (p_local, p_msg, p_thread, cid, p_size, 'clean', 'ingested') RETURNING id INTO iid;
  PERFORM desk.fadm_audit(NULL, 'mail.ingested', jsonb_build_object('case', cref, 'msg', p_msg, 'size', p_size, 'verdict', gv));
  outcome := 'ingested'; case_ref := cref; verdict := gv; inbound_id := iid; RETURN NEXT;
END $f$;
COMMENT ON FUNCTION desk.mail_ingest(text, text, text, text, integer, text, jsonb) IS 'AD43: the ONLY door of inbound mail into the Desk: route + case + guard verdict + inbound row + ledger line in ONE transaction. Closed outcome words: ingested | duplicate | quarantined | no_such_address | rate_limited | bad_shape. Any other failure raises and rolls back (the MTA retries, 451).';

CREATE OR REPLACE FUNCTION desk.mail_receipt_store(p_local text, p_msg text, p_signature text, p_key text) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE m record;
BEGIN
  IF p_signature IS NULL OR p_signature !~ '^[0-9a-f]{128}$' OR p_key IS NULL OR p_key !~ '^[0-9a-f]{16,64}$' OR p_local IS NULL OR p_msg IS NULL OR p_msg !~ '^[0-9a-f]{64}$' THEN RETURN 'bad_shape'; END IF;
  SELECT * INTO m FROM desk.fadm_inbound_message WHERE local_part = p_local AND msg_ref = p_msg;
  IF NOT FOUND THEN RETURN 'unknown_message'; END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_inbound_receipt WHERE inbound_id = m.id) THEN RETURN 'duplicate'; END IF;
  INSERT INTO desk.fadm_inbound_receipt (inbound_id, payload_hash, signature, key_id) VALUES (m.id, encode(sha256(convert_to(desk.mail_receipt_payload(p_local, p_msg), 'UTF8')), 'hex'), p_signature, p_key);
  PERFORM desk.fadm_audit(NULL, 'mail.receipt', jsonb_build_object('msg', p_msg, 'key', p_key, 'sig', left(p_signature, 32)));
  RETURN 'ok';
END $f$;
COMMENT ON FUNCTION desk.mail_receipt_store(text, text, text, text) IS 'AD43: stores the Ed25519 receipt the Rust door signed for one inbound message (one row per message). Outcome words ok | duplicate | unknown_message | bad_shape.';

CREATE OR REPLACE FUNCTION desk.mail_inbound_audit() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
  SELECT jsonb_build_object(
    'rows', (SELECT count(*) FROM desk.fadm_inbound_message),
    'ingested_without_verdict', (SELECT count(*) FROM desk.fadm_inbound_message m WHERE m.outcome = 'ingested' AND NOT EXISTS (SELECT 1 FROM desk.fadm_mailguard_verdict v WHERE v.case_id = m.case_id AND v.msg_ref = m.msg_ref)),
    'no_ledger_line', (SELECT count(*) FROM desk.fadm_inbound_message m WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind IN ('mail.ingested', 'mail.quarantined') AND l.detail ->> 'msg' = m.msg_ref)),
    'receipt_missing_after_10min', (SELECT count(*) FROM desk.fadm_inbound_message m WHERE m.received_at < now() - interval '10 minutes' AND NOT EXISTS (SELECT 1 FROM desk.fadm_inbound_receipt r WHERE r.inbound_id = m.id)),
    'receipt_payload_mismatch', (SELECT count(*) FROM desk.fadm_inbound_receipt r JOIN desk.fadm_inbound_message m ON m.id = r.inbound_id WHERE r.payload_hash <> encode(sha256(convert_to(desk.mail_receipt_payload(m.local_part, m.msg_ref), 'UTF8')), 'hex')),
    'receipt_without_ledger_line', (SELECT count(*) FROM desk.fadm_inbound_receipt r JOIN desk.fadm_inbound_message m ON m.id = r.inbound_id WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind = 'mail.receipt' AND l.detail ->> 'msg' = m.msg_ref)))
$f$;
COMMENT ON FUNCTION desk.mail_inbound_audit() IS 'AD43: counts every violated invariant of the inbound door from the real rows; every number except rows must be 0.';

-- E) read-only day statistics for the Desk screen (closed words and counts only; zero is data) ------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.mail_inbound_stats(p_days integer) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
  SELECT jsonb_build_object('days', least(greatest(coalesce(p_days, 7), 1), 90), 'rows', coalesce((
    SELECT jsonb_agg(jsonb_build_object('day', d.day, 'ingested', d.ing, 'quarantined', d.qua, 'clean', d.cl, 'caution', d.ca, 'suspicious', d.su, 'spoof', d.sp, 'disagree', d.dis, 'bytes', d.bytes) ORDER BY d.day DESC)
    FROM (SELECT g.day::date AS day,
                 count(m.id) FILTER (WHERE m.outcome = 'ingested') AS ing, count(m.id) FILTER (WHERE m.outcome = 'quarantined') AS qua,
                 count(v.id) FILTER (WHERE v.verdict = 'clean') AS cl, count(v.id) FILTER (WHERE v.verdict = 'caution') AS ca,
                 count(v.id) FILTER (WHERE v.verdict = 'suspicious') AS su, count(v.id) FILTER (WHERE v.verdict = 'spoof') AS sp,
                 count(v.id) FILTER (WHERE v.auth_disagree) AS dis, coalesce(sum(m.size_bytes), 0)::bigint AS bytes
            FROM generate_series(current_date - (least(greatest(coalesce(p_days, 7), 1), 90) - 1), current_date, interval '1 day') g(day)
            LEFT JOIN desk.fadm_inbound_message m ON m.received_at >= g.day AND m.received_at < g.day + interval '1 day'
            LEFT JOIN desk.fadm_mailguard_verdict v ON v.case_id = m.case_id AND v.msg_ref = m.msg_ref
           GROUP BY g.day) d), '[]'::jsonb)) $f$;
COMMENT ON FUNCTION desk.mail_inbound_stats(integer) IS 'AD43: per-day counts of ingested / quarantined messages and of every verdict word, 1..90 days, one row per day (days without mail are zeros).';

REVOKE ALL ON FUNCTION desk.mailguard_decide2(boolean, text, text, text, text, text, boolean, boolean, integer, integer, integer, integer, integer, integer, integer, integer, boolean), desk.fadm_inbound_frozen(), desk.mail_ingest(text, text, text, text, integer, text, jsonb), desk.mail_receipt_store(text, text, text, text), desk.mail_inbound_audit(), desk.mail_rate_limit(text), desk.mail_receipt_text(text, text, text, text, text), desk.mail_receipt_payload(text, text), desk.mail_inbound_stats(integer) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  GRANT EXECUTE ON FUNCTION desk.mail_ingest(text, text, text, text, integer, text, jsonb), desk.mail_receipt_store(text, text, text, text), desk.mail_inbound_audit(), desk.mail_receipt_payload(text, text), desk.mail_inbound_stats(integer) TO desk_app;
END IF; END $g$;

-- SELFTEST (rolls back; success is the exception P0BA4) -------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad43_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD43 selftest: %', msg USING ERRCODE = 'P0BA3'; END IF; END $f$;
CREATE FUNCTION pg_temp.ad43_facts(p_over jsonb) RETURNS jsonb LANGUAGE sql AS $f$
  SELECT jsonb_build_object('trusted', true, 'dmarc', 'aligned_pass', 'spf', 'pass', 'dkim', 'pass', 'arc', 'none', 'from_level', 'ascii', 'from_mixed', false, 'from_confusable', false,
    'links', 2, 'link_mixed', 0, 'link_confusable', 0, 'link_userinfo', 0, 'link_ip', 0, 'link_punycode', 0, 'link_wrapped', 0, 'link_http', 0, 'images_remote', 1, 'images_tracker', 1) || COALESCE(p_over, '{}'::jsonb) $f$;
DO $$
DECLARE i integer; sfx text := substr(md5(random()::text), 1, 8); h text := encode(sha256(convert_to('thr' || sfx, 'UTF8')), 'hex'); m1 text := encode(sha256(convert_to('a' || sfx, 'UTF8')), 'hex'); m2 text := encode(sha256(convert_to('b' || sfx, 'UTF8')), 'hex');
  m3 text := encode(sha256(convert_to('c' || sfx, 'UTF8')), 'hex'); m4 text := encode(sha256(convert_to('d' || sfx, 'UTF8')), 'hex'); adr text; r record; r2 record; s0 bigint; n1 bigint; n2 bigint; ok boolean; au jsonb; cases1 bigint; cases2 bigint; iid uuid;
  sig text := repeat('ab', 64); kid text := repeat('cd', 16);
BEGIN
  SELECT a.local_part INTO adr FROM desk.fadm_address a, LATERAL desk.fadm_route_inbound(a.local_part) q WHERE a.kind <> 'send_only' ORDER BY a.local_part LIMIT 1;
  PERFORM pg_temp.ad43_ok(adr IS NOT NULL, 'an address that takes inbound mail exists');
  s0 := (SELECT coalesce(max(seq), 0) FROM desk.fadm_ledger);
  -- the hybrid word in the decision
  PERFORM pg_temp.ad43_ok((SELECT verdict FROM desk.mailguard_decide2(true,'aligned_pass','pass','pass','none','ascii',false,false,0,0,0,0,0,0,0,0,true)) = 'caution' AND (SELECT 'auth_disagree' = ANY (reasons) FROM desk.mailguard_decide2(true,'aligned_pass','pass','pass','none','ascii',false,false,0,0,0,0,0,0,0,0,true)), 'a disagreement between the border header and our own check is caution with its reason word');
  PERFORM pg_temp.ad43_ok((SELECT verdict FROM desk.mailguard_decide2(true,'aligned_pass','pass','pass','none','ascii',false,false,0,0,0,0,0,0,0,0,false)) = 'clean', 'no disagreement stays clean');
  PERFORM pg_temp.ad43_ok((SELECT verdict FROM desk.mailguard_decide2(true,'aligned_fail','pass','pass','none','ascii',false,false,0,0,0,0,0,0,0,0,true)) = 'suspicious', 'a disagreement never lowers a worse verdict');
  -- a good message
  SELECT * INTO r FROM desk.mail_ingest(adr, m1, h, E'Hello\r\nthere', 1200, 'clean', pg_temp.ad43_facts(NULL));
  PERFORM pg_temp.ad43_ok(r.outcome = 'ingested' AND r.case_ref IS NOT NULL AND r.verdict = 'clean' AND r.inbound_id IS NOT NULL, 'a clean message is ingested with a case and a clean verdict: ' || COALESCE(r.outcome, '-'));
  PERFORM pg_temp.ad43_ok((SELECT subject FROM desk.fadm_case WHERE ref = r.case_ref) = 'Hello there', 'the subject is cleaned of line breaks');
  PERFORM pg_temp.ad43_ok((SELECT count(*) FROM desk.fadm_ledger WHERE seq > s0 AND kind = 'mail.ingested' AND detail ->> 'msg' = m1) = 1 AND (SELECT count(*) FROM desk.fadm_ledger WHERE seq > s0 AND kind = 'mailguard.verdict' AND detail ->> 'msg' = m1) = 1, 'one ingest line and one verdict line');
  iid := r.inbound_id;
  -- the MTA retries after a lost 250: idempotent
  SELECT count(*) INTO cases1 FROM desk.fadm_case;
  SELECT * INTO r2 FROM desk.mail_ingest(adr, m1, h, 'Hello there', 1200, 'clean', pg_temp.ad43_facts(NULL));
  SELECT count(*) INTO cases2 FROM desk.fadm_case;
  PERFORM pg_temp.ad43_ok(r2.outcome = 'duplicate' AND r2.case_ref = r.case_ref AND r2.verdict = 'clean' AND r2.inbound_id = iid AND cases1 = cases2, 'the same message again is a duplicate with the first answer and makes no second case');
  PERFORM pg_temp.ad43_ok((SELECT count(*) FROM desk.fadm_ledger WHERE seq > s0 AND kind = 'mail.ingested' AND detail ->> 'msg' = m1) = 1, 'a duplicate adds no ledger line');
  -- a second message in the SAME thread joins the same case
  SELECT * INTO r2 FROM desk.mail_ingest(adr, m2, h, 'Re: Hello there', 800, 'clean', pg_temp.ad43_facts('{"dmarc":"none"}'));
  PERFORM pg_temp.ad43_ok(r2.outcome = 'ingested' AND r2.case_ref = r.case_ref AND r2.verdict = 'caution', 'a reply in the same thread joins the same case and has its own verdict');
  PERFORM pg_temp.ad43_ok((SELECT count(*) FROM desk.fadm_mailguard_verdict v JOIN desk.fadm_case c ON c.id = v.case_id WHERE c.ref = r.case_ref) = 2, 'the case has two verdicts');
  -- an infected message: quarantine, no case, no subject stored
  SELECT count(*) INTO cases1 FROM desk.fadm_case;
  SELECT * INTO r2 FROM desk.mail_ingest(adr, m3, encode(sha256('thr-inf'::bytea), 'hex'), 'FREE MONEY', 5000, 'infected', NULL);
  SELECT count(*) INTO cases2 FROM desk.fadm_case;
  PERFORM pg_temp.ad43_ok(r2.outcome = 'quarantined' AND r2.case_ref IS NULL AND r2.verdict IS NULL AND cases1 = cases2, 'an infected message makes no case');
  PERFORM pg_temp.ad43_ok((SELECT outcome = 'quarantined' AND case_id IS NULL AND scan = 'infected' FROM desk.fadm_inbound_message WHERE id = r2.inbound_id), 'the inbound row says quarantined');
  PERFORM pg_temp.ad43_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE seq > s0 AND detail::text ILIKE '%FREE MONEY%'), 'no subject text reaches the ledger');
  PERFORM pg_temp.ad43_ok((SELECT count(*) FROM desk.mail_ingest(adr, m3, encode(sha256('thr-inf'::bytea), 'hex'), 'FREE MONEY', 5000, 'infected', NULL) WHERE outcome = 'duplicate') = 1, 'an infected message retried is a duplicate');
  -- hybrid: a disagreement stored through the door
  SELECT * INTO r2 FROM desk.mail_ingest(adr, m4, encode(sha256('thr-dis'::bytea), 'hex'), 'Order question', 900, 'clean', pg_temp.ad43_facts('{"auth_disagree":true}'));
  PERFORM pg_temp.ad43_ok(r2.outcome = 'ingested' AND r2.verdict = 'caution' AND (SELECT auth_disagree FROM desk.fadm_mailguard_verdict WHERE msg_ref = m4 AND case_id = (SELECT id FROM desk.fadm_case WHERE ref = r2.case_ref)), 'a hybrid disagreement is stored and decided caution');
  -- refusals, each closed word
  PERFORM pg_temp.ad43_ok((SELECT outcome FROM desk.mail_ingest('nobody-here-' || sfx, encode(sha256('z1'::bytea), 'hex'), h, 's', 10, 'clean', pg_temp.ad43_facts(NULL))) = 'no_such_address', 'an address that takes no inbound mail is refused');
  PERFORM pg_temp.ad43_ok((SELECT outcome FROM desk.mail_ingest('Bad Local', encode(sha256('z2'::bytea), 'hex'), h, 's', 10, 'clean', pg_temp.ad43_facts(NULL))) = 'bad_shape', 'a bad local part is refused');
  PERFORM pg_temp.ad43_ok((SELECT outcome FROM desk.mail_ingest(adr, 'xyz', h, 's', 10, 'clean', pg_temp.ad43_facts(NULL))) = 'bad_shape', 'a bad message key is refused');
  PERFORM pg_temp.ad43_ok((SELECT outcome FROM desk.mail_ingest(adr, encode(sha256('z3'::bytea), 'hex'), 'xyz', 's', 10, 'clean', pg_temp.ad43_facts(NULL))) = 'bad_shape', 'a bad thread key is refused');
  PERFORM pg_temp.ad43_ok((SELECT outcome FROM desk.mail_ingest(adr, encode(sha256('z4'::bytea), 'hex'), h, 's', 0, 'clean', pg_temp.ad43_facts(NULL))) = 'bad_shape' AND (SELECT outcome FROM desk.mail_ingest(adr, encode(sha256('z5'::bytea), 'hex'), h, 's', 26214401, 'clean', pg_temp.ad43_facts(NULL))) = 'bad_shape', 'a size outside 1 byte .. 25 MiB is refused');
  PERFORM pg_temp.ad43_ok((SELECT outcome FROM desk.mail_ingest(adr, encode(sha256('z6'::bytea), 'hex'), h, 's', 10, 'unavailable', pg_temp.ad43_facts(NULL))) = 'bad_shape', 'a scan that is not clean or infected never gets in (the Rust door answers 451 instead)');
  PERFORM pg_temp.ad43_ok((SELECT outcome FROM desk.mail_ingest(adr, encode(sha256('z7'::bytea), 'hex'), h, 's', 10, 'clean', NULL)) = 'bad_shape', 'a clean message without facts is refused');
  -- bad facts roll the WHOLE hand-over back (no case, no inbound row left behind)
  SELECT count(*) INTO cases1 FROM desk.fadm_case; SELECT count(*) INTO n1 FROM desk.fadm_inbound_message;
  ok := false; BEGIN PERFORM desk.mail_ingest(adr, encode(sha256('z8'::bytea), 'hex'), encode(sha256('thr-z8'::bytea), 'hex'), 'bad facts', 10, 'clean', pg_temp.ad43_facts('{"dmarc":"pass"}')); EXCEPTION WHEN check_violation THEN ok := true; END;
  IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad43_ok(ok, 'facts the guard refuses make the whole hand-over fail');
  -- (inside one DO block the failed call was a sub-transaction: the case it created is rolled back with it)
  SELECT count(*) INTO cases2 FROM desk.fadm_case; SELECT count(*) INTO n2 FROM desk.fadm_inbound_message;
  PERFORM pg_temp.ad43_ok(cases1 = cases2 AND n1 = n2, 'a refused hand-over leaves no case and no inbound row');
  -- append-only
  ok := false; BEGIN UPDATE desk.fadm_inbound_message SET size_bytes = 1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad43_ok(ok, 'inbound update refused');
  ok := false; BEGIN DELETE FROM desk.fadm_inbound_message; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad43_ok(ok, 'inbound delete refused');
  ok := false; BEGIN TRUNCATE desk.fadm_inbound_message; EXCEPTION WHEN insufficient_privilege OR feature_not_supported THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad43_ok(ok, 'inbound truncate refused (the receipt foreign key and the guard both stand in the way)');
  -- the signed receipt
  PERFORM pg_temp.ad43_ok(desk.mail_receipt_store(adr, m1, sig, kid) = 'ok', 'a receipt is stored');
  PERFORM pg_temp.ad43_ok(desk.mail_receipt_store(adr, m1, sig, kid) = 'duplicate', 'a second receipt for the same message is a duplicate');
  PERFORM pg_temp.ad43_ok(desk.mail_receipt_store(adr, encode(sha256('nope'::bytea), 'hex'), sig, kid) = 'unknown_message', 'a receipt for an unknown message is refused');
  PERFORM pg_temp.ad43_ok(desk.mail_receipt_store(adr, m2, 'short', kid) = 'bad_shape' AND desk.mail_receipt_store(adr, m2, sig, 'zz') = 'bad_shape', 'a malformed signature or key id is refused');
  PERFORM pg_temp.ad43_ok((SELECT count(*) FROM desk.fadm_ledger WHERE seq > s0 AND kind = 'mail.receipt' AND detail ->> 'msg' = m1) = 1, 'one receipt ledger line');
  ok := false; BEGIN TRUNCATE desk.fadm_inbound_receipt; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad43_ok(ok, 'receipt truncate refused');
  ok := false; BEGIN UPDATE desk.fadm_inbound_receipt SET key_id = repeat('ee', 16); EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad43_ok(ok, 'receipt update refused');
  PERFORM pg_temp.ad43_ok(desk.mail_receipt_payload(adr, m1) = 'ANXMAIL1|' || adr || '|' || m1 || '|ingested|' || r.case_ref || '|clean', 'the receipt text is built from the stored rows: ' || coalesce(desk.mail_receipt_payload(adr, m1), '-'));
  PERFORM pg_temp.ad43_ok(desk.mail_receipt_payload(adr, encode(sha256('nope'::bytea), 'hex')) IS NULL, 'an unknown message has no receipt text');
  PERFORM pg_temp.ad43_ok((SELECT payload_hash FROM desk.fadm_inbound_receipt WHERE inbound_id = iid) = encode(sha256(convert_to(desk.mail_receipt_payload(adr, m1), 'UTF8')), 'hex'), 'the stored receipt is bound to the text by its hash');
  -- flood: the address limit answers rate_limited and stores nothing
  SELECT count(*) INTO n1 FROM desk.fadm_inbound_message;
  FOR i IN 1..desk.mail_rate_limit('address_per_minute') LOOP
    EXIT WHEN (SELECT count(*) FROM desk.fadm_inbound_message WHERE local_part = adr AND received_at > clock_timestamp() - interval '1 minute') >= desk.mail_rate_limit('address_per_minute');
    PERFORM desk.mail_ingest(adr, encode(sha256(convert_to('f' || sfx || i, 'UTF8')), 'hex'), encode(sha256(convert_to('ft' || sfx || i, 'UTF8')), 'hex'), 'flood ' || i, 10, 'clean', pg_temp.ad43_facts(NULL));
  END LOOP;
  PERFORM pg_temp.ad43_ok((SELECT outcome FROM desk.mail_ingest(adr, encode(sha256(convert_to('over' || sfx, 'UTF8')), 'hex'), h, 'one too many', 10, 'clean', pg_temp.ad43_facts(NULL))) = 'rate_limited', 'past the per-address limit the door answers rate_limited');
  PERFORM pg_temp.ad43_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_inbound_message WHERE msg_ref = encode(sha256(convert_to('over' || sfx, 'UTF8')), 'hex')), 'a rate-limited message is not stored (the MTA retries)');
  PERFORM pg_temp.ad43_ok((SELECT count(*) FROM desk.mail_ingest(adr, m1, h, 'Hello there', 1200, 'clean', pg_temp.ad43_facts(NULL)) WHERE outcome = 'duplicate') = 1, 'a retry of a stored message is still a duplicate under flood (idempotency is checked first)');
  PERFORM pg_temp.ad43_ok(desk.mail_rate_limit('address_per_minute') = 120 AND desk.mail_rate_limit('all_per_minute') = 600 AND desk.mail_rate_limit('x') IS NULL, 'the limits are the two constants');
  -- stats
  PERFORM pg_temp.ad43_ok(jsonb_array_length(desk.mail_inbound_stats(7) -> 'rows') = 7 AND (desk.mail_inbound_stats(7) #>> '{rows,0,ingested}')::int >= 3 AND (desk.mail_inbound_stats(7) #>> '{rows,0,quarantined}')::int >= 1, 'the day statistics list seven days and today counts the test mails');
  PERFORM pg_temp.ad43_ok(jsonb_array_length(desk.mail_inbound_stats(1000) -> 'rows') = 90 AND jsonb_array_length(desk.mail_inbound_stats(NULL) -> 'rows') = 7, 'the day range is clamped to 1..90 (default 7)');
  -- audit and chain
  au := desk.mail_inbound_audit();
  PERFORM pg_temp.ad43_ok((au ->> 'ingested_without_verdict')::int = 0 AND (au ->> 'no_ledger_line')::int = 0 AND (au ->> 'receipt_without_ledger_line')::int = 0 AND (au ->> 'receipt_payload_mismatch')::int = 0, 'the inbound audit finds no violation: ' || au::text);
  au := desk.mailguard_audit();
  PERFORM pg_temp.ad43_ok((au ->> 'verdict_mismatch')::int = 0 AND (au ->> 'no_ledger_line')::int = 0 AND (au ->> 'untrusted_with_claims')::int = 0 AND (au ->> 'spoof_without_reason')::int = 0, 'the guard audit still finds no violation: ' || au::text);
  PERFORM pg_temp.ad43_ok(desk.fadm_ledger_verify(), 'the ledger chain still verifies');
  -- grants
  PERFORM pg_temp.ad43_ok(NOT has_function_privilege('public', 'desk.mail_ingest(text,text,text,text,integer,text,jsonb)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.mail_receipt_store(text,text,text,text)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.mail_inbound_audit()', 'EXECUTE'), 'PUBLIC can run none of the doors');
  PERFORM pg_temp.ad43_ok(NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR (has_function_privilege('desk_app', 'desk.mail_ingest(text,text,text,text,integer,text,jsonb)', 'EXECUTE') AND NOT has_table_privilege('desk_app', 'desk.fadm_inbound_message', 'SELECT') AND NOT has_table_privilege('desk_app', 'desk.fadm_inbound_receipt', 'SELECT')), 'the app role has the doors and no direct table right');
  RAISE EXCEPTION 'AD43 selftest passed, rolling back' USING ERRCODE = 'P0BA4';
EXCEPTION WHEN SQLSTATE 'P0BA4' THEN RAISE NOTICE 'AD43 selftest: ALL RULES PASSED (rows rolled back)';
END $$;
