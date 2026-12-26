
-- E280_footer_versions_law.sql  (25 Dec 2026, AWAM, phase P7 K11.1 with the P12 AW-TRANSPORT-LAW footer law)
-- HIS WORD (25 Dec 2026 09:10 PKT, copied): "Built with * Built into your browser: A Rust WebAssembly kernel verifies every answer ... Advance Network Layer:
--   WebTransport · QUIC · HTTP/3 · Media over QUIC (IETF MoQ) · Message Signatures with Verified Hashes (RFC 9421) · IETF WIMSE ... (yeh ek ek word
--   footer main aye ga." Lines 1 and 3 change to his words; lines 4 to 13 stay as E279 wrote them (his 07:37 word). Line 2 stays the E276 pin
--   word for word ("WebTransport primary, HTTP/3 fallback"): his own 24 Dec 20:47 pin is walled ENABLE ALWAYS and its CHECK requires that exact text;
--   moving it needs his separate word (told to him).
-- E-SERIES-READ: E275 (transport_footer_set275 is the ONE door for a footer line, dry run first, footer.set ledger line with SHA-256 AND SHA-512;
--   E275 never edited), E276 (transport_footer_pin276: line 2 is walled, so this file proves line 2 is still the pin), E279 (attach_footer_lines279
--   held his 07:37 thirteen lines and every E279/E275/E276 check reads the count from it; it now follows the newest version below, so those checks
--   keep working without editing an installed file), E225 (org_ledger_append225 install line with both hashes), E274 (founder words walled so a
--   later run never moves them back), E269 (rights after the last function, live-text rules), E222 / E223 (RESTRICTIVE deny, DDL guard).
-- SCHEMA-FIRST: E275_transport_road_law.sql (transport_footer275, transport_events275, transport_footer_set275), E276 (transport_footer_pin276),
--   E279 (attach_footer_lines279, attach_footer_count279); new table footer_versions280 only.
-- ADVANCE-RESEARCH: [P12 AW-TRANSPORT-LAW] no new technology; every footer version is kept as a tamper-evident chain (RFC 9162 idea of an
--   append-only log: each version names the SHA-256 and SHA-512 of the version before it), so the history of what the site promised is provable.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E280.sql
-- FUTURE: E280 is never edited; a later footer word is a new E-file that writes a new version row through footer_version_put280.

select set_config('anexo.e280_install', 'on', false);

-- 0) ACL RACE GUARD (rule 6 of the SQL law): every rights statement runs here and is retried on "tuple concurrently updated".
create or replace function pg_temp.e280_ddl(p_sql text) returns void language plpgsql as $f$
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
  if to_regprocedure('public.transport_footer_set275(integer,text,text,text,boolean)') is null or to_regprocedure('public.attach_footer_lines279()') is null then
    raise exception 'E280 needs E275 and E279 first; run the SQL line, it runs them in number order';
  end if;
end
$need$;

-- 1) HIS NEWEST FOOTER (25 Dec 2026 09:10 word), thirteen lines as data.
create or replace function public.footer_lines280() returns table (line_no integer, where_text text, what_text text, applies text)
language sql immutable set search_path = pg_catalog as $f$
  values
    (1, 'Built into your browser', 'A Rust WebAssembly kernel verifies every answer', 'every_road'),
    (2, 'Backend Engine', 'Rust + Tokio + Axum engine · WebTransport primary, HTTP/3 fallback', 'every_road'),
    (3, 'Advance Network Layer', 'WebTransport · QUIC · HTTP/3 · Media over QUIC (IETF MoQ) · Message Signatures with Verified Hashes (RFC 9421) · IETF WIMSE', 'webtransport'),
    (4, 'Transport security', 'TLS 1.3 with AES-256-GCM · X25519MLKEM768 post-quantum key exchange', 'transport_layer'),
    (5, 'Signatures', 'Ed25519 + ML-DSA hybrid signatures · OpenPGP PQC (RFC 9980)', 'every_road'),
    (6, 'Cryptographic proofs', 'SHA-256 + SHA-512 hash chains · Dual-signed responses (Ed25519 + ML-DSA-65) · Merkle logs (RFC 9162)', 'every_road'),
    (7, 'Mail keys', 'Key transparency log, checked on your own device · both key signatures checked (ML-DSA + EdDSA)', 'mail'),
    (8, 'Mail trust', 'MTA-STS · DMARC (RFC 9989)', 'mail'),
    (9, 'Sessions', 'Passkeys · DBSC device-bound sessions', 'sessions'),
    (10, 'Data', 'PostgreSQL 17 row-level security · Append-only audit tables', 'data_side'),
    (11, 'Website', 'React 19 · TypeScript · TanStack Router · Vite 8 · Tailwind CSS 4 · Radix / shadcn · Framer Motion · GSAP · Three.js with 3D Cinematic Frontend', 'website'),
    (12, 'Files', 'Hetzner Storage Box for attachments · ClamAV virus scanning', 'data_side'),
    (13, 'ANEXOCHAT TECHNOLOGY', 'Strict capability gate · WebCodecs · AV1 · Opus · MLS (RFC 9420 PQ, X25519MLKEM768) · SFrame (RFC 9605) · MLS state sync & offline recovery · Dual-signed delivery receipt hash chain · Coming soon', 'webtransport')
