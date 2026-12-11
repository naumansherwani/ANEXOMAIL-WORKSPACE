
-- E227 (phase BL-AWAM-ORG, SIDE: AWAM main line, his 12 Dec 2026 words: LOOK AT EVERY DOT OF THE LIVE SITE, FIX EVERY BUG AT ONCE; EDIT E227 AT THE WORLD'S SUPER ADVANCE LEVEL; FROM NOW EVERY SQL IN THE REPO IS WRITTEN AFTER READING THE OLD E-SERIES).
-- =================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: docs/cursor-work/live-snapshot/sql/schema-public.sql (the live body of public.resolve_plan(uuid,text) and the shapes of family_accounts and trial_accounts), sql/phase48_storage_quota.sql (storage_plans, storage_plan_of),
--   E30_dashboard_truth.sql (storage limit by plan, fallback trial), E15_business_domains.sql and E27_business_pro_mailboxes_unlimited.sql (mailbox limit from storage_plans), E100_plan_interop_matrix.sql (plan_norm, plan_rank, plan_catalog),
--   E219..E221 (business_premium and business_max are real plans), E225 (the governance double hash chain), E226 (the helper plus DDL guard plus ledger pattern).
-- E-SERIES-READ: E226 (pure helper, guard and ledger pattern), E225 (org_ledger_append225, the SHA-256 and SHA-512 double chain), E223 (event-trigger guard that refuses an unsafe statement, dry-run default, session_replication_role proof), E222 (a census that reads only real rows, quarantine that never moves rows),
--   E30 (the reader of resolve_plan and the trial fallback it uses), E100 (plan_norm and plan_rank), E15 and E27 (the mailbox limit), E88 (booking caps read their OWN plan source, so they are not touched here).
-- ADVANCE-RESEARCH: [BL-AWAM-ORG] docs/claude/AWAM-ORG-FEATURE-CHECKLIST-11DEC.md (ORG-81 to ORG-84). A package is DATA and one plan reader serves every door (his 10 Dec word): the reader must know every plan the product sells, a later edit must not take a plan away silently,
--   and a plan that resolves BELOW what was sold must be seen by a query, not by a customer. WEB SEARCH 12 Dec 2026 (result list only, nothing quoted): the PostgreSQL event trigger pages (ddl_command_end sees ALTER TABLE, so a DISABLE TRIGGER can be refused); the idea of a drift query is the repo's own (E222 census).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E227.sql
-- E227 (12 Dec 2026): the plan resolver knows Business Premium and Business Max, an AI add-on never takes a plan away, the sold plans have storage rows, and all of it is guarded, audited on the governance ledger and checked against live data.
--
-- FOUND live (my own Chrome tab, the Max test account, read only, 12 Dec 00:2x): CRM said "CRM is on Pro and above" on every panel and Work said "Tasks and boards are a Pro+ feature" on the top package.
-- ROOT CAUSE (read in the live schema): public.resolve_plan clamps every plan that is not exactly basic, pro, business or business_pro to basic. Business Premium and Business Max therefore reach every Rust gate as BASIC
--   (CRM, Work, promises, people leads, calendar cost, analytics, mail, security, the dashboard). The Rust lists that I widened on 11 Dec were right but could never see the plan name.
-- WHAT THIS FILE DOES (additive, IDEMPOTENT; no customer row is touched):
--   1) plan_norm227 and plan_rank227: one pure normaliser and one ordered list basic < pro < business < business_pro < business_premium < business_max (-1 for anything else).
--   2) resolve_plan_pure227(family_plan, trial_plan, family_ai): the decision as a PURE function (no table read). Same rules as the old body; premium and max are known; an AI grant only RAISES a plan.
--   3) public.resolve_plan(_user_id, _email): SAME reads, SAME signature, security definer, pinned search_path, ACL kept; it asks the pure function. The hot path was checked: both reads are primary or unique key lookups (family_accounts.email, trial_accounts.user_id), no index is missing.
--      If the live body is not one this file understands the file STOPS with a plain line and changes nothing.
--   4) storage_plans rows for business_premium and business_max copied from the business_pro row (a PLACEHOLDER until his own numbers), because every reader falls back to trial (1 GB, 1 mailbox) without a row and the fix would otherwise LOWER Max below Basic.
--      The table gets three ENABLE ALWAYS triggers: a sold plan's row can never be deleted, the table can never be truncated, and every added row or changed number is a line on the governance ledger (a plan number cannot change silently).
--   5) plan_resolver_drift227(): a read-only census of every account whose resolved plan is BELOW the plan it was sold (this very bug would have been found by it). CHECK_E227 demands zero rows on the live data.
--   6) Ledger: one line (kind plan.resolve) with the SHA-256 AND SHA-512 of the running resolver, appended only when the source is new.
--   7) DDL guard (the E223 and E226 pattern, extended): refuses an old resolver, a helper that loses Premium or Max, any DROP of the helpers, and an ALTER TABLE that leaves a storage_plans trigger disabled.
--   8) SELFTEST (asserted facts, refusal tests, parity with the old behaviour over 1568 combinations, property tests): everything runs inside one DO block that aborts (and so rolls back) on the first wrong fact.
-- HOW TO UNDO ON PURPOSE: disable the two event triggers resolve_plan_guard227 and resolve_plan_guard227_drop (database owner), then replace the function; the ledger keeps the line of what was there.
-- Needs E225 (the file stops with a plain line when it is missing).
set search_path = public, extensions;

