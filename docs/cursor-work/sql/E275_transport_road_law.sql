
-- E275 TRANSPORT ROAD LAW (awam, 24 Dec 2026), his word written into the database
--   His words 24 Dec 2026 19:26 PKT: "MERI WEBSITE BUILTIIN WASM KERNEL HAI JIS MAIN HASH RUST TOKIO WEBTRANSPORT CHALTA HAI PURI WEB SITE WEBTRANSPORT PE HAI
--   SIRF LANDING PAGES NAHI HAI. FOOTER KI TECHNOLOGY KE BASED PE."
--   His words 24 Dec 2026 20:08 PKT: "SQL YEH BANAO KE WEBTRANSPORT PRIMARY HAI FALLBACK HTTPS3 HAI JAHAN PE YANI IN COUNTRIES MAIN BLOCK HAI YEH DONO WAHA PE HTTP2
--   AYE LEKIN HIGH SECUIRTY SAATH HAMESHA HAMESHA SAATH RAHY GI. SIRF BLOCK COUNTRIES MAIN AYE GA HTTP2." and "FOOTER KI TECHNOLOGY BHI ADD KERO".
--   His words 24 Dec 2026 20:02 PKT: "FOOTER PE YEH NAHI AYE GA" (the HTTP/2 fallback is never written on the footer, the pricing page or a screen).
-- WHAT IT DOES
--   1) the ROADS of the awam site as walled data (transport_roads275): 1 WebTransport (primary, the signed-in site), 2 HTTP/3 (fallback when WebTransport is missing),
--      3 HTTP/2 over TCP ONLY when UDP is blocked (both 1 and 2 fail: some countries and strict office networks); every allowed road carries the SAME security:
--      TLS 1.3, AES-256-GCM only, X25519MLKEM768 offered first, the Rust WASM kernel checking every signed answer (Ed25519 AND ML-DSA-65); forbidden for ever:
--      WebSocket, plain HTTP, TLS 1.2 or older, AES-128 only, the Bun direct road for new work, HTTP/1.1 for new work (his word: only HTTP/2);
--   2) the SURFACES (transport_surfaces275): the signed-in app, the landing pages (HTTP/3 first) and the Desk (HTTP/3 only, his 21 Nov 2026 law, never mixed);
--   3) the FOOTER TECHNOLOGY as data (transport_footer275): every line of the site footer, word for word, with what road it applies to, and its SHA-256 AND SHA-512;
--   4) ONE pure decision transport_decide275(surface, signals): which road, or a refusal when the security is below the law; a property proof over every case;
--   5) ONE door per change (dry run first, refusals as data, an advisory lock), a SHA-256 AND SHA-512 chained ledger (transport_events275) and a line on the E225
--      system ledger; ENABLE ALWAYS walls, forced row level security with RESTRICTIVE deny, a drift census against his word, a self-audit, a DDL guard, a selftest.
-- THE FUTURE (his question: "KAL KO LATEST TECHNOLOGY AYE TOH ... IS KA BHI SQL NUMBER"): this file is never edited after it is installed. A new technology comes
--   as a NEW E-file (E276 or the next free number) that calls transport_road_add275 (a new road row) or transport_road_retire275 (an old road is retired, never
--   deleted); every change is a ledger line; the security columns can not be lowered by any door.
-- RULE 52: S = the engine doors are unchanged and stay signed (Ed25519 AND ML-DSA-65, HMAC, SHA-256 + SHA-512 seal); M = not applicable; L = this file.
-- E-SERIES-READ: E274 (walled matrix with a CHECK constraint, ENABLE ALWAYS wall, DDL guard, selftest with refusals, install line), E273 (one door with dry run,
--   the second witness his_word function, the property proof, drift census and self-audit), E225 (org_ledger_append225, the SHA-256 AND SHA-512 system ledger),
--   E266 (event trigger guard of a walled table), E269 (rights pass after the last function, Windows line ends), E222 (RESTRICTIVE deny for client roles).
-- SCHEMA-FIRST: new tables only (transport_roads275, transport_surfaces275, transport_footer275, transport_events275); reads org_system_ledger225 (seq, kind, payload).
-- ADVANCE-RESEARCH: [P6 transport] OONI HTTP/3 measurements (Iran filters UDP while HTTPS over TCP still works); USENIX Security 2025 (the Great Firewall blocks
--   QUIC by SNI since 7 Apr 2024); APNIC QUIC progress report 2025 (China about 15 percent of users reach QUIC; Iran and Morocco about 40); Lantern corpus (Russia
--   dropped international QUIC from Feb 2022). So UDP-blocked networks exist and the only road left there is TCP: HTTP/2 over TLS 1.3 AES-256.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E275.sql
-- IDEMPOTENT: run twice changes nothing; a second run writes no ledger line.

select set_config('anexo.e275_install', 'on', false);
select set_config('check_function_bodies', 'off', false);

-- 0) ACL RACE GUARD (24 Dec 2026, his server: "tuple concurrently updated" on a REVOKE). Another session may touch the same catalog row
-- (a grant, a function) at the same moment; that is a passing race, not a fault. Every rights statement of this file goes through this
-- helper: it runs the statement, and on that one error waits and runs it again (fresh snapshot each time), up to 30 tries; any other error
-- is raised at once. Session-local (pg_temp), gone when the run ends.
create or replace function pg_temp.e275_ddl(p_sql text) returns void language plpgsql as $f$
declare i int;
begin
  for i in 1 .. 30 loop
    begin
      execute p_sql;
      return;
    exception when others then
      if sqlerrm = 'tuple concurrently updated' and i < 30 then
        perform pg_sleep(0.2 + random() * 0.3);
      else
        raise;
      end if;
    end;
  end loop;
end
$f$;

-- 0) PRE-CHECK ---------------------------------------------------------------------------------------------------------------------------------------
do $pre$
begin
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then
    raise exception 'E275: SQL E225 (org_ledger_append225) is not installed; run it first';
  end if;
end
$pre$;

-- 1) PURE RULES ----------------------------------------------------------------------------------------------------------------------------------------
-- 1a) the security every allowed road must carry (fixed; no door can lower it)
create or replace function public.transport_security_ok275(p_tls text, p_cipher text, p_kx text) returns boolean
language sql immutable set search_path = pg_catalog as $f$
  select coalesce(p_tls = '1.3', false)
     and coalesce(p_cipher = 'TLS_AES_256_GCM_SHA384', false)
     and coalesce(p_kx in ('X25519MLKEM768', 'X25519'), false)
$f$;

-- 1b) a road name: lower case letters, digits and underscore, 2 to 32 characters
create or replace function public.transport_road_name_ok275(p_road text) returns boolean
language sql immutable set search_path = pg_catalog as $f$
  select coalesce(p_road ~ '^[a-z][a-z0-9_]{1,31}$', false)
$f$;

-- 1c) the roads that are forbidden for ever (his word and the WebSocket ban of 9 Nov 2026)
create or replace function public.transport_forbidden_road275(p_road text) returns boolean
language sql immutable set search_path = pg_catalog as $f$
  select coalesce(p_road in ('websocket', 'plain_http', 'tls12_or_older', 'aes128_only', 'bun_direct', 'http1_1'), false)
$f$;

-- 1d) when a road may be used (closed list)
create or replace function public.transport_use_when_ok275(p_use text) returns boolean
language sql immutable set search_path = pg_catalog as $f$
  select coalesce(p_use in ('primary', 'webtransport_missing', 'udp_blocked', 'never'), false)
$f$;

-- 1e) the second witness: his word, row by row (what the table must say)
create or replace function public.transport_his_word275() returns table (road text, rank integer, carrier text, allowed boolean, use_when text, live_updates text)
language sql immutable set search_path = pg_catalog as $f$
  values ('webtransport',   1,  'udp', true,  'primary',              'stream'),
         ('http3',          2,  'udp', true,  'webtransport_missing', 'poll_30s'),
         ('http2',          3,  'tcp', true,  'udp_blocked',          'poll_30s'),
         ('http1_1',        91, 'tcp', false, 'never',                'none'),
         ('websocket',      92, 'tcp', false, 'never',                'none'),
         ('plain_http',     93, 'tcp', false, 'never',                'none'),
         ('tls12_or_older', 94, 'tcp', false, 'never',                'none'),
         ('aes128_only',    95, 'tcp', false, 'never',                'none'),
         ('bun_direct',     96, 'tcp', false, 'never',                'none')
