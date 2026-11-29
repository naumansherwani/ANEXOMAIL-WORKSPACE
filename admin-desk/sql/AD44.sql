-- AD44 (phase 1m, card B11-M step F1b, 30 Nov 2026 PKT): THE INBOUND DOOR GROWS UP. Loophole closed (system address), mail-loop guard, sender-history anomaly signal, live health numbers, a stronger audit. AD43 is installed (CHECK 14 of 14) and is NOT edited.
-- ======================================================================================================================================================================================================
-- AD44 = AD01..AD43 CARRIED FORWARD. One function of AD43 (desk.mail_ingest) is replaced IN PLACE (same name, same grants, same closed outcome words plus ONE new word); everything else is new and additive.
-- WHAT AD44 ADDS, EACH PART FROM A REAL FAILURE OF REAL MAIL SYSTEMS:
--   1) SYSTEM ADDRESS REFUSED IN THE DATABASE (loophole): his plan (MAILBOX-ROLES-PLAN-22NOV.md conflict C5, AD05 header) says leo@ is a system address with "no staff mailbox, no routing". AD05's fadm_route_inbound still answers for it,
--      so AD43's door would have made a customer case out of mail to leo@. The door now answers no_such_address for any address of kind system, here, not only in the Rust door and the installer.
--   2) MAIL-LOOP GUARD (RFC 3834 section 2: an automatic message is never answered; RFC 5321 section 6.3 loop detection): two auto-responders, or a forwarding rule that points back, can send thousands of messages in minutes. Every message of a thread
--      beyond 40 per hour is ACCEPTED AND DROPPED into desk.fadm_inbound_suppressed (id, thread key, size only), no case, no staff noise, no bounce; one ledger line each. The answer word is 'suppressed' (the Rust door replies 250: nothing to retry).
--   3) SENDER HISTORY (privacy-preserving): desk.mail_sender_note keeps ONE event per message under a SALTED SHA-256 of the sender's domain (the domain itself is never stored; the salt is a random value created once in this database). The pure function
--      desk.mail_sender_standing turns the history into a closed word: first_seen | seen | trusted_history | first_bad | repeat_bad | flipped. FLIPPED = a domain that was clean five times or more without one bad verdict now produces a suspicious or spoof
--      verdict: the classic account-takeover / spoof-after-trust pattern a single-message check cannot see.
--   4) HEALTH (FUTURE-PROOF LAW: never "not measured yet"): desk.mail_inbound_health(hours) returns the real numbers from the real rows for the Systems screen: per-hour series, per-address counts, verdict and standing histograms, suppressed, refused words,
--      the oldest message still waiting for its signed receipt, zero is data.
--   5) STRONGER AUDIT: desk.mail_inbound_audit2 counts every violated invariant of AD43 AND AD44 (system address with a row, suppressed row that also has a case, sender event without a verdict or ledger line, standing word that disagrees with
--      its own history, salt missing) from the real rows.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 append-only tables with row-level and statement-level guards, forced RLS deny-all, SECURITY DEFINER doors with pinned search_path + statement / lock timeouts, advisory locks, IMMUTABLE pure decision functions
--   with a selftest of every branch, partial and composite indexes for the hot paths, closed answer words, salted one-way hashing (no pgcrypto: sha256 is built in since PostgreSQL 11), hash-chained ledger lines, selftest that rolls back.
-- SCHEMA-FIRST: read before writing: AD05 (fadm_address kind mailbox | forward | system | send_only, visibility staff | restricted | private | system; fadm_route_inbound), AD42 (fadm_mailguard_verdict with verdict clean | caution | suspicious | spoof,
--   mailguard_audit), AD43 (fadm_inbound_message, fadm_inbound_receipt, mail_ingest, mail_receipt_store, mail_inbound_audit, mail_rate_limit, the P0BA* error codes), AD01/AD02 (desk.fadm_audit(actor, kind, detail), desk.fadm_ledger_kind, desk.fadm_ledger_verify()).
-- ADVANCE-RESEARCH: [1m] B11-M (docs/claude/anexomail-command-center/admin-desk/D6-B11M-INBOUND-MAIL-DOOR-RESEARCH-LIST-30NOV.md): RFC 2033 per-recipient answers (a refused recipient is a 550, never a stored case); RFC 3834 automatic responses (never answer
--   an automatic message, so a loop is dropped silently); RFC 5321 section 6.3 (mail loop detection); RFC 9989 (DMARC) verdict words as the base of the sender history; OWASP Logging (ledger lines carry closed words and counts, never a domain or an address).
-- DECISION-READ: docs/claude/MOVE-IN-SYSTEM-PLAN-24NOV.md (read in full, point 3: mail to moveyourbusiness@ comes from a PROSPECT; this door sets NO company on any case, it only stores the message, its verdict and its history)
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/MAILBOX-ROLES-PLAN-22NOV.md (his 22 Nov 11:06 address plan: resolved@ support, moveyourbusiness@ move-in, hello@ general, billing@ restricted, leo@ system, founder private, noreply@ send-only).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD44-check.sql
-- WHAT IT ADDS: ledger kinds mail.suppressed and mail.sender; tables desk.fadm_inbound_salt, desk.fadm_inbound_suppressed, desk.fadm_inbound_sender_event; functions desk.mail_thread_limit, desk.mail_sender_standing, desk.mail_sender_note,
--   desk.mail_inbound_health, desk.mail_inbound_audit2; the replaced desk.mail_ingest.
-- WHO MAY RUN IT: the Desk app role only (the Rust LMTP door). No staff screen calls the write doors; the Systems screen reads mail_inbound_health.
-- HONEST LIMITS: the sender history needs the From domain, which only the Rust door reads from the message header (it is as truthful as the header: a spoofed From is exactly what the guard verdict is for); the salt protects the stored value from a
--   dictionary of domains only as long as the database is not copied together with its salt (the salt lives in the same database, so a full copy contains both: this hides the domain from casual readers and from the ledger, it is not encryption).

DO $pf$ DECLARE miss text[] := ARRAY[]::text[];
BEGIN
  IF to_regprocedure('desk.mail_ingest(text,text,text,text,integer,text,jsonb)') IS NULL THEN miss := array_append(miss, 'AD43 desk.mail_ingest'::text); END IF;
  IF to_regclass('desk.fadm_inbound_message') IS NULL OR to_regclass('desk.fadm_inbound_receipt') IS NULL THEN miss := array_append(miss, 'AD43 inbound tables'::text); END IF;
  IF to_regprocedure('desk.fadm_route_inbound(text)') IS NULL OR to_regclass('desk.fadm_address') IS NULL THEN miss := array_append(miss, 'AD05 address routing'::text); END IF;
  IF to_regclass('desk.fadm_mailguard_verdict') IS NULL THEN miss := array_append(miss, 'AD42 verdict table'::text); END IF;
  IF cardinality(miss) > 0 THEN RAISE EXCEPTION 'AD44 needs AD01..AD43 first, missing: %', array_to_string(miss, ', ') USING ERRCODE = 'P0BA0'; END IF;
END $pf$;

