
-- CHECK_E240 (read only): account class isolation. Every row must say OK.
select 'E240 the pure rule allows exactly four class pairs (each class with itself; the founder owns any number of companies, his 14 Dec 04:54 word) and no mixed pair' as check_name,
  case when (select count(*) from unnest(array['real','test','family','founder']) a, unnest(array['real','test','family','founder']) b where public.class_pair_ok240(a, b)) = 4
        and public.class_pair_ok240('founder','founder') and not public.class_pair_ok240('founder','real') then 'OK' else '**FAIL**' end as result
union all select 'E240 the member wall on org_members exists and is ENABLE ALWAYS',
  case when exists (select 1 from pg_trigger where tgname = 'class_member_guard240' and tgrelid = 'public.org_members'::regclass and tgenabled = 'A') then 'OK' else '**FAIL**' end
union all select 'E240 the owner wall on organisations exists and is ENABLE ALWAYS',
  case when exists (select 1 from pg_trigger where tgname = 'class_owner_guard240' and tgrelid = 'public.organisations'::regclass and tgenabled = 'A') then 'OK' else '**FAIL**' end
union all select 'E240 the invitation wall on org_invitations exists and is ENABLE ALWAYS',
  case when exists (select 1 from pg_trigger where tgname = 'class_invite_guard240' and tgrelid = 'public.org_invitations'::regclass and tgenabled = 'A') then 'OK' else '**FAIL**' end
union all select 'E240 MIX CENSUS on the LIVE data is EMPTY (no real person in a test, family or founder company, no other class in a customer company, no pending cross-class invitation)',
  case when (select count(*) from public.class_isolation_drift240()) = 0 then 'OK' else '**FAIL** ' || (select count(*) from public.class_isolation_drift240())::text || ' mixed rows' end
union all select 'E240 the DDL guard (event triggers class_isolation_guard240 and _drop) exists and is armed',
  case when (select count(*) from pg_event_trigger where evtname in ('class_isolation_guard240','class_isolation_guard240_drop') and evtenabled <> 'D') = 2 then 'OK'
       when (select count(*) from pg_event_trigger where evtname like 'class_isolation_guard240%') = 0 then 'n/a (needs the database owner)' else '**FAIL**' end
union all select 'E240 no client role can run a census or guard function (anon and authenticated have no execute)',
  case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'class\_%240%'
         and (has_function_privilege('anon', p.oid, 'execute') or (exists (select 1 from pg_roles where rolname = 'authenticated') and has_function_privilege('authenticated', p.oid, 'execute')))) then 'OK' else '**FAIL**' end
union all select 'E240 every E240 function has its search_path pinned',
  case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'class\_%240%'
         and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else '**FAIL**' end
union all select 'E240 the install line is on the E225 ledger with SHA-256 AND SHA-512',
  case when exists (select 1 from public.org_system_ledger225 where kind = 'sql.install' and subject = 'E240' and payload ? 'sha256' and payload ? 'sha512') then 'OK' else '**FAIL**' end
union all select 'E240 CLASS CHANGE WALL: the test, family and founder registries carry the guard and the ledger trigger, all ENABLE ALWAYS (an address that shares a company cannot change class)',
  case when (select count(*) from pg_trigger where tgname in ('class_change_guard240','class_change_ledger240') and tgenabled = 'A')
          = 2 * (select count(*) from (values ('test_accounts'),('family_accounts'),('founder_accounts')) v(tb) where to_regclass('public.' || v.tb) is not null)
        and exists (select 1 from pg_trigger where tgname = 'class_change_guard240' and tgrelid = 'public.test_accounts'::regclass) then 'OK' else '**FAIL**' end
union all select 'E240 the class wall on org_members fires BEFORE the seat guard (trigger names sort that way), so a mixed person is refused as a class matter',
  case when not exists (select 1 from pg_trigger b where b.tgrelid = 'public.org_members'::regclass and b.tgname like 'org_members_package_seat_guard%' and b.tgname < 'class_member_guard240') then 'OK' else '**FAIL**' end
union all select 'E240 no class.change ledger line holds an address (only its SHA-256)',
  case when not exists (select 1 from public.org_system_ledger225 where kind = 'class.change' and (subject like '%@%' or payload::text like '%@%')) then 'OK' else '**FAIL**' end
union all select 'E240 INFO: sweep of every table with a company and a person: tables answered / rows whose person does not fit the company (reported)',
  'info ' || (select count(*)::text || ' tables / ' || coalesce(sum(mixed_rows), 0)::text || ' rows' from public.class_isolation_sweep240())
union all select 'E240 INFO: companies owned by a founder address (allowed, no limit on him)',
  'info ' || (select count(*) from public.class_founder_rows240())::text;
