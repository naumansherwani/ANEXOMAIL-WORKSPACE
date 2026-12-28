
-- TARGET-DB: AWAM DATABASE (schema cp). NOT the Desk database: scripts/awam-sql.sh runs this file on the awam database; ad-auto.sh and ad-sql-run.sh skip every file with this line.
-- ANEXOMAIL RESOLUTION HUB AD87 (awam P7 K11.3.C, the customer matters that ran on the old Bun server), 28 Dec 2026 PKT.
--   His 28 Dec 2026 08:29 words: "YEH AGAR AWAM SE RELATED MAMLA KA HAI JO KE HUB NE DEKHNA HAI TOH YEH HUB MAIN JAYE GA FOUNDER KA TALUQ NAHI HAI ... JO GENIUNLY FOUNDER SE RELATED HAI WOH
--   FOUNDER MAIN JAYE GA BAKI JO FOUNDER SE RELATED NAHI HAI WOH HUB MAIN JAYE GA AWAM KA AWAM SIDE PE JAYE GA, YAAD RKAHO". His 08:38 word on the split: "HAAN HAI".
--   24 closed doors (9 read, 15 write): companies and their write switch, a look record, mailboxes, Move-In work, the CRM switch, the reply queue, storage, health, speed, the admin overview.
--   NO MONEY on any Hub answer (his 22 Nov 2026 Desk law): no sum of money is read, and cp.hub_deck_nomoney87 removes any money key from every answer.
--   His 28 Dec 2026 09:23 words: "BHAI MOVE IN MERE SE RELATED NAHI HAI PAISON KA MAMLA POLAR DEKHTA HAI YEH HUB KA KAAM HAI INVOICES HUB NE MATCH KERNI HAI SAMJHAY. MERE PASS SIRF POLAR
--   NE PAISA SEND KERNA HAI ACCOUNTS MAIN WOH MERI TARF AYE GA": the Move-In invoice is a Hub door (movein/invoice): the Hub matches the invoice to its Move-In (state, due date, the
--   Polar checkout it belongs to); the amount is never read or answered here, Polar keeps the money and sends it to the founder.
-- LOVABLE FEATURES KEPT: the overviews, reply queue, CRM and company write switches, company list, look record, mailboxes and their provisioning, storage volumes, the whole Move-In cockpit work.
-- WEAK PARTS NOT CARRIED: a missing table shown as 0 or an empty list (now "not connected" with the table's name), counts cut at 1000 rows, writes in several steps with no record.
-- NEW: two switches that now really stop writes (the old ones stopped nothing), one transaction per write, a request id that never runs twice, a SHA-256 AND SHA-512 chain per write.
-- E-SERIES-READ: E224 (org_switches, org_break_glass, org_writes_ok224), E225 (org_ledger_append, install line), E285 (walls, RESTRICTIVE deny, DDL guard, rights through the retry helper).
--   AD21 (schema cp, role cp_lookup), AD86 (rights and install pattern) are asked, never copied, never changed.
-- SCHEMA-FIRST: public tables of the Lovable phases are read by name; a table that is not there is reported by its name. Writes call the existing functions (movein_transition, movein_arm_cutover,
--   movein_book_slot, storage_volume_register, org_chain_append), never a copy of them.
-- CARRIED FORWARD: AD86 (retry helper for rights, install line on the E225 ledger, walls ENABLE ALWAYS, DDL guard) and AD82 (counts only, no money on the Hub): the same patterns, both files unchanged.
-- ADVANCE-RESEARCH: [BL-HUB-DECK] the pages read for K11.3.C are listed in docs/claude/K11-3-OLD-ROAD-ZERO-FEATURE-CHECKLIST-28DEC.md, section K11.3.C WEB SEARCH.
-- DECISION-READ: docs/claude/FOUNDER-HUB-AWAM-SIDE-LAW-28DEC.md
-- CHECK-FILE: docs/claude/anexomail-command-center/admin-desk/sql/checks/AD87-check.sql
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
do $one_ad87$
begin
  execute $s0001$create schema if not exists cp
$s0001$;
  execute $s0002$select set_config('anexo.ad87_install', 'on', false)
$s0002$;
  execute $s0003$set check_function_bodies = off
$s0003$;
  execute $s0004$create or replace function pg_temp.ad87_ddl(p text) returns void language plpgsql as $h$
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if sqlerrm not like '%tuple concurrently updated%' or i = 30 then raise; end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$
$s0004$;
  execute $s0005$do $g$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'hub_deck_ddl87') then execute 'alter event trigger hub_deck_ddl87 disable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'hub_deck_drop87') then execute 'alter event trigger hub_deck_drop87 disable'; end if;
exception when insufficient_privilege then raise notice 'AD87: guard switch skipped (role)'; end $g$
$s0005$;
  execute $s0006$-- 1) THE CLOSED LIST OF DOORS AS DATA --------------------------------------------------------------------------------------------------------------------------------------
create table if not exists cp.hub_deck_door87 (door text primary key check (door ~ '^[a-z][a-z/:-]{2,60}$'), kind text not null check (kind in ('read','write')))
$s0006$;
  execute $s0007$create table if not exists cp.hub_deck_ledger87 (
  seq bigint primary key, at timestamptz not null, employee text not null, door text not null references cp.hub_deck_door87(door), subject text, request uuid not null unique,
  args256 text not null check (args256 ~ '^[0-9a-f]{64}$'), answer jsonb not null, prev256 text not null, prev512 text not null,
  line256 text not null check (line256 ~ '^[0-9a-f]{64}$'), line512 text not null check (line512 ~ '^[0-9a-f]{128}$'))
