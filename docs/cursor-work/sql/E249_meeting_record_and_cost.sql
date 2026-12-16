
-- E249 MEETING RECORD (C4) AND COMPANY MEETING COST (C5): EVERY CHANGE OF A MEETING IS ONE LINE ON A SHA-256 AND SHA-512 CHAIN PER COMPANY, CHECKED BY THE
--   DATABASE WHEN IT IS WRITTEN; THE COMPANY COST REPORT READS ONLY ITS OWN COMPANY; BOTH ONLY FOR BUSINESS PREMIUM AND BUSINESS MAX
--   (awam, phase BL-AWAM-TI C series under BL-AWAM-BPS / P10, no new number; 17 Dec 2026; his 01:33 word: the approved calendar table, C4 and C5 for Premium and Max ONLY;
--   his 02:34 words: "C4, (signed record) Meeting record: meeting ki har tabdeeli ki Receipt. Chaar tick: Ed25519, ML-DSA-65, SHA-256 + SHA-512, aur 'Checked on this
--   device'. Check fail ho to koi tick nahi dikhta. C5, (company cost report) Meeting cost: poori company ke ghante, cost, recurring meetings, department ke hisab se
--   table, aur Export CSV. SHURU KERO REAL CODES RULE 52 APPLY KERO GATES KO CHECK LIST DO EK BHI NAHI CHODO"; standing: SQL DUNIYA KI SAB SE ADVANCE, OLD SQL READ KERO).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E249.sql
-- SCHEMA-FIRST: read before writing (live shape of 8 Dec 2026 docs/cursor-work/live-snapshot/sql/schema-public.sql plus the E-files that add columns):
--   public.calendar_events (id, org_id NOT NULL, owner_id, title NOT NULL, starts_at NOT NULL, ends_at, location, all_day, created_at, agenda, organiser, thread_id,
--   thread_subject, kind, status, outcome, created_by, updated_at, sequence, cancelled_at, tz; E56 adds rrule, exdates, series_id, recurrence_id, tz_offset_min; E58
--   calendar_key, remind_min; E80 dav_rev, dav_updated_at); public.calendar_attendees (id, event_id NOT NULL, address NOT NULL, display_name, timezone, hourly_rate numeric,
--   response needs_action|accepted|tentative|declined, org_id, rsvp_token, role required|optional, rsvp_at, rsvp_comment, invite_status, invite_sent_at, invite_error);
--   public.org_members (org_id, user_id, role org_role, email, status); public.org_departments (id, org_id (E224 aligned it from organisation_id), name, ...); public.org_department_members
--   (department_id, user_id); public.analytics_rates (user_id, scope self|team|external, hourly_rate numeric(10,2), currency); E238 package_seat_plan238(org) = the package
--   the account holder of a company really bought. Every read here goes through to_jsonb(row) so a column that a live database does not carry is simply absent.
-- WHAT IS NEW: (1) calendar_record249 = ONE append-only ledger with a separate SHA-256 AND SHA-512 chain PER COMPANY: every created, changed, cancelled, restored or
--   deleted meeting and every change of its guests is one line; the line holds only HASHES of the meeting (never its title, agenda or a guest address), the names of the
--   fields that changed and who changed it (as a SHA-256); the database itself checks order, the link to the line before and both hashes when a line is written, so even
--   the service role can not write a broken line; no line is ever changed, removed or truncated. (2) Only a company on Business Premium or Business Max gets lines
--   (strict tier isolation, his 00:38 word): another company's calendar writes nothing here. (3) A change that could not be recorded is written to calendar_record_gap249
--   (never a silent hole). (4) The doors: the record of one meeting (the viewer must see the meeting), the whole-company chain check (owner or admin), and the cost rows
--   of the company (owner or admin) that the Rust engine turns into the C5 report (it expands repeating meetings with the calendar's own rule reader). (5) census, audit,
--   DDL guard, rolled-back selftest with refusals, install line with SHA-256 AND SHA-512.
--   (6) THE TREE: the exact RFC 9162 Merkle tree over a company's lines (leaf 0x00, node 0x01, split at the largest power of two), an inclusion proof for every line
--   and a consistency proof between any two sizes, both with their step-for-step verifiers; calendar_record_heads249 = the heads the Rust engine signs with Ed25519
--   AND ML-DSA-65 (append-only, heads only grow, size, root and SHA-512 recomputed by the database, both signatures in shape, stored only through the door). So a device
--   can check by itself: the line hashes (SHA-256 and SHA-512), that the line is inside the signed tree, both signatures of the head, and that nothing it saw before
--   was removed or rewritten.
-- ADVANCE-RESEARCH: [BL-AWAM-TI C4 C5] no new web search: the pattern is the repo's own proven one: E243 (one chain per company, checked by the database when written,
--   SHA-256 AND SHA-512, verify and head functions), E225 (the system ledger), E239 (a receipt signed by the Rust engine with Ed25519 AND ML-DSA-65 that anyone holding the
--   public answer keys can check), RFC 9162 tree heads of E224. The receipt is signed by the Rust engine (calrec_glue.rs, ansign sign_statement) and checked in the
--   browser by the Rust WebAssembly kernel (answer@1) together with SHA-256 and SHA-512 recomputed on the device. NOT APPLIED, TOLD: witness cosignatures of these heads (the E225 witnesses
--   cosign the org chain; these heads are signed by the engine and can join the witnesses later); proofs are built for at most 50,000 lines per company; the hourly rate of a
--   person is whatever the company saved (attendee row, then the person's own rate, then the organiser's guest rate); a meeting without any rate is counted as unpriced,
--   never given a made-up price.
-- RULE 52: S = every receipt is signed by the Rust engine with Ed25519 AND ML-DSA-65 and checked by the Rust WASM kernel in the browser, the doors are signed answers
--   (calendar. area: both signatures, HMAC-SHA256 and the SHA-256 + SHA-512 seal); every line is SHA-256 AND SHA-512 chained per company and checked by the database when
--   written; the install line on the E225 ledger carries both hashes; M = not applicable; L = walls ENABLE ALWAYS (session_replication_role replica does not bypass them),
--   forced RLS with RESTRICTIVE deny for client roles, advisory lock per company, gap table, drift census, self-audit, DDL guard, rolled-back selftest with refusals.
-- E-SERIES-READ: E243 (org_domain_events243: one chain per company, the guard trigger that checks order, link and both hashes, verify and head; taken: the same chain
--   shape for meetings), E225 (org_ledger_append225, org_system_ledger225; taken: the install line), E238 (package_seat_plan238; taken: the package of a company, so only
--   Premium and Max companies get lines), E248 (the latest calendar file: one rule per package, audit, guard with an install switch, selftest with own SQLSTATE; taken as
--   the file pattern), E31 and E56 (calendar_events and calendar_attendees columns, the repeat rule on the master row; taken: the watched fields and the master rows the
--   cost report reads), E89 (analytics_rates self and team; taken: the hourly rates of the report), E239 (the signed receipt pattern; taken for the C4 receipt),
--   E224 (forced RLS + RESTRICTIVE deny + ENABLE ALWAYS walls; taken for the new tables).

set search_path = public, extensions, pg_temp;
select set_config('anexo.e249_install', 'on', false);

-- 0. what this file needs (stops with one plain line, nothing changed)
do $pre$
begin
  if to_regclass('public.calendar_events') is null or to_regclass('public.calendar_attendees') is null then
    raise exception 'E249: calendar_events or calendar_attendees is missing (E31); nothing was changed';
  end if;
  if to_regclass('public.org_members') is null then raise exception 'E249: org_members is missing; nothing was changed'; end if;
  if to_regprocedure('public.package_seat_plan238(uuid)') is null then raise exception 'E249: E238 is missing (package_seat_plan238); nothing was changed'; end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E249: E225 is missing (org_ledger_append225); nothing was changed'; end if;
end $pre$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE PACKAGE RULE: C4 and C5 only on Business Premium and Business Max (pure, then per company)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.calendar_record_plan_ok249(_plan text)
returns boolean language sql immutable parallel safe set search_path = pg_catalog as $$
  select lower(btrim(coalesce(_plan, ''))) in ('business_premium', 'business_max')
$$;
-- the package of ONE company (E238: the package its account holder really bought, three witnesses, the largest wins). No setting, no flag, no other path can
-- open it: the selftest below makes a real (rolled-back) company whose holder holds Business Max.
create or replace function public.calendar_record_org_ok249(p_org uuid)
returns boolean language plpgsql stable security definer set search_path = public, pg_temp as $$
declare pl text;
begin
  if p_org is null then return false; end if;
  select x.plan into pl from public.package_seat_plan238(p_org) x;
  return public.calendar_record_plan_ok249(pl);
end $$;
revoke all on function public.calendar_record_plan_ok249(text) from public, anon, authenticated;
revoke all on function public.calendar_record_org_ok249(uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE CANONICAL TEXTS (pure): the meeting state that is hashed, and the line text that is chained
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the fields of a meeting that count as a change (housekeeping columns such as updated_at, dav_rev, invite status never make a line)
create or replace function public.calendar_record_fields249()
returns text[] language sql immutable parallel safe set search_path = pg_catalog as $$
  select array['title', 'starts_at', 'ends_at', 'location', 'all_day', 'agenda', 'status', 'cancelled_at', 'rrule', 'exdates', 'tz', 'organiser', 'owner_id', 'kind']
$$;
-- the state of a meeting = its watched fields (from the row as JSON, so a missing column is just absent) plus its guests (address lower-cased, role, answer), sorted;
-- jsonb text is deterministic (keys in a fixed order), so the same meeting always gives the same text
create or replace function public.calendar_record_state249(p_event jsonb, p_guests jsonb)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select jsonb_build_object(
           'event', (select coalesce(jsonb_object_agg(k, p_event -> k), '{}'::jsonb) from unnest(public.calendar_record_fields249()) k where p_event ? k),
           'guests', coalesce(p_guests, '[]'::jsonb))::text
$$;
-- the guests of one meeting as the sorted list the state uses
create or replace function public.calendar_record_guests249(p_event uuid)
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_agg(jsonb_build_array(lower(btrim(a.address)), coalesce(a.role, 'required'), coalesce(a.response, 'needs_action'))
                            order by lower(btrim(a.address)), coalesce(a.role, 'required')), '[]'::jsonb)
    from public.calendar_attendees a where a.event_id = p_event
$$;
-- the text of ONE line (fixed order, one item per line; what the two chains hash after the previous hash)
create or replace function public.calendar_record_text249(p_org uuid, p_seq bigint, p_event uuid, p_kind text, p_actor256 text, p_fields text[],
                                                          p_state256 text, p_state512 text, p_at timestamptz)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select 'anexo-cal-record-v1' || E'\n' || 'org=' || p_org::text || E'\n' || 'seq=' || p_seq::text || E'\n' || 'event=' || p_event::text || E'\n'
      || 'kind=' || p_kind || E'\n' || 'actor=' || p_actor256 || E'\n' || 'fields=' || array_to_string(coalesce(p_fields, '{}'::text[]), ',') || E'\n'
      || 'state256=' || p_state256 || E'\n' || 'state512=' || p_state512 || E'\n'
      || 'at=' || to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')
$$;
revoke all on function public.calendar_record_fields249() from public, anon, authenticated;
revoke all on function public.calendar_record_state249(jsonb, jsonb) from public, anon, authenticated;
revoke all on function public.calendar_record_guests249(uuid) from public, anon, authenticated;
revoke all on function public.calendar_record_text249(uuid, bigint, uuid, text, text, text[], text, text, timestamptz) from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE LEDGER: one chain per company, never changed, never removed
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.calendar_record249 (
  org_id    uuid not null,
  seq       bigint not null check (seq >= 1),
  event_id  uuid not null,
  kind      text not null check (kind in ('created', 'changed', 'cancelled', 'restored', 'deleted', 'guests')),
  actor256  text not null check (actor256 ~ '^[0-9a-f]{64}$'),
  fields    text[] not null default '{}'::text[] check (array_position(fields, null) is null and cardinality(fields) <= 32),
  state256  text not null check (state256 ~ '^[0-9a-f]{64}$'),
  state512  text not null check (state512 ~ '^[0-9a-f]{128}$'),
  at        timestamptz not null,
  prev256   text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256      text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512   text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512      text not null check (h512 ~ '^[0-9a-f]{128}$'),
  primary key (org_id, seq)
);
create index if not exists calendar_record249_event on public.calendar_record249 (event_id, seq);
create index if not exists calendar_record249_org_at on public.calendar_record249 (org_id, at desc);

-- a change that could not be recorded (never a silent hole); append-only, counts only
create table if not exists public.calendar_record_gap249 (
  id       bigint generated always as identity primary key,
  org_id   uuid,
  event_id uuid,
  kind     text not null,
  reason   text not null check (char_length(reason) <= 200),
  at       timestamptz not null default clock_timestamp()
);

alter table public.calendar_record249 enable row level security;
alter table public.calendar_record249 force row level security;
alter table public.calendar_record_gap249 enable row level security;
alter table public.calendar_record_gap249 force row level security;
do $pol$
begin
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.calendar_record249'::regclass and p.polname = 'calendar_record249_deny_client') then
    create policy calendar_record249_deny_client on public.calendar_record249 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.calendar_record249'::regclass and p.polname = 'calendar_record249_service_read') then
    create policy calendar_record249_service_read on public.calendar_record249 for select to service_role using (true);
  end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.calendar_record_gap249'::regclass and p.polname = 'calendar_record_gap249_deny_client') then
    create policy calendar_record_gap249_deny_client on public.calendar_record_gap249 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.calendar_record_gap249'::regclass and p.polname = 'calendar_record_gap249_service_read') then
    create policy calendar_record_gap249_service_read on public.calendar_record_gap249 for select to service_role using (true);
  end if;
end $pol$;
revoke all on public.calendar_record249 from public, anon, authenticated;
revoke all on public.calendar_record_gap249 from public, anon, authenticated;
do $svc$
begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'revoke insert, update, delete, truncate, references, trigger on public.calendar_record249 from service_role';
    execute 'revoke insert, update, delete, truncate, references, trigger on public.calendar_record_gap249 from service_role';
    execute 'grant select on public.calendar_record249 to service_role';
    execute 'grant select on public.calendar_record_gap249 to service_role';
  end if;
end $svc$;

-- THE GUARD: checked by the database when a line is written (order, link, both hashes); a line is never changed or removed; the ledger is never truncated
create or replace function public.calendar_record_guard249() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; t text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E249: the meeting record is never truncated' using errcode = 'P0E49'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E249: a meeting record line is never changed or removed' using errcode = 'P0E49'; end if;
  perform pg_advisory_xact_lock(hashtextextended('calrec249:' || new.org_id::text, 0));
  select e.seq, e.h256, e.h512 into l from public.calendar_record249 e where e.org_id = new.org_id order by e.seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E249: record line out of order for this company' using errcode = 'P0E49'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then
    raise exception 'E249: record line does not follow the line before' using errcode = 'P0E49';
  end if;
  t := public.calendar_record_text249(new.org_id, new.seq, new.event_id, new.kind, new.actor256, new.fields, new.state256, new.state512, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E249: record line hash is wrong (SHA-256 or SHA-512)' using errcode = 'P0E49';
  end if;
  return new;
end $$;
drop trigger if exists calendar_record_guard249 on public.calendar_record249;
create trigger calendar_record_guard249 before insert or update or delete on public.calendar_record249 for each row execute function public.calendar_record_guard249();
drop trigger if exists calendar_record_trunc249 on public.calendar_record249;
create trigger calendar_record_trunc249 before truncate on public.calendar_record249 for each statement execute function public.calendar_record_guard249();
alter table public.calendar_record249 enable always trigger calendar_record_guard249;
alter table public.calendar_record249 enable always trigger calendar_record_trunc249;

create or replace function public.calendar_record_gap_guard249() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  raise exception 'E249: a gap line is never changed, removed or truncated' using errcode = 'P0E49';
end $$;
drop trigger if exists calendar_record_gap_guard249 on public.calendar_record_gap249;
create trigger calendar_record_gap_guard249 before update or delete on public.calendar_record_gap249 for each row execute function public.calendar_record_gap_guard249();
drop trigger if exists calendar_record_gap_trunc249 on public.calendar_record_gap249;
create trigger calendar_record_gap_trunc249 before truncate on public.calendar_record_gap249 for each statement execute function public.calendar_record_gap_guard249();
alter table public.calendar_record_gap249 enable always trigger calendar_record_gap_guard249;
alter table public.calendar_record_gap249 enable always trigger calendar_record_gap_trunc249;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE ONE WRITER (inner; no role may call it from outside) and the watchers on the calendar tables
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- who made the change: the setting anexo.cal_actor (a person's id, when a door names one), else the maker of a new meeting, else "not recorded"; only its SHA-256 is kept
create or replace function public.calendar_record_actor249(p_fallback text)
returns text language plpgsql stable set search_path = pg_catalog as $$
declare a text := nullif(btrim(coalesce(current_setting('anexo.cal_actor', true), '')), '');
begin
  if a is null or a !~ '^[0-9a-f-]{36}$' then a := nullif(btrim(coalesce(p_fallback, '')), ''); end if;
  return encode(sha256(convert_to(coalesce(a, 'not_recorded'), 'UTF8')), 'hex');
end $$;

create or replace function public.calendar_record_write249(p_org uuid, p_event uuid, p_kind text, p_fields text[], p_state text, p_actor_fallback text)
returns bigint language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; v_seq bigint; v_p256 text; v_p512 text; v_at timestamptz := clock_timestamp(); v_a text; v_s256 text; v_s512 text; t text; f text[];
begin
  if p_org is null or p_event is null then return null; end if;
  if not public.calendar_record_org_ok249(p_org) then return null; end if;   -- strict tier isolation: only Premium and Max companies get lines
  select coalesce(array_agg(x order by x), '{}'::text[]) into f from (select distinct x from unnest(coalesce(p_fields, '{}'::text[])) x where x is not null) s;
  v_a := public.calendar_record_actor249(p_actor_fallback);
  v_s256 := encode(sha256(convert_to(coalesce(p_state, ''), 'UTF8')), 'hex');
  v_s512 := encode(sha512(convert_to(coalesce(p_state, ''), 'UTF8')), 'hex');
  perform pg_advisory_xact_lock(hashtextextended('calrec249:' || p_org::text, 0));
  select e.seq, e.h256, e.h512 into l from public.calendar_record249 e where e.org_id = p_org order by e.seq desc limit 1;
  v_seq := coalesce(l.seq, 0) + 1; v_p256 := coalesce(l.h256, repeat('0', 64)); v_p512 := coalesce(l.h512, repeat('0', 128));
  t := public.calendar_record_text249(p_org, v_seq, p_event, p_kind, v_a, f, v_s256, v_s512, v_at);
  insert into public.calendar_record249 (org_id, seq, event_id, kind, actor256, fields, state256, state512, at, prev256, h256, prev512, h512)
    values (p_org, v_seq, p_event, p_kind, v_a, f, v_s256, v_s512, v_at, v_p256,
            encode(sha256(convert_to(v_p256 || E'\n' || t, 'UTF8')), 'hex'), v_p512, encode(sha512(convert_to(v_p512 || E'\n' || t, 'UTF8')), 'hex'));
  return v_seq;
end $$;
revoke all on function public.calendar_record_actor249(text) from public, anon, authenticated;
revoke all on function public.calendar_record_write249(uuid, uuid, text, text[], text, text) from public, anon, authenticated;

-- a gap is written in its own small block: a fault here may never stop a calendar change
create or replace function public.calendar_record_gap_note249(p_org uuid, p_event uuid, p_kind text, p_reason text)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
begin
  insert into public.calendar_record_gap249 (org_id, event_id, kind, reason) values (p_org, p_event, left(coalesce(p_kind, '?'), 20), left(coalesce(p_reason, '?'), 200));
exception when others then
  raise warning 'E249: a meeting change could not be recorded and its gap line could not be written either (%)', left(sqlerrm, 120);
end $$;
revoke all on function public.calendar_record_gap_note249(uuid, uuid, text, text) from public, anon, authenticated;

-- the changed watched fields between two rows as JSON
create or replace function public.calendar_record_diff249(p_old jsonb, p_new jsonb)
returns text[] language sql immutable parallel safe set search_path = pg_catalog as $$
  select coalesce(array_agg(k order by k), '{}'::text[]) from unnest(public.calendar_record_fields249()) k
   where (coalesce(p_old, '{}'::jsonb) -> k) is distinct from (coalesce(p_new, '{}'::jsonb) -> k)
$$;
revoke all on function public.calendar_record_diff249(jsonb, jsonb) from public, anon, authenticated;

-- WATCHER on calendar_events (AFTER, never blocks the calendar: any fault becomes a gap line)
create or replace function public.calendar_record_event_watch249() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare o jsonb; n jsonb; f text[]; k text; ev uuid; og uuid;
begin
  o := case when tg_op in ('UPDATE', 'DELETE') then to_jsonb(old) else null end;
  n := case when tg_op in ('INSERT', 'UPDATE') then to_jsonb(new) else null end;
  ev := coalesce((n ->> 'id')::uuid, (o ->> 'id')::uuid);
  og := coalesce((n ->> 'org_id')::uuid, (o ->> 'org_id')::uuid);
  begin
    if not public.calendar_record_org_ok249(og) then return null; end if;
    if tg_op = 'INSERT' then
      k := 'created'; f := array(select x from unnest(public.calendar_record_fields249()) x where n ? x and n -> x <> 'null'::jsonb order by x);
      perform public.calendar_record_write249(og, ev, k, f, public.calendar_record_state249(n, public.calendar_record_guests249(ev)), coalesce(n ->> 'created_by', n ->> 'owner_id'));
    elsif tg_op = 'UPDATE' then
      f := public.calendar_record_diff249(o, n);
      if cardinality(f) = 0 then return null; end if;   -- housekeeping only (updated_at, dav_rev, invite status): no line
      k := case when (o ->> 'cancelled_at') is null and (n ->> 'cancelled_at') is not null then 'cancelled'
                when (o ->> 'cancelled_at') is not null and (n ->> 'cancelled_at') is null then 'restored'
                else 'changed' end;
      perform public.calendar_record_write249(og, ev, k, f, public.calendar_record_state249(n, public.calendar_record_guests249(ev)), null);
    else
      perform public.calendar_record_write249(og, ev, 'deleted', '{}'::text[], public.calendar_record_state249(o, '[]'::jsonb), null);
    end if;
  exception when others then
    perform public.calendar_record_gap_note249(og, ev, lower(tg_op), left(sqlstate || ' ' || sqlerrm, 200));
  end;
  return null;
end $$;
drop trigger if exists calendar_record_event_watch249 on public.calendar_events;
create trigger calendar_record_event_watch249 after insert or update or delete on public.calendar_events for each row execute function public.calendar_record_event_watch249();
alter table public.calendar_events enable always trigger calendar_record_event_watch249;

-- WATCHER on calendar_attendees: a guest added, removed, or a role or answer changed (an address typo fix counts too); never blocks
create or replace function public.calendar_record_guest_watch249() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare ev uuid; og uuid; e jsonb;
begin
  if tg_op = 'UPDATE' and lower(btrim(old.address)) = lower(btrim(new.address)) and coalesce(old.role, '') = coalesce(new.role, '')
     and coalesce(old.response, '') = coalesce(new.response, '') and old.event_id = new.event_id then
    return null;   -- invite status, token or comment only: no line
  end if;
  ev := case when tg_op = 'DELETE' then old.event_id else new.event_id end;
  begin
    select to_jsonb(c) into e from public.calendar_events c where c.id = ev;
    if e is null then return null; end if;   -- the meeting itself is being removed: its own line says deleted
    og := (e ->> 'org_id')::uuid;
    if not public.calendar_record_org_ok249(og) then return null; end if;
    perform public.calendar_record_write249(og, ev, 'guests', array['guests'], public.calendar_record_state249(e, public.calendar_record_guests249(ev)), null);
  exception when others then
    perform public.calendar_record_gap_note249(og, ev, 'guests', left(sqlstate || ' ' || sqlerrm, 200));
  end;
  return null;
end $$;
drop trigger if exists calendar_record_guest_watch249 on public.calendar_attendees;
create trigger calendar_record_guest_watch249 after insert or update or delete on public.calendar_attendees for each row execute function public.calendar_record_guest_watch249();
alter table public.calendar_attendees enable always trigger calendar_record_guest_watch249;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. WHO MAY LOOK (pure helpers over the company's own tables)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the role of a person in a company as text (org_role enum or text), null when he is not an active member
create or replace function public.calendar_record_role249(p_org uuid, p_user uuid)
returns text language sql stable security definer set search_path = public, pg_temp as $$
  select lower(m.role::text) from public.org_members m
   where m.org_id = p_org and m.user_id = p_user and coalesce(lower(m.status::text), 'active') not in ('removed', 'revoked', 'suspended', 'left', 'deleted')
   order by m.created_at limit 1
$$;
-- may this person see this meeting: its owner or maker, one of its guests, or an owner or admin of the company
create or replace function public.calendar_record_can_see249(p_org uuid, p_user uuid, p_event uuid)
returns boolean language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r text := public.calendar_record_role249(p_org, p_user); e jsonb; mail text;
begin
  if r is null then return false; end if;
  if r in ('owner', 'admin') then return true; end if;
  select to_jsonb(c) into e from public.calendar_events c where c.id = p_event and c.org_id = p_org;
  if e is null then return false; end if;
  if (e ->> 'owner_id') = p_user::text or (e ->> 'created_by') = p_user::text then return true; end if;
  select lower(btrim(m.email)) into mail from public.org_members m where m.org_id = p_org and m.user_id = p_user and m.email is not null limit 1;
  return mail is not null and exists (select 1 from public.calendar_attendees a where a.event_id = p_event and lower(btrim(a.address)) = mail);
end $$;
revoke all on function public.calendar_record_role249(uuid, uuid) from public, anon, authenticated;
revoke all on function public.calendar_record_can_see249(uuid, uuid, uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE DOORS (service role only; refusals are answers, never errors)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- C4: the record of ONE meeting, oldest first, with what the Rust engine signs and the browser checks
create or replace function public.calendar_record_list249(p_org uuid, p_viewer uuid, p_event uuid, p_limit integer default 200)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare lim integer := least(greatest(coalesce(p_limit, 200), 1), 500); lines jsonb;
begin
  if p_org is null or p_viewer is null or p_event is null then return jsonb_build_object('ok', false, 'error', 'bad_input'); end if;
  if not public.calendar_record_org_ok249(p_org) then return jsonb_build_object('ok', false, 'error', 'not_in_plan'); end if;
  if public.calendar_record_role249(p_org, p_viewer) is null then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  if not public.calendar_record_can_see249(p_org, p_viewer, p_event)
     and not (exists (select 1 from public.calendar_record249 r where r.org_id = p_org and r.event_id = p_event and r.kind = 'deleted')
              and public.calendar_record_role249(p_org, p_viewer) in ('owner', 'admin')) then
    return jsonb_build_object('ok', false, 'error', 'forbidden');
  end if;
  select coalesce(jsonb_agg(x.j order by x.seq), '[]'::jsonb) into lines from (
    select r.seq, jsonb_build_object('seq', r.seq, 'kind', r.kind, 'fields', to_jsonb(r.fields),
             'at', to_char(r.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
             'text', public.calendar_record_text249(r.org_id, r.seq, r.event_id, r.kind, r.actor256, r.fields, r.state256, r.state512, r.at),
             'prev256', r.prev256, 'h256', r.h256, 'prev512', r.prev512, 'h512', r.h512) as j
      from public.calendar_record249 r where r.org_id = p_org and r.event_id = p_event order by r.seq desc limit lim) x;
  return jsonb_build_object('ok', true, 'event', p_event, 'lines', lines,
                            'gaps', (select count(*) from public.calendar_record_gap249 g where g.org_id = p_org and g.event_id = p_event));
end $$;

-- C4: the whole chain of the company, walked from its first line (owner or admin)
create or replace function public.calendar_record_verify249(p_org uuid, p_viewer uuid default null)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r record; v_seq bigint := 0; v_h256 text := repeat('0', 64); v_h512 text := repeat('0', 128); t text; n bigint := 0;
begin
  if p_org is null then return jsonb_build_object('ok', false, 'error', 'bad_input'); end if;
  if p_viewer is not null then
    if not public.calendar_record_org_ok249(p_org) then return jsonb_build_object('ok', false, 'error', 'not_in_plan'); end if;
    if coalesce(public.calendar_record_role249(p_org, p_viewer), '') not in ('owner', 'admin') then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  end if;
  for r in select * from public.calendar_record249 e where e.org_id = p_org order by e.seq loop
    t := public.calendar_record_text249(r.org_id, r.seq, r.event_id, r.kind, r.actor256, r.fields, r.state256, r.state512, r.at);
    if r.seq <> v_seq + 1 then return jsonb_build_object('ok', false, 'error', 'gap_or_reorder', 'seq', r.seq, 'lines', n); end if;
    if r.prev256 <> v_h256 or r.h256 <> encode(sha256(convert_to(r.prev256 || E'\n' || t, 'UTF8')), 'hex') then
      return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'seq', r.seq, 'lines', n);
    end if;
    if r.prev512 <> v_h512 or r.h512 <> encode(sha512(convert_to(r.prev512 || E'\n' || t, 'UTF8')), 'hex') then
      return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'seq', r.seq, 'lines', n);
    end if;
    v_seq := r.seq; v_h256 := r.h256; v_h512 := r.h512; n := n + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'head256', v_h256, 'head512', v_h512,
                            'gaps', (select count(*) from public.calendar_record_gap249 g where g.org_id = p_org));
end $$;

-- the head of ONE company's chain (for a signed head later; Ed25519 AND ML-DSA-65 by the Rust signer)
create or replace function public.calendar_record_head249(p_org uuid)
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select jsonb_build_object('seq', e.seq, 'h256', e.h256, 'h512', e.h512) from public.calendar_record249 e where e.org_id = p_org order by e.seq desc limit 1),
                  jsonb_build_object('seq', 0, 'h256', repeat('0', 64), 'h512', repeat('0', 128)))
$$;

-- C5: the cost rows of the company (owner or admin only). The Rust engine expands repeating meetings with the calendar's own rule reader and adds them up;
--     nothing of another company is ever read; a range is at most 366 days; at most 5000 meetings are sent (the answer says so when the range holds more)
create or replace function public.calendar_cost_rows249(p_org uuid, p_viewer uuid, p_from timestamptz, p_to timestamptz)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare rows jsonb; total bigint; has_dept boolean := to_regclass('public.org_departments') is not null and to_regclass('public.org_department_members') is not null;
        has_rates boolean := to_regclass('public.analytics_rates') is not null;
begin
  if p_org is null or p_viewer is null or p_from is null or p_to is null then return jsonb_build_object('ok', false, 'error', 'bad_input'); end if;
  if p_to <= p_from then return jsonb_build_object('ok', false, 'error', 'bad_range'); end if;
  if p_to - p_from > interval '366 days' then return jsonb_build_object('ok', false, 'error', 'range_too_wide'); end if;
  if not public.calendar_record_org_ok249(p_org) then return jsonb_build_object('ok', false, 'error', 'not_in_plan'); end if;
  if coalesce(public.calendar_record_role249(p_org, p_viewer), '') not in ('owner', 'admin') then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;

  select count(*) into total from public.calendar_events c
   where c.org_id = p_org and c.cancelled_at is null and coalesce((to_jsonb(c) ->> 'all_day')::boolean, false) = false and c.ends_at is not null and c.ends_at > c.starts_at
     and ((nullif(to_jsonb(c) ->> 'rrule', '') is null and c.starts_at < p_to and c.ends_at > p_from) or (nullif(to_jsonb(c) ->> 'rrule', '') is not null and c.starts_at < p_to));

  with e249_ev as (
    select to_jsonb(c) as j, c.id, coalesce(nullif(to_jsonb(c) ->> 'owner_id', '')::uuid, nullif(to_jsonb(c) ->> 'created_by', '')::uuid) as owner, c.starts_at as starts
      from public.calendar_events c
     where c.org_id = p_org and c.cancelled_at is null and coalesce((to_jsonb(c) ->> 'all_day')::boolean, false) = false and c.ends_at is not null
       and c.ends_at > c.starts_at
       and ((nullif(to_jsonb(c) ->> 'rrule', '') is null and c.starts_at < p_to and c.ends_at > p_from)
            or (nullif(to_jsonb(c) ->> 'rrule', '') is not null and c.starts_at < p_to))
     order by c.starts_at limit 5000)
  select coalesce(jsonb_agg(x.j order by x.starts), '[]'::jsonb) into rows from (
    select ev.starts, jsonb_build_object(
             'id', ev.id,
             'starts_at', ev.j ->> 'starts_at', 'ends_at', ev.j ->> 'ends_at',
             'rrule', nullif(ev.j ->> 'rrule', ''), 'exdates', coalesce(ev.j -> 'exdates', '[]'::jsonb),
             'tz', ev.j ->> 'tz', 'tz_offset_min', ev.j -> 'tz_offset_min',
             'guest_rate', case when has_rates and ev.owner is not null then
                 (select ar.hourly_rate from public.analytics_rates ar where ar.user_id = ev.owner and ar.scope = 'team' limit 1) end,
             'people', (
               select coalesce(jsonb_agg(jsonb_build_object(
                        'rate', p.rate, 'source', p.source, 'dept', p.dept, 'owner', p.is_owner) order by p.k), '[]'::jsonb)
                 from (
                   select lower(btrim(a.address)) as k,
                          coalesce(nullif(a.hourly_rate, 0),
                                   case when has_rates and m.user_id is not null then
                                     (select ar.hourly_rate from public.analytics_rates ar where ar.user_id = m.user_id and ar.scope = 'self' and ar.hourly_rate > 0 limit 1) end) as rate,
                          case when coalesce(a.hourly_rate, 0) > 0 then 'meeting' when m.user_id is not null then 'person' else 'guest' end as source,
                          (m.user_id is not null and m.user_id = ev.owner) as is_owner,
                          case when has_dept and m.user_id is not null then
                            (select d.name from public.org_department_members dm join public.org_departments d on d.id = dm.department_id
                              where dm.user_id = m.user_id and d.org_id = p_org order by d.name limit 1) end as dept
                     from public.calendar_attendees a
                     left join lateral (select om.user_id from public.org_members om where om.org_id = p_org and lower(btrim(om.email)) = lower(btrim(a.address)) limit 1) m on true
                    where a.event_id = ev.id and coalesce(a.response, 'needs_action') <> 'declined'
                      and lower(btrim(a.address)) not like '%@rooms.anexomail.com'
                 ) p),
             'owner_dept', case when has_dept and ev.owner is not null then
                 (select d.name from public.org_department_members dm join public.org_departments d on d.id = dm.department_id
                   where dm.user_id = ev.owner and d.org_id = p_org order by d.name limit 1) end,
             'owner_rate', case when has_rates and ev.owner is not null then
                 (select ar.hourly_rate from public.analytics_rates ar where ar.user_id = ev.owner and ar.scope = 'self' and ar.hourly_rate > 0 limit 1) end
           ) as j
      from e249_ev ev order by ev.starts limit 5000) x;

  return jsonb_build_object('ok', true, 'currency', 'GBP', 'from', p_from, 'to', p_to, 'events', rows, 'truncated', total > 5000, 'total', total);
end $$;

do $grants$
begin
  revoke all on function public.calendar_record_list249(uuid, uuid, uuid, integer) from public, anon, authenticated;
  revoke all on function public.calendar_record_verify249(uuid, uuid) from public, anon, authenticated;
  revoke all on function public.calendar_record_head249(uuid) from public, anon, authenticated;
  revoke all on function public.calendar_cost_rows249(uuid, uuid, timestamptz, timestamptz) from public, anon, authenticated;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'grant execute on function public.calendar_record_list249(uuid, uuid, uuid, integer) to service_role';
    execute 'grant execute on function public.calendar_record_verify249(uuid, uuid) to service_role';
    execute 'grant execute on function public.calendar_record_head249(uuid) to service_role';
    execute 'grant execute on function public.calendar_cost_rows249(uuid, uuid, timestamptz, timestamptz) to service_role';
  end if;
end $grants$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6b. THE MERKLE TREE (RFC 9162, exact) OVER A COMPANY'S LINES, ITS SIGNED HEADS, AND THE TWO PROOFS A DEVICE CAN CHECK BY ITSELF
--     inclusion  = this line is inside the tree whose root the engine signed (Ed25519 AND ML-DSA-65)
--     consistency = the tree this device saw last time is a prefix of today's tree (nothing was removed or rewritten since)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- MTH over a list of 64-hex line hashes: leaf = sha256(0x00 || hash), node = sha256(0x01 || left || right), split at the largest power of two below n
create or replace function public.calendar_record_mth249(p_leaves text[]) returns text
language plpgsql immutable set search_path = pg_catalog, public as $$
declare n int := coalesce(array_length(p_leaves, 1), 0); k int := 1;
begin
  if n = 0 then return encode(sha256(''::bytea), 'hex'); end if;
  if n = 1 then return encode(sha256(decode('00', 'hex') || decode(p_leaves[1], 'hex')), 'hex'); end if;
  while k * 2 < n loop k := k * 2; end loop;
  return encode(sha256(decode('01', 'hex') || decode(public.calendar_record_mth249(p_leaves[1:k]), 'hex') || decode(public.calendar_record_mth249(p_leaves[k + 1:n]), 'hex')), 'hex');
end $$;
-- PATH(m, D[n]) (RFC 9162 2.1.3.1); m is 0-based
create or replace function public.calendar_record_path249(p_leaves text[], p_m integer) returns text[]
language plpgsql immutable set search_path = pg_catalog, public as $$
declare n int := coalesce(array_length(p_leaves, 1), 0); k int := 1;
begin
  if n <= 1 then return '{}'::text[]; end if;
  while k * 2 < n loop k := k * 2; end loop;
  if p_m < k then return public.calendar_record_path249(p_leaves[1:k], p_m) || public.calendar_record_mth249(p_leaves[k + 1:n]); end if;
  return public.calendar_record_path249(p_leaves[k + 1:n], p_m - k) || public.calendar_record_mth249(p_leaves[1:k]);
end $$;
-- RFC 9162 2.1.3.2, step for step; the input is the LINE hash (the leaf hash is worked out here). Any malformed input = false, never an error
create or replace function public.calendar_record_incl_ok249(p_leaf text, p_index integer, p_size integer, p_root text, p_path text[]) returns boolean
language plpgsql immutable set search_path = pg_catalog as $$
declare fn bigint; sn bigint; r bytea; el text;
begin
  if p_index is null or p_size is null or p_index < 0 or p_index >= p_size then return false; end if;
  fn := p_index; sn := p_size - 1;
  r := sha256(decode('00', 'hex') || decode(p_leaf, 'hex'));
  foreach el in array coalesce(p_path, '{}'::text[]) loop
    if sn = 0 then return false; end if;
    if (fn & 1) = 1 or fn = sn then
      r := sha256(decode('01', 'hex') || decode(el, 'hex') || r);
      if (fn & 1) = 0 then
        while (fn & 1) = 0 and fn <> 0 loop fn := fn >> 1; sn := sn >> 1; end loop;
      end if;
    else
      r := sha256(decode('01', 'hex') || r || decode(el, 'hex'));
    end if;
    fn := fn >> 1; sn := sn >> 1;
  end loop;
  return sn = 0 and encode(r, 'hex') = lower(p_root);
exception when others then
  return false;
end $$;
-- SUBPROOF(m, D[n], b) (RFC 9162 2.1.4.1)
create or replace function public.calendar_record_cons249(p_leaves text[], p_m integer, p_b boolean) returns text[]
language plpgsql immutable set search_path = pg_catalog, public as $$
declare n int := coalesce(array_length(p_leaves, 1), 0); k int := 1;
begin
  if p_m = n then
    if p_b then return '{}'::text[]; end if;
    return array[public.calendar_record_mth249(p_leaves)];
  end if;
  while k * 2 < n loop k := k * 2; end loop;
  if p_m <= k then return public.calendar_record_cons249(p_leaves[1:k], p_m, p_b) || public.calendar_record_mth249(p_leaves[k + 1:n]); end if;
  return public.calendar_record_cons249(p_leaves[k + 1:n], p_m - k, false) || public.calendar_record_mth249(p_leaves[1:k]);
end $$;
-- RFC 9162 2.1.4.2, step for step
create or replace function public.calendar_record_cons_ok249(p_first integer, p_second integer, p_first_root text, p_second_root text, p_path text[]) returns boolean
language plpgsql immutable set search_path = pg_catalog as $$
declare path text[]; fn bigint; sn bigint; fr bytea; sr bytea; c text; i integer;
begin
  if p_first is null or p_second is null or p_first <= 0 or p_first >= p_second then return false; end if;
  path := coalesce(p_path, '{}'::text[]);
  if coalesce(array_length(path, 1), 0) = 0 then return false; end if;
  if (p_first & (p_first - 1)) = 0 then path := array[lower(p_first_root)] || path; end if;
  fn := p_first - 1; sn := p_second - 1;
  while (fn & 1) = 1 loop fn := fn >> 1; sn := sn >> 1; end loop;
  fr := decode(path[1], 'hex'); sr := decode(path[1], 'hex');
  for i in 2 .. array_length(path, 1) loop
    c := path[i];
    if sn = 0 then return false; end if;
    if (fn & 1) = 1 or fn = sn then
      fr := sha256(decode('01', 'hex') || decode(c, 'hex') || fr);
      sr := sha256(decode('01', 'hex') || decode(c, 'hex') || sr);
      if (fn & 1) = 0 then
        while (fn & 1) = 0 and fn <> 0 loop fn := fn >> 1; sn := sn >> 1; end loop;
      end if;
    else
      sr := sha256(decode('01', 'hex') || sr || decode(c, 'hex'));
    end if;
    fn := fn >> 1; sn := sn >> 1;
  end loop;
  return encode(fr, 'hex') = lower(p_first_root) and encode(sr, 'hex') = lower(p_second_root) and sn = 0;
exception when others then
  return false;
end $$;
revoke all on function public.calendar_record_mth249(text[]) from public, anon, authenticated;
revoke all on function public.calendar_record_path249(text[], integer) from public, anon, authenticated;
revoke all on function public.calendar_record_incl_ok249(text, integer, integer, text, text[]) from public, anon, authenticated;
revoke all on function public.calendar_record_cons249(text[], integer, boolean) from public, anon, authenticated;
revoke all on function public.calendar_record_cons_ok249(integer, integer, text, text, text[]) from public, anon, authenticated;

-- the leaves of ONE company (its line hashes in order) and its root at a size
create or replace function public.calendar_record_leaves249(p_org uuid, p_size bigint default null) returns text[]
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select array_agg(e.h256 order by e.seq) from public.calendar_record249 e where e.org_id = p_org and (p_size is null or e.seq <= p_size)), '{}'::text[])
$$;
create or replace function public.calendar_record_root249(p_org uuid, p_size bigint default null) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select public.calendar_record_mth249(public.calendar_record_leaves249(p_org, p_size))
$$;
revoke all on function public.calendar_record_leaves249(uuid, bigint) from public, anon, authenticated;
revoke all on function public.calendar_record_root249(uuid, bigint) from public, anon, authenticated;

