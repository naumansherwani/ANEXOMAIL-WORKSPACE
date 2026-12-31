
-- E294 THE CRM SCREEN: SETTINGS OF THE COMPANY (WHO SEES MONEY, RATES, WORK DAYS, LIMITS, LOST REASONS), DAILY BANK RATES FOR TOTALS, WORK DAYS IN A STAGE, STALLED DEALS, TODAY,
--   TILES AND VIEWS, CLIENT HEALTH FROM FACTS, THE DEAL ROOM, ALL COMPANIES OF ONE OWNER (awam, phase AW-CRM-SCREEN, order row 3c.3d, list docs/claude/AW-CRM-SCREEN-FEATURE-CHECKLIST-31DEC.md)
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E294.sql
-- HIS WORD 31 Dec 2026 07:59: "SQL E294 CRM DEMO AUR PHASE KA SAB DALO 1200+ ... E 290 291, 292, 293 294 REFERENCE DO". HIS WORD 20:58: "YEH TOGGLE HO OWNER KE PASS WOH SCREEN PE PAISE DEKHNA CHATHA HAI YA
--   NAHI ... YEH CRM KE ANDAR EK SETTINGS PAGE BANYE GA"; the reason of a lost deal: "YEH LAZMI HAI"; the daily rate: "HAAN HAI MERI".
-- PLAIN FILE (docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md): pasted once, run once. A lock is asked for at most 2 seconds and asked again.
-- SCHEMA-FIRST: read before writing: crm_deals, crm_pipelines, crm_pipeline_stages, crm_deal_ends293, crm_deal_money293, crm_fx293, crm_money293, crm_targets293, crm_parts293, crm_sales_log291, crm_calls291,
--   crm_notes291, crm_quotes291, crm_invoices291, crm_tickets291, crm_reminders292, crm_field_rules292, org_groups292, mail_messages, calendar_events, calendar_attendees, work_tasks, work_promises, org_members.
-- E-SERIES-READ: E225 (install line), E236 (company context), E269 (rights after the last function), E275 (retry when the catalog is busy), E290 (packages and card lines as data), E291 (sales record, calls, quotes,
--   invoices, cases, its log door), E292 (hidden fields by role, reminders, companies under one owner), E293 (own currency in whole units, own rates, parts of the CRM screen by package, the move with its line).
-- ADVANCE-RESEARCH: [AW-CRM-SCREEN] applied from Rule 52 reading: European Central Bank reference rates (about 30 currencies, each working day about 16:00 CET, "for information purposes only", use for payments
--   strongly discouraged: so a bank rate is used for totals and reports and never for an invoice); HubSpot (a time in a stage that skips weekends, a view of stalled deals); Pylon and ZoomInfo (health from a few facts
--   with fixed limits, four bands, one action, never one number alone); Pipedrive (days of each stage); Lazarev (every number carries its time and opens its list).
-- WHAT WAS WRONG OR MISSING BEFORE THIS FILE:
--   1) a currency without a rate of the company could never be added to a total, also when the whole world knows its rate.
--   2) nobody could say how long a deal has been standing in its stage: only the last change of the deal was known.
--   3) the owner could hide an amount by role (E292), but had no single switch for the screen, and a hidden amount was still sent by some lists.
--   4) the reason of a lost deal was free words only, so no company could count why it loses.
-- MAIL CONTENT: no door here reads a mail; only its time, its direction and its address are used.
-- Idempotent: safe to run twice.

do $sw$ begin
  perform set_config('anexo.e294_install', 'on', false);
  perform set_config('client_min_messages', 'warning', false);
  perform set_config('lock_timeout', '2s', false);
  perform set_config('statement_timeout', '15min', false);
end $sw$;

-- rights and structure go through this helper: a busy catalog or a busy table is asked again after a short pause, never waited for in front of the readers
create or replace function pg_temp.e294_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 30 then
        raise exception 'E294 step refused: % -- because: % (sqlstate %)', left(p, 160), sqlerrm, sqlstate using errcode = sqlstate;
      end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$;

do $pre$ declare t text; begin
  if to_regclass('public.package_features290') is null then raise exception 'E294 comes last: E290 is not installed yet; nothing was changed'; end if;
  if to_regclass('public.crm_sales_log291') is null then raise exception 'E294 comes after E291: E291 is not installed yet; nothing was changed'; end if;
  if to_regclass('public.org_groups292') is null then raise exception 'E294 comes after E292: E292 is not installed yet; nothing was changed'; end if;
  if to_regprocedure('public.crm_deal_change293(uuid,jsonb)') is null then raise exception 'E294 comes after E293: E293 is not installed yet; nothing was changed'; end if;
  foreach t in array array['public.crm_deals', 'public.crm_pipeline_stages', 'public.crm_deal_money293', 'public.crm_fx293', 'public.crm_parts293', 'public.crm_targets293', 'public.crm_deal_ends293',
      'public.crm_calls291', 'public.crm_notes291', 'public.crm_quotes291', 'public.crm_invoices291', 'public.crm_tickets291', 'public.crm_reminders292', 'public.mail_messages', 'public.calendar_events',
      'public.calendar_attendees', 'public.work_tasks', 'public.work_promises', 'public.org_members', 'public.organisations'] loop
    if to_regclass(t) is null then raise exception 'E294: the table % is not in this database; nothing was changed', t; end if;
  end loop;
end $pre$;

-- 1) TABLES ----------------------------------------------------------------------------------------------------------------------------------------------------------
-- what a company decides once about its CRM screen
create table if not exists public.crm_settings294 (
  org_id uuid primary key,
  money_seen text not null default 'everyone' check (money_seen in ('everyone', 'managers', 'nobody')),
  daily_rates boolean not null default true,
  zone text not null default 'UTC' check (length(zone) between 3 and 64),
  work_days int[] not null default '{1,2,3,4,5}' check (cardinality(work_days) between 1 and 7 and work_days <@ array[1, 2, 3, 4, 5, 6, 7]),
  stage_days int not null default 10 check (stage_days between 1 and 365),
  quiet_days int not null default 7 check (quiet_days between 1 and 180),
  wait_hours int not null default 48 check (wait_hours between 1 and 720),
  big_deal numeric not null default 50000 check (big_deal >= 0 and big_deal < 1000000000000),
  by_who text not null,
  at timestamptz not null default now()
);
alter table public.crm_settings294 enable row level security;
-- days on which the company does not work
create table if not exists public.crm_holidays294 (
  org_id uuid not null,
  day date not null,
  name text not null check (length(btrim(name)) between 1 and 80),
  by_who text not null,
  primary key (org_id, day)
);
alter table public.crm_holidays294 enable row level security;
-- how many work days a deal may stand in one stage; without a row the limit of the company counts
create table if not exists public.crm_stage_limits294 (
  org_id uuid not null,
  pipeline_id uuid not null default '00000000-0000-0000-0000-000000000000',
  stage text not null check (stage ~ '^[a-z][a-z0-9_]{0,29}$'),
  days int not null check (days between 1 and 365),
  by_who text not null,
  primary key (org_id, pipeline_id, stage)
);
alter table public.crm_stage_limits294 enable row level security;
-- why deals are lost: the company's own list; the six common reasons stand in crm_reasons294 and can be switched off
create table if not exists public.crm_lost_reasons294 (
  org_id uuid not null,
  key text not null check (key ~ '^[a-z][a-z0-9_]{1,29}$'),
  words text not null check (length(btrim(words)) between 2 and 60),
  is_on boolean not null default true,
  pos int not null default 50 check (pos between 1 and 99),
  by_who text not null,
  at timestamptz not null default now(),
  primary key (org_id, key)
);
alter table public.crm_lost_reasons294 enable row level security;
-- the reason of each lost deal, joined to its line in the sales record
create table if not exists public.crm_lost294 (
  deal_id uuid primary key references public.crm_deals (id) on delete cascade,
  org_id uuid not null,
  reason text not null check (reason ~ '^[a-z][a-z0-9_]{1,29}$'),
  words text not null default '' check (length(words) <= 240),
  by_who text not null,
  line bigint not null,
  at timestamptz not null default now()
);
alter table public.crm_lost294 enable row level security;
-- each stay of a deal in a stage; the open one has no end
create table if not exists public.crm_stays294 (
  id bigint generated always as identity primary key,
  org_id uuid not null,
  deal_id uuid not null references public.crm_deals (id) on delete cascade,
  stage text not null,
  from_at timestamptz not null,
  to_at timestamptz,
  measured boolean not null default true,
  check (to_at is null or to_at >= from_at)
);
alter table public.crm_stays294 enable row level security;
create unique index if not exists crm_stays294_open on public.crm_stays294 (deal_id) where to_at is null;
create index if not exists crm_stays294_deal on public.crm_stays294 (deal_id, from_at);
create index if not exists crm_stays294_org on public.crm_stays294 (org_id, stage) where to_at is not null;
-- the people of a deal and what each one decides
create table if not exists public.crm_deal_people294 (
  deal_id uuid not null references public.crm_deals (id) on delete cascade,
  org_id uuid not null,
  email text not null check (email = lower(email) and length(email) between 3 and 254),
  name text not null default '' check (length(name) <= 120),
  part text not null check (part in ('decides', 'advises', 'uses', 'pays', 'against')),
  by_who text not null,
  at timestamptz not null default now(),
  primary key (deal_id, email)
);
alter table public.crm_deal_people294 enable row level security;
-- a promise in a deal: ours or theirs, with a day
create table if not exists public.crm_deal_promises294 (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null,
  deal_id uuid not null references public.crm_deals (id) on delete cascade,
  client_id text not null check (client_id ~ '^[A-Za-z0-9_-]{8,64}$'),
  side text not null check (side in ('ours', 'theirs')),
  words text not null check (length(btrim(words)) between 2 and 300),
  due_on date,
  done_at timestamptz,
  by_who text not null,
  at timestamptz not null default now(),
  unique (org_id, client_id)
);
alter table public.crm_deal_promises294 enable row level security;
create index if not exists crm_deal_promises294_open on public.crm_deal_promises294 (org_id, due_on) where done_at is null;
create index if not exists crm_deal_promises294_deal on public.crm_deal_promises294 (deal_id);
-- the health of a client as it was on each day, so a trend is a fact and not a feeling
create table if not exists public.crm_health_days294 (
  org_id uuid not null,
  email text not null,
  day date not null,
  score int not null check (score between 0 and 100),
  band text not null check (band in ('healthy', 'stable', 'at_risk', 'critical')),
  primary key (org_id, email, day)
);
alter table public.crm_health_days294 enable row level security;
-- the reference rates of one bank day, for every company the same; written once, chained with SHA-256 AND SHA-512
create table if not exists public.crm_rate_days294 (
  day date primary key,
  read_at timestamptz not null default clock_timestamp(),
  source text not null check (source = 'European Central Bank'),
  per_usd jsonb not null check (jsonb_typeof(per_usd) = 'object'),
  how_many int not null check (how_many between 20 and 80),
  prev256 text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256 text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512 text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512 text not null check (h512 ~ '^[0-9a-f]{128}$')
);
alter table public.crm_rate_days294 enable row level security;
-- when the engine asked last and how it went: one row, so a broken source is seen and never asked in a loop
create table if not exists public.crm_rate_state294 (
  one boolean primary key default true check (one),
  asked_at timestamptz,
  good_at timestamptz,
  failed int not null default 0 check (failed >= 0),
  why text not null default '' check (length(why) <= 300)
);
alter table public.crm_rate_state294 enable row level security;
insert into public.crm_rate_state294 (one) values (true) on conflict do nothing;

create or replace function public.crm_tables294() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['crm_settings294', 'crm_holidays294', 'crm_stage_limits294', 'crm_lost_reasons294', 'crm_lost294', 'crm_stays294', 'crm_deal_people294', 'crm_deal_promises294', 'crm_health_days294',
               'crm_rate_days294', 'crm_rate_state294']
$$;

-- 2) WALLS ------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_empty_wall294() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  raise exception 'E294: % can not be emptied', tg_table_name using errcode = 'P0E94';
end $$;
-- a rate day is written once; what a total said yesterday can always be worked out again
create or replace function public.crm_once_wall294() returns trigger language plpgsql set search_path = pg_catalog, public as $$
declare p record; t text;
begin
  if tg_op <> 'INSERT' then raise exception 'E294: a day of % is written once and never changed (% refused)', tg_table_name, tg_op using errcode = 'P0E94'; end if;
  select day, h256, h512 into p from public.crm_rate_days294 order by day desc limit 1;
  if p.day >= new.day then raise exception 'E294: a rate day comes after the last one, never before it (refused)' using errcode = 'P0E94'; end if;
  t := public.crm_rate_text294(new.day, new.per_usd);
  if new.prev256 <> coalesce(p.h256, repeat('0', 64)) or new.prev512 <> coalesce(p.h512, repeat('0', 128))
     or new.h256 <> encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex') or new.h512 <> encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E294: this rate day does not continue the chain (refused)' using errcode = 'P0E94';
  end if;
  return new;
end $$;
-- the one text both hashes are worked out from: the day and every currency in the order of its letters
create or replace function public.crm_rate_text294(p_day date, p_rates jsonb) returns text language sql immutable set search_path = pg_catalog as $$
  select p_day::text || '|' || (select string_agg(k || '=' || (p_rates ->> k), ';' order by k collate "C") from jsonb_object_keys(p_rates) k)
$$;

do $w$ declare t text; w text; begin
  foreach t in array public.crm_tables294() loop
    if not exists (select 1 from pg_policy p where p.polrelid = to_regclass('public.' || t) and p.polname = 'deny294') then
      perform pg_temp.e294_ddl(format('create policy deny294 on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t));
    end if;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'empty294') then
      perform pg_temp.e294_ddl(format('create trigger empty294 before truncate on public.%I for each statement execute function public.crm_empty_wall294()', t));
    end if;
    if t = 'crm_rate_days294' and not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'once294') then
      perform pg_temp.e294_ddl(format('create trigger once294 before insert or update or delete on public.%I for each row execute function public.crm_once_wall294()', t));
    end if;
    select concat_ws(', ',
        case when not (c.relrowsecurity and c.relforcerowsecurity) then 'enable row level security, force row level security' end,
        (select string_agg(format('enable always trigger %I', g.tgname), ', ') from pg_trigger g where g.tgrelid = c.oid and g.tgname in ('empty294', 'once294') and g.tgenabled <> 'A'))
      into w from pg_class c where c.oid = to_regclass('public.' || t);
    if w <> '' then perform pg_temp.e294_ddl(format('alter table public.%I ', t) || w); end if;
  end loop;
end $w$;

-- 3) WHAT A COMPANY DECIDED, AND WHO SEES MONEY -----------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_set294(p_org uuid) returns public.crm_settings294 language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare s public.crm_settings294;
begin
  select * into s from public.crm_settings294 where org_id = p_org;
  if not found then
    s.org_id := p_org; s.money_seen := 'everyone'; s.daily_rates := true; s.zone := 'UTC'; s.work_days := '{1,2,3,4,5}';
    s.stage_days := 10; s.quiet_days := 7; s.wait_hours := 48; s.big_deal := 50000; s.by_who := '';
  end if;
  return s;
end $$;
-- his 20:58 word: the owner decides whether money stands on the screen. A field that E292 hides from a role stays hidden in every case.
create or replace function public.crm_sees_money294(p_org uuid, p_role text) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$
  select case (public.crm_set294(p_org)).money_seen when 'everyone' then true when 'managers' then coalesce(p_role, '') in ('owner', 'admin') else false end
         and not 'value' = any (public.ent_hidden292(p_org, p_role, 'deal'))
$$;
-- for the engine: one short question before any older list of deals is sent to a browser
create or replace function public.crm_money_seen294(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  org := (c ->> 'org_id')::uuid;
  return jsonb_build_object('ok', true, 'seen', public.crm_sees_money294(org, c ->> 'role'), 'who', (public.crm_set294(org)).money_seen);
end $$;

-- 4) WORK DAYS --------------------------------------------------------------------------------------------------------------------------------------------------------
-- work days after p_from up to and with p_to: whole weeks are multiplied, only the rest is counted, so a deal of ten years costs nothing
create or replace function public.crm_workdays_core294(p_from date, p_to date, p_days int[]) returns int language sql immutable set search_path = pg_catalog as $$
  select case when p_from is null or p_to is null or p_to <= p_from then 0
    else ((p_to - p_from) / 7) * (select count(distinct x)::int from unnest(p_days) x)
         + (select count(*)::int from generate_series(1, (p_to - p_from) % 7) g where extract(isodow from p_to - g + 1)::int = any (p_days)) end
$$;
create or replace function public.crm_workdays294(p_org uuid, p_from timestamptz, p_to timestamptz) returns int language sql stable security definer set search_path = pg_catalog, public as $$
  select greatest(0, public.crm_workdays_core294(z.a, z.b, z.d) - (select count(*)::int from public.crm_holidays294 h where h.org_id = p_org and h.day > z.a and h.day <= z.b and extract(isodow from h.day)::int = any (z.d)))
    from (select (p_from at time zone s.zone)::date a, (p_to at time zone s.zone)::date b, s.work_days d from public.crm_set294(p_org) s) z
$$;
create or replace function public.crm_zone_ok294(p_zone text) returns boolean language sql stable set search_path = pg_catalog as $$
  select coalesce(p_zone, '') ~ '^[A-Za-z]' and exists (select 1 from pg_timezone_names n where n.name = p_zone)
$$;

