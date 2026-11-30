
-- E205 (phase FV, card B12 = BL-48 KEY TRANSPARENCY, FOUNDER COPY, 1 Dec 2026 PKT): THE SECURITY ADDRESS AND THE "NO PRIVATE KEY EVER" GUARD. NEW file on top of E204; E204 is not edited (its door is replaced, as the Desk AD48 replaces AD45).
-- COPY SYSTEM: this file = the Desk file AD48 renamed by docs/cursor-work/server/carbon-copy.py (layer sql-keylog-guard) plus the founder adaptations in docs/claude/carbon-copy/sql-keylog-guard.json. Desk mailbox routing (queue, reply_from, grants) does not exist in the founder lane and is left out.
-- SCHEMA-FIRST: read before writing: E204 (public.fkey_address, public.fkey_event, public.fkey_event_add, public.fkey_refuse, public.fkey_note), E203 (public.fvault_openpgp_scan: the vault's own scan stays as it is), E102 (founder_audit_append), and the Desk source AD48.
-- ADVANCE-RESEARCH: [FV] B12 step G3a (docs/claude/anexomail-command-center/admin-desk/D6-B12-STEP-G3A-RESEARCH-LIST-30NOV.md, read again for this copy): RFC 9580 section 4 packet headers, RFC 9980, draft-koch-openpgp-webkey-service, RFC 9116, OWASP Logging.
-- DECISION-READ: docs/claude/B12-FOUNDER-COPY-AUDIT-01DEC.md and docs/claude/COPY-SYSTEM-LAW-01DEC.md.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E205.sql
-- WHAT IT ADDS: the address row security (restricted mailbox) in public.fkey_address; functions public.fkey_openpgp_scan, public.fkey_event_nosecret (BEFORE INSERT trigger), public.fkey_custody_audit; the replaced door public.fkey_event_add that answers secret_key / armored first.
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the two doors only; PUBLIC has nothing. RULE 52 COMBO: S=yes M=N/A L=yes.

-- E205 (phase 1n, card B12 = BL-48 KEY TRANSPARENCY, step G3a: THE SECURITY ADDRESS AND THE "NO PRIVATE KEY EVER" GUARD). NEW file on top of AD05 and AD45..AD47; AD05 gets only the seed row, AD45 is NOT edited (its door is replaced below with the same shape plus one check).
-- ======================================================================================================================================================================================================
-- HIS WORD (30 Nov 2026 18:55 PKT): the first real key belongs to security@anexomail.com, the PRIVATE KEY STAYS ONLY ON THE FOUNDER'S OWN DEVICE, never in the Command Center OS, never on a server. A hacker on the server must find nothing to steal.
-- E205 = AD01..AD47 CARRIED FORWARD. WHAT E205 ADDS:
--   1) security@anexomail.com: a RESTRICTED mailbox (nobody in the founder reads it unless an explicit live grant exists, and there is none), mail goes to the support queue with the restricted flag, replies leave from security@.
--      The mail to it is encrypted to the key only the founder holds, so even a granted person would see ciphertext.
--   2) THE DATABASE REFUSES SECRET KEY MATERIAL: public.fkey_openpgp_scan() walks the OpenPGP packet headers of a certificate (RFC 9580 section 4: old and new packet format, all four length forms) and counts Secret-Key (tag 5) and
--      Secret-Subkey (tag 7) packets. A certificate that carries one is refused with the closed word secret_key; armored text (a "-----BEGIN" block, the directory serves binary) is refused with armored. Two doors: key_event_add answers the word
--      (and writes a ledger line), and a BEFORE INSERT trigger on the key log is the last line of defence, so even a direct insert cannot put a private key into the log.
--   3) CUSTODY AUDIT FROM THE REAL ROWS: public.fkey_custody_audit() scans every stored certificate and counts secret, armored and unparsed ones; the answer must be zero secret, one ledger line per run with counts only.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 forced RLS, CHECK constraints that carry his rules, BEFORE INSERT triggers, SECURITY DEFINER doors with pinned search_path and timeouts, pure-SQL OpenPGP packet parser (no extension, no superuser),
--   closed answer words, append-only key log (AD35 freeze), rolled-back selftest.
-- SCHEMA-FIRST: read before writing: AD05 (public.fkey_address with its CHECKs and the seed, desk.fadm_mailbox, desk.fadm_mailbox_grant, fadm_route_inbound, fadm_reply_from, fadm_mailbox_private_guard), AD45 (public.fkey_event, key_event_guard,
--   key_event_add, key_refuse, key_current), AD47 (selftest style and the certificate bytes it uses), AD01/AD02 (desk.fadm_audit, desk.fadm_ledger_kind).
-- ADVANCE-RESEARCH: [1n] B12 step G3a (docs/claude/anexomail-command-center/admin-desk/D6-B12-STEP-G3A-RESEARCH-LIST-30NOV.md): RFC 9580 section 4 (packet header formats and length encodings) and section 5 (tag 5 Secret-Key, tag 6 Public-Key, tag 7 Secret-Subkey,
--   tag 14 Public-Subkey; unchanged for v6 keys and RFC 9980 PQC keys), draft-koch-openpgp-webkey-service (the directory serves a binary public certificate), RFC 9116 (security.txt names a security contact address), OWASP Logging (counts only in the ledger).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/E205-check.sql
-- WHAT IT ADDS: ledger words key.custody, ad48.selftest; rows security in public.fkey_address and desk.fadm_mailbox; functions public.fkey_openpgp_scan, public.fkey_event_nosecret, public.fkey_custody_audit; trigger key_event_00nosecret; door public.fkey_event_add replaced (closed words secret_key, armored added).
-- WHO MAY RUN IT: the installer role (sql-run.sh). The founder service role gets the two doors only; PUBLIC has nothing.
-- HONEST LIMITS: the parser reads packet headers, not the packet bodies, so it can say "this is a secret packet" but not "this is a valid certificate"; bytes that do not parse as OpenPGP at all are allowed through as before and are only COUNTED as unparsed (the real certificate checks stay in the client and the kernel).
--   A secret key can never be proven absent from a stranger's device; this file only guarantees it cannot enter the founder database through the key doors.

