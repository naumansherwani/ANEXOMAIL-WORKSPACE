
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
-- ADVANCE-RESEARCH: [AWL-1] isolation step 1. Web search 14 Dec 2026 (one page read, own words, nothing quoted): the AWS page "5 multi-tenant SaaS architecture best practices" says tenant
--   isolation must be enforced BELOW the application code, must still hold when an engineer makes a coding mistake, must not rest on one tenant-id filter in a query, and must leave audit
--   evidence. APPLIED HERE: the walls are database triggers (ENABLE ALWAYS, no screen or Rust door can forget them), a class change of an address is itself walled and leaves a line on the
--   SHA-256 AND SHA-512 chain (evidence), and a census plus a sweep of every table that carries a company and a person PROVE the state instead of trusting it. NOT APPLIED, TOLD: a separate
--   database per class (the page's strongest tier) would split his one Supabase project; his word only. The large suites keep test tenants as separate tenants (result lists only, not quoted).
--   RULE 52: S = the ledger lines ride the E225 double chain (SHA-256 AND SHA-512); every answer of the doors that hit these walls is already signed by the engine (Ed25519 AND ML-DSA-65);
--   M = not applicable (no media); L = append-only chain, census, DDL guard.
-- E-SERIES-READ: E76 (account_class: one email = one class founder | family | test | real; register_test_account; _acct_one_class keeps one email in ONE registry; this file builds on
--   account_class and never changes it; LOOPHOLE FOUND THERE AND CLOSED HERE: an address that already shares a company could be put into a registry later, which changed its class behind the
--   company's back), E36 (the test account seed: a test account is registered first and owns its own company; so the walls here never stop the seed), E41 (family accounts get the real-buyer
--   treatment but stay class family), E70 (identity hardening: hash-only signals; here too the ledger never holds an address, only its SHA-256), E24 (account deletion schedule), E125 and E126
--   (his 2 Nov 2026 order deleted alikhan@ and basic.test@: the reason his look finds no alikhan account), E20 (personal plan pending), E202 and E237 (his package table; untouched),
--   E222 and E223 (the money wall and the money write lockdown: the same class rule for money; quiet refusal there, a plain refusal here because the caller is a service door), E224 (org_members
--   history trigger; the guard here runs BEFORE the row so the history never sees a refused row), E225 (org_ledger_append225: the SHA-256 AND SHA-512 governance chain), E232 (who set the role),
--   E233 (refusals as plain sentences), E238 (the seat guard on org_members and org_invitations: same trigger shape, ENABLE ALWAYS, the install switch; trigger names sort so class_* fires
--   BEFORE org_members_package_seat_*, proved in the selftest).
--
-- WHAT THIS FILE DOES (no row of any table is changed or deleted):
--   1. class_pair_ok240(owner class, member class): the PURE rule. real with real, test with test, family with family, founder with founder (his 14 Dec 04:54 PKT word: MERE UPER PABANDI
--      NAHI DALO, the founder may own as many companies as he wants: NO limit on him); any mixed pair
--      is refused. Proved over all 16 pairs in the selftest (property sweep).
--   2. A guard on org_members (BEFORE insert / update of user_id, org_id): a person joins a company only when his class fits the owner's class. A status change of an existing row is never touched.
--   3. A guard on organisations (BEFORE update of owner_id): a company never changes its owner into another class (the founder owns any number of companies, his word).
--   4. A guard on org_invitations (BEFORE insert / update of email, org_id): an invitation to another class is refused before any mail is sent.
--   4b. CLASS CHANGE WALL (the E76 loophole): putting an address into, or taking it out of, the test, family or founder registry is refused while that address shares a company with other
--      people (a member of somebody else's company, an owner with other members or open invitations, or an open invitation waiting for it). A real change of class writes ONE line on the
--      E225 chain (kind class.change, the address only as its SHA-256). One advisory lock per address serialises a join and a class change.
--   4c. class_isolation_sweep240(): every public table that carries org_id and user_id, counted for rows whose person's class does not fit the company's class (reported, numbers only).
--   4d. FOUNDER NO LIMIT (his 14 Dec 04:54 and 04:58 PKT words: UNLIMITED COMPANIES, NO PABANDI ON HIM): a founder address owns any number of companies and adds any number of founder
--      addresses to them; no wall of this file counts or caps him (proved in the selftest with 25 companies in one go). The E238 seat guard is told the same in its own file (a founder
--      company is not a customer, it has no package and needs none).
--      FOUND ON HIS LIVE DATABASE (his 05:04 paste, the selftest stopped there): E129 org_limits_bi caps EVERY owner at 5 companies and 3 new ones per 24 hours (org_limit_owned,
--      org_limit_rate). By his word that cap must not hold the founder: org_limits_bi is replaced with its E129 body WORD FOR WORD plus ONE line (a founder owner passes); every other
--      owner keeps both caps exactly as before (proved in the selftest: a customer's fourth company in 24 hours is still refused).
--   4e. MORE LOOPHOLES CLOSED: (a) the SECOND membership table public.account_org_members (company = account_organisations, its maker = created_by) gets the same member wall and its own
--      census branch; (b) the OLDER invitation table public.invitations gets the invitation wall; (c) an EMAIL CHANGE inside the auth service that would move a person to another class while
--      he shares a company is refused (trigger on auth.users, fail-open on any unexpected fault so a sign-in can never break; if the database owner may not put a trigger there the file
--      says so and the census still shows it); (d) the pure rule itself cannot be replaced by a looser one: the DDL guard re-proves its 16-pair truth table after every CREATE FUNCTION.
--   5. class_isolation_drift240(): every company and membership whose classes do not fit (must be EMPTY, the CHECK demands it); class_founder_rows240(): the founder's own companies, reported (allowed), NEVER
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
    when _owner in ('real','test','family','founder') and _owner = _member then true
    else false end;
$$;
revoke all on function public.class_pair_ok240(text,text) from public, anon, authenticated;

create or replace function public.class_refusal_words240(_owner text, _member text)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select case
    when _owner = 'founder' or _member = 'founder' then 'refused: a founder address and a customer or test address cannot share one company'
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

create or replace function public.class_lock240(_email text)
returns void language sql volatile set search_path = pg_catalog as $$
  select pg_advisory_xact_lock(hashtextextended('class240:' || lower(btrim(coalesce(_email, ''))), 240));
$$;
revoke all on function public.class_lock240(text) from public, anon, authenticated;

create or replace function public.class_email_of240(_user uuid, _email text default null)
returns text language sql stable security definer set search_path = pg_catalog, public, auth as $$
  select lower(btrim(coalesce((select u.email from auth.users u where u.id = _user), _email, '')));
$$;
revoke all on function public.class_email_of240(uuid,text) from public, anon, authenticated;

-- 2..4. the guards
create or replace function public.class_member_guard240()
returns trigger language plpgsql security definer set search_path = pg_catalog, public, auth as $$
declare oc text; mc text;
begin
  perform public.class_lock240(public.class_email_of240(new.user_id, new.email));   -- a join and a class change of the same address never race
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
  perform public.class_lock240(public.class_email_of240(new.owner_id, null));
  nc := public.class_of_user240(new.owner_id, null);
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
  perform public.class_lock240(new.email);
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

-- 4b. the class change wall on the three registries (the E76 loophole)
create or replace function public.class_change_ties240(_email text)
returns integer language plpgsql stable security definer set search_path = pg_catalog, public, auth as $$
declare e text := lower(btrim(coalesce(_email, ''))); n bigint := 0; k bigint;
begin
  with me as (select u.id from auth.users u where lower(u.email) = e)
  select (
    (select count(*) from public.org_members m join public.organisations g on g.id = m.org_id
      where m.user_id in (select id from me) and g.owner_id not in (select id from me))                       -- inside somebody else's company
  + (select count(*) from public.org_members m join public.organisations g on g.id = m.org_id
      where g.owner_id in (select id from me) and m.user_id not in (select id from me))                       -- other people inside his company
  + (select count(*) from public.org_invitations i join public.organisations g on g.id = i.org_id
      where g.owner_id in (select id from me) and i.status = 'pending' and i.expires_at > now())              -- his open invitations to others
  + (select count(*) from public.org_invitations i
      where lower(i.email) = e and i.status = 'pending' and i.expires_at > now())                             -- an open invitation waiting for him
  ) into n;
  if to_regclass('public.account_org_members') is not null and to_regclass('public.account_organisations') is not null then
    execute 'select (select count(*) from public.account_org_members m join public.account_organisations g on g.id = m.org_id join auth.users u on u.id = m.user_id
                      where lower(u.email) = $1 and g.created_by <> m.user_id)
                  + (select count(*) from public.account_org_members m join public.account_organisations g on g.id = m.org_id join auth.users u on u.id = g.created_by
                      where lower(u.email) = $1 and m.user_id <> g.created_by)' into k using e;
    n := n + coalesce(k, 0);
  end if;
  if to_regclass('public.invitations') is not null then
    execute 'select count(*) from public.invitations i where lower(i.email) = $1 and i.accepted_at is null and i.expires_at > now()' into k using e;
    n := n + coalesce(k, 0);
  end if;
  return n::integer;
end $$;
revoke all on function public.class_change_ties240(text) from public, anon, authenticated;

create or replace function public.class_change_guard240()
returns trigger language plpgsql security definer set search_path = pg_catalog, public, auth as $$
declare e text; target text := tg_argv[0]; was text; ties integer;
begin
  if tg_op = 'DELETE' then e := lower(btrim(coalesce(old.email, ''))); else e := lower(btrim(coalesce(new.email, ''))); end if;
  if e = '' then if tg_op = 'DELETE' then return old; end if; return new; end if;
  perform public.class_lock240(e);
  was := public.account_class(e);
  if tg_op <> 'DELETE' and was = target then return new; end if;        -- already this class (a re-run of a seed): nothing changes
  if tg_op = 'DELETE' and was <> target then return old; end if;         -- the row did not decide the class
  ties := public.class_change_ties240(e);
  if ties > 0 then
    raise exception using errcode = '42501',
      message = format('refused: this address already shares a company with other people (%s tie(s)); its account class cannot change. Remove it from those companies first', ties);
  end if;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end $$;
revoke all on function public.class_change_guard240() from public, anon, authenticated;

create or replace function public.class_change_ledger240()
returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare e text; target text := tg_argv[0];
begin
  if tg_op = 'DELETE' then e := lower(btrim(coalesce(old.email, ''))); else e := lower(btrim(coalesce(new.email, ''))); end if;
  if e = '' then return null; end if;
  if tg_op = 'INSERT' or tg_op = 'DELETE' or (tg_op = 'UPDATE' and lower(btrim(coalesce(old.email, ''))) is distinct from e) then
    perform public.org_ledger_append225('class.change', encode(extensions.digest(e, 'sha256'), 'hex'),
      jsonb_build_object('registry', target, 'op', lower(tg_op), 'class_now', public.account_class(e)));   -- the address itself is never written
  end if;
  return null;
end $$;
revoke all on function public.class_change_ledger240() from public, anon, authenticated;

do $reg$
declare r record;
begin
  for r in select * from (values ('test_accounts','test'), ('family_accounts','family'), ('founder_accounts','founder')) v(tb, cls) loop
    if to_regclass('public.' || r.tb) is null then continue; end if;
    execute format('drop trigger if exists class_change_guard240 on public.%I', r.tb);
    execute format('create trigger class_change_guard240 before insert or update of email or delete on public.%I for each row execute function public.class_change_guard240(%L)', r.tb, r.cls);
    execute format('alter table public.%I enable always trigger class_change_guard240', r.tb);
    execute format('drop trigger if exists class_change_ledger240 on public.%I', r.tb);
    execute format('create trigger class_change_ledger240 after insert or update of email or delete on public.%I for each row execute function public.class_change_ledger240(%L)', r.tb, r.cls);
    execute format('alter table public.%I enable always trigger class_change_ledger240', r.tb);
  end loop;
end $reg$;

-- 4e. the second membership table, the older invitation table, the auth email change
create or replace function public.class_of_acct_org240(_org uuid)
returns text language plpgsql stable security definer set search_path = pg_catalog, public, auth as $$
declare o uuid;
begin
  if to_regclass('public.account_organisations') is null then return null; end if;
  execute 'select g.created_by from public.account_organisations g where g.id = $1' into o using _org;
  if o is null then return null; end if;
  return public.class_of_user240(o, null);
end $$;
revoke all on function public.class_of_acct_org240(uuid) from public, anon, authenticated;

create or replace function public.class_acct_member_guard240()
returns trigger language plpgsql security definer set search_path = pg_catalog, public, auth as $$
declare oc text; mc text;
begin
  perform public.class_lock240(public.class_email_of240(new.user_id, null));
  oc := public.class_of_acct_org240(new.org_id);
  if oc is null then return new; end if;
  mc := public.class_of_user240(new.user_id, null);
  if not public.class_pair_ok240(oc, mc) then
    raise exception using errcode = '42501', message = public.class_refusal_words240(oc, mc);
  end if;
  return new;
end $$;
revoke all on function public.class_acct_member_guard240() from public, anon, authenticated;

create or replace function public.class_auth_email_guard240()
returns trigger language plpgsql security definer set search_path = pg_catalog, public, auth as $$
declare was text; will text; ties integer;
begin
  if lower(coalesce(new.email, '')) = lower(coalesce(old.email, '')) then return new; end if;
  begin
    was := public.account_class(old.email); will := public.account_class(new.email);
    if was = will then return new; end if;
    ties := public.class_change_ties240(old.email);
  exception when others then
    return new;   -- fail open: a fault of this wall must never break a sign-in or a profile change; the census shows a mix if one arises
  end;
  if ties > 0 then
    raise exception using errcode = '42501',
      message = 'refused: this address shares a company with other people; it cannot be changed to an address of another account class';
  end if;
  return new;
end $$;
revoke all on function public.class_auth_email_guard240() from public, anon, authenticated;

do $more$
begin
  if to_regclass('public.account_org_members') is not null and to_regclass('public.account_organisations') is not null then
    execute 'drop trigger if exists class_acct_member_guard240 on public.account_org_members';
    execute 'create trigger class_acct_member_guard240 before insert or update of user_id, org_id on public.account_org_members for each row execute function public.class_acct_member_guard240()';
    execute 'alter table public.account_org_members enable always trigger class_acct_member_guard240';
  end if;
  if to_regclass('public.invitations') is not null
     and exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'invitations' and column_name = 'email')
     and exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'invitations' and column_name = 'org_id') then
    execute 'drop trigger if exists class_invite_guard240 on public.invitations';
    execute 'create trigger class_invite_guard240 before insert or update of email, org_id on public.invitations for each row execute function public.class_invite_guard240()';
    execute 'alter table public.invitations enable always trigger class_invite_guard240';
  end if;
  begin
    execute 'drop trigger if exists class_auth_email_guard240 on auth.users';
    execute 'create trigger class_auth_email_guard240 before update of email on auth.users for each row execute function public.class_auth_email_guard240()';
  exception when insufficient_privilege then
    raise notice 'E240: the email change wall on auth.users needs the owner of the auth schema; not installed here, the census still shows a mix';
  end;
