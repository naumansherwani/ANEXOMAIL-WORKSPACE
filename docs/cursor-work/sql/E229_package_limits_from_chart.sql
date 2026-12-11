
-- E229 (phase BL-AWAM-ORG, SIDE: AWAM main line, his 12 Dec 2026 01:18 words in capitals: EVERY PACKAGE'S LIMIT IS DEFINED IN THE USER/AWAM BLUEPRINT, READ IT IN DETAIL, WRITE THE WORLD'S ADVANCED SQL, KEEP THE WRITTEN CODES INTACT, CONTINUE).
-- =================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: docs/claude/AWAM-PACKAGES-PROPOSAL-07NOV.md (the chart and his decisions A to G, G3 "the limits for Premium and Max STAND", G4, G5), E201_awam_package_caps_final.sql (package_fact = his chart as data, package_seat_cap, file_chart, pool levels),
--   E100_plan_interop_matrix.sql (plan_catalog, plan_interop 6x6x5, plan_interop_gate_map, plan_interop_audit with the ladder and the complete-matrix rules, CHECK_E100), sql/phase48_storage_quota.sql (storage_plans), the live snapshot (file_plan_limits columns),
--   E227 (resolve_plan, storage_plans rows and walls), E228 (plan data rows, walls, census), docs/claude/AWAM-MAX-TABLE-11DEC.md (rows A1.4 to A1.8) and AWAM-PEOPLE-DOMAIN-PHASES-11DEC.md section 9.
-- E-SERIES-READ: E228 (the generic wall functions and the transition-table ledger), E227 (pure helper, parity over every old combination, drift census demanded empty, reverse test), E226 (data not code), E225 (org_ledger_append225, double chain),
--   E201 (package_fact as the ONE source of the chart, file_chart, package_seat_cap, the starred list), E100 (plan_catalog ladder, complete-matrix audit, gate map), E223 (event-trigger guard, dry-run), E219 and E220 (the plan lists that already accept both plans).
-- ADVANCE-RESEARCH: [BL-AWAM-ORG] docs/claude/AWAM-ORG-FEATURE-CHECKLIST-11DEC.md (ORG-94 to ORG-98). One source of truth for every package number (his 24 Nov order: every word of the awam blueprint points must be in the SQL): package_fact IS the chart; every table that enforces a number
--   must carry the chart's number for the plan, and a number that differs must be visible by a query. WEB SEARCH 12 Dec 2026 (result list only, nothing quoted): PostgreSQL immutable SQL functions with VALUES lists and generated comparison reports; the single-source-of-truth drift report is the repo's own idea (E222, E227, E228).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E229.sql
-- E229 (12 Dec 2026): the chart numbers of Business Premium and Business Max (storage, attachment, ANEXOChat file, monthly pool, seats, unlimited mailboxes) are the numbers the gates enforce, taken from package_fact; the interop matrix is complete for both plans.
--
-- FOUND (read in the repo and the live schema, 12 Dec 01:2x): E227 and E228 gave Premium and Max ROWS in the plan tables, but those rows are copies of Business Pro (placeholders): storage 1 TiB pooled instead of 70 TB and 250 TB, a file limit of 1.5 GB instead of 4 GB and 10 GB,
--   NO monthly transfer pool, and max_users 570 copied from Business Pro (a hidden cap of 570 users on a plan whose chart says 7,000 and 125,000). file_chart does not know Max at all. plan_catalog (the registry the interop gate reads) has NO row for either plan,
--   so a Max sender is clamped to the BASIC limits (25 MB attachment, 0 GB ANEXOChat file, 5 users) at the interop gate, and plan_interop_audit would list a missing matrix the moment a row is added.
-- WHAT THIS FILE DOES (additive, IDEMPOTENT; only a row that is still a placeholder is changed, a row with his own numbers is never overwritten and is reported instead; no row of any other plan is touched, proved by a hash before and after):
--   1) plan_chart229(plan): the chart of ONE plan read from package_fact and package_seat_cap (the single source), service role only.
--   2) file_chart: the SAME function as E201 plus one row for business_max (10 GiB file, 125,000 users); parity proved against a copy of the old rows; a guard refuses a body without business_max. Skipped with a notice if phase61 (file_chart) is not installed.
--   3) file_plan_limits and storage_plans: the placeholder rows of Premium and Max get the chart numbers (GiB: storage and pool, ANEXOChat file, monthly transfer pool, seats; mailboxes unlimited because the company creates them, his G3 and G4).
--   4) plan_catalog: rows for business_premium (rank 6) and business_max (rank 7) whose limits come from the chart (Max has no users key: unlimited card, the strict cap lives in package_seat_cap); wall triggers as E228.
--   5) plan_interop: the 5-action matrix is completed for every plan of plan_catalog (cell completeness is what plan_interop_audit demands); a ledger line per batch.
--   6) package_limit_report229(): every package, every limit, the chart number next to the number that is enforced, with a status; package_limit_drift229(): the rows of Premium and Max that differ, demanded EMPTY by CHECK_E229 on the live data.
--   7) DDL guard and SELFTEST (asserted facts, parity, other-plans-untouched hash, refusals, a rolled-back write).
-- DECISION LEFT TO HIM (written, not guessed): E100 has the ANEXOChat file ladder Business Pro 5 GB and Enterprise 7 GB (locked, 26 Oct), the chart has Business Pro 1.5 GB and Premium 4 GB (and file_chart enforces the chart). A Premium cap of 4 in plan_catalog would break the E100 ladder rule,
--   so plan_catalog carries NO chat_file_gb for Premium (no cap in the interop registry); the file limit is enforced through file_plan_limits and file_chart. Bug list O-30.
-- HOW TO UNDO ON PURPOSE: disable the event triggers plan_limits_guard229 and plan_limits_guard229_drop; the ledger keeps what was there.
-- Needs E225, E227, E228 and E201 (the file stops with a plain line when one is missing).
set search_path = public, extensions;