-- A) closed ledger words ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('mail.suppressed', 'notice', 'B11-M AD44: a message beyond the per-thread hourly limit was accepted and dropped (mail loop); message key and counts only, no case, no bounce'),
  ('mail.sender', 'info', 'B11-M AD44: the standing of a sender domain (closed word) was recorded for one message; the domain itself is never written')
ON CONFLICT (kind) DO NOTHING;

-- B) the salt: ONE row, created once, never changed (a changed salt would orphan every history) ------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_inbound_salt (
  id         boolean PRIMARY KEY DEFAULT true CHECK (id),
  salt       text NOT NULL CHECK (length(salt) >= 64),
  created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
INSERT INTO desk.fadm_inbound_salt (salt) SELECT replace(gen_random_uuid()::text || gen_random_uuid()::text || gen_random_uuid()::text, '-', '') WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_inbound_salt);

-- C) suppressed messages (mail loops): the only things kept are a key, a thread key and a size -----------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_inbound_suppressed (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  local_part  text NOT NULL REFERENCES desk.fadm_address(local_part),
  msg_ref     text NOT NULL CHECK (msg_ref ~ '^[0-9a-f]{64}$'),
  thread_ref  text NOT NULL CHECK (thread_ref ~ '^[0-9a-f]{64}$'),
  at          timestamptz NOT NULL DEFAULT clock_timestamp(),
  size_bytes  integer NOT NULL CHECK (size_bytes BETWEEN 1 AND 26214400),
  UNIQUE (local_part, msg_ref)
);
CREATE INDEX IF NOT EXISTS fadm_inbound_suppressed_thread ON desk.fadm_inbound_suppressed (local_part, thread_ref, at DESC);
-- the loop guard counts the last hour of one thread of one address: this partial-order index serves exactly that query
CREATE INDEX IF NOT EXISTS fadm_inbound_message_thread ON desk.fadm_inbound_message (local_part, thread_ref, received_at DESC);

-- D) one event per message under a salted hash of the sender domain -----------------------------------------------------------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS desk.fadm_inbound_sender_event (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  inbound_id  uuid NOT NULL UNIQUE REFERENCES desk.fadm_inbound_message(id),
  domain_hash text NOT NULL CHECK (domain_hash ~ '^[0-9a-f]{64}$'),
  verdict     text NOT NULL CHECK (verdict IN ('clean', 'caution', 'suspicious', 'spoof')),
  standing    text NOT NULL CHECK (standing IN ('first_seen', 'seen', 'trusted_history', 'first_bad', 'repeat_bad', 'flipped')),
  at          timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS fadm_inbound_sender_event_domain ON desk.fadm_inbound_sender_event (domain_hash, at DESC);
CREATE INDEX IF NOT EXISTS fadm_inbound_sender_event_flipped ON desk.fadm_inbound_sender_event (at DESC) WHERE standing = 'flipped';

DO $t$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['fadm_inbound_salt', 'fadm_inbound_suppressed', 'fadm_inbound_sender_event'] LOOP
    EXECUTE format('ALTER TABLE desk.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE desk.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('REVOKE ALL ON desk.%I FROM PUBLIC', t);
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'desk' AND tablename = t AND policyname = 'p_inbound_none') THEN
      EXECUTE format('CREATE POLICY p_inbound_none ON desk.%I FOR ALL USING (false) WITH CHECK (false)', t);
    END IF;
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON desk.%I', t || '_frozen', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON desk.%I FOR EACH ROW EXECUTE FUNCTION desk.fadm_inbound_frozen()', t || '_frozen', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON desk.%I', t || '_frozen_t', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE TRUNCATE ON desk.%I FOR EACH STATEMENT EXECUTE FUNCTION desk.fadm_inbound_frozen()', t || '_frozen_t', t);
  END LOOP;
END $t$;

-- E) pure functions: every constant and every decision branch is a function that the selftest walks through ------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.mail_thread_limit() RETURNS integer LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$ SELECT 40 $f$;
COMMENT ON FUNCTION desk.mail_thread_limit() IS 'AD44: messages of ONE thread to ONE address in one hour before the rest are dropped as a mail loop. A constant on purpose: a change is a new SQL file, never a runtime knob.';

CREATE OR REPLACE FUNCTION desk.mail_sender_standing(p_total integer, p_clean integer, p_bad integer, p_now text) RETURNS text LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
  SELECT CASE
    WHEN p_total IS NULL OR p_clean IS NULL OR p_bad IS NULL OR p_now IS NULL OR p_total < 0 OR p_clean < 0 OR p_bad < 0 OR p_clean + p_bad > p_total OR p_now NOT IN ('clean', 'caution', 'suspicious', 'spoof') THEN NULL
    WHEN p_total = 0 THEN 'first_seen'
    WHEN p_now IN ('suspicious', 'spoof') AND p_clean >= 5 AND p_bad = 0 THEN 'flipped'
    WHEN p_now IN ('suspicious', 'spoof') AND p_bad > 0 THEN 'repeat_bad'
    WHEN p_now IN ('suspicious', 'spoof') THEN 'first_bad'
    WHEN p_clean >= 5 AND p_bad = 0 THEN 'trusted_history'
    ELSE 'seen'
  END $f$;
COMMENT ON FUNCTION desk.mail_sender_standing(integer, integer, integer, text) IS 'AD44: the closed standing word of a sender domain from its history BEFORE this message (total, clean, bad = suspicious or spoof) and this message''s verdict. NULL for an impossible history. flipped = trusted-looking sender (5+ clean, no bad) suddenly bad.';

CREATE OR REPLACE FUNCTION desk.mail_domain_hash(p_domain text) RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk AS $f$
  SELECT CASE WHEN p_domain IS NULL OR lower(p_domain) !~ '^[a-z0-9][a-z0-9.-]{0,251}[a-z0-9]$' THEN NULL
              ELSE encode(sha256(convert_to((SELECT s.salt FROM desk.fadm_inbound_salt s) || ':' || lower(p_domain), 'UTF8')), 'hex') END $f$;
COMMENT ON FUNCTION desk.mail_domain_hash(text) IS 'AD44: salted SHA-256 of a sender domain (lowercase ASCII or punycode, 2 to 253 characters); NULL for anything that is not a domain. The salt never leaves this function.';

