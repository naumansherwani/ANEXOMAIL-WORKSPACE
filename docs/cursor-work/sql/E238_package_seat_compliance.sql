
-- E238 STRICT SEAT COMPLIANCE FOR EVERY PACKAGE: A COMPANY NEVER HOLDS ONE PERSON MORE THAN ITS PACKAGE ALLOWS, A REMOVED PERSON'S SEAT STAYS HELD UNTIL SUPPORT RELEASES IT
--   (awam, phase BL-AWAM-BASE sub-phase BASE-30; 14 Dec 2026; his 00:43 PKT words: NOT PER USER, PER MONTH, HOW MANY USERS = STRICT COMPLIANCE IN THE DATABASE, A COMPANY CANNOT KEEP ONE USER MORE,
--   THE DATABASE COUNTS EVERY USER, IF A COMPANY FIRES AN EMPLOYEE THE HUB MUST KNOW, SUPER STRICT, HIS CHAIRMAN WORDS; and 01:17 PKT: BILKUL DUNIYA KA SAB SE STRICT ANEXOMAIL POLICY WALA SQL LIKHO,
--   AGAR KOI FIRE KIYA HAI TOH resolved@anexomail.com SE RABTA KARAY, SUPPORT TEAM 48 HOURS BUSINESS DAYS MAIN PERMISSION DAI GI, BAR BAR SQL NAHI LIKH SAKTAY, HUB KO IKHTIYAR DO, SIRF EK BUTTON
--   SE MASLA SOLVE HO JAYE, YEH S4 MAIN HUB SIDE MAIN ADD HOGA, ALAG LANE, MIX NAHI HOGA).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E238.sql
-- SCHEMA-FIRST: read before writing: the live snapshot of 8 Dec 2026: public.org_members (id, org_id FK organisations, user_id FK auth.users, role org_role enum, created_at, email, status, unique
--   org_id+user_id), public.org_invitations (status pending|accepted|revoked|expired, expires_at default now()+14 days, email lower, FK organisations on delete cascade), public.organisations
--   (owner_id FK auth.users). His live CHECK_E237 21 of 21 (13 Dec): package_seat_cap Basic 5, Pro 20, Business 60, Business Pro 570, Business Premium 7 000, Business Max 125 000 (card Unlimited).
-- ADVANCE-RESEARCH: [BL-AWAM-BASE] BASE-30. Seat licensing as the large suites do it, made stricter: a seat is counted for every active person AND every open invitation (an invitation that has not
--   expired already promises a seat), and a person who leaves keeps the seat HELD until the provider's support releases it after the company asks (the company cannot free seats by itself, so it
--   cannot rotate people through one seat). Microsoft 365 (learn.microsoft.com, delete a user, read 14 Dec 2026): deleting a user does not lower the licence count, the account keeps paying until the
--   licence is removed in a separate step; Google Workspace keeps a former employee on an Archived User licence: so licences belong to the buying account, never to a domain or a company row.
--   Serialised with one advisory lock PER BUYER so two adds in two of his companies can never both take the last seat. Business days are Monday to Friday in UTC.
-- E-SERIES-READ: E201 (package_seat_cap and package_fact = HIS TABLE, package_seat_guard201 and its advisory lock key pkg_seat:<org> with 201, package_seat_level for the 90 and 95 percent levels,
--   package_cap_ledger kind raise = a contract raise of one company; its own honest limit: a company with no running subscription was NOT capped), E237 (package_org_seats237: the package of a company
--   is read from the owner's sold plan first, then E201; this file uses it so contract companies are capped too), E225 (org_ledger_append225: the SHA-256 AND SHA-512 governance chain, one line
--   per hold and per release), E224 (org_members history and the revoke door: a revoke is a status change, so the hold is taken by a trigger and no door has to remember it), E33 (org_invitations:
--   status and expires_at), E232 (org_actor_set232: who made the change is kept by the member history; this file never invents a name), E230 (one door for a change, dry run by default).
--
-- WHAT THIS FILE DOES (nothing of E201 or E237 is edited; E201's guard TRIGGER is replaced by the stricter one, its function stays):
--   1. THE COUNT BELONGS TO THE BUYER, NOT TO A COMPANY ROW (his 14 Dec 01:38 PKT word: COMPANY SYSTEM ZARURI NAHI HAI, AGAR KISI NE PACKAGE LIYA HAIN WOH JO MARZI KARAY, HUMRI GINTI
--      USER / EMPLOYEES SE HAI). package_seat_plan238(org): the package the account holder (organisations.owner_id) bought, read from three witnesses: entitlement_state (a contract waiting in
--      pending_plan counts), the sold plan in trial_accounts, the E201 subscription; the LARGEST valid package wins, so a buyer is never held below a package he holds. One holder = one package =
--      one count across every company he owns (the per-tenant licence count of Google Workspace and Microsoft 365; a second company never multiplies seats; one person in two of his companies is
--      one seat). NO SILENT SMALLEST PACKAGE: with no package found the cap is empty and only the holder himself may be added (sign-up never breaks), everybody else gets a plain sentence that
--      names resolved@anexomail.com. A contract raise of E201 (package_cap_ledger kind raise) of any of his companies still counts.
--   2. package_seat_used238(org): distinct PEOPLE of the buyer: active people + open invitations (pending, not expired) + held seats, across every company he owns.
--   3. org_members guard (BEFORE insert / update of status, org_id): a person is admitted only while used < cap. Business Max is capped at 125 000 too (the card says Unlimited).
--   4. org_invitations guard: a new open invitation is refused when the company is full (an invitation already promises a seat).
--   5. A person who stops being active (status change, moved away, deleted) leaves a HELD seat in package_seat_holds238 (append-only, SHA-256 AND SHA-512 chain checked by the database, only the
--      one-time release stamp may be written later). The email is NEVER stored: only its SHA-256, so support can match the address the company writes to resolved@anexomail.com.
--   6. The same person coming back takes his own held seat back (state returned), so he is never counted twice.
--   7. ONE door for the Hub: package_seat_release238(hold, ticket, actor, reason, apply default false): dry run first, refusals as data, one line on the E225 chain. The Hub BUTTON is ORG-S4 (Hub lane,
--      its own install, never mixed with awam code).
--   8. The Hub feed: package_seat_census238() (one row per buyer, counts only, no name, no email, no person id), package_seat_no_package238() (people waiting on an account with no package) and package_seat_hold_find238(org, email) (finds a hold by the hash of the address support received).
--   9. The 48 business hour clock (package_seat_due238) and the overdue count in the census.
--  10. A drift census of companies already over their cap (reported, never changed), a DDL guard, a selftest with refusals (rolled back, SQLSTATE P0E38), the install line on the E225 ledger.

do $pre$
declare t text;
begin
  perform set_config('anexo.e238_install', 'on', false);   -- the DDL guard of this file lets this file repair its own walls; cleared at the end
  foreach t in array array['org_members','package_seat_cap','package_fact','package_cap_ledger','org_system_ledger225'] loop
    if to_regclass('public.' || t) is null then raise exception 'E238: public.% is missing; nothing was changed (run E201, E225 and E237 first)', t; end if;
  end loop;
  if to_regprocedure('public.package_org_seats237(uuid)') is null then raise exception 'E238: E237 is missing (package_org_seats237); nothing was changed'; end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E238: E225 is missing (org_ledger_append225); nothing was changed'; end if;
  if to_regprocedure('public.package_seat_level(integer,integer,integer,integer)') is null then raise exception 'E238: E201 is missing (package_seat_level); nothing was changed'; end if;
end
$pre$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. pure decisions (no table is read): admit, the business day clock, the shapes the release door accepts
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_seat_admit238(p_used integer, p_cap integer) returns boolean
language sql immutable parallel safe set search_path = pg_catalog as $f$
  select p_cap is not null and p_cap > 0 and coalesce(p_used, 0) >= 0 and coalesce(p_used, 0) < p_cap   -- no cap known = no admission (strict, never open)
$f$;

create or replace function public.package_seat_due238(p_from timestamptz, p_hours integer default 48) returns timestamptz
language plpgsql immutable parallel safe set search_path = pg_catalog as $f$
declare cur timestamp := (p_from at time zone 'UTC'); left_s numeric := greatest(coalesce(p_hours, 48), 0) * 3600; day_end timestamp; step numeric; i integer := 0;
begin
  if p_from is null then return null; end if;
  while left_s > 0 loop
    i := i + 1;
    if i > 400 then raise exception 'E238: the business clock did not finish'; end if;
    if extract(isodow from cur) in (6, 7) then
      cur := date_trunc('day', cur) + make_interval(days => (8 - extract(isodow from cur)::integer));   -- Saturday or Sunday: jump to Monday 00:00 UTC
      continue;
    end if;
    day_end := date_trunc('day', cur) + interval '1 day';
    step := least(left_s, extract(epoch from (day_end - cur)));
    cur := cur + make_interval(secs => step);
    left_s := left_s - step;
  end loop;
  return cur at time zone 'UTC';
end
$f$;

create or replace function public.package_seat_ticket_ok238(p_ticket text) returns boolean
language sql immutable parallel safe set search_path = pg_catalog as $f$
  select coalesce(p_ticket ~ '^[A-Za-z0-9][A-Za-z0-9._-]{5,63}$', false)
$f$;
create or replace function public.package_seat_actor_ok238(p_actor text) returns boolean
language sql immutable parallel safe set search_path = pg_catalog as $f$
  select coalesce(p_actor ~ '^[a-z0-9][a-z0-9._@-]{2,79}$', false)
$f$;
create or replace function public.package_seat_email_hash238(p_email text) returns text
language sql immutable parallel safe set search_path = pg_catalog, public, extensions as $f$
  select case when p_email is null or btrim(p_email) = '' then null else encode(sha256(convert_to(lower(btrim(p_email)), 'UTF8')), 'hex') end
$f$;
revoke all on function public.package_seat_admit238(integer, integer) from public, anon, authenticated;
revoke all on function public.package_seat_due238(timestamptz, integer) from public, anon, authenticated;
revoke all on function public.package_seat_ticket_ok238(text) from public, anon, authenticated;
revoke all on function public.package_seat_actor_ok238(text) from public, anon, authenticated;
revoke all on function public.package_seat_email_hash238(text) from public, anon, authenticated;
grant execute on function public.package_seat_due238(timestamptz, integer) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. the held seats: append-only, SHA-256 AND SHA-512 chain, forced row level security, no client right
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.package_seat_holds238 (
  seq            bigint generated always as identity primary key,
  org_id         uuid not null,
  user_id        uuid,
  member_id      uuid,
  email_sha256   text check (email_sha256 is null or email_sha256 ~ '^[0-9a-f]{64}$'),
  plan           text,
  reason         text not null check (reason in ('member_inactive', 'member_moved', 'member_deleted')),
  held_at        timestamptz not null default clock_timestamp(),
  due_at         timestamptz not null,
  state          text not null default 'held' check (state in ('held', 'released', 'returned')),
  closed_at      timestamptz,
  closed_by      text check (closed_by is null or closed_by ~ '^[a-z0-9][a-z0-9._@-]{2,79}$'),
  ticket         text check (ticket is null or ticket ~ '^[A-Za-z0-9][A-Za-z0-9._-]{5,63}$'),
  close_reason   text check (close_reason is null or char_length(close_reason) between 10 and 500),
  prev_hash      text check (prev_hash is null or prev_hash ~ '^[0-9a-f]{64}$'),
  hash           text not null check (hash ~ '^[0-9a-f]{64}$'),
  prev_hash512   text check (prev_hash512 is null or prev_hash512 ~ '^[0-9a-f]{128}$'),
  hash512        text not null check (hash512 ~ '^[0-9a-f]{128}$'),
  constraint package_seat_holds238_closed check ((state = 'held') = (closed_at is null)),
  constraint package_seat_holds238_release check (state <> 'released' or (closed_by is not null and ticket is not null and close_reason is not null))
);
create index if not exists package_seat_holds238_open on public.package_seat_holds238 (org_id) where state = 'held';
create index if not exists package_seat_holds238_user on public.package_seat_holds238 (org_id, user_id) where state = 'held';
create index if not exists package_seat_holds238_mail on public.package_seat_holds238 (org_id, email_sha256) where state = 'held';

alter table public.package_seat_holds238 enable row level security;
alter table public.package_seat_holds238 force row level security;
revoke all on public.package_seat_holds238 from public, anon, authenticated;
grant select on public.package_seat_holds238 to service_role;
drop policy if exists package_seat_holds238_read on public.package_seat_holds238;
create policy package_seat_holds238_read on public.package_seat_holds238 for select to service_role using (true);
drop policy if exists package_seat_holds238_owner on public.package_seat_holds238;
create policy package_seat_holds238_owner on public.package_seat_holds238 for all to public using (current_user = (select r.rolname from pg_class c join pg_roles r on r.oid = c.relowner where c.oid = 'public.package_seat_holds238'::regclass)) with check (current_user = (select r.rolname from pg_class c join pg_roles r on r.oid = c.relowner where c.oid = 'public.package_seat_holds238'::regclass));
drop policy if exists package_seat_holds238_deny on public.package_seat_holds238;
create policy package_seat_holds238_deny on public.package_seat_holds238 as restrictive for all to anon, authenticated using (false) with check (false);

create or replace function public.package_seat_hold_canon238(h public.package_seat_holds238) returns text
language sql immutable parallel safe set search_path = pg_catalog as $f$
  select concat_ws('|', 'E238', h.seq::text, h.org_id::text, coalesce(h.user_id::text, ''), coalesce(h.member_id::text, ''), coalesce(h.email_sha256, ''), coalesce(h.plan, ''),
                   h.reason, to_char(h.held_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), to_char(h.due_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'))
$f$;

create or replace function public.package_seat_holds238_seal() returns trigger
language plpgsql security definer set search_path = public, extensions, pg_temp as $f$
declare last_row public.package_seat_holds238;
begin
  perform pg_advisory_xact_lock(hashtextextended('pkg_seat_holds238', 238));
  select * into last_row from public.package_seat_holds238 order by seq desc limit 1;
  new.state := 'held'; new.closed_at := null; new.closed_by := null; new.ticket := null; new.close_reason := null;
  new.held_at := coalesce(new.held_at, clock_timestamp());
  new.due_at := public.package_seat_due238(new.held_at, 48);
  new.prev_hash := last_row.hash; new.prev_hash512 := last_row.hash512;
  new.hash := encode(sha256(convert_to(coalesce(last_row.hash, '') || '|' || public.package_seat_hold_canon238(new), 'UTF8')), 'hex');
  new.hash512 := encode(sha512(convert_to(coalesce(last_row.hash512, '') || '|' || public.package_seat_hold_canon238(new), 'UTF8')), 'hex');
  return new;
end
$f$;
create or replace function public.package_seat_holds238_wall() returns trigger
language plpgsql set search_path = public, pg_temp as $f$
begin
  if tg_op = 'DELETE' then raise exception 'E238: a held seat is never deleted (append-only record)' using errcode = '42501'; end if;
  if tg_op = 'TRUNCATE' then raise exception 'E238: the held seats are never truncated' using errcode = '42501'; end if;
  if old.state <> 'held' then raise exception 'E238: hold % is already closed (%); a closed hold never changes', old.seq, old.state using errcode = '42501'; end if;
  if new.state not in ('released', 'returned') then raise exception 'E238: a hold can only be released or returned' using errcode = '42501'; end if;
  if (new.seq, new.org_id, new.user_id, new.member_id, new.email_sha256, new.plan, new.reason, new.held_at, new.due_at, new.prev_hash, new.hash, new.prev_hash512, new.hash512)
     is distinct from (old.seq, old.org_id, old.user_id, old.member_id, old.email_sha256, old.plan, old.reason, old.held_at, old.due_at, old.prev_hash, old.hash, old.prev_hash512, old.hash512) then
    raise exception 'E238: only the closing stamp of a hold may be written' using errcode = '42501';
  end if;
  return new;
end
$f$;
revoke all on function public.package_seat_holds238_seal() from public, anon, authenticated;
revoke all on function public.package_seat_holds238_wall() from public, anon, authenticated;
drop trigger if exists package_seat_holds238_seal on public.package_seat_holds238;
create trigger package_seat_holds238_seal before insert on public.package_seat_holds238 for each row execute function public.package_seat_holds238_seal();
drop trigger if exists package_seat_holds238_wall on public.package_seat_holds238;
create trigger package_seat_holds238_wall before update or delete on public.package_seat_holds238 for each row execute function public.package_seat_holds238_wall();
drop trigger if exists package_seat_holds238_truncate on public.package_seat_holds238;
create trigger package_seat_holds238_truncate before truncate on public.package_seat_holds238 for each statement execute function public.package_seat_holds238_wall();
alter table public.package_seat_holds238 enable always trigger package_seat_holds238_seal;
alter table public.package_seat_holds238 enable always trigger package_seat_holds238_wall;
alter table public.package_seat_holds238 enable always trigger package_seat_holds238_truncate;

create or replace function public.package_seat_hold_verify238() returns jsonb
language plpgsql stable security definer set search_path = public, extensions, pg_temp as $f$
declare h public.package_seat_holds238; p256 text; p512 text; n bigint := 0;
begin
  for h in select * from public.package_seat_holds238 order by seq loop
    n := n + 1;
    if h.prev_hash is distinct from p256 or h.prev_hash512 is distinct from p512 then return jsonb_build_object('ok', false, 'at', h.seq, 'why', 'link'); end if;
    if h.hash <> encode(sha256(convert_to(coalesce(p256, '') || '|' || public.package_seat_hold_canon238(h), 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'at', h.seq, 'why', 'sha256'); end if;
    if h.hash512 <> encode(sha512(convert_to(coalesce(p512, '') || '|' || public.package_seat_hold_canon238(h), 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'at', h.seq, 'why', 'sha512'); end if;
    p256 := h.hash; p512 := h.hash512;
  end loop;
  return jsonb_build_object('ok', true, 'rows', n);
end
$f$;
revoke all on function public.package_seat_hold_verify238() from public, anon, authenticated;
grant execute on function public.package_seat_hold_verify238() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. the package of the buyer and the count of his people (across every company he owns)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the package belongs to the BUYER (the account holder who owns the company), not to the company row (his 14 Dec 01:38 word: the count is people, not companies).
-- One holder, one package, one count: the people of every company that holder owns share the seats of the package he bought (the per-tenant licence count of the
-- large workspaces), so a second company never multiplies seats. There is NO silent smallest package: a holder with no package found has no cap and only he himself may
-- be added until a package is active (sign-up never breaks); everybody else is refused with a plain sentence.
create or replace function public.package_seat_holder238(p_org uuid) returns uuid
language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare h uuid;
begin
  if p_org is null or to_regclass('public.organisations') is null then return null; end if;
  execute 'select owner_id from public.organisations where id = $1' into h using p_org;
  return h;
end
$f$;

-- every company of one holder (just the company itself when no holder is known)
create or replace function public.package_seat_orgs238(p_org uuid) returns uuid[]
language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare h uuid; a uuid[];
begin
  h := public.package_seat_holder238(p_org);
  if h is null then return array[p_org]; end if;
  execute 'select coalesce(array_agg(id order by id), array[]::uuid[]) from public.organisations where owner_id = $1' into a using h;
  if not (p_org = any(a)) then a := a || p_org; end if;
  return a;
end
$f$;

-- the package the holder really bought, read from three witnesses; the LARGEST valid one wins, so a buyer is never held below a package he holds
-- (a Max contract waiting in pending_plan still counts from entitlement_state; a plan name outside the chart is never a package)
create or replace function public.package_seat_plan238(p_org uuid)
returns table (plan text, source text)
language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare h uuid; best text; best_src text; best_cap integer := -1; pl text;
begin
  h := public.package_seat_holder238(p_org);
  if h is not null and to_regclass('public.entitlement_state') is not null then
    execute 'select e.plan from public.entitlement_state e where e.user_id = $1 and (e.active_until is null or e.active_until > now()) limit 1' into pl using h;
    if pl is not null and exists (select 1 from public.package_seat_cap k where k.plan = pl) and (select k.seat_cap from public.package_seat_cap k where k.plan = pl) > best_cap then
      best := pl; best_src := 'entitlement'; best_cap := (select k.seat_cap from public.package_seat_cap k where k.plan = pl);
    end if;
  end if;
  pl := null;
  if h is not null and to_regclass('public.trial_accounts') is not null then
    execute 'select t.plan from public.trial_accounts t where t.user_id = $1 limit 1' into pl using h;
    if pl is not null and exists (select 1 from public.package_seat_cap k where k.plan = pl) and (select k.seat_cap from public.package_seat_cap k where k.plan = pl) > best_cap then
      best := pl; best_src := 'account'; best_cap := (select k.seat_cap from public.package_seat_cap k where k.plan = pl);
    end if;
  end if;
  pl := null;
  if to_regprocedure('public.package_of_org201(uuid)') is not null then
    execute 'select public.package_of_org201($1)' into pl using p_org;
    if pl is not null and exists (select 1 from public.package_seat_cap k where k.plan = pl) and (select k.seat_cap from public.package_seat_cap k where k.plan = pl) > best_cap then
      best := pl; best_src := 'subscription'; best_cap := (select k.seat_cap from public.package_seat_cap k where k.plan = pl);
    end if;
  end if;
  return query select best, coalesce(best_src, 'no_package');
end
$f$;

create or replace function public.package_seat_cap238(p_org uuid)
returns table (plan text, cap integer, card_unlimited boolean, source text)
language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare pl text; src text; base integer; raised integer;
begin
  select x.plan, x.source into pl, src from public.package_seat_plan238(p_org) x;
  if pl is null then
    return query select null::text, null::integer, false, 'no_package'::text;      -- never a silent smallest package
    return;
  end if;
  select k.seat_cap into base from public.package_seat_cap k where k.plan = pl;
  select max(l.cap) into raised from public.package_cap_ledger l where l.org_id = any(public.package_seat_orgs238(p_org)) and l.kind = 'raise' and l.plan = pl;   -- a contract raise of any of his companies
  return query select pl, greatest(base, coalesce(raised, 0)), coalesce((select f.seats_unlimited_card from public.package_fact f where f.plan = pl), false),
                      case when raised is not null and raised > base then 'contract_raise' else src end;
end
$f$;

-- the count: PEOPLE across every company of the holder. One person is one seat even when he works in two of the holder's companies.
create or replace function public.package_seat_used238(p_org uuid, p_skip_member uuid default null, p_skip_user uuid default null, p_skip_email text default null, p_skip_invite uuid default null)
returns table (active integer, pending integer, held integer, used integer)
language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare orgs uuid[]; a integer; p integer := 0; h integer;
begin
  orgs := public.package_seat_orgs238(p_org);
  select count(distinct coalesce(m.user_id::text, lower(m.email), m.id::text))::integer into a from public.org_members m
   where m.org_id = any(orgs) and coalesce(m.status, 'active') = 'active' and m.id is distinct from p_skip_member
     and (p_skip_user is null or m.user_id is distinct from p_skip_user);
  if to_regclass('public.org_invitations') is not null then
    execute 'select count(distinct i.email)::integer from public.org_invitations i where i.org_id = any($1) and i.status = ''pending'' and i.expires_at > now()
               and i.id is distinct from $2 and ($3::text is null or i.email <> lower(btrim($3)))
               and not exists (select 1 from public.org_members m where m.org_id = any($1) and coalesce(m.status, ''active'') = ''active'' and lower(m.email) = i.email)'
      into p using orgs, p_skip_invite, p_skip_email;
  end if;
  select count(distinct coalesce(s.user_id::text, s.email_sha256, s.seq::text))::integer into h from public.package_seat_holds238 s
   where s.org_id = any(orgs) and s.state = 'held' and (p_skip_user is null or s.user_id is distinct from p_skip_user)
     and not exists (select 1 from public.org_members m where m.org_id = any(orgs) and coalesce(m.status, 'active') = 'active' and m.user_id = s.user_id);
  return query select a, p, h, a + p + h;
end
$f$;

-- one lock per holder: two adds in two of his companies never both pass
create or replace function public.package_seat_lock238(p_org uuid) returns void
language plpgsql security definer set search_path = public, pg_temp as $f$
begin
  perform pg_advisory_xact_lock(hashtextextended('pkg_seat_holder:' || coalesce(public.package_seat_holder238(p_org), p_org)::text, 238));
end
$f$;
revoke all on function public.package_seat_holder238(uuid) from public, anon, authenticated;
revoke all on function public.package_seat_orgs238(uuid) from public, anon, authenticated;
revoke all on function public.package_seat_plan238(uuid) from public, anon, authenticated;
revoke all on function public.package_seat_lock238(uuid) from public, anon, authenticated;
revoke all on function public.package_seat_cap238(uuid) from public, anon, authenticated;
revoke all on function public.package_seat_used238(uuid, uuid, uuid, text, uuid) from public, anon, authenticated;
grant execute on function public.package_seat_plan238(uuid) to service_role;
grant execute on function public.package_seat_cap238(uuid) to service_role;
grant execute on function public.package_seat_used238(uuid, uuid, uuid, text, uuid) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. the guards: a person and an invitation are admitted only while the company has a free seat
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_seat_guard238() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $f$
declare c record; u record; h uuid;
begin
  if coalesce(new.status, 'active') <> 'active' then return new; end if;
  if tg_op = 'UPDATE' and coalesce(old.status, 'active') = 'active' and old.org_id is not distinct from new.org_id then return new; end if;   -- nobody new takes a seat
  if to_regprocedure('public.class_of_org240(uuid)') is not null then                                                                        -- his 14 Dec 2026 04:58 word: NO LIMIT ON THE FOUNDER
    if public.class_of_org240(new.org_id) = 'founder' then return new; end if;                                                              -- a founder company is not a customer: no package, no seat count
  end if;
  perform public.package_seat_lock238(new.org_id);                                                                                           -- one lock per buyer
  if new.user_id is not null and exists (select 1 from public.org_members m where m.org_id = any(public.package_seat_orgs238(new.org_id))
                                          and m.id is distinct from new.id and m.user_id = new.user_id and coalesce(m.status, 'active') = 'active') then
    return new;                                                                                                                               -- the same person already holds a seat of this buyer
  end if;
  select * into c from public.package_seat_cap238(new.org_id);
  if c.cap is null then
    h := public.package_seat_holder238(new.org_id);
    if h is not null and new.user_id is not distinct from h then return new; end if;                                                         -- the buyer himself, always
    raise exception 'no active package on this account yet: only the account holder can be added until a plan is active. Choose a plan, or write to resolved@anexomail.com'
      using errcode = 'check_violation', hint = 'E238';
  end if;
  select * into u from public.package_seat_used238(new.org_id, new.id, new.user_id, new.email, null);                                         -- his own held seat and his own invitation are his
  if not public.package_seat_admit238(u.used, c.cap) then
    raise exception 'seat limit reached: the % package allows % people; this account uses % (% active, % invited, % held after leaving). A held seat is released by support: write to resolved@anexomail.com',
      c.plan, c.cap, u.used, u.active, u.pending, u.held using errcode = 'check_violation', hint = 'E238';
  end if;
  return new;
end
$f$;

create or replace function public.package_seat_invite_guard238() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $f$
declare c record; u record;
begin
  if new.status <> 'pending' or new.expires_at <= now() then return new; end if;
  if to_regprocedure('public.class_of_org240(uuid)') is not null then
    if public.class_of_org240(new.org_id) = 'founder' then return new; end if;                                                              -- no limit on the founder (his 14 Dec 2026 04:58 word)
  end if;
  if tg_op = 'UPDATE' and old.status = 'pending' and old.org_id is not distinct from new.org_id and old.expires_at > now() then return new; end if;   -- already counted
  perform public.package_seat_lock238(new.org_id);
  if exists (select 1 from public.org_members m where m.org_id = any(public.package_seat_orgs238(new.org_id)) and coalesce(m.status, 'active') = 'active' and lower(m.email) = lower(new.email)) then return new; end if;   -- already one of his people
  select * into c from public.package_seat_cap238(new.org_id);
  if c.cap is null then
    raise exception 'no active package on this account yet: invitations can be sent once a plan is active. Choose a plan, or write to resolved@anexomail.com'
      using errcode = 'check_violation', hint = 'E238';
  end if;
  select * into u from public.package_seat_used238(new.org_id, null, null, null, new.id);
  if not public.package_seat_admit238(u.used, c.cap) then
    raise exception 'seat limit reached: the % package allows % people; this account uses % (% active, % invited, % held after leaving). No new invitation can be sent',
      c.plan, c.cap, u.used, u.active, u.pending, u.held using errcode = 'check_violation', hint = 'E238';
  end if;
  return new;
end
$f$;

-- a person who stops being active leaves a held seat; the same person coming back takes it back
create or replace function public.package_seat_hold_take238() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $f$
declare why text; o_org uuid; c record; s bigint;
begin
  if tg_op = 'DELETE' then
    if coalesce(old.status, 'active') <> 'active' then return null; end if;
    if to_regclass('public.organisations') is not null and not exists (select 1 from public.organisations o where o.id = old.org_id) then return null; end if;   -- the company itself is gone
    why := 'member_deleted'; o_org := old.org_id;
  elsif coalesce(old.status, 'active') = 'active' and old.org_id is distinct from new.org_id then
    why := 'member_moved'; o_org := old.org_id;
  elsif coalesce(old.status, 'active') = 'active' and coalesce(new.status, 'active') <> 'active' then
    why := 'member_inactive'; o_org := old.org_id;
  else
    return null;
  end if;
  if old.user_id is not null and exists (select 1 from public.org_members m where m.org_id = any(public.package_seat_orgs238(o_org)) and m.user_id = old.user_id
                                          and coalesce(m.status, 'active') = 'active') then
    return null;                                                                                -- still one of the same buyer's people: his seat never left
  end if;
  select * into c from public.package_seat_cap238(o_org);
  insert into public.package_seat_holds238 (org_id, user_id, member_id, email_sha256, plan, reason, due_at)
  values (o_org, old.user_id, old.id, public.package_seat_email_hash238(old.email), c.plan, why, clock_timestamp())
  returning seq into s;
  perform public.org_ledger_append225('package.seat_hold', o_org::text, jsonb_build_object('hold', s, 'reason', why, 'plan', c.plan, 'file', 'E238'));
  return null;
end
$f$;
create or replace function public.package_seat_hold_return238() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $f$
declare s bigint;
begin
  if coalesce(new.status, 'active') <> 'active' then return null; end if;
  if tg_op = 'UPDATE' and coalesce(old.status, 'active') = 'active' and old.org_id is not distinct from new.org_id then return null; end if;
  for s in select h.seq from public.package_seat_holds238 h where h.org_id = new.org_id and h.user_id = new.user_id and h.state = 'held' order by h.seq loop
    update public.package_seat_holds238 set state = 'returned', closed_at = clock_timestamp(), closed_by = 'system', close_reason = 'the same person became active again'
     where seq = s;
    perform public.org_ledger_append225('package.seat_return', new.org_id::text, jsonb_build_object('hold', s, 'file', 'E238'));
  end loop;
  return null;
end
$f$;
revoke all on function public.package_seat_guard238() from public, anon, authenticated;
revoke all on function public.package_seat_invite_guard238() from public, anon, authenticated;
revoke all on function public.package_seat_hold_take238() from public, anon, authenticated;
revoke all on function public.package_seat_hold_return238() from public, anon, authenticated;

drop trigger if exists org_members_package_seat_guard on public.org_members;          -- E201's looser guard (no package = not capped) is replaced; its function stays word for word
drop trigger if exists org_members_package_seat_guard238 on public.org_members;
create trigger org_members_package_seat_guard238 before insert or update of status, org_id on public.org_members for each row execute function public.package_seat_guard238();
drop trigger if exists org_members_package_seat_hold238 on public.org_members;
create trigger org_members_package_seat_hold238 after update of status, org_id or delete on public.org_members for each row execute function public.package_seat_hold_take238();
drop trigger if exists org_members_package_seat_return238 on public.org_members;
create trigger org_members_package_seat_return238 after insert or update of status, org_id on public.org_members for each row execute function public.package_seat_hold_return238();
alter table public.org_members enable always trigger org_members_package_seat_guard238;
alter table public.org_members enable always trigger org_members_package_seat_hold238;
alter table public.org_members enable always trigger org_members_package_seat_return238;

do $inv$
begin
  if to_regclass('public.org_invitations') is not null then
    execute 'drop trigger if exists org_invitations_package_seat_guard238 on public.org_invitations';
    execute 'create trigger org_invitations_package_seat_guard238 before insert or update of status, org_id, expires_at on public.org_invitations for each row execute function public.package_seat_invite_guard238()';
    execute 'alter table public.org_invitations enable always trigger org_invitations_package_seat_guard238';
  else
    raise notice 'E238: public.org_invitations is missing; invitations are not counted on this database';
  end if;
end
$inv$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. the ONE door for the Hub (the button is ORG-S4, Hub lane): release a held seat after the company asked support
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_seat_release238(p_hold bigint, p_ticket text, p_actor text, p_reason text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $f$
declare h public.package_seat_holds238; seq_l bigint;
begin
  if p_hold is null then return jsonb_build_object('ok', false, 'refused', 'hold_required'); end if;
  if not public.package_seat_ticket_ok238(p_ticket) then return jsonb_build_object('ok', false, 'refused', 'bad_ticket'); end if;
  if not public.package_seat_actor_ok238(p_actor) or p_actor = 'system' then return jsonb_build_object('ok', false, 'refused', 'bad_actor'); end if;
  if p_reason is null or char_length(btrim(p_reason)) < 10 or char_length(btrim(p_reason)) > 500 then return jsonb_build_object('ok', false, 'refused', 'reason_10_to_500_characters'); end if;
  select * into h from public.package_seat_holds238 where seq = p_hold;
  if not found then return jsonb_build_object('ok', false, 'refused', 'unknown_hold'); end if;
  perform public.package_seat_lock238(h.org_id);
  select * into h from public.package_seat_holds238 where seq = p_hold;
  if h.state <> 'held' then return jsonb_build_object('ok', false, 'refused', 'not_held', 'state', h.state); end if;
  if not coalesce(p_apply, false) then
    return jsonb_build_object('ok', true, 'dry_run', true, 'would_release', h.seq, 'org_id', h.org_id, 'held_at', h.held_at, 'due_at', h.due_at, 'overdue', now() > h.due_at);
  end if;
  update public.package_seat_holds238 set state = 'released', closed_at = clock_timestamp(), closed_by = p_actor, ticket = p_ticket, close_reason = btrim(p_reason) where seq = h.seq;
  seq_l := public.org_ledger_append225('package.seat_release', h.org_id::text, jsonb_build_object('hold', h.seq, 'ticket', p_ticket, 'actor', p_actor, 'reason', btrim(p_reason),
                                       'within_48_business_hours', now() <= h.due_at, 'file', 'E238'));
  return jsonb_build_object('ok', true, 'released', h.seq, 'org_id', h.org_id, 'ledger_seq', seq_l, 'within_48_business_hours', now() <= h.due_at);
end
$f$;
revoke all on function public.package_seat_release238(bigint, text, text, text, boolean) from public, anon, authenticated;
grant execute on function public.package_seat_release238(bigint, text, text, text, boolean) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. the Hub feed: counts only (no name, no email, no person id), and the find by the hash of the address support received
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
drop function if exists public.package_seat_census238();   -- its row shape changed (one row per buyer)
create or replace function public.package_seat_census238()
returns table (org_id uuid, companies integer, plan text, cap integer, card_unlimited boolean, active integer, pending integer, held integer, used integer, free integer, level text, holds_overdue integer, oldest_hold_at timestamptz)
language plpgsql stable security definer set search_path = public, pg_temp as $f$
declare o uuid; g uuid[]; c record; u record; seen uuid[] := array[]::uuid[];
begin
  -- one row per BUYER (all his companies share one package), keyed by his first company; counts only: no name, no email, no person id
  for o in select distinct x.org_id from (select m.org_id from public.org_members m union select s.org_id from public.package_seat_holds238 s where s.state = 'held') x where x.org_id is not null order by 1 loop
    g := public.package_seat_orgs238(o);
    if g[1] = any(seen) then continue; end if;
    seen := seen || g[1];
    select * into c from public.package_seat_cap238(o);
    select * into u from public.package_seat_used238(o);
    return query select g[1], cardinality(g), coalesce(c.plan, 'no_package'), c.cap, c.card_unlimited, u.active, u.pending, u.held, u.used,
      case when c.cap is null then null else greatest(c.cap - u.used, 0) end,
      case when c.cap is null then 'no_package' when u.used > c.cap then 'over' else public.package_seat_level(u.used, c.cap, 90, 95) end,
      (select count(*)::integer from public.package_seat_holds238 s where s.org_id = any(g) and s.state = 'held' and s.due_at < now()),
      (select min(s.held_at) from public.package_seat_holds238 s where s.org_id = any(g) and s.state = 'held');
  end loop;
end
$f$;
create or replace function public.package_seat_hold_find238(p_org uuid, p_email text)
returns table (hold bigint, held_at timestamptz, reason text, due_at timestamptz, overdue boolean)
language sql stable security definer set search_path = public, pg_temp as $f$
  select s.seq, s.held_at, s.reason, s.due_at, now() > s.due_at from public.package_seat_holds238 s
   where s.org_id = p_org and s.state = 'held' and s.email_sha256 = public.package_seat_email_hash238(p_email) order by s.seq
$f$;
create or replace function public.package_seat_drift238()
returns table (org_id uuid, plan text, cap integer, used integer)
language sql stable security definer set search_path = public, pg_temp as $f$
  select c.org_id, c.plan, c.cap, c.used from public.package_seat_census238() c where c.used > c.cap
$f$;
-- holders whose people are more than the account holder himself while no package is found (reported, never changed)
create or replace function public.package_seat_no_package238()
returns table (org_id uuid, companies integer, used integer)
language sql stable security definer set search_path = public, pg_temp as $f$
  select c.org_id, c.companies, c.used from public.package_seat_census238() c where c.cap is null and c.used > 1
$f$;
revoke all on function public.package_seat_census238() from public, anon, authenticated;
revoke all on function public.package_seat_hold_find238(uuid, text) from public, anon, authenticated;
revoke all on function public.package_seat_drift238() from public, anon, authenticated;
revoke all on function public.package_seat_no_package238() from public, anon, authenticated;
grant execute on function public.package_seat_no_package238() to service_role;
grant execute on function public.package_seat_census238() to service_role;
grant execute on function public.package_seat_hold_find238(uuid, text) to service_role;
grant execute on function public.package_seat_drift238() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. the DDL guard: the strict seat walls cannot be switched off by a later statement
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_seat_guard238_ddl() returns event_trigger
language plpgsql set search_path = public, pg_temp as $f$
declare r record; bad text;
begin
  if current_setting('anexo.e238_install', true) = 'on' then return; end if;   -- this file itself (re)installs the walls inside its own transaction
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity = 'public.package_seat_holds238')
         or (r.object_type = 'trigger' and r.object_identity like 'org_members_package_seat_%238 on public.org_members')
         or (r.object_type = 'function' and r.object_identity like any (array['public.package_seat_guard238(%', 'public.package_seat_hold_take238(%', 'public.package_seat_cap238(%',
                                                                               'public.package_seat_used238(%', 'public.package_seat_release238(%'])) then
        raise exception 'E238 guard: % may not be dropped (every seat of every company is counted through it); disable the event trigger package_seat_guard238 on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
  else
    select string_agg(t.tgname::text || '=' || t.tgenabled::text, ', ') into bad from pg_trigger t
     where t.tgrelid = 'public.org_members'::regclass and t.tgname in ('org_members_package_seat_guard238', 'org_members_package_seat_hold238', 'org_members_package_seat_return238') and t.tgenabled <> 'A';
    if bad is not null then raise exception 'E238 guard: the seat triggers on org_members must stay ENABLE ALWAYS (%)', bad using errcode = '42501'; end if;
    if exists (select 1 from pg_trigger t where t.tgrelid = 'public.package_seat_holds238'::regclass and not t.tgisinternal and t.tgenabled <> 'A') then
      raise exception 'E238 guard: the walls of package_seat_holds238 must stay ENABLE ALWAYS' using errcode = '42501';
    end if;
    if exists (select 1 from pg_class c where c.oid = 'public.package_seat_holds238'::regclass and not (c.relrowsecurity and c.relforcerowsecurity)) then
      raise exception 'E238 guard: package_seat_holds238 must keep FORCE ROW LEVEL SECURITY' using errcode = '42501';
    end if;
    if exists (select 1 from information_schema.role_table_grants g where g.table_schema = 'public' and g.table_name = 'package_seat_holds238' and g.grantee in ('anon', 'authenticated')) then
      raise exception 'E238 guard: no client role may hold a right on package_seat_holds238' using errcode = '42501';
    end if;
  end if;
end
$f$;
revoke all on function public.package_seat_guard238_ddl() from public, anon, authenticated;

do $guard$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'package_seat_guard238') then
    begin
      create event trigger package_seat_guard238 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'GRANT', 'CREATE POLICY', 'ALTER POLICY')
        execute function public.package_seat_guard238_ddl();
    exception when insufficient_privilege then
      raise notice 'E238: the event trigger package_seat_guard238 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'package_seat_guard238_drop') then
    begin
      create event trigger package_seat_guard238_drop on sql_drop execute function public.package_seat_guard238_ddl();
    exception when insufficient_privilege then
      raise notice 'E238: the event trigger package_seat_guard238_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  -- a guard that somebody switched off is switched back on (a re-run repairs the wall, it never leaves it off)
  begin
    if exists (select 1 from pg_event_trigger where evtname = 'package_seat_guard238' and evtenabled = 'D') then execute 'alter event trigger package_seat_guard238 enable'; end if;
    if exists (select 1 from pg_event_trigger where evtname = 'package_seat_guard238_drop' and evtenabled = 'D') then execute 'alter event trigger package_seat_guard238_drop enable'; end if;
  exception when insufficient_privilege then
    raise notice 'E238: switching the guard back on needs the database owner';
  end;
end
$guard$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. SELFTEST: asserted facts, refusals, a property sweep and a real company path; everything rolled back (SQLSTATE P0E38)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e238_ok(_cond boolean, _msg text) returns void language plpgsql as $$
begin
  if not coalesce(_cond, false) then raise exception 'E238 selftest: %', _msg; end if;
end $$;
create or replace function pg_temp.e238_refused(_sql text) returns boolean language plpgsql as $$
begin
  begin
    execute _sql;
  exception when others then
    return true;
  end;
  return false;
end $$;

do $selftest$
declare
  c record; u record; j jsonb; i integer; owner uuid := gen_random_uuid(); org uuid := gen_random_uuid(); people uuid[] := array[]::uuid[]; p uuid; hs bigint; n_led bigint; data_ok boolean := true;
  owner2 uuid := gen_random_uuid(); org2 uuid := gen_random_uuid(); org3 uuid := gen_random_uuid(); stranger uuid := gen_random_uuid(); ent_ok boolean := true;
begin
  begin
    -- pure decisions (PROPERTY: admit is true exactly while used < cap, for every cap of his table)
    perform pg_temp.e238_ok(public.package_seat_admit238(4, 5), '4 of 5 must admit one more');
    perform pg_temp.e238_ok(not public.package_seat_admit238(5, 5), '5 of 5 must refuse');
    perform pg_temp.e238_ok(not public.package_seat_admit238(0, null), 'no cap known must refuse (strict)');
    perform pg_temp.e238_ok(not public.package_seat_admit238(0, 0), 'a cap of 0 must refuse');
    for c in select s.plan, s.seat_cap from public.package_seat_cap s loop
      perform pg_temp.e238_ok(public.package_seat_admit238(c.seat_cap - 1, c.seat_cap) and not public.package_seat_admit238(c.seat_cap, c.seat_cap), 'property fails for ' || c.plan);
    end loop;
    -- the business clock: Friday 17:00 + 48 business hours = Tuesday 17:00; Saturday 10:00 = Tuesday 00:00; Monday 09:00 = Wednesday 09:00
    perform pg_temp.e238_ok(public.package_seat_due238('2026-12-11 17:00:00+00') = '2026-12-15 17:00:00+00', 'Friday 17:00 must be due Tuesday 17:00');
    perform pg_temp.e238_ok(public.package_seat_due238('2026-12-12 10:00:00+00') = '2026-12-16 00:00:00+00', 'Saturday must start counting on Monday');
    perform pg_temp.e238_ok(public.package_seat_due238('2026-12-14 09:00:00+00') = '2026-12-16 09:00:00+00', 'Monday 09:00 must be due Wednesday 09:00');
    -- shapes
    perform pg_temp.e238_ok(public.package_seat_ticket_ok238('RES-104233') and not public.package_seat_ticket_ok238('x') and not public.package_seat_ticket_ok238('a b c d e f'), 'ticket shape');
    perform pg_temp.e238_ok(public.package_seat_actor_ok238('support.desk') and not public.package_seat_actor_ok238('Robert''); drop'), 'actor shape');
    perform pg_temp.e238_ok(public.package_seat_email_hash238(' Ali@Example.COM ') = public.package_seat_email_hash238('ali@example.com'), 'the email hash ignores case and spaces');
    -- NO SILENT SMALLEST PACKAGE: an account with no package has no cap (never Basic 5), and the plan helper names it no_package
    select * into c from public.package_seat_cap238(gen_random_uuid());
    perform pg_temp.e238_ok(c.plan is null and c.cap is null and c.source = 'no_package', 'an account with no package must have NO cap (never a silent Basic 5), got ' || coalesce(c.plan, 'null') || ' ' || coalesce(c.cap::text, 'null'));
    perform pg_temp.e238_ok((select x.source from public.package_seat_plan238(gen_random_uuid()) x) = 'no_package', 'the plan helper must answer no_package for an unknown account');
    -- REFUSALS of the release door, answered as data
    perform pg_temp.e238_ok(public.package_seat_release238(null, 'RES-100001', 'support.desk', 'company asked by email') ->> 'refused' = 'hold_required', 'refusal: no hold');
    perform pg_temp.e238_ok(public.package_seat_release238(1, 'x', 'support.desk', 'company asked by email') ->> 'refused' = 'bad_ticket', 'refusal: bad ticket');
    perform pg_temp.e238_ok(public.package_seat_release238(1, 'RES-100001', 'system', 'company asked by email') ->> 'refused' = 'bad_actor', 'refusal: the word system is not a person');
    perform pg_temp.e238_ok(public.package_seat_release238(1, 'RES-100001', 'support.desk', 'short') ->> 'refused' = 'reason_10_to_500_characters', 'refusal: short reason');
    perform pg_temp.e238_ok(public.package_seat_release238(-5, 'RES-100001', 'support.desk', 'company asked by email') ->> 'refused' = 'unknown_hold', 'refusal: unknown hold');

    -- the real path on a made-up company (skipped with a notice if the live auth schema refuses made-up rows)
    begin
      insert into auth.users (id, email) values (owner, 'e238.owner@selftest.invalid');
      for i in 1..6 loop p := gen_random_uuid(); people := people || p; insert into auth.users (id, email) values (p, 'e238.p' || i || '@selftest.invalid'); end loop;
      if to_regclass('public.organisations') is not null then
        execute 'insert into public.organisations (id, name, slug, owner_id) values ($1, $2, $3, $4)' using org, 'E238 selftest', 'e238-selftest-' || left(org::text, 8), owner;
      end if;
      insert into auth.users (id, email) values (owner2, 'e238.owner2@selftest.invalid');
      insert into auth.users (id, email) values (stranger, 'e238.stranger@selftest.invalid');
      if to_regclass('public.organisations') is not null then
        execute 'insert into public.organisations (id, name, slug, owner_id) values ($1, $2, $3, $4)' using org2, 'E238 selftest two', 'e238-selftest2-' || left(org2::text, 8), owner2;
        execute 'insert into public.organisations (id, name, slug, owner_id) values ($1, $2, $3, $4)' using org3, 'E238 selftest three', 'e238-selftest3-' || left(org3::text, 8), owner;
      else
        data_ok := false;
      end if;
      if to_regclass('public.entitlement_state') is null then data_ok := false; end if;
    exception when others then
      data_ok := false;
      raise notice 'E238 selftest: the data part is skipped on this database (%); the pure facts above stand', sqlerrm;
    end;
    if data_ok then
      -- NO PACKAGE: the account holder himself is always admitted, the next person is refused with the plain sentence (never 5 silently)
      insert into public.org_members (org_id, user_id, email, status) values (org2, owner2, 'e238.owner2@selftest.invalid', 'active');
      perform pg_temp.e238_ok(pg_temp.e238_refused(format('insert into public.org_members (org_id, user_id, email, status) values (%L, %L, %L, %L)', org2, stranger, 'e238.stranger@selftest.invalid', 'active')),
                              'REFUSAL: with no package only the account holder may be added');
      -- the buyer's package comes from entitlement_state too (a Business Max contract waiting in pending_plan is 125 000, never 5)
      begin
        execute 'insert into public.entitlement_state (user_id, plan, active_until) values ($1, $2, null)' using owner2, 'business_max';
        execute 'insert into public.entitlement_state (user_id, plan, active_until) values ($1, $2, null)' using owner, 'basic';
      exception when others then
        ent_ok := false; data_ok := false;
        raise notice 'E238 selftest: entitlement_state refused a made-up row here (%); the data part is skipped', sqlerrm;
      end;
    end if;
    if data_ok then
      select * into c from public.package_seat_cap238(org2);
      perform pg_temp.e238_ok(c.plan = 'business_max' and c.cap = 125000 and c.source = 'entitlement', 'a Max buyer known only from entitlement_state must get 125 000, got ' || coalesce(c.cap::text, 'null'));
      insert into public.org_members (org_id, user_id, email, status) values (org2, stranger, 'e238.stranger@selftest.invalid', 'active');
      perform pg_temp.e238_ok((select used from public.package_seat_used238(org2)) = 2, 'with the package active the next person must be admitted');
    end if;
    if data_ok then
      for i in 1..5 loop insert into public.org_members (org_id, user_id, email, status) values (org, people[i], 'e238.p' || i || '@selftest.invalid', 'active'); end loop;
      perform pg_temp.e238_ok(pg_temp.e238_refused(format('insert into public.org_members (org_id, user_id, email, status) values (%L, %L, %L, %L)', org, people[6], 'e238.p6@selftest.invalid', 'active')),
                              'REFUSAL: the sixth person of a Basic buyer must be refused');
      -- ONE BUYER, ONE COUNT: his second company shares the same 5 seats; the same person in both companies is one seat, never two
      perform pg_temp.e238_ok(pg_temp.e238_refused(format('insert into public.org_members (org_id, user_id, email, status) values (%L, %L, %L, %L)', org3, people[6], 'e238.p6@selftest.invalid', 'active')),
                              'REFUSAL: a second company of the same buyer must not multiply seats');
      insert into public.org_members (org_id, user_id, email, status) values (org3, people[5], 'e238.p5@selftest.invalid', 'active');
      perform pg_temp.e238_ok((select used from public.package_seat_used238(org3)) = 5 and (select used from public.package_seat_used238(org)) = 5, 'one person in two of his companies must be one seat');
      delete from public.org_members where org_id = org3 and user_id = people[5];
      perform pg_temp.e238_ok(not exists (select 1 from public.package_seat_holds238 h where h.user_id = people[5]), 'leaving one of his companies while still in another must leave no hold');
      n_led := (select count(*) from public.org_system_ledger225);
      update public.org_members set status = 'removed' where org_id = org and user_id = people[1];
      select * into u from public.package_seat_used238(org);
      perform pg_temp.e238_ok(u.active = 4 and u.held = 1 and u.used = 5, 'a removed person must leave a held seat (4 active + 1 held)');
      perform pg_temp.e238_ok((select count(*) from public.org_system_ledger225) = n_led + 1, 'the hold must write one line on the E225 chain');
      perform pg_temp.e238_ok(pg_temp.e238_refused(format('insert into public.org_members (org_id, user_id, email, status) values (%L, %L, %L, %L)', org, people[6], 'e238.p6@selftest.invalid', 'active')),
                              'REFUSAL: a held seat must still block a new person (no rotating people through one seat)');
      select h.seq into hs from public.package_seat_holds238 h where h.org_id = org and h.state = 'held';
      perform pg_temp.e238_ok((select f.hold from public.package_seat_hold_find238(org, 'E238.P1@selftest.invalid') f limit 1) = hs, 'support must find the hold by the address the company writes');
      perform pg_temp.e238_ok(pg_temp.e238_refused(format('delete from public.package_seat_holds238 where seq = %s', hs)), 'REFUSAL: a held seat can never be deleted');
      perform pg_temp.e238_ok(pg_temp.e238_refused(format('update public.package_seat_holds238 set org_id = gen_random_uuid() where seq = %s', hs)), 'REFUSAL: a hold can never be moved');
      -- DRY RUN first: nothing changes
      j := public.package_seat_release238(hs, 'RES-100001', 'support.desk', 'company wrote to resolved@ about the person who left');
      perform pg_temp.e238_ok((j ->> 'dry_run')::boolean and (select state from public.package_seat_holds238 where seq = hs) = 'held', 'a dry run must change nothing');
      j := public.package_seat_release238(hs, 'RES-100001', 'support.desk', 'company wrote to resolved@ about the person who left', true);
      perform pg_temp.e238_ok((j ->> 'ok')::boolean and (select state from public.package_seat_holds238 where seq = hs) = 'released', 'the release must close the hold');
      perform pg_temp.e238_ok(public.package_seat_release238(hs, 'RES-100001', 'support.desk', 'company wrote to resolved@ about the person who left', true) ->> 'refused' = 'not_held', 'REFUSAL: a hold is released once');
      insert into public.org_members (org_id, user_id, email, status) values (org, people[6], 'e238.p6@selftest.invalid', 'active');
      perform pg_temp.e238_ok((select used from public.package_seat_used238(org)) = 5, 'after the release the free seat must be taken by the new person');
      -- the same person coming back takes his own held seat back, never counted twice
      update public.org_members set status = 'removed' where org_id = org and user_id = people[2];
      update public.org_members set status = 'active' where org_id = org and user_id = people[2];
      perform pg_temp.e238_ok((select used from public.package_seat_used238(org)) = 5 and exists (select 1 from public.package_seat_holds238 h where h.org_id = org and h.user_id = people[2] and h.state = 'returned'),
                              'a person coming back must take his own held seat back');
      -- an invited person who joined is one seat, never two (the invitation of an active member is not counted)
      if to_regclass('public.org_invitations') is not null then
        execute 'insert into public.org_invitations (org_id, email, status) values ($1, $2, ''accepted'')' using org, 'e238.p3@selftest.invalid';
        perform pg_temp.e238_ok((select used from public.package_seat_used238(org)) = 5, 'an accepted invitation must not take a seat');
      end if;
      -- the census carries counts only
      perform pg_temp.e238_ok((select c2.used from public.package_seat_census238() c2 where c2.org_id = (public.package_seat_orgs238(org))[1]) = 5 and (select c2.companies from public.package_seat_census238() c2 where c2.org_id = (public.package_seat_orgs238(org))[1]) = 2, 'the Hub census must count this buyer once, with both his companies');
      perform pg_temp.e238_ok(not exists (select 1 from information_schema.routines r join information_schema.parameters a on a.specific_name = r.specific_name
                                           where r.routine_name = 'package_seat_census238' and a.parameter_mode = 'OUT' and a.parameter_name ~ 'email|name|user'), 'the census must hold no email, name or person id');
      perform pg_temp.e238_ok((public.package_seat_hold_verify238() ->> 'ok')::boolean, 'the hold chain must verify');
    end if;
    raise exception using errcode = 'P0E38', message = 'rollback';
  exception when sqlstate 'P0E38' then
    raise notice 'E238 selftest passed (everything above was rolled back)';
  end;
end
$selftest$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. the install line on the E225 ledger (once per content)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $install$
begin
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E238') then
    perform public.org_ledger_append225('sql.install', 'E238', jsonb_build_object('what', 'strict seat compliance for every package, held seats released only by support',
      'companies_over_cap', (select count(*) from public.package_seat_drift238()), 'support', 'resolved@anexomail.com', 'release_within_business_hours', 48));
  end if;
end
$install$;

select set_config('anexo.e238_install', 'off', false);