$f$;

-- The E279 list now follows the newest version (same signature), so every check that reads attach_footer_lines279() reads his newest word.
create or replace function public.attach_footer_lines279() returns table (line_no integer, where_text text, what_text text, applies text)
language sql immutable set search_path = pg_catalog, public as $f$ select * from public.footer_lines280() $f$;

create or replace function public.footer_lines_sha280(p_algo text) returns text language sql immutable set search_path = pg_catalog, public as $f$
  select encode(case when p_algo = 'sha512' then sha512(convert_to(t, 'UTF8')) else sha256(convert_to(t, 'UTF8')) end, 'hex')
    from (select string_agg(line_no::text || '|' || where_text || '|' || what_text, E'\n' order by line_no) as t from public.footer_lines280()) x
$f$;

-- 2) THE VERSION CHAIN: every footer the site has carried, append-only, each row chained to the one before (SHA-256 AND SHA-512, checked when written).
create table if not exists public.footer_versions280 (
  seq           bigint primary key,
  at            timestamptz not null default now(),
  his_word      text not null,
  lines         jsonb not null,
  lines_sha256  text not null,
  lines_sha512  text not null,
  prev_sha256   text,
  prev_sha512   text,
  row_sha256    text not null,
  row_sha512    text not null,
  constraint footer_versions280_seq    check (seq >= 1),
  constraint footer_versions280_word   check (length(his_word) between 10 and 2000),
  constraint footer_versions280_lines  check (jsonb_typeof(lines) = 'array' and jsonb_array_length(lines) between 1 and 40),
  constraint footer_versions280_hashes check (lines_sha256 ~ '^[0-9a-f]{64}$' and lines_sha512 ~ '^[0-9a-f]{128}$' and row_sha256 ~ '^[0-9a-f]{64}$' and row_sha512 ~ '^[0-9a-f]{128}$'),
  constraint footer_versions280_prev   check ((seq = 1) = (prev_sha256 is null) and (prev_sha256 is null) = (prev_sha512 is null)),
  constraint footer_versions280_no_http2 check (lines::text !~* 'http/2|http2|http/1')
);

create or replace function public.footer_version_row280(p_seq bigint, p_word text, p_l256 text, p_l512 text, p_p256 text, p_p512 text, p_algo text)
returns text language sql immutable set search_path = pg_catalog as $f$
  select encode(case when p_algo = 'sha512' then sha512(convert_to(x, 'UTF8')) else sha256(convert_to(x, 'UTF8')) end, 'hex')
    from (select concat_ws('|', 'anexo-footer-v280', p_seq::text, p_word, p_l256, p_l512, coalesce(p_p256, '-'), coalesce(p_p512, '-')) as x) y
$f$;

