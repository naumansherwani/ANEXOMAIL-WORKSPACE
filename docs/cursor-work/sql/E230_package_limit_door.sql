
-- E230 (phase BL-AWAM-ORG, SIDE: AWAM main line, his 12 Dec 2026 01:35 words in anger and capitals: IF I WANT TO RAISE THE LIMITS OF EXISTING PLANS, OR ADD TWO PLANS, I CANNOT; THE ANSWER IS WRITTEN IN THE REPO; MAKE IT SIMPLE; WRITE THE WORLD'S ADVANCED SQL; KEEP THE WRITTEN CODES INTACT).
-- =================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E229 (plan_chart229, plan_applied229, package_limit_report229 and the DDL guard of file_chart), E228 (plan data walls, census), E227 (plan_norm227, plan ranks),
--   E201 (package_fact and package_seat_cap and the migration flag anexo.package_cap_migration that lets them change only through a numbered SQL object), anexochat/sql/phase61_file_limits_quota.sql
--   (file_chart(), the guard trigger file_plan_limits_chart that compares every row of a charted plan with file_chart, and the three GENERATED columns of file_plan_limits), E100 (plan_catalog, plan_interop_audit).
-- E-SERIES-READ: E229 (the chart is read from ONE place; only a placeholder is changed; report and drift functions; the DDL guard), E228 (transition-table ledger, census, generic wall functions), E227 (pure decision plus parity proof, ledger line with SHA-256 AND SHA-512),
--   E225 (org_ledger_append225 and org_ledger_verify225: the double governance chain), E201 (package_fact, package_seat_cap, the numbered-migration flag), E100 (plan_catalog and the ladder idea), E223 (dry-run default, a refusal that is a refusal).
-- ADVANCE-RESEARCH: [BL-AWAM-ORG] docs/claude/AWAM-ORG-FEATURE-CHECKLIST-11DEC.md (ORG-100 to ORG-110). A limit is raised by ONE call that changes the chart AND every place that enforces it, in the order the guards need, writes one line on the governance
--   chain and refuses a change that breaks the ladder of the packages (a dearer package never gets less than a cheaper one). WEB SEARCH 12 Dec 2026 (result list only, nothing quoted): PostgreSQL security definer functions with a pinned search_path and
--   transaction-scoped settings (set_config is_local), advisory transaction locks for one writer, dry-run by default for operator functions.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E230.sql
-- E230 (12 Dec 2026): ONE DOOR TO RAISE OR LOWER A PACKAGE LIMIT, for every one of the six packages (Basic, Pro, Business, Business Pro, Business Premium, Business Max).
--
-- WHY (his words, and what I found reading the repo): the chart is data (package_fact, package_seat_cap), but the numbers are ENFORCED in five other places that follow a strict order: file_chart() (a function with typed numbers), the
--   phase61 guard trigger that refuses a file_plan_limits row which disagrees with file_chart, file_plan_limits, storage_plans and plan_catalog. Changing one by hand either does nothing or is refused. E228 and E229 first FAILED against that shape
--   (generated columns, the monthly limit that must stay NULL) before they ever ran on his server; they are repaired. This file makes the whole thing ONE CALL so nobody has to know the order.
-- WHAT IT ADDS (additive, idempotent; the old functions are untouched):
--   1) package_limit_check230(plan, key, value): the PURE decision (no writes): the plan exists, the key is one of storage_gb, attach_mb, chat_file_gb, pool_gb, seats, the value is a sane number, and the LADDER holds:
--      a package that costs more never gets a smaller number than a package that costs less (equal is fine), and the other way round. Returns the refusal code or ok.
--   2) package_file_chart_rows230(): the current rows of file_chart() for the eight plan names it knows, and package_file_chart_rebuild230(jsonb): the SAME function body with one or two typed numbers changed (every other row byte for byte as it was).
--   3) package_limit_set230(plan, key, value, reason, apply): DRY RUN by default (apply = false) lists every place it would change with the old and the new number. With apply = true: one advisory lock, the migration flag for the chart tables
--      (transaction local), the chart row, file_chart (only when the plan and key are charted there), file_plan_limits (file size and user cap TOGETHER, then the pool, never a generated column, never the monthly limit under the phase61 guard),
--      storage_plans (pooled plans only; a per-mailbox plan is reported, not guessed), plan_catalog (only a key that row already has), ONE line on the governance chain (SHA-256 and SHA-512), and a read-back that the report says match.
--      Setting the number a plan already has changes nothing and writes no line. Service role only.
--   4) package_rows_missing230(): the plan data rows a sold plan must have (file_plan_limits, chat_phase_entitlements, storage_plans, plan_catalog) and does not; CHECK_E230 demands it EMPTY (this closes the gap that E228 could copy nothing, silently,
--      when the Business Pro source row was missing).
--   5) SELFTEST: asserted facts, run twice: dry run writes nothing, a real raise reaches every place, the guard is satisfied in the right order, the other plans are untouched (hash), parity of file_chart, ladder and input refusals, rolled back.
-- HOW TO RAISE A LIMIT AFTER THIS FILE (docs/claude/AWAM-HOW-TO-ADD-OR-RAISE-A-PLAN-12DEC.md): select public.package_limit_set230('business_premium', 'storage_gb', 80000, 'his word 12 Dec 2026: Premium pool raised', false); look; then the same with true.
-- Needs E225, E227, E228, E229 and E201 (the file stops with a plain line when one is missing).
set search_path = public, extensions;

