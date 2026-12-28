
-- sim-awam-deck.sql (28 Dec 2026, awam P7 K11.3.C): TEST HARNESS ONLY, never run on a real database. The awam objects AD87 must have (companies, switches, CRM tables) in their live shapes, REVOKEd FROM PUBLIC.
-- SCHEMA-FIRST: organisations, org_switches (E224), crm_deals, crm_leads. Every other table AD87 reads may be missing: the door must then say "not connected" with its name.
-- CARRIED FORWARD: AD82 harness (sim-awam-movein.sql).
-- ADVANCE-RESEARCH: [BL-HUB-DECK] none of its own: it only rebuilds live shapes; the research is in AD87.sql.
-- DECISION-READ: docs/claude/FOUNDER-HUB-AWAM-SIDE-LAW-28DEC.md
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD87-check.sql
create table if not exists public.organisations (id uuid primary key default gen_random_uuid(), name text not null, domain text, created_at timestamptz not null default now(), deleted_at timestamptz);
create table if not exists public.org_switches (key text primary key, value jsonb not null default 'true', updated_at timestamptz not null default now());
create table if not exists public.crm_deals (id uuid primary key default gen_random_uuid(), stage text, currency text, value numeric, updated_at timestamptz not null default now());
create table if not exists public.crm_leads (id uuid primary key default gen_random_uuid(), updated_at timestamptz not null default now());
alter table public.org_members add column if not exists status text;
revoke all on public.organisations, public.org_switches, public.crm_deals, public.crm_leads from public;
insert into public.organisations (name, domain) values ('Harness company', 'harness.invalid');
insert into public.org_switches (key, value) values ('crm_writes_enabled', 'false') on conflict (key) do nothing;
insert into public.crm_deals (stage, currency, value) values ('new', 'GBP', 10);
do $f$ declare t text; begin
  foreach t in array array['organisations','org_switches','crm_deals','crm_leads'] loop execute format('alter table public.%I enable row level security', t); execute format('ALTER TABLE public.%I FORCE ROW LEVEL SECURITY', t);
    execute format('drop policy if exists p_harness on public.%I', t); execute format('create policy p_harness on public.%I for all to %I using (true) with check (true)', t, current_user); end loop;
end $f$;
-- SELFTEST (rolls back): the seed rows give AD87 a real company, a switch that says off and one open deal
do $$ begin
  if (select count(*) from public.organisations) < 1 or (select value from public.org_switches where key = 'crm_writes_enabled') <> 'false'::jsonb then raise exception 'harness: the seed rows are missing'; end if;
  insert into public.crm_deals (stage) values ('harness');
  raise exception 'harness selftest passed, rolling back' using errcode = 'P0HD1';
exception when sqlstate 'P0HD1' then raise notice 'sim-awam-deck selftest: passed (rows rolled back)'; end $$;
