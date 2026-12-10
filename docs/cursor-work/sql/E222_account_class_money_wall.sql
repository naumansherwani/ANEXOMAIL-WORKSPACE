
-- E222 (phase BL-AWAM-MX, SIDE: AWAM main line, his words 10 Dec 2026 19:27 PKT: audit the loophole, fix it from the root; a test account must never reach a count or a money number).
-- =================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E76 (account_class(email) = founder, family, test or real; test_accounts registry; register_test_account; account_mix_report), phase28_revenue (revenue_accounts: company, plan, seats, mrr_gbp, status; the one writer is the Polar payment door in server/routes/polar.ts, company = the customer email), phase32_trial (trial_accounts: user_id, status, plan), E201 (the append-only SHA-256 chain ledger pattern: prev, hash, guard trigger, verify function), E109 (the founder live MRR reads revenue_accounts where status = active), E221 (a Max or Premium test account is a trial_accounts row, never a revenue_accounts row).
-- ADVANCE-RESEARCH: [BL-AWAM-MX] docs/claude/AWAM-MAX-FEATURE-CHECKLIST-10DEC.md (MX-82..MX-86). Money and customer counts have ONE sanctioned source: rows of a non-real class (test, founder, family) are refused at the door of revenue_accounts (a BEFORE trigger, so every reader, the MRR, the founder bridge, the Hub census, is safe without a single reader being edited), every refusal is written to an append-only SHA-256 hash chain, and two views (real_revenue_accounts, real_customer_accounts) are the only places a future census reads from; SECURITY DEFINER with a pinned search_path, execute only for service_role, a wall that never loses a REAL payment (on any internal error the row passes and a warning is raised; the CHECK and the leak function show it).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E222.sql
-- E222 (10 Dec 2026): the TEST ACCOUNT vs REAL wall for counts and money.
--
-- FOUND (read in the code, 10 Dec 2026): E76 keeps identity apart (one email = one class), but nothing between
-- identity and numbers: revenue_accounts (the MRR, the founder bridge, the founder live view, the future Hub census)
-- takes any company the Polar payment door sends, test or founder email included. A Max test account is a trial_accounts
-- row and is not counted anywhere today, but no CHECK proved it and the next census would have had no filter.
--
-- WHAT THIS FILE DOES (additive only; no existing row, function or constraint is changed or deleted):
--   1) account_class_strict222(email): the class of an address AND of the same address without a +tag, so test+1@ cannot slip past the registry.
--   2) public.account_class_exclusions: append-only SHA-256 hash chain, one line per refused row (repeats of the same subject inside a minute are not stored twice), and a signable head function for the Rust signer.
--   3) ONE trigger function money_real_only222 on every money door: revenue_accounts (company), revenue_jobs (company) and
--      workspace_subscriptions (customer_email). A non-real row is refused quietly (RETURN NULL: the payment door gets no error, no
--      retry storm) and written to the chain. ENABLE ALWAYS, so even session_replication_role = replica cannot walk around it.
--   4) views real_revenue_accounts and real_customer_accounts and the function real_plan_counts222(): the ONLY sources a census may read.
--   5) public.account_class_leaks222() (read only) and public.account_class_quarantine222(apply) which DEFAULTS TO A DRY RUN: rows that sit in
--      the money table from before the wall are shown, and only with apply = true (his word after his read-only paste) copied to a quarantine
--      table and set to paused, never deleted, so the move is reversible and audited.
--   6) public.account_class_wall_probe222(): a live probe that writes and rolls back, used by the selftest and by CHECK_E222.
--   7) anon and public lose every write right on the money tables.
-- Idempotent.
set search_path = public, extensions;

do $$ begin
  if to_regclass('public.test_accounts') is null or to_regprocedure('public.account_class(text)') is null then
    raise exception 'E222 needs E76 first (account_class and the test registry): run the SQL line in number order';
  end if;
  if to_regclass('public.revenue_accounts') is null then
    raise exception 'E222 needs public.revenue_accounts (phase28_revenue)';
  end if;
end $$;

-- 1) the class of an address, strictly: also without a +tag ------------------------------------------------------------------------------------------------------
create or replace function public.account_class_strict222(p_email text) returns text
language plpgsql stable security definer set search_path = pg_catalog, public, pg_temp as $f$
declare v_a text := lower(btrim(coalesce(p_email, ''))); v_b text; v_ca text; v_cb text;
begin
  v_ca := public.account_class(v_a);
  if v_ca <> 'real' then return v_ca; end if;
  v_b := regexp_replace(v_a, '\+[^@]*@', '@');
  if v_b <> v_a then
    v_cb := public.account_class(v_b);
    if v_cb <> 'real' then return v_cb; end if;
  end if;
  return 'real';