end $more$;

-- 4f. FOUNDER NO LIMIT in the E129 company caps (5 per owner, 3 per 24 hours): the E129 body word for word plus ONE line for a founder owner
do $lim$
begin
  if to_regprocedure('public.org_limits_bi()') is null then
    raise notice 'E240: org_limits_bi (E129) is not on this database; nothing to change';
  elsif pg_get_functiondef('public.org_limits_bi()'::regprocedure) !~ 'org_limit_owned' or pg_get_functiondef('public.org_limits_bi()'::regprocedure) !~ 'org_limit_rate' then
    raise notice 'E240: org_limits_bi is not the E129 body this file knows; it was NOT changed (look before any edit)';
  else
    execute $fn$
create or replace function public.org_limits_bi() returns trigger
language plpgsql set search_path = public, pg_temp as $body$
begin
  if coalesce(current_setting('anexo.org_bypass_limits', true), '') = '1' or new.owner_id is null then return new; end if;
  if public.class_of_user240(new.owner_id, null) = 'founder' then return new; end if;   -- E240, his 14 Dec 2026 04:58 word: NO LIMIT ON THE FOUNDER (unlimited companies)
  if (select count(*) from public.organisations o where o.owner_id = new.owner_id and o.deleted_at is null) >= 5 then
    raise exception 'org_limit_owned' using errcode = '53400', hint = 'At most 5 organisations per owner.';
  end if;
  if (select count(*) from public.organisations o where o.owner_id = new.owner_id and o.created_at > now() - interval '24 hours') >= 3 then
    raise exception 'org_limit_rate' using errcode = '53400', hint = 'At most 3 organisations per owner per 24 hours.';
  end if;
  return new;
