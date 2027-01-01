
-- E300 THE BROWSER WALL: NO BROWSER HOLDS ANY DOOR, TABLE OR NUMBER OF THE DATABASE, TODAY AND FOR EVERYTHING THAT IS MADE LATER (awam, every package, phase AW-BROWSER-WALL, order row 3c.3d-5)
--   list docs/claude/AW-BROWSER-WALL-FEATURE-CHECKLIST-01JAN.md BW-1 to BW-10
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E300.sql
-- HIS WORD 1 Jan 2027 08:16: "PEHLE LOOPHOLES KO ROOT SE NAIKALO AUR DETAIL MAIN AUDIT KERO REVIW CODES KERO SQL KERO PEHLE SARAY KE SARAY".
-- PLAIN FILE (docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md): pasted once, run once. A lock is asked for at most 2 seconds and asked again.
-- SCHEMA-FIRST: read before writing: pg_proc.proacl, pg_class.relacl, pg_default_acl, pg_policy, pg_depend, pg_event_trigger, org_system_ledger225.
-- E-SERIES-READ: E65 (row security everywhere; it took the SECURITY DEFINER functions from PUBLIC and anon and LEFT what "authenticated" held), E43 and E23 and E24 (billing, paid account, purge: meant for the engine only),
--   E225 (install line), E290 (many rights in few commands, so the older guards do not make a run long), E299 (the shape of record, guard and helper of this file)
-- ONE TRUTH, NO COPY: who may do what inside a company stands in the older doors. This file answers one question only: may a browser talk to the database at all. The answer is no.
-- ADVANCE-RESEARCH: [AW-BROWSER-WALL] Supabase, Securing your API (every function and table of schema public can be called through the web address of the project with the public key; rights decide) and PostgreSQL 17, ALTER DEFAULT PRIVILEGES
--   and event triggers. Applied here: rights taken from both browser roles, the default rights changed, and a guard for everything made later.
-- WHAT WAS WRONG BEFORE THIS FILE: the page carries the public address and the public key of the database, as it must for a live line. A signed-in person also holds a session the database accepts. Functions that run with the rights of the owner and
--   take the person as an INPUT could be open to "authenticated". Such a door does not ask who is calling: one person could have acted as another. Our own site and our engine never use that road: they use the key of the server.
-- ERASING: this file erases nothing. It takes the erase door (account_purge) away from browsers, as docs/claude/parked-may-2027/AWAM-DATA-OWNERSHIP-DELETE-LAW-25DEC.md asks: only the user's own request through our engine.
-- NOT TOUCHED: the rights of the engine (service_role), of the Hub and founder roles, of extensions, and a function a rule of another schema needs (storage, realtime); these are named in the census. Nothing is deleted. Idempotent.

do $sw$ begin
  perform set_config('anexo.e300_install', 'on', false);
  perform set_config('client_min_messages', 'warning', false);
  perform set_config('lock_timeout', '2s', false);
  perform set_config('statement_timeout', '15min', false);
end $sw$;
create or replace function pg_temp.e300_ddl(p text) returns void language plpgsql as $h$
declare i int;
begin
  for i in 1..30 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 30 then
        raise exception 'E300 step refused: % -- because: % (sqlstate %)', left(p, 160), sqlerrm, sqlstate using errcode = sqlstate;
      end if;
      perform pg_sleep(0.2 + random() * 0.3);
    end;
  end loop;
end $h$;
do $pre$ begin
  if to_regclass('public.org_system_ledger225') is null then raise exception 'E300 comes after E225; nothing was changed'; end if;
end $pre$;

-- 1) THE RECORD: what was closed and when, in a chain of both hashes ----------------------------------------------------------------------------------------------------------------
create table if not exists public.browser_events300 (
  seq bigint primary key check (seq > 0),
  kind text not null check (kind in ('closed', 'closed_new', 'left')),
  n int not null check (n >= 0),
  objects jsonb not null,
  at timestamptz not null,
  prev256 text not null, prev512 text not null,
  h256 text not null check (h256 ~ '^[0-9a-f]{64}$'), h512 text not null check (h512 ~ '^[0-9a-f]{128}$')
);
alter table public.browser_events300 enable row level security;
create or replace function public.browser_line300(e public.browser_events300) returns text language sql immutable set search_path = pg_catalog as $$
  select concat_ws('|', e.seq, e.kind, e.n, e.objects::text, extract(epoch from e.at)) $$;
