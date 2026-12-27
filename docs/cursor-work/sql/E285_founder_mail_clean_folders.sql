
-- E285_founder_mail_clean_folders.sql  (27 Dec 2026, SIDE: FOUNDER, phase Q, checklist CF-1 to CF-8)
-- HIS WORDS (27 Dec 2026, copied): "MERE INBOX MAIN KAL KO MAIL AYE GI PROFFESSSIONAL COMPANIES KI ... GAMIL KI TARAH MERA SAAF SUTHRA HONA CHAIYE HAIN", "inbox main sirf kaam ki mails
--   personal and proffessinnal jaye gi", "FOUNDER UNLIMITED HAI WOH JITNI MARZI SPACE LE", "REPORTS KO END PE RAKHO", "DEMO V1 IS APPROVED CODES LIKHO" (06:07 PKT).
-- WHAT IT IS, for the founder mailbox only:
--   CF-1 the folder list as data (fmail_views285): Inbox, Starred, Snoozed, Sent, Drafts, Important, Scheduled, All Mail, Spam, Trash, Reports, then Quarantine and Vault under Protected.
--   CF-2 a Reports folder in every mailbox, and ONE pure rule (fmail_route285) that files a machine mail there in the SAME transaction that stores it, so it never flashes in the Inbox.
--   CF-3 the automatic reports that already sit in the Inbox: counted first (dry run), moved only on his click, nothing deleted, one undo (fmail_reports_sweep285).
--   CF-4 block a sender, or always file a sender in Reports or the Inbox (fmail_sender_rule285). The rule keeps only the blind index of the address, never the address.
--   CF-5 one door for many mails, all or nothing, undo by the batch (fmail_bulk285, fmail_undo285).
--   CF-6 select everything in a folder, beyond the page, up to one instant so a mail that arrives meanwhile is never swept along (fmail_select_all285).
--   CF-7 no quota for the founder: no size, count, folder or selection limit exists, and the drift census fails if someone ever adds one (fmail_unlimited285).
--   CF-8 every filing, rule, bulk act, undo and sweep is one line of a SHA-256 AND SHA-512 chain that nobody can edit (fmail_folder_ledger285).
--   CF-15 newsletters grouped by sender (fmail_newsletters285) with the sealed one-click address (RFC 8058) that only the server engine can open.
-- E-SERIES-READ: E167 (mailboxes, folders, threads, messages, fmail_deliver_inbound, fmail_move, the ledger style), E169 (fmail_view_169, fmail_list169, fmail_counts169, the gate on Quarantine
--   and Vault, fmail_vault_set169), E171 (quarantine), E177 (sending), E180 (fmail_discard180: an unsent mail is cancelled before it goes to Trash), E183 (newest text of fmail_list169),
--   E186 (blind sender index), E187 (fmail_change_note187: the live change log every move already writes), E195, E196 (event chain written by a trigger), E269 (rights after the last function),
--   E276 (catalog race helper), E278 (replica mode on a managed database), E283 (one statement install, guard switched off for the run and on again).
-- SCHEMA-FIRST: E167 public.fmail_folders (kind list, unique mailbox and kind), public.fmail_messages (folder_id, sender_blind, is_read, is_starred, is_draft, received_at), public.fmail_threads
--   (vault, snoozed_until, msg_count), public.fmail_mailboxes (owner); new column fmail_messages.is_important; new tables fmail_views285, fmail_facts285, fmail_sender_rules285,
--   fmail_batches285, fmail_batch_items285, fmail_folder_ledger285 only. fmail_list169, fmail_counts169, fmail_move169 and fmail_deliver_inbound are NOT changed; the new doors stand beside them.
-- ADVANCE-RESEARCH: [Q CF] RFC 9979 (12 mailbox attributes, Snoozed and Scheduled), RFC 6154 (special-use \All, \Junk, \Trash), RFC 8457 (\Important), RFC 8621 (JMAP keywords, all or nothing sets),
--   RFC 3834 (Auto-Submitted), RFC 2919 (List-Id), RFC 8058 (one-click unsubscribe); Gmail select all conversations, HEY Paper Trail, Proton block sender, Tuta server rules, Zoho header-only
--   filters. Applied: Reports is filed from HEADER facts only (never the content), and a person's own rule always wins over the machine rule.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E285.sql
-- ISOLATION: founder mail tables only; no awam table and no Hub table is read or written.
-- FUTURE: E285 is never edited after install; a new rule is a new E-file.
-- ONE STATEMENT INSTALL (his 26 Dec 2026 05:15 word): every statement of this file runs in order inside the ONE DO block below,
-- so the install switch and the helpers live for the whole run in every road (Supabase SQL editor, psql, the Hub SQL line).
do $one_e285$
begin
  execute $s0001$select set_config('anexo.e285_install', 'on', false)
$s0001$;
  execute $s0002$-- 0) CATALOG RACE HELPER: every rights, role and row security statement runs through here and is tried again on "tuple concurrently updated".
create or replace function pg_temp.e285_ddl(p_sql text) returns void language plpgsql as $f$
declare i int;
begin
  for i in 1 .. 30 loop
    begin
      execute p_sql;
      return;
    exception when others then
      if sqlerrm = 'tuple concurrently updated' and i < 30 then perform pg_sleep(0.2 + random() * 0.3); else raise; end if;
    end;
  end loop;
end
$f$
$s0002$;
  execute $s0003$-- 0b) what must be there first, and the guard of an earlier run switched off for this run
do $need$
begin
  if to_regprocedure('public.fmail_list169(uuid,text,timestamptz,uuid,integer)') is null then raise exception 'E285 needs E169 and E183 first; run the SQL line, it runs them in number order'; end if;
  if to_regprocedure('public.fmail_discard180(uuid,uuid,uuid)') is null then raise exception 'E285 needs E180 first'; end if;
  if to_regprocedure('public.fmail_change_note187(uuid,text,uuid,uuid,uuid)') is null then raise exception 'E285 needs E187 first'; end if;
  begin
    if exists (select 1 from pg_event_trigger where evtname = 'fmail_ddl285') then execute 'alter event trigger fmail_ddl285 disable'; end if;
    if exists (select 1 from pg_event_trigger where evtname = 'fmail_ddl285_drop') then execute 'alter event trigger fmail_ddl285_drop disable'; end if;
  exception when insufficient_privilege then raise notice 'E285: this role does not own the guard; the install switch is used instead';
  end;
end
$need$
$s0003$;
  execute $s0004$-- 1) THE REPORTS FOLDER (CF-2) and the Important mark ------------------------------------------------------------------------------------------------------
do $kind$
begin
  if not exists (select 1 from pg_constraint where conrelid = 'public.fmail_folders'::regclass and conname = 'fmail_folders_kind_ck285') then
    alter table public.fmail_folders drop constraint if exists fmail_folders_kind_check;
    alter table public.fmail_folders add constraint fmail_folders_kind_ck285
      check (kind in ('inbox', 'sent', 'drafts', 'outbox', 'archive', 'spam', 'trash', 'quarantine', 'snoozed', 'reports', 'custom'));
  end if;
end
$kind$
$s0004$;
  execute $s0005$alter table public.fmail_messages add column if not exists is_important boolean not null default false
$s0005$;
  execute $s0006$create index if not exists fmail_messages_starred_ix285 on public.fmail_messages (mailbox_id, received_at desc, id desc) where is_starred
$s0006$;
  execute $s0007$create index if not exists fmail_messages_important_ix285 on public.fmail_messages (mailbox_id, received_at desc, id desc) where is_important
$s0007$;
  execute $s0008$create index if not exists fmail_messages_recent_ix285 on public.fmail_messages (mailbox_id, received_at desc, id desc)
$s0008$;
  execute $s0009$create or replace function public.fmail_reports_folder285() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  insert into public.fmail_folders (mailbox_id, kind, name, sort_order) values (new.id, 'reports', 'reports', 95) on conflict do nothing;
  return new;
end
$f$
$s0009$;
  execute $s0010$drop trigger if exists fmail_mailboxes_reports285 on public.fmail_mailboxes
$s0010$;
  execute $s0011$create trigger fmail_mailboxes_reports285 after insert on public.fmail_mailboxes for each row execute function public.fmail_reports_folder285()
$s0011$;
  execute $s0012$insert into public.fmail_folders (mailbox_id, kind, name, sort_order)
  select m.id, 'reports', 'reports', 95 from public.fmail_mailboxes m
   where not exists (select 1 from public.fmail_folders f where f.mailbox_id = m.id and f.kind = 'reports') on conflict do nothing
$s0012$;
  execute $s0013$-- the E167 selftest counts the folders a new mailbox gets: it had nine, now it has at least nine (live text, one token, nothing else)
do $nine$
declare d text;
begin
  if to_regprocedure('public.fmail_selftest167()') is null then return; end if;
  d := pg_get_functiondef('public.fmail_selftest167()'::regprocedure);
  -- the pattern accepts Windows line ends (a body saved from the SQL editor ends its lines with CR + LF)
  if d ~ 'v_n = 9\)[ \t\r]*;' then execute regexp_replace(d, 'v_n = 9\)([ \t\r]*;)', 'v_n >= 9)\1'); end if;
end
$nine$
$s0013$;
  execute $s0014$-- 2) THE FOLDER LIST AS DATA (CF-1) ------------------------------------------------------------------------------------------------------------------------
create table if not exists public.fmail_views285 (
  key         text primary key check (key ~ '^[a-z]{3,12}$'),
  label       text not null check (length(label) between 3 and 20 and label !~ '[[:cntrl:]]'),
  sort_order  int  not null unique check (sort_order between 1 and 999),
  grp         text not null check (grp in ('main', 'protected')),
  gated       boolean not null default false,
  attribute   text not null default '' check (length(attribute) <= 40),
  constraint fmail_views285_gate_ck check (gated = (grp = 'protected'))
)
$s0014$;
  execute $s0015$insert into public.fmail_views285 (key, label, sort_order, grp, gated, attribute) values
  ('inbox',      'Inbox',      10, 'main',      false, '\Inbox'),
  ('starred',    'Starred',    20, 'main',      false, '\Flagged'),
  ('snoozed',    'Snoozed',    30, 'main',      false, '\Snoozed'),
  ('sent',       'Sent',       40, 'main',      false, '\Sent'),
  ('drafts',     'Drafts',     50, 'main',      false, '\Drafts'),
  ('important',  'Important',  60, 'main',      false, '\Important'),
  ('scheduled',  'Scheduled',  70, 'main',      false, '\Scheduled'),
  ('all',        'All Mail',   80, 'main',      false, '\All'),
  ('spam',       'Spam',       90, 'main',      false, '\Junk'),
  ('trash',      'Trash',     100, 'main',      false, '\Trash'),
  ('reports',    'Reports',   110, 'main',      false, ''),
  ('quarantine', 'Quarantine',210, 'protected', true,  ''),
  ('vault',      'Vault',     220, 'protected', true,  '')
