
-- E295 FROM THE PRICE CARD TO A WORKING ACCOUNT: CREATE YOUR WORKSPACE, CHECKOUT, SIGN UP, WELCOME MAIL (awam, phase AW-SIGNUP-FLOW, order row 3c.3c)
--   list docs/claude/AW-CRM-SCREEN-FEATURE-CHECKLIST-31DEC.md SQ-295
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E295.sql
-- HIS WORD 31 Dec 2026 06:57 (written in order row 3c.3c): a price card goes to Create your workspace, then the checkout, after payment the sign up page, then a welcome mail from hello@anexomail.com.
-- HIS WORD 31 Dec 2026 07:59: "BILLING WALI JO BATYE THI US KI BHI SQL ALAG HI LIKHO E295 400+LINES AUR JODO OLD SQL BILLING WALAY PATTERN SE".
-- PLAIN FILE (docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md): pasted once, run once. A lock is asked for at most 2 seconds and asked again.
-- SCHEMA-FIRST: read before writing: billing_intents, billing_price_book, billing_state_log, entitlement_state, billing_paid_events250, billing_paid_ledger250, package_ladder290, crm_country_currency293,
--   trial_accounts, mail_accounts, org_system_ledger225.
-- E-SERIES-READ: E5 and E40 (price book, one price truth), E17 (workspace of a new account), E18 (sign-up gate), E23 (a paid plan makes the account active), E127 (countries), E225 (install line), E250 (a payment is
--   checked once and only once), E254 (billing heads), E256 (Business Max rhythm), E269 (rights after the last function), E290 (packages as data), E291, E292, E293 (countries), E294 (the CRM screen; same walls).
-- ADVANCE-RESEARCH: [AW-SIGNUP-FLOW] applied from Rule 52 reading of 31 Dec 2026: a visitor's key is kept only as its SHA-256 and SHA-512, a step can be asked again without a second effect, every step is a line of a chained
--   record, personal words of a visitor who never paid are taken out after thirty days.
-- WHAT WAS WRONG BEFORE THIS FILE (each one tried on a copy of the live shape on 1 Jan 2027):
--   1) a visitor paid, and because he had no account yet the switch-on failed: his payment stood as "stuck, confirm_failed 23502" and his plan was never given.
--   2) the door that joins a paid checkout to a new account called a function with arguments that do not exist, so it stopped with an error exactly when the checkout was paid.
--   3) the same door answered yes to an account that did not own the checkout.
--   4) nobody kept what the visitor had chosen, so after the payment he was asked everything again.
-- THE PAYMENT CHECKS OF E250 ARE NOT CHANGED: product, price, currency and amount are compared there as before. Nothing here calls the payment company and no door here can say that somebody paid.
-- Idempotent: safe to run twice.

do $sw$ begin
  perform set_config('anexo.e295_install', 'on', false);
  perform set_config('client_min_messages', 'warning', false);
  perform set_config('lock_timeout', '2s', false);
  perform set_config('statement_timeout', '15min', false);
end $sw$;

create or replace function pg_temp.e295_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 30 then
        raise exception 'E295 step refused: % -- because: % (sqlstate %)', left(p, 160), sqlerrm, sqlstate using errcode = sqlstate;
      end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$;

do $pre$ declare t text; begin
  if to_regclass('public.package_ladder290') is null then raise exception 'E295 comes after E290: E290 is not installed yet; nothing was changed'; end if;
  if to_regclass('public.crm_country_currency293') is null then raise exception 'E295 comes after E293: E293 is not installed yet; nothing was changed'; end if;
  if to_regclass('public.crm_settings294') is null then raise exception 'E295 comes after E294: E294 is not installed yet; nothing was changed'; end if;
  if to_regprocedure('public.billing_intent_confirm(uuid,text,text,numeric,text,text,text)') is null or to_regprocedure('public.billing_apply_entitlement(uuid,text,text,text,integer,uuid,text)') is null then
    raise exception 'E295: the billing doors are missing; nothing was changed'; end if;
  foreach t in array array['public.billing_intents', 'public.billing_price_book', 'public.billing_state_log', 'public.entitlement_state', 'public.billing_paid_events250', 'public.mail_accounts', 'public.org_system_ledger225'] loop
    if to_regclass(t) is null then raise exception 'E295: the table % is not in this database; nothing was changed', t; end if;
  end loop;
end $pre$;

-- 1) TABLES -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- one line for each visitor who starts; the key he carries is never written here, only its two hashes
create table if not exists public.signup_flows295 (
  id uuid primary key default gen_random_uuid(),
  key256 text not null unique check (key256 ~ '^[0-9a-f]{64}$'),
  key512 text not null check (key512 ~ '^[0-9a-f]{128}$'),
  plan text not null,
  cycle text not null check (cycle in ('monthly', 'yearly', 'quarterly', 'six_monthly')),
  product_key text not null,
  person text check (person is null or char_length(person) between 1 and 80),
  company text check (company is null or char_length(company) between 2 and 80),
  email text check (email is null or (char_length(email) <= 254 and email = lower(email))),
  email256 text not null check (email256 ~ '^[0-9a-f]{64}$'),
  country text check (country is null or country ~ '^[A-Z]{2}$'),
  zone text check (zone is null or char_length(zone) <= 64),
  intent_id uuid unique,
  user_id uuid,
  joined_at timestamptz,
  erased_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.signup_flows295 enable row level security;
create index if not exists ix295_flows_mail on public.signup_flows295 (email256, created_at desc);
create index if not exists ix295_flows_age on public.signup_flows295 (created_at) where joined_at is null and erased_at is null;
create index if not exists ix295_flows_user on public.signup_flows295 (user_id) where user_id is not null;

-- what happened, in a chain; never an address, a name or a key
create table if not exists public.signup_events295 (
  seq bigint primary key,
  flow uuid,
  kind text not null check (kind in ('opened', 'changed', 'checkout', 'joined', 'claimed', 'welcome.queued', 'welcome.sent', 'welcome.failed', 'sender', 'erased')),
  detail jsonb not null default '{}'::jsonb check (jsonb_typeof(detail) = 'object' and position('@' in detail::text) = 0 and octet_length(detail::text) <= 1000),
  at timestamptz not null,
  prev256 text not null,
  h256 text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512 text not null,
  h512 text not null check (h512 ~ '^[0-9a-f]{128}$')
);
alter table public.signup_events295 enable row level security;

-- the welcome mails; one for each account, whatever is asked twice
create table if not exists public.signup_welcomes295 (
  user_id uuid primary key,
  flow uuid,
  email text not null check (char_length(email) <= 254),
  person text,
  company text,
  plan text not null,
  state text not null default 'queued' check (state in ('queued', 'sent', 'failed')),
  tries int not null default 0 check (tries between 0 and 6),
  next_at timestamptz not null default now(),
  note text check (note is null or (char_length(note) <= 200 and position('@' in note) = 0)),
  sent_at timestamptz,
  created_at timestamptz not null default now()
);
alter table public.signup_welcomes295 enable row level security;
create index if not exists ix295_welcomes_due on public.signup_welcomes295 (next_at) where state = 'queued';

-- the sender of the welcome mail stands off until its mailbox really exists
create table if not exists public.signup_sender295 (
  one boolean primary key default true check (one),
  address text not null default 'hello@anexomail.com' check (address = 'hello@anexomail.com'),
  is_on boolean not null default false,
  updated_at timestamptz not null default now()
);
alter table public.signup_sender295 enable row level security;
insert into public.signup_sender295 (one) values (true) on conflict do nothing;

create or replace function public.signup_tables295() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['signup_flows295', 'signup_events295', 'signup_welcomes295', 'signup_sender295']
$$;

-- 2) WALLS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.signup_empty_wall295() returns trigger language plpgsql set search_path = pg_catalog as $$
begin raise exception 'E295 wall: % may not be emptied', tg_table_name using errcode = 'P0E95'; end $$;
-- the record only grows, and only through its own door
create or replace function public.signup_once_wall295() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  if tg_op <> 'INSERT' then raise exception 'E295 wall: a line of the record is never changed or taken away' using errcode = 'P0E95'; end if;
  if coalesce(current_setting('anexo.e295_door', true), '') <> 'event' then raise exception 'E295 wall: the record is written only by its own door' using errcode = 'P0E95'; end if;
  return new;
