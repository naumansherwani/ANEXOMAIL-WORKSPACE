
-- E240 ACCOUNT CLASS ISOLATION: A REAL CUSTOMER'S COMPANY NEVER MIXES WITH A TEST, FAMILY OR FOUNDER ACCOUNT, AND THE FOUNDER NEVER GETS A NEW AWAM COMPANY
--   (awam, AWL-1 of the L series, isolation step 1; 14 Dec 2026; his 03:57 PKT words: USER KE CREATE ACCOUNT HOGAY WOH DATA ISOLATE KER DO, WOH KABHI BHI TEST ACCOUNTS SE, YA FOUNDER SE,
--   YA HUB SE LIFETIME MIX NAHI HOGAY. AGAR IS LIEY 100 SQL BHI EDIT KERNA PARAY WOH BHI KERO. GOOGLE, ZOHO KI TARAH EMPTY ACCOUNTS; and 04:21 PKT: YEH STEP 1 HAI, CHECK AUR GUARD KE SAATH
--   TAAKE YEH HAMESHA 0 RAHE).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E240.sql
-- SCHEMA-FIRST: read before writing: the live snapshot of 8 Dec 2026: public.organisations (id, name, slug, domain, owner_id NOT NULL FK auth.users), public.org_members (id, org_id, user_id NOT NULL,
--   email, role org_role enum, status), public.org_invitations (org_id, email NOT NULL, status, expires_at), public.founder_accounts (user_id, email), public.family_accounts (email, ...),
--   public.test_accounts (email). His isolation look of 14 Dec 04:21: classes family 3, founder 2, real 6, test 7; E76 mix report 0; real people inside non-real companies 0; non-real money rows 0;
--   two founder addresses (naumansherwani.founder@anexomail.com, anexomail27@gmail.com) each OWN a company row of their own (no domain, role owner, active): rows made by the old Lovable
--   founder bootstrap inside the awam sign-in route (finding A4 of the S0 audit). The founder side never reads these rows (searched: server/founder and founder-web name no organisations table).
-- ADVANCE-RESEARCH: [AWL-1] isolation step 1. Tenant isolation as the large suites do it: a test or staging tenant is a SEPARATE tenant and can never hold a production user (Microsoft 365 test
--   tenants, Google Workspace sandboxes); the membership rule is enforced where the row is written (the database), not only in the screen; a refusal is plain and says what to do.
-- E-SERIES-READ: E76 (account_class: one email = one class founder | family | test | real; register_test_account; the reserved-name wall; this file builds on account_class and never changes it),
--   E222 (the money wall: a test, family or founder address never reaches a money table; same class rule, here for company membership), E224 (org_members and the history trigger; the guard here
--   runs BEFORE the row is written so the history never sees a refused row), E225 (org_ledger_append225: the SHA-256 AND SHA-512 governance chain; the install line), E238 (the seat guard on
--   org_members and org_invitations: the same trigger shape, ENABLE ALWAYS, an install switch so the file can repair its own walls under its own DDL guard), E233 (refusals as plain sentences).
--
-- WHAT THIS FILE DOES (no row of any table is changed or deleted):
--   1. class_pair_ok240(owner class, member class): the PURE rule. real with real, test with test, family with family; founder with nothing (the founder never gets an awam company); any mixed pair
--      is refused. Proved over all 16 pairs in the selftest (property sweep).
--   2. A guard on org_members (BEFORE insert / update of user_id, org_id): a person joins a company only when his class fits the owner's class. A status change of an existing row is never touched.
--   3. A guard on organisations (BEFORE insert / update of owner_id): a founder address can never own a new awam company; a company never changes its owner into another class.
--   4. A guard on org_invitations (BEFORE insert / update of email, org_id): an invitation to another class is refused before any mail is sent.
--   5. class_isolation_drift240(): every company and membership whose classes do not fit (must be EMPTY, the CHECK demands it); class_founder_rows240(): the old founder rows, reported, NEVER
--      changed by this file (their removal is his word, a separate step); class_isolation_counts240(): numbers only.
--   6. A DDL guard (event triggers class_isolation_guard240 and _drop): a later statement cannot switch a wall off or drop it.
--   7. A selftest with refusals (rolled back, SQLSTATE P0E40) and the install line on the E225 ledger with the SHA-256 AND SHA-512 of the three guard bodies.

do $pre$
declare t text;
begin
  perform set_config('anexo.e240_install', 'on', false);
  foreach t in array array['org_members','organisations','org_invitations','test_accounts','org_system_ledger225'] loop
    if to_regclass('public.' || t) is null then raise exception 'E240: public.% is missing; nothing was changed (run E33, E76, E224 and E225 first)', t; end if;
  end loop;
  if to_regprocedure('public.account_class(text)') is null then raise exception 'E240: E76 is missing (account_class); nothing was changed'; end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E240: E225 is missing (org_ledger_append225); nothing was changed'; end if;
