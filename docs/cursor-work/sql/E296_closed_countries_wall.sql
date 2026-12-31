
-- E296 THE CLOSED COUNTRIES: ONE LIST IN THE DATABASE, A WALL ON EVERY PLACE THAT TAKES A COUNTRY, AN ANSWER FOR EVERY ACCOUNT (awam, phase AW-CLOSED-COUNTRIES, order row 3c.3d-1)
--   list docs/claude/AW-CLOSED-COUNTRIES-FEATURE-CHECKLIST-01JAN.md CC-1 to CC-16
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E296.sql
-- HIS WORD 1 Jan 2027 01:47: "YEH COUNTRIES KO ROOT SE BANNED RAHY GI IN KE SAATH ANEXOMAIL KE PLATFORM PE KOI BUSINESS NAHI HOGA".
-- HIS WORD 1 Jan 2027 02:24: "IN BAANED COUNTRIES HARDEST BANNED LAGAO, IP blocking ke saath account-level country eligibility bhi implement karo".
-- THE LIST IS HIS LIST OF 2 AND 7 NOV 2026 (banned-countries/banned.json): Afghanistan, Israel, North Korea, Syria. Palestine is NOT on it.
-- PLAIN FILE (docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md): pasted once, run once. A lock is asked for at most 2 seconds and asked again.
-- SCHEMA-FIRST: read before writing: account_profiles, account_phones, billing_tax_profiles, billing_intents, org_policies, org_domains, organisations, signup_flows295, org_system_ledger225.
-- E-SERIES-READ: E127 (country and numbers of an account: it checks the shape, never the list), E146 (the founder's own list; it is his and is not read here), E225 (install line), E243 (domains of a company),
--   E250 (a payment is checked once), E269 (rights after the last function), E293 (countries and currencies), E294, E295 (card to account; same walls and record).
-- ADVANCE-RESEARCH: [AW-CLOSED-COUNTRIES] read 1 Jan 2027 and applied here: OFAC FAQ 73 (an address of the internet alone never answers the question, the customer himself must be known), Radar on sanctions geolocation
--   (ask at sign-up, at every sign-in and before every payment, and keep the result), the SAP settlement (accounts that already exist are looked at too, not only new ones).
-- WHAT WAS WRONG BEFORE THIS FILE:
--   1) the engine refused a closed country at two doors; the database took it from any other door, and a browser could write it into its own tax profile.
--   2) an account that already stood on a closed country could go on signing in and paying.
--   3) a company could come in with an internet name of a closed country (.il, .sy, .kp, .af) without a word.
-- Nothing is deleted: an account of a closed country keeps its data, it can not sign in or pay. Idempotent: safe to run twice.

do $sw$ begin
  perform set_config('anexo.e296_install', 'on', false);
  perform set_config('client_min_messages', 'warning', false);
  perform set_config('lock_timeout', '2s', false);
  perform set_config('statement_timeout', '15min', false);
end $sw$;

create or replace function pg_temp.e296_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 30 then
        raise exception 'E296 step refused: % -- because: % (sqlstate %)', left(p, 160), sqlerrm, sqlstate using errcode = sqlstate;
      end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$;

do $pre$ declare t text; begin
  if to_regclass('public.signup_flows295') is null then raise exception 'E296 comes after E295: E295 is not installed yet; nothing was changed'; end if;
  foreach t in array array['public.account_profiles', 'public.account_phones', 'public.billing_tax_profiles', 'public.billing_intents', 'public.organisations', 'public.org_system_ledger225'] loop
    if to_regclass(t) is null then raise exception 'E296: the table % is not in this database; nothing was changed', t; end if;
  end loop;
end $pre$;

-- 1) TABLES -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the one list; it can only grow, and every line is chained to the line before
create table if not exists public.closed_countries296 (
  iso2 text primary key check (iso2 ~ '^[A-Z]{2}$' and iso2 <> 'PS'),
  seq int not null unique check (seq > 0),
  names text[] not null check (cardinality(names) between 1 and 12),
  dial text not null check (dial ~ '^[1-9][0-9]{0,3}$' and dial <> '970'),
  zones text[] not null check (cardinality(zones) between 1 and 12),
  zone_shared_with text[] not null default '{}',
  endings text[] not null check (cardinality(endings) between 1 and 6),
  said text not null check (char_length(said) between 8 and 300),
  at timestamptz not null,
  prev256 text not null,
  h256 text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512 text not null,
  h512 text not null check (h512 ~ '^[0-9a-f]{128}$')
);
alter table public.closed_countries296 enable row level security;
-- how often a door said no: numbers only, never an address, a name or a person
create table if not exists public.closed_refusals296 (
  day date not null,
  door text not null check (door in ('open', 'signup', 'signin', 'refresh', 'checkout', 'profile', 'phone', 'tax', 'domain')),
  country text not null check (country ~ '^[A-Z]{2}$'),
  n bigint not null check (n > 0),
  primary key (day, door, country)
);
alter table public.closed_refusals296 enable row level security;

-- the story of the network list the kernel of the server drops: each signed list, each load, each time it was changed by a stranger's hand and put back
create table if not exists public.closed_seals296 (
  seq bigint primary key check (seq > 0),
  event text not null check (event in ('signed', 'loaded', 'put_back', 'off')),
  list256 text not null check (list256 ~ '^[0-9a-f]{64}$'),
  payload jsonb not null check (pg_column_size(payload) < 16000),
  at timestamptz not null,
  prev256 text not null,
  h256 text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512 text not null,
  h512 text not null check (h512 ~ '^[0-9a-f]{128}$')
);
alter table public.closed_seals296 enable row level security;

create or replace function public.closed_tables296() returns text[] language sql immutable set search_path = pg_catalog as $$ select array['closed_countries296', 'closed_refusals296', 'closed_seals296'] $$;
create or replace function public.closed_doors296() returns text[] language sql immutable set search_path = pg_catalog as $$
  select array['closed_look296', 'closed_account296', 'closed_note296', 'closed_state296', 'closed_day296', 'closed_seal296']
$$;
-- every place that takes a country, a number, an address or an internet name: table, column, what it is (a zone also names the column of the chosen country)
create or replace function public.closed_places296() returns table (tab text, col text, kind text, other text) language sql immutable set search_path = pg_catalog as $$
  values ('account_profiles', 'country_iso2', 'country', ''), ('account_profiles', 'email', 'host', ''), ('account_phones', 'country_iso2', 'country', ''), ('account_phones', 'e164', 'phone', ''),
         ('billing_tax_profiles', 'country', 'country', ''), ('signup_flows295', 'country', 'country', ''), ('signup_flows295', 'email', 'host', ''), ('signup_flows295', 'zone', 'zone', 'country'),
         ('org_policies', 'allowed_country', 'country', ''), ('org_domains', 'domain', 'host', ''), ('org_domain_claims', 'domain', 'host', ''), ('organisations', 'domain', 'host', '')
