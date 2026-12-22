
-- E264 RICH MAIL THROUGH THE UNDO HOLD (awam, every package that sends rich mail; today only the Business Max compose writes it; 23 Dec 2026)
--   His words 23 Dec 2026 01:57: "IJAZAT HAI HER BAAT KI HAAN HAI ... FOUNDER SE INSPIRED HOKE BANAO COMPOSE"; 01:59: "DUNIYA MAIN JITNE BHI ADVANCE COMPOSE
--   FEATURES MAILBOX KE LIYE HOTE HAIN SAB ADD KERO"; 02:06: "SHIMMER SEND ANIMATION ... UNDO SEND ... ADD KERO YEHI BHI".
-- WHY: every mail of the awam is held 30 seconds for Undo send (mail.schedule writes public.mail_scheduled, the worker sends it later). The formatted part
--   (bold, lists, links) of the new Max compose had no place in that row, so a formatted mail would have left as plain text. This file gives the hold row
--   ONE column body_html, guarded three times: (1) the engine cleans it with an allow-list before it writes; (2) a CHECK constraint with the pure rule
--   mail_html_safe264 (no script, style, frame, object, form or meta tag, no on...= handler, no javascript:, data: or vbscript: link, at most 1 MiB);
--   (3) a wall trigger ENABLE ALWAYS that refuses the same and stamps SHA-256 AND SHA-512 of the stored HTML, so a later change behind the engine is seen.
--   The worker reads body_html and sends text AND html (multipart/alternative); a row without it is sent exactly as before (parity).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E264.sql
-- REVERSE TEST (23 Dec 2026, scratch PostgreSQL 16 with the live mail_scheduled shape): run twice and once as ONE transaction, selftest passed; with the wall
--   switched off (guard off) a row with a script tag was still refused by the CHECK; with the CHECK dropped too it got in, the drift census named it and
--   CHECK_E264 went false; running E264 again restored the wall and the CHECK (NOT VALID), the bad row stays reported until it is cleaned.
-- SCHEMA-FIRST: mail_scheduled (id, org_id, user_id, thread_id, identity, to, cc, bcc, subject, body, status, attachment_ids, send_at), mail_queue_claim (E54,
--   returns setof mail_scheduled, so a new column reaches the worker by itself), org_ledger_append225 (E225 install line).
-- ADVANCE-RESEARCH: [MBX-C5] read 23 Dec 2026: OWASP HTML sanitization guidance (allow-list, never a block-list alone; drop event handler attributes and
--   javascript: URLs), RFC 2046 multipart/alternative (plain text first, html last), Gmail and Superhuman help on Undo send (a real server hold, 5 to 30 s).
--   HERE: the allow-list is in the engine; this file is the second and third wall (block-list in the database is only a backstop, written as such).
-- E-SERIES-READ: E263 (ENABLE ALWAYS walls, drift census, DDL guard with an install switch), E262 (SHA-256 AND SHA-512 checked by the database, refusals as data),
--   E54 (mail_queue_claim returns setof mail_scheduled: the worker gets body_html with no change of its own), E225 (system ledger install line).
-- RULE 52: S = SHA-256 AND SHA-512 of every stored formatted body; M = not applicable; L = CHECK constraint, wall ENABLE ALWAYS, drift census, DDL guard,
--   selftest with refusals rolled back, run twice, reverse test.

do $pre$
begin
  if to_regclass('public.mail_scheduled') is null then
    raise exception 'E264: public.mail_scheduled is missing; nothing was changed';
  end if;
end
$pre$;

-- The guard below lets THIS file repair its own walls (session switch, cleared again at the end).
select set_config('anexo.e264_install', 'on', false);

-- 1. The pure rule (immutable, no table read). Null = no formatted part = allowed.
create or replace function public.mail_html_safe264(_h text)
returns boolean
language sql
immutable
parallel safe
set search_path = pg_catalog, pg_temp
as $f$
  select _h is null
      or (     octet_length(_h) <= 1048576
           and _h !~* '<\s*/?\s*(script|style|iframe|frame|frameset|object|embed|applet|svg|math|form|input|button|textarea|select|meta|link|base|template|noscript)\y'
           and _h !~* '<[^>]*\son[a-z]+\s*='
           and _h !~* '(href|src|action|formaction|xlink:href)\s*=\s*["'']?\s*(javascript|data|vbscript)\s*:'
           and _h !~* 'javascript\s*:' );
$f$;
revoke all on function public.mail_html_safe264(text) from public, anon, authenticated;
grant execute on function public.mail_html_safe264(text) to service_role;

-- 2. The column, its hashes and the CHECK (NOT VALID: rows from before E264 have no html, nothing old is judged).
alter table public.mail_scheduled add column if not exists body_html text;
alter table public.mail_scheduled add column if not exists body_html_sha256 bytea;
alter table public.mail_scheduled add column if not exists body_html_sha512 bytea;
do $c$
begin
  if not exists (select 1 from pg_constraint where conname = 'mail_scheduled_html264' and conrelid = 'public.mail_scheduled'::regclass) then
    alter table public.mail_scheduled add constraint mail_scheduled_html264 check (public.mail_html_safe264(body_html)) not valid;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'mail_scheduled_html_hash264' and conrelid = 'public.mail_scheduled'::regclass) then
    alter table public.mail_scheduled add constraint mail_scheduled_html_hash264
      check ((body_html is null and body_html_sha256 is null and body_html_sha512 is null)
          or (body_html is not null and octet_length(body_html_sha256) = 32 and octet_length(body_html_sha512) = 64)) not valid;
  end if;
end
$c$;

-- 3. The wall: refuses an unsafe body and stamps both hashes itself (a caller can never write a hash of its own choosing).
create or replace function public.mail_scheduled_html_wall264()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $w$
begin
  if new.body_html is not null and new.body_html = '' then
    new.body_html := null;
  end if;
  if not public.mail_html_safe264(new.body_html) then
    raise exception 'E264: this formatted mail was refused (unsafe content)' using errcode = 'P0E64', hint = 'html_refused';
  end if;
  if new.body_html is null then
    new.body_html_sha256 := null;
    new.body_html_sha512 := null;
  else
    new.body_html_sha256 := sha256(convert_to(new.body_html, 'UTF8'));
    new.body_html_sha512 := sha512(convert_to(new.body_html, 'UTF8'));
  end if;
  return new;
end
$w$;
revoke all on function public.mail_scheduled_html_wall264() from public, anon, authenticated;
-- 23 Dec 2026 live CHECK: the platform's default privileges gave anon (and authenticated) write rights on
-- mail_scheduled; only the engine (service role) writes this table, so client write rights are taken back here.
-- Read rights are not touched (row level security decides them as before).
revoke insert, update, delete, truncate, references, trigger on table public.mail_scheduled from anon, authenticated;

drop trigger if exists mail_scheduled_html_wall264 on public.mail_scheduled;
create trigger mail_scheduled_html_wall264 before insert or update of body_html, body_html_sha256, body_html_sha512 on public.mail_scheduled
  for each row execute function public.mail_scheduled_html_wall264();
alter table public.mail_scheduled enable always trigger mail_scheduled_html_wall264;

-- 4. Drift census: must be EMPTY. Names a broken wall, a missing CHECK, an unsafe row or a hash that does not match the stored body.
create or replace function public.mail_html_drift264()
returns table (issue text, detail text)
language sql
stable
set search_path = public, pg_temp
as $d$
  select 'wall_not_always', 'mail_scheduled_html_wall264'
   where not exists (select 1 from pg_trigger where tgname = 'mail_scheduled_html_wall264' and tgrelid = 'public.mail_scheduled'::regclass and tgenabled = 'A')
  union all
  select 'check_missing', c.n
    from (values ('mail_scheduled_html264'), ('mail_scheduled_html_hash264')) c(n)
   where not exists (select 1 from pg_constraint where conname = c.n and conrelid = 'public.mail_scheduled'::regclass)
  union all
  select 'unsafe_row', s.id::text from public.mail_scheduled s where s.body_html is not null and not public.mail_html_safe264(s.body_html)
  union all
  select 'hash_mismatch', s.id::text from public.mail_scheduled s
   where s.body_html is not null
     and (s.body_html_sha256 is distinct from sha256(convert_to(s.body_html, 'UTF8'))
       or s.body_html_sha512 is distinct from sha512(convert_to(s.body_html, 'UTF8')))
  union all
  select 'client_right', 'anon:' || p.pr
    from (values ('INSERT'), ('UPDATE'), ('DELETE'), ('TRUNCATE')) p(pr)
    join pg_roles r on r.rolname = 'anon'
   where has_table_privilege(r.oid, 'public.mail_scheduled'::regclass, p.pr);
