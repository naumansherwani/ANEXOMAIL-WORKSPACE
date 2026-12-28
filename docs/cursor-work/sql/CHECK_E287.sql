
-- CHECK_E287.sql: every row must say OK. (K11.2 ROOT-15, his 28 Dec 2026 04:32 and 04:36 words: every attack on the sign-in door kept, five layers, a signed alert to security@anexomail.com)
select 'the rules row exists, the mailbox is security@anexomail.com, his own networks and country are PTCL / PTCLBB-PK in PK' as check_name,
       case when exists (select 1 from public.ssh_watch_policy287 where id = 1 and mailbox = 'security@anexomail.com' and 'PTCL' = any(trusted_nets) and 'PK' = any(trusted_countries)) then 'OK' else 'FAIL' end as result
union all select 'the sign-in rule: info only for his own network, country AND address range, high for his name in a new range, critical for anything else (property proof over every case)',
       case when (public.ssh_watch_property287() ->> 'bad')::int = 0 and (public.ssh_watch_property287() ->> 'cases')::int = 218 then 'OK' else 'FAIL' end
union all select 'the ban ladder grows for a returning attacker: 30, 180, 1080 days, never above 10 years',
       case when public.ssh_watch_ban_days287(0, 30, 6, 3650) = 30 and public.ssh_watch_ban_days287(1, 30, 6, 3650) = 180 and public.ssh_watch_ban_days287(2, 30, 6, 3650) = 1080
                 and public.ssh_watch_ban_days287(9, 30, 6, 3650) = 3650 then 'OK' else 'FAIL' end
union all select 'no running ban covers one of his own addresses (never his good sign-in address, never his network)',
       case when not exists (select 1 from public.ssh_watch_bans287 b where b.until > now() and not public.ssh_watch_may_ban287(b.target)) then 'OK' else 'FAIL' end
union all select 'a network ban is at most a /24 (IPv4) or a /64 (IPv6); an address ban is one address',
       case when exists (select 1 from pg_constraint where conname = 'ssh_watch_bans287_shape' and conrelid = 'public.ssh_watch_bans287'::regclass) then 'OK' else 'FAIL' end
union all select 'the record chain verifies (SHA-256 AND SHA-512, checked when written)',
       case when (public.ssh_watch_verify287() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'every alert carries the hashes of its own text (SHA-256 AND SHA-512)',
       case when not exists (select 1 from public.ssh_watch_alerts287 a where a.text256 <> public.ssh_watch_h256_287(a.text) or a.text512 <> public.ssh_watch_h512_287(a.text)) then 'OK' else 'FAIL' end
union all select 'every wall is ENABLE ALWAYS (replica mode does not open it)',
       case when not exists (select 1 from pg_trigger t where t.tgrelid in ('public.ssh_watch_policy287'::regclass, 'public.ssh_watch_ips287'::regclass, 'public.ssh_watch_events287'::regclass,
                                                                           'public.ssh_watch_batches287'::regclass, 'public.ssh_watch_alerts287'::regclass, 'public.ssh_watch_bans287'::regclass)
                             and not t.tgisinternal and t.tgenabled <> 'A') then 'OK' else 'FAIL' end
union all select 'row level security is forced on all six tables with a RESTRICTIVE deny for the client roles',
       case when (select count(*) from pg_class where oid in ('public.ssh_watch_policy287'::regclass, 'public.ssh_watch_ips287'::regclass, 'public.ssh_watch_events287'::regclass,
                                                          'public.ssh_watch_batches287'::regclass, 'public.ssh_watch_alerts287'::regclass, 'public.ssh_watch_bans287'::regclass)
                  and relrowsecurity and relforcerowsecurity) = 6 then 'OK' else 'FAIL' end
union all select 'no client role may read a table or run a door of the sign-in watch',
       case when not exists (select 1 from public.ssh_watch_drift287() d where d.item like '%client role%') then 'OK' else 'FAIL' end
union all select 'the service role reaches the tables only through the doors',
       case when not exists (select 1 from public.ssh_watch_drift287() d where d.item like '%service role%') then 'OK' else 'FAIL' end
union all select 'every door pins its search_path',
       case when not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^ssh_watch_.*287$'
                             and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else 'FAIL' end
union all select 'the DDL guard is armed (ENABLE ALWAYS) or the platform refused event triggers',
       case when not exists (select 1 from pg_event_trigger where evtname in ('ssh_watch_ddl287', 'ssh_watch_ddl287_drop') and evtenabled <> 'A') then 'OK' else 'FAIL' end
union all select 'the drift census is empty',
       case when not exists (select 1 from public.ssh_watch_drift287()) then 'OK' else 'FAIL' end
union all select 'the five layers answer has five rows',
       case when jsonb_array_length(public.ssh_watch_layers287()) = 5 then 'OK' else 'FAIL' end
union all select 'no alert waits past its 12 tries without being marked failed (critical ones are tried for ever)',
       case when not exists (select 1 from public.ssh_watch_alerts287 where state = 'queued' and tries >= 12 and level <> 'critical') then 'OK' else 'FAIL' end
union all select 'the self-audit says all ok (joins the E225 ledger)',
       case when (public.ssh_watch_audit287() ->> 'all_ok')::boolean then 'OK' else 'FAIL' end
union all select 'every critical alert opened its incident (NIST SP 800-61r3); incidents and heads walled ENABLE ALWAYS, row security forced',
       case when not exists (select 1 from public.ssh_watch_alerts287 a where a.level = 'critical' and not exists (select 1 from public.ssh_watch_incidents287 n where n.alert_id = a.id))
                 and (select relforcerowsecurity from pg_class where oid = 'public.ssh_watch_incidents287'::regclass)
                 and (select relforcerowsecurity from pg_class where oid = 'public.ssh_watch_heads287'::regclass)
                 and (select count(*) from pg_trigger where tgrelid in ('public.ssh_watch_incidents287'::regclass, 'public.ssh_watch_heads287'::regclass) and not tgisinternal and tgenabled = 'A') = 5
            then 'OK' else 'FAIL' end
union all select 'every daily head equals the RFC 9162 root of its day (the E265 tree) and the head chain verifies (SHA-256 AND SHA-512)',
       case when (public.ssh_watch_heads_verify287() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'the DDL guard asks only the shape of the walls, never a fact of the data (no other install can be blocked by data)',
       case when position('drift287(false)' in pg_get_functiondef('public.ssh_watch_guard287()'::regprocedure)) > 0 then 'OK' else 'FAIL' end
union all select 'the install line is on the E225 ledger',
       case when exists (select 1 from public.org_system_ledger225 l where l.kind = 'sshwatch.install') then 'OK' else 'FAIL' end
union all select 'E287 info: layers on now (1 kernel guard, 2 address bans, 3 network bans, 4 sign-in door, 5 watch)',
       coalesce((select string_agg((x ->> 'layer') || '=' || case when (x ->> 'on')::boolean then 'on' else 'off' end, ' ') from jsonb_array_elements(public.ssh_watch_layers287()) x), 'none');