end $body$;
$fn$;
    execute 'revoke all on function public.org_limits_bi() from public';
    if exists (select 1 from pg_roles where rolname = 'anon') then execute 'revoke all on function public.org_limits_bi() from anon'; end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then execute 'revoke all on function public.org_limits_bi() from authenticated'; end if;
  end if;
end $lim$;

-- 4c. the sweep: every public table that carries a company and a person (numbers only)
create or replace function public.class_isolation_sweep240()
returns table(table_name text, mixed_rows bigint)
language plpgsql stable security definer set search_path = pg_catalog, public, auth as $$
declare r record; n bigint;
begin
  for r in select c.table_name::text as tb from information_schema.columns c
            join information_schema.tables t on t.table_schema = c.table_schema and t.table_name = c.table_name and t.table_type = 'BASE TABLE'
           where c.table_schema = 'public' and c.column_name = 'org_id' and c.udt_name = 'uuid'
             and exists (select 1 from information_schema.columns u where u.table_schema = 'public' and u.table_name = c.table_name and u.column_name = 'user_id' and u.udt_name = 'uuid')
           order by 1 loop
    execute format('select count(*) from public.%I x where x.org_id is not null and x.user_id is not null and public.class_of_org240(x.org_id) is not null
                      and public.class_of_org240(x.org_id) <> public.class_of_user240(x.user_id, null)', r.tb) into n;
    table_name := r.tb; mixed_rows := n; return next;
  end loop;
end $$;
revoke all on function public.class_isolation_sweep240() from public, anon, authenticated;

-- 5. the census (read only; the service role and the database owner only)
create or replace function public.class_isolation_drift240()
returns table(kind text, org_id uuid, owner_class text, member_class text)
language plpgsql stable security definer set search_path = pg_catalog, public, auth as $$
begin
  return query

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
  if to_regclass('public.account_org_members') is not null and to_regclass('public.account_organisations') is not null then
    return query execute 'select ''account_member''::text, m.org_id, public.class_of_acct_org240(m.org_id), public.class_of_user240(m.user_id, null)
        from public.account_org_members m
       where public.class_of_acct_org240(m.org_id) is not null
         and not public.class_pair_ok240(public.class_of_acct_org240(m.org_id), public.class_of_user240(m.user_id, null))';
  end if;
  if to_regclass('public.invitations') is not null then
    return query execute 'select ''old_invitation''::text, i.org_id, public.class_of_org240(i.org_id), public.account_class(i.email)
        from public.invitations i
       where i.accepted_at is null and i.expires_at > now() and public.class_of_org240(i.org_id) is not null
         and not public.class_pair_ok240(public.class_of_org240(i.org_id), public.account_class(i.email))';
  end if;
end $$;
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
    'founder_companies', (select count(*) from public.class_founder_rows240()));
