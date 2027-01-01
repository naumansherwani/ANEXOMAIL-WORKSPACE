
-- CHECK_E297: read only, one statement (one person one account, the stamp of "I agree", AW-ONE-ACCOUNT)
select 'E297 no wall, right or door is open (drift is empty)' as check, case when not exists (select 1 from public.one_drift297()) then 'OK' else 'FAIL' end as result
union all select 'E296 stands as it was (drift is empty)', case when not exists (select 1 from public.closed_drift296()) then 'OK' else 'FAIL' end
union all select 'E297 the guard is awake', case when (select count(*) from pg_event_trigger where evtname in ('one_ddl297', 'one_drop297') and evtenabled = 'A') = 2 then 'OK' else 'FAIL' end
union all select 'E297 the rule is on and a recovery address needs its code', case when (select enforce and proof from public.one_policy297 where id = 1) then 'OK' else 'FAIL' end
union all select 'E297 terms and privacy stand on record', case when public.agree_now297() ? 'terms' and public.agree_now297() ? 'privacy' then 'OK' else 'FAIL' end
union all select 'E297 texts and stamps verify in SHA-256 and SHA-512', case when (public.agree_verify297() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E297 one recovery address belongs to one account, whatever door writes it', case when exists (select 1 from pg_trigger where tgrelid = 'public.account_recovery'::regclass and tgname = 'aa_one297' and tgenabled = 'A') then 'OK' else 'FAIL' end
union all select 'E297 no browser role may run a door', case when not exists (select 1 from pg_proc p, pg_roles r where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(one|agree)_[a-z_]*297$' and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'EXECUTE')) then 'OK' else 'FAIL' end
union all select 'E297 the engine can not switch the rule off or write a text', case when not has_function_privilege('service_role', 'public.one_set297(boolean, boolean, boolean)', 'EXECUTE') and not has_function_privilege('service_role', 'public.agree_publish297(text, text, text, boolean)', 'EXECUTE') then 'OK' else 'FAIL' end
union all select 'E297 every account made since the rule has its stamp', case when (public.one_census297() ->> 'accounts_since_without_a_stamp')::int = 0 then 'OK' else 'LOOK' end
union all select 'E297 the install line stands in the system record', case when exists (select 1 from public.org_system_ledger225 where kind = 'oneaccount.install') then 'OK' else 'FAIL' end
union all select 'INFO E297 census: ' || public.one_census297()::text, 'INFO';
