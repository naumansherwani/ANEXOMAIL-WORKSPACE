
-- E293 COMPANY WORDS OF THE CRM: ITS OWN CURRENCY, BANK WORDS, STAGES, TARGETS, POLICIES, ONE QUOTE WRITTEN BY TWO PEOPLE, A ROLE THAT ONLY READS, AND THE PACKAGE TABLE AS THE CARDS SAY IT TODAY
--   (awam, phase AW-CRM-SCREEN, order row 3c.3, list docs/claude/E293-PLAN-30DEC.md)
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E293.sql
-- HIS WORD 31 Dec 2026 07:57: "SQL 293 KIS SE RELATED THI 1000+LINES PE LIKHO ... YEH DONO SQL KO JODO E 290 291, 292, 293 294 REFERENCE DO". HIS WORD 30 Dec 2026 11:33: a client's money goes straight to
--   the company; the invoice carries only the company's own bank words; a payment is only written down; every currency; the lines he deleted leave the package table.
-- PLAIN FILE (docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md): pasted once, run once, no parts and no scheduler. A lock is asked for at most 2 seconds and asked again.
-- SCHEMA-FIRST: read before writing: org_members, organisations, org_policies, org_audit_chain, crm_deals, crm_pipelines, crm_pipeline_stages, crm_quotes291, crm_invoices291, crm_payments291, crm_sla_rules291,
--   crm_sales_log291, org_api_keys292, org_holds292, org_networks292, package_features290, package_cards290, package_prices290, package_log290.
-- E-SERIES-READ: E92 (pipelines and stages: a stage has a key and a label; a deal could only hold six fixed keys), E224 (org_audit_chain, org_policies and its on/off door), E225 (install line),
--   E232 (role door: it offers viewer, the type did not hold it), E236 (company context), E269 (rights after the last function), E275 (retry when the catalog is busy), E290 (packages as data, their doors and record),
--   E291 (quotes, invoices, time limits, forecast, sales record), E292 (API keys, legal hold, office networks, stage events, walls only guard).
-- ADVANCE-RESEARCH: [AW-CRM-SCREEN] applied from Rule 52 reading: ISO 4217 (three letters and the number of decimals of each currency, held as data); postgres.ai and xata.io on short locks with a retry;
--   optimistic writing with the value a person saw (compare and set on each part of a text) so two writers never overwrite each other in silence; changed bank words are told to every manager, because
--   a quietly changed bank account on an invoice is the commonest fraud on company mail.
-- WHAT WAS WRONG BEFORE THIS FILE (found 31 Dec 2026 on the copy shaped like his live database):
--   1) an own stage could be written into a pipeline, but no deal could be moved to it: the column knew six words only.
--   2) the role door offers "viewer", the database type did not know it, so the answer was always "role not offered".
--   3) a payment made today was refused between midnight and the change of the day in UTC (Karachi: until 05:00).
--   4) an empty number switched a time limit off and said "saved".
--   5) making or stopping an API key, a legal hold and the office networks were written in the sales record only, not in the audit record a company shows to its auditor.
--   6) the policies page could show a policy, and nothing in the product could write one.
-- NOT IN THIS FILE: next meeting on the dashboard (E293-18, demo first, needs no SQL), lines that only wait for their live look (E293-17).
-- MAIL CONTENT: no door here reads a mail.
-- Idempotent: safe to run twice.

do $sw$ begin
  perform set_config('anexo.e293_install', 'on', false); perform set_config('client_min_messages', 'warning', false);
  perform set_config('lock_timeout', '2s', false);
  perform set_config('anexo.e293_viewer', case when exists (select 1 from pg_enum e join pg_type t on t.oid = e.enumtypid where t.typname = 'org_role' and e.enumlabel = 'viewer') then 'old' else 'new' end, false);
end $sw$;

-- 0) WHY THIS FILE STOPPED ON HIS SERVER (31 Dec 2026 09:22, "canceling statement due to statement timeout" inside trust_guard284) AND THE CURE ----------------------
-- The guard of E284 looks after its walls on every change of structure. To do so it asked trust_drift284, which also works out EVERY signed head of EVERY company again, and then threw
-- that answer away ("not like 'a head does not equal its chain'"). The heads grow every few minutes, so each small change took longer every day and a whole file never ended.
-- The guard now asks the very same walls, rights, rules and doors word for word and only leaves out the sum it threw away: it refuses exactly what it refused before.
-- The heads stay checked by trust_drift284, trust_audit284 and CHECK_E284, untouched. The guard stays armed (ENABLE ALWAYS) the whole time, also while this statement runs.
-- One change of structure still runs under the old guard, so this file may wait longer for a statement; every wait for a lock stays short.
do $t0$ begin perform set_config('statement_timeout', '15min', false); end $t0$;
CREATE OR REPLACE FUNCTION public.trust_guard284()
 RETURNS event_trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $g284$
declare v text; o record;
begin
  if coalesce(current_setting('anexo.e284_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for o in select * from pg_event_trigger_dropped_objects() loop
      if o.object_identity ~ '(trust_packages284|trust_package_history284|trust_receipts284|trust_heads284|trust_domain_facts284|trust_refusals284|trust_[a-z_0-9]*284)' then
        raise exception 'E284 guard: % is part of the trust package and is never dropped', o.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.trust_receipts284') is null then return; end if;
  select string_agg(d.item, '; ') into v from (
  select t || ': row level security not forced' as item from unnest(array['trust_packages284', 'trust_package_history284', 'trust_receipts284', 'trust_heads284', 'trust_domain_facts284', 'trust_refusals284']) t
   where not exists (select 1 from pg_class c where c.oid = ('public.' || t)::regclass and c.relrowsecurity and c.relforcerowsecurity)
  union all
  select t || ': a client role holds a right' from unnest(array['trust_packages284', 'trust_package_history284', 'trust_receipts284', 'trust_heads284', 'trust_domain_facts284', 'trust_refusals284']) t
   where exists (select 1 from pg_roles where rolname = 'anon')
     and (has_table_privilege('anon', 'public.' || t, 'select,insert,update,delete') or has_table_privilege('authenticated', 'public.' || t, 'select,insert,update,delete'))
  union all
  select g.tgname || ': wall not ENABLE ALWAYS' from pg_trigger g
   where g.tgrelid in ('public.trust_packages284'::regclass, 'public.trust_package_history284'::regclass, 'public.trust_receipts284'::regclass, 'public.trust_heads284'::regclass,
                       'public.trust_domain_facts284'::regclass, 'public.trust_refusals284'::regclass)
     and not g.tgisinternal and g.tgenabled <> 'A'
  union all
  select t || ': deny policy missing' from unnest(array['trust_packages284', 'trust_package_history284', 'trust_receipts284', 'trust_heads284', 'trust_domain_facts284', 'trust_refusals284']) t
   where exists (select 1 from pg_roles where rolname = 'anon') and not exists (select 1 from pg_policies p where p.schemaname = 'public' and p.tablename = t and p.permissive = 'RESTRICTIVE')
  union all
  select 'package matrix: ' || k.plan || ' breaks his 11:50 word' from public.trust_packages284 k
   where not public.trust_plan_may284(k.plan) and (k.receipts or k.heads or k.caa_watch or k.mtc_watch or k.key_policy <> 'none')
  union all
  select 'package matrix: six rows expected, ' || count(*)::text || ' found' from public.trust_packages284 having count(*) <> 6
  union all
  select 'package matrix: the ladder is broken between ' || a.plan || ' and ' || b.plan from public.trust_packages284 a join public.trust_packages284 b on public.trust_plan_rank284(a.plan) < public.trust_plan_rank284(b.plan)
   where (a.receipts and not b.receipts) or (a.heads and not b.heads) or (a.caa_watch and not b.caa_watch) or (a.mtc_watch and not b.mtc_watch) or (a.key_policy = 'p384' and b.key_policy <> 'p384')
  union all
  select 'a client role may run ' || p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname ~ '^trust_.*284$' and exists (select 1 from pg_roles where rolname = 'anon')
     and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))
  union all
  select 'a door has no pinned search_path: ' || p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname ~ '^trust_.*284$' and not exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) c where c like 'search_path=%')
  ) d;
  if v is not null then raise exception 'E284 guard: this statement would open a wall of the trust package (%); it is refused', v using errcode = '42501'; end if;
end
$g284$;

-- rights and structure go through this helper: a busy catalog or a busy table is asked again after a short pause, never waited for in front of the readers
create or replace function pg_temp.e293_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 30 then
        raise exception 'E293 step refused: % -- because: % (sqlstate %)', left(p, 160), sqlerrm, sqlstate using errcode = sqlstate;
      end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$;

do $pre$ declare t text; begin
  if to_regclass('public.package_features290') is null then raise exception 'E293 comes last: E290 is not installed yet. Run E290, E291 and E292 first; nothing was changed'; end if;
  if to_regclass('public.crm_outbox291') is null then raise exception 'E293 comes after E291: E291 is not installed yet; nothing was changed'; end if;
  if to_regclass('public.org_holds292') is null then raise exception 'E293 comes after E292: E292 is not installed yet; nothing was changed'; end if;
  foreach t in array array['public.org_members', 'public.org_policies', 'public.org_audit_chain', 'public.crm_deals', 'public.crm_pipelines', 'public.crm_pipeline_stages', 'public.crm_quotes291',
                           'public.crm_invoices291', 'public.crm_payments291', 'public.crm_sla_rules291', 'public.crm_sales_log291', 'public.package_cards290', 'public.package_prices290'] loop
    if to_regclass(t) is null then raise exception 'E293: % is missing; nothing was changed (run the older SQL first)', t; end if;
  end loop;
  foreach t in array array['public.crm_in291(uuid,text,boolean)', 'public.crm_ctx236(uuid)', 'public.crm_log291(uuid,text,text,text,jsonb)', 'public.crm_tell291(uuid,text,text,text,text,text)',
                           'public.crm_invoice_save291(uuid,jsonb)', 'public.crm_invoice_paid291(uuid,jsonb)', 'public.crm_quote_save291(uuid,jsonb)', 'public.crm_sla_save291(uuid,text,integer,integer)',
                           'public.crm_forecast291(uuid)', 'public.crm_deal_kind291(uuid)', 'public.org_chain_append(text,text,text,text,uuid)', 'public.org_ledger_append225(text,text,jsonb)',
                           'public.package_note290(text,text,text,jsonb)', 'public.package_feature_add290(text,text,text,text,text[],text,boolean)', 'public.package_feature_stage290(text,integer,text,boolean)'] loop
    if to_regprocedure(t) is null then raise exception 'E293: the function % is missing; nothing was changed (run the older SQL first)', t; end if;
  end loop;
end $pre$;

-- 1) TABLES ---------------------------------------------------------------------------------------------------------------------------------------------------
-- the currencies of the world (ISO 4217): the letters, the name, the sign a person knows, how many decimals an amount has
create table if not exists public.crm_currencies293 (
  code text primary key check (code ~ '^[A-Z]{3}$'),
  name text not null check (length(name) between 3 and 60),
  sign text not null check (length(sign) between 1 and 5),
  decimals smallint not null check (decimals between 0 and 3),
  top smallint check (top between 1 and 99)
);
-- the editor of the database adds this very line at the END of a file for a table that has none in plain sight, after the install switch is off, and the guard then refuses the whole run (his 31 Dec 19:45 word)
alter table public.crm_currencies293 enable row level security;
-- what a company says once about its money: its currency and the words a client reads on an invoice. Anexomail never holds, moves or asks for money.
create table if not exists public.crm_money293 (
  org_id uuid primary key,
  currency text not null default 'USD' references public.crm_currencies293 (code),
  bank_words text not null default '' check (length(bank_words) <= 2000),
  by_who text not null,
  at timestamptz not null default now()
);
alter table public.crm_money293 enable row level security;
-- his 09:14 word: USD first, the report currency of a company (section 16c)
alter table public.crm_money293 alter column currency set default 'USD';
alter table public.crm_money293 add column if not exists report_currency text not null default 'USD' references public.crm_currencies293 (code);
-- a sales target: one person, one month, one currency
create table if not exists public.crm_targets293 (
  org_id uuid not null,
  person text not null check (person = lower(person) and length(person) between 3 and 254),
  month date not null check (extract(day from month) = 1),
  currency text not null references public.crm_currencies293 (code),
  amount numeric not null check (amount > 0 and amount < 1000000000000),
  by_who text not null,
  at timestamptz not null default now(),
  primary key (org_id, person, month, currency)
);
alter table public.crm_targets293 enable row level security;
-- the moment a deal was won or lost. Before this, the last change of any kind counted as the day it was won
create table if not exists public.crm_deal_ends293 (
  deal_id uuid primary key references public.crm_deals (id) on delete cascade,
  org_id uuid not null,
  how text not null check (how in ('won', 'lost')),
  at timestamptz not null,
  measured boolean not null default true
);
alter table public.crm_deal_ends293 enable row level security;
-- the text of a company policy, every version kept word for word with both hashes
create table if not exists public.org_policy_texts293 (
  policy_id uuid not null references public.org_policies (id) on delete cascade,
  version int not null check (version between 1 and 9999),
  org_id uuid not null,
  words text not null check (length(btrim(words)) between 10 and 20000),
  h256 text not null check (h256 ~ '^[0-9a-f]{64}$'),
  h512 text not null check (h512 ~ '^[0-9a-f]{128}$'),
  by_who text not null,
  at timestamptz not null default now(),
  primary key (policy_id, version)
);
alter table public.org_policy_texts293 enable row level security;
-- who read which version, and when
create table if not exists public.org_policy_reads293 (
  policy_id uuid not null,
  version int not null,
  person text not null,
  org_id uuid not null,
  at timestamptz not null default now(),
  primary key (policy_id, version, person),
  foreign key (policy_id, version) references public.org_policy_texts293 (policy_id, version) on delete cascade
);
alter table public.org_policy_reads293 enable row level security;
-- two people in one quote: every change of one part, in order
create table if not exists public.crm_quote_edits293 (
  quote_id uuid not null references public.crm_quotes291 (id) on delete cascade,
  seq bigint not null,
  org_id uuid not null,
  who text not null,
  part text not null check (part ~ '^(title|tax_percent|valid_until|intro:([0-9]{1,3}|add)|line:([0-9]{1,3}|add))$'),
  was text,
  is_now text,
  client_id text not null check (client_id ~ '^[A-Za-z0-9_-]{8,64}$'),
  version int not null,
  at timestamptz not null default now(),
  primary key (quote_id, seq),
  unique (quote_id, client_id)
);
alter table public.crm_quote_edits293 enable row level security;
-- who has the quote open now, and in which part his cursor stands
create table if not exists public.crm_quote_here293 (
  quote_id uuid not null references public.crm_quotes291 (id) on delete cascade,
  who text not null,
  org_id uuid not null,
  part text not null default '' check (length(part) <= 20),
  at timestamptz not null default now(),
  primary key (quote_id, who)
);
alter table public.crm_quote_here293 enable row level security;
-- a line that left a package: kept word for word with his reason, never deleted
create table if not exists public.package_left293 (
  feat text primary key,
  area text not null,
  words text not null,
  from_plan text not null,
  stage smallint not null,
  cards jsonb not null,
  word text not null check (length(btrim(word)) between 10 and 400),
  at timestamptz not null default now()
);
alter table public.package_left293 enable row level security;

create or replace function public.crm_tables293() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['crm_currencies293', 'crm_money293', 'crm_targets293', 'crm_deal_ends293', 'org_policy_texts293', 'org_policy_reads293', 'crm_quote_edits293', 'crm_quote_here293', 'package_left293']
$$;

-- 2) WALLS: forced row security, a deny rule for the browser roles, no emptying, and four records that are written once ----------------------------------------
create or replace function public.crm_empty_wall293() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  raise exception 'E293: % can not be emptied', tg_table_name using errcode = 'P0E93';
end $$;
create or replace function public.crm_once_wall293() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  -- a company that is deleted takes its rows with it (the parent row is already gone then); nobody else removes one
  if tg_op = 'DELETE' then
    if tg_table_name = 'org_policy_texts293' and not exists (select 1 from public.org_policies p where p.id = (to_jsonb(old) ->> 'policy_id')::uuid) then return old; end if;
    if tg_table_name = 'org_policy_reads293' and not exists (select 1 from public.org_policy_texts293 p where p.policy_id = (to_jsonb(old) ->> 'policy_id')::uuid) then return old; end if;
    if tg_table_name = 'crm_quote_edits293' and (not exists (select 1 from public.crm_quotes291 q where q.id = (to_jsonb(old) ->> 'quote_id')::uuid) or (to_jsonb(old) ->> 'at')::timestamptz < now() - interval '90 days') then return old; end if;
  end if;
  raise exception 'E293: a line of % is written once and never changed (% refused)', tg_table_name, tg_op using errcode = 'P0E93';
end $$;

do $w$ declare t text; w text; begin
  foreach t in array public.crm_tables293() loop
    if not exists (select 1 from pg_policy where polrelid = to_regclass('public.' || t) and polname = 'deny293') then
      perform pg_temp.e293_ddl(format('create policy deny293 on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t));
    end if;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'empty293') then
      perform pg_temp.e293_ddl(format('create trigger empty293 before truncate on public.%I for each statement execute function public.crm_empty_wall293()', t));
    end if;
    if t in ('org_policy_texts293', 'org_policy_reads293', 'crm_quote_edits293', 'package_left293') and not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'once293') then
      perform pg_temp.e293_ddl(format('create trigger once293 before update or delete on public.%I for each row execute function public.crm_once_wall293()', t));
    end if;
    select concat_ws(', ',
        case when not (c.relrowsecurity and c.relforcerowsecurity) then 'enable row level security, force row level security' end,
        (select string_agg(format('enable always trigger %I', g.tgname), ', ') from pg_trigger g where g.tgrelid = c.oid and g.tgname in ('empty293', 'once293') and g.tgenabled <> 'A'))
      into w from pg_class c where c.oid = to_regclass('public.' || t);
    if w <> '' then perform pg_temp.e293_ddl(format('alter table public.%I ', t) || w); end if;
  end loop;
end $w$;

-- 3) THE CURRENCIES OF THE WORLD (top = the order in the list a person sees first) ----------------------------------------------------------------------------
insert into public.crm_currencies293 (code, name, sign, decimals, top) values
  ('AED', 'UAE dirham', 'AED', 2, 4),
  ('AFN', 'Afghan afghani', 'Af', 2, null),
  ('ALL', 'Albanian lek', 'L', 2, null),
  ('AMD', 'Armenian dram', '֏', 2, null),
  ('AOA', 'Angolan kwanza', 'Kz', 2, null),
  ('ARS', 'Argentine peso', 'AR$', 2, null),
  ('AUD', 'Australian dollar', 'A$', 2, 10),
  ('AWG', 'Aruban florin', 'Afl.', 2, null),
  ('AZN', 'Azerbaijani manat', '₼', 2, null),
  ('BAM', 'Bosnia and Herzegovina convertible mark', 'KM', 2, null),
  ('BBD', 'Barbados dollar', 'Bds$', 2, null),
  ('BDT', 'Bangladeshi taka', '৳', 2, 30),
  ('BHD', 'Bahraini dinar', 'BD', 3, null),
  ('BIF', 'Burundian franc', 'FBu', 0, null),
  ('BMD', 'Bermudian dollar', 'BD$', 2, null),
  ('BND', 'Brunei dollar', 'B$', 2, null),
  ('BOB', 'Bolivian boliviano', 'Bs', 2, null),
  ('BRL', 'Brazilian real', 'R$', 2, 24),
  ('BSD', 'Bahamian dollar', 'BS$', 2, null),
  ('BTN', 'Bhutanese ngultrum', 'Nu.', 2, null),
  ('BWP', 'Botswana pula', 'P', 2, null),
  ('BYN', 'Belarusian ruble', 'Br', 2, null),
  ('BZD', 'Belize dollar', 'BZ$', 2, null),
  ('CAD', 'Canadian dollar', 'C$', 2, 9),
  ('CDF', 'Congolese franc', 'FC', 2, null),
  ('CHF', 'Swiss franc', 'CHF', 2, 8),
  ('CLP', 'Chilean peso', 'CL$', 0, null),
  ('CNY', 'Chinese yuan', 'CN¥', 2, 12),
  ('COP', 'Colombian peso', 'CO$', 2, null),
  ('CRC', 'Costa Rican colon', '₡', 2, null),
  ('CUP', 'Cuban peso', 'CU$', 2, null),
  ('CVE', 'Cape Verdean escudo', 'Esc', 2, null),
  ('CZK', 'Czech koruna', 'Kč', 2, null),
  ('DJF', 'Djiboutian franc', 'Fdj', 0, null),
  ('DKK', 'Danish krone', 'kr', 2, 22),
  ('DOP', 'Dominican peso', 'RD$', 2, null),
  ('DZD', 'Algerian dinar', 'DA', 2, null),
  ('EGP', 'Egyptian pound', 'E£', 2, null),
  ('ERN', 'Eritrean nakfa', 'Nfk', 2, null),
  ('ETB', 'Ethiopian birr', 'Br', 2, null),
  ('EUR', 'Euro', '€', 2, 3),
  ('FJD', 'Fijian dollar', 'FJ$', 2, null),
  ('FKP', 'Falkland Islands pound', 'FK£', 2, null),
  ('GBP', 'Pound sterling', '£', 2, 2),
  ('GEL', 'Georgian lari', '₾', 2, null),
  ('GHS', 'Ghanaian cedi', 'GH₵', 2, null),
  ('GIP', 'Gibraltar pound', 'GI£', 2, null),
  ('GMD', 'Gambian dalasi', 'D', 2, null),
  ('GNF', 'Guinean franc', 'FG', 0, null),
  ('GTQ', 'Guatemalan quetzal', 'Q', 2, null),
  ('GYD', 'Guyanese dollar', 'GY$', 2, null),
  ('HKD', 'Hong Kong dollar', 'HK$', 2, 14),
  ('HNL', 'Honduran lempira', 'L', 2, null),
  ('HTG', 'Haitian gourde', 'G', 2, null),
  ('HUF', 'Hungarian forint', 'Ft', 2, null),
  ('IDR', 'Indonesian rupiah', 'Rp', 2, 28),
  ('ILS', 'Israeli new shekel', '₪', 2, null),
  ('INR', 'Indian rupee', '₹', 2, 7),
  ('IQD', 'Iraqi dinar', 'ID', 3, null),
  ('IRR', 'Iranian rial', 'IRR', 2, null),
  ('ISK', 'Icelandic krona', 'kr', 0, null),
  ('JMD', 'Jamaican dollar', 'J$', 2, null),
  ('JOD', 'Jordanian dinar', 'JD', 3, null),
  ('JPY', 'Japanese yen', '¥', 0, 11),
  ('KES', 'Kenyan shilling', 'KSh', 2, null),
  ('KGS', 'Kyrgyz som', 'som', 2, null),
  ('KHR', 'Cambodian riel', '៛', 2, null),
  ('KMF', 'Comorian franc', 'CF', 0, null),
  ('KPW', 'North Korean won', 'KPW', 2, null),
  ('KRW', 'South Korean won', '₩', 0, 26),
  ('KWD', 'Kuwaiti dinar', 'KD', 3, 16),
  ('KYD', 'Cayman Islands dollar', 'CI$', 2, null),
  ('KZT', 'Kazakhstani tenge', '₸', 2, null),
  ('LAK', 'Lao kip', '₭', 2, null),
  ('LBP', 'Lebanese pound', 'LL', 2, null),
  ('LKR', 'Sri Lankan rupee', 'LKR', 2, null),
  ('LRD', 'Liberian dollar', 'L$', 2, null),
  ('LSL', 'Lesotho loti', 'L', 2, null),
  ('LYD', 'Libyan dinar', 'LD', 3, null),
  ('MAD', 'Moroccan dirham', 'DH', 2, null),
  ('MDL', 'Moldovan leu', 'L', 2, null),
  ('MGA', 'Malagasy ariary', 'Ar', 2, null),
  ('MKD', 'Macedonian denar', 'den', 2, null),
  ('MMK', 'Myanmar kyat', 'K', 2, null),
  ('MNT', 'Mongolian tugrik', '₮', 2, null),
  ('MOP', 'Macanese pataca', 'MOP$', 2, null),
  ('MRU', 'Mauritanian ouguiya', 'UM', 2, null),
  ('MUR', 'Mauritian rupee', 'MUR', 2, null),
  ('MVR', 'Maldivian rufiyaa', 'Rf', 2, null),
  ('MWK', 'Malawian kwacha', 'MK', 2, null),
  ('MXN', 'Mexican peso', 'MX$', 2, 25),
  ('MYR', 'Malaysian ringgit', 'RM', 2, 27),
  ('MZN', 'Mozambican metical', 'MT', 2, null),
  ('NAD', 'Namibian dollar', 'N$', 2, null),
  ('NGN', 'Nigerian naira', '₦', 2, null),
  ('NIO', 'Nicaraguan cordoba', 'C$', 2, null),
  ('NOK', 'Norwegian krone', 'kr', 2, 21),
  ('NPR', 'Nepalese rupee', 'NPR', 2, null),
  ('NZD', 'New Zealand dollar', 'NZ$', 2, 19),
  ('OMR', 'Omani rial', 'OMR', 3, null),
  ('PAB', 'Panamanian balboa', 'B/.', 2, null),
  ('PEN', 'Peruvian sol', 'S/', 2, null),
  ('PGK', 'Papua New Guinean kina', 'K', 2, null),
  ('PHP', 'Philippine peso', '₱', 2, null),
  ('PKR', 'Pakistani rupee', 'Rs', 2, 6),
  ('PLN', 'Polish zloty', 'zł', 2, 23),
  ('PYG', 'Paraguayan guarani', '₲', 0, null),
  ('QAR', 'Qatari riyal', 'QR', 2, 15),
  ('RON', 'Romanian leu', 'lei', 2, null),
  ('RSD', 'Serbian dinar', 'din.', 2, null),
  ('RUB', 'Russian ruble', '₽', 2, null),
  ('RWF', 'Rwandan franc', 'FRw', 0, null),
  ('SAR', 'Saudi riyal', 'SR', 2, 5),
  ('SBD', 'Solomon Islands dollar', 'SI$', 2, null),
  ('SCR', 'Seychellois rupee', 'SCR', 2, null),
  ('SDG', 'Sudanese pound', 'SDG', 2, null),
  ('SEK', 'Swedish krona', 'kr', 2, 20),
  ('SGD', 'Singapore dollar', 'S$', 2, 13),
  ('SHP', 'Saint Helena pound', 'SH£', 2, null),
  ('SLE', 'Sierra Leonean leone', 'Le', 2, null),
  ('SOS', 'Somali shilling', 'Sh', 2, null),
  ('SRD', 'Surinamese dollar', 'SR$', 2, null),
  ('SSP', 'South Sudanese pound', 'SSP', 2, null),
  ('STN', 'Sao Tome and Principe dobra', 'Db', 2, null),
  ('SYP', 'Syrian pound', 'LS', 2, null),
  ('SZL', 'Swazi lilangeni', 'E', 2, null),
  ('THB', 'Thai baht', '฿', 2, 29),
  ('TJS', 'Tajikistani somoni', 'SM', 2, null),
  ('TMT', 'Turkmenistani manat', 'm', 2, null),
  ('TND', 'Tunisian dinar', 'DT', 3, null),
  ('TOP', 'Tongan paanga', 'T$', 2, null),
  ('TRY', 'Turkish lira', '₺', 2, 17),
  ('TTD', 'Trinidad and Tobago dollar', 'TT$', 2, null),
  ('TWD', 'New Taiwan dollar', 'NT$', 2, null),
  ('TZS', 'Tanzanian shilling', 'TSh', 2, null),
  ('UAH', 'Ukrainian hryvnia', '₴', 2, null),
  ('UGX', 'Ugandan shilling', 'USh', 0, null),
  ('USD', 'US dollar', '$', 2, 1),
  ('UYU', 'Uruguayan peso', '$U', 2, null),
  ('UZS', 'Uzbekistani som', 'soʻm', 2, null),
  ('VES', 'Venezuelan bolivar', 'Bs.', 2, null),
  ('VND', 'Vietnamese dong', '₫', 0, null),
  ('VUV', 'Vanuatu vatu', 'VT', 0, null),
  ('WST', 'Samoan tala', 'WS$', 2, null),
  ('XAF', 'Central African CFA franc', 'FCFA', 0, null),
  ('XCD', 'East Caribbean dollar', 'EC$', 2, null),
  ('XOF', 'West African CFA franc', 'CFA', 0, null),
  ('XPF', 'CFP franc', '₣', 0, null),
  ('YER', 'Yemeni rial', 'YER', 2, null),
  ('ZAR', 'South African rand', 'R', 2, 18),
  ('ZMW', 'Zambian kwacha', 'ZK', 2, null)