do $needs$
begin
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null or to_regprocedure('public.org_ledger_verify225()') is null then
    raise exception 'E227 needs E225 first (the governance ledger): run the SQL line again, it runs the files in number order';
  end if;
  if to_regprocedure('public.resolve_plan(uuid,text)') is null then
    raise exception 'E227: public.resolve_plan(uuid,text) does not exist; check the plan resolver first';
  end if;
end
$needs$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. the pure helpers: one normaliser, one ordered plan list
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.plan_norm227(_plan text)
returns text
language sql
immutable
parallel safe
set search_path = public, pg_temp
as $$
  select case q.p when 'businesspro' then 'business_pro' when 'businesspremium' then 'business_premium' when 'businessmax' then 'business_max' else q.p end
  from (select regexp_replace(lower(coalesce(_plan, '')), '[\s-]+', '_', 'g') as p) q;
$$;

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
  wp text := public.plan_norm227(coalesce(_family_plan, _trial_plan, 'basic'));
  floor_plan text := 'basic';
  ai text := lower(coalesce(_family_ai, ''));
begin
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

revoke all on function public.plan_norm227(text) from public, anon;
revoke all on function public.plan_rank227(text) from public, anon;
revoke all on function public.resolve_plan_pure227(text, text, text) from public, anon;
grant execute on function public.plan_norm227(text) to authenticated, service_role;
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
-- 4. storage_plans: the sold plans must keep a row (a row can never be deleted, the table never truncated, every change is a ledger line)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.storage_plans_guard227() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then
    raise exception 'E227 guard: storage_plans may not be truncated (every plan reader falls back to trial without its rows)' using errcode = '42501';
  end if;
  -- EDITED 12 Dec 2026 (his word: edit the SQL that exists): the protected plans are READ from package_fact, so a plan added by the door E230 is protected too; trial stays
  if old.plan_id = 'trial' or exists (select 1 from public.package_fact f where f.plan = old.plan_id) then
    raise exception 'E227 guard: the storage row of the sold plan % may not be deleted (change its numbers instead; every reader falls back to trial without it)', old.plan_id using errcode = '42501';
  end if;
  return old;
end;
$$;

create or replace function public.storage_plans_ledger227() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'INSERT' then
    perform public.org_ledger_append225('plan.storage', new.plan_id, jsonb_build_object('op', 'add',
      'per_mailbox_bytes', new.per_mailbox_bytes, 'mailbox_limit', new.mailbox_limit, 'pooled_bytes', new.pooled_bytes, 'max_send_bytes', new.max_send_bytes));
  elsif (old.per_mailbox_bytes, old.mailbox_limit, old.pooled_bytes, old.max_send_bytes) is distinct from (new.per_mailbox_bytes, new.mailbox_limit, new.pooled_bytes, new.max_send_bytes) then
    perform public.org_ledger_append225('plan.storage', new.plan_id, jsonb_build_object('op', 'update',
      'old', jsonb_build_object('per_mailbox_bytes', old.per_mailbox_bytes, 'mailbox_limit', old.mailbox_limit, 'pooled_bytes', old.pooled_bytes, 'max_send_bytes', old.max_send_bytes),
      'new', jsonb_build_object('per_mailbox_bytes', new.per_mailbox_bytes, 'mailbox_limit', new.mailbox_limit, 'pooled_bytes', new.pooled_bytes, 'max_send_bytes', new.max_send_bytes)));
  end if;
  return new;
