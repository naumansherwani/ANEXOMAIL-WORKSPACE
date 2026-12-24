
-- CHECK_E274: every row must say OK (DANE parked for every package by his 24 Dec 2026 09:30 word, SQL E274). Read only.
select 'every package carries DANE none' as check_name, case when not exists (select 1 from public.mail_trust_packages273 where dane <> 'none') then 'OK' else 'FAIL' end as result
union all select 'all six packages are in the matrix', case when (select count(*) from public.mail_trust_packages273) = 6 then 'OK' else 'FAIL' end
union all select 'the DANE gate says no for every plan', case when not exists (select 1 from unnest(array['basic','pro','business','business_pro','business_premium','business_max']) p where public.mail_trust_dane_plan_ok273(p)) then 'OK' else 'FAIL' end
union all select 'MTA-STS stays for every package', case when not exists (select 1 from public.mail_trust_packages273 where not mta_sts) then 'OK' else 'FAIL' end
union all select 'mail lock button stays Premium and Max only', case when public.mail_trust_pqc_lock_ok273('business_max') and public.mail_trust_pqc_lock_ok273('business_premium') and not public.mail_trust_pqc_lock_ok273('business_pro') then 'OK' else 'FAIL' end
union all select 'the parking constraint exists and is validated', case when exists (select 1 from pg_constraint where conname = 'mail_trust_packages274_dane_parked' and convalidated) then 'OK' else 'FAIL' end
union all select 'the parking wall is ENABLE ALWAYS', case when exists (select 1 from pg_trigger where tgname = 'mail_trust_packages274_dane_wall' and tgenabled = 'A') then 'OK' else 'FAIL' end
union all select 'the DANE drift census is empty', case when not exists (select 1 from public.mail_trust_dane_drift274()) then 'OK' else 'FAIL' end
union all select 'the E273 drift census is still empty', case when not exists (select 1 from public.mail_trust_drift273()) then 'OK' else 'FAIL' end
union all select 'the property proof passes with DANE parked', case when (public.mail_trust_property273() ->> 'bad')::int = 0 then 'OK' else 'FAIL' end
union all select 'the self-audit is all true', case when (public.mail_trust_dane_audit274() ->> 'all_ok')::boolean then 'OK' else 'FAIL' end
union all select 'no client role may run an E274 function', case when not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '274$' and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))) then 'OK' else 'FAIL' end
union all select 'the install line is on the E225 ledger', case when exists (select 1 from public.org_system_ledger225 where kind = 'dane.parked274') then 'OK' else 'FAIL' end;
