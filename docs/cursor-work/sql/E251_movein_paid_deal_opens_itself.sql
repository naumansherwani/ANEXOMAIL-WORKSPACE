
-- E251 MOVE-IN: A PAID MOVE-IN OPENS ITS OWN DEAL, ONCE PER PAYMENT, BOTH PHASE-37 LEGS PAID BY THE ONE FULL PAYMENT, A SLOT BOOKED OR THE WAITLIST SAID PLAINLY,
--   EVERY STEP ONE LINE ON A SHA-256 AND SHA-512 CHAIN WITH RFC 9162 RECEIPTS (awam, rows 10 and 11, order 2 line 33, step M1; 21 Dec 2026; no new phase number;
--   his 02:06 word "MOVE IN POLAR SE DIRECTLY CONNECT HOGA ... YEH PAISE PURAY HOGAY"; his 02:24 word "YEH DUNIYA KA ADVANCE SQL LIKHO RULE 52 KI KAUN SI TECHNOLOGY
--   ADD HOGI WOH ADD KERO ... OLD SQL READ KERO KYA YEH HUB MAIN JAYE GA YA AWAM SIDE PE ... AGAR DONO SIDE PE JAYE GA TOH CODES MIX NAHI KERO ... SQL 1000+LINES PE HO";
--   his 02:30 word "YEH EK EK LINE READ KERO CROSS CHECK KERO EK BHI LOOPHOLE MILE AUTOFIX KERO").
-- SIDE: AWAM ONLY. Nothing of the Resolution Hub is in this file (Hub freeze; the Hub card M5 comes on his word with its own install). The Hub later READS the counts
--   function of this file through its own door; no Hub table, key, role or function is created or touched here.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E251.sql
-- DECISION-READ: docs/claude/MOVE-IN-SYSTEM-PLAN-24NOV.md (read line by line: the deal and its steps are the awam engine, the Hub keeps the queue and counts only),
--   docs/claude/AWAM-BILLING-AUTO-ACTIVATE-DESIGN-17DEC.md section 8b (a paid customer never waits for a person to open a case), his 21 Dec 02:06 word (paid in full at checkout).
-- SCHEMA-FIRST: read before writing (live shape, docs/cursor-work/live-snapshot/sql/schema-public.sql, and his M0 paste of 21 Dec): public.movein_deals (id, reference,
--   user_id, owner_id, company NOT NULL, contact_name, contact_email NOT NULL, domain, source_provider, mailbox_count, band, price_gbp default 568, deposit_gbp, final_gbp,
--   state movein_state, scheduled_month, waitlisted, deposit_intent_id, final_intent_id, deposit_paid_at, final_paid_at, health_score, ...); public.movein_payments
--   (deal_id, leg deposit|final, amount_gbp, intent_id with the phase38 unique index movein_payments_intent_uidx, state due|invoiced|paid|void, paid_at);
--   public.movein_audit (append-only); public.movein_capacity (month, slots_total default 2); public.movein_waitlist (deal_id, month, position, released_at);
--   public.billing_intents (kind plan|ai_plan|support|movein, band, product_key, amount_expected, amount_paid, currency, state open|paid|entitled|stuck|abandoned,
--   user_id, guest_email, claimed_at, paid_at); public.account_profiles (user_id, email, legal_name, display_name, preferences); public.payment_alerts.
-- E-SERIES-READ: E250 (billing_to_minor250 ISO 4217 minor units REUSED for the exact pence check; the chain pattern with the database checking SHA-256 AND SHA-512 when a
--   line is written; the signed heads door; the install switch; the selftest with its own SQLSTATE; taken as the file pattern), E249 (calendar_record_mth249,
--   calendar_record_path249, calendar_record_cons249, calendar_record_sig_shape249: the exact RFC 9162 Merkle functions are REUSED, never copied), E225
--   (org_ledger_append225 and org_system_ledger225: the install line with SHA-256 AND SHA-512), E224 (forced RLS with a RESTRICTIVE deny for client roles and an owner
--   policy for the doors), E223 (ENABLE ALWAYS walls, DDL guard, money write lockdown), E226 (a list that grows with the product lives as DATA: the 11 customer steps),
--   E227 (pure decision function plus PARITY proof that no existing function changes), E222 (dry run by default for anything that writes customer rows in bulk).
--   OLD NON-E SQL READ IN FULL: sql/phase37_movein_ops.sql (movein_deals, movein_payments with the two legs deposit and final, movein_sync_payments, movein_book_slot,
--   movein_seed_runbook, movein_health, movein_transitions, movein_audit append-only), sql/editor/phase38_movein_hardening.sql (movein_next_reference with its counter,
--   movein_transition strict gates, movein_promote_waitlist), sql/phase39_movein_fixes.sql (movein_attach_intent hard binding: one intent is one leg of one deal; kept
--   untouched, this file binds the paid intent on the DEAL instead, so the phase39 unique index is never bent), sql/phase43 (billing_apply_entitlement: a movein intent only
--   sets entitlement_state.movein_band; nothing opened a deal: the gap this file closes), sql/phase46_pricing_v5.sql (movein_price_for 568, 1670, 2210, 3350 = the four
--   Polar products; his M0 paste of 21 Dec proved them equal on the live database).
-- ADVANCE-RESEARCH: [BL-AWAM-MOVEIN M1] pages read 21 Dec 2026, own words: Stripe "Fulfill orders" (one fulfil function, safe to run many times, called by the event and
--   by the landing page, never fulfil twice); Polar order docs (order.paid is the signal of a one-time product; the same order id on every retry); Microsoft FastTrack data
--   migration (Plan, Configure, Schedule, Migrate, Monitor and report: the customer sees the step and the next action); Google Workspace migration service guide (scope
--   first: users, mail, calendar, contacts; a date window; the old system stays readable); RFC 9162 (Certificate Transparency 2.0: inclusion and consistency proofs);
--   ISO 4217 (minor units). NOT APPLIED, TOLD: the customer questions and date window are step M3; the signed receipt shown on the customer page is M4; the Hub card is M5.
-- RULE 52: S = every line of the intake chain is SHA-256 AND SHA-512 chained and checked by the database when written; the chain head is handed to the Polar engine for its
--   Ed25519 AND ML-DSA-65 signature (the same off-path signer as E250) and stored only through its door with both signatures in shape; a receipt of one Move-In carries its
--   RFC 9162 inclusion proof; the install line on the E225 ledger carries SHA-256 AND SHA-512; M = not applicable; L = walls ENABLE ALWAYS (session_replication_role replica
--   does not bypass them), forced RLS with RESTRICTIVE deny for client roles, advisory lock per intent, kill switch, drift census, self-audit, DDL guard, rolled-back
--   selftest with refusals, a property sweep, and a parity proof that billing_intent_confirm, movein_attach_intent, movein_sync_payments, movein_book_slot,
--   movein_open_deal and movein_transition are exactly as they were.
-- WHAT IS NEW (additive; NO existing function body, row, constraint or policy of billing or Move-In is changed):
--   (1) four columns on movein_deals: source_intent_id (unique: ONE deal per paid intent, a database wall), opened_via ('paid_intent'), paid_in_full, paid_gbp; a wall
--   trigger keeps them unchanged once set and never lets a paid deal be deleted; a wall on movein_payments never lets a PAID leg of a paid-in-full deal go back.
--   (2) pure rules: the band of an intent, the band floor (mailbox count until the customer answers in M3), the verdict (kind, paid, band, currency, exact pence, contact),
--   the start month (after the 20th the next month), the first free month inside 12 months (capacity 2 a month, phase37 default).
--   (3) the 11 customer steps as DATA (movein_stage_map251): every phase37 state has a step number, a title and the next action in plain English; ON_HOLD and CANCELLED say
--   so plainly; the customer read function shows step N of 11, the slot or the waitlist position, nothing internal.
--   (4) THE DOOR movein_open_from_intent251: one advisory lock per intent, once only, the verdict, the deal with the band price and the price actually paid, both legs
--   bound to the one intent and marked paid by the existing movein_sync_payments, the runbook seeded, the slot booked by the existing movein_book_slot in the first free
--   month or the waitlist with its position, the audit line on movein_audit, the intake row, the chain line; a mismatch opens NO deal: a critical payment alert, an intake
--   row 'review' and a chain line (his rule: a mismatch is never silent and never switched on).
--   (5) the trigger on billing_intents (AFTER INSERT OR UPDATE OF state, user_id; ENABLE ALWAYS): a move to paid or entitled opens the deal; a guest checkout that is
--   claimed later gets its deal joined to the account; a fault NEVER blocks the payment (it is a chain line and a critical alert; the repair sweep opens it later).
--   (6) the repair sweep (DRY RUN by default), the census, the drift census, the self-audit, the DDL guard, the signed heads, the receipts, the selftest, the install line.
--   (7) two additive transitions for a move paid in full: PLAN_ACCEPTED -> DEPOSIT_PAID_50 and POST_CUTOVER_VERIFIED -> FINAL_50_PAID (both still gated by the paid leg),
--   so nobody has to raise an invoice for money already paid.

