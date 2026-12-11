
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
-- Needs E201, E225, E226, E227, E228 and E229 (the file stops with a plain line when one is missing).
-- EDITED AGAIN 12 Dec 2026 03:3x PKT (his 03:14 word: the four code places need the world's solution, the database way; keep the codes intact): section 14 makes the SUPPORT RULE data:
--   package_support_hours230 (walled, forced RLS, ENABLE ALWAYS, ledger SHA-256 AND SHA-512), the one door package_support_set230 (dry run, ladder, it only WIDENS the reply queue's closed list of hours),
--   enqueue_founder_reply reads the table and names no plan (parity: the six packages answer exactly the old hours), the add door copies the hours, package_entitlements230 = the entitlement
--   summary of one package (every number, feature and support hour in one answer) that the Rust and TypeScript code is meant to ask, area by area in P7. Selftest 39 more facts, CHECK rows 18 to 22.
-- EDITED 12 Dec 2026 02:4x PKT (his words in anger and capitals: FIND THE ROOT SOLUTION, LOOK AT THE TOP SITES; and 02:43: DO NOT WRITE SQL ON SQL, EDIT THE SQL THAT EXISTS AND MAKE IT THE WORLD'S MOST ADVANCED): this file is now the ONE PACKAGE DOOR: it RAISES or LOWERS
--   a limit (package_limit_set230, above) AND it ADDS a package (package_plan_add230, below). No new E-file was written for it.
--   ROOT CAUSE FOUND IN THE REPO: a plan lives in FIFTEEN places; seven are DATA (workspace_plans, package_fact, package_seat_cap, file_plan_limits, chat_phase_entitlements, storage_plans, plan_catalog with its interop matrix, chat_plans226), six are CLOSED LISTS
--   inside CHECK constraints (E219, E220), two are FUNCTIONS WITH A FIXED LIST of plan names (file_chart, plan_rank227) and three are FIXED LISTS in guards (storage_plans_guard227, plan_data_guard228, package_file_chart_rows230). Adding Business Premium and
--   Business Max needed seven files for that reason. WEB (12 Dec 2026, Stripe, Stigg, Lago, Chargebee; RULE-52-COMBO-LAW THIRTIETH ENTRY): a plan is a bundle of entitlement rows; the application asks for a feature and a limit, never for a plan name; packaging
--   is data, not code; a custom deal is an override on one account; every change is audited. APPLIED HERE: (6) the rank list is GENERATED from the chart prices; (7) package_plan_check230, the decision for a new plan (name, clone, free rank or a shift, price
--   order against rank order, the E230 ladder on every number); (8) package_closed_lists230 widens every closed list that names the clone, and package_code_sites230 names the functions that still name only the clone (code the database cannot rewrite);
--   (9) a census demanded EMPTY: package_plan_rows_missing230, package_closed_lists_missing230, package_plan_drift230; (10) package_plan_add230: DRY RUN by default; with apply: one lock, the closed lists, the plan row (active false, not for sale), the chart,
--   file_chart then file_plan_limits, chat entitlements, storage, catalog (shift when asked), the whole interop matrix, the chat list, the rank list, one ledger line (SHA-256 and SHA-512), four read-backs that RAISE so the whole call rolls back;
--   (11) a DDL guard: a fixed list of plan names can not come back in the three guards; the three fixed lists are EDITED where they live (E227 storage_plans_guard227, E228 plan_data_guard228, section 2 here), so a re-run of E227, E228 or this file keeps them
--   read from package_fact. HONEST LIMITS: the Rust and TypeScript plan lists and the public plans page are CODE (the support hours became DATA in section 14, the billing card in section 13); the door returns them by name in still_names_clone. A clone must have a pooled
--   storage row (Business Pro, Business Premium, Business Max). A rank between two neighbours needs the shift (the catalog allows ranks 0 to 10).
-- HOW TO ADD A PACKAGE AFTER THIS EDIT: select public.package_plan_add230('business_plus', 'business_premium', 'Business Plus', 5, 7000, 30000, 80, 2.5, 100000, 2000, 'his word <date>: Business Plus between Business Pro and Premium', false, true); look; then
--   the same call with apply = true.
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
  if to_regprocedure('public.chat_plan_set226(text,boolean,text)') is null or to_regclass('public.chat_plans226') is null then
    raise exception 'E230 needs E226 first (the chat plan list): run the SQL line again, it runs the files in number order';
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
  -- the plan names are READ: the eight names file_chart knew, and every plan of package_fact (a fixed list would drop the row of a plan added by the door on the next rebuild)
  foreach p in array coalesce((select array_agg(q.x order by q.x)
                                 from (select unnest(array['business', 'ai_pro', 'business_pro', 'ai_business', 'business_premium', 'business_max', 'enterprise', 'ai_executive']) as x
                                       union select f.plan from public.package_fact f) q), array[]::text[]) loop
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
-- 4b. SELFTEST of the limit door: asserted facts, parity of file_chart, other plans untouched, refusals, everything rolled back (SQLSTATE P0E30)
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

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. the pure name rule of a new plan
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_plan_name_ok230(_plan text)
returns text
language sql
immutable
parallel safe
set search_path = pg_catalog, pg_temp
as $$
  select case when _plan is null or length(_plan) < 3 or length(_plan) > 40 then 'name_length'
              when _plan !~ '^[a-z][a-z0-9]*(_[a-z0-9]+)*$' then 'name_shape'
              when _plan in ('trial', 'personal', 'enterprise', 'founder', 'family', 'free', 'test', 'none', 'null', 'default') or _plan like 'ai\_%' then 'name_reserved'
              else 'ok' end;
$$;
revoke all on function public.package_plan_name_ok230(text) from public, anon, authenticated;
grant execute on function public.package_plan_name_ok230(text) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. the rank list read from the chart (the three fixed lists themselves are edited in their own files: E227, E228 and section 2 of this file)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the rank list of plan_rank227 is GENERATED from the chart prices (cheaper = lower); the six sold plans keep the numbers 0 to 5 they had
create or replace function public.package_rank_rebuild230()
returns text
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare vals text;
begin
  select string_agg(format('when %L then %s', q.plan, q.rn - 1), E'\n           ' order by q.rn) into vals
    from (select f.plan, row_number() over (order by f.price_gbp_month, f.plan) as rn from public.package_fact f) q;
  if vals is null or position('''business_max''' in vals) = 0 or position('''business_premium''' in vals) = 0 then
    raise exception 'E230: the rank list would lose business_premium or business_max' using errcode = 'data_exception';
  end if;
  execute format($fn$
    create or replace function public.plan_rank227(_plan text)
    returns integer language sql immutable parallel safe set search_path = public, pg_temp as $b$
      select case coalesce(_plan, '')
               %s
               else -1
             end
    $b$
  $fn$, vals);
  return vals;
end;
$$;
revoke all on function public.package_rank_rebuild230() from public, anon, authenticated;
grant execute on function public.package_rank_rebuild230() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. the decision for a NEW plan (no writes)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_plan_ladder230(_price numeric, _key text, _value numeric)
returns text
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare lower_v numeric; upper_v numeric;
begin
  with v as (
    select f.price_gbp_month as pr,
           case _key when 'storage_gb' then f.storage_gb::numeric when 'attach_mb' then f.attach_mb::numeric when 'chat_file_gb' then f.chat_file_gb
                     when 'pool_gb' then f.pool_gb::numeric when 'seats' then c.seat_cap::numeric end as x
    from public.package_fact f join public.package_seat_cap c on c.plan = f.plan
  )
  select (select max(x) from v where pr < _price and x is not null), (select min(x) from v where pr > _price and x is not null) into lower_v, upper_v;
  return public.package_limit_ladder230(_value, lower_v, upper_v);
end;
$$;
revoke all on function public.package_plan_ladder230(numeric, text, numeric) from public, anon, authenticated;
grant execute on function public.package_plan_ladder230(numeric, text, numeric) to service_role;

create or replace function public.package_plan_check230(_plan text, _clone text, _rank integer, _price numeric, _storage numeric, _attach numeric, _chat numeric, _pool numeric, _seats numeric, _shift boolean default false)
returns text
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare p text := public.plan_norm227(_plan); c text := public.plan_norm227(_clone); v text; cf public.package_fact; k text; x numeric;
begin
  v := public.package_plan_name_ok230(p);
  if v <> 'ok' then return v; end if;
  if exists (select 1 from public.package_fact f where f.plan = p) or exists (select 1 from public.workspace_plans w where w.id = p)
     or exists (select 1 from public.plan_catalog g where g.plan = p) or exists (select 1 from public.package_seat_cap s where s.plan = p) then
    return 'plan_exists';
  end if;
  select * into cf from public.package_fact f where f.plan = c;
  if not found then return 'unknown_clone'; end if;
  if not exists (select 1 from public.plan_catalog g where g.plan = c) then return 'clone_not_in_catalog'; end if;
  if to_regclass('public.file_plan_limits') is not null and not exists (select 1 from public.file_plan_limits f where f.plan = c) then return 'clone_row_missing:file_plan_limits'; end if;
  if to_regclass('public.storage_plans') is not null and not exists (select 1 from public.storage_plans s where s.plan_id = c and s.pooled_bytes is not null) then return 'clone_not_pooled'; end if;
  if _rank is null or _rank < 0 or _rank > 10 then return 'rank_out_of_range'; end if;
  if not coalesce(_shift, false) and exists (select 1 from public.plan_catalog g where g.rank = _rank) then return 'rank_taken'; end if;
  if coalesce(_shift, false) and exists (select 1 from public.plan_catalog g where g.rank >= _rank) and (select max(g.rank) from public.plan_catalog g) + 1 > 10 then return 'rank_overflow'; end if;
  if _price is null or _price <= 0 or _price <> round(_price, 2) or _price > 100000000 then return 'price_bad'; end if;
  if exists (select 1 from public.package_fact f where f.price_gbp_month = _price) then return 'price_taken'; end if;
  -- the rank order must be the price order (a cheaper plan has a lower rank, a dearer one a higher rank), counted AFTER the shift
  if exists (select 1 from public.package_fact q join public.plan_catalog g on g.plan = q.plan
              where (q.price_gbp_month < _price and g.rank + case when coalesce(_shift, false) and g.rank >= _rank then 1 else 0 end >= _rank)
                 or (q.price_gbp_month > _price and g.rank + case when coalesce(_shift, false) and g.rank >= _rank then 1 else 0 end <= _rank)) then
    return 'rank_against_price';
  end if;
  foreach k in array array['storage_gb', 'attach_mb', 'pool_gb', 'seats'] loop
    x := case k when 'storage_gb' then _storage when 'attach_mb' then _attach when 'pool_gb' then _pool else _seats end;
    if x is null or x <= 0 then return 'value_not_positive:' || k; end if;
    if x <> trunc(x) then return 'value_not_whole:' || k; end if;
    if x > (case k when 'seats' then 1000000 else 2000000000 end) then return 'value_out_of_range:' || k; end if;
  end loop;
  if cf.chat_file_gb is not null then
    if _chat is null then return 'chat_file_required'; end if;
    if _chat <= 0 or _chat >= 10000 or _chat <> round(_chat, 2) then return 'value_out_of_range:chat_file_gb'; end if;
  elsif _chat is not null then
    return 'chat_file_not_on_this_clone';
  end if;
  foreach k in array array['storage_gb', 'attach_mb', 'chat_file_gb', 'pool_gb', 'seats'] loop
    x := case k when 'storage_gb' then _storage when 'attach_mb' then _attach when 'chat_file_gb' then _chat when 'pool_gb' then _pool else _seats end;
    if x is not null then
      v := public.package_plan_ladder230(_price, k, x);
      if v <> 'ok' then return v || ':' || k; end if;
    end if;
  end loop;
  return 'ok';
end;
$$;
revoke all on function public.package_plan_check230(text, text, integer, numeric, numeric, numeric, numeric, numeric, numeric, boolean) from public, anon, authenticated;
grant execute on function public.package_plan_check230(text, text, integer, numeric, numeric, numeric, numeric, numeric, numeric, boolean) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. the closed lists (only WIDENED) and the code that still names the clone
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_closed_lists230(_clone text, _new text)
returns table (tbl text, conname text, newdef text)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare r record; a text; na text; d text; qc text := quote_literal(_clone) || '::text'; qn text := quote_literal(_new) || '::text';
begin
  for r in select c.conrelid::regclass::text as t, c.conname::text as n, pg_get_constraintdef(c.oid) as def
             from pg_constraint c join pg_class k on k.oid = c.conrelid
            where c.contype = 'c' and c.connamespace = 'public'::regnamespace and k.relkind in ('r', 'p')
              and position(qc in pg_get_constraintdef(c.oid)) > 0 and position('ARRAY[' in pg_get_constraintdef(c.oid)) > 0
            order by 1, 2 loop
    d := r.def;
    for a in select distinct (rm.mm)[1] from regexp_matches(r.def, '(ARRAY\[[^\]]*\])', 'g') as rm(mm) loop
      if position(qc in a) > 0 and position(qn in a) = 0 then
        na := replace(a, qc, qc || ', ' || qn);
        d := replace(d, a, na);
      end if;
    end loop;
    if d <> r.def then
      tbl := r.t; conname := r.n; newdef := d;
      return next;
    end if;
  end loop;
end;
$$;
revoke all on function public.package_closed_lists230(text, text) from public, anon, authenticated;
grant execute on function public.package_closed_lists230(text, text) to service_role;

create or replace function public.package_code_sites230(_clone text, _new text)
returns table (fn text)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select p.oid::regprocedure::text
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.prokind = 'f'
     and position(quote_literal(public.plan_norm227(_clone)) in p.prosrc) > 0
     and position(quote_literal(public.plan_norm227(_new)) in p.prosrc) = 0
     and p.proname !~ '^package_.*230$' and p.proname not in ('file_chart', 'plan_rank227', 'package_file_chart_rows230', 'storage_plans_guard227', 'plan_data_guard228')
   order by 1;
$$;
revoke all on function public.package_code_sites230(text, text) from public, anon, authenticated;
grant execute on function public.package_code_sites230(text, text) to service_role;

-- file_chart: the SAME function with one more row (every row that is there stays byte for byte)
create or replace function public.package_file_chart_add230(_plan text, _file_bytes bigint, _users integer)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare vals text;
begin
  if to_regprocedure('public.file_chart(text)') is null then raise exception 'E230: file_chart does not exist here (phase61 is not installed)' using errcode = 'undefined_function'; end if;
  select string_agg(format('(%L, %s::bigint, %s)', q.plan, q.max_file_bytes, q.max_users), E',\n        ' order by q.plan) into vals
    from (select r.plan, r.max_file_bytes, r.max_users from public.package_file_chart_rows230() r where r.plan <> _plan
          union all select _plan, _file_bytes, _users) q;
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
revoke all on function public.package_file_chart_add230(text, bigint, integer) from public, anon, authenticated;
grant execute on function public.package_file_chart_add230(text, bigint, integer) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. the census (read only, CHECK_E230 demands every one EMPTY on the live data)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_plan_rows_missing230()
returns table (plan text, missing_in text)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare r record; bp numeric; n int;
begin
  select f.price_gbp_month into bp from public.package_fact f where f.plan = 'business_pro';
  select count(*) into n from public.plan_catalog;
  for r in select f.plan, f.price_gbp_month, f.chat_file_gb from public.package_fact f order by f.plan loop
    if not exists (select 1 from public.workspace_plans w where w.id = r.plan) then plan := r.plan; missing_in := 'workspace_plans'; return next; end if;
    if not exists (select 1 from public.package_seat_cap s where s.plan = r.plan) then plan := r.plan; missing_in := 'package_seat_cap'; return next; end if;
    if not exists (select 1 from public.plan_catalog g where g.plan = r.plan) then plan := r.plan; missing_in := 'plan_catalog'; return next; end if;
    if to_regclass('public.file_plan_limits') is not null and not exists (select 1 from public.file_plan_limits x where x.plan = r.plan) then plan := r.plan; missing_in := 'file_plan_limits'; return next; end if;
    if to_regclass('public.storage_plans') is not null and not exists (select 1 from public.storage_plans x where x.plan_id = r.plan) then plan := r.plan; missing_in := 'storage_plans'; return next; end if;
    if to_regprocedure('public.file_chart(text)') is not null and r.chat_file_gb is not null and r.price_gbp_month >= coalesce(bp, 0)
       and not exists (select 1 from public.package_file_chart_rows230() c where c.plan = r.plan) then plan := r.plan; missing_in := 'file_chart'; return next; end if;
    if to_regclass('public.plan_interop') is not null and (select count(*) from public.plan_interop i where i.from_plan = r.plan) < 5 * n then plan := r.plan; missing_in := 'plan_interop'; return next; end if;
    if public.plan_rank227(r.plan) < 0 then plan := r.plan; missing_in := 'plan_rank227'; return next; end if;
    if to_regclass('public.package_support_hours230') is not null and not exists (select 1 from public.package_support_hours230 x where x.plan = r.plan) then plan := r.plan; missing_in := 'package_support_hours230'; return next; end if;
    if to_regclass('public.chat_phase_entitlements') is not null and bp is not null and r.price_gbp_month >= bp
       and exists (select 1 from public.chat_phase_entitlements b where b.plan = 'business_pro' and not exists (select 1 from public.chat_phase_entitlements x where x.plan = r.plan and x.feature = b.feature)) then
      plan := r.plan; missing_in := 'chat_phase_entitlements'; return next;
    end if;
  end loop;
end;
$$;
revoke all on function public.package_plan_rows_missing230() from public, anon, authenticated;
grant execute on function public.package_plan_rows_missing230() to service_role;

create or replace function public.package_closed_lists_missing230()
returns table (tbl text, conname text, plan text)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare r record; a text; q text;
begin
  for r in select c.conrelid::regclass::text as t, c.conname::text as n, pg_get_constraintdef(c.oid) as def
             from pg_constraint c join pg_class k on k.oid = c.conrelid
            where c.contype = 'c' and c.connamespace = 'public'::regnamespace and k.relkind in ('r', 'p') and position('ARRAY[' in pg_get_constraintdef(c.oid)) > 0 order by 1, 2 loop
    for a in select distinct (rm.mm)[1] from regexp_matches(r.def, '(ARRAY\[[^\]]*\])', 'g') as rm(mm) loop
      -- a list that names at least four of the sold plans is a plan list; every sold plan must be in it
      if (select count(*) from public.package_fact f where position(quote_literal(f.plan) in a) > 0) >= 4 then
        for q in select f.plan from public.package_fact f where position(quote_literal(f.plan) in a) = 0 order by 1 loop
          tbl := r.t; conname := r.n; plan := q;
          return next;
        end loop;
      end if;
    end loop;
  end loop;
end;
$$;
revoke all on function public.package_closed_lists_missing230() from public, anon, authenticated;
grant execute on function public.package_closed_lists_missing230() to service_role;

create or replace function public.package_plan_drift230()
returns table (plan text, limit_key text, enforced_in text, chart numeric, applied numeric, status text)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select r.plan, r.limit_key, r.enforced_in, r.chart, r.applied, r.status
  from public.package_limit_report229() r
  where r.status <> 'match'
    and (r.plan in ('business_premium', 'business_max') or exists (select 1 from public.org_system_ledger225 l where l.kind = 'package.plan.add' and l.subject = r.plan))
    -- the interop registry holds the ANEXOChat file only as a whole GB and only where the catalog row carries the key (E100 ladder, E229 header); file_chart and file_plan_limits enforce it
    and not (r.enforced_in = 'plan_catalog' and r.limit_key = 'chat_file_gb' and not exists (select 1 from public.plan_catalog g where g.plan = r.plan and g.limits ? 'chat_file_gb'))
    and not (r.enforced_in = 'plan_catalog' and r.limit_key = 'chat_file_gb' and r.chart <> trunc(r.chart))
    and (r.enforced_in <> 'file_chart' or to_regprocedure('public.file_chart(text)') is not null)
    and (r.enforced_in <> 'file_plan_limits' or to_regclass('public.file_plan_limits') is not null)
    and (r.enforced_in <> 'storage_plans' or to_regclass('public.storage_plans') is not null);
$$;
revoke all on function public.package_plan_drift230() from public, anon, authenticated;
grant execute on function public.package_plan_drift230() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. the door that ADDS a plan
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_plan_add230(_plan text, _clone_from text, _label text, _rank integer, _price numeric, _storage_gb numeric, _attach_mb numeric,
                                                      _chat_file_gb numeric, _pool_gb numeric, _seats numeric, _reason text, _apply boolean default false, _shift boolean default false)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  p text := public.plan_norm227(_plan); c text := public.plan_norm227(_clone_from); verdict text; cf public.package_fact; gib constant bigint := 1073741824;
  cl record; lists jsonb := '[]'::jsonb; steps jsonb := '[]'::jsonb; still jsonb; charted boolean; has_users boolean; cols text; over jsonb; lim jsonb; n_cat int; n_chat int; n_int int;
  before_audit int := 0; after_audit int := 0; miss jsonb; drift jsonb; seq bigint; canon text; s256 text; s512 text; v_label text := btrim(coalesce(_label, ''));
begin
  if _reason is null or length(btrim(_reason)) < 10 or length(_reason) > 400 then
    if not coalesce(_apply, false) then return jsonb_build_object('ok', false, 'dry_run', true, 'applied', false, 'refused', 'reason_missing'); end if;
    raise exception 'E230: a reason of 10 to 400 characters is needed (whose word, and why)' using errcode = 'check_violation';
  end if;
  if length(v_label) < 2 or length(v_label) > 60 then
    if not coalesce(_apply, false) then return jsonb_build_object('ok', false, 'dry_run', true, 'applied', false, 'refused', 'label_bad'); end if;
    raise exception 'E230: the label of the plan must be 2 to 60 characters' using errcode = 'check_violation';
  end if;
  verdict := public.package_plan_check230(_plan, _clone_from, _rank, _price, _storage_gb, _attach_mb, _chat_file_gb, _pool_gb, _seats, _shift);
  if verdict <> 'ok' then
    if not coalesce(_apply, false) then return jsonb_build_object('ok', false, 'dry_run', true, 'applied', false, 'refused', verdict, 'plan', p, 'clone_from', c); end if;
    raise exception 'E230: refused (%): % cloned from % is not allowed', verdict, coalesce(p, '?'), coalesce(c, '?') using errcode = 'check_violation';
  end if;
  select * into cf from public.package_fact f where f.plan = c;
  charted := cf.chat_file_gb is not null;
  has_users := to_regclass('public.file_plan_limits') is not null and exists (select 1 from pg_attribute a where a.attrelid = 'public.file_plan_limits'::regclass and a.attname = 'max_users' and not a.attisdropped);

  select coalesce(jsonb_agg(jsonb_build_object('table', l.tbl, 'constraint', l.conname)), '[]'::jsonb) into lists from public.package_closed_lists230(c, p) l;
  select count(*) into n_cat from public.plan_catalog;
  select count(*) into n_chat from public.chat_phase_entitlements e where e.plan = c;
  select count(*) into n_int from public.plan_interop i where i.from_plan = c or i.to_plan = c;
  steps := steps || jsonb_build_object('place', 'closed lists', 'count', jsonb_array_length(lists));
  steps := steps || jsonb_build_object('place', 'workspace_plans', 'note', 'one row, not for sale (active false), no price in billing');
  steps := steps || jsonb_build_object('place', 'package_fact and package_seat_cap', 'to', jsonb_build_object('price', _price, 'storage_gb', _storage_gb, 'attach_mb', _attach_mb, 'chat_file_gb', _chat_file_gb, 'pool_gb', _pool_gb, 'seats', _seats));
  if charted then steps := steps || jsonb_build_object('place', 'file_chart', 'to', jsonb_build_object('file', round(_chat_file_gb * gib)::bigint, 'users', _seats::integer)); end if;
  steps := steps || jsonb_build_object('place', 'file_plan_limits', 'note', 'a copy of the clone row, file size, user cap and pool from the chart');
  steps := steps || jsonb_build_object('place', 'chat_phase_entitlements', 'rows', n_chat);
  steps := steps || jsonb_build_object('place', 'storage_plans', 'to', _storage_gb::bigint * gib);
  steps := steps || jsonb_build_object('place', 'plan_catalog', 'rank', _rank, 'shift', coalesce(_shift, false), 'ranks_that_move', (select count(*) from public.plan_catalog g where coalesce(_shift, false) and g.rank >= _rank));
  steps := steps || jsonb_build_object('place', 'plan_interop', 'rows', 5 * (2 * n_cat + 1), 'note', 'the whole matrix of the new plan, copied from the clone');
  steps := steps || jsonb_build_object('place', 'chat_plans226', 'on', exists (select 1 from public.chat_plans226 x where x.plan = c and x.retired_at is null));
  steps := steps || jsonb_build_object('place', 'plan_rank227', 'note', 'rebuilt from the chart prices');
  select coalesce(jsonb_agg(s.fn), '[]'::jsonb) into still from public.package_code_sites230(c, p) s;

  if not coalesce(_apply, false) then
    return jsonb_build_object('ok', true, 'applied', false, 'dry_run', true, 'plan', p, 'clone_from', c, 'rank', _rank, 'price', _price, 'changes', steps, 'closed_lists', lists, 'still_names_clone', still);
  end if;

  perform pg_advisory_xact_lock(hashtextextended('package_plan_add230', 0));
  perform set_config('anexo.package_cap_migration', 'E201', true);         -- transaction local: the chart tables change only inside a numbered SQL object, this is one
  if to_regprocedure('public.plan_interop_audit()') is not null then select count(*) into before_audit from public.plan_interop_audit(); end if;

  -- 1) the closed lists (only widened)
  for cl in select * from public.package_closed_lists230(c, p) loop
    execute format('alter table %s drop constraint %I', cl.tbl, cl.conname);
    execute format('alter table %s add constraint %I %s', cl.tbl, cl.conname, cl.newdef);
  end loop;
  -- 2) the plan row (not for sale) and the chart
  insert into public.workspace_plans (id, label, price, currency, mailboxes_included, sort_order, active)
    select p, v_label, _price, 'GBP', null, coalesce(max(w.sort_order), 0) + 1, false from public.workspace_plans w;
  insert into public.package_seat_cap (plan, seat_cap, source) values (p, _seats::integer, left('door E230: ' || btrim(_reason), 200));
  insert into public.package_fact (plan, price_gbp_month, storage_gb, attach_mb, chat_file_gb, pool_gb, yearly_free_months, own_domain_mailboxes, seats_unlimited_card, starred, note, source)
    values (p, _price, _storage_gb::integer, _attach_mb::integer, _chat_file_gb, _pool_gb::integer, cf.yearly_free_months, cf.own_domain_mailboxes, false, '{}',
            left('added by the door E230, behaves like ' || c, 400), left('door E230: ' || btrim(_reason), 200));
  -- 3) file_chart first (the phase61 guard compares the row with it), then the file_plan_limits row: file size and user cap TOGETHER with the pool
  if charted and to_regprocedure('public.file_chart(text)') is not null then
    perform public.package_file_chart_add230(p, round(_chat_file_gb * gib)::bigint, _seats::integer);
  end if;
  if to_regclass('public.file_plan_limits') is not null then
    over := jsonb_build_object('plan', p, 'pool_bytes', _storage_gb::bigint * gib);
    if charted then over := over || jsonb_build_object('max_file_bytes', round(_chat_file_gb * gib)::bigint); end if;
    if has_users then over := over || jsonb_build_object('max_users', _seats::integer); end if;
    select string_agg(quote_ident(a.attname), ', ' order by a.attnum) into cols from pg_attribute a
     where a.attrelid = 'public.file_plan_limits'::regclass and a.attnum > 0 and not a.attisdropped and a.attgenerated = '';
    execute format('insert into public.file_plan_limits (%1$s) select %1$s from jsonb_populate_record(null::public.file_plan_limits, (select to_jsonb(f) from public.file_plan_limits f where f.plan = $1) || $2)', cols) using c, over;
  end if;
  -- 4) the chat entitlements, the storage row (pooled), the catalog row (a shift of the ranks above it when asked)
  if to_regclass('public.chat_phase_entitlements') is not null then
    insert into public.chat_phase_entitlements (plan, feature, allowed, limit_value, note) select p, e.feature, e.allowed, e.limit_value, e.note from public.chat_phase_entitlements e where e.plan = c;
  end if;
  if to_regclass('public.storage_plans') is not null then
    insert into public.storage_plans (plan_id, per_mailbox_bytes, mailbox_limit, pooled_bytes, max_send_bytes)
      select p, s.per_mailbox_bytes, s.mailbox_limit, _storage_gb::bigint * gib, s.max_send_bytes from public.storage_plans s where s.plan_id = c;
  end if;
  if coalesce(_shift, false) then update public.plan_catalog g set rank = g.rank + 1 where g.rank >= _rank; end if;
  select g.limits into lim from public.plan_catalog g where g.plan = c;
  lim := lim || jsonb_build_object('users', _seats::integer);
  if lim ? 'storage_gb' then lim := lim || jsonb_build_object('storage_gb', _storage_gb::integer); end if;
  if lim ? 'attach_mb' then lim := lim || jsonb_build_object('attach_mb', _attach_mb::integer); end if;
  if lim ? 'chat_file_gb' then
    if _chat_file_gb is null then lim := lim - 'chat_file_gb'; else lim := lim || jsonb_build_object('chat_file_gb', trunc(_chat_file_gb)::integer); end if;
  end if;
  insert into public.plan_catalog (plan, rank, label, limits, source) values (p, _rank, v_label, lim, 'package_fact (door E230, behaves like ' || c || ')');
  -- 5) the whole interop matrix of the new plan: (new to everyone), (new to new), (everyone to new), (clone to new); the 5 actions each
  insert into public.plan_interop (from_plan, to_plan, action, allowed, gate, note)
    select p, i.to_plan, i.action, i.allowed, i.gate, i.note from public.plan_interop i where i.from_plan = c
    union all select p, p, i.action, i.allowed, i.gate, i.note from public.plan_interop i where i.from_plan = c and i.to_plan = c
    union all select i.from_plan, p, i.action, i.allowed, i.gate, i.note from public.plan_interop i where i.to_plan = c and i.from_plan <> c
    union all select c, p, i.action, i.allowed, i.gate, i.note from public.plan_interop i where i.from_plan = c and i.to_plan = c
    on conflict do nothing;
  -- 6) the chat plan list, the rank list
  if exists (select 1 from public.chat_plans226 x where x.plan = c and x.retired_at is null) then
    perform public.chat_plan_set226(p, true, 'door E230, behaves like ' || c);
  end if;
  perform public.package_rank_rebuild230();
  -- 6b) the support rule (section 14): the new plan answers as fast as the plan it behaves like, never slower than a cheaper package
  if to_regclass('public.package_support_hours230') is not null then
    perform set_config('anexo.support_reason', 'door E230: ' || p || ' behaves like ' || c, true);
    insert into public.package_support_hours230 (plan, hours)
    select p, least(s.hours, coalesce((select min(s2.hours) from public.package_support_hours230 s2 join public.package_fact f2 on f2.plan = s2.plan
                                        where f2.price_gbp_month <= (select f.price_gbp_month from public.package_fact f where f.plan = p)), s.hours))
      from public.package_support_hours230 s where s.plan = c
    on conflict (plan) do nothing;
    perform set_config('anexo.support_reason', '', true);
  end if;

  -- 7) read-backs that RAISE (the whole call rolls back): rows exist, the interop audit did not grow, the chart equals what is enforced, the plan resolves to itself
  select jsonb_agg(to_jsonb(m)) into miss from public.package_plan_rows_missing230() m where m.plan = p;
  if miss is not null then raise exception 'E230 read-back: rows are missing for the new plan: %', miss using errcode = 'data_exception'; end if;
  if to_regprocedure('public.plan_interop_audit()') is not null then
    select count(*) into after_audit from public.plan_interop_audit();
    if after_audit > before_audit then raise exception 'E230 read-back: the interop audit grew from % to % lines (the E100 ladder or the matrix is broken by this plan; look at plan_interop_audit())', before_audit, after_audit using errcode = 'data_exception'; end if;
  end if;
  select jsonb_agg(to_jsonb(r)) into drift from public.package_limit_report229() r
   where r.plan = p and r.status <> 'match'
     and not (r.enforced_in = 'file_plan_limits' and r.limit_key = 'pool_gb' and exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.file_plan_limits') and g.tgname = 'file_plan_limits_chart' and not g.tgisinternal))
     and not (r.enforced_in = 'plan_catalog' and r.limit_key = 'chat_file_gb' and _chat_file_gb is not null and _chat_file_gb <> trunc(_chat_file_gb))
     and not (r.enforced_in = 'plan_catalog' and r.limit_key = 'chat_file_gb' and not (lim ? 'chat_file_gb'));
  if drift is not null then raise exception 'E230 read-back: the chart and what is enforced differ for the new plan: %', drift using errcode = 'data_exception'; end if;
  if public.resolve_plan_pure227(null, p, null) is distinct from p then raise exception 'E230 read-back: the plan % does not resolve to itself (the rank list is wrong)', p using errcode = 'data_exception'; end if;

  -- 8) one line on the governance chain, with a hash of the canonical text on BOTH hashes
  canon := p || '|' || c || '|' || _rank::text || '|' || _price::text || '|' || _storage_gb::text || '|' || _attach_mb::text || '|' || coalesce(_chat_file_gb::text, '') || '|' || _pool_gb::text || '|' || _seats::text || '|' || btrim(_reason);
  s256 := encode(sha256(convert_to(canon, 'UTF8')), 'hex');
  s512 := encode(sha512(convert_to(canon, 'UTF8')), 'hex');
  seq := public.org_ledger_append225('package.plan.add', p, jsonb_build_object('clone_from', c, 'rank', _rank, 'shift', coalesce(_shift, false), 'price', _price, 'reason', btrim(_reason), 'closed_lists', lists, 'sha256', s256, 'sha512', s512));
  perform set_config('anexo.package_cap_migration', '', true);
  select coalesce(jsonb_agg(s.fn), '[]'::jsonb) into still from public.package_code_sites230(c, p) s;
  return jsonb_build_object('ok', true, 'applied', true, 'plan', p, 'clone_from', c, 'rank', _rank, 'price', _price, 'changes', steps, 'closed_lists', lists, 'ledger_seq', seq, 'still_names_clone', still);