-- F) the sender-note door: one event per stored message ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- Answers (closed): the six standing words, or bad_shape | unknown_message | duplicate | quarantined (an infected message has no verdict and teaches the history nothing).
CREATE OR REPLACE FUNCTION desk.mail_sender_note(p_local text, p_msg text, p_domain text) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE m record; v text; dh text; n_total integer; n_clean integer; n_bad integer; w text;
BEGIN
  IF p_local IS NULL OR p_local !~ '^[a-z0-9._-]{1,60}$' OR p_msg IS NULL OR p_msg !~ '^[0-9a-f]{64}$' THEN RETURN 'bad_shape'; END IF;
  dh := desk.mail_domain_hash(p_domain);
  IF dh IS NULL THEN RETURN 'bad_shape'; END IF;
  SELECT * INTO m FROM desk.fadm_inbound_message WHERE local_part = p_local AND msg_ref = p_msg;
  IF NOT FOUND THEN RETURN 'unknown_message'; END IF;
  IF m.outcome <> 'ingested' THEN RETURN 'quarantined'; END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_inbound_sender_event WHERE inbound_id = m.id) THEN RETURN 'duplicate'; END IF;
  SELECT g.verdict INTO v FROM desk.fadm_mailguard_verdict g WHERE g.case_id = m.case_id AND g.msg_ref = p_msg;
  IF v IS NULL THEN RETURN 'unknown_message'; END IF;   -- an ingested message always has a verdict (audited); anything else is refused, never guessed
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.mail_sender_note:' || dh, 44));   -- two messages of one domain are counted one after the other
  SELECT count(*), count(*) FILTER (WHERE e.verdict = 'clean'), count(*) FILTER (WHERE e.verdict IN ('suspicious', 'spoof')) INTO n_total, n_clean, n_bad FROM desk.fadm_inbound_sender_event e WHERE e.domain_hash = dh;
  w := desk.mail_sender_standing(n_total, n_clean, n_bad, v);
  IF w IS NULL THEN RETURN 'bad_shape'; END IF;
  INSERT INTO desk.fadm_inbound_sender_event (inbound_id, domain_hash, verdict, standing) VALUES (m.id, dh, v, w);
  PERFORM desk.fadm_audit(NULL, 'mail.sender', jsonb_build_object('msg', p_msg, 'standing', w, 'verdict', v));
  RETURN w;
END $f$;
COMMENT ON FUNCTION desk.mail_sender_note(text, text, text) IS 'AD44: records ONE sender-history event for a stored, ingested message and answers its standing word (first_seen | seen | trusted_history | first_bad | repeat_bad | flipped) or bad_shape | unknown_message | duplicate | quarantined. The domain is hashed with the database salt and never stored.';

-- G) the ingest door, replaced IN PLACE: AD43 body + system-address refusal + loop guard ------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.mail_ingest(p_local text, p_msg text, p_thread text, p_subject text, p_size integer, p_scan text, p_facts jsonb)
RETURNS TABLE (outcome text, case_ref text, verdict text, inbound_id uuid)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' SET lock_timeout = '3s' AS $f$
DECLARE r record; old record; n_thr bigint; cid uuid; cref text; w text; gv text; iid uuid; subj text; n_addr bigint; n_all bigint;
BEGIN
  IF p_local IS NULL OR p_local !~ '^[a-z0-9._-]{1,60}$' OR p_msg IS NULL OR p_msg !~ '^[0-9a-f]{64}$' OR p_thread IS NULL OR p_thread !~ '^[0-9a-f]{64}$'
     OR p_size IS NULL OR p_size NOT BETWEEN 1 AND 26214400 OR p_scan IS NULL OR p_scan NOT IN ('clean', 'infected') OR (p_scan = 'clean' AND (p_facts IS NULL OR jsonb_typeof(p_facts) <> 'object')) THEN
    PERFORM desk.fadm_audit(NULL, 'mail.refused', jsonb_build_object('why', 'bad_shape')); outcome := 'bad_shape'; RETURN NEXT; RETURN;
  END IF;
  -- his plan (MAILBOX-ROLES-PLAN-22NOV C5): leo@ is a system address, no routing, no case
  SELECT * INTO r FROM desk.fadm_route_inbound(p_local);
  IF NOT FOUND OR EXISTS (SELECT 1 FROM desk.fadm_address a WHERE a.local_part = p_local AND a.kind = 'system') THEN PERFORM desk.fadm_audit(NULL, 'mail.refused', jsonb_build_object('why', 'no_such_address')); outcome := 'no_such_address'; RETURN NEXT; RETURN; END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('desk.mail_ingest:' || p_local || ':' || p_msg, 43));   -- two hand-overs of one message wait for each other
  SELECT m.* INTO old FROM desk.fadm_inbound_message m WHERE m.local_part = p_local AND m.msg_ref = p_msg;
  IF FOUND THEN   -- IDEMPOTENT: the MTA retried after a lost 250; the first answer stands, nothing is written
    SELECT c.ref INTO cref FROM desk.fadm_case c WHERE c.id = old.case_id;
    SELECT v.verdict INTO gv FROM desk.fadm_mailguard_verdict v WHERE v.case_id = old.case_id AND v.msg_ref = p_msg;
    outcome := 'duplicate'; case_ref := cref; verdict := gv; inbound_id := old.id; RETURN NEXT; RETURN;
  END IF;
  IF EXISTS (SELECT 1 FROM desk.fadm_inbound_suppressed x WHERE x.local_part = p_local AND x.msg_ref = p_msg) THEN   -- a retry of a message already suppressed as a loop: the same silent answer
    outcome := 'suppressed'; RETURN NEXT; RETURN;
  END IF;
  SELECT count(*) INTO n_thr FROM desk.fadm_inbound_message m WHERE m.local_part = p_local AND m.thread_ref = p_thread AND m.received_at > clock_timestamp() - interval '1 hour';
  IF n_thr >= desk.mail_thread_limit() THEN   -- MAIL LOOP (an auto-reply ping-pong or a forwarding loop): accepted and dropped, no case, no staff noise, no bounce (RFC 3834 section 2: never answer an automatic message)
    INSERT INTO desk.fadm_inbound_suppressed (local_part, msg_ref, thread_ref, size_bytes) VALUES (p_local, p_msg, p_thread, p_size);
    PERFORM desk.fadm_audit(NULL, 'mail.suppressed', jsonb_build_object('msg', p_msg, 'why', 'thread_limit', 'in_hour', n_thr));
    outcome := 'suppressed'; RETURN NEXT; RETURN;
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
COMMENT ON FUNCTION desk.mail_ingest(text, text, text, text, integer, text, jsonb) IS 'AD43 + AD44: the ONLY door of inbound mail into the Desk: route + case + guard verdict + inbound row + ledger line in ONE transaction. Closed outcome words: ingested | duplicate | quarantined | suppressed | no_such_address | rate_limited | bad_shape. A system address (leo@) is no_such_address; more than 40 messages of one thread in an hour are suppressed (mail loop). Any other failure raises and rolls back (the MTA retries, 451).';

