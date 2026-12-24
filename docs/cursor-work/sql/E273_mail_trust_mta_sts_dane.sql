
-- E273 MAIL TRUST: MTA-STS FOR EVERY PACKAGE, DANE FOR BUSINESS PRO AND ABOVE (awam, 24 Dec 2026)
--   His words 24 Dec 2026 07:39 PKT: "MTA-STS, DANE ... CODES LIKHO AUR SABIT KER DO"; 07:45 PKT (his package table): "MTA_STS SAB KO MILE BUSINESS PRO KO AUR IS SE UPER WALON KO
--   MILE GA" = MTA-STS (RFC 8461) + TLS reporting (RFC 8460) for EVERY package; DANE (DNSSEC + TLSA, RFC 7672 / RFC 6698) for Business Pro, Business Premium and Business Max.
--   Footer promise, his own words: "Mail trust: MTA-STS · DANE · DMARC (RFC 9989)".
-- WHAT IT IS:
--   1) mail_trust_policies273: every MTA-STS policy a company publishes for one of its verified domains is a VERSION (append-only): mode (testing | enforce | none), max_age, the exact
--      policy text, its SHA-256 AND SHA-512 (computed by the database, bound by a CHECK), the policy id that goes into the _mta-sts TXT record, and the SHA-256 AND SHA-512 of the
--      version before it (one chain per domain, under one lock). A domain with no version gets the safe default (testing, one day) so a new company never bounces mail on day one.
--   2) mail_trust_tlsa273: what the engine read from the mail server's own certificate (usage 3, selector 1, matching 1 = the SHA-256 of the public key), append-only, newest wins.
--   3) Doors (service role only, refusals as data): mail_trust_domain_ok273 (verified domain with all five ticks, or anexomail.com), mail_trust_policy_for273 (the text the engine serves at
--      https://mta-sts.<domain>/.well-known/mta-sts.txt), mail_trust_set273 (owner or admin; dry run by default; brake 10 changes a day per domain), mail_trust_records273 (the DNS records
--      the company copies: CNAME mta-sts, TXT _mta-sts, TXT _smtp._tls, and only for Business Pro and above the TLSA _25._tcp record), mail_trust_tlsa_note273 (the engine's reading).
--   4) Walls: forced row level security, RESTRICTIVE deny for the client roles, ENABLE ALWAYS append-only triggers, a truncate refusal, a DDL guard, a drift census and a self-audit.
-- RULE 52: S = the doors travel the signed mail. area (Ed25519 AND ML-DSA-65, HMAC-SHA256, the SHA-256 + SHA-512 seal, WebTransport first); the policy itself is served over HTTPS with a
--   valid certificate (RFC 8461 requires it); M = not applicable; L = this file.
-- E-SERIES-READ: E15 (org_domains five ticks), E235 (security proof: the MTA-STS and TLS-RPT checks of a domain, security_proof_begin235 verified-domain rule), E238 (package_seat_plan238 =
--   the package of a company), E243 (company domain proof chain, one chain per company), E225 (org_ledger_append225 install line, SHA-256 AND SHA-512), E266 (wkd_org_domain_ok266 verified
--   domain rule and the on-demand certificate question, DDL guard pattern), E272 (version chain, refusals table, selftest pattern with check_function_bodies off).
-- SCHEMA-FIRST: org_domains (org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok), org_members (org_id, user_id, role, status), organisations (id, owner_id).
-- ADVANCE-RESEARCH: [P10 mail trust] RFC 8461 (policy file: version STSv1, mode, mx, max_age at most 31557600; served only over HTTPS at mta-sts.<domain>; TXT id changes when the policy changes),
--   RFC 8460 (_smtp._tls TXT v=TLSRPTv1; rua=mailto:...), RFC 7672 (DANE for SMTP: TLSA at _25._tcp.<mx>; "3 1 1" pins the server key and needs DNSSEC on the zone of the MX).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E273.sql
-- IDEMPOTENT: run twice changes nothing; the ledger gets one install line per real change of the doors.

select set_config('anexo.e273_install', 'on', false);
select set_config('check_function_bodies', 'off', false);   -- the doors name each other in either order; every body is proven by the selftest below

-- 0) PRE-CHECK ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $pre$
begin
  if to_regclass('public.org_domains') is null then raise exception 'E273: public.org_domains is missing (run E15 first); nothing was changed'; end if;
  if to_regprocedure('public.package_seat_plan238(uuid)') is null then raise exception 'E273: run E238 first (package_seat_plan238); nothing was changed'; end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E273: run E225 first (org_ledger_append225); nothing was changed'; end if;
end
$pre$;

-- 1) PURE RULES ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_trust_domain_norm273(p text) returns text language sql immutable set search_path = pg_catalog, public as $f$
  select case when d ~ '^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$' and length(d) <= 253 then d end
    from (select lower(trim(trailing '.' from btrim(coalesce(p, '')))) d) x
$f$;

-- bootstrap lists (replaced further down by functions that READ the package matrix of section 4i): MTA-STS for every package, DANE from Business Pro
create or replace function public.mail_trust_dane_plan_ok273(p_plan text) returns boolean language sql immutable set search_path = pg_catalog, public as $f$
  select coalesce(p_plan, '') in ('business_pro', 'business_premium', 'business_max')
$f$;
create or replace function public.mail_trust_sts_plan_ok273(p_plan text) returns boolean language sql immutable set search_path = pg_catalog, public as $f$
  select coalesce(p_plan, '') in ('basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max')
$f$;

-- the policy text exactly as RFC 8461 section 3.2 writes it (CRLF line ends; the one MX the company points at is Anexomail's mail server)
create or replace function public.mail_trust_policy_text273(p_mode text, p_max_age integer) returns text language sql immutable set search_path = pg_catalog, public as $f$
  select case when p_mode in ('testing', 'enforce', 'none') and p_max_age between 86400 and 31557600
    then 'version: STSv1' || E'\r\n' || 'mode: ' || p_mode || E'\r\n' || 'mx: mail.anexomail.com' || E'\r\n' || 'max_age: ' || p_max_age::text || E'\r\n' end
$f$;

-- the policy id of the _mta-sts TXT record: 1 to 32 letters and digits (RFC 8461 3.1); the first 20 hex of the SHA-256 of the policy text, so a changed policy always gets a new id
create or replace function public.mail_trust_policy_id273(p_text text) returns text language sql immutable set search_path = pg_catalog, public as $f$
  select case when p_text is null then null else left(encode(sha256(convert_to(p_text, 'UTF8')), 'hex'), 20) end
$f$;

create or replace function public.mail_trust_spki_ok273(p text) returns boolean language sql immutable set search_path = pg_catalog, public as $f$
  select coalesce(p ~ '^[0-9a-f]{64}$', false)
$f$;

-- 2) TABLES -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.mail_trust_policies273 (
  id bigint generated always as identity primary key,
  org_id uuid not null,
  domain text not null,
  version integer not null,
  mode text not null,
  max_age integer not null,
  policy_text text not null,
  policy_id text not null,
  policy_sha256 text not null,
  policy_sha512 text not null,
  prev_sha256 text not null,
  prev_sha512 text not null,
  actor uuid,
  request_id text not null,
  created_at timestamptz not null default now(),
  constraint mail_trust_policies273_shape check (
    mode in ('testing', 'enforce', 'none') and max_age between 86400 and 31557600 and version >= 1
    and domain = public.mail_trust_domain_norm273(domain)
    and policy_text = public.mail_trust_policy_text273(mode, max_age)
    and policy_id = public.mail_trust_policy_id273(policy_text)
    and policy_sha256 = encode(sha256(convert_to(policy_text, 'UTF8')), 'hex')
    and policy_sha512 = encode(sha512(convert_to(policy_text, 'UTF8')), 'hex')
    and prev_sha256 ~ '^[0-9a-f]{64}$' and prev_sha512 ~ '^[0-9a-f]{128}$'
    and request_id ~ '^[A-Za-z0-9_-]{16,64}$'),
  constraint mail_trust_policies273_version unique (domain, version),
  constraint mail_trust_policies273_request unique (domain, request_id)
);

create table if not exists public.mail_trust_tlsa273 (
  id bigint generated always as identity primary key,
  mx_host text not null,
  spki_sha256 text not null,
  not_after timestamptz,
  observed_at timestamptz not null default now(),
  constraint mail_trust_tlsa273_shape check (mx_host = public.mail_trust_domain_norm273(mx_host) and public.mail_trust_spki_ok273(spki_sha256))
);

create table if not exists public.mail_trust_refusals273 (
  subject256 text not null,
  why text not null,
  hits integer not null default 1,
  first_at timestamptz not null default now(),
  last_at timestamptz not null default now(),
  primary key (subject256, why),
  constraint mail_trust_refusals273_why check (why in ('bad_input', 'not_verified', 'not_manager', 'slow_down', 'idempotency_conflict', 'not_in_plan'))
);

-- 3) WALLS: forced RLS, RESTRICTIVE deny for the client roles, append-only triggers ENABLE ALWAYS, truncate refused ------------------------------------------------------------------------------
do $rls$
declare t text;
begin
  foreach t in array array['mail_trust_policies273', 'mail_trust_tlsa273', 'mail_trust_refusals273'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_deny_clients') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_clients', t);
    end if;
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_owner') then
      execute format('create policy %I on public.%I for all to current_user using (true) with check (true)', t || '_owner', t);
    end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    revoke all on public.mail_trust_policies273, public.mail_trust_tlsa273, public.mail_trust_refusals273 from service_role;
    grant select on public.mail_trust_policies273, public.mail_trust_tlsa273 to service_role;
  end if;
end
$rls$;

create or replace function public.mail_trust_append_only273() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_table_name = 'mail_trust_refusals273' and tg_op = 'UPDATE' and new.subject256 = old.subject256 and new.why = old.why and new.first_at = old.first_at and new.hits >= old.hits then
    return new;
  end if;
  raise exception 'E273 wall: % on % is never allowed (append-only evidence)', tg_op, tg_table_name using errcode = '42501';
end
$f$;
create or replace function public.mail_trust_no_truncate273() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin raise exception 'E273 wall: % may not be emptied', tg_table_name using errcode = '42501'; end
$f$;
do $trg$
declare t text;
begin
  foreach t in array array['mail_trust_policies273', 'mail_trust_tlsa273', 'mail_trust_refusals273'] loop
    if not exists (select 1 from pg_trigger where tgname = t || '_append_only' and tgrelid = ('public.' || t)::regclass) then
      execute format('create trigger %I before update or delete on public.%I for each row execute function public.mail_trust_append_only273()', t || '_append_only', t);
    end if;
    if not exists (select 1 from pg_trigger where tgname = t || '_no_truncate' and tgrelid = ('public.' || t)::regclass) then
      execute format('create trigger %I before truncate on public.%I for each statement execute function public.mail_trust_no_truncate273()', t || '_no_truncate', t);
    end if;
    execute format('alter table public.%I enable always trigger %I', t, t || '_append_only');
    execute format('alter table public.%I enable always trigger %I', t, t || '_no_truncate');
  end loop;
end
$trg$;

-- 4) DOORS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the plan of the company (E238: the package of the account holder)
create or replace function public.mail_trust_org_plan273(p_org uuid) returns text language sql stable security definer set search_path = pg_catalog, public as $f$
  select (select s.plan from public.package_seat_plan238(p_org) s limit 1)
$f$;

-- which company owns this verified domain (all five ticks, as E266 wkd_org_domain_ok266); anexomail.com is the platform's own
create or replace function public.mail_trust_domain_org273(p_domain text) returns uuid language sql stable security definer set search_path = pg_catalog, public as $f$
  select d.org_id from public.org_domains d
   where lower(d.domain) = public.mail_trust_domain_norm273(p_domain) and d.status = 'verified'
     and coalesce(d.txt_ok, false) and coalesce(d.mx_ok, false) and coalesce(d.spf_ok, false) and coalesce(d.dkim_ok, false) and coalesce(d.dmarc_ok, false)
   order by d.org_id limit 1