-- the shape of a statement header of the engine: v1.<key id 16 hex>.<unix time>.<Ed25519 signature, base64url>.<ML-DSA-65 signature, base64url>; BOTH must be there
create or replace function public.calendar_record_sig_shape249(p_sig text) returns boolean
language sql immutable set search_path = pg_catalog as $$
  select coalesce(p_sig ~ '^v1\.[0-9a-f]{16}\.[0-9]{9,12}\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$'
              and length(split_part(p_sig, '.', 4)) between 80 and 100 and length(split_part(p_sig, '.', 5)) between 4000 and 4500, false)
$$;
revoke all on function public.calendar_record_sig_shape249(text) from public, anon, authenticated;

-- the signed heads of a company: append-only, heads only grow, size / root / SHA-512 must be the real ones, both signatures in shape, stored only through the door
create table if not exists public.calendar_record_heads249 (
  org_id     uuid not null,
  tree_size  bigint not null check (tree_size >= 1),
  root       text not null check (root ~ '^[0-9a-f]{64}$'),
  last512    text not null check (last512 ~ '^[0-9a-f]{128}$'),
  sig        text not null check (public.calendar_record_sig_shape249(sig)),
  at         timestamptz not null default clock_timestamp(),
  primary key (org_id, tree_size)
);
alter table public.calendar_record_heads249 enable row level security;
alter table public.calendar_record_heads249 force row level security;
do $hpol$
begin
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.calendar_record_heads249'::regclass and p.polname = 'calendar_record_heads249_deny_client') then
    create policy calendar_record_heads249_deny_client on public.calendar_record_heads249 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.calendar_record_heads249'::regclass and p.polname = 'calendar_record_heads249_service_read') then
    create policy calendar_record_heads249_service_read on public.calendar_record_heads249 for select to service_role using (true);
  end if;
  revoke all on public.calendar_record_heads249 from public, anon, authenticated;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'revoke insert, update, delete, truncate, references, trigger on public.calendar_record_heads249 from service_role';
    execute 'grant select on public.calendar_record_heads249 to service_role';
  end if;
