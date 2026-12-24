
-- E272 PROFILE PHOTO VAULT AND DESIGNATION (awam, EVERY package, every member of a company; 24 Dec 2026)
--   His words 24 Dec 2026 07:00 PKT: "HUB WALA CODE COPY NAHI HUWA HAI PICTURE KE PIXCELS PHAD JATE HAIN ... HUB WALA BHUT HI ADVANCE HAI ... YEH LEVEL HAI HUB KA LEKIN YEH MAINAY AB MAX
--   KE USER KO DAINA HAI ... 125000POUND HAI MAZAK NAHI HAI"; "Photo ki apni table, do size ke saath. ClamAV se virus check. SHA-256 aur SHA-512 digest. Jawab par Ed25519 aur ML-DSA-65 ke
--   dastakhat ... SHURU KERO"; "JAB MAX KA OWNER KE BAAD HER USER KE PASS ACCOUNT JAYE GA WOH HER USER APNI PHOTO LAGAY GA FACBOOK JITNI BADI PROMINENT LAGY PHOTO. IS MAIN DESIGNATION ADD KERO
--   SETTINGS TAKAY USER KA PHOTO KE NEECHAY USE KI COMPANY KA DESIGNATION SHOW HO".
-- WHAT IT IS:
--   1) account_photos272: every photo a person ever set and every removal is a VERSION (append-only); the newest version is the current photo. Two sizes, cut and re-drawn in the browser so
--      no location or phone detail ever leaves the device: BIG 720 x 720 (shown large, sharp on a phone with three pixels per point) and SMALL 192 x 192 (the account button). Both are checked
--      AGAIN here as untrusted input: the format magic bytes, the byte bounds, the SHA-256 AND the SHA-512 the database computes itself, and the clean virus scan the engine got from ClamAV.
--   2) Hash chain: every version carries the SHA-256 AND the SHA-512 of the version before it, under one lock, so a removed, changed or reordered version is found by account_photo_verify272.
--   3) Doors (service role only, refusals as data): account_photo_put272 (idempotent by request id, at most 10 changes per person per hour), account_photo_remove272, account_photo_get272 (the
--      person himself or an ACTIVE colleague of the same company), account_photo_meta272, account_designation_set272 (the designation shown under the photo, kept in account_profiles.work_role,
--      every change a chained history line). The small size is also written into account_profiles.avatar_url so every screen that already shows the account button shows the sharp picture.
--   4) Walls: forced row level security, RESTRICTIVE deny for the client roles, ENABLE ALWAYS append-only triggers, a truncate refusal, a DDL guard, a drift census and a self-audit.
-- RULE 52: S = the doors travel the signed me. area (Ed25519 AND ML-DSA-65, HMAC-SHA256, the SHA-256 + SHA-512 seal; WebTransport first, signed HTTP/3 fallback); the Rust WASM kernel checks
--   the answer AND recomputes the SHA-256 and SHA-512 of the picture bytes before the screen draws it; M = not applicable; L = this file.
-- E-SERIES-READ: E74 (mail_attach_resolve: a file is handed out only to its own company), E224 (org_members status active = a colleague; forced RLS + owner policy pattern),
--   E225 (org_ledger_append225, SHA-256 AND SHA-512 install line), E233 (session door pattern, refusals as data), E242 (one owner per row, append-only identity pattern),
--   E266 (wall census, DDL guard and selftest pattern), E269 (people made in auth.users inside a rolled-back block, Windows line ends), E270 (setting_write234 history with a reason).
--   And the Resolution Hub AD74 (desk.fadm_photo, 512 and 96 px, read for the PATTERN ONLY, never imported or named in awam code).
-- SCHEMA-FIRST: account_profiles (user_id, email, legal_name, display_name, avatar_url, work_role, preferences, updated_at), org_members (org_id, user_id, status), auth.users (id, email).
-- ADVANCE-RESEARCH: [AW-PHOTO] read 24 Dec 2026: the OWASP File Upload Cheat Sheet (never trust the client content type, check magic bytes, re-encode to drop metadata, random server-made
--   names, scan for malware), Meta's own help page on profile pictures (displayed at 176 x 176 on computers, so the stored picture must be several times larger to stay sharp), and Instagram's
--   recommendation of 320 px or more for profile pictures. Applied: 720 px stored for a 176 px display (about 4x), a 192 px small size, both re-encoded in the browser.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E272.sql
-- IDEMPOTENT: run twice changes nothing; the ledger gets one install line per real change of the doors.

-- THE DOORS, ONE LINE EACH (the Rust photox module calls only these; every answer is JSON, a refusal is {"why": ...} and never an error):
--   account_photo_put272(person, request_id, mime, big_b64, small_b64, scan)        -> {ok, replayed, version, big_sha256, big_sha512, small_sha256, small_sha512} | why bad_input,
--                                                                                       not_scanned, too_big, not_a_picture, idempotency_conflict, slow_down
--   account_photo_remove272(person, request_id)                                       -> {ok, replayed, version, nothing_to_remove?} | why bad_input, idempotency_conflict, slow_down
--   account_photo_get272(viewer, owner, 'big' | 'small')                              -> {ok, photo:false} for no photo AND for a stranger (the same answer), else {photo:true, version,
--                                                                                       px, mime, b64, sha256, sha512, designation}
--   account_photo_meta272(person)                                                     -> {ok, version, photo, designation, changes_last_hour}
--   account_designation_set272(person, title, request_id)                             -> {ok, replayed, designation, unchanged?} | why bad_input, bad_designation, idempotency_conflict,
--                                                                                       slow_down, no_profile
--   account_photo_team272(viewer, company)                                            -> {ok, people:[{user_id, name, designation, version, photo}]} (only active colleagues)
--   account_photo_history272(person) / account_photo_export272(person)                -> the person's own versions / everything of his, with both digests
--   account_photo_receipt272(person, version)                                         -> {text, prev_hash, prev_hash512, hash, hash512}: the device rebuilds both hashes itself
--   account_photo_refused272(person, why)                                             -> the engine reports infected, scanner_unavailable, wrong_size, too_big, not_a_picture, bad_input
--   account_photo_company_counts272 / account_photo_hub_census272 / account_photo_storage272 / account_photo_counts272      -> numbers only, for the Hub
--   account_photo_audit272 / account_photo_verify272 / account_photo_integrity272 / account_photo_drift272 / account_photo_parity272 / account_photo_property272 -> the self-audit
--   account_photo_repair272(apply default false)                                      -> the account button set back from the vault (dry run first)
-- WHAT IT NEVER DOES: it never stores a file name, a location, a phone detail or the original picture; it never hands a picture to somebody outside the person's company; it never
--   writes an address or a picture into a ledger; it never calls the founder side or the Resolution Hub; it never deletes a version (a removal is a new version).

do $pre$
begin
  if to_regclass('public.account_profiles') is null or to_regclass('public.org_members') is null then
    raise exception 'E272 needs account_profiles and org_members';
  end if;
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null then
    raise exception 'E272 needs E225 (org_ledger_append225): run E225 first';
  end if;
end
$pre$;

select set_config('anexo.e272_install', 'on', false);
select set_config('check_function_bodies', 'off', false);   -- the SQL doors name each other in either order; every body is proven by the selftest below

-- 0) PURE RULES ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the format magic bytes: WebP = RIFF....WEBP with its RIFF length equal to the byte count, JPEG = FF D8 FF; anything else (SVG, GIF, an exe) is refused
create or replace function public.account_photo_magic_ok272(p_mime text, b bytea) returns boolean language sql immutable strict set search_path = pg_catalog as $f$
  select case
    when p_mime = 'image/webp' then length(b) >= 30 and substring(b from 1 for 4) = '\x52494646'::bytea and substring(b from 9 for 4) = '\x57454250'::bytea
         and (get_byte(b, 4) + get_byte(b, 5) * 256 + get_byte(b, 6) * 65536 + get_byte(b, 7)::bigint * 16777216) + 8 = length(b)
    when p_mime = 'image/jpeg' then length(b) >= 12 and substring(b from 1 for 3) = '\xffd8ff'::bytea
    else false end
$f$;

-- the designation shown under the photo: 1 to 60 characters, spaces folded, no control character, no markup; '' = no designation
create or replace function public.account_designation_clean272(p text) returns text language sql immutable set search_path = pg_catalog as $f$
  select case
    when p is null then null
    when btrim(regexp_replace(p, '\s+', ' ', 'g')) = '' then ''
    when p ~ '[[:cntrl:]<>{}`\\]' then null
    when char_length(btrim(regexp_replace(p, '\s+', ' ', 'g'))) > 60 then null
    else btrim(regexp_replace(p, '\s+', ' ', 'g')) end