end $f$;
revoke all on function public.account_class_strict222(text) from public, anon, authenticated;
grant execute on function public.account_class_strict222(text) to service_role;

-- 2) the ledger ----------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.account_class_exclusions (
  id      bigserial primary key,
  at      timestamptz not null default now(),
  source  text not null,
  subject text not null check (length(subject) between 1 and 320),
  class   text not null check (class in ('founder', 'family', 'test')),
  note    text not null default '' check (length(note) <= 300),
  prev    bytea not null,
  hash    bytea not null
);
alter table public.account_class_exclusions drop constraint if exists account_class_exclusions_source_check;
alter table public.account_class_exclusions add constraint account_class_exclusions_source_check
  check (source in ('revenue_accounts', 'revenue_jobs', 'workspace_subscriptions', 'quarantine', 'selftest'));
create index if not exists account_class_exclusions_subject on public.account_class_exclusions (subject, id desc);
alter table public.account_class_exclusions enable row level security;
alter table public.account_class_exclusions force row level security;
revoke all on public.account_class_exclusions from public, anon, authenticated;
grant select on public.account_class_exclusions to service_role;
do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'account_class_exclusions' and policyname = 'account_class_exclusions_rw') then
    create policy account_class_exclusions_rw on public.account_class_exclusions for all using (true) with check (true);
  end if;
end $$;