on conflict (code) do update set name = excluded.name, sign = excluded.sign, decimals = excluded.decimals, top = excluded.top
  where (crm_currencies293.name, crm_currencies293.sign, crm_currencies293.decimals, crm_currencies293.top) is distinct from (excluded.name, excluded.sign, excluded.decimals, excluded.top);

-- 4) THE COMPANY'S MONEY WORDS --------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_currency293(p_org uuid) returns text language sql stable security definer set search_path = pg_catalog, public as $$
  select coalesce((select m.currency from public.crm_money293 m where m.org_id = p_org), 'USD')
$$;
-- true when every amount fits the currency: a yen or a won has no part after the point
create or replace function public.crm_amounts_ok293(p_lines jsonb, p_currency text) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$
  select case
    when not exists (select 1 from public.crm_currencies293 c where c.code = p_currency) then false
    when jsonb_typeof(p_lines) is distinct from 'array' then true  -- the older door names the fault of a wrong list itself
    else not exists (select 1 from jsonb_array_elements(p_lines) x, public.crm_currencies293 c
                      where c.code = p_currency and c.decimals = 0 and coalesce(x ->> 'price', '') ~ '\.\d*[1-9]')
  end
$$;

-- read it (everybody of the company) or change it (currency: owner or admin; bank words: the owner alone)
create or replace function public.crm_money293(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; me text; old_ public.crm_money293; w text; cur text; m text;
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  org := (c ->> 'org_id')::uuid; me := c ->> 'email';
  if p ? 'report_currency' then
    if c ->> 'role' not in ('owner', 'admin') then return public.crm_no291('managers_only'); end if;
    if not exists (select 1 from public.crm_currencies293 where code = p ->> 'report_currency') then return public.crm_no291('currency_not_known'); end if;
    perform pg_advisory_xact_lock(hashtextextended('crm_money293:' || org::text, 0));
    if public.crm_report_currency293(org) is distinct from p ->> 'report_currency' then
      -- the line is written first, so it names the currency before the change
      perform public.crm_log291(org, 'money.report_currency', me, p ->> 'report_currency', jsonb_build_object('before', public.crm_report_currency293(org)));
      insert into public.crm_money293 (org_id, report_currency, by_who) values (org, p ->> 'report_currency', me)
        on conflict (org_id) do update set report_currency = excluded.report_currency, by_who = excluded.by_who, at = now();
    end if;
  end if;
  if p ? 'currency' or p ? 'bank_words' then
    if c ->> 'role' not in ('owner', 'admin') then return public.crm_no291('managers_only'); end if;
    if p ? 'bank_words' and c ->> 'role' <> 'owner' then return public.crm_no291('owner_only'); end if;
    perform pg_advisory_xact_lock(hashtextextended('crm_money293:' || org::text, 0));
    select * into old_ from public.crm_money293 where org_id = org;
    cur := coalesce(p ->> 'currency', old_.currency, 'USD');
    if not exists (select 1 from public.crm_currencies293 where code = cur) then return public.crm_no291('currency_not_known'); end if;
    w := case when p ? 'bank_words' then btrim(regexp_replace(coalesce(p ->> 'bank_words', ''), E'\r\n?', E'\n', 'g')) else coalesce(old_.bank_words, '') end;
    if length(w) > 2000 or w ~ '[\x01-\x08\x0B-\x1F\x7F]' then return public.crm_no291('words_too_long_or_not_readable'); end if;
    if old_.org_id is not null and old_.currency = cur and old_.bank_words = w then return public.crm_money_view293(org, c ->> 'role') || '{"same":true}'; end if;
    insert into public.crm_money293 (org_id, currency, bank_words, by_who) values (org, cur, w, me)
      on conflict (org_id) do update set currency = excluded.currency, bank_words = excluded.bank_words, by_who = excluded.by_who, at = now();
    if old_.currency is distinct from cur then
      perform public.crm_log291(org, 'money.currency', me, cur, jsonb_build_object('before', coalesce(old_.currency, 'USD')));
    end if;
    if coalesce(old_.bank_words, '') <> w then
      -- the record carries the hashes and never the account number; every manager is told, because changed bank words are how invoices are stolen
      perform public.crm_log291(org, 'money.bank_words', me, null, jsonb_build_object(
        'before256', encode(sha256(convert_to(coalesce(old_.bank_words, ''), 'UTF8')), 'hex'), 'now256', encode(sha256(convert_to(w, 'UTF8')), 'hex'),
        'now512', encode(sha512(convert_to(w, 'UTF8')), 'hex')));
      for m in select * from public.crm_managers291(org) loop
        perform public.crm_tell291(org, m, 'money', 'The bank words on your invoices were changed by ' || me || '. If this was not agreed, change them back now.', null,
                                   'bank:' || encode(sha256(convert_to(w || clock_timestamp()::text, 'UTF8')), 'hex'));
      end loop;
    end if;
  end if;
  return public.crm_money_view293(org, c ->> 'role');
end $$;
create or replace function public.crm_money_view293(p_org uuid, p_role text) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', true, 'currency', public.crm_currency293(p_org),
    'sign', (select c.sign from public.crm_currencies293 c where c.code = public.crm_currency293(p_org)),
    'decimals', (select c.decimals from public.crm_currencies293 c where c.code = public.crm_currency293(p_org)),
    'bank_words', coalesce((select m.bank_words from public.crm_money293 m where m.org_id = p_org), ''),
    'changed_by', (select m.by_who from public.crm_money293 m where m.org_id = p_org), 'changed_at', (select m.at from public.crm_money293 m where m.org_id = p_org),
    'report_currency', coalesce((select m.report_currency from public.crm_money293 m where m.org_id = p_org), 'USD'),
    'may_change_currency', p_role in ('owner', 'admin'), 'may_change_bank_words', p_role = 'owner',
    'note', 'Your client pays you, on your own account. Anexomail never holds or moves the money.')
$$;
-- the list for the Currency option: the top ones first, then by name
create or replace function public.crm_currency_list293() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', true, 'currencies', (select jsonb_agg(jsonb_build_object('code', code, 'name', name, 'sign', sign, 'decimals', decimals, 'top', top is not null) order by top nulls last, name)
                                                         from public.crm_currencies293))
$$;

-- 5) AN INVOICE AND A QUOTE TAKE THE COMPANY'S OWN CURRENCY AND BANK WORDS -------------------------------------------------------------------------------------
create or replace function public.crm_invoice_save293(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; q jsonb := coalesce(p, '{}');
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if coalesce(q ->> 'currency', '') = '' then q := q || jsonb_build_object('currency', public.crm_currency293(org)); end if;
  if btrim(coalesce(q ->> 'pay_words', '')) = '' then q := q || jsonb_build_object('pay_words', coalesce((select bank_words from public.crm_money293 where org_id = org), '')); end if;
  if q ->> 'quote_id' is null and not public.crm_amounts_ok293(q -> 'lines', q ->> 'currency') then return public.crm_no291('amount_does_not_fit_the_currency'); end if;
  return public.crm_invoice_save291(p_user, q);
end $$;
create or replace function public.crm_quote_save293(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); q jsonb := coalesce(p, '{}');
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  if coalesce(q ->> 'currency', '') = '' then q := q || jsonb_build_object('currency', public.crm_currency293((c ->> 'org_id')::uuid)); end if;
  if not public.crm_amounts_ok293(q -> 'lines', q ->> 'currency') then return public.crm_no291('amount_does_not_fit_the_currency'); end if;
  return public.crm_quote_save291(p_user, q);
end $$;

-- 6) A PAYMENT IS WRITTEN DOWN ON THE CUSTOMER'S OWN DAY -------------------------------------------------------------------------------------------------------
-- the zone is tried, not guessed: an unknown name gives the day of UTC
create or replace function public.crm_today293(p_zone text) returns date language plpgsql stable set search_path = pg_catalog as $$
begin
  if coalesce(p_zone, '') !~ '^[A-Za-z]+([_+-][A-Za-z0-9]+)*(/[A-Za-z0-9_+-]+){0,2}$' then return (now() at time zone 'UTC')::date; end if;
  return (now() at time zone p_zone)::date;
exception when others then return (now() at time zone 'UTC')::date;
end $$;
create or replace function public.crm_invoice_paid293(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare was text := current_setting('TimeZone'); today date := public.crm_today293(p ->> 'tz'); d date := public.crm_date291(p ->> 'paid_on'); r jsonb;
begin
  if coalesce(p ->> 'paid_on', '') <> '' and d is null then return public.crm_no291('day_not_understood'); end if;
  if d > today then return public.crm_no291('day_is_still_to_come') || jsonb_build_object('today', today); end if;
  if d < today - 3660 then return public.crm_no291('day_not_understood'); end if;
  -- the older door compares with the day of the database clock: it is given the customer's own zone for this one call and put back after it
  if public.crm_today293(p ->> 'tz') <> (now() at time zone 'UTC')::date then perform set_config('TimeZone', p ->> 'tz', true); end if;
  begin
    r := public.crm_invoice_paid291(p_user, p || jsonb_build_object('paid_on', coalesce(d, today)));
  exception when others then perform set_config('TimeZone', was, true); raise;
  end;
  perform set_config('TimeZone', was, true);
  return r;
end $$;

-- 7) A TIME LIMIT GOES OFF ONLY BY THE WORD "Turn off" ---------------------------------------------------------------------------------------------------------
create or replace function public.crm_sla_save293(p_user uuid, p_kind text, p_hours int, p_warn int, p_word text default null) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb; r jsonb; had public.crm_sla_rules291;
begin
  if p_hours is null and p_word is distinct from 'Turn off' then return public.crm_no291('number_needed_or_turn_off'); end if;
  if p_hours is not null and p_word is not null then return public.crm_no291('number_or_turn_off_not_both'); end if;
  c := public.crm_ctx236(p_user);
  if (c ->> 'ok')::boolean then select * into had from public.crm_sla_rules291 where org_id = (c ->> 'org_id')::uuid and kind = p_kind; end if;
  r := public.crm_sla_save291(p_user, p_kind, p_hours, p_warn);
  if (r ->> 'ok')::boolean then
    perform public.crm_log291((c ->> 'org_id')::uuid, case when p_hours is null then 'limit.off' else 'limit.set' end, c ->> 'email', p_kind,
                              jsonb_build_object('before', had.hours, 'hours', p_hours, 'warn', p_warn));
  end if;
  return r;
end $$;

-- 8) A SALES TARGET FOR EACH PERSON, AND THE FORECAST AGAINST IT ------------------------------------------------------------------------------------------------
create or replace function public.crm_month293(p text) returns date language plpgsql immutable set search_path = pg_catalog as $$
begin
  if coalesce(p, '') !~ '^20\d{2}-(0[1-9]|1[0-2])$' then return null; end if;
  return (p || '-01')::date;
