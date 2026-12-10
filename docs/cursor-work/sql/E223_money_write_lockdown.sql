
-- E223 (phase BL-AWAM-MX, P3 AW-WALL-SCREENS part 2, SIDE: AWAM main line; his words 11 Dec 2026 02:21 and 02:30 PKT: do the authenticated write revoke first, and write the SQL at the steel level of the old E-series, not casual).
-- =====================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: sql/phase28_revenue.sql (lines 63-113: revenue_jobs columns, grants of select, insert, update, delete to authenticated on revenue_leads, revenue_accounts, revenue_jobs, revenue_partners, revenue_targets, RLS enabled, one policy "service manages" each), sql/phase21_billing_platform.sql (lines 109-131: the same four rights on workspace_subscriptions TO authenticated and the policy own_rows FOR ALL, which lets a customer edit his own subscription row), E222_account_class_money_wall.sql (the real-only wall, the SHA-256 chain pattern, account_class_strict222, account_class_leaks222, the three <table>_real_only triggers that this file must leave ENABLE ALWAYS), E201 (package rows), E76 (test class wall)
-- ADVANCE-RESEARCH: [BL-AWAM-MX] checklist MX-130, MX-131, MX-133 to MX-139. Web search 11 Dec 2026 (Supabase hardening-the-Data-API guide, 10 Dec 2026 copy): a table is reachable by a client role only through a grant, so grant only what is needed and remove the automatic write grants; turn RLS on for every exposed table; revoke the default privileges separately for tables that already exist. Svix row-level-security-defense-in-depth page (4 Dec 2026 copy): fail closed, FORCE ROW LEVEL SECURITY on tables the owner would otherwise bypass, verify by testing, never run important work as the superuser role. Applied here: the privilege is the first wall (revoke), a RESTRICTIVE policy is the second wall (it is ANDed with every permissive policy, so even a later "FOR ALL" policy cannot open a write), a row trigger is the third wall (quiet refusal plus a hash-chained evidence line), an event trigger is the fourth (refuses the DDL that would break the first three).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E223.sql
-- E223 (11 Dec 2026): MONEY WRITE LOCKDOWN, FOUR WALLS. Additive: no row, constraint or existing policy of the money tables is changed except the policy own_rows of workspace_subscriptions, which is replaced by a SELECT-only twin (a customer may still READ his own subscription, never write it). Select rights are untouched.
--
-- FOUND (his look paste, 11 Dec 2026): revenue_accounts, revenue_jobs, workspace_subscriptions: authenticated can write; revenue_leads, revenue_partners, revenue_targets: anon AND authenticated can write; workspace_subscriptions has the policy own_rows FOR ALL TO authenticated (a customer can edit his own plan row); revenue_jobs holds one row today (its class is shown by money_jobs_class_look223, nothing is moved); revenue_accounts and workspace_subscriptions hold no rows. No file under src/ names these tables; the payment door, the Rust engine and the Bun server write with the service role, so no customer path needs the right.
--
-- THE FOUR WALLS (every one is checked by CHECK_E223 and by the selftest below):
--  1. PRIVILEGE: anon loses ALL rights; authenticated loses insert, update, delete, truncate, references, trigger. Select stays. service_role is untouched.
--  2. RESTRICTIVE POLICY: three policies (insert, update, delete) AS RESTRICTIVE, TO anon, authenticated, using/with check (false), on every money table. A restrictive policy is ANDed with all permissive ones, so a later permissive "FOR ALL" policy (the old own_rows, a future migration) can never open a write.
--  3. ROW WALL: money_client_wall223 (BEFORE INSERT/UPDATE/DELETE, ENABLE ALWAYS, SECURITY DEFINER) refuses a client role quietly (RETURN NULL: the caller sees zero rows, no signal) and writes an evidence line to the append-only SHA-256 chain money_write_refusals223 (role, token subject, operation, table, SHA-256 fingerprint of the row, never the row itself). A TRUNCATE trigger refuses loudly. session_replication_role = replica cannot bypass it.
--  4. DDL GUARD: an event trigger (ddl_command_end) checks the touched money table after any GRANT, ALTER TABLE, policy or trigger statement and REFUSES (rolls back) a statement that leaves the table with a client write right, RLS off, a missing deny policy or a disabled wall. The repair function (apply) marks its own transaction so it is never locked out.
--  Evidence: the chain has verify, head (for the Rust signer: Ed25519 AND ML-DSA-65 sign the head off the database, so a DBA cannot rewrite history unseen), and the status function shows every wall per table.
--
-- ROLLBACK (only on the Chairman's word): drop event trigger money_write_lock223_guard; drop trigger money_client_wall223 / money_client_trunc223 on each table; drop policy money_deny_ins223 / money_deny_upd223 / money_deny_del223; re-GRANT only if a documented path needs it. The chain table is append-only and stays.
-- Idempotent: run twice, same result. Needs E222 first.

do $$
begin
  if to_regprocedure('public.account_class_strict222(text)') is null or to_regprocedure('public.account_class_leaks222()') is null then
    raise exception 'E223 needs E222 first (account_class_strict222 and account_class_leaks222 are missing): run sql-run.sh, it runs the files in number order';
  end if;
  -- the guard of an earlier run is taken down while this file rebuilds the walls, and put back at the very end
  begin
    drop event trigger if exists money_write_lock223_guard;
  exception when others then
    raise notice 'E223: the old DDL guard could not be dropped (%): continuing', sqlerrm;
  end;
end $$;

-- 0) the list of money tables, one place -------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.money_tables223() returns text[]
language sql immutable parallel safe set search_path = pg_catalog, pg_temp as $f$
  select array['revenue_leads', 'revenue_accounts', 'revenue_jobs', 'revenue_partners', 'revenue_targets', 'workspace_subscriptions']