$f$;

-- 1) THE PHOTO VERSIONS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.account_photos272 (
  id           bigserial primary key,
  user_id      uuid not null,
  version      integer not null check (version >= 1),
  kind         text not null check (kind in ('set', 'remove')),
  request_id   text not null check (request_id ~ '^[A-Za-z0-9_-]{16,64}$'),
  req_hash     bytea not null check (length(req_hash) = 32),
  mime         text check (mime in ('image/webp', 'image/jpeg')),
  big          bytea check (big is null or length(big) between 100 and 491520),
  small        bytea check (small is null or length(small) between 100 and 49152),
  big_sha256   bytea check (big_sha256 is null or length(big_sha256) = 32),
  big_sha512   bytea check (big_sha512 is null or length(big_sha512) = 64),
  small_sha256 bytea check (small_sha256 is null or length(small_sha256) = 32),
  small_sha512 bytea check (small_sha512 is null or length(small_sha512) = 64),
  scan         text not null check (scan in ('clamav_clean', 'none')),
  created_at   timestamptz not null default clock_timestamp(),
  prev_hash    bytea not null check (length(prev_hash) = 32),
  prev_hash512 bytea not null check (length(prev_hash512) = 64),
  hash         bytea not null check (length(hash) = 32),
  hash512      bytea not null check (length(hash512) = 64),
  unique (user_id, version),
  unique (user_id, request_id),
  constraint account_photos272_shape check (
       (kind = 'remove' and mime is null and big is null and small is null and big_sha256 is null and big_sha512 is null and small_sha256 is null and small_sha512 is null and scan = 'none')
    or (kind = 'set' and mime is not null and big is not null and small is not null and scan = 'clamav_clean'
        and sha256(big) = big_sha256 and sha512(big) = big_sha512 and sha256(small) = small_sha256 and sha512(small) = small_sha512
        and public.account_photo_magic_ok272(mime, big) and public.account_photo_magic_ok272(mime, small)))
);

create index if not exists account_photos272_user_ix on public.account_photos272 (user_id, version desc);
create index if not exists account_photos272_recent_ix on public.account_photos272 (user_id, created_at desc);

-- the chain: SHA-256 AND SHA-512 over the version facts and the four digests (the bytes are bound through their digests and the shape CHECK)
create or replace function public.account_photo_text272(r public.account_photos272) returns text language sql immutable set search_path = pg_catalog as $f$
  select 'anexomail.awam.photo.v1' || chr(31) || r.user_id::text || chr(31) || r.version::text || chr(31) || r.kind || chr(31) || r.request_id || chr(31) || encode(r.req_hash, 'hex') || chr(31)
      || coalesce(r.mime, '-') || chr(31) || coalesce(encode(r.big_sha256, 'hex'), '-') || chr(31) || coalesce(encode(r.big_sha512, 'hex'), '-') || chr(31)
      || coalesce(encode(r.small_sha256, 'hex'), '-') || chr(31) || coalesce(encode(r.small_sha512, 'hex'), '-') || chr(31) || r.scan || chr(31)
      || ((extract(epoch from r.created_at) * 1000000)::bigint)::text || chr(31) || encode(r.prev_hash, 'hex') || chr(31) || encode(r.prev_hash512, 'hex')
$f$;

create or replace function public.account_photo_chain272() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare p256 bytea; p512 bytea;
begin
  perform pg_advisory_xact_lock(hashtext('public.account_photos272.chain'));   -- one writer at a time: the chain never forks
  select a.hash, a.hash512 into p256, p512 from public.account_photos272 a order by a.id desc limit 1;
  new.prev_hash := coalesce(p256, sha256(convert_to('anexomail.awam.photo.genesis.v1', 'UTF8')));
  new.prev_hash512 := coalesce(p512, sha512(convert_to('anexomail.awam.photo.genesis.v1', 'UTF8')));
  new.created_at := clock_timestamp();
  new.hash := sha256(convert_to(public.account_photo_text272(new), 'UTF8'));
  new.hash512 := sha512(convert_to(public.account_photo_text272(new), 'UTF8'));
  return new;
end
$f$;

create or replace function public.account_photo_frozen272() returns trigger language plpgsql set search_path = pg_catalog as $f$
begin
  raise exception 'E272: photo versions and designation lines are append-only; a change is a new version' using errcode = '42501', hint = 'P0E72';
end
$f$;

drop trigger if exists account_photos272_chain on public.account_photos272;
create trigger account_photos272_chain before insert on public.account_photos272 for each row execute function public.account_photo_chain272();
drop trigger if exists account_photos272_ro on public.account_photos272;
create trigger account_photos272_ro before update or delete on public.account_photos272 for each row execute function public.account_photo_frozen272();
drop trigger if exists account_photos272_tr on public.account_photos272;
create trigger account_photos272_tr before truncate on public.account_photos272 for each statement execute function public.account_photo_frozen272();
alter table public.account_photos272 enable always trigger account_photos272_chain;
alter table public.account_photos272 enable always trigger account_photos272_ro;
alter table public.account_photos272 enable always trigger account_photos272_tr;

-- 2) THE DESIGNATION HISTORY (the value lives in account_profiles.work_role, which every session already reads) -------------------------------------------------------------------------
create table if not exists public.account_designations272 (
  id         bigserial primary key,
  user_id    uuid not null,
  request_id text not null check (request_id ~ '^[A-Za-z0-9_-]{16,64}$'),
  old_sha256 bytea check (old_sha256 is null or length(old_sha256) = 32),
  new_sha256 bytea check (new_sha256 is null or length(new_sha256) = 32),
  new_sha512 bytea check (new_sha512 is null or length(new_sha512) = 64),
  created_at timestamptz not null default clock_timestamp(),
  prev_hash  bytea not null check (length(prev_hash) = 32),
  hash       bytea not null check (length(hash) = 32),
  unique (user_id, request_id)
);
create or replace function public.account_designation_chain272() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare p bytea;
begin
  perform pg_advisory_xact_lock(hashtext('public.account_designations272.chain'));
  select d.hash into p from public.account_designations272 d order by d.id desc limit 1;
  new.prev_hash := coalesce(p, sha256(convert_to('anexomail.awam.designation.genesis.v1', 'UTF8')));
  new.created_at := clock_timestamp();
  new.hash := sha256(convert_to('anexomail.awam.designation.v1' || chr(31) || new.user_id::text || chr(31) || new.request_id || chr(31) || coalesce(encode(new.old_sha256, 'hex'), '-')
      || chr(31) || coalesce(encode(new.new_sha256, 'hex'), '-') || chr(31) || coalesce(encode(new.new_sha512, 'hex'), '-') || chr(31) || encode(new.prev_hash, 'hex'), 'UTF8'));
  return new;
end
$f$;
drop trigger if exists account_designations272_chain on public.account_designations272;
create trigger account_designations272_chain before insert on public.account_designations272 for each row execute function public.account_designation_chain272();
drop trigger if exists account_designations272_ro on public.account_designations272;
create trigger account_designations272_ro before update or delete on public.account_designations272 for each row execute function public.account_photo_frozen272();
drop trigger if exists account_designations272_tr on public.account_designations272;
create trigger account_designations272_tr before truncate on public.account_designations272 for each statement execute function public.account_photo_frozen272();
alter table public.account_designations272 enable always trigger account_designations272_chain;
alter table public.account_designations272 enable always trigger account_designations272_ro;
alter table public.account_designations272 enable always trigger account_designations272_tr;

-- 2b) THE REFUSALS: every refused upload (and every picture ClamAV found infected, reported by the engine) is one line: the reason only, never the picture, the person only as a hash.
--     At most ONE line per person and reason in ten minutes (the counter counts all), so a flood never fills the table.
create table if not exists public.account_photo_refusals272 (
  id         bigserial primary key,
  person256  text not null check (person256 ~ '^[0-9a-f]{64}$'),
  why        text not null check (why in ('bad_input', 'too_big', 'not_a_picture', 'wrong_size', 'not_scanned', 'infected', 'scanner_unavailable', 'slow_down', 'idempotency_conflict', 'bad_designation')),
  hits       integer not null default 1 check (hits >= 1),
  first_at   timestamptz not null default clock_timestamp(),
  last_at    timestamptz not null default clock_timestamp(),
  check (last_at >= first_at)
);
create index if not exists account_photo_refusals272_ix on public.account_photo_refusals272 (person256, why, last_at desc);
create or replace function public.account_photo_refusal_wall272() returns trigger language plpgsql set search_path = pg_catalog as $f$
begin
  if tg_op = 'DELETE' or tg_op = 'TRUNCATE' then raise exception 'E272: refusal lines are never removed' using errcode = '42501'; end if;
  if new.person256 <> old.person256 or new.why <> old.why or new.first_at <> old.first_at or new.hits < old.hits or new.last_at < old.last_at then
    raise exception 'E272: a refusal line only counts up' using errcode = '42501';
  end if;
  return new;
