-- TARGET-DB: AWAM DATABASE (schema cp). NOT the Desk database: admin-desk/scripts/awam-sql.sh runs this file on the awam database right after AD25 (AD25 is re-run on every install and puts its old decide / revoke bodies back, so AD41 must come after it).
-- ANEXOMAIL CONTROL PLANE AD41 (phase 1m, card B13 step Z4c-1: the CUSTOMER approves, denies or revokes ONLY through a one-time step-up challenge bound to the exact request), 29 Nov 2026 PKT.
-- ==============================================================================================================================================================================================
-- AD41 = AD25 (and AD20, AD39, AD40) CARRIED FORWARD. cp.consent_decide and cp.consent_revoke are replaced IN PLACE (AD25 body + ONE proof check at the top, same signature, same grants), the old
-- inbox, ledger, approver rule and window lengths are used as they are. Nothing of AD25 is copied into a new world: this file only ADDS the proof that the person who decides saw THIS request.
-- HOW AD41 ADVANCES IT:
--   1) TRANSACTION-BOUND CHALLENGE (WebAuthn step-up pattern): the challenge is SHA-256 of the full request (consent, company, case, scope, hash of the reason, purpose, person, random nonce) written by ONE function; a sign-in assertion can never be reused as an approval.
--   2) ONE-TIME AND SHORT: each challenge lives at most 120 seconds (a CHECK), is consumed exactly once under a row lock, and is keyed by its own id, so two open tabs never overwrite each other.
--   3) RECOMPUTE, NEVER TRUST: at decide time the database rebuilds the challenge from the stored request row and refuses on any difference (closed word mismatch).
--   4) ONLY THE BOUND DOORS: the old direct doors now refuse unless a step-up was consumed in the SAME transaction by the same person for the same purpose with the same passkey digest (proof = the transaction id, which a caller cannot write); the customer role keeps no direct right on them.
--   5) CLOSED OUTCOME WORDS: ok, bad_shape, unknown, wrong_user, wrong_purpose, replayed, expired, mismatch, not_waiting; the plain word is all the screen shows.
--   6) STRUCTURE: append-only step-up table (guard trigger, forced RLS, REVOKE ALL), composite foreign key (consent id, company id) to the inbox, a flood limit of 5 open challenges per person and request, hash-chained ledger lines stepup_issued and stepup_used with ids only.
--   7) SELF-AUDIT: cp.consent_stepup_audit() counts violations of every invariant from the real rows (zero is data); read only.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 append-only table, forced RLS, SECURITY DEFINER with pinned search_path, composite foreign key, row locks (FOR UPDATE / FOR SHARE), xid8 transaction proof, closed outcome words, hash-chained ledger, selftest that rolls back (P0BD1 fail / P0BD2 done) + 25 asserts.
-- SCHEMA-FIRST: read before writing: AD25 (cp.consent_inbox with status requested -> approved|denied|cancelled, approved -> revoked|expired; cp.consent_ledger hash chain; cp.consent_is_approver on public.org_members; doors push, cancel, poll, inbox_for, decide, revoke), AD20 (windows 60/30/15 minutes), AD39 + AD40 (the Desk applies the answer only while the snapshot company still matches).
-- ADVANCE-RESEARCH: [1m] B13 Z4c (29 Nov 2026 web search; docs/claude/anexomail-command-center/admin-desk/D6-B13-Z4C-CUSTOMER-DECISION-RESEARCH-LIST-29NOV.md): passkey challenge bound to the full approval payload (mojoauth transaction step-up article), Microsoft Purview Customer Lockbox (only designated approvers, request expiry, approved access limited and auto-ended, decision audited), Google Access Approval (the customer sees scope, reason and expiry before approving).
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/TENANT-IDENTITY-CONSENT-DECISION-24NOV.md (read in this session: the company id comes from the database, never from the caller).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD41-check.sql
-- HONEST LIMITS: the database proves the challenge, the person and the company; it does NOT verify the WebAuthn signature itself (the customer-side Rust, Z4c-2, does and passes only the digest of a verified assertion). Challenges that nobody uses stay as rows (append-only); the 120 s expiry is checked at use, a housekeeping job is a later step. Nothing is installed until his SQL install.
-- ==============================================================================================================================================================================================
BEGIN;
-- ledger kinds: the AD25 list plus the two step-up words (idempotent: skipped when already extended)
DO $$
DECLARE v_c record;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint c WHERE c.conrelid = 'cp.consent_ledger'::regclass AND c.contype = 'c' AND pg_get_constraintdef(c.oid) LIKE '%stepup_issued%') THEN
    FOR v_c IN SELECT c.conname FROM pg_constraint c WHERE c.conrelid = 'cp.consent_ledger'::regclass AND c.contype = 'c' AND pg_get_constraintdef(c.oid) LIKE '%kind%' LOOP
      EXECUTE format('ALTER TABLE cp.consent_ledger DROP CONSTRAINT %I', v_c.conname);
    END LOOP;
    ALTER TABLE cp.consent_ledger ADD CONSTRAINT consent_ledger_kind_check CHECK (kind IN ('pushed','cancelled','approved','denied','revoked','expired','refused','selftest','stepup_issued','stepup_used'));
  END IF;