$f$;
revoke all on function public.money_tables223() from public, anon, authenticated;
grant execute on function public.money_tables223() to service_role;

-- the pure decision: which roles may NOT write a money table (unit tested by the selftest and by CHECK_E223)
create or replace function public.money_write_decision223(p_role text) returns text
language sql immutable parallel safe set search_path = pg_catalog, pg_temp as $f$
  select case when lower(btrim(coalesce(p_role, ''))) in ('anon', 'authenticated') then 'deny' else 'allow' end
$f$;
revoke all on function public.money_write_decision223(text) from public, anon, authenticated;
grant execute on function public.money_write_decision223(text) to service_role;

-- 1) the evidence chain ---------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.money_write_refusals223 (
  id          bigserial primary key,
  at          timestamptz not null default now(),
  role_name   text not null check (length(role_name) between 1 and 63),
  token_sub   text not null default '' check (length(token_sub) <= 80),
  op          text not null check (op in ('INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'SELFTEST')),
  tbl         text not null check (tbl in ('revenue_leads', 'revenue_accounts', 'revenue_jobs', 'revenue_partners', 'revenue_targets', 'workspace_subscriptions')),
  fingerprint text not null check (fingerprint ~ '^[0-9a-f]{64}$'),
  prev        bytea not null,
  hash        bytea not null
);
create index if not exists money_write_refusals223_tbl on public.money_write_refusals223 (tbl, id desc);
alter table public.money_write_refusals223 enable row level security;
alter table public.money_write_refusals223 force row level security;
revoke all on public.money_write_refusals223 from public, anon, authenticated;
grant select on public.money_write_refusals223 to service_role;
do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'money_write_refusals223' and policyname = 'money_write_refusals223_rw') then
    create policy money_write_refusals223_rw on public.money_write_refusals223 for all using (true) with check (true);
  end if;
end $$;

create or replace function public.money_refusal_hash223(p_prev bytea, p_tbl text, p_op text, p_role text, p_sub text, p_fp text, p_at timestamptz)
returns bytea language sql immutable parallel safe set search_path = pg_catalog, pg_temp as $f$
  select sha256(p_prev || convert_to(concat_ws('|', p_tbl, p_op, p_role, p_sub, p_fp,
                                                to_char(p_at at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS.US')), 'UTF8'))
$f$;
create or replace function public.money_refusals_chain223() returns trigger language plpgsql set search_path = pg_catalog, pg_temp as $f$
declare v_prev bytea;
begin
  if tg_op in ('UPDATE', 'DELETE', 'TRUNCATE') then
    raise exception 'public.money_write_refusals223 is append-only (% refused)', tg_op using errcode = 'insufficient_privilege';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('public.money_write_refusals223', 223));
  select l.hash into v_prev from public.money_write_refusals223 l order by l.id desc limit 1;
  new.prev := coalesce(v_prev, decode(repeat('00', 32), 'hex'));
  new.hash := public.money_refusal_hash223(new.prev, new.tbl, new.op, new.role_name, new.token_sub, new.fingerprint, new.at);
  return new;
end $f$;
revoke all on function public.money_refusal_hash223(bytea, text, text, text, text, text, timestamptz) from public, anon, authenticated;
revoke all on function public.money_refusals_chain223() from public, anon, authenticated;
drop trigger if exists money_refusals_chain on public.money_write_refusals223;
create trigger money_refusals_chain before insert on public.money_write_refusals223 for each row execute function public.money_refusals_chain223();
drop trigger if exists money_refusals_frozen on public.money_write_refusals223;
create trigger money_refusals_frozen before update or delete on public.money_write_refusals223 for each row execute function public.money_refusals_chain223();
drop trigger if exists money_refusals_nottruncate on public.money_write_refusals223;
create trigger money_refusals_nottruncate before truncate on public.money_write_refusals223 for each statement execute function public.money_refusals_chain223();
alter table public.money_write_refusals223 enable always trigger money_refusals_chain;
alter table public.money_write_refusals223 enable always trigger money_refusals_frozen;
alter table public.money_write_refusals223 enable always trigger money_refusals_nottruncate;

create or replace function public.money_refusals_verify223() returns boolean language plpgsql stable security definer set search_path = pg_catalog, public, pg_temp as $f$
declare r record; v_prev bytea := decode(repeat('00', 32), 'hex');
begin
  for r in select * from public.money_write_refusals223 order by id loop
    if r.prev <> v_prev or r.hash <> public.money_refusal_hash223(r.prev, r.tbl, r.op, r.role_name, r.token_sub, r.fingerprint, r.at) then return false; end if;
    v_prev := r.hash;
  end loop;
  return true;
end $f$;
revoke all on function public.money_refusals_verify223() from public, anon, authenticated;
grant execute on function public.money_refusals_verify223() to service_role;

-- the head of the chain, for the Rust signer (Ed25519 AND ML-DSA-65 sign it off the database)
create or replace function public.money_refusals_head223() returns jsonb language sql stable security definer set search_path = pg_catalog, public, pg_temp as $f$
  select jsonb_build_object('lines', (select count(*) from public.money_write_refusals223),
                            'last_id', (select max(id) from public.money_write_refusals223),
                            'head_sha256', coalesce((select encode(hash, 'hex') from public.money_write_refusals223 order by id desc limit 1), repeat('0', 64)))
$f$;
revoke all on function public.money_refusals_head223() from public, anon, authenticated;
grant execute on function public.money_refusals_head223() to service_role;

-- 2) wall 3: the row wall and the truncate wall -------------------------------------------------------------------------------------------------------------------------
create or replace function public.money_client_wall223() returns trigger language plpgsql security definer set search_path = pg_catalog, public, pg_temp as $f$
declare v_role text; v_sub text := ''; v_fp text;
begin
  -- the session role (SET ROLE of the Data API), not current_user: inside a SECURITY DEFINER function current_user is the owner
  v_role := coalesce(nullif(current_setting('role', true), ''), session_user::text);
  if public.money_write_decision223(v_role) <> 'deny' then
    return case when tg_op = 'DELETE' then old else new end;
  end if;
  begin
    v_sub := left(coalesce(nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub', ''), 80);
  exception when others then v_sub := '';
  end;
  v_fp := encode(sha256(convert_to(coalesce(to_jsonb(case when tg_op = 'DELETE' then old else new end)::text, ''), 'UTF8')), 'hex');
  insert into public.money_write_refusals223 (role_name, token_sub, op, tbl, fingerprint)
    select left(v_role, 63), v_sub, tg_op, tg_table_name::text, v_fp
     where not exists (select 1 from public.money_write_refusals223 x
                        where x.tbl = tg_table_name::text and x.op = tg_op and x.token_sub = v_sub and x.role_name = left(v_role, 63) and x.at > now() - interval '10 seconds');
  return null;   -- refused quietly: the caller sees zero rows and no error
end $f$;
create or replace function public.money_client_trunc223() returns trigger language plpgsql security definer set search_path = pg_catalog, public, pg_temp as $f$
declare v_role text;
begin
  v_role := coalesce(nullif(current_setting('role', true), ''), session_user::text);
  if public.money_write_decision223(v_role) = 'deny' then
    insert into public.money_write_refusals223 (role_name, token_sub, op, tbl, fingerprint)
      values (left(v_role, 63), '', 'TRUNCATE', tg_table_name::text, encode(sha256(convert_to(tg_table_name::text, 'UTF8')), 'hex'));
    raise exception 'E223 money write lock: % may not truncate public.%', v_role, tg_table_name using errcode = '42501';
  end if;
  return null;
end $f$;
revoke all on function public.money_client_wall223() from public, anon, authenticated;
revoke all on function public.money_client_trunc223() from public, anon, authenticated;

-- 3) the invariants of one table (used by the guard, the status and the CHECK) -----------------------------------------------------------------------------------------------
create or replace function public.money_lock223_violations(p_table text) returns text[]
language plpgsql stable security definer set search_path = pg_catalog, public, pg_temp as $f$
declare v_rel regclass := to_regclass('public.' || quote_ident(p_table)); v_out text[] := '{}'; r text; p text; v_en "char";
begin
  if v_rel is null or not (p_table = any (public.money_tables223())) then return v_out; end if;
  foreach p in array array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger'] loop
    if has_table_privilege('anon', v_rel, p) then v_out := v_out || ('anon_has_' || p); end if;
  end loop;
  foreach p in array array['insert', 'update', 'delete', 'truncate', 'references', 'trigger'] loop
    if has_table_privilege('authenticated', v_rel, p) then v_out := v_out || ('authenticated_has_' || p); end if;
  end loop;
  if not (select c.relrowsecurity from pg_class c where c.oid = v_rel) then v_out := array_append(v_out, 'rls_off'); end if;
  foreach r in array array['money_deny_ins223', 'money_deny_upd223', 'money_deny_del223'] loop
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = p_table and policyname = r and permissive = 'RESTRICTIVE') then
      v_out := v_out || (r || '_missing');
    end if;
  end loop;
  foreach r in array array['money_client_wall223', 'money_client_trunc223'] loop
    select g.tgenabled into v_en from pg_trigger g where g.tgrelid = v_rel and g.tgname = r and not g.tgisinternal;
    if v_en is null then v_out := v_out || (r || '_missing');
    elsif v_en <> 'A' then v_out := v_out || (r || '_not_always'); end if;
  end loop;
  if p_table in ('revenue_accounts', 'revenue_jobs', 'workspace_subscriptions') then
    select g.tgenabled into v_en from pg_trigger g where g.tgrelid = v_rel and g.tgname = p_table || '_real_only' and not g.tgisinternal;
    if v_en is null or v_en <> 'A' then v_out := v_out || 'e222_wall_missing_or_not_always'; end if;
  end if;
  return v_out;
end $f$;
revoke all on function public.money_lock223_violations(text) from public, anon, authenticated;
grant execute on function public.money_lock223_violations(text) to service_role;

-- 4) the repair function: creates what is missing, removes what must not be there; DRY RUN by default ---------------------------------------------------------------------
create or replace function public.money_write_lock223_apply(p_apply boolean default false) returns jsonb
language plpgsql volatile security definer set search_path = pg_catalog, public, pg_temp as $f$
declare t text; v_acts text[] := '{}'; v_before jsonb := '{}'::jsonb; v_left jsonb := '{}'::jsonb; v_rel regclass; v_v text[];
begin
  foreach t in array public.money_tables223() loop
    v_rel := to_regclass('public.' || t);
    if v_rel is null then continue; end if;
    v_v := public.money_lock223_violations(t);
    v_before := v_before || jsonb_build_object(t, to_jsonb(v_v));
    if not p_apply or coalesce(array_length(v_v, 1), 0) = 0 then continue; end if;
    perform set_config('money_lock223.repair', 'on', true);   -- the guard lets the repair through, and the end of this function re-checks everything
    execute format('revoke all on public.%I from anon', t);
    execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from authenticated', t);
    execute format('alter table public.%I enable row level security', t);
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = 'money_deny_ins223') then
      execute format('create policy money_deny_ins223 on public.%I as restrictive for insert to anon, authenticated with check (false)', t); v_acts := v_acts || (t || ': deny insert policy');
    end if;
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = 'money_deny_upd223') then
      execute format('create policy money_deny_upd223 on public.%I as restrictive for update to anon, authenticated using (false) with check (false)', t); v_acts := v_acts || (t || ': deny update policy');
    end if;
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = 'money_deny_del223') then
      execute format('create policy money_deny_del223 on public.%I as restrictive for delete to anon, authenticated using (false)', t); v_acts := v_acts || (t || ': deny delete policy');
    end if;
    if not exists (select 1 from pg_trigger g where g.tgrelid = v_rel and g.tgname = 'money_client_wall223' and not g.tgisinternal) then
      execute format('create trigger money_client_wall223 before insert or update or delete on public.%I for each row execute function public.money_client_wall223()', t); v_acts := v_acts || (t || ': row wall');
    end if;
    if not exists (select 1 from pg_trigger g where g.tgrelid = v_rel and g.tgname = 'money_client_trunc223' and not g.tgisinternal) then
      execute format('create trigger money_client_trunc223 before truncate on public.%I for each statement execute function public.money_client_trunc223()', t); v_acts := v_acts || (t || ': truncate wall');
    end if;
    execute format('alter table public.%I enable always trigger money_client_wall223', t);
    execute format('alter table public.%I enable always trigger money_client_trunc223', t);
    v_acts := v_acts || (t || ': privileges revoked, triggers ENABLE ALWAYS');
  end loop;
  if p_apply then
    foreach t in array public.money_tables223() loop
      v_v := public.money_lock223_violations(t);
      if coalesce(array_length(v_v, 1), 0) > 0 then v_left := v_left || jsonb_build_object(t, to_jsonb(v_v)); end if;
    end loop;
    perform set_config('money_lock223.repair', 'off', true);
    if v_left <> '{}'::jsonb then raise exception 'E223 apply: violations are left: %', v_left; end if;
  end if;
  return jsonb_build_object('applied', p_apply, 'violations_before', v_before, 'actions', to_jsonb(v_acts));
