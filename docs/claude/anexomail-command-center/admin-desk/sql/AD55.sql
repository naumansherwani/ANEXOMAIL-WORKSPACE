-- AD55 = AD01..AD54 CARRIED FORWARD (builds on AD53 bridge key, crossing and policy tables, AD54 reply record, AD10 escalation engine, AD01 laws).
-- AD55 (phase BL-29CC1-D3, SIDE: ADMIN DESK, his order 1 Dec 2026 23:50 "SHURU KERO"): the Desk half of "a founder escalation becomes a real case with its SLA". NEW file; AD10, AD53 and AD54 keep their code (only one CHECK list of AD53 is widened, see 2). Desk tables only (fadm_*), the desk_app role; NEVER a founder table, key or code (Desk Isolation law).
-- =====================================================================================================================================================================================================
-- WHAT IT ADDS:
--   1) desk.fadm_bridge_escalate(nonce_hash, key_id, created, request_id, company, reason, priority, note): the ONE write door of the bridge. Order: bridge on? -> closed fields? -> registered LIVE key? -> fresh (RFC 9421 created, 60 s past, 5 s future)? -> rate? -> replay? -> THE CROSSING IS WRITTEN FIRST -> only then the case, made by the existing AD10 engine desk.fadm_escalation_create (so its dedup, flood guard, event chain and outbox all apply).
--   2) the crossing purpose list becomes ('glance','escalate'): the AD53 CHECK is replaced in place by a wider named CHECK; rows and chain are untouched.
--   3) the BRIDGE PRINCIPAL: one non-login system account (role agent, no password, passkey required but none registered, address ends .invalid) that is the actor of bridge cases. It can never be an owner and can never sign in.
--   4) IDEMPOTENCY (IETF Idempotency-Key): desk.fadm_bridge_intake (append-only, forced RLS): request id UNIQUE with the SHA-256 of the payload. Same request id + same payload = the same case (duplicate true, no second case); same request id + different payload = conflict.
--   5) SLA: the answer carries the case number, the acknowledge TARGET minutes (AD10 fadm_escalation_target_min: urgent 15, high 60, normal 240; a target, never a promise) and the due time; the clock starts at intake.
--   6) 10 accepted escalations a minute at most (on top of the 30 crossings a minute of the whole bridge); ledger words bridge.escalate (priority word + case number only) and bridge.refused (closed reason word).
--   7) desk.fadm_bridge_intake_verify(): every intake row points at a real case and at a crossing of purpose escalate.
-- IDEMPOTENCY KEY POLICY (draft-ietf-httpapi-idempotency-key-header-07, read 1 Dec 2026): s2.2 key unique and never reused with another payload (here: request id UNIQUE, payload SHA-256 kept = the s2.4 fingerprint); s2.7 same key + different payload = 422 (Rust door maps the word conflict to 422); s2.6/2.7 a concurrent twin = 409 (here the advisory lock makes the twin wait and then answer the same case, stronger); s5 the key format is fixed and checked BEFORE any work (16-64 of A-Z a-z 0-9 _ -); s2.3 EXPIRY POLICY: a request id is NEVER forgotten (append-only intake), so a retry weeks later still returns the same case.
-- ADVANCE-RESEARCH: [BL-29CC1-D3] docs/claude/anexomail-command-center/admin-desk/D3-BL-29CC1-FEATURE-CHECKLIST-01DEC.md (D3-1, D3-4, D3-5, D3-6) + ALL-PHASES-IN-ORDER-24NOV.md "BL-29CC1-D3": IETF Idempotency-Key (same key + same payload = same result, same key + different payload = conflict), incident intake practice (one open problem one case, the SLA clock starts at intake, immutable audit line), RFC 9421 created + WIMSE nonce as in AD53/AD54. RULE 52 HYBRID: the Rust door verifies Ed25519 AND ML-DSA-65 before this door is ever called.
-- SCHEMA-FIRST: read before writing: AD53 (fadm_bridge_crossing with its UNIQUE nonce_hash and the chain trigger, fadm_bridge_key, fadm_bridge_on(), bridge_append_only(), the p_bridge_none policy and the selftest pattern copied here), AD54 (fadm_bridge_key_fp, the reply record), AD10 (fadm_escalation with request_id, company_ref, reason, priority, note; fadm_escalation_create; fadm_escalation_target_min), AD01 (fadm_owner, fadm_audit), AD02 (fadm_ledger_kind closed list).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD55-check.sql
-- WHAT IT NEVER DOES: it never stores a key, a signature, a nonce or the note outside the case itself: the intake row holds only the request id, the SHA-256 of the payload, the nonce hash, the key id and the case number. It never verifies a signature: the Rust door did, SQL records and enforces the rest.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh); the Desk app role gets the two doors, never a table right. PUBLIC has nothing. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: the founder side sender is F3; until the owner registers a key and switches the bridge on (D4 install), every call is refused with the word off.