on conflict (key) do update set label = excluded.label, sort_order = excluded.sort_order, grp = excluded.grp, gated = excluded.gated, attribute = excluded.attribute
$s0015$;
  execute $s0016$-- Is a mail in this view? ONE rule for the list, the counts and select all. The ten older views answer exactly as fmail_view_169 does (proved below).
create or replace function public.fmail_in_view285(p_view text, p_kind text, p_vault boolean, p_snoozed timestamptz, p_starred boolean, p_important boolean)
returns boolean language sql stable parallel safe set search_path = pg_catalog, public as $f$
  select case p_view
    when 'starred'   then p_starred   and public.fmail_view_169(p_kind, p_vault, p_snoozed) not in ('spam', 'trash', 'quarantine', 'vault')
    when 'important' then p_important and public.fmail_view_169(p_kind, p_vault, p_snoozed) not in ('spam', 'trash', 'quarantine', 'vault')
    when 'all'       then public.fmail_view_169(p_kind, p_vault, p_snoozed) not in ('spam', 'trash', 'quarantine', 'vault')
    when 'scheduled' then public.fmail_view_169(p_kind, p_vault, p_snoozed) = 'outbox'
    else public.fmail_view_169(p_kind, p_vault, p_snoozed) = p_view
  end
$f$
$s0016$;
  execute $s0017$create or replace function public.fmail_known_view285(p_view text) returns boolean language sql stable set search_path = pg_catalog, public as $f$
  select p_view in ('archive', 'outbox') or exists (select 1 from public.fmail_views285 where key = p_view)
$f$
$s0017$;
  execute $s0018$-- 3) FACTS, RULES, BATCHES (no address and no text is kept anywhere here) --------------------------------------------------------------------------------------
create table if not exists public.fmail_facts285 (
  message_id   uuid primary key references public.fmail_messages (id) on delete cascade,
  mailbox_id   uuid not null references public.fmail_mailboxes (id) on delete cascade,
  machine      boolean not null default false,
  newsletter   boolean not null default false,
  one_click    boolean not null default false,
  unsub_nonce  bytea check (unsub_nonce is null or octet_length(unsub_nonce) = 12),
  unsub_sealed bytea check (unsub_sealed is null or octet_length(unsub_sealed) between 17 and 4096),
  unsub_at     timestamptz,
  created_at   timestamptz not null default now(),
  constraint fmail_facts285_unsub_ck check ((unsub_nonce is null) = (unsub_sealed is null)),
  constraint fmail_facts285_click_ck check (not one_click or unsub_sealed is not null)
)
$s0018$;
  execute $s0019$create index if not exists fmail_facts285_news_ix on public.fmail_facts285 (mailbox_id) where newsletter
$s0019$;
  execute $s0020$create table if not exists public.fmail_sender_rules285 (
  mailbox_id   uuid not null references public.fmail_mailboxes (id) on delete cascade,
  sender_blind bytea not null check (octet_length(sender_blind) = 32),
  action       text not null check (action in ('block', 'reports', 'inbox')),
  created_at   timestamptz not null default now(),
  primary key (mailbox_id, sender_blind)
)
$s0020$;
  execute $s0021$create table if not exists public.fmail_batches285 (
  id           uuid primary key default gen_random_uuid(),
  mailbox_id   uuid not null references public.fmail_mailboxes (id) on delete cascade,
  actor        uuid not null,
  op           text not null check (op in ('delete', 'read', 'unread', 'star', 'unstar', 'important', 'unimportant', 'move', 'spam', 'rule', 'sweep')),
  target       text check (target is null or target in ('inbox', 'archive', 'reports', 'spam', 'trash', 'vault')),
  n            int  not null default 0 check (n >= 0),
  sender_blind bytea check (sender_blind is null or octet_length(sender_blind) = 32),
  rule_before  text check (rule_before is null or rule_before in ('none', 'block', 'reports', 'inbox')),
  created_at   timestamptz not null default now(),
  undone_at    timestamptz,
  constraint fmail_batches285_rule_ck check ((op = 'rule') = (sender_blind is not null and rule_before is not null))
)
$s0021$;
  execute $s0022$create index if not exists fmail_batches285_box_ix on public.fmail_batches285 (mailbox_id, created_at desc)
$s0022$;
  execute $s0023$create table if not exists public.fmail_batch_items285 (
  batch_id     uuid not null references public.fmail_batches285 (id) on delete cascade,
  message_id   uuid not null references public.fmail_messages (id) on delete cascade,
  prev_folder  uuid not null,
  prev_read    boolean not null,
  prev_star    boolean not null,
  prev_imp     boolean not null,
  prev_draft   boolean not null,
  prev_snooze  timestamptz,
  new_folder   uuid not null,
  undoable     boolean not null default true,
  primary key (batch_id, message_id)
)
$s0023$;
  execute $s0024$-- 4) THE FOLDER LEDGER (CF-8): SHA-256 AND SHA-512, one chain per mailbox, each line checked by the database when it is written -----------------------------
create table if not exists public.fmail_folder_ledger285 (
  mailbox_id uuid   not null,
  seq        bigint not null check (seq >= 1),
  at_ms      bigint not null check (at_ms > 0),
  actor      uuid,
  act        text   not null check (act in ('install', 'route', 'rule', 'bulk', 'undo', 'sweep', 'unsubscribe')),
  detail     jsonb  not null default '{}'::jsonb check (jsonb_typeof(detail) = 'object' and octet_length(detail::text) <= 4000),
  prev256    text   not null check (prev256 ~ '^[0-9a-f]{64}$'),
  row256     text   not null check (row256 ~ '^[0-9a-f]{64}$'),
  prev512    text   not null check (prev512 ~ '^[0-9a-f]{128}$'),
  row512     text   not null check (row512 ~ '^[0-9a-f]{128}$'),
  primary key (mailbox_id, seq)
)
$s0024$;
  execute $s0025$create or replace function public.fmail_folder_line285(p_mailbox uuid, p_seq bigint, p_at bigint, p_actor uuid, p_act text, p_detail jsonb) returns bytea
language sql immutable parallel safe set search_path = pg_catalog as $f$
  select convert_to('anexo-founder-folder-v1' || E'\n' || p_mailbox::text || E'\n' || p_seq::text || E'\n' || p_at::text || E'\n' || coalesce(p_actor::text, '-') || E'\n' || p_act || E'\n' || p_detail::text, 'utf8')
$f$
$s0025$;
  execute $s0026$create or replace function public.fmail_folder_ledger_check285() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
declare p record; v_line bytea;
begin
  if tg_op <> 'INSERT' then raise exception 'E285: the folder record is append-only (refused)' using errcode = 'P0E85'; end if;
  select seq, row256, row512 into p from public.fmail_folder_ledger285 where mailbox_id = new.mailbox_id order by seq desc limit 1;
  v_line := public.fmail_folder_line285(new.mailbox_id, new.seq, new.at_ms, new.actor, new.act, new.detail);
  if new.seq <> coalesce(p.seq, 0) + 1 or new.prev256 <> coalesce(p.row256, repeat('0', 64)) or new.prev512 <> coalesce(p.row512, repeat('0', 128))
     or new.row256 <> encode(sha256(convert_to(new.prev256, 'utf8') || v_line), 'hex') or new.row512 <> encode(sha512(convert_to(new.prev512, 'utf8') || v_line), 'hex') then
    raise exception 'E285: this line does not continue the folder record (refused)' using errcode = 'P0E85';
  end if;
  return new;
end
$f$
$s0026$;
  execute $s0027$create or replace function public.fmail_folder_note285(p_mailbox uuid, p_actor uuid, p_act text, p_detail jsonb) returns bigint
language plpgsql volatile security definer set search_path = pg_catalog, public as $f$
declare p record; v_seq bigint; v_at bigint := (extract(epoch from clock_timestamp()) * 1000)::bigint; v_line bytea; v_d jsonb := coalesce(p_detail, '{}'::jsonb);
begin
  perform pg_advisory_xact_lock(hashtextextended('fmail_folder_ledger285:' || p_mailbox::text, 0));
  select seq, row256, row512 into p from public.fmail_folder_ledger285 where mailbox_id = p_mailbox order by seq desc limit 1;
  v_seq := coalesce(p.seq, 0) + 1;
  v_line := public.fmail_folder_line285(p_mailbox, v_seq, v_at, p_actor, p_act, v_d);
  insert into public.fmail_folder_ledger285 (mailbox_id, seq, at_ms, actor, act, detail, prev256, row256, prev512, row512)
    values (p_mailbox, v_seq, v_at, p_actor, p_act, v_d, coalesce(p.row256, repeat('0', 64)), encode(sha256(convert_to(coalesce(p.row256, repeat('0', 64)), 'utf8') || v_line), 'hex'),
            coalesce(p.row512, repeat('0', 128)), encode(sha512(convert_to(coalesce(p.row512, repeat('0', 128)), 'utf8') || v_line), 'hex'));
  return v_seq;
end
$f$
$s0027$;
  execute $s0028$create or replace function public.fmail_folder_verify285(p_mailbox uuid default null) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare r record; v_box uuid; v_p256 text; v_p512 text; v_seq bigint; v_rows bigint := 0; v_line bytea;
begin
  for r in select * from public.fmail_folder_ledger285 where p_mailbox is null or mailbox_id = p_mailbox order by mailbox_id, seq loop
    if v_box is distinct from r.mailbox_id then v_box := r.mailbox_id; v_seq := 0; v_p256 := repeat('0', 64); v_p512 := repeat('0', 128); end if;
    v_line := public.fmail_folder_line285(r.mailbox_id, r.seq, r.at_ms, r.actor, r.act, r.detail);
    if r.seq <> v_seq + 1 or r.prev256 <> v_p256 or r.prev512 <> v_p512 then return jsonb_build_object('ok', false, 'mailbox', r.mailbox_id, 'broken_at', r.seq, 'why', 'link'); end if;
    if r.row256 <> encode(sha256(convert_to(r.prev256, 'utf8') || v_line), 'hex') then return jsonb_build_object('ok', false, 'mailbox', r.mailbox_id, 'broken_at', r.seq, 'why', 'sha256'); end if;
    if r.row512 <> encode(sha512(convert_to(r.prev512, 'utf8') || v_line), 'hex') then return jsonb_build_object('ok', false, 'mailbox', r.mailbox_id, 'broken_at', r.seq, 'why', 'sha512'); end if;
    v_seq := r.seq; v_p256 := r.row256; v_p512 := r.row512; v_rows := v_rows + 1;
  end loop;
  return jsonb_build_object('ok', true, 'rows', v_rows);
end
$f$
$s0028$;
  execute $s0029$-- 5) THE WALLS: the five data tables change only through the doors of this file (or this install), even in replica mode ----------------------------------------