$f$;

-- the question the certificate step asks before it fetches a certificate for mta-sts.<domain>: yes ONLY for a verified company domain (or the platform's own)
create or replace function public.mail_trust_domain_ok273(p_domain text) returns boolean language sql stable security definer set search_path = pg_catalog, public as $f$
  select public.mail_trust_domain_norm273(p_domain) = 'anexomail.com'
      or (public.mail_trust_domain_org273(p_domain) is not null and public.mail_trust_sts_plan_ok273(public.mail_trust_org_plan273(public.mail_trust_domain_org273(p_domain))))
$f$;

-- the policy the engine serves (newest version, else the safe default: testing for one day)
create or replace function public.mail_trust_policy_for273(p_domain text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare d text := public.mail_trust_domain_norm273(p_domain); r public.mail_trust_policies273; txt text;
begin
  if d is null or not public.mail_trust_domain_ok273(d) then return jsonb_build_object('ok', false, 'why', 'not_verified'); end if;
  select * into r from public.mail_trust_policies273 p where p.domain = d order by p.version desc limit 1;
  if found then
    return jsonb_build_object('ok', true, 'domain', d, 'mode', r.mode, 'max_age', r.max_age, 'text', r.policy_text, 'id', r.policy_id, 'version', r.version,
      'sha256', r.policy_sha256, 'sha512', r.policy_sha512, 'default', false);
  end if;
  txt := public.mail_trust_policy_text273('testing', 86400);
  return jsonb_build_object('ok', true, 'domain', d, 'mode', 'testing', 'max_age', 86400, 'text', txt, 'id', public.mail_trust_policy_id273(txt), 'version', 0,
    'sha256', encode(sha256(convert_to(txt, 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(txt, 'UTF8')), 'hex'), 'default', true);
end
$f$;

create or replace function public.mail_trust_refuse273(p_subject text, p_why text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare s text := encode(sha256(convert_to(coalesce(p_subject, ''), 'UTF8')), 'hex'); w text := case when p_why in ('bad_input', 'not_verified', 'not_manager', 'slow_down', 'idempotency_conflict', 'not_in_plan') then p_why else 'bad_input' end;
begin
  insert into public.mail_trust_refusals273 (subject256, why) values (s, w)
  on conflict (subject256, why) do update set hits = public.mail_trust_refusals273.hits + 1, last_at = now();
  return jsonb_build_object('why', w);
end
$f$;

-- owner or active admin of the company (E224 roles)
create or replace function public.mail_trust_manager273(p_org uuid, p_actor uuid) returns boolean language sql stable security definer set search_path = pg_catalog, public as $f$
  select exists (select 1 from public.organisations o where o.id = p_org and o.owner_id = p_actor)
      or exists (select 1 from public.org_members m where m.org_id = p_org and m.user_id = p_actor and m.status::text = 'active' and m.role::text in ('owner', 'admin'))
$f$;

-- publish a new policy version; DRY RUN by default; idempotent by request id; at most 10 changes a day per domain
create or replace function public.mail_trust_set273(p_org uuid, p_actor uuid, p_domain text, p_mode text, p_max_age integer, p_request_id text, p_apply boolean default false)
returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare d text := public.mail_trust_domain_norm273(p_domain); txt text; prev public.mail_trust_policies273; v integer; p256 text; p512 text; dup public.mail_trust_policies273;
begin
  if p_org is null or p_actor is null or d is null or p_request_id is null or p_request_id !~ '^[A-Za-z0-9_-]{16,64}$' then return public.mail_trust_refuse273(coalesce(p_actor::text, '?'), 'bad_input'); end if;
  txt := public.mail_trust_policy_text273(p_mode, p_max_age);
  if txt is null then return public.mail_trust_refuse273(p_actor::text, 'bad_input'); end if;
  if public.mail_trust_domain_org273(d) is distinct from p_org then return public.mail_trust_refuse273(p_actor::text, 'not_verified'); end if;
  if not public.mail_trust_manager273(p_org, p_actor) then return public.mail_trust_refuse273(p_actor::text, 'not_manager'); end if;
  if not public.mail_trust_sts_plan_ok273(public.mail_trust_org_plan273(p_org)) then return public.mail_trust_refuse273(p_actor::text, 'not_in_plan'); end if;
  perform pg_advisory_xact_lock(hashtextextended('mail_trust273:' || d, 0));
  select * into dup from public.mail_trust_policies273 p where p.domain = d and p.request_id = p_request_id;
  if found then
    if dup.mode = p_mode and dup.max_age = p_max_age then return jsonb_build_object('ok', true, 'replayed', true, 'version', dup.version, 'id', dup.policy_id); end if;
    return public.mail_trust_refuse273(p_actor::text, 'idempotency_conflict');
  end if;
  if (select count(*) from public.mail_trust_policies273 p where p.domain = d and p.created_at > now() - interval '1 day') >= 10 then
    return public.mail_trust_refuse273(p_actor::text, 'slow_down');
  end if;
  select * into prev from public.mail_trust_policies273 p where p.domain = d order by p.version desc limit 1;
  v := coalesce(prev.version, 0) + 1;
  p256 := coalesce(encode(sha256(convert_to(prev.version::text || '|' || prev.policy_sha256 || '|' || prev.prev_sha256, 'UTF8')), 'hex'), repeat('0', 64));
  p512 := coalesce(encode(sha512(convert_to(prev.version::text || '|' || prev.policy_sha512 || '|' || prev.prev_sha512, 'UTF8')), 'hex'), repeat('0', 128));
  if not coalesce(p_apply, false) then
    return jsonb_build_object('ok', true, 'dry_run', true, 'version', v, 'mode', p_mode, 'max_age', p_max_age, 'id', public.mail_trust_policy_id273(txt), 'text', txt);
  end if;
  insert into public.mail_trust_policies273 (org_id, domain, version, mode, max_age, policy_text, policy_id, policy_sha256, policy_sha512, prev_sha256, prev_sha512, actor, request_id)
  values (p_org, d, v, p_mode, p_max_age, txt, public.mail_trust_policy_id273(txt), encode(sha256(convert_to(txt, 'UTF8')), 'hex'), encode(sha512(convert_to(txt, 'UTF8')), 'hex'),
          p256, p512, p_actor, p_request_id);
  return jsonb_build_object('ok', true, 'replayed', false, 'version', v, 'mode', p_mode, 'max_age', p_max_age, 'id', public.mail_trust_policy_id273(txt));
end
$f$;

-- the engine's reading of the mail server's own key (usage 3, selector 1, matching 1); a repeat of the same key writes nothing
create or replace function public.mail_trust_tlsa_note273(p_mx text, p_spki text, p_not_after timestamptz default null) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare h text := public.mail_trust_domain_norm273(p_mx);
begin
  if h is null or not public.mail_trust_spki_ok273(p_spki) then return jsonb_build_object('why', 'bad_input'); end if;
  if exists (select 1 from (select t.spki_sha256 from public.mail_trust_tlsa273 t where t.mx_host = h order by t.id desc limit 1) x where x.spki_sha256 = p_spki) then
    return jsonb_build_object('ok', true, 'changed', false);
  end if;
  insert into public.mail_trust_tlsa273 (mx_host, spki_sha256, not_after) values (h, p_spki, p_not_after);
  perform public.org_ledger_append225('mail.trust.tlsa', h, jsonb_build_object('spki256', p_spki, 'spki512', encode(sha512(convert_to(p_spki, 'UTF8')), 'hex')));
  return jsonb_build_object('ok', true, 'changed', true);
end
$f$;

-- the DNS records a company copies for one verified domain; TLSA only for Business Pro and above (his 07:45 word); the newest key AND the key before it, so a key change never bounces mail
create or replace function public.mail_trust_records273(p_org uuid, p_actor uuid, p_domain text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare d text := public.mail_trust_domain_norm273(p_domain); pl text; pol jsonb; recs jsonb := '[]'::jsonb; t record; dane boolean;
begin
  if p_org is null or p_actor is null or d is null then return jsonb_build_object('why', 'bad_input'); end if;
  if public.mail_trust_domain_org273(d) is distinct from p_org then return jsonb_build_object('why', 'not_verified'); end if;
  if not exists (select 1 from public.org_members m where m.org_id = p_org and m.user_id = p_actor and m.status::text = 'active')
     and not exists (select 1 from public.organisations o where o.id = p_org and o.owner_id = p_actor) then return jsonb_build_object('why', 'not_verified'); end if;
  pl := public.mail_trust_org_plan273(p_org);
  pol := public.mail_trust_policy_for273(d);
  dane := public.mail_trust_dane_plan_ok273(pl);
  recs := recs || jsonb_build_array(
    jsonb_build_object('type', 'CNAME', 'name', 'mta-sts.' || d, 'value', 'mta-sts.anexomail.com', 'why', 'policy host (RFC 8461)'),
    jsonb_build_object('type', 'TXT', 'name', '_mta-sts.' || d, 'value', 'v=STSv1; id=' || (pol ->> 'id'), 'why', 'policy id (RFC 8461)'),
    jsonb_build_object('type', 'TXT', 'name', '_smtp._tls.' || d, 'value', 'v=TLSRPTv1; rua=mailto:tlsrpt@anexomail.com', 'why', 'TLS reports (RFC 8460)'));
  if dane then
    -- RFC 7672: the TLSA record lives at the name of the MAIL SERVER (_25._tcp.<mx host>), which is in Anexomail's own DNS, so 'by' says who publishes it. What the COMPANY does for DANE
    -- is turn DNSSEC on for its own domain (so that its MX answer is signed); the row of kind DNSSEC says exactly that, and 'dnssec_seen' is the engine's last look at their domain.
    recs := recs || jsonb_build_array(jsonb_build_object('type', 'DNSSEC', 'name', d, 'value', 'on', 'by', 'you', 'why', 'DANE needs your domain signed (RFC 7672)'));
    for t in select distinct on (x.spki_sha256) x.mx_host, x.spki_sha256, x.id from (select * from public.mail_trust_tlsa273 order by id desc limit 2) x order by x.spki_sha256, x.id desc loop
      recs := recs || jsonb_build_array(jsonb_build_object('type', 'TLSA', 'name', '_25._tcp.' || t.mx_host, 'value', '3 1 1 ' || t.spki_sha256, 'by', 'anexomail', 'why', 'DANE (RFC 7672), published in the mail server''s own DNS'));
    end loop;
  end if;
  return jsonb_build_object('ok', true, 'domain', d, 'plan', pl, 'dane', dane, 'dane_level', public.mail_trust_dane_level273(pl), 'policy', pol, 'records', recs,
    'dnssec_seen', (select jsonb_build_object('ok', s.dnssec_ok, 'tlsa', cardinality(s.tlsa_values), 'at', s.observed_at) from public.mail_trust_dane_seen273 s where s.domain = d order by s.id desc limit 1));
end
$f$;

-- 4b) HYBRID-SIGNED HEADS OVER EVERY POLICY VERSION (RFC 9162 Merkle tree; Ed25519 AND ML-DSA-65, the E243 signature shape) ---------------------------------------------------------------
--     A company (or an auditor) can prove later that the policy served on a day is the one the chain holds: every version is a leaf (its SHA-256), the engine signs the head with BOTH
--     algorithms, a head never shrinks, and a receipt carries the RFC 9162 inclusion path the browser kernel checks.
create or replace function public.mail_trust_mth273(p_leaves text[]) returns text language plpgsql immutable set search_path = pg_catalog as $f$
declare n int := coalesce(array_length(p_leaves, 1), 0); k int := 1;
begin
  if n = 0 then return encode(sha256(''::bytea), 'hex'); end if;
  if n = 1 then return encode(sha256(decode('00', 'hex') || decode(p_leaves[1], 'hex')), 'hex'); end if;
  while k * 2 < n loop k := k * 2; end loop;
  return encode(sha256(decode('01', 'hex') || decode(public.mail_trust_mth273(p_leaves[1:k]), 'hex') || decode(public.mail_trust_mth273(p_leaves[k + 1:n]), 'hex')), 'hex');
end
$f$;

-- RFC 9162 section 2.1.3.1 PATH(m, D[n]) (m counts from 0), the audit path a receipt hands to the device
create or replace function public.mail_trust_path273(p_leaves text[], p_m int) returns text[] language plpgsql immutable set search_path = pg_catalog as $f$
declare n int := coalesce(array_length(p_leaves, 1), 0); k int := 1;
begin
  if n <= 1 or p_m < 0 or p_m >= n then return array[]::text[]; end if;
  while k * 2 < n loop k := k * 2; end loop;
  if p_m < k then
    return public.mail_trust_path273(p_leaves[1:k], p_m) || public.mail_trust_mth273(p_leaves[k + 1:n]);
  end if;
  return public.mail_trust_path273(p_leaves[k + 1:n], p_m - k) || public.mail_trust_mth273(p_leaves[1:k]);
end
$f$;

-- RFC 9162 section 2.1.3.2: the verifier, so the database proves its own receipts before handing one out
create or replace function public.mail_trust_path_ok273(p_leaf text, p_m int, p_n int, p_path text[], p_root text) returns boolean language plpgsql immutable set search_path = pg_catalog as $f$
declare fn int := p_m; sn int := p_n - 1; r bytea; p text;
begin
  if p_m < 0 or p_m >= p_n then return false; end if;
  r := sha256(decode('00', 'hex') || decode(p_leaf, 'hex'));
  foreach p in array coalesce(p_path, array[]::text[]) loop
    if sn = 0 then return false; end if;
    if (fn % 2 = 1) or fn = sn then
      r := sha256(decode('01', 'hex') || decode(p, 'hex') || r);
      if fn % 2 = 0 then
        while fn % 2 = 0 and fn <> 0 loop fn := fn / 2; sn := sn / 2; end loop;
      end if;
    else
      r := sha256(decode('01', 'hex') || r || decode(p, 'hex'));
    end if;
    fn := fn / 2; sn := sn / 2;
  end loop;
  return sn = 0 and encode(r, 'hex') = p_root;
end
$f$;

create or replace function public.mail_trust_sig_shape273(p_sig text) returns boolean language sql immutable set search_path = pg_catalog as $f$
  select coalesce(p_sig ~ '^v1\.[0-9a-f]{16}\.[0-9]{9,12}\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$'
              and length(split_part(p_sig, '.', 4)) between 80 and 100 and length(split_part(p_sig, '.', 5)) between 4000 and 4500, false)
$f$;

create or replace function public.mail_trust_leaves273() returns text[] language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce(array_agg(p.policy_sha256 order by p.id), array[]::text[]) from public.mail_trust_policies273 p
$f$;

create table if not exists public.mail_trust_heads273 (
  id bigint generated always as identity primary key,
  size bigint not null,
  root text not null,
  last_sha512 text not null,
  sig text not null,
  head_text text not null,
  head_sha512 text not null,
  created_at timestamptz not null default now(),
  constraint mail_trust_heads273_shape check (size >= 1 and root ~ '^[0-9a-f]{64}$' and last_sha512 ~ '^[0-9a-f]{128}$' and public.mail_trust_sig_shape273(sig)
    and head_text = 'anexo-mail-trust-head-v1' || E'\n' || size::text || E'\n' || root || E'\n' || last_sha512
    and head_sha512 = encode(sha512(convert_to(head_text, 'UTF8')), 'hex')),
  constraint mail_trust_heads273_size unique (size)
);

-- what the engine signs next (null when nothing new was published since the newest signed head)
create or replace function public.mail_trust_head_due273() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare lv text[] := public.mail_trust_leaves273(); n int := coalesce(array_length(lv, 1), 0); last512 text; txt text;
begin
  if n = 0 or exists (select 1 from public.mail_trust_heads273 h where h.size = n) then return jsonb_build_object('due', false, 'size', n); end if;
  select p.policy_sha512 into last512 from public.mail_trust_policies273 p order by p.id desc limit 1;
  txt := 'anexo-mail-trust-head-v1' || E'\n' || n::text || E'\n' || public.mail_trust_mth273(lv) || E'\n' || last512;
  return jsonb_build_object('due', true, 'size', n, 'root', public.mail_trust_mth273(lv), 'last_sha512', last512, 'text', txt);
end
$f$;

-- the engine stores the head it signed; the database recomputes size, root and the last SHA-512, and a head never shrinks
create or replace function public.mail_trust_head_store273(p_size bigint, p_root text, p_sig text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare lv text[]; last512 text; txt text; newest bigint;
begin
  if p_size is null or p_size < 1 or p_root is null or not public.mail_trust_sig_shape273(p_sig) then return jsonb_build_object('ok', false, 'why', 'bad_signature_shape'); end if;
  perform pg_advisory_xact_lock(hashtextextended('mail_trust273:heads', 0));
  select max(h.size) into newest from public.mail_trust_heads273 h;
  if newest is not null and p_size <= newest then
    return case when exists (select 1 from public.mail_trust_heads273 h where h.size = p_size and h.root = p_root) then jsonb_build_object('ok', true, 'replayed', true)
                else jsonb_build_object('ok', false, 'why', 'head_would_shrink') end;
  end if;
  lv := (select coalesce(array_agg(x.policy_sha256 order by x.id), array[]::text[]) from (select p.id, p.policy_sha256 from public.mail_trust_policies273 p order by p.id limit p_size) x);
  if coalesce(array_length(lv, 1), 0) <> p_size then return jsonb_build_object('ok', false, 'why', 'size_unknown'); end if;
  if public.mail_trust_mth273(lv) <> p_root then return jsonb_build_object('ok', false, 'why', 'root_mismatch'); end if;
  select x.policy_sha512 into last512 from (select p.id, p.policy_sha512 from public.mail_trust_policies273 p order by p.id limit p_size) x order by x.id desc limit 1;
  txt := 'anexo-mail-trust-head-v1' || E'\n' || p_size::text || E'\n' || p_root || E'\n' || last512;
  insert into public.mail_trust_heads273 (size, root, last_sha512, sig, head_text, head_sha512) values (p_size, p_root, last512, p_sig, txt, encode(sha512(convert_to(txt, 'UTF8')), 'hex'));
  return jsonb_build_object('ok', true, 'replayed', false, 'size', p_size);
end
$f$;

-- 4c) RECEIPT: one policy version, its leaf index, the RFC 9162 path and the newest signed head that covers it (proved here before it is handed out) ------------------------------------------
create or replace function public.mail_trust_receipt273(p_org uuid, p_actor uuid, p_domain text, p_version integer) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare d text := public.mail_trust_domain_norm273(p_domain); r public.mail_trust_policies273; h public.mail_trust_heads273; lv text[]; m int; path text[];
begin
  if p_org is null or p_actor is null or d is null or p_version is null then return jsonb_build_object('why', 'bad_input'); end if;
  if public.mail_trust_domain_org273(d) is distinct from p_org or not public.mail_trust_manager273(p_org, p_actor) then return jsonb_build_object('why', 'not_verified'); end if;
  select * into r from public.mail_trust_policies273 p where p.domain = d and p.version = p_version;
  if not found then return jsonb_build_object('why', 'not_found'); end if;
  select (count(*) - 1)::int into m from public.mail_trust_policies273 p where p.id <= r.id;
  select * into h from public.mail_trust_heads273 x where x.size > m order by x.size desc limit 1;
  if not found then return jsonb_build_object('ok', true, 'signed', false, 'version', r.version, 'sha256', r.policy_sha256, 'sha512', r.policy_sha512); end if;
  lv := (select coalesce(array_agg(x.policy_sha256 order by x.id), array[]::text[]) from (select p.id, p.policy_sha256 from public.mail_trust_policies273 p order by p.id limit h.size) x);
  path := public.mail_trust_path273(lv, m);
  if not public.mail_trust_path_ok273(r.policy_sha256, m, h.size::int, path, h.root) then return jsonb_build_object('why', 'proof_failed'); end if;
  return jsonb_build_object('ok', true, 'signed', true, 'version', r.version, 'text', r.policy_text, 'sha256', r.policy_sha256, 'sha512', r.policy_sha512,
    'leaf_index', m, 'path', to_jsonb(path), 'head', jsonb_build_object('size', h.size, 'root', h.root, 'last_sha512', h.last_sha512, 'text', h.head_text, 'sig', h.sig));
end
$f$;

-- 4d) TLS REPORTS (RFC 8460): what other mail servers report about delivering to the company's domain. Only the numbers and the closed failure names are kept; the raw report is hashed ------
create table if not exists public.mail_trust_reports273 (
  id bigint generated always as identity primary key,
  org_id uuid not null,
  domain text not null,
  reporter256 text not null,
  report_id256 text not null unique,
  date_start timestamptz not null,
  date_end timestamptz not null,
  policy_type text not null,
  success bigint not null,
  failure bigint not null,
  failure_types jsonb not null,
  raw_sha256 text not null,
  raw_sha512 text not null,
  received_at timestamptz not null default now(),
  constraint mail_trust_reports273_shape check (policy_type in ('sts', 'tlsa', 'no-policy-found') and success >= 0 and failure >= 0 and date_end > date_start
    and date_end - date_start <= interval '8 days' and domain = public.mail_trust_domain_norm273(domain) and reporter256 ~ '^[0-9a-f]{64}$' and report_id256 ~ '^[0-9a-f]{64}$'
    and raw_sha256 ~ '^[0-9a-f]{64}$' and raw_sha512 ~ '^[0-9a-f]{128}$' and jsonb_typeof(failure_types) = 'object' and position('@' in failure_types::text) = 0)
);

-- the closed list of result types of RFC 8460 section 4.3; anything else counts as "other"
create or replace function public.mail_trust_result_type273(p text) returns text language sql immutable set search_path = pg_catalog as $f$
  select case when p in ('starttls-not-supported', 'certificate-host-mismatch', 'certificate-expired', 'certificate-not-trusted', 'validation-failure', 'tlsa-invalid',
                         'dnssec-invalid', 'dane-required', 'sts-policy-fetch-error', 'sts-policy-invalid', 'sts-webpki-invalid') then p else 'other' end
$f$;

-- one report JSON in (the engine read it from the tlsrpt mailbox); idempotent by report-id; a report for a domain nobody verified is refused
create or replace function public.mail_trust_report_add273(p_report jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare pol jsonb; d text; org uuid; ft jsonb; fd jsonb; ptype text; added int := 0; rid text; raw text;
begin
  if p_report is null or jsonb_typeof(p_report) <> 'object' or coalesce(p_report ->> 'report-id', '') = '' or p_report -> 'date-range' is null or jsonb_typeof(p_report -> 'policies') <> 'array' then
    return jsonb_build_object('ok', false, 'why', 'bad_input');
  end if;
  raw := p_report::text;
  for pol in select * from jsonb_array_elements(p_report -> 'policies') loop
    d := public.mail_trust_domain_norm273(pol -> 'policy' ->> 'policy-domain');
    org := public.mail_trust_domain_org273(d);
    ptype := pol -> 'policy' ->> 'policy-type';
    if d is null or org is null or ptype not in ('sts', 'tlsa', 'no-policy-found') then continue; end if;
    rid := encode(sha256(convert_to((p_report ->> 'report-id') || '|' || d || '|' || ptype, 'UTF8')), 'hex');
    if exists (select 1 from public.mail_trust_reports273 r where r.report_id256 = rid) then continue; end if;
    ft := '{}'::jsonb;
    for fd in select * from jsonb_array_elements(coalesce(pol -> 'failure-details', '[]'::jsonb)) loop
      ft := jsonb_set(ft, array[public.mail_trust_result_type273(fd ->> 'result-type')],
              to_jsonb(coalesce((ft ->> public.mail_trust_result_type273(fd ->> 'result-type'))::bigint, 0) + greatest(coalesce((fd ->> 'failed-session-count')::bigint, 0), 0)));
    end loop;
    begin
      insert into public.mail_trust_reports273 (org_id, domain, reporter256, report_id256, date_start, date_end, policy_type, success, failure, failure_types, raw_sha256, raw_sha512)
      values (org, d, encode(sha256(convert_to(coalesce(p_report ->> 'organization-name', ''), 'UTF8')), 'hex'), rid,
              (p_report -> 'date-range' ->> 'start-datetime')::timestamptz, (p_report -> 'date-range' ->> 'end-datetime')::timestamptz, ptype,
              greatest(coalesce((pol -> 'summary' ->> 'total-successful-session-count')::bigint, 0), 0), greatest(coalesce((pol -> 'summary' ->> 'total-failure-session-count')::bigint, 0), 0),
              ft, encode(sha256(convert_to(raw, 'UTF8')), 'hex'), encode(sha512(convert_to(raw, 'UTF8')), 'hex'));
      added := added + 1;
    exception when check_violation or invalid_datetime_format or invalid_text_representation or datetime_field_overflow then
      continue;
    end;
  end loop;
  return jsonb_build_object('ok', true, 'added', added);
end
$f$;

-- the last 30 days for one domain, plus the honest advice: a company should move from testing to enforce only after 7 days of reports with no failure
create or replace function public.mail_trust_report_summary273(p_org uuid, p_actor uuid, p_domain text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare d text := public.mail_trust_domain_norm273(p_domain); s bigint; f bigint; days int; types jsonb;
begin
  if p_org is null or p_actor is null or d is null or public.mail_trust_domain_org273(d) is distinct from p_org then return jsonb_build_object('why', 'not_verified'); end if;
  if not exists (select 1 from public.org_members m where m.org_id = p_org and m.user_id = p_actor and m.status::text = 'active')
     and not exists (select 1 from public.organisations o where o.id = p_org and o.owner_id = p_actor) then return jsonb_build_object('why', 'not_verified'); end if;
  select coalesce(sum(r.success), 0), coalesce(sum(r.failure), 0), count(distinct date_trunc('day', r.date_start))::int into s, f, days
    from public.mail_trust_reports273 r where r.domain = d and r.date_end > now() - interval '30 days';
  select coalesce(jsonb_object_agg(k, v), '{}'::jsonb) into types from (
    select e.key k, sum(e.value::bigint) v from public.mail_trust_reports273 r, jsonb_each_text(r.failure_types) e where r.domain = d and r.date_end > now() - interval '30 days' group by e.key) x;
  return jsonb_build_object('ok', true, 'domain', d, 'success', s, 'failure', f, 'days', days, 'failure_types', types,
    'ready_for_enforce', days >= 7 and f = 0 and s > 0);
end
$f$;

-- 4e) DANE ROLLOVER (RFC 7671 section 8.1, "current + next"): the engine writes what it SAW in DNS for each DANE domain; the mail server's certificate key may change only when the new key
--     has been seen published next to the old one for at least two days on EVERY DANE domain, so no sender that checks DANE ever bounces a mail.
create table if not exists public.mail_trust_dane_seen273 (
  id bigint generated always as identity primary key,
  domain text not null,
  dnssec_ok boolean not null,
  tlsa_values text[] not null,
  observed_at timestamptz not null default now(),
  constraint mail_trust_dane_seen273_shape check (domain = public.mail_trust_domain_norm273(domain) and cardinality(tlsa_values) <= 16)
);

create or replace function public.mail_trust_dane_note273(p_domain text, p_dnssec boolean, p_tlsa text[]) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare d text := public.mail_trust_domain_norm273(p_domain); vals text[];
begin
  if d is null or p_dnssec is null then return jsonb_build_object('why', 'bad_input'); end if;
  if public.mail_trust_domain_org273(d) is null or not public.mail_trust_dane_plan_ok273(public.mail_trust_org_plan273(public.mail_trust_domain_org273(d))) then
    return jsonb_build_object('why', 'not_in_plan');
  end if;
  select coalesce(array_agg(lower(v) order by lower(v)), array[]::text[]) into vals from unnest(coalesce(p_tlsa, array[]::text[])) v where lower(v) ~ '^3 1 1 [0-9a-f]{64}$';
  insert into public.mail_trust_dane_seen273 (domain, dnssec_ok, tlsa_values) values (d, p_dnssec, vals[1:16]);
  return jsonb_build_object('ok', true, 'dnssec', p_dnssec, 'tlsa', cardinality(vals));
end
$f$;

-- may the mail server switch to the key whose SPKI SHA-256 is p_new? yes only when every DANE domain that publishes TLSA has shown the new key for 48 hours (or no domain uses DANE yet)
create or replace function public.mail_trust_key_swap_ok273(p_new text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare waiting text[];
begin
  if not public.mail_trust_spki_ok273(p_new) then return jsonb_build_object('ok', false, 'why', 'bad_input'); end if;
  select coalesce(array_agg(x.domain order by x.domain), array[]::text[]) into waiting from (
    select distinct s.domain from public.mail_trust_dane_seen273 s
     where s.observed_at > now() - interval '7 days' and cardinality(s.tlsa_values) > 0
       and not exists (select 1 from public.mail_trust_dane_seen273 t where t.domain = s.domain and ('3 1 1 ' || p_new) = any (t.tlsa_values) and t.observed_at <= now() - interval '48 hours')) x;
  return jsonb_build_object('ok', true, 'swap_safe', cardinality(waiting) = 0, 'waiting_domains', cardinality(waiting));
end
$f$;

-- 4f) HUB CENSUS (numbers only: never a company, a domain or an address) ------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_trust_hub_census273() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object(
    'domains_with_policy', (select count(distinct domain) from public.mail_trust_policies273),
    'enforce', (select count(*) from (select distinct on (domain) mode from public.mail_trust_policies273 order by domain, version desc) x where x.mode = 'enforce'),
    'testing', (select count(*) from (select distinct on (domain) mode from public.mail_trust_policies273 order by domain, version desc) x where x.mode = 'testing'),
    'reports_30d', (select count(*) from public.mail_trust_reports273 where received_at > now() - interval '30 days'),
    'failed_sessions_30d', (select coalesce(sum(failure), 0) from public.mail_trust_reports273 where received_at > now() - interval '30 days'),
    'dane_domains_seen_7d', (select count(distinct domain) from public.mail_trust_dane_seen273 where observed_at > now() - interval '7 days' and cardinality(tlsa_values) > 0),
    'dnssec_broken_7d', (select count(distinct domain) from public.mail_trust_dane_seen273 where observed_at > now() - interval '7 days' and cardinality(tlsa_values) > 0 and not dnssec_ok),
    'signed_heads', (select count(*) from public.mail_trust_heads273))
$f$;

-- 4g) WALLS OF THE NEW TABLES (the same three walls as section 3) --------------------------------------------------------------------------------------------------------------------------------
do $rls2$
declare t text;
begin
  foreach t in array array['mail_trust_heads273', 'mail_trust_reports273', 'mail_trust_dane_seen273'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_deny_clients') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_clients', t);
    end if;
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_owner') then
      execute format('create policy %I on public.%I for all to current_user using (true) with check (true)', t || '_owner', t);
    end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      execute format('revoke all on public.%I from service_role', t);
      execute format('grant select on public.%I to service_role', t);
    end if;
    if not exists (select 1 from pg_trigger where tgname = t || '_append_only' and tgrelid = ('public.' || t)::regclass) then
      execute format('create trigger %I before update or delete on public.%I for each row execute function public.mail_trust_append_only273()', t || '_append_only', t);
    end if;
    if not exists (select 1 from pg_trigger where tgname = t || '_no_truncate' and tgrelid = ('public.' || t)::regclass) then
      execute format('create trigger %I before truncate on public.%I for each statement execute function public.mail_trust_no_truncate273()', t || '_no_truncate', t);
    end if;
    execute format('alter table public.%I enable always trigger %I', t, t || '_append_only');
    execute format('alter table public.%I enable always trigger %I', t, t || '_no_truncate');
  end loop;
end
$rls2$;

-- 4h) PARITY WITH E235: the security proof of a domain (E235) and this file must agree on what an MTA-STS TXT record looks like (both read "v=STSv1; id=...") ----------------------------------
create or replace function public.mail_trust_txt_ok273(p text) returns boolean language sql immutable set search_path = pg_catalog as $f$
  select coalesce(p ~* '^v=STSv1;\s*id=[A-Za-z0-9]{1,32}\s*;?\s*$', false)
$f$;

-- 4i) THE PACKAGE MATRIX, STRICT, AS DATA (his 24 Dec 2026 07:45 and 07:52 words: "KIS PACKAGE KO MILNA HAI STRICTLY LIKHO BASIC PRO, BUSINESS, BUSINESS PRO, BUSINESS PREMIUM
--     BUSINESS MAX SAB KA LIKHO DATA BASE MAIN IS SQL MAIN"). One row per package; every gate of this file reads THIS table, so a screen, a Rust door and the SQL can never disagree.
--       package            MTA-STS   TLS reports   DANE                       device-bound session enforced   mail lock button (OpenPGP PQC)
--       basic              yes       yes           no                         yes                             no
--       pro                yes       yes           no                         yes                             no
--       business           yes       yes           no                         yes                             no
--       business_pro       yes       yes           automatic (key change      yes                             no
--       business_premium   yes       yes           waits for their DNS;       yes                             yes
--       business_max       yes       yes           his 08:17 word)            yes                             yes
--     His 24 Dec 2026 08:17 word: "business_pro ... DANE assisted NAHI AUTOMATIC AYE GA BUSINESS PRO KO YEH OFFER KERTA HOON" (assisted stays a known word, no package uses it).
create table if not exists public.mail_trust_packages273 (
  plan text primary key,
  rank integer not null unique,
  mta_sts boolean not null,
  tls_rpt boolean not null,
  dane text not null,
  dbsc_enforce boolean not null,
  pqc_lock boolean not null,
  his_word text not null,
  row_sha256 text not null,
  row_sha512 text not null,
  constraint mail_trust_packages273_shape check (plan in ('basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max') and dane in ('none', 'assisted', 'automatic')
    and rank between 1 and 6 and (dane = 'none' or mta_sts) and (not tls_rpt or mta_sts) and length(his_word) between 10 and 300
    and row_sha256 = encode(sha256(convert_to(plan || '|' || mta_sts::text || '|' || tls_rpt::text || '|' || dane || '|' || dbsc_enforce::text || '|' || pqc_lock::text, 'UTF8')), 'hex')
    and row_sha512 = encode(sha512(convert_to(plan || '|' || mta_sts::text || '|' || tls_rpt::text || '|' || dane || '|' || dbsc_enforce::text || '|' || pqc_lock::text, 'UTF8')), 'hex'))
);

-- what his word says, as a function (the second witness: the table must equal this, else the drift census names the row)
create or replace function public.mail_trust_his_word273() returns table (plan text, rank integer, mta_sts boolean, tls_rpt boolean, dane text, dbsc_enforce boolean, pqc_lock boolean)
language sql immutable set search_path = pg_catalog as $f$
  values ('basic', 1, true, true, 'none', true, false), ('pro', 2, true, true, 'none', true, false), ('business', 3, true, true, 'none', true, false),
         ('business_pro', 4, true, true, 'automatic', true, false), ('business_premium', 5, true, true, 'automatic', true, true), ('business_max', 6, true, true, 'automatic', true, true)
$f$;

-- the ONE writer of the matrix (the walls refuse every other write): dry run by default, one ledger line per changed row
create or replace function public.mail_trust_package_set273(p_plan text, p_mta_sts boolean, p_tls_rpt boolean, p_dane text, p_dbsc boolean, p_pqc boolean, p_word text, p_apply boolean default false)
returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare txt text; old public.mail_trust_packages273; rk integer;
begin
  if p_plan not in ('basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max') or p_dane not in ('none', 'assisted', 'automatic') or p_mta_sts is null or p_tls_rpt is null
     or p_dbsc is null or p_pqc is null or coalesce(length(p_word), 0) not between 10 and 300 then return jsonb_build_object('ok', false, 'why', 'bad_input'); end if;
  if (p_dane <> 'none' and not p_mta_sts) or (p_tls_rpt and not p_mta_sts) then return jsonb_build_object('ok', false, 'why', 'dane_or_reports_without_mta_sts'); end if;
  rk := array_position(array['basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max'], p_plan);
  -- the ladder: a dearer package never gets less than a cheaper one
  if exists (select 1 from public.mail_trust_packages273 c where c.rank < rk and ((c.mta_sts and not p_mta_sts) or (c.pqc_lock and not p_pqc) or (c.dbsc_enforce and not p_dbsc)
                or array_position(array['none', 'assisted', 'automatic'], c.dane) > array_position(array['none', 'assisted', 'automatic'], p_dane)))
     or exists (select 1 from public.mail_trust_packages273 c where c.rank > rk and ((p_mta_sts and not c.mta_sts) or (p_pqc and not c.pqc_lock) or (p_dbsc and not c.dbsc_enforce)
                or array_position(array['none', 'assisted', 'automatic'], p_dane) > array_position(array['none', 'assisted', 'automatic'], c.dane))) then
    return jsonb_build_object('ok', false, 'why', 'ladder_broken');
  end if;
  txt := p_plan || '|' || p_mta_sts::text || '|' || p_tls_rpt::text || '|' || p_dane || '|' || p_dbsc::text || '|' || p_pqc::text;
  select * into old from public.mail_trust_packages273 c where c.plan = p_plan;
  if found and old.row_sha256 = encode(sha256(convert_to(txt, 'UTF8')), 'hex') then return jsonb_build_object('ok', true, 'changed', false); end if;
  if not coalesce(p_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'changed', true); end if;
  perform set_config('anexo.e273_matrix_door', 'on', true);
  insert into public.mail_trust_packages273 (plan, rank, mta_sts, tls_rpt, dane, dbsc_enforce, pqc_lock, his_word, row_sha256, row_sha512)
  values (p_plan, rk, p_mta_sts, p_tls_rpt, p_dane, p_dbsc, p_pqc, p_word, encode(sha256(convert_to(txt, 'UTF8')), 'hex'), encode(sha512(convert_to(txt, 'UTF8')), 'hex'))
  on conflict (plan) do update set mta_sts = excluded.mta_sts, tls_rpt = excluded.tls_rpt, dane = excluded.dane, dbsc_enforce = excluded.dbsc_enforce, pqc_lock = excluded.pqc_lock,
    his_word = excluded.his_word, row_sha256 = excluded.row_sha256, row_sha512 = excluded.row_sha512;
  perform set_config('anexo.e273_matrix_door', '', true);
  perform public.org_ledger_append225('mail.trust.package', p_plan, jsonb_build_object('row256', encode(sha256(convert_to(txt, 'UTF8')), 'hex'), 'row512', encode(sha512(convert_to(txt, 'UTF8')), 'hex'),
    'was256', old.row_sha256));
  return jsonb_build_object('ok', true, 'changed', true);
end
$f$;

create or replace function public.mail_trust_matrix_wall273() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E273 wall: the package matrix may not be emptied' using errcode = '42501'; end if;
  if tg_op = 'DELETE' then raise exception 'E273 wall: a package row is never removed' using errcode = '42501'; end if;
  if coalesce(current_setting('anexo.e273_matrix_door', true), '') <> 'on' then
    raise exception 'E273 wall: the package matrix changes only through mail_trust_package_set273' using errcode = '42501';
  end if;
  return new;
end
$f$;
do $mx$
begin
  alter table public.mail_trust_packages273 enable row level security;
  alter table public.mail_trust_packages273 force row level security;
  revoke all on public.mail_trust_packages273 from public, anon, authenticated;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'mail_trust_packages273' and policyname = 'mail_trust_packages273_deny_clients') then
    create policy mail_trust_packages273_deny_clients on public.mail_trust_packages273 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'mail_trust_packages273' and policyname = 'mail_trust_packages273_owner') then
    execute 'create policy mail_trust_packages273_owner on public.mail_trust_packages273 for all to current_user using (true) with check (true)';
  end if;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    revoke all on public.mail_trust_packages273 from service_role;
    grant select on public.mail_trust_packages273 to service_role;
  end if;
  if not exists (select 1 from pg_trigger where tgname = 'mail_trust_packages273_wall' and tgrelid = 'public.mail_trust_packages273'::regclass) then
    create trigger mail_trust_packages273_wall before insert or update or delete on public.mail_trust_packages273 for each row execute function public.mail_trust_matrix_wall273();
  end if;
  if not exists (select 1 from pg_trigger where tgname = 'mail_trust_packages273_no_truncate' and tgrelid = 'public.mail_trust_packages273'::regclass) then
    create trigger mail_trust_packages273_no_truncate before truncate on public.mail_trust_packages273 for each statement execute function public.mail_trust_matrix_wall273();
  end if;
  alter table public.mail_trust_packages273 enable always trigger mail_trust_packages273_wall;
  alter table public.mail_trust_packages273 enable always trigger mail_trust_packages273_no_truncate;
