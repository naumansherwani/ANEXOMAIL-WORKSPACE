
-- CHECK E206 (founder publish behind a touch). Writes nothing. Every row must say t. Copy of the Desk AD51 check (layer sql-check-publish).
-- E206 CHECK (sealed vault: publish the public certificate behind a touch): every row must be true
SELECT 'the publish door exists, is SECURITY DEFINER with a pinned search_path and is closed to PUBLIC' AS rule,
  (SELECT count(*) FROM pg_proc WHERE oid IN ('public.fkey_vault_publish_touch(uuid,bigint,text,text,bytea)'::regprocedure, 'public.fkey_vault_orphans()'::regprocedure) AND prosecdef AND proconfig::text LIKE '%search_path%') = 2
  AND NOT has_function_privilege('public', 'public.fkey_vault_publish_touch(uuid,bigint,text,text,bytea)', 'EXECUTE') AND NOT has_function_privilege('public', 'public.fkey_vault_orphans()', 'EXECUTE')
UNION ALL SELECT 'the app role can run the touch door and the orphan audit', NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') OR (has_function_privilege('service_role', 'public.fkey_vault_publish_touch(uuid,bigint,text,text,bytea)', 'EXECUTE') AND has_function_privilege('service_role', 'public.fkey_vault_orphans()', 'EXECUTE'))
UNION ALL SELECT 'the publish record has forced row security, a deny-all policy and no right for PUBLIC', (SELECT count(*) FROM pg_class WHERE oid = 'public.fkey_vault_publish'::regclass AND relrowsecurity AND relforcerowsecurity) = 1
  AND (SELECT count(*) FROM pg_policies WHERE schemaname = 'public' AND tablename = 'fkey_vault_publish' AND policyname = 'p_vp_none') = 1 AND NOT has_table_privilege('public', 'public.fkey_vault_publish', 'SELECT')
UNION ALL SELECT 'the publish record is append-only: no update, delete or truncate trigger is missing', (SELECT count(*) FROM pg_trigger WHERE tgrelid = 'public.fkey_vault_publish'::regclass AND tgname IN ('vp_noupdate', 'vp_nodelete', 'vp_notrunc') AND NOT tgisinternal) = 3
UNION ALL SELECT 'every publish record points to a real owner and a real touch (FACT from the real rows)', NOT EXISTS (SELECT 1 FROM public.fkey_vault_publish p WHERE NOT EXISTS (SELECT 1 FROM public.founder_accounts o WHERE o.user_id = p.owner_id) OR NOT EXISTS (SELECT 1 FROM public.fvault_touch t WHERE t.id = p.touch_id AND t.user_id = p.owner_id))
UNION ALL SELECT 'every published fingerprint in the record is a key log event of that address (FACT from the real rows)', NOT EXISTS (SELECT 1 FROM public.fkey_vault_publish p WHERE NOT EXISTS (SELECT 1 FROM public.fkey_event e WHERE e.local_part = p.local_part AND e.fingerprint = p.fingerprint AND e.kind IN ('publish', 'rotate')))
UNION ALL SELECT 'no secret key packet is in the key log (FACT from the real rows)', (public.fkey_custody_audit() ->> 'secret')::int = 0
UNION ALL SELECT 'the orphan audit answers', public.fkey_vault_orphans() ? 'count'
UNION ALL SELECT 'the ledger chain verifies', (public.founder_audit_verify() IS NULL);
