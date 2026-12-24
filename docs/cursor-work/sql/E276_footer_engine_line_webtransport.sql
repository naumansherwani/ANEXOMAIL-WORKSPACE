
-- E276_footer_engine_line_webtransport.sql  (24 Dec 2026, AWAM, phase P12 AW-TRANSPORT-LAW, footer line 2)
-- HIS WORD (24 Dec 2026 20:47 PKT): "FOOTER PE BHI PRIMARY WEBTRANSPORT LIKHO FALLBACK HTTPS/3 ... FOOTER PE IS KO INTACT RAKHNA HAI SIRF
--   WEBSITE MAIN LIKHO YA BACKNED ENGINE TUM BAATAO KIS CATEGORY MAIN YEH ATA HAI". Decision (Claude): Backend Engine, because the Rust engine is
--   the program that serves both roads (WebTransport on UDP 3443 and the HTTP/3 calls); the Website line lists only the browser frontend.
--   Line 2 becomes: "Rust + Tokio + Axum engine · WebTransport primary, HTTP/3 fallback". Every other footer line stays word for word.
--   HTTP/2 is NEVER written on the footer (his 20:02 word, enforced by E275 constraint transport_footer275_no_http2 and the door).
-- E-SERIES-READ: E275 (transport_footer_set275 is the ONE door for a footer line; E275 is never edited; dry run first, then apply; its
--   ledger line footer.set carries SHA-256 AND SHA-512; transport_roads275 / transport_surfaces275 are the live roads the footer must agree
--   with; transport_audit275 and transport_guard275 are the walls this file stands on), E225 (org_ledger_append225 install line with both
--   hashes, org_ledger_verify225 checked in the self-audit), E269 (rights after the last function; live-text edit rules), E274 (a pin row walled
--   ENABLE ALWAYS so a later run can never move the founder's words back; second witness), E273 (one door, dry run first, property proof),
--   E65 (search_path pinned on every function, no anon execute), E222 / E223 (RESTRICTIVE deny for client roles, DDL guard pattern).
-- CONNECTED TO: E275 (door, roads, surfaces, ledger, audit), E225 (system ledger), E65 (sweep), E269 / E274 / E273 (patterns). The footer
--   line names only what the roads table really says: transport_footer_roads_agree276() refuses a footer that disagrees with the data.
-- SCHEMA-FIRST: E275_transport_road_law.sql (transport_footer275, transport_roads275, transport_surfaces275, transport_events275 and its door
--   transport_footer_set275), E225 (org_system_ledger225 kind, payload; org_ledger_append225; org_ledger_verify225); new table transport_footer_pin276 only.
-- ADVANCE-RESEARCH: [P12 AW-TRANSPORT-LAW] no new technology; the line names roads already live (P5 WebTransport, P6 HTTP/3; his pastes);
--   the web research of E275 (OONI HTTP/3, USENIX Security 2025 QUIC censorship, APNIC QUIC) stands: UDP is filtered in a few countries, so
--   HTTP/2 stays only there and is never on the footer.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E276.sql
-- FUTURE: E276 is never edited; a later footer change goes through transport_footer_set275 in a new E-file.

select set_config('anexo.e276_install', 'on', false);

-- 0) ACL RACE GUARD (rule 6 of the SQL law, 24 Dec 2026): every rights statement runs here and is retried on "tuple concurrently updated".
create or replace function pg_temp.e276_ddl(p_sql text) returns void language plpgsql as $f$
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

do $need$
begin
  if to_regprocedure('public.transport_footer_set275(integer,text,text,text,boolean)') is null then
    raise exception 'E276 needs E275 first (transport_footer_set275 missing); run the SQL line, it runs E275 before E276';
  end if;
end
$need$;

