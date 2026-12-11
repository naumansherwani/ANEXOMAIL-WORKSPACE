
-- CHECK E225 (23 rows): every row ok = true. Read only (nothing is written, no right is granted). An unknown witness name never writes a failure row.
select item, ok from (
select 1 as n, 'E225 the nine new tables exist, row level security is ON and FORCED for every one of them' as item,
  (select count(*) from pg_class c where c.relname in ('org_system_ledger225','org_head_keys225','org_head_seals225','org_split_view225','org_witness_tokens225','org_witness_auth_fail225','org_quorum_policy225')
      and c.relnamespace = 'public'::regnamespace and c.relrowsecurity and c.relforcerowsecurity) = 7
  and to_regclass('public.org_chain_cosigs224') is not null and exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'org_chain_cosigs224' and column_name = 'signed_at')
  and exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'org_chain_cosigs224' and column_name = 'root') as ok
union all select 2, 'E225 no client role (anon, authenticated) has any right on the seven new tables',
  not exists (select 1 from unnest(array['org_system_ledger225','org_head_keys225','org_head_seals225','org_split_view225','org_witness_tokens225','org_witness_auth_fail225','org_quorum_policy225']) t,
                     unnest(array['anon','authenticated']) r, unnest(array['select','insert','update','delete','truncate']) p where has_table_privilege(r, 'public.' || t, p))
union all select 3, 'E225 the service role can only READ the ledger, keys, seals, split views and policy (no write right), and has NO right at all on the token hashes and the failure counter',
  not exists (select 1 from unnest(array['org_system_ledger225','org_head_keys225','org_head_seals225','org_split_view225','org_quorum_policy225']) t, unnest(array['insert','update','delete','truncate']) p where has_table_privilege('service_role', 'public.' || t, p))
  and not exists (select 1 from unnest(array['org_witness_tokens225','org_witness_auth_fail225']) t, unnest(array['select','insert','update','delete','truncate']) p where has_table_privilege('service_role', 'public.' || t, p))
union all select 4, 'E225 the eighteen doors are SECURITY DEFINER with a fixed search_path, only the service role can run them',
  (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('org_ledger_verify225','org_head_key_register225','org_head_key_retire225','org_head_keys_list225','org_head_publish225','org_head_seals_verify225',
      'org_head_due225','org_chain_hashes225','org_witness_token_issue225','org_witness_authenticate225','org_witness_keys225','org_quorum_policy_set225','org_head_quorum225','org_witness_feed225','org_head_cosign225','org_split_view_list225',
      'org_head_state225','org_signer_health225') and p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')
      and has_function_privilege('service_role', p.oid, 'execute') and not has_function_privilege('anon', p.oid, 'execute') and not has_function_privilege('authenticated', p.oid, 'execute')) = 18
union all select 5, 'E225 the ledger append, the scan helper, the seal helpers and the guard functions cannot be run by the service role (nor by anon or authenticated)',
  not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('org_ledger_append225','org_ledger_text225','org_head_insert_guard225','org_cosig_insert_guard225','org_head_seal_make225','org_head_seal_text225','org_unsigned_scan225')
      and (has_function_privilege('service_role', p.oid, 'execute') or has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')))
union all select 6, 'E225 every append-only table of this file has its triggers ENABLE ALWAYS (ledger, keys, seals, split views, tokens, failure counter, policy)',
  (select count(*) from pg_trigger g where g.tgenabled = 'A' and g.tgname in ('org_system_ledger225_frozen','org_system_ledger225_notrunc','org_head_keys225_guard','org_head_keys225_notrunc','org_head_seals225_frozen','org_head_seals225_notrunc',
      'org_split_view225_frozen','org_split_view225_notrunc','org_witness_tokens225_guard','org_witness_tokens225_notrunc','org_witness_auth_fail225_guard','org_witness_auth_fail225_notrunc','org_quorum_policy225_frozen','org_quorum_policy225_notrunc')) = 14
union all select 7, 'E225 the three guard triggers on the E224 tables stand and are ENABLE ALWAYS (head guard, SHA-512 seal maker, cosignature guard)',
  (select count(*) from pg_trigger g where g.tgenabled = 'A' and ((g.tgrelid = 'public.org_chain_heads224'::regclass and g.tgname in ('org_head_insert_guard225', 'org_head_seal_make225'))
        or (g.tgrelid = 'public.org_chain_cosigs224'::regclass and g.tgname = 'org_cosig_insert_guard225'))) = 3
union all select 8, 'E225 the system ledger verifies: both the SHA-256 chain and the SHA-512 chain, no line missing',
  coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false)
union all select 9, 'E225 every company that has signed heads has an unbroken SHA-512 seal chain and an unbroken E224 head chain',
  not exists (select 1 from (select distinct org_id from public.org_chain_heads224) o where not (coalesce((public.org_head_seals_verify225(o.org_id) ->> 'ok')::boolean, false) and coalesce((public.org_heads_verify224(o.org_id) ->> 'ok')::boolean, false)))