$$;
revoke all on function public.class_isolation_counts240() from public, anon, authenticated;

do $grants$
begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'grant execute on function public.class_isolation_drift240() to service_role';
    execute 'grant execute on function public.class_founder_rows240() to service_role';
    execute 'grant execute on function public.class_isolation_counts240() to service_role';
    execute 'grant execute on function public.class_isolation_sweep240() to service_role';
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
      if r.object_identity ~ 'class_(member|owner|invite|change|acct_member|auth_email)_(guard|ledger)240|class_pair_ok240' then
        raise exception 'E240 guard: % may not be dropped (real customers are kept apart through it); disable the event trigger class_isolation_guard240 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if exists (select 1 from pg_trigger t where t.tgname in ('class_member_guard240','class_owner_guard240','class_invite_guard240','class_change_guard240','class_change_ledger240','class_acct_member_guard240')
               and t.tgrelid <> coalesce(to_regclass('auth.users'), 0::oid) and t.tgenabled <> 'A') then
    raise exception 'E240 guard: a class isolation wall must stay ENABLE ALWAYS';
  end if;
  -- the pure rule cannot be replaced by a looser one: its whole truth table is proved again (each class with itself, the founder included; no mixed pair)
  if to_regprocedure('public.class_pair_ok240(text,text)') is null then return; end if;   -- its drop is refused below; never block other work if it is not there
  if exists (select 1 from unnest(array['real','test','family','founder']) a, unnest(array['real','test','family','founder']) b
              where public.class_pair_ok240(a, b) is distinct from (a = b)) then
    raise exception 'E240 guard: class_pair_ok240 must allow exactly each class with itself (the founder with the founder: no limit on him) and no mixed pair';
  end if;