-- H) health: the real numbers for the Systems screen ---------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.mail_inbound_health(p_hours integer) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '10s' AS $f$
DECLARE h integer := least(greatest(coalesce(p_hours, 24), 1), 168); since timestamptz; r jsonb;
BEGIN
  since := date_trunc('hour', clock_timestamp()) - ((h - 1) * interval '1 hour');
  SELECT jsonb_build_object(
    'hours', h,
    'series', coalesce((SELECT jsonb_agg(jsonb_build_object('hour', g.hr, 'ingested', coalesce(i.n, 0), 'quarantined', coalesce(i.q, 0), 'suppressed', coalesce(s.n, 0)) ORDER BY g.hr)
                          FROM generate_series(since, date_trunc('hour', clock_timestamp()), interval '1 hour') g(hr)
                          LEFT JOIN (SELECT date_trunc('hour', received_at) hr, count(*) FILTER (WHERE outcome = 'ingested') n, count(*) FILTER (WHERE outcome = 'quarantined') q FROM desk.fadm_inbound_message WHERE received_at >= since GROUP BY 1) i ON i.hr = g.hr
                          LEFT JOIN (SELECT date_trunc('hour', at) hr, count(*) n FROM desk.fadm_inbound_suppressed WHERE at >= since GROUP BY 1) s ON s.hr = g.hr), '[]'::jsonb),
    'per_address', coalesce((SELECT jsonb_agg(jsonb_build_object('local', x.local_part, 'ingested', x.n, 'quarantined', x.q) ORDER BY x.n DESC, x.local_part) FROM
                          (SELECT m.local_part, count(*) FILTER (WHERE m.outcome = 'ingested') n, count(*) FILTER (WHERE m.outcome = 'quarantined') q FROM desk.fadm_inbound_message m WHERE m.received_at >= since GROUP BY 1) x), '[]'::jsonb),
    'verdicts', jsonb_build_object(
        'clean', (SELECT count(*) FROM desk.fadm_mailguard_verdict v WHERE v.at >= since AND v.verdict = 'clean'),
        'caution', (SELECT count(*) FROM desk.fadm_mailguard_verdict v WHERE v.at >= since AND v.verdict = 'caution'),
        'suspicious', (SELECT count(*) FROM desk.fadm_mailguard_verdict v WHERE v.at >= since AND v.verdict = 'suspicious'),
        'spoof', (SELECT count(*) FROM desk.fadm_mailguard_verdict v WHERE v.at >= since AND v.verdict = 'spoof'),
        'auth_disagree', (SELECT count(*) FROM desk.fadm_mailguard_verdict v WHERE v.at >= since AND v.auth_disagree)),
    'standing', jsonb_build_object(
        'first_seen', (SELECT count(*) FROM desk.fadm_inbound_sender_event e WHERE e.at >= since AND e.standing = 'first_seen'),
        'seen', (SELECT count(*) FROM desk.fadm_inbound_sender_event e WHERE e.at >= since AND e.standing = 'seen'),
        'trusted_history', (SELECT count(*) FROM desk.fadm_inbound_sender_event e WHERE e.at >= since AND e.standing = 'trusted_history'),
        'first_bad', (SELECT count(*) FROM desk.fadm_inbound_sender_event e WHERE e.at >= since AND e.standing = 'first_bad'),
        'repeat_bad', (SELECT count(*) FROM desk.fadm_inbound_sender_event e WHERE e.at >= since AND e.standing = 'repeat_bad'),
        'flipped', (SELECT count(*) FROM desk.fadm_inbound_sender_event e WHERE e.at >= since AND e.standing = 'flipped')),
    'refused', jsonb_build_object(
        'rate_limited', (SELECT count(*) FROM desk.fadm_ledger l WHERE l.ts >= since AND l.kind = 'mail.refused' AND l.detail ->> 'why' = 'rate_limited'),
        'no_such_address', (SELECT count(*) FROM desk.fadm_ledger l WHERE l.ts >= since AND l.kind = 'mail.refused' AND l.detail ->> 'why' = 'no_such_address'),
        'bad_shape', (SELECT count(*) FROM desk.fadm_ledger l WHERE l.ts >= since AND l.kind = 'mail.refused' AND l.detail ->> 'why' = 'bad_shape')),
    'receipts', jsonb_build_object(
        'stored', (SELECT count(*) FROM desk.fadm_inbound_receipt r WHERE r.signed_at >= since),
        'waiting', (SELECT count(*) FROM desk.fadm_inbound_message m WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_inbound_receipt r WHERE r.inbound_id = m.id)),
        'oldest_waiting_seconds', coalesce((SELECT floor(extract(epoch FROM clock_timestamp() - min(m.received_at)))::bigint FROM desk.fadm_inbound_message m WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_inbound_receipt r WHERE r.inbound_id = m.id)), 0)),
    'bytes', coalesce((SELECT sum(size_bytes) FROM desk.fadm_inbound_message WHERE received_at >= since), 0)
  ) INTO r;
  RETURN r;
END $f$;
COMMENT ON FUNCTION desk.mail_inbound_health(integer) IS 'AD44: real numbers from the real rows for the last 1..168 hours (default 24): per-hour series, per-address counts, verdict and standing histograms, suppressed, refused words, receipt backlog and the age of the oldest message waiting for its receipt. Zero is data.';

-- I) the stronger audit --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION desk.mail_inbound_audit2() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '15s' AS $f$
  SELECT desk.mail_inbound_audit() || jsonb_build_object(
    'system_address_with_row', (SELECT count(*) FROM desk.fadm_inbound_message m JOIN desk.fadm_address a ON a.local_part = m.local_part WHERE a.kind = 'system')
                              + (SELECT count(*) FROM desk.fadm_inbound_suppressed s JOIN desk.fadm_address a ON a.local_part = s.local_part WHERE a.kind = 'system'),
    'suppressed_with_case', (SELECT count(*) FROM desk.fadm_inbound_suppressed s JOIN desk.fadm_inbound_message m ON m.local_part = s.local_part AND m.msg_ref = s.msg_ref),
    'suppressed_no_ledger_line', (SELECT count(*) FROM desk.fadm_inbound_suppressed s WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind = 'mail.suppressed' AND l.detail ->> 'msg' = s.msg_ref)),
    'sender_event_without_verdict', (SELECT count(*) FROM desk.fadm_inbound_sender_event e JOIN desk.fadm_inbound_message m ON m.id = e.inbound_id
                                      WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_mailguard_verdict v WHERE v.case_id = m.case_id AND v.msg_ref = m.msg_ref AND v.verdict = e.verdict)),
    'sender_event_no_ledger_line', (SELECT count(*) FROM desk.fadm_inbound_sender_event e JOIN desk.fadm_inbound_message m ON m.id = e.inbound_id
                                     WHERE NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind = 'mail.sender' AND l.detail ->> 'msg' = m.msg_ref AND l.detail ->> 'standing' = e.standing)),
    'standing_disagrees_with_history', (SELECT count(*) FROM (
        SELECT e.id, e.standing, e.verdict,
               count(*) OVER w - 1 AS n_before_total,
               count(*) FILTER (WHERE e.verdict = 'clean') OVER w - (CASE WHEN e.verdict = 'clean' THEN 1 ELSE 0 END) AS n_before_clean,
               count(*) FILTER (WHERE e.verdict IN ('suspicious', 'spoof')) OVER w - (CASE WHEN e.verdict IN ('suspicious', 'spoof') THEN 1 ELSE 0 END) AS n_before_bad
          FROM desk.fadm_inbound_sender_event e WINDOW w AS (PARTITION BY e.domain_hash ORDER BY e.at, e.id ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)) x
       WHERE desk.mail_sender_standing(x.n_before_total::int, x.n_before_clean::int, x.n_before_bad::int, x.verdict) IS DISTINCT FROM x.standing),
    'salt_rows', (SELECT count(*) FROM desk.fadm_inbound_salt),
    'ingested_without_sender_event_after_10min', (SELECT count(*) FROM desk.fadm_inbound_message m WHERE m.outcome = 'ingested' AND m.received_at < now() - interval '10 minutes' AND NOT EXISTS (SELECT 1 FROM desk.fadm_inbound_sender_event e WHERE e.inbound_id = m.id)))