$$;

-- 2) WALLS OF THE LIST ------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.closed_empty_wall296() returns trigger language plpgsql set search_path = pg_catalog as $$
begin raise exception 'E296 wall: % may not be emptied', tg_table_name using errcode = 'P0E96'; end $$;
create or replace function public.closed_list_wall296() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  if tg_op <> 'INSERT' then raise exception 'E296 wall: a closed country is never changed or taken off the list' using errcode = 'P0E96'; end if;
  if coalesce(current_setting('anexo.e296_door', true), '') <> 'list' then raise exception 'E296 wall: the list is written only by its own door' using errcode = 'P0E96'; end if;
  return new;
end $$;
create or replace function public.closed_count_wall296() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  if coalesce(current_setting('anexo.e296_door', true), '') <> 'count' then raise exception 'E296 wall: the counts are written only by their own door' using errcode = 'P0E96'; end if;
  if tg_op = 'DELETE' or (tg_op = 'UPDATE' and (new.n <= old.n or (new.day, new.door, new.country) is distinct from (old.day, old.door, old.country))) then
    raise exception 'E296 wall: a count only grows' using errcode = 'P0E96'; end if;
  return new;
end $$;
create or replace function public.closed_seal_wall296() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  if tg_op <> 'INSERT' then raise exception 'E296 wall: the story of the network list is never changed' using errcode = 'P0E96'; end if;
  if coalesce(current_setting('anexo.e296_door', true), '') <> 'seal' then raise exception 'E296 wall: the story is written only by its own door' using errcode = 'P0E96'; end if;
  return new;
end $$;
do $w$ declare t text; c record; f text; begin
  foreach t in array public.closed_tables296() loop
    f := case t when 'closed_countries296' then 'closed_list_wall296' when 'closed_seals296' then 'closed_seal_wall296' else 'closed_count_wall296' end;
    if not exists (select 1 from pg_policy p where p.polrelid = to_regclass('public.' || t) and p.polname = 'deny296') then
      perform pg_temp.e296_ddl(format('create policy deny296 on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t)); end if;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'empty296') then
      perform pg_temp.e296_ddl(format('create trigger empty296 before truncate on public.%I for each statement execute function public.closed_empty_wall296()', t)); end if;
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'once296') then
      perform pg_temp.e296_ddl(format('create trigger once296 before insert or update or delete on public.%I for each row execute function public.%I()', t, f)); end if;
    for c in select g.tgname from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname in ('empty296', 'once296') and g.tgenabled <> 'A' loop
      perform pg_temp.e296_ddl(format('alter table public.%I enable always trigger %I', t, c.tgname)); end loop;
    if not (select relforcerowsecurity from pg_class where oid = to_regclass('public.' || t)) then
      perform pg_temp.e296_ddl(format('alter table public.%I force row level security', t)); end if;
  end loop;
end $w$;

-- 3) THE LIST AND ITS ONE DOOR ---------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.closed_line296(c public.closed_countries296) returns text language sql immutable set search_path = pg_catalog as $$
  select concat_ws(E'\n', c.seq, c.iso2, array_to_string(c.names, ','), c.dial, array_to_string(c.zones, ','), array_to_string(c.zone_shared_with, ','), array_to_string(c.endings, ','), c.said,
    to_char(c.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'))
$$;
-- a country is added here and nowhere else; only the owner of the database may run it; p_dry says what would be written
create or replace function public.closed_add296(p jsonb, p_dry boolean default true) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare r public.closed_countries296; l public.closed_countries296;
begin
  if exists (select 1 from public.closed_countries296 where iso2 = p ->> 'iso2') then return jsonb_build_object('ok', true, 'already', true); end if;
  if p_dry then return jsonb_build_object('ok', true, 'dry_run', true, 'would_add', p ->> 'iso2'); end if;
  perform pg_advisory_xact_lock(hashtextextended('closed_countries296', 0));
  if exists (select 1 from public.closed_countries296 where iso2 = p ->> 'iso2') then return jsonb_build_object('ok', true, 'already', true); end if;
  select * into l from public.closed_countries296 order by seq desc limit 1;
  r.iso2 := p ->> 'iso2'; r.seq := coalesce(l.seq, 0) + 1; r.dial := p ->> 'dial'; r.said := p ->> 'said'; r.at := date_trunc('microseconds', clock_timestamp());
  select array_agg(x) into r.names from jsonb_array_elements_text(p -> 'names') x;
  select array_agg(x) into r.zones from jsonb_array_elements_text(p -> 'zones') x;
  select coalesce(array_agg(x), '{}') into r.zone_shared_with from jsonb_array_elements_text(coalesce(p -> 'shared', '[]')) x;
  select array_agg(x) into r.endings from jsonb_array_elements_text(p -> 'endings') x;
  r.prev256 := coalesce(l.h256, repeat('0', 64)); r.prev512 := coalesce(l.h512, repeat('0', 128));
  r.h256 := encode(sha256(convert_to(r.prev256 || E'\n' || public.closed_line296(r), 'UTF8')), 'hex');
  r.h512 := encode(sha512(convert_to(r.prev512 || E'\n' || public.closed_line296(r), 'UTF8')), 'hex');
  perform set_config('anexo.e296_door', 'list', true);
  insert into public.closed_countries296 select r.*;
  perform set_config('anexo.e296_door', '', true);
  return jsonb_build_object('ok', true, 'added', r.iso2, 'seq', r.seq);
end $$;
create or replace function public.closed_verify296() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', count(*) filter (where z.bad) = 0, 'lines', count(*), 'broken_at', min(z.seq) filter (where z.bad)) from (
    select c.seq, c.seq <> row_number() over w or c.prev256 <> coalesce(lag(c.h256) over w, repeat('0', 64)) or c.prev512 <> coalesce(lag(c.h512) over w, repeat('0', 128))
        or c.h256 <> encode(sha256(convert_to(c.prev256 || E'\n' || public.closed_line296(c), 'UTF8')), 'hex')
        or c.h512 <> encode(sha512(convert_to(c.prev512 || E'\n' || public.closed_line296(c), 'UTF8')), 'hex') as bad
    from public.closed_countries296 c window w as (order by c.seq)) z
$$;
do $seed$ declare x jsonb; begin
  for x in select * from jsonb_array_elements($j$[
    {"iso2":"AF","dial":"93","names":["afghanistan","islamic emirate of afghanistan","afg"],"zones":["asia/kabul"],"endings":["af"],"said":"his order of 2 Nov 2026, held again on 1 Jan 2027 01:47"},
    {"iso2":"IL","dial":"972","names":["israel","state of israel","isr"],"zones":["asia/jerusalem","asia/tel_aviv","israel"],"shared":["PS"],"endings":["il","xn--4dbrk0ce"],"said":"his order of 2 Nov 2026, held again on 1 Jan 2027 01:47"},
    {"iso2":"KP","dial":"850","names":["north korea","dprk","korea, democratic people's republic of","democratic people's republic of korea","korea (north)","prk"],"zones":["asia/pyongyang"],"endings":["kp"],"said":"his order of 2 Nov 2026, held again on 1 Jan 2027 01:47"},
    {"iso2":"SY","dial":"963","names":["syria","syrian arab republic","syr"],"zones":["asia/damascus"],"endings":["sy","xn--ogbpf8fl"],"said":"his order of 7 Nov 2026 16:30, held again on 1 Jan 2027 01:47"}]$j$::jsonb) loop
    perform public.closed_add296(x, false);
  end loop;
end $seed$;

-- 4) THE ONE RULE ----------------------------------------------------------------------------------------------------------------------------------------------------------------
-- each answers the closed country, or null when nothing is closed. Letters nobody sees and wide letters are taken out first, so a name can not be dressed up.
create or replace function public.closed_plain296(p text) returns text language sql immutable set search_path = pg_catalog as $$
  select lower(btrim(regexp_replace(regexp_replace(normalize(coalesce(p, ''), NFKC), '[[:cntrl:]' || chr(173) || chr(8203) || '-' || chr(8207) || chr(8234) || '-' || chr(8238) || chr(8288) || '-' || chr(8297) || chr(65279) || ']', '', 'g'), '\s+', ' ', 'g')))
