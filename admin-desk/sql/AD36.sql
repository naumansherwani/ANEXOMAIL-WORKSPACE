-- AD36 (phase 1m B13 step T4I-5, COMPANY IDENTIFIER WRITE = PROPOSAL + CONFIRM), 29 Nov 2026 PKT. It carries AD35 forward: AD35 gave the Desk company_identifier_set / _end, which take the SECOND person as an argument, so one staff member could name any colleague and the colleague never had to agree. AD36 puts the second person in his OWN session: one person proposes, a DIFFERENT person confirms or denies, and only the confirmation calls the ONE writer. The app role loses direct execute on set / end.
-- ======================================================================================================================================================================================================
-- AD36 = AD35 (and AD34) CARRIED FORWARD. AD34 + AD35 stay exactly as they are; AD36 only adds on top. The only thing it takes away is the app role's direct execute on company_identifier_set / company_identifier_end (the loophole), and AD35-check.sql is updated to say so.
-- WHAT AD35 IS (its advance level): signed checkpoints of the transparency log (C2SP, Ed25519, RFC 9162 Merkle roots), bitemporal desk.fadm_company_identifier (two different people, one live holder per number, one live number per company per register), proven register shapes, preflight / naming-law / definer-hygiene doors, NOLOGIN owner desk_proof_owner.
-- HOW AD36 ADVANCES IT:
--   1) a two-person STATE MACHINE (NIST SP 800-53 AC-5, OWASP ASVS V4): desk.fadm_ident_proposal, forced RLS, closed to every client, pending -> exactly one end state, decider <> proposer by table CHECK AND by function word.
--   2) the confirmation is BOUND to the exact payload (Snowflake multi-party approval pattern): the checker's screen shows register + number + company and sends the 12-character payload hash it showed; a proposal that no longer matches answers 'changed'. One approval = one execution.
--   3) one deny ends it; the proposer can withdraw; 24 hours, then expiry (decision-time check + table CHECK + sweep); confirm and deny racing on one proposal queue on an advisory lock AND a row lock.
--   4) the confirmation goes through the ONE writer (company_identifier_set / _end re-check both people, the right, the shape, the one-live-holder rules); a refusing writer voids the proposal, nothing half-written.
--   5) the ledger (the installed hash-chained log) gets identp.* lines with closed keys only: ids, kind word, a 12-character hash, closed why words. NEVER the number.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 forced RLS, SECURITY DEFINER with pinned search_path and a NOLOGIN least-privilege owner, append-only guard trigger, partial unique indexes, advisory + row locks, SHA-256 payload binding, closed outcome words, selftest that rolls back. NIST AC-5, OWASP ASVS V4 + Logging.
-- =====================================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: AD35 (desk.fadm_company_identifier: id, tenant_id, registry_id, number_norm, shape_state, valid_from/valid_to, recorded_by, confirmed_by, ended_by, ended_why; the guard allows only closing a live row; company_identifier_set(actor, second, tenant, registry, number) returns (outcome, identifier_id) with outcome recorded / already / refusal words; company_identifier_end(actor, second, id, why) returns ended / already / refusal words; company_identifier_refuse; desk.registry_check; desk.registry_normalise; desk_proof_owner and its policies), AD34 (desk.fadm_bind_proposal + fadm_bind_decide = the state-machine style copied here; desk.fadm_bind_may = the case.assign right; desk.fadm_registry_kind), AD01 (desk.fadm_owner, desk.fadm_ledger_kind, desk.fadm_audit).
-- ADVANCE-RESEARCH: [1m] B13 T4I-5 (29 Nov 2026 web search; docs/claude/anexomail-command-center/admin-desk/D6-B13-T4I5-IDENT-PROPOSAL-RESEARCH-LIST-29NOV.md): (1) NIST SP 800-53 AC-5 + OWASP ASVS V4: creator never approves, enforced on the server; (2) Snowflake multi-party approval: a request is bound to the exact original statement, one approval = one execution, one reject ends it, a limited window; (3) maker-checker / four-eyes: the checker must see the exact payload; (4) the installed T4a state machine (advisory lock + SELECT FOR UPDATE, guard trigger, sweep only moves pending -> expired).
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/TENANT-IDENTITY-CONSENT-DECISION-24NOV.md and D6-B13-T4I-REGISTRATION-NUMBERS-PLAN-25NOV.md (a company's registry number is written only by two different people, never a silent guess).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD36-check.sql
-- WHAT IT ADDS (AD01..AD35 unchanged): desk.fadm_ident_proposal (+ guard + partial unique indexes), ledger kinds identp.proposed / identp.confirmed / identp.denied / identp.withdrawn / identp.expired / identp.refused, and the doors company_identifier_propose_set, company_identifier_propose_end, company_identifier_decide, company_identifier_withdraw, company_identifier_pending (reader), company_identifier_sweep. All owned by desk_proof_owner.
-- WHO MAY DO WHAT: propose, decide and withdraw need an ACTIVE person holding case.assign on the desk department (the same right AD34 / AD35 use); the decider is never the proposer; at most 5 open proposals per proposer; one open proposal per (company, register), per (register, number) and per identifier to end; a proposal lives 24 hours. The pending reader needs the same right.
-- HONEST LIMITS: this file proves the two-people workflow and that the write goes through the ONE writer. That the company UUID is a real company is proved by the Rust door asking the Control Plane (T4e) before it calls a propose door; the database refuses only a NULL or nil UUID. The screen for this flow is the next sub-phase (T4I-6).

-- 0) PREFLIGHT (fail fast with the missing names, never a cryptic 42P01) -----------------------------------------------------------------------------------------------------------------------
DO $pf$ DECLARE miss text[] := ARRAY[]::text[];
BEGIN
  IF to_regclass('desk.fadm_company_identifier') IS NULL THEN miss := array_append(miss, 'AD35 desk.fadm_company_identifier'::text); END IF;
  IF to_regclass('desk.fadm_registry_kind') IS NULL THEN miss := array_append(miss, 'AD34 desk.fadm_registry_kind'::text); END IF;
  IF to_regclass('desk.fadm_owner') IS NULL THEN miss := array_append(miss, 'AD01 desk.fadm_owner'::text); END IF;
  IF to_regprocedure('desk.company_identifier_set(uuid,uuid,uuid,bigint,text)') IS NULL THEN miss := array_append(miss, 'AD35 desk.company_identifier_set'::text); END IF;
  IF to_regprocedure('desk.company_identifier_end(uuid,uuid,bigint,text)') IS NULL THEN miss := array_append(miss, 'AD35 desk.company_identifier_end'::text); END IF;
  IF to_regprocedure('desk.registry_check(bigint,text)') IS NULL THEN miss := array_append(miss, 'AD34 desk.registry_check'::text); END IF;
  IF to_regprocedure('desk.registry_normalise(text)') IS NULL THEN miss := array_append(miss, 'AD35 desk.registry_normalise'::text); END IF;
  IF to_regprocedure('desk.fadm_bind_may(uuid)') IS NULL THEN miss := array_append(miss, 'AD34 desk.fadm_bind_may'::text); END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_proof_owner') THEN miss := array_append(miss, 'AD35 role desk_proof_owner'::text); END IF;
  IF cardinality(miss) > 0 THEN RAISE EXCEPTION 'AD36 needs AD01..AD35 first, missing: %', array_to_string(miss, ', ') USING ERRCODE = 'P0AY0'; END IF;
