
-- CHECK E230: reads only (the one dry-run call writes nothing; that is row 7). Every row ok = true.
select item, ok from (
select 1 as n, 'E230 the door and its five helpers exist, have a pinned search_path, and no client role (anon, authenticated) can run them; the service role can' as item,
  (select count(*) = 6 and bool_and(p.proconfig is not null and exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%'))
          and bool_and(not has_function_privilege('anon', p.oid, 'execute') and not has_function_privilege('authenticated', p.oid, 'execute') and has_function_privilege('service_role', p.oid, 'execute'))
     from pg_proc p where p.pronamespace = 'public'::regnamespace
      and p.proname in ('package_limit_ladder230', 'package_limit_check230', 'package_file_chart_rows230', 'package_file_chart_rebuild230', 'package_limit_set230', 'package_rows_missing230')) as ok
union all select 2, 'E230 LIVE DATA, the ladder: in every key (storage, attachment, ANEXOChat file, monthly pool, seats) a package that costs more never has a smaller number than a package that costs less',
  not exists (
    select 1 from (select f.plan, f.price_gbp_month pr, c.seat_cap, f.storage_gb, f.attach_mb, f.chat_file_gb, f.pool_gb from public.package_fact f join public.package_seat_cap c on c.plan = f.plan) a
    join (select f.plan, f.price_gbp_month pr, c.seat_cap, f.storage_gb, f.attach_mb, f.chat_file_gb, f.pool_gb from public.package_fact f join public.package_seat_cap c on c.plan = f.plan) b on a.pr < b.pr
    where a.seat_cap > b.seat_cap or a.storage_gb > b.storage_gb or a.attach_mb > b.attach_mb or a.pool_gb > b.pool_gb or a.chat_file_gb > b.chat_file_gb)
union all select 3, 'E230 LIVE DATA, no silent gap: Business Premium and Business Max have a row in every plan data table that exists (file_plan_limits, chat_phase_entitlements, storage_plans, plan_catalog); package_rows_missing230() is EMPTY',
  not exists (select 1 from public.package_rows_missing230())
union all select 4, 'E230 LIVE DATA, the phase61 guard is satisfied: every plan that file_chart() knows and that has a row in file_plan_limits carries exactly the file size and the user cap of file_chart (or phase61 is not installed here)',
  coalesce((select not exists (select 1 from public.package_file_chart_rows230() r join public.file_plan_limits f on f.plan = r.plan
                                where f.max_file_bytes is distinct from r.max_file_bytes or f.max_users is distinct from r.max_users)
            where to_regprocedure('public.file_chart(text)') is not null and to_regclass('public.file_plan_limits') is not null), true)
union all select 5, 'E230 LIVE DATA, the chart of Business Premium and Business Max equals what every table enforces: the E229 drift report is EMPTY',
  not exists (select 1 from public.package_limit_drift229())
union all select 6, 'E230 LIVE DATA, E228 census still EMPTY (no sold plan misses a row that Business Pro has)',
  not exists (select 1 from public.plan_data_census228())
union all select 7, 'E230 a DRY RUN of the door lists its changes and writes nothing: it says dry_run, not applied, names at least two places, and the chart number is still the old one afterwards',
  (select (x.r ->> 'dry_run')::boolean and not (x.r ->> 'applied')::boolean and jsonb_array_length(x.r -> 'changes') >= 2
          and (select storage_gb from public.plan_chart229('business_premium')) = x.cur
     from (select c.cur, public.package_limit_set230('business_premium', 'storage_gb', c.cur + 1, 'CHECK_E230 dry run only, writes nothing', false) as r
             from (select storage_gb as cur from public.plan_chart229('business_premium')) c) x)
union all select 8, 'E230 file_chart keeps all of its rows (the rebuild function reads eight plan names; a missing row would take a limit away): at least the six charted plans answer, or phase61 is not installed here',
  coalesce((select count(*) >= 6 from public.package_file_chart_rows230()), true) or to_regprocedure('public.file_chart(text)') is null
union all select 9, 'E230 every raise is one line on the governance chain with SHA-256 AND SHA-512 and the double chain verifies (no raise yet is fine)',
  not exists (select 1 from public.org_system_ledger225 l where l.kind = 'package.limit' and (coalesce(l.payload ->> 'sha256', '') !~ '^[0-9a-f]{64}$' or coalesce(l.payload ->> 'sha512', '') !~ '^[0-9a-f]{128}$'))
  and coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false)
union all select 10, 'E230 ADD DOOR: the add door and its helpers exist, have a pinned search_path, and no client role (anon, authenticated) can run them; the service role can',
  (select count(*) = 11 and bool_and(p.proconfig is not null and exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%'))
          and bool_and(not has_function_privilege('anon', p.oid, 'execute') and not has_function_privilege('authenticated', p.oid, 'execute') and has_function_privilege('service_role', p.oid, 'execute'))
     from pg_proc p where p.pronamespace = 'public'::regnamespace
      and p.proname in ('package_plan_name_ok230', 'package_rank_rebuild230', 'package_plan_ladder230', 'package_plan_check230', 'package_closed_lists230', 'package_code_sites230',
                        'package_file_chart_add230', 'package_plan_rows_missing230', 'package_closed_lists_missing230', 'package_plan_drift230', 'package_plan_add230'))
union all select 11, 'E230 ADD DOOR: the three lists that used to name six plans now READ package_fact (file_chart rows, the storage_plans delete guard of E227, the plan data delete guard of E228)',
  (select count(*) = 3 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('package_file_chart_rows230', 'storage_plans_guard227', 'plan_data_guard228') and p.prosrc like '%package_fact%')
union all select 12, 'E230 ADD DOOR, LIVE DATA, no silent gap: every plan of package_fact has its row in every plan table, its whole interop matrix, its file_chart row and its rank; package_plan_rows_missing230() is EMPTY',
  not exists (select 1 from public.package_plan_rows_missing230())
union all select 13, 'E230 ADD DOOR, LIVE DATA: every closed plan list (a CHECK constraint naming at least four sold plans) names every sold plan; package_closed_lists_missing230() is EMPTY',
  not exists (select 1 from public.package_closed_lists_missing230())
union all select 14, 'E230 ADD DOOR, LIVE DATA: the chart of Premium, Max and every plan the door added equals what every table enforces; package_plan_drift230() is EMPTY',
  not exists (select 1 from public.package_plan_drift230())
union all select 15, 'E230 ADD DOOR, LIVE DATA: price order = rank order, in the rank list (plan_rank227) and in the catalog (plan_catalog.rank), for every pair of sold plans',
  not exists (select 1 from public.package_fact a join public.package_fact b on a.price_gbp_month < b.price_gbp_month
                join public.plan_catalog ca on ca.plan = a.plan join public.plan_catalog cb on cb.plan = b.plan
               where public.plan_rank227(a.plan) >= public.plan_rank227(b.plan) or ca.rank >= cb.rank)
union all select 16, 'E230 ADD DOOR: a DRY RUN of the add door writes nothing (the number of plans and of ledger lines is the same afterwards) and answers dry_run',
  (select (x.r ->> 'dry_run')::boolean and (select count(*) from public.package_fact) = x.nf and (select count(*) from public.org_system_ledger225) = x.nl
     from (select (select count(*) from public.package_fact) as nf, (select count(*) from public.org_system_ledger225) as nl,
                  public.package_plan_add230('check_e230_dry', 'business_premium', 'CHECK dry', 10, (select max(price_gbp_month) + 1 from public.package_fact), 2000000, 1000, 100, 2000000, 1000000,
                                             'CHECK_E230 dry run only, writes nothing', false) as r) x)
union all select 17, 'E230 ADD DOOR: every plan the door added is one line on the governance chain with SHA-256 AND SHA-512 (none yet is fine) and the DDL guard of the fixed lists is armed (or event triggers are not allowed here)',
  not exists (select 1 from public.org_system_ledger225 l where l.kind = 'package.plan.add' and (coalesce(l.payload ->> 'sha256', '') !~ '^[0-9a-f]{64}$' or coalesce(l.payload ->> 'sha512', '') !~ '^[0-9a-f]{128}$'))
  and (exists (select 1 from pg_event_trigger where evtname = 'package_plan_guard230') or not exists (select 1 from pg_event_trigger where evtname = 'plan_limits_guard229'))
union all select 18, 'E230 SUPPORT RULE IS DATA: package_support_hours230 exists, row level security on and forced, its three walls ENABLE ALWAYS, no client role can read it, the service role can only read it, and every package of the chart has a row',
  to_regclass('public.package_support_hours230') is not null
  and (select relrowsecurity and relforcerowsecurity from pg_class where oid = to_regclass('public.package_support_hours230'))
  and (select count(*) = 3 from pg_trigger g where g.tgrelid = to_regclass('public.package_support_hours230') and g.tgname in ('psh230_guard', 'psh230_trunc', 'psh230_ledger') and g.tgenabled = 'A')
  and not has_table_privilege('anon', 'public.package_support_hours230', 'select') and not has_table_privilege('authenticated', 'public.package_support_hours230', 'select')
  and not has_table_privilege('service_role', 'public.package_support_hours230', 'insert,update,delete')
  and not exists (select 1 from public.package_fact f where not exists (select 1 from public.package_support_hours230 s where s.plan = f.plan))
  and not exists (select 1 from public.package_support_unqueueable230())
union all select 19, 'E230 LIVE DATA, the support ladder: a package that costs more never answers slower than a package that costs less (census EMPTY)',
  to_regprocedure('public.package_support_ladder230()') is not null and not exists (select 1 from public.package_support_ladder230())
union all select 20, 'E230 enqueue_founder_reply reads its hours and its contract plans from data (package_support_hours230, workspace_plans.active) and names no plan; one ledger line with SHA-256 AND SHA-512 recorded the edit',
  case when to_regprocedure('public.enqueue_founder_reply(uuid,text,text,uuid,timestamptz)') is null then true
       else coalesce((select p.prosrc like '%package_support_hours230%' and p.prosrc not like '%business_max%' and p.prosrc not like '%when ''pro'' then 48%'
                      from pg_proc p where p.oid = 'public.enqueue_founder_reply(uuid,text,text,uuid,timestamptz)'::regprocedure), false)
            and exists (select 1 from public.org_system_ledger225 l where l.kind = 'plan.function' and l.subject = 'enqueue_founder_reply' and l.payload ->> 'op' = 'support_from_data'
                        and (l.payload ->> 'sha256') ~ '^[0-9a-f]{64}$' and (l.payload ->> 'sha512') ~ '^[0-9a-f]{128}$') end
union all select 21, 'E230 the support door: package_support_set230 is service role only, and a dry run that would make the dearest package slower than a cheaper one is refused as data and writes nothing',
  not has_function_privilege('anon', 'public.package_support_set230(text,integer,text,boolean)', 'execute') and not has_function_privilege('authenticated', 'public.package_support_set230(text,integer,text,boolean)', 'execute')
  and has_function_privilege('service_role', 'public.package_support_set230(text,integer,text,boolean)', 'execute')
  and ((select public.package_support_set230(f.plan, 168, 'CHECK_E230 dry run only, writes nothing', false) from public.package_fact f order by f.price_gbp_month desc limit 1) ->> 'applied')::boolean is false
union all select 22, 'E230 ENTITLEMENT SUMMARY: package_entitlements230 answers every package of the chart with its own numbers and support hours (service role only), and nothing for an unknown plan',
  to_regprocedure('public.package_entitlements230(text)') is not null
  and not has_function_privilege('anon', 'public.package_entitlements230(text)', 'execute') and not has_function_privilege('authenticated', 'public.package_entitlements230(text)', 'execute')
  and not exists (select 1 from public.package_fact f where public.package_entitlements230(f.plan) is null
                    or (public.package_entitlements230(f.plan) ->> 'storage_gb')::numeric is distinct from f.storage_gb
                    or (public.package_entitlements230(f.plan) ->> 'support_hours') is null)
  and public.package_entitlements230('check_e230_no_such_plan') is null
) t order by n;
