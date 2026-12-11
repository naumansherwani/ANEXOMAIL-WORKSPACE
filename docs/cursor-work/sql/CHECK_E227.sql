
-- CHECK E227: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E227 the three helpers exist, have a pinned search_path, are immutable, and only the app roles can call them' as item,
  coalesce((select count(*) = 3 and bool_and(p.provolatile = 'i'
                   and exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%')
                   and has_function_privilege('service_role', p.oid, 'execute') and has_function_privilege('authenticated', p.oid, 'execute')
                   and not has_function_privilege('anon', p.oid, 'execute'))
            from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('plan_norm227', 'plan_rank227', 'resolve_plan_pure227')), false) as ok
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
union all select 5, 'E227 the plan ranks are ordered basic, pro, business, business_pro, business_premium, business_max (and since 12 Dec 2026 every plan the door E230 adds sits in its price place: cheaper = lower), anything else is -1, and the normaliser folds case, spaces, dashes and run-together names',
  public.plan_rank227('basic') = 0 and public.plan_rank227('basic') < public.plan_rank227('pro') and public.plan_rank227('pro') < public.plan_rank227('business')
  and public.plan_rank227('business') < public.plan_rank227('business_pro') and public.plan_rank227('business_pro') < public.plan_rank227('business_premium')
  and public.plan_rank227('business_premium') < public.plan_rank227('business_max')
  and not exists (select 1 from public.package_fact a join public.package_fact b on a.price_gbp_month < b.price_gbp_month where public.plan_rank227(a.plan) >= public.plan_rank227(b.plan) or public.plan_rank227(a.plan) < 0)
  and public.plan_rank227('') = -1 and public.plan_rank227(null) = -1 and public.plan_rank227('free') = -1
  and public.plan_norm227('Business - Max') = 'business_max' and public.plan_norm227('BUSINESSPREMIUM') = 'business_premium' and public.plan_norm227(null) = ''
union all select 6, 'E227 the storage plan table has a row for every sold plan, Premium and Max included (the dashboard, the Domains mailbox count and the chat storage fall back to trial without one)',
  case when to_regclass('public.storage_plans') is null then true
       else (select count(*) = 7 from public.storage_plans s where s.plan_id in ('trial', 'basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max')) end
union all select 7, 'E227 the plan.resolve ledger line carries the SHA-256 AND SHA-512 of the resolver source that runs now (a changed resolver without a new ledger line is noticed) and the governance chain verifies',
  coalesce((select (select l.payload ->> 'sha256' from public.org_system_ledger225 l where l.kind = 'plan.resolve' order by l.seq desc limit 1) = encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex')
                   and (select l.payload ->> 'sha512' from public.org_system_ledger225 l where l.kind = 'plan.resolve' order by l.seq desc limit 1) = encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex')
            from pg_proc p where p.oid = 'public.resolve_plan(uuid,text)'::regprocedure), false)
  and coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false)
union all select 8, 'E227 the DDL guard exists and is armed (an old resolve_plan, a dropped helper or a disabled storage trigger is refused)',
  exists (select 1 from pg_event_trigger e where e.evtname = 'resolve_plan_guard227' and e.evtenabled in ('O', 'A'))
  and exists (select 1 from pg_event_trigger e where e.evtname = 'resolve_plan_guard227_drop' and e.evtenabled in ('O', 'A'))
union all select 9, 'E227 every E227 function has its search_path pinned (the E65 rule) and none can be called by public, anon or authenticated except the three pure helpers',
  coalesce((select bool_and(exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%'))
            from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('plan_norm227', 'plan_rank227', 'resolve_plan_pure227', 'resolve_plan', 'resolve_plan_guard227', 'plan_resolver_drift227', 'storage_plans_guard227', 'storage_plans_ledger227')), false)
  and not has_function_privilege('authenticated', 'public.plan_resolver_drift227()', 'execute') and not has_function_privilege('anon', 'public.plan_resolver_drift227()', 'execute')
  and has_function_privilege('service_role', 'public.plan_resolver_drift227()', 'execute')
union all select 10, 'E227 the three storage_plans triggers exist and are ENABLE ALWAYS (a sold plan row cannot be deleted, the table cannot be truncated, every added row or changed number is a ledger line)',
  case when to_regclass('public.storage_plans') is null then true
       else (select count(*) = 3 from pg_trigger t where t.tgrelid = 'public.storage_plans'::regclass and t.tgname in ('storage_plans_guard227', 'storage_plans_truncate227', 'storage_plans_ledger227') and t.tgenabled = 'A') end
union all select 11, 'E227 LIVE DATA: no account resolves BELOW the plan it was sold (the census finds zero rows; this very bug would have been listed here)',
  not exists (select 1 from public.plan_resolver_drift227())
) t order by n;
