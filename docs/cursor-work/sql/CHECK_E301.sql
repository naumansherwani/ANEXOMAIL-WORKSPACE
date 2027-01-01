
-- CHECK_E301: read only, one statement (a test account signs in the way every customer does, AW-SIGNIN-ONE-BUTTON)
select 'E301 drift is empty' as check, case when not exists (select 1 from public.test_way_drift301()) then 'OK' else 'FAIL' end as result
union all select 'E301 the switch is on', case when (select as_customer from public.test_way301 where id = 1) then 'OK' else 'FAIL' end
union all select 'E301 no test account stands outside the passkey rule', case when not exists (select 1 from public.test_way_look301() where way = 'exempt') then 'OK' else 'FAIL' end
union all select 'E76 the register still keeps the test accounts apart', case when not exists (select 1 from public.test_accounts t where not public.is_registered_test_account(t.email)) then 'OK' else 'FAIL' end
union all select 'E301 a founder address is still outside the awam rule', case when not exists (select 1 from public.founder_accounts f where public.account_class269(null, f.email) <> 'founder') then 'OK' else 'FAIL' end
union all select 'E301 the engine can not turn the switch', case when not has_function_privilege('service_role', 'public.test_way_set301(boolean)', 'EXECUTE') then 'OK' else 'FAIL' end
union all select 'E301 no browser reads the switch', case when not has_table_privilege('authenticated', 'public.test_way301', 'SELECT') and not has_table_privilege('anon', 'public.test_way301', 'SELECT') then 'OK' else 'FAIL' end
union all select 'E301 the install line stands in the system record', case when exists (select 1 from public.org_system_ledger225 where kind = 'testway.install') then 'OK' else 'FAIL' end
union all select 'INFO E301 test accounts: ' || coalesce((select string_agg(split_part(email, '@', 1) || ' passkeys=' || keys || ' ' || way, ', ') from public.test_way_look301()), 'none'), 'INFO';
