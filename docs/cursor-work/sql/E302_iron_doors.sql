
-- E302 THE IRON DOORS: SIX MORE LAYERS BEHIND THE BROWSER WALL, AND A WATCH THAT SEES A DOOR THAT WAS CHANGED WITHOUT AN SQL FILE (awam, every package, phase AW-IRON-DOORS, order row 3c.3d-7)
--   list docs/claude/AW-IRON-DOORS-FEATURE-CHECKLIST-01JAN.md ID-1 to ID-10
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E302.sql
-- HIS WORD 1 Jan 2027 11:20: "MUJHE HER CHEEZE LOHA CHAYE HAIN ... EK SQL LIKHO JIS SE SARAY DARWAZAY LOHA BANA JAYE YEH DUNIYA KI SAB SE ADVANCE LIKHO WEBSEARCH SE BHI HELP LO".
-- PLAIN FILE (docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md): pasted once, run once. It waits for another run before it changes anything; a lock is asked for at most 2 seconds and asked again.
-- SCHEMA-FIRST: read before writing: pg_namespace.nspacl, pg_database.datacl, pg_class.relacl, pg_default_acl, pg_proc.prosrc, pg_trigger.tgenabled, pg_event_trigger.evtenabled, pg_roles, org_system_ledger225.
-- E-SERIES-READ: E65 (row security and pinned paths everywhere), E225 (the system record; every SQL file writes its install line there), E283 (the key copy engine has its own role and needs the schema), E287 (a guard that sleeps is a finding),
--   E300 (the browser wall: this file asks its drift and never copies it), E301 (the helper that asks a lock again)
-- ADVANCE-RESEARCH: [AW-IRON-DOORS] Supabase, Securing your API (default rights, schemas that are not exposed, rights given one by one); Supabase Security Retro 2025 (event triggers, the graph interface switched off, keys);
--   "3 Supabase security incidents, one shared root cause" (rights PostgreSQL gives by itself at CREATE; a daily look that must answer 0 rows). Applied in parts 2, 3, 4 and 6.
-- WHAT WAS STILL SOFT AFTER E300: (1) a browser could still enter the schema, so one wrong grant was enough to open a door; (2) every login could make temporary tables, which a function of the owner may read in place of the real ones;
--   (3) the engine held TRUNCATE, TRIGGER and REFERENCES on some tables it never uses; (4) three chained records could be rewritten with the key of the engine; (5) helper schemas of the platform; (6) nobody was told when a door, a guard or a login changed.
-- ERASING: nothing is erased, no customer row is read. NOT TOUCHED: the doors the engine calls, the Hub and founder roles (they keep their way in, one by one), passwords, keys. Idempotent.

do $sw$ begin
  perform set_config('client_min_messages', 'warning', false);
  perform set_config('lock_timeout', '2s', false);
  perform set_config('statement_timeout', '15min', false);
  if to_regprocedure('public.browser_drift300()') is null or to_regclass('public.org_system_ledger225') is null then raise exception 'E302 comes after E300; nothing was changed'; end if;
end $sw$;
create or replace function pg_temp.e302_ddl(p text) returns void language plpgsql as $h$
begin
  for i in 1..60 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 60 then raise exception 'E302 step refused: % -- because: %', left(p, 140), sqlerrm using errcode = sqlstate; end if;
      perform pg_sleep(0.3);
    end;
  end loop;
end $h$;
do $door$ declare who text; begin
  for i in 1..90 loop
    select string_agg(distinct 'session ' || l.pid, ', ') into who from pg_locks l join pg_class c on c.oid = l.relation
      where l.granted and l.pid <> pg_backend_pid() and l.database = (select oid from pg_database where datname = current_database()) and l.mode in ('AccessExclusiveLock', 'ShareRowExclusiveLock') and c.relnamespace = 'public'::regnamespace;
    exit when who is null;
    perform pg_sleep(0.5);
  end loop;
  if who is not null then raise exception 'E302 was not started: an earlier SQL run is still working in the database: %. Nothing was changed. Run this file again when it has ended, in one place only.', who using errcode = '55P03'; end if;
end $door$;

