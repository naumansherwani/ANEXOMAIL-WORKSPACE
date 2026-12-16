
-- CHECK E245: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E245 the level rule is exact (70 / 85 / 100 percent, unknown inputs)' as item,
  public.transfer_level245(69, 100) = 'ok' and public.transfer_level245(70, 100) = '70' and public.transfer_level245(84, 100) = '70' and public.transfer_level245(85, 100) = '85'
  and public.transfer_level245(99, 100) = '85' and public.transfer_level245(100, 100) = '100' and public.transfer_level245(5, 0) = 'unknown' as ok
union all select 2, 'E245 every package pool comes from his table (package_fact.pool_gb, decimal GB of the card)',
  not exists (select 1 from public.package_fact f where public.transfer_pool_bytes245(f.plan) is distinct from f.pool_gb::bigint * 1000000000)
union all select 3, 'E245 the meter table is walled: forced RLS, RESTRICTIVE deny for clients, no client right',
  (select relrowsecurity and relforcerowsecurity from pg_class where oid = 'public.transfer_meter245'::regclass)
  and exists (select 1 from pg_policies where tablename = 'transfer_meter245' and policyname = 'transfer_meter245_deny_clients' and permissive = 'RESTRICTIVE')
  and not has_table_privilege('authenticated', 'public.transfer_meter245', 'select') and not has_table_privilege('anon', 'public.transfer_meter245', 'select')
union all select 4, 'E245 the walls (counters only grow, alerts once, no delete, no truncate) are ENABLE ALWAYS',
  (select count(*) from pg_trigger where tgrelid = 'public.transfer_meter245'::regclass and tgname in ('transfer_meter_wall245', 'transfer_meter_truncate245') and tgenabled = 'A') = 2
union all select 5, 'E245 outbound mail and its attachments are metered (triggers ENABLE ALWAYS on mail_messages and mail_attachments)',
  (select count(*) from pg_trigger where tgname in ('transfer_mail_meter245', 'transfer_attach_meter245') and tgenabled = 'A') = 2
union all select 6, 'E245 the download door (mail_attach_resolve) meters every successful answer and may write (volatile)',
  position('transfer_download245' in pg_get_functiondef('public.mail_attach_resolve(uuid,uuid)'::regprocedure)) > 0
  and (select provolatile from pg_proc where oid = 'public.mail_attach_resolve(uuid,uuid)'::regprocedure) = 'v'
union all select 7, 'E245 no client role may run any E245 door (only the service role)',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['public.transfer_add245(uuid,text,bigint)', 'public.transfer_state245(uuid)', 'public.transfer_download245(uuid,bigint)',
              'public.transfer_drift245()', 'public.transfer_audit245()', 'public.mail_attach_resolve(uuid,uuid)']) f where has_function_privilege(r, f, 'execute'))
  and has_function_privilege('service_role', 'public.transfer_state245(uuid)', 'execute')
union all select 8, 'E245 the drift census is empty (every passed level has its alert stamp)',
  not exists (select 1 from public.transfer_drift245())
union all select 9, 'E245 the self-audit invariant holds',
  public.transfer_audit245()
union all select 10, 'E245 the DDL guard exists and is armed (both event triggers)',
  (select count(*) from pg_event_trigger e where e.evtname in ('transfer_guard245', 'transfer_guard245_drop') and e.evtenabled <> 'D') = 2
union all select 11, 'E245 the install line and the download door edit are on the E225 ledger',
  exists (select 1 from public.org_system_ledger225 where kind = 'sql.install' and subject = 'E245')
  and exists (select 1 from public.org_system_ledger225 where kind = 'sql.edit' and subject = 'mail_attach_resolve' and payload->>'by' = 'E245')
union all select 12, 'E245 every E245 function has its search_path pinned (the E65 rule)',
  not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^transfer_.*245$'
               and not exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) c where c like 'search_path=%'))
union all select 14, 'E245 the live alert list takes every transfer word (email set, severity known; a rolled-back probe)',
  coalesce(public.transfer_alert_writable245(), true)
union all select 13, 'E245 info: companies metered this month (numbers only)',
  (select count(*) >= 0 from public.transfer_meter245 where month = date_trunc('month', now())::date)
) x order by n;
select level, count(*) as companies from (
  select public.transfer_level245(t.mail_out_bytes + t.download_bytes, p.pool_bytes) as level
    from public.transfer_meter245 t cross join lateral public.transfer_pool_of_org245(t.org_id) p
   where t.month = date_trunc('month', now())::date) x group by level order by level;
