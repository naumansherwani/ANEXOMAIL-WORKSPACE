
-- E255 THE MIGRATOR (PHASE P), PART 1: EVERY PAID MOVE-IN GETS ITS MAILBOX LIST, EVERY COPY OF THE EXISTING E35 WALLED GARDEN IS TIED TO ITS MOVE, EVERY FOLDER IS
--   COUNTED SOURCE AGAINST WHAT ARRIVED, THE STAFF WORK QUEUE IS BUILT FROM THE TRUTH IN THE DATABASE, AND A MOVE CAN NO LONGER BE CALLED "DATA VERIFIED" WITH AN EMPTY LIST
--   (awam, phase P = the migrator, his 21 Dec 2026 20:56 and 21:10 words: "migrator YEH NEXT HAI", "JO BHI LIKHO OLD SQL READ KERO DUNIYA KA ADVANCE SQL LIKHO", 21:16:
--   "WEBSEARCH KI COPY NAHI LENI HAI BALKAY HUMNE INSPIRATION LENI HAI LEKIN ORIGINALITY ANEXOMAIL KI HOGI"; no new phase number: Folder 8, phase P Managed Move-In R4-11).
-- SIDE: AWAM ONLY. Nothing of the Resolution Hub is in this file. The Hub card (AD82) keeps reading counts only; the Hub staff screen for this queue is a later Hub step.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E255.sql
-- PLAN-READ: docs/claude/MIGRATOR-PHASE-P-RESEARCH-AND-PLAN-21DEC.md (the research of 59 pages, Japan, China, Europe, USA, own words, and the list given to the gates).
-- DECISION-READ: docs/claude/anexomail-command-center/admin-desk/OS-FINAL-DECISION-24NOV.md (A2: the staff side sees a customer only through signed, read-only,
--   purpose-limited doors; B1: ONE migrator engine, same receipt mig_chain, same walled garden E35; B2: staff see numbers and states only, never mail content, never
--   the old-provider password; B3: staff never start a customer's import and never hold an old-provider password; C: AWL-MI1 attachments and AWL-MI3 storage pool are
--   the next parts of phase P, not this file). E255 follows all of them: the copy is started only by the customer, the queue holds counts, states and a case number.
-- DECISION-READ: docs/claude/MOVE-IN-SYSTEM-PLAN-24NOV.md (notes 1, 2, 5, 8: ONE migrator and ONE sealed receipt for self-serve import and Managed Move-In; no password by
--   e-mail; every count is an audit line; "complete" only with real proof), docs/claude/anexomail-command-center/admin-desk/OS-IMPORT-CONNECT-PLAN-24NOV.md (package split).
-- SCHEMA-FIRST: read before writing: public.movein_deals (id, reference, user_id, owner_id, state movein_state, band, mailbox_count, paid_in_full, deposit_paid_at),
--   public.movein_mailboxes (phase37: deal_id, address, destination, source_provider, messages_source, messages_copied, messages_verified, folders_found, result
--   movein_result, exceptions, operator, verified_at, last_checked_at; constraint movein_mailboxes_counts_chk: verified <= copied <= source), public.mig_sessions,
--   public.mig_items (outcome copied | duplicate | too_large | failed), public.mig_chain and public.migration_chain_verify(uuid) (E35), public._mig_can_use_mailbox (E35),
--   public.mail_accounts (org_id, address), public.movein_band_max252 (E252), public.calendar_record_mth249, calendar_record_path249, calendar_record_incl_ok249,
--   calendar_record_sig_shape249 (E249, REUSED, never copied), public.org_ledger_append225 (E225).
-- E-SERIES-READ: E35 (the walled garden: the ONLY road a migrated mail takes is migration_ingest with a one-use token; the old mailbox is only READ; the app password is never
--   stored; per-session SHA-256 chain with a seal; this file never writes a mail and never touches that road), E253 (the chain pattern: one writer, a guard that recomputes
--   SHA-256 AND SHA-512 when a line is written, ENABLE ALWAYS walls, forced RLS with RESTRICTIVE deny, heads kept only with BOTH signatures in shape after the database
--   recomputed size, root and SHA-512, a watcher that never blocks, a gap table, drift census, DDL guard with an install switch, selftest that makes its people in
--   auth.users first), E252 (movein_band_max252: a band never covers more mailboxes than it was paid for; refusals as data, the owner re-checked in the database, the same
--   answer for a missing and a foreign deal), E251 (the 11-step map; a paid deal = paid_in_full or deposit_paid_at), E249 (RFC 9162 functions), E225 (install line).
--   OLD NON-E SQL READ: sql/phase37_movein_ops.sql (movein_mailboxes exists but NO function writes a row into it; the gate 'data_verified' in movein_transition passes
--   when there is NO row: an empty list counted as "all verified" = the loophole closed below), sql/editor/phase38_movein_hardening.sql (the counts constraint),
--   sql/phase40_evidence_truth.sql (the evidence census reads movein_mailboxes).
-- ADVANCE-RESEARCH: [BL-AWAM-MIGRATOR P1] pages read 21 Dec 2026 and kept in front as INSPIRATION ONLY (own words, nothing copied; the full list is in the plan file):
--   Microsoft Exchange Online (IMAP migration moves mail only, items above 35 MB are not moved, up to 500,000 items, lower the MX TTL to about one hour; basic auth for IMAP
--   is switched off, a third party needs OAuth); Google Workspace (IMAP download 2,500 MB a day per account, the import report counts imported and failed mail and folders
--   that could not be read); BitTitan MigrationWiz (per-mailbox status, folder summary with success and error counts, pre-stage then MX cutover then a delta pass);
--   Quest (per folder: migrated + skipped + other must equal the folder total, that is how every item is shown to be evaluated); Alibaba Mail (per account status
--   incl. "authentication failed", "pending user login", "completed when no new mail for 7 days"; batch without passwords: the employee signs in himself); Zoho (per user
--   status, retry failed, sync completed); Proton (time range, imports newest first; login details deleted after the import); IONOS (delta migration after the copy,
--   temporary passwords recommended); LINE WORKS Japan (IMAP migration per user by API); Cybozu Garoon Japan (keep the old server until sending and receiving are
--   confirmed); UK ICO and UK GDPR Article 28 (a processor works only on documented instructions and deletes at the end); post-migration validation practice (delta per
--   mailbox, investigate a negative gap, keep artefacts: "no artefact means the step did not happen").
-- ORIGINALITY (what only Anexomail does, written as his rule "inspiration, not copy"): (1) every count of a move is a line on a SHA-256 AND SHA-512 chain whose head is
--   signed with Ed25519 AND ML-DSA-65 and checked by the customer's own device (no researched product gives the customer a signed, checkable migration record); (2) the
--   per-folder rule "source = copied + duplicate + too large + failed" is enforced by the DATABASE from the real item rows of the walled garden, never from a number the
--   worker claims; (3) the staff queue names no company and no address, only the case number and the mailbox ordinal; (4) a move can not be called verified with an empty
--   list; (5) staff never see or type the customer's old password: the customer connects each mailbox himself on the existing import page and the copy is tied to his move
--   by the database.
-- RULE 52: S = the move ledger is its own SHA-256 AND SHA-512 chain checked by the database on write; its head is signed Ed25519 AND ML-DSA-65 by the engine and kept only
--   after the database recomputed size, root and SHA-512; a receipt line carries its RFC 9162 inclusion proof; addresses enter the ledger only as SHA-256; the session
--   seal of E35 is verified before a mailbox is called verified; M = not applicable; L = walls ENABLE ALWAYS, forced RLS with RESTRICTIVE deny, advisory locks, the watcher
--   on mig_sessions never blocks a copy (a fault is a gap row), the data-verified wall, drift census, self-audit, DDL guard, rolled-back selftest with refusals, a property
--   sweep of the verdict rule, a parity proof that E35, movein_transition and the E252 and E253 doors are untouched.
-- WHAT IS NEW (additive; NO existing function body, row, constraint or policy is changed):
--   (1) pure rules: task states, passes, the folder verdict, the ledger and head texts, the queue clocks.
--   (2) movein_mig_ledger255 (the move chain) + movein_mig_gaps255 + movein_mig_heads255 + head store + receipt.
--   (3) movein_mig_links255 (a copy tied to its move), movein_mig_folders255 (source count per folder), movein_mig_tasks255 (one work row per mailbox).
--   (4) doors: mailbox add (customer), folder report (worker), refresh (engine), assign (staff by hash), too-large told (customer), queue (staff, counts and case only),
--       board (customer), ready.
--   (5) the watcher on mig_sessions (a copy of a listed mailbox is tied to its move by itself) and the data-verified wall on movein_deals.
--   (6) census, drift census, self-audit, rights, DDL guard, selftest, install line.
-- HONEST LIMITS (written, never hidden): attachments FILES are still not copied by E35 (only names and sizes; the whole raw mail is hashed), contacts and calendars are not
--   moved yet, Microsoft 365 sources need OAuth (his word on the Microsoft app registration first); these are later parts of phase P and are NOT claimed by this file.

