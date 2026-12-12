
-- CHECK E233: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E233 a session row knows its sign-in session id (column sid, one row per session by a unique index)' as item,
  exists (select 1 from information_schema.columns c where c.table_schema = 'public' and c.table_name = 'account_sessions' and c.column_name = 'sid' and c.data_type = 'uuid')
  and exists (select 1 from pg_indexes i where i.schemaname = 'public' and i.indexname = 'account_sessions_sid_uq233' and i.indexdef ilike '%unique%') as ok
union all select 2, 'E233 no client role has ANY right on account_sessions (the look showed every right for anon and authenticated), and the service role can not truncate it',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) pr where has_table_privilege(r, 'public.account_sessions', pr))
  and not has_table_privilege('service_role', 'public.account_sessions', 'truncate') and has_table_privilege('service_role', 'public.account_sessions', 'update')
union all select 3, 'E233 account_sessions: row level security on, three RESTRICTIVE deny policies, the truncate wall is ENABLE ALWAYS',
  (select c.relrowsecurity from pg_class c where c.oid = 'public.account_sessions'::regclass)
  and (select count(*) from pg_policy p where p.polrelid = 'public.account_sessions'::regclass and p.polname in ('account_sessions_deny_ins233', 'account_sessions_deny_upd233', 'account_sessions_deny_del233') and not p.polpermissive) = 3
  and exists (select 1 from pg_trigger g where g.tgrelid = 'public.account_sessions'::regclass and g.tgname = 'account_sessions_no_truncate233' and g.tgenabled = 'A')
union all select 4, 'E233 the sign-in ledger is walled: forced row level security, both wall triggers ENABLE ALWAYS, no client right, the service role can only read and add',
  (select c.relrowsecurity and c.relforcerowsecurity from pg_class c where c.oid = 'public.signin_events233'::regclass)
  and (select count(*) from pg_trigger g where g.tgrelid = 'public.signin_events233'::regclass and g.tgname in ('signin_events_guard233', 'signin_events_no_truncate233') and g.tgenabled = 'A') = 2
  and not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate']) pr where has_table_privilege(r, 'public.signin_events233', pr))
  and not has_table_privilege('service_role', 'public.signin_events233', 'update') and not has_table_privilege('service_role', 'public.signin_events233', 'delete') and not has_table_privilege('service_role', 'public.signin_events233', 'truncate')
union all select 5, 'E233 the ledger carries SHA-256 AND SHA-512 (shape constraints on both hashes) and every chain on the LIVE data verifies',
  (select count(*) from pg_constraint k where k.conrelid = 'public.signin_events233'::regclass and k.contype = 'c' and (pg_get_constraintdef(k.oid) like '%{64}%' or pg_get_constraintdef(k.oid) like '%{128}%')) = 4
  and (public.signin_events_verify233(null) ->> 'ok')::boolean
union all select 6, 'E233 the doors can be run by the service role only, are security definer and pin their search_path; the ledger writer and the ghost-row closer not even by the service role',
  (select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname in ('session_touch233', 'session_list233', 'session_end233')
     and p.prosecdef and exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%') and has_function_privilege('service_role', p.oid, 'execute')
     and not has_function_privilege('anon', p.oid, 'execute') and not has_function_privilege('authenticated', p.oid, 'execute')) = 3
  and not has_function_privilege('service_role', 'public.signin_event_append233(uuid, text, uuid, uuid, jsonb)', 'execute')
  and not has_function_privilege('service_role', 'public.session_legacy_close233(boolean)', 'execute')
union all select 7, 'E233 the end door deletes the REAL sign-in session, writes its ledger line and keeps its brake (read in the running body)',
  (select p.prosrc like '%delete from auth.sessions%' and p.prosrc like '%signin_event_append233%' and p.prosrc like '%too_many%' and p.prosrc like '%pg_advisory_xact_lock%'
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'session_end233')
union all select 8, 'E233 the doors refuse as data on THIS database: a made-up session is session_not_found for touch and for end, a missing target is bad_request, and nothing is written',
  (public.session_touch233('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002') ->> 'error') = 'session_not_found'
  and (public.session_end233('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002', null) ->> 'error') = 'session_not_found'
  and (public.session_end233('00000000-0000-4000-8000-000000000001', null, null) ->> 'error') = 'bad_request'
  and not exists (select 1 from public.signin_events233 e where e.user_id = '00000000-0000-4000-8000-000000000001')