exception when others then return null;
end $$;
create or replace function public.crm_target_save293(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.forecast_view_expected_revenue_by_month_per', true); org uuid; who text := public.crm_mail291(p ->> 'person'); m date := public.crm_month293(p ->> 'month');
  cur text; a numeric; n int := case when coalesce(p ->> 'months', '1') ~ '^\d{1,2}$' then coalesce(p ->> 'months', '1')::int end;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if not (c ->> 'manager')::boolean then return public.crm_no291('managers_only'); end if;
  if who is null or not public.crm_member291(org, who) then return public.crm_no291('person_not_in_company'); end if;
  if m is null or n is null or n not between 1 and 12 then return public.crm_no291('month_not_understood'); end if;
  cur := coalesce(nullif(p ->> 'currency', ''), public.crm_currency293(org));
  if not exists (select 1 from public.crm_currencies293 where code = cur) then return public.crm_no291('currency_not_known'); end if;
  if p ->> 'word' = 'Remove' then
    delete from public.crm_targets293 where org_id = org and person = who and currency = cur and month >= m and month < m + make_interval(months => n);
    if not found then return public.crm_no291('not_found'); end if;
    perform public.crm_log291(org, 'target.removed', c ->> 'email', who, jsonb_build_object('month', p ->> 'month', 'months', n, 'currency', cur));
    return '{"ok":true}';
  end if;
  a := case when coalesce(p ->> 'amount', '') ~ '^\d{1,12}(\.\d{1,2})?$' then (p ->> 'amount')::numeric end;
  if a is null or a <= 0 then return public.crm_no291('amount_not_possible'); end if;
  insert into public.crm_targets293 (org_id, person, month, currency, amount, by_who)
    select org, who, (m + make_interval(months => g))::date, cur, a, c ->> 'email' from generate_series(0, n - 1) g
    on conflict (org_id, person, month, currency) do update set amount = excluded.amount, by_who = excluded.by_who, at = now();
  perform public.crm_log291(org, 'target.set', c ->> 'email', who, jsonb_build_object('month', p ->> 'month', 'months', n, 'currency', cur, 'amount', a));
  return jsonb_build_object('ok', true, 'months', n);
end $$;
-- everybody sees his own line, a manager sees every line. No target = no percent, never a made-up hundred
create or replace function public.crm_forecast293(p_user uuid, p_month text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.forecast_view_expected_revenue_by_month_per'); org uuid; m date := coalesce(public.crm_month293(p_month), date_trunc('month', now())::date); mg boolean; me text; r jsonb;
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  if coalesce(p_month, '') <> '' and public.crm_month293(p_month) is null then return public.crm_no291('month_not_understood'); end if;
  org := (c ->> 'org_id')::uuid; mg := (c ->> 'manager')::boolean; me := c ->> 'email';
  r := case when mg then public.crm_forecast291(p_user) else '{"ok":true}'::jsonb end;
  return r || jsonb_build_object('month', to_char(m, 'YYYY-MM'), 'measured_since', (select min(e.at) from public.crm_deal_ends293 e where e.org_id = org and e.measured),
    'people', (
      with d as (select x.*, lower(x.owner) who from public.crm_deal_kind291(org) x),
      w as (select d.who, d.currency, sum(d.value) won, count(*) n from d join public.crm_deal_ends293 e on e.deal_id = d.id and e.how = 'won' where d.kind = 'won' and e.at >= m and e.at < m + interval '1 month' group by 1, 2),
      o as (select d.who, d.currency, round(sum(d.value * d.chance / 100), 2) expected, sum(d.value) open_value, count(*) n from d where d.kind = 'open' and d.due >= m and d.due < m + interval '1 month' group by 1, 2),
      t as (select person who, currency, amount from public.crm_targets293 where org_id = org and month = m),
      k as (select who, currency from w union select who, currency from o union select who, currency from t)
      select coalesce(jsonb_agg(jsonb_build_object('person', k.who, 'currency', k.currency, 'target', t.amount, 'won', coalesce(w.won, 0), 'won_deals', coalesce(w.n, 0), 'expected', coalesce(o.expected, 0),
               'open_value', coalesce(o.open_value, 0), 'reached_percent', case when t.amount > 0 then round(coalesce(w.won, 0) * 100 / t.amount, 1) end,
               'still_needed', case when t.amount is not null then greatest(t.amount - coalesce(w.won, 0), 0) end,
               'on_track', case when t.amount is not null then coalesce(w.won, 0) + coalesce(o.expected, 0) >= t.amount end) order by coalesce(w.won, 0) desc, k.who, k.currency), '[]')
        from k left join t using (who, currency) left join w using (who, currency) left join o using (who, currency) where mg or k.who = me));
end $$;

-- 9) THE COMPANY'S OWN POLICIES ---------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_policy_save293(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; me text; pid uuid := public.crm_uuid291(p ->> 'id'); nm text := btrim(coalesce(p ->> 'name', '')); w text := btrim(regexp_replace(coalesce(p ->> 'words', ''), E'\r\n?', E'\n', 'g'));
  k text := coalesce(p ->> 'kind', 'access'); v int; last_ text; isnew boolean := false;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; me := c ->> 'email';
  if c ->> 'role' not in ('owner', 'admin') then return public.crm_no291('managers_only'); end if;
  if length(nm) not between 3 and 80 then return public.crm_no291('name_needed'); end if;
  if length(w) not between 10 and 20000 then return public.crm_no291('words_needed'); end if;
  if k not in ('access', 'retention', 'sending', 'device', 'sharing') then return public.crm_no291('unknown_kind'); end if;
  perform pg_advisory_xact_lock(hashtextextended('org_policy293:' || org::text, 0));
  if exists (select 1 from public.org_policies where org_id = org and lower(btrim(name)) = lower(nm) and id is distinct from pid) then return public.crm_no291('name_is_used'); end if;
  if pid is null then
    if (select count(*) from public.org_policies where org_id = org) >= 200 then return public.crm_no291('too_many_policies'); end if;
    insert into public.org_policies (organisation_id, org_id, name, kind, description, enabled, updated_at) values (org, org, nm, k, left(w, 300), true, now()) returning id into pid;
    isnew := true;
  else
    update public.org_policies set name = nm, kind = k, description = left(w, 300), updated_at = now() where id = pid and org_id = org;
    if not found then return public.crm_no291('not_found'); end if;
  end if;
  select version, words into v, last_ from public.org_policy_texts293 where policy_id = pid order by version desc limit 1;
  if last_ is distinct from w then
    v := coalesce(v, 0) + 1;
    insert into public.org_policy_texts293 (policy_id, version, org_id, words, h256, h512, by_who)
      values (pid, v, org, w, encode(sha256(convert_to(w, 'UTF8')), 'hex'), encode(sha512(convert_to(w, 'UTF8')), 'hex'), me);
    perform public.org_chain_append(me, case when isnew then 'policy.create' else 'policy.words' end, pid::text || ' v' || v, null, org);
  end if;
  return jsonb_build_object('ok', true, 'id', pid, 'version', v, 'same_words', last_ is not distinct from w);
end $$;
-- a person says "I have read it" to the version he saw; an older version is refused, so nobody agrees to words that have changed
create or replace function public.org_policy_read293(p_user uuid, p_id uuid, p_version int) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; v int;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  select max(t.version) into v from public.org_policy_texts293 t join public.org_policies o on o.id = t.policy_id and o.enabled where t.policy_id = p_id and t.org_id = org;
  if v is null then return public.crm_no291('not_found'); end if;
  if v is distinct from p_version then return public.crm_no291('the_words_have_changed') || jsonb_build_object('version', v); end if;
  insert into public.org_policy_reads293 (policy_id, version, person, org_id) values (p_id, v, c ->> 'email', org) on conflict do nothing;
  if not found then return '{"ok":true,"already":true}'; end if;
  perform public.org_chain_append(c ->> 'email', 'policy.read', p_id::text || ' v' || v, null, org);
  return '{"ok":true}';
end $$;
create or replace function public.org_policy_list293(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; mg boolean; me text; total int;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; mg := c ->> 'role' in ('owner', 'admin'); me := c ->> 'email';
  select count(distinct lower(email)) into total from public.org_members where org_id = org and coalesce(status, 'active') = 'active' and coalesce(email, '') <> '';
  return jsonb_build_object('ok', true, 'manager', mg, 'people', total, 'policies', (
    select coalesce(jsonb_agg(jsonb_build_object('id', o.id, 'name', o.name, 'kind', o.kind, 'enabled', o.enabled, 'version', t.version, 'words', t.words, 'sha256', t.h256, 'sha512', t.h512, 'by', t.by_who, 'at', t.at,
             'i_have_read_it', exists (select 1 from public.org_policy_reads293 r where r.policy_id = o.id and r.version = t.version and r.person = me))
             || case when mg then jsonb_build_object('read_by', (select count(*) from public.org_policy_reads293 r join public.org_members m on m.org_id = org and lower(m.email) = r.person and coalesce(m.status, 'active') = 'active' where r.policy_id = o.id and r.version = t.version),
                  'still_to_read', (select coalesce(jsonb_agg(x.e order by x.e), '[]') from (select distinct lower(m.email) e from public.org_members m where m.org_id = org and coalesce(m.status, 'active') = 'active' and coalesce(m.email, '') <> ''
                       and not exists (select 1 from public.org_policy_reads293 r where r.policy_id = o.id and r.version = t.version and r.person = lower(m.email)) order by 1 limit 50) x)) else '{}'::jsonb end order by o.name), '[]')
      from public.org_policies o join lateral (select * from public.org_policy_texts293 z where z.policy_id = o.id order by z.version desc limit 1) t on true where o.org_id = org and (o.enabled or mg)));
end $$;

-- 10) TWO PEOPLE WRITE ONE QUOTE --------------------------------------------------------------------------------------------------------------------------------
-- a part is changed only when it still says what the writer saw; otherwise he gets the new words and nothing is lost. Parts: title, tax_percent, valid_until, intro:N (paragraph N), intro:add, line:N, line:add
create or replace function public.crm_quote_part293(q jsonb, p_part text) returns text language plpgsql immutable set search_path = pg_catalog, public as $$
declare n int := case when p_part ~ ':[0-9]+$' then split_part(p_part, ':', 2)::int end; l jsonb := q -> 'lines' -> n;
begin
  return case
    when p_part = 'title' then q ->> 'title'
    when p_part = 'tax_percent' then trim_scale((q ->> 'tax_percent')::numeric)::text
    when p_part = 'valid_until' then coalesce(q ->> 'valid_until', '')
    when p_part ~ '^intro:[0-9]+$' then (string_to_array(q ->> 'intro', E'\n\n'))[n + 1]
    when p_part ~ '^line:[0-9]+$' and l is not null then jsonb_build_array(l ->> 'what', l ->> 'qty', l ->> 'price')::text
  end;
end $$;
create or replace function public.crm_quote_write293(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.two_people_write_one_quote_together_each', true); org uuid; me text; q public.crm_quotes291; part_ text := coalesce(p ->> 'part', ''); w text := p ->> 'was'; nw text := p ->> 'now'; seen text;
  n int; ps text[]; ln jsonb; x jsonb; e public.crm_quote_edits293; s bigint; tot numeric; tax numeric;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; me := c ->> 'email';
  if coalesce(p ->> 'client_id', '') !~ '^[A-Za-z0-9_-]{8,64}$' then return public.crm_no291('client_id_needed'); end if;
  if part_ !~ '^(title|tax_percent|valid_until|intro:([0-9]{1,3}|add)|line:([0-9]{1,3}|add))$' then return public.crm_no291('part_not_known'); end if;
  if length(coalesce(nw, '')) > 40000 then return public.crm_no291('words_too_long_or_not_readable'); end if;
  select * into q from public.crm_quotes291 where id = public.crm_uuid291(p ->> 'id') and org_id = org for update;
  if not found then return public.crm_no291('not_found'); end if;
  -- a call that is sent twice (a cut connection) is answered as done and written once
  select * into e from public.crm_quote_edits293 where quote_id = q.id and client_id = p ->> 'client_id';
  if found then return jsonb_build_object('ok', true, 'already', true, 'seq', e.seq, 'version', q.version); end if;
  if q.state = 'signed' then return public.crm_no291('already_signed'); end if;
  if q.state <> 'draft' then return public.crm_no291('quote_is_with_the_client'); end if;
  if part_ !~ ':add$' then
    seen := public.crm_quote_part293(to_jsonb(q), part_);
    if seen is distinct from w then return public.crm_no291('someone_changed_it') || jsonb_build_object('part', part_, 'now', seen, 'version', q.version, 'quote', public.crm_quote_view291(q)); end if;
    if seen is null then return public.crm_no291('part_not_known'); end if;
    if nw is not distinct from seen then return jsonb_build_object('ok', true, 'same', true, 'version', q.version); end if;
  end if;
  n := case when part_ ~ ':[0-9]+$' then split_part(part_, ':', 2)::int end;
  ln := q.lines; tax := q.tax_percent;
  if part_ = 'title' then
    if length(btrim(coalesce(nw, ''))) not between 1 and 200 then return public.crm_no291('title_customer_and_currency_needed'); end if; q.title := btrim(nw);
  elsif part_ = 'tax_percent' then
    if coalesce(nw, '') !~ '^\d{1,3}(\.\d{1,3})?$' then return public.crm_no291('lines_not_possible'); end if; tax := nw::numeric;
  elsif part_ = 'valid_until' then
    if coalesce(nw, '') <> '' and public.crm_date291(nw) is null then return public.crm_no291('day_not_understood'); end if; q.valid_until := public.crm_date291(nw);
  elsif part_ like 'intro:%' then
    ps := case when q.intro = '' then '{}'::text[] else string_to_array(q.intro, E'\n\n') end;
    if part_ = 'intro:add' then
      if btrim(coalesce(nw, '')) = '' then return public.crm_no291('words_needed'); end if; ps := ps || nw;
    elsif coalesce(nw, '') = '' then ps := ps[1:n] || ps[n + 2:cardinality(ps)];
    else ps := ps[1:n] || nw || ps[n + 2:cardinality(ps)]; end if;
    q.intro := coalesce(array_to_string(ps, E'\n\n'), '');
    if length(q.intro) > 40000 then return public.crm_no291('words_too_long_or_not_readable'); end if;
  else
    if part_ <> 'line:add' and coalesce(nw, '') = '' then ln := ln - n;   -- the line is taken out
    else
      begin x := nw::jsonb; exception when others then return public.crm_no291('lines_not_possible'); end;
      if jsonb_typeof(x) is distinct from 'array' or jsonb_array_length(x) <> 3 then return public.crm_no291('lines_not_possible'); end if;
      x := jsonb_build_object('what', x ->> 0, 'qty', x ->> 1, 'price', x ->> 2);
      ln := case when part_ = 'line:add' then ln || jsonb_build_array(x) else jsonb_set(ln, array[n::text], x) end;
    end if;
  end if;
  tot := public.crm_total291(ln, tax);
  if tot is null then return public.crm_no291('lines_not_possible'); end if;
  if not public.crm_amounts_ok293(ln, q.currency) then return public.crm_no291('amount_does_not_fit_the_currency'); end if;
  update public.crm_quotes291 set title = q.title, tax_percent = tax, valid_until = q.valid_until, intro = q.intro, lines = public.crm_lines291(ln), total = tot, version = version + 1, updated_at = now()
    where id = q.id returning * into q;
  select coalesce(max(seq), 0) + 1 into s from public.crm_quote_edits293 where quote_id = q.id;
  insert into public.crm_quote_edits293 (quote_id, seq, org_id, who, part, was, is_now, client_id, version) values (q.id, s, org, me, part_, w, nw, p ->> 'client_id', q.version);
  return jsonb_build_object('ok', true, 'seq', s, 'version', q.version, 'total', q.total);
end $$;
-- the other person's words and his place, asked again and again while the quote is open; it also says "I am here"
create or replace function public.crm_quote_live293(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_in291(p_user, 'crm.two_people_write_one_quote_together_each'); org uuid; me text; q public.crm_quotes291; since bigint := case when coalesce(p ->> 'since', '') ~ '^\d{1,15}$' then (p ->> 'since')::bigint else 0 end;
  ver int := case when coalesce(p ->> 'version', '') ~ '^\d{1,9}$' then (p ->> 'version')::int end;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; me := c ->> 'email';
  select * into q from public.crm_quotes291 where id = public.crm_uuid291(p ->> 'id') and org_id = org;
  if not found then return public.crm_no291('not_found'); end if;
  if p ->> 'leave' = 'true' then delete from public.crm_quote_here293 where quote_id = q.id and who = me; return '{"ok":true}'; end if;
  insert into public.crm_quote_here293 (quote_id, who, org_id, part) values (q.id, me, org, left(coalesce(p ->> 'part', ''), 20))
    on conflict (quote_id, who) do update set part = excluded.part, at = now() where crm_quote_here293.part <> excluded.part or crm_quote_here293.at < now() - interval '5 seconds';
  return jsonb_build_object('ok', true, 'version', q.version, 'state', q.state,
    'here', (select coalesce(jsonb_agg(jsonb_build_object('who', h.who, 'part', h.part) order by h.who), '[]') from public.crm_quote_here293 h where h.quote_id = q.id and h.who <> me and h.at > now() - interval '20 seconds'),
    'seq', (select coalesce(max(e.seq), 0) from public.crm_quote_edits293 e where e.quote_id = q.id),
    'edits', (select coalesce(jsonb_agg(jsonb_build_object('seq', e.seq, 'who', e.who, 'part', e.part, 'now', e.is_now, 'at', e.at) order by e.seq), '[]') from (select * from public.crm_quote_edits293 z where z.quote_id = q.id and z.seq > since order by z.seq limit 200) e))
    -- the whole quote comes only when the reader's copy is not the newest one
    || case when ver is distinct from q.version then jsonb_build_object('quote', public.crm_quote_view291(q)) else '{}'::jsonb end;
end $$;

-- 11) A ROLE THAT SEES EVERYTHING AND CHANGES NOTHING ------------------------------------------------------------------------------------------------------------
-- asked by the engine before every write of the older CRM doors (E236 and before), which did not know this role; the doors of E291, E292 and this file ask it themselves
create or replace function public.crm_may_write293(p_user uuid) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select case when not (c ->> 'ok')::boolean then jsonb_build_object('ok', true, 'no_company', true)   -- a person alone writes in his own CRM
              when c ->> 'role' = 'viewer' then public.crm_no291('viewer_only_reads') else '{"ok":true}'::jsonb end from (select public.crm_ctx236(p_user) c) x
$$;

-- 12) WHAT AN AUDITOR MUST SEE: a line of the sales record about keys, holds, networks and money words also stands in the company's audit record ----------------
create or replace function public.crm_audit_too293() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  perform public.org_chain_append(new.actor, 'crm.' || new.kind, coalesce(new.target, '') || case when new.kind = 'networks.saved' then jsonb_array_length(coalesce(new.detail -> 'networks', '[]'))::text || ' networks' else '' end, null, new.org_id);
  return null;
end $$;

-- 13) A NEW DEAL TAKES THE COMPANY'S CURRENCY; THE DAY A DEAL WAS WON IS KEPT -------------------------------------------------------------------------------------
create or replace function public.crm_deal_currency293() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if new.currency is null or btrim(new.currency) = '' then new.currency := case when new.org_id is null then 'USD' else public.crm_currency293(new.org_id) end; end if;
  -- the stage must be a word of the deal's own pipeline, or of any pipeline of the company when the deal names none; the six first words always count
  if (tg_op = 'INSERT' or new.stage is distinct from old.stage or new.pipeline_id is distinct from old.pipeline_id) and new.stage::text not in ('new', 'qualified', 'proposal', 'negotiation', 'won', 'lost')
     and not exists (select 1 from public.crm_pipeline_stages s join public.crm_pipelines p on p.id = s.pipeline_id where s.key = new.stage::text and case when new.pipeline_id is not null then p.id = new.pipeline_id else p.scope = coalesce(new.org_id::text, 'u:' || lower(new.owner)) end) then
    raise exception 'E293: the stage % is not in the pipeline of this deal', left(new.stage::text, 40) using errcode = 'P0E93';
  end if;
  return new;
end $$;
create or replace function public.crm_deal_end293() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare k text;
begin
  if new.org_id is null then return null; end if;
  select coalesce(s.kind, case when new.stage::text in ('won', 'lost') then new.stage::text else 'open' end) into k from (select 1) x left join public.crm_pipeline_stages s on s.pipeline_id = new.pipeline_id and s.key = new.stage::text;
  if k in ('won', 'lost') then
    insert into public.crm_deal_ends293 (deal_id, org_id, how, at) values (new.id, new.org_id, k, clock_timestamp())
      on conflict (deal_id) do update set how = excluded.how, at = excluded.at, measured = true where crm_deal_ends293.how <> excluded.how;
  else
    delete from public.crm_deal_ends293 where deal_id = new.id;   -- opened again
  end if;
  return null;
end $$;

-- 14) OLD LIVE ROWS LEAVE BY THEMSELVES (called by the engine with its other hourly work; the first word is a dry run) ------------------------------------------
create or replace function public.crm_sweep293(p_apply boolean default false) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare a int; b int; m int; z int;
begin
  if not coalesce(p_apply, false) then
    return jsonb_build_object('ok', true, 'dry_run', true, 'places', (select count(*) from public.crm_quote_here293 where at < now() - interval '1 day'), 'edits', (select count(*) from public.crm_quote_edits293 where at < now() - interval '90 days'));
  end if;
  delete from public.crm_quote_here293 where at < now() - interval '1 day'; get diagnostics a = row_count;
  delete from public.crm_quote_edits293 where at < now() - interval '90 days'; get diagnostics b = row_count;
  -- the bin keeps a thing exactly as long as the package says, never longer than 90 days
  delete from public.crm_bin293 x where x.at < now() - interval '90 days' or x.at < now() - make_interval(days => greatest(1, public.crm_keep_days293(x.org_id))); get diagnostics z = row_count;
  delete from public.crm_moves293 where at < now() - interval '30 days'; get diagnostics m = row_count;
  return jsonb_build_object('ok', true, 'dry_run', false, 'places', a, 'edits', b, 'bin', z, 'moves', m);
end $$;

-- 15) THE DOORS OF THE PACKAGE TABLE THAT E290 DID NOT HAVE: a line leaves, a line of the price table changes (owner of the database only; a dry run is the default) --------
create or replace function public.package_feature_leave293(p_feats text[], p_word text, p_apply boolean default false) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare f public.package_features290; n int := 0; h int;
begin
  if not public.package_word_ok290(p_word) then return jsonb_build_object('ok', false, 'why', 'a_written_reason_is_needed'); end if;
  if 'support.access' = any (p_feats) then return jsonb_build_object('ok', false, 'why', 'his_word_holds_support_access_with_its_three_packages'); end if;
  if exists (select 1 from unnest(p_feats) x where not exists (select 1 from public.package_features290 z where z.feat = x) and not exists (select 1 from public.package_left293 l where l.feat = x)) then return jsonb_build_object('ok', false, 'why', 'unknown_feature'); end if;
  if exists (select 1 from public.package_features290 z where z.feat = any (p_feats) and z.stage >= 2) then return jsonb_build_object('ok', false, 'why', 'a_live_line_does_not_leave_this_way'); end if;
  if not coalesce(p_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'would_leave', (select count(*) from public.package_features290 z where z.feat = any (p_feats))); end if;
  perform pg_advisory_xact_lock(hashtextextended('package_log290', 0)); perform set_config('anexo.p290_door', 'on', true);
  for f in select * from public.package_features290 where feat = any (p_feats) order by feat for update loop
    insert into public.package_left293 (feat, area, words, from_plan, stage, cards, word) values (f.feat, f.area, f.words, f.from_plan, f.stage, (select coalesce(jsonb_agg(jsonb_build_object('plan', c.plan, 'pos', c.pos, 'words', c.words) order by c.plan, c.pos), '[]') from public.package_cards290 c where c.feat = f.feat), btrim(p_word));
    delete from public.package_cards290 where feat = f.feat; delete from public.package_features290 where feat = f.feat; n := n + 1;
  end loop;
  -- a heading with nothing under it leaves with its last line
  delete from public.package_cards290 c where c.kind = 'heading' and not exists (select 1 from public.package_cards290 x where x.plan = c.plan and x.kind <> 'heading' and x.pos > c.pos
      and x.pos < coalesce((select min(y.pos) from public.package_cards290 y where y.plan = c.plan and y.kind = 'heading' and y.pos > c.pos), 100000)); get diagnostics h = row_count;
  if n > 0 or h > 0 then perform public.package_note290('feature.leave', n || ' lines', btrim(p_word), jsonb_build_object('feats', to_jsonb(p_feats), 'headings', h)); end if;
  perform set_config('anexo.p290_door', '', true);
  return jsonb_build_object('ok', true, 'dry_run', false, 'left', n, 'headings', h);
end $$;
-- one more card shows a line that already reaches it from a lower package
create or replace function public.package_card_put293(p_plan text, p_feat text, p_word text, p_apply boolean default false) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare f public.package_features290;
begin
  if not public.package_word_ok290(p_word) then return jsonb_build_object('ok', false, 'why', 'a_written_reason_is_needed'); end if;
  select * into f from public.package_features290 where feat = p_feat; if not found then return jsonb_build_object('ok', false, 'why', 'unknown_feature'); end if;
  if coalesce(public.package_rank290(p_plan), -1) < public.package_rank290(f.from_plan) then return jsonb_build_object('ok', false, 'why', 'this_package_does_not_have_it'); end if;
  if exists (select 1 from public.package_cards290 where plan = p_plan and feat = p_feat) then return jsonb_build_object('ok', true, 'same', true); end if;
  if not coalesce(p_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true); end if;
  perform pg_advisory_xact_lock(hashtextextended('package_log290', 0)); perform set_config('anexo.p290_door', 'on', true);
  insert into public.package_cards290 (plan, pos, kind, feat, words) select p_plan, coalesce(max(pos), 0) + 1, 'feature', p_feat, f.words from public.package_cards290 where plan = p_plan;
  perform public.package_note290('card.put', p_plan || ' ' || p_feat, btrim(p_word), '{}'); perform set_config('anexo.p290_door', '', true);
  return jsonb_build_object('ok', true, 'dry_run', false);
end $$;
-- the price table: rows that leave (group and label), rows that come (whole rows; "after" names the label it stands behind). The table is written again in order, with one line in the record
create or replace function public.package_prices_change293(p_left jsonb, p_came jsonb, p_word text, p_apply boolean default false) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare was text; new_ jsonb; now_ text;
begin
  if not public.package_word_ok290(p_word) then return jsonb_build_object('ok', false, 'why', 'a_written_reason_is_needed'); end if;
  if jsonb_typeof(p_left) is distinct from 'array' or jsonb_typeof(p_came) is distinct from 'array' then return jsonb_build_object('ok', false, 'why', 'shape'); end if;
  if exists (select 1 from jsonb_array_elements(p_came) x where jsonb_array_length(x -> 'row') is distinct from 8 or exists (select 1 from jsonb_array_elements_text(x -> 'row') v where btrim(v) = '')) then return jsonb_build_object('ok', false, 'why', 'shape'); end if;
  select md5(string_agg(jsonb_build_array(grp, label, basic, pro, business, business_pro, business_premium, business_max)::text, E'\n' order by pos)) into was from public.package_prices290;
  -- place: a row with the same label keeps the place of the old one, a new one stands behind the label it names, else at the end
  select jsonb_agg(z.r order by z.o1, z.o2) into new_ from (
    select jsonb_build_array(p.grp, p.label, p.basic, p.pro, p.business, p.business_pro, p.business_premium, p.business_max) r, p.pos::numeric o1, 0::numeric o2 from public.package_prices290 p
     where not exists (select 1 from jsonb_array_elements(p_left) l where l ->> 0 = p.grp and l ->> 1 = p.label) and not exists (select 1 from jsonb_array_elements(p_came) k where k -> 'row' ->> 1 = p.label)
    union all
    select k.x -> 'row', coalesce((select min(p.pos) from public.package_prices290 p where p.label = k.x -> 'row' ->> 1), (select min(p.pos) + 0.5 from public.package_prices290 p where p.label = k.x ->> 'after'), 100000), k.o from jsonb_array_elements(p_came) with ordinality k(x, o)) z;
  select md5(string_agg(v::text, E'\n' order by o)) into now_ from jsonb_array_elements(new_) with ordinality q(v, o);
  if now_ = was then return jsonb_build_object('ok', true, 'same', true, 'rows', jsonb_array_length(new_)); end if;
  if not coalesce(p_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'rows', jsonb_array_length(new_)); end if;
  perform pg_advisory_xact_lock(hashtextextended('package_log290', 0)); perform set_config('anexo.p290_door', 'on', true);
  delete from public.package_prices290;
  insert into public.package_prices290 (pos, grp, label, basic, pro, business, business_pro, business_premium, business_max) select o, v ->> 0, v ->> 1, v ->> 2, v ->> 3, v ->> 4, v ->> 5, v ->> 6, v ->> 7 from jsonb_array_elements(new_) with ordinality q(v, o);
  perform public.package_note290('prices.change', 'price table', btrim(p_word), jsonb_build_object('left', jsonb_array_length(p_left), 'came', jsonb_array_length(p_came), 'rows', jsonb_array_length(new_),
      'left256', encode(sha256(convert_to(p_left::text, 'UTF8')), 'hex'), 'came256', encode(sha256(convert_to(p_came::text, 'UTF8')), 'hex'))); perform set_config('anexo.p290_door', '', true);
  return jsonb_build_object('ok', true, 'dry_run', false, 'rows', jsonb_array_length(new_));
end $$;

-- 16) WHICH PACKAGE GETS WHICH PART OF THE CRM SCREEN ------------------------------------------------------------------------------------------------------------
-- HIS WORD 31 Dec 2026 08:23: "KIS PACKAGE KO KAUN SA FEATURE MILE GA YEH ADD KERO BUSINESS KO IS LIST MAIN SE SIRF 1 YA DO DAI DO FAISLA TUMHARA HAI, KIS KO KYA OFFER VALUE FOR MONEY HAIN WOH DAI DO".
-- The rule of the choice: Business gets the two parts that keep a small team from forgetting a customer; Business Pro gets what makes sellers fast; Business Premium gets what a leader needs to see
-- a large team; Business Max gets the longest memory and all its companies in one view. A higher package never has less. The screen (SQL E294) asks this table, no package name stands in a door.
create table if not exists public.crm_parts293 (
  part text primary key check (part ~ '^[a-z][a-z0-9_]{2,30}$'),
  pos smallint not null unique check (pos between 1 and 99),
  words text not null check (length(words) between 10 and 200),
  why text not null check (length(why) between 10 and 300),
  from_plan text not null references public.package_ladder290 (plan) check (from_plan in ('business', 'business_pro', 'business_premium', 'business_max')),
  lines text[] not null check (cardinality(lines) >= 1),
  days jsonb not null default '{}',   -- only where the package decides a length of time
  state text not null default 'ready' check (state in ('ready', 'soon'))   -- soon = not built: it is named as coming soon, never as a part a package has and never as an offer (his word 08:33)
);
alter table public.crm_parts293 enable row level security;
create or replace function public.crm_parts_wall293() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  if coalesce(current_setting('anexo.e293_install', true), '') = 'on' and pg_has_role(current_user, (select c.relowner from pg_class c where c.oid = tg_relid), 'MEMBER') then return case when tg_op = 'DELETE' then old else new end; end if;
  raise exception 'E293: the parts of the packages change only with his written word in a new SQL file (% refused)', tg_op using errcode = 'P0E93';
end $$;
create or replace function public.crm_tables293() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['crm_currencies293', 'crm_money293', 'crm_targets293', 'crm_deal_ends293', 'org_policy_texts293', 'org_policy_reads293', 'crm_quote_edits293', 'crm_quote_here293', 'package_left293', 'crm_parts293']
$$;
do $w$ begin
  if not exists (select 1 from pg_policy where polrelid = 'public.crm_parts293'::regclass and polname = 'deny293') then
    perform pg_temp.e293_ddl('create policy deny293 on public.crm_parts293 as restrictive for all to anon, authenticated using (false) with check (false)'); end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_parts293'::regclass and tgname = 'empty293') then
    perform pg_temp.e293_ddl('create trigger empty293 before truncate on public.crm_parts293 for each statement execute function public.crm_empty_wall293()'); end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_parts293'::regclass and tgname = 'once293') then
    perform pg_temp.e293_ddl('create trigger once293 before insert or update or delete on public.crm_parts293 for each row execute function public.crm_parts_wall293()'); end if;
  if exists (select 1 from pg_class where oid = 'public.crm_parts293'::regclass and not relforcerowsecurity) or exists (select 1 from pg_trigger where tgrelid = 'public.crm_parts293'::regclass and tgname in ('empty293', 'once293') and tgenabled <> 'A') then
    perform pg_temp.e293_ddl('alter table public.crm_parts293 enable row level security, force row level security, enable always trigger empty293, enable always trigger once293'); end if;