create or replace function public.browser_event300(p_kind text, p_objects jsonb) returns bigint language plpgsql security definer set search_path = pg_catalog, public as $$
declare e public.browser_events300; l public.browser_events300; old text := coalesce(current_setting('anexo.e300_door', true), '');
begin
  perform pg_advisory_xact_lock(hashtextextended('browser_events300', 0));
  select * into l from public.browser_events300 order by seq desc limit 1;
  e.seq := coalesce(l.seq, 0) + 1; e.kind := p_kind; e.n := jsonb_array_length(p_objects); e.objects := p_objects; e.at := clock_timestamp();
  e.prev256 := coalesce(l.h256, repeat('0', 64)); e.prev512 := coalesce(l.h512, repeat('0', 128));
  e.h256 := encode(sha256(convert_to(e.prev256 || E'\n' || public.browser_line300(e), 'UTF8')), 'hex');
  e.h512 := encode(sha512(convert_to(e.prev512 || E'\n' || public.browser_line300(e), 'UTF8')), 'hex');
  perform set_config('anexo.e300_door', 'on', true);
  insert into public.browser_events300 select e.*;
  perform set_config('anexo.e300_door', old, true);
  return e.seq;
end $$;
create or replace function public.browser_verify300() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  with z as (select e.*, lag(h256, 1, repeat('0', 64)) over w p2, lag(h512, 1, repeat('0', 128)) over w p5, row_number() over w rn,
      encode(sha256(convert_to(prev256 || E'\n' || public.browser_line300(e), 'UTF8')), 'hex') c2, encode(sha512(convert_to(prev512 || E'\n' || public.browser_line300(e), 'UTF8')), 'hex') c5
    from public.browser_events300 e window w as (order by seq))
  select jsonb_build_object('ok', not exists (select 1 from z where seq <> rn or prev256 <> p2 or prev512 <> p5 or h256 <> c2 or h512 <> c5), 'lines', (select count(*) from z),
    'broken_at', (select min(seq) from z where seq <> rn or prev256 <> p2 or prev512 <> p5 or h256 <> c2 or h512 <> c5)) $$;
create or replace function public.browser_once_wall300() returns trigger language plpgsql security definer set search_path = pg_catalog, public as $$
begin
  if tg_op = 'INSERT' and coalesce(current_setting('anexo.e300_door', true), '') = 'on' then return new; end if;
  raise exception 'E300: the record of the browser wall is written by its own door and never changed' using errcode = 'P0300';
end $$;

-- 2) THE QUESTION: what may a browser touch right now -------------------------------------------------------------------------------------------------------------------------------
-- a function counts when it runs with the rights of its owner and a browser may run it by any road, or when a browser role was given it by name.
-- p_only: look at these object numbers only (the guard asks for what was just made); null = everything.
create or replace function public.browser_open300(p_only oid[] default null) returns table (kind text, obj text, oid oid, need boolean) language sql stable security definer set search_path = pg_catalog, public as $$
  with b as (select r.oid from pg_roles r where r.rolname in ('anon', 'authenticated')),
  used as (select d.refobjid from pg_depend d join pg_policy y on y.oid = d.objid and d.classid = 'pg_policy'::regclass join pg_class c on c.oid = y.polrelid
           where d.refclassid = 'pg_proc'::regclass and c.relnamespace <> 'public'::regnamespace)
  select case p.prokind when 'p' then 'procedure' else 'function' end, p.oid::regprocedure::text, p.oid, p.oid in (select refobjid from used)
  from pg_proc p where p.pronamespace = 'public'::regnamespace and (p_only is null or p.oid = any (p_only)) and p.prokind in ('f', 'p', 'w')
    and ((p.prosecdef and exists (select 1 from b where has_function_privilege(b.oid, p.oid, 'EXECUTE')))
      or exists (select 1 from aclexplode(p.proacl) a join b on b.oid = a.grantee))
    and not exists (select 1 from pg_depend d where d.classid = 'pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')
  union all
  select case c.relkind when 'S' then 'sequence' else 'table' end, c.oid::regclass::text, c.oid, false
  from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p', 'v', 'm', 'f', 'S') and (p_only is null or c.oid = any (p_only))
    and exists (select 1 from aclexplode(c.relacl) a where a.grantee = 0 or a.grantee in (select b.oid from b))
    and not exists (select 1 from pg_depend d where d.classid = 'pg_class'::regclass and d.objid = c.oid and d.deptype = 'e') $$;