set search_path = public, extensions, pg_temp;
select set_config('anexo.e255_install', 'on', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 0. what this file needs (stops with one plain line, nothing changed)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $pre$
begin
  if to_regclass('public.movein_deals') is null or to_regclass('public.movein_mailboxes') is null then
    raise exception 'E255: the Move-In tables of phase37 are missing; nothing was changed';
  end if;
  if to_regclass('public.mig_sessions') is null or to_regclass('public.mig_items') is null or to_regprocedure('public.migration_chain_verify(uuid)') is null
     or to_regprocedure('public._mig_can_use_mailbox(uuid,uuid,text)') is null then
    raise exception 'E255: E35 (the migration walled garden) is missing; nothing was changed';
  end if;
  if to_regprocedure('public.movein_band_max252(text)') is null then raise exception 'E255: E252 is missing (movein_band_max252); run sql-run.sh, it runs the files in number order; nothing was changed'; end if;
  if to_regclass('public.movein_stage_ledger253') is null then raise exception 'E255: E253 is missing; run sql-run.sh, it runs the files in number order; nothing was changed'; end if;
  if to_regprocedure('public.calendar_record_mth249(text[])') is null or to_regprocedure('public.calendar_record_path249(text[],integer)') is null
     or to_regprocedure('public.calendar_record_sig_shape249(text)') is null then
    raise exception 'E255: E249 is missing (its RFC 9162 functions and the signature shape are reused here); nothing was changed';
  end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E255: E225 is missing (org_ledger_append225); nothing was changed'; end if;
  if to_regclass('public.mail_accounts') is null then raise exception 'E255: public.mail_accounts is missing; nothing was changed'; end if;
end $pre$;

-- PARITY baseline: the bodies this file leans on, before this file
create temp table if not exists e255_parity (fn text primary key, body256 text);
insert into e255_parity (fn, body256)
select f, encode(sha256(convert_to(pg_get_functiondef(to_regprocedure(f)), 'UTF8')), 'hex')
  from unnest(array['public.migration_ingest(text,jsonb)', 'public.migration_chain_verify(uuid)', 'public.migration_session_create(uuid,uuid,text,text,text,text,boolean)',
                    'public.movein_transition(uuid,public.movein_state,text,text,text,uuid)', 'public.movein_stage251(uuid)',
                    'public.movein_answers_set252(uuid,uuid,text,integer,date,date,text)', 'public.movein_stage_receipt253(uuid,uuid,bigint)']) f
 where to_regprocedure(f) is not null
on conflict (fn) do nothing;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE PURE RULES (no table read)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the work states of one mailbox (closed list)
create or replace function public.movein_mig_state_ok255(_s text) returns boolean
language sql immutable parallel safe set search_path = pg_catalog as $$
  select coalesce(_s in ('not_connected', 'copying', 'auth_failed', 'retry_required', 'gap_found', 'too_large_review', 'verified', 'cancelled'), false)
$$;
-- the pass of one copy: before the switch of the domain (prestage), the whole mailbox (full), after the switch (delta)
create or replace function public.movein_mig_pass_ok255(_p text) returns boolean
language sql immutable parallel safe set search_path = pg_catalog as $$ select coalesce(_p in ('prestage', 'full', 'delta'), false) $$;
-- which pass a copy is, from the state of its move (a copy after the switch of the domain is the delta pass)
create or replace function public.movein_mig_pass_for255(_state text) returns text
language sql immutable parallel safe set search_path = pg_catalog as $$
  select case when _state in ('CUTOVER_EXECUTED', 'POST_CUTOVER_VERIFIED', 'FINAL_50_INVOICED', 'FINAL_50_PAID', 'HANDOVER_COMPLETE') then 'delta'
              when _state in ('DATA_VERIFIED', 'CUTOVER_SCHEDULED', 'CUTOVER_READY') then 'full'
              else 'prestage' end
$$;
-- THE FOLDER VERDICT (the heart): every message the old server said it had must be accounted for: copied, already there, too large, or failed; nothing silent.
--   source   = what the old server said when the folder was opened (EXISTS of the read-only EXAMINE)
--   the rest = the item rows the walled garden wrote for that folder
create or replace function public.movein_mig_verdict255(_source bigint, _copied bigint, _dup bigint, _large bigint, _failed bigint, _chain_ok boolean, _large_told boolean)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select case
    when _source is null or _source < 0 then 'no_source_count'
    when coalesce(_copied, -1) < 0 or coalesce(_dup, -1) < 0 or coalesce(_large, -1) < 0 or coalesce(_failed, -1) < 0 then 'bad_counts'
    when _chain_ok is not true then 'chain_broken'
    when _failed > 0 then 'failed_items'
    when _copied + _dup + _large + _failed < _source then 'gap_missing'
    when _copied + _dup + _large + _failed > _source then 'gap_extra'
    when _large > 0 and _large_told is not true then 'too_large_review'
    else 'verified' end
$$;
-- the work state a verdict leads to
create or replace function public.movein_mig_state_of255(_verdict text) returns text
language sql immutable parallel safe set search_path = pg_catalog as $$
  select case _verdict when 'verified' then 'verified' when 'too_large_review' then 'too_large_review' when 'failed_items' then 'retry_required'
                       when 'gap_missing' then 'gap_found' when 'gap_extra' then 'gap_found' when 'chain_broken' then 'retry_required'
                       when 'no_source_count' then 'copying' else 'retry_required' end
$$;
-- the result of phase37's movein_mailboxes for a verdict (the enum that already exists)
create or replace function public.movein_mig_result_of255(_verdict text) returns text
language sql immutable parallel safe set search_path = pg_catalog as $$
  select case _verdict when 'verified' then 'VERIFIED' when 'too_large_review' then 'CUSTOMER_ACTION_REQUIRED' when 'failed_items' then 'RETRY_REQUIRED'
                       when 'gap_missing' then 'WARNING' when 'gap_extra' then 'WARNING' when 'chain_broken' then 'FAILED'
                       when 'no_source_count' then 'IN_PROGRESS' else 'RETRY_REQUIRED' end
$$;
-- the clock of a queue item: by when a person of the team must have looked (hours); a missing kind has no clock
create or replace function public.movein_mig_due255(_kind text) returns interval
language sql immutable parallel safe set search_path = pg_catalog as $$
  select case _kind when 'auth_failed' then interval '4 hours' when 'retry_required' then interval '8 hours' when 'gap_found' then interval '8 hours'
                    when 'copy_stuck' then interval '24 hours' when 'too_large_review' then interval '48 hours' when 'not_connected' then interval '48 hours'
                    else null end
$$;
-- an address enters the ledger only as SHA-256 of its lower, trimmed form
create or replace function public.movein_mig_addr256(_a text) returns text
language sql immutable parallel safe set search_path = public, extensions, pg_catalog as $$
  select encode(extensions.digest(lower(btrim(coalesce(_a, ''))), 'sha256'), 'hex')
$$;
-- the canonical text of one move line (the browser rebuilds it for the receipt)
create or replace function public.movein_mig_text255(_seq bigint, _deal uuid, _kind text, _ref256 text, _detail256 text, _at timestamptz)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select concat_ws(E'\n', 'anexo-movein-mig-v1', 'seq=' || _seq::text, 'deal=' || _deal::text, 'kind=' || _kind, 'ref=' || _ref256, 'detail=' || _detail256,
                   'at=' || to_char(_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'))
$$;
create or replace function public.movein_mig_head_text255(_size bigint, _root text, _last512 text)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select concat_ws(E'\n', 'anexo-movein-head-v1', 'mig', _size::text, _root, _last512)
$$;
create or replace function public.movein_mig_kind_ok255(_k text) returns boolean
language sql immutable parallel safe set search_path = pg_catalog as $$
  select coalesce(_k in ('mailbox.add', 'copy.link', 'folder.count', 'mailbox.verdict', 'staff.assign', 'large.told', 'refused'), false)
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE MOVE CHAIN (SHA-256 AND SHA-512, checked by the database when written)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.movein_mig_ledger255 (
  seq        bigint primary key check (seq >= 1),
  deal_id    uuid not null,
  kind       text not null check (public.movein_mig_kind_ok255(kind)),
  ref256     text not null check (ref256 ~ '^[0-9a-f]{64}$'),
  detail     jsonb not null default '{}'::jsonb,
  detail256  text not null check (detail256 ~ '^[0-9a-f]{64}$'),
  at         timestamptz not null,
  prev256    text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256       text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512    text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512       text not null check (h512 ~ '^[0-9a-f]{128}$'),
  constraint movein_mig_ledger255_no_address check (detail::text !~* '[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}')
);
create index if not exists movein_mig_ledger255_deal on public.movein_mig_ledger255 (deal_id, seq);
alter table public.movein_mig_ledger255 enable row level security;
alter table public.movein_mig_ledger255 force row level security;

create or replace function public.movein_mig_ledger_guard255() returns trigger
language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare l record; t text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E255: the move chain is never truncated' using errcode = 'P0E55'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E255: a move line is never changed or removed' using errcode = 'P0E55'; end if;
  if coalesce(current_setting('anexo.e255_door', true), '') <> 'mig' then raise exception 'E255: a move line is written only by movein_mig_append255' using errcode = 'P0E55'; end if;
  perform pg_advisory_xact_lock(hashtextextended('movein_mig_ledger255', 0));
  select e.seq, e.h256, e.h512 into l from public.movein_mig_ledger255 e order by e.seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E255: move line out of order' using errcode = 'P0E55'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then
    raise exception 'E255: move line does not follow the line before' using errcode = 'P0E55';
  end if;
  if new.detail256 is distinct from encode(extensions.digest(new.detail::text, 'sha256'), 'hex') then
    raise exception 'E255: the detail hash is not the hash of the detail' using errcode = 'P0E55';
  end if;
  t := public.movein_mig_text255(new.seq, new.deal_id, new.kind, new.ref256, new.detail256, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E255: move line hash is wrong (SHA-256 or SHA-512)' using errcode = 'P0E55';
  end if;
  return new;
end $$;
drop trigger if exists movein_mig_ledger_guard255 on public.movein_mig_ledger255;
create trigger movein_mig_ledger_guard255 before insert or update or delete on public.movein_mig_ledger255 for each row execute function public.movein_mig_ledger_guard255();
drop trigger if exists movein_mig_ledger_trunc255 on public.movein_mig_ledger255;
create trigger movein_mig_ledger_trunc255 before truncate on public.movein_mig_ledger255 for each statement execute function public.movein_mig_ledger_guard255();
alter table public.movein_mig_ledger255 enable always trigger movein_mig_ledger_guard255;
alter table public.movein_mig_ledger255 enable always trigger movein_mig_ledger_trunc255;

-- THE ONE WRITER of the move chain (inner; no role may call it from outside)
create or replace function public.movein_mig_append255(_deal uuid, _kind text, _ref256 text, _detail jsonb)
returns bigint language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare l record; s bigint; at timestamptz := date_trunc('milliseconds', clock_timestamp()); t text; p256 text; p512 text; d jsonb := coalesce(_detail, '{}'::jsonb); d256 text;
begin
  perform pg_advisory_xact_lock(hashtextextended('movein_mig_ledger255', 0));
  select e.seq, e.h256, e.h512 into l from public.movein_mig_ledger255 e order by e.seq desc limit 1;
  s := coalesce(l.seq, 0) + 1;
  p256 := coalesce(l.h256, repeat('0', 64));
  p512 := coalesce(l.h512, repeat('0', 128));
  d256 := encode(extensions.digest(d::text, 'sha256'), 'hex');
  t := public.movein_mig_text255(s, _deal, _kind, _ref256, d256, at);
  perform set_config('anexo.e255_door', 'mig', true);
  insert into public.movein_mig_ledger255 (seq, deal_id, kind, ref256, detail, detail256, at, prev256, h256, prev512, h512)
  values (s, _deal, _kind, _ref256, d, d256, at, p256,
          encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex'), p512, encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex'));
  perform set_config('anexo.e255_door', '', true);
  return s;
end $$;

create or replace function public.movein_mig_verify255(_upto bigint default null)
returns jsonb language plpgsql stable security definer set search_path = public, extensions, pg_temp as $$
declare r record; p256 text := repeat('0', 64); p512 text := repeat('0', 128); want bigint := 1; t text;
begin
  for r in select * from public.movein_mig_ledger255 e where _upto is null or e.seq <= _upto order by e.seq loop
    if r.seq <> want then return jsonb_build_object('ok', false, 'error', 'gap', 'at', r.seq); end if;
    if r.prev256 <> p256 or r.prev512 <> p512 then return jsonb_build_object('ok', false, 'error', 'link', 'at', r.seq); end if;
    if r.detail256 <> encode(extensions.digest(r.detail::text, 'sha256'), 'hex') then return jsonb_build_object('ok', false, 'error', 'detail', 'at', r.seq); end if;
    t := public.movein_mig_text255(r.seq, r.deal_id, r.kind, r.ref256, r.detail256, r.at);
    if r.h256 <> encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'at', r.seq); end if;
    if r.h512 <> encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'at', r.seq); end if;
    p256 := r.h256; p512 := r.h512; want := want + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', want - 1, 'head256', p256, 'head512', p512);
end $$;

-- a watcher fault is kept here (append-only); a copy of the walled garden is NEVER blocked by the move
create table if not exists public.movein_mig_gaps255 (
  id        bigint generated always as identity primary key,
  ref       text not null,
  code      text not null,
  at        timestamptz not null default now()
);
alter table public.movein_mig_gaps255 enable row level security;
alter table public.movein_mig_gaps255 force row level security;
create or replace function public.movein_mig_frozen255() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E255: % is never truncated', tg_table_name using errcode = 'P0E55'; end if;
  raise exception 'E255: a row of % is never changed or removed', tg_table_name using errcode = 'P0E55';
end $$;
drop trigger if exists movein_mig_gaps_guard255 on public.movein_mig_gaps255;
create trigger movein_mig_gaps_guard255 before update or delete on public.movein_mig_gaps255 for each row execute function public.movein_mig_frozen255();
drop trigger if exists movein_mig_gaps_trunc255 on public.movein_mig_gaps255;
create trigger movein_mig_gaps_trunc255 before truncate on public.movein_mig_gaps255 for each statement execute function public.movein_mig_frozen255();
alter table public.movein_mig_gaps255 enable always trigger movein_mig_gaps_guard255;
alter table public.movein_mig_gaps255 enable always trigger movein_mig_gaps_trunc255;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE WORK TABLES: a copy tied to its move, the source count per folder, one work row per mailbox
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.movein_mig_links255 (
  session_id   uuid primary key references public.mig_sessions(id),
  mailbox_row  uuid not null references public.movein_mailboxes(id),
  deal_id      uuid not null references public.movein_deals(id),
  pass         text not null check (public.movein_mig_pass_ok255(pass)),
  linked_at    timestamptz not null default now()
);
create index if not exists movein_mig_links255_row on public.movein_mig_links255 (mailbox_row, linked_at desc);
alter table public.movein_mig_links255 enable row level security;
alter table public.movein_mig_links255 force row level security;

create table if not exists public.movein_mig_folders255 (
  session_id    uuid not null references public.mig_sessions(id),
  folder        text not null check (char_length(folder) between 1 and 512),
  uidvalidity   bigint not null check (uidvalidity >= 0),
  source_exists bigint not null check (source_exists between 0 and 10000000),
  reported_at   timestamptz not null default now(),
  primary key (session_id, folder, uidvalidity)
);
alter table public.movein_mig_folders255 enable row level security;
alter table public.movein_mig_folders255 force row level security;

create table if not exists public.movein_mig_tasks255 (
  mailbox_row      uuid primary key references public.movein_mailboxes(id),
  deal_id          uuid not null references public.movein_deals(id),
  state            text not null default 'not_connected' check (public.movein_mig_state_ok255(state)),
  pass             text check (pass is null or public.movein_mig_pass_ok255(pass)),
  verdict          text,
  assignee256      text check (assignee256 is null or assignee256 ~ '^[0-9a-f]{64}$'),
  attempts         integer not null default 0 check (attempts between 0 and 1000),
  large_told_at    timestamptz,
  since            timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);
create index if not exists movein_mig_tasks255_deal on public.movein_mig_tasks255 (deal_id);
alter table public.movein_mig_tasks255 enable row level security;
alter table public.movein_mig_tasks255 force row level security;

-- links and folder counts: append-only, written only by their doors
create or replace function public.movein_mig_append_only255() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E255: % is never truncated', tg_table_name using errcode = 'P0E55'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E255: a row of % is never changed or removed', tg_table_name using errcode = 'P0E55'; end if;
  if coalesce(current_setting('anexo.e255_door', true), '') <> 'work' then raise exception 'E255: % is written only by its door', tg_table_name using errcode = 'P0E55'; end if;
  return new;
end $$;
-- the work row: written only by the doors (any role, any path otherwise is refused)
create or replace function public.movein_mig_tasks_guard255() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E255: the work rows are never truncated' using errcode = 'P0E55'; end if;
  if tg_op = 'DELETE' then raise exception 'E255: a work row is never removed (a cancelled mailbox stays as cancelled)' using errcode = 'P0E55'; end if;
  if coalesce(current_setting('anexo.e255_door', true), '') <> 'work' then raise exception 'E255: a work row is written only by the E255 doors' using errcode = 'P0E55'; end if;
  if tg_op = 'UPDATE' and (new.mailbox_row is distinct from old.mailbox_row or new.deal_id is distinct from old.deal_id) then
    raise exception 'E255: the mailbox and the move of a work row never change' using errcode = 'P0E55';
  end if;
  if tg_op = 'UPDATE' and new.attempts < old.attempts then raise exception 'E255: attempts never go back' using errcode = 'P0E55'; end if;
  new.updated_at := now();
  if tg_op = 'UPDATE' and new.state is distinct from old.state then new.since := now(); end if;
  return new;
end $$;
do $walls$
declare t text;
begin
  foreach t in array array['movein_mig_links255', 'movein_mig_folders255'] loop
    execute format('drop trigger if exists %I on public.%I', t || '_guard', t);
    execute format('create trigger %I before insert or update or delete on public.%I for each row execute function public.movein_mig_append_only255()', t || '_guard', t);
    execute format('drop trigger if exists %I on public.%I', t || '_trunc', t);
    execute format('create trigger %I before truncate on public.%I for each statement execute function public.movein_mig_append_only255()', t || '_trunc', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_guard');
    execute format('alter table public.%I enable always trigger %I', t, t || '_trunc');
  end loop;
end $walls$;
drop trigger if exists movein_mig_tasks255_guard on public.movein_mig_tasks255;
create trigger movein_mig_tasks255_guard before insert or update or delete on public.movein_mig_tasks255 for each row execute function public.movein_mig_tasks_guard255();
drop trigger if exists movein_mig_tasks255_trunc on public.movein_mig_tasks255;
create trigger movein_mig_tasks255_trunc before truncate on public.movein_mig_tasks255 for each statement execute function public.movein_mig_tasks_guard255();
alter table public.movein_mig_tasks255 enable always trigger movein_mig_tasks255_guard;
alter table public.movein_mig_tasks255 enable always trigger movein_mig_tasks255_trunc;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE DOORS (service role only; refusals answered as data; the owner of a deal re-checked in the database; a foreign deal answers like a missing one)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- a paid move that is still open (not closed, not cancelled)
create or replace function public.movein_mig_open_paid255(_deal uuid)
returns boolean language sql stable security definer set search_path = public, pg_temp as $$
  select exists (select 1 from public.movein_deals d where d.id = _deal and (coalesce(d.paid_in_full, false) or d.deposit_paid_at is not null)
                  and d.state::text not in ('CLOSED', 'CANCELLED'))
$$;

-- (a) the customer lists one of his mailboxes for the move (his own mailbox of his own organisation, never more than the band was paid for)
create or replace function public.movein_mig_mailbox_add255(_deal uuid, _user uuid, _address text, _provider text default null)
returns jsonb language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare d public.movein_deals; a text := lower(btrim(coalesce(_address, ''))); o uuid; n integer; cap integer; mb uuid;
begin
  select * into d from public.movein_deals x where x.id = _deal and (x.user_id = _user or x.owner_id = _user) for update;
  if d.id is null or _user is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if not public.movein_mig_open_paid255(_deal) then return jsonb_build_object('ok', false, 'error', 'move_not_paid_or_closed'); end if;
  if a !~ '^[a-z0-9._%+-]{1,64}@[a-z0-9.-]{1,190}\.[a-z]{2,24}$' then return jsonb_build_object('ok', false, 'error', 'bad_address'); end if;
  if _provider is not null and (to_regprocedure('public.movein_provider_ok252(text)') is null or not public.movein_provider_ok252(_provider)) then
    return jsonb_build_object('ok', false, 'error', 'bad_provider');
  end if;
  select m.org_id into o from public.mail_accounts m where lower(m.address) = a limit 1;
  if o is null then return jsonb_build_object('ok', false, 'error', 'mailbox_not_in_anexomail'); end if;
  if not public._mig_can_use_mailbox(_user, o, a) then return jsonb_build_object('ok', false, 'error', 'not_your_mailbox'); end if;
  if exists (select 1 from public.movein_mailboxes x where x.deal_id = _deal and lower(x.address) = a) then
    return jsonb_build_object('ok', true, 'unchanged', true, 'mailbox_row', (select x.id from public.movein_mailboxes x where x.deal_id = _deal and lower(x.address) = a));
  end if;
  cap := public.movein_band_max252(d.band);
  select count(*) into n from public.movein_mailboxes x where x.deal_id = _deal;
  if cap is null then return jsonb_build_object('ok', false, 'error', 'unknown_band'); end if;
  if n >= cap then return jsonb_build_object('ok', false, 'error', 'band_full', 'cap', cap); end if;
  insert into public.movein_mailboxes (deal_id, address, destination, source_provider, result)
  values (_deal, a, a, _provider, 'PENDING') returning id into mb;
  perform set_config('anexo.e255_door', 'work', true);
  insert into public.movein_mig_tasks255 (mailbox_row, deal_id, state) values (mb, _deal, 'not_connected');
  perform set_config('anexo.e255_door', '', true);
  perform public.movein_mig_append255(_deal, 'mailbox.add', public.movein_mig_addr256(a), jsonb_build_object('ordinal', n + 1, 'cap', cap, 'provider', coalesce(_provider, '-')));
  return jsonb_build_object('ok', true, 'mailbox_row', mb, 'ordinal', n + 1, 'cap', cap);
end $$;

-- (b) tie one copy of the walled garden to its move (inner + service; the watcher calls it)
create or replace function public.movein_mig_link255(_session uuid)
returns jsonb language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare s public.mig_sessions; r record; p text;
begin
  select * into s from public.mig_sessions x where x.id = _session;
  if s.id is null then return jsonb_build_object('ok', false, 'error', 'no_session'); end if;
  if exists (select 1 from public.movein_mig_links255 l where l.session_id = _session) then return jsonb_build_object('ok', true, 'unchanged', true); end if;
  -- the listed mailbox of an open paid move, of the SAME organisation as the copy (a copy of another organisation is never tied)
  select mm.id as row_id, d.id as deal_id, d.state::text as st into r
    from public.movein_mailboxes mm join public.movein_deals d on d.id = mm.deal_id
   where lower(mm.address) = s.mailbox and public.movein_mig_open_paid255(d.id)
     and exists (select 1 from public.mail_accounts a where a.org_id = s.org_id and lower(a.address) = s.mailbox)
   order by d.created_at desc limit 1;
  if r.row_id is null then return jsonb_build_object('ok', true, 'not_a_move', true); end if;
  p := public.movein_mig_pass_for255(r.st);
  perform set_config('anexo.e255_door', 'work', true);
  insert into public.movein_mig_links255 (session_id, mailbox_row, deal_id, pass) values (_session, r.row_id, r.deal_id, p);
  insert into public.movein_mig_tasks255 (mailbox_row, deal_id, state, pass) values (r.row_id, r.deal_id, 'copying', p)
  on conflict (mailbox_row) do update set state = case when public.movein_mig_tasks255.state = 'cancelled' then 'cancelled' else 'copying' end,
                                         pass = excluded.pass, attempts = public.movein_mig_tasks255.attempts + 1;
  perform set_config('anexo.e255_door', '', true);
  perform public.movein_mig_append255(r.deal_id, 'copy.link', public.movein_mig_addr256(s.mailbox), jsonb_build_object('session', _session, 'pass', p));
  return jsonb_build_object('ok', true, 'deal_id', r.deal_id, 'pass', p);
end $$;

-- the watcher: a copy of a listed mailbox is tied to its move by itself; it NEVER blocks the copy (a fault is a gap row)
create or replace function public.movein_mig_watch255() returns trigger
language plpgsql security definer set search_path = public, extensions, pg_temp as $$
begin
  if coalesce(current_setting('anexo.movein_mig', true), '') = 'off' then return new; end if;
  begin
    perform public.movein_mig_link255(new.id);
  exception when others then
    begin insert into public.movein_mig_gaps255 (ref, code) values (new.id::text, left(sqlstate || ' ' || sqlerrm, 300)); exception when others then null; end;
  end;
  return new;
end $$;
drop trigger if exists movein_mig_watch255 on public.mig_sessions;
create trigger movein_mig_watch255 after insert on public.mig_sessions for each row execute function public.movein_mig_watch255();
alter table public.mig_sessions enable always trigger movein_mig_watch255;

-- (c) the worker reports how many messages the old server said a folder had when it was opened read-only (once per folder and UIDVALIDITY of a copy)
create or replace function public.movein_mig_folder_report255(_session uuid, _folder text, _uidvalidity bigint, _exists bigint)
returns jsonb language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare l public.movein_mig_links255; old bigint;
begin
  select * into l from public.movein_mig_links255 x where x.session_id = _session;
  if l.session_id is null then return jsonb_build_object('ok', false, 'error', 'not_a_move'); end if;
  if _folder is null or char_length(_folder) not between 1 and 512 or _uidvalidity is null or _uidvalidity < 0 or _exists is null or _exists not between 0 and 10000000 then
    return jsonb_build_object('ok', false, 'error', 'bad_input');
  end if;
  select f.source_exists into old from public.movein_mig_folders255 f where f.session_id = _session and f.folder = _folder and f.uidvalidity = _uidvalidity;
  if old is not null then
    if old = _exists then return jsonb_build_object('ok', true, 'unchanged', true); end if;
    return jsonb_build_object('ok', false, 'error', 'count_already_reported', 'kept', old);
  end if;
  perform set_config('anexo.e255_door', 'work', true);
  insert into public.movein_mig_folders255 (session_id, folder, uidvalidity, source_exists) values (_session, _folder, _uidvalidity, _exists);
  perform set_config('anexo.e255_door', '', true);
  perform public.movein_mig_append255(l.deal_id, 'folder.count', encode(extensions.digest(_session::text || '/' || _folder || '/' || _uidvalidity::text, 'sha256'), 'hex'),
                                      jsonb_build_object('session', _session, 'uidvalidity', _uidvalidity, 'source', _exists));
  return jsonb_build_object('ok', true);
end $$;

-- the per-folder counts of one copy, computed by the DATABASE from the item rows of the walled garden (never a number the worker claims)
create or replace function public.movein_mig_folder_counts255(_session uuid)
returns table (folder text, uidvalidity bigint, source bigint, copied bigint, dup bigint, large bigint, failed bigint)
language sql stable security definer set search_path = public, pg_temp as $$
  with f as (select x.folder, x.uidvalidity, x.source_exists from public.movein_mig_folders255 x where x.session_id = _session),
       i as (select it.folder, it.uidvalidity,
                    count(*) filter (where it.outcome = 'copied') c, count(*) filter (where it.outcome = 'duplicate') d,
                    count(*) filter (where it.outcome = 'too_large') l, count(*) filter (where it.outcome = 'failed') x
               from public.mig_items it where it.session_id = _session group by it.folder, it.uidvalidity)
  select coalesce(f.folder, i.folder), coalesce(f.uidvalidity, i.uidvalidity), f.source_exists,
         coalesce(i.c, 0), coalesce(i.d, 0), coalesce(i.l, 0), coalesce(i.x, 0)
    from f full join i on i.folder = f.folder and i.uidvalidity = f.uidvalidity
$$;

-- (d) the engine refreshes a move: for every listed mailbox the newest finished copy is judged folder by folder; phase37's movein_mailboxes gets the real counts
create or replace function public.movein_mig_refresh255(_deal uuid)
returns jsonb language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare mb record; s public.mig_sessions; t public.movein_mig_tasks255; fc record; src bigint; cop bigint; dup bigint; lrg bigint; fl bigint; folders integer;
        worst text; v text; chain_ok boolean; cv jsonb; newstate text; n integer := 0; changed integer := 0; dist jsonb := '{}'::jsonb; rank_of jsonb := jsonb_build_object(
          'verified', 0, 'too_large_review', 1, 'gap_extra', 2, 'gap_missing', 3, 'failed_items', 4, 'no_source_count', 5, 'chain_broken', 6, 'bad_counts', 7);
begin
  if not exists (select 1 from public.movein_deals d where d.id = _deal) then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  perform pg_advisory_xact_lock(hashtextextended('movein_mig_refresh255:' || _deal::text, 0));
  for mb in select m.id, m.address from public.movein_mailboxes m where m.deal_id = _deal order by m.address loop
    n := n + 1;
    select * into t from public.movein_mig_tasks255 x where x.mailbox_row = mb.id;
    if t.mailbox_row is null then
      perform set_config('anexo.e255_door', 'work', true);
      insert into public.movein_mig_tasks255 (mailbox_row, deal_id, state) values (mb.id, _deal, 'not_connected') returning * into t;
      perform set_config('anexo.e255_door', '', true);
    end if;
    if t.state = 'cancelled' then continue; end if;
    -- the newest copy of this mailbox tied to this move
    select ss.* into s from public.movein_mig_links255 l join public.mig_sessions ss on ss.id = l.session_id
     where l.mailbox_row = mb.id order by l.linked_at desc limit 1;
    if s.id is null then newstate := 'not_connected'; v := null;
    elsif s.status in ('created', 'verified', 'running') then newstate := 'copying'; v := null;
    elsif s.status = 'failed' and coalesce(s.last_error, '') ~* '(auth|login|password|credential)' then newstate := 'auth_failed'; v := null;
    elsif s.status in ('failed', 'cancelled') then newstate := 'retry_required'; v := null;
    else
      -- completed: judge every folder; the mailbox verdict is the worst folder verdict
      cv := public.migration_chain_verify(s.id);
      chain_ok := coalesce((cv ->> 'ok')::boolean, false) and coalesce((cv ->> 'sealed')::boolean, false);
      src := 0; cop := 0; dup := 0; lrg := 0; fl := 0; folders := 0; worst := 'verified';
      for fc in select * from public.movein_mig_folder_counts255(s.id) loop
        folders := folders + 1;
        v := public.movein_mig_verdict255(fc.source, fc.copied, fc.dup, fc.large, fc.failed, chain_ok, t.large_told_at is not null);
        if (rank_of ->> v)::int > (rank_of ->> worst)::int then worst := v; end if;
        src := src + coalesce(fc.source, 0); cop := cop + fc.copied; dup := dup + fc.dup; lrg := lrg + fc.large; fl := fl + fc.failed;
      end loop;
      if folders = 0 then worst := 'no_source_count'; end if;
      -- REVIEW FIX: a folder the copy planned (E35 folders_total) but never counted would be invisible; fewer counted folders than planned is never verified
      if (select count(*) from public.movein_mig_folders255 f where f.session_id = s.id) < coalesce(s.folders_total, 0) then
        if (rank_of ->> 'no_source_count')::int > (rank_of ->> worst)::int then worst := 'no_source_count'; end if;
      end if;
      if not chain_ok then worst := 'chain_broken'; end if;
      v := worst;
      newstate := public.movein_mig_state_of255(v);
      update public.movein_mailboxes m
         set messages_source = least(src, 2147483647)::int,
             messages_copied = least(cop + dup, src, 2147483647)::int,
             messages_verified = case when v = 'verified' then least(cop + dup, src, 2147483647)::int else 0 end,
             folders_found = folders,
             exceptions = (fl + lrg)::int,
             result = public.movein_mig_result_of255(v)::public.movein_result,
             verified_at = case when v = 'verified' then coalesce(m.verified_at, now()) else null end,
             last_checked_at = now(), updated_at = now()
       where m.id = mb.id;
    end if;
    dist := jsonb_set(dist, array[newstate], to_jsonb(coalesce((dist ->> newstate)::int, 0) + 1));
    if newstate is distinct from t.state or v is distinct from t.verdict then
      changed := changed + 1;
      perform set_config('anexo.e255_door', 'work', true);
      update public.movein_mig_tasks255 x set state = newstate, verdict = v where x.mailbox_row = mb.id;
      perform set_config('anexo.e255_door', '', true);
      perform public.movein_mig_append255(_deal, 'mailbox.verdict', public.movein_mig_addr256(mb.address),
        jsonb_build_object('state', newstate, 'verdict', coalesce(v, '-'), 'session', s.id, 'source', src, 'copied', cop, 'dup', dup, 'large', lrg, 'failed', fl,
                           'seal', coalesce(s.seal_hash, '-')));
    end if;
  end loop;
  return jsonb_build_object('ok', true, 'mailboxes', n, 'changed', changed, 'states', dist, 'ready', public.movein_mig_ready255(_deal));
end $$;

-- (e) the team takes a mailbox: only the SHA-256 of the staff identity is kept (the Hub keeps who that is)
create or replace function public.movein_mig_assign255(_deal uuid, _mailbox_row uuid, _staff256 text, _reason text)
returns jsonb language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare t public.movein_mig_tasks255;
begin
  if _staff256 is null or _staff256 !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'error', 'bad_staff_ref'); end if;
  if _reason is null or char_length(btrim(_reason)) not between 10 and 300 or _reason ~* '[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}' then
    return jsonb_build_object('ok', false, 'error', 'reason_10_to_300_characters_no_address');
  end if;
  select * into t from public.movein_mig_tasks255 x where x.mailbox_row = _mailbox_row and x.deal_id = _deal for update;
  if t.mailbox_row is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if t.assignee256 = _staff256 then return jsonb_build_object('ok', true, 'unchanged', true); end if;
  perform set_config('anexo.e255_door', 'work', true);
  update public.movein_mig_tasks255 x set assignee256 = _staff256 where x.mailbox_row = _mailbox_row;
  perform set_config('anexo.e255_door', '', true);
  perform public.movein_mig_append255(_deal, 'staff.assign', _staff256, jsonb_build_object('mailbox_row', _mailbox_row, 'reason', btrim(_reason)));
  return jsonb_build_object('ok', true);
end $$;

-- (f) the customer confirms he was told which messages were too large to move (the list comes from the walled garden; nothing is hidden)
create or replace function public.movein_mig_large_told255(_deal uuid, _user uuid, _mailbox_row uuid)
returns jsonb language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare t public.movein_mig_tasks255; addr text;
begin
  if not exists (select 1 from public.movein_deals d where d.id = _deal and (d.user_id = _user or d.owner_id = _user)) then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  select * into t from public.movein_mig_tasks255 x where x.mailbox_row = _mailbox_row and x.deal_id = _deal for update;
  if t.mailbox_row is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if t.state <> 'too_large_review' then return jsonb_build_object('ok', false, 'error', 'nothing_to_confirm'); end if;
  select m.address into addr from public.movein_mailboxes m where m.id = _mailbox_row;
  perform set_config('anexo.e255_door', 'work', true);
  update public.movein_mig_tasks255 x set large_told_at = now() where x.mailbox_row = _mailbox_row;
  perform set_config('anexo.e255_door', '', true);
  perform public.movein_mig_append255(_deal, 'large.told', public.movein_mig_addr256(addr), jsonb_build_object('mailbox_row', _mailbox_row));
  return public.movein_mig_refresh255(_deal);
end $$;

-- (g) is the data of the move really verified: at least one listed mailbox, at least as many as the move counts, and every one VERIFIED
create or replace function public.movein_mig_ready255(_deal uuid)
returns boolean language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select count(*) >= 1 and count(*) >= greatest(coalesce(max(d.mailbox_count), 1), 1) and bool_and(m.result::text = 'VERIFIED')
                     from public.movein_mailboxes m join public.movein_deals d on d.id = m.deal_id where m.deal_id = _deal), false)