do $needs$
begin
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null or to_regprocedure('public.org_ledger_verify225()') is null then
    raise exception 'E229 needs E225 first (the governance ledger): run the SQL line again, it runs the files in number order';
  end if;
  if to_regprocedure('public.plan_rank227(text)') is null or to_regprocedure('public.plan_data_census228()') is null then
    raise exception 'E229 needs E227 and E228 first: run the SQL line again, it runs the files in number order';
  end if;
  if to_regclass('public.package_fact') is null or to_regclass('public.package_seat_cap') is null then
    raise exception 'E229 needs E201 first (package_fact, package_seat_cap): run the SQL line again, it runs the files in number order';
  end if;
  if to_regclass('public.plan_catalog') is null or to_regclass('public.plan_interop') is null then
    raise exception 'E229 needs E100 first (plan_catalog, plan_interop): run the SQL line again, it runs the files in number order';
  end if;
end
$needs$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. the chart of one plan, read from the ONE source
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.plan_chart229(_plan text)
returns table (plan text, seats integer, seats_unlimited boolean, storage_gb integer, attach_mb integer, chat_file_gb numeric, pool_gb integer, mailboxes_unlimited boolean)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select f.plan, c.seat_cap, f.seats_unlimited_card, f.storage_gb, f.attach_mb, f.chat_file_gb, f.pool_gb, f.own_domain_mailboxes
  from public.package_fact f
  join public.package_seat_cap c on c.plan = f.plan
  where f.plan = public.plan_norm227(_plan);
$$;
revoke all on function public.plan_chart229(text) from public, anon, authenticated;
grant execute on function public.plan_chart229(text) to service_role;

-- what a table enforces for one plan and one key (read only; used by the apply step and by the report)
create or replace function public.plan_applied229(_src text, _plan text, _key text)
returns numeric
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare v numeric; gib constant numeric := 1073741824;
begin
  if _src = 'plan_catalog' then
    select (c.limits ->> _key)::numeric into v from public.plan_catalog c where c.plan = _plan;
  elsif _src = 'storage_plans' and to_regclass('public.storage_plans') is not null then
    select round(coalesce(s.pooled_bytes, s.per_mailbox_bytes * greatest(coalesce(s.mailbox_limit, 1), 1)) / gib) into v from public.storage_plans s where s.plan_id = _plan;
  elsif _src = 'file_plan_limits' and to_regclass('public.file_plan_limits') is not null then
    if _key = 'chat_file_gb' then select round(f.max_file_bytes / gib, 2) into v from public.file_plan_limits f where f.plan = _plan;
    elsif _key = 'storage_gb' then select round(f.pool_bytes / gib) into v from public.file_plan_limits f where f.plan = _plan;
    elsif _key = 'pool_gb' then select round(f.monthly_transfer_bytes / gib) into v from public.file_plan_limits f where f.plan = _plan;
    elsif _key = 'users' and exists (select 1 from pg_attribute a where a.attrelid = 'public.file_plan_limits'::regclass and a.attname = 'max_users' and not a.attisdropped) then
      execute 'select max_users::numeric from public.file_plan_limits where plan = $1' into v using _plan;
    end if;
  elsif _src = 'file_chart' and to_regprocedure('public.file_chart(text)') is not null then
    if _key = 'chat_file_gb' then execute 'select round(max_file_bytes / $2, 2) from public.file_chart($1)' into v using _plan, gib;
    elsif _key = 'users' then execute 'select max_users::numeric from public.file_chart($1)' into v using _plan;
    end if;
  end if;
  return v;
end;
$$;
revoke all on function public.plan_applied229(text, text, text) from public, anon, authenticated;
grant execute on function public.plan_applied229(text, text, text) to service_role;