-- 3) THE WALL: take it away, many objects in one command ----------------------------------------------------------------------------------------------------------------------------
create or replace function public.browser_close300(p_only oid[] default null, p_dry boolean default true) returns jsonb language plpgsql security definer set search_path = pg_catalog, public as $$
declare k text; part text[]; a text[]; i int; x text; done jsonb := '[]'; kept jsonb := '[]'; had jsonb; w record;
begin
  if p_dry then return jsonb_build_object('ok', true, 'dry_run', true, 'open', (select count(*) from public.browser_open300(p_only) where not need)); end if;
  -- the engine, the Hub and the founder roles keep what they had, also where they had it only through PUBLIC
  select coalesce(jsonb_agg(jsonb_build_object('f', o.oid::bigint, 'r', r.rolname)), '[]') into had from public.browser_open300(p_only) o, pg_roles r
    where not o.need and o.kind in ('function', 'procedure') and not r.rolsuper and r.rolname !~ '^(pg_|anon$|authenticated$)' and r.rolname <> current_user and has_function_privilege(r.oid, o.oid, 'EXECUTE');
  foreach k in array array['function', 'procedure', 'table', 'sequence'] loop
    select array_agg(o.obj order by o.obj) into a from public.browser_open300(p_only) o where o.kind = k and not o.need;
    for i in 0..coalesce(array_length(a, 1) - 1, -1) / 100 loop
      part := a[i * 100 + 1 : i * 100 + 100];
      continue when part is null or cardinality(part) = 0;
      begin
        execute format('revoke all on %s %s from public, anon, authenticated', k, array_to_string(part, ', ')); done := done || to_jsonb(part);
      exception when others then -- one object of somebody else must not save the others
        foreach x in array part loop
          begin execute format('revoke all on %s %s from public, anon, authenticated', k, x); done := done || to_jsonb(x);
          exception when others then kept := kept || jsonb_build_object('object', x, 'why', sqlstate); end;
        end loop;
      end;
    end loop;
  end loop;
  for w in select (h ->> 'f')::oid f, h ->> 'r' r from jsonb_array_elements(had) h where not has_function_privilege(h ->> 'r', (h ->> 'f')::oid, 'EXECUTE') loop
    execute format('grant execute on function %s to %I', w.f::regprocedure, w.r);
  end loop;
  if jsonb_array_length(done) > 0 then perform public.browser_event300(case when p_only is null then 'closed' else 'closed_new' end, done); end if;
  if jsonb_array_length(kept) > 0 then perform public.browser_event300('left', kept); end if;
  return jsonb_build_object('ok', jsonb_array_length(kept) = 0, 'closed', jsonb_array_length(done), 'left', jsonb_array_length(kept));
end $$;

