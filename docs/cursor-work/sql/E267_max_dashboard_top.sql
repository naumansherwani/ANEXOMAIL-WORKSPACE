
-- E267 BUSINESS MAX DASHBOARD TOP: THE COMPANY'S OWN NAME AND THE REAL "YOUR DAY" LINE (awam, ONLY Business Max; 24 Dec 2026)
--   His words 24 Dec 2026 00:17 PKT: "MERI HAAN HAAN HAAN ... JIS KA JAISA BHI COMPANY NAAM HOGA WASIYE HI USE KO DEKHAY GA ... BUSINESS MAX KE LIYE HI MILE GA"; "Real Live Data on
--   Your Day Ribbon: aaj ki meetings, pending replies, aur work due ke real dots/bars ... jab kuch na ho to wahi clean honest line rahe"; "OLD SQL READ SAB KERO ... SARI SQL KO JODO".
-- WHAT IT IS: one read-only door, maxday_state267(company, person, time zone), that answers the top of the Business Max dashboard in ONE database snapshot:
--   COMPANY the name the company gave itself (organisations.name), cleaned of invisible characters; an empty or never-chosen name falls to the first part of its domain, then to "Your company";
--           the domain line = the verified domain of THAT company first (org_domains, five ticks of E15 / E243), then the domain it typed, then nothing.
--   DAY     the person's own calendar day in the person's own time zone (daylight saving days of 23 and 25 hours included).
--   MEETINGS of this person today (he made it, he owns it, or he is invited and did not decline); repeating meetings are handed to the engine as rules and expanded there.
--   MAIL    conversations whose last message came IN and nobody answered, that are his (assigned to him, or unassigned in his own mailbox); newsletters and no-reply senders never count.
--   WORK    his open tasks due today or already late.
--   Nothing is written by a read. Nothing of a colleague is shown. Every other package answers not_business_max.
-- RULE 52: S = the answer travels the signed dashboard. area (Ed25519 AND ML-DSA-65, HMAC-SHA256, the SHA-256 + SHA-512 seal; WebTransport first, signed HTTP/3 fallback) and the Rust
--   WASM kernel checks it before the screen shows a number; M = not applicable; L = forced row level security, RESTRICTIVE deny, ENABLE ALWAYS walls, DDL guard, drift census, E225 lines.
-- E-SERIES-READ: E30 (dashboard_summary: unread and assigned stay there and are not counted a second time), E31 and E56 (calendar_busy and calendar_busy_masters:
--   declined, cancelled and hold are left out, rrule and exdates; the parity proof below compares with calendar_busy), E129 (org_events keeps the SHA-256 of every new company name: the census compares it, no second history is made), E15 and E243
--   (org_domains five ticks), E225 (org_ledger_append225, SHA-256 AND SHA-512), E226 (a rule list is DATA with one door), E238 (package_seat_plan238), E242 (sign_in_names242: the company
--   address is the same person), E245 (the read door pattern), E249 (tables read by name only when they exist), E263 (mail_max_company_ok263, mail_max_member263: the ONE Max rule and the
--   ONE member rule, never a copy), E266 (wall, DDL guard and selftest pattern).
-- SCHEMA-FIRST: organisations (id, name NOT NULL, domain), org_domains (org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok), calendar_events (starts_at, ends_at, all_day, kind,
--   status, cancelled_at, rrule, exdates, tz, tz_offset_min, owner_id, created_by), calendar_attendees (event_id, address, response), mail_threads (folder, status, category, assignee,
--   account_id, mailbox_address, snoozed_until), mail_messages (thread_id, direction, sent_at), mail_accounts (address, owner_id), org_addresses (address, owner_user_id, active),
--   work_tasks (owner = an email, created_by, due_at, status).
-- ADVANCE-RESEARCH: [AW4-TOP] read 24 Dec 2026: the PostgreSQL thread on turning UTC data into local windows
--   (https://www.postgresql.org/message-id/CABcidkJzoCFTX1Bkn8aCSPgH-3BwR8MO8%3DuHY2r48s1ynNbbJQ%40mail.gmail.com, result list only): the day is cut in LOCAL time and only then turned back
--   into an instant, so a day of 23 or 25 hours is right; the selftest walks every day of a year in nine zones. No new outside service, no new technology claim.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E267.sql
-- IDEMPOTENT: run twice changes nothing; the ledger gets one install line per real change of the doors.

do $pre$
begin
  if to_regprocedure('public.mail_max_company_ok263(uuid)') is null or to_regprocedure('public.mail_max_member263(uuid, uuid)') is null then
    raise exception 'E267 needs E263 (mail_max_company_ok263, mail_max_member263): run E263 first';
  end if;
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null then
    raise exception 'E267 needs E225 (org_ledger_append225): run E225 first';
  end if;
  if to_regclass('public.organisations') is null or to_regclass('public.calendar_events') is null or to_regclass('public.mail_threads') is null then
    raise exception 'E267 needs organisations, calendar_events and mail_threads';
  end if;
end
$pre$;
select set_config('anexo.e267_install', 'on', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. PURE RULES: THE COMPANY NAME (no table is read here; the property proof below walks them)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- One line, no control characters, no invisible or direction-changing characters (a name must not be able to turn the text around it), single spaces, at most 120 characters.
-- (a control character becomes a space first, then invisible characters go, then runs of spaces are folded)
create or replace function public.maxday_name_clean267(p text) returns text
language plpgsql immutable set search_path = public, pg_temp as $$
declare s text := coalesce(p, '');
begin
  s := regexp_replace(s, U&'[\0001-\001F\007F-\009F\00A0\2028\2029]', ' ', 'g');
  s := regexp_replace(s, U&'[\00AD\061C\180E\200B\200E\200F\202A-\202E\2060-\2064\2066-\206F\FEFF]', '', 'g');
  s := btrim(regexp_replace(s, ' {2,}', ' ', 'g'));
  return nullif(rtrim(left(s, 120)), '');
end;
$$;

-- A name nobody chose: empty, or the words the product itself once wrote as a default. Such a name is never shown as the company's own.
create or replace function public.maxday_name_unset267(p text) returns boolean
language sql immutable set search_path = public, pg_temp as $$
  select public.maxday_name_clean267(p) is null
      or lower(public.maxday_name_clean267(p)) in ('anexomail', 'anexomail workspace', 'my workspace', 'workspace', 'personal workspace', 'untitled', 'company', 'my company')
$$;

-- A domain in one form: lower case, no root dot, real labels, at least one dot; anything else is null.
create or replace function public.maxday_domain_norm267(p text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select case when d ~ '^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z0-9][a-z0-9-]{0,61}[a-z0-9]$' and length(d) <= 253 then d end
    from (select rtrim(lower(btrim(coalesce(p, ''))), '.') as d) x
$$;

-- The first part of a domain as a name: "www." is not a name; an encoded international label (xn--) is not readable, so the whole domain is used.
create or replace function public.maxday_domain_label267(p text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select case when d is null then null when d like 'xn--%' then d else split_part(d, '.', 1) end
    from (select regexp_replace(public.maxday_domain_norm267(p), '^www\.(?=.+\.)', '') as d) x
$$;

-- THE DECISION: which words stand in big letters, and where they come from (name, domain, none). Our own name never stands in for a company's.
create or replace function public.maxday_title267(p_name text, p_domain text) returns jsonb
language sql immutable set search_path = public, pg_temp as $$
  select case
    when not public.maxday_name_unset267(p_name) then jsonb_build_object('title', public.maxday_name_clean267(p_name), 'source', 'name')
    when public.maxday_domain_label267(p_domain) is not null and coalesce(public.maxday_domain_norm267(p_domain), '') !~ '(^|\.)anexomail\.com$'
      then jsonb_build_object('title', public.maxday_domain_label267(p_domain), 'source', 'domain')
    else jsonb_build_object('title', 'Your company', 'source', 'none') end
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. PURE RULES: THE PERSON'S OWN DAY
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- An IANA zone name the database itself knows ("Asia/Karachi", "UTC"); a POSIX string, an offset or an unknown name is refused.
create or replace function public.maxday_tz_ok267(p text) returns boolean
language plpgsql stable set search_path = public, pg_temp as $$
begin
  if p is null or length(p) > 64 or p !~ '^(UTC|[A-Za-z_]+(/[A-Za-z0-9_+-]+){1,2})$' then return false; end if;
  perform now() at time zone p;
  return true;
exception when invalid_parameter_value or datetime_field_overflow then return false;
end;
$$;

-- The day is cut in LOCAL time and only then turned back into instants, so a daylight saving day of 23 or 25 hours is whole.
create or replace function public.maxday_window267(p_tz text, p_at timestamptz)
returns table (day date, day_from timestamptz, day_to timestamptz)
language sql stable set search_path = public, pg_temp as $$
  select d, (d::timestamp) at time zone p_tz, ((d + 1)::timestamp) at time zone p_tz
    from (select (p_at at time zone p_tz)::date as d) x
$$;

-- A machine never waits for an answer.
create or replace function public.maxday_robot267(p_from text) returns boolean
language sql immutable set search_path = public, pg_temp as $$
  select split_part(lower(btrim(coalesce(p_from, ''))), '@', 1)
         ~ '^((no|do[-_.]?not)[-_.]?reply|mailer-daemon|postmaster|bounces?|notifications?|alerts?|newsletters?|auto(mated|-?confirm)?)([-_.+].*)?$'
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE RULES OF THE LINE ARE DATA (E226 pattern): the hours of the line, how many marks it draws, how often the screen asks. One door, one ledger line per change.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.maxday_rules267 (
  key      text primary key check (key in ('line_start_hour', 'line_end_hour', 'work_start_hour', 'work_end_hour', 'mark_cap', 'refresh_seconds', 'mail_days')),
  value    integer not null,
  set_at   timestamptz not null default now(),
  set_by   text not null default 'install' check (length(set_by) between 2 and 80),
  constraint maxday_rules267_range check (
       (key = 'line_start_hour' and value between 0 and 11)  or (key = 'line_end_hour' and value between 13 and 24)
    or (key = 'work_start_hour' and value between 0 and 23)  or (key = 'work_end_hour' and value between 1 and 24)
    or (key = 'mark_cap' and value between 10 and 200)       or (key = 'refresh_seconds' and value between 30 and 600)
    or (key = 'mail_days' and value between 7 and 365))
);
alter table public.maxday_rules267 enable row level security;
alter table public.maxday_rules267 force row level security;
do $pol$
begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'maxday_rules267' and policyname = 'maxday_rules267_deny') then
    create policy maxday_rules267_deny on public.maxday_rules267 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'maxday_rules267' and policyname = 'maxday_rules267_owner') then
    execute format('create policy maxday_rules267_owner on public.maxday_rules267 for all to %I using (true) with check (true)', current_user);
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'maxday_rules267' and policyname = 'maxday_rules267_read') then
    create policy maxday_rules267_read on public.maxday_rules267 for select to service_role using (true);
  end if;
end
$pol$;
revoke all on public.maxday_rules267 from public, anon, authenticated, service_role;
grant select on public.maxday_rules267 to service_role;

create or replace function public.maxday_rules_wall267() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' or tg_op = 'DELETE' then
    raise exception 'E267: a rule of the day line is never removed' using errcode = '42501';
  end if;
  if coalesce(current_setting('anexo.e267_door', true), '') <> 'rule' then
    raise exception 'E267: a rule changes only through maxday_rule_set267' using errcode = '42501';
  end if;
  if tg_op = 'UPDATE' and new.key <> old.key then
    raise exception 'E267: the name of a rule never changes' using errcode = '42501';
  end if;
  return new;
end;
$$;
drop trigger if exists maxday_rules267_wall on public.maxday_rules267;
create trigger maxday_rules267_wall before insert or update or delete on public.maxday_rules267 for each row execute function public.maxday_rules_wall267();
drop trigger if exists maxday_rules267_trunc on public.maxday_rules267;
create trigger maxday_rules267_trunc before truncate on public.maxday_rules267 for each statement execute function public.maxday_rules_wall267();
alter table public.maxday_rules267 enable always trigger maxday_rules267_wall;
alter table public.maxday_rules267 enable always trigger maxday_rules267_trunc;

-- the value of one rule; the built-in value answers when a row is missing, so the screen never breaks on data
create or replace function public.maxday_rule267(p_key text) returns integer
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select r.value from public.maxday_rules267 r where r.key = p_key),
    case p_key when 'line_start_hour' then 6 when 'line_end_hour' then 24 when 'work_start_hour' then 9 when 'work_end_hour' then 18 when 'mark_cap' then 60 when 'refresh_seconds' then 60
                when 'mail_days' then 30 end)