end $$;
do $w$ declare t text; c record; begin
  foreach t in array public.signup_tables295() loop
    if not exists (select 1 from pg_policy p where p.polrelid = to_regclass('public.' || t) and p.polname = 'deny295') then
      perform pg_temp.e295_ddl(format('create policy deny295 on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t)); end if;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'empty295') then
      perform pg_temp.e295_ddl(format('create trigger empty295 before truncate on public.%I for each statement execute function public.signup_empty_wall295()', t)); end if;
    if t = 'signup_events295' and not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'once295') then
      perform pg_temp.e295_ddl('create trigger once295 before insert or update or delete on public.signup_events295 for each row execute function public.signup_once_wall295()'); end if;
    for c in select g.tgname from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname in ('empty295', 'once295') and g.tgenabled <> 'A' loop
      perform pg_temp.e295_ddl(format('alter table public.%I enable always trigger %I', t, c.tgname)); end loop;
    if not (select relforcerowsecurity from pg_class where oid = to_regclass('public.' || t)) then
      perform pg_temp.e295_ddl(format('alter table public.%I force row level security', t)); end if;
  end loop;
end $w$;

-- 3) SMALL RULES -----------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.signup_no295(p text) returns jsonb language sql immutable set search_path = pg_catalog as $$ select jsonb_build_object('ok', false, 'error', p) $$;
-- words of a person: control letters and direction letters are taken out, spaces are joined; empty becomes null
create or replace function public.signup_clean295(p text) returns text language sql immutable set search_path = pg_catalog as $$
  select nullif(btrim(regexp_replace(regexp_replace(coalesce(p, ''), '[[:cntrl:]' || chr(8203) || '-' || chr(8207) || chr(8234) || '-' || chr(8238) || chr(8294) || '-' || chr(8297) || chr(65279) || ']', ' ', 'g'), '\s+', ' ', 'g')), '')
$$;
create or replace function public.signup_mail_ok295(p text) returns boolean language sql immutable set search_path = pg_catalog as $$
  select coalesce(p, '') ~ '^[a-z0-9.!#$%&''*+/=?^_{|}~-]{1,64}@[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)+$' and char_length(p) <= 254 and position('..' in p) = 0
$$;
create or replace function public.signup_event_text295(s bigint, f uuid, k text, d jsonb, a timestamptz) returns text language sql stable set search_path = pg_catalog as $$
  select concat_ws(E'\n', 'anexomail signup 295', s::text, coalesce(f::text, '-'), k, d::text, to_char(a at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'))
$$;
create or replace function public.signup_event295(f uuid, k text, d jsonb default '{}') returns bigint language plpgsql security definer set search_path = pg_catalog, public as $$
declare l record; s bigint; a timestamptz := date_trunc('milliseconds', clock_timestamp()); t text;
begin
  perform pg_advisory_xact_lock(hashtextextended('signup_events295', 0));
  select e.seq, e.h256, e.h512 into l from public.signup_events295 e order by e.seq desc limit 1;
  s := coalesce(l.seq, 0) + 1;
  t := public.signup_event_text295(s, f, k, d, a);
  perform set_config('anexo.e295_door', 'event', true);
  insert into public.signup_events295 (seq, flow, kind, detail, at, prev256, h256, prev512, h512)
  values (s, f, k, d, a, coalesce(l.h256, repeat('0', 64)), encode(sha256(convert_to(coalesce(l.h256, repeat('0', 64)) || E'\n' || t, 'UTF8')), 'hex'),
          coalesce(l.h512, repeat('0', 128)), encode(sha512(convert_to(coalesce(l.h512, repeat('0', 128)) || E'\n' || t, 'UTF8')), 'hex'));
  perform set_config('anexo.e295_door', '', true);
  return s;
end $$;
create or replace function public.signup_events_verify295() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', min(z.seq) filter (where z.bad) is null, 'lines', count(*), 'broken_at', min(z.seq) filter (where z.bad)) from (
    select e.seq, e.seq <> row_number() over w or e.prev256 <> coalesce(lag(e.h256) over w, repeat('0', 64)) or e.prev512 <> coalesce(lag(e.h512) over w, repeat('0', 128))
      or e.h256 <> encode(sha256(convert_to(e.prev256 || E'\n' || public.signup_event_text295(e.seq, e.flow, e.kind, e.detail, e.at), 'UTF8')), 'hex')
      or e.h512 <> encode(sha512(convert_to(e.prev512 || E'\n' || public.signup_event_text295(e.seq, e.flow, e.kind, e.detail, e.at), 'UTF8')), 'hex') bad
      from public.signup_events295 e window w as (order by e.seq)) z
$$;
-- where a visitor stands; "paid" is read from the payment itself and can never be written here
create or replace function public.signup_step295(f public.signup_flows295) returns text language sql stable security definer set search_path = pg_catalog, public as $$
  select case when f.joined_at is not null then 'joined' when i.state in ('paid', 'entitled') then 'paid' when i.state = 'stuck' then 'payment_being_checked'
              when f.erased_at is not null then 'over' when i.id is not null and i.state = 'open' and coalesce(i.expires_at, now()) > now() then 'checkout' else 'details' end
    from (select 1) o left join public.billing_intents i on i.id = f.intent_id
$$;

-- 4) THE DOORS OF THE VISITOR ------------------------------------------------------------------------------------------------------------------------------------------------------
-- the plans a visitor can choose, from the one price book and the package ladder of E290
create or replace function public.signup_plans295() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', true, 'plans', coalesce(jsonb_agg(jsonb_build_object('plan', l.plan, 'label', l.label, 'cycles', c.j) order by l.rank), '[]'))
    from public.package_ladder290 l
    cross join lateral (select jsonb_agg(jsonb_build_object('cycle', b.billing_cycle, 'pence', (b.amount_gbp * 100)::bigint, 'currency', 'GBP', 'product_key', b.product_key)
                               order by array_position(array['monthly', 'quarterly', 'six_monthly', 'yearly'], b.billing_cycle)) j
                          from public.billing_price_book b where b.kind = 'plan' and b.plan = l.plan and b.active and b.polar_listed) c
   where c.j is not null
