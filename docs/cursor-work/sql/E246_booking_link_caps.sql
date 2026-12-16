
-- E246 PUBLIC BOOKING LINKS BY PACKAGE: BASIC 1, PRO 2 (WAS 3), BUSINESS 20, ABOVE NO CAP; ONE RULE, THREE PLACES KEPT EQUAL, WALLED
--   (awam, phase BL-AWAM-BPS under the original P10 line, no new number; 16 Dec 2026; his 07:29 words, the final calendar split: BOOKING LINK BASIC: 1 | PRO: 2; BASIC MAIN 1 LINK
--   SE USER KO AADAT LAGTI HAI, MULTIPLE EVENT TYPES KE LIYE PRO LENA PARTA HAI, IS LIYE PRO MAIN 2 LINK MILE GAY; YEH LIST GATES KO DO, EK BHI DOT CODES MISS NAHI HOGA;
--   standing: SQL DUNIYA KI SAB SE ADVANCE, OLD SQL READ KERO, RULE 52).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E246.sql
-- SCHEMA-FIRST: read before writing: the live snapshot of 8 Dec 2026 and the scratch copy of the live state: public.chat_phase_entitlements (plan, feature, allowed, limit_value
--   integer NULL = no cap, note; PK plan + feature; the E228 walls: ledger_ins228, ledger_upd228, guard228, trunc228, all ENABLE ALWAYS), public.plan_catalog (plan, rank, label,
--   limits jsonb with the key booking_links only on basic and pro; the E228 walls), public.plan_promises (plan, feature, promised numeric, unit, enforcement, source, note; E94),
--   public.booking_pages + trigger booking_pages_cap_trg (E88: reads chat_feature_allowed(user, 'booking_links') -> limit; refuses the insert with booking_link_limit_reached),
--   public.chat_feature_allowed(uuid, text) (reads file_plan_for(user).plan then the entitlement row). Rust server/rust/book_glue.rs reads the same function for the screen line
--   "N of M booking links used", so the screen follows this file with no code change.
-- WHAT WAS WRONG: the Pro number 3 lived in THREE places written by three old files (E88 entitlement row, E100 catalog key, E94 promise row) with no rule that keeps them equal;
--   a change in one place would leave the interop gate (E100 reads the catalog) and the promise report (E94) saying another number than the trigger enforces.
-- WHAT THIS FILE DOES: ONE pure rule (booking_link_cap246) with the numbers of his word; ONE door (booking_link_caps_apply246, dry run by default) that brings the three places
--   to the rule under an advisory lock and writes one ledger line per real change; a wall on each place (a known plan may hold only the rule's number; a plan above Business may
--   never hold less than Business); a drift census that must be EMPTY; a count of people who already hold more links than their cap (numbers only; their links are NEVER removed,
--   the cap only refuses a NEW link); a DDL guard; a rolled-back selftest with refusals; the install line with SHA-256 AND SHA-512.
-- ADVANCE-RESEARCH: [BL-AWAM-BPS] no new web search: the numbers are his own word (16 Dec 2026 07:29). The enforcement pattern is the repo's own proven one (E230 one door with a dry run and
--   a ladder, E240 and E244 a pure rule proved over its table, a BEFORE wall with its own SQLSTATE, ENABLE ALWAYS, a DDL guard). NOT APPLIED, TOLD: removing the third link of an
--   existing Pro account (it would delete a customer's public page; only counted here, his word decides).
-- RULE 52: S = every real change is one line on the E225 governance chain (org_ledger_append225, SHA-256 AND SHA-512 double chain checked when written, head signed Ed25519 AND
--   ML-DSA-65 by the Rust signer); the install line carries the SHA-256 AND SHA-512 of the bodies; M = not applicable; L = walls ENABLE ALWAYS on three tables, advisory lock,
--   dry-run default, drift census, DDL guard, rolled-back selftest with refusals.
-- E-SERIES-READ: E88 (the booking cap trigger and the entitlement seeds 1/3/20/null; taken: the trigger stays word for word, only the Pro number moves), E94 (plan_promises and its
--   reader that takes booking_links from the entitlement row; taken: the promise row is brought to the same number), E100 (plan_catalog limits and the interop gate that reads
--   booking_links from the catalog; taken: the catalog key is brought to the same number, its ladder audit still passes because 2 > 1), E225 (org_ledger_append225 and
--   org_system_ledger225; taken for the change lines and the install line), E228 (the walls and ledger triggers on chat_phase_entitlements and plan_catalog; taken: this file writes
--   through them, never around them), E230 (one door, dry run by default, read back, ladder; taken as the door pattern), E240 and E244 (pure rule + BEFORE wall with its own
--   SQLSTATE + DDL guard + install switch; taken as the wall pattern).

set search_path = public, extensions, pg_temp;
select set_config('anexo.e246_install', 'on', false);

-- 0. what this file needs (stops with one plain line, nothing changed)
do $pre$
begin
  if to_regclass('public.chat_phase_entitlements') is null then raise exception 'E246: public.chat_phase_entitlements is missing (E88 first); nothing was changed'; end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E246: E225 is missing (org_ledger_append225); nothing was changed'; end if;
end $pre$;

-- 1. the pure rule: his numbers. NULL = no cap. A plan the rule does not name is not judged by number here (see the ladder rule below).
create or replace function public.booking_link_known246(_plan text)
returns boolean language sql immutable parallel safe set search_path = pg_catalog as $$
  select lower(btrim(coalesce(_plan, ''))) in ('basic', 'pro', 'business')
$$;
create or replace function public.booking_link_cap246(_plan text)
returns integer language sql immutable parallel safe set search_path = pg_catalog as $$
  select case lower(btrim(coalesce(_plan, ''))) when 'basic' then 1 when 'pro' then 2 when 'business' then 20 else null end
$$;
-- the wall rule: a named plan holds exactly its number; any other plan (Business Pro, Premium, Max, a package added later) holds no cap or at least the Business number,
-- so a dearer package can never be given fewer links than Business by a slip of the hand.
create or replace function public.booking_link_ok246(_plan text, _limit integer)
returns boolean language sql immutable parallel safe set search_path = pg_catalog as $$
  select case when public.booking_link_known246(_plan) then _limit is not distinct from public.booking_link_cap246(_plan)
              else _limit is null or _limit >= 20 end
$$;
revoke all on function public.booking_link_known246(text) from public, anon, authenticated;
revoke all on function public.booking_link_cap246(text) from public, anon, authenticated;
revoke all on function public.booking_link_ok246(text, integer) from public, anon, authenticated;

-- 2. the door: brings the three places to the rule. DRY RUN by default; one ledger line per real change; read back.
create or replace function public.booking_link_caps_apply246(_apply boolean default false)
returns table (place text, plan text, was text, want text, changed boolean)
language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare r record; w integer; n integer := 0;
begin
  perform pg_advisory_xact_lock(hashtext('booking_link_caps246'));
  -- place 1: the entitlement row the cap trigger reads (E88)
  for r in select e.plan as p, e.limit_value as lim from public.chat_phase_entitlements e
            where e.feature = 'booking_links' and public.booking_link_known246(e.plan) order by e.plan loop
    w := public.booking_link_cap246(r.p);
    place := 'chat_phase_entitlements'; plan := r.p; was := coalesce(r.lim::text, 'no cap'); want := w::text; changed := r.lim is distinct from w;
    if changed and _apply then
      update public.chat_phase_entitlements e set limit_value = w, allowed = true, note = 'public booking links: ' || w
       where e.plan = r.p and e.feature = 'booking_links';
      perform public.org_ledger_append225('booking.cap', r.p, jsonb_build_object('place', place, 'from', r.lim, 'to', w));
      n := n + 1;
    end if;
    return next;
  end loop;
  -- place 2: the catalog key the interop gate reads (E100); only a row that carries the key
  if to_regclass('public.plan_catalog') is not null then
    for r in select c.plan as p, (c.limits->>'booking_links') as lim from public.plan_catalog c
              where c.limits ? 'booking_links' and public.booking_link_known246(c.plan) order by c.plan loop
      w := public.booking_link_cap246(r.p);
      place := 'plan_catalog'; plan := r.p; was := coalesce(r.lim, 'no cap'); want := w::text; changed := r.lim is distinct from w::text;
      if changed and _apply then
        update public.plan_catalog c set limits = jsonb_set(c.limits, '{booking_links}', to_jsonb(w)) where c.plan = r.p;
        perform public.org_ledger_append225('booking.cap', r.p, jsonb_build_object('place', place, 'from', r.lim, 'to', w));
        n := n + 1;
      end if;
      return next;
    end loop;
  end if;
  -- place 3: the promise row the promise report reads (E94)
  if to_regclass('public.plan_promises') is not null then
    for r in select q.plan as p, q.promised as lim from public.plan_promises q
              where q.feature = 'booking_links' and public.booking_link_known246(q.plan) order by q.plan loop
      w := public.booking_link_cap246(r.p);
      place := 'plan_promises'; plan := r.p; was := coalesce(trim_scale(r.lim)::text, 'no cap'); want := w::text; changed := r.lim is distinct from w::numeric;
      if changed and _apply then
        update public.plan_promises q set promised = w where q.plan = r.p and q.feature = 'booking_links';
        perform public.org_ledger_append225('booking.cap', r.p, jsonb_build_object('place', place, 'from', r.lim, 'to', w));
        n := n + 1;
      end if;
      return next;
    end loop;
  end if;
  -- read back: after an apply nothing may differ from the rule (else everything rolls back)
  if _apply and exists (select 1 from public.booking_link_drift246()) then
    raise exception 'E246: the booking link numbers do not match the rule after the apply; nothing was changed';
  end if;
end $$;

-- 3. drift census: every place where a named plan holds another number than the rule, or a dearer plan holds fewer than Business. MUST BE EMPTY.
create or replace function public.booking_link_drift246()
returns table (place text, plan text, have text, want text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  return query
    select 'chat_phase_entitlements'::text, e.plan, coalesce(e.limit_value::text, 'no cap'),
           case when public.booking_link_known246(e.plan) then public.booking_link_cap246(e.plan)::text else 'no cap or at least 20' end
      from public.chat_phase_entitlements e
     where e.feature = 'booking_links' and not public.booking_link_ok246(e.plan, e.limit_value);
  if to_regclass('public.plan_catalog') is not null then
    return query
      select 'plan_catalog'::text, c.plan, c.limits->>'booking_links', public.booking_link_cap246(c.plan)::text
        from public.plan_catalog c
       where c.limits ? 'booking_links' and public.booking_link_known246(c.plan)
         and (c.limits->>'booking_links') is distinct from public.booking_link_cap246(c.plan)::text;
  end if;
  if to_regclass('public.plan_promises') is not null then
    return query
      select 'plan_promises'::text, q.plan, trim_scale(q.promised)::text, public.booking_link_cap246(q.plan)::text
        from public.plan_promises q
       where q.feature = 'booking_links' and public.booking_link_known246(q.plan)
         and q.promised is distinct from public.booking_link_cap246(q.plan)::numeric;
  end if;
end $$;

-- people who ALREADY hold more links than their cap (numbers only, never a name; their links are never removed: the cap only refuses a NEW link)
create or replace function public.booking_link_over246()
returns table (plan text, cap integer, people_over bigint, links_over bigint)
language plpgsql stable security definer set search_path = public, extensions, pg_temp as $$
begin
  if to_regclass('public.booking_pages') is null or to_regprocedure('public.chat_feature_allowed(uuid,text)') is null then return; end if;
  return query execute $q$
    with held as (select b.user_id, count(*) as n from public.booking_pages b group by b.user_id),
         capd as (select h.user_id, h.n, public.chat_feature_allowed(h.user_id, 'booking_links') as v from held h)
    select coalesce(c.v->>'plan', 'unknown'), nullif(c.v->>'limit', '')::integer, count(*), sum(c.n - nullif(c.v->>'limit', '')::integer)::bigint
      from capd c
     where nullif(c.v->>'limit', '') is not null and c.n > nullif(c.v->>'limit', '')::integer
     group by 1, 2 order by 1 $q$;
end $$;
revoke all on function public.booking_link_caps_apply246(boolean) from public, anon, authenticated;
revoke all on function public.booking_link_drift246() from public, anon, authenticated;
revoke all on function public.booking_link_over246() from public, anon, authenticated;

-- 4. APPLY (his word): Pro 3 -> 2 in every place. Idempotent: a second run changes nothing and writes no line.
select place, plan, was, want, changed from public.booking_link_caps_apply246(true);

-- 5. the walls (after the apply, so the old Pro row never trips them): BEFORE insert or update, own SQLSTATE P0E46, ENABLE ALWAYS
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
    p := new.plan; lim := case when new.promised = trunc(new.promised) then new.promised::integer else -1 end;
  end if;
  if not public.booking_link_ok246(p, lim) then
    raise exception 'booking_link_cap_refused: % may hold % public booking links, not %', p,
        coalesce(public.booking_link_cap246(p)::text, 'no cap or at least 20'), coalesce(lim::text, 'no cap')
      using errcode = 'P0E46', hint = 'E246: Basic 1, Pro 2, Business 20, above no cap (his word 16 Dec 2026); change the rule booking_link_cap246 on purpose, never one table';
  end if;
  return new;
end $$;
revoke all on function public.booking_link_wall246() from public, anon, authenticated;

do $walls$
declare t text;
begin
  foreach t in array array['chat_phase_entitlements', 'plan_catalog', 'plan_promises'] loop
    if to_regclass('public.' || t) is null then continue; end if;
    execute format('drop trigger if exists booking_link_wall246 on public.%I', t);
    execute format('create trigger booking_link_wall246 before insert or update on public.%I for each row execute function public.booking_link_wall246()', t);
    execute format('alter table public.%I enable always trigger booking_link_wall246', t);
  end loop;
  -- a closed list beside the wall: a cap is never zero or negative
  if not exists (select 1 from pg_constraint where conname = 'chat_phase_entitlements_booking246') then
    begin
      alter table public.chat_phase_entitlements add constraint chat_phase_entitlements_booking246
        check (feature <> 'booking_links' or limit_value is null or limit_value >= 1) not valid;
    exception when insufficient_privilege then raise notice 'E246: the closed-list constraint needs the table owner; the rest of the file stands';
    end;
  end if;
end $walls$;

-- self-audit: the rule holds his numbers, the walls stand, nothing differs
create or replace function public.booking_link_audit246()
returns table (item text, ok boolean) language sql stable security definer set search_path = public, pg_temp as $$
  select 'the rule: Basic 1, Pro 2, Business 20, above no cap',
         public.booking_link_cap246('basic') = 1 and public.booking_link_cap246('pro') = 2 and public.booking_link_cap246('business') = 20
         and public.booking_link_cap246('business_pro') is null and public.booking_link_cap246('business_max') is null
  union all
  select 'every wall stands and is ENABLE ALWAYS',
         not exists (select 1 from unnest(array['chat_phase_entitlements', 'plan_catalog', 'plan_promises']) t
                      where to_regclass('public.' || t) is not null
                        and not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || t) and g.tgname = 'booking_link_wall246' and g.tgenabled = 'A'))
  union all
  select 'no place differs from the rule', not exists (select 1 from public.booking_link_drift246())