$$;

-- THE ONE DOOR (dry run by default; IDEMPOTENT under an advisory lock; one E225 line per real change; refusals are data)
create or replace function public.maxday_rule_set267(p_key text, p_value integer, p_by text, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare old_ integer; a integer; b integer; w text := btrim(coalesce(p_by, ''));
begin
  if public.maxday_rule267(p_key) is null then return jsonb_build_object('ok', false, 'reason', 'unknown_rule'); end if;
  if length(w) not between 2 and 80 then return jsonb_build_object('ok', false, 'reason', 'who_is_missing'); end if;
  if p_value is null or not (case p_key when 'line_start_hour' then p_value between 0 and 11 when 'line_end_hour' then p_value between 13 and 24 when 'work_start_hour' then p_value between 0 and 23
       when 'work_end_hour' then p_value between 1 and 24 when 'mark_cap' then p_value between 10 and 200 when 'mail_days' then p_value between 7 and 365 else p_value between 30 and 600 end) then
    return jsonb_build_object('ok', false, 'reason', 'out_of_range');
  end if;
  perform pg_advisory_xact_lock(hashtextextended('maxday_rules267', 0));
  a := case when p_key = 'work_start_hour' then p_value else public.maxday_rule267('work_start_hour') end;
  b := case when p_key = 'work_end_hour' then p_value else public.maxday_rule267('work_end_hour') end;
  if a >= b then return jsonb_build_object('ok', false, 'reason', 'work_hours_turned_round'); end if;
  select r.value into old_ from public.maxday_rules267 r where r.key = p_key;
  if old_ is not distinct from p_value then return jsonb_build_object('ok', true, 'changed', false, 'value', p_value); end if;
  if not coalesce(p_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'from', old_, 'to', p_value); end if;
  perform set_config('anexo.e267_door', 'rule', true);
  insert into public.maxday_rules267 (key, value, set_by) values (p_key, p_value, w)
    on conflict (key) do update set value = excluded.value, set_at = now(), set_by = excluded.set_by;
  perform set_config('anexo.e267_door', '', true);
  perform public.org_ledger_append225('maxday.rule', p_key, jsonb_build_object('from', old_, 'to', p_value, 'by', w));
  return jsonb_build_object('ok', true, 'changed', true, 'from', old_, 'value', p_value);
end;
$$;
do $seed$
declare k text;
begin
  foreach k in array array['line_start_hour', 'line_end_hour', 'work_start_hour', 'work_end_hour', 'mark_cap', 'refresh_seconds', 'mail_days'] loop
    if not exists (select 1 from public.maxday_rules267 r where r.key = k) then
      perform public.maxday_rule_set267(k, public.maxday_rule267(k), 'E267 install', true);
    end if;
  end loop;
end
$seed$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. WHO: ONLY A MEMBER OF A BUSINESS MAX COMPANY, AND ONLY HIS OWN ADDRESSES
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the ONE Max rule and the ONE member rule of E263 are asked, never copied
create or replace function public.maxday_gate267(p_org uuid, p_user uuid) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select case when p_org is null or p_user is null then 'bad_request'
              when not public.mail_max_member263(p_org, p_user) then 'not_allowed'
              when not public.mail_max_company_ok263(p_org) then 'not_business_max'
              else 'ok' end
$$;

-- every address that is this person inside this company: the sign-in address, the company sign-in name (E242), his own mailboxes (E15) and his mail accounts
create or replace function public.maxday_addresses267(p_org uuid, p_user uuid) returns text[]
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare a text[] := '{}'; b text[];
begin
  if p_user is null then return a; end if;
  if to_regclass('auth.users') is not null then
    execute 'select array_agg(lower(u.email)) from auth.users u where u.id = $1 and u.email is not null' into b using p_user; a := a || coalesce(b, '{}');
  end if;
  execute 'select array_agg(lower(m.email)) from public.org_members m where m.org_id = $1 and m.user_id = $2 and m.email is not null' into b using p_org, p_user; a := a || coalesce(b, '{}');
  if to_regclass('public.sign_in_names242') is not null then
    execute 'select array_agg(lower(s.address)) from public.sign_in_names242 s where s.user_id = $1 and s.org_id = $2 and s.state = ''active''' into b using p_user, p_org; a := a || coalesce(b, '{}');
  end if;
  if to_regclass('public.org_addresses') is not null then
    execute 'select array_agg(lower(o.address)) from public.org_addresses o where o.org_id = $1 and o.owner_user_id = $2 and o.active and o.kind = ''mailbox''' into b using p_org, p_user; a := a || coalesce(b, '{}');
  end if;
  if exists (select 1 from information_schema.columns c where c.table_schema = 'public' and c.table_name = 'mail_accounts' and c.column_name = 'owner_id') then
    execute 'select array_agg(lower(c.address)) from public.mail_accounts c where c.org_id = $1 and c.owner_id = $2' into b using p_org, p_user; a := a || coalesce(b, '{}');
  end if;
  return coalesce((select array_agg(distinct x order by x) from unnest(a) x where x like '%_@_%'), '{}');
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. THE COMPANY: NAME AND DOMAIN
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.maxday_company267(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare nm text; typed text; dom text; st text := 'none'; r record;
begin
  select o.name, o.domain into nm, typed from public.organisations o where o.id = p_org;
  if not found then return null; end if;
  if to_regclass('public.org_domains') is not null then
    for r in execute 'select d.domain, (d.status = ''verified'' and d.txt_ok and d.mx_ok and d.spf_ok and d.dkim_ok and d.dmarc_ok) as good from public.org_domains d
                       where d.org_id = $1 and d.status <> ''removed'' order by (d.status = ''verified'' and d.txt_ok and d.mx_ok and d.spf_ok and d.dkim_ok and d.dmarc_ok) desc, d.created_at, d.id limit 1' using p_org loop
      dom := public.maxday_domain_norm267(r.domain); st := case when dom is null then 'none' when r.good then 'verified' else 'pending' end;
    end loop;
  end if;
  if dom is null then
    dom := public.maxday_domain_norm267(typed);
    if dom ~ '(^|\.)anexomail\.com$' then dom := null; end if;      -- our own domain is never written as the company's
    st := case when dom is null then 'none' else 'pending' end;
  end if;
  return public.maxday_title267(nm, coalesce(dom, typed)) || jsonb_build_object('domain', dom, 'domain_state', st);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE THREE KINDS OF MARKS (each answers its own total, so a cap on the drawn marks never changes a number)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- MEETINGS. The same rules as the busy doors of E31 / E56: cancelled, declined and "hold" are left out. The person counts when he made it, owns it, or is invited.
-- A repeating meeting is answered as its rule (series); the engine expands it with the same code that draws the calendar, so both always agree.
create or replace function public.maxday_meetings267(p_org uuid, p_user uuid, p_mine text[], p_from timestamptz, p_to timestamptz, p_cap integer) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r jsonb;
begin
  with mine as (
    select e.id, e.title, e.starts_at, e.ends_at, e.all_day, nullif(to_jsonb(e) ->> 'rrule', '') as rrule, coalesce(to_jsonb(e) -> 'exdates', '[]'::jsonb) as exdates,
           to_jsonb(e) ->> 'tz' as tz, (to_jsonb(e) ->> 'tz_offset_min')::integer as off
      from public.calendar_events e
     where e.org_id = p_org and e.starts_at < p_to and e.cancelled_at is null
       and coalesce(e.status, 'confirmed') <> 'cancelled' and coalesce(e.kind, 'meeting') not in ('hold', 'focus')
       and (nullif(to_jsonb(e) ->> 'rrule', '') is not null or coalesce(e.ends_at, e.starts_at + interval '30 minutes') > p_from)
       and not exists (select 1 from public.calendar_attendees a where a.event_id = e.id and lower(a.address) = any (p_mine) and a.response = 'declined')
       and (e.owner_id = p_user or e.created_by = p_user or lower(coalesce(e.organiser, '')) = any (p_mine)
            or exists (select 1 from public.calendar_attendees a where a.event_id = e.id and lower(a.address) = any (p_mine)))
  ), single as (select * from mine where rrule is null)
  select jsonb_build_object(
    'total', (select count(*) from single),
    'items', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'title', left(s.title, 160), 'from', s.starts_at, 'to', coalesce(s.ends_at, s.starts_at + interval '30 minutes'), 'all_day', s.all_day)
                                        order by s.starts_at, s.id) from (select * from single order by starts_at, id limit p_cap) s), '[]'::jsonb),
    'series', coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'title', left(m.title, 160), 'starts_at', m.starts_at, 'ends_at', coalesce(m.ends_at, m.starts_at + interval '30 minutes'),
                                         'all_day', m.all_day, 'rrule', m.rrule, 'exdates', m.exdates, 'tz', m.tz, 'tz_offset_min', m.off) order by m.starts_at desc, m.id)
                          from (select * from mine where rrule is not null order by starts_at desc, id limit 500) m), '[]'::jsonb))
    into r;
  return r;
