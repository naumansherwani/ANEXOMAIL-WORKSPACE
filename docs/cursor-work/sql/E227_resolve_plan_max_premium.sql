
-- E227 (phase BL-AWAM-ORG, SIDE: AWAM main line, his 12 Dec 2026 words: LOOK AT EVERY DOT OF THE LIVE SITE, FIX EVERY BUG AT ONCE; the SQL must be the world's most advanced and match the web install).
-- =================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: docs/cursor-work/live-snapshot/sql/schema-public.sql (the live body of public.resolve_plan(uuid,text), the ONE plan source of 16 Rust files and of E30 dashboard truth and E100 plan interop),
--   sql/phase48_storage_quota.sql (storage_plans, storage_plan_of), E30_dashboard_truth.sql (storage limit by plan, fallback trial), E219..E221 (business_premium and business_max are real plans), E226 (chat plan list), E225 (the governance ledger).
-- ADVANCE-RESEARCH: [BL-AWAM-ORG] docs/claude/AWAM-ORG-FEATURE-CHECKLIST-11DEC.md (ORG-81, ORG-82). A package is DATA and one plan reader serves every door (his 10 Dec word): the reader must know every plan the product sells, and a later edit must not be able to take a plan away silently.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E227.sql
-- E227 (12 Dec 2026): the plan resolver knows Business Premium and Business Max, an AI add-on never takes a plan away, and the resolver is guarded and written on the governance ledger.
--
-- FOUND live (my own Chrome tab, the Max test account, read only, 12 Dec 00:2x): CRM said "CRM is on Pro and above" on every panel and Work said "Tasks and boards are a Pro+ feature" on the top package.
-- ROOT CAUSE (read in the live schema): public.resolve_plan clamps every plan that is not exactly basic, pro, business or business_pro to basic. Business Premium and Business Max therefore reach every Rust gate as BASIC
--   (CRM, Work, promises, people leads, calendar cost, analytics, mail, security, the dashboard). The Rust lists that I widened on 11 Dec could never see the plan name.
-- WHAT THIS FILE DOES (additive, idempotent; no customer row is touched):
--   1) plan_rank227(text): one pure ordered list basic < pro < business < business_pro < business_premium < business_max (-1 for anything else).
--   2) resolve_plan_pure227(family_plan, trial_plan, family_ai): the decision as a PURE function (no table read, so it is tested without rows). Same rules as the old body: the family plan wins over the trial plan,
--      names are lower-cased and spaces and dashes become underscores, an unknown plan is basic. NEW: premium and max are known; an AI grant only raises a plan, it never lowers one
--      (ai_executive = at least business_pro, ai_business, ai_pro and ai = at least business), so a Max account with an AI add-on stays Max.
--   3) public.resolve_plan(_user_id, _email): the SAME reads and the SAME signature, security definer, pinned search_path, ACL kept (create or replace); it now asks the pure function.
--      If the live body is not the one this file understands (no family_accounts and trial_accounts reads) the file STOPS with a plain line and changes nothing.
--   4) storage_plans rows for business_premium and business_max, copied from the business_pro row (a pooled plan), only when missing: the dashboard, the Domains mailbox count and the chat storage
--      read storage_plans by plan name and fall back to trial (1 GB, 1 mailbox) when there is no row, so without this the resolver fix would LOWER Max below Basic. These numbers are a PLACEHOLDER equal to Business Pro;
--      the founder's own Max and Premium numbers still replace them later (his word, bug list O-02). Each added row is a ledger line.
--   5) Ledger: one line (kind plan.resolve) carrying the SHA-256 of the new function source, appended only when that hash is new, on the SHA-256 and SHA-512 double chain of E225.
--   6) DDL guard (the E223 and E226 pattern): refuses a CREATE or ALTER FUNCTION that puts a resolve_plan without the pure function (an old body would take Premium and Max away again),
--      and refuses to DROP resolve_plan or the two helpers.
--   7) SELFTEST (rolled back): every plan and AI combination, no downgrade, ranks, the guard.
-- Needs E225 and E226 (the file stops with a plain line when they are missing).
set search_path = public, extensions;