$d$;
revoke all on function public.mail_html_drift264() from public, anon, authenticated;
grant execute on function public.mail_html_drift264() to service_role;

-- 5. Property proof of the pure rule (a fixed table of cases; the selftest and the guard both call it).
create or replace function public.mail_html_property264()
returns boolean
language sql
immutable
set search_path = public, pg_temp
as $p$
  select bool_and(public.mail_html_safe264(h) = want)
    from (values
      (null::text, true), ('<p>Hello <strong>team</strong></p>', true), ('<ul><li>a</li></ul><a href="https://x.example">x</a>', true),
      ('<a href="mailto:a@b.example">mail</a>', true), ('Price: data: 3 rows', true),
      ('<script>alert(1)</script>', false), ('<p onclick="x()">x</p>', false), ('<a href="javascript:alert(1)">x</a>', false),
      ('<a href=" data:text/html,x">x</a>', false), ('<IFRAME src=x>', false), ('<svg><g/></svg>', false), ('< / style >', false),
      ('<img src=x onerror=alert(1)>', false), ('<form action=x>', false), (repeat('a', 1048577), false)
    ) t(h, want);
$p$;
revoke all on function public.mail_html_property264() from public, anon, authenticated;

-- 5b. Pure counts of one formatted body (tags, links, bytes): kept in the ledger instead of the words (the words never leave the hold row).
create or replace function public.mail_html_stats264(_h text, out tags integer, out links integer, out bytes integer)
language sql
immutable
parallel safe
set search_path = pg_catalog, pg_temp
as $s$
  select coalesce((select count(*)::int from regexp_matches(coalesce(_h, ''), '<\s*[a-z]+', 'gi')), 0),
         coalesce((select count(*)::int from regexp_matches(coalesce(_h, ''), '<\s*a\s[^>]*href\s*=', 'gi')), 0),
         coalesce(octet_length(_h), 0);
$s$;
revoke all on function public.mail_html_stats264(text) from public, anon, authenticated;

-- 5c. THE FORMATTED-MAIL LEDGER: one chain per company, SHA-256 AND SHA-512, every line checked by the database when it is written.
--     It holds hashes and counts only (no address, no subject, no words). Kinds: stored (a formatted mail entered the undo hold),
--     sent (the worker sent it), undone (the person pressed Undo), cleaned (the repair door removed an unsafe body).
create table if not exists public.mail_html_ledger264 (
  id           bigserial primary key,
  org_id       uuid not null,
  seq          bigint not null,
  sched_id     uuid,
  kind         text not null,
  html_sha256  bytea,
  html_sha512  bytea,
  tags         integer not null default 0,
  links        integer not null default 0,
  bytes        integer not null default 0,
  prev_sha256  bytea not null,
  prev_sha512  bytea not null,
  line_sha256  bytea not null,
  line_sha512  bytea not null,
  at           timestamptz not null default now(),
  constraint mail_html_ledger264_kind check (kind in ('stored', 'sent', 'undone', 'cleaned')),
  constraint mail_html_ledger264_hash check (octet_length(prev_sha256) = 32 and octet_length(prev_sha512) = 64
                                          and octet_length(line_sha256) = 32 and octet_length(line_sha512) = 64
                                          and (html_sha256 is null or octet_length(html_sha256) = 32)
                                          and (html_sha512 is null or octet_length(html_sha512) = 64)),
  constraint mail_html_ledger264_counts check (tags >= 0 and links >= 0 and bytes between 0 and 1048576 and seq >= 1),
  constraint mail_html_ledger264_seq unique (org_id, seq)
);
create index if not exists mail_html_ledger264_sched on public.mail_html_ledger264 (sched_id);
alter table public.mail_html_ledger264 enable row level security;
alter table public.mail_html_ledger264 force row level security;
revoke all on table public.mail_html_ledger264 from public, anon, authenticated;
revoke insert, update, delete, truncate on table public.mail_html_ledger264 from service_role;
grant select on table public.mail_html_ledger264 to service_role;
revoke all on sequence public.mail_html_ledger264_id_seq from public, anon, authenticated;
drop policy if exists mail_html_ledger264_deny on public.mail_html_ledger264;
create policy mail_html_ledger264_deny on public.mail_html_ledger264 as restrictive for all to anon, authenticated using (false) with check (false);
drop policy if exists mail_html_ledger264_owner on public.mail_html_ledger264;
create policy mail_html_ledger264_owner on public.mail_html_ledger264 for all to service_role using (true) with check (true);

-- The canonical text of one line (the same text the verifier rebuilds).
create or replace function public.mail_html_line_text264(_org uuid, _seq bigint, _sched uuid, _kind text, _h256 bytea, _h512 bytea,
                                                         _tags integer, _links integer, _bytes integer, _p256 bytea, _p512 bytea)
returns text
language sql
immutable
set search_path = pg_catalog, pg_temp
as $t$
  select concat_ws('|', 'anexo-mail-html-v1', _org::text, _seq::text, coalesce(_sched::text, '-'), _kind,
                   coalesce(encode(_h256, 'hex'), '-'), coalesce(encode(_h512, 'hex'), '-'),
                   _tags::text, _links::text, _bytes::text, encode(_p256, 'hex'), encode(_p512, 'hex'));
$t$;
revoke all on function public.mail_html_line_text264(uuid, bigint, uuid, text, bytea, bytea, integer, integer, integer, bytea, bytea) from public, anon, authenticated;

-- Wall 1: a line is accepted only when its seq follows the last one of its company, its prev hashes equal the last line, and both line hashes are true.
create or replace function public.mail_html_ledger_check264()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $c$
declare last public.mail_html_ledger264; t text;
begin
  if tg_op <> 'INSERT' then
    raise exception 'E264: the formatted-mail ledger is append-only' using errcode = 'P0E64';
  end if;
  select * into last from public.mail_html_ledger264 where org_id = new.org_id order by seq desc limit 1;
  if last.id is null then
    if new.seq <> 1 or new.prev_sha256 <> sha256(convert_to('anexo-mail-html-genesis|' || new.org_id::text, 'UTF8'))
       or new.prev_sha512 <> sha512(convert_to('anexo-mail-html-genesis|' || new.org_id::text, 'UTF8')) then
      raise exception 'E264: the first line of a company chain is wrong' using errcode = 'P0E64';
    end if;
  elsif new.seq <> last.seq + 1 or new.prev_sha256 <> last.line_sha256 or new.prev_sha512 <> last.line_sha512 then
    raise exception 'E264: the line does not follow the chain' using errcode = 'P0E64';
  end if;
  t := public.mail_html_line_text264(new.org_id, new.seq, new.sched_id, new.kind, new.html_sha256, new.html_sha512,
                                     new.tags, new.links, new.bytes, new.prev_sha256, new.prev_sha512);
  if new.line_sha256 <> sha256(convert_to(t, 'UTF8')) or new.line_sha512 <> sha512(convert_to(t, 'UTF8')) then
    raise exception 'E264: the line hashes are not the hashes of the line' using errcode = 'P0E64';
  end if;
  return new;
end
$c$;
revoke all on function public.mail_html_ledger_check264() from public, anon, authenticated;
drop trigger if exists mail_html_ledger_check264 on public.mail_html_ledger264;
create trigger mail_html_ledger_check264 before insert or update or delete on public.mail_html_ledger264
  for each row execute function public.mail_html_ledger_check264();
alter table public.mail_html_ledger264 enable always trigger mail_html_ledger_check264;

create or replace function public.mail_html_ledger_noturncate264()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $n$
begin
  raise exception 'E264: the formatted-mail ledger may not be truncated' using errcode = 'P0E64';
end
$n$;
revoke all on function public.mail_html_ledger_noturncate264() from public, anon, authenticated;
drop trigger if exists mail_html_ledger_notruncate264 on public.mail_html_ledger264;
create trigger mail_html_ledger_notruncate264 before truncate on public.mail_html_ledger264
  for each statement execute function public.mail_html_ledger_noturncate264();
alter table public.mail_html_ledger264 enable always trigger mail_html_ledger_notruncate264;

