
-- E252 MOVE-IN M3: THE CUSTOMER ANSWERS THE FEW QUESTIONS (OLD PROVIDER, MAILBOX COUNT, DATE WINDOW) AND ACCEPTS THE WRITTEN PLAN OR ASKS FOR A CHANGE,
--   EVERY ANSWER AND REPLY ONE LINE ON A SHA-256 AND SHA-512 CHAIN WITH AN RFC 9162 RECEIPT (awam, rows 10 and 11, order 2 line 33, step M3; 21 Dec 2026;
--   no new phase number; his 03:25 word "M3 SHURU KERO ... DUNIYA KA ADVANCE SQL LIKHO ... OLD SQL READ KERO JITNI SQL READ KERO PHIR USE KA REFRENCE DO PHIR US KO
--   EXTEND KERO ADVANCE LEVEL PE"; his 03:29 word "AGAR KOI LOOPHOLE MILE SEEDHA AUTOFIX KERO ... RULE 52 KI AUR BHI ADVANCE TECHNOLOGY ADD KERO JAHAN PE FIT HOGI").
-- SIDE: AWAM ONLY. Nothing of the Resolution Hub is in this file (Hub freeze; the Hub card M5 comes after M3 and M4 on his word with its own install).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E252.sql
-- STEPS-READ: docs/claude/MOVE-IN-11-STEPS-21DEC.md (step 2 "Your details": the customer answers; step 3 "Written plan sent": the customer accepts or asks for a change),
--   docs/claude/MOVE-IN-SYSTEM-PLAN-24NOV.md (the deal and its steps are the awam engine), his 21 Dec 02:06 word (paid in full; no refund is ever offered).
-- SCHEMA-FIRST: read before writing: public.movein_deals (id, user_id, owner_id, state movein_state, band, mailbox_count, source_provider, paid_in_full, scheduled_month,
--   waitlisted), public.movein_transitions (QUALIFIED -> SCOPE_REQUESTED -> SCOPE_CONFIRMED and WRITTEN_PLAN_SENT -> PLAN_ACCEPTED have no gate; PLAN_ACCEPTED ->
--   DEPOSIT_PAID_50 is the E251 transition for a move paid in full, gated by the paid leg), public.movein_transition(uuid, movein_state, text, text, text, uuid) (phase38:
--   row lock, gate check, audit line, answers jsonb), public.movein_audit (append-only), public.movein_stage_map251 (the 11 steps), public.movein_intake_ledger251.
-- DECISION-READ: docs/claude/MOVE-IN-SYSTEM-PLAN-24NOV.md (read line by line: the customer page shows the stage, the team works the deal; M3 = the customer answers and replies, awam side only)
-- E-SERIES-READ: E251 (the chain pattern: one writer, a guard that checks SHA-256 AND SHA-512 when a line is written, ENABLE ALWAYS walls, forced RLS with a
--   RESTRICTIVE deny, DDL guard with an install switch, the selftest that makes its people in auth.users first; movein_stage251 is REUSED for the step), E250 (refusals as
--   data, a brake that writes ONE refused line per reason, the selftest with its own SQLSTATE), E249 (calendar_record_mth249, calendar_record_path249,
--   calendar_record_incl_ok249: the exact RFC 9162 Merkle functions are REUSED, never copied), E225 (org_ledger_append225: the install line with SHA-256 AND SHA-512),
--   E243 (a door that re-checks the owner inside the database; the same answer for a missing and a foreign row), E246 (pure rule first, then the wall, then the census).
--   OLD NON-E SQL READ: sql/phase37_movein_ops.sql (movein_deals, movein_transitions, movein_customer_view), sql/editor/phase38_movein_hardening.sql (movein_transition
--   strict gates: REUSED for every state change of this file, so the phase38 audit line and gates stay the one road), sql/phase39_movein_fixes.sql (untouched).
-- ADVANCE-RESEARCH: [BL-AWAM-MOVEIN M3] pages read 21 Dec 2026 for M1 and M2 and kept in front, own words: Google Workspace migration guide (scope first: how many
--   users, which source system, a date window; the old system stays readable), Microsoft FastTrack (Plan, Configure, Schedule: the customer confirms the plan before any
--   copy starts), W3C WAI forms tutorial (an error names the field and says how to fix it in plain words; nothing is lost when a form is refused), RFC 9162 (inclusion
--   proof). NOT APPLIED, TOLD: the signed head of this chain by Ed25519 AND ML-DSA-65 and the receipt shown on the page are step M4; the Hub card is M5.
-- RULE 52: S = every answer and reply is one line on its own SHA-256 AND SHA-512 chain checked by the database when written; each line carries the SHA-256 AND SHA-512
--   of the canonical text of what the customer said (never the words, never an address), so the customer can later prove exactly what was answered; a receipt of any
--   line carries its RFC 9162 inclusion proof; the doors travel the signed Rust road (Ed25519 AND ML-DSA-65, HMAC, the SHA-256 + SHA-512 seal, checked by the kernel);
--   M = not applicable; L = walls ENABLE ALWAYS, forced RLS with RESTRICTIVE deny, advisory lock per deal, a brake on versions and refusals, the owner re-checked in the
--   database, drift census, self-audit, DDL guard, rolled-back selftest with refusals, a property sweep of the pure rules, a parity proof that movein_transition,
--   movein_stage251 and movein_customer_view are exactly as they were.
-- WHAT IS NEW (additive; NO existing function body, row, constraint or policy is changed):
--   (1) pure rules: the provider list, the largest mailbox count of a band, the mailbox verdict, the date window verdict, the note rule, the refusal words.
--   (2) movein_answers252 (append-only versions of the customer's answers), movein_plan_replies252 (append-only accept or change), movein_m3_ledger252 (the chain).
--   (3) THE DOORS: movein_answers_set252 and movein_plan_reply252 (service role only; the deal must be the caller's own; one advisory lock per deal; refusals as data in
--   plain English; every state change goes through the phase38 movein_transition), movein_m3_view252 (what the page may show and offer), movein_m3_receipt252.
--   (4) census, drift census, self-audit, DDL guard, selftest, install line.

set search_path = public, extensions, pg_temp;
select set_config('anexo.e252_install', 'on', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 0. what this file needs (stops with one plain line, nothing changed)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $pre$
begin
  if to_regclass('public.movein_deals') is null or to_regclass('public.movein_transitions') is null or to_regclass('public.movein_audit') is null then
    raise exception 'E252: the Move-In tables of phase37 are missing; nothing was changed';
  end if;
  if to_regprocedure('public.movein_transition(uuid,public.movein_state,text,text,text,uuid)') is null then
    raise exception 'E252: movein_transition of phase38 is missing; nothing was changed';
  end if;
  if to_regprocedure('public.movein_stage251(uuid)') is null or to_regclass('public.movein_stage_map251') is null then
    raise exception 'E252: E251 is missing (the 11 steps); run sql-run.sh, it runs the files in number order; nothing was changed';
  end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E252: E225 is missing (org_ledger_append225); nothing was changed'; end if;
  if to_regprocedure('public.calendar_record_mth249(text[])') is null or to_regprocedure('public.calendar_record_path249(text[],integer)') is null then
    raise exception 'E252: E249 is missing (its RFC 9162 Merkle functions are reused here); nothing was changed';
  end if;
  if not exists (select 1 from public.movein_transitions t where t.from_state = 'QUALIFIED' and t.to_state = 'SCOPE_REQUESTED')
     or not exists (select 1 from public.movein_transitions t where t.from_state = 'SCOPE_REQUESTED' and t.to_state = 'SCOPE_CONFIRMED')
     or not exists (select 1 from public.movein_transitions t where t.from_state = 'WRITTEN_PLAN_SENT' and t.to_state = 'PLAN_ACCEPTED') then
    raise exception 'E252: a phase37 transition this file walks is missing; nothing was changed';
  end if;
end $pre$;

-- the bodies of the untouched functions, kept for the parity proof at the end of this file
create temp table if not exists e252_parity (fn text primary key, body256 text);
truncate e252_parity;
insert into e252_parity
select f, encode(sha256(convert_to(pg_get_functiondef(f::regprocedure), 'UTF8')), 'hex')
  from unnest(array['public.movein_transition(uuid,public.movein_state,text,text,text,uuid)', 'public.movein_stage251(uuid)', 'public.movein_customer_view(uuid)',
                    'public.movein_open_from_intent251(uuid,text)']) f
 where to_regprocedure(f) is not null;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE PURE RULES (no table read; the selftest, the property sweep, the audit and the DDL guard prove them)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the old provider: a closed list (phase37 comment: gmail | outlook | zoho | imap | other), stored in lower case
create or replace function public.movein_provider_ok252(_p text) returns boolean
language sql immutable parallel safe set search_path = public, pg_temp as $$
  select coalesce(_p in ('gmail', 'outlook', 'zoho', 'imap', 'other'), false)
$$;

-- the largest mailbox count a paid band covers (30plus: a real ceiling so a typing slip is caught)
create or replace function public.movein_band_max252(_band text) returns integer
language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case _band when '1-5' then 5 when '6-15' then 15 when '16-29' then 29 when '30plus' then 5000 else null end
$$;

-- the mailbox verdict: a whole number from 1 up to what the paid band covers; more than the band is NEVER silently accepted (it would be work nobody paid for)
create or replace function public.movein_mailboxes_verdict252(_band text, _n integer) returns text
language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case
    when public.movein_band_max252(_band) is null then 'unknown_band'
    when _n is null then 'mailboxes_missing'
    when _n < 1 then 'mailboxes_too_few'
    when _n > public.movein_band_max252(_band) then 'mailboxes_over_band'
    else 'ok' end
$$;

-- the date window: both days given, from not after to, starts at least 7 days after today (time to write the plan), at most 60 days long, ends within 365 days
create or replace function public.movein_window_verdict252(_from date, _to date, _today date) returns text
language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case
    when _from is null or _to is null or _today is null then 'window_missing'
    when _to < _from then 'window_order'
    when _from < _today + 7 then 'window_too_soon'
    when _to - _from > 60 then 'window_too_long'
    when _to > _today + 365 then 'window_too_far'
    else 'ok' end
$$;

-- a note: optional (min 0) or required (min above 0), a real length, no control characters
create or replace function public.movein_note_ok252(_note text, _min integer, _max integer) returns boolean
language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case
    when _note is null or btrim(_note) = '' then coalesce(_min, 0) = 0
    else char_length(btrim(_note)) between greatest(coalesce(_min, 0), 1) and _max and _note !~ '[\x01-\x08\x0B\x0C\x0E-\x1F]' end
$$;

-- plain English for every refusal the doors answer (no address, no technology word; an unknown code gets a safe sentence)
create or replace function public.movein_refusal_text252(_code text) returns text
language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case _code
    when 'not_found' then 'We could not find this move in your account.'
    when 'not_now' then 'This step is not open right now. Refresh the page to see where your move is.'
    when 'provider_unknown' then 'Choose your current email provider from the list.'
    when 'unknown_band' then 'We could not read the size of your booked move. Please write to us and we will fix it.'
    when 'mailboxes_missing' then 'Enter how many mailboxes you want to move.'
    when 'mailboxes_too_few' then 'Enter at least 1 mailbox.'
    when 'mailboxes_over_band' then 'That is more mailboxes than your booked move covers. Enter a number inside your booked size, or write to us to change the size.'
    when 'window_missing' then 'Choose the first and the last day that suit you for the switch.'
    when 'window_order' then 'The last day must be on or after the first day.'
    when 'window_too_soon' then 'Choose a first day at least 7 days from today, so we have time to prepare your plan.'
    when 'window_too_long' then 'Choose a window of 60 days or less.'
    when 'window_too_far' then 'Choose a window that ends within one year.'
    when 'note_bad' then 'Your note is too long or has characters we can not save. Use up to 1000 plain characters.'
    when 'change_note_needed' then 'Tell us what to change in the plan, in at least 10 characters.'
    when 'reply_unknown' then 'Choose Accept, or ask for a change.'
    when 'too_many' then 'You have changed this several times. Please write to us and we will update it with you.'
    when 'unchanged' then 'These are the details we already have.'
    when 'paused' then 'This step is paused for a moment. Please try again a little later.'
    else 'This could not be saved. Please try again.' end
$$;

-- the canonical text of one set of answers: what the two hashes on the chain line are made of (the note is only its SHA-256, never the words)
create or replace function public.movein_answers_text252(_deal uuid, _version integer, _provider text, _mailboxes integer, _from date, _to date, _note text)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select 'E252|answers|' || _deal::text || '|' || _version::text || '|' || coalesce(_provider, '-') || '|' || coalesce(_mailboxes::text, '-') || '|'
         || coalesce(to_char(_from, 'YYYY-MM-DD'), '-') || '|' || coalesce(to_char(_to, 'YYYY-MM-DD'), '-') || '|'
         || encode(sha256(convert_to(coalesce(btrim(_note), ''), 'UTF8')), 'hex')
$$;
create or replace function public.movein_reply_text252(_deal uuid, _n integer, _reply text, _note text)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select 'E252|reply|' || _deal::text || '|' || _n::text || '|' || coalesce(_reply, '-') || '|' || encode(sha256(convert_to(coalesce(btrim(_note), ''), 'UTF8')), 'hex')
$$;
create or replace function public.movein_m3_ledger_text252(_seq bigint, _deal uuid, _kind text, _detail jsonb, _at timestamptz)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select 'E252' || '|' || _seq::text || '|' || coalesce(_deal::text, '-') || '|' || _kind || '|' || coalesce(_detail, '{}'::jsonb)::text || '|'
         || to_char(_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE CHAIN: one append-only ledger of what the customer said (SHA-256 AND SHA-512, checked by the database when written)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.movein_m3_ledger252 (
  seq       bigint primary key check (seq >= 1),
  deal_id   uuid not null,
  kind      text not null check (kind in ('answers', 'plan_accept', 'plan_change', 'refused')),
  detail    jsonb not null default '{}'::jsonb check (jsonb_typeof(detail) = 'object' and octet_length(detail::text) <= 2000 and position('@' in detail::text) = 0),
  at        timestamptz not null,
  prev256   text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256      text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512   text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512      text not null check (h512 ~ '^[0-9a-f]{128}$')
);
create index if not exists movein_m3_ledger252_deal on public.movein_m3_ledger252 (deal_id, seq);
alter table public.movein_m3_ledger252 enable row level security;
alter table public.movein_m3_ledger252 force row level security;

create or replace function public.movein_m3_ledger_guard252() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; t text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E252: the Move-In answers chain is never truncated' using errcode = 'P0E52'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E252: a chain line is never changed or removed' using errcode = 'P0E52'; end if;
  perform pg_advisory_xact_lock(hashtextextended('movein_m3_ledger252', 0));
  select e.seq, e.h256, e.h512 into l from public.movein_m3_ledger252 e order by e.seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E252: chain line out of order' using errcode = 'P0E52'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then
    raise exception 'E252: chain line does not follow the line before' using errcode = 'P0E52';
  end if;
  t := public.movein_m3_ledger_text252(new.seq, new.deal_id, new.kind, new.detail, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E252: chain line hash is wrong (SHA-256 or SHA-512)' using errcode = 'P0E52';
  end if;
  return new;
end $$;
drop trigger if exists movein_m3_ledger_guard252 on public.movein_m3_ledger252;
create trigger movein_m3_ledger_guard252 before insert or update or delete on public.movein_m3_ledger252 for each row execute function public.movein_m3_ledger_guard252();
drop trigger if exists movein_m3_ledger_trunc252 on public.movein_m3_ledger252;
create trigger movein_m3_ledger_trunc252 before truncate on public.movein_m3_ledger252 for each statement execute function public.movein_m3_ledger_guard252();
alter table public.movein_m3_ledger252 enable always trigger movein_m3_ledger_guard252;
alter table public.movein_m3_ledger252 enable always trigger movein_m3_ledger_trunc252;

-- THE ONE WRITER of the chain (inner; no role may call it from outside)
create or replace function public.movein_m3_append252(_deal uuid, _kind text, _detail jsonb)
returns bigint language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; s bigint; at timestamptz := date_trunc('milliseconds', clock_timestamp()); t text; p256 text; p512 text;
begin
  perform pg_advisory_xact_lock(hashtextextended('movein_m3_ledger252', 0));
  select e.seq, e.h256, e.h512 into l from public.movein_m3_ledger252 e order by e.seq desc limit 1;
  s := coalesce(l.seq, 0) + 1;
  p256 := coalesce(l.h256, repeat('0', 64));
  p512 := coalesce(l.h512, repeat('0', 128));
  t := public.movein_m3_ledger_text252(s, _deal, _kind, coalesce(_detail, '{}'::jsonb), at);
  insert into public.movein_m3_ledger252 (seq, deal_id, kind, detail, at, prev256, h256, prev512, h512)
  values (s, _deal, _kind, coalesce(_detail, '{}'::jsonb), at, p256,
          encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex'), p512, encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex'));
  return s;
end $$;

create or replace function public.movein_m3_verify252(_upto bigint default null)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r record; p256 text := repeat('0', 64); p512 text := repeat('0', 128); n bigint := 0; t text;
begin
  for r in select * from public.movein_m3_ledger252 e where _upto is null or e.seq <= _upto order by e.seq loop
    n := n + 1;
    if r.seq <> n then return jsonb_build_object('ok', false, 'error', 'gap', 'seq', r.seq); end if;
    if r.prev256 <> p256 or r.prev512 <> p512 then return jsonb_build_object('ok', false, 'error', 'link_broken', 'seq', r.seq); end if;
    t := public.movein_m3_ledger_text252(r.seq, r.deal_id, r.kind, r.detail, r.at);
    if r.h256 <> encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'seq', r.seq); end if;
    if r.h512 <> encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'seq', r.seq); end if;
    p256 := r.h256; p512 := r.h512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'last256', p256, 'last512', p512);
end $$;

-- RFC 9162: the chain lines are the leaves (E249's exact functions reused)
create or replace function public.movein_m3_leaves252(_size bigint default null) returns text[]
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select array_agg(e.h256 order by e.seq) from public.movein_m3_ledger252 e where _size is null or e.seq <= _size), '{}'::text[])
$$;
create or replace function public.movein_m3_root252(_size bigint default null) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select public.calendar_record_mth249(public.movein_m3_leaves252(_size))
$$;
-- the head a signer takes (M4 signs it with Ed25519 AND ML-DSA-65 off the answer path)
create or replace function public.movein_m3_head252()
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select jsonb_build_object('seq', e.seq, 'h256', e.h256, 'h512', e.h512, 'at', e.at, 'root', public.movein_m3_root252(e.seq))
                     from public.movein_m3_ledger252 e order by e.seq desc limit 1),
                  jsonb_build_object('seq', 0, 'h256', repeat('0', 64), 'h512', repeat('0', 128), 'at', null, 'root', null))
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. WHAT THE CUSTOMER SAID: append-only versions of the answers, append-only replies to the written plan
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.movein_answers252 (
  deal_id     uuid not null,
  version     integer not null check (version between 1 and 5),
  provider    text not null check (provider in ('gmail', 'outlook', 'zoho', 'imap', 'other')),
  mailboxes   integer not null check (mailboxes between 1 and 5000),
  window_from date not null,
  window_to   date not null,
  note        text check (note is null or char_length(note) <= 1000),
  by_user     uuid not null,
  text256     text not null check (text256 ~ '^[0-9a-f]{64}$'),
  text512     text not null check (text512 ~ '^[0-9a-f]{128}$'),
  seq         bigint not null,
  at          timestamptz not null default clock_timestamp(),
  primary key (deal_id, version),
  check (window_to >= window_from and window_to - window_from <= 60)
);
create table if not exists public.movein_plan_replies252 (
  deal_id  uuid not null,
  n        integer not null check (n between 1 and 6),
  reply    text not null check (reply in ('accept', 'change')),
  note     text check (note is null or char_length(note) <= 1000),
  by_user  uuid not null,
  text256  text not null check (text256 ~ '^[0-9a-f]{64}$'),
  text512  text not null check (text512 ~ '^[0-9a-f]{128}$'),
  seq      bigint not null,
  at       timestamptz not null default clock_timestamp(),
  primary key (deal_id, n),
  check (reply <> 'change' or (note is not null and char_length(btrim(note)) >= 10))
);
-- ONE accept per deal, for ever (a database wall, not only the door)
create unique index if not exists movein_plan_replies252_one_accept on public.movein_plan_replies252 (deal_id) where reply = 'accept';
alter table public.movein_answers252 enable row level security;
alter table public.movein_answers252 force row level security;
alter table public.movein_plan_replies252 enable row level security;
alter table public.movein_plan_replies252 force row level security;

