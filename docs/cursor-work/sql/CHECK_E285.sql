
-- CHECK E285 - the clean founder mailbox (folders, Reports, rules, bulk, undo, record). Reads only.
select item, case when ok then 'OK' else 'FAIL' end as result from (
select 1 as n, 'E285 the folder list is Inbox to Trash, then Reports last, Quarantine and Vault under Protected' as item,
       (select string_agg(key, ',' order by sort_order) from public.fmail_views285) = 'inbox,starred,snoozed,sent,drafts,important,scheduled,all,spam,trash,reports,quarantine,vault' as ok
union all select 2, 'E285 there is no Purchases and no Manage subscriptions folder', not exists (select 1 from public.fmail_views285 where label ~* '(purchase|subscription)')
union all select 3, 'E285 every mailbox has a Reports folder, and a new mailbox gets one by itself', not exists (select 1 from public.fmail_mailboxes b where not exists (select 1 from public.fmail_folders f where f.mailbox_id = b.id and f.kind = 'reports'))
       and exists (select 1 from pg_trigger where tgname = 'fmail_mailboxes_reports285' and tgenabled <> 'D')
union all select 4, 'E285 filing rule: a machine report goes to Reports, a person rule wins, Quarantine is never overruled', public.fmail_route285('inbox', null, true) = 'reports' and public.fmail_route285('inbox', null, false) = 'inbox'
       and public.fmail_route285('inbox', 'inbox', true) = 'inbox' and public.fmail_route285('inbox', 'block', false) = 'trash' and public.fmail_route285('quarantine', 'inbox', false) = 'quarantine' and public.fmail_route285('spam', 'inbox', false) = 'spam'
union all select 5, 'E285 every older folder shows exactly what it showed before (grid and live mail)', not exists (select 1 from public.fmail_parity285() where n <> 0)
union all select 6, 'E285 no size, count or folder limit exists for the founder', (public.fmail_unlimited285() ->> 'unlimited')::boolean
union all select 7, 'E285 the folder record verifies, SHA-256 and SHA-512', (public.fmail_folder_verify285() ->> 'ok')::boolean
union all select 8, 'E285 all twelve walls are ENABLE ALWAYS', (select count(*) from pg_trigger where tgname ~ '^fmail_[a-z_]*285_(wall|trunc)$' and tgenabled = 'A') = 12
union all select 9, 'E285 forced row security and a deny policy on all six tables', (select count(*) from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname ~ '^fmail_[a-z_]*285$' and c.relrowsecurity and c.relforcerowsecurity
       and exists (select 1 from pg_policy p where p.polrelid = c.oid and not p.polpermissive)) = 6
union all select 10, 'E285 no client role may read a table or run a door', not exists (select 1 from pg_proc p, pg_roles r where p.pronamespace = 'public'::regnamespace and p.proname ~ '^fmail_[a-z_]*285$' and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'execute'))
       and not exists (select 1 from pg_class c, pg_roles r where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname ~ '^fmail_[a-z_]*285$' and r.rolname in ('anon', 'authenticated', 'service_role') and has_table_privilege(r.oid, c.oid, 'select'))
union all select 11, 'E285 the engine may run its doors', not exists (select 1 from unnest(array['public.fmail_deliver285(jsonb,jsonb)', 'public.fmail_views_state285(uuid)', 'public.fmail_bulk285(uuid,uuid,text,uuid[],text,text,timestamptz)', 'public.fmail_undo285(uuid,uuid,uuid)']) d
       where not has_function_privilege('service_role', d, 'execute'))
union all select 12, 'E285 the guard is armed (or this role may not have one)', (select count(*) from pg_event_trigger where evtname in ('fmail_ddl285', 'fmail_ddl285_drop') and evtenabled = 'A') = 2 or not (select rolsuper from pg_roles where rolname = current_user)
union all select 13, 'E285 the drift census is empty', not exists (select 1 from public.fmail_drift285())
union all select 14, 'E285 the older door audit (E179) is still clean', not exists (select 1 from public.fmail_door_audit179())
union all select 15, 'E285 every founder mailbox has its install line', not exists (select 1 from public.fmail_mailboxes b where not exists (select 1 from public.fmail_folder_ledger285 l where l.mailbox_id = b.id and l.act = 'install'))
) t order by n;
select 'E285 info: what the older door audit (E179) names (empty when clean): ' || coalesce((select string_agg(door || ' = ' || volatility || ', ' || why, '; ') from public.fmail_door_audit179()), 'none'), 'OK';
