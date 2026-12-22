
-- CHECK E257: reads only. Every row ok = true (row 14 is an info row: numbers only).
select item, ok from (
select 1 as n, 'E257 the three tables exist: the per-company ledger, the company account rows and the brake counter' as item,
  to_regclass('public.company_account_events257') is not null and to_regclass('public.company_account_setups257') is not null and to_regclass('public.company_account_brake257') is not null as ok
union all select 2, 'E257 no client role has ANY right on the tables, and the service role can not write them directly (only the doors write)',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) pr,
              unnest(array['public.company_account_events257', 'public.company_account_setups257', 'public.company_account_brake257']) t where has_table_privilege(r, t, pr))
  and not exists (select 1 from unnest(array['insert', 'update', 'delete', 'truncate']) pr,
                  unnest(array['public.company_account_events257', 'public.company_account_setups257', 'public.company_account_brake257']) t where has_table_privilege('service_role', t, pr))
union all select 3, 'E257 row level security is on AND forced on the three tables, each with a RESTRICTIVE deny policy for the client roles',
  (select count(*) from pg_class c where c.oid in ('public.company_account_events257'::regclass, 'public.company_account_setups257'::regclass, 'public.company_account_brake257'::regclass)
      and c.relrowsecurity and c.relforcerowsecurity) = 3
  and (select count(*) from pg_policy p where not p.polpermissive and p.polname in ('company_account_events257_deny_client', 'company_account_setups257_deny_client', 'company_account_brake257_deny_client')) = 3
union all select 4, 'E257 the four wall triggers stand and are ENABLE ALWAYS (ledger append-only, rows written only through a door, no truncate)',
  (select count(*) from pg_trigger g where g.tgenabled = 'A' and g.tgname in ('company_events_guard257', 'company_events_trunc257', 'company_setups_guard257', 'company_setups_trunc257')) = 4
union all select 5, 'E257 THE NAME RULES (pure): a normal name passes; an empty, malformed or role name (postmaster, abuse, noreply) is refused; look-alikes share one form',
  public.company_local_rule257('nauman') = 'ok' and public.company_local_rule257('') = 'name_required' and public.company_local_rule257('a..b') = 'invalid_local_part'
  and public.company_local_rule257('postmaster') = 'role_name' and public.company_local_rule257('noreply') = 'role_name'
  and public.company_local_canon257('n.au-ma_n') = public.company_local_canon257('nauman')
union all select 6, 'E257 THE DISPLAY NAME RULE (pure): an address, a markup character, an invisible or direction-changing character and 81 characters are refused',
  public.company_display_rule257('Nauman Sherwani') = 'ok' and public.company_display_rule257('a@b') = 'display_bad' and public.company_display_rule257('a<b>') = 'display_bad'
  and public.company_display_rule257('Nau' || chr(8238) || 'man') = 'display_bad' and public.company_display_rule257('Nau' || chr(8203) || 'man') = 'display_bad'
  and public.company_display_rule257(repeat('x', 81)) = 'display_too_long' and public.company_display_rule257('') = 'display_required'
union all select 7, 'E257 THE REQUEST KEY (Idempotency-Key): 16 to 128 characters of a closed alphabet; another payload gives another fingerprint; the name is compared without case',
  public.company_key_rule257('abcdefghijklmnop') = 'ok' and public.company_key_rule257('short') = 'key_bad' and public.company_key_rule257(null) = 'key_required'
  and public.company_key_rule257('has a space 1234567') = 'key_bad'
  and public.company_fingerprint257('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000003', 'A', 'N', true)
    = public.company_fingerprint257('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000003', 'a ', 'N', true)
  and public.company_fingerprint257('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000003', 'a', 'N', true)
    <> public.company_fingerprint257('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000003', 'a', 'N', false)