$f$;
COMMENT ON FUNCTION desk.mail_inbound_audit2() IS 'AD44: the AD43 audit plus every invariant of the loop guard, the sender history (the standing word of every event is recomputed from the events before it) and the salt. Every number except salt_rows (must be 1) and ingested_without_sender_event_after_10min (informational until the Rust door writes events) must be 0.';

-- I2) one case at a glance for the case card: how many messages, the worst verdict, the worst sender standing, loop drops of its thread ------------------------------------------------------------------------------
-- The staff screen calls this (through the Rust door later); it returns closed words and counts only, never an address, a subject, a domain or a hash. Unknown case = {"found": false}.
CREATE OR REPLACE FUNCTION desk.mail_case_inbound_summary(p_case text) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '5s' AS $f$
DECLARE c record; r jsonb;
BEGIN
  IF p_case IS NULL THEN RETURN jsonb_build_object('found', false); END IF;
  SELECT * INTO c FROM desk.fadm_case WHERE ref = p_case;
  IF NOT FOUND THEN RETURN jsonb_build_object('found', false); END IF;
  SELECT jsonb_build_object('found', true,
      'messages', count(*),
      'first_at', min(m.received_at), 'last_at', max(m.received_at),
      'worst_verdict', coalesce((SELECT v.verdict FROM desk.fadm_mailguard_verdict v WHERE v.case_id = c.id ORDER BY CASE v.verdict WHEN 'spoof' THEN 0 WHEN 'suspicious' THEN 1 WHEN 'caution' THEN 2 ELSE 3 END, v.at DESC LIMIT 1), 'none'),
      'disagree', (SELECT count(*) FROM desk.fadm_mailguard_verdict v WHERE v.case_id = c.id AND v.auth_disagree),
      'worst_standing', coalesce((SELECT e.standing FROM desk.fadm_inbound_sender_event e JOIN desk.fadm_inbound_message m2 ON m2.id = e.inbound_id WHERE m2.case_id = c.id
                                    ORDER BY CASE e.standing WHEN 'flipped' THEN 0 WHEN 'repeat_bad' THEN 1 WHEN 'first_bad' THEN 2 WHEN 'first_seen' THEN 3 WHEN 'seen' THEN 4 ELSE 5 END, e.at DESC LIMIT 1), 'none'),
      'flipped', EXISTS (SELECT 1 FROM desk.fadm_inbound_sender_event e JOIN desk.fadm_inbound_message m2 ON m2.id = e.inbound_id WHERE m2.case_id = c.id AND e.standing = 'flipped'),
      'receipts', (SELECT count(*) FROM desk.fadm_inbound_receipt rc JOIN desk.fadm_inbound_message m2 ON m2.id = rc.inbound_id WHERE m2.case_id = c.id),
      'loop_dropped', (SELECT count(*) FROM desk.fadm_inbound_suppressed s WHERE s.thread_ref IN (SELECT DISTINCT m3.thread_ref FROM desk.fadm_inbound_message m3 WHERE m3.case_id = c.id)))
    INTO r FROM desk.fadm_inbound_message m WHERE m.case_id = c.id;
  RETURN r;
END $f$;
COMMENT ON FUNCTION desk.mail_case_inbound_summary(text) IS 'AD44: one case at a glance for the card: messages, first and last time, the worst guard verdict and the worst sender standing (closed words), how many verdicts disagreed with our own DKIM check, signed receipts, messages of its thread dropped as a loop. {"found": false} for an unknown case.';

-- J) grants ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
REVOKE ALL ON FUNCTION desk.mail_ingest(text, text, text, text, integer, text, jsonb), desk.mail_thread_limit(), desk.mail_sender_standing(integer, integer, integer, text), desk.mail_domain_hash(text),
  desk.mail_sender_note(text, text, text), desk.mail_inbound_health(integer), desk.mail_inbound_audit2(), desk.mail_case_inbound_summary(text) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN
  GRANT EXECUTE ON FUNCTION desk.mail_ingest(text, text, text, text, integer, text, jsonb), desk.mail_sender_note(text, text, text), desk.mail_inbound_health(integer), desk.mail_inbound_audit2(), desk.mail_case_inbound_summary(text) TO desk_app;
END IF; END $g$;

-- SELFTEST (rolls back; success is the exception P0BA6) --------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad44_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD44 selftest: %', msg USING ERRCODE = 'P0BA5'; END IF; END $f$;
CREATE FUNCTION pg_temp.ad44_k(p text) RETURNS text LANGUAGE sql AS $f$ SELECT encode(sha256(convert_to(p, 'UTF8')), 'hex') $f$;
CREATE FUNCTION pg_temp.ad44_facts(p_over jsonb) RETURNS jsonb LANGUAGE sql AS $f$
  SELECT jsonb_build_object('trusted', true, 'dmarc', 'aligned_pass', 'spf', 'pass', 'dkim', 'pass', 'arc', 'none', 'from_level', 'ascii', 'from_mixed', false, 'from_confusable', false,
    'links', 0, 'link_mixed', 0, 'link_confusable', 0, 'link_userinfo', 0, 'link_ip', 0, 'link_punycode', 0, 'link_wrapped', 0, 'link_http', 0, 'images_remote', 0, 'images_tracker', 0) || COALESCE(p_over, '{}'::jsonb) $f$;
DO $$
DECLARE sfx text := substr(md5(random()::text), 1, 8); adr text; sysa text; r record; i integer; w text; dom text := 'sender-' || substr(md5(random()::text), 1, 8) || '.example'; dom2 text := 'other-' || substr(md5(random()::text), 1, 8) || '.example';
  thr text := pg_temp.ad44_k('thr' || sfx); m text; s0 bigint; c1 bigint; c2 bigint; ok boolean; hj jsonb; aj jsonb; sup uuid; n1 bigint; hash1 text; hash2 text; ev_first uuid;