end;
$$;
revoke all on function public.package_plan_add230(text, text, text, integer, numeric, numeric, numeric, numeric, numeric, numeric, text, boolean, boolean) from public, anon, authenticated;
grant execute on function public.package_plan_add230(text, text, text, integer, numeric, numeric, numeric, numeric, numeric, numeric, text, boolean, boolean) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. the DDL guard: a fixed list can not come back
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_plan_guard230_ddl() returns event_trigger
language plpgsql set search_path = public, pg_temp as $$
declare r record; pr record;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if r.object_type = 'function' and (r.object_identity like 'public.package_plan_add230(%' or r.object_identity like 'public.package_rank_rebuild230(%'
                                         or r.object_identity like 'public.package_closed_lists230(%' or r.object_identity like 'public.package_plan_rows_missing230(%'
                                         or r.object_identity like 'public.package_support_set230(%' or r.object_identity like 'public.package_support_ladder230(%')
         or (r.object_type = 'table' and r.object_identity = 'public.package_support_hours230') then
        raise exception 'E230 guard: % may not be dropped (the door that adds a plan needs it); disable the event trigger package_plan_guard230 on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
  else
    for r in select objid, object_type from pg_event_trigger_ddl_commands() where object_type = 'function' loop
      select p.proname, p.prosrc, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
      if pr.nspname = 'public' and pr.proname = 'get_billing_subscription' and pr.prosrc not like '%package_fact%'
         and exists (select 1 from public.org_system_ledger225 l where l.kind = 'plan.function' and l.subject = 'get_billing_subscription' and l.payload ->> 'op' = 'package_display') then
        raise exception 'E230 guard: public.get_billing_subscription must keep reading package_fact (an old body would show Business Max and Business Premium the Basic price again)' using errcode = '42501';
      end if;
      if pr.nspname = 'public' and pr.proname = 'enqueue_founder_reply' and pr.prosrc not like '%package_support_hours230%'
         and exists (select 1 from public.org_system_ledger225 l where l.kind = 'plan.function' and l.subject = 'enqueue_founder_reply' and l.payload ->> 'op' = 'support_from_data') then
        raise exception 'E230 guard: public.enqueue_founder_reply must keep reading package_support_hours230 (a fixed list of plans would give every new package the Basic 72 hours)' using errcode = '42501';
      end if;
      if pr.nspname = 'public' and pr.proname in ('package_file_chart_rows230', 'storage_plans_guard227', 'plan_data_guard228') and pr.prosrc not like '%package_fact%' then
        raise exception 'E230 guard: public.% must read its plan list from package_fact (a fixed list of plan names would forget every plan added by the door; E230 add door)', pr.proname using errcode = '42501';
      end if;
    end loop;
  end if;
