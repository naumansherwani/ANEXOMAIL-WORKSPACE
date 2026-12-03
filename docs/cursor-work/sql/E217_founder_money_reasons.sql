
-- E217 (phase BL-29CC1-F4 part F4-OPEN-5 "new money-matter words", SIDE: FOUNDER, his word 3 Dec 2026: "PEHLE FOUNDER COMPLETE KERO SHURU KERO ... CODES LIKHO"): the reason words of a founder escalation move from a hard-coded list (twice, in E212) into ONE closed, append-only registry, and three new money-matter words are added: payment_dispute, billing_error, suspected_payment_fraud.
-- =====================================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E212 (public.fbridge_esc_outbox with its inline reason CHECK, public.fbridge_esc_queue with the second literal list, the selftest and rights style, fbridge_esc_event), E210 (fbridge_append_only guard, the file style), E102 (public.founder_accounts, fvault_is_founder), and the Desk AD55 list (read only, NEVER touched: Desk and founder stay separate, the Desk gets the same three words in its own phase FD-OPEN-5).
-- ADVANCE-RESEARCH: [BL-29CC1-F4 F4-OPEN-5] docs/claude/F4-BL-29CC1-FEATURE-CHECKLIST-03DEC.md (F4-70..F4-83) + docs/claude/BLUEPRINT-ABC-01NOV.md (F4-OPEN-5 WEB SEARCH RESULT, 3 Dec 2026). WEB SEARCH: (1) PostgreSQL practice (wiki Enum, Crunchy Data, Encore, Close): a native enum cannot lose a value and a CHECK list must be rewritten in every place that repeats it, so an evolving closed list is a reference table with a foreign key, rows added never changed; (2) payment-dispute taxonomy of the big processors: a dispute, a billing error and suspected fraud are separate categories with separate handling, so they are three words, not one.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E217.sql
-- WHAT IT ADDS: public.fbridge_esc_reason (append-only, forced RLS, word never changes and never leaves, SHA-256 row digest set by a trigger, ten old words + three new words), a foreign key from public.fbridge_esc_outbox.reason to it (the old inline list CHECK is dropped), the queue door public.fbridge_esc_queue reads the registry instead of a literal list, a registry law in the table itself (a word or label that says refund, credit, compensation or discount is refused: the company offers none), selftest.
-- WHAT IT NEVER DOES: it never touches the Desk, never changes an old outbox row or an old word, never removes a word, never offers a refund or credit word, never changes the note guard or the founder audit line.
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role keeps the queue door it already had; PUBLIC, anon and authenticated have nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: until the Desk gets the same three words (phase FD-OPEN-5) the Desk refuses them as bad_input; the bridge is OFF and no real crossing exists, so nothing is lost today.
-- =====================================================================================================================================================================================================

-- 1) THE REGISTRY (append-only, closed) -------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.fbridge_esc_reason (
  word       text PRIMARY KEY CHECK (word ~ '^[a-z][a-z_]{2,39}$' AND word !~ '(refund|credit|compensat|discount)'),
  label      text NOT NULL CHECK (length(label) BETWEEN 3 AND 60 AND label !~* '(refund|credit|compensat|discount)'),
  money      boolean NOT NULL,
  since      text NOT NULL CHECK (since ~ '^[A-Za-z0-9_. -]{2,40}$'),
  row_sha256 bytea NOT NULL CHECK (octet_length(row_sha256) = 32),
  at         timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE OR REPLACE FUNCTION public.fbridge_esc_reason_digest() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $f$
BEGIN
  NEW.row_sha256 := sha256(convert_to(NEW.word || '|' || NEW.label || '|' || NEW.money::text || '|' || NEW.since, 'UTF8'));
  RETURN NEW;
END $f$;
ALTER TABLE public.fbridge_esc_reason ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fbridge_esc_reason FORCE ROW LEVEL SECURITY;
DROP TRIGGER IF EXISTS fbridge_esc_reason_dg ON public.fbridge_esc_reason;
CREATE TRIGGER fbridge_esc_reason_dg BEFORE INSERT ON public.fbridge_esc_reason FOR EACH ROW EXECUTE FUNCTION public.fbridge_esc_reason_digest();
DROP TRIGGER IF EXISTS fbridge_esc_reason_ro ON public.fbridge_esc_reason;
CREATE TRIGGER fbridge_esc_reason_ro BEFORE UPDATE OR DELETE ON public.fbridge_esc_reason FOR EACH ROW EXECUTE FUNCTION public.fbridge_append_only();
DROP TRIGGER IF EXISTS fbridge_esc_reason_tr ON public.fbridge_esc_reason;
CREATE TRIGGER fbridge_esc_reason_tr BEFORE TRUNCATE ON public.fbridge_esc_reason FOR EACH STATEMENT EXECUTE FUNCTION public.fbridge_append_only();
REVOKE ALL ON TABLE public.fbridge_esc_reason FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.fbridge_esc_reason TO service_role;

-- 2) THE WORDS: the ten E212 words as they were, then the three new money-matter words ---------------------------------------------------------------------------------------------------------------------
INSERT INTO public.fbridge_esc_reason (word, label, money, since) VALUES
  ('payment_not_active', 'Payment not active', true, 'E212'),
  ('grace_period', 'Customer is in the payment grace period', true, 'E212'),
  ('suspended', 'Account suspended', true, 'E212'),
  ('limit_reached', 'Plan limit reached', true, 'E212'),
  ('other', 'Other money matter', true, 'E212'),
  ('features_missing', 'Plan features missing', false, 'E212'),
  ('cannot_sign_in', 'Customer cannot sign in', false, 'E212'),
  ('mail_not_delivered', 'Mail not delivered', false, 'E212'),
  ('attachment_blocked', 'Attachment blocked', false, 'E212'),
  ('many_customers', 'Many customers affected', false, 'E212'),
  ('payment_dispute', 'Payment dispute', true, 'E217'),
  ('billing_error', 'Billing error', true, 'E217'),
  ('suspected_payment_fraud', 'Suspected payment fraud', true, 'E217')
