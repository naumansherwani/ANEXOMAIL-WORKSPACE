
-- CHECK E249: reads only. Every row ok = true (the last rows are information).
select item, ok from (
select 1 as n, 'E249 the rule: the meeting record and the cost report ONLY on Business Premium and Business Max' as item,
  public.calendar_record_plan_ok249('business_premium') and public.calendar_record_plan_ok249('business_max') and not public.calendar_record_plan_ok249('business_pro')
  and not public.calendar_record_plan_ok249('business') and not public.calendar_record_plan_ok249('pro') and not public.calendar_record_plan_ok249('basic')
  and not public.calendar_record_org_ok249(null) as ok
union all select 2, 'E249 the three tables exist with row level security FORCED and a RESTRICTIVE deny for client roles',
  (select count(*) from pg_class c where c.oid in ('public.calendar_record249'::regclass, 'public.calendar_record_gap249'::regclass, 'public.calendar_record_heads249'::regclass)
      and c.relrowsecurity and c.relforcerowsecurity) = 3
  and (select count(*) from pg_policy p where p.polrelid in ('public.calendar_record249'::regclass, 'public.calendar_record_gap249'::regclass, 'public.calendar_record_heads249'::regclass)
      and p.polname like '%deny_client' and not p.polpermissive) = 3
union all select 3, 'E249 no client role holds any right on the three tables, and the service role can not write them directly',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['public.calendar_record249', 'public.calendar_record_gap249', 'public.calendar_record_heads249']) t,
              unnest(array['select', 'insert', 'update', 'delete', 'truncate']) pr where has_table_privilege(r, t, pr))
  and (not exists (select 1 from pg_roles where rolname = 'service_role')
       or not exists (select 1 from unnest(array['public.calendar_record249', 'public.calendar_record_gap249', 'public.calendar_record_heads249']) t,
                      unnest(array['insert', 'update', 'delete', 'truncate']) pr where has_table_privilege('service_role', t, pr)))
union all select 4, 'E249 the ledger guard, the gap guard and the heads guard stand and are ENABLE ALWAYS (row and truncate)',
  (select count(*) from pg_trigger g where g.tgenabled = 'A' and g.tgname in ('calendar_record_guard249', 'calendar_record_trunc249', 'calendar_record_gap_guard249',
          'calendar_record_gap_trunc249', 'calendar_record_heads_guard249', 'calendar_record_heads_trunc249')) = 6
union all select 5, 'E249 the two watchers stand on calendar_events and calendar_attendees and are ENABLE ALWAYS',
  exists (select 1 from pg_trigger g where g.tgrelid = 'public.calendar_events'::regclass and g.tgname = 'calendar_record_event_watch249' and g.tgenabled = 'A')
  and exists (select 1 from pg_trigger g where g.tgrelid = 'public.calendar_attendees'::regclass and g.tgname = 'calendar_record_guest_watch249' and g.tgenabled = 'A')
union all select 6, 'E249 every company chain verifies on the LIVE data (SHA-256 AND SHA-512, order, link)',
  not exists (select 1 from public.calendar_record_drift249())
union all select 7, 'E249 no stored signed head differs from its chain (root and SHA-512 recomputed)',
  not exists (select 1 from public.calendar_record_heads_drift249())
union all select 8, 'E249 the Merkle tree is the RFC 9162 tree: every inclusion proof of 1 to 16 leaves verifies, a changed hash and a wrong root are refused',
  (select bool_and(public.calendar_record_incl_ok249(lv[m + 1], m, n, public.calendar_record_mth249(lv), public.calendar_record_path249(lv, m))
                   and not public.calendar_record_incl_ok249(repeat('ab', 32), m, n, public.calendar_record_mth249(lv), public.calendar_record_path249(lv, m))
                   and not public.calendar_record_incl_ok249(lv[m + 1], m, n, repeat('cd', 32), public.calendar_record_path249(lv, m)))
     from (select n, array(select encode(sha256(convert_to('check' || i, 'UTF8')), 'hex') from generate_series(1, n) i) as lv from generate_series(1, 16) n) t,
          generate_series(0, t.n - 1) m)
