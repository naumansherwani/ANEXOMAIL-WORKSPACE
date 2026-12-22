
-- CHECK_E260 (only reads): the RFC 9980 post-quantum OpenPGP key directory of Business Premium and Business Max. Every row must say true.
select 'E260 the key table exists' as check, to_regclass('public.pqc_keys260') is not null as ok
union all
select 'E260 no client role has ANY right on the keys and the service role can not write them directly (only the doors write)',
  not exists (select 1 from unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) r(p)
              where has_table_privilege('anon', 'public.pqc_keys260', r.p) or has_table_privilege('authenticated', 'public.pqc_keys260', r.p))
  and not exists (select 1 from unnest(array['insert', 'update', 'delete', 'truncate']) r(p) where has_table_privilege('service_role', 'public.pqc_keys260', r.p))
union all
select 'E260 row level security is on AND forced, with a RESTRICTIVE deny policy',
  exists (select 1 from pg_class c where c.oid = 'public.pqc_keys260'::regclass and c.relrowsecurity and c.relforcerowsecurity)
  and exists (select 1 from pg_policy p where p.polrelid = 'public.pqc_keys260'::regclass and p.polname = 'pqc_keys260_deny_client' and not p.polpermissive)
union all
select 'E260 the two wall triggers stand and are ENABLE ALWAYS (door-only, ended once, never removed, no truncate)',
  (select count(*) from pg_trigger g where g.tgrelid = 'public.pqc_keys260'::regclass and g.tgenabled = 'A' and g.tgname in ('pqc_keys_guard260', 'pqc_keys_trunc260')) = 2
union all
select 'E260 THE PLAN RULE: only Business Premium and Business Max (Basic, Pro, Business, Business Pro outside)',
  public.pqc_plan_name_ok260('business_premium') and public.pqc_plan_name_ok260('business_max') and not public.pqc_plan_name_ok260('business_pro')
  and not public.pqc_plan_name_ok260('business') and not public.pqc_plan_name_ok260('pro') and not public.pqc_plan_name_ok260('basic')
union all
select 'E260 the RFC 9980 composite key lengths (ML-DSA-65+Ed25519 1984, ML-DSA-87+Ed448 2649, ML-KEM-768+X25519 1216, ML-KEM-1024+X448 1624)',
  public.pqc_alg_len260(30) = 1984 and public.pqc_alg_len260(31) = 2649 and public.pqc_alg_len260(35) = 1216 and public.pqc_alg_len260(36) = 1624 and public.pqc_alg_len260(27) is null
union all
select 'E260 THE READER refuses a secret key packet, an empty key, the old packet format and a partial length (nothing written)',
  public.pqc_key_parse260('\xc5020601'::bytea, 'a@b.cc') ->> 'reason' = 'secret_key_refused'
  and public.pqc_key_parse260(null, 'a@b.cc') ->> 'reason' = 'empty'
  and public.pqc_key_parse260('\x8502414141'::bytea, 'a@b.cc') ->> 'reason' = 'old_packet_format'
  and public.pqc_key_parse260('\xc6e1'::bytea, 'a@b.cc') ->> 'reason' = 'partial_length_refused'
union all
select 'E260 the v6 fingerprint is SHA-256 of 0x9B, the four-octet length and the body',
  public.pqc_fingerprint260('\x06'::bytea) = encode(sha256('\x9b0000000106'::bytea), 'hex')
union all
select 'E260 an unknown address gets not_found from the sender road', public.pqc_key_lookup260('nobody-check-e260@example.com') ->> 'reason' in ('not_found', 'off')
union all
select 'E260 no client role may run any door', not exists (select 1 from unnest(array['pqc_key_publish260(uuid,uuid,uuid,bytea,boolean)', 'pqc_key_revoke260(uuid,uuid,uuid,text)',
  'pqc_key_lookup260(text)', 'pqc_keys_list260(uuid,uuid)', 'pqc_key_parse260(bytea,text)']) f(n)
  where has_function_privilege('anon', 'public.' || f.n, 'execute') or has_function_privilege('authenticated', 'public.' || f.n, 'execute'))
union all
select 'E260 the wall census is empty', not exists (select 1 from public.pqc_wall_drift260())
union all
select 'E260 the census is empty apart from plan ends (reported, never changed)',
  not exists (select 1 from public.pqc_key_drift260() d where d.problem <> 'plan_no_longer_premium_or_max')
union all
select 'E260 the self-audit: every invariant true (hashes, one active key, ledger lines, no address in a line, no private key)',
  (select bool_and(a.ok) from public.pqc_key_audit260() a)
union all
select 'E260 the DDL guard stands (two event triggers, enabled)',
  (select count(*) from pg_event_trigger where evtname in ('pqc_key_guard260', 'pqc_key_guard260_drop') and evtenabled <> 'D') = 2
union all
select 'E260 the install line is on the E225 system ledger', exists (select 1 from public.org_system_ledger225 l where l.kind = 'pqc.key.install')
union all
select 'E260 every function of E260 has its search_path pinned (the E65 rule)',
  not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^pqc_.*260$'
              and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%'));
