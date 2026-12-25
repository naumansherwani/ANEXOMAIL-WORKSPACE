
-- E279 (phase K11.1 ATTACHMENT ROAD, SIDE: AWAM main line, every package; his 25 Dec 2026 05:50 PKT words: "HAAN HAI MERI" on A1 to A9, "DONO KAAM EK SAATH KER ONE GO
--   MAIN", "PEECHAY SE BANDH KERO SQL LIKHO 1000+ LINES", "A8 ka poora download ledger sirf Business aur upar ... Basic aur Pro mein sirf ginti", "MAIL ATTACHMENT KI SQL
--   KO IS NEW SQL SE JODO OLD CODES READ KERO"; 06:08: "TENNO HAAN HAI ... AB ADVANCE CODES LIKHNA SHURU KERO"). Checklist: docs/claude/K11-1-ATTACHMENT-ROAD-FEATURE-CHECKLIST-25DEC.md.
-- =============================================================================================================================================================
-- THE ROAD: every attachment travels WebTransport primary, HTTP/3 fallback (SQL E275 rank 1 and 2); the server key exchange stays the column law
--   kx_first = 'X25519MLKEM768' of E275; Rust + Tokio + Axum is only the engine that moves the bytes. This file is the database half of the DOWNLOAD by verified
--   streaming (A3, A4, A5), of the download record (A8), and of the sealing at rest with the back-fill of old files (A6), whose switch is born OFF.
-- SCHEMA-FIRST: read before writing: org_attachment_blobs (org_id, sha256, size_bytes, rel_path) and mail_outbound_attachments of E48, mail_attachments of E50,
--   calendar_event_files of E74, mail_attach_resolve (E48 body with the E74 arm and the E245 meter call transfer_download245), attach_uploads265,
--   attach_upload_parts265, attach_mth265, attach_path265, attach_incl_ok265, attach_sig_shape265, attach_org_plan265 of E265, org_ledger_append225 of E225.
-- E-SERIES-READ: E48 (the blob store per company and SHA-256, the resolve door: permission stays THERE, never copied here), E50 (inbound files share the store),
--   E74 (meeting files resolve through the same door), E245 (the meter counts the plain size once per resolve; a download in parts must resolve ONCE, so the parts
--   ride a short grant), E265 (RFC 9162 root, path and inclusion rule, SHA-256 AND SHA-512 chain checked when written, signed head shape; taken as the pattern and
--   called, never edited), E272 (the sealed-at-rest pattern of the photo vault), E225 (system ledger for every switch change and the install line),
--   E275 and E276 (road law; the catalog race retry helper for every grant and revoke), E277 (walls, RESTRICTIVE deny, DDL guard, selftest with refusals).
-- ADVANCE-RESEARCH: [K11.1] Rule 52 SIXTIETH ENTRY (25 Dec 2026): Bao verified streaming (every chunk checked against one Merkle root BEFORE it is accepted,
--   a range proven alone, a bitmap of verified chunks for resume), draft-ietf-httpbis-resumable-upload-16 (downloads resume by ranges), W3C WebTransport
--   Candidate Recommendation 30 Jul 2026. Taken: a manifest per file (part SHA-256 AND SHA-512, RFC 9162 root, signed Ed25519 AND ML-DSA-65 by the engine),
--   an inclusion path per part from attach_path265, and a grant so a broken download asks only the missing parts.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E279.sql
-- IT ALSO OPENS THE UPLOAD ROAD TO EVERY PACKAGE (section 5d, ATT-22, ATT-23): Basic, Pro and one-part files get rows beside E265 (E265 is never edited; an
--   upload E265 takes is sent to its doors unchanged) with the size cap of each package from the E201 package facts (ATT-33).
-- WHAT THIS FILE DOES NOT DO (honest): it does not switch the sealer on: attach_seal_switch279 is born OFF and a CHECK refuses ON while the plain-reader count
--   recorded from the code census (ATT-30) is above 0 or while the second copy of the vault key is not confirmed by his hands (ATT-40).

do $pre$
begin
  if to_regclass('public.org_attachment_blobs') is null or to_regprocedure('public.mail_attach_resolve(uuid, uuid)') is null then
    raise exception 'E279 needs E48 first (org_attachment_blobs, mail_attach_resolve); run the SQL line again after it';
  end if;
  if to_regprocedure('public.attach_mth265(text[])') is null or to_regprocedure('public.attach_path265(text[], integer)') is null
     or to_regprocedure('public.attach_incl_ok265(text, bigint, bigint, text, text[])') is null or to_regprocedure('public.attach_sig_shape265(text)') is null
     or to_regprocedure('public.attach_org_plan265(uuid)') is null then
    raise exception 'E279 needs E265 first (attach_mth265, attach_path265, attach_incl_ok265, attach_sig_shape265, attach_org_plan265); run the SQL line again after it';
  end if;
end
$pre$;

create or replace function pg_temp.e279_ddl(p_sql text) returns void language plpgsql as $f$
declare i int;
begin
  for i in 1 .. 30 loop
    begin
      execute p_sql;
      return;
    exception when others then
      if sqlerrm = 'tuple concurrently updated' and i < 30 then perform pg_sleep(0.2 + random() * 0.3); else raise; end if;
    end;
  end loop;
end
$f$;

select set_config('anexo.e279_install', 'on', false);

-- 1. PURE RULES (closed lists, no table read; the same numbers as attroad_core.rs and E265) ---------------------------------------------------------------------
create or replace function public.attach_road_plans279() returns text[] language sql immutable set search_path = pg_catalog as
$f$ select array['basic','pro','business','business_pro','business_premium','business_max']::text[] $f$;

-- A8 (his 05:50 word): the full download ledger for Business and above; Basic and Pro (and an unknown package) a count only.
create or replace function public.attach_down_mode279(p_plan text) returns text language sql immutable set search_path = pg_catalog as
$f$ select case when p_plan in ('business','business_pro','business_premium','business_max') then 'ledger' else 'count' end $f$;

create or replace function public.attach_hex279(p_h text, p_len integer) returns boolean language sql immutable set search_path = pg_catalog as
$f$ select p_h is not null and length(p_h) = p_len and p_h ~ '^[0-9a-f]+$' $f$;

create or replace function public.attach_part_bytes279() returns bigint language sql immutable set search_path = pg_catalog as $f$ select 8388608::bigint $f$;
create or replace function public.attach_max_parts279() returns integer language sql immutable set search_path = pg_catalog as $f$ select 36 $f$;

-- A small file is ONE part (E265 began at two parts; the road is now the same for every size).
create or replace function public.attach_parts279(p_total bigint) returns integer language sql immutable set search_path = pg_catalog, public as
$f$ select case when p_total is null or p_total <= 0 then 0 else ((p_total + public.attach_part_bytes279() - 1) / public.attach_part_bytes279())::int end $f$;

create or replace function public.attach_part_size279(p_total bigint, p_idx integer) returns bigint language sql immutable set search_path = pg_catalog, public as
$f$ select case when p_total is null or p_total <= 0 or p_idx is null or p_idx < 0 or p_idx >= public.attach_parts279(p_total) then -1
                when p_idx < public.attach_parts279(p_total) - 1 then public.attach_part_bytes279()
                else p_total - public.attach_part_bytes279() * (public.attach_parts279(p_total) - 1) end $f$;

-- The text the engine signs for one file (Ed25519 AND ML-DSA-65, statement path /receipt/attach.manifest, nonce = first 32 hex of the root).
create or replace function public.attach_manifest_text279(p_org uuid, p_sha256 text, p_total bigint, p_parts integer, p_root text) returns text
language sql immutable set search_path = pg_catalog as
$f$ select 'anexo-attach-manifest-v1|' || p_org::text || '|' || p_sha256 || '|' || p_total::text || '|' || p_parts::text || '|' || p_root $f$;

create or replace function public.attach_down_outcomes279() returns text[] language sql immutable set search_path = pg_catalog as
$f$ select array['opened','verified','part_changed','file_changed','refused','failed']::text[] $f$;

create or replace function public.attach_down_good279(p_outcome text) returns boolean language sql immutable set search_path = pg_catalog as
$f$ select p_outcome in ('opened','verified') $f$;

create or replace function public.attach_roads279() returns text[] language sql immutable set search_path = pg_catalog as
$f$ select array['webtransport','http3']::text[] $f$;

-- Back-fill job states only move forward: queued -> sealing -> verified -> done; failed may be queued again.
create or replace function public.attach_seal_next279(p_old text, p_new text) returns boolean language sql immutable set search_path = pg_catalog as
$f$ select (p_old = 'queued' and p_new in ('sealing','failed')) or (p_old = 'sealing' and p_new in ('verified','failed','queued'))
        or (p_old = 'verified' and p_new in ('done','failed')) or (p_old = 'failed' and p_new = 'queued') $f$;

-- Sealed file length for a plain size (attroad_core.rs: header 49 bytes, a 16-byte tag per part).
create or replace function public.attach_sealed_len279(p_total bigint) returns bigint language sql immutable set search_path = pg_catalog, public as
$f$ select case when p_total is null or p_total <= 0 then -1 else 49 + p_total + 16 * public.attach_parts279(p_total)::bigint end $f$;

-- The shared vector (ATT-3): the same three leaves as attroad_core.rs test shared_vector_with_sql_e279, worked out here from first principles and
-- compared with the E265 functions this file calls. If E265 ever changed its Merkle rule, this answers false and CHECK_E279 fails.
create or replace function public.attach_vector279() returns boolean language plpgsql immutable set search_path = pg_catalog, public as $f$
declare a text := repeat('a', 64); b text := repeat('b', 64); c text := repeat('c', 64);
        la bytea; lb bytea; lc bytea; ab bytea; r text;
begin
  la := sha256(decode('00', 'hex') || decode(a, 'hex')); lb := sha256(decode('00', 'hex') || decode(b, 'hex')); lc := sha256(decode('00', 'hex') || decode(c, 'hex'));
  ab := sha256(decode('01', 'hex') || la || lb);
  r := encode(sha256(decode('01', 'hex') || ab || lc), 'hex');
  return public.attach_mth265(array[a, b, c]) = r
     and public.attach_path265(array[a, b, c], 2) = array[encode(ab, 'hex')]
     and public.attach_incl_ok265(c, 2, 3, r, array[encode(ab, 'hex')])
     and not public.attach_incl_ok265(b, 2, 3, r, array[encode(ab, 'hex')])
     and public.attach_mth265(array[a]) = encode(la, 'hex');
exception when others then
  return false;
end
$f$;

-- PROPERTY proof of the plan rules: for sizes around every boundary the parts add up to the file, only the last part is short, a part outside is -1,
-- the sealed length follows the format, every package has a mode and only the four Business packages get the full ledger.
create or replace function public.attach_road_property279() returns jsonb language plpgsql immutable set search_path = pg_catalog, public as $f$
declare t bigint; n int; i int; s bigint; sum bigint; cases int := 0; bad int := 0; p text;
begin
  foreach t in array array[1, 2, 8388607, 8388608, 8388609, 16777216, 16777217, 26214400, 104857600, 301989888]::bigint[] loop
    n := public.attach_parts279(t); sum := 0;
    for i in 0 .. n - 1 loop
      s := public.attach_part_size279(t, i); sum := sum + s; cases := cases + 1;
      if s <= 0 or s > public.attach_part_bytes279() or (i < n - 1 and s <> public.attach_part_bytes279()) then bad := bad + 1; end if;
    end loop;
    cases := cases + 3;
    if sum <> t then bad := bad + 1; end if;
    if public.attach_part_size279(t, n) <> -1 or public.attach_part_size279(t, -1) <> -1 then bad := bad + 1; end if;
    if public.attach_sealed_len279(t) <> 49 + t + 16 * n then bad := bad + 1; end if;
  end loop;
  foreach p in array public.attach_road_plans279() loop
    cases := cases + 1;
    if public.attach_down_mode279(p) not in ('ledger','count') or (public.attach_down_mode279(p) = 'ledger') <> (p like 'business%') then bad := bad + 1; end if;
  end loop;
  cases := cases + 4;
  if public.attach_down_mode279(null) <> 'count' or public.attach_down_mode279('trial') <> 'count' then bad := bad + 1; end if;
  if public.attach_parts279(0) <> 0 or public.attach_parts279(null) <> 0 or public.attach_sealed_len279(0) <> -1 then bad := bad + 1; end if;
  if not public.attach_seal_next279('queued','sealing') or public.attach_seal_next279('done','queued') or public.attach_seal_next279('sealing','done') then bad := bad + 1; end if;
  return jsonb_build_object('cases', cases, 'bad', bad, 'ok', bad = 0);
end
$f$;

-- 2. THE MANIFEST OF ONE STORED FILE (append-only; one per company file; the root is recomputed by the database when written: ATT-25) --------------------------
create table if not exists public.attach_manifest279 (
  org_id       uuid        not null,
  file_sha256  text        not null,
  total_bytes  bigint      not null,
  parts        integer     not null,
  part_sha256  text[]      not null,
  part_sha512  text[]      not null,
  root_sha256  text        not null,
  sig          text        not null,
  sig_nonce    text        not null,
  source       text        not null default 'engine',
  made_at      timestamptz not null default now(),
  primary key (org_id, file_sha256),
  constraint attach_manifest279_file  check (public.attach_hex279(file_sha256, 64)),
  constraint attach_manifest279_plan  check (total_bytes > 0 and parts = public.attach_parts279(total_bytes) and parts between 1 and public.attach_max_parts279()),
  constraint attach_manifest279_lists check (array_length(part_sha256, 1) = parts and array_length(part_sha512, 1) = parts),
  constraint attach_manifest279_root  check (public.attach_hex279(root_sha256, 64) and sig_nonce = left(root_sha256, 32)),
  constraint attach_manifest279_sig   check (public.attach_sig_shape265(sig)),
  constraint attach_manifest279_src   check (source in ('engine','upload'))
);

create or replace function public.attach_manifest_wall279() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
declare i int;
begin
  if tg_op in ('UPDATE','DELETE','TRUNCATE') then
    raise exception 'attach_manifest279 is append-only (refused: %)', lower(tg_op);
  end if;
  for i in 1 .. new.parts loop
    if not public.attach_hex279(new.part_sha256[i], 64) or not public.attach_hex279(new.part_sha512[i], 128) then
      raise exception 'attach_manifest279: part % has a malformed hash (refused)', i - 1;
    end if;
  end loop;
  if public.attach_mth265(new.part_sha256) is distinct from new.root_sha256 then
    raise exception 'attach_manifest279: the root is not the RFC 9162 root of the parts (refused)';
  end if;
  return new;
end
$f$;
drop trigger if exists attach_manifest_wall279_i on public.attach_manifest279;
create trigger attach_manifest_wall279_i before insert or update or delete on public.attach_manifest279 for each row execute function public.attach_manifest_wall279();
drop trigger if exists attach_manifest_wall279_t on public.attach_manifest279;
create trigger attach_manifest_wall279_t before truncate on public.attach_manifest279 for each statement execute function public.attach_manifest_wall279();
alter table public.attach_manifest279 enable always trigger attach_manifest_wall279_i;
alter table public.attach_manifest279 enable always trigger attach_manifest_wall279_t;

-- 3. THE DOWNLOAD GRANT (E245: the meter and the permission run ONCE in mail_attach_resolve; the parts ride this grant for at most 15 minutes) ---------------
-- The engine makes the grant (32 random bytes) and gives the database only its SHA-256: the database can never replay a grant.
create table if not exists public.attach_down_grants279 (
  grant_sha256   text        primary key,
  user_id        uuid        not null,
  org_id         uuid        not null,
  attachment_id  uuid        not null,
  file_sha256    text        not null,
  rel_path       text        not null,
  filename       text        not null,
  mime_type      text,
  total_bytes    bigint      not null,
  records        integer     not null default 0,
  served         integer     not null default 0,
  created_at     timestamptz not null default now(),
  expires_at     timestamptz not null,
  constraint attach_down_grants279_shape  check (public.attach_hex279(grant_sha256, 64) and public.attach_hex279(file_sha256, 64) and total_bytes > 0),
  constraint attach_down_grants279_window check (expires_at > created_at and expires_at <= created_at + interval '15 minutes'),
  constraint attach_down_grants279_recs   check (records between 0 and 8)
);
alter table public.attach_down_grants279 add column if not exists served integer not null default 0;
do $c$ begin
  if not exists (select 1 from pg_constraint where conname = 'attach_down_grants279_served') then
    alter table public.attach_down_grants279 add constraint attach_down_grants279_served check (served between 0 and 108);
  end if;
end $c$;
create index if not exists attach_down_grants279_user on public.attach_down_grants279 (user_id, expires_at);

create or replace function public.attach_grant_wall279() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op = 'TRUNCATE' then raise exception 'attach_down_grants279: truncate refused'; end if;
  if tg_op = 'UPDATE' then
    if new.grant_sha256 <> old.grant_sha256 or new.user_id <> old.user_id or new.org_id <> old.org_id or new.attachment_id <> old.attachment_id
       or new.file_sha256 <> old.file_sha256 or new.rel_path <> old.rel_path or new.total_bytes <> old.total_bytes or new.created_at <> old.created_at
       or new.expires_at <> old.expires_at then
      raise exception 'attach_down_grants279: a grant never changes who, what or how long (refused)';
    end if;
    if new.records < old.records then raise exception 'attach_down_grants279: the record count only grows (refused)'; end if;
    if new.served < old.served then raise exception 'attach_down_grants279: the served count only grows (refused)'; end if;
    return new;
  end if;
  if tg_op = 'DELETE' and old.expires_at > now() and current_setting('anexo.e279_sweep', true) is distinct from 'on' then
    raise exception 'attach_down_grants279: a live grant is removed only by the sweep after it ended (refused)';
  end if;
  return old;
end
$f$;
drop trigger if exists attach_grant_wall279_u on public.attach_down_grants279;
create trigger attach_grant_wall279_u before update or delete on public.attach_down_grants279 for each row execute function public.attach_grant_wall279();
drop trigger if exists attach_grant_wall279_t on public.attach_down_grants279;
create trigger attach_grant_wall279_t before truncate on public.attach_down_grants279 for each statement execute function public.attach_grant_wall279();
alter table public.attach_down_grants279 enable always trigger attach_grant_wall279_u;
alter table public.attach_down_grants279 enable always trigger attach_grant_wall279_t;

-- The company of a file the person may open. Permission is NOT decided here: this runs only after mail_attach_resolve said ok for the same person and id.
create or replace function public.attach_file_org279(p_user uuid, p_id uuid) returns uuid language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare o uuid;
begin
  select a.org_id into o from public.mail_outbound_attachments a where a.id = p_id and a.user_id = p_user;
  if o is not null then return o; end if;
  if to_regclass('public.mail_attachments') is not null then
    execute 'select x.org_id from public.mail_attachments x where x.id = $1 and x.sha256 is not null' into o using p_id;
    if o is not null then return o; end if;
  end if;
  if to_regclass('public.calendar_event_files') is not null then
    execute 'select f.org_id from public.calendar_event_files f where f.id = $1' into o using p_id;
  end if;
  return o;
end
$f$;

-- DOOR 1: open a download. Resolves ONCE (permission + the E245 meter on the plain size: ATT-41), writes the grant, answers the manifest if one exists.
create or replace function public.attach_down_plan279(p_user uuid, p_id uuid, p_grant_sha256 text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare r jsonb; o uuid; m public.attach_manifest279%rowtype; live int; total bigint; sha text; plan text;
begin
  if p_user is null or p_id is null or not public.attach_hex279(p_grant_sha256, 64) then
    return jsonb_build_object('ok', false, 'error', 'grant_refused');
  end if;
  select count(*) into live from public.attach_down_grants279 g where g.user_id = p_user and g.expires_at > now();
  if live >= 60 then return jsonb_build_object('ok', false, 'error', 'too_many_downloads'); end if;
  r := public.mail_attach_resolve(p_user, p_id);
  if coalesce((r ->> 'ok')::boolean, false) is not true then return r; end if;
  o := public.attach_file_org279(p_user, p_id);
  sha := r ->> 'sha256'; total := (r ->> 'size_bytes')::bigint;
  if o is null or not public.attach_hex279(sha, 64) or coalesce(total, 0) <= 0 then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if public.attach_parts279(total) > public.attach_max_parts279() then return jsonb_build_object('ok', false, 'error', 'too_large'); end if;
  begin
    insert into public.attach_down_grants279 (grant_sha256, user_id, org_id, attachment_id, file_sha256, rel_path, filename, mime_type, total_bytes, expires_at)
      values (p_grant_sha256, p_user, o, p_id, sha, r ->> 'rel_path', coalesce(r ->> 'filename', 'file'), r ->> 'mime_type', total, now() + interval '15 minutes');
  exception when unique_violation then
    return jsonb_build_object('ok', false, 'error', 'grant_refused');
  end;
  select * into m from public.attach_manifest279 x where x.org_id = o and x.file_sha256 = sha;
  plan := public.attach_org_plan265(o);
  return jsonb_build_object('ok', true, 'org_id', o, 'file_sha256', sha, 'total_bytes', total, 'rel_path', r ->> 'rel_path',
    'filename', coalesce(r ->> 'filename', 'file'), 'mime_type', r ->> 'mime_type', 'parts', public.attach_parts279(total),
    'part_bytes', public.attach_part_bytes279(), 'mode', public.attach_down_mode279(plan), 'expires_in_s', 900,
    'sealed', exists (select 1 from public.attach_seal279 z where z.org_id = o and z.file_sha256 = sha),
    'manifest', case when m.org_id is null then null else jsonb_build_object('root', m.root_sha256, 'part_sha256', to_jsonb(m.part_sha256),
      'sig', m.sig, 'nonce', m.sig_nonce, 'source', m.source,
      'text', public.attach_manifest_text279(o, sha, total, m.parts, m.root_sha256)) end);
end
$f$;

-- DOOR 2: keep the manifest the engine built from the stored bytes (once per company file; a second, different manifest is refused).
create or replace function public.attach_manifest_put279(p_org uuid, p_sha256 text, p_total bigint, p_part_sha256 text[], p_part_sha512 text[],
  p_root text, p_sig text, p_nonce text, p_source text default 'engine') returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare n int; have public.attach_manifest279%rowtype; b bigint;
begin
  if p_org is null or not public.attach_hex279(p_sha256, 64) or coalesce(p_total, 0) <= 0 then return jsonb_build_object('ok', false, 'error', 'shape_refused'); end if;
  n := public.attach_parts279(p_total);
  if n < 1 or n > public.attach_max_parts279() or coalesce(array_length(p_part_sha256, 1), 0) <> n or coalesce(array_length(p_part_sha512, 1), 0) <> n then
    return jsonb_build_object('ok', false, 'error', 'parts_refused');
  end if;
  if exists (select 1 from unnest(p_part_sha256) h where not public.attach_hex279(h, 64)) or exists (select 1 from unnest(p_part_sha512) h where not public.attach_hex279(h, 128)) then
    return jsonb_build_object('ok', false, 'error', 'hash_refused');
  end if;
  if not public.attach_hex279(p_root, 64) or public.attach_mth265(p_part_sha256) is distinct from p_root then return jsonb_build_object('ok', false, 'error', 'root_refused'); end if;
  if p_nonce is distinct from left(p_root, 32) or not coalesce(public.attach_sig_shape265(p_sig), false) then return jsonb_build_object('ok', false, 'error', 'signature_refused'); end if;
  if p_source not in ('engine','upload') then return jsonb_build_object('ok', false, 'error', 'source_refused'); end if;
  select size_bytes into b from public.org_attachment_blobs where org_id = p_org and sha256 = p_sha256;
  if b is null then return jsonb_build_object('ok', false, 'error', 'file_unknown'); end if;
  if b <> p_total then return jsonb_build_object('ok', false, 'error', 'size_refused'); end if;
  perform pg_advisory_xact_lock(hashtextextended('anexo.attach_manifest279:' || p_org::text || ':' || p_sha256, 0));
  select * into have from public.attach_manifest279 x where x.org_id = p_org and x.file_sha256 = p_sha256;
  if have.org_id is not null then
    if have.root_sha256 = p_root and have.part_sha512 = p_part_sha512 then return jsonb_build_object('ok', true, 'already', true, 'root', have.root_sha256); end if;
    return jsonb_build_object('ok', false, 'error', 'manifest_differs');
  end if;
  insert into public.attach_manifest279 (org_id, file_sha256, total_bytes, parts, part_sha256, part_sha512, root_sha256, sig, sig_nonce, source)
    values (p_org, p_sha256, p_total, n, p_part_sha256, p_part_sha512, p_root, p_sig, p_nonce, p_source);
  return jsonb_build_object('ok', true, 'already', false, 'root', p_root);
end
$f$;

-- DOOR 3: one part of a granted download: where it is, both hashes and the RFC 9162 inclusion path against the signed root (A3). No meter, no resolve:
-- the meter ran ONCE in door 1, so one grant serves at most three times its parts (a retry or a resume), then a new plan (and a new meter line) is needed.
-- `sealed` comes from the seal registry: a reader never decides sealed or plain from a person's own bytes.
create or replace function public.attach_down_part279(p_user uuid, p_grant_sha256 text, p_idx integer) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare g public.attach_down_grants279%rowtype; m public.attach_manifest279%rowtype;
begin
  if p_user is null or not public.attach_hex279(p_grant_sha256, 64) then return jsonb_build_object('ok', false, 'error', 'grant_refused'); end if;
  select * into g from public.attach_down_grants279 x where x.grant_sha256 = p_grant_sha256 and x.user_id = p_user for update;
  if g.grant_sha256 is null then return jsonb_build_object('ok', false, 'error', 'grant_refused'); end if;
  if g.expires_at <= now() then return jsonb_build_object('ok', false, 'error', 'grant_ended'); end if;
  select * into m from public.attach_manifest279 x where x.org_id = g.org_id and x.file_sha256 = g.file_sha256;
  if m.org_id is null then return jsonb_build_object('ok', false, 'error', 'manifest_missing'); end if;
  if p_idx is null or p_idx < 0 or p_idx >= m.parts then return jsonb_build_object('ok', false, 'error', 'part_outside'); end if;
  if g.served >= m.parts * 3 then return jsonb_build_object('ok', false, 'error', 'too_many_parts'); end if;
  update public.attach_down_grants279 set served = served + 1 where grant_sha256 = p_grant_sha256;
  return jsonb_build_object('ok', true, 'org_id', g.org_id, 'rel_path', g.rel_path, 'file_sha256', g.file_sha256, 'total_bytes', g.total_bytes, 'parts', m.parts,
    'idx', p_idx, 'size', public.attach_part_size279(g.total_bytes, p_idx), 'sha256', m.part_sha256[p_idx + 1], 'sha512', m.part_sha512[p_idx + 1],
    'path', to_jsonb(public.attach_path265(m.part_sha256, p_idx)), 'root', m.root_sha256,
    'sealed', exists (select 1 from public.attach_seal279 z where z.org_id = g.org_id and z.file_sha256 = g.file_sha256));
end
$f$;

-- 4. THE DOWNLOAD RECORD (A8) -----------------------------------------------------------------------------------------------------------------------------------
-- Business, Business Pro, Premium, Max: one line per event on a SHA-256 AND SHA-512 chain per company (who, when, which file hash, outcome, road; failures too;
-- no file name, no address). Basic and Pro: a count per company per day, no line about a person.
create table if not exists public.attach_down_ledger279 (
  org_id       uuid        not null,
  seq          bigint      not null,
  user_id      uuid        not null,
  file_sha256  text        not null,
  outcome      text        not null,
  road         text        not null,
  at           timestamptz not null,
  prev256      text        not null,
  line256      text        not null,
  prev512      text        not null,
  line512      text        not null,
  primary key (org_id, seq),
  constraint attach_down_ledger279_shape check (seq >= 1 and public.attach_hex279(file_sha256, 64) and public.attach_hex279(prev256, 64) and public.attach_hex279(line256, 64)
                                                and public.attach_hex279(prev512, 128) and public.attach_hex279(line512, 128)),
  constraint attach_down_ledger279_outcome check (outcome = any (public.attach_down_outcomes279())),
  constraint attach_down_ledger279_road    check (road = any (public.attach_roads279()))
);

create or replace function public.attach_down_genesis279(p_org uuid, p_alg text) returns text language sql immutable set search_path = pg_catalog as
$f$ select case when p_alg = 'sha512' then encode(sha512(convert_to('anexo-attach-down-v1|genesis|' || p_org::text, 'UTF8')), 'hex')
                else encode(sha256(convert_to('anexo-attach-down-v1|genesis|' || p_org::text, 'UTF8')), 'hex') end $f$;

create or replace function public.attach_down_line_text279(p_org uuid, p_seq bigint, p_user uuid, p_file text, p_outcome text, p_road text, p_at timestamptz) returns text
language sql immutable set search_path = pg_catalog as
$f$ select 'anexo-attach-down-v1|' || p_org::text || '|' || p_seq::text || '|' || p_user::text || '|' || p_file || '|' || p_outcome || '|' || p_road || '|'
           || floor(extract(epoch from p_at))::bigint::text $f$;

-- Every line is checked by the database WHEN IT IS WRITTEN: its place, the line before, both hashes. Update, delete and truncate are refused.
create or replace function public.attach_down_ledger_wall279() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
declare last public.attach_down_ledger279%rowtype; t text; p256 text; p512 text;
begin
  if tg_op in ('UPDATE','DELETE','TRUNCATE') then
    raise exception 'attach_down_ledger279 is append-only (refused: %)', lower(tg_op);
  end if;
  select * into last from public.attach_down_ledger279 x where x.org_id = new.org_id order by x.seq desc limit 1;
  if new.seq <> coalesce(last.seq, 0) + 1 then raise exception 'attach_down_ledger279: line % is out of order (refused)', new.seq; end if;
  p256 := coalesce(last.line256, public.attach_down_genesis279(new.org_id, 'sha256'));
  p512 := coalesce(last.line512, public.attach_down_genesis279(new.org_id, 'sha512'));
  t := public.attach_down_line_text279(new.org_id, new.seq, new.user_id, new.file_sha256, new.outcome, new.road, new.at);
  if new.prev256 <> p256 or new.prev512 <> p512
     or new.line256 <> encode(sha256(convert_to(p256 || '|' || t, 'UTF8')), 'hex')
     or new.line512 <> encode(sha512(convert_to(p512 || '|' || t, 'UTF8')), 'hex') then
    raise exception 'attach_down_ledger279: the line does not continue the chain (refused)';
  end if;
  return new;
end
$f$;
drop trigger if exists attach_down_ledger_wall279_i on public.attach_down_ledger279;
create trigger attach_down_ledger_wall279_i before insert or update or delete on public.attach_down_ledger279 for each row execute function public.attach_down_ledger_wall279();
drop trigger if exists attach_down_ledger_wall279_t on public.attach_down_ledger279;
create trigger attach_down_ledger_wall279_t before truncate on public.attach_down_ledger279 for each statement execute function public.attach_down_ledger_wall279();
alter table public.attach_down_ledger279 enable always trigger attach_down_ledger_wall279_i;
alter table public.attach_down_ledger279 enable always trigger attach_down_ledger_wall279_t;

create or replace function public.attach_down_verify279(p_org uuid) returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare l record; p256 text := public.attach_down_genesis279(p_org, 'sha256'); p512 text := public.attach_down_genesis279(p_org, 'sha512'); t text; n bigint := 0;
begin
  for l in select * from public.attach_down_ledger279 x where x.org_id = p_org order by x.seq loop
    n := n + 1;
    t := public.attach_down_line_text279(l.org_id, l.seq, l.user_id, l.file_sha256, l.outcome, l.road, l.at);
    if l.seq <> n then return jsonb_build_object('ok', false, 'alg', 'order', 'broken_at', l.seq, 'lines', n); end if;
    if l.prev256 <> p256 or l.line256 <> encode(sha256(convert_to(p256 || '|' || t, 'UTF8')), 'hex') then
      return jsonb_build_object('ok', false, 'alg', 'sha256', 'broken_at', l.seq, 'lines', n);
    end if;
    if l.prev512 <> p512 or l.line512 <> encode(sha512(convert_to(p512 || '|' || t, 'UTF8')), 'hex') then
      return jsonb_build_object('ok', false, 'alg', 'sha512', 'broken_at', l.seq, 'lines', n);
    end if;
    p256 := l.line256; p512 := l.line512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'head256', p256, 'head512', p512);
end
$f$;

create table if not exists public.attach_down_counts279 (
  org_id  uuid   not null,
  day     date   not null,
  ok_n    bigint not null default 0,
  fail_n  bigint not null default 0,
  primary key (org_id, day),
  constraint attach_down_counts279_n check (ok_n >= 0 and fail_n >= 0)
);

create or replace function public.attach_down_counts_wall279() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op in ('DELETE','TRUNCATE') then raise exception 'attach_down_counts279: a count is never removed (refused: %)', lower(tg_op); end if;
  if current_setting('anexo.e279_count_door', true) is distinct from 'on' then raise exception 'attach_down_counts279: written only through its door (refused)'; end if;
  if tg_op = 'UPDATE' and (new.org_id <> old.org_id or new.day <> old.day or new.ok_n < old.ok_n or new.fail_n < old.fail_n) then
    raise exception 'attach_down_counts279: a count only grows (refused)';
  end if;
  return new;
end
$f$;
drop trigger if exists attach_down_counts_wall279_w on public.attach_down_counts279;
create trigger attach_down_counts_wall279_w before insert or update or delete on public.attach_down_counts279 for each row execute function public.attach_down_counts_wall279();
drop trigger if exists attach_down_counts_wall279_t on public.attach_down_counts279;
create trigger attach_down_counts_wall279_t before truncate on public.attach_down_counts279 for each statement execute function public.attach_down_counts_wall279();
alter table public.attach_down_counts279 enable always trigger attach_down_counts_wall279_w;
alter table public.attach_down_counts279 enable always trigger attach_down_counts_wall279_t;

-- DOOR 4: record one event of a granted download. The package decides the form at the moment of the event (ledger line or count); at most 8 events per grant.
create or replace function public.attach_down_record279(p_user uuid, p_grant_sha256 text, p_outcome text, p_road text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare g public.attach_down_grants279%rowtype; mode text; last public.attach_down_ledger279%rowtype; s bigint; t text; p256 text; p512 text; ts timestamptz := clock_timestamp();
begin
  if p_user is null or not public.attach_hex279(p_grant_sha256, 64) then return jsonb_build_object('ok', false, 'error', 'grant_refused'); end if;
  if p_outcome is null or not (p_outcome = any (public.attach_down_outcomes279())) then return jsonb_build_object('ok', false, 'error', 'outcome_refused'); end if;
  if p_road is null or not (p_road = any (public.attach_roads279())) then return jsonb_build_object('ok', false, 'error', 'road_refused'); end if;
  select * into g from public.attach_down_grants279 x where x.grant_sha256 = p_grant_sha256 and x.user_id = p_user for update;
  if g.grant_sha256 is null then return jsonb_build_object('ok', false, 'error', 'grant_refused'); end if;
  if g.expires_at <= now() - interval '1 hour' then return jsonb_build_object('ok', false, 'error', 'grant_ended'); end if;
  if g.records >= 8 then return jsonb_build_object('ok', false, 'error', 'too_many_records'); end if;
  update public.attach_down_grants279 set records = records + 1 where grant_sha256 = p_grant_sha256;
  mode := public.attach_down_mode279(public.attach_org_plan265(g.org_id));
  if mode = 'ledger' then
    perform pg_advisory_xact_lock(hashtextextended('anexo.attach_down279:' || g.org_id::text, 0));
    select * into last from public.attach_down_ledger279 x where x.org_id = g.org_id order by x.seq desc limit 1;
    s := coalesce(last.seq, 0) + 1;
    p256 := coalesce(last.line256, public.attach_down_genesis279(g.org_id, 'sha256'));
    p512 := coalesce(last.line512, public.attach_down_genesis279(g.org_id, 'sha512'));
    t := public.attach_down_line_text279(g.org_id, s, p_user, g.file_sha256, p_outcome, p_road, ts);
    insert into public.attach_down_ledger279 (org_id, seq, user_id, file_sha256, outcome, road, at, prev256, line256, prev512, line512)
      values (g.org_id, s, p_user, g.file_sha256, p_outcome, p_road, ts, p256, encode(sha256(convert_to(p256 || '|' || t, 'UTF8')), 'hex'),
              p512, encode(sha512(convert_to(p512 || '|' || t, 'UTF8')), 'hex'));
    return jsonb_build_object('ok', true, 'mode', 'ledger', 'seq', s);
  end if;
  perform set_config('anexo.e279_count_door', 'on', true);
  insert into public.attach_down_counts279 (org_id, day, ok_n, fail_n)
    values (g.org_id, (ts at time zone 'UTC')::date, case when public.attach_down_good279(p_outcome) then 1 else 0 end, case when public.attach_down_good279(p_outcome) then 0 else 1 end)
    on conflict (org_id, day) do update set ok_n = public.attach_down_counts279.ok_n + excluded.ok_n, fail_n = public.attach_down_counts279.fail_n + excluded.fail_n;
  perform set_config('anexo.e279_count_door', 'off', true);
  return jsonb_build_object('ok', true, 'mode', 'count');
end
$f$;

-- The owner's view of the company download record (Business and above; newest first, keyset by seq; Basic and Pro get their counts).
create or replace function public.attach_down_history279(p_org uuid, p_before bigint default null, p_limit integer default 50) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare mode text := public.attach_down_mode279(public.attach_org_plan265(p_org)); lim int := least(greatest(coalesce(p_limit, 50), 1), 200);
begin
  if p_org is null then return jsonb_build_object('ok', false, 'error', 'org_needed'); end if;
  if mode = 'count' then
    return jsonb_build_object('ok', true, 'mode', 'count', 'days', coalesce((select jsonb_agg(jsonb_build_object('day', c.day, 'ok', c.ok_n, 'failed', c.fail_n) order by c.day desc)
      from (select * from public.attach_down_counts279 x where x.org_id = p_org order by x.day desc limit lim) c), '[]'::jsonb));
  end if;
  return jsonb_build_object('ok', true, 'mode', 'ledger', 'verify', public.attach_down_verify279(p_org),
    'lines', coalesce((select jsonb_agg(jsonb_build_object('seq', l.seq, 'user_id', l.user_id, 'file_sha256', l.file_sha256, 'outcome', l.outcome, 'road', l.road, 'at', l.at) order by l.seq desc)
      from (select * from public.attach_down_ledger279 x where x.org_id = p_org and (p_before is null or x.seq < p_before) order by x.seq desc limit lim) l), '[]'::jsonb));
end
$f$;

-- Ended grants are removed by the sweep (dry run first). A live grant is never removed.
create or replace function public.attach_down_sweep279(p_apply boolean default false) returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare n bigint;
begin
  select count(*) into n from public.attach_down_grants279 g where g.expires_at < now() - interval '1 hour';
  if coalesce(p_apply, false) is not true then return jsonb_build_object('ok', true, 'dry_run', true, 'would_remove', n); end if;
  perform set_config('anexo.e279_sweep', 'on', true);
  delete from public.attach_down_grants279 g where g.expires_at < now() - interval '1 hour';
  perform set_config('anexo.e279_sweep', 'off', true);
  return jsonb_build_object('ok', true, 'dry_run', false, 'removed', n);
end
$f$;

-- 5. SEALING AT REST (A6) AND THE BACK-FILL OF OLD FILES (his word: "PEECHAY SE BANDH KERO") --------------------------------------------------------------------
-- 5a. The switch. ONE row. Born OFF. The CHECK is the law of R1, R4 and R5: the sealer can never be ON while a reader that cannot open a sealed file exists,
--     or while the second copy of the vault key (his own computer and a USB, his 06:08 word) is not confirmed. Changed only through its doors, each a ledger line.
create table if not exists public.attach_seal_switch279 (
  id             integer     primary key default 1,
  sealer_on      boolean     not null default false,
  plain_readers  integer     not null default 4,
  key_copy_ok    boolean     not null default false,
  reason         text        not null default 'born off: 4 plain readers (download, mail send, old sender, account export), key copy not confirmed',
  updated_at     timestamptz not null default now(),
  constraint attach_seal_switch279_one   check (id = 1),
  constraint attach_seal_switch279_count check (plain_readers between 0 and 20),
  constraint attach_seal_switch279_law   check (not sealer_on or (plain_readers = 0 and key_copy_ok))
);
insert into public.attach_seal_switch279 (id) values (1) on conflict (id) do nothing;

create or replace function public.attach_seal_switch_wall279() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op in ('DELETE','TRUNCATE') then raise exception 'attach_seal_switch279: the switch row is never removed (refused: %)', lower(tg_op); end if;
  if current_setting('anexo.e279_switch_door', true) is distinct from 'on' and current_setting('anexo.e279_install', true) is distinct from 'on' then
    raise exception 'attach_seal_switch279: changed only through its doors (refused)';
  end if;
  if tg_op = 'UPDATE' then new.updated_at := now(); end if;
  return new;
end
$f$;
drop trigger if exists attach_seal_switch_wall279_w on public.attach_seal_switch279;
create trigger attach_seal_switch_wall279_w before insert or update or delete on public.attach_seal_switch279 for each row execute function public.attach_seal_switch_wall279();
drop trigger if exists attach_seal_switch_wall279_t on public.attach_seal_switch279;
create trigger attach_seal_switch_wall279_t before truncate on public.attach_seal_switch279 for each statement execute function public.attach_seal_switch_wall279();
alter table public.attach_seal_switch279 enable always trigger attach_seal_switch_wall279_w;
alter table public.attach_seal_switch279 enable always trigger attach_seal_switch_wall279_t;

create or replace function public.attach_seal_note279(p_what text, p_detail jsonb) returns void language plpgsql security definer set search_path = public, pg_temp as $f$
begin
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is not null then
    perform public.org_ledger_append225('attach.seal', p_what, p_detail);
  end if;
end
$f$;

-- ATT-30: the number of readers that cannot open a sealed file. The engine and the gate count them; a person writes the number here with a reason.
create or replace function public.attach_seal_readers_set279(p_n integer, p_reason text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare cur public.attach_seal_switch279%rowtype;
begin
  select * into cur from public.attach_seal_switch279 where id = 1 for update;
  if p_n is null or p_n < 0 or p_n > 20 then return jsonb_build_object('ok', false, 'error', 'count_refused'); end if;
  if length(btrim(coalesce(p_reason, ''))) < 10 then return jsonb_build_object('ok', false, 'error', 'reason_10_characters'); end if;
  if cur.sealer_on and p_n > 0 then return jsonb_build_object('ok', false, 'error', 'sealer_is_on'); end if;
  if coalesce(p_apply, false) is not true then return jsonb_build_object('ok', true, 'dry_run', true, 'from', cur.plain_readers, 'to', p_n); end if;
  perform set_config('anexo.e279_switch_door', 'on', true);
  update public.attach_seal_switch279 set plain_readers = p_n, reason = btrim(p_reason) where id = 1;
  perform set_config('anexo.e279_switch_door', 'off', true);
  perform public.attach_seal_note279('plain_readers', jsonb_build_object('from', cur.plain_readers, 'to', p_n, 'reason', btrim(p_reason)));
  return jsonb_build_object('ok', true, 'dry_run', false, 'plain_readers', p_n);
end
$f$;

-- ATT-40 (R5, his 06:08 word): the second copy of the vault key is on his own computer and a USB. Confirmed here by his hands, never by the engine.
create or replace function public.attach_seal_key_copy279(p_confirmed boolean, p_reason text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare cur public.attach_seal_switch279%rowtype;
begin
  select * into cur from public.attach_seal_switch279 where id = 1 for update;
  if p_confirmed is null then return jsonb_build_object('ok', false, 'error', 'answer_needed'); end if;
  if length(btrim(coalesce(p_reason, ''))) < 10 then return jsonb_build_object('ok', false, 'error', 'reason_10_characters'); end if;
  if cur.sealer_on and not p_confirmed then return jsonb_build_object('ok', false, 'error', 'sealer_is_on'); end if;
  if coalesce(p_apply, false) is not true then return jsonb_build_object('ok', true, 'dry_run', true, 'from', cur.key_copy_ok, 'to', p_confirmed); end if;
  perform set_config('anexo.e279_switch_door', 'on', true);
  update public.attach_seal_switch279 set key_copy_ok = p_confirmed, reason = btrim(p_reason) where id = 1;
  perform set_config('anexo.e279_switch_door', 'off', true);
  perform public.attach_seal_note279('key_copy', jsonb_build_object('from', cur.key_copy_ok, 'to', p_confirmed, 'reason', btrim(p_reason)));
  return jsonb_build_object('ok', true, 'dry_run', false, 'key_copy_ok', p_confirmed);
end
$f$;

create or replace function public.attach_seal_switch_set279(p_on boolean, p_reason text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare cur public.attach_seal_switch279%rowtype;
begin
  select * into cur from public.attach_seal_switch279 where id = 1 for update;
  if p_on is null then return jsonb_build_object('ok', false, 'error', 'answer_needed'); end if;
  if length(btrim(coalesce(p_reason, ''))) < 10 then return jsonb_build_object('ok', false, 'error', 'reason_10_characters'); end if;
  if p_on and cur.plain_readers > 0 then return jsonb_build_object('ok', false, 'error', 'plain_readers_exist', 'plain_readers', cur.plain_readers); end if;
  if p_on and not cur.key_copy_ok then return jsonb_build_object('ok', false, 'error', 'key_copy_not_confirmed'); end if;
  if coalesce(p_apply, false) is not true then return jsonb_build_object('ok', true, 'dry_run', true, 'from', cur.sealer_on, 'to', p_on); end if;
  perform set_config('anexo.e279_switch_door', 'on', true);
  update public.attach_seal_switch279 set sealer_on = p_on, reason = btrim(p_reason) where id = 1;
  perform set_config('anexo.e279_switch_door', 'off', true);
  perform public.attach_seal_note279('sealer', jsonb_build_object('from', cur.sealer_on, 'to', p_on, 'reason', btrim(p_reason)));
  return jsonb_build_object('ok', true, 'dry_run', false, 'sealer_on', p_on);
end
$f$;

-- 5b. The seal registry: one row per sealed company file, append-only (ATT-24). The key itself is never here: only the id of the wrapped file key.
create table if not exists public.attach_seal279 (
  org_id        uuid        not null,
  file_sha256   text        not null,
  seal_version  integer     not null default 1,
  key_id        text        not null,
  parts         integer     not null,
  plain_bytes   bigint      not null,
  sealed_bytes  bigint      not null,
  sealed_at     timestamptz not null default now(),
  primary key (org_id, file_sha256),
  constraint attach_seal279_shape check (public.attach_hex279(file_sha256, 64) and public.attach_hex279(key_id, 32) and seal_version = 1),
  constraint attach_seal279_plan  check (plain_bytes > 0 and parts = public.attach_parts279(plain_bytes) and sealed_bytes = public.attach_sealed_len279(plain_bytes))
);

create or replace function public.attach_seal_wall279() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op in ('UPDATE','DELETE','TRUNCATE') then raise exception 'attach_seal279 is append-only (refused: %)', lower(tg_op); end if;
  if not (select s.sealer_on from public.attach_seal_switch279 s where s.id = 1) then
    raise exception 'attach_seal279: the sealer is off; no file is recorded as sealed (refused)';
  end if;
  return new;
end
$f$;
drop trigger if exists attach_seal_wall279_w on public.attach_seal279;
create trigger attach_seal_wall279_w before insert or update or delete on public.attach_seal279 for each row execute function public.attach_seal_wall279();
drop trigger if exists attach_seal_wall279_t on public.attach_seal279;
create trigger attach_seal_wall279_t before truncate on public.attach_seal279 for each statement execute function public.attach_seal_wall279();
alter table public.attach_seal279 enable always trigger attach_seal_wall279_w;
alter table public.attach_seal279 enable always trigger attach_seal_wall279_t;

-- 5c. The back-fill job list (ATT-26): one row per old company file; states only forward; the plain file is removed by the engine only after `verified`.
create table if not exists public.attach_seal_jobs279 (
  org_id       uuid        not null,
  file_sha256  text        not null,
  state        text        not null default 'queued',
  tries        integer     not null default 0,
  last_reason  text,
  queued_at    timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  primary key (org_id, file_sha256),
  constraint attach_seal_jobs279_state  check (state in ('queued','sealing','verified','done','failed')),
  constraint attach_seal_jobs279_tries  check (tries between 0 and 50),
  constraint attach_seal_jobs279_reason check (last_reason is null or last_reason in ('file_missing','hash_mismatch','scan_refused','key_missing','write_failed','verify_failed','stopped'))
);
create index if not exists attach_seal_jobs279_state on public.attach_seal_jobs279 (state, updated_at);

create or replace function public.attach_seal_jobs_wall279() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op in ('DELETE','TRUNCATE') then raise exception 'attach_seal_jobs279: a job row is never removed (refused: %)', lower(tg_op); end if;
  if tg_op = 'UPDATE' then
    if new.org_id <> old.org_id or new.file_sha256 <> old.file_sha256 or new.queued_at <> old.queued_at then
      raise exception 'attach_seal_jobs279: identity columns never change (refused)';
    end if;
    if old.state = 'done' then raise exception 'attach_seal_jobs279: a finished job is final (refused)'; end if;
    if new.state <> old.state and not public.attach_seal_next279(old.state, new.state) then
      raise exception 'attach_seal_jobs279: state % -> % refused', old.state, new.state;
    end if;
    if new.state = 'done' and not exists (select 1 from public.attach_seal279 s where s.org_id = new.org_id and s.file_sha256 = new.file_sha256) then
      raise exception 'attach_seal_jobs279: done needs the seal registry row (refused)';
    end if;
    new.updated_at := now();
  end if;
  return new;
end
$f$;
drop trigger if exists attach_seal_jobs_wall279_w on public.attach_seal_jobs279;
create trigger attach_seal_jobs_wall279_w before update or delete on public.attach_seal_jobs279 for each row execute function public.attach_seal_jobs_wall279();
drop trigger if exists attach_seal_jobs_wall279_t on public.attach_seal_jobs279;
create trigger attach_seal_jobs_wall279_t before truncate on public.attach_seal_jobs279 for each statement execute function public.attach_seal_jobs_wall279();
alter table public.attach_seal_jobs279 enable always trigger attach_seal_jobs_wall279_w;
alter table public.attach_seal_jobs279 enable always trigger attach_seal_jobs_wall279_t;

-- What the engine and every reader ask before they touch a file.
create or replace function public.attach_seal_state279() returns jsonb language sql stable security definer set search_path = public, pg_temp as
$f$ select jsonb_build_object('sealer_on', s.sealer_on, 'plain_readers', s.plain_readers, 'key_copy_ok', s.key_copy_ok, 'reason', s.reason,
      'sealed', (select count(*) from public.attach_seal279),
      'unsealed', (select count(*) from public.org_attachment_blobs b where not exists (select 1 from public.attach_seal279 x where x.org_id = b.org_id and x.file_sha256 = b.sha256)),
      'jobs', coalesce((select jsonb_object_agg(j.state, j.n) from (select state, count(*) as n from public.attach_seal_jobs279 group by state) j), '{}'::jsonb))
    from public.attach_seal_switch279 s where s.id = 1 $f$;

-- Queue the old files (dry run first; one company at a time when p_org is given; never queues a sealed file twice). Refused while the sealer is off.
create or replace function public.attach_seal_plan279(p_apply boolean default false, p_org uuid default null, p_limit integer default 500) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare n bigint; lim int := least(greatest(coalesce(p_limit, 500), 1), 5000); done bigint := 0;
begin
  select count(*) into n from public.org_attachment_blobs b
   where (p_org is null or b.org_id = p_org) and b.size_bytes > 0
     and not exists (select 1 from public.attach_seal279 x where x.org_id = b.org_id and x.file_sha256 = b.sha256)
     and not exists (select 1 from public.attach_seal_jobs279 j where j.org_id = b.org_id and j.file_sha256 = b.sha256);
  if coalesce(p_apply, false) is not true then return jsonb_build_object('ok', true, 'dry_run', true, 'would_queue', least(n, lim), 'waiting', n); end if;
  if not (select s.sealer_on from public.attach_seal_switch279 s where s.id = 1) then return jsonb_build_object('ok', false, 'error', 'sealer_off', 'waiting', n); end if;
  insert into public.attach_seal_jobs279 (org_id, file_sha256)
    select b.org_id, b.sha256 from public.org_attachment_blobs b
     where (p_org is null or b.org_id = p_org) and b.size_bytes > 0
       and not exists (select 1 from public.attach_seal279 x where x.org_id = b.org_id and x.file_sha256 = b.sha256)
       and not exists (select 1 from public.attach_seal_jobs279 j where j.org_id = b.org_id and j.file_sha256 = b.sha256)
     order by b.created_at limit lim
    on conflict do nothing;
  get diagnostics done = row_count;
  return jsonb_build_object('ok', true, 'dry_run', false, 'queued', done, 'waiting', n - done);
end
$f$;

-- The sealer takes work: nothing while the switch is off; rows are locked so two workers never take the same file.
create or replace function public.attach_seal_claim279(p_n integer default 4) returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare out jsonb;
begin
  if not (select s.sealer_on from public.attach_seal_switch279 s where s.id = 1) then return jsonb_build_object('ok', true, 'sealer_on', false, 'jobs', '[]'::jsonb); end if;
  with pick as (
    select j.org_id, j.file_sha256 from public.attach_seal_jobs279 j where j.state = 'queued' order by j.queued_at limit least(greatest(coalesce(p_n, 4), 1), 32) for update skip locked
  ), upd as (
    update public.attach_seal_jobs279 j set state = 'sealing', tries = least(j.tries + 1, 50) from pick p where j.org_id = p.org_id and j.file_sha256 = p.file_sha256
    returning j.org_id, j.file_sha256
  )
  select coalesce(jsonb_agg(jsonb_build_object('org_id', u.org_id, 'file_sha256', u.file_sha256, 'rel_path', b.rel_path, 'size_bytes', b.size_bytes)), '[]'::jsonb) into out
    from upd u join public.org_attachment_blobs b on b.org_id = u.org_id and b.sha256 = u.file_sha256;
  return jsonb_build_object('ok', true, 'sealer_on', true, 'jobs', out);
end
$f$;

-- The engine reports the sealed file (registry row) and moves the job; a wrong length or a wrong plan is refused by the registry CHECK.
-- K11.1 ATT-18: the registry keeps the WRAPPED file key (nonce 12 || AES-256-GCM(file key) || tag 16, wrapped by the vault key that never leaves the
-- engine server and his own second copy, ATT-40). The database proves the key id is the SHA-256 of the wrapped bytes, so a swapped key is refused here.
alter table public.attach_seal279 add column if not exists wrapped_key text;
do $wk$
begin
  if not exists (select 1 from pg_constraint where conname = 'attach_seal279_wrapped' and conrelid = 'public.attach_seal279'::regclass) then
    perform pg_temp.e279_ddl('alter table public.attach_seal279 add constraint attach_seal279_wrapped check (wrapped_key is not null and public.attach_hex279(wrapped_key, 120)'
      || ' and key_id = left(encode(sha256(decode(wrapped_key, ''hex'')), ''hex''), 32))');
  end if;
end
$wk$;
drop function if exists public.attach_seal_put279(uuid, text, text, bigint);
create or replace function public.attach_seal_put279(p_org uuid, p_sha256 text, p_key_id text, p_sealed_bytes bigint, p_wrapped_key text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare b bigint; x public.attach_seal279;
begin
  if not (select s.sealer_on from public.attach_seal_switch279 s where s.id = 1) then return jsonb_build_object('ok', false, 'error', 'sealer_off'); end if;
  if p_org is null or not public.attach_hex279(p_sha256, 64) or not public.attach_hex279(p_key_id, 32) or not public.attach_hex279(p_wrapped_key, 120)
     or p_key_id <> left(encode(sha256(decode(p_wrapped_key, 'hex')), 'hex'), 32) then
    return jsonb_build_object('ok', false, 'error', 'shape_refused');
  end if;
  select size_bytes into b from public.org_attachment_blobs where org_id = p_org and sha256 = p_sha256;
  if b is null then return jsonb_build_object('ok', false, 'error', 'file_unknown'); end if;
  if p_sealed_bytes is distinct from public.attach_sealed_len279(b) then return jsonb_build_object('ok', false, 'error', 'length_refused'); end if;
  select * into x from public.attach_seal279 where org_id = p_org and file_sha256 = p_sha256;
  if x.org_id is not null then
    -- a second round of the same file must carry the SAME key (the engine reuses the registered key); another key is refused, never replaced
    if x.key_id = p_key_id and x.wrapped_key = p_wrapped_key then return jsonb_build_object('ok', true, 'already', true); end if;
    return jsonb_build_object('ok', false, 'error', 'key_differs');
  end if;
  insert into public.attach_seal279 (org_id, file_sha256, key_id, parts, plain_bytes, sealed_bytes, wrapped_key)
  values (p_org, p_sha256, p_key_id, public.attach_parts279(b), b, p_sealed_bytes, p_wrapped_key);
  return jsonb_build_object('ok', true, 'already', false);
end
$f$;

-- The opener's door (every reader): the wrapped key of a sealed file by the key id in its header. Never the vault key, never a plain key.
create or replace function public.attach_seal_key279(p_key_id text) returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare x public.attach_seal279;
begin
  if not public.attach_hex279(p_key_id, 32) then return jsonb_build_object('ok', false, 'error', 'shape_refused'); end if;
  select * into x from public.attach_seal279 where key_id = p_key_id limit 1;
  if x.org_id is null then return jsonb_build_object('ok', false, 'error', 'key_unknown'); end if;
  return jsonb_build_object('ok', true, 'org_id', x.org_id, 'file_sha256', x.file_sha256, 'wrapped_key', x.wrapped_key, 'plain_bytes', x.plain_bytes);
end
$f$;
create unique index if not exists attach_seal279_key on public.attach_seal279 (key_id);

-- The sealer's own door: the registered key of one company file (a round that stopped after the registry step reuses it).
create or replace function public.attach_seal_lookup279(p_org uuid, p_sha256 text) returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare x public.attach_seal279;
begin
  select * into x from public.attach_seal279 where org_id = p_org and file_sha256 = p_sha256;
  if x.org_id is null then return jsonb_build_object('ok', false, 'error', 'not_sealed'); end if;
  return jsonb_build_object('ok', true, 'key_id', x.key_id, 'wrapped_key', x.wrapped_key);
end
$f$;

-- A job left in 'sealing' (the engine stopped mid-file) goes back to the list after p_minutes; the length and the registry make the next round safe.
create or replace function public.attach_seal_requeue279(p_minutes integer default 30) returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare n int;
begin
  update public.attach_seal_jobs279 set state = 'queued'
   where state = 'sealing' and updated_at < now() - make_interval(mins => greatest(coalesce(p_minutes, 30), 5));
  get diagnostics n = row_count;
  return jsonb_build_object('ok', true, 'requeued', n);
end
$f$;

create or replace function public.attach_seal_mark279(p_org uuid, p_sha256 text, p_state text, p_reason text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare cur text;
begin
  select j.state into cur from public.attach_seal_jobs279 j where j.org_id = p_org and j.file_sha256 = p_sha256 for update;
  if cur is null then return jsonb_build_object('ok', false, 'error', 'job_unknown'); end if;
  if p_state is null or p_state not in ('queued','verified','done','failed') or not public.attach_seal_next279(cur, p_state) then
    return jsonb_build_object('ok', false, 'error', 'state_refused', 'from', cur);
  end if;
  if p_state = 'failed' and (p_reason is null or p_reason not in ('file_missing','hash_mismatch','scan_refused','key_missing','write_failed','verify_failed','stopped')) then
    return jsonb_build_object('ok', false, 'error', 'reason_refused');
  end if;
  if p_state = 'done' and not exists (select 1 from public.attach_seal279 s where s.org_id = p_org and s.file_sha256 = p_sha256) then
    return jsonb_build_object('ok', false, 'error', 'registry_missing');
  end if;
  update public.attach_seal_jobs279 set state = p_state, last_reason = case when p_state = 'failed' then p_reason else null end where org_id = p_org and file_sha256 = p_sha256;
  return jsonb_build_object('ok', true, 'from', cur, 'to', p_state);
end
$f$;

-- 5d. EVERY PACKAGE UPLOADS BY PARTS (K11.1 ATT-22, ATT-23; his 25 Dec 2026 05:50 word: Basic and Pro included, one-part files included) --------------------
-- E265 stays EXACTLY as installed (never edited): an upload E265 accepts (Business and above, more than one part, within its cap) is sent to the E265 doors
-- unchanged; every other upload (Basic, Pro, any one-part file) gets rows HERE, beside E265, with the same walls, the same part rules, the same company chain
-- (attach_ledger_add265) and the same signed heads. The size cap of every package comes only from the E201 package facts (package_fact.attach_mb, ATT-33).
create or replace function public.attach_road_plan_ok279(p_plan text) returns boolean language sql immutable set search_path = pg_catalog as
$f$ select coalesce(lower(btrim(p_plan)) in ('basic','pro','business','business_pro','business_premium','business_max'), false) $f$;

-- K11.1 ATT-33: the largest file of a package, from the E201 package facts only (no number of its own); null = unknown package, the upload is refused.
create or replace function public.attach_road_cap279(_plan text) returns bigint language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare mb integer;
begin
  if not public.attach_road_plan_ok279(_plan) or to_regclass('public.package_fact') is null then return null; end if;
  execute 'select attach_mb from public.package_fact where plan = $1' into mb using lower(btrim(_plan));
  return case when mb is null or mb <= 0 then null else mb::bigint * 1048576 end;
end
$f$;

-- Which rows an upload belongs to: E265 (unchanged rule) or E279 (every other package and size). Never both: a CHECK below refuses an E265 upload here.
create or replace function public.attach_road_e265_takes279(p_plan text, p_total bigint) returns boolean language sql immutable set search_path = pg_catalog, public as
$f$ select public.attach_plan_ok265(p_plan) and p_total > public.attach_part_bytes265() and p_total <= public.attach_plan_cap265(p_plan)
          and public.attach_parts_for265(p_total) between 2 and public.attach_max_parts265() $f$;

create table if not exists public.attach_uploads279 (
  upload_id      text primary key,
  org_id         uuid not null,
  user_id        uuid not null,
  plan           text not null,
  total_bytes    bigint not null,
  parts          integer not null,
  name_sha256    text not null,
  mime           text not null,
  road           text not null,
  state          text not null default 'open',
  root_sha256    text,
  file_sha256    text,
  file_sha512    text,
  attachment_id  uuid,
  begun_at       timestamptz not null default now(),
  finished_at    timestamptz,
  constraint attach_uploads279_id    check (public.attach_upload_id_ok265(upload_id)),
  constraint attach_uploads279_plan  check (public.attach_road_plan_ok279(plan)),
  constraint attach_uploads279_size  check (total_bytes >= 1 and total_bytes <= 262144000 and parts = public.attach_parts279(total_bytes) and parts between 1 and public.attach_max_parts279()),
  constraint attach_uploads279_apart check (not public.attach_road_e265_takes279(plan, total_bytes)),
  constraint attach_uploads279_name  check (public.attach_hex_ok265(name_sha256, 64)),
  constraint attach_uploads279_mime  check (public.attach_mime_ok265(mime)),
  constraint attach_uploads279_road  check (public.attach_road_ok265(road)),
  constraint attach_uploads279_state check (state in ('open', 'assembling', 'done', 'failed', 'expired')),
  constraint attach_uploads279_done  check ((state = 'done') = (root_sha256 is not null)
    and (root_sha256 is null or public.attach_hex_ok265(root_sha256, 64)) and (file_sha256 is null or public.attach_hex_ok265(file_sha256, 64))
    and (file_sha512 is null or public.attach_hex_ok265(file_sha512, 128)) and (state <> 'done' or (file_sha256 is not null and file_sha512 is not null and finished_at is not null)))
);
create index if not exists attach_uploads279_org on public.attach_uploads279 (org_id, begun_at desc);
create index if not exists attach_uploads279_user_open on public.attach_uploads279 (user_id) where state in ('open', 'assembling');

create table if not exists public.attach_upload_parts279 (
  upload_id   text not null references public.attach_uploads279 (upload_id),
  idx         integer not null,
  size_bytes  bigint not null,
  sha256      text not null,
  sha512      text not null,
  road        text not null,
  at          timestamptz not null default now(),
  constraint attach_upload_parts279_pk   primary key (upload_id, idx),
  constraint attach_upload_parts279_idx  check (idx between 0 and public.attach_max_parts279() - 1),
  constraint attach_upload_parts279_hash check (public.attach_hex_ok265(sha256, 64) and public.attach_hex_ok265(sha512, 128)),
  constraint attach_upload_parts279_road check (public.attach_road_ok265(road)),
  constraint attach_upload_parts279_size check (size_bytes between 1 and public.attach_part_bytes279())
);

-- The walls: who, where, how big and which file never change; states only forward; root and hashes set once; every write through a door; parts append-only.
create or replace function public.attach_uploads_wall279() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op = 'TRUNCATE' then raise exception 'attach_uploads279 may not be truncated (refused)' using errcode = 'P0E79'; end if;
  if tg_op = 'DELETE' then raise exception 'attach_uploads279: an upload row is never removed (refused)' using errcode = 'P0E79'; end if;
  if coalesce(current_setting('anexo.e279_door', true), '') <> 'on' then
    raise exception 'attach_uploads279: an upload changes only through its door (refused)' using errcode = 'P0E79';
  end if;
  if tg_op = 'UPDATE' then
    if new.upload_id <> old.upload_id or new.org_id <> old.org_id or new.user_id <> old.user_id or new.plan <> old.plan or new.total_bytes <> old.total_bytes
       or new.parts <> old.parts or new.name_sha256 <> old.name_sha256 or new.mime <> old.mime or new.begun_at <> old.begun_at then
      raise exception 'attach_uploads279: who, where, how big and which file never change (refused)' using errcode = 'P0E79';
    end if;
    if not public.attach_state_next_ok265(old.state, new.state) then
      raise exception 'attach_uploads279: the state only moves forward (% to %)', old.state, new.state using errcode = 'P0E79';
    end if;
    if (old.root_sha256 is not null and new.root_sha256 is distinct from old.root_sha256) or (old.file_sha256 is not null and new.file_sha256 is distinct from old.file_sha256)
       or (old.file_sha512 is not null and new.file_sha512 is distinct from old.file_sha512) or (old.attachment_id is not null and new.attachment_id is distinct from old.attachment_id) then
      raise exception 'attach_uploads279: the root, the file hashes and the attachment are set once (refused)' using errcode = 'P0E79';
    end if;
  end if;
  return new;
end
$f$;
drop trigger if exists attach_uploads_wall279_w on public.attach_uploads279;
create trigger attach_uploads_wall279_w before insert or update or delete on public.attach_uploads279 for each row execute function public.attach_uploads_wall279();
drop trigger if exists attach_uploads_wall279_t on public.attach_uploads279;
create trigger attach_uploads_wall279_t before truncate on public.attach_uploads279 for each statement execute function public.attach_uploads_wall279();
alter table public.attach_uploads279 enable always trigger attach_uploads_wall279_w;
alter table public.attach_uploads279 enable always trigger attach_uploads_wall279_t;

create or replace function public.attach_parts_wall279() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
declare u public.attach_uploads279;
begin
  if tg_op <> 'INSERT' then raise exception 'attach_upload_parts279: a part is never changed or removed (refused: %)', lower(tg_op) using errcode = 'P0E79'; end if;
  if coalesce(current_setting('anexo.e279_door', true), '') <> 'on' then
    raise exception 'attach_upload_parts279: a part is recorded only through its door (refused)' using errcode = 'P0E79';
  end if;
  select * into u from public.attach_uploads279 where upload_id = new.upload_id;
  if u.upload_id is null or u.state <> 'open' then raise exception 'attach_upload_parts279: the upload is not open (refused)' using errcode = 'P0E79'; end if;
  if new.idx >= u.parts or new.size_bytes <> public.attach_part_size279(u.total_bytes, new.idx) then
    raise exception 'attach_upload_parts279: part % has the wrong size (refused)', new.idx using errcode = 'P0E79';
  end if;
  return new;
end
$f$;
drop trigger if exists attach_parts_wall279_w on public.attach_upload_parts279;
create trigger attach_parts_wall279_w before insert or update or delete on public.attach_upload_parts279 for each row execute function public.attach_parts_wall279();
drop trigger if exists attach_parts_wall279_t on public.attach_upload_parts279;
create trigger attach_parts_wall279_t before truncate on public.attach_upload_parts279 for each statement execute function public.attach_parts_wall279();
alter table public.attach_upload_parts279 enable always trigger attach_parts_wall279_w;
alter table public.attach_upload_parts279 enable always trigger attach_parts_wall279_t;

-- Open uploads of one person across BOTH row sets (E265 and here): at most three at a time, the same rule as E265.
create or replace function public.attach_open_uploads279(p_user uuid) returns integer language sql stable security definer set search_path = public, pg_temp as
$f$ select ((select count(*) from public.attach_uploads265 where user_id = p_user and state in ('open','assembling') and begun_at > now() - interval '24 hours')
          + (select count(*) from public.attach_uploads279 where user_id = p_user and state in ('open','assembling') and begun_at > now() - interval '24 hours'))::int $f$;

-- BEGIN (the engine calls it with every part; the first call writes, later calls answer 'same').
create or replace function public.attach_upload_begin279(p_user uuid, p_org uuid, p_upload text, p_total bigint, p_parts integer,
                                                         p_name text, p_mime text, p_road text, p_plan text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare plan text; cap bigint; u public.attach_uploads279; nh text; r jsonb;
begin
  if not public.attach_upload_id_ok265(p_upload) then return jsonb_build_object('ok', false, 'reason', 'bad_upload_id'); end if;
  if p_user is null or p_org is null or not public.attach_member265(p_user, p_org) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  plan := coalesce(public.attach_org_plan265(p_org), lower(btrim(p_plan)));
  if not public.attach_road_plan_ok279(plan) then return jsonb_build_object('ok', false, 'reason', 'not_in_plan'); end if;
  cap := public.attach_road_cap279(plan);
  if cap is null then return jsonb_build_object('ok', false, 'reason', 'no_package_fact'); end if;
  if p_total is null or p_total < 1 then return jsonb_build_object('ok', false, 'reason', 'empty_file'); end if;
  if p_total > cap then return jsonb_build_object('ok', false, 'reason', 'file_too_large', 'limit_bytes', cap); end if;
  -- an upload E265 takes goes to E265 unchanged (parity, ATT-23); a row of the same id here is impossible by the CHECK
  if public.attach_road_e265_takes279(plan, p_total) then
    r := public.attach_upload_begin265(p_user, p_org, p_upload, p_total, p_parts, p_name, p_mime, p_road, plan);
    if coalesce((r ->> 'ok')::boolean, false) is false and r ->> 'reason' = 'too_many_uploads' then return r; end if;
    return r || jsonb_build_object('rows', 'e265');
  end if;
  if p_parts is distinct from public.attach_parts279(p_total) then return jsonb_build_object('ok', false, 'reason', 'bad_parts'); end if;
  if p_name is null or length(p_name) not between 1 and 255 then return jsonb_build_object('ok', false, 'reason', 'bad_name'); end if;
  if not public.attach_mime_ok265(lower(coalesce(p_mime, ''))) then return jsonb_build_object('ok', false, 'reason', 'bad_mime'); end if;
  if not public.attach_road_ok265(p_road) then return jsonb_build_object('ok', false, 'reason', 'bad_road'); end if;
  nh := encode(sha256(convert_to(p_name, 'UTF8')), 'hex');
  perform pg_advisory_xact_lock(hashtextextended('attach_upload265|' || p_upload, 0));
  select * into u from public.attach_uploads279 where upload_id = p_upload;
  if u.upload_id is not null then
    if u.user_id <> p_user or u.org_id <> p_org then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
    if u.total_bytes <> p_total or u.parts <> p_parts or u.name_sha256 <> nh or u.mime <> lower(p_mime) then return jsonb_build_object('ok', false, 'reason', 'upload_mismatch'); end if;
    return jsonb_build_object('ok', true, 'action', 'same', 'state', u.state, 'rows', 'e279');
  end if;
  if exists (select 1 from public.attach_uploads265 where upload_id = p_upload) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  if public.attach_open_uploads279(p_user) >= 3 then return jsonb_build_object('ok', false, 'reason', 'too_many_uploads'); end if;
  perform set_config('anexo.e279_door', 'on', true);
  insert into public.attach_uploads279 (upload_id, org_id, user_id, plan, total_bytes, parts, name_sha256, mime, road)
  values (p_upload, p_org, p_user, plan, p_total, p_parts, nh, lower(p_mime), p_road);
  perform public.attach_ledger_add265(p_org, p_upload, 'begun', null, p_total, nh, null, null);
  perform set_config('anexo.e279_door', '', true);
  return jsonb_build_object('ok', true, 'action', 'begun', 'plan', plan, 'parts', p_parts, 'limit_bytes', cap, 'rows', 'e279');
end
$f$;

-- ONE PART (idempotent; another hash for a stored index is refused: a part never changes).
create or replace function public.attach_part_record279(p_user uuid, p_upload text, p_idx integer, p_size bigint, p_sha256 text, p_sha512 text, p_road text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare u public.attach_uploads279; p public.attach_upload_parts279; have int;
begin
  if exists (select 1 from public.attach_uploads265 where upload_id = p_upload) then
    return public.attach_part_record265(p_user, p_upload, p_idx, p_size, p_sha256, p_sha512, p_road);
  end if;
  if not public.attach_upload_id_ok265(p_upload) then return jsonb_build_object('ok', false, 'reason', 'bad_upload_id'); end if;
  if not public.attach_hex_ok265(p_sha256, 64) or not public.attach_hex_ok265(p_sha512, 128) then return jsonb_build_object('ok', false, 'reason', 'bad_hash'); end if;
  if not public.attach_road_ok265(p_road) then return jsonb_build_object('ok', false, 'reason', 'bad_road'); end if;
  perform pg_advisory_xact_lock(hashtextextended('attach_upload265|' || p_upload, 0));
  select * into u from public.attach_uploads279 where upload_id = p_upload;
  if u.upload_id is null or u.user_id is distinct from p_user then return jsonb_build_object('ok', false, 'reason', 'no_upload'); end if;
  if p_idx is null or p_idx < 0 or p_idx >= u.parts then return jsonb_build_object('ok', false, 'reason', 'bad_index'); end if;
  if p_size is distinct from public.attach_part_size279(u.total_bytes, p_idx) then return jsonb_build_object('ok', false, 'reason', 'bad_size'); end if;
  select * into p from public.attach_upload_parts279 where upload_id = p_upload and idx = p_idx;
  if p.upload_id is not null then
    if p.sha256 = p_sha256 and p.sha512 = p_sha512 then
      select count(*) into have from public.attach_upload_parts279 where upload_id = p_upload;
      return jsonb_build_object('ok', true, 'action', 'same', 'received', have, 'parts', u.parts);
    end if;
    return jsonb_build_object('ok', false, 'reason', 'part_changed');
  end if;
  if u.state <> 'open' then return jsonb_build_object('ok', false, 'reason', 'not_open'); end if;
  perform set_config('anexo.e279_door', 'on', true);
  insert into public.attach_upload_parts279 (upload_id, idx, size_bytes, sha256, sha512, road) values (p_upload, p_idx, p_size, p_sha256, p_sha512, p_road);
  perform public.attach_ledger_add265(u.org_id, p_upload, 'part', p_idx, p_size, p_sha256, p_sha512, null);
  perform set_config('anexo.e279_door', '', true);
  select count(*) into have from public.attach_upload_parts279 where upload_id = p_upload;
  return jsonb_build_object('ok', true, 'action', 'recorded', 'received', have, 'parts', u.parts);
end
$f$;

create or replace function public.attach_upload_assemble279(p_user uuid, p_upload text) returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare u public.attach_uploads279; have int;
begin
  if exists (select 1 from public.attach_uploads265 where upload_id = p_upload) then return public.attach_upload_assemble265(p_user, p_upload); end if;
  perform pg_advisory_xact_lock(hashtextextended('attach_upload265|' || coalesce(p_upload, ''), 0));
  select * into u from public.attach_uploads279 where upload_id = p_upload;
  if u.upload_id is null or u.user_id is distinct from p_user then return jsonb_build_object('ok', false, 'reason', 'no_upload'); end if;
  if u.state = 'assembling' then return jsonb_build_object('ok', true, 'action', 'same'); end if;
  if u.state <> 'open' then return jsonb_build_object('ok', false, 'reason', 'not_open'); end if;
  select count(*) into have from public.attach_upload_parts279 where upload_id = p_upload;
  if have <> u.parts then return jsonb_build_object('ok', false, 'reason', 'parts_missing', 'received', have, 'parts', u.parts); end if;
  perform set_config('anexo.e279_door', 'on', true);
  update public.attach_uploads279 set state = 'assembling' where upload_id = p_upload;
  perform set_config('anexo.e279_door', '', true);
  return jsonb_build_object('ok', true, 'action', 'assembling');
end
$f$;

-- FINISH: the root is worked out HERE from the stored part hashes (one part: the root is the leaf hash of RFC 9162); one 'done' line on the company chain.
create or replace function public.attach_upload_finish279(p_user uuid, p_upload text, p_file_sha256 text, p_file_sha512 text, p_attachment uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare u public.attach_uploads279; leaves text[]; root text; seq bigint; att_org uuid; att_sha text; att_size bigint;
begin
  if exists (select 1 from public.attach_uploads265 where upload_id = p_upload) then
    return public.attach_upload_finish265(p_user, p_upload, p_file_sha256, p_file_sha512, p_attachment);
  end if;
  if not public.attach_hex_ok265(p_file_sha256, 64) or not public.attach_hex_ok265(p_file_sha512, 128) then return jsonb_build_object('ok', false, 'reason', 'bad_hash'); end if;
  perform pg_advisory_xact_lock(hashtextextended('attach_upload265|' || coalesce(p_upload, ''), 0));
  select * into u from public.attach_uploads279 where upload_id = p_upload;
  if u.upload_id is null or u.user_id is distinct from p_user then return jsonb_build_object('ok', false, 'reason', 'no_upload'); end if;
  if u.state = 'done' then
    if u.file_sha256 = p_file_sha256 and u.file_sha512 = p_file_sha512 then
      leaves := array(select sha256 from public.attach_upload_parts279 where upload_id = p_upload order by idx);
      return jsonb_build_object('ok', true, 'action', 'same', 'root', u.root_sha256, 'parts', u.parts, 'leaves', to_jsonb(leaves), 'file_sha256', u.file_sha256, 'file_sha512', u.file_sha512);
    end if;
    return jsonb_build_object('ok', false, 'reason', 'already_done');
  end if;
  if u.state not in ('open', 'assembling') then return jsonb_build_object('ok', false, 'reason', 'not_open'); end if;
  leaves := array(select sha256 from public.attach_upload_parts279 where upload_id = p_upload order by idx);
  if coalesce(array_length(leaves, 1), 0) <> u.parts then
    return jsonb_build_object('ok', false, 'reason', 'parts_missing', 'received', coalesce(array_length(leaves, 1), 0), 'parts', u.parts);
  end if;
  if u.parts = 1 and leaves[1] <> p_file_sha256 then return jsonb_build_object('ok', false, 'reason', 'file_mismatch'); end if;
  if p_attachment is not null and to_regclass('public.mail_attachments') is not null then
    execute 'select a.org_id, a.sha256, a.size_bytes from public.mail_attachments a where a.id = $1' into att_org, att_sha, att_size using p_attachment;
    if att_org is not null and (att_org <> u.org_id or (att_sha is not null and att_sha <> p_file_sha256) or (att_size is not null and att_size <> u.total_bytes)) then
      return jsonb_build_object('ok', false, 'reason', 'attachment_mismatch');
    end if;
  end if;
  root := public.attach_mth265(leaves);
  perform set_config('anexo.e279_door', 'on', true);
  if u.state = 'open' then update public.attach_uploads279 set state = 'assembling' where upload_id = p_upload; end if;
  update public.attach_uploads279 set state = 'done', root_sha256 = root, file_sha256 = p_file_sha256, file_sha512 = p_file_sha512, attachment_id = p_attachment, finished_at = now()
   where upload_id = p_upload;
  seq := public.attach_ledger_add265(u.org_id, p_upload, 'done', null, u.total_bytes, p_file_sha256, p_file_sha512, root);
  perform set_config('anexo.e279_door', '', true);
  return jsonb_build_object('ok', true, 'action', 'done', 'root', root, 'parts', u.parts, 'seq', seq, 'leaves', to_jsonb(leaves), 'file_sha256', p_file_sha256, 'file_sha512', p_file_sha512);
end
$f$;

create or replace function public.attach_upload_fail279(p_user uuid, p_upload text, p_reason text) returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare u public.attach_uploads279; why text := case when p_reason in ('virus', 'too_large', 'type_blocked', 'storage', 'mismatch', 'cancelled') then p_reason else 'other' end;
begin
  if exists (select 1 from public.attach_uploads265 where upload_id = p_upload) then return public.attach_upload_fail265(p_user, p_upload, p_reason); end if;
  perform pg_advisory_xact_lock(hashtextextended('attach_upload265|' || coalesce(p_upload, ''), 0));
  select * into u from public.attach_uploads279 where upload_id = p_upload;
  if u.upload_id is null or u.user_id is distinct from p_user then return jsonb_build_object('ok', false, 'reason', 'no_upload'); end if;
  if u.state in ('failed', 'expired') then return jsonb_build_object('ok', true, 'action', 'same'); end if;
  if u.state = 'done' then return jsonb_build_object('ok', false, 'reason', 'already_done'); end if;
  perform set_config('anexo.e279_door', 'on', true);
  update public.attach_uploads279 set state = 'failed', finished_at = now() where upload_id = p_upload;
  perform public.attach_ledger_add265(u.org_id, p_upload, 'failed', null, 0, encode(sha256(convert_to(why, 'UTF8')), 'hex'), null, null);
  perform set_config('anexo.e279_door', '', true);
  return jsonb_build_object('ok', true, 'action', 'failed', 'why', why);
end
$f$;

-- Sweep: an upload here left open more than 24 hours becomes 'expired' (one line each). DRY RUN by default.
create or replace function public.attach_upload_sweep279(p_apply boolean default false) returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare r public.attach_uploads279; n int := 0;
begin
  for r in select * from public.attach_uploads279 where state = 'open' and begun_at < now() - interval '24 hours' order by begun_at limit 500 loop
    n := n + 1;
    if coalesce(p_apply, false) then
      perform pg_advisory_xact_lock(hashtextextended('attach_upload265|' || r.upload_id, 0));
      perform set_config('anexo.e279_door', 'on', true);
      update public.attach_uploads279 set state = 'expired', finished_at = now() where upload_id = r.upload_id and state = 'open';
      perform public.attach_ledger_add265(r.org_id, r.upload_id, 'expired', null, 0, null, null, null);
      perform set_config('anexo.e279_door', '', true);
    end if;
  end loop;
  return jsonb_build_object('ok', true, 'dry_run', not coalesce(p_apply, false), 'count', n);
end
$f$;

-- PARITY (ATT-23): the routing decision against E265's own rule for every package and the border sizes; E265 objects untouched; no row on the wrong side.
create or replace function public.attach_upload_parity279() returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare p text; t bigint; bad int := 0; checked int := 0; e265_ok boolean; own boolean;
begin
  foreach p in array array['basic','pro','business','business_pro','business_premium','business_max'] loop
    foreach t in array array[1, 1048576, 8388608, 8388609, 26214400, 47185920, 47185921, 62914560, 104857600, 262144000, 262144001]::bigint[] loop
      checked := checked + 1;
      e265_ok := public.attach_plan_ok265(p) and t > public.attach_part_bytes265() and t <= public.attach_plan_cap265(p);
      own := public.attach_road_e265_takes279(p, t);
      if e265_ok is distinct from own then bad := bad + 1; end if;
    end loop;
  end loop;
  return jsonb_build_object(
    'cases', checked, 'routing_differs', bad,
    'e265_rule_unchanged', not public.attach_plan_ok265('basic') and not public.attach_plan_ok265('pro') and public.attach_plan_ok265('business_max'),
    'no_e265_upload_here', not exists (select 1 from public.attach_uploads279 u where public.attach_road_e265_takes279(u.plan, u.total_bytes)),
    'no_id_in_both', not exists (select 1 from public.attach_uploads279 a join public.attach_uploads265 b using (upload_id)),
    'e265_rows_still_business', not exists (select 1 from public.attach_uploads265 where not public.attach_plan_ok265(plan)),
    'ok', bad = 0 and not exists (select 1 from public.attach_uploads279 a join public.attach_uploads265 b using (upload_id))
          and not exists (select 1 from public.attach_uploads279 u where public.attach_road_e265_takes279(u.plan, u.total_bytes)));
end
$f$;

-- K11.1 ATT-30 PLAIN-READER CENSUS: the readers that cannot open a sealed file are counted from the CODE by docs/cursor-work/server/footer-truth.py
-- (attach_plain_readers; the gate refuses a rise) and the operator writes that count here through attach_seal_readers_set279 (dry run, reason, E225 line);
-- the switch CHECK refuses ON while it is above 0. This door answers both numbers side by side for the Hub.
create or replace function public.attach_seal_reader_census279() returns jsonb language sql stable security definer set search_path = public, pg_temp as
$f$ select jsonb_build_object('plain_readers_recorded', s.plain_readers, 'key_copy_ok', s.key_copy_ok, 'sealer_on', s.sealer_on,
          'switch_may_turn_on', s.plain_readers = 0 and s.key_copy_ok) from public.attach_seal_switch279 s where s.id = 1 $f$;

-- 5e. THE FOOTER, THIRTEEN LINES IN HIS ORDER (his 25 Dec 2026 07:37 PKT word, copied: "Built with ... Cryptographic proofs: SHA-256 + SHA-512 hash chains
--     · Dual-signed responses (Ed25519 + ML-DSA-65) · Merkle logs (RFC 9162) ... EANXOCHAT TECHNOLOGY: ... AGAY LIKHO COMING SOON YEH FOOTER MAIN ADD KERO. is
--     ki tarteeb banao"; before that 06:59 and 07:00: "cryptographic YEH KYUN ADD NAHI HAI FOOTER MAIN"). Every line goes through the ONE door of E275 (dry run,
--     then apply: one footer.set line each on its SHA-256 AND SHA-512 ledger); afterwards the whole footer record must equal this list exactly, nothing more.
--     Line 2 stays the E276 pin word for word. RFC 9421 keeps its real name "HTTP Message Signatures" (the footer names real technology only).
--     The ANEXOCHAT line says "Coming soon" until P11 brings that technology into code (the footer is a promise; nothing is claimed before it exists).
create or replace function public.attach_footer_lines279() returns table (line_no integer, where_text text, what_text text, applies text)
language sql immutable set search_path = pg_catalog as $f$
  values
    (1, 'Built into your browser', 'A Rust WebAssembly kernel verifies every answer (Website & ANEXOCHAT)', 'every_road'),
    (2, 'Backend Engine', 'Rust + Tokio + Axum engine · WebTransport primary, HTTP/3 fallback', 'every_road'),
    (3, 'Advance Network Layer', 'WebTransport · QUIC · HTTP/3 · Media over QUIC (IETF MoQ) added for ANEXOCHAT with HTTP Message Signatures (RFC 9421) · IETF WIMSE', 'webtransport'),
    (4, 'Transport security', 'TLS 1.3 with AES-256-GCM · X25519MLKEM768 post-quantum key exchange', 'transport_layer'),
    (5, 'Signatures', 'Ed25519 + ML-DSA hybrid signatures · OpenPGP PQC (RFC 9980)', 'every_road'),
    (6, 'Cryptographic proofs', 'SHA-256 + SHA-512 hash chains · Dual-signed responses (Ed25519 + ML-DSA-65) · Merkle logs (RFC 9162)', 'every_road'),
    (7, 'Mail keys', 'Key transparency log, checked on your own device · both key signatures checked (ML-DSA + EdDSA)', 'mail'),
    (8, 'Mail trust', 'MTA-STS · DMARC (RFC 9989)', 'mail'),
    (9, 'Sessions', 'Passkeys · DBSC device-bound sessions', 'sessions'),
    (10, 'Data', 'PostgreSQL 16 row-level security · Append-only audit tables', 'data_side'),
    (11, 'Website', 'React 19 · TypeScript · TanStack Router · Vite 8 · Tailwind CSS 4 · Radix / shadcn · Framer Motion · GSAP · Three.js with 3D Cinematic Frontend', 'website'),
    (12, 'Files', 'Hetzner Storage Box for attachments · ClamAV virus scanning', 'data_side'),
    (13, 'ANEXOCHAT TECHNOLOGY', 'Strict capability gate · WebCodecs · AV1 · Opus · MLS (RFC 9420 PQ, X25519MLKEM768) · SFrame (RFC 9605) · MLS state sync & offline recovery · Dual-signed delivery receipt hash chain · Coming soon', 'webtransport')
$f$;

create or replace function public.attach_footer_count279() returns integer language sql immutable set search_path = pg_catalog, public as
$f$ select count(*)::int from public.attach_footer_lines279() $f$;

-- LIVE-TEXT EDIT (SQL law, LIVE-TEXT EDIT RULES): E275 and E276 fixed the footer at 11 lines inside their drift censuses; his 07:37 word makes it 13. Their
-- installed files are never edited; their LIVE function text is changed in exactly one place each (the fixed 11 becomes attach_footer_count279()), Windows
-- line ends accepted, refused unless the pattern is found exactly once, idempotent (a second run finds the new text and does nothing).
do $lt$
declare fn text; src text; old text; new text; n int;
begin
  foreach fn in array array['public.transport_drift275()', 'public.transport_footer_drift276()'] loop
    if to_regprocedure(fn) is null then continue; end if;
    src := replace(pg_get_functiondef(to_regprocedure(fn)), E'\r', '');
    if position('attach_footer_count279()' in src) > 0 then continue; end if;
    if fn = 'public.transport_drift275()' then
      old := 'where (select count(*) from public.transport_footer275) <> 11';
      new := 'where (select count(*) from public.transport_footer275) <> public.attach_footer_count279()';
    else
      old := 'having count(*) <> 11';
      new := 'having count(*) <> public.attach_footer_count279()';
    end if;
    n := (length(src) - length(replace(src, old, ''))) / length(old);
    if n <> 1 then raise exception 'E279: the live text of % does not hold its 11-line rule exactly once (found %); refused', fn, n; end if;
    execute replace(replace(replace(src, old, new), 'the footer record has not 11 lines', 'the footer record has not his line count'), 'the footer is not 11 lines', 'the footer is not his line count');
  end loop;
end
$lt$;

do $foot$
declare f record; d jsonb; a jsonb;
begin
  if to_regprocedure('public.transport_footer_set275(integer, text, text, text, boolean)') is null or to_regclass('public.transport_footer275') is null then
    raise notice 'E279: E275 is not on this database; the footer is not written here';
    return;
  end if;
  perform pg_advisory_xact_lock(hashtext('anexo.e279_footer'));
  for f in select * from public.attach_footer_lines279() order by 1 loop
    d := public.transport_footer_set275(f.line_no, f.where_text, f.what_text, f.applies, false);
    if not coalesce((d ->> 'ok')::boolean, false) then raise exception 'E279: the dry run of the footer door refused line %: %', f.line_no, d; end if;
    a := public.transport_footer_set275(f.line_no, f.where_text, f.what_text, f.applies, true);
    if not coalesce((a ->> 'ok')::boolean, false) then raise exception 'E279: the footer door refused line %: %', f.line_no, a; end if;
  end loop;
  -- PARITY: the record equals his list exactly (no extra line, no changed word), and line 2 is still the E276 pin
  if exists (select 1 from public.transport_footer275 t full join public.attach_footer_lines279() l using (line_no)
              where t.line_no is null or l.line_no is null or t.where_text is distinct from l.where_text or t.what_text is distinct from l.what_text) then
    raise exception 'E279 parity: the footer record is not his thirteen lines word for word (refused)';
  end if;
  if to_regclass('public.transport_footer_pin276') is not null
     and exists (select 1 from public.transport_footer_pin276 p join public.transport_footer275 t using (line_no) where t.what_text is distinct from p.what_text) then
    raise exception 'E279 parity: footer line 2 is no longer the E276 pin (refused)';
  end if;
end
$foot$;

-- 6. COUNTS FOR THE HUB (counts only, never a person, a file name or a hash) --------------------------------------------------------------------------------------
create or replace function public.attach_road_counts279() returns jsonb language sql stable security definer set search_path = public, pg_temp as
$f$ select jsonb_build_object(
      'manifests', (select count(*) from public.attach_manifest279),
      'live_grants', (select count(*) from public.attach_down_grants279 g where g.expires_at > now()),
      'ledger_companies', (select count(distinct org_id) from public.attach_down_ledger279),
      'ledger_lines', (select count(*) from public.attach_down_ledger279),
      'ledger_failures', (select count(*) from public.attach_down_ledger279 l where not public.attach_down_good279(l.outcome)),
      'count_companies', (select count(distinct org_id) from public.attach_down_counts279),
      'counted_ok', (select coalesce(sum(ok_n), 0) from public.attach_down_counts279),
      'counted_failed', (select coalesce(sum(fail_n), 0) from public.attach_down_counts279),
      'seal', public.attach_seal_state279()) $f$;

-- 7. DRIFT CENSUS, PARITY WITH THE OLD SQL, SELF-AUDIT ------------------------------------------------------------------------------------------------------------
create or replace function public.attach_road_tables279() returns text[] language sql immutable set search_path = pg_catalog as
$f$ select array['attach_manifest279','attach_down_grants279','attach_down_ledger279','attach_down_counts279','attach_seal_switch279','attach_seal279','attach_seal_jobs279',
                 'attach_uploads279','attach_upload_parts279']::text[] $f$;

-- The walls alone (cheap: catalog only), asked by the DDL guard after every ALTER TABLE and by the full census below.
create or replace function public.attach_road_wall_drift279() returns table (what text, n bigint) language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare t text; c bigint := 0;
begin
  foreach t in array public.attach_road_tables279() loop
    if not coalesce((select relforcerowsecurity and relrowsecurity from pg_class where oid = to_regclass('public.' || t)), false) then c := c + 1; end if;
  end loop;
  if c > 0 then what := 'rls_not_forced'; n := c; return next; end if;
  select count(*) into c from pg_trigger g join pg_class k on k.oid = g.tgrelid join pg_namespace s on s.oid = k.relnamespace
   where s.nspname = 'public' and k.relname = any (public.attach_road_tables279()) and not g.tgisinternal and g.tgname like 'attach\_%279\_%' and g.tgenabled <> 'A';
  if c > 0 then what := 'wall_not_always'; n := c; return next; end if;
  select coalesce(array_length(public.attach_road_tables279(), 1), 0) * 2 - count(*) into c from pg_trigger g join pg_class k on k.oid = g.tgrelid join pg_namespace s on s.oid = k.relnamespace
   where s.nspname = 'public' and k.relname = any (public.attach_road_tables279()) and not g.tgisinternal and g.tgname like 'attach\_%279\_%';
  if c > 0 then what := 'wall_missing'; n := c; return next; end if;
end
$f$;

create or replace function public.attach_road_drift279() returns table (what text, n bigint) language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare t text; c bigint; o uuid;
begin
  select count(*) into c from public.attach_manifest279 m where public.attach_mth265(m.part_sha256) is distinct from m.root_sha256;
  if c > 0 then what := 'manifest_root_mismatch'; n := c; return next; end if;
  select count(*) into c from public.attach_manifest279 m join public.org_attachment_blobs b on b.org_id = m.org_id and b.sha256 = m.file_sha256 where b.size_bytes <> m.total_bytes;
  if c > 0 then what := 'manifest_size_differs_from_blob'; n := c; return next; end if;
  c := 0;
  for o in select distinct org_id from public.attach_down_ledger279 loop
    if (public.attach_down_verify279(o) ->> 'ok')::boolean is not true then c := c + 1; end if;
  end loop;
  if c > 0 then what := 'download_ledger_broken'; n := c; return next; end if;
  select count(*) into c from public.attach_seal_switch279 s where s.sealer_on and (s.plain_readers > 0 or not s.key_copy_ok);
  if c > 0 then what := 'sealer_on_against_the_law'; n := c; return next; end if;
  select count(*) into c from public.attach_seal279 s where not exists (select 1 from public.org_attachment_blobs b where b.org_id = s.org_id and b.sha256 = s.file_sha256 and b.size_bytes = s.plain_bytes);
  if c > 0 then what := 'sealed_without_matching_blob'; n := c; return next; end if;
  select count(*) into c from public.attach_seal_jobs279 j where j.state = 'done' and not exists (select 1 from public.attach_seal279 s where s.org_id = j.org_id and s.file_sha256 = j.file_sha256);
  if c > 0 then what := 'job_done_without_registry'; n := c; return next; end if;
  select count(*) into c from public.attach_seal_jobs279 j where j.state = 'sealing' and j.updated_at < now() - interval '6 hours';
  if c > 0 then what := 'job_stuck_sealing'; n := c; return next; end if;
  return query select w.what, w.n from public.attach_road_wall_drift279() w;
  select count(*) into c from pg_event_trigger e where e.evtname like 'attach_road_ddl279%' and e.evtenabled = 'D';
  if c > 0 then what := 'guard_disabled'; n := c; return next; end if;
  select 2 - count(*) into c from pg_event_trigger e where e.evtname like 'attach_road_ddl279%';
  if c > 0 then what := 'guard_missing'; n := c; return next; end if;
  if not public.attach_vector279() then what := 'merkle_vector_fails'; n := 1; return next; end if;
  select count(*) into c from public.attach_uploads279 u where u.state = 'done' and u.root_sha256 is distinct from
         public.attach_mth265(array(select p.sha256 from public.attach_upload_parts279 p where p.upload_id = u.upload_id order by p.idx));
  if c > 0 then what := 'upload_root_mismatch'; n := c; return next; end if;
  select count(*) into c from public.attach_uploads279 u where u.state = 'done' and not exists (select 1 from public.attach_ledger265 l where l.upload_id = u.upload_id and l.kind = 'done');
  if c > 0 then what := 'upload_done_without_line'; n := c; return next; end if;
  select count(*) into c from public.attach_uploads279 a join public.attach_uploads265 b using (upload_id);
  if c > 0 then what := 'upload_in_both_row_sets'; n := c; return next; end if;
  select count(*) into c from public.attach_uploads279 where state = 'open' and begun_at < now() - interval '2 days';
  if c > 0 then what := 'upload_open_too_long'; n := c; return next; end if;
  if to_regclass('public.transport_footer275') is not null then
    execute 'select count(*) from public.transport_footer275 t full join public.attach_footer_lines279() l using (line_no) where t.line_no is null or l.line_no is null or t.where_text is distinct from l.where_text or t.what_text is distinct from l.what_text' into c;
    if c > 0 then what := 'footer_not_the_founders_thirteen_lines'; n := c; return next; end if;
  end if;
end
$f$;

-- PARITY with the older SQL this file joins: nothing of E48, E245 or E265 answers differently after E279.
create or replace function public.attach_road_parity279() returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare src text; e265 boolean; meter boolean;
begin
  select p.prosrc into src from pg_proc p where p.oid = to_regprocedure('public.mail_attach_resolve(uuid, uuid)');
  meter := to_regprocedure('public.transfer_download245(uuid, bigint)') is null or src like '%transfer_download245%';
  e265 := to_regprocedure('public.attach_plan_ok265(text)') is null
          or (not public.attach_plan_ok265('basic') and not public.attach_plan_ok265('pro') and public.attach_plan_ok265('business') and public.attach_plan_ok265('business_max'));
  return jsonb_build_object(
    'resolve_untouched_by_e279', src not like '%279%',
    'meter_still_in_resolve', meter,
    'e265_plan_rule_unchanged', e265,
    'e265_part_bytes_equal', public.attach_part_bytes265() = public.attach_part_bytes279(),
    'e265_max_parts_equal', public.attach_max_parts265() = public.attach_max_parts279(),
    'e265_parts_equal_above_one_part', (select bool_and(public.attach_parts_for265(t) = public.attach_parts279(t) and public.attach_part_size265(t, 0) = public.attach_part_size279(t, 0))
                                         from unnest(array[8388609, 16777216, 16777217, 104857600]::bigint[]) t),
    'merkle_vector', public.attach_vector279(),
    'ok', src not like '%279%' and meter and e265 and public.attach_part_bytes265() = public.attach_part_bytes279() and public.attach_vector279());
end
$f$;

create or replace function public.attach_road_audit279() returns jsonb language sql stable security definer set search_path = public, pg_temp as
$f$ select jsonb_build_object(
      'rls_forced', (select bool_and(coalesce((select relforcerowsecurity from pg_class where oid = to_regclass('public.' || t)), false)) from unnest(public.attach_road_tables279()) t),
      'walls_always', not exists (select 1 from public.attach_road_drift279() d where d.what in ('wall_not_always','wall_missing')),
      'guard_armed', (select count(*) from pg_event_trigger e where e.evtname like 'attach_road_ddl279%' and e.evtenabled <> 'D') = 2,
      'property_ok', (public.attach_road_property279() ->> 'ok')::boolean,
      'vector_ok', public.attach_vector279(),
      'parity_ok', (public.attach_road_parity279() ->> 'ok')::boolean,
      'upload_parity_ok', (public.attach_upload_parity279() ->> 'ok')::boolean,
      'sealer_lawful', (select not s.sealer_on or (s.plain_readers = 0 and s.key_copy_ok) from public.attach_seal_switch279 s where s.id = 1),
      'drift_empty', not exists (select 1 from public.attach_road_drift279())) $f$;

-- 8. ROW LEVEL SECURITY: forced, a RESTRICTIVE deny for the client roles, the service role alone ------------------------------------------------------------------
do $rls$
declare t text;
begin
  foreach t in array public.attach_road_tables279() loop
    perform pg_temp.e279_ddl(format('alter table public.%I enable row level security', t));
    perform pg_temp.e279_ddl(format('alter table public.%I force row level security', t));
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_deny_clients') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_clients', t);
    end if;
    if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = t and policyname = t || '_service') then
      execute format('create policy %I on public.%I for all to service_role, postgres using (true) with check (true)', t || '_service', t);
    end if;
  end loop;
end
$rls$;

-- 9. DDL GUARD: a drop of any E279 object, a switched-off wall and a lifted forced RLS are refused outside this file -------------------------------------------
create or replace function public.attach_road_ddl279() returns event_trigger language plpgsql set search_path = public, pg_temp as $f$
declare o record;
begin
  if current_setting('anexo.e279_install', true) = 'on' then return; end if;
  for o in select * from pg_event_trigger_dropped_objects() loop
    if o.object_identity like 'public.attach_%279%' or o.object_identity like 'attach_%279% on public.attach_%' then
      raise exception 'E279 guard: % is part of the attachment road law (refused)', o.object_identity using errcode = 'P0E79';
    end if;
  end loop;
end
$f$;

create or replace function public.attach_road_ddl_end279() returns event_trigger language plpgsql set search_path = public, pg_temp as $f$
declare bad text;
begin
  if current_setting('anexo.e279_install', true) = 'on' then return; end if;
  select string_agg(d.what, ', ') into bad from public.attach_road_wall_drift279() d;
  if bad is not null then
    raise exception 'E279 guard: this statement would weaken the attachment road walls (%); refused', bad using errcode = 'P0E79';
  end if;
end
$f$;

do $evt$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'attach_road_ddl279_drop') then
      execute 'create event trigger attach_road_ddl279_drop on sql_drop execute function public.attach_road_ddl279()';
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'attach_road_ddl279_end') then
      execute 'create event trigger attach_road_ddl279_end on ddl_command_end when tag in (''ALTER TABLE'', ''DROP TRIGGER'', ''ALTER TRIGGER'') execute function public.attach_road_ddl_end279()';
    end if;
    execute 'alter event trigger attach_road_ddl279_drop enable';
    execute 'alter event trigger attach_road_ddl279_end enable';
  exception when insufficient_privilege then raise notice 'E279: event triggers need the database owner; the table walls stand';
  end;
end
$evt$;

-- 10. RIGHTS (every grant and revoke through the catalog race retry helper, rule 6 of the SQL law) ----------------------------------------------------------------
do $acl$
declare f record; t text;
begin
  for f in select p.oid::regprocedure::text as sig, p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where n.nspname = 'public' and p.proname like 'attach\_%279' loop
    perform pg_temp.e279_ddl(format('revoke all on function %s from public, anon, authenticated', f.sig));
    if f.proname in ('attach_down_plan279','attach_manifest_put279','attach_down_part279','attach_down_record279','attach_down_history279','attach_down_sweep279',
                     'attach_down_verify279','attach_seal_state279','attach_seal_plan279','attach_seal_claim279','attach_seal_put279','attach_seal_mark279',
                     'attach_seal_readers_set279','attach_seal_key_copy279','attach_seal_switch_set279','attach_road_counts279','attach_road_drift279',
                     'attach_road_parity279','attach_road_audit279','attach_road_property279','attach_vector279',
                     'attach_seal_key279','attach_seal_lookup279','attach_seal_requeue279','attach_road_cap279','attach_upload_begin279','attach_part_record279',
                     'attach_upload_assemble279','attach_upload_finish279','attach_upload_fail279','attach_upload_sweep279','attach_upload_parity279',
                     'attach_seal_reader_census279') then
      perform pg_temp.e279_ddl(format('grant execute on function %s to service_role', f.sig));
    end if;
  end loop;
  foreach t in array public.attach_road_tables279() loop
    perform pg_temp.e279_ddl(format('revoke all on table public.%I from public, anon, authenticated', t));
    perform pg_temp.e279_ddl(format('grant select on table public.%I to service_role', t));
  end loop;
end
$acl$;

-- 11. SELFTEST (asserted facts, refusals, a data part that is rolled back, replica mode) --------------------------------------------------------------------------
create or replace function pg_temp.e279_ok(p_cond boolean, p_what text) returns void language plpgsql as $f$
begin if p_cond is not true then raise exception 'E279 selftest failed: %', p_what; end if; end $f$;

do $st$
declare u uuid; o uuid := gen_random_uuid(); a uuid := gen_random_uuid(); sha text := repeat('5', 64); gr text := repeat('7', 64); gr2 text := repeat('8', 64);
        total bigint := 20000000; p256 text[]; p512 text[]; rt text; sig text; r jsonb; refused boolean; pth text[]; i int;
begin
  -- pure rules and the property proof
  perform pg_temp.e279_ok((public.attach_road_property279() ->> 'ok')::boolean, 'property proof of the plan rules: ' || public.attach_road_property279()::text);
  perform pg_temp.e279_ok(public.attach_vector279(), 'shared Merkle vector equals attroad_core.rs and E265');
  perform pg_temp.e279_ok(public.attach_parts279(1) = 1 and public.attach_parts279(8388608) = 1 and public.attach_parts279(8388609) = 2, 'a small file is one part');
  perform pg_temp.e279_ok(public.attach_down_mode279('business_max') = 'ledger' and public.attach_down_mode279('business') = 'ledger', 'Business and above: full ledger');
  perform pg_temp.e279_ok(public.attach_down_mode279('basic') = 'count' and public.attach_down_mode279('pro') = 'count' and public.attach_down_mode279(null) = 'count', 'Basic and Pro: count only');
  perform pg_temp.e279_ok(public.attach_hex279(repeat('a', 64), 64) and not public.attach_hex279(repeat('G', 64), 64) and not public.attach_hex279(null, 64), 'hex shape rule');
  perform pg_temp.e279_ok(public.attach_sealed_len279(8388609) = 49 + 8388609 + 32, 'sealed length = header + plain + a tag per part');
  perform pg_temp.e279_ok((public.attach_road_parity279() ->> 'ok')::boolean, 'parity with E48, E245, E265: ' || public.attach_road_parity279()::text);
  perform pg_temp.e279_ok((public.attach_upload_parity279() ->> 'routing_differs')::int = 0, 'every package routing equals the E265 rule: ' || public.attach_upload_parity279()::text);
  perform pg_temp.e279_ok(public.attach_road_plan_ok279('basic') and public.attach_road_plan_ok279('pro') and not public.attach_road_plan_ok279('free'), 'every awam package uses the parts road');
  perform pg_temp.e279_ok(not public.attach_road_e265_takes279('basic', 20000000) and public.attach_road_e265_takes279('business_max', 20000000) and not public.attach_road_e265_takes279('business_max', 10), 'routing between E265 and E279');
  perform pg_temp.e279_ok((public.attach_seal_key279('zz') ->> 'error') = 'shape_refused' and (public.attach_seal_key279(repeat('a', 32)) ->> 'error') = 'key_unknown', 'REFUSAL: an unknown or malformed key id');
  -- doors refuse bad input as data
  perform pg_temp.e279_ok((public.attach_down_plan279(gen_random_uuid(), gen_random_uuid(), 'nothex') ->> 'error') = 'grant_refused', 'REFUSAL: a malformed grant');
  perform pg_temp.e279_ok((public.attach_down_plan279(gen_random_uuid(), gen_random_uuid(), gr) ->> 'ok')::boolean is not true, 'REFUSAL: a file the person may not open');
  perform pg_temp.e279_ok((public.attach_down_part279(gen_random_uuid(), gr, 0) ->> 'error') = 'grant_refused', 'REFUSAL: a part without a grant');
  perform pg_temp.e279_ok((public.attach_down_record279(gen_random_uuid(), gr, 'verified', 'carrier-pigeon') ->> 'error') = 'road_refused', 'REFUSAL: a road outside the list');
  perform pg_temp.e279_ok((public.attach_down_record279(gen_random_uuid(), gr, 'celebrated', 'http3') ->> 'error') = 'outcome_refused', 'REFUSAL: an outcome outside the list');
  perform pg_temp.e279_ok((public.attach_manifest_put279(o, sha, 10, array[repeat('a', 64)], array[repeat('b', 128)], repeat('c', 64), 'x', 'y') ->> 'error') = 'root_refused', 'REFUSAL: a root that is not the root of the parts');
  -- the sealer law
  perform pg_temp.e279_ok(not (select sealer_on from public.attach_seal_switch279 where id = 1) or (select plain_readers = 0 and key_copy_ok from public.attach_seal_switch279 where id = 1), 'the sealer is off or lawful');
  refused := false;
  begin update public.attach_seal_switch279 set sealer_on = true where id = 1; exception when others then refused := true; end;
  perform pg_temp.e279_ok(refused, 'REFUSAL: the switch row past its door');
  perform pg_temp.e279_ok((public.attach_seal_readers_set279(3, 'short', true) ->> 'error') = 'reason_10_characters', 'REFUSAL: a reader count without a reason');
  perform pg_temp.e279_ok((public.attach_seal_readers_set279(99, 'too many readers by far', true) ->> 'error') = 'count_refused', 'REFUSAL: a reader count outside 0 to 20');
  begin
    -- inside this block everything is rolled back at the end (P0E79)
    perform set_config('anexo.e279_switch_door', 'on', true);
    update public.attach_seal_switch279 set sealer_on = false, plain_readers = 4, key_copy_ok = false where id = 1;
    perform set_config('anexo.e279_switch_door', 'off', true);
    perform pg_temp.e279_ok((public.attach_seal_switch_set279(true, 'try to switch the sealer on', true) ->> 'error') = 'plain_readers_exist', 'REFUSAL: sealer ON while plain readers exist');
    perform pg_temp.e279_ok((public.attach_seal_readers_set279(0, 'every reader opens sealed files now', true) ->> 'ok')::boolean, 'reader count set through its door');
    perform pg_temp.e279_ok((public.attach_seal_switch_set279(true, 'try to switch the sealer on', true) ->> 'error') = 'key_copy_not_confirmed', 'REFUSAL: sealer ON before the key copy is confirmed');
    perform pg_temp.e279_ok((public.attach_seal_plan279(true) ->> 'error') = 'sealer_off', 'REFUSAL: old files are not queued while the sealer is off');
    perform pg_temp.e279_ok((public.attach_seal_put279(o, sha, repeat('a', 32), 1, repeat('b', 120)) ->> 'error') = 'sealer_off', 'REFUSAL: no file recorded as sealed while the sealer is off');
    perform pg_temp.e279_ok(jsonb_array_length(public.attach_seal_claim279(4) -> 'jobs') = 0, 'the sealer takes no work while it is off');
    refused := false;
    begin
      perform set_config('anexo.e279_switch_door', 'on', true);
      update public.attach_seal_switch279 set sealer_on = true where id = 1;
    exception when check_violation then refused := true;
    end;
    perform set_config('anexo.e279_switch_door', 'off', true);
    perform pg_temp.e279_ok(refused, 'REFUSAL: the CHECK refuses ON without the key copy even through the door flag');
    -- the data part needs one real person (auth.users); without one the facts above still stand
    select id into u from auth.users limit 1;
    if u is not null then
      insert into public.org_attachment_blobs (org_id, sha256, size_bytes, rel_path) values (o, sha, total, o::text || '/55/' || sha || '-0123abcd');
      insert into public.mail_outbound_attachments (id, org_id, user_id, sha256, filename, mime_type, size_bytes) values (a, o, u, sha, 'report.pdf', 'application/pdf', total);
      r := public.attach_down_plan279(u, a, gr);
      perform pg_temp.e279_ok((r ->> 'ok')::boolean and (r ->> 'parts')::int = 3 and r -> 'manifest' = 'null'::jsonb and (r ->> 'mode') = 'count', 'plan: granted, three parts, no manifest yet, count mode: ' || r::text);
      perform pg_temp.e279_ok((public.attach_down_plan279(u, a, gr) ->> 'error') = 'grant_refused', 'REFUSAL: the same grant twice');
      perform pg_temp.e279_ok((public.attach_down_part279(u, gr, 0) ->> 'error') = 'manifest_missing', 'a part before the manifest is refused');
      p256 := array[repeat('1', 64), repeat('2', 64), repeat('3', 64)]; p512 := array[repeat('1', 128), repeat('2', 128), repeat('3', 128)];
      rt := public.attach_mth265(p256);
      sig := 'v1.' || repeat('a', 16) || '.1766600000.' || repeat('A', 86) || '.' || repeat('A', 4412);
      perform pg_temp.e279_ok(public.attach_sig_shape265(sig), 'the test signature has the hybrid shape');
      perform pg_temp.e279_ok((public.attach_manifest_put279(o, sha, total, p256, p512, rt, sig, left(rt, 32)) ->> 'already') = 'false', 'manifest kept');
      perform pg_temp.e279_ok((public.attach_manifest_put279(o, sha, total, p256, p512, rt, sig, left(rt, 32)) ->> 'already') = 'true', 'the same manifest again is idempotent');
      perform pg_temp.e279_ok((public.attach_manifest_put279(o, sha, total, array[repeat('9', 64), repeat('2', 64), repeat('3', 64)], p512, public.attach_mth265(array[repeat('9', 64), repeat('2', 64), repeat('3', 64)]), sig,
        left(public.attach_mth265(array[repeat('9', 64), repeat('2', 64), repeat('3', 64)]), 32)) ->> 'error') = 'manifest_differs', 'REFUSAL: a second, different manifest');
      perform pg_temp.e279_ok((public.attach_manifest_put279(o, sha, total + 1, p256, p512, rt, sig, left(rt, 32)) ->> 'error') = 'size_refused', 'REFUSAL: a manifest for another size');
      r := public.attach_down_part279(u, gr, 1);
      select array_agg(x) into pth from jsonb_array_elements_text(r -> 'path') x;
      perform pg_temp.e279_ok((r ->> 'ok')::boolean and (r ->> 'size')::bigint = 8388608 and (r ->> 'sha256') = repeat('2', 64)
        and public.attach_incl_ok265(r ->> 'sha256', 1, 3, r ->> 'root', pth), 'part 1: its inclusion path verifies against the root');
      perform pg_temp.e279_ok(not public.attach_incl_ok265(repeat('4', 64), 1, 3, r ->> 'root', pth), 'a changed part does not verify');
      perform pg_temp.e279_ok((public.attach_down_part279(u, gr, 2) ->> 'size')::bigint = total - 2 * 8388608, 'the last part is the rest');
      perform pg_temp.e279_ok((public.attach_down_part279(u, gr, 3) ->> 'error') = 'part_outside', 'REFUSAL: a part outside the file');
      perform pg_temp.e279_ok((public.attach_down_part279(u, gr, 0) ->> 'sealed')::boolean is false, 'the registry says plain for an unsealed file');
      perform pg_temp.e279_ok((public.attach_down_part279(gen_random_uuid(), gr, 0) ->> 'error') = 'grant_refused', 'REFUSAL: another person with the same grant');
      perform pg_temp.e279_ok(((public.attach_down_plan279(u, a, gr2) -> 'manifest') ->> 'root') = rt, 'a second download gets the kept manifest');
      for i in 1 .. 9 loop r := public.attach_down_part279(u, gr2, i % 3); end loop;
      perform pg_temp.e279_ok((public.attach_down_part279(u, gr2, 0) ->> 'error') = 'too_many_parts', 'REFUSAL: one meter charge never buys unlimited downloads (3 x parts)');
      r := public.attach_down_record279(u, gr, 'verified', 'webtransport');
      perform pg_temp.e279_ok((r ->> 'mode') = 'count' and (select ok_n from public.attach_down_counts279 where org_id = o) = 1, 'a company without a Business package: one count, no line about a person');
      perform pg_temp.e279_ok((select count(*) from public.attach_down_ledger279 where org_id = o) = 0, 'count mode writes no ledger line');
      r := public.attach_down_record279(u, gr, 'part_changed', 'http3');
      perform pg_temp.e279_ok((r ->> 'ok')::boolean and (select fail_n from public.attach_down_counts279 where org_id = o) = 1, 'a failure is counted too');
      -- the ledger chain, written by hand the way the door writes it (a company with a Business package is not in every database)
      declare t1 text; g256 text := public.attach_down_genesis279(o, 'sha256'); g512 text := public.attach_down_genesis279(o, 'sha512'); ts timestamptz := now();
      begin
        t1 := public.attach_down_line_text279(o, 1, u, sha, 'verified', 'webtransport', ts);
        insert into public.attach_down_ledger279 (org_id, seq, user_id, file_sha256, outcome, road, at, prev256, line256, prev512, line512)
          values (o, 1, u, sha, 'verified', 'webtransport', ts, g256, encode(sha256(convert_to(g256 || '|' || t1, 'UTF8')), 'hex'), g512, encode(sha512(convert_to(g512 || '|' || t1, 'UTF8')), 'hex'));
        perform pg_temp.e279_ok((public.attach_down_verify279(o) ->> 'ok')::boolean and (public.attach_down_verify279(o) ->> 'lines')::int = 1, 'the ledger verifies: SHA-256 AND SHA-512');
        refused := false;
        begin insert into public.attach_down_ledger279 (org_id, seq, user_id, file_sha256, outcome, road, at, prev256, line256, prev512, line512)
          values (o, 2, u, sha, 'verified', 'http3', ts, g256, repeat('a', 64), g512, repeat('b', 128)); exception when others then refused := true; end;
        perform pg_temp.e279_ok(refused, 'REFUSAL: a forged ledger line');
        refused := false;
        begin insert into public.attach_down_ledger279 (org_id, seq, user_id, file_sha256, outcome, road, at, prev256, line256, prev512, line512)
          values (o, 5, u, sha, 'verified', 'http3', ts, g256, repeat('a', 64), g512, repeat('b', 128)); exception when others then refused := true; end;
        perform pg_temp.e279_ok(refused, 'REFUSAL: a ledger line out of order');
      end;
      refused := false;
      begin update public.attach_down_ledger279 set outcome = 'refused' where org_id = o; exception when others then refused := true; end;
      perform pg_temp.e279_ok(refused, 'REFUSAL: a ledger line changed');
      refused := false;
      begin delete from public.attach_manifest279 where org_id = o; exception when others then refused := true; end;
      perform pg_temp.e279_ok(refused, 'REFUSAL: a manifest deleted');
      refused := false;
      begin update public.attach_manifest279 set root_sha256 = repeat('0', 64), sig_nonce = repeat('0', 32) where org_id = o; exception when others then refused := true; end;
      perform pg_temp.e279_ok(refused, 'REFUSAL: a manifest changed');
      refused := false;
      begin update public.attach_down_counts279 set ok_n = 100 where org_id = o; exception when others then refused := true; end;
      perform pg_temp.e279_ok(refused, 'REFUSAL: a count written past its door');
      refused := false;
      begin delete from public.attach_down_grants279 where grant_sha256 = gr; exception when others then refused := true; end;
      perform pg_temp.e279_ok(refused, 'REFUSAL: a live grant removed');
      refused := false;
      begin update public.attach_down_grants279 set user_id = gen_random_uuid() where grant_sha256 = gr; exception when others then refused := true; end;
      perform pg_temp.e279_ok(refused, 'REFUSAL: a grant handed to another person');
      -- replica mode can not get past an ENABLE ALWAYS wall. A managed database (his server) does not let this role set replica mode at all
      -- (permission denied, seen on his server 25 Dec 06:47): then the wall can not be bypassed that way either, and CHECK_E279 row 2 proves ALWAYS.
      begin
        perform set_config('session_replication_role', 'replica', true);
        refused := false;
        begin delete from public.attach_down_ledger279 where org_id = o; exception when others then refused := true; end;
        perform set_config('session_replication_role', 'origin', true);
        perform pg_temp.e279_ok(refused, 'REFUSAL: replica mode delete of a ledger line');
      exception when insufficient_privilege then
        raise notice 'E279 selftest: replica mode may not be set by this role (managed database); the walls stay ENABLE ALWAYS, checked by CHECK_E279';
      end;
      perform pg_temp.e279_ok((public.attach_down_sweep279(false) ->> 'dry_run')::boolean, 'the sweep answers a dry run first');
      perform pg_temp.e279_ok((public.attach_road_counts279() ->> 'manifests')::int >= 1, 'Hub counts answer');
    end if;
    -- K11.1 ATT-22 / ATT-23 / ATT-33: the upload road of every package (a stand-in membership inside this rolled-back block)
    if u is not null then
      execute 'create or replace function public.attach_member265(_user uuid, _org uuid) returns boolean language sql stable as $m$ select true $m$';
      r := public.attach_upload_begin279(u, o, repeat('c', 32), 10, 1, 'note.txt', 'text/plain', 'webtransport', 'basic');
      if r ->> 'reason' = 'no_package_fact' then
        raise notice 'E279 selftest: package_fact (E201) missing on this database; the upload data part is skipped';
      else
        perform pg_temp.e279_ok((r ->> 'ok')::boolean and r ->> 'rows' = 'e279' and (r ->> 'limit_bytes')::bigint = 26214400, 'Basic one-part upload begins beside E265 with the E201 cap: ' || r::text);
        perform pg_temp.e279_ok(((public.attach_upload_begin279(u, o, repeat('c', 32), 10, 1, 'note.txt', 'text/plain', 'webtransport', 'basic')) ->> 'action') = 'same', 'begin again answers same');
        perform pg_temp.e279_ok((public.attach_upload_begin279(u, o, repeat('d', 32), 26214401, 4, 'big.pdf', 'application/pdf', 'http3', 'basic') ->> 'reason') = 'file_too_large', 'REFUSAL: a Basic file above the E201 cap');
        perform pg_temp.e279_ok((public.attach_part_record279(u, repeat('c', 32), 0, 9, repeat('a', 64), repeat('b', 128), 'webtransport') ->> 'reason') = 'bad_size', 'REFUSAL: a part of the wrong size');
        perform pg_temp.e279_ok((public.attach_part_record279(u, repeat('c', 32), 0, 10, repeat('a', 64), repeat('b', 128), 'webtransport') ->> 'action') = 'recorded', 'the one part is recorded');
        perform pg_temp.e279_ok((public.attach_part_record279(u, repeat('c', 32), 0, 10, repeat('e', 64), repeat('b', 128), 'webtransport') ->> 'reason') = 'part_changed', 'REFUSAL: a stored part never changes');
        perform pg_temp.e279_ok((public.attach_upload_finish279(u, repeat('c', 32), repeat('f', 64), repeat('b', 128), null) ->> 'reason') = 'file_mismatch', 'REFUSAL: a one-part file whose hash is not its part');
        r := public.attach_upload_finish279(u, repeat('c', 32), repeat('a', 64), repeat('b', 128), null);
        perform pg_temp.e279_ok((r ->> 'ok')::boolean and r ->> 'root' = public.attach_mth265(array[repeat('a', 64)]), 'finish: the root of one part is its RFC 9162 leaf hash: ' || r::text);
        perform pg_temp.e279_ok((select v.ok from public.attach_verify265(o) v limit 1), 'the company chain still verifies with the every-package lines');
        r := public.attach_upload_begin279(u, o, repeat('9', 32), 20000000, 3, 'deck.pdf', 'application/pdf', 'webtransport', 'business');
        perform pg_temp.e279_ok(r ->> 'rows' = 'e265', 'a Business upload of three parts goes to the E265 doors unchanged: ' || r::text);
        perform pg_temp.e279_ok((public.attach_upload_parity279() ->> 'ok')::boolean, 'upload parity with E265: ' || public.attach_upload_parity279()::text);
        refused := false;
        begin insert into public.attach_uploads279 (upload_id, org_id, user_id, plan, total_bytes, parts, name_sha256, mime, road) values (repeat('e', 32), o, u, 'basic', 5, 1, repeat('a', 64), 'text/plain', 'http3');
        exception when others then refused := true; end;
        perform pg_temp.e279_ok(refused, 'REFUSAL: an upload row past its door');
        refused := false;
        begin delete from public.attach_upload_parts279 where upload_id = repeat('c', 32); exception when others then refused := true; end;
        perform pg_temp.e279_ok(refused, 'REFUSAL: a stored part removed');
        perform pg_temp.e279_ok(not exists (select 1 from public.attach_road_drift279() d where d.what like 'upload%'), 'no upload drift');
      end if;
    end if;
    raise exception 'E279 selftest rollback' using errcode = 'P0E79';
  exception when sqlstate 'P0E79' then null;
  end;
  perform pg_temp.e279_ok((public.attach_road_audit279() ->> 'rls_forced')::boolean, 'audit: forced RLS on the seven tables');
  perform pg_temp.e279_ok((public.attach_road_audit279() ->> 'walls_always')::boolean, 'audit: fourteen walls ENABLE ALWAYS');
  perform pg_temp.e279_ok((public.attach_road_audit279() ->> 'sealer_lawful')::boolean, 'audit: the sealer is off or lawful');
  perform pg_temp.e279_ok(not exists (select 1 from public.attach_road_drift279() d where d.what not in ('guard_missing','guard_disabled')), 'drift census empty: '
    || coalesce((select string_agg(d.what, ',') from public.attach_road_drift279() d), ''));
  raise notice 'E279 selftest passed';
end
$st$;

-- 12. INSTALL LINE ON THE E225 SYSTEM LEDGER (once per body hash: a second run of the same file writes nothing) ----------------------------------------------------
do $ins$
declare b text; h256 text; h512 text;
begin
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null then raise notice 'E279: E225 missing, no install line'; return; end if;
  select string_agg(replace(pg_get_functiondef(p.oid), E'\r', ''), E'\n' order by p.proname, p.oid::regprocedure::text) into b from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname like 'attach\_%279';
  h256 := encode(sha256(convert_to(b, 'UTF8')), 'hex'); h512 := encode(sha512(convert_to(b, 'UTF8')), 'hex');
  if to_regclass('public.org_system_ledger225') is not null
     and exists (select 1 from public.org_system_ledger225 l where l.kind = 'install.e279' and l.payload ->> 'sha512' = h512) then
    return;
  end if;
  perform public.org_ledger_append225('install.e279', 'attach_road', jsonb_build_object('sha256', h256, 'sha512', h512, 'sealer', 'born off'));
end
$ins$;

select set_config('anexo.e279_install', 'off', false);