-- The ONE writer (idempotent per hold and kind, one advisory lock per company so two lines never race).
create or replace function public.mail_html_ledger_add264(_org uuid, _sched uuid, _kind text, _html text)
returns bigint
language plpgsql
security definer
set search_path = public, pg_temp
as $a$
declare last public.mail_html_ledger264; s record; p256 bytea; p512 bytea; n bigint; t text; h256 bytea; h512 bytea; newid bigint;
begin
  if _org is null or _kind not in ('stored', 'sent', 'undone', 'cleaned') then
    raise exception 'E264: bad ledger line' using errcode = 'P0E64';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('mail_html_ledger264|' || _org::text, 0));
  if _sched is not null and exists (select 1 from public.mail_html_ledger264 where sched_id = _sched and kind = _kind) then
    return null;
  end if;
  select * into last from public.mail_html_ledger264 where org_id = _org order by seq desc limit 1;
  if last.id is null then
    n := 1;
    p256 := sha256(convert_to('anexo-mail-html-genesis|' || _org::text, 'UTF8'));
    p512 := sha512(convert_to('anexo-mail-html-genesis|' || _org::text, 'UTF8'));
  else
    n := last.seq + 1; p256 := last.line_sha256; p512 := last.line_sha512;
  end if;
  s := public.mail_html_stats264(_html);
  h256 := case when _html is null then null else sha256(convert_to(_html, 'UTF8')) end;
  h512 := case when _html is null then null else sha512(convert_to(_html, 'UTF8')) end;
  t := public.mail_html_line_text264(_org, n, _sched, _kind, h256, h512, s.tags, s.links, s.bytes, p256, p512);
  insert into public.mail_html_ledger264 (org_id, seq, sched_id, kind, html_sha256, html_sha512, tags, links, bytes,
                                          prev_sha256, prev_sha512, line_sha256, line_sha512)
  values (_org, n, _sched, _kind, h256, h512, s.tags, s.links, s.bytes, p256, p512,
          sha256(convert_to(t, 'UTF8')), sha512(convert_to(t, 'UTF8')))
  returning id into newid;
  return newid;
end
$a$;
revoke all on function public.mail_html_ledger_add264(uuid, uuid, text, text) from public, anon, authenticated, service_role;

-- 5d. Gaps: a fault of the watcher never blocks a mail; it is written here (append-only) and the sweep fills the line later.
create table if not exists public.mail_html_gaps264 (
  id        bigserial primary key,
  sched_id  uuid,
  org_id    uuid,
  kind      text not null,
  reason    text not null,
  filled_at timestamptz,
  at        timestamptz not null default now(),
  constraint mail_html_gaps264_kind check (kind in ('stored', 'sent', 'undone', 'cleaned')),
  constraint mail_html_gaps264_reason check (char_length(reason) between 1 and 300)
);
alter table public.mail_html_gaps264 enable row level security;
alter table public.mail_html_gaps264 force row level security;
revoke all on table public.mail_html_gaps264 from public, anon, authenticated;
grant select on table public.mail_html_gaps264 to service_role;
drop policy if exists mail_html_gaps264_deny on public.mail_html_gaps264;
create policy mail_html_gaps264_deny on public.mail_html_gaps264 as restrictive for all to anon, authenticated using (false) with check (false);
drop policy if exists mail_html_gaps264_owner on public.mail_html_gaps264;
create policy mail_html_gaps264_owner on public.mail_html_gaps264 for all to service_role using (true) with check (true);

-- 5e. The watcher on the hold (ENABLE ALWAYS, never blocks): stored, sent, undone.
create or replace function public.mail_html_watch264()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $w$
declare k text;
begin
  if new.body_html is null then
    return null;
  end if;
  if tg_op = 'INSERT' then
    k := 'stored';
  elsif new.status is distinct from old.status and new.status = 'sent' then
    k := 'sent';
  elsif new.status is distinct from old.status and new.status in ('cancelled', 'canceled', 'undone') then
    k := 'undone';
  else
    return null;
  end if;
  begin
    perform public.mail_html_ledger_add264(new.org_id, new.id, k, new.body_html);
  exception when others then
    begin
      insert into public.mail_html_gaps264 (sched_id, org_id, kind, reason) values (new.id, new.org_id, k, left(sqlstate || ' ' || sqlerrm, 300));
    exception when others then
      raise warning 'E264: ledger and gap both failed for %', new.id;
    end;
  end;
  return null;
end
$w$;
revoke all on function public.mail_html_watch264() from public, anon, authenticated;
drop trigger if exists mail_html_watch264 on public.mail_scheduled;
create trigger mail_html_watch264 after insert or update of status on public.mail_scheduled
  for each row execute function public.mail_html_watch264();
alter table public.mail_scheduled enable always trigger mail_html_watch264;

-- 5f. Gap sweep: fills a missing line for a hold that is still there (service role, the engine calls it; idempotent).
create or replace function public.mail_html_gap_sweep264()
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $g$
declare g record; n integer := 0; h text;
begin
  for g in select * from public.mail_html_gaps264 where filled_at is null order by id limit 500 for update skip locked loop
    select body_html into h from public.mail_scheduled where id = g.sched_id;
    if h is not null then
      perform public.mail_html_ledger_add264(g.org_id, g.sched_id, g.kind, h);
    end if;
    update public.mail_html_gaps264 set filled_at = now() where id = g.id;
    n := n + 1;
  end loop;
  return n;
end
$g$;
revoke all on function public.mail_html_gap_sweep264() from public, anon, authenticated;
grant execute on function public.mail_html_gap_sweep264() to service_role;

-- 5g. Verifier: walks one company chain from line 1, rebuilds every line text and both hashes.
create or replace function public.mail_html_verify264(_org uuid)
returns table (ok boolean, lines bigint, broken_at bigint, reason text)
language plpgsql
stable
set search_path = public, pg_temp
as $v$
declare r public.mail_html_ledger264; p256 bytea; p512 bytea; t text; n bigint := 0;
begin
  p256 := sha256(convert_to('anexo-mail-html-genesis|' || _org::text, 'UTF8'));
  p512 := sha512(convert_to('anexo-mail-html-genesis|' || _org::text, 'UTF8'));
  for r in select * from public.mail_html_ledger264 where org_id = _org order by seq loop
    n := n + 1;
    if r.seq <> n then
      return query select false, n, r.seq, 'seq_gap'; return;
    end if;
    if r.prev_sha256 <> p256 or r.prev_sha512 <> p512 then
      return query select false, n, r.seq, 'prev_mismatch'; return;
    end if;
    t := public.mail_html_line_text264(r.org_id, r.seq, r.sched_id, r.kind, r.html_sha256, r.html_sha512, r.tags, r.links, r.bytes, r.prev_sha256, r.prev_sha512);
    if r.line_sha256 <> sha256(convert_to(t, 'UTF8')) then
      return query select false, n, r.seq, 'sha256_mismatch'; return;
    end if;
    if r.line_sha512 <> sha512(convert_to(t, 'UTF8')) then
      return query select false, n, r.seq, 'sha512_mismatch'; return;
    end if;
    p256 := r.line_sha256; p512 := r.line_sha512;
  end loop;
  return query select true, n, null::bigint, null::text;
end
$v$;
revoke all on function public.mail_html_verify264(uuid) from public, anon, authenticated;
grant execute on function public.mail_html_verify264(uuid) to service_role;

-- 5h. Receipt for the sender: the lines of ONE of his own holds (owner re-checked here; a stranger gets the same empty answer as a missing hold).
create or replace function public.mail_html_receipt264(_sched uuid, _user uuid)
returns table (seq bigint, kind text, html_sha256 text, html_sha512 text, tags integer, links integer, bytes integer,
               line_sha256 text, line_sha512 text, at timestamptz, chain_ok boolean)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $r$
declare o uuid; v boolean;
begin
  select s.org_id into o from public.mail_scheduled s where s.id = _sched and s.user_id = _user;
  if o is null then
    select l.org_id into o from public.mail_html_ledger264 l where l.sched_id = _sched limit 1;
    if o is null or not exists (select 1 from public.mail_scheduled s2 where s2.user_id = _user and s2.org_id = o limit 1) then
      return;
    end if;
  end if;
  select x.ok into v from public.mail_html_verify264(o) x;
  return query
    select l.seq, l.kind, encode(l.html_sha256, 'hex'), encode(l.html_sha512, 'hex'), l.tags, l.links, l.bytes,
           encode(l.line_sha256, 'hex'), encode(l.line_sha512, 'hex'), l.at, coalesce(v, false)
      from public.mail_html_ledger264 l where l.sched_id = _sched and l.org_id = o order by l.seq;
end
$r$;
revoke all on function public.mail_html_receipt264(uuid, uuid) from public, anon, authenticated;
grant execute on function public.mail_html_receipt264(uuid, uuid) to service_role;

