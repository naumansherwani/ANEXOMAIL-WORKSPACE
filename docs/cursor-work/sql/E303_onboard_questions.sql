
-- E303 CREATE YOUR WORKSPACE ASKS TWO THINGS MORE: HIS OWN DOMAIN, AND HOW MANY PEOPLE (awam, every package, phase AW-ONBOARD, order row 3c.3d-8)
--   list docs/claude/AW-ONBOARD-FEATURE-CHECKLIST-01JAN.md OB-1 to OB-12
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E303.sql
-- HIS WORD 1 Jan 2027 11:59: "SCREEN SE JOD DO OLD SQL SE CONNECT KERO 400+LINES KI ADVANCE SQL LIKHO Apna Domain Hai Ya Nahi? ... Option A: I already have a domain ... Option B: Start with a temporary @anexomail.com address first ... GOOGLE WORKSPACE KE BABAR KAM SE KAM KERO".
-- PLAIN FILE (docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md): pasted once, run once. A lock is asked for at most 2 seconds and asked again.
-- SCHEMA-FIRST: read before writing: signup_flows295, signup_events295, signup_step295, package_ladder290, package_seat_cap, org_domains, organisations, org_members, org_domain_add, org_system_ledger225.
-- E-SERIES-READ: E15 (a domain is added and proved only there; this file never adds one), E201 and E290 (how many people a package holds: read from there, never typed here), E295 (the visit, its key of two hashes, its steps and the 30 days),
--   E297 (one person one account, asked before), E298 (the passkey before the payment), E225 (install line), E300 and E302 (no browser holds a door, the watch seals the doors anew after the install line)
-- ADVANCE-RESEARCH: [AW-ONBOARD] SaaSFrame, onboarding of 120 real products (few ask more than one question; an answer is picked, not typed; an explicit "later"; steps are shown); Userpilot, SaaS sign-up flow (an extra required field costs sign-ups, so both questions
--   may stay unanswered and the page says why it asks). Applied in parts 1, 2 and 3: no answer ever stops a payment.
-- THE OLD SQL IS NOT CHANGED: E295 keeps the visit, this file keeps the two answers beside it under the id of the visit and lets them go when the visit goes.
-- WHAT HIS WORD NAMED AND IS NOT HERE: a trial of three days. The way is pay first since 31 December (E295, his word), so no door and no word of this file promises a trial. Idempotent.

do $sw$ begin
  perform set_config('client_min_messages', 'warning', false);
  perform set_config('lock_timeout', '2s', false);
  perform set_config('statement_timeout', '5min', false);
  perform set_config('anexo.e303_install', 'on', false);
  if to_regprocedure('public.signup_step295(public.signup_flows295)') is null or to_regclass('public.package_seat_cap') is null or to_regclass('public.package_ladder290') is null or to_regclass('public.org_system_ledger225') is null then
    raise exception 'E303 comes after E290 and E295; nothing was changed';
  end if;
end $sw$;
create or replace function pg_temp.e303_ddl(p text) returns void language plpgsql as $h$
begin
  for i in 1..60 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 60 then raise exception 'E303 step refused: % -- because: %', left(p, 120), sqlerrm using errcode = sqlstate; end if;
      perform pg_sleep(0.3);
    end;
  end loop;
end $h$;

-- 1) WHAT IS KEPT: two answers beside a visit, and a chained record that carries no domain and no name ----------------------------------------------------------------------------------
select pg_temp.e303_ddl($d$ create table if not exists public.onboard_wishes303 (
  flow uuid primary key,
  way text not null check (way in ('own', 'later')),
  domain text check (domain is null or (char_length(domain) between 4 and 253 and domain = lower(domain))),
  people int check (people is null or people > 0),
  user_id uuid, moved_at timestamptz, used_at timestamptz,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  constraint onboard_wishes303_shape check (way = 'own' or domain is null)) $d$);
select pg_temp.e303_ddl('create unique index if not exists ix303_wish_user on public.onboard_wishes303 (user_id) where user_id is not null');
select pg_temp.e303_ddl($d$ create table if not exists public.onboard_events303 (
  seq bigint primary key check (seq > 0), flow uuid not null,
  kind text not null check (kind in ('answered', 'changed', 'moved', 'used', 'forgotten')),
  detail jsonb not null check (jsonb_typeof(detail) = 'object' and octet_length(detail::text) <= 300 and position('@' in detail::text) = 0 and position('.' in detail::text) = 0),
  at timestamptz not null, prev256 text not null, prev512 text not null,
  h256 text not null check (h256 ~ '^[0-9a-f]{64}$'), h512 text not null check (h512 ~ '^[0-9a-f]{128}$')) $d$);
do $r$ declare t text; begin
  foreach t in array array['onboard_wishes303', 'onboard_events303'] loop
    perform pg_temp.e303_ddl(format('alter table public.%I enable row level security', t));
    perform pg_temp.e303_ddl(format('alter table public.%I force row level security', t));
    if not exists (select 1 from pg_policy where polrelid = ('public.' || t)::regclass and polname = 'deny303') then
      perform pg_temp.e303_ddl(format('create policy deny303 on public.%I as restrictive to anon, authenticated using (false) with check (false)', t));
    end if;
  end loop;
end $r$;

select pg_temp.e303_ddl('create index if not exists ix303_event_flow on public.onboard_events303 (flow)');

