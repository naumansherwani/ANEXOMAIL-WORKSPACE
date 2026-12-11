
-- E226 (phase BL-AWAM-ORG, SIDE: AWAM main line, his 11 Dec 2026 words: the Max account must not meet plan walls; AWAM problems are fixed, not listed; the SQL must be the world's most advanced and match the web install).
-- =================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E2_personal_polar.sql (public.chat_access(uuid): the ONE door that decides who may use chat, Work, Safety and the device record; its plan list was written into the function body and knew only pro, business, business_pro and the AI grants), E221 (Max and Premium are activated by contract: entitlement_state.plan = business_max or business_premium), E224 and E225 (the governance ledger org_system_ledger225 with its SHA-256 AND SHA-512 double chain, org_ledger_append225 and org_ledger_verify225, which this file reuses), E223 (the DDL guard pattern: an event trigger that refuses a statement that would undo a wall), E65 (every public function pins its search_path), server/rust/main.rs chat_identity (calls chat_access through the service role), the live look of 11 Dec 2026 (Max test account: Work, Safety and Chat said "Chat is on Personal Pro, Business and Business Pro").
-- ADVANCE-RESEARCH: [BL-AWAM-ORG] docs/claude/AWAM-ORG-FEATURE-CHECKLIST-11DEC.md (ORG-74, ORG-78). A package is DATA (his 10 Dec word, E201): the chat plan list moves out of a function body into the table chat_plans226, so adding or taking away a plan is one audited row, never a rewritten function. Every change is a line on the governance double hash chain (E225). The table is append-only (a plan is retired, never deleted), and a DDL guard refuses any later statement that would put an old list back or drop the walls.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E226.sql
-- E226 (11 Dec 2026): Business Premium and Business Max may use chat, Work and Safety, and the plan list is walled, audited and tamper-evident.
--
-- FOUND live (my own Chrome tab, Max test account, read only): Work, Safety and Chat said "Chat is on Personal Pro, Business and Business Pro" on the TOP package.
-- WHY: E2 chat_access listed ('pro','business','business_pro','ai_pro','ai_business','ai_executive') inside its body; business_max and business_premium fell to false.
-- WHAT THIS FILE DOES (additive, idempotent; no customer row is touched):
--   1) chat_plan_norm226(text): one pure normaliser (case, spaces, dashes, run-together names businesspro, businessmax, businesspremium).
--   2) public.chat_plans226: the list of plans that may use chat. Row level security on AND forced, no right for anon or authenticated, the service role may only read. Triggers (ENABLE ALWAYS):
--      a row is added once, never deleted, never edited except the one retirement stamp (and its undo), truncate refused, and every add, retire and revive is appended to the governance ledger
--      (kind chat.plan) with its SHA-256 and SHA-512 chain, so a plan can never be switched silently.
--   3) chat_plan_set226(plan, on, note): the ONLY writer (service role only); returns what it did (add, retire, revive, none).
--   4) chat_plan_ok226(plan): the decision, read from the table, fail closed (an unknown, empty or retired plan is refused).
--   5) public.chat_access(uuid) gets the SAME body as E2 except that the plan test is chat_plan_ok226; every other branch (founder, family, entitlement, personal workspace) is unchanged.
--   6) DDL guard (event triggers, as E223): refuses a CREATE or ALTER FUNCTION that puts a chat_access without the helper, or a helper that does not read the table, and refuses to DROP the table or any of the three functions. So re-running the old E2 body can never silently take Max away again.
--   7) Seed: the six plans of E2 plus Business Premium and Business Max, each as a ledger line.
--   8) SELFTEST (rolled back): add, retire, revive, ledger chain, append-only walls, the guard.
-- Needs E225 (the governance ledger); the file stops with a plain line when it is missing.
set search_path = public, extensions;

do $needs$
begin
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null or to_regprocedure('public.org_ledger_verify225()') is null then
    raise exception 'E226 needs E225 first (the governance ledger): run the SQL line again, it runs the files in number order';
  end if;