END $pf$;

-- A) ledger kinds ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('identp.proposed', 'notice', 'B13 T4I-5: a company registry number (or the end of one) was proposed (ids, kind word and a 12-character hash only)'),
  ('identp.confirmed', 'notice', 'B13 T4I-5: a second person confirmed it and the one writer recorded or ended the number'),
  ('identp.denied', 'notice', 'B13 T4I-5: a second person denied the proposal'),
  ('identp.withdrawn', 'info', 'B13 T4I-5: the proposer took the proposal back'),
  ('identp.expired', 'info', 'B13 T4I-5: a proposal passed its 24 hours'),
  ('identp.refused', 'high', 'B13 T4I-5: a propose / decide / withdraw call was refused (closed reason word)')
ON CONFLICT (kind) DO NOTHING;

-- B) the proposal table -------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_ident_proposal (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  kind         text NOT NULL CHECK (kind IN ('set', 'end')),
  tenant_id    uuid,
  registry_id  bigint REFERENCES desk.fadm_registry_kind(id),
  number_norm  text,
  identifier_id bigint REFERENCES desk.fadm_company_identifier(id),
  end_why      text,
  payload_hash text NOT NULL CHECK (payload_hash ~ '^[0-9a-f]{12}$'),
  proposer     uuid NOT NULL REFERENCES desk.fadm_owner(id),
  proposed_at  timestamptz NOT NULL DEFAULT now(),
  expires_at   timestamptz NOT NULL DEFAULT now() + interval '24 hours',
  status       text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'denied', 'expired', 'withdrawn', 'void')),
  decided_by   uuid REFERENCES desk.fadm_owner(id),
  decided_at   timestamptz,
  CONSTRAINT ident_proposal_payload_by_kind CHECK (
    (kind = 'set' AND tenant_id IS NOT NULL AND tenant_id <> '00000000-0000-0000-0000-000000000000'::uuid AND registry_id IS NOT NULL AND number_norm ~ '^[A-Z0-9./_:()+&#@]{1,64}$' AND identifier_id IS NULL AND end_why IS NULL)
    OR (kind = 'end' AND identifier_id IS NOT NULL AND end_why IN ('withdrawn', 'wrong') AND tenant_id IS NULL AND registry_id IS NULL AND number_norm IS NULL)),
  CONSTRAINT ident_proposal_window CHECK (expires_at > proposed_at AND expires_at <= proposed_at + interval '24 hours'),
  CONSTRAINT ident_proposal_two_people CHECK (status NOT IN ('confirmed', 'denied') OR (decided_by IS NOT NULL AND decided_by <> proposer)),
  CONSTRAINT ident_proposal_withdraw_by_proposer CHECK (status <> 'withdrawn' OR decided_by = proposer),
  CONSTRAINT ident_proposal_system_end CHECK (status NOT IN ('pending', 'expired', 'void') OR decided_by IS NULL),
  CONSTRAINT ident_proposal_decided_at CHECK ((status = 'pending') = (decided_at IS NULL)),
  CONSTRAINT ident_proposal_no_late_confirm CHECK (status <> 'confirmed' OR decided_at <= expires_at)
);
-- one open proposal per (company, register), per (register, number), per identifier to end (partial unique indexes: only pending rows compete)
CREATE UNIQUE INDEX IF NOT EXISTS ident_proposal_one_open_set ON desk.fadm_ident_proposal (tenant_id, registry_id) WHERE status = 'pending' AND kind = 'set';
CREATE UNIQUE INDEX IF NOT EXISTS ident_proposal_one_open_number ON desk.fadm_ident_proposal (registry_id, number_norm) WHERE status = 'pending' AND kind = 'set';
CREATE UNIQUE INDEX IF NOT EXISTS ident_proposal_one_open_end ON desk.fadm_ident_proposal (identifier_id) WHERE status = 'pending' AND kind = 'end';
CREATE INDEX IF NOT EXISTS ident_proposal_open_by ON desk.fadm_ident_proposal (proposer) WHERE status = 'pending';
CREATE INDEX IF NOT EXISTS ident_proposal_recent ON desk.fadm_ident_proposal (proposed_at DESC);
ALTER TABLE desk.fadm_ident_proposal ENABLE ROW LEVEL SECURITY;
ALTER TABLE desk.fadm_ident_proposal FORCE ROW LEVEL SECURITY;
REVOKE ALL ON desk.fadm_ident_proposal FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_ident_proposal' AND policyname = 'p_ident_proposal_none') THEN
    CREATE POLICY p_ident_proposal_none ON desk.fadm_ident_proposal FOR ALL USING (false) WITH CHECK (false);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = 'fadm_ident_proposal' AND policyname = 'p_proof_owner') THEN
    CREATE POLICY p_proof_owner ON desk.fadm_ident_proposal FOR ALL TO desk_proof_owner USING (true) WITH CHECK (true);
  END IF;
END $p$;
COMMENT ON TABLE desk.fadm_ident_proposal IS 'AD36: proposals to record (set) or end (end) a company registry number. One open per company+register, per register+number, per identifier; 24 h life; pending -> exactly one end state (guard trigger); decider <> proposer (CHECK); payload bound by a 12-character hash; never read or written by a client role.';