$$;
create or replace function public.signup_read295(p jsonb) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare pl text := lower(coalesce(p ->> 'plan', '')); cy text := lower(coalesce(p ->> 'cycle', 'monthly')); co text := public.signup_clean295(p ->> 'company'); pe text := public.signup_clean295(p ->> 'person');
  em text := lower(btrim(coalesce(p ->> 'email', ''))); cc text := upper(nullif(btrim(coalesce(p ->> 'country', '')), '')); z text := nullif(btrim(coalesce(p ->> 'zone', '')), ''); k text;
begin
  select b.product_key into k from public.billing_price_book b where b.kind = 'plan' and b.plan = pl and b.billing_cycle = cy and b.active and b.polar_listed;
  if k is null then return public.signup_no295('this_plan_cannot_be_chosen'); end if;
  if pe is null or char_length(pe) > 80 then return public.signup_no295('your_name_is_needed'); end if;
  if co is null or char_length(co) not between 2 and 80 then return public.signup_no295('the_name_of_your_company_is_needed'); end if;
  if not public.signup_mail_ok295(em) then return public.signup_no295('a_working_email_address_is_needed'); end if;
  if em ~ '@anexomail\.com$' then return public.signup_no295('an_address_you_can_read_today_is_needed'); end if;
  if cc is not null and not exists (select 1 from public.crm_country_currency293 c where c.country = cc) then return public.signup_no295('choose_a_country_from_the_list'); end if;
  if z is not null and not exists (select 1 from pg_timezone_names n where n.name = z) then z := null; end if;
  return jsonb_build_object('ok', true, 'plan', pl, 'cycle', cy, 'product_key', k, 'person', pe, 'company', co, 'email', em, 'country', cc, 'zone', z);
end $$;
create or replace function public.signup_flow295(k256 text) returns public.signup_flows295 language sql stable security definer set search_path = pg_catalog, public as $$
  select f from public.signup_flows295 f where f.key256 = k256