$s0007$;
  execute $s0008$create or replace function cp.hub_deck_line87(l cp.hub_deck_ledger87) returns text language sql immutable set search_path = pg_catalog as $$
  select concat_ws(E'\n', 'anexo-hub-deck-v1', l.seq, to_char(l.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US'), l.employee, l.door, coalesce(l.subject, '-'), l.request, l.args256,
                   encode(sha256(convert_to(l.answer::text, 'UTF8')), 'hex'), l.prev256, l.prev512) $$
$s0008$;
  execute $s0009$create or replace function cp.hub_deck_wall87() returns trigger language plpgsql set search_path = pg_catalog, public as $$
declare p cp.hub_deck_ledger87%rowtype; t text;
begin
  if tg_table_name = 'hub_deck_door87' then
    if coalesce(current_setting('anexo.ad87_install', true), '') <> 'on' then raise exception 'the hub deck door list changes only with its install' using errcode = 'P0A87'; end if;
    return case when tg_op = 'DELETE' then old else new end;
  end if;
  if tg_op <> 'INSERT' then raise exception 'the hub deck record is append-only' using errcode = 'P0A87'; end if;
  if coalesce(current_setting('anexo.ad87_door', true), '') <> 'on' then raise exception 'the hub deck record is written only by its door' using errcode = 'P0A87'; end if;
  select * into p from cp.hub_deck_ledger87 order by seq desc limit 1;
  new.seq := coalesce(p.seq, 0) + 1; new.at := clock_timestamp();
  new.prev256 := coalesce(p.line256, repeat('0', 64)); new.prev512 := coalesce(p.line512, repeat('0', 128));
  t := cp.hub_deck_line87(new);
  new.line256 := encode(sha256(convert_to(t, 'UTF8')), 'hex'); new.line512 := encode(sha512(convert_to(t, 'UTF8')), 'hex');
  return new;
end $$
$s0009$;
  execute $s0010$create or replace function cp.hub_deck_truncate87() returns trigger language plpgsql set search_path = pg_catalog as $$
begin raise exception 'the hub deck tables are never emptied' using errcode = 'P0A87'; end $$
$s0010$;
  execute $s0011$do $w$ declare t text; begin
  foreach t in array array['hub_deck_door87','hub_deck_ledger87'] loop
    perform pg_temp.ad87_ddl(format('drop trigger if exists deck_wall87 on cp.%I', t));
    perform pg_temp.ad87_ddl(format('create trigger deck_wall87 before insert or update or delete on cp.%I for each row execute function cp.hub_deck_wall87()', t));
    perform pg_temp.ad87_ddl(format('drop trigger if exists deck_empty87 on cp.%I', t));
    perform pg_temp.ad87_ddl(format('create trigger deck_empty87 before truncate on cp.%I for each statement execute function cp.hub_deck_truncate87()', t));
    perform pg_temp.ad87_ddl(format('alter table cp.%I enable always trigger deck_wall87', t));
    perform pg_temp.ad87_ddl(format('alter table cp.%I enable always trigger deck_empty87', t));
    perform pg_temp.ad87_ddl(format('alter table cp.%I enable row level security', t));
    perform pg_temp.ad87_ddl(format('alter table cp.%I force row level security', t));
    perform pg_temp.ad87_ddl(format('drop policy if exists deck_owner87 on cp.%I', t));
    perform pg_temp.ad87_ddl(format('create policy deck_owner87 on cp.%I for all to %I using (true) with check (true)', t, current_user));
  end loop;
end $w$
$s0011$;
  execute $s0012$insert into cp.hub_deck_door87 (door, kind) values
 ('admin/overview','read'), ('support/replies','read'), ('crm/state','read'), ('mailboxes','read'), ('glitch/health','read'), ('org/state','read'), ('org/list','read'), ('perf/overview','read'), ('storage/volumes','read'),
 ('support/replies/:id/replied','write'), ('movein/transition','write'), ('movein/schedule','write'), ('movein/mailbox','write'), ('movein/dns','write'), ('movein/runbook','write'),
 ('movein/exception','write'), ('movein/invoice','write'), ('crm/toggle','write'), ('org/kill-switch','write'), ('org/impersonate','write'), ('mailboxes/provision','write'), ('storage/volume','write'),
 ('movein/arm','write'), ('movein/rollback','write')
on conflict (door) do update set kind = excluded.kind
$s0012$;
  execute $s0013$-- 1b) THE TWO SWITCHES BECOME REAL (found 28 Dec 2026: nothing read crm_writes_enabled, so "stop CRM writes" stopped nothing; the company switch had no column to be written into) ------------
alter table public.organisations add column if not exists writes_enabled boolean not null default true
$s0013$;
  execute $s0014$do $mb$ begin if to_regclass('public.mailboxes') is not null then alter table public.mailboxes add column if not exists provision_requested_at timestamptz; end if; end $mb$
$s0014$;
  execute $s0015$create or replace function public.org_writes_flag_wall87() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  if new.writes_enabled is distinct from old.writes_enabled and coalesce(current_setting('role', true), 'none') in ('anon','authenticated') then raise exception 'only the Resolution Hub changes this switch' using errcode = '42501'; end if;
  return new;
end $$
$s0015$;
  execute $s0016$-- SECURITY DEFINER: a signed-in person may not read org_switches himself; without it the switch would look "on" to him (or break his write)