$$;
create or replace function public.closed_country296(p text) returns text language sql stable security definer set search_path = pg_catalog, public as $$
  select c.iso2 from public.closed_countries296 c, public.closed_plain296(p) t where t = lower(c.iso2) or t = any (c.names) limit 1
$$;
-- the calling codes are free of each other, so the first digits decide; 00 and + are the same thing
create or replace function public.closed_phone296(p text) returns text language sql stable security definer set search_path = pg_catalog, public as $$
  select c.iso2 from public.closed_countries296 c, regexp_replace(regexp_replace(public.closed_plain296(p), '[^0-9+]', '', 'g'), '^(00|\+)', '') t where t ~ ('^' || c.dial || '[0-9]') limit 1
$$;
-- an address or an internet name: only its last part speaks
create or replace function public.closed_host296(p text) returns text language sql stable security definer set search_path = pg_catalog, public as $$
  select c.iso2 from public.closed_countries296 c, substring(rtrim(public.closed_plain296(p), '. ') from '\.([^.@/ ]+)$') t where t = any (c.endings) limit 1
$$;
-- the clock of a device; a clock that two peoples share does not speak against the open one of the two
create or replace function public.closed_zone296(p text, p_country text) returns text language sql stable security definer set search_path = pg_catalog, public as $$
  select c.iso2 from public.closed_countries296 c where public.closed_plain296(p) = any (c.zones) and not (upper(public.closed_plain296(p_country)) = any (c.zone_shared_with)) limit 1
$$;
create or replace function public.closed_one296(kind text, v text, other text) returns text language sql stable security definer set search_path = pg_catalog, public as $$
  select case kind when 'country' then public.closed_country296(v) when 'phone' then public.closed_phone296(v) when 'host' then public.closed_host296(v) when 'zone' then public.closed_zone296(v, other) end
$$;

-- 5) THE WALL ON EVERY PLACE -----------------------------------------------------------------------------------------------------------------------------------------------------
-- a new or a changed value of a closed country is refused; a row that already stood stays readable and may be repaired
create or replace function public.closed_place_wall296() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare n jsonb := to_jsonb(new); o jsonb := case when tg_op = 'UPDATE' then to_jsonb(old) else '{}'::jsonb end; r record; c text;
begin
  for r in select * from public.closed_places296() z where z.tab = tg_table_name loop
    continue when n ->> r.col is null or (tg_op = 'UPDATE' and n -> r.col is not distinct from o -> r.col and (r.other = '' or n -> r.other is not distinct from o -> r.other));
    c := public.closed_one296(r.kind, n ->> r.col, n ->> nullif(r.other, ''));
    if c is not null then raise exception 'not_available_in_this_country' using errcode = 'P0E96', detail = r.kind || ' ' || c, hint = 'ANEXOMAIL does no business with this country.'; end if;
  end loop;
  return new;
end $$;
-- nobody whose account stands on a closed country starts a payment, whatever door asks for it
create or replace function public.closed_money_wall296() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare a jsonb; c text := public.closed_host296(new.guest_email);
begin
  if new.user_id is not null then a := public.closed_account296(new.user_id); c := coalesce(c, a ->> 'country'); end if;
  if c is not null then raise exception 'not_available_in_this_country' using errcode = 'P0E96', detail = 'checkout ' || c, hint = 'ANEXOMAIL does no business with this country.'; end if;
  return new;
end $$;

-- 6) DOORS OF THE ENGINE -----------------------------------------------------------------------------------------------------------------------------------------------------------
-- a visitor who is not an account yet: country, clock, number, address
create or replace function public.closed_look296(p jsonb) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select case when z.c is null then jsonb_build_object('ok', true, 'open', true) else jsonb_build_object('ok', true, 'open', false, 'by', z.k, 'country', z.c) end
  from (select 1) one left join lateral (
    select x.k, public.closed_one296(x.k, x.v, p ->> 'country') c, x.o from (values (1, 'country', p ->> 'country'), (2, 'phone', p ->> 'phone'), (3, 'host', p ->> 'email'), (4, 'zone', p ->> 'zone')) x(o, k, v)
    where public.closed_one296(x.k, x.v, p ->> 'country') is not null order by x.o limit 1) z on true
$$;
-- an account: what it wrote about itself decides; its data stays, it can not go in or pay
create or replace function public.closed_account296(p_user uuid) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select case when z.c is null then jsonb_build_object('ok', true, 'open', true, 'country_known', exists (select 1 from public.account_profiles a where a.user_id = p_user and nullif(btrim(a.country_iso2), '') is not null))
              else jsonb_build_object('ok', true, 'open', false, 'by', z.k, 'country', z.c) end
  from (select 1) one left join lateral (
    select y.k, y.c from (
      select 1 o, 'country' k, public.closed_country296(a.country_iso2) c from public.account_profiles a where a.user_id = p_user
      union all select 2, 'address', public.closed_host296(a.email) from public.account_profiles a where a.user_id = p_user
      union all select 3, 'phone', coalesce(public.closed_country296(h.country_iso2), public.closed_phone296(h.e164)) from public.account_phones h where h.user_id = p_user
      union all select 4, 'tax', public.closed_country296(t.country) from public.billing_tax_profiles t where t.user_id = p_user
      union all select 5, 'company', public.closed_host296(g.domain) from public.organisations g where g.owner_id = p_user) y where y.c is not null order by y.o limit 1) z on true