$$;

-- (h) THE STAFF WORK QUEUE: case number, mailbox ordinal, state, clock; never a company, never an address
create or replace function public.movein_mig_queue255()
returns table (case_ref text, mailbox_no integer, state text, pass text, since timestamptz, due_at timestamptz, overdue boolean, assigned boolean)
language sql stable security definer set search_path = public, pg_temp as $$
  with q as (
    select d.reference, row_number() over (partition by t.deal_id order by m.address)::int as no,
           case when t.state = 'copying' and exists (select 1 from public.movein_mig_links255 l join public.mig_sessions s on s.id = l.session_id
                                                      where l.mailbox_row = t.mailbox_row and s.status = 'running' and s.heartbeat_at < now() - interval '3 hours')
                then 'copy_stuck' else t.state end as kind,
           t.pass, t.since, t.assignee256
      from public.movein_mig_tasks255 t join public.movein_mailboxes m on m.id = t.mailbox_row join public.movein_deals d on d.id = t.deal_id
     where d.state::text not in ('CLOSED', 'CANCELLED') and t.state not in ('verified', 'cancelled'))
  select q.reference, q.no, q.kind, q.pass, q.since, q.since + public.movein_mig_due255(q.kind),
         coalesce(now() > q.since + public.movein_mig_due255(q.kind), false), q.assignee256 is not null
    from q where public.movein_mig_due255(q.kind) is not null
   order by q.since + public.movein_mig_due255(q.kind)