BEGIN
  SELECT a.local_part INTO adr FROM desk.fadm_address a, LATERAL desk.fadm_route_inbound(a.local_part) q WHERE a.kind = 'mailbox' AND a.visibility <> 'private' ORDER BY a.local_part LIMIT 1;
  SELECT a.local_part INTO sysa FROM desk.fadm_address a WHERE a.kind = 'system' ORDER BY 1 LIMIT 1;
  PERFORM pg_temp.ad44_ok(adr IS NOT NULL AND sysa IS NOT NULL, 'AD05 has a mailbox address and a system address');
  s0 := (SELECT coalesce(max(seq), 0) FROM desk.fadm_ledger);

  -- 1) the system address: AD05 still routes it, the AD44 door refuses it (the loophole)
  PERFORM pg_temp.ad44_ok(EXISTS (SELECT 1 FROM desk.fadm_route_inbound(sysa)), 'AD05 still routes the system address, which is the loophole this file closes');
  SELECT count(*) INTO c1 FROM desk.fadm_case;
  SELECT * INTO r FROM desk.mail_ingest(sysa, pg_temp.ad44_k('sys' || sfx), pg_temp.ad44_k('sysT' || sfx), 'to the system address', 100, 'clean', pg_temp.ad44_facts(NULL));
  SELECT count(*) INTO c2 FROM desk.fadm_case;
  PERFORM pg_temp.ad44_ok(r.outcome = 'no_such_address' AND c1 = c2 AND NOT EXISTS (SELECT 1 FROM desk.fadm_inbound_message WHERE local_part = sysa), 'mail to a system address: no_such_address, no case, no row');

  -- 2) the pure standing function: every branch and every impossible input
  PERFORM pg_temp.ad44_ok(desk.mail_sender_standing(0, 0, 0, 'clean') = 'first_seen', 'no history is first_seen');
  PERFORM pg_temp.ad44_ok(desk.mail_sender_standing(0, 0, 0, 'spoof') = 'first_seen', 'no history is first_seen even for a bad message (first_bad needs a history)');
  PERFORM pg_temp.ad44_ok(desk.mail_sender_standing(3, 3, 0, 'clean') = 'seen', 'a short clean history is seen');
  PERFORM pg_temp.ad44_ok(desk.mail_sender_standing(5, 5, 0, 'clean') = 'trusted_history', 'five clean and no bad is trusted_history');
  PERFORM pg_temp.ad44_ok(desk.mail_sender_standing(5, 4, 0, 'clean') = 'seen', 'four clean is not yet trusted');
  PERFORM pg_temp.ad44_ok(desk.mail_sender_standing(6, 5, 1, 'clean') = 'seen', 'one bad in the history ends trust');
  PERFORM pg_temp.ad44_ok(desk.mail_sender_standing(5, 5, 0, 'caution') = 'trusted_history', 'a caution is neither clean nor bad: the history stays trusted');
  PERFORM pg_temp.ad44_ok(desk.mail_sender_standing(5, 5, 0, 'spoof') = 'flipped' AND desk.mail_sender_standing(9, 9, 0, 'suspicious') = 'flipped', 'a trusted sender suddenly suspicious or spoof is FLIPPED');
  PERFORM pg_temp.ad44_ok(desk.mail_sender_standing(4, 4, 0, 'spoof') = 'first_bad', 'four clean then bad is first_bad, not flipped');
  PERFORM pg_temp.ad44_ok(desk.mail_sender_standing(6, 5, 1, 'spoof') = 'repeat_bad' AND desk.mail_sender_standing(1, 0, 1, 'suspicious') = 'repeat_bad', 'a bad history and bad again is repeat_bad');
  PERFORM pg_temp.ad44_ok(desk.mail_sender_standing(-1, 0, 0, 'clean') IS NULL AND desk.mail_sender_standing(1, 1, 1, 'clean') IS NULL AND desk.mail_sender_standing(1, 1, 0, 'weird') IS NULL AND desk.mail_sender_standing(NULL, 0, 0, 'clean') IS NULL, 'an impossible history or a verdict outside the closed list is NULL');

  -- 3) the salted domain hash
  hash1 := desk.mail_domain_hash(dom); hash2 := desk.mail_domain_hash(upper(dom));
  PERFORM pg_temp.ad44_ok(hash1 ~ '^[0-9a-f]{64}$' AND hash1 = hash2, 'the domain hash is 64 hex and ignores case');
  PERFORM pg_temp.ad44_ok(hash1 <> desk.mail_domain_hash(dom2) AND hash1 <> pg_temp.ad44_k(dom), 'two domains differ and the hash is not a bare SHA-256 of the domain (the salt is in it)');
  PERFORM pg_temp.ad44_ok(desk.mail_domain_hash('') IS NULL AND desk.mail_domain_hash('a b.example') IS NULL AND desk.mail_domain_hash('-bad.example') IS NULL AND desk.mail_domain_hash(NULL) IS NULL AND desk.mail_domain_hash('x') IS NULL, 'anything that is not a domain has no hash');
  PERFORM pg_temp.ad44_ok((SELECT count(*) FROM desk.fadm_inbound_salt) = 1, 'exactly one salt row');

  -- 4) the sender history through the real door: five clean messages, then a spoof from the same domain = flipped
  FOR i IN 1..5 LOOP
    m := pg_temp.ad44_k('c' || i || sfx);
    SELECT * INTO r FROM desk.mail_ingest(adr, m, pg_temp.ad44_k('ct' || i || sfx), 'clean ' || i, 100, 'clean', pg_temp.ad44_facts(NULL));
    PERFORM pg_temp.ad44_ok(r.outcome = 'ingested' AND r.verdict = 'clean', 'clean message ' || i || ' is ingested');
    w := desk.mail_sender_note(adr, m, dom);
    PERFORM pg_temp.ad44_ok(w = CASE WHEN i = 1 THEN 'first_seen' WHEN i < 5 THEN 'seen' ELSE 'seen' END, 'standing before the fifth clean message is first_seen then seen: message ' || i || ' answered ' || coalesce(w, '-'));
  END LOOP;
  -- the sixth clean message now sees five clean before it: trusted_history
  m := pg_temp.ad44_k('c6' || sfx); PERFORM desk.mail_ingest(adr, m, pg_temp.ad44_k('ct6' || sfx), 'clean 6', 100, 'clean', pg_temp.ad44_facts(NULL));
  PERFORM pg_temp.ad44_ok(desk.mail_sender_note(adr, m, dom) = 'trusted_history', 'after five clean messages the sixth is trusted_history');
  m := pg_temp.ad44_k('b1' || sfx); SELECT * INTO r FROM desk.mail_ingest(adr, m, pg_temp.ad44_k('bt1' || sfx), 'now bad', 100, 'clean', pg_temp.ad44_facts('{"dmarc":"aligned_fail"}'));
  PERFORM pg_temp.ad44_ok(r.verdict IN ('suspicious', 'spoof'), 'the guard calls an aligned DMARC failure suspicious or worse: ' || coalesce(r.verdict, '-'));
  PERFORM pg_temp.ad44_ok(desk.mail_sender_note(adr, m, dom) = 'flipped', 'six clean messages, no bad, then a bad one from the SAME domain is FLIPPED');
  m := pg_temp.ad44_k('b2' || sfx); PERFORM desk.mail_ingest(adr, m, pg_temp.ad44_k('bt2' || sfx), 'bad again', 100, 'clean', pg_temp.ad44_facts('{"dmarc":"aligned_fail"}'));
  PERFORM pg_temp.ad44_ok(desk.mail_sender_note(adr, m, dom) = 'repeat_bad', 'the next bad message of that domain is repeat_bad');
  m := pg_temp.ad44_k('n1' || sfx); PERFORM desk.mail_ingest(adr, m, pg_temp.ad44_k('nt1' || sfx), 'a new bad domain', 100, 'clean', pg_temp.ad44_facts('{"dmarc":"aligned_fail"}'));
  PERFORM pg_temp.ad44_ok(desk.mail_sender_note(adr, m, dom2) = 'first_seen', 'a bad message from a never-seen domain is first_seen (no history to flip)');
  PERFORM pg_temp.ad44_ok(desk.mail_sender_note(adr, m, dom2) = 'duplicate', 'a second note for the same message is a duplicate');
  PERFORM pg_temp.ad44_ok(desk.mail_sender_note(adr, pg_temp.ad44_k('nope' || sfx), dom) = 'unknown_message', 'a note for an unknown message is refused');
  PERFORM pg_temp.ad44_ok(desk.mail_sender_note(adr, m, 'not a domain') = 'bad_shape' AND desk.mail_sender_note('Bad Local', m, dom) = 'bad_shape' AND desk.mail_sender_note(adr, 'xyz', dom) = 'bad_shape', 'bad inputs are bad_shape');
  m := pg_temp.ad44_k('q1' || sfx); PERFORM desk.mail_ingest(adr, m, pg_temp.ad44_k('qt1' || sfx), 'infected', 100, 'infected', NULL);
  PERFORM pg_temp.ad44_ok(desk.mail_sender_note(adr, m, dom) = 'quarantined', 'an infected message teaches the history nothing');
  -- privacy: the domain never reaches a table or the ledger
  PERFORM pg_temp.ad44_ok(NOT EXISTS (SELECT 1 FROM desk.fadm_ledger WHERE seq > s0 AND detail::text ILIKE '%' || dom || '%') AND NOT EXISTS (SELECT 1 FROM desk.fadm_inbound_sender_event e WHERE e.domain_hash = pg_temp.ad44_k(dom)), 'the sender domain appears in no ledger line and no row, only its salted hash does');
  PERFORM pg_temp.ad44_ok((SELECT count(*) FROM desk.fadm_ledger WHERE seq > s0 AND kind = 'mail.sender' AND detail ->> 'standing' = 'flipped') = 1, 'exactly one flipped ledger line');

  -- 5) the loop guard: 40 messages of one thread to one address in an hour are kept, the 41st is dropped
  FOR i IN 1..desk.mail_thread_limit() LOOP
    SELECT * INTO r FROM desk.mail_ingest(adr, pg_temp.ad44_k('L' || i || sfx), thr, 'loop ' || i, 50, 'clean', pg_temp.ad44_facts(NULL));
    PERFORM pg_temp.ad44_ok(r.outcome = 'ingested', 'message ' || i || ' of the thread is ingested: ' || coalesce(r.outcome, '-'));
  END LOOP;
  SELECT count(*) INTO c1 FROM desk.fadm_case;
  SELECT * INTO r FROM desk.mail_ingest(adr, pg_temp.ad44_k('Lover' || sfx), thr, 'loop over', 50, 'clean', pg_temp.ad44_facts(NULL));
  SELECT count(*) INTO c2 FROM desk.fadm_case;
  PERFORM pg_temp.ad44_ok(r.outcome = 'suppressed' AND r.case_ref IS NULL AND r.inbound_id IS NULL AND c1 = c2, 'the 41st message of the thread is suppressed and makes no case: ' || coalesce(r.outcome, '-'));
  PERFORM pg_temp.ad44_ok((SELECT count(*) FROM desk.fadm_inbound_suppressed WHERE msg_ref = pg_temp.ad44_k('Lover' || sfx)) = 1 AND NOT EXISTS (SELECT 1 FROM desk.fadm_inbound_message WHERE msg_ref = pg_temp.ad44_k('Lover' || sfx)), 'one suppressed row and no inbound row');
  PERFORM pg_temp.ad44_ok((SELECT count(*) FROM desk.fadm_ledger WHERE seq > s0 AND kind = 'mail.suppressed' AND detail ->> 'msg' = pg_temp.ad44_k('Lover' || sfx)) = 1, 'one suppression ledger line');
  PERFORM pg_temp.ad44_ok((SELECT outcome FROM desk.mail_ingest(adr, pg_temp.ad44_k('Lover' || sfx), thr, 'loop over', 50, 'clean', pg_temp.ad44_facts(NULL))) = 'suppressed' AND (SELECT count(*) FROM desk.fadm_inbound_suppressed WHERE msg_ref = pg_temp.ad44_k('Lover' || sfx)) = 1, 'a retry of a suppressed message is suppressed again and adds no second row');
  PERFORM pg_temp.ad44_ok((SELECT outcome FROM desk.mail_ingest(adr, pg_temp.ad44_k('L1' || sfx), thr, 'loop 1', 50, 'clean', pg_temp.ad44_facts(NULL))) = 'duplicate', 'a retry of a message that WAS kept is still a duplicate under the loop guard');
  PERFORM pg_temp.ad44_ok((SELECT outcome FROM desk.mail_ingest(adr, pg_temp.ad44_k('Lother' || sfx), pg_temp.ad44_k('otherthr' || sfx), 'another thread', 50, 'clean', pg_temp.ad44_facts(NULL))) = 'ingested', 'another thread of the same address is not affected');
  PERFORM pg_temp.ad44_ok(desk.mail_thread_limit() = 40, 'the limit is the constant 40');

  -- 6) the new tables are append-only (update, delete, truncate) and closed to PUBLIC
  SELECT id INTO sup FROM desk.fadm_inbound_suppressed LIMIT 1;
  ok := false; BEGIN UPDATE desk.fadm_inbound_suppressed SET size_bytes = 1; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad44_ok(ok, 'suppressed update refused');
  ok := false; BEGIN DELETE FROM desk.fadm_inbound_suppressed; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad44_ok(ok, 'suppressed delete refused');
  ok := false; BEGIN TRUNCATE desk.fadm_inbound_suppressed; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad44_ok(ok, 'suppressed truncate refused');
  ok := false; BEGIN UPDATE desk.fadm_inbound_sender_event SET standing = 'seen'; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad44_ok(ok, 'sender event update refused');
  ok := false; BEGIN DELETE FROM desk.fadm_inbound_sender_event; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad44_ok(ok, 'sender event delete refused');
  ok := false; BEGIN TRUNCATE desk.fadm_inbound_sender_event; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad44_ok(ok, 'sender event truncate refused');
  ok := false; BEGIN UPDATE desk.fadm_inbound_salt SET salt = repeat('a', 64); EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad44_ok(ok, 'the salt can never change');
  ok := false; BEGIN DELETE FROM desk.fadm_inbound_salt; EXCEPTION WHEN insufficient_privilege THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad44_ok(ok, 'the salt can never be deleted');
  ok := false; BEGIN INSERT INTO desk.fadm_inbound_sender_event (inbound_id, domain_hash, verdict, standing) VALUES (gen_random_uuid(), repeat('a', 64), 'clean', 'seen'); EXCEPTION WHEN foreign_key_violation THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad44_ok(ok, 'a sender event needs a real inbound message');
  ok := false; BEGIN INSERT INTO desk.fadm_inbound_sender_event (inbound_id, domain_hash, verdict, standing) SELECT id, repeat('a', 64), 'clean', 'invented' FROM desk.fadm_inbound_message LIMIT 1; EXCEPTION WHEN check_violation THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF; PERFORM pg_temp.ad44_ok(ok, 'an invented standing word is refused by the CHECK');

  -- 7) health: real numbers from the real rows
  hj := desk.mail_inbound_health(24);
  PERFORM pg_temp.ad44_ok((hj ->> 'hours')::int = 24 AND jsonb_array_length(hj -> 'series') BETWEEN 24 AND 25, 'the health series covers 24 hours: ' || jsonb_array_length(hj -> 'series'));
  PERFORM pg_temp.ad44_ok((hj #>> '{standing,flipped}')::int >= 1 AND (hj #>> '{standing,first_seen}')::int >= 2 AND (hj #>> '{standing,trusted_history}')::int >= 1 AND (hj #>> '{standing,repeat_bad}')::int >= 1, 'the standing histogram counts the events made above');
  PERFORM pg_temp.ad44_ok((SELECT sum((x ->> 'suppressed')::int) FROM jsonb_array_elements(hj -> 'series') x) >= 1 AND (SELECT sum((x ->> 'quarantined')::int) FROM jsonb_array_elements(hj -> 'series') x) >= 1, 'the series counts the suppressed and the quarantined message');
  PERFORM pg_temp.ad44_ok((hj #>> '{verdicts,clean}')::int >= 40 AND (hj #>> '{verdicts,suspicious}')::int + (hj #>> '{verdicts,spoof}')::int >= 3, 'the verdict histogram counts the clean and bad messages');
  PERFORM pg_temp.ad44_ok((hj #>> '{refused,no_such_address}')::int >= 1, 'the refused histogram counts the system-address refusal');
  PERFORM pg_temp.ad44_ok((hj #>> '{receipts,waiting}')::int >= 40 AND (hj #>> '{receipts,oldest_waiting_seconds}')::bigint >= 0 AND jsonb_typeof(hj -> 'per_address') = 'array' AND (hj ->> 'bytes')::bigint > 0, 'the receipt backlog and the byte count are real numbers');
  PERFORM pg_temp.ad44_ok((desk.mail_inbound_health(0) ->> 'hours')::int = 1 AND (desk.mail_inbound_health(100000) ->> 'hours')::int = 168 AND (desk.mail_inbound_health(NULL) ->> 'hours')::int = 24, 'the hour range is clamped to 1..168 (default 24)');

  -- 7b) the case summary for the card
  SELECT * INTO r FROM desk.mail_ingest(adr, pg_temp.ad44_k('sum1' || sfx), pg_temp.ad44_k('sumT' || sfx), 'summary', 100, 'clean', pg_temp.ad44_facts('{"auth_disagree":true}'));
  aj := desk.mail_case_inbound_summary(r.case_ref);
  PERFORM pg_temp.ad44_ok((aj ->> 'found')::boolean AND (aj ->> 'messages')::int = 1 AND aj ->> 'worst_verdict' = 'caution' AND (aj ->> 'disagree')::int = 1 AND aj ->> 'worst_standing' = 'none' AND NOT (aj ->> 'flipped')::boolean AND (aj ->> 'receipts')::int = 0, 'the summary of a fresh one-message case: ' || aj::text);
  PERFORM desk.mail_sender_note(adr, pg_temp.ad44_k('sum1' || sfx), dom2);
  PERFORM pg_temp.ad44_ok(desk.mail_case_inbound_summary(r.case_ref) ->> 'worst_standing' = 'seen', 'after the sender note the summary shows the standing');
  SELECT * INTO r FROM desk.mail_ingest(adr, pg_temp.ad44_k('L1' || sfx), thr, 'loop 1', 50, 'clean', pg_temp.ad44_facts(NULL));
  aj := desk.mail_case_inbound_summary(r.case_ref);
  PERFORM pg_temp.ad44_ok((aj ->> 'loop_dropped')::int = 1 AND (aj ->> 'messages')::int >= 40, 'the looping thread shows its dropped message and its kept ones: ' || aj::text);
  PERFORM pg_temp.ad44_ok(desk.mail_case_inbound_summary('nope') = '{"found": false}'::jsonb AND desk.mail_case_inbound_summary(NULL) = '{"found": false}'::jsonb, 'an unknown case is found=false');
  PERFORM pg_temp.ad44_ok(NOT has_function_privilege('public', 'desk.mail_case_inbound_summary(text)', 'EXECUTE'), 'PUBLIC cannot read the summary');

  -- 8) the stronger audit finds nothing and sees a real violation when there is one
  aj := desk.mail_inbound_audit2();
  PERFORM pg_temp.ad44_ok((aj ->> 'system_address_with_row')::int = 0 AND (aj ->> 'suppressed_with_case')::int = 0 AND (aj ->> 'suppressed_no_ledger_line')::int = 0 AND (aj ->> 'sender_event_without_verdict')::int = 0
    AND (aj ->> 'sender_event_no_ledger_line')::int = 0 AND (aj ->> 'standing_disagrees_with_history')::int = 0 AND (aj ->> 'salt_rows')::int = 1 AND (aj ->> 'ingested_without_verdict')::int = 0 AND (aj ->> 'no_ledger_line')::int = 0, 'the audit finds no violation: ' || aj::text);
  PERFORM pg_temp.ad44_ok(desk.mailguard_audit() ->> 'verdict_mismatch' = '0' AND desk.fadm_ledger_verify(), 'the guard audit and the ledger chain are still clean');

  -- 9) grants
  PERFORM pg_temp.ad44_ok(NOT has_function_privilege('public', 'desk.mail_ingest(text,text,text,text,integer,text,jsonb)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.mail_sender_note(text,text,text)', 'EXECUTE')
    AND NOT has_function_privilege('public', 'desk.mail_inbound_health(integer)', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.mail_inbound_audit2()', 'EXECUTE') AND NOT has_function_privilege('public', 'desk.mail_domain_hash(text)', 'EXECUTE'), 'PUBLIC can run none of the doors');
  PERFORM pg_temp.ad44_ok(NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') OR (has_function_privilege('desk_app', 'desk.mail_sender_note(text,text,text)', 'EXECUTE') AND has_function_privilege('desk_app', 'desk.mail_inbound_health(integer)', 'EXECUTE')
    AND NOT has_function_privilege('desk_app', 'desk.mail_domain_hash(text)', 'EXECUTE') AND NOT has_table_privilege('desk_app', 'desk.fadm_inbound_sender_event', 'SELECT') AND NOT has_table_privilege('desk_app', 'desk.fadm_inbound_salt', 'SELECT')), 'the app role has the doors and no direct table right, and cannot run the salted hash itself');
  RAISE EXCEPTION 'AD44 selftest passed, rolling back' USING ERRCODE = 'P0BA6';
EXCEPTION WHEN SQLSTATE 'P0BA6' THEN RAISE NOTICE 'AD44 selftest: ALL RULES PASSED (rows rolled back)';
END $$;
