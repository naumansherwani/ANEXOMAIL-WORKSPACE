
-- CHECK_E241 (read only): the company row of anexomail27@gmail.com is gone, naumansherwani.founder@anexomail.com is intact, everything that went is archived. Every row must say OK.
select 'E241 the company row owned by anexomail27@gmail.com is gone (his 14 Dec 04:52 word)' as check_name,
  case when not exists (select 1 from public.organisations o join auth.users u on u.id = o.owner_id where lower(u.email) = 'anexomail27@gmail.com') then 'OK'
       else '**FAIL** still there; the door says: ' || coalesce((public.class_founder_company_remove241('anexomail27@gmail.com', 'naumansherwani.founder@anexomail.com', false))->>'refused', 'see the dry run') end as result
union all select 'E241 the company of naumansherwani.founder@anexomail.com is INTACT (his word)',
  case when exists (select 1 from public.organisations o join auth.users u on u.id = o.owner_id where lower(u.email) = 'naumansherwani.founder@anexomail.com') then 'OK' else '**FAIL**' end
union all select 'E241 the founder ACCOUNT anexomail27@gmail.com itself is untouched (only the company row went)',
  case when exists (select 1 from auth.users where lower(email) = 'anexomail27@gmail.com') and public.account_class('anexomail27@gmail.com') = 'founder' then 'OK' else '**FAIL**' end
union all select 'E241 the archive holds the removed company row and every row that went with it, each with SHA-256 AND SHA-512',
  case when exists (select 1 from public.class_removed_rows241 where src_table = 'organisations')
        and not exists (select 1 from public.class_removed_rows241 where sha256 !~ '^[0-9a-f]{64}$' or sha512 !~ '^[0-9a-f]{128}$') then 'OK' else '**FAIL**' end
union all select 'E241 the archive is append-only (update, delete and truncate walls ENABLE ALWAYS), forced row level security, no client right',
  case when (select count(*) from pg_trigger where tgrelid = 'public.class_removed_rows241'::regclass and tgname like 'class_removed_frozen241%' and tgenabled = 'A') = 2
        and (select relforcerowsecurity from pg_class where oid = 'public.class_removed_rows241'::regclass)
        and not (exists (select 1 from pg_roles where rolname = 'authenticated') and has_table_privilege('authenticated', 'public.class_removed_rows241', 'select')) then 'OK' else '**FAIL**' end
union all select 'E241 one removal line on the E225 SHA-256 AND SHA-512 chain, with the archive hashes and no address in it',
  case when exists (select 1 from public.org_system_ledger225 where kind = 'class.founder_company.removed' and payload ? 'archive_sha256' and payload ? 'archive_sha512')
        and not exists (select 1 from public.org_system_ledger225 where kind = 'class.founder_company.removed' and (subject like '%@%' or payload::text like '%@%')) then 'OK' else '**FAIL**' end
union all select 'E241 no client role can run the door or the catalog reader (anon and authenticated have no execute)',
  case when not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('class_founder_company_remove241','class_company_refs241')
         and (has_function_privilege('anon', p.oid, 'execute') or (exists (select 1 from pg_roles where rolname = 'authenticated') and has_function_privilege('authenticated', p.oid, 'execute')))) then 'OK' else '**FAIL**' end
union all select 'E241 the E240 mix census is still EMPTY and the founder still has NO LIMIT (founder with founder allowed)',
  case when (select count(*) from public.class_isolation_drift240()) = 0 and public.class_pair_ok240('founder', 'founder') then 'OK' else '**FAIL**' end
union all select 'E241 the install line is on the E225 ledger with SHA-256 AND SHA-512',
  case when exists (select 1 from public.org_system_ledger225 where kind = 'sql.install' and subject = 'E241' and payload ? 'sha256' and payload ? 'sha512') then 'OK' else '**FAIL**' end
union all select 'E241 INFO: archived rows by table (restorable)',
  'info ' || coalesce((select string_agg(src_table || ' ' || n, ', ' order by src_table) from (select src_table, count(*) n from public.class_removed_rows241 group by 1) x), 'none');
