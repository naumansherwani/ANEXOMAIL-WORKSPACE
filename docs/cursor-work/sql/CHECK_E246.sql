
-- CHECK E246: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E246 the rule: Basic 1, Pro 2, Business 20 (E248, his 17 Dec 2026 word: Business Pro 50, no cap only Business Premium and Business Max)' as item,
  public.booking_link_cap246('basic') = 1 and public.booking_link_cap246('pro') = 2 and public.booking_link_cap246('business') = 20
  and (public.booking_link_cap246('business_pro') is null or public.booking_link_cap246('business_pro') = 50)
  and public.booking_link_cap246('business_premium') is null and public.booking_link_cap246('business_max') is null as ok
union all select 2, 'E246 the entitlement rows the cap trigger reads say Basic 1 and Pro 2 on the LIVE data',
  (select limit_value from public.chat_phase_entitlements where plan = 'basic' and feature = 'booking_links') = 1
  and (select limit_value from public.chat_phase_entitlements where plan = 'pro' and feature = 'booking_links') = 2
union all select 3, 'E246 the drift census is EMPTY on the live data (entitlement, catalog and promise say the same number)',
  not exists (select 1 from public.booking_link_drift246())
union all select 4, 'E246 the wall stands on every place that exists and is ENABLE ALWAYS',
  not exists (select 1 from unnest(array['chat_phase_entitlements', 'plan_catalog', 'plan_promises']) t where to_regclass('public.' || t) is not null
               and not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = 'booking_link_wall246' and g.tgenabled = 'A'))
union all select 5, 'E246 the wall rule: Pro exactly 2 (never 3), Basic exactly 1, a dearer package never fewer than Business',
  public.booking_link_ok246('pro', 2) and not public.booking_link_ok246('pro', 3) and public.booking_link_ok246('basic', 1) and not public.booking_link_ok246('basic', 2)
  and public.booking_link_ok246('business_max', null) and not public.booking_link_ok246('business_pro', 5)
union all select 6, 'E246 no client role may run any E246 function',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['public.booking_link_known246(text)', 'public.booking_link_cap246(text)', 'public.booking_link_ok246(text,integer)',
              'public.booking_link_caps_apply246(boolean)', 'public.booking_link_drift246()', 'public.booking_link_over246()', 'public.booking_link_wall246()', 'public.booking_link_audit246()']) f
               where has_function_privilege(r, f, 'execute'))
union all select 7, 'E246 the door is a dry run by default and has nothing left to change',
  not exists (select 1 from public.booking_link_caps_apply246() where changed)
union all select 8, 'E246 the self-audit holds',
  (select bool_and(ok) from public.booking_link_audit246())
union all select 9, 'E246 the DDL guard exists and is armed (both event triggers)',
  (select count(*) from pg_event_trigger e where e.evtname in ('booking_link_guard246', 'booking_link_guard246_drop') and e.evtenabled <> 'D') = 2
union all select 10, 'E246 the install line is on the E225 ledger',
  exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E246')
union all select 11, 'E246 every E246 function has its search_path pinned (the E65 rule)',
  not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'booking_link_%246%'
               and not exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) c where c like 'search_path=%'))
union all select 12, 'E246 info: people who already hold more links than their cap are only counted (their links are never removed)',
  (select count(*) >= 0 from public.booking_link_over246())
) x order by n;
select plan, cap, people_over, links_over from public.booking_link_over246();