do $needs$
begin
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null or to_regprocedure('public.org_ledger_verify225()') is null then
    raise exception 'E230 needs E225 first (the governance ledger): run the SQL line again, it runs the files in number order';
  end if;
  if to_regprocedure('public.plan_norm227(text)') is null or to_regprocedure('public.plan_data_census228()') is null
     or to_regprocedure('public.plan_chart229(text)') is null or to_regprocedure('public.package_limit_report229()') is null then
    raise exception 'E230 needs E227, E228 and E229 first: run the SQL line again, it runs the files in number order';
  end if;
  if to_regclass('public.package_fact') is null or to_regclass('public.package_seat_cap') is null then
    raise exception 'E230 needs E201 first (package_fact, package_seat_cap): run the SQL line again, it runs the files in number order';
  end if;
end
$needs$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. the PURE decision: may this plan have this number? (no writes)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_limit_ladder230(_value numeric, _lower numeric, _upper numeric)
returns text
language sql
immutable
parallel safe
set search_path = pg_catalog, pg_temp
as $$
  select case when _value is null then 'value_missing'
              when _lower is not null and _value < _lower then 'below_cheaper_package'
              when _upper is not null and _value > _upper then 'above_dearer_package'
              else 'ok' end;
$$;
revoke all on function public.package_limit_ladder230(numeric, numeric, numeric) from public, anon, authenticated;
grant execute on function public.package_limit_ladder230(numeric, numeric, numeric) to service_role;

create or replace function public.package_limit_check230(_plan text, _key text, _value numeric)
returns text
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare p text := public.plan_norm227(_plan); price numeric; lower_v numeric; upper_v numeric; cur numeric;
begin
  if p is null or not exists (select 1 from public.package_fact f where f.plan = p) then return 'unknown_plan'; end if;
  if _key is null or _key <> all (array['storage_gb', 'attach_mb', 'chat_file_gb', 'pool_gb', 'seats']) then return 'unknown_key'; end if;
  if _value is null or _value <= 0 then return 'value_not_positive'; end if;
  if _key <> 'chat_file_gb' and _value <> trunc(_value) then return 'value_not_whole'; end if;
  if _key = 'chat_file_gb' and (_value >= 10000 or _value <> round(_value, 2)) then return 'value_out_of_range'; end if;
  if _key <> 'chat_file_gb' and _value > (case _key when 'seats' then 1000000 else 2000000000 end) then return 'value_out_of_range'; end if;
  if _key = 'chat_file_gb' and not exists (select 1 from public.package_fact f where f.plan = p and f.chat_file_gb is not null) then return 'no_chat_file_on_this_plan'; end if;
  select f.price_gbp_month into price from public.package_fact f where f.plan = p;
  -- the ladder: neighbours by price, the value of the same key (nulls are skipped)
  with v as (
    select f.plan, f.price_gbp_month as pr,
           case _key when 'storage_gb' then f.storage_gb::numeric when 'attach_mb' then f.attach_mb::numeric when 'chat_file_gb' then f.chat_file_gb
                     when 'pool_gb' then f.pool_gb::numeric when 'seats' then c.seat_cap::numeric end as x
    from public.package_fact f join public.package_seat_cap c on c.plan = f.plan
  )
  select (select max(x) from v where pr < price and plan <> p and x is not null),
         (select min(x) from v where pr > price and plan <> p and x is not null)
    into lower_v, upper_v;
  return public.package_limit_ladder230(_value, lower_v, upper_v);