-- 1) WHAT IS KEPT: a print of every door, the logins that stood at the install, and a chained record of every seal ------------------------------------------------------------------------
select pg_temp.e302_ddl($d$ create table if not exists public.iron_prints302 (door text primary key, h512 text not null check (h512 ~ '^[0-9a-f]{128}$'), owner text not null, seal bigint not null) $d$);
select pg_temp.e302_ddl($d$ create table if not exists public.iron_logins302 (login text primary key, powers text not null, seal bigint not null) $d$);
select pg_temp.e302_ddl($d$ create table if not exists public.iron_seals302 (
  seq bigint primary key check (seq > 0), why text not null check (why in ('install', 'sql_file')), ledger bigint not null, doors int not null check (doors >= 0), changed jsonb not null,
  at timestamptz not null, prev256 text not null, prev512 text not null, h256 text not null check (h256 ~ '^[0-9a-f]{64}$'), h512 text not null check (h512 ~ '^[0-9a-f]{128}$')) $d$);
do $r$ declare t text; begin
  foreach t in array array['iron_prints302', 'iron_logins302', 'iron_seals302'] loop
    perform pg_temp.e302_ddl(format('alter table public.%I enable row level security', t));
    perform pg_temp.e302_ddl(format('alter table public.%I force row level security', t));
  end loop;
end $r$;

-- 2) THE FLOOR: a browser does not even enter the schema; whoever else has a way in today gets it by name first -------------------------------------------------------------------------
do $floor$ declare r record; begin
  for r in select rolname from pg_roles where rolname !~ '^pg_' and rolname not in ('anon', 'authenticated', 'authenticator') and not rolsuper and has_schema_privilege(oid, 'public', 'usage') loop
    perform pg_temp.e302_ddl(format('grant usage on schema public to %I', r.rolname));
  end loop;
  perform pg_temp.e302_ddl('revoke all on schema public from public, anon, authenticated');
  -- no login but the owner makes temporary tables: a function with the rights of the owner can never be shown a false table
  for r in select rolname from pg_roles where rolname ~ '^supabase_' and not rolsuper loop -- the platform's own workers keep theirs
    begin execute format('grant temporary on database %I to %I', current_database(), r.rolname); exception when insufficient_privilege then null; end;
  end loop;
  perform pg_temp.e302_ddl(format('revoke temporary, create on database %I from public, anon, authenticated, service_role', current_database()));
end $floor$;

-- 3) THE ENGINE HOLDS ONLY WHAT IT USES: no emptying, no triggers, no references; and no rewriting of any chained record ------------------------------------------------------------------
create or replace function pg_temp.e302_chains() returns setof oid language sql stable as $f$
  select distinct c.oid from pg_class c join pg_attribute a on a.attrelid = c.oid where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and not a.attisdropped and a.attname in ('prev256', 'prev512', 'prev_hash', 'prev_sha256') $f$;
do $eng$ declare t text; begin
  select string_agg(format('public.%I', relname), ', ') into t from pg_class c where relnamespace = 'public'::regnamespace and relkind in ('r', 'p')
    and (has_table_privilege('service_role', oid, 'truncate') or has_table_privilege('service_role', oid, 'trigger') or has_table_privilege('service_role', oid, 'references'));
  if t is not null then perform pg_temp.e302_ddl('revoke truncate, trigger, references on table ' || t || ' from service_role'); end if;
  select string_agg(o::regclass::text, ', ') into t from pg_temp.e302_chains() o where has_table_privilege('service_role', o, 'update') or has_table_privilege('service_role', o, 'delete');
  if t is not null then perform pg_temp.e302_ddl('revoke update, delete on table ' || t || ' from service_role'); end if;
  -- what PostgreSQL and the platform give by themselves to everything new is taken back once more (E300 did it first; a tool of the platform can give it again)
  perform pg_temp.e302_ddl('alter default privileges in schema public revoke all on functions from public, anon, authenticated');
  perform pg_temp.e302_ddl('alter default privileges in schema public revoke all on tables from public, anon, authenticated');
  perform pg_temp.e302_ddl('alter default privileges in schema public revoke all on sequences from public, anon, authenticated');
  perform pg_temp.e302_ddl('alter default privileges revoke execute on functions from public');
  perform pg_temp.e302_ddl('alter default privileges in schema public revoke truncate, trigger, references on tables from service_role');
end $eng$;

-- 4) THE HELPER SCHEMAS OF THE PLATFORM: we use none of them from a browser. What belongs to the platform itself and can not be closed here is named in the look ---------------------------
do $side$ declare n text; r text; begin
  foreach n in array array['net', 'cron', 'graphql', 'graphql_public', 'pgsodium', 'pgmq', 'supabase_functions', 'supabase_migrations', 'vault', 'cp', 'private'] loop
    continue when to_regnamespace(n) is null;
    foreach r in array array['public', 'anon', 'authenticated'] loop
      begin execute format('revoke all on schema %I from %s', n, r); exception when insufficient_privilege or lock_not_available then null; end;
    end loop;
  end loop;