end $w$;
-- HIS WORD 31 Dec 2026 09:11: "GATES KO BOLO BUSINESS KI OUKAT 2 FEATURES LENE KI HAI KOI BHI DO DAI DO LEKIN BAKI KE MUQBLAY LOW HO".
-- The ladder rule lives in the database: Business has one or two ready parts and never more; every bigger package has more ready parts than the one below it;
-- a coming soon line is never counted. A statement that breaks it is refused, also during an install.
create or replace function public.crm_parts_ladder293() returns text language sql stable set search_path = pg_catalog, public as $$
  with c as (select l.plan, l.rank, (select count(*) from public.crm_parts293 k where k.state = 'ready' and public.package_rank290(k.from_plan) <= l.rank) n
               from public.package_ladder290 l where l.plan in ('business', 'business_pro', 'business_premium', 'business_max')),
       o as (select plan, n, lag(n) over (order by rank) below from c)
  select case
    when (select count(*) from public.crm_parts293 where from_plan = 'business' and state = 'ready') not between 1 and 2 then 'Business must have one or two parts of the CRM screen'
    when exists (select 1 from o where below is not null and n <= below) then (select 'a bigger package has no more parts than the one below it: ' || string_agg(plan, ', ') from o where below is not null and n <= below)
    when (select count(*) from c) <> 4 then 'the four company packages are not all in the ladder'
  end
$$;
create or replace function public.crm_parts_ladder_wall293() returns trigger language plpgsql set search_path = pg_catalog, public as $$
declare why text := public.crm_parts_ladder293();
begin
  if why is not null then raise exception 'E293: % (refused)', why using errcode = 'P0E93'; end if;
  return null;
end $$;
do $w$ begin
  if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_parts293'::regclass and tgname = 'ladder293') then
    perform pg_temp.e293_ddl('create trigger ladder293 after insert or update or delete on public.crm_parts293 for each statement execute function public.crm_parts_ladder_wall293()'); end if;
  if exists (select 1 from pg_trigger where tgrelid = 'public.crm_parts293'::regclass and tgname = 'ladder293' and tgenabled <> 'A') then
    perform pg_temp.e293_ddl('alter table public.crm_parts293 enable always trigger ladder293'); end if;
end $w$;
insert into public.crm_parts293 (part, pos, words, why, from_plan, lines, days, state) select v.p, v.o, v.w, v.y, v.f, v.l, v.d::jsonb, 'ready' from (values
  ('today', 1, 'Today: calls, meetings and tasks in one list', 'a small team starts the day in one place and forgets nobody', 'business', array['CRS-19'], '{}'),
  ('next_step', 2, 'Every open deal has a next step with a date, a late one turns amber', 'the commonest reason a small company loses a deal is that nobody called back', 'business', array['CRS-27'], '{}'),
  ('deal_room', 3, 'Deal room: facts, people, promises and the whole story of a deal in one window', 'a seller with many deals answers without searching', 'business_pro', array['CRS-10', 'CRS-20', 'CRS-26'], '{}'),
  ('lost_reason', 4, 'A lost deal keeps its written reason', 'the company learns why it loses', 'business_pro', array['CRS-28'], '{}'),
  ('stalled', 5, 'Stalled deals and the working days a deal stands in a stage', 'hundreds of deals can not be watched by eye', 'business_pro', array['CRS-17', 'CRS-18'], '{}'),
  ('command_bar', 6, 'Command bar: a new deal, quote or mail from the keyboard', 'saves minutes on every deal of every seller', 'business_pro', array['CRS-6', 'CRS-16', 'CRS-22'], '{}'),
  ('meeting_clock', 7, 'Next meeting with a countdown and the client''s own local time', 'nobody calls a client at three in the night', 'business_pro', array['CRS-3', 'CRS-15'], '{}'),
  ('restore', 8, 'Restore a deleted deal or a changed value', 'a wrong click costs nothing', 'business_pro', array['CRS-25'], '{"business_pro": 14, "business_premium": 30, "business_max": 90}'),
  ('health', 9, 'Client health from real facts, with one next action', 'a leader sees which client is slipping before he leaves', 'business_premium', array['CRS-4', 'CRS-21'], '{}'),
  ('role_views', 10, 'Views for seller, manager and owner, with the pipeline against the target', 'thousands of people need numbers for each level', 'business_premium', array['CRS-24'], '{}'),
  ('pipeline_3d', 11, '3D pipeline with Focus Mode', 'the whole pipeline understood in one look in the board room', 'business_premium', array['CRS-1', 'CRS-7', 'CRS-8', 'CRS-9', 'CRS-13', 'CRS-23'], '{}'),
  ('proof', 12, 'Proof inspector: every change of a deal checked in your own browser', 'an auditor gets proof and not a promise', 'business_premium', array['CRS-5'], '{}'),
  ('group_view', 13, 'All your companies in one owner view', 'only a group with several companies needs it, and nobody else offers it with proof', 'business_max', array['CRS-24'], '{}')) v(p, o, w, y, f, l, d)
union all values
  ('anexochat_join', 90, 'Join the meeting on ANEXOChat', 'ANEXOChat is its own product and is not built yet; it comes with its own packages', 'business', array['CRS-15'], '{}'::jsonb, 'soon'),
  ('outside_apps', 91, 'Connections to the apps of other companies', 'no such connection is built yet; what works today is your own keys and your own events', 'business', array['CRS-12'], '{}'::jsonb, 'soon')
on conflict (part) do update set pos = excluded.pos, words = excluded.words, why = excluded.why, from_plan = excluded.from_plan, lines = excluded.lines, days = excluded.days, state = excluded.state
  where (crm_parts293.pos, crm_parts293.words, crm_parts293.why, crm_parts293.from_plan, crm_parts293.lines, crm_parts293.days, crm_parts293.state) is distinct from (excluded.pos, excluded.words, excluded.why, excluded.from_plan, excluded.lines, excluded.days, excluded.state);

create or replace function public.crm_has_part293(p_org uuid, p_part text) returns boolean language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare pl text;
begin
  select x.plan into pl from public.package_seat_plan238(p_org) x;
  return exists (select 1 from public.crm_parts293 k where k.part = p_part and k.state = 'ready' and public.package_rank290(k.from_plan) <= public.package_rank290(pl));
exception when others then return false;
end $$;
-- 16b) THE THREE MOMENTS OF THE CRM SCREEN ------------------------------------------------------------------------------------------------------------------------
-- HIS WORD 31 Dec 2026 08:35: "(1) card drag → optimistic move → `Pending` se `Verified` hash state, (2) 14-day undo recovery, aur (3) `Focus Mode` se 3D detach YEH SQL MAIN ADD KERO GATES YEH LO LIST"
-- (1) crm_deal_change293 moves the deal and writes its record line in ONE transaction; the card is Pending until crm_line_proof293 has worked the line out again, then Verified. No line, no move.
-- (2) crm_bin293 keeps a deleted deal (with its story) and every changed value for the days of the package; crm_restore293 puts it back and never writes over a newer value.
-- (3) crm_view293 keeps each person's own Focus Mode, so a screen that was told to rest does not start the 3D again on the next visit.
create table if not exists public.crm_moves293 (
  org_id uuid not null references public.organisations (id) on delete cascade,
  client_id text not null check (client_id ~ '^[A-Za-z0-9_-]{8,64}$'),
  deal_id uuid not null, line bigint not null check (line >= 1), at timestamptz not null default now(),
  primary key (org_id, client_id)
);
alter table public.crm_moves293 enable row level security;
create table if not exists public.crm_bin293 (
  id bigint generated always as identity primary key,
  org_id uuid not null references public.organisations (id) on delete cascade,
  deal_id uuid not null, title text not null, owner text,
  kind text not null check (kind in ('deleted', 'changed')),
  field text check ((kind = 'changed') = (field is not null)),
  was jsonb not null, is_now jsonb, story jsonb not null default '{}',
  who text, at timestamptz not null default clock_timestamp(),
  back_at timestamptz, back_by text, check ((back_at is null) = (back_by is null))
);
alter table public.crm_bin293 enable row level security;
create index if not exists ix293_bin_org on public.crm_bin293 (org_id, at desc) where back_at is null;
create table if not exists public.crm_view293 (
  person text primary key check (person = lower(person) and length(person) between 3 and 320),
  focus boolean not null default false, flat boolean not null default false, at timestamptz not null default now()
);
alter table public.crm_view293 enable row level security;
create or replace function public.crm_tables293() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['crm_currencies293', 'crm_money293', 'crm_targets293', 'crm_deal_ends293', 'org_policy_texts293', 'org_policy_reads293', 'crm_quote_edits293', 'crm_quote_here293', 'package_left293', 'crm_parts293',
               'crm_moves293', 'crm_bin293', 'crm_view293']
$$;
do $w$ declare t text; begin
  foreach t in array array['crm_moves293', 'crm_bin293', 'crm_view293'] loop
    if not exists (select 1 from pg_policy where polrelid = to_regclass('public.' || t) and polname = 'deny293') then
      perform pg_temp.e293_ddl(format('create policy deny293 on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t)); end if;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'empty293') then
      perform pg_temp.e293_ddl(format('create trigger empty293 before truncate on public.%I for each statement execute function public.crm_empty_wall293()', t)); end if;
    if exists (select 1 from pg_class c where c.oid = to_regclass('public.' || t) and not c.relforcerowsecurity) or exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'empty293' and tgenabled <> 'A') then
      perform pg_temp.e293_ddl(format('alter table public.%I enable row level security, force row level security, enable always trigger empty293', t)); end if;
  end loop;
end $w$;
-- 16c) USD FIRST, EVERY AMOUNT IN WHOLE MINOR UNITS WITH ITS OWN CURRENCY, THE COMPANY'S OWN RATES, THE RATE LOCKED INTO THE RECORD LINE --------------------------
-- HIS WORD 31 Dec 2026 09:14: "Original Currency + Base Reporting Currency (Zero Rounding Loss) ... integer minor units (paisa/cents) mein original currency ke saath save rakhein ...
-- Cryptographic Audit Hash Mein Currency & FX Rate Lock ... search-by-country/code ... auto-detect visitor currency rule bhi YEH ADD KERO SAB DATABASE MAIN. USD PRIMARY HOTA HAI USE KE HISAB SE CHALO".
-- Rules: (1) a deal keeps its amount as a whole number of the smallest unit of its own currency (paisa, cents, fils); a new amount with more digits after the point
-- than the currency has is refused, never rounded. (2) The report currency is USD unless the owner or an admin chooses another. (3) Rates are written by the company
-- itself (owner or admin), one line each, never changed; no outside rate company is asked (his vendor law), so an amount without a rate is shown as "no rate yet"
-- and never guessed. (4) Every move or change of a deal writes its currency, its whole amount and the rate of that moment into the hashed record line (SHA-256 AND SHA-512).
-- (5) The country of a visitor picks a currency only as a first suggestion; the company's own choice always wins.
update public.crm_currencies293 set top = case code when 'USD' then 1 when 'GBP' then 2 else top end where code in ('USD', 'GBP') and top is distinct from case code when 'USD' then 1 when 'GBP' then 2 end;
create table if not exists public.crm_deal_money293 (
  deal_id uuid primary key references public.crm_deals (id) on delete cascade,
  org_id uuid not null,
  currency text not null references public.crm_currencies293 (code),
  minor bigint not null check (minor >= 0 and minor < 1000000000000000000),
  exact boolean not null,   -- false only for an older amount that had more digits than its currency, kept rounded and marked
  at timestamptz not null default now()
);
alter table public.crm_deal_money293 enable row level security;
create table if not exists public.crm_fx293 (
  id bigint generated always as identity primary key,
  org_id uuid not null references public.organisations (id) on delete cascade,
  currency text not null references public.crm_currencies293 (code) check (currency <> 'USD'),
  per_usd numeric(30, 12) not null check (per_usd > 0 and per_usd < 1000000000000),   -- how many of this currency make one US dollar
  by_who text not null check (by_who = lower(by_who)),
  at timestamptz not null default clock_timestamp(),
  line bigint not null   -- the record line (crm_log291) that carries this rate in its hashes
);
alter table public.crm_fx293 enable row level security;
create table if not exists public.crm_country_currency293 (
  country text primary key check (country ~ '^[A-Z]{2}$'),
  name text not null check (length(name) between 2 and 60),
  currency text not null references public.crm_currencies293 (code)
);
alter table public.crm_country_currency293 enable row level security;
create or replace function public.crm_fx_wall293() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  if tg_op = 'DELETE' and not exists (select 1 from public.organisations g where g.id = old.org_id) then return old; end if;
  raise exception 'E293: a rate line is written once and never changed (% refused)', tg_op using errcode = 'P0E93';
end $$;
create or replace function public.crm_country_wall293() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  if coalesce(current_setting('anexo.e293_install', true), '') = 'on' and pg_has_role(current_user, (select c.relowner from pg_class c where c.oid = tg_relid), 'MEMBER') then return case when tg_op = 'DELETE' then old else new end; end if;
  raise exception 'E293: the country list changes only in a new SQL file (% refused)', tg_op using errcode = 'P0E93';