create or replace function public.footer_versions_wall280() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
declare last public.footer_versions280;
begin
  if tg_op = 'TRUNCATE' then raise exception 'footer_versions280 may not be truncated (refused)' using errcode = 'P0E80'; end if;
  if tg_op <> 'INSERT' then raise exception 'footer_versions280: a footer version is never changed or removed (refused: %)', lower(tg_op) using errcode = 'P0E80'; end if;
  if coalesce(current_setting('anexo.e280_door', true), '') <> 'on' then
    raise exception 'footer_versions280: a version is written only through its door (refused)' using errcode = 'P0E80';
  end if;
  select * into last from public.footer_versions280 order by seq desc limit 1;
  if new.seq <> coalesce(last.seq, 0) + 1 or new.prev_sha256 is distinct from last.row_sha256 or new.prev_sha512 is distinct from last.row_sha512 then
    raise exception 'footer_versions280: the chain does not follow the last version (refused)' using errcode = 'P0E80';
  end if;
  if new.row_sha256 <> public.footer_version_row280(new.seq, new.his_word, new.lines_sha256, new.lines_sha512, new.prev_sha256, new.prev_sha512, 'sha256')
     or new.row_sha512 <> public.footer_version_row280(new.seq, new.his_word, new.lines_sha256, new.lines_sha512, new.prev_sha256, new.prev_sha512, 'sha512') then
    raise exception 'footer_versions280: the row hashes are not the database''s own (refused)' using errcode = 'P0E80';
  end if;
  return new;
end
$f$;
drop trigger if exists footer_versions280_wall on public.footer_versions280;
create trigger footer_versions280_wall before insert or update or delete on public.footer_versions280 for each row execute function public.footer_versions_wall280();
drop trigger if exists footer_versions280_truncate on public.footer_versions280;
create trigger footer_versions280_truncate before truncate on public.footer_versions280 for each statement execute function public.footer_versions_wall280();
alter table public.footer_versions280 enable always trigger footer_versions280_wall;
alter table public.footer_versions280 enable always trigger footer_versions280_truncate;

do $rls$
begin
  perform pg_temp.e280_ddl('alter table public.footer_versions280 enable row level security');
  perform pg_temp.e280_ddl('alter table public.footer_versions280 force row level security');
  perform pg_temp.e280_ddl('drop policy if exists footer_versions280_owner on public.footer_versions280');
  perform pg_temp.e280_ddl('create policy footer_versions280_owner on public.footer_versions280 for all to current_user using (true) with check (true)');
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    perform pg_temp.e280_ddl('drop policy if exists footer_versions280_deny on public.footer_versions280');
    perform pg_temp.e280_ddl('create policy footer_versions280_deny on public.footer_versions280 as restrictive for all to anon, authenticated using (false) with check (false)');
  end if;
end
$rls$;