DO $pf$ BEGIN
  IF to_regclass('public.fkey_address') IS NULL OR to_regclass('public.fkey_event') IS NULL OR to_regprocedure('public.fkey_event_add(text,text,text,text,bytea)') IS NULL OR to_regprocedure('public.fkey_refuse(text)') IS NULL OR to_regprocedure('public.fkey_note(uuid,text,jsonb)') IS NULL THEN
    RAISE EXCEPTION 'E205 needs E204 first (public.fkey_address, public.fkey_event, public.fkey_event_add, public.fkey_refuse, public.fkey_note)' USING ERRCODE = 'P0BE0';
  END IF;
END $pf$;


-- 1) LEDGER WORDS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- 2) security@ ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
INSERT INTO public.fkey_address (local_part, kind, visibility, purpose) VALUES
  ('security', 'mailbox', 'restricted', 'Security reports and the public security contact (RFC 9116); the key is held only by the founder and the mail is encrypted to it')
ON CONFLICT (local_part) DO NOTHING;

-- 3) THE OPENPGP PACKET SCANNER ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- answer: {"why": ok | secret_key | armored | bad_header | truncated | partial_length | indeterminate_length | too_many | null_input, "packets": n, "public_keys": n, "secret_packets": n}
CREATE OR REPLACE FUNCTION public.fkey_openpgp_scan(p_cert bytea) RETURNS jsonb LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = pg_catalog AS $f$
DECLARE n integer; i integer := 0; b integer; o integer; lt integer; tag integer; hdr integer; len bigint; pk integer := 0; sk integer := 0; pkts integer := 0; why text := 'ok';
BEGIN
  IF p_cert IS NULL THEN RETURN jsonb_build_object('why', 'null_input', 'packets', 0, 'public_keys', 0, 'secret_packets', 0); END IF;
  n := octet_length(p_cert);
  IF n >= 10 AND substring(p_cert FROM 1 FOR 10) = decode('2d2d2d2d2d424547494e', 'hex') THEN
    RETURN jsonb_build_object('why', 'armored', 'packets', 0, 'public_keys', 0, 'secret_packets', 0);
  END IF;
  WHILE i < n LOOP
    b := get_byte(p_cert, i);
    IF b < 128 THEN why := 'bad_header'; EXIT; END IF;
    IF (b & 64) <> 0 THEN                                  -- new packet format (RFC 9580 section 4.2.1)
      tag := b & 63;
      IF i + 1 >= n THEN why := 'truncated'; EXIT; END IF;
      o := get_byte(p_cert, i + 1);
      IF o < 192 THEN len := o; hdr := 2;
      ELSIF o < 224 THEN
        IF i + 2 >= n THEN why := 'truncated'; EXIT; END IF;
        len := ((o - 192)::bigint << 8) + get_byte(p_cert, i + 2) + 192; hdr := 3;
      ELSIF o = 255 THEN
        IF i + 5 >= n THEN why := 'truncated'; EXIT; END IF;
        len := (get_byte(p_cert, i + 2)::bigint << 24) | (get_byte(p_cert, i + 3)::bigint << 16) | (get_byte(p_cert, i + 4)::bigint << 8) | get_byte(p_cert, i + 5); hdr := 6;
      ELSE why := 'partial_length'; EXIT; END IF;           -- 224..254 = partial body, never used by a key packet
    ELSE                                                    -- old packet format (RFC 9580 section 4.2.2)
      tag := (b >> 2) & 15; lt := b & 3;
      IF lt = 0 THEN IF i + 1 >= n THEN why := 'truncated'; EXIT; END IF; len := get_byte(p_cert, i + 1); hdr := 2;
      ELSIF lt = 1 THEN IF i + 2 >= n THEN why := 'truncated'; EXIT; END IF; len := (get_byte(p_cert, i + 1)::bigint << 8) | get_byte(p_cert, i + 2); hdr := 3;
      ELSIF lt = 2 THEN IF i + 4 >= n THEN why := 'truncated'; EXIT; END IF; len := (get_byte(p_cert, i + 1)::bigint << 24) | (get_byte(p_cert, i + 2)::bigint << 16) | (get_byte(p_cert, i + 3)::bigint << 8) | get_byte(p_cert, i + 4); hdr := 5;
      ELSE why := 'indeterminate_length'; EXIT; END IF;
    END IF;
    IF i + hdr + len > n THEN why := 'truncated'; EXIT; END IF;
    pkts := pkts + 1;
    IF tag IN (5, 7) THEN sk := sk + 1; ELSIF tag = 6 THEN pk := pk + 1; END IF;
    IF pkts > 20000 THEN why := 'too_many'; EXIT; END IF;
    i := i + hdr + len::integer;
  END LOOP;
  IF sk > 0 THEN why := 'secret_key'; END IF;               -- a secret packet wins over every other finding
  RETURN jsonb_build_object('why', why, 'packets', pkts, 'public_keys', pk, 'secret_packets', sk);