end $side$;

-- 5) THE DOORS OF THE WATCH ---------------------------------------------------------------------------------------------------------------------------------------------------------------
select pg_temp.e302_ddl($d$
create or replace function public.iron_now302() returns table (door text, h512 text, owner text) language sql stable security definer set search_path = pg_catalog, pg_temp as $f$
  -- the text without the line ends of the database editor; who it runs as and who owns it count too
  select p.oid::regprocedure::text, encode(sha512(convert_to(replace(p.prosrc, E'\r', '') || '|' || p.prosecdef || '|' || p.proowner::regrole || '|' || p.prolang, 'UTF8')), 'hex'), p.proowner::regrole::text
  from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind in ('f', 'p') and p.prosecdef and not exists (select 1 from pg_depend d where d.classid = 'pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e') $f$ $d$);
select pg_temp.e302_ddl($d$
create or replace function public.iron_powers302() returns table (login text, powers text) language sql stable security definer set search_path = pg_catalog, pg_temp as $f$
  select rolname::text, concat_ws(' ', case when rolcanlogin then 'login' end, case when rolsuper then 'superuser' end, case when rolbypassrls then 'past row rules' end, case when rolcreaterole then 'makes roles' end, case when rolreplication then 'replication' end)
  from pg_roles where rolname !~ '^pg_' and (rolcanlogin or rolsuper or rolbypassrls or rolcreaterole or rolreplication) $f$ $d$);
select pg_temp.e302_ddl($d$
create or replace function public.iron_line302(e public.iron_seals302) returns text language sql immutable set search_path = pg_catalog, pg_temp as $f$
  select concat_ws('|', e.seq, e.why, e.ledger, e.doors, e.changed::text, extract(epoch from e.at)) $f$ $d$);
select pg_temp.e302_ddl($d$
create or replace function public.iron_seal302(p_why text) returns bigint language plpgsql security definer set search_path = pg_catalog, public, pg_temp as $f$
declare e public.iron_seals302; l public.iron_seals302; begin
  perform pg_advisory_xact_lock(hashtextextended('iron_seals302', 0));
  select * into l from public.iron_seals302 order by seq desc limit 1;
  select coalesce(jsonb_agg(x.door order by x.door), '[]') into e.changed from (select coalesce(n.door, k.door) as door from public.iron_now302() n full join public.iron_prints302 k on k.door = n.door where n.h512 is distinct from k.h512) x;
  if jsonb_array_length(e.changed) > 200 then e.changed := jsonb_build_object('count', jsonb_array_length(e.changed), 'sha512', encode(sha512(convert_to(e.changed::text, 'UTF8')), 'hex')); end if;
  e.seq := coalesce(l.seq, 0) + 1; e.why := p_why; e.at := clock_timestamp(); e.ledger := coalesce((select max(seq) from public.org_system_ledger225), 0);
  e.prev256 := coalesce(l.h256, repeat('0', 64)); e.prev512 := coalesce(l.h512, repeat('0', 128));
  delete from public.iron_prints302; insert into public.iron_prints302 select n.door, n.h512, n.owner, e.seq from public.iron_now302() n; get diagnostics e.doors = row_count;
  delete from public.iron_logins302; insert into public.iron_logins302 select p.login, p.powers, e.seq from public.iron_powers302() p;
  e.h256 := encode(sha256(convert_to(e.prev256 || E'\n' || public.iron_line302(e), 'UTF8')), 'hex'); e.h512 := encode(sha512(convert_to(e.prev512 || E'\n' || public.iron_line302(e), 'UTF8')), 'hex');
  insert into public.iron_seals302 select e.*;
  return e.seq;
end $f$ $d$);
select pg_temp.e302_ddl($d$
create or replace function public.iron_verify302() returns boolean language sql stable security definer set search_path = pg_catalog, public, pg_temp as $f$
  select coalesce(bool_and(q.good), false) from (select s.h256 = encode(sha256(convert_to(s.prev256 || E'\n' || public.iron_line302(s), 'UTF8')), 'hex')
    and s.h512 = encode(sha512(convert_to(s.prev512 || E'\n' || public.iron_line302(s), 'UTF8')), 'hex')
    and s.prev512 = coalesce(lag(s.h512) over w, repeat('0', 128)) and s.seq = row_number() over w as good from public.iron_seals302 s window w as (order by s.seq)) q $f$ $d$);