-- 3) THE DOOR (IDEMPOTENT: the same footer twice writes nothing; a lock keeps two runs apart). Dry run by default.
create or replace function public.footer_version_put280(p_word text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public as $f$
declare last public.footer_versions280; l256 text := public.footer_lines_sha280('sha256'); l512 text := public.footer_lines_sha280('sha512'); s bigint;
begin
  if p_word is null or length(p_word) < 10 then return jsonb_build_object('ok', false, 'error', 'word_too_short'); end if;
  perform pg_advisory_xact_lock(hashtextextended('anexo.footer_versions280', 0));
  select * into last from public.footer_versions280 order by seq desc limit 1;
  if last.seq is not null and last.lines_sha256 = l256 and last.lines_sha512 = l512 then return jsonb_build_object('ok', true, 'action', 'same', 'seq', last.seq); end if;
  s := coalesce(last.seq, 0) + 1;
  if not coalesce(p_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'next_seq', s, 'lines_sha256', l256); end if;
  perform set_config('anexo.e280_door', 'on', true);
  insert into public.footer_versions280 (seq, his_word, lines, lines_sha256, lines_sha512, prev_sha256, prev_sha512, row_sha256, row_sha512)
  values (s, p_word, (select jsonb_agg(jsonb_build_array(f.line_no, f.where_text, f.what_text) order by f.line_no) from public.footer_lines280() f), l256, l512,
          last.row_sha256, last.row_sha512,
          public.footer_version_row280(s, p_word, l256, l512, last.row_sha256, last.row_sha512, 'sha256'),
          public.footer_version_row280(s, p_word, l256, l512, last.row_sha256, last.row_sha512, 'sha512'));
  perform set_config('anexo.e280_door', '', true);
  return jsonb_build_object('ok', true, 'action', 'written', 'seq', s, 'lines_sha256', l256);
end
$f$;

create or replace function public.footer_versions_verify280() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r public.footer_versions280; p256 text; p512 text; n bigint := 0;
begin
  for r in select * from public.footer_versions280 order by seq loop
    n := n + 1;
    if r.seq <> n or r.prev_sha256 is distinct from p256 or r.prev_sha512 is distinct from p512
       or r.row_sha256 <> public.footer_version_row280(r.seq, r.his_word, r.lines_sha256, r.lines_sha512, r.prev_sha256, r.prev_sha512, 'sha256')
       or r.row_sha512 <> public.footer_version_row280(r.seq, r.his_word, r.lines_sha256, r.lines_sha512, r.prev_sha256, r.prev_sha512, 'sha512') then
      return jsonb_build_object('ok', false, 'broken_at', r.seq);
    end if;
    p256 := r.row_sha256; p512 := r.row_sha512;
  end loop;
  return jsonb_build_object('ok', true, 'versions', n);
end
$f$;

-- 4) WRITE HIS FOOTER through the E275 door: only lines whose words changed, dry run first; then PARITY and the version row.
do $foot$
declare f record; d jsonb; a jsonb; changed int := 0;
begin
  perform pg_advisory_xact_lock(hashtext('anexo.e279_footer'));
  -- his 26 Dec 2026 08:13 word ("SUPABASE MAIN POSTGRES 17 KI UPDATE AYE THI ... YEH UPDATE FOOTER PE BHI KERO"): the Data line names the PostgreSQL major version,
  -- and the database refuses to write a version it does not run (a footer word is a promise: it must be true on this very database)
  if exists (select 1 from public.footer_lines280() where line_no = 10 and what_text ~ 'PostgreSQL [0-9]+'
              and substring(what_text from 'PostgreSQL ([0-9]+)')::int <> current_setting('server_version_num')::int / 10000) then
    raise exception 'E280: the Data line names PostgreSQL % but this database runs %, refused',
      (select substring(what_text from 'PostgreSQL ([0-9]+)') from public.footer_lines280() where line_no = 10), current_setting('server_version');
  end if;
  for f in select n.* from public.footer_lines280() n left join public.transport_footer275 t using (line_no)
            where t.line_no is null or t.where_text is distinct from n.where_text or t.what_text is distinct from n.what_text order by 1 loop
    d := public.transport_footer_set275(f.line_no, f.where_text, f.what_text, f.applies, false);
    if not coalesce((d ->> 'ok')::boolean, false) then raise exception 'E280: the dry run of the footer door refused line %: %', f.line_no, d; end if;
    a := public.transport_footer_set275(f.line_no, f.where_text, f.what_text, f.applies, true);
    if not coalesce((a ->> 'ok')::boolean, false) then raise exception 'E280: the footer door refused line %: %', f.line_no, a; end if;
    changed := changed + 1;
  end loop;
  -- PARITY: the record is exactly his newest thirteen lines, and line 2 is still the E276 pin
  if exists (select 1 from public.transport_footer275 t full join public.footer_lines280() l using (line_no)
              where t.line_no is null or l.line_no is null or t.where_text is distinct from l.where_text or t.what_text is distinct from l.what_text) then
    raise exception 'E280 parity: the footer record is not his newest thirteen lines (refused)';
  end if;
  if exists (select 1 from public.transport_footer_pin276 p join public.footer_lines280() l using (line_no) where l.what_text is distinct from p.what_text) then
    raise exception 'E280 parity: line 2 is not the E276 pin (refused)';
  end if;
  perform public.footer_version_put280('his 25 Dec 2026 07:37 and 09:10 words: the footer in his order, lines 1 and 3 in his newest words', true);
  raise notice 'E280: % footer line(s) changed through the E275 door', changed;
end
$foot$;

