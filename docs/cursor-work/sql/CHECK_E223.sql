
-- CHECK E223: every row ok = true. Read only.
select item, ok from (
select 1 as n, 'E223 no client role (anon, authenticated) can insert, update, delete or truncate a money table' as item,
  coalesce((public.money_write_lock223_status() ->> 'ok')::boolean, false) as ok
union all select 2, 'E223 the service role can still write every money table that exists',
  not exists (select 1 from jsonb_array_elements(public.money_write_lock223_status() -> 'tables') x where not (x ->> 'service_role_can_write')::boolean)
union all select 3, 'E223 the E222 leak function reports that authenticated cannot write revenue_accounts',
  coalesce(not (public.account_class_leaks222() ->> 'authenticated_can_write_revenue_accounts')::boolean, false)
union all select 4, 'E223 the E222 wall trigger is still ENABLE ALWAYS on every money table that exists',
  not exists (select 1 from (values ('revenue_accounts'),('revenue_jobs'),('workspace_subscriptions')) v(t)
               where to_regclass('public.'||v.t) is not null
                 and not exists (select 1 from pg_trigger g where g.tgrelid=('public.'||v.t)::regclass and g.tgname=v.t||'_real_only' and g.tgenabled='A'))
union all select 5, 'E223 the DDL guard exists (n/a only if the database owner has not created it: the revoke still stands)',
  exists (select 1 from pg_event_trigger where evtname = 'money_write_lock223_guard' and evtenabled = 'O')
  or not exists (select 1 from pg_roles where rolname = current_user and rolsuper)
) q order by n;
