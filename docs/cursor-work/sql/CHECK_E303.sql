
-- CHECK_E303: read only, one statement (Create your workspace asks for his own domain and how many people, AW-ONBOARD)
select 'E303 drift is empty' as check, case when not exists (select 1 from public.onboard_drift303()) then 'OK' else 'FAIL: ' || (select string_agg(d, '; ') from public.onboard_drift303() d) end as result
union all select 'E303 the record of the answers verifies (SHA-256 and SHA-512)', case when public.onboard_verify303() = 'ok' then 'OK' else 'FAIL' end
union all select 'E303 every package has its step in the question', case when jsonb_array_length(public.onboard_bands303()) = (select count(*) from public.package_ladder290) then 'OK' else 'FAIL' end
union all select 'E303 a domain is read the way people write it', case when public.onboard_domain303('https://www.Acme.co.uk/x') = 'acme.co.uk' and public.onboard_domain303('acme') is null then 'OK' else 'FAIL' end
union all select 'E303 a public mail company is not his own domain', case when public.onboard_not_his303('gmail.com') is not null and public.onboard_not_his303('acme.com') is null then 'OK' else 'FAIL' end
union all select 'E303 no browser holds a door', case when not has_function_privilege('authenticated', 'public.onboard_next303(uuid)', 'EXECUTE') and not has_function_privilege('anon', 'public.onboard_keep303(text,jsonb)', 'EXECUTE') then 'OK' else 'FAIL' end
union all select 'E303 the engine holds its doors and writes no table', case when has_function_privilege('service_role', 'public.onboard_keep303(text,jsonb)', 'EXECUTE') and not has_table_privilege('service_role', 'public.onboard_wishes303', 'INSERT,UPDATE,DELETE') then 'OK' else 'FAIL' end
union all select 'E303 a customer who paid can open his company (the engine may ask every rule on it)', case when not exists (select 1 from public.onboard_needs303() n where not has_function_privilege('service_role', n, 'EXECUTE')) and exists (select 1 from public.onboard_needs303()) then 'OK' else 'FAIL' end
union all select 'E303 the record carries no domain', case when not exists (select 1 from public.onboard_events303 where position('.' in detail::text) > 0) then 'OK' else 'FAIL' end
union all select 'E295 stands as it was', case when not exists (select 1 from public.signup_drift295()) then 'OK' else 'FAIL' end
union all select 'E303 the install line stands in the system record', case when exists (select 1 from public.org_system_ledger225 where kind = 'onboard.install') then 'OK' else 'FAIL' end
union all select 'INFO E303 answers so far: ' || coalesce((select string_agg(way || ' ' || coalesce(people::text, '-') || ' visits=' || visits || ' joined=' || joined, ', ') from public.onboard_numbers303()), 'none'), 'INFO';