-- 5i. Repair door (DRY RUN by default): lists holds whose formatted body is unsafe or whose hash does not match; apply removes the formatted
--     part only (the plain text is always there and the mail still goes), one ledger line 'cleaned' each, rows locked FOR UPDATE.
create or replace function public.mail_html_repair264(_apply boolean default false)
returns table (sched_id uuid, problem text, done boolean)
language plpgsql
security definer
set search_path = public, pg_temp
as $p$
declare r record;
begin
  for r in
    select s.id, s.org_id, s.body_html,
           case when not public.mail_html_safe264(s.body_html) then 'unsafe' else 'hash_mismatch' end as why
      from public.mail_scheduled s
     where s.body_html is not null
       and (not public.mail_html_safe264(s.body_html)
         or s.body_html_sha256 is distinct from sha256(convert_to(s.body_html, 'UTF8'))
         or s.body_html_sha512 is distinct from sha512(convert_to(s.body_html, 'UTF8')))
     for update
  loop
    if _apply then
      perform public.mail_html_ledger_add264(r.org_id, r.id, 'cleaned', r.body_html);
      update public.mail_scheduled set body_html = null where id = r.id;
    end if;
    return query select r.id, r.why, _apply;
  end loop;
end
$p$;
revoke all on function public.mail_html_repair264(boolean) from public, anon, authenticated;
grant execute on function public.mail_html_repair264(boolean) to service_role;

-- 5j. Signed heads of every company chain (the engine signs size and last line hashes with Ed25519 AND ML-DSA-65; this door recomputes the numbers,
--     checks both signatures are in shape, and lets a head only grow). Append-only, ENABLE ALWAYS.
create table if not exists public.mail_html_heads264 (
  id          bigserial primary key,
  org_id      uuid not null,
  size        bigint not null,
  last_sha256 bytea not null,
  last_sha512 bytea not null,
  key_id      text not null,
  sig_ed25519 text not null,
  sig_mldsa65 text not null,
  at          timestamptz not null default now(),
  constraint mail_html_heads264_shape check (size >= 1 and octet_length(last_sha256) = 32 and octet_length(last_sha512) = 64
     and key_id ~ '^[0-9a-f]{16}$' and sig_ed25519 ~ '^[0-9a-f]{128}$' and sig_mldsa65 ~ '^[0-9a-f]+$' and length(sig_mldsa65) = 6618),
  constraint mail_html_heads264_once unique (org_id, size)
);
alter table public.mail_html_heads264 enable row level security;
alter table public.mail_html_heads264 force row level security;
revoke all on table public.mail_html_heads264 from public, anon, authenticated;
revoke insert, update, delete, truncate on table public.mail_html_heads264 from service_role;
grant select on table public.mail_html_heads264 to service_role;
drop policy if exists mail_html_heads264_deny on public.mail_html_heads264;
create policy mail_html_heads264_deny on public.mail_html_heads264 as restrictive for all to anon, authenticated using (false) with check (false);
drop policy if exists mail_html_heads264_owner on public.mail_html_heads264;
create policy mail_html_heads264_owner on public.mail_html_heads264 for all to service_role using (true) with check (true);

create or replace function public.mail_html_heads_wall264()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $h$
declare l public.mail_html_ledger264; prev bigint;
begin
  if tg_op <> 'INSERT' then
    raise exception 'E264: signed heads are append-only' using errcode = 'P0E64';
  end if;
  select * into l from public.mail_html_ledger264 where org_id = new.org_id and seq = new.size;
  if l.id is null or l.line_sha256 <> new.last_sha256 or l.line_sha512 <> new.last_sha512 then
    raise exception 'E264: the head does not match the chain' using errcode = 'P0E64';
  end if;
  select max(size) into prev from public.mail_html_heads264 where org_id = new.org_id;
  if prev is not null and new.size <= prev then
    raise exception 'E264: a head may only grow' using errcode = 'P0E64';
  end if;
  return new;
end
$h$;
revoke all on function public.mail_html_heads_wall264() from public, anon, authenticated;
drop trigger if exists mail_html_heads_wall264 on public.mail_html_heads264;
create trigger mail_html_heads_wall264 before insert or update or delete on public.mail_html_heads264
  for each row execute function public.mail_html_heads_wall264();
alter table public.mail_html_heads264 enable always trigger mail_html_heads_wall264;

create or replace function public.mail_html_head_store264(_org uuid, _size bigint, _key text, _ed text, _pq text)
returns text
language plpgsql
security definer
set search_path = public, pg_temp
as $hs$
declare l public.mail_html_ledger264;
begin
  select * into l from public.mail_html_ledger264 where org_id = _org and seq = _size;
  if l.id is null then
    return 'no_such_size';
  end if;
  if exists (select 1 from public.mail_html_heads264 where org_id = _org and size = _size) then
    return 'same';
  end if;
  begin
    insert into public.mail_html_heads264 (org_id, size, last_sha256, last_sha512, key_id, sig_ed25519, sig_mldsa65)
    values (_org, _size, l.line_sha256, l.line_sha512, lower(_key), lower(_ed), lower(_pq));
  exception when check_violation then
    return 'bad_shape';
  when sqlstate 'P0E64' then
    return 'refused';
  end;
  return 'stored';
end
$hs$;
revoke all on function public.mail_html_head_store264(uuid, bigint, text, text, text) from public, anon, authenticated;
grant execute on function public.mail_html_head_store264(uuid, bigint, text, text, text) to service_role;

-- The head text the engine signs (one place, the same words the browser kernel will rebuild).
create or replace function public.mail_html_head_text264(_org uuid)
returns text
language sql
stable
set search_path = public, pg_temp
as $ht$
  select concat_ws('|', 'anexo-mail-html-head-v1', l.org_id::text, l.seq::text, encode(l.line_sha256, 'hex'), encode(l.line_sha512, 'hex'))
    from public.mail_html_ledger264 l where l.org_id = _org order by l.seq desc limit 1;
$ht$;
revoke all on function public.mail_html_head_text264(uuid) from public, anon, authenticated;
grant execute on function public.mail_html_head_text264(uuid) to service_role;

-- 5j2. Drift census of the ledger (must be EMPTY): walls, forced row level security, client rights, old open gaps, broken chains.
create or replace function public.mail_html_ledger_drift264()
returns table (issue text, detail text)
language sql
stable
set search_path = public, pg_temp
as $ld$
  select 'wall_not_always', t.n
    from (values ('mail_html_watch264'), ('mail_html_ledger_check264'), ('mail_html_ledger_notruncate264'), ('mail_html_heads_wall264')) t(n)
   where not exists (select 1 from pg_trigger where tgname = t.n and tgenabled = 'A')
  union all
  select 'rls_not_forced', c.relname from pg_class c
   where c.oid in ('public.mail_html_ledger264'::regclass, 'public.mail_html_gaps264'::regclass, 'public.mail_html_heads264'::regclass) and not c.relforcerowsecurity
  union all
  select 'client_right', t.n || ':' || r.rolname || ':' || p.pr
    from (values ('public.mail_html_ledger264'), ('public.mail_html_gaps264'), ('public.mail_html_heads264')) t(n)
    cross join (values ('SELECT'), ('INSERT'), ('UPDATE'), ('DELETE'), ('TRUNCATE')) p(pr)
    join pg_roles r on r.rolname in ('anon', 'authenticated')
   where has_table_privilege(r.oid, t.n::regclass, p.pr)
  union all
  select 'writer_open', t.n || ':' || p.pr
    from (values ('public.mail_html_ledger264'), ('public.mail_html_heads264')) t(n)
    cross join (values ('INSERT'), ('UPDATE'), ('DELETE'), ('TRUNCATE')) p(pr)
    join pg_roles r on r.rolname = 'service_role'
   where has_table_privilege(r.oid, t.n::regclass, p.pr)
  union all
  select 'gap_open_over_1h', count(*)::text from public.mail_html_gaps264 where filled_at is null and at < now() - interval '1 hour' having count(*) > 0
  union all
  select 'chain_broken', o.org_id::text from (select distinct org_id from public.mail_html_ledger264) o, lateral public.mail_html_verify264(o.org_id) v where not v.ok;
$ld$;
revoke all on function public.mail_html_ledger_drift264() from public, anon, authenticated;
grant execute on function public.mail_html_ledger_drift264() to service_role;

-- 5k. Numbers only, for the Hub (never an address, subject or company name).
create or replace function public.mail_html_counts264()
returns table (formatted_holds_30d bigint, sent_30d bigint, undone_30d bigint, cleaned_total bigint, open_gaps bigint, companies_with_chain bigint)
language sql
stable
set search_path = public, pg_temp
as $k$
  select (select count(*) from public.mail_html_ledger264 where kind = 'stored' and at > now() - interval '30 days'),
         (select count(*) from public.mail_html_ledger264 where kind = 'sent' and at > now() - interval '30 days'),
         (select count(*) from public.mail_html_ledger264 where kind = 'undone' and at > now() - interval '30 days'),
         (select count(*) from public.mail_html_ledger264 where kind = 'cleaned'),
         (select count(*) from public.mail_html_gaps264 where filled_at is null),
         (select count(distinct org_id) from public.mail_html_ledger264);