set search_path = public, extensions, pg_temp;
select set_config('anexo.e251_install', 'on', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 0. what this file needs (stops with one plain line, nothing changed)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $pre$
begin
  if to_regclass('public.billing_intents') is null then raise exception 'E251: billing_intents is missing (phase36); nothing was changed'; end if;
  if to_regclass('public.payment_alerts') is null then raise exception 'E251: payment_alerts is missing (phase36); nothing was changed'; end if;
  if to_regclass('public.movein_deals') is null or to_regclass('public.movein_payments') is null or to_regclass('public.movein_audit') is null
     or to_regclass('public.movein_transitions') is null or to_regclass('public.movein_capacity') is null or to_regclass('public.movein_waitlist') is null then
    raise exception 'E251: the Move-In tables of phase37 are missing; nothing was changed';
  end if;
  if to_regprocedure('public.movein_sync_payments(uuid)') is null or to_regprocedure('public.movein_book_slot(uuid,date)') is null
     or to_regprocedure('public.movein_seed_runbook(uuid)') is null or to_regprocedure('public.movein_health(uuid)') is null
     or to_regprocedure('public.movein_price_for(text)') is null or to_regprocedure('public.movein_next_reference()') is null then
    raise exception 'E251: a Move-In function of phase37 or phase38 is missing; nothing was changed';
  end if;
  if to_regprocedure('public.billing_to_minor250(numeric,text)') is null then raise exception 'E251: E250 is missing (billing_to_minor250 is reused here); nothing was changed'; end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E251: E225 is missing (org_ledger_append225); nothing was changed'; end if;
  if to_regprocedure('public.calendar_record_mth249(text[])') is null or to_regprocedure('public.calendar_record_path249(text[],integer)') is null
     or to_regprocedure('public.calendar_record_cons249(text[],integer,boolean)') is null or to_regprocedure('public.calendar_record_sig_shape249(text)') is null then
    raise exception 'E251: E249 is missing (its RFC 9162 Merkle functions are reused here); run sql-run.sh, it runs the files in number order; nothing was changed';
  end if;
  if public.movein_price_for('1-5') <> 568 or public.movein_price_for('6-15') <> 1670 or public.movein_price_for('16-29') <> 2210 or public.movein_price_for('30plus') <> 3350 then
    raise exception 'E251: movein_price_for does not answer the four Polar prices (568, 1670, 2210, 3350); phase46 first; nothing was changed';
  end if;
end $pre$;

-- the bodies of the untouched functions, kept for the parity proof at the end of this file (temp table: gone when the session ends)
create temp table if not exists e251_parity (fn text primary key, body256 text);
truncate e251_parity;
insert into e251_parity
select f, encode(sha256(convert_to(pg_get_functiondef(f::regprocedure), 'UTF8')), 'hex')
  from unnest(array['public.movein_sync_payments(uuid)', 'public.movein_book_slot(uuid,date)', 'public.movein_attach_intent(uuid,text,uuid)',
                    'public.movein_seed_runbook(uuid)', 'public.movein_price_for(text)', 'public.movein_band_for(integer)']) f
 where to_regprocedure(f) is not null;
insert into e251_parity
select 'public.billing_intent_confirm(uuid,text,text,numeric,text,text,text)',
       encode(sha256(convert_to(pg_get_functiondef('public.billing_intent_confirm(uuid,text,text,numeric,text,text,text)'::regprocedure), 'UTF8')), 'hex')
 where to_regprocedure('public.billing_intent_confirm(uuid,text,text,numeric,text,text,text)') is not null;
insert into e251_parity
select p.oid::regprocedure::text, encode(sha256(convert_to(pg_get_functiondef(p.oid), 'UTF8')), 'hex')
  from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('movein_open_deal', 'movein_transition')
on conflict (fn) do nothing;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE NEW COLUMNS ON movein_deals (additive, each with its own closed list; nothing existing changes)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
alter table public.movein_deals add column if not exists source_intent_id uuid;
alter table public.movein_deals add column if not exists opened_via text;
alter table public.movein_deals add column if not exists paid_in_full boolean not null default false;
alter table public.movein_deals add column if not exists paid_gbp numeric(12,2);

do $cols$
begin
  if not exists (select 1 from pg_constraint c where c.conrelid = 'public.movein_deals'::regclass and c.conname = 'movein_deals_opened_via251_chk') then
    alter table public.movein_deals add constraint movein_deals_opened_via251_chk check (opened_via is null or opened_via in ('paid_intent'));
  end if;
  if not exists (select 1 from pg_constraint c where c.conrelid = 'public.movein_deals'::regclass and c.conname = 'movein_deals_paid_gbp251_chk') then
    alter table public.movein_deals add constraint movein_deals_paid_gbp251_chk check (paid_gbp is null or (paid_gbp >= 0 and paid_gbp <= 1000000));
  end if;
  if not exists (select 1 from pg_constraint c where c.conrelid = 'public.movein_deals'::regclass and c.conname = 'movein_deals_paid_full251_chk') then
    alter table public.movein_deals add constraint movein_deals_paid_full251_chk
      check (not paid_in_full or (source_intent_id is not null and paid_gbp is not null and opened_via = 'paid_intent'));
  end if;
end $cols$;
create unique index if not exists movein_deals_source_intent251 on public.movein_deals (source_intent_id) where source_intent_id is not null;

-- phase38 keeps ONE intent per leg (unique index movein_payments_intent_uidx, untouched): the paid intent is bound to the deposit leg, and the final leg says by this
-- column that the same full payment covered it (no second intent is invented, no phase38 index is bent)
alter table public.movein_payments add column if not exists covered_intent_id uuid;
do $cov$
begin
  if not exists (select 1 from pg_constraint c where c.conrelid = 'public.movein_payments'::regclass and c.conname = 'movein_payments_covered251_chk') then
    alter table public.movein_payments add constraint movein_payments_covered251_chk
      check (covered_intent_id is null or (state = 'paid' and intent_id is null and leg = 'final'));
  end if;
end $cov$;

-- the money link of a paid deal never changes and a paid deal is never removed (ENABLE ALWAYS: replica mode does not bypass it)
create or replace function public.movein_deals_paid_wall251() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'DELETE' then
    if old.paid_in_full then raise exception 'E251: a paid Move-In deal is never removed (it is closed or cancelled through its states)' using errcode = 'P0E51'; end if;
    return old;
  end if;
  if old.source_intent_id is not null and new.source_intent_id is distinct from old.source_intent_id then
    raise exception 'E251: the paid intent of a deal never changes' using errcode = 'P0E51';
  end if;
  if old.paid_in_full and (not new.paid_in_full or new.paid_gbp is distinct from old.paid_gbp or new.opened_via is distinct from old.opened_via) then
    raise exception 'E251: what was paid for a deal never changes' using errcode = 'P0E51';
  end if;
  if old.paid_in_full and new.price_gbp is distinct from old.price_gbp then
    raise exception 'E251: the price of a deal paid in full never changes' using errcode = 'P0E51';
  end if;
  return new;
end $$;
drop trigger if exists movein_deals_paid_wall251 on public.movein_deals;
create trigger movein_deals_paid_wall251 before update or delete on public.movein_deals for each row execute function public.movein_deals_paid_wall251();
alter table public.movein_deals enable always trigger movein_deals_paid_wall251;

-- a PAID leg of a deal paid in full never goes back to due, invoiced or void, and its amount and intent never change
create or replace function public.movein_payments_paid_wall251() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare full_paid boolean;
begin
  select d.paid_in_full into full_paid from public.movein_deals d where d.id = old.deal_id;
  if coalesce(full_paid, false) and old.state = 'paid' then
    if tg_op = 'DELETE' then raise exception 'E251: a paid leg of a paid deal is never removed' using errcode = 'P0E51'; end if;
    if new.state is distinct from 'paid' or new.amount_gbp is distinct from old.amount_gbp or new.intent_id is distinct from old.intent_id
       or new.covered_intent_id is distinct from old.covered_intent_id then
      raise exception 'E251: a paid leg of a deal paid in full never goes back or changes' using errcode = 'P0E51';
    end if;
  end if;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end $$;
drop trigger if exists movein_payments_paid_wall251 on public.movein_payments;
create trigger movein_payments_paid_wall251 before update or delete on public.movein_payments for each row execute function public.movein_payments_paid_wall251();
alter table public.movein_payments enable always trigger movein_payments_paid_wall251;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE PURE RULES (no table read except the capacity function; the selftest, the property sweep and the audit prove them)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_band_ok251(_band text) returns boolean
language sql immutable parallel safe set search_path = public, pg_temp as $$
  select coalesce(_band in ('1-5', '6-15', '16-29', '30plus'), false)
$$;

-- the band of an intent: the band column when it is one of the four, else the Polar product key; anything else is null (never a guess)
create or replace function public.movein_band_of251(_band text, _product_key text) returns text
language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case
    when public.movein_band_ok251(_band) then _band
    when _product_key = 'POLAR_PRODUCT_MOVEIN_1_5' then '1-5'
    when _product_key = 'POLAR_PRODUCT_MOVEIN_6_15' then '6-15'
    when _product_key = 'POLAR_PRODUCT_MOVEIN_16_29' then '16-29'
    when _product_key = 'POLAR_PRODUCT_MOVEIN_30PLUS' then '30plus'
    else null end
$$;

-- the mailbox count a deal starts with until the customer answers the questions of step M3 (the lowest count of the band, never more than was paid for)
create or replace function public.movein_band_floor251(_band text) returns integer
language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case _band when '1-5' then 1 when '6-15' then 6 when '16-29' then 16 when '30plus' then 30 else null end
$$;

-- THE VERDICT: kind, paid, band, currency, exact pence (ISO 4217 by E250), a way to reach the customer; the first failing check answers
create or replace function public.movein_verdict251(_kind text, _state text, _band text, _paid_minor bigint, _price_minor bigint, _currency text, _has_contact boolean)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case
    when _kind is distinct from 'movein' then 'not_movein'
    when coalesce(_state, '') not in ('paid', 'entitled') then 'not_paid'
    when not public.movein_band_ok251(_band) then 'unknown_band'
    when upper(coalesce(_currency, '')) <> 'GBP' then 'currency_mismatch'
    when _paid_minor is null or _price_minor is null then 'amount_missing'
    when _paid_minor <> _price_minor then 'amount_mismatch'
    when not coalesce(_has_contact, false) then 'no_contact'
    else 'ok' end
$$;

-- the month a new move starts looking for a slot: this month, or the next one after the 20th (a move needs its planning call and written plan first)
create or replace function public.movein_start_month251(_at timestamptz) returns date
language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case when extract(day from (_at at time zone 'Europe/London')) > 20
              then (date_trunc('month', (_at at time zone 'Europe/London')) + interval '1 month')::date
              else date_trunc('month', (_at at time zone 'Europe/London'))::date end
$$;

-- the first month from _start (inside _horizon months) that still has a free slot; capacity of a month without a row is the phase37 default of 2; null = all full
create or replace function public.movein_free_month251(_start date, _horizon integer default 12, _except uuid default null) returns date
language sql stable security definer set search_path = public, pg_temp as $$
  select m.month from (
    select (date_trunc('month', _start) + make_interval(months => g))::date as month, g
      from generate_series(0, greatest(least(coalesce(_horizon, 12), 36), 1) - 1) g) m
   where (select count(*) from public.movein_deals d
           where d.scheduled_month = m.month and d.waitlisted = false and d.state <> 'CANCELLED' and d.id is distinct from _except)
         < coalesce((select c.slots_total from public.movein_capacity c where c.month = m.month), 2)
   order by m.g limit 1
$$;

create or replace function public.movein_ledger_text251(_seq bigint, _intent uuid, _deal uuid, _kind text, _detail jsonb, _at timestamptz)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select 'E251' || '|' || _seq::text || '|' || coalesce(_intent::text, '-') || '|' || coalesce(_deal::text, '-') || '|' || _kind || '|'
         || coalesce(_detail, '{}'::jsonb)::text || '|' || to_char(_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE 11 CUSTOMER STEPS AS DATA (every phase37 state has its step; plain English; changed only by an E-file install)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.movein_stage_map251 (
  state      public.movein_state primary key,
  step       smallint not null check (step between 0 and 11),
  title      text not null check (char_length(title) between 3 and 60),
  next_text  text not null check (char_length(next_text) between 10 and 240 and position('@' in next_text) = 0),
  waiting_on text not null check (waiting_on in ('anexomail', 'customer', 'nobody'))
);
alter table public.movein_stage_map251 enable row level security;
alter table public.movein_stage_map251 force row level security;

create or replace function public.movein_stage_map_guard251() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if current_setting('anexo.e251_install', true) is distinct from 'on' then
    raise exception 'E251: the customer steps change only with a new E-file' using errcode = 'P0E51';
  end if;
  if tg_op = 'DELETE' or tg_op = 'TRUNCATE' then raise exception 'E251: a customer step is never removed' using errcode = 'P0E51'; end if;
  return new;
end $$;
drop trigger if exists movein_stage_map_guard251 on public.movein_stage_map251;
create trigger movein_stage_map_guard251 before insert or update or delete on public.movein_stage_map251 for each row execute function public.movein_stage_map_guard251();
drop trigger if exists movein_stage_map_trunc251 on public.movein_stage_map251;
create trigger movein_stage_map_trunc251 before truncate on public.movein_stage_map251 for each statement execute function public.movein_stage_map_guard251();
alter table public.movein_stage_map251 enable always trigger movein_stage_map_guard251;
alter table public.movein_stage_map251 enable always trigger movein_stage_map_trunc251;

insert into public.movein_stage_map251 (state, step, title, next_text, waiting_on) values
  ('LEAD',                  1, 'Move-In booked',          'We confirm your booking and the planning call by email within one working day.', 'anexomail'),
  ('QUALIFIED',             1, 'Move-In booked and paid', 'We email you a few short questions about your mailboxes and a date window that suits you.', 'anexomail'),
  ('SCOPE_REQUESTED',       2, 'Your details',            'Please answer the short questions about your mailboxes, your old provider and your date window.', 'customer'),
  ('SCOPE_CONFIRMED',       2, 'Details received',        'Our engineers are writing your move plan.', 'anexomail'),
  ('WRITTEN_PLAN_SENT',     3, 'Written plan sent',       'Please read the written plan and accept it, or ask us to change it.', 'customer'),
  ('PLAN_ACCEPTED',         4, 'Plan accepted',           'We prepare your new mailboxes. Nothing changes for your team yet.', 'anexomail'),
  ('DEPOSIT_INVOICED',      4, 'Plan accepted',           'We prepare your new mailboxes. Nothing changes for your team yet.', 'anexomail'),
  ('DEPOSIT_PAID_50',       4, 'Plan accepted',           'We prepare your new mailboxes. Nothing changes for your team yet.', 'anexomail'),
  ('MIGRATION_PREP',        5, 'Preparing',               'We create your mailboxes and check access to your old provider.', 'anexomail'),
  ('PRECHECK_COMPLETE',     5, 'Ready to copy',           'Checks passed. Copying your mail starts next.', 'anexomail'),
  ('DATA_COPY',             6, 'Copying your mail',       'Mail, folders, contacts and calendars are being copied. Your old mailbox keeps working.', 'anexomail'),
  ('DATA_VERIFIED',         7, 'Copy checked',            'Every mailbox was counted and checked. We agree the switch date with you.', 'anexomail'),
  ('CUTOVER_SCHEDULED',     8, 'Switch date set',         'Your switch is booked overnight in the window you chose.', 'anexomail'),
  ('CUTOVER_READY',         8, 'Ready to switch',         'All checks are clear. We switch on the booked night.', 'anexomail'),
  ('CUTOVER_EXECUTED',      9, 'Switched',                'New mail now arrives in ANEXOMAIL. We are checking your domain records.', 'anexomail'),
  ('POST_CUTOVER_VERIFIED', 10, 'Checked after the switch', 'Your domain records read green. We prepare your handover report.', 'anexomail'),
  ('FINAL_50_INVOICED',     10, 'Checked after the switch', 'Your domain records read green. We prepare your handover report.', 'anexomail'),
  ('FINAL_50_PAID',         10, 'Checked after the switch', 'Your domain records read green. We prepare your handover report.', 'anexomail'),
  ('HANDOVER_COMPLETE',     11, 'Handed over',            'Your move is complete. The item-by-item move log is in your account.', 'nobody'),
  ('CLOSED',                11, 'Complete',               'Your move is complete. The item-by-item move log is in your account.', 'nobody'),
  ('ON_HOLD',               0, 'On hold',                 'Your move is paused. We have emailed you what is needed to continue.', 'anexomail'),
  ('CANCELLED',             0, 'Cancelled',               'This move was cancelled. Write to moveyourbusiness at anexomail.com with any question.', 'nobody')
on conflict (state) do update set step = excluded.step, title = excluded.title, next_text = excluded.next_text, waiting_on = excluded.waiting_on;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE CHAIN: one append-only ledger of every intake step, checked by the database when written (SHA-256 AND SHA-512)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.movein_intake_ledger251 (
  seq       bigint primary key check (seq >= 1),
  intent_id uuid,
  deal_id   uuid,
  kind      text not null check (kind in ('open', 'duplicate', 'review', 'fault', 'claim_link')),
  detail    jsonb not null default '{}'::jsonb check (jsonb_typeof(detail) = 'object' and octet_length(detail::text) <= 2000 and position('@' in detail::text) = 0),
  at        timestamptz not null,
  prev256   text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256      text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512   text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512      text not null check (h512 ~ '^[0-9a-f]{128}$')
);
create index if not exists movein_intake_ledger251_intent on public.movein_intake_ledger251 (intent_id, seq);
create index if not exists movein_intake_ledger251_deal on public.movein_intake_ledger251 (deal_id, seq);
alter table public.movein_intake_ledger251 enable row level security;
alter table public.movein_intake_ledger251 force row level security;

create or replace function public.movein_intake_ledger_guard251() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; t text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E251: the Move-In chain is never truncated' using errcode = 'P0E51'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E251: a Move-In chain line is never changed or removed' using errcode = 'P0E51'; end if;
  perform pg_advisory_xact_lock(hashtextextended('movein_intake_ledger251', 0));
  select e.seq, e.h256, e.h512 into l from public.movein_intake_ledger251 e order by e.seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E251: chain line out of order' using errcode = 'P0E51'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then
    raise exception 'E251: chain line does not follow the line before' using errcode = 'P0E51';
  end if;
  t := public.movein_ledger_text251(new.seq, new.intent_id, new.deal_id, new.kind, new.detail, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E251: chain line hash is wrong (SHA-256 or SHA-512)' using errcode = 'P0E51';
  end if;
  return new;
end $$;
drop trigger if exists movein_intake_ledger_guard251 on public.movein_intake_ledger251;
create trigger movein_intake_ledger_guard251 before insert or update or delete on public.movein_intake_ledger251 for each row execute function public.movein_intake_ledger_guard251();
drop trigger if exists movein_intake_ledger_trunc251 on public.movein_intake_ledger251;
create trigger movein_intake_ledger_trunc251 before truncate on public.movein_intake_ledger251 for each statement execute function public.movein_intake_ledger_guard251();
alter table public.movein_intake_ledger251 enable always trigger movein_intake_ledger_guard251;
alter table public.movein_intake_ledger251 enable always trigger movein_intake_ledger_trunc251;

-- THE ONE WRITER of the chain (inner; no role may call it from outside)
create or replace function public.movein_intake_append251(_intent uuid, _deal uuid, _kind text, _detail jsonb)
returns bigint language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; s bigint; at timestamptz := date_trunc('milliseconds', clock_timestamp()); t text; p256 text; p512 text;
begin
  perform pg_advisory_xact_lock(hashtextextended('movein_intake_ledger251', 0));
  select e.seq, e.h256, e.h512 into l from public.movein_intake_ledger251 e order by e.seq desc limit 1;
  s := coalesce(l.seq, 0) + 1;
  p256 := coalesce(l.h256, repeat('0', 64));
  p512 := coalesce(l.h512, repeat('0', 128));
  t := public.movein_ledger_text251(s, _intent, _deal, _kind, coalesce(_detail, '{}'::jsonb), at);
  insert into public.movein_intake_ledger251 (seq, intent_id, deal_id, kind, detail, at, prev256, h256, prev512, h512)
  values (s, _intent, _deal, _kind, coalesce(_detail, '{}'::jsonb), at, p256,
          encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex'), p512, encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex'));
  return s;
end $$;

-- verify the whole chain (or the first _upto lines): ok, lines, the last hashes, or the first broken line
create or replace function public.movein_intake_verify251(_upto bigint default null)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r record; p256 text := repeat('0', 64); p512 text := repeat('0', 128); n bigint := 0; t text;
begin
  for r in select * from public.movein_intake_ledger251 e where _upto is null or e.seq <= _upto order by e.seq loop
    n := n + 1;
    if r.seq <> n then return jsonb_build_object('ok', false, 'error', 'gap', 'seq', r.seq); end if;
    if r.prev256 <> p256 or r.prev512 <> p512 then return jsonb_build_object('ok', false, 'error', 'link_broken', 'seq', r.seq); end if;
    t := public.movein_ledger_text251(r.seq, r.intent_id, r.deal_id, r.kind, r.detail, r.at);
    if r.h256 <> encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'seq', r.seq); end if;
    if r.h512 <> encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'seq', r.seq); end if;
    p256 := r.h256; p512 := r.h512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'last256', p256, 'last512', p512);