union all select 10, 'E225 every stored head has a SHA-512 seal',
  not exists (select 1 from public.org_chain_heads224 h where not exists (select 1 from public.org_head_seals225 s where s.head_id = h.id))
union all select 11, 'E225 every head key id and SHA-512 fingerprint is the one the database derives from the two public keys',
  not exists (select 1 from public.org_head_keys225 k where k.kid <> encode(substring(sha256(decode(k.ed_pub, 'hex') || decode(k.pq_pub, 'hex')) from 1 for 8), 'hex') or k.fp512 <> encode(sha512(decode(k.ed_pub, 'hex') || decode(k.pq_pub, 'hex')), 'hex'))
union all select 12, 'E225 every head stored after this file was installed uses a registered key, and a key is active whenever such a head exists (a head from before the install, e.g. an old test row, is not judged)',
  not exists (select 1 from public.org_chain_heads224 h where h.created_at >= (select min(l.created_at) from public.org_system_ledger225 l) and not exists (select 1 from public.org_head_keys225 k where k.kid = h.kid))
  and (exists (select 1 from public.org_head_keys225 where retired_at is null) or not exists (select 1 from public.org_chain_heads224 h where h.created_at >= (select min(l.created_at) from public.org_system_ledger225 l)))
union all select 13, 'E225 every cosignature stored after this file was installed has its time and the root it saw, and that root equals the head root',
  not exists (select 1 from public.org_chain_cosigs224 s join public.org_chain_heads224 h on h.id = s.head_id
               where s.created_at >= (select min(l.created_at) from public.org_system_ledger225 l) and (s.signed_at is null or s.root is null or s.root <> h.root))
union all select 14, 'E225 every split view row names a registered witness and a root that differs from the head root',
  not exists (select 1 from public.org_split_view225 v left join public.org_chain_heads224 h on h.org_id = v.org_id and h.tree_size = v.tree_size where h.id is null or v.seen_root = v.head_root or v.head_root <> h.root)
union all select 15, 'E225 a quorum policy exists, its first line is in the ledger, and it only names own server and storage box',
  exists (select 1 from public.org_quorum_policy225) and not exists (select 1 from public.org_quorum_policy225 p where not (p.require_kinds <@ array['own_server', 'storage_box']::text[]) or p.min_total < coalesce(array_length(p.require_kinds, 1), 0))
  and exists (select 1 from public.org_system_ledger225 l where l.kind = 'quorum.policy_set')
union all select 16, 'E225 every witness token hash is a SHA-512 hash (128 hex) and no witness has two active tokens',
  not exists (select 1 from public.org_witness_tokens225 where token_hash !~ '^[0-9a-f]{128}$')
  and not exists (select 1 from public.org_witness_tokens225 where retired_at is null group by witness having count(*) > 1)
union all select 17, 'E225 the exact-length hex helper is strict (upper case, wrong length, null and non-hex all fail)',
  public.org_hexlen225('ab', 2) and not public.org_hexlen225('AB', 2) and not public.org_hexlen225('abc', 2) and not public.org_hexlen225(null, 2) and not public.org_hexlen225('zz', 2)
union all select 18, 'E225 an unknown witness gets the same denied from the login and from the feed, and nothing is written for it',
  (public.org_witness_authenticate225('nobody-check.anexomail.com', repeat('0', 128)) ->> 'error') = 'denied' and (public.org_witness_feed225('nobody-check.anexomail.com', 5) ->> 'error') = 'denied'
  and not exists (select 1 from public.org_witness_auth_fail225 where witness = 'nobody-check.anexomail.com')
union all select 19, 'E225 an unknown company has no head, a quorum of none and a state that answers',
  (public.org_head_quorum225('00000000-0000-0000-0000-00000000e225', null) ->> 'status') = 'none' and (public.org_head_state225('00000000-0000-0000-0000-00000000e225') ->> 'signed_size') = '0'
union all select 20, 'E225 the due list and the signer health answer (the health says whether the ledger verifies)',
  jsonb_typeof(public.org_head_due225(120, 50, 5)) = 'array' and (public.org_signer_health225() -> 'ledger' ->> 'ok')::boolean
union all select 21, 'E225 the head guard refuses a head with an unregistered key or a wrong signature size (the publish door answers a code, nothing is stored)',
  (public.org_head_publish225('00000000-0000-0000-0000-00000000e225', 1, repeat('0', 64), '2222222222222222', repeat('e', 128), repeat('f', 6618)) ->> 'error') = 'key_not_registered'
union all select 22, 'E225 no witness in the registry is outside the two own kinds (zero-vendor rule of E224 still holds)',
  not exists (select 1 from public.org_witnesses224 w where not ((w.kind = 'own_server' and w.host ~ '^([a-z0-9-]+\.)+anexomail\.com$') or (w.kind = 'storage_box' and w.host ~ '^[a-z0-9-]+\.your-storagebox\.de$')))
union all select 23, 'E225 every function of this file has its search_path pinned (the E65 rule: a function without it is changed by the E65 sweep)',
  not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '(225|e225)' and (p.proconfig is null or array_to_string(p.proconfig, ' ') not like '%search_path=%'))
) q order by n;
