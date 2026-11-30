
-- E206 (phase FV, card B12 = BL-48 KEY TRANSPARENCY, FOUNDER COPY, 1 Dec 2026 PKT): PUBLISH THE PUBLIC CERTIFICATE BEHIND A FRESH PASSKEY TOUCH. NEW file on top of E203, E204 and E205; none of them is edited.
-- COPY SYSTEM: this file = the Desk file AD51 renamed by docs/cursor-work/server/carbon-copy.py (layer sql-keylog-publish) plus the founder adaptations in docs/claude/carbon-copy/sql-keylog-publish.json. Desk owner / passkey tables become the founder's: founder_accounts, fvault_touch, the door fvault_take_touch.
-- SCHEMA-FIRST: read before writing: E203 (public.fvault_touch, public.fvault_take_touch, public.fvault_is_founder, public.fvault_cert), E204 (public.fkey_event_add, public.fkey_address, public.fkey_note), E205 (the guard in the door), E102 (founder_accounts), and the Desk source AD51.
-- ADVANCE-RESEARCH: [FV] B12 (docs/claude/anexomail-command-center/admin-desk/D6-B12-STEP-G3V-V1-RESEARCH-LIST-30NOV.md, read again for this copy): WebAuthn level 3 user verification, draft-koch-openpgp-webkey-service (public part only), RFC 9980, OWASP Logging.
-- DECISION-READ: docs/claude/B12-FOUNDER-COPY-AUDIT-01DEC.md and docs/claude/COPY-SYSTEM-LAW-01DEC.md.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E206.sql
-- WHAT IT ADDS: table public.fkey_vault_publish (one row per publish: founder, touch, address, fingerprint; append-only); functions public.fkey_vault_publish_touch (the touch door) and public.fkey_vault_orphans (published key with no sealed vault certificate).
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the two doors only; PUBLIC has nothing. RULE 52 COMBO: S=yes M=N/A L=yes.

-- E206 (phase 1p, card B12 = BL-48 KEY TRANSPARENCY, the sealed vault: PUBLISH THE PUBLIC CERTIFICATE BEHIND A TOUCH). NEW file on top of AD45, AD48, AD49, AD50; none of them is edited.
-- ======================================================================================================================================================================================================
-- HIS WORD (30 Nov 2026): the key is made in his browser; only the PUBLIC certificate goes into the key log; only a fresh passkey touch of the owner may put it there. Until E206 the only door for the key log was the root-only command line;
-- the browser ceremony needs one door that (1) burns one fresh verified touch of that owner, (2) allows only a RESTRICTED mailbox (security@), (3) hands the certificate to the existing AD48 guard (no secret packet, no armor), (4) writes counts only to the ledger.
-- E206 = AD01..AD50 CARRIED FORWARD. WHAT E206 ADDS: public.fkey_vault_publish_touch(owner, touch, local, fingerprint, cert) with the closed words ok, no_fresh_touch, bad_input, not_restricted, secret_key, armored, already_published, no_such_address, refused; ledger word ad51.selftest.
-- ADVANCE TECHNOLOGY BASE: PostgreSQL 16 SECURITY DEFINER door with pinned search_path + timeouts, single-use touch consumed in the SAME transaction as the write (a failed publish does not burn a touch twice: the whole function rolls back), AD48 pure-SQL OpenPGP packet scan, append-only key log (AD35 freeze), RFC 9162 Merkle leaf made by the AD45 guard.
-- SCHEMA-FIRST: read before writing: AD45 (public.fkey_event, key_event_guard, key_event_add, key_current), AD48 (key_event_add with the secret-key refusal, public.fkey_refuse, security@ in public.fkey_address with visibility restricted), AD49 (key_vault_put needs an ACTIVE matching key event), AD50 (passkey_take_touch, fadm_passkey_touch, the touch doors and their grants).
-- ADVANCE-RESEARCH: [1r] B12 vault publish (docs/claude/anexomail-command-center/admin-desk/D6-B12-STEP-G3V-V1-RESEARCH-LIST-30NOV.md): RFC 9580 section 5 (public key packets tag 6 and 14 only in a published certificate), RFC 9980 (PQC algorithms in v6 certificates), RFC 9162 (Certificate Transparency v2 Merkle tree for the key log), W3C WebAuthn Level 3 (user verification = the owner was present), OWASP Logging (counts only).
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/E206-check.sql
-- WHAT IT ADDS: ledger words key.vault.publish, ad51.selftest; table public.fkey_vault_publish (APPEND-ONLY: who published which fingerprint behind which touch, forced RLS, foreign keys to the owner and the touch); functions public.fkey_vault_publish_touch and public.fkey_vault_orphans (a self-audit: a published key with NO sealed vault, the exact loss case of a closed tab); EXECUTE for service_role on the touch door only.
-- WHO MAY RUN IT: the installer role (sql-run.sh); the founder service role gets the one door, never a table right. PUBLIC has nothing.
-- HONEST LIMITS: the database cannot verify an OpenPGP signature or that the bytes are a good certificate; it refuses secret packets and armor (AD48) and the kernel in the browser makes and checks the certificate; a touch proves the owner was present, not that the key is good.