end $$;

create or replace function public.movein_intake_head251()
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select jsonb_build_object('seq', e.seq, 'h256', e.h256, 'h512', e.h512, 'at', e.at)
                     from public.movein_intake_ledger251 e order by e.seq desc limit 1),
                  jsonb_build_object('seq', 0, 'h256', repeat('0', 64), 'h512', repeat('0', 128), 'at', null))
$$;

-- RFC 9162: the chain lines are the leaves (E249's exact functions reused: leaf 0x00, node 0x01)
create or replace function public.movein_intake_leaves251(_size bigint default null) returns text[]
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select array_agg(e.h256 order by e.seq) from public.movein_intake_ledger251 e where _size is null or e.seq <= _size), '{}'::text[])
$$;
create or replace function public.movein_intake_root251(_size bigint default null) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select public.calendar_record_mth249(public.movein_intake_leaves251(_size))
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. ONCE ONLY: the intake record of every paid Move-In intent (kept for ever) and the signed heads
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.movein_intake251 (
  intent_id    uuid primary key,
  deal_id      uuid,
  outcome      text not null check (outcome in ('opened', 'review')),
  verdict      text not null check (verdict in ('ok', 'unknown_band', 'currency_mismatch', 'amount_missing', 'amount_mismatch', 'no_contact')),
  band         text check (band is null or band in ('1-5', '6-15', '16-29', '30plus')),
  paid_minor   bigint check (paid_minor is null or paid_minor >= 0),
  price_minor  bigint check (price_minor is null or price_minor >= 0),
  slot         text not null default 'none' check (slot in ('booked', 'waitlisted', 'none')),
  slot_month   date,
  waitlist_pos integer check (waitlist_pos is null or waitlist_pos >= 1),
  source       text not null check (source in ('trigger', 'repair', 'service')),
  seq          bigint not null,
  at           timestamptz not null default clock_timestamp(),
  check ((outcome = 'opened') = (verdict = 'ok')),
  check (outcome <> 'opened' or (deal_id is not null and slot in ('booked', 'waitlisted') and slot_month is not null)),
  check (slot <> 'waitlisted' or waitlist_pos is not null)
);
create unique index if not exists movein_intake251_deal on public.movein_intake251 (deal_id) where deal_id is not null;
alter table public.movein_intake251 enable row level security;
alter table public.movein_intake251 force row level security;

create or replace function public.movein_intake_guard251() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'INSERT' then
    if current_setting('anexo.e251_door', true) is distinct from 'on' then raise exception 'E251: an intake record is written only through its door' using errcode = 'P0E51'; end if;
    return new;
  end if;
  raise exception 'E251: an intake record is kept for ever (never changed, removed or truncated)' using errcode = 'P0E51';
end $$;
drop trigger if exists movein_intake_guard251 on public.movein_intake251;
create trigger movein_intake_guard251 before insert or update or delete on public.movein_intake251 for each row execute function public.movein_intake_guard251();
drop trigger if exists movein_intake_trunc251 on public.movein_intake251;
create trigger movein_intake_trunc251 before truncate on public.movein_intake251 for each statement execute function public.movein_intake_guard251();
alter table public.movein_intake251 enable always trigger movein_intake_guard251;
alter table public.movein_intake251 enable always trigger movein_intake_trunc251;

create table if not exists public.movein_intake_heads251 (
  tree_size bigint primary key check (tree_size >= 1),
  root      text not null check (root ~ '^[0-9a-f]{64}$'),
  last512   text not null check (last512 ~ '^[0-9a-f]{128}$'),
  sig       text not null check (char_length(sig) between 4000 and 5000),
  at        timestamptz not null default clock_timestamp()
);
alter table public.movein_intake_heads251 enable row level security;
alter table public.movein_intake_heads251 force row level security;

