
-- E248 CALENDAR COUNTS BY PACKAGE: BOOKING LINKS BUSINESS 20, BUSINESS PRO 50 (WAS NO CAP), PREMIUM AND MAX UNLIMITED; MEETING ROOMS BUSINESS 10, BUSINESS PRO 50,
--   PREMIUM AND MAX UNLIMITED (WAS 200 FOR EVERY COMPANY); ONE RULE PER COUNT, WALLED, LEDGERED
--   (awam, phase BL-AWAM-TI / P10 calendar limits, no new number; 17 Dec 2026; his 01:33 words on the table: "100 (aaj unlimited, IS KO CHNAGE KERO 50)"; "BUSINESS AUR
--   BUSINESS PRO KO UNLIMITED NAHI MILE GA UNLIMITED SIRF BUSINESS PREMIUM AUR BUSINESS MAX MAIN HOGA. TUMHARA GRAPH MUJHE LIKE KIYA HAI TABLE APPROVED HAI CODES LIKHO.
--   REAL CODES LIKHO"; standing: SQL DUNIYA KI SAB SE ADVANCE, OLD SQL READ KERO, RULE 52).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E248.sql
-- SCHEMA-FIRST: read before writing: E246 (booking_link_known246, booking_link_cap246, booking_link_ok246, booking_link_caps_apply246, booking_link_drift246, booking_link_wall246
--   on chat_phase_entitlements, plan_catalog and plan_promises, booking_link_audit246, booking_link_guard246_ddl with its install switch anexo.e246_install), E88 (booking_pages
--   cap trigger reads chat_feature_allowed(user, 'booking_links'); every plan of chat_phase_entitlements was seeded with a row, NULL = no cap), E94 (plan_promises, promised
--   numeric NULL = unlimited), E228 (Premium and Max rows copied from Business Pro, so their booking_links row is NULL), E82 (public.calendar_rooms: id, org_id, name, kind,
--   capacity, location, address, created_by, created_at, archived_at; calendar_room_create counts the live rooms of the org and refuses at 200 with {"error":"too_many"}),
--   E238 (package_seat_plan238(org) = the package the account holder really bought, three witnesses, the largest wins). Rust server/rust/rooms_glue.rs passes the SQL answer
--   through and now also asks calendar_room_cap248 for the screen line "N of M meeting rooms".
-- WHAT WAS WRONG: Business Pro had NO cap on booking links and every company had the same 200 rooms, so Business Pro already held what his table keeps for Premium and Max;
--   nothing in the database said that unlimited belongs ONLY to Business Premium and Business Max.
-- WHAT THIS FILE DOES: (1) the booking rule of E246 learns Business Pro 50 and names Premium and Max as the ONLY unlimited packages; a package added later may hold no cap or at
--   least the Business Pro number (a dearer package is never given fewer); the E246 door brings every place to it with one ledger line per change; the missing promise rows of
--   Business and Business Pro are written; (2) ONE room rule (calendar_room_cap_rule248) and ONE company reader (calendar_room_cap248) from the package of the company;
--   calendar_room_create is changed on its LIVE text (the E228 way) to ask that reader instead of 200; a BEFORE wall on calendar_rooms (insert and un-archive) with an advisory
--   lock per company refuses one room too many even from another path or a race (SQLSTATE P0E48); companies already above their number are only COUNTED, their rooms are
--   never archived; (3) a drift census, a self-audit, a DDL guard, a rolled-back selftest with refusals, the install line with SHA-256 AND SHA-512.
-- ADVANCE-RESEARCH: [BL-AWAM-TI] no new web search: the numbers are his own word (17 Dec 2026 01:33, the approved table). The enforcement pattern is the repo's own proven one
--   (E246 one rule over three places, E230 one door with a dry run and a ladder, E238 the package of a company from three witnesses, E82 an advisory lock per room against a
--   double booking). NOT APPLIED, TOLD: archiving rooms or removing booking links of a company that already holds more (only counted here, his word decides).
-- RULE 52: S = every real change of a number is one line on the E225 governance chain (org_ledger_append225, SHA-256 AND SHA-512 double chain checked when written, head signed
--   Ed25519 AND ML-DSA-65 by the Rust signer); the install line carries the SHA-256 AND SHA-512 of the bodies; M = not applicable; L = walls ENABLE ALWAYS, advisory lock per
--   company, dry-run default, drift census, over census, DDL guard, rolled-back selftest with refusals.
-- E-SERIES-READ: E246 (the booking rule, its door, walls, audit and guard; taken: the same function names keep every wall and trigger in place, only the numbers move, its guard
--   is opened through its own install switch and closed again with the new numbers), E88 (the booking cap trigger; taken: unchanged, it already reads the entitlement row),
--   E94 (plan_promises; taken: the Business 20 and Business Pro 50 promise rows), E228 (Premium and Max rows copied from Business Pro; taken: their NULL stays NULL), E82
--   (calendar_rooms and calendar_room_create; taken: the 200 line is replaced on the live text, everything else word for word), E238 (package_seat_plan238; taken: the package
--   of a company), E225 (org_ledger_append225 and org_system_ledger225; taken for the change lines and the install line), E240 and E244 (pure rule + BEFORE wall with its own
--   SQLSTATE + DDL guard + install switch; taken as the wall pattern).

set search_path = public, extensions, pg_temp;
select set_config('anexo.e246_install', 'on', false);
select set_config('anexo.e248_install', 'on', false);

-- 0. what this file needs (stops with one plain line, nothing changed)
do $pre$
begin
  if to_regprocedure('public.booking_link_cap246(text)') is null then raise exception 'E248: E246 is missing (booking_link_cap246); nothing was changed'; end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E248: E225 is missing (org_ledger_append225); nothing was changed'; end if;
  if to_regclass('public.calendar_rooms') is null or to_regprocedure('public.calendar_room_create(uuid,uuid,text,text,integer,text)') is null then
    raise exception 'E248: E82 is missing (calendar_rooms, calendar_room_create); nothing was changed';
  end if;
  if to_regprocedure('public.package_seat_plan238(uuid)') is null then raise exception 'E248: E238 is missing (package_seat_plan238); nothing was changed'; end if;
end $pre$;

-- 1. THE BOOKING RULE (his 17 Dec 2026 01:33 word). The E246 names stay, so the E246 walls, door, census and the E88 trigger keep working with no other change.
create or replace function public.booking_link_known246(_plan text)
returns boolean language sql immutable parallel safe set search_path = pg_catalog as $$
  select lower(btrim(coalesce(_plan, ''))) in ('basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max')
$$;
create or replace function public.booking_link_cap246(_plan text)
returns integer language sql immutable parallel safe set search_path = pg_catalog as $$
  select case lower(btrim(coalesce(_plan, ''))) when 'basic' then 1 when 'pro' then 2 when 'business' then 20 when 'business_pro' then 50 else null end
$$;
-- unlimited ONLY on Business Premium and Business Max; a package the rule does not name holds no cap or at least the Business Pro number (never fewer)
create or replace function public.booking_link_unlimited248(_plan text)
returns boolean language sql immutable parallel safe set search_path = pg_catalog as $$
  select lower(btrim(coalesce(_plan, ''))) in ('business_premium', 'business_max')
$$;
create or replace function public.booking_link_ok246(_plan text, _limit integer)
returns boolean language sql immutable parallel safe set search_path = pg_catalog as $$
  select case when public.booking_link_known246(_plan) then _limit is not distinct from public.booking_link_cap246(_plan)
              else _limit is null or _limit >= 50 end
$$;
revoke all on function public.booking_link_known246(text) from public, anon, authenticated;
revoke all on function public.booking_link_cap246(text) from public, anon, authenticated;
revoke all on function public.booking_link_ok246(text, integer) from public, anon, authenticated;
revoke all on function public.booking_link_unlimited248(text) from public, anon, authenticated;

-- the drift census of E246 keeps its shape; only the word for a package outside the rule moves to "no cap or at least 50"
create or replace function public.booking_link_drift246()
returns table (place text, plan text, have text, want text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  return query
    select 'chat_phase_entitlements'::text, e.plan, coalesce(e.limit_value::text, 'no cap'),
           case when public.booking_link_known246(e.plan) then coalesce(public.booking_link_cap246(e.plan)::text, 'no cap') else 'no cap or at least 50' end
      from public.chat_phase_entitlements e
     where e.feature = 'booking_links' and not public.booking_link_ok246(e.plan, e.limit_value);
  if to_regclass('public.plan_catalog') is not null then
    return query
      select 'plan_catalog'::text, c.plan, c.limits->>'booking_links', coalesce(public.booking_link_cap246(c.plan)::text, 'no cap')
        from public.plan_catalog c
       where c.limits ? 'booking_links' and public.booking_link_known246(c.plan)
         and (c.limits->>'booking_links') is distinct from public.booking_link_cap246(c.plan)::text;
  end if;
  if to_regclass('public.plan_promises') is not null then
    return query
      select 'plan_promises'::text, q.plan, coalesce(trim_scale(q.promised)::text, 'no cap'), coalesce(public.booking_link_cap246(q.plan)::text, 'no cap')
        from public.plan_promises q
       where q.feature = 'booking_links' and public.booking_link_known246(q.plan)
         and q.promised is distinct from public.booking_link_cap246(q.plan)::numeric;
  end if;
end $$;
revoke all on function public.booking_link_drift246() from public, anon, authenticated;

-- the wall of E246 keeps its triggers; only its words name the new numbers
create or replace function public.booking_link_wall246()
returns trigger language plpgsql security definer set search_path = public, pg_temp as $$
declare lim integer; p text;
begin
  if tg_table_name = 'chat_phase_entitlements' then
    if new.feature is distinct from 'booking_links' then return new; end if;
    p := new.plan; lim := new.limit_value;
  elsif tg_table_name = 'plan_catalog' then
    if not (coalesce(new.limits, '{}'::jsonb) ? 'booking_links') or not public.booking_link_known246(new.plan) then return new; end if;
    p := new.plan;
    begin lim := (new.limits->>'booking_links')::integer; exception when others then lim := -1; end;
  else
    if new.feature is distinct from 'booking_links' or not public.booking_link_known246(new.plan) then return new; end if;
    p := new.plan; lim := case when new.promised is null then null when new.promised = trunc(new.promised) then new.promised::integer else -1 end;
  end if;
  if not public.booking_link_ok246(p, lim) then
    raise exception 'booking_link_cap_refused: % may hold % public booking links, not %', p,
        case when public.booking_link_known246(p) then coalesce(public.booking_link_cap246(p)::text, 'no cap') else 'no cap or at least 50' end, coalesce(lim::text, 'no cap')
      using errcode = 'P0E46', hint = 'E248: Basic 1, Pro 2, Business 20, Business Pro 50, unlimited only Business Premium and Business Max (his word 17 Dec 2026); change the rule on purpose, never one table';
  end if;
  return new;
end $$;
revoke all on function public.booking_link_wall246() from public, anon, authenticated;

-- 2. APPLY THE BOOKING RULE through the E246 door (Business Pro no cap -> 50; one ledger line per real change; idempotent)
select place, plan, was, want, changed from public.booking_link_caps_apply246(true);

-- the promise rows of Business and Business Pro (E94 had only Basic and Pro); insert only, never over a row that exists
do $promise$
begin
  if to_regclass('public.plan_promises') is null then return; end if;
  if not exists (select 1 from public.plan_promises where plan = 'business' and feature = 'booking_links') then
    insert into public.plan_promises (plan, feature, promised, unit, enforcement, source, note)
    values ('business', 'booking_links', 20, 'count', 'server', 'booking_pages_cap_trg', 'E248: his 17 Dec 2026 word');
    perform public.org_ledger_append225('booking.cap', 'business', jsonb_build_object('place', 'plan_promises', 'from', null, 'to', 20));
  end if;
  if not exists (select 1 from public.plan_promises where plan = 'business_pro' and feature = 'booking_links') then
    insert into public.plan_promises (plan, feature, promised, unit, enforcement, source, note)
    values ('business_pro', 'booking_links', 50, 'count', 'server', 'booking_pages_cap_trg', 'E248: his 17 Dec 2026 word');
    perform public.org_ledger_append225('booking.cap', 'business_pro', jsonb_build_object('place', 'plan_promises', 'from', null, 'to', 50));
  end if;
exception when check_violation or foreign_key_violation then
  raise notice 'E248: a promise row was refused by an older closed list of plan_promises; the cap itself stands (entitlement row)';
end $promise$;

-- 3. THE ROOM RULE: Business 10, Business Pro 50, Premium and Max no cap; every other package 0 (Basic and Pro have no rooms, the Rust gate already says so)
create or replace function public.calendar_room_cap_rule248(_plan text)
returns integer language sql immutable parallel safe set search_path = pg_catalog as $$
  select case lower(btrim(coalesce(_plan, ''))) when 'business' then 10 when 'business_pro' then 50
              when 'business_premium' then null when 'business_max' then null else 0 end
$$;
-- the number of ONE company, from the package its account holder really bought (E238). A company whose package can not be read is held to the smallest
-- room number (Business 10): never zero (a real Business company is never locked out by a missing witness) and never unlimited.
create or replace function public.calendar_room_cap248(p_org uuid)
returns integer language plpgsql stable security definer set search_path = public, pg_temp as $$
declare pl text;
begin
  if p_org is null then return 0; end if;
  select x.plan into pl from public.package_seat_plan238(p_org) x;
  if pl is null then return 10; end if;
  return public.calendar_room_cap_rule248(pl);
end $$;
revoke all on function public.calendar_room_cap_rule248(text) from public, anon, authenticated;
revoke all on function public.calendar_room_cap248(uuid) from public, anon, authenticated;

-- 4. calendar_room_create on its LIVE text: the fixed 200 becomes the company's own number (the E228 way: stop if the body is unknown, nothing half done)
do $create$
declare body text; old_line text := 'if v_n >= 200 then return jsonb_build_object(''error'', ''too_many''); end if;';
        new_line text := 'if v_n >= coalesce(public.calendar_room_cap248(p_org), 2147483647) then return jsonb_build_object(''error'', ''too_many'', ''cap'', public.calendar_room_cap248(p_org)); end if;';
begin
  body := pg_get_functiondef('public.calendar_room_create(uuid,uuid,text,text,integer,text)'::regprocedure);
  if position(new_line in body) > 0 then return; end if;
  if position(old_line in body) = 0 then
    raise exception 'E248: calendar_room_create does not carry the E82 line with 200 (the live body is unknown to this file); nothing was changed';
  end if;
  execute replace(body, old_line, new_line);
  perform public.org_ledger_append225('sql.edit', 'calendar_room_create', jsonb_build_object('what', 'the fixed 200 rooms became the package number of E248',
    'old_sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'old_sha512', encode(extensions.digest(body, 'sha512'), 'hex'),
    'new_sha256', encode(extensions.digest(replace(body, old_line, new_line), 'sha256'), 'hex'), 'new_sha512', encode(extensions.digest(replace(body, old_line, new_line), 'sha512'), 'hex')));
end $create$;

-- 5. THE ROOM WALL: BEFORE insert of a live room and before an archived room comes back; one advisory lock per company (a race of two admins can never pass);
--    own SQLSTATE P0E48; ENABLE ALWAYS (session_replication_role replica does not bypass it)
create or replace function public.calendar_room_wall248()
returns trigger language plpgsql security definer set search_path = public, pg_temp as $$
declare cap integer; n integer;
begin
  if new.archived_at is not null then return new; end if;
  if tg_op = 'UPDATE' and old.archived_at is null and old.org_id is not distinct from new.org_id then return new; end if;
  perform pg_advisory_xact_lock(hashtext('calendar_rooms248:' || new.org_id::text));
  cap := public.calendar_room_cap248(new.org_id);
  if cap is null then return new; end if;
  select count(*) into n from public.calendar_rooms r where r.org_id = new.org_id and r.archived_at is null and r.id is distinct from new.id;
  if n >= cap then
    raise exception 'room_cap_reached: this company may hold % meeting rooms', cap
      using errcode = 'P0E48', hint = 'E248: Business 10, Business Pro 50, unlimited only Business Premium and Business Max (his word 17 Dec 2026)';
  end if;
  return new;
end $$;
revoke all on function public.calendar_room_wall248() from public, anon, authenticated;
drop trigger if exists calendar_room_wall248 on public.calendar_rooms;
create trigger calendar_room_wall248 before insert or update of archived_at, org_id on public.calendar_rooms for each row execute function public.calendar_room_wall248();
alter table public.calendar_rooms enable always trigger calendar_room_wall248;

-- 6. censuses (numbers only, never a name)
create or replace function public.calendar_room_over248()
returns table (plan text, cap integer, companies_over bigint, rooms_over bigint)
language sql stable security definer set search_path = public, pg_temp as $$
  with live as (select r.org_id, count(*) as n from public.calendar_rooms r where r.archived_at is null group by r.org_id),
       capd as (select l.org_id, l.n, (select x.plan from public.package_seat_plan238(l.org_id) x) as p, public.calendar_room_cap248(l.org_id) as c from live l)
  select coalesce(capd.p, 'no package'), capd.c, count(*), sum(capd.n - capd.c)::bigint from capd where capd.c is not null and capd.n > capd.c group by 1, 2 order by 1
$$;
create or replace function public.calendar_count_drift248()
returns table (item text, have text, want text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'booking rule ' || p, coalesce(public.booking_link_cap246(p)::text, 'no cap'), w
    from (values ('basic', '1'), ('pro', '2'), ('business', '20'), ('business_pro', '50'), ('business_premium', 'no cap'), ('business_max', 'no cap')) v(p, w)
   where coalesce(public.booking_link_cap246(p)::text, 'no cap') <> w
  union all
  select 'room rule ' || p, coalesce(public.calendar_room_cap_rule248(p)::text, 'no cap'), w
    from (values ('basic', '0'), ('pro', '0'), ('business', '10'), ('business_pro', '50'), ('business_premium', 'no cap'), ('business_max', 'no cap')) v(p, w)
   where coalesce(public.calendar_room_cap_rule248(p)::text, 'no cap') <> w
  union all
  select 'booking place ' || d.place || ' ' || d.plan, d.have, d.want from public.booking_link_drift246() d
$$;
revoke all on function public.calendar_room_over248() from public, anon, authenticated;
revoke all on function public.calendar_count_drift248() from public, anon, authenticated;

-- 7. self-audits: the E246 audit now names the new numbers; the E248 audit covers the rooms
create or replace function public.booking_link_audit246()
returns table (item text, ok boolean) language sql stable security definer set search_path = public, pg_temp as $$
  select 'the rule: Basic 1, Pro 2, Business 20, Business Pro 50, unlimited only Business Premium and Business Max',
         public.booking_link_cap246('basic') = 1 and public.booking_link_cap246('pro') = 2 and public.booking_link_cap246('business') = 20
         and public.booking_link_cap246('business_pro') = 50 and public.booking_link_cap246('business_premium') is null and public.booking_link_cap246('business_max') is null
  union all
  select 'every wall stands and is ENABLE ALWAYS',
         not exists (select 1 from unnest(array['chat_phase_entitlements', 'plan_catalog', 'plan_promises']) t
                      where to_regclass('public.' || t) is not null
                        and not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = 'booking_link_wall246' and g.tgenabled = 'A'))
  union all
  select 'no place differs from the rule', not exists (select 1 from public.booking_link_drift246())
$$;
create or replace function public.calendar_count_audit248()
returns table (item text, ok boolean) language sql stable security definer set search_path = public, pg_temp as $$
  select 'the booking and room rules hold his numbers and nothing differs', not exists (select 1 from public.calendar_count_drift248())
  union all
  select 'the room wall stands and is ENABLE ALWAYS',
         exists (select 1 from pg_trigger g where g.tgrelid = 'public.calendar_rooms'::regclass and g.tgname = 'calendar_room_wall248' and g.tgenabled = 'A')
  union all
  select 'calendar_room_create asks the package number (no fixed 200)',
         position('calendar_room_cap248' in pg_get_functiondef('public.calendar_room_create(uuid,uuid,text,text,integer,text)'::regprocedure)) > 0
         and position('v_n >= 200' in pg_get_functiondef('public.calendar_room_create(uuid,uuid,text,text,integer,text)'::regprocedure)) = 0
$$;
revoke all on function public.booking_link_audit246() from public, anon, authenticated;
revoke all on function public.calendar_count_audit248() from public, anon, authenticated;

do $grants$
begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'grant execute on function public.calendar_room_cap248(uuid) to service_role';
    execute 'grant execute on function public.calendar_room_over248() to service_role';
    execute 'grant execute on function public.calendar_count_drift248() to service_role';
    execute 'grant execute on function public.calendar_count_audit248() to service_role';
    execute 'grant execute on function public.booking_link_audit246() to service_role';
  end if;
end $grants$;

-- 8. THE DDL GUARDS: the E246 guard learns the new numbers (same name, so both its event triggers stay), and the E248 guard keeps the room wall and the create line
create or replace function public.booking_link_guard246_ddl()
returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record;
begin
  if current_setting('anexo.e246_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ 'booking_link_(wall|cap|ok|known)246' then
        raise exception 'E246 guard: % may not be dropped (the booking link numbers are held by it); disable the event trigger booking_link_guard246 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if exists (select 1 from pg_trigger t where t.tgname = 'booking_link_wall246' and t.tgenabled <> 'A') then
    raise exception 'E246 guard: the booking link wall must stay ENABLE ALWAYS';
  end if;
  if to_regprocedure('public.booking_link_cap246(text)') is null then return; end if;
  if public.booking_link_cap246('basic') is distinct from 1 or public.booking_link_cap246('pro') is distinct from 2
     or public.booking_link_cap246('business') is distinct from 20 or public.booking_link_cap246('business_pro') is distinct from 50
     or public.booking_link_cap246('business_premium') is not null or public.booking_link_cap246('business_max') is not null
     or not public.booking_link_ok246('pro', 2) or public.booking_link_ok246('pro', 3) or public.booking_link_ok246('business_pro', null)
     or public.booking_link_ok246('e248_later_plan', 20) then
    raise exception 'E246 guard: the booking link rule must stay Basic 1, Pro 2, Business 20, Business Pro 50, unlimited only Business Premium and Business Max (his words 16 and 17 Dec 2026); a new number is a new E-file';
  end if;
end $$;
revoke all on function public.booking_link_guard246_ddl() from public, anon, authenticated;

create or replace function public.calendar_count_guard248_ddl()
returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record;
begin
  if current_setting('anexo.e248_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ '(calendar_room_wall248|calendar_room_cap248|calendar_room_cap_rule248)' then
        raise exception 'E248 guard: % may not be dropped (the room numbers are held by it); disable the event trigger calendar_count_guard248 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.calendar_rooms') is not null
     and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.calendar_rooms'::regclass and t.tgname = 'calendar_room_wall248' and t.tgenabled = 'A') then
    raise exception 'E248 guard: the room wall must stay on calendar_rooms and ENABLE ALWAYS';
  end if;
  if to_regprocedure('public.calendar_room_cap_rule248(text)') is not null
     and (public.calendar_room_cap_rule248('business') is distinct from 10 or public.calendar_room_cap_rule248('business_pro') is distinct from 50
          or public.calendar_room_cap_rule248('business_premium') is not null or public.calendar_room_cap_rule248('business_max') is not null
          or public.calendar_room_cap_rule248('basic') is distinct from 0 or public.calendar_room_cap_rule248('pro') is distinct from 0) then
    raise exception 'E248 guard: the room rule must stay Business 10, Business Pro 50, unlimited only Business Premium and Business Max (his word 17 Dec 2026); a new number is a new E-file';
  end if;
  if to_regprocedure('public.calendar_room_create(uuid,uuid,text,text,integer,text)') is not null
     and position('calendar_room_cap248' in pg_get_functiondef('public.calendar_room_create(uuid,uuid,text,text,integer,text)'::regprocedure)) = 0 then
    raise exception 'E248 guard: calendar_room_create must ask calendar_room_cap248 (the fixed 200 may not come back)';
  end if;
end $$;
revoke all on function public.calendar_count_guard248_ddl() from public, anon, authenticated;

do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'calendar_count_guard248') then
    begin
      create event trigger calendar_count_guard248 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'CREATE FUNCTION') execute function public.calendar_count_guard248_ddl();
    exception when insufficient_privilege then raise notice 'E248: the event trigger calendar_count_guard248 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'calendar_count_guard248_drop') then
    begin
      create event trigger calendar_count_guard248_drop on sql_drop execute function public.calendar_count_guard248_ddl();
    exception when insufficient_privilege then raise notice 'E248: the event trigger calendar_count_guard248_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'calendar_count_guard248' and evtenabled = 'D') then execute 'alter event trigger calendar_count_guard248 enable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'calendar_count_guard248_drop' and evtenabled = 'D') then execute 'alter event trigger calendar_count_guard248_drop enable'; end if;