end $pre$;

-- 1. the pure rule (no table is read)
create or replace function public.class_pair_ok240(_owner text, _member text)
returns boolean language sql immutable parallel safe set search_path = pg_catalog as $$
  select case
    when _owner is null or _member is null then false
    when _owner = 'founder' or _member = 'founder' then false
    when _owner in ('real','test','family') and _owner = _member then true
    else false end;
$$;
revoke all on function public.class_pair_ok240(text,text) from public, anon, authenticated;

create or replace function public.class_refusal_words240(_owner text, _member text)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select case
    when _owner = 'founder' or _member = 'founder' then 'refused: this address belongs to the Anexomail founder workspace and cannot join or own a customer company'
    when _member = 'real' then 'refused: a customer address cannot join a test or internal company. Create your own company, or write to resolved@anexomail.com'
    else 'refused: a test or internal address cannot join a customer company' end;
$$;
revoke all on function public.class_refusal_words240(text,text) from public, anon, authenticated;

-- the class of a person (by id, else by the address on the row) and of a company owner
create or replace function public.class_of_user240(_user uuid, _email text default null)
returns text language plpgsql stable security definer set search_path = pg_catalog, public, auth as $$
declare e text;
begin
  if _user is not null then select u.email into e from auth.users u where u.id = _user; end if;
  return public.account_class(coalesce(e, _email));
end $$;
revoke all on function public.class_of_user240(uuid,text) from public, anon, authenticated;

create or replace function public.class_of_org240(_org uuid)
returns text language plpgsql stable security definer set search_path = pg_catalog, public, auth as $$
declare o uuid;
begin
  select g.owner_id into o from public.organisations g where g.id = _org;
  if o is null then return null; end if;
  return public.class_of_user240(o, null);
end $$;
revoke all on function public.class_of_org240(uuid) from public, anon, authenticated;

-- 2..4. the guards
create or replace function public.class_member_guard240()
returns trigger language plpgsql security definer set search_path = pg_catalog, public, auth as $$
declare oc text; mc text;
begin
  oc := public.class_of_org240(new.org_id);
  if oc is null then return new; end if;   -- the company row is checked by its own foreign key
  mc := public.class_of_user240(new.user_id, new.email);
  if not public.class_pair_ok240(oc, mc) then
    raise exception using errcode = '42501', message = public.class_refusal_words240(oc, mc);
  end if;
  return new;
end $$;
revoke all on function public.class_member_guard240() from public, anon, authenticated;

create or replace function public.class_owner_guard240()
returns trigger language plpgsql security definer set search_path = pg_catalog, public, auth as $$
declare nc text; oc text;
begin
  nc := public.class_of_user240(new.owner_id, null);
  if nc = 'founder' then raise exception using errcode = '42501', message = public.class_refusal_words240('founder', 'founder'); end if;
  if tg_op = 'UPDATE' and new.owner_id is distinct from old.owner_id then
    oc := public.class_of_user240(old.owner_id, null);
    if not public.class_pair_ok240(oc, nc) then
      raise exception using errcode = '42501', message = 'refused: a company cannot be handed to an owner of another account class';
    end if;
  end if;
  return new;
end $$;
revoke all on function public.class_owner_guard240() from public, anon, authenticated;

create or replace function public.class_invite_guard240()
returns trigger language plpgsql security definer set search_path = pg_catalog, public, auth as $$
declare oc text; mc text;
begin
  oc := public.class_of_org240(new.org_id);
  if oc is null then return new; end if;
  mc := public.account_class(new.email);
  if not public.class_pair_ok240(oc, mc) then
    raise exception using errcode = '42501', message = public.class_refusal_words240(oc, mc);
  end if;
  return new;
end $$;
revoke all on function public.class_invite_guard240() from public, anon, authenticated;

drop trigger if exists class_member_guard240 on public.org_members;
create trigger class_member_guard240 before insert or update of user_id, org_id on public.org_members
  for each row execute function public.class_member_guard240();
alter table public.org_members enable always trigger class_member_guard240;

drop trigger if exists class_owner_guard240 on public.organisations;
create trigger class_owner_guard240 before insert or update of owner_id on public.organisations
  for each row execute function public.class_owner_guard240();
alter table public.organisations enable always trigger class_owner_guard240;

drop trigger if exists class_invite_guard240 on public.org_invitations;
create trigger class_invite_guard240 before insert or update of email, org_id on public.org_invitations
  for each row execute function public.class_invite_guard240();
alter table public.org_invitations enable always trigger class_invite_guard240;