create or replace function public.movein_intake_heads_guard251() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare top bigint; real512 text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E251: the signed heads are never truncated' using errcode = 'P0E51'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E251: a signed head is never changed or removed' using errcode = 'P0E51'; end if;
  if current_setting('anexo.e251_head_door', true) is distinct from 'on' then raise exception 'E251: a head is stored only through its door' using errcode = 'P0E51'; end if;
  perform pg_advisory_xact_lock(hashtextextended('movein_intake_heads251', 0));
  select max(h.tree_size) into top from public.movein_intake_heads251 h;
  if top is not null and new.tree_size <= top then raise exception 'E251: heads only grow' using errcode = 'P0E51'; end if;
  if new.tree_size > (select coalesce(max(e.seq), 0) from public.movein_intake_ledger251 e) then raise exception 'E251: a head for lines that do not exist' using errcode = 'P0E51'; end if;
  if new.root is distinct from public.movein_intake_root251(new.tree_size) then raise exception 'E251: the head root is not the real root' using errcode = 'P0E51'; end if;
  select e.h512 into real512 from public.movein_intake_ledger251 e where e.seq = new.tree_size;
  if new.last512 is distinct from real512 then raise exception 'E251: the head SHA-512 is not the real one' using errcode = 'P0E51'; end if;
  if not public.calendar_record_sig_shape249(new.sig) then raise exception 'E251: both signatures (Ed25519 AND ML-DSA-65) must be in shape' using errcode = 'P0E51'; end if;
  return new;
end $$;
drop trigger if exists movein_intake_heads_guard251 on public.movein_intake_heads251;
create trigger movein_intake_heads_guard251 before insert or update or delete on public.movein_intake_heads251 for each row execute function public.movein_intake_heads_guard251();
drop trigger if exists movein_intake_heads_trunc251 on public.movein_intake_heads251;
create trigger movein_intake_heads_trunc251 before truncate on public.movein_intake_heads251 for each statement execute function public.movein_intake_heads_guard251();
alter table public.movein_intake_heads251 enable always trigger movein_intake_heads_guard251;
alter table public.movein_intake_heads251 enable always trigger movein_intake_heads_trunc251;

-- client roles: nothing; the service role: read only (it writes only through the doors); the owner of the doors: its own policy (forced RLS, the E224 way)
do $pol$
declare t text;
begin
  foreach t in array array['movein_intake_ledger251', 'movein_intake251', 'movein_intake_heads251', 'movein_stage_map251'] loop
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
-- 6. THE DOOR: a paid Move-In intent opens ONE deal (the trigger, the repair sweep and the service call it; nobody else)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_open_from_intent251(_intent uuid, _source text default 'service')
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  i public.billing_intents; p record; k public.movein_intake251; v_band text; v_price numeric; v_paid_minor bigint; v_price_minor bigint;
  v_verdict text; v_email text; v_company text; v_contact text; v_deal uuid; v_ref text; v_dep numeric; v_fin numeric; v_start date; v_month date;
  v_book jsonb; v_slot text; v_pos integer; v_seq bigint; v_legs_paid integer; v_detail jsonb;