CREATE OR REPLACE FUNCTION desk.ident_proposal_guard() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog AS $f$
BEGIN
  IF TG_OP IN ('DELETE', 'TRUNCATE') THEN RAISE EXCEPTION 'desk.fadm_ident_proposal is append-only (% refused)', TG_OP USING ERRCODE = 'insufficient_privilege'; END IF;
  IF OLD.status <> 'pending' THEN RAISE EXCEPTION 'a decided proposal never changes' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF NEW.status = 'pending' THEN RAISE EXCEPTION 'a pending proposal may only move to an end state' USING ERRCODE = 'insufficient_privilege'; END IF;
  IF (NEW.id, NEW.kind, NEW.tenant_id, NEW.registry_id, NEW.number_norm, NEW.identifier_id, NEW.end_why, NEW.payload_hash, NEW.proposer, NEW.proposed_at, NEW.expires_at)
     IS DISTINCT FROM (OLD.id, OLD.kind, OLD.tenant_id, OLD.registry_id, OLD.number_norm, OLD.identifier_id, OLD.end_why, OLD.payload_hash, OLD.proposer, OLD.proposed_at, OLD.expires_at)
    THEN RAISE EXCEPTION 'only the end state may change' USING ERRCODE = 'insufficient_privilege'; END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS ident_proposal_guard ON desk.fadm_ident_proposal;
CREATE TRIGGER ident_proposal_guard BEFORE UPDATE OR DELETE ON desk.fadm_ident_proposal FOR EACH ROW EXECUTE FUNCTION desk.ident_proposal_guard();
DROP TRIGGER IF EXISTS ident_proposal_guard_t ON desk.fadm_ident_proposal;
CREATE TRIGGER ident_proposal_guard_t BEFORE TRUNCATE ON desk.fadm_ident_proposal FOR EACH STATEMENT EXECUTE FUNCTION desk.ident_proposal_guard();

-- C) helpers --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the payload hash both people see: 12 hex characters of SHA-256 over the exact fields (kind, company, register, normalised number, identifier, end reason)
CREATE OR REPLACE FUNCTION desk.ident_payload_hash(p_kind text, p_tenant uuid, p_registry bigint, p_number text, p_identifier bigint, p_why text) RETURNS text LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $f$
  SELECT left(encode(sha256(convert_to(concat_ws('|', COALESCE(p_kind, ''), COALESCE(p_tenant::text, ''), COALESCE(p_registry::text, ''), COALESCE(p_number, ''), COALESCE(p_identifier::text, ''), COALESCE(p_why, '')), 'UTF8')), 'hex'), 12)
$f$;
CREATE OR REPLACE FUNCTION desk.ident_active(p_actor uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT p_actor IS NOT NULL AND EXISTS (SELECT 1 FROM desk.fadm_owner o WHERE o.id = p_actor AND o.status = 'active')
$f$;
CREATE OR REPLACE FUNCTION desk.ident_proposal_refuse(p_actor uuid, p_step text, p_word text) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
BEGIN PERFORM desk.fadm_audit(p_actor, 'identp.refused', jsonb_build_object('step', p_step, 'why', p_word)); RETURN p_word; END $f$;

-- expire the stale open proposals; every expiry is a ledger line; returns how many ---------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.company_identifier_sweep() RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE r record; n integer := 0;
BEGIN
  FOR r IN SELECT * FROM desk.fadm_ident_proposal WHERE status = 'pending' AND expires_at <= now() ORDER BY expires_at LIMIT 200 FOR UPDATE SKIP LOCKED LOOP
    UPDATE desk.fadm_ident_proposal SET status = 'expired', decided_at = now() WHERE id = r.id;
    PERFORM desk.fadm_audit(NULL, 'identp.expired', jsonb_build_object('proposal', r.id, 'what', r.kind));
    n := n + 1;
  END LOOP;
  RETURN n;
END $f$;

-- D) PROPOSE a number ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.company_identifier_propose_set(p_actor uuid, p_tenant uuid, p_registry bigint, p_number text)
RETURNS TABLE (outcome text, proposal_id uuid, payload_hash text) LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE why text; n text; chk text; holder uuid; nid uuid; h text;
BEGIN
  IF NOT desk.ident_active(p_actor) THEN why := 'not_active_staff';
  ELSIF NOT desk.fadm_bind_may(p_actor) THEN why := 'no_right';
  ELSIF p_tenant IS NULL OR p_tenant = '00000000-0000-0000-0000-000000000000'::uuid THEN why := 'bad_tenant';
  ELSIF p_registry IS NULL OR NOT EXISTS (SELECT 1 FROM desk.fadm_registry_kind WHERE id = p_registry) THEN why := 'no_register';
  END IF;
  IF why IS NULL THEN
    chk := desk.registry_check(p_registry, p_number);
    IF chk = 'bad_number' THEN why := 'bad_number'; ELSIF chk = 'wrong_shape' THEN why := 'wrong_shape'; END IF;
    n := desk.registry_normalise(p_number);
    IF why IS NULL AND n !~ '^[A-Z0-9./_:()+&#@]{1,64}$' THEN why := 'bad_number'; END IF;
  END IF;
  IF why IS NOT NULL THEN outcome := desk.ident_proposal_refuse(p_actor, 'propose_set', why); proposal_id := NULL; payload_hash := NULL; RETURN NEXT; RETURN; END IF;
  -- same lock order as the writer: the number first, then the company
  PERFORM pg_advisory_xact_lock(hashtext('ident-number:' || p_registry::text || ':' || n));
  PERFORM pg_advisory_xact_lock(hashtext('ident-tenant:' || p_tenant::text || ':' || p_registry::text));
  PERFORM desk.company_identifier_sweep();                                -- a stale open proposal must not block a new one
  SELECT c.tenant_id INTO holder FROM desk.fadm_company_identifier c WHERE c.registry_id = p_registry AND c.number_norm = n AND c.valid_to IS NULL;
  IF holder IS NOT NULL AND holder = p_tenant THEN why := 'already';
  ELSIF holder IS NOT NULL THEN why := 'taken';
  ELSIF EXISTS (SELECT 1 FROM desk.fadm_ident_proposal x WHERE x.status = 'pending' AND x.kind = 'set' AND ((x.tenant_id = p_tenant AND x.registry_id = p_registry) OR (x.registry_id = p_registry AND x.number_norm = n))) THEN why := 'already_open';
  ELSIF (SELECT count(*) FROM desk.fadm_ident_proposal x WHERE x.proposer = p_actor AND x.status = 'pending') >= 5 THEN why := 'too_many_open';
  END IF;
  IF why IS NOT NULL THEN outcome := desk.ident_proposal_refuse(p_actor, 'propose_set', why); proposal_id := NULL; payload_hash := NULL; RETURN NEXT; RETURN; END IF;
  h := desk.ident_payload_hash('set', p_tenant, p_registry, n, NULL, NULL);
  INSERT INTO desk.fadm_ident_proposal (kind, tenant_id, registry_id, number_norm, payload_hash, proposer) VALUES ('set', p_tenant, p_registry, n, h, p_actor) RETURNING id INTO nid;
  PERFORM desk.fadm_audit(p_actor, 'identp.proposed', jsonb_build_object('proposal', nid, 'what', 'set', 'registry_id', p_registry, 'number_hash', h));   -- the number itself is NEVER written to the ledger
  outcome := 'proposed'; proposal_id := nid; payload_hash := h; RETURN NEXT;
