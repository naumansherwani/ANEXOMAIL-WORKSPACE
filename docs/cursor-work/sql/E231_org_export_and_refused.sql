
-- E231 (phase BL-AWAM-ORG sub-phase ORG-S3, SIDE: AWAM main line; his 12 Dec 2026 19:55 PKT order: WRITE THE v4 DEMO AS REAL CODE, EDIT THE SQL THAT EXISTS WHEN IT IS 80 TO 99 PERCENT THE SAME, KEEP EVERYTHING ALREADY WRITTEN; his word: I DECIDE THE PATTERN).
-- =================================================================================================================================================================================
-- WHY AN EXTENSION AND NOT AN EDIT OF E224: E224 is installed on his live database next to E225. Its own selftest publishes a test head with the key "kid1", which E225 (the head key registry) now refuses, so running an EDITED E224 again on that database stops at its own selftest (found 12 Dec 2026 on a scratch copy built from the real files). E224 stays word for word; this file is the extension, as E219 to E221 were.
-- SCHEMA-FIRST: read before writing: E224 (org_audit_chain through org_chain_append, org_member_revoke224 and its insider brake, org_role224, org_writes_ok224, org_anomaly_open224, the append-only table pattern with ENABLE ALWAYS guards and forced RLS), E225 (org_ledger_append225: the system ledger with SHA-256 AND SHA-512), sql/phase64_org_audit_ledger.sql (org_chain_append, org_chain_verify), docs/claude/AWAM-ORG-FEATURE-CHECKLIST-11DEC.md ORG-136 and ORG-137.
-- E-SERIES-READ: E224 (the append-only table, the ENABLE ALWAYS guard, forced RLS and the rolled-back selftest pattern; the doors answer refusals as data), E225 (org_ledger_append225, the SHA-256 AND SHA-512 double chain used for the install line), E226 (the DDL guard as an event trigger that refuses an old body and a drop), E230 (a closed list kept in the database, one door, refusals as data, a census that must be empty).
-- ADVANCE-RESEARCH: [BL-AWAM-ORG] ORG-S3 v4 demo (docs/claude/anexomail-command-center/admin-desk/demo/AWAM-ORG-S3-DEMO-V4-PRESERVE-12DEC.html) and the research of 12 Dec 2026 (docs/claude/AWAM-ORG-AUDIT-WORLD-RESEARCH-12DEC.md): Microsoft Purview, Zoho Mail, Yandex 360 and DingTalk Yida export their logs but none of the pages read says that the export itself is a recorded line, that its hashes are kept so a changed chain is noticed, or that a download link expires with a hash check; DingTalk Yida expires links after 7 days and logs each export, Zoho offers password-protected and scheduled export, Yandex shows Success or Error and the address per event. This file takes: every export is a ledger line, the link expires, both hashes (SHA-256 AND SHA-512) are checked at every download, a changed chain is an alert, a burst limit, a closed filter list, a REFUSED line for the insider brake.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E231.sql
-- WHAT THIS FILE DOES (ORG-136 export, ORG-137 Success or Refused): (1) the insider brake of org_member_revoke224 also writes ONE line "refused:member.revoke" (at most one per person in ten minutes), so the ledger screen can show Success or Refused; the function is changed on its LIVE text and the file STOPS with a plain line if the body is not the one it understands;
--   (2) an export of the company's own ledger lines as CSV or JSON where the export is itself a chain line, the link expires (5 minutes to 24 hours), both hashes are kept and checked at every download, a person can make at most ten exports in ten minutes, the filter is a closed list, only an owner or an admin, and not while writes are switched off;
--   (3) a census that must be empty, a DDL guard that refuses an old body or a drop, an install line on the system ledger. Needs E224 (and uses E225 when it is there).

do $pre$
begin
  if to_regprocedure('public.org_member_revoke224(uuid, uuid, text, uuid, text)') is null or to_regprocedure('public.org_chain_append(text, text, text, text, uuid)') is null or to_regprocedure('public.org_role224(uuid, uuid)') is null then
    raise exception 'E231 needs E224 first (org_member_revoke224, org_role224, org_chain_append); run the SQL line again after it';
  end if;