$f$;

-- 1f) the canonical text of a road row (its hashes are made from this)
create or replace function public.transport_road_text275(p_road text, p_rank integer, p_carrier text, p_allowed boolean, p_use text, p_tls text, p_cipher text,
  p_kx text, p_kernel boolean, p_live text, p_retired timestamptz) returns text
language sql immutable set search_path = pg_catalog as $f$
  select concat_ws('|', 'anexo-transport-road-v1', p_road, p_rank::text, p_carrier, p_allowed::text, p_use, p_tls, p_cipher, p_kx, p_kernel::text, p_live,
    coalesce(to_char(p_retired at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'), '-'))
$f$;

-- 2) TABLES --------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.transport_roads275 (
  road          text primary key,
  rank          integer not null,
  carrier       text not null,
  allowed       boolean not null,
  use_when      text not null,
  tls_min       text not null default '1.3',
  cipher        text not null default 'TLS_AES_256_GCM_SHA384',
  kx_first      text not null default 'X25519MLKEM768',
  kernel_verify boolean not null default true,
  live_updates  text not null,
  his_word      text not null,
  retired_at    timestamptz,
  row_sha256    text not null default '',
  row_sha512    text not null default '',
  updated_at    timestamptz not null default now(),
  constraint transport_roads275_name check (road ~ '^[a-z][a-z0-9_]{1,31}$'),
  constraint transport_roads275_rank check (rank between 1 and 99),
  constraint transport_roads275_carrier check (carrier in ('udp', 'tcp')),
  constraint transport_roads275_use check (use_when in ('primary', 'webtransport_missing', 'udp_blocked', 'never')),
  constraint transport_roads275_allowed_use check (allowed = (use_when <> 'never')),
  constraint transport_roads275_security check (tls_min = '1.3' and cipher = 'TLS_AES_256_GCM_SHA384' and kx_first = 'X25519MLKEM768'),
  constraint transport_roads275_kernel check (not allowed or kernel_verify),
  constraint transport_roads275_forbidden check (not (allowed and road in ('websocket', 'plain_http', 'tls12_or_older', 'aes128_only', 'bun_direct', 'http1_1'))),
  constraint transport_roads275_tcp_only_blocked check (not (allowed and carrier = 'tcp' and use_when <> 'udp_blocked')),
  constraint transport_roads275_live check (live_updates in ('stream', 'poll_30s', 'none')),
  constraint transport_roads275_hashes check (row_sha256 ~ '^[0-9a-f]{64}$' and row_sha512 ~ '^[0-9a-f]{128}$'),
  constraint transport_roads275_word check (length(his_word) between 3 and 600)
);
create unique index if not exists transport_roads275_rank_live on public.transport_roads275 (rank) where retired_at is null;
create unique index if not exists transport_roads275_one_primary on public.transport_roads275 ((true)) where use_when = 'primary' and retired_at is null;

create table if not exists public.transport_surfaces275 (
  surface     text primary key,
  roads       text[] not null,
  note        text not null,
  updated_at  timestamptz not null default now(),
  constraint transport_surfaces275_name check (surface in ('app', 'landing', 'desk')),
  constraint transport_surfaces275_roads check (cardinality(roads) between 1 and 8),
  constraint transport_surfaces275_desk check (surface <> 'desk' or roads = array['http3']),
  constraint transport_surfaces275_app check (surface <> 'app' or roads[1] = 'webtransport'),
  constraint transport_surfaces275_no_forbidden check (not (roads && array['websocket', 'plain_http', 'tls12_or_older', 'aes128_only', 'bun_direct', 'http1_1']))
);

create table if not exists public.transport_footer275 (
  line_no       integer primary key,
  where_text    text not null,
  what_text     text not null,
  applies       text not null,
  what_sha256   text not null default '',
  what_sha512   text not null default '',
  updated_at    timestamptz not null default now(),
  constraint transport_footer275_line check (line_no between 1 and 40),
  constraint transport_footer275_applies check (applies in ('every_road', 'webtransport', 'transport_layer', 'data_side', 'website', 'mail', 'sessions')),
  constraint transport_footer275_text check (length(where_text) between 2 and 60 and length(what_text) between 3 and 400),
  constraint transport_footer275_no_http2 check (what_text !~* 'http/2|http2|http/1'),
  constraint transport_footer275_hashes check (what_sha256 ~ '^[0-9a-f]{64}$' and what_sha512 ~ '^[0-9a-f]{128}$')
);

create table if not exists public.transport_events275 (
  seq         bigint primary key,
  kind        text not null,
  road        text,
  detail      jsonb not null default '{}'::jsonb,
  prev256     text not null,
  line256     text not null,
  prev512     text not null,
  line512     text not null,
  created_at  timestamptz not null default now(),
  constraint transport_events275_kind check (kind in ('road.seed', 'road.set', 'road.add', 'road.retire', 'surface.set', 'footer.seed', 'footer.set', 'refused')),
  constraint transport_events275_hashes check (line256 ~ '^[0-9a-f]{64}$' and line512 ~ '^[0-9a-f]{128}$' and prev256 ~ '^[0-9a-f]{64}$' and prev512 ~ '^[0-9a-f]{128}$'),
  constraint transport_events275_no_address check (detail::text !~ '@')
);

-- 3) THE LEDGER (SHA-256 AND SHA-512 chained, checked when written) ----------------------------------------------------------------------------------------
create or replace function public.transport_event_text275(p_seq bigint, p_kind text, p_road text, p_detail jsonb, p_prev256 text, p_prev512 text) returns text
language sql immutable set search_path = pg_catalog as $f$
  select concat_ws('|', 'anexo-transport-event-v1', p_seq::text, p_kind, coalesce(p_road, '-'), coalesce(p_detail, '{}'::jsonb)::text, p_prev256, p_prev512)
$f$;

create or replace function public.transport_event_append275(p_kind text, p_road text, p_detail jsonb) returns bigint
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare s bigint; p256 text; p512 text; t text;
begin
  perform pg_advisory_xact_lock(hashtext('anexo.transport_events275'));
  select seq, line256, line512 into s, p256, p512 from public.transport_events275 order by seq desc limit 1;
  if s is null then s := 0; p256 := repeat('0', 64); p512 := repeat('0', 128); end if;
  t := public.transport_event_text275(s + 1, p_kind, p_road, p_detail, p256, p512);
  perform set_config('anexo.transport_writer275', 'on', true);
  insert into public.transport_events275 (seq, kind, road, detail, prev256, line256, prev512, line512)
  values (s + 1, p_kind, p_road, coalesce(p_detail, '{}'::jsonb), p256, encode(sha256(convert_to(t, 'UTF8')), 'hex'), p512, encode(sha512(convert_to(t, 'UTF8')), 'hex'));
  perform set_config('anexo.transport_writer275', '', true);
  return s + 1;
end
$f$;

create or replace function public.transport_events_wall275() returns trigger
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare last_seq bigint; last256 text; last512 text; t text;
begin
  if tg_op <> 'INSERT' then
    raise exception 'E275: the transport ledger is append-only (% refused)', tg_op using errcode = 'P0E75';
  end if;
  if coalesce(current_setting('anexo.transport_writer275', true), '') <> 'on' then
    raise exception 'E275: a ledger line is written only through transport_event_append275' using errcode = 'P0E75';
  end if;
  select seq, line256, line512 into last_seq, last256, last512 from public.transport_events275 order by seq desc limit 1;
  if last_seq is null then last_seq := 0; last256 := repeat('0', 64); last512 := repeat('0', 128); end if;
  if new.seq <> last_seq + 1 or new.prev256 <> last256 or new.prev512 <> last512 then
    raise exception 'E275: ledger order or previous hash is wrong at %', new.seq using errcode = 'P0E75';
  end if;
  t := public.transport_event_text275(new.seq, new.kind, new.road, new.detail, new.prev256, new.prev512);
  if new.line256 <> encode(sha256(convert_to(t, 'UTF8')), 'hex') or new.line512 <> encode(sha512(convert_to(t, 'UTF8')), 'hex') then
    raise exception 'E275: ledger hashes are not the hashes of the line at %', new.seq using errcode = 'P0E75';
  end if;
  return new;
end
$f$;

create or replace function public.transport_truncate_wall275() returns trigger
language plpgsql set search_path = pg_catalog as $f$
begin
  raise exception 'E275: % may not be truncated', tg_table_name using errcode = 'P0E75';
end
$f$;

drop trigger if exists transport_events275_wall on public.transport_events275;
create trigger transport_events275_wall before insert or update or delete on public.transport_events275 for each row execute function public.transport_events_wall275();
alter table public.transport_events275 enable always trigger transport_events275_wall;
drop trigger if exists transport_events275_truncate on public.transport_events275;
create trigger transport_events275_truncate before truncate on public.transport_events275 for each statement execute function public.transport_truncate_wall275();
alter table public.transport_events275 enable always trigger transport_events275_truncate;

create or replace function public.transport_events_verify275() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r record; p256 text := repeat('0', 64); p512 text := repeat('0', 128); n bigint := 0; t text;
begin
  for r in select * from public.transport_events275 order by seq loop
    n := n + 1;
    if r.seq <> n then return jsonb_build_object('ok', false, 'at', r.seq, 'why', 'gap or order'); end if;
    if r.prev256 <> p256 or r.prev512 <> p512 then return jsonb_build_object('ok', false, 'at', r.seq, 'why', 'previous hash'); end if;
    t := public.transport_event_text275(r.seq, r.kind, r.road, r.detail, r.prev256, r.prev512);
    if r.line256 <> encode(sha256(convert_to(t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'at', r.seq, 'why', 'SHA-256 does not match'); end if;
    if r.line512 <> encode(sha512(convert_to(t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'at', r.seq, 'why', 'SHA-512 does not match'); end if;
    p256 := r.line256; p512 := r.line512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'head256', p256, 'head512', p512);
end
$f$;

-- 4) THE WALLS ON THE ROADS, SURFACES AND FOOTER (door only; hashes are the database's own) ---------------------------------------------------------------
create or replace function public.transport_roads_wall275() returns trigger
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare t text;
begin
  if coalesce(current_setting('anexo.transport_door275', true), '') <> 'on' and coalesce(current_setting('anexo.e275_install', true), '') <> 'on' then
    raise exception 'E275: transport roads change only through their doors (% refused)', tg_op using errcode = 'P0E75';
  end if;
  if tg_op = 'DELETE' then
    raise exception 'E275: a road is never deleted; it is retired (transport_road_retire275)' using errcode = 'P0E75';
  end if;
  if tg_op = 'UPDATE' and new.road <> old.road then
    raise exception 'E275: a road keeps its name' using errcode = 'P0E75';
  end if;
  if tg_op = 'UPDATE' and old.retired_at is not null and new.retired_at is null then
    raise exception 'E275: a retired road stays retired' using errcode = 'P0E75';
  end if;
  if new.allowed and public.transport_forbidden_road275(new.road) then
    raise exception 'E275: % is forbidden for ever (his word)', new.road using errcode = 'P0E75';
  end if;
  if new.road = 'http2' and new.allowed and new.use_when <> 'udp_blocked' then
    raise exception 'E275: HTTP/2 is allowed only where UDP is blocked (his 24 Dec 2026 20:08 word)' using errcode = 'P0E75';
  end if;
  t := public.transport_road_text275(new.road, new.rank, new.carrier, new.allowed, new.use_when, new.tls_min, new.cipher, new.kx_first, new.kernel_verify, new.live_updates, new.retired_at);
  new.row_sha256 := encode(sha256(convert_to(t, 'UTF8')), 'hex');
  new.row_sha512 := encode(sha512(convert_to(t, 'UTF8')), 'hex');
  new.updated_at := now();
  return new;
end
$f$;

create or replace function public.transport_surfaces_wall275() returns trigger
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare r text;
begin
  if coalesce(current_setting('anexo.transport_door275', true), '') <> 'on' and coalesce(current_setting('anexo.e275_install', true), '') <> 'on' then
    raise exception 'E275: surfaces change only through their door (% refused)', tg_op using errcode = 'P0E75';
  end if;
  if tg_op = 'DELETE' then raise exception 'E275: a surface is never deleted' using errcode = 'P0E75'; end if;
  foreach r in array new.roads loop
    if not exists (select 1 from public.transport_roads275 x where x.road = r and x.allowed and x.retired_at is null) then
      raise exception 'E275: surface % names a road that is not allowed: %', new.surface, r using errcode = 'P0E75';
    end if;
  end loop;
  new.updated_at := now();
  return new;
end
$f$;

create or replace function public.transport_footer_wall275() returns trigger
language plpgsql security definer set search_path = pg_catalog, public as $f$
begin
  if coalesce(current_setting('anexo.transport_door275', true), '') <> 'on' and coalesce(current_setting('anexo.e275_install', true), '') <> 'on' then
    raise exception 'E275: the footer record changes only through its door (% refused)', tg_op using errcode = 'P0E75';
  end if;
  if tg_op = 'DELETE' then raise exception 'E275: a footer line is never deleted here' using errcode = 'P0E75'; end if;
  new.what_sha256 := encode(sha256(convert_to(new.where_text || '|' || new.what_text, 'UTF8')), 'hex');
  new.what_sha512 := encode(sha512(convert_to(new.where_text || '|' || new.what_text, 'UTF8')), 'hex');
  new.updated_at := now();
  return new;
end
$f$;

drop trigger if exists transport_roads275_wall on public.transport_roads275;
create trigger transport_roads275_wall before insert or update or delete on public.transport_roads275 for each row execute function public.transport_roads_wall275();
alter table public.transport_roads275 enable always trigger transport_roads275_wall;
drop trigger if exists transport_roads275_truncate on public.transport_roads275;
create trigger transport_roads275_truncate before truncate on public.transport_roads275 for each statement execute function public.transport_truncate_wall275();
alter table public.transport_roads275 enable always trigger transport_roads275_truncate;

drop trigger if exists transport_surfaces275_wall on public.transport_surfaces275;
create trigger transport_surfaces275_wall before insert or update or delete on public.transport_surfaces275 for each row execute function public.transport_surfaces_wall275();
alter table public.transport_surfaces275 enable always trigger transport_surfaces275_wall;
drop trigger if exists transport_surfaces275_truncate on public.transport_surfaces275;
create trigger transport_surfaces275_truncate before truncate on public.transport_surfaces275 for each statement execute function public.transport_truncate_wall275();
alter table public.transport_surfaces275 enable always trigger transport_surfaces275_truncate;

drop trigger if exists transport_footer275_wall on public.transport_footer275;
create trigger transport_footer275_wall before insert or update or delete on public.transport_footer275 for each row execute function public.transport_footer_wall275();
alter table public.transport_footer275 enable always trigger transport_footer275_wall;
drop trigger if exists transport_footer275_truncate on public.transport_footer275;
create trigger transport_footer275_truncate before truncate on public.transport_footer275 for each statement execute function public.transport_truncate_wall275();
alter table public.transport_footer275 enable always trigger transport_footer275_truncate;

-- 5) ROW LEVEL SECURITY: forced, RESTRICTIVE deny for client roles -----------------------------------------------------------------------------------------
do $rls$
declare t text; r text;
begin
  foreach t in array array['transport_roads275', 'transport_surfaces275', 'transport_footer275', 'transport_events275'] loop
    perform pg_temp.e275_ddl(format('alter table public.%I enable row level security', t));
    perform pg_temp.e275_ddl(format('alter table public.%I force row level security', t));
    execute format('drop policy if exists %I on public.%I', t || '_owner', t);
    execute format('create policy %I on public.%I for all to current_user using (true) with check (true)', t || '_owner', t);
    foreach r in array array['anon', 'authenticated'] loop
      if exists (select 1 from pg_roles where rolname = r) then
        execute format('drop policy if exists %I on public.%I', t || '_deny_' || r, t);
        execute format('create policy %I on public.%I as restrictive for all to %I using (false) with check (false)', t || '_deny_' || r, t, r);
      end if;
    end loop;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      execute format('drop policy if exists %I on public.%I', t || '_service_read', t);
      execute format('create policy %I on public.%I for select to service_role using (true)', t || '_service_read', t);
    end if;
  end loop;
end
$rls$;

-- 6) THE PURE DECISION (which road, or a refusal) -------------------------------------------------------------------------------------------------------
-- signals: wt_ok (WebTransport session opened), h3_ok (HTTP/3 answered), h2_ok (HTTP/2 over TCP answered), tls, cipher, kx of the session
create or replace function public.transport_decide_pure275(p_surface text, p_wt boolean, p_h3 boolean, p_h2 boolean, p_tls text, p_cipher text, p_kx text) returns jsonb
language sql immutable set search_path = pg_catalog, public as $f$
  select case
    when p_surface not in ('app', 'landing', 'desk') then jsonb_build_object('ok', false, 'refused', 'unknown_surface')
    when not public.transport_security_ok275(p_tls, p_cipher, p_kx) then jsonb_build_object('ok', false, 'refused', 'security_below_law')
    when p_surface = 'desk' then case when coalesce(p_h3, false) then jsonb_build_object('ok', true, 'road', 'http3', 'pq', p_kx = 'X25519MLKEM768')
                                      else jsonb_build_object('ok', false, 'refused', 'desk_is_http3_only') end
    when p_surface = 'app' and coalesce(p_wt, false) then jsonb_build_object('ok', true, 'road', 'webtransport', 'pq', p_kx = 'X25519MLKEM768')
    when coalesce(p_h3, false) then jsonb_build_object('ok', true, 'road', 'http3', 'pq', p_kx = 'X25519MLKEM768')
    when coalesce(p_h2, false) then jsonb_build_object('ok', true, 'road', 'http2', 'why', 'udp_blocked', 'pq', p_kx = 'X25519MLKEM768')
    else jsonb_build_object('ok', false, 'refused', 'no_road')
  end
$f$;

-- the decision as the database lives it: the pure answer, then the road must be allowed for that surface and not retired
create or replace function public.transport_decide275(p_surface text, p_wt boolean, p_h3 boolean, p_h2 boolean, p_tls text, p_cipher text, p_kx text) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare j jsonb; rd text;
begin
  j := public.transport_decide_pure275(p_surface, p_wt, p_h3, p_h2, p_tls, p_cipher, p_kx);
  if not (j ->> 'ok')::boolean then return j; end if;
  rd := j ->> 'road';
  if not exists (select 1 from public.transport_surfaces275 s where s.surface = p_surface and rd = any (s.roads)) then
    return jsonb_build_object('ok', false, 'refused', 'road_not_for_this_surface', 'road', rd);
  end if;
  if not exists (select 1 from public.transport_roads275 r where r.road = rd and r.allowed and r.retired_at is null) then
    return jsonb_build_object('ok', false, 'refused', 'road_not_allowed', 'road', rd);
  end if;
  return j || jsonb_build_object('live_updates', (select live_updates from public.transport_roads275 where road = rd));
end
$f$;

-- 7) THE DOORS (dry run by default, refusals as data, one ledger line per real change) --------------------------------------------------------------------
create or replace function public.transport_road_set275(p_road text, p_allowed boolean, p_use text, p_live text, p_reason text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare o public.transport_roads275%rowtype; n public.transport_roads275%rowtype; why text;
begin
  why := case
    when not public.transport_road_name_ok275(p_road) then 'bad_road_name'
    when not public.transport_use_when_ok275(p_use) then 'bad_use_when'
    when p_live is null or p_live not in ('stream', 'poll_30s', 'none') then 'bad_live_updates'
    when p_reason is null or length(btrim(p_reason)) < 10 or length(p_reason) > 500 then 'reason_10_to_500_characters'
    when coalesce(p_allowed, false) <> (p_use <> 'never') then 'allowed_and_use_when_disagree'
    when coalesce(p_allowed, false) and public.transport_forbidden_road275(p_road) then 'forbidden_forever'
    when p_road = 'http2' and coalesce(p_allowed, false) and p_use <> 'udp_blocked' then 'http2_only_where_udp_is_blocked'
    when p_road = 'webtransport' and p_use <> 'primary' then 'webtransport_stays_primary'
    else null end;
  if why is null then
    perform pg_advisory_xact_lock(hashtext('anexo.transport_roads275'));
    select * into o from public.transport_roads275 where road = p_road for update;
    if not found then why := 'unknown_road'; end if;
    if why is null and o.retired_at is not null then why := 'road_is_retired'; end if;
  end if;
  if why is not null then
    if p_apply then perform public.transport_event_append275('refused', null, jsonb_build_object('door', 'road.set', 'why', why)); end if;
    return jsonb_build_object('ok', false, 'refused', why);
  end if;
  if o.allowed = p_allowed and o.use_when = p_use and o.live_updates = p_live then
    return jsonb_build_object('ok', true, 'changed', false, 'road', p_road);
  end if;
  if not p_apply then
    return jsonb_build_object('ok', true, 'dry_run', true, 'road', p_road, 'from', jsonb_build_object('allowed', o.allowed, 'use_when', o.use_when, 'live', o.live_updates),
      'to', jsonb_build_object('allowed', p_allowed, 'use_when', p_use, 'live', p_live));
  end if;
  perform set_config('anexo.transport_door275', 'on', true);
  update public.transport_roads275 set allowed = p_allowed, use_when = p_use, live_updates = p_live where road = p_road returning * into n;
  perform set_config('anexo.transport_door275', '', true);
  perform public.transport_event_append275('road.set', p_road, jsonb_build_object('allowed', p_allowed, 'use_when', p_use, 'live', p_live,
    'reason256', encode(sha256(convert_to(p_reason, 'UTF8')), 'hex'), 'row256', n.row_sha256, 'row512', n.row_sha512));
  return jsonb_build_object('ok', true, 'changed', true, 'road', p_road, 'row256', n.row_sha256);
end
$f$;

-- the door for a FUTURE technology (a later E-file calls it): a new road with the same fixed security, never above a rank already in use
create or replace function public.transport_road_add275(p_road text, p_rank integer, p_carrier text, p_use text, p_live text, p_word text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare why text; n public.transport_roads275%rowtype;
begin
  why := case
    when not public.transport_road_name_ok275(p_road) then 'bad_road_name'
    when public.transport_forbidden_road275(p_road) then 'forbidden_forever'
    when p_rank is null or p_rank not between 1 and 89 then 'rank_1_to_89'
    when p_carrier is null or p_carrier not in ('udp', 'tcp') then 'bad_carrier'
    when not public.transport_use_when_ok275(p_use) or p_use = 'never' then 'bad_use_when'
    when p_use = 'primary' then 'one_primary_only_use_road_set'
    when p_carrier = 'tcp' and p_use <> 'udp_blocked' then 'tcp_only_where_udp_is_blocked'
    when p_live is null or p_live not in ('stream', 'poll_30s') then 'bad_live_updates'
    when p_word is null or length(btrim(p_word)) < 10 or length(p_word) > 600 then 'his_word_10_to_600_characters'
    else null end;
  if why is null then
    perform pg_advisory_xact_lock(hashtext('anexo.transport_roads275'));
    if exists (select 1 from public.transport_roads275 where road = p_road) then why := 'road_exists'; end if;
    if why is null and exists (select 1 from public.transport_roads275 where rank = p_rank and retired_at is null) then why := 'rank_taken'; end if;
  end if;
  if why is not null then
    if p_apply then perform public.transport_event_append275('refused', null, jsonb_build_object('door', 'road.add', 'why', why)); end if;
    return jsonb_build_object('ok', false, 'refused', why);
  end if;
  if not p_apply then return jsonb_build_object('ok', true, 'dry_run', true, 'road', p_road, 'rank', p_rank); end if;
  perform set_config('anexo.transport_door275', 'on', true);
  insert into public.transport_roads275 (road, rank, carrier, allowed, use_when, live_updates, his_word)
  values (p_road, p_rank, p_carrier, true, p_use, p_live, p_word) returning * into n;
  perform set_config('anexo.transport_door275', '', true);
  perform public.transport_event_append275('road.add', p_road, jsonb_build_object('rank', p_rank, 'carrier', p_carrier, 'use_when', p_use, 'row256', n.row_sha256, 'row512', n.row_sha512));
  return jsonb_build_object('ok', true, 'changed', true, 'road', p_road, 'row256', n.row_sha256);
end
$f$;

-- retire a road (never delete); the primary road can not be retired while it is the only primary
create or replace function public.transport_road_retire275(p_road text, p_reason text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare o public.transport_roads275%rowtype; why text;
begin
  why := case
    when not public.transport_road_name_ok275(p_road) then 'bad_road_name'
    when p_reason is null or length(btrim(p_reason)) < 10 or length(p_reason) > 500 then 'reason_10_to_500_characters'
    else null end;
  if why is null then
    perform pg_advisory_xact_lock(hashtext('anexo.transport_roads275'));
    select * into o from public.transport_roads275 where road = p_road for update;
    if not found then why := 'unknown_road';
    elsif o.retired_at is not null then why := 'already_retired';
    elsif o.use_when = 'primary' then why := 'primary_road_can_not_be_retired';
    elsif exists (select 1 from public.transport_surfaces275 s where p_road = any (s.roads)) then why := 'road_still_used_by_a_surface';
    end if;
  end if;
  if why is not null then
    if p_apply then perform public.transport_event_append275('refused', null, jsonb_build_object('door', 'road.retire', 'why', why)); end if;
    return jsonb_build_object('ok', false, 'refused', why);
  end if;
  if not p_apply then return jsonb_build_object('ok', true, 'dry_run', true, 'road', p_road); end if;
  perform set_config('anexo.transport_door275', 'on', true);
  update public.transport_roads275 set retired_at = now(), allowed = false, use_when = 'never', live_updates = 'none' where road = p_road;
  perform set_config('anexo.transport_door275', '', true);
  perform public.transport_event_append275('road.retire', p_road, jsonb_build_object('reason256', encode(sha256(convert_to(p_reason, 'UTF8')), 'hex')));
  return jsonb_build_object('ok', true, 'changed', true, 'road', p_road);
end
$f$;

-- the roads of a surface (order = the order the browser tries them)
create or replace function public.transport_surface_set275(p_surface text, p_roads text[], p_note text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare why text; o text[]; r text;
begin
  why := case
    when p_surface is null or p_surface not in ('app', 'landing', 'desk') then 'unknown_surface'
    when p_roads is null or cardinality(p_roads) not between 1 and 8 then 'roads_1_to_8'
    when p_surface = 'desk' and p_roads <> array['http3'] then 'desk_is_http3_only'
    when p_surface = 'app' and p_roads[1] <> 'webtransport' then 'app_starts_with_webtransport'
    when p_note is null or length(btrim(p_note)) < 10 or length(p_note) > 500 then 'note_10_to_500_characters'
    else null end;
  if why is null then
    foreach r in array p_roads loop
      if not exists (select 1 from public.transport_roads275 x where x.road = r and x.allowed and x.retired_at is null) then why := 'road_not_allowed:' || r; exit; end if;
    end loop;
  end if;
  if why is not null then
    if p_apply then perform public.transport_event_append275('refused', null, jsonb_build_object('door', 'surface.set', 'why', why)); end if;
    return jsonb_build_object('ok', false, 'refused', why);
  end if;
  perform pg_advisory_xact_lock(hashtext('anexo.transport_surfaces275'));
  select roads into o from public.transport_surfaces275 where surface = p_surface for update;
  if o = p_roads then return jsonb_build_object('ok', true, 'changed', false, 'surface', p_surface); end if;
  if not p_apply then return jsonb_build_object('ok', true, 'dry_run', true, 'surface', p_surface, 'from', o, 'to', p_roads); end if;
  perform set_config('anexo.transport_door275', 'on', true);
  insert into public.transport_surfaces275 (surface, roads, note) values (p_surface, p_roads, p_note)
  on conflict (surface) do update set roads = excluded.roads, note = excluded.note;
  perform set_config('anexo.transport_door275', '', true);
  perform public.transport_event_append275('surface.set', null, jsonb_build_object('surface', p_surface, 'roads', to_jsonb(p_roads)));
  return jsonb_build_object('ok', true, 'changed', true, 'surface', p_surface);
end
$f$;

-- the footer record (changed only on his verbatim order, the same day SiteFooter.tsx changes)
create or replace function public.transport_footer_set275(p_line integer, p_where text, p_what text, p_applies text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare why text; o public.transport_footer275%rowtype; n public.transport_footer275%rowtype;
begin
  why := case
    when p_line is null or p_line not between 1 and 40 then 'line_1_to_40'
    when p_where is null or length(p_where) not between 2 and 60 then 'bad_where'
    when p_what is null or length(p_what) not between 3 and 400 then 'bad_what'
    when p_what ~* 'http/2|http2|http/1' then 'the_fallback_is_never_on_the_footer'
    when p_applies is null or p_applies not in ('every_road', 'webtransport', 'transport_layer', 'data_side', 'website', 'mail', 'sessions') then 'bad_applies'
    else null end;
  if why is not null then
    if p_apply then perform public.transport_event_append275('refused', null, jsonb_build_object('door', 'footer.set', 'why', why)); end if;
    return jsonb_build_object('ok', false, 'refused', why);
  end if;
  perform pg_advisory_xact_lock(hashtext('anexo.transport_footer275'));
  select * into o from public.transport_footer275 where line_no = p_line for update;
  if found and o.where_text = p_where and o.what_text = p_what and o.applies = p_applies then
    return jsonb_build_object('ok', true, 'changed', false, 'line', p_line);
  end if;
  if not p_apply then return jsonb_build_object('ok', true, 'dry_run', true, 'line', p_line); end if;
  perform set_config('anexo.transport_door275', 'on', true);
  insert into public.transport_footer275 (line_no, where_text, what_text, applies) values (p_line, p_where, p_what, p_applies)
  on conflict (line_no) do update set where_text = excluded.where_text, what_text = excluded.what_text, applies = excluded.applies
  returning * into n;
  perform set_config('anexo.transport_door275', '', true);
  perform public.transport_event_append275('footer.set', null, jsonb_build_object('line', p_line, 'what256', n.what_sha256, 'what512', n.what_sha512));
  return jsonb_build_object('ok', true, 'changed', true, 'line', p_line, 'what256', n.what_sha256);
end
$f$;

-- 8) SEED (his word; idempotent; one ledger line per real change) ---------------------------------------------------------------------------------------
do $seed$
declare w record; o public.transport_roads275%rowtype; n public.transport_roads275%rowtype;
  word constant text := 'His 24 Dec 2026 20:08 word: WebTransport primary, HTTP/3 fallback, HTTP/2 only where UDP is blocked, high security always.';
begin
  for w in select * from public.transport_his_word275() loop
    select * into o from public.transport_roads275 where road = w.road;
    if not found then
      insert into public.transport_roads275 (road, rank, carrier, allowed, use_when, live_updates, his_word)
      values (w.road, w.rank, w.carrier, w.allowed, w.use_when, w.live_updates, word) returning * into n;
      perform public.transport_event_append275('road.seed', w.road, jsonb_build_object('rank', w.rank, 'allowed', w.allowed, 'use_when', w.use_when,
        'row256', n.row_sha256, 'row512', n.row_sha512));
    elsif o.retired_at is null and (o.rank <> w.rank or o.carrier <> w.carrier or o.allowed <> w.allowed or o.use_when <> w.use_when or o.live_updates <> w.live_updates) then
      update public.transport_roads275 set rank = w.rank, carrier = w.carrier, allowed = w.allowed, use_when = w.use_when, live_updates = w.live_updates
      where road = w.road returning * into n;
      perform public.transport_event_append275('road.seed', w.road, jsonb_build_object('repaired', true, 'row256', n.row_sha256, 'row512', n.row_sha512));
    elsif o.row_sha256 = '' or o.row_sha256 <> encode(sha256(convert_to(public.transport_road_text275(o.road, o.rank, o.carrier, o.allowed, o.use_when, o.tls_min,
          o.cipher, o.kx_first, o.kernel_verify, o.live_updates, o.retired_at), 'UTF8')), 'hex') then
      update public.transport_roads275 set rank = rank where road = w.road;
    end if;
  end loop;

  if not exists (select 1 from public.transport_surfaces275 where surface = 'app' and roads = array['webtransport', 'http3', 'http2']) then
    insert into public.transport_surfaces275 (surface, roads, note) values ('app', array['webtransport', 'http3', 'http2'],
      'The signed-in site: WebTransport first, HTTP/3 when WebTransport is missing, HTTP/2 only where UDP is blocked.')
    on conflict (surface) do update set roads = excluded.roads, note = excluded.note;
    perform public.transport_event_append275('surface.set', null, jsonb_build_object('surface', 'app', 'roads', jsonb_build_array('webtransport', 'http3', 'http2')));
  end if;
  if not exists (select 1 from public.transport_surfaces275 where surface = 'landing' and roads = array['http3', 'http2']) then
    insert into public.transport_surfaces275 (surface, roads, note) values ('landing', array['http3', 'http2'],
      'The landing pages: HTTP/3 first, HTTP/2 only where UDP is blocked.')
    on conflict (surface) do update set roads = excluded.roads, note = excluded.note;
    perform public.transport_event_append275('surface.set', null, jsonb_build_object('surface', 'landing', 'roads', jsonb_build_array('http3', 'http2')));
  end if;
  if not exists (select 1 from public.transport_surfaces275 where surface = 'desk' and roads = array['http3']) then
    insert into public.transport_surfaces275 (surface, roads, note) values ('desk', array['http3'],
      'The Desk (Resolution Hub): HTTP/3 only, his 21 Nov 2026 law, never mixed with the awam site.')
    on conflict (surface) do update set roads = excluded.roads, note = excluded.note;
    perform public.transport_event_append275('surface.set', null, jsonb_build_object('surface', 'desk', 'roads', jsonb_build_array('http3')));
  end if;
end
$seed$;

-- the footer technology, word for word as src/components/site/SiteFooter.tsx says it (a test keeps both equal)
do $foot$
declare f record; o public.transport_footer275%rowtype; n public.transport_footer275%rowtype;
begin
  for f in select * from (values
    (1,  'Built into your browser', 'A Rust WebAssembly kernel verifies every answer', 'every_road'),
    (2,  'Backend Engine', 'Rust + Tokio + Axum engine', 'every_road'),
    (3,  'Advance Network Layer', 'WebTransport · QUIC · HTTP/3 · Media over QUIC (IETF MoQ) added for ANEXOCHAT with HTTP Message Signatures (RFC 9421) · IETF WIMSE', 'webtransport'),
    (4,  'Transport security', 'TLS 1.3 with AES-256-GCM · X25519MLKEM768 post-quantum key exchange', 'transport_layer'),
    (5,  'Signatures', 'Ed25519 + ML-DSA hybrid signatures · OpenPGP PQC (RFC 9980)', 'every_road'),
    (6,  'Mail keys', 'Key transparency log, checked on your own device · both key signatures checked (ML-DSA + EdDSA)', 'mail'),
    (7,  'Mail trust', 'MTA-STS · DMARC (RFC 9989)', 'mail'),
    (8,  'Sessions', 'Passkeys · DBSC device-bound sessions', 'sessions'),
    (9,  'Data', 'PostgreSQL 16 row-level security · Hash chains · Merkle logs (RFC 9162)', 'data_side'),
    (10, 'Website', 'React 19 · TypeScript · TanStack Router · Vite 8 · Tailwind CSS 4 · Radix / shadcn · Framer Motion · GSAP · Three.js with 3D Cinematic Frontend', 'website'),
    (11, 'Files', 'Hetzner Storage Box for attachments · ClamAV virus scanning', 'data_side')
  ) as v(line_no, where_text, what_text, applies) loop
    select * into o from public.transport_footer275 where line_no = f.line_no;
    if not found or o.where_text <> f.where_text or o.what_text <> f.what_text or o.applies <> f.applies then
      insert into public.transport_footer275 (line_no, where_text, what_text, applies) values (f.line_no, f.where_text, f.what_text, f.applies)
      on conflict (line_no) do update set where_text = excluded.where_text, what_text = excluded.what_text, applies = excluded.applies
      returning * into n;
      perform public.transport_event_append275('footer.seed', null, jsonb_build_object('line', f.line_no, 'what256', n.what_sha256, 'what512', n.what_sha512));
    end if;
  end loop;
end
$foot$;

-- 9) CENSUS, PROPERTY PROOF, SELF-AUDIT, READ DOOR --------------------------------------------------------------------------------------------------------
-- drift: every place the table differs from his word (must be empty)
create or replace function public.transport_drift275() returns table (what text, detail text)
language sql stable security definer set search_path = pg_catalog, public as $f$
  select 'road differs from his word', w.road
    from public.transport_his_word275() w left join public.transport_roads275 r on r.road = w.road
   where r.road is null or (r.retired_at is null and (r.rank <> w.rank or r.carrier <> w.carrier or r.allowed <> w.allowed or r.use_when <> w.use_when or r.live_updates <> w.live_updates))
  union all
  select 'road hashes are not the database''s own', r.road from public.transport_roads275 r
   where r.row_sha256 <> encode(sha256(convert_to(public.transport_road_text275(r.road, r.rank, r.carrier, r.allowed, r.use_when, r.tls_min, r.cipher, r.kx_first,
           r.kernel_verify, r.live_updates, r.retired_at), 'UTF8')), 'hex')
      or r.row_sha512 <> encode(sha512(convert_to(public.transport_road_text275(r.road, r.rank, r.carrier, r.allowed, r.use_when, r.tls_min, r.cipher, r.kx_first,
           r.kernel_verify, r.live_updates, r.retired_at), 'UTF8')), 'hex')
  union all
  select 'a forbidden road is allowed', r.road from public.transport_roads275 r where r.allowed and public.transport_forbidden_road275(r.road)
  union all
  select 'HTTP/2 is allowed outside UDP-blocked networks', r.road from public.transport_roads275 r where r.road = 'http2' and r.allowed and r.use_when <> 'udp_blocked'
  union all
  select 'an allowed road is below the security law', r.road from public.transport_roads275 r
   where r.allowed and not public.transport_security_ok275(r.tls_min, r.cipher, r.kx_first)
  union all
  select 'a surface differs from his word', s.surface from public.transport_surfaces275 s
   where (s.surface = 'app' and s.roads <> array['webtransport', 'http3', 'http2']) or (s.surface = 'landing' and s.roads <> array['http3', 'http2'])
      or (s.surface = 'desk' and s.roads <> array['http3'])
  union all
  select 'a surface is missing', x.s from unnest(array['app', 'landing', 'desk']) x(s) where not exists (select 1 from public.transport_surfaces275 where surface = x.s)
  union all
  select 'a footer line hash is not the database''s own', f.line_no::text from public.transport_footer275 f
   where f.what_sha256 <> encode(sha256(convert_to(f.where_text || '|' || f.what_text, 'UTF8')), 'hex')
      or f.what_sha512 <> encode(sha512(convert_to(f.where_text || '|' || f.what_text, 'UTF8')), 'hex')
  union all
  select 'the footer record has not 11 lines', (select count(*)::text from public.transport_footer275) where (select count(*) from public.transport_footer275) <> 11
  union all
  select 'the transport ledger does not verify', public.transport_events_verify275() ->> 'why' where not (public.transport_events_verify275() ->> 'ok')::boolean
$f$;

-- property proof: every case of the pure decision (3 surfaces x 8 signal sets x 6 security sets = 144 cases)
create or replace function public.transport_property275() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare s text; wt boolean; h3 boolean; h2 boolean; sec record; j jsonb; n int := 0; bad int := 0; ex text := null;
begin
  for s in select unnest(array['app', 'landing', 'desk']) loop
    for wt in select unnest(array[true, false]) loop
      for h3 in select unnest(array[true, false]) loop
        for h2 in select unnest(array[true, false]) loop
          for sec in select * from (values ('1.3', 'TLS_AES_256_GCM_SHA384', 'X25519MLKEM768', true), ('1.3', 'TLS_AES_256_GCM_SHA384', 'X25519', true),
                                           ('1.2', 'TLS_AES_256_GCM_SHA384', 'X25519MLKEM768', false), ('1.3', 'TLS_AES_128_GCM_SHA256', 'X25519MLKEM768', false),
                                           ('1.3', 'TLS_CHACHA20_POLY1305_SHA256', 'X25519', false), ('1.3', 'TLS_AES_256_GCM_SHA384', 'secp256r1', false)) v(tls, ciph, kx, good) loop
            n := n + 1;
            j := public.transport_decide_pure275(s, wt, h3, h2, sec.tls, sec.ciph, sec.kx);
            -- P1: below the security law there is never a road
            if not sec.good and (j ->> 'ok')::boolean then bad := bad + 1; ex := coalesce(ex, 'P1 ' || s); end if;
            -- P2: HTTP/2 only when WebTransport (for the app) and HTTP/3 both failed
            if j ->> 'road' = 'http2' and (h3 or (s = 'app' and wt)) then bad := bad + 1; ex := coalesce(ex, 'P2 ' || s); end if;
            -- P3: the Desk never gets anything but HTTP/3
            if s = 'desk' and (j ->> 'ok')::boolean and j ->> 'road' <> 'http3' then bad := bad + 1; ex := coalesce(ex, 'P3'); end if;
            -- P4: the app takes WebTransport whenever it opened and the security is good
            if s = 'app' and wt and sec.good and j ->> 'road' is distinct from 'webtransport' then bad := bad + 1; ex := coalesce(ex, 'P4'); end if;
            -- P5: a forbidden road never comes out
            if public.transport_forbidden_road275(coalesce(j ->> 'road', '')) then bad := bad + 1; ex := coalesce(ex, 'P5'); end if;
            -- P6: landing pages never take WebTransport
            if s = 'landing' and j ->> 'road' = 'webtransport' then bad := bad + 1; ex := coalesce(ex, 'P6'); end if;
          end loop;
        end loop;
      end loop;
    end loop;
  end loop;
  return jsonb_build_object('cases', n, 'bad', bad, 'first_bad', ex);
end
$f$;

create or replace function public.transport_audit275() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare walls int; forced int; deny int; drift int; prop jsonb; ver jsonb; guard boolean;
begin
  select count(*) into walls from pg_trigger where tgname in ('transport_roads275_wall', 'transport_roads275_truncate', 'transport_surfaces275_wall',
    'transport_surfaces275_truncate', 'transport_footer275_wall', 'transport_footer275_truncate', 'transport_events275_wall', 'transport_events275_truncate') and tgenabled = 'A';
  select count(*) into forced from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relname in ('transport_roads275', 'transport_surfaces275', 'transport_footer275', 'transport_events275') and c.relrowsecurity and c.relforcerowsecurity;
  select count(*) into deny from pg_policy where polname like 'transport_%275_deny_%' and not polpermissive;
  select count(*) into drift from public.transport_drift275();
  prop := public.transport_property275();
  ver := public.transport_events_verify275();
  select exists (select 1 from pg_event_trigger where evtname = 'transport_ddl275' and evtenabled <> 'D') into guard;
  return jsonb_build_object('walls_always', walls, 'forced_rls', forced, 'restrictive_deny', deny, 'drift', drift, 'property', prop, 'ledger', ver, 'ddl_guard', guard,
    'all_ok', walls = 8 and forced = 4 and deny >= case when exists (select 1 from pg_roles where rolname = 'anon') then 8 else 0 end
              and drift = 0 and (prop ->> 'bad')::int = 0 and (ver ->> 'ok')::boolean and guard);
end
$f$;

-- the one read door for the engine and the Hub (numbers and road names only)
create or replace function public.transport_law275() returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object(
    'roads', (select jsonb_agg(jsonb_build_object('road', road, 'rank', rank, 'carrier', carrier, 'use_when', use_when, 'live_updates', live_updates) order by rank)
                from public.transport_roads275 where allowed and retired_at is null),
    'forbidden', (select jsonb_agg(road order by rank) from public.transport_roads275 where not allowed),
    'surfaces', (select jsonb_object_agg(surface, roads) from public.transport_surfaces275),
    'security', jsonb_build_object('tls', '1.3', 'cipher', 'TLS_AES_256_GCM_SHA384', 'kx_first', 'X25519MLKEM768', 'kernel_verify', true),
    'footer_lines', (select count(*) from public.transport_footer275),
    'ledger_head256', public.transport_events_verify275() ->> 'head256')
$f$;

-- 10) DDL GUARD -----------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.transport_guard275() returns event_trigger
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare r record; bad text := null;
begin
  if coalesce(current_setting('anexo.e275_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ 'public\.transport_(roads|surfaces|footer|events)275' or r.object_identity ~ 'transport_(roads|surfaces|footer|events)275_(wall|truncate)'
         or r.object_identity ~ 'public\.transport_(decide|decide_pure|security_ok|forbidden_road|events_wall|roads_wall)275' then
        bad := r.object_identity; exit;
      end if;
    end loop;
  else
    if exists (select 1 from pg_trigger where tgname in ('transport_roads275_wall', 'transport_surfaces275_wall', 'transport_footer275_wall', 'transport_events275_wall') and tgenabled <> 'A') then
      bad := 'a transport wall is no longer ENABLE ALWAYS';
    elsif exists (select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'public'
                   and c.relname in ('transport_roads275', 'transport_surfaces275', 'transport_footer275', 'transport_events275') and not (c.relrowsecurity and c.relforcerowsecurity)) then
      bad := 'forced row level security was switched off';
    elsif not exists (select 1 from pg_constraint where conname = 'transport_roads275_security') then
      bad := 'the security constraint of the roads was dropped';
    elsif public.transport_security_ok275('1.2', 'TLS_AES_256_GCM_SHA384', 'X25519MLKEM768') or public.transport_security_ok275('1.3', 'TLS_AES_128_GCM_SHA256', 'X25519MLKEM768') then
      bad := 'the security rule was loosened';
    elsif not public.transport_forbidden_road275('websocket') then
      bad := 'WebSocket was taken off the forbidden list';
    end if;
  end if;
  if bad is not null then
    raise exception 'E275 guard: % (refused)', bad using errcode = 'P0E75';
  end if;
end
$f$;

do $et$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'transport_ddl275') then
    begin
      create event trigger transport_ddl275 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE FUNCTION', 'ALTER FUNCTION', 'CREATE TRIGGER', 'DROP TRIGGER', 'DROP POLICY')
        execute function public.transport_guard275();
    exception when insufficient_privilege then raise notice 'E275: the database owner may not create event triggers here; walls and constraints still stand';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'transport_ddl275_drop') then
    begin
      create event trigger transport_ddl275_drop on sql_drop execute function public.transport_guard275();
    exception when insufficient_privilege then raise notice 'E275: the drop guard needs the database owner';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'transport_ddl275' and evtenabled = 'D') then
    execute 'alter event trigger transport_ddl275 enable';
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'transport_ddl275_drop' and evtenabled = 'D') then
    execute 'alter event trigger transport_ddl275_drop enable';
  end if;
end
$et$;

-- 11) RIGHTS (after the last function: the platform gives new objects to client roles by default) ---------------------------------------------------------
do $acl$
declare f regprocedure; t text;
begin
  for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^transport_.*275$' loop
    perform pg_temp.e275_ddl(format('revoke all on function %s from public', f));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e275_ddl(format('revoke all on function %s from anon', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.e275_ddl(format('revoke all on function %s from authenticated', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e275_ddl(format('revoke all on function %s from service_role', f)); end if;
  end loop;
  foreach t in array array['transport_roads275', 'transport_surfaces275', 'transport_footer275', 'transport_events275'] loop
    perform pg_temp.e275_ddl(format('revoke all on table public.%I from public', t));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e275_ddl(format('revoke all on table public.%I from anon', t)); end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.e275_ddl(format('revoke all on table public.%I from authenticated', t)); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      perform pg_temp.e275_ddl(format('revoke all on table public.%I from service_role', t));
      perform pg_temp.e275_ddl(format('grant select on table public.%I to service_role', t));
    end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    perform pg_temp.e275_ddl('grant execute on function public.transport_law275() to service_role');
    perform pg_temp.e275_ddl('grant execute on function public.transport_decide275(text, boolean, boolean, boolean, text, text, text) to service_role');
    perform pg_temp.e275_ddl('grant execute on function public.transport_drift275() to service_role');
    perform pg_temp.e275_ddl('grant execute on function public.transport_audit275() to service_role');
    perform pg_temp.e275_ddl('grant execute on function public.transport_events_verify275() to service_role');
  end if;
end
$acl$;

-- 12) SELFTEST (rolled back with P0E75; refusals included) -------------------------------------------------------------------------------------------------
create or replace function pg_temp.e275_ok(b boolean, what text) returns void language plpgsql as $f$
begin
  if not coalesce(b, false) then raise exception 'E275 selftest failed: %', what; end if;
end
$f$;
do $st$
declare j jsonb; refused boolean; before bigint;
begin
  begin
    perform pg_temp.e275_ok(not exists (select 1 from public.transport_drift275()), 'the drift census is empty');
    perform pg_temp.e275_ok((public.transport_property275() ->> 'bad')::int = 0 and (public.transport_property275() ->> 'cases')::int = 144, 'the property proof passes 144 cases');
    perform pg_temp.e275_ok((public.transport_events_verify275() ->> 'ok')::boolean, 'the ledger verifies with SHA-256 AND SHA-512');
    perform pg_temp.e275_ok(public.transport_decide275('app', true, true, true, '1.3', 'TLS_AES_256_GCM_SHA384', 'X25519MLKEM768') ->> 'road' = 'webtransport', 'the app takes WebTransport first');
    perform pg_temp.e275_ok(public.transport_decide275('app', false, true, true, '1.3', 'TLS_AES_256_GCM_SHA384', 'X25519MLKEM768') ->> 'road' = 'http3', 'without WebTransport the app takes HTTP/3');
    perform pg_temp.e275_ok(public.transport_decide275('app', false, false, true, '1.3', 'TLS_AES_256_GCM_SHA384', 'X25519MLKEM768') ->> 'road' = 'http2', 'with UDP blocked the app takes HTTP/2');
    perform pg_temp.e275_ok(public.transport_decide275('app', false, false, true, '1.3', 'TLS_AES_256_GCM_SHA384', 'X25519MLKEM768') ->> 'live_updates' = 'poll_30s', 'on HTTP/2 live updates come by the 30 second poll');
    perform pg_temp.e275_ok(public.transport_decide275('landing', true, true, true, '1.3', 'TLS_AES_256_GCM_SHA384', 'X25519') ->> 'road' = 'http3', 'landing pages take HTTP/3');
    perform pg_temp.e275_ok(public.transport_decide275('desk', false, false, true, '1.3', 'TLS_AES_256_GCM_SHA384', 'X25519MLKEM768') ->> 'refused' = 'desk_is_http3_only', 'the Desk never takes HTTP/2');
    perform pg_temp.e275_ok(public.transport_decide275('app', false, false, true, '1.2', 'TLS_AES_256_GCM_SHA384', 'X25519MLKEM768') ->> 'refused' = 'security_below_law', 'TLS 1.2 is refused');
    perform pg_temp.e275_ok(public.transport_decide275('app', false, false, true, '1.3', 'TLS_AES_128_GCM_SHA256', 'X25519MLKEM768') ->> 'refused' = 'security_below_law', 'AES-128 is refused');
    perform pg_temp.e275_ok((select count(*) from public.transport_footer275) = 11, 'the footer record has its 11 lines');
    perform pg_temp.e275_ok(not exists (select 1 from public.transport_footer275 where what_text ~* 'http/2|http2'), 'the footer never names the HTTP/2 fallback');
    -- REFUSAL 1: WebSocket can never be allowed through the door
    j := public.transport_road_set275('websocket', true, 'udp_blocked', 'poll_30s', 'REFUSAL probe: WebSocket must stay forbidden', false);
    perform pg_temp.e275_ok(j ->> 'refused' = 'forbidden_forever', 'the door refuses WebSocket');
    -- REFUSAL 2: HTTP/2 can not become a normal fallback
    j := public.transport_road_set275('http2', true, 'webtransport_missing', 'poll_30s', 'REFUSAL probe: HTTP/2 outside blocked networks', false);
    perform pg_temp.e275_ok(j ->> 'refused' = 'http2_only_where_udp_is_blocked', 'the door keeps HTTP/2 for UDP-blocked networks only');
    -- REFUSAL 3: the Desk can not take HTTP/2
    j := public.transport_surface_set275('desk', array['http3', 'http2'], 'REFUSAL probe: the Desk is HTTP/3 only', false);
    perform pg_temp.e275_ok(j ->> 'refused' = 'desk_is_http3_only', 'the door keeps the Desk on HTTP/3 only');
    -- REFUSAL 4: the footer may never name the fallback
    j := public.transport_footer_set275(12, 'Fallback', 'HTTP/2 over TCP', 'transport_layer', false);
    perform pg_temp.e275_ok(j ->> 'refused' = 'the_fallback_is_never_on_the_footer', 'the door keeps HTTP/2 off the footer');
    -- REFUSAL 5: a direct write past the door is refused by the wall
    refused := false;
    perform set_config('anexo.e275_install', '', true);
    begin
      update public.transport_roads275 set use_when = 'webtransport_missing' where road = 'http2';
    exception when others then refused := true;
    end;
    perform pg_temp.e275_ok(refused, 'the wall refuses a write past the door');
    -- REFUSAL 6: a ledger line can not be changed
    refused := false;
    begin
      update public.transport_events275 set detail = '{"x":1}'::jsonb where seq = 1;
    exception when others then refused := true;
    end;
    perform pg_temp.e275_ok(refused, 'the ledger refuses a changed line');
    -- REFUSAL 7: a road is never deleted
    refused := false;
    begin
      delete from public.transport_roads275 where road = 'http1_1';
    exception when others then refused := true;
    end;
    perform pg_temp.e275_ok(refused, 'the wall refuses deleting a road');
    -- REFUSAL 8: the primary road can not be retired
    j := public.transport_road_retire275('webtransport', 'REFUSAL probe: the primary road must stay', false);
    perform pg_temp.e275_ok(j ->> 'refused' = 'primary_road_can_not_be_retired', 'the primary road can not be retired');
    -- a future technology: a new UDP road added through the door, one ledger line, then the chain still verifies
    before := (select count(*) from public.transport_events275);
    j := public.transport_road_add275('future_road', 4, 'udp', 'webtransport_missing', 'poll_30s', 'Selftest: a future technology added by a later E-file', true);
    perform pg_temp.e275_ok((j ->> 'ok')::boolean and (select count(*) from public.transport_events275) = before + 1, 'a future road is added with one ledger line');
    j := public.transport_road_add275('future_tcp', 5, 'tcp', 'webtransport_missing', 'poll_30s', 'REFUSAL probe: a TCP road outside blocked networks', false);
    perform pg_temp.e275_ok(j ->> 'refused' = 'tcp_only_where_udp_is_blocked', 'a new TCP road is refused outside UDP-blocked networks');
    perform pg_temp.e275_ok((public.transport_events_verify275() ->> 'ok')::boolean, 'the ledger still verifies after a change');
  end;
  raise exception using errcode = 'P0E75', message = 'E275 selftest passed (rolled back)';
exception when others then
  if sqlerrm <> 'E275 selftest passed (rolled back)' then raise; end if;
  raise notice 'E275 selftest passed';
end
$st$;
select set_config('anexo.e275_install', 'on', false);

-- 13) INSTALL LINE (SHA-256 AND SHA-512 of the law as it now stands) --------------------------------------------------------------------------------------
do $led$
declare m text;
begin
  m := (select string_agg(road || '|' || rank || '|' || use_when || '|' || row_sha256, ',' order by rank) from public.transport_roads275)
    || '#' || (select string_agg(surface || ':' || array_to_string(roads, '>'), ',' order by surface) from public.transport_surfaces275)
    || '#' || (select string_agg(what_sha256, ',' order by line_no) from public.transport_footer275);
  if not exists (select 1 from public.org_system_ledger225 where kind = 'transport.law275' and payload ->> 'law256' = encode(sha256(convert_to(m, 'UTF8')), 'hex')) then
    perform public.org_ledger_append225('transport.law275', 'E275', jsonb_build_object('what', 'transport road law: WebTransport, HTTP/3, HTTP/2 only where UDP is blocked; security always (his 24 Dec 2026 20:08 word)',
      'law256', encode(sha256(convert_to(m, 'UTF8')), 'hex'), 'law512', encode(sha512(convert_to(m, 'UTF8')), 'hex')));
  end if;
end
$led$;

select set_config('anexo.e275_install', '', false);
select set_config('check_function_bodies', 'on', false);