do $needs$
begin
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null or to_regprocedure('public.org_ledger_verify225()') is null then
    raise exception 'E227 needs E225 first (the governance ledger): run the SQL line again, it runs the files in number order';
  end if;
  if to_regprocedure('public.chat_plan_ok226(text)') is null then
    raise exception 'E227 needs E226 first: run the SQL line again, it runs the files in number order';
  end if;
  if to_regprocedure('public.resolve_plan(uuid,text)') is null then
    raise exception 'E227: public.resolve_plan(uuid,text) does not exist; check the plan resolver first';
  end if;
end
$needs$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. the ordered plan list, pure
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.plan_rank227(_plan text)
returns integer
language sql
immutable
parallel safe
set search_path = public, pg_temp
as $$
  select case coalesce(_plan, '')
           when 'basic' then 0
           when 'pro' then 1
           when 'business' then 2
           when 'business_pro' then 3
           when 'business_premium' then 4
           when 'business_max' then 5
           else -1
         end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. the decision, pure (no table is read here)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.resolve_plan_pure227(_family_plan text, _trial_plan text, _family_ai text)
returns text
language plpgsql
immutable
parallel safe
set search_path = public, pg_temp
as $$
declare
  wp text;
  floor_plan text := 'basic';
  ai text := lower(coalesce(_family_ai, ''));
begin
  wp := lower(coalesce(_family_plan, _trial_plan, 'basic'));
  wp := regexp_replace(wp, '[\s-]+', '_', 'g');
  wp := case wp when 'businesspro' then 'business_pro' when 'businesspremium' then 'business_premium' when 'businessmax' then 'business_max' else wp end;
  if public.plan_rank227(wp) < 0 then
    wp := 'basic';
  end if;

  -- an AI grant only RAISES a plan; it never takes one away (the old body forced business_pro, which would have lowered Premium and Max)
  if ai = 'ai_executive' then
    floor_plan := 'business_pro';
  elsif ai in ('ai_business', 'ai_pro', 'ai') then
    floor_plan := 'business';
  end if;

  if public.plan_rank227(floor_plan) > public.plan_rank227(wp) then
    return floor_plan;
  end if;
  return wp;
end;
$$;

revoke all on function public.plan_rank227(text) from public, anon;
revoke all on function public.resolve_plan_pure227(text, text, text) from public, anon;
grant execute on function public.plan_rank227(text) to authenticated, service_role;
grant execute on function public.resolve_plan_pure227(text, text, text) to authenticated, service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. the resolver: same reads, same signature, same grants; the decision is the pure function
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $body$
declare old_src text;
begin
  select p.prosrc into old_src from pg_proc p where p.oid = 'public.resolve_plan(uuid,text)'::regprocedure;
  if old_src not like '%resolve_plan_pure227%' and (old_src not like '%family_accounts%' or old_src not like '%trial_accounts%') then
    raise exception 'E227: the live resolve_plan is not the body this file understands (it does not read family_accounts and trial_accounts); nothing was changed, send the function text to Claude';
  end if;
end
$body$;

create or replace function public.resolve_plan(_user_id uuid, _email text)
returns text
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  anexo text;
  family_plan text;
  family_ai text;
  trial_plan text;
  trial_addr text;
  addr text;
begin
  anexo := case when lower(_email) like '%@anexomail.com' then lower(_email) else null end;

  select f.plan, f.ai_plan into family_plan, family_ai
  from public.family_accounts f
  where f.email = anexo
  limit 1;

  select t.plan, t.anexomail_address into trial_plan, trial_addr
  from public.trial_accounts t
  where t.user_id = _user_id
  limit 1;

  addr := lower(coalesce(trial_addr, anexo, ''));

  if family_plan is null and addr <> '' then
    select f.plan, f.ai_plan into family_plan, family_ai
    from public.family_accounts f
    where f.email = addr
    limit 1;
  end if;

  -- E227: the decision is one pure function (premium and max are known, an AI grant never lowers a plan)
  return public.resolve_plan_pure227(family_plan, trial_plan, family_ai);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. storage_plans: the plan names the product sells must have a row (placeholder = the business_pro row, until his own numbers)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $store$