-- 5) THE DAILY BANK RATE ----------------------------------------------------------------------------------------------------------------------------------------------
-- should the engine ask the bank now? About 16:00 in Frankfurt on a working day; after a failure it waits longer each time, at most six hours; on a holiday of the bank it asks every two hours
create or replace function public.crm_rates_due294(p_now timestamptz default clock_timestamp()) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', true, 'last_day', l.day, 'ask', (l.day is null or l.day < z.should) and (s.asked_at is null or s.asked_at < p_now - make_interval(mins => case when s.why = 'no newer day yet' then 120 else least(360, 15 * (2 ^ least(s.failed, 5))::int) end)),
           'wanted_day', z.should, 'failed', s.failed, 'why', s.why)
    from (select f.t, case when f.t::time >= '16:10' and extract(isodow from f.t) <= 5 then f.t::date
                           else (select max(d)::date from generate_series(f.t::date - 4, f.t::date - 1, interval '1 day') d where extract(isodow from d) <= 5) end should
            from (select p_now at time zone 'Europe/Berlin' t) f) z
    left join (select max(day) as day from public.crm_rate_days294) l on true
    left join public.crm_rate_state294 s on s.one
$$;
-- the engine brings one bank day: {"day":"2026-12-31","per_eur":{"USD":"1.1034", ...}} or {"failed":"plain reason"}
create or replace function public.crm_rates_store294(p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare d date := public.crm_date291(p ->> 'day'); e jsonb := p -> 'per_eur'; usd numeric; k text; v numeric; r jsonb := '{}'; old public.crm_rate_days294; was numeric; left_ text[] := '{}'; t text; h1 text; h2 text; n int := 0;
begin
  perform pg_advisory_xact_lock(hashtextextended('crm_rate_days294', 0));
  if p ? 'failed' then
    update public.crm_rate_state294 set asked_at = clock_timestamp(), failed = least(failed + 1, 1000), why = left(regexp_replace(coalesce(p ->> 'failed', ''), '[^A-Za-z0-9 .,:/_-]', '', 'g'), 200) where one;
    return '{"ok":true,"stored":false}';
  end if;
  if d is null or d > current_date + 1 or d < current_date - 14 then return public.crm_no291('day_not_understood'); end if;
  if jsonb_typeof(e) is distinct from 'object' or coalesce(e ->> 'USD', '') !~ '^\d{1,6}(\.\d{1,8})?$' then return public.crm_no291('rates_not_understood'); end if;
  usd := (e ->> 'USD')::numeric;
  if usd < 0.2 or usd > 5 then return public.crm_no291('rates_not_possible'); end if;
  if exists (select 1 from public.crm_rate_days294 where day = d) then
    update public.crm_rate_state294 set asked_at = clock_timestamp(), good_at = clock_timestamp(), failed = 0, why = 'no newer day yet' where one;
    return jsonb_build_object('ok', true, 'stored', false, 'same_day', true, 'day', d);
  end if;
  select * into old from public.crm_rate_days294 order by day desc limit 1;
  if found and old.day > d then return public.crm_no291('an_older_day_is_not_added'); end if;
  for k in select jsonb_object_keys(e) union select 'EUR' loop
    if k = 'USD' or not exists (select 1 from public.crm_currencies293 c where c.code = k) then continue; end if;
    if k <> 'EUR' and coalesce(e ->> k, '') !~ '^\d{1,9}(\.\d{1,8})?$' then left_ := left_ || k; continue; end if;
    v := round(case when k = 'EUR' then 1 else (e ->> k)::numeric end / usd, 12);
    was := (old.per_usd ->> k)::numeric;
    -- a jump of more than a quarter between two bank days is a broken file, not a market: that currency keeps no rate for the day and is named
    if v <= 0 or (was is not null and old.day > d - 10 and (v > was * 1.25 or v < was * 0.8)) then left_ := left_ || k; continue; end if;
    r := r || jsonb_build_object(k, trim_scale(v)::text); n := n + 1;
  end loop;
  if n < 20 then return public.crm_no291('too_few_rates') || jsonb_build_object('left_out', to_jsonb(left_)); end if;
  t := public.crm_rate_text294(d, r);
  h1 := coalesce(old.h256, repeat('0', 64)); h2 := coalesce(old.h512, repeat('0', 128));
  insert into public.crm_rate_days294 (day, source, per_usd, how_many, prev256, h256, prev512, h512)
    values (d, 'European Central Bank', r, n, h1, encode(sha256(convert_to(h1 || E'\n' || t, 'UTF8')), 'hex'), h2, encode(sha512(convert_to(h2 || E'\n' || t, 'UTF8')), 'hex'));
  update public.crm_rate_state294 set asked_at = clock_timestamp(), good_at = clock_timestamp(), failed = 0, why = case when cardinality(left_) > 0 then 'left out: ' || array_to_string(left_, ', ') else '' end where one;
  return jsonb_build_object('ok', true, 'stored', true, 'day', d, 'how_many', n, 'left_out', to_jsonb(left_));
end $$;
-- is every rate day still the one that was written?
create or replace function public.crm_rates_verify294() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', count(*) filter (where bad) = 0, 'days', count(*), 'broken_at', min(day) filter (where bad))
    from (select day, h256 <> encode(sha256(convert_to(prev256 || E'\n' || public.crm_rate_text294(day, per_usd), 'UTF8')), 'hex')
                   or h512 <> encode(sha512(convert_to(prev512 || E'\n' || public.crm_rate_text294(day, per_usd), 'UTF8')), 'hex')
                   or prev256 <> coalesce(lag(h256) over (order by day), repeat('0', 64)) or prev512 <> coalesce(lag(h512) over (order by day), repeat('0', 128)) bad
            from public.crm_rate_days294) x
$$;
-- THE RULE (his 20:58 yes): a rate the company wrote itself always wins; else the bank rate of the day, when the company did not switch it off; else nothing, and the amount stands apart
create or replace function public.crm_fx_at294(p_org uuid, p_currency text, p_at timestamptz default clock_timestamp()) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select coalesce(
    (select f || jsonb_build_object('from', case when p_currency = 'USD' then 'same' else 'company' end) from (select public.crm_fx_at293(p_org, p_currency, p_at) f) a where f is not null),
    (select jsonb_build_object('currency', p_currency, 'per_usd', b.per_usd ->> p_currency, 'rate_at', b.day, 'from', 'bank') from public.crm_rate_days294 b
      where (public.crm_set294(p_org)).daily_rates and b.read_at <= p_at and b.day >= (p_at at time zone 'UTC')::date - 10 and b.per_usd ? p_currency order by b.day desc limit 1))
$$;
create or replace function public.crm_convert294(p_org uuid, p_from text, p_minor bigint, p_to text, p_at timestamptz default clock_timestamp()) returns bigint language sql stable security definer set search_path = pg_catalog, public as $$
  select case when p_minor is null then null when p_from = p_to then p_minor else
    (select round((p_minor::numeric / (10::numeric ^ a.decimals)) / (fa ->> 'per_usd')::numeric * (fb ->> 'per_usd')::numeric * (10::numeric ^ b.decimals))::bigint
       from public.crm_currencies293 a, public.crm_currencies293 b, lateral (select public.crm_fx_at294(p_org, p_from, p_at) fa, public.crm_fx_at294(p_org, p_to, p_at) fb) r
      where a.code = p_from and b.code = p_to and fa is not null and fb is not null) end
$$;
-- one factor for each currency of a company, so a list of ten thousand deals asks for a rate once and not ten thousand times
create or replace function public.crm_factors294(p_org uuid, p_to text) returns table (currency text, factor numeric, came_from text) language sql stable security definer set search_path = pg_catalog, public as $$
  select z.c, case when z.c = p_to then 1 else (t.f ->> 'per_usd')::numeric / (z.f ->> 'per_usd')::numeric * (10::numeric ^ b.decimals) / (10::numeric ^ a.decimals) end, case when z.c = p_to then 'same' else z.f ->> 'from' end
    from (select q.c, public.crm_fx_at294(p_org, q.c) f from (select distinct m.currency c from public.crm_deal_money293 m where m.org_id = p_org union select distinct x.currency from public.crm_targets293 x where x.org_id = p_org
                                                              union select distinct i.currency from public.crm_invoices291 i where i.org_id = p_org) q) z
    join public.crm_currencies293 a on a.code = z.c join public.crm_currencies293 b on b.code = p_to cross join (select public.crm_fx_at294(p_org, p_to) f) t
   where z.c = p_to or (z.f is not null and t.f is not null)
$$;
-- the rates the totals of the engine need: the same shape as crm_rates293, with the place each rate came from
create or replace function public.crm_rates294(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  return (select jsonb_build_object('ok', true, 'report_currency', public.crm_report_currency293(org), 'per_usd', coalesce(jsonb_object_agg(z.cur, (z.f ->> 'per_usd')::numeric), '{}'), 'from', coalesce(jsonb_object_agg(z.cur, z.f ->> 'from'), '{}'))
    from (select q.cur, public.crm_fx_at294(org, q.cur) f from (select distinct m.currency cur from public.crm_deal_money293 m where m.org_id = org union select public.crm_report_currency293(org) union select 'USD') q) z where z.f is not null);
end $$;
-- the Settings page: every rate a company uses today, where it came from and of which day; what has none is named
create or replace function public.crm_rate_view294(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  return (select jsonb_build_object('ok', true, 'report_currency', public.crm_report_currency293(org), 'daily_rates', (public.crm_set294(org)).daily_rates, 'may_change', c ->> 'role' in ('owner', 'admin'),
      'rates', coalesce(jsonb_agg(jsonb_build_object('currency', z.cur, 'name', k.name, 'per_usd', z.f ->> 'per_usd', 'from', z.f ->> 'from', 'day', left(z.f ->> 'rate_at', 10)) order by z.cur) filter (where z.f is not null), '[]'),
      'no_rate_yet', coalesce(jsonb_agg(z.cur order by z.cur) filter (where z.f is null), '[]'),
      'last_bank_day', (select max(day) from public.crm_rate_days294), 'source', 'European Central Bank',
      'rule', jsonb_build_array('A rate your company wrote always wins.', 'Otherwise totals and reports use the reference rate the European Central Bank publishes each working day.',
                                'An invoice never uses it: an invoice stays in the currency you chose.', 'A currency without any rate is shown apart, never guessed.'))
    from (select q.cur, public.crm_fx_at294(org, q.cur) f from (select distinct m.currency cur from public.crm_deal_money293 m where m.org_id = org union select public.crm_currency293(org) union select public.crm_report_currency293(org)) q) z
    join public.crm_currencies293 k on k.code = z.cur);
end $$;

-- 6) WHY DEALS ARE LOST, AND THE SETTINGS OF THE CRM ------------------------------------------------------------------------------------------------------------------
-- six reasons every company knows; its own words stand over them; "other" always stands last and always asks for words
create or replace function public.crm_reasons294(p_org uuid) returns table (key text, words text, is_on boolean, pos int, own boolean) language sql stable security definer set search_path = pg_catalog, public as $$
  select coalesce(o.key, b.k), coalesce(o.words, b.w), coalesce(o.is_on, true) or coalesce(o.key, b.k) = 'other', case when coalesce(o.key, b.k) = 'other' then 100 else coalesce(o.pos, b.p) end, o.key is not null
    from (values ('price', 'The price was too high', 1), ('another_company', 'They chose another company', 2), ('no_money', 'No money for it now', 3), ('no_answer', 'They stopped answering', 4),
                 ('not_needed', 'They no longer need it', 5), ('something_missing', 'Something they need is missing', 6), ('other', 'Another reason', 100)) b(k, w, p)
    full join (select * from public.crm_lost_reasons294 where org_id = p_org) o on o.key = b.k
$$;
create or replace function public.crm_settings_view294(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; s public.crm_settings294; ro text;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; ro := c ->> 'role'; s := public.crm_set294(org);
  return jsonb_build_object('ok', true, 'money_seen', s.money_seen, 'you_see_money', public.crm_sees_money294(org, ro), 'may_change', ro in ('owner', 'admin'), 'may_change_money_seen', ro = 'owner',
    'daily_rates', s.daily_rates, 'zone', s.zone, 'work_days', to_jsonb(s.work_days), 'stage_days', s.stage_days, 'quiet_days', s.quiet_days, 'wait_hours', s.wait_hours, 'big_deal', s.big_deal,
    'currency', public.crm_currency293(org), 'report_currency', public.crm_report_currency293(org), 'saved_by', nullif(s.by_who, ''), 'saved_at', case when s.by_who <> '' then s.at end,
    'holidays', (select coalesce(jsonb_agg(jsonb_build_object('day', h.day, 'name', h.name) order by h.day), '[]') from public.crm_holidays294 h where h.org_id = org),
    'limits', (select coalesce(jsonb_agg(jsonb_build_object('pipeline', nullif(l.pipeline_id, '00000000-0000-0000-0000-000000000000'), 'stage', l.stage, 'days', l.days) order by l.pipeline_id, l.stage), '[]') from public.crm_stage_limits294 l where l.org_id = org),
    'reasons', (select jsonb_agg(jsonb_build_object('key', r.key, 'words', r.words, 'on', r.is_on, 'own', r.own) order by r.pos, r.key) from public.crm_reasons294(org) r),
    -- his 20:58 word: outside apps stand on this page later; they are named, never counted and never offered
    'soon', jsonb_build_array(jsonb_build_object('key', 'connected_apps', 'words', 'Anexo Connected Apps', 'state', 'Coming soon')));
end $$;
-- one door for the page. Only what is sent changes; everything is checked before the first word is written, so half a page is never saved.
create or replace function public.crm_settings_save294(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user); org uuid; me text; s public.crm_settings294; b public.crm_settings294; x jsonb; k text; n int; ch jsonb := '{}'; l bigint; i int := 0; nu uuid := '00000000-0000-0000-0000-000000000000';
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; me := c ->> 'email';
  if c ->> 'role' not in ('owner', 'admin') then return public.crm_no291('managers_only'); end if;
  if jsonb_typeof(p) is distinct from 'object' then return public.crm_no291('nothing_to_save'); end if;
  for k in select jsonb_object_keys(p) loop
    if k not in ('money_seen', 'daily_rates', 'zone', 'work_days', 'stage_days', 'quiet_days', 'wait_hours', 'big_deal', 'holidays', 'limits', 'reasons') then return public.crm_no291('part_not_known') || jsonb_build_object('part', left(k, 40)); end if;
  end loop;
  if p ? 'money_seen' and c ->> 'role' <> 'owner' then return public.crm_no291('owner_only'); end if;
  perform pg_advisory_xact_lock(hashtextextended('crm_settings294:' || org::text, 0));
  s := public.crm_set294(org); b := s;
  if p ? 'money_seen' then if coalesce(p ->> 'money_seen', '') not in ('everyone', 'managers', 'nobody') then return public.crm_no291('choice_not_known'); end if; s.money_seen := p ->> 'money_seen'; end if;
  if p ? 'daily_rates' then if jsonb_typeof(p -> 'daily_rates') <> 'boolean' then return public.crm_no291('choice_not_known'); end if; s.daily_rates := (p ->> 'daily_rates')::boolean; end if;
  if p ? 'zone' then if not public.crm_zone_ok294(p ->> 'zone') then return public.crm_no291('time_zone_not_known'); end if; s.zone := p ->> 'zone'; end if;
  if p ? 'work_days' then
    if jsonb_typeof(p -> 'work_days') <> 'array' or exists (select 1 from jsonb_array_elements_text(p -> 'work_days') d where d !~ '^[1-7]$') then return public.crm_no291('days_not_understood'); end if;
    select array_agg(distinct d::int order by d::int) into s.work_days from jsonb_array_elements_text(p -> 'work_days') d;
    if s.work_days is null then return public.crm_no291('one_work_day_is_needed'); end if;
  end if;
  foreach k in array array['stage_days', 'quiet_days', 'wait_hours'] loop
    if p ? k then
      if coalesce(p ->> k, '') !~ '^\d{1,3}$' then return public.crm_no291('number_not_possible') || jsonb_build_object('part', k); end if; n := (p ->> k)::int;
      if n < 1 or n > (case k when 'stage_days' then 365 when 'quiet_days' then 180 else 720 end) then return public.crm_no291('number_not_possible') || jsonb_build_object('part', k); end if;
      if k = 'stage_days' then s.stage_days := n; elsif k = 'quiet_days' then s.quiet_days := n; else s.wait_hours := n; end if;
    end if;
  end loop;
  if p ? 'big_deal' then if coalesce(p ->> 'big_deal', '') !~ '^\d{1,12}(\.\d{1,3})?$' then return public.crm_no291('amount_not_possible'); end if; s.big_deal := (p ->> 'big_deal')::numeric; end if;
  if p ? 'holidays' and (jsonb_typeof(p -> 'holidays') <> 'array' or jsonb_array_length(p -> 'holidays') > 120 or exists (select 1 from jsonb_array_elements(p -> 'holidays') h where public.crm_date291(h ->> 'day') is null or length(btrim(coalesce(h ->> 'name', ''))) not between 1 and 80 or h ->> 'name' ~ '[[:cntrl:]]')
       or (select count(*) <> count(distinct h ->> 'day') from jsonb_array_elements(p -> 'holidays') h)) then return public.crm_no291('days_not_understood') || '{"part":"holidays"}'; end if;
  if p ? 'limits' and (jsonb_typeof(p -> 'limits') <> 'array' or jsonb_array_length(p -> 'limits') > 200 or exists (select 1 from jsonb_array_elements(p -> 'limits') h where coalesce(h ->> 'stage', '') !~ '^[a-z][a-z0-9_]{0,29}$' or coalesce(h ->> 'days', '') !~ '^\d{1,3}$' or (h ->> 'days')::int not between 1 and 365
         or (nullif(h ->> 'pipeline', '') is not null and not exists (select 1 from public.crm_pipelines q where q.id = public.crm_uuid291(h ->> 'pipeline') and q.scope = org::text)))
       or (select count(*) <> count(distinct (coalesce(nullif(lower(h ->> 'pipeline'), ''), ''), h ->> 'stage')) from jsonb_array_elements(p -> 'limits') h)) then return public.crm_no291('limit_not_understood'); end if;
  if p ? 'reasons' and (jsonb_typeof(p -> 'reasons') <> 'array' or jsonb_array_length(p -> 'reasons') > 30 or exists (select 1 from jsonb_array_elements(p -> 'reasons') h where coalesce(h ->> 'key', '') !~ '^[a-z][a-z0-9_]{1,29}$' or length(btrim(coalesce(h ->> 'words', ''))) not between 2 and 60 or h ->> 'words' ~ '[[:cntrl:]]' or h ->> 'key' = 'without' or jsonb_typeof(coalesce(h -> 'on', 'true')) <> 'boolean')
       or (select count(*) <> count(distinct h ->> 'key') or count(*) <> count(distinct lower(btrim(h ->> 'words'))) from jsonb_array_elements(p -> 'reasons') h)) then return public.crm_no291('reason_not_understood'); end if;
  -- from here on everything is known to fit
  foreach k in array array['money_seen', 'daily_rates', 'zone', 'work_days', 'stage_days', 'quiet_days', 'wait_hours', 'big_deal'] loop
    if to_jsonb(s) -> k is distinct from to_jsonb(b) -> k then ch := ch || jsonb_build_object(k, jsonb_build_object('was', to_jsonb(b) -> k, 'now', to_jsonb(s) -> k)); end if;
  end loop;
  if ch <> '{}' then
    insert into public.crm_settings294 (org_id, money_seen, daily_rates, zone, work_days, stage_days, quiet_days, wait_hours, big_deal, by_who, at) values (org, s.money_seen, s.daily_rates, s.zone, s.work_days, s.stage_days, s.quiet_days, s.wait_hours, s.big_deal, me, clock_timestamp())
      on conflict (org_id) do update set money_seen = excluded.money_seen, daily_rates = excluded.daily_rates, zone = excluded.zone, work_days = excluded.work_days, stage_days = excluded.stage_days, quiet_days = excluded.quiet_days, wait_hours = excluded.wait_hours, big_deal = excluded.big_deal, by_who = excluded.by_who, at = excluded.at;
  end if;
  if p ? 'holidays' and (select coalesce(jsonb_agg(jsonb_build_array(h ->> 'day', btrim(h ->> 'name')) order by h ->> 'day'), '[]') from jsonb_array_elements(p -> 'holidays') h) is distinct from (select coalesce(jsonb_agg(jsonb_build_array(day::text, name) order by day), '[]') from public.crm_holidays294 where org_id = org) then
    delete from public.crm_holidays294 where org_id = org;
    insert into public.crm_holidays294 (org_id, day, name, by_who) select org, (h ->> 'day')::date, btrim(h ->> 'name'), me from jsonb_array_elements(p -> 'holidays') h;
    ch := ch || jsonb_build_object('holidays', jsonb_array_length(p -> 'holidays'));
  end if;
  if p ? 'limits' and (select coalesce(jsonb_agg(jsonb_build_array(coalesce(public.crm_uuid291(h ->> 'pipeline'), nu), h ->> 'stage', (h ->> 'days')::int) order by coalesce(public.crm_uuid291(h ->> 'pipeline'), nu), h ->> 'stage' collate "C"), '[]') from jsonb_array_elements(p -> 'limits') h)
       is distinct from (select coalesce(jsonb_agg(jsonb_build_array(pipeline_id, stage, days) order by pipeline_id, stage collate "C"), '[]') from public.crm_stage_limits294 where org_id = org) then
    delete from public.crm_stage_limits294 where org_id = org;
    insert into public.crm_stage_limits294 (org_id, pipeline_id, stage, days, by_who) select org, coalesce(public.crm_uuid291(h ->> 'pipeline'), nu), h ->> 'stage', (h ->> 'days')::int, me from jsonb_array_elements(p -> 'limits') h;
    ch := ch || jsonb_build_object('limits', jsonb_array_length(p -> 'limits'));
  end if;
  if p ? 'reasons' and (select coalesce(jsonb_agg(jsonb_build_array(h.v ->> 'key', btrim(h.v ->> 'words'), coalesce((h.v ->> 'on')::boolean, true)) order by h.n), '[]') from jsonb_array_elements(p -> 'reasons') with ordinality h(v, n))
       is distinct from (select coalesce(jsonb_agg(jsonb_build_array(key, words, is_on) order by pos, key), '[]') from public.crm_lost_reasons294 r where r.org_id = org) then
    -- a reason that was used stays readable: it is switched off, never taken away
    update public.crm_lost_reasons294 r set is_on = false, by_who = me, at = clock_timestamp() where r.org_id = org and not exists (select 1 from jsonb_array_elements(p -> 'reasons') h where h ->> 'key' = r.key);
    for x in select * from jsonb_array_elements(p -> 'reasons') loop
      i := i + 1;
      insert into public.crm_lost_reasons294 (org_id, key, words, is_on, pos, by_who) values (org, x ->> 'key', btrim(x ->> 'words'), coalesce((x ->> 'on')::boolean, true), i, me)
        on conflict (org_id, key) do update set words = excluded.words, is_on = excluded.is_on, pos = excluded.pos, by_who = excluded.by_who, at = clock_timestamp();
    end loop;
    ch := ch || jsonb_build_object('reasons', i);
  end if;
  if ch = '{}' then return jsonb_build_object('ok', true, 'same', true); end if;
  l := public.crm_log291(org, 'settings.crm', me, 'crm', ch);
  if ch ? 'money_seen' then
    perform public.crm_tell291(org, g, 'settings', 'Who sees amounts in the CRM was changed to: ' || case s.money_seen when 'everyone' then 'everyone' when 'managers' then 'owner and admins only' else 'nobody' end, 'crm', 'money_seen294:' || l) from public.crm_managers291(org) g where g <> me;
  end if;
  return jsonb_build_object('ok', true, 'line', l, 'changed', (select jsonb_agg(z order by z) from jsonb_object_keys(ch) z));
end $$;

-- 7) HOW LONG A DEAL STANDS IN ITS STAGE --------------------------------------------------------------------------------------------------------------------------------
-- every road that moves a deal passes here, also the older doors; a wrong word can not stop a move, so nothing here refuses
create or replace function public.crm_stay294() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare t timestamptz := clock_timestamp();
begin
  if new.org_id is null then return null; end if;
  if tg_op = 'UPDATE' and old.stage is not distinct from new.stage and old.org_id is not distinct from new.org_id then return null; end if;
  update public.crm_stays294 set to_at = greatest(t, from_at) where deal_id = new.id and to_at is null;
  -- a deal that comes back from the bin, or is brought in from elsewhere, did not start today: its last change counts and is marked as not measured
  if tg_op = 'INSERT' and new.created_at < t - interval '10 minutes' then
    insert into public.crm_stays294 (org_id, deal_id, stage, from_at, measured) values (new.org_id, new.id, new.stage, least(t, coalesce(new.updated_at, new.created_at)), false) on conflict do nothing;
  else
    insert into public.crm_stays294 (org_id, deal_id, stage, from_at) values (new.org_id, new.id, new.stage, t) on conflict do nothing;
  end if;
  -- a deal that is opened again is no longer a lost one; the record of the sales keeps the old line
  if coalesce((select s.kind from public.crm_pipeline_stages s where s.pipeline_id = new.pipeline_id and s.key = new.stage), case when new.stage = 'lost' then 'lost' else 'open' end) <> 'lost' then delete from public.crm_lost294 where deal_id = new.id; end if;
  return null;
end $$;

-- 8) THE FACTS ----------------------------------------------------------------------------------------------------------------------------------------------------------
-- when a client last wrote and when we last wrote to him: only times and addresses, never a word of a mail
create or replace function public.crm_mail_facts294(p_org uuid, p_emails text[]) returns table (email text, last_in timestamptz, last_out timestamptz) language sql stable security definer set search_path = pg_catalog, public as $$
  select e, (select max(coalesce(m.sent_at, m.created_at)) from public.mail_messages m where m.org_id = p_org and m.direction = 'in' and lower(m.from_address) = e),
         (select max(m.sent_at) from public.mail_messages m where m.org_id = p_org and m.direction = 'out' and m.sent_at is not null and (m.to_addresses @> array[e] or m.to_addrs @> array[e]))
    from unnest(p_emails) e
$$;
-- the last and the next time of a repeating meeting, near enough to know that a client is not forgotten: days and weeks and months from its first time, until its end or its count.
-- The exact hour of each time is worked out by the engine with the rules of the calendar itself.
create or replace function public.crm_repeat_near294(p_start timestamptz, p_rule text, p_ex timestamptz[], p_now timestamptz) returns table (was timestamptz, next_ timestamptz) language plpgsql immutable set search_path = pg_catalog as $$
declare u text := upper(coalesce(p_rule, '')); fr text := substring(u from 'FREQ=([A-Z]+)'); ev int := least(greatest(coalesce(substring(u from 'INTERVAL=(\d{1,3})')::int, 1), 1), 366); cn int := substring(u from 'COUNT=(\d{1,4})')::int;
  un text := substring(u from 'UNTIL=(\d{8})'); dy int := greatest(cardinality(regexp_split_to_array(coalesce(substring(u from 'BYDAY=([^;]+)'), 'X'), ',')), 1); st interval; n int; last_ timestamptz := 'infinity'; x timestamptz; i int;
begin
  st := case fr when 'DAILY' then make_interval(days => ev) when 'WEEKLY' then make_interval(days => 7 * ev) when 'MONTHLY' then make_interval(months => ev) when 'YEARLY' then make_interval(years => ev) end;
  if p_start is null or st is null then return; end if;
  if cn is not null then last_ := p_start + st * greatest(ceil(cn::numeric / case when fr = 'WEEKLY' then dy else 1 end)::int - 1, 0); end if;
  if un is not null and substr(un, 5, 2) between '01' and '12' and substr(un, 7, 2) between '01' and '28' then last_ := least(last_, make_timestamptz(substr(un, 1, 4)::int, substr(un, 5, 2)::int, substr(un, 7, 2)::int, 23, 59, 59, 'UTC'));
  elsif un is not null then last_ := least(last_, make_timestamptz(greatest(substr(un, 1, 4)::int, 1), least(greatest(substr(un, 5, 2)::int, 1), 12), 28, 23, 59, 59, 'UTC') + interval '3 days'); end if;
  n := greatest(floor(extract(epoch from p_now - p_start) / extract(epoch from st))::int - 2, 0);
  for i in n..n + 12 loop
    x := p_start + st * i; exit when x > last_;
    if x = any (coalesce(p_ex, '{}')) then continue; end if;
    if x <= p_now then was := x; else next_ := x; exit; end if;
  end loop;
  return next;
end $$;
-- one row for each deal a person may see, with everything the screen says about it. Pipelines of another team stay away (E292); a hidden amount is not in the row at all.
create or replace function public.crm_deal_facts294(p_org uuid, p_me text, p_role text, p_only uuid default null, p_open boolean default true)
returns table (id uuid, title text, company text, email text, owner text, pipeline_id uuid, stage text, label text, kind text, pos int, chance numeric, currency text, minor bigint, report_minor bigint, next_step text, due date, created_at timestamptz, updated_at timestamptz,
               since timestamptz, measured boolean, work_days int, limit_days int, last_in timestamptz, last_out timestamptz, last_touch timestamptz, quiet_days int, meets_at timestamptz, waits_hours int, why text[])
language sql stable security definer set search_path = pg_catalog, public set jit = off as $$
  with s as (select x.*, (now() at time zone x.zone)::date today, public.crm_sees_money294(p_org, p_role) sees, public.crm_report_currency293(p_org) rc from public.crm_set294(p_org) x),
  f as (select * from s, lateral (select * from public.crm_factors294(p_org, s.rc)) q where s.sees),
  d as (select q.*, lower(btrim(q.contact_email)) em, coalesce(g.kind, case when q.stage in ('won', 'lost') then q.stage else 'open' end) k, coalesce(g.label, initcap(replace(q.stage, '_', ' '))) lab, coalesce(g.position, 0) ps, coalesce(q.probability, g.probability, 0) ch
          from public.crm_deals q left join public.crm_pipeline_stages g on g.pipeline_id = q.pipeline_id and g.key = q.stage
         where q.org_id = p_org and (p_only is null or q.id = p_only) and (q.pipeline_id is null or not q.pipeline_id = any (public.ent_hidden_pipes292(p_org, p_me, p_role)))
           and (not p_open or coalesce(g.kind, case when q.stage in ('won', 'lost') then q.stage else 'open' end) = 'open')),
  m as (select * from public.crm_mail_facts294(p_org, (select coalesce(array_agg(distinct em), '{}') from d where em <> ''))),
  -- a meeting or a call that is still to come keeps a deal awake
  w as (select lower(a.address) em, max(t.was) was, min(t.next_) next_ from public.calendar_events v join public.calendar_attendees a on a.event_id = v.id
         cross join lateral (select case when v.starts_at <= now() then v.starts_at end was, case when v.starts_at > now() then v.starts_at end next_ where v.rrule is null union all select q.was, q.next_ from public.crm_repeat_near294(v.starts_at, v.rrule, v.exdates, now()) q where v.rrule is not null) t
         where v.org_id = p_org and v.cancelled_at is null and (v.starts_at > now() - interval '400 days' or v.rrule is not null) and lower(a.address) in (select em from d) group by 1),
  c as (select z.em, max(z.at) at from (select email em, called_at at from public.crm_calls291 where org_id = p_org and email in (select em from d) union all select email, written_at from public.crm_notes291 where org_id = p_org and email in (select em from d)) z group by 1),
  r as (select d.*, s.today, s.zone, s.work_days wd, s.quiet_days qd, s.wait_hours wh, s.sees, coalesce(y.from_at, d.updated_at, d.created_at) sn, coalesce(y.measured, false) ms, coalesce(l1.days, l2.days, s.stage_days) lim, m.last_in li, m.last_out lo, w.next_,
               greatest(m.last_in, m.last_out, w.was, c.at, y.from_at, d.created_at) touch
          from d cross join s left join m on m.email = d.em left join w on w.em = d.em left join c on c.em = d.em left join public.crm_stays294 y on y.deal_id = d.id and y.to_at is null
          left join public.crm_stage_limits294 l1 on l1.org_id = p_org and l1.pipeline_id = d.pipeline_id and l1.stage = d.stage
          left join public.crm_stage_limits294 l2 on l2.org_id = p_org and l2.pipeline_id = '00000000-0000-0000-0000-000000000000' and l2.stage = d.stage),
  h as (select array_agg(day) days from public.crm_holidays294 where org_id = p_org),
  n as (select r.*, greatest(0, public.crm_workdays_core294((r.sn at time zone r.zone)::date, r.today, r.wd) - (select count(*)::int from unnest(h.days) x where x > (r.sn at time zone r.zone)::date and x <= r.today and extract(isodow from x)::int = any (r.wd))) wdays,
               greatest(0, public.crm_workdays_core294((r.touch at time zone r.zone)::date, r.today, r.wd) - (select count(*)::int from unnest(h.days) x where x > (r.touch at time zone r.zone)::date and x <= r.today and extract(isodow from x)::int = any (r.wd))) qdays,
               case when r.li is not null and (r.lo is null or r.lo < r.li) then floor(extract(epoch from now() - r.li) / 3600)::int else 0 end wait_
          from r cross join h)
  select n.id, n.title, n.company, nullif(n.em, ''), lower(n.owner), n.pipeline_id, n.stage, n.lab, n.k, n.ps, n.ch, n.currency, case when n.sees then g.minor end, case when n.sees then round(g.minor * f.factor)::bigint end, n.next_step, n.next_step_due, n.created_at, n.updated_at,
         n.sn, n.ms, n.wdays, n.lim, n.li, n.lo, n.touch, n.qdays, n.next_, n.wait_,
         case when n.k <> 'open' then '{}'::text[] else array_remove(array[
           case when n.wait_ >= n.wh then 'answer_waits' end, case when n.wdays > n.lim then 'too_long_in_stage' end, case when n.qdays > n.qd and n.next_ is null then 'quiet' end,
           case when coalesce(btrim(n.next_step), '') = '' or n.next_step_due is null then 'no_next_step' end, case when n.next_step_due < n.today then 'step_is_late' end], null) end
    from n left join public.crm_deal_money293 g on g.deal_id = n.id left join f on f.currency = g.currency
$$;

-- one question before every door of the screen: who asks, does his package have this part, may he write
create or replace function public.crm_who294(p_user uuid, p_part text default null, p_write boolean default false) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_ctx236(p_user);
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  if p_part is not null and not public.crm_has_part293((c ->> 'org_id')::uuid, p_part) then
    return public.crm_no291('not_in_this_package') || jsonb_build_object('package', (select from_plan from public.crm_parts293 where part = p_part));
  end if;
  if p_write and c ->> 'role' = 'viewer' then return public.crm_no291('viewer_only_reads'); end if;
  return c || jsonb_build_object('manages', c ->> 'role' in ('owner', 'admin'));
end $$;

-- the reading doors run without the just-in-time compiler: measured on 10,000 deals, the board took 5.2 seconds with it and 0.8 without
-- 9) THE BOARD, THE MOVE WITH ITS REASON, WHY DEALS ARE LOST -------------------------------------------------------------------------------------------------------------
-- every open deal with its days, its next step and what is amber; a package without a part gets no word of that part
create or replace function public.crm_board294(p_user uuid, p_only uuid default null) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public set jit = off as $$
declare c jsonb := public.crm_who294(p_user); org uuid; st boolean; ns boolean;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; st := public.crm_has_part293(org, 'stalled'); ns := public.crm_has_part293(org, 'next_step');
  return jsonb_build_object('ok', true, 'at', now(), 'you_see_money', public.crm_sees_money294(org, c ->> 'role'), 'report_currency', public.crm_report_currency293(org),
    'deals', (select coalesce(jsonb_agg(jsonb_strip_nulls(case when st then to_jsonb(f) else to_jsonb(f) - array['work_days', 'limit_days', 'since', 'measured', 'quiet_days', 'waits_hours', 'last_in', 'last_out', 'last_touch'] end
                 || jsonb_build_object('why', to_jsonb(array(select w from unnest(f.why) w where case when w in ('no_next_step', 'step_is_late') then ns else st end)))) order by f.pos, f.due nulls last, f.id), '[]')
                from public.crm_deal_facts294(org, c ->> 'email', c ->> 'role', p_only) f));
