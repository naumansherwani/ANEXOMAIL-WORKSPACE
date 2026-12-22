
-- CHECK_E259 (only reads): the seal of every signed company head on the E225 system ledger, and the clean start of a new device. Every row must say true.
select 'E259 the seal table exists' as check, to_regclass('public.company_head_seals259') is not null as ok
union all
select 'E259 no client role has ANY right on the seals and the service role can not write them directly (only the doors write)',
  not exists (select 1 from unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) r(p)
              where has_table_privilege('anon', 'public.company_head_seals259', r.p) or has_table_privilege('authenticated', 'public.company_head_seals259', r.p))
  and not exists (select 1 from unnest(array['insert', 'update', 'delete', 'truncate']) r(p) where has_table_privilege('service_role', 'public.company_head_seals259', r.p))
union all
select 'E259 row level security is on AND forced, with a RESTRICTIVE deny policy',
  exists (select 1 from pg_class c where c.oid = 'public.company_head_seals259'::regclass and c.relrowsecurity and c.relforcerowsecurity)
  and exists (select 1 from pg_policy p where p.polrelid = 'public.company_head_seals259'::regclass and p.polname = 'company_head_seals259_deny_client' and not p.polpermissive)
union all
select 'E259 the two wall triggers stand and are ENABLE ALWAYS (append-only, signed once, no truncate)',
  (select count(*) from pg_trigger g where g.tgrelid = 'public.company_head_seals259'::regclass and g.tgenabled = 'A' and g.tgname in ('company_seals_guard259', 'company_seals_trunc259')) = 2
union all
select 'E259 THE SIGN DOOR refuses a wrong shape and a signature from the future (nothing written)',
  public.company_seal_sign259(gen_random_uuid(), 1, 'v1.short') ->> 'reason' = 'bad_signature_shape'
  and public.company_seal_sign259(gen_random_uuid(), 1, 'v1.0123456789abcdef.' || (extract(epoch from now())::bigint + 4000) || '.' || repeat('A', 86) || '.' || repeat('B', 4412)) ->> 'reason' = 'signature_from_future'
union all
select 'E259 a stranger gets no clean start', public.company_seal_bootstrap259(gen_random_uuid(), gen_random_uuid(), 1) ->> 'reason' = 'not_allowed'
union all
select 'E259 no client role may run any door', not exists (select 1 from unnest(array['company_head_seal259(uuid,bigint)', 'company_seal_sign259(uuid,bigint,text,boolean)',
  'company_seal_bootstrap259(uuid,uuid,bigint)', 'company_seal_verify259(jsonb)']) f(n)
  where has_function_privilege('anon', 'public.' || f.n, 'execute') or has_function_privilege('authenticated', 'public.' || f.n, 'execute'))
union all
select 'E259 the wall census is empty', not exists (select 1 from public.company_seal_wall_drift259())
union all
select 'E259 no seal differs from its head or from its line on the system ledger (root, SHA-512 of the head, key id, payload, SHA-256 AND SHA-512 of the line)',
  not exists (select 1 from public.company_seal_drift259())
union all
select 'E259 every seal line of the system ledger belongs to one seal, and no seal line carries an address',
  (select bool_and(a.ok) from public.company_seal_audit259() a where a.item like 'every seal line%' or a.item like 'no address%')
union all
select 'E259 the seal text and the line payload have the fixed shape (the company only as SHA-256 of its id)',
  public.company_seal_text259('00000000-0000-4000-8000-000000000000', 1, repeat('a', 64), repeat('b', 128), 2, repeat('c', 64), repeat('d', 128)) like E'anexo-company-head-seal-v1\n00000000-0000-4000-8000-000000000000\n1\n%'
  and not (public.company_seal_payload259('00000000-0000-4000-8000-000000000000', 1, repeat('a', 64), repeat('b', 128), '0123456789abcdef') ? 'org')
union all
select 'E259 the DDL guard stands (two event triggers, enabled)',
  (select count(*) from pg_event_trigger where evtname in ('company_seal_guard259', 'company_seal_guard259_drop') and evtenabled <> 'D') = 2
union all
select 'E259 the install line stands on the E225 ledger with SHA-512 beside SHA-256',
  exists (select 1 from public.org_system_ledger225 l where l.kind = 'company.seal.install' and length(l.payload ->> 'bootstrap_sha512') = 128)
union all
select 'E259 THE SELF-AUDIT: every invariant is true (seals, lines, retired keys, privacy, the E258 chain under them)', (select bool_and(a.ok) from public.company_seal_audit259() a)
union all
select 'E259 INFO ' || public.company_seal_counts259()::text || ' (heads_without_seal and seals_without_signature are 0 a few seconds after a head is signed)', true;