end
$pre$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE REFUSED LINE. The live body of org_member_revoke224 gets one more statement before it answers revoke_burst. Idempotent; refuses to guess when the body is another one.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $patch$
declare src text; anchor text := 'return jsonb_build_object(''ok'', false, ''error'', ''revoke_burst'');'; ins text;
begin
  src := pg_get_functiondef('public.org_member_revoke224(uuid, uuid, text, uuid, text)'::regprocedure);
  if position('refused:member.revoke' in src) > 0 then
    return;
  end if;
  if (length(src) - length(replace(src, anchor, ''))) / length(anchor) <> 1 then
    raise exception 'E231: org_member_revoke224 is not the body this file understands (the answer revoke_burst is not there exactly once); nothing was changed';
  end if;
  ins := E'-- ORG-S3 (E231): a REFUSED action is a line on the chain too (at most one per person in ten minutes), so the ledger screen can show Success or Refused.\n'
      || E'    if not exists (select 1 from public.org_audit_chain c where c.org_id is not distinct from p_org and c.action = ''refused:member.revoke'' and c.actor = who and c.created_at > clock_timestamp() - interval ''10 minutes'') then\n'
      || E'      perform public.org_chain_append(who, ''refused:member.revoke'', ''revoke_burst'', p_ip, p_org);\n'
      || E'    end if;\n    ';
  execute replace(src, anchor, ins || anchor);
end
$patch$;

create table if not exists public.org_exports231 (
  id          uuid primary key default gen_random_uuid(),
  org_id      uuid not null,
  actor       text not null check (btrim(actor) <> ''),
  format      text not null check (format in ('csv', 'json')),
  filter      jsonb not null,
  up_to_seq   bigint not null check (up_to_seq > 0),
  row_count   integer not null check (row_count > 0),
  sha256      text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  sha512      text not null check (sha512 ~ '^[0-9a-f]{128}$'),
  line_seq    bigint not null check (line_seq > up_to_seq),
  created_at  timestamptz not null default clock_timestamp(),
  expires_at  timestamptz not null,
  check (expires_at > created_at and expires_at <= created_at + interval '24 hours 1 minute')
);
create index if not exists org_exports231_org_idx on public.org_exports231 (org_id, created_at desc);

create or replace function public.org_exports_frozen231() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  raise exception 'org_exports231 is append-only (% blocked)', tg_op using errcode = '42501';
end;
$$;
drop trigger if exists org_exports_no_change231 on public.org_exports231;
create trigger org_exports_no_change231 before update or delete on public.org_exports231 for each row execute function public.org_exports_frozen231();
drop trigger if exists org_exports_no_truncate231 on public.org_exports231;
create trigger org_exports_no_truncate231 before truncate on public.org_exports231 for each statement execute function public.org_exports_frozen231();
alter table public.org_exports231 enable always trigger org_exports_no_change231;
alter table public.org_exports231 enable always trigger org_exports_no_truncate231;
alter table public.org_exports231 enable row level security;
alter table public.org_exports231 force row level security;
revoke all on public.org_exports231 from public, anon, authenticated;
grant select, insert on public.org_exports231 to service_role;
revoke update, delete, truncate, references, trigger on public.org_exports231 from service_role;
drop policy if exists org_exports231_service on public.org_exports231;
do $$ begin execute format('create policy org_exports231_service on public.org_exports231 for all to service_role, %I using (true) with check (true)', current_user); end $$;

