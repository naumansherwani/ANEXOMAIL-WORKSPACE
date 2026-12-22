
-- CHECK_E265: the part manifest, the RFC 9162 file root, the company chain and the signed heads of large attachments (Business and above). Read only.
select 'E265 four tables, forced row level security' as check_name,
       case when (select count(*) from pg_class where oid in (to_regclass('public.attach_uploads265'), to_regclass('public.attach_upload_parts265'),
                  to_regclass('public.attach_ledger265'), to_regclass('public.attach_heads265')) and relforcerowsecurity) = 4 then 'OK' else 'FAIL' end as result
union all
select 'E265 no client right on the four tables (anon, authenticated) and the service role cannot write them directly',
       case when not exists (select 1 from public.attach_drift265() d where d.issue in ('client_right', 'writer_open')) then 'OK' else 'FAIL' end
union all
select 'E265 eight walls ENABLE ALWAYS (uploads, parts, chain, heads and their truncate walls)',
       case when (select count(*) from pg_trigger where tgname like 'attach\_%265' and tgenabled = 'A') = 8 then 'OK' else 'FAIL' end
union all
select 'E265 package rule: Business, Business Pro, Business Premium, Business Max send in parts; Basic and Pro keep the single upload',
       case when public.attach_plan_ok265('business') and public.attach_plan_ok265('business_pro') and public.attach_plan_ok265('business_premium')
                 and public.attach_plan_ok265('business_max') and not public.attach_plan_ok265('basic') and not public.attach_plan_ok265('pro') then 'OK' else 'FAIL' end
union all
select 'E265 RFC 9162 Merkle root and inclusion proofs (trees of 1 to 24 leaves, wrong leaf, index and root refused)',
       case when public.attach_merkle_property265() then 'OK' else 'FAIL' end
union all
select 'E265 roads: webtransport, http3, moq named; WebSocket refused',
       case when public.attach_road_ok265('webtransport') and public.attach_road_ok265('http3') and public.attach_road_ok265('moq') and not public.attach_road_ok265('websocket') then 'OK' else 'FAIL' end
union all
select 'E265 data drift census is EMPTY (file root = root of its parts, every part and every done has its chain line, chains verify)',
       case when not exists (select 1 from public.attach_drift265()) then 'OK' else 'FAIL' end
union all
select 'E265 every company chain verifies with SHA-256 AND SHA-512',
       case when coalesce((select bool_and(v.ok) from (select distinct org_id from public.attach_ledger265) o, lateral public.attach_verify265(o.org_id) v), true) then 'OK' else 'FAIL' end
union all
select 'E265 doors refuse as data (a bad upload id, a bad road)',
       case when (public.attach_upload_begin265(null, null, 'X', 1, 1, 'a', 'a/b', 'http3'))->>'reason' = 'bad_upload_id'
                 and (public.attach_part_record265(null, md5('e265check'), 0, 1, md5('a') || md5('b'), repeat('a', 128), 'websocket'))->>'reason' = 'bad_road' then 'OK' else 'FAIL' end
union all
select 'E265 no client may run a door (anon, authenticated)',
       case when not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                              where n.nspname = 'public' and p.proname like 'attach\_%265'
                                and (has_function_privilege('anon', p.oid, 'EXECUTE') or has_function_privilege('authenticated', p.oid, 'EXECUTE'))) then 'OK' else 'FAIL' end
union all
select 'E265 the chain writer is runnable by nobody from outside (not even the service role)',
       case when not has_function_privilege('service_role', 'public.attach_ledger_add265(uuid,text,text,integer,bigint,text,text,text)', 'EXECUTE') then 'OK' else 'FAIL' end
union all
select 'E265 every function has its search_path pinned',
       case when not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                              where n.nspname = 'public' and p.proname like 'attach\_%265'
                                and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else 'FAIL' end
union all
select 'E265 parity: never writes mail_attachments, only Business packages ever begin',
       case when public.attach_parity265() then 'OK' else 'FAIL' end
union all
select 'E265 DDL guard exists (event trigger attach_ddl265)',
       case when exists (select 1 from pg_event_trigger where evtname = 'attach_ddl265' and evtenabled <> 'D') then 'OK' else 'FAIL' end
union all
select 'E265 head door refuses a signature out of shape',
       case when (public.attach_head_store265(gen_random_uuid(), 1, md5('a') || md5('b'), repeat('a', 128), 'v1.x'))->>'error' = 'bad_signature_shape' then 'OK' else 'FAIL' end
union all
select 'E265 joined with E264: E264 is present and both DDL guards are armed',
       case when to_regprocedure('public.mail_html_verify264(uuid)') is not null
             and (select count(*) = 2 from pg_event_trigger where evtname in ('mail_html_ddl264', 'attach_ddl265') and evtenabled <> 'D') then 'OK' else 'FAIL' end
union all
select 'E265 joined census: every company has BOTH chains whole (E264 formatted mail and E265 attachments, SHA-256 AND SHA-512)',
       case when not exists (select 1 from public.attach_mail_drift265()) then 'OK' else 'FAIL' end
union all
select 'E265 joined audit (E264 + E265 self-audits, joined drift, guards) is all true',
       case when (public.attach_mail_audit265())->>'all_ok' = 'true' then 'OK' else 'FAIL' end
union all
select 'E265 info: uploads, done, signed heads', (select count(*) from public.attach_uploads265)::text || ' / '
       || (select count(*) from public.attach_uploads265 where state = 'done')::text || ' / ' || (select count(*) from public.attach_heads265)::text;