end $$;
-- his 20:58 word: a lost deal can not leave without its reason. The reason comes from the company's own list, "another reason" asks for words; move and line are one step (E293).
create or replace function public.crm_move294(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_who294(p_user, null, true); org uuid; d public.crm_deals; n text := p ->> 'now'; k text; rs text := nullif(btrim(coalesce(p ->> 'reason', '')), ''); wo text := btrim(coalesce(p ->> 'words', '')); w text; r jsonb; hp boolean;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; hp := public.crm_has_part293(org, 'lost_reason');
  select * into d from public.crm_deals where id = public.crm_uuid291(p ->> 'id') and org_id = org;
  if not found then return public.crm_no291('not_found'); end if;
  if d.pipeline_id = any (public.ent_hidden_pipes292(org, c ->> 'email', c ->> 'role')) then return public.crm_no291('not_found'); end if;
  k := coalesce((select s.kind from public.crm_pipeline_stages s where s.pipeline_id = d.pipeline_id and s.key = n), case when n in ('won', 'lost') then n else 'open' end);
  if length(wo) > 240 or wo ~ '[[:cntrl:]]' then return public.crm_no291('words_too_long_or_not_readable'); end if;
  if k = 'lost' and (hp or rs is not null) then
    if rs is null then return public.crm_no291('a_reason_is_needed') || jsonb_build_object('reasons', (select jsonb_agg(jsonb_build_object('key', x.key, 'words', x.words) order by x.pos, x.key) from public.crm_reasons294(org) x where x.is_on)); end if;
    select x.words into w from public.crm_reasons294(org) x where x.key = rs and x.is_on;
    if w is null then return public.crm_no291('reason_not_known'); end if;
    if rs = 'other' and length(wo) < 3 then return public.crm_no291('words_needed_for_another_reason'); end if;
    w := left(w || case when wo <> '' then ': ' || wo else '' end, 300);
  end if;
  r := public.crm_deal_change293(p_user, jsonb_build_object('id', d.id, 'field', 'stage', 'was', p ->> 'was', 'now', n, 'client_id', p ->> 'client_id', 'why', coalesce(w, nullif(left(wo, 240), ''))));
  if (r ->> 'ok')::boolean and k = 'lost' and rs is not null and r ? 'line' and not coalesce((r ->> 'already')::boolean, false) then
    insert into public.crm_lost294 (deal_id, org_id, reason, words, by_who, line) values (d.id, org, rs, wo, c ->> 'email', (r ->> 'line')::bigint)
      on conflict (deal_id) do update set reason = excluded.reason, words = excluded.words, by_who = excluded.by_who, line = excluded.line, at = clock_timestamp();
  end if;
  return r;
end $$;
-- why we lose, counted over a year: the reason, how often, how much; what was lost without a reason is counted too, never hidden
create or replace function public.crm_lost_view294(p_user uuid, p_months int default 12) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public set jit = off as $$
declare c jsonb := public.crm_who294(p_user, 'lost_reason'); org uuid; mg boolean; sees boolean; m int := least(greatest(coalesce(p_months, 12), 1), 36); rc text;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; mg := (c ->> 'manages')::boolean; sees := public.crm_sees_money294(org, c ->> 'role'); rc := public.crm_report_currency293(org);
  return (with x as (select e.deal_id, coalesce(l.reason, 'without') reason, case when sees then round(g.minor * f.factor)::bigint end minor, e.at from public.crm_deal_ends293 e join public.crm_deals d on d.id = e.deal_id
              left join public.crm_lost294 l on l.deal_id = e.deal_id left join public.crm_deal_money293 g on g.deal_id = e.deal_id left join public.crm_factors294(org, rc) f on f.currency = g.currency
             where e.org_id = org and e.how = 'lost' and e.at > now() - make_interval(months => m) and (mg or lower(d.owner) = c ->> 'email')),
          won as (select count(*) n from public.crm_deal_ends293 e join public.crm_deals d on d.id = e.deal_id where e.org_id = org and e.how = 'won' and e.at > now() - make_interval(months => m) and (mg or lower(d.owner) = c ->> 'email'))
    select jsonb_build_object('ok', true, 'months', m, 'at', now(), 'whose', case when mg then 'company' else 'mine' end, 'lost', (select count(*) from x), 'won', (select n from won),
      'won_percent', (select case when w.n + (select count(*) from x) > 0 then round(100.0 * w.n / (w.n + (select count(*) from x)))::int end from won w), 'report_currency', rc,
      'reasons', coalesce((select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('key', z.reason, 'words', coalesce(q.words, 'No reason was written'), 'deals', z.n, 'minor', z.s, 'last', z.l)) order by z.n desc, z.reason)
                    from (select reason, count(*) n, sum(minor)::bigint s, max(at) l from x group by reason) z left join public.crm_reasons294(org) q on q.key = z.reason), '[]')));