-- 5) DRIFT CENSUS and SELF-AUDIT.
create or replace function public.footer_drift280() returns table (what text, n bigint) language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare c bigint;
begin
  select count(*) into c from public.transport_footer275 t full join public.footer_lines280() l using (line_no)
   where t.line_no is null or l.line_no is null or t.where_text is distinct from l.where_text or t.what_text is distinct from l.what_text;
  if c > 0 then what := 'footer_record_not_his_newest_words'; n := c; return next; end if;
  if not (public.footer_versions_verify280() ->> 'ok')::boolean then what := 'footer_version_chain_broken'; n := 1; return next; end if;
  if not exists (select 1 from public.footer_versions280 where lines_sha256 = public.footer_lines_sha280('sha256')) then what := 'newest_footer_has_no_version_row'; n := 1; return next; end if;
  select count(*) into c from pg_trigger where tgname in ('footer_versions280_wall', 'footer_versions280_truncate') and tgenabled <> 'A';
  if c > 0 then what := 'footer_version_wall_not_always'; n := c; return next; end if;
  select count(*) into c from pg_class where oid = 'public.footer_versions280'::regclass and not (relrowsecurity and relforcerowsecurity);
  if c > 0 then what := 'footer_versions_rls_not_forced'; n := c; return next; end if;
end
$f$;

create or replace function public.footer_audit280() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('drift_empty', not exists (select 1 from public.footer_drift280()), 'chain', public.footer_versions_verify280(),
                            'lines', (select count(*) from public.footer_lines280()), 'line2_is_pin', exists (select 1 from public.transport_footer_pin276 p join public.footer_lines280() l using (line_no) where l.what_text = p.what_text))
$f$;

-- 6) DDL GUARD: the version table, its walls, forced RLS and its door can not be dropped or switched off outside this install.
create or replace function public.footer_guard280() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare r record;
begin
  if coalesce(current_setting('anexo.e280_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ 'footer_(versions|version_put|versions_wall|versions_verify|lines)280' then
        raise exception 'E280 guard: % may not be dropped (refused)', r.object_identity using errcode = 'P0E80';
      end if;
    end loop;
  elsif exists (select 1 from pg_trigger where tgname in ('footer_versions280_wall', 'footer_versions280_truncate') and tgenabled <> 'A')
     or exists (select 1 from pg_class where oid = to_regclass('public.footer_versions280') and not (relrowsecurity and relforcerowsecurity)) then
    raise exception 'E280 guard: the footer version walls stay ENABLE ALWAYS and row level security stays forced (refused)' using errcode = 'P0E80';
  end if;
end
$f$;
do $g$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'footer_ddl280') then
    begin
      create event trigger footer_ddl280 on ddl_command_end when tag in ('ALTER TABLE', 'DROP TRIGGER', 'ALTER TRIGGER') execute function public.footer_guard280();
    exception when insufficient_privilege then raise notice 'E280: event triggers are not allowed for this role; walls and forced RLS still stand';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'footer_ddl280_drop') then
    begin
      create event trigger footer_ddl280_drop on sql_drop execute function public.footer_guard280();
    exception when insufficient_privilege then null;
    end;
  end if;
  -- a guard switched off earlier is switched back on by every run of this file (reverse test, 25 Dec)
  if exists (select 1 from pg_event_trigger where evtname = 'footer_ddl280') then execute 'alter event trigger footer_ddl280 enable always'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'footer_ddl280_drop') then execute 'alter event trigger footer_ddl280_drop enable always'; end if;
end
$g$;

-- 7) RIGHTS (after the last function): nothing for clients; the service role reads the audit.
do $r$
declare f text;
begin
  perform pg_temp.e280_ddl('revoke all on table public.footer_versions280 from public');
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    perform pg_temp.e280_ddl('revoke all on table public.footer_versions280 from anon, authenticated');
  end if;
  foreach f in array array['public.footer_lines280()', 'public.footer_lines_sha280(text)', 'public.footer_version_row280(bigint,text,text,text,text,text,text)',
                           'public.footer_version_put280(text,boolean)', 'public.footer_versions_verify280()', 'public.footer_drift280()', 'public.footer_audit280()',
                           'public.attach_footer_lines279()'] loop
    perform pg_temp.e280_ddl('revoke all on function ' || f || ' from public');
    if exists (select 1 from pg_roles where rolname = 'authenticated') then perform pg_temp.e280_ddl('revoke all on function ' || f || ' from anon, authenticated'); end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    perform pg_temp.e280_ddl('grant execute on function public.footer_audit280() to service_role');
    perform pg_temp.e280_ddl('grant execute on function public.footer_drift280() to service_role');
  end if;
end
$r$;

