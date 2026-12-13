
-- CHECK_E238: strict seat compliance for every package (read only). Every row must say OK.
select 'E238 the held seats table exists, FORCE ROW LEVEL SECURITY is on and no client role has a right on it' as check_name,
       case when exists (select 1 from pg_class c where c.oid = to_regclass('public.package_seat_holds238') and c.relrowsecurity and c.relforcerowsecurity)
             and not exists (select 1 from information_schema.role_table_grants g where g.table_schema = 'public' and g.table_name = 'package_seat_holds238' and g.grantee in ('anon', 'authenticated', 'PUBLIC'))
            then 'OK' else 'FAIL' end as result
union all select 'E238 the held seats are append-only: seal, wall and truncate triggers are ENABLE ALWAYS',
       case when (select count(*) from pg_trigger t where t.tgrelid = to_regclass('public.package_seat_holds238') and not t.tgisinternal and t.tgenabled = 'A'
                   and t.tgname in ('package_seat_holds238_seal', 'package_seat_holds238_wall', 'package_seat_holds238_truncate')) = 3 then 'OK' else 'FAIL' end
union all select 'E238 org_members: the strict guard, the hold and the return triggers are ENABLE ALWAYS, and the looser E201 guard trigger is gone',
       case when (select count(*) from pg_trigger t where t.tgrelid = 'public.org_members'::regclass and t.tgenabled = 'A'
                   and t.tgname in ('org_members_package_seat_guard238', 'org_members_package_seat_hold238', 'org_members_package_seat_return238')) = 3
             and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.org_members'::regclass and t.tgname = 'org_members_package_seat_guard') then 'OK' else 'FAIL' end
union all select 'E238 org_invitations: an open invitation is counted and refused when the company is full (n/a when the table is missing)',
       case when to_regclass('public.org_invitations') is null then 'n/a'
            when exists (select 1 from pg_trigger t where t.tgrelid = to_regclass('public.org_invitations') and t.tgname = 'org_invitations_package_seat_guard238' and t.tgenabled = 'A') then 'OK' else 'FAIL' end
union all select 'E238 an account with NO package has no cap (never a silent Basic 5) and the guard admits only the account holder himself',
       case when (select c.plan is null and c.cap is null and c.source = 'no_package' from public.package_seat_cap238('00000000-0000-0000-0000-000000000000'::uuid) c)
             and pg_get_functiondef('public.package_seat_guard238()'::regprocedure) like '%package_seat_holder238%'
             and pg_get_functiondef('public.package_seat_guard238()'::regprocedure) like '%no active package on this account yet%' then 'OK' else 'FAIL' end
union all select 'E238 the count belongs to the BUYER: one package and one count across every company he owns, one lock per buyer, the largest valid package of entitlement_state, the sold plan and the subscription',
       case when pg_get_functiondef('public.package_seat_used238(uuid,uuid,uuid,text,uuid)'::regprocedure) like '%package_seat_orgs238%'
             and pg_get_functiondef('public.package_seat_guard238()'::regprocedure) like '%package_seat_lock238%'
             and pg_get_functiondef('public.package_seat_plan238(uuid)'::regprocedure) like '%entitlement_state%'
             and pg_get_functiondef('public.package_seat_plan238(uuid)'::regprocedure) like '%trial_accounts%'
             and pg_get_functiondef('public.package_seat_plan238(uuid)'::regprocedure) like '%package_of_org201%' then 'OK' else 'FAIL' end
union all select 'E238 every package of his table admits exactly up to its cap (property over package_seat_cap)',
       case when not exists (select 1 from public.package_seat_cap s where not (public.package_seat_admit238(s.seat_cap - 1, s.seat_cap) and not public.package_seat_admit238(s.seat_cap, s.seat_cap)))
            then 'OK' else 'FAIL' end
union all select 'E238 the 48 business hour clock: Friday 17:00 UTC is due Tuesday 17:00 UTC',
       case when public.package_seat_due238('2026-12-11 17:00:00+00'::timestamptz) = '2026-12-15 17:00:00+00'::timestamptz then 'OK' else 'FAIL' end
union all select 'E238 the release door is for the service role only and refuses as data (bad ticket)',
       case when not has_function_privilege('authenticated', 'public.package_seat_release238(bigint,text,text,text,boolean)', 'execute')
             and has_function_privilege('service_role', 'public.package_seat_release238(bigint,text,text,text,boolean)', 'execute')
             and public.package_seat_release238(1, 'x', 'support.desk', 'a reason of enough length') ->> 'refused' = 'bad_ticket' then 'OK' else 'FAIL' end
union all select 'E238 the Hub census and the find are for the service role only and the census carries no email, name or person id',
       case when not has_function_privilege('authenticated', 'public.package_seat_census238()', 'execute')
             and not has_function_privilege('authenticated', 'public.package_seat_hold_find238(uuid,text)', 'execute')
             and not exists (select 1 from information_schema.routines r join information_schema.parameters a on a.specific_name = r.specific_name
                              where r.routine_schema = 'public' and r.routine_name = 'package_seat_census238' and a.parameter_mode = 'OUT' and a.parameter_name ~ 'email|name|user') then 'OK' else 'FAIL' end
union all select 'E238 the held seats chain (SHA-256 AND SHA-512) verifies',
       case when (public.package_seat_hold_verify238() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E238 the DDL guard exists and is armed (event triggers package_seat_guard238 and _drop)',
       case when (select count(*) from pg_event_trigger e where e.evtname in ('package_seat_guard238', 'package_seat_guard238_drop') and e.evtenabled <> 'D') = 2 then 'OK' else 'FAIL' end
union all select 'E238 the E225 governance chain carries the install line',
       case when exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E238') then 'OK' else 'FAIL' end
union all select 'E238 every E238 function has its search_path pinned (the E65 rule)',
       case when not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname like 'package_seat_%238%'
                              and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) x where x like 'search_path=%')) then 'OK' else 'FAIL' end
union all select 'E238 (info) companies already over their package cap before E238, reported and never changed: ' || (select count(*) from public.package_seat_drift238())::text,
       'OK'
union all select 'E238 (info) accounts with people waiting and no package found, reported and never changed: ' || (select count(*) from public.package_seat_no_package238())::text,
       'OK';