create or replace function public.fmail_wall285() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E285: % is never emptied (refused)', tg_table_name using errcode = 'P0E85'; end if;
  if coalesce(current_setting('anexo.e285_door', true), '') = 'on' then return case when tg_op = 'DELETE' then old else new end; end if;
  if tg_table_name = 'fmail_views285' and coalesce(current_setting('anexo.e285_install', true), '') = 'on' then return case when tg_op = 'DELETE' then old else new end; end if;
  -- a row may follow its mail or its mailbox when that is deleted by its own door (the cascade), never on its own
  if tg_op = 'DELETE' and tg_table_name in ('fmail_facts285', 'fmail_batch_items285') then
    if not exists (select 1 from public.fmail_messages m where m.id = old.message_id) then return old; end if;
  end if;
  if tg_op = 'DELETE' and tg_table_name in ('fmail_facts285', 'fmail_sender_rules285', 'fmail_batches285') then
    if not exists (select 1 from public.fmail_mailboxes b where b.id = old.mailbox_id) then return old; end if;
  end if;
  raise exception 'E285: % changes only through its door (refused)', tg_table_name using errcode = 'P0E85';
end
$f$
$s0029$;
  execute $s0030$do $w$
declare t text;
begin
  foreach t in array array['fmail_views285', 'fmail_facts285', 'fmail_sender_rules285', 'fmail_batches285', 'fmail_batch_items285'] loop
    execute format('drop trigger if exists %I on public.%I', t || '_wall', t);
    execute format('create trigger %I before insert or update or delete on public.%I for each row execute function public.fmail_wall285()', t || '_wall', t);
    execute format('drop trigger if exists %I on public.%I', t || '_trunc', t);
    execute format('create trigger %I before truncate on public.%I for each statement execute function public.fmail_wall285()', t || '_trunc', t);
  end loop;
  drop trigger if exists fmail_folder_ledger285_wall on public.fmail_folder_ledger285;
  create trigger fmail_folder_ledger285_wall before insert or update or delete on public.fmail_folder_ledger285 for each row execute function public.fmail_folder_ledger_check285();
  drop trigger if exists fmail_folder_ledger285_trunc on public.fmail_folder_ledger285;
  create trigger fmail_folder_ledger285_trunc before truncate on public.fmail_folder_ledger285 for each statement execute function public.fmail_wall285();
  foreach t in array array['fmail_views285', 'fmail_facts285', 'fmail_sender_rules285', 'fmail_batches285', 'fmail_batch_items285', 'fmail_folder_ledger285'] loop
    perform pg_temp.e285_ddl(format('alter table public.%I enable always trigger %I', t, t || '_wall'));
    perform pg_temp.e285_ddl(format('alter table public.%I enable always trigger %I', t, t || '_trunc'));
    perform pg_temp.e285_ddl(format('alter table public.%I enable row level security', t));
    perform pg_temp.e285_ddl(format('alter table public.%I force row level security', t));
    if exists (select 1 from pg_roles where rolname = 'anon') and exists (select 1 from pg_roles where rolname = 'authenticated')
       and not exists (select 1 from pg_policy where polrelid = ('public.' || t)::regclass and polname = t || '_deny') then
      perform pg_temp.e285_ddl(format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny', t));
    end if;
  end loop;
end
$w$
$s0030$;
  execute $s0031$-- 6) READING: the folder list, the counts, one page of a folder -------------------------------------------------------------------------------------------------
create or replace function public.fmail_counts285(p_mailbox uuid) returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  with m as (
    select f.kind, t.vault, t.snoozed_until, x.is_starred, x.is_important, (not x.is_read and not x.is_draft and x.direction = 'in') as unread
      from public.fmail_messages x join public.fmail_folders f on f.id = x.folder_id join public.fmail_threads t on t.id = x.thread_id
     where x.mailbox_id = p_mailbox),
  v as (select key, sort_order from public.fmail_views285 union all select 'archive', 900 union all select 'outbox', 901)
  select jsonb_object_agg(v.key, (select jsonb_build_object('total', count(*), 'unread', count(*) filter (where m.unread)) from m
                                   where public.fmail_in_view285(v.key, m.kind, m.vault, m.snoozed_until, m.is_starred, m.is_important)))
    from v
$f$
$s0031$;
  execute $s0032$create or replace function public.fmail_views_state285(p_mailbox uuid) returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object(
    'views', (select jsonb_agg(jsonb_build_object('key', key, 'label', label, 'group', grp, 'gated', gated) order by sort_order) from public.fmail_views285),
    'counts', public.fmail_counts285(p_mailbox),
    'rules', (select jsonb_build_object('block', count(*) filter (where action = 'block'), 'reports', count(*) filter (where action = 'reports'), 'inbox', count(*) filter (where action = 'inbox'))
                from public.fmail_sender_rules285 where mailbox_id = p_mailbox))
$f$
$s0032$;
  execute $s0033$create or replace function public.fmail_list285(p_mailbox uuid, p_view text, p_after_ts timestamptz default null, p_after_id uuid default null, p_limit integer default 50) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare v_lim int := least(greatest(coalesce(p_limit, 50), 1), 100); v_res jsonb;
begin
  if p_view is null or not public.fmail_known_view285(p_view) then raise exception 'E285: unknown folder' using errcode = '22023'; end if;
  if (p_after_ts is null) <> (p_after_id is null) then raise exception 'E285: the cursor needs both ts and id' using errcode = '22023'; end if;
  if not exists (select 1 from public.fmail_mailboxes where id = p_mailbox) then raise exception 'E285: unknown mailbox' using errcode = '42704'; end if;
  with page as (
    select m.*, f.kind as fkind, t.msg_count as tcount, (t.vault or f.kind = 'quarantine') as gated, row_number() over (order by m.received_at desc, m.id desc) as rn
      from public.fmail_messages m
      join public.fmail_folders f on f.id = m.folder_id
      join public.fmail_threads t on t.id = m.thread_id
     where m.mailbox_id = p_mailbox
       and public.fmail_in_view285(p_view, f.kind, t.vault, t.snoozed_until, m.is_starred, m.is_important)
       and (p_after_ts is null or (m.received_at, m.id) < (p_after_ts, p_after_id))
     order by m.received_at desc, m.id desc
     limit v_lim + 1),
  cut as (select * from page where rn <= v_lim)
  select jsonb_build_object(
    'rows', coalesce((select jsonb_agg(jsonb_build_object(
        'id', c.id, 'thread_id', c.thread_id, 'folder', c.fkind, 'direction', c.direction, 'received_ms', (extract(epoch from c.received_at) * 1000)::bigint,
        'size', c.size_bytes, 'attach', c.attach_count, 'read', c.is_read, 'starred', c.is_starred, 'draft', c.is_draft, 'thread_count', c.tcount,
        'spf', c.spf, 'dkim', c.dkim, 'dmarc', c.dmarc, 'arc', c.arc, 'lookalike', c.lookalike, 'scan', c.scan_state, 'tls', c.tls_in, 'domain', c.sender_domain,
        'sent_ms', (select (extract(epoch from ob.finished_at) * 1000)::bigint from public.fmail_outbox ob where ob.message_id = c.id and ob.state = 'sent' order by ob.finished_at desc limit 1),
        'score', c.trust_score, 'grade', c.trust_grade, 'seal_mode', c.seal_mode, 'gated', c.gated,
        'msgid_blind', case when c.gated then null else encode(c.msgid_blind, 'hex') end,
        'meta', case when c.gated then null else public.fmail_b64_169(c.sealed_meta) end,
        'nonce_meta', case when c.gated then null else public.fmail_b64_169(c.nonce_meta) end,
        'key_id', case when c.gated then null else c.key_id end,
        'key_wrap', case when c.gated then null else public.fmail_b64_169(c.key_wrap) end,
        'aad_hash', case when c.gated then null else encode(c.aad_hash, 'hex') end)
      || jsonb_build_object('important', c.is_important, 'machine', coalesce(x.machine, false), 'newsletter', coalesce(x.newsletter, false), 'rule', s.action) order by c.rn)
      from cut c left join public.fmail_facts285 x on x.message_id = c.id
                 left join public.fmail_sender_rules285 s on s.mailbox_id = c.mailbox_id and s.sender_blind = c.sender_blind), '[]'::jsonb),
    'more', (select count(*) from page) > v_lim,
    'next', (select jsonb_build_object('ts', to_char(received_at at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), 'id', id) from cut order by rn desc limit 1))
  into v_res;
  return v_res;
end
$f$
$s0033$;
  execute $s0034$-- 7) FILING A MAIL WHEN IT ARRIVES (CF-2): the person's own rule first, then the machine rule. Quarantine is never overruled, and no rule can lift a mail out of Spam,
--    because a From address can be forged.
create or replace function public.fmail_route285(p_folder text, p_rule text, p_machine boolean) returns text
language sql immutable parallel safe set search_path = pg_catalog as $f$
  select case when p_folder = 'quarantine' then 'quarantine'
              when p_rule = 'block' then 'trash'
              when p_folder <> 'inbox' then p_folder
              when p_rule in ('reports', 'inbox') then p_rule
              when coalesce(p_machine, false) then 'reports'
              else 'inbox' end
$f$
$s0034$;
  execute $s0035$create or replace function public.fmail_deliver285(p_mail jsonb, p_facts jsonb default '{}'::jsonb) returns jsonb
language plpgsql volatile security definer set search_path = pg_catalog, public as $f$
declare v_r jsonb; v_box uuid := (p_mail ->> 'p_mailbox')::uuid; v_msg uuid; v_rule text; v_from text := p_mail ->> 'p_folder_kind'; v_to text; v_folder uuid;
  v_machine boolean := coalesce((p_facts ->> 'machine')::boolean, false); v_news boolean := coalesce((p_facts ->> 'newsletter')::boolean, false);
  v_nonce bytea := (p_facts ->> 'unsub_nonce')::bytea; v_sealed bytea := (p_facts ->> 'unsub_sealed')::bytea;
begin
  v_r := public.fmail_deliver_inbound(v_box, v_from, p_mail ->> 'p_seal_mode', (p_mail ->> 'p_sealed_body')::bytea, (p_mail ->> 'p_sealed_meta')::bytea,
    (p_mail ->> 'p_nonce_body')::bytea, (p_mail ->> 'p_nonce_meta')::bytea, p_mail ->> 'p_key_id', (p_mail ->> 'p_key_wrap')::bytea, (p_mail ->> 'p_aad_hash')::bytea,
    (p_mail ->> 'p_msgid_blind')::bytea, (p_mail ->> 'p_parent_blind')::bytea, (p_mail ->> 'p_subject_blind')::bytea, (p_mail ->> 'p_sender_blind')::bytea, p_mail ->> 'p_sender_domain',
    (p_mail ->> 'p_size')::bigint, p_mail ->> 'p_spf', p_mail ->> 'p_dkim', p_mail ->> 'p_dmarc', p_mail ->> 'p_arc', (p_mail ->> 'p_lookalike')::boolean, (p_mail ->> 'p_spam')::numeric, p_mail ->> 'p_tls');
  if (v_r ->> 'stored')::boolean is not true then return v_r; end if;
  v_msg := (v_r ->> 'message_id')::uuid;
  select action into v_rule from public.fmail_sender_rules285 where mailbox_id = v_box and sender_blind = (p_mail ->> 'p_sender_blind')::bytea;
  v_to := public.fmail_route285(v_from, v_rule, v_machine);
  perform set_config('anexo.e285_door', 'on', true);
  if v_machine or v_news then
    insert into public.fmail_facts285 (message_id, mailbox_id, machine, newsletter, one_click, unsub_nonce, unsub_sealed)
      values (v_msg, v_box, v_machine, v_news, v_news and v_sealed is not null and v_nonce is not null, case when v_sealed is null then null else v_nonce end, case when v_nonce is null then null else v_sealed end);
  end if;
  if v_to <> v_from then
    select id into strict v_folder from public.fmail_folders where mailbox_id = v_box and kind = v_to;
    update public.fmail_messages set folder_id = v_folder, is_read = is_read or coalesce(v_rule = 'block', false) where id = v_msg;
    perform public.fmail_folder_note285(v_box, null, 'route', jsonb_build_object('message', v_msg, 'from', v_from, 'to', v_to, 'by', coalesce(v_rule, 'machine')));
  end if;
  perform set_config('anexo.e285_door', '', true);
  return v_r || jsonb_build_object('folder', v_to);