END $f$;
COMMENT ON FUNCTION desk.company_identifier_propose_set(uuid, uuid, bigint, text) IS 'AD36: propose a registry number for a company. Closed outcome words: proposed, not_active_staff, no_right, bad_tenant, no_register, bad_number, wrong_shape, already, taken, already_open, too_many_open. The number is checked, normalised, never written to the ledger.';

CREATE OR REPLACE FUNCTION desk.company_identifier_propose_end(p_actor uuid, p_identifier bigint, p_why text)
RETURNS TABLE (outcome text, proposal_id uuid, payload_hash text) LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE why text; cur record; nid uuid; h text;
BEGIN
  IF NOT desk.ident_active(p_actor) THEN why := 'not_active_staff';
  ELSIF NOT desk.fadm_bind_may(p_actor) THEN why := 'no_right';
  ELSIF p_identifier IS NULL THEN why := 'no_identifier';
  ELSIF p_why IS NULL OR p_why NOT IN ('withdrawn', 'wrong') THEN why := 'bad_reason';
  END IF;
  IF why IS NULL THEN
    PERFORM pg_advisory_xact_lock(hashtext('ident-end:' || p_identifier::text));
    SELECT * INTO cur FROM desk.fadm_company_identifier WHERE id = p_identifier;
    IF NOT FOUND THEN why := 'no_identifier'; ELSIF cur.valid_to IS NOT NULL THEN why := 'already'; END IF;
  END IF;
  IF why IS NULL THEN
    PERFORM desk.company_identifier_sweep();
    IF EXISTS (SELECT 1 FROM desk.fadm_ident_proposal x WHERE x.status = 'pending' AND x.kind = 'end' AND x.identifier_id = p_identifier) THEN why := 'already_open';
    ELSIF (SELECT count(*) FROM desk.fadm_ident_proposal x WHERE x.proposer = p_actor AND x.status = 'pending') >= 5 THEN why := 'too_many_open';
    END IF;
  END IF;
  IF why IS NOT NULL THEN outcome := desk.ident_proposal_refuse(p_actor, 'propose_end', why); proposal_id := NULL; payload_hash := NULL; RETURN NEXT; RETURN; END IF;
  h := desk.ident_payload_hash('end', NULL, NULL, NULL, p_identifier, p_why);
  INSERT INTO desk.fadm_ident_proposal (kind, identifier_id, end_why, payload_hash, proposer) VALUES ('end', p_identifier, p_why, h, p_actor) RETURNING id INTO nid;
  PERFORM desk.fadm_audit(p_actor, 'identp.proposed', jsonb_build_object('proposal', nid, 'what', 'end', 'identifier_id', p_identifier, 'reason', p_why, 'number_hash', h));
  outcome := 'proposed'; proposal_id := nid; payload_hash := h; RETURN NEXT;
END $f$;
COMMENT ON FUNCTION desk.company_identifier_propose_end(uuid, bigint, text) IS 'AD36: propose to end a live identifier as withdrawn or wrong. Closed words: proposed, not_active_staff, no_right, no_identifier, bad_reason, already, already_open, too_many_open.';

-- E) DECIDE (confirm or deny) ------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.company_identifier_decide(p_actor uuid, p_proposal uuid, p_confirm boolean, p_seen text) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE p record; why text; w text; wr record; ended text;
BEGIN
  IF p_confirm IS NULL THEN why := 'bad_call';
  ELSIF NOT desk.ident_active(p_actor) THEN why := 'not_active_staff';
  ELSIF NOT desk.fadm_bind_may(p_actor) THEN why := 'no_right';
  END IF;
  IF why IS NULL THEN
    PERFORM pg_advisory_xact_lock(hashtextextended('desk.company_identifier_decide:' || COALESCE(p_proposal::text, '-'), 36));
    SELECT * INTO p FROM desk.fadm_ident_proposal WHERE id = p_proposal FOR UPDATE;      -- row lock + advisory lock: confirm and deny on one proposal run one after the other, the first wins
    IF NOT FOUND THEN why := 'no_proposal';
    ELSIF p.status <> 'pending' THEN why := 'already_decided';
    ELSIF p.expires_at <= now() THEN
      UPDATE desk.fadm_ident_proposal SET status = 'expired', decided_at = now() WHERE id = p.id;
      PERFORM desk.fadm_audit(NULL, 'identp.expired', jsonb_build_object('proposal', p.id, 'what', p.kind));
      RETURN 'expired';
    ELSIF p.proposer = p_actor THEN why := 'same_person';
    ELSIF p_confirm AND (p_seen IS NULL OR p_seen <> p.payload_hash OR p.payload_hash <> desk.ident_payload_hash(p.kind, p.tenant_id, p.registry_id, p.number_norm, p.identifier_id, p.end_why)) THEN why := 'payload_changed';   -- the checker confirms only what his screen showed
    END IF;
  END IF;
  IF why IS NOT NULL THEN RETURN desk.ident_proposal_refuse(p_actor, 'decide', why); END IF;
  IF NOT p_confirm THEN
    UPDATE desk.fadm_ident_proposal SET status = 'denied', decided_by = p_actor, decided_at = now() WHERE id = p.id;       -- one deny ends it
    PERFORM desk.fadm_audit(p_actor, 'identp.denied', jsonb_build_object('proposal', p.id, 'what', p.kind));
    RETURN 'denied';
  END IF;
  -- t4i5_one_writer: the confirmation goes through the ONE writer; it re-checks both people, the right, the shape and the one-live-holder rules (AD35)
  IF p.kind = 'set' THEN
    SELECT * INTO wr FROM desk.company_identifier_set(p.proposer, p_actor, p.tenant_id, p.registry_id, p.number_norm);
    w := wr.outcome; ended := CASE WHEN w IN ('recorded', 'already') THEN 'ok' ELSE 'no' END;
  ELSE
    w := desk.company_identifier_end(p.proposer, p_actor, p.identifier_id, p.end_why);
    ended := CASE WHEN w IN ('ended', 'already') THEN 'ok' ELSE 'no' END;
  END IF;
  IF ended <> 'ok' THEN
    UPDATE desk.fadm_ident_proposal SET status = 'void', decided_at = now() WHERE id = p.id;
    PERFORM desk.fadm_audit(p_actor, 'identp.refused', jsonb_build_object('step', 'decide', 'proposal', p.id, 'why', 'writer_refused'));
    RETURN 'writer_refused';
  END IF;
  UPDATE desk.fadm_ident_proposal SET status = 'confirmed', decided_by = p_actor, decided_at = now() WHERE id = p.id;
  PERFORM desk.fadm_audit(p_actor, 'identp.confirmed', jsonb_build_object('proposal', p.id, 'what', p.kind));
  RETURN 'confirmed';
