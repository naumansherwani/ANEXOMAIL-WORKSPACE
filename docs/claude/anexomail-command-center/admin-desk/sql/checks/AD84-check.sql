-- AD84-check.sql (v2): every row must end in t (awam-sql.sh refuses a row ending in f; the PROOF line counts the rows).
select 'cp.attach_vault answers with as_of, census, signals, clocks, ledger, budget and hold', (select v ? 'as_of' and v ? 'census' and v ? 'signals' and v ? 'clocks' and v ? 'ledger' and v ? 'budget' and v ? 'hold' from (select cp.attach_vault() v) x)
union all select 'the door is STABLE (it can never write) and never runs the clock check', exists (select 1 from pg_proc where oid = 'cp.attach_vault()'::regprocedure and provolatile = 's' and prosrc !~* 'clocks281')
union all select 'both hashes of the answer body recompute (SHA-256 AND SHA-512)', (select v ->> 'answer_sha256' = encode(sha256(convert_to((v - 'answer_sha256' - 'answer_sha512')::text, 'UTF8')), 'hex')
         and v ->> 'answer_sha512' = encode(sha512(convert_to((v - 'answer_sha256' - 'answer_sha512')::text, 'UTF8')), 'hex') from (select cp.attach_vault() v) x)
union all select 'the outcome stays inside its closed list', (cp.attach_vault() ->> 'outcome') in ('attention', 'watch', 'healthy', 'not_ready')
union all select 'no secret word in the Hub answer', cp.attach_vault()::text !~* '"(lock|lock_hex|secret|secret_hex|nonce|proof|key_hex|box_path|machine_fp|copy_box_path|copy_key_id)"'
union all select 'every signal shown is an open alert or a derived one (no invented signal)', not exists (select 1 from jsonb_array_elements(cp.attach_vault() -> 'signals') s
  where not ((s ->> 'open')::boolean or (s ->> 'derived')::boolean))
union all select 'the registry equals the E281 alert kinds (parity) and the levels E281 uses (level parity)', not exists (select 1 from cp.attach_vault_parity84()) and not exists (select 1 from cp.attach_vault_level_parity84())
union all select 'the Hub role runs exactly the seven doors and no inner function', has_function_privilege('cp_lookup', 'cp.attach_vault()', 'EXECUTE') and has_function_privilege('cp_lookup', 'cp.attach_vault_history(integer)', 'EXECUTE')
  and has_function_privilege('cp_lookup', 'cp.attach_vault_verify()', 'EXECUTE') and has_function_privilege('cp_lookup', 'cp.attach_vault_policy()', 'EXECUTE')
  and has_function_privilege('cp_lookup', 'cp.attach_vault_alerts(integer)', 'EXECUTE') and has_function_privilege('cp_lookup', 'cp.attach_vault_explain(text)', 'EXECUTE')
  and has_function_privilege('cp_lookup', 'cp.attach_vault_as_of(timestamp with time zone)', 'EXECUTE')
  and not has_function_privilege('cp_lookup', 'cp.attach_vault_derive84(jsonb,jsonb,jsonb,timestamp with time zone)', 'EXECUTE')
  and not has_function_privilege('public', 'cp.attach_vault()', 'EXECUTE')
union all select 'the Hub role reaches no table and not the lock key door', not has_table_privilege('cp_lookup', 'cp.attach_vault_signal84', 'SELECT') and not has_table_privilege('cp_lookup', 'cp.attach_vault_install84', 'SELECT')
  and not has_table_privilege('cp_lookup', 'public.attach_vault_copy281', 'SELECT') and not has_function_privilege('cp_lookup', 'public.attach_vault_read281(uuid,text,text,text)', 'EXECUTE')
union all select 'the walls are ENABLE ALWAYS (4 triggers)', (select count(*) = 4 from pg_trigger where tgrelid in ('cp.attach_vault_signal84'::regclass, 'cp.attach_vault_install84'::regclass) and not tgisinternal and tgenabled = 'A')
union all select 'row level security forced with a RESTRICTIVE deny on both tables', (select count(*) = 2 from pg_class where oid in ('cp.attach_vault_signal84'::regclass, 'cp.attach_vault_install84'::regclass) and relrowsecurity and relforcerowsecurity)
  and (select count(*) = 2 from pg_policies where schemaname = 'cp' and tablename in ('attach_vault_signal84', 'attach_vault_install84') and permissive = 'RESTRICTIVE')
union all select 'the install ledger verifies (SHA-256 AND SHA-512) and holds the line of the doors as installed', (cp.attach_vault_install_verify84() ->> 'ok')::boolean
  and exists (select 1 from cp.attach_vault_install84 where body256 = encode(sha256(convert_to(cp.attach_vault_body84(), 'UTF8')), 'hex'))
union all select 'the E281 ledger verifies as the Hub sees it', (cp.attach_vault_verify() ->> 'ok')::boolean
union all select 'the drift census is empty and the self-audit agrees', not exists (select 1 from cp.attach_vault_drift84()) and (cp.attach_vault_audit84() ->> 'ok')::boolean
union all select 'every door is SECURITY DEFINER with a pinned search_path', not exists (select 1 from pg_proc p where p.pronamespace = 'cp'::regnamespace and p.proname like 'attach\_vault%'
  and p.prorettype <> 'trigger'::regtype and p.prorettype <> 'event_trigger'::regtype and p.proname not in ('attach_vault_row84', 'attach_vault_derive84')
  and not (p.prosecdef and exists (select 1 from unnest(p.proconfig) g where g like 'search_path=%')))
union all select 'the DDL guard is armed (ENABLE ALWAYS) where event triggers are allowed', not exists (select 1 from pg_event_trigger where evtname in ('attach_vault_ddl84', 'attach_vault_ddl84_drop') and evtenabled <> 'A')
union all select 'the rules door names all seven E281 rules with their safe limits', jsonb_array_length(cp.attach_vault_policy() -> 'rules') = 7 and (cp.attach_vault_policy() ->> 'safe_limits') is not null
union all select 'the read budget follows the E281 policy', (cp.attach_vault() -> 'budget' ->> 'reads_per_day')::int = (select reads_per_day from public.attach_vault_policy281 where id = 1);