create or replace function public.crm_pause_wall87() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if not coalesce((select s.value #>> '{}' = 'true' from public.org_switches s where s.key = 'crm_writes_enabled'), true) then raise exception 'CRM changes are paused right now. Please try again later.' using errcode = '55000'; end if;
  return null;
end $$
$s0016$;
  execute $s0017$do $sw$ declare t text; begin
  -- first install only: an old "off" that never stopped anything must not suddenly stop the customers' CRM
  if not exists (select 1 from pg_trigger where tgname = 'crm_pause87') then
    update public.org_switches set value = 'true'::jsonb where key = 'crm_writes_enabled' and value #>> '{}' is distinct from 'true';   -- names no other column: an old table shape may lack updated_at
  end if;
  -- the switch table has row security (E224 policy only for service_role); if it is owned by another role, the role that installs AD87 (the owner of the doors below) could
  -- neither read nor write it and the switch would always look on (found by his 28 Dec 2026 09:23 Supabase editor run: 'the switch is off'): give that role its own policy
  perform pg_temp.ad87_ddl('drop policy if exists org_switches_hub87 on public.org_switches');
  perform pg_temp.ad87_ddl(format('create policy org_switches_hub87 on public.org_switches for all to %I using (true) with check (true)', current_user));
  perform pg_temp.ad87_ddl(format('grant select, insert, update on public.org_switches to %I', current_user));
  perform pg_temp.ad87_ddl('drop trigger if exists org_writes_flag87 on public.organisations');
  perform pg_temp.ad87_ddl('create trigger org_writes_flag87 before update on public.organisations for each row execute function public.org_writes_flag_wall87()');
  for t in select c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname ~ '^crm_' and c.relname !~ '(audit|log|ledger)$' loop
    perform pg_temp.ad87_ddl(format('drop trigger if exists crm_pause87 on public.%I', t));
    perform pg_temp.ad87_ddl(format('create trigger crm_pause87 before insert or update or delete on public.%I for each statement execute function public.crm_pause_wall87()', t));
  end loop;
end $sw$
$s0017$;
  execute $s0018$-- 2) HELPERS: a missing table is named, never shown as nothing; money never leaves -----------------------------------------------------------------------------------------
create or replace function cp.hub_deck_rows87(p_rel text, p_tail text default '') returns jsonb language plpgsql stable set search_path = pg_catalog, public as $$
declare r jsonb;
begin
  if p_rel !~ '^[a-z_0-9]+$' then raise exception 'bad relation' using errcode = '22023'; end if;
  if to_regclass('public.' || p_rel) is null then raise exception 'deck_missing:%', p_rel using errcode = 'P0E89'; end if;
  execute format('select coalesce(jsonb_agg(to_jsonb(t)), ''[]''::jsonb) from (select * from public.%I %s) t', p_rel, p_tail) into r;
  return r;
end $$
$s0018$;
  execute $s0019$create or replace function cp.hub_deck_call87(p_fn text) returns jsonb language plpgsql stable set search_path = pg_catalog, public as $$
declare r jsonb;
begin
  if p_fn not in ('founder_admin_overview','founder_perf_overview','glitch_health') then raise exception 'bad call' using errcode = '22023'; end if;
  if to_regprocedure('public.' || p_fn || '()') is null then raise exception 'deck_missing:%', p_fn using errcode = 'P0E89'; end if;
  execute format('select public.%I()', p_fn) into r;
  return r;
end $$
$s0019$;
  execute $s0020$create or replace function cp.hub_deck_switch87(p_key text) returns boolean language sql stable security definer set search_path = pg_catalog, public as $$
  select coalesce((select case when jsonb_typeof(s.value) = 'object' then s.value ->> 'enabled' else s.value #>> '{}' end = 'true' from public.org_switches s where s.key = p_key), true) $$
$s0020$;
  execute $s0021$-- WRITE ONE SWITCH, WHATEVER SHAPE THE TABLE HAS (found 28 Dec 2026 10:05 by his Supabase editor run: "a field has the wrong shape". On his database org_switches is an
-- OLDER table (E231 18b) that keeps an old column NOT NULL, so a new row with only key, value and updated_at was refused). The row is updated by key; when none exists the
-- insert fills every NOT NULL column that has no default from the table's own catalog: an old name column gets the key, an old on/off column gets the value, any other gets
-- a neutral value of its own type. updated_at is set only where the column exists. Nothing is guessed from outside the catalog.
create or replace function cp.hub_deck_switch_set87(p_key text, p_val jsonb) returns void language plpgsql security definer set search_path = pg_catalog, public, extensions as $$
declare c record; cols text := 'key, value'; vals text := '$1, $2'; has_upd boolean; e text; k int;
begin
  if p_key !~ '^[a-z_]{3,40}$' or jsonb_typeof(p_val) is distinct from 'boolean' then raise exception 'a switch is a name and true or false' using errcode = '22023'; end if;
  has_upd := exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'org_switches' and column_name = 'updated_at');
  execute 'update public.org_switches set value = $2' || case when has_upd then ', updated_at = now()' else '' end || ' where key = $1' using p_key, p_val;
  get diagnostics k = row_count;   -- EXECUTE never sets FOUND, so the row count decides
  if k > 0 then return; end if;
  if has_upd then cols := cols || ', updated_at'; vals := vals || ', now()'; end if;
  for c in select a.attname, format_type(a.atttypid, a.atttypmod) as ty, t.typcategory as cat
             from pg_attribute a join pg_type t on t.oid = a.atttypid
            where a.attrelid = 'public.org_switches'::regclass and a.attnum > 0 and not a.attisdropped and a.attnotnull and a.attidentity = '' and a.attgenerated = ''
              and not a.atthasdef and a.attname not in ('key', 'value', 'updated_at') order by a.attnum loop
    e := case
      when c.attname in ('name', 'switch', 'switch_key', 'code', 'flag') and c.cat = 'S' then '$1'
      when c.attname in ('enabled', 'is_enabled', 'on', 'state', 'val', 'setting') and c.ty = 'boolean' then '($2 #>> ''{}'')::boolean'
      when c.attname in ('enabled', 'is_enabled', 'on', 'state', 'val', 'setting') and c.cat = 'S' then '($2 #>> ''{}'')'
      when c.ty in ('jsonb', 'json') then '$2::' || c.ty
      when c.ty = 'uuid' then 'gen_random_uuid()'
      when c.ty = 'boolean' then '($2 #>> ''{}'')::boolean'
      when c.cat = 'S' then '$1'
      when c.cat = 'N' then '0'
      when c.cat = 'D' then 'now()'
      else null end;
    if e is null then raise exception 'org_switches has a required column % (%) this door cannot fill', c.attname, c.ty using errcode = '22023'; end if;
    cols := cols || ', ' || quote_ident(c.attname); vals := vals || ', ' || e || '::' || c.ty;
  end loop;
  execute format('insert into public.org_switches (%s) values (%s)', cols, vals) using p_key, p_val;
end $$
$s0021$;
  execute $s0022$create or replace function cp.hub_deck_nomoney87(j jsonb) returns jsonb language sql immutable set search_path = pg_catalog, cp as $$
  select case jsonb_typeof(j)
    when 'object' then (select coalesce(jsonb_object_agg(e.key, cp.hub_deck_nomoney87(e.value)), '{}'::jsonb) from jsonb_each(j) e
                        where e.key !~* '(amount|price|_gbp|(^|_)(mrr|arr)($|_)|revenue|payment|refund|iban|card|polar|pipeline_value)')   -- no-money-gate-ok: this line refuses the word
    when 'array' then (select coalesce(jsonb_agg(cp.hub_deck_nomoney87(a.value) order by a.o), '[]'::jsonb) from jsonb_array_elements(j) with ordinality a(value, o))
    else j end $$
$s0022$;
  execute $s0023$create or replace function cp.hub_deck_uuid87(p jsonb, k text) returns uuid language plpgsql immutable set search_path = pg_catalog as $$
begin
  if coalesce(p ->> k, '') !~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$' then raise exception '% is required', k using errcode = '22023'; end if;
  return (p ->> k)::uuid;
end $$
$s0023$;
  execute $s0024$create or replace function cp.hub_deck_text87(p jsonb, k text, lo int, hi int) returns text language plpgsql immutable set search_path = pg_catalog as $$
declare v text := btrim(coalesce(p ->> k, ''));
begin
  if char_length(v) < lo or char_length(v) > hi then raise exception '% needs % to % characters', k, lo, hi using errcode = '22023'; end if;
  return nullif(v, '');
end $$
$s0024$;
  execute $s0025$-- 3) THE READ DOOR ---------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function cp.hub_deck_read(p_door text) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public, extensions set statement_timeout = '6s' as $$
declare a jsonb; b jsonb; o jsonb; miss text;
begin
  if not exists (select 1 from cp.hub_deck_door87 where door = p_door and kind = 'read') then return null; end if;
  begin
    case p_door
    when 'admin/overview' then o := cp.hub_deck_call87('founder_admin_overview');
    when 'perf/overview' then o := cp.hub_deck_call87('founder_perf_overview');
    when 'glitch/health' then o := cp.hub_deck_call87('glitch_health') || jsonb_build_object('channel', 'email');
    when 'support/replies' then
      a := cp.hub_deck_rows87('founder_reply_queue', 'order by respond_by');
      select jsonb_build_object('replies', coalesce(jsonb_agg(x || jsonb_build_object('overdue', x ->> 'state' = 'awaiting_reply' and (x ->> 'respond_by')::timestamptz < now(),
        'remaining_minutes', greatest(0, floor(extract(epoch from (x ->> 'respond_by')::timestamptz - now()) / 60)))), '[]'::jsonb)) into o from jsonb_array_elements(a) x;
    when 'crm/state' then
      select jsonb_build_object('crm_writes_enabled', cp.hub_deck_switch87('crm_writes_enabled'), 'deals_total', (select count(*) from public.crm_deals), 'leads_total', (select count(*) from public.crm_leads),
        'open_deals', (select count(*) from public.crm_deals x where coalesce(x.stage::text, '') not in ('won','lost')),
        'quiet_14_days', (select count(*) from public.crm_deals x where coalesce(x.stage::text, '') not in ('won','lost') and x.updated_at < now() - interval '14 days')) into o;
    when 'mailboxes' then o := jsonb_build_object('mailboxes', cp.hub_deck_rows87('mailboxes', 'order by purpose, address'));
    when 'org/state' then
      a := cp.hub_deck_rows87('organisations', 'where deleted_at is null'); b := cp.hub_deck_rows87('org_break_glass');
      o := jsonb_build_object('org_writes_enabled', cp.hub_deck_switch87('org_writes_enabled'), 'organisations', jsonb_array_length(a),
        'users', (select count(distinct m.user_id) from public.org_members m where coalesce(m.status, 'active') = 'active'),
        'break_glass_active', (select count(*) from jsonb_array_elements(b) x where x ->> 'state' = 'active' and (x ->> 'expires_at')::timestamptz > now()),
        'ledger_ok', (select v.ok from public.org_chain_verify() v), 'last_write_at', (select max(l.at) from cp.hub_deck_ledger87 l where l.door = 'org/kill-switch'));
    when 'org/list' then
      a := cp.hub_deck_rows87('organisations', 'where deleted_at is null order by created_at desc');
      select jsonb_build_object('organisations', coalesce(jsonb_agg(jsonb_build_object('id', x ->> 'id', 'name', x ->> 'name', 'primary_domain', x ->> 'domain', 'created_at', x ->> 'created_at',
        'seats_used', (select count(*) from public.org_members m where m.org_id = (x ->> 'id')::uuid and coalesce(m.status, 'active') = 'active'),
        'writes_enabled', coalesce((x ->> 'writes_enabled')::boolean, true))), '[]'::jsonb)) into o from jsonb_array_elements(a) x;
    when 'storage/volumes' then
      a := cp.hub_deck_rows87('storage_capacity_health', 'order by percent desc nulls last');
      o := jsonb_build_object('volumes', a, 'capacity_bytes', (select coalesce(sum((x ->> 'capacity_bytes')::numeric), 0) from jsonb_array_elements(a) x), 'used_bytes', (select coalesce(sum((x ->> 'used_bytes')::numeric), 0) from jsonb_array_elements(a) x),
        'logical_used_bytes', (select coalesce(sum(m.used_emails_bytes + m.used_attachments_bytes + m.used_files_bytes), 0) from public.mailbox_storage m),
        'writable_volumes', (select count(*) from jsonb_array_elements(a) x where x ->> 'accepts_new' = 'true'), 'worst_level', a -> 0 ->> 'level');
    end case;
  exception when sqlstate 'P0E89' then
    miss := replace(sqlerrm, 'deck_missing:', '');
    return jsonb_build_object('door', p_door, 'connected', false, 'missing', miss, 'as_of', now());
  when undefined_table or undefined_column or undefined_function then
    return jsonb_build_object('door', p_door, 'connected', false, 'missing', left(sqlerrm, 160), 'as_of', now());
  end;
  return jsonb_build_object('door', p_door, 'connected', true, 'as_of', now(), 'data', cp.hub_deck_nomoney87(coalesce(o, '{}'::jsonb)));
end $$
$s0025$;
  execute $s0026$-- 4) THE WRITE DOOR: closed list, one transaction, one record line, a request id that never runs twice. A refusal is an answer, never a half change -------------------------
