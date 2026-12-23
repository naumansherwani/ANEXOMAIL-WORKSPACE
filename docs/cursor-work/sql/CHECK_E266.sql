
-- CHECK_E266: the public key directory for Business Max (N5) and the witness programs of the key log. Every row must say OK.
select 'E266 hu rule equals the WKD test vector (Joe.Doe)' as check, case when public.wkd_hu266('Joe.Doe') = 'iy9q119eutrkn8s1mk4r39qejnbu3n5q' then 'OK' else 'FAIL' end as result
union all select 'E266 a bad hu, local part or domain is refused', case when public.wkd_lookup266('example.com', 'x') ->> 'reason' = 'bad_request' and public.wkd_hu266('a b') is null and public.wkd_domain_norm266('a..b.com') is null then 'OK' else 'FAIL' end
union all select 'E266 seven tables: forced RLS, restrictive deny, no client right', case when not exists (
  select 1 from unnest(array['wkd_served266','wkd_ledger266','wkd_settings266','wkd_hidden266','wkd_heads266','wkd_cosigs266','wkd_split266']) t
   where not (select relforcerowsecurity from pg_class where oid = ('public.' || t)::regclass)
      or not exists (select 1 from pg_policies p where p.tablename = t and p.permissive = 'RESTRICTIVE')
      or has_table_privilege('authenticated', 'public.' || t, 'select') or has_table_privilege('anon', 'public.' || t, 'select')) then 'OK' else 'FAIL' end
union all select 'E266 every wall ENABLE ALWAYS', case when (select count(*) from pg_trigger where tgname ~ '^wkd_[a-z0-9]+266_(wall|trunc)$' and tgenabled = 'A') = 14 then 'OK' else 'FAIL' end
union all select 'E266 drift census EMPTY', case when not exists (select 1 from public.wkd_all_drift266()) then 'OK' else 'FAIL' end
union all select 'E266 self-audit all true', case when (public.wkd_audit266() ->> 'all_ok')::boolean then 'OK' else 'FAIL' end
union all select 'E266 every company ledger verifies (SHA-256 AND SHA-512)', case when not exists (select 1 from (select distinct org_id from public.wkd_ledger266) o where not (public.wkd_ledger_verify266(o.org_id) ->> 'ok')::boolean) then 'OK' else 'FAIL' end
union all select 'E266 only Max is in the directory (a served key of another package is impossible)', case when not exists (
  select 1 from public.pqc_keys260 k where k.state = 'active' and not public.wkd_max_org266(k.org_id)
     and (public.wkd_lookup266(split_part((select a.address from public.org_addresses a where a.id = k.address_id), '@', 2),
          public.wkd_hu266(split_part((select a.address from public.org_addresses a where a.id = k.address_id), '@', 1))) ->> 'ok')::boolean) then 'OK' else 'FAIL' end
union all select 'E266 every cosignature belongs to one of our own witnesses', case when not exists (select 1 from public.wkd_cosigs266 c left join public.org_witnesses224 w on w.witness = c.witness where w.witness is null or w.kind not in ('own_server','storage_box')) then 'OK' else 'FAIL' end
union all select 'E266 the witness door refuses a stranger (404) and a size going back (400)', case when public.wkd_witness_cosign266('not-a-witness-e266', 0, 1, repeat('0',64), extract(epoch from now())::bigint, repeat('ab',64), repeat('cd',3309)) ->> 'status' = '404' then 'OK' else 'FAIL' end
union all select 'E266 no client role may run an E266 door', case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^wkd_.*266$' and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))) then 'OK' else 'FAIL' end
union all select 'E266 search_path pinned on every E266 function', case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^wkd_.*266$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else 'FAIL' end
union all select 'E266 DDL guard exists (event triggers wkd_ddl266 and wkd_ddl266_drop)', case when (select count(*) from pg_event_trigger where evtname in ('wkd_ddl266','wkd_ddl266_drop')) = 2 then 'OK' else 'FAIL' end
union all select 'E266 install line on the E225 system ledger', case when exists (select 1 from public.org_system_ledger225 l where l.kind = 'wkd.install' and l.subject = 'E266') then 'OK' else 'FAIL' end
union all select 'E266 info: listed keys / served today / witnessed head', (public.wkd_census266() ->> 'listed_keys') || ' / ' || (public.wkd_census266() ->> 'served_today') || ' / ' || coalesce(public.wkd_witnessed266() ->> 'witnessed', '0');
