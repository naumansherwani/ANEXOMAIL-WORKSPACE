
-- CHECK_E267: the top of the Business Max dashboard (company name, "Your day"). Every row must say OK.
select 'E267 the company''s own name stands, long or short, and ANEXOMAIL never stands in for it' as check, case when public.maxday_title267('Acme Corp', 'acme.com') ->> 'title' = 'Acme Corp'
  and public.maxday_title267('ANEXOMAIL Workspace', 'zenith.io') ->> 'title' = 'zenith' and public.maxday_title267(null, null) ->> 'title' = 'Your company' then 'OK' else 'FAIL' end as result
union all select 'E267 invisible and direction-changing characters never reach the screen', case when public.maxday_name_clean267(U&'A\202E\200Bb') = 'Ab' then 'OK' else 'FAIL' end
union all select 'E267 a day of 23 and of 25 hours is whole', case when (select day_to - day_from from public.maxday_window267('Europe/London', '2026-03-29 12:00+00')) = interval '23 hours'
  and (select day_to - day_from from public.maxday_window267('Europe/London', '2026-10-25 12:00+00')) = interval '25 hours' then 'OK' else 'FAIL' end
union all select 'E267 a stranger, an empty question and a wrong zone are refused', case when public.maxday_state267(gen_random_uuid(), gen_random_uuid(), 'UTC') ->> 'reason' = 'not_allowed'
  and public.maxday_state267(null, null, 'UTC') ->> 'reason' = 'bad_request' and not public.maxday_tz_ok267('Mars/Olympus') then 'OK' else 'FAIL' end
union all select 'E267 only Business Max gets an answer (live companies)', case when not exists (select 1 from public.organisations o where not public.mail_max_company_ok263(o.id)
  and (public.maxday_state267(o.id, o.owner_id, 'UTC') ->> 'ok')::boolean) then 'OK' else 'FAIL' end
union all select 'E267 every live Max company has a title that is not empty and not ours, no drift', case when not exists (select 1 from public.maxday_drift267()) then 'OK' else 'FAIL' end
union all select 'E267 seven rules, forced RLS, RESTRICTIVE deny, walls ENABLE ALWAYS, no client right', case when (select count(*) from public.maxday_rules267) = 7
  and not exists (select 1 from public.maxday_wall_drift267()) then 'OK' else 'FAIL' end
union all select 'E267 the rules door refuses as data', case when public.maxday_rule_set267('line_end_hour', 99, 'CHECK_E267') ->> 'reason' = 'out_of_range' then 'OK' else 'FAIL' end
union all select 'E267 every rule equals its last line on the E225 chain, and the chain verifies', case when not exists (select 1 from public.maxday_rule_drift267())
  and (public.maxday_rule_history267(1) #>> '{chain,ok}')::boolean then 'OK' else 'FAIL' end
union all select 'E267 the answer of every live Max company keeps its promises (owner, UTC)', case when not exists (select 1 from public.organisations o
   where public.mail_max_company_ok263(o.id) and public.mail_max_member263(o.id, o.owner_id) and public.maxday_answer_faults267(public.maxday_state267(o.id, o.owner_id, 'UTC')) <> '{}') then 'OK' else 'FAIL' end
union all select 'E267 the reads have their indexes', case when not exists (select 1 from public.maxday_index_drift267()) then 'OK' else 'FAIL' end
union all select 'E267 why-door: a stranger is refused', case when public.maxday_mail_why267(gen_random_uuid(), gen_random_uuid(), gen_random_uuid()) ->> 'reason' = 'not_allowed' then 'OK' else 'FAIL' end
union all select 'E267 no client role may run an E267 function', case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^maxday_.*267$'
  and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))) then 'OK' else 'FAIL' end
union all select 'E267 search_path pinned on every E267 function', case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^maxday_.*267$'
  and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else 'FAIL' end
union all select 'E267 DDL guard exists', case when (select count(*) from pg_event_trigger where evtname in ('maxday_ddl267', 'maxday_ddl267_drop') and evtenabled <> 'D') = 2 then 'OK' else 'FAIL' end
union all select 'E267 self-audit all true', case when (public.maxday_audit267() ->> 'all_ok')::boolean then 'OK' else 'FAIL' end
union all select 'E267 install line on the E225 system ledger', case when exists (select 1 from public.org_system_ledger225 l where l.kind = 'maxday.install' and l.subject = 'E267') then 'OK' else 'FAIL' end
union all select 'E267 info: ' || public.maxday_counts267()::text || ' ' || public.maxday_name_shapes267()::text, 'OK';