END $f$;
COMMENT ON FUNCTION public.fkey_openpgp_scan(bytea) IS 'E205: walks the OpenPGP packet headers of a binary certificate (RFC 9580 section 4) and counts public key (tag 6) and secret key / secret subkey (tags 5, 7) packets; armored text is reported as armored. Reads headers only.';

-- 4) THE LAST LINE OF DEFENCE: no secret packet and no armor can enter the key log by any route ----------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fkey_event_nosecret() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public AS $f$
DECLARE w text;
BEGIN
  w := public.fkey_openpgp_scan(NEW.cert) ->> 'why';
  IF w IN ('secret_key', 'armored') THEN
    RAISE EXCEPTION 'key log refuses this certificate: %', w USING ERRCODE = 'P0BE1';
  END IF;
  RETURN NEW;
END $f$;
DROP TRIGGER IF EXISTS key_event_00nosecret ON public.fkey_event;
CREATE TRIGGER key_event_00nosecret BEFORE INSERT ON public.fkey_event FOR EACH ROW EXECUTE FUNCTION public.fkey_event_nosecret();

-- the write door of AD45, same shape, plus the check that answers a closed word first (and leaves a ledger line)
CREATE OR REPLACE FUNCTION public.fkey_event_add(p_local text, p_kind text, p_algo text, p_fingerprint text, p_cert bytea) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' SET lock_timeout = '2s' AS $f$
DECLARE act text; ak text; vis text; sc text;
BEGIN
  IF p_local IS NULL OR p_kind IS NULL OR p_algo IS NULL OR p_fingerprint IS NULL OR p_cert IS NULL OR p_kind NOT IN ('publish', 'rotate', 'revoke')
     OR p_algo NOT IN ('v6_pqc', 'v6_classic', 'v4_classic') OR (p_fingerprint !~ '^[0-9a-f]{40}$' AND p_fingerprint !~ '^[0-9a-f]{64}$') OR octet_length(p_cert) NOT BETWEEN 64 AND 262144 THEN
    RETURN public.fkey_refuse('bad_input');
  END IF;
  sc := public.fkey_openpgp_scan(p_cert) ->> 'why';
  IF sc IN ('secret_key', 'armored') THEN RETURN public.fkey_refuse(sc); END IF;
  SELECT kind, visibility INTO ak, vis FROM public.fkey_address WHERE local_part = p_local;
  IF ak IS NULL OR ak NOT IN ('mailbox', 'forward', 'send_only') OR vis IN ('private', 'system') THEN RETURN public.fkey_refuse('no_such_address'); END IF;
  PERFORM pg_advisory_xact_lock(hashtext('public.fkey_event'));
  SELECT e.fingerprint INTO act FROM public.fkey_event e WHERE e.local_part = p_local AND e.kind IN ('publish', 'rotate')
     AND NOT EXISTS (SELECT 1 FROM public.fkey_event r WHERE r.local_part = e.local_part AND r.kind = 'revoke' AND r.fingerprint = e.fingerprint AND r.seq > e.seq)
     AND NOT EXISTS (SELECT 1 FROM public.fkey_event n WHERE n.local_part = e.local_part AND n.kind IN ('publish', 'rotate') AND n.seq > e.seq)
   ORDER BY e.seq DESC LIMIT 1;
  IF p_kind = 'publish' AND act IS NOT NULL THEN RETURN public.fkey_refuse('already_published'); END IF;
  IF p_kind = 'rotate' AND act IS NULL THEN RETURN public.fkey_refuse('no_active_key'); END IF;
  IF p_kind = 'rotate' AND act = p_fingerprint THEN RETURN public.fkey_refuse('same_key'); END IF;
  IF p_kind = 'revoke' AND act IS NULL THEN RETURN public.fkey_refuse('no_active_key'); END IF;
  IF p_kind = 'revoke' AND act <> p_fingerprint THEN RETURN public.fkey_refuse('unknown_key'); END IF;
  INSERT INTO public.fkey_event (local_part, kind, algo, fingerprint, cert, cert_sha256, wkd_hash, leaf_data) VALUES (p_local, p_kind, p_algo, p_fingerprint, p_cert, '\x00'::bytea, 'y', '\x00'::bytea);
  PERFORM public.fkey_note(NULL, 'key.' || p_kind, jsonb_build_object('fingerprint', p_fingerprint, 'algo', p_algo));
  RETURN 'ok';