create or replace function public.account_class_line_hash222(p_prev bytea, p_source text, p_subject text, p_class text, p_note text, p_at timestamptz)
returns bytea language sql immutable parallel safe set search_path = pg_catalog, pg_temp as $f$
  select sha256(p_prev || convert_to(concat_ws('|', p_source, p_subject, p_class, p_note,
                                                to_char(p_at at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS.US')), 'UTF8'))
$f$;
create or replace function public.account_class_exclusions_guard222() returns trigger language plpgsql set search_path = pg_catalog, pg_temp as $f$
declare v_prev bytea;
begin
  if tg_op in ('UPDATE', 'DELETE', 'TRUNCATE') then
    raise exception 'public.account_class_exclusions is append-only (% refused)', tg_op using errcode = 'insufficient_privilege';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('public.account_class_exclusions', 222));
  select l.hash into v_prev from public.account_class_exclusions l order by l.id desc limit 1;
  new.prev := coalesce(v_prev, decode(repeat('00', 32), 'hex'));
  new.hash := public.account_class_line_hash222(new.prev, new.source, new.subject, new.class, new.note, new.at);
  return new;
end $f$;
revoke all on function public.account_class_line_hash222(bytea, text, text, text, text, timestamptz) from public, anon, authenticated;
revoke all on function public.account_class_exclusions_guard222() from public, anon, authenticated;
drop trigger if exists account_class_exclusions_chain on public.account_class_exclusions;
create trigger account_class_exclusions_chain before insert on public.account_class_exclusions for each row execute function public.account_class_exclusions_guard222();
drop trigger if exists account_class_exclusions_frozen on public.account_class_exclusions;
create trigger account_class_exclusions_frozen before update or delete on public.account_class_exclusions for each row execute function public.account_class_exclusions_guard222();
drop trigger if exists account_class_exclusions_nottruncate on public.account_class_exclusions;
create trigger account_class_exclusions_nottruncate before truncate on public.account_class_exclusions for each statement execute function public.account_class_exclusions_guard222();
-- ENABLE ALWAYS on the chain too: with session_replication_role = replica the wall still fires, and its ledger line must still be chained
alter table public.account_class_exclusions enable always trigger account_class_exclusions_chain;
alter table public.account_class_exclusions enable always trigger account_class_exclusions_frozen;
alter table public.account_class_exclusions enable always trigger account_class_exclusions_nottruncate;

create or replace function public.account_class_exclusions_verify222() returns boolean language plpgsql stable security definer set search_path = pg_catalog, public, pg_temp as $f$
declare r record; v_prev bytea := decode(repeat('00', 32), 'hex');
begin
  for r in select * from public.account_class_exclusions order by id loop
    if r.prev <> v_prev or r.hash <> public.account_class_line_hash222(r.prev, r.source, r.subject, r.class, r.note, r.at) then return false; end if;
    v_prev := r.hash;
  end loop;
  return true;
end $f$;
revoke all on function public.account_class_exclusions_verify222() from public, anon, authenticated;
grant execute on function public.account_class_exclusions_verify222() to service_role;

-- the head of the chain, for the Rust signer (Ed25519 AND ML-DSA-65 sign it off the database, so a DBA cannot rewrite history unseen)
create or replace function public.account_class_exclusions_head222() returns jsonb language sql stable security definer set search_path = pg_catalog, public, pg_temp as $f$
  select jsonb_build_object('lines', (select count(*) from public.account_class_exclusions),
                            'last_id', (select max(id) from public.account_class_exclusions),
                            'head_sha256', coalesce((select encode(hash, 'hex') from public.account_class_exclusions order by id desc limit 1), repeat('0', 64)))
$f$;
revoke all on function public.account_class_exclusions_head222() from public, anon, authenticated;
grant execute on function public.account_class_exclusions_head222() to service_role;

-- 3) ONE wall function for every money door -----------------------------------------------------------------------------------------------------------------------
create or replace function public.money_real_only222() returns trigger language plpgsql security definer set search_path = pg_catalog, public, pg_temp as $f$
declare v_class text; v_subject text; v_src text := tg_table_name::text; v_col text := tg_argv[0];
begin
  begin
    v_subject := to_jsonb(new) ->> v_col;
    v_class := public.account_class_strict222(v_subject);
  exception when others then
    -- a REAL payment is never lost to a fault of this wall: the row passes, the warning and the CHECK show it
    raise warning 'E222 class wall could not read the class of a % row (%), row let through', v_src, sqlerrm;
    return new;
  end;
  if v_class is not null and v_class <> 'real' then
    insert into public.account_class_exclusions (source, subject, class, note)
    select v_src, left(lower(btrim(coalesce(v_subject, ''))), 320), v_class, left(tg_op, 300)
     where not exists (select 1 from public.account_class_exclusions x
                        where x.subject = left(lower(btrim(coalesce(v_subject, ''))), 320) and x.source = v_src and x.at > now() - interval '1 minute');
    return null;   -- refused quietly: the payment door sees no error, no number is ever made from this row
  end if;
  return new;
end $f$;
revoke all on function public.money_real_only222() from public, anon, authenticated;

do $$
declare r record;
begin
  for r in select * from (values ('revenue_accounts', 'company'), ('revenue_jobs', 'company'), ('workspace_subscriptions', 'customer_email')) v(t, c) loop
    if to_regclass('public.' || r.t) is not null
       and exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = r.t and column_name = r.c) then
      execute format('drop trigger if exists %I on public.%I', r.t || '_real_only', r.t);
      execute format('create trigger %I before insert or update of %I on public.%I for each row execute function public.money_real_only222(%L)', r.t || '_real_only', r.c, r.t, r.c);
      -- ENABLE ALWAYS: not even session_replication_role = replica (bulk loaders, restores) can walk around the wall
      execute format('alter table public.%I enable always trigger %I', r.t, r.t || '_real_only');
      -- the money tables are written by the server only: anon and public lose every write right
      execute format('revoke insert, update, delete, truncate on public.%I from public, anon', r.t);
    end if;
  end loop;
end $$;
drop function if exists public.revenue_accounts_real_only222();

-- 4) the only sources a census may read ----------------------------------------------------------------------------------------------------------------------------------
create or replace view public.real_revenue_accounts with (security_invoker = true) as
  select ra.* from public.revenue_accounts ra where public.account_class_strict222(ra.company) = 'real';
create or replace view public.real_customer_accounts with (security_invoker = true) as
  select t.user_id, t.plan, t.status, t.anexomail_address, t.trial_started_at, t.converted_at, t.created_at
    from public.trial_accounts t
    join auth.users u on u.id = t.user_id
   where public.account_class_strict222(u.email) = 'real'
     and public.account_class_strict222(coalesce(t.anexomail_address, u.email)) = 'real';
revoke all on public.real_revenue_accounts, public.real_customer_accounts from public, anon, authenticated;
grant select on public.real_revenue_accounts, public.real_customer_accounts to service_role;

create or replace function public.real_plan_counts222() returns jsonb language sql stable security definer set search_path = pg_catalog, public, pg_temp as $f$
  select coalesce(jsonb_object_agg(coalesce(plan, 'none'), n), '{}'::jsonb) from (
    select plan, count(*) as n from public.real_customer_accounts where status = 'active' group by plan) s
