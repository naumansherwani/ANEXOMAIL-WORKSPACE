
-- E289 PLATFORM DOORS AND WALLS: THE LAST AWAM DOORS LEAVE THE OLD BUN SERVER (SIDE: AWAM engine doors on the awam database, K11.3.D, 28 Dec 2026)
--   His words 28 Dec 2026 10:56: "PHASE K11.3. 3b.3D Missing Rust darwaze. SQL LIKHNA HAI TOH OLD SQL SE CONNECT KERO LAZMI AUR DUNIYA KA ADVANCE LIKHO WEB SEARCH LAZMI HAI 800+LIINES
--   AUR LOOPHOLE AUTO FIX KERO"; 10:50: "3b.3D ... HAAAN HAI ( NEXT YEH HAI SHURU KERO)".
-- WHAT THIS FILE IS FOR: the Rust engine now answers the system health page, the proof pack, storage, incidents, delivery, logs, reports, the speed pages, the account-integrity owner
--   choices and the page fault reports (modules platx and faultx). The old Bun routes wrote these tables through the browser's own database rights. This file closes those rights,
--   makes the written history append-only, gives the proof pack ONE door that hashes and chains it in the database, and gives page faults ONE cleaning door.
-- LOVABLE FEATURES KEPT (the concept was good, now on the footer technology): the live system check with a plain fix line for each failure, a proof pack of every probe, storage with
--   days until full, incidents with their timeline, delivery reasons in plain words, searchable logs, a monthly report, the speed budgets and slow surfaces, and the page fault report.
-- WEAK PARTS OF THE OLD CODE NOT CARRIED: a health score of 100 when nothing was measured, a repair button that changed nothing, the proof pack hash made by the browser's server in
--   three separate writes (a crash left a half pack that looked finished), log search text put straight into the database filter, and a page fault report that kept the whole page
--   address (sign-in tokens in it) and the person's id.
-- LOOPHOLES OF THE OLD SQL THAT THIS FILE CLOSES (hidden faults that a stranger could use):
--   (1) glitch_alert_mark, glitch_alert_due, glitch_log, glitch_trigger_log, glitch_is_noise and glitch_health were left runnable by EVERY role, also anon: a stranger could mark every
--       founder alert as sent (so no alert ever reached him), read the alert list, or flood the fault tables with critical alarms in his name.
--   (2) founder_perf_overview was granted to authenticated: any signed-in customer could read the speed numbers of every company and the address of each account.
--   (3) every admin_* and perf_* table let a signed-in person insert, change and delete his rows from the browser, so a health check, a proof line, a log or a speed sample could be forged.
--   (4) nothing stopped a finished proof pack or a written log line from being changed later.
-- E-SERIES-READ: E70 (identity_hold_decide, identity_gate_set, identity_evasion_set, identity_disposable_set: the owner choices of account integrity, called by platx as they are, never
--   copied), E225 (org_ledger_append225 and org_system_ledger225: the install line with SHA-256 AND SHA-512), E285 (founder walls: RESTRICTIVE deny, ENABLE ALWAYS walls, the retry helper
--   for every grant), E287 (the one-statement install shape, guard switched off for the run and on again, the managed-database safe selftest), E288 (closed list of doors as data, a
--   record checked when written).
-- SCHEMA-FIRST: sql/phase25_admin.sql (admin_health_checks, admin_health_runs, admin_storage_snapshots, admin_incidents, admin_incident_events, admin_delivery_events, admin_logs,
--   admin_reports, admin_diagnostic_runs, admin_diagnostic_probes), sql/phase27_perf.sql (perf_budgets, perf_samples, perf_prefetch_events, perf_surface_starts, perf_search_traces,
--   perf_device_profiles, perf_releases, perf_regressions, founder_perf_overview), sql/phase47_glitch_crm_alert.sql (customer_glitch_logs, feedback_user_triggers, glitch_noise_rules,
--   glitch_alerts and the glitch_* functions). Nothing of those files is edited; this file only takes rights away, adds walls and adds doors beside them.
-- ADVANCE-RESEARCH: [K11.3.D] PostgREST URL grammar (a value with reserved characters is quoted, so a search can never add a condition), OWASP Logging Cheat Sheet (tokens, session ids
--   and personal data are never written into a log), Google Workspace "monitor the health of your Gmail settings" and the DigiCert domain health check (live SPF, DKIM, DMARC, MX and TLS
--   checks, each with its own fix), RFC 9162 style hash chains for an append-only record.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E289.sql
-- RULE 52: S = the answers leave the engine signed Ed25519 AND ML-DSA-65 (WebTransport primary, HTTP/3 fallback); M = N/A; L = this file.
-- Never mixed: no founder or Hub table is touched; the founder's own deck (E288) and the Hub (AD87, AD88) are separate files.
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
do $one_e289$
begin
  execute $s0001$set client_min_messages = warning
$s0001$;
  execute $s0002$select set_config('anexo.e289_install', 'on', false)
$s0002$;
  execute $s0003$set check_function_bodies = off
$s0003$;
  execute $s0004$create or replace function pg_temp.e289_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      -- a passing catalog race, a deadlock or a lock wait with a live session is tried again; any other refusal is raised at once with its own words
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 30 then
        -- one line that names the statement AND the refusal, so the last lines of any runner show the real cause (28 Dec: the cause was cut off)
        raise exception 'E289 step refused: % -- because: % (sqlstate %)', left(p, 160), sqlerrm, sqlstate using errcode = sqlstate;
      end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$
$s0004$;
  execute $s0005$do $g$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'platform_ddl289') then execute 'alter event trigger platform_ddl289 disable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'platform_drop289') then execute 'alter event trigger platform_drop289 disable'; end if;
exception when insufficient_privilege then raise notice 'E289: guard switch skipped (role)'; end $g$
$s0005$;
  execute $s0006$-- 1) THE REGISTER OF PLATFORM TABLES AS DATA ------------------------------------------------------------------------------------------------------------------------------------------
-- family: admin (system health), perf (speed), glitch (page faults). wall: append = written once, never changed (only erased with the account); own = changed only by the engine;
-- founder = read by the founder only. client_read: whether a signed-in person may still read his OWN rows (the old screens did; the engine is the writer).
create table if not exists public.platform_tables289 (
  tbl text primary key check (tbl ~ '^(admin|perf|customer_glitch|feedback_user|glitch)_[a-z_]{3,40}$'),
  family text not null check (family in ('admin','perf','glitch')),
  wall text not null check (wall in ('append','own','founder')),
  client_read boolean not null,
  constraint platform_founder_not_read289 check (wall <> 'founder' or not client_read)
)
$s0006$;
  execute $s0007$insert into public.platform_tables289 (tbl, family, wall, client_read) values
  ('admin_health_checks', 'admin', 'own', true),
  ('admin_health_runs', 'admin', 'append', true),
  ('admin_storage_snapshots', 'admin', 'own', true),
  ('admin_incidents', 'admin', 'own', true),
  ('admin_incident_events', 'admin', 'append', true),
  ('admin_delivery_events', 'admin', 'append', true),
  ('admin_logs', 'admin', 'append', true),
  ('admin_reports', 'admin', 'own', true),
  ('admin_diagnostic_runs', 'admin', 'own', true),
  ('admin_diagnostic_probes', 'admin', 'append', true),
  ('perf_budgets', 'perf', 'own', true),
  ('perf_samples', 'perf', 'append', true),
  ('perf_prefetch_events', 'perf', 'append', true),
  ('perf_surface_starts', 'perf', 'append', true),
  ('perf_search_traces', 'perf', 'append', true),
  ('perf_device_profiles', 'perf', 'own', true),
  ('perf_releases', 'perf', 'own', true),
  ('perf_regressions', 'perf', 'own', true),
  ('customer_glitch_logs', 'glitch', 'founder', false),
  ('feedback_user_triggers', 'glitch', 'founder', false),
  ('glitch_noise_rules', 'glitch', 'founder', false),
  ('glitch_alerts', 'glitch', 'founder', false)
on conflict (tbl) do update set family = excluded.family, wall = excluded.wall, client_read = excluded.client_read
$s0007$;
  execute $s0008$-- the closed lists the engine uses, as data, so a parity proof can compare them with the Rust code (faultx_core KINDS and TRIGGERS, platx_glue KEYS)
create table if not exists public.platform_lists289 (
  list text not null check (list in ('fault_kind','fault_trigger','check_key','probe_result')),
  value text not null check (value ~ '^[a-z_]{2,40}$'),
  primary key (list, value)
)
$s0008$;
  execute $s0009$insert into public.platform_lists289 (list, value) values
  ('fault_kind','js_error'), ('fault_kind','unhandled_rejection'), ('fault_kind','console_error'), ('fault_kind','api_error'), ('fault_kind','checkout_error'), ('fault_kind','render_error'),
  ('fault_trigger','rage_click'), ('fault_trigger','dead_click'), ('fault_trigger','repeat_error'), ('fault_trigger','checkout_stuck'),
  ('check_key','database'), ('check_key','mx'), ('check_key','spf'), ('check_key','dkim'), ('check_key','dmarc'), ('check_key','mail_tls'), ('check_key','mail_cert'),
  ('check_key','smtp'), ('check_key','submission'), ('check_key','imap'),
  ('probe_result','pass'), ('probe_result','fail'), ('probe_result','skip'), ('probe_result','unknown')
on conflict do nothing
$s0009$;
  execute $s0010$-- the register and the lists change only during this install (walls ENABLE ALWAYS, so replica mode does not pass them)