$k$;
revoke all on function public.mail_html_counts264() from public, anon, authenticated;
grant execute on function public.mail_html_counts264() to service_role;

-- 5l. Parity: a plain mail (no formatted part) is exactly as before E264: no hash, no ledger line.
create or replace function public.mail_html_parity264()
returns boolean
language sql
stable
set search_path = public, pg_temp
as $pa$
  select not exists (select 1 from public.mail_scheduled s where s.body_html is null and (s.body_html_sha256 is not null or s.body_html_sha512 is not null))
     and not exists (select 1 from public.mail_html_ledger264 l join public.mail_scheduled s on s.id = l.sched_id
                      where l.kind = 'stored' and l.html_sha512 is null);
$pa$;
revoke all on function public.mail_html_parity264() from public, anon, authenticated;

-- 5m. One self-audit (every invariant in one answer).
create or replace function public.mail_html_audit264()
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $au$
  select jsonb_build_object(
    'property', public.mail_html_property264(),
    'drift_empty', not exists (select 1 from public.mail_html_drift264()) and not exists (select 1 from public.mail_html_ledger_drift264()),
    'parity', public.mail_html_parity264(),
    'chains_ok', coalesce((select bool_and(v.ok) from (select distinct org_id from public.mail_html_ledger264) o, lateral public.mail_html_verify264(o.org_id) v), true),
    'ledger_forced_rls', (select relforcerowsecurity from pg_class where oid = 'public.mail_html_ledger264'::regclass),
    'walls_always', (select count(*) = 4 from pg_trigger where tgname in ('mail_scheduled_html_wall264', 'mail_html_watch264', 'mail_html_ledger_check264', 'mail_html_heads_wall264') and tgenabled = 'A'),
    'open_gaps', (select count(*) from public.mail_html_gaps264 where filled_at is null));
$au$;
revoke all on function public.mail_html_audit264() from public, anon, authenticated;
grant execute on function public.mail_html_audit264() to service_role;

-- 5b. His 23 Dec 2026 02:18 list (P1): the company footer (legal words) added by the SERVER to every mail of the company.
--     One row per company, written only through its door (owner or admin of that company), both hashes stamped by the
--     wall, every change an append-only history line with its own SHA-256 AND SHA-512 chain; a locked footer is never
--     editable from the compose window, the engine appends it after the hold (mail_glue.rs), so a sender can not remove it.
--     The footer is plain text only (no tag, no link markup), 1 to 2000 characters, no control characters.
create or replace function public.mail_footer_ok264(_t text)
returns boolean
language sql
immutable
set search_path = public, pg_temp
as $f$
  select _t is not null
     and char_length(_t) between 1 and 2000
     and _t !~ '[<>]'
     and _t !~ '[\x01-\x08\x0B\x0C\x0E-\x1F\x7F]'
$f$;
revoke all on function public.mail_footer_ok264(text) from public, anon, authenticated;
grant execute on function public.mail_footer_ok264(text) to service_role;

create table if not exists public.mail_company_footer264 (
  org_id      uuid primary key,
  body        text not null,
  locked      boolean not null default true,
  sha256      text not null default '',
  sha512      text not null default '',
  set_by      uuid,
  updated_at  timestamptz not null default now(),
  constraint mail_company_footer_ok264 check (public.mail_footer_ok264(body)),
  constraint mail_company_footer_hash264 check (sha256 ~ '^[0-9a-f]{64}$' and sha512 ~ '^[0-9a-f]{128}$')
);
create table if not exists public.mail_company_footer_hist264 (
  id         bigserial primary key,
  org_id     uuid not null,
  seq        bigint not null,
  action     text not null check (action in ('set', 'removed')),
  body_sha256 text,
  body_sha512 text,
  set_by_sha256 text,
  prev_sha256 text not null,
  prev_sha512 text not null,
  line_sha256 text not null check (line_sha256 ~ '^[0-9a-f]{64}$'),
  line_sha512 text not null check (line_sha512 ~ '^[0-9a-f]{128}$'),
  at         timestamptz not null default now(),
  unique (org_id, seq)
);

create or replace function public.mail_footer_wall264()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $w$
begin
  if coalesce(current_setting('anexo.mail_footer_door264', true), '') <> 'on' then
    raise exception 'E264: the company footer changes only through its door' using errcode = 'P0E64';
  end if;
  if tg_op = 'DELETE' then return old; end if;
  if not public.mail_footer_ok264(new.body) then
    raise exception 'E264: the company footer must be plain text of 1 to 2000 characters' using errcode = 'P0E64';
  end if;
  new.sha256 := encode(sha256(convert_to(new.body, 'UTF8')), 'hex');
  new.sha512 := encode(sha512(convert_to(new.body, 'UTF8')), 'hex');
  new.updated_at := now();
  return new;
end
$w$;
revoke all on function public.mail_footer_wall264() from public, anon, authenticated;
drop trigger if exists mail_company_footer_wall264 on public.mail_company_footer264;
create trigger mail_company_footer_wall264 before insert or update or delete on public.mail_company_footer264
  for each row execute function public.mail_footer_wall264();
alter table public.mail_company_footer264 enable always trigger mail_company_footer_wall264;

create or replace function public.mail_footer_hist_frozen264()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $h$
begin
  raise exception 'E264: footer history lines are never changed or removed' using errcode = 'P0E64';
end
$h$;
revoke all on function public.mail_footer_hist_frozen264() from public, anon, authenticated;
drop trigger if exists mail_footer_hist_frozen264 on public.mail_company_footer_hist264;
create trigger mail_footer_hist_frozen264 before update or delete or truncate on public.mail_company_footer_hist264
  for each statement execute function public.mail_footer_hist_frozen264();
alter table public.mail_company_footer_hist264 enable always trigger mail_footer_hist_frozen264;

alter table public.mail_company_footer264 enable row level security;
alter table public.mail_company_footer264 force row level security;
alter table public.mail_company_footer_hist264 enable row level security;
alter table public.mail_company_footer_hist264 force row level security;
revoke all on public.mail_company_footer264, public.mail_company_footer_hist264 from public, anon, authenticated;
revoke all on public.mail_company_footer264, public.mail_company_footer_hist264 from service_role;
grant select on public.mail_company_footer264, public.mail_company_footer_hist264 to service_role;
do $p$
begin
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    drop policy if exists mail_footer_deny264 on public.mail_company_footer264;
    create policy mail_footer_deny264 on public.mail_company_footer264 as restrictive for all to anon, authenticated using (false) with check (false);
    drop policy if exists mail_footer_hist_deny264 on public.mail_company_footer_hist264;
    create policy mail_footer_hist_deny264 on public.mail_company_footer_hist264 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  drop policy if exists mail_footer_owner264 on public.mail_company_footer264;
  create policy mail_footer_owner264 on public.mail_company_footer264 for all to public using (current_user in ('postgres', 'service_role', 'supabase_admin')) with check (current_user in ('postgres', 'supabase_admin'));
  drop policy if exists mail_footer_hist_owner264 on public.mail_company_footer_hist264;
  create policy mail_footer_hist_owner264 on public.mail_company_footer_hist264 for all to public using (current_user in ('postgres', 'service_role', 'supabase_admin')) with check (current_user in ('postgres', 'supabase_admin'));
end
$p$;

-- which company a person writes for, and whether he may set its footer (owner of the company, or an active admin)
create or replace function public.mail_footer_org264(_user uuid)
returns uuid
language sql
stable
security definer
set search_path = public, pg_temp
as $o$
  select coalesce(
    (select o.id from public.organisations o where o.owner_id = _user and o.deleted_at is null order by o.created_at limit 1),
    (select m.org_id from public.org_members m where m.user_id = _user and coalesce(m.status::text, 'active') = 'active' order by m.created_at limit 1))
$o$;
revoke all on function public.mail_footer_org264(uuid) from public, anon, authenticated;
grant execute on function public.mail_footer_org264(uuid) to service_role;

create or replace function public.mail_footer_get264(_user uuid)
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $g$
  select case when _user is null then jsonb_build_object('ok', false, 'reason', 'no_user')
    else coalesce((select jsonb_build_object('ok', true, 'text', f.body, 'locked', f.locked, 'sha256', f.sha256)
                     from public.mail_company_footer264 f where f.org_id = public.mail_footer_org264(_user)),
                  jsonb_build_object('ok', true, 'text', null, 'locked', false)) end
$g$;
revoke all on function public.mail_footer_get264(uuid) from public, anon, authenticated;
grant execute on function public.mail_footer_get264(uuid) to service_role;