$f$;
revoke all on function public.real_plan_counts222() from public, anon, authenticated;
grant execute on function public.real_plan_counts222() to service_role;

-- 5) rows that were there before the wall: read only first, move only on his word ---------------------------------------------------------------------
create table if not exists public.revenue_accounts_quarantine222 (
  id          bigserial primary key,
  at          timestamptz not null default now(),
  class       text not null,
  subject     text not null,
  prior_status text,
  row_json    jsonb not null
);
alter table public.revenue_accounts_quarantine222 enable row level security;
alter table public.revenue_accounts_quarantine222 force row level security;
revoke all on public.revenue_accounts_quarantine222 from public, anon, authenticated;
grant select on public.revenue_accounts_quarantine222 to service_role;
do $$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'revenue_accounts_quarantine222' and policyname = 'revenue_accounts_quarantine222_rw') then
    create policy revenue_accounts_quarantine222_rw on public.revenue_accounts_quarantine222 for all using (true) with check (true);
  end if;
end $$;
create or replace function public.revenue_accounts_quarantine_guard222() returns trigger language plpgsql set search_path = pg_catalog, pg_temp as $f$
begin
  raise exception 'public.revenue_accounts_quarantine222 is append-only (% refused)', tg_op using errcode = 'insufficient_privilege';
end $f$;
revoke all on function public.revenue_accounts_quarantine_guard222() from public, anon, authenticated;
drop trigger if exists revenue_accounts_quarantine_frozen on public.revenue_accounts_quarantine222;
create trigger revenue_accounts_quarantine_frozen before update or delete on public.revenue_accounts_quarantine222 for each row execute function public.revenue_accounts_quarantine_guard222();
alter table public.revenue_accounts_quarantine222 enable always trigger revenue_accounts_quarantine_frozen;

create or replace function public.account_class_leaks222() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public, pg_temp as $f$
declare v_rows integer; v_mrr numeric; v_cust integer; v_by jsonb; v_auth_write boolean;
begin
  select count(*), coalesce(sum(case when ra.status = 'active' and ra.mrr_gbp::text ~ '^-?[0-9]+(\.[0-9]+)?$' then ra.mrr_gbp::text::numeric else 0 end), 0)
    into v_rows, v_mrr
    from public.revenue_accounts ra where public.account_class_strict222(ra.company) <> 'real';
  select coalesce(jsonb_object_agg(c, n), '{}'::jsonb) into v_by from (
    select public.account_class_strict222(ra.company) as c, count(*) as n from public.revenue_accounts ra
     where public.account_class_strict222(ra.company) <> 'real' group by 1) s;
  select count(*) into v_cust from public.trial_accounts t join auth.users u on u.id = t.user_id
   where public.account_class_strict222(u.email) <> 'real';
  v_auth_write := has_table_privilege('authenticated', 'public.revenue_accounts', 'insert') or has_table_privilege('authenticated', 'public.revenue_accounts', 'update');
  return jsonb_build_object('revenue_rows_non_real', v_rows, 'revenue_active_mrr_non_real_gbp', v_mrr, 'revenue_rows_by_class', v_by,
                            'trial_accounts_non_real', v_cust, 'wall_refusals_logged', (select count(*) from public.account_class_exclusions),
                            'quarantined_rows', (select count(*) from public.revenue_accounts_quarantine222),
                            'authenticated_can_write_revenue_accounts', v_auth_write);
end $f$;
revoke all on function public.account_class_leaks222() from public, anon, authenticated;
grant execute on function public.account_class_leaks222() to service_role;

-- DRY RUN BY DEFAULT. p_apply = true copies each non-real money row into the quarantine table and sets it to paused (never deletes), one chain line each.
create or replace function public.account_class_quarantine222(p_apply boolean default false) returns jsonb
language plpgsql volatile security definer set search_path = pg_catalog, public, pg_temp set lock_timeout = '2s' set statement_timeout = '30s' as $f$
declare r record; v_n integer := 0; v_mrr numeric := 0; v_list jsonb := '[]'::jsonb;
begin
  for r in select ra.id, ra.company, ra.plan, ra.status, ra.mrr_gbp, public.account_class_strict222(ra.company) as c
             from public.revenue_accounts ra
            where public.account_class_strict222(ra.company) <> 'real' and ra.status <> 'paused' order by ra.company loop
    v_n := v_n + 1;
    v_mrr := v_mrr + case when r.status = 'active' and r.mrr_gbp::text ~ '^-?[0-9]+(\.[0-9]+)?$' then r.mrr_gbp::text::numeric else 0 end;
    v_list := v_list || jsonb_build_object('company', r.company, 'class', r.c, 'plan', r.plan, 'status', r.status, 'mrr_gbp', r.mrr_gbp);
    if p_apply then
      insert into public.revenue_accounts_quarantine222 (class, subject, prior_status, row_json)
        select r.c, lower(btrim(r.company)), r.status, to_jsonb(x) from public.revenue_accounts x where x.id = r.id;
      insert into public.account_class_exclusions (source, subject, class, note) values ('quarantine', left(lower(btrim(r.company)), 320), r.c, 'paused, prior status ' || coalesce(r.status, ''));
      update public.revenue_accounts set status = 'paused' where id = r.id;
    end if;
  end loop;
  return jsonb_build_object('applied', p_apply, 'rows', v_n, 'active_mrr_gbp_removed_from_the_count', v_mrr, 'list', v_list);