-- 1) THE PIN: the founder's words for line 2, one row, hashed by the database, walled so nothing can change or remove it.
create table if not exists public.transport_footer_pin276 (
  line_no      integer primary key,
  where_text   text not null,
  what_text    text not null,
  his_word     text not null,
  pin_sha256   text not null,
  pin_sha512   text not null,
  pinned_at    timestamptz not null default now(),
  constraint transport_footer_pin276_line check (line_no = 2),
  constraint transport_footer_pin276_where check (where_text = 'Backend Engine'),
  constraint transport_footer_pin276_order check (what_text like 'Rust + Tokio + Axum engine%' and position('WebTransport primary' in what_text) > 0
                                                  and position('HTTP/3 fallback' in what_text) > position('WebTransport primary' in what_text)),
  constraint transport_footer_pin276_no_http2 check (what_text !~* 'http/2|http2|http/1'),
  constraint transport_footer_pin276_hashes check (pin_sha256 ~ '^[0-9a-f]{64}$' and pin_sha512 ~ '^[0-9a-f]{128}$')
);

create or replace function public.transport_footer_pin_wall276() returns trigger
language plpgsql security definer set search_path = pg_catalog, public as $f$
begin
  if tg_op = 'INSERT' and current_setting('anexo.e276_install', true) = 'on' then
    new.pin_sha256 := encode(sha256(convert_to(new.where_text || '|' || new.what_text, 'UTF8')), 'hex');
    new.pin_sha512 := encode(sha512(convert_to(new.where_text || '|' || new.what_text, 'UTF8')), 'hex');
    return new;
  end if;
  raise exception 'E276: the footer pin is the founder''s word; it is never changed or removed (a new E-file writes a new pin)' using errcode = 'P0E76';
end
$f$;
drop trigger if exists transport_footer_pin276_wall on public.transport_footer_pin276;
create trigger transport_footer_pin276_wall before insert or update or delete on public.transport_footer_pin276
  for each row execute function public.transport_footer_pin_wall276();
alter table public.transport_footer_pin276 enable always trigger transport_footer_pin276_wall;
drop trigger if exists transport_footer_pin276_truncate on public.transport_footer_pin276;
create trigger transport_footer_pin276_truncate before truncate on public.transport_footer_pin276
  for each statement execute function public.transport_footer_pin_wall276();
alter table public.transport_footer_pin276 enable always trigger transport_footer_pin276_truncate;

do $rls$
begin
  perform pg_temp.e276_ddl('alter table public.transport_footer_pin276 enable row level security');
  perform pg_temp.e276_ddl('alter table public.transport_footer_pin276 force row level security');
  perform pg_temp.e276_ddl('drop policy if exists transport_footer_pin276_owner on public.transport_footer_pin276');
  perform pg_temp.e276_ddl('create policy transport_footer_pin276_owner on public.transport_footer_pin276 for all to current_user using (true) with check (true)');
  if exists (select 1 from pg_roles where rolname = 'anon') and exists (select 1 from pg_roles where rolname = 'authenticated') then
    perform pg_temp.e276_ddl('drop policy if exists transport_footer_pin276_deny on public.transport_footer_pin276');
    perform pg_temp.e276_ddl('create policy transport_footer_pin276_deny on public.transport_footer_pin276 as restrictive for all to anon, authenticated using (false) with check (false)');
  end if;
end
$rls$;

insert into public.transport_footer_pin276 (line_no, where_text, what_text, his_word, pin_sha256, pin_sha512)
select 2, 'Backend Engine', 'Rust + Tokio + Axum engine · WebTransport primary, HTTP/3 fallback',
       'FOOTER PE BHI PRIMARY WEBTRANSPORT LIKHO FALLBACK HTTPS/3 (24 Dec 2026 20:47 PKT)', repeat('0', 64), repeat('0', 128)
where not exists (select 1 from public.transport_footer_pin276 where line_no = 2);