-- the kind of a chain line, in the words of the screen (a closed list; anything else is 'other')
create or replace function public.org_export_kind231(p_action text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select case
    when p_action in ('member.revoke', 'refused:member.revoke') then 'member_revokes'
    when starts_with(p_action, 'policy.') then 'policy_changes'
    when starts_with(p_action, 'session.') then 'session_kills'
    when starts_with(p_action, 'break_glass.') then 'break_glass'
    when starts_with(p_action, 'mailbox.') then 'mailboxes'
    when starts_with(p_action, 'export.') then 'exports'
    when starts_with(p_action, 'staff.access:') then 'staff_access'
    when p_action = 'risk.scan' then 'scans'
    else 'other' end;
$$;

-- the filter, checked against the closed list; the answer is the normalised filter or {"error":"bad_input"}
create or replace function public.org_export_filter231(p_filter jsonb) returns jsonb
language plpgsql stable set search_path = public, pg_temp as $$
declare f jsonb := coalesce(p_filter, '{}'::jsonb); k jsonb; kinds text[] := array[]::text[]; x text; res text; q text; t1 timestamptz; t2 timestamptz;
begin
  if jsonb_typeof(f) <> 'object' then return jsonb_build_object('error', 'bad_input'); end if;
  k := coalesce(f -> 'kinds', '[]'::jsonb);
  if jsonb_typeof(k) <> 'array' or jsonb_array_length(k) > 12 then return jsonb_build_object('error', 'bad_input'); end if;
  for x in select jsonb_array_elements_text(k) loop
    if x not in ('member_revokes', 'policy_changes', 'session_kills', 'break_glass', 'mailboxes', 'exports', 'staff_access', 'scans') then return jsonb_build_object('error', 'bad_input'); end if;
    kinds := array_append(kinds, x);
  end loop;
  res := lower(coalesce(f ->> 'result', 'all'));
  if res not in ('all', 'ok', 'refused') then return jsonb_build_object('error', 'bad_input'); end if;
  q := btrim(coalesce(f ->> 'q', ''));
  if char_length(q) > 200 then return jsonb_build_object('error', 'bad_input'); end if;
  begin
    t1 := nullif(f ->> 'from', '')::timestamptz; t2 := nullif(f ->> 'to', '')::timestamptz;
  exception when others then return jsonb_build_object('error', 'bad_input'); end;
  if t1 is not null and t2 is not null and t1 > t2 then return jsonb_build_object('error', 'bad_input'); end if;
  return jsonb_build_object('kinds', to_jsonb(kinds), 'result', res, 'q', q, 'from', t1, 'to', t2);
end;
$$;

-- the lines of one export, in order. No LIKE pattern: the search text is looked up with strpos, so % and _ are plain characters.
create or replace function public.org_export_rows231(p_org uuid, p_upto bigint, p_f jsonb)
returns table (seq bigint, at timestamptz, actor text, action text, target text, ip text, hash text, result text, kind text)
language sql stable set search_path = public, pg_temp as $$
  select c.seq, c.created_at, c.actor, c.action, c.target, c.ip, c.hash,
         case when starts_with(c.action, 'refused:') then 'refused' else 'ok' end, public.org_export_kind231(c.action)
    from public.org_audit_chain c
   where c.org_id is not distinct from p_org and c.seq <= p_upto
     and (jsonb_array_length(p_f -> 'kinds') = 0 or public.org_export_kind231(c.action) = any (array(select jsonb_array_elements_text(p_f -> 'kinds'))))
     and (p_f ->> 'result' = 'all' or p_f ->> 'result' = case when starts_with(c.action, 'refused:') then 'refused' else 'ok' end)
     and (coalesce(p_f ->> 'q', '') = '' or strpos(lower(concat_ws(' ', c.actor, c.action, c.target, c.seq::text)), lower(p_f ->> 'q')) > 0)
     and (p_f ->> 'from' is null or c.created_at >= (p_f ->> 'from')::timestamptz)
     and (p_f ->> 'to' is null or c.created_at <= (p_f ->> 'to')::timestamptz)
   order by c.seq;
$$;

-- the canonical text that both hashes are taken over: one line per entry, fields joined by |, time in UTC
create or replace function public.org_export_text231(p_org uuid, p_upto bigint, p_f jsonb) returns text
language sql stable set search_path = public, pg_temp as $$
  select coalesce(string_agg(concat_ws('|', r.seq::text, to_char(r.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), r.actor, r.action, coalesce(r.target, ''), coalesce(r.ip, ''), r.result, r.hash), E'\n' order by r.seq), '')
    from public.org_export_rows231(p_org, p_upto, p_f) r;
$$;

-- MAKE an export: one chain line, one append-only row, hashes of the canonical text, a link that expires
create or replace function public.org_export_make231(p_org uuid, p_actor uuid, p_actor_label text, p_format text, p_filter jsonb, p_ip text default null, p_ttl_minutes integer default 120) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  a text; f jsonb; v_up bigint; v_n integer; v_txt text; v_id uuid := gen_random_uuid(); v_line bigint; burst integer; exp timestamptz;
  ttl integer := greatest(5, least(1440, coalesce(p_ttl_minutes, 120))); who text := coalesce(nullif(p_actor_label, ''), p_actor::text); fmt text := lower(btrim(coalesce(p_format, ''))); h256 text; h512 text;
begin
  if p_org is null or p_actor is null then return jsonb_build_object('ok', false, 'error', 'bad_input'); end if;
  perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || p_org::text, 0));
  if fmt not in ('csv', 'json') then return jsonb_build_object('ok', false, 'error', 'bad_format'); end if;
  a := public.org_role224(p_org, p_actor);
  if a is null or a not in ('owner', 'admin') then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  if not public.org_writes_ok224(p_org) then return jsonb_build_object('ok', false, 'error', 'org_writes_disabled'); end if;
  f := public.org_export_filter231(p_filter);
  if f ? 'error' then return jsonb_build_object('ok', false, 'error', 'bad_input'); end if;
  select count(*) into burst from public.org_audit_chain c where c.org_id is not distinct from p_org and c.action = 'export.make' and c.actor = who and c.created_at > clock_timestamp() - interval '10 minutes';
  if burst >= 10 then return jsonb_build_object('ok', false, 'error', 'export_burst'); end if;
  select max(c.seq) into v_up from public.org_audit_chain c where c.org_id = p_org;
  if v_up is null then return jsonb_build_object('ok', false, 'error', 'nothing_to_export'); end if;
  select count(*) into v_n from public.org_export_rows231(p_org, v_up, f);
  if v_n = 0 then return jsonb_build_object('ok', false, 'error', 'nothing_to_export'); end if;
  -- at most 5,000 lines in one file: the signed answer of the Rust engine has a 4 MiB limit, and a bigger file would come back unsigned as Data unavailable; the screen asks for a narrower filter
  if v_n > 5000 then return jsonb_build_object('ok', false, 'error', 'too_many_lines', 'rows', v_n); end if;
  v_txt := public.org_export_text231(p_org, v_up, f);
  h256 := encode(sha256(convert_to(v_txt, 'UTF8')), 'hex'); h512 := encode(sha512(convert_to(v_txt, 'UTF8')), 'hex');
  exp := clock_timestamp() + make_interval(mins => ttl);
  v_line := public.org_chain_append(who, 'export.make', format('%s | %s | %s lines | up to line %s | sha256 %s', v_id, fmt, v_n, v_up, left(h256, 16)), p_ip, p_org);
  insert into public.org_exports231 (id, org_id, actor, format, filter, up_to_seq, row_count, sha256, sha512, line_seq, expires_at) values (v_id, p_org, who, fmt, f, v_up, v_n, h256, h512, v_line, exp);
  return jsonb_build_object('ok', true, 'id', v_id, 'format', fmt, 'rows', v_n, 'up_to_seq', v_up, 'sha256', h256, 'sha512', h512, 'expires_at', exp, 'line_seq', v_line);