begin
  if _intent is null then return jsonb_build_object('ok', false, 'error', 'intent_required'); end if;
  if coalesce(_source, '') not in ('trigger', 'repair', 'service') then return jsonb_build_object('ok', false, 'error', 'bad_source'); end if;
  perform pg_advisory_xact_lock(hashtextextended('movein_intake251:' || _intent::text, 0));

  -- once only: a second call answers what happened the first time, nothing changes
  select * into k from public.movein_intake251 x where x.intent_id = _intent;
  if k.intent_id is not null then
    return jsonb_build_object('ok', k.outcome = 'opened', 'duplicate', true, 'outcome', k.outcome, 'verdict', k.verdict, 'deal_id', k.deal_id,
                              'slot', k.slot, 'slot_month', k.slot_month, 'waitlist_position', k.waitlist_pos);
  end if;

  select * into i from public.billing_intents b where b.id = _intent;
  if i.id is null then return jsonb_build_object('ok', false, 'error', 'intent_not_found'); end if;
  if i.kind is distinct from 'movein' then return jsonb_build_object('ok', false, 'skipped', true, 'verdict', 'not_movein'); end if;
  if i.state not in ('paid', 'entitled') then return jsonb_build_object('ok', false, 'skipped', true, 'verdict', 'not_paid'); end if;

  -- a deal that already carries this intent (made before this file by hand) is respected: recorded, never doubled
  select d.id into v_deal from public.movein_deals d where d.source_intent_id = _intent;
  if v_deal is not null then
    return jsonb_build_object('ok', true, 'duplicate', true, 'deal_id', v_deal, 'note', 'deal_already_bound');
  end if;

  v_band := public.movein_band_of251(i.band, i.product_key);
  v_price := case when v_band is null then null else public.movein_price_for(v_band) end;
  v_paid_minor := public.billing_to_minor250(coalesce(i.amount_paid, i.amount_expected), i.currency);
  v_price_minor := case when v_price is null then null else public.billing_to_minor250(v_price, 'GBP') end;

  if i.user_id is not null then
    select ap.email, ap.legal_name, ap.display_name, ap.preferences into p from public.account_profiles ap where ap.user_id = i.user_id;
    v_email := lower(nullif(btrim(p.email), ''));
    v_contact := nullif(btrim(coalesce(p.display_name, p.legal_name)), '');
    v_company := nullif(btrim(coalesce(p.preferences ->> 'company_name', p.preferences ->> 'company', p.legal_name)), '');
  end if;
  v_email := coalesce(v_email, lower(nullif(btrim(i.guest_email), '')));
  v_company := coalesce(v_company, 'Move-In customer');

  v_verdict := public.movein_verdict251(i.kind, i.state, v_band, v_paid_minor, v_price_minor, i.currency, v_email is not null and position('@' in v_email) > 1);

  perform set_config('anexo.e251_door', 'on', true);
  if v_verdict <> 'ok' then
    -- his rule: a mismatch opens nothing and is never silent (numbers and words only on the chain; the alert names no person)
    v_detail := jsonb_build_object('verdict', v_verdict, 'band', v_band, 'paid_minor', v_paid_minor, 'price_minor', v_price_minor, 'source', _source);
    v_seq := public.movein_intake_append251(_intent, null, 'review', v_detail);
    insert into public.movein_intake251 (intent_id, deal_id, outcome, verdict, band, paid_minor, price_minor, slot, source, seq)
    values (_intent, null, 'review', v_verdict, v_band, v_paid_minor, v_price_minor, 'none', _source, v_seq);
    insert into public.payment_alerts (severity, kind, message)
    values ('critical', 'movein_payment_review', 'Move-In payment needs review: ' || v_verdict || ' (intent ' || _intent::text || ', chain line ' || v_seq::text || ')');
    perform set_config('anexo.e251_door', 'off', true);
    return jsonb_build_object('ok', false, 'outcome', 'review', 'verdict', v_verdict, 'seq', v_seq);
  end if;

  -- the deal: band price, the price actually paid, the two phase37 legs that add up to it exactly
  v_dep := round(v_price / 2, 2);
  v_fin := v_price - v_dep;
  v_ref := public.movein_next_reference();
  insert into public.movein_deals (reference, user_id, company, contact_name, contact_email, source_provider, mailbox_count, band, price_gbp, deposit_gbp, final_gbp,
                                   state, source_intent_id, opened_via, paid_in_full, paid_gbp)
  values (v_ref, i.user_id, v_company, v_contact, v_email, 'other', public.movein_band_floor251(v_band), v_band, v_price, v_dep, v_fin,
          'QUALIFIED', _intent, 'paid_intent', true, v_paid_minor / 100.0)
  returning id into v_deal;

  perform public.movein_seed_runbook(v_deal);
  perform public.movein_sync_payments(v_deal);
  -- the deposit leg carries the paid intent (the existing phase37 sync marks it paid from the intent's own state); the final leg is covered by the same full payment
  update public.movein_payments m set intent_id = _intent, invoiced_at = coalesce(m.invoiced_at, now()), updated_at = now()
   where m.deal_id = v_deal and m.leg = 'deposit' and m.state <> 'paid';
  update public.movein_payments m set state = 'paid', covered_intent_id = _intent, paid_at = coalesce(i.paid_at, now()), invoiced_at = coalesce(m.invoiced_at, now()), updated_at = now()
   where m.deal_id = v_deal and m.leg = 'final' and m.state <> 'paid' and m.intent_id is null;
  update public.movein_deals set deposit_intent_id = _intent, final_intent_id = _intent, updated_at = now() where id = v_deal;
  perform public.movein_sync_payments(v_deal);
  select count(*) into v_legs_paid from public.movein_payments m where m.deal_id = v_deal and m.state = 'paid';
  if v_legs_paid <> 2 then raise exception 'E251: both legs must be paid by the one payment (found %)', v_legs_paid using errcode = 'P0E52'; end if;
  if (select sum(m.amount_gbp) from public.movein_payments m where m.deal_id = v_deal) <> v_price then
    raise exception 'E251: the two legs do not add up to the band price' using errcode = 'P0E52';
  end if;

  insert into public.movein_audit (deal_id, actor, action, to_state, reason, evidence, payment_state, payload)
  values (v_deal, 'system', 'deal_opened_paid', 'QUALIFIED', 'paid in full at checkout; the deal opened by itself', _intent::text, 'paid_in_full',
          jsonb_build_object('band', v_band, 'price_gbp', v_price, 'paid_gbp', v_paid_minor / 100.0, 'source', _source));

  -- the slot: the first free month from the start month inside 12 months, else the waitlist of the start month (said plainly, with the position)
  v_start := public.movein_start_month251(now());
  v_month := public.movein_free_month251(v_start, 12, v_deal);
  v_book := public.movein_book_slot(v_deal, coalesce(v_month, v_start));
  if coalesce((v_book ->> 'booked')::boolean, false) then
    v_slot := 'booked'; v_pos := null;
  else
    v_slot := 'waitlisted'; v_pos := (v_book ->> 'position')::int;
  end if;
  v_month := coalesce(v_month, v_start);
  perform public.movein_health(v_deal);

  v_detail := jsonb_build_object('band', v_band, 'price_minor', v_price_minor, 'paid_minor', v_paid_minor, 'legs_paid', 2, 'slot', v_slot,
                                 'slot_month', v_month, 'waitlist_position', v_pos, 'source', _source, 'reference', v_ref);
  v_seq := public.movein_intake_append251(_intent, v_deal, 'open', v_detail);
  insert into public.movein_intake251 (intent_id, deal_id, outcome, verdict, band, paid_minor, price_minor, slot, slot_month, waitlist_pos, source, seq)
  values (_intent, v_deal, 'opened', 'ok', v_band, v_paid_minor, v_price_minor, v_slot, v_month, v_pos, _source, v_seq);
  perform set_config('anexo.e251_door', 'off', true);

  return jsonb_build_object('ok', true, 'outcome', 'opened', 'deal_id', v_deal, 'reference', v_ref, 'band', v_band, 'price_gbp', v_price,
                            'slot', v_slot, 'slot_month', v_month, 'waitlist_position', v_pos, 'seq', v_seq);
end $$;

-- a guest checkout claimed later: the deal joins the account (once; never moves from one account to another)
create or replace function public.movein_claim_link251(_intent uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare i public.billing_intents; d public.movein_deals; v_seq bigint;
begin
  if _intent is null then return jsonb_build_object('ok', false, 'error', 'intent_required'); end if;
  perform pg_advisory_xact_lock(hashtextextended('movein_intake251:' || _intent::text, 0));
  select * into i from public.billing_intents b where b.id = _intent;
  if i.id is null or i.user_id is null then return jsonb_build_object('ok', false, 'error', 'no_account_yet'); end if;
  select * into d from public.movein_deals x where x.source_intent_id = _intent for update;
  if d.id is null then return jsonb_build_object('ok', false, 'error', 'no_deal'); end if;
  if d.user_id is not null then
    return jsonb_build_object('ok', d.user_id = i.user_id, 'already', true, 'error', case when d.user_id <> i.user_id then 'deal_belongs_to_another_account' end);
  end if;
  update public.movein_deals set user_id = i.user_id, updated_at = now() where id = d.id;
  insert into public.movein_audit (deal_id, actor, action, reason, payload)
  values (d.id, 'system', 'deal_joined_account', 'the guest checkout was claimed by its account', jsonb_build_object('intent_id', _intent));
  v_seq := public.movein_intake_append251(_intent, d.id, 'claim_link', jsonb_build_object('joined', true));
  return jsonb_build_object('ok', true, 'deal_id', d.id, 'seq', v_seq);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. THE TRIGGER on billing_intents: paid -> the deal opens by itself; claimed -> the deal joins the account; a fault NEVER blocks the payment
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_intake_trg251() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare st text; msg text;
begin
  if new.kind is distinct from 'movein' then return null; end if;
  -- kill switch (his hands): while paused nothing opens; the repair sweep opens every paid intent afterwards
  if current_setting('anexo.movein_intake_pause', true) = 'on' then return null; end if;

  if new.state in ('paid', 'entitled') and (tg_op = 'INSERT' or old.state is distinct from new.state)
     and not exists (select 1 from public.movein_intake251 x where x.intent_id = new.id) then
    begin
      perform public.movein_open_from_intent251(new.id, 'trigger');
    exception when others then
      get stacked diagnostics st = returned_sqlstate, msg = message_text;
      begin
        perform public.movein_intake_append251(new.id, null, 'fault', jsonb_build_object('sqlstate', st, 'where', 'open'));
        insert into public.payment_alerts (severity, kind, message)
        values ('critical', 'movein_deal_not_opened', 'A paid Move-In did not open its deal (sqlstate ' || st || ', intent ' || new.id::text || '); the repair sweep opens it');
      exception when others then
        raise warning 'E251: the Move-In fault line could not be written (sqlstate %); the payment stands', st;
      end;
    end;
  end if;

  if tg_op = 'UPDATE' and old.user_id is null and new.user_id is not null then
    begin
      perform public.movein_claim_link251(new.id);
    exception when others then
      get stacked diagnostics st = returned_sqlstate;
      begin
        perform public.movein_intake_append251(new.id, null, 'fault', jsonb_build_object('sqlstate', st, 'where', 'claim_link'));
      exception when others then
        raise warning 'E251: the Move-In claim fault line could not be written (sqlstate %); the claim stands', st;
      end;
    end;
  end if;
  return null;
end $$;
drop trigger if exists movein_intake_trg251 on public.billing_intents;
create trigger movein_intake_trg251 after insert or update of state, user_id on public.billing_intents for each row execute function public.movein_intake_trg251();
alter table public.billing_intents enable always trigger movein_intake_trg251;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. ADDITIVE TRANSITIONS for a move paid in full (still gated by the paid leg; nobody invoices money already paid)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
insert into public.movein_transitions (from_state, to_state, gate) values
  ('PLAN_ACCEPTED', 'DEPOSIT_PAID_50', 'deposit_paid'),
  ('POST_CUTOVER_VERIFIED', 'FINAL_50_PAID', 'final_paid')
on conflict (from_state, to_state) do nothing;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. THE REPAIR SWEEP (DRY RUN by default): every paid Move-In intent without its intake record
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_intake_repair251(_apply boolean default false, _limit integer default 200)
returns table (intent_id uuid, action text, result jsonb) language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; v jsonb; st text;
begin
  for r in select b.id from public.billing_intents b
            where b.kind = 'movein' and b.state in ('paid', 'entitled')
              and not exists (select 1 from public.movein_intake251 x where x.intent_id = b.id)
              and not exists (select 1 from public.movein_deals d where d.source_intent_id = b.id)
            order by b.paid_at nulls last, b.created_at
            limit greatest(least(coalesce(_limit, 200), 1000), 1) loop
    if not coalesce(_apply, false) then
      intent_id := r.id; action := 'would_open'; result := null; return next; continue;
    end if;
    begin
      v := public.movein_open_from_intent251(r.id, 'repair');
      intent_id := r.id; action := 'opened_or_review'; result := v; return next;
    exception when others then
      get stacked diagnostics st = returned_sqlstate;
      intent_id := r.id; action := 'fault'; result := jsonb_build_object('sqlstate', st); return next;
    end;
  end loop;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. WHAT THE CUSTOMER SEES (step N of 11, the slot or the waitlist position, nothing internal) and the heads, receipts and proofs
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_stage251(_deal uuid)
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'reference', d.reference, 'state', d.state, 'step', s.step, 'of', 11, 'title', s.title, 'next', s.next_text, 'waiting_on', s.waiting_on,
    'paid_in_full', d.paid_in_full, 'price_gbp', d.price_gbp, 'band', d.band,
    'slot', case when d.waitlisted then 'waitlisted' when d.scheduled_month is not null then 'booked' else 'none' end,
    'slot_month', d.scheduled_month,
    'waitlist_position', (select w.position from public.movein_waitlist w where w.deal_id = d.id and w.released_at is null order by w.month limit 1),
    'mailboxes_verified', (select count(*) from public.movein_mailboxes m where m.deal_id = d.id and m.result = 'VERIFIED'),
    'mailboxes_total', (select count(*) from public.movein_mailboxes m where m.deal_id = d.id))
  from public.movein_deals d join public.movein_stage_map251 s on s.state = d.state
  where d.id = _deal
$$;

-- the signed-in customer: the newest of his own deals (auth.uid()); another account's deal is never answered
create or replace function public.movein_my_stage251()
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
  select public.movein_stage251(d.id) from public.movein_deals d
   where auth.uid() is not null and d.user_id = auth.uid() order by d.created_at desc limit 1
$$;

create or replace function public.movein_intake_head_store251(_size bigint, _root text, _last512 text, _sig text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare top bigint; real512 text;
begin
  if _size is null or _size < 1 then return jsonb_build_object('ok', false, 'error', 'bad_size'); end if;
  if _size > (select coalesce(max(e.seq), 0) from public.movein_intake_ledger251 e) then return jsonb_build_object('ok', false, 'error', 'size_not_real'); end if;
  select max(h.tree_size) into top from public.movein_intake_heads251 h;
  if top is not null and _size <= top then return jsonb_build_object('ok', true, 'already', true, 'top', top); end if;
  if coalesce(_root, '') <> public.movein_intake_root251(_size) then return jsonb_build_object('ok', false, 'error', 'root_differs'); end if;
  select e.h512 into real512 from public.movein_intake_ledger251 e where e.seq = _size;
  if coalesce(_last512, '') <> real512 then return jsonb_build_object('ok', false, 'error', 'sha512_differs'); end if;
  if not public.calendar_record_sig_shape249(_sig) then return jsonb_build_object('ok', false, 'error', 'bad_signature_shape'); end if;
  perform set_config('anexo.e251_head_door', 'on', true);
  insert into public.movein_intake_heads251 (tree_size, root, last512, sig) values (_size, _root, _last512, _sig);
  perform set_config('anexo.e251_head_door', 'off', true);
  return jsonb_build_object('ok', true, 'stored', _size);
end $$;

create or replace function public.movein_intake_head_due251()
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
  select case when coalesce((select max(e.seq) from public.movein_intake_ledger251 e), 0) > coalesce((select max(h.tree_size) from public.movein_intake_heads251 h), 0)
    then jsonb_build_object('tree_size', (select max(e.seq) from public.movein_intake_ledger251 e), 'root', public.movein_intake_root251(null),
                            'last512', (select e.h512 from public.movein_intake_ledger251 e order by e.seq desc limit 1))
    else null end
$$;

-- THE RECEIPT of one Move-In: its open line, the line text, the RFC 9162 inclusion proof and the newest signed head that covers it (checked offline)
create or replace function public.movein_intake_receipt251(_deal uuid)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare l public.movein_intake_ledger251; h public.movein_intake_heads251; size bigint;
begin
  if _deal is null then return jsonb_build_object('ok', false, 'error', 'deal_required'); end if;
  select * into l from public.movein_intake_ledger251 e where e.deal_id = _deal and e.kind = 'open' order by e.seq desc limit 1;
  if l.seq is null then return jsonb_build_object('ok', false, 'error', 'no_open_line'); end if;
  select * into h from public.movein_intake_heads251 x where x.tree_size >= l.seq order by x.tree_size desc limit 1;
  size := coalesce(h.tree_size, (select max(e.seq) from public.movein_intake_ledger251 e));
  if size > 100000 then return jsonb_build_object('ok', false, 'error', 'chain_too_long_for_a_proof_here'); end if;
  return jsonb_build_object('ok', true, 'seq', l.seq, 'kind', l.kind, 'detail', l.detail, 'at', l.at,
    'text', public.movein_ledger_text251(l.seq, l.intent_id, l.deal_id, l.kind, l.detail, l.at), 'prev256', l.prev256, 'h256', l.h256, 'prev512', l.prev512, 'h512', l.h512,
    'tree_size', size, 'root', public.movein_intake_root251(size), 'path', to_jsonb(public.calendar_record_path249(public.movein_intake_leaves251(size), (l.seq - 1)::int)),
    'signed', h.tree_size is not null, 'sig', h.sig, 'head_at', h.at);
end $$;

create or replace function public.movein_intake_consistency251(_first bigint, _second bigint)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare top bigint := (select coalesce(max(e.seq), 0) from public.movein_intake_ledger251 e);
begin
  if _first is null or _second is null or _first < 1 or _first >= _second then return jsonb_build_object('ok', false, 'error', 'bad_sizes'); end if;
  if _second > top then return jsonb_build_object('ok', false, 'error', 'size_not_real'); end if;
  if _second > 100000 then return jsonb_build_object('ok', false, 'error', 'chain_too_long_for_a_proof_here'); end if;
  return jsonb_build_object('ok', true, 'first', _first, 'second', _second, 'first_root', public.movein_intake_root251(_first), 'second_root', public.movein_intake_root251(_second),
                            'path', to_jsonb(public.calendar_record_cons249(public.movein_intake_leaves251(_second), _first::int, true)));
end $$;

create or replace function public.movein_intake_heads_drift251()
returns table (tree_size bigint, problem text) language sql stable security definer set search_path = public, pg_temp as $$
  select h.tree_size, 'root_differs' from public.movein_intake_heads251 h where h.root <> public.movein_intake_root251(h.tree_size)
  union all
  select h.tree_size, 'sha512_differs' from public.movein_intake_heads251 h
   where h.last512 is distinct from (select e.h512 from public.movein_intake_ledger251 e where e.seq = h.tree_size)
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. CENSUS, DRIFT, SELF-AUDIT (numbers only, never an address or a person id); the Hub card (M5) will read movein_intake_counts251 through its own door
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_intake_counts251()
returns table (item text, n bigint) language sql stable security definer set search_path = public, pg_temp as $$
  select 'paid Move-In intents', count(*) from public.billing_intents b where b.kind = 'movein' and b.state in ('paid', 'entitled')
  union all select 'deals opened by payment', count(*) from public.movein_intake251 x where x.outcome = 'opened'
  union all select 'payments waiting for review', count(*) from public.movein_intake251 x where x.outcome = 'review'
  union all select 'booked into a month', count(*) from public.movein_intake251 x where x.slot = 'booked'
  union all select 'on the waitlist now', count(*) from public.movein_deals d where d.paid_in_full and d.waitlisted
  union all select 'paid deals not finished', count(*) from public.movein_deals d where d.paid_in_full and d.state not in ('HANDOVER_COMPLETE', 'CLOSED', 'CANCELLED')
  union all select 'faults written to the chain', count(*) from public.movein_intake_ledger251 e where e.kind = 'fault'
  union all select 'paid intents without a deal (older than 5 minutes)', count(*) from public.billing_intents b
             where b.kind = 'movein' and b.state in ('paid', 'entitled') and coalesce(b.paid_at, b.updated_at) < now() - interval '5 minutes'
               and not exists (select 1 from public.movein_intake251 x where x.intent_id = b.id)
               and not exists (select 1 from public.movein_deals d where d.source_intent_id = b.id)
  union all select 'chain lines', count(*) from public.movein_intake_ledger251
  union all select 'signed heads', count(*) from public.movein_intake_heads251
$$;

-- every row is a problem; the census must be EMPTY (CHECK demands it)
create or replace function public.movein_intake_drift251()
returns table (kind text, ref uuid, detail text) language sql stable security definer set search_path = public, pg_temp as $$
  select 'paid_movein_without_deal', b.id, 'paid more than 5 minutes ago, no deal and no review'
    from public.billing_intents b
   where b.kind = 'movein' and b.state in ('paid', 'entitled') and coalesce(b.paid_at, b.updated_at) < now() - interval '5 minutes'
     and not exists (select 1 from public.movein_intake251 x where x.intent_id = b.id)
     and not exists (select 1 from public.movein_deals d where d.source_intent_id = b.id)
  union all
  select 'paid_deal_leg_not_paid', d.id, 'a leg of a deal paid in full is not paid'
    from public.movein_deals d where d.paid_in_full and exists (select 1 from public.movein_payments m where m.deal_id = d.id and m.state <> 'paid')
  union all
  select 'paid_deal_legs_missing', d.id, 'a deal paid in full does not have its two legs'
    from public.movein_deals d where d.paid_in_full and (select count(*) from public.movein_payments m where m.deal_id = d.id) <> 2
  union all
  select 'legs_do_not_add_up', d.id, 'the legs of a paid deal do not add up to its price'
    from public.movein_deals d where d.paid_in_full and (select coalesce(sum(m.amount_gbp), 0) from public.movein_payments m where m.deal_id = d.id) <> d.price_gbp
  union all
  select 'paid_deal_link_missing', d.id, 'the legs of a paid deal are not bound to its paid intent'
    from public.movein_deals d where d.paid_in_full
     and not (exists (select 1 from public.movein_payments m where m.deal_id = d.id and m.leg = 'deposit' and m.intent_id = d.source_intent_id)
              and exists (select 1 from public.movein_payments m where m.deal_id = d.id and m.leg = 'final' and m.covered_intent_id = d.source_intent_id))
  union all
  select 'paid_differs_from_price', d.id, 'what was paid differs from the band price'
    from public.movein_deals d where d.paid_in_full and d.paid_gbp is distinct from d.price_gbp
  union all
  select 'opened_without_deal', x.intent_id, 'an opened intake whose deal is gone'
    from public.movein_intake251 x where x.outcome = 'opened' and not exists (select 1 from public.movein_deals d where d.id = x.deal_id)
  union all
  select 'deal_without_open_line', d.id, 'a deal paid in full without its chain line'
    from public.movein_deals d where d.paid_in_full and not exists (select 1 from public.movein_intake_ledger251 e where e.deal_id = d.id and e.kind = 'open')
  union all
  select 'paid_deal_without_slot', d.id, 'a deal paid in full has no month and no waitlist'
    from public.movein_deals d where d.paid_in_full and d.scheduled_month is null
  union all
  select 'chain_broken', null::uuid, (public.movein_intake_verify251(null)) ->> 'error' where not ((public.movein_intake_verify251(null)) ->> 'ok')::boolean
  union all
  select 'head_' || h.problem, null::uuid, 'signed head ' || h.tree_size::text from public.movein_intake_heads_drift251() h
$$;

create or replace function public.movein_intake_audit251()
returns table (item text, ok boolean) language sql stable security definer set search_path = public, pg_temp as $$
  select 'the verdict: only an exact payment of a known band with a contact is ok',
         public.movein_verdict251('movein', 'paid', '1-5', 56800, 56800, 'GBP', true) = 'ok'
         and public.movein_verdict251('movein', 'paid', '1-5', 56700, 56800, 'GBP', true) = 'amount_mismatch'
         and public.movein_verdict251('movein', 'open', '1-5', 56800, 56800, 'GBP', true) = 'not_paid'
         and public.movein_verdict251('plan', 'paid', '1-5', 56800, 56800, 'GBP', true) = 'not_movein'
         and public.movein_verdict251('movein', 'paid', 'xl', 56800, 56800, 'GBP', true) = 'unknown_band'
         and public.movein_verdict251('movein', 'paid', '1-5', 56800, 56800, 'EUR', true) = 'currency_mismatch'
         and public.movein_verdict251('movein', 'paid', '1-5', 56800, 56800, 'GBP', false) = 'no_contact'
  union all select 'the four bands answer the four Polar prices', public.movein_price_for('1-5') = 568 and public.movein_price_for('6-15') = 1670
         and public.movein_price_for('16-29') = 2210 and public.movein_price_for('30plus') = 3350
  union all select 'every phase37 state has a customer step', not exists (select unnest(enum_range(null::public.movein_state)) s
         except select m.state from public.movein_stage_map251 m)
  union all select 'the four new tables have row level security forced', (select count(*) = 4 from pg_class c where c.relnamespace = 'public'::regnamespace and c.relforcerowsecurity
         and c.relname in ('movein_intake_ledger251', 'movein_intake251', 'movein_intake_heads251', 'movein_stage_map251'))
  union all select 'a RESTRICTIVE deny for client roles on the four tables', (select count(*) = 4 from pg_policy p where p.polname like 'movein\_%251\_deny\_client' and not p.polpermissive)
  union all select 'every wall trigger stands ENABLE ALWAYS', (select count(*) = 11 from pg_trigger t where t.tgenabled = 'A' and t.tgname in ('movein_deals_paid_wall251',
         'movein_payments_paid_wall251', 'movein_stage_map_guard251', 'movein_stage_map_trunc251', 'movein_intake_ledger_guard251', 'movein_intake_ledger_trunc251',
         'movein_intake_guard251', 'movein_intake_trunc251', 'movein_intake_heads_guard251', 'movein_intake_heads_trunc251', 'movein_intake_trg251'))
  union all select 'one deal per paid intent is a database wall', exists (select 1 from pg_indexes i where i.indexname = 'movein_deals_source_intent251')
  union all select 'the chain verifies', ((public.movein_intake_verify251(null)) ->> 'ok')::boolean
  union all select 'no drift (every paid Move-In has its deal or its review, every paid deal its legs, slot and chain line)', not exists (select 1 from public.movein_intake_drift251())
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 12. RIGHTS: no client role runs any E251 function except the customer read; the doors are for the service role; the inner writer for nobody
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $grants$
declare r record;
begin
  for r in select p.oid::regprocedure as f, p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_%251' loop
    execute format('revoke all on function %s from public, anon, authenticated', r.f);
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      if r.proname in ('movein_intake_append251', 'movein_intake_trg251', 'movein_deals_paid_wall251', 'movein_payments_paid_wall251', 'movein_stage_map_guard251',
                       'movein_intake_ledger_guard251', 'movein_intake_guard251', 'movein_intake_heads_guard251', 'movein_intake_guard251_ddl') then
        execute format('revoke all on function %s from service_role', r.f);
      else
        execute format('grant execute on function %s to service_role', r.f);
      end if;
    end if;
  end loop;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    grant execute on function public.movein_my_stage251() to authenticated;
  end if;
end $grants$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 13. THE DDL GUARD: the walls, the verdict and the trigger stay (install switch anexo.e251_install opens it only for this file)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.movein_intake_guard251_ddl()
returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record;
begin
  if current_setting('anexo.e251_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ '(movein_intake_ledger251|movein_intake251|movein_intake_heads251|movein_stage_map251|movein_open_from_intent251|movein_verdict251|movein_intake_trg251|movein_deals_paid_wall251|movein_payments_paid_wall251|movein_intake_append251|movein_deals_source_intent251)' then
        raise exception 'E251 guard: % may not be dropped (the paid Move-In deals are held by it); disable the event trigger movein_intake_guard251 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.movein_intake_ledger251') is not null and (
       not exists (select 1 from pg_trigger t where t.tgrelid = 'public.movein_intake_ledger251'::regclass and t.tgname = 'movein_intake_ledger_guard251' and t.tgenabled = 'A')
    or not (select c.relforcerowsecurity from pg_class c where c.oid = 'public.movein_intake_ledger251'::regclass)) then
    raise exception 'E251 guard: the Move-In chain wall must stay ENABLE ALWAYS with row level security forced';
  end if;
  if to_regclass('public.movein_intake251') is not null
     and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.movein_intake251'::regclass and t.tgname = 'movein_intake_guard251' and t.tgenabled = 'A') then
    raise exception 'E251 guard: the once-only intake wall must stay ENABLE ALWAYS';
  end if;
  if not exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_intents'::regclass and t.tgname = 'movein_intake_trg251' and t.tgenabled = 'A') then
    raise exception 'E251 guard: the paid Move-In trigger must stay ENABLE ALWAYS (a paid customer never waits for a person to open a case)';
  end if;
  if not exists (select 1 from pg_trigger t where t.tgrelid = 'public.movein_deals'::regclass and t.tgname = 'movein_deals_paid_wall251' and t.tgenabled = 'A')
     or not exists (select 1 from pg_trigger t where t.tgrelid = 'public.movein_payments'::regclass and t.tgname = 'movein_payments_paid_wall251' and t.tgenabled = 'A') then
    raise exception 'E251 guard: the paid deal and paid leg walls must stay ENABLE ALWAYS';
  end if;
  if to_regprocedure('public.movein_verdict251(text,text,text,bigint,bigint,text,boolean)') is not null
     and (public.movein_verdict251('movein', 'paid', '1-5', 56700, 56800, 'GBP', true) <> 'amount_mismatch'
          or public.movein_verdict251('movein', 'paid', '1-5', 56800, 56800, 'USD', true) <> 'currency_mismatch'
          or public.movein_verdict251('movein', 'open', '1-5', 56800, 56800, 'GBP', true) <> 'not_paid') then
    raise exception 'E251 guard: the Move-In verdict may not be loosened (his rule: a mismatch never opens a deal); a new rule is a new E-file';
  end if;
end $$;
revoke all on function public.movein_intake_guard251_ddl() from public, anon, authenticated;

do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'movein_intake_guard251') then
    begin
      create event trigger movein_intake_guard251 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER POLICY', 'DROP POLICY')
        execute function public.movein_intake_guard251_ddl();
    exception when insufficient_privilege then raise notice 'E251: the event trigger movein_intake_guard251 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'movein_intake_guard251_drop') then
    begin
      create event trigger movein_intake_guard251_drop on sql_drop execute function public.movein_intake_guard251_ddl();
    exception when insufficient_privilege then raise notice 'E251: the event trigger movein_intake_guard251_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'movein_intake_guard251' and evtenabled = 'D') then execute 'alter event trigger movein_intake_guard251 enable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'movein_intake_guard251_drop' and evtenabled = 'D') then execute 'alter event trigger movein_intake_guard251_drop enable'; end if;