end $$;
do $w$ declare t text; begin
  foreach t in array array['crm_deal_money293', 'crm_fx293', 'crm_country_currency293'] loop
    if not exists (select 1 from pg_policy where polrelid = to_regclass('public.' || t) and polname = 'deny293') then
      perform pg_temp.e293_ddl(format('create policy deny293 on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t)); end if;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'empty293') then
      perform pg_temp.e293_ddl(format('create trigger empty293 before truncate on public.%I for each statement execute function public.crm_empty_wall293()', t)); end if;
  end loop;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_fx293'::regclass and tgname = 'once293') then
    perform pg_temp.e293_ddl('create trigger once293 before update or delete on public.crm_fx293 for each row execute function public.crm_fx_wall293()'); end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_country_currency293'::regclass and tgname = 'once293') then
    perform pg_temp.e293_ddl('create trigger once293 before insert or update or delete on public.crm_country_currency293 for each row execute function public.crm_country_wall293()'); end if;
  foreach t in array array['crm_deal_money293', 'crm_fx293', 'crm_country_currency293'] loop
    if exists (select 1 from pg_class c where c.oid = to_regclass('public.' || t) and not c.relforcerowsecurity) or exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname in ('empty293', 'once293') and tgenabled <> 'A') then
      perform pg_temp.e293_ddl(format('alter table public.%I enable row level security, force row level security, ', t)
        || (select string_agg(format('enable always trigger %I', g.tgname), ', ') from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname in ('empty293', 'once293'))); end if;
  end loop;
end $w$;
insert into public.crm_country_currency293 (country, name, currency)
select v.c, v.n, v.k from (values
  ('AC', 'Ascension Island', 'SHP'),
  ('AD', 'Andorra', 'EUR'),
  ('AE', 'United Arab Emirates', 'AED'),
  ('AF', 'Afghanistan', 'AFN'),
  ('AG', 'Antigua & Barbuda', 'XCD'),
  ('AI', 'Anguilla', 'XCD'),
  ('AL', 'Albania', 'ALL'),
  ('AM', 'Armenia', 'AMD'),
  ('AO', 'Angola', 'AOA'),
  ('AR', 'Argentina', 'ARS'),
  ('AS', 'American Samoa', 'USD'),
  ('AT', 'Austria', 'EUR'),
  ('AU', 'Australia', 'AUD'),
  ('AW', 'Aruba', 'AWG'),
  ('AX', 'Åland Islands', 'EUR'),
  ('AZ', 'Azerbaijan', 'AZN'),
  ('BA', 'Bosnia & Herzegovina', 'BAM'),
  ('BB', 'Barbados', 'BBD'),
  ('BD', 'Bangladesh', 'BDT'),
  ('BE', 'Belgium', 'EUR'),
  ('BF', 'Burkina Faso', 'XOF'),
  ('BH', 'Bahrain', 'BHD'),
  ('BI', 'Burundi', 'BIF'),
  ('BJ', 'Benin', 'XOF'),
  ('BL', 'St. Barthélemy', 'EUR'),
  ('BM', 'Bermuda', 'BMD'),
  ('BN', 'Brunei', 'BND'),
  ('BO', 'Bolivia', 'BOB'),
  ('BQ', 'Caribbean Netherlands', 'USD'),
  ('BR', 'Brazil', 'BRL'),
  ('BS', 'Bahamas', 'BSD'),
  ('BT', 'Bhutan', 'INR'),
  ('BV', 'Bouvet Island', 'NOK'),
  ('BW', 'Botswana', 'BWP'),
  ('BY', 'Belarus', 'BYN'),
  ('BZ', 'Belize', 'BZD'),
  ('CA', 'Canada', 'CAD'),
  ('CC', 'Cocos (Keeling) Islands', 'AUD'),
  ('CD', 'Congo - Kinshasa', 'CDF'),
  ('CF', 'Central African Republic', 'XAF'),
  ('CG', 'Congo - Brazzaville', 'XAF'),
  ('CH', 'Switzerland', 'CHF'),
  ('CI', 'Côte d’Ivoire', 'XOF'),
  ('CK', 'Cook Islands', 'NZD'),
  ('CL', 'Chile', 'CLP'),
  ('CM', 'Cameroon', 'XAF'),
  ('CN', 'China', 'CNY'),
  ('CO', 'Colombia', 'COP'),
  ('CR', 'Costa Rica', 'CRC'),
  ('CU', 'Cuba', 'CUP'),
  ('CV', 'Cape Verde', 'CVE'),
  ('CX', 'Christmas Island', 'AUD'),
  ('CY', 'Cyprus', 'EUR'),
  ('CZ', 'Czechia', 'CZK'),
  ('DE', 'Germany', 'EUR'),
  ('DG', 'Diego Garcia', 'USD'),
  ('DJ', 'Djibouti', 'DJF'),
  ('DK', 'Denmark', 'DKK'),
  ('DM', 'Dominica', 'XCD'),
  ('DO', 'Dominican Republic', 'DOP'),
  ('DZ', 'Algeria', 'DZD'),
  ('EA', 'Ceuta & Melilla', 'EUR'),
  ('EC', 'Ecuador', 'USD'),
  ('EE', 'Estonia', 'EUR'),
  ('EG', 'Egypt', 'EGP'),
  ('EH', 'Western Sahara', 'MAD'),
  ('ER', 'Eritrea', 'ERN'),
  ('ES', 'Spain', 'EUR'),
  ('ET', 'Ethiopia', 'ETB'),
  ('FI', 'Finland', 'EUR'),
  ('FJ', 'Fiji', 'FJD'),
  ('FK', 'Falkland Islands', 'FKP'),
  ('FM', 'Micronesia', 'USD'),
  ('FO', 'Faroe Islands', 'DKK'),
  ('FR', 'France', 'EUR'),
  ('GA', 'Gabon', 'XAF'),
  ('GB', 'United Kingdom', 'GBP'),
  ('GD', 'Grenada', 'XCD'),
  ('GE', 'Georgia', 'GEL'),
  ('GF', 'French Guiana', 'EUR'),
  ('GG', 'Guernsey', 'GBP'),
  ('GH', 'Ghana', 'GHS'),
  ('GI', 'Gibraltar', 'GIP'),
  ('GL', 'Greenland', 'DKK'),
  ('GM', 'Gambia', 'GMD'),
  ('GN', 'Guinea', 'GNF'),
  ('GP', 'Guadeloupe', 'EUR'),
  ('GQ', 'Equatorial Guinea', 'XAF'),
  ('GR', 'Greece', 'EUR'),
  ('GS', 'South Georgia & South Sandwich Islands', 'GBP'),
  ('GT', 'Guatemala', 'GTQ'),
  ('GU', 'Guam', 'USD'),
  ('GW', 'Guinea-Bissau', 'XOF'),
  ('GY', 'Guyana', 'GYD'),
  ('HK', 'Hong Kong SAR China', 'HKD'),
  ('HM', 'Heard & McDonald Islands', 'AUD'),
  ('HN', 'Honduras', 'HNL'),
  ('HR', 'Croatia', 'EUR'),
  ('HT', 'Haiti', 'HTG'),
  ('HU', 'Hungary', 'HUF'),
  ('IC', 'Canary Islands', 'EUR'),
  ('ID', 'Indonesia', 'IDR'),
  ('IE', 'Ireland', 'EUR'),
  ('IL', 'Israel', 'ILS'),
  ('IM', 'Isle of Man', 'GBP'),
  ('IN', 'India', 'INR'),
  ('IO', 'British Indian Ocean Territory', 'USD'),
  ('IQ', 'Iraq', 'IQD'),
  ('IR', 'Iran', 'IRR'),
  ('IS', 'Iceland', 'ISK'),
  ('IT', 'Italy', 'EUR'),
  ('JE', 'Jersey', 'GBP'),
  ('JM', 'Jamaica', 'JMD'),
  ('JO', 'Jordan', 'JOD'),
  ('JP', 'Japan', 'JPY'),
  ('KE', 'Kenya', 'KES'),
  ('KG', 'Kyrgyzstan', 'KGS'),
  ('KH', 'Cambodia', 'KHR'),
  ('KI', 'Kiribati', 'AUD'),
  ('KM', 'Comoros', 'KMF'),
  ('KN', 'St. Kitts & Nevis', 'XCD'),
  ('KP', 'North Korea', 'KPW'),
  ('KR', 'South Korea', 'KRW'),
  ('KW', 'Kuwait', 'KWD'),
  ('KY', 'Cayman Islands', 'KYD'),
  ('KZ', 'Kazakhstan', 'KZT'),
  ('LA', 'Laos', 'LAK'),
  ('LB', 'Lebanon', 'LBP'),
  ('LC', 'St. Lucia', 'XCD'),
  ('LI', 'Liechtenstein', 'CHF'),
  ('LK', 'Sri Lanka', 'LKR'),
  ('LR', 'Liberia', 'LRD'),
  ('LS', 'Lesotho', 'ZAR'),
  ('LT', 'Lithuania', 'EUR'),
  ('LU', 'Luxembourg', 'EUR'),
  ('LV', 'Latvia', 'EUR'),
  ('LY', 'Libya', 'LYD'),
  ('MA', 'Morocco', 'MAD'),
  ('MC', 'Monaco', 'EUR'),
  ('MD', 'Moldova', 'MDL'),
  ('ME', 'Montenegro', 'EUR'),
  ('MF', 'St. Martin', 'EUR'),
  ('MG', 'Madagascar', 'MGA'),
  ('MH', 'Marshall Islands', 'USD'),
  ('MK', 'North Macedonia', 'MKD'),
  ('ML', 'Mali', 'XOF'),
  ('MM', 'Myanmar (Burma)', 'MMK'),
  ('MN', 'Mongolia', 'MNT'),
  ('MO', 'Macao SAR China', 'MOP'),
  ('MP', 'Northern Mariana Islands', 'USD'),
  ('MQ', 'Martinique', 'EUR'),
  ('MR', 'Mauritania', 'MRU'),
  ('MS', 'Montserrat', 'XCD'),
  ('MT', 'Malta', 'EUR'),
  ('MU', 'Mauritius', 'MUR'),
  ('MV', 'Maldives', 'MVR'),
  ('MW', 'Malawi', 'MWK'),
  ('MX', 'Mexico', 'MXN'),
  ('MY', 'Malaysia', 'MYR'),
  ('MZ', 'Mozambique', 'MZN'),
  ('NA', 'Namibia', 'ZAR'),
  ('NC', 'New Caledonia', 'XPF'),
  ('NE', 'Niger', 'XOF'),
  ('NF', 'Norfolk Island', 'AUD'),
  ('NG', 'Nigeria', 'NGN'),
  ('NI', 'Nicaragua', 'NIO'),
  ('NL', 'Netherlands', 'EUR'),
  ('NO', 'Norway', 'NOK'),
  ('NP', 'Nepal', 'NPR'),
  ('NR', 'Nauru', 'AUD'),
  ('NU', 'Niue', 'NZD'),
  ('NZ', 'New Zealand', 'NZD'),
  ('OM', 'Oman', 'OMR'),
  ('PA', 'Panama', 'PAB'),
  ('PE', 'Peru', 'PEN'),
  ('PF', 'French Polynesia', 'XPF'),
  ('PG', 'Papua New Guinea', 'PGK'),
  ('PH', 'Philippines', 'PHP'),
  ('PK', 'Pakistan', 'PKR'),
  ('PL', 'Poland', 'PLN'),
  ('PM', 'St. Pierre & Miquelon', 'EUR'),
  ('PN', 'Pitcairn Islands', 'NZD'),
  ('PR', 'Puerto Rico', 'USD'),
  ('PS', 'Palestinian Territories', 'ILS'),
  ('PT', 'Portugal', 'EUR'),
  ('PW', 'Palau', 'USD'),
  ('PY', 'Paraguay', 'PYG'),
  ('QA', 'Qatar', 'QAR'),
  ('RE', 'Réunion', 'EUR'),
  ('RO', 'Romania', 'RON'),
  ('RS', 'Serbia', 'RSD'),
  ('RU', 'Russia', 'RUB'),
  ('RW', 'Rwanda', 'RWF'),
  ('SA', 'Saudi Arabia', 'SAR'),
  ('SB', 'Solomon Islands', 'SBD'),
  ('SC', 'Seychelles', 'SCR'),
  ('SD', 'Sudan', 'SDG'),
  ('SE', 'Sweden', 'SEK'),
  ('SG', 'Singapore', 'SGD'),
  ('SH', 'St. Helena', 'SHP'),
  ('SI', 'Slovenia', 'EUR'),
  ('SJ', 'Svalbard & Jan Mayen', 'NOK'),
  ('SK', 'Slovakia', 'EUR'),
  ('SL', 'Sierra Leone', 'SLE'),
  ('SM', 'San Marino', 'EUR'),
  ('SN', 'Senegal', 'XOF'),
  ('SO', 'Somalia', 'SOS'),
  ('SR', 'Suriname', 'SRD'),
  ('SS', 'South Sudan', 'SSP'),
  ('ST', 'São Tomé & Príncipe', 'STN'),
  ('SV', 'El Salvador', 'USD'),
  ('SY', 'Syria', 'SYP'),
  ('SZ', 'Eswatini', 'SZL'),
  ('TA', 'Tristan da Cunha', 'GBP'),
  ('TC', 'Turks & Caicos Islands', 'USD'),
  ('TD', 'Chad', 'XAF'),
  ('TF', 'French Southern Territories', 'EUR'),
  ('TG', 'Togo', 'XOF'),
  ('TH', 'Thailand', 'THB'),
  ('TJ', 'Tajikistan', 'TJS'),
  ('TK', 'Tokelau', 'NZD'),
  ('TL', 'Timor-Leste', 'USD'),
  ('TM', 'Turkmenistan', 'TMT'),
  ('TN', 'Tunisia', 'TND'),
  ('TO', 'Tonga', 'TOP'),
  ('TR', 'Türkiye', 'TRY'),
  ('TT', 'Trinidad & Tobago', 'TTD'),
  ('TV', 'Tuvalu', 'AUD'),
  ('TW', 'Taiwan', 'TWD'),
  ('TZ', 'Tanzania', 'TZS'),
  ('UA', 'Ukraine', 'UAH'),
  ('UG', 'Uganda', 'UGX'),
  ('UM', 'U.S. Outlying Islands', 'USD'),
  ('US', 'United States', 'USD'),
  ('UY', 'Uruguay', 'UYU'),
  ('UZ', 'Uzbekistan', 'UZS'),
  ('VA', 'Vatican City', 'EUR'),
  ('VC', 'St. Vincent & Grenadines', 'XCD'),
  ('VE', 'Venezuela', 'VES'),
  ('VG', 'British Virgin Islands', 'USD'),
  ('VI', 'U.S. Virgin Islands', 'USD'),
  ('VN', 'Vietnam', 'VND'),
  ('VU', 'Vanuatu', 'VUV'),
  ('WF', 'Wallis & Futuna', 'XPF'),
  ('WS', 'Samoa', 'WST'),
  ('YE', 'Yemen', 'YER'),
  ('YT', 'Mayotte', 'EUR'),
  ('ZA', 'South Africa', 'ZAR'),
  ('ZM', 'Zambia', 'ZMW'),
  ('ZW', 'Zimbabwe', 'USD')) v(c, n, k)
where exists (select 1 from public.crm_currencies293 x where x.code = v.k)
on conflict (country) do update set name = excluded.name, currency = excluded.currency
  where (crm_country_currency293.name, crm_country_currency293.currency) is distinct from (excluded.name, excluded.currency);
create or replace function public.crm_tables293() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['crm_currencies293', 'crm_money293', 'crm_targets293', 'crm_deal_ends293', 'org_policy_texts293', 'org_policy_reads293', 'crm_quote_edits293', 'crm_quote_here293', 'package_left293', 'crm_parts293',
               'crm_moves293', 'crm_bin293', 'crm_view293', 'crm_deal_money293', 'crm_fx293', 'crm_country_currency293']
$$;

-- whole minor units: null when the amount does not fit the currency exactly (a yen has no cents, a dinar has three places)
create or replace function public.crm_minor293(p_amount numeric, p_currency text) returns bigint language sql stable set search_path = pg_catalog, public as $$
  select case when p_amount is null or p_amount < 0 or c.code is null then null
              when p_amount * (10::numeric ^ c.decimals) <> trunc(p_amount * (10::numeric ^ c.decimals)) then null
              when p_amount * (10::numeric ^ c.decimals) >= 1000000000000000000 then null
              else (p_amount * (10::numeric ^ c.decimals))::bigint end
  from (select 1) o left join public.crm_currencies293 c on c.code = p_currency
$$;
-- a new or changed amount must fit; the whole minor amount is then kept beside the deal with its own currency
-- it runs with the rights of its owner: the engine role may save a deal but may not call the inner functions (31 Dec 2026: without this line no new deal could be saved)
create or replace function public.crm_deal_minor_check293() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if new.value is not null and (tg_op = 'INSERT' or new.value is distinct from old.value or new.currency is distinct from old.currency)
     and coalesce(current_setting('anexo.back293', true), '') = '' and public.crm_minor293(new.value, new.currency) is null then
    raise exception 'E293: the amount % does not fit % (it has %s digits after the point)', trim_scale(new.value), new.currency,
      coalesce((select decimals from public.crm_currencies293 where code = new.currency), 0) using errcode = 'P0E93';
  end if;
  return new;
end $$;
create or replace function public.crm_deal_minor293() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare dc smallint; mi bigint;
begin
  if new.org_id is null or new.value is null or new.currency is null then delete from public.crm_deal_money293 where deal_id = new.id; return null; end if;
  select decimals into dc from public.crm_currencies293 where code = new.currency; if dc is null then return null; end if;
  mi := public.crm_minor293(new.value, new.currency);
  insert into public.crm_deal_money293 (deal_id, org_id, currency, minor, exact) values (new.id, new.org_id, new.currency, coalesce(mi, round(new.value * (10::numeric ^ dc))::bigint), mi is not null)
    on conflict (deal_id) do update set org_id = excluded.org_id, currency = excluded.currency, minor = excluded.minor, exact = excluded.exact, at = now()
    where (crm_deal_money293.org_id, crm_deal_money293.currency, crm_deal_money293.minor, crm_deal_money293.exact) is distinct from (excluded.org_id, excluded.currency, excluded.minor, excluded.exact);
  return null;
end $$;
do $w$ begin
  if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_deals'::regclass and tgname = 'minor_check293') then
    perform pg_temp.e293_ddl('create trigger minor_check293 before insert or update of value, currency on public.crm_deals for each row execute function public.crm_deal_minor_check293()'); end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_deals'::regclass and tgname = 'minor293') then
    perform pg_temp.e293_ddl('create trigger minor293 after insert or update of value, currency, org_id on public.crm_deals for each row execute function public.crm_deal_minor293()'); end if;
  if exists (select 1 from pg_trigger where tgrelid = 'public.crm_deals'::regclass and tgname in ('minor_check293', 'minor293') and tgenabled <> 'A') then
    perform pg_temp.e293_ddl('alter table public.crm_deals enable always trigger minor_check293, enable always trigger minor293'); end if;
end $w$;
-- the older amounts: kept once in whole units, an amount with too many digits rounded and marked not exact (never refused, it was written before this rule)
insert into public.crm_deal_money293 (deal_id, org_id, currency, minor, exact)
select d.id, d.org_id, d.currency, coalesce(public.crm_minor293(d.value, d.currency), round(d.value * (10::numeric ^ c.decimals))::bigint), public.crm_minor293(d.value, d.currency) is not null
  from public.crm_deals d join public.crm_currencies293 c on c.code = d.currency
 where d.org_id is not null and d.value is not null and d.value >= 0 and d.value * (10::numeric ^ c.decimals) < 1000000000000000000
on conflict (deal_id) do nothing;

-- a company whose deals were all written in one other currency before this file keeps that currency as its own; a new company starts with USD
do $k$ declare x record; begin
  for x in select d.org_id, min(d.currency) cur from public.crm_deals d where d.org_id is not null and d.currency is not null and not exists (select 1 from public.crm_money293 m where m.org_id = d.org_id)
            group by d.org_id having count(distinct d.currency) = 1 and min(d.currency) <> 'USD' loop
    continue when not exists (select 1 from public.crm_currencies293 c where c.code = x.cur);
    insert into public.crm_money293 (org_id, currency, report_currency, by_who) values (x.org_id, x.cur, x.cur, 'its own deals');
  end loop;
end $k$;

-- the rate of one currency at one moment: USD is always 1; a currency without a written rate has none (never a guess)
create or replace function public.crm_fx_at293(p_org uuid, p_currency text, p_at timestamptz default clock_timestamp()) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select case when p_currency = 'USD' then jsonb_build_object('currency', 'USD', 'per_usd', '1', 'rate_id', 0, 'rate_at', null)
    else (select jsonb_build_object('currency', f.currency, 'per_usd', trim_scale(f.per_usd)::text, 'rate_id', f.id, 'rate_at', f.at)
            from public.crm_fx293 f where f.org_id = p_org and f.currency = p_currency and f.at <= p_at order by f.at desc, f.id desc limit 1) end
$$;
-- whole minor units of one currency into whole minor units of another, through USD; null when a rate is missing
create or replace function public.crm_convert293(p_org uuid, p_from text, p_minor bigint, p_to text, p_at timestamptz default clock_timestamp()) returns bigint language sql stable security definer set search_path = pg_catalog, public as $$
  select case when p_minor is null then null when p_from = p_to then p_minor else
    (select round((p_minor::numeric / (10::numeric ^ a.decimals)) / (fa ->> 'per_usd')::numeric * (fb ->> 'per_usd')::numeric * (10::numeric ^ b.decimals))::bigint
       from public.crm_currencies293 a, public.crm_currencies293 b, lateral (select public.crm_fx_at293(p_org, p_from, p_at) fa, public.crm_fx_at293(p_org, p_to, p_at) fb) r
      where a.code = p_from and b.code = p_to and fa is not null and fb is not null) end
$$;
create or replace function public.crm_report_currency293(p_org uuid) returns text language sql stable security definer set search_path = pg_catalog, public as $$
  select coalesce((select m.report_currency from public.crm_money293 m where m.org_id = p_org), 'USD')
$$;
-- the words of a deal's money that go into its record line: currency, whole amount, decimals, the rate of this moment and the report currency
create or replace function public.crm_deal_money_words293(p_deal uuid) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('currency', m.currency, 'minor', m.minor::text, 'decimals', c.decimals, 'exact', m.exact,
           'rate', public.crm_fx_at293(m.org_id, m.currency, clock_timestamp()), 'report_currency', public.crm_report_currency293(m.org_id),
           'report_minor', public.crm_convert293(m.org_id, m.currency, m.minor, public.crm_report_currency293(m.org_id), clock_timestamp())::text)
    from public.crm_deal_money293 m join public.crm_currencies293 c on c.code = m.currency where m.deal_id = p_deal
$$;
-- a rate is written by the owner or an admin: how many of the currency make one US dollar; the record line carries it in both hashes
create or replace function public.crm_fx_set293(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; me text; cur text := upper(btrim(coalesce(p ->> 'currency', ''))); r numeric; l bigint; last_ jsonb;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; me := c ->> 'email';
  if c ->> 'role' not in ('owner', 'admin') then return public.crm_no291('managers_only'); end if;
  if cur = 'USD' then return public.crm_no291('usd_is_always_one'); end if;
  if not exists (select 1 from public.crm_currencies293 where code = cur) then return public.crm_no291('currency_not_known'); end if;
  if coalesce(p ->> 'per_usd', '') !~ '^\d{1,12}(\.\d{1,12})?$' then return public.crm_no291('amount_not_possible'); end if;
  r := (p ->> 'per_usd')::numeric; if r <= 0 then return public.crm_no291('amount_not_possible'); end if;
  perform pg_advisory_xact_lock(hashtextextended('crm_fx293:' || org::text, 0));
  last_ := public.crm_fx_at293(org, cur, clock_timestamp());
  if last_ is not null and (last_ ->> 'per_usd')::numeric = r then return jsonb_build_object('ok', true, 'same', true) || last_; end if;
  if (select count(*) from public.crm_fx293 where org_id = org and at > clock_timestamp() - interval '1 hour') >= 60 then return public.crm_no291('too_many_changes_wait'); end if;
  l := public.crm_log291(org, 'money.rate', me, cur, jsonb_build_object('per_usd', trim_scale(r)::text, 'before', last_ ->> 'per_usd'));
  insert into public.crm_fx293 (org_id, currency, per_usd, by_who, line) values (org, cur, r, me, l);
  return jsonb_build_object('ok', true, 'line', l) || public.crm_fx_at293(org, cur, clock_timestamp());
end $$;
-- where your money stands: every open deal in the report currency; a currency without a rate is counted apart and never guessed
create or replace function public.crm_money_stands293(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; rc text;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; rc := public.crm_report_currency293(org);
  return (select jsonb_build_object('ok', true, 'report_currency', rc, 'sign', (select sign from public.crm_currencies293 where code = rc), 'decimals', (select decimals from public.crm_currencies293 where code = rc),
      'open_minor', coalesce(sum(public.crm_convert293(org, m.currency, m.minor, rc)) filter (where k = 'open' and public.crm_convert293(org, m.currency, m.minor, rc) is not null), 0)::text,
      'won_this_month_minor', coalesce(sum(public.crm_convert293(org, m.currency, m.minor, rc)) filter (where k = 'won' and e.at >= date_trunc('month', now()) and public.crm_convert293(org, m.currency, m.minor, rc) is not null), 0)::text,
      'no_rate_yet', coalesce((select jsonb_agg(jsonb_build_object('currency', z.currency, 'deals', z.n)) from (select m2.currency, count(*) n from public.crm_deal_money293 m2
                        where m2.org_id = org and public.crm_convert293(org, m2.currency, m2.minor, rc) is null group by m2.currency) z), '[]'),
      'by_currency', coalesce((select jsonb_agg(jsonb_build_object('currency', z.currency, 'minor', z.s::text)) from (select m3.currency, sum(m3.minor) s from public.crm_deal_money293 m3 where m3.org_id = org group by m3.currency) z), '[]'),
      'note', 'Every deal keeps its own currency. Totals use the rates your company wrote; a currency without a rate is shown apart, never guessed.')
    from public.crm_deal_money293 m join public.crm_deals d on d.id = m.deal_id
    left join lateral (select coalesce(s.kind, case when d.stage::text in ('won', 'lost') then d.stage::text else 'open' end) k from (select 1) x left join public.crm_pipeline_stages s on s.pipeline_id = d.pipeline_id and s.key = d.stage::text) kk on true
    left join public.crm_deal_ends293 e on e.deal_id = d.id
    where m.org_id = org);
end $$;
-- the rates a company's own deals need right now, for the totals of the engine: how many of each currency make one US dollar; a currency without a rate is not in the list
create or replace function public.crm_rates293(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  return jsonb_build_object('ok', true, 'report_currency', public.crm_report_currency293(org), 'per_usd', (select coalesce(jsonb_object_agg(z.cur, (public.crm_fx_at293(org, z.cur) ->> 'per_usd')::numeric), '{}')
    from (select distinct m.currency cur from public.crm_deal_money293 m where m.org_id = org union select public.crm_report_currency293(org) union select 'USD') z where public.crm_fx_at293(org, z.cur) is not null));
end $$;
-- search the currencies by code, name or country; the visitor's country only puts its currency first, the company's own choice always wins
create or replace function public.crm_currency_find293(p_q text, p_country text default null) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  with q as (select lower(btrim(coalesce(p_q, ''))) w, upper(btrim(coalesce(p_country, ''))) cc),
       hit as (select c.code, c.name, c.sign, c.decimals, c.top, (select string_agg(k.name, ', ' order by k.name) from public.crm_country_currency293 k where k.currency = c.code) countries
                 from public.crm_currencies293 c, q
                where length(q.w) <= 40 and (q.w = '' or lower(c.code) like q.w || '%' or lower(c.name) like '%' || q.w || '%'
                       or exists (select 1 from public.crm_country_currency293 k where k.currency = c.code and (lower(k.name) like '%' || q.w || '%' or lower(k.country) = q.w))))
  select jsonb_build_object('ok', true, 'suggested', (select k.currency from public.crm_country_currency293 k, q where q.cc ~ '^[A-Z]{2}$' and k.country = q.cc),
    'currencies', coalesce((select jsonb_agg(jsonb_build_object('code', h.code, 'name', h.name, 'sign', h.sign, 'decimals', h.decimals, 'countries', h.countries) order by h.o)
                             from (select hit.*, row_number() over (order by (hit.code = (select k.currency from public.crm_country_currency293 k, q where k.country = q.cc)) is true desc,
                                                                    (hit.code = 'USD') desc, hit.top nulls last, hit.name) o from hit) h where h.o <= 40), '[]'))
$$;

create or replace function public.crm_keep_days293(p_org uuid) returns int language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare pl text;
begin
  if not public.crm_has_part293(p_org, 'restore') then return 0; end if;
  select x.plan into pl from public.package_seat_plan238(p_org) x;
  return coalesce((select (k.days ->> pl)::int from public.crm_parts293 k where k.part = 'restore'), 0);
end $$;
-- one line of the record worked out again from its own words and the line before it; a line that was touched is said, never hidden
create or replace function public.crm_line_proof293(p_user uuid, p_line bigint) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; l public.crm_sales_log291; b record; good boolean;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  select * into l from public.crm_sales_log291 where org_id = org and seq = p_line;
  if not found then return public.crm_no291('not_found'); end if;
  select x.h256, x.h512 into b from public.crm_sales_log291 x where x.org_id = org and x.seq = p_line - 1;
  good := l.prev256 = coalesce(b.h256, repeat('0', 64)) and l.prev512 = coalesce(b.h512, repeat('0', 128)) and (p_line = 1 or b.h256 is not null)
      and l.h256 = encode(sha256(convert_to(l.prev256 || E'\n' || public.crm_log_text291(l), 'UTF8')), 'hex') and l.h512 = encode(sha512(convert_to(l.prev512 || E'\n' || public.crm_log_text291(l), 'UTF8')), 'hex');
  return jsonb_build_object('ok', true, 'line', l.seq, 'state', case when good then 'verified' else 'broken' end, 'sha256', l.h256, 'sha512', l.h512, 'at', l.at)
      -- the words of the line, for the browser's own check, are the Proof inspector and belong to its packages
      -- and a seller reads only the words of his own lines
      || case when public.crm_has_part293(org, 'proof') and (lower(l.actor) = c ->> 'email' or c ->> 'role' in ('owner', 'admin')) then jsonb_build_object('text', public.crm_log_text291(l), 'before256', l.prev256, 'before512', l.prev512) else '{}'::jsonb end;
end $$;
-- a card is dropped, or one value is changed: only when the deal still says what the person saw
create or replace function public.crm_deal_change293(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; me text; d public.crm_deals; f text := coalesce(p ->> 'field', 'stage'); w text := p ->> 'was'; n text := p ->> 'now'; seen text; k text; why text := btrim(coalesce(p ->> 'why', '')); l bigint; m public.crm_moves293;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; me := c ->> 'email';
  if c ->> 'role' = 'viewer' then return public.crm_no291('viewer_only_reads'); end if;
  if coalesce(p ->> 'client_id', '') !~ '^[A-Za-z0-9_-]{8,64}$' then return public.crm_no291('client_id_needed'); end if;
  if f not in ('stage', 'title', 'value', 'owner', 'next_step', 'next_step_due') then return public.crm_no291('part_not_known'); end if;
  select * into d from public.crm_deals where id = public.crm_uuid291(p ->> 'id') and org_id = org for update;
  if not found then return public.crm_no291('not_found'); end if;
  select * into m from public.crm_moves293 where org_id = org and client_id = p ->> 'client_id';
  if found then return case when m.deal_id = d.id then jsonb_build_object('ok', true, 'already', true, 'state', 'pending', 'line', m.line) else public.crm_no291('client_id_needed') end; end if;
  -- a card on the shared board may be moved by every colleague who may write, as it is today; the line names him
  if f <> 'stage' and lower(coalesce(d.owner, '')) <> me and c ->> 'role' not in ('owner', 'admin') then return public.crm_no291('deal_of_another_person'); end if;
  seen := case f when 'stage' then d.stage::text when 'title' then d.title when 'value' then trim_scale(d.value)::text when 'owner' then lower(d.owner) when 'next_step' then d.next_step else d.next_step_due::text end;
  if f = 'value' and coalesce(w, '') ~ '^\d{1,13}(\.\d{1,3})?$' then w := trim_scale(w::numeric)::text; end if;
  if coalesce(seen, '') <> coalesce(w, '') then return public.crm_no291('someone_changed_it') || jsonb_build_object('field', f, 'now', seen); end if;
  if coalesce(n, '') = coalesce(seen, '') then return jsonb_build_object('ok', true, 'same', true); end if;
  if f = 'stage' then
    if coalesce(n, '') !~ '^[a-z][a-z0-9_]{0,29}$' or (n not in ('new', 'qualified', 'proposal', 'negotiation', 'won', 'lost') and not exists (select 1 from public.crm_pipeline_stages s where s.pipeline_id = d.pipeline_id and s.key = n)) then return public.crm_no291('stage_not_in_this_pipeline'); end if;
    k := coalesce((select s.kind from public.crm_pipeline_stages s where s.pipeline_id = d.pipeline_id and s.key = n), case when n in ('won', 'lost') then n else 'open' end);
    if k = 'lost' and public.crm_has_part293(org, 'lost_reason') and length(why) not between 3 and 300 then return public.crm_no291('a_reason_is_needed'); end if;
  elsif f = 'title' then if length(btrim(coalesce(n, ''))) not between 1 and 200 then return public.crm_no291('name_needed'); end if;
  elsif f = 'value' then
    if coalesce(n, '') !~ '^\d{1,13}(\.\d{1,3})?$' then return public.crm_no291('amount_not_possible'); end if;
    if public.crm_minor293(n::numeric, d.currency) is null then return public.crm_no291('amount_does_not_fit_the_currency'); end if;
  elsif f = 'owner' then n := public.crm_mail291(n); if n is null or not public.crm_member291(org, n) then return public.crm_no291('person_not_in_company'); end if;
  elsif f = 'next_step' then if length(coalesce(n, '')) > 300 then return public.crm_no291('words_too_long_or_not_readable'); end if;
  elsif coalesce(n, '') <> '' and public.crm_date291(n) is null then return public.crm_no291('day_not_understood'); end if;
  perform set_config('anexo.who293', me, true);
  update public.crm_deals set stage = case when f = 'stage' then n else stage end, title = case when f = 'title' then btrim(n) else title end, value = case when f = 'value' then n::numeric else value end,
         owner = case when f = 'owner' then n else owner end, next_step = case when f = 'next_step' then nullif(btrim(n), '') else next_step end, next_step_due = case when f = 'next_step_due' then public.crm_date291(n) else next_step_due end,
         probability = case when f = 'stage' then coalesce((select s.probability from public.crm_pipeline_stages s where s.pipeline_id = d.pipeline_id and s.key = n), case n when 'won' then 100 when 'lost' then 0 end, probability) else probability end, updated_at = now()
    where id = d.id;
  l := public.crm_log291(org, case when f = 'stage' then 'deal.move' else 'deal.change' end, me, d.id::text, jsonb_strip_nulls(jsonb_build_object('field', f, 'was', left(seen, 300), 'now', left(n, 300), 'why', nullif(why, ''), 'money', public.crm_deal_money_words293(d.id))));
  insert into public.crm_moves293 (org_id, client_id, deal_id, line) values (org, p ->> 'client_id', d.id, l);
  perform set_config('anexo.who293', '', true);
  -- pending: the line is written with the move; the screen says Verified only after the line was read back and worked out again
  return jsonb_build_object('ok', true, 'state', 'pending', 'line', l);
end $$;
create or replace function public.crm_deal_delete293(p_user uuid, p_id uuid) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; me text; d public.crm_deals; l bigint; k int;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; me := c ->> 'email';
  if c ->> 'role' = 'viewer' then return public.crm_no291('viewer_only_reads'); end if;
  select * into d from public.crm_deals where id = p_id and org_id = org for update; if not found then return public.crm_no291('not_found'); end if;
  if lower(coalesce(d.owner, '')) <> me and c ->> 'role' not in ('owner', 'admin') then return public.crm_no291('deal_of_another_person'); end if;
  k := public.crm_keep_days293(org);
  perform set_config('anexo.who293', me, true); delete from public.crm_deals where id = d.id; perform set_config('anexo.who293', '', true);
  l := public.crm_log291(org, 'deal.deleted', me, d.id::text, jsonb_build_object('kept_days', k));
  return jsonb_build_object('ok', true, 'state', 'pending', 'line', l, 'kept_days', k, 'bin', (select max(b.id) from public.crm_bin293 b where b.org_id = org and b.deal_id = d.id and b.kind = 'deleted'));
end $$;
-- everything that takes a deal away or changes a value passes here, also the older doors; a company without the part keeps nothing
create or replace function public.crm_deal_bin293() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare w text := nullif(current_setting('anexo.who293', true), ''); f text; a jsonb; b jsonb;
begin
  if old.org_id is null or coalesce(current_setting('anexo.back293', true), '') = 'on' or not exists (select 1 from public.organisations where id = old.org_id) or public.crm_keep_days293(old.org_id) = 0 then return case when tg_op = 'DELETE' then old else null end; end if;
  if tg_op = 'DELETE' then
    insert into public.crm_bin293 (org_id, deal_id, title, owner, kind, was, story, who) values (old.org_id, old.id, old.title, lower(old.owner), 'deleted', to_jsonb(old), jsonb_build_object(
      'activities', (select coalesce(jsonb_agg(to_jsonb(x)), '[]') from (select * from public.crm_activities y where y.deal_id = old.id limit 2000) x), 'insights', (select coalesce(jsonb_agg(to_jsonb(x)), '[]') from (select * from public.crm_insights y where y.deal_id = old.id limit 2000) x),
      'ended', (select to_jsonb(e) from public.crm_deal_ends293 e where e.deal_id = old.id)), w);
    return old;
  end if;
  a := to_jsonb(old); b := to_jsonb(new);
  foreach f in array array['title', 'company', 'contact_email', 'value', 'currency', 'owner', 'next_step', 'next_step_due'] loop
    if (a -> f) is distinct from (b -> f) then
      insert into public.crm_bin293 (org_id, deal_id, title, owner, kind, field, was, is_now, who) values (old.org_id, old.id, new.title, lower(new.owner), 'changed', f, a -> f, b -> f, w);
    end if;
  end loop;
  return null;
end $$;
create or replace function public.crm_bin_list293(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; k int; mg boolean;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; k := public.crm_keep_days293(org); mg := c ->> 'role' in ('owner', 'admin');
  if k = 0 then return public.crm_no291('not_in_this_package') || jsonb_build_object('package', (select from_plan from public.crm_parts293 where part = 'restore')); end if;
  return jsonb_build_object('ok', true, 'days', k, 'items', (select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'deal', b.deal_id, 'title', b.title, 'kind', b.kind, 'field', b.field, 'was', case when b.kind = 'changed' then b.was else jsonb_build_object('value', b.was -> 'value', 'currency', b.was -> 'currency', 'stage', b.was -> 'stage') end,
             'now', b.is_now, 'who', b.who, 'at', b.at, 'days_left', greatest(0, k - floor(extract(epoch from now() - b.at) / 86400)::int)) order by b.at desc), '[]')
      from (select * from public.crm_bin293 z where z.org_id = org and z.back_at is null and z.at > now() - make_interval(days => k) and (mg or z.owner = c ->> 'email' or z.who = c ->> 'email') order by z.at desc limit 200) b));
end $$;
create or replace function public.crm_restore293(p_user uuid, p_id bigint) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; me text; k int; b public.crm_bin293; d public.crm_deals; r public.crm_deals; cur jsonb; l bigint; note text;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; me := c ->> 'email'; k := public.crm_keep_days293(org);
  if c ->> 'role' = 'viewer' then return public.crm_no291('viewer_only_reads'); end if;
  if k = 0 then return public.crm_no291('not_in_this_package'); end if;
  select * into b from public.crm_bin293 where id = p_id and org_id = org for update;
  if not found or (c ->> 'role' not in ('owner', 'admin') and b.owner is distinct from me and b.who is distinct from me) then return public.crm_no291('not_found'); end if;
  if b.back_at is not null then return '{"ok":true,"already":true}'; end if;
  if b.at <= now() - make_interval(days => k) then return public.crm_no291('the_days_are_over') || jsonb_build_object('days', k); end if;
  perform set_config('anexo.back293', 'on', true);
  if b.kind = 'deleted' then
    if exists (select 1 from public.crm_deals where id = b.deal_id) then perform set_config('anexo.back293', '', true); return public.crm_no291('the_deal_is_here'); end if;
    r := jsonb_populate_record(null::public.crm_deals, b.was);
    if r.pipeline_id is not null and not exists (select 1 from public.crm_pipelines where id = r.pipeline_id) then r.pipeline_id := null; note := 'its pipeline is gone'; end if;
    if r.stage::text not in ('new', 'qualified', 'proposal', 'negotiation', 'won', 'lost') and not exists (select 1 from public.crm_pipeline_stages s where s.pipeline_id = r.pipeline_id and s.key = r.stage::text) then r.stage := 'new'; note := 'its stage is gone, it stands in New'; end if;
    if r.lead_id is not null and not exists (select 1 from public.crm_leads where id = r.lead_id) then r.lead_id := null; end if;
    insert into public.crm_deals select r.*;
    insert into public.crm_activities select x.* from jsonb_populate_recordset(null::public.crm_activities, b.story -> 'activities') x on conflict do nothing;
    insert into public.crm_insights select x.* from jsonb_populate_recordset(null::public.crm_insights, b.story -> 'insights') x on conflict do nothing;
    if jsonb_typeof(b.story -> 'ended') = 'object' then update public.crm_deal_ends293 e set at = (b.story #>> '{ended,at}')::timestamptz, measured = (b.story #>> '{ended,measured}')::boolean where e.deal_id = b.deal_id; end if;
  else
    select * into d from public.crm_deals where id = b.deal_id and org_id = org for update;
    if not found then perform set_config('anexo.back293', '', true); return public.crm_no291('restore_the_deal_first'); end if;
    cur := to_jsonb(d) -> b.field;
    if cur is distinct from b.is_now then perform set_config('anexo.back293', '', true); return public.crm_no291('changed_again_since') || jsonb_build_object('now', cur); end if;
    r := jsonb_populate_record(d, jsonb_build_object(b.field, b.was));
    update public.crm_deals set title = r.title, company = r.company, contact_email = r.contact_email, value = r.value, currency = r.currency, owner = r.owner, next_step = r.next_step, next_step_due = r.next_step_due, updated_at = now() where id = d.id;
  end if;
  perform set_config('anexo.back293', '', true);
  update public.crm_bin293 set back_at = clock_timestamp(), back_by = me where id = b.id;
  l := public.crm_log291(org, 'deal.restored', me, b.deal_id::text, jsonb_strip_nulls(jsonb_build_object('kind', b.kind, 'field', b.field)));
  return jsonb_strip_nulls(jsonb_build_object('ok', true, 'state', 'pending', 'line', l, 'note', note));
end $$;
-- a person who asked to be forgotten must not live on in the bin
create or replace function public.crm_bin_forget293(p_user uuid, p_email text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); e text := public.crm_mail291(p_email); n int;
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  if c ->> 'role' not in ('owner', 'admin') then return public.crm_no291('managers_only'); end if;
  if e is null then return public.crm_no291('not_found'); end if;
  delete from public.crm_bin293 b where b.org_id = (c ->> 'org_id')::uuid and (lower(b.was ->> 'contact_email') = e or (b.field = 'contact_email' and e in (lower(b.was #>> '{}'), lower(b.is_now #>> '{}')))); get diagnostics n = row_count;
  perform public.crm_log291((c ->> 'org_id')::uuid, 'bin.forgotten', c ->> 'email', encode(sha256(convert_to(e, 'UTF8')), 'hex'), jsonb_build_object('items', n));
  return jsonb_build_object('ok', true, 'items', n);
end $$;
-- Focus Mode and 2D belong to the person and follow him to every device; null = only read
create or replace function public.crm_focus293(p_user uuid, p_focus boolean default null, p_flat boolean default null) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); has boolean; v public.crm_view293;
begin
  if not (c ->> 'ok')::boolean then return c; end if; has := public.crm_has_part293((c ->> 'org_id')::uuid, 'pipeline_3d');
  if (p_focus is not null or p_flat is not null) and has then
    insert into public.crm_view293 (person, focus, flat) values (c ->> 'email', coalesce(p_focus, false), coalesce(p_flat, false))
      on conflict (person) do update set focus = coalesce(p_focus, crm_view293.focus), flat = coalesce(p_flat, crm_view293.flat), at = now();
  end if;
  select * into v from public.crm_view293 where person = c ->> 'email';
  -- draw_3d is the one word the screen asks before it loads or starts any 3D
  return jsonb_build_object('ok', true, 'focus', coalesce(v.focus, false), 'flat', coalesce(v.flat, false), 'draw_3d', has and not coalesce(v.focus, false) and not coalesce(v.flat, false));
end $$;

-- what the screen draws: the parts this company has, and the next package for the others (an offer in plain words, never a lock sign)
create or replace function public.crm_screen293(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; pl text;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  select x.plan into pl from public.package_seat_plan238(org) x;
  return jsonb_build_object('ok', true, 'plan', pl, 'role', c ->> 'role', 'may_write', c ->> 'role' <> 'viewer', 'draw_3d', public.crm_has_part293(org, 'pipeline_3d') and not coalesce((select v.focus or v.flat from public.crm_view293 v where v.person = c ->> 'email'), false), 'restore_days', public.crm_keep_days293(org), 'currency', public.crm_currency293(org),
    'parts', (select coalesce(jsonb_agg(jsonb_build_object('part', k.part, 'words', k.words, 'days', k.days -> pl) order by k.pos), '[]') from public.crm_parts293 k where public.crm_has_part293(org, k.part)),
    'offers', (select coalesce(jsonb_agg(jsonb_build_object('part', k.part, 'words', k.words, 'package', k.from_plan) order by k.pos), '[]') from public.crm_parts293 k where k.state = 'ready' and not public.crm_has_part293(org, k.part)),
    'soon', (select coalesce(jsonb_agg(jsonb_build_object('part', k.part, 'words', k.words) order by k.pos), '[]') from public.crm_parts293 k where k.state = 'soon'));
end $$;

-- 17) THE PACKAGE TABLE AS THE CARDS SAY IT (docs/claude/state/CARD-CHANGES-30DEC.json) ---------------------------------------------------------------------------
-- the record of E290 learns three more words; every older word stays allowed
do $k$ begin
  if not exists (select 1 from pg_constraint where conrelid = 'public.package_log290'::regclass and conname = 'package_log290_kind_check' and pg_get_constraintdef(oid) like '%prices.change%') then
    perform set_config('anexo.p290_door', 'on', true);
    perform pg_temp.e293_ddl('alter table public.package_log290 drop constraint if exists package_log290_kind_check, add constraint package_log290_kind_check check (kind in (''install'', ''feature.add'', ''feature.stage'', ''feature.package'', ''feature.words'', ''limit.set'', ''feature.leave'', ''card.put'', ''prices.change''))');
    perform set_config('anexo.p290_door', '', true);
  end if;
end $k$;
do $c$ declare r jsonb; x record; k int; fs text[]; begin
  -- a) the lines he deleted, and ANEXOChat which has its own packages (P11)
  select array_agg(feat) into fs from (
    select f.feat from public.package_features290 f where f.feat like 'chat.%'
    union all select v from unnest(array['crm.email_open_tracking_on_crm_sent_messages', 'crm.click_tracking_on_links_in_your_emails', 'crm.payment_collection_clients_pay_online_payment_auto',
      'enterprise.single_sign_on_saml_oidc_with_your', 'enterprise.dedicated_account_manager_for_your_company', 'enterprise.dedicated_server_resources_isolated_performance_for_your',
      'enterprise.99_99_uptime_sla_with_service_credits', 'enterprise.on_premise_or_private_cloud_deployment_option', 'enterprise.custom_security_review_and_compliance_documentation_pack',
      'enterprise.white_glove_migration_we_import_your_existing', 'enterprise.custom_training_sessions_for_your_team', 'enterprise.quarterly_business_review_with_our_team',
      'enterprise.direct_engineering_support_line']) v where exists (select 1 from public.package_features290 f where f.feat = v)) z;
  if fs is not null then
    r := public.package_feature_leave293(fs, 'his words of 30 Dec 2026, 11:33, 12:11 and 13:20: these lines leave the cards; ANEXOChat has its own packages', true);
    if not (r ->> 'ok')::boolean then raise exception 'E293: the deleted lines did not leave: %', r; end if;
  end if;
  -- b) the lines that came
  for x in select * from (values
      ('mail.no_open_or_click_tracking_your_mail_never', 'mail', 'No open or click tracking — your mail never reports on the people who read it', 'business', 3, 'his word of 30 Dec 2026, 11:33: no tracking, said plainly; no mail of ours carries a counting picture'),
      ('crm.two_people_write_one_quote_together_each', 'crm', 'Two people write one quote together, each sees the other''s words at once', 'business_premium', 1, 'his word of 30 Dec 2026, 11:33; its backend stands in this file (crm_quote_write293, crm_quote_live293)')) v(f, a, w, p, s, y) loop
    if not exists (select 1 from public.package_features290 where feat = x.f) then
      r := public.package_feature_add290(x.f, x.a, x.w, x.p, '{}', x.y, true); if not (r ->> 'ok')::boolean then raise exception 'E293: % did not come: %', x.f, r; end if;
    end if;
    for k in (select stage + 1 from public.package_features290 where feat = x.f)..x.s loop
      r := public.package_feature_stage290(x.f, k, x.y, true); if not (r ->> 'ok')::boolean then raise exception 'E293: % did not move to step %: %', x.f, k, r; end if;
    end loop;
  end loop;
  r := public.package_card_put293('business_max', 'crm.two_people_write_one_quote_together_each', 'his word of 30 Dec 2026, 11:33: Business Premium and Business Max', true);
  if not (r ->> 'ok')::boolean then raise exception 'E293: the Business Max card: %', r; end if;
  -- c) the price table
  r := public.package_prices_change293('[
    ["Mailboxes and storage", "ANEXOChat files up to"],
    ["Workspace", "ANEXOChat company chat"],
    ["CRM and sales", "Sales pipelines and stages"],
    ["CRM and sales", "Every email becomes a trackable lead"],
    ["CRM and sales", "Every email, call note, invoice and case of a customer on one timeline"],
    ["CRM and sales", "If this, then that: your own rules"],
    ["CRM and sales", "Quote and proposal builder"],
    ["CRM and sales", "Customer signs the quote with a click"],
    ["CRM and sales", "Invoices and payments on the customer record"],
    ["CRM and sales", "Customer portal: quotes, invoices, cases, documents"],
    ["CRM and sales", "Your own logo on the portal and quotes"],
    ["CRM and sales", "Build your own reports"],
    ["CRM and sales", "Lead scoring by your own rules"],
    ["CRM and sales", "New leads shared out in turn"],
    ["CRM and sales", "Response timers and escalation"],
    ["CRM and sales", "Single sign-on (SAML)"],
    ["CRM and sales", "Audit record export"],
    ["CRM and sales", "Dedicated account manager"],
    ["CRM and sales", "Dedicated server resources"],
    ["CRM and sales", "On your own servers or a private cloud"],
    ["CRM and sales", "Uptime guarantee (99.99%)"],
    ["Security technology", "Time Machine and dual-signed export receipts"],
    ["Support", "Human support (no ticket portal)"],
    ["Support", "Answered by a person, not a portal"],
    ["Support", "Priority Support"],
    ["Support", "Managed Migration to Anexomail from your old provider"]]'::jsonb, '[
    {"row": ["CRM and sales", "Sales pipelines and stages", "—", "—", "Coming soon · 1 pipeline, 5 stages", "Coming soon · 3 pipelines, unlimited stages", "Coming soon · unlimited", "Unlimited"]},
    {"row": ["CRM and sales", "Every email becomes a trackable lead", "—", "—", "Coming soon", "Coming soon", "Coming soon", "Included"]},
    {"row": ["CRM and sales", "Every email, call note, invoice and case of a customer on one timeline", "—", "—", "Coming soon", "Coming soon", "Coming soon", "Included"]},
    {"row": ["CRM and sales", "If this, then that: your own rules", "—", "—", "—", "Coming soon · up to 50 rules", "Coming soon · unlimited rules", "Unlimited rules"]},
    {"row": ["CRM and sales", "Quote and proposal builder", "—", "—", "—", "Coming soon", "Coming soon", "Included"]},
    {"row": ["CRM and sales", "Two people write one quote together", "—", "—", "—", "—", "Coming soon", "Coming soon"], "after": "Quote and proposal builder"},
    {"row": ["CRM and sales", "Customer signs the quote with a click", "—", "—", "—", "Coming soon", "Coming soon", "Included"]},
    {"row": ["CRM and sales", "Invoices and payments on the customer record", "—", "—", "—", "—", "Coming soon", "Included"]},
    {"row": ["CRM and sales", "Customer portal: quotes, invoices, cases, documents", "—", "—", "—", "—", "Coming soon", "Included"]},
    {"row": ["CRM and sales", "Your own logo on the portal and quotes", "—", "—", "—", "—", "Coming soon", "Included"]},
    {"row": ["CRM and sales", "Build your own reports", "—", "—", "—", "—", "Coming soon", "Included"]},
    {"row": ["CRM and sales", "Lead scoring by your own rules", "—", "—", "—", "—", "Coming soon", "Included"]},
    {"row": ["CRM and sales", "New leads shared out in turn", "—", "—", "—", "—", "Coming soon", "Included"]},
    {"row": ["CRM and sales", "Response timers and escalation", "—", "—", "—", "—", "Coming soon", "Included"]},
    {"row": ["CRM and sales", "Audit record export", "—", "—", "—", "—", "—", "Included"]},
    {"row": ["Security technology", "Time Machine and dual-signed export receipts", "—", "—", "—", "—", "Coming soon", "Included"]},
    {"row": ["Resolution Hub (Support)", "Human support (no ticket portal)", "Reply within 72h", "Reply within 48h", "Reply within 24h", "Reply within 12h", "Reply within 12h", "Reply within 12h"]},
    {"row": ["Resolution Hub (Support)", "Answered by a person, not a portal", "Included", "Included", "Included", "Included", "Included", "Included"]},
    {"row": ["Resolution Hub (Support)", "Priority Support", "Add-on £790/mo", "Add-on £790/mo", "Included", "Included", "Included", "Included"]},
    {"row": ["Resolution Hub (Support)", "Managed Migration to Anexomail from your old provider", "Coming soon", "Coming soon", "Coming soon", "Coming soon", "Coming soon", "Coming soon"]}]'::jsonb,
    'the price table as the plans page says it since his words of 30 and 31 Dec 2026', true);
  if not (r ->> 'ok')::boolean then raise exception 'E293: the price table: %', r; end if;
end $c$;

-- 17b) THE CARD LINES THAT LEFT OR CAME, WORD FOR WORD AS THE CARDS SAY THEM (docs/claude/state/CARD-CHANGES-30DEC.json): '~ ' is a line of the card, '#~ ' its heading.
--   After this file the database must say what the cards say: no line that left stands on that card, every line that came does. Proved by the selftest and CHECK_E293.
create or replace function public.package_card_changes293() returns table (plan text, way text, line text) language sql immutable set search_path = pg_catalog as $$
  select * from (values
    ('business', 'left', '~ Email open tracking on CRM-sent messages'),
    ('business', 'left', '~ Click tracking on links in your emails'),
    ('business', 'left', '#~ ANEXOChat'),
    ('business', 'left', '~ ANEXOChat included — company chat for your whole team'),
    ('business', 'left', '~ Send files up to 500MB in chat'),
    ('business', 'left', '~ Voice notes, photos, video and documents in chat'),
    ('business', 'left', '~ Reply, forward, edit, star and pin messages'),
    ('business', 'left', '~ Delete for me or for everyone'),
    ('business', 'left', '~ Report a message, person, file or conversation'),
    ('business', 'left', '~ Turn a message into a task, promise or decision'),
    ('business', 'left', '~ Video calls with screen share, up to 8 people'),
    ('business', 'came', 'No open or click tracking — your mail never reports on the people who read it'),
    ('business_pro', 'left', '#~ ANEXOChat'),
    ('business_pro', 'left', '~ ANEXOChat included — company chat for your whole company'),
    ('business_pro', 'left', '~ Send files and videos up to 1.5GB in chat'),
    ('business_pro', 'left', '~ Large uploads carry on after a dropped connection'),
    ('business_pro', 'left', '~ Company-wide delete for everyone, with an audit record'),
    ('business_pro', 'left', '~ Tamper-evident conversation record'),
    ('business_pro', 'left', '~ Safety review of reports'),
    ('business_pro', 'left', '~ 8K video calls, up to 40 people'),
    ('business_pro', 'left', '~ Email and chat in one thread'),
    ('business_premium', 'left', '~ Payment collection — clients pay online, payment auto-syncs to the deal'),
    ('business_premium', 'left', '#~ ANEXOChat'),
    ('business_premium', 'left', '~ ANEXOChat included — send files and videos up to 4GB in chat'),
    ('business_premium', 'came', '~ Two people write one quote together, each sees the other''s words at once'),
    ('business_max', 'left', '~ Single Sign-On — SAML / OIDC with your identity provider'),
    ('business_max', 'left', '~ Dedicated account manager for your company'),
    ('business_max', 'left', '~ Dedicated server resources — isolated performance for your account'),
    ('business_max', 'left', '~ 99.99% uptime SLA with service credits'),
    ('business_max', 'left', '~ On-premise or private cloud deployment option'),
    ('business_max', 'left', '~ Custom security review and compliance documentation pack'),
    ('business_max', 'left', '~ White-glove migration — we import your existing CRM and mail history for you'),
    ('business_max', 'left', '~ Custom training sessions for your team'),
    ('business_max', 'left', '~ Quarterly business review with our team'),
    ('business_max', 'left', '~ Direct engineering support line'),
    ('business_max', 'left', '#~ ANEXOChat'),
    ('business_max', 'left', '~ ANEXOChat included — send files and videos up to 10GB in chat'),
    ('business_max', 'came', '~ Two people write one quote together, each sees the other''s words at once')
  ) v(plan, way, line)
$$;
create or replace function public.package_card_drift293() returns table (plan text, way text, line text) language sql stable security definer set search_path = pg_catalog, public as $$
  -- a line that left but still stands, or a line that came but is missing; ANEXOChat is matched on its words, never on a guess
  select c.plan, c.way, c.line from public.package_card_changes293() c
   where (c.way = 'left' and exists (select 1 from public.package_cards290 k where k.plan = c.plan and k.words = regexp_replace(c.line, '^#?~ ', '')))
      or (c.way = 'came' and not exists (select 1 from public.package_cards290 k where k.plan = c.plan and k.words = regexp_replace(c.line, '^#?~ ', '')))
$$;

-- 18) THE INDEXES THAT WERE MISSING (a foreign key without one makes a delete read the whole table) ---------------------------------------------------------------
do $i$ declare x record; begin
  for x in select * from (values
      ('ix293_cards_feat', 'package_cards290 (feat)'), ('ix293_limits_key', 'package_limits290 (key)'), ('ix293_area_line', 'package_area_tech290 (line_no)'), ('ix293_receipts_scope', 'support_receipts290 (scope)'),
      ('ix293_invoices_quote', 'crm_invoices291 (quote_id)'), ('ix293_payments_invoice', 'crm_payments291 (invoice_id)'), ('ix293_ticket_lines', 'crm_ticket_lines291 (ticket_id)'),
      ('ix293_campaigns_segment', 'crm_campaigns291 (segment_id)'), ('ix293_inbox_group', 'crm_inbox291 (group_id)'), ('ix293_pipe_teams_group', 'crm_pipe_teams292 (group_id)'),
      ('ix293_field_pipes_pipe', 'crm_field_pipes292 (pipeline_id)'), ('ix293_ends_org', 'crm_deal_ends293 (org_id, at)'), ('ix293_targets_cur', 'crm_targets293 (currency)'), ('ix293_money_cur', 'crm_money293 (currency)'),
      ('ix293_parts_plan', 'crm_parts293 (from_plan)'), ('ix293_policy_texts_org', 'org_policy_texts293 (org_id)')) v(n, t) loop
    if to_regclass('public.' || x.n) is null then perform pg_temp.e293_ddl(format('create index %I on public.%s', x.n, x.t)); end if;
  end loop;
end $i$;

-- 19) DRIFT, CENSUS, GUARD ----------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_doors293() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['crm_money293', 'crm_currency_list293', 'crm_invoice_save293', 'crm_quote_save293', 'crm_invoice_paid293', 'crm_sla_save293', 'crm_target_save293', 'crm_forecast293', 'org_policy_save293',
               'org_policy_read293', 'org_policy_list293', 'crm_quote_write293', 'crm_quote_live293', 'crm_may_write293', 'crm_sweep293', 'crm_screen293', 'crm_census293', 'crm_deal_change293',
               'crm_line_proof293', 'crm_deal_delete293', 'crm_bin_list293', 'crm_restore293', 'crm_bin_forget293', 'crm_focus293', 'package_card_changes293', 'package_card_drift293', 'crm_fx_set293', 'crm_money_stands293', 'crm_currency_find293', 'crm_rates293']