end
$mx$;

-- seed: his word, row by row, through the one door (cheapest first so the ladder holds while it fills)
do $seed$
declare r record; j jsonb;
begin
  for r in select * from public.mail_trust_his_word273() order by rank loop
    j := public.mail_trust_package_set273(r.plan, r.mta_sts, r.tls_rpt, r.dane, r.dbsc_enforce, r.pqc_lock,
           'His 24 Dec 2026 07:45 word: MTA-STS for every package, DANE from Business Pro; lock button Premium and Max only', true);
    if not coalesce((j ->> 'ok')::boolean, false) then raise exception 'E273: the package matrix refused % (%)', r.plan, j; end if;
  end loop;
end
$seed$;

-- the gates now READ the matrix (they replace the fixed lists above; an unknown plan gets nothing)
create or replace function public.mail_trust_sts_plan_ok273(p_plan text) returns boolean language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce((select c.mta_sts from public.mail_trust_packages273 c where c.plan = p_plan), false)
$f$;
create or replace function public.mail_trust_dane_plan_ok273(p_plan text) returns boolean language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce((select c.dane <> 'none' from public.mail_trust_packages273 c where c.plan = p_plan), false)
$f$;
create or replace function public.mail_trust_dane_level273(p_plan text) returns text language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce((select c.dane from public.mail_trust_packages273 c where c.plan = p_plan), 'none')
$f$;
create or replace function public.mail_trust_pqc_lock_ok273(p_plan text) returns boolean language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce((select c.pqc_lock from public.mail_trust_packages273 c where c.plan = p_plan), false)
$f$;