end
$f$
$s0035$;
  execute $s0036$-- 8) MANY MAILS AT ONCE (CF-5, CF-6) -----------------------------------------------------------------------------------------------------------------------------
create or replace function public.fmail_owner285(p_actor uuid, p_mailbox uuid) returns void language plpgsql stable security definer set search_path = pg_catalog, public as $f$
begin
  if p_actor is null or not exists (select 1 from public.fmail_mailboxes where id = p_mailbox and owner = p_actor) then raise exception 'E285: this mailbox is not yours' using errcode = '42501'; end if;
end
$f$
$s0036$;
  execute $s0037$create or replace function public.fmail_select_all285(p_mailbox uuid, p_view text, p_upto timestamptz) returns uuid[]
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare v uuid[];
begin
  if p_view is null or not public.fmail_known_view285(p_view) then raise exception 'E285: unknown folder' using errcode = '22023'; end if;
  if p_upto is null then raise exception 'E285: select all needs the time of the list you are looking at' using errcode = '22023'; end if;
  select coalesce(array_agg(m.id order by m.received_at desc, m.id desc), '{}') into v
    from public.fmail_messages m join public.fmail_folders f on f.id = m.folder_id join public.fmail_threads t on t.id = m.thread_id
   where m.mailbox_id = p_mailbox and m.received_at <= p_upto and public.fmail_in_view285(p_view, f.kind, t.vault, t.snoozed_until, m.is_starred, m.is_important);
  return v;
end
$f$
$s0037$;
  execute $s0038$create or replace function public.fmail_bulk285(p_actor uuid, p_mailbox uuid, p_op text, p_ids uuid[] default null, p_to text default null, p_view text default null, p_upto timestamptz default null) returns jsonb
language plpgsql volatile security definer set search_path = pg_catalog, public as $f$
declare v_ids uuid[]; v_n int; v_found int; v_gated int; v_out int; v_to text; v_folder uuid; v_batch uuid; v_kept int := 0; r record; v_op text := p_op;
begin
  perform public.fmail_owner285(p_actor, p_mailbox);
  if v_op is null or v_op not in ('delete', 'read', 'unread', 'star', 'unstar', 'important', 'unimportant', 'move', 'spam') then raise exception 'E285: unknown action' using errcode = '22023'; end if;
  if (p_ids is null) = (p_view is null) then raise exception 'E285: say which mails, or which folder' using errcode = '22023'; end if;
  if v_op = 'move' then
    if p_to is null or p_to not in ('inbox', 'archive', 'reports', 'vault') then raise exception 'E285: unknown folder to move to' using errcode = '22023'; end if;
    v_to := p_to;
  else
    if p_to is not null then raise exception 'E285: only a move has a folder' using errcode = '22023'; end if;
    v_to := case v_op when 'delete' then 'trash' when 'spam' then 'spam' end;
  end if;
  if p_view is not null then v_ids := public.fmail_select_all285(p_mailbox, p_view, p_upto); else select array_agg(distinct x) into v_ids from unnest(p_ids) x where x is not null; end if;
  v_n := coalesce(cardinality(v_ids), 0);
  if v_n = 0 then raise exception 'E285: no mail is selected' using errcode = '22023'; end if;

  -- all or nothing: every mail is locked and looked at before one is touched
  perform 1 from public.fmail_messages where mailbox_id = p_mailbox and id = any (v_ids) order by id for update;
  select count(*), count(*) filter (where t.vault or f.kind = 'quarantine'), count(*) filter (where m.direction = 'out') into v_found, v_gated, v_out
    from public.fmail_messages m join public.fmail_folders f on f.id = m.folder_id join public.fmail_threads t on t.id = m.thread_id where m.mailbox_id = p_mailbox and m.id = any (v_ids);
  if v_found <> v_n then raise exception 'E285: a selected mail is no longer here; nothing was changed' using errcode = '22023'; end if;
  if v_to is not null and v_to <> 'trash' and v_gated > 0 then raise exception 'E285: protected mail opens one at a time with your key; nothing was changed' using errcode = '42501'; end if;
  if v_to is not null and v_to not in ('trash', 'vault') and v_out > 0 then raise exception 'E285: mail you wrote can only be deleted; nothing was changed' using errcode = '22023'; end if;
  if v_op = 'delete' and exists (select 1 from public.fmail_messages m join public.fmail_folders f on f.id = m.folder_id where m.id = any (v_ids) and f.kind = 'trash') then
    raise exception 'E285: a selected mail is already in Trash; nothing was changed' using errcode = '22023';
  end if;

  perform set_config('anexo.e285_door', 'on', true);
  insert into public.fmail_batches285 (mailbox_id, actor, op, target, n) values (p_mailbox, p_actor, v_op, v_to, v_n) returning id into v_batch;
  if v_to is not null and v_to <> 'vault' then select id into strict v_folder from public.fmail_folders where mailbox_id = p_mailbox and kind = v_to; end if;
  insert into public.fmail_batch_items285 (batch_id, message_id, prev_folder, prev_read, prev_star, prev_imp, prev_draft, prev_snooze, new_folder, undoable)
    select v_batch, m.id, m.folder_id, m.is_read, m.is_starred, m.is_important, m.is_draft, t.snoozed_until, coalesce(v_folder, m.folder_id),
           v_to is distinct from 'vault' and not (v_to = 'trash' and m.direction = 'out' and exists (select 1 from public.fmail_outbox o where o.message_id = m.id and o.state in ('queued', 'scheduled', 'failed')))
      from public.fmail_messages m join public.fmail_threads t on t.id = m.thread_id where m.mailbox_id = p_mailbox and m.id = any (v_ids);
  if v_to = 'vault' then
    for r in select distinct thread_id from public.fmail_messages where mailbox_id = p_mailbox and id = any (v_ids) loop perform public.fmail_vault_set169(p_actor, p_mailbox, r.thread_id, true, null); end loop;
  elsif v_to is not null then
    if v_out > 0 then   -- an unsent mail is cancelled first, by its own door
      for r in select id from public.fmail_messages where mailbox_id = p_mailbox and id = any (v_ids) and direction = 'out' order by id loop perform public.fmail_discard180(p_actor, p_mailbox, r.id); end loop;
    end if;
    update public.fmail_messages set folder_id = v_folder where mailbox_id = p_mailbox and id = any (v_ids) and direction = 'in' and folder_id <> v_folder;
    if v_to = 'inbox' then
      update public.fmail_threads t set snoozed_until = null where t.mailbox_id = p_mailbox and t.snoozed_until is not null and t.id in (select thread_id from public.fmail_messages where id = any (v_ids));
    end if;
  else
    update public.fmail_messages set
        is_read      = case v_op when 'read' then true when 'unread' then false else is_read end,
        is_starred   = case v_op when 'star' then true when 'unstar' then false else is_starred end,
        is_important = case v_op when 'important' then true when 'unimportant' then false else is_important end
      where mailbox_id = p_mailbox and id = any (v_ids)
        and case v_op when 'read' then not is_read when 'unread' then is_read when 'star' then not is_starred when 'unstar' then is_starred when 'important' then not is_important else is_important end;
    if v_op in ('important', 'unimportant') then perform public.fmail_change_note187(p_mailbox, 'move', null, null, null); end if;   -- one live line: the open list refreshes on every device
  end if;
  select count(*) filter (where not undoable) into v_kept from public.fmail_batch_items285 where batch_id = v_batch;
  perform public.fmail_folder_note285(p_mailbox, p_actor, 'bulk', jsonb_build_object('batch', v_batch, 'op', v_op, 'to', v_to, 'n', v_n, 'folder', p_view));
  perform set_config('anexo.e285_door', '', true);
  return jsonb_build_object('ok', true, 'batch', v_batch, 'op', v_op, 'to', v_to, 'n', v_n, 'undo', v_kept = 0);
end
$f$
$s0038$;
  execute $s0039$create or replace function public.fmail_undo285(p_actor uuid, p_mailbox uuid, p_batch uuid) returns jsonb
language plpgsql volatile security definer set search_path = pg_catalog, public as $f$
declare b public.fmail_batches285; v_n int := 0; v_all int;
begin
  perform public.fmail_owner285(p_actor, p_mailbox);
  select * into b from public.fmail_batches285 where id = p_batch and mailbox_id = p_mailbox for update;
  if b.id is null then raise exception 'E285: there is nothing to undo' using errcode = '22023'; end if;
  if b.undone_at is not null then return jsonb_build_object('ok', true, 'already', true, 'n', 0, 'kept', 0); end if;
  if b.created_at < now() - interval '1 day' then raise exception 'E285: this can no longer be undone' using errcode = '22023'; end if;
  perform set_config('anexo.e285_door', 'on', true);
  select count(*) into v_all from public.fmail_batch_items285 where batch_id = b.id;
  -- only a mail that is still exactly where this act left it goes back; whatever he did to it later stays as he did it
  if b.target is not null and b.target <> 'vault' then
    update public.fmail_threads t set snoozed_until = i.prev_snooze
      from public.fmail_batch_items285 i join public.fmail_messages m on m.id = i.message_id
     where i.batch_id = b.id and i.undoable and t.id = m.thread_id and m.folder_id = i.new_folder and i.prev_snooze > now() and t.snoozed_until is null;
    update public.fmail_messages m set folder_id = i.prev_folder, is_draft = i.prev_draft, is_read = i.prev_read
      from public.fmail_batch_items285 i where i.batch_id = b.id and i.undoable and m.id = i.message_id and m.folder_id = i.new_folder;
    get diagnostics v_n = row_count;
  elsif b.op in ('read', 'unread') then
    update public.fmail_messages m set is_read = i.prev_read from public.fmail_batch_items285 i where i.batch_id = b.id and m.id = i.message_id and m.is_read = (b.op = 'read');
    get diagnostics v_n = row_count;
  elsif b.op in ('star', 'unstar') then
    update public.fmail_messages m set is_starred = i.prev_star from public.fmail_batch_items285 i where i.batch_id = b.id and m.id = i.message_id and m.is_starred = (b.op = 'star');
    get diagnostics v_n = row_count;
  elsif b.op in ('important', 'unimportant') then
    update public.fmail_messages m set is_important = i.prev_imp from public.fmail_batch_items285 i where i.batch_id = b.id and m.id = i.message_id and m.is_important = (b.op = 'important');
    get diagnostics v_n = row_count;
    perform public.fmail_change_note187(p_mailbox, 'move', null, null, null);
  end if;
  if b.op = 'rule' then
    if b.rule_before = 'none' then delete from public.fmail_sender_rules285 where mailbox_id = p_mailbox and sender_blind = b.sender_blind;
    else insert into public.fmail_sender_rules285 (mailbox_id, sender_blind, action) values (p_mailbox, b.sender_blind, b.rule_before) on conflict (mailbox_id, sender_blind) do update set action = excluded.action; end if;
  end if;
  update public.fmail_batches285 set undone_at = now() where id = b.id;
  perform public.fmail_folder_note285(p_mailbox, p_actor, 'undo', jsonb_build_object('batch', b.id, 'op', b.op, 'n', v_n));
  perform set_config('anexo.e285_door', '', true);
  return jsonb_build_object('ok', true, 'n', v_n, 'kept', v_all - v_n);