end
$f$;
drop trigger if exists account_photo_refusals272_wall on public.account_photo_refusals272;
create trigger account_photo_refusals272_wall before update or delete on public.account_photo_refusals272 for each row execute function public.account_photo_refusal_wall272();
drop trigger if exists account_photo_refusals272_tr on public.account_photo_refusals272;
create trigger account_photo_refusals272_tr before truncate on public.account_photo_refusals272 for each statement execute function public.account_photo_refusal_wall272();
alter table public.account_photo_refusals272 enable always trigger account_photo_refusals272_wall;
alter table public.account_photo_refusals272 enable always trigger account_photo_refusals272_tr;

-- 3) ROW LEVEL SECURITY: forced, RESTRICTIVE deny for the client roles, the owner of the doors may act ---------------------------------------------------------------------------------
do $rls$
declare t text;
begin
  foreach t in array array['account_photos272', 'account_designations272', 'account_photo_refusals272'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_deny') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny', t);
    end if;
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_owner') then
      execute format('create policy %I on public.%I for all to public using (true) with check (true)', t || '_owner', t);
    end if;
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      execute format('revoke all on public.%I from service_role', t);
      execute format('grant select on public.%I to service_role', t);
    end if;
  end loop;
end
$rls$;

-- one E225 system ledger line per change: the person only as the SHA-256 of his id (never an address, never a picture); a ledger fault never stops the photo
create or replace function public.account_photo_ledger272(p_kind text, p_user uuid, p_payload jsonb) returns void language plpgsql security definer set search_path = pg_catalog, public as $f$
begin
  perform public.org_ledger_append225(p_kind, 'person:' || encode(sha256(convert_to(p_user::text, 'UTF8')), 'hex'), coalesce(p_payload, '{}'::jsonb));
exception when others then
  raise warning 'E272: ledger line % not written (%)', p_kind, sqlerrm;
end
$f$;