-- 2) THE CHANGE: through the ONE door of E275, dry run first, then apply (one footer.set line on the SHA-256 AND SHA-512 ledger).
do $set$
declare d jsonb; a jsonb; p public.transport_footer_pin276%rowtype;
begin
  perform pg_advisory_xact_lock(hashtext('anexo.e276_footer'));
  -- PARITY: every other footer line is fingerprinted before the change and must be byte for byte the same after it
  create temp table if not exists e276_before (line_no int primary key, h512 text) on commit drop;
  delete from e276_before;
  insert into e276_before select line_no, encode(sha512(convert_to(where_text || '|' || what_text || '|' || applies, 'UTF8')), 'hex')
    from public.transport_footer275 where line_no <> 2;
  select * into p from public.transport_footer_pin276 where line_no = 2;
  d := public.transport_footer_set275(2, p.where_text, p.what_text, 'every_road', false);
  if not coalesce((d ->> 'ok')::boolean, false) then raise exception 'E276: the dry run of the footer door refused: %', d; end if;
  a := public.transport_footer_set275(2, p.where_text, p.what_text, 'every_road', true);
  if not coalesce((a ->> 'ok')::boolean, false) then raise exception 'E276: the footer door refused: %', a; end if;
  if exists (select 1 from e276_before b left join public.transport_footer275 f on f.line_no = b.line_no
              where f.line_no is null or b.h512 <> encode(sha512(convert_to(f.where_text || '|' || f.what_text || '|' || f.applies, 'UTF8')), 'hex')) then
    raise exception 'E276 parity: a footer line other than line 2 changed; the founder said every other line stays word for word (refused)';
  end if;
end
$set$;

-- 3) DRIFT and PROPERTY: the live footer row equals the pin; the whole footer keeps 11 lines and never names HTTP/2 or HTTP/1.
create or replace function public.transport_footer_drift276() returns table(what text, detail text)
language sql stable security definer set search_path = pg_catalog, public as $f$
  select 'footer line 2 is not the founder''s pinned words', coalesce(f.what_text, '(missing)')
    from public.transport_footer_pin276 p left join public.transport_footer275 f on f.line_no = p.line_no
   where f.what_text is distinct from p.what_text or f.where_text is distinct from p.where_text
  union all
  select 'the pin hash is not the database''s own', p.line_no::text from public.transport_footer_pin276 p
   where p.pin_sha256 <> encode(sha256(convert_to(p.where_text || '|' || p.what_text, 'UTF8')), 'hex')
      or p.pin_sha512 <> encode(sha512(convert_to(p.where_text || '|' || p.what_text, 'UTF8')), 'hex')
  union all
  select 'the footer is not 11 lines', count(*)::text from public.transport_footer275 having count(*) <> 11
  union all
  select 'a footer line names the fallback', f.line_no::text from public.transport_footer275 f where f.what_text ~* 'http/2|http2|http/1'
$f$;

create or replace function public.transport_footer_property276() returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object(
    'lines', (select count(*) from public.transport_footer275),
    'no_fallback', not exists (select 1 from public.transport_footer275 where what_text ~* 'http/2|http2|http/1'),
    'webtransport_before_http3', (select position('WebTransport primary' in what_text) between 1 and position('HTTP/3 fallback' in what_text) - 1
                                   from public.transport_footer275 where line_no = 2),
    'drift', (select count(*) from public.transport_footer_drift276()))
$f$;