end;
$$;

revoke all on function public.storage_plans_guard227() from public, anon, authenticated;
revoke all on function public.storage_plans_ledger227() from public, anon, authenticated;

do $store$
declare p text; n int;
begin
  if to_regclass('public.storage_plans') is null then
    raise notice 'E227: storage_plans does not exist here; the storage rows and their walls are skipped';
    return;
  end if;
  if not exists (select 1 from public.storage_plans where plan_id = 'business_pro') then
    raise notice 'E227: storage_plans has no business_pro row to copy; the storage rows and their walls are skipped';
    return;
  end if;

  -- the triggers first, so that the seed below is itself a ledger line
  drop trigger if exists storage_plans_guard227 on public.storage_plans;
  create trigger storage_plans_guard227 before delete on public.storage_plans for each row execute function public.storage_plans_guard227();
  drop trigger if exists storage_plans_truncate227 on public.storage_plans;
  create trigger storage_plans_truncate227 before truncate on public.storage_plans for each statement execute function public.storage_plans_guard227();
  drop trigger if exists storage_plans_ledger227 on public.storage_plans;
  create trigger storage_plans_ledger227 after insert or update on public.storage_plans for each row execute function public.storage_plans_ledger227();
  alter table public.storage_plans enable always trigger storage_plans_guard227;
  alter table public.storage_plans enable always trigger storage_plans_truncate227;
  alter table public.storage_plans enable always trigger storage_plans_ledger227;

  foreach p in array array['business_premium', 'business_max'] loop
    insert into public.storage_plans (plan_id, per_mailbox_bytes, mailbox_limit, pooled_bytes, max_send_bytes)
      select p, s.per_mailbox_bytes, s.mailbox_limit, s.pooled_bytes, s.max_send_bytes from public.storage_plans s where s.plan_id = 'business_pro'
      on conflict (plan_id) do nothing;
    get diagnostics n = row_count;
  end loop;
end
$store$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. the drift census: accounts that resolve BELOW the plan they were sold (read only, service role only)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.plan_resolver_drift227()
returns table (user_id uuid, stored_plan text, resolved_plan text)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select t.user_id, public.plan_norm227(t.plan), public.resolve_plan(t.user_id, t.anexomail_address)
  from public.trial_accounts t
  where public.plan_rank227(public.plan_norm227(t.plan)) >= 0
    and not exists (select 1 from public.family_accounts f where f.email = lower(coalesce(t.anexomail_address, '')))
    and public.plan_rank227(public.resolve_plan(t.user_id, t.anexomail_address)) < public.plan_rank227(public.plan_norm227(t.plan));
$$;

revoke all on function public.plan_resolver_drift227() from public, anon, authenticated;
grant execute on function public.plan_resolver_drift227() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. the governance ledger line for the resolver (SHA-256 and SHA-512 of the running source, only when it is new)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $ledger$
declare h256 text; h512 text; last_h text;
begin
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex'), encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') into h256, h512 from pg_proc p where p.oid = 'public.resolve_plan(uuid,text)'::regprocedure;
  select l.payload ->> 'sha256' into last_h from public.org_system_ledger225 l where l.kind = 'plan.resolve' order by l.seq desc limit 1;
  if last_h is distinct from h256 then
    perform public.org_ledger_append225('plan.resolve', 'resolve_plan', jsonb_build_object('op', 'widen', 'sha256', h256, 'sha512', h512, 'plans', 'basic,pro,business,business_pro,business_premium,business_max'));
  end if;
