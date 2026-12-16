
-- CHECK E248: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E248 booking rule: Basic 1, Pro 2, Business 20, Business Pro 50, no cap only Business Premium and Business Max' as item,
  public.booking_link_cap246('basic') = 1 and public.booking_link_cap246('pro') = 2 and public.booking_link_cap246('business') = 20
  and public.booking_link_cap246('business_pro') = 50 and public.booking_link_cap246('business_premium') is null and public.booking_link_cap246('business_max') is null as ok
union all select 2, 'E248 the entitlement row the cap trigger reads says Business Pro 50 on the LIVE data (when the row exists)',
  coalesce((select limit_value = 50 from public.chat_phase_entitlements where plan = 'business_pro' and feature = 'booking_links'), true)
union all select 3, 'E248 Business and Business Pro are never unlimited; a package added later never holds fewer than 50',
  not public.booking_link_ok246('business_pro', null) and not public.booking_link_ok246('business', null) and not public.booking_link_ok246('e248_later', 20)
  and public.booking_link_ok246('business_max', null) and public.booking_link_ok246('business_premium', null)
union all select 4, 'E248 room rule: Business 10, Business Pro 50, no cap only Business Premium and Business Max, Basic and Pro 0',
  public.calendar_room_cap_rule248('business') = 10 and public.calendar_room_cap_rule248('business_pro') = 50
  and public.calendar_room_cap_rule248('business_premium') is null and public.calendar_room_cap_rule248('business_max') is null
  and public.calendar_room_cap_rule248('basic') = 0 and public.calendar_room_cap_rule248('pro') = 0
union all select 5, 'E248 the drift census is EMPTY on the live data (rules and every booking place)',
  not exists (select 1 from public.calendar_count_drift248())
union all select 6, 'E248 the room wall stands on calendar_rooms and is ENABLE ALWAYS',
  exists (select 1 from pg_trigger g where g.tgrelid = 'public.calendar_rooms'::regclass and g.tgname = 'calendar_room_wall248' and g.tgenabled = 'A')
union all select 7, 'E248 calendar_room_create asks the package number and the fixed 200 is gone',
  position('calendar_room_cap248' in pg_get_functiondef('public.calendar_room_create(uuid,uuid,text,text,integer,text)'::regprocedure)) > 0
  and position('v_n >= 200' in pg_get_functiondef('public.calendar_room_create(uuid,uuid,text,text,integer,text)'::regprocedure)) = 0
union all select 8, 'E248 no client role may run any E248 function',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['public.booking_link_unlimited248(text)', 'public.calendar_room_cap_rule248(text)',
              'public.calendar_room_cap248(uuid)', 'public.calendar_room_wall248()', 'public.calendar_room_over248()', 'public.calendar_count_drift248()',
              'public.calendar_count_audit248()']) f where has_function_privilege(r, f, 'execute'))
union all select 9, 'E248 both self-audits hold (E246 booking, E248 counts)',
  (select bool_and(ok) from public.booking_link_audit246()) and (select bool_and(ok) from public.calendar_count_audit248())
union all select 10, 'E248 the DDL guard exists and is armed (both event triggers)',
  (select count(*) from pg_event_trigger e where e.evtname in ('calendar_count_guard248', 'calendar_count_guard248_drop') and e.evtenabled <> 'D') = 2
union all select 11, 'E248 the install line is on the E225 ledger',
  exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E248')
union all select 12, 'E248 every E248 function has its search_path pinned (the E65 rule)',
  not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace
               and p.proname in ('booking_link_unlimited248', 'calendar_room_cap_rule248', 'calendar_room_cap248', 'calendar_room_wall248', 'calendar_room_over248',
                                 'calendar_count_drift248', 'calendar_count_audit248', 'calendar_count_guard248_ddl')
               and not exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) c where c like 'search_path=%'))
union all select 13, 'E248 info: companies already above their room number are only counted (their rooms are never archived)',
  (select count(*) >= 0 from public.calendar_room_over248())
) x order by n;
select plan, cap, companies_over, rooms_over from public.calendar_room_over248();
select plan, cap, people_over, links_over from public.booking_link_over246();
