
-- CHECK E258: reads only. Every row ok = true (row 15 is an info row: numbers only).
select item, ok from (
select 1 as n, 'E258 the four tables exist: signed heads, key census, anchors, read brake' as item,
  to_regclass('public.company_account_heads258') is not null and to_regclass('public.company_head_keys258') is not null
  and to_regclass('public.company_head_anchors258') is not null and to_regclass('public.company_receipt_brake258') is not null as ok
union all select 2, 'E258 no client role has ANY right on them and the service role can not write them directly (only the doors write)',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) pr,
              unnest(array['public.company_account_heads258', 'public.company_head_keys258', 'public.company_head_anchors258', 'public.company_receipt_brake258']) t where has_table_privilege(r, t, pr))
  and not exists (select 1 from unnest(array['insert', 'update', 'delete', 'truncate']) pr,
              unnest(array['public.company_account_heads258', 'public.company_head_keys258', 'public.company_head_anchors258', 'public.company_receipt_brake258']) t where has_table_privilege('service_role', t, pr))
union all select 3, 'E258 row level security is on AND forced on the four tables, each with a RESTRICTIVE deny policy',
  (select count(*) from pg_class c where c.relname in ('company_account_heads258', 'company_head_keys258', 'company_head_anchors258', 'company_receipt_brake258') and c.relnamespace = 'public'::regnamespace
      and c.relrowsecurity and c.relforcerowsecurity) = 4
  and (select count(*) from pg_policy p where not p.polpermissive and p.polname in ('company_account_heads258_deny_client', 'company_head_keys258_deny_client', 'company_head_anchors258_deny_client', 'company_receipt_brake258_deny_client')) = 4
union all select 4, 'E258 the six wall triggers stand and are ENABLE ALWAYS (heads, key census and anchors: append-only, door only, no truncate)',
  (select count(*) from pg_trigger g where g.tgenabled = 'A' and g.tgname in ('company_heads_guard258', 'company_heads_trunc258', 'company_keys_guard258', 'company_keys_trunc258', 'company_anchors_guard258', 'company_anchors_trunc258')) = 6
union all select 5, 'E258 THE HEAD DOOR refuses a signature of the wrong shape and a signature from the future (dry run, nothing written)',
  public.company_head_store258('00000000-0000-0000-0000-000000000001', 1, repeat('a', 64), repeat('b', 128), 'v1.short', true) ->> 'reason' = 'bad_signature_shape'
  and public.company_head_store258('00000000-0000-0000-0000-000000000001', 1, repeat('a', 64), repeat('b', 128),
        'v1.0123456789abcdef.' || (extract(epoch from now())::bigint + 4000) || '.' || repeat('A', 86) || '.' || repeat('B', 4412), true) ->> 'reason' = 'signature_from_future'
union all select 6, 'E258 a stranger gets no receipt, no witness proof and learns no mailbox',
  public.company_account_receipt258('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000003') ->> 'reason' = 'not_allowed'
  and public.company_head_consistency258('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002', 1) ->> 'reason' = 'not_allowed'
  and public.company_account_owned258('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002') = '[]'::jsonb
union all select 7, 'E258 no client role may run any door, and the service role can not run the inner brake',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['public.company_head_next258(uuid)', 'public.company_head_store258(uuid,bigint,text,text,text,boolean)',
    'public.company_account_receipt258(uuid,uuid,uuid)', 'public.company_account_owned258(uuid,uuid)', 'public.company_head_consistency258(uuid,uuid,bigint,bigint)',
    'public.company_receipt_verify258(jsonb)', 'public.company_head_key_retire258(text,boolean)', 'public.company_heads_anchor258(boolean)']) f where has_function_privilege(r, f, 'execute'))
  and not has_function_privilege('service_role', 'public.company_receipt_brake_take258(uuid)', 'execute')