end;
$$;
revoke all on function public.package_limit_check230(text, text, numeric) from public, anon, authenticated;
grant execute on function public.package_limit_check230(text, text, numeric) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. file_chart: read the rows, rebuild the SAME function with typed numbers changed (every other row exactly as it is)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_file_chart_rows230()
returns table (plan text, max_file_bytes bigint, max_users integer)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare p text;
begin
  if to_regprocedure('public.file_chart(text)') is null then return; end if;
  foreach p in array array['business', 'ai_pro', 'business_pro', 'ai_business', 'business_premium', 'business_max', 'enterprise', 'ai_executive'] loop
    return query execute 'select $1, c.max_file_bytes, c.max_users from public.file_chart($1) c' using p;
  end loop;
end;
$$;
revoke all on function public.package_file_chart_rows230() from public, anon, authenticated;
grant execute on function public.package_file_chart_rows230() to service_role;

create or replace function public.package_file_chart_rebuild230(_overrides jsonb)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare vals text;
begin
  if to_regprocedure('public.file_chart(text)') is null then raise exception 'E230: file_chart does not exist here (phase61 is not installed)' using errcode = 'undefined_function'; end if;
  select string_agg(format('(%L, %s::bigint, %s)', r.plan,
                           coalesce((_overrides -> r.plan ->> 'file')::bigint, r.max_file_bytes),
                           coalesce((_overrides -> r.plan ->> 'users')::integer, r.max_users)),
                    E',\n        ' order by r.plan)
    into vals from public.package_file_chart_rows230() r;
  if vals is null then raise exception 'E230: file_chart has no rows to rebuild' using errcode = 'data_exception'; end if;
  execute format($fn$
    create or replace function public.file_chart(p_plan text) returns table (max_file_bytes bigint, max_users integer)
    language sql immutable parallel safe set search_path = pg_catalog, public as $b$
      select v.f, v.u from (values
        %s
      ) as v(p, f, u) where v.p = lower(coalesce(p_plan, ''))
    $b$
  $fn$, vals);
end;
$$;
revoke all on function public.package_file_chart_rebuild230(jsonb) from public, anon, authenticated;
grant execute on function public.package_file_chart_rebuild230(jsonb) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. the door
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_limit_set230(_plan text, _key text, _value numeric, _reason text, _apply boolean default false)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  p text := public.plan_norm227(_plan); verdict text; ch record; cur numeric; ch_json jsonb := '[]'::jsonb; gib constant bigint := 1073741824;
  guarded boolean; has_users boolean; fc_old record; fc_new_file bigint; fc_new_users integer; ov jsonb := '{}'::jsonb; n int; seq bigint; sum512 text; sum256 text; rep jsonb; canon text;