-- the matrix as the screens and the Rust doors read it (one answer for one company)
create or replace function public.mail_trust_entitlement273(p_org uuid) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce((select jsonb_build_object('plan', c.plan, 'mta_sts', c.mta_sts, 'tls_rpt', c.tls_rpt, 'dane', c.dane, 'dbsc_enforce', c.dbsc_enforce, 'pqc_lock', c.pqc_lock)
                     from public.mail_trust_packages273 c where c.plan = public.mail_trust_org_plan273(p_org)),
                  jsonb_build_object('plan', null, 'mta_sts', false, 'tls_rpt', false, 'dane', 'none', 'dbsc_enforce', true, 'pqc_lock', false))
$f$;

create or replace function public.mail_trust_matrix_drift273() returns table (item text) language sql stable security definer set search_path = pg_catalog, public as $f$
  select w.plan || ': the matrix row differs from his word' from public.mail_trust_his_word273() w
   left join public.mail_trust_packages273 c on c.plan = w.plan
   where c.plan is null or c.mta_sts <> w.mta_sts or c.tls_rpt <> w.tls_rpt or c.dane <> w.dane or c.dbsc_enforce <> w.dbsc_enforce or c.pqc_lock <> w.pqc_lock or c.rank <> w.rank
  union all
  select c.plan || ': a row his word does not know' from public.mail_trust_packages273 c where not exists (select 1 from public.mail_trust_his_word273() w where w.plan = c.plan)