DO $pf$ BEGIN
  IF to_regclass('desk.fadm_bridge_crossing') IS NULL OR to_regclass('desk.fadm_bridge_reply') IS NULL OR to_regclass('desk.fadm_escalation') IS NULL OR to_regprocedure('desk.fadm_escalation_create(uuid,text,text,text,text,text,text,text,text)') IS NULL OR to_regprocedure('desk.fadm_bridge_key_fp(text)') IS NULL THEN
    RAISE EXCEPTION 'AD55 needs AD10, AD53 and AD54 first' USING ERRCODE = 'P0BF0';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('bridge.escalate', 'info', 'BL-29CC1-D3 AD55: a founder escalation crossed the bridge and became a case (priority word and case number only)'),
  ('ad55.selftest', 'info', 'AD55')
ON CONFLICT (kind) DO NOTHING;

-- 2) THE CLOSED PURPOSE LIST: glance and escalate -------------------------------------------------------------------------------------------------------------------------------------------------------
DO $c$ DECLARE r record; BEGIN
  FOR r IN SELECT conname FROM pg_constraint WHERE conrelid = 'desk.fadm_bridge_crossing'::regclass AND contype = 'c' AND pg_get_constraintdef(oid) LIKE '%purpose%' AND conname <> 'fadm_bridge_crossing_purpose_two' LOOP
    EXECUTE format('ALTER TABLE desk.fadm_bridge_crossing DROP CONSTRAINT %I', r.conname);
  END LOOP;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'desk.fadm_bridge_crossing'::regclass AND conname = 'fadm_bridge_crossing_purpose_two') THEN
    ALTER TABLE desk.fadm_bridge_crossing ADD CONSTRAINT fadm_bridge_crossing_purpose_two CHECK (purpose IN ('glance', 'escalate'));
  END IF;
END $c$;

-- 3) THE BRIDGE PRINCIPAL (non-login system account, never an owner) ----------------------------------------------------------------------------------------------------------------------------------
INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active)
SELECT 'founder-bridge@bridge.invalid', 'Founder bridge', 'agent', NULL, true, 'active', true
WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_owner WHERE email = 'founder-bridge@bridge.invalid');

CREATE OR REPLACE FUNCTION desk.fadm_bridge_principal() RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT id FROM desk.fadm_owner WHERE email = 'founder-bridge@bridge.invalid' AND role = 'agent' AND pw_hash IS NULL
$f$;