end $hpol$;

create or replace function public.calendar_record_heads_guard249() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E249: the signed heads are never truncated' using errcode = 'P0E49'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E249: a signed head is never changed or removed' using errcode = 'P0E49'; end if;
  if coalesce(current_setting('anexo.e249_door', true), '') <> 'head' then raise exception 'E249: a signed head is stored only through calendar_record_head_store249' using errcode = 'P0E49'; end if;
  return new;
end $$;
drop trigger if exists calendar_record_heads_guard249 on public.calendar_record_heads249;
create trigger calendar_record_heads_guard249 before insert or update or delete on public.calendar_record_heads249 for each row execute function public.calendar_record_heads_guard249();
drop trigger if exists calendar_record_heads_trunc249 on public.calendar_record_heads249;
create trigger calendar_record_heads_trunc249 before truncate on public.calendar_record_heads249 for each statement execute function public.calendar_record_heads_guard249();
alter table public.calendar_record_heads249 enable always trigger calendar_record_heads_guard249;
alter table public.calendar_record_heads249 enable always trigger calendar_record_heads_trunc249;

-- the text the engine signs for a head (the same text in Rust: calrec_core head_text)
create or replace function public.calendar_record_head_text249(p_org uuid, p_size bigint, p_root text, p_last512 text) returns text
language sql immutable set search_path = pg_catalog as $$
  select concat_ws(E'\n', 'anexo-cal-head-v1', p_org::text, p_size::text, p_root, p_last512)
