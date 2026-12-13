
-- CHECK E239: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E239 the three tables exist: device keys, used challenges, the binding ledger' as item,
  to_regclass('public.dbsc_keys239') is not null and to_regclass('public.dbsc_jti239') is not null and to_regclass('public.dbsc_events239') is not null as ok
union all select 2, 'E239 no client role has ANY right on the three tables, and the service role can not write them directly (only the doors write)',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) pr, unnest(array['public.dbsc_keys239', 'public.dbsc_jti239', 'public.dbsc_events239']) t where has_table_privilege(r, t, pr))
  and not exists (select 1 from unnest(array['insert', 'update', 'delete', 'truncate']) pr, unnest(array['public.dbsc_keys239', 'public.dbsc_jti239', 'public.dbsc_events239']) t where has_table_privilege('service_role', t, pr))
union all select 3, 'E239 row level security is on AND forced on the three tables, each with a RESTRICTIVE deny policy for the client roles',
  (select count(*) from pg_class c where c.oid in ('public.dbsc_keys239'::regclass, 'public.dbsc_jti239'::regclass, 'public.dbsc_events239'::regclass) and c.relrowsecurity and c.relforcerowsecurity) = 3
  and (select count(*) from pg_policy p where p.polname = 'dbsc239_deny_client' and not p.polpermissive and p.polrelid in ('public.dbsc_keys239'::regclass, 'public.dbsc_jti239'::regclass, 'public.dbsc_events239'::regclass)) = 3
union all select 4, 'E239 the six wall triggers stand and are ENABLE ALWAYS (ledger append-only, key wall, used challenges kept)',
  (select count(*) from pg_trigger g where g.tgenabled = 'A' and g.tgname in ('dbsc_events_guard239', 'dbsc_events_trunc239', 'dbsc_keys_guard239', 'dbsc_keys_trunc239', 'dbsc_jti_guard239', 'dbsc_jti_trunc239')) = 6
union all select 5, 'E239 one ACTIVE key per sign-in session (unique index), and no session of the live data has two',
  exists (select 1 from pg_indexes i where i.schemaname = 'public' and i.indexname = 'dbsc_keys239_one_active_per_session' and i.indexdef ilike '%unique%')
  and not exists (select 1 from public.dbsc_keys239 k where k.revoked_at is null group by k.sid having count(*) > 1)
union all select 6, 'E239 every stored thumbprint is the one the database computes from the key (SHA-256 AND SHA-512, RFC 7638 member order) on the live data',
  not exists (select 1 from public.dbsc_keys239 k where k.thumb256 <> public.dbsc_thumb256_239(k.jwk_x, k.jwk_y) or k.thumb512 <> public.dbsc_thumb512_239(k.jwk_x, k.jwk_y))
  and public.dbsc_jwk_text239('X', 'Y') = '{"crv":"P-256","kty":"EC","x":"X","y":"Y"}'
union all select 7, 'E239 the binding ledger verifies on the live data (SHA-256 AND SHA-512, every line) and its head answers both hashes for the signer',
  (public.dbsc_events_verify239() ->> 'ok')::boolean and length(public.dbsc_head239() ->> 'h256') = 64 and length(public.dbsc_head239() ->> 'h512') = 128
union all select 8, 'E239 the binding door keeps FIRST KEY WINS, the one-use challenge, the brake, the living session and its ledger line',
  (select p.prosrc like '%already_bound%' and p.prosrc like '%dbsc_jti_use239%' and p.prosrc like '%too_many%' and p.prosrc like '%dbsc_event_append239%' and p.prosrc like '%auth.sessions%' from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'dbsc_register239')
union all select 9, 'E239 the doors answer refusals as data (no session, a wrong key shape, an unknown binding, a wrong receipt, a reason outside the list)',
  public.dbsc_register239(null, null, null, null) ->> 'error' = 'bad_request' and public.dbsc_register239(gen_random_uuid(), rpad('', 43, 'A'), rpad('', 43, 'B'), repeat('a', 64)) ->> 'error' = 'session_not_found'
  and public.dbsc_key239(gen_random_uuid()) ->> 'error' = 'unknown_binding' and public.dbsc_receipt239(gen_random_uuid(), 'x') ->> 'error' = 'bad_request' and public.dbsc_refused239(gen_random_uuid(), null, 'made up') ->> 'error' = 'bad_request'
union all select 10, 'E239 no client role can run a door, and the service role can not run the inner writers',
  not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^dbsc_.*239$'
              and p.proname not in ('dbsc_coord_ok239', 'dbsc_jwk_text239', 'dbsc_thumb256_239', 'dbsc_thumb512_239', 'dbsc_family239', 'dbsc_event_text239', 'dbsc_receipt_ok239')
              and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')))
  and not has_function_privilege('service_role', 'public.dbsc_event_append239(text, uuid, uuid, jsonb)', 'execute') and not has_function_privilege('service_role', 'public.dbsc_jti_use239(text, text)', 'execute')
  and has_function_privilege('service_role', 'public.dbsc_register239(uuid, text, text, text, text)', 'execute')
union all select 11, 'E239 the wall census is EMPTY on this database',
  not exists (select 1 from public.dbsc_wall_drift239())
union all select 12, 'E239 the census answers numbers only (bound, not bound, per browser), and bound + not bound = the living sign-in sessions',
  (select (j ->> 'bound')::bigint + (j ->> 'not_bound')::bigint = (j ->> 'sessions_alive')::bigint and j::text !~ '@' and jsonb_typeof(j -> 'by_browser') = 'object' from (select public.dbsc_counts239() j) q)
union all select 13, 'E239 every binding of the live data has its ledger line, and every stored receipt has the shape of a signature by Ed25519 AND ML-DSA-65',
  not exists (select 1 from public.dbsc_keys239 k where not exists (select 1 from public.dbsc_events239 e where e.kind = 'bind' and e.bid = k.bid and e.seq = k.bind_seq))
  and not exists (select 1 from public.dbsc_keys239 k where k.receipt is not null and not public.dbsc_receipt_ok239(k.receipt))
union all select 14, 'E239 the DDL guard exists and is armed (or the owner may not create event triggers here: then the table walls stand alone)',
  to_regprocedure('public.dbsc_guard239()') is not null and ((select count(*) from pg_event_trigger where evtname in ('dbsc_guard239', 'dbsc_guard239_drop') and evtenabled <> 'D') = 2 or not (select rolsuper from pg_roles where rolname = current_user))
union all select 15, 'E239 the install line is on the E225 system ledger with both hashes of the binding door that is running (true when E225 is not installed)',
  public.dbsc_install_ok239()
union all select 16, 'E239 every E239 function has its search_path pinned (the E65 rule)',
  not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and (p.proname ~ '^dbsc_.*239$' or p.proname in ('dbsc_thumb256_239', 'dbsc_thumb512_239'))
              and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%'))
) q order by n;
