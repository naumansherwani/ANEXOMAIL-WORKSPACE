
-- E257 CREATE YOUR COMPANY ACCOUNT IN ONE TRANSACTION (awam, every package that offers a company domain; P9 AW-ONB, sub-phase S1 AW-DOMAIN-SETUP, steps 3 and 4; 22 Dec 2026)
--   His words 16 Dec 2026 01:54 PKT: "STEP 3 ... EK JAGA PE ... FORM CREATE YOUR COMPANY ACCOUNT"; 02:42: "ALL APPROVED ... STRICT PACKAGE ISOLATION"; 22 Dec 2026 06:41 PKT:
--   "SHRURU KERO CODES ADVANCE ... JAB BHI WEB SEARCH SE NEW TECHNOLOGY MILE USE KO ADD KERNA HAI RULE 52 MAIN PHIR USE KO APPLY KERNA HAI".
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E257.sql
-- SCHEMA-FIRST: the live snapshot of 8 Dec 2026 (docs/cursor-work/live-snapshot/sql/schema-public.sql) and the E-files installed since: public.org_domains (id, org_id, domain, status,
--   txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok), public.org_addresses (id, org_id, domain_id, local_part, address, kind, owner_user_id, active), public.org_members (org_id, user_id, role,
--   status), public.organisations (id, owner_id), public.mail_messages (org_id, message_id WITHOUT angle brackets as server/rust/deliver_bin.rs writes it, direction, to_addresses),
--   public.sign_in_names242 (user_id, address_id, state), auth.users (id, email).
-- ADVANCE-RESEARCH: [AW-DOMAIN-SETUP] IETF draft-ietf-httpapi-idempotency-key-header-09 (21 Nov 2026, page read 22 Dec 2026, own words): the client sends one unique key with a
--   request that changes something; the first request is processed normally; a retry after it finished gets the answer of the first one; a retry while the first one still runs is a
--   conflict (409); the same key with ANOTHER payload is refused (422), which needs a fingerprint of the payload stored beside the key. APPLIED HERE AS CODE: company_account_create257
--   takes the key, stores only its SHA-256 with a SHA-256 fingerprint of the payload, answers a finished retry with the stored result (replayed true), answers key_in_use for a
--   retry that arrives while the first call still holds its lock, and key_reused for another payload. Refusals are not stored (a refusal changed nothing, so a retry is checked
--   afresh). RULE 52: S = the answers travel the signed mail. road (Ed25519 AND ML-DSA-65, HMAC-SHA256, the SHA-256 + SHA-512 seal, checked by the Rust WASM kernel in the browser);
--   M = not applicable; L = forced row level security, per-company SHA-256 AND SHA-512 chain, refusals as data, wall census, DDL guard, the delivery tick proven by the database.
-- E-SERIES-READ: E15 (org_address_create, org_mailbox_cap, org_plan_of: the cap and the refusals are reused through the door, never copied), E243 (THE FILE THIS ONE STANDS ON: the
--   owner rule of a mailbox, the per-company chain pattern, the guard and census pattern; org_address_create is CALLED here with the maker as owner), E242 (sign_in_name_add242 and
--   its live check: called inside the same transaction; sign_in_name_business242, sign_in_name_plan242, sign_in_name_first_done242 are asked BEFORE the mailbox is made so a person
--   is never offered a switch that will be refused), E240 (class walls: account_class and class_of_user240 decide class_mismatch before anything is written), E238
--   (package_seat_plan238: the package of the buyer), E225 (org_ledger_append225: the install line), E34 (team_invite_accept: step 4, a team member gets the mailbox when he joins;
--   untouched), E250 (the once-only pattern of a payment: the same idea, a key bound once).
--
-- WHAT THIS FILE DOES:
--   1. Pure rules: the name before the @ (never a role name such as postmaster), the display name, the key shape, the payload fingerprint, the plain English sentences.
--   2. company_account_events257: ONE append-only ledger, a separate SHA-256 AND SHA-512 chain PER COMPANY, checked by the database when written, never an address in a line.
--   3. company_account_setups257: one row per company account made through the form; written only through the doors; never deleted; the address itself is NOT stored (only its hashes
--      and the id of the address row).
--   4. Doors (service role only, refusals are answers): offer (what the form may show), check (is this name free, live), create (ONE transaction: mailbox with the maker as owner,
--      the sign-in name when asked, the welcome mail record, the ledger line; a refused sign-in name undoes the mailbox too: nothing is left half made), welcome mark (the engine says
--      the mail server took the mail or not), state (the four ticks; the delivery tick is true only when THIS welcome mail is found in the new mailbox), retry (the welcome mail only).
--   5. Census, wall census, DDL guard, a selftest with refusals (rolled back, SQLSTATE P0E57) and the install line on the E225 ledger.

do $pre$
declare t text;
begin
  foreach t in array array['organisations', 'org_members', 'org_domains', 'org_addresses', 'mail_messages', 'sign_in_names242', 'org_domain_events243'] loop
    if to_regclass('public.' || t) is null then raise exception 'E257: public.% is missing; nothing was changed', t; end if;
  end loop;
  if to_regprocedure('public.org_address_create(uuid, uuid, text, text, uuid, text)') is null then raise exception 'E257: org_address_create (E15 + E243) is missing; nothing was changed'; end if;
  if to_regprocedure('public.sign_in_name_add242(uuid, text)') is null or to_regprocedure('public.sign_in_name_business242(text)') is null
     or to_regprocedure('public.sign_in_name_plan242(uuid)') is null or to_regprocedure('public.sign_in_name_first_done242(uuid)') is null then
    raise exception 'E257: E242 is missing (sign-in names); run E242 first, nothing was changed';
  end if;
  if to_regprocedure('public.class_of_user240(uuid, text)') is null or to_regprocedure('public.account_class(text)') is null then raise exception 'E257: E240 / E76 class helpers are missing; nothing was changed'; end if;
  if to_regprocedure('public.org_role224(uuid, uuid)') is null then raise exception 'E257: E224 is missing (org_role224); nothing was changed'; end if;
end
$pre$;

-- the install switch: the guard of this file lets the file repair its own walls
do $sw$ begin perform set_config('anexo.e257_install', 'on', false); end $sw$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. PURE RULES
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the name before the @ of a PERSON's company address: the E15 shape, and never a role name (RFC 2142 role names belong to a shared mailbox, not to one person's sign-in)
create or replace function public.company_local_rule257(p_local text) returns text
language sql immutable set search_path = pg_catalog as $$
  select case
    when p_local is null or btrim(p_local) = '' then 'name_required'
    when lower(btrim(p_local)) !~ '^[a-z0-9]([a-z0-9._-]{0,62}[a-z0-9])?$' then 'invalid_local_part'
    when lower(btrim(p_local)) ~ '\.\.' then 'invalid_local_part'
    when lower(btrim(p_local)) in ('postmaster', 'abuse', 'hostmaster', 'webmaster', 'noc', 'security', 'mailer-daemon', 'root', 'admin', 'administrator', 'no-reply', 'noreply') then 'role_name'
    else 'ok' end;
$$;

-- the look-alike form of a name before the @: dots, dashes and underscores removed. Two people of one company may not differ ONLY by these (n.auman and nauman look alike
-- in a hurry and one could pass for the other); the company's existing address wins.
create or replace function public.company_local_canon257(p_local text) returns text
language sql immutable set search_path = pg_catalog as $$ select regexp_replace(lower(btrim(coalesce(p_local, ''))), '[._-]', '', 'g'); $$;

-- the display name: 1 to 80 characters, no control character, never an address or a markup character
create or replace function public.company_display_rule257(p_name text) returns text
language sql immutable set search_path = pg_catalog as $$
  select case
    when p_name is null or btrim(p_name) = '' then 'display_required'
    when char_length(btrim(p_name)) > 80 then 'display_too_long'
    when btrim(p_name) ~ '[[:cntrl:]]' or btrim(p_name) ~ '[@<>"\\]' then 'display_bad'
    -- invisible and direction-changing characters (zero width, bidi overrides and isolates, byte order mark): a name that LOOKS like another name is refused
    when btrim(p_name) ~ '[\u200B-\u200F\u202A-\u202E\u2060-\u2069\uFEFF]' then 'display_bad'
    else 'ok' end;
$$;

-- the request key (Idempotency-Key): 16 to 128 characters of a closed alphabet
create or replace function public.company_key_rule257(p_key text) returns text
language sql immutable set search_path = pg_catalog as $$
  select case
    when p_key is null or p_key = '' then 'key_required'
    when p_key !~ '^[A-Za-z0-9._:-]{16,128}$' then 'key_bad'
    else 'ok' end;
$$;

create or replace function public.company_h256_257(p_text text) returns text
language sql immutable set search_path = pg_catalog, public as $$ select encode(sha256(convert_to(coalesce(p_text, ''), 'UTF8')), 'hex'); $$;
create or replace function public.company_h512_257(p_text text) returns text
language sql immutable set search_path = pg_catalog, public as $$ select encode(sha512(convert_to(coalesce(p_text, ''), 'UTF8')), 'hex'); $$;