begin
  if _reason is null or length(btrim(_reason)) < 10 or length(_reason) > 400 then
    raise exception 'E230: a reason of 10 to 400 characters is needed (whose word, and why)' using errcode = 'check_violation';
  end if;
  verdict := public.package_limit_check230(_plan, _key, _value);
  if verdict <> 'ok' then
    raise exception 'E230: refused (%): % % % is not allowed', verdict, coalesce(_plan, '?'), coalesce(_key, '?'), coalesce(_value::text, '?') using errcode = 'check_violation';
  end if;
  select * into ch from public.plan_chart229(p);
  cur := case _key when 'storage_gb' then ch.storage_gb::numeric when 'attach_mb' then ch.attach_mb::numeric when 'chat_file_gb' then ch.chat_file_gb
                   when 'pool_gb' then ch.pool_gb::numeric when 'seats' then ch.seats::numeric end;
  if cur = _value then
    return jsonb_build_object('ok', true, 'applied', false, 'unchanged', true, 'plan', p, 'key', _key, 'value', _value, 'note', 'the chart already has this number; nothing was written');
  end if;
  guarded := exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.file_plan_limits') and g.tgname = 'file_plan_limits_chart' and not g.tgisinternal);
  has_users := to_regclass('public.file_plan_limits') is not null
               and exists (select 1 from pg_attribute a where a.attrelid = 'public.file_plan_limits'::regclass and a.attname = 'max_users' and not a.attisdropped);

  -- what will change (the plan of the change; the same list is the dry run answer)
  ch_json := ch_json || jsonb_build_object('place', case _key when 'seats' then 'package_seat_cap' else 'package_fact' end, 'from', cur, 'to', _value);
  if to_regprocedure('public.file_chart(text)') is not null and _key in ('chat_file_gb', 'seats') then
    select * into fc_old from public.package_file_chart_rows230() r where r.plan = p;
    if found then
      fc_new_file := case when _key = 'chat_file_gb' then round(_value * gib)::bigint else fc_old.max_file_bytes end;
      fc_new_users := case when _key = 'seats' then _value::integer else fc_old.max_users end;
      ov := jsonb_build_object(p, jsonb_build_object('file', fc_new_file, 'users', fc_new_users));
      ch_json := ch_json || jsonb_build_object('place', 'file_chart', 'from', jsonb_build_object('file', fc_old.max_file_bytes, 'users', fc_old.max_users), 'to', jsonb_build_object('file', fc_new_file, 'users', fc_new_users));
    end if;
  end if;
  if to_regclass('public.file_plan_limits') is not null and exists (select 1 from public.file_plan_limits f where f.plan = p) then
    if _key = 'storage_gb' then ch_json := ch_json || jsonb_build_object('place', 'file_plan_limits.pool_bytes', 'to', _value::bigint * gib); end if;
    if _key = 'chat_file_gb' then ch_json := ch_json || jsonb_build_object('place', 'file_plan_limits.max_file_bytes', 'to', round(_value * gib)::bigint); end if;
    if _key = 'seats' and has_users then ch_json := ch_json || jsonb_build_object('place', 'file_plan_limits.max_users', 'to', _value::integer); end if;
    if _key = 'pool_gb' then
      ch_json := ch_json || jsonb_build_object('place', 'file_plan_limits.monthly_transfer_bytes', 'note', case when guarded then 'not stored: under the phase61 guard the pool is metered per user; the chart number is the company number' else 'set' end);
    end if;
  end if;
  if to_regclass('public.storage_plans') is not null and _key = 'storage_gb' then
    ch_json := ch_json || jsonb_build_object('place', 'storage_plans.pooled_bytes', 'note',
      case when exists (select 1 from public.storage_plans s where s.plan_id = p and s.pooled_bytes is not null) then 'pooled plan: set' else 'per-mailbox plan: not changed here (per_mailbox_bytes x mailbox_limit is its own model); report shows the difference' end);
  end if;
  if to_regclass('public.plan_catalog') is not null and exists (select 1 from public.plan_catalog c where c.plan = p and c.limits ? case _key when 'seats' then 'users' else _key end) then
    if _key = 'chat_file_gb' and _value <> trunc(_value) then
      ch_json := ch_json || jsonb_build_object('place', 'plan_catalog.limits.chat_file_gb', 'note', 'not changed: the interop registry holds whole GB (E100 ladder); a fractional ANEXOChat file number lives in file_chart and file_plan_limits');
    elsif _key <> 'pool_gb' then
      ch_json := ch_json || jsonb_build_object('place', 'plan_catalog.limits.' || case _key when 'seats' then 'users' else _key end, 'to', _value);
    end if;
  end if;

  if not coalesce(_apply, false) then
    return jsonb_build_object('ok', true, 'applied', false, 'dry_run', true, 'plan', p, 'key', _key, 'from', cur, 'to', _value, 'changes', ch_json);
  end if;

  perform pg_advisory_xact_lock(hashtextextended('package_limit_set230', 0));
  perform set_config('anexo.package_cap_migration', 'E201', true);         -- transaction local: the chart tables accept a change only inside a numbered SQL object, this is one

  -- 1) the chart row
  if _key = 'seats' then
    update public.package_seat_cap c set seat_cap = _value::integer where c.plan = p;
  else
    execute format('update public.package_fact f set %I = $1 where f.plan = $2', _key) using case when _key = 'chat_file_gb' then _value else trunc(_value) end, p;
  end if;
  -- 2) file_chart first (the phase61 guard compares the row with it), then the row of file_plan_limits: file size and user cap TOGETHER
  if ov <> '{}'::jsonb then
    perform public.package_file_chart_rebuild230(ov);
    if to_regclass('public.file_plan_limits') is not null then
      if has_users then
        update public.file_plan_limits t set max_file_bytes = fc_new_file, max_users = fc_new_users where t.plan = p and (t.max_file_bytes is distinct from fc_new_file or t.max_users is distinct from fc_new_users);
      else
        update public.file_plan_limits t set max_file_bytes = fc_new_file where t.plan = p and t.max_file_bytes is distinct from fc_new_file;
      end if;
    end if;
  elsif to_regclass('public.file_plan_limits') is not null then
    if _key = 'chat_file_gb' then
      update public.file_plan_limits t set max_file_bytes = round(_value * gib)::bigint where t.plan = p and t.max_file_bytes is distinct from round(_value * gib)::bigint;
    elsif _key = 'seats' and has_users then
      update public.file_plan_limits t set max_users = _value::integer where t.plan = p and t.max_users is distinct from _value::integer;
    end if;
  end if;
  -- 3) the pools and the registry
  if _key = 'storage_gb' then
    if to_regclass('public.file_plan_limits') is not null then
      update public.file_plan_limits t set pool_bytes = _value::bigint * gib where t.plan = p and t.pool_bytes is distinct from _value::bigint * gib;
    end if;
    if to_regclass('public.storage_plans') is not null then
      update public.storage_plans s set pooled_bytes = _value::bigint * gib where s.plan_id = p and s.pooled_bytes is not null and s.pooled_bytes is distinct from _value::bigint * gib;
    end if;
  end if;
  if _key = 'pool_gb' and not guarded and to_regclass('public.file_plan_limits') is not null then
    update public.file_plan_limits t set monthly_transfer_bytes = _value::bigint * gib, transfer_unlimited = false where t.plan = p and exists (select 1 from public.file_plan_limits b where b.plan = t.plan);
  end if;
  if to_regclass('public.plan_catalog') is not null then
    update public.plan_catalog c set limits = c.limits || jsonb_build_object(case _key when 'seats' then 'users' else _key end,
                                                                         case when _key = 'chat_file_gb' then trunc(_value)::integer when _key = 'pool_gb' then null else _value::integer end)
     where c.plan = p and c.limits ? case _key when 'seats' then 'users' else _key end and _key <> 'pool_gb'
       and not (_key = 'chat_file_gb' and _value <> trunc(_value));
  end if;

  -- 4) one line on the governance chain: who asked (the reason), what was, what is, a hash of the canonical text on BOTH hashes
  canon := p || '|' || _key || '|' || cur::text || '|' || _value::text || '|' || btrim(_reason);
  sum256 := encode(sha256(convert_to(canon, 'UTF8')), 'hex');
  sum512 := encode(sha512(convert_to(canon, 'UTF8')), 'hex');
  seq := public.org_ledger_append225('package.limit', p, jsonb_build_object('key', _key, 'from', cur, 'to', _value, 'reason', btrim(_reason), 'changes', ch_json, 'sha256', sum256, 'sha512', sum512));

  -- 5) read back: the report must now say match for this plan and key in every place that holds it (a place that cannot hold it is not compared)
  select jsonb_agg(to_jsonb(r)) into rep from public.package_limit_report229() r
   where r.plan = p and r.status <> 'match'
     and r.limit_key = case _key when 'seats' then 'users' else _key end
     and not (r.enforced_in = 'storage_plans' and not exists (select 1 from public.storage_plans s where s.plan_id = p and s.pooled_bytes is not null))
     and not (r.enforced_in = 'file_plan_limits' and r.limit_key = 'pool_gb' and guarded)
     and not (r.enforced_in = 'plan_catalog' and r.limit_key = 'chat_file_gb' and _value <> trunc(_value));
  perform set_config('anexo.package_cap_migration', '', true);
  return jsonb_build_object('ok', rep is null, 'applied', true, 'plan', p, 'key', _key, 'from', cur, 'to', _value, 'changes', ch_json, 'ledger_seq', seq, 'still_differs', coalesce(rep, '[]'::jsonb));