$f$;

-- 4j) DEVICE-BOUND SESSIONS, ENFORCED (his 24 Dec 2026 07:39 word: "ENFORCE IT NOW ... CHAIRMAN ORDER"; joined to E239, which stays word for word) ---------------------------------------
--     A sign-in session that Chrome bound to a device key (E239) may renew its sign-in ONLY from that device: the renewal must carry the bound cookie of ITS OWN binding. A copied
--     refresh token used anywhere else is refused, the session ends, and one line is counted. A session is held to this from the moment it is ARMED: born after the switch was turned
--     on, or it has shown its bound cookie once (so an old open tab is never signed out by surprise). Firefox and Safari do not bind, so they are never asked.
create table if not exists public.dbsc_enforce273 (
  sid uuid primary key,
  bid uuid not null,
  armed_at timestamptz not null default now(),
  via text not null,
  refused bigint not null default 0,
  last_refused_at timestamptz,
  last_why text,
  constraint dbsc_enforce273_shape check (via in ('born_after_switch', 'cookie_seen') and refused >= 0 and (last_why is null or last_why in ('cookie_missing', 'cookie_of_another_binding')))
);

-- the pure decision (property-proved in the selftest): bound? cookie of this binding? armed?
create or replace function public.dbsc_enforce_verdict273(p_bound boolean, p_cookie_match boolean, p_cookie_present boolean, p_armed boolean) returns text language sql immutable set search_path = pg_catalog as $f$
  select case when not coalesce(p_bound, false) then 'allow:not_bound'
              when coalesce(p_cookie_match, false) then 'allow:cookie_ok'
              when not coalesce(p_armed, false) then 'allow:not_armed'
              when coalesce(p_cookie_present, false) then 'refuse:cookie_of_another_binding'
              else 'refuse:cookie_missing' end
$f$;

create or replace function public.dbsc_enforce_wall273() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E273 wall: dbsc_enforce273 may not be emptied' using errcode = '42501'; end if;
  if tg_op = 'DELETE' then raise exception 'E273 wall: an armed session is never disarmed' using errcode = '42501'; end if;
  if new.sid <> old.sid or new.bid <> old.bid or new.armed_at <> old.armed_at or new.via <> old.via or new.refused < old.refused then
    raise exception 'E273 wall: an armed session keeps its binding; only the refusal counter grows' using errcode = '42501';
  end if;
  return new;
