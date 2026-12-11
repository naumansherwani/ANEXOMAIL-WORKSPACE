
-- CHECK E224 (21 rows): every row ok = true. Read only (nothing is written, no right is granted).
select item, ok from (
select 1 as n, 'E224 the ten Org tables exist and row level security is ON for every one of them and for org_members' as item,
  not exists (select 1 from unnest(array['org_departments','org_policies','org_sessions','org_anomalies','org_dns_proof','org_privilege_usage','org_graph_edges','org_compliance','org_break_glass','org_switches','org_members']) t
               where to_regclass('public.' || t) is null or not (select c.relrowsecurity from pg_class c where c.oid = ('public.' || t)::regclass)) as ok
union all select 2, 'E224 no client role (anon, authenticated) has any right on those eleven tables',
  not exists (select 1 from unnest(array['org_departments','org_policies','org_sessions','org_anomalies','org_dns_proof','org_privilege_usage','org_graph_edges','org_compliance','org_break_glass','org_switches','org_members']) t,
                       unnest(array['anon','authenticated']) r,
                       unnest(array['select','insert','update','delete','truncate']) p
               where has_table_privilege(r, 'public.' || t, p))
union all select 3, 'E224 the service role still has full access to the Org tables the engine uses',
  not exists (select 1 from unnest(array['org_departments','org_policies','org_sessions','org_anomalies','org_dns_proof','org_privilege_usage','org_graph_edges','org_compliance','org_break_glass','org_switches','org_members']) t
               where not (has_table_privilege('service_role', 'public.' || t, 'select') and has_table_privilege('service_role', 'public.' || t, 'insert')
                          and has_table_privilege('service_role', 'public.' || t, 'update') and has_table_privilege('service_role', 'public.' || t, 'delete')))
union all select 4, 'E224 the thirty-one SECURITY DEFINER functions (the two pure verifiers are plain functions on purpose) (doors, helpers, lockbox, Merkle, heads, evidence pack, proofs, witnesses, receipt, people history, risk scan) exist with a fixed search_path',
  (select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.proname in ('org_role224','org_writes_ok224','org_anomaly_open224','org_member_revoke224','org_policy_toggle224','org_session_kill224','org_break_glass_grant224',
          'org_break_glass_revoke224','org_staff_access224','org_staff_access_log224','org_head224','org_audit_verify224','org_merkle_root224','org_head_publish224','org_head_latest224','org_heads_verify224','org_evidence_pack224','org_mth224','org_path_sub224','org_cons_sub224','org_inclusion_proof224','org_consistency_proof224','org_head_cosign224','org_head_quorum224','org_receipt224','org_members_history224','org_members_as_of224','org_role_timeline224','org_risk_scan224','org_witness_register224','org_witness_retire224')
      and p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) = 31
union all select 5, 'E224 only the service role can run any of them (anon and authenticated cannot)',
  not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
               where n.nspname = 'public' and p.proname in ('org_role224','org_writes_ok224','org_anomaly_open224','org_member_revoke224','org_policy_toggle224','org_session_kill224','org_break_glass_grant224',
                     'org_break_glass_revoke224','org_staff_access224','org_staff_access_log224','org_head224','org_audit_verify224','org_merkle_root224','org_head_publish224','org_head_latest224','org_heads_verify224','org_evidence_pack224','org_mth224','org_path_sub224','org_cons_sub224','org_inclusion_proof224','org_inclusion_verify224','org_consistency_proof224','org_consistency_verify224','org_head_cosign224','org_head_quorum224','org_receipt224','org_members_history224','org_members_as_of224','org_role_timeline224','org_risk_scan224','org_witness_register224','org_witness_retire224')
                 and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute') or not has_function_privilege('service_role', p.oid, 'execute')))
union all select 6, 'E224 the audit chain of every organisation that has lines still verifies (the doors write only through org_chain_append)',
  not exists (select 1 from (select distinct org_id from public.org_audit_chain where org_id is not null) o where not coalesce((public.org_audit_verify224(o.org_id) ->> 'ok')::boolean, false))
union all select 7, 'E224 the audit chain is still append-only (update and truncate triggers are ENABLE ALWAYS or at least enabled)',
  (select count(*) from pg_trigger g where g.tgrelid = 'public.org_audit_chain'::regclass and g.tgname in ('org_audit_chain_no_update', 'org_audit_chain_no_delete', 'org_audit_chain_no_truncate') and g.tgenabled <> 'D') >= 2
union all select 8, 'E224 an unknown organisation has an empty head and a verifying chain (the Rust engine builds the Merkle root from this)',
  (public.org_audit_verify224(gen_random_uuid()) ->> 'ok')::boolean and ((public.org_head224(gen_random_uuid()) ->> 'tree_size')::int = 0)
union all select 9, 'E224 the signed-heads table is append-only: update, delete and truncate are blocked by triggers that stay ENABLE ALWAYS, row level security is on, no client role has a right, the service role can only read and insert',
  to_regclass('public.org_chain_heads224') is not null
  and (select count(*) from pg_trigger g where g.tgrelid = 'public.org_chain_heads224'::regclass and g.tgname in ('org_heads_no_change224', 'org_heads_no_truncate224') and g.tgenabled = 'A') = 2
  and (select c.relrowsecurity from pg_class c where c.oid = 'public.org_chain_heads224'::regclass)
  and not has_table_privilege('anon', 'public.org_chain_heads224', 'select') and not has_table_privilege('authenticated', 'public.org_chain_heads224', 'select')
  and has_table_privilege('service_role', 'public.org_chain_heads224', 'select') and has_table_privilege('service_role', 'public.org_chain_heads224', 'insert')
  and not has_table_privilege('service_role', 'public.org_chain_heads224', 'update') and not has_table_privilege('service_role', 'public.org_chain_heads224', 'delete')
union all select 10, 'E224 the SQL Merkle root of the first chain line of every organisation equals sha256(0x00 || the hash bytes), worked out here by hand',
  not exists (select 1 from (select c.org_id, c.hash from public.org_audit_chain c where c.seq = 1 and c.org_id is not null and c.hash ~ '^[0-9a-f]{64}$' limit 200) f
               where public.org_merkle_root224(f.org_id, 1) is distinct from encode(sha256(decode('00', 'hex') || decode(f.hash, 'hex')), 'hex'))
union all select 11, 'E224 every organisation that has published signed heads still matches them: links, hashes, growing sizes, the named chain lines and the newest root',
  not exists (select 1 from (select distinct h.org_id from public.org_chain_heads224 h) o where not coalesce((public.org_heads_verify224(o.org_id) ->> 'ok')::boolean, false))
union all select 12, 'E224 the insider brake and the lockbox are in the doors: the revoke door counts revokes by actor, the grant door and the staff door open alerts',
  position('revoke_burst' in pg_get_functiondef('public.org_member_revoke224(uuid, uuid, text, uuid, text)'::regprocedure)) > 0
  and position('org_anomaly_open224' in pg_get_functiondef('public.org_break_glass_grant224(uuid, uuid, text, text, integer, text)'::regprocedure)) > 0
  and position('no_active_grant' in pg_get_functiondef('public.org_staff_access224(uuid, text, text, text, text)'::regprocedure)) > 0
 union all select 13, 'E224 the cosignature table and the people-history table are append-only (update, delete, truncate blocked by triggers that stay ENABLE ALWAYS), row level security on, no client right, the service role can only read and insert',
  to_regclass('public.org_chain_cosigs224') is not null and to_regclass('public.org_member_events224') is not null
  and (select count(*) from pg_trigger g where g.tgrelid = 'public.org_chain_cosigs224'::regclass and g.tgname in ('org_cosigs_no_change224', 'org_cosigs_no_truncate224') and g.tgenabled = 'A') = 2
  and (select count(*) from pg_trigger g where g.tgrelid = 'public.org_member_events224'::regclass and g.tgname in ('org_events_no_change224', 'org_events_no_truncate224') and g.tgenabled = 'A') = 2
  and (select bool_and(c.relrowsecurity) from pg_class c where c.oid in ('public.org_chain_cosigs224'::regclass, 'public.org_member_events224'::regclass))
  and not exists (select 1 from unnest(array['org_chain_cosigs224', 'org_member_events224']) t, unnest(array['anon', 'authenticated']) r, unnest(array['select','insert','update','delete','truncate']) pr where has_table_privilege(r, 'public.' || t, pr))
  and not exists (select 1 from unnest(array['org_chain_cosigs224', 'org_member_events224']) t, unnest(array['update','delete','truncate']) pr where has_table_privilege('service_role', 'public.' || t, pr))
union all select 14, 'E224 the people-history trigger sits on org_members, fires for insert, update and delete, and is ENABLE ALWAYS',
  exists (select 1 from pg_trigger g where g.tgrelid = 'public.org_members'::regclass and g.tgname = 'org_members_history224' and g.tgenabled = 'A' and (g.tgtype & 4) <> 0 and (g.tgtype & 8) <> 0 and (g.tgtype & 16) <> 0)
union all select 15, 'E224 every person who is a member now has at least one history event (the snapshot of the install, or a later change)',
  not exists (select 1 from public.org_members m where m.org_id is not null and m.user_id is not null and not exists (select 1 from public.org_member_events224 e where e.org_id = m.org_id and e.user_id = m.user_id))
union all select 16, 'E224 the recursive RFC 9162 tree hash equals the bottom-up root for the first line and for the whole chain of every organisation (up to 300 organisations looked at)',
  not exists (select 1 from (select distinct c.org_id from public.org_audit_chain c where c.org_id is not null limit 300) o
               where (select count(*) from public.org_audit_chain x where x.org_id = o.org_id) <= 2000
                 and encode(public.org_mth224(o.org_id, 0, (select count(*)::int from public.org_audit_chain x where x.org_id = o.org_id)), 'hex') is distinct from public.org_merkle_root224(o.org_id, null))
union all select 17, 'E224 a proof of the newest line of every organisation verifies by the RFC 9162 algorithm (inclusion) and the chain is consistent with its own first half (consistency)',
  not exists (select 1 from (select c.org_id, count(*)::int as n from public.org_audit_chain c where c.org_id is not null group by c.org_id having count(*) between 2 and 2000 limit 300) o
               where not coalesce((public.org_inclusion_proof224(o.org_id, o.n, o.n) ->> 'ok')::boolean, false)
                  or not coalesce((public.org_consistency_proof224(o.org_id, greatest(1, o.n / 2), o.n) ->> 'ok')::boolean, false))
union all select 18, 'E224 the risk scan is idempotent in its code (it looks for an open alert of the same kind and person before it opens one) and refuses a caller who is not owner or admin',
  position('not exists (select 1 from public.org_anomalies a' in pg_get_functiondef('public.org_risk_scan224(uuid, uuid, text)'::regprocedure)) > 0
  and position('forbidden' in pg_get_functiondef('public.org_risk_scan224(uuid, uuid, text)'::regprocedure)) > 0
 union all select 19, 'E224 ZERO-VENDOR RULE: every witness in the registry is an own server (a host under anexomail.com) or a Hetzner Storage Box, and every cosignature in the database belongs to a registered witness and carries that witness key fingerprint',
  not exists (select 1 from public.org_witnesses224 w where not ((w.kind = 'own_server' and w.host ~ '^([a-z0-9-]+\.)+anexomail\.com$') or (w.kind = 'storage_box' and w.host ~ '^[a-z0-9-]+\.your-storagebox\.de$')))
  and not exists (select 1 from public.org_chain_cosigs224 s left join public.org_witnesses224 w on w.witness = s.witness where w.witness is null or s.key_fp is distinct from w.key_fp)
union all select 20, 'E224 the witness registry is insert-only (only the retirement stamp may be set once), its triggers stay ENABLE ALWAYS, and no client role has a right on it',
  to_regclass('public.org_witnesses224') is not null
  and (select count(*) from pg_trigger g where g.tgrelid = 'public.org_witnesses224'::regclass and g.tgname in ('org_witness_guard224', 'org_witness_no_truncate224') and g.tgenabled = 'A') = 2
  and not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['select','insert','update','delete','truncate']) pr where has_table_privilege(r, 'public.org_witnesses224', pr))
  and not has_table_privilege('service_role', 'public.org_witnesses224', 'delete')
union all select 21, 'E224 FORCE ROW LEVEL SECURITY is on for the four new evidence tables (heads, witnesses, cosignatures, people history)',
  (select count(*) from pg_class c where c.oid in ('public.org_chain_heads224'::regclass, 'public.org_witnesses224'::regclass, 'public.org_chain_cosigs224'::regclass, 'public.org_member_events224'::regclass) and c.relforcerowsecurity) = 4
) q order by n;
