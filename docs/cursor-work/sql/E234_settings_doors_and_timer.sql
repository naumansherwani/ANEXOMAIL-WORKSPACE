
-- E234 SETTINGS: ONE DOOR PER CHANGE, A REAL TIMER DOOR FOR SCHEDULED CHANGES, AND THE WALL ON THE SETTINGS TABLES (awam, phase BL-AWAM-BASE = P7-BASE wave B, sub-phase B1; 13 Dec 2026).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E234.sql
-- SCHEMA-FIRST: read before writing: sql/phase23_settings.sql, the live snapshot of 8 Dec 2026 (setting_defs key PK, setting_values unique user_id+key, setting_versions, setting_schedules with the four states),
--   and HIS LIVE LOOK of 13 Dec 2026 (wave-b-look.sh): anon AND authenticated hold DELETE, INSERT, UPDATE, TRUNCATE on all four settings tables, one permissive own-rows policy each, no trigger, no schedule row waiting.
-- ADVANCE-RESEARCH: [BL-AWAM-BASE] wave B1. Web search of 13 Dec 2026 (result lists only, no page read, nothing quoted): compare-and-set configuration updates and automatic rollback. Taken as a design rule:
--   an automatic rollback may restore a value only while the value is still the one the schedule wrote; a due change is claimed by one statement so it can never apply twice. The numbers of the brakes are this file's own.
-- E-SERIES-READ: E223 (the walls: revoke, RESTRICTIVE deny policies, ENABLE ALWAYS truncate trigger, a guard that refuses a later GRANT), E225 (SHA-256 AND SHA-512 double chain, org_ledger_append225 for the install line),
--   E231 (doors answer refusals as data, selftest in a sub-block rolled back with its own SQLSTATE), E233 (a per-account event ledger checked by the database when a line is written, the install switch that lets the file repair a broken wall).
--
-- WHY (findings W1 to W8 of docs/claude/AWAM-WAVEB-B0-AUDIT-13DEC.md and his look):
--   W1 the old blast radius counted the people and mailboxes of the WHOLE platform; W3 a schedule accepted anything; W4 a scheduled change was applied only when somebody opened the page;
--   W5 the automatic rollback undid the person's LATER change; W6 two page opens could apply one schedule twice; W7 the value and its history were two statements; W8 no ledger;
--   and a signed-in person (or anon, by TRUNCATE) could write the settings tables directly, also setting_defs, the list every customer reads.
-- WHAT THIS FILE DOES (additive; no row of his is changed or removed by the install):
--   1. the client roles lose every write right on the four settings tables; RESTRICTIVE deny policies; truncate walls (ENABLE ALWAYS).
--   2. setting_events234: an append-only ledger per account, SHA-256 AND SHA-512 chain, every line checked by the database when it is written.
--   3. doors (service role only): setting_blast234, setting_simulate234, setting_write234, setting_drift234, setting_schedule_add234, setting_schedule_cancel234,
--      setting_schedule_list234 and the timer door setting_schedule_run234 (claims due rows, applies once, rolls back only an unchanged value).
--   4. a census, counts, a DDL guard, the install line on the E225 ledger, and a selftest that is rolled back.
-- Idempotent: safe to run twice.

do $sw$ begin perform set_config('anexo.e234_install', 'on', false); end $sw$;

do $pre$
declare t text;
begin
  foreach t in array array['setting_defs','setting_values','setting_versions','setting_schedules'] loop
    if to_regclass('public.' || t) is null then raise exception 'E234: public.% is missing (phase23); nothing was changed', t; end if;
  end loop;
end $pre$;

-- 0. columns the timer needs (additive)
alter table public.setting_schedules add column if not exists prev_value text;
alter table public.setting_schedules add column if not exists had_prev boolean;
alter table public.setting_schedules add column if not exists rollback_skipped_at timestamptz;
create index if not exists setting_schedules_due234 on public.setting_schedules (apply_at) where state = 'scheduled';
create index if not exists setting_schedules_back234 on public.setting_schedules (applied_at) where state = 'applied' and auto_rollback_minutes is not null and rollback_skipped_at is null;

-- 1. THE LEDGER
create table if not exists public.setting_events234 (
  user_id uuid not null,
  seq bigint not null,
  kind text not null check (kind in ('save','revert','schedule.add','schedule.cancel','schedule.apply','schedule.rollback','schedule.rollback_skipped','schedule.failed')),
  key text not null,
  detail jsonb not null default '{}'::jsonb,
  at timestamptz not null default now(),
  prev256 text not null, h256 text not null, prev512 text not null, h512 text not null,
  primary key (user_id, seq)
);
alter table public.setting_events234 enable row level security;
alter table public.setting_events234 force row level security;

create or replace function public.setting_event_text234(p_user uuid, p_seq bigint, p_kind text, p_key text, p_detail jsonb, p_at timestamptz) returns text
language sql immutable set search_path = public, pg_temp as $$
  select p_user::text || '|' || p_seq::text || '|' || p_kind || '|' || p_key || '|' || p_detail::text || '|' || to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')
