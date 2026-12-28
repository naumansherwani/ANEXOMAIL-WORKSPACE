
-- CHECK_E289: read only, one statement
select 'E289 the register holds the 22 platform tables' as check, case when (select count(*) from public.platform_tables289) = 22 then 'OK' else 'FAIL' end as result
union all select 'E289 parity: the closed lists equal the engine (6 kinds, 4 triggers, 10 checks, 4 results)', case when not exists (select 1 from public.platform_drift289() where what like 'parity:%') then 'OK' else 'FAIL' end
union all select 'E289 no browser role may write a platform table', case when not exists (select 1 from public.platform_drift289() where what like 'client_write:%') then 'OK' else 'FAIL' end
union all select 'E289 the service key only reads the register and only adds proof lines', case when not exists (select 1 from public.platform_drift289() where what like 'service_write:%') then 'OK' else 'FAIL' end
union all select 'E289 a stranger reads no platform table', case when not exists (select 1 from public.platform_drift289() where what like 'stranger_read:%' or what like 'client_read:%') then 'OK' else 'FAIL' end
union all select 'E289 no stranger or customer may run the old fault or speed functions', case when not exists (select 1 from public.platform_drift289() where what like 'client_can_run:%') then 'OK' else 'FAIL' end
union all select 'E289 row level security is forced and the restrictive policies stand', case when not exists (select 1 from public.platform_drift289() where what like 'rls_%' or what like 'restrictive_%') then 'OK' else 'FAIL' end
union all select 'E289 the append-only walls stand always', case when not exists (select 1 from public.platform_drift289() where what like '%wall_off%') then 'OK' else 'FAIL' end
union all select 'E289 every proof chain verifies (SHA-256 AND SHA-512)', case when (public.platform_audit289() -> 'chain') = '"verifies"'::jsonb then 'OK' else 'FAIL' end
union all select 'E289 the install record verifies', case when (public.platform_installs_verify289() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E289 every door has a pinned search_path', case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(admin_|glitch_|platform_).*289$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else 'FAIL' end
union all select 'E289 the DDL guard is armed', case when (select count(*) from pg_event_trigger where evtname in ('platform_ddl289','platform_drop289') and evtenabled = 'A') = 2 then 'OK' else 'FAIL' end
union all select 'E289 the drift census is empty', case when not exists (select 1 from public.platform_drift289()) then 'OK' else 'FAIL' end
union all select 'E289 self-audit', case when (public.platform_audit289() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E289 an erased account takes its proof chain with it', case when exists (select 1 from pg_constraint where conname = 'admin_proof_chain_owner289' and confdeltype = 'c') then 'OK' else 'FAIL' end
union all select 'E289 install line on the E225 ledger', case when to_regclass('public.org_system_ledger225') is null or exists (select 1 from public.org_system_ledger225 where kind = 'platform.install') then 'OK' else 'FAIL' end
union all select 'E289 info: what the old rights allowed before the first run: ' || coalesce((select array_to_string(before_list, ', ') from public.platform_installs289 order by seq limit 1), 'none'), 'INFO'
union all select 'E289 info: finding ' || what, 'INFO' from public.platform_drift289();