end
$needs$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. the pure normaliser
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.chat_plan_norm226(_plan text)
returns text
language sql
immutable
parallel safe
set search_path = public, pg_temp
as $$
  select nullif(
           replace(replace(replace(q.p, 'businesspro', 'business_pro'), 'businessmax', 'business_max'), 'businesspremium', 'business_premium'),
           '')
  from (select regexp_replace(replace(lower(coalesce(btrim(_plan), '')), '-', '_'), '\s+', '_', 'g') as p) q;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. the plan list as DATA, walled
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.chat_plans226 (
  plan       text primary key check (plan ~ '^[a-z][a-z0-9_]{1,40}$'),
  note       text not null default '' check (length(note) <= 200),
  created_at timestamptz not null default clock_timestamp(),
  retired_at timestamptz
);

create or replace function public.chat_e226_frozen() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  raise exception 'public.chat_plans226 is append-only (% refused): use chat_plan_set226', tg_op using errcode = '42501';
end;
$$;

-- the only change a row may ever have: retired_at goes from null to a time, or back to null (a revive); nothing else
create or replace function public.chat_e226_guard() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if tg_op = 'INSERT' then
    if new.retired_at is null and new.plan = public.chat_plan_norm226(new.plan) then return new; end if;
  elsif tg_op = 'UPDATE' then
    if (to_jsonb(new) - 'retired_at') = (to_jsonb(old) - 'retired_at') and (new.retired_at is distinct from old.retired_at) then return new; end if;
  end if;
  raise exception 'public.chat_plans226 only allows a new row or the retirement stamp (% refused)', tg_op using errcode = '42501';
end;
$$;

-- every add, retire and revive is a line on the governance double hash chain (E225)
create or replace function public.chat_e226_ledger() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare op text;
begin
  if tg_op = 'INSERT' then op := 'add';
  elsif old.retired_at is null and new.retired_at is not null then op := 'retire';
  else op := 'revive'; end if;
  perform public.org_ledger_append225('chat.plan', new.plan, jsonb_build_object('op', op, 'note', new.note));
  return new;
end;
$$;

drop trigger if exists chat_plans226_guard on public.chat_plans226;
create trigger chat_plans226_guard before insert or update or delete on public.chat_plans226 for each row execute function public.chat_e226_guard();
-- delete reaches the guard too (the guard refuses every operation it does not know)
drop trigger if exists chat_plans226_notrunc on public.chat_plans226;
create trigger chat_plans226_notrunc before truncate on public.chat_plans226 for each statement execute function public.chat_e226_frozen();
drop trigger if exists chat_plans226_ledger on public.chat_plans226;
create trigger chat_plans226_ledger after insert or update on public.chat_plans226 for each row execute function public.chat_e226_ledger();
alter table public.chat_plans226 enable always trigger chat_plans226_guard;
alter table public.chat_plans226 enable always trigger chat_plans226_notrunc;
alter table public.chat_plans226 enable always trigger chat_plans226_ledger;