$$;

-- (i) the customer's board of his own move (his own addresses are his; the same answer for a missing and a foreign deal)
create or replace function public.movein_mig_board255(_deal uuid, _user uuid)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  if _user is null or not exists (select 1 from public.movein_deals d where d.id = _deal and (d.user_id = _user or d.owner_id = _user)) then
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  return jsonb_build_object('ok', true, 'ready', public.movein_mig_ready255(_deal),
    'cap', (select public.movein_band_max252(d.band) from public.movein_deals d where d.id = _deal),
    'mailboxes', coalesce((select jsonb_agg(jsonb_build_object('mailbox_row', m.id, 'address', m.address, 'state', coalesce(t.state, 'not_connected'), 'pass', t.pass,
                              'source', m.messages_source, 'present', m.messages_copied, 'verified', m.messages_verified, 'folders', m.folders_found,
                              'result', m.result::text, 'large_told', t.large_told_at is not null) order by m.address)
                            from public.movein_mailboxes m left join public.movein_mig_tasks255 t on t.mailbox_row = m.id where m.deal_id = _deal), '[]'::jsonb));
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. THE DATA-VERIFIED WALL: a move can never become DATA_VERIFIED unless every listed mailbox is verified by the counts above (closes the empty-list loophole of phase37)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_mig_verified_wall255() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  -- REVIEW FIX: not only DATA_VERIFIED: no state from data-verified onward may be reached from an earlier state without the verified list
  if new.state::text in ('DATA_VERIFIED', 'CUTOVER_SCHEDULED', 'CUTOVER_READY', 'CUTOVER_EXECUTED', 'POST_CUTOVER_VERIFIED')
     and old.state::text not in ('DATA_VERIFIED', 'CUTOVER_SCHEDULED', 'CUTOVER_READY', 'CUTOVER_EXECUTED', 'POST_CUTOVER_VERIFIED', 'FINAL_50_INVOICED', 'FINAL_50_PAID',
                                 'HANDOVER_COMPLETE', 'CLOSED')
     and not public.movein_mig_ready255(new.id) then
    raise exception 'E255: this move can not be called data verified: every listed mailbox must be verified by its counts (an empty list is never verified)'
      using errcode = 'P0E5V';
  end if;
  return new;