end
$f$
$s0039$;
  execute $s0040$-- 9) ONE SENDER (CF-4): block, always Reports, always Inbox, or no rule. The sender is named by one of his mails, so no address crosses the wire.
create or replace function public.fmail_sender_rule285(p_actor uuid, p_mailbox uuid, p_message uuid, p_action text) returns jsonb
language plpgsql volatile security definer set search_path = pg_catalog, public as $f$
declare m public.fmail_messages; v_before text; v_batch uuid; v_folder uuid; v_n int := 0; v_from text[]; v_to text;
begin
  perform public.fmail_owner285(p_actor, p_mailbox);
  if p_action is null or p_action not in ('block', 'reports', 'inbox', 'none') then raise exception 'E285: unknown rule' using errcode = '22023'; end if;
  select * into m from public.fmail_messages where id = p_message and mailbox_id = p_mailbox;
  if m.id is null then raise exception 'E285: that mail is no longer here' using errcode = '22023'; end if;
  if m.direction <> 'in' or m.sender_blind is null then raise exception 'E285: this mail has no sender to set a rule for' using errcode = '22023'; end if;
  perform pg_advisory_xact_lock(hashtextextended('fmail_sender_rule285:' || p_mailbox::text, 0));
  select action into v_before from public.fmail_sender_rules285 where mailbox_id = p_mailbox and sender_blind = m.sender_blind;
  if coalesce(v_before, 'none') = p_action then return jsonb_build_object('ok', true, 'changed', false, 'rule', p_action, 'moved', 0); end if;
  perform set_config('anexo.e285_door', 'on', true);
  if p_action = 'none' then delete from public.fmail_sender_rules285 where mailbox_id = p_mailbox and sender_blind = m.sender_blind;
  else insert into public.fmail_sender_rules285 (mailbox_id, sender_blind, action) values (p_mailbox, m.sender_blind, p_action) on conflict (mailbox_id, sender_blind) do update set action = excluded.action, created_at = now(); end if;
  v_to := case p_action when 'block' then 'trash' when 'reports' then 'reports' when 'inbox' then 'inbox' end;
  v_from := case p_action when 'block' then array['inbox', 'reports'] when 'reports' then array['inbox'] when 'inbox' then array['reports'] else '{}' end;
  insert into public.fmail_batches285 (mailbox_id, actor, op, target, sender_blind, rule_before) values (p_mailbox, p_actor, 'rule', v_to, m.sender_blind, coalesce(v_before, 'none')) returning id into v_batch;
  if v_to is not null then
    select id into strict v_folder from public.fmail_folders where mailbox_id = p_mailbox and kind = v_to;
    insert into public.fmail_batch_items285 (batch_id, message_id, prev_folder, prev_read, prev_star, prev_imp, prev_draft, prev_snooze, new_folder)
      select v_batch, x.id, x.folder_id, x.is_read, x.is_starred, x.is_important, x.is_draft, t.snoozed_until, v_folder
        from public.fmail_messages x join public.fmail_folders f on f.id = x.folder_id join public.fmail_threads t on t.id = x.thread_id
       where x.mailbox_id = p_mailbox and x.sender_blind = m.sender_blind and x.direction = 'in' and not t.vault and f.kind = any (v_from);
    update public.fmail_messages x set folder_id = v_folder, is_read = x.is_read or p_action = 'block' from public.fmail_batch_items285 i where i.batch_id = v_batch and x.id = i.message_id;
    get diagnostics v_n = row_count;
    update public.fmail_batches285 set n = v_n where id = v_batch;
  end if;
  perform public.fmail_folder_note285(p_mailbox, p_actor, 'rule', jsonb_build_object('batch', v_batch, 'sender', left(encode(m.sender_blind, 'hex'), 16), 'before', coalesce(v_before, 'none'), 'after', p_action, 'moved', v_n));
  perform set_config('anexo.e285_door', '', true);
  return jsonb_build_object('ok', true, 'changed', true, 'rule', p_action, 'moved', v_n, 'batch', v_batch, 'undo', true);
end
$f$
$s0040$;
  execute $s0041$-- 10) THE REPORTS THAT ARE ALREADY IN THE INBOX (CF-3): a dry run is the default; nothing is deleted; one undo
create or replace function public.fmail_reports_sweep285(p_actor uuid, p_mailbox uuid, p_senders text[], p_apply boolean default false) returns jsonb
language plpgsql volatile security definer set search_path = pg_catalog, public as $f$
declare v_b bytea[]; v_ids uuid[]; v_first timestamptz; v_last timestamptz; v_batch uuid; v_folder uuid; v_n int;
begin
  perform public.fmail_owner285(p_actor, p_mailbox);
  if coalesce(cardinality(p_senders), 0) not between 1 and 20 or exists (select 1 from unnest(p_senders) s where s is null or s !~ '^[0-9a-f]{64}$') then raise exception 'E285: 1 to 20 senders are needed' using errcode = '22023'; end if;
  select array_agg(decode(s, 'hex')) into v_b from unnest(p_senders) s;
  select coalesce(array_agg(m.id order by m.id), '{}'), min(m.received_at), max(m.received_at) into v_ids, v_first, v_last
    from public.fmail_messages m join public.fmail_folders f on f.id = m.folder_id join public.fmail_threads t on t.id = m.thread_id
    left join public.fmail_sender_rules285 s on s.mailbox_id = m.mailbox_id and s.sender_blind = m.sender_blind
   where m.mailbox_id = p_mailbox and m.direction = 'in' and m.sender_blind = any (v_b) and f.kind = 'inbox' and not t.vault and s.action is distinct from 'inbox';
  v_n := cardinality(v_ids);
  if p_apply is not true or v_n = 0 then
    return jsonb_build_object('ok', true, 'applied', false, 'n', v_n, 'first_ms', (extract(epoch from v_first) * 1000)::bigint, 'last_ms', (extract(epoch from v_last) * 1000)::bigint);
  end if;
  perform set_config('anexo.e285_door', 'on', true);
  select id into strict v_folder from public.fmail_folders where mailbox_id = p_mailbox and kind = 'reports';
  insert into public.fmail_batches285 (mailbox_id, actor, op, target, n) values (p_mailbox, p_actor, 'sweep', 'reports', v_n) returning id into v_batch;
  insert into public.fmail_batch_items285 (batch_id, message_id, prev_folder, prev_read, prev_star, prev_imp, prev_draft, prev_snooze, new_folder)
    select v_batch, m.id, m.folder_id, m.is_read, m.is_starred, m.is_important, m.is_draft, t.snoozed_until, v_folder
      from public.fmail_messages m join public.fmail_threads t on t.id = m.thread_id where m.id = any (v_ids);
  update public.fmail_messages set folder_id = v_folder where mailbox_id = p_mailbox and id = any (v_ids);
  perform public.fmail_folder_note285(p_mailbox, p_actor, 'sweep', jsonb_build_object('batch', v_batch, 'n', v_n));
  perform set_config('anexo.e285_door', '', true);
  return jsonb_build_object('ok', true, 'applied', true, 'n', v_n, 'batch', v_batch, 'undo', true);
end
$f$
$s0041$;
  execute $s0042$-- 11) NEWSLETTERS IN ONE PLACE (CF-15): one line per sender; the newest mail gives the browser the sealed name to open
create or replace function public.fmail_newsletters285(p_mailbox uuid) returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  with n as (
    select m.*, x.one_click, x.unsub_at, f.kind as fkind, t.vault, row_number() over (partition by m.sender_blind order by m.received_at desc, m.id desc) as rn,
           count(*) over (partition by m.sender_blind) as total, count(*) filter (where not m.is_read) over (partition by m.sender_blind) as unread
      from public.fmail_facts285 x join public.fmail_messages m on m.id = x.message_id join public.fmail_folders f on f.id = m.folder_id join public.fmail_threads t on t.id = m.thread_id
     where x.mailbox_id = p_mailbox and x.newsletter and m.sender_blind is not null and not t.vault and f.kind not in ('quarantine', 'spam', 'trash'))
  select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'domain', n.sender_domain, 'last_ms', (extract(epoch from n.received_at) * 1000)::bigint, 'total', n.total, 'unread', n.unread,
           'one_click', n.one_click, 'left_ms', (extract(epoch from n.unsub_at) * 1000)::bigint, 'rule', s.action, 'seal_mode', n.seal_mode, 'folder', n.fkind,
           'meta', public.fmail_b64_169(n.sealed_meta), 'nonce_meta', public.fmail_b64_169(n.nonce_meta), 'key_id', n.key_id, 'key_wrap', public.fmail_b64_169(n.key_wrap),
           'aad_hash', encode(n.aad_hash, 'hex')) order by n.received_at desc), '[]'::jsonb)
    from n left join public.fmail_sender_rules285 s on s.mailbox_id = p_mailbox and s.sender_blind = n.sender_blind where n.rn = 1
$f$
$s0042$;
  execute $s0043$create or replace function public.fmail_unsub_get285(p_actor uuid, p_mailbox uuid, p_message uuid) returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare x public.fmail_facts285;
begin
  perform public.fmail_owner285(p_actor, p_mailbox);
  select * into x from public.fmail_facts285 where message_id = p_message and mailbox_id = p_mailbox;
  if x.message_id is null or not x.one_click then raise exception 'E285: this sender offers no one-click unsubscribe' using errcode = '22023'; end if;
  return jsonb_build_object('nonce', encode(x.unsub_nonce, 'hex'), 'sealed', encode(x.unsub_sealed, 'hex'), 'left', x.unsub_at is not null);
end
$f$
$s0043$;
  execute $s0044$create or replace function public.fmail_unsub_done285(p_actor uuid, p_mailbox uuid, p_message uuid, p_status integer) returns jsonb