union all select 9, 'E233 the list door answers on THIS database (a made-up account gets an empty list, total 0)',
  (select (j ->> 'ok')::boolean and jsonb_array_length(j -> 'sessions') = 0 and (j ->> 'total')::int = 0 from public.session_list233('00000000-0000-4000-8000-000000000001', null) j)
union all select 10, 'E233 the wall census is EMPTY on the live database (no client right, every wall trigger and deny policy in place)',
  not exists (select 1 from public.signin_wall_drift233())
union all select 11, 'E233 the ghost-row closer is a DRY RUN by default (it counts and changes nothing) and the numbers answer',
  (select p.prosrc like '%dry_run%' and pg_get_function_arguments(p.oid) like '%DEFAULT false%' from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'session_legacy_close233')
  and (public.signin_counts233() ? 'ghost_rows')
union all select 12, 'E233 the DDL guard exists and both event triggers are armed (or the database owner may not create event triggers here)',
  to_regprocedure('public.signin_guard233()') is not null
  and ((select count(*) from pg_event_trigger e where e.evtname in ('signin_guard233', 'signin_guard233_drop') and e.evtenabled <> 'D') = 2
       or not exists (select 1 from pg_event_trigger e where e.evtname like 'signin_guard233%'))
union all select 13, 'E233 the E225 system ledger carries the install line of the running end door with both hashes (true when E225 is not installed)',
  public.signin_install_ok233()
union all select 14, 'E233 every function of this file has its search_path pinned (the E65 rule)',
  not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and (p.proname like '%233') and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%'))
union all select 15, 'E233 the old rows are closed: no row of the old code is left open without a sign-in session (the install closed them once, each account has its legacy.close line)',
  not exists (select 1 from public.account_sessions a where a.sid is null and a.revoked_at is null)
union all select 16, 'E233 the device list hands over the auth service user agent (the engine names the device and drops the raw text) and never the auth service address (that is our own server)',
  (select p.prosrc like '%user_agent%' and p.prosrc like '%''ua''%' and p.prosrc not like '%->> ''ip''%' from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'session_list233')
union all select 17, 'E233 a password change or reset ENDS the other real sign-in sessions and writes ONE ledger line; refusals as data on THIS database (wrong kind, change without the kept session)',
  (select p.prosrc like '%delete from auth.sessions%' and p.prosrc like '%signin_event_append233%' from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'session_end_others233')
  and (public.session_end_others233('00000000-0000-4000-8000-000000000001', null, 'session.end') ->> 'error') = 'bad_request'
  and (public.session_end_others233('00000000-0000-4000-8000-000000000001', null, 'password.change') ->> 'error') = 'bad_request'
  and has_function_privilege('service_role', 'public.session_end_others233(uuid, uuid, text)', 'execute')
  and not has_function_privilege('authenticated', 'public.session_end_others233(uuid, uuid, text)', 'execute')
union all select 18, 'E233 account events (sign-up, recovery, profile, address, reset asked) are ledger lines: the door refuses a session kind and any address in the detail, and the kinds are allowed by the table',
  (public.account_event233('00000000-0000-4000-8000-000000000001', 'session.seen', null, '{}'::jsonb) ->> 'error') = 'bad_request'
  and (public.account_event233('00000000-0000-4000-8000-000000000001', 'recovery.set', null, '{"to":"x@y.z"}'::jsonb) ->> 'error') = 'bad_detail'
  and exists (select 1 from pg_constraint where conrelid = 'public.signin_events233'::regclass and conname = 'signin_events233_kind_chk233' and pg_get_constraintdef(oid) like '%password.change%' and pg_get_constraintdef(oid) like '%recovery.set%')
  and not has_function_privilege('anon', 'public.account_event233(uuid, text, uuid, jsonb)', 'execute')
) q order by n;
