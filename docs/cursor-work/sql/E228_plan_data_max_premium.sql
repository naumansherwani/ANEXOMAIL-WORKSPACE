
-- E228 (phase BL-AWAM-ORG, SIDE: AWAM main line, his 12 Dec 2026 words in anger: GIVE MAX THE MAX LEVEL; READ THE REPO IN DETAIL, I HAVE NOTED EVERYTHING FOR MAX, PREMIUM AND ALL PACKAGES).
-- =================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: docs/cursor-work/live-snapshot/sql/schema-public.sql (file_plan_limits, chat_phase_entitlements, file_plan_for, chat_feature_allowed, account_state, org_plan_of, enqueue_founder_reply, founder_reply_queue),
--   sql/phase63_business_pro_support_12h.sql (the 12 hour support rule of Business Pro), E88_pro_v6.sql (chat_phase_entitlements seeds, booking cap), E201_awam_package_caps_final.sql (package_fact: the Max numbers are marked unverified, file_chart),
--   E219 and E220 (the founder_reply_queue plan list already accepts both plans), E227 (resolve_plan, storage_plans), docs/claude/AWAM-MAX-TABLE-11DEC.md (A2: every closed list and every gate must know business_max) and AWAM-PEOPLE-DOMAIN-PHASES-11DEC.md section 9 (the register).
-- E-SERIES-READ: E227 (pure decision, ledger line with both hashes, DDL guard, drift census, rolled-back selftest, reverse test), E226 (data table, helper and guard pattern), E225 (org_ledger_append225, the SHA-256 and SHA-512 double chain),
--   E223 (event-trigger guard, ENABLE ALWAYS, dry-run), E201 (the Max numbers in package_fact and file_chart), E219 (plan lists), E88 (the seeds of chat_phase_entitlements and a function that fails closed when a plan row is missing).
-- ADVANCE-RESEARCH: [BL-AWAM-ORG] docs/claude/AWAM-ORG-FEATURE-CHECKLIST-11DEC.md (ORG-90 to ORG-93). A package is DATA (his 10 Dec word): every plan-keyed data table must carry a row for every plan the product sells, and a missing row must be seen by a query,
--   not by a customer. WEB SEARCH 12 Dec 2026 (result list only, nothing quoted): PostgreSQL transition tables for statement-level triggers (one ledger line for a batch of rows); the census idea is the repo's own (E222, E227).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E228.sql
-- E228 (12 Dec 2026): Business Premium and Business Max get their rows in the plan data tables, their support rule, and every missing plan row becomes visible.
--
-- FOUND live (my own Chrome tab, the Max test account, 12 Dec 01:1x, after E227): CRM is open, but the Work page still said "Decision ledger is part of Business and above" and "Promise recovery ... Your plan is basic".
-- ROOT CAUSE (read in the live schema): chat_feature_allowed asks file_plan_for(user); file_plan_for reads file_plan_limits by plan and FALLS BACK TO THE BASIC ROW when the plan has no row, so Max was named basic and then found no
--   row of chat_phase_entitlements either. Both are DATA tables keyed by plan name; neither has a row for business_premium or business_max. The same family: enqueue_founder_reply names only basic, pro, business and business_pro, so a Max customer
--   (no workspace_subscriptions row, sold by contract) got the BASIC 72 hour support rule.
-- WHAT THIS FILE DOES (additive, IDEMPOTENT; an existing row is never changed; the placeholder numbers equal Business Pro until his own numbers replace them, bug list O-02):
--   1) file_plan_limits and chat_phase_entitlements get a row for business_premium and business_max for every row of business_pro (copied column by column, so a schema change cannot break it). INSERT-ONLY PROOF: the row count of every other plan is compared before and after.
--   2) Walls on both tables: a statement-level ledger trigger (one line on the SHA-256 and SHA-512 governance chain per batch of added or changed rows, with the digest of the rows), a delete guard for the rows of a sold plan, a truncate guard; all ENABLE ALWAYS.
--   3) enqueue_founder_reply: the plan list knows premium and max, their support rule is 12 hours (never worse than Business Pro; the number is a placeholder for his word), and a contract customer without a subscription row is read from resolve_plan.
--      The edit is made on the LIVE definition text (pg_get_functiondef), so nothing else in the function can drift; if the live text is not the one expected the step is skipped with a plain notice.
--   4) plan_data_census228(): a read-only census of every plan row that business_pro has and a sold plan misses, in file_plan_limits, chat_phase_entitlements and storage_plans; CHECK_E228 demands ZERO rows on the live data.
--   5) DDL guard: refuses an ALTER TABLE that disables a wall trigger, a DROP of the two data tables and the helpers, and an enqueue_founder_reply that loses the Max name.
--   6) SELFTEST: asserted facts, PARITY (inverse edit of the function text gives back exactly the old lines), insert-only proof, refusals, a rolled-back write that must write exactly one ledger line.
-- WHAT IT DOES NOT TOUCH (his order, ANEXOChat is the last phase P11): chat_video_allowed, chat_delete_message_48h, chat_delete_message_anytime; and get_billing_subscription (billing and Polar are parked by his word).
-- HOW TO UNDO ON PURPOSE: disable the event triggers plan_data_guard228 and plan_data_guard228_drop, delete the rows; the ledger keeps what was there.
-- Needs E225 and E227 (the file stops with a plain line when they are missing).
set search_path = public, extensions;