$$;
-- Create your workspace: written once for one key; asked again it changes the words, until the checkout is paid
create or replace function public.signup_open295(k256 text, k512 text, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare f public.signup_flows295; r jsonb := public.signup_read295(coalesce(p, '{}')); m text; st text;
begin
  if coalesce(k256, '') !~ '^[0-9a-f]{64}$' or coalesce(k512, '') !~ '^[0-9a-f]{128}$' then return public.signup_no295('bad_key'); end if;
  if not (r ->> 'ok')::boolean then return r; end if;
  m := encode(sha256(convert_to(r ->> 'email', 'UTF8')), 'hex');
  perform pg_advisory_xact_lock(hashtextextended('signup295:' || m, 0));
  select * into f from public.signup_flows295 x where x.key256 = k256 for update;
  if f.id is null then
    if (select count(*) from public.signup_flows295 x where x.email256 = m and x.created_at > now() - interval '1 hour') >= 5 then return public.signup_no295('too_many_tries_please_wait'); end if;
    insert into public.signup_flows295 (key256, key512, plan, cycle, product_key, person, company, email, email256, country, zone)
    values (k256, k512, r ->> 'plan', r ->> 'cycle', r ->> 'product_key', r ->> 'person', r ->> 'company', r ->> 'email', m, r ->> 'country', r ->> 'zone') returning * into f;
    perform public.signup_event295(f.id, 'opened', jsonb_build_object('plan', f.plan, 'cycle', f.cycle, 'country', f.country));
  else
    if f.key512 <> k512 then return public.signup_no295('bad_key'); end if;
    st := public.signup_step295(f);
    if st not in ('details', 'checkout') then return public.signup_no295('this_step_is_over') || jsonb_build_object('step', st); end if;
    -- another plan needs another checkout: the old one is let go, never paid under a new name
    if (f.product_key, f.person, f.company, f.email, f.country, f.zone) is distinct from (r ->> 'product_key', r ->> 'person', r ->> 'company', r ->> 'email', r ->> 'country', r ->> 'zone') then
      update public.signup_flows295 set plan = r ->> 'plan', cycle = r ->> 'cycle', product_key = r ->> 'product_key', person = r ->> 'person', company = r ->> 'company', email = r ->> 'email', email256 = m,
             country = r ->> 'country', zone = r ->> 'zone', intent_id = case when f.product_key = r ->> 'product_key' then f.intent_id end, updated_at = now() where id = f.id returning * into f;
      perform public.signup_event295(f.id, 'changed', jsonb_build_object('plan', f.plan, 'cycle', f.cycle));
    end if;
  end if;
  return jsonb_build_object('ok', true, 'step', public.signup_step295(f), 'plan', f.plan, 'cycle', f.cycle, 'product_key', f.product_key);
end $$;
create or replace function public.signup_state295(k256 text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare f public.signup_flows295 := public.signup_flow295(k256);
begin
  if f.id is null then return public.signup_no295('not_found'); end if;
  return jsonb_strip_nulls(jsonb_build_object('ok', true, 'step', public.signup_step295(f), 'plan', f.plan, 'label', (select l.label from public.package_ladder290 l where l.plan = f.plan), 'cycle', f.cycle, 'product_key', f.product_key,
    'person', f.person, 'company', f.company, 'email', f.email, 'country', f.country, 'zone', f.zone, 'at', now()));
end $$;
-- the engine ties the checkout it has just opened to this visitor; the checkout must be a visitor's own, unpaid and of the same product
create or replace function public.signup_checkout295(k256 text, p_intent uuid) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare f public.signup_flows295; i public.billing_intents;
begin
  select * into f from public.signup_flows295 x where x.key256 = k256 for update;
  if f.id is null then return public.signup_no295('not_found'); end if;
  if f.intent_id = p_intent then return jsonb_build_object('ok', true, 'already', true); end if;
  if public.signup_step295(f) not in ('details', 'checkout') then return public.signup_no295('this_step_is_over'); end if;
  select * into i from public.billing_intents x where x.id = p_intent;
  if i.id is null or i.user_id is not null or i.kind <> 'plan' or i.state <> 'open' then return public.signup_no295('this_checkout_does_not_fit'); end if;
  if i.product_key is distinct from f.product_key then return public.signup_no295('this_checkout_is_for_another_plan'); end if;
  if exists (select 1 from public.signup_flows295 x where x.intent_id = p_intent) then return public.signup_no295('this_checkout_is_taken'); end if;
  update public.signup_flows295 set intent_id = p_intent, updated_at = now() where id = f.id;
  perform public.signup_event295(f.id, 'checkout', jsonb_build_object('plan', f.plan, 'cycle', f.cycle));
  return jsonb_build_object('ok', true, 'already', false);
end $$;

-- 5) A PAID CHECKOUT AND A NEW ACCOUNT BECOME ONE -----------------------------------------------------------------------------------------------------------------------------------
-- the one place that joins them; both roads (Create your workspace, and the older key of the checkout) come here
create or replace function public.signup_join_core295(p_intent uuid, p_user uuid, p_source text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare i public.billing_intents; e record;
begin
  if p_user is null or not exists (select 1 from auth.users u where u.id = p_user) then return public.signup_no295('sign_in_first'); end if;
  perform pg_advisory_xact_lock(hashtextextended('signup_user295:' || p_user::text, 0));
  select * into i from public.billing_intents x where x.id = p_intent for update;
  if i.id is null then return public.signup_no295('not_found'); end if;
  if i.user_id is not null and i.user_id <> p_user then return public.signup_no295('this_checkout_belongs_to_another_account'); end if;
  if i.state = 'entitled' then return jsonb_build_object('ok', true, 'already', true, 'state', 'entitled', 'plan', i.plan); end if;
  if i.state = 'paid' and i.kind = 'plan' then
    select s.plan, s.active_until into e from public.entitlement_state s where s.user_id = p_user;
    -- two paid plans on one account would hide one of them; a person looks at it, no plan is lost silently
    if e.plan is not null and coalesce(e.active_until, 'infinity') > now() then return public.signup_no295('this_account_has_a_plan_already'); end if;
  end if;
  update public.billing_intents set user_id = p_user, claimed_at = coalesce(claimed_at, now()), updated_at = now() where id = i.id;
  if i.state = 'paid' then
    perform public.billing_apply_entitlement(p_user, i.kind, i.plan, i.band, i.seats, i.id, p_source);
    update public.billing_intents set state = 'entitled', resolved_at = now(), next_sync_at = now() + interval '100 years', last_error = null, updated_at = now() where id = i.id;
    return jsonb_build_object('ok', true, 'already', false, 'state', 'entitled', 'plan', i.plan);
  end if;
  return jsonb_build_object('ok', true, 'already', false, 'state', i.state, 'plan', i.plan);
end $$;
create or replace function public.signup_join295(p_user uuid, k256 text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare f public.signup_flows295; r jsonb;
begin
  select * into f from public.signup_flows295 x where x.key256 = k256 for update;
  if f.id is null then return public.signup_no295('not_found'); end if;
  if f.user_id is not null and f.user_id is distinct from p_user then return public.signup_no295('this_checkout_belongs_to_another_account'); end if;
  if f.joined_at is not null then return jsonb_build_object('ok', true, 'already', true, 'plan', f.plan, 'company', f.company, 'person', f.person, 'country', f.country, 'zone', f.zone); end if;
  if public.signup_step295(f) <> 'paid' then return public.signup_no295('the_payment_is_not_here_yet') || jsonb_build_object('step', public.signup_step295(f)); end if;
  r := public.signup_join_core295(f.intent_id, p_user, 'signup');
  if not (r ->> 'ok')::boolean then return r; end if;
  update public.signup_flows295 set user_id = p_user, joined_at = now(), updated_at = now() where id = f.id;
  perform public.signup_event295(f.id, 'joined', jsonb_build_object('plan', f.plan));
  insert into public.signup_welcomes295 (user_id, flow, email, person, company, plan) values (p_user, f.id, f.email, f.person, f.company, f.plan) on conflict (user_id) do nothing;
  if found then perform public.signup_event295(f.id, 'welcome.queued', '{}'); end if;
  return jsonb_build_object('ok', true, 'already', false, 'plan', f.plan, 'company', f.company, 'person', f.person, 'country', f.country, 'zone', f.zone);
end $$;

-- the older key door, cured: the right account, the right arguments, and never a yes for a stranger
create or replace function public.billing_guest_intent_claim(p_token text, p_user uuid) returns uuid language plpgsql security definer set search_path = pg_catalog, public as $$
declare v uuid; r jsonb;
begin
  if coalesce(char_length(p_token), 0) < 32 then return null; end if;
  select i.id into v from public.billing_intents i where i.guest_token = p_token;
  if v is null then return null; end if;
  r := public.signup_join_core295(v, p_user, 'claim');
  if not (r ->> 'ok')::boolean then return null; end if;
  if not (coalesce(r ->> 'already', 'false'))::boolean then perform public.signup_event295(null, 'claimed', jsonb_build_object('state', r ->> 'state')); end if;
  return v;
end $$;

-- a checked payment of a visitor waits as "paid" until he signs up; before, the missing account made it "stuck". Only these lines are added to the live door, everything else of it stays as it is.
do $c$ declare b text; n text; pat text := '([ \t]*)perform[ \t]+public\.billing_apply_entitlement\([ \t]*r\.user_id[ \t]*,'; begin
  b := pg_get_functiondef('public.billing_intent_confirm(uuid,text,text,numeric,text,text,text)'::regprocedure);
  if position('E295 visitor' in b) = 0 then
    if (select count(*) from regexp_matches(b, pat, 'g')) <> 1 then raise exception 'E295: the live payment door has another shape than expected; nothing of it was changed'; end if;
    n := regexp_replace(b, pat, E'  -- E295 visitor: no account yet, the checked payment waits for the sign-up\n  if r.user_id is null then\n    update public.billing_intents set next_sync_at = now() + interval ''1 day'', updated_at = now() where id = r.id;\n    return query select r.id, ''paid''::text, false; return;\n  end if;\n\\&');
    if position(E'\r' in b) > 0 then n := replace(replace(n, E'\r\n', E'\n'), E'\r', ''); end if;
    perform pg_temp.e295_ddl(n);
  end if;
end $c$;

-- 6) THE WELCOME MAIL ---------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the sender can be switched on only when its mailbox stands in the mail list; until then every welcome waits and nothing is called sent
create or replace function public.signup_sender_set295(p_on boolean) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if p_on and not exists (select 1 from public.mail_accounts m where lower(m.address) = 'hello@anexomail.com') then return public.signup_no295('this_mailbox_does_not_exist_yet'); end if;
  update public.signup_sender295 set is_on = coalesce(p_on, false), updated_at = now() where is_on is distinct from coalesce(p_on, false);
  if found then perform public.signup_event295(null, 'sender', jsonb_build_object('on', coalesce(p_on, false))); end if;
  return jsonb_build_object('ok', true, 'on', coalesce(p_on, false));
end $$;
create or replace function public.signup_welcome_due295(p_limit int default 20) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare r jsonb;
begin
  if not exists (select 1 from public.signup_sender295 s join public.mail_accounts m on lower(m.address) = s.address where s.is_on) then return jsonb_build_object('ok', true, 'sender', false, 'due', '[]'::jsonb); end if;
  -- taken for ten minutes, so two workers never send the same mail
  with t as (select w.user_id from public.signup_welcomes295 w where w.state = 'queued' and w.next_at <= now() order by w.next_at limit least(greatest(coalesce(p_limit, 20), 1), 100) for update skip locked),
       u as (update public.signup_welcomes295 w set next_at = now() + interval '10 minutes', tries = w.tries + 1 from t where w.user_id = t.user_id returning w.*)
  select coalesce(jsonb_agg(jsonb_build_object('user_id', u.user_id, 'to', u.email, 'person', u.person, 'company', u.company, 'plan', u.plan, 'label', (select l.label from public.package_ladder290 l where l.plan = u.plan))), '[]') into r from u;
  return jsonb_build_object('ok', true, 'sender', true, 'from', 'hello@anexomail.com', 'due', r);
end $$;
create or replace function public.signup_welcome_mark295(p_user uuid, p_ok boolean, p_note text default null) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare w public.signup_welcomes295; st text;
begin
  select * into w from public.signup_welcomes295 x where x.user_id = p_user for update;
  if w.user_id is null then return public.signup_no295('not_found'); end if;
  if w.state = 'sent' then return jsonb_build_object('ok', true, 'already', true, 'state', 'sent'); end if;
  if w.tries = 0 then return public.signup_no295('nobody_took_this_mail'); end if;
  st := case when coalesce(p_ok, false) then 'sent' when w.tries >= 6 then 'failed' else 'queued' end;
  update public.signup_welcomes295 set state = st, sent_at = case when st = 'sent' then now() end, note = case when st <> 'sent' then left(replace(public.signup_clean295(p_note), '@', ' at '), 200) end,
         next_at = now() + make_interval(mins => 5 * (2 ^ w.tries)::int) where user_id = p_user;
  if st <> 'queued' then perform public.signup_event295(w.flow, 'welcome.' || st, jsonb_build_object('tries', w.tries)); end if;
  return jsonb_build_object('ok', true, 'already', false, 'state', st);
end $$;

-- 7) CLEANING, NUMBERS, DRIFT, GUARD -------------------------------------------------------------------------------------------------------------------------------------------------
-- a visitor who never paid is forgotten after thirty days: name, company and address go, the counted line stays; dry run first
create or replace function public.signup_sweep295(p_dry boolean default true) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare n int; f record;
begin
  select count(*) into n from public.signup_flows295 x where x.joined_at is null and x.erased_at is null and x.created_at < now() - interval '30 days' and public.signup_step295(x) in ('details', 'checkout');
  if not coalesce(p_dry, true) then
    for f in select x.id from public.signup_flows295 x where x.joined_at is null and x.erased_at is null and x.created_at < now() - interval '30 days' and public.signup_step295(x) in ('details', 'checkout') limit 500 for update skip locked loop
      update public.signup_flows295 set person = null, company = null, email = null, zone = null, erased_at = now(), updated_at = now() where id = f.id;
      perform public.signup_event295(f.id, 'erased', '{}');
    end loop;
  end if;
  return jsonb_build_object('ok', true, 'dry', coalesce(p_dry, true), 'flows', n);
end $$;
create or replace function public.signup_doors295() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['signup_plans295', 'signup_open295', 'signup_state295', 'signup_checkout295', 'signup_join295', 'signup_welcome_due295', 'signup_welcome_mark295', 'signup_sweep295', 'signup_events_verify295', 'signup_census295']
$$;
create or replace function public.signup_drift295() returns table (what text) language sql stable security definer set search_path = pg_catalog, public as $$
  select t || ': the table is missing' from unnest(public.signup_tables295()) t where to_regclass('public.' || t) is null
  union all select t || ': the row wall is not forced' from unnest(public.signup_tables295()) t join pg_class c on c.oid = to_regclass('public.' || t) where not (c.relrowsecurity and c.relforcerowsecurity)
  union all select t || ': the deny rule is missing' from unnest(public.signup_tables295()) t where not exists (select 1 from pg_policy p where p.polrelid = to_regclass('public.' || t) and p.polname = 'deny295' and not p.polpermissive)
  union all select t || ': the wall against emptying is off' from unnest(public.signup_tables295()) t where not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = 'empty295' and g.tgenabled = 'A')
  union all select 'signup_events295: the wall against changes is off' where not exists (select 1 from pg_trigger g where g.tgrelid = 'public.signup_events295'::regclass and g.tgname = 'once295' and g.tgenabled = 'A')
  union all select g.table_name || ': ' || g.grantee || ' has ' || g.privilege_type from information_schema.role_table_grants g where g.table_schema = 'public' and g.table_name = any (public.signup_tables295()) and g.grantee in ('PUBLIC', 'anon', 'authenticated', 'service_role')
  union all select p.proname || ': ' || r.rolname || ' may run it' from pg_proc p cross join pg_roles r where p.pronamespace = 'public'::regnamespace and (p.proname ~ '^signup_[a-z_]*295$' or p.proname = 'billing_guest_intent_claim') and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'EXECUTE')
  union all select p.proname || ': service_role may run it' from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^signup_[a-z_]*295$' and not (p.proname = any (public.signup_doors295())) and exists (select 1 from pg_roles where rolname = 'service_role') and has_function_privilege('service_role', p.oid, 'EXECUTE')
  union all select p.proname || ': the search path is open' from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^signup_[a-z_]*295$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) x where x like 'search_path=%')
  union all select d || ': the door is missing' from unnest(public.signup_doors295()) d where not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = d)
  union all select 'billing_intent_confirm: a visitor who pays would be stuck again' where position('E295 visitor' in (select prosrc from pg_proc where oid = 'public.billing_intent_confirm(uuid,text,text,numeric,text,text,text)'::regprocedure)) = 0
  union all select 'billing_guest_intent_claim: the older door is not the cured one' where position('signup_join_core295' in (select prosrc from pg_proc where oid = 'public.billing_guest_intent_claim(text,uuid)'::regprocedure)) = 0
  union all select 'signup_events295: the chain is broken at ' || (v ->> 'broken_at') from public.signup_events_verify295() v where not (v ->> 'ok')::boolean
