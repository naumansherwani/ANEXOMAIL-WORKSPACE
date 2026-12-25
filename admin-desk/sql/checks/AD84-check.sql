-- AD84-check.sql: every row must end in t (awam-sql.sh refuses a row ending in f).
select 'cp.attach_vault exists and answers with as_of and census', (cp.attach_vault() ? 'as_of') and (cp.attach_vault() -> 'census') is not null
union all select 'only cp_lookup runs the door', has_function_privilege('cp_lookup', 'cp.attach_vault()', 'EXECUTE') and not has_function_privilege('public', 'cp.attach_vault()', 'EXECUTE')
union all select 'the Hub role reaches no E281 table and not the lock key door', not has_table_privilege('cp_lookup', 'public.attach_vault_copy281', 'SELECT')
  and not has_function_privilege('cp_lookup', 'public.attach_vault_read281(uuid,text,text,text)', 'EXECUTE')
union all select 'no secret word in the Hub answer', cp.attach_vault()::text !~* '"(lock|lock_hex|secret|secret_hex|nonce|proof|key_hex|box_path|machine_fp)"'
union all select 'the outcome stays inside its closed list', (cp.attach_vault() ->> 'outcome') in ('attention', 'healthy', 'not_ready')
union all select 'the E281 ledger verifies as the Hub sees it', ((cp.attach_vault() -> 'census') ->> 'ledger_ok')::boolean
union all select 'the door is SECURITY DEFINER with a pinned search_path', exists (select 1 from pg_proc where oid = 'cp.attach_vault()'::regprocedure and prosecdef
  and exists (select 1 from unnest(proconfig) c where c like 'search_path=%'))
union all select 'every signal shown is an open alert (no invented signal)', not exists (select 1 from jsonb_array_elements(cp.attach_vault() -> 'signals') s
  where not ((cp.attach_vault() -> 'census' -> 'open_kinds') ? (s ->> 'key')));
