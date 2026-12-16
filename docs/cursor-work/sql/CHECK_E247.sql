
-- CHECK E247: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E247 the three tables exist with row level security on and forced, and no client role may read or write them' as item,
  (select bool_and(c.relrowsecurity and c.relforcerowsecurity) from pg_class c
    where c.oid in ('public.dns_providers247'::regclass, 'public.dns_provider_ban247'::regclass, 'public.dns_provider_seen247'::regclass))
  and not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['public.dns_providers247', 'public.dns_provider_ban247', 'public.dns_provider_seen247']) t
                   where exists (select 1 from pg_roles where rolname = r)
                     and (has_table_privilege(r, t, 'select') or has_table_privilege(r, t, 'insert') or has_table_privilege(r, t, 'update') or has_table_privilege(r, t, 'delete'))) as ok
union all select 2, 'E247 every wall stands and is ENABLE ALWAYS (8 triggers)',
  (select count(*) from pg_trigger g where g.tgname in ('dns_providers_wall247', 'dns_providers_trunc247', 'dns_ban_frozen247', 'dns_ban_trunc247',
          'dns_seen_wall247', 'dns_seen_frozen247', 'dns_seen_trunc247', 'dns_seen_nodelete247') and g.tgenabled = 'A') = 8
union all select 3, 'E247 the pattern rule: narrow patterns pass, broad ones (*.com, *.*.com, *.co.uk) are refused',
  public.dns_pattern_ok247('ns*.domaincontrol.com') and public.dns_pattern_ok247('ns-*.awsdns-*.co.uk') and public.dns_pattern_ok247('dns*.ovh.net')
  and not public.dns_pattern_ok247('*.com') and not public.dns_pattern_ok247('*.*.com') and not public.dns_pattern_ok247('*.co.uk')
union all select 4, 'E247 the matcher on the LIVE list: his own Namecheap nameservers match Namecheap, an unknown host is by hand',
  (select slug from public.dns_provider_match247(array['dns1.registrar-servers.com', 'dns2.registrar-servers.com'])) = 'namecheap'
  and (select verdict from public.dns_provider_match247(array['ns1.example-unknown-host.com'])) = 'none'
union all select 5, 'E247 no two ACTIVE providers claim the same nameserver (overlap census EMPTY on live data)',
  not exists (select 1 from public.dns_provider_overlap247())
union all select 6, 'E247 no provider row differs from what the wall allows (drift census EMPTY: patterns, links, banned words, row hashes)',
  not exists (select 1 from public.dns_provider_drift247())
union all select 7, 'E247 no row carries a word on the banned vendor list, and the ban list is not empty',
  exists (select 1 from public.dns_provider_ban247)
  and not exists (select 1 from public.dns_providers247 p where public.dns_banned_word247(array[p.slug, p.display_name, coalesce(p.login_url, ''),
                  array_to_string(p.ns_patterns, ' '), array_to_string(p.home_domains, ' ')]))
union all select 8, 'E247 every login link is https on the provider''s own domain (or there is no link)',
  not exists (select 1 from public.dns_providers247 p where not public.dns_url_ok247(p.login_url, p.home_domains))
union all select 9, 'E247 the door is a dry run by default (the same row again answers same, a new row answers dry-run:add and adds nothing)',
  (select action from public.dns_provider_set247('e247-check', 'E247 Check', 'registrar', array['ns*.e247-check-host.com'], array['e247-check-host.com'], null, false,
          'CHECK_E247 probe, dry run only')) = 'dry-run:add'
  and not exists (select 1 from public.dns_providers247 where slug = 'e247-check')
union all select 10, 'E247 every change of a provider row has its line on the E225 ledger (one line at least per row)',
  not exists (select 1 from public.dns_providers247 p where not exists (select 1 from public.org_system_ledger225 l where l.kind = 'dns.provider' and l.subject = p.slug))
union all select 11, 'E247 no client role may run any E247 function',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, pg_proc p
               where exists (select 1 from pg_roles where rolname = r) and p.pronamespace = 'public'::regnamespace
                 and (p.proname like 'dns\_%247' or p.proname like 'dns\_%247\_ddl')
                 and has_function_privilege(r, p.oid, 'execute'))
union all select 12, 'E247 every E247 function has its search_path pinned (the E65 rule)',
  not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and (p.proname like 'dns\_%247' or p.proname like 'dns\_%247\_ddl')
               and not exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) c where c like 'search_path=%'))
union all select 13, 'E247 the DDL guard exists and is armed (both event triggers)',
  (select count(*) from pg_event_trigger e where e.evtname in ('dns_provider_guard247', 'dns_provider_guard247_drop') and e.evtenabled <> 'D') = 2
union all select 14, 'E247 the self-audit holds',
  (select bool_and(ok) from public.dns_provider_audit247())
union all select 15, 'E247 the install line is on the E225 ledger with SHA-256 AND SHA-512',
  exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E247'
           and l.payload->>'sha256' ~ '^[0-9a-f]{64}$' and l.payload->>'sha512' ~ '^[0-9a-f]{128}$')
union all select 16, 'E247 info: how many providers are ON and OFF (OFF rows wait for proof of their nameservers)',
  (select count(*) >= 0 from public.dns_providers247)
) x order by n;
select case when is_active then 'ON' else 'off' end as state, count(*) as providers from public.dns_providers247 group by 1 order by 1 desc;