end $evt$;

-- 9. SELFTEST: both rules over their tables, the walls with refusals (booking places and rooms), the door idempotent, the ledger; everything rolled back (SQLSTATE P0E4Z)
create or replace function pg_temp.e248_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E248 selftest failed: %', _what; end if; end $$;
create or replace function pg_temp.e248_refused(_sql text, _state text) returns boolean language plpgsql as $$
declare st text;
begin
  execute _sql;
  return false;
exception when others then
  get stacked diagnostics st = returned_sqlstate;
  return st = _state;   -- any other fault of a probe is NOT a refusal of THIS wall
end $$;

do $selftest$
declare n0 bigint; n1 bigint; o uuid := gen_random_uuid(); i integer; r jsonb; rid uuid;
begin
  -- the booking rule
  perform pg_temp.e248_ok(public.booking_link_cap246('basic') = 1 and public.booking_link_cap246('pro') = 2 and public.booking_link_cap246('business') = 20, 'Basic 1, Pro 2, Business 20 unchanged');
  perform pg_temp.e248_ok(public.booking_link_cap246('business_pro') = 50 and public.booking_link_cap246(' Business_Pro ') = 50, 'Business Pro has 50 links (his word, was no cap)');
  perform pg_temp.e248_ok(public.booking_link_cap246('business_premium') is null and public.booking_link_cap246('business_max') is null, 'Business Premium and Business Max have no cap');
  perform pg_temp.e248_ok(public.booking_link_unlimited248('business_max') and public.booking_link_unlimited248('business_premium')
                          and not public.booking_link_unlimited248('business_pro') and not public.booking_link_unlimited248('business'), 'unlimited ONLY on Premium and Max');
  perform pg_temp.e248_ok(public.booking_link_ok246('business_pro', 50) and not public.booking_link_ok246('business_pro', null) and not public.booking_link_ok246('business_pro', 100),
                          'Business Pro holds exactly 50, never no cap');
  perform pg_temp.e248_ok(public.booking_link_ok246('business_max', null) and not public.booking_link_ok246('business_max', 50), 'Max holds no cap, never a number');
  perform pg_temp.e248_ok(public.booking_link_ok246('e248_later', null) and public.booking_link_ok246('e248_later', 50) and not public.booking_link_ok246('e248_later', 20),
                          'a package added later holds no cap or at least 50, never fewer');
  -- the room rule
  perform pg_temp.e248_ok(public.calendar_room_cap_rule248('business') = 10 and public.calendar_room_cap_rule248('business_pro') = 50, 'rooms: Business 10, Business Pro 50');
  perform pg_temp.e248_ok(public.calendar_room_cap_rule248('business_premium') is null and public.calendar_room_cap_rule248('business_max') is null, 'rooms: Premium and Max no cap');
  perform pg_temp.e248_ok(public.calendar_room_cap_rule248('basic') = 0 and public.calendar_room_cap_rule248('pro') = 0 and public.calendar_room_cap_rule248('') = 0, 'rooms: Basic, Pro and an unknown package 0');
  perform pg_temp.e248_ok(public.calendar_room_cap248(null) = 0, 'a missing company holds no rooms');
  perform pg_temp.e248_ok(not exists (select 1 from public.calendar_count_drift248()), 'the drift census is empty after the apply');
  perform pg_temp.e248_ok((select bool_and(ok) from public.calendar_count_audit248()) and (select bool_and(ok) from public.booking_link_audit246()), 'both self-audits hold');
  begin
    select count(*) into n0 from public.org_system_ledger225 where kind = 'booking.cap';
    perform pg_temp.e248_ok(not exists (select 1 from public.booking_link_caps_apply246(true) where changed), 'a second apply changes nothing');
    select count(*) into n1 from public.org_system_ledger225 where kind = 'booking.cap';
    perform pg_temp.e248_ok(n1 = n0, 'a second apply writes no ledger line');
    -- REFUSALS on the booking places
    perform pg_temp.e248_ok(pg_temp.e248_refused($s$insert into public.chat_phase_entitlements (plan, feature, allowed, limit_value, note) values ('business_pro', 'booking_links', true, null, 'e248 probe')
        on conflict (plan, feature) do update set limit_value = null$s$, 'P0E46'), 'REFUSAL: Business Pro can not be given unlimited links');
    perform pg_temp.e248_ok(pg_temp.e248_refused($s$insert into public.chat_phase_entitlements (plan, feature, allowed, limit_value, note) values ('business', 'booking_links', true, null, 'e248 probe')
        on conflict (plan, feature) do update set limit_value = null$s$, 'P0E46'), 'REFUSAL: Business can not be given unlimited links');
    perform pg_temp.e248_ok(pg_temp.e248_refused($s$insert into public.chat_phase_entitlements (plan, feature, allowed, limit_value, note) values ('business_max', 'booking_links', true, 50, 'e248 probe')
        on conflict (plan, feature) do update set limit_value = 50$s$, 'P0E46'), 'REFUSAL: Max can not be given a number');
    perform pg_temp.e248_ok(pg_temp.e248_refused($s$insert into public.chat_phase_entitlements (plan, feature, allowed, limit_value, note) values ('e248_later', 'booking_links', true, 20, 'e248 probe')$s$, 'P0E46'),
        'REFUSAL: a package added later can not hold fewer than Business Pro');
    -- REFUSALS on the rooms: a company with no readable package is held to 10
    for i in 1..10 loop
      insert into public.calendar_rooms (org_id, name, kind, address) values (o, 'e248 room ' || i, 'room', 'room-' || substr(md5(o::text || i), 1, 12) || '@rooms.anexomail.com');
    end loop;
    perform pg_temp.e248_ok(pg_temp.e248_refused(format($s$insert into public.calendar_rooms (org_id, name, kind, address) values (%L, 'e248 room 11', 'room', %L)$s$,
        o, 'room-' || substr(md5(o::text || 'x'), 1, 12) || '@rooms.anexomail.com'), 'P0E48'), 'REFUSAL: the eleventh room of a company held to 10');
    select id into rid from public.calendar_rooms where org_id = o and name = 'e248 room 1';
    update public.calendar_rooms set archived_at = now() where id = rid;
    perform pg_temp.e248_ok(not pg_temp.e248_refused(format($s$insert into public.calendar_rooms (org_id, name, kind, address) values (%L, 'e248 room 12', 'room', %L)$s$,
        o, 'room-' || substr(md5(o::text || 'y'), 1, 12) || '@rooms.anexomail.com'), 'P0E48'), 'after an archive a new room fits again');
    perform pg_temp.e248_ok(pg_temp.e248_refused(format($s$update public.calendar_rooms set archived_at = null where id = %L$s$, rid), 'P0E48'),
        'REFUSAL: an archived room can not come back past the number');
    perform pg_temp.e248_ok(not pg_temp.e248_refused(format($s$update public.calendar_rooms set name = 'e248 renamed' where org_id = %L and name = 'e248 room 2'$s$, o), 'P0E48'),
        'renaming a live room is never judged by the wall');
    r := public.calendar_room_create(o, gen_random_uuid(), 'e248 via door', 'room', null, null);
    perform pg_temp.e248_ok(r->>'error' in ('too_many', 'forbidden'), 'the door answers as data, never with an error');
    raise exception using errcode = 'P0E4Z', message = 'E248 selftest rollback';
  exception when sqlstate 'P0E4Z' then null;
  end;
end $selftest$;

-- 10. the install line on the E225 ledger (once per content), with the SHA-256 AND SHA-512 of the bodies
do $install$
declare body text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into body from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname in ('booking_link_known246', 'booking_link_cap246', 'booking_link_ok246', 'booking_link_unlimited248',
         'booking_link_wall246', 'booking_link_drift246', 'calendar_room_cap_rule248', 'calendar_room_cap248', 'calendar_room_wall248', 'calendar_room_create',
         'calendar_room_over248', 'calendar_count_drift248', 'calendar_count_audit248');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E248'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E248', jsonb_build_object('what', 'calendar counts by package: booking links Business 20, Business Pro 50; rooms Business 10, Business Pro 50; unlimited only Business Premium and Business Max',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex')));
  end if;
end $install$;

select set_config('anexo.e248_install', 'off', false);
select set_config('anexo.e246_install', 'off', false);
