
-- E223 (phase BL-AWAM-MX, P3 AW-WALL-SCREENS part 2, SIDE: AWAM main line, his words 11 Dec 2026 02:21 PKT: do the authenticated write revoke first, then P4).
-- =================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: sql/phase28_revenue.sql (lines 101-113: grant select, insert, update, delete on revenue_leads, revenue_accounts, revenue_jobs, revenue_partners, revenue_targets TO authenticated,
--   RLS enabled), sql/phase21_billing_platform.sql (line 110: the same four rights on workspace_subscriptions TO authenticated), E222 (the real-only wall, the leak function that REPORTS authenticated_can_write_revenue_accounts).
-- ADVANCE-RESEARCH: [BL-AWAM-MX] docs/claude/AWAM-MAX-FEATURE-CHECKLIST-10DEC.md (MX-130, MX-131). A customer's browser token must never be able to write a money table: the payment door, the Rust engine and the
--   Bun server all use the service role, and no file under src/ names these tables. So the write rights of authenticated and anon are removed, and a DDL guard refuses any later GRANT that would give them back.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E223.sql
-- E223 (11 Dec 2026): MONEY WRITE LOCKDOWN. Additive only: no row, function, constraint or policy is changed or deleted; only table rights are REMOVED (select is untouched), one status function and one guard are added.
--
-- FOUND: the Data API grants gave the role authenticated insert, update and delete on the money tables. Row level security was the only door; a policy added later (or one that already lets a user touch his
-- own row) would let a customer edit his own plan or subscription row. The E222 wall refuses test classes but not a real customer editing his own money row.
--
-- WHAT THIS DOES:
--  1. REVOKE insert, update, delete, truncate on revenue_leads, revenue_accounts, revenue_jobs, revenue_partners, revenue_targets, workspace_subscriptions FROM anon and authenticated (and ALL rights from anon).
--  2. money_write_lock223_status(): per table, can anon or authenticated write? service_role only.
--  3. A DDL guard (event trigger on GRANT, ddl_command_end): a later GRANT that would give anon or authenticated a write right on one of these tables is refused and rolled back. If the database user may not create
--     an event trigger the file says so with a notice and the REVOKE still stands.
--  4. Self-test inside: after the revoke nobody but the service role can write, service_role still can, the E222 wall trigger is still ENABLE ALWAYS.
-- Idempotent: run twice, same result.

do $$
declare t text; r text; p text;
begin
  foreach t in array array['revenue_leads','revenue_accounts','revenue_jobs','revenue_partners','revenue_targets','workspace_subscriptions'] loop
    if to_regclass('public.' || t) is null then continue; end if;
    execute format('revoke insert, update, delete, truncate on public.%I from anon, authenticated', t);
    execute format('revoke all on public.%I from anon', t);
  end loop;
end $$;

create or replace function public.money_write_lock223_status() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public, pg_temp as $f$
declare t text; r text; p text; res jsonb := '[]'::jsonb; bad boolean := false; w boolean;
begin
  foreach t in array array['revenue_leads','revenue_accounts','revenue_jobs','revenue_partners','revenue_targets','workspace_subscriptions'] loop
    if to_regclass('public.' || t) is null then continue; end if;
    w := false;
    foreach r in array array['anon','authenticated'] loop
      foreach p in array array['insert','update','delete','truncate'] loop
        if has_table_privilege(r, 'public.' || t, p) then w := true; end if;
      end loop;
    end loop;
    if w then bad := true; end if;
    res := res || jsonb_build_object('table', t, 'client_can_write', w, 'service_role_can_write', has_table_privilege('service_role', 'public.' || t, 'insert'));
  end loop;
  return jsonb_build_object('ok', not bad, 'tables', res);
end $f$;
revoke all on function public.money_write_lock223_status() from public, anon, authenticated;
grant execute on function public.money_write_lock223_status() to service_role;

create or replace function public.money_write_lock223_guard() returns event_trigger
language plpgsql security definer set search_path = pg_catalog, public, pg_temp as $f$
declare t text; r text; p text;
begin
  foreach t in array array['revenue_leads','revenue_accounts','revenue_jobs','revenue_partners','revenue_targets','workspace_subscriptions'] loop
    if to_regclass('public.' || t) is null then continue; end if;
    foreach r in array array['anon','authenticated'] loop
      foreach p in array array['insert','update','delete','truncate'] loop
        if has_table_privilege(r, 'public.' || t, p) then
          raise exception 'E223 money write lock: % may not have % on public.% (a customer token never writes money; use the service role)', r, p, t using errcode = '42501';
        end if;
      end loop;
    end loop;
  end loop;
end $f$;

do $$
begin
  if exists (select 1 from pg_event_trigger where evtname = 'money_write_lock223_guard') then
    null;
  else
    begin
      create event trigger money_write_lock223_guard on ddl_command_end when tag in ('GRANT') execute function public.money_write_lock223_guard();
    exception when others then
      raise notice 'E223: the DDL guard could not be created (%): the REVOKE still stands, ask for the guard to be created by the database owner', sqlerrm;
    end;
  end if;
end $$;

-- SELF-TEST (the file fails loudly, nothing is left behind)
do $$
declare s jsonb; wall_ok boolean;
begin
  s := public.money_write_lock223_status();
  if not (s ->> 'ok')::boolean then raise exception 'E223 selftest: a client role can still write a money table: %', s; end if;
  if exists (select 1 from jsonb_array_elements(s -> 'tables') x where not (x ->> 'service_role_can_write')::boolean) then
    raise exception 'E223 selftest: the service role lost its write right: %', s;
  end if;
  if to_regclass('public.revenue_accounts') is not null and not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.revenue_accounts') and g.tgname = 'revenue_accounts_real_only' and g.tgenabled = 'A') then
    raise exception 'E223 selftest: the E222 wall trigger on revenue_accounts is missing or not ENABLE ALWAYS';
  end if;
  raise notice 'E223 selftest: ALL RULES PASSED';
end $$;