end $$;

-- 10) STALLED -------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a deal is stalled when it stands longer in its stage than the company allows, or nobody spoke with the client for too long and no meeting is coming. Work days only.
create or replace function public.crm_stalled294(p_user uuid, p_mine boolean default false) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public set jit = off as $$
declare c jsonb := public.crm_who294(p_user, 'stalled'); org uuid; s public.crm_settings294;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; s := public.crm_set294(org);
  return jsonb_build_object('ok', true, 'at', now(), 'zone', s.zone, 'work_days', to_jsonb(s.work_days), 'quiet_days', s.quiet_days,
    'deals', (select coalesce(jsonb_agg(jsonb_strip_nulls(to_jsonb(f)) order by greatest(f.work_days - f.limit_days, f.quiet_days - s.quiet_days) desc, f.id), '[]') from public.crm_deal_facts294(org, c ->> 'email', c ->> 'role') f
                where f.why && array['too_long_in_stage', 'quiet'] and (not coalesce(p_mine, false) or f.owner = c ->> 'email')),
    -- how long deals usually stand in each stage: the middle one of the last half year, only from stays that were measured
    'usual', (select coalesce(jsonb_agg(jsonb_build_object('stage', y.stage, 'work_days', y.mid, 'from_stays', y.n) order by y.stage), '[]') from (select x.stage, count(*) n,
                percentile_disc(0.5) within group (order by public.crm_workdays_core294((x.from_at at time zone s.zone)::date, (x.to_at at time zone s.zone)::date, s.work_days)) mid
                from public.crm_stays294 x where x.org_id = org and x.to_at > now() - interval '182 days' and x.measured group by x.stage having count(*) >= 3) y));
end $$;

-- 11) TODAY ---------------------------------------------------------------------------------------------------------------------------------------------------------------
-- one list for one person: his meetings, his steps, tasks, reminders, promises and the clients who wait for his answer, in his own time zone
create or replace function public.crm_today294(p_user uuid, p_zone text default null) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public set jit = off as $$
declare c jsonb := public.crm_who294(p_user, 'today'); org uuid; me text; z text; a timestamptz; b timestamptz; t date;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; me := c ->> 'email';
  z := case when public.crm_zone_ok294(p_zone) then p_zone else (public.crm_set294(org)).zone end; t := (now() at time zone z)::date; a := t::timestamp at time zone z; b := (t + 1)::timestamp at time zone z;
  return (with f as (select * from public.crm_deal_facts294(org, me, c ->> 'role') q where q.owner = me),
    v as (select e.*, (select x.timezone from public.calendar_attendees x where x.event_id = e.id and lower(x.address) <> me and x.timezone is not null order by x.address limit 1) their_zone from public.calendar_events e
           where e.org_id = org and e.cancelled_at is null and (e.owner_id = p_user or e.created_by = p_user or exists (select 1 from public.calendar_attendees y where y.event_id = e.id and lower(y.address) = me and y.response <> 'declined'))),
    i as (
      select 'meeting' kind, v.starts_at at, v.title words, v.id::text ref, false late, v.ends_at till, v.their_zone zone, null::uuid deal from v where v.rrule is null and v.starts_at < b and coalesce(v.ends_at, v.starts_at + interval '30 minutes') > a
      union all select 'step', null, coalesce(nullif(btrim(f.next_step), ''), 'Next step') || ' · ' || f.title, f.id::text, f.due < t, null, null, f.id from f where f.due <= t
      union all select 'answer', f.last_in, 'Waits for your answer: ' || coalesce(f.company, f.email, f.title), f.id::text, true, null, null, f.id from f where 'answer_waits' = any (f.why)
      union all select 'task', k.due_at, k.title, k.id::text, k.due_at < a, null, null, k.source_deal_id from public.work_tasks k where k.org_id = org and lower(k.owner) = me and k.status <> 'done' and k.due_at < b
      union all select 'reminder', r.due_at, r.words, r.id::text, r.due_at < a, null, null, r.deal_id from public.crm_reminders292 r where r.org_id = org and lower(r.who) = me and r.done_at is null and r.due_at < b
      union all select 'promise', null, w.words || ' · ' || f.title, w.id::text, w.due_on < t, null, null, f.id from public.crm_deal_promises294 w join f on f.id = w.deal_id where w.org_id = org and w.side = 'ours' and w.done_at is null and w.due_on <= t),
    l as (select * from i order by (kind = 'meeting') desc, at nulls last, late desc, words limit 300)
    select jsonb_build_object('ok', true, 'at', now(), 'day', t, 'zone', z, 'items', coalesce((select jsonb_agg(jsonb_strip_nulls(to_jsonb(l)) order by l.at nulls last, l.late desc, l.words) from l), '[]'),
      'counts', coalesce((select jsonb_object_agg(kind, n) from (select kind, count(*) n from i group by kind) q), '{}'), 'late', (select count(*) from i where late),
      -- a repeating meeting is worked out by the engine with the rules of the calendar itself
      'repeats', coalesce((select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('id', v.id, 'title', v.title, 'starts_at', v.starts_at, 'ends_at', v.ends_at, 'rrule', v.rrule, 'exdates', to_jsonb(v.exdates), 'tz', v.tz, 'zone', v.their_zone))) from (select * from v where rrule is not null and starts_at < b limit 200) v), '[]')));
end $$;

-- 12) TILES AND VIEWS -----------------------------------------------------------------------------------------------------------------------------------------------------
-- five to seven tiles for each level; every one names the list it opens and the moment it was counted. A seller never gets a number of a colleague.
create or replace function public.crm_tiles294(p_user uuid, p_view text default null) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public set jit = off as $$
declare c jsonb := public.crm_who294(p_user, 'role_views'); org uuid; me text; ro text; vw text; sees boolean; rc text; mon date; s public.crm_settings294; may text[]; big bigint; r jsonb;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; me := c ->> 'email'; ro := c ->> 'role';
  may := case ro when 'owner' then array['seller', 'manager', 'owner'] when 'admin' then array['seller', 'manager'] else array['seller'] end;
  vw := coalesce(p_view, may[cardinality(may)]); if not vw = any (may) then return public.crm_no291('view_not_for_you'); end if;
  s := public.crm_set294(org); sees := public.crm_sees_money294(org, ro); rc := public.crm_report_currency293(org); mon := date_trunc('month', now() at time zone s.zone)::date; big := public.crm_minor293(s.big_deal, rc);
  with f as materialized (select * from public.crm_deal_facts294(org, me, ro) q where vw <> 'seller' or q.owner = me),
    x as materialized (select * from public.crm_factors294(org, rc)),
    e as materialized (select e.how, lower(d.owner) owner, round(g.minor * x.factor)::bigint minor from public.crm_deal_ends293 e join public.crm_deals d on d.id = e.deal_id left join public.crm_deal_money293 g on g.deal_id = e.deal_id left join x on x.currency = g.currency
                        where e.org_id = org and (e.at at time zone s.zone)::date >= mon and (vw <> 'seller' or lower(d.owner) = me)),
    tg as materialized (select t.person, round(public.crm_minor293(t.amount, t.currency) * x.factor)::bigint minor from public.crm_targets293 t left join x on x.currency = t.currency where t.org_id = org and t.month = mon and (vw <> 'seller' or t.person = me)),
    n as (select count(*) open_, sum(f.report_minor)::bigint open_m, count(*) filter (where f.why && array['no_next_step', 'step_is_late']) step_, count(*) filter (where 'answer_waits' = any (f.why)) ans, count(*) filter (where f.why && array['too_long_in_stage', 'quiet']) stal,
                 count(*) filter (where f.report_minor >= big) big_, (select count(*) from e where how = 'won') won, (select sum(minor)::bigint from e where how = 'won') won_m, (select count(*) from e where how = 'lost') lost, (select sum(minor)::bigint from e where how = 'lost') lost_m, (select sum(minor)::bigint from tg) goal from f),
    tiles as (select u.* from n, lateral (values
        (1, 'open', 'Open deals', n.open_, case when sees then coalesce(n.open_m, 0) end, null::int, 'open', array['seller', 'manager', 'owner']),
        (2, 'won_this_month', 'Won this month', n.won, case when sees then coalesce(n.won_m, 0) end, null, 'won', array['seller', 'manager', 'owner']),
        (3, 'cover', case when n.goal is null then 'No target is set for this month' else 'Open deals against what is still needed' end, null, null,
            case when not sees or n.goal is null then null when n.goal <= coalesce(n.won_m, 0) then 100 else least(999, round(100.0 * coalesce(n.open_m, 0) / (n.goal - coalesce(n.won_m, 0)))::int) end, 'targets', array['seller', 'manager', 'owner']),
        (4, 'next_step', 'Next step missing or late', n.step_, null, null, 'next_step', array['seller', 'manager']),
        (5, 'answers', 'Clients who wait for an answer', n.ans, null, null, 'answers', array['seller', 'manager', 'owner']),
        (6, 'stalled', 'Stalled deals', n.stal, null, null, 'stalled', array['seller', 'manager', 'owner']),
        (7, 'lost_this_month', 'Lost this month', n.lost, case when sees then coalesce(n.lost_m, 0) end, null, 'lost', array['manager', 'owner'])) u(pos, key, words, number, minor, percent, opens, views) where vw = any (u.views))
  select jsonb_build_object('ok', true, 'at', now(), 'view', vw, 'views', to_jsonb(may), 'report_currency', rc, 'you_see_money', sees,
      'tiles', (select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('key', q.key, 'words', q.words, 'number', q.number, 'minor', q.minor, 'percent', q.percent, 'opens', q.opens, 'at', now())) order by q.pos) from tiles q),
      'no_rate', (select count(*) from public.crm_deal_money293 g join f on f.id = g.deal_id where g.currency not in (select currency from x)))
    || case when vw = 'manager' then jsonb_build_object('people', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('person', p.person, 'name', p.name, 'open', p.o, 'step', p.st, 'stalled', p.sl, 'waits', p.an, 'open_minor', case when sees then p.om end, 'won_minor', case when sees then p.wm end, 'target_minor', case when sees then p.gm end)) order by p.person), '[]')
              from (select m.em person, m.display_name name, count(f.id) o, count(f.id) filter (where f.why && array['no_next_step', 'step_is_late']) st, count(f.id) filter (where f.why && array['too_long_in_stage', 'quiet']) sl, count(f.id) filter (where 'answer_waits' = any (f.why)) an, coalesce(sum(f.report_minor), 0)::bigint om,
                      (select coalesce(sum(e.minor), 0)::bigint from e where e.how = 'won' and e.owner = m.em) wm, (select tg.minor from tg where tg.person = m.em) gm
                      from (select lower(z.email) em, max(z.display_name) display_name from public.org_members z where z.org_id = org and coalesce(z.status, 'active') = 'active' and coalesce(z.email, '') <> '' group by 1) m left join f on f.owner = m.em group by m.em, m.display_name) p where p.o > 0 or p.wm > 0 or p.gm is not null)) else '{}' end
    || case when vw = 'owner' then jsonb_build_object('biggest', case when sees then (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'title', y.title, 'company', y.company, 'label', y.label, 'owner', y.owner, 'minor', y.report_minor, 'why', to_jsonb(y.why)) order by y.report_minor desc, y.id), '[]')
              from (select * from f where report_minor > 0 order by report_minor desc, id limit 5) y) else '[]' end) else '{}' end into r;
  return r;
end $$;

-- 13) CLIENT HEALTH -------------------------------------------------------------------------------------------------------------------------------------------------------
-- Starts at 100 and loses fixed points for facts only, each fact is named, and there is one thing to do. It is never a guess and never a number alone.
create or replace function public.crm_health_rule294(p_waits boolean, p_invoice boolean, p_quiet boolean, p_ticket boolean, p_promise boolean, p_long boolean) returns table (score int, band text, why text[], todo text) language sql immutable set search_path = pg_catalog as $$
  select z.s, case when z.s >= 80 then 'healthy' when z.s >= 60 then 'stable' when z.s >= 35 then 'at_risk' else 'critical' end, z.w,
         case when p_waits then 'write_back' when p_invoice then 'talk_about_invoice' when p_ticket then 'answer_case' when p_promise then 'keep_promise' when p_quiet then 'call' when p_long then 'move_or_close' else 'nothing_now' end
    from (select 100 - case when p_waits then 30 else 0 end - case when p_invoice then 25 else 0 end - case when p_quiet then 20 else 0 end - case when p_ticket then 15 else 0 end - case when p_promise then 10 else 0 end - case when p_long then 10 else 0 end s,
                 array_remove(array[case when p_waits then 'answer_waits' end, case when p_invoice then 'invoice_late' end, case when p_quiet then 'quiet' end, case when p_ticket then 'case_late' end, case when p_promise then 'promise_late' end, case when p_long then 'too_long_in_stage' end], null) w) z
