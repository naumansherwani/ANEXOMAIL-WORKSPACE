
-- CHECK_E302: read only, one statement (the iron doors, AW-IRON-DOORS)
select 'E302 nothing is soft' as check, case when not exists (select 1 from public.iron_look302()) then 'OK' else 'FAIL' end as result
union all select 'E302 a browser does not enter the schema', case when not has_schema_privilege('anon', 'public', 'usage') and not has_schema_privilege('authenticated', 'public', 'usage') then 'OK' else 'FAIL' end
union all select 'E302 no login but the owner makes temporary tables', case when not has_database_privilege('service_role', current_database(), 'temporary') and not has_database_privilege('authenticated', current_database(), 'temporary') then 'OK' else 'FAIL' end
union all select 'E302 the engine empties no table', case when not exists (select 1 from pg_class where relnamespace = 'public'::regnamespace and relkind in ('r', 'p') and has_table_privilege('service_role', oid, 'truncate')) then 'OK' else 'FAIL' end
union all select 'E302 the engine still enters and has its doors', case when has_schema_privilege('service_role', 'public', 'usage') and (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef and has_function_privilege('service_role', p.oid, 'execute')) > 300 then 'OK' else 'FAIL' end
union all select 'E302 the record of seals verifies in SHA-256 and SHA-512', case when public.iron_verify302() then 'OK' else 'FAIL' end
union all select 'E302 the engine may ask the watch and not seal', case when has_function_privilege('service_role', 'public.iron_watch302()', 'execute') and not has_function_privilege('service_role', 'public.iron_seal302(text)', 'execute') then 'OK' else 'FAIL' end
union all select 'E300 the browser wall stands', case when not exists (select 1 from public.browser_drift300()) then 'OK' else 'FAIL' end
union all select 'E302 the install line stands in the system record', case when exists (select 1 from public.org_system_ledger225 where kind = 'irondoors.install') then 'OK' else 'FAIL' end
union all select 'SOFT: ' || w, 'FAIL' from (select w from public.iron_look302() w limit 20) z
union all select 'INFO E302 doors sealed: ' || (select count(*) from public.iron_prints302) || ', seals: ' || (select count(*) from public.iron_seals302) || ', logins known: ' || (select count(*) from public.iron_logins302), 'INFO'
union all select 'INFO E302 helper schemas of the platform a browser may still enter (they belong to the platform): ' || coalesce(string_agg(n.nspname, ', '), 'none'), 'INFO' from pg_namespace n where n.nspname in ('net', 'cron', 'graphql', 'graphql_public', 'pgsodium', 'pgmq', 'supabase_functions', 'vault', 'cp') and has_schema_privilege('authenticated', n.oid, 'usage');