$$;
-- numbers only, never a person, a company or an address
create or replace function public.signup_census295() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('flows', (select count(*) from public.signup_flows295), 'steps', (select coalesce(jsonb_object_agg(z.s, z.n), '{}') from (select public.signup_step295(f) s, count(*) n from public.signup_flows295 f group by 1) z),
    'welcomes', (select coalesce(jsonb_object_agg(z.state, z.n), '{}') from (select state, count(*) n from public.signup_welcomes295 group by 1) z), 'sender_on', (select is_on from public.signup_sender295),
    'visitors_paid_waiting', (select count(*) from public.billing_intents i where i.user_id is null and i.state = 'paid'), 'visitors_stuck', (select count(*) from public.billing_intents i where i.user_id is null and i.state = 'stuck'),
    'chain', public.signup_events_verify295() -> 'ok', 'drift', (select count(*) from public.signup_drift295()))
$$;
create or replace function public.signup_ddl_guard295() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record; v text; pt text := '(signup_[a-z_]*295|billing_guest_intent_claim|(deny|empty|once)295)';
begin
  if coalesce(current_setting('anexo.e295_install', true), '') = 'on' and pg_has_role(session_user, (select c.relowner from pg_class c where c.oid = 'public.signup_flows295'::regclass), 'MEMBER') then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ pt then raise exception 'E295 guard: % may not be dropped outside the E295 install', r.object_identity using errcode = 'P0E95'; end if;
    end loop;
    return;
  end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.object_identity ~ pt then raise exception 'E295 guard: % on % is allowed only during the E295 install', r.command_tag, r.object_identity using errcode = 'P0E95'; end if;
  end loop;
  if exists (select 1 from pg_event_trigger_ddl_commands() where command_tag in ('GRANT', 'ALTER TABLE', 'ALTER DEFAULT PRIVILEGES')) then
    select string_agg(d.what, '; ') into v from public.signup_drift295() d where d.what ~ '(has |may run it|wall|deny rule|not forced)';
    if v is not null then raise exception 'E295 guard: this statement would open a right or a wall (%); it is refused', left(v, 300) using errcode = 'P0E95'; end if;
  end if;