-- 8) SELFTEST (rolled back): facts and REFUSALS.
create or replace function pg_temp.e280_ok(c boolean, what text) returns void language plpgsql as $f$
begin
  if c is distinct from true then raise exception 'E280 selftest failed: %', what; end if;
end
$f$;
do $st$
declare refused boolean; v jsonb;
begin
  perform pg_temp.e280_ok((select count(*) from public.footer_lines280()) = 13, 'his footer has thirteen lines');
  perform pg_temp.e280_ok((select count(*) from public.attach_footer_lines279()) = 13 and public.attach_footer_count279() = 13, 'the E279 list follows the newest version');
  perform pg_temp.e280_ok(not exists (select 1 from public.footer_lines280() where what_text ~* 'http/2|http2|http/1'), 'the footer never names HTTP/2 or HTTP/1');
  perform pg_temp.e280_ok((select what_text from public.footer_lines280() where line_no = 1) = 'A Rust WebAssembly kernel verifies every answer', 'line 1 is his 09:10 word');
  perform pg_temp.e280_ok((select what_text from public.footer_lines280() where line_no = 3) like '%Message Signatures with Verified Hashes (RFC 9421)%', 'line 3 is his 09:10 word');
  perform pg_temp.e280_ok((select where_text from public.footer_lines280() where line_no = 6) = 'Cryptographic proofs', 'line 6 is Cryptographic proofs');
  perform pg_temp.e280_ok((select what_text from public.footer_lines280() where line_no = 13) like '%Coming soon', 'the ANEXOCHAT line says Coming soon');
  perform pg_temp.e280_ok(not exists (select 1 from public.footer_drift280()), 'drift census empty');
  perform pg_temp.e280_ok((public.footer_versions_verify280() ->> 'ok')::boolean, 'the version chain verifies (SHA-256 AND SHA-512)');
  perform pg_temp.e280_ok((public.footer_version_put280('the same footer written again', true) ->> 'action') = 'same', 'IDEMPOTENT: the same footer writes nothing');
  perform pg_temp.e280_ok((public.footer_version_put280('short') ->> 'error') = 'word_too_short', 'REFUSAL: a version without his word');
  perform pg_temp.e280_ok((public.footer_audit280() ->> 'line2_is_pin')::boolean, 'line 2 is still the E276 pin');
  perform set_config('anexo.e280_install', 'off', true);
  begin
    refused := false;
    begin update public.footer_versions280 set his_word = 'changed words here' where seq = 1; exception when others then refused := true; end;
    perform pg_temp.e280_ok(refused, 'REFUSAL: a version row changed');
    refused := false;
    begin delete from public.footer_versions280 where seq = 1; exception when others then refused := true; end;
    perform pg_temp.e280_ok(refused, 'REFUSAL: a version row deleted');
    refused := false;
    begin insert into public.footer_versions280 (seq, his_word, lines, lines_sha256, lines_sha512, row_sha256, row_sha512)
          values (99, 'a forged version row', '[]', repeat('a', 64), repeat('a', 128), repeat('a', 64), repeat('a', 128));
    exception when others then refused := true; end;
    perform pg_temp.e280_ok(refused, 'REFUSAL: a forged version past the door');
    refused := false;
    begin truncate public.footer_versions280; exception when others then refused := true; end;
    perform pg_temp.e280_ok(refused, 'REFUSAL: the version table truncated');
    raise exception 'E280 selftest rollback' using errcode = 'P0E81';
  exception when sqlstate 'P0E81' then null;
  end;
  perform set_config('anexo.e280_install', 'on', true);
end
$st$;

-- 9) INSTALL LINE on the E225 system ledger, once per footer version.
do $inst$
declare h256 text := public.footer_lines_sha280('sha256'); h512 text := public.footer_lines_sha280('sha512');
begin
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is not null
     and not exists (select 1 from public.org_system_ledger225 where kind = 'transport.footer280' and payload ->> 'lines256' = h256) then
    perform public.org_ledger_append225('transport.footer280', 'E280', jsonb_build_object(
      'what', 'footer in his order, lines 1 and 3 in his 25 Dec 2026 09:10 words', 'lines256', h256, 'lines512', h512));
  end if;
end
$inst$;

select set_config('anexo.e280_install', 'off', false);