union all select 9, 'E249 every consistency pair of 2 to 16 leaves verifies and a rewritten tree is refused',
  (select bool_and(public.calendar_record_cons_ok249(m, n, public.calendar_record_mth249(lv[1:m]), public.calendar_record_mth249(lv), public.calendar_record_cons249(lv, m, true))
                   and not public.calendar_record_cons_ok249(m, n, public.calendar_record_mth249(lv[1:m]), repeat('cd', 32), public.calendar_record_cons249(lv, m, true)))
     from (select n, array(select encode(sha256(convert_to('check' || i, 'UTF8')), 'hex') from generate_series(1, n) i) as lv from generate_series(2, 16) n) t,
          generate_series(1, t.n - 1) m)
union all select 10, 'E249 a head needs BOTH signatures in shape (Ed25519 AND ML-DSA-65)',
  public.calendar_record_sig_shape249('v1.' || repeat('a', 16) || '.1797000000.' || repeat('A', 86) || '.' || repeat('B', 4412))
  and not public.calendar_record_sig_shape249('v1.' || repeat('a', 16) || '.1797000000.' || repeat('A', 86))
  and not public.calendar_record_sig_shape249(null)
union all select 11, 'E249 the doors answer refusals as data (bad input, a company with no package)',
  public.calendar_record_list249(null, null, null, 10) ->> 'error' = 'bad_input'
  and public.calendar_record_list249(gen_random_uuid(), gen_random_uuid(), gen_random_uuid(), 10) ->> 'error' = 'not_in_plan'
  and public.calendar_cost_rows249(gen_random_uuid(), gen_random_uuid(), now() - interval '1 day', now()) ->> 'error' = 'not_in_plan'
  and public.calendar_cost_rows249(gen_random_uuid(), gen_random_uuid(), now(), now() - interval '1 day') ->> 'error' = 'bad_range'
  and public.calendar_cost_rows249(gen_random_uuid(), gen_random_uuid(), now() - interval '400 days', now()) ->> 'error' = 'range_too_wide'
  and public.calendar_record_proof249(gen_random_uuid(), gen_random_uuid(), 1) ->> 'error' = 'not_in_plan'
  and public.calendar_record_head_store249(gen_random_uuid(), 1, repeat('a', 64), repeat('a', 128), 'v1.short') ->> 'error' = 'bad_signature_shape'
union all select 12, 'E249 no client role may run any E249 function',
  not exists (select 1 from pg_proc p, unnest(array['anon', 'authenticated']) r
               where p.pronamespace = 'public'::regnamespace and p.proname like 'calendar\_%249%' and has_function_privilege(r, p.oid, 'execute'))
union all select 13, 'E249 every E249 function has its search_path pinned (the E65 rule)',
  not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'calendar\_%249%'
               and not exists (select 1 from unnest(coalesce(p.proconfig, '{}'::text[])) c where c like 'search_path=%'))
union all select 14, 'E249 the self-audit holds (rule, guards, forced RLS, chains, heads, Merkle rules)',
  (select bool_and(ok) from public.calendar_record_audit249())
union all select 15, 'E249 the DDL guard exists and is armed (both event triggers)',
  (select count(*) from pg_event_trigger e where e.evtname in ('calendar_record_guard249', 'calendar_record_guard249_drop') and e.evtenabled <> 'D') = 2
union all select 16, 'E249 the install line is on the E225 ledger with SHA-256 AND SHA-512',
  exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E249'
           and l.payload ->> 'sha256' ~ '^[0-9a-f]{64}$' and l.payload ->> 'sha512' ~ '^[0-9a-f]{128}$')
union all select 17, 'E249 info: ' || (select string_agg(c.item || ' = ' || c.n, '; ') from public.calendar_record_counts249() c), true
) q order by n;
