
-- CHECK_E278: the K series database half (K8 role changes kind, K9 no MFA signal). Every row must say OK.
select 1 as n, 'E278 member.role and refused:member.role are the kind role_changes' as what,
  case when public.org_export_kind231('member.role') = 'role_changes' and public.org_export_kind231('refused:member.role') = 'role_changes' then 'OK' else 'FAIL' end as result
union all select 2, 'E278 the old kinds are unchanged (member.revoke, policy, session, break glass, mailbox, export, staff, scan, other)',
  case when public.org_export_kind231('member.revoke') = 'member_revokes' and public.org_export_kind231('policy.enable') = 'policy_changes'
        and public.org_export_kind231('session.kill') = 'session_kills' and public.org_export_kind231('break_glass.grant') = 'break_glass'
        and public.org_export_kind231('mailbox.create') = 'mailboxes' and public.org_export_kind231('export.make') = 'exports'
        and public.org_export_kind231('staff.access:billing') = 'staff_access' and public.org_export_kind231('risk.scan') = 'scans'
        and public.org_export_kind231('member.roles') = 'other' then 'OK' else 'FAIL' end
union all select 3, 'E278 the export filter accepts role_changes and still refuses an unknown word',
  case when not (public.org_export_filter231('{"kinds":["role_changes"]}'::jsonb) ? 'error') and (public.org_export_filter231('{"kinds":["roles"]}'::jsonb) ? 'error') then 'OK' else 'FAIL' end
union all select 4, 'E278 the risk scan opens no admin_no_mfa alert and keeps impossible travel, dormant admin and its forbidden refusal',
  case when position('admin_no_mfa' in pg_get_functiondef('public.org_risk_scan224(uuid, uuid, text)'::regprocedure)) = 0
        and position('impossible_travel' in pg_get_functiondef('public.org_risk_scan224(uuid, uuid, text)'::regprocedure)) > 0
        and position('dormant_admin' in pg_get_functiondef('public.org_risk_scan224(uuid, uuid, text)'::regprocedure)) > 0
        and position('not exists (select 1 from public.org_anomalies a' in pg_get_functiondef('public.org_risk_scan224(uuid, uuid, text)'::regprocedure)) > 0
        and position('forbidden' in pg_get_functiondef('public.org_risk_scan224(uuid, uuid, text)'::regprocedure)) > 0 then 'OK' else 'FAIL' end
union all select 5, 'E278 the risk scan is still SECURITY DEFINER with a pinned search_path and only the service role runs it',
  case when (select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')
                and not has_function_privilege('anon', p.oid, 'execute') and not has_function_privilege('authenticated', p.oid, 'execute') and has_function_privilege('service_role', p.oid, 'execute')
               from pg_proc p where p.oid = 'public.org_risk_scan224(uuid, uuid, text)'::regprocedure) then 'OK' else 'FAIL' end
union all select 6, 'E278 no open admin_no_mfa alert is left (cleared, never deleted)',
  case when not exists (select 1 from public.org_anomalies where kind = 'admin_no_mfa' and state = 'open') then 'OK' else 'FAIL' end
union all select 7, 'E278 parity with the screen closed list (src/lib/org-ledger-pure.ts)',
  case when (public.org_k_parity278() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 8, 'E278 drift census is EMPTY',
  case when not exists (select 1 from public.org_k_drift278()) then 'OK' else 'FAIL' end
union all select 9, 'E278 kind, filter, parity and the clear door: no client role and not the service role can run them; the drift census only the service role',
  case when (select bool_and(not has_function_privilege('anon', p.oid, 'execute') and not has_function_privilege('authenticated', p.oid, 'execute') and not has_function_privilege('service_role', p.oid, 'execute'))
               from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('org_export_kind231', 'org_export_filter231', 'org_k9_clear278', 'org_k9_clear_preview278', 'org_k_parity278'))
        and (select has_function_privilege('service_role', p.oid, 'execute') and not has_function_privilege('authenticated', p.oid, 'execute') from pg_proc p where p.oid = 'public.org_k_drift278()'::regprocedure)
       then 'OK' else 'FAIL' end
union all select 10, 'E278 every E278 function has its search_path pinned',
  case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like '%278'
                          and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else 'FAIL' end
union all select 11, 'E278 DDL guard is armed (or the database owner may not create event triggers: info)',
  case when exists (select 1 from pg_event_trigger where evtname = 'org_k_guard278' and evtenabled <> 'D') and exists (select 1 from pg_event_trigger where evtname = 'org_k_guard278_drop' and evtenabled <> 'D') then 'OK' else 'FAIL' end
union all select 12, 'E278 the install line is on the E225 system ledger',
  case when to_regclass('public.org_system_ledger225') is null then 'OK'
       when exists (select 1 from public.org_system_ledger225 where kind = 'install.e278') then 'OK' else 'FAIL' end
union all select 13, 'E278 evidence vault: append-only walls ENABLE ALWAYS, forced row level security, a RESTRICTIVE deny for client roles, no client right',
  case when (select count(*) from pg_trigger t where t.tgrelid = 'public.org_k9_cleared278'::regclass and not t.tgisinternal and t.tgenabled = 'A') = 3
        and exists (select 1 from pg_class c where c.oid = 'public.org_k9_cleared278'::regclass and c.relrowsecurity and c.relforcerowsecurity)
        and exists (select 1 from pg_policy p where p.polrelid = 'public.org_k9_cleared278'::regclass and not p.polpermissive)
        and not has_table_privilege('anon', 'public.org_k9_cleared278', 'select') and not has_table_privilege('authenticated', 'public.org_k9_cleared278', 'select')
        and not has_table_privilege('service_role', 'public.org_k9_cleared278', 'insert') and not has_table_privilege('service_role', 'public.org_k9_cleared278', 'delete') then 'OK' else 'FAIL' end
union all select 14, 'E278 evidence chain verifies (SHA-256 AND SHA-512, per company) and stores no address',
  case when (public.org_k9_cleared_verify278() ->> 'ok')::boolean
        and not exists (select 1 from public.org_k9_cleared278 c where c.email_sha256 !~ '^[0-9a-f]{64}$' or c.detail_sha256 !~ '^[0-9a-f]{64}$') then 'OK' else 'FAIL' end
union all select 15, 'E278 every alert cleared by E278 has its evidence row and its company chain line, and the company chain still verifies',
  case when not exists (select 1 from public.org_k9_cleared278 v left join public.org_anomalies a on a.id = v.alert_id where a.id is null or a.state <> 'cleared' or a.kind <> 'admin_no_mfa')
        and not exists (select 1 from public.org_k9_cleared278 v where not exists (select 1 from public.org_audit_chain c where c.org_id is not distinct from v.org_id and c.seq = v.chain_seq and c.action = 'alerts.cleared:admin_no_mfa'))
        and not exists (select 1 from (select distinct org_id from public.org_k9_cleared278) o, lateral public.org_chain_verify(o.org_id) x where not x.ok) then 'OK' else 'FAIL' end
union all select 16, 'E278 the DDL guard also watches ALTER TABLE (the vault walls cannot be switched off quietly)',
  case when exists (select 1 from pg_event_trigger where evtname = 'org_k_guard278' and 'ALTER TABLE' = any (evttags)) then 'OK' else 'FAIL' end
order by 1;