create or replace function public.platform_register_wall289() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  -- the switch alone is never enough: any session can set a switch, only the owner of the table can be the install (28 Dec hacker run, S8)
  if coalesce(current_setting('anexo.e289_install', true), '') = 'on' and pg_has_role(current_user, (select c.relowner from pg_class c where c.oid = tg_relid), 'MEMBER') then
    return case when tg_op = 'DELETE' then old else new end;
  end if;
  raise exception 'E289: the platform register changes only through its install' using errcode = 'P0E89';
end $$
$s0010$;
  execute $s0011$do $w$ declare t text; begin
  foreach t in array array['platform_tables289','platform_lists289'] loop
    execute format('drop trigger if exists platform_register_wall289 on public.%I', t);
    execute format('create trigger platform_register_wall289 before insert or update or delete on public.%I for each row execute function public.platform_register_wall289()', t);
    execute format('alter table public.%I enable always trigger platform_register_wall289', t);
    execute format('drop trigger if exists platform_register_empty289 on public.%I', t);
    execute format('create trigger platform_register_empty289 before truncate on public.%I for each statement execute function public.platform_register_wall289()', t);
    execute format('alter table public.%I enable always trigger platform_register_empty289', t);
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    execute format('drop policy if exists platform_deny289 on public.%I', t);
    execute format('create policy platform_deny289 on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t);
  end loop;
end $w$
$s0011$;
  execute $s0012$-- what the old rights allowed before this run (kept for the install record, counted with the same rules the drift census uses)
do $b$ declare found text[] := '{}'; t record; r text; begin
  for t in select p.tbl from public.platform_tables289 p where to_regclass('public.' || p.tbl) is not null loop
    foreach r in array array['anon','authenticated'] loop
      if has_table_privilege(r, 'public.' || t.tbl, 'INSERT') or has_table_privilege(r, 'public.' || t.tbl, 'UPDATE') or has_table_privilege(r, 'public.' || t.tbl, 'DELETE') then
        found := found || ('client_write:' || r || ':' || t.tbl); end if;
    end loop;
  end loop;
  for t in select p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(glitch_(log|trigger_log|alert_due|alert_mark|is_noise|health)|founder_perf_overview)$' loop
    if has_function_privilege('anon', (select min(oid) from pg_proc where proname = t.proname and pronamespace = 'public'::regnamespace), 'EXECUTE') then found := found || ('client_can_run:anon:' || t.proname); end if;
  end loop;
  perform set_config('anexo.e289_before', array_to_string(found, ','), false);
end $b$
$s0012$;
  execute $s0013$-- 2) RIGHTS: THE BROWSER NO LONGER WRITES ANY PLATFORM TABLE ------------------------------------------------------------------------------------------------------------------------
-- Each table that exists gets: no insert, update, delete, truncate or references for anon, authenticated and public; row level security forced; three restrictive policies that
-- refuse every client write even if a right is given back by mistake; reading of a person's own rows stays where client_read is true (the old policy own_rows still decides which rows).
do $r$ declare t record; begin
  for t in select p.tbl, p.client_read from public.platform_tables289 p where to_regclass('public.' || p.tbl) is not null loop
    perform pg_temp.e289_ddl(format('revoke insert, update, delete, truncate, references, trigger on public.%I from public, anon, authenticated', t.tbl));
    if not t.client_read then
      perform pg_temp.e289_ddl(format('revoke select on public.%I from public, anon', t.tbl));
    else
      perform pg_temp.e289_ddl(format('revoke select on public.%I from public, anon', t.tbl));
    end if;
    perform pg_temp.e289_ddl(format('grant select, insert, update, delete on public.%I to service_role', t.tbl));
    execute format('alter table public.%I enable row level security', t.tbl);
    execute format('alter table public.%I force row level security', t.tbl);
    execute format('drop policy if exists platform_no_insert289 on public.%I', t.tbl);
    execute format('create policy platform_no_insert289 on public.%I as restrictive for insert to anon, authenticated with check (false)', t.tbl);
    execute format('drop policy if exists platform_no_update289 on public.%I', t.tbl);
    execute format('create policy platform_no_update289 on public.%I as restrictive for update to anon, authenticated using (false) with check (false)', t.tbl);
    execute format('drop policy if exists platform_no_delete289 on public.%I', t.tbl);
    execute format('create policy platform_no_delete289 on public.%I as restrictive for delete to anon, authenticated using (false)', t.tbl);
  end loop;
end $r$
$s0013$;
  execute $s0014$-- the old functions: never runnable by a stranger or a customer again (loopholes 1 and 2); the engine role keeps them
do $f$ declare fn record; begin
  for fn in
    select p.oid::regprocedure::text as sig from pg_proc p
     where p.pronamespace = 'public'::regnamespace
       and p.proname in ('glitch_log','glitch_trigger_log','glitch_alert_due','glitch_alert_mark','glitch_is_noise','glitch_health','greatest_severity',
                         'founder_perf_overview','founder_admin_overview')
  loop
    perform pg_temp.e289_ddl(format('revoke all on function %s from public, anon, authenticated', fn.sig));
    perform pg_temp.e289_ddl(format('grant execute on function %s to service_role', fn.sig));
  end loop;
end $f$
$s0014$;
  execute $s0015$-- 3) APPEND-ONLY WALLS: WRITTEN HISTORY IS NEVER CHANGED (loophole 4) ------------------------------------------------------------------------------------------------------------------
-- An append table refuses every update. A delete is allowed ONLY when the account that owns the row no longer exists (his delete promise: an erased account takes its rows with it,
-- through the foreign key cascade). A truncate is always refused. A finished proof pack refuses every change; an unfinished one is finished only through its door.
create or replace function public.platform_append_wall289() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if tg_op = 'UPDATE' then
    raise exception 'E289: % is written once and never changed', tg_table_name using errcode = 'P0E89';
  end if;
  if tg_op = 'DELETE' then
    if not exists (select 1 from auth.users u where u.id = old.user_id) then return old; end if;
    raise exception 'E289: % keeps its history; a line leaves only with its account', tg_table_name using errcode = 'P0E89';
  end if;
  return new;
end $$
$s0015$;
  execute $s0016$create or replace function public.platform_empty_wall289() returns trigger language plpgsql set search_path = pg_catalog, public as $$
begin
  raise exception 'E289: % is never emptied in one go', tg_table_name using errcode = 'P0E89';
end $$
$s0016$;
  execute $s0017$create or replace function public.platform_run_wall289() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if tg_op = 'DELETE' then
    if not exists (select 1 from auth.users u where u.id = old.user_id) then return old; end if;
    raise exception 'E289: a proof pack keeps its history; it leaves only with its account' using errcode = 'P0E89';
  end if;
  if old.finished_at is not null then
    raise exception 'E289: a finished proof pack never changes' using errcode = 'P0E89';
  end if;
  if coalesce(current_setting('anexo.p289_door', true), '') <> 'on' then
    raise exception 'E289: a proof pack is finished only through its door' using errcode = 'P0E89';
  end if;
  if new.user_id <> old.user_id or new.id <> old.id or new.started_at <> old.started_at then
    raise exception 'E289: a proof pack keeps its owner and start' using errcode = 'P0E89';
  end if;
  return new;
end $$
$s0017$;
  execute $s0018$do $a$ declare t record; begin
  for t in select p.tbl from public.platform_tables289 p where p.wall = 'append' and to_regclass('public.' || p.tbl) is not null loop
    execute format('drop trigger if exists platform_append_wall289 on public.%I', t.tbl);
    execute format('create trigger platform_append_wall289 before update or delete on public.%I for each row execute function public.platform_append_wall289()', t.tbl);
    execute format('alter table public.%I enable always trigger platform_append_wall289', t.tbl);
    execute format('drop trigger if exists platform_empty_wall289 on public.%I', t.tbl);
    execute format('create trigger platform_empty_wall289 before truncate on public.%I for each statement execute function public.platform_empty_wall289()', t.tbl);
    execute format('alter table public.%I enable always trigger platform_empty_wall289', t.tbl);
  end loop;
  if to_regclass('public.admin_diagnostic_runs') is not null then
    drop trigger if exists platform_run_wall289 on public.admin_diagnostic_runs;
    create trigger platform_run_wall289 before update or delete on public.admin_diagnostic_runs for each row execute function public.platform_run_wall289();
    alter table public.admin_diagnostic_runs enable always trigger platform_run_wall289;
    drop trigger if exists platform_empty_wall289 on public.admin_diagnostic_runs;
    create trigger platform_empty_wall289 before truncate on public.admin_diagnostic_runs for each statement execute function public.platform_empty_wall289();
    alter table public.admin_diagnostic_runs enable always trigger platform_empty_wall289;
  end if;
end $a$
$s0018$;
  execute $s0019$-- new rows must have a sane shape (NOT VALID: old rows stay as they are, every new row is checked)