$$;
create or replace function public.crm_health_core294(p_org uuid) returns table (email text, company text, owners text[], score int, band text, why text[], todo text, last_touch timestamptz, open_deals int, waits_hours int) language sql stable security definer set search_path = pg_catalog, public set jit = off as $$
  with s as (select x.*, (now() at time zone x.zone)::date today from public.crm_set294(p_org) x),
  f as materialized (select * from public.crm_deal_facts294(p_org, '', 'owner', null, false) q where q.email is not null and q.kind <> 'lost'),
  i as (select lower(v.email) em, max(lower(v.owner)) own, bool_or(v.state = 'sent' and v.due_on < s.today and v.paid < v.total) late from public.crm_invoices291 v, s where v.org_id = p_org and v.state in ('sent', 'paid') and v.created_at > now() - interval '400 days' group by 1),
  k as (select lower(t.email) em, bool_or(t.state <> 'closed' and t.first_answer_at is null and t.due_at < now()) late from public.crm_tickets291 t where t.org_id = p_org group by 1),
  w as (select d.em, bool_or(true) late from public.crm_deal_promises294 p join (select id, email em from f) d on d.id = p.deal_id, s where p.org_id = p_org and p.side = 'ours' and p.done_at is null and p.due_on < s.today group by 1),
  g as (select f.email em, max(f.company) co, array_agg(distinct f.owner) filter (where f.owner is not null) own, count(*) filter (where f.kind = 'open')::int op, max(f.last_touch) lt, max(f.waits_hours) wh, min(f.quiet_days) q, bool_or(f.meets_at is not null) meets, bool_or('too_long_in_stage' = any (f.why)) long_ from f group by 1),
  a as (select coalesce(g.em, i.em) em, g.co, coalesce(g.own, array[i.own]) own, coalesce(g.op, 0) op, g.lt, coalesce(g.wh, 0) wh, coalesce(g.wh, 0) >= s.wait_hours waits, coalesce(i.late, false) inv,
               -- a client who has bought is not called every week: he may be quiet six times as long
               coalesce(g.q > s.quiet_days * case when g.op > 0 then 1 else 6 end and not g.meets, false) quiet_, coalesce(k.late, false) tic, coalesce(w.late, false) pro, coalesce(g.long_, false) long_
          from g full join i on i.em = g.em cross join s left join k on k.em = coalesce(g.em, i.em) left join w on w.em = g.em)
  select a.em, a.co, a.own, r.score, r.band, r.why, r.todo, a.lt, a.op, a.wh from a cross join lateral public.crm_health_rule294(a.waits, a.inv, a.quiet_, a.tic, a.pro, a.long_) r
$$;
create or replace function public.crm_health294(p_user uuid, p_email text default null) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public set jit = off as $$
declare c jsonb := public.crm_who294(p_user, 'health'); org uuid; mg boolean;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; mg := (c ->> 'manages')::boolean;
  return (with h as materialized (select * from public.crm_health_core294(org) q where (mg or c ->> 'email' = any (q.owners)) and (p_email is null or q.email = public.crm_mail291(p_email))),
    o as (select h.*, (select b.score from public.crm_health_days294 b where b.org_id = org and b.email = h.email and b.day <= current_date - 7 order by b.day desc limit 1) was from h)
    select jsonb_build_object('ok', true, 'at', now(), 'whose', case when mg then 'company' else 'mine' end, 'bands', coalesce((select jsonb_object_agg(band, n) from (select band, count(*) n from h group by band) z), '{}'),
      'clients', coalesce((select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('email', o.email, 'company', o.company, 'score', o.score, 'band', o.band, 'why', to_jsonb(o.why), 'todo', o.todo, 'last_touch', o.last_touch, 'open_deals', o.open_deals, 'waits_hours', nullif(o.waits_hours, 0),
          'trend', case when o.was is null then null when o.score > o.was + 4 then 'better' when o.score < o.was - 4 then 'worse' else 'same' end)
          || case when p_email is not null then jsonb_build_object('days', (select coalesce(jsonb_agg(jsonb_build_object('day', y.day, 'score', y.score) order by y.day), '[]') from public.crm_health_days294 y where y.org_id = org and y.email = o.email and y.day > current_date - 90)) else '{}' end) order by o.score, o.email)
        from (select * from o order by score, email limit 500) o), '[]')));
end $$;
-- once a day by the engine, some companies at a time: the day is kept, and when a client falls to critical his seller is told once
create or replace function public.crm_health_store294(p_many int default 25) returns jsonb language plpgsql security definer set search_path = pg_catalog, public set jit = off as $$
declare g uuid; h record; n int := 0; k int := 0; told int := 0; w text;
begin
  if not pg_try_advisory_xact_lock(hashtextextended('crm_health_store294', 0)) then return '{"ok":true,"busy":true}'; end if;
  for g in select o.org_id from (select distinct d.org_id from public.crm_deals d where d.org_id is not null) o where public.crm_has_part293(o.org_id, 'health') and not exists (select 1 from public.crm_health_days294 x where x.org_id = o.org_id and x.day = current_date)
            order by random() limit least(greatest(coalesce(p_many, 25), 1), 200) loop
    n := n + 1;
    for h in select q.*, (select x.band from public.crm_health_days294 x where x.org_id = g and x.email = q.email order by x.day desc limit 1) was from public.crm_health_core294(g) q loop
      insert into public.crm_health_days294 (org_id, email, day, score, band) values (g, h.email, current_date, h.score, h.band) on conflict do nothing; k := k + 1;
      if h.band = 'critical' and h.was is distinct from 'critical' then
        foreach w in array coalesce(h.owners, '{}') loop
          if w is not null then perform public.crm_tell291(g, w, 'health', 'This client needs you now: ' || coalesce(h.company, h.email), h.email, 'health294:' || h.email || ':' || current_date); told := told + 1; end if;
        end loop;
      end if;
    end loop;
  end loop;
  delete from public.crm_health_days294 where day < current_date - 400;
  return jsonb_build_object('ok', true, 'companies', n, 'clients', k, 'told', told);
end $$;

-- 14) THE DEAL ROOM ---------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_room294(p_user uuid, p_id uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public set jit = off as $$
declare c jsonb := public.crm_who294(p_user, 'deal_room'); org uuid; f record; s public.crm_settings294; sees boolean; may boolean;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; s := public.crm_set294(org); sees := public.crm_sees_money294(org, c ->> 'role');
  select * into f from public.crm_deal_facts294(org, c ->> 'email', c ->> 'role', p_id, false); if not found or p_id is null then return public.crm_no291('not_found'); end if;
  may := (c ->> 'manages')::boolean or f.owner = c ->> 'email';
  return jsonb_build_object('ok', true, 'at', now(), 'deal', jsonb_strip_nulls(to_jsonb(f)), 'may_change', may and c ->> 'role' <> 'viewer', 'may_move', c ->> 'role' <> 'viewer', 'you_see_money', sees,
    'stages', (select coalesce(jsonb_agg(jsonb_build_object('key', g.key, 'label', g.label, 'kind', g.kind) order by g.position), '[]') from public.crm_pipeline_stages g where g.pipeline_id = f.pipeline_id),
    'stays', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('stage', y.stage, 'from', y.from_at, 'to', y.to_at, 'work_days', public.crm_workdays294(org, y.from_at, coalesce(y.to_at, now())), 'measured', y.measured)) order by y.from_at, y.id), '[]') from public.crm_stays294 y where y.deal_id = p_id),
    'people', (select coalesce(jsonb_agg(jsonb_build_object('email', q.email, 'name', q.name, 'part', q.part) order by array_position(array['decides', 'pays', 'advises', 'uses', 'against'], q.part), q.email), '[]') from public.crm_deal_people294 q where q.deal_id = p_id),
    'promises', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('id', w.id, 'side', w.side, 'words', w.words, 'due_on', w.due_on, 'done_at', w.done_at, 'late', w.done_at is null and w.due_on < (now() at time zone s.zone)::date)) order by w.done_at is not null, w.due_on nulls last, w.at), '[]') from public.crm_deal_promises294 w where w.deal_id = p_id),
    'lost', (select jsonb_build_object('reason', l.reason, 'reason_words', (select r.words from public.crm_reasons294(org) r where r.key = l.reason), 'words', l.words, 'line', l.line, 'at', l.at) from public.crm_lost294 l where l.deal_id = p_id),
    -- the whole story; a mail is only its time and its direction, a step made by a rule is marked so the screen can fold it
    'story', (select coalesce(jsonb_agg(jsonb_strip_nulls(to_jsonb(t)) order by t.at desc), '[]') from (select * from (
        (select 'record' kind, l.at, l.kind what, l.actor who, case when l.detail ->> 'field' = 'value' and not sees then null else nullif(concat_ws(' → ', l.detail ->> 'was', l.detail ->> 'now'), '') end words, l.seq line, (l.kind like 'rule.%' or l.actor = 'rule') by_rule from public.crm_sales_log291 l where l.org_id = org and l.target = p_id::text order by l.seq desc limit 100)
        union all (select 'call', a.called_at, a.direction || ' ' || a.outcome, a.actor, nullif(a.said, ''), null, false from public.crm_calls291 a where a.org_id = org and (a.deal_id = p_id or (a.deal_id is null and a.email = f.email)) order by a.called_at desc limit 60)
        union all (select 'note', a.written_at, 'note', a.author, a.body, null, false from public.crm_notes291 a where a.org_id = org and (a.deal_id = p_id or (a.deal_id is null and a.email = f.email)) order by a.written_at desc limit 60)
        union all (select 'activity', a.created_at, a.kind, a.actor, coalesce(a.subject, left(a.body, 400)), null, coalesce(a.actor, '') in ('rule', 'automation') from public.crm_activities a where a.deal_id = p_id order by a.created_at desc limit 60)
        union all (select 'quote', coalesce(a.signed_at, a.viewed_at, a.sent_at, a.created_at), a.state, a.owner, a.title, null, false from public.crm_quotes291 a where a.org_id = org and a.deal_id = p_id order by 2 desc limit 30)
        union all (select 'invoice', coalesce(a.paid_at, a.sent_at, a.created_at), a.state, a.owner, a.title, null, false from public.crm_invoices291 a where a.org_id = org and a.deal_id = p_id order by 2 desc limit 30)
        union all (select 'case', a.opened_at, a.state, a.owner, a.subject, null, false from public.crm_tickets291 a where a.org_id = org and a.email = f.email order by a.opened_at desc limit 30)
        union all (select 'mail', coalesce(m.sent_at, m.created_at), case m.direction when 'in' then 'received' else 'sent' end, null, null, null, false from public.mail_messages m where m.org_id = org and f.email is not null and ((m.direction = 'in' and lower(m.from_address) = f.email) or (m.direction = 'out' and m.sent_at is not null and (m.to_addresses @> array[f.email] or m.to_addrs @> array[f.email]))) order by 2 desc limit 60)
        ) z order by z.at desc limit 250) t),
    'reasons', case when public.crm_has_part293(org, 'lost_reason') then (select jsonb_agg(jsonb_build_object('key', r.key, 'words', r.words) order by r.pos, r.key) from public.crm_reasons294(org) r where r.is_on) end);
end $$;
-- the two small doors of the room: who decides, and what was promised. The owner of the deal and the managers write; everything goes into the record.
create or replace function public.crm_room_write294(p_user uuid, p_deal uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_who294(p_user, 'deal_room', true); d public.crm_deals;
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  select * into d from public.crm_deals where id = p_deal and org_id = (c ->> 'org_id')::uuid;
  if not found or coalesce(d.pipeline_id = any (public.ent_hidden_pipes292(d.org_id, c ->> 'email', c ->> 'role')), false) then return public.crm_no291('not_found'); end if;
  if not (c ->> 'manages')::boolean and lower(coalesce(d.owner, '')) <> c ->> 'email' then return public.crm_no291('deal_of_another_person'); end if;
  return c;
end $$;
create or replace function public.crm_person_save294(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare d uuid := public.crm_uuid291(p ->> 'deal'); c jsonb := public.crm_room_write294(p_user, d); org uuid; em text := public.crm_mail291(p ->> 'email'); pa text := coalesce(p ->> 'part', ''); nm text := btrim(coalesce(p ->> 'name', '')); l bigint; o public.crm_deal_people294;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if em is null then return public.crm_no291('address_not_understood'); end if;
  perform pg_advisory_xact_lock(hashtextextended('crm_deal_people294:' || d::text, 0));
  select * into o from public.crm_deal_people294 where deal_id = d and email = em;
  if (p ->> 'remove') = 'true' then
    if o.email is null then return jsonb_build_object('ok', true, 'same', true); end if;
    delete from public.crm_deal_people294 where deal_id = d and email = em; l := public.crm_log291(org, 'deal.person_left', c ->> 'email', d::text, jsonb_build_object('now', em)); return jsonb_build_object('ok', true, 'line', l);
  end if;
  if pa not in ('decides', 'advises', 'uses', 'pays', 'against') then return public.crm_no291('part_not_known'); end if;
  if length(nm) > 120 or nm ~ '[[:cntrl:]]' then return public.crm_no291('words_too_long_or_not_readable'); end if;
  if o.email is not null and o.part = pa and o.name = nm then return jsonb_build_object('ok', true, 'same', true); end if;
  if o.email is null and (select count(*) from public.crm_deal_people294 where deal_id = d) >= 40 then return public.crm_no291('too_many_people'); end if;
  insert into public.crm_deal_people294 (deal_id, org_id, email, name, part, by_who) values (d, org, em, nm, pa, c ->> 'email') on conflict (deal_id, email) do update set name = excluded.name, part = excluded.part, by_who = excluded.by_who, at = clock_timestamp();
  l := public.crm_log291(org, 'deal.person', c ->> 'email', d::text, jsonb_strip_nulls(jsonb_build_object('was', o.part, 'now', em || ' ' || pa)));
  return jsonb_build_object('ok', true, 'line', l);
end $$;
create or replace function public.crm_promise_save294(p_user uuid, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare w public.crm_deal_promises294; d uuid := public.crm_uuid291(p ->> 'deal'); c jsonb; org uuid; wo text := btrim(coalesce(p ->> 'words', '')); l bigint; dn boolean;
begin
  if p ? 'id' then select * into w from public.crm_deal_promises294 where id = public.crm_uuid291(p ->> 'id'); d := w.deal_id; end if;
  c := public.crm_room_write294(p_user, d); if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid;
  if p ? 'id' then
    if coalesce(p ->> 'done', '') not in ('true', 'false') then return public.crm_no291('choice_not_known'); end if; dn := (p ->> 'done')::boolean;
    update public.crm_deal_promises294 set done_at = case when dn then clock_timestamp() end where id = w.id and (done_at is not null) is distinct from dn;
    if not found then return jsonb_build_object('ok', true, 'same', true); end if;
    l := public.crm_log291(org, case when dn then 'promise.kept' else 'promise.reopened' end, c ->> 'email', d::text, jsonb_build_object('now', left(w.words, 200))); return jsonb_build_object('ok', true, 'line', l);
  end if;
  if coalesce(p ->> 'client_id', '') !~ '^[A-Za-z0-9_-]{8,64}$' then return public.crm_no291('client_id_needed'); end if;
  if coalesce(p ->> 'side', '') not in ('ours', 'theirs') then return public.crm_no291('choice_not_known'); end if;
  if length(wo) not between 2 and 300 then return public.crm_no291('words_too_long_or_not_readable'); end if;
  if coalesce(p ->> 'due_on', '') <> '' and public.crm_date291(p ->> 'due_on') is null then return public.crm_no291('day_not_understood'); end if;
  if (select count(*) from public.crm_deal_promises294 where deal_id = d) >= 200 then return public.crm_no291('too_many_promises'); end if;
  insert into public.crm_deal_promises294 (org_id, deal_id, client_id, side, words, due_on, by_who) values (org, d, p ->> 'client_id', p ->> 'side', wo, public.crm_date291(p ->> 'due_on'), c ->> 'email') on conflict (org_id, client_id) do nothing returning * into w;
  if w.id is null then return jsonb_build_object('ok', true, 'already', true, 'id', (select id from public.crm_deal_promises294 where org_id = org and client_id = p ->> 'client_id' and deal_id = d)); end if;
  l := public.crm_log291(org, 'promise.made', c ->> 'email', d::text, jsonb_build_object('now', left(wo, 200)));
  return jsonb_build_object('ok', true, 'id', w.id, 'line', l);
end $$;

-- 15) ALL COMPANIES OF ONE OWNER, THE MONEY TILE, THE SCREEN --------------------------------------------------------------------------------------------------------------------
-- only companies in which he himself is the owner today; each is counted with its own rates and its own rule about money
create or replace function public.crm_group294(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public set jit = off as $$
declare c jsonb := public.crm_who294(p_user, 'group_view'); rc text;
begin
  if not (c ->> 'ok')::boolean then return c; end if; if c ->> 'role' <> 'owner' then return public.crm_no291('owner_only'); end if;
  rc := public.crm_report_currency293((c ->> 'org_id')::uuid);
  return (with o as (select g.id, g.name, x.name grp, (public.crm_set294(g.id)).zone, public.crm_sees_money294(g.id, 'owner') sees from public.org_members m join public.organisations g on g.id = m.org_id and g.deleted_at is null left join public.org_groups292 x on x.owner = p_user and x.org_id = g.id
                       where m.user_id = p_user and m.role::text = 'owner' and coalesce(m.status, 'active') = 'active' order by g.name limit 100),
    y as (select o.*, z.* from o cross join lateral (select count(*) filter (where k.k = 'open') n, sum(round(q.minor * f.factor)) filter (where k.k = 'open')::bigint om, sum(round(q.minor * f.factor)) filter (where e.how = 'won' and (e.at at time zone o.zone) >= date_trunc('month', now() at time zone o.zone))::bigint wm,
                 count(*) filter (where k.k = 'open' and q.currency is not null and f.factor is null) nr from public.crm_deals d left join public.crm_pipeline_stages s on s.pipeline_id = d.pipeline_id and s.key = d.stage
                 cross join lateral (select coalesce(s.kind, case when d.stage in ('won', 'lost') then d.stage else 'open' end) k) k left join public.crm_deal_money293 q on q.deal_id = d.id left join public.crm_factors294(o.id, rc) f on f.currency = q.currency left join public.crm_deal_ends293 e on e.deal_id = d.id where d.org_id = o.id) z)
    select jsonb_build_object('ok', true, 'at', now(), 'report_currency', rc, 'companies', coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('id', y.id, 'name', y.name, 'group', y.grp, 'active', y.id = (c ->> 'org_id')::uuid, 'open_deals', y.n, 'open_minor', case when y.sees then coalesce(y.om, 0) end, 'won_minor', case when y.sees then coalesce(y.wm, 0) end, 'no_rate', nullif(y.nr, 0))) order by y.name), '[]'),
      'open_deals', sum(y.n), 'open_minor', sum(y.om) filter (where y.sees), 'won_minor', sum(y.wm) filter (where y.sees), 'money_hidden_in', count(*) filter (where not y.sees)) from y);