alter table public.chat_plans226 enable row level security;
alter table public.chat_plans226 force row level security;
revoke all on public.chat_plans226 from public, anon, authenticated;
revoke all on public.chat_plans226 from service_role;
grant select on public.chat_plans226 to service_role;
drop policy if exists chat_plans226_service on public.chat_plans226;
do $$ begin execute format('create policy chat_plans226_service on public.chat_plans226 for all to service_role, %I using (true) with check (true)', current_user); end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. the only writer
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.chat_plan_set226(_plan text, _on boolean, _note text default '')
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare p text := public.chat_plan_norm226(_plan); r public.chat_plans226;
begin
  if p is null or p !~ '^[a-z][a-z0-9_]{1,40}$' then return jsonb_build_object('ok', false, 'error', 'plan_name_bad'); end if;
  perform pg_advisory_xact_lock(hashtextextended('chat_plans226', 0));
  select * into r from public.chat_plans226 c where c.plan = p;
  if not found then
    if not coalesce(_on, false) then return jsonb_build_object('ok', true, 'op', 'none'); end if;
    insert into public.chat_plans226 (plan, note) values (p, left(coalesce(_note, ''), 200));
    return jsonb_build_object('ok', true, 'op', 'add');
  end if;
  if coalesce(_on, false) and r.retired_at is not null then
    update public.chat_plans226 c set retired_at = null where c.plan = p;
    return jsonb_build_object('ok', true, 'op', 'revive');
  elsif not coalesce(_on, false) and r.retired_at is null then
    update public.chat_plans226 c set retired_at = clock_timestamp() where c.plan = p;
    return jsonb_build_object('ok', true, 'op', 'retire');
  end if;
  return jsonb_build_object('ok', true, 'op', 'none');
end;
$$;
revoke all on function public.chat_plan_set226(text, boolean, text) from public, anon, authenticated;
grant execute on function public.chat_plan_set226(text, boolean, text) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. the decision (fail closed)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.chat_plan_ok226(_plan text)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (select 1 from public.chat_plans226 c where c.plan = public.chat_plan_norm226(_plan) and c.retired_at is null);
$$;
revoke all on function public.chat_plan_ok226(text) from public, anon;
grant execute on function public.chat_plan_ok226(text) to authenticated, service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. chat_access: the E2 body, the plan test now reads the table
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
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

  -- Canonical entitlement: Personal Pro+, Business, Business Pro, Business Premium, Business Max, AI grants (the list is the table chat_plans226).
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

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. the DDL guard (the E223 pattern): the walls cannot be undone by a later statement
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.chat_access_guard226() returns event_trigger
language plpgsql set search_path = public, pg_temp as $$
declare r record; pr record;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'function' and (r.object_identity like 'public.chat_access(%' or r.object_identity like 'public.chat_plan_ok226(%' or r.object_identity like 'public.chat_plan_set226(%'))
         or (r.object_type = 'table' and r.object_identity = 'public.chat_plans226') then
        raise exception 'E226 guard: % may not be dropped (the chat plan list is walled); disable the event trigger chat_access_guard226 on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
  else
    for r in select objid from pg_event_trigger_ddl_commands() where object_type = 'function' loop
      select p.proname, p.prosrc, p.prosecdef, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
      if pr.nspname = 'public' and pr.proname = 'chat_access' and (pr.prosrc not like '%chat_plan_ok226%' or not pr.prosecdef) then
        raise exception 'E226 guard: public.chat_access must stay a security definer function that asks chat_plan_ok226 (an old list would take Business Max and Premium away again)' using errcode = '42501';
      end if;
      if pr.nspname = 'public' and pr.proname = 'chat_plan_ok226' and pr.prosrc not like '%chat_plans226%' then
        raise exception 'E226 guard: public.chat_plan_ok226 must read the table chat_plans226' using errcode = '42501';
      end if;
    end loop;
  end if;
end;
$$;

do $guard$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'chat_access_guard226') then
      create event trigger chat_access_guard226 on ddl_command_end when tag in ('CREATE FUNCTION', 'ALTER FUNCTION') execute function public.chat_access_guard226();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'chat_access_guard226_drop') then
      create event trigger chat_access_guard226_drop on sql_drop execute function public.chat_access_guard226();
    end if;
  exception when insufficient_privilege then
    raise notice 'E226: the database owner cannot create event triggers here; the table walls stand, the DDL guard is not armed';
  end;
end
$guard$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. seed: the plans of E2 plus Business Premium and Business Max (a ledger line for each plan that is really added)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $seed$
declare n text;
begin
  foreach n in array array['pro', 'business', 'business_pro', 'business_premium', 'business_max', 'ai_pro', 'ai_business', 'ai_executive'] loop
    perform public.chat_plan_set226(n, true, 'E226 seed: plan list of E2 plus Business Premium and Business Max');
  end loop;