-- 3b) THE FOOTER MUST AGREE WITH THE LIVE ROADS (E275 data): the line says WebTransport primary, HTTP/3 fallback; the roads table and the
--     signed-in surface must say the same, HTTP/1.1 and WebSocket must stay forbidden, and every allowed road keeps TLS 1.3 + AES-256 + X25519MLKEM768.
--     transport_security_ok275 also accepts a client that negotiated classic X25519 (an old browser still connects); the server's FIRST
--     group is checked here exactly (kx_first = X25519MLKEM768), the same as the E275 table constraint, so a later file can never read it looser.
create or replace function public.transport_footer_roads_agree276() returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  with r as (select * from public.transport_roads275 where retired_at is null)
  select jsonb_build_object(
    'webtransport_primary', exists (select 1 from r where road = 'webtransport' and allowed and use_when = 'primary' and carrier = 'udp' and rank = 1),
    'http3_fallback', exists (select 1 from r where road = 'http3' and allowed and use_when = 'webtransport_missing' and carrier = 'udp' and rank = 2),
    'app_order', coalesce((select roads[1] = 'webtransport' and roads[2] = 'http3' from public.transport_surfaces275 where surface = 'app'), false),
    'http1_1_forbidden', not exists (select 1 from r where road = 'http1_1' and allowed),
    'websocket_forbidden', not exists (select 1 from r where road = 'websocket' and allowed),
    'security_every_road', not exists (select 1 from r where allowed and not (public.transport_security_ok275(tls_min, cipher, kx_first) and kx_first = 'X25519MLKEM768')),
    'agree', exists (select 1 from r where road = 'webtransport' and allowed and use_when = 'primary' and carrier = 'udp' and rank = 1)
             and exists (select 1 from r where road = 'http3' and allowed and use_when = 'webtransport_missing' and carrier = 'udp' and rank = 2)
             and coalesce((select roads[1] = 'webtransport' and roads[2] = 'http3' from public.transport_surfaces275 where surface = 'app'), false)
             and not exists (select 1 from r where road in ('http1_1', 'websocket') and allowed)
             and not exists (select 1 from r where allowed and not (public.transport_security_ok275(tls_min, cipher, kx_first) and kx_first = 'X25519MLKEM768')))
$f$;

-- 3c) SELF-AUDIT: walls ENABLE ALWAYS, forced RLS, RESTRICTIVE deny, drift EMPTY, roads agree, E275 audit, E225 ledger, the DDL guard.
create or replace function public.transport_footer_audit276() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare walls int; forced boolean; deny int; drift int; agree jsonb; a275 jsonb; l225 jsonb; guard boolean;
begin
  select count(*) into walls from pg_trigger where tgname in ('transport_footer_pin276_wall', 'transport_footer_pin276_truncate') and tgenabled = 'A';
  select c.relrowsecurity and c.relforcerowsecurity into forced from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relname = 'transport_footer_pin276';
  select count(*) into deny from pg_policy where polname = 'transport_footer_pin276_deny' and not polpermissive;
  select count(*) into drift from public.transport_footer_drift276();
  agree := public.transport_footer_roads_agree276();
  a275 := public.transport_audit275();
  l225 := case when to_regprocedure('public.org_ledger_verify225()') is not null then public.org_ledger_verify225() else '{"ok": null}'::jsonb end;
  select exists (select 1 from pg_event_trigger where evtname = 'transport_footer_ddl276' and evtenabled <> 'D') into guard;
  return jsonb_build_object('walls_always', walls, 'forced_rls', coalesce(forced, false), 'restrictive_deny', deny, 'drift', drift,
    'roads_agree', agree, 'e275_audit_ok', (a275 ->> 'all_ok')::boolean, 'e225_ledger_ok', (l225 ->> 'ok')::boolean, 'ddl_guard', guard,
    'all_ok', walls = 2 and coalesce(forced, false) and deny >= case when exists (select 1 from pg_roles where rolname = 'anon') then 1 else 0 end
              and drift = 0 and (agree ->> 'agree')::boolean and coalesce((a275 ->> 'all_ok')::boolean, false)
              and coalesce((l225 ->> 'ok')::boolean, true) and guard);
end
$f$;

