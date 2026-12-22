
-- E262 POST-QUANTUM MAIL LOCK (RFC 9980): MAIL LOCKED WITH THE RECIPIENT'S OWN KEY, A SIGNED RECORD OF EVERY LOCK (awam, ONLY Business Premium and Business Max; 22 Dec 2026)
--   His words 22 Dec 2026 21:04 PKT: "CODES MAIN DALO VAADA AWAM SE KIYA HUWA KHUDA KE BAAD SAB SE IMPORTANT HAI"; on the screen sentence that senders use the key to lock mail:
--   "NAHI JUMALA HATY GA CODES MAIN AYE GA". 21:10: "SQL KO DUNIYA KA ADVANCE LIKHO". 21:33: "N4 ... SHURU KERO DUNIYA KA ITIHAS LIKH RAHAY HO".
-- WHAT IT IS (AW-PQC N4): the engine locks a mail with the recipient's post-quantum key (pqclock_core.rs: one RFC 9980 PKESK per recipient, ML-KEM + X25519 or ML-KEM-1024 + X448,
--   AES-256 key wrap, one SEIPD v2 packet with AES-256-OCB); this file is the database half:
--   PLAN   pqc_lock_plan262 hands the engine the keys of the recipients, each through the E261 search door (pqc_key_fresh261: the log must agree, a revoked key is never handed out),
--          with the life of the answer of the SENDER's package (Premium 120 s, Max 30 s); who is missing a key is named, never guessed.
--   RECORD pqc_lock_record262 asks pqc_key_still261 again for EVERY key, this second, before the locked mail may leave; one changed or revoked key refuses the whole lock (the engine then
--          sends nothing). A lock is ONE line of the company's own lock ledger: recipients only as SHA-256 of the address, the key fingerprints and log lines used, the SHA-256 AND SHA-512
--          of the locked bytes (never of the words), with a SHA-256 AND SHA-512 chain checked by the database itself.
--   MODE   each company chooses off, lock when every recipient has a key, or always lock (refuse to send unlocked). Only the owner or an admin changes it; every change is a ledger line.
--   GATE   (EDITED 22 Dec 2026 22:36 PKT, his word: "agar company mode 'always_lock' (hamesha lock) ho to bina PQC lock wali mail bhejne se foran inkaar ho") section 8b:
--          pqc_lock_send_gate262 is asked by the engine before a mail is stored or sent; pqc_lock_send_wall262 is the SAME rule as a wall on mail_messages and mail_scheduled
--          (ENABLE ALWAYS), so the old road and any direct write are refused too. In the mode always a mail leaves only when its whole body is ONE locked block whose SHA-256 is a
--          lock line of this company for every recipient of the mail; a web (HTML) part or a file is refused, because it would leave unlocked. Every other company and mode: untouched.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E262.sql
-- REVERSE TEST (22 Dec 2026, scratch PostgreSQL 16 copy with E225, E238, E257 to E261): run twice and once as ONE transaction, selftest passed with the data part, CHECK_E262 all true;
--   guard ON refused: a grant to authenticated, a disabled wall, a dropped door, a dropped ledger, a Premium policy mixed with Max, a service-role right on the inner writer;
--   replica mode could not truncate or write past a door; guard OFF + grant + a disabled wall + a record door without the still check made 3 CHECK rows false and running E262 again repaired all 17.
-- SCHEMA-FIRST: E261 as installed (pqc_key_fresh261(text), pqc_key_still261(text,text), pqc_log261 seq, pqc_policy261), E260 (pqc_plan_ok260, pqc_addr256_260, pqc_keys260 fp, state),
--   E257 (company_manager257), E224 (org_role224), E238 (package_seat_plan238), E225 (org_ledger_append225, org_system_ledger225).
-- ADVANCE-RESEARCH: [AW-PQC N4] read 22 Dec 2026 from the IETF draft text of RFC 9980 (github openpgp-pqc, the source of the RFC), own words; what each one became here as CODE:
--   (1) RFC 9980 section on the composite KEM: both KEMs run, the key encryption key is SHA3-256 over both shares, the ECDH ciphertext, the ECDH public key, the algorithm and the domain
--       "OpenPGPCompositeKDFv1"; the session key is wrapped with AES-256 key wrap. HERE: the engine does it (pqclock_core.rs, proven against the official sample messages); this file
--       refuses a lock record that names an algorithm other than 35 or 36.
--   (2) RFC 9980 says implementations MUST NOT use the old packet 9 for these keys, and RFC 9580 makes OCB the AEAD every implementation must have. HERE: the engine writes SEIPD v2
--       with AES-256-OCB only; the record keeps aead 'ocb' and cipher 'aes256' as fixed columns (a constraint, nothing else is accepted).
--   (3) RFC 9580 section 5.13.2: every chunk and the final length carry a tag; a broken tag refuses the message. HERE: the record keeps the size and both hashes of the locked bytes, so
--       a recipient can prove the bytes he got are the bytes that were locked.
--   (4) IETF key transparency (read for E261): a sender must not use a key the log does not show. HERE: plan uses pqc_key_fresh261 only, record uses pqc_key_still261 only.
--   NOT APPLIED, TOLD TO HIM: a sender signature inside the locked mail (needs the sender's own secret key, which never reaches our server; it comes with N2, the key made on the device).
-- E-SERIES-READ: E261 (search and still doors, two package policies), E260 (the directory, plan rule), E258 (signed head store), E257 (company manager), E249 (RFC 9162 tree, used by
--   E261), E225 (system ledger), E224 (org roles).
-- RULE 52: S = SHA-256 AND SHA-512 chain per company, the keys checked live this second, every answer on the signed engine road (Ed25519 AND ML-DSA-65); M = not applicable;
--   L = append-only ledger, forced row level security, ENABLE ALWAYS walls, wall census, DDL guard, selftest with refusals, run twice, reverse test.
-- PREMIUM AND MAX ARE NEVER MIXED: each package has its OWN lock policy function; one router picks by the package of the company and refuses every other package.

do $pre$
begin
  if to_regprocedure('public.pqc_key_fresh261(text)') is null or to_regprocedure('public.pqc_key_still261(text,text)') is null or to_regclass('public.pqc_log261') is null then
    raise exception 'E262: E261 (the key log and its doors) is missing; nothing was changed';
  end if;
  if to_regprocedure('public.pqc_plan_ok260(uuid)') is null or to_regprocedure('public.company_manager257(uuid,uuid)') is null or to_regprocedure('public.org_role224(uuid,uuid)') is null then
    raise exception 'E262: E260, E257 or E224 is missing; nothing was changed';
  end if;
end
$pre$;

do $sw$ begin perform set_config('anexo.e262_install', 'on', false); end $sw$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE POLICIES: one function per package, never shared
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- BUSINESS PREMIUM, and only Business Premium
create or replace function public.pqc_lock_policy_premium262() returns jsonb
language sql immutable set search_path = public, pg_temp as $$
  select jsonb_build_object('plan', 'business_premium', 'default_mode', 'when_every_key', 'max_recipients', 100, 'plan_life_s', 120, 'plans_per_10_min', 120);
$$;
-- BUSINESS MAX, and only Business Max
create or replace function public.pqc_lock_policy_max262() returns jsonb
language sql immutable set search_path = public, pg_temp as $$
  select jsonb_build_object('plan', 'business_max', 'default_mode', 'when_every_key', 'max_recipients', 100, 'plan_life_s', 30, 'plans_per_10_min', 600);
$$;
-- the router: the package of the company decides; every other package gets null (no lock)
create or replace function public.pqc_lock_policy262(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_plan text;
begin
  if p_org is null then return null; end if;
  select lower(btrim(p.plan)) into v_plan from public.package_seat_plan238(p_org) p limit 1;
  if v_plan = 'business_premium' then return public.pqc_lock_policy_premium262(); end if;
  if v_plan = 'business_max' then return public.pqc_lock_policy_max262(); end if;
  return null;
end;
$$;
create or replace function public.pqc_lock_enabled262() returns boolean
language sql stable set search_path = public, pg_temp as $$
  select coalesce(current_setting('anexo.pqc_lock', true), '') <> 'off';
$$;
-- the three modes a company may choose, in plain words for the screen
create or replace function public.pqc_lock_mode_ok262(p_mode text) returns boolean
language sql immutable set search_path = public, pg_temp as $$ select p_mode in ('off', 'when_every_key', 'always'); $$;
-- one member of the company, active (owner included)
create or replace function public.pqc_lock_member262(p_org uuid, p_actor uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select p_org is not null and p_actor is not null
     and (exists (select 1 from public.organisations o where o.id = p_org and o.owner_id = p_actor) or coalesce(public.org_role224(p_org, p_actor), '') <> '');
$$;
-- a plain, single address (lower case); anything else is refused before any key is looked up
create or replace function public.pqc_lock_addr_ok262(p_address text) returns boolean
language sql immutable set search_path = public, pg_temp as $$
  select p_address is not null and length(p_address) between 3 and 320 and p_address ~ '^[^@\s<>,;"]+@[a-z0-9.-]+\.[a-z]{2,}$';
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE LEDGER AND THE MODE: one chain per company
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.pqc_lock_ledger262 (
  seq          bigserial primary key,
  org_id       uuid not null,
  n            bigint not null check (n > 0),
  kind         text not null check (kind in ('lock', 'mode', 'refused')),
  actor        uuid not null,
  at           timestamptz not null default clock_timestamp(),
  rcpt256      text[] not null default '{}' check (array_length(rcpt256, 1) is null or array_length(rcpt256, 1) <= 100),
  fps          text[] not null default '{}',
  vers         integer[] not null default '{}',
  log_seqs     bigint[] not null default '{}',
  algs         smallint[] not null default '{}' check (algs <@ array[35, 36]::smallint[]),
  cipher       text check (cipher is null or cipher = 'aes256'),
  aead         text check (aead is null or aead = 'ocb'),
  msg256       text check (msg256 is null or msg256 ~ '^[0-9a-f]{64}$'),
  msg512       text check (msg512 is null or msg512 ~ '^[0-9a-f]{128}$'),
  size         bigint check (size is null or size between 1 and 80000000),
  mode         text check (mode is null or public.pqc_lock_mode_ok262(mode)),
  reason       text check (reason is null or reason ~ '^[a-z_]{3,40}$'),
  prev256      text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  prev512      text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h256         text not null check (h256 ~ '^[0-9a-f]{64}$'),
  h512         text not null check (h512 ~ '^[0-9a-f]{128}$'),
  constraint pqc_lock_ledger262_org_n unique (org_id, n),
  constraint pqc_lock_ledger262_shape check (
    (kind = 'lock' and array_length(rcpt256, 1) >= 1 and array_length(fps, 1) = array_length(rcpt256, 1) and array_length(vers, 1) = array_length(rcpt256, 1)
       and array_length(log_seqs, 1) = array_length(rcpt256, 1) and array_length(algs, 1) >= 1 and cipher = 'aes256' and aead = 'ocb'
       and msg256 is not null and msg512 is not null and size is not null and mode is null and reason is null)
    or (kind = 'mode' and mode is not null and msg256 is null and reason is null and array_length(rcpt256, 1) is null)
    or (kind = 'refused' and reason is not null and msg256 is null and mode is null))
);
create index if not exists pqc_lock_ledger262_org on public.pqc_lock_ledger262 (org_id, n desc);
create index if not exists pqc_lock_ledger262_actor_at on public.pqc_lock_ledger262 (actor, at);
create index if not exists pqc_lock_ledger262_refused on public.pqc_lock_ledger262 (actor, reason, at) where kind = 'refused';

create table if not exists public.pqc_lock_settings262 (
  org_id   uuid primary key,
  mode     text not null check (public.pqc_lock_mode_ok262(mode)),
  actor    uuid not null,
  at       timestamptz not null default clock_timestamp(),
  line_n   bigint not null check (line_n > 0)
);

do $pol$
declare t text;
begin
  foreach t in array array['pqc_lock_ledger262', 'pqc_lock_settings262'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_client', t);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_service_read') then
      execute format('create policy %I on public.%I for select to service_role using (true)', t || '_service_read', t);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_owner_all') then
      execute format('create policy %I on public.%I for all to current_user using (true) with check (true)', t || '_owner_all', t);
    end if;
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from service_role', t);
    execute format('grant select on public.%I to service_role', t);
  end loop;
  revoke all on sequence public.pqc_lock_ledger262_seq_seq from public, anon, authenticated, service_role;
end
$pol$;

-- the canonical text of one line (what both hashes cover); the same text the engine and a device recompute
create or replace function public.pqc_lock_text262(l public.pqc_lock_ledger262) returns text
language sql immutable set search_path = public, pg_temp as $$
  select concat_ws('|', 'anexo-pqc-lock-v1', l.org_id::text, l.n::text, l.kind, l.actor::text, to_char(l.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
                   array_to_string(l.rcpt256, ','), array_to_string(l.fps, ','), array_to_string(l.vers, ','), array_to_string(l.log_seqs, ','), array_to_string(l.algs, ','),
                   coalesce(l.cipher, '-'), coalesce(l.aead, '-'), coalesce(l.msg256, '-'), coalesce(l.msg512, '-'), coalesce(l.size::text, '-'), coalesce(l.mode, '-'), coalesce(l.reason, '-'));
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE WALLS: append-only ledger, the mode only through its door, ENABLE ALWAYS
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_lock_guard262() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare door text := coalesce(current_setting('anexo.e262_door', true), ''); last_ record;
begin
  if tg_table_name = 'pqc_lock_ledger262' then
    if tg_op <> 'INSERT' then raise exception 'E262: the lock ledger is append-only (% refused)', tg_op using errcode = '42501'; end if;
    if door not in ('lock', 'mode', 'refused') or door <> new.kind then raise exception 'E262: a lock line is written only through its door' using errcode = '42501'; end if;
    select l.n, l.h256, l.h512 into last_ from public.pqc_lock_ledger262 l where l.org_id = new.org_id order by l.n desc limit 1;
    if new.n <> coalesce(last_.n, 0) + 1 then raise exception 'E262: the chain of a company has no gaps (n %)', new.n using errcode = '42501'; end if;
    if new.prev256 <> coalesce(last_.h256, repeat('0', 64)) or new.prev512 <> coalesce(last_.h512, repeat('0', 128)) then
      raise exception 'E262: the line does not continue the chain of its company' using errcode = '42501';
    end if;
    if new.h256 <> encode(sha256(convert_to(new.prev256 || E'\n' || public.pqc_lock_text262(new), 'UTF8')), 'hex')
       or new.h512 <> encode(sha512(convert_to(new.prev512 || E'\n' || public.pqc_lock_text262(new), 'UTF8')), 'hex') then
      raise exception 'E262: the hashes are not the hashes of this line' using errcode = '42501';
    end if;
    return new;
  end if;
  -- the settings row
  if tg_op in ('DELETE', 'TRUNCATE') then raise exception 'E262: a lock mode is never removed, only changed through its door' using errcode = '42501'; end if;
  if door <> 'mode' then raise exception 'E262: the lock mode is changed only through pqc_lock_mode_set262' using errcode = '42501'; end if;
  if not exists (select 1 from public.pqc_lock_ledger262 l where l.org_id = new.org_id and l.n = new.line_n and l.kind = 'mode' and l.mode = new.mode and l.actor = new.actor) then
    raise exception 'E262: a mode change must be the line of the ledger it names' using errcode = '42501';
  end if;
  if tg_op = 'UPDATE' and new.org_id <> old.org_id then raise exception 'E262: the company of a setting never changes' using errcode = '42501'; end if;
  return new;
end;
$$;
do $trg$
declare t text;
begin
  foreach t in array array['pqc_lock_ledger262', 'pqc_lock_settings262'] loop
    execute format('create or replace trigger %I before insert or update or delete on public.%I for each row execute function public.pqc_lock_guard262()', t || '_wall', t);
    execute format('create or replace trigger %I before truncate on public.%I for each statement execute function public.pqc_lock_guard262()', t || '_trunc', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_wall');
    execute format('alter table public.%I enable always trigger %I', t, t || '_trunc');
  end loop;
end
$trg$;

-- the ONE writer of a line (inner; nobody outside may run it): takes the company lock, numbers and chains the line
create or replace function public.pqc_lock_append262(p_kind text, p_org uuid, p_actor uuid, p_fields jsonb) returns public.pqc_lock_ledger262
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare l public.pqc_lock_ledger262; last_ record;
begin
  perform pg_advisory_xact_lock(hashtextextended('pqc_lock262:' || p_org::text, 0));
  select x.n, x.h256, x.h512 into last_ from public.pqc_lock_ledger262 x where x.org_id = p_org order by x.n desc limit 1;
  l.org_id := p_org; l.n := coalesce(last_.n, 0) + 1; l.kind := p_kind; l.actor := p_actor; l.at := date_trunc('milliseconds', clock_timestamp());
  l.rcpt256 := coalesce(array(select jsonb_array_elements_text(p_fields -> 'rcpt256')), '{}');
  l.fps := coalesce(array(select jsonb_array_elements_text(p_fields -> 'fps')), '{}');
  l.vers := coalesce(array(select (jsonb_array_elements_text(p_fields -> 'vers'))::integer), '{}');
  l.log_seqs := coalesce(array(select (jsonb_array_elements_text(p_fields -> 'log_seqs'))::bigint), '{}');
  l.algs := coalesce(array(select distinct (jsonb_array_elements_text(p_fields -> 'algs'))::smallint order by 1), '{}');
  l.cipher := p_fields ->> 'cipher'; l.aead := p_fields ->> 'aead'; l.msg256 := p_fields ->> 'msg256'; l.msg512 := p_fields ->> 'msg512';
  l.size := (p_fields ->> 'size')::bigint; l.mode := p_fields ->> 'mode'; l.reason := p_fields ->> 'reason';
  l.prev256 := coalesce(last_.h256, repeat('0', 64)); l.prev512 := coalesce(last_.h512, repeat('0', 128));
  l.h256 := encode(sha256(convert_to(l.prev256 || E'\n' || public.pqc_lock_text262(l), 'UTF8')), 'hex');
  l.h512 := encode(sha512(convert_to(l.prev512 || E'\n' || public.pqc_lock_text262(l), 'UTF8')), 'hex');
  perform set_config('anexo.e262_door', p_kind, true);
  insert into public.pqc_lock_ledger262 (org_id, n, kind, actor, at, rcpt256, fps, vers, log_seqs, algs, cipher, aead, msg256, msg512, size, mode, reason, prev256, prev512, h256, h512)
  values (l.org_id, l.n, l.kind, l.actor, l.at, l.rcpt256, l.fps, l.vers, l.log_seqs, l.algs, l.cipher, l.aead, l.msg256, l.msg512, l.size, l.mode, l.reason, l.prev256, l.prev512, l.h256, l.h512)
  returning * into l;
  perform set_config('anexo.e262_door', '', true);
  return l;
end;
$$;

-- a refusal is ONE line per person and reason in ten minutes (a flood never fills the ledger); the answer always names the reason
create or replace function public.pqc_lock_refuse262(p_org uuid, p_actor uuid, p_reason text) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
begin
  -- REVIEW FIX: a line is written only for a person OF this company on a package that locks mail; a stranger can never add a line to another company's chain
  if p_org is not null and p_actor is not null and public.pqc_lock_policy262(p_org) is not null and public.pqc_lock_member262(p_org, p_actor)
     and not exists (select 1 from public.pqc_lock_ledger262 l where l.kind = 'refused' and l.actor = p_actor and l.org_id = p_org and l.reason = p_reason
                                                                and l.at > clock_timestamp() - interval '10 minutes') then
    perform public.pqc_lock_append262('refused', p_org, p_actor, jsonb_build_object('reason', p_reason));
  end if;
  return jsonb_build_object('ok', false, 'reason', p_reason, 'words', public.pqc_lock_words262(p_reason));
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE WORDS: plain English for every refusal (no technology word)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_lock_words262(p_reason text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select case p_reason
    when 'off' then 'Locked mail is switched off for a moment. Please try again shortly.'
    when 'not_allowed' then 'Locked mail is part of Business Premium and Business Max.'
    when 'not_member' then 'Only people of this company can send its locked mail.'
    when 'no_recipient' then 'There is nobody to lock this mail for.'
    when 'too_many' then 'Locked mail can go to at most 100 people at once.'
    when 'bad_address' then 'One of the addresses could not be read.'
    when 'busy' then 'Too many locked mails in a short time. Please wait a few minutes.'
    when 'key_missing' then 'Some people have no mail key yet, so this mail can not be locked for them.'
    when 'key_changed' then 'A mail key changed a moment ago. Nothing was sent; please send again.'
    when 'plan_old' then 'The keys were looked up too long ago. Nothing was sent; please send again.'
    when 'bad_lock' then 'The locked mail could not be recorded. Nothing was sent.'
    when 'bad_mode' then 'This setting does not exist.'
    when 'not_manager' then 'Only the owner or an admin can change this setting.'
    when 'always_unlocked' then 'Your company sends locked mail only. This mail was not locked, so it was not sent.'
    when 'always_files' then 'Your company sends locked mail only. Lock the files together with the mail (the lock does this) and send again; a file beside a locked mail is not sent.'
    when 'always_other_people' then 'This mail was locked for other people. Lock it again for the people you are sending to.'
    when 'always_not_recorded' then 'This locked mail is not in the record of your company. Lock it again, then send.'
    when 'always_old' then 'This mail was locked too long ago. Lock it again, then send.'
    else 'The mail could not be locked. Nothing was sent.' end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. THE MODE DOORS
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_lock_mode262(p_org uuid) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select s.mode from public.pqc_lock_settings262 s where s.org_id = p_org), public.pqc_lock_policy262(p_org) ->> 'default_mode');
$$;

create or replace function public.pqc_lock_mode_set262(p_org uuid, p_actor uuid, p_mode text) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare pol jsonb := public.pqc_lock_policy262(p_org); l public.pqc_lock_ledger262; cur text;
begin
  if not public.pqc_lock_enabled262() then return jsonb_build_object('ok', false, 'reason', 'off', 'words', public.pqc_lock_words262('off')); end if;
  if pol is null then return public.pqc_lock_refuse262(p_org, p_actor, 'not_allowed'); end if;
  if not public.company_manager257(p_org, p_actor) then return public.pqc_lock_refuse262(p_org, p_actor, 'not_manager'); end if;
  if not coalesce(public.pqc_lock_mode_ok262(p_mode), false) then return public.pqc_lock_refuse262(p_org, p_actor, 'bad_mode'); end if;
  cur := public.pqc_lock_mode262(p_org);
  if cur = p_mode and exists (select 1 from public.pqc_lock_settings262 s where s.org_id = p_org) then
    return jsonb_build_object('ok', true, 'mode', cur, 'changed', false);
  end if;
  l := public.pqc_lock_append262('mode', p_org, p_actor, jsonb_build_object('mode', p_mode));
  perform set_config('anexo.e262_door', 'mode', true);
  insert into public.pqc_lock_settings262 (org_id, mode, actor, at, line_n) values (p_org, p_mode, p_actor, l.at, l.n)
  on conflict (org_id) do update set mode = excluded.mode, actor = excluded.actor, at = excluded.at, line_n = excluded.line_n;
  perform set_config('anexo.e262_door', '', true);
  return jsonb_build_object('ok', true, 'mode', p_mode, 'changed', true, 'line', l.n, 'h256', l.h256);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE PLAN: the keys of the recipients, each from the E261 search door
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_lock_plan262(p_org uuid, p_actor uuid, p_addresses text[]) returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare pol jsonb := public.pqc_lock_policy262(p_org); a text; addrs text[] := '{}'; j jsonb; have jsonb := '[]'::jsonb; missing text[] := '{}'; mode text;
        now_s bigint := floor(extract(epoch from clock_timestamp()))::bigint; life integer; recent integer;
begin
  if not public.pqc_lock_enabled262() or not public.pqc_enabled261() then return jsonb_build_object('ok', false, 'reason', 'off', 'words', public.pqc_lock_words262('off')); end if;
  if pol is null then return public.pqc_lock_refuse262(p_org, p_actor, 'not_allowed'); end if;
  if not public.pqc_lock_member262(p_org, p_actor) then return public.pqc_lock_refuse262(p_org, p_actor, 'not_member'); end if;
  foreach a in array coalesce(p_addresses, '{}') loop
    a := lower(btrim(coalesce(a, '')));
    if not public.pqc_lock_addr_ok262(a) then return public.pqc_lock_refuse262(p_org, p_actor, 'bad_address'); end if;
    if not a = any(addrs) then addrs := addrs || a; end if;
  end loop;
  if cardinality(addrs) = 0 then return public.pqc_lock_refuse262(p_org, p_actor, 'no_recipient'); end if;
  if cardinality(addrs) > (pol ->> 'max_recipients')::integer then return public.pqc_lock_refuse262(p_org, p_actor, 'too_many'); end if;
  -- the brake counts lock lines of this person; a plan itself writes nothing, so it is counted in the engine and here by lines
  select count(*) into recent from public.pqc_lock_ledger262 l where l.actor = p_actor and l.org_id = p_org and l.kind = 'lock' and l.at > clock_timestamp() - interval '10 minutes';
  if recent >= (pol ->> 'plans_per_10_min')::integer then return public.pqc_lock_refuse262(p_org, p_actor, 'busy'); end if;
  foreach a in array addrs loop
    j := public.pqc_key_fresh261(a);
    if coalesce((j ->> 'ok')::boolean, false) then
      have := have || jsonb_build_array(jsonb_build_object('address', a, 'fp', j ->> 'fp', 'ver', (j ->> 'ver')::int, 'key', j ->> 'key', 'key512', j ->> 'key512',
                                                         'line_seq', (j #>> '{line,seq}')::bigint, 'expires', (j ->> 'expires')::bigint));
    else
      missing := missing || a;
    end if;
  end loop;
  mode := public.pqc_lock_mode262(p_org);
  life := greatest(1, least((pol ->> 'plan_life_s')::integer, public.pqc_life_cap261()));
  return jsonb_build_object('ok', true, 'mode', mode, 'as_of', now_s, 'max_age_s', life, 'expires', now_s + life, 'recipients', have, 'missing', to_jsonb(missing),
                            'lockable', cardinality(missing) = 0, 'send_unlocked_allowed', mode <> 'always');
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. THE RECORD: every key asked again THIS second, then one chained line; one changed key refuses the whole lock
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_lock_record262(p_org uuid, p_actor uuid, p_items jsonb, p_as_of bigint, p_msg256 text, p_msg512 text, p_size bigint, p_algs smallint[])
returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare pol jsonb := public.pqc_lock_policy262(p_org); it jsonb; a text; addrs text[] := '{}'; fps text[] := '{}'; vers integer[] := '{}'; seqs bigint[] := '{}';
        now_s bigint := floor(extract(epoch from clock_timestamp()))::bigint; l public.pqc_lock_ledger262; s jsonb; cur record;
begin
  if not public.pqc_lock_enabled262() or not public.pqc_enabled261() then return jsonb_build_object('ok', false, 'reason', 'off', 'words', public.pqc_lock_words262('off')); end if;
  if pol is null then return public.pqc_lock_refuse262(p_org, p_actor, 'not_allowed'); end if;
  if not public.pqc_lock_member262(p_org, p_actor) then return public.pqc_lock_refuse262(p_org, p_actor, 'not_member'); end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then return public.pqc_lock_refuse262(p_org, p_actor, 'no_recipient'); end if;
  if jsonb_array_length(p_items) > (pol ->> 'max_recipients')::integer then return public.pqc_lock_refuse262(p_org, p_actor, 'too_many'); end if;
  -- the keys may not be older than the life of the sender's package (Premium 120 s, Max 30 s), nor from the future
  if p_as_of is null or p_as_of > now_s + 5 or now_s - p_as_of > least((pol ->> 'plan_life_s')::integer, public.pqc_life_cap261()) then
    return public.pqc_lock_refuse262(p_org, p_actor, 'plan_old');
  end if;
  if p_msg256 !~ '^[0-9a-f]{64}$' or p_msg512 !~ '^[0-9a-f]{128}$' or p_size is null or p_size not between 1 and 80000000
     or p_algs is null or cardinality(p_algs) = 0 or not (p_algs <@ array[35, 36]::smallint[]) then
    return public.pqc_lock_refuse262(p_org, p_actor, 'bad_lock');
  end if;
  for it in select x from jsonb_array_elements(p_items) x loop
    a := lower(btrim(coalesce(it ->> 'address', '')));
    if not public.pqc_lock_addr_ok262(a) or a = any(addrs) or coalesce(it ->> 'fp', '') !~ '^[0-9a-f]{64}$' then return public.pqc_lock_refuse262(p_org, p_actor, 'bad_address'); end if;
    -- THIS second: is this exact key still the key of this address? (E261: the directory AND the newest log line)
    s := public.pqc_key_still261(a, it ->> 'fp');
    if not coalesce((s ->> 'still')::boolean, false) then return public.pqc_lock_refuse262(p_org, p_actor, 'key_changed'); end if;
    select g.ver, g.seq into cur from public.pqc_log261 g where g.addr256 = public.pqc_addr256_260(a) order by g.ver desc limit 1;
    if cur.ver is null or (it ? 'ver' and (it ->> 'ver')::int <> cur.ver) then return public.pqc_lock_refuse262(p_org, p_actor, 'key_changed'); end if;
    addrs := addrs || a; fps := fps || (it ->> 'fp'); vers := vers || cur.ver; seqs := seqs || cur.seq;
  end loop;
  l := public.pqc_lock_append262('lock', p_org, p_actor, jsonb_build_object(
         'rcpt256', (select jsonb_agg(public.pqc_addr256_260(x)) from unnest(addrs) x), 'fps', to_jsonb(fps), 'vers', to_jsonb(vers), 'log_seqs', to_jsonb(seqs),
         'algs', to_jsonb(p_algs), 'cipher', 'aes256', 'aead', 'ocb', 'msg256', p_msg256, 'msg512', p_msg512, 'size', p_size));
  return jsonb_build_object('ok', true, 'line', l.n, 'h256', l.h256, 'h512', l.h512, 'at', l.at, 'locked_for', cardinality(addrs));
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. THE RECEIPT, THE VERIFIER, THE CENSUS
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a sender's own lock line (an owner or admin may read every line of the company; a stranger and a missing line get the same answer)
create or replace function public.pqc_lock_receipt262(p_org uuid, p_actor uuid, p_n bigint) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare l public.pqc_lock_ledger262;
begin
  select x.* into l from public.pqc_lock_ledger262 x where x.org_id = p_org and x.n = p_n and x.kind = 'lock';
  if not found or not (l.actor = p_actor or public.company_manager257(p_org, p_actor)) then return jsonb_build_object('ok', false, 'reason', 'not_found'); end if;
  return jsonb_build_object('ok', true, 'line', l.n, 'text', public.pqc_lock_text262(l), 'prev256', l.prev256, 'prev512', l.prev512, 'h256', l.h256, 'h512', l.h512,
                            'locked_for', cardinality(l.rcpt256), 'fps', to_jsonb(l.fps), 'msg256', l.msg256, 'msg512', l.msg512, 'size', l.size, 'at', l.at);
end;
$$;

-- recompute the whole chain of one company (or every company): the first break is named
create or replace function public.pqc_lock_verify262(p_org uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare l public.pqc_lock_ledger262; prev_org uuid; p256 text; p512 text; pn bigint; checked bigint := 0;
begin
  for l in select x.* from public.pqc_lock_ledger262 x where p_org is null or x.org_id = p_org order by x.org_id, x.n loop
    if prev_org is distinct from l.org_id then prev_org := l.org_id; p256 := repeat('0', 64); p512 := repeat('0', 128); pn := 0; end if;
    if l.n <> pn + 1 then return jsonb_build_object('ok', false, 'org', l.org_id, 'n', l.n, 'problem', 'gap'); end if;
    if l.prev256 <> p256 or l.prev512 <> p512 then return jsonb_build_object('ok', false, 'org', l.org_id, 'n', l.n, 'problem', 'chain'); end if;
    if l.h256 <> encode(sha256(convert_to(l.prev256 || E'\n' || public.pqc_lock_text262(l), 'UTF8')), 'hex') then
      return jsonb_build_object('ok', false, 'org', l.org_id, 'n', l.n, 'problem', 'sha256'); end if;
    if l.h512 <> encode(sha512(convert_to(l.prev512 || E'\n' || public.pqc_lock_text262(l), 'UTF8')), 'hex') then
      return jsonb_build_object('ok', false, 'org', l.org_id, 'n', l.n, 'problem', 'sha512'); end if;
    p256 := l.h256; p512 := l.h512; pn := l.n; checked := checked + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', checked);
end;
$$;

-- numbers only (the Hub sees counts, never an address, a key or a mail)
create or replace function public.pqc_lock_counts262() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'locks', (select count(*) from public.pqc_lock_ledger262 where kind = 'lock'),
    'locks_last_day', (select count(*) from public.pqc_lock_ledger262 where kind = 'lock' and at > now() - interval '1 day'),
    'refused_last_day', (select count(*) from public.pqc_lock_ledger262 where kind = 'refused' and at > now() - interval '1 day'),
    'companies_always', (select count(*) from public.pqc_lock_settings262 where mode = 'always'),
    'companies_off', (select count(*) from public.pqc_lock_settings262 where mode = 'off'),
    'highest_strength_locks', (select count(*) from public.pqc_lock_ledger262 where kind = 'lock' and 36 = any(algs)));
$$;

-- what does not hold (must be empty): a chain break, a setting without its line, a lock that used a key the log never had
create or replace function public.pqc_lock_drift262() returns table (subject text, problem text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v jsonb := public.pqc_lock_verify262(null);
begin
  if not coalesce((v ->> 'ok')::boolean, false) then subject := coalesce(v ->> 'org', '?') || ':' || coalesce(v ->> 'n', '?'); problem := 'chain_' || (v ->> 'problem'); return next; end if;
  return query select s.org_id::text, 'setting_without_its_line'::text from public.pqc_lock_settings262 s
    where not exists (select 1 from public.pqc_lock_ledger262 l where l.org_id = s.org_id and l.n = s.line_n and l.kind = 'mode' and l.mode = s.mode);
  return query select l.org_id::text || ':' || l.n, 'lock_used_a_key_the_log_never_had'::text from public.pqc_lock_ledger262 l, unnest(l.fps, l.log_seqs) u(fp, sq)
    where l.kind = 'lock' and not exists (select 1 from public.pqc_log261 g where g.seq = u.sq and g.fp = u.fp and g.kind = 'key.active');
end;
$$;

create or replace function public.pqc_lock_audit262() returns table (item text, ok boolean)
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  item := 'the lock ledger verifies with SHA-256 AND SHA-512'; ok := coalesce((public.pqc_lock_verify262(null) ->> 'ok')::boolean, false); return next;
  item := 'the drift census is empty'; ok := not exists (select 1 from public.pqc_lock_drift262()); return next;
  item := 'the two package policies stay apart'; ok := public.pqc_lock_policy_premium262() ->> 'plan' = 'business_premium' and public.pqc_lock_policy_max262() ->> 'plan' = 'business_max'; return next;
  item := 'a plan never lives longer than two minutes'; ok := (public.pqc_lock_policy_premium262() ->> 'plan_life_s')::int <= 120 and (public.pqc_lock_policy_max262() ->> 'plan_life_s')::int <= 120; return next;
  item := 'always means always: an unlocked body is refused, one locked block is read'; ok := public.pqc_lock_dearmor262('hello') is null
    and public.pqc_lock_dearmor262(E'-----BEGIN PGP MESSAGE-----\n\nYWJj\n-----END PGP MESSAGE-----\n') = '\x616263'::bytea
    and public.pqc_lock_dearmor262(E'hello\n-----BEGIN PGP MESSAGE-----\n\nYWJj\n-----END PGP MESSAGE-----') is null; return next;
  item := 'the record door asks every key again this second'; ok := (select p.prosrc like '%pqc_key_still261%' from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                                                                     where n.nspname = 'public' and p.proname = 'pqc_lock_record262'); return next;
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8b. THE SEND GATE (his word 22 Dec 2026 22:36 PKT): in the mode "always" nothing leaves unlocked, by any road
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create index if not exists pqc_lock_ledger262_msg on public.pqc_lock_ledger262 (org_id, msg256) where kind = 'lock';

-- the locked bytes of a body that is EXACTLY one armor block as the engine writes it (no words before or after it, no header lines); anything else answers null
create or replace function public.pqc_lock_dearmor262(p_text text) returns bytea
language plpgsql immutable set search_path = public, pg_temp as $$
declare t text := replace(btrim(coalesce(p_text, ''), E' \t\r\n'), E'\r', ''); b text;
begin
  if length(t) > 120000000 or t !~ '^-----BEGIN PGP MESSAGE-----\n\n[A-Za-z0-9+/=\n]+\n-----END PGP MESSAGE-----$' then return null; end if;
  b := substr(t, 30, length(t) - 29 - 26);
  if b ~ '=[^=\n]' or b ~ '\n\n' then return null; end if;
  begin return nullif(decode(b, 'base64'), ''::bytea); exception when others then return null; end;
end;
$$;

-- must every mail of this company leave locked? Only a company that CHOSE always and still holds Premium or Max (the kill switch never opens this: with locking off, such a company sends nothing)
create or replace function public.pqc_lock_must262(p_org uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select p_org is not null and exists (select 1 from public.pqc_lock_settings262 s where s.org_id = p_org and s.mode = 'always') and public.pqc_lock_policy262(p_org) is not null;
$$;

-- THE RULE (reads only): p_actor null = any sender of the company (the wall), p_fresh_s null = no age limit (a mail scheduled earlier is sent later)
create or replace function public.pqc_lock_send_check262(p_org uuid, p_actor uuid, p_body text, p_html text, p_addresses text[], p_has_files boolean, p_fresh_s integer)
returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare bin bytea; m text; want text[]; l record;
begin
  if not public.pqc_lock_must262(p_org) then return jsonb_build_object('ok', true, 'must', false); end if;
  if coalesce(p_has_files, false) then return jsonb_build_object('ok', false, 'must', true, 'reason', 'always_files'); end if;
  if btrim(coalesce(p_html, ''), E' \t\r\n') <> '' then return jsonb_build_object('ok', false, 'must', true, 'reason', 'always_unlocked'); end if;
  bin := public.pqc_lock_dearmor262(p_body);
  if bin is null then return jsonb_build_object('ok', false, 'must', true, 'reason', 'always_unlocked'); end if;
  select array_agg(distinct public.pqc_addr256_260(a)) into want from unnest(coalesce(p_addresses, '{}')) a where btrim(coalesce(a, '')) <> '';
  if want is null then return jsonb_build_object('ok', false, 'must', true, 'reason', 'no_recipient'); end if;
  m := encode(sha256(bin), 'hex');
  select x.n, x.at, x.actor into l from public.pqc_lock_ledger262 x
   where x.org_id = p_org and x.kind = 'lock' and x.msg256 = m and x.rcpt256 @> want and (p_actor is null or x.actor = p_actor) order by x.n desc limit 1;
  if not found then
    if exists (select 1 from public.pqc_lock_ledger262 x where x.org_id = p_org and x.kind = 'lock' and x.msg256 = m and (p_actor is null or x.actor = p_actor)) then
      return jsonb_build_object('ok', false, 'must', true, 'reason', 'always_other_people');
    end if;
    return jsonb_build_object('ok', false, 'must', true, 'reason', 'always_not_recorded');
  end if;
  if p_fresh_s is not null and l.at < clock_timestamp() - make_interval(secs => greatest(p_fresh_s, 1)) then
    return jsonb_build_object('ok', false, 'must', true, 'reason', 'always_old');
  end if;
  return jsonb_build_object('ok', true, 'must', true, 'line', l.n);
end;
$$;

-- THE DOOR the engine asks before a mail is stored or sent: the rule, the plain words, and ONE refused line per person and reason in ten minutes
create or replace function public.pqc_lock_send_gate262(p_org uuid, p_actor uuid, p_body text, p_html text, p_addresses text[], p_has_files boolean, p_fresh_s integer)
returns jsonb
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare v jsonb := public.pqc_lock_send_check262(p_org, p_actor, p_body, p_html, p_addresses, p_has_files, p_fresh_s);
begin
  if (v ->> 'ok')::boolean then return v; end if;
  return public.pqc_lock_refuse262(p_org, p_actor, v ->> 'reason') || jsonb_build_object('must', true);
end;
$$;

-- THE WALL: the same rule on the two tables every road writes an outgoing mail into (the engine, the old road, a direct write). Incoming and imported mail pass untouched.
create or replace function public.pqc_lock_send_wall262() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare j jsonb := to_jsonb(new); v_org uuid; must boolean := false; addrs text[]; v jsonb; files boolean := false;
begin
  if tg_table_name = 'mail_messages' then
    if coalesce(j ->> 'direction', '') <> 'out' or (j ->> 'mig_session_id') is not null then return new; end if;
  elsif tg_op = 'UPDATE' and coalesce(j ->> 'status', '') in ('sent', 'cancelled', 'failed') then
    return new;
  end if;
  v_org := nullif(j ->> 'org_id', '')::uuid;
  if v_org is null then return new; end if;
  -- the fast path of every other company: one key lookup. FAIL CLOSED for a locking company: when that lookup is broken, the stored mode is read directly,
  -- and a company set to "always" is refused. Only a company that never chose "always" keeps sending. An unreadable settings table refuses the row (the error goes up).
  begin must := public.pqc_lock_must262(v_org);
  exception when others then
    raise warning 'E262 send wall: the mode function failed (%)', sqlerrm;
    if exists (select 1 from public.pqc_lock_settings262 s where s.org_id = v_org and s.mode = 'always') then
      raise exception 'Your company sends locked mail only, and the lock could not be checked just now. Nothing was sent. Please try again.' using errcode = 'P0L62', hint = 'E262 send wall: mode_check_failed';
    end if;
    must := false;
  end;
  if not must then return new; end if;
  if tg_table_name = 'mail_messages' then
    select array_agg(a) into addrs from (
      select jsonb_array_elements_text(case when jsonb_typeof(j -> k) = 'array' then j -> k else '[]'::jsonb end) a
        from unnest(array['to_addrs', 'cc_addrs', 'bcc_addrs', 'to_addresses', 'cc_addresses', 'bcc_addresses']) k) q;
    v := public.pqc_lock_send_check262(v_org, null, j ->> 'body_text', j ->> 'body_html', addrs, false, null);
  else
    select array_agg(coalesce(substring(a from '<([^<>]+)>'), a)) into addrs
      from unnest(string_to_array(concat_ws(',', j ->> 'to', j ->> 'cc', j ->> 'bcc'), ',')) a where btrim(a) <> '';
    files := jsonb_typeof(j -> 'attachment_ids') = 'array' and jsonb_array_length(j -> 'attachment_ids') > 0;
    v := public.pqc_lock_send_check262(v_org, nullif(j ->> 'user_id', '')::uuid, j ->> 'body', null, addrs, files, null);
  end if;
  if not (v ->> 'ok')::boolean then
    raise exception '%', public.pqc_lock_words262(v ->> 'reason') using errcode = 'P0L62', hint = 'E262 send wall: ' || (v ->> 'reason');
  end if;
  return new;
end;
$$;
do $sw262$
begin
  if to_regclass('public.mail_messages') is not null then
    execute 'create or replace trigger pqc_lock_send_wall262 before insert on public.mail_messages for each row execute function public.pqc_lock_send_wall262()';
    execute 'alter table public.mail_messages enable always trigger pqc_lock_send_wall262';
  else raise notice 'E262: public.mail_messages is not here; the send wall stands on the engine door only';
  end if;
  if to_regclass('public.mail_scheduled') is not null then
    execute 'create or replace trigger pqc_lock_send_wall262 before insert or update of body, "to", cc, bcc, attachment_ids on public.mail_scheduled for each row execute function public.pqc_lock_send_wall262()';
    execute 'alter table public.mail_scheduled enable always trigger pqc_lock_send_wall262';
  end if;
end
$sw262$;

create or replace function public.pqc_lock_wall_drift262() returns table (item text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare t text; r text; f text; pr text;
begin
  foreach t in array array['pqc_lock_ledger262', 'pqc_lock_settings262'] loop
    foreach r in array array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger'] loop
      if has_table_privilege('anon', 'public.' || t, r) or has_table_privilege('authenticated', 'public.' || t, r) then item := t || ': client right ' || r; return next; end if;
      if r in ('insert', 'update', 'delete', 'truncate') and has_table_privilege('service_role', 'public.' || t, r) then item := t || ': the service role may ' || r || ' directly'; return next; end if;
    end loop;
    if not exists (select 1 from pg_class c where c.oid = ('public.' || t)::regclass and c.relrowsecurity and c.relforcerowsecurity) then item := t || ': row level security not forced'; return next; end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client' and not p.polpermissive) then item := t || ': deny policy missing'; return next; end if;
    if (select count(*) from pg_trigger g where g.tgrelid = ('public.' || t)::regclass and g.tgenabled = 'A' and g.tgname in (t || '_wall', t || '_trunc')) <> 2 then
      item := t || ': a wall trigger is missing or not ENABLE ALWAYS'; return next; end if;
  end loop;
  for f in select p.oid::regprocedure::text from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^pqc_lock_.*262$' loop
    if has_function_privilege('anon', f, 'execute') or has_function_privilege('authenticated', f, 'execute') then item := 'a client role may run ' || f; return next; end if;
  end loop;
  if has_function_privilege('service_role', 'public.pqc_lock_append262(text,uuid,uuid,jsonb)', 'execute') then item := 'the service role may write a line directly'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_lock_record262';
  if pr is null or pr not like '%pqc_key_still261%' or pr not like '%plan_old%' or pr not like '%pqc_lock_policy262%' then
    item := 'the record door lost the still check, the age check or the package rule'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_lock_plan262';
  if pr is null or pr not like '%pqc_key_fresh261%' then item := 'the plan door no longer asks the key log'; return next; end if;
  -- the send gate (his word 22 Dec 2026 22:36): the wall stands on every mail table that exists here, and still asks the rule
  foreach t in array array['mail_messages', 'mail_scheduled'] loop
    if to_regclass('public.' || t) is not null and not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = 'pqc_lock_send_wall262' and g.tgenabled = 'A') then
      item := t || ': the send wall is missing or not ENABLE ALWAYS'; return next; end if;
  end loop;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_lock_send_wall262';
  if pr is null or pr not like '%pqc_lock_send_check262%' or pr not like '%P0L62%' then item := 'the send wall no longer asks the rule or no longer refuses'; return next; end if;
  -- REVIEW FIX (found by the reverse test): a body of pqc_lock_must262 that always says no would open every company; it must still read the chosen mode
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_lock_must262';
  if pr is null or pr not like '%pqc_lock_settings262%' or pr not like '%s.mode = ''always''%' then item := 'the always rule no longer reads the mode the company chose'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_lock_dearmor262';
  if pr is null or pr not like '%^-----BEGIN PGP MESSAGE-----%' or pr not like '%-----END PGP MESSAGE-----$''%' or pr not like '%return null%' then item := 'the whole-body reader no longer demands one locked block and nothing else'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_lock_send_check262';
  if pr is null or pr not like '%pqc_lock_dearmor262%' or pr not like '%rcpt256 @> want%' or pr not like '%always_files%' then item := 'the send rule lost the whole-body check, the recipient check or the file check'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_lock_policy_premium262';
  if pr is null or pr like '%business_max%' then item := 'the Premium lock policy is mixed with Max'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'pqc_lock_policy_max262';
  if pr is null or pr like '%business_premium%' then item := 'the Max lock policy is mixed with Premium'; return next; end if;
end;
$$;

do $acl$
declare f text;
begin
  for f in select p.oid::regprocedure::text from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^pqc_lock_.*262$' loop
    execute 'revoke all on function ' || f || ' from public, anon, authenticated, service_role';
  end loop;
  foreach f in array array['pqc_lock_plan262(uuid,uuid,text[])', 'pqc_lock_record262(uuid,uuid,jsonb,bigint,text,text,bigint,smallint[])', 'pqc_lock_receipt262(uuid,uuid,bigint)',
                           'pqc_lock_mode262(uuid)', 'pqc_lock_mode_set262(uuid,uuid,text)', 'pqc_lock_words262(text)', 'pqc_lock_counts262()', 'pqc_lock_verify262(uuid)',
                           'pqc_lock_drift262()', 'pqc_lock_audit262()', 'pqc_lock_wall_drift262()',
                           'pqc_lock_send_gate262(uuid,uuid,text,text,text[],boolean,integer)', 'pqc_lock_must262(uuid)'] loop
    execute 'grant execute on function public.' || f || ' to service_role';
  end loop;
end
$acl$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. THE DDL GUARD
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.pqc_lock_ddl262() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; v text;
begin
  if coalesce(current_setting('anexo.e262_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity in ('public.pqc_lock_ledger262', 'public.pqc_lock_settings262'))
         or (r.object_type = 'function' and r.object_identity ~ '^public\.pqc_lock_[a-z_]+262\(') or (r.object_type = 'trigger' and r.object_identity ~ 'pqc_lock_.*262') then
        raise exception 'E262 guard: % may not be dropped; disable the event trigger pqc_lock_ddl262_drop on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  if to_regprocedure('public.pqc_lock_wall_drift262()') is not null and to_regclass('public.pqc_lock_settings262') is not null then
    select string_agg(d.item, '; ') into v from public.pqc_lock_wall_drift262() d;
    if v is not null then raise exception 'E262 guard: this statement would open a wall of the mail lock (%); it is refused', v using errcode = '42501'; end if;
  end if;
end;
$$;
revoke all on function public.pqc_lock_ddl262() from public, anon, authenticated, service_role;
do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'pqc_lock_ddl262') then
      create event trigger pqc_lock_ddl262 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER', 'DROP TRIGGER',
        'CREATE FUNCTION', 'ALTER FUNCTION') execute function public.pqc_lock_ddl262();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'pqc_lock_ddl262_drop') then
      create event trigger pqc_lock_ddl262_drop on sql_drop execute function public.pqc_lock_ddl262();
    end if;
    execute 'alter event trigger pqc_lock_ddl262 enable';
    execute 'alter event trigger pqc_lock_ddl262_drop enable';
  exception when insufficient_privilege then
    raise notice 'E262: the database owner may not make event triggers here; the walls stand without the DDL guard (the census watches them)';
  end;
end
$et$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. SELFTEST (every write undone with SQLSTATE P0E62)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e262_ok(p_ok boolean, p_what text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'E262 selftest FAILED: %', p_what; end if;
end;
$$;
create or replace function pg_temp.e262_pkt(p_tag integer, p_body bytea) returns bytea language plpgsql as $$
begin
  return set_byte('\x00'::bytea, 0, 192 | p_tag) || '\xff'::bytea || int4send(length(p_body)) || p_body;
end;
$$;
create or replace function pg_temp.e262_key(p_addr text, p_sub integer, p_time bigint, p_fill text) returns bytea language plpgsql as $$
declare s bytea := '\x06001b0a00000000'::bytea; b1 bytea; b2 bytea;
begin
  b1 := '\x06'::bytea || int4send(p_time::integer) || set_byte('\x00'::bytea, 0, 30) || int4send(public.pqc_alg_len260(30)) || decode(repeat(p_fill, public.pqc_alg_len260(30)), 'hex');
  b2 := '\x06'::bytea || int4send(p_time::integer) || set_byte('\x00'::bytea, 0, p_sub) || int4send(public.pqc_alg_len260(p_sub)) || decode(repeat('b2', public.pqc_alg_len260(p_sub)), 'hex');
  return pg_temp.e262_pkt(6, b1) || pg_temp.e262_pkt(2, s) || pg_temp.e262_pkt(13, convert_to('<' || p_addr || '>', 'UTF8')) || pg_temp.e262_pkt(2, s) || pg_temp.e262_pkt(14, b2) || pg_temp.e262_pkt(2, s);
end;
$$;
do $test$
declare t bigint := extract(epoch from now())::bigint - 100; tag text := substr(replace(gen_random_uuid()::text, '-', ''), 1, 10); seeded boolean := true;
        owner_ uuid := gen_random_uuid(); member_ uuid := gen_random_uuid(); stranger_ uuid := gen_random_uuid(); o1 uuid := gen_random_uuid(); o2 uuid := gen_random_uuid();
        d1 uuid := gen_random_uuid(); a1 uuid := gen_random_uuid(); a2 uuid := gen_random_uuid(); addr text; addr2 text; j jsonb; p jsonb; r jsonb; fp1 text; now_s bigint; m256 text := repeat('ab', 32);
        m512 text := repeat('cd', 64); refused boolean; k2 bytea; bin bytea; arm text; st_ text; gt jsonb;
begin
  bin := convert_to('e262 locked bytes ' || tag, 'UTF8'); m256 := encode(sha256(bin), 'hex');
  arm := E'-----BEGIN PGP MESSAGE-----\n\n' || encode(bin, 'base64') || E'\n-----END PGP MESSAGE-----\n';
  -- the pure part
  perform pg_temp.e262_ok(public.pqc_lock_policy_premium262() ->> 'plan' = 'business_premium' and public.pqc_lock_policy_max262() ->> 'plan' = 'business_max'
                          and public.pqc_lock_policy_premium262() <> public.pqc_lock_policy_max262(), 'Premium and Max have their own lock policies');
  perform pg_temp.e262_ok((public.pqc_lock_policy_max262() ->> 'plan_life_s')::int = 30 and (public.pqc_lock_policy_premium262() ->> 'plan_life_s')::int = 120, 'Max 30 seconds, Premium 120 seconds');
  perform pg_temp.e262_ok(public.pqc_lock_policy262(null) is null, 'REFUSED: no company, no lock policy');
  perform pg_temp.e262_ok(public.pqc_lock_mode_ok262('always') and public.pqc_lock_mode_ok262('off') and not public.pqc_lock_mode_ok262('sometimes') and not coalesce(public.pqc_lock_mode_ok262(null), false),
                          'REFUSED: a mode that does not exist');
  perform pg_temp.e262_ok(public.pqc_lock_addr_ok262('a@b.co') and not public.pqc_lock_addr_ok262('a b@c.co') and not public.pqc_lock_addr_ok262('a@b') and not public.pqc_lock_addr_ok262('x<y>@z.co')
                          and not public.pqc_lock_addr_ok262('a@b.co,c@d.co'), 'REFUSED: an address with a space, no domain, brackets or a list');
  perform pg_temp.e262_ok(public.pqc_lock_words262('key_changed') !~* '(rfc|ml-kem|x25519|sha|hash|ocb|aes)' and public.pqc_lock_words262('nonsense') <> '', 'plain words, no technology word');
  perform pg_temp.e262_ok((public.pqc_lock_plan262(gen_random_uuid(), gen_random_uuid(), array['a@b.co']) ->> 'reason') = 'not_allowed', 'REFUSED: a company without Premium or Max');
  begin
    perform set_config('anexo.e262_door', 'lock', true);
    insert into public.pqc_lock_ledger262 (org_id, n, kind, actor, prev256, prev512, h256, h512) values (gen_random_uuid(), 1, 'refused', gen_random_uuid(), repeat('0', 64), repeat('0', 128), repeat('0', 64), repeat('0', 128));
    refused := false;
  exception when others then refused := true;
  end;
  perform set_config('anexo.e262_door', '', true);
  perform pg_temp.e262_ok(refused, 'REFUSED: a line written past its door or with false hashes');
  addr := 'lock@e262-' || tag || '.example.com'; addr2 := 'nokey@e262-' || tag || '.example.com';
  begin
    begin
      insert into auth.users (id, email) values (owner_, 'e262.owner.' || tag || '@anexomail.com'), (member_, 'e262.member.' || tag || '@anexomail.com'), (stranger_, 'e262.stranger.' || tag || '@anexomail.com');
      insert into public.organisations (id, name, slug, owner_id) values (o1, 'E262 selftest ' || tag, 'e262-' || tag, owner_), (o2, 'E262 selftest b ' || tag, 'e262b-' || tag, stranger_);
      insert into public.entitlement_state (user_id, plan, active_until) values (owner_, 'business_max', null), (stranger_, 'business', null);
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, owner_, 'e262.owner.' || tag || '@anexomail.com', 'owner', 'active') on conflict do nothing;
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, member_, 'e262.member.' || tag || '@anexomail.com', 'member', 'active') on conflict do nothing;
      insert into public.org_members (org_id, user_id, email, role, status) values (o2, stranger_, 'e262.stranger.' || tag || '@anexomail.com', 'owner', 'active') on conflict do nothing;
      insert into public.org_domains (id, org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok, verified_at) values (d1, o1, 'e262-' || tag || '.example.com', 'verified', true, true, true, true, true, now());
      insert into public.org_addresses (id, org_id, domain_id, local_part, address, kind, owner_user_id, active) values (a1, o1, d1, 'lock', addr, 'mailbox', member_, true);
      insert into public.org_addresses (id, org_id, domain_id, local_part, address, kind, owner_user_id, active) values (a2, o1, d1, 'nokey', addr2, 'mailbox', owner_, true);
    exception when others then
      seeded := false; raise notice 'E262 selftest: the live tables refused made-up rows (%); the data part is skipped', sqlerrm;
    end;
    if seeded and public.pqc_lock_policy262(o1) is null then seeded := false; raise notice 'E262 selftest: the package of the made-up company is not read here; the data part is skipped'; end if;
    if seeded then
      j := public.pqc_key_publish260(o1, member_, a1, pg_temp.e262_key(addr, 36, t, 'a1')); fp1 := j ->> 'fp';
      perform pg_temp.e262_ok((j ->> 'ok')::boolean, 'a key to lock for: ' || j::text);
      -- MODE: the default, a member may not change it, the owner may, every change a line
      perform pg_temp.e262_ok(public.pqc_lock_mode262(o1) = 'when_every_key', 'the default mode of Max');
      perform pg_temp.e262_ok(public.pqc_lock_mode_set262(o1, member_, 'always') ->> 'reason' = 'not_manager', 'REFUSED: a member changes the mode');
      perform pg_temp.e262_ok(public.pqc_lock_mode_set262(o1, owner_, 'sometimes') ->> 'reason' = 'bad_mode', 'REFUSED: a mode that does not exist');
      j := public.pqc_lock_mode_set262(o1, owner_, 'always');
      perform pg_temp.e262_ok((j ->> 'ok')::boolean and (j ->> 'changed')::boolean and public.pqc_lock_mode262(o1) = 'always', 'the owner sets always: ' || j::text);
      perform pg_temp.e262_ok(not (public.pqc_lock_mode_set262(o1, owner_, 'always') ->> 'changed')::boolean, 'the same mode again writes nothing');
      -- PLAN
      perform pg_temp.e262_ok(public.pqc_lock_plan262(o1, stranger_, array[addr]) ->> 'reason' = 'not_member', 'REFUSED: a stranger plans a lock');
      perform pg_temp.e262_ok(not exists (select 1 from public.pqc_lock_ledger262 l where l.actor = stranger_), 'a stranger never adds a line to the chain of a company');
      perform pg_temp.e262_ok(public.pqc_lock_plan262(o1, member_, array['bad address']) ->> 'reason' = 'bad_address', 'REFUSED: a bad address');
      perform pg_temp.e262_ok(public.pqc_lock_plan262(o1, member_, '{}') ->> 'reason' = 'no_recipient', 'REFUSED: nobody');
      perform pg_temp.e262_ok(public.pqc_lock_plan262(o1, member_, array(select 'p' || g || '@x.example.com' from generate_series(1, 101) g)) ->> 'reason' = 'too_many', 'REFUSED: 101 people');
      p := public.pqc_lock_plan262(o1, member_, array[upper(addr), addr, addr2]);
      perform pg_temp.e262_ok((p ->> 'ok')::boolean and jsonb_array_length(p -> 'recipients') = 1 and p -> 'missing' = to_jsonb(array[addr2]) and not (p ->> 'lockable')::boolean
                              and not (p ->> 'send_unlocked_allowed')::boolean and (p ->> 'max_age_s')::int = 30, 'MAX: one key, one missing, named; 30 second plan: ' || (p - 'recipients')::text);
      perform pg_temp.e262_ok(p #>> '{recipients,0,fp}' = fp1 and (p #>> '{recipients,0,line_seq}')::bigint > 0, 'the plan carries the key and its log line');
      -- RECORD
      now_s := (p ->> 'as_of')::bigint;
      r := public.pqc_lock_record262(o1, member_, jsonb_build_array(jsonb_build_object('address', addr, 'fp', fp1, 'ver', 1)), now_s, m256, m512, 4242, array[36]::smallint[]);
      perform pg_temp.e262_ok((r ->> 'ok')::boolean and (r ->> 'locked_for')::int = 1, 'a lock is recorded: ' || r::text);
      perform pg_temp.e262_ok((select l.rcpt256[1] = public.pqc_addr256_260(addr) and l.aead = 'ocb' and l.cipher = 'aes256' and l.msg512 = m512 and position(addr in public.pqc_lock_text262(l)) = 0
                               from public.pqc_lock_ledger262 l where l.org_id = o1 and l.n = (r ->> 'line')::bigint), 'the line holds only the hash of the address, never the address');
      -- THE SEND GATE (his word 22 Dec 2026 22:36): this company chose always
      perform pg_temp.e262_ok(public.pqc_lock_must262(o1) and not public.pqc_lock_must262(o2) and not coalesce(public.pqc_lock_must262(null), false), 'only the company that chose always must lock');
      gt := public.pqc_lock_send_check262(o1, member_, arm, null, array[upper(addr)], false, 900);
      perform pg_temp.e262_ok((gt ->> 'ok')::boolean and (gt ->> 'must')::boolean and (gt ->> 'line')::bigint = (r ->> 'line')::bigint, 'the locked mail passes the gate: ' || gt::text);
      perform pg_temp.e262_ok(public.pqc_lock_send_check262(o1, member_, replace(arm, E'\n', E'\r\n'), '', array[addr], false, null) ->> 'ok' = 'true', 'the same block with other line ends passes');
      perform pg_temp.e262_ok(public.pqc_lock_send_check262(o1, member_, 'Dear Sir, the plan is attached.', null, array[addr], false, 900) ->> 'reason' = 'always_unlocked', 'REFUSED: a plain mail in the mode always');
      perform pg_temp.e262_ok(public.pqc_lock_send_check262(o1, member_, 'PS: the password is 1234' || E'\n' || arm, null, array[addr], false, 900) ->> 'reason' = 'always_unlocked'
                              and public.pqc_lock_send_check262(o1, member_, arm || 'PS: the password is 1234', null, array[addr], false, 900) ->> 'reason' = 'always_unlocked',
                              'REFUSED: plain words before or after the locked block');
      perform pg_temp.e262_ok(public.pqc_lock_send_check262(o1, member_, arm, '<p>plain copy</p>', array[addr], false, 900) ->> 'reason' = 'always_unlocked', 'REFUSED: a web part beside the locked block');
      perform pg_temp.e262_ok(public.pqc_lock_send_check262(o1, member_, arm, null, array[addr], true, 900) ->> 'reason' = 'always_files', 'REFUSED: a file beside the locked block');
      perform pg_temp.e262_ok(public.pqc_lock_send_check262(o1, member_, arm, null, array[addr, addr2], false, 900) ->> 'reason' = 'always_other_people', 'REFUSED: one more person than the mail was locked for');
      perform pg_temp.e262_ok(public.pqc_lock_send_check262(o1, member_, E'-----BEGIN PGP MESSAGE-----\n\n' || encode(convert_to('made by somebody else', 'UTF8'), 'base64') || E'\n-----END PGP MESSAGE-----', null,
                                array[addr], false, 900) ->> 'reason' = 'always_not_recorded', 'REFUSED: a block that looks locked and is not in the record');
      perform pg_temp.e262_ok(public.pqc_lock_send_check262(o1, owner_, arm, null, array[addr], false, 900) ->> 'reason' = 'always_not_recorded'
                              and public.pqc_lock_send_check262(o1, null, arm, null, array[addr], false, null) ->> 'ok' = 'true', 'REFUSED: a mail another person locked; the wall (no sender) reads the company record');
      perform pg_temp.e262_ok(public.pqc_lock_send_check262(o1, member_, arm, null, '{}', false, 900) ->> 'reason' = 'no_recipient', 'REFUSED: nobody to send to');
      perform pg_temp.e262_ok(public.pqc_lock_send_check262(o2, stranger_, 'plain', '<p>x</p>', array['a@b.co'], true, 900) = jsonb_build_object('ok', true, 'must', false), 'a company that did not choose always is untouched');
      gt := public.pqc_lock_send_gate262(o1, member_, 'plain', null, array[addr], false, 900); gt := public.pqc_lock_send_gate262(o1, member_, 'plain again', null, array[addr], false, 900);
      perform pg_temp.e262_ok(gt ->> 'reason' = 'always_unlocked' and gt ->> 'words' !~* '(rfc|pgp|armor|sha|hash|ocb|aes)' and (gt ->> 'must')::boolean
                              and (select count(*) from public.pqc_lock_ledger262 l where l.org_id = o1 and l.kind = 'refused' and l.reason = 'always_unlocked') = 1, 'the door answers plain words; two refusals, ONE line');
      if to_regclass('public.mail_messages') is not null then
        st_ := null;
        begin execute 'insert into public.mail_messages (org_id, thread_id, direction, body_text, to_addrs) values ($1, gen_random_uuid(), ''out'', ''plain words'', $2)' using o1, array[addr];
        exception when others then get stacked diagnostics st_ = returned_sqlstate; end;
        perform pg_temp.e262_ok(st_ = 'P0L62', 'REFUSED BY THE WALL: an unlocked mail written straight into the mail table (got ' || coalesce(st_, 'no refusal') || ')');
        st_ := null;
        begin execute 'insert into public.mail_messages (org_id, thread_id, direction, body_text, to_addrs) values ($1, gen_random_uuid(), ''out'', $3, $2)' using o1, array[addr], arm;
        exception when others then get stacked diagnostics st_ = returned_sqlstate; end;
        perform pg_temp.e262_ok(st_ is distinct from 'P0L62', 'the wall lets the locked mail through');
        st_ := null;
        begin execute 'insert into public.mail_messages (org_id, thread_id, direction, body_text, to_addrs) values ($1, gen_random_uuid(), ''in'', ''an incoming plain mail'', $2)' using o1, array[addr];
        exception when others then get stacked diagnostics st_ = returned_sqlstate; end;
        perform pg_temp.e262_ok(st_ is distinct from 'P0L62', 'the wall never touches incoming mail');
        st_ := null;
        begin execute 'insert into public.mail_messages (org_id, thread_id, direction, body_text, to_addrs) values ($1, gen_random_uuid(), ''out'', ''plain words'', $2)' using o2, array[addr];
        exception when others then get stacked diagnostics st_ = returned_sqlstate; end;
        perform pg_temp.e262_ok(st_ is distinct from 'P0L62', 'the wall never touches a company that did not choose always');
      end if;
      if to_regclass('public.mail_scheduled') is not null then
        st_ := null;
        begin execute 'insert into public.mail_scheduled (org_id, user_id, "to", body) values ($1, $2, $3, ''plain words'')' using o1, member_, addr;
        exception when others then get stacked diagnostics st_ = returned_sqlstate; end;
        perform pg_temp.e262_ok(st_ = 'P0L62', 'REFUSED BY THE WALL: an unlocked mail put on hold for later');
        st_ := null;
        begin execute 'insert into public.mail_scheduled (org_id, user_id, "to", body, attachment_ids) values ($1, $2, $3, $4, array[gen_random_uuid()])' using o1, member_, addr, arm;
        exception when others then get stacked diagnostics st_ = returned_sqlstate; end;
        perform pg_temp.e262_ok(st_ = 'P0L62', 'REFUSED BY THE WALL: a locked mail on hold with a file');
        st_ := null;
        begin execute 'insert into public.mail_scheduled (org_id, user_id, "to", body) values ($1, $2, $3, $4)' using o1, member_, 'Lock <' || addr || '>', arm;
        exception when others then get stacked diagnostics st_ = returned_sqlstate; end;
        perform pg_temp.e262_ok(st_ is distinct from 'P0L62', 'the wall lets a locked mail on hold through');
      end if;
      perform pg_temp.e262_ok(public.pqc_lock_record262(o1, member_, jsonb_build_array(jsonb_build_object('address', addr, 'fp', repeat('0', 64))), now_s, m256, m512, 1, array[36]::smallint[]) ->> 'reason' = 'key_changed',
                              'REFUSED: a key that is not the key of this address this second');
      perform pg_temp.e262_ok(public.pqc_lock_record262(o1, member_, jsonb_build_array(jsonb_build_object('address', addr, 'fp', fp1)), now_s - 31, m256, m512, 1, array[36]::smallint[]) ->> 'reason' = 'plan_old',
                              'REFUSED (MAX): keys looked up 31 seconds ago');
      perform pg_temp.e262_ok(public.pqc_lock_record262(o1, member_, jsonb_build_array(jsonb_build_object('address', addr, 'fp', fp1)), now_s + 60, m256, m512, 1, array[36]::smallint[]) ->> 'reason' = 'plan_old',
                              'REFUSED: keys from the future');
      perform pg_temp.e262_ok(public.pqc_lock_record262(o1, member_, jsonb_build_array(jsonb_build_object('address', addr, 'fp', fp1)), now_s, 'x', m512, 1, array[36]::smallint[]) ->> 'reason' = 'bad_lock'
                              and public.pqc_lock_record262(o1, member_, jsonb_build_array(jsonb_build_object('address', addr, 'fp', fp1)), now_s, m256, m512, 1, array[9]::smallint[]) ->> 'reason' = 'bad_lock',
                              'REFUSED: a lock record with a false hash or an old algorithm');
      perform pg_temp.e262_ok((select count(*) from public.pqc_lock_ledger262 l where l.org_id = o1 and l.kind = 'refused' and l.reason = 'bad_lock') = 1, 'two refusals of one reason: ONE line');
      -- REVOKE between plan and record: the record refuses (his word: closed at once)
      perform public.pqc_key_revoke260(o1, member_, (select k.id from public.pqc_keys260 k where k.fp = fp1 and k.state = 'active'), 'selftest');
      perform pg_temp.e262_ok(public.pqc_lock_record262(o1, member_, jsonb_build_array(jsonb_build_object('address', addr, 'fp', fp1)), now_s, m256, m512, 1, array[36]::smallint[]) ->> 'reason' = 'key_changed',
                              'REFUSED: the key was revoked after the plan; nothing may leave');
      perform pg_temp.e262_ok(jsonb_array_length(public.pqc_lock_plan262(o1, member_, array[addr]) -> 'recipients') = 0, 'a revoked key is never planned again');
      -- RECEIPT, VERIFY, the walls
      perform pg_temp.e262_ok((public.pqc_lock_receipt262(o1, member_, (r ->> 'line')::bigint) ->> 'ok')::boolean and (public.pqc_lock_receipt262(o1, owner_, (r ->> 'line')::bigint) ->> 'ok')::boolean
                              and public.pqc_lock_receipt262(o1, stranger_, (r ->> 'line')::bigint) ->> 'reason' = 'not_found', 'the sender and the owner read the receipt, a stranger never');
      perform pg_temp.e262_ok((public.pqc_lock_verify262(o1) ->> 'ok')::boolean, 'the chain of the company verifies');
      begin update public.pqc_lock_ledger262 set size = 1 where org_id = o1; refused := false; exception when others then refused := true; end;
      perform pg_temp.e262_ok(refused, 'REFUSED: a line is changed');
      begin delete from public.pqc_lock_settings262 where org_id = o1; refused := false; exception when others then refused := true; end;
      perform pg_temp.e262_ok(refused, 'REFUSED: a mode setting is removed');
      begin update public.pqc_lock_settings262 set mode = 'off' where org_id = o1; refused := false; exception when others then refused := true; end;
      perform pg_temp.e262_ok(refused, 'REFUSED: a mode changed past its door');
      perform pg_temp.e262_ok(not exists (select 1 from public.pqc_lock_drift262() d where d.subject like o1::text || '%'), 'no drift for the test company');
      -- a company that is not Premium or Max
      perform pg_temp.e262_ok(public.pqc_lock_plan262(o2, stranger_, array[addr]) ->> 'reason' = 'not_allowed', 'REFUSED: Business may not lock');
    end if;
    raise exception using errcode = 'P0E62', message = 'E262 selftest rollback';
  exception when sqlstate 'P0E62' then null;
  end;
  raise notice 'E262 selftest passed%', case when seeded then ' (data part included)' else '' end;
end
$test$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. THE INSTALL LINE, then the walls must stand
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $led$
declare h text; h5 text;
begin
  select encode(sha256(convert_to(string_agg(p.prosrc, E'\n' order by p.proname), 'UTF8')), 'hex'), encode(sha512(convert_to(string_agg(p.prosrc, E'\n' order by p.proname), 'UTF8')), 'hex') into h, h5
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname in ('pqc_lock_plan262', 'pqc_lock_record262', 'pqc_lock_guard262', 'pqc_lock_append262', 'pqc_lock_send_check262', 'pqc_lock_send_wall262');
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is not null
     and not exists (select 1 from public.org_system_ledger225 l where l.kind = 'pqc.lock.install' and l.payload ->> 'doors_sha256' = h) then
    perform public.org_ledger_append225('pqc.lock.install', 'E262', jsonb_build_object('doors_sha256', h, 'doors_sha512', h5,
      'what', 'post-quantum mail lock (RFC 9980) for Business Premium and Business Max, each with its own policy; every lock a chained line'));
  end if;
end
$led$;
do $sw$ begin perform set_config('anexo.e262_install', 'off', false); end $sw$;
do $fin$
declare v text;
begin
  select string_agg(d.item, '; ') into v from public.pqc_lock_wall_drift262() d;
  if v is not null then raise exception 'E262: a wall does not stand after the install: %', v; end if;
end
$fin$;
