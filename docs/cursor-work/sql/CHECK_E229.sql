
-- CHECK E229: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E229 LIVE DATA: the chart numbers of Business Premium and Business Max (seats, storage, ANEXOChat file, monthly pool, attachment) equal what every table enforces; the drift report is EMPTY' as item,
  not exists (select 1 from public.package_limit_drift229()) as ok
union all select 2, 'E229 the package chart is read from ONE source: package_fact plus package_seat_cap answer for every package of the chart (the six, and since 12 Dec 2026 every package the door E230 adds) and for no other name',
  (select count(*) from public.package_fact f cross join lateral public.plan_chart229(f.plan) c) = (select count(*) from public.package_fact) and (select count(*) >= 6 from public.package_fact)
  and (select count(*) = 0 from public.plan_chart229('free'))
union all select 3, 'E229 plan_catalog has Business Premium and Business Max with the chart numbers (Premium: users, storage, attachment; Max: no users key, storage, attachment, ANEXOChat file) and the rank order Business Pro < Premium < Max (since 12 Dec 2026 read from the chart, so a raise through E230 or a package added between them keeps this row true)',
  exists (select 1 from public.plan_catalog c join public.package_fact f on f.plan = c.plan join public.package_seat_cap s on s.plan = c.plan where c.plan = 'business_premium'
           and (c.limits ->> 'users')::int = s.seat_cap and (c.limits ->> 'storage_gb')::int = f.storage_gb and (c.limits ->> 'attach_mb')::int = f.attach_mb)
  and exists (select 1 from public.plan_catalog c join public.package_fact f on f.plan = c.plan where c.plan = 'business_max' and not (c.limits ? 'users')
           and (c.limits ->> 'storage_gb')::int = f.storage_gb and (c.limits ->> 'attach_mb')::int = f.attach_mb and (c.limits ->> 'chat_file_gb')::int = trunc(f.chat_file_gb)::int)
  and (select rank from public.plan_catalog where plan = 'business_pro') < (select rank from public.plan_catalog where plan = 'business_premium')
  and (select rank from public.plan_catalog where plan = 'business_premium') < (select rank from public.plan_catalog where plan = 'business_max')
union all select 4, 'E229 file_chart knows Business Max (10 GiB file, 125,000 users) and still answers exactly as before for the old plans',
  case when to_regprocedure('public.file_chart(text)') is null then true
       else (select max_file_bytes = 10737418240 and max_users = 125000 from public.file_chart('business_max'))
            and (select max_file_bytes = 4294967296 and max_users = 7000 from public.file_chart('business_premium'))
            and (select max_file_bytes = 1610612736 and max_users = 570 from public.file_chart('business_pro'))
            and (select max_file_bytes = 524288000 and max_users = 60 from public.file_chart('business')) end
union all select 5, 'E229 the Business Pro copy of 570 users is gone from Premium and Max: file_plan_limits carries 7000 and 125000 (the seat caps of the chart)',
  case when to_regclass('public.file_plan_limits') is null then true
       else coalesce(public.plan_applied229('file_plan_limits', 'business_premium', 'users') = 7000 and public.plan_applied229('file_plan_limits', 'business_max', 'users') = 125000, false)
            or not exists (select 1 from pg_attribute a where a.attrelid = 'public.file_plan_limits'::regclass and a.attname = 'max_users' and not a.attisdropped) end
union all select 6, 'E229 storage_plans: Premium pools 70,000 GiB and Max 250,000 GiB, and mailboxes stay unlimited (the company creates them)',
  case when to_regclass('public.storage_plans') is null then true
       else (select count(*) = 2 from public.storage_plans s where (s.plan_id = 'business_premium' and s.pooled_bytes = 70000::bigint * 1073741824 and s.mailbox_limit is null)
                                                              or (s.plan_id = 'business_max' and s.pooled_bytes = 250000::bigint * 1073741824 and s.mailbox_limit is null)) end
union all select 7, 'E229 plan_interop_audit says nothing (the matrix is complete for every catalog plan, the ladder is not broken); only a log problem could be listed',
  (select count(*) = 0 from public.plan_interop_audit() a where a.problem not like 'log chain%')
union all select 8, 'E229 a Max sender is not clamped to Basic at the interop gate: 200 MB mail is allowed for Max and refused for Basic',
  coalesce(((public.plan_interop_decide(null, 'business_max', 'basic', 'mail', jsonb_build_object('attach_mb', 200), false)) ->> 'allowed')::boolean, false)
  and not coalesce(((public.plan_interop_decide(null, 'basic', 'basic', 'mail', jsonb_build_object('attach_mb', 200), false)) ->> 'allowed')::boolean, true)
union all select 9, 'E229 the walls exist and are ENABLE ALWAYS: four triggers on plan_catalog, the ledger trigger on plan_interop, and the DDL guard is armed',
  (select count(*) = 4 from pg_trigger g where g.tgrelid = 'public.plan_catalog'::regclass and g.tgname in ('plan_catalog_ledger_ins228', 'plan_catalog_ledger_upd228', 'plan_catalog_guard228', 'plan_catalog_trunc228') and g.tgenabled = 'A')
  and (select count(*) = 1 from pg_trigger g where g.tgrelid = 'public.plan_interop'::regclass and g.tgname = 'plan_interop_ledger_ins229' and g.tgenabled = 'A')
  and exists (select 1 from pg_event_trigger e where e.evtname = 'plan_limits_guard229' and e.evtenabled in ('O', 'A'))
  and exists (select 1 from pg_event_trigger e where e.evtname = 'plan_limits_guard229_drop' and e.evtenabled in ('O', 'A'))
union all select 10, 'E229 every E229 function has its search_path pinned (the E65 rule) and only the service role can call the report, the drift report and the chart',
  coalesce((select bool_and(exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%')
                            and not has_function_privilege('anon', p.oid, 'execute') and not has_function_privilege('authenticated', p.oid, 'execute'))
            from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('plan_chart229', 'plan_applied229', 'package_limit_report229', 'package_limit_drift229', 'plan_limits_guard229_ddl', 'plan_interop_ledger_ins229')), false)
union all select 11, 'E229 the changes are on the governance ledger (plan.data lines for plan_catalog or plan_interop) and the double chain verifies',
  exists (select 1 from public.org_system_ledger225 l where l.kind = 'plan.data' and l.subject in ('plan_catalog', 'plan_interop', 'file_plan_limits'))
  and coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false)
union all select 12, 'E229 the E228 census is still empty (no sold plan misses a row in the plan data tables)',
  not exists (select 1 from public.plan_data_census228())
) t order by n;