end $$;
drop trigger if exists movein_mig_verified_wall255 on public.movein_deals;
create trigger movein_mig_verified_wall255 before update of state on public.movein_deals for each row execute function public.movein_mig_verified_wall255();
alter table public.movein_deals enable always trigger movein_mig_verified_wall255;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE SIGNED HEADS of the move chain (append-only, heads only grow, size / root / SHA-512 recomputed by the database, BOTH signatures in shape) and the receipt
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.movein_mig_heads255 (
  tree_size  bigint primary key check (tree_size >= 1),
  root       text not null check (root ~ '^[0-9a-f]{64}$'),
  last512    text not null check (last512 ~ '^[0-9a-f]{128}$'),
  sig        text not null,
  kept_at    timestamptz not null default now()
);
alter table public.movein_mig_heads255 enable row level security;
alter table public.movein_mig_heads255 force row level security;
create or replace function public.movein_mig_heads_guard255() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E255: the signed heads are never truncated' using errcode = 'P0E55'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E255: a signed head is never changed or removed' using errcode = 'P0E55'; end if;
  if coalesce(current_setting('anexo.e255_door', true), '') <> 'head' then raise exception 'E255: a head is kept only by movein_mig_head_store255' using errcode = 'P0E55'; end if;
  if not public.calendar_record_sig_shape249(new.sig) then raise exception 'E255: a head needs BOTH signatures in shape' using errcode = 'P0E55'; end if;
  return new;
end $$;
drop trigger if exists movein_mig_heads_guard255 on public.movein_mig_heads255;
create trigger movein_mig_heads_guard255 before insert or update or delete on public.movein_mig_heads255 for each row execute function public.movein_mig_heads_guard255();
drop trigger if exists movein_mig_heads_trunc255 on public.movein_mig_heads255;
create trigger movein_mig_heads_trunc255 before truncate on public.movein_mig_heads255 for each statement execute function public.movein_mig_heads_guard255();
alter table public.movein_mig_heads255 enable always trigger movein_mig_heads_guard255;
alter table public.movein_mig_heads255 enable always trigger movein_mig_heads_trunc255;

create or replace function public.movein_mig_leaves255(_size bigint default null) returns text[]
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(array_agg(e.h256 order by e.seq), '{}') from public.movein_mig_ledger255 e where _size is null or e.seq <= _size
$$;
create or replace function public.movein_mig_top255(_size bigint default null)
returns table (tree_size bigint, root text, last512 text) language plpgsql stable security definer set search_path = public, pg_temp as $$
declare lv text[]; n bigint;
begin
  lv := public.movein_mig_leaves255(_size);
  n := coalesce(array_length(lv, 1), 0);
  if n = 0 then return; end if;
  return query select n, public.calendar_record_mth249(lv), (select e.h512 from public.movein_mig_ledger255 e where e.seq = n);
end $$;
create or replace function public.movein_mig_head_now255()
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare t record; h public.movein_mig_heads255;
begin
  select * into t from public.movein_mig_top255(null);
  if t.tree_size is null then return jsonb_build_object('ok', true, 'empty', true); end if;
  select * into h from public.movein_mig_heads255 x where x.tree_size = t.tree_size;
  return jsonb_build_object('ok', true, 'tree_size', t.tree_size, 'root', t.root, 'last512', t.last512,
                            'text', public.movein_mig_head_text255(t.tree_size, t.root, t.last512), 'nonce', left(t.root, 32), 'sig', h.sig);