end;
$$;
revoke all on function public.package_limit_set230(text, text, numeric, text, boolean) from public, anon, authenticated;
grant execute on function public.package_limit_set230(text, text, numeric, text, boolean) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. the rows a sold plan must have (closes the gap of a copy that copies nothing)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_rows_missing230()
returns table (plan text, missing_in text)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare p text;
begin
  foreach p in array array['business_premium', 'business_max'] loop
    if to_regclass('public.file_plan_limits') is not null and not exists (select 1 from public.file_plan_limits f where f.plan = p) then plan := p; missing_in := 'file_plan_limits'; return next; end if;
    if to_regclass('public.chat_phase_entitlements') is not null and not exists (select 1 from public.chat_phase_entitlements f where f.plan = p) then plan := p; missing_in := 'chat_phase_entitlements'; return next; end if;
    if to_regclass('public.storage_plans') is not null and not exists (select 1 from public.storage_plans f where f.plan_id = p) then plan := p; missing_in := 'storage_plans'; return next; end if;
    if to_regclass('public.plan_catalog') is not null and not exists (select 1 from public.plan_catalog f where f.plan = p) then plan := p; missing_in := 'plan_catalog'; return next; end if;
  end loop;
  return;
end;
$$;
revoke all on function public.package_rows_missing230() from public, anon, authenticated;
grant execute on function public.package_rows_missing230() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. SELFTEST: asserted facts, parity of file_chart, other plans untouched, refusals, everything rolled back (SQLSTATE P0E30)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a temp SEQUENCE counts the facts: a sequence is not rolled back with the sub-block, a setting or a row would be
drop sequence if exists pg_temp.e230_facts;
create temp sequence e230_facts;
create or replace function pg_temp.e230_ok(_ok boolean, _what text) returns void language plpgsql as $$
begin
  if _ok is not true then
    raise exception 'E230 selftest: %', _what;
  end if;
  perform nextval('pg_temp.e230_facts');