-- 2) THE PURE RULES: no table is read, the same answer for the same question, so they can be tested to the end ------------------------------------------------------------------------------
-- a domain the way he may have written it: with https, with www, with a path, with an address in front. null = this is no domain.
select pg_temp.e303_ddl($d$
create or replace function public.onboard_domain303(p text) returns text language plpgsql immutable set search_path = pg_catalog as $f$
declare d text := lower(btrim(coalesce(p, '')));
begin
  if char_length(d) > 300 or d ~ '[[:cntrl:]]' then return null; end if;
  d := regexp_replace(d, '^[a-z][a-z0-9+.-]*://', '');
  d := regexp_replace(d, '[/?#:].*$', '');
  d := regexp_replace(d, '^[^@[:space:]]*@', '');
  d := regexp_replace(d, '^www\.', '');
  d := regexp_replace(d, '\.$', '');
  if char_length(d) between 4 and 253 and d ~ '^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+([a-z]{2,63}|xn--[a-z0-9-]{1,59})$' then return d; end if;
  return null;
end $f$ $d$);
-- an address at a public mail company is not a domain of his own; our own name is no customer's
select pg_temp.e303_ddl($d$
create or replace function public.onboard_not_his303(p text) returns text language sql immutable set search_path = pg_catalog as $f$
  select case
    when p = 'anexomail.com' or p like '%.anexomail.com' then 'this_is_our_own_name'
    when p = any (array['gmail.com', 'googlemail.com', 'outlook.com', 'hotmail.com', 'live.com', 'msn.com', 'yahoo.com', 'ymail.com', 'icloud.com', 'me.com', 'mac.com', 'aol.com', 'gmx.com', 'gmx.net', 'web.de',
                        'proton.me', 'protonmail.com', 'pm.me', 'tuta.com', 'tutanota.com', 'zoho.com', 'yandex.com', 'mail.com', 'mail.ru', 'qq.com', '163.com', '126.com', 'hey.com', 'fastmail.com'])
      or p ~ '^(yahoo|hotmail|live|outlook)\.[a-z.]{2,6}$' then 'this_is_a_public_mail_company'
    when p ~ '\.(test|example|invalid|localhost|local|internal|onion)$' or p = any (array['example.com', 'example.org', 'example.net', 'company.com', 'yourcompany.com']) then 'this_is_an_example'
  end $f$ $d$);
select pg_temp.e303_ddl($d$
create or replace function public.onboard_no303(p text) returns jsonb language sql immutable set search_path = pg_catalog as $f$ select jsonb_build_object('ok', false, 'error', p) $f$ $d$);

-- 3) HOW MANY PEOPLE: the steps are the steps of the packages themselves. Who changes a package (E201, E290) changes the question with it --------------------------------------------------
select pg_temp.e303_ddl($d$
create or replace function public.onboard_bands303() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce(jsonb_agg(jsonb_build_object('people', b.seat_cap, 'from', b.low, 'last', b.last, 'plan', b.plan, 'label', b.label) order by b.seat_cap), '[]'::jsonb)
  from (select c.seat_cap, c.plan, l.label, coalesce(lag(c.seat_cap) over w, 0) + 1 as low, lead(c.seat_cap) over w is null as last
          from public.package_seat_cap c join public.package_ladder290 l on l.plan = c.plan window w as (order by c.seat_cap)) b $f$ $d$);
-- the smallest package that holds his people; null = the one he chose holds them
select pg_temp.e303_ddl($d$
create or replace function public.onboard_fit303(p_plan text, p_people int) returns text language sql stable security definer set search_path = pg_catalog, public as $f$
  select case when p_people is null or p_people <= coalesce((select c.seat_cap from public.package_seat_cap c where c.plan = p_plan), 0) then null
              else (select c.plan from public.package_seat_cap c join public.package_ladder290 l on l.plan = c.plan where c.seat_cap >= p_people order by c.seat_cap limit 1) end $f$ $d$);

