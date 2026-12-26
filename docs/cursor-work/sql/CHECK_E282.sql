
-- CHECK_E282.sql: every row must say OK. (K11.1 V14-8 and V14-9: witness b cosigns the key copy head, the alert mail carries the same number; his 26 Dec 2026 05:36 word)
select 'the tree equals the RFC 6962 reference tree of 8 leaves' as check_name,
       case when encode(public.attach_vault_mth282('sha256', (select array_agg(public.attach_vault_leaf282('sha256', decode(x, 'hex')) order by o)
            from unnest(array['', '00', '10', '2021', '3031', '40414243', '5051525354555657', '606162636465666768696a6b6c6d6e6f']) with ordinality u(x, o))), 'hex')
            = '5dc9da79a70659a9ad559cb701ded9a2ab9d823aad2f4960cfe370eff4604328' then 'OK' else 'FAIL' end as result
union all select 'the checkpoint of the record is the head the Hub card draws (AD85 parity, or the Hub is not installed here)',
       case when (public.attach_vault_hub_parity282() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'the checkpoint text is C2SP tlog-checkpoint with the key copy origin',
       case when public.attach_vault_checkpoint282(null) ->> 'text' like E'anexomail.com/attachment-key-copy\n%' then 'OK' else 'FAIL' end
union all select 'every cosignature chain verifies (SHA-256 AND SHA-512)',
       case when (public.attach_vault_cosig_verify282() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'every wall of the five tables is ENABLE ALWAYS',
       case when (select count(*) from pg_trigger g join pg_class c on c.oid = g.tgrelid where c.relnamespace = 'public'::regnamespace
                   and c.relname in ('attach_vault_cosig282', 'attach_vault_split282', 'attach_vault_mail282', 'attach_vault_mailto282', 'attach_vault_refusal282')
                   and not g.tgisinternal and g.tgenabled = 'A') = 10 then 'OK' else 'FAIL' end
union all select 'row level security is forced with a RESTRICTIVE deny on the five tables',
       case when (select count(*) from pg_class c where c.relnamespace = 'public'::regnamespace and c.relrowsecurity and c.relforcerowsecurity
                   and c.relname in ('attach_vault_cosig282', 'attach_vault_split282', 'attach_vault_mail282', 'attach_vault_mailto282', 'attach_vault_refusal282')) = 5
             and (select count(*) from pg_policies where schemaname = 'public' and permissive = 'RESTRICTIVE'
                   and tablename in ('attach_vault_cosig282', 'attach_vault_split282', 'attach_vault_mail282', 'attach_vault_mailto282', 'attach_vault_refusal282')) = 5 then 'OK' else 'FAIL' end
union all select 'no client role may read a table or run a function of E282',
       case when not exists (select 1 from public.attach_vault_drift282() where what like 'a client role%') then 'OK' else 'FAIL' end
union all select 'the engine (service_role) may run the witness and mail doors',
       case when not exists (select 1 from pg_roles where rolname = 'service_role')
              or (has_function_privilege('service_role', 'public.attach_vault_cosign282(text,bigint,bigint,text,bigint,text,text,text)', 'execute')
                  and has_function_privilege('service_role', 'public.attach_vault_witness_feed282(text)', 'execute')
                  and has_function_privilege('service_role', 'public.attach_vault_mail_due282(integer)', 'execute')
                  and has_function_privilege('service_role', 'public.attach_vault_mail_done282(bigint,integer,text,text,text)', 'execute')) then 'OK' else 'FAIL' end
union all select 'the Hub read role may read only the witnessed answer',
       case when not exists (select 1 from pg_roles where rolname = 'cp_lookup')
              or (has_function_privilege('cp_lookup', 'public.attach_vault_witnessed282()', 'execute')
                  and not has_function_privilege('cp_lookup', 'public.attach_vault_cosign282(text,bigint,bigint,text,bigint,text,text,text)', 'execute')) then 'OK' else 'FAIL' end
union all select 'every function of E282 has a pinned search_path',
       case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^attach_vault_[a-z_0-9]*282$'
                              and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else 'FAIL' end
union all select 'the DDL guard is armed (ENABLE ALWAYS, or event triggers are not allowed here)',
       case when not exists (select 1 from pg_event_trigger where evtname in ('attach_vault_ddl282', 'attach_vault_ddl282_drop') and evtenabled <> 'A') then 'OK' else 'FAIL' end
union all select 'every alert of the last day is on the mail list with its head number',
       case when not exists (select 1 from public.attach_vault_alert281 a where a.opened_at between now() - interval '1 day' and now() - interval '30 minutes'
                              and not exists (select 1 from public.attach_vault_mail282 m where m.alert_id = a.id)) then 'OK' else 'FAIL' end
union all select 'no mail is marked sent without the hashes of its signed text',
       case when not exists (select 1 from public.attach_vault_mail282 where state = 'sent' and (msg256 is null or msg512 is null)) then 'OK' else 'FAIL' end
union all select 'the drift census is empty and the self-audit agrees',
       case when (public.attach_vault_audit282() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'the install line is on the E225 system ledger (or that ledger does not exist here)',
       case when to_regclass('public.org_system_ledger225') is null or exists (select 1 from public.org_system_ledger225 where kind = 'vault.witness282') then 'OK' else 'FAIL' end
union all select 'every alert on the Hub chart stands on the chained E281 record and the Hub count equals the record (no made-up number)',
       case when (public.attach_vault_alerts_real282(30) ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'info: witnessed now ' || coalesce((public.attach_vault_witnessed282() ->> 'witnessed_now'), '0') || ' of ' || coalesce((public.attach_vault_witnessed282() ->> 'witnesses'), '0')
                 || ', head ' || coalesce((public.attach_vault_witnessed282() ->> 'size'), '0') || ' mark ' || coalesce((public.attach_vault_witnessed282() ->> 'mark'), '-'), 'OK';