end
$$;

create or replace function pg_temp.e230_refused(_sql text) returns boolean language plpgsql as $$
begin
  execute _sql;
  return false;
exception when check_violation or insufficient_privilege or undefined_function then
  return true;
end
$$;

do $selftest$
declare
  r jsonb; h0 text; h1 text; fc0 text; fc1 text; lines0 bigint; lines1 bigint; n int; has_fpl boolean := to_regclass('public.file_plan_limits') is not null;
  has_fc boolean := to_regprocedure('public.file_chart(text)') is not null; has_sp boolean := to_regclass('public.storage_plans') is not null; ch record;
begin
  -- the pure decision: the ladder over the REAL chart (a property of the data, not of my numbers)
  perform pg_temp.e230_ok(public.package_limit_ladder230(5, 3, 9) = 'ok' and public.package_limit_ladder230(3, 3, 9) = 'ok' and public.package_limit_ladder230(9, 3, 9) = 'ok', 'the ladder refuses a number between its neighbours or on their edge');
  perform pg_temp.e230_ok(public.package_limit_ladder230(2, 3, 9) = 'below_cheaper_package' and public.package_limit_ladder230(10, 3, 9) = 'above_dearer_package' and public.package_limit_ladder230(1, null, null) = 'ok', 'the ladder does not refuse outside its neighbours');
  perform pg_temp.e230_ok(public.package_limit_check230('business_premium', 'storage_gb', 80000) = 'ok', 'Premium 80,000 GB should be allowed (between Business Pro 10,000 and Max 250,000)');
  perform pg_temp.e230_ok(public.package_limit_check230('business_premium', 'storage_gb', 9000) = 'below_cheaper_package', 'Premium below Business Pro was not refused');
  perform pg_temp.e230_ok(public.package_limit_check230('business_pro', 'storage_gb', 90000) = 'above_dearer_package', 'Business Pro above Premium was not refused');
  perform pg_temp.e230_ok(public.package_limit_check230('free', 'storage_gb', 5) = 'unknown_plan' and public.package_limit_check230('business', 'colour', 5) = 'unknown_key', 'an unknown plan or key was not refused');
  perform pg_temp.e230_ok(public.package_limit_check230('business', 'storage_gb', 0) = 'value_not_positive' and public.package_limit_check230('business', 'storage_gb', 1500.5) = 'value_not_whole', 'a zero or fractional number was not refused');
  perform pg_temp.e230_ok(public.package_limit_check230('basic', 'chat_file_gb', 1) = 'no_chat_file_on_this_plan', 'an ANEXOChat file number on Basic was not refused');
  perform pg_temp.e230_ok(public.package_limit_check230('Business Max', 'seats', 125000) = 'ok', 'a spelled plan name (Business Max) was not understood');

  -- DRY RUN writes nothing
  select md5(coalesce(string_agg(to_jsonb(f)::text, ',' order by f.plan), '')) into h0 from public.package_fact f;
  select count(*) into lines0 from public.org_system_ledger225;
  r := public.package_limit_set230('business_premium', 'storage_gb', 80000, 'selftest: dry run of a Premium storage raise', false);
  select md5(coalesce(string_agg(to_jsonb(f)::text, ',' order by f.plan), '')) into h1 from public.package_fact f;
  perform pg_temp.e230_ok((r ->> 'dry_run')::boolean and (r ->> 'applied')::boolean is false and h0 = h1 and (select count(*) from public.org_system_ledger225) = lines0 and jsonb_array_length(r -> 'changes') >= 2, 'the dry run wrote something or listed no change');
  perform pg_temp.e230_ok((public.package_limit_set230('business_premium', 'storage_gb', 70000, 'selftest: the same number again', true) ->> 'unchanged')::boolean and (select count(*) from public.org_system_ledger225) = lines0, 'the same number again was not a no-op without a ledger line');

  -- a real raise, in a sub-block that is rolled back, with the other plans proven untouched
  begin
    if has_fpl then select md5(coalesce(string_agg(to_jsonb(f)::text, ',' order by f.plan), '')) into h0 from public.file_plan_limits f where f.plan not in ('business_premium', 'business_max'); end if;
    if has_fc then select md5(coalesce(string_agg(r.plan || r.max_file_bytes || '/' || r.max_users, ',' order by r.plan), '')) into fc0 from public.package_file_chart_rows230() r where r.plan not in ('business_premium', 'business_max'); end if;
    r := public.package_limit_set230('business_premium', 'storage_gb', 80000, 'selftest: Premium storage raised to 80,000 GB', true);
    perform pg_temp.e230_ok((r ->> 'ok')::boolean and (r ->> 'applied')::boolean and (select storage_gb from public.plan_chart229('business_premium')) = 80000, 'the storage raise did not reach the chart');
    perform pg_temp.e230_ok(public.plan_applied229('plan_catalog', 'business_premium', 'storage_gb') = 80000, 'the storage raise did not reach plan_catalog');
    if has_fpl then perform pg_temp.e230_ok(public.plan_applied229('file_plan_limits', 'business_premium', 'storage_gb') = 80000, 'the storage raise did not reach file_plan_limits'); end if;
    if has_sp then perform pg_temp.e230_ok(public.plan_applied229('storage_plans', 'business_premium', 'storage_gb') = 80000, 'the storage raise did not reach storage_plans'); end if;
    perform pg_temp.e230_ok((select count(*) from public.org_system_ledger225 l where l.kind = 'package.limit') = 1 and (select count(*) from public.org_system_ledger225) > lines0 and coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false), 'the raise is not exactly one package.limit line (the table walls add their own plan.data lines) on a chain that verifies');
    perform pg_temp.e230_ok(exists (select 1 from public.org_system_ledger225 l where l.kind = 'package.limit' and l.payload ->> 'sha512' is not null and l.payload ->> 'sha256' is not null and l.subject = 'business_premium'), 'the ledger line has no SHA-256 and SHA-512');

    -- seats and the ANEXOChat file together through file_chart and the phase61 guard (this is the order that used to fail)
    r := public.package_limit_set230('business_max', 'seats', 130000, 'selftest: Max strict cap raised to 130,000', true);
    perform pg_temp.e230_ok((r ->> 'ok')::boolean and (select seats from public.plan_chart229('business_max')) = 130000, 'the seat raise did not reach the chart');
    if has_fc then perform pg_temp.e230_ok((select max_users from public.file_chart('business_max')) = 130000, 'the seat raise did not reach file_chart'); end if;
    if has_fpl and exists (select 1 from pg_attribute a where a.attrelid = 'public.file_plan_limits'::regclass and a.attname = 'max_users' and not a.attisdropped) then
      perform pg_temp.e230_ok((select max_users from public.file_plan_limits where plan = 'business_max') = 130000, 'the seat raise did not reach file_plan_limits (the guard order)');
    end if;
    r := public.package_limit_set230('business_premium', 'chat_file_gb', 5, 'selftest: Premium ANEXOChat file raised to 5 GB', true);
    perform pg_temp.e230_ok((r ->> 'ok')::boolean and (select chat_file_gb from public.plan_chart229('business_premium')) = 5, 'the ANEXOChat file raise did not reach the chart');
    if has_fc then perform pg_temp.e230_ok((select max_file_bytes from public.file_chart('business_premium')) = 5368709120, 'the ANEXOChat file raise did not reach file_chart'); end if;
    if has_fpl then perform pg_temp.e230_ok((select max_file_bytes from public.file_plan_limits where plan = 'business_premium') = 5368709120, 'the ANEXOChat file raise did not reach file_plan_limits'); end if;

    -- every plan that was not named is exactly as it was (PROPERTY: a hash before the raises and after them)
    if has_fpl then
      select md5(coalesce(string_agg(to_jsonb(f)::text, ',' order by f.plan), '')) into h1 from public.file_plan_limits f where f.plan not in ('business_premium', 'business_max');
      perform pg_temp.e230_ok(h0 = h1, 'file_plan_limits: a plan that was not named changed');
    end if;
    if has_fc then
      select md5(coalesce(string_agg(r2.plan || r2.max_file_bytes || '/' || r2.max_users, ',' order by r2.plan), '')) into fc1 from public.package_file_chart_rows230() r2 where r2.plan not in ('business_premium', 'business_max');
      perform pg_temp.e230_ok(fc0 = fc1, 'file_chart: a plan that was not named changed');
    end if;

    -- REFUSALS: the ladder, the reason, a missing plan, a caller without the right
    perform pg_temp.e230_ok(pg_temp.e230_refused($q$select public.package_limit_set230('business_pro', 'storage_gb', 90000, 'selftest: this must be refused by the ladder', true)$q$), 'REFUSAL missing: Business Pro above Premium was applied');
    perform pg_temp.e230_ok(pg_temp.e230_refused($q$select public.package_limit_set230('business_premium', 'storage_gb', 90000, 'short', true)$q$), 'REFUSAL missing: a reason of five letters was accepted');
    perform pg_temp.e230_ok(pg_temp.e230_refused($q$select public.package_limit_set230('platinum', 'storage_gb', 90000, 'selftest: a plan that does not exist', true)$q$), 'REFUSAL missing: an unknown plan was accepted');
    perform pg_temp.e230_ok(pg_temp.e230_refused($q$update public.package_fact set storage_gb = 1 where plan = 'business'$q$), 'REFUSAL missing: the chart changed outside a numbered SQL object');
    perform pg_temp.e230_ok(not has_function_privilege('anon', 'public.package_limit_set230(text,text,numeric,text,boolean)', 'execute') and not has_function_privilege('authenticated', 'public.package_limit_set230(text,text,numeric,text,boolean)', 'execute'), 'the door can be called by a client role');
    raise exception 'E230 selftest block done' using errcode = 'P0E30';
  exception when sqlstate 'P0E30' then
    null;     -- everything above is rolled back: no chart number, no ledger line stays
  end;
  perform pg_temp.e230_ok((select storage_gb from public.plan_chart229('business_premium')) = 70000 and (select count(*) from public.org_system_ledger225) = lines0, 'the rolled-back selftest left a trace');

  select last_value into n from pg_temp.e230_facts;
  if n < 20 then
    raise exception 'E230 selftest: only % facts were asserted, at least 20 are needed', n;
  end if;
  raise notice 'E230 selftest: % facts passed', n;
end
$selftest$;