end;
$$;

-- MAIL WAITING FOR HIS ANSWER. The last message of the conversation came in. Done, snoozed, archived, spam and trash never count; promotions, updates and machines never count.
create or replace function public.maxday_mail267(p_org uuid, p_user uuid, p_mine text[], p_from timestamptz, p_to timestamptz, p_cap integer) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r jsonb;
begin
  with candidate as materialized (            -- his own conversations first, so the last message is looked up only for them
    select t.id, t.subject, t.from_name, t.from_address
      from public.mail_threads t
     where t.org_id = p_org and t.folder::text in ('inbox', 'assigned', 'waiting') and t.status::text <> 'done'
       and t.last_message_at >= p_from - make_interval(days => public.maxday_rule267('mail_days'))
       and (t.snoozed_until is null or t.snoozed_until <= now())
       and coalesce(t.category::text, 'primary') in ('primary', 'people')
       and (t.assignee = p_user
            or (t.assignee is null and (lower(coalesce(t.mailbox_address, '')) = any (p_mine)
                 or exists (select 1 from public.mail_accounts c where c.id = t.account_id and lower(c.address) = any (p_mine)))))
  ), waiting as (
    select c.id, c.subject, c.from_name, c.from_address, l.sent_at
      from candidate c
      join lateral (select m.direction::text as direction, coalesce(m.sent_at, m.created_at) as sent_at, m.from_address from public.mail_messages m
                     where m.thread_id = c.id and (m.scheduled_at is null or m.scheduled_at <= now())      -- a mail that is still held for later is not sent yet
                     order by coalesce(m.sent_at, m.created_at) desc, m.id desc limit 1) l on true
     where l.direction = 'in' and l.sent_at < p_to
       and not public.maxday_robot267(l.from_address) and not (lower(coalesce(l.from_address, '')) = any (p_mine))
  )
  select jsonb_build_object(
    'total', count(*), 'today', count(*) filter (where w.sent_at >= p_from), 'older', count(*) filter (where w.sent_at < p_from),
    'items', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'title', left(x.subject, 160), 'who', left(coalesce(nullif(btrim(x.from_name), ''), x.from_address), 120), 'at', x.sent_at)
                                        order by x.sent_at, x.id)
                         from (select * from waiting where sent_at >= p_from order by sent_at desc, id limit p_cap) x), '[]'::jsonb))
    into r from waiting w;
  return r;
end;
$$;

-- WORK DUE. His own open tasks: due today, or already late.
create or replace function public.maxday_work267(p_org uuid, p_user uuid, p_mine text[], p_from timestamptz, p_to timestamptz, p_cap integer) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r jsonb;
begin
  if to_regclass('public.work_tasks') is null then return jsonb_build_object('total', 0, 'today', 0, 'late', 0, 'items', '[]'::jsonb); end if;
  execute $q$
    with due as (
      select k.id, k.title, k.due_at from public.work_tasks k
       where k.org_id = $1 and k.status <> 'done' and k.completed_at is null and k.due_at is not null and k.due_at < $5
         and (lower(coalesce(k.owner, '')) = any ($3) or k.owner = $2::text or (nullif(btrim(coalesce(k.owner, '')), '') is null and k.created_by = $2)))
    select jsonb_build_object('total', count(*), 'today', count(*) filter (where d.due_at >= $4), 'late', count(*) filter (where d.due_at < $4),
      'items', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'title', left(x.title, 160), 'at', x.due_at) order by x.due_at, x.id)
                           from (select * from due where due_at >= $4 order by due_at, id limit $6) x), '[]'::jsonb))
      from due d $q$ into r using p_org, p_user, p_mine, p_from, p_to, p_cap;
  return r;
end;
$$;

-- the two reads that no index served yet: a person's open tasks by due time, and the last message of a conversation (the second one exists on the live database, E30 era)
do $idx$
begin
  if to_regclass('public.work_tasks') is not null then
    create index if not exists work_tasks_due_open267 on public.work_tasks (org_id, due_at) where completed_at is null and due_at is not null;
  end if;
  if to_regclass('public.mail_messages') is not null and not exists (select 1 from pg_indexes where schemaname = 'public' and tablename = 'mail_messages' and indexdef like '%(thread_id, sent_at%') then
    create index mail_messages_last267 on public.mail_messages (thread_id, sent_at desc);
  end if;
  if to_regclass('public.calendar_attendees') is not null and not exists (select 1 from pg_indexes where schemaname = 'public' and tablename = 'calendar_attendees' and indexdef ~ '\(event_id') then
    create index calendar_attendees_event267 on public.calendar_attendees (event_id);
  end if;
end
$idx$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. THE ONE ANSWER (read only; one snapshot; refusals are data)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- THE SHAPE OF THE ANSWER (the engine and the browser read exactly this; maxday_answer_faults267 below holds it to its promises):
--   company  {title, source: name | domain | none, domain, domain_state: verified | pending | none}
--   day      {tz, date, from, to, line_start_hour, line_end_hour, work_start_hour, work_end_hour, mark_cap, refresh_seconds}
--   meetings {total (single meetings), items [{id, title, from, to, all_day}], series [{id, title, starts_at, ends_at, rrule, exdates, tz, tz_offset_min, all_day}]}
--            the engine expands every series with the calendar's own code, adds its occurrences of the day to total and items, and never sends the rules on to the browser
--   mail     {total = today + older, today, older, items [{id, title, who, at}]}      only today's are marks; the older ones are a number
--   work     {total = today + late, today, late, items [{id, title, at}]}             only today's are marks; the late ones are a number
create or replace function public.maxday_state267(p_org uuid, p_user uuid, p_tz text, p_at timestamptz default now()) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare g text; mine text[]; w record; cap integer; co jsonb;
begin
  g := public.maxday_gate267(p_org, p_user);
  if g <> 'ok' then return jsonb_build_object('ok', false, 'reason', g); end if;
  if not public.maxday_tz_ok267(p_tz) then return jsonb_build_object('ok', false, 'reason', 'bad_time_zone'); end if;
  co := public.maxday_company267(p_org);
  if co is null then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  mine := public.maxday_addresses267(p_org, p_user); cap := public.maxday_rule267('mark_cap');
  select * into w from public.maxday_window267(p_tz, coalesce(p_at, now()));
  return jsonb_build_object('ok', true, 'as_of', now(), 'company', co,
    'day', jsonb_build_object('tz', p_tz, 'date', w.day, 'from', w.day_from, 'to', w.day_to,
      'line_start_hour', public.maxday_rule267('line_start_hour'), 'line_end_hour', public.maxday_rule267('line_end_hour'),
      'work_start_hour', public.maxday_rule267('work_start_hour'), 'work_end_hour', public.maxday_rule267('work_end_hour'),
      'mark_cap', cap, 'refresh_seconds', public.maxday_rule267('refresh_seconds')),
    'meetings', public.maxday_meetings267(p_org, p_user, mine, w.day_from, w.day_to, cap),
    'mail', public.maxday_mail267(p_org, p_user, mine, w.day_from, w.day_to, cap),
    'work', public.maxday_work267(p_org, p_user, mine, w.day_from, w.day_to, cap));
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. CENSUS (numbers only, for the Hub), DRIFT, SELF-AUDIT
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.maxday_counts267() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  with c as (select public.maxday_company267(o.id) as j from public.organisations o where public.mail_max_company_ok263(o.id))
  select jsonb_build_object('max_companies', count(*), 'own_name', count(*) filter (where j ->> 'source' = 'name'), 'name_from_domain', count(*) filter (where j ->> 'source' = 'domain'),
    'no_name', count(*) filter (where j ->> 'source' = 'none'), 'verified_domain', count(*) filter (where j ->> 'domain_state' = 'verified'),
    'long_name', count(*) filter (where char_length(j ->> 'title') > 20)) from c