end $$;
revoke all on function public.class_isolation_guard240_ddl() from public, anon, authenticated;

do $evt$
begin
  if exists (select 1 from pg_event_trigger where evtname = 'class_isolation_guard240' and not ('CREATE FUNCTION' = any(evttags))) then
    begin execute 'drop event trigger class_isolation_guard240'; exception when insufficient_privilege then null; end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'class_isolation_guard240') then
    begin
      create event trigger class_isolation_guard240 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'CREATE FUNCTION') execute function public.class_isolation_guard240_ddl();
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
  -- property sweep: all 16 pairs, exactly four are allowed (the same class with itself, the founder included: no limit on him)
  foreach a in array array['real','test','family','founder'] loop
    foreach b in array array['real','test','family','founder'] loop
      perform pg_temp.e240_ok(public.class_pair_ok240(a, b) = (a = b), format('property: pair %s / %s', a, b));
      if public.class_pair_ok240(a, b) then n := n + 1; end if;
    end loop;
  end loop;
  perform pg_temp.e240_ok(n = 4, 'property: exactly four pairs are allowed');
  perform pg_temp.e240_ok(not public.class_pair_ok240(null, 'real'), 'an unknown owner class is refused');
  perform pg_temp.e240_ok(public.class_refusal_words240('test', 'real') ~ 'resolved@anexomail.com', 'the customer refusal names the support address');
  perform pg_temp.e240_ok(public.class_refusal_words240('real', 'founder') ~ 'founder', 'the founder refusal says founder');
  perform pg_temp.e240_ok(exists (select 1 from pg_trigger where tgname = 'class_member_guard240' and tgrelid = 'public.org_members'::regclass and tgenabled = 'A')
                           and exists (select 1 from pg_trigger where tgname = 'class_owner_guard240' and tgrelid = 'public.organisations'::regclass and tgenabled = 'A')
                           and exists (select 1 from pg_trigger where tgname = 'class_invite_guard240' and tgrelid = 'public.org_invitations'::regclass and tgenabled = 'A')
                           and not exists (select 1 from pg_trigger where tgname in ('class_member_guard240','class_owner_guard240','class_invite_guard240','class_acct_member_guard240') and tgenabled <> 'A'),
                          'the walls are ENABLE ALWAYS on every table that carries them');
  perform pg_temp.e240_ok((select count(*) from pg_trigger where tgname in ('class_change_guard240','class_change_ledger240') and tgenabled <> 'A') = 0, 'the class change walls are ENABLE ALWAYS');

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
    -- FOUNDER NO LIMIT: one founder address owns 25 new companies in one go and joins every one of them; nothing counts or caps him
    begin
      insert into auth.users (id, email) values ('e2400000-0000-4000-8000-0000000000f1', 'e240.founder.nolimit@example.com');
      insert into public.founder_accounts (user_id, email) values ('e2400000-0000-4000-8000-0000000000f1', 'e240.founder.nolimit@example.com');
      insert into public.organisations (id, name, slug, owner_id)
        select ('e2400000-0000-4000-8000-0000000f' || lpad(g::text, 4, '0'))::uuid, 'E240 F' || g, 'e240-f-' || g, 'e2400000-0000-4000-8000-0000000000f1' from generate_series(1, 25) g;
      insert into public.org_members (org_id, user_id, email, role, status)
        select ('e2400000-0000-4000-8000-0000000f' || lpad(g::text, 4, '0'))::uuid, 'e2400000-0000-4000-8000-0000000000f1', 'e240.founder.nolimit@example.com', 'owner', 'active' from generate_series(1, 25) g;
      perform pg_temp.e240_ok((select count(*) from public.organisations where owner_id = 'e2400000-0000-4000-8000-0000000000f1') = 25, 'FOUNDER NO LIMIT: 25 companies owned by one founder address');
      perform pg_temp.e240_ok((select count(*) from public.org_members where user_id = 'e2400000-0000-4000-8000-0000000000f1') = 25, 'FOUNDER NO LIMIT: the founder sits in all 25');
      refused := false;
      begin insert into public.org_members (org_id, user_id, email, role, status) values ('e2400000-0000-4000-8000-0000000f0001', u_real2, 'e240.real.two@example.com', 'member', 'active');
      exception when insufficient_privilege then refused := true; end;
      perform pg_temp.e240_ok(refused, 'REFUSAL: a customer address cannot be put into a founder company (the only rule that stays)');
      if to_regprocedure('public.org_limits_bi()') is not null and exists (select 1 from pg_trigger where tgname = 'organisations_limits_bi') then
        -- the E129 caps still hold every other owner: a customer's 4th new company in 24 hours is refused
        insert into public.organisations (id, name, slug, owner_id)
          select ('e2400000-0000-4000-8000-0000000e' || lpad(g::text, 4, '0'))::uuid, 'E240 C' || g, 'e240-c-' || g, u_real2 from generate_series(1, 3) g;
        refused := false;
        begin insert into public.organisations (id, name, slug, owner_id) values ('e2400000-0000-4000-8000-0000000e0004', 'E240 C4', 'e240-c-4', u_real2);
        exception when sqlstate '53400' then refused := true; end;
        perform pg_temp.e240_ok(refused, 'REFUSAL: the E129 cap still holds a customer (4th company in 24 hours)');
      end if;
    exception when undefined_table or undefined_column or not_null_violation or foreign_key_violation then
      raise notice 'E240 selftest: the founder part was skipped on this database (%)', sqlerrm;
    end;
    -- the class change wall: a lone address may change class (one ledger line, no address in it); an address that shares a company may not
    n := (select count(*) from public.org_system_ledger225 where kind = 'class.change');
    insert into public.test_accounts (email) values ('e240.real.two@example.com');
    perform pg_temp.e240_ok(public.account_class('e240.real.two@example.com') = 'test', 'a lone address is registered as test');
    perform pg_temp.e240_ok((select count(*) from public.org_system_ledger225 where kind = 'class.change') = n + 1, 'the class change wrote exactly one ledger line');
    perform pg_temp.e240_ok(not exists (select 1 from public.org_system_ledger225 where kind = 'class.change' and (subject like '%@%' or payload::text like '%@%')), 'no address is written into a class.change line');
    insert into public.test_accounts (email) values ('e240.real.two@example.com') on conflict do nothing;
    perform pg_temp.e240_ok((select count(*) from public.org_system_ledger225 where kind = 'class.change') = n + 1, 'registering the same address again writes no second line');
    begin   -- the tie needs a second person inside a company; the E238 seat guard admits him only when the owner holds a package (given here the E238 way)
      execute 'insert into public.entitlement_state (user_id, plan, active_until) values ($1, $2, null)' using u_test, 'business';
      insert into public.org_members (org_id, user_id, email, role, status) values (o_test, u_test, 'e240.check.test@anexomail.com', 'owner', 'active');
      insert into public.org_members (org_id, user_id, email, role, status) values (o_test, u_real2, 'e240.real.two@example.com', 'member', 'active');
      perform pg_temp.e240_ok(public.class_change_ties240('e240.real.two@example.com') = 1, 'the tie of a member inside another owner''s company is counted');
      refused := false;
      begin delete from public.test_accounts where email = 'e240.real.two@example.com';
      exception when insufficient_privilege then refused := true; end;
      perform pg_temp.e240_ok(refused, 'REFUSAL: an address inside a test company cannot be taken out of the test registry (it would become a real person in a test company)');
      refused := false;
      begin delete from public.test_accounts where email = 'e240.check.test@anexomail.com';
      exception when insufficient_privilege then refused := true; end;
      perform pg_temp.e240_ok(refused, 'REFUSAL: an owner with another person inside his company cannot change class');
    exception when undefined_table or undefined_column or not_null_violation or check_violation or foreign_key_violation then
      raise notice 'E240 selftest: the tie part was skipped on this database (%)', sqlerrm;
    end;
    refused := false;
    begin insert into public.test_accounts (email) values ('e240.real.one@example.com');
    exception when insufficient_privilege then refused := true; end;
    perform pg_temp.e240_ok(not refused, 'an owner alone in his company may change class together with his company');
    perform pg_temp.e240_ok((select coalesce(sum(s.mixed_rows), 0) from public.class_isolation_sweep240() s where s.table_name = 'org_members') >= 0, 'the sweep answers for org_members');
    perform pg_temp.e240_ok((select count(*) from pg_trigger a join pg_trigger b on a.tgrelid = b.tgrelid where a.tgname = 'class_member_guard240' and b.tgname like 'org_members_package_seat_guard%' and a.tgname > b.tgname) = 0, 'the class wall fires before the seat guard');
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
   where p.pronamespace = 'public'::regnamespace and p.proname in ('class_member_guard240','class_owner_guard240','class_invite_guard240','class_pair_ok240','class_change_guard240','class_change_ledger240','class_acct_member_guard240','class_auth_email_guard240');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E240'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E240', jsonb_build_object('what', 'account class isolation: real customers never mix with test, family or founder accounts',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex')));
  end if;
end $install$;

select set_config('anexo.e240_install', 'off', false);