-- what is soft now: plain words, no customer, no secret. Empty = iron.
select pg_temp.e302_ddl($d$
create or replace function public.iron_look302() returns setof text language sql stable security definer set search_path = pg_catalog, public, pg_temp as $f$
  select 'the browser wall: ' || b.what from public.browser_drift300() b
  union all select 'a browser may enter the schema: ' || r from unnest(array['anon', 'authenticated']) r where has_schema_privilege(r, 'public', 'usage')
  union all select 'a login may make temporary tables: ' || r from unnest(array['anon', 'authenticated', 'service_role']) r where has_database_privilege(r, current_database(), 'temporary')
  union all select 'the engine may empty or hang rules on a table: ' || relname from pg_class where relnamespace = 'public'::regnamespace and relkind in ('r', 'p') and (has_table_privilege('service_role', oid, 'truncate') or has_table_privilege('service_role', oid, 'trigger'))
  union all select distinct 'the engine may rewrite a chained record: ' || c.relname from pg_class c join pg_attribute a on a.attrelid = c.oid where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and not a.attisdropped
    and a.attname in ('prev256', 'prev512', 'prev_hash', 'prev_sha256') and (has_table_privilege('service_role', c.oid, 'update') or has_table_privilege('service_role', c.oid, 'delete'))
  union all select 'a table without row security: ' || relname from pg_class where relnamespace = 'public'::regnamespace and relkind in ('r', 'p') and not relrowsecurity
  union all select 'a function of the owner without a pinned path: ' || p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef and not exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%')
    and not exists (select 1 from pg_depend d where d.classid = 'pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')
  union all select 'a guard sleeps: ' || evtname from pg_event_trigger where evtenabled = 'D'
  union all select 'a wall sleeps: ' || t.tgname || ' on ' || c.relname from pg_trigger t join pg_class c on c.oid = t.tgrelid where c.relnamespace = 'public'::regnamespace and not t.tgisinternal and t.tgenabled = 'D'
  union all select 'the record of seals does not verify' where not public.iron_verify302()
  union all select 'a login that did not stand at the last seal, or has more power: ' || n.login || ' (' || n.powers || ')' from public.iron_powers302() n left join public.iron_logins302 k on k.login = n.login where k.login is null or k.powers <> n.powers
  union all select 'a door changed and no SQL file wrote its line: ' || coalesce(n.door, k.door) || case when k.door is null then ' (new)' when n.door is null then ' (gone)' else '' end
    from public.iron_now302() n full join public.iron_prints302 k on k.door = n.door where n.h512 is distinct from k.h512
    and not exists (select 1 from public.org_system_ledger225 g where g.kind like '%install%' and g.seq > coalesce((select s.ledger from public.iron_seals302 s order by s.seq desc limit 1), 0)) $f$ $d$);
-- what the engine asks: after a new SQL file (its line stands in the system record) the doors are sealed anew; a change without a line is told and NOT sealed
select pg_temp.e302_ddl($d$
create or replace function public.iron_watch302() returns jsonb language plpgsql security definer set search_path = pg_catalog, public, pg_temp as $f$
declare soft jsonb; last bigint; sealed bigint; begin
  select s.ledger into last from public.iron_seals302 s order by s.seq desc limit 1;
  if exists (select 1 from public.org_system_ledger225 g where g.kind like '%install%' and g.seq > coalesce(last, 0))
    and exists (select 1 from public.iron_now302() n full join public.iron_prints302 k on k.door = n.door where n.h512 is distinct from k.h512) then
    -- a login that came at the same moment is told first; only the doors belong to an SQL file
    if not exists (select 1 from public.iron_look302() w where w like 'a login%') then sealed := public.iron_seal302('sql_file'); end if;
  end if;
  select coalesce(jsonb_agg(w), '[]') into soft from (select w from public.iron_look302() w order by 1 limit 40) z;
  return jsonb_build_object('ok', jsonb_array_length(soft) = 0, 'soft', soft, 'sealed', sealed, 'doors', (select count(*) from public.iron_prints302));
end $f$ $d$);
select pg_temp.e302_ddl($d$
create or replace function public.iron_wall302() returns trigger language plpgsql set search_path = pg_catalog, pg_temp as $f$ begin
  raise exception 'E302 refused: the record of seals is only added to' using errcode = 'P0E32'; end $f$ $d$);
