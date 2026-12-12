
-- CHECK E231: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E231 the export table exists, is append-only (update, delete and truncate are refused by triggers that are ENABLE ALWAYS), has forced row level security, and no client role has any right on it' as item,
  to_regclass('public.org_exports231') is not null
  and (select count(*) from pg_trigger g where g.tgrelid = 'public.org_exports231'::regclass and g.tgname in ('org_exports_no_change231', 'org_exports_no_truncate231') and g.tgenabled = 'A') = 2
  and (select c.relrowsecurity and c.relforcerowsecurity from pg_class c where c.oid = 'public.org_exports231'::regclass)
  and not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate']) pr where has_table_privilege(r, 'public.org_exports231', pr))
  and not has_table_privilege('service_role', 'public.org_exports231', 'update') and not has_table_privilege('service_role', 'public.org_exports231', 'delete') as ok
union all select 2, 'E231 a RESTRICTIVE policy denies the client roles on the export table, so a later permissive policy can not open it',
  exists (select 1 from pg_policies p where p.schemaname = 'public' and p.tablename = 'org_exports231' and p.policyname = 'org_exports231_deny_clients' and p.permissive = 'RESTRICTIVE')
union all select 3, 'E231 the two doors exist, are security definer, pin their search_path, and only the service role can run them; the helpers can be run by nobody from outside',
  (select count(*) = 2 and bool_and(p.prosecdef and p.proconfig is not null and exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%')
          and not has_function_privilege('anon', p.oid, 'execute') and not has_function_privilege('authenticated', p.oid, 'execute') and has_function_privilege('service_role', p.oid, 'execute'))
     from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('org_export_make231', 'org_export_fetch231'))
  and (select count(*) = 4 and bool_and(not has_function_privilege('anon', p.oid, 'execute') and not has_function_privilege('authenticated', p.oid, 'execute') and not has_function_privilege('service_role', p.oid, 'execute'))
     from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('org_export_kind231', 'org_export_filter231', 'org_export_rows231', 'org_export_text231'))
union all select 4, 'E231 the revoke door keeps the REFUSED line (the live body of org_member_revoke224 writes refused:member.revoke) and still answers revoke_burst',
  (select p.prosrc like '%refused:member.revoke%' and p.prosrc like '%revoke_burst%' from pg_proc p where p.proname = 'org_member_revoke224' and p.pronamespace = 'public'::regnamespace)
union all select 5, 'E231 the filter is a closed list: an unknown kind, an unknown result, a bad day and an over long search are refused, and a good filter is normalised',
  (public.org_export_filter231('{"kinds":["nope"]}'::jsonb) ? 'error') and (public.org_export_filter231('{"result":"maybe"}'::jsonb) ? 'error') and (public.org_export_filter231('{"from":"not a day"}'::jsonb) ? 'error')
  and (public.org_export_filter231(jsonb_build_object('q', repeat('a', 201))) ? 'error') and not (public.org_export_filter231('{"kinds":["break_glass"],"result":"ok"}'::jsonb) ? 'error')
union all select 6, 'E231 the line kinds are the words of the screen (parity with the actions the doors write today)',
  public.org_export_kind231('member.revoke') = 'member_revokes' and public.org_export_kind231('refused:member.revoke') = 'member_revokes' and public.org_export_kind231('policy.enable') = 'policy_changes'
  and public.org_export_kind231('session.kill') = 'session_kills' and public.org_export_kind231('break_glass.grant') = 'break_glass' and public.org_export_kind231('mailbox.create') = 'mailboxes'
  and public.org_export_kind231('export.make') = 'exports' and public.org_export_kind231('staff.access:billing') = 'staff_access' and public.org_export_kind231('risk.scan') = 'scans' and public.org_export_kind231('anything.else') = 'other'
union all select 7, 'E231 no export on the live data has drifted: every export still gives its SHA-256 AND SHA-512 from the chain (the census is empty)',
  not exists (select 1 from public.org_export_drift231())
union all select 8, 'E231 the DDL guard is armed (an old export body, an old revoke body or a drop is refused), or the owner could not create event triggers here and the table walls stand',
  exists (select 1 from pg_event_trigger where evtname = 'org_export_guard231') and exists (select 1 from pg_event_trigger where evtname = 'org_export_guard231_drop')
union all select 9, 'E231 the export door writes a chain line and keeps the burst limit and the hash check (SHA-256 AND SHA-512) in its live text',
  (select p.prosrc like '%org_chain_append%' and p.prosrc like '%export_burst%' and p.prosrc like '%sha512%' from pg_proc p where p.proname = 'org_export_make231' and p.pronamespace = 'public'::regnamespace)
  and (select p.prosrc like '%export_changed%' and p.prosrc like '%sha512%' from pg_proc p where p.proname = 'org_export_fetch231' and p.pronamespace = 'public'::regnamespace)
union all select 10, 'E231 the system ledger (E225) carries the install line of the export doors and the double chain still verifies, or E225 is not installed here',
  to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null
  or (exists (select 1 from public.org_system_ledger225 l where l.kind = 'org.export.install') and coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false))
union all select 11, 'E231 the kill switch helper answers on THIS database (the live shape broke it once: column s.value), names no column of org_switches, and the table has key and value',
  (select public.org_writes_ok224('00000000-0000-0000-0000-000000000001'::uuid)) is not null
  and (select p.prosrc not like '%s.value%' and p.prosrc like '%to_jsonb(s)%' from pg_proc p where p.proname = 'org_writes_ok224' and p.pronamespace = 'public'::regnamespace)
  and (select count(*) = 2 from information_schema.columns where table_schema = 'public' and table_name = 'org_switches' and column_name in ('key', 'value'))
) q order by n;