-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. file_chart: the E201 rows exactly, plus business_max
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $fc$
declare fn regprocedure := to_regprocedure('public.file_chart(text)'); src text;
begin
  if fn is null then
    raise notice 'E229: file_chart does not exist here (phase61 is not installed); the file chart row of Max is skipped';
    return;
  end if;
  select p.prosrc into src from pg_proc p where p.oid = fn;
  if src like '%business_max%' then
    raise notice 'E229: file_chart already knows business_max (idempotent: nothing to do)';
    return;
  end if;
  if src not like '%business_premium%' or src not like '%4294967296%' then
    raise notice 'E229: the live file_chart is not the E201 text this file expects; the Max row is skipped, send the function text to Claude';
    return;
  end if;
  execute $fn$
    create or replace function public.file_chart(p_plan text) returns table (max_file_bytes bigint, max_users integer)
    language sql immutable parallel safe set search_path = pg_catalog, public as $b$
      select v.f, v.u from (values
        ('business',         524288000::bigint,  60),
        ('ai_pro',           524288000::bigint,  20),
        ('business_pro',     1610612736::bigint, 570),
        ('ai_business',      1610612736::bigint, 570),
        ('business_premium', 4294967296::bigint, 7000),
        ('business_max',     10737418240::bigint, 125000),
        ('enterprise',       4294967296::bigint, 21000),
        ('ai_executive',     4294967296::bigint, 21000)
      ) as v(p, f, u) where v.p = lower(coalesce(p_plan, ''))
    $b$
  $fn$;
  perform public.org_ledger_append225('plan.function', 'file_chart', jsonb_build_object('op', 'widen', 'row', 'business_max',
    'sha256', (select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex') from pg_proc p where p.oid = fn),
    'sha512', (select encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') from pg_proc p where p.oid = fn)));
end
$fc$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. the placeholder rows of Premium and Max get the chart numbers (file_plan_limits, storage_plans); no other plan is touched (a hash before and after proves it)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $apply$
declare
  p text; ch record; gib constant bigint := 1073741824; h_before text; h_after text; sets text[]; col text; vals jsonb; n int;
  guarded boolean; has_users boolean; bp_pool bigint; bp_file bigint; bp_month bigint; fc_file bigint; fc_users integer; new_file bigint;
begin
  -- file_plan_limits
  if to_regclass('public.file_plan_limits') is not null and exists (select 1 from public.file_plan_limits where plan = 'business_pro') then
    select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.plan), '')) into h_before from public.file_plan_limits t where t.plan <> all (array['business_premium', 'business_max']);
    foreach p in array array['business_premium', 'business_max'] loop
      select * into ch from public.plan_chart229(p);
      continue when ch.plan is null;
      -- phase61 (the live ANEXOChat file engine) put a guard trigger on this table: a row of a plan that file_chart() knows must carry exactly the chart's file size and
      -- user cap, the workspace-wide monthly limit must stay NULL (the quota is PER USER: per_user_monthly_bytes is generated), and three columns are GENERATED.
      -- So every change below is column by column, only where the column is still the Business Pro placeholder, and never touches a generated column or the monthly limit under the guard.
      guarded := exists (select 1 from pg_trigger g where g.tgrelid = 'public.file_plan_limits'::regclass and g.tgname = 'file_plan_limits_chart' and not g.tgisinternal);
      has_users := exists (select 1 from pg_attribute a where a.attrelid = 'public.file_plan_limits'::regclass and a.attname = 'max_users' and not a.attisdropped);
      select b.pool_bytes, b.max_file_bytes, b.monthly_transfer_bytes into bp_pool, bp_file, bp_month from public.file_plan_limits b where b.plan = 'business_pro';
      -- (a) the ANEXOChat file size and the seats, together (the guard compares both with file_chart); only while the file size is still Business Pro's
      if ch.chat_file_gb is not null then
        new_file := round(ch.chat_file_gb * gib)::bigint;
        fc_file := null; fc_users := null;
        if to_regprocedure('public.file_chart(text)') is not null then
          execute 'select max_file_bytes, max_users from public.file_chart($1)' into fc_file, fc_users using p;
        end if;
        if guarded and fc_file is not null and (fc_file <> new_file or fc_users is distinct from ch.seats) then
          raise notice 'E229: file_chart says % bytes and % users for %, the chart says % and %; the phase61 guard would refuse the row, so it is left as it is (drift report)', fc_file, fc_users, p, new_file, ch.seats;
        elsif has_users then
          update public.file_plan_limits t set max_file_bytes = new_file, max_users = ch.seats
           where t.plan = p and t.max_file_bytes is not distinct from bp_file and (t.max_file_bytes <> new_file or t.max_users is distinct from ch.seats);
        else
          update public.file_plan_limits t set max_file_bytes = new_file where t.plan = p and t.max_file_bytes is not distinct from bp_file and t.max_file_bytes <> new_file;
        end if;
      end if;
      -- (b) storage (AFTER the file size and the seats: once file_chart knows the plan the guard checks EVERY update of the row, so the file size and the user cap must be right first): the pool column is a placeholder while it still equals Business Pro's pool
      update public.file_plan_limits t set pool_bytes = ch.storage_gb::bigint * gib
       where t.plan = p and t.pool_bytes is not distinct from bp_pool and t.pool_bytes <> ch.storage_gb::bigint * gib;
      -- (c) only a database WITHOUT the phase61 guard keeps the monthly outbound pool in this table; under the guard the pool is metered per user (package_fact.pool_gb is the company number)
      if not guarded then
        update public.file_plan_limits t set transfer_unlimited = false, monthly_transfer_bytes = ch.pool_gb::bigint * gib
         where t.plan = p and t.monthly_transfer_bytes is not distinct from bp_month and t.monthly_transfer_bytes is distinct from ch.pool_gb::bigint * gib;
      end if;
      if public.plan_applied229('file_plan_limits', p, 'storage_gb') is distinct from ch.storage_gb::numeric then
        raise notice 'E229: the file_plan_limits pool of % is not the Business Pro placeholder any more (his own number?), it is left as it is and reported by the drift report', p;
      end if;
    end loop;
    select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.plan), '')) into h_after from public.file_plan_limits t where t.plan <> all (array['business_premium', 'business_max']);
    if h_before is distinct from h_after then
      raise exception 'E229: the rows of other plans in file_plan_limits changed; the proof failed, nothing is kept';
    end if;
  end if;

  -- storage_plans (mailboxes stay unlimited: the company creates them for its users)
  if to_regclass('public.storage_plans') is not null and exists (select 1 from public.storage_plans where plan_id = 'business_pro') then
    select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.plan_id), '')) into h_before from public.storage_plans t where t.plan_id <> all (array['business_premium', 'business_max']);
    foreach p in array array['business_premium', 'business_max'] loop
      select * into ch from public.plan_chart229(p);
      continue when ch.plan is null;
      update public.storage_plans t set pooled_bytes = ch.storage_gb::bigint * gib, per_mailbox_bytes = null, mailbox_limit = null
       where t.plan_id = p
         and exists (select 1 from public.storage_plans b where b.plan_id = 'business_pro'
                       and (b.per_mailbox_bytes, b.mailbox_limit, b.pooled_bytes, b.max_send_bytes) is not distinct from (t.per_mailbox_bytes, t.mailbox_limit, t.pooled_bytes, t.max_send_bytes));
      get diagnostics n = row_count;
      if n = 0 and not exists (select 1 from public.storage_plans t where t.plan_id = p and t.pooled_bytes = ch.storage_gb::bigint * gib) then
        raise notice 'E229: the storage_plans row of % is not the Business Pro copy any more (his own numbers?), it is left as it is and reported by the drift report', p;
      end if;
    end loop;
    select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.plan_id), '')) into h_after from public.storage_plans t where t.plan_id <> all (array['business_premium', 'business_max']);
    if h_before is distinct from h_after then
      raise exception 'E229: the rows of other plans in storage_plans changed; the proof failed, nothing is kept';
    end if;
  end if;