end $$;

-- 8) RIGHTS (after the last function) AND THE GUARD ------------------------------------------------------------------------------------------------------------------------------------
do $p$ declare p record; tb text; ro text; begin
  select string_agg('public.' || quote_ident(t), ', ') into tb from unnest(public.signup_tables295()) t;
  select 'public' || coalesce(', ' || string_agg(quote_ident(rolname), ', '), '') into ro from pg_roles where rolname in ('anon', 'authenticated', 'service_role');
  perform pg_temp.e295_ddl('revoke all on table ' || tb || ' from ' || ro);
  for p in select x.oid::regprocedure::text f, x.proname n from pg_proc x where x.pronamespace = 'public'::regnamespace and (x.proname ~ '^signup_[a-z_]*295$' or x.proname = 'billing_guest_intent_claim') order by 1 loop
    perform pg_temp.e295_ddl('revoke all on function ' || p.f || ' from ' || ro);
    if exists (select 1 from pg_roles where rolname = 'service_role') and (p.n = any (public.signup_doors295()) or p.n = 'billing_guest_intent_claim') then perform pg_temp.e295_ddl('grant execute on function ' || p.f || ' to service_role'); end if;
  end loop;
end $p$;
do $g$ begin
  if not exists (select 1 from pg_event_trigger where evtname = 'signup_ddl295') then create event trigger signup_ddl295 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION', 'ALTER DEFAULT PRIVILEGES') execute function public.signup_ddl_guard295(); end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'signup_drop295') then create event trigger signup_drop295 on sql_drop execute function public.signup_ddl_guard295(); end if;
  alter event trigger signup_ddl295 enable always; alter event trigger signup_drop295 enable always;
exception when insufficient_privilege then raise notice 'E295: this database does not let an install make an event rule; the drift list still names every open wall';
end $g$;

-- 9) SELFTEST (a made-up visitor pays through the real checks of E250 and signs up; all rolled back) --------------------------------------------------------------------------------------
create or replace function pg_temp.e295_ok(b boolean, what text) returns void language plpgsql as $t$ begin if b is not true then raise exception 'E295 selftest failed: %', what; end if; end $t$;
create or replace function pg_temp.e295_is(j jsonb, e text, what text) returns void language plpgsql as $t$ begin if j ->> 'error' is distinct from e then raise exception 'E295 selftest failed: % (got %)', what, left(j::text, 300); end if; end $t$;
create or replace function pg_temp.e295_no(stmt text, what text) returns void language plpgsql as $t$ begin begin execute stmt; exception when others then return; end; raise exception 'E295 selftest failed: % was not refused', what; end $t$;
create or replace function pg_temp.e295_pay(i uuid, e text, a bigint) returns jsonb language sql as $t$
  select public.billing_paid_confirm250('evt_e295_' || e, i, null, 'ord_e295_' || e, null, (select product_id from public.billing_intents where id = i), null, a, 'GBP', now(), 'paid', 'live', 'arrived_via_event', 'selftest')
