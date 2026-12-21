
-- CHECK_E255: the migrator (phase P) part 1 on the live database. Every row must say OK (info rows say info).
select 'the pure folder verdict: verified only when every message is accounted for' as check,
       case when public.movein_mig_verdict255(10, 8, 1, 1, 0, true, true) = 'verified' and public.movein_mig_verdict255(10, 8, 1, 0, 0, true, true) = 'gap_missing'
                 and public.movein_mig_verdict255(10, 9, 0, 0, 1, true, true) = 'failed_items' and public.movein_mig_verdict255(10, 10, 0, 0, 0, false, true) = 'chain_broken'
                 and public.movein_mig_verdict255(10, 9, 0, 1, 0, true, false) = 'too_large_review' and public.movein_mig_verdict255(null, 1, 0, 0, 0, true, true) = 'no_source_count'
            then 'OK' else 'FAIL' end as result
union all
select 'six tables with forced row level security and a RESTRICTIVE deny for clients',
       case when (select count(*) from pg_class c where c.oid in ('public.movein_mig_ledger255'::regclass, 'public.movein_mig_gaps255'::regclass, 'public.movein_mig_links255'::regclass,
                    'public.movein_mig_folders255'::regclass, 'public.movein_mig_tasks255'::regclass, 'public.movein_mig_heads255'::regclass) and c.relrowsecurity and c.relforcerowsecurity) = 6
             and (select count(*) from pg_policy p where p.polname like 'movein\_mig\_%255\_deny\_client' and not p.polpermissive) = 6
            then 'OK' else 'FAIL' end
union all
select 'no client role (anon, authenticated) holds a right on a table or may run an E255 function',
       case when not exists (select 1 from information_schema.role_table_grants g where g.table_name like 'movein\_mig\_%255' and g.grantee in ('anon', 'authenticated', 'PUBLIC'))
             and not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_mig\_%255'
                              and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')))
            then 'OK' else 'FAIL' end
union all
select 'the service role can not write the tables directly and can not run the inner writer',
       case when not exists (select 1 from information_schema.role_table_grants g where g.table_name like 'movein\_mig\_%255' and g.grantee = 'service_role' and g.privilege_type <> 'SELECT')
             and (not exists (select 1 from pg_roles where rolname = 'service_role') or not has_function_privilege('service_role', 'public.movein_mig_append255(uuid,text,text,jsonb)', 'execute'))
            then 'OK' else 'FAIL' end
union all
select 'twelve walls ENABLE ALWAYS (chain, gaps, links, folder counts, work rows, heads)',
       case when (select count(*) from pg_trigger t where t.tgenabled = 'A' and t.tgname in ('movein_mig_ledger_guard255', 'movein_mig_ledger_trunc255', 'movein_mig_gaps_guard255',
                    'movein_mig_gaps_trunc255', 'movein_mig_links255_guard', 'movein_mig_links255_trunc', 'movein_mig_folders255_guard', 'movein_mig_folders255_trunc',
                    'movein_mig_tasks255_guard', 'movein_mig_tasks255_trunc', 'movein_mig_heads_guard255', 'movein_mig_heads_trunc255')) = 12 then 'OK' else 'FAIL' end
union all
select 'the watcher on mig_sessions and the data-verified wall on movein_deals are ENABLE ALWAYS',
       case when exists (select 1 from pg_trigger t where t.tgrelid = 'public.mig_sessions'::regclass and t.tgname = 'movein_mig_watch255' and t.tgenabled = 'A')
             and exists (select 1 from pg_trigger t where t.tgrelid = 'public.movein_deals'::regclass and t.tgname = 'movein_mig_verified_wall255' and t.tgenabled = 'A')
            then 'OK' else 'FAIL' end
union all
select 'a move with no listed mailbox is never ready (the empty-list loophole of phase37 is closed)',
       case when not public.movein_mig_ready255(gen_random_uuid()) then 'OK' else 'FAIL' end
union all
select 'the move chain verifies with SHA-256 AND SHA-512', case when ((public.movein_mig_verify255(null)) ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all
select 'drift census EMPTY (no unverified move past data-verified, no copy of another organisation, no head that differs)',
       case when not exists (select 1 from public.movein_mig_drift255()) then 'OK' else 'FAIL' end
union all
select 'doors refuse as data (unknown move, bad staff reference, unknown copy)',
       case when public.movein_mig_mailbox_add255(gen_random_uuid(), gen_random_uuid(), 'x@example.invalid') ->> 'error' = 'not_found'
             and public.movein_mig_assign255(gen_random_uuid(), gen_random_uuid(), 'nobody', 'a reason long enough') ->> 'error' = 'bad_staff_ref'
             and public.movein_mig_folder_report255(gen_random_uuid(), 'INBOX', 1, 1) ->> 'error' = 'not_a_move'
             and public.movein_mig_board255(gen_random_uuid(), gen_random_uuid()) ->> 'error' = 'not_found'
            then 'OK' else 'FAIL' end
union all
select 'every E255 function has its search_path pinned',
       case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_mig\_%255'
                              and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else 'FAIL' end
union all
select 'the DDL guard is armed (event triggers movein_mig_guard255 and _drop)',
       case when (select count(*) from pg_event_trigger where evtname in ('movein_mig_guard255', 'movein_mig_guard255_drop') and evtenabled <> 'D') = 2 then 'OK' else 'FAIL' end
union all
select 'the self-audit holds', case when (select bool_and(a.ok) from public.movein_mig_audit255() a) then 'OK' else 'FAIL' end
union all
select 'the install line of E255 is on the E225 ledger with SHA-256 AND SHA-512',
       case when exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E255' and l.payload ? 'sha256' and l.payload ? 'sha512')
            then 'OK' else 'FAIL' end
union all
select 'info: listed mailboxes / copies tied / queue items / overdue',
       'info ' || (select string_agg(c.item || '=' || c.n, ', ') from public.movein_mig_counts255() c
                    where c.item in ('listed mailboxes', 'copies tied to a move', 'queue items', 'queue items overdue'));