end
$apply$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. plan_catalog (the registry the interop gate reads): rows for both plans from the chart, walls as E228
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $cat$
declare p text; ch record; lim jsonb; h_before text; h_after text;
begin
  select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.plan), '')) into h_before from public.plan_catalog t where t.plan <> all (array['business_premium', 'business_max']);
  foreach p in array array['business_premium', 'business_max'] loop
    select * into ch from public.plan_chart229(p);
    continue when ch.plan is null;
    lim := jsonb_build_object('storage_gb', ch.storage_gb, 'attach_mb', ch.attach_mb);
    if not ch.seats_unlimited then lim := lim || jsonb_build_object('users', ch.seats); end if;                 -- Max: unlimited card, the strict cap lives in package_seat_cap
    if p = 'business_max' then lim := lim || jsonb_build_object('chat_file_gb', trunc(ch.chat_file_gb)::integer); end if;   -- Premium: no key (E100 ladder, see the header)
    insert into public.plan_catalog (plan, rank, label, limits, source)
      values (p, case p when 'business_premium' then 6 else 7 end, case p when 'business_premium' then 'Business Premium' else 'Business Max' end, lim, 'package_fact (E201) through E229')
      on conflict (plan) do nothing;
  end loop;
  select md5(coalesce(string_agg(to_jsonb(t)::text, ',' order by t.plan), '')) into h_after from public.plan_catalog t where t.plan <> all (array['business_premium', 'business_max']);
  if h_before is distinct from h_after then
    raise exception 'E229: the rows of other plans in plan_catalog changed; the proof failed, nothing is kept';
  end if;

  drop trigger if exists plan_catalog_ledger_ins228 on public.plan_catalog;
  create trigger plan_catalog_ledger_ins228 after insert on public.plan_catalog referencing new table as nt for each statement execute function public.plan_data_ledger_ins228();
  drop trigger if exists plan_catalog_ledger_upd228 on public.plan_catalog;
  create trigger plan_catalog_ledger_upd228 after update on public.plan_catalog referencing old table as ot new table as nt for each statement execute function public.plan_data_ledger_upd228();
  drop trigger if exists plan_catalog_guard228 on public.plan_catalog;
  create trigger plan_catalog_guard228 before delete on public.plan_catalog for each row execute function public.plan_data_guard228();
  drop trigger if exists plan_catalog_trunc228 on public.plan_catalog;
  create trigger plan_catalog_trunc228 before truncate on public.plan_catalog for each statement execute function public.plan_data_guard228();
  alter table public.plan_catalog enable always trigger plan_catalog_ledger_ins228;
  alter table public.plan_catalog enable always trigger plan_catalog_ledger_upd228;
  alter table public.plan_catalog enable always trigger plan_catalog_guard228;
  alter table public.plan_catalog enable always trigger plan_catalog_trunc228;