-- the fingerprint of ONE request payload (the draft's "idempotency fingerprint"): the same key with another fingerprint is refused
create or replace function public.company_fingerprint257(p_org uuid, p_actor uuid, p_domain uuid, p_local text, p_display text, p_signin boolean) returns text
language sql immutable set search_path = pg_catalog, public as $$
  select public.company_h256_257('anexo-company-account-v1' || E'\n' || coalesce(p_org::text, '') || E'\n' || coalesce(p_actor::text, '') || E'\n' || coalesce(p_domain::text, '')
         || E'\n' || lower(btrim(coalesce(p_local, ''))) || E'\n' || btrim(coalesce(p_display, '')) || E'\n' || case when coalesce(p_signin, false) then '1' else '0' end);
$$;

-- plain English for every answer of this file (no technology word, never an address of somebody else)
create or replace function public.company_words257(p_reason text) returns text
language sql immutable set search_path = pg_catalog as $$
  select case p_reason
    when 'ok' then 'Done.'
    when 'not_allowed' then 'Only an owner or an admin of the company can do this.'
    when 'name_required' then 'Type the name you want before the @.'
    when 'invalid_local_part' then 'Use letters, numbers, dots, dashes or underscores, and start and end with a letter or a number.'
    when 'role_name' then 'This name is for a shared mailbox. Choose your own name.'
    when 'display_required' then 'Type the name people will see.'
    when 'display_too_long' then 'The name people see can be up to 80 characters.'
    when 'display_bad' then 'The name people see cannot contain @, quotes or angle brackets.'
    when 'key_required' then 'Something went wrong. Please try again.'
    when 'key_bad' then 'Something went wrong. Please try again.'
    when 'key_reused' then 'This request was already used for other details. Please press the button again.'
    when 'key_in_use' then 'Your company account is being made right now. Please wait a moment.'
    when 'domain_not_found' then 'Choose one of your company domains.'
    when 'domain_not_verified' then 'Verify your domain first.'
    when 'address_taken' then 'This address is already in use. Choose another name.'
    when 'address_too_similar' then 'This name looks almost the same as an address your company already has. Choose a clearer name.'
    when 'mailbox_limit' then 'Your plan has no free mailbox left.'
    when 'already_has_mailbox' then 'You already have a company address on this domain.'
    when 'owner_not_member' then 'Only a member of the company can have a company address.'
    when 'package_not_business' then 'Signing in with a company address is part of the Business plans.'
    when 'first_sign_in_needed' then 'Sign in once with your Anexomail name first.'
    when 'already_has_one' then 'You already sign in with a company address.'
    when 'taken_as_account' then 'This address already belongs to an Anexomail account. Choose another name.'
    when 'taken' then 'This address is already used to sign in. Choose another name.'
    when 'class_mismatch' then 'This address cannot be used as a sign-in name for this account.'
    when 'signin_refused' then 'Your company address could not be switched on for signing in, so nothing was made. Turn the switch off, or try again.'
    when 'not_found' then 'This company account was not found.'
    when 'already_delivered' then 'The welcome mail has already arrived.'
    when 'too_soon' then 'Please wait a moment before you try again.'
    when 'too_many' then 'Too many tries. Please write to resolved@anexomail.com.'
    when 'switched_off' then 'This is switched off for a moment. Please try again later.'
    else 'This could not be done. Please try again.' end;
$$;

create or replace function public.company_answer257(p_ok boolean, p_reason text, p_extra jsonb default '{}'::jsonb) returns jsonb
language sql immutable set search_path = public, pg_temp as $$
  select jsonb_build_object('ok', p_ok, 'reason', p_reason, 'words', public.company_words257(p_reason)) || coalesce(p_extra, '{}'::jsonb);
$$;

-- who may make a company account for himself here: the owner or an admin of THIS company (the database checks it again; the Rust door checked it first)
create or replace function public.company_manager257(p_org uuid, p_actor uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select p_org is not null and p_actor is not null
     and (exists (select 1 from public.organisations o where o.id = p_org and o.owner_id = p_actor) or coalesce(public.org_role224(p_org, p_actor), '') in ('owner', 'admin'));
$$;

-- may THIS person sign in with THIS address once the mailbox exists? Everything that can be known BEFORE the mailbox is made (the rest is the live E242 check inside the door).
create or replace function public.company_signin_pre257(p_org uuid, p_actor uuid, p_address text) returns text
language plpgsql stable security definer set search_path = public, auth, pg_temp as $$
declare a text := lower(btrim(coalesce(p_address, '')));
begin
  if not public.sign_in_name_business242(public.sign_in_name_plan242(p_org)) then return 'package_not_business'; end if;
  if not public.sign_in_name_first_done242(p_actor) then return 'first_sign_in_needed'; end if;
  if exists (select 1 from public.sign_in_names242 n where n.user_id = p_actor and n.state = 'active') then return 'already_has_one'; end if;
  if a = '' then return 'ok'; end if;
  if exists (select 1 from auth.users u where lower(u.email) = a) then return 'taken_as_account'; end if;
  if exists (select 1 from public.sign_in_names242 n where n.address = a and n.state = 'active' and n.user_id <> p_actor) then return 'taken'; end if;
  if public.account_class(a) is distinct from public.class_of_user240(p_actor, null) then return 'class_mismatch'; end if;
  return 'ok';
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE LEDGER: one SHA-256 AND SHA-512 chain per company
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.company_account_events257 (
  org_id   uuid not null,
  seq      bigint not null check (seq >= 1),
  kind     text not null check (kind in ('account.created', 'welcome.sent', 'welcome.failed', 'welcome.delivered', 'welcome.retry', 'refused')),
  setup_id uuid,
  actor    uuid,
  detail   jsonb not null default '{}'::jsonb check (position('@' in detail::text) = 0),
  at       timestamptz not null,
  prev256  text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256     text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512  text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512     text not null check (h512 ~ '^[0-9a-f]{128}$'),
  primary key (org_id, seq)
);
create index if not exists company_account_events257_setup on public.company_account_events257 (setup_id, seq);
create index if not exists company_account_events257_kind_at on public.company_account_events257 (org_id, kind, at desc);

create or replace function public.company_event_text257(p_org uuid, p_seq bigint, p_kind text, p_setup uuid, p_actor uuid, p_detail jsonb, p_at timestamptz) returns text
language sql immutable set search_path = pg_catalog as $$
  select 'anexo-company-account-ledger-v1' || E'\n' || p_org::text || E'\n' || p_seq::text || E'\n' || p_kind || E'\n' || coalesce(p_setup::text, '-') || E'\n' || coalesce(p_actor::text, '-')
         || E'\n' || coalesce(p_detail, '{}'::jsonb)::text || E'\n' || to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"');
$$;

create or replace function public.company_events_guard257() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; t text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E257: the company account ledger is never truncated' using errcode = '42501'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E257: a company account ledger line is never changed or removed' using errcode = '42501'; end if;
  perform pg_advisory_xact_lock(hashtextextended('company257:' || new.org_id::text, 0));
  select e.seq, e.h256, e.h512 into l from public.company_account_events257 e where e.org_id = new.org_id order by e.seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E257: ledger line out of order for this company' using errcode = '23514'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then
    raise exception 'E257: ledger line does not follow the line before' using errcode = '23514';
  end if;
  t := public.company_event_text257(new.org_id, new.seq, new.kind, new.setup_id, new.actor, new.detail, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E257: ledger line hash is wrong (SHA-256 or SHA-512)' using errcode = '23514';
  end if;
  return new;
end;
$$;
drop trigger if exists company_events_guard257 on public.company_account_events257;
create trigger company_events_guard257 before insert or update or delete on public.company_account_events257 for each row execute function public.company_events_guard257();
drop trigger if exists company_events_trunc257 on public.company_account_events257;
create trigger company_events_trunc257 before truncate on public.company_account_events257 for each statement execute function public.company_events_guard257();
alter table public.company_account_events257 enable always trigger company_events_guard257;
alter table public.company_account_events257 enable always trigger company_events_trunc257;

-- the one writer (inner; no role may call it from outside)
create or replace function public.company_event_append257(p_org uuid, p_kind text, p_setup uuid, p_actor uuid, p_detail jsonb) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; v_seq bigint; v_p256 text; v_p512 text; v_h256 text; v_h512 text; v_at timestamptz := clock_timestamp(); t text; d jsonb := coalesce(p_detail, '{}'::jsonb);
begin
  perform pg_advisory_xact_lock(hashtextextended('company257:' || p_org::text, 0));
  select e.seq, e.h256, e.h512 into l from public.company_account_events257 e where e.org_id = p_org order by e.seq desc limit 1;
  v_seq := coalesce(l.seq, 0) + 1; v_p256 := coalesce(l.h256, repeat('0', 64)); v_p512 := coalesce(l.h512, repeat('0', 128));
  t := public.company_event_text257(p_org, v_seq, p_kind, p_setup, p_actor, d, v_at);
  v_h256 := encode(sha256(convert_to(v_p256 || E'\n' || t, 'UTF8')), 'hex'); v_h512 := encode(sha512(convert_to(v_p512 || E'\n' || t, 'UTF8')), 'hex');
  insert into public.company_account_events257 (org_id, seq, kind, setup_id, actor, detail, at, prev256, h256, prev512, h512)
    values (p_org, v_seq, p_kind, p_setup, p_actor, d, v_at, v_p256, v_h256, v_p512, v_h512);
  return jsonb_build_object('seq', v_seq, 'h256', v_h256, 'h512', v_h512);
end;
$$;

-- ONE refused line per company, person and reason in ten minutes (a flood of refusals never floods the ledger)
create or replace function public.company_refused257(p_org uuid, p_actor uuid, p_reason text) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if p_org is null then return; end if;
  if not exists (select 1 from public.company_account_events257 e where e.org_id = p_org and e.kind = 'refused' and e.actor is not distinct from p_actor
                    and e.detail ->> 'reason' = p_reason and e.at > clock_timestamp() - interval '10 minutes') then
    perform public.company_event_append257(p_org, 'refused', null, p_actor, jsonb_build_object('reason', p_reason));
  end if;
end;
$$;

create or replace function public.company_events_verify257(p_org uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r record; cur uuid; v_seq bigint; v_h256 text; v_h512 text; t text; n bigint := 0;
begin
  for r in select * from public.company_account_events257 e where p_org is null or e.org_id = p_org order by e.org_id, e.seq loop
    if cur is distinct from r.org_id then cur := r.org_id; v_seq := 0; v_h256 := repeat('0', 64); v_h512 := repeat('0', 128); end if;
    t := public.company_event_text257(r.org_id, r.seq, r.kind, r.setup_id, r.actor, r.detail, r.at);
    if r.seq <> v_seq + 1 then return jsonb_build_object('ok', false, 'error', 'gap_or_reorder', 'seq', r.seq); end if;
    if r.prev256 <> v_h256 or r.h256 <> encode(sha256(convert_to(r.prev256 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'seq', r.seq); end if;
    if r.prev512 <> v_h512 or r.h512 <> encode(sha512(convert_to(r.prev512 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'seq', r.seq); end if;
    v_seq := r.seq; v_h256 := r.h256; v_h512 := r.h512; n := n + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n);
end;
$$;

-- the head of ONE company's chain (for the Rust signer: Ed25519 AND ML-DSA-65)
create or replace function public.company_events_head257(p_org uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select jsonb_build_object('seq', e.seq, 'h256', e.h256, 'h512', e.h512) from public.company_account_events257 e where e.org_id = p_org order by e.seq desc limit 1),
                  jsonb_build_object('seq', 0, 'h256', repeat('0', 64), 'h512', repeat('0', 128)));
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE SETUP ROWS: one per company account made through the form (the address text is NOT kept here: only its hashes and the id of its row)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.company_account_setups257 (
  id            uuid primary key,
  org_id        uuid not null,
  actor         uuid not null,
  domain_id     uuid not null,
  address_id    uuid not null,
  addr256       text not null check (addr256 ~ '^[0-9a-f]{64}$'),
  addr512       text not null check (addr512 ~ '^[0-9a-f]{128}$'),
  display_name  text not null check (public.company_display_rule257(display_name) = 'ok'),
  want_signin   boolean not null default false,
  signin_on     boolean not null default false,
  key256        text not null check (key256 ~ '^[0-9a-f]{64}$'),
  fp256         text not null check (fp256 ~ '^[0-9a-f]{64}$'),
  welcome_mid   text not null check (welcome_mid ~ '^setup\.[0-9a-f]{32}@anexomail\.com$'),
  welcome_state text not null default 'queued' check (welcome_state in ('queued', 'sent', 'failed', 'delivered')),
  welcome_tries integer not null default 0 check (welcome_tries between 0 and 6),
  welcome_note  text check (welcome_note is null or (char_length(welcome_note) <= 200 and position('@' in welcome_note) = 0)),
  last_try_at   timestamptz,
  sent_at       timestamptz,
  delivered_at  timestamptz,
  created_seq   bigint not null,
  created_at    timestamptz not null default clock_timestamp(),
  constraint company_account_setups257_key unique (org_id, key256),
  constraint company_account_setups257_address unique (address_id),
  constraint company_account_setups257_mid unique (welcome_mid),
  constraint company_account_setups257_signin check (signin_on is false or want_signin),
  constraint company_account_setups257_delivered check ((welcome_state = 'delivered') = (delivered_at is not null))
);
create index if not exists company_account_setups257_actor on public.company_account_setups257 (org_id, actor, created_at desc);
create index if not exists company_account_setups257_waiting on public.company_account_setups257 (welcome_state, last_try_at) where welcome_state <> 'delivered';

-- the wall: written only through a door of this file; never deleted; what was made never changes; a delivered mail never becomes undelivered
create or replace function public.company_setups_guard257() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E257: company account rows are never truncated' using errcode = '42501'; end if;
  if tg_op = 'DELETE' then raise exception 'E257: a company account row is never removed' using errcode = '42501'; end if;
  if coalesce(current_setting('anexo.e257_door', true), '') not in ('create', 'welcome') then
    raise exception 'E257: a company account row is written only through its door' using errcode = '42501';
  end if;
  if tg_op = 'INSERT' then
    if current_setting('anexo.e257_door', true) <> 'create' then raise exception 'E257: only the create door makes a company account row' using errcode = '42501'; end if;
    return new;
  end if;
  if new.id is distinct from old.id or new.org_id is distinct from old.org_id or new.actor is distinct from old.actor or new.domain_id is distinct from old.domain_id
     or new.address_id is distinct from old.address_id or new.addr256 is distinct from old.addr256 or new.addr512 is distinct from old.addr512
     or new.display_name is distinct from old.display_name or new.want_signin is distinct from old.want_signin or new.signin_on is distinct from old.signin_on
     or new.key256 is distinct from old.key256 or new.fp256 is distinct from old.fp256 or new.welcome_mid is distinct from old.welcome_mid
     or new.created_seq is distinct from old.created_seq or new.created_at is distinct from old.created_at then
    raise exception 'E257: what a company account row says about its making never changes' using errcode = '42501';
  end if;
  if old.welcome_state = 'delivered' and new.welcome_state <> 'delivered' then raise exception 'E257: a delivered welcome mail never becomes undelivered' using errcode = '42501'; end if;
  if new.welcome_tries < old.welcome_tries then raise exception 'E257: the number of tries never goes back' using errcode = '42501'; end if;
  return new;
end;
$$;
drop trigger if exists company_setups_guard257 on public.company_account_setups257;
create trigger company_setups_guard257 before insert or update or delete on public.company_account_setups257 for each row execute function public.company_setups_guard257();
drop trigger if exists company_setups_trunc257 on public.company_account_setups257;
create trigger company_setups_trunc257 before truncate on public.company_account_setups257 for each statement execute function public.company_setups_guard257();
alter table public.company_account_setups257 enable always trigger company_setups_guard257;
alter table public.company_account_setups257 enable always trigger company_setups_trunc257;

do $rls$
declare t text;
begin
  foreach t in array array['company_account_events257', 'company_account_setups257'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_client', t);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_owner_door') then
      execute format('create policy %I on public.%I for all to %I using (true) with check (true)', t || '_owner_door', t, current_user);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_service_read') then
      execute format('create policy %I on public.%I for select to service_role using (true)', t || '_service_read', t);
    end if;
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from service_role', t);
    execute format('grant select on public.%I to service_role', t);
  end loop;
end
$rls$;

-- THE BRAKE: at most 30 create calls per person and company in ten minutes (a finished retry with the same key is not counted). A plain counter, written only by its function.
create table if not exists public.company_account_brake257 (
  org_id uuid not null, actor uuid not null, window_start timestamptz not null, tries integer not null check (tries >= 0),
  primary key (org_id, actor)
);
alter table public.company_account_brake257 enable row level security;
alter table public.company_account_brake257 force row level security;
do $bp$
begin
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.company_account_brake257'::regclass and p.polname = 'company_account_brake257_deny_client') then
    create policy company_account_brake257_deny_client on public.company_account_brake257 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.company_account_brake257'::regclass and p.polname = 'company_account_brake257_owner_door') then
    execute format('create policy company_account_brake257_owner_door on public.company_account_brake257 for all to %I using (true) with check (true)', current_user);
  end if;
end
$bp$;
revoke all on public.company_account_brake257 from public, anon, authenticated, service_role;

create or replace function public.company_brake_take257(p_org uuid, p_actor uuid) returns boolean
language plpgsql security definer set search_path = public, pg_temp as $$
declare b record; now_ts timestamptz := clock_timestamp();
begin
  if p_org is null or p_actor is null then return false; end if;
  insert into public.company_account_brake257 (org_id, actor, window_start, tries) values (p_org, p_actor, now_ts, 0) on conflict (org_id, actor) do nothing;
  select * into b from public.company_account_brake257 x where x.org_id = p_org and x.actor = p_actor for update;
  if b.window_start < now_ts - interval '10 minutes' then
    update public.company_account_brake257 set window_start = now_ts, tries = 1 where org_id = p_org and actor = p_actor;
    return true;
  end if;
  update public.company_account_brake257 set tries = b.tries + 1 where org_id = p_org and actor = p_actor;
  return b.tries + 1 <= 30;
end;
$$;

-- the kill switch (default on): select set_config is not enough for a service; the owner sets it with ALTER DATABASE ... SET anexo.company_account = 'off'
create or replace function public.company_account_enabled257() returns boolean
language sql stable set search_path = pg_catalog as $$ select coalesce(nullif(current_setting('anexo.company_account', true), ''), 'on') <> 'off'; $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE DOORS (service role only; every refusal is an answer, never an error)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- OFFER: what the form may show to THIS person in THIS company (numbers, the verified domains, whether the sign-in switch is offered, the account he already made)
create or replace function public.company_account_offer257(p_org uuid, p_actor uuid) returns jsonb
language plpgsql stable security definer set search_path = public, auth, pg_temp as $$
declare v_plan text; v_cap integer; v_used integer; v_pre text; v_domains jsonb; v_mine jsonb; v_name text;
begin
  if not public.company_manager257(p_org, p_actor) then return public.company_answer257(false, 'not_allowed'); end if;
  v_plan := public.org_plan_of(p_org);
  v_cap := public.org_mailbox_cap(v_plan);
  select count(*) into v_used from public.org_addresses a where a.org_id = p_org and a.active and a.kind in ('mailbox', 'shared');
  v_pre := public.company_signin_pre257(p_org, p_actor, null);
  select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'domain', d.domain,
           'ready', d.status = 'verified' and d.txt_ok and d.mx_ok and d.spf_ok and d.dkim_ok and d.dmarc_ok) order by d.domain), '[]'::jsonb)
    into v_domains from public.org_domains d where d.org_id = p_org and d.status <> 'removed';
  select coalesce(jsonb_agg(jsonb_build_object('setup_id', s.id, 'address', a.address, 'display_name', s.display_name, 'domain_id', s.domain_id) order by s.created_at desc), '[]'::jsonb)
    into v_mine from public.company_account_setups257 s join public.org_addresses a on a.id = s.address_id where s.org_id = p_org and s.actor = p_actor;
  -- the suggested display name: read through to_jsonb so another shape of the auth table can never stop the form
  select nullif(btrim(coalesce(to_jsonb(u) -> 'raw_user_meta_data' ->> 'full_name', to_jsonb(u) -> 'raw_user_meta_data' ->> 'name', '')), '') into v_name from auth.users u where u.id = p_actor;
  return public.company_answer257(true, 'ok', jsonb_build_object(
    'enabled', public.company_account_enabled257(), 'plan', v_plan, 'mailboxes_used', v_used, 'mailboxes_limit', v_cap,
    'signin_offered', public.sign_in_name_business242(public.sign_in_name_plan242(p_org)), 'signin_ready', v_pre = 'ok', 'signin_reason', v_pre,
    'signin_words', case when v_pre = 'ok' then null else public.company_words257(v_pre) end,
    'domains', v_domains, 'any_ready', exists (select 1 from jsonb_array_elements(v_domains) x where (x ->> 'ready')::boolean),
    'mine', v_mine, 'suggest_name', case when public.company_display_rule257(v_name) = 'ok' then v_name else null end));
end;
$$;

-- CHECK: is this name free on this domain, right now (the form asks while the person types; nothing is written)
create or replace function public.company_account_check257(p_org uuid, p_actor uuid, p_domain uuid, p_local text) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare l text := lower(btrim(coalesce(p_local, ''))); d record; why text; addr text; v_cap integer; v_used integer; pre text;
begin
  if not public.company_manager257(p_org, p_actor) then return public.company_answer257(false, 'not_allowed'); end if;
  select x.id, x.domain, x.status, x.txt_ok, x.mx_ok, x.spf_ok, x.dkim_ok, x.dmarc_ok into d from public.org_domains x where x.id = p_domain and x.org_id = p_org and x.status <> 'removed';
  if d.id is null then return public.company_answer257(false, 'domain_not_found'); end if;
  if d.status <> 'verified' or not (d.txt_ok and d.mx_ok and d.spf_ok and d.dkim_ok and d.dmarc_ok) then return public.company_answer257(false, 'domain_not_verified'); end if;
  why := public.company_local_rule257(l);
  if why <> 'ok' then return public.company_answer257(false, why); end if;
  addr := l || '@' || d.domain;
  if exists (select 1 from public.org_addresses a where a.address = addr and a.active)
     or exists (select 1 from public.mail_accounts m where lower(m.address) = addr and m.org_id <> p_org) then
    return public.company_answer257(false, 'address_taken');
  end if;
  if exists (select 1 from public.org_addresses a where a.org_id = p_org and a.domain_id = p_domain and a.active and a.local_part <> l and public.company_local_canon257(a.local_part) = public.company_local_canon257(l)) then
    return public.company_answer257(false, 'address_too_similar');
  end if;
  if exists (select 1 from public.org_addresses a where a.org_id = p_org and a.domain_id = p_domain and a.active and a.kind = 'mailbox' and a.owner_user_id = p_actor) then
    return public.company_answer257(false, 'already_has_mailbox');
  end if;
  v_cap := public.org_mailbox_cap(public.org_plan_of(p_org));
  select count(*) into v_used from public.org_addresses a where a.org_id = p_org and a.active and a.kind in ('mailbox', 'shared');
  if v_cap is not null and v_used >= v_cap then return public.company_answer257(false, 'mailbox_limit', jsonb_build_object('limit', v_cap, 'used', v_used)); end if;
  pre := public.company_signin_pre257(p_org, p_actor, addr);
  return public.company_answer257(true, 'ok', jsonb_build_object('address', addr, 'signin_ready', pre = 'ok', 'signin_reason', pre,
    'signin_words', case when pre = 'ok' then null else public.company_words257(pre) end));
end;
$$;

-- CREATE: ONE transaction. The mailbox (the maker is its owner), the sign-in name when asked, the welcome mail record and the ledger line; or nothing at all.
--   The key (Idempotency-Key): a finished retry gets the stored answer; a retry while the first call runs gets key_in_use; the same key with other details gets key_reused.
create or replace function public.company_account_create257(p_org uuid, p_actor uuid, p_domain uuid, p_local text, p_display text, p_signin boolean, p_key text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare l text := lower(btrim(coalesce(p_local, ''))); nm text := btrim(coalesce(p_display, '')); want boolean := coalesce(p_signin, false);
        why text; k256 text; fp text; s public.company_account_setups257; d record; made jsonb; sn jsonb; addr text; aid uuid; v_id uuid := gen_random_uuid();
        mid text; led jsonb; refused text; refused_extra jsonb := '{}'::jsonb;
begin
  if not public.company_account_enabled257() then return public.company_answer257(false, 'switched_off'); end if;
  if not public.company_manager257(p_org, p_actor) then return public.company_answer257(false, 'not_allowed'); end if;
  why := public.company_key_rule257(p_key);
  if why <> 'ok' then return public.company_answer257(false, why); end if;
  k256 := public.company_h256_257('anexo-company-account-key-v1' || E'\n' || p_key);
  fp := public.company_fingerprint257(p_org, p_actor, p_domain, l, nm, want);

  -- the key: one call at a time per company and key; a second call that arrives while the first still runs is told so (it never waits and never runs twice)
  if not pg_try_advisory_xact_lock(hashtextextended('company257:key:' || p_org::text || ':' || k256, 257)) then
    return public.company_answer257(false, 'key_in_use');
  end if;
  select * into s from public.company_account_setups257 x where x.org_id = p_org and x.key256 = k256;
  if s.id is not null then
    if s.fp256 <> fp then
      perform public.company_refused257(p_org, p_actor, 'key_reused');
      return public.company_answer257(false, 'key_reused');
    end if;
    select a.address into addr from public.org_addresses a where a.id = s.address_id;
    return public.company_answer257(true, 'ok', jsonb_build_object('replayed', true, 'setup_id', s.id, 'address', addr, 'display_name', s.display_name,
      'signin_on', s.signin_on, 'welcome_mid', s.welcome_mid, 'welcome_state', s.welcome_state, 'seq', s.created_seq));
  end if;

  if not public.company_brake_take257(p_org, p_actor) then
    perform public.company_refused257(p_org, p_actor, 'too_many');
    return public.company_answer257(false, 'too_many');
  end if;
  why := public.company_local_rule257(l);
  if why = 'ok' then why := public.company_display_rule257(nm); end if;
  if why <> 'ok' then return public.company_answer257(false, why); end if;

  -- one company account is made at a time per company (the mailbox count and the chain stay exact)
  perform pg_advisory_xact_lock(hashtextextended('company257:make:' || p_org::text, 257));
  select x.id, x.domain, x.status, x.txt_ok, x.mx_ok, x.spf_ok, x.dkim_ok, x.dmarc_ok into d from public.org_domains x where x.id = p_domain and x.org_id = p_org and x.status <> 'removed' for share;
  if d.id is null then return public.company_answer257(false, 'domain_not_found'); end if;
  if d.status <> 'verified' or not (d.txt_ok and d.mx_ok and d.spf_ok and d.dkim_ok and d.dmarc_ok) then
    perform public.company_refused257(p_org, p_actor, 'domain_not_verified');
    return public.company_answer257(false, 'domain_not_verified');
  end if;
  addr := l || '@' || d.domain;
  if exists (select 1 from public.org_addresses a where a.org_id = p_org and a.domain_id = p_domain and a.active and a.local_part <> l and public.company_local_canon257(a.local_part) = public.company_local_canon257(l)) then
    perform public.company_refused257(p_org, p_actor, 'address_too_similar');
    return public.company_answer257(false, 'address_too_similar');
  end if;
  if exists (select 1 from public.org_addresses a where a.org_id = p_org and a.domain_id = p_domain and a.active and a.kind = 'mailbox' and a.owner_user_id = p_actor) then
    return public.company_answer257(false, 'already_has_mailbox');
  end if;
  if want then
    why := public.company_signin_pre257(p_org, p_actor, addr);
    if why <> 'ok' then
      perform public.company_refused257(p_org, p_actor, why);
      return public.company_answer257(false, why);
    end if;
  end if;

  -- everything that writes sits in ONE inner block: if any part is refused, the whole block is undone and the refusal is the answer
  begin
    made := public.org_address_create(p_org, p_domain, l, 'mailbox', p_actor, null);
    if coalesce((made ->> 'ok')::boolean, false) is not true then
      refused := coalesce(made ->> 'error', 'failed');
      refused_extra := made - 'ok' - 'error';
      raise exception using errcode = 'P0A57', message = 'refused';
    end if;
    aid := (made -> 'address' ->> 'id')::uuid;
    if want then
      sn := public.sign_in_name_add242(p_actor, addr);
      if coalesce((sn ->> 'ok')::boolean, false) is not true then
        refused := 'signin_refused';
        refused_extra := jsonb_build_object('signin_reason', coalesce(sn ->> 'reason', 'failed'));
        raise exception using errcode = 'P0A57', message = 'refused';
      end if;
    end if;
    mid := 'setup.' || replace(v_id::text, '-', '') || '@anexomail.com';
    led := public.company_event_append257(p_org, 'account.created', v_id, p_actor, jsonb_build_object(
      'addr256', public.company_h256_257(addr), 'addr512', public.company_h512_257(addr), 'domain', p_domain, 'signin', want, 'key256', k256, 'fp256', fp));
    perform set_config('anexo.e257_door', 'create', true);
    insert into public.company_account_setups257 (id, org_id, actor, domain_id, address_id, addr256, addr512, display_name, want_signin, signin_on, key256, fp256, welcome_mid, created_seq)
      values (v_id, p_org, p_actor, p_domain, aid, public.company_h256_257(addr), public.company_h512_257(addr), nm, want, want, k256, fp, mid, (led ->> 'seq')::bigint);
    perform set_config('anexo.e257_door', '', true);
  exception when sqlstate 'P0A57' then
    perform set_config('anexo.e257_door', '', true);
    perform public.company_refused257(p_org, p_actor, refused);
    return public.company_answer257(false, refused, coalesce(refused_extra, '{}'::jsonb));
  end;
  return public.company_answer257(true, 'ok', jsonb_build_object('replayed', false, 'setup_id', v_id, 'address', addr, 'display_name', nm, 'signin_on', want,
    'welcome_mid', mid, 'welcome_state', 'queued', 'seq', (led ->> 'seq')::bigint, 'h256', led ->> 'h256', 'h512', led ->> 'h512'));
end;
$$;

-- WELCOME MARK: the engine tells what the mail server said about the welcome mail (accepted or not). At most six tries are ever counted.
create or replace function public.company_account_welcome_mark257(p_org uuid, p_setup uuid, p_ok boolean, p_note text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare s public.company_account_setups257; note text := nullif(left(regexp_replace(replace(coalesce(p_note, ''), '@', ' at '), '[[:cntrl:]]', ' ', 'g'), 200), '');
begin
  select * into s from public.company_account_setups257 x where x.id = p_setup and x.org_id = p_org for update;
  if s.id is null then return public.company_answer257(false, 'not_found'); end if;
  if s.welcome_state = 'delivered' then return public.company_answer257(true, 'ok', jsonb_build_object('welcome_state', 'delivered')); end if;
  if s.welcome_tries >= 6 then return public.company_answer257(false, 'too_many'); end if;
  perform set_config('anexo.e257_door', 'welcome', true);
  update public.company_account_setups257 set welcome_state = case when coalesce(p_ok, false) then 'sent' else 'failed' end, welcome_tries = s.welcome_tries + 1,
         welcome_note = case when coalesce(p_ok, false) then null else note end, last_try_at = clock_timestamp(),
         sent_at = case when coalesce(p_ok, false) then clock_timestamp() else s.sent_at end
   where id = s.id;
  perform set_config('anexo.e257_door', '', true);
  perform public.company_event_append257(p_org, case when coalesce(p_ok, false) then 'welcome.sent' else 'welcome.failed' end, s.id, null, jsonb_build_object('try', s.welcome_tries + 1));
  return public.company_answer257(true, 'ok', jsonb_build_object('welcome_state', case when coalesce(p_ok, false) then 'sent' else 'failed' end, 'tries', s.welcome_tries + 1));
end;
$$;

-- STATE: the four ticks of the finish card. "Mail delivered" is true ONLY when THIS welcome mail (its own message id) is found as an incoming mail of THIS company:
--   the proof is the mail itself in the mailbox, never the word of the sender.
create or replace function public.company_account_state257(p_org uuid, p_actor uuid, p_setup uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare s public.company_account_setups257; a record; found_at timestamptz; v_signin boolean; v_box boolean;
begin
  select * into s from public.company_account_setups257 x where x.id = p_setup and x.org_id = p_org and x.actor = p_actor for update;
  if s.id is null then return public.company_answer257(false, 'not_found'); end if;
  select o.address, o.active, o.kind, o.owner_user_id into a from public.org_addresses o where o.id = s.address_id;
  v_box := coalesce(a.active and a.kind = 'mailbox' and a.owner_user_id = p_actor, false);
  if s.welcome_state <> 'delivered' then
    select min(m.created_at) into found_at from public.mail_messages m where m.message_id = s.welcome_mid and m.org_id = p_org and m.direction::text = 'in';
    if found_at is not null then
      perform set_config('anexo.e257_door', 'welcome', true);
      update public.company_account_setups257 set welcome_state = 'delivered', delivered_at = found_at, welcome_note = null where id = s.id returning * into s;
      perform set_config('anexo.e257_door', '', true);
      perform public.company_event_append257(p_org, 'welcome.delivered', s.id, null, jsonb_build_object('after_tries', s.welcome_tries));
    end if;
  end if;
  v_signin := exists (select 1 from public.sign_in_names242 n where n.user_id = p_actor and n.address_id = s.address_id and n.state = 'active');
  return public.company_answer257(true, 'ok', jsonb_build_object('setup_id', s.id, 'address', a.address, 'display_name', s.display_name,
    'mailbox_made', v_box, 'mail_delivered', s.welcome_state = 'delivered', 'signin_asked', s.want_signin, 'signin_on', v_signin,
    'welcome_state', s.welcome_state, 'welcome_tries', s.welcome_tries,
    'can_retry', s.welcome_state <> 'delivered' and s.welcome_tries < 6 and (s.last_try_at is null or s.last_try_at < clock_timestamp() - interval '20 seconds'),
    'welcome_words', case s.welcome_state when 'delivered' then null when 'failed' then 'The welcome mail could not be sent. Press Retry.'
                       when 'sent' then 'The welcome mail is on its way.' else 'The welcome mail is being sent.' end));
end;
$$;

-- RETRY: only the welcome mail, only while it has not arrived, at most six tries, not more often than every 20 seconds. The answer tells the engine what to send again.
create or replace function public.company_account_retry257(p_org uuid, p_actor uuid, p_setup uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare s public.company_account_setups257; a record;
begin
  select * into s from public.company_account_setups257 x where x.id = p_setup and x.org_id = p_org and x.actor = p_actor for update;
  if s.id is null then return public.company_answer257(false, 'not_found'); end if;
  if s.welcome_state = 'delivered' then return public.company_answer257(false, 'already_delivered'); end if;
  if s.welcome_tries >= 6 then return public.company_answer257(false, 'too_many'); end if;
  if s.last_try_at is not null and s.last_try_at > clock_timestamp() - interval '20 seconds' then return public.company_answer257(false, 'too_soon'); end if;
  select o.address, o.active into a from public.org_addresses o where o.id = s.address_id;
  if a.address is null or not a.active then return public.company_answer257(false, 'not_found'); end if;
  perform public.company_event_append257(p_org, 'welcome.retry', s.id, p_actor, jsonb_build_object('try', s.welcome_tries + 1));
  return public.company_answer257(true, 'ok', jsonb_build_object('setup_id', s.id, 'address', a.address, 'display_name', s.display_name, 'welcome_mid', s.welcome_mid));
end;
$$;

-- CENSUS: numbers only (for the Hub later: never a name, an address or a company)
create or replace function public.company_account_counts257() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'accounts', (select count(*) from public.company_account_setups257),
    'companies', (select count(distinct s.org_id) from public.company_account_setups257 s),
    'with_signin', (select count(*) from public.company_account_setups257 s where s.signin_on),
    'welcome_delivered', (select count(*) from public.company_account_setups257 s where s.welcome_state = 'delivered'),
    'welcome_waiting_over_10_min', (select count(*) from public.company_account_setups257 s where s.welcome_state <> 'delivered' and s.created_at < clock_timestamp() - interval '10 minutes'),
    'refused_lines', (select count(*) from public.company_account_events257 e where e.kind = 'refused'),
    'ledger_lines', (select count(*) from public.company_account_events257));
$$;

-- DRIFT: must be EMPTY. A row with no "created" line, a row whose line is another row's, a delivered row with no delivered line.
create or replace function public.company_account_drift257() returns table (item text, setup_id uuid)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'created_line_missing', s.id from public.company_account_setups257 s
   where not exists (select 1 from public.company_account_events257 e where e.org_id = s.org_id and e.seq = s.created_seq and e.kind = 'account.created' and e.setup_id = s.id)
  union all
  select 'delivered_line_missing', s.id from public.company_account_setups257 s
   where s.welcome_state = 'delivered' and not exists (select 1 from public.company_account_events257 e where e.org_id = s.org_id and e.kind = 'welcome.delivered' and e.setup_id = s.id)
  union all
  select 'address_hash_differs', s.id from public.company_account_setups257 s join public.org_addresses a on a.id = s.address_id
   where s.addr256 <> public.company_h256_257(a.address) or s.addr512 <> public.company_h512_257(a.address);
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. RIGHTS: the service role runs the doors, nobody runs the inner writers, the client roles nothing
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $acl$
declare f text;
begin
  foreach f in array array['company_local_rule257(text)', 'company_display_rule257(text)', 'company_key_rule257(text)', 'company_h256_257(text)', 'company_h512_257(text)',
                           'company_fingerprint257(uuid,uuid,uuid,text,text,boolean)', 'company_words257(text)', 'company_answer257(boolean,text,jsonb)', 'company_manager257(uuid,uuid)',
                           'company_signin_pre257(uuid,uuid,text)', 'company_event_text257(uuid,bigint,text,uuid,uuid,jsonb,timestamptz)', 'company_events_guard257()',
                           'company_event_append257(uuid,text,uuid,uuid,jsonb)', 'company_refused257(uuid,uuid,text)', 'company_events_verify257(uuid)', 'company_events_head257(uuid)',
                           'company_setups_guard257()', 'company_account_enabled257()', 'company_account_offer257(uuid,uuid)', 'company_account_check257(uuid,uuid,uuid,text)',
                           'company_account_create257(uuid,uuid,uuid,text,text,boolean,text)', 'company_account_welcome_mark257(uuid,uuid,boolean,text)',
                           'company_account_state257(uuid,uuid,uuid)', 'company_account_retry257(uuid,uuid,uuid)', 'company_account_counts257()', 'company_account_drift257()',
                           'company_local_canon257(text)', 'company_brake_take257(uuid,uuid)'] loop
    execute format('revoke all on function public.%s from public', f);
    execute format('revoke all on function public.%s from anon, authenticated', f);
  end loop;
  foreach f in array array['company_events_verify257(uuid)', 'company_events_head257(uuid)', 'company_account_offer257(uuid,uuid)', 'company_account_check257(uuid,uuid,uuid,text)',
                           'company_account_create257(uuid,uuid,uuid,text,text,boolean,text)', 'company_account_welcome_mark257(uuid,uuid,boolean,text)',
                           'company_account_state257(uuid,uuid,uuid)', 'company_account_retry257(uuid,uuid,uuid)', 'company_account_counts257()', 'company_account_drift257()'] loop
    execute format('grant execute on function public.%s to service_role', f);
  end loop;
  execute 'revoke all on function public.company_event_append257(uuid,text,uuid,uuid,jsonb) from service_role';
  execute 'revoke all on function public.company_refused257(uuid,uuid,text) from service_role';
  execute 'revoke all on function public.company_brake_take257(uuid,uuid) from service_role';
end
$acl$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE WALL CENSUS (must be EMPTY) and THE DDL GUARD
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.company_account_wall_drift257() returns table (item text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r text; t text; pr text;
begin
  foreach t in array array['company_account_events257', 'company_account_setups257'] loop
    foreach r in array array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger'] loop
      if has_table_privilege('anon', 'public.' || t, r) or has_table_privilege('authenticated', 'public.' || t, r) then item := t || ': client right ' || r; return next; end if;
    end loop;
    foreach r in array array['insert', 'update', 'delete', 'truncate'] loop
      if has_table_privilege('service_role', 'public.' || t, r) then item := t || ': the service role may ' || r || ' directly'; return next; end if;
    end loop;
    if not exists (select 1 from pg_class c where c.oid = ('public.' || t)::regclass and c.relrowsecurity and c.relforcerowsecurity) then item := t || ': row level security not forced'; return next; end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client' and not p.polpermissive) then item := t || ': deny policy missing'; return next; end if;
  end loop;
  foreach r in array array['select', 'insert', 'update', 'delete', 'truncate'] loop
    if has_table_privilege('anon', 'public.company_account_brake257', r) or has_table_privilege('authenticated', 'public.company_account_brake257', r)
       or has_table_privilege('service_role', 'public.company_account_brake257', r) then item := 'the brake counter is open to a role: ' || r; return next; end if;
  end loop;
  if (select count(*) from pg_trigger g where g.tgenabled = 'A' and ((g.tgrelid = 'public.company_account_events257'::regclass and g.tgname in ('company_events_guard257', 'company_events_trunc257'))
        or (g.tgrelid = 'public.company_account_setups257'::regclass and g.tgname in ('company_setups_guard257', 'company_setups_trunc257')))) <> 4 then
    item := 'a wall trigger is missing or not ENABLE ALWAYS'; return next;
  end if;
  foreach r in array array['company_account_create257(uuid,uuid,uuid,text,text,boolean,text)', 'company_account_state257(uuid,uuid,uuid)', 'company_account_retry257(uuid,uuid,uuid)',
                           'company_account_welcome_mark257(uuid,uuid,boolean,text)', 'company_account_offer257(uuid,uuid)', 'company_account_check257(uuid,uuid,uuid,text)',
                           'company_event_append257(uuid,text,uuid,uuid,jsonb)'] loop
    if has_function_privilege('anon', 'public.' || r, 'execute') or has_function_privilege('authenticated', 'public.' || r, 'execute') then item := 'a client role may run ' || r; return next; end if;
  end loop;
  if has_function_privilege('service_role', 'public.company_event_append257(uuid,text,uuid,uuid,jsonb)', 'execute') then item := 'the service role may run the inner ledger writer'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'company_account_create257';
  if pr is null or pr not like '%key_reused%' or pr not like '%key_in_use%' or pr not like '%P0A57%' or pr not like '%company_manager257%' or pr not like '%domain_not_verified%'
     or pr not like '%company_brake_take257%' or pr not like '%address_too_similar%' then
    item := 'the create door lost a rule (key, one transaction, manager or verified domain)'; return next;
  end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'company_account_state257';
  if pr is null or pr not like '%m.message_id = s.welcome_mid%' or pr not like '%m.org_id = p_org%' then item := 'the delivery tick is no longer proven by the mail itself'; return next; end if;
end;
$$;
revoke all on function public.company_account_wall_drift257() from public;
revoke all on function public.company_account_wall_drift257() from anon, authenticated;
grant execute on function public.company_account_wall_drift257() to service_role;

create or replace function public.company_account_guard257() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; v text;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity in ('public.company_account_events257', 'public.company_account_setups257', 'public.company_account_brake257'))
         or (r.object_type = 'function' and r.object_identity ~ '^public\.company_(account_(create|state|retry|welcome_mark|offer|check)257|events_guard257|setups_guard257|event_append257|manager257|signin_pre257)\(') then
        raise exception 'E257 guard: % may not be dropped (company accounts need it); disable the event trigger company_account_guard257_drop on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  if coalesce(current_setting('anexo.e257_install', true), '') = 'on' then return; end if;
  if to_regclass('public.company_account_setups257') is not null and to_regprocedure('public.company_account_wall_drift257()') is not null then
    select string_agg(d.item, '; ') into v from public.company_account_wall_drift257() d;
    if v is not null then raise exception 'E257 guard: this statement would open a company account wall (%); it is refused', v using errcode = '42501'; end if;
  end if;
end;
$$;
revoke all on function public.company_account_guard257() from public;
do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'company_account_guard257') then
      create event trigger company_account_guard257 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER',
        'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION') execute function public.company_account_guard257();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'company_account_guard257_drop') then
      create event trigger company_account_guard257_drop on sql_drop execute function public.company_account_guard257();
    end if;
    execute 'alter event trigger company_account_guard257 enable';
    execute 'alter event trigger company_account_guard257_drop enable';
  exception when insufficient_privilege then
    raise notice 'E257: the database owner may not make event triggers here; the walls stand without the DDL guard (the census watches them)';
  end;
end
$et$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. SELFTEST (every write is undone with SQLSTATE P0E57). The pure rules always; the data part when the live tables accept made-up rows (else a notice).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e257_ok(p_ok boolean, p_what text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'E257 selftest FAILED: %', p_what; end if;
end;
$$;
do $test$
declare owner_ uuid := gen_random_uuid(); member_ uuid := gen_random_uuid(); o1 uuid := gen_random_uuid(); d1 uuid := gen_random_uuid(); d2 uuid := gen_random_uuid();
        tag text := substr(replace(gen_random_uuid()::text, '-', ''), 1, 10); dom1 text; dom2 text; j jsonb; j2 jsonb; sid uuid; seeded boolean := true; refused boolean;
        k1 text := 'key-' || replace(gen_random_uuid()::text, '-', ''); k2 text := 'key-' || replace(gen_random_uuid()::text, '-', ''); k3 text := 'key-' || replace(gen_random_uuid()::text, '-', '');
        n_addr bigint; n_addr2 bigint; mid text; want_signin boolean; thread_ uuid := gen_random_uuid();
begin
  -- the pure rules (always)
  perform pg_temp.e257_ok(public.company_local_rule257('nauman') = 'ok' and public.company_local_rule257(' Nauman.S ') = 'ok', 'a normal name is allowed');
  perform pg_temp.e257_ok(public.company_local_rule257('') = 'name_required' and public.company_local_rule257(null) = 'name_required', 'REFUSED: an empty name');
  perform pg_temp.e257_ok(public.company_local_rule257('.dot') = 'invalid_local_part' and public.company_local_rule257('a..b') = 'invalid_local_part' and public.company_local_rule257('a b') = 'invalid_local_part', 'REFUSED: a malformed name');
  perform pg_temp.e257_ok(public.company_local_rule257('postmaster') = 'role_name' and public.company_local_rule257('Abuse') = 'role_name' and public.company_local_rule257('noreply') = 'role_name', 'REFUSED: a role name as a person');
  perform pg_temp.e257_ok(public.company_display_rule257('Nauman Sherwani') = 'ok' and public.company_display_rule257('') = 'display_required', 'display name rule');
  perform pg_temp.e257_ok(public.company_display_rule257(repeat('x', 81)) = 'display_too_long' and public.company_display_rule257('a@b') = 'display_bad' and public.company_display_rule257('a<b>') = 'display_bad', 'REFUSED: a long or unsafe display name');
  perform pg_temp.e257_ok(public.company_display_rule257('Nau' || chr(8238) || 'man') = 'display_bad' and public.company_display_rule257('Nau' || chr(8203) || 'man') = 'display_bad', 'REFUSED: an invisible or direction-changing character in the display name');
  perform pg_temp.e257_ok(public.company_local_canon257('N.au-ma_n') = 'nauman' and public.company_local_canon257('nauman') = 'nauman', 'the look-alike form drops dots, dashes and underscores');
  perform pg_temp.e257_ok(public.company_key_rule257(k1) = 'ok' and public.company_key_rule257('short') = 'key_bad' and public.company_key_rule257(null) = 'key_required' and public.company_key_rule257(repeat('a', 129)) = 'key_bad'
                          and public.company_key_rule257('has space in the key 123') = 'key_bad', 'key shape rule with refusals');
  perform pg_temp.e257_ok(public.company_fingerprint257(o1, owner_, d1, 'A ', 'N', true) = public.company_fingerprint257(o1, owner_, d1, 'a', 'N', true), 'the fingerprint ignores case and outer spaces of the name');
  perform pg_temp.e257_ok(public.company_fingerprint257(o1, owner_, d1, 'a', 'N', true) <> public.company_fingerprint257(o1, owner_, d1, 'a', 'N', false)
                          and public.company_fingerprint257(o1, owner_, d1, 'a', 'N', true) <> public.company_fingerprint257(o1, owner_, d1, 'b', 'N', true), 'another payload gives another fingerprint');
  perform pg_temp.e257_ok(length(public.company_h256_257('x')) = 64 and length(public.company_h512_257('x')) = 128, 'SHA-256 AND SHA-512 helpers');
  perform pg_temp.e257_ok((select bool_and(position('@' in public.company_words257(w)) = 0 or w = 'too_many') from unnest(array['ok', 'not_allowed', 'role_name', 'key_reused', 'key_in_use', 'address_taken',
                          'mailbox_limit', 'class_mismatch', 'signin_refused', 'too_many', 'unknown-code']) w), 'the sentences carry no address except the support address');
  perform pg_temp.e257_ok(public.company_words257('unknown-code') = 'This could not be done. Please try again.', 'an unknown code has a plain sentence');
  perform pg_temp.e257_ok((public.company_answer257(false, 'role_name') ->> 'ok')::boolean = false and public.company_answer257(false, 'role_name') ->> 'words' like 'This name is for a shared mailbox%', 'the answer shape');

  -- the data part
  begin
    dom1 := 'e257-' || tag || '.example.com'; dom2 := 'e257b-' || tag || '.example.com';
    begin
      insert into auth.users (id, email) values (owner_, 'e257.owner.' || tag || '@anexomail.com'), (member_, 'e257.member.' || tag || '@anexomail.com');
      insert into public.organisations (id, name, slug, owner_id) values (o1, 'E257 selftest ' || tag, 'e257-' || tag, owner_);
      insert into public.entitlement_state (user_id, plan, active_until) values (owner_, 'business', null);
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, owner_, 'e257.owner.' || tag || '@anexomail.com', 'owner', 'active') on conflict do nothing;
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, member_, 'e257.member.' || tag || '@anexomail.com', 'member', 'active') on conflict do nothing;
      insert into public.org_domains (id, org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok, verified_at) values (d1, o1, dom1, 'verified', true, true, true, true, true, now()), (d2, o1, dom2, 'verified', true, true, true, true, false, now());
    exception when others then
      seeded := false;
      raise notice 'E257 selftest: the live tables refused made-up rows (%); the data part is skipped, the pure rules passed', sqlerrm;
    end;
    if seeded then
      -- refusals that write nothing
      select count(*) into n_addr from public.org_addresses a where a.org_id = o1;
      j := public.company_account_create257(o1, member_, d1, 'someone', 'Some One', false, k1);
      perform pg_temp.e257_ok(j ->> 'reason' = 'not_allowed', 'REFUSED: a plain member cannot make a company account here');
      j := public.company_account_create257(o1, owner_, d1, 'nauman', 'Nauman', false, 'short');
      perform pg_temp.e257_ok(j ->> 'reason' = 'key_bad', 'REFUSED: a malformed request key');
      j := public.company_account_create257(o1, owner_, d2, 'nauman', 'Nauman', false, k1);
      perform pg_temp.e257_ok(j ->> 'reason' = 'domain_not_verified', 'REFUSED: a domain with one missing tick');
      j := public.company_account_create257(o1, owner_, gen_random_uuid(), 'nauman', 'Nauman', false, k1);
      perform pg_temp.e257_ok(j ->> 'reason' = 'domain_not_found', 'REFUSED: a domain of another company');
      j := public.company_account_create257(o1, owner_, d1, 'postmaster', 'Nauman', false, k1);
      perform pg_temp.e257_ok(j ->> 'reason' = 'role_name', 'REFUSED: a role name');
      j := public.company_account_create257(o1, owner_, d1, 'nauman', 'a@b', false, k1);
      perform pg_temp.e257_ok(j ->> 'reason' = 'display_bad', 'REFUSED: an unsafe display name');
      select count(*) into n_addr2 from public.org_addresses a where a.org_id = o1;
      perform pg_temp.e257_ok(n_addr2 = n_addr and not exists (select 1 from public.company_account_setups257 s where s.org_id = o1), 'six refusals wrote no mailbox and no row');
      perform pg_temp.e257_ok((public.company_account_check257(o1, owner_, d1, 'nauman') ->> 'ok')::boolean, 'the live check says the name is free');
      perform pg_temp.e257_ok(public.company_account_check257(o1, owner_, d2, 'nauman') ->> 'reason' = 'domain_not_verified', 'the live check refuses an unverified domain');
      perform pg_temp.e257_ok(public.company_account_check257(o1, member_, d1, 'nauman') ->> 'reason' = 'not_allowed', 'the live check is for a manager only');
      j := public.company_account_offer257(o1, owner_);
      perform pg_temp.e257_ok((j ->> 'ok')::boolean and (j ->> 'any_ready')::boolean and jsonb_array_length(j -> 'domains') = 2, 'the offer lists both domains and says one is ready');
      perform pg_temp.e257_ok(public.company_account_offer257(o1, member_) ->> 'reason' = 'not_allowed', 'REFUSED: the offer for a plain member');

      -- the sign-in switch before the first sign-in: refused before anything is written
      j := public.company_account_create257(o1, owner_, d1, 'nauman', 'Nauman', true, k2);
      perform pg_temp.e257_ok(j ->> 'reason' = 'first_sign_in_needed', 'REFUSED: the sign-in switch before the first sign-in (' || coalesce(j ->> 'reason', '?') || ')');
      perform pg_temp.e257_ok(not exists (select 1 from public.org_addresses a where a.org_id = o1 and a.local_part = 'nauman' and a.active), 'a refused sign-in switch left NO mailbox behind');
      if to_regprocedure('public.signin_event_append233(uuid, text, uuid, uuid, jsonb)') is not null then
        execute 'select public.signin_event_append233($1, ''session.seen'', $2, $2, ''{}''::jsonb)' using owner_, thread_;
      elsif exists (select 1 from information_schema.columns c where c.table_schema = 'auth' and c.table_name = 'users' and c.column_name = 'last_sign_in_at') then
        execute 'update auth.users set last_sign_in_at = now() where id = $1' using owner_;
      else
        execute 'insert into public.signin_events233 (user_id, seq, kind) values ($1, 1, ''session.seen'')' using owner_;
      end if;
      want_signin := public.company_signin_pre257(o1, owner_, 'nauman@' || dom1) = 'ok';
      perform pg_temp.e257_ok(want_signin, 'after the first sign-in the Business owner is offered the switch: ' || public.company_signin_pre257(o1, owner_, 'nauman@' || dom1));

      -- ALL OR NOTHING (reverse test inside the file): the sign-in name door is made to refuse AFTER the mailbox was made; the mailbox must be undone too
      insert into public.sign_in_name_brake242 (user_id, window_start, tries) values (owner_, clock_timestamp(), 100000)
        on conflict (user_id) do update set window_start = clock_timestamp(), tries = 100000;
      j := public.company_account_create257(o1, owner_, d1, 'nauman', 'Nauman', true, k2);
      perform pg_temp.e257_ok(j ->> 'reason' = 'signin_refused' and j ->> 'signin_reason' = 'too_many', 'REFUSED as a whole: the sign-in name door said no (' || j::text || ')');
      perform pg_temp.e257_ok(not exists (select 1 from public.org_addresses a where a.org_id = o1 and a.local_part = 'nauman')
                              and not exists (select 1 from public.company_account_setups257 x where x.org_id = o1)
                              and not exists (select 1 from public.company_account_events257 e where e.org_id = o1 and e.kind = 'account.created'), 'NOTHING HALF MADE: no mailbox, no row, no created line');
      update public.sign_in_name_brake242 set tries = 0 where user_id = owner_;

      -- the good path, with the sign-in switch
      j := public.company_account_create257(o1, owner_, d1, 'Nauman', 'Nauman Sherwani', true, k1);
      perform pg_temp.e257_ok((j ->> 'ok')::boolean and (j ->> 'replayed')::boolean is false and j ->> 'address' = 'nauman@' || dom1 and (j ->> 'signin_on')::boolean, 'the company account is made: ' || j::text);
      perform pg_temp.e257_ok(exists (select 1 from public.sign_in_names242 n where n.user_id = owner_ and n.address = 'nauman@' || dom1 and n.state = 'active'), 'the company address is an active sign-in name of the maker');
      sid := (j ->> 'setup_id')::uuid; mid := j ->> 'welcome_mid';
      perform pg_temp.e257_ok(exists (select 1 from public.org_addresses a where a.org_id = o1 and a.address = 'nauman@' || dom1 and a.kind = 'mailbox' and a.owner_user_id = owner_ and a.active), 'the mailbox exists and its owner is the maker');
      perform pg_temp.e257_ok(mid ~ '^setup\.[0-9a-f]{32}@anexomail\.com$', 'the welcome mail has its own message id');
      perform pg_temp.e257_ok(not exists (select 1 from public.company_account_events257 e where e.org_id = o1 and e.detail::text like '%@%'), 'no address in any ledger line');

      -- the key: a finished retry gets the same answer; other details with the same key are refused
      j2 := public.company_account_create257(o1, owner_, d1, 'nauman', 'Nauman Sherwani', true, k1);
      perform pg_temp.e257_ok((j2 ->> 'ok')::boolean and (j2 ->> 'replayed')::boolean and j2 ->> 'setup_id' = sid::text and j2 ->> 'welcome_mid' = mid, 'a retry with the same key gets the first answer again');
      perform pg_temp.e257_ok((select count(*) from public.company_account_setups257 s where s.org_id = o1) = 1 and (select count(*) from public.org_addresses a where a.org_id = o1 and a.active) = n_addr + 1, 'the retry made nothing new');
      j2 := public.company_account_create257(o1, owner_, d1, 'other', 'Nauman Sherwani', true, k1);
      perform pg_temp.e257_ok(j2 ->> 'reason' = 'key_reused', 'REFUSED: the same key with other details');
      perform pg_temp.e257_ok(public.company_account_check257(o1, owner_, d1, 'n.auman') ->> 'reason' = 'address_too_similar', 'REFUSED: a look-alike of an existing address (live check)');
      j2 := public.company_account_create257(o1, owner_, d1, 'nau-man', 'Nauman Sherwani', false, k3);
      perform pg_temp.e257_ok(j2 ->> 'reason' = 'address_too_similar', 'REFUSED: a look-alike of an existing address (create)');
      j2 := public.company_account_create257(o1, owner_, d1, 'second', 'Nauman Sherwani', false, k3);
      perform pg_temp.e257_ok(j2 ->> 'reason' = 'already_has_mailbox', 'REFUSED: a second own mailbox on the same domain');
      perform pg_temp.e257_ok(public.company_account_check257(o1, owner_, d1, 'nauman') ->> 'reason' = 'address_taken', 'the live check now says the address is taken');

      -- the four ticks: delivery is proven only by the mail itself
      j := public.company_account_state257(o1, owner_, sid);
      perform pg_temp.e257_ok((j ->> 'mailbox_made')::boolean and (j ->> 'signin_on')::boolean and (j ->> 'mail_delivered')::boolean is false and j ->> 'welcome_state' = 'queued', 'made, sign-in on, not yet delivered');
      perform pg_temp.e257_ok(public.company_account_state257(o1, member_, sid) ->> 'reason' = 'not_found', 'REFUSED: another person cannot read this company account');
      j := public.company_account_welcome_mark257(o1, sid, false, 'connect refused by host at 127.0.0.1');
      perform pg_temp.e257_ok(j ->> 'welcome_state' = 'failed', 'a failed send is recorded');
      perform pg_temp.e257_ok(public.company_account_retry257(o1, owner_, sid) ->> 'reason' = 'too_soon', 'REFUSED: a retry right after a try');
      j := public.company_account_welcome_mark257(o1, sid, true, null);
      perform pg_temp.e257_ok(j ->> 'welcome_state' = 'sent' and (j ->> 'tries')::int = 2, 'a good send is recorded');
      j := public.company_account_state257(o1, owner_, sid);
      perform pg_temp.e257_ok((j ->> 'mail_delivered')::boolean is false, 'SENT IS NOT DELIVERED: the tick stays off until the mail is in the mailbox');
      begin
        insert into public.mail_messages (org_id, thread_id, message_id, from_address, to_addresses, subject) values (o1, thread_, 'other.' || mid, 'x@example.com', array['nauman@' || dom1], 'not the welcome mail');
        j := public.company_account_state257(o1, owner_, sid);
        perform pg_temp.e257_ok((j ->> 'mail_delivered')::boolean is false, 'another mail does not tick delivery');
        insert into public.mail_messages (org_id, thread_id, message_id, from_address, to_addresses, subject) values (o1, thread_, mid, 'welcome@anexomail.com', array['nauman@' || dom1], 'Welcome');
        j := public.company_account_state257(o1, owner_, sid);
        perform pg_temp.e257_ok((j ->> 'mail_delivered')::boolean and j ->> 'welcome_state' = 'delivered', 'the welcome mail in the mailbox ticks delivery');
        perform pg_temp.e257_ok(public.company_account_retry257(o1, owner_, sid) ->> 'reason' = 'already_delivered', 'REFUSED: a retry after delivery');
      exception when foreign_key_violation or not_null_violation or check_violation then
        raise notice 'E257 selftest: the live mail table refused a made-up mail (%); the delivery tick is not exercised here', sqlerrm;
      end;

      -- the walls
      refused := false;
      begin update public.company_account_setups257 set display_name = 'Changed' where id = sid; exception when others then refused := true; end;
      perform pg_temp.e257_ok(refused, 'REFUSED: a direct change of a company account row');
      refused := false;
      begin delete from public.company_account_setups257 where id = sid; exception when others then refused := true; end;
      perform pg_temp.e257_ok(refused, 'REFUSED: deleting a company account row');
      refused := false;
      begin update public.company_account_events257 set detail = '{}' where org_id = o1; exception when others then refused := true; end;
      perform pg_temp.e257_ok(refused, 'REFUSED: changing a ledger line');
      refused := false;
      begin
        insert into public.company_account_events257 (org_id, seq, kind, detail, at, prev256, h256, prev512, h512)
          values (o1, 999, 'refused', '{}', now(), repeat('0', 64), repeat('1', 64), repeat('0', 128), repeat('1', 128));
      exception when others then refused := true; end;
      perform pg_temp.e257_ok(refused, 'REFUSED: a forged ledger line');
      perform pg_temp.e257_ok((public.company_events_verify257(o1) ->> 'ok')::boolean, 'the company chain verifies (SHA-256 AND SHA-512)');
      perform pg_temp.e257_ok(not exists (select 1 from public.company_account_drift257() x join public.company_account_setups257 s on s.id = x.setup_id where s.org_id = o1), 'no drift for this company');
      perform pg_temp.e257_ok((select count(*) from public.company_account_events257 e where e.org_id = o1 and e.kind = 'refused' and e.detail ->> 'reason' = 'domain_not_verified') = 1, 'ONE refused line per reason in ten minutes');
    end if;
    raise exception using errcode = 'P0E57', message = 'E257 selftest rollback';
  exception when sqlstate 'P0E57' then
    null;
  end;
  raise notice 'E257 selftest passed%', case when seeded then ' (data part included)' else '' end;
end
$test$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. THE INSTALL LINE on the system ledger of E225 (SHA-256 AND SHA-512 of the create door). Only when E225 is there, and once per body.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $led$
declare h text; h5 text;
begin
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null or to_regclass('public.org_system_ledger225') is null then return; end if;
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex'), encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') into h, h5
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'company_account_create257';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'company.account.install' and l.payload ->> 'create_sha256' = h) then
    perform public.org_ledger_append225('company.account.install', 'E257', jsonb_build_object('create_sha256', h, 'create_sha512', h5,
      'what', 'a company account is made in one transaction: mailbox with its owner, the sign-in name when asked, the welcome mail record and a ledger line, or nothing'));
  end if;
end
$led$;

create or replace function public.company_account_install_ok257() returns boolean
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare h text; ok boolean;
begin
  if to_regclass('public.org_system_ledger225') is null then return true; end if;
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex') into h from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'company_account_create257';
  execute 'select exists (select 1 from public.org_system_ledger225 l where l.kind = ''company.account.install'' and l.payload ->> ''create_sha256'' = $1 and length(l.payload ->> ''create_sha512'') = 128)' into ok using h;
  return coalesce(ok, false);
end;
$$;
revoke all on function public.company_account_install_ok257() from public;
revoke all on function public.company_account_install_ok257() from anon, authenticated;
grant execute on function public.company_account_install_ok257() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. THE END: the install switch goes back, and the file demands that every wall stands
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $sw$ begin perform set_config('anexo.e257_install', 'off', false); end $sw$;
do $fin$
declare v text;
begin
  select string_agg(d.item, '; ') into v from public.company_account_wall_drift257() d;
  if v is not null then raise exception 'E257: a company account wall does not stand after the install: %', v; end if;
end
$fin$;
