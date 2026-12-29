
-- CHECK_E291: read only, one statement (SQL E291 AW-CRM-SALES)
select 'E291 every table of this file is there (30)' as check, case when (select count(*) from unnest(public.crm_tables291()) t where to_regclass('public.' || t) is not null) = cardinality(public.crm_tables291()) and cardinality(public.crm_tables291()) >= 30 then 'OK' else 'FAIL' end as state
union all select 'E291 row walls are forced on every table', case when not exists (select 1 from public.crm_drift291() where what like '%row wall%' or what like '%deny rule%') then 'OK' else 'FAIL' end
union all select 'E291 the walls against emptying and changing stand always', case when not exists (select 1 from public.crm_drift291() where what like '%the wall%') then 'OK' else 'FAIL' end
union all select 'E291 no browser role and no engine key may touch a table', case when not exists (select 1 from public.crm_drift291() where what like '% has %') then 'OK' else 'FAIL' end
union all select 'E291 no browser role may run a function of this file', case when not exists (select 1 from public.crm_drift291() where what like '%may run it%') then 'OK' else 'FAIL' end
union all select 'E291 the engine may run the doors and nothing else', case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^crm_.*291$' and has_function_privilege('service_role', p.oid, 'EXECUTE') <> (p.proname = any (public.crm_doors291()))) then 'OK' else 'FAIL' end
union all select 'E291 every function has a pinned search_path', case when not exists (select 1 from public.crm_drift291() where what like '%search path%') then 'OK' else 'FAIL' end
union all select 'E291 every door is there', case when not exists (select 1 from public.crm_drift291() where what like '%door is missing%') then 'OK' else 'FAIL' end
union all select 'E291 the two guards are armed', case when (select count(*) from pg_event_trigger where evtname in ('crm_ddl291', 'crm_drop291') and evtenabled = 'A') = 2 then 'OK' else 'FAIL' end
union all select 'E291 every sales record verifies (SHA-256 AND SHA-512)', case when (public.crm_census291() ->> 'broken_records')::int = 0 then 'OK' else 'FAIL' end
union all select 'E291 no signed quote was changed after the signature', case when (public.crm_census291() ->> 'signed_text_changed')::int = 0 then 'OK' else 'FAIL' end
union all select 'E291 a page link is kept only as a hash', case when not exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'crm_portal291' and column_name in ('token', 'secret', 'link')) then 'OK' else 'FAIL' end
union all select 'E291 no mail that was sent still carries its link', case when not exists (select 1 from public.crm_outbox291 where state = 'sent' and link is not null) then 'OK' else 'FAIL' end
union all select 'E291 the features of this file are backend ready in the package table E290', case when (select count(*) from public.package_features290 where stage >= 1 and feat like 'crm.%') >= 40 then 'OK' else 'FAIL' end
union all select 'E291 no waiting mail is stuck for more than two hours', case when (public.crm_census291() ->> 'oldest_waiting_minutes')::int < 120 then 'OK' else 'FAIL' end
union all select 'E291 nothing of the self-check is left behind', case when not exists (select 1 from public.crm_outbox291 where sender like '%291@example.test') then 'OK' else 'FAIL' end
union all select 'E291 the drift census is empty', case when not exists (select 1 from public.crm_drift291()) then 'OK' else 'FAIL' end
union all select 'E291 install line on the E225 ledger', case when exists (select 1 from public.org_system_ledger225 where kind = 'crm.install') then 'OK' else 'FAIL' end
union all select 'E291 info: ' || public.crm_census291()::text, 'INFO'
union all select 'E291 info: finding ' || what, 'INFO' from public.crm_drift291();