ON CONFLICT (word) DO NOTHING;

-- 3) THE OUTBOX POINTS AT THE REGISTRY: the old inline list is dropped, one foreign key takes its place (old rows all carry old words, so they pass) -------------------------------------------------------
DO $m$ DECLARE c text; BEGIN
  FOR c IN SELECT conname FROM pg_constraint WHERE conrelid = 'public.fbridge_esc_outbox'::regclass AND contype = 'c' AND pg_get_constraintdef(oid) LIKE '%payment_not_active%' LOOP
    EXECUTE format('ALTER TABLE public.fbridge_esc_outbox DROP CONSTRAINT %I', c);
  END LOOP;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.fbridge_esc_outbox'::regclass AND conname = 'fbridge_esc_outbox_reason_fk') THEN
    ALTER TABLE public.fbridge_esc_outbox ADD CONSTRAINT fbridge_esc_outbox_reason_fk FOREIGN KEY (reason) REFERENCES public.fbridge_esc_reason (word);
  END IF;
END $m$;

-- 4) THE QUEUE DOOR reads the registry (same signature, same rights, same answers; only the list moved) ------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_esc_queue(p_uid uuid, p_request_id text, p_company text, p_reason text, p_priority text, p_note text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
DECLARE h bytea; ex public.fbridge_esc_outbox; oid bigint;
BEGIN
  IF NOT public.fvault_is_founder(p_uid) THEN RETURN jsonb_build_object('why', 'not_founder'); END IF;
  p_note := coalesce(p_note, '');
  IF p_request_id IS NULL OR p_request_id !~ '^[A-Za-z0-9_-]{16,64}$' OR p_company IS NULL OR p_company !~ '^[A-Za-z0-9_.:-]{3,64}$'
     OR p_reason IS NULL OR NOT EXISTS (SELECT 1 FROM public.fbridge_esc_reason r WHERE r.word = p_reason)
     OR p_priority IS NULL OR p_priority NOT IN ('urgent', 'high', 'normal') OR length(p_note) > 280
     OR p_note ~* '(promise|guarantee|definitely|refund|credit|compensat|discount|invoice|price|amount|iban|card number|[$£€])' THEN
    RETURN jsonb_build_object('why', 'bad_input');
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('fbridge_esc', 0));
  h := sha256(convert_to(p_company || '|' || p_reason || '|' || p_priority || '|' || p_note, 'UTF8'));
  SELECT * INTO ex FROM public.fbridge_esc_outbox WHERE request_id = p_request_id;
  IF FOUND THEN
    IF ex.payload_sha256 <> h THEN RETURN jsonb_build_object('why', 'conflict'); END IF;
    RETURN jsonb_build_object('why', 'ok', 'outbox_id', ex.id, 'duplicate', true);
  END IF;
  INSERT INTO public.fbridge_esc_outbox (request_id, company, reason, priority, note, payload_sha256) VALUES (p_request_id, p_company, p_reason, p_priority, p_note, h) RETURNING id INTO oid;
  INSERT INTO public.fbridge_esc_event (outbox_id, kind, next_at) VALUES (oid, 'queued', clock_timestamp());
  PERFORM public.founder_audit_append(p_uid, 'bridge.esc', 'bridge', 'escalation queued in the outbox, priority word only, never the note', jsonb_build_object('state', 'queued', 'priority', p_priority));
  RETURN jsonb_build_object('why', 'ok', 'outbox_id', oid, 'duplicate', false);
END $f$;