end
$seed$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. SELFTEST (rolled back): leaves nothing behind
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $selftest$
declare n text; l0 integer; l1 integer; v jsonb;
begin
  foreach n in array array['pro','business','business_pro','Business Pro','businesspro','business-pro','ai_pro','ai_business','ai_executive','business_premium','Business Premium','businesspremium','business_max','Business Max','businessmax','BUSINESS-MAX','  business_max  '] loop
    if not public.chat_plan_ok226(n) then raise exception 'E226 selftest: plan % must be allowed', n; end if;
  end loop;
  foreach n in array array['','basic','Basic','free','trial','business_maxx','max','premium','business_max_extra','enterprise'] loop
    if public.chat_plan_ok226(n) then raise exception 'E226 selftest: plan % must be refused', n; end if;
  end loop;
  if public.chat_plan_ok226(null) then raise exception 'E226 selftest: a null plan must be refused'; end if;
  begin
    l0 := (public.org_ledger_verify225() ->> 'lines')::integer;
    if (public.chat_plan_set226('zz_selftest_plan', true, 'selftest') ->> 'op') <> 'add' then raise exception 'E226 selftest: add'; end if;
    if not public.chat_plan_ok226('ZZ-Selftest-Plan') then raise exception 'E226 selftest: a new plan must be allowed'; end if;
    if (public.chat_plan_set226('zz_selftest_plan', true, 'selftest') ->> 'op') <> 'none' then raise exception 'E226 selftest: adding twice must do nothing'; end if;
    if (public.chat_plan_set226('zz_selftest_plan', false) ->> 'op') <> 'retire' then raise exception 'E226 selftest: retire'; end if;
    if public.chat_plan_ok226('zz_selftest_plan') then raise exception 'E226 selftest: a retired plan must be refused'; end if;
    if (public.chat_plan_set226('zz_selftest_plan', true) ->> 'op') <> 'revive' then raise exception 'E226 selftest: revive'; end if;
    if (public.chat_plan_set226('bad name!', true) ->> 'error') is distinct from 'plan_name_bad' then raise exception 'E226 selftest: a bad name must be refused'; end if;
    v := public.org_ledger_verify225(); l1 := (v ->> 'lines')::integer;
    if not (v ->> 'ok')::boolean or l1 <> l0 + 3 then raise exception 'E226 selftest: the ledger must hold exactly the three new lines and verify: %', v; end if;
    begin delete from public.chat_plans226 where plan = 'zz_selftest_plan'; raise exception 'E226 selftest: a delete was allowed'; exception when insufficient_privilege then null; end;
    begin update public.chat_plans226 set note = 'changed' where plan = 'zz_selftest_plan'; raise exception 'E226 selftest: an edit of the note was allowed'; exception when insufficient_privilege then null; end;
    begin execute 'truncate public.chat_plans226'; raise exception 'E226 selftest: a truncate was allowed'; exception when insufficient_privilege then null; end;
    if exists (select 1 from pg_event_trigger where evtname = 'chat_access_guard226') then
      begin
        execute $q$create or replace function public.chat_access(_user_id uuid) returns boolean language sql stable security definer set search_path = public as $b$ select false $b$$q$;
        raise exception 'E226 selftest: the guard allowed an old chat_access';
      exception when insufficient_privilege then null; end;
      begin execute 'drop table public.chat_plans226'; raise exception 'E226 selftest: the guard allowed dropping the table'; exception when insufficient_privilege then null; end;
    end if;
    raise exception 'E226_SELFTEST_ROLLBACK';
  exception when others then
    if sqlerrm <> 'E226_SELFTEST_ROLLBACK' then raise; end if;
  end;
  raise notice 'E226 selftest: ALL RULES PASSED (rows rolled back)';
end
$selftest$;