END $f$;
COMMENT ON FUNCTION desk.company_identifier_decide(uuid, uuid, boolean, text) IS 'AD36: a DIFFERENT person confirms (only with the payload hash his screen showed, through the ONE writer) or denies; first decision wins. Closed words: confirmed, denied, expired, no_proposal, already_decided, same_person, no_right, not_active_staff, payload_changed, writer_refused, bad_call.';

-- F) WITHDRAW (proposer only) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.company_identifier_withdraw(p_actor uuid, p_proposal uuid) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE p record; why text;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.company_identifier_decide:' || COALESCE(p_proposal::text, '-'), 36));
  SELECT * INTO p FROM desk.fadm_ident_proposal WHERE id = p_proposal FOR UPDATE;
  IF NOT desk.ident_active(p_actor) THEN why := 'not_active_staff';
  ELSIF NOT FOUND THEN why := 'no_proposal';
  ELSIF p.proposer <> p_actor THEN why := 'not_proposer';
  ELSIF p.status <> 'pending' THEN why := 'already_decided';
  END IF;
  IF why IS NOT NULL THEN RETURN desk.ident_proposal_refuse(p_actor, 'withdraw', why); END IF;
  UPDATE desk.fadm_ident_proposal SET status = 'withdrawn', decided_by = p_actor, decided_at = now() WHERE id = p.id;
  PERFORM desk.fadm_audit(p_actor, 'identp.withdrawn', jsonb_build_object('proposal', p.id, 'what', p.kind));
  RETURN 'withdrawn';
END $f$;
COMMENT ON FUNCTION desk.company_identifier_withdraw(uuid, uuid) IS 'AD36: the proposer takes a pending proposal back. Closed words: withdrawn, not_active_staff, no_proposal, not_proposer, already_decided.';

-- G) READER: the open proposals, with the EXACT payload the checker must see ------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.company_identifier_pending(p_actor uuid)
RETURNS TABLE (proposal_id uuid, kind text, tenant_id uuid, registry_id bigint, register_name text, country_code text, number_norm text, identifier_id bigint, end_why text, payload_hash text, proposer_role text, seconds_left integer, mine boolean)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
  SELECT p.id, p.kind,
         COALESCE(p.tenant_id, ci.tenant_id), COALESCE(p.registry_id, ci.registry_id), rk.register_name, rk.country_code, COALESCE(p.number_norm, ci.number_norm), p.identifier_id, p.end_why, p.payload_hash,
         o.role, GREATEST(0, floor(extract(epoch FROM p.expires_at - now()))::integer), p.proposer = p_actor
  FROM desk.fadm_ident_proposal p
  JOIN desk.fadm_owner o ON o.id = p.proposer
  LEFT JOIN desk.fadm_company_identifier ci ON ci.id = p.identifier_id
  LEFT JOIN desk.fadm_registry_kind rk ON rk.id = COALESCE(p.registry_id, ci.registry_id)
  WHERE p.status = 'pending' AND p.expires_at > now() AND desk.ident_active(p_actor) AND desk.fadm_bind_may(p_actor)
  ORDER BY p.proposed_at DESC LIMIT 100
$f$;
COMMENT ON FUNCTION desk.company_identifier_pending(uuid) IS 'AD36: open identifier proposals for a person with case.assign: the exact register, number and company (and for an end the number being ended), the payload hash to send back when confirming, seconds left and whether it is mine. No person ids.';

-- H) hand the doors to the NOLOGIN owner; the app role gets only the doors it needs and LOSES direct set / end ---------------------------------------------------------------------------------------
GRANT SELECT, INSERT, UPDATE ON desk.fadm_ident_proposal TO desk_proof_owner;
GRANT EXECUTE ON FUNCTION desk.ident_payload_hash(text, uuid, bigint, text, bigint, text) TO desk_proof_owner;
DO $a$ DECLARE f text; BEGIN
  FOREACH f IN ARRAY ARRAY[
    'desk.ident_proposal_guard()', 'desk.ident_active(uuid)', 'desk.ident_proposal_refuse(uuid, text, text)', 'desk.company_identifier_sweep()',
    'desk.company_identifier_propose_set(uuid, uuid, bigint, text)', 'desk.company_identifier_propose_end(uuid, bigint, text)', 'desk.company_identifier_decide(uuid, uuid, boolean, text)',
    'desk.company_identifier_withdraw(uuid, uuid)', 'desk.company_identifier_pending(uuid)'] LOOP
    EXECUTE format('ALTER FUNCTION %s OWNER TO desk_proof_owner', f);
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC', f);
  END LOOP;
  EXECUTE 'REVOKE ALL ON FUNCTION desk.ident_payload_hash(text, uuid, bigint, text, bigint, text) FROM PUBLIC';