$t$;
do $s$
declare u uuid := gen_random_uuid(); x uuid := gen_random_uuid(); o uuid := gen_random_uuid(); a text := repeat('a1', 32); b text := repeat('b2', 32); a5 text := repeat('a1', 64); b5 text := repeat('b2', 64); d jsonb; r jsonb; i uuid; j uuid; t text; pk text; amt numeric; n bigint;
begin
  perform pg_temp.e295_ok((select count(*) from public.signup_drift295()) = 0, 'a wall, a right or a part is open: ' || coalesce((select string_agg(what, '; ') from public.signup_drift295()), ''));
  perform pg_temp.e295_ok((select count(*) from public.crm_drift294()) = 0, 'E294 stands as it was');
  perform pg_temp.e295_ok(jsonb_array_length(public.signup_plans295() -> 'plans') = (select count(*) from public.package_ladder290), 'every package can be chosen: ' || (public.signup_plans295())::text);
  perform pg_temp.e295_ok(public.signup_mail_ok295('sara.khan+x@firma.co.uk') and not public.signup_mail_ok295('sara@firma') and not public.signup_mail_ok295('a b@firma.com') and not public.signup_mail_ok295('sara..k@firma.com') and not public.signup_mail_ok295('x@y.com,z@y.com'), 'an address is read strictly');
  perform pg_temp.e295_ok(public.signup_clean295('  Al' || chr(8238) || 'pha' || chr(10) || ' Ltd ') = 'Al pha Ltd' and public.signup_clean295(chr(8203)) is null, 'letters nobody sees are taken out');
  begin
    select b2.product_key, b2.amount_gbp into pk, amt from public.billing_price_book b2 where b2.kind = 'plan' and b2.plan = 'business' and b2.billing_cycle = 'monthly' and b2.active;
    d := '{"plan":"business","cycle":"monthly","person":"Sara Khan","company":"E295 Test Ltd","email":"Sara295@example.test","country":"pk","zone":"Asia/Karachi"}';
    -- refusals of the first step
    perform pg_temp.e295_is(public.signup_open295(a, a5, d || '{"plan":"gold"}'), 'this_plan_cannot_be_chosen', 'refused: a plan that does not exist');
    perform pg_temp.e295_is(public.signup_open295(a, a5, d || '{"cycle":"quarterly"}'), 'this_plan_cannot_be_chosen', 'refused: a rhythm this plan does not have');
    perform pg_temp.e295_is(public.signup_open295(a, a5, d || '{"email":"nobody"}'), 'a_working_email_address_is_needed', 'refused: no address');
    perform pg_temp.e295_is(public.signup_open295(a, a5, d || '{"email":"me@anexomail.com"}'), 'an_address_you_can_read_today_is_needed', 'refused: an address that does not exist yet');
    perform pg_temp.e295_is(public.signup_open295(a, a5, d || '{"company":"x"}'), 'the_name_of_your_company_is_needed', 'refused: no company');
    perform pg_temp.e295_is(public.signup_open295(a, a5, d || '{"country":"ZQ"}'), 'choose_a_country_from_the_list', 'refused: a country that does not exist');
    perform pg_temp.e295_is(public.signup_open295('short', a5, d), 'bad_key', 'refused: a key that is no key');
    -- the visitor starts, and starts again without a second line
    r := public.signup_open295(a, a5, d); perform pg_temp.e295_ok((r ->> 'ok')::boolean and r ->> 'step' = 'details' and r ->> 'product_key' = pk, 'he starts: ' || r::text);
    r := public.signup_open295(a, a5, d); perform pg_temp.e295_ok((select count(*) from public.signup_flows295 where key256 = a) = 1 and (select count(*) from public.signup_events295 where flow = (select id from public.signup_flows295 where key256 = a)) = 1, 'asked twice, written once');
    perform pg_temp.e295_is(public.signup_open295(a, b5, d), 'bad_key', 'refused: half of a key');
    perform pg_temp.e295_is(public.signup_state295(b), 'not_found', 'refused: a key nobody has');
    -- the checkout
    insert into auth.users (id, email) values (u, 'sara295@example.test'), (x, 'other295@example.test');
    select g.intent_id, g.guest_token into i, t from public.billing_guest_intent_open('plan', 'business', null, pk, 'prod_e295', 1, amt, 'GBP', 'sara295@example.test') g;
    select g.intent_id into j from public.billing_guest_intent_open('plan', 'pro', null, 'POLAR_PRODUCT_PLAN_PRO_MONTHLY', 'prod_e295p', 1, 105, 'GBP', null) g;
    perform pg_temp.e295_is(public.signup_checkout295(a, j), 'this_checkout_is_for_another_plan', 'refused: a cheaper checkout for a bigger plan');
    perform pg_temp.e295_is(public.signup_join295(u, a), 'the_payment_is_not_here_yet', 'refused: a plan without a payment');
    r := public.signup_checkout295(a, i); perform pg_temp.e295_ok((r ->> 'ok')::boolean and public.signup_state295(a) ->> 'step' = 'checkout', 'the checkout is tied to him: ' || r::text);
    perform public.signup_open295(b, b5, d || '{"email":"second295@example.test"}');
    perform pg_temp.e295_is(public.signup_checkout295(b, i), 'this_checkout_is_taken', 'refused: the checkout of another visitor');
    -- the payment goes through the real checks: a wrong amount never counts, the right one waits for the sign-up
    r := pg_temp.e295_pay(i, 'low', (amt * 100)::bigint - 1); perform pg_temp.e295_ok(r ->> 'state' = 'stuck' and public.signup_state295(a) ->> 'step' = 'payment_being_checked', 'refused: a penny less: ' || r::text);
    perform pg_temp.e295_is(public.signup_join295(u, a), 'the_payment_is_not_here_yet', 'refused: a payment that did not pass');
    r := pg_temp.e295_pay(i, 'ok', (amt * 100)::bigint); perform pg_temp.e295_ok(r ->> 'state' = 'paid' and (select state from public.billing_intents where id = i) = 'paid' and public.signup_state295(a) ->> 'step' = 'paid', 'a visitor who paid waits, he is not stuck: ' || r::text);
    r := pg_temp.e295_pay(i, 'ok', (amt * 100)::bigint); perform pg_temp.e295_ok((r ->> 'duplicate')::boolean, 'the same message twice changes nothing');
    perform pg_temp.e295_is(public.signup_open295(a, a5, d || '{"plan":"business_max"}'), 'this_step_is_over', 'refused: a bigger plan after the payment');
    -- he signs up
    perform pg_temp.e295_is(public.signup_join295(gen_random_uuid(), a), 'sign_in_first', 'refused: an account that does not exist');
    r := public.signup_join295(u, a);
    perform pg_temp.e295_ok((r ->> 'ok')::boolean and r ->> 'company' = 'E295 Test Ltd' and (select plan from public.entitlement_state where user_id = u) = 'business' and (select state = 'entitled' and user_id = u from public.billing_intents where id = i), 'paid and signed up: the plan is on: ' || r::text);
    perform pg_temp.e295_ok((select active_until between now() + interval '27 days' and now() + interval '32 days' from public.entitlement_state where user_id = u), 'the plan runs for the paid month');
    select revision into n from public.entitlement_state where user_id = u;
    r := public.signup_join295(u, a); perform pg_temp.e295_ok((r ->> 'already')::boolean and (select revision from public.entitlement_state where user_id = u) = n, 'asked twice, given once');
    perform pg_temp.e295_is(public.signup_join295(x, a), 'this_checkout_belongs_to_another_account', 'refused: another account takes his plan');
    perform pg_temp.e295_ok(public.billing_guest_intent_claim(t, x) is null, 'refused: another account with the older key');
    perform pg_temp.e295_ok(not exists (select 1 from public.entitlement_state where user_id = x), 'the stranger got nothing');
    perform pg_temp.e295_ok(public.billing_guest_intent_claim(t, u) = i, 'the older door says yes to the owner');
    perform pg_temp.e295_ok((select revision from public.entitlement_state where user_id = u) = n, 'and gives nothing twice');
    -- a second paid checkout never overwrites a running plan in silence; on a new account the older door now works
    r := pg_temp.e295_pay(j, 'pro', 10500); perform pg_temp.e295_ok(r ->> 'state' = 'paid', 'the second visitor paid: ' || r::text);
    perform pg_temp.e295_is(public.signup_join_core295(j, u, 'claim'), 'this_account_has_a_plan_already', 'refused: a second plan over a running one');
    perform pg_temp.e295_ok(public.billing_guest_intent_claim((select guest_token from public.billing_intents where id = j), x) = j, 'the older door takes the paid checkout');
    perform pg_temp.e295_ok((select plan from public.entitlement_state where user_id = x) = 'pro' and (select state from public.billing_intents where id = j) = 'entitled', 'the older door switches it on');
    -- the welcome: one, waiting for its sender
    perform pg_temp.e295_ok((select count(*) from public.signup_welcomes295 where user_id = u and state = 'queued') = 1, 'one welcome waits');
    delete from public.mail_accounts where lower(address) = 'hello@anexomail.com';
    perform pg_temp.e295_is(public.signup_sender_set295(true), 'this_mailbox_does_not_exist_yet', 'refused: a sender without a mailbox');
    perform pg_temp.e295_ok(public.signup_welcome_due295() -> 'due' = '[]' and public.signup_welcome_due295() ->> 'sender' = 'false', 'without a sender nothing leaves');
    perform pg_temp.e295_is(public.signup_welcome_mark295(u, true), 'nobody_took_this_mail', 'refused: a mail called sent that nobody took');
    insert into public.organisations (id, name, slug, owner_id) values (o, 'E295 Mail', 'e295-' || left(o::text, 8), x);
    insert into public.mail_accounts (id, org_id, address, kind, accepts_replies, auto_reply) values (gen_random_uuid(), o, 'hello@anexomail.com', 'personal', true, false);
    perform pg_temp.e295_ok((public.signup_sender_set295(true) ->> 'on')::boolean, 'with its mailbox the sender may be switched on');
    r := public.signup_welcome_due295();
    perform pg_temp.e295_ok(r #>> '{due,0,to}' = 'sara295@example.test' and r #>> '{due,0,label}' = 'Business' and public.signup_welcome_due295() -> 'due' = '[]', 'one worker takes it, a second one finds nothing: ' || r::text);
    r := public.signup_welcome_mark295(u, false, 'try again, box of sara@x.test is full');
    perform pg_temp.e295_ok(r ->> 'state' = 'queued' and (select position('@' in note) = 0 and next_at > now() from public.signup_welcomes295 where user_id = u), 'a mail that did not leave waits, its note carries no address');
    r := public.signup_welcome_mark295(u, true); perform pg_temp.e295_ok(r ->> 'state' = 'sent' and (public.signup_welcome_mark295(u, false) ->> 'already')::boolean, 'sent once, and it stays sent');
    -- forgotten after thirty days, but never somebody who paid
    update public.signup_flows295 set created_at = now() - interval '40 days' where key256 in (a, b);
    perform pg_temp.e295_ok((public.signup_sweep295() ->> 'flows')::int >= 1 and (select email is not null from public.signup_flows295 where key256 = b), 'a dry run only counts');
    perform public.signup_sweep295(false);
    perform pg_temp.e295_ok((select email is null and company is null and person is null from public.signup_flows295 where key256 = b) and (select email is not null from public.signup_flows295 where key256 = a), 'the visitor who never paid is forgotten, the customer is not');
    -- a flood from one address stops
    for n in 1..6 loop r := public.signup_open295(encode(sha256(convert_to('e295 flood ' || n, 'UTF8')), 'hex'), encode(sha512(convert_to('e295 flood ' || n, 'UTF8')), 'hex'), d || '{"email":"flood295@example.test"}'); end loop;
    perform pg_temp.e295_is(r, 'too_many_tries_please_wait', 'refused: the sixth start in one hour with one address');
    perform pg_temp.e295_ok(not (public.signup_open295(b, b5, d || '{"plan":"business'' or 1=1 --"}') ->> 'ok')::boolean, 'refused: a database word written into the plan');
    -- the record stands and cannot be bent
    perform pg_temp.e295_ok((public.signup_events_verify295() ->> 'ok')::boolean and not exists (select 1 from public.signup_events295 where detail::text ~* '(sara|khan|e295 test)'), 'the chain verifies and names nobody');
    perform pg_temp.e295_no('update public.signup_events295 set kind = ''joined''', 'refused: a line is changed');
    perform pg_temp.e295_no('delete from public.signup_events295', 'refused: a line is taken away');
    perform pg_temp.e295_no('insert into public.signup_events295 (seq, kind, at, prev256, h256, prev512, h512) values (999999, ''joined'', now(), ''0'', repeat(''0'', 64), ''0'', repeat(''0'', 128))', 'refused: a line written past its door');
    perform pg_temp.e295_no('set local session_replication_role = replica; delete from public.signup_events295', 'refused: the wall is walked around');
    perform pg_temp.e295_no('set local role anon; select * from public.signup_flows295', 'refused: a browser role reads the visitors');
    perform pg_temp.e295_no('set local role authenticated; select public.signup_join295(gen_random_uuid(), repeat(''a'', 64))', 'refused: a browser role joins a plan to an account');
    raise exception 'E295_ROLLBACK' using errcode = 'P0R95';
  exception when sqlstate 'P0R95' then null; end;
end $s$;

-- 10) THE INSTALL LINE AND THE SWITCH OFF ------------------------------------------------------------------------------------------------------------------------------------------------
do $l$ begin
  if not exists (select 1 from public.org_system_ledger225 where kind = 'signupflow.install') then
    perform public.org_ledger_append225('signupflow.install', 'E295', jsonb_build_object('tables', cardinality(public.signup_tables295()), 'doors', cardinality(public.signup_doors295())));
  end if;