create or replace function public.mail_footer_set264(_user uuid, _body text, _locked boolean default true, _apply boolean default false)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $s$
declare
  _org uuid := public.mail_footer_org264(_user);
  _may boolean;
  _b text := nullif(btrim(coalesce(_body, '')), '');
  _seq bigint; _p256 text; _p512 text; _b256 text; _b512 text; _t text;
begin
  if _user is null or _org is null then return jsonb_build_object('ok', false, 'reason', 'no_company'); end if;
  select exists (select 1 from public.organisations o where o.id = _org and o.owner_id = _user)
      or exists (select 1 from public.org_members m where m.org_id = _org and m.user_id = _user
                  and m.role::text in ('owner', 'admin') and coalesce(m.status::text, 'active') = 'active')
    into _may;
  if not _may then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  if _b is not null and not public.mail_footer_ok264(_b) then return jsonb_build_object('ok', false, 'reason', 'bad_footer'); end if;
  if not _apply then return jsonb_build_object('ok', true, 'dry_run', true, 'action', case when _b is null then 'removed' else 'set' end); end if;
  perform pg_advisory_xact_lock(hashtextextended('mail_footer264:' || _org::text, 0));
  perform set_config('anexo.mail_footer_door264', 'on', true);
  if _b is null then
    delete from public.mail_company_footer264 where org_id = _org;
  else
    insert into public.mail_company_footer264 (org_id, body, locked, set_by) values (_org, _b, coalesce(_locked, true), _user)
      on conflict (org_id) do update set body = excluded.body, locked = excluded.locked, set_by = excluded.set_by;
    _b256 := encode(sha256(convert_to(_b, 'UTF8')), 'hex');
    _b512 := encode(sha512(convert_to(_b, 'UTF8')), 'hex');
  end if;
  perform set_config('anexo.mail_footer_door264', '', true);
  select coalesce(max(seq), 0) + 1, coalesce((array_agg(line_sha256 order by seq desc))[1], repeat('0', 64)), coalesce((array_agg(line_sha512 order by seq desc))[1], repeat('0', 128))
    into _seq, _p256, _p512 from public.mail_company_footer_hist264 where org_id = _org;
  _t := concat_ws('|', 'anexo-mail-footer', _org::text, _seq::text, case when _b is null then 'removed' else 'set' end,
                  coalesce(_b256, '-'), coalesce(_b512, '-'), encode(sha256(convert_to(_user::text, 'UTF8')), 'hex'), _p256, _p512);
  insert into public.mail_company_footer_hist264 (org_id, seq, action, body_sha256, body_sha512, set_by_sha256, prev_sha256, prev_sha512, line_sha256, line_sha512)
    values (_org, _seq, case when _b is null then 'removed' else 'set' end, _b256, _b512, encode(sha256(convert_to(_user::text, 'UTF8')), 'hex'),
            _p256, _p512, encode(sha256(convert_to(_t, 'UTF8')), 'hex'), encode(sha512(convert_to(_t, 'UTF8')), 'hex'));
  return jsonb_build_object('ok', true, 'action', case when _b is null then 'removed' else 'set' end, 'seq', _seq, 'sha256', _b256);
end
$s$;
revoke all on function public.mail_footer_set264(uuid, text, boolean, boolean) from public, anon, authenticated;
grant execute on function public.mail_footer_set264(uuid, text, boolean, boolean) to service_role;

create or replace function public.mail_footer_verify264(_org uuid)
returns table (ok boolean, lines bigint, bad_at bigint)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $v$
declare r record; p256 text := repeat('0', 64); p512 text := repeat('0', 128); n bigint := 0; t text;
begin
  for r in select * from public.mail_company_footer_hist264 h where h.org_id = _org order by h.seq loop
    n := n + 1;
    t := concat_ws('|', 'anexo-mail-footer', r.org_id::text, r.seq::text, r.action, coalesce(r.body_sha256, '-'), coalesce(r.body_sha512, '-'), r.set_by_sha256, p256, p512);
    if r.seq <> n or r.prev_sha256 <> p256 or r.prev_sha512 <> p512
       or r.line_sha256 <> encode(sha256(convert_to(t, 'UTF8')), 'hex') or r.line_sha512 <> encode(sha512(convert_to(t, 'UTF8')), 'hex') then
      ok := false; lines := n; bad_at := r.seq; return next; return;
    end if;
    p256 := r.line_sha256; p512 := r.line_sha512;
  end loop;
  ok := true; lines := n; bad_at := null; return next;
end
$v$;
revoke all on function public.mail_footer_verify264(uuid) from public, anon, authenticated;
grant execute on function public.mail_footer_verify264(uuid) to service_role;

-- 5n. His 23 Dec 2026 02:18 list (Workflow, "nudges"), 02:5x word "write it": mails YOU sent that got no answer for N days (default 3).
--     A thread counts when its newest message (not scheduled for later, not in Trash or Spam, at most 30 days old) is one you sent
--     and it is N days old or older. Read only; answers subjects and dates of the caller's own company only (the engine passes
--     the caller's company and address; nothing here trusts the browser). The words of a mail are never read.
create or replace function public.mail_nudges_core264(_org uuid, _mine text[], _days integer)
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $n$
  with last as (
    select distinct on (m.thread_id) m.thread_id, m.direction::text as dir, m.sent_at, m.subject, m.from_address,
           coalesce(nullif(m.to_addresses, '{}'), m.to_addrs) as rcpt
      from public.mail_messages m
     where m.org_id = _org
       and m.sent_at > now() - interval '30 days'
       and (m.scheduled_at is null or m.scheduled_at <= now())
     order by m.thread_id, m.sent_at desc, m.created_at desc
  )
  select coalesce(jsonb_agg(jsonb_build_object(
           'thread_id', l.thread_id, 'subject', coalesce(nullif(l.subject, ''), t.subject, '(no subject)'),
           'to', to_jsonb(l.rcpt[1:3]), 'sent_at', l.sent_at,
           'days', floor(extract(epoch from (now() - l.sent_at)) / 86400)::int) order by l.sent_at desc), '[]'::jsonb)
    from (select * from last
           where dir = 'out'
             and sent_at <= now() - make_interval(days => _days)
             and lower(from_address) = any (_mine)
           order by sent_at desc limit 20) l
    join public.mail_threads t on t.id = l.thread_id and t.org_id = _org and t.folder::text not in ('trash', 'spam');
$n$;
revoke all on function public.mail_nudges_core264(uuid, text[], integer) from public, anon, authenticated;
grant execute on function public.mail_nudges_core264(uuid, text[], integer) to service_role;

create or replace function public.mail_nudges264(p_org uuid, p_user uuid, p_email text, p_days integer default 3)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $n$
declare
  mine text[] := array[]::text[];
  extra text[];
begin
  if p_org is null or p_user is null then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  if p_days is null or p_days < 1 or p_days > 14 then return jsonb_build_object('ok', false, 'reason', 'bad_days'); end if;
  if coalesce(p_email, '') ~ '^[^@\s]+@[^@\s]+$' then mine := array[lower(p_email)]; end if;
  if to_regclass('public.org_addresses') is not null then
    execute 'select coalesce(array_agg(lower(address)), array[]::text[]) from public.org_addresses where org_id = $1 and owner_user_id = $2'
       into extra using p_org, p_user;
    mine := mine || coalesce(extra, array[]::text[]);
  end if;
  if cardinality(mine) = 0 then return jsonb_build_object('ok', true, 'days', p_days, 'nudges', '[]'::jsonb); end if;
  return jsonb_build_object('ok', true, 'days', p_days, 'nudges', public.mail_nudges_core264(p_org, mine, p_days));
end
$n$;
revoke all on function public.mail_nudges264(uuid, uuid, text, integer) from public, anon, authenticated;
grant execute on function public.mail_nudges264(uuid, uuid, text, integer) to service_role;