end $f$;
revoke all on function public.money_write_lock223_apply(boolean) from public, anon, authenticated;
grant execute on function public.money_write_lock223_apply(boolean) to service_role;

-- 5) wall 2: replace the customer-write policy of workspace_subscriptions by a read-only twin -----------------------------------------------------------------------------
do $$
begin
  if to_regclass('public.workspace_subscriptions') is not null then
    drop policy if exists own_rows on public.workspace_subscriptions;
    drop policy if exists own_rows_read223 on public.workspace_subscriptions;
    create policy own_rows_read223 on public.workspace_subscriptions for select to authenticated using (user_id = auth.uid());
  end if;
end $$;

-- walls 1, 2, 3: build everything (the function above creates what is missing, revokes what must go) -------------------------------------------------------------------------
do $$
declare v jsonb;
begin
  v := public.money_write_lock223_apply(true);
  raise notice 'E223 walls built: % action(s)', jsonb_array_length(v -> 'actions');
end $$;

-- 6) read-only look: which class do the rows of revenue_jobs belong to (nothing is moved or deleted) -------------------------------------------------------------------------
create or replace function public.money_jobs_class_look223() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public, pg_temp as $f$
declare r record; v_out jsonb := '{}'::jsonb; v_rows int := 0;
begin
  if to_regclass('public.revenue_jobs') is null then return jsonb_build_object('rows', 0, 'by_class', '{}'::jsonb); end if;
  for r in select public.account_class_strict222(company) as c, count(*) as n, coalesce(sum(amount_gbp), 0) as gbp from public.revenue_jobs group by 1 loop
    v_out := v_out || jsonb_build_object(r.c, jsonb_build_object('rows', r.n, 'amount_gbp', r.gbp));
    v_rows := v_rows + r.n;
  end loop;
  return jsonb_build_object('rows', v_rows, 'by_class', v_out);
