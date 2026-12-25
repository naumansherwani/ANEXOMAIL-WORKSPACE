
-- CHECK_E281.sql: every row must say OK. (K11.1 ATT-40 closed by ATT-44..56: automatic key copy, his 25 Dec 2026 19:45 haan)
select 'Supabase Vault is present (the lock key has its place)' as check_name, case when public.attach_vault_present281() then 'OK' else 'FAIL' end as result
union all select 'HMAC-SHA512 equals RFC 4231 case 2', case when encode(public.attach_vault_hmac512_281(convert_to('Jefe', 'UTF8'), convert_to('what do ya want for nothing?', 'UTF8')), 'hex')
  = '164b7a7bfcf819e2e395fbe73b56e0a387bd64222e831fd610270cd7ea2505549758bf75c05a994a6d034f65f8f0e6fdcaeab1a34d4a6b4b636e070a38bce737' then 'OK' else 'FAIL' end
union all select 'the key commitment equals the shared vector (SQL = Rust = Python)', case when public.attach_vault_commit281(repeat('11', 32), repeat('22', 32), repeat('ab', 16), repeat('d', 128))
  = 'cb25ece2735bb6f8ae42c7fe2d4985c007a3b9e22b730898ccf92a6a495fbc4faebcfb455086df85fbdf23ee9ae020cc30fab1d486874251b902f0e68d97c27d' then 'OK' else 'FAIL' end
union all select 'the proof of possession equals the shared vector', case when left(public.attach_vault_pop281(repeat('5a', 32), '00000000-0000-0000-0000-000000000001'::uuid, 'test', repeat('ef', 32)), 32)
  = '587522983167b644e89b3f2d62eaf79f' then 'OK' else 'FAIL' end
union all select 'the policy row is inside its safe limits', case when (select silent_hours between 2 and 72 and hold_minutes between 15 and 1440 and reads_per_day between 2 and 50 from public.attach_vault_policy281 where id = 1) then 'OK' else 'FAIL' end
union all select 'the ledger verifies (SHA-256 AND SHA-512)', case when (public.attach_vault_verify281() ->> 'ok')::boolean and (public.attach_vault_verify281() ->> 'lines')::int >= 1 then 'OK' else 'FAIL' end
union all select 'no key, secret, nonce or proof in the ledger or the alerts', case when not exists (select 1 from public.attach_vault_ledger281 where detail::text ~* '"(lock|lock_hex|secret|secret_hex|nonce|proof|key_hex)"')
  and not exists (select 1 from public.attach_vault_alert281 where detail::text ~* '"(lock|lock_hex|secret|secret_hex|nonce|proof|key_hex)"') then 'OK' else 'FAIL' end
union all select 'the walls are ENABLE ALWAYS (12 triggers)', case when (select count(*) from pg_trigger where tgname ~ '^attach_vault_[a-z_]*281_(wall|truncate)$' and tgenabled = 'A') = 12 then 'OK' else 'FAIL' end
union all select 'row level security forced on all six tables', case when (select count(*) from pg_class where relname ~ '^attach_vault_[a-z_]*281$' and relkind = 'r' and relnamespace = 'public'::regnamespace and relrowsecurity and relforcerowsecurity) = 6 then 'OK' else 'FAIL' end
union all select 'a RESTRICTIVE deny policy on all six tables', case when (select count(*) from pg_policies where schemaname = 'public' and tablename ~ '^attach_vault_[a-z_]*281$' and permissive = 'RESTRICTIVE') = 6 then 'OK' else 'FAIL' end
union all select 'no client role may read a table or run a door', case when not exists (select 1 from pg_roles where rolname = 'authenticated')
  or (not has_table_privilege('authenticated', 'public.attach_vault_copy281', 'select') and not has_table_privilege('anon', 'public.attach_vault_machine281', 'select')
      and not has_function_privilege('authenticated', 'public.attach_vault_read281(uuid,text,text,text)', 'execute')
      and not has_function_privilege('anon', 'public.attach_vault_enroll281(text,text)', 'execute')) then 'OK' else 'FAIL' end
union all select 'the engine (service_role) runs the doors but never the vault helpers or the tables', case when not exists (select 1 from pg_roles where rolname = 'service_role')
  or (has_function_privilege('service_role', 'public.attach_vault_read281(uuid,text,text,text)', 'execute')
      and not has_function_privilege('service_role', 'public.attach_vault_secret_get281(uuid)', 'execute')
      and not has_table_privilege('service_role', 'public.attach_vault_copy281', 'select')) then 'OK' else 'FAIL' end
union all select 'every door has a pinned search_path', case when not exists (select 1 from pg_proc where pronamespace = 'public'::regnamespace and proname like 'attach_vault_%281'
  and prosecdef and not exists (select 1 from unnest(coalesce(proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else 'FAIL' end
union all select 'the DDL guard is armed (ENABLE ALWAYS)', case when (select count(*) from pg_event_trigger where evtname in ('attach_vault_ddl281', 'attach_vault_ddl281_drop') and evtenabled = 'A') = 2
  or not exists (select 1 from pg_event_trigger where evtname like 'attach_vault_ddl281%') and not (select rolsuper from pg_roles where rolname = current_user) then 'OK' else 'FAIL' end
union all select 'drift census empty', case when not exists (select 1 from public.attach_vault_drift281()) then 'OK' else 'FAIL' end
union all select 'the self-audit agrees', case when (public.attach_vault_audit281() ->> 'drift_empty')::boolean and (public.attach_vault_audit281() -> 'ledger' ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'the E279 switch is confirmed only while a proven copy exists', case when (select key_copy_ok from public.attach_seal_switch279 where id = 1)
  = exists (select 1 from public.attach_vault_copy281 where state = 'current') or not exists (select 1 from public.attach_vault_ledger281 where kind = 'switch.confirm') then 'OK' else 'FAIL' end
union all select 'the install line is on the E281 ledger', case when exists (select 1 from public.attach_vault_ledger281 where kind = 'install') then 'OK' else 'FAIL' end;