end;
$$;

-- FETCH an export while its link lives: the same lines again, only if both hashes still match
create or replace function public.org_export_fetch231(p_org uuid, p_actor uuid, p_id uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare a text; e public.org_exports231; v_txt text; rws jsonb;
begin
  if p_org is null or p_actor is null or p_id is null then return jsonb_build_object('ok', false, 'error', 'bad_input'); end if;
  a := public.org_role224(p_org, p_actor);
  if a is null or a not in ('owner', 'admin') then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  select * into e from public.org_exports231 x where x.id = p_id and x.org_id = p_org;
  if not found then return jsonb_build_object('ok', false, 'error', 'export_not_found'); end if;
  if e.expires_at <= clock_timestamp() then return jsonb_build_object('ok', false, 'error', 'expired'); end if;
  v_txt := public.org_export_text231(p_org, e.up_to_seq, e.filter);
  if encode(sha256(convert_to(v_txt, 'UTF8')), 'hex') <> e.sha256 or encode(sha512(convert_to(v_txt, 'UTF8')), 'hex') <> e.sha512 then
    perform public.org_anomaly_open224(p_org, 'export_changed', 'high', e.actor, format('An export (line %s) no longer matches the chain: its lines were changed after it was made.', e.line_seq));
    return jsonb_build_object('ok', false, 'error', 'export_changed');
  end if;
  select coalesce(jsonb_agg(jsonb_build_object('seq', r.seq, 'at', to_char(r.at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), 'actor', r.actor, 'action', r.action, 'target', r.target, 'ip', r.ip, 'result', r.result, 'kind', r.kind, 'hash', r.hash) order by r.seq), '[]'::jsonb)
    into rws from public.org_export_rows231(p_org, e.up_to_seq, e.filter) r;
  return jsonb_build_object('ok', true, 'id', e.id, 'format', e.format, 'rows_count', e.row_count, 'rows', rws, 'sha256', e.sha256, 'sha512', e.sha512, 'expires_at', e.expires_at, 'line_seq', e.line_seq);
end;
$$;

-- RIGHTS: the two doors for the service role only; the four helpers for nobody (the doors run them as the owner)
do $$
declare f text;
begin
  foreach f in array array['org_export_make231(uuid, uuid, text, text, jsonb, text, integer)', 'org_export_fetch231(uuid, uuid, uuid)'] loop
    execute format('revoke all on function public.%s from public, anon, authenticated', f);
    execute format('grant execute on function public.%s to service_role', f);
  end loop;
  foreach f in array array['org_export_kind231(text)', 'org_export_filter231(jsonb)', 'org_export_rows231(uuid, bigint, jsonb)', 'org_export_text231(uuid, bigint, jsonb)', 'org_exports_frozen231()'] loop
    execute format('revoke all on function public.%s from public, anon, authenticated, service_role', f);
  end loop;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 18b. LIVE SHAPE REPAIR OF THE KILL SWITCH (12 Dec 2026). Found on his server by org-export-look.sh: every Org write door (and so "Make the file") stopped with
--      "column s.value does not exist". public.org_switches already existed there in an OLDER shape, so E224's "create table if not exists" did nothing and its
--      org_writes_ok224 asked for a column the live table does not have. Two repairs, both safe to run again: (1) the table gets the key and value columns the Lovable code,
--      the Rust mail gate and E224 all read (old rows are filled from an old column when one is found); (2) org_writes_ok224 no longer names any column of that table:
--      it reads the row as JSON, so NO shape of the table can ever stop a door again. The meaning is unchanged: no switch row, or a value that is not a clear "off", = writes allowed.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $$
declare c text; has_key boolean; has_val boolean;
begin
  if to_regclass('public.org_switches') is null then
    create table public.org_switches (key text primary key, value jsonb, updated_at timestamptz not null default now());
    alter table public.org_switches enable row level security;
    revoke all on public.org_switches from anon, authenticated;
  end if;
  select exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'org_switches' and column_name = 'key'),
         exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'org_switches' and column_name = 'value') into has_key, has_val;
  if not has_key then
    alter table public.org_switches add column key text;
    foreach c in array array['name', 'switch', 'switch_key', 'code', 'flag', 'id'] loop
      if exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'org_switches' and column_name = c) then
        execute format('update public.org_switches set key = %I::text where key is null', c); exit;
      end if;
    end loop;
  end if;
  if not has_val then
    alter table public.org_switches add column value jsonb;
    foreach c in array array['enabled', 'is_enabled', 'on', 'state', 'val', 'setting'] loop
      if exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'org_switches' and column_name = c) then
        execute format('update public.org_switches set value = to_jsonb(%I) where value is null', c); exit;
      end if;
    end loop;
  end if;
  -- the upsert of the switch (on conflict (key)) needs key to be unique; duplicates from an old shape are left alone and only reported
  if not exists (select 1 from pg_index i join pg_attribute a on a.attrelid = i.indrelid and a.attnum = any (i.indkey) where i.indrelid = 'public.org_switches'::regclass and i.indisunique and i.indnatts = 1 and a.attname = 'key') then
    if exists (select 1 from public.org_switches where key is not null group by key having count(*) > 1) then
      raise notice 'E231: org_switches holds the same key twice, so no unique index was made on key (the doors still read the first row)';
    else
      create unique index if not exists org_switches_key_uq231 on public.org_switches (key);
    end if;
  end if;