$$;
create or replace function public.closed_note296(p_door text, p_country text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare c text := public.closed_country296(p_country);
begin
  if c is null or p_door is null or p_door <> all (array['open', 'signup', 'signin', 'refresh', 'checkout', 'profile', 'phone', 'tax', 'domain']) then return jsonb_build_object('ok', false, 'error', 'not_a_closed_country'); end if;
  perform set_config('anexo.e296_door', 'count', true);
  insert into public.closed_refusals296 as r (day, door, country, n) values ((now() at time zone 'UTC')::date, p_door, c, 1) on conflict (day, door, country) do update set n = r.n + 1;
  perform set_config('anexo.e296_door', '', true);
  return jsonb_build_object('ok', true);
end $$;
-- the engine tells what happened to the network list. A signed list needs both hashes and both signatures in their right form; the engine checked them, the loader checks them again
create or replace function public.closed_seal_line296(z public.closed_seals296) returns text language sql immutable set search_path = pg_catalog as $$
  select concat_ws(E'\n', z.seq, z.event, z.list256, z.payload::text, to_char(z.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'))
$$;
create or replace function public.closed_seal296(p jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare z public.closed_seals296; l public.closed_seals296; e text := p ->> 'event'; h text := p ->> 'sha256';
begin
  if e is null or e <> all (array['signed', 'loaded', 'put_back', 'off']) or h is null or h !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'error', 'wrong_form'); end if;
  if e = 'signed' and not (coalesce(p ->> 'sha512', '') ~ '^[0-9a-f]{128}$' and coalesce(p ->> 'sig', '') ~ '^v1\.[0-9a-f]{16}\.[0-9]{9,11}\.[A-Za-z0-9_-]{86}\.[A-Za-z0-9_-]+$' and char_length(split_part(p ->> 'sig', '.', 5)) = 4412
      and coalesce(p ->> 'nonce', '') ~ '^[0-9a-f]{32}$' and position(E'\nsha-256 ' || h || E'\nsha-512 ' || coalesce(p ->> 'sha512', '-') || E'\n' in coalesce(p ->> 'statement', '')) > 0) then
    return jsonb_build_object('ok', false, 'error', 'a_signed_list_needs_both_hashes_and_both_signatures'); end if;
  perform pg_advisory_xact_lock(hashtextextended('closed_seals296', 0));
  if e = 'signed' and exists (select 1 from public.closed_seals296 where event = 'signed' and list256 = h) then return jsonb_build_object('ok', true, 'already', true); end if;
  if e <> 'signed' and not exists (select 1 from public.closed_seals296 where event = 'signed' and list256 = h) then return jsonb_build_object('ok', false, 'error', 'this_list_was_never_signed'); end if;
  select * into l from public.closed_seals296 order by seq desc limit 1;
  z.seq := coalesce(l.seq, 0) + 1; z.event := e; z.list256 := h; z.at := date_trunc('microseconds', clock_timestamp());
  z.payload := (select coalesce(jsonb_object_agg(k, v), '{}') from jsonb_each(p) x(k, v) where k in ('sha512', 'sig', 'nonce', 'statement', 'day', 'n4', 'n6', 'addresses', 'n', 'said_at', 'path'));
  z.prev256 := coalesce(l.h256, repeat('0', 64)); z.prev512 := coalesce(l.h512, repeat('0', 128));
  z.h256 := encode(sha256(convert_to(z.prev256 || E'\n' || public.closed_seal_line296(z), 'UTF8')), 'hex');
  z.h512 := encode(sha512(convert_to(z.prev512 || E'\n' || public.closed_seal_line296(z), 'UTF8')), 'hex');
  perform set_config('anexo.e296_door', 'seal', true);
  insert into public.closed_seals296 select z.*;
  perform set_config('anexo.e296_door', '', true);
  return jsonb_build_object('ok', true, 'seq', z.seq);
end $$;
-- not a part of closed_drift296: the guard asks that one on every change of the database, and this story grows (the lesson of 31 Dec 2026, E284)
create or replace function public.closed_seals_verify296() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', count(*) filter (where z.bad) = 0, 'lines', count(*), 'broken_at', min(z.seq) filter (where z.bad)) from (
    select c.seq, c.seq <> row_number() over w or c.prev256 <> coalesce(lag(c.h256) over w, repeat('0', 64)) or c.prev512 <> coalesce(lag(c.h512) over w, repeat('0', 128))
        or c.h256 <> encode(sha256(convert_to(c.prev256 || E'\n' || public.closed_seal_line296(c), 'UTF8')), 'hex')
        or c.h512 <> encode(sha512(convert_to(c.prev512 || E'\n' || public.closed_seal_line296(c), 'UTF8')), 'hex') as bad
    from public.closed_seals296 c window w as (order by c.seq)) z
$$;
-- once a day: the refusals of the days before today and the state of the list become ONE line of the system record (SHA-256 and SHA-512, chained), so the proof that the rule ran can not be changed later
create or replace function public.closed_day296() returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare d date := (now() at time zone 'UTC')::date - 1; j jsonb;
begin
  perform pg_advisory_xact_lock(hashtextextended('closed_day296', 0));
  if exists (select 1 from public.org_system_ledger225 where kind = 'closedcountries.day' and subject = d::text) then return jsonb_build_object('ok', true, 'already', true); end if;
  j := jsonb_build_object('refused', (select coalesce(jsonb_object_agg(z.k, z.n), '{}') from (select door || '/' || country k, sum(n) n from public.closed_refusals296 where day = d group by 1) z),
    'list_head', (select h256 from public.closed_countries296 order by seq desc limit 1), 'chain', public.closed_verify296() -> 'ok', 'open_walls', (select count(*) from public.closed_drift296()),
    'networks', (select jsonb_build_object('event', event, 'list', list256, 'at', at, 'head', h256) from public.closed_seals296 order by seq desc limit 1), 'networks_chain', public.closed_seals_verify296() -> 'ok',
    'accounts_on_a_closed_country', (select count(*) from public.account_profiles a where not (public.closed_account296(a.user_id) ->> 'open')::boolean));
  perform public.org_ledger_append225('closedcountries.day', d::text, j);
  return jsonb_build_object('ok', true, 'day', d, 'line', j);
end $$;
-- the list as the engine compares it with its own copy; both must be the same
create or replace function public.closed_state296() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('ok', true, 'countries', (select jsonb_agg(jsonb_build_object('iso2', iso2, 'dial', dial) order by iso2) from public.closed_countries296), 'chain', public.closed_verify296() -> 'ok',
    'head256', (select h256 from public.closed_countries296 order by seq desc limit 1), 'head512', (select h512 from public.closed_countries296 order by seq desc limit 1))
$$;

-- 7) NUMBERS, DRIFT, GUARD --------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.closed_drift296() returns table (what text) language sql stable security definer set search_path = pg_catalog, public as $$
  select t || ': the table is missing' from unnest(public.closed_tables296()) t where to_regclass('public.' || t) is null
  union all select t || ': the row wall is not forced' from unnest(public.closed_tables296()) t join pg_class c on c.oid = to_regclass('public.' || t) where not (c.relrowsecurity and c.relforcerowsecurity)
  union all select t || ': the deny rule is missing' from unnest(public.closed_tables296()) t where not exists (select 1 from pg_policy p where p.polrelid = to_regclass('public.' || t) and p.polname = 'deny296' and not p.polpermissive)
  union all select t || ': the wall ' || w || ' is off' from unnest(public.closed_tables296()) t cross join unnest(array['empty296', 'once296']) w where not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = w and g.tgenabled = 'A')
  union all select z.tab || ': the wall of the closed countries is off' from (select distinct tab from public.closed_places296()) z where to_regclass('public.' || z.tab) is not null
    and not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || z.tab) and g.tgname = 'aa_closed296' and g.tgenabled = 'A' and g.tgfoid = 'public.closed_place_wall296()'::regprocedure)
  union all select 'billing_intents: the wall of the closed countries is off' where not exists (select 1 from pg_trigger g where g.tgrelid = 'public.billing_intents'::regclass and g.tgname = 'aa_closed296' and g.tgenabled = 'A' and g.tgfoid = 'public.closed_money_wall296()'::regprocedure)
  union all select w || ': this closed country is missing from the list' from unnest(array['AF', 'IL', 'KP', 'SY']) w where not exists (select 1 from public.closed_countries296 c where c.iso2 = w)
  union all select g.table_name || ': ' || g.grantee || ' has ' || g.privilege_type from information_schema.role_table_grants g where g.table_schema = 'public' and g.table_name = any (public.closed_tables296()) and g.grantee in ('PUBLIC', 'anon', 'authenticated', 'service_role')
  union all select p.proname || ': ' || r.rolname || ' may run it' from pg_proc p cross join pg_roles r where p.pronamespace = 'public'::regnamespace and p.proname ~ '^closed_[a-z_]*296$' and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'EXECUTE')
  union all select p.proname || ': service_role may run it' from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^closed_[a-z_]*296$' and not (p.proname = any (public.closed_doors296())) and exists (select 1 from pg_roles where rolname = 'service_role') and has_function_privilege('service_role', p.oid, 'EXECUTE')
  union all select p.proname || ': the search path is open' from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^closed_[a-z_]*296$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) x where x like 'search_path=%')
  union all select d || ': the door is missing' from unnest(public.closed_doors296()) d where not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = d)
  union all select 'closed_countries296: the chain is broken at ' || (v ->> 'broken_at') from public.closed_verify296() v where not (v ->> 'ok')::boolean