DO $pf$ BEGIN
  IF to_regprocedure('public.fkey_event_add(text,text,text,text,bytea)') IS NULL OR to_regprocedure('public.fkey_openpgp_scan(bytea)') IS NULL OR to_regprocedure('public.fvault_take_touch(uuid,bigint)') IS NULL OR to_regprocedure('public.fvault_is_founder(uuid)') IS NULL OR to_regclass('public.fvault_cert') IS NULL THEN
    RAISE EXCEPTION 'E206 needs E203, E204 and E205 first' USING ERRCODE = 'P0BF5';
  END IF;
END $pf$;



CREATE TABLE IF NOT EXISTS public.fkey_vault_publish (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_id    uuid   NOT NULL REFERENCES public.founder_accounts(user_id),
  touch_id    bigint NOT NULL UNIQUE REFERENCES public.fvault_touch(id),
  local_part  text   NOT NULL CHECK (local_part ~ '^[a-z0-9._-]{1,40}$'),
  fingerprint text   NOT NULL CHECK (fingerprint ~ '^[0-9a-f]{64}$'),
  at          timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS fkey_vault_publish_local ON public.fkey_vault_publish (local_part, at);
ALTER TABLE public.fkey_vault_publish ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fkey_vault_publish FORCE ROW LEVEL SECURITY;
REVOKE ALL ON public.fkey_vault_publish FROM PUBLIC;
DO $p$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname = 'public' AND tablename = 'fkey_vault_publish' AND policyname = 'p_vp_none') THEN
    CREATE POLICY p_vp_none ON public.fkey_vault_publish FOR ALL USING (false) WITH CHECK (false);
  END IF;
  DROP TRIGGER IF EXISTS vp_noupdate ON public.fkey_vault_publish;
  CREATE TRIGGER vp_noupdate BEFORE UPDATE ON public.fkey_vault_publish FOR EACH ROW EXECUTE FUNCTION public.fkey_frozen();
  DROP TRIGGER IF EXISTS vp_nodelete ON public.fkey_vault_publish;
  CREATE TRIGGER vp_nodelete BEFORE DELETE ON public.fkey_vault_publish FOR EACH ROW EXECUTE FUNCTION public.fkey_frozen();
  DROP TRIGGER IF EXISTS vp_notrunc ON public.fkey_vault_publish;
  CREATE TRIGGER vp_notrunc BEFORE TRUNCATE ON public.fkey_vault_publish FOR EACH STATEMENT EXECUTE FUNCTION public.fkey_frozen();
END $p$;

CREATE OR REPLACE FUNCTION public.fkey_vault_publish_touch(p_owner uuid, p_touch bigint, p_local text, p_fingerprint text, p_cert bytea) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '8s' SET lock_timeout = '2s' AS $f$
DECLARE ak text; vis text; w text;
BEGIN
  IF p_owner IS NULL OR p_touch IS NULL OR p_local IS NULL OR p_fingerprint IS NULL OR p_cert IS NULL OR p_local !~ '^[a-z0-9._-]{1,40}$' OR p_fingerprint !~ '^[0-9a-f]{64}$' OR octet_length(p_cert) NOT BETWEEN 64 AND 262144 THEN RETURN 'bad_input'; END IF;
  IF NOT public.fvault_is_founder(p_owner) THEN RETURN 'not_founder'; END IF;
  SELECT kind, visibility INTO ak, vis FROM public.fkey_address WHERE local_part = p_local;
  IF ak IS NULL THEN RETURN 'no_such_address'; END IF;
  IF ak <> 'mailbox' OR vis <> 'restricted' THEN RETURN 'not_restricted'; END IF;
  IF NOT public.fvault_take_touch(p_owner, p_touch) THEN RETURN 'no_fresh_touch'; END IF;
  w := public.fkey_event_add(p_local, 'publish', 'v6_pqc', p_fingerprint, p_cert);
  IF w IN ('ok', 'secret_key', 'armored', 'already_published', 'no_such_address', 'bad_input') THEN
    IF w = 'ok' THEN
      INSERT INTO public.fkey_vault_publish (owner_id, touch_id, local_part, fingerprint) VALUES (p_owner, p_touch, p_local, p_fingerprint);
      PERFORM public.fkey_note(p_owner, 'key.vault.publish', jsonb_build_object('local', p_local, 'fingerprint', p_fingerprint));
    END IF;
    RETURN w;
  END IF;
  RETURN 'refused';