-- 3d) DDL GUARD: a wall switched off, forced RLS dropped, the order or no-HTTP/2 rule of the pin dropped, or the pin and its doors dropped = refused.
create or replace function public.transport_footer_guard276() returns event_trigger
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare r record; bad text := null;
begin
  if coalesce(current_setting('anexo.e276_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ 'public\.transport_footer_pin276' or r.object_identity ~ 'transport_footer_pin276_(wall|truncate|order|no_http2|deny)'
         or r.object_identity ~ 'public\.transport_footer_(pin_wall|drift|property|roads_agree|audit)276' then
        bad := r.object_identity; exit;
      end if;
    end loop;
  else
    if exists (select 1 from pg_trigger where tgname in ('transport_footer_pin276_wall', 'transport_footer_pin276_truncate') and tgenabled <> 'A') then
      bad := 'the footer pin wall is no longer ENABLE ALWAYS';
    elsif exists (select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'public'
                   and c.relname = 'transport_footer_pin276' and not (c.relrowsecurity and c.relforcerowsecurity)) then
      bad := 'forced row level security of the footer pin was switched off';
    elsif (select count(*) from pg_constraint where conname in ('transport_footer_pin276_order', 'transport_footer_pin276_no_http2')) <> 2 then
      bad := 'the order rule or the no-HTTP/2 rule of the footer pin was dropped';
    end if;
  end if;
  if bad is not null then
    raise exception 'E276 guard: % (refused)', bad using errcode = 'P0E77';
  end if;
end
$f$;

do $et$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'transport_footer_ddl276') then
    begin
      create event trigger transport_footer_ddl276 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'DROP TRIGGER', 'DROP POLICY')
        execute function public.transport_footer_guard276();
    exception when insufficient_privilege then raise notice 'E276: the database owner may not create event triggers here; the wall and constraints still stand';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'transport_footer_ddl276_drop') then
    begin
      create event trigger transport_footer_ddl276_drop on sql_drop execute function public.transport_footer_guard276();
    exception when insufficient_privilege then raise notice 'E276: the drop guard needs the database owner';
    end;
  end if;
  -- a guard that somebody switched off is switched back on by this file (repair, never a silent gap)
  if exists (select 1 from pg_event_trigger where evtname = 'transport_footer_ddl276' and evtenabled = 'D') then
    execute 'alter event trigger transport_footer_ddl276 enable always';
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'transport_footer_ddl276_drop' and evtenabled = 'D') then
    execute 'alter event trigger transport_footer_ddl276_drop enable always';
  end if;
end
$et$;

-- 4) RIGHTS (after the last function): no client role may read or run anything of E276; service_role reads.
do $acl$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^transport_footer_.*276$' loop
    perform pg_temp.e276_ddl(format('revoke all on function %s from public', f));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e276_ddl(format('revoke all on function %s from anon', f)); end if;
    if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.e276_ddl(format('revoke all on function %s from authenticated', f)); end if;
  end loop;
  perform pg_temp.e276_ddl('revoke all on table public.transport_footer_pin276 from public');
  if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e276_ddl('revoke all on table public.transport_footer_pin276 from anon'); end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.e276_ddl('revoke all on table public.transport_footer_pin276 from authenticated'); end if;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    perform pg_temp.e276_ddl('revoke all on table public.transport_footer_pin276 from service_role');
    perform pg_temp.e276_ddl('grant select on table public.transport_footer_pin276 to service_role');
    perform pg_temp.e276_ddl('grant execute on function public.transport_footer_drift276() to service_role');
    perform pg_temp.e276_ddl('grant execute on function public.transport_footer_property276() to service_role');
    perform pg_temp.e276_ddl('grant execute on function public.transport_footer_roads_agree276() to service_role');
    perform pg_temp.e276_ddl('grant execute on function public.transport_footer_audit276() to service_role');
  end if;
end
$acl$;

-- 5) SELFTEST (refusals included; the refusals run inside sub-blocks and change nothing)
create or replace function pg_temp.e276_ok(b boolean, what text) returns void language plpgsql as $f$
begin
  if not coalesce(b, false) then raise exception 'E276 selftest failed: %', what; end if;