-- 5. the census (read only; the service role and the database owner only)
create or replace function public.class_isolation_drift240()
returns table(kind text, org_id uuid, owner_class text, member_class text)
language sql stable security definer set search_path = pg_catalog, public, auth as $$
  select 'member'::text, m.org_id, public.class_of_org240(m.org_id), public.class_of_user240(m.user_id, m.email)
    from public.org_members m
   where public.class_of_org240(m.org_id) is distinct from 'founder' and public.class_of_org240(m.org_id) is not null   -- an orphan row is the foreign key's matter
     and not public.class_pair_ok240(public.class_of_org240(m.org_id), public.class_of_user240(m.user_id, m.email))
  union all
  select 'invitation'::text, i.org_id, public.class_of_org240(i.org_id), public.account_class(i.email)
    from public.org_invitations i
   where i.status = 'pending' and public.class_of_org240(i.org_id) is distinct from 'founder' and public.class_of_org240(i.org_id) is not null
     and not public.class_pair_ok240(public.class_of_org240(i.org_id), public.account_class(i.email))
  union all   -- a founder company that holds anybody but the founder himself is a real mix too
  select 'founder_company_member'::text, m.org_id, 'founder', public.class_of_user240(m.user_id, m.email)
    from public.org_members m
   where public.class_of_org240(m.org_id) = 'founder' and public.class_of_user240(m.user_id, m.email) <> 'founder';
$$;
revoke all on function public.class_isolation_drift240() from public, anon, authenticated;

create or replace function public.class_founder_rows240()
returns table(org_id uuid, has_domain boolean, members bigint)
language sql stable security definer set search_path = pg_catalog, public, auth as $$
  select g.id, g.domain is not null, (select count(*) from public.org_members m where m.org_id = g.id)
    from public.organisations g where public.class_of_user240(g.owner_id, null) = 'founder';
$$;
revoke all on function public.class_founder_rows240() from public, anon, authenticated;

create or replace function public.class_isolation_counts240()
returns jsonb language sql stable security definer set search_path = pg_catalog, public, auth as $$
  select jsonb_build_object(
    'companies_by_owner_class', (select coalesce(jsonb_object_agg(c, n), '{}'::jsonb) from (select public.class_of_user240(owner_id, null) c, count(*) n from public.organisations group by 1) x),
    'mixed_rows', (select count(*) from public.class_isolation_drift240()),
    'founder_companies_legacy', (select count(*) from public.class_founder_rows240()));
$$;
revoke all on function public.class_isolation_counts240() from public, anon, authenticated;

do $grants$
begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'grant execute on function public.class_isolation_drift240() to service_role';
    execute 'grant execute on function public.class_founder_rows240() to service_role';
    execute 'grant execute on function public.class_isolation_counts240() to service_role';
  end if;
end $grants$;

-- 6. the DDL guard: the three walls cannot be switched off or dropped by a later statement
create or replace function public.class_isolation_guard240_ddl()
returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record;
begin
  if current_setting('anexo.e240_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ 'class_(member|owner|invite)_guard240' then
        raise exception 'E240 guard: % may not be dropped (real customers are kept apart through it); disable the event trigger class_isolation_guard240 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if exists (select 1 from pg_trigger t where t.tgname in ('class_member_guard240','class_owner_guard240','class_invite_guard240') and t.tgenabled <> 'A') then
    raise exception 'E240 guard: a class isolation wall must stay ENABLE ALWAYS';
  end if;
end $$;
revoke all on function public.class_isolation_guard240_ddl() from public, anon, authenticated;

do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'class_isolation_guard240') then
    begin
      create event trigger class_isolation_guard240 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER') execute function public.class_isolation_guard240_ddl();
    exception when insufficient_privilege then raise notice 'E240: the event trigger class_isolation_guard240 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'class_isolation_guard240_drop') then
    begin
      create event trigger class_isolation_guard240_drop on sql_drop execute function public.class_isolation_guard240_ddl();
    exception when insufficient_privilege then raise notice 'E240: the event trigger class_isolation_guard240_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'class_isolation_guard240' and evtenabled = 'D') then execute 'alter event trigger class_isolation_guard240 enable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'class_isolation_guard240_drop' and evtenabled = 'D') then execute 'alter event trigger class_isolation_guard240_drop enable'; end if;
end $evt$;

-- 7. SELFTEST: property sweep of the pure rule, refusals of the three guards, a real path; everything rolled back (SQLSTATE P0E40)
create or replace function pg_temp.e240_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E240 selftest failed: %', _what; end if; end $$;

