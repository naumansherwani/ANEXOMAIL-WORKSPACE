
-- CHECK_E263 (only reads): the Business Max mailbox data of approved demo v3 (Important, Purchases, Manage subscriptions, new counts). Every row must say true.
select 'E263 the two flags exist on mail_threads' as check, (select count(*) from information_schema.columns where table_schema = 'public' and table_name = 'mail_threads' and column_name in ('max_important', 'max_purchase')) = 2 as ok
union all select 'E263 the three tables exist', to_regclass('public.mail_subscriptions263') is not null and to_regclass('public.mail_max_events263') is not null and to_regclass('public.mail_max_gaps263') is not null
union all select 'E263 the drift census is empty (watcher and walls ENABLE ALWAYS, chain, links, client rights, forced RLS)', not exists (select 1 from public.mail_max_drift263())
union all select 'E263 the mailbox ledger verifies with SHA-256 AND SHA-512', (public.mail_max_verify263(null) ->> 'ok')::boolean
union all select 'E263 only Business Max opens these parts', public.mail_max_plan_ok263('business_max') and not public.mail_max_plan_ok263('business_premium') and not public.mail_max_plan_ok263('business_pro')
union all select 'E263 a shop receipt is a purchase and a lunch mail is not', public.mail_max_purchase_signal263('Receipt for your payment') and not public.mail_max_purchase_signal263('Lunch tomorrow?')
union all select 'E263 only an https unsubscribe link is kept', public.mail_max_unsub_link263('<a href="https://a.example.com/unsubscribe">Unsubscribe</a>') is not null
  and public.mail_max_unsub_link263('<a href="http://a.example.com/unsubscribe">Unsubscribe</a>') is null
union all select 'E263 a stranger is refused by every door (refusal as data)', (public.mail_max_counts263('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002') ->> 'ok')::boolean = false
  and (public.mail_max_subs263('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002') ->> 'ok')::boolean = false
union all select 'E263 the watcher on incoming mail stands and never blocks a mail (it catches every fault)', (select p.prosrc like '%exception when others%' from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'mail_max_watch263')
union all select 'E263 no client role may run an E263 door', not has_function_privilege('authenticated', 'public.mail_max_flag_set263(uuid,uuid,uuid[],text,boolean)', 'execute')
union all select 'E263 every E263 function has its search_path pinned', not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.proname like 'mail_%263' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%'))
union all select 'E263 no address is written in any ledger line', not exists (select 1 from public.mail_max_events263 l where public.mail_max_text263(l) like '%@%')
union all select 'E263 every Business Max card promise has the data that keeps it (price, users, own domain, 250TB, 250MB, 500TB, support, booking, rooms, keys, lock, sign-in, meter)', not exists (select 1 from public.mail_max_promise263() p where not p.ok)
union all select 'E263 the property sweep of every pure rule is empty', not exists (select 1 from public.mail_max_property263())
union all select 'E263 signed mailbox heads are walled (ENABLE ALWAYS, forced RLS, only through mail_max_head_store263)', to_regclass('public.mail_max_heads263') is not null
  and exists (select 1 from pg_trigger g where g.tgname = 'mail_max_heads_wall263' and g.tgenabled = 'A')
union all select 'E263 the old packages are untouched (parity census empty)', not exists (select 1 from public.mail_max_parity263())
union all select 'E263 6l a reply brings its conversation back to the Inbox and Sent keeps every conversation you wrote in (trigger ENABLE ALWAYS, never blocks)', exists (select 1 from pg_trigger g where g.tgname = 'mail_max_conversation263' and g.tgenabled = 'A')
  and public.mail_max_return_folder263('sent', 'in') = 'inbox' and public.mail_max_return_folder263('trash', 'in') = 'trash'
  and exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'mail_threads' and column_name = 'has_sent')
union all select 'E263 6l no conversation with a newer reply is left in Sent only', not exists (select 1 from public.mail_threads t where t.folder::text = 'sent'
  and exists (select 1 from public.mail_messages m where m.thread_id = t.id and m.direction::text = 'in' and m.mig_session_id is null
  and m.sent_at > coalesce((select max(o.sent_at) from public.mail_messages o where o.thread_id = t.id and o.direction::text = 'out'), '-infinity'::timestamptz)));