END $$;
CREATE UNIQUE INDEX IF NOT EXISTS consent_inbox_id_org ON cp.consent_inbox (consent_id, org_id);

CREATE TABLE IF NOT EXISTS cp.consent_stepup (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  consent_id uuid NOT NULL,
  org_id uuid NOT NULL,
  purpose text NOT NULL CHECK (purpose IN ('approve', 'deny', 'revoke')),
  issued_to uuid NOT NULL,
  nonce bytea NOT NULL CHECK (octet_length(nonce) BETWEEN 16 AND 64),
  challenge bytea NOT NULL CHECK (octet_length(challenge) = 32),
  issued_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  expires_at timestamptz NOT NULL,
  consumed_at timestamptz,
  consumed_digest text CHECK (consumed_digest IS NULL OR consumed_digest ~ '^[0-9a-f]{32,128}$'),
  consumed_xact xid8,
  FOREIGN KEY (consent_id, org_id) REFERENCES cp.consent_inbox (consent_id, org_id),
  CONSTRAINT stepup_max_120s CHECK (expires_at > issued_at AND expires_at - issued_at <= interval '120 seconds'),
  CONSTRAINT stepup_consumed_whole CHECK ((consumed_at IS NULL) = (consumed_digest IS NULL) AND (consumed_at IS NULL) = (consumed_xact IS NULL)),
  CONSTRAINT stepup_consumed_in_time CHECK (consumed_at IS NULL OR (consumed_at >= issued_at AND consumed_at <= expires_at))
);
CREATE INDEX IF NOT EXISTS consent_stepup_open ON cp.consent_stepup (consent_id, issued_to) WHERE consumed_at IS NULL;
CREATE OR REPLACE FUNCTION cp.consent_stepup_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $f$
BEGIN
  IF TG_OP IN ('DELETE', 'TRUNCATE') THEN RAISE EXCEPTION 'cp.consent_stepup is append-only (% refused)', TG_OP USING ERRCODE = 'insufficient_privilege'; END IF;
  IF OLD.consumed_at IS NOT NULL THEN RAISE EXCEPTION 'a used step-up cannot change' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF (NEW.id, NEW.consent_id, NEW.org_id, NEW.purpose, NEW.issued_to, NEW.nonce, NEW.challenge, NEW.issued_at, NEW.expires_at) IS DISTINCT FROM (OLD.id, OLD.consent_id, OLD.org_id, OLD.purpose, OLD.issued_to, OLD.nonce, OLD.challenge, OLD.issued_at, OLD.expires_at) THEN
    RAISE EXCEPTION 'step-up facts are frozen' USING ERRCODE = 'insufficient_privilege';
  END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS consent_stepup_guard ON cp.consent_stepup;
CREATE TRIGGER consent_stepup_guard BEFORE UPDATE OR DELETE ON cp.consent_stepup FOR EACH ROW EXECUTE FUNCTION cp.consent_stepup_guard();
DROP TRIGGER IF EXISTS consent_stepup_nottruncate ON cp.consent_stepup;
CREATE TRIGGER consent_stepup_nottruncate BEFORE TRUNCATE ON cp.consent_stepup FOR EACH STATEMENT EXECUTE FUNCTION cp.consent_stepup_guard();
ALTER TABLE cp.consent_stepup ENABLE ROW LEVEL SECURITY; ALTER TABLE cp.consent_stepup FORCE ROW LEVEL SECURITY;
REVOKE ALL ON cp.consent_stepup FROM PUBLIC; REVOKE ALL ON cp.consent_stepup FROM cp_lookup, cp_consent_customer;

-- the ONE function that writes the challenge (issue and decide both call it, so they can never disagree)
CREATE OR REPLACE FUNCTION cp.consent_stepup_challenge(p_consent uuid, p_org uuid, p_case text, p_scope text, p_reason text, p_purpose text, p_user uuid, p_nonce bytea) RETURNS bytea LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog, pg_temp AS $f$
  SELECT sha256(convert_to(concat_ws('|', 'anexo-consent-stepup-v1', p_consent::text, p_org::text, p_case, p_scope, encode(sha256(convert_to(p_reason, 'UTF8')), 'hex'), p_purpose, p_user::text, encode(p_nonce, 'hex')), 'UTF8'))