declare p text; n int;
begin
  if to_regclass('public.storage_plans') is null then
    raise notice 'E227: storage_plans does not exist here; the storage rows are skipped';
    return;
  end if;
  if not exists (select 1 from public.storage_plans where plan_id = 'business_pro') then
    raise notice 'E227: storage_plans has no business_pro row to copy; the storage rows are skipped';
    return;
  end if;
  foreach p in array array['business_premium', 'business_max'] loop
    insert into public.storage_plans (plan_id, per_mailbox_bytes, mailbox_limit, pooled_bytes, max_send_bytes)
      select p, s.per_mailbox_bytes, s.mailbox_limit, s.pooled_bytes, s.max_send_bytes from public.storage_plans s where s.plan_id = 'business_pro'
      on conflict (plan_id) do nothing;
    get diagnostics n = row_count;
    if n > 0 then
      perform public.org_ledger_append225('plan.storage', p, jsonb_build_object('op', 'add', 'copied_from', 'business_pro', 'placeholder', true));
    end if;
  end loop;
end
$store$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. the governance ledger line for the resolver (only when its source is new)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $ledger$
declare h text; last_h text;
begin
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex') into h from pg_proc p where p.oid = 'public.resolve_plan(uuid,text)'::regprocedure;
  select l.payload ->> 'sha256' into last_h from public.org_system_ledger225 l where l.kind = 'plan.resolve' order by l.seq desc limit 1;
  if last_h is distinct from h then
    perform public.org_ledger_append225('plan.resolve', 'resolve_plan', jsonb_build_object('op', 'widen', 'sha256', h, 'plans', 'basic,pro,business,business_pro,business_premium,business_max'));
  end if;
end
$ledger$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. the DDL guard (the E223 and E226 pattern)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.resolve_plan_guard227() returns event_trigger
language plpgsql set search_path = public, pg_temp as $$
declare r record; pr record;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if r.object_type = 'function' and (r.object_identity like 'public.resolve_plan(%' or r.object_identity like 'public.resolve_plan_pure227(%' or r.object_identity like 'public.plan_rank227(%') then
        raise exception 'E227 guard: % may not be dropped (every plan gate reads it); disable the event trigger resolve_plan_guard227 on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
  else
    for r in select objid from pg_event_trigger_ddl_commands() where object_type = 'function' loop
      select p.proname, p.prosrc, p.prosecdef, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
      if pr.nspname = 'public' and pr.proname = 'resolve_plan' and (pr.prosrc not like '%resolve_plan_pure227%' or not pr.prosecdef) then
        raise exception 'E227 guard: public.resolve_plan must stay a security definer function that asks resolve_plan_pure227 (an old body would take Business Premium and Business Max away again)' using errcode = '42501';
      end if;
      if pr.nspname = 'public' and pr.proname = 'resolve_plan_pure227' and (pr.prosrc not like '%business_max%' or pr.prosrc not like '%business_premium%') then
        raise exception 'E227 guard: public.resolve_plan_pure227 must keep business_premium and business_max' using errcode = '42501';
      end if;
      if pr.nspname = 'public' and pr.proname = 'plan_rank227' and (pr.prosrc not like '%business_max%' or pr.prosrc not like '%business_premium%') then
        raise exception 'E227 guard: public.plan_rank227 must keep business_premium and business_max' using errcode = '42501';
      end if;
    end loop;
  end if;
end;
$$;

do $guard$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'resolve_plan_guard227') then
      create event trigger resolve_plan_guard227 on ddl_command_end when tag in ('CREATE FUNCTION', 'ALTER FUNCTION') execute function public.resolve_plan_guard227();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'resolve_plan_guard227_drop') then
      create event trigger resolve_plan_guard227_drop on sql_drop execute function public.resolve_plan_guard227();
    end if;
  exception when insufficient_privilege then
    raise notice 'E227: the database owner cannot create event triggers here; the function walls stand, the DDL guard is not armed';
  end;
end
$guard$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. SELFTEST (rolled back): the decision for every plan and every AI grant, no downgrade, ranks, ledger, guard
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $selftest$
declare
  st text;
  bad int := 0;
  guard_armed boolean;
  refused boolean;
  before_n bigint;
  after_n bigint;