end $$;

create or replace function public.org_writes_ok224(p_org uuid) returns boolean
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare j jsonb; v jsonb; w text;
begin
  -- the row is read as JSON: this body names no column of org_switches, so an old or a future shape of the table can never raise here
  begin
    select to_jsonb(s) into j from public.org_switches s where to_jsonb(s) ->> 'key' = 'org_writes_enabled' limit 1;
  exception when undefined_table then j := null;
  end;
  v := j -> 'value';
  if v is not null and v <> 'null'::jsonb and not (v = 'true'::jsonb or v = '"true"'::jsonb or coalesce(case when jsonb_typeof(v) = 'object' then v ->> 'enabled' end, '') = 'true') then
    return false;
  end if;
  if to_regclass('public.organisations') is not null then
    execute 'select to_jsonb(o) ->> ''writes_enabled'' from public.organisations o where o.id = $1' into w using p_org;
    if w is not null and lower(w) in ('false', 'f', '0') then
      return false;
    end if;
  end if;
  return true;
end;
$$;

-- asserted facts of the repair (they write nothing): the helper answers on this table, a missing row means allowed, and its body names no column of the switch table
do $$
declare ok boolean; src text;
begin
  ok := public.org_writes_ok224(gen_random_uuid());
  if ok is null then raise exception 'E231 selftest: org_writes_ok224 gave no answer'; end if;
  select p.prosrc into src from pg_proc p where p.proname = 'org_writes_ok224' and p.pronamespace = 'public'::regnamespace;
  if src like '%s.value%' or src like '%s.key%' then raise exception 'E231 selftest: org_writes_ok224 still names a column of org_switches'; end if;
  if not exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'org_switches' and column_name = 'value')
     or not exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'org_switches' and column_name = 'key') then
    raise exception 'E231 selftest: org_switches has no key or no value column after the repair';
  end if;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 19. SELFTEST OF PART 3 (rolled back). Refusals first, then a good export, its link, its hashes, the reverse tests (a changed hash, an expired link), the burst limit and the refused line.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $$
declare
  o uuid := gen_random_uuid(); own uuid := gen_random_uuid(); mem uuid := gen_random_uuid(); xs uuid[] := array[gen_random_uuid(), gen_random_uuid(), gen_random_uuid(), gen_random_uuid(), gen_random_uuid(), gen_random_uuid(), gen_random_uuid()];
  r jsonb; seeded boolean := true; i integer; eid uuid; n1 bigint; n2 bigint; sa text; cnt integer; ok boolean;