end
$ledger$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. the DDL guard (the E223 and E226 pattern, extended to the storage triggers)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.resolve_plan_guard227() returns event_trigger
language plpgsql set search_path = public, pg_temp as $$
declare r record; pr record; sp oid := to_regclass('public.storage_plans')::oid;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if r.object_type = 'function' and (r.object_identity like 'public.resolve_plan(%' or r.object_identity like 'public.resolve_plan_pure227(%'
                                         or r.object_identity like 'public.plan_rank227(%' or r.object_identity like 'public.plan_norm227(%'
                                         or r.object_identity like 'public.plan_resolver_drift227(%') then
        raise exception 'E227 guard: % may not be dropped (every plan gate reads it); disable the event trigger resolve_plan_guard227 on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
  else
    for r in select objid, object_type from pg_event_trigger_ddl_commands() where object_type in ('function', 'table') loop
      if r.object_type = 'function' then
        select p.proname, p.prosrc, p.prosecdef, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
        if pr.nspname = 'public' and pr.proname = 'resolve_plan' and (pr.prosrc not like '%resolve_plan_pure227%' or not pr.prosecdef) then
          raise exception 'E227 guard: public.resolve_plan must stay a security definer function that asks resolve_plan_pure227 (an old body would take Business Premium and Business Max away again)' using errcode = '42501';
        end if;
        if pr.nspname = 'public' and pr.proname = 'resolve_plan_pure227' and (pr.prosrc not like '%plan_rank227%' or pr.prosrc not like '%plan_norm227%') then
          raise exception 'E227 guard: public.resolve_plan_pure227 must keep asking plan_norm227 and plan_rank227' using errcode = '42501';
        end if;
        if pr.nspname = 'public' and pr.proname = 'plan_rank227' and (pr.prosrc not like '%business_max%' or pr.prosrc not like '%business_premium%') then
          raise exception 'E227 guard: public.plan_rank227 must keep business_premium and business_max' using errcode = '42501';
        end if;
        if pr.nspname = 'public' and pr.proname = 'plan_norm227' and (pr.prosrc not like '%businessmax%' or pr.prosrc not like '%businesspremium%') then
          raise exception 'E227 guard: public.plan_norm227 must keep the businessmax and businesspremium spellings' using errcode = '42501';
        end if;
      elsif sp is not null and r.objid = sp then
        if (select count(*) from pg_trigger t where t.tgrelid = sp and t.tgname in ('storage_plans_guard227', 'storage_plans_truncate227', 'storage_plans_ledger227') and t.tgenabled in ('A', 'O')) <> 3 then
          raise exception 'E227 guard: the three storage_plans triggers must stay enabled (a plan row can not be deleted or changed without a ledger line); disable the event trigger resolve_plan_guard227 on purpose first' using errcode = '42501';
        end if;
      end if;
    end loop;
  end if;
end;
$$;
revoke all on function public.resolve_plan_guard227() from public, anon, authenticated;

do $guard$
begin
  begin
    -- always recreated, so that a guard from an earlier run with fewer command tags is replaced
    drop event trigger if exists resolve_plan_guard227;
    create event trigger resolve_plan_guard227 on ddl_command_end when tag in ('CREATE FUNCTION', 'ALTER FUNCTION', 'ALTER TABLE') execute function public.resolve_plan_guard227();
    drop event trigger if exists resolve_plan_guard227_drop;
    create event trigger resolve_plan_guard227_drop on sql_drop execute function public.resolve_plan_guard227();
  exception when insufficient_privilege then
    raise notice 'E227: the database owner cannot create event triggers here; the function and trigger walls stand, the DDL guard is not armed';
  end;
end
$guard$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. SELFTEST: asserted facts, refusal tests, parity with the old behaviour, property tests. One DO block: the first wrong fact aborts it and rolls everything back.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e227_ok(_ok boolean, _what text) returns void language plpgsql as $$
begin
  if _ok is not true then
    raise exception 'E227 selftest: %', _what;
  end if;
  perform set_config('e227.facts', (coalesce(nullif(current_setting('e227.facts', true), ''), '0')::int + 1)::text, true);
end
$$;

-- a statement that must be refused by a wall (42501); true = refused
create or replace function pg_temp.e227_refused(_sql text) returns boolean language plpgsql as $$
begin
  execute _sql;
  return false;
exception when insufficient_privilege then
  return true;
end
$$;