create or replace function cp.hub_deck_write(p_employee text, p_door text, p_args jsonb, p_request uuid, p_dry boolean default false) returns jsonb
language plpgsql security definer set search_path = pg_catalog, public, extensions set statement_timeout = '7s' as $$
declare h text; old cp.hub_deck_ledger87%rowtype; o jsonb; v uuid; subj text; t text; n int; w text; why text;
begin
  if not exists (select 1 from cp.hub_deck_door87 where door = p_door and kind = 'write') then return null; end if;
  if coalesce(p_employee, '') !~ '^[A-Za-z0-9._:@-]{1,64}$' then return jsonb_build_object('ok', false, 'why', 'who is asking is not known'); end if;
  if p_args is null or jsonb_typeof(p_args) <> 'object' or length(p_args::text) > 8000 then return jsonb_build_object('ok', false, 'why', 'the request has the wrong shape'); end if;
  if p_request is null then return jsonb_build_object('ok', false, 'why', 'a request id is required'); end if;
  h := encode(sha256(convert_to(p_door || E'\n' || p_args::text, 'UTF8')), 'hex');
  if p_dry then return jsonb_build_object('ok', true, 'dry_run', true, 'door', p_door, 'target', h); end if;
  perform pg_advisory_xact_lock(hashtextextended('hub_deck87', 0));
  select * into old from cp.hub_deck_ledger87 where request = p_request;
  if found then
    if old.employee <> p_employee or old.door <> p_door or old.args256 <> h then return jsonb_build_object('ok', false, 'why', 'this request id was already used for another change'); end if;
    return jsonb_build_object('ok', true, 'door', p_door, 'replayed', true, 'result', old.answer);
  end if;
  begin
    case p_door
    when 'support/replies/:id/replied' then
      v := cp.hub_deck_uuid87(p_args, 'id'); subj := v::text;
      update public.founder_reply_queue set state = 'replied', replied_at = coalesce(replied_at, now()) where id = v returning jsonb_build_object('id', id, 'state', state, 'replied_at', replied_at) into o;
      if o is null then raise exception 'no such reply' using errcode = '22023'; end if;
    when 'crm/toggle' then
      if jsonb_typeof(p_args -> 'crm_writes_enabled') is distinct from 'boolean' then raise exception 'crm_writes_enabled must be true or false' using errcode = '22023'; end if;
      perform cp.hub_deck_switch_set87('crm_writes_enabled', p_args -> 'crm_writes_enabled');
      subj := p_args ->> 'crm_writes_enabled'; o := jsonb_build_object('ok', true, 'crm_writes_enabled', p_args -> 'crm_writes_enabled');
    when 'org/kill-switch' then
      if jsonb_typeof(p_args -> 'org_writes_enabled') = 'boolean' and not p_args ? 'organisation_id' then
        perform cp.hub_deck_switch_set87('org_writes_enabled', p_args -> 'org_writes_enabled');
        subj := 'all companies'; w := p_args ->> 'org_writes_enabled'; perform public.org_chain_append('hub', case when w = 'true' then 'global.writes.enable' else 'global.writes.disable' end, null, null, null);
      elsif jsonb_typeof(p_args -> 'writes_enabled') = 'boolean' then
        v := cp.hub_deck_uuid87(p_args, 'organisation_id');
        if not exists (select 1 from public.organisations where id = v) then raise exception 'no such company' using errcode = '22023'; end if;
        update public.organisations set writes_enabled = (p_args ->> 'writes_enabled')::boolean where id = v;
        subj := v::text; w := p_args ->> 'writes_enabled'; perform public.org_chain_append('hub', case when w = 'true' then 'org.writes.enable' else 'org.writes.disable' end, v::text, null, v);
      else raise exception 'say which switch: org_writes_enabled, or organisation_id with writes_enabled' using errcode = '22023'; end if;
      o := jsonb_build_object('ok', true, 'writes_enabled', w = 'true');
    when 'org/impersonate' then
      v := cp.hub_deck_uuid87(p_args, 'user_id'); t := cp.hub_deck_text87(p_args, 'reason', 12, 400); subj := v::text;
      if (select count(*) from cp.hub_deck_ledger87 where door = p_door and at > now() - interval '24 hours') >= 5 then raise exception 'five looks a day are the limit' using errcode = '22023'; end if;
      if not exists (select 1 from public.org_members where user_id = v) then raise exception 'no such person in a company' using errcode = '22023'; end if;
      for v in select distinct org_id from public.org_members where user_id = (p_args ->> 'user_id')::uuid loop perform public.org_chain_append('hub', 'hub.look', subj || ' :: ' || t, null, v); end loop;
      o := jsonb_build_object('ok', true, 'recorded', true, 'ends_at', now() + interval '15 minutes', 'session', null, 'note', 'The look is on the company''s own record. No customer session is handed out.');
    when 'mailboxes/provision' then
      if jsonb_typeof(p_args -> 'addresses') is distinct from 'array' or jsonb_array_length(p_args -> 'addresses') not between 1 and 50 then raise exception 'name 1 to 50 addresses' using errcode = '22023'; end if;
      update public.mailboxes set provision_requested_at = now() where lower(address) in (select lower(btrim(x)) from jsonb_array_elements_text(p_args -> 'addresses') x);
      get diagnostics n = row_count; subj := n || ' mailboxes'; o := jsonb_build_object('requested', n);
    when 'storage/volume' then
      t := cp.hub_deck_text87(p_args, 'name', 2, 80);
      if coalesce(p_args ->> 'kind', 'storage_box') not in ('local','storage_box','object','external') then raise exception 'unknown kind' using errcode = '22023'; end if;
      if p_args ? 'endpoint' and coalesce(p_args ->> 'endpoint', '') !~ '^[A-Za-z0-9._:/@-]{3,200}$' then raise exception 'the endpoint has the wrong shape' using errcode = '22023'; end if;
      if coalesce(p_args ->> 'capacity_bytes', '') !~ '^[1-9][0-9]{8,15}$' then raise exception 'capacity_bytes is required' using errcode = '22023'; end if;
      v := public.storage_volume_register(t, coalesce(p_args ->> 'kind', 'storage_box'), (p_args ->> 'capacity_bytes')::bigint, p_args ->> 'endpoint', coalesce(p_args ->> 'drain_others', '') = 'true');
      subj := v::text; o := jsonb_build_object('ok', true, 'volume_id', v);
    else
      v := cp.hub_deck_uuid87(p_args, 'deal_id'); subj := v::text;
      if not exists (select 1 from public.movein_deals where id = v) then raise exception 'no such Move-In' using errcode = '22023'; end if;
      case p_door
      when 'movein/transition' then
        o := public.movein_transition(v, cp.hub_deck_text87(p_args, 'to', 2, 40)::public.movein_state, 'hub', p_args ->> 'reason', p_args ->> 'evidence', null);
        if o ->> 'ok' = 'false' then return jsonb_build_object('ok', false, 'why', 'the Move-In stays where it is: ' || coalesce(o ->> 'reason', o ->> 'error', 'not allowed')); end if;   -- RETURN, not raise: the blocked try stays on the Move-In's own record
      when 'movein/arm' then
        o := public.movein_arm_cutover(v, 'hub');
        if o ->> 'ok' = 'false' then return jsonb_build_object('ok', false, 'why', 'the cutover is not ready: ' || coalesce(o ->> 'reason', o ->> 'error', 'a check is missing')); end if;
      when 'movein/schedule' then
        if (p_args ? 'window_start') <> (p_args ? 'window_end') then raise exception 'give both the start and the end of the window' using errcode = '22023'; end if;
        if (p_args ->> 'window_end')::timestamptz <= (p_args ->> 'window_start')::timestamptz then raise exception 'the window ends before it starts' using errcode = '22023'; end if;
        o := public.movein_book_slot(v, (p_args ->> 'month')::date);
        if p_args ? 'window_start' or p_args ? 'window_end' then
          update public.movein_deals set cutover_window_start = (p_args ->> 'window_start')::timestamptz, cutover_window_end = (p_args ->> 'window_end')::timestamptz, updated_at = now() where id = v; end if;
      when 'movein/mailbox' then
        t := lower(cp.hub_deck_text87(p_args, 'address', 6, 254)); if t !~ '^[^@\s]+@[^@\s]+\.[a-z]{2,}$' then raise exception 'the address is not a mail address' using errcode = '22023'; end if;
        insert into public.movein_mailboxes as m (deal_id, address, destination, source_provider, size_mb, messages_source, messages_copied, messages_verified, folders_found, contacts_count, calendar_events, aliases_count, signatures_count,
          source_credentials, destination_status, result, exceptions, operator, verified_at, last_checked_at, updated_at)
        select v, t, x.destination, x.source_provider, x.size_mb, greatest(coalesce(x.messages_source, 0), 0), greatest(coalesce(x.messages_copied, 0), 0), greatest(coalesce(x.messages_verified, 0), 0), greatest(coalesce(x.folders_found, 0), 0),
          greatest(coalesce(x.contacts_count, 0), 0), greatest(coalesce(x.calendar_events, 0), 0), greatest(coalesce(x.aliases_count, 0), 0), greatest(coalesce(x.signatures_count, 0), 0), coalesce(x.source_credentials, 'PENDING'),
          coalesce(x.destination_status, 'PENDING'), coalesce(x.result, 'PENDING')::public.movein_result, greatest(coalesce(x.exceptions, 0), 0), 'hub', case when x.result = 'VERIFIED' then now() end, now(), now()
        from jsonb_to_record(p_args) as x(destination text, source_provider text, size_mb numeric, messages_source int, messages_copied int, messages_verified int, folders_found int, contacts_count int, calendar_events int, aliases_count int,
          signatures_count int, source_credentials text, destination_status text, result text, exceptions int)
        on conflict (deal_id, address) do update set destination = excluded.destination, source_provider = excluded.source_provider, size_mb = excluded.size_mb, messages_source = excluded.messages_source, messages_copied = excluded.messages_copied,
          messages_verified = excluded.messages_verified, folders_found = excluded.folders_found, contacts_count = excluded.contacts_count, calendar_events = excluded.calendar_events, aliases_count = excluded.aliases_count,
          signatures_count = excluded.signatures_count, source_credentials = excluded.source_credentials, destination_status = excluded.destination_status, result = excluded.result, exceptions = excluded.exceptions, operator = 'hub',
          verified_at = excluded.verified_at, last_checked_at = now(), updated_at = now()
        returning to_jsonb(m) into o; o := jsonb_build_object('mailbox', o); perform public.movein_health(v);
      when 'movein/dns' then
        insert into public.movein_dns_checks as c (deal_id, phase, domain, record, hostname, resolver, expected, observed, result, reason)
        values (v, case when p_args ->> 'phase' = 'POST' then 'POST' else 'PRE' end, lower(cp.hub_deck_text87(p_args, 'domain', 3, 253)), upper(cp.hub_deck_text87(p_args, 'record', 1, 20)), p_args ->> 'hostname', p_args ->> 'resolver',
          p_args ->> 'expected', p_args ->> 'observed', coalesce(p_args ->> 'result', 'PENDING')::public.movein_result, p_args ->> 'reason') returning to_jsonb(c) into o;
        o := jsonb_build_object('check', o); perform public.movein_health(v);
      when 'movein/runbook' then
        update public.movein_runbook set result = coalesce(p_args ->> 'result', 'PENDING')::public.movein_result, evidence = p_args ->> 'evidence', operator = 'hub', completed_at = case when p_args ->> 'result' = 'VERIFIED' then now() end
         where deal_id = v and step_key = cp.hub_deck_text87(p_args, 'step_key', 1, 80);
        if not found then raise exception 'no such step' using errcode = '22023'; end if;
        o := jsonb_build_object('ok', true, 'cutover_ready', public.movein_cutover_ready(v)); perform public.movein_health(v);
      when 'movein/invoice' then
        t := p_args ->> 'leg'; if t is null or t not in ('deposit','final') then raise exception 'leg is deposit or final' using errcode = '22023'; end if;
        perform public.movein_sync_payments(v);   -- the two legs exist before they are matched (found 28 Dec 2026: a first invoice of a new Move-In was refused as paid or void)
        if p_args ? 'intent_id' then perform public.movein_attach_intent(v, t, cp.hub_deck_uuid87(p_args, 'intent_id')); end if;
        if p_args ? 'due_at' then
          update public.movein_payments set due_at = (p_args ->> 'due_at')::timestamptz, state = 'invoiced', invoiced_at = now(), updated_at = now() where deal_id = v and leg = t and state in ('due','invoiced');
          if not found then raise exception 'this part of the Move-In is already paid or void' using errcode = '22023'; end if; end if;
        perform public.movein_sync_payments(v);
        insert into public.movein_audit (deal_id, actor, actor_id, action, reason) values (v, 'hub', null, 'invoice_matched', t);
        select jsonb_build_object('legs', coalesce(jsonb_agg(jsonb_build_object('leg', p.leg, 'state', p.state, 'due_at', p.due_at, 'invoiced_at', p.invoiced_at, 'paid_at', p.paid_at, 'matched', p.intent_id is not null) order by p.leg), '[]'::jsonb))
          into o from public.movein_payments p where p.deal_id = v;  -- no-money-gate-ok: no sum of money is read or returned here
      when 'movein/exception' then
        if p_args ? 'resolve_id' then
          update public.movein_exceptions set resolved_at = now(), resolved_by = 'hub' where id = cp.hub_deck_uuid87(p_args, 'resolve_id') and deal_id = v and resolved_at is null;
          if not found then raise exception 'no open exception with this id on this Move-In' using errcode = '22023'; end if; o := jsonb_build_object('ok', true, 'resolved', p_args ->> 'resolve_id');
        else
          insert into public.movein_exceptions as e (deal_id, scope, ref, severity, reason, required_action, blocks_cutover) values (v, coalesce(p_args ->> 'scope', 'general'), p_args ->> 'ref', coalesce(p_args ->> 'severity', 'WARNING')::public.movein_result,
            cp.hub_deck_text87(p_args, 'reason', 3, 500), p_args ->> 'required_action', coalesce(p_args ->> 'blocks_cutover', '') = 'true') returning to_jsonb(e) into o; o := jsonb_build_object('exception', o); end if;
        perform public.movein_health(v);
      when 'movein/rollback' then
        if p_args ? 'use_id' then
          update public.movein_rollback_points set available = false, used_at = now() where id = cp.hub_deck_uuid87(p_args, 'use_id') and deal_id = v and available;
          if not found then raise exception 'no unused rollback point with this id on this Move-In' using errcode = '22023'; end if;
          insert into public.movein_audit (deal_id, actor, actor_id, action, reason) values (v, 'hub', null, 'rollback_used', cp.hub_deck_text87(p_args, 'reason', 8, 500)); o := jsonb_build_object('ok', true, 'used', p_args ->> 'use_id');
        else
          insert into public.movein_rollback_points as r (deal_id, label, operator, source_state, destination_state, dns_state, verification_state) values (v, coalesce(cp.hub_deck_text87(p_args, 'label', 0, 80), 'pre-cutover'), 'hub',
            coalesce(p_args -> 'source_state', '{}'), coalesce(p_args -> 'destination_state', '{}'), coalesce(p_args -> 'dns_state', '{}'), coalesce(p_args -> 'verification_state', '{}')) returning to_jsonb(r) into o;
          insert into public.movein_audit (deal_id, actor, actor_id, action, reason) values (v, 'hub', null, 'rollback_point_recorded', coalesce(p_args ->> 'label', 'pre-cutover')); o := jsonb_build_object('rollback', o); end if;
      end case;
    end case;
  exception when undefined_table or undefined_column or undefined_function then return jsonb_build_object('ok', false, 'why', 'this part is not connected to the database yet');
  when invalid_text_representation or invalid_datetime_format or datetime_field_overflow or numeric_value_out_of_range or not_null_violation or check_violation then return jsonb_build_object('ok', false, 'why', 'a field has the wrong shape');
  when sqlstate '22023' then get stacked diagnostics why = message_text; return jsonb_build_object('ok', false, 'why', why);
  when others then
    raise log 'hub deck % refused: % %', p_door, sqlstate, sqlerrm;
    return jsonb_build_object('ok', false, 'why', 'the change was not saved');
  end;
  o := cp.hub_deck_nomoney87(coalesce(o, '{}'::jsonb));
  perform set_config('anexo.ad87_door', 'on', true);
  insert into cp.hub_deck_ledger87 (seq, at, employee, door, subject, request, args256, answer, prev256, prev512, line256, line512)
  values (0, now(), p_employee, p_door, left(subj, 200), p_request, h, o, '', '', repeat('0', 64), repeat('0', 128));
  perform set_config('anexo.ad87_door', '', true);
  return jsonb_build_object('ok', true, 'door', p_door, 'result', o);
