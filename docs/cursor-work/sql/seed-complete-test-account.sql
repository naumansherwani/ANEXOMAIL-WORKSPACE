-- seed-complete-test-account.sql — 16 Dec 2026 (his 04:40 and 04:44 words: BASIC NAHI HUWA; LOOPHOLE HAI AUTOFIX KERO).
-- NOT an E-file: it changes no schema, no function, no rule. It is the E28 seed steps 2 to 5, word for word, for an account
-- whose auth row ALREADY exists (max-account.sh used to skip E28 whenever the auth row existed, which left basic.test half made:
-- no profile kind, no address claim, no company, no plan, so the app showed "Choose your plan").
-- Runs ONLY for a REGISTERED test name (E76 account_class = test) of max-account.sh's own list, ONLY while the account still lacks
-- its plan entitlement, in ONE transaction; any refusal rolls everything back. A real customer is never touched.
\set ON_ERROR_STOP on
set search_path = public, extensions;
begin;
select id as uid, gen_random_uuid() as oid, lower(:'handle') || '@anexomail.com' as em
  from auth.users where lower(email) = lower(:'handle') || '@anexomail.com' \gset
select (public.account_class(:'em') = 'test') as is_test,
       not exists (select 1 from public.entitlement_state e where e.user_id = :'uid') as needs \gset
\if :is_test
\else
  \echo 'NOT A TEST NAME -- kuch nahi badla'
  rollback; \quit
\endif
\if :needs
\else
  \echo 'ALREADY COMPLETE -- kuch nahi badla'
  rollback; \quit
\endif
select left(trim(both '-' from regexp_replace(lower(:'org'), '[^a-z0-9]+', '-', 'g')), 40)
       || '-' || left(:'uid', 8) as slug \gset

\o /dev/null
-- 2) profile + role + plumbing row (E28 step 2)
insert into public.account_profiles (user_id, email, legal_name, display_name, preferences, onboarded)
values (:'uid', :'em', :'nm', :'nm', '{"workspace_kind":"business"}', true)
on conflict (user_id) do update
  set preferences = coalesce(account_profiles.preferences, '{}'::jsonb) || '{"workspace_kind":"business"}',
      onboarded = true, updated_at = now();
insert into public.user_roles (user_id, role) values (:'uid', 'user') on conflict do nothing;
select public.ensure_trial_account_row(:'uid', :'em', 'email');
\o

-- 3) address claim, only when the trial row has no address yet (E28 step 3)
select exists (select 1 from public.trial_accounts t where t.user_id = :'uid' and t.anexomail_handle is not null) as has_addr \gset
\if :has_addr
\else
  -- 16 Dec 2026 (his 04:5x paste: HANDLE NAHI MILA): E126 (his 2 Nov order) deleted the old basic.test with the E24 purge, which keeps the
  -- name in reserved_handles with reason 'deleted'; max-account.sh released that lock only when NO auth row existed, but this account's
  -- auth row already exists, so the lock stayed and the claim was refused. Release ONLY a 'deleted' lock, ONLY for this registered test
  -- name (is_test checked above), ONLY when no other live trial row holds the name; 'system' or any other reason is never touched.
  delete from public.reserved_handles r
   where r.handle = lower(:'handle') and r.reason = 'deleted'
     and not exists (select 1 from public.trial_accounts t
                      where lower(t.anexomail_handle) = lower(:'handle') and t.user_id <> :'uid' and t.status <> 'released');
  select public.trial_claim_address(:'uid', :'handle') as claim_json \gset
  select (:'claim_json'::jsonb ->> 'ok') = 'true' as claimed,
         coalesce(:'claim_json'::jsonb ->> 'error', 'unknown') as claim_err,
         (select coalesce(string_agg(reason, ','), 'none') from public.reserved_handles where handle = lower(:'handle')) as res_reasons \gset
  \if :claimed
  \else
    \echo 'HANDLE NAHI MILA (' :claim_err '; reserved_handles: ' :res_reasons ') -- kuch nahi badla'
    rollback; \quit
  \endif
\endif

-- 4) organisation + domain, only when the account owns none yet (E28 step 4)
select not exists (select 1 from public.organisations o where o.owner_id = :'uid') as needs_org \gset
\o /dev/null
\if :needs_org
insert into public.organisations (id, name, slug, domain, owner_id)
values (:'oid', :'org', :'slug', lower(:'domain'), :'uid');
insert into public.org_members (org_id, user_id, role, status, email)
values (:'oid', :'uid', 'owner', 'active', :'em');
insert into public.account_organisations (id, name, slug, domain, created_by)
values (:'oid', :'org', :'slug', lower(:'domain'), :'uid');
insert into public.account_org_members (org_id, user_id, role) values (:'oid', :'uid', 'owner');
select to_regclass('public.orgs') is not null as has_orgs \gset
\if :has_orgs
insert into public.orgs (id, name) values (:'oid', :'org') on conflict (id) do nothing;
\endif
insert into public.mail_accounts (org_id, address) values (:'oid', :'em');
\endif
\o

-- 5) payment ki jagah entitlement (E28 step 5; E23 trigger activates the account)
insert into public.entitlement_state (user_id, plan, seats, support_active, active_until)
values (:'uid', :'plan', 1, false, now() + interval '31 days');
commit;
\echo 'COMPLETED'