begin
  -- the table: (family plan, trial plan, family ai, expected)
  for st in
    select format('%s|%s|%s|%s', coalesce(a,'~'), coalesce(b,'~'), coalesce(c,'~'), e) from (values
      (null, null, null, 'basic'),
      (null, 'basic', null, 'basic'),
      (null, 'pro', null, 'pro'),
      (null, 'business', null, 'business'),
      (null, 'business_pro', null, 'business_pro'),
      (null, 'business_premium', null, 'business_premium'),
      (null, 'business_max', null, 'business_max'),
      (null, 'Business Pro', null, 'business_pro'),
      (null, 'Business-Max', null, 'business_max'),
      (null, 'Business  Premium', null, 'business_premium'),
      (null, 'businessmax', null, 'business_max'),
      (null, 'businesspremium', null, 'business_premium'),
      (null, 'businesspro', null, 'business_pro'),
      (null, 'enterprise', null, 'basic'),
      (null, 'free', null, 'basic'),
      (null, '', null, 'basic'),
      (null, 'business_maxx', null, 'basic'),
      ('pro', 'business_max', null, 'pro'),
      ('business_max', 'basic', null, 'business_max'),
      (null, 'basic', 'ai_executive', 'business_pro'),
      (null, 'pro', 'ai_business', 'business'),
      (null, 'pro', 'ai_pro', 'business'),
      (null, 'basic', 'ai', 'business'),
      (null, 'business', 'ai_executive', 'business_pro'),
      (null, 'business_pro', 'ai_business', 'business_pro'),
      (null, 'business_premium', 'ai_executive', 'business_premium'),
      (null, 'business_max', 'ai_executive', 'business_max'),
      (null, 'business_max', 'ai_pro', 'business_max'),
      (null, 'business_premium', 'ai_business', 'business_premium'),
      (null, 'business_max', 'AI_EXECUTIVE', 'business_max'),
      (null, 'basic', 'something_else', 'basic')
    ) t(a, b, c, e)
  loop
    if public.resolve_plan_pure227(nullif(split_part(st, '|', 1), '~'), nullif(split_part(st, '|', 2), '~'), nullif(split_part(st, '|', 3), '~')) is distinct from split_part(st, '|', 4) then
      bad := bad + 1;
      raise warning 'E227 selftest row failed: % -> got %', st, public.resolve_plan_pure227(nullif(split_part(st, '|', 1), '~'), nullif(split_part(st, '|', 2), '~'), nullif(split_part(st, '|', 3), '~'));
    end if;
  end loop;
  if bad > 0 then raise exception 'E227 selftest: % row(s) of the plan table are wrong', bad; end if;

  if not (public.plan_rank227('basic') = 0 and public.plan_rank227('pro') = 1 and public.plan_rank227('business') = 2 and public.plan_rank227('business_pro') = 3
          and public.plan_rank227('business_premium') = 4 and public.plan_rank227('business_max') = 5
          and public.plan_rank227('free') = -1 and public.plan_rank227('') = -1 and public.plan_rank227(null) = -1) then
    raise exception 'E227 selftest: the plan ranks are wrong';
  end if;

  if not exists (select 1 from pg_proc p where p.oid = 'public.resolve_plan(uuid,text)'::regprocedure and p.prosrc like '%resolve_plan_pure227%' and p.prosecdef) then
    raise exception 'E227 selftest: resolve_plan does not ask the pure function or is not security definer';
  end if;
  if exists (select 1 from pg_proc p where p.oid = 'public.resolve_plan(uuid,text)'::regprocedure and not coalesce(p.proconfig, '{}'::text[]) && array['search_path=public, pg_temp']) then
    raise exception 'E227 selftest: resolve_plan has no pinned search_path';
  end if;

  -- the ledger line exists and the double chain still verifies
  if not exists (select 1 from public.org_system_ledger225 where kind = 'plan.resolve') then
    raise exception 'E227 selftest: the plan.resolve ledger line is missing';
  end if;
  if not coalesce((select (public.org_ledger_verify225() ->> 'ok')::boolean), false) then
    raise exception 'E227 selftest: the governance ledger does not verify';
  end if;

  -- the guard refuses a resolver that does not ask the pure function (rolled back)
  select exists (select 1 from pg_event_trigger where evtname = 'resolve_plan_guard227') into guard_armed;
  if guard_armed then
    refused := false;
    begin
      execute $f$create or replace function public.resolve_plan(_user_id uuid, _email text) returns text language sql security definer set search_path = public, pg_temp as $b$ select 'basic'::text $b$$f$;
    exception when insufficient_privilege then
      refused := true;
    end;
    if not refused then
      raise exception 'E227 selftest: the guard did not refuse an old resolve_plan';
    end if;
  end if;
end
$selftest$;