end $$;
create or replace function public.crm_money_stands294(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public set jit = off as $$
declare c jsonb := public.crm_who294(p_user); org uuid; rc text; z text;
begin
  if not (c ->> 'ok')::boolean then return c; end if; org := (c ->> 'org_id')::uuid; rc := public.crm_report_currency293(org); z := (public.crm_set294(org)).zone;
  if not public.crm_sees_money294(org, c ->> 'role') then return '{"ok":true,"you_see_money":false}'; end if;
  return (with d as materialized (select g.currency, g.minor, f.factor, f.came_from, coalesce(s.kind, case when q.stage in ('won', 'lost') then q.stage else 'open' end) k, e.at from public.crm_deals q join public.crm_deal_money293 g on g.deal_id = q.id left join public.crm_factors294(org, rc) f on f.currency = g.currency
               left join public.crm_pipeline_stages s on s.pipeline_id = q.pipeline_id and s.key = q.stage left join public.crm_deal_ends293 e on e.deal_id = q.id where q.org_id = org and (q.pipeline_id is null or not q.pipeline_id = any (public.ent_hidden_pipes292(org, c ->> 'email', c ->> 'role'))))
    select jsonb_build_object('ok', true, 'you_see_money', true, 'at', now(), 'report_currency', rc, 'sign', (select sign from public.crm_currencies293 where code = rc), 'decimals', (select decimals from public.crm_currencies293 where code = rc),
      'open_minor', coalesce(sum(round(minor * factor)) filter (where k = 'open'), 0)::text, 'won_this_month_minor', coalesce(sum(round(minor * factor)) filter (where k = 'won' and (at at time zone z) >= date_trunc('month', now() at time zone z)), 0)::text,
      'no_rate_yet', coalesce((select jsonb_agg(jsonb_build_object('currency', y.currency, 'deals', y.n) order by y.currency) from (select currency, count(*) n from d where factor is null group by currency) y), '[]'),
      'by_currency', coalesce((select jsonb_agg(jsonb_build_object('currency', y.currency, 'minor', y.s::text, 'rate_from', y.r) order by y.currency) from (select currency, sum(minor) s, max(came_from) r from d where k = 'open' group by currency) y), '[]'),
      'note', 'Every deal keeps its own currency. Totals use your own rates first, then the daily reference rate of the European Central Bank. A currency without a rate is shown apart.') from d);
end $$;
create or replace function public.crm_screen294(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare r jsonb := public.crm_screen293(p_user); org uuid; s public.crm_settings294;
begin
  if not (r ->> 'ok')::boolean then return r; end if; org := (public.crm_ctx236(p_user) ->> 'org_id')::uuid; s := public.crm_set294(org);
  return r || jsonb_build_object('you_see_money', public.crm_sees_money294(org, r ->> 'role'), 'report_currency', public.crm_report_currency293(org), 'may_settings', r ->> 'role' in ('owner', 'admin'), 'big_deal', s.big_deal, 'zone', s.zone, 'wait_hours', s.wait_hours,
    'views', case when public.crm_has_part293(org, 'role_views') then case r ->> 'role' when 'owner' then '["seller","manager","owner"]'::jsonb when 'admin' then '["seller","manager"]' else '["seller"]' end end,
    'reasons', case when public.crm_has_part293(org, 'lost_reason') then (select jsonb_agg(jsonb_build_object('key', x.key, 'words', x.words) order by x.pos, x.key) from public.crm_reasons294(org) x where x.is_on) end);
end $$;

-- 16) THE COMMAND BAR AND THE NEXT MEETING -----------------------------------------------------------------------------------------------------------------------------------------
-- before a letter is typed: what this person touched last. With letters: deals, clients and stages, also when a letter is wrong ("staled deels"). Only what he may see.
create or replace function public.crm_find294(p_user uuid, p_words text default null) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public, extensions as $$
declare c jsonb := public.crm_who294(p_user, 'command_bar'); org uuid; q text := lower(btrim(regexp_replace(coalesce(p_words, ''), '[[:cntrl:][:space:]]+', ' ', 'g'))); hid uuid[]; fuzzy boolean; r jsonb;
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  org := (c ->> 'org_id')::uuid;
  hid := public.ent_hidden_pipes292(org, c ->> 'email', c ->> 'role');
  if length(q) > 80 then return public.crm_no291('words_too_long_or_not_readable'); end if;
  if q = '' then
    return jsonb_build_object('ok', true, 'recent', (select coalesce(jsonb_agg(jsonb_build_object('kind', 'deal', 'id', z.id, 'words', z.title, 'note', z.company) order by z.seq desc), '[]')
      from (select d.id, d.title, d.company, max(l.seq) seq from public.crm_sales_log291 l join public.crm_deals d on d.org_id = org and d.id::text = l.target
             where l.org_id = org and l.actor = c ->> 'email' and l.at > now() - interval '60 days' and (d.pipeline_id is null or not d.pipeline_id = any (hid))
             group by d.id, d.title, d.company order by 4 desc limit 8) z));
  end if;
  if length(q) < 2 then return jsonb_build_object('ok', true, 'found', '[]'::jsonb); end if;
  fuzzy := to_regproc('word_similarity') is not null;
  execute format($q$
    with x as (
      select 'deal' kind, d.id::text id, d.title words, concat_ws(' · ', d.company, initcap(replace(d.stage, '_', ' '))) note, lower(d.title || ' ' || coalesce(d.company, '') || ' ' || coalesce(d.contact_email, '')) hay, d.updated_at at
        from public.crm_deals d where d.org_id = $1 and (d.pipeline_id is null or not d.pipeline_id = any ($3))
      union all
      select 'client', z.em, coalesce(z.co, z.em), z.em, lower(z.em || ' ' || coalesce(z.co, '')), z.at
        from (select lower(d.contact_email) em, max(d.company) co, max(d.updated_at) at from public.crm_deals d
               where d.org_id = $1 and coalesce(d.contact_email, '') <> '' and (d.pipeline_id is null or not d.pipeline_id = any ($3)) group by 1) z),
    y as (select x.*, case when position($2 in x.hay) = 1 then 3 when position($2 in x.hay) > 0 then 2 else %s end s from x)
    select coalesce(jsonb_agg(jsonb_build_object('kind', kind, 'id', id, 'words', words, 'note', note) order by s desc, at desc, id), '[]')
      from (select * from y where s >= 0.45 order by s desc, at desc, id limit 12) k $q$, case when fuzzy then 'word_similarity($2, x.hay)' else '0' end) into r using org, q, hid;
  return jsonb_build_object('ok', true, 'found', r);
end $$;
-- the next meeting of this person with a client, the client's own time zone and the deal it belongs to; a repeating one goes to the engine with its rule
create or replace function public.crm_next_meeting294(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c jsonb := public.crm_who294(p_user, 'meeting_clock'); org uuid; me text; r jsonb; t jsonb;
begin
  if not (c ->> 'ok')::boolean then return c; end if;
  org := (c ->> 'org_id')::uuid;
  me := c ->> 'email';
  with v as (
    select e.*, g.address, g.display_name, g.timezone
      from public.calendar_events e
      cross join lateral (select a.address, a.display_name, a.timezone from public.calendar_attendees a
                           where a.event_id = e.id and lower(a.address) <> me and not public.crm_member291(org, lower(a.address))
                           order by a.timezone is null, a.address limit 1) g
     where e.org_id = org and e.cancelled_at is null
       and (e.owner_id = p_user or e.created_by = p_user or exists (select 1 from public.calendar_attendees y where y.event_id = e.id and lower(y.address) = me and y.response <> 'declined'))
       and (e.rrule is not null or (e.starts_at < now() + interval '90 days' and coalesce(e.ends_at, e.starts_at + interval '30 minutes') > now()))),
  w as (
    select v.*, jsonb_strip_nulls(jsonb_build_object('id', v.id, 'title', v.title, 'starts_at', v.starts_at, 'ends_at', v.ends_at, 'with', v.address, 'name', v.display_name,
             'zone', case when public.crm_zone_ok294(v.timezone) then v.timezone end, 'rrule', v.rrule, 'exdates', case when v.rrule is not null then to_jsonb(v.exdates) end, 'tz', v.tz,
             'deal', (select jsonb_build_object('id', d.id, 'title', d.title) from public.crm_deals d where d.org_id = org and lower(d.contact_email) = lower(v.address)
                         and (d.pipeline_id is null or not d.pipeline_id = any (public.ent_hidden_pipes292(org, me, c ->> 'role'))) order by d.updated_at desc limit 1))) j from v)
  select (select w.j from w where w.rrule is null order by w.starts_at, w.id limit 1),
         (select coalesce(jsonb_agg(z.j), '[]') from (select w.j from w where w.rrule is not null order by w.starts_at desc limit 100) z) into r, t;
  return jsonb_build_object('ok', true, 'at', now(), 'next', r, 'repeats', t);
end $$;

-- 17) DRIFT, CENSUS, GUARD ------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.crm_doors294() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['crm_money_seen294', 'crm_rates_due294', 'crm_rates_store294', 'crm_rates_verify294', 'crm_rates294', 'crm_rate_view294', 'crm_settings_view294', 'crm_settings_save294', 'crm_board294', 'crm_move294', 'crm_lost_view294', 'crm_stalled294',
               'crm_today294', 'crm_tiles294', 'crm_health294', 'crm_health_store294', 'crm_room294', 'crm_person_save294', 'crm_promise_save294', 'crm_group294', 'crm_money_stands294', 'crm_screen294', 'crm_find294', 'crm_next_meeting294', 'crm_census294']
$$;
create or replace function public.crm_drift294() returns table (what text) language sql stable security definer set search_path = pg_catalog, public as $$
  select t || ': the table is missing' from unnest(public.crm_tables294()) t where to_regclass('public.' || t) is null
  union all select t || ': the row wall is not forced' from unnest(public.crm_tables294()) t join pg_class c on c.oid = to_regclass('public.' || t) where not (c.relrowsecurity and c.relforcerowsecurity)
  union all select t || ': the deny rule is missing' from unnest(public.crm_tables294()) t where not exists (select 1 from pg_policy p where p.polrelid = to_regclass('public.' || t) and p.polname = 'deny294' and not p.polpermissive)
  union all select t || ': the wall against emptying is off' from unnest(public.crm_tables294()) t where not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = 'empty294' and g.tgenabled = 'A')
  union all select 'crm_rate_days294: the wall against changes is off' where not exists (select 1 from pg_trigger g where g.tgrelid = 'public.crm_rate_days294'::regclass and g.tgname = 'once294' and g.tgenabled = 'A')
  union all select g.table_name || ': ' || g.grantee || ' has ' || g.privilege_type from information_schema.role_table_grants g where g.table_schema = 'public' and g.table_name = any (public.crm_tables294()) and g.grantee in ('PUBLIC', 'anon', 'authenticated', 'service_role')
  union all select p.proname || ': ' || r.rolname || ' may run it' from pg_proc p cross join pg_roles r where p.pronamespace = 'public'::regnamespace and p.proname ~ '^crm_[a-z_]*294$' and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'EXECUTE')
  union all select p.proname || ': service_role may run it' from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^crm_[a-z_]*294$' and not (p.proname = any (public.crm_doors294())) and exists (select 1 from pg_roles where rolname = 'service_role') and has_function_privilege('service_role', p.oid, 'EXECUTE')
  union all select p.proname || ': the search path is open' from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^crm_[a-z_]*294$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) x where x like 'search_path=%')
  union all select d || ': the door is missing' from unnest(public.crm_doors294()) d where not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = d)
  union all select 'crm_stay294: a rule of the deals table that would stop the engine (it needs the rights of its owner)' from pg_proc p where p.oid = to_regprocedure('public.crm_stay294()') and not p.prosecdef
  union all select 'crm_deals: the trigger stay294 is missing' where not exists (select 1 from pg_trigger x where x.tgrelid = 'public.crm_deals'::regclass and x.tgname = 'stay294' and x.tgenabled <> 'D')
  -- his rule: a bank rate is for totals and reports, never for an invoice, a quote or a payment
  union all select p.proname || ': an invoice, a quote or a payment uses the bank rate' from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '(invoice|quote|paid|payment)' and p.prosrc ~ 'crm_(fx_at|convert|factors)294'
  union all select 'crm_rate_days294: the chain is broken at ' || (v ->> 'broken_at') from public.crm_rates_verify294() v where not (v ->> 'ok')::boolean
$$;
-- numbers only, never a company, a client or an amount
create or replace function public.crm_census294() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('companies_with_settings', (select count(*) from public.crm_settings294), 'money_seen', (select coalesce(jsonb_object_agg(money_seen, n), '{}') from (select money_seen, count(*) n from public.crm_settings294 group by 1) z),
    'rate_days', (select count(*) from public.crm_rate_days294), 'last_rate_day', (select max(day) from public.crm_rate_days294), 'rates_verify', public.crm_rates_verify294() -> 'ok', 'stays', (select count(*) from public.crm_stays294),
    'open_deals_without_a_stay', (select count(*) from public.crm_deals d where d.org_id is not null and not exists (select 1 from public.crm_stays294 s where s.deal_id = d.id and s.to_at is null)),
    'lost_with_a_reason', (select count(*) from public.crm_lost294), 'health_days', (select count(*) from public.crm_health_days294), 'people', (select count(*) from public.crm_deal_people294), 'promises', (select count(*) from public.crm_deal_promises294), 'drift', (select count(*) from public.crm_drift294()))
$$;
create or replace function public.crm_ddl_guard294() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record; v text; pt text := '(crm_[a-z_]*294|(deny|empty|once|stay)294)';
begin
  if coalesce(current_setting('anexo.e294_install', true), '') = 'on' and pg_has_role(session_user, (select c.relowner from pg_class c where c.oid = 'public.crm_settings294'::regclass), 'MEMBER') then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ pt then raise exception 'E294 guard: % may not be dropped outside the E294 install', r.object_identity using errcode = 'P0E94'; end if;
    end loop;
    return;
  end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.object_identity ~ pt then raise exception 'E294 guard: % on % is allowed only during the E294 install', r.command_tag, r.object_identity using errcode = 'P0E94'; end if;
  end loop;
  if exists (select 1 from pg_event_trigger_ddl_commands() where command_tag in ('GRANT', 'ALTER TABLE', 'ALTER DEFAULT PRIVILEGES')) then
    -- walls and rights only, never a missing part or a data fact, so a later install is never blocked
    select string_agg(d.what, '; ') into v from public.crm_drift294() d where d.what ~ '(has |may run it|wall|deny rule|not forced|the trigger )';
    if v is not null then raise exception 'E294 guard: this statement would open a right or a wall (%); it is refused', left(v, 300) using errcode = 'P0E94'; end if;
  end if;
end $$;

-- 18) RIGHTS (after the last function) ----------------------------------------------------------------------------------------------------------------------------------------
do $p$ declare al text; dr text; tb text; ro text; begin
  select string_agg(p.oid::regprocedure::text, ', '), string_agg(p.oid::regprocedure::text, ', ') filter (where p.proname = any (public.crm_doors294())) into al, dr
    from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^crm_[a-z_]*294$';
  select string_agg('public.' || quote_ident(t), ', ') into tb from unnest(public.crm_tables294()) t;
  select 'public' || coalesce(', ' || string_agg(quote_ident(rolname), ', '), '') into ro from pg_roles where rolname in ('anon', 'authenticated', 'service_role');
  perform pg_temp.e294_ddl('revoke all on function ' || al || ' from ' || ro);
  perform pg_temp.e294_ddl('revoke all on table ' || tb || ' from ' || ro);
  if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e294_ddl('grant execute on function ' || dr || ' to service_role'); end if;
end $p$;

-- 19) THE OLDER TABLES, LAST, SO THEIR LOCK IS SHORT -----------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e294_open(p text) returns void language plpgsql as $h$ begin
  perform set_config('anexo.e291_install', p, false); perform set_config('anexo.e292_install', p, false); perform set_config('anexo.e293_install', p, false); perform set_config('anexo.e236_install', p, false); perform set_config('anexo.crm236_install', p, false);
end $h$;
do $d$ begin
  perform pg_temp.e294_open('on');
  if not exists (select 1 from pg_trigger where tgrelid = 'public.crm_deals'::regclass and tgname = 'stay294') then
    perform pg_temp.e294_ddl('create trigger stay294 after insert or update of stage, pipeline_id on public.crm_deals for each row execute function public.crm_stay294()'); end if;
  -- a rule that somebody switched off is switched on again by a second run
  if exists (select 1 from pg_trigger where tgrelid = 'public.crm_deals'::regclass and tgname = 'stay294' and tgenabled = 'D') then
    perform pg_temp.e294_ddl('alter table public.crm_deals enable trigger stay294'); end if;
  perform pg_temp.e294_open('');
  -- the last mail of a client is asked for each deal: without these every look at the board would read the whole mail table
  perform pg_temp.e294_ddl('create index if not exists ix294_mail_from on public.mail_messages (org_id, lower(from_address)) where direction = ''in''');
  -- the story of one deal, the last deals of one person and the deals of one client
  perform pg_temp.e294_open('on');
  perform pg_temp.e294_ddl('create index if not exists ix294_log_target on public.crm_sales_log291 (org_id, target, seq desc)');
  perform pg_temp.e294_ddl('create index if not exists ix294_log_actor on public.crm_sales_log291 (org_id, actor, at desc)');
  perform pg_temp.e294_ddl('create index if not exists ix294_deals_mail on public.crm_deals (org_id, lower(contact_email))');
  perform pg_temp.e294_ddl('create index if not exists ix294_quotes_deal on public.crm_quotes291 (deal_id) where deal_id is not null');
  perform pg_temp.e294_ddl('create index if not exists ix294_invoices_deal on public.crm_invoices291 (deal_id) where deal_id is not null');
  perform pg_temp.e294_ddl('create index if not exists ix294_reminders on public.crm_reminders292 (org_id, lower(who), due_at) where done_at is null');
  perform pg_temp.e294_open('');
  if (select data_type from information_schema.columns where table_schema = 'public' and table_name = 'mail_messages' and column_name = 'to_addresses') = 'ARRAY' then
    perform pg_temp.e294_ddl('create index if not exists ix294_mail_to on public.mail_messages using gin (to_addresses) where direction = ''out'''); end if;
  if (select data_type from information_schema.columns where table_schema = 'public' and table_name = 'mail_messages' and column_name = 'to_addrs') = 'ARRAY' then
    perform pg_temp.e294_ddl('create index if not exists ix294_mail_to2 on public.mail_messages using gin (to_addrs) where direction = ''out'''); end if;