$$;
-- accounts that already stood on a closed country before this file; a number for him, never a name
create or replace function public.closed_census296() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('countries', (select string_agg(iso2, ' ' order by iso2) from public.closed_countries296), 'chain', public.closed_verify296() -> 'ok', 'drift', (select count(*) from public.closed_drift296()),
    'accounts', (select count(*) from public.account_profiles), 'accounts_on_a_closed_country', (select count(*) from public.account_profiles a where not (public.closed_account296(a.user_id) ->> 'open')::boolean),
    'accounts_without_a_country', (select count(*) from public.account_profiles a where nullif(btrim(a.country_iso2), '') is null),
    'refusals', (select coalesce(sum(n), 0) from public.closed_refusals296), 'network_lists', (select count(*) from public.closed_seals296 where event = 'signed'), 'networks_chain', public.closed_seals_verify296() -> 'ok')
$$;
create or replace function public.closed_ddl_guard296() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record; v text; pt text := '(closed_[a-z_]*296|(deny|empty|once)296)';
begin
  if coalesce(current_setting('anexo.e296_install', true), '') = 'on' and pg_has_role(session_user, (select c.relowner from pg_class c where c.oid = 'public.closed_countries296'::regclass), 'MEMBER') then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ pt or r.object_identity ~ 'aa_closed296' and not exists (select 1 from pg_event_trigger_dropped_objects() d where d.object_type = 'table') then
        raise exception 'E296 guard: % may not be dropped outside the E296 install', r.object_identity using errcode = 'P0E96'; end if;
    end loop;
    return;
  end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.object_identity ~ pt then raise exception 'E296 guard: % on % is allowed only during the E296 install', r.command_tag, r.object_identity using errcode = 'P0E96'; end if;
  end loop;
  if exists (select 1 from pg_event_trigger_ddl_commands() where command_tag in ('GRANT', 'ALTER TABLE', 'ALTER DEFAULT PRIVILEGES')) then
    select string_agg(d.what, '; ') into v from public.closed_drift296() d where d.what ~ '(has |may run it|wall|deny rule|not forced)';
    if v is not null then raise exception 'E296 guard: this statement would open a right or a wall (%); it is refused', left(v, 300) using errcode = 'P0E96'; end if;
  end if;
end $$;

-- 8) THE WALLS ARE PUT ON THE PLACES (first of all their rules, by name), RIGHTS, GUARD --------------------------------------------------------------------------------------------
do $pw$ declare t text; k text; begin
  -- the guards of the files that own these tables step aside for this one step
  foreach k in array array['anexo.e295_install', 'anexo.e250_install', 'anexo.e243_install'] loop perform set_config(k, 'on', true); end loop;
  for t in select distinct z.tab from public.closed_places296() z where to_regclass('public.' || z.tab) is not null union select 'billing_intents' order by 1 loop
    if not exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'aa_closed296') then
      perform pg_temp.e296_ddl(format('create trigger aa_closed296 before insert%s on public.%I for each row execute function public.%I()', case when t = 'billing_intents' then '' else ' or update' end, t, case when t = 'billing_intents' then 'closed_money_wall296' else 'closed_place_wall296' end)); end if;
    if exists (select 1 from pg_trigger where tgrelid = to_regclass('public.' || t) and tgname = 'aa_closed296' and tgenabled <> 'A') then
      perform pg_temp.e296_ddl(format('alter table public.%I enable always trigger aa_closed296', t)); end if;
  end loop;
  foreach k in array array['anexo.e295_install', 'anexo.e250_install', 'anexo.e243_install'] loop perform set_config(k, '', true); end loop;
