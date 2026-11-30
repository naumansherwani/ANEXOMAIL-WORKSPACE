
-- CHECK E205 (founder security@ address and the no-private-key guard). Writes nothing. Every row must say t. Copy of the Desk AD48 check (layer sql-check-guard).
-- E205 CHECK (Key Transparency B12 step G3a: security@ and the no-private-key guard): every row must be true
SELECT 'security@ is a restricted mailbox in the support queue with its own reply address' AS rule,
  EXISTS (SELECT 1 FROM public.fkey_address WHERE local_part = 'security' AND kind = 'mailbox' AND visibility = 'restricted')
UNION ALL SELECT 'the two doors are SECURITY DEFINER with a pinned search_path and closed to PUBLIC', (SELECT count(*) FROM pg_proc WHERE oid IN ('public.fkey_event_nosecret()'::regprocedure, 'public.fkey_custody_audit()'::regprocedure, 'public.fkey_event_add(text,text,text,text,bytea)'::regprocedure) AND prosecdef AND EXISTS (SELECT 1 FROM unnest(proconfig) c WHERE c LIKE 'search_path=%')) = 3
  AND NOT has_function_privilege('public', 'public.fkey_event_nosecret()', 'EXECUTE') AND NOT has_function_privilege('public', 'public.fkey_custody_audit()', 'EXECUTE') AND NOT has_function_privilege('public', 'public.fkey_openpgp_scan(bytea)', 'EXECUTE')
UNION ALL SELECT 'the app role may run the audit but has no right on the key log table', NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') OR (has_function_privilege('service_role', 'public.fkey_custody_audit()', 'EXECUTE') AND NOT has_table_privilege('service_role', 'public.fkey_event', 'INSERT') AND NOT has_table_privilege('service_role', 'public.fkey_event', 'SELECT'))
UNION ALL SELECT 'the last-line trigger sits on the key log and is enabled', EXISTS (SELECT 1 FROM pg_trigger WHERE tgrelid = 'public.fkey_event'::regclass AND tgname = 'key_event_00nosecret' AND tgenabled = 'O' AND NOT tgisinternal)
UNION ALL SELECT 'the door answers the closed word secret_key for a secret packet and armored for armor (pure scanner vectors)',
  public.fkey_openpgp_scan(decode('c546', 'hex') || decode(repeat('22', 70), 'hex')) ->> 'why' = 'secret_key' AND public.fkey_openpgp_scan(decode('c746', 'hex') || decode(repeat('33', 70), 'hex')) ->> 'why' = 'secret_key' AND public.fkey_openpgp_scan(decode('9446', 'hex') || decode(repeat('44', 70), 'hex')) ->> 'why' = 'secret_key'
  AND public.fkey_openpgp_scan(convert_to('-----BEGIN PGP PRIVATE KEY BLOCK-----' || repeat('A', 40), 'UTF8')) ->> 'why' = 'armored' AND public.fkey_openpgp_scan(decode('c646', 'hex') || decode(repeat('11', 70), 'hex')) ->> 'why' = 'ok'
UNION ALL SELECT 'no stored certificate carries a secret key packet or armor (FACT from the real rows)', NOT EXISTS (SELECT 1 FROM public.fkey_event WHERE public.fkey_openpgp_scan(cert) ->> 'why' IN ('secret_key', 'armored'))
UNION ALL SELECT 'the ledger chain verifies', (public.founder_audit_verify() IS NULL);
