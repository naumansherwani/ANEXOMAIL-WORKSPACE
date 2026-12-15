
-- CHECK E243: reads only. Every row ok = true (row 16 is an info row: it says how many mailboxes still have no owner).
select item, ok from (
select 1 as n, 'E243 the two tables exist: the per-company domain ledger and the signed heads' as item,
  to_regclass('public.org_domain_events243') is not null and to_regclass('public.org_domain_heads243') is not null as ok
union all select 2, 'E243 no client role has ANY right on the two tables, and the service role can not write them directly (only the doors write)',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) pr,
              unnest(array['public.org_domain_events243', 'public.org_domain_heads243']) t where has_table_privilege(r, t, pr))
  and not exists (select 1 from unnest(array['insert', 'update', 'delete', 'truncate']) pr, unnest(array['public.org_domain_events243', 'public.org_domain_heads243']) t
                  where has_table_privilege('service_role', t, pr))
union all select 3, 'E243 row level security is on AND forced on both tables, each with a RESTRICTIVE deny policy for the client roles',
  (select count(*) from pg_class c where c.oid in ('public.org_domain_events243'::regclass, 'public.org_domain_heads243'::regclass) and c.relrowsecurity and c.relforcerowsecurity) = 2
  and (select count(*) from pg_policy p where not p.polpermissive and p.polname in ('org_domain_events243_deny_client', 'org_domain_heads243_deny_client')) = 2
union all select 4, 'E243 the four wall triggers and the two watchers (domain state, mailbox owner) stand and are ENABLE ALWAYS',
  (select count(*) from pg_trigger g where g.tgenabled = 'A' and g.tgname in ('org_domain_events_guard243', 'org_domain_events_trunc243', 'org_domain_heads_guard243', 'org_domain_heads_trunc243',
     'org_domain_watch_state243', 'org_address_watch_owner243')) = 6
union all select 5, 'E243 THE OWNER RULE (pure): a mailbox needs its owner, every owner is a member of the company, a shared box may have none',
  public.org_address_owner_rule243('mailbox', false, false) = 'owner_required' and public.org_address_owner_rule243('mailbox', true, false) = 'owner_not_member'
  and public.org_address_owner_rule243('mailbox', true, true) = 'ok' and public.org_address_owner_rule243('shared', false, false) = 'ok'
union all select 6, 'E243 the LIVE org_address_create carries the owner rule AND every E15 refusal (domain not verified, address taken, mailbox limit), and no client role can run it',
  (select p.prosrc like '%org_address_owner_rule243%' and p.prosrc like '%sign_in_name_member242%' and p.prosrc like '%domain_not_verified%' and p.prosrc like '%address_taken%'
          and p.prosrc like '%mailbox_limit%' and p.prosrc like '%mail_accounts%'
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'org_address_create')
  and not has_function_privilege('anon', 'public.org_address_create(uuid,uuid,text,text,uuid,text)', 'execute')
  and not has_function_privilege('authenticated', 'public.org_address_create(uuid,uuid,text,text,uuid,text)', 'execute')
  and has_function_privilege('service_role', 'public.org_address_create(uuid,uuid,text,text,uuid,text)', 'execute')
union all select 7, 'E243 the refusals answer as data on THIS database: a made-up company gets domain_not_found, a missing owner gets owner_required, bad evidence gets bad_evidence',
  public.org_address_create(gen_random_uuid(), gen_random_uuid(), 'x', 'mailbox', null, null) ->> 'error' = 'domain_not_found'
  and public.org_address_owner_set243(gen_random_uuid(), gen_random_uuid(), null, null) ->> 'error' = 'owner_required'
  and public.org_domain_proof_record243(gen_random_uuid(), gen_random_uuid(), null, true, true, true, true, true, 'authoritative', 'zz', 'zz') ->> 'error' = 'bad_evidence'
  and public.org_domain_proof_record243(gen_random_uuid(), gen_random_uuid(), null, true, true, true, true, true, 'authoritative', repeat('a', 64), repeat('b', 128)) ->> 'error' = 'domain_not_found'
union all select 8, 'E243 an outside DNS service is never accepted as the source of a proof (only the domain''s own nameservers or this server''s own resolver)',
  public.org_domain_proof_record243(gen_random_uuid(), gen_random_uuid(), null, true, true, true, true, true, 'public-doh', repeat('a', 64), repeat('b', 128)) ->> 'error' = 'bad_source'
union all select 9, 'E243 every company chain verifies with SHA-256 AND SHA-512 on the live data, and no ledger line carries an address',
  (public.org_domain_events_verify243(null) ->> 'ok')::boolean and not exists (select 1 from public.org_domain_events243 e where position('@' in e.detail::text) > 0)
union all select 10, 'E243 RFC 9989 DMARC reader: np and t are read, the removed pct tag is never applied, p=none is not enforced, v=DMARC1 must come first',
  (public.org_dmarc_policy243('v=DMARC1; p=reject; np=quarantine') ->> 'np') = 'quarantine' and not (public.org_dmarc_policy243('v=DMARC1; p=reject; t=y') ->> 'enforced')::boolean
  and (public.org_dmarc_policy243('v=DMARC1; p=quarantine; pct=10') ->> 'pct_obsolete')::boolean and not (public.org_dmarc_policy243('v=DMARC1; p=none') ->> 'enforced')::boolean
  and public.org_dmarc_policy243('p=none; v=DMARC1') ->> 'reason' = 'not_dmarc1'
union all select 11, 'E243 RFC 9162 Merkle root: the empty tree and one leaf give the known values',
  public.org_domain_mth243('{}'::text[]) = 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'
  and public.org_domain_mth243(array[repeat('00', 32)]) = encode(sha256(decode('00' || repeat('00', 32), 'hex')), 'hex')
union all select 12, 'E243 signed heads: a head needs BOTH signatures in shape, and every stored head still fits its chain (head drift EMPTY on the live data)',
  not public.org_domain_sig_shape243('v1.short') and public.org_domain_sig_shape243('v1.' || repeat('a', 16) || '.1797300000.' || repeat('A', 86) || '.' || repeat('B', 4412))
  and not exists (select 1 from public.org_domain_heads_drift243())
union all select 13, 'E243 wall census EMPTY (rights, forced row level security, deny policies, triggers, the owner rule in org_address_create)',
  not exists (select 1 from public.org_domain_wall_drift243())
union all select 14, 'E243 the DDL guard exists and is armed (both event triggers), or the database owner may not make event triggers (then the census watches)',
  (select count(*) from pg_event_trigger e where e.evtname in ('org_domain_guard243', 'org_domain_guard243_drop') and e.evtenabled <> 'D') in (0, 2)
union all select 15, 'E243 the install line is on the E225 ledger with SHA-256 AND SHA-512 of the running org_address_create',
  public.org_domain_install_ok243()
union all select 16, 'E243 INFO: active mailboxes with no owner = ' || coalesce((select sum(x.ownerless) from public.org_address_ownerless243(null) x), 0)::text
       || ' (made before this fix; give each its owner on the Domains page), mailboxes whose owner left = ' || coalesce((select sum(x.owner_gone) from public.org_address_owner_drift243(null) x), 0)::text,
  true
) q order by n;