do $c$ begin
  if to_regclass('public.admin_health_runs') is not null and not exists (select 1 from pg_constraint where conname = 'admin_health_runs_shape289') then
    alter table public.admin_health_runs add constraint admin_health_runs_shape289
      check (key ~ '^[a-z_0-9]{2,40}$' and jsonb_typeof(proof) = 'object' and octet_length(proof::text) <= 8192) not valid;
  end if;
  if to_regclass('public.admin_diagnostic_probes') is not null and not exists (select 1 from pg_constraint where conname = 'admin_diagnostic_probes_shape289') then
    alter table public.admin_diagnostic_probes add constraint admin_diagnostic_probes_shape289
      check (probe ~ '^[A-Za-z0-9 _().-]{2,60}$' and ms between 0 and 120000 and coalesce(length(observed), 0) <= 300 and coalesce(length(expected), 0) <= 300 and coalesce(length(fix), 0) <= 300) not valid;
  end if;
  if to_regclass('public.admin_reports') is not null and not exists (select 1 from pg_constraint where conname = 'admin_reports_shape289') then
    alter table public.admin_reports add constraint admin_reports_shape289
      check (period ~ '^[0-9]{4}-[0-9]{2}$' and jsonb_typeof(numbers) = 'object' and jsonb_typeof(highlights) = 'array') not valid;
  end if;
end $c$
$s0019$;
  execute $s0020$-- 4) THE PROOF PACK: ONE DOOR, HASHED AND CHAINED IN THE DATABASE ---------------------------------------------------------------------------------------------------------------------
-- Before: the server wrote the run, then the probes, then patched the run with a hash it made itself: three writes, so a crash left a run that looked finished with half its probes.
-- Now: one transaction makes the run, writes every probe, works out SHA-256 AND SHA-512 over the canonical probe text, finishes the run and writes one chain line per account.
create table if not exists public.admin_proof_chain289 (
  user_id uuid not null,
  seq bigint not null check (seq >= 1),
  run_id uuid not null unique,
  at timestamptz not null,
  passed int not null check (passed >= 0),
  failed int not null check (failed >= 0),
  probes int not null check (probes between 1 and 50 and probes >= passed + failed),
  probes256 text not null check (probes256 ~ '^[0-9a-f]{64}$'),
  probes512 text not null check (probes512 ~ '^[0-9a-f]{128}$'),
  prev256 text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  prev512 text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  line256 text not null check (line256 ~ '^[0-9a-f]{64}$'),
  line512 text not null check (line512 ~ '^[0-9a-f]{128}$'),
  primary key (user_id, seq)
)
$s0020$;
  execute $s0021$-- an erased account takes its proof chain with it (his delete promise); the wall lets the cascade through because the account no longer exists
do $fk$ begin
  if not exists (select 1 from pg_constraint where conname = 'admin_proof_chain_owner289') then
    delete from public.admin_proof_chain289 c where not exists (select 1 from auth.users u where u.id = c.user_id);
    alter table public.admin_proof_chain289 add constraint admin_proof_chain_owner289 foreign key (user_id) references auth.users(id) on delete cascade;
  end if;