$$;
create or replace function public.crm_drift293() returns table (what text) language sql stable security definer set search_path = pg_catalog, public as $$
  select t || ': the table is missing' from unnest(public.crm_tables293()) t where to_regclass('public.' || t) is null
  union all select t || ': the row wall is not forced' from unnest(public.crm_tables293()) t join pg_class c on c.oid = to_regclass('public.' || t) where not (c.relrowsecurity and c.relforcerowsecurity)
  union all select t || ': the deny rule is missing' from unnest(public.crm_tables293()) t where not exists (select 1 from pg_policy p where p.polrelid = to_regclass('public.' || t) and p.polname = 'deny293' and not p.polpermissive)
  union all select t || ': the wall against emptying is off' from unnest(public.crm_tables293()) t where not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = 'empty293' and g.tgenabled = 'A')
  union all select 'crm_parts293: ' || public.crm_parts_ladder293() where public.crm_parts_ladder293() is not null
  union all select 'crm_parts293: the ladder wall is off' where not exists (select 1 from pg_trigger g where g.tgrelid = 'public.crm_parts293'::regclass and g.tgname = 'ladder293' and g.tgenabled = 'A')
  union all select t || ': the wall against changes is off' from unnest(array['org_policy_texts293', 'org_policy_reads293', 'crm_quote_edits293', 'package_left293', 'crm_parts293', 'crm_fx293', 'crm_country_currency293']) t
              where not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = 'once293' and g.tgenabled = 'A')
  union all select g.table_name || ': ' || g.grantee || ' has ' || g.privilege_type from information_schema.role_table_grants g where g.table_schema = 'public' and g.table_name = any (public.crm_tables293()) and g.grantee in ('PUBLIC', 'anon', 'authenticated', 'service_role')
  union all select p.proname || ': ' || r.rolname || ' may run it' from pg_proc p cross join pg_roles r where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(crm|org|package)_[a-z_]*293$' and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'EXECUTE')
  union all select p.proname || ': a rule of the deals table that would stop the engine (it needs the rights of its owner)' from pg_trigger t join pg_proc p on p.oid = t.tgfoid
    where not t.tgisinternal and t.tgrelid in (to_regclass('public.crm_deals'), to_regclass('public.crm_sales_log291')) and p.proname ~ '293$' and not p.prosecdef
  union all select p.proname || ': service_role may run it' from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(crm|org|package)_[a-z_]*293$' and not (p.proname = any (public.crm_doors293())) and exists (select 1 from pg_roles where rolname = 'service_role') and has_function_privilege('service_role', p.oid, 'EXECUTE')
  union all select p.proname || ': the search path is open' from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(crm|org|package)_[a-z_]*293$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) x where x like 'search_path=%')
  union all select d || ': the door is missing' from unnest(public.crm_doors293()) d where not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = d)
  union all select 'crm_deals: a deal can not hold an own stage' where (select format_type(a.atttypid, a.atttypmod) from pg_attribute a where a.attrelid = 'public.crm_deals'::regclass and a.attname = 'stage') <> 'text'
  union all select v.t || ': the trigger ' || v.g || ' is missing' from (values ('crm_deals', 'fill293'), ('crm_deals', 'end293'), ('crm_deals', 'bin293'), ('crm_deals', 'bin_del293'), ('crm_sales_log291', 'audit293')) v(t, g) where not exists (select 1 from pg_trigger x where x.tgrelid = to_regclass('public.' || v.t) and x.tgname = v.g and x.tgenabled <> 'D')
  union all select 'packages: ' || left_.feat || ' came back' from public.package_left293 left_ join public.package_features290 f using (feat)
  union all select 'policy ' || t.policy_id || ' v' || t.version || ': the words and their hash differ' from public.org_policy_texts293 t where t.h256 <> encode(sha256(convert_to(t.words, 'UTF8')), 'hex') or t.h512 <> encode(sha512(convert_to(t.words, 'UTF8')), 'hex')