$f$;

-- DOOR A (customer side only): issue a one-time challenge for approve, deny or revoke. Needs an ACTIVE owner or admin of THAT company and the right state.
CREATE OR REPLACE FUNCTION cp.consent_stepup_issue(p_consent uuid, p_user uuid, p_purpose text, p_nonce bytea) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE v_row cp.consent_inbox; v_ch bytea; v_id uuid; v_now timestamptz := clock_timestamp(); v_exp timestamptz; v_open integer;
BEGIN
  IF p_consent IS NULL OR p_user IS NULL OR p_purpose IS NULL OR p_purpose NOT IN ('approve', 'deny', 'revoke') OR p_nonce IS NULL OR octet_length(p_nonce) NOT BETWEEN 16 AND 64 THEN
    PERFORM cp.consent_note('refused', p_consent, NULL, 'customer', 'stepup: bad shape'); RETURN NULL;
  END IF;
  SELECT * INTO v_row FROM cp.consent_inbox WHERE consent_id = p_consent FOR SHARE;
  IF NOT FOUND THEN PERFORM cp.consent_note('refused', p_consent, NULL, 'customer', 'stepup: unknown request'); RETURN NULL; END IF;
  IF NOT cp.consent_is_approver(v_row.org_id, p_user) THEN
    PERFORM cp.consent_note('refused', p_consent, v_row.org_id, 'customer', 'stepup: not an active owner or admin of this company'); RETURN NULL;
  END IF;
  IF (p_purpose IN ('approve', 'deny') AND v_row.status <> 'requested') OR (p_purpose = 'revoke' AND (v_row.status <> 'approved' OR upper(v_row.access_window) <= v_now)) THEN
    PERFORM cp.consent_note('refused', p_consent, v_row.org_id, 'customer', 'stepup: request is not in the right state for ' || p_purpose); RETURN NULL;
  END IF;
  SELECT count(*) INTO v_open FROM cp.consent_stepup s WHERE s.consent_id = p_consent AND s.issued_to = p_user AND s.consumed_at IS NULL AND s.expires_at > v_now;
  IF v_open >= 5 THEN PERFORM cp.consent_note('refused', p_consent, v_row.org_id, 'customer', 'stepup: too many open challenges'); RETURN NULL; END IF;
  v_ch := cp.consent_stepup_challenge(p_consent, v_row.org_id, v_row.case_ref, v_row.scope, v_row.reason, p_purpose, p_user, p_nonce);
  v_exp := v_now + interval '120 seconds';
  INSERT INTO cp.consent_stepup (consent_id, org_id, purpose, issued_to, nonce, challenge, issued_at, expires_at) VALUES (p_consent, v_row.org_id, p_purpose, p_user, p_nonce, v_ch, v_now, v_exp) RETURNING id INTO v_id;
  PERFORM cp.consent_note('stepup_issued', p_consent, v_row.org_id, 'user ' || p_user::text, 'purpose ' || p_purpose || ' step ' || left(v_id::text, 8));
  RETURN jsonb_build_object('stepup', v_id, 'challenge', encode(v_ch, 'hex'), 'expires_at', floor(extract(epoch FROM v_exp))::bigint, 'purpose', p_purpose,
    'case_ref', v_row.case_ref, 'scope', v_row.scope, 'reason', v_row.reason, 'minutes', cp.consent_minutes(v_row.scope));
END $f$;

