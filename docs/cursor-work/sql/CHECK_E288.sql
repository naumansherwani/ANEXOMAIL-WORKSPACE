
-- CHECK_E288: read only, one statement
select 'E288 the closed list has 6 founder doors, 5 read and 1 write' as check, case when (select count(*) from public.founder_deck_doors288) = 6 and (select count(*) from public.founder_deck_doors288 where method = 'GET') = 5 then 'OK' else 'FAIL' end as result
union all select 'E288 the write door asks for a fresh passkey grant', case when (select count(*) from public.founder_deck_doors288 d join public.founder_action_tiers t on t.action = d.action and t.tier >= 2) = 1 then 'OK' else 'FAIL' end
union all select 'E288 the record verifies (SHA-256 AND SHA-512)', case when (public.founder_deck_verify288() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E288 the walls stand always', case when (select count(*) from pg_trigger where tgname in ('deck_wall288','deck_empty288') and tgenabled = 'A') = 4 then 'OK' else 'FAIL' end
union all select 'E288 row level security is forced', case when (select count(*) from pg_class where relname in ('founder_deck_doors288','founder_deck_ledger288') and relforcerowsecurity) = 2 then 'OK' else 'FAIL' end
union all select 'E288 client roles are denied by a restrictive policy', case when (select count(*) from pg_policy where polname = 'deck_deny288' and not polpermissive) = 2 then 'OK' else 'FAIL' end
union all select 'E288 no client role may run a door', case when not exists (select 1 from public.founder_deck_drift288() where what like 'client_right%') then 'OK' else 'FAIL' end
union all select 'E288 every door has a pinned search_path', case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^founder_deck_.*288$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else 'FAIL' end
union all select 'E288 the DDL guard is armed', case when (select count(*) from pg_event_trigger where evtname in ('founder_deck_ddl288','founder_deck_drop288') and evtenabled = 'A') = 2 then 'OK' else 'FAIL' end
union all select 'E288 the drift census is empty', case when not exists (select 1 from public.founder_deck_drift288()) then 'OK' else 'FAIL' end
union all select 'E288 no customer matter is a founder door', case when not exists (select 1 from public.founder_deck_doors288 where door ~ '^(org|crm|mailboxes|storage|support|glitch|perf|admin|movein)') then 'OK' else 'FAIL' end
union all select 'E288 self-audit', case when (public.founder_deck_audit288() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E288 info: ' || d.door || ' connected', coalesce((select public.founder_deck_read288(f.user_id, d.door) ->> 'missing' from public.founder_accounts f limit 1), 'yes') from public.founder_deck_doors288 d where d.method = 'GET';
