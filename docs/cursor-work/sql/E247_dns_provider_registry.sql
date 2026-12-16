
-- E247 DNS PROVIDER REGISTRY: WHICH REGISTRAR OR DNS HOST CARRIES A CUSTOMER DOMAIN, FROM ITS OWN NAMESERVERS; ONE WALLED TABLE, ONE DOOR, ONE MATCHER,
--   NO MATCH = THE CUSTOMER DOES IT BY HAND (THE GENERAL STEPS STAY)
--   (awam, phase P9 AW-ONB > AW-DOMAIN-SETUP (S1) > step AW-DNS-PROVIDERS, the Domains page step 2 "add the records at your DNS provider"; no new number;
--   16 Dec 2026; his 21:54 words: YEH EK SQL ADD KERNA HAI KE JAB BHI DNS IN REGISTERED COMPANIES SE HOGA AGAR USER KE PASS IN MAIN SE NAHI TOH WOH MANUALLY
--   KARAY GA; OLD SQL READ KERO, EDIT KERO YA OLD SQL KA REFRENCE DO; 900+ LINES; RULE 52; WEB SEARCH SE BHI LO; GATES KO LIST DO; YEH LIST SAB PACKAGES KE LIYE
--   MANDATORY HAIN. Columns of his note: slug, display_name, ns_patterns, login_url (strictly HTTPS, allowlisted), is_active (on or off without a code change).)
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E247.sql
-- SCHEMA-FIRST: read before writing: E15 public.org_domains (id, org_id, domain lower-case with its own closed shape, status pending | verified | removed, the five ticks;
--   the domain shape regex of E15 is reused here for every nameserver name), E243 (the Rust door mail.domains.lookup asks the server's OWN resolver and the domain's OWN
--   nameservers for NS, and the Domains page reads them; this file gives that answer a home in the database), E225 public.org_ledger_append225 + public.org_system_ledger225
--   (kind closed to ^[a-z][a-z0-9_.]{2,63}$, SHA-256 AND SHA-512 double chain checked when written), E246 (one rule, one door with a dry run, walls ENABLE ALWAYS, DDL guard,
--   install line), and the screen src/routes/app.domains.tsx (a fixed list NS_HINTS of five name patterns and four tabs; it stays as it is, this file is the data it can read).
-- WHAT WAS MISSING: the list of providers lived only as five fixed lines in one screen file. A new provider meant a code change and an install; nothing recorded which
--   provider a customer's domain sits at; nothing kept a broad pattern ("*.com") or a login link to another host out; no package had it as data.
-- WHAT THIS FILE DOES: public.dns_providers247 = one row per provider (his columns plus kind, home_domains, evidence, row hashes), written ONLY through the door
--   dns_provider_set247 (dry run by default, one E225 ledger line per real change, refusals answered as data); a BEFORE wall that keeps every pattern narrow, every login
--   link HTTPS on the provider's own domain, and every banned vendor out (checked by the SHA-256 of each word, so no banned name is ever written in a file); a matcher
--   dns_provider_match247 that reads a domain's nameservers and answers match | partial | mixed | none (none or mixed = the customer does it by hand);
--   public.dns_provider_seen247 = append-only record of which provider a company domain was seen at (only a change is written; the nameserver list is kept only as SHA-256);
--   a census (two active providers may never claim the same nameserver; numbers per provider for the Hub, never a company name); a DDL guard; a rolled-back selftest
--   with refusals; the install line with SHA-256 AND SHA-512.
-- ADVANCE-RESEARCH: [AW-DNS-PROVIDERS] web search 16 Dec 2026 (pages read, nothing copied): docs.hetzner.com "authoritative name servers" (primary hydrogen.ns.hetzner.com,
--   oxygen.ns.hetzner.com, helium.ns.hetzner.de; secondary ns1.first-ns.de, robotns2.second-ns.de, robotns3.second-ns.com; konsoleH ns1.your-server.de, ns.second-ns.com,
--   ns3.second-ns.de: his note said robot-ns*.second-ns.de, CORRECTED here to the published names); kb.porkbun.com (curitiba, fortaleza, maceio, salvador .ns.porkbun.com);
--   hostinger.com support (ns1.dns-parking.com, ns2.dns-parking.com, pixel.dns-parking.com). Dynadot's pages read did NOT name its nameservers, so that row stays OFF until
--   proven. DNS names compare case-insensitively and a trailing root dot means the same name (RFC 4343, RFC 1034): both are normalised before any match.
--   NOT APPLIED, TOLD: Domain Connect (a provider template for one-click records) is phase AW-DOMAIN-B, not this file; a row for the vendor named in his own ban list is
--   refused by this file even though it was in his note (his 13 Nov law); IDN nameserver names (non-ASCII) are refused, only the ASCII form is accepted.
-- RULE 52: S = every real change of a provider row is one line on the E225 governance chain (org_ledger_append225: SHA-256 AND SHA-512 double chain checked when written,
--   head signed Ed25519 AND ML-DSA-65 by the Rust signer); every row carries the SHA-256 AND SHA-512 of its own canonical text; the install line carries both hashes of the
--   bodies; M = not applicable; L = forced RLS with RESTRICTIVE deny for the client roles, walls ENABLE ALWAYS, writes only through the door, advisory lock, dry-run default,
--   overlap census, DDL guard, rolled-back selftest with refusals.
-- E-SERIES-READ: E15 (org_domains and its domain shape; taken: the same label rule for nameserver names, and the seen record follows org_domains by id, on delete cascade),
--   E225 (org_ledger_append225 and org_system_ledger225; taken for the change lines and the install line, kind dns.provider), E228 (walls and ledger triggers on plan tables;
--   taken: a write that changes nothing writes no line), E230 (one door, dry run by default, read back; taken as the door pattern), E240 and E244 (pure rule + BEFORE wall with
--   its own SQLSTATE + install switch; taken as the wall pattern, SQLSTATE P0E47), E243 (the domain proof door reads the domain's own nameservers; taken: the matcher reads
--   exactly that answer, nothing is asked from an outside DNS service), E246 (the closest sister file; taken: audit, guard, selftest and install shape).

set search_path = public, extensions, pg_temp;
select set_config('anexo.e247_install', 'on', false);

-- 0. what this file needs (stops with one plain line, nothing changed)
do $pre$
begin
  if to_regclass('public.org_domains') is null then raise exception 'E247: public.org_domains is missing (E15 first); nothing was changed'; end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E247: E225 is missing (org_ledger_append225); nothing was changed'; end if;
  if to_regprocedure('extensions.digest(text,text)') is null and to_regprocedure('public.digest(text,text)') is null then
    raise exception 'E247: pgcrypto digest() is missing; nothing was changed';
  end if;
end $pre$;

-- 1. PURE RULES (immutable; no table is read)

-- 1a. one DNS name in its canonical form: lower case, no trailing root dot, ASCII labels only (E15 label shape). NULL when the text is not a DNS name.
create or replace function public.dns_name_norm247(_n text)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select case
    when x is null or x = '' or length(x) > 253 then null
    when x ~ '^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)+$' then x
    else null end
  from (select regexp_replace(lower(btrim(coalesce(_n, ''))), '\.$', '') as x) s
$$;

-- 1b. the pattern shape: labels of [a-z0-9-] where a '*' stands for one or more such characters inside ONE label. Never too broad:
--     2 to 10 labels, the last label (the top level) has no '*', at most one '*' per label and two in all, at least 6 fixed characters after the first label
--     ("*.com", "*.*.com", "*.co.uk" and "a*.b.io" are refused; "ns*.domaincontrol.com", "ns-*.awsdns-*.co.uk", "dns*.ovh.net" pass).
create or replace function public.dns_pattern_ok247(_p text)
returns boolean language plpgsql immutable parallel safe set search_path = pg_catalog as $$
declare labels text[]; l text; stars int := 0; fixed_tail int := 0; i int;
begin
  if _p is null or _p = '' or length(_p) > 253 or _p <> lower(_p) or _p ~ '\.$' then return false; end if;
  labels := string_to_array(_p, '.');
  if array_length(labels, 1) < 2 or array_length(labels, 1) > 10 then return false; end if;
  for i in 1 .. array_length(labels, 1) loop
    l := labels[i];
    if l = '' or length(l) > 63 or l !~ '^[a-z0-9*-]+$' then return false; end if;
    if length(l) - length(replace(l, '*', '')) > 1 then return false; end if;
    stars := stars + (length(l) - length(replace(l, '*', '')));
    if l <> '*' and l !~ '\*' and (l ~ '^-' or l ~ '-$') then return false; end if;
    if i > 1 then fixed_tail := fixed_tail + length(replace(replace(l, '*', ''), '-', '')); end if;
  end loop;
  if labels[array_length(labels, 1)] !~ '^[a-z0-9]{2,63}$' then return false; end if;
  if stars > 2 or fixed_tail < 6 then return false; end if;
  return true;
end $$;

-- 1c. the pattern as an anchored regular expression ('.' literal, '*' = one or more of [a-z0-9-], never a dot)
create or replace function public.dns_pattern_regex247(_p text)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select case when public.dns_pattern_ok247(_p)
              then '^' || replace(replace(_p, '.', '\.'), '*', '[a-z0-9-]+') || '$'
              else null end
$$;

-- 1d. does one nameserver name fall under one pattern (both normalised; a bad name or a bad pattern never matches)
create or replace function public.dns_pattern_hit247(_p text, _host text)
returns boolean language sql immutable parallel safe set search_path = pg_catalog as $$
  select coalesce(public.dns_name_norm247(_host) ~ public.dns_pattern_regex247(_p), false)
