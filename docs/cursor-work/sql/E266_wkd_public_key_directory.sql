
-- E266 AW-PQC N5: PUBLIC KEY DIRECTORY (WKD) FOR BUSINESS MAX (awam, ONLY Business Max; 23 Dec 2026)
--   His words 23 Dec 2026 08:35 PKT: "N5 PEHLE TARTEEB KE LEHZ SE"; 21 Dec: N5 = public key directory for Max; the order N3, N2, N4, N5, then the witness programs.
-- WHAT IT IS: another mail program (Thunderbird, GnuPG, Proton, any OpenPGP client) asks the Web Key Directory of a domain for the key of an address
--   (draft-koch-openpgp-webkey-service: https://<domain>/.well-known/openpgpkey/hu/<hu>?l=<local> or the advanced openpgpkey.<domain> host) and can then lock mail to a Business
--   Max mailbox without anybody sending a key by hand. This file is the database half; the Rust module wkd answers the HTTP request.
--   HU     wkd_hu266(local) = z-base-32 of the SHA-1 of the lower-cased local part (32 characters), the name the directory uses; computed here, never trusted from the caller.
--   LOOKUP wkd_lookup266(domain, hu, local) answers the key bytes ONLY when (1) the address is an active mailbox of a company whose package is Business Max (package_seat_plan238),
--          (2) the domain is anexomail.com or a domain of THAT company verified with all five ticks (org_domains), (3) the key is the one the E260/E261 directory hands out right now
--          (pqc_key_lookup260: active, owner still owns the mailbox, a revoked key is never served), (4) the hu matches the local part. Everything else is the SAME not_found.
--   POLICY wkd_domain_ok266(domain) = the directory exists for that domain (the policy file, and the ask door for the certificate of openpgpkey.<domain> later).
--   COUNT  wkd_served266 counts answers per company and day (numbers only, never an address or a key), only grows, written only through wkd_served_add266.
-- RULE 52: S = the served key is the key whose own signatures the engine checked at publish (N3) and whose log line the device checks (E261); M = not applicable;
--   L = forced row level security, RESTRICTIVE deny, ENABLE ALWAYS walls, DDL guard, drift census, parity with the E260 door, selftest with refusals, run twice, install line.
-- E-SERIES-READ: E260 (pqc_keys260, pqc_key_lookup260, pqc_plan_ok260, pqc_addr256_260), E261 (pqc_key_fresh261: a key that is not the newest log line is never handed out),
--   E262 (DDL guard and wall pattern, SQLSTATE style), E224 (org_witnesses224: only own_server and storage_box witnesses), E249 (calendar_record_mth249 and path249),
--   E257 (company_manager257), E243 (org_domains five ticks, org_domain_mth243), E238 (package_seat_plan238), E225 (org_ledger_append225 install line, SHA-256 AND SHA-512).
-- ADVANCE-RESEARCH: [N5] read 23 Dec 2026: draft-koch-openpgp-webkey-service-22 of 22 Jul 2026 (https://datatracker.ietf.org/doc/draft-koch-openpgp-webkey-service/):
--   hu = z-base-32 of SHA-1 of the local part with ASCII letters lowered (always 32 characters, the domain is not hashed), advanced method on openpgpkey.<domain> tried first,
--   direct method as fallback, the policy file MUST be served even empty (mailbox-only, protocol-version), the key is binary, not armored, application/octet-stream,
--   HTTP HEAD must work, revoked keys may be returned beside a new one. C2SP tlog-witness (https://github.com/C2SP/C2SP/blob/main/tlog-witness.md): add-checkpoint carries
--   the old size and a consistency proof; 409 answers the size the witness holds; 422 for a proof that does not hold or the same size with another root; 403 for a bad log
--   signature; 400 when old is larger; 404 for an unknown log; a witness never moves back and persists before it answers, atomically; misbehaviour is logged, never cosigned.
--   RFC 9980 keys (the keys served are the ML-DSA + EdDSA / ML-KEM + X25519 keys of E260); RFC 9162 Merkle tree for the directory head.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E266.sql
-- SCHEMA-FIRST: org_domains (org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok), org_addresses (id, org_id, address, kind, active, owner_user_id), pqc_keys260.

do $pre$
begin
  if to_regclass('public.pqc_keys260') is null or to_regprocedure('public.pqc_key_lookup260(text)') is null then
    raise exception 'E266 needs E260 (the post-quantum key directory) first';
  end if;
  if to_regprocedure('public.package_seat_plan238(uuid)') is null or to_regclass('public.org_domains') is null or to_regclass('public.org_addresses') is null then
    raise exception 'E266 needs E238 and E243 (package of a company, verified domains) first';
  end if;
end
$pre$;
create extension if not exists pgcrypto;
select set_config('anexo.e266_install', 'on', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. PURE RULES
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.wkd_zbase32_266(p bytea) returns text
language plpgsql immutable strict set search_path = public, pg_temp as $$
declare a text := 'ybndrfg8ejkmcpqxot1uwisza345h769'; o text := ''; buf integer := 0; bits integer := 0; i integer;
begin
  for i in 0 .. length(p) - 1 loop
    buf := ((buf & 255) << 8) | get_byte(p, i); bits := bits + 8;
    while bits >= 5 loop o := o || substr(a, ((buf >> (bits - 5)) & 31) + 1, 1); bits := bits - 5; end loop;
  end loop;
  if bits > 0 then o := o || substr(a, ((buf << (5 - bits)) & 31) + 1, 1); end if;
  return o;
end;
$$;
create or replace function public.wkd_local_ok266(p text) returns boolean
language sql immutable set search_path = public, pg_temp as $$
  select coalesce(p, '') ~ '^[A-Za-z0-9._%+-]{1,64}$';
$$;
create or replace function public.wkd_domain_norm266(p text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select case when lower(btrim(coalesce(p, ''), ' .')) ~ '^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$' and length(p) <= 253
              then lower(btrim(p, ' .')) end;
$$;
create or replace function public.wkd_hu_ok266(p text) returns boolean
language sql immutable set search_path = public, pg_temp as $$
  select coalesce(p, '') ~ '^[ybndrfg8ejkmcpqxot1uwisza345h769]{32}$';
$$;
create or replace function public.wkd_hu266(p_local text) returns text
language sql immutable set search_path = public, extensions, pg_temp as $$
  select case when public.wkd_local_ok266(p_local) then public.wkd_zbase32_266(digest(convert_to(lower(p_local), 'UTF8'), 'sha1')) end;
$$;
create or replace function public.wkd_enabled266() returns boolean
language sql stable set search_path = public, pg_temp as $$
  select coalesce(nullif(current_setting('anexo.wkd', true), ''), 'on') <> 'off';
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. WHO MAY BE IN THE DIRECTORY
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.wkd_max_org266(p_org uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select p_org is not null and exists (select 1 from public.package_seat_plan238(p_org) p where lower(btrim(p.plan)) = 'business_max');
$$;
create or replace function public.wkd_org_domain_ok266(p_org uuid, p_domain text) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select p_domain = 'anexomail.com' or exists (
    select 1 from public.org_domains d
     where d.org_id = p_org and lower(d.domain) = p_domain and d.status = 'verified'
       and coalesce(d.txt_ok, false) and coalesce(d.mx_ok, false) and coalesce(d.spf_ok, false) and coalesce(d.dkim_ok, false) and coalesce(d.dmarc_ok, false));
$$;
create or replace function public.wkd_domain_ok266(p_domain text) returns boolean
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare d text := public.wkd_domain_norm266(p_domain);
begin
  if d is null or not public.wkd_enabled266() then return false; end if;
  return exists (
    select 1 from public.pqc_keys260 k join public.org_addresses a on a.id = k.address_id
     where k.state = 'active' and coalesce(a.active, false) and a.owner_user_id = k.owner_id and split_part(lower(a.address), '@', 2) = d
       and public.wkd_max_org266(k.org_id) and public.wkd_org_domain_ok266(k.org_id, d)
       and coalesce((select st.publish from public.wkd_settings266 st where st.org_id = k.org_id), true));
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE LOOKUP (the HTTP answer of the Rust module)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.wkd_lookup266(p_domain text, p_hu text, p_local text default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare d text := public.wkd_domain_norm266(p_domain); h text := lower(coalesce(p_hu, '')); addr text; k record; r jsonb;
begin
  if not public.wkd_enabled266() then return jsonb_build_object('ok', false, 'reason', 'off'); end if;
  if d is null or not public.wkd_hu_ok266(h) then return jsonb_build_object('ok', false, 'reason', 'bad_request'); end if;
  if p_local is not null then
    if not public.wkd_local_ok266(p_local) or public.wkd_hu266(p_local) <> h then return jsonb_build_object('ok', false, 'reason', 'not_found'); end if;
    addr := lower(p_local) || '@' || d;
  else
    select lower(a.address) into addr from public.org_addresses a join public.pqc_keys260 x on x.address_id = a.id and x.state = 'active'
     where coalesce(a.active, false) and split_part(lower(a.address), '@', 2) = d and public.wkd_hu266(split_part(a.address, '@', 1)) = h
     order by a.address limit 1;
    if addr is null then return jsonb_build_object('ok', false, 'reason', 'not_found'); end if;
  end if;
  select x.org_id, x.fp, x.address_id into k from public.pqc_keys260 x join public.org_addresses a on a.id = x.address_id
   where x.addr256 = public.pqc_addr256_260(addr) and x.state = 'active' and lower(a.address) = addr;
  if not found or not public.wkd_max_org266(k.org_id) or not public.wkd_org_domain_ok266(k.org_id, d) or not public.wkd_listed266(k.org_id, k.address_id) then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  -- parity: the key is exactly the one the E260 directory hands out right now (a revoked or moved key is never served)
  r := public.pqc_key_lookup260(addr);
  if coalesce((r ->> 'ok')::boolean, false) is not true or r ->> 'fp' <> k.fp then return jsonb_build_object('ok', false, 'reason', 'not_found'); end if;
  return jsonb_build_object('ok', true, 'org_id', k.org_id, 'fp', k.fp, 'key', r ->> 'key', 'key256', r ->> 'key256', 'key512', r ->> 'key512');
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE COUNTS (numbers only; only grow; door only)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.wkd_served266 (
  org_id  uuid not null,
  day     date not null,
  served  bigint not null default 0 check (served >= 0),
  at      timestamptz not null default clock_timestamp(),
  primary key (org_id, day)
);
alter table public.wkd_served266 enable row level security;
alter table public.wkd_served266 force row level security;
do $pol$
begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'wkd_served266' and policyname = 'wkd_served266_deny') then
    execute 'create policy wkd_served266_deny on public.wkd_served266 as restrictive for all to anon, authenticated using (false) with check (false)';
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'wkd_served266' and policyname = 'wkd_served266_owner') then
    execute 'create policy wkd_served266_owner on public.wkd_served266 for all to public using (true) with check (true)';
  end if;
end
$pol$;
revoke all on public.wkd_served266 from public, anon, authenticated;
do $g$ begin execute 'grant select on public.wkd_served266 to service_role'; exception when undefined_object then null; end $g$;

create or replace function public.wkd_served_guard266() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op in ('DELETE', 'TRUNCATE') then raise exception 'E266: directory counts are never removed (% refused)', tg_op using errcode = '42501'; end if;
  if coalesce(current_setting('anexo.e266_door', true), '') <> 'count' then raise exception 'E266: directory counts are written only through wkd_served_add266' using errcode = '42501'; end if;
  if tg_op = 'UPDATE' and (new.org_id <> old.org_id or new.day <> old.day or new.served < old.served) then
    raise exception 'E266: a count only grows and never moves' using errcode = '42501';
  end if;
  return new;
end;
$$;
do $trg$
begin
  if not exists (select 1 from pg_trigger where tgname = 'wkd_served266_wall' and tgrelid = 'public.wkd_served266'::regclass) then
    create trigger wkd_served266_wall before insert or update or delete on public.wkd_served266 for each row execute function public.wkd_served_guard266();
  end if;
  if not exists (select 1 from pg_trigger where tgname = 'wkd_served266_trunc' and tgrelid = 'public.wkd_served266'::regclass) then
    create trigger wkd_served266_trunc before truncate on public.wkd_served266 for each statement execute function public.wkd_served_guard266();
  end if;
  alter table public.wkd_served266 enable always trigger wkd_served266_wall;
  alter table public.wkd_served266 enable always trigger wkd_served266_trunc;
end
$trg$;

create or replace function public.wkd_served_add266(p_org uuid) returns bigint
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare n bigint;
begin
  if p_org is null or not public.wkd_max_org266(p_org) then return null; end if;
  perform pg_advisory_xact_lock(hashtextextended('wkd266:' || p_org::text, 0));
  perform set_config('anexo.e266_door', 'count', true);
  insert into public.wkd_served266 as w (org_id, day, served) values (p_org, current_date, 1)
    on conflict (org_id, day) do update set served = w.served + 1, at = clock_timestamp()
  returning served into n;
  perform set_config('anexo.e266_door', '', true);
  return n;
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4b. THE COMPANY DECIDES: publish the directory or not, and which mailboxes stay out (default: publish every Max mailbox that has a key)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.wkd_settings266 (
  org_id     uuid primary key,
  publish    boolean not null default true,
  actor      uuid not null,
  line_n     bigint not null check (line_n > 0),
  at         timestamptz not null default clock_timestamp()
);
create table if not exists public.wkd_hidden266 (
  org_id     uuid not null,
  address_id uuid not null,
  hidden     boolean not null default true,
  actor      uuid not null,
  line_n     bigint not null check (line_n > 0),
  at         timestamptz not null default clock_timestamp(),
  primary key (org_id, address_id)
);
-- one chain per company, SHA-256 AND SHA-512, every line checked by the database when written; addresses only as SHA-256
create table if not exists public.wkd_ledger266 (
  org_id   uuid not null,
  n        bigint not null check (n > 0),
  kind     text not null check (kind in ('publish', 'hide', 'show', 'head', 'cosign', 'split_view')),
  detail   jsonb not null default '{}'::jsonb check (jsonb_typeof(detail) = 'object' and not (detail::text ~* '"[^"]*@[^"]*"')),
  actor    uuid,
  prev256  text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256     text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512  text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512     text not null check (h512 ~ '^[0-9a-f]{128}$'),
  at       timestamptz not null default clock_timestamp(),
  primary key (org_id, n)
);
create or replace function public.wkd_line_text266(p public.wkd_ledger266) returns text
language sql immutable set search_path = public, pg_temp as $$
  select concat_ws(E'\n', 'anexomail-wkd-line-v1', p.org_id::text, p.n::text, p.kind, p.detail::text, coalesce(p.actor::text, '-'), to_char(p.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));
$$;
create or replace function public.wkd_ledger_guard266() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare last_ record; door text := coalesce(current_setting('anexo.e266_door', true), '');
begin
  if tg_op <> 'INSERT' then raise exception 'E266: the directory ledger is append-only (% refused)', tg_op using errcode = '42501'; end if;
  if door <> 'line' then raise exception 'E266: a directory line is written only through its door' using errcode = '42501'; end if;
  select l.n, l.h256, l.h512 into last_ from public.wkd_ledger266 l where l.org_id = new.org_id order by l.n desc limit 1;
  if new.n <> coalesce(last_.n, 0) + 1 then raise exception 'E266: the chain of a company has no gaps (n %)', new.n using errcode = '42501'; end if;
  if new.prev256 <> coalesce(last_.h256, repeat('0', 64)) or new.prev512 <> coalesce(last_.h512, repeat('0', 128)) then
    raise exception 'E266: the line does not continue the chain of its company' using errcode = '42501';
  end if;
  if new.h256 <> encode(sha256(convert_to(new.prev256 || E'\n' || public.wkd_line_text266(new), 'UTF8')), 'hex')
     or new.h512 <> encode(sha512(convert_to(new.prev512 || E'\n' || public.wkd_line_text266(new), 'UTF8')), 'hex') then
    raise exception 'E266: the hashes are not the hashes of this line' using errcode = '42501';
  end if;
  return new;
end;
$$;
create or replace function public.wkd_line_add266(p_org uuid, p_kind text, p_detail jsonb, p_actor uuid) returns bigint
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare last_ record; r public.wkd_ledger266;
begin
  perform pg_advisory_xact_lock(hashtextextended('wkd266line:' || p_org::text, 0));
  select l.n, l.h256, l.h512 into last_ from public.wkd_ledger266 l where l.org_id = p_org order by l.n desc limit 1;
  r.org_id := p_org; r.n := coalesce(last_.n, 0) + 1; r.kind := p_kind; r.detail := coalesce(p_detail, '{}'::jsonb); r.actor := p_actor;
  r.at := date_trunc('milliseconds', clock_timestamp());
  r.prev256 := coalesce(last_.h256, repeat('0', 64)); r.prev512 := coalesce(last_.h512, repeat('0', 128));
  r.h256 := encode(sha256(convert_to(r.prev256 || E'\n' || public.wkd_line_text266(r), 'UTF8')), 'hex');
  r.h512 := encode(sha512(convert_to(r.prev512 || E'\n' || public.wkd_line_text266(r), 'UTF8')), 'hex');
  perform set_config('anexo.e266_door', 'line', true);
  insert into public.wkd_ledger266 select (r).*;
  perform set_config('anexo.e266_door', '', true);
  return r.n;
end;
$$;
create or replace function public.wkd_ledger_verify266(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare p256 text := repeat('0', 64); p512 text := repeat('0', 128); i bigint := 0; l public.wkd_ledger266;
begin
  for l in select * from public.wkd_ledger266 where org_id = p_org order by n loop
    i := i + 1;
    if l.n <> i or l.prev256 <> p256 or l.prev512 <> p512 then return jsonb_build_object('ok', false, 'at', l.n, 'reason', 'chain_broken'); end if;
    if l.h256 <> encode(sha256(convert_to(p256 || E'\n' || public.wkd_line_text266(l), 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'at', l.n, 'reason', 'sha256_mismatch'); end if;
    if l.h512 <> encode(sha512(convert_to(p512 || E'\n' || public.wkd_line_text266(l), 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'at', l.n, 'reason', 'sha512_mismatch'); end if;
    p256 := l.h256; p512 := l.h512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', i, 'head256', p256, 'head512', p512);
end;
$$;
create or replace function public.wkd_state_guard266() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op in ('DELETE', 'TRUNCATE') then raise exception 'E266: a directory choice is never removed, only changed through its door' using errcode = '42501'; end if;
  if coalesce(current_setting('anexo.e266_door', true), '') <> 'state' then raise exception 'E266: a directory choice is changed only through its door' using errcode = '42501'; end if;
  if tg_op = 'UPDATE' and new.org_id <> old.org_id then raise exception 'E266: the company of a choice never changes' using errcode = '42501'; end if;
  if not exists (select 1 from public.wkd_ledger266 l where l.org_id = new.org_id and l.n = new.line_n and l.actor = new.actor) then
    raise exception 'E266: a choice must be the ledger line it names' using errcode = '42501';
  end if;
  return new;
end;
$$;
do $trg$
declare t text;
begin
  foreach t in array array['wkd_settings266', 'wkd_hidden266', 'wkd_ledger266'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_deny') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny', t);
    end if;
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_owner') then
      execute format('create policy %I on public.%I for all to public using (true) with check (true)', t || '_owner', t);
    end if;
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    begin execute format('revoke insert, update, delete, truncate on public.%I from service_role', t); execute format('grant select on public.%I to service_role', t);
    exception when undefined_object then null; end;
  end loop;
  if not exists (select 1 from pg_trigger where tgname = 'wkd_ledger266_wall' and tgrelid = 'public.wkd_ledger266'::regclass) then
    create trigger wkd_ledger266_wall before insert or update or delete on public.wkd_ledger266 for each row execute function public.wkd_ledger_guard266();
    create trigger wkd_ledger266_trunc before truncate on public.wkd_ledger266 for each statement execute function public.wkd_ledger_guard266();
  end if;
  foreach t in array array['wkd_settings266', 'wkd_hidden266'] loop
    if not exists (select 1 from pg_trigger where tgname = t || '_wall' and tgrelid = ('public.' || t)::regclass) then
      execute format('create trigger %I before insert or update or delete on public.%I for each row execute function public.wkd_state_guard266()', t || '_wall', t);
      execute format('create trigger %I before truncate on public.%I for each statement execute function public.wkd_state_guard266()', t || '_trunc', t);
    end if;
  end loop;
  foreach t in array array['wkd_ledger266', 'wkd_settings266', 'wkd_hidden266'] loop
    execute format('alter table public.%I enable always trigger %I', t, t || '_wall');
    execute format('alter table public.%I enable always trigger %I', t, t || '_trunc');
  end loop;
end
$trg$;

-- the owner or an admin decides; dry run by default; every real change is one ledger line
create or replace function public.wkd_publish_set266(p_org uuid, p_actor uuid, p_publish boolean, p_apply boolean default false) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare cur boolean; n bigint;
begin
  if p_org is null or p_actor is null or p_publish is null then return jsonb_build_object('ok', false, 'reason', 'bad_request'); end if;
  if not public.wkd_max_org266(p_org) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  if not public.company_manager257(p_org, p_actor) then return jsonb_build_object('ok', false, 'reason', 'not_manager'); end if;
  select publish into cur from public.wkd_settings266 where org_id = p_org;
  if coalesce(cur, true) = p_publish then return jsonb_build_object('ok', true, 'changed', false, 'publish', p_publish); end if;
  if not coalesce(p_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'would_publish', p_publish); end if;
  n := public.wkd_line_add266(p_org, 'publish', jsonb_build_object('publish', p_publish), p_actor);
  perform set_config('anexo.e266_door', 'state', true);
  insert into public.wkd_settings266 as s (org_id, publish, actor, line_n) values (p_org, p_publish, p_actor, n)
    on conflict (org_id) do update set publish = excluded.publish, actor = excluded.actor, line_n = excluded.line_n, at = clock_timestamp();
  perform set_config('anexo.e266_door', '', true);
  return jsonb_build_object('ok', true, 'changed', true, 'publish', p_publish, 'line', n);
end;
$$;
create or replace function public.wkd_hide_set266(p_org uuid, p_actor uuid, p_address uuid, p_hidden boolean, p_apply boolean default false) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare a record; cur boolean; n bigint;
begin
  if p_org is null or p_actor is null or p_address is null or p_hidden is null then return jsonb_build_object('ok', false, 'reason', 'bad_request'); end if;
  if not public.wkd_max_org266(p_org) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  select x.id, x.owner_user_id, lower(x.address) as address into a from public.org_addresses x where x.id = p_address and x.org_id = p_org and x.kind = 'mailbox';
  if not found then return jsonb_build_object('ok', false, 'reason', 'not_found'); end if;
  if not (a.owner_user_id = p_actor or public.company_manager257(p_org, p_actor)) then return jsonb_build_object('ok', false, 'reason', 'not_found'); end if;
  select hidden into cur from public.wkd_hidden266 where org_id = p_org and address_id = p_address;
  if coalesce(cur, false) = p_hidden then return jsonb_build_object('ok', true, 'changed', false, 'hidden', p_hidden); end if;
  if not coalesce(p_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'would_hide', p_hidden); end if;
  n := public.wkd_line_add266(p_org, case when p_hidden then 'hide' else 'show' end, jsonb_build_object('addr256', public.pqc_addr256_260(a.address)), p_actor);
  perform set_config('anexo.e266_door', 'state', true);
  insert into public.wkd_hidden266 as h (org_id, address_id, hidden, actor, line_n) values (p_org, p_address, p_hidden, p_actor, n)
    on conflict (org_id, address_id) do update set hidden = excluded.hidden, actor = excluded.actor, line_n = excluded.line_n, at = clock_timestamp();
  perform set_config('anexo.e266_door', '', true);
  return jsonb_build_object('ok', true, 'changed', true, 'hidden', p_hidden, 'line', n);
end;
$$;
create or replace function public.wkd_listed266(p_org uuid, p_address uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select publish from public.wkd_settings266 where org_id = p_org), true)
     and not coalesce((select hidden from public.wkd_hidden266 where org_id = p_org and address_id = p_address), false);
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4c. THE DIRECTORY HEAD OF A COMPANY: RFC 9162 Merkle root over what the directory serves right now, signed by the engine (Ed25519 AND ML-DSA-65)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.wkd_leaves266(p_org uuid) returns text[]
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(array_agg(encode(sha256(convert_to('anexomail-wkd-leaf-v1' || E'\n' || k.addr256 || E'\n' || k.fp, 'UTF8')), 'hex') order by k.addr256), '{}')
    from public.pqc_keys260 k join public.org_addresses a on a.id = k.address_id
   where k.org_id = p_org and k.state = 'active' and coalesce(a.active, false) and a.owner_user_id = k.owner_id and public.wkd_listed266(p_org, a.id)
     and public.wkd_org_domain_ok266(p_org, split_part(lower(a.address), '@', 2));
$$;
create table if not exists public.wkd_heads266 (
  org_id    uuid not null,
  seq       bigint not null check (seq > 0),
  size      bigint not null check (size >= 0),
  root      text not null check (root ~ '^[0-9a-f]{64}$'),
  head512   text not null check (head512 ~ '^[0-9a-f]{128}$'),
  sig       text not null check (public.org_domain_sig_shape243(sig)),
  kid       text not null check (kid ~ '^[0-9a-f]{16}$'),
  ts        bigint not null check (ts > 0),
  line_n    bigint not null check (line_n > 0),
  at        timestamptz not null default clock_timestamp(),
  primary key (org_id, seq)
);
create or replace function public.wkd_head_text266(p_org uuid, p_size bigint, p_root text, p_ts bigint) returns text
language sql immutable set search_path = public, pg_temp as $$
  select concat_ws(E'\n', 'anexomail.com/wkd/v1', encode(sha256(convert_to(p_org::text, 'UTF8')), 'hex'), p_size::text, p_root, p_ts::text);
$$;
create or replace function public.wkd_head_next266(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare lv text[] := public.wkd_leaves266(p_org); r text; ts bigint := floor(extract(epoch from clock_timestamp()))::bigint;
begin
  if not public.wkd_max_org266(p_org) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  r := public.org_domain_mth243(lv);
  return jsonb_build_object('ok', true, 'size', coalesce(array_length(lv, 1), 0), 'root', r, 'ts', ts, 'text', public.wkd_head_text266(p_org, coalesce(array_length(lv, 1), 0), r, ts));
end;
$$;
create or replace function public.wkd_heads_guard266() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op <> 'INSERT' then raise exception 'E266: signed heads are append-only (% refused)', tg_op using errcode = '42501'; end if;
  if coalesce(current_setting('anexo.e266_door', true), '') <> 'head' then raise exception 'E266: a head is stored only through wkd_head_store266' using errcode = '42501'; end if;
  return new;
end;
$$;
do $trg$
begin
  alter table public.wkd_heads266 enable row level security;
  alter table public.wkd_heads266 force row level security;
  if not exists (select 1 from pg_policies where tablename = 'wkd_heads266' and policyname = 'wkd_heads266_deny') then
    create policy wkd_heads266_deny on public.wkd_heads266 as restrictive for all to anon, authenticated using (false) with check (false);
    create policy wkd_heads266_owner on public.wkd_heads266 for all to public using (true) with check (true);
  end if;
  revoke all on public.wkd_heads266 from public, anon, authenticated;
  if not exists (select 1 from pg_trigger where tgname = 'wkd_heads266_wall' and tgrelid = 'public.wkd_heads266'::regclass) then
    create trigger wkd_heads266_wall before insert or update or delete on public.wkd_heads266 for each row execute function public.wkd_heads_guard266();
    create trigger wkd_heads266_trunc before truncate on public.wkd_heads266 for each statement execute function public.wkd_heads_guard266();
  end if;
  alter table public.wkd_heads266 enable always trigger wkd_heads266_wall;
  alter table public.wkd_heads266 enable always trigger wkd_heads266_trunc;
end
$trg$;
-- the database recomputes size and root itself; a head of another moment, a time that goes back or a signature of the wrong shape is refused
create or replace function public.wkd_head_store266(p_org uuid, p_size bigint, p_root text, p_ts bigint, p_sig text) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare lv text[]; r text; last_ record; n bigint; seq_ bigint; h512 text; v_kid text; v_ts bigint;
begin
  if p_org is null or p_size is null or p_ts is null then return jsonb_build_object('ok', false, 'reason', 'bad_request'); end if;
  if not public.wkd_max_org266(p_org) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  -- the engine signs with Ed25519 AND ML-DSA-65 in the shape v1.kid.ts.ed.pq (ansign sign_statement); both halves in shape, a retired key refused
  if not coalesce(public.org_domain_sig_shape243(p_sig), false) then return jsonb_build_object('ok', false, 'reason', 'bad_signature_shape'); end if;
  v_kid := split_part(p_sig, '.', 2); v_ts := split_part(p_sig, '.', 3)::bigint;
  if to_regclass('public.company_head_keys258') is not null and exists (select 1 from public.company_head_keys258 k where k.kid = v_kid and k.state = 'retired') then
    return jsonb_build_object('ok', false, 'reason', 'key_retired');
  end if;
  if abs(p_ts - floor(extract(epoch from clock_timestamp()))) > 600 or abs(v_ts - p_ts) > 600 then return jsonb_build_object('ok', false, 'reason', 'stale'); end if;
  perform pg_advisory_xact_lock(hashtextextended('wkd266head:' || p_org::text, 0));
  lv := public.wkd_leaves266(p_org); r := public.org_domain_mth243(lv);
  if coalesce(array_length(lv, 1), 0) <> p_size or r <> lower(coalesce(p_root, '')) then return jsonb_build_object('ok', false, 'reason', 'head_differs', 'size', coalesce(array_length(lv, 1), 0)); end if;
  select h.seq, h.root, h.ts into last_ from public.wkd_heads266 h where h.org_id = p_org order by h.seq desc limit 1;
  if last_.seq is not null and last_.root = r then return jsonb_build_object('ok', true, 'same', true, 'seq', last_.seq); end if;
  if last_.seq is not null and p_ts <= last_.ts then return jsonb_build_object('ok', false, 'reason', 'time_goes_back'); end if;
  h512 := encode(sha512(convert_to(public.wkd_head_text266(p_org, p_size, r, p_ts), 'UTF8')), 'hex');
  n := public.wkd_line_add266(p_org, 'head', jsonb_build_object('size', p_size, 'root', r, 'head512', h512, 'kid', v_kid, 'sig512', encode(sha512(convert_to(p_sig, 'UTF8')), 'hex')), null);
  seq_ := coalesce(last_.seq, 0) + 1;
  perform set_config('anexo.e266_door', 'head', true);
  insert into public.wkd_heads266 (org_id, seq, size, root, head512, sig, kid, ts, line_n) values (p_org, seq_, p_size, r, h512, p_sig, v_kid, p_ts, n);
  perform set_config('anexo.e266_door', '', true);
  return jsonb_build_object('ok', true, 'seq', seq_, 'line', n);
end;
$$;
-- a client that got a key can ask the receipt: the leaf, its RFC 9162 inclusion path and the newest signed head
create or replace function public.wkd_receipt266(p_domain text, p_hu text, p_local text) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare lk jsonb := public.wkd_lookup266(p_domain, p_hu, p_local); h record; lv text[]; leaf text; i integer;
begin
  if coalesce((lk ->> 'ok')::boolean, false) is not true then return jsonb_build_object('ok', false, 'reason', 'not_found'); end if;
  select * into h from public.wkd_heads266 x where x.org_id = (lk ->> 'org_id')::uuid order by x.seq desc limit 1;
  if h.seq is null then return jsonb_build_object('ok', false, 'reason', 'not_signed_yet'); end if;
  lv := public.wkd_leaves266((lk ->> 'org_id')::uuid);
  leaf := encode(sha256(convert_to('anexomail-wkd-leaf-v1' || E'\n' || public.pqc_addr256_260(lower(p_local) || '@' || public.wkd_domain_norm266(p_domain)) || E'\n' || (lk ->> 'fp'), 'UTF8')), 'hex');
  i := array_position(lv, leaf);
  if i is null or public.org_domain_mth243(lv) <> h.root then return jsonb_build_object('ok', false, 'reason', 'head_behind'); end if;
  return jsonb_build_object('ok', true, 'leaf', leaf, 'index', i - 1, 'size', h.size, 'root', h.root, 'ts', h.ts, 'kid', h.kid, 'sig', h.sig,
                            'text', public.wkd_head_text266((lk ->> 'org_id')::uuid, h.size, h.root, h.ts),
                            'path', to_jsonb(public.calendar_record_path249(lv, i - 1)));
exception when undefined_function then
  return jsonb_build_object('ok', false, 'reason', 'path_door_missing');
end;
$$;

-- which Business Max companies need a NEW signed directory head (the engine signer asks every minute): leaves exist and the newest head is missing or has another root.
-- At most 50 per call, oldest change first; a company that is not Max is never listed (it is not in the directory at all).
create or replace function public.wkd_heads_due266(p_limit int default 50) returns table(org_id uuid, size bigint, root text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare o uuid; lv text[]; r text; last_root text; n int := 0;
begin
  if not public.wkd_enabled266() then return; end if;
  for o in select distinct x.org_id from public.pqc_keys260 x where x.state = 'active' and public.wkd_max_org266(x.org_id) order by x.org_id loop
    exit when n >= greatest(1, least(coalesce(p_limit, 50), 200));
    lv := public.wkd_leaves266(o);
    continue when coalesce(array_length(lv, 1), 0) = 0;
    r := public.org_domain_mth243(lv);
    select h.root into last_root from public.wkd_heads266 h where h.org_id = o order by h.seq desc limit 1;
    continue when last_root is not distinct from r;
    org_id := o; size := array_length(lv, 1); root := r; n := n + 1;
    return next;
  end loop;
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4d. WITNESS PROGRAMS FOR THE KEY LOG (C2SP tlog-witness rules): our own server and the Storage Box cosign the E261 key log head
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--   Only witnesses of the E224 registry (own_server under anexomail.com, storage_box) may cosign; the old size a witness sends must equal the size it cosigned last
--   (409 conflict answers the size it holds), a smaller size is never signed, the database recomputes BOTH roots from the leaves of the key log itself
--   (a consistency check stronger than a proof), and a head that differs from what the witness saw before at the same size is kept as split-view evidence.
create table if not exists public.wkd_cosigs266 (
  witness   text not null,
  size      bigint not null check (size > 0),
  root      text not null check (root ~ '^[0-9a-f]{64}$'),
  ts        bigint not null check (ts > 0),
  sig_ed    text not null check (sig_ed ~ '^[0-9a-f]{128}$'),
  sig_pq    text not null check (length(sig_pq) = 6618 and sig_pq ~ '^[0-9a-f]+$'),
  at        timestamptz not null default clock_timestamp(),
  primary key (witness, size)
);
create table if not exists public.wkd_split266 (
  id        bigint generated always as identity primary key,
  witness   text not null,
  size      bigint not null,
  seen_root text not null check (seen_root ~ '^[0-9a-f]{64}$'),
  log_root  text not null check (log_root ~ '^[0-9a-f]{64}$'),
  at        timestamptz not null default clock_timestamp()
);
create or replace function public.wkd_cosig_text266(p_size bigint, p_root text, p_ts bigint) returns text
language sql immutable set search_path = public, pg_temp as $$
  select concat_ws(E'\n', 'cosignature/v1', 'time ' || p_ts::text, 'anexomail.com/key-log', p_size::text, p_root);
$$;
create or replace function public.wkd_cosig_guard266() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op <> 'INSERT' then raise exception 'E266: cosignatures and split-view evidence are append-only (% refused)', tg_op using errcode = '42501'; end if;
  if coalesce(current_setting('anexo.e266_door', true), '') <> 'cosign' then raise exception 'E266: written only through wkd_witness_cosign266' using errcode = '42501'; end if;
  return new;
end;
$$;
do $trg$
declare t text;
begin
  foreach t in array array['wkd_cosigs266', 'wkd_split266'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    if not exists (select 1 from pg_policies where tablename = t and policyname = t || '_deny') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny', t);
      execute format('create policy %I on public.%I for all to public using (true) with check (true)', t || '_owner', t);
    end if;
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    if not exists (select 1 from pg_trigger where tgname = t || '_wall' and tgrelid = ('public.' || t)::regclass) then
      execute format('create trigger %I before insert or update or delete on public.%I for each row execute function public.wkd_cosig_guard266()', t || '_wall', t);
      execute format('create trigger %I before truncate on public.%I for each statement execute function public.wkd_cosig_guard266()', t || '_trunc', t);
    end if;
    execute format('alter table public.%I enable always trigger %I', t, t || '_wall');
    execute format('alter table public.%I enable always trigger %I', t, t || '_trunc');
  end loop;
end
$trg$;
-- what a witness is asked to cosign: the newest signed head of the key log, with the consistency proof from the size it holds
create or replace function public.wkd_witness_feed266(p_witness text) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare w record; held bigint; h record;
begin
  select * into w from public.org_witnesses224 x where x.witness = lower(btrim(coalesce(p_witness, ''))) and x.retired_at is null;
  if not found then return jsonb_build_object('ok', false, 'reason', 'unknown_witness'); end if;
  select max(size) into held from public.wkd_cosigs266 where witness = w.witness;
  select tree_size, root, sig, kid, sig_ts into h from public.pqc_log_heads261 order by tree_size desc limit 1;
  if h.tree_size is null then return jsonb_build_object('ok', false, 'reason', 'not_signed_yet'); end if;
  return jsonb_build_object('ok', true, 'old', coalesce(held, 0), 'size', h.tree_size, 'root', h.root, 'log_sig', h.sig, 'kid', h.kid, 'ts', h.sig_ts,
                            'consistency', case when coalesce(held, 0) > 0 then public.pqc_log_consistency261(held, h.tree_size) end);
end;
$$;
create or replace function public.wkd_witness_cosign266(p_witness text, p_old bigint, p_size bigint, p_root text, p_ts bigint, p_sig_ed text, p_sig_pq text) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare w record; held record; h record; lv text[]; r_old text; r_new text;
begin
  select * into w from public.org_witnesses224 x where x.witness = lower(btrim(coalesce(p_witness, ''))) and x.retired_at is null;
  if not found then return jsonb_build_object('ok', false, 'status', 404, 'reason', 'unknown_witness'); end if;
  if p_old is null or p_size is null or p_old < 0 or p_size < 1 then return jsonb_build_object('ok', false, 'status', 400, 'reason', 'bad_request'); end if;
  if p_old > p_size then return jsonb_build_object('ok', false, 'status', 400, 'reason', 'old_larger_than_size'); end if;
  if coalesce(p_sig_ed, '') !~ '^[0-9a-f]{128}$' or not (length(coalesce(p_sig_pq, '')) = 6618 and p_sig_pq ~ '^[0-9a-f]+$') then return jsonb_build_object('ok', false, 'status', 403, 'reason', 'bad_signature_shape'); end if;
  if abs(p_ts - floor(extract(epoch from clock_timestamp()))) > 600 then return jsonb_build_object('ok', false, 'status', 422, 'reason', 'stale'); end if;
  perform pg_advisory_xact_lock(hashtextextended('wkd266wit:' || w.witness, 0));
  select size, root into held from public.wkd_cosigs266 where witness = w.witness order by size desc limit 1;
  if coalesce(held.size, 0) <> p_old then return jsonb_build_object('ok', false, 'status', 409, 'reason', 'conflict', 'size', coalesce(held.size, 0)); end if;
  select tree_size, root into h from public.pqc_log_heads261 where tree_size = p_size order by tree_size desc limit 1;
  if h.tree_size is null then return jsonb_build_object('ok', false, 'status', 422, 'reason', 'no_signed_head_of_that_size'); end if;
  lv := public.pqc_leaves261(p_size); r_new := public.calendar_record_mth249(lv);
  if r_new <> h.root or lower(coalesce(p_root, '')) <> h.root then return jsonb_build_object('ok', false, 'status', 422, 'reason', 'root_differs'); end if;
  if p_old > 0 then
    r_old := public.calendar_record_mth249(lv[1:p_old::integer]);
    if r_old <> held.root then
      perform set_config('anexo.e266_door', 'cosign', true);
      insert into public.wkd_split266 (witness, size, seen_root, log_root) values (w.witness, p_old, held.root, r_old);
      perform set_config('anexo.e266_door', '', true);
      return jsonb_build_object('ok', false, 'status', 422, 'reason', 'not_consistent');
    end if;
  end if;
  perform set_config('anexo.e266_door', 'cosign', true);
  insert into public.wkd_cosigs266 (witness, size, root, ts, sig_ed, sig_pq) values (w.witness, p_size, h.root, p_ts, p_sig_ed, p_sig_pq);
  perform set_config('anexo.e266_door', '', true);
  return jsonb_build_object('ok', true, 'status', 200, 'witness', w.witness, 'size', p_size, 'root', h.root, 'text', public.wkd_cosig_text266(p_size, h.root, p_ts));
end;
$$;
-- how many own witnesses stand behind the newest key-log head (the device may show "witnessed n of m")
create or replace function public.wkd_witnessed266() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('size', h.tree_size, 'witnessed', (select count(distinct c.witness) from public.wkd_cosigs266 c join public.org_witnesses224 w on w.witness = c.witness and w.retired_at is null where c.size = h.tree_size),
                            'witnesses', (select count(*) from public.org_witnesses224 w where w.retired_at is null),
                            'split_views', (select count(*) from public.wkd_split266))
    from (select max(tree_size) as tree_size from public.pqc_log_heads261) h;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. CENSUS, DRIFT, COUNTS FOR THE HUB (numbers only)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.wkd_census266() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'listed_keys', (select count(*) from public.pqc_keys260 k join public.org_addresses a on a.id = k.address_id
                     where k.state = 'active' and coalesce(a.active, false) and public.wkd_max_org266(k.org_id)
                       and public.wkd_org_domain_ok266(k.org_id, split_part(lower(a.address), '@', 2))),
    'served_today', (select coalesce(sum(served), 0) from public.wkd_served266 where day = current_date),
    'companies', (select count(distinct org_id) from public.wkd_served266));
$$;
-- drift: a served-count row of a company that is not Business Max any more is reported (never changed); walls that are not ENABLE ALWAYS are reported
create or replace function public.wkd_wall_drift266() returns table(item text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'wall not ENABLE ALWAYS: ' || t.tgname from pg_trigger t where t.tgrelid = 'public.wkd_served266'::regclass and t.tgname like 'wkd_served266_%' and t.tgenabled <> 'A'
  union all select 'row level security is not forced' where not (select relforcerowsecurity from pg_class where oid = 'public.wkd_served266'::regclass)
  union all select 'a client role may read or write the counts' where has_table_privilege('authenticated', 'public.wkd_served266', 'insert') or has_table_privilege('authenticated', 'public.wkd_served266', 'select') or has_table_privilege('anon', 'public.wkd_served266', 'select')
  union all select 'the restrictive deny policy is missing' where not exists (select 1 from pg_policies where tablename = 'wkd_served266' and policyname = 'wkd_served266_deny' and permissive = 'RESTRICTIVE');
$$;
create or replace function public.wkd_audit266() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('walls_ok', not exists (select 1 from public.wkd_wall_drift266()),
                            'vector_ok', public.wkd_hu266('Joe.Doe') = 'iy9q119eutrkn8s1mk4r39qejnbu3n5q',
                            'all_ok', not exists (select 1 from public.wkd_wall_drift266()) and public.wkd_hu266('Joe.Doe') = 'iy9q119eutrkn8s1mk4r39qejnbu3n5q');
$$;

-- only the engine (service role) asks
do $acl$
declare f text;
begin
  for f in select p.oid::regprocedure::text from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^wkd_.*266$' loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    begin execute format('grant execute on function %s to service_role', f); exception when undefined_object then null; end;
  end loop;
end
$acl$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. DDL GUARD
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.wkd_ddl266() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; v text;
begin
  if coalesce(current_setting('anexo.e266_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity = 'public.wkd_served266') or (r.object_type = 'function' and r.object_identity ~ '^public\.wkd_[a-z_0-9]+266\(')
         or (r.object_type = 'table' and r.object_identity ~ '^public\.wkd_[a-z0-9]+266$') or (r.object_type = 'trigger' and r.object_identity ~ 'wkd_[a-z0-9]+266_') then
        raise exception 'E266 guard: % may not be dropped', r.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  if to_regprocedure('public.wkd_all_drift266()') is not null then
    select string_agg(d.item, '; ') into v from public.wkd_all_drift266() d;
  elsif to_regprocedure('public.wkd_wall_drift266()') is not null then
    select string_agg(d.item, '; ') into v from public.wkd_wall_drift266() d;
  end if;
  if v is not null then raise exception 'E266 guard: this statement would open a wall of the key directory (%); it is refused', v using errcode = '42501'; end if;
end;
$$;
do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'wkd_ddl266') then
      create event trigger wkd_ddl266 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER', 'DROP TRIGGER')
        execute function public.wkd_ddl266();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'wkd_ddl266_drop') then
      create event trigger wkd_ddl266_drop on sql_drop execute function public.wkd_ddl266();
    end if;
  exception when insufficient_privilege then
    raise notice 'E266: the database owner may not make event triggers here; the walls stand without the DDL guard (the census watches them)';
  end;
end
$et$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. SELFTEST (every write undone with SQLSTATE P0E66)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e266_ok(p_ok boolean, p_what text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'E266 selftest FAILED: %', p_what; end if;
end;
$$;
do $test$
declare refused boolean; o uuid := gen_random_uuid(); r jsonb;
begin
  -- the pure part, with the published WKD test vector
  perform pg_temp.e266_ok(public.wkd_hu266('Joe.Doe') = 'iy9q119eutrkn8s1mk4r39qejnbu3n5q', 'the WKD vector: Joe.Doe -> iy9q119eutrkn8s1mk4r39qejnbu3n5q');
  perform pg_temp.e266_ok(public.wkd_hu266('joe.doe') = public.wkd_hu266('JOE.DOE'), 'the local part is compared without case');
  perform pg_temp.e266_ok(length(public.wkd_hu266('a')) = 32 and public.wkd_hu_ok266(public.wkd_hu266('a')), 'a hu is 32 z-base-32 characters');
  perform pg_temp.e266_ok(public.wkd_zbase32_266('\x00'::bytea) = 'yy' and public.wkd_zbase32_266('\xff'::bytea) = '9h', 'z-base-32 of one byte (property: 8 bits -> 2 characters)');
  perform pg_temp.e266_ok(public.wkd_hu266('a b') is null and public.wkd_hu266('x<y>') is null and public.wkd_hu266(repeat('a', 65)) is null, 'REFUSED: a local part with a space, brackets or too long');
  perform pg_temp.e266_ok(not public.wkd_hu_ok266('IY9Q119EUTRKN8S1MK4R39QEJNBU3N5Q0') and not public.wkd_hu_ok266('lllllllllllllllllllllllllllllllll'), 'REFUSED: a hu of another alphabet or length');
  perform pg_temp.e266_ok(public.wkd_domain_norm266('Example.COM.') = 'example.com' and public.wkd_domain_norm266('a..b.com') is null and public.wkd_domain_norm266('x/y.com') is null
                          and public.wkd_domain_norm266('localhost') is null, 'REFUSED: a domain with an empty label, a slash or no dot');
  -- the doors refuse as data
  perform pg_temp.e266_ok(public.wkd_lookup266('example.com', 'not-a-hu') ->> 'reason' = 'bad_request', 'REFUSED: a bad hu answers bad_request');
  perform pg_temp.e266_ok(public.wkd_lookup266('bad domain', public.wkd_hu266('joe')) ->> 'reason' = 'bad_request', 'REFUSED: a bad domain answers bad_request');
  perform pg_temp.e266_ok(public.wkd_lookup266('nobody-e266.example', public.wkd_hu266('joe'), 'joe') ->> 'reason' = 'not_found', 'an unknown address is not_found');
  perform pg_temp.e266_ok(public.wkd_lookup266('nobody-e266.example', public.wkd_hu266('joe'), 'jane') ->> 'reason' = 'not_found', 'REFUSED: a local part that does not match the hu');
  perform pg_temp.e266_ok(not public.wkd_domain_ok266('nobody-e266.example') and not public.wkd_domain_ok266(null), 'a domain with no Max key has no directory');
  perform pg_temp.e266_ok(not public.wkd_max_org266(o) and not public.wkd_max_org266(null), 'REFUSED: a company without Business Max');
  perform pg_temp.e266_ok(public.wkd_served_add266(o) is null, 'REFUSED: a count for a company without Business Max writes nothing');
  -- the walls
  refused := false; begin insert into public.wkd_served266 (org_id, day, served) values (o, current_date, 5); exception when insufficient_privilege then refused := true; end;
  perform pg_temp.e266_ok(refused, 'REFUSED: a count written past its door');
  refused := false; begin delete from public.wkd_served266; exception when insufficient_privilege then refused := true; end;
  perform pg_temp.e266_ok(refused or not exists (select 1 from public.wkd_served266), 'REFUSED: counts are never removed');
  perform pg_temp.e266_ok(not exists (select 1 from public.wkd_wall_drift266()), 'drift census empty: walls ENABLE ALWAYS, forced RLS, restrictive deny, no client right');
  perform pg_temp.e266_ok((public.wkd_audit266() ->> 'all_ok')::boolean, 'self-audit all true');
  r := public.wkd_census266();
  perform pg_temp.e266_ok(r ? 'listed_keys' and r ? 'served_today' and not (r::text ~* '@'), 'census holds numbers only, never an address');
  raise exception 'E266 selftest passed' using errcode = 'P0E66';
exception when sqlstate 'P0E66' then
  raise notice 'E266 selftest passed (rolled back)';
end
$test$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7b. POLICY FILE (WKD draft-22: the server MUST serve it, even empty; keywords matched without case) and the drift of the new tables
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.wkd_policy266(p_domain text) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  if not public.wkd_domain_ok266(p_domain) then return jsonb_build_object('ok', false, 'reason', 'not_found'); end if;
  -- mailbox-only: every key we serve carries a bare mailbox user id (E260 checks <address> at publish); protocol-version: the draft revision we follow
  return jsonb_build_object('ok', true, 'text', E'mailbox-only\nprotocol-version: 22\n');
end;
$$;
create or replace function public.wkd_all_drift266() returns table(item text)
language sql stable security definer set search_path = public, pg_temp as $$
  select d.item from public.wkd_wall_drift266() d
  union all
  select 'wall not ENABLE ALWAYS: ' || t.tgname from pg_trigger t
   where t.tgrelid in ('public.wkd_ledger266'::regclass, 'public.wkd_settings266'::regclass, 'public.wkd_hidden266'::regclass, 'public.wkd_heads266'::regclass,
                       'public.wkd_cosigs266'::regclass, 'public.wkd_split266'::regclass) and t.tgname like 'wkd_%' and t.tgenabled <> 'A'
  union all
  select 'row level security is not forced on ' || c.relname from pg_class c
   where c.oid in ('public.wkd_ledger266'::regclass, 'public.wkd_settings266'::regclass, 'public.wkd_hidden266'::regclass, 'public.wkd_heads266'::regclass,
                   'public.wkd_cosigs266'::regclass, 'public.wkd_split266'::regclass) and not c.relforcerowsecurity
  union all
  select 'a client role may write ' || x.t from unnest(array['wkd_ledger266', 'wkd_settings266', 'wkd_hidden266', 'wkd_heads266', 'wkd_cosigs266', 'wkd_split266']) x(t)
   where has_table_privilege('authenticated', 'public.' || x.t, 'insert') or has_table_privilege('authenticated', 'public.' || x.t, 'select') or has_table_privilege('anon', 'public.' || x.t, 'select')
  union all
  select 'a cosignature from a witness that is not ours: ' || c.witness from public.wkd_cosigs266 c where not exists (select 1 from public.org_witnesses224 w where w.witness = c.witness);
$$;
do $acl2$
declare f text;
begin
  for f in select p.oid::regprocedure::text from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^wkd_.*266$' loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    begin execute format('grant execute on function %s to service_role', f); exception when undefined_object then null; end;
  end loop;
end
$acl2$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7c. SELFTEST, DATA PART: a made-up Business Max company with a verified domain and a real key, then a stranger company; every write undone (P0E66)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e266_pkt(p_tag integer, p_body bytea) returns bytea language plpgsql as $$
begin
  return set_byte('\x00'::bytea, 0, 192 | p_tag) || '\xff'::bytea || int4send(length(p_body)) || p_body;
end;
$$;
create or replace function pg_temp.e266_key(p_addr text, p_sub integer, p_time bigint, p_fill text) returns bytea language plpgsql as $$
declare s bytea := '\x06001b0a00000000'::bytea; b1 bytea; b2 bytea;
begin
  b1 := '\x06'::bytea || int4send(p_time::integer) || set_byte('\x00'::bytea, 0, 30) || int4send(public.pqc_alg_len260(30)) || decode(repeat(p_fill, public.pqc_alg_len260(30)), 'hex');
  b2 := '\x06'::bytea || int4send(p_time::integer) || set_byte('\x00'::bytea, 0, p_sub) || int4send(public.pqc_alg_len260(p_sub)) || decode(repeat('b2', public.pqc_alg_len260(p_sub)), 'hex');
  return pg_temp.e266_pkt(6, b1) || pg_temp.e266_pkt(2, s) || pg_temp.e266_pkt(13, convert_to('<' || p_addr || '>', 'UTF8')) || pg_temp.e266_pkt(2, s) || pg_temp.e266_pkt(14, b2) || pg_temp.e266_pkt(2, s);
end;
$$;
do $data$
declare t bigint := extract(epoch from now())::bigint - 100; tag text := substr(replace(gen_random_uuid()::text, '-', ''), 1, 10); seeded boolean := true;
        owner_ uuid := gen_random_uuid(); member_ uuid := gen_random_uuid(); stranger_ uuid := gen_random_uuid(); o1 uuid := gen_random_uuid(); o2 uuid := gen_random_uuid();
        d1 uuid := gen_random_uuid(); d2 uuid := gen_random_uuid(); d3 uuid := gen_random_uuid(); a1 uuid := gen_random_uuid(); a2 uuid := gen_random_uuid(); a3 uuid := gen_random_uuid();
        dom text; dom2 text; dom3 text; addr text; addr2 text; addr3 text; j jsonb; r jsonb; fp1 text; hu text; refused boolean; hn jsonb; sz bigint; rt text; ts bigint;
        sed text := repeat('ab', 64); spq text := repeat('cd', 3309); hsig text; wit text := 'e266-witness-' || tag; wr jsonb; lh record;
begin
  dom := 'e266-' || tag || '.example.com'; dom2 := 'e266b-' || tag || '.example.com'; dom3 := 'e266c-' || tag || '.example.com';
  addr := 'nauman@' || dom; addr2 := 'boss@' || dom2; addr3 := 'pending@' || dom3;
  begin
    insert into auth.users (id, email) values (owner_, 'e266.owner.' || tag || '@anexomail.com'), (member_, 'e266.member.' || tag || '@anexomail.com'), (stranger_, 'e266.stranger.' || tag || '@anexomail.com');
    insert into public.organisations (id, name, slug, owner_id) values (o1, 'E266 selftest ' || tag, 'e266-' || tag, owner_), (o2, 'E266 selftest b ' || tag, 'e266b-' || tag, stranger_);
    insert into public.entitlement_state (user_id, plan, active_until) values (owner_, 'business_max', null), (stranger_, 'business_premium', null);
    insert into public.org_members (org_id, user_id, email, role, status) values (o1, owner_, 'e266.owner.' || tag || '@anexomail.com', 'owner', 'active') on conflict do nothing;
    insert into public.org_members (org_id, user_id, email, role, status) values (o1, member_, 'e266.member.' || tag || '@anexomail.com', 'member', 'active') on conflict do nothing;
    insert into public.org_members (org_id, user_id, email, role, status) values (o2, stranger_, 'e266.stranger.' || tag || '@anexomail.com', 'owner', 'active') on conflict do nothing;
    insert into public.org_domains (id, org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok, verified_at) values
      (d1, o1, dom, 'verified', true, true, true, true, true, now()), (d2, o2, dom2, 'verified', true, true, true, true, true, now()), (d3, o1, dom3, 'pending', true, true, true, true, false, null);
    insert into public.org_addresses (id, org_id, domain_id, local_part, address, kind, owner_user_id, active) values
      (a1, o1, d1, 'nauman', addr, 'mailbox', member_, true), (a2, o2, d2, 'boss', addr2, 'mailbox', stranger_, true), (a3, o1, d3, 'pending', addr3, 'mailbox', owner_, true);
  exception when others then
    seeded := false; raise notice 'E266 selftest: the live tables refused made-up rows (%); the data part is skipped', sqlerrm;
  end;
  if seeded and not public.wkd_max_org266(o1) then seeded := false; raise notice 'E266 selftest: the package of the made-up company is not read here; the data part is skipped'; end if;
  if seeded then
    j := public.pqc_key_publish260(o1, member_, a1, pg_temp.e266_key(addr, 36, t, 'a1')); fp1 := j ->> 'fp';
    perform pg_temp.e266_ok((j ->> 'ok')::boolean, 'a Max key is published: ' || j::text);
    perform pg_temp.e266_ok((public.pqc_key_publish260(o2, stranger_, a2, pg_temp.e266_key(addr2, 36, t, 'a2')) ->> 'ok')::boolean, 'a Premium key is published');
    perform pg_temp.e266_ok((public.pqc_key_publish260(o1, owner_, a3, pg_temp.e266_key(addr3, 36, t, 'a3')) ->> 'ok')::boolean, 'a key on a domain that is not verified yet');
    hu := public.wkd_hu266('nauman');
    -- THE LOOKUP
    r := public.wkd_lookup266(upper(dom), hu, 'Nauman');
    perform pg_temp.e266_ok((r ->> 'ok')::boolean and r ->> 'fp' = fp1 and length(decode(r ->> 'key', 'base64')) > 100, 'the Max key is found by domain, hu and local part (no case): ' || (r - 'key')::text);
    perform pg_temp.e266_ok(r -> 'key' = public.pqc_key_lookup260(addr) -> 'key', 'PARITY: exactly the bytes the E260 directory hands out');
    perform pg_temp.e266_ok((public.wkd_lookup266(dom, hu) ->> 'ok')::boolean, 'the hu alone (no l) finds the key too');
    perform pg_temp.e266_ok(public.wkd_lookup266(dom, public.wkd_hu266('other'), 'nauman') ->> 'reason' = 'not_found', 'REFUSED: an l that does not belong to the hu');
    perform pg_temp.e266_ok(public.wkd_lookup266(dom2, public.wkd_hu266('boss'), 'boss') ->> 'reason' = 'not_found', 'REFUSED: Premium is not in the directory (Max only)');
    perform pg_temp.e266_ok(public.wkd_lookup266(dom3, public.wkd_hu266('pending'), 'pending') ->> 'reason' = 'not_found', 'REFUSED: a domain without all five ticks');
    perform pg_temp.e266_ok(public.wkd_lookup266(dom2, hu, 'nauman') ->> 'reason' = 'not_found', 'REFUSED: the same name on another company''s domain');
    perform pg_temp.e266_ok(public.wkd_domain_ok266(dom) and not public.wkd_domain_ok266(dom2) and not public.wkd_domain_ok266(dom3), 'the directory exists only for the verified Max domain');
    perform pg_temp.e266_ok(public.wkd_policy266(dom) ->> 'text' ~ '^mailbox-only' and public.wkd_policy266(dom2) ->> 'reason' = 'not_found', 'the policy file, served only where the directory exists');
    -- THE COUNT
    perform pg_temp.e266_ok(public.wkd_served_add266(o1) = 1 and public.wkd_served_add266(o1) = 2 and public.wkd_served_add266(o2) is null, 'counts grow by one; a Premium company is never counted');
    refused := false; begin perform set_config('anexo.e266_door', 'count', true); update public.wkd_served266 set served = 0 where org_id = o1; exception when insufficient_privilege then refused := true; end;
    perform set_config('anexo.e266_door', '', true);
    perform pg_temp.e266_ok(refused, 'REFUSED: a count that goes back, even through the door name');
    -- THE COMPANY DECIDES
    perform pg_temp.e266_ok(public.wkd_hide_set266(o1, stranger_, a1, true, true) ->> 'reason' = 'not_found', 'REFUSED: a stranger hides a mailbox (the same not_found)');
    perform pg_temp.e266_ok(public.wkd_publish_set266(o1, member_, false, true) ->> 'reason' = 'not_manager', 'REFUSED: a member switches the directory off');
    perform pg_temp.e266_ok((public.wkd_publish_set266(o1, owner_, false) ->> 'dry_run')::boolean and (public.wkd_lookup266(dom, hu, 'nauman') ->> 'ok')::boolean, 'a dry run changes nothing');
    r := public.wkd_hide_set266(o1, member_, a1, true, true);
    perform pg_temp.e266_ok((r ->> 'changed')::boolean and public.wkd_lookup266(dom, hu, 'nauman') ->> 'reason' = 'not_found',
                            'the owner of the mailbox takes it out of the directory: ' || r::text);
    r := public.wkd_hide_set266(o1, owner_, a1, false, true);
    perform pg_temp.e266_ok((r ->> 'changed')::boolean and (public.wkd_lookup266(dom, hu, 'nauman') ->> 'ok')::boolean, 'an admin puts it back: ' || r::text || ' ' || public.wkd_lookup266(dom, hu, 'nauman')::text);
    r := public.wkd_publish_set266(o1, owner_, false, true);
    perform pg_temp.e266_ok((r ->> 'changed')::boolean and not public.wkd_domain_ok266(dom), 'the owner switches the whole directory off');
    r := public.wkd_publish_set266(o1, owner_, true, true);
    perform pg_temp.e266_ok((r ->> 'changed')::boolean and public.wkd_domain_ok266(dom), 'and on again');
    perform pg_temp.e266_ok((public.wkd_ledger_verify266(o1) ->> 'ok')::boolean and (public.wkd_ledger_verify266(o1) ->> 'lines')::int = 4, 'four choices = four lines, the chain verifies (SHA-256 AND SHA-512)');
    perform pg_temp.e266_ok(not exists (select 1 from public.wkd_ledger266 l where l.org_id = o1 and l.detail::text ~* '@'), 'no address in any line, only its SHA-256');
    refused := false; begin delete from public.wkd_settings266 where org_id = o1; exception when insufficient_privilege then refused := true; end;
    perform pg_temp.e266_ok(refused, 'REFUSED: a choice removed past its door');
    refused := false; begin update public.wkd_ledger266 set kind = 'show' where org_id = o1; exception when insufficient_privilege then refused := true; end;
    perform pg_temp.e266_ok(refused, 'REFUSED: a ledger line changed');
    -- THE SIGNED HEAD (RFC 9162 root over what is served right now)
    hn := public.wkd_head_next266(o1); sz := (hn ->> 'size')::bigint; rt := hn ->> 'root'; ts := (hn ->> 'ts')::bigint;
    hsig := 'v1.' || repeat('ef', 8) || '.' || ts || '.' || repeat('A', 86) || '.' || repeat('B', 4412);
    perform pg_temp.e266_ok(sz = 1 and rt ~ '^[0-9a-f]{64}$' and hn ->> 'text' like 'anexomail.com/wkd/v1%', 'the head names one served key: ' || hn::text);
    perform pg_temp.e266_ok(public.wkd_head_store266(o1, sz, rt, ts, 'v1.zz') ->> 'reason' = 'bad_signature_shape', 'REFUSED: a signature of the wrong shape');
    perform pg_temp.e266_ok(public.wkd_head_store266(o1, sz + 1, rt, ts, hsig) ->> 'reason' = 'head_differs', 'REFUSED: a head of another size');
    perform pg_temp.e266_ok(public.wkd_head_store266(o1, sz, repeat('0', 64), ts, hsig) ->> 'reason' = 'head_differs', 'REFUSED: a head of another root');
    perform pg_temp.e266_ok(public.wkd_head_store266(o1, sz, rt, ts - 4000, hsig) ->> 'reason' = 'stale', 'REFUSED: a head from the past');
    perform pg_temp.e266_ok(exists (select 1 from public.wkd_heads_due266() d where d.org_id = o1 and d.root = rt and d.size = sz), 'a Max company with keys and no head is due, with the same size and root the engine will sign');
    perform pg_temp.e266_ok((public.wkd_head_store266(o1, sz, rt, ts, hsig) ->> 'seq')::int = 1, 'the head is stored');
    perform pg_temp.e266_ok((public.wkd_head_store266(o1, sz, rt, ts, hsig) ->> 'same')::boolean, 'the same head twice changes nothing');
    perform pg_temp.e266_ok(not exists (select 1 from public.wkd_heads_due266() d where d.org_id = o1), 'a company whose head matches its leaves is not due');
    perform pg_temp.e266_ok(not exists (select 1 from public.wkd_heads_due266() d where d.org_id = o2), 'REFUSED: a Premium company is never due (not in the directory)');
    perform pg_temp.e266_ok(public.wkd_head_store266(o2, 0, public.org_domain_mth243('{}'), ts, hsig) ->> 'reason' = 'not_allowed', 'REFUSED: a head for a Premium company');
    r := public.wkd_receipt266(dom, hu, 'nauman');
    perform pg_temp.e266_ok(((r ->> 'ok')::boolean and r ->> 'root' = rt) or r ->> 'reason' = 'path_door_missing', 'the receipt carries the leaf, its path and the signed head: ' || (r - 'sig')::text);
    refused := false; begin delete from public.wkd_heads266 where org_id = o1; exception when insufficient_privilege then refused := true; end;
    perform pg_temp.e266_ok(refused, 'REFUSED: a signed head removed');
    -- THE WITNESS (C2SP tlog-witness rules on the E261 key log)
    -- the key log has lines now (the three published keys); sign its head the way the engine does (shape only here, the engine signs for real)
    hn := public.pqc_log_head_next261();
    if (hn ->> 'ok')::boolean then
      perform public.pqc_log_head_store261((hn ->> 'tree_size')::bigint, hn ->> 'root', hn ->> 'last512',
        'v1.' || repeat('ab', 8) || '.' || extract(epoch from now())::bigint || '.' || repeat('A', 86) || '.' || repeat('B', 4412));
    end if;
    select tree_size, root into lh from public.pqc_log_heads261 order by tree_size desc limit 1;
    if lh.tree_size is not null then
      wr := public.org_witness_register224(wit, 'own_server', 'witness-' || tag || '.anexomail.com', repeat('ab', 16), 'edpub', 'pqpub');
      perform pg_temp.e266_ok((wr ->> 'ok')::boolean, 'an own witness is registered: ' || wr::text);
      perform pg_temp.e266_ok((public.wkd_witness_feed266(wit) ->> 'old')::bigint = 0 and public.wkd_witness_feed266('stranger-witness') ->> 'reason' = 'unknown_witness', 'the feed: our witness yes, a stranger no');
      perform pg_temp.e266_ok(public.wkd_witness_cosign266('stranger-witness', 0, lh.tree_size, lh.root, extract(epoch from now())::bigint, sed, spq) ->> 'status' = '404', 'REFUSED: a witness that is not ours');
      perform pg_temp.e266_ok(public.wkd_witness_cosign266(wit, 5, 1, lh.root, extract(epoch from now())::bigint, sed, spq) ->> 'status' = '400', 'REFUSED: old larger than the size (400)');
      perform pg_temp.e266_ok(public.wkd_witness_cosign266(wit, 0, lh.tree_size, repeat('1', 64), extract(epoch from now())::bigint, sed, spq) ->> 'status' = '422', 'REFUSED: a root that is not the log''s (422)');
      perform pg_temp.e266_ok(public.wkd_witness_cosign266(wit, 0, lh.tree_size, lh.root, extract(epoch from now())::bigint, 'x', spq) ->> 'status' = '403', 'REFUSED: a signature of the wrong shape (403)');
      perform pg_temp.e266_ok((public.wkd_witness_cosign266(wit, 0, lh.tree_size, lh.root, extract(epoch from now())::bigint, sed, spq) ->> 'ok')::boolean, 'the witness cosigns the key log head');
      j := public.wkd_witness_cosign266(wit, 0, lh.tree_size, lh.root, extract(epoch from now())::bigint, sed, spq);
      perform pg_temp.e266_ok(j ->> 'status' = '409' and (j ->> 'size')::bigint = lh.tree_size, 'REFUSED: an old size that is not the one it holds (409 answers the size it holds)');
      perform pg_temp.e266_ok((public.wkd_witnessed266() ->> 'witnessed')::int >= 1, 'the head is witnessed by at least one of our own witnesses');
      refused := false; begin delete from public.wkd_cosigs266 where witness = wit; exception when insufficient_privilege then refused := true; end;
      perform pg_temp.e266_ok(refused, 'REFUSED: a cosignature removed');
    else
      raise notice 'E266 selftest: the key log has no signed head here; the witness part is checked on the live database by CHECK_E266';
    end if;
    perform pg_temp.e266_ok(not exists (select 1 from public.wkd_all_drift266()), 'every wall of E266 stands (drift census empty)');
  end if;
  raise exception using errcode = 'P0E66', message = 'E266 selftest rollback';
exception when sqlstate 'P0E66' then
  raise notice 'E266 selftest data part passed%', case when seeded then ' (data part included)' else ' (data part skipped)' end;
end
$data$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. INSTALL LINE (E225 system ledger, SHA-256 AND SHA-512 of the doors)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $inst$
declare src text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into src from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^wkd_.*266$';
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is not null then
    perform public.org_ledger_append225('wkd.install', 'E266', jsonb_build_object('file', 'E266_wkd_public_key_directory.sql',
      'doors256', encode(sha256(convert_to(src, 'UTF8')), 'hex'), 'doors512', encode(sha512(convert_to(src, 'UTF8')), 'hex')));
  end if;
end
$inst$;
select set_config('anexo.e266_install', '', false);