$$;
create or replace function public.crm_census293() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('currencies', (select count(*) from public.crm_currencies293), 'companies_with_bank_words', (select count(*) from public.crm_money293 where bank_words <> ''), 'targets', (select count(*) from public.crm_targets293),
    'policies', (select count(distinct policy_id) from public.org_policy_texts293), 'quotes_written_together', (select count(distinct quote_id) from public.crm_quote_edits293), 'lines_that_left_the_cards', (select count(*) from public.package_left293),
    'parts', (select jsonb_object_agg(p, n) from (select l.plan p, (select count(*) from public.crm_parts293 k where k.state = 'ready' and public.package_rank290(k.from_plan) <= l.rank) n from public.package_ladder290 l) z), 'drift', (select count(*) from public.crm_drift293()))
$$;
create or replace function public.crm_ddl_guard293() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record; v text; pt text := '((crm|org|package)_[a-z_]*293|(deny|empty|once|audit|fill|end|bin|bin_del)293)';
begin
  if coalesce(current_setting('anexo.e293_install', true), '') = 'on' and pg_has_role(session_user, (select c.relowner from pg_class c where c.oid = 'public.crm_money293'::regclass), 'MEMBER') then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ pt then raise exception 'E293 guard: % may not be dropped outside the E293 install', r.object_identity using errcode = 'P0E93'; end if;
    end loop;
    return;
  end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.object_identity ~ pt then raise exception 'E293 guard: % on % is allowed only during the E293 install', r.command_tag, r.object_identity using errcode = 'P0E93'; end if;
  end loop;
  if exists (select 1 from pg_event_trigger_ddl_commands() where command_tag in ('GRANT', 'ALTER TABLE', 'ALTER DEFAULT PRIVILEGES')) then
    -- walls and rights only, never a missing part or a data fact, so a later install is never blocked
    select string_agg(d.what, '; ') into v from public.crm_drift293() d where d.what ~ '(has |may run it|wall|deny rule|not forced|the trigger )';
    if v is not null then raise exception 'E293 guard: this statement would open a right or a wall (%); it is refused', left(v, 300) using errcode = 'P0E93'; end if;
  end if;
end $$;

-- 20) RIGHTS (after the last function) -----------------------------------------------------------------------------------------------------------------------------
do $p$ declare al text; dr text; tb text; ro text; begin
  select string_agg(p.oid::regprocedure::text, ', '), string_agg(p.oid::regprocedure::text, ', ') filter (where p.proname = any (public.crm_doors293())) into al, dr
    from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(crm|org|package)_[a-z_]*293$';
  select string_agg('public.' || quote_ident(t), ', ') into tb from unnest(public.crm_tables293()) t;
  select 'public' || coalesce(', ' || string_agg(quote_ident(rolname), ', '), '') into ro from pg_roles where rolname in ('anon', 'authenticated', 'service_role');
  perform pg_temp.e293_ddl('revoke all on function ' || al || ' from ' || ro);
  perform pg_temp.e293_ddl('revoke all on table ' || tb || ' from ' || ro);
  if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e293_ddl('grant execute on function ' || dr || ' to service_role'); end if;
end $p$;
revoke all on function public.crm_census293() from public;

-- 21) THE OLDER TABLES THAT CHANGE, LAST, SO THEIR LOCK IS SHORT -----------------------------------------------------------------------------------------------------
-- a) the role that only reads: the word is added to the type (a word added in this same run is used from the next run on)
do $r$ begin
  if exists (select 1 from pg_type where typname = 'org_role' and typnamespace = 'public'::regnamespace and typtype = 'e') and not exists (select 1 from pg_enum e join pg_type t on t.oid = e.enumtypid where t.typname = 'org_role' and t.typnamespace = 'public'::regnamespace and e.enumlabel = 'viewer') then
    perform pg_temp.e293_ddl('alter type public.org_role add value if not exists ''viewer''');
  end if;
end $r$;
-- b) deals: the stage holds the company's own word; the currency is no longer a fixed pound; the day of the end is kept
create or replace function pg_temp.e293_open(p text) returns void language plpgsql as $h$ begin
  perform set_config('anexo.e291_install', p, false); perform set_config('anexo.e292_install', p, false); perform set_config('anexo.e236_install', p, false); perform set_config('anexo.crm236_install', p, false);
end $h$;
do $d$ declare g record; defs text[] := '{}'; s text; todo text := ''; begin
  perform pg_temp.e293_open('on');
  if (select format_type(a.atttypid, a.atttypmod) from pg_attribute a where a.attrelid = 'public.crm_deals'::regclass and a.attname = 'stage') <> 'text' then
    -- a trigger that watches the column is taken off and put back word for word
    for g in select t.tgname, pg_get_triggerdef(t.oid) d from pg_trigger t join pg_attribute a on a.attrelid = t.tgrelid and a.attname = 'stage' where t.tgrelid = 'public.crm_deals'::regclass and not t.tgisinternal and a.attnum = any (t.tgattr::int2[]) loop
      defs := defs || g.d; perform pg_temp.e293_ddl(format('drop trigger %I on public.crm_deals', g.tgname));
    end loop;
    perform pg_temp.e293_ddl('alter table public.crm_deals alter column stage drop default, alter column stage type text using stage::text, alter column stage set default ''new''');
    foreach s in array defs loop perform pg_temp.e293_ddl(s); end loop;
  end if;
  if not exists (select 1 from pg_constraint where conrelid = 'public.crm_deals'::regclass and conname = 'stage_word293') then
    perform pg_temp.e293_ddl('alter table public.crm_deals add constraint stage_word293 check (stage ~ ''^[a-z][a-z0-9_]{0,29}$'') not valid');
    perform pg_temp.e293_ddl('alter table public.crm_deals validate constraint stage_word293');
  end if;
  if (select pg_get_expr(x.adbin, x.adrelid) from pg_attrdef x join pg_attribute a on a.attrelid = x.adrelid and a.attnum = x.adnum where x.adrelid = 'public.crm_deals'::regclass and a.attname = 'currency') is not null then
    perform pg_temp.e293_ddl('alter table public.crm_deals alter column currency drop default');
  end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_deals'::regclass and tgname = 'fill293') then
    perform pg_temp.e293_ddl('create trigger fill293 before insert or update of stage, pipeline_id on public.crm_deals for each row execute function public.crm_deal_currency293()'); end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_deals'::regclass and tgname = 'end293') then
    perform pg_temp.e293_ddl('create trigger end293 after insert or update of stage, pipeline_id on public.crm_deals for each row execute function public.crm_deal_end293()'); end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_deals'::regclass and tgname = 'bin293') then
    perform pg_temp.e293_ddl('create trigger bin293 after update on public.crm_deals for each row when ((old.title, old.company, old.contact_email, old.value, old.currency, old.owner, old.next_step, old.next_step_due) is distinct from (new.title, new.company, new.contact_email, new.value, new.currency, new.owner, new.next_step, new.next_step_due)) execute function public.crm_deal_bin293()'); end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_deals'::regclass and tgname = 'bin_del293') then
    perform pg_temp.e293_ddl('create trigger bin_del293 before delete on public.crm_deals for each row execute function public.crm_deal_bin293()'); end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_sales_log291'::regclass and tgname = 'audit293') then
    perform pg_temp.e293_ddl('create trigger audit293 after insert on public.crm_sales_log291 for each row when (new.kind in (''apikey.made'', ''apikey.stopped'', ''hold.started'', ''hold.ended'', ''networks.saved'', ''money.bank_words'', ''money.currency'')) execute function public.crm_audit_too293()'); end if;
  perform pg_temp.e293_open('');
end $d$;
-- deals that ended before this file: the last change is the only day known, and it is marked as not measured
insert into public.crm_deal_ends293 (deal_id, org_id, how, at, measured)
  select d.id, d.org_id, k.kind, d.updated_at, false from public.crm_deals d
    cross join lateral (select coalesce((select s.kind from public.crm_pipeline_stages s where s.pipeline_id = d.pipeline_id and s.key = d.stage), case when d.stage in ('won', 'lost') then d.stage else 'open' end) kind) k
   where d.org_id is not null and k.kind in ('won', 'lost') on conflict do nothing;

-- 22) SELFTEST (made-up companies, rolled back; the older doors are asked too, so the files are proven joined) --------------------------------------------------------
create or replace function pg_temp.e293_ok(b boolean, what text) returns void language plpgsql as $t$ begin if b is not true then raise exception 'E293 selftest failed: %', what; end if; end $t$;
create or replace function pg_temp.e293_is(j jsonb, e text, what text) returns void language plpgsql as $t$ begin if j ->> 'error' is distinct from e then raise exception 'E293 selftest failed: % (got %)', what, left(j::text, 300); end if; end $t$;
create or replace function pg_temp.e293_no(stmt text, what text) returns void language plpgsql as $t$ begin begin execute stmt; exception when others then return; end; raise exception 'E293 selftest failed: % was not refused', what; end $t$;
do $s$
declare o uuid := gen_random_uuid(); o2 uuid := gen_random_uuid(); u uuid := gen_random_uuid(); a uuid := gen_random_uuid(); v uuid := gen_random_uuid(); u2 uuid := gen_random_uuid(); me text := 'owner293@example.test'; ad text := 'admin293@example.test'; se text := 'seller293@example.test';
  r jsonb; q uuid; i uuid; d uuid; pp uuid; pid uuid; n0 int; x int; l text; k int; b1 bigint; b2 bigint; zone text; tomorrow date;
