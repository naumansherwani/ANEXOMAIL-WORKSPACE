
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
) t order by n;