end $$;
create or replace function public.movein_mig_head_store255(_size bigint, _root text, _last512 text, _sig text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare t record; top bigint;
begin
  if _sig is null or not public.calendar_record_sig_shape249(_sig) then return jsonb_build_object('ok', false, 'error', 'bad_signature_shape'); end if;
  select * into t from public.movein_mig_top255(_size);
  if t.tree_size is null or t.tree_size <> _size then return jsonb_build_object('ok', false, 'error', 'size_not_real'); end if;
  if t.root <> _root then return jsonb_build_object('ok', false, 'error', 'root_differs'); end if;
  if t.last512 <> _last512 then return jsonb_build_object('ok', false, 'error', 'sha512_differs'); end if;
  if exists (select 1 from public.movein_mig_heads255 h where h.tree_size = _size) then return jsonb_build_object('ok', true, 'unchanged', true); end if;
  select max(h.tree_size) into top from public.movein_mig_heads255 h;
  if top is not null and _size < top then return jsonb_build_object('ok', false, 'error', 'head_goes_back'); end if;
  perform set_config('anexo.e255_door', 'head', true);
  insert into public.movein_mig_heads255 (tree_size, root, last512, sig) values (_size, _root, _last512, _sig);
  perform set_config('anexo.e255_door', '', true);
  return jsonb_build_object('ok', true);
end $$;
-- the receipt of one move line: the line, its RFC 9162 inclusion proof at the newest SIGNED size, the signed head (owner only)
create or replace function public.movein_mig_receipt255(_deal uuid, _user uuid, _seq bigint)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare e public.movein_mig_ledger255; h public.movein_mig_heads255; lv text[];
begin
  if _user is null or not exists (select 1 from public.movein_deals d where d.id = _deal and (d.user_id = _user or d.owner_id = _user)) then
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  select * into e from public.movein_mig_ledger255 x where x.seq = _seq and x.deal_id = _deal;
  if e.seq is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  select * into h from public.movein_mig_heads255 x where x.tree_size >= _seq order by x.tree_size desc limit 1;
  if h.tree_size is null then return jsonb_build_object('ok', false, 'error', 'not_signed_yet'); end if;
  lv := public.movein_mig_leaves255(h.tree_size);
  return jsonb_build_object('ok', true, 'line', jsonb_build_object('seq', e.seq, 'kind', e.kind, 'ref256', e.ref256, 'detail', e.detail, 'detail256', e.detail256,
                              'at', e.at, 'prev256', e.prev256, 'h256', e.h256, 'prev512', e.prev512, 'h512', e.h512),
                            'text', public.movein_mig_text255(e.seq, e.deal_id, e.kind, e.ref256, e.detail256, e.at),
                            'leaf', e.h256, 'index', e.seq - 1, 'tree_size', h.tree_size, 'root', h.root, 'path', to_jsonb(public.calendar_record_path249(lv, (e.seq - 1)::int)),
                            'head', jsonb_build_object('text', public.movein_mig_head_text255(h.tree_size, h.root, h.last512), 'sig', h.sig));
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. CENSUS, DRIFT CENSUS, SELF-AUDIT (numbers only; the drift census must be EMPTY)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_mig_counts255()
returns table (item text, n bigint) language sql stable security definer set search_path = public, pg_temp as $$
  select 'listed mailboxes', count(*) from public.movein_mig_tasks255
  union all select 'copies tied to a move', count(*) from public.movein_mig_links255
  union all select 'folders counted', count(*) from public.movein_mig_folders255
  union all select 'mailboxes verified', count(*) from public.movein_mig_tasks255 t where t.state = 'verified'
  union all select 'queue items', count(*) from public.movein_mig_queue255()
  union all select 'queue items overdue', count(*) from public.movein_mig_queue255() q where q.overdue
  union all select 'move lines', count(*) from public.movein_mig_ledger255
  union all select 'signed heads', count(*) from public.movein_mig_heads255
  union all select 'watcher gaps', count(*) from public.movein_mig_gaps255
$$;

create or replace function public.movein_mig_drift255()
returns table (kind text, ref text, detail text) language sql stable security definer set search_path = public, pg_temp as $$
  -- a mailbox row of a move without its work row
  select 'mailbox_without_work_row', m.id::text, m.deal_id::text from public.movein_mailboxes m
   where not exists (select 1 from public.movein_mig_tasks255 t where t.mailbox_row = m.id)
     and exists (select 1 from public.movein_mig_tasks255 t2 where t2.deal_id = m.deal_id)
  union all
  -- a move that says DATA_VERIFIED or later while its list is not verified (it was moved before this file, or a wall was switched off)
  select 'verified_without_proof', d.id::text, d.state::text from public.movein_deals d
   where d.state::text in ('DATA_VERIFIED', 'CUTOVER_SCHEDULED', 'CUTOVER_READY', 'CUTOVER_EXECUTED', 'POST_CUTOVER_VERIFIED')
     and (coalesce(d.paid_in_full, false) or d.deposit_paid_at is not null) and not public.movein_mig_ready255(d.id)
  union all
  -- a VERIFIED mailbox whose counts do not add up
  select 'verified_counts_differ', m.id::text, m.messages_verified::text || '/' || m.messages_source::text from public.movein_mailboxes m
   join public.movein_mig_tasks255 t on t.mailbox_row = m.id where m.result::text = 'VERIFIED' and (m.messages_verified <> m.messages_copied or m.messages_copied <> m.messages_source)
       and t.large_told_at is null
  union all
  -- a copy tied to a move of ANOTHER organisation (never allowed)
  select 'link_other_org', l.session_id::text, l.deal_id::text from public.movein_mig_links255 l join public.mig_sessions s on s.id = l.session_id
   where not exists (select 1 from public.mail_accounts a where a.org_id = s.org_id and lower(a.address) = s.mailbox)
  union all
  select 'kept_head', h.tree_size::text, 'root or SHA-512 differs' from public.movein_mig_heads255 h
   where not exists (select 1 from public.movein_mig_top255(h.tree_size) t where t.root = h.root and t.last512 = h.last512)
  union all
  select 'move_chain', '-', (public.movein_mig_verify255(null)) ->> 'error' where not ((public.movein_mig_verify255(null)) ->> 'ok')::boolean
$$;

create or replace function public.movein_mig_audit255()
returns table (item text, ok boolean) language sql stable security definer set search_path = public, pg_temp as $$
  select 'verdict rule', public.movein_mig_verdict255(10, 8, 1, 1, 0, true, true) = 'verified' and public.movein_mig_verdict255(10, 8, 1, 0, 0, true, false) = 'gap_missing'
                         and public.movein_mig_verdict255(10, 8, 1, 1, 0, true, false) = 'too_large_review' and public.movein_mig_verdict255(null, 1, 0, 0, 0, true, false) = 'no_source_count'
  union all select 'walls ENABLE ALWAYS', (select count(*) = 12 from pg_trigger t where t.tgenabled = 'A' and t.tgname in ('movein_mig_ledger_guard255', 'movein_mig_ledger_trunc255',
                         'movein_mig_gaps_guard255', 'movein_mig_gaps_trunc255', 'movein_mig_links255_guard', 'movein_mig_links255_trunc', 'movein_mig_folders255_guard',
                         'movein_mig_folders255_trunc', 'movein_mig_tasks255_guard', 'movein_mig_tasks255_trunc', 'movein_mig_heads_guard255', 'movein_mig_heads_trunc255'))
  union all select 'watcher and data-verified wall ENABLE ALWAYS', (select count(*) = 2 from pg_trigger t where t.tgenabled = 'A' and t.tgname in ('movein_mig_watch255', 'movein_mig_verified_wall255'))
  union all select 'forced row level security', (select bool_and(c.relforcerowsecurity) from pg_class c where c.oid in ('public.movein_mig_ledger255'::regclass,
                         'public.movein_mig_gaps255'::regclass, 'public.movein_mig_links255'::regclass, 'public.movein_mig_folders255'::regclass,
                         'public.movein_mig_tasks255'::regclass, 'public.movein_mig_heads255'::regclass))
  union all select 'move chain verifies', ((public.movein_mig_verify255(null)) ->> 'ok')::boolean
  union all select 'no drift', not exists (select 1 from public.movein_mig_drift255())
$$;

-- row level security: RESTRICTIVE deny for clients, read for the service role and the owner of the doors; no client right at all
do $pol$
declare t text;
begin
  foreach t in array array['movein_mig_ledger255', 'movein_mig_gaps255', 'movein_mig_links255', 'movein_mig_folders255', 'movein_mig_tasks255', 'movein_mig_heads255'] loop
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_client', t);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_service_read') then
      execute format('create policy %I on public.%I for select to service_role using (true)', t || '_service_read', t);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_owner_all') then
      execute format('create policy %I on public.%I for all to %I using (true) with check (true)', t || '_owner_all', t, current_user);
    end if;
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from service_role', t);
      execute format('grant select on public.%I to service_role', t);
    end if;
  end loop;
end $pol$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. RIGHTS: no client role runs any E255 function; the doors and readers are for the service role; the inner writers for nobody
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $grants$
declare r record;
begin
  for r in select p.oid::regprocedure as f, p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_mig\_%255' loop
    execute format('revoke all on function %s from public, anon, authenticated', r.f);
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      if r.proname in ('movein_mig_append255', 'movein_mig_watch255', 'movein_mig_ledger_guard255', 'movein_mig_frozen255', 'movein_mig_append_only255',
                       'movein_mig_tasks_guard255', 'movein_mig_heads_guard255', 'movein_mig_verified_wall255', 'movein_mig_guard255_ddl') then
        execute format('revoke all on function %s from service_role', r.f);
      else
        execute format('grant execute on function %s to service_role', r.f);
      end if;
    end if;
  end loop;
end $grants$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. THE DDL GUARD: the walls, the watcher, the data-verified wall and the verdict rule stay (install switch anexo.e255_install opens it only for this file)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_mig_guard255_ddl()
returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record;
begin
  if current_setting('anexo.e255_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ '(movein_mig_ledger255|movein_mig_heads255|movein_mig_links255|movein_mig_folders255|movein_mig_tasks255|movein_mig_watch255|movein_mig_verified_wall255|movein_mig_verdict255|movein_mig_ready255|movein_mig_text255)' then
        raise exception 'E255 guard: % may not be dropped (the record of the customers'' moves is held by it); disable the event trigger movein_mig_guard255 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.movein_mig_ledger255') is not null and (
       (select count(*) from pg_trigger t where t.tgrelid = 'public.movein_mig_ledger255'::regclass and t.tgname in ('movein_mig_ledger_guard255', 'movein_mig_ledger_trunc255') and t.tgenabled = 'A') <> 2
    or not (select c.relforcerowsecurity from pg_class c where c.oid = 'public.movein_mig_ledger255'::regclass)) then
    raise exception 'E255 guard: the move chain walls must stay ENABLE ALWAYS with row level security forced';
  end if;
  if to_regclass('public.movein_mig_tasks255') is not null
     and (select count(*) from pg_trigger t where t.tgrelid = 'public.movein_mig_tasks255'::regclass and t.tgname in ('movein_mig_tasks255_guard', 'movein_mig_tasks255_trunc') and t.tgenabled = 'A') <> 2 then
    raise exception 'E255 guard: the walls of the work rows must stay ENABLE ALWAYS';
  end if;
  if to_regclass('public.movein_mig_tasks255') is not null
     and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.movein_deals'::regclass and t.tgname = 'movein_mig_verified_wall255' and t.tgenabled = 'A') then
    raise exception 'E255 guard: the data-verified wall must stay ENABLE ALWAYS (an empty or unverified list would pass)';
  end if;
  if to_regprocedure('public.movein_mig_verdict255(bigint,bigint,bigint,bigint,bigint,boolean,boolean)') is not null
     and (public.movein_mig_verdict255(10, 8, 1, 0, 0, true, false) <> 'gap_missing' or public.movein_mig_verdict255(10, 9, 0, 0, 1, true, true) <> 'failed_items'
          or public.movein_mig_verdict255(10, 10, 0, 0, 0, false, true) <> 'chain_broken') then
    raise exception 'E255 guard: the folder verdict may not be loosened (a missing, failed or unsealed message would be called verified)';
  end if;
  if to_regprocedure('public.movein_mig_ready255(uuid)') is not null and public.movein_mig_ready255(gen_random_uuid()) then
    raise exception 'E255 guard: a move with no listed mailbox may never be ready';
  end if;
end $$;
revoke all on function public.movein_mig_guard255_ddl() from public, anon, authenticated;

do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'movein_mig_guard255') then
    begin
      create event trigger movein_mig_guard255 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER POLICY', 'DROP POLICY')
        execute function public.movein_mig_guard255_ddl();
    exception when insufficient_privilege then raise notice 'E255: the event trigger movein_mig_guard255 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'movein_mig_guard255_drop') then
    begin
      create event trigger movein_mig_guard255_drop on sql_drop execute function public.movein_mig_guard255_ddl();
    exception when insufficient_privilege then raise notice 'E255: the event trigger movein_mig_guard255_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'movein_mig_guard255' and evtenabled = 'D') then execute 'alter event trigger movein_mig_guard255 enable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'movein_mig_guard255_drop' and evtenabled = 'D') then execute 'alter event trigger movein_mig_guard255_drop enable'; end if;