end $$
$s0026$;
  execute $s0027$-- 5) VERIFY, DRIFT CENSUS, DDL GUARD ---------------------------------------------------------------------------------------------------------------------------------------
create or replace function cp.hub_deck_verify87() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare l cp.hub_deck_ledger87%rowtype; p256 text := repeat('0', 64); p512 text := repeat('0', 128); n bigint := 0; t text;
begin
  for l in select * from cp.hub_deck_ledger87 order by seq loop
    n := n + 1; t := cp.hub_deck_line87(l);
    if l.seq <> n or l.prev256 <> p256 or l.prev512 <> p512 or l.line256 <> encode(sha256(convert_to(t, 'UTF8')), 'hex') or l.line512 <> encode(sha512(convert_to(t, 'UTF8')), 'hex') then
      return jsonb_build_object('ok', false, 'broken_at', l.seq, 'lines', n); end if;
    p256 := l.line256; p512 := l.line512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'head256', p256);
end $$
$s0027$;
  execute $s0028$create or replace function cp.hub_deck_drift87() returns table (what text) language sql stable security definer set search_path = pg_catalog, public as $$
  select 'doors_not_24' where (select count(*) from cp.hub_deck_door87) <> 24 or (select count(*) from cp.hub_deck_door87 where kind = 'read') <> 9
  union all select 'wall_off:' || t.tgrelid::regclass from pg_trigger t where t.tgname in ('deck_wall87','deck_empty87') and t.tgenabled <> 'A'
  union all select 'wall_missing' where (select count(*) from pg_trigger where tgname in ('deck_wall87','deck_empty87')) <> 4
  union all select 'rls_not_forced:' || c.relname from pg_class c where c.relname in ('hub_deck_door87','hub_deck_ledger87') and c.relnamespace = 'cp'::regnamespace and not c.relforcerowsecurity
  union all select 'client_right:' || p.proname from pg_proc p, (values ('anon'),('authenticated')) r(n) where p.pronamespace = 'cp'::regnamespace and p.proname ~ '^hub_deck' and exists (select 1 from pg_roles where rolname = r.n) and has_function_privilege(r.n, p.oid, 'execute') and has_schema_privilege(r.n, 'cp', 'usage')
  union all select 'crm_switch_not_real:' || c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname in ('crm_deals','crm_leads') and not exists (select 1 from pg_trigger t where t.tgrelid = c.oid and t.tgname = 'crm_pause87' and t.tgenabled <> 'D')
  union all select 'company_switch_not_real' where not exists (select 1 from pg_attribute where attrelid = 'public.organisations'::regclass and attname = 'writes_enabled' and not attisdropped)
  union all select 'record_broken' where not (cp.hub_deck_verify87() ->> 'ok')::boolean $$