end $pw$;
do $p$ declare p record; tb text; ro text; begin
  select string_agg('public.' || quote_ident(t), ', ') into tb from unnest(public.closed_tables296()) t;
  select 'public' || coalesce(', ' || string_agg(quote_ident(rolname), ', '), '') into ro from pg_roles where rolname in ('anon', 'authenticated', 'service_role');
  perform pg_temp.e296_ddl('revoke all on table ' || tb || ' from ' || ro);
  -- one statement for all of them: every statement wakes the guards of the older files
  select string_agg(x.oid::regprocedure::text, ', ') f, string_agg(x.oid::regprocedure::text, ', ') filter (where x.proname = any (public.closed_doors296())) d into p from pg_proc x where x.pronamespace = 'public'::regnamespace and x.proname ~ '^closed_[a-z_]*296$';
  perform pg_temp.e296_ddl('revoke all on function ' || p.f || ' from ' || ro);
  if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e296_ddl('grant execute on function ' || p.d || ' to service_role'); end if;
end $p$;
-- found by the attack run of 1 Jan 2027: the rule of the profiles table (E244) asks a pure function; where the engine's role may not run it, NO profile can be written. The right is given once more.
do $k$ begin
  if to_regprocedure('public.workspace_kind_of244(jsonb)') is not null and exists (select 1 from pg_roles where rolname = 'service_role')
     and not has_function_privilege('service_role', 'public.workspace_kind_of244(jsonb)', 'EXECUTE') then
    perform set_config('anexo.e244_install', 'on', true);
    perform pg_temp.e296_ddl('grant execute on function public.workspace_kind_of244(jsonb) to service_role');
    perform set_config('anexo.e244_install', '', true);
  end if;
end $k$;
do $g$ begin
  if not exists (select 1 from pg_event_trigger where evtname = 'closed_ddl296') then create event trigger closed_ddl296 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION', 'ALTER DEFAULT PRIVILEGES') execute function public.closed_ddl_guard296(); end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'closed_drop296') then create event trigger closed_drop296 on sql_drop execute function public.closed_ddl_guard296(); end if;
  alter event trigger closed_ddl296 enable always; alter event trigger closed_drop296 enable always;
exception when insufficient_privilege then raise notice 'E296: this database does not let an install make an event rule; the drift list still names every open wall';
end $g$;

-- 9) SELFTEST (made-up people of open and closed countries; all rolled back) ---------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e296_ok(b boolean, what text) returns void language plpgsql as $t$ begin if b is not true then raise exception 'E296 selftest failed: %', what; end if; end $t$;
create or replace function pg_temp.e296_no(stmt text, what text) returns void language plpgsql as $t$ begin begin execute stmt; exception when others then return; end; raise exception 'E296 selftest failed: % was not refused', what; end $t$;
-- refused by this wall and by nothing else
create or replace function pg_temp.e296_closed(stmt text, what text) returns void language plpgsql as $t$
begin begin execute stmt; exception when sqlstate 'P0E96' then if sqlerrm = 'not_available_in_this_country' then return; end if; raise exception 'E296 selftest failed: % was refused for another reason: %', what, sqlerrm; end; raise exception 'E296 selftest failed: % was not refused', what; end $t$;
create or replace function pg_temp.e296_person(u uuid, mail text, c text) returns void language plpgsql as $t$
declare cols text := 'user_id, email'; vals text := format('%L::uuid, %L', u, mail); r record; begin
  insert into auth.users (id, email) values (u, mail);
  delete from public.account_profiles where user_id = u;
  -- a live table may ask for more columns: each one that has no default gets a plain value of its own type
  for r in select a.attname n, format_type(a.atttypid, a.atttypmod) ty from pg_attribute a left join pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
    where a.attrelid = 'public.account_profiles'::regclass and a.attnum > 0 and not a.attisdropped and a.attnotnull and d.oid is null and a.attgenerated = '' and a.attname not in ('user_id', 'email', 'country_iso2') loop
    cols := cols || ', ' || quote_ident(r.n);
    vals := vals || ', ' || case when r.ty in ('text', 'character varying') then quote_literal('E296') when r.ty = 'uuid' then 'gen_random_uuid()' when r.ty like 'timestamp%' then 'now()' when r.ty = 'boolean' then 'false' when r.ty = 'jsonb' then '''{}''' else '0' end;
  end loop;
  execute format('insert into public.account_profiles (%s, country_iso2) values (%s, %L)', cols, vals, c);