end $d$;
-- deals from before this file: the last move in the sales record is a measured day, without one the last change is the only day known and it is marked as not measured
insert into public.crm_stays294 (org_id, deal_id, stage, from_at, measured)
  select d.org_id, d.id, d.stage, coalesce(l.at, d.updated_at, d.created_at), l.at is not null from public.crm_deals d
    left join lateral (select max(x.at) at from public.crm_sales_log291 x where x.org_id = d.org_id and x.target = d.id::text and x.kind = 'deal.move' and x.detail ->> 'now' = d.stage) l on true
   where d.org_id is not null and not exists (select 1 from public.crm_stays294 s where s.deal_id = d.id) on conflict do nothing;
insert into public.crm_rate_state294 (one) values (true) on conflict do nothing;

-- 20) THE GUARD ----------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $g$ begin
  if not exists (select 1 from pg_event_trigger where evtname = 'crm_ddl294') then create event trigger crm_ddl294 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION', 'ALTER DEFAULT PRIVILEGES') execute function public.crm_ddl_guard294(); end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'crm_drop294') then create event trigger crm_drop294 on sql_drop execute function public.crm_ddl_guard294(); end if;
  alter event trigger crm_ddl294 enable always; alter event trigger crm_drop294 enable always;
exception when insufficient_privilege then raise notice 'E294: this database does not let an install make an event rule; the drift list still names every open wall';
end $g$;

-- 21) SELFTEST (made-up companies, rolled back; the older doors are asked too, so the files are proven joined) ------------------------------------------------------------------------
create or replace function pg_temp.e294_ok(b boolean, what text) returns void language plpgsql as $t$ begin if b is not true then raise exception 'E294 selftest failed: %', what; end if; end $t$;
create or replace function pg_temp.e294_is(j jsonb, e text, what text) returns void language plpgsql as $t$ begin if j ->> 'error' is distinct from e then raise exception 'E294 selftest failed: % (got %)', what, left(j::text, 300); end if; end $t$;
create or replace function pg_temp.e294_no(stmt text, what text) returns void language plpgsql as $t$ begin begin execute stmt; exception when others then return; end; raise exception 'E294 selftest failed: % was not refused', what; end $t$;
do $s$
declare o uuid := gen_random_uuid(); o2 uuid := gen_random_uuid(); o3 uuid := gen_random_uuid(); u uuid := gen_random_uuid(); a uuid := gen_random_uuid(); v uuid := gen_random_uuid(); u2 uuid := gen_random_uuid();
  me text := 'owner294@example.test'; ad text := 'admin294@example.test'; se text := 'seller294@example.test'; cl text := 'client294@example.test'; r jsonb; t jsonb; d uuid; e uuid; w uuid; f record; n int; m bigint; dd date; per jsonb; ev uuid := gen_random_uuid();