do $needs$
begin
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null or to_regprocedure('public.org_ledger_verify225()') is null then
    raise exception 'E228 needs E225 first (the governance ledger): run the SQL line again, it runs the files in number order';
  end if;
  if to_regprocedure('public.plan_rank227(text)') is null then
    raise exception 'E228 needs E227 first (the plan resolver): run the SQL line again, it runs the files in number order';
  end if;
end
$needs$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. the walls: ledger lines per batch (transition tables), a delete guard, a truncate guard
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.plan_data_ledger_ins228() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare n bigint; plans jsonb; dg text;
begin
  select count(*), coalesce(jsonb_agg(distinct to_jsonb(x) ->> 'plan'), '[]'::jsonb),
         encode(sha512(convert_to(coalesce(string_agg(to_jsonb(x)::text, ',' order by to_jsonb(x)::text), ''), 'UTF8')), 'hex')
    into n, plans, dg from nt x;
  if n > 0 then
    perform public.org_ledger_append225('plan.data', tg_table_name, jsonb_build_object('op', 'add', 'rows', n, 'plans', plans, 'sha512', dg));
  end if;
  return null;
end;
$$;

create or replace function public.plan_data_ledger_upd228() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare n bigint; plans jsonb; d_old text; d_new text;
begin
  select count(*), coalesce(jsonb_agg(distinct to_jsonb(x) ->> 'plan'), '[]'::jsonb), encode(sha512(convert_to(coalesce(string_agg(to_jsonb(x)::text, ',' order by to_jsonb(x)::text), ''), 'UTF8')), 'hex')
    into n, plans, d_new from nt x;
  select encode(sha512(convert_to(coalesce(string_agg(to_jsonb(x)::text, ',' order by to_jsonb(x)::text), ''), 'UTF8')), 'hex') into d_old from ot x;
  if n > 0 and d_old is distinct from d_new then
    perform public.org_ledger_append225('plan.data', tg_table_name, jsonb_build_object('op', 'update', 'rows', n, 'plans', plans, 'old_sha512', d_old, 'new_sha512', d_new));
  end if;
  return null;
end;
$$;