$s0028$;
  execute $s0029$create or replace function cp.hub_deck_guard87() returns event_trigger language plpgsql set search_path = pg_catalog, public as $$
declare r record;
begin
  if coalesce(current_setting('anexo.ad87_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ 'hub_deck_[a-z]+87|deck_(wall|empty|owner)87' then raise exception 'AD87 guard: % belongs to the hub deck', r.object_identity using errcode = 'P0A87'; end if; end loop; return;
  end if;
  if tg_tag in ('GRANT','REVOKE') and current_query() ~* 'hub_deck' then raise exception 'AD87 guard: the rights of the hub deck change only with its install' using errcode = 'P0A87'; end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.object_identity ~ '^cp\.hub_deck' then raise exception 'AD87 guard: % changes only with its install', r.object_identity using errcode = 'P0A87'; end if; end loop;
end $$
$s0029$;
  execute $s0030$-- 6) RIGHTS, after the last function, through the retry helper: cp_lookup runs the two doors and the verifier, nothing else ----------------------------------------------------
do $r$ declare f record; t text; begin
  foreach t in array array['hub_deck_door87','hub_deck_ledger87'] loop
    perform pg_temp.ad87_ddl(format('revoke all on table cp.%I from public', t));
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.ad87_ddl(format('revoke all on table cp.%I from anon, authenticated, service_role', t)); end if;
    if exists (select 1 from pg_roles where rolname = 'cp_lookup') then perform pg_temp.ad87_ddl(format('revoke all on table cp.%I from cp_lookup', t)); end if;
  end loop;
  for f in select p.oid::regprocedure::text s, p.proname, n.nspname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where (n.nspname = 'cp' and p.proname ~ '^hub_deck') or (n.nspname = 'public' and p.proname in ('org_writes_flag_wall87','crm_pause_wall87')) loop
    perform pg_temp.ad87_ddl('revoke all on function ' || f.s || ' from public');
    if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.ad87_ddl('revoke all on function ' || f.s || ' from anon, authenticated, service_role'); end if;
    if exists (select 1 from pg_roles where rolname = 'cp_lookup') then
      perform pg_temp.ad87_ddl('revoke all on function ' || f.s || ' from cp_lookup');
      if f.proname in ('hub_deck_read','hub_deck_write','hub_deck_verify87') then perform pg_temp.ad87_ddl('grant execute on function ' || f.s || ' to cp_lookup'); end if;
    end if;
  end loop;
end $r$
$s0030$;
  execute $s0031$do $e$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'hub_deck_ddl87') then execute 'drop event trigger hub_deck_ddl87'; end if;
  execute 'create event trigger hub_deck_ddl87 on ddl_command_end when tag in (''ALTER TABLE'',''CREATE FUNCTION'',''ALTER FUNCTION'',''CREATE TRIGGER'',''CREATE POLICY'',''ALTER POLICY'',''GRANT'',''REVOKE'') execute function cp.hub_deck_guard87()';
  if not exists (select 1 from pg_event_trigger where evtname = 'hub_deck_drop87') then execute 'create event trigger hub_deck_drop87 on sql_drop execute function cp.hub_deck_guard87()'; end if;
  execute 'alter event trigger hub_deck_ddl87 enable always'; execute 'alter event trigger hub_deck_drop87 enable always';
