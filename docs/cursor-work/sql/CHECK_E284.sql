
-- CHECK_E284.sql: every row must say OK. (K11.2 line K2-21, his 26 Dec 2026 11:50 word: only Business Pro, Business Premium and Business Max)
select 'the package rule has his six rows, Basic, Pro and Business carry nothing, the three Business Pro and above packages carry everything' as check_name,
       case when (select count(*) from public.trust_packages284) = 6
             and not exists (select 1 from public.trust_packages284 where plan in ('basic', 'pro', 'business') and (receipts or heads or caa_watch or mtc_watch or key_policy <> 'none'))
             and (select count(*) from public.trust_packages284 where plan in ('business_pro', 'business_premium', 'business_max') and receipts and heads and caa_watch and mtc_watch and key_policy = 'p384') = 3
            then 'OK' else 'FAIL' end as result
union all select 'the table itself refuses any part of the package for Basic, Pro and Business (constraint present)',
       case when exists (select 1 from pg_constraint where conname = 'trust_packages284_only_business_pro_up' and conrelid = 'public.trust_packages284'::regclass) then 'OK' else 'FAIL' end
union all select 'the ladder holds: a cheaper package never carries a part a dearer one lacks',
       case when not exists (select 1 from public.trust_drift284() d where d.item like 'package matrix: the ladder%') then 'OK' else 'FAIL' end
union all select 'every company receipt chain verifies (SHA-256 AND SHA-512, checked when written)',
       case when (public.trust_receipts_verify284() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'the package history chain verifies',
       case when (public.trust_history_verify284() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'every signed head equals the RFC 9162 root of its company chain',
       case when not exists (select 1 from public.trust_heads284 h where h.root <> public.mail_trust_mth273(public.trust_leaves284(h.org_id, h.size))) then 'OK' else 'FAIL' end
union all select 'every receipt digest is the sha-512 of the body it names (RFC 9530)',
       case when not exists (select 1 from public.trust_receipts284 r where public.trust_digest512_hex284(r.content_digest) is distinct from r.body512) then 'OK' else 'FAIL' end
union all select 'every receipt covers "@status" and "content-digest" (RFC 9421) and carries both signatures',
       case when not exists (select 1 from public.trust_receipts284 r where not public.trust_sig_input_ok284(r.sig_input) or not public.mail_trust_sig_shape273(r.sig)) then 'OK' else 'FAIL' end
union all select 'no receipt, head or domain reading belongs to a company outside Business Pro and above at the time of this check',
       case when not exists (select 1 from (select org_id from public.trust_receipts284 union select org_id from public.trust_domain_facts284) x
                             where not public.trust_plan_may284(public.trust_org_plan284(x.org_id))) then 'OK' else 'FAIL' end
union all select 'every wall of the six tables is ENABLE ALWAYS',
       case when not exists (select 1 from pg_trigger g join pg_class c on c.oid = g.tgrelid where c.relnamespace = 'public'::regnamespace and not g.tgisinternal and g.tgenabled <> 'A'
                              and c.relname in ('trust_packages284', 'trust_package_history284', 'trust_receipts284', 'trust_heads284', 'trust_domain_facts284', 'trust_refusals284'))
             and (select count(*) from pg_trigger g join pg_class c on c.oid = g.tgrelid where c.relnamespace = 'public'::regnamespace and not g.tgisinternal
                   and c.relname in ('trust_packages284', 'trust_package_history284', 'trust_receipts284', 'trust_heads284', 'trust_domain_facts284', 'trust_refusals284')) >= 14 then 'OK' else 'FAIL' end
union all select 'row level security is forced on the six tables',
       case when (select count(*) from pg_class c where c.relnamespace = 'public'::regnamespace and c.relrowsecurity and c.relforcerowsecurity
                   and c.relname in ('trust_packages284', 'trust_package_history284', 'trust_receipts284', 'trust_heads284', 'trust_domain_facts284', 'trust_refusals284')) = 6 then 'OK' else 'FAIL' end
union all select 'no client role holds a right on a table or may run a door',
       case when not exists (select 1 from public.trust_drift284() d where d.item like '%client role%') then 'OK' else 'FAIL' end
union all select 'every door has a pinned search_path',
       case when not exists (select 1 from public.trust_drift284() d where d.item like '%search_path%') then 'OK' else 'FAIL' end
union all select 'the engine (service role) may run the receipt, head and domain doors, but may not change the package rule',
       case when not exists (select 1 from pg_roles where rolname = 'service_role')
              or (has_function_privilege('service_role', 'public.trust_receipt_add284(uuid,text,integer,text,text,text,text,text)', 'execute')
                  and has_function_privilege('service_role', 'public.trust_head_store284(uuid,bigint,text,text)', 'execute')
                  and has_function_privilege('service_role', 'public.trust_domain_note284(text,text[],text,text,boolean,boolean,text)', 'execute')
                  and not has_function_privilege('service_role', 'public.trust_package_set284(text,boolean,boolean,boolean,text,boolean,text,boolean)', 'execute')) then 'OK' else 'FAIL' end
union all select 'the property proof holds (package ladder, CAA verdicts, digest, signature-input, key and MTC verdicts)',
       case when (public.trust_property284() ->> 'bad')::int = 0 and (public.trust_property284() ->> 'cases')::int >= 70 then 'OK' else 'FAIL' end
union all select 'parity: the package is the one E273 reads (both on E238) and the three packages are Business family in E242',
       case when (public.trust_parity284() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'the DDL guard is armed (ENABLE ALWAYS), or the database owner may not make event triggers here',
       case when (select count(*) from pg_event_trigger where evtname in ('trust_ddl284', 'trust_ddl284_drop') and evtenabled = 'A') = 2
              or not exists (select 1 from pg_roles where rolname = current_user and rolsuper) then 'OK' else 'FAIL' end
union all select 'the drift census is empty',
       case when not exists (select 1 from public.trust_drift284()) then 'OK' else 'FAIL' end
union all select 'the self-audit says all ok',
       case when (public.trust_audit284() ->> 'all_ok')::boolean then 'OK' else 'FAIL' end
union all select 'the install line is on the E225 ledger',
       case when exists (select 1 from public.org_system_ledger225 l where l.kind = 'trust.install') then 'OK' else 'FAIL' end;