$$;
revoke all on function public.booking_link_audit246() from public, anon, authenticated;

do $grants$
begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'grant execute on function public.booking_link_caps_apply246(boolean) to service_role';
    execute 'grant execute on function public.booking_link_drift246() to service_role';
    execute 'grant execute on function public.booking_link_over246() to service_role';
    execute 'grant execute on function public.booking_link_audit246() to service_role';
  end if;
end $grants$;

-- 6. the DDL guard: a wall cannot be switched off or dropped, the rule cannot be replaced by another number without the install switch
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
     or public.booking_link_cap246('business') is distinct from 20 or public.booking_link_cap246('business_pro') is not null
     or not public.booking_link_ok246('pro', 2) or public.booking_link_ok246('pro', 3) or public.booking_link_ok246('business_pro', 5) then
    raise exception 'E246 guard: the booking link rule must stay Basic 1, Pro 2, Business 20, above no cap (his word 16 Dec 2026); a new number is a new E-file';
  end if;
end $$;
revoke all on function public.booking_link_guard246_ddl() from public, anon, authenticated;

do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'booking_link_guard246') then
    begin
      create event trigger booking_link_guard246 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'CREATE FUNCTION') execute function public.booking_link_guard246_ddl();
    exception when insufficient_privilege then raise notice 'E246: the event trigger booking_link_guard246 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'booking_link_guard246_drop') then
    begin
      create event trigger booking_link_guard246_drop on sql_drop execute function public.booking_link_guard246_ddl();
    exception when insufficient_privilege then raise notice 'E246: the event trigger booking_link_guard246_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'booking_link_guard246' and evtenabled = 'D') then execute 'alter event trigger booking_link_guard246 enable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'booking_link_guard246_drop' and evtenabled = 'D') then execute 'alter event trigger booking_link_guard246_drop enable'; end if;