-- internal: consume a challenge exactly once. Returns the closed outcome word; never called by a role.
CREATE OR REPLACE FUNCTION cp.consent_stepup_consume(p_stepup uuid, p_user uuid, p_purpose text, p_digest text) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE v_s cp.consent_stepup; v_row cp.consent_inbox;
BEGIN
  IF p_stepup IS NULL OR p_user IS NULL OR p_digest IS NULL OR p_digest !~ '^[0-9a-f]{32,128}$' THEN RETURN 'bad_shape'; END IF;
  SELECT * INTO v_s FROM cp.consent_stepup WHERE id = p_stepup FOR UPDATE;
  IF NOT FOUND THEN RETURN 'unknown'; END IF;
  IF v_s.issued_to <> p_user THEN RETURN 'wrong_user'; END IF;
  IF v_s.purpose <> p_purpose THEN RETURN 'wrong_purpose'; END IF;
  IF v_s.consumed_at IS NOT NULL THEN RETURN 'replayed'; END IF;
  IF v_s.expires_at <= clock_timestamp() THEN RETURN 'expired'; END IF;
  SELECT * INTO v_row FROM cp.consent_inbox WHERE consent_id = v_s.consent_id FOR UPDATE;
  IF cp.consent_stepup_challenge(v_row.consent_id, v_row.org_id, v_row.case_ref, v_row.scope, v_row.reason, v_s.purpose, v_s.issued_to, v_s.nonce) IS DISTINCT FROM v_s.challenge THEN RETURN 'mismatch'; END IF;
  UPDATE cp.consent_stepup SET consumed_at = clock_timestamp(), consumed_digest = p_digest, consumed_xact = pg_current_xact_id() WHERE id = p_stepup;
  PERFORM cp.consent_note('stepup_used', v_s.consent_id, v_s.org_id, 'user ' || p_user::text, 'purpose ' || v_s.purpose || ' step ' || left(p_stepup::text, 8));
  RETURN 'ok';
END $f$;