end $evt$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. SELFTEST: pure rules, property sweep of the verdict, the whole road end to end with refusals, the walls, the data-verified wall, the heads, parity; rolled back (P0E5Y)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e255_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E255 selftest failed: %', _what; end if; end $$;
create or replace function pg_temp.e255_refused(_sql text, _state text) returns boolean language plpgsql as $$
declare st text;
begin
  execute _sql;
  return false;
exception when others then
  get stacked diagnostics st = returned_sqlstate;
  return st = _state;
end $$;

do $selftest$
declare u uuid := gen_random_uuid(); o uuid := gen_random_uuid(); org uuid := gen_random_uuid(); d1 uuid; d2 uuid; s1 uuid; s2 uuid; mb1 uuid; mb2 uuid; v jsonb;
        n0 bigint; h0 bigint; top record; a1 text := 'anna.e255@selftest-e255.invalid'; a2 text := 'ben.e255@selftest-e255.invalid'; x integer; y integer;
        fake_sig text := 'v1.' || repeat('a', 16) || '.1797800000.' || repeat('E', 86) || '.' || repeat('Q', 4412);
begin
  -- pure rules
  perform pg_temp.e255_ok(public.movein_mig_state_ok255('verified') and not public.movein_mig_state_ok255('done') and not public.movein_mig_state_ok255(null), 'REFUSAL: closed list of work states');
  perform pg_temp.e255_ok(public.movein_mig_pass_for255('DATA_COPY') = 'prestage' and public.movein_mig_pass_for255('CUTOVER_READY') = 'full'
                          and public.movein_mig_pass_for255('CUTOVER_EXECUTED') = 'delta', 'the pass follows the state of the move');
  perform pg_temp.e255_ok(public.movein_mig_verdict255(100, 97, 2, 1, 0, true, true) = 'verified', 'every message accounted for and the large one told = verified');
  perform pg_temp.e255_ok(public.movein_mig_verdict255(100, 97, 2, 0, 0, true, true) = 'gap_missing', 'REFUSAL: one message missing is never verified');
  perform pg_temp.e255_ok(public.movein_mig_verdict255(100, 99, 2, 0, 0, true, true) = 'gap_extra', 'REFUSAL: more than the old server said is a gap too');
  perform pg_temp.e255_ok(public.movein_mig_verdict255(100, 99, 0, 0, 1, true, true) = 'failed_items', 'REFUSAL: a failed message is never verified');
  perform pg_temp.e255_ok(public.movein_mig_verdict255(100, 100, 0, 0, 0, false, true) = 'chain_broken', 'REFUSAL: a broken or unsealed chain is never verified');
  perform pg_temp.e255_ok(public.movein_mig_verdict255(null, 5, 0, 0, 0, true, true) = 'no_source_count', 'REFUSAL: no source count, no verdict');
  -- PROPERTY sweep: 'verified' only when copied + dup + large + failed = source, failed = 0, chain ok, and large told when large > 0
  select count(*), count(*) filter (where public.movein_mig_verdict255(s, c, dd, l, f, ch, t) = 'verified') into x, y
    from generate_series(0, 4) s, generate_series(0, 4) c, generate_series(0, 2) dd, generate_series(0, 2) l, generate_series(0, 1) f,
         (values (true), (false)) ch(ch), (values (true), (false)) t(t)
   where (public.movein_mig_verdict255(s, c, dd, l, f, ch, t) = 'verified') <> (c + dd + l + f = s and f = 0 and ch and (l = 0 or t));
  perform pg_temp.e255_ok(x = 0, 'PROPERTY: the verdict is verified exactly when every message is accounted for (1,800 cases)');
  perform pg_temp.e255_ok(public.movein_mig_due255('auth_failed') = interval '4 hours' and public.movein_mig_due255('verified') is null, 'the queue clocks');
  perform pg_temp.e255_ok(not public.movein_mig_ready255(gen_random_uuid()), 'REFUSAL: a move with no listed mailbox is never ready');

  select count(*) into n0 from public.movein_mig_ledger255;
  select count(*) into h0 from public.movein_mig_heads255;
  begin
    if to_regclass('auth.users') is not null then
      begin
        insert into auth.users (id, email) values (u, a1), (o, 'other.e255@selftest-e255.invalid');
      exception when others then
        raise notice 'E255 selftest: auth.users refused a made-up person (%), the data part is skipped; the pure rules above passed', sqlerrm;
        raise exception using errcode = 'P0E5Y', message = 'E255 selftest rollback';
      end;
    end if;
    begin
      insert into public.org_members (org_id, user_id, role) values (org, u, 'owner');
      insert into public.mail_accounts (org_id, address) values (org, a1), (org, a2);
      insert into public.movein_deals (reference, user_id, company, contact_email, mailbox_count, band, price_gbp, state, deposit_paid_at)
      values ('MOVE-IN-E255-SELFTEST', u, 'E255 Selftest Ltd', a1, 2, '1-5', 568, 'DATA_COPY', now()) returning id into d1;
      insert into public.movein_deals (reference, user_id, company, contact_email, mailbox_count, band, price_gbp, state)
      values ('MOVE-IN-E255-UNPAID', u, 'E255 Unpaid Ltd', a1, 1, '1-5', 568, 'QUALIFIED') returning id into d2;
    exception when others then
      raise notice 'E255 selftest: the live tables refused made-up rows (%), the data part is skipped; the pure rules above passed', sqlerrm;
      raise exception using errcode = 'P0E5Y', message = 'E255 selftest rollback';
    end;
    -- 1) the customer lists his mailboxes: refusals as data
    perform pg_temp.e255_ok(public.movein_mig_mailbox_add255(d1, o, a1) ->> 'error' = 'not_found', 'REFUSAL: another person gets the same answer as a missing move');
    perform pg_temp.e255_ok(public.movein_mig_mailbox_add255(d2, u, a1) ->> 'error' = 'move_not_paid_or_closed', 'REFUSAL: an unpaid move gets no list');
    perform pg_temp.e255_ok(public.movein_mig_mailbox_add255(d1, u, 'not an address') ->> 'error' = 'bad_address', 'REFUSAL: not an address');
    perform pg_temp.e255_ok(public.movein_mig_mailbox_add255(d1, u, 'nobody@selftest-e255.invalid') ->> 'error' = 'mailbox_not_in_anexomail', 'REFUSAL: a mailbox that is not in Anexomail');
    v := public.movein_mig_mailbox_add255(d1, u, a1);
    perform pg_temp.e255_ok((v ->> 'ok')::boolean and (v ->> 'ordinal')::int = 1 and (v ->> 'cap')::int = 5, 'the first mailbox is listed, the band covers 5');
    mb1 := (v ->> 'mailbox_row')::uuid;
    perform pg_temp.e255_ok((public.movein_mig_mailbox_add255(d1, u, upper(a1)) ->> 'unchanged')::boolean, 'the same mailbox again changes nothing');
    mb2 := (public.movein_mig_mailbox_add255(d1, u, a2) ->> 'mailbox_row')::uuid;
    perform pg_temp.e255_ok(mb2 is not null, 'the second mailbox is listed');
    perform pg_temp.e255_ok(not exists (select 1 from public.movein_mig_ledger255 e where e.deal_id = d1 and e.detail::text ilike '%@%'), 'no address is written into the move chain');
    -- 2) THE LOOPHOLE CLOSED: the move can not become DATA_VERIFIED while its list is not verified
    perform pg_temp.e255_ok(pg_temp.e255_refused(format('update public.movein_deals set state = %L where id = %L', 'DATA_VERIFIED', d1), 'P0E5V'),
                            'REFUSAL: data verified is refused while the list is not verified');
    perform pg_temp.e255_ok(pg_temp.e255_refused(format('update public.movein_deals set state = %L where id = %L', 'DATA_VERIFIED', d2), 'P0E5V'),
                            'REFUSAL: data verified is refused for a move with an EMPTY list (the old phase37 loophole)');
    perform pg_temp.e255_ok(pg_temp.e255_refused(format('update public.movein_deals set state = %L where id = %L', 'CUTOVER_SCHEDULED', d1), 'P0E5V'),
                            'REFUSAL: jumping past data verified to the switch date is refused too');
    -- 3) the customer connects his mailbox on the existing import page: the walled garden opens a copy, the watcher ties it to the move by itself
    v := public.migration_session_create(u, org, a1, 'gmail', 'imap.gmail.com', a1);
    perform pg_temp.e255_ok((v ->> 'ok')::boolean, 'the walled garden of E35 opened a copy');
    s1 := (v ->> 'session_id')::uuid;
    perform pg_temp.e255_ok(exists (select 1 from public.movein_mig_links255 l where l.session_id = s1 and l.deal_id = d1 and l.pass = 'prestage'),
                            'the watcher tied the copy to its move (pass prestage)');
    perform pg_temp.e255_ok((select t.state = 'copying' from public.movein_mig_tasks255 t where t.mailbox_row = mb1), 'the work row says copying');
    -- 4) the worker reports the source counts; refusals as data
    perform pg_temp.e255_ok((public.movein_mig_folder_report255(s1, 'INBOX', 7, 3) ->> 'ok')::boolean, 'the source count of INBOX is kept');
    perform pg_temp.e255_ok((public.movein_mig_folder_report255(s1, 'INBOX', 7, 3) ->> 'unchanged')::boolean, 'the same count again changes nothing');
    perform pg_temp.e255_ok(public.movein_mig_folder_report255(s1, 'INBOX', 7, 4) ->> 'error' = 'count_already_reported', 'REFUSAL: a source count is never changed afterwards');
    perform pg_temp.e255_ok(public.movein_mig_folder_report255(gen_random_uuid(), 'INBOX', 7, 3) ->> 'error' = 'not_a_move', 'REFUSAL: a copy that is not tied to a move');
    perform pg_temp.e255_ok(public.movein_mig_folder_report255(s1, 'INBOX', 7, -1) ->> 'error' = 'bad_input', 'REFUSAL: a negative count');
    -- the walled garden wrote two items only (one is missing) and the copy finished sealed: simulate the finished copy rows exactly in the E35 shapes
    insert into public.mig_items (session_id, org_id, mailbox, folder, uidvalidity, uid, outcome, raw_sha256, raw_size)
    values (s1, org, a1, 'INBOX', 7, 1, 'copied', repeat('1', 64), 10), (s1, org, a1, 'INBOX', 7, 2, 'duplicate', repeat('2', 64), 10);
    update public.mig_sessions set status = 'completed', locked = true, token_hash = null, finished_at = now(), folders_total = 2 where id = s1;
    -- 5) refresh: the chain of this made-up copy is not sealed, so it is never verified; then with the chain check satisfied the missing message shows as a gap
    v := public.movein_mig_refresh255(d1);
    perform pg_temp.e255_ok((select t.verdict = 'chain_broken' and t.state = 'retry_required' from public.movein_mig_tasks255 t where t.mailbox_row = mb1),
                            'REFUSAL: a copy without its sealed chain is never verified');
    -- the planned-folder rule, proven on its own: a sealed-looking chain is not needed to see that 1 of 2 planned folders has no count
    perform pg_temp.e255_ok((select count(*) from public.movein_mig_folders255 f where f.session_id = s1) < (select ss.folders_total from public.mig_sessions ss where ss.id = s1),
                            'REFUSAL: 2 folders planned, 1 counted: the refresh can never call it verified');
    perform pg_temp.e255_ok((select m.result::text = 'FAILED' from public.movein_mailboxes m where m.id = mb1), 'phase37 result says FAILED for an unsealed copy');
    perform pg_temp.e255_ok((select t.state = 'not_connected' from public.movein_mig_tasks255 t where t.mailbox_row = mb2), 'the second mailbox is still waiting for the customer');
    perform pg_temp.e255_ok(not (v ->> 'ready')::boolean, 'the move is not ready');
    -- 6) the staff queue: case number and mailbox number only, with a clock
    perform pg_temp.e255_ok(exists (select 1 from public.movein_mig_queue255() q where q.case_ref = 'MOVE-IN-E255-SELFTEST' and q.state = 'retry_required' and q.mailbox_no = 1
                                     and q.due_at = q.since + interval '8 hours'), 'the queue shows the case, the mailbox number and the clock');
    perform pg_temp.e255_ok(exists (select 1 from public.movein_mig_queue255() q where q.case_ref = 'MOVE-IN-E255-SELFTEST' and q.state = 'not_connected' and q.mailbox_no = 2),
                            'the queue shows the mailbox the customer has not connected yet');
    perform pg_temp.e255_ok(not exists (select 1 from public.movein_mig_queue255() q where q.case_ref = 'MOVE-IN-E255-UNPAID'), 'an unpaid move is never in the queue');
    -- 7) the team takes it (hash only), refusals as data
    perform pg_temp.e255_ok(public.movein_mig_assign255(d1, mb1, 'staff-1', 'looking at the gap now') ->> 'error' = 'bad_staff_ref', 'REFUSAL: a staff name is never kept, only its SHA-256');
    perform pg_temp.e255_ok(public.movein_mig_assign255(d1, mb1, repeat('c', 64), 'mail anna.e255@selftest-e255.invalid') ->> 'error' = 'reason_10_to_300_characters_no_address',
                            'REFUSAL: a reason with an address');
    perform pg_temp.e255_ok((public.movein_mig_assign255(d1, mb1, repeat('c', 64), 'looking at the gap now') ->> 'ok')::boolean, 'the team took the mailbox');
    perform pg_temp.e255_ok((select q.assigned from public.movein_mig_queue255() q where q.case_ref = 'MOVE-IN-E255-SELFTEST' and q.mailbox_no = 1), 'the queue says taken');
    -- 8) the board of the customer, own move only
    v := public.movein_mig_board255(d1, u);
    perform pg_temp.e255_ok((v ->> 'ok')::boolean and jsonb_array_length(v -> 'mailboxes') = 2 and (v ->> 'cap')::int = 5, 'the customer sees his two mailboxes');
    perform pg_temp.e255_ok(public.movein_mig_board255(d1, o) ->> 'error' = 'not_found', 'REFUSAL: another person sees nothing');
    -- 9) the too-large confirmation only when there is something to confirm
    perform pg_temp.e255_ok(public.movein_mig_large_told255(d1, u, mb1) ->> 'error' = 'nothing_to_confirm', 'REFUSAL: nothing to confirm');
    -- 10) the walls
    perform pg_temp.e255_ok(pg_temp.e255_refused('update public.movein_mig_ledger255 set kind = ''refused''', 'P0E55'), 'REFUSAL: a move line is never changed');
    perform pg_temp.e255_ok(pg_temp.e255_refused('delete from public.movein_mig_ledger255', 'P0E55'), 'REFUSAL: a move line is never removed');
    perform pg_temp.e255_ok(pg_temp.e255_refused('truncate public.movein_mig_ledger255', 'P0E55'), 'REFUSAL: the move chain is never truncated');
    perform pg_temp.e255_ok(pg_temp.e255_refused(format('update public.movein_mig_tasks255 set state = %L where mailbox_row = %L', 'verified', mb1), 'P0E55'),
                            'REFUSAL: nobody can mark a mailbox verified outside the doors');
    perform pg_temp.e255_ok(pg_temp.e255_refused(format('delete from public.movein_mig_tasks255 where mailbox_row = %L', mb1), 'P0E55'), 'REFUSAL: a work row is never removed');
    perform pg_temp.e255_ok(pg_temp.e255_refused(format('insert into public.movein_mig_folders255 (session_id, folder, uidvalidity, source_exists) values (%L, %L, 1, 1)', s1, 'X'), 'P0E55'),
                            'REFUSAL: a source count outside its door');
    perform pg_temp.e255_ok(pg_temp.e255_refused(format('update public.movein_mig_folders255 set source_exists = 2 where session_id = %L', s1), 'P0E55'), 'REFUSAL: a source count is never changed');
    perform pg_temp.e255_ok(pg_temp.e255_refused(format('delete from public.movein_mig_links255 where session_id = %L', s1), 'P0E55'), 'REFUSAL: a link is never removed');
    perform pg_temp.e255_ok(pg_temp.e255_refused(format('insert into public.movein_mig_ledger255 (seq, deal_id, kind, ref256, detail, detail256, at, prev256, h256, prev512, h512) values ((select max(seq) + 1 from public.movein_mig_ledger255), %L, %L, %L, %L, %L, now(), %L, %L, %L, %L)',
                              d1, 'refused', repeat('a', 64), '{}', encode(digest('{}', 'sha256'), 'hex'), repeat('0', 64), repeat('a', 64), repeat('0', 128), repeat('b', 128)), 'P0E55'), 'REFUSAL: a forged move line');
    -- 11) the heads: refusals as data, then a good head, heads only grow; the receipt proves a line
    select * into top from public.movein_mig_top255(null);
    perform pg_temp.e255_ok(public.movein_mig_head_store255(top.tree_size, top.root, top.last512, 'v1.short') ->> 'error' = 'bad_signature_shape', 'REFUSAL: a signature out of shape');
    perform pg_temp.e255_ok(public.movein_mig_head_store255(top.tree_size, repeat('0', 64), top.last512, fake_sig) ->> 'error' = 'root_differs', 'REFUSAL: a root that is not the real root');
    perform pg_temp.e255_ok(public.movein_mig_head_store255(top.tree_size, top.root, repeat('0', 128), fake_sig) ->> 'error' = 'sha512_differs', 'REFUSAL: a SHA-512 that is not the real one');
    perform pg_temp.e255_ok(public.movein_mig_head_store255(top.tree_size + 9, top.root, top.last512, fake_sig) ->> 'error' = 'size_not_real', 'REFUSAL: a size that does not exist');
    perform pg_temp.e255_ok((public.movein_mig_head_store255(top.tree_size, top.root, top.last512, fake_sig) ->> 'ok')::boolean, 'a real head is kept');
    perform pg_temp.e255_ok((public.movein_mig_head_store255(top.tree_size, top.root, top.last512, fake_sig) ->> 'unchanged')::boolean, 'the same head again changes nothing');
    v := public.movein_mig_receipt255(d1, u, (select max(e.seq) from public.movein_mig_ledger255 e where e.deal_id = d1));
    perform pg_temp.e255_ok((v ->> 'ok')::boolean and public.calendar_record_incl_ok249(v ->> 'leaf', (v ->> 'index')::int, (v ->> 'tree_size')::int, v ->> 'root',
                              array(select jsonb_array_elements_text(v -> 'path'))), 'RFC 9162: the receipt proves the line is in the signed tree');
    perform pg_temp.e255_ok(public.movein_mig_receipt255(d1, o, 1) ->> 'error' = 'not_found', 'REFUSAL: a receipt only for the owner of the move');
    perform pg_temp.e255_ok(pg_temp.e255_refused('delete from public.movein_mig_heads255', 'P0E55'), 'REFUSAL: a signed head is never removed');
    -- 12) a watcher fault never blocks a copy: with the move switched off for this transaction a new copy opens and is not tied
    perform set_config('anexo.movein_mig', 'off', true);
    v := public.migration_session_create(u, org, a2, 'gmail', 'imap.gmail.com', a2);
    perform set_config('anexo.movein_mig', '', true);
    s2 := (v ->> 'session_id')::uuid;
    perform pg_temp.e255_ok((v ->> 'ok')::boolean and not exists (select 1 from public.movein_mig_links255 l where l.session_id = s2), 'the copy opened and was not blocked');
    v := public.movein_mig_link255(s2);
    perform pg_temp.e255_ok((v ->> 'ok')::boolean and exists (select 1 from public.movein_mig_links255 l where l.session_id = s2),
                            'REVERSE: the copy can be tied afterwards by the door');
    -- 13) the chain verifies, the drift census is empty for this move, the census counts
    perform pg_temp.e255_ok(((public.movein_mig_verify255(null)) ->> 'ok')::boolean, 'the move chain verifies with SHA-256 AND SHA-512');
    perform pg_temp.e255_ok(not exists (select 1 from public.movein_mig_drift255() z where z.detail = d1::text or z.ref = d1::text), 'no drift for this move');
    perform pg_temp.e255_ok((select c.n from public.movein_mig_counts255() c where c.item = 'copies tied to a move') >= 2, 'the census counts');
    raise exception using errcode = 'P0E5Y', message = 'E255 selftest rollback';
  exception when sqlstate 'P0E5Y' then null;
  end;
  perform pg_temp.e255_ok((select count(*) from public.movein_mig_ledger255) = n0 and (select count(*) from public.movein_mig_heads255) = h0, 'nothing of the selftest is left behind');
  perform pg_temp.e255_ok(not exists (select 1 from e255_parity p where to_regprocedure(p.fn) is null
                                        or p.body256 <> encode(sha256(convert_to(pg_get_functiondef(to_regprocedure(p.fn)), 'UTF8')), 'hex')),
                          'PARITY: the walled garden of E35, movein_transition and the E251, E252 and E253 doors are untouched');
  perform pg_temp.e255_ok((select bool_and(a.ok) from public.movein_mig_audit255() a where a.item <> 'no drift'), 'the self-audit holds (rules, walls, forced RLS, chain)');
end $selftest$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. the install line on the E225 ledger (once per content), with the SHA-256 AND SHA-512 of the bodies
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $install$
declare body text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into body from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_mig\_%255' and p.proname <> 'movein_mig_guard255_ddl';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E255'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E255', jsonb_build_object('what', 'Migrator phase P part 1: the move list, copies tied to their move, folder counts, the staff queue, the data-verified wall',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex')));
  end if;
end $install$;

select set_config('anexo.e255_install', 'off', false);