end $evt$;

-- 7. SELFTEST: the rule over its table, the walls with refusals on every place, the door (dry run, idempotent), the ledger; everything rolled back (SQLSTATE P0E4Y)
create or replace function pg_temp.e246_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E246 selftest failed: %', _what; end if; end $$;
create or replace function pg_temp.e246_refused(_sql text) returns boolean language plpgsql as $$
begin
  execute _sql;
  return false;
exception
  when sqlstate 'P0E46' then return true;
  -- any other fault of a probe (a closed plan list of the live table, a guard of an older file) is NOT a refusal of THIS wall
  when others then return false;
end $$;

do $selftest$
declare n0 bigint; n1 bigint; has_cat boolean := to_regclass('public.plan_catalog') is not null; has_prom boolean := to_regclass('public.plan_promises') is not null;
begin
  -- the rule
  perform pg_temp.e246_ok(public.booking_link_cap246('basic') = 1, 'Basic has 1 link');
  perform pg_temp.e246_ok(public.booking_link_cap246('pro') = 2, 'Pro has 2 links (his word, was 3)');
  perform pg_temp.e246_ok(public.booking_link_cap246(' PRO ') = 2, 'the plan name is read trimmed and lower case');
  perform pg_temp.e246_ok(public.booking_link_cap246('business') = 20, 'Business has 20 links');
  perform pg_temp.e246_ok(public.booking_link_cap246('business_pro') is null and public.booking_link_cap246('business_premium') is null
                          and public.booking_link_cap246('business_max') is null, 'above Business there is no cap');
  perform pg_temp.e246_ok(public.booking_link_ok246('pro', 2) and not public.booking_link_ok246('pro', 3) and not public.booking_link_ok246('pro', null), 'Pro holds exactly 2');
  perform pg_temp.e246_ok(public.booking_link_ok246('basic', 1) and not public.booking_link_ok246('basic', 2), 'Basic holds exactly 1');
  perform pg_temp.e246_ok(public.booking_link_ok246('business_max', null) and public.booking_link_ok246('a_later_plan', 50) and not public.booking_link_ok246('business_pro', 5),
                          'a dearer package holds no cap or at least the Business number, never less');
  perform pg_temp.e246_ok((select bool_and(ok) from public.booking_link_audit246()), 'the self-audit holds after the apply');
  perform pg_temp.e246_ok(not exists (select 1 from public.booking_link_drift246()), 'the drift census is empty after the apply');
  perform pg_temp.e246_ok((select limit_value from public.chat_phase_entitlements where plan = 'pro' and feature = 'booking_links') is not distinct from
                          (select 2 where exists (select 1 from public.chat_phase_entitlements where plan = 'pro' and feature = 'booking_links')),
                          'the Pro entitlement row (when present) says 2');
  begin
    select count(*) into n0 from public.org_system_ledger225 where kind = 'booking.cap';
    -- the door: a dry run and a second apply change nothing and write no line
    perform pg_temp.e246_ok(not exists (select 1 from public.booking_link_caps_apply246(false) where changed), 'a dry run after the apply reports nothing to change');
    perform pg_temp.e246_ok(not exists (select 1 from public.booking_link_caps_apply246(true) where changed), 'a second apply changes nothing');
    select count(*) into n1 from public.org_system_ledger225 where kind = 'booking.cap';
    perform pg_temp.e246_ok(n1 = n0, 'a second apply writes no ledger line');
    -- REFUSALS on the entitlement rows
    perform pg_temp.e246_ok(pg_temp.e246_refused($s$insert into public.chat_phase_entitlements (plan, feature, allowed, limit_value, note) values ('pro', 'booking_links', true, 3, 'e246 probe')
        on conflict (plan, feature) do update set limit_value = 3$s$), 'REFUSAL: Pro can not be set back to 3 links');
    perform pg_temp.e246_ok(pg_temp.e246_refused($s$insert into public.chat_phase_entitlements (plan, feature, allowed, limit_value, note) values ('basic', 'booking_links', true, 2, 'e246 probe')
        on conflict (plan, feature) do update set limit_value = 2$s$), 'REFUSAL: Basic can not be given 2 links');
    perform pg_temp.e246_ok(pg_temp.e246_refused($s$insert into public.chat_phase_entitlements (plan, feature, allowed, limit_value, note) values ('e246_dearer_plan', 'booking_links', true, 5, 'e246 probe')$s$),
        'REFUSAL: a package outside the three named ones can not hold fewer links than Business');
    perform pg_temp.e246_ok(not pg_temp.e246_refused($s$insert into public.chat_phase_entitlements (plan, feature, allowed, limit_value, note) values ('e246_dearer_plan', 'booking_links', true, null, 'e246 probe')$s$),
        'a package above Business with no cap is accepted');
    perform pg_temp.e246_ok(not pg_temp.e246_refused($s$insert into public.chat_phase_entitlements (plan, feature, allowed, limit_value, note) values ('e246_dearer_plan', 'e246_other_feature', true, 3, 'e246 probe')$s$),
        'another feature of the table is never judged by this wall');
    -- REFUSALS on the catalog and the promise row
    if has_cat and exists (select 1 from public.plan_catalog where plan = 'pro' and limits ? 'booking_links') then
      perform pg_temp.e246_ok(pg_temp.e246_refused($s$update public.plan_catalog set limits = jsonb_set(limits, '{booking_links}', '3') where plan = 'pro'$s$), 'REFUSAL: the catalog can not say Pro 3');
      perform pg_temp.e246_ok(not pg_temp.e246_refused($s$update public.plan_catalog set limits = limits where plan = 'pro'$s$), 'a catalog write that keeps Pro 2 passes');
    end if;
    if has_prom and exists (select 1 from public.plan_promises where plan = 'pro' and feature = 'booking_links') then
      perform pg_temp.e246_ok(pg_temp.e246_refused($s$update public.plan_promises set promised = 3 where plan = 'pro' and feature = 'booking_links'$s$), 'REFUSAL: the promise row can not say Pro 3');
    end if;
    select count(*) into n1 from public.org_system_ledger225 where kind = 'booking.cap';
    perform pg_temp.e246_ok(n1 = n0, 'a refused write leaves no booking.cap line');
    raise exception using errcode = 'P0E4Y', message = 'E246 selftest rollback';
  exception when sqlstate 'P0E4Y' then null;
  end;
end $selftest$;

-- 8. the install line on the E225 ledger (once per content), with the SHA-256 AND SHA-512 of the bodies
do $install$
declare body text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into body from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname in ('booking_link_known246', 'booking_link_cap246', 'booking_link_ok246', 'booking_link_caps_apply246',
         'booking_link_drift246', 'booking_link_over246', 'booking_link_wall246', 'booking_link_audit246');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E246'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E246', jsonb_build_object('what', 'public booking links by package: Basic 1, Pro 2, Business 20, above no cap; one rule, three places, walled',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex')));
  end if;
end $install$;

select set_config('anexo.e246_install', 'off', false);