do $selftest$
declare a text; b text; n int := 0; refused boolean;
  u_real uuid := 'e2400000-0000-4000-8000-000000000001'; u_real2 uuid := 'e2400000-0000-4000-8000-000000000002';
  u_test uuid := 'e2400000-0000-4000-8000-000000000003'; o_real uuid := 'e2400000-0000-4000-8000-0000000000a1';
  o_test uuid := 'e2400000-0000-4000-8000-0000000000a2';
begin
  -- property sweep: all 16 pairs, exactly three are allowed (real-real, test-test, family-family), founder never
  foreach a in array array['real','test','family','founder'] loop
    foreach b in array array['real','test','family','founder'] loop
      perform pg_temp.e240_ok(public.class_pair_ok240(a, b) = (a = b and a <> 'founder'), format('property: pair %s / %s', a, b));
      if public.class_pair_ok240(a, b) then n := n + 1; end if;
    end loop;
  end loop;
  perform pg_temp.e240_ok(n = 3, 'property: exactly three pairs are allowed');
  perform pg_temp.e240_ok(not public.class_pair_ok240(null, 'real'), 'an unknown owner class is refused');
  perform pg_temp.e240_ok(public.class_refusal_words240('test', 'real') ~ 'resolved@anexomail.com', 'the customer refusal names the support address');
  perform pg_temp.e240_ok(public.class_refusal_words240('real', 'founder') ~ 'founder', 'the founder refusal says founder');
  perform pg_temp.e240_ok((select count(*) from pg_trigger where tgname in ('class_member_guard240','class_owner_guard240','class_invite_guard240') and tgenabled = 'A') = 3, 'the three walls are ENABLE ALWAYS');

  begin   -- the data path (skipped with a notice if the live auth schema refuses made-up rows)
    insert into auth.users (id, email) values (u_real, 'e240.real.one@example.com'), (u_real2, 'e240.real.two@example.com'), (u_test, 'e240.check.test@anexomail.com');
    insert into public.test_accounts (email) values ('e240.check.test@anexomail.com');
    perform pg_temp.e240_ok(public.class_of_user240(u_test, null) = 'test', 'the registered test address reads test');
    insert into public.organisations (id, name, slug, owner_id) values (o_real, 'E240 real', 'e240-real', u_real), (o_test, 'E240 test', 'e240-test', u_test);
    insert into public.org_members (org_id, user_id, email, role, status) values (o_real, u_real, 'e240.real.one@example.com', 'owner', 'active');
    perform pg_temp.e240_ok(exists (select 1 from public.org_members m where m.org_id = o_real and m.user_id = u_real), 'a real owner joins his own real company');
    refused := false;
    begin insert into public.org_members (org_id, user_id, email, role, status) values (o_test, u_real, 'e240.real.one@example.com', 'member', 'active');
    exception when insufficient_privilege then refused := true; end;
    perform pg_temp.e240_ok(refused, 'REFUSAL: a real person cannot join a test company');
    refused := false;
    begin insert into public.org_members (org_id, user_id, email, role, status) values (o_real, u_test, 'e240.check.test@anexomail.com', 'member', 'active');
    exception when insufficient_privilege then refused := true; end;
    perform pg_temp.e240_ok(refused, 'REFUSAL: a test address cannot join a real company');
    refused := false;
    begin insert into public.org_invitations (org_id, email) values (o_test, 'somebody.real@example.com');
    exception when insufficient_privilege then refused := true; end;
    perform pg_temp.e240_ok(refused, 'REFUSAL: a test company cannot invite a customer address');
    refused := false;
    begin update public.organisations set owner_id = u_test where id = o_real;
    exception when insufficient_privilege then refused := true; end;
    perform pg_temp.e240_ok(refused, 'REFUSAL: a real company cannot be handed to a test owner');
    perform pg_temp.e240_ok((select count(*) from public.class_isolation_drift240() d where d.org_id in (o_real, o_test)) = 0, 'the census finds no mix in the made-up companies');
  exception
    when insufficient_privilege or not_null_violation or foreign_key_violation or check_violation or undefined_column then
      raise notice 'E240 selftest: the data part was skipped on this database (%); the property part passed', sqlerrm;
  end;
  raise exception using errcode = 'P0E40', message = 'rollback';
exception when sqlstate 'P0E40' then
  raise notice 'E240 selftest passed (rolled back)';
end $selftest$;

-- the install line on the E225 ledger (once per content), with the SHA-256 AND SHA-512 of the three guard bodies
do $install$
declare body text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into body from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname in ('class_member_guard240','class_owner_guard240','class_invite_guard240','class_pair_ok240');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E240'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E240', jsonb_build_object('what', 'account class isolation: real customers never mix with test, family or founder accounts',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex')));
  end if;
end $install$;

select set_config('anexo.e240_install', 'off', false);