-- the OLD decision, copied from the live body, so the new one can be proven equal for every old plan
create or replace function pg_temp.e227_old(_family_plan text, _trial_plan text, _family_ai text) returns text language plpgsql as $$
declare workspace_plan text; ai_plan text; result text;
begin
  workspace_plan := lower(coalesce(_family_plan, _trial_plan, 'basic'));
  workspace_plan := regexp_replace(workspace_plan, '[\s-]+', '_', 'g');
  if workspace_plan not in ('basic', 'pro', 'business', 'business_pro') then workspace_plan := 'basic'; end if;
  ai_plan := lower(coalesce(_family_ai, ''));
  result := workspace_plan;
  if ai_plan = 'ai_executive' then result := 'business_pro';
  elsif ai_plan in ('ai_business', 'ai_pro', 'ai') then
    if workspace_plan not in ('business', 'business_pro') then result := 'business'; end if;
  end if;
  return result;
end
$$;

do $selftest$
declare
  st text;
  bad int;
  n_rows int;
  guard_armed boolean := exists (select 1 from pg_event_trigger where evtname = 'resolve_plan_guard227');
  has_store boolean := to_regclass('public.storage_plans') is not null and exists (select 1 from pg_trigger where tgname = 'storage_plans_guard227');
  ledger_lines bigint;
  l_same bigint;
  l_changed bigint;