-- 4) THE INTAKE RECORD (append-only; one row per request id) ------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_bridge_intake (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  request_id     text NOT NULL UNIQUE CHECK (request_id ~ '^[A-Za-z0-9_-]{16,64}$'),
  payload_sha256 bytea NOT NULL CHECK (octet_length(payload_sha256) = 32),
  nonce_hash     bytea NOT NULL UNIQUE REFERENCES desk.fadm_bridge_crossing (nonce_hash),
  key_id         text NOT NULL CHECK (key_id ~ '^[A-Za-z0-9_.:-]{3,64}$'),
  case_no        text NOT NULL REFERENCES desk.fadm_escalation (case_no),
  duplicate      boolean NOT NULL,
  priority       text NOT NULL CHECK (priority IN ('urgent', 'high', 'normal')),
  at             timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS fadm_bridge_intake_at ON desk.fadm_bridge_intake (at);
ALTER TABLE desk.fadm_bridge_intake ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_bridge_intake FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_bridge_intake FROM PUBLIC;
DROP TRIGGER IF EXISTS bridge_intake_ro ON desk.fadm_bridge_intake;
CREATE TRIGGER bridge_intake_ro BEFORE UPDATE OR DELETE ON desk.fadm_bridge_intake FOR EACH ROW EXECUTE FUNCTION desk.bridge_append_only();
DROP TRIGGER IF EXISTS bridge_intake_tr ON desk.fadm_bridge_intake;
CREATE TRIGGER bridge_intake_tr BEFORE TRUNCATE ON desk.fadm_bridge_intake FOR EACH STATEMENT EXECUTE FUNCTION desk.bridge_append_only();
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_bridge_intake' AND policyname = 'p_bridge_none') THEN
    CREATE POLICY p_bridge_none ON desk.fadm_bridge_intake FOR ALL USING (false) WITH CHECK (false);
  END IF;
END $p$;

-- 1) THE ONE WRITE DOOR ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_escalate(p_nonce_hash bytea, p_key_id text, p_created timestamptz, p_request_id text, p_company text, p_reason text, p_priority text, p_note text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
DECLARE w text; skew numeric; pr uuid; ph bytea; ex desk.fadm_bridge_intake; r jsonb; cn text; dup boolean; tm int; ca timestamptz;
BEGIN
  IF NOT desk.fadm_bridge_on() THEN PERFORM desk.fadm_audit(NULL, 'bridge.refused', jsonb_build_object('why', 'off')); RETURN jsonb_build_object('why', 'off'); END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.bridge_door', 0));   -- the same lock as the read door: one call at a time, the rate count and the replay check cannot race
  p_note := coalesce(p_note, '');
  IF p_key_id IS NULL OR p_key_id !~ '^[A-Za-z0-9_.:-]{3,64}$' OR p_nonce_hash IS NULL OR octet_length(p_nonce_hash) <> 32 OR p_created IS NULL THEN w := 'purpose';
  ELSIF p_request_id IS NULL OR p_request_id !~ '^[A-Za-z0-9_-]{16,64}$' OR p_company IS NULL OR p_company !~ '^[A-Za-z0-9_.:-]{3,64}$'
     OR p_reason IS NULL OR p_reason NOT IN ('payment_not_active','features_missing','limit_reached','grace_period','suspended','cannot_sign_in','mail_not_delivered','attachment_blocked','many_customers','other')
     OR p_priority IS NULL OR p_priority NOT IN ('urgent', 'high', 'normal') OR length(p_note) > 280
     OR p_note ~* '(promise|guarantee|definitely|refund|credit|compensat|discount|invoice|price|amount|iban|card number|[$£€])' THEN w := 'bad_input';   -- no-money-gate-ok -- the same words the AD10 engine refuses
  ELSIF NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_key WHERE key_id = p_key_id AND retired_at IS NULL) THEN w := 'key';
  ELSE
    skew := extract(epoch FROM (clock_timestamp() - p_created));
    IF skew > 60 OR skew < -5 THEN w := 'stale';
    ELSIF (SELECT count(*) FROM desk.fadm_bridge_crossing WHERE at > clock_timestamp() - interval '1 minute') >= 30 THEN w := 'rate';
    ELSIF (SELECT count(*) FROM desk.fadm_bridge_intake WHERE at > clock_timestamp() - interval '1 minute') >= 10 THEN w := 'rate';
    ELSIF EXISTS (SELECT 1 FROM desk.fadm_bridge_crossing WHERE nonce_hash = p_nonce_hash) THEN w := 'replay';
    END IF;
  END IF;
  IF w IS NOT NULL THEN PERFORM desk.fadm_audit(NULL, 'bridge.refused', jsonb_build_object('why', w)); RETURN jsonb_build_object('why', w); END IF;
  pr := desk.fadm_bridge_principal();
  IF pr IS NULL THEN PERFORM desk.fadm_audit(NULL, 'bridge.refused', jsonb_build_object('why', 'no_principal')); RETURN jsonb_build_object('why', 'no_principal'); END IF;
  ph := sha256(convert_to(p_company || '|' || p_reason || '|' || p_priority || '|' || p_note, 'UTF8'));
  -- the crossing is written FIRST (every call, also a retry: a retry is a real new crossing with its own one-time nonce)
  INSERT INTO desk.fadm_bridge_crossing (purpose, key_id, nonce_hash, prev_hash, row_hash) VALUES ('escalate', p_key_id, p_nonce_hash, decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex'));
  SELECT * INTO ex FROM desk.fadm_bridge_intake WHERE request_id = p_request_id;
  IF FOUND THEN
    IF ex.payload_sha256 <> ph THEN PERFORM desk.fadm_audit(NULL, 'bridge.refused', jsonb_build_object('why', 'conflict')); RETURN jsonb_build_object('why', 'conflict'); END IF;
    SELECT created_at INTO ca FROM desk.fadm_escalation WHERE case_no = ex.case_no;
    tm := desk.fadm_escalation_target_min(ex.priority);
    RETURN jsonb_build_object('why', 'ok', 'case_no', ex.case_no, 'duplicate', true, 'priority', ex.priority, 'target_minutes', tm, 'due_at', floor(extract(epoch FROM ca + make_interval(mins => tm)))::bigint);
  END IF;
  r := desk.fadm_escalation_create(pr, p_request_id, p_company, p_reason, p_priority, 'none', 'bridge:' || p_key_id, NULL, p_note);
  IF r IS NULL THEN RAISE EXCEPTION 'AD55: the escalation engine refused a checked call' USING ERRCODE = 'P0BF6'; END IF;   -- rolls the crossing back: no half state
  cn := r ->> 'case_no'; dup := coalesce((r ->> 'duplicate')::boolean, false);
  SELECT created_at, priority INTO ca, p_priority FROM desk.fadm_escalation WHERE case_no = cn;
  tm := desk.fadm_escalation_target_min(p_priority);
  INSERT INTO desk.fadm_bridge_intake (request_id, payload_sha256, nonce_hash, key_id, case_no, duplicate, priority) VALUES (p_request_id, ph, p_nonce_hash, p_key_id, cn, dup, p_priority);
  PERFORM desk.fadm_audit(NULL, 'bridge.escalate', jsonb_build_object('priority', p_priority, 'case_no', cn));
  RETURN jsonb_build_object('why', 'ok', 'case_no', cn, 'duplicate', dup, 'priority', p_priority, 'target_minutes', tm, 'due_at', floor(extract(epoch FROM ca + make_interval(mins => tm)))::bigint);
END $f$;

-- 7) THE VERIFIER -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_bridge_intake_verify() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT jsonb_build_object('why', 'ok', 'rows', (SELECT count(*) FROM desk.fadm_bridge_intake),
    'bad', (SELECT count(*) FROM desk.fadm_bridge_intake i WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_escalation e WHERE e.case_no = i.case_no AND e.request_id IS NOT NULL)
      OR NOT EXISTS (SELECT 1 FROM desk.fadm_bridge_crossing c WHERE c.nonce_hash = i.nonce_hash AND c.purpose = 'escalate')))