$$;

create or replace function public.setting_event_guard234() returns trigger
language plpgsql set search_path = public, pg_temp as $$
declare t text; l record;
begin
  if tg_op <> 'INSERT' then raise exception 'E234: setting_events234 is append-only (% refused)', tg_op using errcode = '42501'; end if;
  select seq, h256, h512 into l from public.setting_events234 where user_id = new.user_id order by seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E234: ledger line out of order' using errcode = '23514'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then raise exception 'E234: ledger line does not follow the line before it' using errcode = '23514'; end if;
  t := public.setting_event_text234(new.user_id, new.seq, new.kind, new.key, new.detail, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E234: ledger line hashes are wrong' using errcode = '23514';
  end if;
  return new;
end $$;
drop trigger if exists setting_events_guard234 on public.setting_events234;
create trigger setting_events_guard234 before insert or update or delete on public.setting_events234 for each row execute function public.setting_event_guard234();
alter table public.setting_events234 enable always trigger setting_events_guard234;

create or replace function public.setting_event_add234(p_user uuid, p_kind text, p_key text, p_detail jsonb) returns bigint
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; v_seq bigint; v_at timestamptz := clock_timestamp(); t text; p256 text; p512 text; d jsonb := coalesce(p_detail, '{}'::jsonb);
begin
  perform pg_advisory_xact_lock(hashtextextended('setting_events234:' || p_user::text, 0));
  select seq, h256, h512 into l from public.setting_events234 where user_id = p_user order by seq desc limit 1;
  v_seq := coalesce(l.seq, 0) + 1; p256 := coalesce(l.h256, repeat('0', 64)); p512 := coalesce(l.h512, repeat('0', 128));
  t := public.setting_event_text234(p_user, v_seq, p_kind, p_key, d, v_at);
  insert into public.setting_events234 (user_id, seq, kind, key, detail, at, prev256, h256, prev512, h512)
  values (p_user, v_seq, p_kind, p_key, d, v_at, p256, encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex'), p512, encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex'));
  return v_seq;
end $$;