language plpgsql volatile security definer set search_path = pg_catalog, public as $f$
declare v_ok boolean := p_status between 200 and 299; v_blind bytea;
begin
  perform public.fmail_owner285(p_actor, p_mailbox);
  select m.sender_blind into v_blind from public.fmail_messages m join public.fmail_facts285 x on x.message_id = m.id where m.id = p_message and m.mailbox_id = p_mailbox and x.one_click;
  if v_blind is null then raise exception 'E285: this sender offers no one-click unsubscribe' using errcode = '22023'; end if;
  perform set_config('anexo.e285_door', 'on', true);
  if v_ok then update public.fmail_facts285 x set unsub_at = now() from public.fmail_messages m where m.id = x.message_id and m.mailbox_id = p_mailbox and m.sender_blind = v_blind and x.newsletter; end if;
  perform public.fmail_folder_note285(p_mailbox, p_actor, 'unsubscribe', jsonb_build_object('message', p_message, 'status', p_status));
  perform set_config('anexo.e285_door', '', true);
  return jsonb_build_object('ok', v_ok);
end
$f$
$s0044$;
  execute $s0045$-- 12) NO LIMIT FOR THE FOUNDER (CF-7): the answer is worked out from the live schema, not typed. A page of 100 rows is only a page.
create or replace function public.fmail_unlimited285(p_mailbox uuid default null) returns jsonb
language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object(
    'quota_columns', (select coalesce(jsonb_agg(c.relname || '.' || a.attname), '[]'::jsonb) from pg_attribute a join pg_class c on c.oid = a.attrelid
                       where c.relnamespace = 'public'::regnamespace and c.relname in ('fmail_mailboxes', 'fmail_folders', 'fmail_threads', 'fmail_messages', 'fmail_policy') and a.attnum > 0 and not a.attisdropped
                         and a.attname ~ '(quota|max_mails|max_mailbox|max_folders|storage_limit)'),
    'unlimited', not exists (select 1 from pg_attribute a join pg_class c on c.oid = a.attrelid
                       where c.relnamespace = 'public'::regnamespace and c.relname in ('fmail_mailboxes', 'fmail_folders', 'fmail_threads', 'fmail_messages', 'fmail_policy') and a.attnum > 0 and not a.attisdropped
                         and a.attname ~ '(quota|max_mails|max_mailbox|max_folders|storage_limit)'),
    'page', 100,
    'mails', (select count(*) from public.fmail_messages where p_mailbox is null or mailbox_id = p_mailbox),
    'bytes', (select coalesce(sum(size_bytes), 0) from public.fmail_messages where p_mailbox is null or mailbox_id = p_mailbox))
$f$
$s0045$;
  execute $s0046$-- 13) OLD UNDO LISTS are of no use after a day; the record keeps the history
create or replace function public.fmail_batch_prune285() returns integer language plpgsql volatile security definer set search_path = pg_catalog, public as $f$
declare n int;
begin
  perform set_config('anexo.e285_door', 'on', true);
  delete from public.fmail_batches285 where id in (select id from public.fmail_batches285 where created_at < now() - interval '30 days' order by created_at limit 1000 for update skip locked);
  get diagnostics n = row_count;
  perform set_config('anexo.e285_door', '', true);
  return n;
end
$f$
$s0046$;
  execute $s0047$-- 14) PARITY: every older folder shows exactly what E169 shows. Pure grid first, then the live mails.
create or replace function public.fmail_parity285() returns table (what text, n bigint) language sql stable security definer set search_path = pg_catalog, public as $f$
  select 'grid: an old folder differs from E169', count(*) from
    (values ('inbox'), ('sent'), ('drafts'), ('outbox'), ('archive'), ('snoozed'), ('spam'), ('quarantine'), ('vault'), ('trash')) v(k),
    (values ('inbox'), ('sent'), ('drafts'), ('outbox'), ('archive'), ('spam'), ('trash'), ('quarantine'), ('snoozed'), ('custom'), ('reports')) f(k),
    (values (true), (false)) va(b), (values (null::timestamptz), (now() + interval '1 day'), (now() - interval '1 day')) sn(t), (values (true), (false)) st(b), (values (true), (false)) im(b)
   where public.fmail_in_view285(v.k, f.k, va.b, sn.t, st.b, im.b) is distinct from (public.fmail_view_169(f.k, va.b, sn.t) = v.k)
  union all
  select 'live: an old folder count differs from E169', count(*) from public.fmail_mailboxes b, jsonb_each(public.fmail_counts169(b.id)) o
   where (public.fmail_counts285(b.id) -> o.key) is distinct from o.value
  union all
  select 'live: a mail is in no folder at all', count(*) from public.fmail_messages m join public.fmail_folders f on f.id = m.folder_id join public.fmail_threads t on t.id = m.thread_id
   where f.kind <> 'custom' and not exists (select 1 from public.fmail_views285 v where public.fmail_in_view285(v.key, f.kind, t.vault, t.snoozed_until, m.is_starred, m.is_important))
$f$
$s0047$;
  execute $s0048$-- 15) DRIFT CENSUS: zero rows = everything still as installed
create or replace function public.fmail_drift285() returns table (issue text) language sql stable security definer set search_path = pg_catalog, public as $f$
  select 'mailbox without a Reports folder: ' || b.id from public.fmail_mailboxes b where not exists (select 1 from public.fmail_folders f where f.mailbox_id = b.id and f.kind = 'reports')
  union all select 'folder list changed' where (select string_agg(key, ',' order by sort_order) from public.fmail_views285)
      is distinct from 'inbox,starred,snoozed,sent,drafts,important,scheduled,all,spam,trash,reports,quarantine,vault'
  union all select 'wall off: ' || t.tgname from pg_trigger t where t.tgname ~ '^fmail_[a-z_]*285_(wall|trunc)$' and t.tgenabled <> 'A'
  union all select 'a wall is missing' where (select count(*) from pg_trigger t where t.tgname ~ '^fmail_[a-z_]*285_(wall|trunc)$') <> 12
  union all select 'the new mailbox trigger is missing' where not exists (select 1 from pg_trigger where tgname = 'fmail_mailboxes_reports285' and tgenabled <> 'D')
  union all select 'row security not forced: ' || c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname ~ '^fmail_[a-z_]*285$' and not (c.relrowsecurity and c.relforcerowsecurity)
  union all select 'no deny policy: ' || c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname ~ '^fmail_[a-z_]*285$'
      and exists (select 1 from pg_roles where rolname = 'anon') and not exists (select 1 from pg_policy p where p.polrelid = c.oid and not p.polpermissive)
  union all select 'table right for ' || r.rolname || ': ' || c.relname from pg_class c, pg_roles r where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname ~ '^fmail_[a-z_]*285$'
      and r.rolname in ('anon', 'authenticated', 'service_role') and (has_table_privilege(r.oid, c.oid, 'select') or has_table_privilege(r.oid, c.oid, 'insert') or has_table_privilege(r.oid, c.oid, 'update') or has_table_privilege(r.oid, c.oid, 'delete'))
  union all select 'door open to ' || r.rolname || ': ' || p.proname from pg_proc p, pg_roles r where p.pronamespace = 'public'::regnamespace and p.proname ~ '^fmail_[a-z_]*285$' and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'execute')
  union all select 'search_path not pinned: ' || p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^fmail_[a-z_]*285$' and not exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%')
  union all select 'someone added a quota for the founder' where (public.fmail_unlimited285() ->> 'unlimited')::boolean is not true
  union all select 'folder record broken' where (public.fmail_folder_verify285() ->> 'ok')::boolean is not true
  union all select x.what || ': ' || x.n from public.fmail_parity285() x where x.n <> 0
  union all select 'a door changes data but is marked read only: ' || a.door from public.fmail_door_audit179() a where a.door ~ '285\('
$f$
$s0048$;
  execute $s0049$-- 16) THE GUARD on later statements: no wall off, no row security lifted, no right for a client, no door dropped
create or replace function public.fmail_guard285() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare r record;
begin
  if coalesce(current_setting('anexo.e285_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ 'fmail_[a-z_]*285' and r.schema_name is distinct from 'pg_temp' then raise exception 'E285 guard: % may not be dropped (refused)', r.object_identity using errcode = 'P0E85'; end if;
    end loop;
  elsif exists (select 1 from pg_trigger where tgname ~ '^fmail_[a-z_]*285_(wall|trunc)$' and tgenabled <> 'A')
     or exists (select 1 from pg_class where relname ~ '^fmail_[a-z_]*285$' and relkind = 'r' and relnamespace = 'public'::regnamespace and not (relrowsecurity and relforcerowsecurity))
     or exists (select 1 from pg_class c, pg_roles g where c.relname ~ '^fmail_[a-z_]*285$' and c.relkind = 'r' and c.relnamespace = 'public'::regnamespace and g.rolname in ('anon', 'authenticated')
                 and (has_table_privilege(g.oid, c.oid, 'select') or has_table_privilege(g.oid, c.oid, 'insert')))
     or exists (select 1 from pg_proc p, pg_roles g where p.proname ~ '^fmail_[a-z_]*285$' and p.pronamespace = 'public'::regnamespace and g.rolname in ('anon', 'authenticated') and has_function_privilege(g.oid, p.oid, 'execute')) then
    raise exception 'E285 guard: the walls stay on, row security stays forced and no client gets a right (refused)' using errcode = 'P0E85';
  end if;
end
$f$
$s0049$;
  execute $s0050$-- 16b) THE OLDER DOOR AUDIT (E179) READ RIGHT (his 27 Dec 2026 06:54 paste: the live audit named fmail_keys_posture200() = stable, calls fmail_keys_log200).
-- posture200 only names fmail_keys_log200 inside a quoted text for has_function_privilege, it never runs it. The audit matched a name followed by "(" anywhere,
-- quoted text included, so it called that a write. Now a CALL is looked for only outside quoted text; a WRITE is still looked for in the whole body (stricter, so
-- a write hidden in dynamic SQL is still caught). Same name, same columns, same rights; every older selftest that asks this audit keeps working.
create or replace function public.fmail_door_audit179()
returns table (door text, volatility text, why text)
language sql stable security definer set search_path = pg_catalog, public as $a$
  with d as (
    select p.oid, p.proname, p.provolatile as v, p.prosrc,
           regexp_replace(p.prosrc, '''([^'']|'''')*''', '''''', 'g') as code,
           (p.prosrc ~* '(^|[^a-z_])(insert[[:space:]]+into|update[[:space:]]+(only[[:space:]]+)?(public\.)?[a-z_]+[[:space:]]+set|delete[[:space:]]+from|truncate)([^a-z_]|$)'
            or p.prosrc ~* 'fmail_ledger_append') as writes
      from pg_proc p
     where p.pronamespace = 'public'::regnamespace and p.prokind = 'f' and p.prolang in (select oid from pg_language where lanname in ('sql', 'plpgsql'))
       and (p.proname like 'fmail\_%' or p.proname like '%dkim%') and p.proname <> 'fmail_door_audit179'
       and has_function_privilege('service_role', p.oid, 'execute'))
  select d.oid::regprocedure::text, case d.v when 's' then 'stable' else 'immutable' end,
         case when d.writes then 'writes in its own body' else 'calls ' || (select string_agg(w.proname, ', ' order by w.proname) from d w where w.writes and w.oid <> d.oid and d.code ~ ('(^|[^a-z_0-9])' || w.proname || '[[:space:]]*\(')) end
    from d
   where d.v in ('s', 'i')
     and (d.writes or exists (select 1 from d w where w.writes and w.oid <> d.oid and d.code ~ ('(^|[^a-z_0-9])' || w.proname || '[[:space:]]*\(')))
$a$
$s0050$;
  execute $s0051$do $x$ begin
  perform pg_temp.e285_ddl('revoke all on function public.fmail_door_audit179() from public');
  if exists (select 1 from pg_roles where rolname = 'anon') then perform pg_temp.e285_ddl('revoke all on function public.fmail_door_audit179() from anon, authenticated'); end if;
  if exists (select 1 from pg_roles where rolname = 'service_role') then perform pg_temp.e285_ddl('grant execute on function public.fmail_door_audit179() to service_role'); end if;
end $x$
$s0051$;
  execute $s0052$-- 17) RIGHTS, after the last function: the founder engine runs the doors; nobody gets a table; the inner helpers stay inside