end
$cat$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. plan_interop: the matrix is complete for every plan of plan_catalog (plan_interop_audit demands exactly that)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.plan_interop_ledger_ins229() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare n bigint; plans jsonb; dg text;
begin
  select count(*), coalesce(jsonb_agg(distinct x.from_plan), '[]'::jsonb), encode(sha512(convert_to(coalesce(string_agg(x.from_plan || '>' || x.to_plan || ':' || x.action, ',' order by x.from_plan, x.to_plan, x.action), ''), 'UTF8')), 'hex')
    into n, plans, dg from nt x;
  if n > 0 then
    perform public.org_ledger_append225('plan.data', 'plan_interop', jsonb_build_object('op', 'add', 'rows', n, 'from_plans', plans, 'sha512', dg));
  end if;
  return null;
end;
$$;
revoke all on function public.plan_interop_ledger_ins229() from public, anon, authenticated;

do $mx$
declare before_n bigint; after_n bigint;
begin
  drop trigger if exists plan_interop_ledger_ins229 on public.plan_interop;
  create trigger plan_interop_ledger_ins229 after insert on public.plan_interop referencing new table as nt for each statement execute function public.plan_interop_ledger_ins229();
  alter table public.plan_interop enable always trigger plan_interop_ledger_ins229;
  select count(*) into before_n from public.plan_interop;
  insert into public.plan_interop (from_plan, to_plan, action, allowed, gate, note)
    select f.plan, t.plan, a.act, true, 'own_plan_feature', 'contact open between every plan; the limit is only the sender''s own plan (E229 completes the matrix for the contract plans)'
    from public.plan_catalog f cross join public.plan_catalog t cross join unnest(array['mail', 'invite', 'booking', 'share_thread', 'chat']) a(act)
    where not exists (select 1 from public.plan_interop i where i.from_plan = f.plan and i.to_plan = t.plan and i.action = a.act)
    on conflict (from_plan, to_plan, action) do nothing;
  select count(*) into after_n from public.plan_interop;
  if after_n < before_n then raise exception 'E229: the interop matrix lost rows; nothing is kept'; end if;