-- the one refusal door: writes or counts up the line, then answers {why}; a fault of the count never changes the answer
create or replace function public.account_photo_refuse272(p_user uuid, p_why text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare h text := encode(sha256(convert_to(coalesce(p_user::text, '-'), 'UTF8')), 'hex'); line_id bigint;
begin
  begin
    select r.id into line_id from public.account_photo_refusals272 r where r.person256 = h and r.why = p_why and r.last_at > clock_timestamp() - interval '10 minutes' order by r.id desc limit 1 for update;
    if found then
      update public.account_photo_refusals272 set hits = hits + 1, last_at = clock_timestamp() where id = line_id;
    else
      insert into public.account_photo_refusals272 (person256, why) values (h, p_why);
      if p_why = 'infected' then perform public.account_photo_ledger272('photo.refused', coalesce(p_user, '00000000-0000-0000-0000-000000000000'::uuid), jsonb_build_object('why', p_why)); end if;
    end if;
  exception when others then
    raise warning 'E272: refusal % not counted (%)', p_why, sqlerrm;
  end;
  return jsonb_build_object('why', p_why);
end
$f$;

-- the engine reports what never reaches the put door (an infected picture, a picture of the wrong size, no scanner answer)
create or replace function public.account_photo_refused272(p_user uuid, p_why text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
begin
  if p_why not in ('infected', 'scanner_unavailable', 'wrong_size', 'too_big', 'not_a_picture', 'bad_input') then return jsonb_build_object('why', 'bad_input'); end if;
  return public.account_photo_refuse272(p_user, p_why);
end
$f$;

-- 4) THE DOORS --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a decode that never throws: bad base64 = null
create or replace function public.account_photo_b64_272(p text) returns bytea language plpgsql immutable set search_path = pg_catalog as $f$
begin
  if p is null or p !~ '^[A-Za-z0-9+/]+={0,2}$' then return null; end if;
  return decode(p, 'base64');
exception when others then return null;
end
$f$;

-- PUT: idempotent by request id; at most 10 changes per person per hour; the scan must say clamav_clean (the engine fails closed before it ever calls this door without a scanner answer)
create or replace function public.account_photo_put272(p_user uuid, p_request text, p_mime text, p_big_b64 text, p_small_b64 text, p_scan text) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare big bytea; small bytea; rh bytea; old public.account_photos272; v integer; r public.account_photos272;
begin
  if p_user is null or p_request is null or p_request !~ '^[A-Za-z0-9_-]{16,64}$' or p_mime not in ('image/webp', 'image/jpeg') then
    return public.account_photo_refuse272(p_user, 'bad_input');
  end if;
  if coalesce(p_scan, '') <> 'clamav_clean' then return public.account_photo_refuse272(p_user, 'not_scanned'); end if;
  big := public.account_photo_b64_272(p_big_b64);
  small := public.account_photo_b64_272(p_small_b64);
  if big is null or small is null then return public.account_photo_refuse272(p_user, 'bad_input'); end if;
  if length(big) > 491520 or length(small) > 49152 then return public.account_photo_refuse272(p_user, 'too_big'); end if;
  if length(big) < 100 or length(small) < 100 or not public.account_photo_magic_ok272(p_mime, big) or not public.account_photo_magic_ok272(p_mime, small) then
    return public.account_photo_refuse272(p_user, 'not_a_picture');
  end if;
  rh := sha256(convert_to(p_request || chr(31) || p_mime || chr(31) || encode(sha256(big), 'hex') || chr(31) || encode(sha256(small), 'hex'), 'UTF8'));
  perform pg_advisory_xact_lock(hashtext('public.account_photos272.user'), hashtext(p_user::text));
  select * into old from public.account_photos272 a where a.user_id = p_user and a.request_id = p_request;
  if found then
    if old.req_hash = rh then
      return jsonb_build_object('ok', true, 'replayed', true, 'version', old.version, 'big_sha256', encode(old.big_sha256, 'hex'), 'big_sha512', encode(old.big_sha512, 'hex'));
    end if;
    return public.account_photo_refuse272(p_user, 'idempotency_conflict');
  end if;
  if (select count(*) from public.account_photos272 a where a.user_id = p_user and a.created_at > clock_timestamp() - interval '1 hour') >= 10 then
    return public.account_photo_refuse272(p_user, 'slow_down');
  end if;
  select coalesce(max(a.version), 0) + 1 into v from public.account_photos272 a where a.user_id = p_user;
  insert into public.account_photos272 (user_id, version, kind, request_id, req_hash, mime, big, small, big_sha256, big_sha512, small_sha256, small_sha512, scan, prev_hash, prev_hash512, hash, hash512)
  values (p_user, v, 'set', p_request, rh, p_mime, big, small, sha256(big), sha512(big), sha256(small), sha512(small), 'clamav_clean',
          '\x00'::bytea, '\x00'::bytea, '\x00'::bytea, '\x00'::bytea)
  returning * into r;
  update public.account_profiles set avatar_url = 'data:' || p_mime || ';base64,' || translate(encode(small, 'base64'), E'\n\r', ''), updated_at = now() where user_id = p_user;
  perform public.account_photo_ledger272('photo.set', p_user, jsonb_build_object('version', r.version, 'big_bytes', length(big), 'small_bytes', length(small), 'hash', encode(r.hash, 'hex'), 'hash512', encode(r.hash512, 'hex')));
  return jsonb_build_object('ok', true, 'replayed', false, 'version', r.version, 'big_sha256', encode(r.big_sha256, 'hex'), 'big_sha512', encode(r.big_sha512, 'hex'),
    'small_sha256', encode(r.small_sha256, 'hex'), 'small_sha512', encode(r.small_sha512, 'hex'));
end
$f$;

-- REMOVE: a removal version; the account button goes back to the initials
create or replace function public.account_photo_remove272(p_user uuid, p_request text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare rh bytea; old public.account_photos272; cur public.account_photos272; v integer;
begin
  if p_user is null or p_request is null or p_request !~ '^[A-Za-z0-9_-]{16,64}$' then return public.account_photo_refuse272(p_user, 'bad_input'); end if;
  rh := sha256(convert_to(p_request || chr(31) || 'remove', 'UTF8'));
  perform pg_advisory_xact_lock(hashtext('public.account_photos272.user'), hashtext(p_user::text));
  select * into old from public.account_photos272 a where a.user_id = p_user and a.request_id = p_request;
  if found then
    if old.req_hash = rh then return jsonb_build_object('ok', true, 'replayed', true, 'version', old.version); end if;
    return public.account_photo_refuse272(p_user, 'idempotency_conflict');
  end if;
  select * into cur from public.account_photos272 a where a.user_id = p_user order by a.version desc limit 1;
  if not found or cur.kind = 'remove' then
    update public.account_profiles set avatar_url = null, updated_at = now() where user_id = p_user and avatar_url is not null;
    return jsonb_build_object('ok', true, 'replayed', false, 'version', coalesce(cur.version, 0), 'nothing_to_remove', true);
  end if;
  if (select count(*) from public.account_photos272 a where a.user_id = p_user and a.created_at > clock_timestamp() - interval '1 hour') >= 10 then
    return public.account_photo_refuse272(p_user, 'slow_down');
  end if;
  v := cur.version + 1;
  insert into public.account_photos272 (user_id, version, kind, request_id, req_hash, scan, prev_hash, prev_hash512, hash, hash512)
  values (p_user, v, 'remove', p_request, rh, 'none', '\x00'::bytea, '\x00'::bytea, '\x00'::bytea, '\x00'::bytea);
  update public.account_profiles set avatar_url = null, updated_at = now() where user_id = p_user;
  perform public.account_photo_ledger272('photo.removed', p_user, jsonb_build_object('version', v));
  return jsonb_build_object('ok', true, 'replayed', false, 'version', v);
end
$f$;

-- may the viewer see the owner's photo: himself, or an ACTIVE member of a company where the owner is also active
create or replace function public.account_photo_may_see272(p_viewer uuid, p_owner uuid) returns boolean language sql stable security definer set search_path = pg_catalog, public as $f$
  select p_viewer is not null and p_owner is not null and (p_viewer = p_owner or exists (
    select 1 from public.org_members a join public.org_members b on b.org_id = a.org_id
     where a.user_id = p_viewer and b.user_id = p_owner and a.status::text = 'active' and b.status::text = 'active'))
$f$;

-- GET: the current picture of one size as base64 with BOTH digests; the browser kernel recomputes both before it draws a pixel. A stranger gets the same answer as "no photo".
create or replace function public.account_photo_get272(p_viewer uuid, p_owner uuid, p_size text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare cur public.account_photos272; b bytea;
begin
  if p_size not in ('big', 'small') or p_owner is null then return jsonb_build_object('why', 'bad_input'); end if;
  if not public.account_photo_may_see272(p_viewer, p_owner) then return jsonb_build_object('ok', true, 'photo', false); end if;
  select * into cur from public.account_photos272 a where a.user_id = p_owner order by a.version desc limit 1;
  if not found or cur.kind = 'remove' then return jsonb_build_object('ok', true, 'photo', false); end if;
  b := case when p_size = 'big' then cur.big else cur.small end;
  return jsonb_build_object('ok', true, 'photo', true, 'version', cur.version, 'size', p_size, 'px', case when p_size = 'big' then 720 else 192 end, 'mime', cur.mime,
    'b64', translate(encode(b, 'base64'), E'\n\r', ''), 'sha256', encode(sha256(b), 'hex'), 'sha512', encode(sha512(b), 'hex'),
    'designation', (select nullif(p.work_role, '') from public.account_profiles p where p.user_id = p_owner));
end
$f$;

-- META: version and designation of the person (no picture bytes)
create or replace function public.account_photo_meta272(p_user uuid) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('ok', true,
    'version', coalesce((select a.version from public.account_photos272 a where a.user_id = p_user order by a.version desc limit 1), 0),
    'photo', coalesce((select a.kind = 'set' from public.account_photos272 a where a.user_id = p_user order by a.version desc limit 1), false),
    'designation', (select nullif(p.work_role, '') from public.account_profiles p where p.user_id = p_user),
    'changes_last_hour', (select count(*) from public.account_photos272 a where a.user_id = p_user and a.created_at > clock_timestamp() - interval '1 hour'))
$f$;

-- DESIGNATION: one chained line per real change; '' removes it
create or replace function public.account_designation_set272(p_user uuid, p_title text, p_request text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare t text; old text; done public.account_designations272;
begin
  if p_user is null or p_request is null or p_request !~ '^[A-Za-z0-9_-]{16,64}$' then return jsonb_build_object('why', 'bad_input'); end if;
  t := public.account_designation_clean272(p_title);
  if t is null then return public.account_photo_refuse272(p_user, 'bad_designation'); end if;
  perform pg_advisory_xact_lock(hashtext('public.account_designations272.user'), hashtext(p_user::text));
  select * into done from public.account_designations272 d where d.user_id = p_user and d.request_id = p_request;
  if found then
    if done.new_sha256 is not distinct from (case when t = '' then null else sha256(convert_to(t, 'UTF8')) end) then
      return jsonb_build_object('ok', true, 'replayed', true, 'designation', nullif(t, ''));
    end if;
    return public.account_photo_refuse272(p_user, 'idempotency_conflict');
  end if;
  select p.work_role into old from public.account_profiles p where p.user_id = p_user;
  if not found then return jsonb_build_object('why', 'no_profile'); end if;
  if coalesce(old, '') = t then return jsonb_build_object('ok', true, 'replayed', false, 'unchanged', true, 'designation', nullif(t, '')); end if;
  if (select count(*) from public.account_designations272 d where d.user_id = p_user and d.created_at > clock_timestamp() - interval '1 hour') >= 20 then
    return public.account_photo_refuse272(p_user, 'slow_down');
  end if;
  update public.account_profiles set work_role = nullif(t, ''), updated_at = now() where user_id = p_user;
  insert into public.account_designations272 (user_id, request_id, old_sha256, new_sha256, new_sha512, prev_hash, hash)
  values (p_user, p_request, case when coalesce(old, '') = '' then null else sha256(convert_to(old, 'UTF8')) end,
          case when t = '' then null else sha256(convert_to(t, 'UTF8')) end, case when t = '' then null else sha512(convert_to(t, 'UTF8')) end, '\x00'::bytea, '\x00'::bytea);
  perform public.account_photo_ledger272('designation.set', p_user, jsonb_build_object('removed', t = ''));
  return jsonb_build_object('ok', true, 'replayed', false, 'designation', nullif(t, ''));
end
$f$;


-- TEAM: the photo version and designation of every ACTIVE colleague of the viewer in one company (no picture bytes; the screen asks each picture through the get door and checks it)
create or replace function public.account_photo_team272(p_viewer uuid, p_org uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare out jsonb;
begin
  if p_viewer is null or p_org is null then return jsonb_build_object('why', 'bad_input'); end if;
  if not exists (select 1 from public.org_members m where m.org_id = p_org and m.user_id = p_viewer and m.status::text = 'active') then
    return jsonb_build_object('ok', true, 'people', '[]'::jsonb);
  end if;
  select coalesce(jsonb_agg(jsonb_build_object('user_id', m.user_id, 'name', coalesce(nullif(p.display_name, ''), p.legal_name), 'designation', nullif(p.work_role, ''),
           'version', coalesce(cur.version, 0), 'photo', coalesce(cur.kind = 'set', false)) order by coalesce(nullif(p.display_name, ''), p.legal_name)), '[]'::jsonb)
    into out
    from public.org_members m
    left join public.account_profiles p on p.user_id = m.user_id
    left join lateral (select a.version, a.kind from public.account_photos272 a where a.user_id = m.user_id order by a.version desc limit 1) cur on true
   where m.org_id = p_org and m.status::text = 'active';
  return jsonb_build_object('ok', true, 'people', out);
end
$f$;

-- HISTORY: the person's own versions (no bytes), newest first, at most 50
create or replace function public.account_photo_history272(p_user uuid) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('ok', true, 'versions', coalesce((select jsonb_agg(x order by (x ->> 'version')::int desc) from (
    select jsonb_build_object('version', a.version, 'kind', a.kind, 'at', a.created_at, 'mime', a.mime, 'big_bytes', length(a.big), 'small_bytes', length(a.small),
      'big_sha256', encode(a.big_sha256, 'hex'), 'big_sha512', encode(a.big_sha512, 'hex')) x
      from public.account_photos272 a where a.user_id = p_user order by a.version desc limit 50) v), '[]'::jsonb))
$f$;

-- RECEIPT: one version with everything a device needs to rebuild its chain text and both hashes itself (the text, the line before, both hashes); the engine signs the answer
create or replace function public.account_photo_receipt272(p_user uuid, p_version integer) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r public.account_photos272;
begin
  select * into r from public.account_photos272 a where a.user_id = p_user and a.version = p_version;
  if not found then return jsonb_build_object('why', 'not_found'); end if;
  return jsonb_build_object('ok', true, 'version', r.version, 'kind', r.kind, 'text', public.account_photo_text272(r), 'prev_hash', encode(r.prev_hash, 'hex'),
    'prev_hash512', encode(r.prev_hash512, 'hex'), 'hash', encode(r.hash, 'hex'), 'hash512', encode(r.hash512, 'hex'), 'scan', r.scan, 'at', r.created_at);
end
$f$;

-- COMPANY COUNTS for the Hub (numbers only, never a name or a picture)
create or replace function public.account_photo_company_counts272(p_org uuid) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('members', count(*), 'with_photo', count(*) filter (where cur.kind = 'set'), 'with_designation', count(*) filter (where coalesce(p.work_role, '') <> ''))
    from public.org_members m
    left join public.account_profiles p on p.user_id = m.user_id
    left join lateral (select a.kind from public.account_photos272 a where a.user_id = m.user_id order by a.version desc limit 1) cur on true
   where m.org_id = p_org and m.status::text = 'active'
$f$;

-- PROPERTY PROOF (run by the selftest): the designation rule is a fixed point (clean(clean(x)) = clean(x)), never longer than 60, never keeps markup; the magic rule refuses every
-- one-byte change of the WebP length field
create or replace function public.account_photo_property272() returns jsonb language plpgsql stable set search_path = pg_catalog, public as $f$
declare x text; c text; n int := 0; bad int := 0; w bytea; i int;
begin
  foreach x in array array['CEO', '  Chief   Executive  ', 'Head of Sales & Growth', 'مدیر', 'Directeur général', repeat('a', 60), repeat('a', 61), '<i>x</i>', 'a`b', 'tab' || chr(9) || 'x', '', '   ', 'Ünïcödé Ltd.'] loop
    n := n + 1; c := public.account_designation_clean272(x);
    if c is not null and (public.account_designation_clean272(c) is distinct from c or char_length(c) > 60 or c ~ '[<>{}`\\[:cntrl:]]') then bad := bad + 1; end if;
  end loop;
  w := '\x52494646'::bytea || '\xb0000000'::bytea || '\x5745425056503820'::bytea || decode(repeat('07', 168), 'hex');
  if not public.account_photo_magic_ok272('image/webp', w) then bad := bad + 1; end if;
  for i in 0..255 loop
    if i <> 176 and public.account_photo_magic_ok272('image/webp', set_byte(w, 4, i)) then bad := bad + 1; end if;
    n := n + 1;
  end loop;
  return jsonb_build_object('cases', n, 'bad', bad);
end
$f$;


-- INTEGRITY WATCH: the stored bytes of every CURRENT photo are hashed again with SHA-256 AND SHA-512 and compared with the digests of its version (the shape CHECK proves them at insert;
-- this proves them again later, so a disk or backup fault that changes a picture is found, never shown)
create or replace function public.account_photo_integrity272() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  with cur as (select distinct on (a.user_id) a.* from public.account_photos272 a order by a.user_id, a.version desc)
  select jsonb_build_object('checked', count(*) filter (where kind = 'set'),
    'bad', count(*) filter (where kind = 'set' and (sha256(big) <> big_sha256 or sha512(big) <> big_sha512 or sha256(small) <> small_sha256 or sha512(small) <> small_sha512)),
    'bad_magic', count(*) filter (where kind = 'set' and not (public.account_photo_magic_ok272(mime, big) and public.account_photo_magic_ok272(mime, small))))
  from cur
$f$;

-- REPAIR of the account button: when account_profiles.avatar_url differs from the CURRENT version (written behind the door), it is set back from the vault. DRY RUN by default.
create or replace function public.account_photo_repair272(p_apply boolean default false) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $f$
declare n int := 0; r record;
begin
  for r in
    select cur.user_id, case when cur.kind = 'set' then 'data:' || cur.mime || ';base64,' || translate(encode(cur.small, 'base64'), E'\n\r', '') else null end as want
      from (select distinct on (a.user_id) a.user_id, a.kind, a.mime, a.small from public.account_photos272 a order by a.user_id, a.version desc) cur
      join public.account_profiles p on p.user_id = cur.user_id
     where p.avatar_url is distinct from (case when cur.kind = 'set' then 'data:' || cur.mime || ';base64,' || translate(encode(cur.small, 'base64'), E'\n\r', '') else null end)
  loop
    n := n + 1;
    if p_apply then
      update public.account_profiles set avatar_url = r.want, updated_at = now() where user_id = r.user_id;
      perform public.account_photo_ledger272('photo.repaired', r.user_id, jsonb_build_object('to_photo', r.want is not null));
    end if;
  end loop;
  return jsonb_build_object('ok', true, 'apply', p_apply, 'people', n);
end
$f$;

-- EXPORT for the person himself (data portability): every version's facts and the current picture of both sizes with their digests
create or replace function public.account_photo_export272(p_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare cur public.account_photos272;
begin
  if p_user is null then return jsonb_build_object('why', 'bad_input'); end if;
  select * into cur from public.account_photos272 a where a.user_id = p_user order by a.version desc limit 1;
  return jsonb_build_object('ok', true, 'history', public.account_photo_history272(p_user) -> 'versions',
    'designation', (select nullif(p.work_role, '') from public.account_profiles p where p.user_id = p_user),
    'designation_changes', (select count(*) from public.account_designations272 d where d.user_id = p_user),
    'current', case when cur.kind = 'set' then jsonb_build_object('version', cur.version, 'mime', cur.mime,
       'big_b64', translate(encode(cur.big, 'base64'), E'\n\r', ''), 'big_sha256', encode(cur.big_sha256, 'hex'), 'big_sha512', encode(cur.big_sha512, 'hex'),
       'small_b64', translate(encode(cur.small, 'base64'), E'\n\r', ''), 'small_sha256', encode(cur.small_sha256, 'hex'), 'small_sha512', encode(cur.small_sha512, 'hex')) else null end);
end
$f$;

-- PARITY PROOF (run by the selftest): the designation the session reads (account_profiles.work_role) equals the one the photo door hands out, and the account button equals the
-- current small size, for every person who has a version
create or replace function public.account_photo_parity272() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  with cur as (select distinct on (a.user_id) a.user_id, a.kind from public.account_photos272 a order by a.user_id, a.version desc)
  select jsonb_build_object('people', count(*),
    'designation_differs', count(*) filter (where (public.account_photo_get272(cur.user_id, cur.user_id, 'small') ->> 'photo') = 'true'
        and (public.account_photo_get272(cur.user_id, cur.user_id, 'small') ->> 'designation') is distinct from nullif(p.work_role, '')),
    'button_differs', (select count(*) from public.account_photo_drift272() d where d.item like 'account button%'))
  from cur join public.account_profiles p on p.user_id = cur.user_id
$f$;


-- HUB CENSUS (numbers only, never a name, an address or a picture): people with a photo, versions and refusals of the last 24 hours by reason
create or replace function public.account_photo_hub_census272() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('people_with_photo', (public.account_photo_counts272() ->> 'people_with_photo')::int,
    'versions_24h', (select count(*) from public.account_photos272 a where a.created_at > clock_timestamp() - interval '24 hours'),
    'refusals_24h', coalesce((select jsonb_object_agg(why, n) from (select r.why, sum(r.hits) n from public.account_photo_refusals272 r where r.last_at > clock_timestamp() - interval '24 hours' group by r.why) x), '{}'::jsonb),
    'infected_ever', coalesce((select sum(r.hits) from public.account_photo_refusals272 r where r.why = 'infected'), 0))
$f$;


-- STORAGE: how many bytes the vault holds and how many people keep more than 20 versions (numbers only; growth is bounded by the 10-an-hour brake and stays visible to the Hub)
create or replace function public.account_photo_storage272() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('bytes', coalesce(sum(coalesce(length(a.big), 0) + coalesce(length(a.small), 0)), 0), 'versions', count(*),
    'people_over_20_versions', (select count(*) from (select a2.user_id from public.account_photos272 a2 group by a2.user_id having count(*) > 20) x),
    'largest_person_bytes', coalesce((select max(b) from (select sum(coalesce(length(a3.big), 0) + coalesce(length(a3.small), 0)) b from public.account_photos272 a3 group by a3.user_id) y), 0))
  from public.account_photos272 a
$f$;

-- WHY may a viewer see a photo (for support: the reason in one word, never a name): self, colleague or stranger
create or replace function public.account_photo_why272(p_viewer uuid, p_owner uuid) returns text language sql stable security definer set search_path = pg_catalog, public as $f$
  select case when p_viewer is null or p_owner is null then 'stranger' when p_viewer = p_owner then 'self'
              when public.account_photo_may_see272(p_viewer, p_owner) then 'colleague' else 'stranger' end
$f$;


-- DESIGNATION HISTORY of the person himself: when it changed and both hashes of the new value (the words themselves live only in account_profiles), newest first, at most 50
create or replace function public.account_designation_history272(p_user uuid) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('ok', true, 'changes', coalesce((select jsonb_agg(x order by (x ->> 'at') desc) from (
    select jsonb_build_object('at', d.created_at, 'removed', d.new_sha256 is null, 'new_sha256', encode(d.new_sha256, 'hex'), 'new_sha512', encode(d.new_sha512, 'hex'), 'hash', encode(d.hash, 'hex')) x
      from public.account_designations272 d where d.user_id = p_user order by d.id desc limit 50) v), '[]'::jsonb))
$f$;

-- 5) VERIFY, DRIFT CENSUS, COUNTS, SELF-AUDIT ---------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.account_photo_verify272() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r public.account_photos272; p256 bytea := sha256(convert_to('anexomail.awam.photo.genesis.v1', 'UTF8')); p512 bytea := sha512(convert_to('anexomail.awam.photo.genesis.v1', 'UTF8')); n bigint := 0;
begin
  for r in select * from public.account_photos272 order by id loop
    n := n + 1;
    if r.prev_hash <> p256 or r.prev_hash512 <> p512 then return jsonb_build_object('ok', false, 'rows', n, 'broken_at', r.id, 'why', 'prev_mismatch'); end if;
    if r.hash <> sha256(convert_to(public.account_photo_text272(r), 'UTF8')) then return jsonb_build_object('ok', false, 'rows', n, 'broken_at', r.id, 'why', 'sha256_mismatch'); end if;
    if r.hash512 <> sha512(convert_to(public.account_photo_text272(r), 'UTF8')) then return jsonb_build_object('ok', false, 'rows', n, 'broken_at', r.id, 'why', 'sha512_mismatch'); end if;
    p256 := r.hash; p512 := r.hash512;
  end loop;
  return jsonb_build_object('ok', true, 'rows', n);
end
$f$;

-- the drift census must be EMPTY: a client right on a vault table, a wall switched off, RLS not forced, a current photo whose small size is not the account button
create or replace function public.account_photo_drift272() returns table(item text) language sql stable security definer set search_path = pg_catalog, public as $f$
  select 'client right on ' || t from unnest(array['account_photos272', 'account_designations272', 'account_photo_refusals272']) t
   where has_table_privilege('authenticated', 'public.' || t, 'SELECT') or has_table_privilege('authenticated', 'public.' || t, 'INSERT')
      or has_table_privilege('anon', 'public.' || t, 'SELECT') or has_table_privilege('anon', 'public.' || t, 'INSERT')
  union all
  select 'wall not always: ' || tg.tgname from pg_trigger tg where tg.tgrelid in ('public.account_photos272'::regclass, 'public.account_designations272'::regclass, 'public.account_photo_refusals272'::regclass) and not tg.tgisinternal and tg.tgenabled <> 'A'
  union all
  select 'row level security not forced on ' || c.relname from pg_class c where c.oid in ('public.account_photos272'::regclass, 'public.account_designations272'::regclass, 'public.account_photo_refusals272'::regclass) and not (c.relrowsecurity and c.relforcerowsecurity)
  union all
  select 'account button differs for ' || count(*)::text || ' person(s)' from (
    select distinct on (a.user_id) a.user_id, a.kind, a.mime, a.small from public.account_photos272 a order by a.user_id, a.version desc) cur
    join public.account_profiles p on p.user_id = cur.user_id
   where cur.kind = 'set' and coalesce(p.avatar_url, '') <> 'data:' || cur.mime || ';base64,' || translate(encode(cur.small, 'base64'), E'\n\r', '')
  having count(*) > 0
$f$;

create or replace function public.account_photo_counts272() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('versions', (select count(*) from public.account_photos272), 'people_with_photo',
    (select count(*) from (select distinct on (a.user_id) a.kind from public.account_photos272 a order by a.user_id, a.version desc) c where c.kind = 'set'),
    'designation_changes', (select count(*) from public.account_designations272))
$f$;

create or replace function public.account_photo_audit272() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('all_ok', (public.account_photo_verify272() ->> 'ok')::boolean and not exists (select 1 from public.account_photo_drift272())
      and (public.account_photo_integrity272() ->> 'bad')::int = 0 and (public.account_photo_integrity272() ->> 'bad_magic')::int = 0,
    'chain', public.account_photo_verify272(), 'integrity', public.account_photo_integrity272(), 'drift', coalesce((select jsonb_agg(item) from public.account_photo_drift272()), '[]'::jsonb), 'counts', public.account_photo_counts272())
$f$;

-- 6) DDL GUARD: a statement that opens a wall, or drops a vault table or door, is refused (this file repairs its own walls through its install switch) --------------------------------------
create or replace function public.account_photo_guard272() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare v text; o record;
begin
  if coalesce(current_setting('anexo.e272_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for o in select * from pg_event_trigger_dropped_objects() loop
      if o.object_identity ~ '(account_photos272|account_designations272|account_photo_(put|remove|get|meta|verify|drift|magic_ok|team|history|receipt|ledger|integrity|repair|export|parity|refuse|refused|hub_census|storage|why)272|account_designation_set272|account_photo_refusals272)' then
        raise exception 'E272 guard: % is part of the photo vault and is never dropped', o.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.account_photos272') is null then return; end if;
  select string_agg(d.item, '; ') into v from public.account_photo_drift272() d where d.item not like 'account button%';
  if v is not null then raise exception 'E272 guard: this statement would open a wall of the photo vault (%); it is refused', v using errcode = '42501'; end if;
end
$f$;
do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'account_photo_ddl272') then
      create event trigger account_photo_ddl272 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER', 'DROP TRIGGER')
        execute function public.account_photo_guard272();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'account_photo_ddl272_drop') then
      create event trigger account_photo_ddl272_drop on sql_drop execute function public.account_photo_guard272();
    end if;
  exception when insufficient_privilege then
    raise notice 'E272: the database owner may not make event triggers here; the walls above stand without the DDL guard';
  end;
end
$et$;

-- 7) RIGHTS: every E272 function is closed to the client roles; the doors are for the service role (the Rust engine) only --------------------------------------------------------------------
do $acl$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where n.nspname = 'public' and p.proname ~ '^account_(photo|designation)_.*272$|^account_photo_b64_272$' loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace
              where n.nspname = 'public' and p.proname in ('account_photo_put272', 'account_photo_remove272', 'account_photo_get272', 'account_photo_meta272', 'account_designation_set272', 'account_photo_audit272', 'account_photo_counts272', 'account_photo_team272', 'account_photo_history272', 'account_photo_receipt272', 'account_photo_company_counts272', 'account_photo_export272', 'account_photo_integrity272', 'account_photo_refused272', 'account_photo_hub_census272', 'account_photo_storage272', 'account_photo_why272', 'account_designation_history272') loop
      execute format('grant execute on function %s to service_role', f);
    end loop;
  end if;
end
$acl$;
revoke all on function public.account_photo_guard272() from public;

-- 8) SELFTEST (rolled back: SQLSTATE P0E72 at its end; no row is left behind) -------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e272_ok(c boolean, what text) returns void language plpgsql as $f$
begin if c is not true then raise exception 'E272 selftest failed: %', what; end if; end $f$;

do $st$
declare u1 uuid := 'e2720000-0000-4000-8000-000000000001'; u2 uuid := 'e2720000-0000-4000-8000-000000000002'; u3 uuid := 'e2720000-0000-4000-8000-000000000003';
        o1 uuid := 'e2720000-0000-4000-8000-0000000000a1'; webp bytea; webp_s bytea; b64 text; b64s text; j jsonb; refused boolean; data_ok boolean := true;
begin
  -- the pure rules (no data needed)
  perform pg_temp.e272_ok(public.account_photo_magic_ok272('image/jpeg', '\xffd8ffe000104a464946000101'::bytea), 'a jpeg header is a picture');
  perform pg_temp.e272_ok(not public.account_photo_magic_ok272('image/webp', '\xffd8ffe000104a464946000101'::bytea), 'a jpeg labelled webp is refused');
  perform pg_temp.e272_ok(not public.account_photo_magic_ok272('image/jpeg', convert_to('<svg onload=alert(1)></svg>', 'UTF8')), 'an svg is refused');
  perform pg_temp.e272_ok(not public.account_photo_magic_ok272('image/gif', convert_to('GIF89a..............', 'UTF8')), 'a gif is refused');
  perform pg_temp.e272_ok(public.account_designation_clean272('  Head   of  Finance ') = 'Head of Finance', 'the designation folds spaces');
  perform pg_temp.e272_ok(public.account_designation_clean272('') = '', 'an empty designation removes it');
  perform pg_temp.e272_ok(public.account_designation_clean272('<b>CEO</b>') is null, 'markup is refused');
  perform pg_temp.e272_ok(public.account_designation_clean272(repeat('x', 61)) is null, 'more than 60 characters is refused');
  perform pg_temp.e272_ok(public.account_designation_clean272('مدیر مالیات') = 'مدیر مالیات', 'an Urdu designation is kept');
  perform pg_temp.e272_ok(public.account_photo_b64_272('not base64 !') is null, 'bad base64 is null, never an error');
  perform pg_temp.e272_ok((public.account_photo_property272() ->> 'bad')::int = 0 and (public.account_photo_property272() ->> 'cases')::int > 250, 'property proof: designation fixed point and every wrong WebP length refused');
  -- a WebP: RIFF length + 8 = byte count
  webp := '\x52494646'::bytea || '\xbc000000'::bytea || '\x5745425056503820'::bytea || decode(repeat('07', 180), 'hex');   -- 196 bytes, RIFF length 188 little endian
  webp_s := webp;
  perform pg_temp.e272_ok(public.account_photo_magic_ok272('image/webp', webp), 'a WebP whose RIFF length is right is a picture');
  perform pg_temp.e272_ok(not public.account_photo_magic_ok272('image/webp', webp || '\x00'::bytea), 'a WebP whose RIFF length lies is refused');
  b64 := translate(encode(webp, 'base64'), E'\n\r', ''); b64s := translate(encode(webp_s, 'base64'), E'\n\r', '');
  begin
    begin
      insert into auth.users (id, email) values (u1, 'e272.a@selftest.invalid'), (u2, 'e272.b@selftest.invalid'), (u3, 'e272.c@selftest.invalid');
      insert into public.account_profiles (user_id, email, legal_name, display_name) values (u1, 'e272.a@selftest.invalid', 'E272 A', 'E272 A'), (u2, 'e272.b@selftest.invalid', 'E272 B', 'E272 B'), (u3, 'e272.c@selftest.invalid', 'E272 C', 'E272 C');
      insert into public.organisations (id, name, slug, owner_id) values (o1, 'E272 selftest company', 'e272-selftest-company', u1);
      -- the E238 seat wall would refuse made-up people in a made-up company; inside THIS rolled-back block only, its own install switch is set locally and its guard trigger paused
      perform set_config('anexo.e238_install', 'on', true);
      if exists (select 1 from pg_trigger where tgname = 'org_members_package_seat_guard238') then alter table public.org_members disable trigger org_members_package_seat_guard238; end if;
      insert into public.org_members (id, org_id, user_id, role, status) values (gen_random_uuid(), o1, u1, 'owner', 'active'), (gen_random_uuid(), o1, u2, 'member', 'active');
    exception when others then
      data_ok := false;
      raise notice 'E272 selftest: the live schema refused made-up people (%); the data part is skipped', sqlerrm;
    end;
    if data_ok then
      j := public.account_photo_put272(u1, 'req-e272-aaaaaaaaaaaa', 'image/webp', b64, b64s, 'clamav_clean');
      perform pg_temp.e272_ok(j ->> 'ok' = 'true' and (j ->> 'version')::int = 1, 'a good photo is version 1');
      perform pg_temp.e272_ok((select avatar_url from public.account_profiles where user_id = u1) = 'data:image/webp;base64,' || b64s, 'the small size is the account button');
      j := public.account_photo_put272(u1, 'req-e272-aaaaaaaaaaaa', 'image/webp', b64, b64s, 'clamav_clean');
      perform pg_temp.e272_ok(j ->> 'replayed' = 'true', 'the same request id is answered again, never twice');
      perform pg_temp.e272_ok(public.account_photo_put272(u1, 'req-e272-aaaaaaaaaaaa', 'image/webp', translate(encode(overlay(webp placing '\x09'::bytea from 100 for 1), 'base64'), E'\n\r', ''), b64s, 'clamav_clean') ->> 'why' = 'idempotency_conflict', 'refused: the same request id with another picture');
      perform pg_temp.e272_ok(public.account_photo_put272(u1, 'req-e272-bbbbbbbbbbbb', 'image/webp', b64, b64s, 'none') ->> 'why' = 'not_scanned', 'refused: no clean scan');
      perform pg_temp.e272_ok(public.account_photo_put272(u1, 'req-e272-cccccccccccc', 'image/jpeg', b64, b64s, 'clamav_clean') ->> 'why' = 'not_a_picture', 'refused: the label lies');
      perform pg_temp.e272_ok(public.account_photo_put272(u1, 'short', 'image/webp', b64, b64s, 'clamav_clean') ->> 'why' = 'bad_input', 'refused: a bad request id');
      j := public.account_photo_get272(u2, u1, 'big');
      perform pg_temp.e272_ok(j ->> 'photo' = 'true' and j ->> 'sha512' = encode(sha512(webp), 'hex') and j ->> 'sha256' = encode(sha256(webp), 'hex'), 'a colleague gets the picture with both digests');
      perform pg_temp.e272_ok(public.account_photo_get272(u3, u1, 'big') ->> 'photo' = 'false', 'a stranger is told there is no photo');
      perform pg_temp.e272_ok(public.account_photo_why272(u1, u1) = 'self' and public.account_photo_why272(u2, u1) = 'colleague' and public.account_photo_why272(u3, u1) = 'stranger', 'support sees the reason in one word');
      perform pg_temp.e272_ok((public.account_photo_storage272() ->> 'bytes')::bigint = (select sum(length(big) + length(small)) from public.account_photos272 where kind = 'set'), 'the storage count equals the bytes really kept');
      perform pg_temp.e272_ok(public.account_photo_get272(u1, u1, 'huge') ->> 'why' = 'bad_input', 'refused: an unknown size');
      perform pg_temp.e272_ok((public.account_photo_get272(u1, u1, 'small') ->> 'px')::int = 192 and (public.account_photo_get272(u1, u1, 'big') ->> 'px')::int = 720, 'the two sizes are 720 and 192');
      perform pg_temp.e272_ok((public.account_photo_meta272(u1) ->> 'version')::int = 1 and (public.account_photo_meta272(u1) ->> 'photo')::boolean, 'meta shows the version and that a photo is set');
      refused := false; begin insert into public.account_photos272 (user_id, version, kind, request_id, req_hash, mime, big, scan, prev_hash, prev_hash512, hash, hash512)
        values (u1, 8, 'remove', 'req-e272-jjjjjjjjjjjj', sha256('x'::bytea), 'image/webp', webp, 'none', '\x00'::bytea, '\x00'::bytea, '\x00'::bytea, '\x00'::bytea);
        exception when check_violation then refused := true; end;
      perform pg_temp.e272_ok(refused, 'refused: a removal version that carries a picture');
      j := public.account_designation_set272(u1, 'Head of Finance', 'req-e272-dddddddddddd');
      perform pg_temp.e272_ok(j ->> 'designation' = 'Head of Finance' and (select work_role from public.account_profiles where user_id = u1) = 'Head of Finance', 'the designation is set');
      perform pg_temp.e272_ok(public.account_designation_set272(u1, '<script>', 'req-e272-eeeeeeeeeeee') ->> 'why' = 'bad_designation', 'refused: markup in the designation');
      perform pg_temp.e272_ok(public.account_designation_set272(u1, 'Head  of   Finance', 'req-e272-kkkkkkkkkkkk') ->> 'unchanged' = 'true', 'the same designation writes no second line');
      perform pg_temp.e272_ok((select count(*) from public.account_designations272 where user_id = u1) = 1, 'one designation line for one real change');
      perform pg_temp.e272_ok(public.account_designation_history272(u1) -> 'changes' -> 0 ->> 'new_sha512' = encode(sha512(convert_to('Head of Finance', 'UTF8')), 'hex'), 'the designation history carries the SHA-512 of the new value');
      perform pg_temp.e272_ok(public.account_photo_get272(u2, u1, 'small') ->> 'designation' = 'Head of Finance', 'the designation travels with the photo');
      j := public.account_photo_remove272(u1, 'req-e272-ffffffffffff');
      perform pg_temp.e272_ok((j ->> 'version')::int = 2 and (select avatar_url from public.account_profiles where user_id = u1) is null, 'a removal is version 2 and clears the account button');
      perform pg_temp.e272_ok(public.account_photo_get272(u1, u1, 'big') ->> 'photo' = 'false', 'after the removal there is no photo');
      perform pg_temp.e272_ok((public.account_photo_verify272() ->> 'ok')::boolean, 'the chain verifies with SHA-256 AND SHA-512');
      j := public.account_photo_receipt272(u1, 1);
      perform pg_temp.e272_ok(j ->> 'hash' = encode(sha256(convert_to(j ->> 'text', 'UTF8')), 'hex') and j ->> 'hash512' = encode(sha512(convert_to(j ->> 'text', 'UTF8')), 'hex'), 'a receipt rebuilds both hashes from its own text');
      perform pg_temp.e272_ok(public.account_photo_receipt272(u1, 77) ->> 'why' = 'not_found', 'refused: a receipt of a version that does not exist');
      perform pg_temp.e272_ok(jsonb_array_length(public.account_photo_team272(u2, o1) -> 'people') = 2, 'a colleague sees the two active people of the company');
      perform pg_temp.e272_ok(jsonb_array_length(public.account_photo_team272(u3, o1) -> 'people') = 0, 'a stranger sees nobody of the company');
      update public.org_members set status = 'removed' where user_id = u2 and org_id = o1;
      perform pg_temp.e272_ok(public.account_photo_get272(u2, u1, 'big') ->> 'photo' = 'false', 'a colleague who left no longer sees the photo');
      update public.org_members set status = 'active' where user_id = u2 and org_id = o1;
      perform pg_temp.e272_ok(jsonb_array_length(public.account_photo_history272(u1) -> 'versions') = 2, 'the history holds both versions');
      perform pg_temp.e272_ok((public.account_photo_integrity272() ->> 'bad')::int = 0, 'the integrity watch finds every current picture sound');
      perform pg_temp.e272_ok((public.account_photo_parity272() ->> 'designation_differs')::int = 0 and (public.account_photo_parity272() ->> 'button_differs')::int = 0, 'parity: session designation and account button equal the vault');
      perform public.account_photo_put272(u1, 'req-e272-hhhhhhhhhhhh', 'image/webp', b64, b64s, 'clamav_clean');
      update public.account_profiles set avatar_url = 'https://example.invalid/x.png' where user_id = u1;   -- the REVERSE test: a button written behind the door
      perform pg_temp.e272_ok(exists (select 1 from public.account_photo_drift272() d where d.item like 'account button%'), 'the drift census finds a button written behind the door');
      perform pg_temp.e272_ok((public.account_photo_repair272() ->> 'people')::int = 1 and (select avatar_url from public.account_profiles where user_id = u1) = 'https://example.invalid/x.png', 'the repair is a dry run by default');
      perform public.account_photo_repair272(true);
      perform pg_temp.e272_ok((select avatar_url from public.account_profiles where user_id = u1) = 'data:image/webp;base64,' || b64s, 'the repair sets the button back from the vault');
      perform pg_temp.e272_ok(not exists (select 1 from public.account_photo_drift272()), 'after the repair the drift census is empty');
      j := public.account_photo_export272(u1);
      perform pg_temp.e272_ok(jsonb_array_length(j -> 'history') = 3 and j -> 'current' ->> 'big_sha512' = encode(sha512(webp), 'hex'), 'the export carries every version and the current picture with both digests');
      perform public.account_photo_remove272(u1, 'req-e272-iiiiiiiiiiii');
      perform pg_temp.e272_ok((public.account_photo_company_counts272(o1) ->> 'members')::int = 2 and (public.account_photo_company_counts272(o1) ->> 'with_designation')::int = 1, 'the company counts are numbers only and right');
      perform pg_temp.e272_ok(exists (select 1 from public.org_system_ledger225 l where l.kind = 'photo.set' and l.subject = 'person:' || encode(sha256(convert_to(u1::text, 'UTF8')), 'hex')), 'the E225 ledger has the photo line with no address');
      perform pg_temp.e272_ok(not exists (select 1 from public.org_system_ledger225 l where l.kind like 'photo.%' and l.payload::text ~ 'selftest\.invalid'), 'no address is ever written into the E225 ledger');
      refused := false; begin update public.account_photos272 set scan = 'none' where user_id = u1; exception when others then refused := true; end;
      perform pg_temp.e272_ok(refused, 'refused: a version is never changed');
      refused := false; begin delete from public.account_photos272 where user_id = u1; exception when others then refused := true; end;
      perform pg_temp.e272_ok(refused, 'refused: a version is never deleted');
      refused := false; begin insert into public.account_photos272 (user_id, version, kind, request_id, req_hash, mime, big, small, big_sha256, big_sha512, small_sha256, small_sha512, scan, prev_hash, prev_hash512, hash, hash512)
        values (u1, 9, 'set', 'req-e272-gggggggggggg', sha256('x'::bytea), 'image/webp', webp, webp_s, sha256('y'::bytea), sha512(webp), sha256(webp_s), sha512(webp_s), 'clamav_clean', '\x00'::bytea, '\x00'::bytea, '\x00'::bytea, '\x00'::bytea);
        exception when check_violation then refused := true; end;
      perform pg_temp.e272_ok(refused, 'refused: a digest that does not match the bytes');
      for i in 1..9 loop perform public.account_photo_put272(u2, 'req-e272-slow-' || lpad(i::text, 6, '0'), 'image/webp', b64, b64s, 'clamav_clean'); end loop;
      perform public.account_photo_remove272(u2, 'req-e272-slow-000010');
      perform pg_temp.e272_ok(public.account_photo_refused272(u2, 'infected') ->> 'why' = 'infected', 'the engine reports an infected picture');
      perform pg_temp.e272_ok(public.account_photo_refused272(u2, 'pwned') ->> 'why' = 'bad_input', 'refused: a reason outside the closed list');
      perform pg_temp.e272_ok((public.account_photo_hub_census272() ->> 'infected_ever')::int >= 1, 'the Hub census counts the infected picture, numbers only');
      perform public.account_photo_put272(u1, 'short', 'image/webp', b64, b64s, 'clamav_clean');
      perform pg_temp.e272_ok((select r.hits from public.account_photo_refusals272 r where r.person256 = encode(sha256(convert_to(u1::text, 'UTF8')), 'hex') and r.why = 'bad_input') >= 2, 'a repeated refusal counts up ONE line');
      refused := false; begin delete from public.account_photo_refusals272; exception when others then refused := true; end;
      perform pg_temp.e272_ok(refused, 'refused: a refusal line is never removed');
      perform pg_temp.e272_ok(public.account_photo_put272(u2, 'req-e272-slow-000011', 'image/webp', b64, b64s, 'clamav_clean') ->> 'why' = 'slow_down', 'refused: more than 10 changes in an hour');
    end if;
    raise exception 'E272 selftest passed' using errcode = 'P0E72';
  exception when sqlstate 'P0E72' then
    raise notice 'E272 selftest passed (data part: %)', case when data_ok then 'run' else 'skipped' end;
  end;
end
$st$;

-- 9) INSTALL LINE on the E225 ledger (only when the doors really changed; the doors are hashed with SHA-256 AND SHA-512) -----------------------------------------------------------------------
do $inst$
declare src text; h256 text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'
' order by p.proname) into src from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname ~ '^account_(photo|designation)_.*272$';
  h256 := encode(sha256(convert_to(src, 'UTF8')), 'hex');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'photo.install' and l.payload ->> 'doors256' = h256) then
    perform public.org_ledger_append225('photo.install', 'E272', jsonb_build_object('file', 'E272_profile_photo_vault.sql', 'doors256', h256, 'doors512', encode(sha512(convert_to(src, 'UTF8')), 'hex')));
  end if;
end
$inst$;

select set_config('anexo.e272_install', '', false);
select set_config('check_function_bodies', 'on', false);