$$;

-- 1e. a sample name a pattern covers ('*' -> 'abc'); used by the overlap census to ask "would another provider claim this name too?"
create or replace function public.dns_pattern_sample247(_p text)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select case when public.dns_pattern_ok247(_p) then replace(_p, '*', 'abc') else null end
$$;

-- 1f. the host of an https link; NULL when the link is not the strict shape (https only, no user part, no port, no query, no fragment, no space)
create or replace function public.dns_url_host247(_u text)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select case when _u ~ '^https://[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)+(/[A-Za-z0-9._~/%-]*)?$'
              then substring(_u from '^https://([^/]+)') else null end
$$;

-- 1g. the login link is allowed only on one of the provider's own domains (the host is that domain or one of its sub-names). NULL link = name only, allowed.
create or replace function public.dns_url_ok247(_u text, _home text[])
returns boolean language sql immutable parallel safe set search_path = pg_catalog as $$
  select _u is null or (
    public.dns_url_host247(_u) is not null
    and exists (select 1 from unnest(coalesce(_home, array[]::text[])) h
                 where public.dns_name_norm247(h) is not null
                   and (public.dns_url_host247(_u) = public.dns_name_norm247(h) or public.dns_url_host247(_u) like '%.' || public.dns_name_norm247(h))))
$$;

-- 1h. the words of a text (lower case, split on anything that is not a letter or a digit), for the banned-vendor check
create or replace function public.dns_words247(_t text)
returns text[] language sql immutable parallel safe set search_path = pg_catalog as $$
  select coalesce(array_agg(w) filter (where w <> ''), array[]::text[])
    from regexp_split_to_table(lower(coalesce(_t, '')), '[^a-z0-9]+') w
$$;

-- 1i. the verdict over a set of nameservers: how many of them one provider covers decides; the screen uses only 'match'
create or replace function public.dns_verdict247(_matched int, _total int, _other int)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select case
    when coalesce(_total, 0) = 0 then 'none'
    when coalesce(_other, 0) > 0 and coalesce(_matched, 0) > 0 then 'mixed'
    when _matched = _total then 'match'
    when _matched > 0 then 'partial'
    else 'none' end
$$;

revoke all on function public.dns_name_norm247(text) from public, anon, authenticated;
revoke all on function public.dns_pattern_ok247(text) from public, anon, authenticated;
revoke all on function public.dns_pattern_regex247(text) from public, anon, authenticated;
revoke all on function public.dns_pattern_hit247(text, text) from public, anon, authenticated;
revoke all on function public.dns_pattern_sample247(text) from public, anon, authenticated;
revoke all on function public.dns_url_host247(text) from public, anon, authenticated;
revoke all on function public.dns_url_ok247(text, text[]) from public, anon, authenticated;
revoke all on function public.dns_words247(text) from public, anon, authenticated;
revoke all on function public.dns_verdict247(int, int, int) from public, anon, authenticated;

-- 2. TABLES

-- 2a. the banned words, only as SHA-256 (his 13 Nov law: the banned vendor is never written in any file). Append-only: a ban is never lifted by a statement.
create table if not exists public.dns_provider_ban247 (
  word_sha256 text primary key check (word_sha256 ~ '^[0-9a-f]{64}$'),
  source      text not null check (length(source) between 3 and 200),
  added_at    timestamptz not null default clock_timestamp()
);

-- 2b. the providers (his columns: slug, display_name, ns_patterns, login_url, is_active; plus kind, home_domains, evidence, order, row hashes)
create table if not exists public.dns_providers247 (
  slug          text primary key check (slug ~ '^[a-z0-9][a-z0-9-]{1,39}$'),
  display_name  text not null check (length(btrim(display_name)) between 2 and 80 and display_name !~ '[<>"`]'),
  kind          text not null check (kind in ('registrar', 'dns_host', 'cloud_dns', 'hosting')),
  ns_patterns   text[] not null check (cardinality(ns_patterns) between 1 and 16),
  home_domains  text[] not null check (cardinality(home_domains) between 1 and 8),
  login_url     text check (login_url is null or length(login_url) <= 300),
  is_active     boolean not null default false,
  evidence      text not null check (length(btrim(evidence)) between 10 and 400),
  sort_order    integer not null default 100 check (sort_order between 0 and 10000),
  row_sha256    text not null check (row_sha256 ~ '^[0-9a-f]{64}$'),
  row_sha512    text not null check (row_sha512 ~ '^[0-9a-f]{128}$'),
  created_at    timestamptz not null default clock_timestamp(),
  updated_at    timestamptz not null default clock_timestamp()
);

-- 2c. which provider a company domain was seen at (append-only; a row only when the answer CHANGES; the nameserver list only as SHA-256)
create table if not exists public.dns_provider_seen247 (
  id          bigint generated always as identity primary key,
  domain_id   uuid not null references public.org_domains(id) on delete cascade,
  org_id      uuid not null,
  slug        text references public.dns_providers247(slug),
  verdict     text not null check (verdict in ('match', 'partial', 'mixed', 'none')),
  ns_sha256   text not null check (ns_sha256 ~ '^[0-9a-f]{64}$'),
  matched     integer not null check (matched >= 0),
  total       integer not null check (total between 0 and 64 and matched <= total),
  seen_at     timestamptz not null default clock_timestamp(),
  check ((verdict = 'match') = (slug is not null and matched = total and total > 0))
);
create index if not exists dns_provider_seen247_domain on public.dns_provider_seen247 (domain_id, id desc);

-- 2d. the canonical text of a row (the order of every array is kept; this text is what the row hashes and the ledger line cover)
create or replace function public.dns_provider_canon247(_slug text, _name text, _kind text, _ns text[], _home text[], _url text, _active boolean, _evidence text, _sort integer)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select concat_ws(E'\n', 'dns-provider-v1', _slug, _name, _kind, array_to_string(_ns, ','), array_to_string(_home, ','),
                   coalesce(_url, '-'), case when _active then 'on' else 'off' end, _evidence, _sort::text)
$$;
revoke all on function public.dns_provider_canon247(text, text, text, text[], text[], text, boolean, text, integer) from public, anon, authenticated;