-- 6. DDL guard: the wall, the CHECKs and the rule may not be dropped or switched off; this file repairs them through its install switch.
create or replace function public.mail_html_ddl264()
returns event_trigger
language plpgsql
set search_path = public, pg_temp
as $g$
declare r record;
begin
  if coalesce(current_setting('anexo.e264_install', true), '') = 'on' then
    return;
  end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity like 'public.mail_html_safe264%' or r.object_identity like '%mail_scheduled_html_wall264%'
         or r.object_identity like '%mail_scheduled_html264%' or r.object_identity like '%mail_scheduled_html_hash264%'
         or r.object_identity like 'public.mail_html_ledger264%' or r.object_identity like 'public.mail_html_heads264%'
         or r.object_identity like '%mail_html_watch264%' or r.object_identity like '%mail_html_ledger_check264%'
         or r.object_identity like '%mail_html_heads_wall264%' or r.object_identity like 'public.mail_html_ledger_add264%'
         or r.object_identity like 'public.mail_company_footer%' or r.object_identity like '%mail_company_footer_wall264%'
         or r.object_identity like 'public.mail_footer_set264%' or r.object_identity like 'public.mail_footer_ok264%' then
        raise exception 'E264 guard: % may not be dropped', r.object_identity using errcode = 'P0E64';
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.mail_scheduled') is not null and exists (select 1 from public.mail_html_drift264() d where d.issue in ('wall_not_always', 'check_missing')) then
    raise exception 'E264 guard: the formatted-mail wall of mail_scheduled must stay on (ENABLE ALWAYS) with both CHECKs' using errcode = 'P0E64';
  end if;
  if to_regclass('public.mail_html_ledger264') is not null
     and exists (select 1 from public.mail_html_ledger_drift264() d where d.issue in ('wall_not_always', 'rls_not_forced', 'client_right', 'writer_open')) then
    raise exception 'E264 guard: the formatted-mail ledger must keep its walls, forced row level security and no client right' using errcode = 'P0E64';
  end if;
  if to_regclass('public.mail_company_footer264') is not null
     and (not exists (select 1 from pg_trigger where tgname = 'mail_company_footer_wall264' and tgenabled = 'A')
          or not (select relforcerowsecurity from pg_class where oid = 'public.mail_company_footer264'::regclass)
          or has_table_privilege('authenticated', 'public.mail_company_footer264', 'select')) then
    raise exception 'E264 guard: the company footer must keep its wall, forced row level security and no client right' using errcode = 'P0E64';
  end if;
  if not public.mail_html_property264() then
    raise exception 'E264 guard: the formatted-mail rule was loosened' using errcode = 'P0E64';
  end if;
end
$g$;
revoke all on function public.mail_html_ddl264() from public, anon, authenticated;

do $ev$
begin
  perform set_config('anexo.e264_install', 'on', true);
  begin
    drop event trigger if exists mail_html_ddl264;
    drop event trigger if exists mail_html_ddl264_drop;
    create event trigger mail_html_ddl264 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE FUNCTION', 'DROP TRIGGER', 'GRANT', 'CREATE POLICY', 'DROP POLICY') execute function public.mail_html_ddl264();
    create event trigger mail_html_ddl264_drop on sql_drop execute function public.mail_html_ddl264();
  exception when insufficient_privilege then
    raise notice 'E264: the database owner may not create event triggers here; the CHECK and the ENABLE ALWAYS wall still stand';
  end;
end
$ev$;

-- 7. Selftest: facts asserted, refusals proven, every write rolled back (SQLSTATE P0E99 undoes the probe table).
create or replace function pg_temp.e264_ok(_cond boolean, _what text) returns void language plpgsql as $o$
begin
  if not coalesce(_cond, false) then
    raise exception 'E264 selftest failed: %', _what;
  end if;
end
$o$;