END $f$;
COMMENT ON FUNCTION public.fkey_event_add(text, text, text, text, bytea) IS 'AD45 + E205: publish, rotate or revoke the key of a company address; one active key per address; private, system and unknown addresses are refused; a certificate that carries a secret key packet or is armored is refused (secret_key, armored). The caller is the signed Rust door.';

-- 5) CUSTODY AUDIT -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.fkey_custody_audit() RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '20s' AS $f$
DECLARE total bigint := 0; sec bigint := 0; arm bigint := 0; unp bigint := 0; r record; w text; res jsonb;
BEGIN
  FOR r IN SELECT cert FROM public.fkey_event LOOP
    total := total + 1; w := public.fkey_openpgp_scan(r.cert) ->> 'why';
    IF w = 'secret_key' THEN sec := sec + 1; ELSIF w = 'armored' THEN arm := arm + 1; ELSIF w <> 'ok' THEN unp := unp + 1; END IF;
  END LOOP;
  res := jsonb_build_object('certificates', total, 'secret', sec, 'armored', arm, 'unparsed', unp);
  PERFORM public.fkey_note(NULL, 'key.custody', res);
  RETURN res;
END $f$;
COMMENT ON FUNCTION public.fkey_custody_audit() IS 'E205: scans every stored certificate and counts secret, armored and unparsed ones (secret must be 0); writes one ledger line with counts only.';