-- The name begins with zz: event triggers run by name, so every older guard judges first and its own refusal stands.
-- 4) THE GUARD: a function, table or right that is made later is closed in the same moment --------------------------------------------------------------------------------------------
create or replace function public.browser_guard300() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare ids oid[];
begin
  if tg_tag in ('ALTER TABLE', 'ALTER FUNCTION', 'CREATE FUNCTION') and coalesce(current_setting('anexo.e300_install', true), '') <> 'on' and exists (select 1 from pg_event_trigger_ddl_commands() where object_identity ~ '(^|\.)browser_[a-z_]+300') then
    raise exception 'E300 guard: the browser wall is changed only by its own file' using errcode = 'P0E30';
  end if;
  if tg_tag in ('GRANT', 'ALTER DEFAULT PRIVILEGES') then
    select array_agg(z.o) into ids from (
      select p.oid o from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proacl::text ~ '(anon|authenticated)=' or (p.prosecdef and p.pronamespace = 'public'::regnamespace and p.proacl::text ~ '[{,]=')
      union all select c.oid from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p', 'v', 'm', 'f', 'S') and c.relacl::text ~ '((anon|authenticated)=|[{,]=)') z;
  else
    select array_agg(d.objid) into ids from pg_event_trigger_ddl_commands() d where d.schema_name = 'public' and d.classid in ('pg_proc'::regclass, 'pg_class'::regclass);
  end if;
  if ids is not null and exists (select 1 from public.browser_open300(ids) where not need) then perform public.browser_close300(ids, false); end if;
end $$;

-- a second function, so that the drop of the guard is seen by somebody who is still there
create or replace function public.browser_keep300() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare t text;
begin
  if coalesce(current_setting('anexo.e300_install', true), '') = 'on' then return; end if;
  select object_identity into t from pg_event_trigger_dropped_objects() where object_identity ~ 'browser_[a-z_]+300' limit 1;
  if t is not null then raise exception 'E300 guard: % belongs to the browser wall', t using errcode = 'P0E30'; end if;
end $$;

-- 5) DRIFT AND NUMBERS --------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.browser_drift300() returns table (what text) language sql stable security definer set search_path = pg_catalog, public as $$
  select 'a browser may touch ' || kind || ' ' || obj from public.browser_open300() where not need
  union all select 'new ' || case d.defaclobjtype when 'f' then 'functions' when 'r' then 'tables' else 'numbers' end || ' of ' || d.defaclrole::regrole || ' are given to a browser'
    from pg_default_acl d where d.defaclnamespace in (0, 'public'::regnamespace) and d.defaclrole = (select relowner from pg_class where oid = 'public.browser_events300'::regclass)
      and exists (select 1 from aclexplode(d.defaclacl) a join pg_roles r on r.oid = a.grantee where r.rolname in ('anon', 'authenticated'))
  union all select 'the guard ' || g || ' sleeps or is gone' from unnest(array['zz_browser_ddl300', 'zz_browser_drop300']) g where not exists (select 1 from pg_event_trigger e where e.evtname = g and e.evtenabled = 'A')
  union all select 'the wall of the record sleeps or is gone' where (select count(*) from pg_trigger where tgrelid = 'public.browser_events300'::regclass and tgname in ('once300', 'empty300') and tgenabled = 'A') <> 2
  union all select 'the record is open' where not (select relrowsecurity and relforcerowsecurity from pg_class where oid = 'public.browser_events300'::regclass)
    or not exists (select 1 from pg_policy where polrelid = 'public.browser_events300'::regclass and polname = 'deny300' and not polpermissive)
  union all select 'the record does not verify' where not (public.browser_verify300() ->> 'ok')::boolean $$;
create or replace function public.browser_census300() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $$
  select jsonb_build_object('open', (select count(*) from public.browser_open300() where not need), 'kept_for_another_schema', (select coalesce(jsonb_agg(obj), '[]') from public.browser_open300() where need),
    'closed_ever', (select coalesce(sum(n), 0) from public.browser_events300 where kind <> 'left'), 'closed_later', (select coalesce(sum(n), 0) from public.browser_events300 where kind = 'closed_new'),
    'left', (select coalesce(sum(n), 0) from public.browser_events300 where kind = 'left'), 'drift', (select count(*) from public.browser_drift300()), 'chain', public.browser_verify300() -> 'ok') $$;

-- 6) SWITCH IT ON -------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $on$ declare f text; begin
  drop event trigger if exists zz_browser_ddl300; drop event trigger if exists zz_browser_drop300;
  perform pg_temp.e300_ddl('alter table public.browser_events300 force row level security');
  if not exists (select 1 from pg_policy where polrelid = 'public.browser_events300'::regclass and polname = 'deny300') then
    perform pg_temp.e300_ddl('create policy deny300 on public.browser_events300 as restrictive for all to public using (false) with check (false)');
  end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.browser_events300'::regclass and tgname = 'once300') then
    perform pg_temp.e300_ddl('create trigger once300 before insert or update or delete on public.browser_events300 for each row execute function public.browser_once_wall300()');
  end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.browser_events300'::regclass and tgname = 'empty300') then
    perform pg_temp.e300_ddl('create trigger empty300 before truncate on public.browser_events300 for each statement execute function public.browser_once_wall300()');
  end if;
  perform pg_temp.e300_ddl('alter table public.browser_events300 enable always trigger once300, enable always trigger empty300');
  perform pg_temp.e300_ddl('revoke all on table public.browser_events300 from public, anon, authenticated, service_role');
  perform pg_temp.e300_ddl('alter default privileges in schema public revoke all on functions from anon, authenticated');
  perform pg_temp.e300_ddl('alter default privileges in schema public revoke all on tables from anon, authenticated');
  perform pg_temp.e300_ddl('alter default privileges in schema public revoke all on sequences from anon, authenticated');
  perform public.browser_close300(null, false);
  for f in select p.oid::regprocedure::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^browser_[a-z_]+300$' loop
    perform pg_temp.e300_ddl('revoke all on function ' || f || ' from public, anon, authenticated, service_role');
  end loop;
  perform pg_temp.e300_ddl('grant execute on function public.browser_census300(), public.browser_drift300() to service_role');
  create event trigger zz_browser_ddl300 on ddl_command_end when tag in ('GRANT', 'ALTER DEFAULT PRIVILEGES', 'CREATE FUNCTION', 'CREATE PROCEDURE', 'ALTER FUNCTION', 'CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO', 'CREATE VIEW',
    'CREATE MATERIALIZED VIEW', 'CREATE SEQUENCE', 'CREATE FOREIGN TABLE', 'ALTER TABLE') execute function public.browser_guard300();
  create event trigger zz_browser_drop300 on sql_drop execute function public.browser_keep300();
  alter event trigger zz_browser_ddl300 enable always; alter event trigger zz_browser_drop300 enable always;