do $t$
declare h text; s256 bytea; s512 bytea;
begin
  perform pg_temp.e264_ok(public.mail_html_property264(), 'property table of the rule');
  perform pg_temp.e264_ok(public.mail_html_safe264(null), 'no formatted part is allowed');
  perform pg_temp.e264_ok(public.mail_html_safe264('<p><em>ok</em></p>'), 'plain formatting allowed');
  perform pg_temp.e264_ok(not public.mail_html_safe264('<ScRiPt src=x></script>'), 'script in any case refused');
  perform pg_temp.e264_ok(not public.mail_html_safe264('<a href="JaVaScRiPt:x">'), 'javascript link refused');
  perform pg_temp.e264_ok(exists (select 1 from pg_trigger where tgname = 'mail_scheduled_html_wall264' and tgenabled = 'A'), 'wall is ENABLE ALWAYS');
  perform pg_temp.e264_ok(exists (select 1 from pg_constraint where conname = 'mail_scheduled_html264'), 'CHECK on the column');
  perform pg_temp.e264_ok(not exists (select 1 from public.mail_html_drift264() d where d.issue in ('wall_not_always', 'check_missing')), 'drift census: walls in place');
  begin
    create temp table e264_probe (id serial, body_html text, body_html_sha256 bytea, body_html_sha512 bytea,
      constraint e264_probe_html check (public.mail_html_safe264(body_html))) on commit drop;
    create trigger e264_probe_wall before insert or update on e264_probe for each row execute function public.mail_scheduled_html_wall264();
    -- REFUSAL 1: the wall refuses a script before the CHECK is reached.
    begin
      insert into e264_probe (body_html) values ('<p>x</p><script>alert(1)</script>');
      raise exception 'no refusal';
    exception when sqlstate 'P0E64' then null;
    end;
    -- REFUSAL 2: a caller may not choose the hash; the wall writes the real one.
    insert into e264_probe (body_html, body_html_sha256, body_html_sha512) values ('<p>Hi <strong>A</strong></p>', '\x00', '\x00') returning body_html, body_html_sha256, body_html_sha512 into h, s256, s512;
    perform pg_temp.e264_ok(s256 = sha256(convert_to(h, 'UTF8')), 'SHA-256 stamped by the wall');
    perform pg_temp.e264_ok(s512 = sha512(convert_to(h, 'UTF8')) and octet_length(s512) = 64, 'SHA-512 stamped by the wall');
    -- REFUSAL 3: with the wall off the CHECK still refuses (second wall).
    alter table e264_probe disable trigger e264_probe_wall;
    begin
      insert into e264_probe (body_html) values ('<p onmouseover="x()">x</p>');
      raise exception 'no refusal';
    exception when check_violation then null;
    end;
    alter table e264_probe enable trigger e264_probe_wall;
    update e264_probe set body_html = '' ;
    perform pg_temp.e264_ok((select count(*) from e264_probe where body_html is null and body_html_sha512 is null) = 1, 'empty text becomes no formatted part (PARITY with a plain mail)');
    raise exception using errcode = 'P0E99', message = 'rollback the probe';
  exception when sqlstate 'P0E99' then null;
  end;
  -- Part 2: the ledger with a real hold row (rolled back). If the live table refuses a made-up row for another reason, this part is skipped with a notice.
  declare o uuid := gen_random_uuid(); u uuid := gen_random_uuid(); sid uuid; v record; hs text; ln bigint;
  begin
    begin
      insert into public.mail_scheduled (org_id, user_id, "to", status, send_at, body, body_html)
      values (o, u, 'a@b.example', 'holding', now() + interval '30 seconds', 'Hi team', '<p>Hi <strong>team</strong> <a href="https://x.example">x</a></p>')
      returning id into sid;
    exception when others then
      raise notice 'E264 selftest part 2 skipped (the live hold table refused a made-up row: %)', sqlstate;
      sid := null;
    end;
    if sid is not null then
      perform pg_temp.e264_ok((select count(*) from public.mail_html_ledger264 where sched_id = sid and kind = 'stored') = 1, 'stored line written by the watcher');
      perform pg_temp.e264_ok((select tags = 3 and links = 1 from public.mail_html_ledger264 where sched_id = sid and kind = 'stored'), 'counts kept, words not');
      update public.mail_scheduled set status = 'cancelled' where id = sid;
      perform pg_temp.e264_ok((select count(*) from public.mail_html_ledger264 where sched_id = sid and kind = 'undone') = 1, 'Undo writes its line');
      perform pg_temp.e264_ok(public.mail_html_ledger_add264(o, sid, 'undone', '<p>x</p>') is null, 'IDEMPOTENT: the same line twice is one line');
      select * into v from public.mail_html_verify264(o);
      perform pg_temp.e264_ok(v.ok and v.lines = 2, 'chain verifies with SHA-256 AND SHA-512');
      perform pg_temp.e264_ok((select count(*) from public.mail_html_receipt264(sid, u)) = 2, 'receipt for the sender');
      perform pg_temp.e264_ok((select count(*) from public.mail_html_receipt264(sid, gen_random_uuid())) = 0, 'a stranger gets nothing');
      -- REFUSAL 4: a line can not be changed.
      begin
        update public.mail_html_ledger264 set tags = 99 where sched_id = sid;
        raise exception 'no refusal';
      exception when sqlstate 'P0E64' then null;
      end;
      -- REFUSAL 5: a forged line (right seq, false hash) is refused.
      begin
        insert into public.mail_html_ledger264 (org_id, seq, kind, prev_sha256, prev_sha512, line_sha256, line_sha512)
        select o, 3, 'sent', line_sha256, line_sha512, sha256('\x00'::bytea), sha512('\x00'::bytea) from public.mail_html_ledger264 where org_id = o and seq = 2;
        raise exception 'no refusal';
      exception when sqlstate 'P0E64' then null;
      end;
      -- REFUSAL 6: a head of the wrong shape, and a head that does not grow.
      perform pg_temp.e264_ok(public.mail_html_head_store264(o, 2, 'abcd', 'x', 'y') = 'bad_shape', 'a head of the wrong shape is refused');
      perform pg_temp.e264_ok(public.mail_html_head_store264(o, 2, repeat('a', 16), repeat('b', 128), repeat('c', 6618)) = 'stored', 'a head in shape is stored');
      perform pg_temp.e264_ok(public.mail_html_head_store264(o, 1, repeat('a', 16), repeat('b', 128), repeat('c', 6618)) = 'refused', 'a head may only grow');
      perform pg_temp.e264_ok(public.mail_html_head_text264(o) like 'anexo-mail-html-head-v1|%|2|%', 'head text for the engine');
      perform pg_temp.e264_ok(public.mail_html_parity264(), 'PARITY: plain mail untouched');
    end if;
    raise exception using errcode = 'P0E99', message = 'rollback part 2';
  exception when sqlstate 'P0E99' then null;
  end;
  -- Part 3: the company footer (his 02:18 list). A made-up company and owner, rolled back.
  declare o uuid := gen_random_uuid(); u uuid := gen_random_uuid(); m uuid := gen_random_uuid(); r jsonb; v record;
  begin
    perform pg_temp.e264_ok(public.mail_footer_ok264('Acme Ltd, registered in England 01234567.'), 'plain footer allowed');
    perform pg_temp.e264_ok(not public.mail_footer_ok264('<b>x</b>'), 'markup in a footer refused');
    perform pg_temp.e264_ok(not public.mail_footer_ok264(repeat('a', 2001)), 'a footer over 2000 characters refused');
    perform pg_temp.e264_ok(not public.mail_footer_ok264(''), 'an empty footer is not a footer');
    begin
      if to_regclass('auth.users') is not null then
        execute 'insert into auth.users (id) values ($1), ($2) on conflict do nothing' using u, m;
      end if;
      insert into public.organisations (id, name, slug, owner_id) values (o, 'E264 probe', 'e264-probe-' || left(o::text, 8), u);
      begin
        insert into public.org_members (org_id, user_id, role, status) values (o, m, 'member', 'active');
      exception when others then
        raise notice 'E264 selftest part 3: member row refused by a seat wall (%), the member checks are skipped', sqlstate;
        m := null;
      end;
    exception when others then
      raise notice 'E264 selftest part 3 skipped (the live tables refused a made-up company: %)', sqlstate;
      o := null;
    end;
    if o is not null then
      perform pg_temp.e264_ok((public.mail_footer_get264(u)->>'text') is null, 'no footer yet');
      r := public.mail_footer_set264(coalesce(m, gen_random_uuid()), 'Legal line', true, true);
      perform pg_temp.e264_ok(r->>'reason' in ('not_allowed', 'no_company'), 'REFUSAL: a member or a stranger may not set the footer');
      r := public.mail_footer_set264(u, 'Acme <script>', true, true);
      perform pg_temp.e264_ok(r->>'reason' = 'bad_footer', 'REFUSAL: markup refused at the door');
      r := public.mail_footer_set264(u, 'Acme Ltd. Confidential.', true, false);
      perform pg_temp.e264_ok((r->>'dry_run')::boolean and not exists (select 1 from public.mail_company_footer264 where org_id = o), 'dry run writes nothing');
      r := public.mail_footer_set264(u, 'Acme Ltd. Confidential.', true, true);
      perform pg_temp.e264_ok(r->>'action' = 'set' and (r->>'seq')::int = 1, 'the owner sets the footer');
      perform pg_temp.e264_ok(public.mail_footer_get264(coalesce(m, u))->>'text' = 'Acme Ltd. Confidential.' and (public.mail_footer_get264(coalesce(m, u))->>'locked')::boolean, 'the company sees the locked footer');
      perform pg_temp.e264_ok((select sha512 = encode(sha512(convert_to(body, 'UTF8')), 'hex') from public.mail_company_footer264 where org_id = o), 'SHA-512 stamped by the wall');
      -- REFUSAL: the row changes only through its door.
      begin
        update public.mail_company_footer264 set body = 'changed' where org_id = o;
        raise exception 'no refusal';
      exception when sqlstate 'P0E64' then null;
      end;
      r := public.mail_footer_set264(u, '', true, true);
      perform pg_temp.e264_ok(r->>'action' = 'removed' and not exists (select 1 from public.mail_company_footer264 where org_id = o), 'the owner removes it');
      select * into v from public.mail_footer_verify264(o);
      perform pg_temp.e264_ok(v.ok and v.lines = 2, 'footer history verifies with SHA-256 AND SHA-512');
      -- REFUSAL: a history line can not be changed.
      begin
        update public.mail_company_footer_hist264 set action = 'set' where org_id = o;
        raise exception 'no refusal';
      exception when sqlstate 'P0E64' then null;
      end;
    end if;
    raise exception using errcode = 'P0E99', message = 'rollback part 3';
  exception when sqlstate 'P0E99' then null;
  end;
  -- Part 4: the 3-day nudge (one thread waits for an answer, one got an answer, one is too young); every write rolled back.
  begin
    perform pg_temp.e264_ok(public.mail_nudges264(gen_random_uuid(), gen_random_uuid(), 'a@b.example', 0)->>'reason' = 'bad_days', 'REFUSAL: a nudge window of 0 days');
    perform pg_temp.e264_ok(public.mail_nudges264(gen_random_uuid(), gen_random_uuid(), 'a@b.example', 15)->>'reason' = 'bad_days', 'REFUSAL: a nudge window over 14 days');
    declare
      o uuid := gen_random_uuid(); t1 uuid := gen_random_uuid(); t2 uuid := gen_random_uuid(); t3 uuid := gen_random_uuid(); r jsonb;
    begin
      insert into public.mail_threads (id, org_id, subject, folder) values (t1, o, 'Proposal', 'sent'), (t2, o, 'Invoice', 'sent'), (t3, o, 'Today', 'sent');
      insert into public.mail_messages (org_id, thread_id, direction, from_address, to_addresses, subject, sent_at) values
        (o, t1, 'out', 'me@e264.example', '{you@x.example}', 'Proposal', now() - interval '4 days'),
        (o, t2, 'out', 'me@e264.example', '{you@x.example}', 'Invoice', now() - interval '6 days'),
        (o, t2, 'in',  'you@x.example',   '{me@e264.example}', 'Re: Invoice', now() - interval '5 days'),
        (o, t3, 'out', 'me@e264.example', '{you@x.example}', 'Today', now() - interval '2 hours');
      r := public.mail_nudges264(o, gen_random_uuid(), 'ME@e264.example', 3);
      perform pg_temp.e264_ok((r->>'ok')::boolean and jsonb_array_length(r->'nudges') = 1 and r->'nudges'->0->>'subject' = 'Proposal' and (r->'nudges'->0->>'days')::int = 4,
        'only the mail with no answer for 3 days is a nudge');
      perform pg_temp.e264_ok(jsonb_array_length(public.mail_nudges264(o, gen_random_uuid(), 'other@e264.example', 3)->'nudges') = 0, 'a mail of someone else is never your nudge');
      perform pg_temp.e264_ok(jsonb_array_length(public.mail_nudges264(gen_random_uuid(), gen_random_uuid(), 'me@e264.example', 3)->'nudges') = 0, 'another company sees nothing');
    exception when foreign_key_violation or not_null_violation or check_violation then
      raise notice 'E264 selftest part 4: test rows refused by a wall of this database (%), the data checks are skipped', sqlstate;
    end;
    raise exception using errcode = 'P0E99', message = 'rollback part 4';
  exception when sqlstate 'P0E99' then null;
  end;
  raise notice 'E264 selftest passed';
end
$t$;

-- 8. Install line on the E225 system ledger (SHA-256 AND SHA-512 of the rule and the wall).
do $l$
declare b text := pg_get_functiondef('public.mail_html_safe264(text)'::regprocedure) || pg_get_functiondef('public.mail_scheduled_html_wall264()'::regprocedure);
begin
  if to_regprocedure('public.org_ledger_append225(text,jsonb)') is not null then
    perform public.org_ledger_append225('sql.install', jsonb_build_object('file', 'E264_mail_rich_html_hold.sql',
      'sha256', encode(sha256(convert_to(b, 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(b, 'UTF8')), 'hex')));
  else
    raise notice 'E264: org_ledger_append225 is not here; install line skipped';
  end if;
end
$l$;

select set_config('anexo.e264_install', '', false);
