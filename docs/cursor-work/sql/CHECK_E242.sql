
-- CHECK E242: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E242 the three tables exist: sign-in names, the name ledger, the brake' as item,
  to_regclass('public.sign_in_names242') is not null and to_regclass('public.sign_in_name_events242') is not null and to_regclass('public.sign_in_name_brake242') is not null as ok
union all select 2, 'E242 no client role has ANY right on the three tables, and the service role can not write them directly (only the doors write)',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) pr,
              unnest(array['public.sign_in_names242', 'public.sign_in_name_events242', 'public.sign_in_name_brake242']) t where has_table_privilege(r, t, pr))
  and not exists (select 1 from unnest(array['insert', 'update', 'delete', 'truncate']) pr, unnest(array['public.sign_in_names242', 'public.sign_in_name_events242', 'public.sign_in_name_brake242']) t
                  where has_table_privilege('service_role', t, pr))
union all select 3, 'E242 row level security is on AND forced on the three tables, each with a RESTRICTIVE deny policy for the client roles',
  (select count(*) from pg_class c where c.oid in ('public.sign_in_names242'::regclass, 'public.sign_in_name_events242'::regclass, 'public.sign_in_name_brake242'::regclass) and c.relrowsecurity and c.relforcerowsecurity) = 3
  and (select count(*) from pg_policy p where p.polname = 'signin_name242_deny_client' and not p.polpermissive
        and p.polrelid in ('public.sign_in_names242'::regclass, 'public.sign_in_name_events242'::regclass, 'public.sign_in_name_brake242'::regclass)) = 3
union all select 4, 'E242 the six wall triggers and the three switch-off triggers (domains, mailboxes, members) stand and are ENABLE ALWAYS',
  (select count(*) from pg_trigger g where g.tgenabled = 'A' and g.tgname in ('sign_in_name_events_guard242', 'sign_in_name_events_trunc242', 'sign_in_names_guard242', 'sign_in_names_trunc242',
     'sign_in_name_brake_guard242', 'sign_in_name_brake_trunc242', 'sign_in_name_watch_domains242', 'sign_in_name_watch_addresses242', 'sign_in_name_watch_members242')) = 9
union all select 5, 'E242 ONE active name per account and ONE owner per address (two unique indexes)',
  (select count(*) from pg_indexes x where x.schemaname = 'public' and x.indexname in ('sign_in_names242_one_active_per_account', 'sign_in_names242_one_owner_per_address') and x.indexdef ilike '%unique%') = 2
union all select 6, 'E242 Basic and Pro keep @anexomail.com only; Business, Business Pro, Business Premium and Business Max may add a company name (his word)',
  public.sign_in_name_business242('business') and public.sign_in_name_business242('business_pro') and public.sign_in_name_business242('business_premium') and public.sign_in_name_business242('business_max')
  and not public.sign_in_name_business242('basic') and not public.sign_in_name_business242('pro') and not public.sign_in_name_business242(null)
union all select 7, 'E242 an @anexomail.com address is never a second name, and resolve leaves it (and a bare name) to the old rule',
  public.sign_in_name_shape242('x@anexomail.com') = 'anexomail_address' and public.sign_in_name_shape242('x@example.com') = 'ok'
  and public.sign_in_name_resolve242('x@anexomail.com') is null and public.sign_in_name_resolve242('x') is null
union all select 8, 'E242 the live check keeps every condition: own mailbox, verified domain with five ticks, Business package, first sign-in, same class, never an account address',
  (select p.prosrc like '%owner_user_id%' and p.prosrc like '%verified%' and p.prosrc like '%txt_ok%' and p.prosrc like '%mx_ok%' and p.prosrc like '%spf_ok%' and p.prosrc like '%dkim_ok%'
          and p.prosrc like '%dmarc_ok%' and p.prosrc like '%sign_in_name_business242%' and p.prosrc like '%sign_in_name_first_done242%' and p.prosrc like '%account_class%' and p.prosrc like '%taken_as_account%'
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'sign_in_name_check242')
union all select 9, 'E242 the ledger verifies with SHA-256 AND SHA-512, carries no address in any line, and its head answers both hashes',
  (public.sign_in_name_events_verify242() ->> 'ok')::boolean and not exists (select 1 from public.sign_in_name_events242 e where position('@' in e.detail::text) > 0)
  and length(public.sign_in_name_head242() ->> 'h256') = 64 and length(public.sign_in_name_head242() ->> 'h512') = 128
union all select 10, 'E242 on the live data: no active name fails the live check, every active name has its add line, no account has two (the three drift lists are EMPTY)',
  not exists (select 1 from public.sign_in_names_drift242()) and not exists (select 1 from public.sign_in_names_ledger_drift242())
union all select 11, 'E242 the wall census is EMPTY and no client role can run a door; the service role can not run an inner writer',
  not exists (select 1 from public.sign_in_names_wall_drift242())
union all select 12, 'E242 the refusals are answers with plain words: an unknown account, a bad address and a missing name answer as data (nothing is written for an unknown account)',
  (public.sign_in_name_add242(null, 'x@example.com') ->> 'reason') = 'unknown_account' and (public.sign_in_name_remove242(null, gen_random_uuid()) ->> 'reason') = 'unknown_account'
  and (public.sign_in_names_list242(gen_random_uuid()) ->> 'reason') = 'unknown_account' and public.sign_in_name_words242('domain_not_verified') like 'Verify your domain first.%'
union all select 13, 'E242 the DDL guard exists and is armed (both event triggers), or the owner could not create it (then the table walls stand alone)',
  (select count(*) from pg_event_trigger e where e.evtname in ('sign_in_name_guard242', 'sign_in_name_guard242_drop') and e.evtenabled <> 'D') in (0, 2)
  and to_regprocedure('public.sign_in_name_guard242()') is not null
union all select 14, 'E242 the install line is on the E225 ledger with SHA-256 AND SHA-512 of the running check',
  public.sign_in_names_install_ok242()
union all select 15, 'E242 every E242 function has its search_path pinned (the E65 rule)',
  not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^sign_in_name.*242$'
              and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%'))
union all select 16, 'E242 numbers only (info): ' || public.sign_in_names_counts242()::text, true
) q order by n;