end
$f$;
do $st$
declare j jsonb; refused boolean;
begin
  perform pg_temp.e276_ok(not exists (select 1 from public.transport_footer_drift276()), 'the drift census is empty');
  perform pg_temp.e276_ok((select what_text from public.transport_footer275 where line_no = 2) = 'Rust + Tokio + Axum engine · WebTransport primary, HTTP/3 fallback', 'footer line 2 carries the founder''s words');
  perform pg_temp.e276_ok((public.transport_footer_property276() ->> 'lines')::int = 11, 'the footer keeps 11 lines');
  perform pg_temp.e276_ok((public.transport_footer_property276() ->> 'no_fallback')::boolean, 'the footer never names HTTP/2 or HTTP/1');
  perform pg_temp.e276_ok((public.transport_footer_property276() ->> 'webtransport_before_http3')::boolean, 'WebTransport primary comes before HTTP/3 fallback');
  perform pg_temp.e276_ok((select what_text from public.transport_footer275 where line_no = 1) = 'A Rust WebAssembly kernel verifies every answer', 'line 1 is untouched');
  perform pg_temp.e276_ok((select count(*) from public.transport_events275 where kind = 'footer.set') >= 1, 'the change is a footer.set line on the ledger');
  perform pg_temp.e276_ok((public.transport_events_verify275() ->> 'ok')::boolean, 'the ledger still verifies with SHA-256 AND SHA-512');
  perform pg_temp.e276_ok((public.transport_footer_roads_agree276() ->> 'agree')::boolean, 'the footer line agrees with the live roads of E275');
  perform pg_temp.e276_ok((public.transport_footer_audit276() ->> 'drift')::int = 0 and (public.transport_footer_audit276() ->> 'walls_always')::int = 2, 'self-audit: walls ENABLE ALWAYS and drift empty');
  perform pg_temp.e276_ok(not has_table_privilege('public', 'public.transport_footer_pin276', 'select'), 'PUBLIC has no right on the pin');
  j := public.transport_footer_set275(2, 'Backend Engine', 'Rust engine with HTTP/2 fallback', 'every_road', false);
  perform pg_temp.e276_ok(j ->> 'refused' = 'the_fallback_is_never_on_the_footer', 'the door refuses HTTP/2 on the footer');
  j := public.transport_footer_set275(99, 'Backend Engine', 'x engine', 'every_road', false);
  perform pg_temp.e276_ok(j ->> 'refused' = 'line_1_to_40', 'the door refuses a line outside 1 to 40');
  refused := false;
  begin
    perform set_config('anexo.e276_install', 'off', true);
    update public.transport_footer_pin276 set what_text = what_text || ' ' where line_no = 2;
  exception when sqlstate 'P0E76' then refused := true;
  end;
  perform pg_temp.e276_ok(refused, 'the pin wall refuses a change of the founder''s words');
  refused := false;
  begin
    delete from public.transport_footer_pin276 where line_no = 2;
  exception when sqlstate 'P0E76' then refused := true;
  end;
  perform pg_temp.e276_ok(refused, 'the pin wall refuses removing the founder''s words');
  if exists (select 1 from pg_event_trigger where evtname = 'transport_footer_ddl276') then
    perform set_config('anexo.e276_install', 'off', true);  -- outside the sub-block: a rolled-back sub-block also rolls back a setting
    refused := false;
    begin
      alter table public.transport_footer_pin276 disable trigger transport_footer_pin276_wall;
    exception when sqlstate 'P0E77' then refused := true;
    end;
    perform pg_temp.e276_ok(refused, 'the DDL guard refuses switching the pin wall off');
  end if;
  perform set_config('anexo.e276_install', 'on', true);
end
$st$;

-- 6) INSTALL LINE on the E225 system ledger (both hashes of the pinned words), once per pin.
do $inst$
declare h256 text; h512 text;
begin
  select pin_sha256, pin_sha512 into h256, h512 from public.transport_footer_pin276 where line_no = 2;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is not null
     and not exists (select 1 from public.org_system_ledger225 where kind = 'transport.footer276' and payload ->> 'pin256' = h256) then
    perform public.org_ledger_append225('transport.footer276', 'E276', jsonb_build_object(
      'what', 'footer Backend Engine line: WebTransport primary, HTTP/3 fallback (his 24 Dec 2026 20:47 word)', 'pin256', h256, 'pin512', h512));
  end if;
end
$inst$;

select set_config('anexo.e276_install', 'off', false);
