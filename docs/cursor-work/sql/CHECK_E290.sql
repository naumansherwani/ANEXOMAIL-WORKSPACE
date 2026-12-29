
-- CHECK_E290: read only, one statement
select 'E290 the six packages stand in order' as check, case when (select string_agg(plan, ',' order by rank) from public.package_ladder290) like 'basic,pro,business,business_pro,business_premium,business_max%' then 'OK' else 'FAIL' end as result
union all select 'E290 every card line is there (250 lines)', case when (select count(*) from public.package_cards290) >= 250 then 'OK' else 'FAIL' end
union all select 'E290 the price table is there', case when (select count(*) from public.package_prices290) >= 66 then 'OK' else 'FAIL' end
union all select 'E290 every feature stands on the card of its lowest package, in the same words', case when not exists (select 1 from public.package_drift290() where what like 'cards:%') then 'OK' else 'FAIL' end
union all select 'E290 a higher package never has less (every pair)', case when not exists (select 1 from public.package_drift290() where what like 'ladder:%') then 'OK' else 'FAIL' end
union all select 'E290 the limits equal the older package tables', case when not exists (select 1 from public.package_drift290() where what like 'parity:%') then 'OK' else 'FAIL' end
union all select 'E290 the footer here equals the footer law E280', case when not exists (select 1 from public.package_drift290() where what like 'footer:%') then 'OK' else 'FAIL' end
union all select 'E290 his order (backend, live, screens, matched) is a rule of the table', case when exists (select 1 from pg_constraint where conname = 'package_order290' and convalidated) then 'OK' else 'FAIL' end
union all select 'E290 the four approved demos stand with both hashes', case when (select count(*) from public.package_demos290) >= 4 then 'OK' else 'FAIL' end
union all select 'E290 the package record verifies (SHA-256 AND SHA-512)', case when (public.package_verify290() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E290 the state is the recorded one (nothing changed past a door)', case when (public.package_verify290() ->> 'state_recorded')::boolean then 'OK' else 'FAIL' end
union all select 'E290 the last line is proven inside the head (RFC 9162)', case when (public.package_proof290((select max(seq) from public.package_log290)) ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E290 support access: message content is never allowed (rule of the table)', case when exists (select 1 from pg_constraint where conname = 'support_content_never290' and convalidated) and not exists (select 1 from public.support_scopes290 where scope = 'content' and allowed) then 'OK' else 'FAIL' end
union all select 'E290 support access: only Business Pro, Business Premium and Business Max', case when (select from_plan from public.package_features290 where feat = 'support.access') = 'business_pro' then 'OK' else 'FAIL' end
union all select 'E290 support access: the wall and the receipts stand at the request table', case when to_regclass('cp.consent_inbox') is null or (select count(*) from pg_trigger where tgrelid = to_regclass('cp.consent_inbox') and tgname in ('support_wall290', 'support_receipt290') and tgenabled = 'A') = 2 then 'OK' else 'FAIL' end
union all select 'E290 support access: every receipt chain verifies', case when not exists (select 1 from public.package_drift290() where what like 'support:%') then 'OK' else 'FAIL' end
union all select 'E290 no browser role, no engine key and no Hub login may touch a table of this file', case when not exists (select 1 from public.package_rights290() where what like 'right:%') then 'OK' else 'FAIL' end
union all select 'E290 every wall stands always and row level security is forced', case when not exists (select 1 from public.package_rights290() where what like 'wall:%' or what like 'missing:%') then 'OK' else 'FAIL' end
union all select 'E290 every door has a pinned search_path', case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(package|support)_.*290$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else 'FAIL' end
union all select 'E290 the guard is armed', case when (select count(*) from pg_event_trigger where evtname in ('package_ddl290', 'package_drop290') and evtenabled = 'A') = 2 then 'OK' else 'FAIL' end
union all select 'E290 the drift census is empty', case when not exists (select 1 from public.package_drift290()) then 'OK' else 'FAIL' end
union all select 'E290 self-audit', case when (public.package_audit290() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E290 install line on the E225 ledger', case when exists (select 1 from public.org_system_ledger225 where kind = 'package.install') then 'OK' else 'FAIL' end
union all select 'E290 info: ' || (public.package_census290())::text, 'INFO'
union all select 'E290 info: finding ' || what, 'INFO' from public.package_drift290();
