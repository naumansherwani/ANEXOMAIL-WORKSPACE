-- SCHEMA-FIRST: AD01, AD02, AD45, AD48, AD49, AD50, AD52, AD53, AD61, AD62, AD63 (read before writing; none of them is edited)
-- ADVANCE-RESEARCH: [BL-R3A0-MIGRATE MIG-4d part 3] a key rotation that is committed but not finished is a half-finished rotation, not a failed one: the screen finishes it (Finish making your vault); a rotation is verified after it is stored; see Rule 52 tenth entry
-- AD64 = AD01..AD63 CARRIED FORWARD (builds on AD45 + AD48 desk.fadm_key_event, AD49 desk.fadm_key_vault, AD52 desk.fadm_vault_is_owner, AD61 desk.fadm_host_served, AD63 desk.fadm_vault_renew + desk.fadm_vault_renew_state). None of them is edited.
-- AD64 (phase BL-R3A0-MIGRATE DOMAIN, checklist line MIG-4d part 3, SIDE: ADMIN DESK, RESOLUTION HUB): THE VAULT HISTORY AND THE FINISH STATE OF THE NEW-VAULT SCREEN.
-- =====================================================================================================================================================================================================
-- WHY (found by reading the installed SQL, 6 Dec 2026): after a renewal (AD63) the old vault row stays, so the state stays 'renew' until the new vault is put. If the tab is closed between the renewal touch and the seal,
--   the new key lived only in that tab and is gone; AD63 already lets a second renewal replace it (the state is still 'renew'), but the screen could not TELL that a renewal was left half-finished, and the Chairman
--   had no way to see his past renewals. This file adds ONE read door that answers both, from the record and the key log alone.
-- WHAT IT ADDS: desk.fadm_vault_renew_history(owner, local, as_of) (read door with AS OF history, closed words: ok, bad_input, not_owner, no_such_address, not_restricted): pending = the newest renewal made the key that is active now and no sealed vault
--   is bound to that key yet (a half-finished renewal); rows = the last 20 renewals of the address (time, served address, last 8 characters of the old and new key, the old version, whether the new key got its sealed vault).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD64-check.sql
-- WHAT IT NEVER DOES: its only write is ONE hash-chained ledger line vault.history per reader, address and 10 minutes (advisory lock, so never two); never reads a ciphertext, never returns a whole fingerprint, never a key, never a touch id; it never touches the founder side or the awam database. PUBLIC and anon have nothing.
-- WHO MAY RUN IT: the installer role (desk-sql-install.sh). The door is called only behind the RFC 9421 signed vault prefix and the open Security Vault; answers leave signed by Ed25519 AND ML-DSA-65. RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: a half-finished renewal cannot be continued with the SAME new key after the tab is closed (that key never left the tab); it is finished by one more renewal with a fresh key, which AD63 already allows.
DO $pf$ BEGIN
  IF to_regprocedure('desk.fadm_vault_renew_state(uuid,text)') IS NULL OR to_regprocedure('desk.fadm_vault_renew_touch(uuid,bigint,text,text,bytea)') IS NULL OR to_regprocedure('desk.fadm_vault_is_owner(uuid)') IS NULL
     OR to_regprocedure('desk.fadm_host_served()') IS NULL OR to_regclass('desk.fadm_vault_renew') IS NULL OR to_regclass('desk.fadm_key_vault') IS NULL OR to_regclass('desk.fadm_key_event') IS NULL THEN
    RAISE EXCEPTION 'AD64 needs AD45, AD49, AD52, AD61 and AD63 first' USING ERRCODE = 'P0C32';
  END IF;
END $pf$;

BEGIN;

INSERT INTO desk.fadm_ledger_kind (kind, severity, note) VALUES
  ('vault.history', 'notice', 'BL-R3A0-MIGRATE AD64: the Chairman read the vault history of a restricted mailbox (counts and key endings only); at most one line per owner, address and 10 minutes')