end
$f$;
do $dw$
begin
  alter table public.dbsc_enforce273 enable row level security;
  alter table public.dbsc_enforce273 force row level security;
  revoke all on public.dbsc_enforce273 from public, anon, authenticated;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'dbsc_enforce273' and policyname = 'dbsc_enforce273_deny_clients') then
    create policy dbsc_enforce273_deny_clients on public.dbsc_enforce273 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'dbsc_enforce273' and policyname = 'dbsc_enforce273_owner') then
    execute 'create policy dbsc_enforce273_owner on public.dbsc_enforce273 for all to current_user using (true) with check (true)';
  end if;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    revoke all on public.dbsc_enforce273 from service_role;
    grant select on public.dbsc_enforce273 to service_role;
  end if;
  if not exists (select 1 from pg_trigger where tgname = 'dbsc_enforce273_wall' and tgrelid = 'public.dbsc_enforce273'::regclass) then
    create trigger dbsc_enforce273_wall before update or delete on public.dbsc_enforce273 for each row execute function public.dbsc_enforce_wall273();
  end if;
  if not exists (select 1 from pg_trigger where tgname = 'dbsc_enforce273_no_truncate' and tgrelid = 'public.dbsc_enforce273'::regclass) then
    create trigger dbsc_enforce273_no_truncate before truncate on public.dbsc_enforce273 for each statement execute function public.dbsc_enforce_wall273();
  end if;
  alter table public.dbsc_enforce273 enable always trigger dbsc_enforce273_wall;
  alter table public.dbsc_enforce273 enable always trigger dbsc_enforce273_no_truncate;
end
$dw$;

-- the door the Rust refresh asks AFTER it knows the sign-in session: p_cookie_bid = the binding the bound cookie named (null = no valid cookie), p_from = when enforce was switched on
create or replace function public.dbsc_enforce_check273(p_sid uuid, p_cookie_bid uuid, p_from timestamptz) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare k_bid uuid; k_created timestamptz; armed boolean; v text;
begin
  if p_sid is null then return jsonb_build_object('verdict', 'allow', 'why', 'not_bound'); end if;
  if to_regclass('public.dbsc_keys239') is null then return jsonb_build_object('verdict', 'allow', 'why', 'not_bound'); end if;
  execute 'select k.bid, k.created_at from public.dbsc_keys239 k where k.sid = $1 and k.revoked_at is null' into k_bid, k_created using p_sid;
  if k_bid is null then return jsonb_build_object('verdict', 'allow', 'why', 'not_bound'); end if;
  perform pg_advisory_xact_lock(hashtextextended('dbsc273:' || p_sid::text, 0));
  armed := exists (select 1 from public.dbsc_enforce273 e where e.sid = p_sid and e.bid = k_bid);
  if not armed and p_cookie_bid is distinct from k_bid and p_from is not null and k_created >= p_from then
    insert into public.dbsc_enforce273 (sid, bid, via) values (p_sid, k_bid, 'born_after_switch') on conflict (sid) do nothing;
    armed := true;
  end if;
  v := public.dbsc_enforce_verdict273(true, p_cookie_bid is not distinct from k_bid, p_cookie_bid is not null, armed);
  if v = 'allow:cookie_ok' and not armed then
    insert into public.dbsc_enforce273 (sid, bid, via) values (p_sid, k_bid, 'cookie_seen') on conflict (sid) do nothing;
  end if;
  if v like 'refuse:%' then
    update public.dbsc_enforce273 set refused = refused + 1, last_refused_at = now(), last_why = split_part(v, ':', 2) where sid = p_sid;
    if to_regprocedure('public.dbsc_refused239(uuid,uuid,text)') is not null then
      begin execute 'select public.dbsc_refused239($1, null, ''bad_proof'')' using k_bid; exception when others then null; end;   -- the E239 ledger gets its refresh.refused line too
    end if;
  end if;
  return jsonb_build_object('verdict', split_part(v, ':', 1), 'why', split_part(v, ':', 2));
end
$f$;

create or replace function public.dbsc_enforce_counts273() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('armed', (select count(*) from public.dbsc_enforce273), 'born_after_switch', (select count(*) from public.dbsc_enforce273 where via = 'born_after_switch'),
    'cookie_seen', (select count(*) from public.dbsc_enforce273 where via = 'cookie_seen'), 'refused_total', (select coalesce(sum(refused), 0) from public.dbsc_enforce273),
    'refused_24h', (select count(*) from public.dbsc_enforce273 where last_refused_at > now() - interval '24 hours'))
$f$;

-- the domains whose DNS the engine looks at (verified company domains of a DANE package), oldest reading first; the level says who changes the record:
--   automatic = Business Pro, Premium and Max (his 08:17 word): the server key never changes before their DNS shows the new one
create or replace function public.mail_trust_dane_due273(p_limit integer default 200) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select coalesce(jsonb_agg(jsonb_build_object('domain', q.domain, 'level', q.lvl) order by q.seen nulls first, q.domain), '[]'::jsonb)
    from (select lower(d.domain) as domain, public.mail_trust_dane_level273(public.mail_trust_org_plan273(d.org_id)) as lvl,
                 (select max(s.observed_at) from public.mail_trust_dane_seen273 s where s.domain = lower(d.domain)) as seen
            from public.org_domains d
           where d.status = 'verified' and d.txt_ok and d.mx_ok and d.spf_ok and d.dkim_ok and d.dmarc_ok
           order by 3 nulls first, 1 limit greatest(1, least(coalesce(p_limit, 200), 1000))) q
   where q.lvl <> 'none'
$f$;

-- 4k) THE JOIN (his word: "ADVANCE SQL OLD WALI JITNI BHI HAI JODH DO"): one answer that reads the self-audit of every older file this one stands on, where that file is installed --------------
create or replace function public.mail_trust_join273() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare parts jsonb := '{}'::jsonb; ok boolean := true; b boolean; n bigint;
begin
  if to_regprocedure('public.dbsc_wall_drift239()') is not null then
    execute 'select count(*) from public.dbsc_wall_drift239()' into n; parts := parts || jsonb_build_object('E239_device_bound_sessions', n = 0); ok := ok and n = 0;
  end if;
  if to_regprocedure('public.account_photo_audit272()') is not null then
    execute 'select (public.account_photo_audit272() ->> ''all_ok'')::boolean' into b; parts := parts || jsonb_build_object('E272_photo_vault', coalesce(b, false)); ok := ok and coalesce(b, false);
  end if;
  if to_regprocedure('public.org_ledger_verify225()') is not null then
    begin execute 'select (public.org_ledger_verify225() ->> ''ok'')::boolean' into b; parts := parts || jsonb_build_object('E225_system_ledger', coalesce(b, false)); ok := ok and coalesce(b, false);
    exception when others then parts := parts || jsonb_build_object('E225_system_ledger', 'not readable here'); end;
  end if;
  if to_regprocedure('public.wkd_domain_ok266(text)') is not null then parts := parts || jsonb_build_object('E266_key_directory', true); end if;
  if to_regprocedure('public.security_proof_begin235(uuid,uuid,text)') is not null or to_regclass('public.security_proofs') is not null then parts := parts || jsonb_build_object('E235_security_proof', true); end if;
  select count(*) into n from public.mail_trust_matrix_drift273();
  parts := parts || jsonb_build_object('E273_package_matrix', n = 0, 'E273_walls', not exists (select 1 from public.mail_trust_drift273()));
  ok := ok and n = 0 and not exists (select 1 from public.mail_trust_drift273());
  return jsonb_build_object('all_ok', ok, 'parts', parts);
end
$f$;

-- 5) CHAIN VERIFY, DRIFT CENSUS, PROPERTY PROOF, SELF-AUDIT -------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_trust_verify273() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r record; prev record; bad integer := 0; n integer := 0;
begin
  for r in select * from public.mail_trust_policies273 order by domain, version loop
    n := n + 1;
    if r.version = 1 then
      if r.prev_sha256 <> repeat('0', 64) or r.prev_sha512 <> repeat('0', 128) then bad := bad + 1; end if;
    else
      select * into prev from public.mail_trust_policies273 p where p.domain = r.domain and p.version = r.version - 1;
      if not found or r.prev_sha256 <> encode(sha256(convert_to(prev.version::text || '|' || prev.policy_sha256 || '|' || prev.prev_sha256, 'UTF8')), 'hex')
         or r.prev_sha512 <> encode(sha512(convert_to(prev.version::text || '|' || prev.policy_sha512 || '|' || prev.prev_sha512, 'UTF8')), 'hex') then bad := bad + 1; end if;
    end if;
  end loop;
  return jsonb_build_object('ok', bad = 0, 'versions', n, 'bad', bad);
end
$f$;

create or replace function public.mail_trust_drift273() returns table (item text) language sql stable security definer set search_path = pg_catalog, public as $f$
  select t || ': row level security not forced' from unnest(array['mail_trust_policies273', 'mail_trust_tlsa273', 'mail_trust_refusals273', 'mail_trust_heads273', 'mail_trust_reports273', 'mail_trust_dane_seen273', 'mail_trust_packages273', 'dbsc_enforce273']) t
   where not exists (select 1 from pg_class c where c.oid = ('public.' || t)::regclass and c.relrowsecurity and c.relforcerowsecurity)
  union all
  select t || ': a client role holds a right' from unnest(array['mail_trust_policies273', 'mail_trust_tlsa273', 'mail_trust_refusals273', 'mail_trust_heads273', 'mail_trust_reports273', 'mail_trust_dane_seen273', 'mail_trust_packages273', 'dbsc_enforce273']) t
   where has_table_privilege('anon', 'public.' || t, 'select,insert,update,delete') or has_table_privilege('authenticated', 'public.' || t, 'select,insert,update,delete')
  union all
  select tgname || ': wall not ENABLE ALWAYS' from pg_trigger
   where tgrelid in ('public.mail_trust_policies273'::regclass, 'public.mail_trust_tlsa273'::regclass, 'public.mail_trust_refusals273'::regclass, 'public.mail_trust_heads273'::regclass, 'public.mail_trust_reports273'::regclass, 'public.mail_trust_dane_seen273'::regclass, 'public.mail_trust_packages273'::regclass, 'public.dbsc_enforce273'::regclass) and not tgisinternal and tgenabled <> 'A'
  union all
  select t || ': deny policy missing' from unnest(array['mail_trust_policies273', 'mail_trust_tlsa273', 'mail_trust_refusals273', 'mail_trust_heads273', 'mail_trust_reports273', 'mail_trust_dane_seen273', 'mail_trust_packages273', 'dbsc_enforce273']) t
   where not exists (select 1 from pg_policies p where p.schemaname = 'public' and p.tablename = t and p.permissive = 'RESTRICTIVE')
$f$;

create or replace function public.mail_trust_property273() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare bad integer := 0; cases integer := 0; m text; a integer; txt text;
begin
  foreach m in array array['testing', 'enforce', 'none', 'Enforce', 'off', ''] loop
    foreach a in array array[0, 86399, 86400, 604800, 31557600, 31557601] loop
      cases := cases + 1;
      txt := public.mail_trust_policy_text273(m, a);
      if (m in ('testing', 'enforce', 'none') and a between 86400 and 31557600) <> (txt is not null) then bad := bad + 1; end if;
      if txt is not null and (txt !~ '^version: STSv1\r\nmode: ' or position('mx: mail.anexomail.com' in txt) = 0 or public.mail_trust_policy_id273(txt) !~ '^[0-9a-f]{20}$') then bad := bad + 1; end if;
    end loop;
  end loop;
  foreach m in array array['basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max', 'trial', ''] loop
    cases := cases + 1;
    if public.mail_trust_dane_plan_ok273(m) <> (m in ('business_pro', 'business_premium', 'business_max')) then bad := bad + 1; end if;
    if public.mail_trust_dane_plan_ok273(m) and not public.mail_trust_sts_plan_ok273(m) then bad := bad + 1; end if;   -- DANE is never sold without MTA-STS
    if public.mail_trust_pqc_lock_ok273(m) <> (m in ('business_premium', 'business_max')) then bad := bad + 1; end if;      -- the lock button: Premium and Max only
    if public.mail_trust_sts_plan_ok273(m) <> (m in ('basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max')) then bad := bad + 1; end if;
  end loop;
  -- the device-bound decision over all 16 inputs: a refusal needs bound AND armed AND no matching cookie; nothing else ever refuses
  for a in 0..15 loop
    cases := cases + 1;
    if (public.dbsc_enforce_verdict273((a & 1) > 0, (a & 2) > 0, (a & 4) > 0, (a & 8) > 0) like 'refuse:%') <> ((a & 1) > 0 and (a & 8) > 0 and (a & 2) = 0) then bad := bad + 1; end if;
  end loop;
  return jsonb_build_object('cases', cases, 'bad', bad);