-- 5) SELFTEST (rolled back; P0BF4 = success) ----------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fbridge_esc_reason_selftest() RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public AS $t$
DECLARE fu uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); w text; r jsonb; ok boolean; i integer := 0;
BEGIN
  BEGIN
    SELECT user_id INTO fu FROM public.founder_accounts ORDER BY user_id LIMIT 1;
    IF fu IS NULL THEN RAISE EXCEPTION 'E217 selftest: needs a founder account (E102)'; END IF;
    IF (SELECT count(*) FROM public.fbridge_esc_reason) < 13 THEN RAISE EXCEPTION 'E217 selftest: thirteen words must exist'; END IF;
    -- every new word and every old word is accepted and lands in the outbox
    FOREACH w IN ARRAY ARRAY['payment_dispute', 'billing_error', 'suspected_payment_fraud', 'payment_not_active', 'other', 'cannot_sign_in'] LOOP
      i := i + 1;
      r := public.fbridge_esc_queue(fu, 'rq' || lpad(i::text, 2, '0') || substr(sfx, 1, 18), 'company-' || sfx, w, 'normal', 'Customer asked us to look');
      IF r ->> 'why' <> 'ok' THEN RAISE EXCEPTION 'E217 selftest: the word % must be accepted', w; END IF;
      IF NOT EXISTS (SELECT 1 FROM public.fbridge_esc_outbox o WHERE o.id = (r ->> 'outbox_id')::bigint AND o.reason = w) THEN RAISE EXCEPTION 'E217 selftest: the word % must land in the outbox', w; END IF;
    END LOOP;
    -- unknown, refund and credit words are refused by the door
    FOREACH w IN ARRAY ARRAY['bogus', 'refund_request', 'credit_approval', 'PAYMENT_DISPUTE', ''] LOOP
      IF public.fbridge_esc_queue(fu, 'rz' || substr(sfx, 1, 20), 'company-' || sfx, w, 'normal', '') ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'E217 selftest: the word "%" must be refused', w; END IF;
    END LOOP;
    -- the registry itself refuses a refund or credit word and a bad shape (the company offers none)
    ok := false; BEGIN INSERT INTO public.fbridge_esc_reason (word, label, money, since) VALUES ('refund_over_limit', 'Over limit', true, 'E217'); EXCEPTION WHEN check_violation THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E217 selftest: a refund word must be refused by the table'; END IF;
    ok := false; BEGIN INSERT INTO public.fbridge_esc_reason (word, label, money, since) VALUES ('credit_check', 'Credit approval', true, 'E217'); EXCEPTION WHEN check_violation THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E217 selftest: a credit word must be refused by the table'; END IF;
    ok := false; BEGIN INSERT INTO public.fbridge_esc_reason (word, label, money, since) VALUES ('Bad Word', 'Bad word', true, 'E217'); EXCEPTION WHEN check_violation THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E217 selftest: a badly shaped word must be refused'; END IF;
    -- the registry cannot change and no word leaves
    ok := false; BEGIN UPDATE public.fbridge_esc_reason SET label = 'Changed'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E217 selftest: a word must not change'; END IF;
    ok := false; BEGIN DELETE FROM public.fbridge_esc_reason; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E217 selftest: a word must not be deleted'; END IF;
    -- (a truncate is already refused by the foreign key of the outbox; the truncate trigger is proven by CHECK_E217)
    -- the outbox refuses a word that is not in the registry even if the door were bypassed (the foreign key)
    ok := false; BEGIN INSERT INTO public.fbridge_esc_outbox (request_id, company, reason, priority, note, payload_sha256) VALUES ('rk' || substr(sfx, 1, 20), 'company-' || sfx, 'not_a_word', 'normal', '', sha256('x'::bytea)); EXCEPTION WHEN foreign_key_violation THEN ok := true; END;
    IF NOT ok THEN RAISE EXCEPTION 'E217 selftest: the outbox must refuse a word that is not in the registry'; END IF;
    -- the digest of every row recomputes
    IF EXISTS (SELECT 1 FROM public.fbridge_esc_reason r WHERE r.row_sha256 <> sha256(convert_to(r.word || '|' || r.label || '|' || r.money::text || '|' || r.since, 'UTF8'))) THEN RAISE EXCEPTION 'E217 selftest: a row digest must recompute'; END IF;
    RAISE EXCEPTION 'E217 SELFTEST PASSED' USING ERRCODE = 'P0BF4';
  EXCEPTION WHEN SQLSTATE 'P0BF4' THEN RETURN 'E217 selftest ALL RULES PASSED';
  END;
END $t$;
REVOKE ALL ON FUNCTION public.fbridge_esc_reason_selftest() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.fbridge_esc_reason_digest() FROM PUBLIC, anon, authenticated, service_role;
SELECT public.fbridge_esc_reason_selftest();