create or replace function public.plan_data_guard228() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then
    raise exception 'E228 guard: % may not be truncated (every plan gate falls back to basic without its rows)', tg_table_name using errcode = '42501';
  end if;
  -- EDITED 12 Dec 2026 (his word: edit the SQL that exists): the protected plans are READ from package_fact, so a plan added by the door E230 is protected too
  if exists (select 1 from public.package_fact f where f.plan = old.plan) then
    raise exception 'E228 guard: the % row of the sold plan % may not be deleted (change its numbers instead; a gate falls back to basic without it)', tg_table_name, old.plan using errcode = '42501';
  end if;
  return old;
end;
$$;

revoke all on function public.plan_data_ledger_ins228() from public, anon, authenticated;
revoke all on function public.plan_data_ledger_upd228() from public, anon, authenticated;
revoke all on function public.plan_data_guard228() from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. the rows (insert only, copied from business_pro column by column), after the walls so that the copy is itself a ledger line
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $rows$
declare
  t text; p text; before_n bigint; after_n bigint; added bigint; new_plans text[] := array['business_premium', 'business_max']; cols_ins text; cols_sel text; fc jsonb;
begin
  foreach t in array array['file_plan_limits', 'chat_phase_entitlements'] loop
    if to_regclass('public.' || t) is null then
      raise notice 'E228: % does not exist here; skipped', t;
      continue;
    end if;
    if not exists (select 1 from pg_attribute a where a.attrelid = ('public.' || t)::regclass and a.attname = 'plan' and not a.attisdropped) then
      raise notice 'E228: % has no plan column; skipped', t;
      continue;
    end if;

    -- the walls first (the ledger line of the copy below comes from them)
    execute format('drop trigger if exists %I on public.%I', t || '_ledger_ins228', t);
    execute format('create trigger %I after insert on public.%I referencing new table as nt for each statement execute function public.plan_data_ledger_ins228()', t || '_ledger_ins228', t);
    execute format('drop trigger if exists %I on public.%I', t || '_ledger_upd228', t);
    execute format('create trigger %I after update on public.%I referencing old table as ot new table as nt for each statement execute function public.plan_data_ledger_upd228()', t || '_ledger_upd228', t);
    execute format('drop trigger if exists %I on public.%I', t || '_guard228', t);
    execute format('create trigger %I before delete on public.%I for each row execute function public.plan_data_guard228()', t || '_guard228', t);
    execute format('drop trigger if exists %I on public.%I', t || '_trunc228', t);
    execute format('create trigger %I before truncate on public.%I for each statement execute function public.plan_data_guard228()', t || '_trunc228', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_ledger_ins228');
    execute format('alter table public.%I enable always trigger %I', t, t || '_ledger_upd228');
    execute format('alter table public.%I enable always trigger %I', t, t || '_guard228');
    execute format('alter table public.%I enable always trigger %I', t, t || '_trunc228');

    execute format('select count(*) from public.%I where plan <> all ($1)', t) into before_n using new_plans;
    -- the copy goes column by column and SKIPS generated columns: phase61 gave file_plan_limits three stored generated columns
    -- (per_user_monthly_bytes, burst_hour_bytes, org_pool_transfer_bytes); a plain "insert ... select (record).*" is refused by PostgreSQL for them
    select string_agg(quote_ident(a.attname), ', ' order by a.attnum), string_agg('r.' || quote_ident(a.attname), ', ' order by a.attnum)
      into cols_ins, cols_sel
      from pg_attribute a where a.attrelid = ('public.' || t)::regclass and a.attnum > 0 and not a.attisdropped and a.attgenerated = '';
    foreach p in array new_plans loop
      if t = 'file_plan_limits' then
        -- once file_chart() knows the plan (E201, E229) the phase61 guard refuses any row with another file size or user cap, so the copy takes those two numbers FROM file_chart
        fc := '{}'::jsonb;
        if to_regprocedure('public.file_chart(text)') is not null then
          execute 'select coalesce((select jsonb_build_object($2::text, c.max_file_bytes, $3::text, c.max_users) from public.file_chart($1) c), ''{}''::jsonb)' into fc using p, 'max_file_bytes', 'max_users';
        end if;
        execute format($i$insert into public.file_plan_limits (%1$s)
          select %2$s from public.file_plan_limits s
          cross join lateral jsonb_populate_record(null::public.file_plan_limits, to_jsonb(s) || jsonb_build_object('plan', %3$L) || %4$L::jsonb) r
          where s.plan = 'business_pro' and not exists (select 1 from public.file_plan_limits x where x.plan = %3$L)$i$, cols_ins, cols_sel, p, fc::text);
      else
        execute format($i$insert into public.chat_phase_entitlements (%1$s)
          select %2$s from public.chat_phase_entitlements s
          cross join lateral jsonb_populate_record(null::public.chat_phase_entitlements, to_jsonb(s) || jsonb_build_object('plan', %3$L,
            'note', left(coalesce(s.note, '') || case when s.note is null or s.note = '' then '' else ' | ' end || 'placeholder: copied from business_pro (E228)', 400))) r
          where s.plan = 'business_pro' and not exists (select 1 from public.chat_phase_entitlements x where x.plan = %3$L and x.feature = s.feature)$i$, cols_ins, cols_sel, p);
      end if;
      get diagnostics added = row_count;
    end loop;
    execute format('select count(*) from public.%I where plan <> all ($1)', t) into after_n using new_plans;
    if after_n is distinct from before_n then
      raise exception 'E228: the copy changed the row count of other plans in % (% to %); insert-only proof failed, nothing is kept', t, before_n, after_n;
    end if;
  end loop;
end
$rows$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. the plan data census (read only, service role only): every row business_pro has and a sold plan misses
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.plan_data_census228()
returns table (table_name text, plan text, missing integer)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare p text;
begin
  foreach p in array array['business_premium', 'business_max'] loop
    if to_regclass('public.file_plan_limits') is not null then
      return query select 'file_plan_limits'::text, p, 1
                   where exists (select 1 from public.file_plan_limits where file_plan_limits.plan = 'business_pro') and not exists (select 1 from public.file_plan_limits where file_plan_limits.plan = p);
    end if;
    if to_regclass('public.chat_phase_entitlements') is not null then
      return query select 'chat_phase_entitlements'::text, p, count(*)::integer
                   from public.chat_phase_entitlements b
                   where b.plan = 'business_pro' and not exists (select 1 from public.chat_phase_entitlements x where x.plan = p and x.feature = b.feature)
                   having count(*) > 0;
    end if;
    if to_regclass('public.storage_plans') is not null then
      return query select 'storage_plans'::text, p, 1
                   where exists (select 1 from public.storage_plans where storage_plans.plan_id = 'business_pro') and not exists (select 1 from public.storage_plans where storage_plans.plan_id = p);
    end if;
  end loop;
end;
$$;
revoke all on function public.plan_data_census228() from public, anon, authenticated;
grant execute on function public.plan_data_census228() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. enqueue_founder_reply: the support rule of the contract plans, edited on the LIVE definition text
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $enqueue$
declare
  fn regprocedure := to_regprocedure('public.enqueue_founder_reply(uuid,text,text,uuid,timestamptz)');
  def text; newdef text; src text;
  o1 text := $q$v_plan := coalesce(v_plan, 'basic');$q$;
  n1 text := $q$v_plan := coalesce(v_plan, case when public.resolve_plan(coalesce(v_user_id, p_user_id), p_customer_email) in ('business_premium', 'business_max') then public.resolve_plan(coalesce(v_user_id, p_user_id), p_customer_email) end, 'basic');$q$;
  o2 text := $q$if v_plan not in ('basic', 'pro', 'business', 'business_pro') then$q$;
  n2 text := $q$if v_plan not in ('basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max') then$q$;
  o3 text := $q$case v_plan when 'business_pro' then 12$q$;
  n3 text := $q$case v_plan when 'business_max' then 12 when 'business_premium' then 12 when 'business_pro' then 12$q$;
begin
  if fn is null then
    raise notice 'E228: enqueue_founder_reply does not exist here; the support rule is skipped';
    return;
  end if;
  select p.prosrc into src from pg_proc p where p.oid = fn;
  if src like '%package_support_hours230%' then
    raise notice 'E228: enqueue_founder_reply already reads the support table of E230 section 14 (every package, data not a list): nothing to do';
    return;
  end if;
  if src like '%business_max%' then
    raise notice 'E228: enqueue_founder_reply already knows business_max (idempotent: nothing to do)';
    return;
  end if;
  if position(o1 in src) = 0 or position(o2 in src) = 0 or position(o3 in src) = 0 then
    raise notice 'E228: the live enqueue_founder_reply is not the text this file expects; the support rule is skipped, send the function text to Claude';
    return;
  end if;
  def := pg_get_functiondef(fn);
  newdef := replace(replace(replace(def, o1, n1), o2, n2), o3, n3);
  execute newdef;
  perform public.org_ledger_append225('plan.function', 'enqueue_founder_reply', jsonb_build_object('op', 'widen', 'support_hours', 12,
    'sha256', (select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex') from pg_proc p where p.oid = fn),
    'sha512', (select encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') from pg_proc p where p.oid = fn)));
end
$enqueue$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. the DDL guard
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.plan_data_guard228_ddl() returns event_trigger
language plpgsql set search_path = public, pg_temp as $$
declare r record; pr record; t text; ok int;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity in ('public.file_plan_limits', 'public.chat_phase_entitlements'))
         or (r.object_type = 'function' and (r.object_identity like 'public.plan_data_census228(%' or r.object_identity like 'public.plan_data_guard228(%'
                                             or r.object_identity like 'public.plan_data_ledger_ins228(%' or r.object_identity like 'public.plan_data_ledger_upd228(%')) then
        raise exception 'E228 guard: % may not be dropped (plan gates read it); disable the event trigger plan_data_guard228 on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
  else
    for r in select objid, object_type from pg_event_trigger_ddl_commands() where object_type in ('function', 'table') loop
      if r.object_type = 'function' then
        select p.proname, p.prosrc, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
        if pr.nspname = 'public' and pr.proname = 'enqueue_founder_reply' and pr.prosrc not like '%business_max%' and pr.prosrc not like '%package_support_hours230%' then
          raise exception 'E228 guard: public.enqueue_founder_reply must keep business_premium and business_max (an old body would give a Max customer the basic 72 hour support rule)' using errcode = '42501';
        end if;
      else
        foreach t in array array['file_plan_limits', 'chat_phase_entitlements'] loop
          if to_regclass('public.' || t) is not null and r.objid = to_regclass('public.' || t)::oid then
            select count(*) into ok from pg_trigger g where g.tgrelid = r.objid and g.tgname in (t || '_ledger_ins228', t || '_ledger_upd228', t || '_guard228', t || '_trunc228') and g.tgenabled in ('A', 'O');
            if ok <> 4 then
              raise exception 'E228 guard: the four wall triggers of % must stay enabled (a plan row can not be deleted or changed without a ledger line); disable the event trigger plan_data_guard228 on purpose first', t using errcode = '42501';
            end if;
          end if;
        end loop;
      end if;
    end loop;
  end if;
end;
$$;
revoke all on function public.plan_data_guard228_ddl() from public, anon, authenticated;

do $guard$
begin
  begin
    drop event trigger if exists plan_data_guard228;
    create event trigger plan_data_guard228 on ddl_command_end when tag in ('CREATE FUNCTION', 'ALTER FUNCTION', 'ALTER TABLE') execute function public.plan_data_guard228_ddl();
    drop event trigger if exists plan_data_guard228_drop;
    create event trigger plan_data_guard228_drop on sql_drop execute function public.plan_data_guard228_ddl();
  exception when insufficient_privilege then
    raise notice 'E228: the database owner cannot create event triggers here; the table walls stand, the DDL guard is not armed';
  end;
end
$guard$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. SELFTEST: asserted facts, parity, insert-only proof, refusals, a rolled-back write. One DO block: the first wrong fact aborts it and rolls everything back.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e228_ok(_ok boolean, _what text) returns void language plpgsql as $$
begin
  if _ok is not true then
    raise exception 'E228 selftest: %', _what;
  end if;
  perform set_config('e228.facts', (coalesce(nullif(current_setting('e228.facts', true), ''), '0')::int + 1)::text, true);
end
$$;

create or replace function pg_temp.e228_refused(_sql text) returns boolean language plpgsql as $$
begin
  execute _sql;
  return false;
exception when insufficient_privilege then
  return true;
end
$$;

do $selftest$
declare
  guard_armed boolean := exists (select 1 from pg_event_trigger where evtname = 'plan_data_guard228');
  fn regprocedure := to_regprocedure('public.enqueue_founder_reply(uuid,text,text,uuid,timestamptz)');
  src text; inv text; t text; p text; n int; ledger_lines bigint; l_after bigint;
begin
  foreach t in array array['file_plan_limits', 'chat_phase_entitlements'] loop
    continue when to_regclass('public.' || t) is null;
    foreach p in array array['business_premium', 'business_max'] loop
      -- every business_pro row has its twin for the sold plan
      execute format('select count(*) from public.%I b where b.plan = ''business_pro'' and not exists (select 1 from public.%I x where x.plan = %L %s)', t, t, p,
                     case when t = 'chat_phase_entitlements' then 'and x.feature = b.feature' else '' end) into n;
      perform pg_temp.e228_ok(n = 0, format('%s: %s business_pro rows have no %s twin', t, n, p));
    end loop;
    -- the four walls are ENABLE ALWAYS
    execute format('select count(*) from pg_trigger g where g.tgrelid = %L::regclass and g.tgname in (%L, %L, %L, %L) and g.tgenabled = ''A''', 'public.' || t, t || '_ledger_ins228', t || '_ledger_upd228', t || '_guard228', t || '_trunc228') into n;
    perform pg_temp.e228_ok(n = 4, t || ': the four wall triggers are not ENABLE ALWAYS');
  end loop;

  perform pg_temp.e228_ok((select count(*) = 0 from public.plan_data_census228()), 'the plan data census still lists a missing row');
  perform pg_temp.e228_ok(not has_function_privilege('anon', 'public.plan_data_census228()', 'execute') and not has_function_privilege('authenticated', 'public.plan_data_census228()', 'execute')
                          and has_function_privilege('service_role', 'public.plan_data_census228()', 'execute'), 'the census rights are wrong');
  perform pg_temp.e228_ok(exists (select 1 from public.org_system_ledger225 where kind = 'plan.data' and (payload ->> 'sha512') ~ '^[0-9a-f]{128}$'), 'no plan.data ledger line with a SHA-512 digest');
  perform pg_temp.e228_ok(coalesce((public.org_ledger_verify225() ->> 'ok')::boolean, false), 'the governance ledger does not verify');

  -- PARITY of the support function: the inverse edit of the live text gives back exactly the three old lines, and the forward edit of that gives back the live text
  if fn is not null then
    select p.prosrc into src from pg_proc p where p.oid = fn;
    inv := replace(replace(replace(src,
      $q$v_plan := coalesce(v_plan, case when public.resolve_plan(coalesce(v_user_id, p_user_id), p_customer_email) in ('business_premium', 'business_max') then public.resolve_plan(coalesce(v_user_id, p_user_id), p_customer_email) end, 'basic');$q$, $q$v_plan := coalesce(v_plan, 'basic');$q$),
      $q$if v_plan not in ('basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max') then$q$, $q$if v_plan not in ('basic', 'pro', 'business', 'business_pro') then$q$),
      $q$case v_plan when 'business_max' then 12 when 'business_premium' then 12 when 'business_pro' then 12$q$, $q$case v_plan when 'business_pro' then 12$q$);
    if src like '%business_max%' then
      perform pg_temp.e228_ok(inv like '%v_plan := coalesce(v_plan, ''basic'');%' and inv like '%if v_plan not in (''basic'', ''pro'', ''business'', ''business_pro'') then%' and inv like '%case v_plan when ''business_pro'' then 12 when ''business'' then 24 when ''pro'' then 48 else 72 end%', 'PARITY: the inverse edit does not give back the three old lines');
      perform pg_temp.e228_ok(inv not like '%business_max%' and inv not like '%business_premium%', 'PARITY: the old text still names a contract plan');
      perform pg_temp.e228_ok(src like '%when ''business_pro'' then 12 when ''business'' then 24 when ''pro'' then 48 else 72 end%', 'the support hours of the old plans changed');
    end if;
  end if;

  -- a changed number is ONE ledger line; the write runs in a sub-block that is rolled back with a custom SQLSTATE (the selftest leaves nothing behind)
  select count(*) into ledger_lines from public.org_system_ledger225 where kind = 'plan.data';
  begin
    if to_regclass('public.file_plan_limits') is not null and exists (select 1 from public.file_plan_limits where plan = 'business_max') then
      update public.file_plan_limits set versions_kept = versions_kept + 1 where plan = 'business_max';
      select count(*) into l_after from public.org_system_ledger225 where kind = 'plan.data';
    else
      l_after := ledger_lines + 1;
    end if;
    raise exception 'E228 selftest rollback marker' using errcode = 'P0E28';
  exception when sqlstate 'P0E28' then
    null;
  end;
  perform pg_temp.e228_ok(l_after = ledger_lines + 1, 'a changed plan number did not write exactly one ledger line');
  perform pg_temp.e228_ok((select count(*) from public.org_system_ledger225 where kind = 'plan.data') = ledger_lines, 'the selftest left a ledger line behind');

  -- REFUSALS: every wall must say no (a statement that is not refused makes e228_ok raise, which aborts and rolls back this block)
  if guard_armed then
    perform pg_temp.e228_ok(pg_temp.e228_refused('delete from public.file_plan_limits where plan = ''business_max'''), 'no refusal: a sold plan row of file_plan_limits could be deleted');
    perform pg_temp.e228_ok(pg_temp.e228_refused('delete from public.chat_phase_entitlements where plan = ''business_max'''), 'no refusal: a sold plan row of chat_phase_entitlements could be deleted');
    perform pg_temp.e228_ok(pg_temp.e228_refused('truncate public.chat_phase_entitlements'), 'no refusal: chat_phase_entitlements could be truncated');
    perform pg_temp.e228_ok(pg_temp.e228_refused('alter table public.chat_phase_entitlements disable trigger chat_phase_entitlements_ledger_ins228'), 'no refusal: a wall trigger could be disabled');
    perform pg_temp.e228_ok(pg_temp.e228_refused('drop function public.plan_data_census228()'), 'no refusal: the census could be dropped');
    perform pg_temp.e228_ok(not pg_temp.e228_refused('delete from public.chat_phase_entitlements where plan = ''e228_not_a_sold_plan'''), 'the guard refused a delete of a plan that is not sold');
  else
    raise notice 'E228 selftest: the DDL guard is not armed here (the database owner cannot create event triggers); the refusal tests are skipped';
  end if;

  n := coalesce(nullif(current_setting('e228.facts', true), ''), '0')::int;
  if n < 15 then
    raise exception 'E228 selftest: only % facts were asserted, at least 15 are needed', n;
  end if;
  raise notice 'E228 selftest: % facts passed', n;
end
$selftest$;