begin
  begin
    begin
      insert into public.org_members (org_id, user_id, email, role, status) values (o, own, 'own@selftest.invalid', 'owner', 'active'), (o, mem, 'mem@selftest.invalid', 'member', 'active');
      for i in 1..7 loop insert into public.org_members (org_id, user_id, email, role, status) values (o, xs[i], 'x' || i || '@selftest.invalid', 'member', 'active'); end loop;
    exception when foreign_key_violation or not_null_violation or check_violation or undefined_column or datatype_mismatch or invalid_text_representation or unique_violation then
      seeded := false;
      raise notice 'E231 selftest: fake rows refused by this schema (%): the export doors are checked by CHECK_E231 only', sqlerrm;
    end;
    if seeded then
      -- refusals on an empty chain
      r := public.org_export_make231(o, own, 'own', 'csv', '{}'::jsonb, null); if (r ->> 'error') is distinct from 'nothing_to_export' then raise exception 'E231 selftest: an empty chain exported: %', r; end if;
      perform public.org_chain_append('own', 'policy.enable', 'p1', '198.51.100.7', o);
      perform public.org_chain_append('other', 'refused:member.revoke', 'revoke_burst', '198.51.100.7', o);
      perform public.org_chain_append('own', 'session.kill', 's1', null, o);
      r := public.org_export_make231(o, own, 'own', 'xlsx', '{}'::jsonb, null); if (r ->> 'error') is distinct from 'bad_format' then raise exception 'E231 selftest: a bad format was accepted: %', r; end if;
      r := public.org_export_make231(o, mem, 'mem', 'csv', '{}'::jsonb, null); if (r ->> 'error') is distinct from 'forbidden' then raise exception 'E231 selftest: a plain member exported: %', r; end if;
      r := public.org_export_make231(o, gen_random_uuid(), 'nobody', 'csv', '{}'::jsonb, null); if (r ->> 'error') is distinct from 'forbidden' then raise exception 'E231 selftest: a stranger exported: %', r; end if;
      r := public.org_export_make231(o, own, 'own', 'csv', '{"kinds":["nope"]}'::jsonb, null); if (r ->> 'error') is distinct from 'bad_input' then raise exception 'E231 selftest: an unknown kind was accepted: %', r; end if;
      r := public.org_export_make231(o, own, 'own', 'csv', '{"result":"maybe"}'::jsonb, null); if (r ->> 'error') is distinct from 'bad_input' then raise exception 'E231 selftest: an unknown result was accepted: %', r; end if;
      r := public.org_export_make231(o, own, 'own', 'csv', '{"from":"not a day"}'::jsonb, null); if (r ->> 'error') is distinct from 'bad_input' then raise exception 'E231 selftest: a bad day was accepted: %', r; end if;
      r := public.org_export_make231(o, own, 'own', 'csv', jsonb_build_object('q', repeat('a', 201)), null); if (r ->> 'error') is distinct from 'bad_input' then raise exception 'E231 selftest: a 201 character search was accepted: %', r; end if;
      r := public.org_export_make231(o, own, 'own', 'csv', '{"q":"%"}'::jsonb, null); if (r ->> 'error') is distinct from 'nothing_to_export' then raise exception 'E231 selftest: the percent sign acted as a wild card: %', r; end if;
      -- a good export
      n1 := (select count(*) from public.org_audit_chain c where c.org_id = o);
      r := public.org_export_make231(o, own, 'own', 'json', '{}'::jsonb, '198.51.100.7', 60);
      if not (r ->> 'ok')::boolean or (r ->> 'rows')::int <> 3 or (r ->> 'sha256') !~ '^[0-9a-f]{64}$' or (r ->> 'sha512') !~ '^[0-9a-f]{128}$' or (r ->> 'line_seq')::bigint <> n1 + 1 then raise exception 'E231 selftest: good export: %', r; end if;
      eid := (r ->> 'id')::uuid;
      if (select count(*) from public.org_audit_chain c where c.org_id = o and c.action = 'export.make') <> 1 then raise exception 'E231 selftest: the export is not exactly one chain line'; end if;
      select (x.ok) into ok from public.org_chain_verify(o) x; if not ok then raise exception 'E231 selftest: the chain does not verify after an export'; end if;
      r := public.org_export_fetch231(o, own, eid);
      if not (r ->> 'ok')::boolean or jsonb_array_length(r -> 'rows') <> 3 or (r #>> '{rows,1,result}') <> 'refused' or (r #>> '{rows,0,kind}') <> 'policy_changes' then raise exception 'E231 selftest: fetch: %', r; end if;
      r := public.org_export_fetch231(o, mem, eid); if (r ->> 'error') is distinct from 'forbidden' then raise exception 'E231 selftest: a member fetched an export: %', r; end if;
      r := public.org_export_fetch231(o, own, gen_random_uuid()); if (r ->> 'error') is distinct from 'export_not_found' then raise exception 'E231 selftest: unknown export: %', r; end if;
      r := public.org_export_fetch231(gen_random_uuid(), own, eid); if (r ->> 'error') is not null and (r ->> 'error') not in ('forbidden', 'export_not_found') then raise exception 'E231 selftest: an export opened for another company: %', r; end if;
      if coalesce((public.org_export_fetch231(gen_random_uuid(), own, eid) ->> 'ok')::boolean, false) then raise exception 'E231 selftest: an export opened for another company'; end if;
      -- filters
      r := public.org_export_make231(o, own, 'own', 'csv', '{"result":"refused"}'::jsonb, null); if not (r ->> 'ok')::boolean or (r ->> 'rows')::int <> 1 then raise exception 'E231 selftest: refused filter: %', r; end if;
      r := public.org_export_make231(o, own, 'own', 'csv', '{"kinds":["session_kills","policy_changes"],"result":"ok"}'::jsonb, null); if not (r ->> 'ok')::boolean or (r ->> 'rows')::int <> 2 then raise exception 'E231 selftest: kind filter: %', r; end if;
      r := public.org_export_make231(o, own, 'own', 'csv', '{"q":"198.51"}'::jsonb, null); if (r ->> 'error') is distinct from 'nothing_to_export' then raise exception 'E231 selftest: the search looked into the address column: %', r; end if;
      -- append-only
      begin update public.org_exports231 set row_count = 99 where id = eid; raise exception 'E231 selftest: an export row could be changed'; exception when insufficient_privilege then null; end;
      -- REVERSE TESTS (the guard is switched off inside this rolled-back block only): a changed hash is noticed and opens an alert; an expired link is refused
      alter table public.org_exports231 disable trigger org_exports_no_change231;
      update public.org_exports231 set sha256 = repeat('0', 64) where id = eid;
      r := public.org_export_fetch231(o, own, eid); if (r ->> 'error') is distinct from 'export_changed' then raise exception 'E231 selftest: a changed hash was not noticed: %', r; end if;
      if not exists (select 1 from public.org_anomalies a where a.org_id = o and a.kind = 'export_changed' and a.state = 'open') then raise exception 'E231 selftest: no alert for a changed export'; end if;
      update public.org_exports231 set expires_at = clock_timestamp() - interval '1 second', created_at = clock_timestamp() - interval '2 hours' where id = eid;
      r := public.org_export_fetch231(o, own, eid); if (r ->> 'error') is distinct from 'expired' then raise exception 'E231 selftest: an expired link opened: %', r; end if;
      alter table public.org_exports231 enable always trigger org_exports_no_change231;
      -- the size limit: more than 5,000 matching lines is refused with the count, nothing is written
      n1 := (select count(*) from public.org_audit_chain c where c.org_id = o);
      for i in 1..5001 loop perform public.org_chain_append('bulk', 'policy.enable', 'p' || i, null, o); end loop;
      r := public.org_export_make231(o, own, 'own', 'csv', '{"kinds":["policy_changes"]}'::jsonb, null); if (r ->> 'error') is distinct from 'too_many_lines' or (r ->> 'rows')::int < 5001 then raise exception 'E231 selftest: more than 5,000 lines were not refused: %', r; end if;
      if (select count(*) from public.org_audit_chain c where c.org_id = o) <> n1 + 5001 then raise exception 'E231 selftest: a refused export wrote a line'; end if;
      -- the burst limit: ten exports in ten minutes, the eleventh is refused
      select count(*) into cnt from public.org_audit_chain c where c.org_id = o and c.action = 'export.make' and c.actor = 'own';
      for i in cnt + 1 .. 10 loop r := public.org_export_make231(o, own, 'own', 'csv', '{"kinds":["session_kills"]}'::jsonb, null); if not (r ->> 'ok')::boolean then raise exception 'E231 selftest: export % of 10: %', i, r; end if; end loop;
      r := public.org_export_make231(o, own, 'own', 'csv', '{"kinds":["session_kills"]}'::jsonb, null); if (r ->> 'error') is distinct from 'export_burst' then raise exception 'E231 selftest: the eleventh export in ten minutes was not refused: %', r; end if;
      -- the refused line of the insider brake: five revokes pass, the sixth and the seventh are refused, and only ONE refused line is written
      for i in 1..5 loop r := public.org_member_revoke224(o, own, 'own', xs[i], null); if not (r ->> 'ok')::boolean then raise exception 'E231 selftest: revoke %: %', i, r; end if; end loop;
      r := public.org_member_revoke224(o, own, 'own', xs[6], null); if (r ->> 'error') is distinct from 'revoke_burst' then raise exception 'E231 selftest: the sixth revoke was not refused: %', r; end if;
      r := public.org_member_revoke224(o, own, 'own', xs[7], null); if (r ->> 'error') is distinct from 'revoke_burst' then raise exception 'E231 selftest: the seventh revoke was not refused: %', r; end if;
      if (select count(*) from public.org_audit_chain c where c.org_id = o and c.action = 'refused:member.revoke' and c.actor = 'own' and c.target = 'revoke_burst') <> 1 then
        raise exception 'E231 selftest: two refused revokes must leave exactly ONE refused line per ten minutes (parity with the old refusal: the answer is still revoke_burst and the alert is still opened)';
      end if;
      if (select count(*) from public.org_anomalies a where a.org_id = o and a.kind = 'revoke_burst' and a.state = 'open') < 1 then raise exception 'E231 selftest: the refused revoke no longer opens the alert (parity with E224)'; end if;
      select (x.ok) into ok from public.org_chain_verify(o) x; if not ok then raise exception 'E231 selftest: the chain does not verify at the end'; end if;
    end if;
    raise exception 'E231_SELFTEST_ROLLBACK';
  exception when others then
    if sqlerrm <> 'E231_SELFTEST_ROLLBACK' then raise; end if;
  end;
end $$;


-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 20. CENSUS (must be empty): an export whose chain lines no longer give its hashes. The chain is append-only, so one row here means someone changed a line after an export was made.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_export_drift231() returns table (export_id uuid, org_id uuid, line_seq bigint)
language sql stable security definer set search_path = public, pg_temp as $$
  select e.id, e.org_id, e.line_seq
    from (select * from public.org_exports231 order by created_at desc limit 1000) e
   where encode(sha256(convert_to(public.org_export_text231(e.org_id, e.up_to_seq, e.filter), 'UTF8')), 'hex') <> e.sha256
      or encode(sha512(convert_to(public.org_export_text231(e.org_id, e.up_to_seq, e.filter), 'UTF8')), 'hex') <> e.sha512;
$$;
revoke all on function public.org_export_drift231() from public, anon, authenticated;
grant execute on function public.org_export_drift231() to service_role;

-- a RESTRICTIVE policy on top of the missing grants: even a later permissive policy for a client role can not open the table
do $rp$ begin
  drop policy if exists org_exports231_deny_clients on public.org_exports231;
  create policy org_exports231_deny_clients on public.org_exports231 as restrictive for all to anon, authenticated using (false) with check (false);
end $rp$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 21. THE DDL GUARD (the E226 pattern): an old body of the export doors or of the revoke door, or a drop of the table or a door, is refused.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_export_guard231() returns event_trigger
language plpgsql set search_path = public, pg_temp as $$
declare r record; pr record;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'function' and (r.object_identity like 'public.org_export_make231(%' or r.object_identity like 'public.org_export_fetch231(%'))
         or (r.object_type = 'table' and r.object_identity = 'public.org_exports231') then
        raise exception 'E231 guard: % may not be dropped (the export ledger is walled); disable the event trigger org_export_guard231 on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
  else
    for r in select objid from pg_event_trigger_ddl_commands() where object_type = 'function' loop
      select p.proname, p.prosrc, p.prosecdef, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
      if pr.nspname = 'public' and pr.proname = 'org_export_make231' and (pr.prosrc not like '%org_chain_append%' or pr.prosrc not like '%export_burst%' or not pr.prosecdef) then
        raise exception 'E231 guard: org_export_make231 must stay a security definer door that writes the chain line and keeps the burst limit' using errcode = '42501';
      end if;
      if pr.nspname = 'public' and pr.proname = 'org_export_fetch231' and (pr.prosrc not like '%export_changed%' or pr.prosrc not like '%sha512%') then
        raise exception 'E231 guard: org_export_fetch231 must keep the SHA-256 AND SHA-512 check of every download' using errcode = '42501';
      end if;
      if pr.nspname = 'public' and pr.proname = 'org_member_revoke224' and pr.prosrc not like '%refused:member.revoke%' then
        raise exception 'E231 guard: org_member_revoke224 must keep the refused line of the insider brake (run E231 again after an older body)' using errcode = '42501';
      end if;
    end loop;
  end if;