exception when insufficient_privilege then raise notice 'AD87: no right for an event trigger here; the CHECK file shows it'; end $e$
$s0031$;
  execute $s0032$-- 7) SELFTEST with refusals; the data part is rolled back -----------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.ad87_ok(b boolean, m text) returns void language plpgsql as $$ begin if b is not true then raise exception 'AD87 selftest failed: %', m; end if; end $$
$s0032$;
  execute $s0033$create or replace function pg_temp.ad87_no(q text, m text) returns void language plpgsql as $$
begin
  begin execute q; exception when others then return; end;
  raise exception 'AD87 selftest failed: not refused: %', m;
end $$
$s0033$;
  execute $s0034$do $s$
declare d record; j jsonb; n int := 0; r uuid := gen_random_uuid(); w jsonb;
begin
  perform pg_temp.ad87_ok((select count(*) from cp.hub_deck_door87) = 24 and (select count(*) from cp.hub_deck_door87 where kind = 'read') = 9, 'twenty four doors, nine read');
  perform pg_temp.ad87_ok(not exists (select 1 from cp.hub_deck_drift87()), 'the drift census is empty: ' || coalesce((select string_agg(what, ',') from cp.hub_deck_drift87()), ''));
  for d in select door from cp.hub_deck_door87 where kind = 'read' loop
    j := cp.hub_deck_read(d.door);
    perform pg_temp.ad87_ok((j ->> 'connected' = 'true' and jsonb_typeof(j -> 'data') = 'object') or (j ->> 'connected' = 'false' and length(j ->> 'missing') > 2), 'door ' || d.door || ' answers plainly: ' || left(j::text, 200));
    perform pg_temp.ad87_ok(j::text !~* '"[a-z_]*(amount|price|_gbp|payment|mrr)[a-z_]*":', 'no money key leaves door ' || d.door); n := n + 1;   -- no-money-gate-ok: this line refuses the word
  end loop;
  perform pg_temp.ad87_ok(cp.hub_deck_read('org/kill-switch') is null and cp.hub_deck_read('drop/table') is null and cp.hub_deck_read('overview') is null, 'only the nine read doors answer; a founder door is not here');
  perform pg_temp.ad87_ok(cp.hub_deck_write('e1', 'movein/invoice', '{"deal_id":"00000000-0000-4000-8000-0000000000b9","leg":"deposit"}', gen_random_uuid(), true) ->> 'dry_run' = 'true', 'the Move-In invoice is a Hub door (his 28 Dec 09:23 word)');
  perform pg_temp.ad87_ok(cp.hub_deck_write('e1', 'movein/invoice', '{"deal_id":"00000000-0000-4000-8000-0000000000b9","leg":"half"}', gen_random_uuid()) ->> 'ok' = 'false', 'an invoice leg other than deposit or final is refused');
  perform pg_temp.ad87_ok(cp.hub_deck_nomoney87('{"a":[{"mrr_gbp":1,"name":"x","price_gbp":2}],"amount":3}') = '{"a":[{"name":"x"}]}'::jsonb, 'money keys are removed at every depth');   -- no-money-gate-ok: this line refuses the word
  perform pg_temp.ad87_ok((select bool_and(prosecdef) from pg_proc where oid in ('cp.hub_deck_read(text)'::regprocedure, 'cp.hub_deck_write(text,text,jsonb,uuid,boolean)'::regprocedure, 'public.crm_pause_wall87()'::regprocedure)), 'the doors and the CRM switch run with their own rights');
  perform pg_temp.ad87_ok(cp.hub_deck_write('e1', 'org/impersonate', '{"user_id":"00000000-0000-4000-8000-0000000000b1","reason":"short"}', gen_random_uuid()) ->> 'ok' = 'false', 'a look without a real reason is refused');
  perform pg_temp.ad87_ok(cp.hub_deck_write('e1', 'storage/volume', '{"name":"Box","kind":"cloud","capacity_bytes":"1000000000000"}', gen_random_uuid()) ->> 'ok' = 'false', 'an unknown storage kind is refused');
  if cp.hub_deck_write('e1', 'crm/toggle', '{"crm_writes_enabled":"maybe"}', gen_random_uuid()) ->> 'ok' <> 'false' or cp.hub_deck_write('e1', 'org/kill-switch', '{}', gen_random_uuid()) ->> 'ok' <> 'false' then RAISE EXCEPTION 'no refusal'; end if;
  begin
    perform set_config('anexo.ad87_install', '', true);
    w := cp.hub_deck_write('e1', 'crm/toggle', '{"crm_writes_enabled":false}', r, true);
    perform pg_temp.ad87_ok(w ->> 'dry_run' = 'true' and cp.hub_deck_switch87('crm_writes_enabled'), 'a dry run changes nothing');
    w := cp.hub_deck_write('e1', 'crm/toggle', '{"crm_writes_enabled":false}', r);
    perform pg_temp.ad87_ok(w ->> 'ok' = 'true' and not cp.hub_deck_switch87('crm_writes_enabled'), 'the switch is off (answer ' || coalesce(w::text, 'none') || ', stored ' || coalesce((select string_agg(s.value::text, ',') from public.org_switches s where s.key = 'crm_writes_enabled'), 'no row') || ', role ' || current_user || ')');
    if to_regclass('public.crm_deals') is not null then perform pg_temp.ad87_no('update public.crm_deals set updated_at = updated_at', 'a CRM write while CRM is stopped'); end if;
    w := cp.hub_deck_write('e1', 'crm/toggle', '{"crm_writes_enabled":false}', r);
    perform pg_temp.ad87_ok(w ->> 'replayed' = 'true' and (select count(*) from cp.hub_deck_ledger87 where request = r) = 1, 'the same request never runs twice');
    perform pg_temp.ad87_ok(cp.hub_deck_write('e1', 'crm/toggle', '{"crm_writes_enabled":true}', r) ->> 'ok' = 'false', 'a request id used for another change');
    perform pg_temp.ad87_ok(cp.hub_deck_write('', 'crm/toggle', '{}', gen_random_uuid()) ->> 'ok' = 'false' and cp.hub_deck_write('e1', 'crm/toggle', '[]', gen_random_uuid()) ->> 'ok' = 'false', 'no name and a wrong body are refused');
    perform pg_temp.ad87_ok(cp.hub_deck_write('e1', 'movein/dns', '{"deal_id":"x"}', gen_random_uuid()) ->> 'ok' = 'false', 'a wrong deal id');
    perform pg_temp.ad87_no('update cp.hub_deck_ledger87 set subject = ''x''', 'a changed record line');
    perform pg_temp.ad87_no('delete from cp.hub_deck_ledger87', 'a removed record line');
    perform pg_temp.ad87_no('truncate cp.hub_deck_ledger87', 'an emptied record');
    perform pg_temp.ad87_no('insert into cp.hub_deck_ledger87 select * from cp.hub_deck_ledger87', 'a record line past the door');
    perform pg_temp.ad87_ok((cp.hub_deck_verify87() ->> 'ok')::boolean, 'the record verifies with SHA-256 AND SHA-512');
    raise exception 'rolled back' using errcode = 'P0A8A';
  exception when sqlstate 'P0A8A' then null; end;
  raise notice 'AD87 ALL RULES PASSED (% read doors, write part with refusals, ROLLBACK)', n;
end $s$
$s0034$;
  execute $s0035$-- 8) INSTALL LINE on the E225 ledger (once per body) -------------------------------------------------------------------------------------------------------------------------
do $i$ declare h text; begin
  select encode(sha512(convert_to(string_agg(p.proname || p.prosrc, E'\n' order by p.proname), 'UTF8')), 'hex') into h from pg_proc p where p.pronamespace = 'cp'::regnamespace and p.proname ~ '^hub_deck';
  if to_regprocedure('public.org_ledger_append(text,jsonb)') is not null then
    begin perform public.org_ledger_append('install.AD87', jsonb_build_object('body512', h)); exception when others then raise notice 'AD87: install line on the E225 ledger skipped: %', sqlerrm; end;
  end if;
end $i$
$s0035$;
  execute $s0036$select set_config('anexo.ad87_install', 'off', false)
$s0036$;
  execute $s0037$set check_function_bodies = on
$s0037$;
end
$one_ad87$;
select 'AD87 installed in one statement' as result;