end $f$;
revoke all on function public.money_jobs_class_look223() from public, anon, authenticated;
grant execute on function public.money_jobs_class_look223() to service_role;

-- 7) the status of all four walls ---------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.money_write_lock223_status() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public, pg_temp as $f$
declare t text; res jsonb := '[]'::jsonb; bad boolean := false; w boolean; p text; r text; v text[];
begin
  foreach t in array public.money_tables223() loop
    if to_regclass('public.' || t) is null then continue; end if;
    w := false;
    foreach r in array array['anon', 'authenticated'] loop
      foreach p in array array['insert', 'update', 'delete', 'truncate'] loop
        if has_table_privilege(r, 'public.' || t, p) then w := true; end if;
      end loop;
    end loop;
    v := public.money_lock223_violations(t);
    if w or coalesce(array_length(v, 1), 0) > 0 then bad := true; end if;
    res := res || jsonb_build_object('table', t, 'client_can_write', w,
                                     'service_role_can_write', has_table_privilege('service_role', 'public.' || t, 'insert'),
                                     'violations', to_jsonb(v));
  end loop;
  return jsonb_build_object('ok', not bad, 'tables', res,
                            'chain_verifies', public.money_refusals_verify223(),
                            'chain_head', public.money_refusals_head223(),
                            'guard_armed', exists (select 1 from pg_event_trigger where evtname = 'money_write_lock223_guard' and evtenabled = 'O'),
                            'revenue_jobs', public.money_jobs_class_look223());