end;
$$;
revoke all on function public.package_plan_guard230_ddl() from public, anon, authenticated;

do $guard$
begin
  begin
    drop event trigger if exists package_plan_guard230;
    create event trigger package_plan_guard230 on ddl_command_end when tag in ('CREATE FUNCTION', 'ALTER FUNCTION') execute function public.package_plan_guard230_ddl();
    drop event trigger if exists package_plan_guard230_drop;
    create event trigger package_plan_guard230_drop on sql_drop execute function public.package_plan_guard230_ddl();
  exception when insufficient_privilege then
    raise notice 'E230: the database owner cannot create event triggers here; the functions stand, the DDL guard is not armed';
  end;
end
$guard$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 13. billing shows every package its OWN data (his 12 Dec 2026 02:52 word: Business Max, Premium or any package must see its own real data; his live look 02:4x: the Max account read "No active plan, GBP 40, 15 GB")
--     The live get_billing_subscription (E202) knows four plans and gives everything else the Basic numbers. It is edited on its LIVE text (the E228 way): a package of the chart that its branches do not know shows the
--     name, flat price, user cap and shared storage READ from package_fact, package_seat_cap and workspace_plans; a package sold by contract (active false) is active while its account is active, never from Polar (Polar is not touched);
--     "unlimited" on the card (Business Max) shows no seat count, the strict cap stays in the backend (his 10 Dec word). Nothing changes for Basic, Pro, Business and Business Pro.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $billing$
declare
  fn regprocedure := to_regprocedure('public.get_billing_subscription(uuid)'); src text; def text; newdef text;
  a1 text := $q$  lifetime     boolean := false;$q$;
  n1 text := $q$  lifetime     boolean := false;
  pkg_for_sale boolean := true;   -- E230: a package of the chart that is not for sale (active false) is sold by contract
  pkg_active   boolean := false;  -- E230: its account is active (trial_accounts), so the card says Active without a Polar subscription$q$;
  a2 text := $q$  cancel_at := case when st = 'cancelled' then renews_at else null end;$q$;
  n2 text := $q$  -- E230 (12 Dec 2026, his word: every package sees its OWN real data): a package of the chart that the branches above do not know (Business Premium, Business Max and every package the door E230 adds)
  -- shows its own name, flat monthly price, user cap and shared storage READ from package_fact, package_seat_cap and workspace_plans; "unlimited" on the card shows no seat count.
  if plan_id is not null and plan_id not in ('basic', 'pro', 'business', 'business_pro') and to_regclass('public.package_fact') is not null
     and exists (select 1 from public.package_fact pf where pf.plan = plan_id) then
    select coalesce(wp.label, initcap(replace(plan_id, '_', ' '))), pf.price_gbp_month::integer, case when pf.seats_unlimited_card then null else pc.seat_cap end, pf.storage_gb, coalesce(wp.active, true)
      into display_name, price, user_cap, pool_gb, pkg_for_sale
      from public.package_fact pf join public.package_seat_cap pc on pc.plan = pf.plan left join public.workspace_plans wp on wp.id = pf.plan
     where pf.plan = plan_id;
    kind    := 'business';
    storage := null;
    seats   := coalesce(user_cap, 0);
    intv    := 'month';
    if st = 'none' and not pkg_for_sale then
      begin
        execute 'select count(*) > 0 from public.trial_accounts t where t.user_id = $1 and t.plan = $2'
                || case when exists (select 1 from information_schema.columns ic where ic.table_schema = 'public' and ic.table_name = 'trial_accounts' and ic.column_name = 'state') then ' and t.state = ''active''' else '' end
          into pkg_active using p_user_id, plan_id;
      exception when others then
        pkg_active := false;
      end;
      if pkg_active then st := 'active'; end if;
    end if;
  end if;

  cancel_at := case when st = 'cancelled' then renews_at else null end;$q$;