end $on$;
revoke all on function public.browser_close300(oid[], boolean), public.browser_open300(oid[]) from public;

-- 7) SELFTEST, EVERYTHING IT MAKES IS TAKEN BACK ------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e300_ok(b boolean, what text) returns void language plpgsql as $t$ begin if b is not true then raise exception 'E300 selftest failed: %', what; end if; end $t$;
create or replace function pg_temp.e300_no(stmt text, what text) returns void language plpgsql as $t$
begin begin execute stmt; exception when others then return; end; raise exception 'E300 selftest failed: it was not REFUSED: %', what; end $t$;
do $test$ declare n int; begin
  perform pg_temp.e300_ok((select count(*) = 0 from public.browser_open300() where not need), 'nothing is open after the install: ' || coalesce((select string_agg(obj, ', ') from (select obj from public.browser_open300() where not need limit 5) z), ''));
  perform pg_temp.e300_ok((select count(*) = 0 from public.browser_drift300()), 'drift: ' || coalesce((select string_agg(what, '; ') from public.browser_drift300()), ''));
  begin
    perform set_config('anexo.e300_install', 'off', true);
    execute 'create function public.zz_probe300(p uuid) returns int language sql security definer set search_path = pg_catalog as ''select 1''';
    perform pg_temp.e300_ok(not has_function_privilege('authenticated', 'public.zz_probe300(uuid)', 'EXECUTE') and not has_function_privilege('anon', 'public.zz_probe300(uuid)', 'EXECUTE'), 'a new function is closed in the moment it is made');
    execute 'grant execute on function public.zz_probe300(uuid) to authenticated, service_role';
    perform pg_temp.e300_ok(not has_function_privilege('authenticated', 'public.zz_probe300(uuid)', 'EXECUTE'), 'a right given to a browser later is taken back at once');
    perform pg_temp.e300_ok(has_function_privilege('service_role', 'public.zz_probe300(uuid)', 'EXECUTE'), 'the engine keeps its right');
    execute 'create function public.zz_plain300() returns int language sql as ''select 1''';
    execute 'alter function public.zz_plain300() security definer';
    perform pg_temp.e300_ok(not has_function_privilege('anon', 'public.zz_plain300()', 'EXECUTE'), 'a function that gets the rights of its owner later is closed');
    execute 'create table public.zz_table300 (id bigserial primary key)';
    execute 'grant all on public.zz_table300 to anon, authenticated, public'; execute 'grant all on sequence public.zz_table300_id_seq to authenticated';
    perform pg_temp.e300_ok(not has_table_privilege('authenticated', 'public.zz_table300', 'SELECT') and not has_table_privilege('anon', 'public.zz_table300', 'INSERT') and not has_sequence_privilege('authenticated', 'public.zz_table300_id_seq', 'USAGE'), 'a new table and its numbers are closed');
    execute 'create view public.zz_view300 with (security_invoker = true) as select 1 as x'; execute 'grant select on public.zz_view300 to anon';
    perform pg_temp.e300_ok(not has_table_privilege('anon', 'public.zz_view300', 'SELECT'), 'a new view is closed');
    execute 'alter default privileges in schema public grant execute on functions to authenticated';
    execute 'create function public.zz_late300() returns int language sql security definer set search_path = pg_catalog as ''select 1''';
    perform pg_temp.e300_ok(not has_function_privilege('authenticated', 'public.zz_late300()', 'EXECUTE'), 'also when somebody changes the default rights');
    perform pg_temp.e300_no('update public.browser_events300 set n = 0', 'the record is changed');
    perform pg_temp.e300_no('delete from public.browser_events300', 'the record is shortened');
    perform pg_temp.e300_no('truncate public.browser_events300', 'the record is emptied');
    perform pg_temp.e300_no('drop function public.browser_guard300() cascade', 'the guard is dropped');
    perform pg_temp.e300_no('alter table public.browser_events300 disable trigger once300', 'the wall of the record is switched off');
    perform pg_temp.e300_no('create or replace function public.browser_open300(p_only oid[] default null) returns table (kind text, obj text, oid oid, need boolean) language sql as ''select null::text, null::text, null::oid, null::boolean where false''', 'the question is rewritten');
    perform pg_temp.e300_ok((public.browser_verify300() ->> 'ok')::boolean and (select sum(x.n) >= 6 from public.browser_events300 x where kind = 'closed_new'), 'every closing stands in the record, and it verifies');
    raise exception 'E300_TAKE_BACK';
  exception when raise_exception then if sqlerrm <> 'E300_TAKE_BACK' then raise; end if; end;
  select count(*) into n from pg_proc where proname ~ '^zz_.*300$'; perform pg_temp.e300_ok(n = 0, 'the test left nothing');
  -- the doors that take money, close accounts or open them: closed by name, and the engine still has them
  select count(*) into n from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('billing_apply_entitlement', 'activate_paid_account', 'account_purge', 'consume_password_reset_token', 'org_domain_add')
    and (has_function_privilege('authenticated', p.oid, 'EXECUTE') or not has_function_privilege('service_role', p.oid, 'EXECUTE'));
  perform pg_temp.e300_ok(n = 0, 'the five heaviest doors belong to the engine alone');
end $test$;
-- 8) THE LAST STEP: after the test the doors of this file are closed once more, and everything else is looked at again
revoke all on function public.browser_open300(oid[]), public.browser_close300(oid[], boolean), public.browser_event300(text, jsonb), public.browser_verify300(), public.browser_line300(public.browser_events300),
  public.browser_once_wall300(), public.browser_guard300(), public.browser_keep300() from public, anon, authenticated, service_role;
select public.browser_close300(null, false) ->> 'ok' as closed;
do $line$ begin
  if not exists (select 1 from public.org_system_ledger225 where kind = 'browserwall.install') then
    perform public.org_ledger_append225('browserwall.install', 'E300', jsonb_build_object('closed', public.browser_census300() -> 'closed_ever', 'head', (select h512 from public.browser_events300 order by seq desc limit 1)));
  end if;
end $line$;
select 'E300 installed' as result, public.browser_census300() as census;