end
$mx$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. the report: every package, every limit, the chart next to what is enforced
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_limit_report229()
returns table (plan text, limit_key text, enforced_in text, chart numeric, applied numeric, status text)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
  return query
  with chart as (
    select c.plan, c.seats, c.seats_unlimited, c.storage_gb, c.attach_mb, c.chat_file_gb, c.pool_gb
    from public.package_fact f cross join lateral public.plan_chart229(f.plan) c
  ),
  want (src, k) as (values
    ('plan_catalog', 'users'), ('plan_catalog', 'storage_gb'), ('plan_catalog', 'attach_mb'), ('plan_catalog', 'chat_file_gb'),
    ('storage_plans', 'storage_gb'),
    ('file_plan_limits', 'storage_gb'), ('file_plan_limits', 'chat_file_gb'), ('file_plan_limits', 'pool_gb'), ('file_plan_limits', 'users'),
    ('file_chart', 'chat_file_gb'), ('file_chart', 'users')),
  rows_ as (
    select c.plan, w.k, w.src,
           case w.k when 'users' then case when c.seats_unlimited and w.src <> 'plan_catalog' then c.seats::numeric when c.seats_unlimited then null else c.seats::numeric end
                    when 'storage_gb' then c.storage_gb::numeric when 'attach_mb' then c.attach_mb::numeric
                    when 'chat_file_gb' then c.chat_file_gb when 'pool_gb' then c.pool_gb::numeric end as chart_v,
           public.plan_applied229(w.src, c.plan, w.k) as applied_v
    from chart c cross join want w
  )
  select r.plan, r.k, r.src, r.chart_v, r.applied_v,
         case when r.chart_v is null and coalesce(r.applied_v, 0) = 0 then 'match'          -- the chart does not include it and nothing is enforced (0 or no key)
              when r.chart_v is null then 'differs'
              when r.applied_v is null then 'not_set'
              when abs(r.applied_v - r.chart_v) <= greatest(0.02, r.chart_v * 0.0005) then 'match'     -- the chart says MB or GB, the tables hold bytes: 500 MB = 0.49 GiB is the same number
              else 'differs' end
  from rows_ r
  -- not compared on purpose: the Premium ANEXOChat file in plan_catalog (E100 ladder, header), and sources a plan does not have a row in is reported as not_set
  where not (r.plan = 'business_premium' and r.src = 'plan_catalog' and r.k = 'chat_file_gb')
    and not (r.src = 'file_chart' and r.plan in ('basic', 'pro'))
    and not (r.src = 'file_plan_limits' and r.k = 'pool_gb' and exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.file_plan_limits') and g.tgname = 'file_plan_limits_chart' and not g.tgisinternal))   -- phase61: the pool is metered per user, not stored here
    and not (r.src = 'plan_catalog' and r.k = 'users' and r.chart_v is null and r.applied_v is null)
  order by r.plan, r.src, r.k;
end;
$$;
revoke all on function public.package_limit_report229() from public, anon, authenticated;
grant execute on function public.package_limit_report229() to service_role;

create or replace function public.package_limit_drift229()
returns table (plan text, limit_key text, enforced_in text, chart numeric, applied numeric, status text)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select r.plan, r.limit_key, r.enforced_in, r.chart, r.applied, r.status
  from public.package_limit_report229() r
  where r.plan in ('business_premium', 'business_max') and r.status <> 'match'
    and (r.enforced_in <> 'file_chart' or to_regprocedure('public.file_chart(text)') is not null)
    and (r.enforced_in <> 'file_plan_limits' or to_regclass('public.file_plan_limits') is not null)
    and (r.enforced_in <> 'storage_plans' or to_regclass('public.storage_plans') is not null);
$$;
revoke all on function public.package_limit_drift229() from public, anon, authenticated;
grant execute on function public.package_limit_drift229() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. the DDL guard
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.plan_limits_guard229_ddl() returns event_trigger
language plpgsql set search_path = public, pg_temp as $$
declare r record; pr record; ok int;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if r.object_type = 'function' and (r.object_identity like 'public.plan_chart229(%' or r.object_identity like 'public.package_limit_report229(%'
                                         or r.object_identity like 'public.package_limit_drift229(%' or r.object_identity like 'public.plan_applied229(%' or r.object_identity like 'public.file_chart(%') then
        raise exception 'E229 guard: % may not be dropped (the plan limits read it); disable the event trigger plan_limits_guard229 on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
  else
    for r in select objid, object_type from pg_event_trigger_ddl_commands() where object_type in ('function', 'table') loop
      if r.object_type = 'function' then
        select p.proname, p.prosrc, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
        if pr.nspname = 'public' and pr.proname = 'file_chart' and (pr.prosrc not like '%business_max%' or pr.prosrc not like '%business_premium%') then
          raise exception 'E229 guard: public.file_chart must keep business_premium and business_max (an old chart would take the 10 GB file and the 125,000 users away from Max)' using errcode = '42501';
        end if;
      elsif r.objid = 'public.plan_catalog'::regclass::oid then
        select count(*) into ok from pg_trigger g where g.tgrelid = r.objid and g.tgname in ('plan_catalog_ledger_ins228', 'plan_catalog_ledger_upd228', 'plan_catalog_guard228', 'plan_catalog_trunc228') and g.tgenabled in ('A', 'O');
        if ok <> 4 then
          raise exception 'E229 guard: the four wall triggers of plan_catalog must stay enabled; disable the event trigger plan_limits_guard229 on purpose first' using errcode = '42501';
        end if;
      elsif r.objid = 'public.plan_interop'::regclass::oid then
        select count(*) into ok from pg_trigger g where g.tgrelid = r.objid and g.tgname = 'plan_interop_ledger_ins229' and g.tgenabled in ('A', 'O');
        if ok <> 1 then
          raise exception 'E229 guard: the ledger trigger of plan_interop must stay enabled; disable the event trigger plan_limits_guard229 on purpose first' using errcode = '42501';
        end if;
      end if;
    end loop;
  end if;
end;
$$;
revoke all on function public.plan_limits_guard229_ddl() from public, anon, authenticated;

do $guard$
begin
  begin
    drop event trigger if exists plan_limits_guard229;
    create event trigger plan_limits_guard229 on ddl_command_end when tag in ('CREATE FUNCTION', 'ALTER FUNCTION', 'ALTER TABLE') execute function public.plan_limits_guard229_ddl();
    drop event trigger if exists plan_limits_guard229_drop;
    create event trigger plan_limits_guard229_drop on sql_drop execute function public.plan_limits_guard229_ddl();
  exception when insufficient_privilege then
    raise notice 'E229: the database owner cannot create event triggers here; the table walls stand, the DDL guard is not armed';
  end;
end
$guard$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. SELFTEST: asserted facts, parity of file_chart, the chart equals what is enforced, the interop audit is clean, refusals, a rolled-back write
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e229_ok(_ok boolean, _what text) returns void language plpgsql as $$
begin
  if _ok is not true then
    raise exception 'E229 selftest: %', _what;
  end if;
  perform set_config('e229.facts', (coalesce(nullif(current_setting('e229.facts', true), ''), '0')::int + 1)::text, true);
end
$$;

create or replace function pg_temp.e229_refused(_sql text) returns boolean language plpgsql as $$
begin
  execute _sql;
  return false;
exception when insufficient_privilege then
  return true;
end
$$;

do $selftest$
declare
  guard_armed boolean := exists (select 1 from pg_event_trigger where evtname = 'plan_limits_guard229');
  has_fc boolean := to_regprocedure('public.file_chart(text)') is not null;
  n int; l0 bigint; l1 bigint; ch record;
begin
  -- the chart itself is what the decision says it is (his chart, 7 Nov and G3)
  select * into ch from public.plan_chart229('business_premium');
  perform pg_temp.e229_ok(ch.seats = 7000 and ch.storage_gb = 70000 and ch.attach_mb = 100 and ch.chat_file_gb = 4 and ch.pool_gb = 350000 and ch.mailboxes_unlimited and not ch.seats_unlimited, 'the Premium chart is not 7,000 users, 70 TB, 100 MB, 4 GB, 350 TB, own-domain mailboxes');
  select * into ch from public.plan_chart229('business_max');
  perform pg_temp.e229_ok(ch.seats = 125000 and ch.seats_unlimited and ch.storage_gb = 250000 and ch.attach_mb = 250 and ch.chat_file_gb = 10 and ch.pool_gb = 500000 and ch.mailboxes_unlimited, 'the Max chart is not unlimited seats (strict 125,000), 250 TB, 250 MB, 10 GB, 500 TB, own-domain mailboxes');
  perform pg_temp.e229_ok((select count(*) = 0 from public.plan_chart229('free')), 'an unknown plan has a chart');

  -- PARITY of file_chart: every old row answers exactly as before, Max is the one new row
  if has_fc then
    select count(*) into n
    from (values ('business', 524288000::bigint, 60), ('ai_pro', 524288000::bigint, 20), ('business_pro', 1610612736::bigint, 570), ('ai_business', 1610612736::bigint, 570),
                 ('business_premium', 4294967296::bigint, 7000), ('enterprise', 4294967296::bigint, 21000), ('ai_executive', 4294967296::bigint, 21000)) o(p, f, u)
    where not exists (select 1 from public.file_chart(o.p) c where c.max_file_bytes = o.f and c.max_users = o.u);
    perform pg_temp.e229_ok(n = 0, 'PARITY: ' || n || ' old file_chart rows changed');
    perform pg_temp.e229_ok((select count(*) = 0 from public.file_chart('basic')) and (select count(*) = 0 from public.file_chart('pro')), 'PARITY: file_chart answers for a plan it did not know');
    perform pg_temp.e229_ok((select max_file_bytes = 10737418240 and max_users = 125000 from public.file_chart('business_max')), 'the file chart row of Max is wrong');
  end if;

  -- what is enforced equals the chart for the two plans, in every table that exists
  select count(*) into n from public.package_limit_drift229();
  if n = 0 then
    perform pg_temp.e229_ok(not exists (select 1 from public.package_limit_drift229()), 'the drift report changed while the selftest ran');
  else
    -- a number he set on purpose (not a placeholder) is left alone by this file; it is no error here, CHECK_E229 row 1 stays false until the chart and the table are equal
    raise notice 'E229 selftest: % difference(s) between the chart and what is enforced are left on purpose or unexplained; see package_limit_drift229() (first: %)', n, (select min(plan || '/' || enforced_in || '/' || limit_key) from public.package_limit_drift229());
  end if;
  perform pg_temp.e229_ok((select count(*) > 0 from public.package_limit_report229() r where r.plan = 'business_max' and r.status = 'match'), 'the report has no matching Max row');

  -- the interop registry: both plans exist, the matrix is complete, the ladder is clean (plan_interop_audit says nothing except a log problem)
  perform pg_temp.e229_ok((select count(*) = 2 from public.plan_catalog where plan in ('business_premium', 'business_max')), 'plan_catalog misses Premium or Max');
  perform pg_temp.e229_ok((select (limits ->> 'attach_mb')::int = 250 and (limits ->> 'chat_file_gb')::int = 10 and not (limits ? 'users') from public.plan_catalog where plan = 'business_max'), 'the Max catalog limits are wrong');
  perform pg_temp.e229_ok((select (limits ->> 'attach_mb')::int = 100 and (limits ->> 'users')::int = 7000 and not (limits ? 'chat_file_gb') from public.plan_catalog where plan = 'business_premium'), 'the Premium catalog limits are wrong');
  select count(*) into n from public.plan_interop_audit() a where a.problem not like 'log chain%';
  perform pg_temp.e229_ok(n = 0, 'plan_interop_audit lists ' || n || ' problem(s) (missing cells or a broken ladder)');
  perform pg_temp.e229_ok((select count(*) = count(distinct (from_plan, to_plan, action)) and count(*) >= (select count(*) from public.plan_catalog) * (select count(*) from public.plan_catalog) * 5 from public.plan_interop), 'the interop matrix is not complete for every catalog plan');
  -- a Max sender is no longer clamped to the Basic limits at the interop gate
  perform pg_temp.e229_ok(((public.plan_interop_decide(null, 'business_max', 'basic', 'mail', jsonb_build_object('attach_mb', 200), false)) ->> 'allowed')::boolean
                          and not ((public.plan_interop_decide(null, 'basic', 'basic', 'mail', jsonb_build_object('attach_mb', 200), false)) ->> 'allowed')::boolean, 'a 200 MB mail is not allowed for Max or is allowed for Basic');

  -- walls
  perform pg_temp.e229_ok((select count(*) = 4 from pg_trigger g where g.tgrelid = 'public.plan_catalog'::regclass and g.tgname in ('plan_catalog_ledger_ins228', 'plan_catalog_ledger_upd228', 'plan_catalog_guard228', 'plan_catalog_trunc228') and g.tgenabled = 'A'), 'the plan_catalog walls are not ENABLE ALWAYS');
  perform pg_temp.e229_ok(coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false), 'the governance ledger does not verify');
  perform pg_temp.e229_ok((select count(*) = 0 from public.plan_data_census228()), 'the E228 census lists a missing row');

  -- a changed catalog number is exactly one ledger line (a sub-block rolled back with SQLSTATE P0E29: nothing is left behind)
  select count(*) into l0 from public.org_system_ledger225 where kind = 'plan.data';
  begin
    update public.plan_catalog set limits = limits || '{"attach_mb": 251}'::jsonb where plan = 'business_max';
    select count(*) into l1 from public.org_system_ledger225 where kind = 'plan.data';
    raise exception 'E229 selftest rollback marker' using errcode = 'P0E29';
  exception when sqlstate 'P0E29' then
    null;
  end;
  perform pg_temp.e229_ok(l1 = l0 + 1, 'a changed catalog number did not write exactly one ledger line');
  perform pg_temp.e229_ok((select count(*) from public.org_system_ledger225 where kind = 'plan.data') = l0 and (select (limits ->> 'attach_mb')::int from public.plan_catalog where plan = 'business_max') = 250, 'the selftest left a change behind');

  -- REFUSALS
  if guard_armed then
    perform pg_temp.e229_ok(pg_temp.e229_refused('delete from public.plan_catalog where plan = ''business_max'''), 'no refusal: a sold plan row of plan_catalog could be deleted');
    perform pg_temp.e229_ok(pg_temp.e229_refused('truncate public.plan_catalog'), 'no refusal: plan_catalog could be truncated');
    perform pg_temp.e229_ok(pg_temp.e229_refused('alter table public.plan_interop disable trigger plan_interop_ledger_ins229'), 'no refusal: the interop ledger trigger could be disabled');
    perform pg_temp.e229_ok(pg_temp.e229_refused('drop function public.package_limit_drift229()'), 'no refusal: the drift report could be dropped');
    if has_fc then
      perform pg_temp.e229_ok(pg_temp.e229_refused($f$create or replace function public.file_chart(p_plan text) returns table (max_file_bytes bigint, max_users integer) language sql immutable set search_path = pg_catalog, public as $b$ select 1::bigint, 1 where false $b$$f$), 'no refusal: an old file_chart without Max was accepted');
    end if;
  else
    raise notice 'E229 selftest: the DDL guard is not armed here (the database owner cannot create event triggers); the refusal tests are skipped';
  end if;

  n := coalesce(nullif(current_setting('e229.facts', true), ''), '0')::int;
  if n < 15 then
    raise exception 'E229 selftest: only % facts were asserted, at least 15 are needed', n;
  end if;
  raise notice 'E229 selftest: % facts passed', n;
end
$selftest$;