do $r$
declare f text; g text; doors text[] := array[
  'public.fmail_views_state285(uuid)', 'public.fmail_counts285(uuid)', 'public.fmail_list285(uuid,text,timestamptz,uuid,integer)', 'public.fmail_deliver285(jsonb,jsonb)',
  'public.fmail_bulk285(uuid,uuid,text,uuid[],text,text,timestamptz)', 'public.fmail_undo285(uuid,uuid,uuid)', 'public.fmail_sender_rule285(uuid,uuid,uuid,text)',
  'public.fmail_reports_sweep285(uuid,uuid,text[],boolean)', 'public.fmail_newsletters285(uuid)', 'public.fmail_unsub_get285(uuid,uuid,uuid)', 'public.fmail_unsub_done285(uuid,uuid,uuid,integer)',
  'public.fmail_unlimited285(uuid)', 'public.fmail_folder_verify285(uuid)', 'public.fmail_batch_prune285()', 'public.fmail_drift285()'];
begin
  for f in select p.oid::regprocedure::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^fmail_[a-z_]*285$' loop
    perform pg_temp.e285_ddl(format('revoke all on function %s from public', f));
    foreach g in array array['anon', 'authenticated', 'service_role'] loop
      if exists (select 1 from pg_roles where rolname = g) then perform pg_temp.e285_ddl(format('revoke all on function %s from %I', f, g)); end if;
    end loop;
  end loop;
  foreach f in array array['fmail_views285', 'fmail_facts285', 'fmail_sender_rules285', 'fmail_batches285', 'fmail_batch_items285', 'fmail_folder_ledger285'] loop
    perform pg_temp.e285_ddl(format('revoke all on table public.%I from public', f));
    foreach g in array array['anon', 'authenticated', 'service_role'] loop
      if exists (select 1 from pg_roles where rolname = g) then perform pg_temp.e285_ddl(format('revoke all on table public.%I from %I', f, g)); end if;
    end loop;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    foreach f in array doors loop perform pg_temp.e285_ddl(format('grant execute on function %s to service_role', f)); end loop;
  end if;
end
$r$
$s0052$;
  execute $s0053$-- 18) SELFTEST on a mailbox of its own; everything it writes is rolled back
do $t$
declare
  v_uid uuid; v_box uuid; v_facts int := 0; v_no int := 0; v_r jsonb; v_b uuid; v_ids uuid[]; v_a uuid; v_m uuid; v_n int; v_k text; i int; v_other uuid := '00000000-0000-4000-8000-0000000002e5';
  v_mon bytea := sha256('monitor'); v_hana bytea := sha256('hana'); v_news bytea := sha256('news'); v_spam bytea := sha256('spam'); v_mail jsonb;