create or replace function public.setting_events_verify234(p_user uuid default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; u uuid := null; h256 text; h512 text; n bigint := 0; t text;
begin
  for r in select * from public.setting_events234 where p_user is null or user_id = p_user order by user_id, seq loop
    if u is distinct from r.user_id then u := r.user_id; h256 := repeat('0', 64); h512 := repeat('0', 128); end if;
    t := public.setting_event_text234(r.user_id, r.seq, r.kind, r.key, r.detail, r.at);
    if r.prev256 <> h256 or r.h256 <> encode(sha256(convert_to(r.prev256 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'seq', r.seq); end if;
    if r.prev512 <> h512 or r.h512 <> encode(sha512(convert_to(r.prev512 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'seq', r.seq); end if;
    h256 := r.h256; h512 := r.h512; n := n + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n);
end $$;

-- 2. PURE RULES
create or replace function public.setting_value_error234(p_kind text, p_options jsonb, p_value text) returns text
language plpgsql immutable set search_path = public, pg_temp as $$
begin
  if p_value is null then return 'value_required'; end if;
  if length(p_value) > 2000 then return 'value_too_long'; end if;
  if p_kind = 'toggle' and p_value not in ('true', 'false') then return 'toggle_needs_true_or_false'; end if;
  if p_kind = 'number' and p_value !~ '^-?[0-9]{1,15}(\.[0-9]{1,6})?$' then return 'number_required'; end if;
  if p_kind = 'choice' and jsonb_typeof(p_options) = 'array' and jsonb_array_length(p_options) > 0
     and not exists (select 1 from jsonb_array_elements(p_options) o where coalesce(o ->> 'value', o #>> '{}') = p_value) then return 'value_not_allowed'; end if;
  return null;
end $$;

create or replace function public.setting_company234(p_user uuid) returns uuid
language sql stable security definer set search_path = public, pg_temp as $$
  select m.org_id from public.org_members m where m.user_id = p_user and m.org_id is not null
     and coalesce(m.status::text, 'active') not in ('revoked', 'removed', 'suspended', 'left') order by m.created_at limit 1
$$;

-- 3. BLAST RADIUS: the caller's OWN company only (W1), plain English (W2)
create or replace function public.setting_blast234(p_user uuid, p_key text) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare d record; v_org uuid; m bigint := 0; b bigint := 0; a bigint := 0; w bigint; br jsonb := '[]'::jsonb;
begin
  select key, affects, reversible, risk_if_off into d from public.setting_defs where key = p_key;
  if not found then return jsonb_build_object('ok', false, 'error', 'unknown_setting'); end if;
  v_org := public.setting_company234(p_user);
  if v_org is not null then
    if 'members' = any (d.affects) then
      select count(*) into m from public.org_members x where x.org_id = v_org and coalesce(x.status::text, 'active') not in ('revoked', 'removed', 'suspended', 'left');
    end if;
    if 'mailboxes' = any (d.affects) and to_regclass('public.mailboxes') is not null then
      select count(*) into b from public.mailboxes x where x.org_id = v_org and x.active is not false;
    end if;
    if ('ai' = any (d.affects) or 'outbox' = any (d.affects)) and to_regclass('public.automation_rules') is not null then
      -- the table is looked up by name only when it exists (on the live database it does not): a cast of a missing name would stop the door
      if exists (select 1 from pg_attribute x join pg_class c on c.oid = x.attrelid where c.relnamespace = 'public'::regnamespace and c.relname = 'automation_rules' and x.attname = 'org_id' and not x.attisdropped) then
        execute 'select count(*) from public.automation_rules where org_id = $1' into a using v_org;
      end if;
    end if;
  end if;
  w := m + b + a;
  if not d.reversible then br := br || to_jsonb('This change cannot be undone.'::text); end if;
  if d.risk_if_off is not null and d.risk_if_off <> '' then br := br || to_jsonb(d.risk_if_off); end if;
  if 'compose' = any (d.affects) then br := br || to_jsonb('The checks before sending a message will change.'::text); end if;
  if 'outbox' = any (d.affects) then br := br || to_jsonb('Mail already waiting to be sent is affected.'::text); end if;
  return jsonb_build_object('ok', true, 'key', p_key, 'members_affected', m, 'mailboxes_affected', b, 'automations_affected', a,
    'severity', case when not d.reversible or w > 20 then 'high' when w > 0 then 'medium' else 'low' end, 'breaks', br, 'reversible', d.reversible);
end $$;

-- 4. SIMULATE: writes nothing
create or replace function public.setting_simulate234(p_user uuid, p_key text, p_value text) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare d record; w jsonb := '[]'::jsonb; e text; bl jsonb;
begin
  if coalesce(p_key, '') = '' then return jsonb_build_object('ok', false, 'error', 'key_required'); end if;
  select key, kind, options, recommended, reversible into d from public.setting_defs where key = p_key;
  if not found then return jsonb_build_object('ok', false, 'error', 'unknown_setting'); end if;
  e := public.setting_value_error234(d.kind, d.options, p_value);
  if e = 'toggle_needs_true_or_false' then w := w || to_jsonb('A switch takes only on or off.'::text);
  elsif e = 'number_required' then w := w || to_jsonb('A number is needed.'::text);
  elsif e = 'value_not_allowed' then w := w || to_jsonb('Allowed values: ' || (select string_agg(coalesce(o ->> 'value', o #>> '{}'), ', ') from jsonb_array_elements(d.options) o));
  elsif e is not null then w := w || to_jsonb('This value cannot be saved.'::text); end if;
  if d.recommended is not null and d.recommended is distinct from p_value then w := w || to_jsonb('This moves away from the recommended setting.'::text); end if;
  if not d.reversible then w := w || to_jsonb('This change cannot be undone, so Revert will not be available.'::text); end if;
  bl := public.setting_blast234(p_user, p_key) - 'ok';
  return jsonb_build_object('ok', jsonb_array_length(w) = 0, 'valid', e is null, 'warnings', w, 'blast', bl);
end $$;

-- 5. WRITE: value + history + ledger line in ONE transaction (W7, W8). p_value null = back to "not set" (the default applies).
create or replace function public.setting_write234(p_user uuid, p_key text, p_value text, p_reason text, p_by text, p_kind text default 'save') returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare d record; v_prev text; v_had boolean; e text; s record; v_by text := coalesce(nullif(p_by, ''), 'self');
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'unauthorized'); end if;
  if coalesce(p_key, '') = '' then return jsonb_build_object('ok', false, 'error', 'key_required'); end if;
  if p_kind not in ('save', 'revert', 'schedule.apply', 'schedule.rollback') then return jsonb_build_object('ok', false, 'error', 'bad_request'); end if;
  select * into d from public.setting_defs where key = p_key;
  if not found then return jsonb_build_object('ok', false, 'error', 'unknown_setting'); end if;
  if p_value is not null then
    e := public.setting_value_error234(d.kind, d.options, p_value);
    if e is not null then return jsonb_build_object('ok', false, 'error', e); end if;
  end if;
  perform pg_advisory_xact_lock(hashtextextended('setting_write234:' || p_user::text || ':' || p_key, 0));
  select value, true into v_prev, v_had from public.setting_values where user_id = p_user and key = p_key;
  v_had := coalesce(v_had, false);
  if p_value is null then
    delete from public.setting_values where user_id = p_user and key = p_key;
  else
    insert into public.setting_values (user_id, key, value, updated_at, updated_by) values (p_user, p_key, p_value, now(), v_by)
    on conflict (user_id, key) do update set value = excluded.value, updated_at = excluded.updated_at, updated_by = excluded.updated_by;
  end if;
  insert into public.setting_versions (user_id, key, from_value, to_value, changed_by, reason, blast)
  values (p_user, p_key, v_prev, p_value, v_by, left(p_reason, 500), jsonb_build_object('affects', to_jsonb(d.affects), 'reversible', d.reversible));
  perform public.setting_event_add234(p_user, p_kind, p_key, jsonb_build_object('by', v_by, 'had_value', v_had, 'now_set', p_value is not null,
    'from_sha256', case when v_prev is null then null else encode(sha256(convert_to(v_prev, 'UTF8')), 'hex') end,
    'to_sha256', case when p_value is null then null else encode(sha256(convert_to(p_value, 'UTF8')), 'hex') end));
  select value, updated_at, updated_by into s from public.setting_values where user_id = p_user and key = p_key;
  return jsonb_build_object('ok', true, 'had_prev', v_had, 'prev_value', v_prev,
    'def', jsonb_build_object('key', d.key, 'scope', d.scope, 'label', d.label, 'help', d.help, 'kind', d.kind, 'default_value', d.default_value, 'recommended', d.recommended, 'options', d.options),
    'saved', case when s is null then null else jsonb_build_object('key', p_key, 'value', s.value, 'updated_at', s.updated_at, 'updated_by', s.updated_by) end);
end $$;

-- 6. DRIFT (same formula as the old route, so the score does not jump)
create or replace function public.setting_drift234(p_user uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  with x as (
    select d.key, d.label, d.recommended,
      case when d.recommended is null then null
           when coalesce(v.value, d.default_value) is not distinct from d.recommended then 'aligned'
           when d.recommended = 'true' then 'risky' else 'loose' end as drift
    from public.setting_defs d left join public.setting_values v on v.user_id = p_user and v.key = d.key
  ), c as (select count(*) filter (where drift = 'aligned') a, count(*) filter (where drift = 'loose') l, count(*) filter (where drift = 'risky') r from x)
  select jsonb_build_object('score', case when a + l + r = 0 then 100 else greatest(0, round(((a + l * 0.5) / (a + l + r)) * 100))::int end,
    'aligned', a, 'loose', l, 'risky', r,
    'items', coalesce((select jsonb_agg(jsonb_build_object('key', key, 'label', label, 'drift', drift, 'recommended', recommended) order by key) from x where drift in ('loose', 'risky')), '[]'::jsonb)) from c
$$;

-- 7. SCHEDULES (W3: everything is checked and refused as data)
create or replace function public.setting_schedule_row234(s public.setting_schedules) returns jsonb
language sql immutable set search_path = public, pg_temp as $$
  select jsonb_build_object('id', s.id, 'key', s.key, 'to_value', s.to_value, 'apply_at', s.apply_at, 'auto_rollback_minutes', s.auto_rollback_minutes, 'state', s.state, 'requested_by', s.requested_by,
    'applied_at', s.applied_at, 'rolled_back_at', s.rolled_back_at, 'rollback_reason', s.rollback_reason)
$$;

create or replace function public.setting_schedule_add234(p_user uuid, p_key text, p_to text, p_apply_at text, p_rollback_minutes int) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare d record; e text; v_at timestamptz; s public.setting_schedules; n bigint;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'unauthorized'); end if;
  if coalesce(p_key, '') = '' or p_to is null or coalesce(p_apply_at, '') = '' then return jsonb_build_object('ok', false, 'error', 'key_to_value_apply_at_required'); end if;
  select * into d from public.setting_defs where key = p_key;
  if not found then return jsonb_build_object('ok', false, 'error', 'unknown_setting'); end if;
  e := public.setting_value_error234(d.kind, d.options, p_to);
  if e is not null then return jsonb_build_object('ok', false, 'error', e); end if;
  begin v_at := p_apply_at::timestamptz; exception when others then return jsonb_build_object('ok', false, 'error', 'bad_time'); end;
  if v_at < now() - interval '1 minute' then return jsonb_build_object('ok', false, 'error', 'time_in_the_past'); end if;
  if v_at > now() + interval '366 days' then return jsonb_build_object('ok', false, 'error', 'time_too_far'); end if;
  if p_rollback_minutes is not null then
    if p_rollback_minutes < 5 or p_rollback_minutes > 10080 then return jsonb_build_object('ok', false, 'error', 'rollback_minutes_out_of_range'); end if;
    if not d.reversible then return jsonb_build_object('ok', false, 'error', 'not_reversible'); end if;
  end if;
  perform pg_advisory_xact_lock(hashtextextended('setting_schedule234:' || p_user::text, 0));
  select count(*) into n from public.setting_schedules where user_id = p_user and state = 'scheduled';
  if n >= 50 then return jsonb_build_object('ok', false, 'error', 'too_many_scheduled'); end if;
  insert into public.setting_schedules (user_id, key, to_value, apply_at, auto_rollback_minutes, requested_by) values (p_user, p_key, p_to, v_at, p_rollback_minutes, 'self') returning * into s;
  perform public.setting_event_add234(p_user, 'schedule.add', p_key, jsonb_build_object('schedule', s.id, 'apply_at', v_at, 'rollback_minutes', p_rollback_minutes));
  return jsonb_build_object('ok', true, 'change', public.setting_schedule_row234(s));
end $$;

create or replace function public.setting_schedule_cancel234(p_user uuid, p_id uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare s public.setting_schedules;
begin
  if p_user is null or p_id is null then return jsonb_build_object('ok', false, 'error', 'id_required'); end if;
  update public.setting_schedules set state = 'cancelled' where id = p_id and user_id = p_user and state = 'scheduled' returning * into s;
  if not found then return jsonb_build_object('ok', false, 'error', 'not_scheduled'); end if;
  perform public.setting_event_add234(p_user, 'schedule.cancel', s.key, jsonb_build_object('schedule', s.id));
  return jsonb_build_object('ok', true, 'change', public.setting_schedule_row234(s));
end $$;

create or replace function public.setting_schedule_list234(p_user uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('changes', coalesce((select jsonb_agg(public.setting_schedule_row234(s) order by s.apply_at) from (select * from public.setting_schedules where user_id = p_user order by apply_at limit 100) s), '[]'::jsonb))
$$;

-- 8. THE TIMER DOOR (W4, W5, W6): called by the engine every half minute. One statement claims a row (SKIP LOCKED), so two callers never take the same one.
create or replace function public.setting_schedule_run234(p_limit int default 50) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare s public.setting_schedules; r jsonb; v_cur text; v_has boolean; n_app int := 0; n_back int := 0; n_skip int := 0; n_fail int := 0; lim int := least(greatest(coalesce(p_limit, 50), 1), 200);
begin
  for s in select * from public.setting_schedules where state = 'scheduled' and apply_at <= now() order by apply_at limit lim for update skip locked loop
    r := public.setting_write234(s.user_id, s.key, s.to_value, 'scheduled change', 'schedule', 'schedule.apply');
    if (r ->> 'ok')::boolean then
      update public.setting_schedules set state = 'applied', applied_at = now(), prev_value = r ->> 'prev_value', had_prev = (r ->> 'had_prev')::boolean where id = s.id;
      n_app := n_app + 1;
    else
      update public.setting_schedules set state = 'cancelled', rollback_reason = 'Not applied: ' || coalesce(r ->> 'error', 'refused') where id = s.id;
      perform public.setting_event_add234(s.user_id, 'schedule.failed', s.key, jsonb_build_object('schedule', s.id, 'error', r ->> 'error'));
      n_fail := n_fail + 1;
    end if;
  end loop;
  for s in select * from public.setting_schedules where state = 'applied' and auto_rollback_minutes is not null and rollback_skipped_at is null and applied_at is not null
             and applied_at + make_interval(mins => auto_rollback_minutes) <= now() order by applied_at limit lim for update skip locked loop
    select value, true into v_cur, v_has from public.setting_values where user_id = s.user_id and key = s.key;
    if coalesce(v_has, false) and v_cur is not distinct from s.to_value and s.had_prev is not null then
      r := public.setting_write234(s.user_id, s.key, case when s.had_prev then s.prev_value else null end, 'automatic rollback', 'auto-rollback', 'schedule.rollback');
      if (r ->> 'ok')::boolean then
        update public.setting_schedules set state = 'rolled_back', rolled_back_at = now(), rollback_reason = 'The rollback time passed.' where id = s.id;
        n_back := n_back + 1; continue;
      end if;
    end if;
    update public.setting_schedules set rollback_skipped_at = now(), rollback_reason = 'Not rolled back: the setting was changed again after this change was applied.' where id = s.id;
    perform public.setting_event_add234(s.user_id, 'schedule.rollback_skipped', s.key, jsonb_build_object('schedule', s.id));
    n_skip := n_skip + 1;
  end loop;
  return jsonb_build_object('ok', true, 'applied', n_app, 'rolled_back', n_back, 'rollback_skipped', n_skip, 'failed', n_fail);
end $$;

-- 9. THE WALL
create or replace function public.setting_truncate_wall234() returns trigger language plpgsql set search_path = public, pg_temp as $$
begin raise exception 'E234: % cannot be emptied', tg_table_name using errcode = '42501'; end $$;

do $wall$
declare t text; op text;
begin
  foreach t in array array['setting_defs','setting_values','setting_versions','setting_schedules','setting_events234'] loop
    execute format('revoke all on public.%I from anon', t);
    execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from authenticated', t);
    execute format('alter table public.%I enable row level security', t);
    foreach op in array array['insert','update','delete'] loop
      execute format('drop policy if exists deny_client_%s234 on public.%I', op, t);
      if op = 'insert' then execute format('create policy deny_client_%s234 on public.%I as restrictive for insert to anon, authenticated with check (false)', op, t);
      else execute format('create policy deny_client_%s234 on public.%I as restrictive for %s to anon, authenticated using (false)', op, t, op); end if;
    end loop;
    execute format('drop trigger if exists truncate_wall234 on public.%I', t);
    execute format('create trigger truncate_wall234 before truncate on public.%I for each statement execute function public.setting_truncate_wall234()', t);
    execute format('alter table public.%I enable always trigger truncate_wall234', t);
  end loop;
  revoke all on public.setting_events234 from authenticated;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    revoke update, delete, truncate, references, trigger on public.setting_events234 from service_role;
    grant select, insert on public.setting_events234 to service_role;
    drop policy if exists service_all234 on public.setting_events234;
    create policy service_all234 on public.setting_events234 for all to service_role using (true) with check (true);
  end if;
  execute 'drop policy if exists owner_all234 on public.setting_events234';
  execute format('create policy owner_all234 on public.setting_events234 for all to %I using (true) with check (true)', current_user);
end $wall$;

do $acl$
declare f text;
begin
  foreach f in array array['setting_event_add234(uuid,text,text,jsonb)','setting_events_verify234(uuid)','setting_company234(uuid)','setting_blast234(uuid,text)','setting_simulate234(uuid,text,text)',
    'setting_write234(uuid,text,text,text,text,text)','setting_drift234(uuid)','setting_schedule_add234(uuid,text,text,text,integer)','setting_schedule_cancel234(uuid,uuid)','setting_schedule_list234(uuid)','setting_schedule_run234(integer)'] loop
    execute format('revoke all on function public.%s from public', f);
    if exists (select 1 from pg_roles where rolname = 'anon') then execute format('revoke all on function public.%s from anon, authenticated', f); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') and f not like 'setting_event_add234%' then execute format('grant execute on function public.%s to service_role', f); end if;
  end loop;
end $acl$;

-- 10. CENSUS + COUNTS
create or replace function public.setting_wall_drift234() returns table (item text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'client write right: ' || g.grantee || ' ' || g.privilege_type || ' on ' || g.table_name from information_schema.role_table_grants g
   where g.table_schema = 'public' and g.table_name in ('setting_defs','setting_values','setting_versions','setting_schedules','setting_events234')
     and g.grantee in ('anon','authenticated') and (g.privilege_type in ('INSERT','UPDATE','DELETE','TRUNCATE','REFERENCES','TRIGGER') or g.grantee = 'anon')
  union all
  select 'row level security off: ' || c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname in ('setting_defs','setting_values','setting_versions','setting_schedules','setting_events234') and not c.relrowsecurity
  union all
  select 'deny policy missing: ' || t.n || ' ' || o.op from (values ('setting_defs'),('setting_values'),('setting_versions'),('setting_schedules'),('setting_events234')) t(n), (values ('insert'),('update'),('delete')) o(op)
   where not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t.n)::regclass and p.polname = 'deny_client_' || o.op || '234' and not p.polpermissive)
  union all
  select 'truncate wall missing or not ALWAYS: ' || t.n from (values ('setting_defs'),('setting_values'),('setting_versions'),('setting_schedules'),('setting_events234')) t(n)
   where not exists (select 1 from pg_trigger g where g.tgrelid = ('public.' || t.n)::regclass and g.tgname = 'truncate_wall234' and g.tgenabled = 'A')
  union all
  select 'ledger guard missing or not ALWAYS' where not exists (select 1 from pg_trigger g where g.tgrelid = 'public.setting_events234'::regclass and g.tgname = 'setting_events_guard234' and g.tgenabled = 'A')
$$;

create or replace function public.setting_counts234() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('ledger_lines', (select count(*) from public.setting_events234), 'scheduled', (select count(*) from public.setting_schedules where state = 'scheduled'),
    'overdue', (select count(*) from public.setting_schedules where state = 'scheduled' and apply_at < now() - interval '5 minutes'),
    'applied', (select count(*) from public.setting_schedules where state = 'applied'), 'rolled_back', (select count(*) from public.setting_schedules where state = 'rolled_back'))
$$;
revoke all on function public.setting_wall_drift234() from public;
revoke all on function public.setting_counts234() from public;
do $g$ begin
  if exists (select 1 from pg_roles where rolname = 'anon') then revoke all on function public.setting_wall_drift234() from anon, authenticated; revoke all on function public.setting_counts234() from anon, authenticated; end if;
  if exists (select 1 from pg_roles where rolname = 'service_role') then grant execute on function public.setting_wall_drift234() to service_role; grant execute on function public.setting_counts234() to service_role; end if;
end $g$;

-- 11. DDL GUARD: a later statement may not leave the wall open (the file itself runs with the install switch on)
create or replace function public.setting_guard234() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare v text;
begin
  if coalesce(current_setting('anexo.e234_install', true), '') = 'on' then return; end if;
  if to_regclass('public.setting_events234') is null or to_regprocedure('public.setting_write234(uuid,text,text,text,text,text)') is null
     or to_regprocedure('public.setting_schedule_run234(integer)') is null then
    raise exception 'E234 guard: a settings door or the ledger may not be dropped' using errcode = '42501';
  end if;
  select string_agg(item, '; ') into v from public.setting_wall_drift234();
  if v is not null then raise exception 'E234 guard: this statement would open the settings wall (%)', left(v, 300) using errcode = '42501'; end if;
  if position('setting_values' in pg_get_functiondef('public.setting_write234(uuid,text,text,text,text,text)'::regprocedure)) = 0
     or position('setting_event_add234' in pg_get_functiondef('public.setting_write234(uuid,text,text,text,text,text)'::regprocedure)) = 0 then
    raise exception 'E234 guard: setting_write234 must keep its ledger line' using errcode = '42501';
  end if;
end $$;
do $ev$
begin
  drop event trigger if exists setting_guard234;
  drop event trigger if exists setting_guard234_drop;
  create event trigger setting_guard234 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER', 'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION')
    execute function public.setting_guard234();
  create event trigger setting_guard234_drop on sql_drop execute function public.setting_guard234();
exception when insufficient_privilege then
  raise notice 'E234: the DDL guard needs the database owner; the walls and doors stand without it';
end $ev$;

-- 12. INSTALL LINE on the E225 governance ledger (once per content of the doors)
do $led$
declare v text;
begin
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise notice 'E234: E225 ledger not present, install line skipped'; return; end if;
  v := encode(sha512(convert_to(pg_get_functiondef('public.setting_write234(uuid,text,text,text,text,text)'::regprocedure) || pg_get_functiondef('public.setting_schedule_run234(integer)'::regprocedure), 'UTF8')), 'hex');
  if to_regclass('public.org_sys_ledger225') is not null and exists (select 1 from public.org_sys_ledger225 where kind = 'settings.install' and payload ->> 'sha512' = v) then return; end if;
  perform public.org_ledger_append225('settings.install', 'E234',
    jsonb_build_object('sha512', v, 'sha256', encode(sha256(convert_to(pg_get_functiondef('public.setting_write234(uuid,text,text,text,text,text)'::regprocedure), 'UTF8')), 'hex')));
exception when others then raise notice 'E234: install line not written (%), nothing else is affected', sqlerrm;
end $led$;

-- 13. SELFTEST (rolled back; asserted facts with refusals)
do $st$
declare u uuid := gen_random_uuid(); r jsonb; n int := 0; sid uuid; v text;
begin
  begin
    insert into public.setting_defs (key, scope, label, kind, default_value, recommended, affects, reversible) values
      ('selftest234.toggle', 'privacy', 'Selftest toggle', 'toggle', 'true', 'true', array['members'], true),
      ('selftest234.fixed', 'privacy', 'Selftest fixed', 'toggle', 'false', null, '{}', false);
    begin
      r := public.setting_write234(u, 'selftest234.toggle', 'false', 'selftest', 'self');
    exception when foreign_key_violation then
      raise notice 'E234 selftest: the live table needs a real account for a value row; data part skipped (walls and census are still checked)';
      raise exception using errcode = 'P0E34';
    end;
    assert (r ->> 'ok')::boolean and not (r ->> 'had_prev')::boolean, 'F1 a first save works and had no value before'; n := n + 1;
    assert (select count(*) from public.setting_versions where user_id = u) = 1 and (select count(*) from public.setting_events234 where user_id = u) = 1, 'F2 one history row and one ledger line'; n := n + 1;
    assert public.setting_write234(u, 'selftest234.toggle', 'maybe', null, 'self') ->> 'error' = 'toggle_needs_true_or_false', 'F3 REFUSAL: a switch takes only true or false'; n := n + 1;
    assert public.setting_write234(u, 'selftest234.nokey', 'true', null, 'self') ->> 'error' = 'unknown_setting', 'F4 REFUSAL: unknown setting'; n := n + 1;
    assert (select count(*) from public.setting_events234 where user_id = u) = 1, 'F5 a refused save writes nothing'; n := n + 1;
    r := public.setting_blast234(u, 'selftest234.toggle');
    assert (r ->> 'members_affected')::int = 0 and r ->> 'severity' = 'low', 'F6 a person without a company affects nobody (never the whole platform)'; n := n + 1;
    update public.setting_defs set affects = array['members','mailboxes','ai','outbox','compose'] where key = 'selftest234.fixed';
    assert (public.setting_blast234(u, 'selftest234.fixed') ->> 'ok')::boolean, 'F6b the blast radius answers for every kind of effect, also when a counted table does not exist'; n := n + 1;
    r := public.setting_simulate234(u, 'selftest234.fixed', 'true');
    assert not (r ->> 'ok')::boolean and (r ->> 'valid')::boolean and r -> 'warnings' ->> 0 like 'This change cannot be undone%', 'F7 simulate warns in plain English and writes nothing'; n := n + 1;
    assert (public.setting_drift234(u) ->> 'risky')::int >= 1, 'F8 drift sees the risky switch'; n := n + 1;
    assert public.setting_schedule_add234(u, 'selftest234.toggle', 'true', 'not a time', null) ->> 'error' = 'bad_time', 'F9 REFUSAL: a bad time'; n := n + 1;
    assert public.setting_schedule_add234(u, 'selftest234.toggle', 'true', (now() - interval '2 hours')::text, null) ->> 'error' = 'time_in_the_past', 'F10 REFUSAL: a time in the past'; n := n + 1;
    assert public.setting_schedule_add234(u, 'selftest234.toggle', 'true', (now() + interval '1 hour')::text, 2) ->> 'error' = 'rollback_minutes_out_of_range', 'F11 REFUSAL: rollback minutes'; n := n + 1;
    assert public.setting_schedule_add234(u, 'selftest234.fixed', 'true', (now() + interval '1 hour')::text, 30) ->> 'error' = 'not_reversible', 'F12 REFUSAL: no rollback for a change that cannot be undone'; n := n + 1;
    assert public.setting_schedule_add234(u, 'selftest234.toggle', 'x', (now() + interval '1 hour')::text, null) ->> 'error' = 'toggle_needs_true_or_false', 'F13 REFUSAL: a bad value'; n := n + 1;
    r := public.setting_schedule_add234(u, 'selftest234.toggle', 'true', now()::text, 5);
    assert (r ->> 'ok')::boolean, 'F14 a good schedule is taken'; sid := (r -> 'change' ->> 'id')::uuid; n := n + 1;
    r := public.setting_schedule_run234(10);
    assert (r ->> 'applied')::int >= 1 and (select state from public.setting_schedules where id = sid) = 'applied' and (select value from public.setting_values where user_id = u and key = 'selftest234.toggle') = 'true', 'F15 the timer applies a due change'; n := n + 1;
    assert (select count(*) from public.setting_versions where user_id = u and changed_by = 'schedule') = 1 and ((public.setting_schedule_run234(10)) ->> 'applied')::int = 0, 'F16 it is applied exactly once'; n := n + 1;
    update public.setting_schedules set applied_at = now() - interval '10 minutes' where id = sid;
    perform public.setting_write234(u, 'selftest234.toggle', 'false', 'later change by the person', 'self');
    r := public.setting_schedule_run234(10);
    assert (r ->> 'rollback_skipped')::int >= 1 and (select value from public.setting_values where user_id = u and key = 'selftest234.toggle') = 'false' and (select state from public.setting_schedules where id = sid) = 'applied', 'F17 REFUSAL: the rollback never undoes a later change of the person'; n := n + 1;
    r := public.setting_schedule_add234(u, 'selftest234.toggle', 'true', now()::text, 5); sid := (r -> 'change' ->> 'id')::uuid;
    perform public.setting_schedule_run234(10);
    update public.setting_schedules set applied_at = now() - interval '10 minutes' where id = sid;
    r := public.setting_schedule_run234(10);
    assert (r ->> 'rolled_back')::int >= 1 and (select value from public.setting_values where user_id = u and key = 'selftest234.toggle') = 'false' and (select state from public.setting_schedules where id = sid) = 'rolled_back', 'F18 an unchanged value is rolled back to exactly what it was'; n := n + 1;
    r := public.setting_schedule_add234(u, 'selftest234.toggle', 'true', (now() + interval '1 day')::text, null);
    assert (public.setting_schedule_cancel234(u, (r -> 'change' ->> 'id')::uuid) ->> 'ok')::boolean and public.setting_schedule_cancel234(u, (r -> 'change' ->> 'id')::uuid) ->> 'error' = 'not_scheduled', 'F19 cancel works once, the second is refused'; n := n + 1;
    assert public.setting_schedule_cancel234(gen_random_uuid(), sid) ->> 'error' = 'not_scheduled', 'F20 REFUSAL: another person cannot cancel'; n := n + 1;
    assert (public.setting_events_verify234(u) ->> 'ok')::boolean, 'F21 the ledger verifies (SHA-256 and SHA-512)'; n := n + 1;
    begin update public.setting_events234 set kind = 'save' where user_id = u; assert false, 'F22'; exception when insufficient_privilege then n := n + 1; end;
    begin delete from public.setting_events234 where user_id = u; assert false, 'F23'; exception when insufficient_privilege then n := n + 1; end;
    begin truncate public.setting_values; assert false, 'F24'; exception when insufficient_privilege then n := n + 1; end;
    select v2 into v from (select public.setting_write234(u, 'selftest234.toggle', null, 'unset', 'self', 'revert') ->> 'ok' v2) q;
    assert v = 'true' and not exists (select 1 from public.setting_values where user_id = u and key = 'selftest234.toggle'), 'F25 revert to not-set removes the value and keeps history'; n := n + 1;
    raise notice 'E234 selftest: % facts passed', n;
    raise exception using errcode = 'P0E34';
  exception when sqlstate 'P0E34' then null;
  end;
  select string_agg(item, '; ') into v from public.setting_wall_drift234();
  if v is not null then raise exception 'E234: the wall census is not empty: %', v; end if;
end $st$;

do $sw$ begin perform set_config('anexo.e234_install', 'off', false); end $sw$;