$$;
revoke all on function public.calendar_record_head_text249(uuid, bigint, text, text) from public, anon, authenticated;

-- what the engine must sign now: size, root, last SHA-512, the text, and the head already stored for that size (so nothing is signed twice)
create or replace function public.calendar_record_head_now249(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare sz bigint; rt text; l512 text; h record;
begin
  select e.seq, e.h512 into sz, l512 from public.calendar_record249 e where e.org_id = p_org order by e.seq desc limit 1;
  if sz is null then return jsonb_build_object('ok', true, 'tree_size', 0); end if;
  if sz > 50000 then return jsonb_build_object('ok', false, 'error', 'too_large'); end if;
  rt := public.calendar_record_root249(p_org, sz);
  select x.sig, x.at into h from public.calendar_record_heads249 x where x.org_id = p_org and x.tree_size = sz;
  return jsonb_build_object('ok', true, 'tree_size', sz, 'root', rt, 'last512', l512, 'text', public.calendar_record_head_text249(p_org, sz, rt, l512),
                            'sig', h.sig, 'signed_at', case when h.at is null then null else to_char(h.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"') end);
end $$;

-- store a head the engine signed (service role only): size, root and SHA-512 must be the real ones; heads only grow
create or replace function public.calendar_record_head_store249(p_org uuid, p_size bigint, p_root text, p_last512 text, p_sig text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare real512 text; top bigint;
begin
  if p_org is null or p_size is null or p_size < 1 then return jsonb_build_object('ok', false, 'error', 'bad_head'); end if;
  if not public.calendar_record_sig_shape249(p_sig) then return jsonb_build_object('ok', false, 'error', 'bad_signature_shape'); end if;
  if not public.calendar_record_org_ok249(p_org) then return jsonb_build_object('ok', false, 'error', 'not_in_plan'); end if;
  perform pg_advisory_xact_lock(hashtextextended('calrec249:' || p_org::text, 0));
  select e.h512 into real512 from public.calendar_record249 e where e.org_id = p_org and e.seq = p_size;
  if real512 is null then return jsonb_build_object('ok', false, 'error', 'size_not_real'); end if;
  if p_root is distinct from public.calendar_record_root249(p_org, p_size) then return jsonb_build_object('ok', false, 'error', 'root_differs'); end if;
  if p_last512 is distinct from real512 then return jsonb_build_object('ok', false, 'error', 'sha512_differs'); end if;
  select max(h.tree_size) into top from public.calendar_record_heads249 h where h.org_id = p_org;
  if top is not null and p_size < top then return jsonb_build_object('ok', false, 'error', 'head_goes_back'); end if;
  if top is not null and p_size = top then return jsonb_build_object('ok', true, 'unchanged', true); end if;
  perform set_config('anexo.e249_door', 'head', true);
  insert into public.calendar_record_heads249 (org_id, tree_size, root, last512, sig) values (p_org, p_size, p_root, p_last512, p_sig);
  perform set_config('anexo.e249_door', '', true);
  return jsonb_build_object('ok', true, 'tree_size', p_size, 'root', p_root);
end $$;

-- heads that no longer fit the chain (the chain was rebuilt under them): must be EMPTY
create or replace function public.calendar_record_heads_drift249() returns table (org_id uuid, tree_size bigint, problem text)
language sql stable security definer set search_path = public, pg_temp as $$
  select h.org_id, h.tree_size, case when public.calendar_record_root249(h.org_id, h.tree_size) is distinct from h.root then 'root_differs' else 'sha512_differs' end
    from public.calendar_record_heads249 h
   where public.calendar_record_root249(h.org_id, h.tree_size) is distinct from h.root
      or h.last512 is distinct from (select e.h512 from public.calendar_record249 e where e.org_id = h.org_id and e.seq = h.tree_size)
$$;

-- C4: the proof that ONE line is inside the company tree (the viewer must see the meeting); it verifies itself before it is handed over
create or replace function public.calendar_record_proof249(p_org uuid, p_viewer uuid, p_seq bigint) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare ln record; leaves text[]; sz integer; path text[]; rt text;
begin
  if p_org is null or p_viewer is null or p_seq is null or p_seq < 1 then return jsonb_build_object('ok', false, 'error', 'bad_input'); end if;
  if not public.calendar_record_org_ok249(p_org) then return jsonb_build_object('ok', false, 'error', 'not_in_plan'); end if;
  select * into ln from public.calendar_record249 e where e.org_id = p_org and e.seq = p_seq;
  if ln.seq is null then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;   -- the same answer for a missing and a foreign line
  if not public.calendar_record_can_see249(p_org, p_viewer, ln.event_id)
     and coalesce(public.calendar_record_role249(p_org, p_viewer), '') not in ('owner', 'admin') then
    return jsonb_build_object('ok', false, 'error', 'forbidden');
  end if;
  leaves := public.calendar_record_leaves249(p_org, null);
  sz := coalesce(array_length(leaves, 1), 0);
  if sz > 50000 then return jsonb_build_object('ok', false, 'error', 'too_large'); end if;
  path := public.calendar_record_path249(leaves, (p_seq - 1)::integer);
  rt := public.calendar_record_mth249(leaves);
  return jsonb_build_object('ok', public.calendar_record_incl_ok249(ln.h256, (p_seq - 1)::integer, sz, rt, path), 'seq', p_seq, 'leaf', ln.h256,
                            'index', p_seq - 1, 'tree_size', sz, 'root', rt, 'path', to_jsonb(path));
end $$;

-- C4: the proof that the tree a device saw before (size p_first) is a prefix of the tree of size p_second (any member of the company; it reveals only hashes)
create or replace function public.calendar_record_consistency249(p_org uuid, p_viewer uuid, p_first bigint, p_second bigint default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare leaves text[]; cnt integer; s2 integer; path text[]; r1 text; r2 text;
begin
  if p_org is null or p_viewer is null or p_first is null then return jsonb_build_object('ok', false, 'error', 'bad_input'); end if;
  if not public.calendar_record_org_ok249(p_org) then return jsonb_build_object('ok', false, 'error', 'not_in_plan'); end if;
  if public.calendar_record_role249(p_org, p_viewer) is null then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  leaves := public.calendar_record_leaves249(p_org, null);
  cnt := coalesce(array_length(leaves, 1), 0);
  s2 := coalesce(p_second, cnt)::integer;
  if cnt > 50000 then return jsonb_build_object('ok', false, 'error', 'too_large'); end if;
  if p_first < 1 or s2 > cnt or p_first > s2 then return jsonb_build_object('ok', false, 'error', 'bad_size'); end if;
  r1 := public.calendar_record_mth249(leaves[1:p_first::integer]);
  r2 := public.calendar_record_mth249(leaves[1:s2]);
  if p_first = s2 then return jsonb_build_object('ok', true, 'same', true, 'first_size', p_first, 'second_size', s2, 'first_root', r1, 'second_root', r2, 'path', '[]'::jsonb); end if;
  path := public.calendar_record_cons249(leaves[1:s2], p_first::integer, true);
  return jsonb_build_object('ok', public.calendar_record_cons_ok249(p_first::integer, s2, r1, r2, path), 'same', false, 'first_size', p_first, 'second_size', s2,
                            'first_root', r1, 'second_root', r2, 'path', to_jsonb(path));
end $$;

do $grants_m$
begin
  revoke all on function public.calendar_record_head_now249(uuid) from public, anon, authenticated;
  revoke all on function public.calendar_record_head_store249(uuid, bigint, text, text, text) from public, anon, authenticated;
  revoke all on function public.calendar_record_heads_drift249() from public, anon, authenticated;
  revoke all on function public.calendar_record_proof249(uuid, uuid, bigint) from public, anon, authenticated;
  revoke all on function public.calendar_record_consistency249(uuid, uuid, bigint, bigint) from public, anon, authenticated;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'grant execute on function public.calendar_record_head_now249(uuid) to service_role';
    execute 'grant execute on function public.calendar_record_head_store249(uuid, bigint, text, text, text) to service_role';
    execute 'grant execute on function public.calendar_record_heads_drift249() to service_role';
    execute 'grant execute on function public.calendar_record_proof249(uuid, uuid, bigint) to service_role';
    execute 'grant execute on function public.calendar_record_consistency249(uuid, uuid, bigint, bigint) to service_role';
  end if;
end $grants_m$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. CENSUS AND SELF-AUDIT (numbers only, never a title or an address)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a company whose chain does not verify, or lines of a company that is no longer Premium or Max (kept, never removed: only counted)
create or replace function public.calendar_record_drift249()
returns table (org_id uuid, problem text, detail text) language plpgsql stable security definer set search_path = public, pg_temp as $$
declare o uuid; v jsonb;
begin
  for o in select distinct r.org_id from public.calendar_record249 r loop
    v := public.calendar_record_verify249(o, null);
    if (v ->> 'ok')::boolean is not true then
      org_id := o; problem := 'chain_broken'; detail := coalesce(v ->> 'error', '?') || ' at ' || coalesce(v ->> 'seq', '?'); return next;
    end if;
  end loop;
end $$;
create or replace function public.calendar_record_counts249()
returns table (item text, n bigint) language sql stable security definer set search_path = public, pg_temp as $$
  select 'companies with a record', count(distinct org_id) from public.calendar_record249
  union all select 'record lines', count(*) from public.calendar_record249
  union all select 'gap lines (changes that could not be recorded)', count(*) from public.calendar_record_gap249
$$;
create or replace function public.calendar_record_audit249()
returns table (item text, ok boolean) language sql stable security definer set search_path = public, pg_temp as $$
  select 'the rule: only Business Premium and Business Max',
         public.calendar_record_plan_ok249('business_premium') and public.calendar_record_plan_ok249('business_max')
         and not public.calendar_record_plan_ok249('business_pro') and not public.calendar_record_plan_ok249('business')
         and not public.calendar_record_plan_ok249('pro') and not public.calendar_record_plan_ok249('basic') and not public.calendar_record_plan_ok249(null)
  union all
  select 'the ledger guard and the two watchers stand and are ENABLE ALWAYS',
         exists (select 1 from pg_trigger g where g.tgrelid = 'public.calendar_record249'::regclass and g.tgname = 'calendar_record_guard249' and g.tgenabled = 'A')
         and exists (select 1 from pg_trigger g where g.tgrelid = 'public.calendar_record249'::regclass and g.tgname = 'calendar_record_trunc249' and g.tgenabled = 'A')
         and exists (select 1 from pg_trigger g where g.tgrelid = 'public.calendar_events'::regclass and g.tgname = 'calendar_record_event_watch249' and g.tgenabled = 'A')
         and exists (select 1 from pg_trigger g where g.tgrelid = 'public.calendar_attendees'::regclass and g.tgname = 'calendar_record_guest_watch249' and g.tgenabled = 'A')
  union all
  select 'row level security is forced on both tables with a RESTRICTIVE deny for client roles',
         (select c.relforcerowsecurity from pg_class c where c.oid = 'public.calendar_record249'::regclass)
         and (select c.relforcerowsecurity from pg_class c where c.oid = 'public.calendar_record_gap249'::regclass)
         and exists (select 1 from pg_policy p where p.polrelid = 'public.calendar_record249'::regclass and p.polname = 'calendar_record249_deny_client' and not p.polpermissive)
  union all
  select 'every company chain verifies', not exists (select 1 from public.calendar_record_drift249())
  union all
  select 'the signed heads are walled (ENABLE ALWAYS) and every stored head still fits its chain',
         exists (select 1 from pg_trigger g where g.tgrelid = 'public.calendar_record_heads249'::regclass and g.tgname = 'calendar_record_heads_guard249' and g.tgenabled = 'A')
         and not exists (select 1 from public.calendar_record_heads_drift249())
  union all
  select 'the Merkle rules agree (every inclusion proof of 1 to 12 leaves verifies)',
         (select bool_and(public.calendar_record_incl_ok249(lv[m + 1], m, n, public.calendar_record_mth249(lv), public.calendar_record_path249(lv, m)))
            from (select n, array(select encode(sha256(convert_to('leaf' || i, 'UTF8')), 'hex') from generate_series(1, n) i) as lv from generate_series(1, 12) n) t,
                 generate_series(0, t.n - 1) m)
$$;
revoke all on function public.calendar_record_drift249() from public, anon, authenticated;
revoke all on function public.calendar_record_counts249() from public, anon, authenticated;
revoke all on function public.calendar_record_audit249() from public, anon, authenticated;
do $grants2$
begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'grant execute on function public.calendar_record_drift249() to service_role';
    execute 'grant execute on function public.calendar_record_counts249() to service_role';
    execute 'grant execute on function public.calendar_record_audit249() to service_role';
  end if;
end $grants2$;

-- no client role may run ANY function of this file (the trigger functions included): one sweep, so a function added to this file later can not be forgotten
do $sweep$
declare f record;
begin
  for f in select p.oid::regprocedure as sig from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'calendar\_%249%' loop
    execute format('revoke all on function %s from public, anon, authenticated', f.sig);
  end loop;
end $sweep$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. THE DDL GUARD: the guard, the watchers and the rule stay (install switch anexo.e249_install opens it only for this file)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.calendar_record_guard249_ddl()
returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record;
begin
  if current_setting('anexo.e249_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ '(calendar_record249|calendar_record_gap249|calendar_record_heads249|calendar_record_mth249|calendar_record_incl_ok249|calendar_record_guard249|calendar_record_event_watch249|calendar_record_guest_watch249|calendar_record_plan_ok249|calendar_record_text249)' then
        raise exception 'E249 guard: % may not be dropped (the meeting record is held by it); disable the event trigger calendar_record_guard249 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.calendar_record249') is not null and (
       not exists (select 1 from pg_trigger t where t.tgrelid = 'public.calendar_record249'::regclass and t.tgname = 'calendar_record_guard249' and t.tgenabled = 'A')
    or not exists (select 1 from pg_trigger t where t.tgrelid = 'public.calendar_record249'::regclass and t.tgname = 'calendar_record_trunc249' and t.tgenabled = 'A')
    or not (select c.relforcerowsecurity from pg_class c where c.oid = 'public.calendar_record249'::regclass)) then
    raise exception 'E249 guard: the meeting record guard must stay ENABLE ALWAYS with row level security forced';
  end if;
  if to_regclass('public.calendar_record_heads249') is not null
     and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.calendar_record_heads249'::regclass and t.tgname = 'calendar_record_heads_guard249' and t.tgenabled = 'A') then
    raise exception 'E249 guard: the signed heads guard must stay ENABLE ALWAYS';
  end if;
  if to_regprocedure('public.calendar_record_mth249(text[])') is not null
     and public.calendar_record_mth249(array[repeat('11', 32), repeat('22', 32)])
         is distinct from encode(sha256(decode('01', 'hex') || sha256(decode('00', 'hex') || decode(repeat('11', 32), 'hex')) || sha256(decode('00', 'hex') || decode(repeat('22', 32), 'hex'))), 'hex') then
    raise exception 'E249 guard: the Merkle tree must stay the RFC 9162 tree (leaf 0x00, node 0x01)';
  end if;
  if not exists (select 1 from pg_trigger t where t.tgrelid = 'public.calendar_events'::regclass and t.tgname = 'calendar_record_event_watch249' and t.tgenabled = 'A')
     or not exists (select 1 from pg_trigger t where t.tgrelid = 'public.calendar_attendees'::regclass and t.tgname = 'calendar_record_guest_watch249' and t.tgenabled = 'A') then
    raise exception 'E249 guard: the two meeting watchers must stay ENABLE ALWAYS (a change of a Premium or Max meeting must always be recorded)';
  end if;
  if to_regprocedure('public.calendar_record_plan_ok249(text)') is not null
     and (not public.calendar_record_plan_ok249('business_premium') or not public.calendar_record_plan_ok249('business_max')
          or public.calendar_record_plan_ok249('business_pro') or public.calendar_record_plan_ok249('business') or public.calendar_record_plan_ok249('basic')) then
    raise exception 'E249 guard: C4 and C5 stay ONLY on Business Premium and Business Max (his word 17 Dec 2026); a new rule is a new E-file';
  end if;
end $$;
revoke all on function public.calendar_record_guard249_ddl() from public, anon, authenticated;

do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'calendar_record_guard249') then
    begin
      create event trigger calendar_record_guard249 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER POLICY', 'DROP POLICY')
        execute function public.calendar_record_guard249_ddl();
    exception when insufficient_privilege then raise notice 'E249: the event trigger calendar_record_guard249 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'calendar_record_guard249_drop') then
    begin
      create event trigger calendar_record_guard249_drop on sql_drop execute function public.calendar_record_guard249_ddl();
    exception when insufficient_privilege then raise notice 'E249: the event trigger calendar_record_guard249_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'calendar_record_guard249' and evtenabled = 'D') then execute 'alter event trigger calendar_record_guard249 enable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'calendar_record_guard249_drop' and evtenabled = 'D') then execute 'alter event trigger calendar_record_guard249_drop enable'; end if;
end $evt$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. SELFTEST: the rule, the chain written by the watchers, the guard with refusals, the doors with refusals, the cost rows; everything rolled back (SQLSTATE P0E4Y)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e249_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E249 selftest failed: %', _what; end if; end $$;
create or replace function pg_temp.e249_refused(_sql text, _state text) returns boolean language plpgsql as $$
declare st text;
begin
  execute _sql;
  return false;
exception when others then
  get stacked diagnostics st = returned_sqlstate;
  return st = _state;   -- any other fault of a probe is NOT a refusal of THIS guard
end $$;

do $selftest$
declare tag text := substr(md5(random()::text || clock_timestamp()::text), 1, 10);
        o uuid := gen_random_uuid(); other uuid := gen_random_uuid(); u_owner uuid := gen_random_uuid(); u_guest uuid := gen_random_uuid();
        u_out uuid := gen_random_uuid(); u_other uuid := gen_random_uuid(); stranger uuid := gen_random_uuid(); fake uuid := gen_random_uuid();
        ev uuid; ev2 uuid; n0 bigint; n1 bigint; v jsonb; l jsonb; t text; seeded boolean := true;
begin
  -- the pure rules (no data)
  perform pg_temp.e249_ok(public.calendar_record_plan_ok249('business_premium') and public.calendar_record_plan_ok249(' Business_Max '), 'Premium and Max get the record');
  perform pg_temp.e249_ok(not public.calendar_record_plan_ok249('business_pro') and not public.calendar_record_plan_ok249('business')
                          and not public.calendar_record_plan_ok249('pro') and not public.calendar_record_plan_ok249('basic') and not public.calendar_record_plan_ok249(''), 'no other package gets it');
  perform pg_temp.e249_ok(not public.calendar_record_org_ok249(null), 'a missing company gets nothing');
  perform pg_temp.e249_ok(not public.calendar_record_org_ok249(gen_random_uuid()), 'a company with no package gets nothing (never opened by a guess)');
  perform pg_temp.e249_ok(public.calendar_record_diff249('{"title":"a","updated_at":"x"}'::jsonb, '{"title":"a","updated_at":"y"}'::jsonb) = '{}'::text[],
                          'housekeeping columns are not a change');
  perform pg_temp.e249_ok(public.calendar_record_diff249('{"title":"a","starts_at":"1"}'::jsonb, '{"title":"b","starts_at":"2"}'::jsonb) = array['starts_at', 'title'],
                          'changed fields are named in order');
  perform pg_temp.e249_ok(public.calendar_record_state249('{"title":"x","agenda":null}'::jsonb, '[]'::jsonb) = public.calendar_record_state249('{"agenda":null,"title":"x"}'::jsonb, '[]'::jsonb),
                          'the state text does not depend on the key order');
  perform pg_temp.e249_ok(public.calendar_record_state249('{"title":"x","updated_at":"1"}'::jsonb, '[]'::jsonb) = public.calendar_record_state249('{"title":"x","updated_at":"2"}'::jsonb, '[]'::jsonb),
                          'the state ignores housekeeping columns');
  perform pg_temp.e249_ok(public.calendar_record_text249(fake, 1, fake, 'created', repeat('a', 64), array['title'], repeat('b', 64), repeat('c', 128), '2026-12-17 00:00:00+00')
                          like 'anexo-cal-record-v1' || E'\n' || 'org=%' || E'\n' || 'at=2026-12-17T00:00:00.000000Z', 'the line text has its fixed shape');
  -- RFC 9162: every inclusion proof of 1 to 20 leaves and all 190 consistency pairs verify; changed inputs are refused
  declare lv text[]; nn int; mm int; bad int := 0; pairs int := 0;
  begin
    for nn in 1..20 loop
      lv := array(select encode(sha256(convert_to('e249-leaf-' || i, 'UTF8')), 'hex') from generate_series(1, nn) i);
      for mm in 0..nn - 1 loop
        if not public.calendar_record_incl_ok249(lv[mm + 1], mm, nn, public.calendar_record_mth249(lv), public.calendar_record_path249(lv, mm)) then bad := bad + 1; end if;
      end loop;
      for mm in 1..nn - 1 loop
        pairs := pairs + 1;
        if not public.calendar_record_cons_ok249(mm, nn, public.calendar_record_mth249(lv[1:mm]), public.calendar_record_mth249(lv), public.calendar_record_cons249(lv, mm, true)) then bad := bad + 1; end if;
      end loop;
    end loop;
    perform pg_temp.e249_ok(bad = 0 and pairs = 190, 'every inclusion proof of 1 to 20 leaves and all 190 consistency pairs verify');
    lv := array(select encode(sha256(convert_to('e249-leaf-' || i, 'UTF8')), 'hex') from generate_series(1, 7) i);
    perform pg_temp.e249_ok(not public.calendar_record_incl_ok249(repeat('ab', 32), 3, 7, public.calendar_record_mth249(lv), public.calendar_record_path249(lv, 3)), 'REFUSAL: a changed line hash fails the inclusion proof');
    perform pg_temp.e249_ok(not public.calendar_record_incl_ok249(lv[4], 3, 7, repeat('cd', 32), public.calendar_record_path249(lv, 3)), 'REFUSAL: a wrong root fails the inclusion proof');
    perform pg_temp.e249_ok(not public.calendar_record_incl_ok249(lv[4], 3, 7, public.calendar_record_mth249(lv), (public.calendar_record_path249(lv, 3))[1:2]), 'REFUSAL: a short path fails the inclusion proof');
    perform pg_temp.e249_ok(not public.calendar_record_incl_ok249(lv[4], 2, 7, public.calendar_record_mth249(lv), public.calendar_record_path249(lv, 3)), 'REFUSAL: the proof of another position fails');
    perform pg_temp.e249_ok(not public.calendar_record_incl_ok249('not-hex', 3, 7, public.calendar_record_mth249(lv), public.calendar_record_path249(lv, 3)), 'REFUSAL: a malformed hash is false, never an error');
    perform pg_temp.e249_ok(not public.calendar_record_cons_ok249(3, 7, public.calendar_record_mth249(lv[1:3]), repeat('cd', 32), public.calendar_record_cons249(lv, 3, true)), 'REFUSAL: a rewritten tree fails the consistency proof');
    perform pg_temp.e249_ok(public.calendar_record_mth249(array[repeat('11', 32), repeat('22', 32)]) <> public.calendar_record_mth249(array[repeat('22', 32), repeat('11', 32)]), 'the order of the lines changes the root');
    perform pg_temp.e249_ok(public.calendar_record_sig_shape249('v1.' || repeat('a', 16) || '.1797000000.' || repeat('A', 86) || '.' || repeat('B', 4412))
                            and not public.calendar_record_sig_shape249('v1.' || repeat('a', 16) || '.1797000000.' || repeat('A', 86))
                            and not public.calendar_record_sig_shape249('v1.' || repeat('a', 16) || '.1797000000..' || repeat('B', 4412)), 'a head needs BOTH signatures in shape');
  end;
  begin
    -- REFUSALS by the guard that need no company data
    perform pg_temp.e249_ok(pg_temp.e249_refused('truncate public.calendar_record_heads249', 'P0E49'), 'REFUSAL: the signed heads can not be truncated');
    perform pg_temp.e249_ok(pg_temp.e249_refused(format($s$insert into public.calendar_record_heads249 (org_id, tree_size, root, last512, sig) values (%L, 1, repeat('a', 64), repeat('a', 128), %L)$s$,
        fake, 'v1.' || repeat('a', 16) || '.1797000000.' || repeat('A', 86) || '.' || repeat('B', 4412)), 'P0E49'), 'REFUSAL: a head written past the door');
    perform pg_temp.e249_ok(pg_temp.e249_refused('truncate public.calendar_record249', 'P0E49'), 'REFUSAL: the record can not be truncated');
    perform pg_temp.e249_ok(pg_temp.e249_refused('truncate public.calendar_record_gap249', 'P0E49'), 'REFUSAL: the gap list can not be truncated');
    perform pg_temp.e249_ok(pg_temp.e249_refused(format($s$insert into public.calendar_record249 (org_id, seq, event_id, kind, actor256, state256, state512, at, prev256, h256, prev512, h512)
        values (%L, 99, %L, 'changed', repeat('a', 64), repeat('a', 64), repeat('a', 128), now(), repeat('0', 64), repeat('a', 64), repeat('0', 128), repeat('a', 128))$s$, fake, fake), 'P0E49'),
        'REFUSAL: a line out of order');
    perform pg_temp.e249_ok(pg_temp.e249_refused(format($s$insert into public.calendar_record249 (org_id, seq, event_id, kind, actor256, state256, state512, at, prev256, h256, prev512, h512)
        values (%L, 1, %L, 'changed', repeat('a', 64), repeat('a', 64), repeat('a', 128), now(), repeat('0', 64), repeat('b', 64), repeat('0', 128), repeat('b', 128))$s$, fake, fake), 'P0E49'),
        'REFUSAL: a line with a made-up hash');
    perform pg_temp.e249_ok(pg_temp.e249_refused(format($s$insert into public.calendar_record249 (org_id, seq, event_id, kind, actor256, state256, state512, at, prev256, h256, prev512, h512)
        values (%L, 1, %L, 'changed', repeat('a', 64), repeat('a', 64), repeat('a', 128), now(), repeat('c', 64), repeat('b', 64), repeat('c', 128), repeat('b', 128))$s$, fake, fake), 'P0E49'),
        'REFUSAL: a line that does not follow the line before');
    -- a kind outside the closed list, with hashes made right so the closed list itself is what refuses it
    perform pg_temp.e249_ok(pg_temp.e249_refused(format($s$insert into public.calendar_record249 (org_id, seq, event_id, kind, actor256, state256, state512, at, prev256, h256, prev512, h512)
        select %1$L::uuid, 1, %1$L::uuid, 'made_up', repeat('a', 64), repeat('a', 64), repeat('a', 128), '2026-12-17 00:00:00+00'::timestamptz, repeat('0', 64),
               encode(sha256(convert_to(repeat('0', 64) || E'\n' || public.calendar_record_text249(%1$L::uuid, 1, %1$L::uuid, 'made_up', repeat('a', 64), '{}'::text[], repeat('a', 64), repeat('a', 128), '2026-12-17 00:00:00+00'::timestamptz), 'UTF8')), 'hex'),
               repeat('0', 128),
               encode(sha512(convert_to(repeat('0', 128) || E'\n' || public.calendar_record_text249(%1$L::uuid, 1, %1$L::uuid, 'made_up', repeat('a', 64), '{}'::text[], repeat('a', 64), repeat('a', 128), '2026-12-17 00:00:00+00'::timestamptz), 'UTF8')), 'hex')$s$, fake), '23514'),
        'REFUSAL: a kind outside the closed list');

    -- the data path: a real (rolled-back) company whose holder holds Business Max, and one on Business (skipped with a notice if the live tables refuse made-up rows)
    begin
      insert into auth.users (id, email) values (u_owner, 'e249o-' || tag || '@e249.invalid'), (u_guest, 'e249g-' || tag || '@e249.invalid'),
                                                (u_out, 'e249x-' || tag || '@e249.invalid'), (u_other, 'e249b-' || tag || '@e249.invalid'), (stranger, 'e249s-' || tag || '@e249.invalid');
      insert into public.organisations (id, name, slug, owner_id) values (o, 'E249 Max', 'e249-max-' || tag, u_owner), (other, 'E249 Business', 'e249-biz-' || tag, u_other);
      if to_regclass('public.entitlement_state') is not null then
        execute 'insert into public.entitlement_state (user_id, plan, active_until) values ($1, ''business_max'', null), ($2, ''business'', null)' using u_owner, u_other;
      end if;
      insert into public.org_members (org_id, user_id, email, role, status) values
        (o, u_owner, 'e249o-' || tag || '@e249.invalid', 'owner', 'active'), (o, u_guest, 'e249g-' || tag || '@e249.invalid', 'member', 'active'),
        (o, u_out, 'e249x-' || tag || '@e249.invalid', 'member', 'active'), (other, u_other, 'e249b-' || tag || '@e249.invalid', 'owner', 'active');
    exception when others then
      seeded := false;
      raise notice 'E249 selftest: the live tables refused made-up rows (% %); the data part is skipped, the pure rules and the guard refusals passed', sqlstate, left(sqlerrm, 160);
    end;
    if seeded and not public.calendar_record_org_ok249(o) then
      seeded := false;
      raise notice 'E249 selftest: the made-up Business Max company is not read as Business Max by E238 on this database; the data part is skipped';
    end if;

    if seeded then
      perform pg_temp.e249_ok(not public.calendar_record_org_ok249(other), 'a Business company is not Premium or Max');
      -- a company on another package writes nothing
      insert into public.calendar_events (org_id, title, starts_at, ends_at, owner_id) values (other, 'e249 other', now(), now() + interval '1 hour', u_other) returning id into ev2;
      perform pg_temp.e249_ok(not exists (select 1 from public.calendar_record249 r where r.org_id = other), 'a company on another package gets NO record line');
      -- created
      insert into public.calendar_events (org_id, title, starts_at, ends_at, owner_id) values (o, 'e249 meeting', now(), now() + interval '1 hour', u_owner) returning id into ev;
      perform pg_temp.e249_ok((select count(*) from public.calendar_record249 r where r.org_id = o and r.event_id = ev and r.kind = 'created') = 1, 'a new meeting writes one created line');
      -- guests
      insert into public.calendar_attendees (event_id, address, org_id) values (ev, upper('e249g-' || tag || '@e249.invalid'), o);
      perform pg_temp.e249_ok((select count(*) from public.calendar_record249 r where r.org_id = o and r.kind = 'guests') = 1, 'a guest added writes one guests line');
      -- housekeeping only: no line
      select count(*) into n0 from public.calendar_record249 r where r.org_id = o;
      update public.calendar_attendees set invite_status = 'sent' where event_id = ev;
      select count(*) into n1 from public.calendar_record249 r where r.org_id = o;
      perform pg_temp.e249_ok(n1 = n0, 'an invite status change writes no line');
      -- changed, cancelled, restored
      update public.calendar_events set title = 'e249 renamed' where id = ev;
      perform pg_temp.e249_ok((select r.fields from public.calendar_record249 r where r.org_id = o order by r.seq desc limit 1) = array['title'], 'a rename writes a changed line naming title');
      update public.calendar_events set cancelled_at = now() where id = ev;
      perform pg_temp.e249_ok((select r.kind from public.calendar_record249 r where r.org_id = o order by r.seq desc limit 1) = 'cancelled', 'a cancel writes a cancelled line');
      update public.calendar_events set cancelled_at = null where id = ev;
      perform pg_temp.e249_ok((select r.kind from public.calendar_record249 r where r.org_id = o order by r.seq desc limit 1) = 'restored', 'bringing it back writes a restored line');
      -- the chain verifies; no line holds a title or an address
      v := public.calendar_record_verify249(o, null);
      perform pg_temp.e249_ok((v ->> 'ok')::boolean and (v ->> 'lines')::int = 5, 'the company chain verifies with five lines');
      perform pg_temp.e249_ok(not exists (select 1 from public.calendar_record249 r where r.org_id = o
                                           and (public.calendar_record_text249(r.org_id, r.seq, r.event_id, r.kind, r.actor256, r.fields, r.state256, r.state512, r.at) ~* 'renamed|e249\.invalid|@')),
                              'no line text carries a title or an address');
      -- the hashes of the first line are what the browser recomputes
      select to_jsonb(x) into l from public.calendar_record249 x where x.org_id = o order by x.seq limit 1;
      t := public.calendar_record_text249(o, (l ->> 'seq')::bigint, (l ->> 'event_id')::uuid, l ->> 'kind', l ->> 'actor256',
                                          array(select jsonb_array_elements_text(l -> 'fields')), l ->> 'state256', l ->> 'state512', (l ->> 'at')::timestamptz);
      perform pg_temp.e249_ok(encode(sha256(convert_to((l ->> 'prev256') || E'\n' || t, 'UTF8')), 'hex') = l ->> 'h256'
                              and encode(sha512(convert_to((l ->> 'prev512') || E'\n' || t, 'UTF8')), 'hex') = l ->> 'h512', 'SHA-256 AND SHA-512 of the first line recompute');
      -- REFUSALS on real lines
      perform pg_temp.e249_ok(pg_temp.e249_refused(format($s$update public.calendar_record249 set kind = 'changed' where org_id = %L and seq = 1$s$, o), 'P0E49'), 'REFUSAL: a line can not be changed');
      perform pg_temp.e249_ok(pg_temp.e249_refused(format($s$delete from public.calendar_record249 where org_id = %L and seq = 1$s$, o), 'P0E49'), 'REFUSAL: a line can not be removed');
      perform pg_temp.e249_ok(pg_temp.e249_refused(format($s$insert into public.calendar_record249 (org_id, seq, event_id, kind, actor256, state256, state512, at, prev256, h256, prev512, h512)
          select %L, max(seq) + 1, %L, 'changed', repeat('a', 64), repeat('a', 64), repeat('a', 128), now(), (array_agg(h256 order by seq desc))[1], repeat('b', 64),
                 (array_agg(h512 order by seq desc))[1], repeat('b', 128) from public.calendar_record249 where org_id = %L$s$, o, ev, o), 'P0E49'),
          'REFUSAL: a made-up hash after a real line');
      -- the signed head: what the engine must sign, the door refusals, heads only grow
      v := public.calendar_record_head_now249(o);
      perform pg_temp.e249_ok((v ->> 'tree_size')::int = 5 and v ->> 'root' = public.calendar_record_root249(o, 5) and v ->> 'sig' is null, 'the head to sign names five lines and their real root');
      perform pg_temp.e249_ok(public.calendar_record_head_store249(o, 5, v ->> 'root', v ->> 'last512', 'v1.short') ->> 'error' = 'bad_signature_shape', 'REFUSAL: a head without both signatures in shape');
      t := 'v1.' || repeat('a', 16) || '.1797000000.' || repeat('A', 86) || '.' || repeat('B', 4412);
      perform pg_temp.e249_ok(public.calendar_record_head_store249(o, 5, repeat('ab', 32), v ->> 'last512', t) ->> 'error' = 'root_differs', 'REFUSAL: a head with a root that is not the real one');
      perform pg_temp.e249_ok(public.calendar_record_head_store249(o, 5, v ->> 'root', repeat('ab', 64), t) ->> 'error' = 'sha512_differs', 'REFUSAL: a head with a wrong SHA-512');
      perform pg_temp.e249_ok(public.calendar_record_head_store249(o, 77, v ->> 'root', v ->> 'last512', t) ->> 'error' = 'size_not_real', 'REFUSAL: a head for lines that do not exist');
      perform pg_temp.e249_ok(public.calendar_record_head_store249(other, 1, v ->> 'root', v ->> 'last512', t) ->> 'error' = 'not_in_plan', 'REFUSAL: a head for a company on another package');
      perform pg_temp.e249_ok((public.calendar_record_head_store249(o, 5, v ->> 'root', v ->> 'last512', t) ->> 'ok')::boolean, 'a real head is stored');
      perform pg_temp.e249_ok((public.calendar_record_head_store249(o, 5, v ->> 'root', v ->> 'last512', t) ->> 'unchanged')::boolean, 'the same head again changes nothing');
      perform pg_temp.e249_ok(public.calendar_record_head_store249(o, 3, public.calendar_record_root249(o, 3), (select h512 from public.calendar_record249 where org_id = o and seq = 3), t) ->> 'error' = 'head_goes_back',
                              'REFUSAL: a head never goes back');
      perform pg_temp.e249_ok(pg_temp.e249_refused(format($s$update public.calendar_record_heads249 set root = repeat('a', 64) where org_id = %L$s$, o), 'P0E49'), 'REFUSAL: a stored head can not be changed');
      perform pg_temp.e249_ok(not exists (select 1 from public.calendar_record_heads_drift249()), 'no stored head differs from its chain');
      -- the inclusion proof of a line and the consistency proof between two sizes
      v := public.calendar_record_proof249(o, u_owner, 3);
      perform pg_temp.e249_ok((v ->> 'ok')::boolean and (v ->> 'tree_size')::int = 5
                              and public.calendar_record_incl_ok249(v ->> 'leaf', (v ->> 'index')::int, 5, v ->> 'root', array(select jsonb_array_elements_text(v -> 'path'))),
                              'the proof that line 3 is inside the signed tree verifies');
      perform pg_temp.e249_ok(public.calendar_record_proof249(o, u_out, 3) ->> 'error' = 'forbidden', 'REFUSAL: no proof for a member who is not on the meeting');
      perform pg_temp.e249_ok(public.calendar_record_proof249(o, u_owner, 999) ->> 'error' = 'forbidden', 'REFUSAL: a missing line answers like a foreign one');
      v := public.calendar_record_consistency249(o, u_guest, 2, 5);
      perform pg_temp.e249_ok((v ->> 'ok')::boolean and public.calendar_record_cons_ok249(2, 5, v ->> 'first_root', v ->> 'second_root', array(select jsonb_array_elements_text(v -> 'path'))),
                              'the tree of two lines is a prefix of the tree of five');
      perform pg_temp.e249_ok(public.calendar_record_consistency249(o, stranger, 2, 5) ->> 'error' = 'forbidden', 'REFUSAL: a stranger gets no consistency proof');
      perform pg_temp.e249_ok(public.calendar_record_consistency249(o, u_owner, 9, 5) ->> 'error' = 'bad_size', 'REFUSAL: a size the chain never had');
      -- the doors
      l := public.calendar_record_list249(o, u_owner, ev, 50);
      perform pg_temp.e249_ok((l ->> 'ok')::boolean and jsonb_array_length(l -> 'lines') = 5, 'the owner reads five lines of the meeting');
      perform pg_temp.e249_ok(((l -> 'lines' -> 0) ->> 'seq')::int = 1, 'the lines come oldest first');
      perform pg_temp.e249_ok((select bool_and(encode(sha256(convert_to((x ->> 'prev256') || E'\n' || (x ->> 'text'), 'UTF8')), 'hex') = x ->> 'h256')
                                 from jsonb_array_elements(l -> 'lines') x), 'every line the door hands over recomputes to its SHA-256');
      l := public.calendar_record_list249(o, u_guest, ev, 50);
      perform pg_temp.e249_ok((l ->> 'ok')::boolean, 'a guest of the meeting reads its record');
      l := public.calendar_record_list249(o, u_out, ev, 50);
      perform pg_temp.e249_ok(l ->> 'error' = 'forbidden', 'REFUSAL: a member who is not on the meeting is refused');
      l := public.calendar_record_list249(o, stranger, ev, 50);
      perform pg_temp.e249_ok(l ->> 'error' = 'forbidden', 'REFUSAL: a stranger is refused');
      l := public.calendar_record_list249(other, u_other, ev2, 50);
      perform pg_temp.e249_ok(l ->> 'error' = 'not_in_plan', 'REFUSAL: a company on another package is told not in plan');
      l := public.calendar_record_list249(o, u_owner, null, 50);
      perform pg_temp.e249_ok(l ->> 'error' = 'bad_input', 'REFUSAL: a missing meeting id');
      perform pg_temp.e249_ok(public.calendar_record_verify249(o, u_guest) ->> 'error' = 'forbidden', 'REFUSAL: only an owner or admin checks the whole chain');
      perform pg_temp.e249_ok((public.calendar_record_verify249(o, u_owner) ->> 'ok')::boolean, 'the owner checks the whole chain');
      -- the cost rows
      v := public.calendar_cost_rows249(o, u_owner, now() - interval '1 day', now() + interval '1 day');
      perform pg_temp.e249_ok((v ->> 'ok')::boolean and jsonb_array_length(v -> 'events') = 1, 'the owner gets the cost rows of the one meeting');
      perform pg_temp.e249_ok(jsonb_array_length((v -> 'events' -> 0) -> 'people') = 1 and position('@' in (v -> 'events')::text) = 0, 'the cost rows carry people without addresses');
      perform pg_temp.e249_ok(public.calendar_cost_rows249(o, u_guest, now() - interval '1 day', now() + interval '1 day') ->> 'error' = 'forbidden', 'REFUSAL: a member does not see the company cost');
      perform pg_temp.e249_ok(public.calendar_cost_rows249(o, u_owner, now(), now() - interval '1 day') ->> 'error' = 'bad_range', 'REFUSAL: a range that ends before it starts');
      perform pg_temp.e249_ok(public.calendar_cost_rows249(o, u_owner, now() - interval '400 days', now()) ->> 'error' = 'range_too_wide', 'REFUSAL: a range wider than 366 days');
      perform pg_temp.e249_ok(public.calendar_cost_rows249(other, u_other, now() - interval '1 day', now() + interval '1 day') ->> 'error' = 'not_in_plan', 'REFUSAL: another package is not in plan');
      -- deleted
      delete from public.calendar_attendees where event_id = ev;
      delete from public.calendar_events where id = ev;
      perform pg_temp.e249_ok((select r.kind from public.calendar_record249 r where r.org_id = o order by r.seq desc limit 1) = 'deleted', 'removing a meeting writes a deleted line');
      perform pg_temp.e249_ok((public.calendar_record_verify249(o, null) ->> 'ok')::boolean, 'the chain still verifies after the delete');
      perform pg_temp.e249_ok((public.calendar_record_list249(o, u_owner, ev, 50) ->> 'ok')::boolean, 'an owner still reads the record of a removed meeting');
      perform pg_temp.e249_ok(public.calendar_record_list249(o, u_guest, ev, 50) ->> 'error' = 'forbidden', 'REFUSAL: a guest can not read a removed meeting of the company');
      -- the walls and rules of the audit (the state of the LIVE chains is judged by CHECK_E249 and the drift census, never by this installer: a file that
      -- repairs the walls must be able to finish even when somebody damaged a line while the walls were off)
      perform pg_temp.e249_ok((select bool_and(ok) from public.calendar_record_audit249() a where a.item <> 'every company chain verifies'), 'the self-audit holds (rule, guards, forced RLS, heads, Merkle)');
      perform pg_temp.e249_ok((public.calendar_record_verify249(o, null) ->> 'ok')::boolean, 'the chain of the selftest company verifies to its last line');
    end if;
    raise exception using errcode = 'P0E4Y', message = 'E249 selftest rollback';
  exception when sqlstate 'P0E4Y' then null;
  end;
  perform pg_temp.e249_ok(not exists (select 1 from public.calendar_record249 r where r.org_id in (o, other, fake)), 'nothing of the selftest is left behind');
end $selftest$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. the install line on the E225 ledger (once per content), with the SHA-256 AND SHA-512 of the bodies
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $install$
declare body text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into body from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname in ('calendar_record_plan_ok249', 'calendar_record_org_ok249', 'calendar_record_fields249', 'calendar_record_state249',
         'calendar_record_guests249', 'calendar_record_text249', 'calendar_record_guard249', 'calendar_record_write249', 'calendar_record_event_watch249',
         'calendar_record_guest_watch249', 'calendar_record_list249', 'calendar_record_verify249', 'calendar_cost_rows249', 'calendar_record_audit249',
         'calendar_record_mth249', 'calendar_record_path249', 'calendar_record_incl_ok249', 'calendar_record_cons249', 'calendar_record_cons_ok249',
         'calendar_record_head_store249', 'calendar_record_proof249', 'calendar_record_consistency249');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E249'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E249', jsonb_build_object('what', 'meeting record (C4) and company meeting cost (C5), only Business Premium and Business Max',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex')));
  end if;
end $install$;

select set_config('anexo.e249_install', 'off', false);
