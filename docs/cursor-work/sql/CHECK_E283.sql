
-- CHECK_E283.sql: every row must say OK. (K11.1 V14-11, V14-16, V14-17, V14-18; his 26 Dec 2026 06:29 word)
select 'the engine login role exists and is only a login (no superuser, no create role, no bypass of row security)' as check_name,
       case when exists (select 1 from pg_roles where rolname = 'attach_vault_engine' and not (rolsuper or rolcreatedb or rolcreaterole or rolreplication or rolbypassrls)) then 'OK' else 'FAIL' end as result
union all select 'the engine login role has no right on any table',
       case when not exists (select 1 from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and has_table_privilege('attach_vault_engine', c.oid, 'select,insert,update,delete')) then 'OK' else 'FAIL' end
union all select 'the engine login role may run the three lock doors over the direct road',
       case when has_function_privilege('attach_vault_engine', 'public.attach_vault_read281(uuid,text,text,text)', 'execute')
             and has_function_privilege('attach_vault_engine', 'public.attach_vault_put281(uuid,text,text,integer,text,integer,text,text,text,text,text)', 'execute')
             and has_function_privilege('attach_vault_engine', 'public.attach_vault_enroll281(text,text)', 'execute') then 'OK' else 'FAIL' end
union all select 'a hello is good only from the engine role over TLS 1.3 with AES-256-GCM or ChaCha20 (the database reads pg_stat_ssl itself)',
       case when public.attach_vault_hello_rule283('attach_vault_engine', true, 'TLSv1.3', 'TLS_AES_256_GCM_SHA384') = 'good'
             and public.attach_vault_hello_rule283('attach_vault_engine', true, 'TLSv1.2', 'ECDHE-RSA-AES256-GCM-SHA384') = 'refused_old_tls'
             and public.attach_vault_hello_rule283('service_role', true, 'TLSv1.3', 'TLS_AES_256_GCM_SHA384') = 'refused_role' then 'OK' else 'FAIL' end
union all select 'the direct road chain verifies (SHA-256 AND SHA-512)',
       case when (public.attach_vault_direct_verify283() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'when the direct road is the only one, the HTTPS road has none of the three lock doors',
       case when not (select direct_only from public.attach_vault_direct_policy283 where id = 1)
              or not exists (select 1 from unnest(public.attach_vault_lock_doors283()) f join pg_roles r on r.rolname = 'service_role' where has_function_privilege('service_role', f, 'execute')) then 'OK' else 'FAIL' end
union all select 'every wall of the five tables is ENABLE ALWAYS',
       case when (select count(*) from pg_trigger g join pg_class c on c.oid = g.tgrelid where c.relnamespace = 'public'::regnamespace
                   and c.relname in ('attach_vault_direct283', 'attach_vault_direct_policy283', 'attach_vault_move283', 'attach_vault_move_miss283', 'attach_vault_move_close283') and not g.tgisinternal and g.tgenabled = 'A') = 10 then 'OK' else 'FAIL' end
union all select 'row level security is forced with a RESTRICTIVE deny on the five tables',
       case when (select count(*) from pg_class c where c.relnamespace = 'public'::regnamespace and c.relrowsecurity and c.relforcerowsecurity
                   and c.relname in ('attach_vault_direct283', 'attach_vault_direct_policy283', 'attach_vault_move283', 'attach_vault_move_miss283', 'attach_vault_move_close283')) = 5
             and (select count(*) from pg_policies where schemaname = 'public' and permissive = 'RESTRICTIVE'
                   and tablename in ('attach_vault_direct283', 'attach_vault_direct_policy283', 'attach_vault_move283', 'attach_vault_move_miss283', 'attach_vault_move_close283')) = 5 then 'OK' else 'FAIL' end
union all select 'no manifest line has two different hashes (a copy is proven byte for byte)',
       case when not exists (select 1 from public.attach_vault_move283 where stored256 <> copied256) then 'OK' else 'FAIL' end
union all select 'the size report reaches the rescale rule of the Hub (AD86), or AD86 is not installed here',
       case when to_regprocedure('cp.rescale86_report(text,text,integer,integer,integer,integer,integer)') is null
              or public.attach_vault_size_report283('moon', repeat('a', 64), 1, 1, 1, 0, null) ->> 'refused' = 'bad_request' then 'OK' else 'FAIL' end
union all select 'the copy close chain verifies (SHA-256 AND SHA-512)',
       case when (public.attach_vault_close_verify283() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'the key copy notices go to security@anexomail.com',
       case when exists (select 1 from public.attach_vault_mailto282 where address = 'security@anexomail.com') then 'OK' else 'FAIL' end
union all select 'the Hub folder of the security mailbox answers only key copy notices',
       case when (public.attach_vault_security_box283(1) ->> 'text')::jsonb ->> 'mailbox' = 'security@anexomail.com'
                  and (public.attach_vault_security_box283(1) ->> 'text')::jsonb ->> 'folder' = 'Attachment key copy'
                  and public.attach_vault_security_box283(1) ->> 'sha512' = encode(sha512(convert_to(public.attach_vault_security_box283(1) ->> 'text', 'UTF8')), 'hex') then 'OK' else 'FAIL' end
union all select 'no client role may run a function of E283; every function has a pinned search_path',
       case when not exists (select 1 from public.attach_vault_drift283() where what like 'a client role%')
             and not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^attach_vault_[a-z_0-9]*283$'
                              and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else 'FAIL' end
union all select 'the DDL guard is armed (ENABLE ALWAYS, or event triggers are not allowed here)',
       case when not exists (select 1 from pg_event_trigger where evtname in ('attach_vault_ddl283', 'attach_vault_ddl283_drop') and evtenabled <> 'A') then 'OK' else 'FAIL' end
union all select 'the drift census is empty and the self-audit agrees',
       case when (public.attach_vault_audit283() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'the install line is on the E225 system ledger (or that ledger does not exist here)',
       case when to_regclass('public.org_system_ledger225') is null or exists (select 1 from public.org_system_ledger225 where kind = 'vault.direct283') then 'OK' else 'FAIL' end
union all select 'info: direct road ' || case when (public.attach_vault_direct_state283() ->> 'direct_only')::boolean then 'is the only road for the lock' else 'not proven yet' end
                 || ', good hellos 24h ' || coalesce(public.attach_vault_direct_state283() ->> 'good_24h', '0')
                 || ', login ready ' || coalesce(public.attach_vault_direct_state283() ->> 'login_ready', 'false'), 'OK'
union all select 'when the direct road is the only road, the HTTPS road can not write size or copy evidence',
       case when not coalesce((select direct_only from public.attach_vault_direct_policy283 where id = 1), false)
              or not exists (select 1 from pg_roles where rolname = 'service_role')
              or not exists (select 1 from unnest(public.attach_vault_evidence_doors283()) f where has_function_privilege('service_role', f, 'execute')) then 'OK' else 'FAIL' end;