end $l$;
do $sw$ begin perform set_config('anexo.e295_install', '', false); end $sw$;
-- the guard is attacked once with the switch off
do $a$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'signup_ddl295' and evtenabled = 'A') then
    perform pg_temp.e295_no('grant select on public.signup_flows295 to authenticated', 'refused: a browser right on the visitors');
    perform pg_temp.e295_no('grant execute on function public.signup_join_core295(uuid, uuid, text) to service_role', 'refused: the inner join becomes a door');
    perform pg_temp.e295_no('alter table public.signup_events295 disable trigger once295', 'refused: the wall of the record is switched off');
    perform pg_temp.e295_no('alter table public.signup_flows295 no force row level security', 'refused: the row wall is lifted');
    perform pg_temp.e295_no('drop table public.signup_welcomes295', 'refused: the welcomes are dropped');
  end if;
  perform pg_temp.e295_ok((select count(*) from public.signup_drift295()) = 0 and (select count(*) from public.crm_drift294()) = 0, 'nothing is open at the end');
end $a$;
-- the last word on rights stands after everything that made or tried to make a function: nobody but the engine keeps a door
do $r$ declare p text; begin
  perform set_config('anexo.e295_install', 'on', false);
  for p in select x.oid::regprocedure::text from pg_proc x where x.pronamespace = 'public'::regnamespace and (x.proname ~ '^signup_[a-z_]*295$' or x.proname = 'billing_guest_intent_claim') order by 1 loop
    perform pg_temp.e295_ddl('revoke all on function ' || p || ' from public');
  end loop;
  perform set_config('anexo.e295_install', '', false);
  perform pg_temp.e295_ok((select count(*) from public.signup_drift295()) = 0, 'nothing is open after the last word on rights');
end $r$;
do $z$ begin perform set_config('client_min_messages', 'notice', false); execute 'reset statement_timeout'; execute 'reset lock_timeout'; end $z$;
select 'E295 is installed: a visitor who pays gets his plan when he signs up' as result;