begin
  -- 1. the decision table (every plan, every spelling, every AI grant)
  bad := 0;
  for st in
    select format('%s|%s|%s|%s', coalesce(a, '~'), coalesce(b, '~'), coalesce(c, '~'), e) from (values
      (null, null, null, 'basic'), (null, 'basic', null, 'basic'), (null, 'pro', null, 'pro'), (null, 'business', null, 'business'),
      (null, 'business_pro', null, 'business_pro'), (null, 'business_premium', null, 'business_premium'), (null, 'business_max', null, 'business_max'),
      (null, 'Business Pro', null, 'business_pro'), (null, 'Business-Max', null, 'business_max'), (null, 'Business  Premium', null, 'business_premium'),
      (null, 'businessmax', null, 'business_max'), (null, 'businesspremium', null, 'business_premium'), (null, 'businesspro', null, 'business_pro'),
      (null, 'enterprise', null, 'basic'), (null, 'free', null, 'basic'), (null, '', null, 'basic'), (null, 'business_maxx', null, 'basic'),
      ('pro', 'business_max', null, 'pro'), ('business_max', 'basic', null, 'business_max'),
      (null, 'basic', 'ai_executive', 'business_pro'), (null, 'pro', 'ai_business', 'business'), (null, 'pro', 'ai_pro', 'business'), (null, 'basic', 'ai', 'business'),
      (null, 'business', 'ai_executive', 'business_pro'), (null, 'business_pro', 'ai_business', 'business_pro'),
      (null, 'business_premium', 'ai_executive', 'business_premium'), (null, 'business_max', 'ai_executive', 'business_max'), (null, 'business_max', 'ai_pro', 'business_max'),
      (null, 'business_premium', 'ai_business', 'business_premium'), (null, 'business_max', 'AI_EXECUTIVE', 'business_max'), (null, 'basic', 'something_else', 'basic')
    ) t(a, b, c, e)
  loop
    if public.resolve_plan_pure227(nullif(split_part(st, '|', 1), '~'), nullif(split_part(st, '|', 2), '~'), nullif(split_part(st, '|', 3), '~')) is distinct from split_part(st, '|', 4) then
      bad := bad + 1;
      raise warning 'E227 selftest row failed: %', st;
    end if;
  end loop;
  perform pg_temp.e227_ok(bad = 0, bad || ' row(s) of the plan decision table are wrong');

  -- 2. the ranks and the normaliser
  perform pg_temp.e227_ok(public.plan_rank227('basic') = 0 and public.plan_rank227('pro') = 1 and public.plan_rank227('business') = 2 and public.plan_rank227('business_pro') = 3
                          and public.plan_rank227('business_premium') = 4 and public.plan_rank227('business_max') = 5
                          and public.plan_rank227('free') = -1 and public.plan_rank227('') = -1 and public.plan_rank227(null) = -1, 'the plan ranks are wrong');
  perform pg_temp.e227_ok(public.plan_norm227('Business - Max') = 'business_max' and public.plan_norm227('BUSINESSPREMIUM') = 'business_premium' and public.plan_norm227(null) = '', 'the plan normaliser is wrong');

  -- 3. PARITY: for every OLD plan and every AI grant the new decision equals the old one (1568 combinations); no existing customer changes
  select count(*) into bad
  from (values (null), (''), ('basic'), ('pro'), ('business'), ('business_pro'), ('Business Pro'), ('business-pro'), ('BUSINESS'), ('Pro'), ('enterprise'), ('free'), ('business_maxx'), ('ai_pro')) f(p)
  cross join (values (null), (''), ('basic'), ('pro'), ('business'), ('business_pro'), ('Business Pro'), ('business-pro'), ('BUSINESS'), ('Pro'), ('enterprise'), ('free'), ('business_maxx'), ('ai_pro')) t(p)
  cross join (values (null), (''), ('ai'), ('ai_pro'), ('ai_business'), ('ai_executive'), ('AI_PRO'), ('other')) a(a)
  where pg_temp.e227_old(f.p, t.p, a.a) is distinct from public.resolve_plan_pure227(f.p, t.p, a.a);
  perform pg_temp.e227_ok(bad = 0, bad || ' of 1568 old plan and AI combinations changed their answer (no existing customer may change)');

  -- 4. PROPERTIES over every plan the product sells: a plan is a fixed point, an AI grant never lowers a plan, the family plan wins
  select count(*) into bad
  from (values (null), ('basic'), ('pro'), ('business'), ('business_pro'), ('business_premium'), ('business_max')) f(p)
  cross join (values (null), ('basic'), ('pro'), ('business'), ('business_pro'), ('business_premium'), ('business_max')) t(p)
  cross join (values (null), ('ai'), ('ai_pro'), ('ai_business'), ('ai_executive')) a(a)
  where public.resolve_plan_pure227(null, public.resolve_plan_pure227(f.p, t.p, a.a), null) is distinct from public.resolve_plan_pure227(f.p, t.p, a.a);
  perform pg_temp.e227_ok(bad = 0, 'a resolved plan must resolve to itself (fixed point)');
  select count(*) into bad
  from (values (null), ('basic'), ('pro'), ('business'), ('business_pro'), ('business_premium'), ('business_max')) f(p)
  cross join (values (null), ('basic'), ('pro'), ('business'), ('business_pro'), ('business_premium'), ('business_max')) t(p)
  cross join (values ('ai'), ('ai_pro'), ('ai_business'), ('ai_executive')) a(a)
  where public.plan_rank227(public.resolve_plan_pure227(f.p, t.p, a.a)) < public.plan_rank227(public.resolve_plan_pure227(f.p, t.p, null));
  perform pg_temp.e227_ok(bad = 0, 'an AI grant lowered a plan');
  perform pg_temp.e227_ok(public.resolve_plan_pure227('pro', 'business_max', null) = 'pro' and public.resolve_plan_pure227('business_max', 'basic', null) = 'business_max', 'the family plan must win over the trial plan');

  -- 5. the resolver itself
  perform pg_temp.e227_ok(exists (select 1 from pg_proc p where p.oid = 'public.resolve_plan(uuid,text)'::regprocedure and p.prosrc like '%resolve_plan_pure227%' and p.prosecdef), 'resolve_plan does not ask the pure function or is not security definer');
  perform pg_temp.e227_ok(exists (select 1 from pg_proc p where p.oid = 'public.resolve_plan(uuid,text)'::regprocedure and p.proconfig @> array['search_path=public, pg_temp']), 'resolve_plan has no pinned search_path');
  perform pg_temp.e227_ok(not has_function_privilege('anon', 'public.resolve_plan_pure227(text,text,text)', 'execute') and has_function_privilege('service_role', 'public.resolve_plan_pure227(text,text,text)', 'execute'), 'the helper rights are wrong');

  -- 6. the drift census runs (zero rows is checked by CHECK_E227 on the live data)
  perform pg_temp.e227_ok((select count(*) >= 0 from public.plan_resolver_drift227()), 'the drift census does not run');

  -- 7. the governance ledger: the resolver line carries both hashes and the double chain verifies
  perform pg_temp.e227_ok(exists (select 1 from public.org_system_ledger225 l where l.kind = 'plan.resolve' and (l.payload ->> 'sha256') ~ '^[0-9a-f]{64}$' and (l.payload ->> 'sha512') ~ '^[0-9a-f]{128}$'), 'the plan.resolve ledger line misses a hash');
  perform pg_temp.e227_ok(coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false), 'the governance ledger does not verify');

  -- 8. the storage rows and their walls
  if has_store then
    perform pg_temp.e227_ok((select count(*) = 2 from public.storage_plans where plan_id in ('business_premium', 'business_max')), 'the storage rows of Premium and Max are missing');
    perform pg_temp.e227_ok((select count(*) = 3 from pg_trigger t where t.tgrelid = 'public.storage_plans'::regclass and t.tgname in ('storage_plans_guard227', 'storage_plans_truncate227', 'storage_plans_ledger227') and t.tgenabled = 'A'), 'the three storage triggers are not ENABLE ALWAYS');
    -- a changed number is a ledger line; an unchanged upsert is none (a sub-block that is rolled back with a custom SQLSTATE: the selftest leaves nothing behind)
    select count(*) into ledger_lines from public.org_system_ledger225 where kind = 'plan.storage';
    begin
      update public.storage_plans set updated_at = now() where plan_id = 'business_max';
      l_same := (select count(*) from public.org_system_ledger225 where kind = 'plan.storage');
      update public.storage_plans set max_send_bytes = max_send_bytes + 1 where plan_id = 'business_max';
      l_changed := (select count(*) from public.org_system_ledger225 where kind = 'plan.storage');
      raise exception 'E227 selftest rollback marker' using errcode = 'P0E27';
    exception when sqlstate 'P0E27' then
      null;
    end;
    perform pg_temp.e227_ok(l_same = ledger_lines, 'an upsert that changes no number wrote a ledger line');
    perform pg_temp.e227_ok(l_changed = ledger_lines + 1, 'a changed number did not write a ledger line');
    perform pg_temp.e227_ok((select count(*) from public.org_system_ledger225 where kind = 'plan.storage') = ledger_lines, 'the selftest left a ledger line behind');
  end if;

  -- 9. REFUSALS: every wall must say no (the statement is refused; a statement that is not refused raises, which aborts and rolls back this block)
  if guard_armed then
    perform pg_temp.e227_ok(pg_temp.e227_refused($f$create or replace function public.resolve_plan(_user_id uuid, _email text) returns text language sql security definer set search_path = public, pg_temp as $b$ select 'basic'::text $b$$f$), 'no refusal: an old resolve_plan was accepted');
    perform pg_temp.e227_ok(pg_temp.e227_refused('drop function public.resolve_plan_pure227(text, text, text)'), 'no refusal: the pure function could be dropped');
    perform pg_temp.e227_ok(pg_temp.e227_refused('drop function public.plan_rank227(text)'), 'no refusal: the rank helper could be dropped');
    perform pg_temp.e227_ok(pg_temp.e227_refused('drop function public.resolve_plan(uuid, text)'), 'no refusal: resolve_plan could be dropped');
    if has_store then
      perform pg_temp.e227_ok(pg_temp.e227_refused('alter table public.storage_plans disable trigger storage_plans_ledger227'), 'no refusal: a storage trigger could be disabled');
      perform pg_temp.e227_ok(pg_temp.e227_refused('delete from public.storage_plans where plan_id = ''business_max'''), 'no refusal: a sold plan row could be deleted');
      perform pg_temp.e227_ok(pg_temp.e227_refused('truncate public.storage_plans'), 'no refusal: storage_plans could be truncated');
    end if;
    perform pg_temp.e227_ok(not pg_temp.e227_refused('create or replace function public.e227_unrelated() returns int language sql as $b$ select 1 $b$'), 'the guard refused an unrelated function');
    drop function if exists public.e227_unrelated();
  else
    raise notice 'E227 selftest: the DDL guard is not armed here (the database owner cannot create event triggers); the refusal tests are skipped';
  end if;

  n_rows := coalesce(nullif(current_setting('e227.facts', true), ''), '0')::int;
  if n_rows < 15 then
    raise exception 'E227 selftest: only % facts were asserted, at least 15 are needed', n_rows;
  end if;
  raise notice 'E227 selftest: % facts passed', n_rows;
end
$selftest$;