-- 4) THE RECORD: every line carries the one before it, in SHA-256 and in SHA-512 -----------------------------------------------------------------------------------------------------------
select pg_temp.e303_ddl($d$
create or replace function public.onboard_line303(s bigint, f uuid, k text, d jsonb, a timestamptz) returns text language sql stable set search_path = pg_catalog as $f$
  select concat_ws(E'\n', 'anexomail onboard 303', s::text, f::text, k, d::text, to_char(a at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')) $f$ $d$);
select pg_temp.e303_ddl($d$
create or replace function public.onboard_event303(f uuid, k text, d jsonb default '{}') returns bigint language plpgsql security definer set search_path = pg_catalog, public as $f$
declare l record; s bigint; a timestamptz := date_trunc('milliseconds', clock_timestamp()); t text;
begin
  perform pg_advisory_xact_lock(hashtextextended('onboard_events303', 0));
  select e.seq, e.h256, e.h512 into l from public.onboard_events303 e order by e.seq desc limit 1;
  s := coalesce(l.seq, 0) + 1;
  t := public.onboard_line303(s, f, k, d, a);
  perform set_config('anexo.e303_door', 'event', true);
  insert into public.onboard_events303 (seq, flow, kind, detail, at, prev256, prev512, h256, h512) values (s, f, k, d, a, coalesce(l.h256, repeat('0', 64)), coalesce(l.h512, repeat('0', 128)),
    encode(sha256(convert_to(coalesce(l.h256, repeat('0', 64)) || E'\n' || t, 'UTF8')), 'hex'), encode(sha512(convert_to(coalesce(l.h512, repeat('0', 128)) || E'\n' || t, 'UTF8')), 'hex'));
  perform set_config('anexo.e303_door', '', true);
  return s;
end $f$ $d$);
-- the wall of the record: one door writes a line, nobody changes or empties it. It stands for the owner too (ENABLE ALWAYS).
select pg_temp.e303_ddl($d$
create or replace function public.onboard_wall303() returns trigger language plpgsql set search_path = pg_catalog as $f$
begin
  if tg_op = 'INSERT' and coalesce(current_setting('anexo.e303_door', true), '') = 'event' then return new; end if;
  raise exception 'E303 wall: the record of the two questions is only added to, by its own door' using errcode = 'P0E03';
end $f$ $d$);
do $w$ begin
  if not exists (select 1 from pg_trigger where tgrelid = 'public.onboard_events303'::regclass and tgname = 'once303') then
    perform pg_temp.e303_ddl('create trigger once303 before insert or update or delete on public.onboard_events303 for each row execute function public.onboard_wall303()');
    perform pg_temp.e303_ddl('create trigger empty303 before truncate on public.onboard_events303 for each statement execute function public.onboard_wall303()');
  end if;
  perform pg_temp.e303_ddl('alter table public.onboard_events303 enable always trigger once303');
  perform pg_temp.e303_ddl('alter table public.onboard_events303 enable always trigger empty303');
end $w$;
-- the wall of the answers: once they stand on an account they never go to another one, a visit keeps its number, and no row is deleted or emptied away. It stands for the owner too.
select pg_temp.e303_ddl($d$
create or replace function public.onboard_hold303() returns trigger language plpgsql set search_path = pg_catalog as $f$
begin
  if tg_op = 'UPDATE' then
    if new.flow is distinct from old.flow or (old.user_id is not null and new.user_id is distinct from old.user_id) or (old.moved_at is not null and new.moved_at is distinct from old.moved_at)
       or (old.used_at is not null and new.domain is not null) or (old.moved_at is not null and new.domain is not null and new.domain is distinct from old.domain) then
      raise exception 'E303 wall: these answers belong to one visit and one account and stay there' using errcode = 'P0E03';
    end if;
    return new;
  end if;
  raise exception 'E303 wall: the answers are emptied by their own door and never deleted' using errcode = 'P0E03';
end $f$ $d$);
do $w$ begin
  if not exists (select 1 from pg_trigger where tgrelid = 'public.onboard_wishes303'::regclass and tgname = 'hold303') then
    perform pg_temp.e303_ddl('create trigger hold303 before update or delete on public.onboard_wishes303 for each row execute function public.onboard_hold303()');
    perform pg_temp.e303_ddl('create trigger stay303 before truncate on public.onboard_wishes303 for each statement execute function public.onboard_hold303()');
  end if;
  perform pg_temp.e303_ddl('alter table public.onboard_wishes303 enable always trigger hold303');
  perform pg_temp.e303_ddl('alter table public.onboard_wishes303 enable always trigger stay303');
end $w$;
select pg_temp.e303_ddl($d$
create or replace function public.onboard_verify303() returns text language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r record; n bigint := 0; p2 text := repeat('0', 64); p5 text := repeat('0', 128); t text;
begin
  for r in select * from public.onboard_events303 order by seq loop
    n := n + 1; t := public.onboard_line303(r.seq, r.flow, r.kind, r.detail, r.at);
    if r.seq <> n or r.prev256 <> p2 or r.prev512 <> p5 or r.h256 <> encode(sha256(convert_to(p2 || E'\n' || t, 'UTF8')), 'hex') or r.h512 <> encode(sha512(convert_to(p5 || E'\n' || t, 'UTF8')), 'hex') then return 'broken at line ' || n; end if;
    p2 := r.h256; p5 := r.h512;
  end loop;
  return 'ok';
end $f$ $d$);

-- 5) THE DOORS OF THE ENGINE ---------------------------------------------------------------------------------------------------------------------------------------------------------------
-- he answered (or changed his answer) before he paid. Nothing here can stop the payment: the engine calls it after the visit is kept.
select pg_temp.e303_ddl($d$
create or replace function public.onboard_keep303(k256 text, p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare f public.signup_flows295; w text := coalesce(p ->> 'way', 'later'); d text; n int; why text; o public.onboard_wishes303;
begin
  if coalesce(k256, '') !~ '^[0-9a-f]{64}$' then return public.onboard_no303('bad_key'); end if;
  if p is null or jsonb_typeof(p) <> 'object' or w not in ('own', 'later') then return public.onboard_no303('wrong_form'); end if;
  if w = 'own' then
    d := public.onboard_domain303(p ->> 'domain');
    if d is null then return public.onboard_no303('this_is_not_a_domain'); end if;
    why := public.onboard_not_his303(d);
    if why is not null then return public.onboard_no303(why); end if;
  end if;
  if coalesce(p ->> 'people', '') ~ '^[0-9]{1,9}$' then
    n := (p ->> 'people')::int;
    if not exists (select 1 from public.package_seat_cap c where c.seat_cap = n) then return public.onboard_no303('wrong_form'); end if;
  elsif coalesce(p ->> 'people', '') <> '' then return public.onboard_no303('wrong_form'); end if;
  select * into f from public.signup_flows295 x where x.key256 = k256 for update; -- the same row E295 locks: one visitor, one answer
  if f.id is null then return public.onboard_no303('not_found'); end if;
  if public.signup_step295(f) not in ('details', 'checkout') then return public.onboard_no303('this_step_is_over'); end if;
  select * into o from public.onboard_wishes303 x where x.flow = f.id;
  if o.flow is null then
    insert into public.onboard_wishes303 (flow, way, domain, people) values (f.id, w, d, n);
    perform public.onboard_event303(f.id, 'answered', jsonb_build_object('way', w, 'people', n));
  elsif (o.way, o.domain, o.people) is distinct from (w, d, n) then
    -- a person thinks it over a few times; a program that changes it for ever would only fill the record
    if (select count(*) from public.onboard_events303 e where e.flow = f.id) >= 25 then return public.onboard_no303('too_many_changes'); end if;
    update public.onboard_wishes303 set way = w, domain = d, people = n, updated_at = now() where flow = f.id;
    perform public.onboard_event303(f.id, 'changed', jsonb_build_object('way', w, 'people', n));
  end if;
  return jsonb_strip_nulls(jsonb_build_object('ok', true, 'way', w, 'domain', d, 'people', n, 'fits', public.onboard_fit303(f.plan, n)));
end $f$ $d$);
-- he comes back, or opens his private link on another device: his answers stand in the page again
select pg_temp.e303_ddl($d$
create or replace function public.onboard_read303(k256 text) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce((select jsonb_strip_nulls(jsonb_build_object('ok', true, 'way', w.way, 'domain', w.domain, 'people', w.people))
                     from public.signup_flows295 f join public.onboard_wishes303 w on w.flow = f.id where f.key256 = k256 and f.erased_at is null), jsonb_build_object('ok', true)) $f$ $d$);
-- the plan stands on his account: the answers go with it. Only the person E295 joined to this visit gets them.
select pg_temp.e303_ddl($d$
create or replace function public.onboard_move303(p_user uuid, k256 text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare f public.signup_flows295; w public.onboard_wishes303;
begin
  if p_user is null then return public.onboard_no303('wrong_form'); end if;
  select * into f from public.signup_flows295 x where x.key256 = k256;
  if f.id is null or f.joined_at is null or f.user_id is distinct from p_user then return public.onboard_no303('not_found'); end if;
  select * into w from public.onboard_wishes303 x where x.flow = f.id for update;
  if w.flow is null then return jsonb_build_object('ok', true); end if;
  if w.moved_at is null and not exists (select 1 from public.onboard_wishes303 x where x.user_id = p_user) then
    update public.onboard_wishes303 set user_id = p_user, moved_at = now(), updated_at = now() where flow = f.id;
    perform public.onboard_event303(f.id, 'moved', '{}');
  end if;
  return jsonb_strip_nulls(jsonb_build_object('ok', true, 'way', w.way, 'domain', w.domain, 'people', w.people));
end $f$ $d$);
-- what his first day still has to do: the page of his company asks it once he is signed in, on any device
select pg_temp.e303_ddl($d$
create or replace function public.onboard_next303(p_user uuid) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce((select jsonb_strip_nulls(jsonb_build_object('ok', true, 'way', w.way, 'domain', w.domain, 'people', w.people)) from public.onboard_wishes303 w where w.user_id = p_user and w.used_at is null), jsonb_build_object('ok', true)) $f$ $d$);
-- his company stands: the domain lives there now (E15), the copy here is emptied
select pg_temp.e303_ddl($d$
create or replace function public.onboard_used303(p_user uuid) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare x uuid;
begin
  update public.onboard_wishes303 set domain = null, used_at = now(), updated_at = now() where user_id = p_user and used_at is null returning flow into x;
  if x is not null then perform public.onboard_event303(x, 'used', '{}'); end if;
  return jsonb_build_object('ok', true, 'was_open', x is not null);
end $f$ $d$);
-- HIS FIRST DAY, read out of the real tables and never out of what he said: is there a passkey, does the company stand, how far is the domain, how many people are in or asked in
select pg_temp.e303_ddl($d$
create or replace function public.onboard_steps303(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare o uuid; nm text; d record; n int;
begin
  select m.org_id, g.name into o, nm from public.org_members m join public.organisations g on g.id = m.org_id
   where m.user_id = p_user and g.deleted_at is null and coalesce(m.status, 'active') = 'active' order by (g.owner_id = p_user) desc, m.created_at limit 1;
  select x.domain, x.status into d from public.org_domains x where x.org_id = o and x.status <> 'removed' order by (x.status = 'verified') desc, x.created_at limit 1;
  select count(*)::int into n from (select lower(m.email) from public.org_members m where m.org_id = o and m.user_id <> p_user and coalesce(m.status, 'active') = 'active'
                                    union select lower(i.email) from public.org_invitations i where i.org_id = o and i.status = 'pending' and i.expires_at > now()) z;
  return jsonb_strip_nulls(jsonb_build_object('ok', true, 'company', o is not null, 'name', nm, 'passkey', exists (select 1 from public.webauthn_credentials w where w.user_id = p_user),
    'domain', coalesce(d.status, 'none'), 'domain_name', d.domain, 'people', coalesce(n, 0) + 1));
end $f$ $d$);
-- once a day: a visit that E295 let go takes its answers with it; an answer nobody used in 30 days loses its domain
select pg_temp.e303_ddl($d$
create or replace function public.onboard_day303(p_dry boolean default false) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare r record; n int := 0;
begin
  for r in select w.flow from public.onboard_wishes303 w left join public.signup_flows295 f on f.id = w.flow
            where w.domain is not null and (f.id is null or f.erased_at is not null or w.updated_at < now() - interval '30 days') limit 500 loop
    n := n + 1;
    if not coalesce(p_dry, false) then
      update public.onboard_wishes303 set domain = null, used_at = coalesce(used_at, now()), updated_at = now() where flow = r.flow;
      perform public.onboard_event303(r.flow, 'forgotten', '{}');
    end if;
  end loop;
  return jsonb_build_object('ok', true, 'dry', coalesce(p_dry, false), 'forgotten', n);
end $f$ $d$);
-- numbers only, no name and no domain
select pg_temp.e303_ddl($d$
create or replace function public.onboard_numbers303() returns table (way text, people int, visits bigint, joined bigint) language sql stable security definer set search_path = pg_catalog, public as $f$
  select w.way, w.people, count(*), count(w.moved_at) from public.onboard_wishes303 w group by 1, 2 order by 1, 2 $f$ $d$);

-- what the engine must be allowed to ask so that a company can be made at all: a rule on the company tables that runs with the engine's own rights may ask another function; without this right
-- the customer who paid can not open his workspace. Read from the rules as they stand, so a later rule is found too (rules: E129, E240)
select pg_temp.e303_ddl($d$
create or replace function public.onboard_needs303() returns setof regprocedure language sql stable security definer set search_path = pg_catalog, public as $f$
  select distinct q.oid::regprocedure from pg_trigger t join pg_proc p on p.oid = t.tgfoid
    join pg_proc q on q.pronamespace = 'public'::regnamespace and q.prorettype <> 'trigger'::regtype and p.prosrc ~ ('\mpublic\.' || q.proname || '\s*\(')
   where not t.tgisinternal and not p.prosecdef and t.tgrelid in (select to_regclass('public.' || n) from unnest(array['organisations', 'org_members', 'account_organisations', 'account_org_members']) n)
$f$ $d$);

-- 6) THE LOOK: every row is a fault, no row is good ----------------------------------------------------------------------------------------------------------------------------------------
select pg_temp.e303_ddl($d$
create or replace function public.onboard_drift303() returns setof text language sql stable security definer set search_path = pg_catalog, public as $f$
  select 'a browser may run ' || p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^onboard_[a-z_]*303$' and (has_function_privilege('anon', p.oid, 'EXECUTE') or has_function_privilege('authenticated', p.oid, 'EXECUTE'))
  union all select 'a browser may read ' || c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname ~ '^onboard_[a-z]*303$' and c.relkind = 'r'
    and (has_table_privilege('anon', c.oid, 'SELECT,INSERT,UPDATE,DELETE') or has_table_privilege('authenticated', c.oid, 'SELECT,INSERT,UPDATE,DELETE'))
  union all select 'the engine may write past a door: ' || c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname ~ '^onboard_[a-z]*303$' and c.relkind = 'r' and has_table_privilege('service_role', c.oid, 'INSERT,UPDATE,DELETE,TRUNCATE')
  union all select 'row security is off: ' || c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname ~ '^onboard_[a-z]*303$' and c.relkind = 'r' and not (c.relrowsecurity and c.relforcerowsecurity)
  union all select 'a wall sleeps: ' || v.n from (values ('once303'), ('empty303')) v(n) where not exists (select 1 from pg_trigger t where t.tgrelid = 'public.onboard_events303'::regclass and t.tgname = v.n and t.tgenabled = 'A')
  union all select 'a wall of the answers sleeps: ' || v.n from (values ('hold303'), ('stay303')) v(n) where not exists (select 1 from pg_trigger t where t.tgrelid = 'public.onboard_wishes303'::regclass and t.tgname = v.n and t.tgenabled = 'A')
  union all select 'a company can not be made, the engine may not ask ' || n::text from public.onboard_needs303() n where not has_function_privilege('service_role', n, 'EXECUTE')
  union all select 'the guard against a drop sleeps' where not exists (select 1 from pg_event_trigger where evtname = 'onboard_drop303' and evtenabled = 'A')
  union all select 'the path is not pinned: ' || p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^onboard_[a-z_]*303$' and p.proconfig is null
  union all select 'the record is ' || public.onboard_verify303() where public.onboard_verify303() <> 'ok'
  union all select 'an answer without a visit still holds a domain' where exists (select 1 from public.onboard_wishes303 w left join public.signup_flows295 f on f.id = w.flow where f.id is null and w.domain is not null and w.updated_at < now() - interval '2 days')
  union all select 'a package has no step in the question' where (select count(*) from public.package_ladder290) <> jsonb_array_length(public.onboard_bands303()) $f$ $d$);

-- nobody drops a piece of this file by mistake: a drop is allowed only while this file itself runs, and only to the owner
select pg_temp.e303_ddl($d$
create or replace function public.onboard_guard303() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare r record;
begin
  if coalesce(current_setting('anexo.e303_install', true), '') = 'on' then return; end if;
  for r in select * from pg_event_trigger_dropped_objects() loop
    if r.object_identity ~ '(onboard_[a-z_]*303|(once|empty|deny|hold|stay)303)' and r.object_identity !~ '^pg_temp' then
      raise exception 'E303 guard: % may not be dropped outside the E303 install', r.object_identity using errcode = 'P0E03';
    end if;
  end loop;
end $f$ $d$);
do $e$ begin
  if not exists (select 1 from pg_event_trigger where evtname = 'onboard_drop303') then perform pg_temp.e303_ddl('create event trigger onboard_drop303 on sql_drop execute function public.onboard_guard303()'); end if;
  perform pg_temp.e303_ddl('alter event trigger onboard_drop303 enable always');
end $e$;

-- 7) RIGHTS: the engine gets its doors by name, nobody else gets any -----------------------------------------------------------------------------------------------------------------
do $g$ declare r record; begin
  for r in select p.oid::regprocedure::text as sig, p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^onboard_[a-z_]*303$' loop
    perform pg_temp.e303_ddl(format('revoke all on function %s from public, anon, authenticated, service_role', r.sig));
  end loop;
  for r in select p.oid::regprocedure::text as sig from pg_proc p where p.pronamespace = 'public'::regnamespace
            and p.proname in ('onboard_bands303', 'onboard_keep303', 'onboard_read303', 'onboard_move303', 'onboard_next303', 'onboard_steps303', 'onboard_used303', 'onboard_day303', 'onboard_numbers303', 'onboard_drift303') loop
    perform pg_temp.e303_ddl(format('grant execute on function %s to service_role', r.sig));
  end loop;
  for r in select n::text as sig from public.onboard_needs303() n where not has_function_privilege('service_role', n, 'EXECUTE') loop
    perform pg_temp.e303_ddl(format('grant execute on function %s to service_role', r.sig));
  end loop;
  perform pg_temp.e303_ddl('revoke all on table public.onboard_wishes303, public.onboard_events303 from public, anon, authenticated, service_role');
end $g$;

-- 8) THE TEST, with made-up visitors who are rolled back -----------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e303_ok(p boolean, w text) returns void language plpgsql as $$ begin if p is not true then raise exception 'E303 selftest failed: %', w; end if; end $$;
do $t$ declare r record; u uuid := gen_random_uuid(); k text := encode(sha256('e303 selftest one'), 'hex'); k2 text := encode(sha256('e303 selftest two'), 'hex'); a uuid; b uuid; co uuid := gen_random_uuid(); j jsonb; refused boolean; lines bigint := (select count(*) from public.onboard_events303); cap int;
begin
  for r in select * from (values ('acme.com', 'acme.com'), ('https://www.Acme.co.uk/shop?x=1', 'acme.co.uk'), ('Nauman@Acme.COM', 'acme.com'), (' acme.com. ', 'acme.com'), ('http://acme.com:8080', 'acme.com'), ('xn--mnchen-3ya.de', 'xn--mnchen-3ya.de'),
    ('mail.acme.com', 'mail.acme.com'), ('acme', null), ('', null), (null, null), ('acme..com', null), ('-acme.com', null), ('acme-.com', null), ('ac me.com', null), ('1.2.3.4', null), ('acme.c', null), ('acme_x.com', null), (repeat('a', 64) || '.com', null),
    ('a' || E'\n' || 'b.com', null), ('<b>acme.com</b>', null), (repeat('a.', 200) || 'com', null)) v(said, want) loop
    perform pg_temp.e303_ok(public.onboard_domain303(r.said) is not distinct from r.want, 'domain of ' || coalesce(left(r.said, 40), 'nothing') || ' gave ' || coalesce(public.onboard_domain303(r.said), 'nothing'));
  end loop;
  perform pg_temp.e303_ok(public.onboard_not_his303('gmail.com') = 'this_is_a_public_mail_company' and public.onboard_not_his303('yahoo.co.uk') = 'this_is_a_public_mail_company', 'an address at a public mail company is not his own domain');
  perform pg_temp.e303_ok(public.onboard_not_his303('x.anexomail.com') = 'this_is_our_own_name' and public.onboard_not_his303('notanexomail.com') is null, 'our own name is refused and only ours');
  perform pg_temp.e303_ok(public.onboard_not_his303('yahoo-shop.com') is null and public.onboard_not_his303('example.com') = 'this_is_an_example', 'a name that only looks like one is free');
  j := public.onboard_bands303();
  perform pg_temp.e303_ok(jsonb_array_length(j) = (select count(*) from public.package_ladder290) and (j -> 0 ->> 'from')::int = 1 and (j -> -1 ->> 'last')::boolean, 'the question has one step for each package');
  for r in select l.plan, c.seat_cap from public.package_ladder290 l join public.package_seat_cap c on c.plan = l.plan loop
    perform pg_temp.e303_ok(public.onboard_fit303(r.plan, r.seat_cap) is null, 'a package holds its own people: ' || r.plan);
    perform pg_temp.e303_ok(public.onboard_fit303('basic', r.seat_cap) is not distinct from nullif(r.plan, 'basic'), 'from Basic the fitting one is named: ' || r.plan);
  end loop;
  cap := (select seat_cap from public.package_seat_cap where plan = 'business');
  begin
    insert into public.signup_flows295 (key256, key512, plan, cycle, product_key, person, company, email, email256, country, zone)
      values (k, repeat('a', 128), 'basic', 'monthly', 'POLAR_PRODUCT_PLAN_BASIC_MONTHLY', 'E303 One', 'E303 Test', 'e303.one@example.invalid', encode(sha256('e303.one'), 'hex'), 'GB', 'Europe/London') returning id into a;
    insert into public.signup_flows295 (key256, key512, plan, cycle, product_key, person, company, email, email256, country, zone)
      values (k2, repeat('b', 128), 'basic', 'monthly', 'POLAR_PRODUCT_PLAN_BASIC_MONTHLY', 'E303 Two', 'E303 Test', 'e303.two@example.invalid', encode(sha256('e303.two'), 'hex'), 'GB', 'Europe/London') returning id into b;
    perform pg_temp.e303_ok(public.onboard_keep303(k, '{"way":"own"}') ->> 'error' = 'this_is_not_a_domain', 'REFUSED: own domain without one');
    perform pg_temp.e303_ok(public.onboard_keep303(k, '{"way":"own","domain":"me@gmail.com"}') ->> 'error' = 'this_is_a_public_mail_company', 'REFUSED: a public mail company');
    perform pg_temp.e303_ok(public.onboard_keep303(k, '{"way":"later","people":"7"}') ->> 'error' = 'wrong_form' and public.onboard_keep303(k, '{"way":"later","people":"1 or 1"}') ->> 'error' = 'wrong_form', 'REFUSED: a step that is none');
    perform pg_temp.e303_ok(public.onboard_keep303(repeat('0', 64), '{}') ->> 'error' = 'not_found' and public.onboard_keep303('x', '{}') ->> 'error' = 'bad_key' and public.onboard_keep303(k, '[]') ->> 'error' = 'wrong_form', 'REFUSED: a stranger, a broken key, a broken form');
    perform pg_temp.e303_ok(not exists (select 1 from public.onboard_wishes303 where flow in (a, b)), 'a refused answer leaves nothing');
    j := public.onboard_keep303(k, jsonb_build_object('way', 'own', 'domain', 'https://www.e303-acme.com/', 'people', cap));
    perform pg_temp.e303_ok((j ->> 'ok')::boolean and j ->> 'domain' = 'e303-acme.com' and j ->> 'fits' = 'business', 'his answer is kept and the fitting package is named');
    perform public.onboard_keep303(k, jsonb_build_object('way', 'own', 'domain', 'e303-acme.com', 'people', cap));
    perform pg_temp.e303_ok((select count(*) from public.onboard_events303 where flow = a) = 1, 'the same answer twice is one line');
    perform pg_temp.e303_ok(public.onboard_read303(k) ->> 'domain' = 'e303-acme.com' and public.onboard_read303(k2) = '{"ok":true}' and public.onboard_read303('x') = '{"ok":true}', 'his answers come back to him and to nobody else');
    perform pg_temp.e303_ok(public.onboard_move303(u, k) ->> 'error' = 'not_found', 'REFUSED: nothing moves before the payment made an account');
    update public.signup_flows295 set user_id = u, joined_at = now() where id = a;
    perform pg_temp.e303_ok(public.onboard_keep303(k, '{"way":"later"}') ->> 'error' = 'this_step_is_over', 'REFUSED: no change after the account stands');
    perform pg_temp.e303_ok(public.onboard_move303(gen_random_uuid(), k) ->> 'error' = 'not_found', 'REFUSED: another person gets nothing');
    perform pg_temp.e303_ok(public.onboard_move303(u, k) ->> 'domain' = 'e303-acme.com' and public.onboard_move303(u, k) ->> 'domain' = 'e303-acme.com', 'the answers go with him');
    perform pg_temp.e303_ok((select count(*) from public.onboard_events303 where flow = a and kind = 'moved') = 1, 'and only once');
    perform pg_temp.e303_ok(public.onboard_steps303(u) = '{"ok":true,"company":false,"passkey":false,"domain":"none","people":1}', 'without a company every step is open: ' || public.onboard_steps303(u)::text);
    perform pg_temp.e303_ok(public.onboard_next303(u) ->> 'domain' = 'e303-acme.com' and public.onboard_next303(gen_random_uuid()) = '{"ok":true}', 'his first day knows his domain');
    -- his company, its domain and an invitation, as the real doors would leave them: the first day reads the tables and not his words
    insert into auth.users (id, email, created_at, last_sign_in_at) values (u, 'e303.one@example.invalid', now(), now());
    insert into public.organisations (id, name, slug, owner_id) values (co, 'E303 Test', 'e303-' || left(co::text, 8), u);
    insert into public.entitlement_state (user_id, plan) values (u, 'business') on conflict (user_id) do update set plan = 'business', active_until = null; -- a made-up package, so the seat rule of E238 lets him ask somebody in
    insert into public.org_members (org_id, user_id, role, email, status) values (co, u, 'owner', 'e303.one@example.invalid', 'active') on conflict (org_id, user_id) do nothing;
    j := public.onboard_steps303(u);
    perform pg_temp.e303_ok((j ->> 'company')::boolean and j ->> 'name' = 'E303 Test' and j ->> 'domain' = 'none' and (j ->> 'people')::int = 1, 'his company stands, the domain is still open: ' || j::text);
    insert into public.org_domains (org_id, domain) values (co, 'e303-acme.com');
    insert into public.org_invitations (org_id, email, expires_at) values (co, 'e303.three@example.invalid', now() + interval '1 day'), (co, 'e303.old@example.invalid', now() - interval '1 day');
    j := public.onboard_steps303(u);
    perform pg_temp.e303_ok(j ->> 'domain' = 'pending' and j ->> 'domain_name' = 'e303-acme.com' and (j ->> 'people')::int = 2, 'a domain that waits is called waiting, an invitation that ran out is not counted: ' || j::text);
    update public.org_domains set status = 'verified', verified_at = now() where org_id = co;
    perform pg_temp.e303_ok(public.onboard_steps303(u) ->> 'domain' = 'verified', 'a proved domain is called proved');
    perform pg_temp.e303_ok(public.onboard_steps303(gen_random_uuid()) ->> 'domain' = 'none', 'a stranger sees no company');
    -- the mind of a thief who already holds the owner of the database
    for r in select unnest(array['update public.onboard_wishes303 set user_id = gen_random_uuid() where user_id = ' || quote_literal(u), 'update public.onboard_wishes303 set domain = ''thief.com'' where user_id = ' || quote_literal(u),
                                 'delete from public.onboard_wishes303', 'truncate public.onboard_wishes303', 'update public.onboard_wishes303 set flow = gen_random_uuid()']) as q loop
      refused := false; begin execute r.q; exception when sqlstate 'P0E03' then refused := true; end;
      perform pg_temp.e303_ok(refused, 'REFUSED: ' || r.q);
    end loop;
    perform public.onboard_used303(u);
    perform pg_temp.e303_ok(public.onboard_next303(u) = '{"ok":true}' and (select domain is null from public.onboard_wishes303 where flow = a), 'when his company stands the copy is emptied');
    for i in 1..60 loop j := public.onboard_keep303(k2, jsonb_build_object('way', 'own', 'domain', 'e303-two' || i || '.com')); end loop;
    perform pg_temp.e303_ok(j ->> 'error' = 'too_many_changes' and (select count(*) from public.onboard_events303 where flow = b) = 25, 'REFUSED: a program that changes its answer for ever');
    perform pg_temp.e303_ok(public.onboard_read303(k2) ->> 'domain' = 'e303-two25.com', 'and the last good answer stands');
    update public.signup_flows295 set erased_at = now() where id = b;
    perform pg_temp.e303_ok((public.onboard_day303(true) ->> 'forgotten')::int >= 1 and (select domain is not null from public.onboard_wishes303 where flow = b), 'a dry run changes nothing');
    perform public.onboard_day303(false);
    perform pg_temp.e303_ok((select domain is null from public.onboard_wishes303 where flow = b), 'a visit that is let go takes its domain with it');
    perform pg_temp.e303_ok(public.onboard_verify303() = 'ok' and not exists (select 1 from public.onboard_events303 where detail::text ~ 'e303-'), 'the record stands and carries no domain');
    for r in select unnest(array['update public.onboard_events303 set kind = ''used''', 'delete from public.onboard_events303', 'truncate public.onboard_events303']) as q loop
      refused := false; begin execute r.q; exception when sqlstate 'P0E03' then refused := true; end;
      perform pg_temp.e303_ok(refused, 'REFUSED: ' || r.q);
    end loop;
    -- the whole last step with the engine's own rights: a second person pays, signs up and presses Continue (only where the engine holds its tables, as on his database)
    if has_table_privilege('service_role', 'public.organisations', 'INSERT') and has_table_privilege('service_role', 'public.org_members', 'INSERT') then
      u := gen_random_uuid(); co := gen_random_uuid();
      insert into auth.users (id, email, created_at, last_sign_in_at) values (u, 'e303.two@example.invalid', now(), now());
      insert into public.entitlement_state (user_id, plan) values (u, 'basic') on conflict (user_id) do nothing;
      set local role service_role;
      insert into public.organisations (id, name, slug, owner_id, domain) values (co, 'E303 Two', 'e303-' || left(co::text, 8), u, 'e303-two-company.com');
      insert into public.org_members (org_id, user_id, role, status, email) values (co, u, 'owner', 'active', 'e303.two@example.invalid') on conflict (org_id, user_id) do nothing;
      reset role;
      perform pg_temp.e303_ok((public.onboard_steps303(u) ->> 'company')::boolean, 'the engine itself makes his company');
    end if;
    raise exception 'E303 roll back the made-up visitors';
  exception when raise_exception then if sqlerrm <> 'E303 roll back the made-up visitors' then raise; end if;
  end;
  perform pg_temp.e303_ok((select count(*) from public.onboard_events303) = lines and not exists (select 1 from public.signup_flows295 where email like 'e303.%') and not exists (select 1 from public.organisations where id = co), 'nothing of the test is left');
  refused := false;
  begin
    perform set_config('anexo.e303_install', '', true);
    execute 'drop function public.onboard_numbers303()';
  exception when sqlstate 'P0E03' then refused := true; end;
  perform pg_temp.e303_ok(refused, 'REFUSED: a drop outside this file');
  refused := false; begin set local role authenticated; perform public.onboard_next303(u); exception when insufficient_privilege then refused := true; end; reset role;
  perform pg_temp.e303_ok(refused, 'REFUSED: a browser asks the door');
  refused := false; begin set local role service_role; insert into public.onboard_wishes303 (flow, way) values (gen_random_uuid(), 'later'); exception when insufficient_privilege then refused := true; end; reset role;
  perform pg_temp.e303_ok(refused, 'REFUSED: the engine writes past its door');
  perform pg_temp.e303_ok(not exists (select 1 from public.onboard_drift303()), 'drift is empty: ' || coalesce((select string_agg(d, '; ') from public.onboard_drift303() d), ''));
end $t$;

-- the hash is taken without the line ends of the database editor (\r); the watch of E302 seals the doors anew after this line
do $line$ declare t text := (select string_agg(replace(p.prosrc, E'\r', ''), E'\n' order by p.proname) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^onboard_[a-z_]*303$'); h text := encode(sha256(convert_to(t, 'UTF8')), 'hex'); h5 text := encode(sha512(convert_to(t, 'UTF8')), 'hex');
begin
  if not exists (select 1 from public.org_system_ledger225 where kind = 'onboard.install' and payload ->> 'sha256' = h) then
    perform public.org_ledger_append225('onboard.install', 'E303', jsonb_build_object('sha256', h, 'sha512', h5));
  end if;
  perform set_config('anexo.e303_install', '', false);
end $line$;
select 'E303 installed' as done, jsonb_array_length(public.onboard_bands303()) as steps_of_people, (select count(*) from public.onboard_drift303()) as drift;
