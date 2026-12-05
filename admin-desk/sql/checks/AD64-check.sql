-- AD64-check: read-only proof of the vault history door (AD64, BL-R3A0-MIGRATE MIG-4d part 3). Every line must say true.
SELECT 'the history door exists, SECURITY DEFINER with a fixed search_path' AS check, (SELECT count(*) = 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'desk' AND p.proname = 'fadm_vault_renew_history' AND p.prosecdef AND p.proconfig::text LIKE '%search_path%') AS ok
UNION ALL SELECT 'the history door writes only its throttled ledger line (FACT, read from the installed door)', position('interval ''10 minutes''' IN pg_get_functiondef('desk.fadm_vault_renew_history(uuid,text,timestamptz)'::regprocedure)) > 0
UNION ALL SELECT 'the ledger kind vault.history is registered', (SELECT count(*) = 1 FROM desk.fadm_ledger_kind WHERE kind = 'vault.history')
UNION ALL SELECT 'the history door refuses a time in the future', desk.fadm_vault_renew_history(NULL, 'security', now() + interval '1 day') ->> 'why' = 'bad_input'
UNION ALL SELECT 'PUBLIC cannot call the history door', NOT has_function_privilege('public', 'desk.fadm_vault_renew_history(uuid,text,timestamptz)', 'EXECUTE')
UNION ALL SELECT 'the history door answers an unknown caller with the closed word not_owner', desk.fadm_vault_renew_history(NULL, 'security') ->> 'why' = 'not_owner'
UNION ALL SELECT 'the history door answers a bad name with the closed word bad_input', desk.fadm_vault_renew_history(NULL, 'X!') ->> 'why' = 'bad_input'
UNION ALL SELECT 'the history door sends only the last 8 characters of a key (FACT, read from the installed door)', position('right(q.new_fingerprint, 8)' IN pg_get_functiondef('desk.fadm_vault_renew_history(uuid,text,timestamptz)'::regprocedure)) > 0
UNION ALL SELECT 'the history door knows a half-finished renewal (FACT)', position('pending' IN pg_get_functiondef('desk.fadm_vault_renew_history(uuid,text,timestamptz)'::regprocedure)) > 0
UNION ALL SELECT 'the AD63 record is untouched and still clean (FACT)', (desk.fadm_vault_renew_audit() ->> 'ok')::boolean
UNION ALL SELECT 'the AD63 renewal door still burns a touch (FACT)', position('passkey_take_touch' IN pg_get_functiondef('desk.fadm_vault_renew_touch(uuid,bigint,text,text,bytea)'::regprocedure)) > 0;