union all select 8, 'E258 the wall census is empty', not exists (select 1 from public.company_receipt_wall_drift258())
union all select 9, 'E258 no signed head differs from the chain: root, SHA-512, SHA-512 of the head text, the head before it, its key', not exists (select 1 from public.company_heads_drift258())
union all select 10, 'E258 no anchor differs from the heads it names or from its line on the system ledger', not exists (select 1 from public.company_anchor_drift258())
union all select 11, 'E258 THE MERKLE CODE: the E249 root of three known leaves equals the root worked out here by hand (RFC 9162)',
  public.calendar_record_mth249(array[repeat('11', 32), repeat('22', 32), repeat('33', 32)])
  = encode(sha256('\x01'::bytea || sha256('\x01'::bytea || sha256('\x00'::bytea || decode(repeat('11', 32), 'hex')) || sha256('\x00'::bytea || decode(repeat('22', 32), 'hex')))
                  || sha256('\x00'::bytea || decode(repeat('33', 32), 'hex'))), 'hex')
union all select 12, 'E258 the checkpoint shape and the anchor text are the fixed ones',
  public.company_head_checkpoint258('00000000-0000-0000-0000-000000000001', 7, repeat('00', 32)) = E'anexomail.com/company-account/00000000-0000-0000-0000-000000000001\n7\nAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=\n'
  and public.company_anchor_digest258('[{"org":"b","size":2,"root":"r2","last512":"l2"},{"org":"a","size":1,"root":"r1","last512":"l1"}]'::jsonb) = E'a:1:r1:l1\nb:2:r2:l2'
union all select 16, 'E258 THE REQUEST KEY LIFE AND THE SWEEP: an unknown key is not expired; the sweep (dry run) answers numbers and changes nothing',
  not public.company_key_expired258('00000000-0000-0000-0000-000000000001', 'never-used-key-000000')
  and (public.company_receipt_sweep258(true) ->> 'dry_run')::boolean and (public.company_receipt_sweep258(true) ->> 'read_brake_rows')::bigint >= 0
union all select 17, 'E258 THE SELF-AUDIT: every invariant is true (walls, heads, anchors, keys, the E257 chain under the heads)',
  (select bool_and(a.ok) from public.company_receipt_audit258() a)
union all select 18, 'E258 INTERNATIONAL NAMES: any script is accepted, a Latin word with a Cyrillic or Greek look-alike is refused, NFC gives one stored form',
  public.company_display_rule257('محمد') = 'ok' and public.company_display_rule257('山田太郎') = 'ok' and public.company_display_rule257('José Müller') = 'ok'
  and public.company_display_rule257('N' || chr(1072) || 'uman') = 'display_bad' and public.company_display_rule257('a@b') = 'display_bad'
  and public.company_display_nfc258('Jose' || chr(769)) = public.company_display_nfc258('Jos' || chr(233))
union all select 19, 'E258 THE PACKAGE GATE is in the database: no Business package = no sign-in switch, and the create door asks that rule',
  public.company_signin_pre257('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002', null) = 'package_not_business'
  and (select p.prosrc like '%company_signin_pre257%' from pg_proc p where p.proname = 'company_account_create257' and p.pronamespace = 'public'::regnamespace)
union all select 13, 'E258 the DDL guard stands (two event triggers, enabled)',
  (select count(*) from pg_event_trigger e where e.evtname in ('company_receipt_guard258', 'company_receipt_guard258_drop') and e.evtenabled <> 'D') = 2
union all select 14, 'E258 the install line stands on the E225 ledger with SHA-512 beside SHA-256',
  to_regclass('public.org_system_ledger225') is null
  or exists (select 1 from public.org_system_ledger225 l where l.kind = 'company.receipt.install' and length(l.payload ->> 'store_sha512') = 128)
union all select 15, 'E258 INFO ' || public.company_receipt_counts258()::text || ' company accounts=' || (select count(*) from public.company_account_setups257), true
) q order by n;