END $f$;
COMMENT ON FUNCTION public.fkey_vault_publish_touch(uuid, bigint, text, text, bytea) IS 'E206: one fresh passkey touch of the owner publishes the PUBLIC certificate of a restricted mailbox (security@) in the key log; secret packets and armor are refused by AD48; closed answer words.';
REVOKE ALL ON FUNCTION public.fkey_vault_publish_touch(uuid, bigint, text, text, bytea) FROM PUBLIC;
DO $g$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
  GRANT EXECUTE ON FUNCTION public.fkey_vault_publish_touch(uuid, bigint, text, text, bytea) TO service_role;
END IF; END $g$;

-- SELF-AUDIT: a restricted mailbox whose ACTIVE key has no sealed vault bound to its certificate = a key nobody can open (the tab closed between publish and save). Counts and addresses only; the owner then rotates.
CREATE OR REPLACE FUNCTION public.fkey_vault_orphans() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, public SET statement_timeout = '5s' AS $f$
  SELECT jsonb_build_object('orphans', coalesce(jsonb_agg(e.local_part ORDER BY e.local_part), '[]'::jsonb), 'count', count(*))
  FROM public.fkey_event e JOIN public.fkey_address a ON a.local_part = e.local_part AND a.kind = 'mailbox' AND a.visibility = 'restricted'
  WHERE e.kind IN ('publish', 'rotate')
    AND NOT EXISTS (SELECT 1 FROM public.fkey_event n WHERE n.local_part = e.local_part AND n.kind IN ('publish', 'rotate', 'revoke') AND n.seq > e.seq)
    AND NOT EXISTS (SELECT 1 FROM public.fvault_cert v WHERE v.cert_sha256 = e.cert_sha256)
$f$;
REVOKE ALL ON FUNCTION public.fkey_vault_orphans() FROM PUBLIC;
DO $g2$ BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN GRANT EXECUTE ON FUNCTION public.fkey_vault_orphans() TO service_role; END IF; END $g2$;

SELECT public.fkey_harden();
CREATE FUNCTION pg_temp.ad51_ok(c boolean, msg text) RETURNS void LANGUAGE plpgsql AS $f$ BEGIN IF c IS NOT TRUE THEN RAISE EXCEPTION 'E206 selftest: %', msg; END IF; END $f$;
DO $t$
DECLARE o uuid; o2 uuid;
  pub bytea := decode('04' || repeat('11', 64), 'hex'); cred bytea := decode(repeat('a7', 32), 'hex'); c text; tid bigint;
  cert bytea := decode('c646', 'hex') || decode(repeat('22', 70), 'hex'); sec bytea := decode('c548', 'hex') || decode(repeat('33', 72), 'hex'); fp text := repeat('7', 64); r text; tid0 bigint; ok boolean;