ON CONFLICT (kind) DO NOTHING;

-- 1) THE ONE READ DOOR (as-of history; its only write is ONE throttled, hash-chained ledger line per reader, address and 10 minutes: OWASP logging of access to security data) -------------------------------------------
CREATE OR REPLACE FUNCTION desk.fadm_vault_renew_history(p_owner uuid, p_local text, p_as_of timestamptz DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = pg_catalog, desk SET statement_timeout = '3s' SET lock_timeout = '1s' AS $f$
DECLARE ak text; vis text; afp text; asha bytea; lastnew text; pend boolean; rws jsonb; tt timestamptz := coalesce(p_as_of, clock_timestamp());
BEGIN   -- closed outcome words: ok, bad_input, not_owner, no_such_address, not_restricted
  IF p_local IS NULL OR p_local !~ '^[a-z0-9._-]{1,40}$' OR tt > clock_timestamp() + interval '5 seconds' THEN RETURN jsonb_build_object('why', 'bad_input'); END IF;
  IF NOT desk.fadm_vault_is_owner(p_owner) THEN RETURN jsonb_build_object('why', 'not_owner'); END IF;
  SELECT kind, visibility INTO ak, vis FROM desk.fadm_address WHERE local_part = p_local;
  IF ak IS NULL THEN RETURN jsonb_build_object('why', 'no_such_address'); END IF;
  IF ak <> 'mailbox' OR vis <> 'restricted' THEN RETURN jsonb_build_object('why', 'not_restricted'); END IF;
  -- the active key AS OF tt, read exactly as AD49 key_vault_put and AD63 read it (so the three can never disagree when tt is now)
  SELECT e.fingerprint, e.cert_sha256 INTO afp, asha FROM desk.fadm_key_event e WHERE e.local_part = p_local AND e.kind IN ('publish', 'rotate') AND e.at <= tt
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq AND r.at <= tt)
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event nx WHERE nx.local_part = e.local_part AND nx.kind IN ('publish', 'rotate') AND nx.seq > e.seq AND nx.at <= tt)
   ORDER BY e.seq DESC LIMIT 1;
  SELECT new_fingerprint INTO lastnew FROM desk.fadm_vault_renew WHERE local_part = p_local AND at <= tt ORDER BY seq DESC LIMIT 1;
  -- half-finished: the newest renewal made the active key AND no sealed vault is bound to the active key (as of tt)
  pend := lastnew IS NOT NULL AND afp IS NOT NULL AND lastnew = afp AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_vault v WHERE v.local_part = p_local AND v.cert_sha256 = asha AND v.at <= tt);
  SELECT coalesce(jsonb_agg(jsonb_build_object(
           'at', to_char(q.at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'), 'served', q.served,
           'old_end', right(q.old_fingerprint, 8), 'new_end', right(q.new_fingerprint, 8), 'old_version', q.old_version,
           'sealed', EXISTS (SELECT 1 FROM desk.fadm_key_event e JOIN desk.fadm_key_vault v ON v.local_part = e.local_part AND v.cert_sha256 = e.cert_sha256
                              WHERE e.local_part = q.local_part AND e.kind = 'rotate' AND e.fingerprint = q.new_fingerprint AND v.at <= tt)) ORDER BY q.seq DESC), '[]'::jsonb)
    INTO rws FROM (SELECT * FROM desk.fadm_vault_renew WHERE local_part = p_local AND at <= tt ORDER BY seq DESC LIMIT 20) q;
  -- one ledger line per reader, address and 10 minutes; the advisory lock makes two reads at the same moment write ONE line, never two
  PERFORM pg_advisory_xact_lock(hashtext('desk.fadm_vault_renew_history:' || p_owner::text || ':' || p_local));
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_ledger l WHERE l.kind = 'vault.history' AND l.actor = p_owner AND l.detail ->> 'local' = p_local AND l.ts > clock_timestamp() - interval '10 minutes') THEN
    PERFORM desk.fadm_audit(p_owner, 'vault.history', jsonb_build_object('local', p_local, 'rows', jsonb_array_length(rws), 'pending', coalesce(pend, false), 'as_of', p_as_of IS NOT NULL));
  END IF;
  RETURN jsonb_build_object('why', 'ok', 'pending', coalesce(pend, false), 'rows', rws, 'as_of', to_char(tt AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'));
END $f$;
COMMENT ON FUNCTION desk.fadm_vault_renew_history(uuid, text, timestamptz) IS 'AD64: the Chairman reads, now or AS OF a past time, whether a renewal was left half-finished (pending) and his last 20 renewals (time, address, last 8 characters of the old and new key, sealed or not); its only write is one throttled ledger line; never a key.';

REVOKE ALL ON FUNCTION desk.fadm_vault_renew_history(uuid, text, timestamptz) FROM PUBLIC;
DO $g$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'desk_app') THEN GRANT EXECUTE ON FUNCTION desk.fadm_vault_renew_history(uuid, text, timestamptz) TO desk_app; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN REVOKE ALL ON FUNCTION desk.fadm_vault_renew_history(uuid, text, timestamptz) FROM anon; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN REVOKE ALL ON FUNCTION desk.fadm_vault_renew_history(uuid, text, timestamptz) FROM authenticated; END IF;
END $g$;

-- SELFTEST (rolled back; P0C33 = success) ----------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ad64_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'AD64 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; a1 uuid; sfx text := replace(gen_random_uuid()::text, '-', ''); h text := '$argon2id$v=19$m=19456,t=2,p=1$c2VsZnRlc3Q$c2VsZnRlc3RzZWxmdGVzdHNlbGZ0ZXN0';
  pub bytea := decode('04' || repeat('11', 64), 'hex'); n1 bytea := decode(repeat('e1', 32), 'hex'); n2 bytea := decode(repeat('e2', 32), 'hex');
  certA bytea := decode('c646', 'hex') || decode(repeat('62', 70), 'hex'); certB bytea := decode('c646', 'hex') || decode(repeat('64', 70), 'hex'); certC bytea := decode('c646', 'hex') || decode(repeat('65', 70), 'hex'); t_before timestamptz;
  fpA text := repeat('1', 64); fpB text := repeat('2', 64); fpC text := repeat('3', 64); c text; t1 bigint; t2 bigint; s jsonb; asha bytea; n_before integer;
  wr_old jsonb := jsonb_build_array(jsonb_build_object('cred', repeat('f1', 32), 'salt', repeat('01', 32), 'iv', repeat('02', 12), 'wrapped', repeat('03', 48)), jsonb_build_object('cred', repeat('f2', 32), 'salt', repeat('04', 32), 'iv', repeat('05', 12), 'wrapped', repeat('06', 48)));
  wr_new jsonb := jsonb_build_array(jsonb_build_object('cred', repeat('e1', 32), 'salt', repeat('07', 32), 'iv', repeat('08', 12), 'wrapped', repeat('09', 48)), jsonb_build_object('cred', repeat('e2', 32), 'salt', repeat('0a', 32), 'iv', repeat('0b', 12), 'wrapped', repeat('0c', 48)));
  ct bytea := decode('41585631', 'hex') || decode(repeat('7e', 48), 'hex');
BEGIN
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, status, active) VALUES ('o64-' || sfx || '@selftest.invalid', 'AD64 Chairman', 'owner', h, 'active', true) RETURNING id INTO o;
  INSERT INTO desk.fadm_owner (email, display_name, role, pw_hash, passkey_required, status, active) VALUES ('a64-' || sfx || '@selftest.invalid', 'AD64 Executive', 'agent', NULL, true, 'active', true) RETURNING id INTO a1;
  -- closed words first
  PERFORM pg_temp.ad64_ok(desk.fadm_vault_renew_history(o, 'X!') ->> 'why' = 'bad_input', 'a bad name is refused');
  PERFORM pg_temp.ad64_ok(desk.fadm_vault_renew_history(a1, 'security') ->> 'why' = 'not_owner' AND desk.fadm_vault_renew_history(NULL, 'security') ->> 'why' = 'not_owner', 'an Executive and nobody get not_owner');
  PERFORM pg_temp.ad64_ok(desk.fadm_vault_renew_history(o, 'nobody-here') ->> 'why' = 'no_such_address', 'an unknown address is refused');
  SELECT count(*) INTO n_before FROM desk.fadm_vault_renew WHERE local_part = 'security'; t_before := clock_timestamp(); PERFORM pg_sleep(0.05);
  -- an active key and a sealed vault of the old address
  IF desk.key_current('security') ->> 'state' = 'none' THEN PERFORM pg_temp.ad64_ok(desk.key_event_add('security', 'publish', 'v6_pqc', fpA, certA) = 'ok', 'a test key is published'); END IF;
  SELECT e.cert_sha256 INTO asha FROM desk.fadm_key_event e WHERE e.local_part = 'security' AND e.kind IN ('publish', 'rotate')
     AND NOT EXISTS (SELECT 1 FROM desk.fadm_key_event nx WHERE nx.local_part = e.local_part AND nx.seq > e.seq AND nx.kind IN ('publish', 'rotate', 'revoke')) ORDER BY e.seq DESC LIMIT 1;
  IF NOT EXISTS (SELECT 1 FROM desk.fadm_key_vault WHERE local_part = 'security' AND cert_sha256 = asha) THEN
    PERFORM pg_temp.ad64_ok(desk.key_vault_put('security', asha, decode(repeat('02', 12), 'hex'), ct, wr_old) = 'ok', 'a sealed vault of the old address exists');
  END IF;
  s := desk.fadm_vault_renew_history(o, 'security');
  PERFORM pg_temp.ad64_ok(s ->> 'why' = 'ok' AND (s ->> 'pending')::boolean = false AND jsonb_array_length(s -> 'rows') = least(n_before, 20), 'before any renewal nothing is half-finished');
  -- two keys of this address, none opens the vault
  c := desk.passkey_challenge(o, 'register') ->> 'challenge'; PERFORM pg_temp.ad64_ok(desk.passkey_register(o, n1, pub, true, 'Key one', c) = 'ok', 'key one');
  c := desk.passkey_challenge(o, 'register') ->> 'challenge'; PERFORM pg_temp.ad64_ok(desk.passkey_register(o, n2, pub, true, 'Key two', c) = 'ok', 'key two');
  PERFORM pg_temp.ad64_ok(desk.fadm_vault_renew_status(o, 'security') ->> 'state' = 'renew', 'the screen is told to renew');
  -- first renewal, then the tab is "closed" (no seal)
  c := desk.passkey_challenge(o, 'assert') ->> 'challenge'; t1 := (desk.passkey_assert(o, n1, 1, c) ->> 'touch')::bigint;
  PERFORM pg_temp.ad64_ok(desk.fadm_vault_renew_touch(o, t1, 'security', fpB, certB) = 'ok', 'the first renewal is accepted');
  s := desk.fadm_vault_renew_history(o, 'security');
  PERFORM pg_temp.ad64_ok((s ->> 'pending')::boolean AND s -> 'rows' -> 0 ->> 'new_end' = right(fpB, 8) AND (s -> 'rows' -> 0 ->> 'sealed')::boolean = false, 'a renewal without a seal is half-finished and its row says not sealed');
  PERFORM pg_temp.ad64_ok(length(s -> 'rows' -> 0 ->> 'old_end') = 8 AND length(s -> 'rows' -> 0 ->> 'new_end') = 8 AND position(fpB IN s::text) = 0, 'only the last 8 characters of a key ever leave the door');
  PERFORM pg_temp.ad64_ok(desk.fadm_vault_renew_status(o, 'security') ->> 'state' = 'renew', 'a half-finished renewal leaves the state at renew, so it can be finished');
  -- FINISH: one more renewal with a fresh key (the lost key is replaced), then the seal
  c := desk.passkey_challenge(o, 'assert') ->> 'challenge'; t2 := (desk.passkey_assert(o, n2, 1, c) ->> 'touch')::bigint;
  PERFORM pg_temp.ad64_ok(desk.fadm_vault_renew_touch(o, t2, 'security', fpC, certC) = 'ok', 'the half-finished renewal is finished with a fresh key');
  s := desk.fadm_vault_renew_history(o, 'security');
  PERFORM pg_temp.ad64_ok((s ->> 'pending')::boolean AND s -> 'rows' -> 0 ->> 'new_end' = right(fpC, 8) AND s -> 'rows' -> 0 ->> 'old_end' = right(fpB, 8), 'the newest row replaces the lost key and is still waiting for its seal');
  PERFORM pg_temp.ad64_ok(desk.key_vault_put('security', (SELECT e.cert_sha256 FROM desk.fadm_key_event e WHERE e.local_part = 'security' AND e.kind = 'rotate' AND e.fingerprint = fpC), decode(repeat('0d', 12), 'hex'), ct, wr_new) = 'ok', 'the new vault is sealed');
  s := desk.fadm_vault_renew_history(o, 'security');
  PERFORM pg_temp.ad64_ok((s ->> 'pending')::boolean = false AND (s -> 'rows' -> 0 ->> 'sealed')::boolean AND (s -> 'rows' -> 1 ->> 'sealed')::boolean = false, 'after the seal nothing is half-finished; the replaced row stays not sealed for ever');
  PERFORM pg_temp.ad64_ok(desk.fadm_vault_renew_status(o, 'security') ->> 'state' = 'openable', 'verified after the rotation: the keys of this address open the new vault');
  PERFORM pg_temp.ad64_ok(jsonb_array_length(s -> 'rows') <= 20 AND s -> 'rows' -> 0 ->> 'at' ~ '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$', 'at most 20 rows, times in UTC');
  PERFORM pg_temp.ad64_ok((desk.fadm_vault_renew_audit() ->> 'ok')::boolean, 'the AD63 audit is still clean');
  PERFORM pg_temp.ad64_ok(NOT has_function_privilege('public', 'desk.fadm_vault_renew_history(uuid,text,timestamptz)', 'EXECUTE'), 'PUBLIC cannot call the door');
  -- AS OF: before the first renewal of this test nothing was half-finished and the rows of this test did not exist
  s := desk.fadm_vault_renew_history(o, 'security', t_before);
  PERFORM pg_temp.ad64_ok(s ->> 'why' = 'ok' AND (s ->> 'pending')::boolean = false AND jsonb_array_length(s -> 'rows') = least(n_before, 20), 'as of a past time the history is what it was then');
  PERFORM pg_temp.ad64_ok(desk.fadm_vault_renew_history(o, 'security', clock_timestamp() + interval '1 day') ->> 'why' = 'bad_input', 'a time in the future is refused');
  -- the only write: ONE throttled ledger line per reader and address in 10 minutes, however many reads
  PERFORM pg_temp.ad64_ok((SELECT count(*) = 1 FROM desk.fadm_ledger WHERE kind = 'vault.history' AND actor = o AND detail ->> 'local' = 'security'), 'many reads write exactly one ledger line');
  PERFORM pg_temp.ad64_ok((SELECT count(*) = 0 FROM desk.fadm_ledger WHERE kind = 'vault.history' AND actor = a1), 'a refused reader writes no line');
  IF desk.fadm_vault_renew_history(o, NULL) ->> 'why' <> 'bad_input' THEN RAISE EXCEPTION 'no refusal'; END IF;
  RAISE EXCEPTION 'AD64 selftest passed, rolling back' USING ERRCODE = 'P0C33';
EXCEPTION WHEN SQLSTATE 'P0C33' THEN RAISE NOTICE 'AD64 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

COMMIT;