end $f$;
revoke all on function public.account_class_quarantine222(boolean) from public, anon, authenticated;
grant execute on function public.account_class_quarantine222(boolean) to service_role;

-- 6) a live probe that writes and ROLLS BACK (used by the selftest below and by CHECK_E222) -----------------------------------------------------------------
create or replace function public.account_class_wall_probe222() returns jsonb
language plpgsql volatile security definer set search_path = pg_catalog, public, pg_temp as $f$
declare v_t text := 'e222.probe.' || floor(extract(epoch from clock_timestamp()))::text || '@anexomail.com'; v_alias text; v_n integer; v_res jsonb;
        v_before bigint; v_after bigint; v_real text := 'e222-real-probe@example.org'; v_job_ok boolean := true;
begin
  v_alias := replace(v_t, '@', '+1@');
  begin
    perform public.register_test_account(v_t, 'E222 probe');
    select count(*) into v_before from public.account_class_exclusions;
    insert into public.revenue_accounts (company, plan, seats, mrr_gbp, status) values (v_t, 'basic', 1, 10, 'active');
    select count(*) into v_n from public.revenue_accounts where company = v_t;
    if v_n <> 0 then raise exception 'E222 probe: a test account reached revenue_accounts'; end if;
    select count(*) into v_after from public.account_class_exclusions;
    if v_after <> v_before + 1 then raise exception 'E222 probe: the refusal was not written to the chain'; end if;
    insert into public.revenue_accounts (company, plan, seats, mrr_gbp, status) values (v_alias, 'basic', 1, 10, 'active');
    if (select count(*) from public.revenue_accounts where company = v_alias) <> 0 then raise exception 'E222 probe: a +tag alias of a test account got through'; end if;
    if to_regclass('public.revenue_jobs') is not null then
      insert into public.revenue_jobs (company, kind, amount_gbp) values (v_t, 'migration', 100);
      if (select count(*) from public.revenue_jobs where company = v_t) <> 0 then raise exception 'E222 probe: a test account reached revenue_jobs'; end if;
    else v_job_ok := false; end if;
    insert into public.revenue_accounts (company, plan, seats, mrr_gbp, status) values (v_real, 'basic', 1, 10, 'active');
    if (select count(*) from public.revenue_accounts where company = v_real) <> 1 then raise exception 'E222 probe: a real company was refused'; end if;
    if not public.account_class_exclusions_verify222() then raise exception 'E222 probe: the chain does not verify'; end if;
    if (select count(*) from public.real_revenue_accounts where company in (v_t, v_alias, v_real)) <> 1 then raise exception 'E222 probe: the real view is wrong'; end if;
    v_res := jsonb_build_object('ok', true, 'test_refused', true, 'plus_alias_refused', true, 'jobs_checked', v_job_ok, 'real_passed', true, 'chain_verifies', true);
    raise exception 'E222_PROBE_ROLLBACK';
  exception when others then
    if sqlerrm <> 'E222_PROBE_ROLLBACK' then raise; end if;
  end;
  return v_res;
end $f$;
revoke all on function public.account_class_wall_probe222() from public, anon, authenticated;
grant execute on function public.account_class_wall_probe222() to service_role;

-- 7) selftest (the probe above; every write is rolled back) ---------------------------------------------------------------------------------------------------------
do $$
declare v jsonb;
begin
  v := public.account_class_wall_probe222();
  if v is null or v ->> 'ok' <> 'true' then raise exception 'E222 selftest failed: %', v; end if;
  raise notice 'E222 selftest: ALL RULES PASSED (rows rolled back): %', v;
end $$;