select pg_temp.e302_ddl('drop trigger if exists iron_wall302 on public.iron_seals302');
select pg_temp.e302_ddl('create trigger iron_wall302 before update or delete or truncate on public.iron_seals302 for each statement execute function public.iron_wall302()');
select pg_temp.e302_ddl('alter table public.iron_seals302 enable always trigger iron_wall302');

-- 6) THE RIGHTS: the engine may ask, and nothing else -----------------------------------------------------------------------------------------------------------------------------------
select pg_temp.e302_ddl('revoke all on table public.iron_prints302, public.iron_logins302, public.iron_seals302 from public, anon, authenticated, service_role');
select pg_temp.e302_ddl('revoke all on function public.iron_now302(), public.iron_powers302(), public.iron_line302(public.iron_seals302), public.iron_seal302(text), public.iron_verify302(), public.iron_look302(), public.iron_watch302(), public.iron_wall302() from public, anon, authenticated, service_role');
select pg_temp.e302_ddl('grant execute on function public.iron_watch302() to service_role');

-- 7) THE LINE IN THE SYSTEM RECORD, THEN THE FIRST SEAL -----------------------------------------------------------------------------------------------------------------------------------
do $line$ begin
  if not exists (select 1 from public.org_system_ledger225 where kind = 'irondoors.install') then perform public.org_ledger_append225('irondoors.install', 'E302', jsonb_build_object('layers', 6)); end if;
  perform public.iron_seal302('install');
end $line$;

-- 8) THE TEST: every attack is made and rolled back --------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e302_ok(p boolean, w text) returns void language plpgsql as $$ begin if p is not true then raise exception 'E302 selftest failed: %', w; end if; end $$;
create or replace function pg_temp.e302_seen(p_attack text, p_word text) returns void language plpgsql as $$
declare seen boolean; begin
  begin execute p_attack; select exists (select 1 from public.iron_look302() w where w like p_word) into seen; raise exception 'E302 roll back';
  exception when raise_exception then if sqlerrm <> 'E302 roll back' then raise; end if; end;
  perform pg_temp.e302_ok(seen, 'the watch sees it: ' || p_word);
end $$;
create or replace function pg_temp.e302_no(p_role text, p_sql text, p_what text) returns void language plpgsql as $$
declare refused boolean := false; begin
  begin execute format('set local role %I', p_role); execute p_sql; raise exception 'E302 it went through';
  exception when insufficient_privilege then refused := true; when raise_exception then refused := false; end;
  perform pg_temp.e302_ok(refused, 'REFUSED: ' || p_what);
end $$;
do $t$ declare soft text; begin
  -- what this file itself closes must be closed; anything older that is soft on his database is named by CHECK_E302, it does not stop the run
  select string_agg(w, '; ') into soft from (select w from public.iron_look302() w where w ~ '^(the engine may|the record|a door changed|a login|a browser may)' limit 12) z;
  perform pg_temp.e302_ok(soft is null, 'something is still soft: ' || coalesce(soft, ''));
  perform pg_temp.e302_ok(public.iron_verify302(), 'the record of seals verifies');
  perform pg_temp.e302_no('authenticated', 'select count(*) from public.org_system_ledger225', 'a signed-in browser reads nothing');
  perform pg_temp.e302_no('anon', 'select public.iron_watch302()', 'a visitor asks nothing');
  perform pg_temp.e302_no('service_role', 'create temporary table e302_false (x int)', 'the engine makes no false table');
  perform pg_temp.e302_no('service_role', 'select public.iron_seal302(''install'')', 'the engine can not seal');
  perform pg_temp.e302_no('service_role', 'delete from public.iron_seals302', 'the engine can not touch the record');
  -- a new door, a new login and an opened floor are tried in docs/cursor-work/server/iron-attack: an SQL file for his database makes no such thing, not even to roll it back
  perform pg_temp.e302_seen('alter function public.iron_line302(public.iron_seals302) security definer', 'a door changed%iron_line302%');
  perform pg_temp.e302_seen('alter function public.iron_verify302() security invoker', 'a door changed%iron_verify302%(gone)');
  perform pg_temp.e302_seen('alter table public.iron_seals302 disable trigger iron_wall302', 'a wall sleeps: iron_wall302%');
  perform pg_temp.e302_ok(jsonb_typeof(public.iron_watch302() -> 'soft') = 'array', 'the watch answers');
end $t$;
select 'E302 installed' as done, public.iron_watch302() as watch;