end;
$$;
do $guard$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'org_export_guard231') then
      create event trigger org_export_guard231 on ddl_command_end when tag in ('CREATE FUNCTION', 'ALTER FUNCTION') execute function public.org_export_guard231();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'org_export_guard231_drop') then
      create event trigger org_export_guard231_drop on sql_drop execute function public.org_export_guard231();
    end if;
  exception when insufficient_privilege then
    raise notice 'E231: the database owner cannot create event triggers here; the table walls stand, the DDL guard is not armed';
  end;
end
$guard$;
revoke all on function public.org_export_guard231() from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 22. THE INSTALL LINE on the system ledger of E225 (SHA-256 AND SHA-512 double chain): which body of the export door is running. Only when E225 is there, and once per body.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $led$
declare h text;
begin
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null then return; end if;
  select encode(sha256(convert_to(p.prosrc || (select q.prosrc from pg_proc q where q.proname = 'org_export_fetch231'), 'UTF8')), 'hex') into h from pg_proc p where p.proname = 'org_export_make231';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'org.export.install' and l.payload ->> 'doors_sha256' = h) then
    perform public.org_ledger_append225('org.export.install', 'E231', jsonb_build_object('doors_sha256', h, 'doors', 'org_export_make231 and org_export_fetch231'));
  end if;
end
$led$;