-- both tables: written only through their door, never changed, never removed; the two hashes are the database's own
create or replace function public.movein_m3_rows_guard252() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare t text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E252: what a customer said is never truncated' using errcode = 'P0E52'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E252: what a customer said is never changed or removed (a new version is a new row)' using errcode = 'P0E52'; end if;
  if current_setting('anexo.e252_door', true) is distinct from 'on' then raise exception 'E252: written only through its door' using errcode = 'P0E52'; end if;
  if tg_table_name = 'movein_answers252' then
    t := public.movein_answers_text252(new.deal_id, new.version, new.provider, new.mailboxes, new.window_from, new.window_to, new.note);
  else
    t := public.movein_reply_text252(new.deal_id, new.n, new.reply, new.note);
  end if;
  if new.text256 is distinct from encode(sha256(convert_to(t, 'UTF8')), 'hex') or new.text512 is distinct from encode(sha512(convert_to(t, 'UTF8')), 'hex') then
    raise exception 'E252: the hashes of the row are not the real ones (SHA-256 or SHA-512)' using errcode = 'P0E52';
  end if;
  return new;
end $$;
do $trg$
declare t text;
begin
  foreach t in array array['movein_answers252', 'movein_plan_replies252'] loop
    execute format('drop trigger if exists movein_m3_rows_guard252 on public.%I', t);
    execute format('create trigger movein_m3_rows_guard252 before insert or update or delete on public.%I for each row execute function public.movein_m3_rows_guard252()', t);
    execute format('drop trigger if exists movein_m3_rows_trunc252 on public.%I', t);
    execute format('create trigger movein_m3_rows_trunc252 before truncate on public.%I for each statement execute function public.movein_m3_rows_guard252()', t);
    execute format('alter table public.%I enable always trigger movein_m3_rows_guard252', t);
    execute format('alter table public.%I enable always trigger movein_m3_rows_trunc252', t);
  end loop;
