
-- E232 (phase BL-AWAM-ORG sub-phase ORG-S3, SIDE: AWAM main line; his 12 Dec 2026 20:49 PKT word: WHO SET THE ROLE MUST COME WITH NO FAKE DATA; his 22:32 word: START THE NEXT PHASE, THE WORLD'S ADVANCED CODE, GIVE IT TO THE GATES).
-- =================================================================================================================================================================================
-- WHY AN EXTENSION: E224 and E231 are installed on his live database; the member history of E224 records WHAT changed and WHEN, never WHO made the change. This file adds the WHO, on top, and changes no old row.
-- SCHEMA-FIRST: read before writing: E224 (org_member_events224 append-only with ENABLE ALWAYS guards and forced RLS, org_members_history224 that never blocks a people change, org_members_as_of224, org_role_timeline224, org_member_revoke224),
--   E231 (the live-text edit of org_member_revoke224 and its DDL guard that demands the refused line, section 18b: read rows as JSON so a live table shape can not break a function), E225 (org_ledger_append225, the system ledger).
-- E-SERIES-READ: E224 (the member history table and trigger, the append-only walls, the rolled-back selftest that skips when the live schema refuses fake rows), E225 (org_ledger_append225: the SHA-256 AND SHA-512 double chain for the install line),
--   E226 (the DDL guard as an event trigger that refuses an old body), E231 (the edit of a live function text with pg_get_functiondef that stops when the body is unknown; the census that must be empty; rows read as JSON).
-- ADVANCE-RESEARCH: [BL-AWAM-ORG] ORG-S3 who set the role. Web search of 12 Dec 2026 (result list only, no page read, nothing quoted): the PostgreSQL lists discuss the application-level user in an audit trigger through a transaction-local setting
--   and adding the database role to audit rows. Applied here as: a transaction-local setting written ONLY by the Org doors, bound to the organisation, cleared right after the change, the actor accepted only when he is a member of that organisation,
--   and the database role kept beside it. Not applied: a signature per history row (the chain line of the door already carries the action).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E232.sql
-- WHAT THIS FILE DOES (ORG-162..166): (1) org_member_events224 gets actor, actor_email, via (the door) and db_role; old rows stay empty = not recorded, nothing is invented; (2) org_actor_set232 and org_actor_clear232, the only writers of the
--   transaction setting anexo.org_actor (organisation:person) and anexo.org_door; (3) the history trigger keeps every old behaviour and adds the WHO only when the setting names THIS organisation and a person who is one of its members;
--   (4) org_member_revoke224 (live text) names its actor around its one people change; (5) org_members_as_of224 and org_role_timeline224 answer set_by, set_by_known and via beside every old key; (6) a census that must be empty, a DDL guard,
--   an install line on the system ledger, a rolled-back selftest with refusals. A change that did not come through an Org door shows as not recorded. NO fake name, ever.

do $pre$
begin
  if to_regclass('public.org_member_events224') is null or to_regprocedure('public.org_member_revoke224(uuid, uuid, text, uuid, text)') is null or to_regprocedure('public.org_members_as_of224(uuid, timestamptz)') is null then
    raise exception 'E232 needs E224 first (org_member_events224, org_member_revoke224, org_members_as_of224); run the SQL line again after it';
  end if;
  if position('refused:member.revoke' in pg_get_functiondef('public.org_member_revoke224(uuid, uuid, text, uuid, text)'::regprocedure)) = 0 then
    raise exception 'E232 needs E231 first (the revoke door with its refused line); run the SQL line again after it';
  end if;
end
$pre$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE FOUR NEW COLUMNS. Adding a column does not touch a row (the append-only triggers guard UPDATE and DELETE of rows). The door name is a closed shape.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
alter table public.org_member_events224 add column if not exists actor uuid;
alter table public.org_member_events224 add column if not exists actor_email text;
alter table public.org_member_events224 add column if not exists via text;
alter table public.org_member_events224 add column if not exists db_role text;
do $c$
begin
  if not exists (select 1 from pg_constraint where conname = 'org_member_events224_via_shape232') then
    alter table public.org_member_events224 add constraint org_member_events224_via_shape232 check (via is null or via ~ '^[a-z][a-zA-Z0-9_.]{2,59}$');
  end if;
  if not exists (select 1 from pg_constraint where conname = 'org_member_events224_actor_needs_via232') then
    alter table public.org_member_events224 add constraint org_member_events224_actor_needs_via232 check (actor is null or via is not null);
  end if;
end
$c$;
alter table public.org_member_events224 force row level security;
alter table public.org_member_events224 enable always trigger org_events_no_change224;
alter table public.org_member_events224 enable always trigger org_events_no_truncate224;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE ONLY WRITERS OF THE SETTING. Transaction-local (it ends with the transaction), bound to ONE organisation, refused for a door name outside the closed shape. Nobody from outside may run them:
--    they are called by the Org doors, which run as the owner.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_actor_set232(p_org uuid, p_actor uuid, p_door text) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if p_org is null or p_actor is null or p_door is null or p_door !~ '^[a-z][a-zA-Z0-9_.]{2,59}$' then
    raise exception 'E232: org_actor_set232 refused (an organisation, a person and a door name of the closed shape are needed)' using errcode = '22023';
  end if;
  perform set_config('anexo.org_actor', p_org::text || ':' || p_actor::text, true);
  perform set_config('anexo.org_door', p_door, true);
end;
$$;
create or replace function public.org_actor_clear232() returns void
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  perform set_config('anexo.org_actor', '', true);
  perform set_config('anexo.org_door', '', true);
end;
$$;
revoke all on function public.org_actor_set232(uuid, uuid, text) from public, anon, authenticated, service_role;
revoke all on function public.org_actor_clear232() from public, anon, authenticated, service_role;

-- the pure decision: what the setting says for THIS organisation (null when it is empty, malformed or names another organisation)
create or replace function public.org_actor_pure232(p_setting text, p_org uuid) returns uuid
language plpgsql immutable set search_path = public, pg_temp as $$
declare a text; b text;
begin
  if p_setting is null or p_org is null or p_setting !~ '^[0-9a-f-]{36}:[0-9a-f-]{36}$' then return null; end if;
  a := split_part(p_setting, ':', 1); b := split_part(p_setting, ':', 2);
  if a <> p_org::text then return null; end if;
  begin return b::uuid; exception when others then return null; end;
end;
$$;
revoke all on function public.org_actor_pure232(text, uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE HISTORY TRIGGER. Every old behaviour is kept (same events, same skip of a change that is not part of the history, never blocks a people change). New: the WHO, only when it is true.
--    The person is accepted only when the setting names this organisation AND that person is a member row of it (looked up by the two key columns; a fault in the lookup only leaves the name empty).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_members_history224() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare n jsonb; o jsonb; r jsonb; who uuid; who_mail text; door text; dbr text;
begin
  begin
    if tg_op = 'DELETE' then r := to_jsonb(old); else r := to_jsonb(new); end if;
    if tg_op = 'UPDATE' then
      o := to_jsonb(old); n := to_jsonb(new);
      if (o -> 'role') is not distinct from (n -> 'role') and (o -> 'status') is not distinct from (n -> 'status') and (o -> 'department') is not distinct from (n -> 'department')
         and (o -> 'mfa') is not distinct from (n -> 'mfa') and (o -> 'email') is not distinct from (n -> 'email') then
        return new;
      end if;
    end if;
    if (r ->> 'org_id') is not null and (r ->> 'user_id') is not null then
      begin
        who := public.org_actor_pure232(nullif(current_setting('anexo.org_actor', true), ''), (r ->> 'org_id')::uuid);
        door := nullif(current_setting('anexo.org_door', true), '');
        if who is not null and door is not null and door ~ '^[a-z][a-zA-Z0-9_.]{2,59}$' then
          select to_jsonb(m) ->> 'email' into who_mail from public.org_members m where m.org_id = (r ->> 'org_id')::uuid and m.user_id = who limit 1; -- the two key columns by name (indexed), the e-mail as JSON
          if not found then who := null; who_mail := null; door := null; end if;
        else
          who := null; door := null;
        end if;
        dbr := left(coalesce(nullif(current_setting('role', true), ''), session_user::text), 60);
      exception when others then
        who := null; who_mail := null; door := null;
      end;
      insert into public.org_member_events224 (org_id, user_id, op, email, role, status, department, mfa, actor, actor_email, via, db_role)
      values ((r ->> 'org_id')::uuid, (r ->> 'user_id')::uuid, lower(tg_op), r ->> 'email', lower(r ->> 'role'), lower(coalesce(r ->> 'status', 'active')), r ->> 'department', (r ->> 'mfa')::boolean, who, who_mail, door, dbr);
    end if;
  exception when others then
    raise warning 'E224: member history row not written (%): the people change goes through', sqlerrm;
  end;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;
alter table public.org_members enable always trigger org_members_history224;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE REVOKE DOOR NAMES ITS ACTOR. Its live text gets one statement before and one after its single people change. Idempotent; stops when the body is not the one this file understands.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $patch$
declare src text; anchor text := 'update public.org_members set status = ''revoked'' where org_id = p_org and user_id = p_target;';
begin
  src := pg_get_functiondef('public.org_member_revoke224(uuid, uuid, text, uuid, text)'::regprocedure);
  if position('org_actor_set232' in src) > 0 then
    return;
  end if;
  if (length(src) - length(replace(src, anchor, ''))) / length(anchor) <> 1 then
    raise exception 'E232: org_member_revoke224 is not the body this file understands (its one people change is not there exactly once); nothing was changed';
  end if;
  src := replace(src, anchor, 'perform public.org_actor_set232(p_org, p_actor, ''org.members.revoke'');' || chr(10) || '  ' || anchor || chr(10) || '  perform public.org_actor_clear232();');
  execute src;
end
$patch$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. THE TWO READERS. Every old key stays (PARITY: checked in the selftest); new keys: set_by (the e-mail of the person who made the change, or null), set_by_id, set_by_known, via.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_members_as_of224(p_org uuid, p_at timestamptz) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'as_of', p_at,
    'known_since', (select min(e.changed_at) from public.org_member_events224 e where e.org_id = p_org),
    'complete', coalesce(p_at >= (select min(e.changed_at) from public.org_member_events224 e where e.org_id = p_org), false),
    'members', coalesce((select jsonb_agg(jsonb_build_object('user_id', x.user_id, 'email', x.email, 'role', x.role, 'status', x.status, 'department', x.department, 'mfa', x.mfa,
                                                              'active', x.status not in ('revoked', 'removed', 'suspended'), 'since', x.changed_at,
                                                              'set_by', x.actor_email, 'set_by_id', x.actor, 'set_by_known', x.actor is not null, 'via', x.via, 'op', x.op) order by x.email nulls last, x.user_id)
                           from (select distinct on (e.user_id) e.* from public.org_member_events224 e
                                  where e.org_id = p_org and e.changed_at <= p_at order by e.user_id, e.changed_at desc, e.id desc) x
                          where x.op <> 'delete'), '[]'::jsonb));
$$;
create or replace function public.org_role_timeline224(p_org uuid, p_user uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_agg(jsonb_build_object('at', e.changed_at, 'op', e.op, 'role', e.role, 'status', e.status, 'department', e.department, 'mfa', e.mfa, 'email', e.email,
                                               'set_by', e.actor_email, 'set_by_id', e.actor, 'set_by_known', e.actor is not null, 'via', e.via) order by e.changed_at, e.id), '[]'::jsonb)
    from public.org_member_events224 e where e.org_id = p_org and e.user_id = p_user;
$$;
revoke all on function public.org_members_as_of224(uuid, timestamptz) from public, anon, authenticated;
revoke all on function public.org_role_timeline224(uuid, uuid) from public, anon, authenticated;
grant execute on function public.org_members_as_of224(uuid, timestamptz) to service_role;
grant execute on function public.org_role_timeline224(uuid, uuid) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. CENSUS (must be empty, the INVARIANT of this file): a history row that names a person who never was a member of that organisation, or a person without a door. One row = a DRIFT.
--    And a plain count for the screen of the owner: how many changes since this file have a name and how many do not (information, not a fault).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_actor_drift232() returns table (event_id bigint, org_id uuid, why text)
language sql stable security definer set search_path = public, pg_temp as $$
  select e.id, e.org_id, 'the named person never was a member of this organisation'
    from (select * from public.org_member_events224 where actor is not null order by id desc limit 5000) e
   where not exists (select 1 from public.org_member_events224 k where k.org_id = e.org_id and k.user_id = e.actor)
  union all
  select e.id, e.org_id, 'a person is named without a door'
    from (select * from public.org_member_events224 where actor is not null order by id desc limit 5000) e
   where e.via is null;
$$;
create or replace function public.org_actor_counts232(p_org uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('named', count(*) filter (where e.actor is not null), 'not_recorded', count(*) filter (where e.actor is null and e.op <> 'snapshot'), 'snapshot', count(*) filter (where e.op = 'snapshot'))
    from public.org_member_events224 e where e.org_id = p_org;
$$;
revoke all on function public.org_actor_drift232() from public, anon, authenticated;
revoke all on function public.org_actor_counts232(uuid) from public, anon, authenticated;
grant execute on function public.org_actor_drift232() to service_role;
grant execute on function public.org_actor_counts232(uuid) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6b. THE SEAL CHAIN OF THE MEMBER HISTORY (SHA-256 AND SHA-512). The table is append-only by its walls; the seal makes that provable: every new row carries the seal of the row before it
--     (per organisation, under a lock), so a removed, reordered or rewritten row is found by one call. Rows older than this file have no seal and are reported as "before the seal", never as sealed.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
alter table public.org_member_events224 add column if not exists prev_seal text;
alter table public.org_member_events224 add column if not exists seal text;
alter table public.org_member_events224 add column if not exists seal512 text;
do $c$
begin
  if not exists (select 1 from pg_constraint where conname = 'org_member_events224_seal_shape232') then
    alter table public.org_member_events224 add constraint org_member_events224_seal_shape232
      check ((seal is null and seal512 is null and prev_seal is null) or (seal ~ '^[0-9a-f]{64}$' and seal512 ~ '^[0-9a-f]{128}$' and prev_seal is not null and (prev_seal = '' or prev_seal ~ '^[0-9a-f]{64}$')));
  end if;
end
$c$;
create index if not exists org_member_events224_org_id_idx232 on public.org_member_events224 (org_id, id);

-- the canonical text of one history row (every field that matters, a separator that can not be typed, the time in UTC to the microsecond)
create or replace function public.org_member_event_text232(p_id bigint, p_org uuid, p_user uuid, p_op text, p_email text, p_role text, p_status text, p_department text, p_mfa boolean,
                                                           p_actor uuid, p_actor_email text, p_via text, p_db_role text, p_at timestamptz) returns text
language sql stable set search_path = public, pg_temp as $$
  select concat_ws(chr(31), 'anexo-org-member-event-v1', p_id::text, coalesce(p_org::text, ''), coalesce(p_user::text, ''), coalesce(p_op, ''), coalesce(p_email, ''), coalesce(p_role, ''), coalesce(p_status, ''),
                   coalesce(p_department, ''), coalesce(p_mfa::text, ''), coalesce(p_actor::text, ''), coalesce(p_actor_email, ''), coalesce(p_via, ''), coalesce(p_db_role, ''),
                   to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US'));
$$;
revoke all on function public.org_member_event_text232(bigint, uuid, uuid, text, text, text, text, text, boolean, uuid, text, text, text, timestamptz) from public, anon, authenticated;

-- the sealer: BEFORE INSERT, under one lock per organisation. If sealing itself faults the row is still written (without a seal) and the verifier reports it: a history row is never lost for a seal.
create or replace function public.org_member_events_seal232() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare prev text; txt text;
begin
  begin
    perform pg_advisory_xact_lock(hashtextextended('org_member_events:' || coalesce(new.org_id::text, '-'), 0));
    select e.seal into prev from public.org_member_events224 e where e.org_id = new.org_id and e.seal is not null order by e.id desc limit 1;
    prev := coalesce(prev, '');
    txt := public.org_member_event_text232(new.id, new.org_id, new.user_id, new.op, new.email, new.role, new.status, new.department, new.mfa, new.actor, new.actor_email, new.via, new.db_role, new.changed_at);
    new.prev_seal := prev;
    new.seal := encode(sha256(convert_to(prev || chr(30) || txt, 'UTF8')), 'hex');
    new.seal512 := encode(sha512(convert_to(prev || chr(30) || txt, 'UTF8')), 'hex');
  exception when others then
    new.prev_seal := null; new.seal := null; new.seal512 := null;
    raise warning 'E232: member history row written without a seal (%)', sqlerrm;
  end;
  return new;
end;
$$;
drop trigger if exists org_member_events_seal232 on public.org_member_events224;
create trigger org_member_events_seal232 before insert on public.org_member_events224 for each row execute function public.org_member_events_seal232();
alter table public.org_member_events224 enable always trigger org_member_events_seal232;
revoke all on function public.org_member_events_seal232() from public, anon, authenticated, service_role;

-- the verifier: walks the sealed rows of one organisation in order and recomputes both hashes; a row without a seal AFTER the first sealed row is a fault
create or replace function public.org_member_events_verify232(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare e record; prev text := ''; started boolean := false; n bigint := 0; before bigint := 0; txt text;
begin
  for e in select * from public.org_member_events224 k where k.org_id = p_org order by k.id loop
    if e.seal is null then
      if started then return jsonb_build_object('ok', false, 'sealed', n, 'before_seal', before, 'first_bad', e.id, 'why', 'a row without a seal after the seal began'); end if;
      before := before + 1;
      continue;
    end if;
    started := true;
    txt := public.org_member_event_text232(e.id, e.org_id, e.user_id, e.op, e.email, e.role, e.status, e.department, e.mfa, e.actor, e.actor_email, e.via, e.db_role, e.changed_at);
    if e.prev_seal is distinct from prev then return jsonb_build_object('ok', false, 'sealed', n, 'before_seal', before, 'first_bad', e.id, 'why', 'the link to the row before is broken (a row was removed or reordered)'); end if;
    if e.seal is distinct from encode(sha256(convert_to(prev || chr(30) || txt, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'sealed', n, 'before_seal', before, 'first_bad', e.id, 'why', 'SHA-256 does not match the row'); end if;
    if e.seal512 is distinct from encode(sha512(convert_to(prev || chr(30) || txt, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'sealed', n, 'before_seal', before, 'first_bad', e.id, 'why', 'SHA-512 does not match the row'); end if;
    prev := e.seal; n := n + 1;
  end loop;
  return jsonb_build_object('ok', true, 'sealed', n, 'before_seal', before, 'head', nullif(prev, ''));
end;
$$;
revoke all on function public.org_member_events_verify232(uuid) from public, anon, authenticated;
grant execute on function public.org_member_events_verify232(uuid) to service_role;

-- the seal DRIFT census (must be empty): the organisations of the newest 2,000 sealed rows whose history no longer verifies
create or replace function public.org_member_seal_drift232() returns table (org_id uuid, first_bad bigint, why text)
language sql stable security definer set search_path = public, pg_temp as $$
  select o.org_id, (v.j ->> 'first_bad')::bigint, v.j ->> 'why'
    from (select distinct k.org_id from (select org_id from public.org_member_events224 where seal is not null order by id desc limit 2000) k limit 200) o,
         lateral (select public.org_member_events_verify232(o.org_id) as j) v
   where not (v.j ->> 'ok')::boolean;
$$;
revoke all on function public.org_member_seal_drift232() from public, anon, authenticated;
grant execute on function public.org_member_seal_drift232() to service_role;

-- everything one person changed in a company's people, newest first (for the owner who asks "what did this admin do")
create or replace function public.org_actor_activity232(p_org uuid, p_actor uuid, p_limit integer default 100) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_agg(jsonb_build_object('at', e.changed_at, 'user_id', e.user_id, 'email', e.email, 'op', e.op, 'role', e.role, 'status', e.status, 'via', e.via) order by e.id desc), '[]'::jsonb)
    from (select * from public.org_member_events224 k where k.org_id = p_org and k.actor = p_actor order by k.id desc limit least(greatest(coalesce(p_limit, 100), 1), 500)) e;
$$;
revoke all on function public.org_actor_activity232(uuid, uuid, integer) from public, anon, authenticated;
grant execute on function public.org_actor_activity232(uuid, uuid, integer) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6c. THE ROLE DOOR (the change that "who set the role" is about). ONE transaction like the E224 doors: chain lock, kill switch, the caller's role checked in the database, a closed list of roles,
--     the owner is never touched here, making or unmaking an admin needs the owner, an INSIDER BRAKE (ten role changes by one person in ten minutes; the next is refused, one alert, ONE refused line),
--     the people change with its actor named, the chain line. A business refusal is answered as data, never raised. The column may be text or a database enum on the live table: the writer finds out.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_member_col_set232(p_org uuid, p_target uuid, p_col text, p_val text) returns integer
language plpgsql security definer set search_path = public, pg_temp as $$
declare typ text; kind "char"; label text; n integer;
begin
  if p_col not in ('role', 'status') then raise exception 'E232: org_member_col_set232 refused (only role and status)' using errcode = '22023'; end if;
  select format_type(a.atttypid, a.atttypmod), ty.typtype into typ, kind from pg_attribute a join pg_type ty on ty.oid = a.atttypid
   where a.attrelid = 'public.org_members'::regclass and a.attname = p_col and not a.attisdropped;
  if typ is null then return -1; end if;
  label := p_val;
  if kind = 'e' then
    select en.enumlabel into label from pg_enum en join pg_attribute a on a.atttypid = en.enumtypid
     where a.attrelid = 'public.org_members'::regclass and a.attname = p_col and lower(en.enumlabel) = lower(p_val) limit 1;
    if label is null then return -1; end if;
  end if;
  execute format('update public.org_members set %I = $1::%s where org_id = $2 and user_id = $3', p_col, typ) using label, p_org, p_target;
  get diagnostics n = row_count;
  return n;
end;
$$;
revoke all on function public.org_member_col_set232(uuid, uuid, text, text) from public, anon, authenticated, service_role;

create or replace function public.org_member_role_set232(p_org uuid, p_actor uuid, p_actor_label text, p_target uuid, p_role text, p_ip text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare a text; t text; nr text := lower(btrim(coalesce(p_role, ''))); n integer; burst integer; who text := coalesce(nullif(p_actor_label, ''), p_actor::text);
begin
  perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || coalesce(p_org::text, '-'), 0));
  if not public.org_writes_ok224(p_org) then return jsonb_build_object('ok', false, 'error', 'org_writes_disabled'); end if;
  if nr not in ('admin', 'member', 'viewer') then return jsonb_build_object('ok', false, 'error', 'role_not_offered'); end if;
  a := public.org_role224(p_org, p_actor);
  t := public.org_role224(p_org, p_target);
  if t is null then return jsonb_build_object('ok', false, 'error', 'not_a_member'); end if;
  if p_actor = p_target then return jsonb_build_object('ok', false, 'error', 'self'); end if;
  if a is null or a not in ('owner', 'admin') then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  if t = 'owner' then return jsonb_build_object('ok', false, 'error', 'owner_protected'); end if;
  if (t = 'admin' or nr = 'admin') and a <> 'owner' then return jsonb_build_object('ok', false, 'error', 'admin_needs_owner'); end if;
  if t = nr then return jsonb_build_object('ok', true, 'changed', 0, 'same', true, 'role', nr); end if;
  -- INSIDER BRAKE
  select count(*) into burst from public.org_audit_chain c
   where c.org_id is not distinct from p_org and c.action = 'member.role' and c.actor = who and c.created_at > clock_timestamp() - interval '10 minutes';
  if burst >= 10 then
    perform public.org_anomaly_open224(p_org, 'role_burst', 'high', who, format('%s roles were changed in ten minutes; the next change was refused', burst));
    if not exists (select 1 from public.org_audit_chain c where c.org_id is not distinct from p_org and c.action = 'refused:member.role' and c.actor = who and c.created_at > clock_timestamp() - interval '10 minutes') then
      perform public.org_chain_append(who, 'refused:member.role', p_target::text, p_ip, p_org);
    end if;
    return jsonb_build_object('ok', false, 'error', 'role_burst');
  end if;
  perform public.org_actor_set232(p_org, p_actor, 'org.members.setRole');
  n := public.org_member_col_set232(p_org, p_target, 'role', nr);
  perform public.org_actor_clear232();
  if n < 0 then return jsonb_build_object('ok', false, 'error', 'role_not_offered'); end if;
  if n = 0 then return jsonb_build_object('ok', false, 'error', 'not_a_member'); end if;
  perform public.org_chain_append(who, 'member.role', p_target::text || ' ' || t || '>' || nr, p_ip, p_org);
  return jsonb_build_object('ok', true, 'changed', n, 'from', t, 'role', nr);
end;
$$;
revoke all on function public.org_member_role_set232(uuid, uuid, text, uuid, text, text) from public, anon, authenticated;
grant execute on function public.org_member_role_set232(uuid, uuid, text, uuid, text, text) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. SELFTEST (rolled back; every write is undone with SQLSTATE P0E32). REFUSALS first, then the true name, then the cases that must stay "not recorded", the seal and the role door.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $$
declare
  o uuid := gen_random_uuid(); o2 uuid := gen_random_uuid(); own uuid := gen_random_uuid(); adm uuid := gen_random_uuid(); m1 uuid := gen_random_uuid(); m2 uuid := gen_random_uuid(); m3 uuid := gen_random_uuid();
  m4 uuid := gen_random_uuid(); stranger uuid := gen_random_uuid();
  r jsonb; e record; seeded boolean := true; refused boolean; x jsonb; v jsonb; i integer; n1 bigint; n2 bigint;
begin
  -- pure decision, no data needed
  if public.org_actor_pure232(o::text || ':' || own::text, o) is distinct from own then raise exception 'E232 selftest: the pure decision does not read a good setting'; end if;
  if public.org_actor_pure232(o2::text || ':' || own::text, o) is not null then raise exception 'E232 selftest: a setting for another organisation was accepted'; end if;
  if public.org_actor_pure232('rubbish', o) is not null or public.org_actor_pure232('', o) is not null or public.org_actor_pure232(null, o) is not null then raise exception 'E232 selftest: a malformed setting was accepted'; end if;
  -- REFUSAL: a door name outside the closed shape, a missing person, a column outside the closed list
  refused := false;
  begin perform public.org_actor_set232(o, own, 'Robert''); drop table x;--'); exception when sqlstate '22023' then refused := true; end;
  if not refused then raise exception 'E232 selftest: no refusal of a bad door name'; end if;
  refused := false;
  begin perform public.org_actor_set232(o, null, 'org.members.revoke'); exception when sqlstate '22023' then refused := true; end;
  if not refused then raise exception 'E232 selftest: no refusal of a missing person'; end if;
  refused := false;
  begin perform public.org_member_col_set232(o, own, 'email', 'x'); exception when sqlstate '22023' then refused := true; end;
  if not refused then raise exception 'E232 selftest: no refusal of a column outside role and status'; end if;
  begin
    begin
      insert into public.org_members (org_id, user_id, email, role, status) values (o, own, 'own@selftest.invalid', 'owner', 'active'), (o, adm, 'adm@selftest.invalid', 'admin', 'active'),
        (o, m1, 'm1@selftest.invalid', 'member', 'active'), (o, m2, 'm2@selftest.invalid', 'member', 'active'), (o, m3, 'm3@selftest.invalid', 'member', 'active'), (o, m4, 'm4@selftest.invalid', 'member', 'active');
    exception when foreign_key_violation or not_null_violation or check_violation or undefined_column or datatype_mismatch or invalid_text_representation or unique_violation then
      seeded := false;
      raise notice 'E232 selftest: fake rows refused by this schema (%): the who-set-it rules are checked by CHECK_E232 only', sqlerrm;
    end;
    if seeded then
      -- a plain insert has no name, and every new row is sealed
      if exists (select 1 from public.org_member_events224 k where k.org_id = o and k.actor is not null) then raise exception 'E232 selftest: an insert without a door got a name'; end if;
      if exists (select 1 from public.org_member_events224 k where k.org_id = o and k.seal is null) then raise exception 'E232 selftest: a new history row has no seal'; end if;
      -- the revoke door: the owner revokes m1, the history names the owner and the door
      r := public.org_member_revoke224(o, own, 'own@selftest.invalid', m1, null);
      if not coalesce((r ->> 'ok')::boolean, false) then raise exception 'E232 selftest: the revoke door did not answer ok: %', r; end if;
      select * into e from public.org_member_events224 k where k.org_id = o and k.user_id = m1 order by k.id desc limit 1;
      if e.actor is distinct from own or e.actor_email is distinct from 'own@selftest.invalid' or e.via is distinct from 'org.members.revoke' or e.status is distinct from 'revoked' then
        raise exception 'E232 selftest: the revoke was not recorded with its true name (actor %, mail %, via %, status %)', e.actor, e.actor_email, e.via, e.status;
      end if;
      if e.db_role is null then raise exception 'E232 selftest: the database role was not kept'; end if;
      -- the setting is cleared after the door: a change made afterwards in the SAME transaction has no name
      update public.org_members set status = 'suspended' where org_id = o and user_id = m2;
      select * into e from public.org_member_events224 k where k.org_id = o and k.user_id = m2 order by k.id desc limit 1;
      if e.actor is not null or e.via is not null then raise exception 'E232 selftest: a change after the door inherited the name of the door'; end if;
      -- a setting that names ANOTHER organisation gives no name
      perform public.org_actor_set232(o2, own, 'org.members.revoke');
      update public.org_members set status = 'active' where org_id = o and user_id = m2;
      perform public.org_actor_clear232();
      select * into e from public.org_member_events224 k where k.org_id = o and k.user_id = m2 order by k.id desc limit 1;
      if e.actor is not null then raise exception 'E232 selftest: a setting of another organisation named a person here'; end if;
      -- a stranger (not a member of this organisation) gives no name
      perform public.org_actor_set232(o, stranger, 'org.members.revoke');
      update public.org_members set status = 'suspended' where org_id = o and user_id = m2;
      perform public.org_actor_clear232();
      select * into e from public.org_member_events224 k where k.org_id = o and k.user_id = m2 order by k.id desc limit 1;
      if e.actor is not null then raise exception 'E232 selftest: a stranger was named'; end if;
      -- a malformed setting gives no name
      perform set_config('anexo.org_actor', 'not-a-setting', true); perform set_config('anexo.org_door', 'org.members.revoke', true);
      update public.org_members set status = 'active' where org_id = o and user_id = m2;
      perform public.org_actor_clear232();
      select * into e from public.org_member_events224 k where k.org_id = o and k.user_id = m2 order by k.id desc limit 1;
      if e.actor is not null then raise exception 'E232 selftest: a malformed setting named a person'; end if;
      -- the readers: PARITY of the old keys, and the new ones
      x := (select y from jsonb_array_elements(public.org_members_as_of224(o, clock_timestamp()) -> 'members') y where (y ->> 'user_id')::uuid = m1);
      if not (x ? 'user_id' and x ? 'email' and x ? 'role' and x ? 'status' and x ? 'department' and x ? 'mfa' and x ? 'active' and x ? 'since') then raise exception 'E232 selftest: PARITY broken, an old key of who-was-who is gone: %', x; end if;
      if (x ->> 'set_by') is distinct from 'own@selftest.invalid' or not (x ->> 'set_by_known')::boolean or (x ->> 'via') is distinct from 'org.members.revoke' then raise exception 'E232 selftest: who-was-who does not name who set it: %', x; end if;
      x := (select y from jsonb_array_elements(public.org_members_as_of224(o, clock_timestamp()) -> 'members') y where (y ->> 'user_id')::uuid = m2);
      if (x ->> 'set_by') is not null or (x ->> 'set_by_known')::boolean then raise exception 'E232 selftest: a change without a door shows a name: %', x; end if;
      if jsonb_array_length(public.org_role_timeline224(o, m1)) <> 2 or (public.org_role_timeline224(o, m1) -> 1 ->> 'set_by') is distinct from 'own@selftest.invalid' then raise exception 'E232 selftest: the timeline of one person does not name who set it'; end if;
      -- THE ROLE DOOR. REFUSALS as data: a member may not, nobody changes himself, the owner is protected, an admin can not make an admin, a role outside the list, a person who is not a member
      r := public.org_member_role_set232(o, m3, 'm3', m4, 'viewer', null); if (r ->> 'error') is distinct from 'forbidden' then raise exception 'E232 selftest: a member changed a role: %', r; end if;
      r := public.org_member_role_set232(o, own, 'own', own, 'member', null); if (r ->> 'error') is distinct from 'self' then raise exception 'E232 selftest: a person changed his own role: %', r; end if;
      r := public.org_member_role_set232(o, adm, 'adm', own, 'member', null); if (r ->> 'error') is distinct from 'owner_protected' then raise exception 'E232 selftest: the owner was not protected: %', r; end if;
      r := public.org_member_role_set232(o, adm, 'adm', m3, 'admin', null); if (r ->> 'error') is distinct from 'admin_needs_owner' then raise exception 'E232 selftest: an admin made an admin: %', r; end if;
      r := public.org_member_role_set232(o, own, 'own', m3, 'owner', null); if (r ->> 'error') is distinct from 'role_not_offered' then raise exception 'E232 selftest: the owner role was handed out: %', r; end if;
      r := public.org_member_role_set232(o, own, 'own', m3, 'root; drop', null); if (r ->> 'error') is distinct from 'role_not_offered' then raise exception 'E232 selftest: a role outside the list was accepted: %', r; end if;
      r := public.org_member_role_set232(o, own, 'own', stranger, 'member', null); if (r ->> 'error') is distinct from 'not_a_member' then raise exception 'E232 selftest: a stranger got a role: %', r; end if;
      r := public.org_member_role_set232(o, own, 'own', m1, 'member', null); if (r ->> 'error') is distinct from 'not_a_member' then raise exception 'E232 selftest: a revoked person got a role: %', r; end if;
      select count(*) into n1 from public.org_audit_chain c where c.org_id = o;
      r := public.org_member_role_set232(o, own, 'own', m3, 'member', null);
      if not (r ->> 'ok')::boolean or not (r ->> 'same')::boolean then raise exception 'E232 selftest: the same role was not answered as same: %', r; end if;
      select count(*) into n2 from public.org_audit_chain c where c.org_id = o;
      if n2 <> n1 then raise exception 'E232 selftest: a refusal or an unchanged role wrote a chain line'; end if;
      -- a good change: the owner makes m3 an admin; the history names the owner and this door; the chain has the line
      r := public.org_member_role_set232(o, own, 'own', m3, 'admin', null);
      if not coalesce((r ->> 'ok')::boolean, false) or (r ->> 'from') is distinct from 'member' then raise exception 'E232 selftest: the role door did not change the role: %', r; end if;
      if public.org_role224(o, m3) is distinct from 'admin' then raise exception 'E232 selftest: the role is not admin after the door'; end if;
      select * into e from public.org_member_events224 k where k.org_id = o and k.user_id = m3 order by k.id desc limit 1;
      if e.actor is distinct from own or e.via is distinct from 'org.members.setRole' or e.role is distinct from 'admin' then raise exception 'E232 selftest: the role change was not recorded with its true name (actor %, via %, role %)', e.actor, e.via, e.role; end if;
      if not exists (select 1 from public.org_audit_chain c where c.org_id = o and c.action = 'member.role' and c.actor = 'own') then raise exception 'E232 selftest: the role change has no chain line'; end if;
      -- the INSIDER BRAKE: nine more changes pass (ten in all), the eleventh is REFUSED, the twelfth too, and there is exactly ONE refused line
      for i in 1..9 loop
        r := public.org_member_role_set232(o, own, 'own', m4, case when i % 2 = 1 then 'admin' else 'member' end, null);
        if not coalesce((r ->> 'ok')::boolean, false) then raise exception 'E232 selftest: role change % was refused: %', i + 1, r; end if;
      end loop;
      r := public.org_member_role_set232(o, own, 'own', m4, 'member', null); if (r ->> 'error') is distinct from 'role_burst' then raise exception 'E232 selftest: the eleventh role change was not refused: %', r; end if;
      r := public.org_member_role_set232(o, own, 'own', m3, 'member', null); if (r ->> 'error') is distinct from 'role_burst' then raise exception 'E232 selftest: the twelfth role change was not refused: %', r; end if;
      if (select count(*) from public.org_audit_chain c where c.org_id = o and c.action = 'refused:member.role') <> 1 then raise exception 'E232 selftest: the refused role changes did not leave exactly ONE line'; end if;
      if public.org_role224(o, m4) is distinct from 'admin' then raise exception 'E232 selftest: a refused change still changed the role'; end if;
      -- the counts, the activity of one person, the census and the seal
      if (public.org_actor_counts232(o) ->> 'named')::int <> 11 then raise exception 'E232 selftest: the count of named changes is not 11: %', public.org_actor_counts232(o); end if;
      if jsonb_array_length(public.org_actor_activity232(o, own, 500)) <> 11 or jsonb_array_length(public.org_actor_activity232(o, adm, 500)) <> 0 then raise exception 'E232 selftest: the activity of one person is wrong'; end if;
      if exists (select 1 from public.org_actor_drift232() d where d.org_id = o) then raise exception 'E232 selftest: the census is not empty after honest changes'; end if;
      v := public.org_member_events_verify232(o);
      if not (v ->> 'ok')::boolean or (v ->> 'sealed')::bigint <> (select count(*) from public.org_member_events224 k where k.org_id = o) or (v ->> 'head') is null then raise exception 'E232 selftest: the seal chain does not verify: %', v; end if;
      if exists (select 1 from public.org_member_seal_drift232() d where d.org_id = o) then raise exception 'E232 selftest: the seal census is not empty after honest changes'; end if;
      -- REFUSAL: the history stays append-only, a name without a door and a half seal are refused by the table itself
      refused := false;
      begin update public.org_member_events224 set actor = stranger where org_id = o; exception when others then refused := true; end;
      if not refused then raise exception 'E232 selftest: no refusal of a rewritten history row'; end if;
      refused := false;
      begin delete from public.org_member_events224 where org_id = o; exception when others then refused := true; end;
      if not refused then raise exception 'E232 selftest: no refusal of a deleted history row'; end if;
      if (public.org_member_events_verify232(o) ->> 'ok')::boolean is not true then raise exception 'E232 selftest: the seal chain broke after refused writes'; end if;
    end if;
    raise exception 'E232 selftest rollback' using errcode = 'P0E32';
  exception when sqlstate 'P0E32' then
    null;
  end;
  if coalesce(current_setting('anexo.org_actor', true), '') <> '' then perform public.org_actor_clear232(); end if;
  raise notice 'E232 selftest passed (rolled back)%', case when seeded then '' else ', data part skipped on this schema' end;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. THE DDL GUARD (the E226 pattern): an old body of the history trigger, of the revoke door or of who-was-who, or a drop of the writer, is refused.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_actor_guard232() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; pr record;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if r.object_type = 'function' and (r.object_identity like 'public.org_actor_set232(%' or r.object_identity like 'public.org_actor_clear232(%' or r.object_identity like 'public.org_actor_pure232(%'
                                         or r.object_identity like 'public.org_member_events_seal232(%' or r.object_identity like 'public.org_member_role_set232(%') then
        raise exception 'E232 guard: % may not be dropped (the member history needs it); disable the event trigger org_actor_guard232 on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
  else
    for r in select objid from pg_event_trigger_ddl_commands() where object_type = 'function' loop
      select p.proname, p.prosrc, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
      if pr.nspname = 'public' and pr.proname = 'org_members_history224' and (pr.prosrc not like '%org_actor_pure232%' or pr.prosrc not like '%the people change goes through%') then
        raise exception 'E232 guard: org_members_history224 must keep who made the change and must never block a people change (run E232 again after an older body)' using errcode = '42501';
      end if;
      if pr.nspname = 'public' and pr.proname = 'org_member_revoke224' and (pr.prosrc not like '%org_actor_set232%' or pr.prosrc not like '%org_actor_clear232%') then
        raise exception 'E232 guard: org_member_revoke224 must name its actor around its people change (run E232 again after an older body)' using errcode = '42501';
      end if;
      if pr.nspname = 'public' and pr.proname = 'org_member_events_seal232' and (pr.prosrc not like '%sha512%' or pr.prosrc not like '%sha256%' or pr.prosrc not like '%pg_advisory_xact_lock%') then
        raise exception 'E232 guard: org_member_events_seal232 must keep the SHA-256 AND SHA-512 seal under its lock' using errcode = '42501';
      end if;
      if pr.nspname = 'public' and pr.proname = 'org_member_role_set232' and (pr.prosrc not like '%org_actor_set232%' or pr.prosrc not like '%role_burst%' or pr.prosrc not like '%owner_protected%' or pr.prosrc not like '%org_chain_append%') then
        raise exception 'E232 guard: org_member_role_set232 must keep its actor, its insider brake, the owner protection and its chain line' using errcode = '42501';
      end if;
      if pr.nspname = 'public' and pr.proname = 'org_members_as_of224' and pr.prosrc not like '%set_by_known%' then
        raise exception 'E232 guard: org_members_as_of224 must keep set_by and set_by_known (run E232 again after an older body)' using errcode = '42501';
      end if;
    end loop;
  end if;
end;
$$;
do $guard$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'org_actor_guard232') then
      create event trigger org_actor_guard232 on ddl_command_end when tag in ('CREATE FUNCTION', 'ALTER FUNCTION') execute function public.org_actor_guard232();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'org_actor_guard232_drop') then
      create event trigger org_actor_guard232_drop on sql_drop execute function public.org_actor_guard232();
    end if;
  exception when insufficient_privilege then
    raise notice 'E232: the database owner cannot create event triggers here; the table walls stand, the DDL guard is not armed';
  end;
end
$guard$;
revoke all on function public.org_actor_guard232() from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. THE INSTALL LINE on the system ledger of E225 (SHA-256 AND SHA-512 double chain): which body of the history trigger is running. Only when E225 is there, and once per body.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $led$
declare h text; h5 text;
begin
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null then return; end if;
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex'), encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') into h, h5 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'org_members_history224';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'org.actor.install' and l.payload ->> 'history_sha256' = h) then
    perform public.org_ledger_append225('org.actor.install', 'E232', jsonb_build_object('history_sha256', h, 'history_sha512', h5, 'what', 'the member history records who made a change'));
  end if;
end
$led$;

-- read-only helper of CHECK_E232 (written as a function so the CHECK also parses on a database without E225)
create or replace function public.org_actor_install_ok232() returns boolean
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare h text; ok boolean;
begin
  if to_regclass('public.org_system_ledger225') is null then return true; end if;
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex') into h from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'org_members_history224';
  execute 'select exists (select 1 from public.org_system_ledger225 l where l.kind = ''org.actor.install'' and l.payload ->> ''history_sha256'' = $1 and length(l.payload ->> ''history_sha512'') = 128)' into ok using h;
  return coalesce(ok, false);
end;
$$;
revoke all on function public.org_actor_install_ok232() from public, anon, authenticated;
grant execute on function public.org_actor_install_ok232() to service_role;
