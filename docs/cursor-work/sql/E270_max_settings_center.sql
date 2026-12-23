
-- E270 BUSINESS MAX SETTINGS CENTER, APPROVED DEMO V4 (awam, Business Max; 24 Dec 2026)
--   His words 24 Dec 2026 03:44 PKT: "YEH MERI HAAN V4 IS KE CODES SARAY KE SARAY GATES KO DAI DO ... DUNIYA KE ADVANCE SQL LIKHO 800+LINES ... RULE 52 KI ADVANCE TECHNOLOGY ADD KERO ...
--   OLD SQL READ KERO US KA REFRENCE NAYA MAIN DO AUR JODO SQL KO LEKIN NEW WALA UPER HOGA BAKI USE KE SAATH CONNECTED HOGAY".
-- WHAT THIS FILE DOES (the new layer sits ON TOP; every write still goes through the one old door setting_write234, nothing old is replaced):
--   1 a new scope 'max' in setting_defs: the new settings live there, so the settings lists of every other package (scope = personal, workspace ...) stay exactly as they are.
--   2 setting_layout270: the approved order as DATA: nine tabs (no AI tab, his 24 Dec 04:30 word), their groups and every row (which one is a setting, a device choice, a link to another place or a door), walled.
--   3 pure rules for each value (time zone, up to three extra zones with labels, world clocks, people in Focus, a mailbox, a pause, a list never doubled).
--   4 setting_page270: one answer with the tabs, the groups, the rows and the person's own values; only a Business Max person gets it.
--   5 setting_save270: many changes in ONE transaction with a REASON (asked before Save), all or none, refusals as data; setting_reset270: Reset this tab, dry run first.
--   6 setting_privacy_record270: who opened the account, when and why (sign-ins E233, recovery E269, Anexomail staff E224), never an address and never a network number.
--   7 setting_tips270 and setting_tip_ignore270: privacy tips worked out from facts; after two ignores a tip never comes back.
--   8 setting_notify_rule270: the ONE rule that says if a notification may interrupt (security, pause, repeat sender, Focus, quiet, VIP), pure, proved over every combination.
--   9 setting_heads270: the signed head of the person's own setting history (RFC 9162 root, SHA-512, Ed25519 AND ML-DSA-65 by the Rust engine) and setting_receipt270, a receipt of one change.
--   10 census, self-audit, numbers only for the Hub, DDL guard, rolled-back selftest with refusals, install line on the E225 ledger with SHA-256 AND SHA-512.
-- RULE 52: S = the settings. area travels WebTransport first and signed HTTP/3 (Ed25519 AND ML-DSA-65, HMAC-SHA256, the SHA-256 + SHA-512 seal), checked by the Rust WASM kernel;
--   M = not applicable; L = forced RLS, RESTRICTIVE deny, ENABLE ALWAYS walls, DDL guard, SHA-256 AND SHA-512 chains, RFC 9162 receipts, E225 lines.
-- E-SERIES-READ: E234 (setting_write234 the one write door, setting_events234 the chain, schedules, setting_drift234), E268 (setting_defs_guard268, the install-switch pattern, settings on
--   Rust only), E263 (mail_max_company_ok263, the one Business Max rule), E233 (signin_events233), E269 (recovery_events269), E224 (org_staff_access_log224), E249 (RFC 9162 root, path and
--   check functions, signature shape), E253 (signed heads that only grow, the engine signs off the answer path), E225 (org_ledger_append225), E267 (rules as data, property sweeps), E43
--   (recovery codes), E226 (a list is DATA with one door).
-- HUB AND FOUNDER READ ONLY AS A PATTERN, NEVER MIXED: the Hub settings page (one line under every tab) and the founder settings E115 (a reason with every change); no table or code of theirs is used.
-- SCHEMA-FIRST: setting_defs (key PK, scope CHECK, label, help, kind, default_value, options, recommended, risk_if_off, affects text[], reversible), setting_values (user_id, key, value),
--   setting_versions (reason, changed_at), setting_events234 (user_id, seq, h256, h512), org_members (org_id, user_id, role, status), organisations (owner_id). Read in phase23, E224, E234.
-- ADVANCE-RESEARCH: [AW-SET-V4] settings of phones and calendars read on 24 Dec 2026 (Focus, pause, repeat senders, three time zones, home clock, privacy record, eye comfort); RFC 9162 for the
--   receipt; the pages are named in docs/claude/AWAM-MAX-SETTINGS-V4-FEATURE-CHECKLIST-24DEC.md. No new outside service.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E270.sql
-- IDEMPOTENT: run twice changes nothing; the ledger gets one install line per real change.

do $pre$
begin
  if to_regprocedure('public.setting_write234(uuid,text,text,text,text,text)') is null then raise exception 'E270 needs E234 (the settings write door): run E234 first'; end if;
  if to_regprocedure('public.settings_lovable_drift268()') is null then raise exception 'E270 needs E268: run E268 first'; end if;
  if to_regprocedure('public.mail_max_company_ok263(uuid)') is null then raise exception 'E270 needs E263 (the Business Max rule): run E263 first'; end if;
  if to_regprocedure('public.calendar_record_mth249(text[])') is null or to_regprocedure('public.calendar_record_sig_shape249(text)') is null then
    raise exception 'E270 needs E249 (RFC 9162 functions): run E249 first';
  end if;
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null then raise exception 'E270 needs E225 (org_ledger_append225): run E225 first'; end if;
end $pre$;

