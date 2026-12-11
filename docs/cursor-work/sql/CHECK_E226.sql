
-- CHECK E226: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E226 the helper exists, is a security definer function with a pinned search_path, and only the app roles can call it' as item,
  coalesce((select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%')
                   and has_function_privilege('service_role','public.chat_plan_ok226(text)','execute') and has_function_privilege('authenticated','public.chat_plan_ok226(text)','execute')
                   and not has_function_privilege('anon','public.chat_plan_ok226(text)','execute')
            from pg_proc p where p.oid = 'public.chat_plan_ok226(text)'::regprocedure), false) as ok
union all select 2, 'E226 chat_access asks the helper, is security definer, pinned, and callable by the app roles',
  coalesce((select p.prosecdef and p.prosrc like '%chat_plan_ok226%' and exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%')
                   and has_function_privilege('authenticated','public.chat_access(uuid)','execute') and has_function_privilege('service_role','public.chat_access(uuid)','execute')
            from pg_proc p where p.oid = 'public.chat_access(uuid)'::regprocedure), false)
union all select 3, 'E226 the founder, family, entitlement and personal branches of chat_access are still in the function',
  coalesce((select p.prosrc like '%founder_accounts%' and p.prosrc like '%family_accounts%' and p.prosrc like '%entitlement_state%' and p.prosrc like '%workspace_kind%' from pg_proc p where p.oid = 'public.chat_access(uuid)'::regprocedure), false)
union all select 4, 'E226 Business Premium, Business Max, Pro, Business, Business Pro and the three AI grants are active in the plan list',
  (select count(*) = 8 from public.chat_plans226 c where c.retired_at is null and c.plan in ('pro','business','business_pro','business_premium','business_max','ai_pro','ai_business','ai_executive'))
union all select 5, 'E226 the decision says yes to Premium and Max (every spelling) and no to Basic, empty, null and look-alike names',
  public.chat_plan_ok226('business_max') and public.chat_plan_ok226('Business Max') and public.chat_plan_ok226('businessmax')
  and public.chat_plan_ok226('business_premium') and public.chat_plan_ok226('Business-Premium') and public.chat_plan_ok226('businesspremium')
  and public.chat_plan_ok226('pro') and public.chat_plan_ok226('business') and public.chat_plan_ok226('business_pro') and public.chat_plan_ok226('ai_executive')
  and not public.chat_plan_ok226('basic') and not public.chat_plan_ok226('') and not public.chat_plan_ok226(null)
  and not public.chat_plan_ok226('business_maxx') and not public.chat_plan_ok226('premium') and not public.chat_plan_ok226('free')
union all select 6, 'E226 the plan table has row level security on and forced, no right for anon or authenticated, and the service role may only read',
  coalesce((select c.relrowsecurity and c.relforcerowsecurity from pg_class c where c.oid = 'public.chat_plans226'::regclass), false)
  and not has_table_privilege('anon','public.chat_plans226','select,insert,update,delete,truncate')
  and not has_table_privilege('authenticated','public.chat_plans226','select,insert,update,delete,truncate')
  and has_table_privilege('service_role','public.chat_plans226','select')
  and not has_table_privilege('service_role','public.chat_plans226','insert,update,delete,truncate')
union all select 7, 'E226 the three triggers of the plan table are armed (ENABLE ALWAYS: not even session_replication_role = replica bypasses them)',
  coalesce((select count(*) = 3 from pg_trigger t where t.tgrelid = 'public.chat_plans226'::regclass and not t.tgisinternal and t.tgenabled = 'A'
             and t.tgname in ('chat_plans226_guard','chat_plans226_notrunc','chat_plans226_ledger')), false)
union all select 8, 'E226 only the service role can change the plan list (chat_plan_set226)',
  has_function_privilege('service_role','public.chat_plan_set226(text,boolean,text)','execute')
  and not has_function_privilege('anon','public.chat_plan_set226(text,boolean,text)','execute')
  and not has_function_privilege('authenticated','public.chat_plan_set226(text,boolean,text)','execute')
union all select 9, 'E226 the governance ledger (SHA-256 and SHA-512 chains) verifies, and every plan row has its add line on it',
  coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false)
  and not exists (select 1 from public.chat_plans226 c where not exists (select 1 from public.org_system_ledger225 l where l.kind = 'chat.plan' and l.subject = c.plan and l.payload ->> 'op' = 'add'))
union all select 10, 'E226 the DDL guard exists and is armed (an old chat_access or a dropped wall is refused)',
  exists (select 1 from pg_event_trigger e where e.evtname = 'chat_access_guard226' and e.evtenabled in ('O','A'))
  and exists (select 1 from pg_event_trigger e where e.evtname = 'chat_access_guard226_drop' and e.evtenabled in ('O','A'))
union all select 11, 'E226 every E226 function has its search_path pinned (the E65 rule)',
  coalesce((select bool_and(exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%'))
            from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('chat_plan_norm226','chat_plan_ok226','chat_plan_set226','chat_access','chat_e226_frozen','chat_e226_guard','chat_e226_ledger','chat_access_guard226')), false)
) t order by n;