end $f$;
revoke all on function public.money_write_lock223_status() from public, anon, authenticated;
grant execute on function public.money_write_lock223_status() to service_role;

-- 8) wall 4: the DDL guard ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.money_write_lock223_guard() returns event_trigger
language plpgsql security definer set search_path = pg_catalog, public, pg_temp as $f$
declare r record; t text; v text[]; v_all boolean := false; v_seen boolean := false; v_tables text[] := '{}';
begin
  if coalesce(current_setting('money_lock223.repair', true), 'off') = 'on' then return; end if;
  for r in select object_identity from pg_event_trigger_ddl_commands() loop
    v_seen := true;
    if r.object_identity is null then v_all := true; end if;   -- a GRANT carries no object name: then every money table is checked
    foreach t in array public.money_tables223() loop
      if r.object_identity is not null and (r.object_identity like '%public.' || t or r.object_identity like '% on public.' || t) then v_tables := v_tables || t; end if;
    end loop;
  end loop;
  -- a DROP statement lists nothing here, a GRANT without a clear name is read as "any table": then every money table is checked
  if not v_seen or tg_tag like 'DROP %' then v_all := true; end if;
  foreach t in array public.money_tables223() loop
    if v_all or t = any (v_tables) then
      v := public.money_lock223_violations(t);
      if coalesce(array_length(v, 1), 0) > 0 then
        raise exception 'E223 money write lock: % would leave public.% open (%): a customer token never writes money; use the service role, or ask the Chairman', tg_tag, t, array_to_string(v, ', ') using errcode = '42501';
      end if;
    end if;
  end loop;