end $trg$;

-- client roles: nothing; the service role: read only (it writes only through the doors); the owner of the doors: its own policy (forced RLS, the E224 way)
do $pol$
declare t text;
begin
  foreach t in array array['movein_m3_ledger252', 'movein_answers252', 'movein_plan_replies252'] loop
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_client', t);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_service_read') then
      execute format('create policy %I on public.%I for select to service_role using (true)', t || '_service_read', t);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_owner_doors') then
      execute format('create policy %I on public.%I for all to %I using (true) with check (true)', t || '_owner_doors', t, current_user);
    end if;
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from service_role', t);
      execute format('grant select on public.%I to service_role', t);
    end if;
  end loop;
end $pol$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE DOORS
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a refusal: answered as data in plain English; ONE refused line per deal and reason in ten minutes (the chain is never flooded)
create or replace function public.movein_m3_refuse252(_deal uuid, _door text, _code text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if _deal is not null and _code not in ('not_found', 'unchanged')
     and not exists (select 1 from public.movein_m3_ledger252 e where e.deal_id = _deal and e.kind = 'refused' and e.detail ->> 'reason' = _code
                        and e.detail ->> 'door' = _door and e.at > clock_timestamp() - interval '10 minutes') then
    perform public.movein_m3_append252(_deal, 'refused', jsonb_build_object('door', _door, 'reason', _code));
  end if;
  return jsonb_build_object('ok', false, 'error', _code, 'message', public.movein_refusal_text252(_code));
end $$;

-- the deal of this caller, locked (the same answer for a missing deal and somebody else's deal: nothing is told)
create or replace function public.movein_m3_own_deal252(_deal uuid, _user uuid)
returns public.movein_deals language plpgsql security definer set search_path = public, pg_temp as $$
declare d public.movein_deals;
begin
  if _deal is null or _user is null then return null; end if;
  perform pg_advisory_xact_lock(hashtextextended('movein_m3_deal252:' || _deal::text, 0));
  select * into d from public.movein_deals x where x.id = _deal and x.user_id = _user for update;
  return d;
end $$;

-- THE ANSWERS DOOR: old provider, mailbox count, date window, an optional note
create or replace function public.movein_answers_set252(_deal uuid, _user uuid, _provider text, _mailboxes integer, _from date, _to date, _note text default null)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare d public.movein_deals; v text; ver integer; last public.movein_answers252; prov text := lower(btrim(coalesce(_provider, ''))); nt text := nullif(btrim(coalesce(_note, '')), '');
        t text; s bigint; h256 text; h512 text; tr jsonb;
begin
  if current_setting('anexo.movein_m3', true) = 'off' then return jsonb_build_object('ok', false, 'error', 'paused', 'message', public.movein_refusal_text252('paused')); end if;
  d := public.movein_m3_own_deal252(_deal, _user);
  if d.id is null then return public.movein_m3_refuse252(null, 'answers', 'not_found'); end if;
  if d.state not in ('QUALIFIED', 'SCOPE_REQUESTED', 'SCOPE_CONFIRMED') then return public.movein_m3_refuse252(d.id, 'answers', 'not_now'); end if;
  if not public.movein_provider_ok252(prov) then return public.movein_m3_refuse252(d.id, 'answers', 'provider_unknown'); end if;
  v := public.movein_mailboxes_verdict252(d.band, _mailboxes);
  if v <> 'ok' then return public.movein_m3_refuse252(d.id, 'answers', v); end if;
  v := public.movein_window_verdict252(_from, _to, (now() at time zone 'UTC')::date);
  if v <> 'ok' then return public.movein_m3_refuse252(d.id, 'answers', v); end if;
  if not public.movein_note_ok252(nt, 0, 1000) then return public.movein_m3_refuse252(d.id, 'answers', 'note_bad'); end if;

  select * into last from public.movein_answers252 a where a.deal_id = d.id order by a.version desc limit 1;
  if last.version is not null and last.provider = prov and last.mailboxes = _mailboxes and last.window_from = _from and last.window_to = _to
     and coalesce(last.note, '') = coalesce(nt, '') then
    return jsonb_build_object('ok', true, 'unchanged', true, 'version', last.version, 'state', d.state, 'message', public.movein_refusal_text252('unchanged'));
  end if;
  ver := coalesce(last.version, 0) + 1;
  if ver > 5 then return public.movein_m3_refuse252(d.id, 'answers', 'too_many'); end if;

  t := public.movein_answers_text252(d.id, ver, prov, _mailboxes, _from, _to, nt);
  h256 := encode(sha256(convert_to(t, 'UTF8')), 'hex');
  h512 := encode(sha512(convert_to(t, 'UTF8')), 'hex');
  s := public.movein_m3_append252(d.id, 'answers', jsonb_build_object('version', ver, 'provider', prov, 'mailboxes', _mailboxes,
         'from', to_char(_from, 'YYYY-MM-DD'), 'to', to_char(_to, 'YYYY-MM-DD'), 'has_note', nt is not null, 'text256', h256, 'text512', h512));
  perform set_config('anexo.e252_door', 'on', true);
  insert into public.movein_answers252 (deal_id, version, provider, mailboxes, window_from, window_to, note, by_user, text256, text512, seq)
  values (d.id, ver, prov, _mailboxes, _from, _to, nt, _user, h256, h512, s);
  perform set_config('anexo.e252_door', 'off', true);

  -- the deal carries the newest answers (the paid wall of E251 guards only money columns)
  update public.movein_deals set source_provider = prov, mailbox_count = _mailboxes, updated_at = now() where id = d.id;

  -- every state change goes the one phase38 road (row lock, gates, audit line); a refused step rolls the whole answer back
  if d.state = 'QUALIFIED' then
    tr := public.movein_transition(d.id, 'SCOPE_REQUESTED'::public.movein_state, 'customer', 'the customer opened the questions', null, _user);
    if not coalesce((tr ->> 'ok')::boolean, false) then raise exception 'E252: transition refused: %', tr using errcode = 'P0E5T'; end if;
  end if;
  if d.state in ('QUALIFIED', 'SCOPE_REQUESTED') then
    tr := public.movein_transition(d.id, 'SCOPE_CONFIRMED'::public.movein_state, 'customer', 'the customer answered the questions', 'answers v' || ver::text || ' sha256 ' || h256, _user);
    if not coalesce((tr ->> 'ok')::boolean, false) then raise exception 'E252: transition refused: %', tr using errcode = 'P0E5T'; end if;
  end if;
  return jsonb_build_object('ok', true, 'version', ver, 'seq', s, 'text256', h256, 'text512', h512,
                            'state', (select x.state from public.movein_deals x where x.id = d.id), 'stage', public.movein_stage251(d.id));
exception when sqlstate 'P0E5T' then
  return jsonb_build_object('ok', false, 'error', 'not_now', 'message', public.movein_refusal_text252('not_now'));
end $$;

-- THE PLAN REPLY DOOR: accept the written plan, or ask for a change (with what to change)
create or replace function public.movein_plan_reply252(_deal uuid, _user uuid, _reply text, _note text default null)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare d public.movein_deals; rp text := lower(btrim(coalesce(_reply, ''))); nt text := nullif(btrim(coalesce(_note, '')), ''); n integer; t text; s bigint;
        h256 text; h512 text; tr jsonb;
begin
  if current_setting('anexo.movein_m3', true) = 'off' then return jsonb_build_object('ok', false, 'error', 'paused', 'message', public.movein_refusal_text252('paused')); end if;
  d := public.movein_m3_own_deal252(_deal, _user);
  if d.id is null then return public.movein_m3_refuse252(null, 'plan', 'not_found'); end if;
  if d.state <> 'WRITTEN_PLAN_SENT' then
    -- an accept that was already taken answers ok again (a double click is not an error)
    if rp = 'accept' and exists (select 1 from public.movein_plan_replies252 r where r.deal_id = d.id and r.reply = 'accept') then
      return jsonb_build_object('ok', true, 'unchanged', true, 'reply', 'accept', 'state', d.state);
    end if;
    return public.movein_m3_refuse252(d.id, 'plan', 'not_now');
  end if;
  if rp not in ('accept', 'change') then return public.movein_m3_refuse252(d.id, 'plan', 'reply_unknown'); end if;
  if rp = 'change' and not public.movein_note_ok252(nt, 10, 1000) then return public.movein_m3_refuse252(d.id, 'plan', 'change_note_needed'); end if;
  if rp = 'accept' and not public.movein_note_ok252(nt, 0, 1000) then return public.movein_m3_refuse252(d.id, 'plan', 'note_bad'); end if;
  select coalesce(max(r.n), 0) + 1 into n from public.movein_plan_replies252 r where r.deal_id = d.id;
  if n > 6 or (rp = 'change' and n > 5) then return public.movein_m3_refuse252(d.id, 'plan', 'too_many'); end if;

  t := public.movein_reply_text252(d.id, n, rp, nt);
  h256 := encode(sha256(convert_to(t, 'UTF8')), 'hex');
  h512 := encode(sha512(convert_to(t, 'UTF8')), 'hex');
  s := public.movein_m3_append252(d.id, case rp when 'accept' then 'plan_accept' else 'plan_change' end,
         jsonb_build_object('n', n, 'has_note', nt is not null, 'text256', h256, 'text512', h512));
  perform set_config('anexo.e252_door', 'on', true);
  insert into public.movein_plan_replies252 (deal_id, n, reply, note, by_user, text256, text512, seq) values (d.id, n, rp, nt, _user, h256, h512, s);
  perform set_config('anexo.e252_door', 'off', true);

  if rp = 'accept' then
    tr := public.movein_transition(d.id, 'PLAN_ACCEPTED'::public.movein_state, 'customer', 'the customer accepted the written plan', 'reply ' || n::text || ' sha256 ' || h256, _user);
    if not coalesce((tr ->> 'ok')::boolean, false) then raise exception 'E252: transition refused: %', tr using errcode = 'P0E5T'; end if;
    -- a move paid in full needs no invoice: the E251 transition carries it on (still gated by the paid leg; if the gate says no, the accept stands)
    if d.paid_in_full then
      perform public.movein_transition(d.id, 'DEPOSIT_PAID_50'::public.movein_state, 'system', 'paid in full at checkout', null, null);
    end if;
  else
    -- a change request does not move the step; it is written on the phase37 audit so the team sees it in the deal history
    insert into public.movein_audit (deal_id, actor, actor_id, action, from_state, to_state, reason, evidence, payload)
    values (d.id, 'customer', _user, 'plan_change_requested', d.state, d.state, 'the customer asked for a change to the written plan', 'reply ' || n::text || ' sha256 ' || h256,
            jsonb_build_object('n', n));
  end if;
  return jsonb_build_object('ok', true, 'reply', rp, 'n', n, 'seq', s, 'text256', h256, 'text512', h512,
                            'state', (select x.state from public.movein_deals x where x.id = d.id), 'stage', public.movein_stage251(d.id));
exception when sqlstate 'P0E5T' then
  return jsonb_build_object('ok', false, 'error', 'not_now', 'message', public.movein_refusal_text252('not_now'));
end $$;

-- WHAT THE PAGE MAY SHOW AND OFFER (the caller's own deal only; nothing internal; the note comes back only to its writer)
create or replace function public.movein_m3_view252(_deal uuid, _user uuid)
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'can_answer', d.state in ('QUALIFIED', 'SCOPE_REQUESTED', 'SCOPE_CONFIRMED') and coalesce((select max(a.version) from public.movein_answers252 a where a.deal_id = d.id), 0) < 5,
    'can_reply', d.state = 'WRITTEN_PLAN_SENT' and coalesce((select max(r.n) from public.movein_plan_replies252 r where r.deal_id = d.id), 0) < 6,
    'can_ask_change', d.state = 'WRITTEN_PLAN_SENT' and coalesce((select max(r.n) from public.movein_plan_replies252 r where r.deal_id = d.id), 0) < 5,
    'band', d.band, 'mailboxes_max', public.movein_band_max252(d.band),
    'window_first_day', to_char((now() at time zone 'UTC')::date + 7, 'YYYY-MM-DD'),
    'window_last_day', to_char((now() at time zone 'UTC')::date + 365, 'YYYY-MM-DD'),
    'providers', jsonb_build_array('gmail', 'outlook', 'zoho', 'imap', 'other'),
    'answers', (select jsonb_build_object('version', a.version, 'provider', a.provider, 'mailboxes', a.mailboxes, 'from', to_char(a.window_from, 'YYYY-MM-DD'),
                         'to', to_char(a.window_to, 'YYYY-MM-DD'), 'note', a.note, 'at', a.at, 'seq', a.seq, 'text256', a.text256)
                  from public.movein_answers252 a where a.deal_id = d.id order by a.version desc limit 1),
    'answers_left', 5 - coalesce((select max(a.version) from public.movein_answers252 a where a.deal_id = d.id), 0),
    'last_reply', (select jsonb_build_object('n', r.n, 'reply', r.reply, 'note', r.note, 'at', r.at, 'seq', r.seq, 'text256', r.text256)
                     from public.movein_plan_replies252 r where r.deal_id = d.id order by r.n desc limit 1),
    'change_pending', d.state = 'WRITTEN_PLAN_SENT'
                      and coalesce((select r.reply = 'change' from public.movein_plan_replies252 r where r.deal_id = d.id order by r.n desc limit 1), false))
  from public.movein_deals d where d.id = _deal and _user is not null and d.user_id = _user
$$;

-- a receipt of one line of the customer's own deal: the line, both hashes, the RFC 9162 inclusion proof against the current root
create or replace function public.movein_m3_receipt252(_deal uuid, _user uuid, _seq bigint)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare l public.movein_m3_ledger252; size bigint;
begin
  if _deal is null or _user is null or _seq is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if not exists (select 1 from public.movein_deals d where d.id = _deal and d.user_id = _user) then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  select * into l from public.movein_m3_ledger252 e where e.seq = _seq and e.deal_id = _deal and e.kind <> 'refused';
  if l.seq is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  select max(e.seq) into size from public.movein_m3_ledger252 e;
  if size > 100000 then return jsonb_build_object('ok', false, 'error', 'chain_too_long_for_a_proof_here'); end if;
  return jsonb_build_object('ok', true, 'seq', l.seq, 'kind', l.kind, 'detail', l.detail, 'at', l.at,
    'text', public.movein_m3_ledger_text252(l.seq, l.deal_id, l.kind, l.detail, l.at), 'prev256', l.prev256, 'h256', l.h256, 'prev512', l.prev512, 'h512', l.h512,
    'tree_size', size, 'root', public.movein_m3_root252(size), 'path', to_jsonb(public.calendar_record_path249(public.movein_m3_leaves252(size), (l.seq - 1)::int)));
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. CENSUS, DRIFT CENSUS, SELF-AUDIT (numbers only; the drift census must be EMPTY)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_m3_counts252()
returns table (item text, n bigint) language sql stable security definer set search_path = public, pg_temp as $$
  select 'deals with answers', count(distinct a.deal_id) from public.movein_answers252 a
  union all select 'answer versions', count(*) from public.movein_answers252
  union all select 'plans accepted', count(*) from public.movein_plan_replies252 r where r.reply = 'accept'
  union all select 'change requests', count(*) from public.movein_plan_replies252 r where r.reply = 'change'
  union all select 'refused lines', count(*) from public.movein_m3_ledger252 e where e.kind = 'refused'
  union all select 'chain lines', count(*) from public.movein_m3_ledger252
  union all select 'paid deals waiting for answers', count(*) from public.movein_deals d where d.paid_in_full and d.state in ('QUALIFIED', 'SCOPE_REQUESTED')
  union all select 'plans waiting for the customer', count(*) from public.movein_deals d where d.state = 'WRITTEN_PLAN_SENT'
$$;

create or replace function public.movein_m3_drift252()
returns table (kind text, ref uuid, detail text) language sql stable security definer set search_path = public, pg_temp as $$
  -- an answers row without its chain line, or whose hashes are not on that line
  select 'answers_without_line', a.deal_id, 'version ' || a.version::text from public.movein_answers252 a
   where not exists (select 1 from public.movein_m3_ledger252 e where e.seq = a.seq and e.deal_id = a.deal_id and e.kind = 'answers'
                        and e.detail ->> 'text256' = a.text256 and e.detail ->> 'text512' = a.text512)
  union all
  select 'reply_without_line', r.deal_id, 'reply ' || r.n::text from public.movein_plan_replies252 r
   where not exists (select 1 from public.movein_m3_ledger252 e where e.seq = r.seq and e.deal_id = r.deal_id
                        and e.kind = case r.reply when 'accept' then 'plan_accept' else 'plan_change' end and e.detail ->> 'text256' = r.text256)
  union all
  -- a chain line of answers or a reply without its row
  select 'line_without_row', e.deal_id, e.kind || ' seq ' || e.seq::text from public.movein_m3_ledger252 e
   where (e.kind = 'answers' and not exists (select 1 from public.movein_answers252 a where a.seq = e.seq))
      or (e.kind in ('plan_accept', 'plan_change') and not exists (select 1 from public.movein_plan_replies252 r where r.seq = e.seq))
  union all
  -- a row whose stored hashes are no longer the hashes of its own words (a row changed behind the wall)
  select 'answers_hash_wrong', a.deal_id, 'version ' || a.version::text from public.movein_answers252 a
   where a.text256 <> encode(sha256(convert_to(public.movein_answers_text252(a.deal_id, a.version, a.provider, a.mailboxes, a.window_from, a.window_to, a.note), 'UTF8')), 'hex')
  union all
  select 'reply_hash_wrong', r.deal_id, 'reply ' || r.n::text from public.movein_plan_replies252 r
   where r.text256 <> encode(sha256(convert_to(public.movein_reply_text252(r.deal_id, r.n, r.reply, r.note), 'UTF8')), 'hex')
  union all
  -- an accepted plan whose deal is still waiting on the plan, or a deal past the plan with no accept on record although it was answered through this door
  select 'accept_but_still_waiting', r.deal_id, 'state WRITTEN_PLAN_SENT' from public.movein_plan_replies252 r join public.movein_deals d on d.id = r.deal_id
   where r.reply = 'accept' and d.state = 'WRITTEN_PLAN_SENT'
  union all
  -- answers or a reply whose deal is gone
  select 'row_without_deal', a.deal_id, 'answers' from public.movein_answers252 a where not exists (select 1 from public.movein_deals d where d.id = a.deal_id)
$$;

create or replace function public.movein_m3_audit252()
returns table (item text, ok boolean) language sql stable security definer set search_path = public, pg_temp as $$
  select 'the mailbox rule: inside the paid band only',
         public.movein_mailboxes_verdict252('1-5', 5) = 'ok' and public.movein_mailboxes_verdict252('1-5', 6) = 'mailboxes_over_band'
         and public.movein_mailboxes_verdict252('6-15', 0) = 'mailboxes_too_few' and public.movein_mailboxes_verdict252('x', 3) = 'unknown_band'
         and public.movein_mailboxes_verdict252('30plus', 5001) = 'mailboxes_over_band' and public.movein_mailboxes_verdict252('16-29', null) = 'mailboxes_missing'
  union all select 'the window rule: at least 7 days ahead, at most 60 days long, inside one year',
         public.movein_window_verdict252(date '2027-02-01', date '2027-02-20', date '2027-01-20') = 'ok'
         and public.movein_window_verdict252(date '2027-01-26', date '2027-02-20', date '2027-01-20') = 'window_too_soon'
         and public.movein_window_verdict252(date '2027-02-20', date '2027-02-01', date '2027-01-20') = 'window_order'
         and public.movein_window_verdict252(date '2027-02-01', date '2027-04-03', date '2027-01-20') = 'window_too_long'
         and public.movein_window_verdict252(date '2028-01-01', date '2028-02-01', date '2027-01-20') = 'window_too_far'
         and public.movein_window_verdict252(null, date '2027-02-01', date '2027-01-20') = 'window_missing'
  union all select 'the provider list is closed', public.movein_provider_ok252('gmail') and not public.movein_provider_ok252('GMAIL') and not public.movein_provider_ok252(null)
         and not public.movein_provider_ok252('yahoo')
  union all select 'no refusal sentence carries an address', not exists (select 1 from unnest(array['not_found', 'not_now', 'provider_unknown', 'unknown_band',
         'mailboxes_missing', 'mailboxes_too_few', 'mailboxes_over_band', 'window_missing', 'window_order', 'window_too_soon', 'window_too_long', 'window_too_far',
         'note_bad', 'change_note_needed', 'reply_unknown', 'too_many', 'unchanged', 'paused', 'anything_else']) c
         where position('@' in public.movein_refusal_text252(c)) > 0 or char_length(public.movein_refusal_text252(c)) < 20)
  union all select 'the three new tables have row level security forced', (select count(*) = 3 from pg_class c where c.relnamespace = 'public'::regnamespace and c.relforcerowsecurity
         and c.relname in ('movein_m3_ledger252', 'movein_answers252', 'movein_plan_replies252'))
  union all select 'a RESTRICTIVE deny for client roles on the three tables', (select count(*) = 3 from pg_policy p where p.polname like 'movein\_%252\_deny\_client' and not p.polpermissive)
  union all select 'every wall trigger stands ENABLE ALWAYS', (select count(*) = 6 from pg_trigger t where t.tgenabled = 'A'
         and t.tgname in ('movein_m3_ledger_guard252', 'movein_m3_ledger_trunc252', 'movein_m3_rows_guard252', 'movein_m3_rows_trunc252'))
  union all select 'one accept per deal is a database wall', exists (select 1 from pg_indexes i where i.indexname = 'movein_plan_replies252_one_accept')
  union all select 'the chain verifies', ((public.movein_m3_verify252(null)) ->> 'ok')::boolean
  union all select 'no drift', not exists (select 1 from public.movein_m3_drift252())
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. RIGHTS: no client role runs any E252 function; the doors and readers are for the service role; the inner writers for nobody
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $grants$
declare r record;
begin
  for r in select p.oid::regprocedure as f, p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_%252' loop
    execute format('revoke all on function %s from public, anon, authenticated', r.f);
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      if r.proname in ('movein_m3_append252', 'movein_m3_refuse252', 'movein_m3_own_deal252', 'movein_m3_ledger_guard252', 'movein_m3_rows_guard252', 'movein_m3_guard252_ddl') then
        execute format('revoke all on function %s from service_role', r.f);
      else
        execute format('grant execute on function %s to service_role', r.f);
      end if;
    end if;
  end loop;
end $grants$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. THE DDL GUARD: the walls and the rules stay (install switch anexo.e252_install opens it only for this file)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_m3_guard252_ddl()
returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record;
begin
  if current_setting('anexo.e252_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ '(movein_m3_ledger252|movein_answers252|movein_plan_replies252|movein_answers_set252|movein_plan_reply252|movein_mailboxes_verdict252|movein_window_verdict252|movein_m3_ledger_guard252|movein_m3_rows_guard252|movein_plan_replies252_one_accept)' then
        raise exception 'E252 guard: % may not be dropped (what customers answered is held by it); disable the event trigger movein_m3_guard252 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.movein_m3_ledger252') is not null and (
       not exists (select 1 from pg_trigger t where t.tgrelid = 'public.movein_m3_ledger252'::regclass and t.tgname = 'movein_m3_ledger_guard252' and t.tgenabled = 'A')
    or not (select c.relforcerowsecurity from pg_class c where c.oid = 'public.movein_m3_ledger252'::regclass)) then
    raise exception 'E252 guard: the answers chain wall must stay ENABLE ALWAYS with row level security forced';
  end if;
  if (to_regclass('public.movein_answers252') is not null
        and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.movein_answers252'::regclass and t.tgname = 'movein_m3_rows_guard252' and t.tgenabled = 'A'))
     or (to_regclass('public.movein_plan_replies252') is not null
        and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.movein_plan_replies252'::regclass and t.tgname = 'movein_m3_rows_guard252' and t.tgenabled = 'A')) then
    raise exception 'E252 guard: the walls on the answers and the plan replies must stay ENABLE ALWAYS';
  end if;
  if to_regprocedure('public.movein_mailboxes_verdict252(text,integer)') is not null
     and (public.movein_mailboxes_verdict252('1-5', 6) <> 'mailboxes_over_band' or public.movein_mailboxes_verdict252('6-15', 16) <> 'mailboxes_over_band'
          or public.movein_mailboxes_verdict252('16-29', 30) <> 'mailboxes_over_band') then
    raise exception 'E252 guard: the mailbox rule may not be loosened (more mailboxes than the paid band is work nobody paid for); a new rule is a new E-file';
  end if;
  if to_regprocedure('public.movein_window_verdict252(date,date,date)') is not null
     and public.movein_window_verdict252(date '2027-01-21', date '2027-01-25', date '2027-01-20') <> 'window_too_soon' then
    raise exception 'E252 guard: the date window rule may not be loosened; a new rule is a new E-file';
  end if;
end $$;
revoke all on function public.movein_m3_guard252_ddl() from public, anon, authenticated;

do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'movein_m3_guard252') then
    begin
      create event trigger movein_m3_guard252 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER POLICY', 'DROP POLICY')
        execute function public.movein_m3_guard252_ddl();
    exception when insufficient_privilege then raise notice 'E252: the event trigger movein_m3_guard252 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'movein_m3_guard252_drop') then
    begin
      create event trigger movein_m3_guard252_drop on sql_drop execute function public.movein_m3_guard252_ddl();
    exception when insufficient_privilege then raise notice 'E252: the event trigger movein_m3_guard252_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'movein_m3_guard252' and evtenabled = 'D') then execute 'alter event trigger movein_m3_guard252 enable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'movein_m3_guard252_drop' and evtenabled = 'D') then execute 'alter event trigger movein_m3_guard252_drop enable'; end if;
end $evt$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. SELFTEST: pure rules, property sweep, the doors end to end with refusals, the walls, the receipt, parity; all rolled back (P0E5Z)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e252_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E252 selftest failed: %', _what; end if; end $$;
create or replace function pg_temp.e252_refused(_sql text, _state text) returns boolean language plpgsql as $$
declare st text;
begin
  execute _sql;
  return false;
exception when others then
  get stacked diagnostics st = returned_sqlstate;
  return st = _state;   -- any other fault of a probe is NOT a refusal of THIS wall
end $$;

do $selftest$
declare u uuid := gen_random_uuid(); o uuid := gen_random_uuid(); i1 uuid; d1 uuid; v jsonb; n bigint; l0 bigint; a0 bigint; r0 bigint;
        f date := (now() at time zone 'UTC')::date + 14; t date := (now() at time zone 'UTC')::date + 30;
begin
  -- pure rules (no data)
  perform pg_temp.e252_ok(public.movein_band_max252('1-5') = 5 and public.movein_band_max252('6-15') = 15 and public.movein_band_max252('16-29') = 29
                          and public.movein_band_max252('30plus') = 5000 and public.movein_band_max252('x') is null, 'the largest count of a band');
  perform pg_temp.e252_ok(public.movein_mailboxes_verdict252('6-15', 16) = 'mailboxes_over_band', 'REFUSAL: one mailbox more than the paid band');
  perform pg_temp.e252_ok(public.movein_mailboxes_verdict252('6-15', 3) = 'ok', 'fewer mailboxes than the band is fine');
  -- PROPERTY: for every band, exactly the counts 1..max are ok (sweep of 0..5100)
  perform pg_temp.e252_ok(not exists (select 1 from unnest(array['1-5', '6-15', '16-29', '30plus']) b, generate_series(0, 5100) k
                                      where (public.movein_mailboxes_verdict252(b, k) = 'ok') <> (k between 1 and public.movein_band_max252(b))),
                          'PROPERTY: a count is ok exactly when it is between 1 and the band maximum');
  -- PROPERTY: a window is ok exactly when all four conditions hold (sweep of 0..400 days ahead, 0..70 days long)
  perform pg_temp.e252_ok(not exists (select 1 from generate_series(0, 400, 3) a, generate_series(-2, 70, 4) w
                                      where (public.movein_window_verdict252(date '2027-01-01' + a, date '2027-01-01' + a + w, date '2027-01-01') = 'ok')
                                            <> (w >= 0 and a >= 7 and w <= 60 and a + w <= 365)),
                          'PROPERTY: the date window rule');
  perform pg_temp.e252_ok(public.movein_note_ok252(null, 0, 1000) and not public.movein_note_ok252(null, 10, 1000) and not public.movein_note_ok252('short', 10, 1000)
                          and public.movein_note_ok252('please move the shared mailbox last', 10, 1000) and not public.movein_note_ok252(repeat('x', 1001), 0, 1000)
                          and not public.movein_note_ok252('bad' || chr(7) || 'bell', 0, 1000), 'the note rule with its REFUSALS');
  perform pg_temp.e252_ok(position('@' in public.movein_refusal_text252('mailboxes_over_band')) = 0 and public.movein_refusal_text252('zzz') like 'This could not be saved%',
                          'plain words, no address, a safe sentence for an unknown code');

  select count(*) into l0 from public.movein_m3_ledger252;
  select count(*) into a0 from public.movein_answers252;
  select count(*) into r0 from public.movein_plan_replies252;
  begin
    -- the selftest people (the E251 way: auth.users first because the live account_profiles keeps a foreign key; a live schema that refuses skips the data part)
    if to_regclass('auth.users') is not null then
      begin
        insert into auth.users (id, email) values (u, 'selftest.e252@example.invalid'), (o, 'other.e252@example.invalid');
      exception when others then
        raise notice 'E252 selftest: auth.users refused a made-up person (%), the data part is skipped; the pure rules above passed', sqlerrm;
        raise exception using errcode = 'P0E5Z', message = 'E252 selftest rollback';
      end;
    end if;
    -- a paid deal the E251 way would need billing tables; M3 needs only a deal in QUALIFIED that belongs to the person (band 6-15)
    begin
      insert into public.movein_deals (reference, user_id, company, contact_email, mailbox_count, band, price_gbp, state)
      values ('MOVE-IN-E252-SELFTEST', u, 'E252 Selftest Ltd', 'selftest.e252@example.invalid', 6, '6-15', 1670, 'QUALIFIED') returning id into d1;
    exception when others then
      raise notice 'E252 selftest: the live movein_deals refused a made-up deal (%), the data part is skipped; the pure rules above passed', sqlerrm;
      raise exception using errcode = 'P0E5Z', message = 'E252 selftest rollback';
    end;

    -- 1) REFUSALS of the answers door (nothing is written except ONE refused line per reason)
    perform pg_temp.e252_ok(public.movein_answers_set252(d1, o, 'gmail', 6, f, t) ->> 'error' = 'not_found', 'REFUSAL: somebody else''s deal is not found');
    perform pg_temp.e252_ok(public.movein_answers_set252(gen_random_uuid(), u, 'gmail', 6, f, t) ->> 'error' = 'not_found', 'REFUSAL: a missing deal answers the same');
    perform pg_temp.e252_ok(public.movein_answers_set252(d1, u, 'yahoo', 6, f, t) ->> 'error' = 'provider_unknown', 'REFUSAL: a provider outside the list');
    perform pg_temp.e252_ok(public.movein_answers_set252(d1, u, 'gmail', 16, f, t) ->> 'error' = 'mailboxes_over_band', 'REFUSAL: more mailboxes than the paid band');
    perform pg_temp.e252_ok(public.movein_answers_set252(d1, u, 'gmail', 16, f, t) ->> 'error' = 'mailboxes_over_band', 'the same refusal again');
    perform pg_temp.e252_ok((select count(*) = 1 from public.movein_m3_ledger252 e where e.deal_id = d1 and e.kind = 'refused' and e.detail ->> 'reason' = 'mailboxes_over_band'),
                            'two equal refusals leave ONE refused line');
    perform pg_temp.e252_ok(public.movein_answers_set252(d1, u, 'gmail', 6, (now() at time zone 'UTC')::date + 2, t) ->> 'error' = 'window_too_soon', 'REFUSAL: a window that starts too soon');
    perform pg_temp.e252_ok(public.movein_answers_set252(d1, u, 'gmail', 6, t, f) ->> 'error' = 'window_order', 'REFUSAL: last day before first day');
    perform pg_temp.e252_ok((select d.state = 'QUALIFIED' and d.mailbox_count = 6 from public.movein_deals d where d.id = d1) and not exists (select 1 from public.movein_answers252 a where a.deal_id = d1),
                            'a refused answer changes nothing');
    perform pg_temp.e252_ok(public.movein_plan_reply252(d1, u, 'accept') ->> 'error' = 'not_now', 'REFUSAL: no plan to accept yet');

    -- 2) a good answer: version 1, the deal carries it, the step moves to Details received through the phase38 road, one chain line with both hashes
    v := public.movein_answers_set252(d1, u, ' Gmail ', 12, f, t, 'Two shared mailboxes too');
    perform pg_temp.e252_ok((v ->> 'ok')::boolean and (v ->> 'version')::int = 1 and v ->> 'state' = 'SCOPE_CONFIRMED' and (v -> 'stage' ->> 'step')::int = 2, 'the answers are taken and the step is Details received');
    perform pg_temp.e252_ok((select d.source_provider = 'gmail' and d.mailbox_count = 12 from public.movein_deals d where d.id = d1), 'the deal carries the answers');
    perform pg_temp.e252_ok((select count(*) = 2 from public.movein_audit a where a.deal_id = d1 and a.action = 'state_changed' and a.actor = 'customer'), 'two phase38 audit lines (questions opened, answered)');
    perform pg_temp.e252_ok((select e.detail ->> 'text256' = v ->> 'text256' and e.detail ->> 'text512' = v ->> 'text512' and position('shared' in e.detail::text) = 0
                               from public.movein_m3_ledger252 e where e.seq = (v ->> 'seq')::bigint), 'the chain line carries both hashes and never the words');
    perform pg_temp.e252_ok((public.movein_answers_set252(d1, u, 'gmail', 12, f, t, 'Two shared mailboxes too') ->> 'unchanged')::boolean
                            and (select count(*) = 1 from public.movein_answers252 a where a.deal_id = d1), 'the same answers again write nothing');
    -- 3) corrections: versions 2..5, then the brake
    perform pg_temp.e252_ok((public.movein_answers_set252(d1, u, 'outlook', 11, f, t) ->> 'version')::int = 2, 'a correction is version 2');
    perform public.movein_answers_set252(d1, u, 'outlook', 10, f, t);
    perform public.movein_answers_set252(d1, u, 'outlook', 9, f, t);
    perform pg_temp.e252_ok((public.movein_answers_set252(d1, u, 'outlook', 8, f, t) ->> 'version')::int = 5, 'version 5');
    perform pg_temp.e252_ok(public.movein_answers_set252(d1, u, 'outlook', 7, f, t) ->> 'error' = 'too_many', 'REFUSAL: a sixth version (the brake)');
    v := public.movein_m3_view252(d1, u);
    perform pg_temp.e252_ok(not (v ->> 'can_answer')::boolean and (v -> 'answers' ->> 'mailboxes')::int = 8 and (v ->> 'mailboxes_max')::int = 15 and not (v ->> 'can_reply')::boolean,
                            'the view: newest answers, no more changes, no plan yet');
    perform pg_temp.e252_ok(public.movein_m3_view252(d1, o) is null, 'REFUSAL: the view answers nothing to another person');

    -- 4) the walls
    perform pg_temp.e252_ok(pg_temp.e252_refused(format('update public.movein_answers252 set mailboxes = 1 where deal_id = %L', d1), 'P0E52'), 'REFUSAL: an answer is never changed');
    perform pg_temp.e252_ok(pg_temp.e252_refused(format('delete from public.movein_answers252 where deal_id = %L', d1), 'P0E52'), 'REFUSAL: an answer is never removed');
    perform pg_temp.e252_ok(pg_temp.e252_refused('truncate public.movein_answers252', 'P0E52'), 'REFUSAL: the answers are never truncated');
    perform pg_temp.e252_ok(pg_temp.e252_refused(format('insert into public.movein_answers252 (deal_id, version, provider, mailboxes, window_from, window_to, by_user, text256, text512, seq) values (%L, 5, %L, 1, %L, %L, %L, %L, %L, 1)',
                              gen_random_uuid(), 'gmail', f, t, u, repeat('a', 64), repeat('b', 128)), 'P0E52'), 'REFUSAL: an answers row outside its door');
    perform pg_temp.e252_ok(pg_temp.e252_refused('update public.movein_m3_ledger252 set kind = ''answers''', 'P0E52'), 'REFUSAL: a chain line is never changed');
    perform pg_temp.e252_ok(pg_temp.e252_refused('truncate public.movein_m3_ledger252', 'P0E52'), 'REFUSAL: the chain is never truncated');
    perform pg_temp.e252_ok(pg_temp.e252_refused(format('insert into public.movein_m3_ledger252 (seq, deal_id, kind, at, prev256, h256, prev512, h512) values ((select max(seq) + 1 from public.movein_m3_ledger252), %L, %L, now(), %L, %L, %L, %L)',
                              d1, 'answers', repeat('0', 64), repeat('a', 64), repeat('0', 128), repeat('b', 128)), 'P0E52'), 'REFUSAL: a forged chain line');

    -- 5) the written plan: the team sends it (phase38 road), the customer asks for a change, then accepts; one accept for ever
    perform public.movein_transition(d1, 'WRITTEN_PLAN_SENT'::public.movein_state, 'founder', 'selftest plan', null, null);
    perform pg_temp.e252_ok((select d.state = 'WRITTEN_PLAN_SENT' from public.movein_deals d where d.id = d1), 'the plan is with the customer');
    perform pg_temp.e252_ok(public.movein_plan_reply252(d1, o, 'accept') ->> 'error' = 'not_found', 'REFUSAL: another person can not accept');
    perform pg_temp.e252_ok(public.movein_plan_reply252(d1, u, 'maybe') ->> 'error' = 'reply_unknown', 'REFUSAL: an unknown reply');
    perform pg_temp.e252_ok(public.movein_plan_reply252(d1, u, 'change', 'too short') ->> 'error' = 'change_note_needed', 'REFUSAL: a change without saying what');
    v := public.movein_plan_reply252(d1, u, 'change', 'Please switch on a Saturday night instead');
    perform pg_temp.e252_ok((v ->> 'ok')::boolean and v ->> 'state' = 'WRITTEN_PLAN_SENT' and (public.movein_m3_view252(d1, u) ->> 'change_pending')::boolean,
                            'a change request is taken and the step does not move');
    perform pg_temp.e252_ok(exists (select 1 from public.movein_audit a where a.deal_id = d1 and a.action = 'plan_change_requested'), 'the team sees the change request in the deal history');
    v := public.movein_plan_reply252(d1, u, 'accept');
    perform pg_temp.e252_ok((v ->> 'ok')::boolean and v ->> 'state' = 'PLAN_ACCEPTED' and (v -> 'stage' ->> 'step')::int = 4, 'the plan is accepted: step 4');
    perform pg_temp.e252_ok((public.movein_plan_reply252(d1, u, 'accept') ->> 'unchanged')::boolean and (select count(*) = 1 from public.movein_plan_replies252 r where r.deal_id = d1 and r.reply = 'accept'),
                            'a second click on Accept is not an error and writes nothing');
    perform pg_temp.e252_ok(public.movein_plan_reply252(d1, u, 'change', 'I changed my mind about the date') ->> 'error' = 'not_now', 'REFUSAL: no change after the accept');
    perform pg_temp.e252_ok(public.movein_answers_set252(d1, u, 'gmail', 6, f, t) ->> 'error' = 'not_now', 'REFUSAL: no new answers after the plan is accepted');

    -- 6) the chain, the receipt (RFC 9162), the census, the drift
    perform pg_temp.e252_ok(((public.movein_m3_verify252(null)) ->> 'ok')::boolean, 'the chain verifies with SHA-256 AND SHA-512');
    select r.seq into n from public.movein_plan_replies252 r where r.deal_id = d1 and r.reply = 'accept';
    v := public.movein_m3_receipt252(d1, u, n);
    perform pg_temp.e252_ok((v ->> 'ok')::boolean and public.calendar_record_incl_ok249(v ->> 'h256', (v ->> 'seq')::int - 1, (v ->> 'tree_size')::int, v ->> 'root',
                              array(select jsonb_array_elements_text(v -> 'path'))), 'RFC 9162: the receipt of the accept proves its line is in the tree');
    perform pg_temp.e252_ok(public.movein_m3_receipt252(d1, o, n) ->> 'error' = 'not_found', 'REFUSAL: a receipt only for the owner of the deal');
    perform pg_temp.e252_ok(not exists (select 1 from public.movein_m3_drift252() x where x.ref = d1), 'no drift about the selftest deal');
    perform pg_temp.e252_ok((select c.n from public.movein_m3_counts252() c where c.item = 'plans accepted') >= 1, 'the census counts');
    perform pg_temp.e252_ok((public.movein_m3_head252() ->> 'root') is not null, 'a head for the signer');
    raise exception using errcode = 'P0E5Z', message = 'E252 selftest rollback';
  exception when sqlstate 'P0E5Z' then null;
  end;
  perform pg_temp.e252_ok((select count(*) from public.movein_m3_ledger252) = l0, 'nothing of the selftest is left behind (chain)');
  perform pg_temp.e252_ok((select count(*) from public.movein_answers252) = a0 and (select count(*) from public.movein_plan_replies252) = r0, 'nothing of the selftest is left behind (rows)');
  -- PARITY: every existing function this file leans on is exactly as it was before this file (no touch)
  perform pg_temp.e252_ok(not exists (select 1 from e252_parity p where to_regprocedure(p.fn) is null
                                        or p.body256 <> encode(sha256(convert_to(pg_get_functiondef(to_regprocedure(p.fn)), 'UTF8')), 'hex')),
                          'PARITY: movein_transition, movein_stage251, movein_customer_view and movein_open_from_intent251 are untouched');
  perform pg_temp.e252_ok((select bool_and(a.ok) from public.movein_m3_audit252() a where a.item <> 'no drift'), 'the self-audit holds (rules, words, walls, forced RLS, chain)');
end $selftest$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. the install line on the E225 ledger (once per content), with the SHA-256 AND SHA-512 of the bodies
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $install$
declare body text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into body from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_%252' and p.proname <> 'movein_m3_guard252_ddl';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E252'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E252', jsonb_build_object('what', 'Move-In M3: the customer answers the questions and accepts the plan or asks for a change, chain',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex')));
  end if;
end $install$;

select set_config('anexo.e252_install', 'off', false);