union all select 8, 'E257 the LIVE create door keeps every rule: manager only, the key (replay, key_reused, key_in_use), verified domain, look-alike, brake, ONE inner block (all or nothing)',
  (select p.prosrc like '%company_manager257%' and p.prosrc like '%key_reused%' and p.prosrc like '%key_in_use%' and p.prosrc like '%replayed%' and p.prosrc like '%domain_not_verified%'
          and p.prosrc like '%address_too_similar%' and p.prosrc like '%company_brake_take257%' and p.prosrc like '%P0A57%' and p.prosrc like '%sign_in_name_add242%'
          and p.prosrc like '%org_address_create%'
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'company_account_create257')
union all select 9, 'E257 THE DELIVERY TICK is proven by the mail itself: the state door looks for the welcome mail''s own message id among the incoming mail of the same company',
  (select p.prosrc like '%m.message_id = s.welcome_mid%' and p.prosrc like '%m.org_id = p_org%' and p.prosrc like '%welcome.delivered%'
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'company_account_state257')
union all select 10, 'E257 the refusals answer as data on THIS database: a stranger gets not_allowed from every door, an unknown company account gets not_found',
  public.company_account_create257(gen_random_uuid(), gen_random_uuid(), gen_random_uuid(), 'x', 'X', false, 'abcdefghijklmnop') ->> 'reason' = 'not_allowed'
  and public.company_account_offer257(gen_random_uuid(), gen_random_uuid()) ->> 'reason' = 'not_allowed'
  and public.company_account_check257(gen_random_uuid(), gen_random_uuid(), gen_random_uuid(), 'x') ->> 'reason' = 'not_allowed'
  and public.company_account_state257(gen_random_uuid(), gen_random_uuid(), gen_random_uuid()) ->> 'reason' = 'not_found'
  and public.company_account_retry257(gen_random_uuid(), gen_random_uuid(), gen_random_uuid()) ->> 'reason' = 'not_found'
  and public.company_account_welcome_mark257(gen_random_uuid(), gen_random_uuid(), true, null) ->> 'reason' = 'not_found'
union all select 11, 'E257 no client role can run a door, and nobody but the database owner can run the inner ledger writer or the brake',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['company_account_create257(uuid,uuid,uuid,text,text,boolean,text)', 'company_account_state257(uuid,uuid,uuid)',
     'company_account_retry257(uuid,uuid,uuid)', 'company_account_welcome_mark257(uuid,uuid,boolean,text)', 'company_account_offer257(uuid,uuid)', 'company_account_check257(uuid,uuid,uuid,text)',
     'company_event_append257(uuid,text,uuid,uuid,jsonb)', 'company_brake_take257(uuid,uuid)']) f where has_function_privilege(r, 'public.' || f, 'execute'))
  and not has_function_privilege('service_role', 'public.company_event_append257(uuid,text,uuid,uuid,jsonb)', 'execute')
  and not has_function_privilege('service_role', 'public.company_brake_take257(uuid,uuid)', 'execute')
  and has_function_privilege('service_role', 'public.company_account_create257(uuid,uuid,uuid,text,text,boolean,text)', 'execute')
union all select 12, 'E257 every company chain verifies (SHA-256 AND SHA-512), no ledger line holds an address, the drift census is EMPTY on the live data',
  (public.company_events_verify257(null) ->> 'ok')::boolean and not exists (select 1 from public.company_account_events257 e where position('@' in e.detail::text) > 0)
  and not exists (select 1 from public.company_account_drift257())
union all select 13, 'E257 the wall census is EMPTY, the DDL guard is armed (or the platform forbids event triggers), the install line is on the E225 ledger with both hashes',
  not exists (select 1 from public.company_account_wall_drift257())
  and ((select count(*) from pg_event_trigger t where t.evtname in ('company_account_guard257', 'company_account_guard257_drop') and t.evtenabled <> 'D') in (0, 2))
  and public.company_account_install_ok257()
union all select 14, 'E257 INFO: ' || public.company_account_counts257()::text, true
) q order by n;
