
-- E226 (phase BL-AWAM-ORG, SIDE: AWAM main line, his 11 Dec 2026 words: the Max account must not meet plan walls; AWAM problems have top priority and are fixed, not listed).
-- =================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E2_personal_polar.sql (public.chat_access(uuid): the one door that decides who may use chat, Work, Safety and the device record; it knew only pro, business, business_pro and the AI grants), E221 (Max and Premium accounts are activated by contract and carry entitlement_state.plan = business_max or business_premium), E65 (every public function must pin its search_path), server/rust/main.rs chat_identity (calls chat_access through the service role), live look of 11 Dec 2026 (Max test account: Work, Safety and Chat answered "Chat is on Personal Pro, Business and Business Pro").
-- ADVANCE-RESEARCH: [BL-AWAM-ORG] docs/claude/AWAM-ORG-FEATURE-CHECKLIST-11DEC.md (ORG-74, ORG-75). The plan decision is moved into ONE pure helper (chat_plan_ok226) so a plan list lives in one place and a selftest can prove every name; chat_access keeps its whole old body word for word.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E226.sql
-- E226 (11 Dec 2026): Business Premium and Business Max may use chat, Work and Safety like every other paid business plan.
--
-- FOUND live (my own Chrome tab, Max test account, read only): Work, Safety and Chat said "Chat is on Personal Pro, Business and Business Pro" on the TOP package.
-- WHY: E2 chat_access only lists ('pro','business','business_pro','ai_pro','ai_business','ai_executive'); business_max and business_premium fall to false.
-- WHAT THIS FILE DOES (additive, idempotent, no row is touched):
--   1) NEW pure function public.chat_plan_ok226(plan text): the plan list. Normalises case, spaces, dashes and the run-together names (businesspro, businessmax, businesspremium).
--   2) public.chat_access(uuid) is replaced by the SAME body as E2 except that the plan test is now chat_plan_ok226(pl). Every other branch (founder, family, entitlement, personal workspace) is unchanged.
-- Nothing else changes: grants stay (create or replace keeps them), the AI grants stay, Basic stays refused, an unknown plan stays refused (fail closed).
set search_path = public, extensions;

create or replace function public.chat_plan_ok226(_plan text)
returns boolean
language sql
immutable
set search_path = public, pg_temp
as $$
  select case
    when p is null or p = '' then false
    else replace(replace(replace(p, 'businesspro', 'business_pro'), 'businessmax', 'business_max'), 'businesspremium', 'business_premium')
         in ('pro', 'business', 'business_pro', 'business_premium', 'business_max', 'ai_pro', 'ai_business', 'ai_executive')
  end
  from (select regexp_replace(replace(lower(coalesce(btrim(_plan), '')), '-', '_'), '\s+', '_', 'g') as p) q;
$$;
revoke all on function public.chat_plan_ok226(text) from public, anon;
grant execute on function public.chat_plan_ok226(text) to authenticated, service_role;

create or replace function public.chat_access(_user_id uuid)
returns boolean
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  ok boolean := false;
  pl text;
  kind text;
  email text;
begin
  if _user_id is null then return false; end if;

  if to_regclass('public.founder_accounts') is not null then
    execute 'select exists(select 1 from public.founder_accounts where user_id = $1)'
      into ok using _user_id;
    if ok then return true; end if;
  end if;

  select u.email into email from auth.users u where u.id = _user_id;

  if email is not null and to_regclass('public.family_accounts') is not null then
    execute $q$
      select plan from public.family_accounts
      where lower(email) = lower($1)
      limit 1
    $q$ into pl using email;
  end if;

  if (pl is null or btrim(pl) = '')
     and to_regclass('public.entitlement_state') is not null then
    execute $q$
      select plan from public.entitlement_state
      where user_id = $1
        and (active_until is null or active_until > now())
      order by updated_at desc nulls last
      limit 1
    $q$ into pl using _user_id;
  end if;

  pl := replace(lower(coalesce(nullif(btrim(pl), ''), '')), '-', '_');
  if pl = 'businesspro' then pl := 'business_pro'; end if;

  -- Canonical entitlement: Personal Pro+ , Business, Business Pro, Business Premium, Business Max, AI grants (the list lives in chat_plan_ok226).
  if public.chat_plan_ok226(pl) then
    return true;
  end if;

  if to_regclass('public.account_profiles') is not null then
    select lower(nullif(btrim(p.preferences->>'workspace_kind'), ''))
      into kind
    from public.account_profiles p
    where p.user_id = _user_id;
  end if;

  if kind = 'personal' and pl is not null and pl <> '' and pl <> 'basic' then
    return true;
  end if;

  return false;
end;
$$;

grant execute on function public.chat_access(uuid) to authenticated, service_role;

-- SELFTEST (reads nothing, writes nothing): every plan name the screens and the database use, accepted or refused on purpose.
do $selftest$
declare n text;
begin
  foreach n in array array['pro','business','business_pro','Business Pro','businesspro','business-pro','ai_pro','ai_business','ai_executive','business_premium','Business Premium','businesspremium','business_max','Business Max','businessmax','BUSINESS-MAX','  business_max  '] loop
    if not public.chat_plan_ok226(n) then raise exception 'E226 selftest: plan % must be allowed', n; end if;
  end loop;
  foreach n in array array['','basic','Basic','free','trial','business_maxx','max','premium','business_max_extra','enterprise'] loop
    if public.chat_plan_ok226(n) then raise exception 'E226 selftest: plan % must be refused', n; end if;
  end loop;
  if public.chat_plan_ok226(null) then raise exception 'E226 selftest: a null plan must be refused'; end if;
  raise notice 'E226 selftest: ALL RULES PASSED (nothing written)';
end
$selftest$;
