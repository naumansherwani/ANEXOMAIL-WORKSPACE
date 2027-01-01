
-- CHECK_E300: read only, one statement (the browser wall, AW-BROWSER-WALL)
select 'E300 no browser holds any function, table or number of the database' as check, case when not exists (select 1 from public.browser_open300() where not need) then 'OK' else 'FAIL' end as result
union all select 'E300 drift is empty', case when not exists (select 1 from public.browser_drift300()) then 'OK' else 'FAIL' end
union all select 'E300 the guard is awake', case when (select count(*) from pg_event_trigger where evtname in ('zz_browser_ddl300', 'zz_browser_drop300') and evtenabled = 'A') = 2 then 'OK' else 'FAIL' end
union all select 'E300 billing, purge, reset and domains belong to the engine alone', case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('billing_apply_entitlement', 'activate_paid_account', 'account_purge', 'consume_password_reset_token', 'org_domain_add') and (has_function_privilege('anon', p.oid, 'EXECUTE') or has_function_privilege('authenticated', p.oid, 'EXECUTE') or not has_function_privilege('service_role', p.oid, 'EXECUTE'))) then 'OK' else 'FAIL' end
union all select 'E300 the engine still has its doors', case when (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef and has_function_privilege('service_role', p.oid, 'EXECUTE')) > 300 then 'OK' else 'FAIL' end
union all select 'E300 new things are not given to a browser by themselves', case when not exists (select 1 from public.browser_drift300() where what like 'new %') then 'OK' else 'FAIL' end
union all select 'E300 nothing had to be left open', case when not exists (select 1 from public.browser_events300 where kind = 'left') then 'OK' else 'FAIL' end
union all select 'E300 the record verifies in SHA-256 and SHA-512', case when (public.browser_verify300() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E300 the install line stands in the system record', case when exists (select 1 from public.org_system_ledger225 where kind = 'browserwall.install') then 'OK' else 'FAIL' end
union all select 'E297 the privacy page of today is on record (version 2027-01-01.4 or newer)', case when (public.agree_now297() #>> '{privacy,version}') >= '2027-01-01.4' and (public.agree_verify297() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'INFO E300 found open on this database at the first install: ' || (select e.n from public.browser_events300 e order by seq limit 1) || '; of the heaviest doors: '
  || coalesce((select string_agg(distinct split_part(o, '(', 1), ', ') from public.browser_events300 e, jsonb_array_elements_text(e.objects) o where e.seq = 1 and o ~ '^(billing_apply_entitlement|activate_paid_account|account_purge|account_deletion_request|consume_password_reset_token|org_domain_add|org_ledger_append|storage_purge|account_integrity_release)\('), 'none'), 'INFO'
union all select 'INFO E300 census: ' || public.browser_census300()::text, 'INFO';