$f$;

REVOKE ALL ON FUNCTION desk.fadm_bridge_principal(), desk.fadm_bridge_escalate(bytea, text, timestamptz, text, text, text, text, text), desk.fadm_bridge_intake_verify() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  GRANT EXECUTE ON FUNCTION desk.fadm_bridge_escalate(bytea, text, timestamptz, text, text, text, text, text), desk.fadm_bridge_intake_verify() TO desk_app;
END IF; END $g$;

-- SELFTEST (rolled back; P0BF5 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad55_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD55 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; o2 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  k text := 'bridge-key-55'; fp bytea := sha256(convert_to('fp-' || sfx, 'UTF8')); r jsonb; n bytea; rid text := 'req' || substr(sfx, 1, 20); i integer; ok boolean; c0 bigint; ncase text; r2 jsonb;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o55-' || sfx || '@selftest.invalid', 'AD55 Owner', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a55-' || sfx || '@selftest.invalid', 'AD55 Agent', 'agent', NULL, true, 'active', true) RETURNING id INTO o2;
  c0 := (SELECT count(*) FROM desk.fadm_bridge_crossing);
  n := sha256(convert_to('n1' || sfx, 'UTF8'));
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_escalate(n, k, clock_timestamp(), rid, 'company-' || sfx, 'other', 'normal', '') ->> 'why' = 'off', 'the bridge is OFF by default');
  PERFORM pg_temp.ad55_ok((SELECT count(*) FROM desk.fadm_bridge_crossing) = c0, 'an off call writes no crossing');
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_policy_set(o, true) ->> 'why' = 'ok' AND desk.fadm_bridge_key_register(o, k, fp) ->> 'why' = 'ok', 'the owner switches the bridge on and registers a key');
  -- the principal: exists once, agent, no password, can never be an owner
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_principal() IS NOT NULL AND (SELECT role = 'agent' AND pw_hash IS NULL FROM desk.fadm_owner WHERE id = desk.fadm_bridge_principal()), 'the bridge principal is a non-login agent');
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_policy_set(desk.fadm_bridge_principal(), true) ->> 'why' = 'not_owner', 'the bridge principal can never switch the bridge');
  -- refusals before any crossing
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_escalate(n, 'no-such-key', clock_timestamp(), rid, 'company-' || sfx, 'other', 'normal', '') ->> 'why' = 'key', 'an unregistered key is refused');
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_escalate(n, k, clock_timestamp() - interval '90 seconds', rid, 'company-' || sfx, 'other', 'normal', '') ->> 'why' = 'stale', 'an old call is stale');
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_escalate(n, k, clock_timestamp() + interval '30 seconds', rid, 'company-' || sfx, 'other', 'normal', '') ->> 'why' = 'stale', 'a call from the future is stale');
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_escalate(n, k, clock_timestamp(), 'short', 'company-' || sfx, 'other', 'normal', '') ->> 'why' = 'bad_input', 'a short request id is refused');
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_escalate(n, k, clock_timestamp(), rid, 'company-' || sfx, 'bogus', 'normal', '') ->> 'why' = 'bad_input', 'an unknown reason is refused');
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_escalate(n, k, clock_timestamp(), rid, 'company-' || sfx, 'other', 'critical', '') ->> 'why' = 'bad_input', 'an unknown priority is refused');
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_escalate(n, k, clock_timestamp(), rid, 'company-' || sfx, 'other', 'normal', 'we promise a refund') ->> 'why' = 'bad_input', 'a money or promise note is refused');   -- no-money-gate-ok -- tests the AD10 word list
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_escalate(n, k, clock_timestamp(), rid, 'company-' || sfx, 'other', 'normal', repeat('a', 281)) ->> 'why' = 'bad_input', 'a long note is refused');
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_escalate(decode('00', 'hex'), k, clock_timestamp(), rid, 'company-' || sfx, 'other', 'normal', '') ->> 'why' = 'purpose', 'a bad nonce hash is refused');
  PERFORM pg_temp.ad55_ok((SELECT count(*) FROM desk.fadm_bridge_crossing) = c0, 'refusals write no crossing');
  IF desk.fadm_bridge_escalate(sha256(convert_to('q' || sfx, 'UTF8')), k, clock_timestamp(), rid, 'company-' || sfx, 'bogus', 'normal', '') ->> 'why' = 'ok' THEN RAISE EXCEPTION 'no refusal'; END IF;
  -- a good call
  r := desk.fadm_bridge_escalate(n, k, clock_timestamp(), rid, 'company-' || sfx, 'cannot_sign_in', 'urgent', 'Customer cannot sign in');
  PERFORM pg_temp.ad55_ok(r ->> 'why' = 'ok' AND (r ->> 'duplicate')::boolean IS FALSE AND r ->> 'case_no' IS NOT NULL AND (r ->> 'target_minutes')::int = 15 AND (r ->> 'due_at')::bigint > extract(epoch FROM clock_timestamp()) AND r ->> 'priority' = 'urgent', 'a good call makes a case with its SLA target');
  ncase := r ->> 'case_no';
  PERFORM pg_temp.ad55_ok((SELECT count(*) FROM desk.fadm_bridge_crossing WHERE purpose = 'escalate') = 1 AND (SELECT count(*) FROM desk.fadm_bridge_crossing) = c0 + 1, 'the crossing was written, purpose escalate');
  PERFORM pg_temp.ad55_ok((SELECT actor = desk.fadm_bridge_principal() AND priority = 'urgent' AND company_ref = 'company-' || sfx FROM desk.fadm_escalation WHERE case_no = ncase), 'the case is made by the bridge principal');
  PERFORM pg_temp.ad55_ok(EXISTS (SELECT 1 FROM desk.fadm_escalation_outbox ob JOIN desk.fadm_escalation e ON e.id = ob.case_id WHERE e.case_no = ncase), 'the case reached the AD10 outbox');
  PERFORM pg_temp.ad55_ok(EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.escalate' AND detail ->> 'case_no' = ncase) AND NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'bridge.escalate' AND detail::text LIKE '%cannot sign in%'), 'the ledger line has the case number and never the note');
  -- replay of the same nonce
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_escalate(n, k, clock_timestamp(), rid, 'company-' || sfx, 'cannot_sign_in', 'urgent', 'Customer cannot sign in') ->> 'why' = 'replay', 'the same nonce twice is a replay');
  -- idempotent retry (new nonce, same request id, same payload)
  r2 := desk.fadm_bridge_escalate(sha256(convert_to('n2' || sfx, 'UTF8')), k, clock_timestamp(), rid, 'company-' || sfx, 'cannot_sign_in', 'urgent', 'Customer cannot sign in');
  PERFORM pg_temp.ad55_ok(r2 ->> 'why' = 'ok' AND (r2 ->> 'duplicate')::boolean AND r2 ->> 'case_no' = ncase AND (SELECT count(*) FROM desk.fadm_escalation WHERE request_id = rid) = 1, 'a retry returns the same case and makes no second one');
  -- same request id, different payload = conflict
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_escalate(sha256(convert_to('n3' || sfx, 'UTF8')), k, clock_timestamp(), rid, 'company-' || sfx, 'cannot_sign_in', 'high', 'Customer cannot sign in') ->> 'why' = 'conflict', 'the same request id with another payload is a conflict');
  -- one problem one case: same company + same reason, new request id, inside the window
  r2 := desk.fadm_bridge_escalate(sha256(convert_to('n4' || sfx, 'UTF8')), k, clock_timestamp(), 'other' || substr(sfx, 1, 20), 'company-' || sfx, 'cannot_sign_in', 'urgent', 'again');
  PERFORM pg_temp.ad55_ok(r2 ->> 'why' = 'ok' AND (r2 ->> 'duplicate')::boolean AND r2 ->> 'case_no' = ncase, 'one open problem is one case');
  -- SLA words of the other priorities
  r2 := desk.fadm_bridge_escalate(sha256(convert_to('n5' || sfx, 'UTF8')), k, clock_timestamp(), 'hi' || substr(sfx, 1, 20), 'company-b-' || sfx, 'suspended', 'high', '');
  PERFORM pg_temp.ad55_ok((r2 ->> 'target_minutes')::int = 60, 'high = 60 minutes');
  r2 := desk.fadm_bridge_escalate(sha256(convert_to('n6' || sfx, 'UTF8')), k, clock_timestamp(), 'no' || substr(sfx, 1, 20), 'company-c-' || sfx, 'other', 'normal', '');
  PERFORM pg_temp.ad55_ok((r2 ->> 'target_minutes')::int = 240, 'normal = 240 minutes');
  -- the verifier and the append-only intake record
  PERFORM pg_temp.ad55_ok((desk.fadm_bridge_intake_verify() ->> 'bad')::int = 0 AND (desk.fadm_bridge_intake_verify() ->> 'rows')::int >= 4, 'every intake row points at a real case and an escalate crossing');
  ok := false; BEGIN UPDATE desk.fadm_bridge_intake SET duplicate = NOT duplicate; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad55_ok(ok, 'an intake row cannot change');
  ok := false; BEGIN DELETE FROM desk.fadm_bridge_intake; EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
  PERFORM pg_temp.ad55_ok(ok, 'an intake row cannot be deleted');
  -- the closed purpose list
  ok := false; BEGIN INSERT INTO desk.fadm_bridge_crossing (purpose, key_id, nonce_hash, prev_hash, row_hash) VALUES ('other', k, sha256(convert_to('x' || sfx, 'UTF8')), decode(repeat('00', 32), 'hex'), decode(repeat('00', 32), 'hex')); EXCEPTION WHEN check_violation THEN ok := true; END;
  PERFORM pg_temp.ad55_ok(ok, 'the purpose list is closed to glance and escalate');
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_counts('glance', sha256(convert_to('g1' || sfx, 'UTF8')), k, clock_timestamp()) ->> 'why' = 'ok', 'the read door still works');
  -- the rate: ten accepted escalations a minute, the eleventh is refused (the earlier calls already count)
  FOR i IN 1..12 LOOP
    r2 := desk.fadm_bridge_escalate(sha256(convert_to('r' || i || sfx, 'UTF8')), k, clock_timestamp(), 'rate' || lpad(i::text, 2, '0') || substr(sfx, 1, 16), 'company-r' || i || '-' || sfx, 'other', 'normal', '');
    EXIT WHEN r2 ->> 'why' <> 'ok';
  END LOOP;
  PERFORM pg_temp.ad55_ok(r2 ->> 'why' = 'rate', 'the escalation rate limit stops a flood');
  -- a retired key is refused
  PERFORM pg_temp.ad55_ok(desk.fadm_bridge_key_retire(o, k) ->> 'why' = 'ok' AND desk.fadm_bridge_escalate(sha256(convert_to('z' || sfx, 'UTF8')), k, clock_timestamp(), 'zz' || substr(sfx, 1, 22), 'company-z-' || sfx, 'other', 'normal', '') ->> 'why' = 'key', 'a retired key is refused');
  RAISE EXCEPTION 'AD55 selftest passed, rolling back' USING ERRCODE = 'P0BF5';
EXCEPTION WHEN SQLSTATE 'P0BF5' THEN RAISE NOTICE 'AD55 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