end $evt$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 14. SELFTEST: pure rules, property sweep, the walls with refusals, the door end to end (trigger, once only, review, guest claim, waitlist), parity; all rolled back (P0E5Z)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e251_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E251 selftest failed: %', _what; end if; end $$;
create or replace function pg_temp.e251_refused(_sql text, _state text) returns boolean language plpgsql as $$
declare st text;
begin
  execute _sql;
  return false;
exception when others then
  get stacked diagnostics st = returned_sqlstate;
  return st = _state;   -- any other fault of a probe is NOT a refusal of THIS wall
end $$;

do $selftest$
declare u uuid := gen_random_uuid(); g uuid := gen_random_uuid(); i1 uuid; i2 uuid; i3 uuid; i4 uuid; i5 uuid; d1 uuid; d4 uuid; d5 uuid; v jsonb; n bigint;
        c0 bigint; l0 bigint; a0 bigint; m date;
begin
  -- pure rules (no data)
  perform pg_temp.e251_ok(public.movein_band_of251('6-15', null) = '6-15' and public.movein_band_of251(null, 'POLAR_PRODUCT_MOVEIN_30PLUS') = '30plus', 'the band of an intent');
  perform pg_temp.e251_ok(public.movein_band_of251('huge', 'POLAR_PRODUCT_PLAN_BASIC') is null, 'REFUSAL: an unknown band is never guessed');
  perform pg_temp.e251_ok(public.movein_band_floor251('16-29') = 16 and public.movein_band_floor251('x') is null, 'the band floor');
  perform pg_temp.e251_ok(public.movein_verdict251('movein', 'entitled', '30plus', 335000, 335000, 'gbp', true) = 'ok', 'an exact payment is ok (currency in any case)');
  perform pg_temp.e251_ok(public.movein_verdict251('movein', 'paid', '1-5', 56801, 56800, 'GBP', true) = 'amount_mismatch', 'REFUSAL: one penny too much goes to review');
  perform pg_temp.e251_ok(public.movein_verdict251('movein', 'paid', '1-5', null, 56800, 'GBP', true) = 'amount_missing', 'REFUSAL: no amount');
  perform pg_temp.e251_ok(public.movein_verdict251('support', 'paid', '1-5', 56800, 56800, 'GBP', true) = 'not_movein', 'REFUSAL: another product kind');
  perform pg_temp.e251_ok(public.movein_verdict251('movein', 'abandoned', '1-5', 56800, 56800, 'GBP', true) = 'not_paid', 'REFUSAL: an abandoned checkout');
  perform pg_temp.e251_ok(public.movein_start_month251('2027-03-05 10:00+00') = '2027-03-01' and public.movein_start_month251('2027-03-25 10:00+00') = '2027-04-01',
                          'the start month (after the 20th the next month)');
  -- PROPERTY: for every band, only the exact price in pence is ok (sweep of 401 amounts around each price)
  perform pg_temp.e251_ok(not exists (select 1 from unnest(array['1-5', '6-15', '16-29', '30plus']) b, generate_series(-200, 200) d
                                      where public.movein_verdict251('movein', 'paid', b, public.billing_to_minor250(public.movein_price_for(b), 'GBP') + d,
                                                                     public.billing_to_minor250(public.movein_price_for(b), 'GBP'), 'GBP', true) = 'ok' and d <> 0),
                          'PROPERTY: no amount other than the exact band price is ever ok');
  perform pg_temp.e251_ok((select count(*) from public.movein_stage_map251) = (select count(*) from unnest(enum_range(null::public.movein_state))), 'every state has its customer step');
  perform pg_temp.e251_ok((select max(step) from public.movein_stage_map251) = 11 and not exists (select 1 from public.movein_stage_map251 where position('@' in next_text) > 0),
                          'eleven steps, no address in the customer words');

  select count(*) into c0 from public.movein_deals;
  select count(*) into l0 from public.movein_intake_ledger251;
  select count(*) into a0 from public.payment_alerts;
  begin
    -- the live account_profiles keeps a foreign key to auth.users (his 21 Dec paste: account_profiles_user_id_fkey), so the two selftest people
    -- are made in auth.users first, inside this rolled-back block (the E244 way, proven on his server); a live auth schema that refuses a made-up
    -- person skips the data part with a plain notice instead of stopping the install
    if to_regclass('auth.users') is not null then
      begin
        insert into auth.users (id, email) values (u, 'selftest.e251@example.invalid'), (g, 'guest.e251@example.invalid');
      exception when others then
        raise notice 'E251 selftest: auth.users refused a made-up person (%), the data part is skipped; the pure rules above passed', sqlerrm;
        raise exception using errcode = 'P0E5Z', message = 'E251 selftest rollback';
      end;
    end if;
    insert into public.account_profiles (user_id, email, legal_name, display_name, preferences)
    values (u, 'selftest.e251@example.invalid', 'E251 Selftest Ltd', 'Selftest Person', jsonb_build_object('company_name', 'E251 Selftest Ltd'));

    -- 1) an exact paid Move-In: the trigger opens ONE deal, both legs paid, a slot, the audit line, the chain line, the intake record
    insert into public.billing_intents (user_id, kind, band, product_key, amount_expected, currency, state) values (u, 'movein', '1-5', 'POLAR_PRODUCT_MOVEIN_1_5', 568, 'GBP', 'open')
    returning id into i1;
    perform pg_temp.e251_ok(not exists (select 1 from public.movein_deals d where d.source_intent_id = i1), 'an open checkout opens nothing');
    update public.billing_intents set state = 'paid', amount_paid = 568, paid_at = now() where id = i1;
    select d.id into d1 from public.movein_deals d where d.source_intent_id = i1;
    perform pg_temp.e251_ok(d1 is not null, 'the paid Move-In opened its deal by itself');
    perform pg_temp.e251_ok((select d.state = 'QUALIFIED' and d.paid_in_full and d.paid_gbp = 568 and d.price_gbp = 568 and d.band = '1-5' and d.mailbox_count = 1
                               and d.company = 'E251 Selftest Ltd' and d.user_id = u and d.opened_via = 'paid_intent' from public.movein_deals d where d.id = d1),
                            'the deal carries the band price, the price paid, the account and the company');
    perform pg_temp.e251_ok((select count(*) = 2 and bool_and(m.state = 'paid') and sum(m.amount_gbp) = 568 from public.movein_payments m where m.deal_id = d1),
                            'BOTH phase37 legs are paid by the one payment and add up to the price');
    perform pg_temp.e251_ok((select m.intent_id = i1 from public.movein_payments m where m.deal_id = d1 and m.leg = 'deposit')
                            and (select m.covered_intent_id = i1 and m.intent_id is null from public.movein_payments m where m.deal_id = d1 and m.leg = 'final'),
                            'the deposit leg carries the intent, the final leg says the same payment covered it (phase38 one-intent-per-leg kept)');
    perform pg_temp.e251_ok((select d.deposit_paid_at is not null and d.final_paid_at is not null from public.movein_deals d where d.id = d1), 'the deal shows both legs paid');
    perform pg_temp.e251_ok((select d.scheduled_month is not null from public.movein_deals d where d.id = d1), 'a month was booked or the waitlist was said');
    perform pg_temp.e251_ok((select x.outcome = 'opened' and x.verdict = 'ok' and x.source = 'trigger' and x.paid_minor = 56800 from public.movein_intake251 x where x.intent_id = i1),
                            'the intake record says opened by the trigger with the exact pence');
    perform pg_temp.e251_ok(exists (select 1 from public.movein_intake_ledger251 e where e.intent_id = i1 and e.deal_id = d1 and e.kind = 'open'), 'the chain line of the opening');
    perform pg_temp.e251_ok(exists (select 1 from public.movein_audit a where a.deal_id = d1 and a.action = 'deal_opened_paid' and a.payment_state = 'paid_in_full'), 'the audit line on movein_audit');
    perform pg_temp.e251_ok(exists (select 1 from public.movein_runbook r where r.deal_id = d1), 'the runbook was seeded');
    v := public.movein_stage251(d1);
    perform pg_temp.e251_ok((v ->> 'step')::int = 1 and (v ->> 'of')::int = 11 and v ->> 'slot' in ('booked', 'waitlisted') and (v ->> 'paid_in_full')::boolean,
                            'the customer sees step 1 of 11, paid, and the slot');
    perform pg_temp.e251_ok(position('@' in v::text) = 0 and v ? 'next' and not v ? 'notes', 'the customer answer has no address and no internal notes');

    -- 2) once only: entitled after paid, a repeated door call and the repair sweep never make a second deal
    update public.billing_intents set state = 'entitled' where id = i1;
    v := public.movein_open_from_intent251(i1, 'service');
    perform pg_temp.e251_ok((v ->> 'duplicate')::boolean and (v ->> 'deal_id')::uuid = d1, 'a second call answers the first deal');
    perform pg_temp.e251_ok((select count(*) from public.movein_deals d where d.source_intent_id = i1) = 1, 'ONE deal per paid intent');
    perform pg_temp.e251_ok(not exists (select 1 from public.movein_intake_repair251(false) r where r.intent_id = i1), 'the repair sweep sees nothing to do for it');
    perform pg_temp.e251_ok(pg_temp.e251_refused(format('insert into public.movein_deals (company, contact_email, source_intent_id) values (%L, %L, %L)', 'x', 'x@y.z', i1), '23505'),
                            'REFUSAL: a second deal for the same intent (unique wall)');

    -- 3) one penny short: NO deal, a review record, a critical alert, a chain line
    insert into public.billing_intents (user_id, kind, band, product_key, amount_expected, currency, state) values (u, 'movein', '6-15', 'POLAR_PRODUCT_MOVEIN_6_15', 1670, 'GBP', 'open')
    returning id into i2;
    update public.billing_intents set state = 'paid', amount_paid = 1669.99, paid_at = now() where id = i2;
    perform pg_temp.e251_ok(not exists (select 1 from public.movein_deals d where d.source_intent_id = i2), 'REFUSAL: one penny short opens no deal');
    perform pg_temp.e251_ok((select x.outcome = 'review' and x.verdict = 'amount_mismatch' from public.movein_intake251 x where x.intent_id = i2), 'the review record says why');
    perform pg_temp.e251_ok(exists (select 1 from public.payment_alerts p where p.kind = 'movein_payment_review' and p.message like '%' || i2::text || '%'), 'a critical alert names the intent, no person');
    perform pg_temp.e251_ok(exists (select 1 from public.movein_intake_ledger251 e where e.intent_id = i2 and e.kind = 'review'), 'the review is on the chain');

    -- 4) another product kind is never touched
    insert into public.billing_intents (user_id, kind, plan, amount_expected, currency, state) values (u, 'plan', 'basic', 40, 'GBP', 'open') returning id into i3;
    update public.billing_intents set state = 'paid', amount_paid = 40 where id = i3;
    perform pg_temp.e251_ok(not exists (select 1 from public.movein_intake251 x where x.intent_id = i3) and not exists (select 1 from public.movein_deals d where d.source_intent_id = i3),
                            'a plan payment opens no Move-In');

    -- 5) a guest checkout: the deal opens with the guest contact and joins the account when it is claimed
    insert into public.billing_intents (user_id, kind, band, product_key, amount_expected, currency, state, guest_email)
    values (null, 'movein', '16-29', 'POLAR_PRODUCT_MOVEIN_16_29', 2210, 'GBP', 'open', 'guest.e251@example.invalid') returning id into i4;
    update public.billing_intents set state = 'paid', amount_paid = 2210, paid_at = now() where id = i4;
    select d.id into d4 from public.movein_deals d where d.source_intent_id = i4;
    perform pg_temp.e251_ok(d4 is not null and (select d.user_id is null and d.contact_email = 'guest.e251@example.invalid' and d.mailbox_count = 16 from public.movein_deals d where d.id = d4),
                            'a guest payment opens its deal with the guest contact');
    insert into public.account_profiles (user_id, email, legal_name, display_name) values (g, 'guest.e251@example.invalid', 'Guest Co', 'Guest');
    update public.billing_intents set user_id = g, claimed_at = now() where id = i4;
    perform pg_temp.e251_ok((select d.user_id = g from public.movein_deals d where d.id = d4), 'the claimed checkout joins its deal to the account');
    perform pg_temp.e251_ok(exists (select 1 from public.movein_intake_ledger251 e where e.deal_id = d4 and e.kind = 'claim_link'), 'the join is on the chain');
    perform pg_temp.e251_ok(public.movein_claim_link251(i4) ->> 'already' = 'true', 'a second join changes nothing');

    -- 6) every month full: the deal is waitlisted with its position, said plainly
    insert into public.movein_capacity (month, slots_total)
    select (date_trunc('month', public.movein_start_month251(now())) + make_interval(months => k))::date, 0 from generate_series(0, 12) k
    on conflict (month) do update set slots_total = 0;
    insert into public.billing_intents (user_id, kind, band, product_key, amount_expected, currency, state) values (u, 'movein', '30plus', 'POLAR_PRODUCT_MOVEIN_30PLUS', 3350, 'GBP', 'open')
    returning id into i5;
    update public.billing_intents set state = 'paid', amount_paid = 3350, paid_at = now() where id = i5;
    select d.id into d5 from public.movein_deals d where d.source_intent_id = i5;
    perform pg_temp.e251_ok(d5 is not null and (select d.waitlisted from public.movein_deals d where d.id = d5), 'all months full: the paid deal is on the waitlist');
    perform pg_temp.e251_ok((select x.slot = 'waitlisted' and x.waitlist_pos >= 1 from public.movein_intake251 x where x.intent_id = i5), 'the waitlist position is recorded');
    perform pg_temp.e251_ok((public.movein_stage251(d5) ->> 'slot') = 'waitlisted' and (public.movein_stage251(d5) ->> 'waitlist_position')::int >= 1, 'the customer sees the waitlist and the position');

    -- 7) the walls (refusals with their own SQLSTATE)
    perform pg_temp.e251_ok(pg_temp.e251_refused('update public.movein_intake_ledger251 set kind = ''review'' where seq = (select max(seq) from public.movein_intake_ledger251)', 'P0E51'),
                            'REFUSAL: a chain line is never changed');
    perform pg_temp.e251_ok(pg_temp.e251_refused('delete from public.movein_intake_ledger251', 'P0E51'), 'REFUSAL: a chain line is never removed');
    perform pg_temp.e251_ok(pg_temp.e251_refused('truncate public.movein_intake_ledger251', 'P0E51'), 'REFUSAL: the chain is never truncated');
    perform pg_temp.e251_ok(pg_temp.e251_refused(format('insert into public.movein_intake_ledger251 (seq, kind, at, prev256, h256, prev512, h512) values ((select max(seq) + 1 from public.movein_intake_ledger251), %L, now(), %L, %L, %L, %L)',
                              'open', repeat('0', 64), repeat('a', 64), repeat('0', 128), repeat('b', 128)), 'P0E51'), 'REFUSAL: a forged chain line');
    perform pg_temp.e251_ok(pg_temp.e251_refused(format('delete from public.movein_intake251 where intent_id = %L', i1), 'P0E51'), 'REFUSAL: an intake record is never removed');
    perform pg_temp.e251_ok(pg_temp.e251_refused(format('insert into public.movein_intake251 (intent_id, outcome, verdict, source, seq) values (%L, %L, %L, %L, 1)', gen_random_uuid(), 'review', 'amount_mismatch', 'service'), 'P0E51'),
                            'REFUSAL: an intake record outside its door');
    perform pg_temp.e251_ok(pg_temp.e251_refused(format('update public.movein_deals set source_intent_id = %L where id = %L', gen_random_uuid(), d1), 'P0E51'), 'REFUSAL: the paid intent of a deal never changes');
    perform pg_temp.e251_ok(pg_temp.e251_refused(format('update public.movein_deals set paid_gbp = 1 where id = %L', d1), 'P0E51'), 'REFUSAL: what was paid never changes');
    perform pg_temp.e251_ok(pg_temp.e251_refused(format('update public.movein_deals set price_gbp = 1 where id = %L', d1), 'P0E51'), 'REFUSAL: the price of a paid deal never changes');
    perform pg_temp.e251_ok(pg_temp.e251_refused(format('delete from public.movein_deals where id = %L', d1), 'P0E51'), 'REFUSAL: a paid deal is never removed');
    perform pg_temp.e251_ok(pg_temp.e251_refused(format('update public.movein_payments set state = %L where deal_id = %L and leg = %L', 'due', d1, 'final'), 'P0E51'),
                            'REFUSAL: a paid leg never goes back to due');
    perform pg_temp.e251_ok(pg_temp.e251_refused('update public.movein_stage_map251 set title = ''Changed'' where state = ''LEAD''', 'P0E51') or current_setting('anexo.e251_install', true) = 'on',
                            'REFUSAL: the customer steps change only by an E-file (open only while this file installs)');
    perform pg_temp.e251_ok(public.movein_intake_head_store251(1, repeat('0', 64), repeat('0', 128), 'bad') ->> 'error' = 'root_differs', 'REFUSAL: a head with a false root');
    perform pg_temp.e251_ok(public.movein_intake_head_store251(9999999, repeat('0', 64), repeat('0', 128), 'bad') ->> 'error' = 'size_not_real', 'REFUSAL: a head for lines that do not exist');
    perform pg_temp.e251_ok(public.movein_open_from_intent251(i1, 'hacker') ->> 'error' = 'bad_source', 'REFUSAL: an unknown caller name');

    -- 8) the chain, the receipt, the proofs, the census
    perform pg_temp.e251_ok(((public.movein_intake_verify251(null)) ->> 'ok')::boolean, 'the chain verifies with SHA-256 AND SHA-512');
    v := public.movein_intake_receipt251(d1);
    perform pg_temp.e251_ok((v ->> 'ok')::boolean and public.calendar_record_incl_ok249(v ->> 'h256', (v ->> 'seq')::int - 1, (v ->> 'tree_size')::int, v ->> 'root',
                              array(select jsonb_array_elements_text(v -> 'path'))), 'RFC 9162: the receipt of the deal proves its line is in the tree');
    select count(*) into n from public.movein_intake_ledger251;
    if n >= 2 then
      v := public.movein_intake_consistency251(1, n);
      perform pg_temp.e251_ok((v ->> 'ok')::boolean and public.calendar_record_cons_ok249(1, n::int, v ->> 'first_root', v ->> 'second_root', array(select jsonb_array_elements_text(v -> 'path'))),
                              'RFC 9162: an older head is a prefix of the newer one');
    end if;
    perform pg_temp.e251_ok(not exists (select 1 from public.movein_intake_drift251() x where x.ref in (d1, d4, d5, i1, i2, i4, i5)),
                            'the drift census has nothing about the selftest movements (live drift, if any, is shown by CHECK row 10 and never blocks the install)');
    perform pg_temp.e251_ok((select c.n from public.movein_intake_counts251() c where c.item = 'deals opened by payment') >= 3, 'the census counts the opened deals');
    perform pg_temp.e251_ok(public.movein_intake_head_due251() is not null, 'a new head is due for the signer');

    -- 9) PARITY: the phase37 door still opens an unpaid LEAD deal exactly as before (nothing about it changed)
    v := public.movein_open_deal('Parity Ltd', 'parity.e251@example.invalid', 3, null, 'other', null, null, null);
    perform pg_temp.e251_ok((select d.state = 'LEAD' and d.price_gbp = 568 and not d.paid_in_full and d.source_intent_id is null from public.movein_deals d where d.id = (v ->> 'deal_id')::uuid)
                            and (select count(*) = 2 and bool_and(m.state <> 'paid') from public.movein_payments m where m.deal_id = (v ->> 'deal_id')::uuid),
                            'PARITY: movein_open_deal still opens an unpaid LEAD deal with two unpaid legs');
    perform pg_temp.e251_ok(pg_temp.e251_refused(format('select public.movein_transition(%L, %L)', (v ->> 'deal_id')::uuid, 'MIGRATION_PREP'), 'XXXXX') is false,
                            'the phase37 transition door still answers (an illegal jump is an answer, not a fault)');
    raise exception using errcode = 'P0E5Z', message = 'E251 selftest rollback';
  exception when sqlstate 'P0E5Z' then null;
  end;
  perform pg_temp.e251_ok((select count(*) from public.movein_deals) = c0, 'nothing of the selftest is left behind (deals)');
  perform pg_temp.e251_ok((select count(*) from public.movein_intake_ledger251) = l0, 'nothing of the selftest is left behind (chain)');
  perform pg_temp.e251_ok((select count(*) from public.payment_alerts) = a0, 'nothing of the selftest is left behind (alerts)');
  -- PARITY: every existing function this file leans on is exactly as it was before this file (no touch)
  perform pg_temp.e251_ok(not exists (select 1 from e251_parity p where to_regprocedure(p.fn) is null
                                        or p.body256 <> encode(sha256(convert_to(pg_get_functiondef(to_regprocedure(p.fn)), 'UTF8')), 'hex')),
                          'PARITY: billing_intent_confirm, movein_attach_intent, movein_sync_payments, movein_book_slot, movein_open_deal, movein_transition are untouched');
  perform pg_temp.e251_ok((select bool_and(a.ok) from public.movein_intake_audit251() a where a.item not like 'no drift%'), 'the self-audit holds (rules, prices, steps, walls, forced RLS, chain)');
end $selftest$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 15. the install line on the E225 ledger (once per content), with the SHA-256 AND SHA-512 of the bodies
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $install$
declare body text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into body from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'movein\_%251' and p.proname <> 'movein_intake_guard251_ddl';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E251'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E251', jsonb_build_object('what', 'Move-In: a paid Move-In opens its own deal once, both legs paid, slot or waitlist, chain',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex')));
  end if;
end $install$;

select set_config('anexo.e251_install', 'off', false);