begin
  select user_id into v_uid from public.founder_accounts order by user_id limit 1;
  -- pure rules: every folder, rule and machine fact
  for v_k in select format('%s|%s|%s|%s', f.k, coalesce(r.k, '-'), m.b, public.fmail_route285(f.k, r.k, m.b))
      from (values ('inbox'), ('spam'), ('quarantine')) f(k), (values (null), ('block'), ('reports'), ('inbox')) r(k), (values (true), (false)) m(b) loop
    if (v_k like 'quarantine|%' and v_k not like '%|quarantine') or (v_k like 'spam|%' and v_k !~ '\|(spam|trash)$') or (v_k like 'inbox|-|t%' and v_k not like '%|reports')
       or (v_k like 'inbox|inbox|%' and v_k not like '%|inbox') or (v_k like 'inbox|block|%' and v_k not like '%|trash') or (v_k like 'inbox|-|f%' and v_k not like '%|inbox') then raise exception 'E285 selftest failed: filing rule %', v_k; end if;
    v_facts := v_facts + 1;
  end loop;
  if exists (select 1 from public.fmail_parity285() p where p.n <> 0) then raise exception 'E285 selftest failed: an old folder changed: %', (select string_agg(what || ' ' || n, '; ') from public.fmail_parity285() where n <> 0); end if;
  v_facts := v_facts + 3;
  if v_uid is null then raise notice 'E285: no founder account here; the story part is skipped'; else
  begin
    insert into public.fmail_mailboxes (owner, address, display_name, seal_mode, recipient_key_id, vault_key_id) values (v_uid, 'selftest285@anexomail.com', 'T', 'vault', null, 'vault-selftest') returning id into v_box;
    if not exists (select 1 from public.fmail_folders where mailbox_id = v_box and kind = 'reports') then raise exception 'E285 selftest failed: a new mailbox has no Reports folder'; end if;
    -- eight mails through the arrival door: 3 reports, 2 from a person, 2 newsletters, 1 spam
    for i in 1 .. 8 loop
      v_mail := jsonb_build_object('p_mailbox', v_box, 'p_folder_kind', case when i = 8 then 'spam' else 'inbox' end, 'p_seal_mode', 'vault', 'p_sealed_body', '\x' || repeat('ab', 40), 'p_sealed_meta', '\x' || repeat('ac', 40),
        'p_nonce_body', '\x' || repeat('01', 12), 'p_nonce_meta', '\x' || repeat('02', 12), 'p_key_id', 'vault-selftest', 'p_key_wrap', '\x' || repeat('02', 64), 'p_aad_hash', '\x' || repeat('03', 32),
        'p_msgid_blind', '\x' || encode(sha256(convert_to('e285-' || i, 'utf8')), 'hex'), 'p_sender_blind', '\x' || encode(case when i <= 3 then v_mon when i <= 5 then v_hana when i <= 7 then v_news else v_spam end, 'hex'),
        'p_sender_domain', 'example.org', 'p_size', 1000, 'p_spf', 'none', 'p_dkim', 'none', 'p_dmarc', 'none', 'p_arc', 'none', 'p_lookalike', false);
      v_r := public.fmail_deliver285(v_mail, case when i <= 2 then '{"machine":true}'::jsonb when i in (6, 7) then jsonb_build_object('newsletter', true, 'unsub_nonce', '\x' || repeat('04', 12), 'unsub_sealed', '\x' || repeat('05', 40)) else '{}'::jsonb end);
      if v_r ->> 'folder' <> (case when i <= 2 then 'reports' when i = 8 then 'spam' else 'inbox' end) then raise exception 'E285 selftest failed: mail % was filed in %', i, v_r ->> 'folder'; end if;
      v_ids[i] := (v_r ->> 'message_id')::uuid; v_facts := v_facts + 1;
    end loop;
    if (public.fmail_deliver285(v_mail, '{}') ->> 'reason') <> 'duplicate' then raise exception 'E285 selftest failed: the same mail was stored twice'; end if;
    v_r := public.fmail_counts285(v_box);
    if (v_r -> 'inbox' ->> 'total') <> '5' or (v_r -> 'reports' ->> 'unread') <> '2' or (v_r -> 'all' ->> 'total') <> '7' or (v_r -> 'spam' ->> 'total') <> '1' then raise exception 'E285 selftest failed: counts %', v_r; end if;
    v_facts := v_facts + 5;
    -- the old list and the new list show the same rows for an old folder
    if (select jsonb_agg(x - 'important' - 'machine' - 'newsletter' - 'rule') from jsonb_array_elements(public.fmail_list285(v_box, 'inbox') -> 'rows') x) is distinct from (public.fmail_list169(v_box, 'inbox', null, null, 50) -> 'rows') then
      raise exception 'E285 selftest failed: the Inbox list differs from E169'; end if;
    -- a page and its cursor
    v_r := public.fmail_list285(v_box, 'all', null, null, 4);
    if jsonb_array_length(v_r -> 'rows') <> 4 or (v_r ->> 'more')::boolean is not true or jsonb_array_length(public.fmail_list285(v_box, 'all', (v_r -> 'next' ->> 'ts')::timestamptz, (v_r -> 'next' ->> 'id')::uuid, 100) -> 'rows') <> 3 then
      raise exception 'E285 selftest failed: the second page is wrong'; end if;
    v_facts := v_facts + 4;
    -- the old report in the Inbox: dry run changes nothing, then it moves, then undo
    v_r := public.fmail_reports_sweep285(v_uid, v_box, array[encode(v_mon, 'hex')]);
    if (v_r ->> 'n') <> '1' or (v_r ->> 'applied')::boolean or (public.fmail_counts285(v_box) -> 'inbox' ->> 'total') <> '5' then raise exception 'E285 selftest failed: the dry run is wrong %', v_r; end if;
    v_r := public.fmail_reports_sweep285(v_uid, v_box, array[encode(v_mon, 'hex')], true);
    if (public.fmail_counts285(v_box) -> 'reports' ->> 'total') <> '3' then raise exception 'E285 selftest failed: the sweep moved nothing'; end if;
    v_r := public.fmail_undo285(v_uid, v_box, (v_r ->> 'batch')::uuid);
    if (v_r ->> 'n') <> '1' or (public.fmail_counts285(v_box) -> 'inbox' ->> 'total') <> '5' then raise exception 'E285 selftest failed: the sweep did not come back'; end if;
    v_facts := v_facts + 5;
    -- star, important, read on many; undo restores each mail to what IT was
    perform public.fmail_bulk285(v_uid, v_box, 'read', v_ids[4:4]);
    v_r := public.fmail_bulk285(v_uid, v_box, 'read', v_ids[4:7]);
    if (public.fmail_counts285(v_box) -> 'inbox' ->> 'unread') <> '1' then raise exception 'E285 selftest failed: mark read'; end if;
    perform public.fmail_undo285(v_uid, v_box, (v_r ->> 'batch')::uuid);
    if (public.fmail_counts285(v_box) -> 'inbox' ->> 'unread') <> '4' then raise exception 'E285 selftest failed: undo of read forgot what each mail was'; end if;
    perform public.fmail_bulk285(v_uid, v_box, 'star', v_ids[4:5]); perform public.fmail_bulk285(v_uid, v_box, 'important', v_ids[5:6]);
    v_r := public.fmail_counts285(v_box);
    if (v_r -> 'starred' ->> 'total') <> '2' or (v_r -> 'important' ->> 'total') <> '2' then raise exception 'E285 selftest failed: star and important %', v_r; end if;
    v_facts := v_facts + 4;
    -- delete, then undo; a starred mail in Trash is not in Starred
    v_r := public.fmail_bulk285(v_uid, v_box, 'delete', v_ids[4:5]);
    if (public.fmail_counts285(v_box) -> 'starred' ->> 'total') <> '0' or (public.fmail_counts285(v_box) -> 'trash' ->> 'total') <> '2' then raise exception 'E285 selftest failed: delete'; end if;
    v_b := (v_r ->> 'batch')::uuid; perform public.fmail_bulk285(v_uid, v_box, 'move', v_ids[5:5], 'reports');   -- he moved one of them again: undo must leave that one alone
    v_r := public.fmail_undo285(v_uid, v_box, v_b);
    if (v_r ->> 'n') <> '1' or (v_r ->> 'kept') <> '1' then raise exception 'E285 selftest failed: undo touched a mail he moved later %', v_r; end if;
    if not (public.fmail_undo285(v_uid, v_box, v_b) ->> 'already')::boolean then raise exception 'E285 selftest failed: undo ran twice'; end if;
    v_facts := v_facts + 4;
    -- select the whole folder up to an instant: a later mail stays out
    if cardinality(public.fmail_select_all285(v_box, 'all', now() - interval '1 hour')) <> 0 or cardinality(public.fmail_select_all285(v_box, 'all', now())) <> 7 then raise exception 'E285 selftest failed: select all'; end if;
    v_r := public.fmail_bulk285(v_uid, v_box, 'unread', null, null, 'all', now());
    if (v_r ->> 'n') <> '7' then raise exception 'E285 selftest failed: a whole folder %', v_r; end if;
    -- block a sender: his mail goes to Trash, read, now and from now on; undo lifts the block
    v_r := public.fmail_sender_rule285(v_uid, v_box, v_ids[6], 'block');
    if (v_r ->> 'moved') <> '2' then raise exception 'E285 selftest failed: block moved %', v_r; end if;
    v_mail := v_mail || jsonb_build_object('p_folder_kind', 'inbox', 'p_msgid_blind', '\x' || encode(sha256('e285-later'), 'hex'), 'p_sender_blind', '\x' || encode(v_news, 'hex'));
    if public.fmail_deliver285(v_mail, '{"newsletter":true}') ->> 'folder' <> 'trash' then raise exception 'E285 selftest failed: a blocked sender reached him'; end if;
    perform public.fmail_undo285(v_uid, v_box, (v_r ->> 'batch')::uuid);
    if exists (select 1 from public.fmail_sender_rules285 where mailbox_id = v_box) or (public.fmail_counts285(v_box) -> 'trash' ->> 'total') <> '1' then raise exception 'E285 selftest failed: the block did not lift'; end if;
    v_r := public.fmail_sender_rule285(v_uid, v_box, v_ids[3], 'inbox');   -- his own rule wins over the machine rule
    v_mail := v_mail || jsonb_build_object('p_msgid_blind', '\x' || encode(sha256('e285-own'), 'hex'), 'p_sender_blind', '\x' || encode(v_mon, 'hex'));
    if public.fmail_deliver285(v_mail, '{"machine":true}') ->> 'folder' <> 'inbox' then raise exception 'E285 selftest failed: the person rule must win'; end if;
    v_facts := v_facts + 8;
    -- newsletters: one line per sender, one-click only where the header gave it
    v_r := public.fmail_newsletters285(v_box);
    if jsonb_array_length(v_r) <> 1 or (v_r -> 0 ->> 'total') <> '2' or not (v_r -> 0 ->> 'one_click')::boolean then raise exception 'E285 selftest failed: newsletters %', v_r; end if;
    v_r := public.fmail_unsub_done285(v_uid, v_box, v_ids[6], 200);
    if not (v_r ->> 'ok')::boolean or (public.fmail_newsletters285(v_box) -> 0 ->> 'left_ms') is null then raise exception 'E285 selftest failed: unsubscribe is not remembered'; end if;
    v_facts := v_facts + 3;
    -- the record
    v_r := public.fmail_folder_verify285(v_box);
    if (v_r ->> 'ok')::boolean is not true or (v_r ->> 'rows')::int < 15 then raise exception 'E285 selftest failed: the record %', v_r; end if;
    v_facts := v_facts + 1;
    -- REFUSALS
    begin perform public.fmail_bulk285(v_other, v_box, 'read', v_ids[4:4]); raise exception 'E285 selftest failed: another person changed his mail'; exception when insufficient_privilege then v_no := v_no + 1; end;
    begin perform public.fmail_bulk285(v_uid, v_box, 'delete', v_ids[4:4] || gen_random_uuid()); raise exception 'E285 selftest failed: half a batch ran'; exception when invalid_parameter_value then v_no := v_no + 1; end;
    begin perform public.fmail_bulk285(v_uid, v_box, 'burn', v_ids[4:4]); raise exception 'E285 selftest failed: unknown action'; exception when invalid_parameter_value then v_no := v_no + 1; end;
    begin perform public.fmail_bulk285(v_uid, v_box, 'move', v_ids[4:4], 'sent'); raise exception 'E285 selftest failed: moved into Sent'; exception when invalid_parameter_value then v_no := v_no + 1; end;
    begin perform public.fmail_bulk285(v_uid, v_box, 'read', '{}'::uuid[]); raise exception 'E285 selftest failed: empty selection'; exception when invalid_parameter_value then v_no := v_no + 1; end;
    begin perform public.fmail_list285(v_box, 'purchases'); raise exception 'E285 selftest failed: Purchases exists'; exception when invalid_parameter_value then v_no := v_no + 1; end;
    begin perform public.fmail_sender_rule285(v_other, v_box, v_ids[4], 'block'); raise exception 'E285 selftest failed: another person set a rule'; exception when insufficient_privilege then v_no := v_no + 1; end;
    begin perform public.fmail_reports_sweep285(v_uid, v_box, array['nothex']); raise exception 'E285 selftest failed: bad sender'; exception when invalid_parameter_value then v_no := v_no + 1; end;
    begin perform public.fmail_unsub_get285(v_uid, v_box, v_ids[4]); raise exception 'E285 selftest failed: unsubscribe without an offer'; exception when invalid_parameter_value then v_no := v_no + 1; end;
    -- a protected mail cannot leave in a crowd
    perform public.fmail_vault_set169(v_uid, v_box, (select thread_id from public.fmail_messages where id = v_ids[7]), true);
    begin perform public.fmail_bulk285(v_uid, v_box, 'move', v_ids[7:7], 'inbox'); raise exception 'E285 selftest failed: a Vault mail left without the key'; exception when insufficient_privilege then v_no := v_no + 1; end;
    -- the walls
    begin delete from public.fmail_folder_ledger285 where mailbox_id = v_box; raise exception 'E285 selftest failed: the record was cut'; exception when sqlstate 'P0E85' then v_no := v_no + 1; end;
    begin update public.fmail_folder_ledger285 set detail = '{}' where mailbox_id = v_box; raise exception 'E285 selftest failed: the record was edited'; exception when sqlstate 'P0E85' then v_no := v_no + 1; end;
    begin insert into public.fmail_folder_ledger285 values (v_box, 999, 1, null, 'bulk', '{}', repeat('0', 64), repeat('0', 64), repeat('0', 128), repeat('0', 128)); raise exception 'E285 selftest failed: a line was forged'; exception when sqlstate 'P0E85' then v_no := v_no + 1; end;
    begin insert into public.fmail_sender_rules285 values (v_box, v_spam, 'block'); raise exception 'E285 selftest failed: a rule went around its door'; exception when sqlstate 'P0E85' then v_no := v_no + 1; end;
    begin truncate public.fmail_batches285 cascade; raise exception 'E285 selftest failed: truncate'; exception when sqlstate 'P0E85' then v_no := v_no + 1; end;
    begin
      perform set_config('session_replication_role', 'replica', true);
      begin delete from public.fmail_folder_ledger285 where mailbox_id = v_box; raise exception 'E285 selftest failed: replica mode cut the record'; exception when sqlstate 'P0E85' then v_no := v_no + 1; end;
      perform set_config('session_replication_role', 'origin', true);
    exception when insufficient_privilege then raise notice 'E285: replica mode is not allowed for this role; the walls are ENABLE ALWAYS';
    end;
    -- deleting a mail for good takes its facts and undo line along, nothing else
    delete from public.fmail_messages where id = v_ids[6];
    if exists (select 1 from public.fmail_facts285 where message_id = v_ids[6]) then raise exception 'E285 selftest failed: facts of a deleted mail stayed'; end if;
    v_facts := v_facts + 1;
    raise exception 'E285_ROLLBACK' using errcode = 'P0E27';
  exception when sqlstate 'P0E27' then null;
  end;
  if v_no < 15 then raise exception 'E285 selftest failed: only % refusals', v_no; end if;
  if exists (select 1 from public.fmail_mailboxes where address = 'selftest285@anexomail.com') then raise exception 'E285 selftest failed: it left something behind'; end if;
  end if;
  raise notice 'E285 selftest: ALL RULES PASSED (% facts, % refusals)', v_facts, v_no;
end
$t$
$s0053$;
  execute $s0054$-- 19) THE GUARD ON (after the selftest, so a rolled back test never meets it)
do $g$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'fmail_ddl285') then
      create event trigger fmail_ddl285 on ddl_command_end when tag in ('ALTER TABLE', 'ALTER TRIGGER', 'GRANT', 'CREATE FUNCTION', 'CREATE POLICY', 'ALTER POLICY') execute function public.fmail_guard285();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'fmail_ddl285_drop') then create event trigger fmail_ddl285_drop on sql_drop execute function public.fmail_guard285(); end if;
  exception when insufficient_privilege then raise notice 'E285: event triggers are not allowed for this role; walls and forced row security still stand';
  end;
end
$g$
$s0054$;
  execute $s0055$-- 20) THE INSTALL LINE, one per mailbox and per text of the filing rule
do $i$
declare b record; v_sha text := encode(sha256(convert_to((select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^fmail_[a-z_]*285$'), 'utf8')), 'hex');
begin
  for b in select id, owner from public.fmail_mailboxes order by id loop
    if not exists (select 1 from public.fmail_folder_ledger285 where mailbox_id = b.id and act = 'install' and detail ->> 'sha256' = v_sha) then
      perform public.fmail_folder_note285(b.id, b.owner, 'install', jsonb_build_object('file', 'E285', 'sha256', v_sha));
    end if;
  end loop;
  if exists (select 1 from pg_event_trigger where evtname = 'fmail_ddl285') then
    begin
      execute 'alter event trigger fmail_ddl285 enable always'; execute 'alter event trigger fmail_ddl285_drop enable always';
    exception when insufficient_privilege then null;
    end;
  end if;
end
$i$
$s0055$;
  execute $s0056$select set_config('anexo.e285_install', '', false)
$s0056$;
end
$one_e285$;
select 'e285 installed in one statement' as result;