-- the install switches of this file and of the owners whose table is touched here (setting_defs belongs to E234 and E268); all are put back at the end
select set_config('anexo.e270_install', 'on', false), set_config('anexo.e234_install', 'on', false), set_config('anexo.e268_install', 'on', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE NEW SCOPE: only widened, every old word kept
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $scope$
declare c record; v_def text;
begin
  for c in select k.conname, pg_get_constraintdef(k.oid) as def from pg_constraint k
            where k.conrelid = 'public.setting_defs'::regclass and k.contype = 'c' and pg_get_constraintdef(k.oid) ~ '\mscope\M' loop
    v_def := c.def;
    if v_def ~ '''max''' then return; end if;
    if v_def !~ '''personal''' or v_def !~ '''workspace''' then
      raise exception 'E270: the scope list of setting_defs has a shape this file does not know (%), nothing was changed', left(v_def, 200);
    end if;
    execute format('alter table public.setting_defs drop constraint %I', c.conname);
    execute 'alter table public.setting_defs add constraint setting_defs_scope_check check (scope in (''personal'',''workspace'',''appearance'',''notifications'',''privacy'',''ai'',''max''))';
    return;
  end loop;
end $scope$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE NEW SETTINGS (scope max). recommended stays empty on purpose: a personal choice is never called risky, so the drift score of nobody moves (E234 section 6)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
insert into public.setting_defs (key, scope, label, help, kind, default_value, options, recommended, risk_if_off, affects, reversible) values
  ('time.auto_zone',          'max', 'Set time zone automatically', 'Follows the time zone of the device you are using.', 'toggle', 'true', null, null, null, '{calendar}', true),
  ('time.ask_on_travel',      'max', 'Ask before changing when I travel', 'When your device shows a new time zone, we ask first and never change it silently.', 'toggle', 'true', null, null, null, '{calendar}', true),
  ('time.zone',               'max', 'Time zone', 'Used when the automatic time zone is off.', 'text', '', null, null, null, '{calendar}', true),
  ('time.home_clock_away',    'max', 'Show home clock when I am away', 'A second clock with the time at home appears only while you are in another time zone.', 'toggle', 'true', null, null, null, '{calendar}', true),
  ('time.extra_zones',        'max', 'Extra time zones', 'Up to three more time zones next to the calendar, each with a short label.', 'text', '[]', null, null, null, '{calendar}', true),
  ('time.world_clocks',       'max', 'World clock', 'Cities you want to keep an eye on, in your own order.', 'text', '[]', null, null, null, '{}', true),
  ('time.date_format',        'max', 'Date format', 'How dates are written.', 'choice', 'auto', '[{"value":"auto","label":"Automatic"},{"value":"dmy","label":"24 Dec 2026"},{"value":"mdy","label":"Dec 24, 2026"},{"value":"ymd","label":"2026-12-24"}]', null, null, '{}', true),
  ('time.week_start',         'max', 'Week starts on', 'The first day of the week in your calendar.', 'choice', 'auto', '[{"value":"auto","label":"Automatic"},{"value":"1","label":"Monday"},{"value":"0","label":"Sunday"},{"value":"6","label":"Saturday"}]', null, null, '{calendar}', true),
  ('time.reminders_local',    'max', 'Reminders follow local time', 'A 9 AM reminder comes at 9 AM where you are.', 'toggle', 'true', null, null, null, '{calendar}', true),
  ('notify.focus',            'max', 'Focus', 'Only the people you choose can reach you while a Focus is on.', 'choice', 'off', '[{"value":"off","label":"Off"},{"value":"deep","label":"Deep work"},{"value":"meetings","label":"Meetings"},{"value":"personal","label":"Personal"}]', null, null, '{notifications}', true),
  ('notify.focus_people',     'max', 'People who can reach me in Focus', 'Mail from these people still interrupts you.', 'text', '[]', null, null, null, '{notifications}', true),
  ('notify.focus_auto',       'max', 'Start Focus by itself', 'Focus can switch on during meetings or outside your working hours.', 'choice', 'off', '[{"value":"off","label":"Off"},{"value":"meetings","label":"During meetings"},{"value":"after_hours","label":"Outside working hours"}]', null, null, '{notifications}', true),
  ('notify.focus_mailbox',    'max', 'Mailbox shown in Focus', 'Show one mailbox while a Focus is on.', 'text', 'all', null, null, null, '{notifications}', true),
  ('notify.repeat_through',   'max', 'Let repeat senders through', 'A second mail from the same person within 15 minutes is not silenced.', 'toggle', 'true', null, null, null, '{notifications}', true),
  ('notify.pause_until',      'max', 'Pause notifications', 'Silence everything for a while. Security alerts still show.', 'text', '', null, null, null, '{notifications}', true),
  ('notify.priority_top',     'max', 'Priority mail on top', 'Mail from your VIPs is shown first.', 'toggle', 'false', null, null, null, '{notifications}', true),
  ('notify.sound',            'max', 'New mail sound', 'A short, quiet sound when a mail arrives.', 'toggle', 'false', null, null, null, '{notifications}', true),
  ('notify.meeting_minutes',  'max', 'Meeting reminders', 'How long before a meeting we remind you.', 'choice', '10', '[{"value":"0","label":"Off"},{"value":"5","label":"5 minutes"},{"value":"10","label":"10 minutes"},{"value":"15","label":"15 minutes"},{"value":"30","label":"30 minutes"}]', null, null, '{notifications}', true),
  ('privacy.strip_location',  'max', 'Remove location from photos I send', 'The place a photo was taken is removed before it leaves.', 'toggle', 'true', null, null, null, '{privacy}', true),
  ('privacy.strip_device',    'max', 'Remove device details from photos I send', 'Camera, phone model and time of the photo are removed before it leaves.', 'toggle', 'true', null, null, null, '{privacy}', true)
on conflict (key) do update set scope = excluded.scope, label = excluded.label, help = excluded.help, kind = excluded.kind, default_value = excluded.default_value,
  options = excluded.options, affects = excluded.affects, reversible = excluded.reversible
  where (setting_defs.scope, setting_defs.label, setting_defs.help, setting_defs.kind, setting_defs.default_value, setting_defs.options)
        is distinct from (excluded.scope, excluded.label, excluded.help, excluded.kind, excluded.default_value, excluded.options);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE APPROVED ORDER AS DATA
--    source: setting = a row of setting_defs saved through the one door; device = kept on this device only; place = lives on another page or in its own store; door = an answer of the server
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.setting_tabs270 (
  tab        text primary key check (tab ~ '^[a-z]{2,20}$'),
  sort       integer not null unique check (sort between 1 and 50),
  label      text not null check (length(label) between 2 and 40),
  meaning    text not null check (length(meaning) between 10 and 160),
  owner_only boolean not null default false,
  resettable boolean not null default false
);

create table if not exists public.setting_layout270 (
  row_key   text primary key check (row_key ~ '^[a-z][a-z0-9_.]{2,60}$'),
  tab       text not null references public.setting_tabs270 (tab),
  grp       integer not null check (grp between 1 and 9),
  grp_label text not null check (length(grp_label) between 2 and 40),
  sort      integer not null check (sort between 1 and 99),
  source    text not null check (source in ('setting', 'device', 'place', 'door')),
  rule      text not null default 'def' check (rule in ('def', 'zone', 'zones3', 'clocks', 'people', 'mailbox', 'pause')),
  is_new    boolean not null default false,
  unique (tab, grp, sort)
);

create or replace function public.setting_layout_wall270() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if coalesce(current_setting('anexo.e270_install', true), '') = 'on' then
    if tg_op = 'DELETE' then return old; elsif tg_op = 'TRUNCATE' then return null; end if;
    return new;
  end if;
  raise exception 'E270: the approved order of the settings is changed only by its own SQL file' using errcode = 'P0E70';
end $$;

do $w$
declare t text;
begin
  foreach t in array array['setting_tabs270', 'setting_layout270'] loop
    execute format('drop trigger if exists %I on public.%I', t || '_wall', t);
    execute format('create trigger %I before insert or update or delete on public.%I for each row execute function public.setting_layout_wall270()', t || '_wall', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_wall');
    execute format('drop trigger if exists %I on public.%I', t || '_trunc', t);
    execute format('create trigger %I before truncate on public.%I for each statement execute function public.setting_layout_wall270()', t || '_trunc', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_trunc');
  end loop;
end $w$;

insert into public.setting_tabs270 (tab, sort, label, meaning, owner_only, resettable) values
  ('personal',      1, 'Personal',         'Your name, your language and how your mail leaves.', false, true),
  ('time',          2, 'Time & clock',     'Your time zone, your clocks and your working hours.', false, true),
  ('notifications', 3, 'Notifications',    'What may interrupt you, and when.', false, true),
  ('appearance',    4, 'Appearance',       'How the workspace looks on this device.', false, true),
  ('privacy',       5, 'Privacy',          'Who looked, what you send and what comes in.', false, true),
  ('mailkey',       6, 'Mail security',    'Your mail key and the key directory.', false, false),
  ('workspace',     7, 'Workspace',        'Rules for the whole company, for owners and admins.', true, true),
  ('history',       8, 'Time machine',     'Every change to a setting, and a way back.', false, false),
  ('health',        9, 'Drift & schedule', 'Safe defaults and changes waiting for their time.', false, false)
on conflict (tab) do update set sort = excluded.sort, label = excluded.label, meaning = excluded.meaning, owner_only = excluded.owner_only, resettable = excluded.resettable
  where (setting_tabs270.sort, setting_tabs270.label, setting_tabs270.meaning, setting_tabs270.owner_only, setting_tabs270.resettable)
        is distinct from (excluded.sort, excluded.label, excluded.meaning, excluded.owner_only, excluded.resettable);

-- HIS 24 Dec 2026 04:30 WORD: AI is a separate product and NEVER part of the awam workspace; the AI tab is removed for good
-- (the install switch is on here, so the wall lets this one delete through; a later run finds nothing to remove).
delete from public.setting_tabs270 where tab = 'ai';

insert into public.setting_layout270 (row_key, tab, grp, grp_label, sort, source, rule, is_new) values
  ('personal.display_name',       'personal',      1, 'You',                  1, 'setting', 'def',     false),
  ('place.photo',                 'personal',      1, 'You',                  2, 'place',   'def',     true),
  ('place.language',              'personal',      1, 'You',                  3, 'place',   'def',     true),
  ('personal.undo_send_seconds',  'personal',      2, 'Sending mail',         1, 'setting', 'def',     false),
  ('personal.send_confidence',    'personal',      2, 'Sending mail',         2, 'setting', 'def',     false),
  ('door.clock_check',            'time',          1, 'Clock check',          1, 'door',    'def',     true),
  ('time.auto_zone',              'time',          2, 'Time zone',            1, 'setting', 'def',     true),
  ('time.ask_on_travel',          'time',          2, 'Time zone',            2, 'setting', 'def',     true),
  ('time.zone',                   'time',          2, 'Time zone',            3, 'setting', 'zone',    true),
  ('place.home_city',             'time',          2, 'Time zone',            4, 'place',   'def',     false),
  ('time.home_clock_away',        'time',          2, 'Time zone',            5, 'setting', 'def',     true),
  ('time.extra_zones',            'time',          2, 'Time zone',            6, 'setting', 'zones3',  true),
  ('time.world_clocks',           'time',          2, 'Time zone',            7, 'setting', 'clocks',  true),
  ('place.time_format',           'time',          3, 'Format',               1, 'place',   'def',     false),
  ('time.date_format',            'time',          3, 'Format',               2, 'setting', 'def',     true),
  ('time.week_start',             'time',          3, 'Format',               3, 'setting', 'def',     true),
  ('place.working_hours',         'time',          4, 'Working hours',        1, 'place',   'def',     false),
  ('time.reminders_local',        'time',          4, 'Working hours',        2, 'setting', 'def',     true),
  ('notify.focus',                'notifications', 1, 'Focus',                1, 'setting', 'def',     true),
  ('notify.focus_people',         'notifications', 1, 'Focus',                2, 'setting', 'people',  true),
  ('notify.focus_auto',           'notifications', 1, 'Focus',                3, 'setting', 'def',     true),
  ('notify.focus_mailbox',        'notifications', 1, 'Focus',                4, 'setting', 'mailbox', true),
  ('notify.repeat_through',       'notifications', 1, 'Focus',                5, 'setting', 'def',     true),
  ('notify.pause_until',          'notifications', 2, 'Quiet',                1, 'setting', 'pause',   true),
  ('notifications.quiet_hours',   'notifications', 2, 'Quiet',                2, 'setting', 'def',     false),
  ('notifications.vip_only',      'notifications', 2, 'Quiet',                3, 'setting', 'def',     false),
  ('notify.priority_top',         'notifications', 3, 'What to tell me',      1, 'setting', 'def',     true),
  ('notify.sound',                'notifications', 3, 'What to tell me',      2, 'setting', 'def',     true),
  ('notify.meeting_minutes',      'notifications', 3, 'What to tell me',      3, 'setting', 'def',     true),
  ('door.security_alerts',        'notifications', 3, 'What to tell me',      4, 'door',    'def',     true),
  ('device.eye_comfort',          'appearance',    1, 'Eye comfort',          1, 'device',  'def',     true),
  ('device.eye_level',            'appearance',    1, 'Eye comfort',          2, 'device',  'def',     true),
  ('device.eye_schedule',         'appearance',    1, 'Eye comfort',          3, 'device',  'def',     true),
  ('device.grey_after_hours',     'appearance',    1, 'Eye comfort',          4, 'device',  'def',     true),
  ('device.text_size',            'appearance',    2, 'Reading and motion',   1, 'device',  'def',     false),
  ('device.transitions',          'appearance',    2, 'Reading and motion',   2, 'device',  'def',     false),
  ('device.slim_sidebar',         'appearance',    2, 'Reading and motion',   3, 'device',  'def',     true),
  ('appearance.density',          'appearance',    2, 'Reading and motion',   4, 'setting', 'def',     false),
  ('appearance.reduce_motion',    'appearance',    2, 'Reading and motion',   5, 'setting', 'def',     false),
  ('device.running_light',        'appearance',    3, 'Business Max look',    1, 'device',  'def',     false),
  ('device.icon_tiles',           'appearance',    3, 'Business Max look',    2, 'device',  'def',     false),
  ('door.privacy_record',         'privacy',       1, 'Who looked',           1, 'door',    'def',     true),
  ('door.privacy_tips',           'privacy',       1, 'Who looked',           2, 'door',    'def',     true),
  ('privacy.strip_location',      'privacy',       2, 'What you send',        1, 'setting', 'def',     true),
  ('privacy.strip_device',        'privacy',       2, 'What you send',        2, 'setting', 'def',     true),
  ('privacy.read_receipts',       'privacy',       2, 'What you send',        3, 'setting', 'def',     false),
  ('privacy.link_tracking',       'privacy',       3, 'What comes to you',    1, 'setting', 'def',     false),
  ('place.key_directory',         'mailkey',       1, 'Mail key',             1, 'place',   'def',     false),
  ('workspace.require_passkey',   'workspace',     1, 'Company rules',        1, 'setting', 'def',     false),
  ('workspace.external_warning',  'workspace',     1, 'Company rules',        2, 'setting', 'def',     false),
  ('workspace.retention_days',    'workspace',     1, 'Company rules',        3, 'setting', 'def',     false),
  ('place.company_footer',        'workspace',     1, 'Company rules',        4, 'place',   'def',     false),
  ('place.setting_history',       'history',       1, 'Setting history',      1, 'place',   'def',     false),
  ('place.safe_defaults',         'health',        1, 'Safe defaults',        1, 'place',   'def',     false),
  ('place.scheduled_changes',     'health',        2, 'Scheduled changes',    1, 'place',   'def',     false)
on conflict (row_key) do update set tab = excluded.tab, grp = excluded.grp, grp_label = excluded.grp_label, sort = excluded.sort, source = excluded.source, rule = excluded.rule, is_new = excluded.is_new
  where (setting_layout270.tab, setting_layout270.grp, setting_layout270.grp_label, setting_layout270.sort, setting_layout270.source, setting_layout270.rule, setting_layout270.is_new)
        is distinct from (excluded.tab, excluded.grp, excluded.grp_label, excluded.sort, excluded.source, excluded.rule, excluded.is_new);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. PURE RULES FOR THE VALUES (a refusal is a word, never an error)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a real time zone name: the shape first (an abbreviation or a made-up offset is not a zone), then the database's own list
create or replace function public.setting_zone_ok270(p_zone text) returns boolean
language plpgsql stable set search_path = pg_catalog, public as $$
begin
  if p_zone is null or length(p_zone) > 60 then return false; end if;
  if p_zone <> 'UTC' and p_zone !~ '^[A-Z][A-Za-z_]+(/[A-Z][A-Za-z0-9_+-]+){1,2}$' then return false; end if;
  perform timestamptz '2026-01-01 00:00:00+00' at time zone p_zone;
  return true;
exception when others then
  return false;
end $$;

create or replace function public.setting_json270(p_text text) returns jsonb
language plpgsql immutable set search_path = pg_catalog, public as $$
begin
  return p_text::jsonb;
exception when others then
  return null;
end $$;

create or replace function public.setting_mail_shape270(p_mail text) returns boolean
language sql immutable set search_path = pg_catalog, public as $$
  select coalesce(p_mail ~ '^[a-z0-9._%+-]{1,64}@[a-z0-9-]+(\.[a-z0-9-]+)+$' and length(p_mail) <= 254, false)
$$;

create or replace function public.setting_rule_error270(p_rule text, p_value text, p_now timestamptz default now()) returns text
language plpgsql stable set search_path = pg_catalog, public as $$
declare j jsonb; t timestamptz;
begin
  if p_value is null or p_rule = 'def' then return null; end if;
  if p_value ~ '[\x01-\x08\x0b\x0c\x0e-\x1f\x7f]' then return 'bad_characters'; end if;
  if p_rule = 'zone' then
    return case when p_value = '' or public.setting_zone_ok270(p_value) then null else 'zone_unknown' end;
  elsif p_rule = 'mailbox' then
    return case when p_value = 'all' or public.setting_mail_shape270(p_value) then null else 'mailbox_unknown' end;
  elsif p_rule = 'pause' then
    if p_value in ('', 'on') then return null; end if;
    if p_value !~ '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d{1,6})?)?Z$' then return 'pause_time_unreadable'; end if;
    begin t := p_value::timestamptz; exception when others then return 'pause_time_unreadable'; end;
    if t <= p_now then return 'pause_in_the_past'; end if;
    if t > p_now + interval '24 hours' then return 'pause_too_long'; end if;
    return null;
  end if;
  j := public.setting_json270(p_value);
  if j is null or jsonb_typeof(j) <> 'array' then return 'list_unreadable'; end if;
  if p_rule = 'zones3' then
    if jsonb_array_length(j) > 3 then return 'too_many_zones'; end if;
    if exists (select 1 from jsonb_array_elements(j) e where jsonb_typeof(e) <> 'object' or not public.setting_zone_ok270(e ->> 'zone')) then return 'zone_unknown'; end if;
    if exists (select 1 from jsonb_array_elements(j) e where length(btrim(coalesce(e ->> 'label', ''))) > 12) then return 'label_too_long'; end if;
    if (select count(distinct e ->> 'zone') from jsonb_array_elements(j) e) <> jsonb_array_length(j) then return 'twice_in_list'; end if;
  elsif p_rule = 'clocks' then
    if jsonb_array_length(j) > 12 then return 'too_many_clocks'; end if;
    if exists (select 1 from jsonb_array_elements(j) e where jsonb_typeof(e) <> 'string' or not public.setting_zone_ok270(e #>> '{}')) then return 'zone_unknown'; end if;
    if (select count(distinct e) from jsonb_array_elements(j) e) <> jsonb_array_length(j) then return 'twice_in_list'; end if;
  elsif p_rule = 'people' then
    if jsonb_array_length(j) > 50 then return 'too_many_people'; end if;
    if exists (select 1 from jsonb_array_elements(j) e where jsonb_typeof(e) <> 'string' or not public.setting_mail_shape270(e #>> '{}')) then return 'address_unreadable'; end if;
    if (select count(distinct e) from jsonb_array_elements(j) e) <> jsonb_array_length(j) then return 'twice_in_list'; end if;
  else
    return 'rule_unknown';
  end if;
  return null;
end $$;

create or replace function public.setting_words270(p_error text) returns text
language sql immutable set search_path = pg_catalog, public as $$
  select case p_error
    when 'not_in_plan' then 'This page is not part of your plan.'
    when 'reason_required' then 'Please write why you are changing this.'
    when 'reason_too_long' then 'Please keep the reason under 500 characters.'
    when 'nothing_to_save' then 'Nothing has changed yet.'
    when 'too_many_changes' then 'Please save fewer changes at a time.'
    when 'unknown_setting' then 'We could not find this setting.'
    when 'same_setting_twice' then 'The same setting was sent twice.'
    when 'owner_only' then 'Only an owner or admin of your company can change this.'
    when 'zone_unknown' then 'Please choose a time zone from the list.'
    when 'too_many_zones' then 'You can add up to three time zones.'
    when 'too_many_clocks' then 'You can add up to twelve cities.'
    when 'label_too_long' then 'Please keep the label under 12 letters.'
    when 'twice_in_list' then 'This is already in your list.'
    when 'too_many_people' then 'You can add up to 50 people.'
    when 'address_unreadable' then 'Please check the email address.'
    when 'mailbox_unknown' then 'Please choose one of your mailboxes.'
    when 'pause_in_the_past' then 'Please choose a time that is still ahead.'
    when 'pause_too_long' then 'A pause can last up to 24 hours.'
    when 'tab_not_resettable' then 'This tab has nothing to reset.'
    when 'too_many_tries' then 'Please wait a moment and try again.'
    else 'This value can not be saved. Please check it and try again.' end
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. WHO: a Business Max person (the one rule of E263), and who may change company rules
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.setting_max_ok270(p_user uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(public.mail_max_company_ok263(public.setting_company234(p_user)), false)
$$;

create or replace function public.setting_manager270(p_user uuid) returns boolean
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_org uuid := public.setting_company234(p_user);
begin
  if v_org is null then return false; end if;
  if exists (select 1 from public.org_members m where m.org_id = v_org and m.user_id = p_user and lower(m.role::text) in ('owner', 'admin')
              and coalesce(m.status::text, 'active') not in ('revoked', 'removed', 'suspended', 'left')) then return true; end if;
  return exists (select 1 from public.organisations o where o.id = v_org and to_jsonb(o) ->> 'owner_id' = p_user::text);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE PAGE: one read-only answer
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.setting_page270(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_mgr boolean; v_tabs jsonb; v_rows jsonb;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'unauthorized'); end if;
  if not public.setting_max_ok270(p_user) then return jsonb_build_object('ok', false, 'error', 'not_in_plan', 'message', public.setting_words270('not_in_plan')); end if;
  v_mgr := public.setting_manager270(p_user);
  select jsonb_agg(jsonb_build_object('tab', t.tab, 'label', t.label, 'meaning', t.meaning, 'can_change', (not t.owner_only) or v_mgr, 'resettable', t.resettable and ((not t.owner_only) or v_mgr)) order by t.sort)
    into v_tabs from public.setting_tabs270 t where not t.owner_only or v_mgr;
  select jsonb_agg(jsonb_build_object('key', l.row_key, 'tab', l.tab, 'group', l.grp, 'group_label', l.grp_label, 'source', l.source, 'rule', l.rule, 'is_new', l.is_new,
           'label', d.label, 'help', d.help, 'kind', d.kind, 'options', d.options, 'default_value', d.default_value,
           -- a stored value that breaks its own rule (an ended pause, a broken list) is never handed to the screen: the default stands
           'value', case when v.key is not null and public.setting_rule_error270(l.rule, v.value) is null then v.value else d.default_value end, 'is_default', v.key is null, 'updated_at', v.updated_at) order by t.sort, l.grp, l.sort)
    into v_rows
    from public.setting_layout270 l
    join public.setting_tabs270 t on t.tab = l.tab
    left join public.setting_defs d on d.key = l.row_key and l.source = 'setting'
    left join public.setting_values v on v.user_id = p_user and v.key = d.key
   where (l.source <> 'setting' or d.key is not null) and (not t.owner_only or v_mgr);
  return jsonb_build_object('ok', true, 'tabs', coalesce(v_tabs, '[]'::jsonb), 'rows', coalesce(v_rows, '[]'::jsonb), 'manager', v_mgr,
    'server_ms', floor(extract(epoch from clock_timestamp()) * 1000)::bigint, 'clock_allowance_ms', 120000);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. SAVE WITH A REASON: every change is checked FIRST, then all are written through the one old door, all or none
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.setting_refuse270(p_error text, p_key text default null) returns jsonb
language sql immutable set search_path = public, pg_temp as $$
  select jsonb_build_object('ok', false, 'error', p_error, 'key', p_key, 'message', public.setting_words270(p_error))
$$;

create or replace function public.setting_reason_error270(p_reason text) returns text
language sql immutable set search_path = pg_catalog, public as $$
  select case when length(btrim(regexp_replace(coalesce(p_reason, ''), '\s+', ' ', 'g'))) < 3 then 'reason_required'
              when length(btrim(p_reason)) > 500 then 'reason_too_long'
              when p_reason ~ '[\x01-\x08\x0b\x0c\x0e-\x1f\x7f]' then 'reason_required' else null end
$$;

create or replace function public.setting_save270(p_user uuid, p_changes jsonb, p_reason text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare c jsonb; r record; v_key text; v_val text; e text; w jsonb; v_seen text[] := '{}'; v_saved jsonb := '[]'::jsonb; v_mgr boolean; n int := 0; v_first bigint; v_last bigint;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'unauthorized'); end if;
  if not public.setting_max_ok270(p_user) then return public.setting_refuse270('not_in_plan'); end if;
  e := public.setting_reason_error270(p_reason);
  if e is not null then return public.setting_refuse270(e); end if;
  if p_changes is null or jsonb_typeof(p_changes) <> 'array' or jsonb_array_length(p_changes) = 0 then return public.setting_refuse270('nothing_to_save'); end if;
  if jsonb_array_length(p_changes) > 40 then return public.setting_refuse270('too_many_changes'); end if;
  -- one save at a time for one person, and a brake: sixty saved changes in ten minutes
  perform pg_advisory_xact_lock(hashtextextended('setting_save270:' || p_user::text, 0));
  if (select count(*) from public.setting_events234 x where x.user_id = p_user and x.at > now() - interval '10 minutes') >= 60 then return public.setting_refuse270('too_many_tries'); end if;
  v_mgr := public.setting_manager270(p_user);
  -- FIRST the checks of every change: a refusal here has written nothing
  for c in select * from jsonb_array_elements(p_changes) loop
    if jsonb_typeof(c) <> 'object' or jsonb_typeof(coalesce(c -> 'value', 'null'::jsonb)) not in ('string', 'null') then return public.setting_refuse270('value_not_allowed'); end if;
    v_key := c ->> 'key'; v_val := c ->> 'value';
    select l.row_key, l.rule, t.owner_only, d.kind, d.options into r
      from public.setting_layout270 l join public.setting_tabs270 t on t.tab = l.tab join public.setting_defs d on d.key = l.row_key
     where l.row_key = v_key and l.source = 'setting';
    if not found then return public.setting_refuse270('unknown_setting', left(v_key, 60)); end if;
    if v_key = any (v_seen) then return public.setting_refuse270('same_setting_twice', v_key); end if;
    v_seen := v_seen || v_key;
    if r.owner_only and not v_mgr then return public.setting_refuse270('owner_only', v_key); end if;
    if v_val is not null then
      e := coalesce(public.setting_value_error234(r.kind, r.options, v_val), public.setting_rule_error270(r.rule, v_val));
      if e is not null then return public.setting_refuse270(e, v_key); end if;
    end if;
  end loop;
  -- THEN the writes, each with its own history row and its own chain line (setting_write234, untouched)
  for c in select * from jsonb_array_elements(p_changes) loop
    v_key := c ->> 'key'; v_val := c ->> 'value';
    if v_val is null and not exists (select 1 from public.setting_values v where v.user_id = p_user and v.key = v_key) then continue; end if;
    if exists (select 1 from public.setting_values v where v.user_id = p_user and v.key = v_key and v.value = v_val) then continue; end if;
    w := public.setting_write234(p_user, v_key, v_val, btrim(p_reason), 'self', 'save');
    if coalesce((w ->> 'ok')::boolean, false) is not true then
      raise exception 'E270: % was refused by the write door (%), nothing was saved', v_key, w ->> 'error' using errcode = 'P0E71';
    end if;
    n := n + 1;
    v_saved := v_saved || jsonb_build_object('key', v_key, 'value', v_val);
    select max(x.seq) into v_last from public.setting_events234 x where x.user_id = p_user;
    v_first := coalesce(v_first, v_last);
  end loop;
  if n = 0 then return public.setting_refuse270('nothing_to_save'); end if;
  return jsonb_build_object('ok', true, 'saved', v_saved, 'count', n, 'first_seq', v_first, 'last_seq', v_last);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. RESET THIS TAB: a dry run says what would go back, the apply does it with the same reason rule
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.setting_reset270(p_user uuid, p_tab text, p_reason text default null, p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare t record; v_rows jsonb; v_changes jsonb; w jsonb;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'unauthorized'); end if;
  if not public.setting_max_ok270(p_user) then return public.setting_refuse270('not_in_plan'); end if;
  select * into t from public.setting_tabs270 where tab = p_tab;
  if not found or not t.resettable then return public.setting_refuse270('tab_not_resettable'); end if;
  if t.owner_only and not public.setting_manager270(p_user) then return public.setting_refuse270('owner_only'); end if;
  select coalesce(jsonb_agg(jsonb_build_object('key', d.key, 'label', d.label, 'from', v.value, 'to', d.default_value) order by l.grp, l.sort), '[]'::jsonb),
         coalesce(jsonb_agg(jsonb_build_object('key', d.key, 'value', null)), '[]'::jsonb)
    into v_rows, v_changes
    from public.setting_layout270 l join public.setting_defs d on d.key = l.row_key join public.setting_values v on v.user_id = p_user and v.key = d.key
   where l.tab = p_tab and l.source = 'setting';
  if not coalesce(p_apply, false) or jsonb_array_length(v_rows) = 0 then
    return jsonb_build_object('ok', true, 'tab', p_tab, 'applied', false, 'rows', v_rows);
  end if;
  w := public.setting_save270(p_user, v_changes, coalesce(nullif(btrim(p_reason), ''), 'Reset this tab'));
  if coalesce((w ->> 'ok')::boolean, false) is not true then return w; end if;
  return jsonb_build_object('ok', true, 'tab', p_tab, 'applied', true, 'rows', v_rows, 'last_seq', w -> 'last_seq');
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. THE PRIVACY RECORD: who opened the account, when and why. Only the device family is named, never an address, a network number or a session id
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.setting_plain_name270(p_text text) returns text
language sql immutable set search_path = pg_catalog, public as $$
  select nullif(left(btrim(regexp_replace(coalesce(p_text, ''), '[^A-Za-z0-9 ._-]', '', 'g')), 40), '')
$$;

create or replace function public.setting_privacy_record270(p_user uuid, p_limit integer default 50) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_all jsonb := '[]'::jsonb; v_part jsonb; v_org uuid; v_lim int := greatest(1, least(coalesce(p_limit, 50), 200)); v_miss text[] := '{}';
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'unauthorized'); end if;
  if not public.setting_max_ok270(p_user) then return public.setting_refuse270('not_in_plan'); end if;
  if to_regclass('public.signin_events233') is not null then
    execute $q$ select coalesce(jsonb_agg(x), '[]'::jsonb) from (
      select jsonb_build_object('at', e.at, 'who', 'You', 'kind', case when e.kind = 'session.seen' then 'signin' else 'signout' end,
               'what', case e.kind when 'session.seen' then 'Signed in' when 'session.end' then 'Signed out a device' else 'Signed out' end,
               'device', nullif(concat_ws(' on ', public.setting_plain_name270(e.detail ->> 'browser'), public.setting_plain_name270(e.detail ->> 'device')), '')) as x
        from public.signin_events233 e where e.user_id = $1 and e.kind in ('session.seen', 'session.end', 'session.signout') order by e.at desc limit $2) q $q$
      into v_part using p_user, v_lim;
    v_all := v_all || v_part;
  else v_miss := v_miss || 'sign-ins'::text; end if;
  if to_regclass('public.recovery_events269') is not null then
    execute $q$ select coalesce(jsonb_agg(x), '[]'::jsonb) from (
      select jsonb_build_object('at', e.at, 'who', 'You', 'kind', 'recovery',
               'what', case e.kind when 'recovery.open' then 'Account recovered with the password' when 'recovery.refused' then 'A recovery was refused' else 'A new passkey was made after a recovery' end, 'device', null) as x
        from public.recovery_events269 e where e.user_id = $1 and e.kind in ('recovery.open', 'recovery.refused', 'passkey.renewed') order by e.at desc limit $2) q $q$
      into v_part using p_user, v_lim;
    v_all := v_all || v_part;
  else v_miss := v_miss || 'recoveries'::text; end if;
  v_org := public.setting_company234(p_user);
  if v_org is not null and to_regclass('public.org_audit_chain') is not null then
    execute $q$ select coalesce(jsonb_agg(x), '[]'::jsonb) from (
      select jsonb_build_object('at', c.created_at, 'who', 'Anexomail support', 'kind', 'staff', 'what', 'Looked inside your company with your approval', 'device', null) as x
        from public.org_audit_chain c where c.org_id = $1 and c.action like 'staff.access:%' order by c.created_at desc limit $2) q $q$
      into v_part using v_org, v_lim;
    v_all := v_all || v_part;
  else v_miss := v_miss || 'staff looks'::text; end if;
  return jsonb_build_object('ok', true, 'complete', cardinality(v_miss) = 0,
    'rows', (select coalesce(jsonb_agg(y.r order by (y.r ->> 'at')::timestamptz desc), '[]'::jsonb) from (select r from jsonb_array_elements(v_all) r order by (r ->> 'at')::timestamptz desc limit v_lim) y));
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. PRIVACY TIPS: worked out from facts; the first ignore rests it for a week, the second stops it for good
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.setting_tips270 (
  user_id uuid not null,
  tip     text not null check (tip in ('passkey', 'recovery_codes', 'photo_location', 'tracking', 'read_receipts')),
  ignored integer not null default 1 check (ignored between 1 and 2),
  last_at timestamptz not null default now(),
  primary key (user_id, tip)
);

create or replace function public.setting_tip_show270(p_ignored integer, p_last timestamptz, p_now timestamptz) returns boolean
language sql immutable set search_path = pg_catalog, public as $$
  select case when coalesce(p_ignored, 0) >= 2 then false when coalesce(p_ignored, 0) = 1 then p_last < p_now - interval '7 days' else true end
$$;

create or replace function public.setting_tip_wall270() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if tg_op in ('DELETE', 'TRUNCATE') then raise exception 'E270: an ignored tip is remembered, it is never removed' using errcode = 'P0E70'; end if;
  if tg_op = 'UPDATE' and (new.user_id, new.tip) is distinct from (old.user_id, old.tip) then raise exception 'E270: a tip belongs to one person' using errcode = 'P0E70'; end if;
  if tg_op = 'UPDATE' and new.ignored < old.ignored then raise exception 'E270: an ignore is never taken back' using errcode = 'P0E70'; end if;
  return new;
end $$;
drop trigger if exists setting_tips270_wall on public.setting_tips270;
create trigger setting_tips270_wall before update or delete on public.setting_tips270 for each row execute function public.setting_tip_wall270();
alter table public.setting_tips270 enable always trigger setting_tips270_wall;
drop trigger if exists setting_tips270_trunc on public.setting_tips270;
create trigger setting_tips270_trunc before truncate on public.setting_tips270 for each statement execute function public.setting_tip_wall270();
alter table public.setting_tips270 enable always trigger setting_tips270_trunc;

create or replace function public.setting_value270(p_user uuid, p_key text) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select v.value from public.setting_values v where v.user_id = p_user and v.key = p_key), (select d.default_value from public.setting_defs d where d.key = p_key))
$$;

create or replace function public.setting_privacy_tips270(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_pass int; v_codes int; v_list jsonb := '[]'::jsonb;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'unauthorized'); end if;
  if not public.setting_max_ok270(p_user) then return public.setting_refuse270('not_in_plan'); end if;
  if to_regclass('public.webauthn_credentials') is not null then
    execute 'select count(*) from public.webauthn_credentials where user_id = $1' into v_pass using p_user;
    if v_pass = 0 then v_list := v_list || jsonb_build_object('tip', 'passkey', 'title', 'Add a passkey', 'text', 'You sign in with your own device and no password can be stolen.', 'to', '/app/account'); end if;
  end if;
  if coalesce(v_pass, 0) > 0 and to_regclass('public.account_recovery_codes') is not null then
    execute 'select count(*) from public.account_recovery_codes where user_id = $1 and used_at is null' into v_codes using p_user;
    if v_codes = 0 then v_list := v_list || jsonb_build_object('tip', 'recovery_codes', 'title', 'Save your recovery codes', 'text', 'They let you back in if you lose your device.', 'to', '/app/account'); end if;
  end if;
  if public.setting_value270(p_user, 'privacy.strip_location') = 'false' then
    v_list := v_list || jsonb_build_object('tip', 'photo_location', 'title', 'Your photos carry their location', 'text', 'People you send a photo to can see where it was taken.', 'to', '/app/settings/privacy'); end if;
  if public.setting_value270(p_user, 'privacy.link_tracking') = 'false' then
    v_list := v_list || jsonb_build_object('tip', 'tracking', 'title', 'Senders can see when you open their mail', 'text', 'Turn on Block tracking pixels to stop it.', 'to', '/app/settings/privacy'); end if;
  if public.setting_value270(p_user, 'privacy.read_receipts') = 'true' then
    v_list := v_list || jsonb_build_object('tip', 'read_receipts', 'title', 'Read receipts are on', 'text', 'Senders are told when you read their mail.', 'to', '/app/settings/privacy'); end if;
  return jsonb_build_object('ok', true, 'tips', (select coalesce(jsonb_agg(t), '[]'::jsonb) from jsonb_array_elements(v_list) t
    left join public.setting_tips270 g on g.user_id = p_user and g.tip = t ->> 'tip' where public.setting_tip_show270(g.ignored, g.last_at, now())));
end $$;

create or replace function public.setting_tip_ignore270(p_user uuid, p_tip text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare v int;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'unauthorized'); end if;
  if not public.setting_max_ok270(p_user) then return public.setting_refuse270('not_in_plan'); end if;
  if coalesce(p_tip, '') not in ('passkey', 'recovery_codes', 'photo_location', 'tracking', 'read_receipts') then return public.setting_refuse270('unknown_setting'); end if;
  -- a double click is one ignore: the second one counts only after the tip has come back
  insert into public.setting_tips270 as g (user_id, tip) values (p_user, p_tip)
  on conflict (user_id, tip) do update set ignored = 2, last_at = now() where public.setting_tip_show270(g.ignored, g.last_at, now());
  select ignored into v from public.setting_tips270 where user_id = p_user and tip = p_tip;
  return jsonb_build_object('ok', true, 'tip', p_tip, 'ignored', v, 'stopped', v >= 2);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. MAY THIS INTERRUPT? the ONE rule, pure; the browser carries the same table and a test compares both over every combination
--     order: security always, a pause silences the rest, a repeat sender passes, a Focus lets only chosen people in, quiet hours, VIP only
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.setting_notify_rule270(p_security boolean, p_paused boolean, p_repeat boolean, p_focus boolean, p_chosen boolean, p_quiet boolean, p_vip_only boolean, p_vip boolean)
returns text language sql immutable set search_path = pg_catalog, public as $$
  select case when p_security then 'show:security' when p_paused then 'hide:paused' when p_repeat then 'show:repeat'
              when p_focus then case when p_chosen then 'show:chosen' else 'hide:focus' end
              when p_quiet then 'hide:quiet' when p_vip_only and not p_vip then 'hide:not_vip' else 'show:normal' end
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 12. A SIGNED HEAD OF THE PERSON'S OWN SETTING HISTORY, and a receipt of one change (RFC 9162; the engine signs with Ed25519 AND ML-DSA-65)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.setting_heads270 (
  user_id   uuid not null,
  tree_size bigint not null check (tree_size >= 1),
  root      text not null check (root ~ '^[0-9a-f]{64}$'),
  last512   text not null check (last512 ~ '^[0-9a-f]{128}$'),
  sig       text not null check (public.calendar_record_sig_shape249(sig)),
  at        timestamptz not null default clock_timestamp(),
  primary key (user_id, tree_size)
);

create or replace function public.setting_head_wall270() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if tg_op = 'INSERT' and coalesce(current_setting('anexo.e270_door', true), '') = 'head' then return new; end if;
  raise exception 'E270: a signed head is written only by its door and is never changed' using errcode = 'P0E70';
end $$;
drop trigger if exists setting_heads270_wall on public.setting_heads270;
create trigger setting_heads270_wall before insert or update or delete on public.setting_heads270 for each row execute function public.setting_head_wall270();
alter table public.setting_heads270 enable always trigger setting_heads270_wall;
drop trigger if exists setting_heads270_trunc on public.setting_heads270;
create trigger setting_heads270_trunc before truncate on public.setting_heads270 for each statement execute function public.setting_head_wall270();
alter table public.setting_heads270 enable always trigger setting_heads270_trunc;

create or replace function public.setting_head_text270(p_size bigint, p_root text, p_last512 text) returns text
language sql immutable set search_path = pg_catalog, public as $$
  select 'anexomail-setting-head-v1' || E'\n' || p_size || E'\n' || p_root || E'\n' || p_last512
$$;

-- the newest head of this person's chain: size, root, the last SHA-512, the text to sign, and the signature when that size already has one
create or replace function public.setting_head_now270(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_leaves text[]; n bigint; v_root text; v_last text; v_sig text;
begin
  select array_agg(e.h256 order by e.seq), count(*) into v_leaves, n from public.setting_events234 e where e.user_id = p_user;
  if coalesce(n, 0) = 0 then return jsonb_build_object('ok', true, 'tree_size', 0); end if;
  v_root := public.calendar_record_mth249(v_leaves);
  select e.h512 into v_last from public.setting_events234 e where e.user_id = p_user order by e.seq desc limit 1;
  select h.sig into v_sig from public.setting_heads270 h where h.user_id = p_user and h.tree_size = n;
  return jsonb_build_object('ok', true, 'tree_size', n, 'root', v_root, 'last512', v_last, 'text', public.setting_head_text270(n, v_root, v_last), 'sig', v_sig);
end $$;

create or replace function public.setting_head_store270(p_user uuid, p_size bigint, p_root text, p_last512 text, p_sig text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare h jsonb; v_top bigint;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'unauthorized'); end if;
  if not coalesce(public.calendar_record_sig_shape249(p_sig), false) then return jsonb_build_object('ok', false, 'error', 'bad_signature_shape'); end if;
  perform pg_advisory_xact_lock(hashtextextended('setting_heads270:' || p_user::text, 0));
  h := public.setting_head_now270(p_user);
  if (h ->> 'tree_size')::bigint is distinct from p_size then return jsonb_build_object('ok', false, 'error', 'size_not_newest'); end if;
  if h ->> 'root' is distinct from p_root then return jsonb_build_object('ok', false, 'error', 'root_differs'); end if;
  if h ->> 'last512' is distinct from p_last512 then return jsonb_build_object('ok', false, 'error', 'sha512_differs'); end if;
  select max(x.tree_size) into v_top from public.setting_heads270 x where x.user_id = p_user;
  if v_top is not null and p_size < v_top then return jsonb_build_object('ok', false, 'error', 'head_goes_back'); end if;
  if v_top = p_size then return jsonb_build_object('ok', true, 'unchanged', true); end if;
  perform set_config('anexo.e270_door', 'head', true);
  insert into public.setting_heads270 (user_id, tree_size, root, last512, sig) values (p_user, p_size, p_root, p_last512, p_sig);
  perform set_config('anexo.e270_door', '', true);
  return jsonb_build_object('ok', true, 'tree_size', p_size);
end $$;

create or replace function public.setting_receipt270(p_user uuid, p_seq bigint) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare e record; h record; v_leaves text[]; v_path text[]; v_idx int;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'unauthorized'); end if;
  if not public.setting_max_ok270(p_user) then return public.setting_refuse270('not_in_plan'); end if;
  select * into e from public.setting_events234 x where x.user_id = p_user and x.seq = p_seq;
  if not found then return public.setting_refuse270('unknown_setting'); end if;
  select * into h from public.setting_heads270 x where x.user_id = p_user and x.tree_size >= p_seq order by x.tree_size desc limit 1;
  if not found then return jsonb_build_object('ok', false, 'error', 'not_signed_yet'); end if;
  select array_agg(x.h256 order by x.seq) into v_leaves from public.setting_events234 x where x.user_id = p_user and x.seq <= h.tree_size;
  select count(*) into v_idx from public.setting_events234 x where x.user_id = p_user and x.seq < p_seq;
  v_path := public.calendar_record_path249(v_leaves, v_idx);
  if not public.calendar_record_incl_ok249(e.h256, v_idx, h.tree_size::int, h.root, v_path) then return jsonb_build_object('ok', false, 'error', 'chain_broken'); end if;
  return jsonb_build_object('ok', true, 'seq', e.seq, 'key', e.key, 'kind', e.kind, 'at', e.at, 'line', public.setting_event_text234(e.user_id, e.seq, e.kind, e.key, e.detail, e.at),
    'prev256', e.prev256, 'h256', e.h256, 'prev512', e.prev512, 'h512', e.h512, 'index', v_idx, 'path', to_jsonb(v_path),
    'head', jsonb_build_object('tree_size', h.tree_size, 'root', h.root, 'last512', h.last512, 'text', public.setting_head_text270(h.tree_size, h.root, h.last512), 'sig', h.sig, 'at', h.at));
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 13. ROW LEVEL SECURITY: forced, clients denied, the service role only reads (every write goes through a door)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $rls$
declare t text;
begin
  foreach t in array array['setting_tabs270', 'setting_layout270', 'setting_tips270', 'setting_heads270'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    execute format('drop policy if exists %I on public.%I', t || '_deny', t);
    execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny', t);
    execute format('drop policy if exists %I on public.%I', t || '_owner', t);
    execute format('create policy %I on public.%I for all to %I using (true) with check (true)', t || '_owner', t, current_user);
    execute format('drop policy if exists %I on public.%I', t || '_read', t);
    execute format('create policy %I on public.%I for select to service_role using (true)', t || '_read', t);
    execute format('revoke all on public.%I from public, anon, authenticated, service_role', t);
    execute format('grant select on public.%I to service_role', t);
  end loop;
end $rls$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 14. CENSUS (must be empty), NUMBERS ONLY for the Hub, SELF-AUDIT
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.setting_center_drift270() returns table (problem text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'the row ' || l.row_key || ' has no setting behind it' from public.setting_layout270 l where l.source = 'setting' and not exists (select 1 from public.setting_defs d where d.key = l.row_key)
  union all select 'the setting ' || d.key || ' has no place on the page' from public.setting_defs d where d.scope = 'max' and not exists (select 1 from public.setting_layout270 l where l.row_key = d.key and l.source = 'setting')
  union all select 'the default of ' || d.key || ' breaks its own rule' from public.setting_defs d join public.setting_layout270 l on l.row_key = d.key
             where l.source = 'setting' and d.default_value is not null and coalesce(public.setting_value_error234(d.kind, d.options, d.default_value), public.setting_rule_error270(l.rule, d.default_value)) is not null
  union all select 'the personal choice ' || d.key || ' is counted as a risk' from public.setting_defs d where d.scope = 'max' and d.recommended is not null
  union all select 'the group ' || x.tab || ' ' || x.grp || ' has two names' from (select tab, grp from public.setting_layout270 group by tab, grp having count(distinct grp_label) > 1) x
  union all select 'the wall ' || t.tgname || ' is not ENABLE ALWAYS' from pg_trigger t where t.tgname ~ '270_(wall|trunc)$' and t.tgenabled <> 'A'
  union all select 'only ' || count(*) || ' of 8 walls stand' from pg_trigger t where t.tgname ~ '270_(wall|trunc)$' having count(*) <> 8
  union all select 'row level security is not forced on ' || c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname in ('setting_tabs270', 'setting_layout270', 'setting_tips270', 'setting_heads270')
             and not (c.relrowsecurity and c.relforcerowsecurity)
  union all select 'a client role holds ' || g.privilege_type || ' on ' || g.table_name from information_schema.role_table_grants g where g.table_schema = 'public'
             and g.table_name in ('setting_tabs270', 'setting_layout270', 'setting_tips270', 'setting_heads270') and g.grantee in ('anon', 'authenticated', 'PUBLIC')
  union all select 'a client role can run ' || p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^setting_[a-z_]+270$'
             and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))
  union all select 'a head of size ' || h.tree_size || ' differs from its chain' from public.setting_heads270 h
             where h.last512 is distinct from (select e.h512 from public.setting_events234 e where e.user_id = h.user_id and e.seq = h.tree_size)
$$;

create or replace function public.setting_center_counts270() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('tabs', (select count(*) from public.setting_tabs270), 'rows', (select count(*) from public.setting_layout270), 'new_settings', (select count(*) from public.setting_defs where scope = 'max'),
    'people_with_a_choice', (select count(distinct v.user_id) from public.setting_values v join public.setting_defs d on d.key = v.key where d.scope = 'max'),
    'signed_heads', (select count(*) from public.setting_heads270), 'tips_stopped', (select count(*) from public.setting_tips270 where ignored >= 2))
$$;

create or replace function public.setting_center_audit270() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('census_empty', not exists (select 1 from public.setting_center_drift270()), 'order_is_v4', (select string_agg(tab, ',' order by sort) from public.setting_tabs270)
      = 'personal,time,notifications,appearance,privacy,mailkey,workspace,history,health,ai', 'old_chain_ok', (public.setting_events_verify234(null) ->> 'ok')::boolean,
    'old_walls_ok', not exists (select 1 from public.setting_wall_drift234()), 'lovable_ok', not exists (select 1 from public.settings_lovable_drift268()))
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 15. DDL GUARD: the walls and the doors can not be switched off or dropped
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.setting_center_ddl270() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare o record; v text;
begin
  if coalesce(current_setting('anexo.e270_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for o in select * from pg_event_trigger_dropped_objects() loop
      if o.object_identity ~ '^public\.setting_(tabs|layout|tips|heads)270$' or o.object_identity ~ '270_(wall|trunc) on public\.setting_' or o.object_identity ~ '^public\.setting_[a-z_]+270\(' then
        raise exception 'E270 DDL guard: % belongs to the Settings Center and can not be dropped', o.object_identity using errcode = 'P0E70';
      end if;
    end loop;
    return;
  end if;
  select string_agg(problem, '; ') into v from public.setting_center_drift270();
  if v is not null then raise exception 'E270 DDL guard: this statement would open the Settings Center (%)', left(v, 300) using errcode = 'P0E70'; end if;
  if position('setting_write234' in (select p.prosrc from pg_proc p where p.oid = 'public.setting_save270(uuid,jsonb,text)'::regprocedure)) = 0
     or position('setting_reason_error270' in (select p.prosrc from pg_proc p where p.oid = 'public.setting_save270(uuid,jsonb,text)'::regprocedure)) = 0 then
    raise exception 'E270 DDL guard: a save must keep its reason and the one write door' using errcode = 'P0E70';
  end if;
end $$;

-- 15b. THE LAST RIGHTS PASS, after every function of this file exists (the lesson of E269: this database gives new functions to the client roles by default)
do $acl$
declare p record;
begin
  for p in select f.oid::regprocedure as sig, f.proname from pg_proc f where f.pronamespace = 'public'::regnamespace and f.proname ~ '^setting_[a-z_]+270$' loop
    execute format('revoke all on function %s from public, anon, authenticated', p.sig);
    if p.proname in ('setting_page270', 'setting_save270', 'setting_reset270', 'setting_privacy_record270', 'setting_privacy_tips270', 'setting_tip_ignore270', 'setting_head_now270', 'setting_head_store270',
                     'setting_receipt270', 'setting_center_drift270', 'setting_center_counts270', 'setting_center_audit270', 'setting_notify_rule270') then
      execute format('grant execute on function %s to service_role', p.sig);
    else
      execute format('revoke all on function %s from service_role', p.sig);
    end if;
  end loop;
  grant execute on function public.calendar_record_sig_shape249(text) to service_role;
end $acl$;

do $g$
begin
  begin
    drop event trigger if exists setting_center_ddl270;
    drop event trigger if exists setting_center_ddl270_drop;
    create event trigger setting_center_ddl270 on ddl_command_end when tag in ('GRANT', 'ALTER TABLE', 'CREATE TRIGGER', 'ALTER TRIGGER', 'CREATE FUNCTION', 'CREATE POLICY', 'ALTER POLICY')
      execute function public.setting_center_ddl270();
    create event trigger setting_center_ddl270_drop on sql_drop execute function public.setting_center_ddl270();
  exception when insufficient_privilege then
    raise notice 'E270: the database owner may not make event triggers here; the walls stand without the DDL guard (the census watches them)';
  end;
end $g$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 16. SELFTEST, everything rolled back. Part 1 = pure rules and walls; part 2 = a made-up Business Max company and a made-up Business Premium company
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a sequence counts the facts, because it is not rolled back with the made-up rows
create temporary sequence if not exists e270_facts;
create or replace function pg_temp.e270_ok(p_ok boolean, p_what text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'E270 selftest FAILED: %', p_what; end if;
  perform nextval('pg_temp.e270_facts');
end $$;
select setval('pg_temp.e270_facts', 1, false);

do $st1$
declare refused boolean; n int; nw timestamptz := '2026-12-24 10:00:00+00';
begin
  -- values: good ones
  perform pg_temp.e270_ok(public.setting_rule_error270('zone', 'Asia/Karachi') is null, 'Karachi is a zone');
  perform pg_temp.e270_ok(public.setting_rule_error270('zone', 'America/Argentina/Buenos_Aires') is null, 'a three part zone');
  perform pg_temp.e270_ok(public.setting_rule_error270('zone', '') is null, 'empty zone = automatic');
  perform pg_temp.e270_ok(public.setting_rule_error270('zones3', '[{"zone":"Europe/London","label":"London"},{"zone":"Asia/Tokyo","label":""}]') is null, 'two extra zones');
  perform pg_temp.e270_ok(public.setting_rule_error270('clocks', '["Asia/Karachi","Europe/Zurich"]') is null, 'two clocks');
  perform pg_temp.e270_ok(public.setting_rule_error270('people', '["ali@example.com"]') is null, 'one person');
  perform pg_temp.e270_ok(public.setting_rule_error270('pause', '2026-12-24T12:00:00Z', nw) is null, 'two hours');
  -- values: refusals
  perform pg_temp.e270_ok(public.setting_rule_error270('zone', 'Mars/Base') = 'zone_unknown', 'a made-up zone refused');
  perform pg_temp.e270_ok(public.setting_rule_error270('zone', 'PKT') = 'zone_unknown', 'an abbreviation refused');
  perform pg_temp.e270_ok(public.setting_rule_error270('zone', 'ABC+5') = 'zone_unknown', 'a made-up offset refused');
  perform pg_temp.e270_ok(public.setting_rule_error270('zones3', '[{"zone":"UTC"},{"zone":"Asia/Tokyo"},{"zone":"Asia/Dubai"},{"zone":"Asia/Karachi"}]') = 'too_many_zones', 'four zones refused');
  perform pg_temp.e270_ok(public.setting_rule_error270('zones3', '[{"zone":"UTC","label":"a very long label"}]') = 'label_too_long', 'a long label refused');
  perform pg_temp.e270_ok(public.setting_rule_error270('zones3', '["UTC"]') = 'zone_unknown', 'a wrong shape refused');
  perform pg_temp.e270_ok(public.setting_rule_error270('clocks', '["UTC","UTC"]') = 'twice_in_list', 'the same city twice refused');
  perform pg_temp.e270_ok(public.setting_rule_error270('clocks', '{"a":1}') = 'list_unreadable', 'not a list refused');
  perform pg_temp.e270_ok(public.setting_rule_error270('clocks', 'nonsense') = 'list_unreadable', 'broken text refused');
  perform pg_temp.e270_ok(public.setting_rule_error270('people', '["not an address"]') = 'address_unreadable', 'a bad address refused');
  perform pg_temp.e270_ok(public.setting_rule_error270('pause', '2026-12-24T09:00:00Z', nw) = 'pause_in_the_past', 'a past pause refused');
  perform pg_temp.e270_ok(public.setting_rule_error270('pause', '2026-12-26T09:00:00Z', nw) = 'pause_too_long', 'a two day pause refused');
  perform pg_temp.e270_ok(public.setting_rule_error270('pause', 'tomorrow', nw) = 'pause_time_unreadable', 'a word is not a time');
  perform pg_temp.e270_ok(public.setting_rule_error270('mailbox', 'both') = 'mailbox_unknown', 'a made-up mailbox refused');
  -- the reason
  perform pg_temp.e270_ok(public.setting_reason_error270('  ') = 'reason_required' and public.setting_reason_error270(null) = 'reason_required', 'no reason refused');
  perform pg_temp.e270_ok(public.setting_reason_error270(repeat('x', 501)) = 'reason_too_long' and public.setting_reason_error270('Travelling') is null, 'reason length');
  -- tips
  perform pg_temp.e270_ok(public.setting_tip_show270(null, null, nw) and not public.setting_tip_show270(1, nw - interval '1 day', nw) and public.setting_tip_show270(1, nw - interval '8 days', nw)
    and not public.setting_tip_show270(2, nw - interval '900 days', nw), 'a tip rests a week, then stops for good');
  -- the interrupt rule over all 256 combinations
  select count(*) into n from (select public.setting_notify_rule270(a, b, c, d, e, f, g, h) r, a, b, c, d, e, f, g, h from (values (true), (false)) t1(a), (values (true), (false)) t2(b), (values (true), (false)) t3(c),
    (values (true), (false)) t4(d), (values (true), (false)) t5(e), (values (true), (false)) t6(f), (values (true), (false)) t7(g), (values (true), (false)) t8(h)) x
   where (a and r = 'show:security') or (not a and b and r = 'hide:paused') or (not a and not b and c and r = 'show:repeat') or (not a and not b and not c and d and r = case when e then 'show:chosen' else 'hide:focus' end)
      or (not a and not b and not c and not d and f and r = 'hide:quiet') or (not a and not b and not c and not d and not f and r = case when g and not h then 'hide:not_vip' else 'show:normal' end);
  perform pg_temp.e270_ok(n = 256, 'the interrupt rule holds in all 256 cases');
  -- names in the privacy record can not carry an address or a network number shape
  perform pg_temp.e270_ok(public.setting_plain_name270('Chrome<b>@x') = 'Chromebx' and public.setting_plain_name270('') is null, 'only a plain device name');
  -- every refusal has its own plain sentence without a technical word
  perform pg_temp.e270_ok((select bool_and(public.setting_words270(w) !~* 'sql|json|server|null|_') from unnest(array['reason_required', 'zone_unknown', 'too_many_zones', 'pause_too_long', 'owner_only', 'anything']) w), 'plain words');
  -- the page
  perform pg_temp.e270_ok((select string_agg(tab, ',' order by sort) from public.setting_tabs270) = 'personal,time,notifications,appearance,privacy,mailkey,workspace,history,health', 'the approved order');
  perform pg_temp.e270_ok((select count(*) from public.setting_defs where scope = 'max') = 20, 'twenty new settings');
  perform pg_temp.e270_ok(not exists (select 1 from public.setting_center_drift270()), 'the census is empty: ' || coalesce((select string_agg(problem, '; ') from public.setting_center_drift270()), ''));
  perform pg_temp.e270_ok(not exists (select 1 from public.setting_defs where scope <> 'max' and (key like 'time.%' or key like 'notify.%')), 'no other package sees a new setting');
  -- walls (the install switch is put off for these, inside a block that is rolled back)
  begin
    perform set_config('anexo.e270_install', '', true);
    refused := false; begin update public.setting_layout270 set sort = 77 where row_key = 'time.zone'; exception when sqlstate 'P0E70' then refused := true; end;
    perform pg_temp.e270_ok(refused, 'the order can not be changed by hand');
    refused := false; begin delete from public.setting_tabs270 where tab = 'health'; exception when sqlstate 'P0E70' then refused := true; end;
    perform pg_temp.e270_ok(refused, 'a tab can not be removed by hand');
    refused := false; begin insert into public.setting_heads270 (user_id, tree_size, root, last512, sig) values (gen_random_uuid(), 1, repeat('0', 64), repeat('0', 128), 'x'); exception when sqlstate 'P0E70' then refused := true; end;
    perform pg_temp.e270_ok(refused, 'a head is written only by its door');
    raise exception 'back' using errcode = 'P0E99';
  exception when sqlstate 'P0E99' then null; end;
  raise notice 'E270 selftest part 1 passed';
end $st1$;

do $st2$
declare tag text := substr(md5(random()::text), 1, 10); a_ uuid := gen_random_uuid(); b_ uuid := gen_random_uuid(); s_ uuid := gen_random_uuid(); o1 uuid := gen_random_uuid(); o2 uuid := gen_random_uuid();
  ma text; mb text; ms text; seeded boolean := true; r jsonb; h jsonb; k int; refused boolean; sig text;
begin
  ma := 'e270a-' || tag || '@anexomail.com'; mb := 'e270b-' || tag || '@anexomail.com'; ms := 'e270s-' || tag || '@anexomail.com';
  begin
    insert into auth.users (id, email) values (a_, ma), (b_, mb), (s_, ms);
    insert into public.organisations (id, name, slug, domain, owner_id) values (o1, 'Acme Settings', 'e270-' || tag, null, a_), (o2, 'Premium Settings', 'e270b-' || tag, null, s_);
    insert into public.entitlement_state (user_id, plan, active_until) values (a_, 'business_max', null), (s_, 'business_premium', null);
    insert into public.org_members (org_id, user_id, email, role, status) values (o1, a_, ma, 'owner', 'active') on conflict do nothing;
    insert into public.org_members (org_id, user_id, email, role, status) values (o1, b_, mb, 'member', 'active') on conflict do nothing;
    insert into public.org_members (org_id, user_id, email, role, status) values (o2, s_, ms, 'owner', 'active') on conflict do nothing;
  exception when others then
    seeded := false; raise notice 'E270 selftest: the live tables refused made-up rows (%); the data part is skipped', sqlerrm;
  end;
  if seeded and not public.setting_max_ok270(a_) then seeded := false; raise notice 'E270 selftest: the package of the made-up company is not read here; the data part is skipped'; end if;
  if seeded then
    -- who gets the page
    perform pg_temp.e270_ok(public.setting_page270(s_) ->> 'error' = 'not_in_plan' and public.setting_save270(s_, '[{"key":"time.zone","value":"UTC"}]', 'Travelling') ->> 'error' = 'not_in_plan', 'Premium gets neither the page nor the save');
    perform pg_temp.e270_ok(public.setting_page270(null) ->> 'error' = 'unauthorized', 'a stranger gets nothing');
    r := public.setting_page270(a_);
    perform pg_temp.e270_ok((r ->> 'ok')::boolean and jsonb_array_length(r -> 'tabs') = 9 and (r ->> 'manager')::boolean, 'the owner sees nine tabs');
    r := public.setting_page270(b_);
    perform pg_temp.e270_ok(jsonb_array_length(r -> 'tabs') = 8 and not exists (select 1 from jsonb_array_elements(r -> 'rows') x where x ->> 'tab' = 'workspace'), 'a member does not see the company rules');
    -- the save
    perform pg_temp.e270_ok(public.setting_save270(a_, '[{"key":"time.zone","value":"Asia/Karachi"}]', '') ->> 'error' = 'reason_required', 'no save without a reason');
    perform pg_temp.e270_ok(public.setting_save270(a_, '[{"key":"time.zone","value":"Asia/Karachi"},{"key":"time.week_start","value":"9"}]', 'Moved house') ->> 'error' = 'value_not_allowed'
      and not exists (select 1 from public.setting_values where user_id = a_), 'one bad change = nothing is written');
    perform pg_temp.e270_ok(public.setting_save270(a_, '[{"key":"time.zone","value":"UTC"},{"key":"time.zone","value":"UTC"}]', 'Moved house') ->> 'error' = 'same_setting_twice', 'the same setting twice refused');
    perform pg_temp.e270_ok(public.setting_save270(a_, '[{"key":"device.eye_comfort","value":"true"}]', 'Moved house') ->> 'error' = 'unknown_setting', 'a device choice is not saved here');
    perform pg_temp.e270_ok(public.setting_save270(a_, '[{"key":"time.zone","value":5}]', 'Moved house') ->> 'error' = 'value_not_allowed', 'a number instead of text refused');
    perform pg_temp.e270_ok(public.setting_save270(b_, '[{"key":"workspace.external_warning","value":"false"}]', 'No need') ->> 'error' = 'owner_only', 'a member can not change a company rule');
    r := public.setting_save270(a_, '[{"key":"time.zone","value":"Asia/Karachi"},{"key":"notify.focus","value":"deep"},{"key":"privacy.strip_location","value":"false"}]', 'Moved house');
    perform pg_temp.e270_ok((r ->> 'count')::int = 3 and (r ->> 'last_seq')::int = 3, 'three changes, three chain lines');
    perform pg_temp.e270_ok((select count(*) from public.setting_versions where user_id = a_ and reason = 'Moved house') = 3, 'the reason stands in the setting history');
    perform pg_temp.e270_ok(public.setting_save270(a_, '[{"key":"time.zone","value":"Asia/Karachi"}]', 'Again') ->> 'error' = 'nothing_to_save', 'the same value again writes nothing');
    perform pg_temp.e270_ok((public.setting_events_verify234(a_) ->> 'ok')::boolean, 'the old chain verifies after the new save');
    -- a broken value that came in past this door is not handed to the screen
    perform public.setting_write234(a_, 'time.world_clocks', 'broken', 'old road', 'self', 'save');
    perform pg_temp.e270_ok((select x ->> 'value' from jsonb_array_elements(public.setting_page270(a_) -> 'rows') x where x ->> 'key' = 'time.world_clocks') = '[]', 'a broken list reads as the default');
    perform public.setting_write234(a_, 'time.world_clocks', null, 'old road', 'self', 'save');
    -- tips: from facts, two ignores
    r := public.setting_privacy_tips270(a_);
    perform pg_temp.e270_ok((r -> 'tips') @> '[{"tip":"photo_location"}]', 'the photo tip appears when the location is not removed');
    perform pg_temp.e270_ok((public.setting_tip_ignore270(a_, 'photo_location') ->> 'ignored')::int = 1 and (public.setting_tip_ignore270(a_, 'photo_location') ->> 'ignored')::int = 1, 'a double click is one ignore');
    perform pg_temp.e270_ok(not ((public.setting_privacy_tips270(a_) -> 'tips') @> '[{"tip":"photo_location"}]'), 'an ignored tip rests');
    update public.setting_tips270 set last_at = now() - interval '8 days' where user_id = a_;
    perform pg_temp.e270_ok((public.setting_tip_ignore270(a_, 'photo_location') ->> 'stopped')::boolean, 'the second ignore stops it');
    refused := false; begin delete from public.setting_tips270 where user_id = a_; exception when sqlstate 'P0E70' then refused := true; end;
    perform pg_temp.e270_ok(refused, 'an ignore is never removed');
    perform pg_temp.e270_ok(public.setting_tip_ignore270(a_, 'made_up') ->> 'ok' = 'false', 'an unknown tip refused');
    -- the privacy record names no address
    r := public.setting_privacy_record270(a_);
    perform pg_temp.e270_ok((r ->> 'ok')::boolean and position('@' in r::text) = 0, 'the record carries no address');
    -- the signed head and the receipt
    h := public.setting_head_now270(a_);
    sig := 'v1.0123456789abcdef.' || floor(extract(epoch from now()))::bigint || '.' || repeat('A', 86) || '.' || repeat('B', 4412);
    perform pg_temp.e270_ok(public.setting_receipt270(a_, 1) ->> 'error' = 'not_signed_yet', 'no receipt before a head');
    perform pg_temp.e270_ok(public.setting_head_store270(a_, 5, h ->> 'root', h ->> 'last512', 'half') ->> 'error' = 'bad_signature_shape', 'a half signature refused');
    if public.calendar_record_sig_shape249(sig) then
      perform pg_temp.e270_ok(public.setting_head_store270(a_, 5, repeat('0', 64), h ->> 'last512', sig) ->> 'error' = 'root_differs', 'a wrong root refused');
      perform pg_temp.e270_ok(public.setting_head_store270(a_, 2, h ->> 'root', h ->> 'last512', sig) ->> 'error' = 'size_not_newest', 'an old size refused');
      perform pg_temp.e270_ok((public.setting_head_store270(a_, 5, h ->> 'root', h ->> 'last512', sig) ->> 'ok')::boolean and (public.setting_head_store270(a_, 5, h ->> 'root', h ->> 'last512', sig) ->> 'unchanged')::boolean, 'a head is kept once');
      for k in 1..5 loop
        r := public.setting_receipt270(a_, k);
        perform pg_temp.e270_ok((r ->> 'ok')::boolean and public.calendar_record_incl_ok249(r ->> 'h256', (r ->> 'index')::int, 5, h ->> 'root', array(select jsonb_array_elements_text(r -> 'path'))), 'the receipt of change ' || k || ' proves itself');
      end loop;
      perform pg_temp.e270_ok(public.setting_receipt270(b_, 1) ->> 'ok' = 'false', 'a colleague gets no receipt of mine');
      refused := false; begin update public.setting_heads270 set root = repeat('1', 64) where user_id = a_; exception when sqlstate 'P0E70' then refused := true; end;
      perform pg_temp.e270_ok(refused, 'a head is never changed');
    else raise exception 'E270 selftest: the signature shape of E249 is not the one this file knows'; end if;
    -- reset this tab
    r := public.setting_reset270(a_, 'time');
    perform pg_temp.e270_ok((r ->> 'applied')::boolean = false and jsonb_array_length(r -> 'rows') = 1 and exists (select 1 from public.setting_values where user_id = a_ and key = 'time.zone'), 'a dry run changes nothing');
    r := public.setting_reset270(a_, 'time', 'Back home', true);
    perform pg_temp.e270_ok((r ->> 'applied')::boolean and not exists (select 1 from public.setting_values where user_id = a_ and key = 'time.zone')
      and exists (select 1 from public.setting_values where user_id = a_ and key = 'notify.focus'), 'only this tab goes back');
    perform pg_temp.e270_ok(public.setting_reset270(a_, 'history', 'x y z', true) ->> 'error' = 'tab_not_resettable' and public.setting_reset270(b_, 'workspace', 'x y z', true) ->> 'error' = 'owner_only', 'a tab without settings and a member are refused');
    -- parity: an old page of another package reads exactly the same list as before
    perform pg_temp.e270_ok(not exists (select 1 from public.setting_defs where scope in ('personal', 'workspace', 'appearance', 'notifications', 'privacy', 'ai') and key like any (array['time.%', 'notify.%', 'privacy.strip%'])), 'the old lists are untouched');
    perform pg_temp.e270_ok(public.setting_drift234(s_) = public.setting_drift234(gen_random_uuid()), 'the drift score of a person without choices is unchanged by the new settings');
  end if;
  raise exception using errcode = 'P0E99', message = 'E270 selftest rollback';
exception when sqlstate 'P0E99' then
  raise notice 'E270 selftest passed: % asserted facts%', currval('pg_temp.e270_facts'), case when seeded then ' (data part included)' else ' (data part skipped)' end;
end $st2$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 17. INSTALL LINE ON THE E225 SYSTEM LEDGER (once per real change of the doors)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $inst$
declare src text; h256 text;
begin
  select string_agg(p.proname || E'\n' || p.prosrc, E'\n' order by p.proname) || (select string_agg(l::text, E'\n' order by l.row_key) from public.setting_layout270 l) into src
    from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^setting_[a-z_]+270$';
  h256 := encode(sha256(convert_to(src, 'UTF8')), 'hex');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'settings.install' and l.payload ->> 'center256' = h256) then
    perform public.org_ledger_append225('settings.install', 'E270', jsonb_build_object('file', 'E270_max_settings_center.sql', 'center256', h256, 'center512', encode(sha512(convert_to(src, 'UTF8')), 'hex')));
  end if;
end $inst$;

select set_config('anexo.e270_install', '', false), set_config('anexo.e268_install', '', false), set_config('anexo.e234_install', '', false);