REVOKE ALL ON FUNCTION public.fkey_openpgp_scan(bytea) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.fkey_event_nosecret() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.fkey_custody_audit() FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
  GRANT EXECUTE ON FUNCTION public.fkey_custody_audit() TO service_role;
  GRANT EXECUTE ON FUNCTION public.fkey_openpgp_scan(bytea) TO service_role;
END IF; END $g$;

-- 6) SELFTEST (rolled back; P0BE2 = success) ---------------------------------------------------------------------------------------------------------------------------------------------------------------
SELECT public.fkey_harden();
CREATE FUNCTION pg_temp.ad48_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'E205 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE loc text; pub bytea; sec bytea; secsub bytea; oldsec bytea; two bytea; five bytea; part bytea; arm bytea; junk bytea; fp text := repeat('4', 40); a jsonb; w text; trig boolean := false; n0 bigint;
BEGIN
  -- the address
  PERFORM pg_temp.ad48_ok(EXISTS (SELECT 1 FROM public.fkey_address WHERE local_part = 'security' AND kind = 'mailbox' AND visibility = 'restricted'), 'security@ is a restricted mailbox');
  -- the scanner on hand-made packets (new format 1, 2 and 5 length octets, old format)
  pub := decode('c6', 'hex') || decode('46', 'hex') || decode(repeat('11', 70), 'hex');                 -- tag 6, len 70
  sec := decode('c5', 'hex') || decode('46', 'hex') || decode(repeat('22', 70), 'hex');                 -- tag 5, len 70
  secsub := decode('c7', 'hex') || decode('46', 'hex') || decode(repeat('33', 70), 'hex');              -- tag 7, len 70
  oldsec := decode('94', 'hex') || decode('46', 'hex') || decode(repeat('44', 70), 'hex');              -- old format tag 5, one length octet
  two := decode('c6c06c', 'hex') || decode(repeat('55', 300), 'hex');                                   -- tag 6, two-octet length 300 (192 + 108)
  five := decode('c6ff0000012c', 'hex') || decode(repeat('66', 300), 'hex');                            -- tag 6, five-octet length 300
  PERFORM pg_temp.ad48_ok(public.fkey_openpgp_scan(pub) @> '{"why":"ok","packets":1,"public_keys":1,"secret_packets":0}'::jsonb, 'a public key packet is ok');
  PERFORM pg_temp.ad48_ok(public.fkey_openpgp_scan(two) @> '{"why":"ok","packets":1,"public_keys":1}'::jsonb AND public.fkey_openpgp_scan(five) @> '{"why":"ok","packets":1,"public_keys":1}'::jsonb, 'two-octet and five-octet lengths are read');
  PERFORM pg_temp.ad48_ok(public.fkey_openpgp_scan(sec) ->> 'why' = 'secret_key' AND public.fkey_openpgp_scan(secsub) ->> 'why' = 'secret_key' AND public.fkey_openpgp_scan(oldsec) ->> 'why' = 'secret_key', 'secret key, secret subkey and an old-format secret key are all found');
  PERFORM pg_temp.ad48_ok(public.fkey_openpgp_scan(pub || secsub) ->> 'why' = 'secret_key' AND (public.fkey_openpgp_scan(pub || secsub) ->> 'secret_packets')::int = 1 AND (public.fkey_openpgp_scan(pub || secsub) ->> 'public_keys')::int = 1, 'a secret subkey behind a public key is still found');
  arm := convert_to('-----BEGIN PGP PRIVATE KEY BLOCK-----' || repeat('A', 40), 'UTF8');
  PERFORM pg_temp.ad48_ok(public.fkey_openpgp_scan(arm) ->> 'why' = 'armored', 'armored text is named armored');
  PERFORM pg_temp.ad48_ok(public.fkey_openpgp_scan(decode('c646', 'hex')) ->> 'why' = 'truncated' AND public.fkey_openpgp_scan(decode('01', 'hex')) ->> 'why' = 'bad_header' AND public.fkey_openpgp_scan(decode('c6e1aabb', 'hex')) ->> 'why' = 'partial_length' AND public.fkey_openpgp_scan(decode('9b', 'hex')) ->> 'why' = 'indeterminate_length' AND public.fkey_openpgp_scan(NULL) ->> 'why' = 'null_input', 'broken input gets a closed word');
  -- the door
  INSERT INTO public.fkey_address (local_part, kind, visibility, purpose) VALUES ('kltest', 'mailbox', 'staff', 'selftest') ON CONFLICT DO NOTHING; loc := 'kltest';
  PERFORM pg_temp.ad48_ok(loc IS NOT NULL, 'one company mailbox without a key is needed');
  PERFORM pg_temp.ad48_ok(public.fkey_event_add(loc, 'publish', 'v6_pqc', fp, sec) = 'secret_key', 'a certificate with a secret key packet is refused by the door');
  PERFORM pg_temp.ad48_ok(public.fkey_event_add(loc, 'publish', 'v6_pqc', fp, pub || secsub) = 'secret_key', 'a public key followed by a secret subkey is refused by the door');
  PERFORM pg_temp.ad48_ok(public.fkey_event_add(loc, 'publish', 'v6_pqc', fp, arm) = 'armored', 'armored text is refused by the door');
  PERFORM pg_temp.ad48_ok(NOT EXISTS (SELECT 1 FROM public.fkey_event WHERE fingerprint = fp), 'nothing of the refused certificates is in the key log');
  PERFORM pg_temp.ad48_ok(public.fkey_event_add(loc, 'publish', 'v6_pqc', fp, pub) = 'ok', 'a public certificate is accepted');
  PERFORM pg_temp.ad48_ok(public.fkey_current(loc) ->> 'state' = 'active', 'and it is the active key');
  -- the trigger itself, with the door out of the way
  BEGIN
    INSERT INTO public.fkey_event (local_part, kind, algo, fingerprint, cert, cert_sha256, wkd_hash, leaf_data) VALUES (loc, 'rotate', 'v6_pqc', repeat('5', 40), sec, '\x00'::bytea, 'y', '\x00'::bytea);
    RAISE EXCEPTION 'no refusal' USING ERRCODE = 'P0BE3';
  EXCEPTION WHEN SQLSTATE 'P0BE1' THEN trig := true;
  END;
  PERFORM pg_temp.ad48_ok(trig, 'a direct insert of a secret key into the key log is refused by the trigger');
  -- the audit
  junk := decode('ab', 'hex') || decode(repeat('cd', 90), 'hex');
  PERFORM pg_temp.ad48_ok(public.fkey_event_add(loc, 'rotate', 'v6_pqc', repeat('6', 40), junk) = 'ok', 'bytes that are not OpenPGP pass as before');
  a := public.fkey_custody_audit();
  PERFORM pg_temp.ad48_ok((a ->> 'secret')::int = 0 AND (a ->> 'armored')::int = 0 AND (a ->> 'certificates')::int >= 2 AND (a ->> 'unparsed')::int >= 1, 'the custody audit finds no secret and counts the unparsed one');
  PERFORM pg_temp.ad48_ok((public.founder_audit_verify() IS NULL), 'the ledger chain verifies');
  RAISE EXCEPTION 'E205 selftest passed, rolling back' USING ERRCODE = 'P0BE2';
EXCEPTION WHEN SQLSTATE 'P0BE2' THEN RAISE NOTICE 'E205 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

SELECT public.fkey_harden();