end $fk$
$s0021$;
  execute $s0022$create or replace function public.admin_proof_line289(c public.admin_proof_chain289) returns text language sql immutable set search_path = pg_catalog, public as $$
  select concat_ws(E'\n', 'anexo-proof-pack-v1', c.user_id, c.seq, c.run_id, to_char(c.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US'),
                   c.passed, c.failed, c.probes, c.probes256, c.probes512, c.prev256, c.prev512)
$$
$s0022$;
  execute $s0023$create or replace function public.admin_proof_chain_wall289() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare p public.admin_proof_chain289; z256 text := repeat('0', 64); z512 text := repeat('0', 128);
begin
  if tg_op = 'DELETE' then
    if not exists (select 1 from auth.users u where u.id = old.user_id) then return old; end if;
    raise exception 'E289: the proof chain keeps its history' using errcode = 'P0E89';
  end if;
  if tg_op = 'UPDATE' then raise exception 'E289: a proof chain line never changes' using errcode = 'P0E89'; end if;
  if coalesce(current_setting('anexo.p289_door', true), '') <> 'on' then
    raise exception 'E289: a proof chain line is written only through its door' using errcode = 'P0E89';
  end if;
  select * into p from public.admin_proof_chain289 where user_id = new.user_id order by seq desc limit 1;
  if p.seq is null then
    if new.seq <> 1 or new.prev256 <> z256 or new.prev512 <> z512 then raise exception 'E289: the first line starts the chain' using errcode = 'P0E89'; end if;
  elsif new.seq <> p.seq + 1 or new.prev256 <> p.line256 or new.prev512 <> p.line512 then
    raise exception 'E289: a chain line must follow the line before it' using errcode = 'P0E89';
  end if;
  if new.line256 <> encode(sha256(convert_to(public.admin_proof_line289(new), 'UTF8')), 'hex')
     or new.line512 <> encode(sha512(convert_to(public.admin_proof_line289(new), 'UTF8')), 'hex') then
    raise exception 'E289: the line hashes do not match the line' using errcode = 'P0E89';
  end if;
  return new;
end $$
$s0023$;
  execute $s0024$drop trigger if exists admin_proof_chain_wall289 on public.admin_proof_chain289
$s0024$;
  execute $s0025$create trigger admin_proof_chain_wall289 before insert or update or delete on public.admin_proof_chain289 for each row execute function public.admin_proof_chain_wall289()
$s0025$;
  execute $s0026$alter table public.admin_proof_chain289 enable always trigger admin_proof_chain_wall289
$s0026$;
  execute $s0027$drop trigger if exists platform_empty_wall289 on public.admin_proof_chain289
$s0027$;
  execute $s0028$create trigger platform_empty_wall289 before truncate on public.admin_proof_chain289 for each statement execute function public.platform_empty_wall289()
$s0028$;
  execute $s0029$alter table public.admin_proof_chain289 enable always trigger platform_empty_wall289
$s0029$;
  execute $s0030$alter table public.admin_proof_chain289 enable row level security
$s0030$;
  execute $s0031$alter table public.admin_proof_chain289 force row level security
$s0031$;
  execute $s0032$drop policy if exists platform_deny289 on public.admin_proof_chain289
$s0032$;
  execute $s0033$create policy platform_deny289 on public.admin_proof_chain289 as restrictive for all to anon, authenticated using (false) with check (false)
$s0033$;
  execute $s0034$-- the canonical text of one probe list (sorted by probe name, then target), so the same probes always give the same hashes
create or replace function public.admin_probe_text289(_probes jsonb) returns text language sql immutable set search_path = pg_catalog, public as $$
  select coalesce(string_agg(concat_ws(E'\t', e ->> 'probe', coalesce(nullif(e ->> 'target', ''), '-'), e ->> 'result', coalesce(nullif(e ->> 'observed', ''), '-'),
                                       coalesce(nullif(e ->> 'expected', ''), '-'), coalesce(nullif(e ->> 'ms', ''), '0')),
                             E'\n' order by e ->> 'probe', coalesce(nullif(e ->> 'target', ''), '-'), e ->> 'result', coalesce(nullif(e ->> 'observed', ''), '-')), '')
    from jsonb_array_elements(case when jsonb_typeof(_probes) = 'array' then _probes else '[]'::jsonb end) e
$$
$s0034$;
  execute $s0035$create or replace function public.admin_proof_finish289(_user uuid, _probes jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare
  run uuid; n int; v_pass int; v_fail int; txt text; h256 text; h512 text; last public.admin_proof_chain289; c public.admin_proof_chain289; e jsonb; now_ timestamptz := clock_timestamp();
begin
  if _user is null or not exists (select 1 from auth.users u where u.id = _user) then
    return jsonb_build_object('ok', false, 'why', 'account_unknown');
  end if;
  if jsonb_typeof(_probes) is distinct from 'array' then return jsonb_build_object('ok', false, 'why', 'probes_not_a_list'); end if;
  n := jsonb_array_length(_probes);
  if n < 1 or n > 50 then return jsonb_build_object('ok', false, 'why', 'probes_count'); end if;
  for e in select * from jsonb_array_elements(_probes) loop
    if jsonb_typeof(e) <> 'object' or coalesce(e ->> 'probe', '') !~ '^[A-Za-z0-9 _().-]{2,60}$'
       or not exists (select 1 from public.platform_lists289 l where l.list = 'probe_result' and l.value = e ->> 'result')
       or coalesce(e ->> 'ms', '0') !~ '^[0-9]{1,6}$' or (e ->> 'ms')::int > 120000
       or length(coalesce(e ->> 'observed', '')) > 300 or length(coalesce(e ->> 'expected', '')) > 300 or length(coalesce(e ->> 'fix', '')) > 300
       or length(coalesce(e ->> 'target', '')) > 200 then
      return jsonb_build_object('ok', false, 'why', 'probe_shape');
    end if;
  end loop;
  -- one account at a time (idempotent writer: two clicks never make two half packs)
  perform pg_advisory_xact_lock(hashtext('admin_proof289'), hashtext(_user::text));
  if exists (select 1 from public.admin_diagnostic_runs r where r.user_id = _user and r.started_at > now_ - interval '60 seconds') then
    return jsonb_build_object('ok', false, 'why', 'too_soon');
  end if;
  select count(*) filter (where x ->> 'result' = 'pass'), count(*) filter (where x ->> 'result' = 'fail') into v_pass, v_fail from jsonb_array_elements(_probes) x;
  txt := public.admin_probe_text289(_probes);
  h256 := encode(sha256(convert_to(txt, 'UTF8')), 'hex');
  h512 := encode(sha512(convert_to(txt, 'UTF8')), 'hex');
  perform set_config('anexo.p289_door', 'on', true);
  insert into public.admin_diagnostic_runs (user_id, scope, started_at) values (_user, 'all', now_) returning id into run;
  insert into public.admin_diagnostic_probes (user_id, run_id, probe, target, result, observed, expected, fix, ms)
    select _user, run, x ->> 'probe', nullif(x ->> 'target', ''), x ->> 'result', nullif(x ->> 'observed', ''), nullif(x ->> 'expected', ''), nullif(x ->> 'fix', ''), coalesce((x ->> 'ms')::int, 0)
      from jsonb_array_elements(_probes) x;
  update public.admin_diagnostic_runs set finished_at = clock_timestamp(), passed = v_pass, failed = v_fail, proof_hash = h256, export_ready = true where id = run;
  select * into last from public.admin_proof_chain289 where user_id = _user order by seq desc limit 1 for update;
  c.user_id := _user; c.seq := coalesce(last.seq, 0) + 1; c.run_id := run; c.at := now_; c.passed := v_pass; c.failed := v_fail; c.probes := n;
  c.probes256 := h256; c.probes512 := h512; c.prev256 := coalesce(last.line256, repeat('0', 64)); c.prev512 := coalesce(last.line512, repeat('0', 128));
  c.line256 := encode(sha256(convert_to(public.admin_proof_line289(c), 'UTF8')), 'hex');
  c.line512 := encode(sha512(convert_to(public.admin_proof_line289(c), 'UTF8')), 'hex');
  insert into public.admin_proof_chain289 values (c.*);
  perform set_config('anexo.p289_door', '', true);
  return jsonb_build_object('ok', true, 'run_id', run, 'passed', v_pass, 'failed', v_fail, 'probes', n, 'proof256', h256, 'proof512', h512, 'seq', c.seq);
end $$
$s0035$;
  execute $s0036$-- the verifier: every line of an account worked out again from its own values; the first broken line is named
create or replace function public.admin_proof_verify289(_user uuid) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare c public.admin_proof_chain289; p256 text := repeat('0', 64); p512 text := repeat('0', 128); want bigint := 1; txt text; n int := 0;
begin
  for c in select * from public.admin_proof_chain289 where user_id = _user order by seq loop
    if c.seq <> want or c.prev256 <> p256 or c.prev512 <> p512 then return jsonb_build_object('ok', false, 'broken_at', c.seq, 'why', 'order'); end if;
    if c.line256 <> encode(sha256(convert_to(public.admin_proof_line289(c), 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'broken_at', c.seq, 'why', 'sha256'); end if;
    if c.line512 <> encode(sha512(convert_to(public.admin_proof_line289(c), 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'broken_at', c.seq, 'why', 'sha512'); end if;
    select public.admin_probe_text289(coalesce(jsonb_agg(jsonb_build_object('probe', d.probe, 'target', d.target, 'result', d.result, 'observed', d.observed, 'expected', d.expected, 'ms', d.ms)), '[]'::jsonb))
      into txt from public.admin_diagnostic_probes d where d.run_id = c.run_id;
    if encode(sha256(convert_to(txt, 'UTF8')), 'hex') <> c.probes256 or encode(sha512(convert_to(txt, 'UTF8')), 'hex') <> c.probes512 then
      return jsonb_build_object('ok', false, 'broken_at', c.seq, 'why', 'probes_changed');
    end if;
    p256 := c.line256; p512 := c.line512; want := want + 1; n := n + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n);
end $$
$s0036$;
  execute $s0037$-- 5) A HEALTH CHECK LINE: ONE DOOR WITH A CLOSED LIST ---------------------------------------------------------------------------------------------------------------------------------
-- "Repair" no longer pretends: the engine runs the real check again and writes what it saw; only keys of the closed list and the three outcomes are accepted.
create or replace function public.admin_health_note289(_user uuid, _key text, _outcome text, _state text, _proof jsonb) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare id_ uuid;
begin
  if _user is null or not exists (select 1 from auth.users u where u.id = _user) then return jsonb_build_object('ok', false, 'why', 'account_unknown'); end if;
  if not exists (select 1 from public.platform_lists289 l where l.list = 'check_key' and l.value = _key) then return jsonb_build_object('ok', false, 'why', 'key_unknown'); end if;
  if _outcome not in ('ok','failed','skipped') then return jsonb_build_object('ok', false, 'why', 'outcome_unknown'); end if;
  if _state is not null and _state !~ '^[a-z_]{2,20}$' then return jsonb_build_object('ok', false, 'why', 'state_shape'); end if;
  if jsonb_typeof(coalesce(_proof, '{}'::jsonb)) <> 'object' or octet_length(coalesce(_proof, '{}'::jsonb)::text) > 8192 then return jsonb_build_object('ok', false, 'why', 'proof_shape'); end if;
  perform pg_advisory_xact_lock(hashtext('admin_health289'), hashtext(_user::text || _key));
  if exists (select 1 from public.admin_health_runs r where r.user_id = _user and r.key = _key and r.created_at > clock_timestamp() - interval '10 seconds') then
    return jsonb_build_object('ok', false, 'why', 'too_soon');
  end if;
  -- the line carries its own clock time: inside a long transaction now() is the start of the transaction, so the ten second brake would never see it (Supabase editor, 28 Dec)
  insert into public.admin_health_runs (user_id, key, action, outcome, after_state, proof, created_at) values (_user, _key, 'check', _outcome, _state, coalesce(_proof, '{}'::jsonb), clock_timestamp()) returning id into id_;
  return jsonb_build_object('ok', true, 'id', id_);
end $$
$s0037$;
  execute $s0038$-- 6) PAGE FAULTS: ONE CLEANING DOOR BESIDE THE OLD ONE ---------------------------------------------------------------------------------------------------------------------------------
-- The engine cleans first (faultx_core); the database cleans again, so no road can store a token, an address or a person's id. Kind and trigger come from the closed lists; a
-- stranger can never raise a critical alarm (critical becomes error); a flood is cut by a database brake beside the engine brake.
create or replace function public.platform_clean_route289(_r text) returns text language sql immutable set search_path = pg_catalog, public as $$
  select left(coalesce(nullif(regexp_replace(regexp_replace(split_part(split_part(coalesce(_r, '/'), '?', 1), '#', 1), '^[a-z]+://[^/]*', ''),
                                             '/[A-Za-z0-9_-]{24,}|/[^/]*@[^/]*|/[^/]*%[^/]*', '/:id', 'g'), ''), '/'), 160)
$$
$s0038$;
  execute $s0039$create or replace function public.platform_clean_text289(_t text, _max int) returns text language sql immutable set search_path = pg_catalog, public as $$
  select left(regexp_replace(regexp_replace(regexp_replace(regexp_replace(translate(coalesce(_t, ''), E'\u200b\u200c\u200d\u200e\u200f\u202a\u202b\u202c\u202d\u202e\u2066\u2067\u2068\u2069\ufeff', ''),
                                                           '[\x01-\x09\x0b-\x1f\x7f]', '', 'g'),
                                            '([^[:space:]?#]*/[^[:space:]?#]*)[?#][^[:space:]]*', '\1?', 'g'),
                                            '[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+', '[address]', 'g'),
                             '(eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+|[A-Za-z0-9_-]{32,})', '[hidden]', 'g'), greatest(_max, 1))
$$
$s0039$;
  execute $s0040$create or replace function public.glitch_report289(_kind text, _message text, _severity text, _route text, _fingerprint text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare sev text; r text; m text; fp text;
begin
  if not exists (select 1 from public.platform_lists289 l where l.list = 'fault_kind' and l.value = _kind) then return jsonb_build_object('kept', false, 'why', 'kind_unknown'); end if;
  if (select count(*) from public.customer_glitch_logs g where g.created_at > clock_timestamp() - interval '1 minute') >= 600 then
    return jsonb_build_object('kept', false, 'why', 'busy');
  end if;
  sev := case when _severity in ('info','warning','error') then _severity else 'error' end;   -- a stranger never raises critical
  r := public.platform_clean_route289(_route);
  m := coalesce(nullif(public.platform_clean_text289(_message, 600), ''), 'unknown');
  fp := left(_kind || '|' || coalesce(nullif(public.platform_clean_text289(_fingerprint, 120), ''), left(m, 120)), 180);
  return public.glitch_log(p_kind => _kind, p_message => m, p_severity => sev, p_route => r, p_fingerprint => fp, p_stack => null, p_session_id => null,
                           p_recording_url => null, p_user_id => null, p_meta => '{}'::jsonb) || jsonb_build_object('kept', true);
end $$
$s0040$;
  execute $s0041$create or replace function public.glitch_trigger289(_trigger text, _route text, _label text, _hits int) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if not exists (select 1 from public.platform_lists289 l where l.list = 'fault_trigger' and l.value = _trigger) then return jsonb_build_object('kept', false, 'why', 'trigger_unknown'); end if;
  if (select count(*) from public.feedback_user_triggers f where f.occurred_at > clock_timestamp() - interval '1 minute') >= 600 then
    return jsonb_build_object('kept', false, 'why', 'busy');
  end if;
  return public.glitch_trigger_log(p_trigger_type => _trigger, p_route => public.platform_clean_route289(_route),
                                   p_target_label => coalesce(nullif(public.platform_clean_text289(_label, 120), ''), 'unknown'),
                                   p_hit_count => least(greatest(coalesce(_hits, 1), 1), 50), p_session_id => null, p_recording_url => null, p_user_id => null, p_meta => '{}'::jsonb)
         || jsonb_build_object('kept', true);
end $$
$s0041$;
  execute $s0042$-- 6b) THE MONTHLY REPORT: COUNTED IN THE DATABASE, IN ONE TRANSACTION ----------------------------------------------------------------------------------------------------------------
-- Before: four separate counts from the server, and a count that failed was written as 0. Now every number is counted here inside the month's exact bounds (start included, end not),
-- the numbers carry their own SHA-256 AND SHA-512, a month that has not started is refused, and the same month made again replaces only its own report (idempotent).
create or replace function public.admin_report_make289(_user uuid, _period text) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare a timestamptz; b timestamptz; inc bigint; runs bigint; del bigint; bounced bigint; packs bigint; nums jsonb; hi jsonb := '[]'::jsonb; t text; rid uuid;
begin
  if _user is null or not exists (select 1 from auth.users u where u.id = _user) then return jsonb_build_object('ok', false, 'why', 'account_unknown'); end if;
  if coalesce(_period, '') !~ '^(19|20)[0-9]{2}-(0[1-9]|1[0-2])$' then return jsonb_build_object('ok', false, 'why', 'period_shape'); end if;
  a := (_period || '-01T00:00:00Z')::timestamptz;
  b := a + interval '1 month';
  if a > clock_timestamp() then return jsonb_build_object('ok', false, 'why', 'period_in_future'); end if;
  perform pg_advisory_xact_lock(hashtext('admin_report289'), hashtext(_user::text || _period));
  select count(*) into inc from public.admin_incidents where user_id = _user and started_at >= a and started_at < b;
  select count(*) into runs from public.admin_health_runs where user_id = _user and created_at >= a and created_at < b;
  select count(*), count(*) filter (where state in ('bounced','rejected')) into del, bounced from public.admin_delivery_events where user_id = _user and at >= a and at < b;
  select count(*) into packs from public.admin_diagnostic_runs where user_id = _user and started_at >= a and started_at < b and finished_at is not null;
  nums := jsonb_build_object('incidents_recorded', inc, 'checks_run', runs, 'delivery_events', del, 'delivery_failed', bounced, 'proof_packs', packs);
  if inc = 0 then hi := hi || to_jsonb('No incidents were recorded in this month.'::text); end if;
  if packs > 0 then hi := hi || to_jsonb(format('%s proof pack%s made.', packs, case when packs = 1 then '' else 's' end)); end if;
  if del > 0 and bounced > 0 then hi := hi || to_jsonb(format('%s of %s messages could not be delivered.', bounced, del)); end if;
  nums := nums || jsonb_build_object('numbers256', encode(sha256(convert_to(nums::text, 'UTF8')), 'hex'), 'numbers512', encode(sha512(convert_to(nums::text, 'UTF8')), 'hex'));
  t := 'Organisation report ' || _period;
  insert into public.admin_reports (user_id, period, title, status, numbers, highlights, format)
       values (_user, _period, t, 'ready', nums, hi, 'json')
  on conflict (user_id, period, title) do update set numbers = excluded.numbers, highlights = excluded.highlights, status = 'ready', created_at = now()
  returning id into rid;
  return jsonb_build_object('ok', true, 'report', jsonb_build_object('id', rid, 'period', _period, 'title', t, 'status', 'ready', 'numbers', nums, 'highlights', hi));
end $$
$s0042$;
  execute $s0043$-- 6b2) LOG SEARCH IN THE DATABASE: THE WORDS ARE DATA, NEVER PART OF A FILTER --------------------------------------------------------------------------------------------------------
-- The search words are cleaned, the LIKE wildcards % and _ and the escape sign are escaped, the level comes from a closed list, and at most 120 lines come back, newest first.
create or replace function public.admin_log_like289(_w text) returns text language sql immutable set search_path = pg_catalog, public as $$
  select '%' || replace(replace(replace(coalesce(_w, ''), '\', '\\'), '%', '\%'), '_', '\_') || '%'
$$
$s0043$;
  execute $s0044$create or replace function public.admin_log_search289(_user uuid, _level text, _q text) returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare w text; pat text; out jsonb;
begin
  if _user is null then return jsonb_build_object('ok', false, 'why', 'account_unknown'); end if;
  if coalesce(_level, '') not in ('', 'all', 'debug', 'info', 'warn', 'error') then return jsonb_build_object('ok', false, 'why', 'level_unknown'); end if;
  w := left(btrim(regexp_replace(regexp_replace(coalesce(_q, ''), '[^[:alnum:] ./@_%-]', '', 'g'), '\s+', ' ', 'g')), 80);
  pat := public.admin_log_like289(w);
  select coalesce(jsonb_agg(to_jsonb(l) - 'user_id' - 'meta' order by l.at desc), '[]'::jsonb) into out
    from (select id, at, level, source, trace_id, route, status, duration_ms, message, plain, user_id, meta
            from public.admin_logs
           where user_id = _user
             and (coalesce(_level, '') in ('', 'all') or level = _level)
             and (w = '' or message ilike pat escape '\' or route ilike pat escape '\' or trace_id = w)
           order by at desc limit 120) l;
  return jsonb_build_object('ok', true, 'logs', out, 'searched', w);
end $$
$s0044$;
  execute $s0045$-- 6b3) THE INSTALL RECORD OF THIS FILE: WHAT THE CENSUS FOUND BEFORE AND AFTER, CHAINED -----------------------------------------------------------------------------------------------
create table if not exists public.platform_installs289 (
  seq bigint primary key check (seq >= 1),
  at timestamptz not null default clock_timestamp(),
  found_before int not null check (found_before >= 0),
  found_after int not null check (found_after >= 0),
  before_list text[] not null,
  prev256 text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  prev512 text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  line256 text not null check (line256 ~ '^[0-9a-f]{64}$'),
  line512 text not null check (line512 ~ '^[0-9a-f]{128}$')
)
$s0045$;
  execute $s0046$create or replace function public.platform_install_text289(i public.platform_installs289) returns text language sql immutable set search_path = pg_catalog, public as $$
  select concat_ws(E'\n', 'anexo-platform-install-v1', i.seq, to_char(i.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US'), i.found_before, i.found_after,
                   array_to_string(i.before_list, ','), i.prev256, i.prev512)
$$
$s0046$;
  execute $s0047$create or replace function public.platform_installs_wall289() returns trigger language plpgsql set search_path = pg_catalog, public as $$
declare p public.platform_installs289;
begin
  if tg_op <> 'INSERT' then raise exception 'E289: an install line never changes' using errcode = 'P0E89'; end if;
  if coalesce(current_setting('anexo.e289_install', true), '') <> 'on' or not pg_has_role(current_user, (select c.relowner from pg_class c where c.oid = tg_relid), 'MEMBER') then
    raise exception 'E289: an install line is written only by the install' using errcode = 'P0E89';
  end if;
  select * into p from public.platform_installs289 order by seq desc limit 1;
  if new.seq <> coalesce(p.seq, 0) + 1 or new.prev256 <> coalesce(p.line256, repeat('0', 64)) or new.prev512 <> coalesce(p.line512, repeat('0', 128))
     or new.line256 <> encode(sha256(convert_to(public.platform_install_text289(new), 'UTF8')), 'hex')
     or new.line512 <> encode(sha512(convert_to(public.platform_install_text289(new), 'UTF8')), 'hex') then
    raise exception 'E289: an install line must follow the one before it' using errcode = 'P0E89';
  end if;
  return new;
end $$
$s0047$;
  execute $s0048$drop trigger if exists platform_installs_wall289 on public.platform_installs289
$s0048$;
  execute $s0049$create trigger platform_installs_wall289 before insert or update or delete on public.platform_installs289 for each row execute function public.platform_installs_wall289()
$s0049$;
  execute $s0050$alter table public.platform_installs289 enable always trigger platform_installs_wall289
$s0050$;
  execute $s0051$drop trigger if exists platform_empty_wall289 on public.platform_installs289
$s0051$;
  execute $s0052$create trigger platform_empty_wall289 before truncate on public.platform_installs289 for each statement execute function public.platform_empty_wall289()
$s0052$;
  execute $s0053$alter table public.platform_installs289 enable always trigger platform_empty_wall289
$s0053$;
  execute $s0054$alter table public.platform_installs289 enable row level security
$s0054$;
  execute $s0055$alter table public.platform_installs289 force row level security
$s0055$;
  execute $s0056$drop policy if exists platform_deny289 on public.platform_installs289
$s0056$;
  execute $s0057$create policy platform_deny289 on public.platform_installs289 as restrictive for all to anon, authenticated using (false) with check (false)
$s0057$;
  execute $s0058$create or replace function public.platform_installs_verify289() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare i public.platform_installs289; p256 text := repeat('0', 64); p512 text := repeat('0', 128); want bigint := 1;
begin
  for i in select * from public.platform_installs289 order by seq loop
    if i.seq <> want or i.prev256 <> p256 or i.prev512 <> p512 then return jsonb_build_object('ok', false, 'broken_at', i.seq, 'why', 'order'); end if;
    if i.line256 <> encode(sha256(convert_to(public.platform_install_text289(i), 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'broken_at', i.seq, 'why', 'sha256'); end if;
    if i.line512 <> encode(sha512(convert_to(public.platform_install_text289(i), 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'broken_at', i.seq, 'why', 'sha512'); end if;
    p256 := i.line256; p512 := i.line512; want := want + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', want - 1);
end $$
$s0058$;
  execute $s0059$-- 6c) HISTORY OF THE PROOF PACKS FOR THE SCREEN, AND A CENSUS OF NUMBERS ONLY -------------------------------------------------------------------------------------------------------
create or replace function public.admin_proof_history289(_user uuid, _limit int) returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('lines', coalesce(jsonb_agg(jsonb_build_object('seq', c.seq, 'run_id', c.run_id, 'at', c.at, 'passed', c.passed, 'failed', c.failed, 'probes', c.probes,
                                                                          'mark', upper(substr(c.line256, 1, 16))) order by c.seq desc), '[]'::jsonb),
                            'verifies', (public.admin_proof_verify289(_user) ->> 'ok')::boolean)
    from (select * from public.admin_proof_chain289 where user_id = _user order by seq desc limit least(greatest(coalesce(_limit, 10), 1), 50)) c
$$
$s0059$;
  execute $s0060$-- for the founder's overview and the Hub: numbers only, never an address, a message or a person
create or replace function public.platform_census289() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object(
    'proof_packs', (select count(*) from public.admin_proof_chain289),
    'proof_accounts', (select count(distinct user_id) from public.admin_proof_chain289),
    'faults_24h', (select count(*) from public.customer_glitch_logs where created_at > now() - interval '24 hours'),
    'fault_kinds_24h', (select coalesce(jsonb_object_agg(kind, n), '{}'::jsonb) from (select kind, count(*) n from public.customer_glitch_logs where created_at > now() - interval '24 hours' group by kind) k),
    'triggers_24h', (select count(*) from public.feedback_user_triggers where occurred_at > now() - interval '24 hours'),
    'alerts_pending', (select count(*) from public.glitch_alerts where status = 'pending'),
    'drift', (select count(*) from public.platform_drift289()))
$$
$s0060$;
  execute $s0061$-- 7) DRIFT CENSUS, PARITY AND SELF-AUDIT -----------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.platform_drift289() returns table (what text) language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare t record; fn record; r text;
begin
  for t in select p.tbl, p.wall, p.client_read from public.platform_tables289 p where to_regclass('public.' || p.tbl) is not null loop
    foreach r in array array['anon','authenticated','public'] loop
      if (r <> 'public' and (has_table_privilege(r, 'public.' || t.tbl, 'INSERT') or has_table_privilege(r, 'public.' || t.tbl, 'UPDATE') or has_table_privilege(r, 'public.' || t.tbl, 'DELETE')
                             or has_table_privilege(r, 'public.' || t.tbl, 'TRUNCATE'))) then
        what := 'client_write:' || r || ':' || t.tbl; return next;
      end if;
      if r = 'anon' and has_table_privilege(r, 'public.' || t.tbl, 'SELECT') then what := 'stranger_read:' || t.tbl; return next; end if;
    end loop;
    if not (select c.relforcerowsecurity from pg_class c where c.oid = ('public.' || t.tbl)::regclass) then what := 'rls_not_forced:' || t.tbl; return next; end if;
    if (select count(*) from pg_policy p where p.polrelid = ('public.' || t.tbl)::regclass and p.polname in ('platform_no_insert289','platform_no_update289','platform_no_delete289') and not p.polpermissive) <> 3 then
      what := 'restrictive_policy_missing:' || t.tbl; return next;
    end if;
    if t.wall = 'append' and not exists (select 1 from pg_trigger g where g.tgrelid = ('public.' || t.tbl)::regclass and g.tgname = 'platform_append_wall289' and g.tgenabled = 'A') then
      what := 'append_wall_off:' || t.tbl; return next;
    end if;
    if t.wall = 'append' and not exists (select 1 from pg_trigger g where g.tgrelid = ('public.' || t.tbl)::regclass and g.tgname = 'platform_empty_wall289' and g.tgenabled = 'A') then
      what := 'empty_wall_off:' || t.tbl; return next;
    end if;
  end loop;
  if to_regclass('public.admin_diagnostic_runs') is not null and not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.admin_diagnostic_runs') and g.tgname = 'platform_run_wall289' and g.tgenabled = 'A') then
    what := 'run_wall_off'; return next;
  end if;
  if not exists (select 1 from pg_trigger g where g.tgrelid = 'public.admin_proof_chain289'::regclass and g.tgname = 'admin_proof_chain_wall289' and g.tgenabled = 'A') then
    what := 'chain_wall_off'; return next;
  end if;
  if not exists (select 1 from pg_trigger g where g.tgrelid = 'public.platform_installs289'::regclass and g.tgname = 'platform_installs_wall289' and g.tgenabled = 'A') then
    what := 'install_wall_off'; return next;
  end if;
  if not (public.platform_installs_verify289() ->> 'ok')::boolean then what := 'install_record_broken'; return next; end if;
  foreach r in array array['platform_tables289','platform_lists289','admin_proof_chain289','platform_installs289'] loop
    if exists (select 1 from pg_roles where rolname = 'service_role')
       and (has_table_privilege('service_role', 'public.' || r, 'UPDATE') or has_table_privilege('service_role', 'public.' || r, 'DELETE') or has_table_privilege('service_role', 'public.' || r, 'TRUNCATE')
            or (r <> 'admin_proof_chain289' and has_table_privilege('service_role', 'public.' || r, 'INSERT'))) then
      what := 'service_write:' || r; return next;
    end if;
    if not (select c.relforcerowsecurity from pg_class c where c.oid = ('public.' || r)::regclass) then what := 'rls_not_forced:' || r; return next; end if;
    if has_table_privilege('authenticated', 'public.' || r, 'SELECT') or has_table_privilege('anon', 'public.' || r, 'SELECT') then what := 'client_read:' || r; return next; end if;
  end loop;
  for fn in select p.oid, p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace
              and (p.proname ~ '^(glitch_(log|trigger_log|alert_due|alert_mark|is_noise|health)|greatest_severity|founder_perf_overview|founder_admin_overview)$' or p.proname ~ '^(admin_|glitch_|platform_).*289$') loop
    foreach r in array array['anon','authenticated'] loop
      if has_function_privilege(r, fn.oid, 'EXECUTE') then what := 'client_can_run:' || r || ':' || fn.proname; return next; end if;
    end loop;
  end loop;
  -- parity: the closed lists hold exactly the values of the engine
  if (select count(*) from public.platform_lists289 where list = 'fault_kind') <> 6 then what := 'parity:fault_kind'; return next; end if;
  if (select count(*) from public.platform_lists289 where list = 'fault_trigger') <> 4 then what := 'parity:fault_trigger'; return next; end if;
  if (select count(*) from public.platform_lists289 where list = 'check_key') <> 10 then what := 'parity:check_key'; return next; end if;
  if (select count(*) from public.platform_lists289 where list = 'probe_result') <> 4 then what := 'parity:probe_result'; return next; end if;
  if (select count(*) from pg_event_trigger where evtname in ('platform_ddl289','platform_drop289') and evtenabled = 'A') <> 2
     and coalesce(current_setting('anexo.e289_install', true), '') <> 'on' then
    what := 'guard_not_armed'; return next;
  end if;
end $$
$s0061$;
  execute $s0062$create or replace function public.platform_audit289() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare d text[]; bad jsonb; u uuid; v jsonb;
begin
  select coalesce(array_agg(what order by what), '{}') into d from public.platform_drift289();
  for u in select distinct user_id from public.admin_proof_chain289 limit 500 loop
    v := public.admin_proof_verify289(u);
    if not (v ->> 'ok')::boolean then bad := jsonb_build_object('user', u, 'answer', v); exit; end if;
  end loop;
  return jsonb_build_object('ok', cardinality(d) = 0 and bad is null, 'drift', to_jsonb(d), 'chain', coalesce(bad, '"verifies"'::jsonb));
end $$
$s0062$;
  execute $s0063$-- 8) THE DDL GUARD: A WALL, A FORCED RLS OR A POLICY OF THIS FILE IS NEVER TAKEN AWAY OUTSIDE ITS INSTALL -----------------------------------------------------------------------------
create or replace function public.platform_ddl_guard289() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record; v text;
begin
  if coalesce(current_setting('anexo.e289_install', true), '') = 'on' then return; end if;
  for r in select * from pg_event_trigger_ddl_commands() loop
    if r.object_type in ('table','policy','trigger','function') and r.schema_name = 'public'
       and (r.object_identity ~ '(platform_tables289|platform_lists289|admin_proof_chain289|platform_.*289|admin_proof_.*289|admin_health_note289|admin_report_make289|admin_log_.*289|glitch_report289|glitch_trigger289)'
            or (r.command_tag = 'GRANT' and r.object_identity ~ 'public\.(glitch_(log|trigger_log|alert_due|alert_mark|is_noise|health)|greatest_severity|founder_perf_overview|founder_admin_overview)\(')
            or exists (select 1 from public.platform_tables289 p where r.object_identity ~ ('public\.' || p.tbl || '($|[^a-z_])'))) then
      if r.command_tag in ('ALTER TABLE','DROP POLICY','CREATE POLICY','ALTER POLICY','DROP TRIGGER','CREATE TRIGGER','ALTER TRIGGER','CREATE FUNCTION','ALTER FUNCTION','DROP FUNCTION','GRANT') then
        -- a column added or an index is allowed; switching a wall off, lifting forced RLS or changing a policy or door of this file is not
        if r.command_tag = 'ALTER TABLE' and r.object_identity !~ '(platform_|admin_proof_chain289)'
           and not exists (select 1 from pg_trigger g join public.platform_tables289 p on g.tgrelid = to_regclass('public.' || p.tbl)
                            where g.tgname like 'platform_%289' and g.tgenabled <> 'A')
           and not exists (select 1 from pg_class c join public.platform_tables289 p on c.oid = to_regclass('public.' || p.tbl) where not c.relforcerowsecurity) then
          continue;
        end if;
        raise exception 'E289 guard: % on % is allowed only during the E289 install', r.command_tag, r.object_identity using errcode = 'P0E89';
      end if;
    end if;
  end loop;
  -- a GRANT or REVOKE carries no object name here, so the census is asked after the statement: a statement that opens a right or a wall of this file is refused.
  -- Only rights and walls are asked (never a data fact), so a broken data row can never block another file's install.
  select string_agg(d.what, '; ') into v from public.platform_drift289() d where d.what !~ '^(parity:|install_record_broken|guard_not_armed)';
  if v is not null then
    raise exception 'E289 guard: this statement would open a right or a wall of the platform tables (%); it is refused. Run the SQL line again if this was there before.', v using errcode = 'P0E89';
  end if;
end $$
$s0063$;
  execute $s0064$create or replace function public.platform_drop_guard289() returns event_trigger language plpgsql set search_path = pg_catalog, public as $$
declare r record;
begin
  if coalesce(current_setting('anexo.e289_install', true), '') = 'on' then return; end if;
  for r in select * from pg_event_trigger_dropped_objects() loop
    if r.schema_name = 'public' and (r.object_identity ~ '289' or exists (select 1 from public.platform_tables289 p where r.object_identity = 'public.' || p.tbl)) then
      raise exception 'E289 guard: % may not be dropped outside the E289 install', r.object_identity using errcode = 'P0E89';
    end if;
  end loop;
end $$
$s0064$;
  execute $s0065$-- 9) RIGHTS ON THE NEW DOORS (after the last function, through the retry helper) -------------------------------------------------------------------------------------------------------
do $p$ declare fn record; begin
  for fn in select p.oid::regprocedure::text as sig from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(admin_|glitch_|platform_).*289$' loop
    perform pg_temp.e289_ddl(format('revoke all on function %s from public, anon, authenticated', fn.sig));
    perform pg_temp.e289_ddl(format('grant execute on function %s to service_role', fn.sig));
  end loop;
  perform pg_temp.e289_ddl('revoke all on public.platform_tables289, public.platform_lists289, public.admin_proof_chain289, public.platform_installs289 from public, anon, authenticated');
  -- Supabase default privileges give the service role ALL on every new table; only the rights below stay (28 Dec hacker run, S8)
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    perform pg_temp.e289_ddl('revoke all on public.platform_tables289, public.platform_lists289, public.admin_proof_chain289, public.platform_installs289 from service_role');
  end if;
  perform pg_temp.e289_ddl('grant select on public.platform_installs289 to service_role');
  perform pg_temp.e289_ddl('grant select on public.platform_tables289, public.platform_lists289, public.admin_proof_chain289 to service_role');
  perform pg_temp.e289_ddl('grant insert on public.admin_proof_chain289 to service_role');
end $p$
$s0065$;
  execute $s0066$-- 10) SELFTEST WITH REFUSALS (everything it writes is rolled back) -----------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e289_ok(b boolean, what text) returns void language plpgsql as $t$
begin if b is not true then raise exception 'E289 selftest failed: %', what; end if; end $t$
$s0066$;
  execute $s0067$create or replace function pg_temp.e289_no(stmt text, what text) returns void language plpgsql as $t$
begin
  begin execute stmt;
  exception when others then return; end;
  raise exception 'E289 selftest failed: REFUSAL expected for %', what;
end $t$
$s0067$;
  execute $s0068$do $s$
declare u uuid; a jsonb; b jsonb; facts int := 0; wrote boolean := false; probes jsonb;
begin
  begin
    -- pure rules
    perform pg_temp.e289_ok(public.platform_clean_route289('https://anexomail.com/app/mail?token=abc#x') = '/app/mail', 'a page address loses its query and host'); facts := facts + 1;
    perform pg_temp.e289_ok(public.platform_clean_route289('/reset/eyJhbGciOiJIUzI1NiJ9abcdefghijklmnop') = '/reset/:id', 'a token in a path becomes :id'); facts := facts + 1;
    perform pg_temp.e289_ok(public.platform_clean_route289('/u/ali@x.com/inbox') = '/u/:id/inbox', 'an address in a path becomes :id'); facts := facts + 1;
    perform pg_temp.e289_ok(public.platform_clean_text289('mail ali@anexomail.com failed', 200) = 'mail [address] failed', 'an address in a message is hidden'); facts := facts + 1;
    perform pg_temp.e289_ok(public.platform_clean_text289('key ' || repeat('a', 40), 200) = 'key [hidden]', 'a long secret is hidden'); facts := facts + 1;
    perform pg_temp.e289_ok(public.platform_clean_text289(E'a\u202eb', 200) = 'ab', 'a direction mark is removed'); facts := facts + 1;
    perform pg_temp.e289_ok(public.platform_clean_text289('fail https://anexomail.com/auth/callback?code=abc123 now', 200) = 'fail https://anexomail.com/auth/callback? now', 'a link in a message loses its query'); facts := facts + 1;
    perform pg_temp.e289_ok(public.platform_clean_text289(E'A & B [x] ^y\tz', 200) = 'A & B [x] ^yz', 'only control signs leave a message, never & [ ^'); facts := facts + 1;
    perform pg_temp.e289_ok(public.admin_probe_text289('[{"probe":"b","result":"pass"},{"probe":"a","result":"fail"}]'::jsonb)
                            = public.admin_probe_text289('[{"probe":"a","result":"fail"},{"probe":"b","result":"pass"}]'::jsonb), 'probe order never changes the hash (property)'); facts := facts + 1;
    perform pg_temp.e289_ok((select count(*) from public.platform_lists289 where list = 'check_key') = 10, 'parity: the ten checks of the engine'); facts := facts + 1;
    perform pg_temp.e289_ok((select count(*) from public.platform_lists289 where list = 'fault_kind') = 6, 'parity: the six fault kinds of the engine'); facts := facts + 1;
    perform pg_temp.e289_ok(not exists (select 1 from public.platform_drift289() where what like 'client_%' or what like 'stranger_%'), 'no client right is left'); facts := facts + 1;
    perform pg_temp.e289_ok(not exists (select 1 from public.platform_drift289() where what like 'service_write:%'), 'the service role only reads the register and only adds proof lines'); facts := facts + 1;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      perform pg_temp.e289_no('do $x$ begin perform set_config(''anexo.e289_install'', ''on'', true); execute ''set local role service_role''; delete from public.platform_lists289 where list = ''check_key''; end $x$', 'the service key forging the install switch on the register');
      perform pg_temp.e289_no('do $x$ begin execute ''set local role service_role''; update public.admin_proof_chain289 set passed = passed + 1; end $x$', 'the service key changing a proof line');
    end if;
    perform pg_temp.e289_ok(not exists (select 1 from public.platform_drift289() where what like 'rls_%' or what like '%wall_off%'), 'every wall stands and row level security is forced'); facts := facts + 1;
    -- refusals on the register
    perform pg_temp.e289_no('do $x$ begin perform set_config(''anexo.e289_install'', '''', true); delete from public.platform_lists289 where list = ''check_key''; end $x$', 'a check taken off the closed list');
    perform pg_temp.e289_no('do $x$ begin perform set_config(''anexo.e289_install'', '''', true); truncate public.platform_tables289; end $x$', 'the register emptied');
    -- the door story, only where an account exists to borrow (rolled back at the end)
    select id into u from auth.users order by id limit 1;
    if u is not null and to_regclass('public.admin_diagnostic_runs') is not null then
      perform set_config('anexo.e289_install', '', true);
      probes := '[{"probe":"spf","target":"anexomail.com","result":"pass","observed":"v=spf1 mx -all","ms":12},{"probe":"dkim","result":"fail","observed":"missing","fix":"Publish the key.","ms":30}]'::jsonb;
      a := public.admin_proof_finish289(u, probes);
      perform pg_temp.e289_ok((a ->> 'ok')::boolean and (a ->> 'passed')::int = 1 and (a ->> 'failed')::int = 1, 'a proof pack is written in one transaction'); facts := facts + 1;
      perform pg_temp.e289_ok((public.admin_proof_verify289(u) ->> 'ok')::boolean, 'the proof chain verifies with SHA-256 AND SHA-512'); facts := facts + 1;
      b := public.admin_proof_finish289(u, probes);
      perform pg_temp.e289_ok(b ->> 'why' = 'too_soon', 'a second pack within a minute is refused'); facts := facts + 1;
      perform pg_temp.e289_ok(public.admin_proof_finish289(u, '[{"probe":"x","result":"great"}]'::jsonb) ->> 'why' = 'probe_shape', 'a result outside the closed list is refused'); facts := facts + 1;
      perform pg_temp.e289_ok(public.admin_proof_finish289(u, '{"a":1}'::jsonb) ->> 'why' = 'probes_not_a_list', 'probes that are not a list are refused'); facts := facts + 1;
      perform pg_temp.e289_no(format('update public.admin_diagnostic_runs set passed = 9 where id = %L', a ->> 'run_id'), 'a finished proof pack changed');
      perform pg_temp.e289_no(format('update public.admin_diagnostic_probes set result = ''pass'' where run_id = %L', a ->> 'run_id'), 'a proof line changed');
      perform pg_temp.e289_no(format('delete from public.admin_diagnostic_probes where run_id = %L', a ->> 'run_id'), 'a proof line removed while its account lives');
      perform pg_temp.e289_no(format('insert into public.admin_proof_chain289 select user_id, seq + 1, gen_random_uuid(), at, passed, failed, probes, probes256, probes512, line256, line512, line256, line512 from public.admin_proof_chain289 where user_id = %L', u), 'a chain line past the door');
      perform pg_temp.e289_no(format('insert into public.admin_diagnostic_runs (user_id) values (%L); update public.admin_diagnostic_runs set finished_at = now() where finished_at is null and user_id = %L', u, u), 'a pack finished past its door');
      perform pg_temp.e289_no('truncate public.admin_diagnostic_probes', 'the proof lines emptied');
      perform pg_temp.e289_ok((public.admin_health_note289(u, 'spf', 'ok', 'pass', '{"seen":"v=spf1"}'::jsonb) ->> 'ok')::boolean, 'a health line through its door'); facts := facts + 1;
      perform pg_temp.e289_ok(public.admin_health_note289(u, 'spf', 'ok', 'pass', '{}'::jsonb) ->> 'why' = 'too_soon', 'the same check twice in ten seconds is refused'); facts := facts + 1;
      perform pg_temp.e289_ok(public.admin_health_note289(u, 'magic', 'ok', null, '{}'::jsonb) ->> 'why' = 'key_unknown', 'a made-up check is refused'); facts := facts + 1;
      perform pg_temp.e289_ok(public.admin_health_note289(u, 'mx', 'healed', null, '{}'::jsonb) ->> 'why' = 'outcome_unknown', 'a made-up outcome is refused'); facts := facts + 1;
      perform pg_temp.e289_no('update public.admin_health_runs set outcome = ''ok''', 'a health line changed');
      insert into public.admin_logs (user_id, level, source, route, message) values (u, 'error', 'api', '/mail', 'send 100% failed_now'), (u, 'info', 'api', '/x', 'send 1000 failedXnow');
      perform pg_temp.e289_ok(jsonb_array_length(public.admin_log_search289(u, 'all', '100% failed_now') -> 'logs') = 1, 'a % or _ in the search is a plain letter, not a wildcard'); facts := facts + 1;
      perform pg_temp.e289_ok(public.admin_log_search289(u, 'fatal', '') ->> 'why' = 'level_unknown', 'a level outside the list is refused'); facts := facts + 1;
      perform pg_temp.e289_ok(jsonb_array_length(public.admin_log_search289(u, 'error', '') -> 'logs') = 1 and not (public.admin_log_search289(u, 'error', '') -> 'logs' -> 0 ? 'user_id'), 'level filter works and no owner id leaves'); facts := facts + 1;
      perform pg_temp.e289_ok(jsonb_array_length(public.admin_log_search289(u, 'all', ''') or true --') -> 'logs') = 0, 'a quote in the search can not add a condition'); facts := facts + 1;
      a := public.admin_report_make289(u, to_char(now(), 'YYYY-MM'));
      perform pg_temp.e289_ok((a ->> 'ok')::boolean and (a #>> '{report,numbers,proof_packs}')::int >= 1, 'the month report counts the proof pack made above'); facts := facts + 1;
      perform pg_temp.e289_ok(length(a #>> '{report,numbers,numbers512}') = 128, 'the report numbers carry SHA-512 beside SHA-256'); facts := facts + 1;
      b := public.admin_report_make289(u, to_char(now(), 'YYYY-MM'));
      perform pg_temp.e289_ok(b #>> '{report,id}' = a #>> '{report,id}', 'the same month made twice is one report (idempotent)'); facts := facts + 1;
      perform pg_temp.e289_ok(public.admin_report_make289(u, '2099-01') ->> 'why' = 'period_in_future', 'a month in the future is refused'); facts := facts + 1;
      perform pg_temp.e289_ok(public.admin_report_make289(u, '2026-13') ->> 'why' = 'period_shape', 'a month that does not exist is refused'); facts := facts + 1;
      perform pg_temp.e289_ok((public.admin_proof_history289(u, 5) ->> 'verifies')::boolean and jsonb_array_length(public.admin_proof_history289(u, 5) -> 'lines') = 1, 'the history shows the one verified line'); facts := facts + 1;
      perform pg_temp.e289_ok(public.platform_census289() ? 'proof_packs' and not (public.platform_census289()::text ~ '@'), 'the census holds numbers only'); facts := facts + 1;
      wrote := true;
    end if;
    if to_regprocedure('public.glitch_log(text,text,text,text,text,text,text,text,uuid,jsonb)') is not null then
      a := public.glitch_report289('js_error', 'boom at ali@x.com token ' || repeat('b', 40), 'critical', 'https://anexomail.com/app?t=1', null);
      perform pg_temp.e289_ok((a ->> 'kept')::boolean, 'a page fault is kept'); facts := facts + 1;
      perform pg_temp.e289_ok(exists (select 1 from public.customer_glitch_logs g where g.message = 'boom at [address] token [hidden]' and g.route = '/app' and g.severity = 'error' and g.user_id is null),
                              'stored cleaned: no address, no token, no query, no person, never critical'); facts := facts + 1;
      perform pg_temp.e289_ok(public.glitch_report289('made_up', 'x', 'error', '/', null) ->> 'why' = 'kind_unknown', 'a made-up fault kind is refused'); facts := facts + 1;
      perform pg_temp.e289_ok(public.glitch_trigger289('free_money', '/', 'x', 1) ->> 'why' = 'trigger_unknown', 'a made-up trigger is refused'); facts := facts + 1;
    end if;
    perform pg_temp.e289_ok(facts >= 12, 'at least twelve facts were asserted');
    raise exception 'rolled back' using errcode = 'P0E8B';
  exception when sqlstate 'P0E8B' then
    raise warning 'E289 selftest passed (% facts, door part %, ROLLBACK)', facts, case when wrote then 'with refusals' else 'skipped here (no account to borrow)' end;
  end;
  perform set_config('anexo.e289_install', 'on', false);
end $s$
$s0068$;
  execute $s0069$-- 11) THE GUARD IS ARMED AGAIN (ENABLE ALWAYS) -------------------------------------------------------------------------------------------------------------------------------------------
do $e$ begin
  if exists (select 1 from pg_event_trigger where evtname = 'platform_ddl289' and coalesce(array_length(evttags, 1), 0) = 0) then drop event trigger platform_ddl289; end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'platform_ddl289') then
    create event trigger platform_ddl289 on ddl_command_end
      when tag in ('GRANT','REVOKE','ALTER TABLE','CREATE POLICY','ALTER POLICY','DROP POLICY','CREATE TRIGGER','ALTER TRIGGER','DROP TRIGGER','CREATE FUNCTION','ALTER FUNCTION','ALTER DEFAULT PRIVILEGES')
      execute function public.platform_ddl_guard289();
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'platform_drop289') then
    create event trigger platform_drop289 on sql_drop execute function public.platform_drop_guard289();
  end if;
  alter event trigger platform_ddl289 enable always;
  alter event trigger platform_drop289 enable always;
exception when insufficient_privilege then raise notice 'E289: the DDL guard needs the database owner role; the CHECK file shows it'; end $e$
$s0069$;
  execute $s0070$-- 11b) THIS RUN'S LINE ON THE INSTALL RECORD (what the census found before the walls, and after) -------------------------------------------------------------------------------------
do $rec$
declare p public.platform_installs289; n public.platform_installs289; before_ text[]; after_ int;
begin
  before_ := coalesce(string_to_array(nullif(current_setting('anexo.e289_before', true), ''), ','), '{}');
  select count(*) into after_ from public.platform_drift289();
  select * into p from public.platform_installs289 order by seq desc limit 1;
  n.seq := coalesce(p.seq, 0) + 1; n.at := clock_timestamp(); n.found_before := cardinality(before_); n.found_after := after_; n.before_list := before_;
  n.prev256 := coalesce(p.line256, repeat('0', 64)); n.prev512 := coalesce(p.line512, repeat('0', 128));
  n.line256 := encode(sha256(convert_to(public.platform_install_text289(n), 'UTF8')), 'hex');
  n.line512 := encode(sha512(convert_to(public.platform_install_text289(n), 'UTF8')), 'hex');
  insert into public.platform_installs289 values (n.*);
  if after_ > 0 then raise notice 'E289: % finding(s) remain after the install; the CHECK file names them', after_; end if;
end $rec$
$s0070$;
  execute $s0071$-- 12) THE INSTALL LINE (once per body) on the E225 system ledger --------------------------------------------------------------------------------------------------------------------
do $inst$
declare src text; h256 text;
begin
  select string_agg(p.proname || E'\n' || p.prosrc, E'\n' order by p.proname) into src from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(admin_|glitch_|platform_).*289$';
  h256 := encode(sha256(convert_to(src, 'UTF8')), 'hex');
  if to_regclass('public.org_system_ledger225') is not null
     and not exists (select 1 from public.org_system_ledger225 l where l.kind = 'platform.install' and l.payload ->> 'doors256' = h256) then
    perform public.org_ledger_append225('platform.install', 'E289', jsonb_build_object('file', 'E289_platform_doors_walls.sql', 'doors256', h256, 'doors512', encode(sha512(convert_to(src, 'UTF8')), 'hex')));
  end if;
exception when undefined_function or undefined_table or check_violation then raise notice 'E289: install line skipped (the ledger shape differs here)'; end
$inst$
$s0071$;
  execute $s0072$select set_config('anexo.e289_install', '', false)
$s0072$;
  execute $s0073$select set_config('check_function_bodies', 'on', false)
$s0073$;
end
$one_e289$;
select 'E289 installed in one statement' as result;