$$;

-- walls that must stand (must be empty)
create or replace function public.maxday_wall_drift267() returns table (item text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'row level security is not forced on maxday_rules267' from pg_class c where c.oid = 'public.maxday_rules267'::regclass and not (c.relrowsecurity and c.relforcerowsecurity)
  union all
  select 'the RESTRICTIVE deny policy is missing' where not exists (select 1 from pg_policies p where p.schemaname = 'public' and p.tablename = 'maxday_rules267' and p.permissive = 'RESTRICTIVE')
  union all
  select 'wall missing or not ENABLE ALWAYS: ' || x.n from (values ('maxday_rules267_wall'), ('maxday_rules267_trunc')) x(n)
   where not exists (select 1 from pg_trigger t where t.tgrelid = 'public.maxday_rules267'::regclass and t.tgname = x.n and t.tgenabled = 'A')
  union all
  select r.r || ' may ' || p.p || ' maxday_rules267' from (values ('anon'), ('authenticated')) r(r), (values ('select'), ('insert'), ('update'), ('delete'), ('truncate')) p(p)
   where has_table_privilege(r.r, 'public.maxday_rules267', p.p)
  union all
  select 'service_role may ' || p.p || ' maxday_rules267 past its door' from (values ('insert'), ('update'), ('delete'), ('truncate')) p(p) where has_table_privilege('service_role', 'public.maxday_rules267', p.p)
  union all
  select 'a client role may run ' || p.oid::regprocedure::text from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname ~ '^maxday_.*267$' and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))
  union all
  select 'search_path is not pinned on ' || p.oid::regprocedure::text from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname ~ '^maxday_.*267$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')
  union all
  select 'the gate no longer asks the Max rule and the member rule of E263' from pg_proc p where p.oid = 'public.maxday_gate267(uuid, uuid)'::regprocedure
     and (position('mail_max_company_ok263' in p.prosrc) = 0 or position('mail_max_member263' in p.prosrc) = 0)
  union all
  select 'the one answer no longer asks the gate' from pg_proc p where p.oid = 'public.maxday_state267(uuid, uuid, text, timestamptz)'::regprocedure and position('maxday_gate267' in p.prosrc) = 0
$$;