begin
  perform pg_temp.e293_ok((select count(*) from public.crm_drift293()) = 0, 'a wall, a right or a part is open: ' || coalesce((select string_agg(what, '; ') from public.crm_drift293()), ''));
  -- the packages: property over every pair (a higher package never has less), Business has exactly two parts, days only grow
  perform pg_temp.e293_ok((select count(*) from public.crm_parts293 where from_plan = 'business' and state = 'ready') = 2, 'Business has two parts of this list');
  perform pg_temp.e293_no('grant select on public.trust_heads284 to anon', 'the E284 guard still refuses a client right on the heads');
  perform pg_temp.e293_no('alter table public.trust_receipts284 no force row level security', 'the E284 guard still refuses lifting the row wall');
  perform pg_temp.e293_no('grant execute on function public.trust_head_store284 to authenticated', 'the E284 guard still refuses a door for a client');
  perform pg_temp.e293_ok(public.crm_parts_ladder293() is null, 'Business has at most two parts and every bigger package has more than the one below');
  perform pg_temp.e293_ok(not exists (select 1 from public.crm_parts293 z, lateral (select (z.days ->> 'business_pro')::int b, (z.days ->> 'business_premium')::int c, (z.days ->> 'business_max')::int e) y where z.days <> '{}' and not (b <= c and c <= e)), 'the days of a higher package are never fewer');
  perform pg_temp.e293_ok((select count(*) from (select unnest(lines) from public.crm_parts293) z) >= 20 and not exists (select 1 from public.crm_parts293 where words ~* '\mlock'), 'every part names its lines and no part speaks of a lock');
  perform pg_temp.e293_ok(not exists (select 1 from public.package_drift290()), 'the package table and its record agree: ' || coalesce((select string_agg(what, '; ') from public.package_drift290()), ''));
  perform pg_temp.e293_ok(not exists (select 1 from public.package_cards290 where words ~* '(anexochat|single sign-on|account manager|99\.99|private cloud|clients pay online|open tracking on|click tracking on)') and not exists (select 1 from public.package_prices290 where label ~* '(anexochat|single sign-on|account manager|guarantee|private cloud|dedicated server)'), 'the deleted lines are on no card and in no price row');
  perform pg_temp.e293_ok((select count(*) from public.package_prices290) = (select max(pos) from public.package_prices290) and (select p.pos + 1 from public.package_prices290 p where label = 'Quote and proposal builder') = (select pos from public.package_prices290 where label = 'Two people write one quote together'), 'the price rows stand in order');
  perform pg_temp.e293_is(jsonb_build_object('error', public.package_feature_leave293(array['support.access'], 'a written reason that is long enough', true) ->> 'why'), 'his_word_holds_support_access_with_its_three_packages', 'support access leaving its packages (refused)');
  perform pg_temp.e293_ok((public.package_prices_change293('[]', '[{"row":["CRM and sales","Row 293","a","b","c","d","e","f"]}]', 'a written reason that is long enough') ->> 'dry_run')::boolean and not exists (select 1 from public.package_prices290 where label = 'Row 293'), 'a dry run changes nothing');
  -- small rules
  perform pg_temp.e293_ok(public.crm_month293('2027-02') = '2027-02-01' and public.crm_month293('2027-13') is null and public.crm_today293('no/where') = (now() at time zone 'UTC')::date and public.crm_today293('Asia/Karachi') = (now() at time zone 'Asia/Karachi')::date, 'months and zones are read');
  perform pg_temp.e293_ok(not public.crm_amounts_ok293('[{"price":"10.50"}]', 'JPY') and public.crm_amounts_ok293('[{"price":"10.00"}]', 'JPY') and public.crm_amounts_ok293('[{"price":"10.50"}]', 'PKR') and not public.crm_amounts_ok293('[]', 'XXX'), 'an amount fits its currency');
  begin
    insert into auth.users (id, email) values (u, me), (a, ad), (v, se), (u2, 'other293@example.test');
    insert into public.organisations (id, name, slug, domain, owner_id) values (o, 'Selftest 293', 'selftest-293-' || left(o::text, 8), 'a293.test', u), (o2, 'Other 293', 'other-293-' || left(o2::text, 8), 'b293.test', u2);
    insert into public.trial_accounts (user_id, plan) values (u, 'business_max'), (u2, 'business');
    if not exists (select 1 from public.org_members where org_id = o and user_id = u) then insert into public.org_members (org_id, user_id, email, role, status) values (o, u, me, 'owner', 'active'); end if;
    if not exists (select 1 from public.org_members where org_id = o2 and user_id = u2) then insert into public.org_members (org_id, user_id, email, role, status) values (o2, u2, 'other293@example.test', 'owner', 'active'); end if;
    update public.org_members set role = 'owner', status = 'active', email = case when user_id = u then me else 'other293@example.test' end where org_id in (o, o2);
    insert into public.org_members (org_id, user_id, email, role, status) values (o, a, ad, 'admin', 'active'), (o, v, se, 'member', 'active');
    -- the screen: Business Max has every part, Business two and an offer for the rest
    perform pg_temp.e293_ok(jsonb_array_length(public.crm_screen293(u) -> 'parts') = 13 and jsonb_array_length(public.crm_screen293(u2) -> 'parts') = 2 and jsonb_array_length(public.crm_screen293(u2) -> 'offers') = 11 and public.crm_screen293(u)::text like '%"days": 90%', 'each package draws its own parts');
    perform pg_temp.e293_ok((select bool_and(jsonb_array_length(public.crm_screen293(z) -> 'soon') = 2 and not (public.crm_screen293(z) -> 'parts')::text ~ '(anexochat|outside)' and not (public.crm_screen293(z) -> 'offers')::text ~ '(anexochat|outside)') from unnest(array[u, u2]) z) and not public.crm_has_part293(o, 'anexochat_join'), 'what is not built is said as coming soon, never as a part or an offer');
    -- money words
    perform pg_temp.e293_is(public.crm_money293(v, '{"currency":"PKR"}'), 'managers_only', 'a seller changing the currency (refused)');
    perform pg_temp.e293_is(public.crm_money293(a, '{"bank_words":"Bank X"}'), 'owner_only', 'an admin changing the bank words (refused)');
    perform pg_temp.e293_is(public.crm_money293(u, '{"currency":"ZZZ"}'), 'currency_not_known', 'an unknown currency (refused)');
    r := public.crm_money293(u, '{"currency":"PKR","bank_words":"Bank 293, IBAN PK00TEST"}');
    perform pg_temp.e293_ok(r ->> 'currency' = 'PKR' and r ->> 'sign' = 'Rs' and (public.crm_money293(v, '{}') ->> 'may_change_currency') = 'false', 'the company has its own currency');
    perform pg_temp.e293_ok(not exists (select 1 from public.crm_sales_log291 where org_id = o and detail::text like '%PK00TEST%') and (select count(*) from public.crm_alerts291 where org_id = o and kind = 'money') = 2, 'the record holds no account number and both managers are told');
    perform pg_temp.e293_ok(exists (select 1 from public.org_audit_chain where org_id = o and action = 'crm.money.bank_words'), 'changed bank words stand in the audit record');
    perform pg_temp.e293_ok((public.crm_money293(u, '{"currency":"PKR"}') ->> 'same')::boolean, 'the same words twice write nothing');
    -- a deal: currency of the company, an own stage, the day of the end
    insert into public.crm_deals (org_id, title, contact_email, value, owner) values (o, 'Deal 293', 'client293@shop.test', 900, se) returning id into d;
    perform pg_temp.e293_ok((select currency = 'PKR' and stage = 'new' from public.crm_deals where id = d), 'a new deal takes the currency of its company');
    r := public.crm_pipeline_save(o::text, null, 'Own 293', '[{"key":"first_call","label":"First call","probability":10},{"key":"site_visit","label":"Site visit","probability":60},{"key":"signed_up","label":"Signed up","probability":100,"kind":"won"},{"key":"gone","label":"Gone","probability":0,"kind":"lost"}]', me, -1);
    pp := (r ->> 'id')::uuid; perform pg_temp.e293_ok(pp is not null, 'a pipeline with own stages is saved: ' || r::text);
    update public.crm_deals set pipeline_id = pp, stage = 'site_visit' where id = d;
    perform pg_temp.e293_ok((select stage from public.crm_deals where id = d) = 'site_visit' and not exists (select 1 from public.crm_deal_ends293 where deal_id = d), 'a deal stands in an own stage');
    perform pg_temp.e293_no(format('update public.crm_deals set stage = %L where id = %L', 'no_such_stage', d), 'a stage the pipeline does not have (refused)');
    perform pg_temp.e293_no(format('update public.crm_deals set stage = %L where id = %L', 'Bad Stage!', d), 'a stage that is not a word (refused)');
    update public.crm_deals set stage = 'signed_up' where id = d;
    perform pg_temp.e293_ok((select how = 'won' and measured from public.crm_deal_ends293 where deal_id = d), 'the day it was won is kept');
    perform pg_temp.e293_ok(not exists (select 1 from public.package_card_drift293()), 'every card line that left is gone and every line that came stands: ' || coalesce((select string_agg(plan || ' ' || way || ' ' || line, '; ') from public.package_card_drift293()), ''));
    -- moment 1: the card moves, the line is pending, then worked out again = verified
    r := public.crm_deal_change293(v, jsonb_build_object('id', d, 'was', 'signed_up', 'now', 'site_visit', 'client_id', 'move293-1'));
    perform pg_temp.e293_ok(r ->> 'state' = 'pending' and public.crm_line_proof293(v, (r ->> 'line')::bigint) ->> 'state' = 'verified' and public.crm_line_proof293(v, (r ->> 'line')::bigint) ? 'text', 'pending becomes verified: ' || r::text);
    perform pg_temp.e293_ok((public.crm_deal_change293(v, jsonb_build_object('id', d, 'was', 'signed_up', 'now', 'site_visit', 'client_id', 'move293-1')) ->> 'line') = r ->> 'line', 'a move sent twice is one line');
    perform pg_temp.e293_is(public.crm_deal_change293(u, jsonb_build_object('id', d, 'was', 'signed_up', 'now', 'first_call', 'client_id', 'move293-2')), 'someone_changed_it', 'moving a card that has moved (refused)');
    perform pg_temp.e293_is(public.crm_deal_change293(u, jsonb_build_object('id', d, 'was', 'site_visit', 'now', 'nowhere', 'client_id', 'move293-3')), 'stage_not_in_this_pipeline', 'a stage of nobody (refused)');
    perform pg_temp.e293_is(public.crm_deal_change293(u, jsonb_build_object('id', d, 'was', 'site_visit', 'now', 'gone', 'client_id', 'move293-4')), 'a_reason_is_needed', 'losing a deal without a reason (refused)');
    perform pg_temp.e293_is(public.crm_deal_change293(u2, jsonb_build_object('id', d, 'was', 'site_visit', 'now', 'first_call', 'client_id', 'move293-5')), 'not_found', 'a deal of another company (refused)');
    -- his 09:14 word: whole minor units with the own currency, USD first, the company's own rates, the rate locked in the line
    perform pg_temp.e293_ok((select currency = 'PKR' and minor = 90000 and exact from public.crm_deal_money293 where deal_id = d), 'the deal keeps 900 PKR as 90000 paisa');
    perform pg_temp.e293_ok(public.crm_money293(u, '{}') ->> 'report_currency' = 'USD' and public.crm_report_currency293(o) = 'USD', 'the report currency is USD first');
    perform public.crm_money293(u, '{"report_currency":"GBP"}');
    perform pg_temp.e293_ok(public.crm_report_currency293(o) = 'GBP' and (select target = 'GBP' and detail ->> 'before' = 'USD' from public.crm_sales_log291 where org_id = o and kind = 'money.report_currency' order by seq desc limit 1), 'another report currency is chosen and the line names the one before');
    perform public.crm_money293(u, '{"report_currency":"USD"}'); perform pg_temp.e293_ok((select currency from public.crm_money293 where org_id = o) = 'PKR', 'the report currency never touches the own currency');
    perform pg_temp.e293_no(format('update public.crm_deals set value = 1.234 where id = %L', d), 'an amount with more digits than its currency has (refused, never rounded)');
    perform pg_temp.e293_is(public.crm_deal_change293(u, jsonb_build_object('id', d, 'field', 'value', 'was', '900', 'now', '900.555', 'client_id', 'money293-0')), 'amount_does_not_fit_the_currency', 'three digits after the point for rupees (refused, never rounded)');
    perform pg_temp.e293_ok(public.crm_money_stands293(v) #>> '{no_rate_yet,0,currency}' = 'PKR', 'a currency without a rate is shown apart, never guessed');
    perform pg_temp.e293_is(public.crm_fx_set293(v, '{"currency":"PKR","per_usd":"280"}'), 'managers_only', 'a seller writing a rate (refused)');
    perform pg_temp.e293_is(public.crm_fx_set293(u, '{"currency":"USD","per_usd":"2"}'), 'usd_is_always_one', 'a rate for the dollar itself (refused)');
    perform pg_temp.e293_is(public.crm_fx_set293(u, '{"currency":"PKR","per_usd":"-3"}'), 'amount_not_possible', 'a rate below zero (refused)');
    perform pg_temp.e293_ok((public.crm_fx_set293(u, '{"currency":"PKR","per_usd":"280"}') ->> 'ok')::boolean and (public.crm_fx_set293(u, '{"currency":"PKR","per_usd":"280"}') ->> 'same')::boolean, 'a rate is written once and the same rate again writes nothing');
    perform pg_temp.e293_ok(public.crm_convert293(o, 'PKR', 90000, 'USD') = 321 and (public.crm_money_stands293(v) ->> 'no_rate_yet') = '[]', '900 PKR at 280 a dollar is 3.21 USD, now counted');
    perform pg_temp.e293_no(format('update public.crm_fx293 set per_usd = 1 where org_id = %L', o), 'changing a written rate (refused)');
    perform pg_temp.e293_ok(public.crm_rates293(v) -> 'per_usd' = '{"PKR":280,"USD":1}' and public.crm_rates293(v) ->> 'report_currency' = 'USD', 'the engine reads the rates of its own company only: ' || public.crm_rates293(v)::text);
    -- the shared board: a colleague moves the card of another person and the line names him; the amount stays with the owner and the managers
    begin
      update public.crm_deals set owner = me where id = d;
      perform pg_temp.e293_is(public.crm_deal_change293(v, jsonb_build_object('id', d, 'field', 'value', 'was', '900', 'now', '1', 'client_id', 'share293-1')), 'deal_of_another_person', 'a colleague changing the amount (refused)');
      perform pg_temp.e293_ok((public.crm_deal_change293(v, jsonb_build_object('id', d, 'was', 'site_visit', 'now', 'first_call', 'client_id', 'share293-2')) ->> 'ok')::boolean
                              and (select actor = se from public.crm_sales_log291 where org_id = o and kind = 'deal.move' order by seq desc limit 1), 'a colleague moves a card of the shared board and the line names him'); raise exception 'back' using errcode = 'P0R95';
    exception when sqlstate 'P0R95' then null; end;
    perform pg_temp.e293_ok(public.crm_currency_find293('pakistan', 'AE') ->> 'suggested' = 'AED' and public.crm_currency_find293('pakistan', 'AE') -> 'currencies' @> '[{"code":"PKR"}]'
                            and public.crm_currency_find293('', null) #>> '{currencies,0,code}' = 'USD', 'search by country or code; the visitor country only suggests; USD first');
    begin
      perform set_config('anexo.e291_install', 'on', true); execute 'alter table public.crm_sales_log291 disable trigger all'; update public.crm_sales_log291 set actor = 'thief@x.test' where org_id = o and seq = (r ->> 'line')::bigint;
      perform pg_temp.e293_ok(public.crm_line_proof293(v, (r ->> 'line')::bigint) ->> 'state' = 'broken', 'one changed word in a line is caught'); raise exception 'back' using errcode = 'P0R94';
    exception when sqlstate 'P0R94' then null; when insufficient_privilege then null; end;
    perform pg_temp.e293_ok(not public.crm_line_proof293(v, 1) ? 'text' and public.crm_line_proof293(u, 1) ? 'text' and public.crm_line_proof293(v, 1) ->> 'state' = 'verified', 'a seller checks a line of another person without reading it');
    -- moment 2: a deleted deal and a changed value come back, a newer value is never written over
    insert into public.crm_activities (deal_id, actor, kind, body) values (d, se, 'note', 'first talk');
    perform public.crm_deal_change293(v, jsonb_build_object('id', d, 'field', 'value', 'was', '900', 'now', '700', 'client_id', 'move293-6'));
    perform pg_temp.e293_ok((select detail #>> '{money,currency}' = 'PKR' and detail #>> '{money,minor}' = '70000' and detail #>> '{money,rate,per_usd}' = '280' and detail #>> '{money,report_currency}' = 'USD'
                              from public.crm_sales_log291 where org_id = o and kind = 'deal.change' order by seq desc limit 1), 'the record line carries the currency, the whole amount and the rate of that moment');
    r := public.crm_bin_list293(v); perform pg_temp.e293_ok((r ->> 'days')::int = 90 and r #>> '{items,0,field}' = 'value' and r #>> '{items,0,was}' = '900.00' or r #>> '{items,0,was}' = '900', 'the changed value stands in the bin: ' || r::text);
    b1 := (r #>> '{items,0,id}')::bigint; update public.crm_deals set value = 650 where id = d; perform pg_temp.e293_is(public.crm_restore293(v, b1), 'changed_again_since', 'writing over a newer value (refused)');
    b2 := (public.crm_bin_list293(v) #>> '{items,0,id}')::bigint; perform pg_temp.e293_ok((public.crm_restore293(v, b2) ->> 'ok')::boolean and (public.crm_restore293(v, b1) ->> 'ok')::boolean, 'both steps are taken back'); perform pg_temp.e293_ok((select value from public.crm_deals where id = d) = 900, 'step by step the first value comes back');
    r := public.crm_deal_delete293(v, d); perform pg_temp.e293_ok((r ->> 'kept_days')::int = 90 and not exists (select 1 from public.crm_deals where id = d), 'the deal is gone'); b1 := (r ->> 'bin')::bigint;
    perform pg_temp.e293_is(public.crm_restore293(u2, b1), 'not_in_this_package', 'another company taking it (refused)'); r := public.crm_restore293(v, b1);
    perform pg_temp.e293_ok((r ->> 'ok')::boolean and exists (select 1 from public.crm_deals where id = d and stage = 'site_visit' and value = 900 and pipeline_id = pp) and exists (select 1 from public.crm_activities where deal_id = d and body = 'first talk') and (public.crm_restore293(v, b1) ->> 'already')::boolean, 'the whole deal is back with its story, once: ' || r::text);
    update public.crm_deals set next_step = 'Call' where id = d; update public.crm_bin293 set at = now() - interval '91 days' where org_id = o and back_at is null; b1 := (select max(id) from public.crm_bin293 where org_id = o and back_at is null);
    perform pg_temp.e293_is(public.crm_restore293(u, b1), 'the_days_are_over', 'after its last day (refused)'); perform pg_temp.e293_ok((public.crm_sweep293(true) ->> 'bin')::int >= 1, 'the sweep finds it'); perform pg_temp.e293_ok(not exists (select 1 from public.crm_bin293 where id = b1), 'and it leaves the bin');
    insert into public.crm_deals (org_id, title, contact_email, value, owner) values (o2, 'Small 293', 'forget293@shop.test', 5, 'other293@example.test'); delete from public.crm_deals where org_id = o2; perform pg_temp.e293_ok(not exists (select 1 from public.crm_bin293 where org_id = o2), 'a package without the part keeps nothing');
    update public.crm_deals set contact_email = 'forget293@shop.test' where id = d; perform pg_temp.e293_ok((public.crm_bin_forget293(u, 'forget293@shop.test') ->> 'items')::int = 1, 'a forgotten person leaves the bin'); perform pg_temp.e293_is(public.crm_bin_forget293(v, 'x@shop.test'), 'managers_only', 'a seller emptying the bin (refused)');
    update public.crm_deals set contact_email = 'client293@shop.test' where id = d;
    -- moment 3: Focus Mode follows the person, a package without 3D never draws it
    perform pg_temp.e293_ok((public.crm_screen293(v) ->> 'draw_3d')::boolean, 'Business Max draws the 3D'); perform pg_temp.e293_ok(not (public.crm_focus293(v, true) ->> 'draw_3d')::boolean, 'Focus Mode says no 3D'); perform pg_temp.e293_ok(not (public.crm_screen293(v) ->> 'draw_3d')::boolean and (public.crm_screen293(u) ->> 'draw_3d')::boolean, 'Focus Mode rests the 3D for this person alone');
    perform pg_temp.e293_ok((public.crm_focus293(v, false) ->> 'draw_3d')::boolean and not (public.crm_focus293(u2, false, false) ->> 'draw_3d')::boolean, 'it comes back by his own press'); perform pg_temp.e293_ok(not exists (select 1 from public.crm_view293 where person = 'other293@example.test'), 'it comes back by his own press, and Business draws no 3D');
    update public.crm_deals set stage = 'signed_up' where id = d;
    -- targets
    perform pg_temp.e293_is(public.crm_target_save293(v, jsonb_build_object('person', se, 'month', to_char(now(), 'YYYY-MM'), 'amount', '1')), 'managers_only', 'a seller setting his own target (refused)');
    perform pg_temp.e293_is(public.crm_target_save293(u, jsonb_build_object('person', 'stranger@x.test', 'month', to_char(now(), 'YYYY-MM'), 'amount', '1')), 'person_not_in_company', 'a target for a stranger (refused)');
    perform pg_temp.e293_is(public.crm_target_save293(u2, jsonb_build_object('person', 'other293@example.test', 'month', to_char(now(), 'YYYY-MM'), 'amount', '1')), 'not_in_this_package', 'a smaller package (refused)');
    perform pg_temp.e293_ok((public.crm_target_save293(u, jsonb_build_object('person', se, 'month', to_char(now(), 'YYYY-MM'), 'amount', '1800', 'months', '3')) ->> 'months')::int = 3, 'three months are set at once');
    r := public.crm_forecast293(v, null);
    perform pg_temp.e293_ok(jsonb_array_length(r -> 'people') = 1 and (r #>> '{people,0,reached_percent}')::numeric = 50 and (r #>> '{people,0,still_needed}')::numeric = 900 and not r ? 'teams', 'a seller sees his own half of the target and no team numbers: ' || r::text);
    perform pg_temp.e293_ok(public.crm_forecast293(u, null) ? 'months', 'a manager also gets the older forecast');
    update public.crm_deals set stage = 'first_call' where id = d; perform pg_temp.e293_ok(not exists (select 1 from public.crm_deal_ends293 where deal_id = d), 'a deal that is opened again has no end');
    -- invoice and payment on the customer's own day
    r := public.crm_invoice_save293(u, jsonb_build_object('email', 'client293@shop.test', 'title', 'Work', 'lines', '[{"what":"Work","qty":"1","price":"1000"}]'::jsonb, 'due_on', current_date + 10)); i := (r #>> '{invoice,id}')::uuid;
    perform pg_temp.e293_ok(r #>> '{invoice,currency}' = 'PKR' and r #>> '{invoice,pay_words}' like '%PK00TEST%', 'the invoice carries the currency and the bank words of the company: ' || r::text); perform public.crm_invoice_send291(u, i);
    -- a zone where it is already tomorrow (or still today at the far end of the day): the payment of that day is accepted
    zone := 'Pacific/Kiritimati'; tomorrow := public.crm_today293(zone);
    perform pg_temp.e293_is(public.crm_invoice_paid293(u, jsonb_build_object('id', i, 'client_id', 'pay293-a', 'amount', '100', 'paid_on', tomorrow + 1, 'tz', zone)), 'day_is_still_to_come', 'a payment of a day that has not come (refused)');
    r := public.crm_invoice_paid293(u, jsonb_build_object('id', i, 'client_id', 'pay293-a', 'amount', '100', 'paid_on', tomorrow, 'tz', zone));
    perform pg_temp.e293_ok((r ->> 'ok')::boolean and (select paid_on from public.crm_payments291 where client_id = 'pay293-a' and org_id = o) = tomorrow, 'a payment of today in the customer''s own zone is written: ' || r::text);
    perform pg_temp.e293_ok((public.crm_invoice_paid293(u, jsonb_build_object('id', i, 'client_id', 'pay293-a', 'amount', '100', 'tz', zone)) ->> 'already')::boolean, 'the same payment twice counts once');
    perform pg_temp.e293_is(public.crm_invoice_paid293(u, jsonb_build_object('id', i, 'client_id', 'pay293-b', 'paid_on', '31/12/2026')), 'day_not_understood', 'a day that can not be read (refused)');
    -- time limits
    perform pg_temp.e293_ok((public.crm_sla_save293(u, 'deal', 48, 4) ->> 'ok')::boolean, 'a limit is set'); perform pg_temp.e293_is(public.crm_sla_save293(u, 'deal', null, null), 'number_needed_or_turn_off', 'an empty number (refused)');
    perform pg_temp.e293_ok(exists (select 1 from public.crm_sla_rules291 where org_id = o and kind = 'deal'), 'the limit still stands'); perform public.crm_sla_save293(u, 'deal', null, null, 'Turn off'); perform pg_temp.e293_ok(not exists (select 1 from public.crm_sla_rules291 where org_id = o and kind = 'deal'), 'the word Turn off switches it off');
    -- keys and holds in the audit record
    perform public.ent_api_keys292(u, jsonb_build_object('name', 'Shop', 'key256', encode(sha256('self293'::bytea), 'hex'), 'tail', 'ab29', 'days', '30')); perform public.ent_hold292(u, '{"reason":"court case","email":"client293@shop.test"}');
    perform pg_temp.e293_ok((select count(*) from public.org_audit_chain where org_id = o and action in ('crm.apikey.made', 'crm.hold.started')) = 2, 'a key and a hold stand in the audit record');
    -- policies
    perform pg_temp.e293_is(public.org_policy_save293(v, '{"name":"Data","words":"Never send a client list by mail."}'), 'managers_only', 'a seller writing a policy (refused)');
    r := public.org_policy_save293(u, '{"name":"Data","kind":"sharing","words":"Never send a client list by mail."}'); pid := (r ->> 'id')::uuid; perform pg_temp.e293_ok((r ->> 'version')::int = 1, 'a policy is written');
    perform pg_temp.e293_is(public.org_policy_save293(a, '{"name":"data","words":"Another one with the same name."}'), 'name_is_used', 'two policies of one name (refused)');
    perform pg_temp.e293_ok((public.org_policy_read293(v, pid, 1) ->> 'ok')::boolean and (public.org_policy_read293(v, pid, 1) ->> 'already')::boolean, 'a person reads it once');
    r := public.org_policy_save293(u, jsonb_build_object('id', pid, 'name', 'Data', 'kind', 'sharing', 'words', 'Never send a client list by mail or chat.')); perform pg_temp.e293_ok((r ->> 'version')::int = 2, 'new words are a new version');
    perform pg_temp.e293_is(public.org_policy_read293(v, pid, 1), 'the_words_have_changed', 'agreeing to old words (refused)'); r := public.org_policy_list293(u); perform pg_temp.e293_ok(r #>> '{policies,0,read_by}' = '0' and jsonb_array_length(r #> '{policies,0,still_to_read}') = 3, 'the manager sees who has not read the new words');
    perform pg_temp.e293_ok(jsonb_array_length(public.org_policy_list293(u2) -> 'policies') = 0, 'another company sees nothing of it'); perform pg_temp.e293_no(format('update public.org_policy_texts293 set words = %L where policy_id = %L', 'other words here', pid), 'rewriting the words of a policy (refused)');
    -- two people, one quote
    r := public.crm_quote_save293(u, '{"email":"client293@shop.test","title":"Offer","intro":"Hello\n\nThank you","lines":[{"what":"Desk","qty":"2","price":"100"}]}'); q := (r #>> '{quote,id}')::uuid; perform pg_temp.e293_ok(q is not null and r #>> '{quote,currency}' = 'PKR', 'a quote is saved: ' || r::text);
    perform pg_temp.e293_ok((public.crm_quote_write293(u, jsonb_build_object('id', q, 'part', 'title', 'was', 'Offer', 'now', 'Offer for you', 'client_id', 'edit293-1')) ->> 'seq')::int = 1, 'the first person writes the title');
    perform pg_temp.e293_ok((public.crm_quote_write293(a, jsonb_build_object('id', q, 'part', 'intro:1', 'was', 'Thank you', 'now', 'Thank you for the visit', 'client_id', 'edit293-2')) ->> 'seq')::int = 2, 'the second person writes a paragraph at the same moment and nothing is lost');
    r := public.crm_quote_write293(a, jsonb_build_object('id', q, 'part', 'title', 'was', 'Offer', 'now', 'My offer', 'client_id', 'edit293-3')); perform pg_temp.e293_is(r, 'someone_changed_it', 'writing over words he has not seen (refused)'); perform pg_temp.e293_ok(r ->> 'now' = 'Offer for you', 'he gets the new words');
    perform pg_temp.e293_ok((public.crm_quote_write293(a, jsonb_build_object('id', q, 'part', 'line:add', 'now', '["Chair","1","50"]', 'client_id', 'edit293-4')) ->> 'total')::numeric = 250 and (public.crm_quote_write293(a, jsonb_build_object('id', q, 'part', 'line:add', 'now', '["Chair","1","50"]', 'client_id', 'edit293-4')) ->> 'already')::boolean, 'a line sent twice stands once');
    perform pg_temp.e293_ok((public.crm_quote_write293(u, jsonb_build_object('id', q, 'part', 'line:0', 'was', '["Desk", "2", "100"]', 'now', '', 'client_id', 'edit293-5')) ->> 'total')::numeric = 50, 'a line is taken out');
    perform public.crm_quote_live293(a, jsonb_build_object('id', q, 'part', 'title')); r := public.crm_quote_live293(u, jsonb_build_object('id', q, 'since', '1')); perform pg_temp.e293_ok(jsonb_array_length(r -> 'edits') = 3 and r #>> '{here,0,who}' = ad and r #>> '{here,0,part}' = 'title' and r #>> '{quote,intro}' = E'Hello\n\nThank you for the visit', 'each sees the other''s words and place: ' || left(r::text, 300));
    perform pg_temp.e293_is(public.crm_quote_live293(u2, jsonb_build_object('id', q)), 'not_in_this_package', 'another company and its quote (refused)'); perform pg_temp.e293_no(format('delete from public.crm_quote_edits293 where quote_id = %L', q), 'removing a fresh line of the shared quote (refused)');
    -- the older whole-save door and this one share one version number
    perform pg_temp.e293_is(public.crm_quote_save291(u, jsonb_build_object('id', q, 'version', 1, 'email', 'client293@shop.test', 'title', 'x', 'currency', 'PKR', 'lines', '[{"what":"Desk","qty":"2","price":"100"}]'::jsonb)), 'someone_changed_it', 'an old whole copy (refused)');
    -- a person who only reads (the word is usable only when it was there before this run)
    perform pg_temp.e293_ok((public.crm_may_write293(v) ->> 'ok')::boolean and (public.crm_may_write293(gen_random_uuid()) ->> 'no_company')::boolean, 'a seller writes, a person alone writes');
    if current_setting('anexo.e293_viewer', true) = 'old' then
      execute format('update public.org_members set role = %L where org_id = %L and user_id = %L', 'viewer', o, v);
      perform pg_temp.e293_is(public.crm_may_write293(v), 'viewer_only_reads', 'a reader writing (refused)'); perform pg_temp.e293_is(public.crm_quote_write293(v, jsonb_build_object('id', q, 'part', 'title', 'was', 'Offer for you', 'now', 'x', 'client_id', 'edit293-9')), 'viewer_only_reads', 'a reader writing in a quote (refused)');
      perform pg_temp.e293_ok((public.crm_forecast293(v, null) ->> 'ok')::boolean and (public.crm_screen293(v) ->> 'may_write') = 'false', 'a reader still reads');
    end if;
    perform pg_temp.e293_no('truncate public.crm_money293', 'emptying a table (refused)'); perform set_config('anexo.e293_install', '', true); perform pg_temp.e293_no('update public.crm_parts293 set from_plan = ''business'' where part = ''proof''', 'giving a part to a smaller package without his word (refused)'); perform set_config('anexo.e293_install', 'on', true); perform pg_temp.e293_no('update public.crm_parts293 set from_plan = ''business'' where part = ''deal_room''', 'a third part for Business, even during an install (refused)'); perform set_config('anexo.e293_install', '', true);
    raise exception 'E293_ROLLBACK' using errcode = 'P0R93';
  exception when sqlstate 'P0R93' then raise warning 'E293 selftest passed (whole story with refusals, rolled back)'; end;
end $s$;

do $g$ begin
  perform set_config('anexo.e293_install', 'on', false);
  if not exists (select 1 from pg_event_trigger where evtname = 'crm_ddl293') then execute 'create event trigger crm_ddl293 on ddl_command_end execute function public.crm_ddl_guard293()'; end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'crm_drop293') then execute 'create event trigger crm_drop293 on sql_drop execute function public.crm_ddl_guard293()'; end if;
  execute 'alter event trigger crm_ddl293 enable always'; execute 'alter event trigger crm_drop293 enable always';
end $g$;
do $l$ begin
  if not exists (select 1 from public.org_system_ledger225 where kind = 'crmwords.install') then
    perform public.org_ledger_append225('crmwords.install', 'E293', jsonb_build_object('tables', cardinality(public.crm_tables293()), 'doors', cardinality(public.crm_doors293()), 'currencies', (select count(*) from public.crm_currencies293)));
  end if;
end $l$;
do $sw$ begin perform set_config('anexo.e293_install', '', false); perform set_config('client_min_messages', 'notice', false); execute 'reset statement_timeout'; execute 'reset lock_timeout'; end $sw$;