-- 2e. no client role may read or write any of the three tables; the service role reads through the functions below
do $acl$
declare t text;
begin
  foreach t in array array['dns_provider_ban247', 'dns_providers247', 'dns_provider_seen247'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    execute format('revoke all on table public.%I from public, anon, authenticated', t);
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_deny_clients') then
      if exists (select 1 from pg_roles where rolname = 'authenticated') and exists (select 1 from pg_roles where rolname = 'anon') then
        execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_clients', t);
      end if;
    end if;
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_owner_all') then
      execute format('create policy %I on public.%I as permissive for all to current_user using (true) with check (true)', t || '_owner_all', t);
    end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'revoke all on table public.dns_provider_ban247, public.dns_providers247, public.dns_provider_seen247 from service_role';
  end if;
end $acl$;

-- 3. THE BANNED-VENDOR CHECK: a word of the row whose SHA-256 is on the ban list refuses the row (slug, name, patterns, home domains, link)
create or replace function public.dns_banned_word247(_texts text[])
returns boolean language sql stable security definer set search_path = public, extensions, pg_temp as $$
  select exists (
    select 1
      from unnest(coalesce(_texts, array[]::text[])) t,
           unnest(public.dns_words247(t)) w
      join public.dns_provider_ban247 b on b.word_sha256 = encode(extensions.digest(w, 'sha256'), 'hex'))
$$;
revoke all on function public.dns_banned_word247(text[]) from public, anon, authenticated;

-- 4. THE WALLS (own SQLSTATE P0E47, ENABLE ALWAYS)

-- 4a. the provider row: written only through the door; every pattern narrow; the link strict and on the provider's own domain; no banned word; the hashes are the
--     database's own (whatever a writer sends is replaced); a row is never deleted (switch it off with is_active false); slug never changes
create or replace function public.dns_providers_wall247()
returns trigger language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare p text; canon text; normed text[];
begin
  if tg_op = 'DELETE' then
    raise exception 'dns_provider_refused: a provider row is never deleted; switch it off (is_active false) through dns_provider_set247'
      using errcode = 'P0E47';
  end if;
  if coalesce(current_setting('anexo.dns247_door', true), '') <> 'on' then
    raise exception 'dns_provider_refused: provider rows are written only through dns_provider_set247 (one ledger line per change)'
      using errcode = 'P0E47';
  end if;
  if tg_op = 'UPDATE' and new.slug is distinct from old.slug then
    raise exception 'dns_provider_refused: a slug never changes (%); retire the row and add a new one', old.slug using errcode = 'P0E47';
  end if;
  foreach p in array new.ns_patterns loop
    if not public.dns_pattern_ok247(p) then
      raise exception 'dns_provider_refused: the nameserver pattern % is not allowed (too broad or not a DNS name)', coalesce(p, 'NULL') using errcode = 'P0E47';
    end if;
  end loop;
  if (select count(distinct x) from unnest(new.ns_patterns) x) <> cardinality(new.ns_patterns) then
    raise exception 'dns_provider_refused: a pattern is listed twice for %', new.slug using errcode = 'P0E47';
  end if;
  select array_agg(public.dns_name_norm247(h) order by o) into normed from unnest(new.home_domains) with ordinality u(h, o);
  if exists (select 1 from unnest(normed) x where x is null) or (select count(distinct x) from unnest(normed) x) <> cardinality(normed) then
    raise exception 'dns_provider_refused: a home domain of % is not a DNS name or is listed twice', new.slug using errcode = 'P0E47';
  end if;
  new.home_domains := normed;
  if not public.dns_url_ok247(new.login_url, new.home_domains) then
    raise exception 'dns_provider_refused: the login link of % must be https, with no user part, port, query or fragment, on one of its own domains (%)',
      new.slug, array_to_string(new.home_domains, ', ') using errcode = 'P0E47';
  end if;
  if public.dns_banned_word247(array[new.slug, new.display_name, coalesce(new.login_url, ''), array_to_string(new.ns_patterns, ' '), array_to_string(new.home_domains, ' ')]) then
    raise exception 'dns_provider_refused: % carries a word on the banned vendor list (his 13 Nov 2026 law)', new.slug using errcode = 'P0E47';
  end if;
  canon := public.dns_provider_canon247(new.slug, new.display_name, new.kind, new.ns_patterns, new.home_domains, new.login_url, new.is_active, new.evidence, new.sort_order);
  new.row_sha256 := encode(extensions.digest(canon, 'sha256'), 'hex');
  new.row_sha512 := encode(extensions.digest(canon, 'sha512'), 'hex');
  if tg_op = 'UPDATE' then new.created_at := old.created_at; end if;
  new.updated_at := clock_timestamp();
  return new;
end $$;

-- 4b. the ban list and the seen record: add only (a ban is never lifted, a seen line is never changed); truncate refused on all three tables
create or replace function public.dns_append_only247()
returns trigger language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then
    raise exception 'dns_provider_refused: % may not be truncated', tg_table_name using errcode = 'P0E47';
  end if;
  raise exception 'dns_provider_refused: % is append-only (% refused)', tg_table_name, lower(tg_op) using errcode = 'P0E47';
end $$;

-- 4c. a seen line may only be written by its door, and its slug must be an ACTIVE provider when the verdict is match
create or replace function public.dns_seen_wall247()
returns trigger language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if coalesce(current_setting('anexo.dns247_seen_door', true), '') <> 'on' then
    raise exception 'dns_provider_refused: seen lines are written only through dns_provider_seen_record247' using errcode = 'P0E47';
  end if;
  if new.slug is not null and not exists (select 1 from public.dns_providers247 p where p.slug = new.slug and p.is_active) then
    raise exception 'dns_provider_refused: % is not an active provider', new.slug using errcode = 'P0E47';
  end if;
  new.seen_at := clock_timestamp();
  return new;
end $$;

revoke all on function public.dns_providers_wall247() from public, anon, authenticated;
revoke all on function public.dns_append_only247() from public, anon, authenticated;
revoke all on function public.dns_seen_wall247() from public, anon, authenticated;

do $walls$
begin
  drop trigger if exists dns_providers_wall247 on public.dns_providers247;
  create trigger dns_providers_wall247 before insert or update or delete on public.dns_providers247 for each row execute function public.dns_providers_wall247();
  alter table public.dns_providers247 enable always trigger dns_providers_wall247;
  drop trigger if exists dns_providers_trunc247 on public.dns_providers247;
  create trigger dns_providers_trunc247 before truncate on public.dns_providers247 for each statement execute function public.dns_append_only247();
  alter table public.dns_providers247 enable always trigger dns_providers_trunc247;

  drop trigger if exists dns_ban_frozen247 on public.dns_provider_ban247;
  create trigger dns_ban_frozen247 before update or delete on public.dns_provider_ban247 for each row execute function public.dns_append_only247();
  alter table public.dns_provider_ban247 enable always trigger dns_ban_frozen247;
  drop trigger if exists dns_ban_trunc247 on public.dns_provider_ban247;
  create trigger dns_ban_trunc247 before truncate on public.dns_provider_ban247 for each statement execute function public.dns_append_only247();
  alter table public.dns_provider_ban247 enable always trigger dns_ban_trunc247;

  drop trigger if exists dns_seen_wall247 on public.dns_provider_seen247;
  create trigger dns_seen_wall247 before insert on public.dns_provider_seen247 for each row execute function public.dns_seen_wall247();
  alter table public.dns_provider_seen247 enable always trigger dns_seen_wall247;
  drop trigger if exists dns_seen_frozen247 on public.dns_provider_seen247;
  create trigger dns_seen_frozen247 before update on public.dns_provider_seen247 for each row execute function public.dns_append_only247();
  alter table public.dns_provider_seen247 enable always trigger dns_seen_frozen247;
  drop trigger if exists dns_seen_trunc247 on public.dns_provider_seen247;
  create trigger dns_seen_trunc247 before truncate on public.dns_provider_seen247 for each statement execute function public.dns_append_only247();
  alter table public.dns_provider_seen247 enable always trigger dns_seen_trunc247;
end $walls$;
-- note: a seen line is removed only by the on delete cascade of its company domain (E15: a removed company takes its rows with it); a plain delete statement is refused
create or replace function public.dns_seen_nodelete247()
returns trigger language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if pg_trigger_depth() > 1 then return old; end if;  -- the cascade of org_domains reaches here inside another trigger depth
  raise exception 'dns_provider_refused: a seen line is never deleted by a statement' using errcode = 'P0E47';
end $$;
revoke all on function public.dns_seen_nodelete247() from public, anon, authenticated;
drop trigger if exists dns_seen_nodelete247 on public.dns_provider_seen247;
create trigger dns_seen_nodelete247 before delete on public.dns_provider_seen247 for each row execute function public.dns_seen_nodelete247();
alter table public.dns_provider_seen247 enable always trigger dns_seen_nodelete247;

-- 5. THE BAN LIST SEED (his VENDOR-BAN-LIST.json, as SHA-256 only)
insert into public.dns_provider_ban247 (word_sha256, source)
values ('738e22f0acab814cc0c6a9dfdd1c6a193ea278e48b07f070784d608243e68d8c', 'docs/claude/VENDOR-BAN-LIST.json banned[0], his 13 Nov 2026 21:54 and 21:59 law')
on conflict (word_sha256) do nothing;

-- 6. THE DOOR: add or change one provider. DRY RUN by default; refusals as data; one ledger line per real change; read back.
create or replace function public.dns_provider_set247(
  _slug text, _name text, _kind text, _ns text[], _home text[], _url text, _active boolean, _evidence text, _sort integer default 100, _apply boolean default false)
returns table (slug text, action text, detail text)
language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare cur public.dns_providers247; existed boolean := false; s text := lower(btrim(coalesce(_slug, ''))); canon text; p text; reason text := null; ns_clean text[]; home_clean text[];
begin
  perform pg_advisory_xact_lock(hashtext('dns_providers247'));
  slug := s;
  -- the same checks as the wall, answered as data (the wall stays the last word)
  if s !~ '^[a-z0-9][a-z0-9-]{1,39}$' then reason := 'bad_slug';
  elsif _name is null or length(btrim(_name)) not between 2 and 80 or _name ~ '[<>"`]' then reason := 'bad_name';
  elsif _kind is null or _kind not in ('registrar', 'dns_host', 'cloud_dns', 'hosting') then reason := 'bad_kind';
  elsif _ns is null or cardinality(_ns) not between 1 and 16 then reason := 'patterns_1_to_16';
  elsif _home is null or cardinality(_home) not between 1 and 8 then reason := 'home_domains_1_to_8';
  elsif _evidence is null or length(btrim(_evidence)) not between 10 and 400 then reason := 'evidence_10_to_400_characters';
  elsif _active is null then reason := 'active_must_be_true_or_false';
  end if;
  if reason is null then
    ns_clean := array(select lower(btrim(x)) from unnest(_ns) with ordinality u(x, o) order by o);
    foreach p in array ns_clean loop
      if not public.dns_pattern_ok247(p) then reason := 'pattern_not_allowed:' || coalesce(p, 'NULL'); exit; end if;
    end loop;
  end if;
  if reason is null then
    home_clean := array(select public.dns_name_norm247(x) from unnest(_home) with ordinality u(x, o) order by o);
    if exists (select 1 from unnest(home_clean) x where x is null) then reason := 'home_domain_not_a_dns_name';
    elsif not public.dns_url_ok247(_url, home_clean) then reason := 'login_link_not_https_on_own_domain';
    elsif public.dns_banned_word247(array[s, _name, coalesce(_url, ''), array_to_string(ns_clean, ' '), array_to_string(home_clean, ' ')]) then reason := 'banned_vendor';
    end if;
  end if;
  if reason is not null then
    action := 'refused'; detail := reason; return next; return;
  end if;

  canon := public.dns_provider_canon247(s, btrim(_name), _kind, ns_clean, home_clean, _url, _active, btrim(_evidence), coalesce(_sort, 100));
  select * into cur from public.dns_providers247 d where d.slug = s;
  existed := found;
  -- 'same' is decided from the row's REAL columns AND its stored hashes (a row changed behind the wall, or with hashes that no longer fit, is repaired, never called same)
  if existed and public.dns_provider_canon247(cur.slug, cur.display_name, cur.kind, cur.ns_patterns, cur.home_domains, cur.login_url, cur.is_active, cur.evidence, cur.sort_order) = canon
     and cur.row_sha256 = encode(extensions.digest(canon, 'sha256'), 'hex') and cur.row_sha512 = encode(extensions.digest(canon, 'sha512'), 'hex') then
    action := 'same'; detail := 'nothing to change'; return next; return;
  end if;
  action := case when existed then 'change' else 'add' end;
  detail := case when existed then
              concat_ws('; ',
                case when cur.display_name is distinct from btrim(_name) then 'name' end,
                case when cur.kind is distinct from _kind then 'kind' end,
                case when cur.ns_patterns is distinct from ns_clean then 'patterns' end,
                case when cur.home_domains is distinct from home_clean then 'home domains' end,
                case when cur.login_url is distinct from _url then 'login link' end,
                case when cur.is_active is distinct from _active then case when _active then 'switched on' else 'switched off' end end,
                case when cur.evidence is distinct from btrim(_evidence) then 'evidence' end,
                case when cur.sort_order is distinct from coalesce(_sort, 100) then 'order' end)
            else 'new provider ' || btrim(_name) end;
  if not _apply then
    action := 'dry-run:' || action; return next; return;
  end if;

  perform set_config('anexo.dns247_door', 'on', true);
  if existed then
    update public.dns_providers247 d set display_name = btrim(_name), kind = _kind, ns_patterns = ns_clean, home_domains = home_clean, login_url = _url,
           is_active = _active, evidence = btrim(_evidence), sort_order = coalesce(_sort, 100)
     where d.slug = s;
  else
    insert into public.dns_providers247 (slug, display_name, kind, ns_patterns, home_domains, login_url, is_active, evidence, sort_order, row_sha256, row_sha512)
    values (s, btrim(_name), _kind, ns_clean, home_clean, _url, _active, btrim(_evidence), coalesce(_sort, 100), repeat('0', 64), repeat('0', 128));
  end if;
  perform set_config('anexo.dns247_door', 'off', true);

  -- read back: the row now holds exactly the canonical text the line names
  select * into cur from public.dns_providers247 d where d.slug = s;
  if cur.row_sha256 <> encode(extensions.digest(canon, 'sha256'), 'hex') or cur.row_sha512 <> encode(extensions.digest(canon, 'sha512'), 'hex') then
    raise exception 'E247: the provider row % does not read back as written; nothing was changed', s;
  end if;
  perform public.org_ledger_append225('dns.provider', s, jsonb_build_object('action', action, 'what', detail, 'active', _active,
            'sha256', cur.row_sha256, 'sha512', cur.row_sha512));
  return next;
end $$;
revoke all on function public.dns_provider_set247(text, text, text, text[], text[], text, boolean, text, integer, boolean) from public, anon, authenticated;

-- 7. THE MATCHER: a domain's nameservers in, the provider out. Only ACTIVE rows count. The provider that covers the most names wins; when every name is covered by
--    one provider the verdict is match (the screen opens that provider); a set split between providers is mixed, a set no provider covers is none: both = by hand.
create or replace function public.dns_provider_match247(_ns text[])
returns table (slug text, display_name text, login_url text, matched integer, total integer, verdict text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare names text[]; best record; others integer;
begin
  names := array(select distinct n from (select public.dns_name_norm247(x) as n from unnest(coalesce(_ns, array[]::text[])) x) s where n is not null order by n);
  total := coalesce(cardinality(names), 0);
  if total = 0 or total > 64 then
    slug := null; display_name := null; login_url := null; matched := 0; total := least(total, 64); verdict := 'none'; return next; return;
  end if;
  select p.slug as s, p.display_name as d, p.login_url as u, p.sort_order as o,
         (select count(*) from unnest(names) n where exists (select 1 from unnest(p.ns_patterns) q where public.dns_pattern_hit247(q, n)))::int as hits
    into best
    from public.dns_providers247 p
   where p.is_active
   order by hits desc, p.sort_order, p.slug
   limit 1;
  if best is null or best.hits = 0 then
    slug := null; display_name := null; login_url := null; matched := 0; verdict := 'none'; return next; return;
  end if;
  -- names covered by ANOTHER active provider (and not by the best one)
  select count(*)::int into others
    from unnest(names) n
   where not exists (select 1 from public.dns_providers247 p, unnest(p.ns_patterns) q where p.slug = best.s and public.dns_pattern_hit247(q, n))
     and exists (select 1 from public.dns_providers247 p, unnest(p.ns_patterns) q where p.is_active and p.slug <> best.s and public.dns_pattern_hit247(q, n));
  matched := best.hits;
  verdict := public.dns_verdict247(matched, total, others);
  if verdict = 'match' then
    slug := best.s; display_name := best.d; login_url := best.u;
  else
    -- partial or mixed: the hint is not given as a fact; the screen shows the general steps
    slug := null; display_name := null; login_url := null;
  end if;
  return next;
end $$;
revoke all on function public.dns_provider_match247(text[]) from public, anon, authenticated;

-- 8. THE SEEN DOOR: the Rust lookup of a company domain calls this with the nameservers it read from the domain's OWN nameservers (E243); a line is written only
--    when the answer changes; the nameserver list is kept only as SHA-256 of its sorted, normalised names. Refusals as data.
create or replace function public.dns_provider_seen_record247(_domain_id uuid, _ns text[])
returns table (slug text, display_name text, login_url text, verdict text, written boolean, refused text)
language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare d record; m record; h text; last_row public.dns_provider_seen247;
begin
  written := false; refused := null; slug := null; display_name := null; login_url := null; verdict := 'none';
  if _domain_id is null then refused := 'domain_required'; return next; return; end if;
  select od.id, od.org_id, od.status into d from public.org_domains od where od.id = _domain_id;
  if not found then refused := 'unknown_domain'; return next; return; end if;
  if d.status = 'removed' then refused := 'domain_removed'; return next; return; end if;
  if coalesce(cardinality(_ns), 0) > 64 then refused := 'too_many_nameservers'; return next; return; end if;
  select * into m from public.dns_provider_match247(_ns);
  slug := m.slug; display_name := m.display_name; login_url := m.login_url; verdict := m.verdict;
  h := encode(extensions.digest(coalesce((select string_agg(n, ',' order by n) from (select distinct public.dns_name_norm247(x) as n from unnest(coalesce(_ns, array[]::text[])) x) s
                                           where n is not null), ''), 'sha256'), 'hex');
  perform pg_advisory_xact_lock(hashtextextended('dns_provider_seen247:' || _domain_id::text, 0));
  select * into last_row from public.dns_provider_seen247 s where s.domain_id = _domain_id order by s.id desc limit 1;
  if found and last_row.slug is not distinct from m.slug and last_row.verdict = m.verdict and last_row.ns_sha256 = h then
    return next; return;
  end if;
  perform set_config('anexo.dns247_seen_door', 'on', true);
  insert into public.dns_provider_seen247 (domain_id, org_id, slug, verdict, ns_sha256, matched, total)
  values (_domain_id, d.org_id, m.slug, m.verdict, h, m.matched, m.total);
  perform set_config('anexo.dns247_seen_door', 'off', true);
  written := true;
  return next;
end $$;
revoke all on function public.dns_provider_seen_record247(uuid, text[]) from public, anon, authenticated;

-- 9. READERS AND CENSUS

-- 9a. the active list (what a screen or the Rust lookup may cache): never the evidence or the hashes, only what helps a customer
create or replace function public.dns_provider_list247()
returns table (slug text, display_name text, kind text, ns_patterns text[], login_url text, sort_order integer)
language sql stable security definer set search_path = public, pg_temp as $$
  select p.slug, p.display_name, p.kind, p.ns_patterns, p.login_url, p.sort_order
    from public.dns_providers247 p where p.is_active order by p.sort_order, p.slug
$$;

-- 9b. OVERLAP: two ACTIVE providers that claim the same nameserver name (checked on a sample name of every pattern). MUST BE EMPTY.
create or replace function public.dns_provider_overlap247()
returns table (slug_a text, pattern_a text, slug_b text, pattern_b text)
language sql stable security definer set search_path = public, pg_temp as $$
  select a.slug, pa, b.slug, pb
    from public.dns_providers247 a, unnest(a.ns_patterns) pa,
         public.dns_providers247 b, unnest(b.ns_patterns) pb
   where a.is_active and b.is_active and a.slug < b.slug
     and (public.dns_pattern_hit247(pb, public.dns_pattern_sample247(pa)) or public.dns_pattern_hit247(pa, public.dns_pattern_sample247(pb)))
$$;

-- 9c. DRIFT: any row the wall would refuse today (a pattern, a link, a banned word, hashes that do not match the row). MUST BE EMPTY.
create or replace function public.dns_provider_drift247()
returns table (slug text, problem text)
language sql stable security definer set search_path = public, extensions, pg_temp as $$
  select p.slug, 'pattern not allowed: ' || q from public.dns_providers247 p, unnest(p.ns_patterns) q where not public.dns_pattern_ok247(q)
  union all
  select p.slug, 'login link not https on its own domain' from public.dns_providers247 p where not public.dns_url_ok247(p.login_url, p.home_domains)
  union all
  select p.slug, 'banned vendor word' from public.dns_providers247 p
   where public.dns_banned_word247(array[p.slug, p.display_name, coalesce(p.login_url, ''), array_to_string(p.ns_patterns, ' '), array_to_string(p.home_domains, ' ')])
  union all
  select p.slug, 'row hashes do not match the row' from public.dns_providers247 p
   where p.row_sha256 <> encode(extensions.digest(public.dns_provider_canon247(p.slug, p.display_name, p.kind, p.ns_patterns, p.home_domains, p.login_url, p.is_active, p.evidence, p.sort_order), 'sha256'), 'hex')
      or p.row_sha512 <> encode(extensions.digest(public.dns_provider_canon247(p.slug, p.display_name, p.kind, p.ns_patterns, p.home_domains, p.login_url, p.is_active, p.evidence, p.sort_order), 'sha512'), 'hex')
$$;

-- 9d. numbers for the Hub (counts only, never a company or a domain): the latest answer of every live company domain, per provider, plus "by hand"
create or replace function public.dns_provider_counts247()
returns table (provider text, domains bigint)
language sql stable security definer set search_path = public, pg_temp as $$
  with latest as (
    select distinct on (s.domain_id) s.domain_id, s.slug, s.verdict
      from public.dns_provider_seen247 s
      join public.org_domains od on od.id = s.domain_id and od.status <> 'removed'
     order by s.domain_id, s.id desc)
  select coalesce(l.slug, 'by hand (' || l.verdict || ')'), count(*) from latest l group by 1 order by 2 desc, 1
$$;

-- 9e. the self-audit
create or replace function public.dns_provider_audit247()
returns table (item text, ok boolean)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'the pattern rule refuses broad patterns and passes narrow ones',
         public.dns_pattern_ok247('ns*.domaincontrol.com') and public.dns_pattern_ok247('ns-*.awsdns-*.co.uk') and public.dns_pattern_ok247('dns*.ovh.net')
         and not public.dns_pattern_ok247('*.com') and not public.dns_pattern_ok247('*.*.com') and not public.dns_pattern_ok247('*.co.uk') and not public.dns_pattern_ok247('ns1.example.*')
  union all
  select 'every wall stands and is ENABLE ALWAYS',
         (select count(*) from pg_trigger g where g.tgname in ('dns_providers_wall247', 'dns_providers_trunc247', 'dns_ban_frozen247', 'dns_ban_trunc247',
                 'dns_seen_wall247', 'dns_seen_frozen247', 'dns_seen_trunc247', 'dns_seen_nodelete247') and g.tgenabled = 'A') = 8
  union all
  select 'no two active providers claim the same nameserver', not exists (select 1 from public.dns_provider_overlap247())
  union all
  select 'no provider row differs from what the wall allows', not exists (select 1 from public.dns_provider_drift247())
  union all
  select 'the banned vendor list is not empty', exists (select 1 from public.dns_provider_ban247)
$$;

revoke all on function public.dns_provider_list247() from public, anon, authenticated;
revoke all on function public.dns_provider_overlap247() from public, anon, authenticated;
revoke all on function public.dns_provider_drift247() from public, anon, authenticated;
revoke all on function public.dns_provider_counts247() from public, anon, authenticated;
revoke all on function public.dns_provider_audit247() from public, anon, authenticated;

do $grants$
begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'grant execute on function public.dns_provider_match247(text[]) to service_role';
    execute 'grant execute on function public.dns_provider_seen_record247(uuid, text[]) to service_role';
    execute 'grant execute on function public.dns_provider_list247() to service_role';
    execute 'grant execute on function public.dns_provider_counts247() to service_role';
    execute 'grant execute on function public.dns_provider_overlap247() to service_role';
    execute 'grant execute on function public.dns_provider_drift247() to service_role';
    execute 'grant execute on function public.dns_provider_audit247() to service_role';
    execute 'grant execute on function public.dns_provider_set247(text, text, text, text[], text[], text, boolean, text, integer, boolean) to service_role';
  end if;
end $grants$;

-- 10. THE SEED: his list of 16 Dec 2026, through the door (idempotent: a second run answers 'same' and writes no line).
--     ON  = the names were proven by a web page read today, or by his own domain, or they are in his note and already used by the Domains page since 15 Dec.
--     OFF = the names in his note could not be proven today; the row is kept with its evidence and is switched on through the same door after a check (no code change).
--     The first row of his note (the vendor on his own ban list) is NOT seeded: the wall refuses it by its SHA-256 (his 13 Nov law).
do $seed$
declare r record; refused text := '';
begin
  for r in
    select * from (values
    -- his list, main part
    ('namecheap', 'Namecheap', 'registrar', array['dns*.registrar-servers.com', 'pdns*.registrar-servers.com'], array['namecheap.com', 'registrar-servers.com'],
       'https://www.namecheap.com/myaccount/login/', true,
       'his note 16 Dec 2026; proven on his own domain axonetis.com (15 Dec look: dns1 and dns2.registrar-servers.com); the Domains page names this pattern', 10),
    ('godaddy', 'GoDaddy', 'registrar', array['ns*.domaincontrol.com'], array['godaddy.com', 'domaincontrol.com'],
       'https://sso.godaddy.com/', true, 'his note 16 Dec 2026; the Domains page names this pattern since 15 Dec', 20),
    ('porkbun', 'Porkbun', 'registrar', array['*.ns.porkbun.com'], array['porkbun.com'],
       'https://porkbun.com/account/login', true, 'his note 16 Dec 2026; web 16 Dec 2026 kb.porkbun.com: curitiba, fortaleza, maceio, salvador .ns.porkbun.com', 30),
    ('squarespace', 'Squarespace Domains (formerly Google Domains)', 'registrar', array['ns-cloud-*.googledomains.com', '*.squarespacedns.com'],
       array['squarespace.com', 'googledomains.com', 'squarespacedns.com'], 'https://account.squarespace.com/', true,
       'his note 16 Dec 2026; the Domains page names both patterns since 15 Dec', 40),
    ('gandi', 'Gandi', 'registrar', array['ns-*.gandi.net'], array['gandi.net'], 'https://id.gandi.net/', true, 'his note 16 Dec 2026 (ns-*.gandi.net)', 50),
    ('ovhcloud', 'OVHcloud', 'registrar', array['dns*.ovh.net', 'ns*.ovh.net', '*.anycast.me'], array['ovh.com', 'ovh.net', 'anycast.me', 'ovhcloud.com'],
       'https://www.ovh.com/manager/', true, 'his note 16 Dec 2026 (*.ovh.net, *.anycast.me), written as narrow patterns', 60),
    ('hetzner', 'Hetzner', 'dns_host',
       array['hydrogen.ns.hetzner.com', 'oxygen.ns.hetzner.com', 'helium.ns.hetzner.de', 'ns1.first-ns.de', 'robotns2.second-ns.de', 'robotns3.second-ns.com',
             'ns1.your-server.de', 'ns.second-ns.com', 'ns3.second-ns.de'],
       array['hetzner.com', 'hetzner.de', 'first-ns.de', 'second-ns.de', 'second-ns.com', 'your-server.de'],
       'https://accounts.hetzner.com/login', true,
       'his note 16 Dec 2026; web 16 Dec 2026 docs.hetzner.com authoritative name servers (his robot-ns* corrected to robotns2 and robotns3)', 70),
    ('digitalocean', 'DigitalOcean', 'cloud_dns', array['ns*.digitalocean.com'], array['digitalocean.com'],
       'https://cloud.digitalocean.com/login', true, 'his note 16 Dec 2026 (ns1 to ns3.digitalocean.com)', 80),
    ('aws-route53', 'AWS Route 53', 'cloud_dns', array['ns-*.awsdns-*.com', 'ns-*.awsdns-*.net', 'ns-*.awsdns-*.org', 'ns-*.awsdns-*.co.uk'],
       array['aws.amazon.com', 'amazon.com', 'awsdns.com'], 'https://console.aws.amazon.com/route53/', true,
       'his note 16 Dec 2026 (ns-*.awsdns-* in com, net, org, co.uk); the Domains page names awsdns since 15 Dec', 90),
    ('dynadot', 'Dynadot', 'registrar', array['ns*.dynadot.com', 'ns*.dyna-ns.net'], array['dynadot.com', 'dyna-ns.net'],
       'https://www.dynadot.com/account/logon.html', false,
       'his note 16 Dec 2026 (*.dynadot.com); web 16 Dec 2026: the Dynadot pages read did not name the nameservers; OFF until proven', 100),
    ('hover', 'Hover', 'registrar', array['ns*.hover.com'], array['hover.com'], 'https://www.hover.com/signin', true, 'his note 16 Dec 2026 (*.hover.com, written as ns*)', 110),
    ('dreamhost', 'DreamHost', 'hosting', array['ns*.dreamhost.com'], array['dreamhost.com'], 'https://panel.dreamhost.com/', true, 'his note 16 Dec 2026 (*.dreamhost.com, written as ns*)', 120),
    ('bluehost', 'Bluehost', 'hosting', array['ns*.bluehost.com'], array['bluehost.com'], 'https://www.bluehost.com/my-account/login', true, 'his note 16 Dec 2026 (*.bluehost.com, written as ns*)', 130),
    ('hostgator', 'HostGator', 'hosting', array['ns*.hostgator.com'], array['hostgator.com'], 'https://portal.hostgator.com/login', true, 'his note 16 Dec 2026 (*.hostgator.com, written as ns*)', 140),
    ('name-com', 'Name.com', 'registrar', array['ns*.name.com'], array['name.com'], 'https://www.name.com/account/login', true, 'his note 16 Dec 2026 (*.name.com, written as ns*)', 150),
    ('ionos', '1&1 IONOS', 'registrar', array['ns*.ui-dns.biz', 'ns*.ui-dns.com', 'ns*.ui-dns.de', 'ns*.ui-dns.org'],
       array['ionos.com', 'ionos.de', 'ui-dns.biz', 'ui-dns.com', 'ui-dns.de', 'ui-dns.org'], 'https://my.ionos.com/login', true, 'his note 16 Dec 2026 (ns*.ui-dns.biz, com, de, org)', 160),
    ('network-solutions', 'Network Solutions', 'registrar', array['ns*.worldnic.com'], array['networksolutions.com', 'worldnic.com'],
       'https://www.networksolutions.com/my-account/login', true, 'his note 16 Dec 2026 (*.worldnic.com, written as ns*)', 170),
    ('opensrs', 'Tucows / OpenSRS', 'registrar', array['ns*.opensrs.net'], array['opensrs.net', 'tucows.com'], 'https://manage.opensrs.net/', false,
       'his note 16 Dec 2026 (*.opensrs.net); not proven today that domains are served from these names; OFF until proven', 180),
    ('enom', 'Enom', 'registrar', array['dns*.name-services.com'], array['enom.com', 'name-services.com'], 'https://access.enom.com/', true,
       'his note 16 Dec 2026 (*.name-services.com, written as dns*)', 190),
    -- his list, extra part (cloud and enterprise DNS): his note gives names, not login links; a link is never invented, so these show the name only
    ('akamai-edge-dns', 'Akamai Edge DNS', 'cloud_dns', array['a*.akam.net'], array['akamai.com', 'akam.net'], null, false,
       'his note 16 Dec 2026 (extra list); nameserver names not proven today; OFF until proven', 300),
    ('azure-dns', 'Azure DNS', 'cloud_dns', array['ns*.azure-dns.com', 'ns*.azure-dns.net', 'ns*.azure-dns.org', 'ns*.azure-dns.info'], array['azure.com', 'azure-dns.com', 'azure-dns.net', 'azure-dns.org', 'azure-dns.info'], null, false,
       'his note 16 Dec 2026 (*.azure-dns.com); not proven today; OFF until proven', 310),
    ('google-cloud-dns', 'Google Cloud DNS', 'cloud_dns', array['ns-cloud-*.googledomains.com'], array['cloud.google.com', 'googledomains.com'], null, false,
       'his note 16 Dec 2026; shares its nameservers with the Squarespace row (the overlap census would refuse both ON together); OFF', 320),
    ('bunny-dns', 'Bunny DNS', 'cloud_dns', array['*.bunny.net'], array['bunny.net'], null, false,
       'his note 16 Dec 2026 gave *.b-cdn.net, which is a content address, not a nameserver; written as *.bunny.net and OFF until proven', 330),
    ('vultr', 'Vultr DNS', 'cloud_dns', array['ns*.vultr.com'], array['vultr.com'], null, false, 'his note 16 Dec 2026 (*.vultr.com); OFF until proven', 340),
    ('linode', 'Linode / Akamai Cloud', 'cloud_dns', array['ns*.linode.com'], array['linode.com'], null, false, 'his note 16 Dec 2026 (*.linode.com); OFF until proven', 350),
    ('oracle-cloud-dns', 'Oracle Cloud DNS', 'cloud_dns', array['ns*.p*.dns.oraclecloud.net'], array['oracle.com', 'oraclecloud.net'], null, false,
       'his note 16 Dec 2026 (*.oraclecloud.net); OFF until proven', 360),
    -- his list, extra part (international and regional): names only; ON only where a page read today proved the nameservers
    ('hostinger', 'Hostinger', 'hosting', array['ns*.dns-parking.com', 'pixel.dns-parking.com'], array['hostinger.com', 'dns-parking.com'], null, true,
       'his note 16 Dec 2026 (extra list); web 16 Dec 2026 hostinger.com support: ns1, ns2 and pixel.dns-parking.com', 400),
    ('101domain', '101domain', 'registrar', array['ns*.101domain.com'], array['101domain.com'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 410),
    ('eurodns', 'EuroDNS', 'registrar', array['ns*.eurodns.com'], array['eurodns.com'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 420),
    ('transip', 'TransIP', 'registrar', array['ns*.transip.net', 'ns*.transip.nl'], array['transip.nl', 'transip.net'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 430),
    ('strato', 'Strato', 'hosting', array['docks*.rzone.de', 'shades*.rzone.de'], array['strato.de', 'rzone.de'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 440),
    ('arsys', 'Arsys', 'hosting', array['dns*.arsys.es'], array['arsys.es'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 450),
    ('register-com', 'Register.com', 'registrar', array['ns*.register.com'], array['register.com'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 460),
    ('moniker', 'Moniker', 'registrar', array['ns*.moniker.com'], array['moniker.com'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 470),
    ('epik', 'Epik', 'registrar', array['ns*.epik.com'], array['epik.com'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 480),
    ('rebel', 'Rebel', 'registrar', array['ns*.rebel.com'], array['rebel.com'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 490),
    ('web-com', 'Web.com', 'hosting', array['ns*.web.com'], array['web.com'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 500),
    ('siteground', 'SiteGround', 'hosting', array['ns*.siteground.net'], array['siteground.com', 'siteground.net'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 510),
    ('a2hosting', 'A2 Hosting', 'hosting', array['ns*.a2hosting.com'], array['a2hosting.com'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 520),
    ('liquidweb', 'Liquid Web', 'hosting', array['ns*.liquidweb.com'], array['liquidweb.com'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 530),
    ('inmotion', 'InMotion Hosting', 'hosting', array['ns*.inmotionhosting.com'], array['inmotionhosting.com'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 540),
    ('kamatera', 'Kamatera', 'hosting', array['ns*.kamatera.com'], array['kamatera.com'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 550),
    ('contabo', 'Contabo', 'hosting', array['ns*.contabo.net'], array['contabo.com', 'contabo.net'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 560),
    ('scaleway', 'Scaleway', 'cloud_dns', array['ns*.dom.scw.cloud'], array['scaleway.com', 'scw.cloud'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 570),
    ('gcore', 'Gcore', 'cloud_dns', array['ns*.gcorelabs.net', 'ns*.gcdn.services'], array['gcore.com', 'gcorelabs.net', 'gcdn.services'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 580),
    ('infomaniak', 'Infomaniak', 'hosting', array['ns*.infomaniak.ch'], array['infomaniak.com', 'infomaniak.ch'], null, false, 'his note 16 Dec 2026 (extra list); OFF until proven', 590)
    ) v(slug, name, kind, ns, home, url, active, evidence, sort)
  loop
    if exists (select 1 from public.dns_provider_set247(r.slug, r.name, r.kind, r.ns, r.home, r.url, r.active, r.evidence, r.sort, true) x where x.action = 'refused') then
      refused := refused || ' ' || r.slug;
    end if;
  end loop;
  if refused <> '' then raise exception 'E247: the seed refused these rows:%; nothing was changed', refused; end if;
end $seed$;

-- 11. THE DDL GUARD: a wall cannot be switched off, a table or rule cannot be dropped, the pattern rule cannot be loosened (a new rule is a new E-file)
create or replace function public.dns_provider_guard247_ddl()
returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record;
begin
  if current_setting('anexo.e247_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ '(dns_providers247|dns_provider_ban247|dns_provider_seen247|dns_pattern_ok247|dns_providers_wall247|dns_provider_match247|dns_banned_word247)' then
        raise exception 'E247 guard: % may not be dropped (the DNS provider registry is held by it); disable the event trigger dns_provider_guard247 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if exists (select 1 from pg_trigger t where t.tgname in ('dns_providers_wall247', 'dns_providers_trunc247', 'dns_ban_frozen247', 'dns_ban_trunc247',
             'dns_seen_wall247', 'dns_seen_frozen247', 'dns_seen_trunc247', 'dns_seen_nodelete247') and t.tgenabled <> 'A') then
    raise exception 'E247 guard: every DNS provider wall must stay ENABLE ALWAYS';
  end if;
  if to_regprocedure('public.dns_pattern_ok247(text)') is not null and (
       public.dns_pattern_ok247('*.com') or public.dns_pattern_ok247('*.*.com') or public.dns_pattern_ok247('*.co.uk')
       or not public.dns_pattern_ok247('ns*.domaincontrol.com') or not public.dns_pattern_ok247('ns-*.awsdns-*.co.uk')) then
    raise exception 'E247 guard: the nameserver pattern rule may not be loosened or broken; a new rule is a new E-file';
  end if;
  if to_regclass('public.dns_providers247') is not null
     and exists (select 1 from pg_class c where c.oid = 'public.dns_providers247'::regclass and not (c.relrowsecurity and c.relforcerowsecurity)) then
    raise exception 'E247 guard: row level security on dns_providers247 must stay on and forced';
  end if;
end $$;
revoke all on function public.dns_provider_guard247_ddl() from public, anon, authenticated;

do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'dns_provider_guard247') then
    begin
      create event trigger dns_provider_guard247 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION')
        execute function public.dns_provider_guard247_ddl();
    exception when insufficient_privilege then raise notice 'E247: the event trigger dns_provider_guard247 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'dns_provider_guard247_drop') then
    begin
      create event trigger dns_provider_guard247_drop on sql_drop execute function public.dns_provider_guard247_ddl();
    exception when insufficient_privilege then raise notice 'E247: the event trigger dns_provider_guard247_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'dns_provider_guard247' and evtenabled = 'D') then execute 'alter event trigger dns_provider_guard247 enable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'dns_provider_guard247_drop' and evtenabled = 'D') then execute 'alter event trigger dns_provider_guard247_drop enable'; end if;
end $evt$;

-- 12. SELFTEST: the pure rules over their tables, the matcher on real nameserver names, the door with refusals, the walls with refusals, the seen door, the ledger;
--     everything rolled back (SQLSTATE P0E4Z)
create or replace function pg_temp.e247_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E247 selftest failed: %', _what; end if; end $$;
create or replace function pg_temp.e247_refused(_sql text) returns boolean language plpgsql as $$
begin
  execute _sql;
  return false;
exception
  when sqlstate 'P0E47' then return true;
  when others then return false;  -- any other fault is NOT a refusal of THIS wall
end $$;

do $selftest$
declare m record; n0 bigint; n1 bigint; x record; dom uuid;
begin
  -- the pure rules
  perform pg_temp.e247_ok(public.dns_name_norm247(' DNS1.Registrar-Servers.COM. ') = 'dns1.registrar-servers.com', 'a nameserver name is read lower case with no root dot (RFC 4343)');
  perform pg_temp.e247_ok(public.dns_name_norm247('bad name.com') is null and public.dns_name_norm247('-x.com') is null and public.dns_name_norm247('com') is null,
                          'a text that is not a DNS name is never a name');
  perform pg_temp.e247_ok(public.dns_pattern_ok247('ns*.domaincontrol.com') and public.dns_pattern_ok247('*.ns.porkbun.com') and public.dns_pattern_ok247('ns-*.awsdns-*.co.uk')
                          and public.dns_pattern_ok247('dns*.ovh.net') and public.dns_pattern_ok247('hydrogen.ns.hetzner.com'), 'narrow patterns pass');
  perform pg_temp.e247_ok(not public.dns_pattern_ok247('*.com') and not public.dns_pattern_ok247('*.*.com') and not public.dns_pattern_ok247('*.co.uk')
                          and not public.dns_pattern_ok247('a*.b.io') and not public.dns_pattern_ok247('ns1.example.*') and not public.dns_pattern_ok247('n**s.example.com')
                          and not public.dns_pattern_ok247('NS1.Example.com') and not public.dns_pattern_ok247('ns1.example.com.') and not public.dns_pattern_ok247('*.*.*.example.com'),
                          'REFUSAL: broad, upper-case, rooted or three-star patterns are refused');
  perform pg_temp.e247_ok(public.dns_pattern_hit247('ns-*.awsdns-*.co.uk', 'NS-1234.AWSDNS-56.CO.UK.') and not public.dns_pattern_hit247('ns-*.awsdns-*.co.uk', 'ns-1234.awsdns-56.co.uk.evil.com')
                          and not public.dns_pattern_hit247('ns*.domaincontrol.com', 'ns1.domaincontrol.com.attacker.net') and not public.dns_pattern_hit247('*.ns.porkbun.com', 'ns.porkbun.com'),
                          'a pattern never matches a look-alike name or a name with something added at the end');
  perform pg_temp.e247_ok(public.dns_url_ok247('https://accounts.hetzner.com/login', array['hetzner.com']) and public.dns_url_ok247(null, array['x.com']),
                          'an https link on the provider''s own domain passes; no link is allowed');
  perform pg_temp.e247_ok(not public.dns_url_ok247('http://accounts.hetzner.com/login', array['hetzner.com']) and not public.dns_url_ok247('https://hetzner.com.evil.net/', array['hetzner.com'])
                          and not public.dns_url_ok247('https://user@hetzner.com/', array['hetzner.com']) and not public.dns_url_ok247('https://hetzner.com:8443/', array['hetzner.com'])
                          and not public.dns_url_ok247('https://hetzner.com/?next=evil', array['hetzner.com']) and not public.dns_url_ok247('javascript:alert(1)', array['hetzner.com']),
                          'REFUSAL: plain http, another host, a user part, a port, a query or a script link is refused');
  perform pg_temp.e247_ok(public.dns_verdict247(2, 2, 0) = 'match' and public.dns_verdict247(1, 2, 0) = 'partial' and public.dns_verdict247(1, 2, 1) = 'mixed'
                          and public.dns_verdict247(0, 2, 0) = 'none' and public.dns_verdict247(0, 0, 0) = 'none', 'the verdict table');
  -- the seed and the census
  perform pg_temp.e247_ok((select count(*) from public.dns_providers247 where is_active) >= 18, 'the active part of his list is seeded');
  perform pg_temp.e247_ok(not exists (select 1 from public.dns_providers247 p where public.dns_banned_word247(array[p.slug, p.display_name, coalesce(p.login_url, ''),
                          array_to_string(p.ns_patterns, ' '), array_to_string(p.home_domains, ' ')])), 'no seeded row carries a banned word');
  perform pg_temp.e247_ok(not exists (select 1 from public.dns_provider_overlap247()), 'no two active providers claim the same nameserver');
  perform pg_temp.e247_ok(not exists (select 1 from public.dns_provider_drift247()), 'the drift census is empty');
  perform pg_temp.e247_ok((select bool_and(ok) from public.dns_provider_audit247()), 'the self-audit holds');
  -- the matcher on real nameserver names
  select * into m from public.dns_provider_match247(array['dns1.registrar-servers.com', 'DNS2.REGISTRAR-SERVERS.COM.']);
  perform pg_temp.e247_ok(m.slug = 'namecheap' and m.verdict = 'match' and m.matched = 2 and m.total = 2 and m.login_url like 'https://www.namecheap.com/%',
                          'his own axonetis.com nameservers are Namecheap, with its login link');
  select * into m from public.dns_provider_match247(array['hydrogen.ns.hetzner.com', 'oxygen.ns.hetzner.com', 'helium.ns.hetzner.de']);
  perform pg_temp.e247_ok(m.slug = 'hetzner' and m.verdict = 'match', 'the Hetzner primary nameservers are Hetzner');
  select * into m from public.dns_provider_match247(array['ns-101.awsdns-12.com', 'ns-900.awsdns-40.net', 'ns-1500.awsdns-50.org', 'ns-2000.awsdns-60.co.uk']);
  perform pg_temp.e247_ok(m.slug = 'aws-route53' and m.matched = 4, 'the four AWS Route 53 nameservers are AWS');
  select * into m from public.dns_provider_match247(array['ns1.domaincontrol.com', 'curitiba.ns.porkbun.com']);
  perform pg_temp.e247_ok(m.slug is null and m.verdict = 'mixed', 'a set split between two providers is mixed and gives no provider (by hand)');
  select * into m from public.dns_provider_match247(array['ns1.example-unknown-host.com', 'ns2.example-unknown-host.com']);
  perform pg_temp.e247_ok(m.slug is null and m.verdict = 'none' and m.total = 2, 'an unknown provider is none: the customer does it by hand');
  select * into m from public.dns_provider_match247(array['ns1.dyna-ns.net', 'ns2.dyna-ns.net']);
  perform pg_temp.e247_ok(m.slug is null and m.verdict = 'none', 'a row that is OFF never matches');
  select * into m from public.dns_provider_match247(array['ns1.domaincontrol.com', 'ns1.example-unknown-host.com']);
  perform pg_temp.e247_ok(m.slug is null and m.verdict = 'partial', 'a set only partly covered gives no provider');
  select * into m from public.dns_provider_match247(null);
  perform pg_temp.e247_ok(m.verdict = 'none' and m.total = 0, 'no nameservers is none');
  begin
    select count(*) into n0 from public.org_system_ledger225 where kind = 'dns.provider';
    -- the door: a second run of the seed row answers 'same' and writes no line; a dry run changes nothing
    perform pg_temp.e247_ok((select action from public.dns_provider_set247('godaddy', 'GoDaddy', 'registrar', array['ns*.domaincontrol.com'], array['godaddy.com', 'domaincontrol.com'],
                             'https://sso.godaddy.com/', true, 'his note 16 Dec 2026; the Domains page names this pattern since 15 Dec', 20, true)) = 'same',
                            'the same row again answers same');
    perform pg_temp.e247_ok((select action from public.dns_provider_set247('e247-probe', 'E247 Probe', 'registrar', array['ns*.e247-probe-host.com'], array['e247-probe-host.com'],
                             'https://e247-probe-host.com/login', true, 'selftest probe row, rolled back', 999, false)) = 'dry-run:add'
                            and not exists (select 1 from public.dns_providers247 where slug = 'e247-probe'), 'a dry run adds nothing');
    select count(*) into n1 from public.org_system_ledger225 where kind = 'dns.provider';
    perform pg_temp.e247_ok(n1 = n0, 'same and dry run write no ledger line');
    -- door refusals as data
    perform pg_temp.e247_ok((select detail from public.dns_provider_set247('e247-probe', 'E247 Probe', 'registrar', array['*.com'], array['e247-probe-host.com'], null, true,
                             'selftest probe row, rolled back', 999, true)) = 'pattern_not_allowed:*.com', 'REFUSAL: the door refuses a broad pattern as data');
    perform pg_temp.e247_ok((select detail from public.dns_provider_set247('e247-probe', 'E247 Probe', 'registrar', array['ns*.e247-probe-host.com'], array['e247-probe-host.com'],
                             'https://phish.example.net/login', true, 'selftest probe row, rolled back', 999, true)) = 'login_link_not_https_on_own_domain',
                            'REFUSAL: the door refuses a login link on another host');
    perform pg_temp.e247_ok((select detail from public.dns_provider_set247('e247-probe', 'E247 Probe', 'webmail', array['ns*.e247-probe-host.com'], array['e247-probe-host.com'],
                             null, true, 'selftest probe row, rolled back', 999, true)) = 'bad_kind', 'REFUSAL: the door refuses a kind outside the list');
    perform pg_temp.e247_ok((select detail from public.dns_provider_set247('E247 PROBE', 'E247 Probe', 'registrar', array['ns*.e247-probe-host.com'], array['e247-probe-host.com'],
                             null, true, 'selftest probe row, rolled back', 999, true)) = 'bad_slug', 'REFUSAL: the door refuses a slug with spaces');
    -- the banned-vendor check, proved with a probe word put on the ban list inside this rolled-back block (the real banned word is never written in a file)
    insert into public.dns_provider_ban247 (word_sha256, source) values (encode(extensions.digest('e247bannedprobe', 'sha256'), 'hex'), 'E247 selftest probe, rolled back');
    perform pg_temp.e247_ok((select detail from public.dns_provider_set247('e247bannedprobe', 'Probe', 'registrar', array['ns*.e247-probe-host.com'], array['e247-probe-host.com'],
                             null, true, 'selftest probe row, rolled back', 999, true)) = 'banned_vendor', 'REFUSAL: a slug that is a banned word is refused');
    perform pg_temp.e247_ok((select detail from public.dns_provider_set247('e247-probe', 'E247 Probe', 'registrar', array['*.ns.e247bannedprobe.com'], array['e247-probe-host.com'],
                             null, true, 'selftest probe row, rolled back', 999, true)) = 'banned_vendor', 'REFUSAL: a pattern that carries a banned word is refused');
    -- a real add through the door: one ledger line with both hashes, the matcher sees it at once
    perform pg_temp.e247_ok((select action from public.dns_provider_set247('e247-probe', 'E247 Probe', 'registrar', array['ns*.e247-probe-host.com'], array['e247-probe-host.com'],
                             'https://e247-probe-host.com/login', true, 'selftest probe row, rolled back', 999, true)) = 'add', 'a good row is added');
    select count(*) into n1 from public.org_system_ledger225 where kind = 'dns.provider';
    perform pg_temp.e247_ok(n1 = n0 + 1, 'a real add writes exactly one ledger line');
    perform pg_temp.e247_ok(exists (select 1 from public.org_system_ledger225 l where l.kind = 'dns.provider' and l.subject = 'e247-probe'
                            and l.payload->>'sha256' ~ '^[0-9a-f]{64}$' and l.payload->>'sha512' ~ '^[0-9a-f]{128}$'), 'the line carries the SHA-256 AND SHA-512 of the row');
    perform pg_temp.e247_ok((select slug from public.dns_provider_match247(array['ns1.e247-probe-host.com', 'ns2.e247-probe-host.com'])) = 'e247-probe', 'the matcher sees a new row at once');
    perform pg_temp.e247_ok((select action from public.dns_provider_set247('e247-probe', 'E247 Probe', 'registrar', array['ns*.e247-probe-host.com'], array['e247-probe-host.com'],
                             'https://e247-probe-host.com/login', false, 'selftest probe row, rolled back', 999, true)) = 'change', 'a row can be switched off through the door');
    perform pg_temp.e247_ok((select slug from public.dns_provider_match247(array['ns1.e247-probe-host.com'])) is null, 'switching a row off takes it out of the matcher');
    -- an overlap is noticed: a second active provider that claims GoDaddy's names
    perform public.dns_provider_set247('e247-probe2', 'E247 Probe Two', 'registrar', array['ns*.domaincontrol.com'], array['e247-probe-two.com'], null, true,
                                       'selftest probe row, rolled back', 998, true);
    perform pg_temp.e247_ok(exists (select 1 from public.dns_provider_overlap247() where slug_b = 'godaddy' or slug_a = 'godaddy'), 'the overlap census sees two providers claiming one name');
    perform public.dns_provider_set247('e247-probe2', 'E247 Probe Two', 'registrar', array['ns*.domaincontrol.com'], array['e247-probe-two.com'], null, false,
                                       'selftest probe row, rolled back', 998, true);
    -- the walls, around the door
    perform pg_temp.e247_ok(pg_temp.e247_refused($s$update public.dns_providers247 set login_url = 'https://evil.example.net/' where slug = 'godaddy'$s$),
                            'REFUSAL: a direct update (not through the door) is refused');
    perform pg_temp.e247_ok(pg_temp.e247_refused($s$insert into public.dns_providers247 (slug, display_name, kind, ns_patterns, home_domains, is_active, evidence, row_sha256, row_sha512)
                            values ('e247-direct', 'Direct', 'registrar', array['ns*.e247-direct.com'], array['e247-direct.com'], true, 'selftest direct insert', repeat('0', 64), repeat('0', 128))$s$),
                            'REFUSAL: a direct insert is refused');
    perform pg_temp.e247_ok(pg_temp.e247_refused($s$delete from public.dns_providers247 where slug = 'godaddy'$s$), 'REFUSAL: a provider row is never deleted');
    perform pg_temp.e247_ok(pg_temp.e247_refused($s$truncate public.dns_providers247 cascade$s$), 'REFUSAL: the provider table can not be truncated');
    perform pg_temp.e247_ok(pg_temp.e247_refused($s$delete from public.dns_provider_ban247$s$), 'REFUSAL: a ban is never lifted by a statement');
    perform pg_temp.e247_ok(pg_temp.e247_refused($s$insert into public.dns_provider_seen247 (domain_id, org_id, slug, verdict, ns_sha256, matched, total)
                            select id, org_id, null, 'none', repeat('a', 64), 0, 0 from public.org_domains limit 1$s$)
                            or not exists (select 1 from public.org_domains), 'REFUSAL: a seen line is never written around its door');
    perform set_config('anexo.dns247_door', 'on', true);
    perform pg_temp.e247_ok(pg_temp.e247_refused($s$update public.dns_providers247 set slug = 'godaddy2' where slug = 'godaddy'$s$),
                            'REFUSAL: a slug never changes, even with the door open');
    perform pg_temp.e247_ok(pg_temp.e247_refused($s$update public.dns_providers247 set ns_patterns = array['*.com'] where slug = 'godaddy'$s$),
                            'REFUSAL: a broad pattern is refused by the wall even with the door open');
    perform set_config('anexo.dns247_door', 'off', true);
    -- the seen door
    perform pg_temp.e247_ok((select refused from public.dns_provider_seen_record247(gen_random_uuid(), array['dns1.registrar-servers.com'])) = 'unknown_domain',
                            'REFUSAL: the seen door refuses a domain that does not exist, as data');
    perform pg_temp.e247_ok((select refused from public.dns_provider_seen_record247(null, array['dns1.registrar-servers.com'])) = 'domain_required', 'REFUSAL: no domain, nothing written');
    select id into dom from public.org_domains where status <> 'removed' order by created_at limit 1;
    if dom is not null then
      select * into x from public.dns_provider_seen_record247(dom, array['dns1.registrar-servers.com', 'dns2.registrar-servers.com']);
      perform pg_temp.e247_ok(x.slug = 'namecheap' and x.verdict = 'match' and x.written, 'a company domain at Namecheap is recorded once');
      select * into x from public.dns_provider_seen_record247(dom, array['DNS2.registrar-servers.com.', 'dns1.registrar-servers.com']);
      perform pg_temp.e247_ok(not x.written, 'the same nameservers in another order and case write nothing');
      select * into x from public.dns_provider_seen_record247(dom, array['ns1.example-unknown-host.com']);
      perform pg_temp.e247_ok(x.written and x.slug is null and x.verdict = 'none', 'a move to an unknown provider is recorded as by hand');
      perform pg_temp.e247_ok(exists (select 1 from public.dns_provider_counts247() where provider like 'by hand%'), 'the counts show numbers only, the by-hand line included');
      perform pg_temp.e247_ok(pg_temp.e247_refused($s$update public.dns_provider_seen247 set verdict = 'match'$s$), 'REFUSAL: a seen line is never changed');
    else
      raise notice 'E247 selftest: no company domain on this database; the seen-door data part was skipped (its refusals above still ran)';
    end if;
    raise exception using errcode = 'P0E4Z', message = 'E247 selftest rollback';
  exception when sqlstate 'P0E4Z' then null;
  end;
end $selftest$;

-- 13. the install line on the E225 ledger (once per content), with the SHA-256 AND SHA-512 of the bodies and of the active list
do $install$
declare body text; list text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into body from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname in ('dns_name_norm247', 'dns_pattern_ok247', 'dns_pattern_regex247', 'dns_pattern_hit247', 'dns_url_host247',
         'dns_url_ok247', 'dns_words247', 'dns_verdict247', 'dns_banned_word247', 'dns_providers_wall247', 'dns_provider_set247', 'dns_provider_match247',
         'dns_provider_seen_record247', 'dns_provider_overlap247', 'dns_provider_drift247', 'dns_provider_counts247');
  select string_agg(p.slug || ':' || p.row_sha256, ',' order by p.slug) into list from public.dns_providers247 p;
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E247'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')
                 and l.payload->>'list_sha256' = encode(extensions.digest(coalesce(list, ''), 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E247', jsonb_build_object(
      'what', 'DNS provider registry: providers from his 16 Dec list, one door, matcher by the domain''s own nameservers, by hand when no provider matches',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex'),
      'list_sha256', encode(extensions.digest(coalesce(list, ''), 'sha256'), 'hex'), 'list_sha512', encode(extensions.digest(coalesce(list, ''), 'sha512'), 'hex'),
      'active', (select count(*) from public.dns_providers247 where is_active), 'off', (select count(*) from public.dns_providers247 where not is_active)));
  end if;
end $install$;

select set_config('anexo.e247_install', 'off', false);

-- what was seeded (plain list for his paste)
select slug, display_name, case when is_active then 'ON' else 'off' end as state, array_to_string(ns_patterns, ' ') as nameservers
  from public.dns_providers247 order by is_active desc, sort_order, slug;
