
-- CHECK E227: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E227 the two helpers exist, have a pinned search_path, are immutable, and only the app roles can call them' as item,
  coalesce((select bool_and(p.provolatile = 'i'
                   and exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%')
                   and has_function_privilege('service_role', p.oid, 'execute') and has_function_privilege('authenticated', p.oid, 'execute')
                   and not has_function_privilege('anon', p.oid, 'execute'))
            from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('plan_rank227', 'resolve_plan_pure227')), false) as ok
union all select 2, 'E227 resolve_plan asks the pure function, is security definer with a pinned search_path, the app roles can call it and anon cannot (the E65 rule)',
  coalesce((select p.prosecdef and p.prosrc like '%resolve_plan_pure227%' and p.prosrc like '%family_accounts%' and p.prosrc like '%trial_accounts%'
                   and exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%')
                   and has_function_privilege('service_role', p.oid, 'execute')
                   and not has_function_privilege('anon', p.oid, 'execute')
            from pg_proc p where p.oid = 'public.resolve_plan(uuid,text)'::regprocedure), false)
union all select 3, 'E227 the decision knows every plan the product sells (every spelling) and an unknown plan is basic',
  public.resolve_plan_pure227(null, 'business_max', null) = 'business_max'
  and public.resolve_plan_pure227(null, 'Business Max', null) = 'business_max'
  and public.resolve_plan_pure227(null, 'businessmax', null) = 'business_max'
  and public.resolve_plan_pure227(null, 'business_premium', null) = 'business_premium'
  and public.resolve_plan_pure227(null, 'Business-Premium', null) = 'business_premium'
  and public.resolve_plan_pure227(null, 'business_pro', null) = 'business_pro'
  and public.resolve_plan_pure227(null, 'business', null) = 'business'
  and public.resolve_plan_pure227(null, 'pro', null) = 'pro'
  and public.resolve_plan_pure227(null, 'basic', null) = 'basic'
  and public.resolve_plan_pure227(null, null, null) = 'basic'
  and public.resolve_plan_pure227(null, 'free', null) = 'basic'
  and public.resolve_plan_pure227(null, 'business_maxx', null) = 'basic'
  and public.resolve_plan_pure227(null, 'enterprise', null) = 'basic'
union all select 4, 'E227 an AI grant only raises a plan: Basic and Pro rise, Premium and Max never fall, the family plan still wins over the trial plan',
  public.resolve_plan_pure227(null, 'basic', 'ai_executive') = 'business_pro'
  and public.resolve_plan_pure227(null, 'pro', 'ai_business') = 'business'
  and public.resolve_plan_pure227(null, 'basic', 'ai') = 'business'
  and public.resolve_plan_pure227(null, 'business', 'ai_executive') = 'business_pro'
  and public.resolve_plan_pure227(null, 'business_pro', 'ai_business') = 'business_pro'
  and public.resolve_plan_pure227(null, 'business_premium', 'ai_executive') = 'business_premium'
  and public.resolve_plan_pure227(null, 'business_max', 'ai_executive') = 'business_max'
  and public.resolve_plan_pure227(null, 'business_max', 'AI_PRO') = 'business_max'
  and public.resolve_plan_pure227('pro', 'business_max', null) = 'pro'
union all select 5, 'E227 the plan ranks are ordered basic, pro, business, business_pro, business_premium, business_max and anything else is -1',
  public.plan_rank227('basic') = 0 and public.plan_rank227('pro') = 1 and public.plan_rank227('business') = 2 and public.plan_rank227('business_pro') = 3
  and public.plan_rank227('business_premium') = 4 and public.plan_rank227('business_max') = 5
  and public.plan_rank227('') = -1 and public.plan_rank227(null) = -1 and public.plan_rank227('free') = -1
union all select 6, 'E227 the storage plan table has a row for Business Premium and Business Max (the dashboard, the Domains mailbox count and the chat storage fall back to trial without one)',
  case when to_regclass('public.storage_plans') is null then true
       else (select count(*) = 2 from public.storage_plans s where s.plan_id in ('business_premium', 'business_max')) end
union all select 7, 'E227 the plan.resolve ledger line carries the SHA-256 of the resolve_plan source that runs now (a changed resolver without a new ledger line is noticed) and the governance chain verifies',
  coalesce((select (select l.payload ->> 'sha256' from public.org_system_ledger225 l where l.kind = 'plan.resolve' order by l.seq desc limit 1)
                   = encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex')
            from pg_proc p where p.oid = 'public.resolve_plan(uuid,text)'::regprocedure), false)
  and coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false)
union all select 8, 'E227 the DDL guard exists and is armed (an old resolve_plan or a dropped helper is refused)',
  exists (select 1 from pg_event_trigger e where e.evtname = 'resolve_plan_guard227' and e.evtenabled in ('O', 'A'))
  and exists (select 1 from pg_event_trigger e where e.evtname = 'resolve_plan_guard227_drop' and e.evtenabled in ('O', 'A'))
union all select 9, 'E227 every E227 function has its search_path pinned (the E65 rule)',
  coalesce((select bool_and(exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%'))
            from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('plan_rank227', 'resolve_plan_pure227', 'resolve_plan', 'resolve_plan_guard227')), false)
) t order by n;
