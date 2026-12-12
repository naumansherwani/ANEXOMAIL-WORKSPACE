
-- CHECK E232: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E232 the member history has the who columns (actor, actor_email, via, db_role) and the seal columns, a name is never kept without a door (table constraint), and the door name is a closed shape' as item,
  (select count(*) from information_schema.columns c where c.table_schema = 'public' and c.table_name = 'org_member_events224' and c.column_name in ('actor', 'actor_email', 'via', 'db_role', 'prev_seal', 'seal', 'seal512')) = 7
  and (select count(*) from pg_constraint k where k.conrelid = 'public.org_member_events224'::regclass and k.conname in ('org_member_events224_via_shape232', 'org_member_events224_actor_needs_via232', 'org_member_events224_seal_shape232')) = 3 as ok
union all select 2, 'E232 the history table is still walled: append-only triggers and the sealer are ENABLE ALWAYS, forced row level security, no client role has any right, the service role can not update or delete',
  (select count(*) from pg_trigger g where g.tgrelid = 'public.org_member_events224'::regclass and g.tgname in ('org_events_no_change224', 'org_events_no_truncate224', 'org_member_events_seal232') and g.tgenabled = 'A') = 3
  and (select c.relrowsecurity and c.relforcerowsecurity from pg_class c where c.oid = 'public.org_member_events224'::regclass)
  and not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate']) pr where has_table_privilege(r, 'public.org_member_events224', pr))
  and not has_table_privilege('service_role', 'public.org_member_events224', 'update') and not has_table_privilege('service_role', 'public.org_member_events224', 'delete')
union all select 3, 'E232 the writers of the setting can be run by nobody from outside (not even the service role), are security definer and pin their search_path',
  (select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname in ('org_actor_set232', 'org_actor_clear232', 'org_member_col_set232') and p.prosecdef
     and exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%')) = 3
  and not has_function_privilege('service_role', 'public.org_actor_set232(uuid, uuid, text)', 'execute') and not has_function_privilege('anon', 'public.org_actor_set232(uuid, uuid, text)', 'execute')
  and not has_function_privilege('authenticated', 'public.org_actor_clear232()', 'execute') and not has_function_privilege('service_role', 'public.org_member_col_set232(uuid, uuid, text, text)', 'execute')
union all select 4, 'E232 the pure decision: a good setting names its person, a setting of another organisation, a malformed one and an empty one name nobody',
  public.org_actor_pure232('11111111-1111-4111-8111-111111111111:22222222-2222-4222-8222-222222222222', '11111111-1111-4111-8111-111111111111') = '22222222-2222-4222-8222-222222222222'
  and public.org_actor_pure232('11111111-1111-4111-8111-111111111111:22222222-2222-4222-8222-222222222222', '33333333-3333-4333-8333-333333333333') is null
  and public.org_actor_pure232('x', '11111111-1111-4111-8111-111111111111') is null and public.org_actor_pure232('', '11111111-1111-4111-8111-111111111111') is null
union all select 5, 'E232 the live history trigger keeps who made the change, never blocks a people change, and is ENABLE ALWAYS on org_members',
  (select p.prosrc like '%org_actor_pure232%' and p.prosrc like '%the people change goes through%' and p.prosrc like '%actor_email%' from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'org_members_history224')
  and (select g.tgenabled = 'A' from pg_trigger g where g.tgrelid = 'public.org_members'::regclass and g.tgname = 'org_members_history224')
union all select 6, 'E232 the live revoke door names its actor before its people change and clears it after, and still keeps the refused line of E231 and the answer revoke_burst',
  (select p.prosrc like '%org_actor_set232(p_org, p_actor, ''org.members.revoke'')%' and p.prosrc like '%org_actor_clear232()%' and p.prosrc like '%refused:member.revoke%' and p.prosrc like '%revoke_burst%'
     and position('org_actor_set232' in p.prosrc) < position('set status = ''revoked''' in p.prosrc) and position('set status = ''revoked''' in p.prosrc) < position('org_actor_clear232' in p.prosrc)
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'org_member_revoke224')
union all select 7, 'E232 the role door exists for the service role only, is security definer, and keeps the kill switch, the owner protection, the insider brake, its actor and its chain line in its live text',
  (select p.prosecdef and p.prosrc like '%org_writes_ok224%' and p.prosrc like '%owner_protected%' and p.prosrc like '%admin_needs_owner%' and p.prosrc like '%role_burst%' and p.prosrc like '%org_actor_set232%'
     and p.prosrc like '%refused:member.role%' and p.prosrc like '%org_chain_append%' from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'org_member_role_set232')
  and has_function_privilege('service_role', 'public.org_member_role_set232(uuid, uuid, text, uuid, text, text)', 'execute')
  and not has_function_privilege('anon', 'public.org_member_role_set232(uuid, uuid, text, uuid, text, text)', 'execute') and not has_function_privilege('authenticated', 'public.org_member_role_set232(uuid, uuid, text, uuid, text, text)', 'execute')
union all select 8, 'E232 the role door refuses, as data, a role outside its list and a person who is not a member (called here with made-up ids; nothing is written)',
  (public.org_member_role_set232('11111111-1111-4111-8111-111111111111', '22222222-2222-4222-8222-222222222222', 'check', '33333333-3333-4333-8333-333333333333', 'owner', null) ->> 'error') in ('role_not_offered', 'org_writes_disabled')
  and (public.org_member_role_set232('11111111-1111-4111-8111-111111111111', '22222222-2222-4222-8222-222222222222', 'check', '33333333-3333-4333-8333-333333333333', 'member', null) ->> 'error') in ('not_a_member', 'org_writes_disabled')
union all select 9, 'E232 who-was-who and the timeline answer set_by, set_by_known and via beside every old key (asked for a made-up company: an empty, well-formed answer)',
  (public.org_members_as_of224('11111111-1111-4111-8111-111111111111', now()) ? 'members') and (public.org_members_as_of224('11111111-1111-4111-8111-111111111111', now()) ? 'complete')
  and (select p.prosrc like '%set_by_known%' and p.prosrc like '%''since''%' from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'org_members_as_of224')
  and (select p.prosrc like '%set_by_known%' from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'org_role_timeline224')
union all select 10, 'E232 on the LIVE data no history row names a person who never was a member of that company or a person without a door (the census is empty)',
  not exists (select 1 from public.org_actor_drift232())
union all select 11, 'E232 on the LIVE data the SHA-256 AND SHA-512 seal chain of the member history verifies for every company that has sealed rows (the seal census is empty)',
  not exists (select 1 from public.org_member_seal_drift232())
union all select 12, 'E232 the DDL guard is armed (an old history trigger, an old revoke door, an old role door or sealer, or a drop of the writers is refused), or the owner could not create event triggers here and the table walls stand',
  (select count(*) from pg_event_trigger t where t.evtname in ('org_actor_guard232', 'org_actor_guard232_drop') and t.evtenabled <> 'D') = 2
  or not exists (select 1 from pg_event_trigger t where t.evtname like 'org_actor_guard232%')
union all select 13, 'E232 the system ledger (E225) carries the install line of the running history trigger with SHA-256 AND SHA-512, or E225 is not installed here',
  public.org_actor_install_ok232()
) q order by n;
