
-- CHECK E226: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E226 chat_plan_ok226 exists and only the app roles can call it' as item,
  coalesce((select has_function_privilege('service_role','public.chat_plan_ok226(text)','execute')
        and has_function_privilege('authenticated','public.chat_plan_ok226(text)','execute')
        and not has_function_privilege('anon','public.chat_plan_ok226(text)','execute')), false) as ok
union all select 2, 'E226 the plan list says yes to Premium and Max (every spelling) and no to Basic, empty, null and look-alike names',
  public.chat_plan_ok226('business_max') and public.chat_plan_ok226('Business Max') and public.chat_plan_ok226('businessmax')
  and public.chat_plan_ok226('business_premium') and public.chat_plan_ok226('Business-Premium') and public.chat_plan_ok226('businesspremium')
  and public.chat_plan_ok226('pro') and public.chat_plan_ok226('business') and public.chat_plan_ok226('business_pro') and public.chat_plan_ok226('ai_executive')
  and not public.chat_plan_ok226('basic') and not public.chat_plan_ok226('') and not public.chat_plan_ok226(null)
  and not public.chat_plan_ok226('business_maxx') and not public.chat_plan_ok226('premium') and not public.chat_plan_ok226('free')
union all select 3, 'E226 chat_access is still a security definer function and uses the helper',
  coalesce((select p.prosecdef and p.prosrc like '%chat_plan_ok226%' from pg_proc p where p.oid = 'public.chat_access(uuid)'::regprocedure), false)
union all select 4, 'E226 chat_access is still callable by the app roles',
  coalesce((select has_function_privilege('authenticated','public.chat_access(uuid)','execute') and has_function_privilege('service_role','public.chat_access(uuid)','execute')), false)
union all select 5, 'E226 both functions have their search_path pinned (the E65 rule)',
  coalesce((select bool_and(exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%'))
            from pg_proc p where p.oid in ('public.chat_access(uuid)'::regprocedure, 'public.chat_plan_ok226(text)'::regprocedure)), false)
union all select 6, 'E226 the founder, family and personal branches of chat_access are still in the function',
  coalesce((select p.prosrc like '%founder_accounts%' and p.prosrc like '%family_accounts%' and p.prosrc like '%workspace_kind%' from pg_proc p where p.oid = 'public.chat_access(uuid)'::regprocedure), false)
) t order by n;