END $a$;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  -- t4i5_loophole: the app role no longer runs the two-person writers itself; only company_identifier_decide (owner role) calls them after a DIFFERENT person confirmed in his own session
  REVOKE EXECUTE ON FUNCTION desk.company_identifier_set(uuid, uuid, uuid, bigint, text) FROM desk_app;
  REVOKE EXECUTE ON FUNCTION desk.company_identifier_end(uuid, uuid, bigint, text) FROM desk_app;
  GRANT EXECUTE ON FUNCTION desk.company_identifier_sweep(), desk.company_identifier_propose_set(uuid, uuid, bigint, text), desk.company_identifier_propose_end(uuid, bigint, text),
    desk.company_identifier_decide(uuid, uuid, boolean, text), desk.company_identifier_withdraw(uuid, uuid), desk.company_identifier_pending(uuid) TO desk_app;
END IF; END $g$;

-- SELFTEST (rolls back; success is the exception P0AY4) -----------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad36_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD36 selftest: %', msg USING ERRCODE = 'P0AY3'; END IF; END $f$;
DO $$
DECLARE sfx text := substr(md5(random()::text), 1, 8); a1 uuid; a2 uuid; a3 uuid; unit uuid := desk.fadm_unit_id('department', 'desk'); t1 uuid := gen_random_uuid(); t2 uuid := gen_random_uuid(); t3 uuid := gen_random_uuid();
  k1 bigint; k2 bigint; r record; pid uuid; pid2 uuid; ph text; w text; iid bigint; n0 bigint; i integer;
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a36a-' || sfx || '@selftest.invalid', 'AD36 A', 'agent', NULL, true, 'UTC') RETURNING id INTO a1;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a36b-' || sfx || '@selftest.invalid', 'AD36 B', 'agent', NULL, true, 'UTC') RETURNING id INTO a2;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, timezone) VALUES ('a36c-' || sfx || '@selftest.invalid', 'AD36 C', 'agent', NULL, true, 'UTC') RETURNING id INTO a3;
  INSERT INTO desk.fadm_rel (object_type, object_id, relation, subject_type, subject_id, created_by) VALUES ('unit', unit, 'lead', 'owner', a1, a1), ('unit', unit, 'lead', 'owner', a2, a1);   -- a1 and a2 hold case.assign; a3 does not
  k1 := (SELECT id FROM desk.fadm_registry_kind WHERE ra_code = 'RA000475' AND country_code = 'PK' LIMIT 1);
  k2 := (SELECT id FROM desk.fadm_registry_kind WHERE ra_code = 'RA001111' AND country_code = 'PK' LIMIT 1);
  PERFORM pg_temp.ad36_ok(k1 IS NOT NULL AND k2 IS NOT NULL, 'the Pakistan registers are loaded (AD34)');
  -- propose refusals first
  SELECT * INTO r FROM desk.company_identifier_propose_set(a3, t1, k1, '0123456'); PERFORM pg_temp.ad36_ok(r.outcome = 'no_right' AND r.proposal_id IS NULL, 'a person without case.assign can not propose');
  SELECT * INTO r FROM desk.company_identifier_propose_set(NULL, t1, k1, '0123456'); PERFORM pg_temp.ad36_ok(r.outcome = 'not_active_staff', 'no actor is refused');
  SELECT * INTO r FROM desk.company_identifier_propose_set(a1, NULL, k1, '0123456'); PERFORM pg_temp.ad36_ok(r.outcome = 'bad_tenant', 'no tenant is refused');
  SELECT * INTO r FROM desk.company_identifier_propose_set(a1, '00000000-0000-0000-0000-000000000000'::uuid, k1, '0123456'); PERFORM pg_temp.ad36_ok(r.outcome = 'bad_tenant', 'the nil UUID is refused');
  SELECT * INTO r FROM desk.company_identifier_propose_set(a1, t1, -9, '0123456'); PERFORM pg_temp.ad36_ok(r.outcome = 'no_register', 'an unknown register is refused');
  SELECT * INTO r FROM desk.company_identifier_propose_set(a1, t1, k1, '   '); PERFORM pg_temp.ad36_ok(r.outcome = 'bad_number', 'an empty number is refused');
  SELECT * INTO r FROM desk.company_identifier_propose_set(a1, t1, k2, repeat('9', 65)); PERFORM pg_temp.ad36_ok(r.outcome = 'bad_number', 'a number over 64 characters is refused');
  -- the loophole is closed: the app role can not run the writers itself
  PERFORM pg_temp.ad36_ok(NOT has_function_privilege('desk_app', 'desk.company_identifier_set(uuid,uuid,uuid,bigint,text)', 'EXECUTE') AND NOT has_function_privilege('desk_app', 'desk.company_identifier_end(uuid,uuid,bigint,text)', 'EXECUTE') OR NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app'), 'the app role can not run set / end directly');
  -- a clean propose -> decide (same person, wrong hash, right) -> confirmed
  SELECT * INTO r FROM desk.company_identifier_propose_set(a1, t1, k2, '9 8 7-6 5'); pid := r.proposal_id; ph := r.payload_hash;
  PERFORM pg_temp.ad36_ok(r.outcome = 'proposed' AND pid IS NOT NULL AND ph ~ '^[0-9a-f]{12}$', 'a proposal is stored with its payload hash');
  PERFORM pg_temp.ad36_ok((SELECT number_norm FROM desk.fadm_ident_proposal WHERE id = pid) = '98765' AND (SELECT count(*) FROM desk.fadm_company_identifier WHERE tenant_id = t1) = 0, 'the number is stored normalised and NOTHING is written to the identifiers yet');
  SELECT * INTO r FROM desk.company_identifier_propose_set(a2, t1, k2, '11111'); PERFORM pg_temp.ad36_ok(r.outcome = 'already_open', 'one open proposal per company and register');
  SELECT * INTO r FROM desk.company_identifier_propose_set(a2, t2, k2, '98765'); PERFORM pg_temp.ad36_ok(r.outcome = 'already_open', 'one open proposal per number');
  PERFORM pg_temp.ad36_ok(desk.company_identifier_decide(a1, pid, true, ph) = 'same_person', 'the proposer can not confirm his own proposal');
  PERFORM pg_temp.ad36_ok(desk.company_identifier_decide(a3, pid, true, ph) = 'no_right', 'a person without case.assign can not confirm');
  PERFORM pg_temp.ad36_ok(desk.company_identifier_decide(a2, pid, true, NULL) = 'payload_changed' AND desk.company_identifier_decide(a2, pid, true, 'ffffffffffff') = 'payload_changed', 'a confirmation needs the hash the checker saw');
  PERFORM pg_temp.ad36_ok(desk.company_identifier_decide(a2, gen_random_uuid(), true, ph) = 'no_proposal', 'an unknown proposal is refused');
  PERFORM pg_temp.ad36_ok(desk.company_identifier_decide(a2, pid, NULL, ph) = 'bad_call', 'a missing choice is refused');
  PERFORM pg_temp.ad36_ok((SELECT status FROM desk.fadm_ident_proposal WHERE id = pid) = 'pending', 'refusals left the proposal pending');
  PERFORM pg_temp.ad36_ok((SELECT count(*) FROM desk.company_identifier_pending(a2) WHERE proposal_id = pid AND number_norm = '98765' AND payload_hash = ph AND NOT mine) = 1 AND (SELECT count(*) FROM desk.company_identifier_pending(a1) WHERE proposal_id = pid AND mine) = 1 AND (SELECT count(*) FROM desk.company_identifier_pending(a3)) = 0, 'the pending reader shows the exact payload to the checker, marks mine, shows nothing to a person without the right');
  w := desk.company_identifier_decide(a2, pid, true, ph);
  PERFORM pg_temp.ad36_ok(w = 'confirmed', 'a different person confirms with the hash he saw: ' || w);
  iid := (SELECT id FROM desk.fadm_company_identifier WHERE tenant_id = t1 AND registry_id = k2 AND valid_to IS NULL);
  PERFORM pg_temp.ad36_ok(iid IS NOT NULL AND (SELECT number_norm = '98765' AND recorded_by = a1 AND confirmed_by = a2 FROM desk.fadm_company_identifier WHERE id = iid), 'the ONE writer recorded the number with both people (proposer = recorded_by, checker = confirmed_by)');
  PERFORM pg_temp.ad36_ok(desk.company_identifier_decide(a2, pid, true, ph) = 'already_decided' AND desk.company_identifier_decide(a2, pid, false, ph) = 'already_decided', 'one approval = one execution; a decided proposal never changes');
  -- deny ends it
  SELECT * INTO r FROM desk.company_identifier_propose_set(a2, t2, k2, '55555'); pid2 := r.proposal_id;
  PERFORM pg_temp.ad36_ok(r.outcome = 'proposed', 'a second proposal by the other person: ' || r.outcome);
  w := desk.company_identifier_decide(a1, pid2, false, NULL);
  PERFORM pg_temp.ad36_ok(w = 'denied', 'deny answered ' || w);
  PERFORM pg_temp.ad36_ok((SELECT status FROM desk.fadm_ident_proposal WHERE id = pid2) = 'denied' AND (SELECT count(*) FROM desk.fadm_company_identifier WHERE tenant_id = t2) = 0, 'one deny ends the proposal and writes nothing');
  -- already / taken early
  SELECT * INTO r FROM desk.company_identifier_propose_set(a1, t1, k2, '98765'); PERFORM pg_temp.ad36_ok(r.outcome = 'already', 'the same number for the same company answers already');
  SELECT * INTO r FROM desk.company_identifier_propose_set(a1, t2, k2, '98-765'); PERFORM pg_temp.ad36_ok(r.outcome = 'taken', 'a number live for another company is refused at proposal time');
  -- withdraw
  SELECT * INTO r FROM desk.company_identifier_propose_set(a1, t2, k2, '44444'); pid2 := r.proposal_id;
  PERFORM pg_temp.ad36_ok(desk.company_identifier_withdraw(a2, pid2) = 'not_proposer' AND desk.company_identifier_withdraw(a1, pid2) = 'withdrawn' AND desk.company_identifier_withdraw(a1, pid2) = 'already_decided' AND desk.company_identifier_withdraw(a1, gen_random_uuid()) = 'no_proposal', 'only the proposer withdraws, once');
  -- end flow
  SELECT * INTO r FROM desk.company_identifier_propose_end(a3, iid, 'wrong'); PERFORM pg_temp.ad36_ok(r.outcome = 'no_right', 'ending needs the right');
  SELECT * INTO r FROM desk.company_identifier_propose_end(a1, iid, 'because'); PERFORM pg_temp.ad36_ok(r.outcome = 'bad_reason', 'a bad end reason is refused');
  SELECT * INTO r FROM desk.company_identifier_propose_end(a1, -4, 'wrong'); PERFORM pg_temp.ad36_ok(r.outcome = 'no_identifier', 'an unknown identifier is refused');
  SELECT * INTO r FROM desk.company_identifier_propose_end(a1, iid, 'wrong'); pid2 := r.proposal_id; ph := r.payload_hash; PERFORM pg_temp.ad36_ok(r.outcome = 'proposed' AND pid2 IS NOT NULL, 'the end of a live number is proposed');
  SELECT * INTO r FROM desk.company_identifier_propose_end(a2, iid, 'wrong'); PERFORM pg_temp.ad36_ok(r.outcome = 'already_open', 'one open end proposal per identifier');
  PERFORM pg_temp.ad36_ok((SELECT valid_to IS NULL FROM desk.fadm_company_identifier WHERE id = iid), 'a proposal alone does not end anything');
  PERFORM pg_temp.ad36_ok((SELECT count(*) FROM desk.company_identifier_pending(a2) WHERE proposal_id = pid2 AND kind = 'end' AND number_norm = '98765' AND tenant_id = t1 AND end_why = 'wrong') = 1, 'the pending reader shows the checker the number being ended');
  w := desk.company_identifier_decide(a2, pid2, true, ph);   -- a statement snapshot would hide the writer's own change, so the answer and the data are checked in two statements
  PERFORM pg_temp.ad36_ok(w = 'confirmed', 'a different person confirms the end: ' || w);
  PERFORM pg_temp.ad36_ok((SELECT valid_to IS NOT NULL AND ended_why = 'wrong' AND ended_by = a1 FROM desk.fadm_company_identifier WHERE id = iid), 'the ONE writer ended the number with both people');
  SELECT * INTO r FROM desk.company_identifier_propose_end(a1, iid, 'wrong'); PERFORM pg_temp.ad36_ok(r.outcome = 'already', 'an already ended number can not be proposed again');
  -- a refusing writer voids the proposal: the proposer loses his right between propose and confirm
  SELECT * INTO r FROM desk.company_identifier_propose_set(a1, t3, k1, '2468'); pid2 := r.proposal_id; ph := r.payload_hash;
  UPDATE desk.fadm_rel SET revoked_at = now() WHERE subject_id = a1 AND object_id = unit AND revoked_at IS NULL;       -- relation tuples are revoked, never deleted (AD02)
  w := desk.company_identifier_decide(a2, pid2, true, ph);
  PERFORM pg_temp.ad36_ok(w = 'writer_refused', 'a refusing writer answers writer_refused: ' || w);
  PERFORM pg_temp.ad36_ok((SELECT status FROM desk.fadm_ident_proposal WHERE id = pid2) = 'void' AND (SELECT count(*) FROM desk.fadm_company_identifier WHERE tenant_id = t3) = 0, 'the proposal is void and nothing was written');
  INSERT INTO desk.fadm_rel (object_type, object_id, relation, subject_type, subject_id, created_by) VALUES ('unit', unit, 'lead', 'owner', a1, a2);
  -- too many open
  FOR i IN 1 .. 5 LOOP PERFORM desk.company_identifier_propose_set(a1, gen_random_uuid(), k2, 'T' || i::text || 'X' || sfx); END LOOP;
  SELECT * INTO r FROM desk.company_identifier_propose_set(a1, gen_random_uuid(), k2, 'OVERFLOW' || sfx); PERFORM pg_temp.ad36_ok(r.outcome = 'too_many_open', 'at most 5 open proposals per person');
  -- expiry: an old proposal can never be confirmed (decision-time check), and the sweep moves a stale one to expired once (rows backdated through the owner role, as no door can make an old proposal)
  SET LOCAL ROLE desk_proof_owner;
  INSERT INTO desk.fadm_ident_proposal (kind, tenant_id, registry_id, number_norm, payload_hash, proposer, proposed_at, expires_at) VALUES ('set', gen_random_uuid(), k1, '7777', desk.ident_payload_hash('set', NULL, k1, '7777', NULL, NULL), a2, now() - interval '25 hours', now() - interval '1 hour') RETURNING id INTO pid2;
  INSERT INTO desk.fadm_ident_proposal (kind, tenant_id, registry_id, number_norm, payload_hash, proposer, proposed_at, expires_at) VALUES ('set', gen_random_uuid(), k1, '8888', desk.ident_payload_hash('set', NULL, k1, '8888', NULL, NULL), a2, now() - interval '25 hours', now() - interval '1 hour') RETURNING id INTO pid;
  RESET ROLE;
  w := desk.company_identifier_decide(a1, pid2, true, 'ffffffffffff');
  PERFORM pg_temp.ad36_ok(w = 'expired', 'a late confirmation answers expired: ' || w);
  PERFORM pg_temp.ad36_ok((SELECT status FROM desk.fadm_ident_proposal WHERE id = pid2) = 'expired', 'and the proposal is expired');
  PERFORM pg_temp.ad36_ok(desk.company_identifier_sweep() >= 1 AND desk.company_identifier_sweep() = 0, 'the sweep expires the stale proposal once and a second run writes nothing');
  PERFORM pg_temp.ad36_ok((SELECT status FROM desk.fadm_ident_proposal WHERE id = pid) = 'expired', 'the swept proposal is expired');
  BEGIN UPDATE desk.fadm_ident_proposal SET expires_at = proposed_at + interval '30 hours' WHERE id = pid; PERFORM pg_temp.ad36_ok(false, 'a decided proposal never changes'); EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  SELECT * INTO r FROM desk.company_identifier_propose_set(a2, gen_random_uuid(), k1, '1357'); pid2 := r.proposal_id;
  -- guard: nothing but the end state may change, nothing is deleted
  BEGIN UPDATE desk.fadm_ident_proposal SET number_norm = 'HACKED' WHERE id = pid2; PERFORM pg_temp.ad36_ok(false, 'a payload can not change'); EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN DELETE FROM desk.fadm_ident_proposal WHERE id = pid2; PERFORM pg_temp.ad36_ok(false, 'a proposal can not be deleted'); EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN UPDATE desk.fadm_ident_proposal SET status = 'confirmed', decided_by = a2, decided_at = now() WHERE id = pid2; PERFORM pg_temp.ad36_ok(false, 'the proposer can not be the decider by table rule'); EXCEPTION WHEN check_violation THEN NULL; END;
  PERFORM pg_temp.ad36_ok(desk.company_identifier_sweep() >= 0, 'the sweep answers a count');
  -- the ledger: closed keys, never a number
  PERFORM pg_temp.ad36_ok(EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'identp.proposed') AND EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'identp.confirmed') AND EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'identp.denied') AND EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'identp.withdrawn') AND EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE kind = 'identp.refused'), 'every step wrote its ledger line');
  PERFORM pg_temp.ad36_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l, jsonb_object_keys(l.detail) k WHERE l.kind LIKE 'identp.%' AND k NOT IN ('proposal', 'what', 'registry_id', 'identifier_id', 'reason', 'number_hash', 'step', 'why')), 'identp ledger lines carry only the closed keys');
  PERFORM pg_temp.ad36_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind LIKE 'identp.%' AND (l.detail::text LIKE '%98765%' OR l.detail::text LIKE '%0123456%')), 'no registry number ever reaches the ledger');
  PERFORM pg_temp.ad36_ok(desk.fadm_ledger_verify(), 'the ledger chain still verifies');
  RAISE EXCEPTION 'AD36 selftest passed, rolling back' USING ERRCODE = 'P0AY4';
EXCEPTION WHEN SQLSTATE 'P0AY4' THEN RAISE NOTICE 'AD36 selftest: ALL RULES PASSED (rows rolled back)';
END $$;
