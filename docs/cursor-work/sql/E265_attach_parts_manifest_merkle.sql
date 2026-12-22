
-- E265 LARGE ATTACHMENTS IN PARTS: THE PART MANIFEST, A MERKLE ROOT PER FILE, ONE CHAIN PER COMPANY AND SIGNED HEADS (awam; Business, Business Pro,
--   Business Premium, Business Max; Basic and Pro keep the single upload exactly as before; 23 Dec 2026)
--   His words 23 Dec 2026 03:01: "EMAIL ATTACHMENT SYSTEM AWAM KE LIYE BANAO ... BUSINESS KO MILE GA SAB KO. BASIC AUR PRO KA STACK PEHLE WALA RAHY GA";
--   03:09: "HYBRID SQL LIKHA JAYE GA 1200+LINES ... BUSINESS, BUSINESS PRO, BUSINESS PREMIUM, BUSINESS MAX MAIN AYE GAY WebTransport · QUIC · HTTP/3 ·
--   Media over QUIC (IETF MoQ) WITH HASH SHA 256 +512 SIGNATURES DUAL +WASM KERNEL". Founder and Hub get their own copy later (never mixed, never imported).
-- WHY: a file of up to 250 MB is sent in parts of 8 MiB (server/rust/attachup_glue.rs) over WebTransport (one QUIC stream per part) or HTTP/3. Before this
--   file nothing in the database knew which parts arrived, which bytes they held, or that the joined file is the file the person sent. This file keeps:
--   (1) one row per upload (owner, company, plan, size, number of parts, road, state; never the file name, only its SHA-256);
--   (2) one row per part with its size, SHA-256 AND SHA-512 (append-only; a part sent again must carry the same hashes, a changed part is refused);
--   (3) at the end the RFC 9162 Merkle root over the part SHA-256 values and the SHA-256 AND SHA-512 of the whole joined file, set once, never changed;
--   (4) one append-only chain per company (begun, part, done, failed, expired), SHA-256 AND SHA-512 of every line checked by the database when written;
--   (5) signed heads of each company chain (the engine signs a STATEMENT with Ed25519 AND ML-DSA-65, ansign_glue::sign_statement; the database keeps
--       a head only when size, RFC 9162 root and last SHA-512 are the real ones and both signatures are in shape; heads only grow);
--   (6) a receipt door: the manifest of one upload, the inclusion proof of its done line in the company tree and the newest signed head, so the
--       browser's Rust WASM kernel can recompute the file root from its own part hashes and check the line against the signed tree.
--   The bytes themselves never enter the database; the scan, the plan cap and the register stay in the existing attach pipeline (E48 mail_attach_register).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E265.sql
-- REVERSE TEST (23 Dec 2026, scratch PostgreSQL 16 with the live mail_attachments shape and E238): run twice and once as ONE transaction, selftest passed;
--   with the guard off a part row was changed and a ledger line was edited with their walls switched off: the drift census named both and CHECK_E265 went
--   false; running E265 again restored every wall and grant; the changed rows stay reported (data is never rewritten by an install).
-- SCHEMA-FIRST: mail_attachments (id, message_id, filename, mime_type, size_bytes, disk_path, created_at, org_id, sha256, scan) read only, never written;
--   organisations (id, owner_id); package_seat_plan238(org) -> (plan, source) (E238); org_members (org_id, user_id, status); org_ledger_append225 (E225).
-- ADVANCE-RESEARCH: [ATT-1] read 23 Dec 2026: IETF httpbis Resumable Uploads draft (revision 15, November 2026: an upload resource, offsets, Upload-Complete,
--   resumption after a broken connection; the server keeps what already arrived); RFC 9530 Digest Fields (Repr-Digest / Content-Digest with sha-256 and
--   sha-512 per message); RFC 9162 (Merkle tree hash, inclusion proof); IETF MoQ transport (draft: publish and subscribe of objects over QUIC; built for live
--   media fan-out, not for one person's private upload). HERE: the draft's resume model is done per part (a part is an idempotent object keyed by index and
--   hashes), RFC 9530's two digests are kept for every part and for the file, RFC 9162 gives the file root and the company tree. MoQ is accepted as a road
--   NAME in the data (road 'moq') so the manifest is ready when the engine gets a MoQ relay; the engine has no MoQ relay today, so no row says moq yet.
-- JOINED WITH E264 (section 10b): attach_mail_census265, attach_mail_drift265, attach_mail_audit265 read the E264 formatted-mail chain and the E265
--   attachment chain of each company together; E264 is required and is never changed by this file.
-- E-SERIES-READ: E264 (append-only company chain with SHA-256 AND SHA-512 checked by the database, signed heads that only grow, drift census, DDL guard with
--   an install switch, self-audit), E249 (RFC 9162 MTH, PATH and inclusion check, the head signature shape v1.kid.ts.ed25519.mldsa65), E48 (the attach
--   register: bytes, scan and plan cap stay there, E265 never writes mail_attachments), E238 (package_seat_plan238: the plan of the company's buyer),
--   E262 (refusals as data, idempotent doors), E225 (system ledger install line).
-- RULE 52: S = SHA-256 AND SHA-512 of every part and of the file, RFC 9162 root, chain per company, heads signed Ed25519 AND ML-DSA-65, root recomputed in the
--   browser by the Rust WASM kernel; M = MoQ named as a road, not built in the engine (told plainly); L = forced RLS, RESTRICTIVE deny, ENABLE ALWAYS walls,
--   drift census, DDL guard, selftest with refusals rolled back, run twice, reverse test, install line on E225.

do $pre$
begin
  if to_regclass('public.mail_attachments') is null then
    raise exception 'E265: public.mail_attachments is missing (E48 first); nothing was changed';
  end if;
end
$pre$;

select set_config('anexo.e265_install', 'on', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. PURE RULES (immutable, no table read). Every door and every wall uses these and nothing else.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- The four packages that send large files in parts (his word: Business and above).
create or replace function public.attach_plan_ok265(_plan text)
returns boolean
language sql
immutable
set search_path = pg_catalog, pg_temp
as $p$
  select coalesce(lower(btrim(_plan)) in ('business', 'business_pro', 'business_premium', 'business_max'), false);
$p$;
revoke all on function public.attach_plan_ok265(text) from public, anon, authenticated;

-- The largest file of a plan (bytes). The attach pipeline checks the plan again with its own number; this one only guards the manifest.
create or replace function public.attach_plan_cap265(_plan text)
returns bigint
language sql
immutable
set search_path = pg_catalog, pg_temp
as $c$
  select case lower(btrim(coalesce(_plan, '')))
           when 'business'         then  47185920::bigint   -- 45 MB
           when 'business_pro'     then  62914560::bigint   -- 60 MB
           when 'business_premium' then 104857600::bigint   -- 100 MB
           when 'business_max'     then 262144000::bigint   -- 250 MB
           else 0::bigint end;
$c$;
revoke all on function public.attach_plan_cap265(text) from public, anon, authenticated;

-- Size of every part except the last (8 MiB), and the most parts one file may have.
create or replace function public.attach_part_bytes265() returns bigint language sql immutable set search_path = pg_catalog as $b$ select 8388608::bigint $b$;
create or replace function public.attach_max_parts265() returns integer language sql immutable set search_path = pg_catalog as $b$ select 36 $b$;
revoke all on function public.attach_part_bytes265() from public, anon, authenticated;
revoke all on function public.attach_max_parts265() from public, anon, authenticated;

create or replace function public.attach_parts_for265(_total bigint)
returns integer
language sql
immutable
set search_path = pg_catalog, public, pg_temp
as $n$
  select case when _total is null or _total <= 0 then 0 else ((_total + public.attach_part_bytes265() - 1) / public.attach_part_bytes265())::int end;
$n$;
revoke all on function public.attach_parts_for265(bigint) from public, anon, authenticated;

-- The exact size part _idx (0-based) must have.
create or replace function public.attach_part_size265(_total bigint, _idx integer)
returns bigint
language sql
immutable
set search_path = pg_catalog, public, pg_temp
as $s$
  select case
           when _total is null or _total <= 0 or _idx is null or _idx < 0 or _idx >= public.attach_parts_for265(_total) then -1
           when _idx < public.attach_parts_for265(_total) - 1 then public.attach_part_bytes265()
           else _total - public.attach_part_bytes265() * (public.attach_parts_for265(_total) - 1) end;
$s$;
revoke all on function public.attach_part_size265(bigint, integer) from public, anon, authenticated;

create or replace function public.attach_upload_id_ok265(_id text)
returns boolean
language sql
immutable
set search_path = pg_catalog, pg_temp
as $i$
  select coalesce(_id ~ '^[0-9a-f]{32}$', false);
$i$;
revoke all on function public.attach_upload_id_ok265(text) from public, anon, authenticated;

create or replace function public.attach_hex_ok265(_h text, _len integer)
returns boolean
language sql
immutable
set search_path = pg_catalog, pg_temp
as $h$
  select coalesce(length(_h) = _len and _h ~ '^[0-9a-f]+$', false);
$h$;
revoke all on function public.attach_hex_ok265(text, integer) from public, anon, authenticated;

-- The roads a part may travel: webtransport (QUIC stream), http3 (POST /file/attach/part), moq (named for the day the engine gets a MoQ relay).
create or replace function public.attach_road_ok265(_road text)
returns boolean
language sql
immutable
set search_path = pg_catalog, pg_temp
as $r$
  select coalesce(_road in ('webtransport', 'http3', 'moq'), false);
$r$;
revoke all on function public.attach_road_ok265(text) from public, anon, authenticated;

-- A plain MIME type (type/subtype, at most 127 characters, no parameters, no control characters).
create or replace function public.attach_mime_ok265(_m text)
returns boolean
language sql
immutable
set search_path = pg_catalog, pg_temp
as $m$
  select coalesce(length(_m) between 3 and 127 and _m ~ '^[a-z0-9][a-z0-9!#$&^_.+-]*/[a-z0-9][a-z0-9!#$&^_.+-]*$', false);
$m$;
revoke all on function public.attach_mime_ok265(text) from public, anon, authenticated;

-- State moves only forward: open -> assembling -> done | failed; open -> failed | expired; assembling -> failed.
create or replace function public.attach_state_next_ok265(_old text, _new text)
returns boolean
language sql
immutable
set search_path = pg_catalog, pg_temp
as $t$
  select coalesce(_old = _new
      or (_old = 'open' and _new in ('assembling', 'failed', 'expired'))
      or (_old = 'assembling' and _new in ('done', 'failed')), false);
$t$;
revoke all on function public.attach_state_next_ok265(text, text) from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. RFC 9162 MERKLE TREE (own copy, the E249 way; the selftest proves it equal to E249's when E249 is installed)
--    leaf = sha256(0x00 || h), node = sha256(0x01 || left || right), split at the largest power of two below n.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.attach_mth265(_leaves text[])
returns text
language plpgsql
immutable
set search_path = pg_catalog, public
as $m$
declare n int := coalesce(array_length(_leaves, 1), 0); k int := 1;
begin
  if n = 0 then return encode(sha256(''::bytea), 'hex'); end if;
  if n = 1 then return encode(sha256(decode('00', 'hex') || decode(_leaves[1], 'hex')), 'hex'); end if;
  while k * 2 < n loop k := k * 2; end loop;
  return encode(sha256(decode('01', 'hex') || decode(public.attach_mth265(_leaves[1:k]), 'hex') || decode(public.attach_mth265(_leaves[k + 1:n]), 'hex')), 'hex');
end
$m$;
revoke all on function public.attach_mth265(text[]) from public, anon, authenticated;

-- PATH(m, D[n]), m is 0-based (RFC 9162 2.1.3.1).
create or replace function public.attach_path265(_leaves text[], _m integer)
returns text[]
language plpgsql
immutable
set search_path = pg_catalog, public
as $p$
declare n int := coalesce(array_length(_leaves, 1), 0); k int := 1;
begin
  if n <= 1 then return '{}'::text[]; end if;
  while k * 2 < n loop k := k * 2; end loop;
  if _m < k then return public.attach_path265(_leaves[1:k], _m) || public.attach_mth265(_leaves[k + 1:n]); end if;
  return public.attach_path265(_leaves[k + 1:n], _m - k) || public.attach_mth265(_leaves[1:k]);
end
$p$;
revoke all on function public.attach_path265(text[], integer) from public, anon, authenticated;

-- RFC 9162 2.1.3.2, step for step; input is the line hash (the leaf hash is worked out here). Malformed input = false, never an error.
create or replace function public.attach_incl_ok265(_leaf text, _index bigint, _size bigint, _root text, _path text[])
returns boolean
language plpgsql
immutable
set search_path = pg_catalog
as $v$
declare fn bigint; sn bigint; r bytea; el text;
begin
  if _leaf !~ '^[0-9a-f]{64}$' or _root !~ '^[0-9a-f]{64}$' or _index < 0 or _size < 1 or _index >= _size then return false; end if;
  fn := _index; sn := _size - 1;
  r := sha256(decode('00', 'hex') || decode(_leaf, 'hex'));
  foreach el in array coalesce(_path, '{}'::text[]) loop
    if el !~ '^[0-9a-f]{64}$' or sn = 0 then return false; end if;
    if (fn & 1) = 1 or fn = sn then
      r := sha256(decode('01', 'hex') || decode(el, 'hex') || r);
      if (fn & 1) = 0 then
        while (fn & 1) = 0 and fn <> 0 loop fn := fn >> 1; sn := sn >> 1; end loop;
      end if;
    else
      r := sha256(decode('01', 'hex') || r || decode(el, 'hex'));
    end if;
    fn := fn >> 1; sn := sn >> 1;
  end loop;
  return sn = 0 and encode(r, 'hex') = _root;
exception when others then
  return false;
end
$v$;
revoke all on function public.attach_incl_ok265(text, bigint, bigint, text, text[]) from public, anon, authenticated;

-- Property proof: every inclusion proof of trees of 1 to 24 leaves verifies; a changed leaf, a wrong index and a wrong root do not.
create or replace function public.attach_merkle_property265()
returns boolean
language plpgsql
immutable
set search_path = pg_catalog, public
as $q$
declare leaves text[]; n int; m int; root text;
begin
  for n in 1..24 loop
    leaves := array(select encode(sha256(convert_to('leaf-' || n || '-' || g, 'UTF8')), 'hex') from generate_series(1, n) g);
    root := public.attach_mth265(leaves);
    for m in 0..n - 1 loop
      if not public.attach_incl_ok265(leaves[m + 1], m, n, root, public.attach_path265(leaves, m)) then return false; end if;
      if public.attach_incl_ok265(encode(sha256(convert_to('other', 'UTF8')), 'hex'), m, n, root, public.attach_path265(leaves, m)) then return false; end if;
      if n > 1 and public.attach_incl_ok265(leaves[m + 1], (m + 1) % n, n, root, public.attach_path265(leaves, m)) then return false; end if;
    end loop;
    if n > 1 and public.attach_incl_ok265(leaves[1], 0, n, encode(sha256(convert_to('x', 'UTF8')), 'hex'), public.attach_path265(leaves, 0)) then return false; end if;
  end loop;
  return true;
end
$q$;
revoke all on function public.attach_merkle_property265() from public, anon, authenticated;

-- The signature of a head: v1.<key id 16 hex>.<unix time>.<Ed25519 base64url>.<ML-DSA-65 base64url> (the shape ansign_glue writes; E249 rule).
create or replace function public.attach_sig_shape265(_sig text)
returns boolean
language sql
immutable
set search_path = pg_catalog
as $g$
  select coalesce(_sig ~ '^v1\.[0-9a-f]{16}\.[0-9]{9,12}\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$'
              and length(split_part(_sig, '.', 4)) between 80 and 100 and length(split_part(_sig, '.', 5)) between 4000 and 4500, false);
$g$;
revoke all on function public.attach_sig_shape265(text) from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. UPLOADS: one row per file sent in parts. The file name is never stored (only its SHA-256); the words of a file never reach the database.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.attach_uploads265 (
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
  constraint attach_uploads265_id check (public.attach_upload_id_ok265(upload_id)),
  constraint attach_uploads265_plan check (public.attach_plan_ok265(plan)),
  constraint attach_uploads265_size check (total_bytes > public.attach_part_bytes265() and total_bytes <= public.attach_plan_cap265(plan)
                                          and parts = public.attach_parts_for265(total_bytes) and parts between 2 and public.attach_max_parts265()),
  constraint attach_uploads265_name check (public.attach_hex_ok265(name_sha256, 64)),
  constraint attach_uploads265_mime check (public.attach_mime_ok265(mime)),
  constraint attach_uploads265_road check (public.attach_road_ok265(road)),
  constraint attach_uploads265_state check (state in ('open', 'assembling', 'done', 'failed', 'expired')),
  constraint attach_uploads265_done check (
    (state = 'done') = (root_sha256 is not null)
    and (root_sha256 is null or public.attach_hex_ok265(root_sha256, 64))
    and (file_sha256 is null or public.attach_hex_ok265(file_sha256, 64))
    and (file_sha512 is null or public.attach_hex_ok265(file_sha512, 128))
    and (state <> 'done' or (file_sha256 is not null and file_sha512 is not null and finished_at is not null)))
);
create index if not exists attach_uploads265_org on public.attach_uploads265 (org_id, begun_at desc);
create index if not exists attach_uploads265_user_open on public.attach_uploads265 (user_id) where state in ('open', 'assembling');
alter table public.attach_uploads265 enable row level security;
alter table public.attach_uploads265 force row level security;
revoke all on table public.attach_uploads265 from public, anon, authenticated;
revoke insert, update, delete, truncate on table public.attach_uploads265 from service_role;
grant select on table public.attach_uploads265 to service_role;
drop policy if exists attach_uploads265_deny on public.attach_uploads265;
create policy attach_uploads265_deny on public.attach_uploads265 as restrictive for all to anon, authenticated using (false) with check (false);
drop policy if exists attach_uploads265_owner on public.attach_uploads265;
create policy attach_uploads265_owner on public.attach_uploads265 for all to service_role using (true) with check (true);

-- The wall of an upload: who, where, how big and which file never change; the state only moves forward; the root and file hashes are set once.
create or replace function public.attach_uploads_wall265()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $w$
begin
  if tg_op = 'DELETE' then
    raise exception 'E265: an upload row is never removed' using errcode = 'P0E65';
  end if;
  if tg_op = 'UPDATE' then
    if new.upload_id <> old.upload_id or new.org_id <> old.org_id or new.user_id <> old.user_id or new.plan <> old.plan
       or new.total_bytes <> old.total_bytes or new.parts <> old.parts or new.name_sha256 <> old.name_sha256 or new.mime <> old.mime
       or new.begun_at <> old.begun_at then
      raise exception 'E265: who, where, how big and which file never change' using errcode = 'P0E65';
    end if;
    if not public.attach_state_next_ok265(old.state, new.state) then
      raise exception 'E265: the state may only move forward (% to %)', old.state, new.state using errcode = 'P0E65';
    end if;
    if (old.root_sha256 is not null and new.root_sha256 is distinct from old.root_sha256)
       or (old.file_sha256 is not null and new.file_sha256 is distinct from old.file_sha256)
       or (old.file_sha512 is not null and new.file_sha512 is distinct from old.file_sha512)
       or (old.attachment_id is not null and new.attachment_id is distinct from old.attachment_id) then
      raise exception 'E265: the root, the file hashes and the attachment are set once' using errcode = 'P0E65';
    end if;
    if coalesce(current_setting('anexo.e265_door', true), '') <> 'on' then
      raise exception 'E265: an upload changes only through its door' using errcode = 'P0E65';
    end if;
  end if;
  if tg_op = 'INSERT' and coalesce(current_setting('anexo.e265_door', true), '') <> 'on' then
    raise exception 'E265: an upload begins only through its door' using errcode = 'P0E65';
  end if;
  return new;
end
$w$;
revoke all on function public.attach_uploads_wall265() from public, anon, authenticated;
drop trigger if exists attach_uploads_wall265 on public.attach_uploads265;
create trigger attach_uploads_wall265 before insert or update or delete on public.attach_uploads265
  for each row execute function public.attach_uploads_wall265();
alter table public.attach_uploads265 enable always trigger attach_uploads_wall265;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. PARTS: append-only; size exactly the size of its index; SHA-256 AND SHA-512 per part (RFC 9530 sha-256 and sha-512 digests, kept as hex).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.attach_upload_parts265 (
  upload_id   text not null references public.attach_uploads265 (upload_id),
  idx         integer not null,
  size_bytes  bigint not null,
  sha256      text not null,
  sha512      text not null,
  road        text not null,
  at          timestamptz not null default now(),
  constraint attach_upload_parts265_pk primary key (upload_id, idx),
  constraint attach_upload_parts265_idx check (idx between 0 and public.attach_max_parts265() - 1),
  constraint attach_upload_parts265_hash check (public.attach_hex_ok265(sha256, 64) and public.attach_hex_ok265(sha512, 128)),
  constraint attach_upload_parts265_road check (public.attach_road_ok265(road)),
  constraint attach_upload_parts265_size check (size_bytes between 1 and public.attach_part_bytes265())
);
alter table public.attach_upload_parts265 enable row level security;
alter table public.attach_upload_parts265 force row level security;
revoke all on table public.attach_upload_parts265 from public, anon, authenticated;
revoke insert, update, delete, truncate on table public.attach_upload_parts265 from service_role;
grant select on table public.attach_upload_parts265 to service_role;
drop policy if exists attach_upload_parts265_deny on public.attach_upload_parts265;
create policy attach_upload_parts265_deny on public.attach_upload_parts265 as restrictive for all to anon, authenticated using (false) with check (false);
drop policy if exists attach_upload_parts265_owner on public.attach_upload_parts265;
create policy attach_upload_parts265_owner on public.attach_upload_parts265 for all to service_role using (true) with check (true);

create or replace function public.attach_parts_wall265()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $w$
declare u public.attach_uploads265;
begin
  if tg_op <> 'INSERT' then
    raise exception 'E265: a part row is never changed or removed' using errcode = 'P0E65';
  end if;
  if coalesce(current_setting('anexo.e265_door', true), '') <> 'on' then
    raise exception 'E265: a part is recorded only through its door' using errcode = 'P0E65';
  end if;
  select * into u from public.attach_uploads265 where upload_id = new.upload_id;
  if u.upload_id is null or u.state <> 'open' then
    raise exception 'E265: the upload is not open' using errcode = 'P0E65';
  end if;
  if new.idx >= u.parts or new.size_bytes <> public.attach_part_size265(u.total_bytes, new.idx) then
    raise exception 'E265: part % has the wrong size', new.idx using errcode = 'P0E65';
  end if;
  return new;
end
$w$;
revoke all on function public.attach_parts_wall265() from public, anon, authenticated;
drop trigger if exists attach_parts_wall265 on public.attach_upload_parts265;
create trigger attach_parts_wall265 before insert or update or delete on public.attach_upload_parts265
  for each row execute function public.attach_parts_wall265();
alter table public.attach_upload_parts265 enable always trigger attach_parts_wall265;

create or replace function public.attach_notruncate265()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $n$
begin
  raise exception 'E265: % may not be truncated', tg_table_name using errcode = 'P0E65';
end
$n$;
revoke all on function public.attach_notruncate265() from public, anon, authenticated;
drop trigger if exists attach_uploads_notruncate265 on public.attach_uploads265;
create trigger attach_uploads_notruncate265 before truncate on public.attach_uploads265 for each statement execute function public.attach_notruncate265();
alter table public.attach_uploads265 enable always trigger attach_uploads_notruncate265;
drop trigger if exists attach_parts_notruncate265 on public.attach_upload_parts265;
create trigger attach_parts_notruncate265 before truncate on public.attach_upload_parts265 for each statement execute function public.attach_notruncate265();
alter table public.attach_upload_parts265 enable always trigger attach_parts_notruncate265;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. THE COMPANY CHAIN: every begin, part, done, failed and expired is ONE line; SHA-256 AND SHA-512 of the line checked by the database when written.
--    Holds ids, numbers and hashes only (no name, no address, no words).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.attach_ledger265 (
  id           bigserial primary key,
  org_id       uuid not null,
  seq          bigint not null,
  upload_id    text not null,
  kind         text not null,
  idx          integer,
  size_bytes   bigint not null default 0,
  data_sha256  text,
  data_sha512  text,
  root_sha256  text,
  prev_sha256  text not null,
  prev_sha512  text not null,
  line_sha256  text not null,
  line_sha512  text not null,
  at           timestamptz not null default now(),
  constraint attach_ledger265_kind check (kind in ('begun', 'part', 'done', 'failed', 'expired')),
  constraint attach_ledger265_hash check (public.attach_hex_ok265(prev_sha256, 64) and public.attach_hex_ok265(prev_sha512, 128)
                                       and public.attach_hex_ok265(line_sha256, 64) and public.attach_hex_ok265(line_sha512, 128)
                                       and (data_sha256 is null or public.attach_hex_ok265(data_sha256, 64))
                                       and (data_sha512 is null or public.attach_hex_ok265(data_sha512, 128))
                                       and (root_sha256 is null or public.attach_hex_ok265(root_sha256, 64))),
  constraint attach_ledger265_shape check (seq >= 1 and size_bytes >= 0 and public.attach_upload_id_ok265(upload_id)
                                        and ((kind = 'part') = (idx is not null)) and ((kind = 'done') = (root_sha256 is not null))),
  constraint attach_ledger265_seq unique (org_id, seq)
);
create index if not exists attach_ledger265_upload on public.attach_ledger265 (upload_id, kind);
alter table public.attach_ledger265 enable row level security;
alter table public.attach_ledger265 force row level security;
revoke all on table public.attach_ledger265 from public, anon, authenticated;
revoke insert, update, delete, truncate on table public.attach_ledger265 from service_role;
grant select on table public.attach_ledger265 to service_role;
revoke all on sequence public.attach_ledger265_id_seq from public, anon, authenticated;
drop policy if exists attach_ledger265_deny on public.attach_ledger265;
create policy attach_ledger265_deny on public.attach_ledger265 as restrictive for all to anon, authenticated using (false) with check (false);
drop policy if exists attach_ledger265_owner on public.attach_ledger265;
create policy attach_ledger265_owner on public.attach_ledger265 for all to service_role using (true) with check (true);

create or replace function public.attach_genesis265(_org uuid, _alg text)
returns text
language sql
immutable
set search_path = pg_catalog, pg_temp
as $g$
  select case _alg
           when 'sha256' then encode(sha256(convert_to('anexo-attach-genesis|' || _org::text, 'UTF8')), 'hex')
           else encode(sha512(convert_to('anexo-attach-genesis|' || _org::text, 'UTF8')), 'hex') end;
$g$;
revoke all on function public.attach_genesis265(uuid, text) from public, anon, authenticated;

-- The canonical text of one line (the same text the verifier and the browser rebuild).
create or replace function public.attach_line_text265(_org uuid, _seq bigint, _upload text, _kind text, _idx integer, _size bigint,
                                                      _d256 text, _d512 text, _root text, _p256 text, _p512 text)
returns text
language sql
immutable
set search_path = pg_catalog, pg_temp
as $t$
  select concat_ws('|', 'anexo-attach-v1', _org::text, _seq::text, _upload, _kind, coalesce(_idx::text, '-'), _size::text,
                   coalesce(_d256, '-'), coalesce(_d512, '-'), coalesce(_root, '-'), _p256, _p512);
$t$;
revoke all on function public.attach_line_text265(uuid, bigint, text, text, integer, bigint, text, text, text, text, text) from public, anon, authenticated;

create or replace function public.attach_ledger_check265()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $c$
declare last public.attach_ledger265; t text;
begin
  if tg_op <> 'INSERT' then
    raise exception 'E265: the attachment chain is append-only' using errcode = 'P0E65';
  end if;
  select * into last from public.attach_ledger265 where org_id = new.org_id order by seq desc limit 1;
  if last.id is null then
    if new.seq <> 1 or new.prev_sha256 <> public.attach_genesis265(new.org_id, 'sha256') or new.prev_sha512 <> public.attach_genesis265(new.org_id, 'sha512') then
      raise exception 'E265: the first line of a company chain is wrong' using errcode = 'P0E65';
    end if;
  elsif new.seq <> last.seq + 1 or new.prev_sha256 <> last.line_sha256 or new.prev_sha512 <> last.line_sha512 then
    raise exception 'E265: the line does not follow the chain' using errcode = 'P0E65';
  end if;
  t := public.attach_line_text265(new.org_id, new.seq, new.upload_id, new.kind, new.idx, new.size_bytes, new.data_sha256, new.data_sha512,
                                  new.root_sha256, new.prev_sha256, new.prev_sha512);
  if new.line_sha256 <> encode(sha256(convert_to(t, 'UTF8')), 'hex') or new.line_sha512 <> encode(sha512(convert_to(t, 'UTF8')), 'hex') then
    raise exception 'E265: the line hashes are not the hashes of the line' using errcode = 'P0E65';
  end if;
  return new;
end
$c$;
revoke all on function public.attach_ledger_check265() from public, anon, authenticated;
drop trigger if exists attach_ledger_check265 on public.attach_ledger265;
create trigger attach_ledger_check265 before insert or update or delete on public.attach_ledger265
  for each row execute function public.attach_ledger_check265();
alter table public.attach_ledger265 enable always trigger attach_ledger_check265;
drop trigger if exists attach_ledger_notruncate265 on public.attach_ledger265;
create trigger attach_ledger_notruncate265 before truncate on public.attach_ledger265 for each statement execute function public.attach_notruncate265();
alter table public.attach_ledger265 enable always trigger attach_ledger_notruncate265;

-- The ONE writer of the chain (one advisory lock per company; never callable from outside, the doors call it).
create or replace function public.attach_ledger_add265(_org uuid, _upload text, _kind text, _idx integer, _size bigint,
                                                       _d256 text, _d512 text, _root text)
returns bigint
language plpgsql
security definer
set search_path = public, pg_temp
as $a$
declare last public.attach_ledger265; n bigint; p256 text; p512 text; t text; newid bigint;
begin
  perform pg_advisory_xact_lock(hashtextextended('attach_ledger265|' || _org::text, 0));
  select * into last from public.attach_ledger265 where org_id = _org order by seq desc limit 1;
  if last.id is null then
    n := 1; p256 := public.attach_genesis265(_org, 'sha256'); p512 := public.attach_genesis265(_org, 'sha512');
  else
    n := last.seq + 1; p256 := last.line_sha256; p512 := last.line_sha512;
  end if;
  t := public.attach_line_text265(_org, n, _upload, _kind, _idx, coalesce(_size, 0), _d256, _d512, _root, p256, p512);
  insert into public.attach_ledger265 (org_id, seq, upload_id, kind, idx, size_bytes, data_sha256, data_sha512, root_sha256,
                                       prev_sha256, prev_sha512, line_sha256, line_sha512)
  values (_org, n, _upload, _kind, _idx, coalesce(_size, 0), _d256, _d512, _root, p256, p512,
          encode(sha256(convert_to(t, 'UTF8')), 'hex'), encode(sha512(convert_to(t, 'UTF8')), 'hex'))
  returning id into newid;
  return n;
end
$a$;
revoke all on function public.attach_ledger_add265(uuid, text, text, integer, bigint, text, text, text) from public, anon, authenticated, service_role;

-- Verifier: walks one company chain from line 1 and rebuilds every line text and both hashes.
create or replace function public.attach_verify265(_org uuid)
returns table (ok boolean, lines bigint, bad_seq bigint, reason text)
language plpgsql
stable
set search_path = public, pg_temp
as $v$
declare r public.attach_ledger265; p256 text := public.attach_genesis265(_org, 'sha256'); p512 text := public.attach_genesis265(_org, 'sha512');
        n bigint := 0; t text;
begin
  for r in select * from public.attach_ledger265 where org_id = _org order by seq loop
    n := n + 1;
    if r.seq <> n then ok := false; lines := n; bad_seq := r.seq; reason := 'seq_gap'; return next; return; end if;
    if r.prev_sha256 <> p256 or r.prev_sha512 <> p512 then ok := false; lines := n; bad_seq := r.seq; reason := 'prev_mismatch'; return next; return; end if;
    t := public.attach_line_text265(r.org_id, r.seq, r.upload_id, r.kind, r.idx, r.size_bytes, r.data_sha256, r.data_sha512, r.root_sha256, r.prev_sha256, r.prev_sha512);
    if r.line_sha256 <> encode(sha256(convert_to(t, 'UTF8')), 'hex') then ok := false; lines := n; bad_seq := r.seq; reason := 'sha256_mismatch'; return next; return; end if;
    if r.line_sha512 <> encode(sha512(convert_to(t, 'UTF8')), 'hex') then ok := false; lines := n; bad_seq := r.seq; reason := 'sha512_mismatch'; return next; return; end if;
    p256 := r.line_sha256; p512 := r.line_sha512;
  end loop;
  ok := true; lines := n; bad_seq := null; reason := null; return next;
end
$v$;
revoke all on function public.attach_verify265(uuid) from public, anon, authenticated;
grant execute on function public.attach_verify265(uuid) to service_role;

-- The company tree: RFC 9162 root over the line SHA-256 values up to a size.
create or replace function public.attach_tree_root265(_org uuid, _size bigint)
returns text
language sql
stable
set search_path = public, pg_temp
as $r$
  select public.attach_mth265(coalesce(array(select line_sha256 from public.attach_ledger265 where org_id = _org and seq <= _size order by seq), '{}'::text[]));
$r$;
revoke all on function public.attach_tree_root265(uuid, bigint) from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. SIGNED HEADS of each company chain: size, RFC 9162 root, last SHA-512, signed by the engine (Ed25519 AND ML-DSA-65). Append-only, heads only grow.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.attach_heads265 (
  id         bigserial primary key,
  org_id     uuid not null,
  tree_size  bigint not null,
  root       text not null,
  last512    text not null,
  sig        text not null,
  at         timestamptz not null default now(),
  constraint attach_heads265_shape check (tree_size >= 1 and public.attach_hex_ok265(root, 64) and public.attach_hex_ok265(last512, 128)
                                       and public.attach_sig_shape265(sig)),
  constraint attach_heads265_once unique (org_id, tree_size)
);
alter table public.attach_heads265 enable row level security;
alter table public.attach_heads265 force row level security;
revoke all on table public.attach_heads265 from public, anon, authenticated;
revoke insert, update, delete, truncate on table public.attach_heads265 from service_role;
grant select on table public.attach_heads265 to service_role;
revoke all on sequence public.attach_heads265_id_seq from public, anon, authenticated;
drop policy if exists attach_heads265_deny on public.attach_heads265;
create policy attach_heads265_deny on public.attach_heads265 as restrictive for all to anon, authenticated using (false) with check (false);
drop policy if exists attach_heads265_owner on public.attach_heads265;
create policy attach_heads265_owner on public.attach_heads265 for all to service_role using (true) with check (true);

create or replace function public.attach_heads_wall265()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $h$
declare l public.attach_ledger265; prev bigint;
begin
  if tg_op <> 'INSERT' then
    raise exception 'E265: signed heads are append-only' using errcode = 'P0E65';
  end if;
  select * into l from public.attach_ledger265 where org_id = new.org_id and seq = new.tree_size;
  if l.id is null or l.line_sha512 <> new.last512 or public.attach_tree_root265(new.org_id, new.tree_size) <> new.root then
    raise exception 'E265: the head does not match the chain' using errcode = 'P0E65';
  end if;
  select max(tree_size) into prev from public.attach_heads265 where org_id = new.org_id;
  if prev is not null and new.tree_size <= prev then
    raise exception 'E265: a head may only grow' using errcode = 'P0E65';
  end if;
  return new;
end
$h$;
revoke all on function public.attach_heads_wall265() from public, anon, authenticated;
drop trigger if exists attach_heads_wall265 on public.attach_heads265;
create trigger attach_heads_wall265 before insert or update or delete on public.attach_heads265
  for each row execute function public.attach_heads_wall265();
alter table public.attach_heads265 enable always trigger attach_heads_wall265;
drop trigger if exists attach_heads_notruncate265 on public.attach_heads265;
create trigger attach_heads_notruncate265 before truncate on public.attach_heads265 for each statement execute function public.attach_notruncate265();
alter table public.attach_heads265 enable always trigger attach_heads_notruncate265;

-- The head text the engine signs (one place; the browser kernel rebuilds the same words).
create or replace function public.attach_head_text265(_org uuid)
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $ht$
  select case when l.seq is null then jsonb_build_object('ok', false, 'reason', 'no_chain')
    else jsonb_build_object('ok', true, 'tree_size', l.seq, 'root', public.attach_tree_root265(_org, l.seq), 'last512', l.line_sha512,
      'text', concat_ws('|', 'anexo-attach-head-v1', _org::text, l.seq::text, public.attach_tree_root265(_org, l.seq), l.line_sha512)) end
    from (select max(seq) as seq from public.attach_ledger265 where org_id = _org) m
    left join public.attach_ledger265 l on l.org_id = _org and l.seq = m.seq;
$ht$;
revoke all on function public.attach_head_text265(uuid) from public, anon, authenticated;
grant execute on function public.attach_head_text265(uuid) to service_role;

create or replace function public.attach_head_store265(p_org uuid, p_size bigint, p_root text, p_last512 text, p_sig text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $hs$
begin
  if p_org is null or p_size is null or p_size < 1 then return jsonb_build_object('ok', false, 'error', 'bad_input'); end if;
  if not public.attach_sig_shape265(p_sig) then return jsonb_build_object('ok', false, 'error', 'bad_signature_shape'); end if;
  if exists (select 1 from public.attach_heads265 where org_id = p_org and tree_size = p_size) then return jsonb_build_object('ok', true, 'action', 'same'); end if;
  begin
    insert into public.attach_heads265 (org_id, tree_size, root, last512, sig) values (p_org, p_size, p_root, p_last512, p_sig);
  exception when check_violation then
    return jsonb_build_object('ok', false, 'error', 'bad_shape');
  when sqlstate 'P0E65' then
    return jsonb_build_object('ok', false, 'error', 'refused');
  end;
  return jsonb_build_object('ok', true, 'action', 'stored');
end
$hs$;
revoke all on function public.attach_head_store265(uuid, bigint, text, text, text) from public, anon, authenticated;
grant execute on function public.attach_head_store265(uuid, bigint, text, text, text) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. WHO MAY SEND IN PARTS: the person is an active member of the company and the company's buyer holds a Business package (E238).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.attach_member265(_user uuid, _org uuid)
returns boolean
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $m$
declare yes boolean := false;
begin
  if _user is null or _org is null then return false; end if;
  if to_regclass('public.organisations') is not null then
    execute 'select exists (select 1 from public.organisations where id = $1 and owner_id = $2)' into yes using _org, _user;
    if yes then return true; end if;
  end if;
  if to_regclass('public.org_members') is not null then
    execute 'select exists (select 1 from public.org_members where org_id = $1 and user_id = $2 and coalesce(status::text, ''active'') = ''active'')'
      into yes using _org, _user;
  end if;
  return coalesce(yes, false);
end
$m$;
revoke all on function public.attach_member265(uuid, uuid) from public, anon, authenticated;

create or replace function public.attach_org_plan265(_org uuid)
returns text
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $p$
declare v text;
begin
  if to_regprocedure('public.package_seat_plan238(uuid)') is null then return null; end if;
  select lower(btrim(x.plan)) into v from public.package_seat_plan238(_org) x limit 1;
  return v;
exception when others then
  return null;
end
$p$;
revoke all on function public.attach_org_plan265(uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. THE DOORS (service role only; refusals are answers, never errors).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- Begin (idempotent: the same upload with the same numbers answers 'same'; the engine calls it with every part, the first call writes).
create or replace function public.attach_upload_begin265(p_user uuid, p_org uuid, p_upload text, p_total bigint, p_parts integer,
                                                         p_name text, p_mime text, p_road text, p_plan text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $b$
declare u public.attach_uploads265; plan text; nh text; open_n int;
begin
  if not public.attach_upload_id_ok265(p_upload) then return jsonb_build_object('ok', false, 'reason', 'bad_upload_id'); end if;
  if p_user is null or p_org is null then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  if not public.attach_member265(p_user, p_org) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  plan := coalesce(public.attach_org_plan265(p_org), lower(btrim(p_plan)));
  if not public.attach_plan_ok265(plan) then return jsonb_build_object('ok', false, 'reason', 'chunked_not_in_plan'); end if;
  if p_total is null or p_total <= public.attach_part_bytes265() then return jsonb_build_object('ok', false, 'reason', 'small_file'); end if;
  if p_total > public.attach_plan_cap265(plan) then
    return jsonb_build_object('ok', false, 'reason', 'file_too_large', 'limit_bytes', public.attach_plan_cap265(plan));
  end if;
  if p_parts is distinct from public.attach_parts_for265(p_total) then return jsonb_build_object('ok', false, 'reason', 'bad_parts'); end if;
  if p_name is null or length(p_name) not between 1 and 255 then return jsonb_build_object('ok', false, 'reason', 'bad_name'); end if;
  if not public.attach_mime_ok265(lower(coalesce(p_mime, ''))) then return jsonb_build_object('ok', false, 'reason', 'bad_mime'); end if;
  if not public.attach_road_ok265(p_road) then return jsonb_build_object('ok', false, 'reason', 'bad_road'); end if;
  nh := encode(sha256(convert_to(p_name, 'UTF8')), 'hex');
  perform pg_advisory_xact_lock(hashtextextended('attach_upload265|' || p_upload, 0));
  select * into u from public.attach_uploads265 where upload_id = p_upload;
  if u.upload_id is not null then
    if u.user_id <> p_user or u.org_id <> p_org then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
    if u.total_bytes <> p_total or u.parts <> p_parts or u.name_sha256 <> nh or u.mime <> lower(p_mime) then
      return jsonb_build_object('ok', false, 'reason', 'upload_mismatch');
    end if;
    return jsonb_build_object('ok', true, 'action', 'same', 'state', u.state);
  end if;
  select count(*) into open_n from public.attach_uploads265 where user_id = p_user and state in ('open', 'assembling') and begun_at > now() - interval '24 hours';
  if open_n >= 3 then return jsonb_build_object('ok', false, 'reason', 'too_many_uploads'); end if;
  perform set_config('anexo.e265_door', 'on', true);
  insert into public.attach_uploads265 (upload_id, org_id, user_id, plan, total_bytes, parts, name_sha256, mime, road)
  values (p_upload, p_org, p_user, plan, p_total, p_parts, nh, lower(p_mime), p_road);
  perform public.attach_ledger_add265(p_org, p_upload, 'begun', null, p_total, nh, null, null);
  perform set_config('anexo.e265_door', '', true);
  return jsonb_build_object('ok', true, 'action', 'begun', 'plan', plan, 'parts', p_parts);
end
$b$;
revoke all on function public.attach_upload_begin265(uuid, uuid, text, bigint, integer, text, text, text, text) from public, anon, authenticated;
grant execute on function public.attach_upload_begin265(uuid, uuid, text, bigint, integer, text, text, text, text) to service_role;

-- One part (idempotent: the same index with the same hashes answers 'same'; other hashes for a stored index are refused: a part never changes).
create or replace function public.attach_part_record265(p_user uuid, p_upload text, p_idx integer, p_size bigint, p_sha256 text, p_sha512 text, p_road text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $r$
declare u public.attach_uploads265; p public.attach_upload_parts265; have int;
begin
  if not public.attach_upload_id_ok265(p_upload) then return jsonb_build_object('ok', false, 'reason', 'bad_upload_id'); end if;
  if not public.attach_hex_ok265(p_sha256, 64) or not public.attach_hex_ok265(p_sha512, 128) then return jsonb_build_object('ok', false, 'reason', 'bad_hash'); end if;
  if not public.attach_road_ok265(p_road) then return jsonb_build_object('ok', false, 'reason', 'bad_road'); end if;
  perform pg_advisory_xact_lock(hashtextextended('attach_upload265|' || p_upload, 0));
  select * into u from public.attach_uploads265 where upload_id = p_upload;
  if u.upload_id is null or u.user_id is distinct from p_user then return jsonb_build_object('ok', false, 'reason', 'no_upload'); end if;
  if p_idx is null or p_idx < 0 or p_idx >= u.parts then return jsonb_build_object('ok', false, 'reason', 'bad_index'); end if;
  if p_size is distinct from public.attach_part_size265(u.total_bytes, p_idx) then return jsonb_build_object('ok', false, 'reason', 'bad_size'); end if;
  select * into p from public.attach_upload_parts265 where upload_id = p_upload and idx = p_idx;
  if p.upload_id is not null then
    if p.sha256 = p_sha256 and p.sha512 = p_sha512 then
      select count(*) into have from public.attach_upload_parts265 where upload_id = p_upload;
      return jsonb_build_object('ok', true, 'action', 'same', 'received', have, 'parts', u.parts);
    end if;
    return jsonb_build_object('ok', false, 'reason', 'part_changed');
  end if;
  if u.state <> 'open' then return jsonb_build_object('ok', false, 'reason', 'not_open'); end if;
  perform set_config('anexo.e265_door', 'on', true);
  insert into public.attach_upload_parts265 (upload_id, idx, size_bytes, sha256, sha512, road) values (p_upload, p_idx, p_size, p_sha256, p_sha512, p_road);
  perform public.attach_ledger_add265(u.org_id, p_upload, 'part', p_idx, p_size, p_sha256, p_sha512, null);
  perform set_config('anexo.e265_door', '', true);
  select count(*) into have from public.attach_upload_parts265 where upload_id = p_upload;
  return jsonb_build_object('ok', true, 'action', 'recorded', 'received', have, 'parts', u.parts);
end
$r$;
revoke all on function public.attach_part_record265(uuid, text, integer, bigint, text, text, text) from public, anon, authenticated;
grant execute on function public.attach_part_record265(uuid, text, integer, bigint, text, text, text) to service_role;

-- Assembling: the engine has every part and starts joining (one joiner: a second call answers 'same').
create or replace function public.attach_upload_assemble265(p_user uuid, p_upload text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $a$
declare u public.attach_uploads265; have int;
begin
  perform pg_advisory_xact_lock(hashtextextended('attach_upload265|' || coalesce(p_upload, ''), 0));
  select * into u from public.attach_uploads265 where upload_id = p_upload;
  if u.upload_id is null or u.user_id is distinct from p_user then return jsonb_build_object('ok', false, 'reason', 'no_upload'); end if;
  if u.state = 'assembling' then return jsonb_build_object('ok', true, 'action', 'same'); end if;
  if u.state <> 'open' then return jsonb_build_object('ok', false, 'reason', 'not_open'); end if;
  select count(*) into have from public.attach_upload_parts265 where upload_id = p_upload;
  if have <> u.parts then return jsonb_build_object('ok', false, 'reason', 'parts_missing', 'received', have, 'parts', u.parts); end if;
  perform set_config('anexo.e265_door', 'on', true);
  update public.attach_uploads265 set state = 'assembling' where upload_id = p_upload;
  perform set_config('anexo.e265_door', '', true);
  return jsonb_build_object('ok', true, 'action', 'assembling');
end
$a$;
revoke all on function public.attach_upload_assemble265(uuid, text) from public, anon, authenticated;
grant execute on function public.attach_upload_assemble265(uuid, text) to service_role;

-- Finish: the joined file's SHA-256 AND SHA-512 and the attachment row the pipeline made. The root is worked out HERE from the stored parts.
create or replace function public.attach_upload_finish265(p_user uuid, p_upload text, p_file_sha256 text, p_file_sha512 text, p_attachment uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $f$
declare u public.attach_uploads265; leaves text[]; root text; seq bigint; att_org uuid; att_sha text; att_size bigint;
begin
  if not public.attach_hex_ok265(p_file_sha256, 64) or not public.attach_hex_ok265(p_file_sha512, 128) then
    return jsonb_build_object('ok', false, 'reason', 'bad_hash');
  end if;
  perform pg_advisory_xact_lock(hashtextextended('attach_upload265|' || coalesce(p_upload, ''), 0));
  select * into u from public.attach_uploads265 where upload_id = p_upload;
  if u.upload_id is null or u.user_id is distinct from p_user then return jsonb_build_object('ok', false, 'reason', 'no_upload'); end if;
  if u.state = 'done' then
    if u.file_sha256 = p_file_sha256 and u.file_sha512 = p_file_sha512 then
      return jsonb_build_object('ok', true, 'action', 'same', 'root', u.root_sha256, 'parts', u.parts);
    end if;
    return jsonb_build_object('ok', false, 'reason', 'already_done');
  end if;
  if u.state not in ('open', 'assembling') then return jsonb_build_object('ok', false, 'reason', 'not_open'); end if;
  leaves := array(select sha256 from public.attach_upload_parts265 where upload_id = p_upload order by idx);
  if coalesce(array_length(leaves, 1), 0) <> u.parts then
    return jsonb_build_object('ok', false, 'reason', 'parts_missing', 'received', coalesce(array_length(leaves, 1), 0), 'parts', u.parts);
  end if;
  if p_attachment is not null then
    select a.org_id, a.sha256, a.size_bytes into att_org, att_sha, att_size from public.mail_attachments a where a.id = p_attachment;
    if att_org is null then
      -- the pipeline may have deduplicated into a row the attach register keeps elsewhere; nothing is claimed about it
      null;
    elsif att_org <> u.org_id or (att_sha is not null and att_sha <> p_file_sha256) or (att_size is not null and att_size <> u.total_bytes) then
      return jsonb_build_object('ok', false, 'reason', 'attachment_mismatch');
    end if;
  end if;
  root := public.attach_mth265(leaves);
  perform set_config('anexo.e265_door', 'on', true);
  if u.state = 'open' then
    update public.attach_uploads265 set state = 'assembling' where upload_id = p_upload;
  end if;
  update public.attach_uploads265
     set state = 'done', root_sha256 = root, file_sha256 = p_file_sha256, file_sha512 = p_file_sha512, attachment_id = p_attachment, finished_at = now()
   where upload_id = p_upload;
  seq := public.attach_ledger_add265(u.org_id, p_upload, 'done', null, u.total_bytes, p_file_sha256, p_file_sha512, root);
  perform set_config('anexo.e265_door', '', true);
  return jsonb_build_object('ok', true, 'action', 'done', 'root', root, 'parts', u.parts, 'seq', seq,
                            'leaves', to_jsonb(leaves), 'file_sha256', p_file_sha256, 'file_sha512', p_file_sha512);
end
$f$;
revoke all on function public.attach_upload_finish265(uuid, text, text, text, uuid) from public, anon, authenticated;
grant execute on function public.attach_upload_finish265(uuid, text, text, text, uuid) to service_role;

-- Failed (the pipeline refused: virus, plan cap, type) with a closed reason list; one line, never the words.
create or replace function public.attach_upload_fail265(p_user uuid, p_upload text, p_reason text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $x$
declare u public.attach_uploads265; why text := case when p_reason in ('virus', 'too_large', 'type_blocked', 'storage', 'mismatch', 'cancelled') then p_reason else 'other' end;
begin
  perform pg_advisory_xact_lock(hashtextextended('attach_upload265|' || coalesce(p_upload, ''), 0));
  select * into u from public.attach_uploads265 where upload_id = p_upload;
  if u.upload_id is null or u.user_id is distinct from p_user then return jsonb_build_object('ok', false, 'reason', 'no_upload'); end if;
  if u.state in ('failed', 'expired') then return jsonb_build_object('ok', true, 'action', 'same'); end if;
  if u.state = 'done' then return jsonb_build_object('ok', false, 'reason', 'already_done'); end if;
  perform set_config('anexo.e265_door', 'on', true);
  update public.attach_uploads265 set state = 'failed', finished_at = now() where upload_id = p_upload;
  perform public.attach_ledger_add265(u.org_id, p_upload, 'failed', null, 0, encode(sha256(convert_to(why, 'UTF8')), 'hex'), null, null);
  perform set_config('anexo.e265_door', '', true);
  return jsonb_build_object('ok', true, 'action', 'failed', 'why', why);
end
$x$;
revoke all on function public.attach_upload_fail265(uuid, text, text) from public, anon, authenticated;
grant execute on function public.attach_upload_fail265(uuid, text, text) to service_role;

-- Sweep: an upload left open more than 24 hours becomes 'expired' (one line each). DRY RUN by default.
create or replace function public.attach_expire_sweep265(p_apply boolean default false)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $s$
declare r public.attach_uploads265; n int := 0;
begin
  for r in select * from public.attach_uploads265 where state = 'open' and begun_at < now() - interval '24 hours' order by begun_at limit 500 loop
    n := n + 1;
    if p_apply then
      perform pg_advisory_xact_lock(hashtextextended('attach_upload265|' || r.upload_id, 0));
      perform set_config('anexo.e265_door', 'on', true);
      update public.attach_uploads265 set state = 'expired', finished_at = now() where upload_id = r.upload_id and state = 'open';
      perform public.attach_ledger_add265(r.org_id, r.upload_id, 'expired', null, 0, null, null, null);
      perform set_config('anexo.e265_door', '', true);
    end if;
  end loop;
  return jsonb_build_object('ok', true, 'dry_run', not p_apply, 'count', n);
end
$s$;
revoke all on function public.attach_expire_sweep265(boolean) from public, anon, authenticated;
grant execute on function public.attach_expire_sweep265(boolean) to service_role;

-- Receipt of ONE upload for its sender (owner re-checked; a stranger gets the same answer as a missing upload): the manifest, the inclusion proof of the
-- done line in the company tree at the newest SIGNED size, and that head. The browser kernel recomputes the file root and checks the proof and both signatures.
create or replace function public.attach_receipt265(p_user uuid, p_upload text)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $rc$
declare u public.attach_uploads265; d public.attach_ledger265; h public.attach_heads265; leaves text[]; parts jsonb;
begin
  select * into u from public.attach_uploads265 where upload_id = p_upload;
  if u.upload_id is null or u.user_id is distinct from p_user then return jsonb_build_object('ok', false, 'reason', 'no_upload'); end if;
  select coalesce(jsonb_agg(jsonb_build_object('idx', idx, 'size', size_bytes, 'sha256', sha256, 'sha512', sha512, 'road', road) order by idx), '[]'::jsonb)
    into parts from public.attach_upload_parts265 where upload_id = p_upload;
  select * into d from public.attach_ledger265 where upload_id = p_upload and kind = 'done';
  select * into h from public.attach_heads265 where org_id = u.org_id and d.seq is not null and tree_size >= d.seq order by tree_size desc limit 1;
  if d.id is not null and h.id is not null then
    leaves := array(select line_sha256 from public.attach_ledger265 where org_id = u.org_id and seq <= h.tree_size order by seq);
  end if;
  return jsonb_build_object(
    'ok', true, 'upload', p_upload, 'state', u.state, 'total_bytes', u.total_bytes, 'parts', u.parts, 'mime', u.mime, 'road', u.road,
    'root', u.root_sha256, 'file_sha256', u.file_sha256, 'file_sha512', u.file_sha512, 'part_list', parts,
    'line', case when d.id is null then null else jsonb_build_object('seq', d.seq, 'text',
      public.attach_line_text265(d.org_id, d.seq, d.upload_id, d.kind, d.idx, d.size_bytes, d.data_sha256, d.data_sha512, d.root_sha256, d.prev_sha256, d.prev_sha512),
      'sha256', d.line_sha256, 'sha512', d.line_sha512) end,
    'proof', case when leaves is null then null else to_jsonb(public.attach_path265(leaves, (d.seq - 1)::int)) end,
    'head', case when h.id is null then null else jsonb_build_object('tree_size', h.tree_size, 'root', h.root, 'last512', h.last512, 'sig', h.sig,
      'text', concat_ws('|', 'anexo-attach-head-v1', h.org_id::text, h.tree_size::text, h.root, h.last512)) end);
end
$rc$;
revoke all on function public.attach_receipt265(uuid, text) from public, anon, authenticated;
grant execute on function public.attach_receipt265(uuid, text) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. CENSUS, COUNTS, PARITY, SELF-AUDIT
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- Drift census (must be EMPTY): walls, forced row level security, client rights, a done upload whose root is not the root of its parts, a done upload
-- without its done line, a part without its part line, a broken chain, an open upload older than two days (the sweep has not run).
create or replace function public.attach_drift265()
returns table (issue text, detail text)
language sql
stable
set search_path = public, pg_temp
as $d$
  select 'wall_not_always', t.n
    from (values ('attach_uploads_wall265'), ('attach_parts_wall265'), ('attach_ledger_check265'), ('attach_heads_wall265'),
                 ('attach_uploads_notruncate265'), ('attach_parts_notruncate265'), ('attach_ledger_notruncate265'), ('attach_heads_notruncate265')) t(n)
   where not exists (select 1 from pg_trigger where tgname = t.n and tgenabled = 'A')
  union all
  select 'rls_not_forced', c.relname from pg_class c
   where c.oid in ('public.attach_uploads265'::regclass, 'public.attach_upload_parts265'::regclass, 'public.attach_ledger265'::regclass, 'public.attach_heads265'::regclass)
     and not c.relforcerowsecurity
  union all
  select 'client_right', t.n || ':' || r.rolname || ':' || p.pr
    from (values ('public.attach_uploads265'), ('public.attach_upload_parts265'), ('public.attach_ledger265'), ('public.attach_heads265')) t(n)
    cross join (values ('SELECT'), ('INSERT'), ('UPDATE'), ('DELETE'), ('TRUNCATE')) p(pr)
    join pg_roles r on r.rolname in ('anon', 'authenticated')
   where has_table_privilege(r.oid, t.n::regclass, p.pr)
  union all
  select 'writer_open', t.n || ':' || p.pr
    from (values ('public.attach_uploads265'), ('public.attach_upload_parts265'), ('public.attach_ledger265'), ('public.attach_heads265')) t(n)
    cross join (values ('INSERT'), ('UPDATE'), ('DELETE'), ('TRUNCATE')) p(pr)
    join pg_roles r on r.rolname = 'service_role'
   where has_table_privilege(r.oid, t.n::regclass, p.pr)
  union all
  select 'root_mismatch', u.upload_id from public.attach_uploads265 u
   where u.state = 'done' and u.root_sha256 <> public.attach_mth265(array(select sha256 from public.attach_upload_parts265 p where p.upload_id = u.upload_id order by idx))
  union all
  select 'done_without_line', u.upload_id from public.attach_uploads265 u
   where u.state = 'done' and not exists (select 1 from public.attach_ledger265 l where l.upload_id = u.upload_id and l.kind = 'done' and l.root_sha256 = u.root_sha256)
  union all
  select 'part_without_line', p.upload_id || ':' || p.idx from public.attach_upload_parts265 p
   where not exists (select 1 from public.attach_ledger265 l where l.upload_id = p.upload_id and l.kind = 'part' and l.idx = p.idx and l.data_sha256 = p.sha256 and l.data_sha512 = p.sha512)
  union all
  select 'chain_broken', o.org_id::text from (select distinct org_id from public.attach_ledger265) o, lateral public.attach_verify265(o.org_id) v where not v.ok
  union all
  select 'open_over_48h', count(*)::text from public.attach_uploads265 where state = 'open' and begun_at < now() - interval '48 hours' having count(*) > 0;
$d$;
revoke all on function public.attach_drift265() from public, anon, authenticated;
grant execute on function public.attach_drift265() to service_role;

-- Numbers only, for the Hub (never a name, address, company or file).
create or replace function public.attach_counts265()
returns table (uploads_30d bigint, done_30d bigint, failed_30d bigint, expired_30d bigint, bytes_done_30d bigint, parts_30d bigint,
               over_webtransport_30d bigint, over_http3_30d bigint, companies bigint, signed_heads bigint)
language sql
stable
set search_path = public, pg_temp
as $k$
  select (select count(*) from public.attach_uploads265 where begun_at > now() - interval '30 days'),
         (select count(*) from public.attach_uploads265 where state = 'done' and begun_at > now() - interval '30 days'),
         (select count(*) from public.attach_uploads265 where state = 'failed' and begun_at > now() - interval '30 days'),
         (select count(*) from public.attach_uploads265 where state = 'expired' and begun_at > now() - interval '30 days'),
         (select coalesce(sum(total_bytes), 0)::bigint from public.attach_uploads265 where state = 'done' and begun_at > now() - interval '30 days'),
         (select count(*) from public.attach_upload_parts265 where at > now() - interval '30 days'),
         (select count(*) from public.attach_upload_parts265 where road = 'webtransport' and at > now() - interval '30 days'),
         (select count(*) from public.attach_upload_parts265 where road = 'http3' and at > now() - interval '30 days'),
         (select count(distinct org_id) from public.attach_uploads265),
         (select count(*) from public.attach_heads265);
$k$;
revoke all on function public.attach_counts265() from public, anon, authenticated;
grant execute on function public.attach_counts265() to service_role;

-- Parity: E265 never writes mail_attachments, and only Business packages ever begin an upload (Basic and Pro keep the single upload).
create or replace function public.attach_parity265()
returns boolean
language sql
stable
set search_path = public, pg_temp
as $pa$
  select not exists (select 1 from public.attach_uploads265 where not public.attach_plan_ok265(plan))
     and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.mail_attachments'::regclass and t.tgname like '%265%');
$pa$;
revoke all on function public.attach_parity265() from public, anon, authenticated;

create or replace function public.attach_audit265()
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $au$
  select jsonb_build_object(
    'merkle_property', public.attach_merkle_property265(),
    'drift_empty', not exists (select 1 from public.attach_drift265()),
    'parity', public.attach_parity265(),
    'chains_ok', coalesce((select bool_and(v.ok) from (select distinct org_id from public.attach_ledger265) o, lateral public.attach_verify265(o.org_id) v), true),
    'forced_rls', (select bool_and(relforcerowsecurity) from pg_class where oid in ('public.attach_uploads265'::regclass, 'public.attach_upload_parts265'::regclass,
                                                                                  'public.attach_ledger265'::regclass, 'public.attach_heads265'::regclass)),
    'walls_always', (select count(*) = 8 from pg_trigger where tgname like 'attach\_%265' and tgenabled = 'A'),
    'plans', jsonb_build_object('basic', public.attach_plan_ok265('basic'), 'pro', public.attach_plan_ok265('pro'),
                                'business', public.attach_plan_ok265('business'), 'business_max', public.attach_plan_ok265('business_max')));
$au$;
revoke all on function public.attach_audit265() from public, anon, authenticated;
grant execute on function public.attach_audit265() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. DDL GUARD: the walls, the rules and the doors may not be dropped, switched off or opened to clients; this file repairs them through its install switch.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.attach_ddl265()
returns event_trigger
language plpgsql
set search_path = public, pg_temp
as $g$
declare r record;
begin
  if coalesce(current_setting('anexo.e265_install', true), '') = 'on' then
    return;
  end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity like 'public.attach\_%265%' or r.object_identity like '%attach\_%wall265%' or r.object_identity like '%attach\_%notruncate265%'
         or r.object_identity like '%attach_ledger_check265%' then
        raise exception 'E265 guard: % may not be dropped', r.object_identity using errcode = 'P0E65';
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.attach_ledger265') is not null
     and exists (select 1 from public.attach_drift265() d where d.issue in ('wall_not_always', 'rls_not_forced', 'client_right', 'writer_open')) then
    raise exception 'E265 guard: the attachment manifest must keep its walls, forced row level security and no client right' using errcode = 'P0E65';
  end if;
  if not public.attach_plan_ok265('business_max') or public.attach_plan_ok265('basic') or public.attach_plan_ok265('pro') then
    raise exception 'E265 guard: the package rule may not change (Business and above only)' using errcode = 'P0E65';
  end if;
  if not public.attach_merkle_property265() then
    raise exception 'E265 guard: the Merkle functions were changed' using errcode = 'P0E65';
  end if;
end
$g$;
revoke all on function public.attach_ddl265() from public, anon, authenticated;

do $ev$
begin
  perform set_config('anexo.e265_install', 'on', true);
  begin
    drop event trigger if exists attach_ddl265;
    drop event trigger if exists attach_ddl265_drop;
    create event trigger attach_ddl265 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE FUNCTION', 'DROP TRIGGER', 'GRANT', 'CREATE POLICY', 'DROP POLICY') execute function public.attach_ddl265();
    create event trigger attach_ddl265_drop on sql_drop execute function public.attach_ddl265();
  exception when insufficient_privilege then
    raise notice 'E265: the database owner may not create event triggers here; the ENABLE ALWAYS walls still stand';
  end;
end
$ev$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10b. E264 AND E265 JOINED (his 23 Dec 2026 03:31 words: "SQL E264 AUR E265 APAS MAIN CONNECT KERO DONO JOD KE PADA JAYE ... REFRENCE DALO E 265 KE
--      ANDAR"). One mail of a Business company has two proofs: its formatted words (E264 mail_html_ledger264, SHA-256 AND SHA-512 per company) and its big
--      files (E265 attach_ledger265, SHA-256 AND SHA-512 per company, RFC 9162 root per file). These functions read BOTH chains together, so one broken chain
--      can never hide behind a healthy one: a company is "whole" only when both of its chains verify. E264 is required; this file stops with a plain line
--      when E264 is missing (sql-run runs E264 first, by number). Nothing of E264 is changed here; its functions are only called.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
do $need$
begin
  if to_regprocedure('public.mail_html_verify264(uuid)') is null or to_regprocedure('public.mail_html_audit264()') is null then
    raise exception 'E265 needs E264 first (mail_html_verify264 and mail_html_audit264 are missing); run the SQL line again, it runs E264 before E265';
  end if;
end
$need$;

create or replace function public.attach_mail_census265()
returns table (org_id uuid, attach_ok boolean, attach_lines bigint, html_ok boolean, html_lines bigint, whole boolean, broken text)
language sql
stable
set search_path = public, pg_temp
as $c$
  with o as (select distinct l.org_id from public.attach_ledger265 l
             union select distinct h.org_id from public.mail_html_ledger264 h)
  select o.org_id,
         coalesce(a.ok, true), coalesce(a.lines, 0),
         coalesce(m.ok, true), coalesce(m.lines, 0),
         coalesce(a.ok, true) and coalesce(m.ok, true),
         case when not coalesce(a.ok, true) and not coalesce(m.ok, true) then 'both chains'
              when not coalesce(a.ok, true) then 'attachment chain (E265): ' || coalesce(a.reason, '')
              when not coalesce(m.ok, true) then 'formatted mail chain (E264): ' || coalesce(m.reason, '')
              else null end
    from o
    left join lateral (select v.ok, v.lines, v.reason from public.attach_verify265(o.org_id) v
                        where exists (select 1 from public.attach_ledger265 x where x.org_id = o.org_id)) a on true
    left join lateral (select v.ok, v.lines, v.reason from public.mail_html_verify264(o.org_id) v
                        where exists (select 1 from public.mail_html_ledger264 x where x.org_id = o.org_id)) m on true;
$c$;
revoke all on function public.attach_mail_census265() from public, anon, authenticated;
grant execute on function public.attach_mail_census265() to service_role;

-- only the companies where one of the two chains is broken (must be EMPTY)
create or replace function public.attach_mail_drift265()
returns table (org_id uuid, broken text)
language sql
stable
set search_path = public, pg_temp
as $d$
  select c.org_id, c.broken from public.attach_mail_census265() c where not c.whole;
$d$;
revoke all on function public.attach_mail_drift265() from public, anon, authenticated;
grant execute on function public.attach_mail_drift265() to service_role;

-- one self-audit over both files: E264 audit, E265 audit, the joined census, and the two DDL guards armed
create or replace function public.attach_mail_audit265()
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $au$
declare a264 jsonb := public.mail_html_audit264(); a265 jsonb := public.attach_audit265(); ok264 boolean; ok265 boolean;
begin
  select coalesce(bool_and(v::text = 'true'), false) into ok264 from jsonb_each(a264) e(k, v) where jsonb_typeof(v) = 'boolean';
  select coalesce(bool_and(v::text = 'true'), false) into ok265 from jsonb_each(a265) e(k, v) where jsonb_typeof(v) = 'boolean';
  return jsonb_build_object(
    'e264', a264, 'e265', a265, 'e264_ok', ok264, 'e265_ok', ok265,
    'joined_drift_empty', not exists (select 1 from public.attach_mail_drift265()),
    'guards_armed', (select count(*) = 2 from pg_event_trigger where evtname in ('mail_html_ddl264', 'attach_ddl265') and evtenabled <> 'D'),
    'all_ok', ok264 and ok265 and not exists (select 1 from public.attach_mail_drift265())
              and (select count(*) = 2 from pg_event_trigger where evtname in ('mail_html_ddl264', 'attach_ddl265') and evtenabled <> 'D'));
end
$au$;
revoke all on function public.attach_mail_audit265() from public, anon, authenticated;
grant execute on function public.attach_mail_audit265() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. SELFTEST: facts asserted, refusals proven, every write rolled back (SQLSTATE P0E99).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e265_ok(_c boolean, _what text) returns void language plpgsql as $o$
begin
  if not coalesce(_c, false) then raise exception 'E265 selftest failed: %', _what; end if;
end
$o$;

do $t$
declare r jsonb; u uuid := gen_random_uuid(); o uuid := gen_random_uuid(); s uuid := gen_random_uuid(); up text := md5('e265-selftest-' || clock_timestamp()::text);
        tot bigint := 8388608 * 2 + 1000; p0 bytea; h0 text; h0b text; h1 text; h1b text; h2 text; h2b text; root text; v record; seeded boolean := false;
begin
  -- part 1: pure rules (no table touched)
  perform pg_temp.e265_ok(public.attach_merkle_property265(), 'RFC 9162 inclusion proofs of 1 to 24 leaves');
  perform pg_temp.e265_ok(public.attach_plan_ok265('business') and public.attach_plan_ok265('business_pro') and public.attach_plan_ok265('business_premium')
                          and public.attach_plan_ok265('business_max'), 'the four Business packages send in parts');
  perform pg_temp.e265_ok(not public.attach_plan_ok265('basic') and not public.attach_plan_ok265('pro') and not public.attach_plan_ok265(null), 'Basic and Pro keep the single upload');
  perform pg_temp.e265_ok(public.attach_parts_for265(tot) = 3 and public.attach_part_size265(tot, 2) = 1000 and public.attach_part_size265(tot, 0) = 8388608
                          and public.attach_part_size265(tot, 3) = -1, 'parts and their sizes');
  perform pg_temp.e265_ok(public.attach_plan_cap265('business_max') = 262144000 and public.attach_plan_cap265('basic') = 0, 'plan caps');
  perform pg_temp.e265_ok(public.attach_road_ok265('webtransport') and public.attach_road_ok265('http3') and public.attach_road_ok265('moq')
                          and not public.attach_road_ok265('websocket'), 'roads (WebSocket refused)');
  perform pg_temp.e265_ok(public.attach_state_next_ok265('open', 'assembling') and not public.attach_state_next_ok265('done', 'open')
                          and not public.attach_state_next_ok265('failed', 'done'), 'state moves only forward');
  perform pg_temp.e265_ok(public.attach_sig_shape265('v1.0123456789abcdef.1797000000.' || repeat('a', 86) || '.' || repeat('b', 4412))
                          and not public.attach_sig_shape265('v1.x.1.a.b'), 'head signature shape');
  if to_regprocedure('public.calendar_record_mth249(text[])') is not null then
    perform pg_temp.e265_ok(public.attach_mth265(array[md5('a') || md5('b'), md5('c') || md5('d'), md5('e') || md5('f')])
                            = public.calendar_record_mth249(array[md5('a') || md5('b'), md5('c') || md5('d'), md5('e') || md5('f')]), 'MTH equal to E249');
  end if;

  -- part 2: the doors on a made-up company (rolled back at the end)
  begin
    perform set_config('anexo.e265_selftest_plan', 'business_max', true);
    -- the live organisations keep a foreign key to auth.users, so the two selftest people are made there first (the E244 / E251 way, rolled back)
    if to_regclass('auth.users') is not null then
      begin
        insert into auth.users (id, email) values (u, 'selftest.e265@example.invalid'), (s, 'stranger.e265@example.invalid');
      exception when others then
        raise notice 'E265 selftest: auth.users refused a made-up person (%)', sqlstate;
      end;
    end if;
    begin
      if to_regclass('public.organisations') is not null then
        if exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'organisations' and column_name = 'slug') then
          execute 'insert into public.organisations (id, owner_id, name, slug) values ($1, $2, $3, $3)' using o, u, 'e265-selftest-' || left(up, 12);
        elsif exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'organisations' and column_name = 'name') then
          execute 'insert into public.organisations (id, owner_id, name) values ($1, $2, $3)' using o, u, 'e265-selftest-' || left(up, 12);
        else
          execute 'insert into public.organisations (id, owner_id) values ($1, $2)' using o, u;
        end if;
        seeded := true;
      end if;
    exception when others then
      raise notice 'E265 selftest part 2: the live organisations table refused a made-up company (%), the door checks run on the member fallback', sqlstate;
    end;
    if not seeded and to_regclass('public.org_members') is not null then
      begin
        execute 'insert into public.org_members (org_id, user_id) values ($1, $2)' using o, u;
        seeded := true;
      exception when others then
        raise notice 'E265 selftest part 2: member row refused (%), the door data checks are skipped', sqlstate;
      end;
    end if;
    if seeded then
      -- refusals
      r := public.attach_upload_begin265(u, o, 'XYZ', tot, 3, 'a.pdf', 'application/pdf', 'webtransport', 'business_max');
      perform pg_temp.e265_ok(r->>'reason' = 'bad_upload_id', 'REFUSAL: a bad upload id');
      r := public.attach_upload_begin265(s, o, up, tot, 3, 'a.pdf', 'application/pdf', 'webtransport', 'business_max');
      perform pg_temp.e265_ok(r->>'reason' = 'not_allowed', 'REFUSAL: a stranger may not begin');
      if public.attach_org_plan265(o) is null then
        r := public.attach_upload_begin265(u, o, up, tot, 3, 'a.pdf', 'application/pdf', 'webtransport', 'pro');
        perform pg_temp.e265_ok(r->>'reason' = 'chunked_not_in_plan', 'REFUSAL: Pro does not send in parts');
        r := public.attach_upload_begin265(u, o, up, 300000000, 36, 'a.pdf', 'application/pdf', 'webtransport', 'business_max');
        perform pg_temp.e265_ok(r->>'reason' = 'file_too_large', 'REFUSAL: above the Max cap');
        r := public.attach_upload_begin265(u, o, up, tot, 4, 'a.pdf', 'application/pdf', 'webtransport', 'business_max');
        perform pg_temp.e265_ok(r->>'reason' = 'bad_parts', 'REFUSAL: the wrong number of parts');
        r := public.attach_upload_begin265(u, o, up, tot, 3, 'a.pdf', 'text/x; y', 'webtransport', 'business_max');
        perform pg_temp.e265_ok(r->>'reason' = 'bad_mime', 'REFUSAL: a MIME type with parameters');
        r := public.attach_upload_begin265(u, o, up, tot, 3, 'a.pdf', 'application/pdf', 'websocket', 'business_max');
        perform pg_temp.e265_ok(r->>'reason' = 'bad_road', 'REFUSAL: WebSocket is not a road');
        -- the good path
        r := public.attach_upload_begin265(u, o, up, tot, 3, 'a.pdf', 'application/pdf', 'webtransport', 'business_max');
        perform pg_temp.e265_ok(r->>'action' = 'begun', 'a Max upload begins');
        perform pg_temp.e265_ok((public.attach_upload_begin265(u, o, up, tot, 3, 'a.pdf', 'application/pdf', 'webtransport', 'business_max'))->>'action' = 'same', 'begin is idempotent');
        perform pg_temp.e265_ok((public.attach_upload_begin265(u, o, up, tot, 3, 'b.pdf', 'application/pdf', 'webtransport', 'business_max'))->>'reason' = 'upload_mismatch', 'REFUSAL: another file under the same id');
        perform pg_temp.e265_ok(not exists (select 1 from public.attach_uploads265 where upload_id = up and name_sha256 !~ '^[0-9a-f]{64}$')
                                and not exists (select 1 from public.attach_ledger265 where upload_id = up and line_sha256 like '%pdf%'), 'the file name is never stored');
        h0 := encode(sha256(convert_to('p0', 'UTF8')), 'hex'); h0b := encode(sha512(convert_to('p0', 'UTF8')), 'hex');
        h1 := encode(sha256(convert_to('p1', 'UTF8')), 'hex'); h1b := encode(sha512(convert_to('p1', 'UTF8')), 'hex');
        h2 := encode(sha256(convert_to('p2', 'UTF8')), 'hex'); h2b := encode(sha512(convert_to('p2', 'UTF8')), 'hex');
        r := public.attach_part_record265(u, up, 0, 8388608, h0, h0b, 'webtransport');
        perform pg_temp.e265_ok(r->>'action' = 'recorded' and (r->>'received')::int = 1, 'part 0 recorded');
        perform pg_temp.e265_ok((public.attach_part_record265(u, up, 0, 8388608, h0, h0b, 'http3'))->>'action' = 'same', 'the same part again is the same');
        perform pg_temp.e265_ok((public.attach_part_record265(u, up, 0, 8388608, h1, h1b, 'webtransport'))->>'reason' = 'part_changed', 'REFUSAL: a stored part never changes');
        perform pg_temp.e265_ok((public.attach_part_record265(u, up, 2, 999, h2, h2b, 'webtransport'))->>'reason' = 'bad_size', 'REFUSAL: the last part has the wrong size');
        perform pg_temp.e265_ok((public.attach_part_record265(s, up, 1, 8388608, h1, h1b, 'webtransport'))->>'reason' = 'no_upload', 'REFUSAL: a stranger may not add a part');
        perform pg_temp.e265_ok((public.attach_part_record265(u, up, 1, 8388608, h1, 'ab', 'webtransport'))->>'reason' = 'bad_hash', 'REFUSAL: a short SHA-512');
        perform pg_temp.e265_ok((public.attach_upload_finish265(u, up, h0, h0b, null))->>'reason' = 'parts_missing', 'REFUSAL: finish before every part');
        perform pg_temp.e265_ok((public.attach_part_record265(u, up, 1, 8388608, h1, h1b, 'http3'))->>'action' = 'recorded', 'part 1 recorded over HTTP/3');
        perform pg_temp.e265_ok((public.attach_part_record265(u, up, 2, 1000, h2, h2b, 'webtransport'))->>'action' = 'recorded', 'part 2 recorded');
        perform pg_temp.e265_ok((public.attach_upload_assemble265(u, up))->>'action' = 'assembling', 'assembling');
        perform pg_temp.e265_ok((public.attach_part_record265(u, up, 1, 8388608, h1, h1b, 'webtransport'))->>'action' = 'same', 'a repeat while assembling is still the same');
        r := public.attach_upload_finish265(u, up, encode(sha256(convert_to('file', 'UTF8')), 'hex'), encode(sha512(convert_to('file', 'UTF8')), 'hex'), null);
        root := public.attach_mth265(array[h0, h1, h2]);
        perform pg_temp.e265_ok(r->>'action' = 'done' and r->>'root' = root, 'done: the root is the RFC 9162 root of the three part SHA-256 values');
        perform pg_temp.e265_ok((public.attach_upload_finish265(u, up, encode(sha256(convert_to('file', 'UTF8')), 'hex'), encode(sha512(convert_to('file', 'UTF8')), 'hex'), null))->>'action' = 'same', 'finish is idempotent');
        perform pg_temp.e265_ok((public.attach_upload_finish265(u, up, h0, h0b, null))->>'reason' = 'already_done', 'REFUSAL: another file after done');
        perform pg_temp.e265_ok((public.attach_upload_fail265(u, up, 'virus'))->>'reason' = 'already_done', 'REFUSAL: a done upload does not fail later');
        select * into v from public.attach_verify265(o);
        perform pg_temp.e265_ok(v.ok and v.lines = 5, 'the company chain verifies with SHA-256 AND SHA-512 (begun, 3 parts, done)');
        perform pg_temp.e265_ok(not exists (select 1 from public.attach_drift265() d where d.issue in ('root_mismatch', 'done_without_line', 'part_without_line', 'chain_broken')), 'no data drift');
        -- signed head: a wrong root is refused, the real one is kept, it may only grow
        r := public.attach_head_text265(o);
        perform pg_temp.e265_ok((r->>'tree_size')::int = 5 and r->>'root' = public.attach_tree_root265(o, 5), 'head text');
        perform pg_temp.e265_ok((public.attach_head_store265(o, 5, h0, r->>'last512', 'v1.0123456789abcdef.1797000000.' || repeat('a', 86) || '.' || repeat('b', 4412)))->>'error' = 'refused', 'REFUSAL: a head with a wrong root');
        perform pg_temp.e265_ok((public.attach_head_store265(o, 5, r->>'root', r->>'last512', 'v1.x'))->>'error' = 'bad_signature_shape', 'REFUSAL: a signature out of shape');
        perform pg_temp.e265_ok((public.attach_head_store265(o, 5, r->>'root', r->>'last512', 'v1.0123456789abcdef.1797000000.' || repeat('a', 86) || '.' || repeat('b', 4412)))->>'action' = 'stored', 'a real head is kept');
        -- receipt: the proof of the done line verifies against the signed root
        r := public.attach_receipt265(u, up);
        perform pg_temp.e265_ok(r->>'root' = root and jsonb_array_length(r->'part_list') = 3, 'receipt manifest');
        perform pg_temp.e265_ok(public.attach_incl_ok265(r->'line'->>'sha256', ((r->'line'->>'seq')::bigint - 1), (r->'head'->>'tree_size')::bigint, r->'head'->>'root',
                                array(select jsonb_array_elements_text(r->'proof'))), 'the done line is inside the signed tree (RFC 9162 inclusion proof)');
        perform pg_temp.e265_ok((public.attach_receipt265(s, up))->>'reason' = 'no_upload', 'REFUSAL: a stranger gets no receipt');
        -- walls
        begin
          update public.attach_upload_parts265 set sha256 = h1 where upload_id = up and idx = 0;
          raise exception 'no refusal';
        exception when sqlstate 'P0E65' then null;
        end;
        begin
          update public.attach_ledger265 set kind = 'failed' where upload_id = up and kind = 'done';
          raise exception 'no refusal';
        exception when sqlstate 'P0E65' then null;
        end;
        begin
          update public.attach_uploads265 set root_sha256 = h0 where upload_id = up;
          raise exception 'no refusal';
        exception when sqlstate 'P0E65' then null;
        end;
        begin
          insert into public.attach_uploads265 (upload_id, org_id, user_id, plan, total_bytes, parts, name_sha256, mime, road)
          values (md5('x'), o, u, 'business_max', tot, 3, h0, 'application/pdf', 'http3');
          raise exception 'no refusal';
        exception when sqlstate 'P0E65' then null;
        end;
        begin
          delete from public.attach_uploads265 where upload_id = up;
          raise exception 'no refusal';
        exception when sqlstate 'P0E65' then null;
        end;
        perform pg_temp.e265_ok(true, 'walls: a part, a line, a root and a direct row are refused');
        -- the sweep is a dry run by default
        perform pg_temp.e265_ok((public.attach_expire_sweep265())->>'dry_run' = 'true', 'the sweep is a dry run by default');
      else
        raise notice 'E265 selftest part 2: this company already has a package (E238), the made-up plan checks are skipped';
      end if;
    end if;
    raise exception using errcode = 'P0E99', message = 'rollback part 2';
  exception when sqlstate 'P0E99' then null;
  end;
  -- part 3: E264 and E265 joined (section 10b)
  perform pg_temp.e265_ok(to_regprocedure('public.mail_html_verify264(uuid)') is not null, 'joined: E264 is present');
  perform pg_temp.e265_ok(not exists (select 1 from public.attach_mail_drift265()), 'joined: no company has a broken chain in E264 or E265');
  perform pg_temp.e265_ok((public.attach_mail_audit265()) ? 'e264' and (public.attach_mail_audit265()) ? 'e265', 'joined: one audit reads both files');
  perform pg_temp.e265_ok(not has_function_privilege('authenticated', 'public.attach_mail_census265()', 'EXECUTE')
                          and not has_function_privilege('anon', 'public.attach_mail_audit265()', 'EXECUTE'), 'joined: no client may read the joined census or audit');
  raise notice 'E265 selftest passed';
end
$t$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
-- 12. INSTALL LINE on the E225 system ledger (SHA-256 AND SHA-512 of the rules, the walls and the doors).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
do $l$
declare b text := pg_get_functiondef('public.attach_plan_ok265(text)'::regprocedure) || pg_get_functiondef('public.attach_mth265(text[])'::regprocedure)
               || pg_get_functiondef('public.attach_parts_wall265()'::regprocedure) || pg_get_functiondef('public.attach_ledger_check265()'::regprocedure)
               || pg_get_functiondef('public.attach_upload_finish265(uuid,text,text,text,uuid)'::regprocedure);
begin
  if to_regprocedure('public.org_ledger_append225(text,jsonb)') is not null then
    perform public.org_ledger_append225('sql.install', jsonb_build_object('file', 'E265_attach_parts_manifest_merkle.sql',
      'sha256', encode(sha256(convert_to(b, 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(b, 'UTF8')), 'hex')));
  else
    raise notice 'E265: org_ledger_append225 is not here; install line skipped';
  end if;
end
$l$;

select set_config('anexo.e265_install', '', false);