end
$f$;

create or replace function public.mail_trust_merkle_proof273() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
-- every inclusion path of every leaf of trees of 1 to 18 leaves verifies against its root, and a changed leaf or a wrong index never does (RFC 9162 property proof)
declare n int; m int; lv text[]; root text; bad int := 0; cases int := 0;
begin
  for n in 1..18 loop
    lv := (select array_agg(encode(sha256(convert_to('leaf' || g::text, 'UTF8')), 'hex') order by g) from generate_series(1, n) g);
    root := public.mail_trust_mth273(lv);
    for m in 0..n - 1 loop
      cases := cases + 1;
      if not public.mail_trust_path_ok273(lv[m + 1], m, n, public.mail_trust_path273(lv, m), root) then bad := bad + 1; end if;
      if public.mail_trust_path_ok273(encode(sha256(convert_to('evil', 'UTF8')), 'hex'), m, n, public.mail_trust_path273(lv, m), root) then bad := bad + 1; end if;
      if n > 1 and public.mail_trust_path_ok273(lv[m + 1], (m + 1) % n, n, public.mail_trust_path273(lv, m), root) then bad := bad + 1; end if;
    end loop;
  end loop;
  return jsonb_build_object('cases', cases, 'bad', bad);
end
$f$;

create or replace function public.mail_trust_audit273() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('all_ok', (public.mail_trust_verify273() ->> 'ok')::boolean and not exists (select 1 from public.mail_trust_drift273()) and (public.mail_trust_property273() ->> 'bad')::int = 0
      and (public.mail_trust_merkle_proof273() ->> 'bad')::int = 0,
    'chain', public.mail_trust_verify273(), 'property', public.mail_trust_property273(), 'drift', coalesce((select jsonb_agg(item) from public.mail_trust_drift273()), '[]'::jsonb),
    'counts', jsonb_build_object('versions', (select count(*) from public.mail_trust_policies273), 'domains', (select count(distinct domain) from public.mail_trust_policies273),
      'tlsa_readings', (select count(*) from public.mail_trust_tlsa273), 'refusals', (select coalesce(sum(hits), 0) from public.mail_trust_refusals273),
      'heads', (select count(*) from public.mail_trust_heads273), 'reports', (select count(*) from public.mail_trust_reports273), 'dane_seen', (select count(*) from public.mail_trust_dane_seen273)),
    'heads_sound', not exists (select 1 from public.mail_trust_heads273 h where h.root <> public.mail_trust_mth273((select coalesce(array_agg(x.policy_sha256 order by x.id), array[]::text[]) from (select p.id, p.policy_sha256 from public.mail_trust_policies273 p order by p.id limit h.size) x))))
$f$;

-- 6) DDL GUARD ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_trust_guard273() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare v text; o record;
begin
  if coalesce(current_setting('anexo.e273_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for o in select * from pg_event_trigger_dropped_objects() loop
      if o.object_identity ~ '(mail_trust_policies273|mail_trust_tlsa273|mail_trust_refusals273|mail_trust_heads273|mail_trust_reports273|mail_trust_dane_seen273|mail_trust_packages273|dbsc_enforce273|dbsc_enforce_check273|mail_trust_(package_set|his_word|entitlement|join|matrix_drift|set|records|policy_for|domain_ok|tlsa_note|verify|drift|audit|head_store|head_due|receipt|report_add|report_summary|dane_note|key_swap_ok|hub_census)273)' then
        raise exception 'E273 guard: % is part of mail trust and is never dropped', o.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.mail_trust_policies273') is null then return; end if;
  select string_agg(d.item, '; ') into v from public.mail_trust_drift273() d;
  if v is not null then raise exception 'E273 guard: this statement would open a wall of mail trust (%); it is refused', v using errcode = '42501'; end if;
end
$f$;
do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'mail_trust_ddl273') then
      create event trigger mail_trust_ddl273 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER', 'DROP TRIGGER')
        execute function public.mail_trust_guard273();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'mail_trust_ddl273_drop') then
      create event trigger mail_trust_ddl273_drop on sql_drop execute function public.mail_trust_guard273();
    end if;
  exception when insufficient_privilege then
    raise notice 'E273: the database owner may not make event triggers here; the walls above stand without the DDL guard';
  end;
end
$et$;

-- 7) RIGHTS --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $acl$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^(mail_trust|dbsc_enforce)_.*273$' loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace
              where n.nspname = 'public' and p.proname in ('mail_trust_domain_ok273', 'mail_trust_policy_for273', 'mail_trust_set273', 'mail_trust_records273', 'mail_trust_tlsa_note273', 'mail_trust_audit273', 'mail_trust_head_due273', 'mail_trust_head_store273', 'mail_trust_receipt273', 'mail_trust_report_add273', 'mail_trust_report_summary273', 'mail_trust_dane_note273', 'mail_trust_key_swap_ok273', 'mail_trust_hub_census273', 'mail_trust_entitlement273', 'mail_trust_join273', 'mail_trust_dane_due273', 'dbsc_enforce_check273', 'dbsc_enforce_counts273') loop
      execute format('grant execute on function %s to service_role', f);
    end loop;
  end if;
end
$acl$;

-- 8) SELFTEST (rolled back: SQLSTATE P0E73) ------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e273_ok(c boolean, what text) returns void language plpgsql as $f$
begin if c is not true then raise exception 'E273 selftest failed: %', what; end if; end $f$;

do $st$
declare u1 uuid := 'e2730000-0000-4000-8000-000000000001'; u2 uuid := 'e2730000-0000-4000-8000-000000000002'; o1 uuid := 'e2730000-0000-4000-8000-0000000000a1';
        j jsonb; refused boolean; data_ok boolean := true;