begin
  perform pg_temp.e294_ok((select count(*) from public.crm_drift294()) = 0, 'a wall, a right or a part is open: ' || coalesce((select string_agg(what, '; ') from public.crm_drift294()), ''));
  perform pg_temp.e294_ok((select count(*) from public.crm_drift293()) = 0, 'E293 stands as it was: ' || coalesce((select string_agg(what, '; ') from public.crm_drift293()), ''));
  -- work days against a slow count, day by day, for every kind of week
  perform pg_temp.e294_ok(not exists (select 1 from (values ('{1,2,3,4,5}'::int[]), ('{7,1,2,3,4}'), ('{6}'), ('{1,2,3,4,5,6,7}')) k(d), generate_series(0, 24) i, generate_series(0, 24) j
      where public.crm_workdays_core294(date '2026-12-01' + i, date '2026-12-01' + i + j, k.d) <> (select count(*) from generate_series(1, j) g where extract(isodow from date '2026-12-01' + i + g)::int = any (k.d))), 'work days equal a slow count in 2500 cases');
  -- health: 64 cases, the score never rises when one more bad fact is there, the band follows the score, a healthy client has nothing to do
  perform pg_temp.e294_ok(not exists (select 1 from generate_series(0, 63) i, generate_series(0, 5) b, lateral public.crm_health_rule294(i & 1 > 0, i & 2 > 0, i & 4 > 0, i & 8 > 0, i & 16 > 0, i & 32 > 0) x,
      lateral (select i | (1 << b) k) q, lateral public.crm_health_rule294(k & 1 > 0, k & 2 > 0, k & 4 > 0, k & 8 > 0, k & 16 > 0, k & 32 > 0) y where y.score > x.score or x.score not between -10 and 100 or (cardinality(x.why) = 0) <> (x.todo = 'nothing_now')
      or x.band <> case when x.score >= 80 then 'healthy' when x.score >= 60 then 'stable' when x.score >= 35 then 'at_risk' else 'critical' end), 'health follows the facts in 384 cases');
  begin
    -- three companies: one with everything, one small, one more of the same owner
    insert into auth.users (id, email) values (u, me), (a, ad), (v, se), (u2, 'small294@example.test');
    insert into public.organisations (id, name, slug, domain, owner_id) values (o, 'E294 Group', 'e294-' || left(o::text, 8), 'e294-' || left(o::text, 8) || '.example', u), (o2, 'E294 Small', 'e294-' || left(o2::text, 8), 'e294-' || left(o2::text, 8) || '.example', u2), (o3, 'E294 Second', 'e294-' || left(o3::text, 8), 'e294-' || left(o3::text, 8) || '.example', u);
    insert into public.trial_accounts (user_id, plan) values (u, 'business_max'), (u2, 'business');
    insert into public.org_members (org_id, user_id, email, role, status) select x.* from (values (o, u, me, 'owner'::public.org_role, 'active'), (o, a, ad, 'admin', 'active'), (o, v, se, 'member', 'active'), (o2, u2, 'small294@example.test', 'owner', 'active'), (o3, u, me, 'owner', 'active')) x(o, u, m, r, s)
      where not exists (select 1 from public.org_members k where k.org_id = x.o and k.user_id = x.u);
    update public.org_members set role = 'owner', status = 'active' where (org_id, user_id) in ((o, u), (o2, u2), (o3, u));
    update public.org_members set created_at = now() - interval '9 days' where org_id = o; -- the first company is the one he works in
    perform pg_temp.e294_ok(public.crm_ctx236(u) ->> 'org_id' = o::text and public.crm_ctx236(u2) ->> 'org_id' = o2::text, 'the made-up people stand in their companies');
    -- settings: only a manager, money only the owner
    perform pg_temp.e294_is(public.crm_settings_save294(v, '{"quiet_days":5}'), 'managers_only', 'refused: a seller changes the settings');
    perform pg_temp.e294_is(public.crm_settings_save294(a, '{"money_seen":"nobody"}'), 'owner_only', 'refused: an admin decides who sees money');
    perform pg_temp.e294_ok(not (public.crm_settings_save294(u, '{"stage_days":0}') ->> 'ok')::boolean and not (public.crm_settings_save294(u, '{"zone":"Moon/Base"}') ->> 'ok')::boolean and not (public.crm_settings_save294(u, '{"work_days":[]}') ->> 'ok')::boolean, 'refused: a limit of zero, a zone that does not exist, a week without work');
    r := public.crm_settings_save294(a, '{"zone":"Asia/Karachi","stage_days":5,"quiet_days":3}');
      perform pg_temp.e294_ok((r ->> 'ok')::boolean and r ? 'line', 'an admin sets the zone and the limits, with a line in the record: ' || r::text);
    -- rates: a whole day, joined to the day before; a broken file is refused; a jump is left out
    dd := (select coalesce(max(day), current_date - 3) from public.crm_rate_days294); if dd > current_date then dd := current_date; end if;
    per := (select jsonb_object_agg(c.code, case c.code when 'USD' then '1.10' when 'GBP' then '0.85' when 'JPY' then '170' else '2.5' end) from (select code from public.crm_currencies293 where code <> 'EUR' order by (code in ('USD', 'GBP', 'JPY', 'CHF')) desc, code limit 30) c);
    perform pg_temp.e294_is(public.crm_rates_store294(jsonb_build_object('day', current_date + 1, 'per_eur', per || '{"USD":"900"}')), 'rates_not_possible', 'refused: a dollar of 900');
    perform pg_temp.e294_is(public.crm_rates_store294('{"day":"2020-01-01","per_eur":{"USD":"1.1"}}'), 'day_not_understood', 'refused: a day long ago');
    perform pg_temp.e294_is(public.crm_rates_store294(jsonb_build_object('day', current_date + 1, 'per_eur', '{"USD":"1.1","GBP":"0.85"}'::jsonb)), 'too_few_rates', 'refused: a file with two currencies');
    if not exists (select 1 from public.crm_rate_days294) then
      r := public.crm_rates_store294(jsonb_build_object('day', current_date, 'per_eur', per));
      perform pg_temp.e294_ok((r ->> 'stored')::boolean, 'a bank day is stored: ' || r::text);
      r := public.crm_rates_store294(jsonb_build_object('day', current_date, 'per_eur', per));
      perform pg_temp.e294_ok((r ->> 'same_day')::boolean, 'the same day twice is one day');
      perform pg_temp.e294_ok(not (public.crm_rates_due294(clock_timestamp() + interval '30 minutes') ->> 'ask')::boolean, 'on a holiday the bank is left alone');
      r := public.crm_rates_store294(jsonb_build_object('day', current_date + 1, 'per_eur', per || '{"JPY":"400"}'));
      perform pg_temp.e294_ok(r -> 'left_out' ? 'JPY', 'a jump is left out and named');
      perform pg_temp.e294_ok(abs((public.crm_fx_at294(o, 'GBP') ->> 'per_usd')::numeric - 0.85 / 1.10) < 0.000001 and public.crm_fx_at294(o, 'GBP') ->> 'from' = 'bank', 'the bank rate is used when the company wrote none');
      perform pg_temp.e294_ok((public.crm_rates_due294((current_date::timestamp + interval '12 hours') at time zone 'UTC') ->> 'ask')::boolean is false, 'the bank is not asked again when the day is there');
    end if;
    perform pg_temp.e294_ok((public.crm_rates_verify294() ->> 'ok')::boolean, 'every rate day verifies');
    perform pg_temp.e294_no('update public.crm_rate_days294 set how_many = 1', 'refused: a rate day is changed');
    perform pg_temp.e294_no('truncate public.crm_settings294', 'refused: the settings are emptied');
    r := public.crm_fx_set293(u, '{"currency":"GBP","per_usd":"0.5"}');
      perform pg_temp.e294_ok(not (r ->> 'ok')::boolean or public.crm_fx_at294(o, 'GBP') ->> 'from' = 'company', 'the company''s own rate comes first: ' || r::text);
    -- deals: the stay is written by the table itself
    insert into public.crm_deals (org_id, title, company, contact_email, value, currency, owner, stage) values (o, 'Roof', 'Client Ltd', cl, 1000, 'USD', se, 'new') returning id into d;
    insert into public.crm_deals (org_id, title, contact_email, value, currency, owner, stage) values (o, 'Hall', 'other294@example.test', 90000, 'USD', ad, 'proposal') returning id into e;
    perform pg_temp.e294_ok((select count(*) from public.crm_stays294 where deal_id in (d, e) and to_at is null and measured) = 2, 'each deal has one stay');
    select * into f from public.crm_deal_facts294(o, se, 'member', d);
      perform pg_temp.e294_ok(f.why = array['no_next_step'] and f.minor = 100000 and f.report_minor = 100000 and f.work_days = 0 and f.kind = 'open', 'the facts of a fresh deal: ' || to_jsonb(f)::text);
    update public.crm_stays294 set from_at = now() - interval '30 days' where deal_id = d;
    update public.crm_deals set created_at = now() - interval '30 days', next_step = 'Call him', next_step_due = current_date - 9 where id = d;
    insert into public.mail_threads (id, org_id, subject, from_address, folder, mailbox_address, last_message_at) values (ev, o, 'Roof price', cl, 'inbox', se, now() - interval '80 hours');
    insert into public.mail_messages (thread_id, org_id, direction, from_address, to_addresses, sent_at, created_at) values (ev, o, 'in', 'Client294@Example.test', array[se], now() - interval '80 hours', now() - interval '80 hours');
    select * into f from public.crm_deal_facts294(o, se, 'member', d);
    perform pg_temp.e294_ok(f.why @> array['answer_waits', 'too_long_in_stage', 'step_is_late'] and f.waits_hours between 79 and 81 and f.work_days between 20 and 23, 'an old deal says why it is amber: ' || to_jsonb(f)::text);
    r := public.crm_stalled294(u);
      perform pg_temp.e294_ok(jsonb_array_length(r -> 'deals') = 1 and r #>> '{deals,0,id}' = d::text, 'stalled names the one deal');
    r := public.crm_today294(v, 'Asia/Karachi');
      perform pg_temp.e294_ok((r #>> '{counts,step}')::int = 1 and (r #>> '{counts,answer}')::int = 1, 'today: his late step and the client who waits: ' || (r -> 'counts')::text);
    r := public.crm_today294(a);
      perform pg_temp.e294_ok(r #> '{counts,step}' is null, 'nobody gets the steps of a colleague');
    -- the move with its reason
    r := public.crm_move294(v, jsonb_build_object('id', d, 'was', 'new', 'now', 'lost', 'client_id', 'e294-lost-1'));
      perform pg_temp.e294_is(r, 'a_reason_is_needed', 'refused: lost without a reason');
      perform pg_temp.e294_ok(jsonb_array_length(r -> 'reasons') >= 5, 'the list of reasons is offered');
    perform pg_temp.e294_is(public.crm_move294(v, jsonb_build_object('id', d, 'was', 'new', 'now', 'lost', 'client_id', 'e294-lost-1', 'reason', 'other')), 'words_needed_for_another_reason', 'refused: another reason without words');
    perform pg_temp.e294_is(public.crm_move294(v, jsonb_build_object('id', d, 'was', 'new', 'now', 'lost', 'client_id', 'e294-lost-1', 'reason', 'made_up')), 'reason_not_known', 'refused: a reason that is not in the list');
    perform pg_temp.e294_is(public.crm_move294(v, jsonb_build_object('id', d, 'was', 'proposal', 'now', 'lost', 'client_id', 'e294-lost-1', 'reason', 'other', 'words', 'he moved away')), 'someone_changed_it', 'refused: the card was moved by somebody else');
    perform pg_temp.e294_ok((select stage from public.crm_deals where id = d) = 'new' and not exists (select 1 from public.crm_lost294 where deal_id = d), 'nothing moved and nothing was written after four refusals');
    r := public.crm_move294(v, jsonb_build_object('id', d, 'was', 'new', 'now', 'lost', 'client_id', 'e294-lost-1', 'reason', 'other', 'words', 'he moved away'));
      perform pg_temp.e294_ok((r ->> 'ok')::boolean and (select line = (r ->> 'line')::bigint from public.crm_lost294 where deal_id = d), 'lost with its reason and its line');
    perform pg_temp.e294_ok((public.crm_line_proof293(v, (r ->> 'line')::bigint) ->> 'ok')::boolean, 'the line can be worked out again');
    perform pg_temp.e294_ok((select count(*) = 2 and count(*) filter (where to_at is null) = 1 from public.crm_stays294 where deal_id = d), 'the old stay is closed, a new one runs');
    perform pg_temp.e294_ok((public.crm_move294(v, jsonb_build_object('id', d, 'was', 'new', 'now', 'lost', 'client_id', 'e294-lost-1', 'reason', 'other', 'words', 'he moved away')) ->> 'already')::boolean and (select count(*) from public.crm_lost294 where deal_id = d) = 1, 'the same move twice is one move');
    r := public.crm_lost_view294(u);
      perform pg_temp.e294_ok((r ->> 'lost')::int = 1 and r #>> '{reasons,0,key}' = 'other', 'why we lose is counted');
    r := public.crm_move294(v, jsonb_build_object('id', d, 'was', 'lost', 'now', 'new', 'client_id', 'e294-back-1'));
      perform pg_temp.e294_ok((r ->> 'ok')::boolean and not exists (select 1 from public.crm_lost294 where deal_id = d), 'an opened deal is no longer a lost one: ' || r::text);
    -- views: a seller never gets a number of a colleague
    r := public.crm_tiles294(v);
      perform pg_temp.e294_ok(r ->> 'view' = 'seller' and jsonb_array_length(r -> 'tiles') between 5 and 7 and (r #>> '{tiles,0,number}')::int = 1 and not r ? 'people' and r::text !~ ad, 'the seller sees his own deals: ' || r::text);
    perform pg_temp.e294_is(public.crm_tiles294(v, 'owner'), 'view_not_for_you', 'refused: a seller opens the view of the owner');
      perform pg_temp.e294_is(public.crm_tiles294(a, 'owner'), 'view_not_for_you', 'refused: an admin opens the view of the owner');
    r := public.crm_tiles294(u);
      perform pg_temp.e294_ok(r ->> 'view' = 'owner' and (r #>> '{tiles,0,number}')::int = 2 and (r #>> '{tiles,0,minor}')::bigint = 9100000 and r #>> '{biggest,0,id}' = e::text and jsonb_array_length(r -> 'tiles') between 5 and 7, 'the owner sees all: ' || left(r::text, 300));
    r := public.crm_tiles294(a);
      perform pg_temp.e294_ok(jsonb_array_length(r -> 'people') = 2, 'the manager sees each person');
    -- health
    r := public.crm_health294(u);
      perform pg_temp.e294_ok(exists (select 1 from jsonb_array_elements(r -> 'clients') x where x ->> 'email' = cl and x ->> 'todo' = 'write_back' and x -> 'why' ? 'answer_waits'), 'the client who waits: write back');
    r := public.crm_health294(v);
      perform pg_temp.e294_ok(jsonb_array_length(r -> 'clients') = 1, 'a seller sees his own clients');
    -- the room
    r := public.crm_room294(v, e);
      perform pg_temp.e294_ok((r ->> 'ok')::boolean and not (r ->> 'may_change')::boolean, 'a colleague may read the room and not write in it');
    perform pg_temp.e294_is(public.crm_person_save294(v, jsonb_build_object('deal', e, 'email', 'boss294@example.test', 'part', 'decides')), 'deal_of_another_person', 'refused: a person in the deal of a colleague');
    perform pg_temp.e294_is(public.crm_promise_save294(v, jsonb_build_object('deal', e, 'client_id', 'e294-prom-0', 'side', 'ours', 'words', 'a paper')), 'deal_of_another_person', 'refused: a promise in the deal of a colleague');
    r := public.crm_person_save294(v, jsonb_build_object('deal', d, 'email', 'Boss294@example.test', 'name', 'The boss', 'part', 'decides'));
      perform pg_temp.e294_ok((r ->> 'ok')::boolean and r ? 'line', 'who decides is written');
    r := public.crm_promise_save294(v, jsonb_build_object('deal', d, 'client_id', 'e294-prom-1', 'side', 'ours', 'words', 'We send the plan', 'due_on', (current_date - 3)::text));
      perform pg_temp.e294_ok((r ->> 'ok')::boolean, 'a promise is written');
    w := (r ->> 'id')::uuid;
    perform pg_temp.e294_ok((public.crm_promise_save294(v, jsonb_build_object('deal', d, 'client_id', 'e294-prom-1', 'side', 'ours', 'words', 'We send the plan')) ->> 'already')::boolean, 'the same promise twice is one promise');
    perform pg_temp.e294_is(public.crm_promise_save294(u2, jsonb_build_object('id', w, 'done', true)), 'not_in_this_package', 'refused: another company ticks off the promise');
    r := public.crm_room294(v, d);
      perform pg_temp.e294_ok(r #>> '{people,0,part}' = 'decides' and (r #>> '{promises,0,late}')::boolean and jsonb_array_length(r -> 'story') >= 5 and jsonb_array_length(r -> 'stays') = 3, 'the room tells the whole deal: ' || left(r::text, 300));
    perform pg_temp.e294_ok((public.crm_promise_save294(v, jsonb_build_object('id', w, 'done', 'true')) ->> 'ok')::boolean, 'a promise is kept');
    -- the owner hides the money: no door sends an amount any more
    r := public.crm_settings_save294(u, '{"money_seen":"managers"}');
      perform pg_temp.e294_ok((r ->> 'ok')::boolean, 'the owner decides');
    t := jsonb_build_array(public.crm_board294(v), public.crm_tiles294(v), public.crm_room294(v, d), public.crm_stalled294(v), public.crm_money_stands294(v), public.crm_lost_view294(v), public.crm_health294(v), public.crm_today294(v));
    perform pg_temp.e294_ok(t::text !~ '"(minor|report_minor|open_minor|won_minor|target_minor|open_minor|value)"' and t::text !~ '100000', 'a hidden amount is not sent by eight doors: ' || coalesce(substring(t::text from '.{60}"[a-z_]*minor".{40}'), ''));
    perform pg_temp.e294_ok((public.crm_tiles294(a) #> '{tiles,0}') ? 'minor' and (public.crm_screen294(a) ->> 'you_see_money')::boolean and not (public.crm_screen294(v) ->> 'you_see_money')::boolean, 'a manager still sees it');
    perform public.crm_settings_save294(u, '{"money_seen":"nobody"}');
      perform pg_temp.e294_ok(public.crm_tiles294(u) -> 'biggest' = '[]' and not (public.crm_tiles294(u) #> '{tiles,0}') ? 'minor' and public.crm_group294(u)::text !~ '"open_minor": 9', 'nobody means nobody');
    perform public.crm_settings_save294(u, '{"money_seen":"everyone"}');
    -- all companies of one owner
    insert into public.crm_deals (org_id, title, value, currency, owner, stage) values (o3, 'Second', 500, 'USD', me, 'new');
    r := public.crm_group294(u);
      perform pg_temp.e294_ok(jsonb_array_length(r -> 'companies') = 2 and (r ->> 'open_deals')::int = 3 and (r ->> 'open_minor')::bigint = 9150000, 'two companies in one view: ' || r::text);
    perform pg_temp.e294_is(public.crm_group294(a), 'owner_only', 'refused: an admin opens the view of all companies');
    -- the package: Business has today and the next step, nothing else, and is told where the rest is
    perform pg_temp.e294_ok((public.crm_today294(u2) ->> 'ok')::boolean and (public.crm_board294(u2) ->> 'ok')::boolean, 'Business has its two parts');
    select count(*) into n from (values (public.crm_stalled294(u2)), (public.crm_tiles294(u2)), (public.crm_health294(u2)), (public.crm_room294(u2, d)), (public.crm_group294(u2)), (public.crm_lost_view294(u2)), (public.crm_find294(u2, 'small')), (public.crm_next_meeting294(u2))) z(j) where z.j ->> 'error' = 'not_in_this_package' and z.j ? 'package';
      perform pg_temp.e294_ok(n = 8, 'refused in Business: eight parts of bigger packages');
    insert into public.crm_deals (org_id, title, value, currency, owner, stage, updated_at) values (o2, 'Small', 5, 'USD', 'small294@example.test', 'new', now()) returning id into w;
    update public.crm_stays294 set from_at = now() - interval '90 days' where deal_id = w;
    perform pg_temp.e294_ok(public.crm_board294(u2)::text !~ '(too_long|work_days|quiet)', 'Business gets no word of a part it does not have');
    perform pg_temp.e294_is(public.crm_move294(u2, jsonb_build_object('id', d, 'was', 'new', 'now', 'won', 'client_id', 'e294-steal1')), 'not_found', 'refused: a company moves the deal of another company');
    perform pg_temp.e294_ok((public.crm_move294(u2, jsonb_build_object('id', w, 'was', 'new', 'now', 'lost', 'client_id', 'e294-small1')) ->> 'ok')::boolean, 'Business may lose a deal without the reason part');
    -- the engine's daily round
    r := public.crm_health_store294(200);
      perform pg_temp.e294_ok((r ->> 'companies')::int >= 1 and exists (select 1 from public.crm_health_days294 where org_id = o and email = cl), 'the day of health is kept: ' || r::text);
    select count(*) into n from public.crm_health_days294; perform public.crm_health_store294(200);
      perform pg_temp.e294_ok(n = (select count(*) from public.crm_health_days294), 'the second round of a day adds nothing');
    -- the command bar forgives a wrong letter and shows nothing of another company; the next meeting knows the client's own time
    r := public.crm_find294(v, 'Haal');
      perform pg_temp.e294_ok((r ->> 'ok')::boolean, 'the command bar answers');
    r := public.crm_find294(v, 'client lt');
      perform pg_temp.e294_ok(r -> 'found' @> jsonb_build_array(jsonb_build_object('kind', 'deal', 'id', d)) and r -> 'found' @> '[{"kind":"client"}]', 'a deal and its client are found: ' || r::text);
    if exists (select 1 from pg_proc where proname = 'word_similarity') then
      r := public.crm_find294(v, 'cliant ltd');
      perform pg_temp.e294_ok(r -> 'found' @> jsonb_build_array(jsonb_build_object('id', d)), 'a wrong letter still finds it: ' || r::text); end if;
    r := public.crm_find294(v);
      perform pg_temp.e294_ok(r #>> '{recent,0,id}' = d::text, 'before typing: what he touched last');
    r := public.crm_find294(u, 'small');
      perform pg_temp.e294_ok(r -> 'found' = '[]', 'nothing of another company is found: ' || r::text);
    perform pg_temp.e294_is(public.crm_find294(v, repeat('a', 81)), 'words_too_long_or_not_readable', 'refused: a page of text in the command bar');
    perform pg_temp.e294_ok((public.crm_find294(v, '%'' or 1=1 --') ->> 'ok')::boolean and public.crm_find294(v, '%'' or 1=1 --') -> 'found' = '[]', 'refused: a database word typed into the command bar finds nothing');
    ev := gen_random_uuid();
    insert into public.calendar_events (id, org_id, created_by, title, starts_at, ends_at) values (ev, o, v, 'Roof talk', now() + interval '2 hours', now() + interval '3 hours');
    insert into public.calendar_attendees (event_id, address, timezone) values (ev, cl, 'America/New_York');
    r := public.crm_next_meeting294(v);
      perform pg_temp.e294_ok(r #>> '{next,id}' = ev::text and r #>> '{next,zone}' = 'America/New_York' and r #>> '{next,deal,id}' = d::text, 'the next meeting with the time of the client and its deal: ' || r::text);
    r := public.crm_next_meeting294(a);
      perform pg_temp.e294_ok(r -> 'next' = 'null', 'nobody sees the meeting of a colleague here');
    -- a weekly meeting keeps a client awake, an ended one does not
    update public.crm_deals set next_step = 'Call him', next_step_due = current_date + 9 where id = d;
    update public.crm_stays294 set from_at = now() - interval '30 days' where deal_id = d and to_at is null; delete from public.crm_deal_people294 where deal_id = d;
    update public.calendar_events set starts_at = now() - interval '60 days', ends_at = now() - interval '59 days', rrule = 'FREQ=WEEKLY;INTERVAL=1' where id = ev;
    select * into f from public.crm_deal_facts294(o, se, 'member', d);
      perform pg_temp.e294_ok(f.meets_at between now() and now() + interval '7 days' and not 'quiet' = any (f.why), 'a weekly meeting is a coming meeting: ' || to_jsonb(f)::text);
    update public.calendar_events set rrule = 'FREQ=WEEKLY;UNTIL=' || to_char(now() - interval '40 days', 'YYYYMMDD') where id = ev;
    select * into f from public.crm_deal_facts294(o, se, 'member', d);
      perform pg_temp.e294_ok(f.meets_at is null, 'a repeating meeting that ended is no coming meeting: ' || to_jsonb(f)::text);
    perform pg_temp.e294_ok((select x.next_ is null and x.was = now() - interval '10 days' from public.crm_repeat_near294(now() - interval '17 days', 'FREQ=WEEKLY;COUNT=2', '{}', now()) x)
      and (select x.next_ = now() + interval '1 day' from public.crm_repeat_near294(now() - interval '9 days', 'FREQ=DAILY;INTERVAL=2', '{}', now()) x)
      and (select x.next_ = now() + interval '11 days' from public.crm_repeat_near294(now() - interval '10 days', 'FREQ=WEEKLY', array[now() + interval '4 days'], now()) x)
      and not exists (select 1 from public.crm_repeat_near294(now(), 'NONSENSE=9', '{}', now())), 'count, every second day, a day taken out, and a rule nobody understands');
    -- an amount that was changed is not told by the story of the room when money is hidden
    perform public.crm_deal_change293(u, jsonb_build_object('id', d, 'field', 'value', 'was', '1000', 'now', '7654321', 'client_id', 'e294-value-1'));
    perform public.crm_settings_save294(u, '{"money_seen":"managers"}');
    t := jsonb_build_array(public.crm_room294(v, d)); perform pg_temp.e294_ok(t::text !~ '7654321' and public.crm_room294(u, d)::text ~ '7654321', 'the story hides a changed amount from a seller and shows it to the owner');
    perform public.crm_settings_save294(u, '{"money_seen":"everyone"}');
    -- settings sent twice are one change; a word with a hidden letter and a reserved word are refused
    perform pg_temp.e294_ok((public.crm_settings_save294(u, '{"limits":[{"stage":"new","days":4}],"reasons":[{"key":"price","words":"Too dear"}]}') ->> 'ok')::boolean, 'limits and reasons are saved');
    perform pg_temp.e294_ok((public.crm_settings_save294(u, '{"limits":[{"stage":"new","days":4}],"reasons":[{"key":"price","words":"Too dear"}]}') ->> 'same')::boolean, 'the same page sent again writes no line');
    perform pg_temp.e294_is(public.crm_settings_save294(u, '{"reasons":[{"key":"without","words":"No reason"}]}'), 'reason_not_understood', 'refused: a reason with the name of no reason');
    perform pg_temp.e294_is(public.crm_settings_save294(u, jsonb_build_object('reasons', jsonb_build_array(jsonb_build_object('key', 'nice', 'words', 'a' || chr(10) || 'b')))), 'reason_not_understood', 'refused: a hidden line break in a reason');
    perform pg_temp.e294_ok(public.crm_settings_save294(u, '{"limits":[{"stage":"new","days":"x9"}]}') ->> 'error' = 'limit_not_understood', 'refused: letters in the place of days');
    -- a deal goes and comes back with its days
    update public.crm_stays294 set from_at = now() - interval '20 days' where deal_id = e and to_at is null;
    update public.crm_deals set created_at = now() - interval '20 days' where id = e;
    r := public.crm_deal_delete293(u, e);
      perform pg_temp.e294_ok((r ->> 'ok')::boolean and not exists (select 1 from public.crm_stays294 where deal_id = e), 'a deleted deal takes its days with it: ' || r::text);
    r := public.crm_restore293(u, (select (x ->> 'id')::bigint from jsonb_array_elements(public.crm_bin_list293(u) -> 'items') x limit 1));
      perform pg_temp.e294_ok((r ->> 'ok')::boolean and exists (select 1 from public.crm_stays294 where deal_id = e and to_at is null and not measured), 'a deal that comes back says that its days are not measured: ' || r::text);
    perform pg_temp.e294_ok(exists (select 1 from public.crm_sales_log291 where org_id = o and kind = 'settings.crm') and exists (select 1 from public.crm_sales_log291 where org_id = o and kind = 'promise.kept'), 'settings and promises stand in the sales record');
    -- letters that try to become a command stay letters
    perform pg_temp.e294_ok(not (public.crm_settings_save294(u, '{"zone":"UTC''; drop table crm_deals; --"}') ->> 'ok')::boolean, 'refused: a command written into the time zone');
    perform pg_temp.e294_ok(not (public.crm_settings_save294(u, '{"money_seen":"EVERYONE OR 1=1"}') ->> 'ok')::boolean, 'refused: a command written into the money switch');
    -- a client role reaches nothing
    perform pg_temp.e294_no('set local role authenticated; select * from public.crm_settings294', 'refused: a browser role reads the settings');
      perform pg_temp.e294_no('set local role anon; select public.crm_board294(gen_random_uuid())', 'refused: a visitor asks for the board');
    raise exception 'E294_ROLLBACK' using errcode = 'P0R94';
  exception when sqlstate 'P0R94' then null; end;
end $s$;

-- 22) THE INSTALL LINE, ONCE FOR THESE WORDS, AND THE SWITCH OFF -------------------------------------------------------------------------------------------------------------------------
do $l$ begin
  if not exists (select 1 from public.org_system_ledger225 where kind = 'crmscreen.install') then
    perform public.org_ledger_append225('crmscreen.install', 'E294', jsonb_build_object('tables', cardinality(public.crm_tables294()), 'doors', cardinality(public.crm_doors294())));
  end if;
end $l$;
do $sw$ begin perform set_config('anexo.e294_install', '', false); end $sw$;
-- the guard itself is attacked once with the switch off; every one of these must be refused
do $a$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'crm_ddl294' and evtenabled = 'A') then
    perform pg_temp.e294_no('grant select on public.crm_settings294 to authenticated', 'refused: a browser right on the settings');
    perform pg_temp.e294_no('alter table public.crm_rate_days294 disable trigger once294', 'refused: the wall of the rate days is switched off');
    perform pg_temp.e294_no('grant execute on function public.crm_deal_facts294(uuid, text, text, uuid, boolean) to service_role', 'refused: an inner function becomes a door');
    perform pg_temp.e294_no('drop table public.crm_lost294', 'refused: the reasons are dropped');
    perform pg_temp.e294_no('alter function public.crm_sees_money294(uuid, text) reset all', 'refused: the search path of the money rule is opened');
    perform pg_temp.e294_no('create or replace function public.crm_sees_money294(p_org uuid, p_role text) returns boolean language sql stable as $x$ select true $x$', 'refused: the money rule is replaced by a yes');
    perform pg_temp.e294_no('drop trigger stay294 on public.crm_deals', 'refused: the days of a stage are no longer written');
    perform pg_temp.e294_no('alter table public.crm_settings294 no force row level security', 'refused: the row wall is lifted');
  end if;
  perform pg_temp.e294_ok((select count(*) from public.crm_drift294()) = 0 and (select count(*) from public.crm_drift293()) = 0, 'nothing is open at the end');
end $a$;
-- the last word on rights stands after everything that made or tried to make a function: nobody but the engine keeps a door
do $r$ declare p text; begin
  for p in select x.oid::regprocedure::text from pg_proc x where x.pronamespace = 'public'::regnamespace and x.proname ~ '^crm_[a-z_]*294$' order by 1 loop
    perform pg_temp.e294_ddl('revoke all on function ' || p || ' from public');
  end loop;
  perform pg_temp.e294_ok((select count(*) from public.crm_drift294()) = 0, 'nothing is open after the last word on rights');
end $r$;
do $z$ begin perform set_config('client_min_messages', 'notice', false); execute 'reset statement_timeout'; execute 'reset lock_timeout'; end $z$;
select 'E294 is installed: the CRM screen stands on facts' as result;