end $t$;
do $s$
declare u uuid := gen_random_uuid(); x uuid := gen_random_uuid(); r record; j jsonb; sj jsonb; n bigint; k text := repeat('c3', 32); k5 text := repeat('c3', 64);
begin
  perform pg_temp.e296_ok((select count(*) from public.closed_drift296()) = 0, 'a wall, a right or a part is open: ' || coalesce((select string_agg(what, '; ') from public.closed_drift296()), ''));
  perform pg_temp.e296_ok((select count(*) from public.signup_drift295()) = 0 and (select count(*) from public.crm_drift294()) = 0, 'E294 and E295 stand as they were');
  perform pg_temp.e296_ok((select array_agg(iso2 order by iso2) @> array['AF', 'IL', 'KP', 'SY'] from public.closed_countries296), 'the list is his list');
  -- property proof: every country of the world list is open except the closed ones, whatever way it is written
  if to_regclass('public.crm_country_currency293') is not null then
    perform pg_temp.e296_ok(not exists (select 1 from public.crm_country_currency293 w where (public.closed_country296(w.country) is not null) <> (w.country in (select iso2 from public.closed_countries296)) or public.closed_country296(' ' || lower(w.country) || chr(8203)) is distinct from public.closed_country296(w.country)), 'every country of the world is judged rightly');
  end if;
  for r in select * from (values ('PS', null), ('PK', null), ('IR', null), ('KR', null), ('', null), (null, null), ('ILL', null), ('Israel ', 'IL'), ('SYRIA', 'SY'), ('Korea, Democratic People''s Republic of', 'KP'), ('ａｆ', 'AF'), ('I' || chr(8203) || 'L', 'IL')) z(v, w) loop
    perform pg_temp.e296_ok(public.closed_country296(r.v) is not distinct from r.w, 'country ' || coalesce(r.v, 'null')); end loop;
  for r in select * from (values ('+972501234567', 'IL'), ('00972 50-123 4567', 'IL'), ('+970591234567', null), ('+93701234567', 'AF'), ('+9611234567', null), ('+963944123456', 'SY'), ('+8501921234', 'KP'), ('+85212345678', null), ('+923001234567', null), ('', null)) z(v, w) loop
    perform pg_temp.e296_ok(public.closed_phone296(r.v) is not distinct from r.w, 'number ' || r.v); end loop;
  for r in select * from (values ('sara@firma.co.il', 'IL'), ('firma.sy', 'SY'), ('FIRMA.AF.', 'AF'), ('x@star.kp', 'KP'), ('il.com', null), ('sara@il.firma.pk', null), ('sara@firma.ps', null), ('mail', null), ('af', null), ('xn--firma.xn--4dbrk0ce', 'IL')) z(v, w) loop
    perform pg_temp.e296_ok(public.closed_host296(r.v) is not distinct from r.w, 'address ' || r.v); end loop;
  for r in select * from (values ('Asia/Kabul', 'PK', 'AF'), ('Asia/Jerusalem', 'PS', null), ('Asia/Jerusalem', 'GB', 'IL'), ('Asia/Gaza', 'PS', null), ('Asia/Karachi', 'PK', null), ('Asia/Damascus', 'PS', 'SY')) z(v, c, w) loop
    perform pg_temp.e296_ok(public.closed_zone296(r.v, r.c) is not distinct from r.w, 'clock ' || r.v || ' with ' || r.c); end loop;
  perform pg_temp.e296_ok((public.closed_look296('{"country":"PK","zone":"Asia/Karachi","email":"a@b.pk","phone":"+923001234567"}') ->> 'open')::boolean and (public.closed_look296('{}') ->> 'open')::boolean, 'an open visitor goes in');
  perform pg_temp.e296_ok(public.closed_look296('{"country":"GB","zone":"Asia/Pyongyang"}') @> '{"open":false,"by":"zone","country":"KP"}', 'a clock tells on a false country');
  begin
    perform pg_temp.e296_person(u, 'sara296@example.test', 'PK');
    -- every place refuses the closed country and takes the open one
    perform pg_temp.e296_closed(format('update public.account_profiles set country_iso2 = ''IL'' where user_id = %L', u), 'refused: a closed country in the profile');
    perform pg_temp.e296_closed(format('update public.account_profiles set email = ''sara@firma.co.il'' where user_id = %L', u), 'refused: a closed address in the profile');
    update public.account_profiles set country_iso2 = 'PS' where user_id = u;
    perform pg_temp.e296_ok((select country_iso2 from public.account_profiles where user_id = u) = 'PS', 'Palestine is open');
    perform pg_temp.e296_closed(format('insert into public.account_phones (user_id, e164, country_iso2) values (%L, ''+972501234567'', ''PS'')', u), 'refused: a closed number under an open country');
    perform pg_temp.e296_closed(format('insert into public.account_phones (user_id, e164, country_iso2) values (%L, ''+923001234567'', ''SY'')', u), 'refused: a closed country beside an open number');
    insert into public.account_phones (user_id, e164, country_iso2) values (u, '+970591234567', 'PS');
    perform pg_temp.e296_closed(format('insert into public.billing_tax_profiles (user_id, country) values (%L, ''Israel'')', u), 'refused: a closed tax country, written as a word');
    perform pg_temp.e296_no(format('set local role authenticated; insert into public.billing_tax_profiles (user_id, country) values (%L, ''KP'')', u), 'refused: a browser writes it past the engine') ;
    perform pg_temp.e296_closed(format('set local session_replication_role = replica; insert into public.billing_tax_profiles (user_id, country) values (%L, ''KP'')', u), 'refused: the wall is walked around');
    perform pg_temp.e296_closed('select public.signup_open295(''' || k || ''', ''' || k5 || ''', ''{"plan":"business","cycle":"monthly","person":"Sara","company":"E296 Ltd","email":"s296@example.test","country":"SY"}'')', 'refused: Create your workspace with a closed country');
    perform pg_temp.e296_closed('select public.signup_open295(''' || k || ''', ''' || k5 || ''', ''{"plan":"business","cycle":"monthly","person":"Sara","company":"E296 Ltd","email":"s296@example.test","country":"PK","zone":"Asia/Kabul"}'')', 'refused: Create your workspace with a closed clock');
    perform pg_temp.e296_ok((public.signup_open295(k, k5, '{"plan":"business","cycle":"monthly","person":"Sara","company":"E296 Ltd","email":"s296@example.test","country":"PS","zone":"Asia/Jerusalem"}') ->> 'ok')::boolean, 'a visitor of Palestine starts');
    -- the account and its money
    perform pg_temp.e296_ok((public.closed_account296(u) @> '{"open":true,"country_known":true}') and (public.closed_account296(gen_random_uuid()) ->> 'open')::boolean, 'an open account goes in');
    insert into public.billing_intents (user_id, kind, plan) values (u, 'plan', 'business');
    perform pg_temp.e296_closed('insert into public.billing_intents (user_id, kind, plan, guest_email) values (null, ''plan'', ''business'', ''x@firma.co.il'')', 'refused: a visitor of a closed address pays');
    -- an account that stood on a closed country before the wall: it keeps its data, it can be repaired, it can not go in or pay
    perform set_config('anexo.e296_door', '', true);
    alter table public.account_profiles disable trigger aa_closed296;
    update public.account_profiles set country_iso2 = 'IL' where user_id = u;
    alter table public.account_profiles enable always trigger aa_closed296;
    perform pg_temp.e296_ok(public.closed_account296(u) @> '{"open":false,"by":"country","country":"IL"}', 'an old account of a closed country is seen');
    perform pg_temp.e296_closed(format('insert into public.billing_intents (user_id, kind, plan) values (%L, ''plan'', ''business'')', u), 'refused: it starts a payment');
    update public.account_profiles set email = 'sara296b@example.test' where user_id = u;
    perform pg_temp.e296_ok((select email from public.account_profiles where user_id = u) = 'sara296b@example.test', 'its other words may still change');
    update public.account_profiles set country_iso2 = 'PK' where user_id = u;
    perform pg_temp.e296_ok((public.closed_account296(u) ->> 'open')::boolean, 'a wrong country can be repaired');
    perform pg_temp.e296_person(x, 'boss296@example.test', 'GB');
    perform pg_temp.e296_closed(format('insert into public.organisations (name, slug, owner_id, domain) values (''E296 Ltd'', ''e296-%s'', %L, ''e296.co.il'')', left(x::text, 8), x), 'refused: a company with a closed internet name');
    -- the counts and the list
    select coalesce(sum(r2.n), 0) into n from public.closed_refusals296 r2;
    perform public.closed_note296('signin', 'IL'); perform public.closed_note296('signin', 'il');
    perform pg_temp.e296_ok((select sum(r2.n) from public.closed_refusals296 r2) = n + 2, 'a refusal is counted');
    perform pg_temp.e296_ok(public.closed_note296('signin', 'PK') ->> 'error' = 'not_a_closed_country' and public.closed_note296('x''; drop', 'IL') ->> 'error' = 'not_a_closed_country', 'refused: a made-up count');
    perform pg_temp.e296_ok((public.closed_day296() ->> 'ok')::boolean, 'the day is written');
    perform pg_temp.e296_ok((public.closed_day296() ->> 'already')::boolean, 'the day is written once');
    perform pg_temp.e296_ok((select payload ? 'list_head' from public.org_system_ledger225 where kind = 'closedcountries.day' order by seq desc limit 1), 'the day carries the head of the list');
    sj := jsonb_build_object('event', 'signed', 'sha256', repeat('a', 64), 'sha512', repeat('b', 128), 'nonce', repeat('0', 32), 'sig', 'v1.' || repeat('c', 16) || '.1800000000.' || repeat('A', 86) || '.' || repeat('B', 4412),
      'statement', E'anexomail closed networks v1\nday 2027-01-01\nsha-256 ' || repeat('a', 64) || E'\nsha-512 ' || repeat('b', 128) || E'\n', 'password', 'never kept');
    perform pg_temp.e296_ok(public.closed_seal296(jsonb_build_object('event', 'loaded', 'sha256', repeat('a', 64), 'n', 1)) ->> 'error' = 'this_list_was_never_signed', 'a list nobody signed is never called loaded');
    perform pg_temp.e296_ok((public.closed_seal296(sj) ->> 'ok')::boolean, 'a signed list is written down');
    perform pg_temp.e296_ok((public.closed_seal296(sj) ->> 'already')::boolean, 'the same list is written once');
    perform pg_temp.e296_ok((public.closed_seal296(jsonb_build_object('event', 'loaded', 'sha256', repeat('a', 64), 'n', 1)) ->> 'ok')::boolean, 'its load is written down');
    perform pg_temp.e296_ok((select count(*) filter (where payload ? 'password') = 0 and count(*) = 2 from public.closed_seals296 where list256 = repeat('a', 64)), 'only the known words are kept');
    perform pg_temp.e296_ok(public.closed_seal296(sj || '{"sha256":"zz"}') ->> 'error' = 'wrong_form' and public.closed_seal296(sj || jsonb_build_object('sha256', repeat('d', 64))) ->> 'error' like 'a_signed_list%'
      and public.closed_seal296((sj || jsonb_build_object('sha256', repeat('a', 64))) - 'sig' || '{"sha512":"x"}') ->> 'error' like 'a_signed_list%' and public.closed_seal296('{}') ->> 'error' = 'wrong_form', 'a list with one signature or a foreign hash is refused');
    perform pg_temp.e296_ok((public.closed_seals_verify296() ->> 'ok')::boolean, 'the story verifies in both hashes');
    perform pg_temp.e296_no('update public.closed_seals296 set at = now()', 'refused: the story is changed');
    perform pg_temp.e296_no('set local session_replication_role = replica; delete from public.closed_seals296', 'refused: the wall of the story is walked around');
    perform pg_temp.e296_no('insert into public.closed_seals296 select seq + 100, event, list256, payload, at, prev256, h256, prev512, h512 from public.closed_seals296 limit 1', 'refused: a line past the door');
    perform pg_temp.e296_no('update public.closed_refusals296 set n = 1', 'refused: a count is changed by hand');
    perform pg_temp.e296_no('delete from public.closed_countries296 where iso2 = ''IL''', 'refused: a country leaves the list');
    perform pg_temp.e296_no('update public.closed_countries296 set dial = ''1''', 'refused: a country is changed');
    perform pg_temp.e296_no('truncate public.closed_countries296', 'refused: the list is emptied');
    perform pg_temp.e296_no('set local session_replication_role = replica; delete from public.closed_countries296', 'refused: the wall of the list is walked around');
    perform pg_temp.e296_no('select public.closed_add296(''{"iso2":"PS","dial":"970","names":["palestine"],"zones":["asia/gaza"],"endings":["ps"],"said":"never by his word"}'', false)', 'refused: Palestine is written on the list');
    perform pg_temp.e296_ok((public.closed_add296('{"iso2":"ZZ"}') ->> 'dry_run')::boolean and (public.closed_add296('{"iso2":"IL"}', false) ->> 'already')::boolean, 'a dry run only says, and a country stands once');
    perform pg_temp.e296_ok((public.closed_verify296() ->> 'ok')::boolean and (public.closed_state296() ->> 'chain')::boolean, 'the list verifies in both hashes');
    perform pg_temp.e296_no('set local role anon; select * from public.closed_refusals296', 'refused: a browser role reads the counts');
    perform pg_temp.e296_no('set local role authenticated; select public.closed_account296(gen_random_uuid())', 'refused: a browser role asks about an account');
    perform pg_temp.e296_no('set local role service_role; select public.closed_add296(''{"iso2":"ZZ"}'')', 'refused: the engine writes the list');
    raise exception 'E296_ROLLBACK' using errcode = 'P0R96';
  exception when sqlstate 'P0R96' then null; end;
