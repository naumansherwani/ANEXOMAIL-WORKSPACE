
-- CHECK_E271: mail retention window and read receipts (24 Dec 2026). Every row must say OK.
select 'E271 pure rules: window 30 = 30, 0 and broken keep forever' as check_name,
       case when public.mail_retention_days271('30') = 30 and public.mail_retention_days271('0') is null and public.mail_retention_days271('x') is null then 'OK' else 'FAIL' end as result
union all select 'E271 a receipt goes only to the sender and only when on',
       case when public.mail_receipt_allowed271('true','a@b.com','a@b.com') and not public.mail_receipt_allowed271('true','x@y.com','a@b.com') and not public.mail_receipt_allowed271('false','a@b.com','a@b.com') then 'OK' else 'FAIL' end
union all select 'E271 both line tables have forced RLS',
       case when (select count(*) from pg_class where relname in ('mail_receipts271','mail_retention_runs271') and relrowsecurity and relforcerowsecurity) = 2 then 'OK' else 'FAIL' end
union all select 'E271 RESTRICTIVE deny for client roles on both tables',
       case when (select count(*) from pg_policies where tablename in ('mail_receipts271','mail_retention_runs271') and permissive = 'RESTRICTIVE') = 2 then 'OK' else 'FAIL' end
union all select 'E271 walls ENABLE ALWAYS (row and truncate, both tables)',
       case when (select count(*) from pg_trigger g join pg_class c on c.oid = g.tgrelid where c.relname in ('mail_receipts271','mail_retention_runs271') and g.tgname like '%271_%' and g.tgenabled = 'A') = 4 then 'OK' else 'FAIL' end
union all select 'E271 no client role may run an E271 function',
       case when not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public'
              and (p.proname like 'mail\_%271' escape '\' or p.proname like 'mail\_e271\_%' escape '\')
              and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))) then 'OK' else 'FAIL' end
union all select 'E271 drift census is EMPTY',
       case when not exists (select 1 from public.mail_e271_drift()) then 'OK' else 'FAIL' end
union all select 'E271 retention dry run moves nothing and answers',
       case when (public.mail_retention_sweep271(false) ->> 'ok')::boolean and not (public.mail_retention_sweep271(false) ->> 'applied')::boolean then 'OK' else 'FAIL' end
union all select 'E271 every company receipt chain verifies (SHA-256 and SHA-512)',
       case when not exists (select 1 from (select distinct org_id from public.mail_receipts271) o where not (public.mail_receipt_verify271(o.org_id) ->> 'ok')::boolean) then 'OK' else 'FAIL' end
union all select 'E271 search_path pinned on every E271 function',
       case when not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public'
              and (p.proname like 'mail\_%271' escape '\' or p.proname like 'mail\_e271\_%' escape '\') and p.proconfig is null) then 'OK' else 'FAIL' end
union all select 'E271 DDL guard armed (or the owner may not make it)',
       case when exists (select 1 from pg_event_trigger where evtname = 'mail_e271_guard') or not exists (select 1 from pg_event_trigger) then 'OK' else 'FAIL' end
union all select 'info E271 audit ' || public.mail_e271_audit()::text, 'OK';