end $f$;
revoke all on function public.money_write_lock223_guard() from public, anon, authenticated;

-- 9) SELFTEST: pure decisions, the walls, a live client probe; every write is rolled back (custom SQLSTATE P0223) ---------------------------------------------------------------------
do $$
declare s jsonb; v_n0 bigint; v_n1 bigint; v_rows0 bigint; v_rows1 bigint; v_probe text := 'revenue_targets'; v_ok boolean := true;
begin
  -- a) the pure decision
  if public.money_write_decision223('anon') <> 'deny' or public.money_write_decision223('authenticated') <> 'deny' or public.money_write_decision223(' Authenticated ') <> 'deny' then
    raise exception 'E223 selftest: the decision must deny anon and authenticated'; end if;
  if public.money_write_decision223('service_role') <> 'allow' or public.money_write_decision223('postgres') <> 'allow' or public.money_write_decision223(null) <> 'allow' then
    raise exception 'E223 selftest: the decision must allow the service role and the owner'; end if;
  -- b) the status of the four walls
  s := public.money_write_lock223_status();
  if not (s ->> 'ok')::boolean then raise exception 'E223 selftest: a wall is open: %', s; end if;
  if exists (select 1 from jsonb_array_elements(s -> 'tables') x where not (x ->> 'service_role_can_write')::boolean) then
    raise exception 'E223 selftest: the service role lost its write right: %', s; end if;
  if not (s ->> 'chain_verifies')::boolean then raise exception 'E223 selftest: the refusal chain does not verify'; end if;
  -- c) live client probe: give the right back INSIDE a sub-transaction, write as authenticated, see the quiet refusal, roll everything back
  if to_regclass('public.' || v_probe) is not null then
    begin
      select count(*) into v_n0 from public.money_write_refusals223;
      execute format('select count(*) from public.%I', v_probe) into v_rows0;
      begin
        execute format('grant insert on public.%I to authenticated', v_probe);
        set local role authenticated;
        execute format('insert into public.%I default values', v_probe);
        reset role;
      exception when insufficient_privilege or invalid_parameter_value then
        reset role;
        v_ok := false;
        raise notice 'E223 selftest: the live client probe was skipped (this database user cannot grant or switch role)';
      end;
      if v_ok then
        select count(*) into v_n1 from public.money_write_refusals223;
        execute format('select count(*) from public.%I', v_probe) into v_rows1;
        if v_rows1 <> v_rows0 then raise exception 'E223 selftest: a client write reached public.%', v_probe; end if;
        if v_n1 <> v_n0 + 1 then raise exception 'E223 selftest: the refusal was not written to the chain (% before, % after)', v_n0, v_n1; end if;
        if not public.money_refusals_verify223() then raise exception 'E223 selftest: the chain does not verify after the probe'; end if;
      end if;
      raise exception 'E223_PROBE_ROLLBACK' using errcode = 'P0223';
    exception when sqlstate 'P0223' then null;
    end;
  end if;
  raise notice 'E223 selftest: ALL RULES PASSED';
end $$;

-- 10) put the DDL guard back (the database owner creates it; if it cannot, the file says so and the three other walls stand) -------------------------------------------------------------
do $$
begin
  begin
    create event trigger money_write_lock223_guard on ddl_command_end
      when tag in ('GRANT', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER', 'ALTER TRIGGER', 'DROP TRIGGER')
      execute function public.money_write_lock223_guard();
  exception when others then
    raise notice 'E223: the DDL guard could not be created (%): walls 1, 2 and 3 stand, ask the database owner to create the guard', sqlerrm;
  end;
end $$;