end $s$;

-- 10) THE INSTALL LINE AND THE SWITCH OFF ------------------------------------------------------------------------------------------------------------------------------------------------
do $l$ begin
  if not exists (select 1 from public.org_system_ledger225 where kind = 'closedcountries.install') then
    perform public.org_ledger_append225('closedcountries.install', 'E296', jsonb_build_object('countries', (select string_agg(iso2, ' ' order by iso2) from public.closed_countries296), 'places', (select count(*) from public.closed_places296())));
  end if;
end $l$;
do $sw$ begin perform set_config('anexo.e296_install', '', false); end $sw$;
-- the guard is attacked once with the switch off
do $a$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'closed_ddl296' and evtenabled = 'A') then
    perform pg_temp.e296_no('alter table public.account_profiles disable trigger aa_closed296', 'refused: the wall of the profiles is switched off');
    perform pg_temp.e296_no('alter table public.billing_intents disable trigger aa_closed296', 'refused: the wall of the payments is switched off');
    perform pg_temp.e296_no('drop trigger aa_closed296 on public.account_phones', 'refused: the wall of the numbers is dropped');
    perform pg_temp.e296_no('grant select on public.closed_refusals296 to authenticated', 'refused: a browser right on the counts');
    perform pg_temp.e296_no('grant execute on function public.closed_add296(jsonb, boolean) to service_role', 'refused: the list gets a second door');
    perform pg_temp.e296_no('create or replace function public.closed_country296(p text) returns text language sql stable as ''select null::text''', 'refused: the rule is replaced');
    perform pg_temp.e296_no('drop table public.closed_countries296', 'refused: the list is dropped');
  end if;
  perform pg_temp.e296_ok((select count(*) from public.closed_drift296()) = 0 and (select count(*) from public.signup_drift295()) = 0, 'nothing is open at the end');
end $a$;
-- the last word on rights stands after everything that made or tried to make a function: nobody but the engine keeps a door
do $r$ declare p text; ro text; begin
  select coalesce(string_agg(', ' || quote_ident(rolname), ''), '') into ro from pg_roles where rolname in ('anon', 'authenticated');
  select string_agg(x.oid::regprocedure::text, ', ') into p from pg_proc x where x.pronamespace = 'public'::regnamespace and x.proname ~ '^closed_[a-z_]*296$';
  perform pg_temp.e296_ddl('revoke all on function ' || p || ' from public' || ro);
end $r$;
select 'E296 installed' as result, public.closed_census296() as census;
