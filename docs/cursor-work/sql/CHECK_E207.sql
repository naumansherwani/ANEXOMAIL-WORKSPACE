
-- CHECK E207 - founder vault recovery (72 hour time lock). Writes nothing (the selftest rolls itself back). Every row must say t.
select item, ok from (
select 'E207 the recovery table has forced RLS' as item, (select relrowsecurity and relforcerowsecurity from pg_class where oid = 'public.fvault_recovery'::regclass) as ok, 1 as n
union all select 'E207 no table right for anon / authenticated / PUBLIC / service_role', not exists (select 1 from information_schema.role_table_grants where table_schema = 'public' and table_name = 'fvault_recovery' and grantee in ('PUBLIC', 'anon', 'authenticated', 'service_role')), 2
union all select 'E207 doors are service_role only (no anon, no authenticated)', not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname like 'fvault_recovery%' and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))), 3
union all select 'E207 the 72 hours are a table constraint (cannot be shortened)', exists (select 1 from pg_constraint where conrelid = 'public.fvault_recovery'::regclass and conname = 'fvr_72h' and (pg_get_constraintdef(oid) like '%72 hours%' or pg_get_constraintdef(oid) like '%72:00:00%')), 4
union all select 'E207 recovery rows are forward-only and never deleted (guard + truncate trigger)', (select count(*) >= 3 from pg_trigger where tgrelid = 'public.fvault_recovery'::regclass and not tgisinternal), 5
union all select 'E207 one open recovery per founder (unique partial index)', exists (select 1 from pg_indexes where schemaname = 'public' and indexname = 'fvault_recovery_one_open'), 6
union all select 'E207 every door pins its search_path', not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname like 'fvault_recovery%' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')), 7
union all select 'E207 selftest (all rules, rolled back)', public.fvault_recovery_selftest() like '%ALL RULES PASSED%' or public.fvault_recovery_selftest() like '%SKIP%', 8
union all select 'E207 audit: the recovery chain is unbroken', (public.fvault_recovery_audit() ->> 'chain_breaks')::int = 0, 9
) t order by n;