begin
  if fn is null then
    raise notice 'E230: get_billing_subscription does not exist here; the package display is skipped';
    return;
  end if;
  select p.prosrc into src from pg_proc p where p.oid = fn;
  if src like '%every package sees its OWN real data%' then
    raise notice 'E230: get_billing_subscription already reads the chart for every package (idempotent: nothing to do)';
    return;
  end if;
  if position(a1 in src) = 0 or position(a2 in src) = 0 then
    raise notice 'E230: the live get_billing_subscription is not the text this file expects; the package display is skipped, send the function text to Claude';
    return;
  end if;
  def := pg_get_functiondef(fn);
  newdef := replace(replace(def, a1, n1), a2, n2);
  execute newdef;
  perform public.org_ledger_append225('plan.function', 'get_billing_subscription', jsonb_build_object('op', 'package_display',
    'sha256', (select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex') from pg_proc p where p.oid = fn),
    'sha512', (select encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') from pg_proc p where p.oid = fn)));
end
$billing$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 14. the SUPPORT RULE is DATA (his 12 Dec 2026 03:14 word: the four code places need the world's solution; Rule 52 THIRTY-FIRST ENTRY: the entitlements pattern of Salable, Stigg and Lago,
--     code asks "how many hours for this plan" and never names a plan; the plan to number map is a walled table, changed only through one door, every change a line on the governance chain).
--     enqueue_founder_reply carried TWO fixed lists (the plans it knows and their hours) and one fixed list of contract plans; a plan added by the door got the Basic 72 hours. Now:
--     package_support_hours230 holds the hours of every package (seeded with exactly the old numbers: basic 72, pro 48, business 24, business_pro 12, business_premium 12, business_max 12),
--     the function reads it, a contract plan is a plan of workspace_plans with active = false (the E201 rule), and the add door copies the hours of the plan the new one behaves like.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.package_support_hours230 (
  plan       text primary key check (plan ~ '^[a-z][a-z0-9_]{1,39}$'),
  hours      integer not null check (hours between 1 and 168),
  updated_at timestamptz not null default clock_timestamp()
);
alter table public.package_support_hours230 enable row level security;
alter table public.package_support_hours230 force row level security;
revoke all on table public.package_support_hours230 from public, anon, authenticated, service_role;
grant select on table public.package_support_hours230 to service_role;
do $psh_pol$
begin
  drop policy if exists psh230_service_read on public.package_support_hours230;
  create policy psh230_service_read on public.package_support_hours230 for select to service_role using (true);
  drop policy if exists psh230_owner on public.package_support_hours230;
  execute format('create policy psh230_owner on public.package_support_hours230 for all to %I using (true) with check (true)', current_user);
end
$psh_pol$;

-- the walls: a sold plan's row is never deleted, a plan name never changes, the table is never truncated, every added row and every changed number is one ledger line (SHA-256 AND SHA-512)
create or replace function public.package_support_guard230() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'DELETE' then
    if exists (select 1 from public.package_fact f where f.plan = old.plan) then
      raise exception 'E230 wall: the support hours of a sold package (%) may not be deleted', old.plan using errcode = '42501';
    end if;
    return old;
  end if;
  if tg_op = 'UPDATE' then
    if new.plan <> old.plan then
      raise exception 'E230 wall: a support row keeps its plan name (% stays %)', old.plan, old.plan using errcode = '42501';
    end if;
    new.updated_at := clock_timestamp();
  end if;
  return new;
end;
$$;
create or replace function public.package_support_trunc230() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  raise exception 'E230 wall: package_support_hours230 may not be truncated' using errcode = '42501';
end;
$$;
create or replace function public.package_support_ledger230() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare body text;
begin
  if tg_op = 'UPDATE' and new.hours = old.hours then return new; end if;
  body := new.plan || '|' || new.hours::text;
  perform public.org_ledger_append225('package.support', new.plan, jsonb_build_object(
    'op', lower(tg_op), 'hours', new.hours, 'old_hours', case when tg_op = 'UPDATE' then old.hours end,
    'reason', nullif(current_setting('anexo.support_reason', true), ''),
    'sha256', encode(sha256(convert_to(body, 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(body, 'UTF8')), 'hex')));
  return new;
end;
$$;
revoke all on function public.package_support_guard230(), public.package_support_trunc230(), public.package_support_ledger230() from public, anon, authenticated;
drop trigger if exists psh230_guard on public.package_support_hours230;
create trigger psh230_guard before update or delete on public.package_support_hours230 for each row execute function public.package_support_guard230();
drop trigger if exists psh230_trunc on public.package_support_hours230;
create trigger psh230_trunc before truncate on public.package_support_hours230 for each statement execute function public.package_support_trunc230();
drop trigger if exists psh230_ledger on public.package_support_hours230;
create trigger psh230_ledger after insert or update on public.package_support_hours230 for each row execute function public.package_support_ledger230();
alter table public.package_support_hours230 enable always trigger psh230_guard;
alter table public.package_support_hours230 enable always trigger psh230_trunc;
alter table public.package_support_hours230 enable always trigger psh230_ledger;

-- the seed: EXACTLY the old numbers for the six packages (insert only, a number of his own is never overwritten), then every other package of the chart in price order gets
-- the hours of the dearest cheaper package (never slower than a cheaper one), 72 when there is none
do $psh_seed$
declare r record; h int;
begin
  perform set_config('anexo.support_reason', 'E230 seed: the numbers of the old enqueue_founder_reply', true);
  insert into public.package_support_hours230 (plan, hours) values
    ('basic', 72), ('pro', 48), ('business', 24), ('business_pro', 12), ('business_premium', 12), ('business_max', 12)
  on conflict (plan) do nothing;
  for r in select f.plan, f.price_gbp_month from public.package_fact f where not exists (select 1 from public.package_support_hours230 s where s.plan = f.plan) order by f.price_gbp_month, f.plan loop
    select min(s.hours) into h from public.package_support_hours230 s join public.package_fact f2 on f2.plan = s.plan where f2.price_gbp_month <= r.price_gbp_month;
    insert into public.package_support_hours230 (plan, hours) values (r.plan, coalesce(h, 72)) on conflict (plan) do nothing;
  end loop;
  perform set_config('anexo.support_reason', '', true);
end
$psh_seed$;

-- the census: a package that costs more never answers slower than a package that costs less (CHECK_E230 demands it EMPTY on the live data)
create or replace function public.package_support_ladder230()
returns table (cheaper text, cheaper_hours integer, dearer text, dearer_hours integer)
language sql stable security definer set search_path = public, pg_temp as $$
  select a.plan, sa.hours, b.plan, sb.hours
    from public.package_fact a join public.package_support_hours230 sa on sa.plan = a.plan
    join public.package_fact b on b.price_gbp_month > a.price_gbp_month join public.package_support_hours230 sb on sb.plan = b.plan
   where sb.hours > sa.hours
   order by a.price_gbp_month, b.price_gbp_month;
$$;
revoke all on function public.package_support_ladder230() from public, anon, authenticated;
grant execute on function public.package_support_ladder230() to service_role;

-- the reply queue keeps a CLOSED list of hours (phase63: founder_reply_queue_response_due_hours_check, today 12, 24, 48, 72); a number outside it makes the queue refuse the row
-- and the customer's message gets NO reply clock (phase63 says the delivery trigger swallows that error). So every number of the table must be on that list, and the door only WIDENS it.
create or replace function public.package_support_queue_hours230() returns integer[]
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare d text; arr int[];
begin
  if to_regclass('public.founder_reply_queue') is null then return null; end if;
  select pg_get_constraintdef(k.oid) into d
    from pg_constraint k join pg_attribute a on a.attrelid = k.conrelid and a.attnum = any (k.conkey)
   where k.conrelid = 'public.founder_reply_queue'::regclass and k.contype = 'c' and a.attname = 'response_due_hours'
   order by k.conname limit 1;
  if d is null then return null; end if;               -- no list: every whole hour is accepted
  select array_agg(distinct (m[1])::int order by (m[1])::int) into arr from regexp_matches(d, '([0-9]+)', 'g') m;
  return arr;
end;
$$;
revoke all on function public.package_support_queue_hours230() from public, anon, authenticated;
grant execute on function public.package_support_queue_hours230() to service_role;

create or replace function public.package_support_unqueueable230()
returns table (plan text, hours integer)
language sql stable security definer set search_path = public, pg_temp as $$
  select s.plan, s.hours from public.package_support_hours230 s
   where public.package_support_queue_hours230() is not null and not (s.hours = any (public.package_support_queue_hours230()))
   order by s.plan;
$$;
revoke all on function public.package_support_unqueueable230() from public, anon, authenticated;
grant execute on function public.package_support_unqueueable230() to service_role;

create or replace function public.package_support_queue_widen230(_hours integer) returns boolean
language plpgsql security definer set search_path = public, pg_temp as $$
declare cn text; cur int[];
begin
  cur := public.package_support_queue_hours230();
  if cur is null or _hours = any (cur) then return false; end if;
  select k.conname into cn
    from pg_constraint k join pg_attribute a on a.attrelid = k.conrelid and a.attnum = any (k.conkey)
   where k.conrelid = 'public.founder_reply_queue'::regclass and k.contype = 'c' and a.attname = 'response_due_hours'
   order by k.conname limit 1;
  execute format('alter table public.founder_reply_queue drop constraint %I, add constraint %I check (response_due_hours in (%s))',
                 cn, cn, (select string_agg(x::text, ', ' order by x) from (select unnest(cur) x union select _hours) s));
  perform public.org_ledger_append225('package.support', 'founder_reply_queue', jsonb_build_object('op', 'widen_hours_list', 'added', _hours,
    'sha256', encode(sha256(convert_to(array_to_string(cur || _hours, ','), 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(array_to_string(cur || _hours, ','), 'UTF8')), 'hex')));
  return true;
end;
$$;
revoke all on function public.package_support_queue_widen230(integer) from public, anon, authenticated;

-- the ONE door to change the hours of a package: DRY RUN by default, refusals answered as data, the ladder kept, one ledger line with the reason
create or replace function public.package_support_set230(_plan text, _hours integer, _reason text, _apply boolean default false)
returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare p text := lower(btrim(coalesce(_plan, ''))); pr numeric; cur int; bad text; refusals text[] := array[]::text[];
begin
  select f.price_gbp_month into pr from public.package_fact f where f.plan = p;
  if pr is null then refusals := refusals || 'unknown_plan'::text; end if;
  if _hours is null or _hours < 1 or _hours > 168 then refusals := refusals || 'hours_out_of_range'::text; end if;
  if length(btrim(coalesce(_reason, ''))) < 10 then refusals := refusals || 'reason_too_short'::text; end if;
  if pr is not null and _hours between 1 and 168 then
    for bad in select f.plan from public.package_fact f join public.package_support_hours230 s on s.plan = f.plan where f.price_gbp_month < pr and s.hours < _hours and f.plan <> p order by f.price_gbp_month loop
      refusals := refusals || ('slower_than_cheaper:' || bad)::text;
    end loop;
    for bad in select f.plan from public.package_fact f join public.package_support_hours230 s on s.plan = f.plan where f.price_gbp_month > pr and s.hours > _hours and f.plan <> p order by f.price_gbp_month loop
      refusals := refusals || ('faster_than_dearer:' || bad)::text;
    end loop;
  end if;
  select s.hours into cur from public.package_support_hours230 s where s.plan = p;
  if cardinality(refusals) > 0 then
    return jsonb_build_object('ok', false, 'plan', p, 'refused', to_jsonb(refusals), 'applied', false);
  end if;
  if not coalesce(_apply, false) then
    return jsonb_build_object('ok', true, 'plan', p, 'from', cur, 'to', _hours, 'applied', false, 'note', 'dry run: nothing written',
                              'queue_list_widens', public.package_support_queue_hours230() is not null and not (_hours = any (public.package_support_queue_hours230())));
  end if;
  perform pg_advisory_xact_lock(hashtext('anexo.package.support230'));
  perform public.package_support_queue_widen230(_hours);   -- only WIDENS the queue's list of hours, so the queue never refuses this package's reply clock
  perform set_config('anexo.support_reason', btrim(_reason), true);
  insert into public.package_support_hours230 (plan, hours) values (p, _hours) on conflict (plan) do update set hours = excluded.hours;
  perform set_config('anexo.support_reason', '', true);
  if (select s.hours from public.package_support_hours230 s where s.plan = p) is distinct from _hours or exists (select 1 from public.package_support_ladder230())
     or exists (select 1 from public.package_support_unqueueable230()) then
    raise exception 'E230 support read-back: the hours of % are not % or the ladder broke', p, _hours using errcode = 'data_exception';
  end if;
  return jsonb_build_object('ok', true, 'plan', p, 'from', cur, 'to', _hours, 'applied', true);
end;
$$;
revoke all on function public.package_support_set230(text, integer, text, boolean) from public, anon, authenticated;
grant execute on function public.package_support_set230(text, integer, text, boolean) to service_role;

-- the ENTITLEMENT SUMMARY of one package (the "active entitlement summary" shape of the top billing products): every number and every feature of a package in ONE answer, read from data.
-- This is the one place the Rust and TypeScript code is meant to ask (P7, area by area, his 10 Dec word: no plan table in Rust): code asks for a key, never for a plan name.
create or replace function public.package_entitlements230(_plan text)
returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select case when f.plan is null then null else jsonb_build_object(
    'plan', f.plan,
    'label', coalesce(w.label, initcap(replace(f.plan, '_', ' '))),
    'for_sale', coalesce(w.active, true),
    'price_gbp_month', f.price_gbp_month,
    'seats_unlimited_card', f.seats_unlimited_card,
    'seat_cap', c.seat_cap,
    'storage_gb', f.storage_gb,
    'attach_mb', f.attach_mb,
    'chat_file_gb', f.chat_file_gb,
    'pool_gb', f.pool_gb,
    'own_domain_mailboxes', f.own_domain_mailboxes,
    'support_hours', s.hours,
    'tier_order', public.plan_rank227(f.plan),   -- 0 = cheapest (plan_rank227, read from the chart prices)
    'features', coalesce((select jsonb_object_agg(e.feature, jsonb_build_object('allowed', e.allowed, 'limit', e.limit_value))
                            from public.chat_phase_entitlements e where e.plan = f.plan), '{}'::jsonb)) end
    from (select lower(btrim(coalesce(_plan, ''))) as p) q
    left join public.package_fact f on f.plan = q.p
    left join public.package_seat_cap c on c.plan = f.plan
    left join public.workspace_plans w on w.id = f.plan
    left join public.package_support_hours230 s on s.plan = f.plan;
$$;
revoke all on function public.package_entitlements230(text) from public, anon, authenticated;
grant execute on function public.package_entitlements230(text) to service_role;

-- ORDER-PROOF (his 12 Dec 2026 03:34 paste: this file ran in the Supabase editor BEFORE the edited E228, and the OLD E228 guard refused the new body of enqueue_founder_reply because it
-- no longer names business_max). This file therefore teaches the live E228 guard, on its LIVE text (the E228 way), that a body reading package_support_hours230 is the data way and
-- is allowed; the edited E228 file carries the very same condition, so the order of the two files never matters again. Only that one condition is widened; every other rule of
-- the E228 guard stays word for word; one ledger line with SHA-256 AND SHA-512.
do $e228guard$
declare
  fn regprocedure := to_regprocedure('public.plan_data_guard228_ddl()'); src text; def text;
  o text := $q$and pr.prosrc not like '%business_max%' then$q$;
  n text := $q$and pr.prosrc not like '%business_max%' and pr.prosrc not like '%package_support_hours230%' then$q$;
begin
  if fn is null then
    raise notice 'E230: the E228 guard is not here; nothing to teach';
    return;
  end if;
  select p.prosrc into src from pg_proc p where p.oid = fn;
  if src like '%package_support_hours230%' then
    raise notice 'E230: the E228 guard already allows the support table (idempotent: nothing to do)';
    return;
  end if;
  if position(o in src) = 0 then
    raise notice 'E230: the live E228 guard is not the text this file expects; the support rule edit below will stop with a plain line if the guard refuses it, send the guard text to Claude';
    return;
  end if;
  def := pg_get_functiondef(fn);
  execute replace(def, o, n);
  perform public.org_ledger_append225('plan.function', 'plan_data_guard228_ddl', jsonb_build_object('op', 'allow_support_table',
    'sha256', (select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex') from pg_proc p where p.oid = fn),
    'sha512', (select encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') from pg_proc p where p.oid = fn)));
end
$e228guard$;

-- enqueue_founder_reply reads the table (edited on its LIVE text, the E228 way; parity is proved before the edit: the six packages answer exactly the old hours)
do $support$
declare
  fn regprocedure := to_regprocedure('public.enqueue_founder_reply(uuid,text,text,uuid,timestamptz)'); src text; def text; newdef text; p text; old_h int; new_h int;
  a1 text := $q$v_plan := coalesce(v_plan, case when public.resolve_plan(coalesce(v_user_id, p_user_id), p_customer_email) in ('business_premium', 'business_max') then public.resolve_plan(coalesce(v_user_id, p_user_id), p_customer_email) end, 'basic');$q$;
  n1 text := $q$v_plan := coalesce(v_plan, (select r.p from (select public.resolve_plan(coalesce(v_user_id, p_user_id), p_customer_email) as p) r join public.workspace_plans wp on wp.id = r.p and wp.active = false where exists (select 1 from public.package_support_hours230 s where s.plan = r.p)), 'basic');$q$;
  a2 text := $q$if v_plan not in ('basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max') then v_plan := 'basic'; end if;$q$;
  n2 text := $q$if not exists (select 1 from public.package_support_hours230 s where s.plan = v_plan) then v_plan := 'basic'; end if;$q$;
  a3 text := $q$v_hours := case v_plan when 'business_max' then 12 when 'business_premium' then 12 when 'business_pro' then 12 when 'business' then 24 when 'pro' then 48 else 72 end;$q$;
  n3 text := $q$v_hours := coalesce((select s.hours from public.package_support_hours230 s where s.plan = v_plan), 72);  -- E230: the support rule is DATA (package_support_hours230)$q$;
begin
  if fn is null then
    raise notice 'E230: enqueue_founder_reply does not exist here; the support rule is skipped';
    return;
  end if;
  select pr.prosrc into src from pg_proc pr where pr.oid = fn;
  if src like '%package_support_hours230%' then
    raise notice 'E230: enqueue_founder_reply already reads the support table (idempotent: nothing to do)';
    return;
  end if;
  if position(a1 in src) = 0 or position(a2 in src) = 0 or position(a3 in src) = 0 then
    raise notice 'E230: the live enqueue_founder_reply is not the E228 text this file expects; the support rule is skipped, send the function text to Claude';
    return;
  end if;
  -- PARITY before the edit: every package the old text knew answers the same hours from the table (a number of his own already in the table stops the edit with a plain line)
  foreach p in array array['basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max'] loop
    old_h := case p when 'business_max' then 12 when 'business_premium' then 12 when 'business_pro' then 12 when 'business' then 24 when 'pro' then 48 else 72 end;
    select s.hours into new_h from public.package_support_hours230 s where s.plan = p;
    if new_h is distinct from old_h then
      raise notice 'E230: the support table says % hours for % but the live function says %; the edit is skipped so no customer changes, send this line to Claude', new_h, p, old_h;
      return;
    end if;
  end loop;
  def := pg_get_functiondef(fn);
  newdef := replace(replace(replace(def, a1, n1), a2, n2), a3, n3);
  execute newdef;
  perform public.org_ledger_append225('plan.function', 'enqueue_founder_reply', jsonb_build_object('op', 'support_from_data',
    'sha256', (select encode(sha256(convert_to(pr.prosrc, 'UTF8')), 'hex') from pg_proc pr where pr.oid = fn),
    'sha512', (select encode(sha512(convert_to(pr.prosrc, 'UTF8')), 'hex') from pg_proc pr where pr.oid = fn)));
end
$support$;

-- SELFTEST of the support rule: asserted facts, run twice, everything rolled back (SQLSTATE P0E3C)
drop sequence if exists pg_temp.e230s_facts;
create temporary sequence e230s_facts;
create or replace function pg_temp.e230s_ok(_ok boolean, _what text) returns void language plpgsql as $$
begin
  if _ok is not true then raise exception 'E230 selftest (support): %', _what; end if;
  perform nextval('pg_temp.e230s_facts');
end
$$;
create or replace function pg_temp.e230s_refused(_sql text) returns boolean language plpgsql as $$
begin
  execute _sql;
  return false;
exception when check_violation or insufficient_privilege or data_exception or raise_exception then
  return true;
end
$$;
do $e230s$
declare
  fn regprocedure := to_regprocedure('public.enqueue_founder_reply(uuid,text,text,uuid,timestamptz)'); src text; r jsonb; l0 bigint; l1 bigint; p text; n int;
  bp_h int; prem_h int; biz_h int; max_h int; cheap text; dear text; qid uuid;
begin
  -- the table and its walls
  perform pg_temp.e230s_ok((select relrowsecurity and relforcerowsecurity from pg_class where oid = 'public.package_support_hours230'::regclass), 'row level security is not on and forced');
  perform pg_temp.e230s_ok((select count(*) = 3 from pg_trigger g where g.tgrelid = 'public.package_support_hours230'::regclass and g.tgname in ('psh230_guard', 'psh230_trunc', 'psh230_ledger') and g.tgenabled = 'A'), 'the three walls are not ENABLE ALWAYS');
  perform pg_temp.e230s_ok(not has_table_privilege('anon', 'public.package_support_hours230', 'select') and not has_table_privilege('authenticated', 'public.package_support_hours230', 'select')
                           and not has_table_privilege('service_role', 'public.package_support_hours230', 'insert,update,delete'), 'a client role can read the table or the service role can write it directly');
  perform pg_temp.e230s_ok(not has_function_privilege('anon', 'public.package_support_set230(text,integer,text,boolean)', 'execute') and not has_function_privilege('authenticated', 'public.package_support_set230(text,integer,text,boolean)', 'execute')
                           and has_function_privilege('service_role', 'public.package_support_set230(text,integer,text,boolean)', 'execute'), 'the door rights are wrong');
  -- every package has hours and the ladder holds
  perform pg_temp.e230s_ok(not exists (select 1 from public.package_fact f where not exists (select 1 from public.package_support_hours230 s where s.plan = f.plan)), 'a package of the chart has no support hours');
  perform pg_temp.e230s_ok(not exists (select 1 from public.package_support_ladder230()), 'a dearer package answers slower than a cheaper one');
  -- the function reads the table and names no plan any more
  if fn is not null then
    select pr.prosrc into src from pg_proc pr where pr.oid = fn;
    if src like '%package_support_hours230%' then
      perform pg_temp.e230s_ok(src not like '%business_max%' and src not like '%business_premium%' and src not like '%when ''pro'' then 48%', 'the support function still carries a fixed list of plans');
      perform pg_temp.e230s_ok(src like '%wp.active = false%', 'a contract plan is not read from workspace_plans.active');
    end if;
  end if;
  -- the entitlement summary: one answer per package, equal to the chart; an unknown plan answers nothing; clients can not call it
  for p in select f.plan from public.package_fact f loop
    r := public.package_entitlements230(p);
    perform pg_temp.e230s_ok(r ->> 'plan' = p and (r ->> 'storage_gb')::numeric = (select f.storage_gb from public.package_fact f where f.plan = p)
                             and (r ->> 'support_hours')::int = (select s.hours from public.package_support_hours230 s where s.plan = p)
                             and (r ->> 'seat_cap')::int = (select c.seat_cap from public.package_seat_cap c where c.plan = p), 'the entitlement summary of ' || p || ' does not equal the chart');
  end loop;
  perform pg_temp.e230s_ok(public.package_entitlements230('no_such_plan') is null and public.package_entitlements230(null) is null, 'an unknown plan got an entitlement summary');
  perform pg_temp.e230s_ok(not has_function_privilege('anon', 'public.package_entitlements230(text)', 'execute') and not has_function_privilege('authenticated', 'public.package_entitlements230(text)', 'execute')
                           and has_function_privilege('service_role', 'public.package_entitlements230(text)', 'execute'), 'the entitlement summary rights are wrong');
  perform pg_temp.e230s_ok(public.package_entitlements230('business_max') -> 'seats_unlimited_card' = 'true'::jsonb or not exists (select 1 from public.package_fact where plan = 'business_max'), 'Business Max is not unlimited on the card');
  -- the E228 guard allows the data body and still refuses a body that has neither the plan names nor the support table
  if to_regprocedure('public.plan_data_guard228_ddl()') is not null then
    perform pg_temp.e230s_ok((select p.prosrc like '%package_support_hours230%' and p.prosrc like '%business_max%' from pg_proc p where p.oid = 'public.plan_data_guard228_ddl()'::regprocedure),
                             'the E228 guard was not taught the support table (or lost its old rule)');
  end if;
  -- PARITY of the contract pick: for every plan of workspace_plans the old fixed list and the new rule pick the same plan
  for p in select w.id from public.workspace_plans w where w.id in ('basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max') loop
    perform pg_temp.e230s_ok((case when p in ('business_premium', 'business_max') then p end) is not distinct from
                             (select w.id from public.workspace_plans w where w.id = p and w.active = false and exists (select 1 from public.package_support_hours230 s where s.plan = w.id)),
                             'PARITY: the contract pick of ' || p || ' changed');
  end loop;

  select s.hours into bp_h from public.package_support_hours230 s where s.plan = 'business_pro';
  select s.hours into biz_h from public.package_support_hours230 s where s.plan = 'business';
  select s.hours into prem_h from public.package_support_hours230 s where s.plan = 'business_premium';
  select s.hours into max_h from public.package_support_hours230 s where s.plan = 'business_max';
  select l.plan into cheap from public.package_fact l order by l.price_gbp_month asc limit 1;
  select l.plan into dear from public.package_fact l order by l.price_gbp_month desc limit 1;
  begin
    -- REFUSALS answered as data
    r := public.package_support_set230('no_such_plan', 12, 'selftest unknown plan', false);
    perform pg_temp.e230s_ok(not (r ->> 'ok')::boolean and r -> 'refused' ? 'unknown_plan', 'an unknown plan was not refused');
    r := public.package_support_set230('business', 0, 'selftest zero hours', false);
    perform pg_temp.e230s_ok(r -> 'refused' ? 'hours_out_of_range', 'zero hours were not refused');
    r := public.package_support_set230('business', biz_h, 'short', false);
    perform pg_temp.e230s_ok(r -> 'refused' ? 'reason_too_short', 'a short reason was not refused');
    r := public.package_support_set230(dear, 168, 'selftest dearest made slow', false);
    perform pg_temp.e230s_ok((r ->> 'ok')::boolean is false and exists (select 1 from jsonb_array_elements_text(r -> 'refused') x where x like 'slower_than_cheaper:%') or (select max(hours) from public.package_support_hours230) = 168,
                             'the dearest package was allowed to answer slower than a cheaper one');
    r := public.package_support_set230(cheap, 1, 'selftest cheapest made fast', false);
    perform pg_temp.e230s_ok((r ->> 'ok')::boolean is false and exists (select 1 from jsonb_array_elements_text(r -> 'refused') x where x like 'faster_than_dearer:%') or (select min(hours) from public.package_support_hours230) = 1,
                             'the cheapest package was allowed to answer faster than a dearer one');
    -- a dry run writes nothing
    select count(*) into l0 from public.org_system_ledger225 where kind = 'package.support';
    r := public.package_support_set230('business_max', max_h, 'selftest dry run of the same number', false);
    select count(*) into l1 from public.org_system_ledger225 where kind = 'package.support';
    perform pg_temp.e230s_ok((r ->> 'ok')::boolean and not (r ->> 'applied')::boolean and l1 = l0, 'a dry run wrote something');
    -- a real change is exactly one ledger line with the reason and both hashes, and the ladder still holds
    r := public.package_support_set230('business_max', least(max_h, prem_h, bp_h), 'selftest: the Max support rule is set again', true);
    select count(*) into l1 from public.org_system_ledger225 where kind = 'package.support';
    perform pg_temp.e230s_ok((r ->> 'applied')::boolean, 'a valid change was not applied: ' || r::text);
    perform pg_temp.e230s_ok(l1 - l0 = case when least(max_h, prem_h, bp_h) = max_h then 0 else 1 end, 'a change was not exactly one ledger line');
    perform pg_temp.e230s_ok(coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false), 'the governance ledger does not verify');
    -- every number of the table is on the queue's list; a new number WIDENS the list (old numbers stay) and is accepted by the queue
    perform pg_temp.e230s_ok(not exists (select 1 from public.package_support_unqueueable230()), 'a package has hours that the reply queue would refuse');
    if public.package_support_queue_hours230() is not null and not (11 = any (public.package_support_queue_hours230())) and least(max_h, prem_h, bp_h) >= 11 then
      r := public.package_support_set230('business_max', 11, 'selftest: a number outside the queue list widens it', true);
      perform pg_temp.e230s_ok((r ->> 'applied')::boolean and 11 = any (public.package_support_queue_hours230()) and 12 = any (public.package_support_queue_hours230())
                               and 72 = any (public.package_support_queue_hours230()), 'the queue list was not widened (or lost an old number): ' || r::text);
    end if;
    -- the walls refuse
    perform pg_temp.e230s_ok(pg_temp.e230s_refused($q$delete from public.package_support_hours230 where plan = 'business_max'$q$), 'a sold package''s support row was deleted');
    perform pg_temp.e230s_ok(pg_temp.e230s_refused($q$update public.package_support_hours230 set plan = 'renamed_plan' where plan = 'business'$q$), 'a support row changed its plan name');
    perform pg_temp.e230s_ok(pg_temp.e230s_refused($q$truncate public.package_support_hours230$q$), 'the support table was truncated');
    perform pg_temp.e230s_ok(pg_temp.e230s_refused($q$insert into public.package_support_hours230 (plan, hours) values ('selftest_plan', 999)$q$), 'an hour outside 1 to 168 was stored');
    -- a REAL call of enqueue_founder_reply for a stranger answers the Basic hours read from the table
    if fn is not null and src like '%package_support_hours230%' and to_regclass('public.founder_reply_queue') is not null then
      begin
        qid := public.enqueue_founder_reply(gen_random_uuid(), 'selftest-' || md5(random()::text) || '@example.invalid', 'selftest', null, now());
        select q.response_due_hours into n from public.founder_reply_queue q where q.id = qid;
        perform pg_temp.e230s_ok(n = (select s.hours from public.package_support_hours230 s where s.plan = 'basic'), 'a stranger did not get the Basic hours from the table');
      exception when foreign_key_violation or not_null_violation or check_violation or undefined_column or undefined_table then
        raise notice 'E230 selftest: founder_reply_queue refused the test row here (%); the live call is proved on the scratch database', sqlerrm;
      end;
    end if;
    raise exception 'E230 support selftest rollback' using errcode = 'P0E3C';
  exception when sqlstate 'P0E3C' then
    null;
  end;
  raise notice 'E230 selftest (support): ALL % FACTS PASSED (writes rolled back)', currval('pg_temp.e230s_facts');
end
$e230s$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 12. SELFTEST of the add door: asserted facts, run twice, everything rolled back (SQLSTATE P0E3B)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
drop sequence if exists pg_temp.e230b_facts;
create temp sequence e230b_facts;
create or replace function pg_temp.e230b_ok(_ok boolean, _what text) returns void language plpgsql as $$
begin
  if _ok is not true then
    raise exception 'E230 selftest (add): %', _what;
  end if;
  perform nextval('pg_temp.e230b_facts');
end
$$;

create or replace function pg_temp.e230b_refused(_sql text) returns boolean language plpgsql as $$
begin
  execute _sql;
  return false;
exception when check_violation or insufficient_privilege or undefined_function or data_exception then
  return true;
end
$$;

-- one hash of every plan table, optionally without the rows of the plans that the test itself adds
create or replace function pg_temp.e230b_hash(_skip text[]) returns text language plpgsql as $$
declare h text := '';
begin
  h := h || (select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.id), '')) from public.workspace_plans t where t.id <> all (_skip));
  h := h || (select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.plan), '')) from public.package_fact t where t.plan <> all (_skip));
  h := h || (select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.plan), '')) from public.package_seat_cap t where t.plan <> all (_skip));
  h := h || (select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.plan, t.rank), '')) from public.plan_catalog t where t.plan <> all (_skip));
  h := h || (select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.from_plan, t.to_plan, t.action), '')) from public.plan_interop t where t.from_plan <> all (_skip) and t.to_plan <> all (_skip));
  if to_regclass('public.file_plan_limits') is not null then
    h := h || (select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.plan), '')) from public.file_plan_limits t where t.plan <> all (_skip));
  end if;
  if to_regclass('public.storage_plans') is not null then
    h := h || (select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.plan_id), '')) from public.storage_plans t where t.plan_id <> all (_skip));
  end if;
  if to_regclass('public.chat_phase_entitlements') is not null then
    h := h || (select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.plan, t.feature), '')) from public.chat_phase_entitlements t where t.plan <> all (_skip));
  end if;
  return md5(h);