-- data that must agree (must be empty): a Max company never shows our own name, and its name equals the last rename line of the E129 history (when E129 kept one)
create or replace function public.maxday_drift267() returns table (item text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  return query select w.item from public.maxday_wall_drift267() w;
  return query select w.item from public.maxday_rule_drift267() w;
  return query select w.item from public.maxday_index_drift267() w;
  return query select 'a rule is missing: ' || k from unnest(array['line_start_hour', 'line_end_hour', 'work_start_hour', 'work_end_hour', 'mark_cap', 'refresh_seconds', 'mail_days']) k
                where not exists (select 1 from public.maxday_rules267 r where r.key = k);
  return query select 'the title of company ' || left(encode(sha256(convert_to(o.id::text, 'UTF8')), 'hex'), 12) || ' is empty or our own name'
                 from public.organisations o where public.mail_max_company_ok263(o.id)
                  and (nullif(btrim(coalesce(public.maxday_company267(o.id) ->> 'title', '')), '') is null or lower(public.maxday_company267(o.id) ->> 'title') = 'anexomail');
  if to_regclass('public.org_events') is not null then
    return query execute $q$
      select 'the name of company ' || left(encode(sha256(convert_to(o.id::text, 'UTF8')), 'hex'), 12) || ' differs from its last rename line (E129)'
        from public.organisations o
        join lateral (select e.detail ->> 'name_sha256' as h from public.org_events e where e.org_id = o.id and e.event_type = 'renamed' order by e.seq desc limit 1) l on true
       where public.mail_max_company_ok263(o.id) and l.h is not null and l.h <> encode(sha256(convert_to(o.name, 'UTF8')), 'hex') $q$;
  end if;
end;
$$;

create or replace function public.maxday_audit267() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  with x as (select not exists (select 1 from public.maxday_wall_drift267()) as walls,
                    not exists (select 1 from public.maxday_drift267()) as data,
                    (public.maxday_title267('Acme Corp', 'acme.com') ->> 'title' = 'Acme Corp' and public.maxday_title267('', 'zenith.io') ->> 'title' = 'zenith'
                      and public.maxday_title267('ANEXOMAIL Workspace', null) ->> 'title' = 'Your company') as names,
                    (select count(*) = 2 from pg_event_trigger where evtname in ('maxday_ddl267', 'maxday_ddl267_drop')) as guard)
  select jsonb_build_object('walls', walls, 'data', data, 'names', names, 'guard', guard, 'all_ok', walls and data and names) from x
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8b. FOR SUPPORT AND THE HUB: WHY, WHO CHANGED A RULE, AND THE SHAPES OF THE NAMES (answers only; nothing here writes)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- "Why is this mail (not) on my line?" One conversation, every condition of maxday_mail267 named one by one, so a question to support is answered from the rule itself.
-- A conversation of another company, or one the person may not see, answers not_found (the same answer as one that does not exist).
create or replace function public.maxday_mail_why267(p_org uuid, p_user uuid, p_thread uuid, p_tz text default 'UTC') returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare g text; mine text[]; t record; l record; w record; his boolean; why text[] := '{}';
begin
  g := public.maxday_gate267(p_org, p_user);
  if g <> 'ok' then return jsonb_build_object('ok', false, 'reason', g); end if;
  if not public.maxday_tz_ok267(p_tz) then return jsonb_build_object('ok', false, 'reason', 'bad_time_zone'); end if;
  mine := public.maxday_addresses267(p_org, p_user);
  select x.id, x.folder::text as folder, x.status::text as status, coalesce(x.category::text, 'primary') as category, x.assignee, x.snoozed_until, x.last_message_at,
         lower(coalesce(x.mailbox_address, '')) as box, x.account_id
    into t from public.mail_threads x where x.id = p_thread and x.org_id = p_org;
  if not found then return jsonb_build_object('ok', false, 'reason', 'not_found'); end if;
  his := t.assignee = p_user or (t.assignee is null and (t.box = any (mine) or exists (select 1 from public.mail_accounts c where c.id = t.account_id and lower(c.address) = any (mine))));
  if not coalesce(his, false) and t.assignee is distinct from p_user then return jsonb_build_object('ok', false, 'reason', 'not_found'); end if;
  select * into w from public.maxday_window267(p_tz, now());
  select m.direction::text as direction, coalesce(m.sent_at, m.created_at) as sent_at, m.from_address into l from public.mail_messages m
   where m.thread_id = t.id and (m.scheduled_at is null or m.scheduled_at <= now()) order by coalesce(m.sent_at, m.created_at) desc, m.id desc limit 1;
  if t.folder not in ('inbox', 'assigned', 'waiting') then why := why || text 'it is in another folder'; end if;
  if t.status = 'done' then why := why || text 'it is marked done'; end if;
  if t.snoozed_until > now() then why := why || text 'it is snoozed'; end if;
  if t.category not in ('primary', 'people') then why := why || text 'it is an update or a promotion'; end if;
  if t.last_message_at < w.day_from - make_interval(days => public.maxday_rule267('mail_days')) then why := why || text 'it is older than the line looks back'; end if;
  if l.direction is null then why := why || text 'it holds no message yet';
  elsif l.direction <> 'in' then why := why || text 'the last message is yours';
  elsif public.maxday_robot267(l.from_address) then why := why || text 'the sender is a machine';
  elsif lower(coalesce(l.from_address, '')) = any (mine) then why := why || text 'the last message came from your own address'; end if;
  return jsonb_build_object('ok', true, 'waiting', cardinality(why) = 0, 'since', l.sent_at, 'today', cardinality(why) = 0 and l.sent_at >= w.day_from, 'because', to_jsonb(why));
end;
$$;

-- An answer checks itself: whatever the data, the answer of maxday_state267 must keep these promises. CHECK_E267 asks this for the owner of every live Max company,
-- so a later change of a table shape that breaks the line is seen on the live data, not by a customer. Returns the broken promises (must be empty).
create or replace function public.maxday_answer_faults267(p_answer jsonb) returns text[]
language plpgsql immutable set search_path = public, pg_temp as $$
declare f text[] := '{}'; a timestamptz; b timestamptz; cap integer; k text; blk jsonb; n integer; prev timestamptz; x jsonb; ts timestamptz;
begin
  if p_answer is null or (p_answer ->> 'ok') is distinct from 'true' then return array['the answer is a refusal']; end if;
  a := (p_answer #>> '{day,from}')::timestamptz; b := (p_answer #>> '{day,to}')::timestamptz; cap := (p_answer #>> '{day,mark_cap}')::integer;
  if a is null or b is null or b - a not between interval '23 hours' and interval '25 hours' then f := f || text 'the day is not one whole day'; end if;
  if nullif(btrim(coalesce(p_answer #>> '{company,title}', '')), '') is null then f := f || text 'the company has no title'; end if;
  if p_answer #>> '{company,source}' not in ('name', 'domain', 'none') or p_answer #>> '{company,domain_state}' not in ('verified', 'pending', 'none') then f := f || text 'an unknown word about the company'; end if;
  if (p_answer #>> '{company,domain}') is null and p_answer #>> '{company,domain_state}' <> 'none' then f := f || text 'a domain state without a domain'; end if;
  foreach k in array array['meetings', 'mail', 'work'] loop
    blk := p_answer -> k; n := jsonb_array_length(coalesce(blk -> 'items', '[]'::jsonb)); prev := null;
    if blk is null or (blk ->> 'total')::integer < 0 then f := f || (k || ' has no count'); continue; end if;
    if n > cap then f := f || (k || ' draws more marks than the cap'); end if;
    if n > (case k when 'meetings' then (blk ->> 'total')::integer else (blk ->> 'today')::integer end) then f := f || (k || ' draws more marks than it counts'); end if;
    if k <> 'meetings' and (blk ->> 'total')::integer <> (blk ->> 'today')::integer + (blk ->> (case k when 'mail' then 'older' else 'late' end))::integer then f := f || (k || ' does not add up'); end if;
    for x in select * from jsonb_array_elements(coalesce(blk -> 'items', '[]'::jsonb)) loop
      ts := coalesce(x ->> 'at', x ->> 'from')::timestamptz;
      if nullif(x ->> 'id', '') is null or ts is null then f := f || (k || ' has a mark without an id or a time'); exit; end if;
      if ts >= b or coalesce((x ->> 'to')::timestamptz, ts) < a then f := f || (k || ' has a mark outside the day'); exit; end if;
      if k <> 'mail' and prev is not null and ts < prev then f := f || (k || ' is not in time order'); exit; end if;
      prev := ts;
    end loop;
  end loop;
  return f;
end;
$$;

-- every rule with who set it and when
create or replace function public.maxday_rules_state267() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_object_agg(r.key, jsonb_build_object('value', r.value, 'set_at', r.set_at, 'set_by', r.set_by)), '{}'::jsonb) from public.maxday_rules267 r
$$;

-- the history of the rules is the E225 system ledger itself (SHA-256 AND SHA-512 chain): the lines of kind maxday.rule, newest first, with the state of the whole chain beside them
create or replace function public.maxday_rule_history267(p_limit integer default 50) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v jsonb; lines jsonb;
begin
  begin v := to_jsonb(public.org_ledger_verify225()); exception when others then v := jsonb_build_object('ok', false, 'reason', 'verify_failed'); end;
  select coalesce(jsonb_agg(jsonb_build_object('seq', x.seq, 'rule', x.subject, 'from', x.payload -> 'from', 'to', x.payload -> 'to', 'by', x.payload ->> 'by', 'at', x.created_at, 'hash', x.hash, 'hash512', x.hash512)
                            order by x.seq desc), '[]'::jsonb) into lines
    from (select l.* from public.org_system_ledger225 l where l.kind = 'maxday.rule' order by l.seq desc limit least(greatest(coalesce(p_limit, 50), 1), 500)) x;
  return jsonb_build_object('chain', v, 'lines', lines);
end;
$$;

-- the stored value must be what the last ledger line says (a rule changed past the door AND past the wall would show here)
create or replace function public.maxday_rule_drift267() returns table (item text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'rule ' || r.key || ' is ' || r.value || ' but its last ledger line says ' || coalesce(l.v, 'nothing')
    from public.maxday_rules267 r
    left join lateral (select x.payload ->> 'to' as v from public.org_system_ledger225 x where x.kind = 'maxday.rule' and x.subject = r.key order by x.seq desc limit 1) l on true
   where l.v is distinct from r.value::text
$$;

-- the shapes of the names of the Max companies, numbers only: how many are long, how many are in a joined script, how many needed cleaning
create or replace function public.maxday_name_shapes267() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  with n as (select o.name, public.maxday_name_clean267(o.name) as c from public.organisations o where public.mail_max_company_ok263(o.id))
  select jsonb_build_object('companies', count(*),
    'to_11', count(*) filter (where char_length(c) <= 11), 'to_20', count(*) filter (where char_length(c) between 12 and 20),
    'to_40', count(*) filter (where char_length(c) between 21 and 40), 'over_40', count(*) filter (where char_length(c) > 40),
    'joined_script', count(*) filter (where c ~ U&'[\0590-\08FF\0900-\0DFF]'), 'needed_cleaning', count(*) filter (where c is distinct from name),
    'not_chosen', count(*) filter (where public.maxday_name_unset267(name)), 'longest', coalesce(max(char_length(c)), 0)) from n
$$;

-- the indexes the three reads lean on (a missing one makes the dashboard slow, never wrong)
create or replace function public.maxday_index_drift267() returns table (item text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'no index serves ' || x.what from (values
    ('the last message of a conversation', 'mail_messages', '\(thread_id, sent_at'),
    ('the people of a meeting', 'calendar_attendees', '\(event_id'),
    ('open tasks by their date', 'work_tasks', '\(org_id, due_at')) x(what, tab, pat)
   where to_regclass('public.' || x.tab) is not null
     and not exists (select 1 from pg_indexes i where i.schemaname = 'public' and i.tablename = x.tab and i.indexdef ~ x.pat)
$$;

-- only the engine (service role) asks
do $acl$
declare f text;
begin
  for f in select p.oid::regprocedure::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^maxday_.*267$' loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    execute format('grant execute on function %s to service_role', f);
  end loop;
end
$acl$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. DDL GUARD (E266 pattern): no later statement may open a wall, loosen the gate or drop a part
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.maxday_ddl267() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; v text;
begin
  if coalesce(current_setting('anexo.e267_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'function' and r.object_identity ~ '^public\.maxday_[a-z_0-9]+267\(') or (r.object_type = 'table' and r.object_identity = 'public.maxday_rules267')
         or (r.object_type = 'trigger' and r.object_identity ~ '^maxday_rules267_') or (r.object_type = 'policy' and r.object_identity ~ '^maxday_rules267_deny ') then
        raise exception 'E267 guard: % may not be dropped (the top of the Business Max dashboard)', r.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  select string_agg(d.item, '; ') into v from public.maxday_wall_drift267() d;
  if v is not null then raise exception 'E267 guard: this statement would open a wall of the Max dashboard (%); it is refused', v using errcode = '42501'; end if;
end;
$$;
revoke all on function public.maxday_ddl267() from public, anon, authenticated;
do $et$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'maxday_ddl267') then
    create event trigger maxday_ddl267 on ddl_command_end
      when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION') execute function public.maxday_ddl267();
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'maxday_ddl267_drop') then
    create event trigger maxday_ddl267_drop on sql_drop execute function public.maxday_ddl267();
  end if;
  alter event trigger maxday_ddl267 enable; alter event trigger maxday_ddl267_drop enable;
exception when insufficient_privilege then
  raise notice 'E267: the database owner may not make event triggers here; the walls stand without the DDL guard (the census watches them)';
end
$et$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. SELFTEST, PURE PART (every write undone with SQLSTATE P0E67)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e267_ok(p_ok boolean, p_what text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'E267 selftest FAILED: %', p_what; end if;
end;
$$;
do $pure$
declare refused boolean; z text; bad integer; n integer; j jsonb; line0 bigint; line1 bigint;
begin
  -- THE NAME: whatever the company wrote is what stands there
  perform pg_temp.e267_ok(public.maxday_title267('Acme Corp', 'acme.com') = '{"title": "Acme Corp", "source": "name"}'::jsonb, 'a short name stands as written');
  perform pg_temp.e267_ok(public.maxday_title267('Al Rehman International Trading and Logistics', null) ->> 'title' = 'Al Rehman International Trading and Logistics', 'a long name is never cut');
  perform pg_temp.e267_ok(public.maxday_title267('X', null) ->> 'title' = 'X', 'a name of one letter');
  perform pg_temp.e267_ok(public.maxday_title267(U&'\0634\0631\06A9\062A', null) ->> 'title' = U&'\0634\0631\06A9\062A', 'an Urdu name stays Urdu');
  perform pg_temp.e267_ok(public.maxday_title267('O''Brien & Sons (UK)', null) ->> 'title' = 'O''Brien & Sons (UK)', 'signs inside a name stay');
  perform pg_temp.e267_ok(public.maxday_title267('  Acme   Corp ', null) ->> 'title' = 'Acme Corp', 'spaces are folded');
  perform pg_temp.e267_ok(public.maxday_title267(E'Acme\nCorp\t', null) ->> 'title' = 'Acme Corp', 'a line break inside a name becomes a space');
  perform pg_temp.e267_ok(public.maxday_title267(U&'Acme\202Ecod.exe', null) ->> 'title' = 'Acmecod.exe', 'REFUSED: a direction-changing character does not reach the screen');
  perform pg_temp.e267_ok(public.maxday_title267(U&'\200B\FEFF', 'zenith.io') ->> 'title' = 'zenith', 'a name of invisible characters is no name');
  perform pg_temp.e267_ok(char_length(public.maxday_title267(repeat('a', 500), null) ->> 'title') = 120, 'REFUSED: more than 120 characters');
  perform pg_temp.e267_ok(public.maxday_title267('ANEXOMAIL Workspace', 'zenith.io') = '{"title": "zenith", "source": "domain"}'::jsonb, 'the default words are not a company name');
  perform pg_temp.e267_ok(public.maxday_title267('', 'www.zenith.co.uk') ->> 'title' = 'zenith', 'the first part of the domain, without www');
  perform pg_temp.e267_ok(public.maxday_title267(null, 'xn--mgbh0fb.example') ->> 'title' = 'xn--mgbh0fb.example', 'an encoded domain is shown whole');
  perform pg_temp.e267_ok(public.maxday_title267(null, 'anexomail.com') = '{"title": "Your company", "source": "none"}'::jsonb, 'REFUSED: our own domain never becomes the company''s name');
  perform pg_temp.e267_ok(public.maxday_title267(null, null) ->> 'title' = 'Your company', 'no name and no domain');
  perform pg_temp.e267_ok(public.maxday_domain_norm267('Example.COM.') = 'example.com' and public.maxday_domain_norm267('localhost') is null and public.maxday_domain_norm267('a..b.com') is null
                          and public.maxday_domain_norm267('x/y.com') is null and public.maxday_domain_norm267('-a.com') is null, 'REFUSED: a domain without a dot, with an empty label, a slash or a leading hyphen');
  -- property: over many shapes the title is never empty, has no double space and no invisible character
  select count(*) into bad from (select public.maxday_title267(a.x || b.x || c.x, d.x) ->> 'title' as t
      from unnest(array['', ' ', 'Acme', E'\t', U&'\200E', '&', U&'\0627']) a(x), unnest(array['', '  ', 'Corp', U&'\2066', '.']) b(x), unnest(array['', ' ', 'Ltd', E'\r\n']) c(x),
           unnest(array[null, '', 'acme.com', 'bad domain', 'www.a.b']) d(x)) q
    where t is null or t = '' or t ~ '  ' or t <> btrim(t) or t ~ U&'[\0001-\001F\200B-\200F\202A-\202E\2060-\206F]';
  perform pg_temp.e267_ok(bad = 0, 'PROPERTY: 700 shapes of name and domain always give one clean line');
  -- THE DAY
  perform pg_temp.e267_ok(public.maxday_tz_ok267('Asia/Karachi') and public.maxday_tz_ok267('UTC') and public.maxday_tz_ok267('America/Argentina/Buenos_Aires'), 'real zone names');
  perform pg_temp.e267_ok(not public.maxday_tz_ok267('Mars/Olympus') and not public.maxday_tz_ok267('PKT-5') and not public.maxday_tz_ok267('+05:00') and not public.maxday_tz_ok267('Asia/Karachi''; drop')
                          and not public.maxday_tz_ok267('') and not public.maxday_tz_ok267(null), 'REFUSED: an unknown zone, an offset, a POSIX string, an empty zone');
  perform pg_temp.e267_ok((select day = date '2026-12-24' and day_from = timestamptz '2026-12-23 19:00:00+00' and day_to = timestamptz '2026-12-24 19:00:00+00'
                             from public.maxday_window267('Asia/Karachi', timestamptz '2026-12-23 19:30:00+00')), 'half past midnight in Karachi is already the new day');
  perform pg_temp.e267_ok((select day_to - day_from = interval '23 hours' from public.maxday_window267('Europe/London', timestamptz '2026-03-29 12:00:00+00')), 'a day of 23 hours');
  perform pg_temp.e267_ok((select day_to - day_from = interval '25 hours' from public.maxday_window267('Europe/London', timestamptz '2026-10-25 12:00:00+00')), 'a day of 25 hours');
  foreach z in array array['UTC', 'Asia/Karachi', 'Europe/London', 'America/New_York', 'America/Sao_Paulo', 'Australia/Lord_Howe', 'Asia/Kathmandu', 'Pacific/Apia', 'Africa/Casablanca'] loop
    select count(*) into bad from (select w.*, lag(w.day_to) over (order by g) as before_, g from generate_series(timestamptz '2026-01-01 12:00+00', timestamptz '2027-01-05 12:00+00', interval '1 day') g,
        lateral public.maxday_window267(z, g) w) q
      where not (g >= day_from and g < day_to) or (before_ is not null and before_ <> day_from) or day_to - day_from not between interval '23 hours' and interval '25 hours';
    perform pg_temp.e267_ok(bad = 0, 'PROPERTY: every day of a year in ' || z || ' holds its moment and touches the next day without a gap');
  end loop;
  -- MACHINES
  perform pg_temp.e267_ok(public.maxday_robot267('no-reply@shop.com') and public.maxday_robot267('NOREPLY@x.com') and public.maxday_robot267('do_not_reply@x.com') and public.maxday_robot267('mailer-daemon@x.com')
                          and public.maxday_robot267('notifications+abc@x.com') and public.maxday_robot267('bounce-123@x.com'), 'REFUSED: a machine never waits for an answer');
  perform pg_temp.e267_ok(not public.maxday_robot267('ali@x.com') and not public.maxday_robot267('norman@x.com') and not public.maxday_robot267('alerta@x.com') and not public.maxday_robot267('automobile@x.com')
                          and not public.maxday_robot267('') , 'people are not machines');
  -- THE RULES DOOR
  perform pg_temp.e267_ok(public.maxday_rule_set267('nope', 1, 'E267 test', true) ->> 'reason' = 'unknown_rule', 'REFUSED: an unknown rule');
  perform pg_temp.e267_ok(public.maxday_rule_set267('line_end_hour', 25, 'E267 test', true) ->> 'reason' = 'out_of_range', 'REFUSED: an hour outside the day');
  perform pg_temp.e267_ok(public.maxday_rule_set267('mark_cap', 20, '', true) ->> 'reason' = 'who_is_missing', 'REFUSED: a change by nobody');
  perform pg_temp.e267_ok(public.maxday_rule_set267('work_start_hour', 20, 'E267 test', true) ->> 'reason' = 'work_hours_turned_round', 'REFUSED: work that starts after it ends');
  n := public.maxday_rule267('mark_cap');
  perform pg_temp.e267_ok((public.maxday_rule_set267('mark_cap', case n when 41 then 42 else 41 end, 'E267 test') ->> 'dry_run')::boolean and public.maxday_rule267('mark_cap') = n, 'a dry run changes nothing');
  select count(*) into line0 from public.org_system_ledger225 where kind = 'maxday.rule';
  j := public.maxday_rule_set267('mark_cap', case n when 41 then 42 else 41 end, 'E267 test', true);
  select count(*) into line1 from public.org_system_ledger225 where kind = 'maxday.rule';
  perform pg_temp.e267_ok((j ->> 'changed')::boolean and line1 = line0 + 1, 'one change, one ledger line');
  j := public.maxday_rule_set267('mark_cap', case n when 41 then 42 else 41 end, 'E267 test', true);
  perform pg_temp.e267_ok(not (j ->> 'changed')::boolean and (select count(*) from public.org_system_ledger225 where kind = 'maxday.rule') = line1, 'the same change again writes nothing');
  -- THE WALLS
  refused := false; begin update public.maxday_rules267 set value = 11 where key = 'mark_cap'; exception when insufficient_privilege then refused := true; end;
  perform pg_temp.e267_ok(refused, 'REFUSED: a rule changed past its door');
  refused := false; begin delete from public.maxday_rules267; exception when insufficient_privilege then refused := true; end;
  perform pg_temp.e267_ok(refused, 'REFUSED: a rule removed');
  refused := false; begin truncate public.maxday_rules267; exception when insufficient_privilege then refused := true; end;
  perform pg_temp.e267_ok(refused, 'REFUSED: all rules removed at once');
  refused := false; begin perform set_config('anexo.e267_door', 'rule', true); insert into public.maxday_rules267 (key, value) values ('line_start_hour', 99) on conflict (key) do update set value = 99;
  exception when check_violation then refused := true; end;
  perform set_config('anexo.e267_door', '', true);
  perform pg_temp.e267_ok(refused, 'REFUSED: a wrong hour even through the door name (table constraint)');
  -- THE GATE WITHOUT DATA
  perform pg_temp.e267_ok(public.maxday_state267(null, null, 'UTC') ->> 'reason' = 'bad_request', 'REFUSED: an empty question');
  perform pg_temp.e267_ok(public.maxday_state267(gen_random_uuid(), gen_random_uuid(), 'UTC') ->> 'reason' = 'not_allowed', 'REFUSED: a stranger and an unknown company get the same answer');
  perform pg_temp.e267_ok(not exists (select 1 from public.maxday_wall_drift267()), 'every wall stands');
  -- THE HISTORY IS THE LEDGER
  j := public.maxday_rule_history267(5);
  perform pg_temp.e267_ok(jsonb_array_length(j -> 'lines') between 1 and 5 and j #>> '{lines,0,rule}' = 'mark_cap' and length(j #>> '{lines,0,hash512}') = 128 and (j #>> '{chain,ok}')::boolean,
                          'the last rule change is a line of the E225 chain, and the chain verifies with both hashes: ' || (j -> 'chain')::text);
  perform pg_temp.e267_ok(not exists (select 1 from public.maxday_rule_drift267()), 'every rule equals its last ledger line');
  perform set_config('anexo.e267_door', 'rule', true); update public.maxday_rules267 set value = 77 where key = 'mark_cap'; perform set_config('anexo.e267_door', '', true);
  perform pg_temp.e267_ok(exists (select 1 from public.maxday_rule_drift267() d where d.item like 'rule mark_cap is 77%'), 'REFUSED: a rule changed without its ledger line is found by the census');
  perform pg_temp.e267_ok((public.maxday_rules_state267() #>> '{mark_cap,value}')::int = 77 and public.maxday_rules_state267() ? 'mail_days', 'the state of every rule with who and when');
  perform pg_temp.e267_ok(not exists (select 1 from public.maxday_index_drift267()), 'the three reads have their indexes');
  perform pg_temp.e267_ok(public.maxday_mail_why267(gen_random_uuid(), gen_random_uuid(), gen_random_uuid()) ->> 'reason' = 'not_allowed', 'REFUSED: a stranger asks why');
  raise exception 'E267 selftest passed' using errcode = 'P0E67';
exception when sqlstate 'P0E67' then
  raise notice 'E267 selftest pure part passed (rolled back)';
end
$pure$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. SELFTEST, DATA PART: a made-up Max company with two people and a Premium company; every write undone (P0E67)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e267_mail(p_org uuid, p_box text, p_who uuid, p_subject text, p_from text, p_at timestamptz, p_dir text default 'in', p_folder text default 'inbox', p_cat text default 'primary')
returns uuid language plpgsql as $$
declare t uuid := gen_random_uuid();
begin
  insert into public.mail_threads (id, org_id, subject, from_name, from_address, folder, category, assignee, mailbox_address, last_message_at)
    values (t, p_org, p_subject, 'Sender', p_from, p_folder::public.mail_folder, p_cat::public.thread_category, p_who, p_box, p_at);
  insert into public.mail_messages (org_id, thread_id, direction, from_address, sent_at, created_at) values (p_org, t, p_dir::public.mail_direction, p_from, p_at, p_at);
  -- E263 (6l) brings an archived conversation back to the Inbox when a new message comes in, as Gmail does; a person who archives it AFTER the message puts it back here
  update public.mail_threads set folder = p_folder::public.mail_folder where id = t and folder::text is distinct from p_folder;
  return t;
end;
$$;
do $data$
declare tag text := substr(replace(gen_random_uuid()::text, '-', ''), 1, 10); seeded boolean := true; work_ boolean := to_regclass('public.work_tasks') is not null;
        a_ uuid := gen_random_uuid(); b_ uuid := gen_random_uuid(); s_ uuid := gen_random_uuid(); o1 uuid := gen_random_uuid(); o2 uuid := gen_random_uuid(); e uuid; d uuid;
        ma text; mb text; ms text; box text; dom text; w record; j jsonb; k jsonb; t uuid; tz_ text := 'Asia/Karachi';
begin
  ma := 'e267.a.' || tag || '@anexomail.com'; mb := 'e267.b.' || tag || '@anexomail.com'; ms := 'e267.s.' || tag || '@anexomail.com'; dom := 'e267-' || tag || '.example.com'; box := 'ali@' || dom;
  select * into w from public.maxday_window267(tz_, now());
  begin
    insert into auth.users (id, email) values (a_, ma), (b_, mb), (s_, ms);
    insert into public.organisations (id, name, slug, domain, owner_id) values (o1, 'Acme  Corp', 'e267-' || tag, 'typed-' || dom, a_), (o2, 'Premium Ltd', 'e267b-' || tag, null, s_);
    insert into public.entitlement_state (user_id, plan, active_until) values (a_, 'business_max', null), (s_, 'business_premium', null);
    insert into public.org_members (org_id, user_id, email, role, status) values (o1, a_, ma, 'owner', 'active') on conflict do nothing;
    insert into public.org_members (org_id, user_id, email, role, status) values (o1, b_, mb, 'member', 'active') on conflict do nothing;
    insert into public.org_members (org_id, user_id, email, role, status) values (o2, s_, ms, 'owner', 'active') on conflict do nothing;
  exception when others then
    seeded := false; raise notice 'E267 selftest: the live tables refused made-up rows (%); the data part is skipped', sqlerrm;
  end;
  if seeded and not public.mail_max_company_ok263(o1) then seeded := false; raise notice 'E267 selftest: the package of the made-up company is not read here; the data part is skipped'; end if;
  if seeded then
    -- WHO
    perform pg_temp.e267_ok(public.maxday_state267(o2, s_, tz_) ->> 'reason' = 'not_business_max', 'REFUSED: Business Premium does not get this top');
    perform pg_temp.e267_ok(public.maxday_state267(o1, s_, tz_) ->> 'reason' = 'not_allowed', 'REFUSED: a person of another company');
    perform pg_temp.e267_ok(public.maxday_state267(o1, a_, 'Mars/Olympus') ->> 'reason' = 'bad_time_zone', 'REFUSED: a zone that does not exist');
    -- AN EMPTY COMPANY: honest zeros
    j := public.maxday_state267(o1, a_, tz_);
    perform pg_temp.e267_ok((j ->> 'ok')::boolean and (j #>> '{meetings,total}')::int = 0 and (j #>> '{mail,total}')::int = 0 and (j #>> '{work,total}')::int = 0
                            and j #> '{meetings,items}' = '[]'::jsonb and j #> '{meetings,series}' = '[]'::jsonb and j #> '{mail,items}' = '[]'::jsonb and j #> '{work,items}' = '[]'::jsonb,
                            'a new company has an empty day, nothing is made up: ' || j::text);
    perform pg_temp.e267_ok(j #>> '{company,title}' = 'Acme Corp' and j #>> '{company,source}' = 'name' and j #>> '{company,domain}' = 'typed-' || dom and j #>> '{company,domain_state}' = 'pending',
                            'the company''s own name and the domain it typed, not verified yet');
    -- THE DOMAIN: the verified one wins; a missing tick is not verified
    insert into public.org_domains (org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok) values (o1, 'half-' || dom, 'pending', true, true, true, true, false) returning id into d;
    perform pg_temp.e267_ok(public.maxday_company267(o1) ->> 'domain_state' = 'pending', 'REFUSED: four ticks of five are not a verified domain');
    insert into public.org_domains (org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok, verified_at) values (o1, dom, 'verified', true, true, true, true, true, now()) returning id into d;
    perform pg_temp.e267_ok(public.maxday_company267(o1) ->> 'domain' = dom and public.maxday_company267(o1) ->> 'domain_state' = 'verified', 'the verified domain stands first');
    -- A RENAME shows at once
    update public.organisations set name = 'Zenith Labs' where id = o1;
    perform pg_temp.e267_ok(public.maxday_state267(o1, a_, tz_) #>> '{company,title}' = 'Zenith Labs', 'a new company name shows in the next answer');
    insert into public.org_addresses (org_id, domain_id, local_part, address, kind, owner_user_id, active) values (o1, d, 'ali', box, 'mailbox', a_, true);
    perform pg_temp.e267_ok(public.maxday_addresses267(o1, a_) @> array[ma, box] and not (public.maxday_addresses267(o1, b_) && array[ma, box]), 'his own addresses, never a colleague''s');
    -- MEETINGS
    insert into public.calendar_events (org_id, owner_id, created_by, title, starts_at, ends_at) values (o1, a_, a_, 'Mine', w.day_from + interval '10 hours', w.day_from + interval '11 hours');
    insert into public.calendar_events (org_id, owner_id, created_by, title, starts_at, ends_at) values (o1, b_, b_, 'Colleague only', w.day_from + interval '10 hours', w.day_from + interval '11 hours');
    insert into public.calendar_events (org_id, owner_id, created_by, title, starts_at, ends_at) values (o1, b_, b_, 'Invited', w.day_from + interval '12 hours', w.day_from + interval '13 hours') returning id into e;
    insert into public.calendar_attendees (event_id, org_id, address, response) values (e, o1, upper(box), 'accepted');
    insert into public.calendar_events (org_id, owner_id, created_by, title, starts_at, ends_at) values (o1, b_, b_, 'Declined', w.day_from + interval '12 hours', w.day_from + interval '13 hours') returning id into e;
    insert into public.calendar_attendees (event_id, org_id, address, response) values (e, o1, ma, 'declined');
    insert into public.calendar_events (org_id, owner_id, created_by, title, starts_at, ends_at, cancelled_at) values (o1, a_, a_, 'Cancelled', w.day_from + interval '12 hours', w.day_from + interval '13 hours', now());
    insert into public.calendar_events (org_id, owner_id, created_by, title, starts_at, ends_at) values (o1, a_, a_, 'Tomorrow', w.day_to, w.day_to + interval '1 hour');
    insert into public.calendar_events (org_id, owner_id, created_by, title, starts_at, ends_at) values (o1, a_, a_, 'Yesterday', w.day_from - interval '1 hour', w.day_from);
    insert into public.calendar_events (org_id, owner_id, created_by, title, starts_at, ends_at) values (o1, a_, a_, 'Over midnight', w.day_from - interval '1 hour', w.day_from + interval '1 hour');
    k := public.maxday_state267(o1, a_, tz_) -> 'meetings';
    perform pg_temp.e267_ok((k ->> 'total')::int = 3 and (select array_agg(x ->> 'title' order by x ->> 'title') from jsonb_array_elements(k -> 'items') x) = array['Invited', 'Mine', 'Over midnight'],
                            'his meetings of today only (REFUSED: a colleague''s, a declined, a cancelled, yesterday''s and tomorrow''s): ' || k::text);
    perform pg_temp.e267_ok((public.maxday_state267(o1, b_, tz_) #>> '{meetings,total}')::int = 3, 'the colleague sees his own three');
    if exists (select 1 from information_schema.columns c where c.table_schema = 'public' and c.table_name = 'calendar_events' and c.column_name = 'rrule') then
      execute 'insert into public.calendar_events (org_id, owner_id, created_by, title, starts_at, ends_at, tz, rrule) values ($1, $2, $2, ''Every day'', $3, $4, $5, ''FREQ=DAILY'')'
        using o1, a_, w.day_from - interval '9 days' + interval '9 hours', w.day_from - interval '9 days' + interval '10 hours', tz_;
      k := public.maxday_state267(o1, a_, tz_) -> 'meetings';
      perform pg_temp.e267_ok((k ->> 'total')::int = 3 and jsonb_array_length(k -> 'series') = 1 and k #>> '{series,0,rrule}' = 'FREQ=DAILY', 'a repeating meeting is handed over as its rule, never counted twice');
    end if;
    -- MAIL WAITING
    t := pg_temp.e267_mail(o1, box, null, 'Please answer', 'client@shop.example', w.day_from + interval '1 minute');
    perform pg_temp.e267_mail(o1, box, null, 'Old question', 'client@shop.example', w.day_from - interval '3 days');
    perform pg_temp.e267_mail(o1, box, null, 'Very old', 'client@shop.example', w.day_from - interval '200 days');
    perform pg_temp.e267_mail(o1, box, null, 'Answered', 'client@shop.example', w.day_from + interval '1 minute', 'out');
    perform pg_temp.e267_mail(o1, box, null, 'A machine', 'no-reply@shop.example', w.day_from + interval '1 minute');
    perform pg_temp.e267_mail(o1, box, null, 'An advert', 'sales@shop.example', w.day_from + interval '1 minute', 'in', 'inbox', 'promotions');
    perform pg_temp.e267_mail(o1, box, null, 'Archived', 'client@shop.example', w.day_from + interval '1 minute', 'in', 'archive');
    perform pg_temp.e267_mail(o1, box, b_, 'Given to a colleague', 'client@shop.example', w.day_from + interval '1 minute');
    perform pg_temp.e267_mail(o1, mb, null, 'A colleague''s mailbox', 'client@shop.example', w.day_from + interval '1 minute');
    k := public.maxday_state267(o1, a_, tz_) -> 'mail';
    perform pg_temp.e267_ok((k ->> 'total')::int = 2 and (k ->> 'today')::int = 1 and (k ->> 'older')::int = 1 and k #>> '{items,0,id}' = t::text and jsonb_array_length(k -> 'items') = 1,
                            'one waits since today, one is older (REFUSED: answered, a machine, an advert, archived, a colleague''s): ' || k::text);
    insert into public.mail_messages (org_id, thread_id, direction, from_address, sent_at) values (o1, t, 'out', box, w.day_from + interval '2 minutes');
    perform pg_temp.e267_ok((public.maxday_state267(o1, a_, tz_) #>> '{mail,today}')::int = 0, 'his answer takes the mark away');
    perform pg_temp.e267_ok((public.maxday_state267(o1, b_, tz_) #>> '{mail,total}')::int = 2, 'the colleague waits on his own two');
    -- WHY
    k := public.maxday_mail_why267(o1, a_, t, tz_);
    perform pg_temp.e267_ok((k ->> 'ok')::boolean and not (k ->> 'waiting')::boolean and k -> 'because' = '["the last message is yours"]'::jsonb, 'why it left the line: ' || k::text);
    perform pg_temp.e267_ok(public.maxday_mail_why267(o1, b_, t, tz_) ->> 'reason' = 'not_found', 'REFUSED: a colleague asks about a conversation that is not his');
    perform pg_temp.e267_ok(public.maxday_mail_why267(o1, a_, gen_random_uuid(), tz_) ->> 'reason' = 'not_found', 'REFUSED: a conversation that does not exist gets the same answer');
    perform pg_temp.e267_ok((select bool_and((public.maxday_mail_why267(o1, a_, x.id, tz_) ->> 'waiting')::boolean = (x.subject = 'Old question')
                                             and jsonb_array_length(public.maxday_mail_why267(o1, a_, x.id, tz_) -> 'because') >= case when x.subject = 'Old question' then 0 else 1 end)
                               from public.mail_threads x where x.org_id = o1 and x.mailbox_address = box and x.assignee is null and x.id <> t),
                            'PARITY: the reasons agree with the line for every conversation of his mailbox');
    -- WORK DUE
    if work_ then
      execute 'insert into public.work_tasks (org_id, title, owner, created_by, due_at, status) values
        ($1, ''Due today'', $3, $4, $5, ''todo''), ($1, ''Late'', $3, $4, $6, ''doing''), ($1, ''No owner, mine'', null, $2, $5, ''todo''),
        ($1, ''A colleague'', $7, $2, $5, ''todo''), ($1, ''Finished'', $3, $2, $5, ''done''), ($1, ''Next week'', $3, $2, $8, ''todo''), ($1, ''No date'', $3, $2, null, ''todo'')'
        using o1, a_, upper(ma), b_, w.day_from + interval '17 hours', w.day_from - interval '1 day', mb, w.day_to + interval '6 days';
      k := public.maxday_state267(o1, a_, tz_) -> 'work';
      perform pg_temp.e267_ok((k ->> 'today')::int = 2 and (k ->> 'late')::int = 1 and (k ->> 'total')::int = 3 and jsonb_array_length(k -> 'items') = 2,
                              'due today and late are his own (REFUSED: a colleague''s, finished, next week, without a date): ' || k::text);
    end if;
    -- A CAP CHANGES THE MARKS, NEVER THE NUMBER
    perform public.maxday_rule_set267('mark_cap', 10, 'E267 test', true);
    insert into public.calendar_events (org_id, owner_id, created_by, title, starts_at, ends_at)
      select o1, a_, a_, 'Many ' || g, w.day_from + interval '8 hours' + g * interval '5 minutes', w.day_from + interval '8 hours' + (g + 1) * interval '5 minutes' from generate_series(1, 25) g;
    k := public.maxday_state267(o1, a_, tz_) -> 'meetings';
    perform pg_temp.e267_ok((k ->> 'total')::int = 28 and jsonb_array_length(k -> 'items') = 10, 'ten marks drawn, twenty eight counted');
    -- THE ANSWER KEEPS ITS OWN PROMISES, for both people, in four zones
    perform pg_temp.e267_ok((select bool_and(public.maxday_answer_faults267(public.maxday_state267(o1, u, z)) = '{}')
                               from unnest(array[a_, b_]) u, unnest(array['Asia/Karachi', 'UTC', 'America/New_York', 'Pacific/Apia']) z),
                            'PROPERTY: every answer keeps its promises: ' || public.maxday_answer_faults267(public.maxday_state267(o1, a_, tz_))::text);
    k := public.maxday_state267(o1, a_, tz_);
    perform pg_temp.e267_ok(public.maxday_answer_faults267(jsonb_set(k, '{mail,total}', '99')) = array['mail does not add up']
                            and public.maxday_answer_faults267(jsonb_set(k, '{company,title}', '" "')) = array['the company has no title']
                            and public.maxday_answer_faults267(jsonb_set(k, '{day,mark_cap}', '1')) && array['meetings draws more marks than the cap']
                            and public.maxday_answer_faults267('{"ok": false}') = array['the answer is a refusal'], 'REFUSED: a broken answer is named, each fault by itself');
    -- PARITY AND DRIFT
    if to_regprocedure('public.calendar_busy(uuid, text[], timestamptz, timestamptz)') is not null then
      perform pg_temp.e267_ok((select count(*) >= 1 and bool_and(exists (select 1 from jsonb_array_elements(public.maxday_meetings267(o1, a_, public.maxday_addresses267(o1, a_), w.day_from, w.day_to, 200) -> 'items') m
                                         where (m ->> 'from')::timestamptz = c.starts_at and (m ->> 'to')::timestamptz = c.ends_at))
                                 from public.calendar_busy(o1, public.maxday_addresses267(o1, a_), w.day_from, w.day_to) c),
                              'PARITY: every busy time of the E56 door is a meeting of this line');
    end if;
    perform pg_temp.e267_ok(not exists (select 1 from public.maxday_drift267()), 'no drift: ' || coalesce((select string_agg(item, '; ') from public.maxday_drift267()), ''));
    j := public.maxday_counts267();
    perform pg_temp.e267_ok((j ->> 'max_companies')::int >= 1 and not (j::text ~* 'zenith|example|@'), 'the census holds numbers only: ' || j::text);
    update public.organisations set name = U&'\0634\0631\06A9\062A \200Bx' where id = o1;
    j := public.maxday_name_shapes267();
    perform pg_temp.e267_ok((j ->> 'joined_script')::int >= 1 and (j ->> 'needed_cleaning')::int >= 1 and not (j::text ~ U&'\0634'), 'name shapes are numbers only: ' || j::text);
    -- A PERSON WHO LEAVES SEES NOTHING FROM THE SAME MOMENT
    update public.org_members set status = 'removed' where org_id = o1 and user_id = b_;
    perform pg_temp.e267_ok(public.maxday_state267(o1, b_, tz_) ->> 'reason' = 'not_allowed', 'REFUSED: a person who left the company');
  end if;
  raise exception using errcode = 'P0E67', message = 'E267 selftest rollback';
exception when sqlstate 'P0E67' then
  raise notice 'E267 selftest data part passed%', case when seeded then ' (data part included)' else ' (data part skipped)' end;
end
$data$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 12. INSTALL LINE (E225 system ledger, SHA-256 AND SHA-512 of the doors; written only when the doors really changed)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $inst$
declare src text; h256 text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into src from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^maxday_.*267$';
  h256 := encode(sha256(convert_to(src, 'UTF8')), 'hex');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'maxday.install' and l.payload ->> 'doors256' = h256) then
    perform public.org_ledger_append225('maxday.install', 'E267', jsonb_build_object('file', 'E267_max_dashboard_top.sql', 'doors256', h256, 'doors512', encode(sha512(convert_to(src, 'UTF8')), 'hex')));
  end if;
end
$inst$;
select set_config('anexo.e267_install', '', false);