BEGIN
  INSERT INTO public.fkey_address (local_part, kind, visibility, purpose) VALUES ('kltest', 'mailbox', 'staff', 'selftest') ON CONFLICT DO NOTHING;
  SELECT user_id INTO o FROM public.founder_accounts ORDER BY user_id LIMIT 1;
  IF o IS NULL THEN RAISE NOTICE 'E206 selftest SKIPPED: no founder account yet'; RAISE EXCEPTION 'skip' USING ERRCODE = 'P0BF6'; END IF;
  IF EXISTS (SELECT 1 FROM public.fvault_passkey WHERE user_id = o) THEN RAISE NOTICE 'E206 selftest SKIPPED: the founder already has real passkeys, the selftest never touches them'; RAISE EXCEPTION 'skip' USING ERRCODE = 'P0BF6'; END IF;
  o2 := gen_random_uuid();
  c := public.fvault_challenge_new(o, 'register') ->> 'challenge';
  PERFORM pg_temp.ad51_ok(public.fvault_passkey_register(o, cred, pub, true, 'phone', c) = 'ok', 'a passkey is registered');
  c := public.fvault_challenge_new(o, 'assert') ->> 'challenge'; tid := (public.fvault_passkey_assert(o, cred, 1, c) ->> 'touch')::bigint;
  PERFORM pg_temp.ad51_ok(public.fkey_vault_publish_touch(o, tid, 'security', 'xyz', cert) = 'bad_input' AND public.fkey_vault_publish_touch(NULL, tid, 'security', fp, cert) = 'bad_input', 'bad input is refused before the touch is used');
  PERFORM pg_temp.ad51_ok(public.fkey_vault_publish_touch(o, tid, 'nobody-here', fp, cert) = 'no_such_address', 'an unknown address is refused');
  PERFORM pg_temp.ad51_ok(public.fkey_vault_publish_touch(o, tid, 'kltest', fp, cert) = 'not_restricted', 'an open mailbox is refused (only restricted ones use the vault)');
  PERFORM pg_temp.ad51_ok(public.fkey_vault_publish_touch(o2, tid, 'security', fp, cert) = 'not_founder', 'an owner who is not the founder is refused');
  PERFORM pg_temp.ad51_ok(public.fkey_vault_publish_touch(o, 999999999, 'security', fp, cert) = 'no_fresh_touch', 'no touch, no publish');
  IF public.fkey_current('security') ->> 'state' = 'none' THEN
    PERFORM pg_temp.ad51_ok(public.fkey_vault_publish_touch(o, tid, 'security', fp, sec) = 'secret_key', 'a secret key packet is refused');
    c := public.fvault_challenge_new(o, 'assert') ->> 'challenge'; tid := (public.fvault_passkey_assert(o, cred, 2, c) ->> 'touch')::bigint;
    PERFORM pg_temp.ad51_ok(public.fkey_vault_publish_touch(o, tid, 'security', fp, convert_to('-----BEGIN PGP PUBLIC KEY BLOCK----- ' || repeat('A', 80), 'UTF8')) = 'armored', 'armored text is refused');
    c := public.fvault_challenge_new(o, 'assert') ->> 'challenge'; tid := (public.fvault_passkey_assert(o, cred, 3, c) ->> 'touch')::bigint;
    tid0 := tid; r := public.fkey_vault_publish_touch(o, tid, 'security', fp, cert);
    PERFORM pg_temp.ad51_ok(r = 'ok' AND public.fkey_current('security') ->> 'state' <> 'none', 'a fresh touch publishes the public certificate');
    PERFORM pg_temp.ad51_ok(public.fkey_vault_publish_touch(o, tid, 'security', fp, cert) = 'no_fresh_touch', 'a touch works once');
    PERFORM pg_temp.ad51_ok((SELECT count(*) FROM public.fkey_vault_publish WHERE owner_id = o AND local_part = 'security' AND fingerprint = fp AND touch_id = tid0) = 1, 'the publish is recorded with its owner and its touch');
    PERFORM pg_temp.ad51_ok(public.fkey_vault_orphans() -> 'orphans' ? 'security' AND (public.fkey_vault_orphans() ->> 'count')::int >= 1, 'a published key with no sealed vault shows up as an orphan');
    ok := false; BEGIN UPDATE public.fkey_vault_publish SET fingerprint = repeat('1', 64); EXCEPTION WHEN OTHERS THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
    ok := false; BEGIN DELETE FROM public.fkey_vault_publish; EXCEPTION WHEN OTHERS THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
    ok := false; BEGIN TRUNCATE public.fkey_vault_publish; EXCEPTION WHEN OTHERS THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
    ok := false; BEGIN INSERT INTO public.fkey_vault_publish (owner_id, touch_id, local_part, fingerprint) VALUES (o, tid0, 'security', 'short'); EXCEPTION WHEN check_violation THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;
    ok := false; BEGIN INSERT INTO public.fkey_vault_publish (owner_id, touch_id, local_part, fingerprint) VALUES (o, tid0, 'security', repeat('2', 64)); EXCEPTION WHEN unique_violation THEN ok := true; END; IF NOT ok THEN RAISE EXCEPTION 'no refusal'; END IF;

    c := public.fvault_challenge_new(o, 'assert') ->> 'challenge'; tid := (public.fvault_passkey_assert(o, cred, 4, c) ->> 'touch')::bigint;
    PERFORM pg_temp.ad51_ok(public.fkey_vault_publish_touch(o, tid, 'security', repeat('8', 64), cert) = 'already_published', 'a second publish while one is active is refused');
  END IF;
  PERFORM pg_temp.ad51_ok(jsonb_typeof(public.fkey_vault_orphans() -> 'orphans') = 'array' AND NOT has_function_privilege('public', 'public.fkey_vault_orphans()', 'EXECUTE'), 'the orphan audit answers and is closed to PUBLIC');
  PERFORM pg_temp.ad51_ok(NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') OR has_function_privilege('service_role', 'public.fkey_vault_publish_touch(uuid,bigint,text,text,bytea)', 'EXECUTE'), 'the app role can run the touch door');
  RAISE EXCEPTION 'E206 selftest passed, rolling back' USING ERRCODE = 'P0BF6';
EXCEPTION WHEN SQLSTATE 'P0BF6' THEN RAISE NOTICE 'E206 selftest: ALL RULES PASSED (rows rolled back)';
END $t$;

SELECT public.fkey_harden();