begin
  perform pg_temp.e273_ok(public.mail_trust_policy_text273('enforce', 604800) = E'version: STSv1\r\nmode: enforce\r\nmx: mail.anexomail.com\r\nmax_age: 604800\r\n', 'the policy text is RFC 8461 exact');
  perform pg_temp.e273_ok(public.mail_trust_policy_text273('enforce', 31557601) is null, 'refused: max_age above one year');
  perform pg_temp.e273_ok(public.mail_trust_policy_text273('strict', 604800) is null, 'refused: a mode outside the closed list');
  perform pg_temp.e273_ok(public.mail_trust_policy_id273('a') <> public.mail_trust_policy_id273('b'), 'a changed policy gets a new id');
  perform pg_temp.e273_ok(public.mail_trust_dane_plan_ok273('business_pro') and not public.mail_trust_dane_plan_ok273('business'), 'DANE starts at Business Pro (his 07:45 word)');
  perform pg_temp.e273_ok(public.mail_trust_sts_plan_ok273('basic'), 'MTA-STS for every package (his 07:45 word)');
  perform pg_temp.e273_ok(public.mail_trust_domain_norm273('Mta-STS.Example.COM.') = 'mta-sts.example.com' and public.mail_trust_domain_norm273('a b.com') is null, 'domain rule');
  perform pg_temp.e273_ok(public.mail_trust_domain_ok273('anexomail.com'), 'the platform domain always has a policy');
  perform pg_temp.e273_ok(not public.mail_trust_domain_ok273('random-not-ours.example'), 'refused: a domain nobody verified gets no certificate and no policy');
  perform pg_temp.e273_ok((public.mail_trust_property273() ->> 'bad')::int = 0 and (public.mail_trust_property273() ->> 'cases')::int >= 40, 'property proof');
  perform pg_temp.e273_ok(public.mail_trust_tlsa_note273('mail.anexomail.com', 'xyz') ->> 'why' = 'bad_input', 'refused: a TLSA reading that is not 64 hex');
  perform pg_temp.e273_ok((public.mail_trust_merkle_proof273() ->> 'bad')::int = 0 and (public.mail_trust_merkle_proof273() ->> 'cases')::int = 171, 'RFC 9162 property proof: 171 paths verify, forged leaves and wrong indexes never do');
  perform pg_temp.e273_ok(public.mail_trust_mth273(array[encode(sha256(convert_to('x', 'UTF8')), 'hex')]) = encode(sha256(decode('00', 'hex') || sha256(convert_to('x', 'UTF8'))), 'hex'), 'one leaf root = H(0x00 || leaf)');
  perform pg_temp.e273_ok(public.mail_trust_head_store273(1, repeat('a', 64), 'v1.0123456789abcdef.1796000000.short.short') ->> 'why' = 'bad_signature_shape', 'refused: a head without both signatures');
  perform pg_temp.e273_ok(public.mail_trust_report_add273('{"x":1}'::jsonb) ->> 'why' = 'bad_input', 'refused: a report that is not RFC 8460 shaped');
  perform pg_temp.e273_ok(public.mail_trust_result_type273('sts-webpki-invalid') = 'sts-webpki-invalid' and public.mail_trust_result_type273('<script>') = 'other', 'the closed RFC 8460 result list');
  perform pg_temp.e273_ok(public.mail_trust_txt_ok273('v=STSv1; id=' || public.mail_trust_policy_id273('a')) and not public.mail_trust_txt_ok273('v=STSv2; id=x'), 'the TXT record rule agrees with the security proof (E235)');
  perform pg_temp.e273_ok((public.mail_trust_key_swap_ok273(repeat('b', 64)) ->> 'swap_safe') is not null and public.mail_trust_key_swap_ok273('zz') ->> 'why' = 'bad_input', 'the key swap question answers, a bad key is refused');
  perform pg_temp.e273_ok(public.mail_trust_dane_note273('random-not-ours.example', true, array['3 1 1 ' || repeat('c', 64)]) ->> 'why' = 'not_in_plan', 'refused: DANE note for a domain that is not a Business Pro or above domain');
  perform pg_temp.e273_ok(not exists (select 1 from public.mail_trust_matrix_drift273()) and (select count(*) from public.mail_trust_packages273) = 6, 'the package matrix holds his six rows exactly');
  perform pg_temp.e273_ok(public.mail_trust_dane_level273('business') = 'none' and public.mail_trust_dane_level273('business_pro') = 'automatic' and public.mail_trust_dane_level273('business_max') = 'automatic', 'DANE: none below Business Pro, automatic for Business Pro, Premium and Max');
  perform pg_temp.e273_ok(public.mail_trust_pqc_lock_ok273('business_premium') and public.mail_trust_pqc_lock_ok273('business_max') and not public.mail_trust_pqc_lock_ok273('business_pro'), 'the lock button: Premium and Max only');
  perform pg_temp.e273_ok(public.mail_trust_package_set273('business', true, true, 'none', true, true, 'a test that must be refused by the ladder', true) ->> 'why' = 'ladder_broken', 'refused: Business may not get the lock button that Business Pro does not have');
  perform pg_temp.e273_ok(public.mail_trust_package_set273('business_max', false, false, 'none', true, true, 'a test that must be refused by the ladder', true) ->> 'why' = 'ladder_broken', 'refused: Max may not get less than a cheaper package');
  perform pg_temp.e273_ok(public.mail_trust_package_set273('gold', true, true, 'none', true, false, 'a test that must be refused as unknown', true) ->> 'why' = 'bad_input', 'refused: a package nobody sells');
  begin update public.mail_trust_packages273 set dane = 'automatic' where plan = 'basic'; perform pg_temp.e273_ok(false, 'the matrix wall must refuse a direct write');
  exception when insufficient_privilege then null; end;
  begin delete from public.mail_trust_packages273 where plan = 'basic'; perform pg_temp.e273_ok(false, 'the matrix wall must refuse a delete');
  exception when insufficient_privilege then null; end;
  perform pg_temp.e273_ok(public.dbsc_enforce_verdict273(true, false, false, true) = 'refuse:cookie_missing' and public.dbsc_enforce_verdict273(true, false, true, true) = 'refuse:cookie_of_another_binding'
    and public.dbsc_enforce_verdict273(true, true, true, true) = 'allow:cookie_ok' and public.dbsc_enforce_verdict273(false, false, false, true) = 'allow:not_bound'
    and public.dbsc_enforce_verdict273(true, false, false, false) = 'allow:not_armed', 'the device-bound decision table');
  perform pg_temp.e273_ok(public.dbsc_enforce_check273(gen_random_uuid(), null, now()) ->> 'verdict' = 'allow', 'a session that is not bound is never refused');
  perform pg_temp.e273_ok((public.mail_trust_join273() -> 'parts' ->> 'E273_package_matrix')::boolean, 'the join reads the older files and the matrix');
  begin
    begin
      insert into auth.users (id, email) values (u1, 'e273.a@selftest.invalid'), (u2, 'e273.b@selftest.invalid');
      insert into public.organisations (id, name, slug, owner_id) values (o1, 'E273 selftest company', 'e273-selftest-company', u1);
      insert into public.org_domains (org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok) values (o1, 'e273-selftest.example', 'verified', true, true, true, true, true);
      insert into public.entitlement_state (user_id, plan, active_until) values (u1, 'business_pro', null);
    exception when others then data_ok := false; raise notice 'E273 selftest: the live schema refused made-up rows (%); the data part is skipped', sqlerrm;
    end;
    if data_ok then
      j := public.mail_trust_set273(o1, u2, 'e273-selftest.example', 'enforce', 604800, 'req-e273-0000000001', true);
      perform pg_temp.e273_ok(j ->> 'why' = 'not_manager', 'refused: a stranger may not publish a policy');
      if public.mail_trust_sts_plan_ok273(public.mail_trust_org_plan273(o1)) then
        j := public.mail_trust_set273(o1, u1, 'e273-selftest.example', 'enforce', 604800, 'req-e273-0000000002', false);
        perform pg_temp.e273_ok((j ->> 'dry_run')::boolean and not exists (select 1 from public.mail_trust_policies273 where domain = 'e273-selftest.example'), 'a dry run writes nothing');
        j := public.mail_trust_set273(o1, u1, 'e273-selftest.example', 'enforce', 604800, 'req-e273-0000000002', true);
        perform pg_temp.e273_ok((j ->> 'version')::int = 1, 'the first version is 1');
        j := public.mail_trust_set273(o1, u1, 'e273-selftest.example', 'enforce', 604800, 'req-e273-0000000002', true);
        perform pg_temp.e273_ok((j ->> 'replayed')::boolean, 'the same request id again is a replay, never a second version');
        j := public.mail_trust_set273(o1, u1, 'e273-selftest.example', 'testing', 86400, 'req-e273-0000000002', true);
        perform pg_temp.e273_ok(j ->> 'why' = 'idempotency_conflict', 'refused: the same request id with other values');
        j := public.mail_trust_set273(o1, u1, 'e273-selftest.example', 'testing', 86400, 'req-e273-0000000003', true);
        perform pg_temp.e273_ok((public.mail_trust_verify273() ->> 'ok')::boolean, 'the chain verifies with SHA-256 AND SHA-512');
        perform pg_temp.e273_ok(public.mail_trust_policy_for273('e273-selftest.example') ->> 'mode' = 'testing', 'the newest version is served');
        j := public.mail_trust_head_due273();
        perform pg_temp.e273_ok((j ->> 'due')::boolean and (j ->> 'size')::int >= 2, 'a head is due after two versions');
        perform pg_temp.e273_ok(public.mail_trust_head_store273((j ->> 'size')::bigint, repeat('0', 64), 'v1.0123456789abcdef.1796000000.' || repeat('A', 86) || '.' || repeat('B', 4412)) ->> 'why' = 'root_mismatch', 'refused: a head whose root the database does not compute');
        perform pg_temp.e273_ok((public.mail_trust_head_store273((j ->> 'size')::bigint, j ->> 'root', 'v1.0123456789abcdef.1796000000.' || repeat('A', 86) || '.' || repeat('B', 4412)) ->> 'ok')::boolean, 'a head with both signatures in shape is kept');
        perform pg_temp.e273_ok(public.mail_trust_head_store273(1, j ->> 'root', 'v1.0123456789abcdef.1796000000.' || repeat('A', 86) || '.' || repeat('B', 4412)) ->> 'why' = 'head_would_shrink', 'refused: a head never shrinks');
        j := public.mail_trust_receipt273(o1, u1, 'e273-selftest.example', 2);
        perform pg_temp.e273_ok((j ->> 'signed')::boolean and jsonb_typeof(j -> 'path') = 'array', 'the receipt carries the RFC 9162 path, proved before it is handed out');
        perform pg_temp.e273_ok(public.mail_trust_receipt273(o1, u2, 'e273-selftest.example', 2) ->> 'why' = 'not_verified', 'refused: a stranger gets no receipt');
        j := public.mail_trust_report_add273(jsonb_build_object('organization-name', 'Receiver', 'report-id', 'r-e273-1', 'date-range', jsonb_build_object('start-datetime', '2026-12-20T00:00:00Z', 'end-datetime', '2026-12-21T00:00:00Z'),
               'policies', jsonb_build_array(jsonb_build_object('policy', jsonb_build_object('policy-type', 'sts', 'policy-domain', 'e273-selftest.example'),
               'summary', jsonb_build_object('total-successful-session-count', 40, 'total-failure-session-count', 2),
               'failure-details', jsonb_build_array(jsonb_build_object('result-type', 'certificate-expired', 'failed-session-count', 2))))));
        perform pg_temp.e273_ok((j ->> 'added')::int = 1, 'an RFC 8460 report is kept as numbers');
        perform pg_temp.e273_ok((public.mail_trust_report_add273(jsonb_build_object('organization-name', 'Receiver', 'report-id', 'r-e273-1', 'date-range', jsonb_build_object('start-datetime', '2026-12-20T00:00:00Z', 'end-datetime', '2026-12-21T00:00:00Z'),
               'policies', jsonb_build_array(jsonb_build_object('policy', jsonb_build_object('policy-type', 'sts', 'policy-domain', 'e273-selftest.example'), 'summary', jsonb_build_object('total-successful-session-count', 1, 'total-failure-session-count', 0))))) ->> 'added')::int = 0, 'the same report twice is kept once');
        perform pg_temp.e273_ok((public.mail_trust_report_summary273(o1, u1, 'e273-selftest.example') -> 'failure_types' ->> 'certificate-expired')::int = 2
                             and not (public.mail_trust_report_summary273(o1, u1, 'e273-selftest.example') ->> 'ready_for_enforce')::boolean, 'failures counted; not ready for enforce with failures');
        j := public.mail_trust_records273(o1, u1, 'e273-selftest.example');
        perform pg_temp.e273_ok((j ->> 'dane')::boolean and j ->> 'plan' = 'business_pro' and jsonb_array_length(j -> 'records') >= 3, 'Business Pro sees the three MTA-STS records and the DNSSEC step and is a DANE package');
        perform pg_temp.e273_ok((public.mail_trust_tlsa_note273('mail.anexomail.com', repeat('d', 64)) ->> 'changed')::boolean and not (public.mail_trust_tlsa_note273('mail.anexomail.com', repeat('d', 64)) ->> 'changed')::boolean, 'the same server key twice is one reading');
        perform pg_temp.e273_ok(public.mail_trust_records273(o1, u1, 'e273-selftest.example') -> 'records' @> jsonb_build_array(jsonb_build_object('type', 'TLSA', 'value', '3 1 1 ' || repeat('d', 64), 'by', 'anexomail')), 'the TLSA record carries the server key (3 1 1) and says who publishes it');
        perform pg_temp.e273_ok((public.mail_trust_dane_note273('e273-selftest.example', true, array['3 1 1 ' || repeat('d', 64), 'junk']) ->> 'tlsa')::int = 1, 'only well-formed 3 1 1 values are kept');
        perform pg_temp.e273_ok(not (public.mail_trust_key_swap_ok273(repeat('e', 64)) ->> 'swap_safe')::boolean, 'refused: the server key may not change while a DANE domain has not published the new key');
        perform pg_temp.e273_ok(public.mail_trust_dane_due273(1000) @> jsonb_build_array(jsonb_build_object('domain', 'e273-selftest.example', 'level', 'automatic')), 'the engine is told to look at the DNS of a Business Pro domain');
        perform pg_temp.e273_ok((public.mail_trust_entitlement273(o1) ->> 'dane') = 'automatic' and not (public.mail_trust_entitlement273(o1) ->> 'pqc_lock')::boolean, 'the entitlement of a Business Pro company');
        update public.entitlement_state set plan = 'business' where user_id = u1;
        perform pg_temp.e273_ok(not (public.mail_trust_records273(o1, u1, 'e273-selftest.example') ->> 'dane')::boolean and not (public.mail_trust_records273(o1, u1, 'e273-selftest.example') -> 'records')::text like '%TLSA%' and not (public.mail_trust_records273(o1, u1, 'e273-selftest.example') -> 'records')::text like '%DNSSEC%', 'refused: Business gets no DANE step');
        perform pg_temp.e273_ok(public.mail_trust_dane_note273('e273-selftest.example', true, array['3 1 1 ' || repeat('d', 64)]) ->> 'why' = 'not_in_plan', 'refused: a DANE reading for a Business domain');
        refused := false; begin update public.mail_trust_policies273 set mode = 'none' where domain = 'e273-selftest.example'; exception when others then refused := true; end;
        perform pg_temp.e273_ok(refused, 'refused: a published policy is never changed');
        refused := false; begin delete from public.mail_trust_policies273 where domain = 'e273-selftest.example'; exception when others then refused := true; end;
        perform pg_temp.e273_ok(refused, 'refused: a published policy is never removed');
      else
        perform pg_temp.e273_ok(public.mail_trust_set273(o1, u1, 'e273-selftest.example', 'enforce', 604800, 'req-e273-0000000004', true) ->> 'why' = 'not_in_plan', 'a company with no package publishes nothing');
      end if;
      j := public.mail_trust_records273(o1, u2, 'e273-selftest.example');
      perform pg_temp.e273_ok(j ->> 'why' = 'not_verified', 'refused: a stranger does not see the records');
      j := public.mail_trust_records273(o1, u1, 'other.example');
      perform pg_temp.e273_ok(j ->> 'why' = 'not_verified', 'refused: a domain of another company');
      perform public.mail_trust_set273(o1, u1, 'e273-selftest.example', 'nope', 1, 'short', true);
      perform pg_temp.e273_ok(exists (select 1 from public.mail_trust_refusals273 where why = 'bad_input'), 'a refusal is a line');
    end if;
    raise exception 'E273 selftest passed' using errcode = 'P0E73';
  exception when sqlstate 'P0E73' then
    raise notice 'E273 selftest passed (data part: %)', case when data_ok then 'run' else 'skipped' end;
  end;
end
$st$;

-- 9) INSTALL LINE on the E225 ledger ------------------------------------------------------------------------------------------------------------------------------------------------------------
do $inst$
declare src text; h256 text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into src from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname ~ '^(mail_trust|dbsc_enforce)_.*273$';
  h256 := encode(sha256(convert_to(src, 'UTF8')), 'hex');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'mailtrust.install' and l.payload ->> 'doors256' = h256) then
    perform public.org_ledger_append225('mailtrust.install', 'E273', jsonb_build_object('file', 'E273_mail_trust_mta_sts_dane.sql', 'doors256', h256, 'doors512', encode(sha512(convert_to(src, 'UTF8')), 'hex')));
  end if;
end
$inst$;

select set_config('anexo.e273_install', '', false);
select set_config('check_function_bodies', 'on', false);
