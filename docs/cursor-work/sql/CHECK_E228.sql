
-- CHECK E228: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E228 file_plan_limits has a row for Business Premium and Business Max for every business_pro row (Work, files and chat gates read it; without it the plan is named basic)' as item,
  case when to_regclass('public.file_plan_limits') is null then true
       else (select count(*) = 0 from public.plan_data_census228() c where c.table_name = 'file_plan_limits') end as ok
union all select 2, 'E228 chat_phase_entitlements has every business_pro feature for Business Premium and Business Max (promise recovery, decision ledger, booking links, device vault and the rest)',
  case when to_regclass('public.chat_phase_entitlements') is null then true
       else (select count(*) = 0 from public.plan_data_census228() c where c.table_name = 'chat_phase_entitlements') end
union all select 3, 'E228 LIVE DATA: the plan data census is EMPTY for every plan table, storage_plans included (a sold plan with a missing row is listed here before a customer meets it)',
  not exists (select 1 from public.plan_data_census228())
union all select 4, 'E228 the census can only be called by the service role (not public, anon or authenticated) and is a pinned security definer function',
  coalesce((select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%')
                   and has_function_privilege('service_role', p.oid, 'execute') and not has_function_privilege('anon', p.oid, 'execute') and not has_function_privilege('authenticated', p.oid, 'execute')
            from pg_proc p where p.oid = 'public.plan_data_census228()'::regprocedure), false)
union all select 5, 'E228 the four wall triggers (ledger on insert, ledger on update, delete guard, truncate guard) exist on both data tables and are ENABLE ALWAYS',
  (case when to_regclass('public.file_plan_limits') is null then true
        else (select count(*) = 4 from pg_trigger g where g.tgrelid = 'public.file_plan_limits'::regclass and g.tgname in ('file_plan_limits_ledger_ins228', 'file_plan_limits_ledger_upd228', 'file_plan_limits_guard228', 'file_plan_limits_trunc228') and g.tgenabled = 'A') end)
  and (case when to_regclass('public.chat_phase_entitlements') is null then true
        else (select count(*) = 4 from pg_trigger g where g.tgrelid = 'public.chat_phase_entitlements'::regclass and g.tgname in ('chat_phase_entitlements_ledger_ins228', 'chat_phase_entitlements_ledger_upd228', 'chat_phase_entitlements_guard228', 'chat_phase_entitlements_trunc228') and g.tgenabled = 'A') end)
union all select 6, 'E228 the copy of the rows is on the governance ledger (kind plan.data, with a SHA-512 digest) and the double chain verifies',
  exists (select 1 from public.org_system_ledger225 l where l.kind = 'plan.data' and (l.payload ->> 'sha512') ~ '^[0-9a-f]{128}$')
  and coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false)
union all select 7, 'E228 enqueue_founder_reply knows Business Premium and Business Max (support rule 12 hours, never worse than Business Pro) and the support hours of the four old plans are unchanged, OR (after E230 section 14) it reads package_support_hours230 and every package has a row there',
  case when to_regprocedure('public.enqueue_founder_reply(uuid,text,text,uuid,timestamptz)') is null then true
       else coalesce((select (p.prosrc like '%business_max%' and p.prosrc like '%business_premium%' and p.prosrc like '%when ''business_pro'' then 12 when ''business'' then 24 when ''pro'' then 48 else 72 end%')
                             or (p.prosrc like '%package_support_hours230%' and to_regclass('public.package_support_hours230') is not null
                                 and not exists (select 1 from public.package_fact f where not exists (select 1 from public.package_support_hours230 s where s.plan = f.plan)))
                      from pg_proc p where p.oid = 'public.enqueue_founder_reply(uuid,text,text,uuid,timestamptz)'::regprocedure), false) end
union all select 8, 'E228 the DDL guard exists and is armed (a disabled wall trigger, a dropped helper or an old support function is refused)',
  exists (select 1 from pg_event_trigger e where e.evtname = 'plan_data_guard228' and e.evtenabled in ('O', 'A'))
  and exists (select 1 from pg_event_trigger e where e.evtname = 'plan_data_guard228_drop' and e.evtenabled in ('O', 'A'))
union all select 9, 'E228 every E228 function has its search_path pinned (the E65 rule) and none of the ledger or guard functions can be called by public, anon or authenticated',
  coalesce((select bool_and(exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%')
                            and not has_function_privilege('anon', p.oid, 'execute') and not has_function_privilege('authenticated', p.oid, 'execute'))
            from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('plan_data_ledger_ins228', 'plan_data_ledger_upd228', 'plan_data_guard228', 'plan_data_guard228_ddl', 'plan_data_census228')), false)
union all select 10, 'E228 a Business Max account is no longer named basic by the file plan reader: file_plan_limits has the business_max row that file_plan_for falls back from',
  case when to_regclass('public.file_plan_limits') is null then true
       else exists (select 1 from public.file_plan_limits where plan = 'business_max') or not exists (select 1 from public.file_plan_limits where plan = 'business_pro') end
) t order by n;