end
$$;

do $selftest$
declare
  r jsonb; h0 text; hstart text; lines0 bigint; lines1 bigint; n int; rank0 text; fc0 text; wrong int; lists0 int; clone_chat int;
  has_fc boolean := to_regprocedure('public.file_chart(text)') is not null; has_fpl boolean := to_regclass('public.file_plan_limits') is not null;
  -- the test numbers are COMPUTED from the live chart, so the selftest stays true after his own plans are added (nothing below assumes a fixed number of plans)
  r_top int; r_bp int; r_max int; p_max numeric; p_bp numeric; top record; lo record; up record; mid_price numeric; ranks0 jsonb; n_top int;
begin
  select coalesce(max(g.rank), -1) + 1 into r_top from public.plan_catalog g;
  select g.rank into r_bp from public.plan_catalog g where g.plan = 'business_pro';
  select g.rank into r_max from public.plan_catalog g where g.plan = 'business_max';
  select max(f.price_gbp_month) into p_max from public.package_fact f;
  select f.price_gbp_month into p_bp from public.package_fact f where f.plan = 'business_pro';
  -- a plan above every plan: each number a step above the highest of its key
  select max(f.price_gbp_month) + 75000 as price, max(f.storage_gb) + 50000 as storage, max(f.attach_mb) + 50 as attach, max(f.chat_file_gb) + 2 as chat, max(f.pool_gb) + 100000 as pool, max(c.seat_cap) + 5000 as seats
    into top from public.package_fact f join public.package_seat_cap c on c.plan = f.plan;
  -- a plan between Business Pro and the next dearer plan: each number halfway between the two
  select f.price_gbp_month as price, f.storage_gb as storage, f.attach_mb as attach, f.chat_file_gb as chat, f.pool_gb as pool, c.seat_cap as seats
    into lo from public.package_fact f join public.package_seat_cap c on c.plan = f.plan where f.plan = 'business_pro';
  select f.price_gbp_month as price, f.storage_gb as storage, f.attach_mb as attach, f.chat_file_gb as chat, f.pool_gb as pool, c.seat_cap as seats
    into up from public.package_fact f join public.package_seat_cap c on c.plan = f.plan where f.price_gbp_month > p_bp order by f.price_gbp_month limit 1;
  mid_price := round((lo.price + up.price) / 2, 2);

  -- the pure name rule
  perform pg_temp.e230b_ok(public.package_plan_name_ok230('business_plus') = 'ok' and public.package_plan_name_ok230('x1') = 'name_length' and public.package_plan_name_ok230('a__b') = 'name_shape'
                          and public.package_plan_name_ok230('1plan') = 'name_shape' and public.package_plan_name_ok230('enterprise') = 'name_reserved' and public.package_plan_name_ok230('ai_gold') = 'name_reserved', 'the name rule is wrong');
  -- the decision refuses every kind of wrong input
  perform pg_temp.e230b_ok(public.package_plan_check230('business_max', 'business_pro', r_top, top.price, top.storage, top.attach, top.chat, top.pool, top.seats) = 'plan_exists', 'REFUSAL missing: an existing plan name was accepted');
  perform pg_temp.e230b_ok(public.package_plan_check230('business_xdoor', 'platinum', r_top, top.price, top.storage, top.attach, top.chat, top.pool, top.seats) = 'unknown_clone', 'REFUSAL missing: an unknown clone was accepted');
  perform pg_temp.e230b_ok(public.package_plan_check230('business_xdoor', 'business', r_top, top.price, top.storage, top.attach, top.chat, top.pool, top.seats) like 'clone_not_pooled%', 'REFUSAL missing: a per-mailbox clone was accepted');
  perform pg_temp.e230b_ok(public.package_plan_check230('business_xdoor', 'business_premium', r_max, top.price, top.storage, top.attach, top.chat, top.pool, top.seats) = 'rank_taken', 'REFUSAL missing: the rank of Max was accepted without a shift');
  perform pg_temp.e230b_ok(public.package_plan_check230('business_xdoor', 'business_premium', 11, top.price, top.storage, top.attach, top.chat, top.pool, top.seats) = 'rank_out_of_range', 'REFUSAL missing: rank 11 was accepted');
  perform pg_temp.e230b_ok(public.package_plan_check230('business_xdoor', 'business_premium', 0, top.price, top.storage, top.attach, top.chat, top.pool, top.seats, true) = 'rank_against_price', 'REFUSAL missing: rank 0 for the dearest plan was accepted');
  perform pg_temp.e230b_ok(public.package_plan_check230('business_xdoor', 'business_premium', r_top, p_bp, top.storage, top.attach, top.chat, top.pool, top.seats) = 'price_taken', 'REFUSAL missing: the price of Business Pro was accepted');
  perform pg_temp.e230b_ok(public.package_plan_check230('business_xdoor', 'business_premium', 0, top.price, top.storage - 50001, top.attach, top.chat, top.pool, top.seats, true) in ('rank_against_price', 'below_cheaper_package:storage_gb'), 'REFUSAL missing: a storage below a cheaper plan was accepted');
  perform pg_temp.e230b_ok(public.package_plan_ladder230(top.price, 'storage_gb', top.storage - 50001) = 'below_cheaper_package', 'REFUSAL missing: the ladder accepted a storage below the dearest plan for a plan above it');
  perform pg_temp.e230b_ok(public.package_plan_check230('business_xdoor', 'business_premium', 0, top.price, top.storage, top.attach, top.chat, top.pool, 0, true) like 'value_not_positive:seats' or public.package_plan_check230('business_xdoor', 'business_premium', 0, top.price, top.storage, top.attach, top.chat, top.pool, 0, true) = 'rank_against_price', 'REFUSAL missing: zero seats');
  perform pg_temp.e230b_ok(public.package_plan_check230('business_xdoor', 'business_premium', 11, top.price, top.storage, top.attach, top.chat, top.pool, 0) = 'rank_out_of_range', 'the rank is checked before the numbers');
  if r_top <= 10 then
    perform pg_temp.e230b_ok(public.package_plan_check230('business_xdoor', 'business_premium', r_top, top.price, top.storage, top.attach, top.chat, top.pool, 0) = 'value_not_positive:seats', 'REFUSAL missing: zero seats were accepted');
    perform pg_temp.e230b_ok(public.package_plan_check230('business_xdoor', 'business_premium', r_top, top.price, top.storage, top.attach, null, top.pool, top.seats) = 'chat_file_required', 'REFUSAL missing: a clone with an ANEXOChat file accepted a plan without one');
    perform pg_temp.e230b_ok(public.package_plan_check230('business_xdoor', 'business_premium', r_top, p_bp + 0.01, top.storage, top.attach, top.chat, top.pool, top.seats) = 'rank_against_price', 'REFUSAL missing: a top rank for a price just above Business Pro was accepted');
    perform pg_temp.e230b_ok(public.package_plan_check230('business_xdoor', 'business_premium', r_top, top.price, top.storage, top.attach, top.chat, top.pool, top.seats) = 'ok', 'a plan above every plan with higher numbers everywhere should be allowed');
  end if;

  -- DRY RUN writes nothing (a hash of every plan table and the ledger) and names its changes and the code that still names the clone
  select count(*) into lines0 from public.org_system_ledger225;
  h0 := pg_temp.e230b_hash(array['-']);
  hstart := h0;
  select count(*) into lists0 from public.package_closed_lists230('business_premium', 'business_xdoor');
  r := public.package_plan_add230('business_xdoor', 'business_premium', 'Business X', least(r_top, 10), top.price, top.storage, top.attach, top.chat, top.pool, top.seats, 'selftest: dry run of a plan above every plan', false);
  perform pg_temp.e230b_ok((r ->> 'dry_run')::boolean and not (r ->> 'applied')::boolean and pg_temp.e230b_hash(array['-']) = h0 and (select count(*) from public.org_system_ledger225) = lines0, 'the dry run wrote something');
  if r_top <= 10 then
    perform pg_temp.e230b_ok((r ->> 'ok')::boolean and jsonb_array_length(r -> 'changes') >= 8 and jsonb_array_length(r -> 'closed_lists') = lists0, 'the dry run listed too few changes or not the closed lists');
    perform pg_temp.e230b_ok(not exists (select 1 from jsonb_array_elements_text(r -> 'still_names_clone') e where e like 'package\_%230(%'), 'the door lists its own functions as old code');
  end if;
  r := public.package_plan_add230('business_max', 'business_premium', 'Business X', 10, top.price, top.storage, top.attach, top.chat, top.pool, top.seats, 'selftest: an existing plan name', false);
  perform pg_temp.e230b_ok((r ->> 'refused') = 'plan_exists' and not (r ->> 'ok')::boolean, 'the dry run did not report a refusal as data');
  perform pg_temp.e230b_ok(pg_temp.e230b_refused(format($q$select public.package_plan_add230('business_xdoor', 'business_premium', 'Business X', 10, %s, 1, 1, 1, 1, 1, 'short', true)$q$, top.price)), 'REFUSAL missing: a reason of five letters was accepted');
  perform pg_temp.e230b_ok(pg_temp.e230b_refused($q$select public.package_plan_add230('business_max', 'business_premium', 'Business X', 10, 1, 1, 1, 1, 1, 1, 'selftest: an existing plan, applied', true)$q$), 'REFUSAL missing: an existing plan was applied over');
  perform pg_temp.e230b_ok(not has_function_privilege('anon', 'public.package_plan_add230(text,text,text,integer,numeric,numeric,numeric,numeric,numeric,numeric,text,boolean,boolean)', 'execute')
                          and not has_function_privilege('authenticated', 'public.package_plan_add230(text,text,text,integer,numeric,numeric,numeric,numeric,numeric,numeric,text,boolean,boolean)', 'execute')
                          and has_function_privilege('service_role', 'public.package_plan_add230(text,text,text,integer,numeric,numeric,numeric,numeric,numeric,numeric,text,boolean,boolean)', 'execute'), 'a client role can run the door');

  -- before: what the rank list and the file chart look like, so that the rollback can be proven
  rank0 := (select p.prosrc from pg_proc p where p.oid = 'public.plan_rank227(text)'::regprocedure);
  if has_fc then fc0 := (select string_agg(r2.plan || r2.max_file_bytes || '/' || r2.max_users, ',' order by r2.plan) from public.package_file_chart_rows230() r2); end if;
  select count(*) into n from public.package_fact;
  select count(*) into clone_chat from public.chat_phase_entitlements e where e.plan = 'business_premium';
  select jsonb_object_agg(g.plan, g.rank) into ranks0 from public.plan_catalog g;

  -- TEST A: a plan ABOVE every plan, in a sub-block that is rolled back
  if r_top <= 10 then
  begin
    h0 := pg_temp.e230b_hash(array['business_testdoor']);
    r := public.package_plan_add230('Business Testdoor', 'business_premium', 'Business Test', r_top, top.price, top.storage, top.attach, top.chat, top.pool, top.seats, 'selftest: a plan above every plan', true);
    perform pg_temp.e230b_ok((r ->> 'ok')::boolean and (r ->> 'applied')::boolean and (r ->> 'plan') = 'business_testdoor' and (r ->> 'ledger_seq')::bigint > 0, 'the add was not applied');
    perform pg_temp.e230b_ok((select active is false and label = 'Business Test' from public.workspace_plans where id = 'business_testdoor') and (select seat_cap = top.seats from public.package_seat_cap where plan = 'business_testdoor')
                            and (select price_gbp_month = top.price and storage_gb = top.storage and attach_mb = top.attach and chat_file_gb = top.chat and pool_gb = top.pool and not seats_unlimited_card from public.package_fact where plan = 'business_testdoor'), 'the chart rows of the new plan are wrong or the plan is for sale');
    perform pg_temp.e230b_ok((select count(*) from public.package_closed_lists230('business_premium', 'business_testdoor')) = 0
                            and (select count(*) from pg_constraint c where c.connamespace = 'public'::regnamespace and c.contype = 'c' and position('''business_testdoor''::text' in pg_get_constraintdef(c.oid)) > 0) = lists0, 'a closed list was not widened (or too many)');
    perform pg_temp.e230b_ok((select count(*) from public.package_closed_lists_missing230()) = 0, 'a closed list that names four sold plans misses the new plan');
    if has_fc then perform pg_temp.e230b_ok((select max_file_bytes = round(top.chat * 1073741824)::bigint and max_users = top.seats from public.file_chart('business_testdoor')), 'file_chart does not carry the new plan'); end if;
    if has_fpl then
      perform pg_temp.e230b_ok((select max_file_bytes = round(top.chat * 1073741824)::bigint and pool_bytes = top.storage::bigint * 1073741824 from public.file_plan_limits where plan = 'business_testdoor'), 'the file_plan_limits row of the new plan is wrong (the guard order)');
      perform pg_temp.e230b_ok(pg_temp.e230b_refused($q$delete from public.file_plan_limits where plan = 'business_testdoor'$q$), 'REFUSAL missing: the file_plan_limits row of the new plan could be deleted');
    end if;
    perform pg_temp.e230b_ok((select count(*) from public.chat_phase_entitlements where plan = 'business_testdoor') = clone_chat, 'the chat entitlements were not copied row for row');
    perform pg_temp.e230b_ok((select pooled_bytes = top.storage::bigint * 1073741824 from public.storage_plans where plan_id = 'business_testdoor') and pg_temp.e230b_refused($q$delete from public.storage_plans where plan_id = 'business_testdoor'$q$), 'the storage row of the new plan is wrong or can be deleted');
    perform pg_temp.e230b_ok((select rank = r_top and (limits ->> 'users')::int = top.seats and (limits ->> 'storage_gb')::int = top.storage and (limits ->> 'attach_mb')::int = top.attach from public.plan_catalog where plan = 'business_testdoor'), 'the catalog row of the new plan is wrong');
    perform pg_temp.e230b_ok((select count(*) from public.plan_interop where from_plan = 'business_testdoor') = 5 * (select count(*) from public.plan_catalog)
                            and (select count(*) from public.plan_interop where to_plan = 'business_testdoor') = 5 * (select count(*) from public.plan_catalog), 'the interop matrix of the new plan is not complete');
    perform pg_temp.e230b_ok(exists (select 1 from public.chat_plans226 where plan = 'business_testdoor' and retired_at is null) and public.chat_plan_ok226('business_testdoor'), 'the new plan is not on the chat plan list');
    perform pg_temp.e230b_ok(public.plan_rank227('business_testdoor') = n and not exists (select 1 from public.package_fact f where f.plan <> 'business_testdoor' and public.plan_rank227(f.plan) >= n), 'the rank list did not put the dearest plan last');
    perform pg_temp.e230b_ok(public.resolve_plan_pure227(null, 'business_testdoor', null) = 'business_testdoor' and public.resolve_plan_pure227('basic', 'business_testdoor', null) = 'basic', 'the new plan does not resolve to itself');
    perform pg_temp.e230b_ok((select count(*) from public.org_system_ledger225 l where l.kind = 'package.plan.add' and l.subject = 'business_testdoor' and l.payload ->> 'sha256' is not null and l.payload ->> 'sha512' is not null) = 1
                            and coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false), 'the ledger line is missing, has no both hashes or the chain does not verify');
    perform pg_temp.e230b_ok((select count(*) from public.package_plan_rows_missing230()) = 0 and (select count(*) from public.package_plan_drift230()) = 0, 'the census is not empty after the add');
    perform pg_temp.e230b_ok(pg_temp.e230b_hash(array['business_testdoor']) = h0, 'PROPERTY broken: a plan that was not named changed (hash of every plan table)');
    -- the support rule: while enqueue_founder_reply still names plans the door must say so; once section 14 made it read package_support_hours230 it names no plan and must NOT be listed
    perform pg_temp.e230b_ok(to_regprocedure('public.enqueue_founder_reply(uuid,text,text,uuid,timestamptz)') is null
                             or ((select p.prosrc like '%package_support_hours230%' from pg_proc p where p.oid = 'public.enqueue_founder_reply(uuid,text,text,uuid,timestamptz)'::regprocedure)
                                 and not ((r -> 'still_names_clone') ? 'enqueue_founder_reply(uuid,text,text,uuid,timestamp with time zone)'))
                             or (r -> 'still_names_clone') ? 'enqueue_founder_reply(uuid,text,text,uuid,timestamp with time zone)',
                             'the support rule was named wrongly (listed although it reads the support table, or not listed although it still names plans)');
    -- the billing card shows the package its OWN data (only where the live billing function was edited by this file; the test rows need the scratch shape of trial_accounts, else it is skipped with a notice)
    if exists (select 1 from pg_proc p where p.oid = to_regprocedure('public.get_billing_subscription(uuid)') and p.prosrc like '%every package sees its OWN real data%') then
      declare u uuid := gen_random_uuid(); um uuid := gen_random_uuid(); b jsonb; bm jsonb; made boolean := true;
      begin
        perform set_config('request.jwt.claim.role', 'service_role', true);
        perform set_config('request.jwt.claims', '{"role":"service_role"}', true);
        begin
          insert into public.entitlement_state (user_id, plan) values (u, 'business_testdoor'), (um, 'business_max');
          insert into public.trial_accounts (user_id, plan) values (u, 'business_testdoor'), (um, 'business_max');
        exception when others then
          made := false;
          raise notice 'E230 selftest (add): the billing display test is skipped here (the test rows do not fit this shape of trial_accounts or entitlement_state)';
        end;
        if made then
          b := public.get_billing_subscription(u);
          bm := public.get_billing_subscription(um);
          perform pg_temp.e230b_ok(b ->> 'display_name' = 'Business Test' and (b ->> 'price_per_seat')::numeric = top.price and (b ->> 'user_cap')::int = top.seats and (b ->> 'storage_pooled_gb')::int = top.storage
                                  and b ->> 'state' = 'active' and b ->> 'kind' = 'business', 'the billing card of the new plan does not show its own name, price, users, storage and state: ' || b::text);
          perform pg_temp.e230b_ok(bm ->> 'display_name' = 'Business Max' and (bm ->> 'price_per_seat')::numeric = (select price_gbp_month from public.package_fact where plan = 'business_max')
                                  and bm -> 'user_cap' = 'null'::jsonb and (bm ->> 'seats')::int = 0 and (bm ->> 'storage_pooled_gb')::int = (select storage_gb from public.package_fact where plan = 'business_max')
                                  and bm ->> 'state' = 'active', 'the billing card of Business Max still shows another package (or a seat count on an unlimited card): ' || bm::text);
        end if;
      end;
    end if;
    -- E230 raises the seats of the NEW plan through file_chart (a fixed list of eight names could not find its row) ...
    r := public.package_limit_set230('business_testdoor', 'seats', top.seats + 1000, 'selftest: the seats of the new plan raised through E230', true);
    perform pg_temp.e230b_ok((r ->> 'ok')::boolean and (select seat_cap = top.seats + 1000 from public.package_seat_cap where plan = 'business_testdoor'), 'E230 could not raise the seats of the new plan');
    if has_fc then perform pg_temp.e230b_ok((select max_users = top.seats + 1000 from public.file_chart('business_testdoor')), 'the seat raise of the new plan did not reach file_chart'); end if;
    -- ... and a file_chart rebuild for ANOTHER plan keeps the row of the new plan (a fixed list would drop it)
    r := public.package_limit_set230('business_max', 'seats', (select seat_cap + 1 from public.package_seat_cap where plan = 'business_max'), 'selftest: Max seats plus one, a rebuild of file_chart', true);
    perform pg_temp.e230b_ok((r ->> 'ok')::boolean, 'E230 failed for Max after a plan was added');
    if has_fc then perform pg_temp.e230b_ok((select max_users = top.seats + 1000 from public.file_chart('business_testdoor')), 'the E230 rebuild for Max dropped or changed the file_chart row of the new plan'); end if;
    -- the old fixed body is refused by the DDL guard (needs the owner right to create event triggers)
    if exists (select 1 from pg_event_trigger where evtname = 'package_plan_guard230') then
      perform pg_temp.e230b_ok(pg_temp.e230b_refused($q$create or replace function public.package_file_chart_rows230() returns table (plan text, max_file_bytes bigint, max_users integer) language sql as 'select ''x''::text, 1::bigint, 1' $q$), 'REFUSAL missing: an old fixed-list body of package_file_chart_rows230 was accepted');
      perform pg_temp.e230b_ok(pg_temp.e230b_refused($q$create or replace function public.plan_data_guard228() returns trigger language plpgsql as 'begin return old; end' $q$), 'REFUSAL missing: an old fixed-list body of plan_data_guard228 was accepted');
    end if;
    raise exception 'E230 selftest (add) block A done' using errcode = 'P0E3B';
  exception when sqlstate 'P0E3B' then
    null;     -- everything above is rolled back
  end;
  end if;
  perform pg_temp.e230b_ok((select count(*) from public.package_fact) = n and (select count(*) from public.org_system_ledger225) = lines0 and pg_temp.e230b_hash(array['-']) = hstart
                          and (select p.prosrc from pg_proc p where p.oid = 'public.plan_rank227(text)'::regprocedure) = rank0, 'the rolled-back block A left a trace');

  -- TEST B: a plan BETWEEN Business Pro and the next dearer plan, with the shift (every rank above it moves one up)
  if up.price is not null and mid_price > lo.price and mid_price < up.price and not exists (select 1 from public.package_fact f where f.price_gbp_month = mid_price)
     and (select max(g.rank) from public.plan_catalog g) < 10 then
  begin
    h0 := pg_temp.e230b_hash(array['business_middoor']);
    r := public.package_plan_add230('business_middoor', 'business_premium', 'Business Mid', r_bp + 1, mid_price, floor((lo.storage + up.storage) / 2.0)::numeric, floor((lo.attach + up.attach) / 2.0)::numeric, round((lo.chat + up.chat) / 2, 2),
                                    floor((lo.pool + up.pool) / 2.0)::numeric, floor((lo.seats + up.seats) / 2.0)::numeric, 'selftest: a plan between Business Pro and the next dearer plan', true, true);
    perform pg_temp.e230b_ok((r ->> 'ok')::boolean and (r ->> 'applied')::boolean, 'the shifted add was not applied');
    select count(*) into wrong from public.plan_catalog g where g.plan <> 'business_middoor'
       and g.rank <> (ranks0 ->> g.plan)::int + case when (ranks0 ->> g.plan)::int >= r_bp + 1 then 1 else 0 end;
    perform pg_temp.e230b_ok(wrong = 0 and (select rank from public.plan_catalog where plan = 'business_middoor') = r_bp + 1, 'the ranks above the new plan did not move by exactly one (or a rank below moved)');
    -- PROPERTY over every pair of sold plans: price order = plan_rank227 order = catalog rank order
    select count(*) into wrong from public.package_fact a join public.package_fact b on a.price_gbp_month < b.price_gbp_month
      join public.plan_catalog ca on ca.plan = a.plan join public.plan_catalog cb on cb.plan = b.plan
     where public.plan_rank227(a.plan) >= public.plan_rank227(b.plan) or ca.rank >= cb.rank;
    perform pg_temp.e230b_ok(wrong = 0, 'PROPERTY broken: the price order, the rank list and the catalog rank disagree for a pair of plans');
    perform pg_temp.e230b_ok(public.plan_rank227('business_middoor') = public.plan_rank227('business_pro') + 1, 'the rank list did not place the new plan right after Business Pro');
    perform pg_temp.e230b_ok((select count(*) from public.package_plan_rows_missing230()) = 0 and pg_temp.e230b_hash(array['business_middoor']) is not null, 'the census has lines after the shifted add');
    perform pg_temp.e230b_ok(public.resolve_plan_pure227(null, 'business_middoor', null) = 'business_middoor' and public.resolve_plan_pure227(null, 'business_middoor', 'ai_executive') = 'business_middoor', 'a plan between two others does not resolve to itself');
    raise exception 'E230 selftest (add) block B done' using errcode = 'P0E3B';
  exception when sqlstate 'P0E3B' then
    null;
  end;
  end if;
  select count(*) into lines1 from public.org_system_ledger225;
  perform pg_temp.e230b_ok(lines1 = lines0 and pg_temp.e230b_hash(array['-']) = hstart and (select count(*) from public.package_fact) = n
                          and (select jsonb_object_agg(g.plan, g.rank) from public.plan_catalog g) = ranks0
                          and (select p.prosrc from pg_proc p where p.oid = 'public.plan_rank227(text)'::regprocedure) = rank0, 'the rolled-back selftest left a trace');
  if has_fc then
    perform pg_temp.e230b_ok((select string_agg(r2.plan || r2.max_file_bytes || '/' || r2.max_users, ',' order by r2.plan) from public.package_file_chart_rows230() r2) = fc0, 'file_chart is not as it was after the rollback');
  end if;
  -- PARITY of the generated rank list with the list that is there now (for every plan of the chart, and -1 for anything else), proved by running the rebuild itself in a rolled-back block
  begin
    select count(*) into wrong from public.package_fact f where public.plan_rank227(f.plan) is distinct from (select x.rn from (select g.plan, row_number() over (order by g.price_gbp_month, g.plan) - 1 as rn from public.package_fact g) x where x.plan = f.plan);
    perform pg_temp.e230b_ok(wrong = 0, 'PARITY: the rank list that is there now is not the price order of the chart');
    perform public.package_rank_rebuild230();
    perform pg_temp.e230b_ok((select p.prosrc from pg_proc p where p.oid = 'public.plan_rank227(text)'::regprocedure) <> '' and public.plan_rank227('basic') = 0
                            and public.plan_rank227('free') = -1 and public.plan_rank227('') = -1 and public.plan_rank227(null) = -1
                            and not exists (select 1 from public.package_fact a join public.package_fact b on a.price_gbp_month < b.price_gbp_month where public.plan_rank227(a.plan) >= public.plan_rank227(b.plan)),
                            'PARITY: the rebuilt rank list is not the price order');
    raise exception 'E230 selftest (add) parity done' using errcode = 'P0E3B';
  exception when sqlstate 'P0E3B' then
    null;
  end;
  select last_value into n from pg_temp.e230b_facts;
  if n < 30 then
    raise exception 'E230 selftest (add): only % facts were asserted, at least 30 are needed', n;
  end if;
  raise notice 'E230 selftest (add): % facts passed', n;
end
$selftest$;