-- AD25 doors, CARRIED FORWARD with one proof check each (same signature, same grants)
CREATE OR REPLACE FUNCTION cp.consent_decide(p_consent uuid, p_user uuid, p_decision text, p_passkey_digest text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE v_row cp.consent_inbox; v_now timestamptz := clock_timestamp(); v_hash text; v_kind text;
BEGIN
  IF p_decision NOT IN ('approve', 'deny') OR p_passkey_digest IS NULL OR p_passkey_digest !~ '^[0-9a-f]{32,128}$' THEN PERFORM cp.consent_note('refused', p_consent, NULL, 'customer', 'decide: bad shape'); RETURN NULL; END IF;
  IF NOT EXISTS (SELECT 1 FROM cp.consent_stepup s WHERE s.consent_id = p_consent AND s.issued_to = p_user AND s.purpose = p_decision AND s.consumed_xact = pg_current_xact_id() AND s.consumed_digest = p_passkey_digest) THEN
    PERFORM cp.consent_note('refused', p_consent, NULL, 'customer', 'decide: no step-up proof (use the bound door)'); RETURN NULL;
  END IF;
  SELECT * INTO v_row FROM cp.consent_inbox WHERE consent_id = p_consent FOR UPDATE;
  IF NOT FOUND OR v_row.status <> 'requested' THEN PERFORM cp.consent_note('refused', p_consent, NULL, 'customer', 'decide: not a waiting request'); RETURN NULL; END IF;
  IF NOT cp.consent_is_approver(v_row.org_id, p_user) THEN
    PERFORM cp.consent_note('refused', p_consent, v_row.org_id, 'customer', 'decide: not an active owner or admin of this company'); RETURN NULL;
  END IF;
  v_kind := CASE p_decision WHEN 'approve' THEN 'approved' ELSE 'denied' END;
  PERFORM cp.consent_note(v_kind, p_consent, v_row.org_id, 'user ' || p_user::text, 'passkey ' || left(p_passkey_digest, 16));
  SELECT encode(l.hash, 'hex') INTO v_hash FROM cp.consent_ledger l ORDER BY l.id DESC LIMIT 1;
  UPDATE cp.consent_inbox SET status = v_kind, decided_at = v_now, decided_by = p_user, passkey_digest = p_passkey_digest, decision_hash = v_hash,
    access_window = CASE WHEN v_kind = 'approved' THEN tstzrange(v_now, v_now + make_interval(mins => cp.consent_minutes(v_row.scope)), '[)') ELSE NULL END
    WHERE consent_id = p_consent;
  RETURN jsonb_build_object('consent', p_consent, 'status', v_kind, 'decision_ref', v_hash);
END $f$;

CREATE OR REPLACE FUNCTION cp.consent_revoke(p_consent uuid, p_user uuid, p_passkey_digest text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE v_row cp.consent_inbox; v_now timestamptz := clock_timestamp();
BEGIN
  IF p_passkey_digest IS NULL OR p_passkey_digest !~ '^[0-9a-f]{32,128}$' THEN PERFORM cp.consent_note('refused', p_consent, NULL, 'customer', 'revoke: bad shape'); RETURN NULL; END IF;
  IF NOT EXISTS (SELECT 1 FROM cp.consent_stepup s WHERE s.consent_id = p_consent AND s.issued_to = p_user AND s.purpose = 'revoke' AND s.consumed_xact = pg_current_xact_id() AND s.consumed_digest = p_passkey_digest) THEN
    PERFORM cp.consent_note('refused', p_consent, NULL, 'customer', 'revoke: no step-up proof (use the bound door)'); RETURN NULL;
  END IF;
  SELECT * INTO v_row FROM cp.consent_inbox WHERE consent_id = p_consent FOR UPDATE;
  IF NOT FOUND OR v_row.status <> 'approved' OR upper(v_row.access_window) <= v_now THEN PERFORM cp.consent_note('refused', p_consent, NULL, 'customer', 'revoke: no live window'); RETURN NULL; END IF;
  IF NOT cp.consent_is_approver(v_row.org_id, p_user) THEN
    PERFORM cp.consent_note('refused', p_consent, v_row.org_id, 'customer', 'revoke: not an active owner or admin of this company'); RETURN NULL;
  END IF;
  PERFORM cp.consent_note('revoked', p_consent, v_row.org_id, 'user ' || p_user::text, 'passkey ' || left(p_passkey_digest, 16));
  UPDATE cp.consent_inbox SET status = 'revoked', access_window = tstzrange(lower(access_window), v_now, '[)'), decided_by = p_user, passkey_digest = p_passkey_digest WHERE consent_id = p_consent;
  RETURN jsonb_build_object('consent', p_consent, 'status', 'revoked');
END $f$;

-- DOOR B (customer side only): approve or deny with the one-time challenge. Closed outcome word in every answer.
CREATE OR REPLACE FUNCTION cp.consent_decide_bound(p_stepup uuid, p_user uuid, p_decision text, p_passkey_digest text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE v_word text; v_consent uuid; v_r jsonb;
BEGIN
  IF p_decision IS NULL OR p_decision NOT IN ('approve', 'deny') THEN RETURN jsonb_build_object('outcome', 'bad_shape'); END IF;
  v_word := cp.consent_stepup_consume(p_stepup, p_user, p_decision, p_passkey_digest);
  SELECT s.consent_id INTO v_consent FROM cp.consent_stepup s WHERE s.id = p_stepup;
  IF v_word <> 'ok' THEN PERFORM cp.consent_note('refused', v_consent, NULL, 'customer', 'decide: ' || v_word); RETURN jsonb_build_object('outcome', v_word); END IF;
  v_r := cp.consent_decide(v_consent, p_user, p_decision, p_passkey_digest);
  IF v_r IS NULL THEN RETURN jsonb_build_object('outcome', 'not_waiting'); END IF;
  RETURN jsonb_build_object('outcome', 'ok', 'consent', v_consent, 'status', v_r ->> 'status', 'decision_ref', v_r ->> 'decision_ref');
END $f$;

-- DOOR C (customer side only): close a live window at once, with the one-time challenge.
CREATE OR REPLACE FUNCTION cp.consent_revoke_bound(p_stepup uuid, p_user uuid, p_passkey_digest text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp SET statement_timeout = '5s' AS $f$
DECLARE v_word text; v_consent uuid; v_r jsonb;
BEGIN
  v_word := cp.consent_stepup_consume(p_stepup, p_user, 'revoke', p_passkey_digest);
  SELECT s.consent_id INTO v_consent FROM cp.consent_stepup s WHERE s.id = p_stepup;
  IF v_word <> 'ok' THEN PERFORM cp.consent_note('refused', v_consent, NULL, 'customer', 'revoke: ' || v_word); RETURN jsonb_build_object('outcome', v_word); END IF;
  v_r := cp.consent_revoke(v_consent, p_user, p_passkey_digest);
  IF v_r IS NULL THEN RETURN jsonb_build_object('outcome', 'not_waiting'); END IF;
  RETURN jsonb_build_object('outcome', 'ok', 'consent', v_consent, 'status', v_r ->> 'status');
END $f$;

-- SELF-AUDIT (read only, counts only): violations of every invariant, from the real rows.
CREATE OR REPLACE FUNCTION cp.consent_stepup_audit() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp SET statement_timeout = '5s' AS $f$
  SELECT jsonb_build_object(
    'company_mismatch', (SELECT count(*) FROM cp.consent_stepup s JOIN cp.consent_inbox i ON i.consent_id = s.consent_id WHERE i.org_id <> s.org_id),
    'used_after_expiry', (SELECT count(*) FROM cp.consent_stepup s WHERE s.consumed_at > s.expires_at),
    'longer_than_120s', (SELECT count(*) FROM cp.consent_stepup s WHERE s.expires_at - s.issued_at > interval '120 seconds'),
    'decided_without_proof_after_first_step', (SELECT count(*) FROM cp.consent_inbox i WHERE i.status IN ('approved', 'denied', 'revoked') AND i.decided_at >= (SELECT min(s.issued_at) FROM cp.consent_stepup s)
       AND NOT EXISTS (SELECT 1 FROM cp.consent_stepup s WHERE s.consent_id = i.consent_id AND s.issued_to = i.decided_by AND s.consumed_at IS NOT NULL AND s.consumed_digest = i.passkey_digest)),
    'open_challenges', (SELECT count(*) FROM cp.consent_stepup s WHERE s.consumed_at IS NULL AND s.expires_at > clock_timestamp()))
$f$;

REVOKE ALL ON FUNCTION cp.consent_stepup_challenge(uuid, uuid, text, text, text, text, uuid, bytea), cp.consent_stepup_guard(), cp.consent_stepup_consume(uuid, uuid, text, text),
  cp.consent_stepup_issue(uuid, uuid, text, bytea), cp.consent_decide_bound(uuid, uuid, text, text), cp.consent_revoke_bound(uuid, uuid, text), cp.consent_stepup_audit() FROM PUBLIC, cp_lookup, cp_consent_customer;
GRANT EXECUTE ON FUNCTION cp.consent_stepup_issue(uuid, uuid, text, bytea), cp.consent_decide_bound(uuid, uuid, text, text), cp.consent_revoke_bound(uuid, uuid, text) TO cp_consent_customer;
GRANT EXECUTE ON FUNCTION cp.consent_stepup_audit() TO cp_consent_customer;
-- defence in depth: the customer role reaches decide and revoke ONLY through the bound doors (AD25 grants them again on its next run, this file runs after it)
REVOKE EXECUTE ON FUNCTION cp.consent_decide(uuid, uuid, text, text), cp.consent_revoke(uuid, uuid, text) FROM cp_consent_customer;

-- SELFTEST (rolled back)
CREATE FUNCTION pg_temp.ad41_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD41 selftest: %', msg USING ERRCODE = 'P0BD1'; END IF; END $f$;
DO $$
DECLARE o1 uuid := gen_random_uuid(); o2 uuid := gen_random_uuid(); u_admin uuid := gen_random_uuid(); u_member uuid := gen_random_uuid(); u_other uuid := gen_random_uuid();
        c1 uuid := gen_random_uuid(); c2 uuid := gen_random_uuid(); n bytea := decode(repeat('0a', 16), 'hex'); dg text := repeat('cd', 32);
        s jsonb; s2 jsonb; r jsonb; failed boolean; k integer; v_id uuid; st uuid; row_i cp.consent_inbox;
BEGIN
  INSERT INTO public.orgs (id, name) VALUES (o1, 'cp41-a-' || o1), (o2, 'cp41-b-' || o2);
  CREATE TEMP TABLE cp41_approvers (org uuid, usr uuid) ON COMMIT DROP;
  INSERT INTO cp41_approvers VALUES (o1, u_admin), (o2, u_other);
  EXECUTE 'CREATE OR REPLACE FUNCTION cp.consent_is_approver(p_org uuid, p_user uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $x$ SELECT EXISTS (SELECT 1 FROM pg_temp.cp41_approvers a WHERE a.org = p_org AND a.usr = p_user) $x$';
  PERFORM cp.consent_push(c1, o1::text, 'CASE-4101', 'metadata', 'customer says mail is missing since noon');
  PERFORM cp.consent_push(c2, o1::text, 'CASE-4102', 'content', 'customer asked us to look at the bounced message');
  -- refusals first
  PERFORM pg_temp.ad41_ok(cp.consent_stepup_issue(c1, u_admin, 'everything', n) IS NULL, 'a purpose outside approve, deny, revoke is refused');
  PERFORM pg_temp.ad41_ok(cp.consent_stepup_issue(c1, u_admin, 'approve', decode('0a0b', 'hex')) IS NULL, 'a short nonce is refused');
  PERFORM pg_temp.ad41_ok(cp.consent_stepup_issue(c1, u_member, 'approve', n) IS NULL, 'a plain member cannot start an approval');
  PERFORM pg_temp.ad41_ok(cp.consent_stepup_issue(c1, u_other, 'approve', n) IS NULL, 'an admin of ANOTHER company cannot start an approval');
  PERFORM pg_temp.ad41_ok(cp.consent_stepup_issue(gen_random_uuid(), u_admin, 'approve', n) IS NULL, 'an unknown request is refused');
  PERFORM pg_temp.ad41_ok(cp.consent_stepup_issue(c1, u_admin, 'revoke', n) IS NULL, 'a waiting request cannot be revoked');
  -- the good path
  s := cp.consent_stepup_issue(c1, u_admin, 'approve', n);
  PERFORM pg_temp.ad41_ok(s IS NOT NULL AND length(s ->> 'challenge') = 64 AND (s ->> 'expires_at')::bigint <= floor(extract(epoch FROM clock_timestamp()))::bigint + 120, 'the admin gets a 64-hex challenge that ends within 120 seconds');
  SELECT * INTO row_i FROM cp.consent_inbox WHERE consent_id = c1;
  PERFORM pg_temp.ad41_ok(s ->> 'challenge' = encode(cp.consent_stepup_challenge(c1, o1, row_i.case_ref, row_i.scope, row_i.reason, 'approve', u_admin, n), 'hex'), 'the challenge equals the one rebuilt from the stored request');
  PERFORM pg_temp.ad41_ok(cp.consent_decide(c1, u_admin, 'approve', dg) IS NULL, 'the old direct door refuses without a consumed step-up');
  st := (s ->> 'stepup')::uuid;
  PERFORM pg_temp.ad41_ok(cp.consent_decide_bound(st, u_member, 'approve', dg) ->> 'outcome' = 'wrong_user', 'another person cannot use the challenge');
  PERFORM pg_temp.ad41_ok(cp.consent_decide_bound(st, u_admin, 'deny', dg) ->> 'outcome' = 'wrong_purpose', 'an approve challenge cannot deny');
  PERFORM pg_temp.ad41_ok(cp.consent_decide_bound(st, u_admin, 'approve', 'nope') ->> 'outcome' = 'bad_shape', 'a bad passkey digest is refused');
  PERFORM pg_temp.ad41_ok(cp.consent_decide_bound(gen_random_uuid(), u_admin, 'approve', dg) ->> 'outcome' = 'unknown', 'an unknown challenge is refused');
  r := cp.consent_decide_bound(st, u_admin, 'approve', dg);
  PERFORM pg_temp.ad41_ok(r ->> 'outcome' = 'ok' AND r ->> 'status' = 'approved' AND length(r ->> 'decision_ref') > 10, 'the bound door approves and returns the decision reference');
  PERFORM pg_temp.ad41_ok((SELECT upper(access_window) - lower(access_window) FROM cp.consent_inbox WHERE consent_id = c1) = interval '60 minutes', 'the metadata window is exactly 60 minutes');
  PERFORM pg_temp.ad41_ok(cp.consent_decide_bound(st, u_admin, 'approve', dg) ->> 'outcome' = 'replayed', 'the same challenge cannot be used twice');
  -- expired and mismatched challenges (inserted as the owner, the only way to make them)
  INSERT INTO cp.consent_stepup (consent_id, org_id, purpose, issued_to, nonce, challenge, issued_at, expires_at)
    VALUES (c2, o1, 'approve', u_admin, n, cp.consent_stepup_challenge(c2, o1, 'CASE-4102', 'content', 'customer asked us to look at the bounced message', 'approve', u_admin, n), clock_timestamp() - interval '200 seconds', clock_timestamp() - interval '100 seconds') RETURNING id INTO v_id;
  PERFORM pg_temp.ad41_ok(cp.consent_decide_bound(v_id, u_admin, 'approve', dg) ->> 'outcome' = 'expired', 'an old challenge is expired');
  INSERT INTO cp.consent_stepup (consent_id, org_id, purpose, issued_to, nonce, challenge, issued_at, expires_at)
    VALUES (c2, o1, 'approve', u_admin, n, decode(repeat('aa', 32), 'hex'), clock_timestamp(), clock_timestamp() + interval '100 seconds') RETURNING id INTO v_id;
  PERFORM pg_temp.ad41_ok(cp.consent_decide_bound(v_id, u_admin, 'approve', dg) ->> 'outcome' = 'mismatch', 'a challenge that is not the hash of this request is refused');
  PERFORM pg_temp.ad41_ok((SELECT status FROM cp.consent_inbox WHERE consent_id = c2) = 'requested', 'refused challenges decide nothing');
  -- deny path
  s2 := cp.consent_stepup_issue(c2, u_admin, 'deny', n);
  r := cp.consent_decide_bound((s2 ->> 'stepup')::uuid, u_admin, 'deny', dg);
  PERFORM pg_temp.ad41_ok(r ->> 'outcome' = 'ok' AND r ->> 'status' = 'denied', 'the bound door denies');
  -- revoke path, flood limit, wrong purpose
  FOR k IN 1..5 LOOP s := cp.consent_stepup_issue(c1, u_admin, 'revoke', decode(lpad(k::text, 2, '0') || repeat('ee', 15), 'hex')); PERFORM pg_temp.ad41_ok(s IS NOT NULL, 'revoke challenge ' || k); END LOOP;
  PERFORM pg_temp.ad41_ok(cp.consent_stepup_issue(c1, u_admin, 'revoke', n) IS NULL, 'a sixth open challenge is refused (flood limit 5)');
  PERFORM pg_temp.ad41_ok(cp.consent_revoke_bound(st, u_admin, dg) ->> 'outcome' = 'wrong_purpose', 'an approve challenge cannot revoke');
  r := cp.consent_revoke_bound((s ->> 'stepup')::uuid, u_admin, dg);
  PERFORM pg_temp.ad41_ok(r ->> 'outcome' = 'ok' AND r ->> 'status' = 'revoked', 'the bound door revokes at once');
  -- structure
  failed := false; BEGIN UPDATE cp.consent_stepup SET expires_at = expires_at + interval '60 seconds' WHERE id = (s ->> 'stepup')::uuid; EXCEPTION WHEN insufficient_privilege THEN failed := true; END; PERFORM pg_temp.ad41_ok(failed, 'a used challenge cannot be edited');
  failed := false; BEGIN DELETE FROM cp.consent_stepup; EXCEPTION WHEN insufficient_privilege THEN failed := true; END; IF NOT failed THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad41_ok(failed, 'step-up DELETE refused');
  failed := false; BEGIN INSERT INTO cp.consent_stepup (consent_id, org_id, purpose, issued_to, nonce, challenge, issued_at, expires_at) VALUES (c2, o2, 'approve', u_admin, n, decode(repeat('bb', 32), 'hex'), clock_timestamp(), clock_timestamp() + interval '60 seconds'); EXCEPTION WHEN foreign_key_violation THEN failed := true; END; PERFORM pg_temp.ad41_ok(failed, 'a challenge of another company cannot be attached to the request (composite foreign key)');
  failed := false; BEGIN INSERT INTO cp.consent_stepup (consent_id, org_id, purpose, issued_to, nonce, challenge, issued_at, expires_at) VALUES (c2, o1, 'approve', u_admin, n, decode(repeat('bb', 32), 'hex'), clock_timestamp(), clock_timestamp() + interval '600 seconds'); EXCEPTION WHEN check_violation THEN failed := true; END; PERFORM pg_temp.ad41_ok(failed, 'a challenge longer than 120 seconds cannot exist');
  PERFORM pg_temp.ad41_ok((cp.consent_stepup_audit() ->> 'company_mismatch')::int = 0 AND (cp.consent_stepup_audit() ->> 'used_after_expiry')::int = 0 AND (cp.consent_stepup_audit() ->> 'decided_without_proof_after_first_step')::int = 0, 'the self-audit finds no violation in the real rows');
  PERFORM pg_temp.ad41_ok((SELECT count(*) FROM cp.consent_ledger WHERE kind = 'stepup_issued') = 7 AND (SELECT count(*) FROM cp.consent_ledger WHERE kind = 'stepup_used') = 3, 'the ledger holds one issued line per issued challenge (7) and exactly 3 used lines');
  PERFORM pg_temp.ad41_ok(cp.consent_ledger_verify(), 'the ledger chain verifies');
  PERFORM pg_temp.ad41_ok(NOT has_function_privilege('cp_lookup', 'cp.consent_decide_bound(uuid, uuid, text, text)', 'execute') AND NOT has_function_privilege('cp_lookup', 'cp.consent_stepup_issue(uuid, uuid, text, bytea)', 'execute') AND NOT has_function_privilege('public', 'cp.consent_revoke_bound(uuid, uuid, text)', 'execute'), 'the Control Plane role and PUBLIC cannot reach the bound doors');
  PERFORM pg_temp.ad41_ok(has_function_privilege('cp_consent_customer', 'cp.consent_decide_bound(uuid, uuid, text, text)', 'execute') AND NOT has_function_privilege('cp_consent_customer', 'cp.consent_decide(uuid, uuid, text, text)', 'execute') AND NOT has_function_privilege('cp_consent_customer', 'cp.consent_stepup_consume(uuid, uuid, text, text)', 'execute'), 'the customer role reaches decide only through the bound door');
  PERFORM cp.consent_note('selftest', NULL, NULL, 'cp41', '');
  RAISE EXCEPTION 'AD41 selftest done' USING ERRCODE = 'P0BD2';
EXCEPTION WHEN SQLSTATE 'P0BD2' THEN RAISE NOTICE 'AD41 selftest: ALL RULES PASSED (selftest rows rolled back)';
END $$;
COMMIT;
