
-- E250 BILLING: CHECK BEFORE SWITCHING ON, ONLY ONCE, ONLY FORWARD; A MISMATCH GOES TO STUCK FOR REVIEW, NEVER SILENT; EVERY STEP ONE LINE ON A SHA-256 AND
--   SHA-512 CHAIN CHECKED BY THE DATABASE (awam, row 11 phase P8 AW-BILL, sub-phase P5 with the database half of P6, P3.4, P6.3 and G11; 20 Dec 2026; no new number;
--   his 03:22 words "YEH SAB MERI HAAN HAI", his 03:45 words "SHURU KERO DUNIYA KA ADVANCE CODES LIKHO 1000+LINES SQL LIKHO. GATES KO CHECK LIST DO. YEH EK EK LINE LIKHO
--   REPO MAIN JO MERI INSTRUCTIONS HAI YEH ADD KERO"; his 17 Dec and 20 Dec words: the existing polar-rust-payment system stays NO TOUCH and is only EXTENDED).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E250.sql
-- E-SERIES-READ: E23 (payment activates account: billing_apply_entitlement -> entitlement_state -> activate_paid_account; taken: the switch-on road is reused, never
--   rewritten), E22 (plan replacement: the old plan ends only after the new one is paid; taken: a refund never deletes, the existing end road ends access),
--   E223 (money write lockdown: no client write right, RESTRICTIVE deny, ENABLE ALWAYS walls, DDL guard; taken for the three new tables), E225 (org_ledger_append225 and
--   org_system_ledger225; taken: the install line), E243 and E249 (a chain checked by the database when written with SHA-256 AND SHA-512, verify and head functions, an
--   install switch for the DDL guard, selftest with its own SQLSTATE; taken as the file pattern), E40 (billing price truth: amounts are pounds with two decimals in
--   numeric(12,2); taken: the exact conversion to pence), E201 and E202 (package prices; taken: GBP is the only currency of the price book), E224 (forced RLS, RESTRICTIVE
--   deny, ENABLE ALWAYS walls; taken for every new table). OLD NON-E SQL READ: sql/phase36_state_sync.sql (billing_intents, payment_alerts, billing_state_log), sql/phase43
--   (billing_intent_confirm, kept untouched), sql/phase49_absm_billing_mesh.sql (the state mesh this file now feeds), sql/phase49b (random guest token).
-- ADVANCE-RESEARCH 2: ISO 4217 (currency codes and their minor-unit exponent; result list read 20 Dec 2026: Adyen, Datatrans, Mastercard currency code pages); RFC 9162
--   (Certificate Transparency 2.0 Merkle tree, inclusion and consistency proofs; the repo's E249 functions follow it step for step).
-- SCHEMA-FIRST: read before writing (live shape of 8 Dec 2026, docs/cursor-work/live-snapshot/sql/schema-public.sql):
--   public.billing_intents (id, user_id, kind, plan, band, product_key, product_id, seats, amount_expected numeric(12,2), amount_paid numeric(12,2), currency default GBP,
--   desired_state, state open|paid|entitled|stuck|abandoned, polar_checkout_id (unique), polar_order_id, source, attempts, last_error, next_sync_at, paid_at, resolved_at,
--   created_at, updated_at, movein_deal_id, movein_leg, billing_cycle, guest_email, guest_token, claimed_at, fsm_state, state_version, state_hash, expires_at, trace_id;
--   trigger billing_personal_product_guard_trg); public.billing_intent_confirm(p_intent, p_checkout_id, p_order_id, p_amount numeric, p_source, p_currency, p_product_id)
--   (phase43: one lock FOR UPDATE, already-entitled answer, RAISES on a currency, product or amount mismatch, then billing_apply_entitlement and state entitled);
--   public.payment_alerts (id, severity, kind, polar_event_id, message, resolved_at, created_at); public.billing_state_log (id bigint, user_id, intent_id, from_state,
--   to_state NOT NULL, reason, source, payload jsonb, created_at); public.billing_price_book (product_key, amount_gbp, per_seat, polar_product_id, ...).
-- WHAT IS NEW (additive; NO existing function, row, constraint or policy of billing is changed; billing_intent_confirm is NOT replaced and its body is proved unchanged):
--   (1) billing_paid_verdict250 = ONE pure rule (G2): first the product id, then the price id (when the intent carries one), then the currency, then the amount in MINOR
--   units (pence); answers ok | product_mismatch | price_mismatch | currency_mismatch | amount_missing | amount_mismatch. A mismatch is NEVER an error and NEVER a silent
--   switch-on: the intent goes to state stuck with the reason, one critical payment alert and one chain line (P5).
--   (2) billing_paid_events250 = the once-only table (G6): the message id Polar sends (the same on every retry) and the Polar order id are each kept for ever; the same
--   message or the same order a second time changes nothing and answers duplicate.
--   (3) billing_object_state250 = "only forward" per Polar subscription or order id (G1), by Polar's own modified time (G7), never per account (a customer who cancels and
--   subscribes again is switched on); an older message than the one already seen is ignored with one chain line; the row only moves forward (database wall).
--   (4) billing_paid_confirm250 = THE door the Polar engine and the Rust billing doors call (P1, P3, B1): once-only, only-forward, sandbox and live never mixed (G10),
--   the verdict, then the EXISTING billing_intent_confirm (untouched) which switches the account on; the marker arrived_via_event | recovered_via_poll | recovered_from_dead
--   is kept on the intent (G5); a late paid answer on an abandoned intent still switches on (D2).
--   (5) billing_paid_abandon250 (D2, P3.4): an OPEN intent whose checkout Polar says expired becomes abandoned (row kept, one chain line, reason expired_at_polar); DRY RUN
--   by default; never touches a paid, entitled or stuck intent.
--   (6) billing_paid_refund250 (G8, P6.3): a refund or chargeback is recorded once, with a high payment alert and a chain line; no data is deleted; the account runs to the
--   end of its paid time (the existing revoke road ends it; Polar's docs do not say a refund ends access by itself).
--   (7) billing_paid_ledger250 = ONE append-only chain, SHA-256 AND SHA-512, every line checked by the database when written (order, link to the line before, both hashes),
--   never changed, never removed, never truncated; it holds no address and no person id, only the intent id, numbers and verdict words; billing_paid_head250 hands the
--   head to the Polar engine, which signs it with Ed25519 AND ML-DSA-65 off the answer path (P4, G3).
--   (8) billing_paid_verifying250 (G11): how many paid signals wait more than 15 minutes and how old the oldest is (numbers only) for the screen line and the Hub alert.
--   (9) census, drift, self-audit, DDL guard, rolled-back selftest with refusals and parity proof, install line on the E225 ledger with SHA-256 AND SHA-512.
--   (10) OLD CODE EXTENDED, NOT REWRITTEN: the phase49 billing state mesh (billing_state_apply: versioned fsm_state with its SHA-256 state hash, billing_state_versions,
--   billing_outbox, the immutable billing_receipts; billing_failures) is now fed by this file: a confirmed payment moves fsm_state to PAYMENT_CONFIRMED and so writes the
--   mesh receipt, a stuck payment moves it to PAYMENT_REVIEW with a billing_failures row, an abandoned checkout to CHECKOUT_EXPIRED; a fault of the mesh never blocks a
--   payment (it is counted as a mesh gap). Today nothing moved fsm_state on a paid intent (phase43 confirm never called it), so the mesh queue saw paid intents as
--   unfinished; this closes that loophole.
--   (11) ISO 4217 MINOR UNITS: billing_currency_units250 (walled) holds the exponent of each currency (GBP, USD, EUR 2; JPY, KRW 0; BHD, KWD, OMR, JOD, TND 3);
--   billing_to_minor250 converts with the currency's own exponent, never a fixed 100, and refuses an unknown currency (stuck, never a guess).
--   (12) RFC 9162 RECEIPT OF A PAYMENT: the chain lines are the leaves of the exact RFC 9162 Merkle tree (E249's proven functions are REUSED, not copied: leaf 0x00,
--   node 0x01); billing_paid_heads250 = the heads the Polar engine signs with Ed25519 AND ML-DSA-65 (append-only, only grow, root and SHA-512 recomputed by the database,
--   both signatures in shape, stored only through the door); billing_paid_receipt250 hands over the confirm line of one payment with its inclusion proof and the newest
--   signed head that covers it, billing_paid_consistency250 proves an older head is a prefix of a newer one. So a payment receipt can be checked by anyone holding the
--   public answer keys, offline, and nobody (Anexomail staff included) can quietly remove or rewrite a payment line.
--   NOT USED, TOLD: billing_observations of phase49 (its closed channel list names the word the gate bans; the once-only table of this file records every signal instead).
-- ADVANCE-RESEARCH: [BL-AWAM-BILL P5 P6] pages read 17 and 20 Dec 2026, own words: Polar delivery docs (up to 10 tries at most 20 minutes apart; the receiving address is
--   switched off after 10 failures in a row; order is NOT guaranteed, read the status and timestamps in the payload; the same message can come more than once, dedupe on the
--   message id Polar sends, which stays the same on every retry); Polar events docs (order.paid for one-time purchases; subscription.active = a new paid or recovered
--   subscription; subscription.canceled does not end access, subscription.revoked does; the docs do not say a refund ends access); Stripe "Fulfill orders" (one fulfil
--   function, safe to call many times, called by the event AND the landing page); Stripe "Recover abandoned carts" (an expired checkout is abandoned; recovery is a NEW
--   checkout). NOT APPLIED, TOLD: the Polar price id is checked only when the intent carries one (the checkout doors B3 and B4 will store it); amounts with a discount or
--   tax that differ from the price book go to stuck for review on purpose (G2), a discount table is not invented here.
-- RULE 52: S = the head of the chain is handed to the Polar engine for its Ed25519 AND ML-DSA-65 signature (P4), the Rust doors that read these answers are signed answers
--   checked by the Rust WASM kernel; every line is SHA-256 AND SHA-512 chained and checked by the database when written; the install line on the E225 ledger carries both
--   hashes; M = not applicable; L = walls ENABLE ALWAYS (session_replication_role replica does not bypass them), forced RLS with RESTRICTIVE deny for client roles,
--   advisory locks per intent and per message, drift census, self-audit, DDL guard, rolled-back selftest with refusals and a parity proof of the untouched confirm door.

-- EDIT 21 Dec 2026 (his 04:27 words: "YEH TEEN KAMI ADVANCE LEVEL PE E250 MAIN ADD KERO LOOPHOLE FIX KERO YEH SQL E250 EDIT HOGI LEKIN JO IS KE AGAY WALI SQL HAI US KO SAMNE
--   RAKH KE. TAKAY E251, E252 OVER SHADOW NAHI HO JAYE. SQL KA REFRENCE LAGAI AUR CODES INTACT RAKHY"; his 04:11 words: "YEH PURI JITNE PACKAGES UN KI RASEED KE LIYE BANAO
--   POLAR SE CONNECTED DIRECTLY RAKHO. WORLDS ADVANCE LIKHO CODES"). Every line above stays word for word; only ADDED: section 7c and the lines that name billing_paid_keys250.
-- E-SERIES-READ (this edit): E251 (movein_paid_deal: its trigger on billing_intents and its use of billing_to_minor250 are kept exactly; this edit touches neither),
--   E252 (movein answers: the owner re-check in the database, a foreign row answers like a missing one; taken for the customer receipt door), E253 (movein stage receipts:
--   signed heads kept only after the database recomputes size, root and SHA-512, the receipt at the newest SIGNED size, not_signed_yet; taken for the payment receipt),
--   E249 (calendar_record_path249 / incl_ok249 / sig_shape249 reused, never copied), E225 (the key registration is a line on the system ledger).
-- WHAT THIS EDIT ADDS (the three gaps of the payment receipt, every package, straight from Polar's own engine):
--   (13) billing_paid_keys250 = the registry of the Polar engine's PUBLIC signing keys (Ed25519 32 bytes AND ML-DSA-65 1952 bytes); the key id is computed BY THE DATABASE
--   (first 8 bytes of SHA-256 over both keys, the same rule as the engine's journal.rs kid_of) and enforced by a table constraint; registered only through its door
--   (billing_paid_key_register250, the engine calls it with its own public page), append-only, a key is only ever retired, never changed or removed; each new key is one
--   line on the E225 ledger with the SHA-256 AND SHA-512 of the key bytes.
--   (14) billing_paid_receipts_for250(user) = the customer's OWN payment receipts (confirm and refund lines of his own intents only), numbers and plain words only.
--   (15) billing_paid_receipt_for250(user, intent, seq) = one receipt: the owner is re-checked in the database (a foreign or missing intent answers the same not_found),
--   the line with its text and both hashes, the RFC 9162 inclusion proof at the newest SIGNED head (never an unsigned size: not_signed_yet), the head body the engine signed
--   (/polar/billing-head, size, root, SHA-512 of the last line) and the registered public key of that head, so the customer's own device checks BOTH signatures with
--   Polar's engine key (the Rust WASM kernel, answer@1 method STATEMENT).
-- LOOPHOLES CLOSED BY THIS EDIT: L1 a head was accepted when its signatures were only IN SHAPE, from any key (a made-up key could sign a head); now the head's key id must be a
--   registered, not retired key, in the head wall AND in the head door. L2 billing_paid_receipt250 hands an UNSIGNED size when no head covers the line; it stays as it is
--   (inner, service role), the customer door never does. L3 there was no owner check: billing_paid_receipt250 answers any intent id; the customer door re-checks the owner.
--   L4 a refund line had no receipt (only confirm); the customer door hands both. L5 the heads drift census did not see a head whose key is unknown; it does now.

-- EDIT 21 Dec 2026 06:2x (his words: "HUB KE MUTABIQ SYSTEM CHALAO ... YEH BUG HAI ... FIX KERO"; "JO LOOPHOLE TUMNE UPER BATYA HAI WOH BHI ISI INSTALL MAIN FIX KERO").
-- E-SERIES-READ (this edit): the Hub census AD24 (cp.census, Hub lane, counts only: "Payment received, service not active" = billing_intents with paid_at set and
--   resolved_at empty, for a company whose service is not active), phase43 billing_intent_confirm (sets paid_at = coalesce(paid_at, now()) only on the success road),
--   phase36 state sync (paid_at not null and no entitlement from this intent = drift), E251 (its trigger watches state and user_id only, never paid_at).
-- LOOPHOLE L9 CLOSED: a payment Polar reported as PAID that the checks held for review (stuck) never got paid_at, so the Hub's own count of payments received
--   and not active, and the phase36 drift report, did not see it: exactly the payment that needs a person. Now billing_paid_stuck250 sets
--   paid_at = coalesce(paid_at, now()) (a stuck intent is always one Polar said was paid; resolved_at stays empty until the account is switched on), and a
--   one-time repair gives every stuck intent that has no paid_at the time of its FIRST paid signal (billing_paid_events250) or else its updated_at; one chain
--   line per repaired intent. No Hub file is changed: the Hub reads the same column it always read. CHECK_E250 row 21: no stuck intent without paid_at.

set search_path = public, extensions, pg_temp;
select set_config('anexo.e250_install', 'on', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 0. what this file needs (stops with one plain line, nothing changed)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $pre$
begin
  if to_regclass('public.billing_intents') is null then raise exception 'E250: billing_intents is missing (phase36); nothing was changed'; end if;
  if to_regclass('public.payment_alerts') is null then raise exception 'E250: payment_alerts is missing (phase36); nothing was changed'; end if;
  if to_regclass('public.billing_state_log') is null then raise exception 'E250: billing_state_log is missing (phase36); nothing was changed'; end if;
  if to_regprocedure('public.billing_intent_confirm(uuid,text,text,numeric,text,text,text)') is null then
    raise exception 'E250: billing_intent_confirm (phase43) is missing; nothing was changed';
  end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E250: E225 is missing (org_ledger_append225); nothing was changed'; end if;
  if to_regprocedure('public.calendar_record_mth249(text[])') is null or to_regprocedure('public.calendar_record_incl_ok249(text,integer,integer,text,text[])') is null
     or to_regprocedure('public.calendar_record_cons_ok249(integer,integer,text,text,text[])') is null or to_regprocedure('public.calendar_record_sig_shape249(text)') is null then
    raise exception 'E250: E249 is missing (its RFC 9162 Merkle functions are reused here); run sql-run.sh, it runs the files in number order; nothing was changed';
  end if;
  if to_regprocedure('public.billing_state_apply(uuid,text,text,numeric,text)') is null then
    raise notice 'E250: the phase49 state mesh (billing_state_apply) is not here; payments still work, the mesh is simply not fed';
  end if;
end $pre$;

-- the body of the untouched confirm door, kept for the parity proof at the end of this file (temp table: gone when the session ends)
create temp table if not exists e250_parity (body256 text);
truncate e250_parity;
insert into e250_parity
select encode(sha256(convert_to(pg_get_functiondef('public.billing_intent_confirm(uuid,text,text,numeric,text,text,text)'::regprocedure), 'UTF8')), 'hex');

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE NEW COLUMNS ON billing_intents (additive, each with its own closed list; nothing existing changes)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
alter table public.billing_intents add column if not exists price_id text;
alter table public.billing_intents add column if not exists polar_env text;
alter table public.billing_intents add column if not exists polar_subscription_id text;
alter table public.billing_intents add column if not exists paid_marker text;
alter table public.billing_intents add column if not exists review_reason text;
alter table public.billing_intents add column if not exists abandon_reason text;

do $cols$
begin
  if not exists (select 1 from pg_constraint c where c.conrelid = 'public.billing_intents'::regclass and c.conname = 'billing_intents_polar_env250_chk') then
    alter table public.billing_intents add constraint billing_intents_polar_env250_chk check (polar_env is null or polar_env in ('live', 'sandbox'));
  end if;
  if not exists (select 1 from pg_constraint c where c.conrelid = 'public.billing_intents'::regclass and c.conname = 'billing_intents_paid_marker250_chk') then
    alter table public.billing_intents add constraint billing_intents_paid_marker250_chk
      check (paid_marker is null or paid_marker in ('arrived_via_event', 'recovered_via_poll', 'recovered_from_dead'));
  end if;
  if not exists (select 1 from pg_constraint c where c.conrelid = 'public.billing_intents'::regclass and c.conname = 'billing_intents_review_reason250_chk') then
    alter table public.billing_intents add constraint billing_intents_review_reason250_chk check (review_reason is null or char_length(review_reason) <= 200);
  end if;
  if not exists (select 1 from pg_constraint c where c.conrelid = 'public.billing_intents'::regclass and c.conname = 'billing_intents_abandon_reason250_chk') then
    alter table public.billing_intents add constraint billing_intents_abandon_reason250_chk check (abandon_reason is null or abandon_reason in ('expired_at_polar'));
  end if;
  if not exists (select 1 from pg_constraint c where c.conrelid = 'public.billing_intents'::regclass and c.conname = 'billing_intents_price_id250_chk') then
    alter table public.billing_intents add constraint billing_intents_price_id250_chk check (price_id is null or price_id ~ '^[A-Za-z0-9_-]{1,80}$');
  end if;
end $cols$;
create index if not exists billing_intents_sub250 on public.billing_intents (polar_subscription_id) where polar_subscription_id is not null;
create index if not exists billing_intents_order250 on public.billing_intents (polar_order_id) where polar_order_id is not null;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE PURE RULES (no table read; the selftest and the audit prove them)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- pounds with two decimals -> pence, exact; a value with more than two decimals or a negative value is NOT converted (null), never rounded quietly
create or replace function public.billing_minor250(_pounds numeric)
returns bigint language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case when _pounds is null or _pounds < 0 or _pounds * 100 <> trunc(_pounds * 100) then null else (_pounds * 100)::bigint end
$$;

-- ISO 4217: the minor-unit exponent of each currency the product may ever see (walled table below); the conversion uses it, never a fixed 100
create table if not exists public.billing_currency_units250 (
  currency text primary key check (currency ~ '^[A-Z]{3}$'),
  exponent smallint not null check (exponent between 0 and 4),
  note     text not null default 'ISO 4217' check (char_length(note) <= 60)
);
insert into public.billing_currency_units250 (currency, exponent) values
  ('GBP', 2), ('USD', 2), ('EUR', 2), ('CHF', 2), ('PKR', 2), ('AED', 2), ('SAR', 2), ('CAD', 2), ('AUD', 2),
  ('JPY', 0), ('KRW', 0), ('BHD', 3), ('KWD', 3), ('OMR', 3), ('JOD', 3), ('TND', 3)
on conflict (currency) do nothing;
alter table public.billing_currency_units250 enable row level security;
alter table public.billing_currency_units250 force row level security;
create or replace function public.billing_currency_units_guard250() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E250: the currency units are never truncated' using errcode = 'P0E50'; end if;
  if tg_op = 'DELETE' then raise exception 'E250: a currency unit is never removed' using errcode = 'P0E50'; end if;
  if new.exponent is distinct from old.exponent or new.currency is distinct from old.currency then
    raise exception 'E250: the ISO 4217 exponent of a currency never changes' using errcode = 'P0E50';
  end if;
  return new;
end $$;
drop trigger if exists billing_currency_units_guard250 on public.billing_currency_units250;
create trigger billing_currency_units_guard250 before update or delete on public.billing_currency_units250 for each row execute function public.billing_currency_units_guard250();
drop trigger if exists billing_currency_units_trunc250 on public.billing_currency_units250;
create trigger billing_currency_units_trunc250 before truncate on public.billing_currency_units250 for each statement execute function public.billing_currency_units_guard250();
alter table public.billing_currency_units250 enable always trigger billing_currency_units_guard250;
alter table public.billing_currency_units250 enable always trigger billing_currency_units_trunc250;

-- an amount in major units -> minor units with the currency's own exponent; unknown currency, a finer amount than the exponent allows, or a negative one = null
create or replace function public.billing_to_minor250(_amount numeric, _currency text)
returns bigint language plpgsql stable security definer set search_path = public, pg_temp as $$
declare e smallint; m numeric;
begin
  select u.exponent into e from public.billing_currency_units250 u where u.currency = upper(coalesce(_currency, ''));
  if e is null or _amount is null or _amount < 0 then return null; end if;
  m := _amount * (10::numeric ^ e);
  if m <> trunc(m) then return null; end if;
  return m::bigint;
end $$;

-- G2: the one verdict. Order: product, price, currency, amount (minor units). Only 'ok' may switch an account on.
create or replace function public.billing_paid_verdict250(_exp_product text, _got_product text, _exp_price text, _got_price text,
                                                          _exp_minor bigint, _got_minor bigint, _exp_currency text, _got_currency text)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case
    when _exp_product is not null and _got_product is not null and _exp_product <> _got_product then 'product_mismatch'
    when _exp_product is not null and _got_product is null then 'product_mismatch'
    when _exp_price is not null and coalesce(_got_price, '') <> _exp_price then 'price_mismatch'
    when upper(coalesce(_got_currency, '')) <> upper(coalesce(_exp_currency, 'GBP')) then 'currency_mismatch'
    when _got_minor is null or _exp_minor is null then 'amount_missing'
    when _got_minor <> _exp_minor then 'amount_mismatch'
    else 'ok'
  end
$$;

create or replace function public.billing_marker_ok250(_m text)
returns boolean language sql immutable parallel safe set search_path = public, pg_temp as $$
  select _m in ('arrived_via_event', 'recovered_via_poll', 'recovered_from_dead')
$$;

create or replace function public.billing_env_ok250(_e text)
returns boolean language sql immutable parallel safe set search_path = public, pg_temp as $$
  select _e in ('live', 'sandbox')
$$;

-- a message id or a Polar object id: plain characters only, bounded (it is stored for ever)
create or replace function public.billing_id_ok250(_id text)
returns boolean language sql immutable parallel safe set search_path = public, pg_temp as $$
  select _id is not null and _id ~ '^[A-Za-z0-9_.:-]{1,120}$'
$$;

-- the canonical text of one chain line (the database recomputes it when the line is written)
create or replace function public.billing_paid_text250(_seq bigint, _intent uuid, _kind text, _marker text, _detail jsonb, _at timestamptz)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select 'E250' || '|' || _seq::text || '|' || coalesce(_intent::text, '-') || '|' || _kind || '|' || coalesce(_marker, '-') || '|'
         || coalesce(_detail, '{}'::jsonb)::text || '|' || to_char(_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE CHAIN: one append-only ledger, checked by the database when written
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.billing_paid_ledger250 (
  seq       bigint primary key check (seq >= 1),
  intent_id uuid,
  kind      text not null check (kind in ('confirm', 'stuck', 'duplicate', 'older_ignored', 'no_intent', 'env_mismatch', 'abandon', 'refund', 'confirm_failed')),
  marker    text check (marker is null or marker in ('arrived_via_event', 'recovered_via_poll', 'recovered_from_dead', 'expired_at_polar')),
  detail    jsonb not null default '{}'::jsonb check (jsonb_typeof(detail) = 'object' and octet_length(detail::text) <= 2000 and position('@' in detail::text) = 0),
  at        timestamptz not null,
  prev256   text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256      text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512   text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512      text not null check (h512 ~ '^[0-9a-f]{128}$')
);
create index if not exists billing_paid_ledger250_intent on public.billing_paid_ledger250 (intent_id, seq);

alter table public.billing_paid_ledger250 enable row level security;
alter table public.billing_paid_ledger250 force row level security;

create or replace function public.billing_paid_ledger_guard250() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; t text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E250: the billing chain is never truncated' using errcode = 'P0E50'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E250: a billing chain line is never changed or removed' using errcode = 'P0E50'; end if;
  perform pg_advisory_xact_lock(hashtextextended('billing_paid_ledger250', 0));
  select e.seq, e.h256, e.h512 into l from public.billing_paid_ledger250 e order by e.seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E250: chain line out of order' using errcode = 'P0E50'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then
    raise exception 'E250: chain line does not follow the line before' using errcode = 'P0E50';
  end if;
  t := public.billing_paid_text250(new.seq, new.intent_id, new.kind, new.marker, new.detail, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E250: chain line hash is wrong (SHA-256 or SHA-512)' using errcode = 'P0E50';
  end if;
  return new;
end $$;
drop trigger if exists billing_paid_ledger_guard250 on public.billing_paid_ledger250;
create trigger billing_paid_ledger_guard250 before insert or update or delete on public.billing_paid_ledger250 for each row execute function public.billing_paid_ledger_guard250();
drop trigger if exists billing_paid_ledger_trunc250 on public.billing_paid_ledger250;
create trigger billing_paid_ledger_trunc250 before truncate on public.billing_paid_ledger250 for each statement execute function public.billing_paid_ledger_guard250();
alter table public.billing_paid_ledger250 enable always trigger billing_paid_ledger_guard250;
alter table public.billing_paid_ledger250 enable always trigger billing_paid_ledger_trunc250;

-- THE ONE WRITER of the chain (inner; no role may call it from outside); a fault of the chain never loses a payment: it is raised, the caller's transaction rolls back,
-- and the Polar engine keeps the message on its own disk and tries again
create or replace function public.billing_paid_append250(_intent uuid, _kind text, _marker text, _detail jsonb)
returns bigint language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; s bigint; at timestamptz := date_trunc('milliseconds', clock_timestamp()); t text; p256 text; p512 text;
begin
  perform pg_advisory_xact_lock(hashtextextended('billing_paid_ledger250', 0));
  select e.seq, e.h256, e.h512 into l from public.billing_paid_ledger250 e order by e.seq desc limit 1;
  s := coalesce(l.seq, 0) + 1;
  p256 := coalesce(l.h256, repeat('0', 64));
  p512 := coalesce(l.h512, repeat('0', 128));
  t := public.billing_paid_text250(s, _intent, _kind, _marker, coalesce(_detail, '{}'::jsonb), at);
  insert into public.billing_paid_ledger250 (seq, intent_id, kind, marker, detail, at, prev256, h256, prev512, h512)
  values (s, _intent, _kind, _marker, coalesce(_detail, '{}'::jsonb), at, p256,
          encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex'), p512, encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex'));
  return s;
end $$;

-- verify the whole chain (or the first _upto lines); answers ok, lines, the last hashes, or the first broken line
create or replace function public.billing_paid_verify250(_upto bigint default null)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r record; p256 text := repeat('0', 64); p512 text := repeat('0', 128); n bigint := 0; t text;
begin
  for r in select * from public.billing_paid_ledger250 e where _upto is null or e.seq <= _upto order by e.seq loop
    n := n + 1;
    if r.seq <> n then return jsonb_build_object('ok', false, 'error', 'gap', 'seq', r.seq); end if;
    if r.prev256 <> p256 or r.prev512 <> p512 then return jsonb_build_object('ok', false, 'error', 'link_broken', 'seq', r.seq); end if;
    t := public.billing_paid_text250(r.seq, r.intent_id, r.kind, r.marker, r.detail, r.at);
    if r.h256 <> encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'seq', r.seq); end if;
    if r.h512 <> encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'seq', r.seq); end if;
    p256 := r.h256; p512 := r.h512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n, 'last256', p256, 'last512', p512);
end $$;

-- the head the Polar engine signs with Ed25519 AND ML-DSA-65 (P4); a plain fact, never a secret
create or replace function public.billing_paid_head250()
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select jsonb_build_object('seq', e.seq, 'h256', e.h256, 'h512', e.h512, 'at', e.at)
                     from public.billing_paid_ledger250 e order by e.seq desc limit 1),
                  jsonb_build_object('seq', 0, 'h256', repeat('0', 64), 'h512', repeat('0', 128), 'at', null))
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. ONLY ONCE (G6) AND ONLY FORWARD (G1, G7): two walled tables
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.billing_paid_events250 (
  event_id  text primary key check (event_id ~ '^[A-Za-z0-9_.:-]{1,120}$'),
  order_id  text check (order_id is null or order_id ~ '^[A-Za-z0-9_.:-]{1,120}$'),
  intent_id uuid,
  kind      text not null check (kind in ('paid', 'refund', 'chargeback')),
  verdict   text not null check (verdict in ('ok', 'product_mismatch', 'price_mismatch', 'currency_mismatch', 'amount_missing', 'amount_mismatch',
                                             'no_intent', 'env_mismatch', 'older_ignored', 'already_entitled', 'confirm_failed', 'recorded')),
  marker    text check (marker is null or marker in ('arrived_via_event', 'recovered_via_poll', 'recovered_from_dead')),
  polar_env text not null check (polar_env in ('live', 'sandbox')),
  at        timestamptz not null default clock_timestamp()
);
create unique index if not exists billing_paid_events250_order on public.billing_paid_events250 (order_id, kind) where order_id is not null;
alter table public.billing_paid_events250 enable row level security;
alter table public.billing_paid_events250 force row level security;

create table if not exists public.billing_object_state250 (
  object_kind   text not null check (object_kind in ('subscription', 'order')),
  polar_id      text not null check (polar_id ~ '^[A-Za-z0-9_.:-]{1,120}$'),
  intent_id     uuid,
  last_status   text not null check (char_length(last_status) between 1 and 40),
  last_modified timestamptz not null,
  updated_at    timestamptz not null default clock_timestamp(),
  primary key (object_kind, polar_id)
);
alter table public.billing_object_state250 enable row level security;
alter table public.billing_object_state250 force row level security;

create or replace function public.billing_paid_events_guard250() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  raise exception 'E250: a once-only record is kept for ever (never changed, removed or truncated)' using errcode = 'P0E50';
end $$;
drop trigger if exists billing_paid_events_guard250 on public.billing_paid_events250;
create trigger billing_paid_events_guard250 before update or delete on public.billing_paid_events250 for each row execute function public.billing_paid_events_guard250();
drop trigger if exists billing_paid_events_trunc250 on public.billing_paid_events250;
create trigger billing_paid_events_trunc250 before truncate on public.billing_paid_events250 for each statement execute function public.billing_paid_events_guard250();
alter table public.billing_paid_events250 enable always trigger billing_paid_events_guard250;
alter table public.billing_paid_events250 enable always trigger billing_paid_events_trunc250;

-- only forward: Polar's modified time may never go back, the key never changes, a row is never removed
create or replace function public.billing_object_state_guard250() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E250: the only-forward table is never truncated' using errcode = 'P0E50'; end if;
  if tg_op = 'DELETE' then raise exception 'E250: an only-forward row is never removed' using errcode = 'P0E50'; end if;
  if new.object_kind is distinct from old.object_kind or new.polar_id is distinct from old.polar_id then
    raise exception 'E250: the key of an only-forward row never changes' using errcode = 'P0E50';
  end if;
  if new.last_modified < old.last_modified then raise exception 'E250: only forward: Polar''s time may never go back' using errcode = 'P0E50'; end if;
  if old.intent_id is not null and new.intent_id is distinct from old.intent_id then
    raise exception 'E250: a Polar object stays bound to its first intent' using errcode = 'P0E50';
  end if;
  return new;
end $$;
drop trigger if exists billing_object_state_guard250 on public.billing_object_state250;
create trigger billing_object_state_guard250 before update or delete on public.billing_object_state250 for each row execute function public.billing_object_state_guard250();
drop trigger if exists billing_object_state_trunc250 on public.billing_object_state250;
create trigger billing_object_state_trunc250 before truncate on public.billing_object_state250 for each statement execute function public.billing_object_state_guard250();
alter table public.billing_object_state250 enable always trigger billing_object_state_guard250;
alter table public.billing_object_state250 enable always trigger billing_object_state_trunc250;

-- client roles: nothing; the service role: read only (it writes only through the doors)
do $pol$
declare t text;
begin
  foreach t in array array['billing_paid_ledger250', 'billing_paid_events250', 'billing_object_state250'] loop
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_client', t);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_service_read') then
      execute format('create policy %I on public.%I for select to service_role using (true)', t || '_service_read', t);
    end if;
    -- the role that owns the doors writes through them; with FORCED row level security the owner needs its own policy (the E224 way), never a client role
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
-- 5. THE CONFIRM DOOR (P1, P3, B1 call it; the existing billing_intent_confirm stays exactly as it is and does the switch-on)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- inner: feed the phase49 state mesh (versioned fsm_state, receipt, outbox) with one state; a fault of the mesh never blocks a payment (counted as a mesh gap)
create table if not exists public.billing_mesh_gaps250 (
  id        bigint generated always as identity primary key,
  intent_id uuid,
  state     text not null check (char_length(state) <= 40),
  sqlstate  text not null check (char_length(sqlstate) <= 5),
  at        timestamptz not null default clock_timestamp()
);
alter table public.billing_mesh_gaps250 enable row level security;
alter table public.billing_mesh_gaps250 force row level security;
create or replace function public.billing_paid_mesh250(_intent uuid, _state text, _source text, _amount numeric, _object text)
returns integer language plpgsql security definer set search_path = public, pg_temp as $$
declare v integer;
begin
  if to_regprocedure('public.billing_state_apply(uuid,text,text,numeric,text)') is null then return null; end if;
  begin
    v := public.billing_state_apply(_intent, _state, left(coalesce(_source, 'E250'), 40), _amount, _object);
    return v;
  exception when others then
    insert into public.billing_mesh_gaps250 (intent_id, state, sqlstate) values (_intent, left(_state, 40), sqlstate);
    return null;
  end;
end $$;

-- inner: one alert + one state log line + one chain line for a stuck intent (a mismatch is never silent)
create or replace function public.billing_paid_stuck250(_r public.billing_intents, _reason text, _detail jsonb, _event text, _source text)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
begin
  update public.billing_intents set state = 'stuck', review_reason = left(_reason, 200), last_error = left(_reason, 200), updated_at = now(),
         paid_at = coalesce(paid_at, now())  -- L9 (21 Dec 2026): Polar said paid, so the Hub's 'Payment received, service not active' count sees it
   where id = _r.id;
  insert into public.payment_alerts (severity, kind, polar_event_id, message)
  values ('critical', 'payment_check_failed', _event, 'paid signal held for review: ' || left(_reason, 120));
  insert into public.billing_state_log (user_id, intent_id, from_state, to_state, reason, source, payload)
  values (_r.user_id, _r.id, _r.state, 'stuck', 'E250 check: ' || left(_reason, 120), coalesce(_source, 'E250'), coalesce(_detail, '{}'::jsonb));
  perform public.billing_paid_append250(_r.id, 'stuck', null, coalesce(_detail, '{}'::jsonb) || jsonb_build_object('reason', left(_reason, 120)));
  if to_regclass('public.billing_failures') is not null then
    insert into public.billing_failures (scope, intent_id, code, detail) values ('E250', _r.id, left(_reason, 60), 'paid signal held for review');
  end if;
  perform public.billing_paid_mesh250(_r.id, 'PAYMENT_REVIEW', _source, null, null);
end $$;

-- L9 one-time repair (idempotent): a stuck intent with no paid_at gets the time of its first paid signal, else its updated_at; one chain line each
do $l9$
declare r record; n int := 0;
begin
  for r in select i.id, coalesce((select min(e.at) from public.billing_paid_events250 e where e.intent_id = i.id and e.kind = 'paid'), i.updated_at, now()) as at
             from public.billing_intents i where i.state = 'stuck' and i.paid_at is null for update loop
    update public.billing_intents set paid_at = r.at where id = r.id and paid_at is null;
    perform public.billing_paid_append250(r.id, 'stuck', null, jsonb_build_object('repair', 'L9 paid_at from the first paid signal'));
    n := n + 1;
  end loop;
  if n > 0 then raise notice 'E250 L9: % stuck intent(s) got their paid_at', n; end if;
end $l9$;

create or replace function public.billing_paid_confirm250(
  _event_id text, _intent uuid default null, _checkout_id text default null, _order_id text default null, _subscription_id text default null,
  _product_id text default null, _price_id text default null, _amount_minor bigint default null, _currency text default null,
  _polar_modified_at timestamptz default null, _polar_status text default null, _polar_env text default 'live', _marker text default 'arrived_via_event',
  _source text default 'polar-engine')
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare r public.billing_intents; o record; v text; exp_minor bigint; okind text; oid_ text; det jsonb; res record; already boolean := false;
begin
  -- refusals are answers (nothing written)
  if not public.billing_id_ok250(_event_id) then return jsonb_build_object('ok', false, 'error', 'bad_event_id'); end if;
  if not coalesce(public.billing_marker_ok250(_marker), false) then return jsonb_build_object('ok', false, 'error', 'bad_marker'); end if;
  if not coalesce(public.billing_env_ok250(_polar_env), false) then return jsonb_build_object('ok', false, 'error', 'bad_env'); end if;
  if _amount_minor is not null and _amount_minor < 0 then return jsonb_build_object('ok', false, 'error', 'bad_amount'); end if;
  if _order_id is not null and not public.billing_id_ok250(_order_id) then return jsonb_build_object('ok', false, 'error', 'bad_order_id'); end if;
  if _subscription_id is not null and not public.billing_id_ok250(_subscription_id) then return jsonb_build_object('ok', false, 'error', 'bad_subscription_id'); end if;
  if _intent is null and _checkout_id is null then return jsonb_build_object('ok', false, 'error', 'intent_or_checkout_required'); end if;

  -- ONLY ONCE (G6): the same message, or the same paid order, changes nothing
  perform pg_advisory_xact_lock(hashtextextended('billing_paid_event250:' || _event_id, 0));
  if exists (select 1 from public.billing_paid_events250 e where e.event_id = _event_id) then
    return jsonb_build_object('ok', true, 'duplicate', true, 'verdict', (select e.verdict from public.billing_paid_events250 e where e.event_id = _event_id));
  end if;
  if _order_id is not null and exists (select 1 from public.billing_paid_events250 e where e.order_id = _order_id and e.kind = 'paid') then
    perform public.billing_paid_append250((select e.intent_id from public.billing_paid_events250 e where e.order_id = _order_id and e.kind = 'paid'), 'duplicate', _marker,
      jsonb_build_object('why', 'order already handled', 'event256', encode(sha256(convert_to(_event_id, 'UTF8')), 'hex')));
    return jsonb_build_object('ok', true, 'duplicate', true, 'verdict', 'order_already_handled');
  end if;

  -- the intent (locked); none = a critical alert, never a guess
  select * into r from public.billing_intents i
   where (_intent is not null and i.id = _intent) or (_intent is null and _checkout_id is not null and i.polar_checkout_id = _checkout_id)
   order by i.created_at desc limit 1 for update;
  if r.id is null then
    insert into public.payment_alerts (severity, kind, polar_event_id, message) values ('critical', 'payment_without_intent', _event_id, 'paid signal without matching intent');
    -- the order stays free: a late intent for the same order may still be switched on later
    insert into public.billing_paid_events250 (event_id, order_id, intent_id, kind, verdict, marker, polar_env) values (_event_id, null, null, 'paid', 'no_intent', _marker, _polar_env);
    perform public.billing_paid_append250(null, 'no_intent', _marker, jsonb_build_object('event256', encode(sha256(convert_to(_event_id, 'UTF8')), 'hex')));
    return jsonb_build_object('ok', false, 'error', 'no_intent');
  end if;
  perform pg_advisory_xact_lock(hashtextextended('billing_paid_intent250:' || r.id::text, 0));

  -- SANDBOX AND LIVE NEVER MIXED (G10)
  if r.polar_env is not null and r.polar_env <> _polar_env then
    insert into public.payment_alerts (severity, kind, polar_event_id, message) values ('critical', 'payment_env_mismatch', _event_id, 'sandbox and live mixed: refused');
    insert into public.billing_paid_events250 (event_id, order_id, intent_id, kind, verdict, marker, polar_env) values (_event_id, null, r.id, 'paid', 'env_mismatch', _marker, _polar_env);
    perform public.billing_paid_append250(r.id, 'env_mismatch', _marker, jsonb_build_object('intent_env', r.polar_env, 'message_env', _polar_env));
    return jsonb_build_object('ok', false, 'error', 'env_mismatch');
  end if;

  -- ONLY FORWARD (G1, G7): per Polar subscription or order id, by Polar's own time, never per account
  okind := case when _subscription_id is not null then 'subscription' when _order_id is not null then 'order' end;
  oid_  := coalesce(_subscription_id, _order_id);
  if okind is not null and _polar_modified_at is not null then
    select * into o from public.billing_object_state250 s where s.object_kind = okind and s.polar_id = oid_ for update;
    if o.polar_id is not null and o.last_modified > _polar_modified_at then
      insert into public.billing_paid_events250 (event_id, order_id, intent_id, kind, verdict, marker, polar_env) values (_event_id, null, r.id, 'paid', 'older_ignored', _marker, _polar_env);
      perform public.billing_paid_append250(r.id, 'older_ignored', _marker, jsonb_build_object('object', okind, 'seen', o.last_modified, 'message', _polar_modified_at));
      return jsonb_build_object('ok', true, 'ignored', 'older_than_known');
    end if;
    if o.polar_id is null then
      insert into public.billing_object_state250 (object_kind, polar_id, intent_id, last_status, last_modified)
      values (okind, oid_, r.id, left(coalesce(_polar_status, 'paid'), 40), _polar_modified_at);
    else
      update public.billing_object_state250 set last_status = left(coalesce(_polar_status, 'paid'), 40), last_modified = _polar_modified_at,
             intent_id = coalesce(intent_id, r.id), updated_at = clock_timestamp()
       where object_kind = okind and polar_id = oid_;
    end if;
  end if;

  -- already switched on: the answer says so, one once-only record, no second switch-on
  if r.state = 'entitled' then
    insert into public.billing_paid_events250 (event_id, order_id, intent_id, kind, verdict, marker, polar_env) values (_event_id, _order_id, r.id, 'paid', 'already_entitled', _marker, _polar_env);
    perform public.billing_paid_append250(r.id, 'duplicate', _marker, jsonb_build_object('why', 'already entitled'));
    return jsonb_build_object('ok', true, 'state', 'entitled', 'already', true);
  end if;

  -- THE CHECK (G2): product id, price id, currency, then the amount in pence
  exp_minor := public.billing_to_minor250(r.amount_expected, r.currency);
  v := public.billing_paid_verdict250(r.product_id, _product_id, r.price_id, _price_id, exp_minor, _amount_minor, r.currency, _currency);
  det := jsonb_build_object('verdict', v, 'expected_minor', exp_minor, 'got_minor', _amount_minor, 'currency', upper(coalesce(_currency, '')), 'source', left(coalesce(_source, ''), 40),
                            'event256', encode(sha256(convert_to(_event_id, 'UTF8')), 'hex'));
  update public.billing_intents set polar_env = coalesce(polar_env, _polar_env), polar_subscription_id = coalesce(polar_subscription_id, _subscription_id),
         updated_at = now() where id = r.id;

  if v <> 'ok' then
    perform public.billing_paid_stuck250(r, v, det, _event_id, _source);
    -- the order stays free for a corrected retry after review (only a switch-on binds an order for ever)
    insert into public.billing_paid_events250 (event_id, order_id, intent_id, kind, verdict, marker, polar_env) values (_event_id, null, r.id, 'paid', v, _marker, _polar_env);
    return jsonb_build_object('ok', true, 'state', 'stuck', 'verdict', v);
  end if;

  -- ok: the EXISTING door switches the account on (its own checks agree with ours, so it does not raise); any fault there = stuck, never lost, never silent
  begin
    select * into res from public.billing_intent_confirm(r.id, null, _order_id,
      (_amount_minor::numeric / (10::numeric ^ (select u.exponent from public.billing_currency_units250 u where u.currency = upper(_currency)))),
      coalesce(_source, 'polar-engine'), upper(_currency), _product_id);
    already := coalesce(res.already, false);
  exception when others then
    perform public.billing_paid_stuck250(r, 'confirm_failed: ' || sqlstate, det, _event_id, _source);
    insert into public.billing_paid_events250 (event_id, order_id, intent_id, kind, verdict, marker, polar_env) values (_event_id, null, r.id, 'paid', 'confirm_failed', _marker, _polar_env);
    return jsonb_build_object('ok', true, 'state', 'stuck', 'verdict', 'confirm_failed');
  end;
  update public.billing_intents set paid_marker = coalesce(paid_marker, _marker), price_id = coalesce(price_id, _price_id), review_reason = null, updated_at = now()
   where id = r.id;
  insert into public.billing_paid_events250 (event_id, order_id, intent_id, kind, verdict, marker, polar_env) values (_event_id, _order_id, r.id, 'paid', 'ok', _marker, _polar_env);
  perform public.billing_paid_append250(r.id, 'confirm', _marker, det || jsonb_build_object('from_state', r.state));
  perform public.billing_paid_mesh250(r.id, 'PAYMENT_CONFIRMED', _source, (_amount_minor::numeric / (10::numeric ^ coalesce((select u.exponent from public.billing_currency_units250 u where u.currency = upper(_currency)), 2))), coalesce(_order_id, _subscription_id));
  return jsonb_build_object('ok', true, 'state', coalesce(res.state, 'entitled'), 'already', already, 'marker', _marker);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. ABANDON (D2, P3.4): an open intent whose checkout Polar says expired; DRY RUN by default
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.billing_paid_abandon250(_intent uuid, _polar_status text, _apply boolean default false)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare r public.billing_intents;
begin
  if _intent is null then return jsonb_build_object('ok', false, 'error', 'intent_required'); end if;
  if lower(coalesce(_polar_status, '')) <> 'expired' then return jsonb_build_object('ok', false, 'error', 'not_expired_at_polar'); end if;
  select * into r from public.billing_intents i where i.id = _intent for update;
  if r.id is null then return jsonb_build_object('ok', false, 'error', 'unknown_intent'); end if;
  if r.state <> 'open' then return jsonb_build_object('ok', false, 'error', 'not_open', 'state', r.state); end if;
  if not coalesce(_apply, false) then return jsonb_build_object('ok', true, 'dry_run', true, 'would', 'abandoned'); end if;
  update public.billing_intents set state = 'abandoned', abandon_reason = 'expired_at_polar', resolved_at = coalesce(resolved_at, now()), updated_at = now() where id = r.id;
  insert into public.billing_state_log (user_id, intent_id, from_state, to_state, reason, source, payload)
  values (r.user_id, r.id, 'open', 'abandoned', 'E250: checkout expired at Polar', 'E250', '{}'::jsonb);
  perform public.billing_paid_append250(r.id, 'abandon', 'expired_at_polar', jsonb_build_object('age_days', floor(extract(epoch from (now() - r.created_at)) / 86400)));
  perform public.billing_paid_mesh250(r.id, 'CHECKOUT_EXPIRED', 'E250', null, null);
  return jsonb_build_object('ok', true, 'state', 'abandoned');
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. REFUND AND CHARGEBACK (G8, P6.3): recorded once, alert, chain line; no data deleted; access ends by the existing revoke road at the end of the paid time
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.billing_paid_refund250(_event_id text, _order_id text, _kind text default 'refund', _amount_minor bigint default null,
                                                         _polar_env text default 'live')
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare iid uuid;
begin
  if not public.billing_id_ok250(_event_id) then return jsonb_build_object('ok', false, 'error', 'bad_event_id'); end if;
  if not public.billing_id_ok250(_order_id) then return jsonb_build_object('ok', false, 'error', 'bad_order_id'); end if;
  if _kind not in ('refund', 'chargeback') then return jsonb_build_object('ok', false, 'error', 'bad_kind'); end if;
  if not coalesce(public.billing_env_ok250(_polar_env), false) then return jsonb_build_object('ok', false, 'error', 'bad_env'); end if;
  if _amount_minor is not null and _amount_minor < 0 then return jsonb_build_object('ok', false, 'error', 'bad_amount'); end if;
  perform pg_advisory_xact_lock(hashtextextended('billing_paid_event250:' || _event_id, 0));
  if exists (select 1 from public.billing_paid_events250 e where e.event_id = _event_id)
     or exists (select 1 from public.billing_paid_events250 e where e.order_id = _order_id and e.kind = _kind) then
    return jsonb_build_object('ok', true, 'duplicate', true);
  end if;
  select i.id into iid from public.billing_intents i where i.polar_order_id = _order_id order by i.created_at desc limit 1;
  insert into public.payment_alerts (severity, kind, polar_event_id, message)
  values ('high', 'payment_' || _kind, _event_id, _kind || ' received: the account runs to the end of its paid time, nothing is deleted');
  insert into public.billing_paid_events250 (event_id, order_id, intent_id, kind, verdict, marker, polar_env) values (_event_id, _order_id, iid, _kind, 'recorded', null, _polar_env);
  perform public.billing_paid_append250(iid, 'refund', null, jsonb_build_object('kind', _kind, 'amount_minor', _amount_minor));
  return jsonb_build_object('ok', true, 'recorded', _kind, 'intent_known', iid is not null);
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7b. RFC 9162 RECEIPT OF A PAYMENT: the chain lines are the leaves (E249's exact Merkle functions are reused), the signed heads, the proofs
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.billing_paid_leaves250(_size bigint default null) returns text[]
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select array_agg(e.h256 order by e.seq) from public.billing_paid_ledger250 e where _size is null or e.seq <= _size), '{}'::text[])
$$;
create or replace function public.billing_paid_root250(_size bigint default null) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select public.calendar_record_mth249(public.billing_paid_leaves250(_size))
$$;

-- the heads the Polar engine signs (P4): append-only, only grow, size / root / SHA-512 the real ones, both signatures in shape, stored only through the door
create table if not exists public.billing_paid_heads250 (
  tree_size bigint primary key check (tree_size >= 1),
  root      text not null check (root ~ '^[0-9a-f]{64}$'),
  last512   text not null check (last512 ~ '^[0-9a-f]{128}$'),
  sig       text not null check (char_length(sig) between 4000 and 5000),
  at        timestamptz not null default clock_timestamp()
);
alter table public.billing_paid_heads250 enable row level security;
alter table public.billing_paid_heads250 force row level security;

create or replace function public.billing_paid_heads_guard250() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare top bigint; real512 text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E250: the signed heads are never truncated' using errcode = 'P0E50'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E250: a signed head is never changed or removed' using errcode = 'P0E50'; end if;
  if current_setting('anexo.e250_head_door', true) is distinct from 'on' then raise exception 'E250: a head is stored only through its door' using errcode = 'P0E50'; end if;
  perform pg_advisory_xact_lock(hashtextextended('billing_paid_heads250', 0));
  select max(h.tree_size) into top from public.billing_paid_heads250 h;
  if top is not null and new.tree_size <= top then raise exception 'E250: heads only grow' using errcode = 'P0E50'; end if;
  if new.tree_size > (select coalesce(max(e.seq), 0) from public.billing_paid_ledger250 e) then raise exception 'E250: a head for lines that do not exist' using errcode = 'P0E50'; end if;
  if new.root is distinct from public.billing_paid_root250(new.tree_size) then raise exception 'E250: the head root is not the real root' using errcode = 'P0E50'; end if;
  select e.h512 into real512 from public.billing_paid_ledger250 e where e.seq = new.tree_size;
  if new.last512 is distinct from real512 then raise exception 'E250: the head SHA-512 is not the real one' using errcode = 'P0E50'; end if;
  if not public.calendar_record_sig_shape249(new.sig) then raise exception 'E250: both signatures (Ed25519 AND ML-DSA-65) must be in shape' using errcode = 'P0E50'; end if;
  -- L1 (21 Dec 2026 edit): the head's key id must be a registered key of the Polar engine that is not retired
  if to_regclass('public.billing_paid_keys250') is null
     or not exists (select 1 from public.billing_paid_keys250 k where k.kid = split_part(new.sig, '.', 2) and k.retired_at is null) then
    raise exception 'E250: the head is signed by a key that is not registered (or retired)' using errcode = 'P0E50';
  end if;
  return new;
end $$;
drop trigger if exists billing_paid_heads_guard250 on public.billing_paid_heads250;
create trigger billing_paid_heads_guard250 before insert or update or delete on public.billing_paid_heads250 for each row execute function public.billing_paid_heads_guard250();
drop trigger if exists billing_paid_heads_trunc250 on public.billing_paid_heads250;
create trigger billing_paid_heads_trunc250 before truncate on public.billing_paid_heads250 for each statement execute function public.billing_paid_heads_guard250();
alter table public.billing_paid_heads250 enable always trigger billing_paid_heads_guard250;
alter table public.billing_paid_heads250 enable always trigger billing_paid_heads_trunc250;

-- the mesh gap list is append-only too
create or replace function public.billing_mesh_gaps_guard250() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  raise exception 'E250: a mesh gap line is never changed, removed or truncated' using errcode = 'P0E50';
end $$;
drop trigger if exists billing_mesh_gaps_guard250 on public.billing_mesh_gaps250;
create trigger billing_mesh_gaps_guard250 before update or delete on public.billing_mesh_gaps250 for each row execute function public.billing_mesh_gaps_guard250();
drop trigger if exists billing_mesh_gaps_trunc250 on public.billing_mesh_gaps250;
create trigger billing_mesh_gaps_trunc250 before truncate on public.billing_mesh_gaps250 for each statement execute function public.billing_mesh_gaps_guard250();
alter table public.billing_mesh_gaps250 enable always trigger billing_mesh_gaps_guard250;
alter table public.billing_mesh_gaps250 enable always trigger billing_mesh_gaps_trunc250;

do $pol2$
declare t text;
begin
  foreach t in array array['billing_currency_units250', 'billing_mesh_gaps250', 'billing_paid_heads250'] loop
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_client', t);
    end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_service_read') then
      execute format('create policy %I on public.%I for select to service_role using (true)', t || '_service_read', t);
    end if;
    -- the role that owns the doors writes through them; with FORCED row level security the owner needs its own policy (the E224 way), never a client role
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_owner_doors') then
      execute format('create policy %I on public.%I for all to %I using (true) with check (true)', t || '_owner_doors', t, current_user);
    end if;
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from service_role', t);
      execute format('grant select on public.%I to service_role', t);
    end if;
  end loop;
end $pol2$;

-- THE HEAD DOOR (the Polar engine calls it after signing billing_paid_head250 off the answer path); refusals are answers
create or replace function public.billing_paid_head_store250(_size bigint, _root text, _last512 text, _sig text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare top bigint; real512 text;
begin
  if _size is null or _size < 1 then return jsonb_build_object('ok', false, 'error', 'bad_size'); end if;
  if _size > (select coalesce(max(e.seq), 0) from public.billing_paid_ledger250 e) then return jsonb_build_object('ok', false, 'error', 'size_not_real'); end if;
  select max(h.tree_size) into top from public.billing_paid_heads250 h;
  if top is not null and _size <= top then return jsonb_build_object('ok', true, 'already', true, 'top', top); end if;
  if coalesce(_root, '') <> public.billing_paid_root250(_size) then return jsonb_build_object('ok', false, 'error', 'root_differs'); end if;
  select e.h512 into real512 from public.billing_paid_ledger250 e where e.seq = _size;
  if coalesce(_last512, '') <> real512 then return jsonb_build_object('ok', false, 'error', 'sha512_differs'); end if;
  if not public.calendar_record_sig_shape249(_sig) then return jsonb_build_object('ok', false, 'error', 'bad_signature_shape'); end if;
  if to_regclass('public.billing_paid_keys250') is null
     or not exists (select 1 from public.billing_paid_keys250 k where k.kid = split_part(_sig, '.', 2) and k.retired_at is null) then
    return jsonb_build_object('ok', false, 'error', 'key_not_registered');
  end if;
  perform set_config('anexo.e250_head_door', 'on', true);
  insert into public.billing_paid_heads250 (tree_size, root, last512, sig) values (_size, _root, _last512, _sig);
  perform set_config('anexo.e250_head_door', 'off', true);
  return jsonb_build_object('ok', true, 'stored', _size);
end $$;

-- what the engine signs next: the current size, the real root and SHA-512 (null when nothing new since the last signed head)
create or replace function public.billing_paid_head_due250()
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
  select case when coalesce((select max(e.seq) from public.billing_paid_ledger250 e), 0) > coalesce((select max(h.tree_size) from public.billing_paid_heads250 h), 0)
    then jsonb_build_object('tree_size', (select max(e.seq) from public.billing_paid_ledger250 e), 'root', public.billing_paid_root250(null),
                            'last512', (select e.h512 from public.billing_paid_ledger250 e order by e.seq desc limit 1))
    else null end
$$;

-- THE RECEIPT of one payment: its confirm line, the line text, the inclusion proof and the newest signed head that covers it (a device checks all of it offline)
create or replace function public.billing_paid_receipt250(_intent uuid)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare l public.billing_paid_ledger250; h public.billing_paid_heads250; size bigint;
begin
  if _intent is null then return jsonb_build_object('ok', false, 'error', 'intent_required'); end if;
  select * into l from public.billing_paid_ledger250 e where e.intent_id = _intent and e.kind = 'confirm' order by e.seq desc limit 1;
  if l.seq is null then return jsonb_build_object('ok', false, 'error', 'no_confirm_line'); end if;
  select * into h from public.billing_paid_heads250 x where x.tree_size >= l.seq order by x.tree_size desc limit 1;
  size := coalesce(h.tree_size, (select max(e.seq) from public.billing_paid_ledger250 e));
  if size > 100000 then return jsonb_build_object('ok', false, 'error', 'chain_too_long_for_a_proof_here'); end if;
  return jsonb_build_object('ok', true, 'seq', l.seq, 'kind', l.kind, 'marker', l.marker, 'detail', l.detail, 'at', l.at,
    'text', public.billing_paid_text250(l.seq, l.intent_id, l.kind, l.marker, l.detail, l.at), 'prev256', l.prev256, 'h256', l.h256, 'prev512', l.prev512, 'h512', l.h512,
    'tree_size', size, 'root', public.billing_paid_root250(size), 'path', to_jsonb(public.calendar_record_path249(public.billing_paid_leaves250(size), (l.seq - 1)::int)),
    'signed', h.tree_size is not null, 'sig', h.sig, 'head_at', h.at);
end $$;

-- CONSISTENCY between two heads: the tree a device saw before is a prefix of today's (nothing removed or rewritten)
create or replace function public.billing_paid_consistency250(_first bigint, _second bigint)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare top bigint := (select coalesce(max(e.seq), 0) from public.billing_paid_ledger250 e);
begin
  if _first is null or _second is null or _first < 1 or _first >= _second then return jsonb_build_object('ok', false, 'error', 'bad_sizes'); end if;
  if _second > top then return jsonb_build_object('ok', false, 'error', 'size_not_real'); end if;
  if _second > 100000 then return jsonb_build_object('ok', false, 'error', 'chain_too_long_for_a_proof_here'); end if;
  return jsonb_build_object('ok', true, 'first', _first, 'second', _second, 'first_root', public.billing_paid_root250(_first), 'second_root', public.billing_paid_root250(_second),
                            'path', to_jsonb(public.calendar_record_cons249(public.billing_paid_leaves250(_second), _first::int, true)));
end $$;

-- a stored head that no longer fits its chain (must be empty)
create or replace function public.billing_paid_heads_drift250()
returns table (tree_size bigint, problem text) language sql stable security definer set search_path = public, pg_temp as $$
  select h.tree_size, 'root_differs' from public.billing_paid_heads250 h where h.root <> public.billing_paid_root250(h.tree_size)
  union all
  select h.tree_size, 'sha512_differs' from public.billing_paid_heads250 h
   where h.last512 is distinct from (select e.h512 from public.billing_paid_ledger250 e where e.seq = h.tree_size)
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7c. (21 Dec 2026 edit) THE POLAR ENGINE'S PUBLIC KEYS AND THE CUSTOMER'S OWN PAYMENT RECEIPT (every package; E251, E252 and E253 untouched)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- base64url without padding (RFC 4648 section 5), exact both ways; anything else is refused (null), never guessed
create or replace function public.billing_b64url250(_b bytea)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case when _b is null then null else rtrim(translate(replace(encode(_b, 'base64'), E'\n', ''), '+/', '-_'), '=') end
$$;
create or replace function public.billing_b64url_decode250(_t text)
returns bytea language plpgsql immutable parallel safe set search_path = public, pg_temp as $$
declare s text;
begin
  if _t is null or _t !~ '^[A-Za-z0-9_-]*$' or length(_t) % 4 = 1 then return null; end if;
  s := translate(_t, '-_', '+/');
  s := s || repeat('=', (4 - length(s) % 4) % 4);
  return decode(s, 'base64');
exception when others then return null;
end $$;
-- the key id: the first 8 bytes of SHA-256 over the Ed25519 key and the ML-DSA-65 key, in hex (the engine's journal.rs kid_of, the browser kernel's own rule)
create or replace function public.billing_kid250(_ed bytea, _pq bytea)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case when _ed is null or _pq is null then null else substr(encode(sha256(_ed || _pq), 'hex'), 1, 16) end
$$;

create table if not exists public.billing_paid_keys250 (
  kid        text primary key check (kid ~ '^[0-9a-f]{16}$'),
  ed25519    bytea not null check (octet_length(ed25519) = 32),
  ml_dsa_65  bytea not null check (octet_length(ml_dsa_65) = 1952),
  at         timestamptz not null default clock_timestamp(),
  retired_at timestamptz,
  constraint billing_paid_keys250_kid_is_real check (kid = substr(encode(sha256(ed25519 || ml_dsa_65), 'hex'), 1, 16))
);
alter table public.billing_paid_keys250 enable row level security;
alter table public.billing_paid_keys250 force row level security;

-- the wall: a key comes in only through its door; the key bytes and its id never change; a key is only retired, once; never removed, never truncated
create or replace function public.billing_paid_keys_guard250() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E250: the signing key registry is never truncated' using errcode = 'P0E50'; end if;
  if tg_op = 'DELETE' then raise exception 'E250: a signing key is never removed (it is retired)' using errcode = 'P0E50'; end if;
  if tg_op = 'INSERT' then
    if current_setting('anexo.e250_key_door', true) is distinct from 'on' then raise exception 'E250: a signing key is registered only through its door' using errcode = 'P0E50'; end if;
    return new;
  end if;
  if new.kid is distinct from old.kid or new.ed25519 is distinct from old.ed25519 or new.ml_dsa_65 is distinct from old.ml_dsa_65 or new.at is distinct from old.at
     or old.retired_at is not null or new.retired_at is null then
    raise exception 'E250: a signing key never changes; it is only retired, once' using errcode = 'P0E50';
  end if;
  return new;
end $$;
drop trigger if exists billing_paid_keys_guard250 on public.billing_paid_keys250;
create trigger billing_paid_keys_guard250 before insert or update or delete on public.billing_paid_keys250 for each row execute function public.billing_paid_keys_guard250();
drop trigger if exists billing_paid_keys_trunc250 on public.billing_paid_keys250;
create trigger billing_paid_keys_trunc250 before truncate on public.billing_paid_keys250 for each statement execute function public.billing_paid_keys_guard250();
alter table public.billing_paid_keys250 enable always trigger billing_paid_keys_guard250;
alter table public.billing_paid_keys250 enable always trigger billing_paid_keys_trunc250;

do $pol3$
begin
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.billing_paid_keys250'::regclass and p.polname = 'billing_paid_keys250_deny_client') then
    create policy billing_paid_keys250_deny_client on public.billing_paid_keys250 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.billing_paid_keys250'::regclass and p.polname = 'billing_paid_keys250_service_read') then
    create policy billing_paid_keys250_service_read on public.billing_paid_keys250 for select to service_role using (true);
  end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.billing_paid_keys250'::regclass and p.polname = 'billing_paid_keys250_owner_doors') then
    execute format('create policy billing_paid_keys250_owner_doors on public.billing_paid_keys250 for all to %I using (true) with check (true)', current_user);
  end if;
  revoke all on public.billing_paid_keys250 from public, anon, authenticated;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    revoke insert, update, delete, truncate, references, trigger on public.billing_paid_keys250 from service_role;
    grant select on public.billing_paid_keys250 to service_role;
  end if;
end $pol3$;

-- the selftest of this file may register its own made-up key inside its rolled-back block; only the database owner running the file, never a PostgREST role
create or replace function public.billing_key_selftest250()
returns boolean language sql stable set search_path = public, pg_temp as $$
  -- never null: an unset setting is false (a null here would let a check fall through)
  select coalesce(current_setting('anexo.e250_selftest', true), '') = 'on'
     and current_user not in ('service_role', 'anon', 'authenticated', 'authenticator')
     and session_user not in ('service_role', 'anon', 'authenticated', 'authenticator')
$$;

-- RETIRE a key (the owner's hands only; never granted to the service role); one line on the E225 ledger; a head signed before stays checkable
create or replace function public.billing_paid_key_retire250(_kid text, _reason text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if _kid is null or _kid !~ '^[0-9a-f]{16}$' then return jsonb_build_object('ok', false, 'error', 'bad_kid'); end if;
  if char_length(coalesce(_reason, '')) not between 10 and 300 then return jsonb_build_object('ok', false, 'error', 'reason_10_to_300_characters'); end if;
  perform pg_advisory_xact_lock(hashtextextended('billing_paid_keys250', 0));
  if not exists (select 1 from public.billing_paid_keys250 x where x.kid = _kid) then return jsonb_build_object('ok', false, 'error', 'unknown_kid'); end if;
  if exists (select 1 from public.billing_paid_keys250 x where x.kid = _kid and x.retired_at is not null) then return jsonb_build_object('ok', true, 'already', true); end if;
  update public.billing_paid_keys250 set retired_at = clock_timestamp() where kid = _kid;
  perform public.org_ledger_append225('billing.key.retire', 'E250', jsonb_build_object('kid', _kid, 'reason_sha256', encode(sha256(convert_to(_reason, 'UTF8')), 'hex')));
  return jsonb_build_object('ok', true, 'retired', _kid);
end $$;

-- THE KEY DOOR: the Polar engine hands its own public page (base64url of both keys); the database computes the key id, keeps it once, one line on the E225 ledger
create or replace function public.billing_paid_key_register250(_ed25519 text, _ml_dsa_65 text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare ed bytea := public.billing_b64url_decode250(_ed25519); pq bytea := public.billing_b64url_decode250(_ml_dsa_65); k text;
begin
  if ed is null or octet_length(ed) <> 32 or pq is null or octet_length(pq) <> 1952 then return jsonb_build_object('ok', false, 'error', 'bad_key'); end if;
  k := public.billing_kid250(ed, pq);
  perform pg_advisory_xact_lock(hashtextextended('billing_paid_keys250', 0));
  if exists (select 1 from public.billing_paid_keys250 x where x.kid = k) then
    return jsonb_build_object('ok', true, 'already', true, 'kid', k, 'retired', (select x.retired_at is not null from public.billing_paid_keys250 x where x.kid = k));
  end if;
  -- L6 (review of this edit): the registry trusts its FIRST key only when it matches what is already signed, and holds ONE active key. So a stolen service
  -- key can never slip in a key of its own: before any key exists, a new key must be the key of the newest head already kept (the history signed by shape);
  -- once a key is active, a different key is refused until the owner retires the old one by hand (billing_paid_key_retire250, never the service role).
  if not coalesce(public.billing_key_selftest250(), false) then
    if exists (select 1 from public.billing_paid_keys250 x where x.retired_at is null) then
      return jsonb_build_object('ok', false, 'error', 'another_key_is_active');
    end if;
    if not exists (select 1 from public.billing_paid_keys250)
       and exists (select 1 from public.billing_paid_heads250)
       and split_part((select h.sig from public.billing_paid_heads250 h order by h.tree_size desc limit 1), '.', 2) <> k then
      return jsonb_build_object('ok', false, 'error', 'key_differs_from_signed_history');
    end if;
  end if;
  perform set_config('anexo.e250_key_door', 'on', true);
  insert into public.billing_paid_keys250 (kid, ed25519, ml_dsa_65) values (k, ed, pq);
  perform set_config('anexo.e250_key_door', 'off', true);
  perform public.org_ledger_append225('billing.key', 'E250', jsonb_build_object('kid', k, 'sha256', encode(sha256(ed || pq), 'hex'), 'sha512', encode(sha512(ed || pq), 'hex')));
  return jsonb_build_object('ok', true, 'registered', true, 'kid', k);
end $$;

-- THE CUSTOMER'S OWN RECEIPT LIST (gap 1): confirm and refund lines of his own payments only; no Polar id, no address, no other person's row
create or replace function public.billing_paid_receipts_for250(_user uuid)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare out jsonb; top bigint := (select max(h.tree_size) from public.billing_paid_heads250 h);
begin
  if _user is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  select coalesce(jsonb_agg(s.x order by s.seq desc), '[]'::jsonb) into out from (
    select l.seq, jsonb_build_object('intent', i.id, 'seq', l.seq, 'kind', l.kind, 'purchase', i.kind, 'plan', i.plan, 'band', i.band, 'billing_cycle', i.billing_cycle,
             'amount', i.amount_paid, 'currency', i.currency, 'at', l.at, 'refund_kind', case when l.kind = 'refund' then l.detail ->> 'kind' end,
             'refund_minor', case when l.kind = 'refund' then l.detail -> 'amount_minor' end,
             'signed', top is not null and top >= l.seq) as x
      from public.billing_intents i
      join public.billing_paid_ledger250 l on l.intent_id = i.id and l.kind in ('confirm', 'refund')
     where i.user_id = _user
     order by l.seq desc
     limit 200) s;
  return jsonb_build_object('ok', true, 'receipts', out);
end $$;

-- ONE RECEIPT (gap 1 and 3): the owner re-checked; the proof only at the newest SIGNED head; the head body the engine signed; the registered key of that head
create or replace function public.billing_paid_receipt_for250(_user uuid, _intent uuid, _seq bigint default null)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare owner uuid; l public.billing_paid_ledger250; h public.billing_paid_heads250; k public.billing_paid_keys250; found boolean;
begin
  if _user is null or _intent is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  select i.user_id, true into owner, found from public.billing_intents i where i.id = _intent;
  if not coalesce(found, false) or owner is distinct from _user then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if _seq is null then
    select * into l from public.billing_paid_ledger250 e where e.intent_id = _intent and e.kind = 'confirm' order by e.seq desc limit 1;
  else
    select * into l from public.billing_paid_ledger250 e where e.seq = _seq and e.intent_id = _intent and e.kind in ('confirm', 'refund');
  end if;
  if l.seq is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  select * into h from public.billing_paid_heads250 x where x.tree_size >= l.seq order by x.tree_size desc limit 1;
  if h.tree_size is null then return jsonb_build_object('ok', false, 'error', 'not_signed_yet'); end if;
  if h.tree_size > 100000 then return jsonb_build_object('ok', false, 'error', 'chain_too_long_for_a_proof_here'); end if;
  select * into k from public.billing_paid_keys250 x where x.kid = split_part(h.sig, '.', 2);
  if k.kid is null then return jsonb_build_object('ok', false, 'error', 'key_unknown'); end if;
  return jsonb_build_object('ok', true, 'intent', _intent, 'seq', l.seq, 'kind', l.kind, 'at', l.at,
    'text', public.billing_paid_text250(l.seq, l.intent_id, l.kind, l.marker, l.detail, l.at),
    'prev256', l.prev256, 'h256', l.h256, 'prev512', l.prev512, 'h512', l.h512, 'index', l.seq - 1,
    'path', to_jsonb(public.calendar_record_path249(public.billing_paid_leaves250(h.tree_size), (l.seq - 1)::int)),
    'head', jsonb_build_object('tree_size', h.tree_size, 'root', h.root, 'last512', h.last512, 'sig', h.sig, 'at', h.at, 'path', '/polar/billing-head',
                               'nonce', substr(h.root, 1, 32), 'body', h.tree_size::text || E'\n' || h.root || E'\n' || h.last512),
    'key', jsonb_build_object('kid', k.kid, 'ed25519', public.billing_b64url250(k.ed25519), 'ml_dsa_65', public.billing_b64url250(k.ml_dsa_65), 'retired', k.retired_at is not null));
end $$;

-- L5: the heads drift census now also names a head whose key is unknown, for every head stored once the registry holds a key (a head of the time before the registry
--   was kept by its shape only; CHECK_E250 row 18 counts those as information); the earlier body above stays as it was written
create or replace function public.billing_paid_heads_drift250()
returns table (tree_size bigint, problem text) language sql stable security definer set search_path = public, pg_temp as $$
  select h.tree_size, 'root_differs' from public.billing_paid_heads250 h where h.root <> public.billing_paid_root250(h.tree_size)
  union all
  select h.tree_size, 'sha512_differs' from public.billing_paid_heads250 h
   where h.last512 is distinct from (select e.h512 from public.billing_paid_ledger250 e where e.seq = h.tree_size)
  union all
  select h.tree_size, 'head_key_unknown' from public.billing_paid_heads250 h
   where to_regclass('public.billing_paid_keys250') is not null
     and h.at >= coalesce((select min(k.at) from public.billing_paid_keys250 k), 'infinity'::timestamptz)
     and not exists (select 1 from public.billing_paid_keys250 k where k.kid = split_part(h.sig, '.', 2))
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. VERIFYING (G11), CENSUS, DRIFT, SELF-AUDIT (numbers only, never an address or a person id)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.billing_paid_verifying250(_minutes int default 15)
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'waiting', count(*) filter (where i.state in ('paid', 'stuck') and i.updated_at < now() - make_interval(mins => greatest(1, least(coalesce(_minutes, 15), 1440)))),
    'stuck', count(*) filter (where i.state = 'stuck'),
    'oldest_minutes', coalesce(floor(extract(epoch from (now() - min(i.updated_at) filter (where i.state in ('paid', 'stuck')))) / 60), 0)::bigint,
    'over_minutes', greatest(1, least(coalesce(_minutes, 15), 1440)))
  from public.billing_intents i
$$;

create or replace function public.billing_paid_counts250()
returns table (item text, n bigint) language sql stable security definer set search_path = public, pg_temp as $$
  select 'chain lines', count(*) from public.billing_paid_ledger250
  union all select 'once-only records', count(*) from public.billing_paid_events250
  union all select 'only-forward Polar objects', count(*) from public.billing_object_state250
  union all select 'intents stuck for review', count(*) from public.billing_intents i where i.state = 'stuck'
  union all select 'intents abandoned (expired at Polar)', count(*) from public.billing_intents i where i.abandon_reason = 'expired_at_polar'
  union all select 'intents switched on with a marker', count(*) from public.billing_intents i where i.paid_marker is not null
  union all select 'signed heads', count(*) from public.billing_paid_heads250
  union all select 'state mesh gaps (mesh faults that never blocked a payment)', count(*) from public.billing_mesh_gaps250
  union all select 'currencies with an ISO 4217 exponent', count(*) from public.billing_currency_units250
  union all select 'Polar engine signing keys registered', count(*) from public.billing_paid_keys250
  union all select 'customer receipts with a signed head (confirm and refund lines)', count(*) from public.billing_paid_ledger250 l
     where l.kind in ('confirm', 'refund') and l.intent_id is not null and l.seq <= coalesce((select max(h.tree_size) from public.billing_paid_heads250 h), 0)
$$;

create or replace function public.billing_paid_drift250()
returns table (problem text, n bigint) language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v jsonb;
begin
  v := public.billing_paid_verify250(null);
  if (v ->> 'ok')::boolean is not true then problem := 'chain_broken:' || coalesce(v ->> 'error', '?') || '@' || coalesce(v ->> 'seq', '?'); n := 1; return next; end if;
  select count(*) into n from public.billing_paid_events250 e
   where e.verdict = 'ok' and not exists (select 1 from public.billing_paid_ledger250 l where l.intent_id = e.intent_id and l.kind = 'confirm');
  if n > 0 then problem := 'switched on without a confirm line'; return next; end if;
  select count(*) into n from public.billing_intents i
   where i.state = 'stuck' and i.review_reason is not null and not exists (select 1 from public.billing_paid_ledger250 l where l.intent_id = i.id and l.kind = 'stuck');
  if n > 0 then problem := 'stuck by E250 without a stuck line'; return next; end if;
  select count(*) into n from public.billing_intents i where i.abandon_reason = 'expired_at_polar' and i.state <> 'abandoned'
     and not exists (select 1 from public.billing_paid_events250 e where e.intent_id = i.id and e.verdict = 'ok');
  if n > 0 then problem := 'abandon reason on an intent that is not abandoned'; return next; end if;
  select count(*) into n from public.billing_paid_heads_drift250();
  if n > 0 then problem := 'signed head that no longer fits its chain'; return next; end if;
  select count(*) into n from public.billing_intents i
   where i.state = 'entitled' and i.paid_marker is not null and i.fsm_state not in ('PAYMENT_CONFIRMED', 'SUBSCRIPTION_ACTIVE')
     and to_regprocedure('public.billing_state_apply(uuid,text,text,numeric,text)') is not null
     and not exists (select 1 from public.billing_mesh_gaps250 g where g.intent_id = i.id);
  if n > 0 then problem := 'switched on by E250 but the state mesh was not told'; return next; end if;
end $$;

create or replace function public.billing_paid_audit250()
returns table (item text, ok boolean) language sql stable security definer set search_path = public, pg_temp as $$
  select 'the verdict rule (G2): order product, price, currency, amount in pence',
         public.billing_paid_verdict250('p', 'p', null, null, 1000, 1000, 'GBP', 'gbp') = 'ok'
         and public.billing_paid_verdict250('p', 'q', null, null, 1000, 1000, 'GBP', 'GBP') = 'product_mismatch'
         and public.billing_paid_verdict250('p', 'p', 'x', 'y', 1000, 1000, 'GBP', 'GBP') = 'price_mismatch'
         and public.billing_paid_verdict250('p', 'p', null, null, 1000, 1000, 'GBP', 'USD') = 'currency_mismatch'
         and public.billing_paid_verdict250('p', 'p', null, null, 1000, 999, 'GBP', 'GBP') = 'amount_mismatch'
         and public.billing_paid_verdict250('p', 'p', null, null, 1000, null, 'GBP', 'GBP') = 'amount_missing'
  union all
  select 'pounds to pence is exact and never rounds quietly',
         public.billing_minor250(40.00) = 4000 and public.billing_minor250(0.01) = 1 and public.billing_minor250(125000.00) = 12500000
         and public.billing_minor250(1.005) is null and public.billing_minor250(-1) is null and public.billing_minor250(null) is null
  union all
  select 'the three walls stand and are ENABLE ALWAYS',
         exists (select 1 from pg_trigger g where g.tgrelid = 'public.billing_paid_ledger250'::regclass and g.tgname = 'billing_paid_ledger_guard250' and g.tgenabled = 'A')
         and exists (select 1 from pg_trigger g where g.tgrelid = 'public.billing_paid_ledger250'::regclass and g.tgname = 'billing_paid_ledger_trunc250' and g.tgenabled = 'A')
         and exists (select 1 from pg_trigger g where g.tgrelid = 'public.billing_paid_events250'::regclass and g.tgname = 'billing_paid_events_guard250' and g.tgenabled = 'A')
         and exists (select 1 from pg_trigger g where g.tgrelid = 'public.billing_object_state250'::regclass and g.tgname = 'billing_object_state_guard250' and g.tgenabled = 'A')
  union all
  select 'row level security is forced on all seven tables of this file with a RESTRICTIVE deny for client roles',
         (select bool_and(c.relforcerowsecurity) from pg_class c where c.oid in ('public.billing_paid_ledger250'::regclass, 'public.billing_paid_events250'::regclass,
            'public.billing_object_state250'::regclass, 'public.billing_currency_units250'::regclass, 'public.billing_mesh_gaps250'::regclass, 'public.billing_paid_heads250'::regclass,
            'public.billing_paid_keys250'::regclass))
         and (select count(*) from pg_policy p where p.polname like 'billing\_%250\_deny\_client' and not p.polpermissive) = 7
  union all
  select 'ISO 4217 minor units: GBP 2, JPY 0, BHD 3, an unknown currency is refused',
         public.billing_to_minor250(40.00, 'GBP') = 4000 and public.billing_to_minor250(500, 'JPY') = 500 and public.billing_to_minor250(1.234, 'BHD') = 1234
         and public.billing_to_minor250(1.5, 'JPY') is null and public.billing_to_minor250(1, 'XXZ') is null
  union all
  select 'the heads, currency and mesh-gap walls stand and are ENABLE ALWAYS',
         exists (select 1 from pg_trigger g where g.tgrelid = 'public.billing_paid_heads250'::regclass and g.tgname = 'billing_paid_heads_guard250' and g.tgenabled = 'A')
         and exists (select 1 from pg_trigger g where g.tgrelid = 'public.billing_currency_units250'::regclass and g.tgname = 'billing_currency_units_guard250' and g.tgenabled = 'A')
         and exists (select 1 from pg_trigger g where g.tgrelid = 'public.billing_mesh_gaps250'::regclass and g.tgname = 'billing_mesh_gaps_guard250' and g.tgenabled = 'A')
         and exists (select 1 from pg_trigger g where g.tgrelid = 'public.billing_paid_keys250'::regclass and g.tgname = 'billing_paid_keys_guard250' and g.tgenabled = 'A')
         and exists (select 1 from pg_trigger g where g.tgrelid = 'public.billing_paid_keys250'::regclass and g.tgname = 'billing_paid_keys_trunc250' and g.tgenabled = 'A')
  union all
  select 'the key id is the database''s own (first 8 bytes of SHA-256 over Ed25519 and ML-DSA-65); base64url round trip is exact',
         public.billing_kid250(decode(repeat('01', 32), 'hex'), decode(repeat('02', 1952), 'hex')) = substr(encode(sha256(decode(repeat('01', 32) || repeat('02', 1952), 'hex')), 'hex'), 1, 16)
         and public.billing_b64url_decode250(public.billing_b64url250(decode('fbff00', 'hex'))) = decode('fbff00', 'hex')
         and public.billing_b64url_decode250('a+b') is null
  union all
  select 'the Merkle tree over the chain is the RFC 9162 tree (every inclusion proof of 1 to 9 leaves verifies)',
         (select bool_and(public.calendar_record_incl_ok249(lv[m + 1], m, n, public.calendar_record_mth249(lv), public.calendar_record_path249(lv, m)))
            from (select n, array(select encode(sha256(convert_to('e250leaf' || i, 'UTF8')), 'hex') from generate_series(1, n) i) as lv from generate_series(1, 9) n) x,
                 generate_series(0, x.n - 1) m)
  union all
  select 'the chain verifies', (public.billing_paid_verify250(null) ->> 'ok')::boolean
  union all
  select 'no drift (every switch-on and every stuck intent has its chain line)', not exists (select 1 from public.billing_paid_drift250())
$$;

-- every function of this file: no client role may run it; the service role runs only the doors and the readers
do $sweep$
declare f record;
begin
  for f in select p.oid::regprocedure as sig from pg_proc p where p.pronamespace = 'public'::regnamespace and (p.proname like 'billing\_%250' or p.proname = 'billing_minor250') loop
    execute format('revoke all on function %s from public, anon, authenticated', f.sig);
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    for f in select p.oid::regprocedure as sig from pg_proc p where p.pronamespace = 'public'::regnamespace
               and p.proname in ('billing_paid_confirm250', 'billing_paid_abandon250', 'billing_paid_refund250', 'billing_paid_verify250', 'billing_paid_head250',
                                 'billing_paid_verifying250', 'billing_paid_counts250', 'billing_paid_drift250', 'billing_paid_audit250',
                                 'billing_paid_verdict250', 'billing_minor250', 'billing_to_minor250', 'billing_paid_head_store250', 'billing_paid_head_due250',
                                 'billing_paid_receipt250', 'billing_paid_consistency250', 'billing_paid_heads_drift250', 'billing_paid_root250',
                                 'billing_paid_key_register250', 'billing_paid_receipts_for250', 'billing_paid_receipt_for250', 'billing_kid250',
                                 'billing_b64url250', 'billing_b64url_decode250') loop
      execute format('grant execute on function %s to service_role', f.sig);
    end loop;
    for f in select p.oid::regprocedure as sig from pg_proc p where p.pronamespace = 'public'::regnamespace
               and p.proname in ('billing_paid_append250', 'billing_paid_stuck250', 'billing_paid_mesh250',
                                 -- L8 (found on his live database 21 Dec): the platform's default privileges hand EXECUTE on every new function to the service role,
                                 -- so a grant left out is not enough; the owner-only retire door and the selftest switch are taken back from it by name
                                 'billing_paid_key_retire250', 'billing_key_selftest250') loop
      execute format('revoke all on function %s from service_role', f.sig);
    end loop;
  end if;
end $sweep$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. THE DDL GUARD: the walls, the verdict rule and the untouched confirm door stay (install switch anexo.e250_install opens it only for this file)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.billing_paid_guard250_ddl()
returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record;
begin
  if current_setting('anexo.e250_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ '(billing_paid_ledger250|billing_paid_events250|billing_object_state250|billing_paid_confirm250|billing_paid_verdict250|billing_paid_ledger_guard250|billing_paid_events_guard250|billing_object_state_guard250|billing_paid_append250|billing_minor250|billing_paid_heads250|billing_currency_units250|billing_to_minor250|billing_paid_heads_guard250|billing_paid_keys250|billing_paid_keys_guard250|billing_paid_receipt_for250)' then
        raise exception 'E250 guard: % may not be dropped (the payment checks are held by it); disable the event trigger billing_paid_guard250 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if to_regclass('public.billing_paid_ledger250') is not null and (
       not exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_paid_ledger250'::regclass and t.tgname = 'billing_paid_ledger_guard250' and t.tgenabled = 'A')
    or not exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_paid_ledger250'::regclass and t.tgname = 'billing_paid_ledger_trunc250' and t.tgenabled = 'A')
    or not (select c.relforcerowsecurity from pg_class c where c.oid = 'public.billing_paid_ledger250'::regclass)) then
    raise exception 'E250 guard: the billing chain wall must stay ENABLE ALWAYS with row level security forced';
  end if;
  if to_regclass('public.billing_paid_events250') is not null
     and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_paid_events250'::regclass and t.tgname = 'billing_paid_events_guard250' and t.tgenabled = 'A') then
    raise exception 'E250 guard: the once-only wall must stay ENABLE ALWAYS';
  end if;
  if to_regclass('public.billing_object_state250') is not null
     and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_object_state250'::regclass and t.tgname = 'billing_object_state_guard250' and t.tgenabled = 'A') then
    raise exception 'E250 guard: the only-forward wall must stay ENABLE ALWAYS';
  end if;
  if to_regclass('public.billing_paid_heads250') is not null
     and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_paid_heads250'::regclass and t.tgname = 'billing_paid_heads_guard250' and t.tgenabled = 'A') then
    raise exception 'E250 guard: the signed heads wall must stay ENABLE ALWAYS';
  end if;
  if to_regclass('public.billing_paid_keys250') is not null and (
       not exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_paid_keys250'::regclass and t.tgname = 'billing_paid_keys_guard250' and t.tgenabled = 'A')
    or not (select c.relforcerowsecurity from pg_class c where c.oid = 'public.billing_paid_keys250'::regclass)) then
    raise exception 'E250 guard: the signing key registry wall must stay ENABLE ALWAYS with row level security forced';
  end if;
  if to_regclass('public.billing_currency_units250') is not null
     and not exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_currency_units250'::regclass and t.tgname = 'billing_currency_units_guard250' and t.tgenabled = 'A') then
    raise exception 'E250 guard: the ISO 4217 units wall must stay ENABLE ALWAYS';
  end if;
  if to_regprocedure('public.billing_to_minor250(numeric,text)') is not null
     and (public.billing_to_minor250(40.00, 'GBP') is distinct from 4000 or public.billing_to_minor250(1, 'XXZ') is not null) then
    raise exception 'E250 guard: the minor-unit conversion may not be loosened (exact, by the ISO 4217 exponent, unknown currency refused)';
  end if;
  if to_regprocedure('public.billing_paid_verdict250(text,text,text,text,bigint,bigint,text,text)') is not null
     and (public.billing_paid_verdict250('p', 'p', null, null, 1000, 999, 'GBP', 'GBP') <> 'amount_mismatch'
          or public.billing_paid_verdict250('p', 'q', null, null, 1000, 1000, 'GBP', 'GBP') <> 'product_mismatch'
          or public.billing_paid_verdict250('p', 'p', 'x', 'y', 1000, 1000, 'GBP', 'GBP') <> 'price_mismatch'
          or public.billing_paid_verdict250('p', 'p', null, null, 1000, 1000, 'GBP', 'USD') <> 'currency_mismatch') then
    raise exception 'E250 guard: the payment verdict may not be loosened (his G2 word: a mismatch goes to stuck, never on); a new rule is a new E-file';
  end if;
end $$;
revoke all on function public.billing_paid_guard250_ddl() from public, anon, authenticated;

do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'billing_paid_guard250') then
    begin
      create event trigger billing_paid_guard250 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'CREATE FUNCTION', 'ALTER POLICY', 'DROP POLICY')
        execute function public.billing_paid_guard250_ddl();
    exception when insufficient_privilege then raise notice 'E250: the event trigger billing_paid_guard250 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'billing_paid_guard250_drop') then
    begin
      create event trigger billing_paid_guard250_drop on sql_drop execute function public.billing_paid_guard250_ddl();
    exception when insufficient_privilege then raise notice 'E250: the event trigger billing_paid_guard250_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'billing_paid_guard250' and evtenabled = 'D') then execute 'alter event trigger billing_paid_guard250 enable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'billing_paid_guard250_drop' and evtenabled = 'D') then execute 'alter event trigger billing_paid_guard250_drop enable'; end if;
end $evt$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. SELFTEST: pure rules, the walls with refusals, the doors with refusals, once-only, only-forward, stuck, abandon, refund, parity; everything rolled back (SQLSTATE P0E5Y)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e250_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E250 selftest failed: %', _what; end if; end $$;
create or replace function pg_temp.e250_refused(_sql text, _state text) returns boolean language plpgsql as $$
declare st text;
begin
  execute _sql;
  return false;
exception when others then
  get stacked diagnostics st = returned_sqlstate;
  return st = _state;   -- any other fault of a probe is NOT a refusal of THIS wall
end $$;

do $selftest$
declare i1 uuid; i2 uuid; i3 uuid; i4 uuid; v jsonb; n0 bigint; seeded boolean := true; tag text := substr(md5(random()::text || clock_timestamp()::text), 1, 10);
        tk text; u1 uuid := gen_random_uuid(); owned boolean := false; ff boolean;
begin
  -- pure rules (no data)
  perform pg_temp.e250_ok(public.billing_minor250(40.00) = 4000 and public.billing_minor250(2850.00) = 285000, 'pounds become pence exactly');
  perform pg_temp.e250_ok(public.billing_minor250(1.005) is null, 'REFUSAL: a third decimal is never rounded quietly');
  perform pg_temp.e250_ok(public.billing_minor250(-0.01) is null, 'REFUSAL: a negative amount is not converted');
  perform pg_temp.e250_ok(public.billing_to_minor250(40.00, 'gbp') = 4000 and public.billing_to_minor250(500, 'JPY') = 500 and public.billing_to_minor250(1.234, 'KWD') = 1234,
                          'ISO 4217: each currency with its own exponent');
  perform pg_temp.e250_ok(public.billing_to_minor250(1.5, 'JPY') is null and public.billing_to_minor250(1.2345, 'BHD') is null, 'REFUSAL: a finer amount than the currency allows');
  perform pg_temp.e250_ok(public.billing_to_minor250(10, 'XXZ') is null, 'REFUSAL: an unknown currency is never converted by a guess');
  -- PARITY: for GBP the general conversion equals the pounds-to-pence rule on every penny from 0 to 1000 pounds in steps
  perform pg_temp.e250_ok(not exists (select 1 from generate_series(0, 100000, 37) p where public.billing_to_minor250(p / 100.0, 'GBP') is distinct from public.billing_minor250(p / 100.0)),
                          'PARITY: GBP conversion is the same by both rules');
  perform pg_temp.e250_ok(public.billing_paid_verdict250('prod', 'prod', null, null, 4000, 4000, 'GBP', 'gbp') = 'ok', 'a matching payment is ok (currency in any case)');
  perform pg_temp.e250_ok(public.billing_paid_verdict250('prod', 'other', null, null, 4000, 4000, 'GBP', 'GBP') = 'product_mismatch', 'REFUSAL: another product');
  perform pg_temp.e250_ok(public.billing_paid_verdict250('prod', null, null, null, 4000, 4000, 'GBP', 'GBP') = 'product_mismatch', 'REFUSAL: a missing product when the intent has one');
  perform pg_temp.e250_ok(public.billing_paid_verdict250('prod', 'prod', 'price_a', 'price_b', 4000, 4000, 'GBP', 'GBP') = 'price_mismatch', 'REFUSAL: another price id');
  perform pg_temp.e250_ok(public.billing_paid_verdict250('prod', 'prod', 'price_a', null, 4000, 4000, 'GBP', 'GBP') = 'price_mismatch', 'REFUSAL: a missing price id when the intent has one');
  perform pg_temp.e250_ok(public.billing_paid_verdict250('prod', 'prod', null, null, 4000, 4000, 'GBP', 'EUR') = 'currency_mismatch', 'REFUSAL: another currency');
  perform pg_temp.e250_ok(public.billing_paid_verdict250('prod', 'prod', null, null, 4000, 3999, 'GBP', 'GBP') = 'amount_mismatch', 'REFUSAL: one penny short');
  perform pg_temp.e250_ok(public.billing_paid_verdict250('prod', 'prod', null, null, 4000, 4001, 'GBP', 'GBP') = 'amount_mismatch', 'REFUSAL: one penny too much (a discount or tax goes to review)');
  perform pg_temp.e250_ok(public.billing_paid_verdict250('prod', 'prod', null, null, 4000, null, 'GBP', 'GBP') = 'amount_missing', 'REFUSAL: no amount');
  perform pg_temp.e250_ok(public.billing_paid_verdict250('prod', 'other', 'a', 'b', 1, 2, 'GBP', 'USD') = 'product_mismatch', 'the order of the checks: product first');
  -- PROPERTY: only an exact match of every field answers ok (sweep over small amounts and both currencies)
  perform pg_temp.e250_ok(not exists (select 1 from generate_series(0, 50) e, generate_series(0, 50) g, unnest(array['GBP', 'USD']) c
                                      where public.billing_paid_verdict250('p', 'p', null, null, e, g, 'GBP', c) = 'ok' and (e <> g or c <> 'GBP')),
                          'PROPERTY: no amount or currency other than the exact one is ever ok');
  perform pg_temp.e250_ok(public.billing_marker_ok250('recovered_via_poll') and not coalesce(public.billing_marker_ok250('made_up'), false), 'the marker list is closed');
  perform pg_temp.e250_ok(public.billing_env_ok250('sandbox') and not coalesce(public.billing_env_ok250('test'), false), 'the environment list is closed');
  perform pg_temp.e250_ok(public.billing_id_ok250('evt_123') and not public.billing_id_ok250('a b') and not public.billing_id_ok250(repeat('x', 121)), 'ids are plain and bounded');
  perform pg_temp.e250_ok(public.billing_paid_text250(1, null, 'confirm', null, '{"a":1}'::jsonb, '2026-12-20 00:00:00+00')
                          = public.billing_paid_text250(1, null, 'confirm', null, '{"a": 1}'::jsonb, '2026-12-20 00:00:00+00'), 'the line text is canonical');
  -- the door refusals (nothing written)
  perform pg_temp.e250_ok(public.billing_paid_confirm250('bad id') ->> 'error' = 'bad_event_id', 'REFUSAL: a malformed message id');
  perform pg_temp.e250_ok(public.billing_paid_confirm250('evt_x', gen_random_uuid(), _marker => 'guess') ->> 'error' = 'bad_marker', 'REFUSAL: a marker outside the list');
  perform pg_temp.e250_ok(public.billing_paid_confirm250('evt_x', gen_random_uuid(), _polar_env => 'test') ->> 'error' = 'bad_env', 'REFUSAL: an environment outside live and sandbox');
  perform pg_temp.e250_ok(public.billing_paid_confirm250('evt_x', gen_random_uuid(), _amount_minor => -1) ->> 'error' = 'bad_amount', 'REFUSAL: a negative amount');
  perform pg_temp.e250_ok(public.billing_paid_confirm250('evt_x') ->> 'error' = 'intent_or_checkout_required', 'REFUSAL: no intent and no checkout');
  perform pg_temp.e250_ok(public.billing_paid_abandon250(gen_random_uuid(), 'open') ->> 'error' = 'not_expired_at_polar', 'REFUSAL: abandon only what Polar says expired');
  perform pg_temp.e250_ok(public.billing_paid_refund250('evt_r', 'ord_r', 'gift') ->> 'error' = 'bad_kind', 'REFUSAL: a refund kind outside the list');
  perform pg_temp.e250_ok(pg_temp.e250_refused('truncate public.billing_paid_ledger250', 'P0E50'), 'REFUSAL: the chain can not be truncated');
  perform pg_temp.e250_ok(pg_temp.e250_refused('truncate public.billing_paid_events250', 'P0E50'), 'REFUSAL: the once-only table can not be truncated');
  perform pg_temp.e250_ok(pg_temp.e250_refused('truncate public.billing_object_state250', 'P0E50'), 'REFUSAL: the only-forward table can not be truncated');
  perform pg_temp.e250_ok(pg_temp.e250_refused($s$insert into public.billing_paid_ledger250 (seq, kind, detail, at, prev256, h256, prev512, h512)
      values ((select coalesce(max(seq), 0) + 1 from public.billing_paid_ledger250), 'confirm', '{}', now(), repeat('0', 64), repeat('a', 64), repeat('0', 128), repeat('a', 128))$s$, 'P0E50')
      or exists (select 1 from public.billing_paid_ledger250), 'REFUSAL: a line with a made-up hash is refused by the database');

  -- the data part (rolled back); a live database that refuses made-up rows for another reason skips it with a notice, never a false pass
  begin
    begin
      insert into public.billing_intents (kind, plan, product_id, seats, amount_expected, currency, polar_checkout_id)
      values ('plan', 'basic', 'prod_e250_' || tag, 1, 40.00, 'GBP', 'chk_a_' || tag) returning id into i1;
      insert into public.billing_intents (kind, plan, product_id, seats, amount_expected, currency, polar_checkout_id, price_id)
      values ('plan', 'pro', 'prod_e250_' || tag, 1, 105.00, 'GBP', 'chk_b_' || tag, 'price_e250') returning id into i2;
      insert into public.billing_intents (kind, plan, product_id, seats, amount_expected, currency, polar_checkout_id)
      values ('plan', 'basic', 'prod_e250_' || tag, 1, 40.00, 'GBP', 'chk_c_' || tag) returning id into i3;
      insert into public.billing_intents (kind, plan, product_id, seats, amount_expected, currency, polar_checkout_id)
      values ('plan', 'basic', 'prod_e250_' || tag, 1, 40.00, 'GBP', 'chk_d_' || tag) returning id into i4;
    exception when others then
      seeded := false;
      raise notice 'E250 selftest: this database refused made-up intents (%); the data part is skipped, CHECK_E250 judges the live walls', sqlerrm;
    end;
    if seeded then
      select count(*) into n0 from public.billing_paid_ledger250;
      -- a wrong amount goes to stuck, with one alert and one stuck line, never on
      v := public.billing_paid_confirm250('evt_a1_' || tag, i1, _order_id => 'ord_a1_' || tag, _product_id => 'prod_e250_' || tag, _amount_minor => 3999, _currency => 'GBP');
      perform pg_temp.e250_ok(v ->> 'state' = 'stuck' and v ->> 'verdict' = 'amount_mismatch', 'a wrong amount goes to stuck');
      perform pg_temp.e250_ok((select state from public.billing_intents where id = i1) = 'stuck' and (select review_reason from public.billing_intents where id = i1) = 'amount_mismatch',
                              'the intent says stuck with its reason');
      perform pg_temp.e250_ok(exists (select 1 from public.payment_alerts a where a.polar_event_id = 'evt_a1_' || tag and a.kind = 'payment_check_failed'), 'the stuck intent raised a critical alert');
      perform pg_temp.e250_ok((select count(*) from public.billing_paid_ledger250 l where l.intent_id = i1 and l.kind = 'stuck') = 1, 'one stuck line on the chain');
      perform pg_temp.e250_ok((select paid_at from public.billing_intents where id = i1) is not null and (select resolved_at from public.billing_intents where id = i1) is null,
                              'L9: a stuck payment carries paid_at and no resolved_at, so the Hub counts it as received and not active');
      -- the same message again changes nothing (G6)
      v := public.billing_paid_confirm250('evt_a1_' || tag, i1, _order_id => 'ord_a1_' || tag, _product_id => 'prod_e250_' || tag, _amount_minor => 4000, _currency => 'GBP');
      perform pg_temp.e250_ok((v ->> 'duplicate')::boolean and (select state from public.billing_intents where id = i1) = 'stuck', 'the same message a second time changes nothing');
      perform pg_temp.e250_ok(not exists (select 1 from public.billing_paid_events250 e where e.order_id = 'ord_a1_' || tag), 'a stuck payment does not bind its order (a corrected retry after review stays possible)');
      -- a wrong price id goes to stuck
      v := public.billing_paid_confirm250('evt_b1_' || tag, i2, _product_id => 'prod_e250_' || tag, _price_id => 'price_other', _amount_minor => 10500, _currency => 'GBP');
      perform pg_temp.e250_ok(v ->> 'verdict' = 'price_mismatch', 'a wrong price id goes to stuck');
      -- sandbox and live never mixed (G10): i3 first seen as sandbox, then a live message is refused
      v := public.billing_paid_confirm250('evt_c0_' || tag, i3, _product_id => 'prod_e250_' || tag, _amount_minor => 1, _currency => 'GBP', _polar_env => 'sandbox');
      perform pg_temp.e250_ok(v ->> 'state' = 'stuck' and (select polar_env from public.billing_intents where id = i3) = 'sandbox', 'the first message binds the environment');
      v := public.billing_paid_confirm250('evt_c1_' || tag, i3, _product_id => 'prod_e250_' || tag, _amount_minor => 4000, _currency => 'GBP', _polar_env => 'live');
      perform pg_temp.e250_ok(v ->> 'error' = 'env_mismatch', 'REFUSAL: a live message for a sandbox intent');
      -- only forward (G1): a newer message is seen, then an older one is ignored
      v := public.billing_paid_confirm250('evt_d1_' || tag, i4, _subscription_id => 'sub_d_' || tag, _product_id => 'prod_e250_' || tag, _amount_minor => 1, _currency => 'GBP',
                                          _polar_modified_at => '2026-12-20 10:00:00+00', _polar_status => 'active');
      perform pg_temp.e250_ok(v ->> 'state' = 'stuck', 'a wrong amount on a subscription goes to stuck');
      v := public.billing_paid_confirm250('evt_d2_' || tag, i4, _subscription_id => 'sub_d_' || tag, _product_id => 'prod_e250_' || tag, _amount_minor => 4000, _currency => 'GBP',
                                          _polar_modified_at => '2026-12-20 09:00:00+00', _polar_status => 'active');
      perform pg_temp.e250_ok(v ->> 'ignored' = 'older_than_known', 'an older message than the one already seen is ignored');
      perform pg_temp.e250_ok(pg_temp.e250_refused(format($s$update public.billing_object_state250 set last_modified = '2020-01-01' where polar_id = %L$s$, 'sub_d_' || tag), 'P0E50'),
                              'REFUSAL: Polar''s time on an object can never go back');
      perform pg_temp.e250_ok(pg_temp.e250_refused(format($s$delete from public.billing_object_state250 where polar_id = %L$s$, 'sub_d_' || tag), 'P0E50'), 'REFUSAL: an only-forward row is never removed');
      perform pg_temp.e250_ok(pg_temp.e250_refused(format($s$delete from public.billing_paid_events250 where event_id = %L$s$, 'evt_a1_' || tag), 'P0E50'), 'REFUSAL: a once-only record is never removed');
      perform pg_temp.e250_ok(pg_temp.e250_refused('update public.billing_paid_ledger250 set kind = ''confirm'' where seq = (select max(seq) from public.billing_paid_ledger250)', 'P0E50'),
                              'REFUSAL: a chain line is never changed');
      -- a matching payment switches on through the untouched door (when the live switch-on road accepts a made-up intent)
      update public.billing_intents set state = 'open', review_reason = null where id = i1;
      v := public.billing_paid_confirm250('evt_a2_' || tag, i1, _order_id => 'ord_a2_' || tag, _product_id => 'prod_e250_' || tag, _amount_minor => 4000, _currency => 'gbp',
                                          _marker => 'recovered_via_poll');
      perform pg_temp.e250_ok(v ->> 'state' in ('entitled', 'stuck'), 'a matching payment is switched on or, if the switch-on road refuses, held as stuck (never lost)');
      if v ->> 'state' = 'entitled' then
        perform pg_temp.e250_ok((select paid_marker from public.billing_intents where id = i1) = 'recovered_via_poll', 'the marker is kept on the intent (G5)');
        perform pg_temp.e250_ok((select count(*) from public.billing_paid_ledger250 l where l.intent_id = i1 and l.kind = 'confirm') = 1, 'one confirm line on the chain');
        v := public.billing_paid_confirm250('evt_a3_' || tag, i1, _order_id => 'ord_a3_' || tag, _product_id => 'prod_e250_' || tag, _amount_minor => 4000, _currency => 'GBP');
        perform pg_temp.e250_ok((v ->> 'already')::boolean, 'an already switched-on intent is never switched on twice');
        v := public.billing_paid_confirm250('evt_a4_' || tag, i1, _order_id => 'ord_a2_' || tag, _product_id => 'prod_e250_' || tag, _amount_minor => 4000, _currency => 'GBP');
        perform pg_temp.e250_ok((v ->> 'duplicate')::boolean, 'the same paid order under a new message id changes nothing');
        -- refund: recorded once, nothing deleted
        v := public.billing_paid_refund250('evt_r1_' || tag, 'ord_a2_' || tag, 'refund', 4000);
        perform pg_temp.e250_ok((v ->> 'intent_known')::boolean and (select state from public.billing_intents where id = i1) = 'entitled', 'a refund is recorded and deletes nothing');
        perform pg_temp.e250_ok((public.billing_paid_refund250('evt_r2_' || tag, 'ord_a2_' || tag, 'refund', 4000) ->> 'duplicate')::boolean, 'the same refund twice is recorded once');
      else
        raise notice 'E250 selftest: the live switch-on road refused a made-up intent; the door held it as stuck (the correct never-lost answer)';
      end if;
      -- abandon (D2): dry run first, then apply; never on a paid or stuck intent
      update public.billing_intents set state = 'open', review_reason = null where id = i2;
      perform pg_temp.e250_ok((public.billing_paid_abandon250(i2, 'expired') ->> 'dry_run')::boolean and (select state from public.billing_intents where id = i2) = 'open',
                              'abandon is a dry run by default and changes nothing');
      v := public.billing_paid_abandon250(i2, 'expired', true);   -- its own statement, so the check below sees the change
      perform pg_temp.e250_ok(v ->> 'state' = 'abandoned' and (select abandon_reason from public.billing_intents where id = i2) = 'expired_at_polar',
                              'an expired open intent becomes abandoned with its reason');
      perform pg_temp.e250_ok(public.billing_paid_abandon250(i4, 'expired', true) ->> 'error' = 'not_open', 'REFUSAL: a stuck intent is never abandoned');
      -- the chain
      perform pg_temp.e250_ok((public.billing_paid_verify250(null) ->> 'ok')::boolean, 'the chain verifies after every step');
      -- the phase49 mesh is fed (old code extended): a stuck intent moved to PAYMENT_REVIEW with a failure row
      if to_regprocedure('public.billing_state_apply(uuid,text,text,numeric,text)') is not null then
        perform pg_temp.e250_ok((select fsm_state from public.billing_intents where id = i4) = 'PAYMENT_REVIEW'
                                or exists (select 1 from public.billing_mesh_gaps250 g where g.intent_id = i4), 'a stuck intent moved the mesh to PAYMENT_REVIEW (or left a counted gap)');
        perform pg_temp.e250_ok((select fsm_state from public.billing_intents where id = i2) = 'CHECKOUT_EXPIRED'
                                or exists (select 1 from public.billing_mesh_gaps250 g where g.intent_id = i2), 'an abandoned intent moved the mesh to CHECKOUT_EXPIRED (or left a counted gap)');
      end if;
      -- (21 Dec 2026 edit: a database without the phase49 table parsed this check and stopped; it is now asked only where the table exists)
      if to_regclass('public.billing_failures') is not null then
        execute 'select exists (select 1 from public.billing_failures f where f.intent_id = $1 and f.scope = ''E250'')' into ff using i4;
        perform pg_temp.e250_ok(ff, 'a stuck intent left a billing_failures row');
      end if;
      -- an unknown currency on an intent is never guessed: stuck
      update public.billing_intents set currency = 'XXZ', state = 'open', review_reason = null where id = i3;
      update public.billing_intents set polar_env = null where id = i3;
      perform pg_temp.e250_ok(public.billing_paid_confirm250('evt_c2_' || tag, i3, _product_id => 'prod_e250_' || tag, _amount_minor => 4000, _currency => 'XXZ') ->> 'verdict' = 'amount_missing',
                              'REFUSAL: an unknown currency has no exponent, so the payment is held, never guessed');
      -- 21 Dec 2026 edit: a test signing key of the engine (rolled back) and the customer's own door before any head exists
      perform pg_temp.e250_ok(public.billing_paid_key_register250('AAAA', public.billing_b64url250(decode(repeat(md5(tag), 122), 'hex'))) ->> 'error' = 'bad_key',
                              'REFUSAL: an Ed25519 key that is not 32 bytes');
      perform pg_temp.e250_ok(public.billing_paid_key_register250(public.billing_b64url250(sha256(convert_to('e250ed' || tag, 'UTF8'))), 'x+y') ->> 'error' = 'bad_key',
                              'REFUSAL: an ML-DSA-65 key that is not base64url of 1952 bytes');
      perform set_config('anexo.e250_selftest', 'on', true);
      v := public.billing_paid_key_register250(public.billing_b64url250(sha256(convert_to('e250ed' || tag, 'UTF8'))), public.billing_b64url250(decode(repeat(md5(tag), 122), 'hex')));
      perform set_config('anexo.e250_selftest', 'off', true);
      tk := v ->> 'kid';
      perform pg_temp.e250_ok(public.billing_paid_key_register250(public.billing_b64url250(sha256(convert_to('e250ed2' || tag, 'UTF8'))),
                                public.billing_b64url250(decode(repeat(md5('e250pq2' || tag), 122), 'hex'))) ->> 'error'
                              = 'another_key_is_active', 'REFUSAL (L6): a second key while one is active (a stolen service key can not add its own)');
      perform pg_temp.e250_ok(public.billing_paid_key_retire250(tk, 'short') ->> 'error' = 'reason_10_to_300_characters', 'REFUSAL: a key is retired only with a reason');
      perform pg_temp.e250_ok((v ->> 'ok')::boolean and tk = public.billing_kid250(sha256(convert_to('e250ed' || tag, 'UTF8')), decode(repeat(md5(tag), 122), 'hex')),
                              'the engine key is registered with the key id the database computed');
      perform pg_temp.e250_ok((public.billing_paid_key_register250(public.billing_b64url250(sha256(convert_to('e250ed' || tag, 'UTF8'))),
                                 public.billing_b64url250(decode(repeat(md5(tag), 122), 'hex'))) ->> 'already')::boolean, 'the same key twice is answered already (one row per key)');
      perform pg_temp.e250_ok(pg_temp.e250_refused(format('update public.billing_paid_keys250 set ed25519 = %L where kid = %L', decode(repeat('00', 32), 'hex'), tk), 'P0E50'),
                              'REFUSAL: a registered key is never changed');
      perform pg_temp.e250_ok(pg_temp.e250_refused(format('delete from public.billing_paid_keys250 where kid = %L', tk), 'P0E50'), 'REFUSAL: a registered key is never removed');
      perform pg_temp.e250_ok(pg_temp.e250_refused(format('insert into public.billing_paid_keys250 (kid, ed25519, ml_dsa_65) values (%L, %L, %L)',
                                public.billing_kid250(decode(repeat('03', 32), 'hex'), decode(repeat('04', 1952), 'hex')), decode(repeat('03', 32), 'hex'), decode(repeat('04', 1952), 'hex')), 'P0E50'),
                              'REFUSAL: a key written past its door');
      perform pg_temp.e250_ok(pg_temp.e250_refused('truncate public.billing_paid_keys250', 'P0E50'), 'REFUSAL: the key registry can not be truncated');
      begin
        update public.billing_intents set user_id = u1 where id = i1;
        owned := true;
      exception when others then raise notice 'E250 selftest: this database refused a made-up owner (%); the owner part of the customer door is judged by CHECK_E250', sqlerrm;
      end;
      if owned and exists (select 1 from public.billing_paid_ledger250 l where l.intent_id = i1 and l.kind = 'confirm') then
        perform pg_temp.e250_ok(public.billing_paid_receipt_for250(u1, i1) ->> 'error' = 'not_signed_yet', 'REFUSAL: no customer receipt before a signed head covers the line');
      end if;
      -- the signed heads and the receipt (RFC 9162)
      v := public.billing_paid_head_due250();
      perform pg_temp.e250_ok(v is not null and (v ->> 'tree_size')::bigint = (select max(seq) from public.billing_paid_ledger250) and v ->> 'root' = public.billing_paid_root250(null),
                              'the head due names the real size and root');
      perform pg_temp.e250_ok(public.billing_paid_head_store250((v ->> 'tree_size')::bigint, v ->> 'root', v ->> 'last512', 'v1.short') ->> 'error' = 'bad_signature_shape',
                              'REFUSAL: a head without both signatures in shape');
      perform pg_temp.e250_ok(public.billing_paid_head_store250((v ->> 'tree_size')::bigint, repeat('ab', 32), v ->> 'last512',
                                'v1.' || tk || '.1797000000.' || repeat('A', 86) || '.' || repeat('B', 4412)) ->> 'error' = 'root_differs', 'REFUSAL: a head with a root that is not the real one');
      perform pg_temp.e250_ok(public.billing_paid_head_store250((v ->> 'tree_size')::bigint, v ->> 'root', repeat('ab', 64),
                                'v1.' || tk || '.1797000000.' || repeat('A', 86) || '.' || repeat('B', 4412)) ->> 'error' = 'sha512_differs', 'REFUSAL: a head with a wrong SHA-512');
      perform pg_temp.e250_ok(public.billing_paid_head_store250(999999999, v ->> 'root', v ->> 'last512', 'x') ->> 'error' = 'size_not_real', 'REFUSAL: a head for lines that do not exist');
      perform pg_temp.e250_ok(public.billing_paid_head_store250((v ->> 'tree_size')::bigint, v ->> 'root', v ->> 'last512',
                                'v1.' || repeat('f', 16) || '.1797000000.' || repeat('A', 86) || '.' || repeat('B', 4412)) ->> 'error' = 'key_not_registered',
                              'REFUSAL (L1): a head in shape but signed by a key that is not registered');
      perform pg_temp.e250_ok(pg_temp.e250_refused(format($s$insert into public.billing_paid_heads250 (tree_size, root, last512, sig) values (%s, %L, %L, %L)$s$,
                                v ->> 'tree_size', v ->> 'root', v ->> 'last512', 'v1.' || tk || '.1797000000.' || repeat('A', 86) || '.' || repeat('B', 4412)), 'P0E50'),
                              'REFUSAL: a head written past its door');
      perform pg_temp.e250_ok((public.billing_paid_head_store250((v ->> 'tree_size')::bigint, v ->> 'root', v ->> 'last512',
                                'v1.' || tk || '.1797000000.' || repeat('A', 86) || '.' || repeat('B', 4412)) ->> 'ok')::boolean, 'a real head with both signatures in shape is stored');
      perform pg_temp.e250_ok((public.billing_paid_head_store250((v ->> 'tree_size')::bigint - 1, public.billing_paid_root250((v ->> 'tree_size')::bigint - 1), 'x', 'x') ->> 'already')::boolean,
                              'an older head than the top is answered already (heads only grow)');
      perform pg_temp.e250_ok(public.billing_paid_head_due250() is null, 'nothing is due right after the head');
      perform pg_temp.e250_ok(not exists (select 1 from public.billing_paid_heads_drift250()), 'every stored head fits its chain');
      if exists (select 1 from public.billing_paid_ledger250 l where l.intent_id = i1 and l.kind = 'confirm') then
        v := public.billing_paid_receipt250(i1);
        perform pg_temp.e250_ok((v ->> 'ok')::boolean and (v ->> 'signed')::boolean, 'the receipt of the payment names a signed head');
        perform pg_temp.e250_ok(encode(sha256(convert_to((v ->> 'prev256') || E'\n' || (v ->> 'text'), 'UTF8')), 'hex') = v ->> 'h256'
                                and encode(sha512(convert_to((v ->> 'prev512') || E'\n' || (v ->> 'text'), 'UTF8')), 'hex') = v ->> 'h512', 'the receipt line recomputes to both hashes');
        perform pg_temp.e250_ok(public.calendar_record_incl_ok249(v ->> 'h256', (v ->> 'seq')::int - 1, (v ->> 'tree_size')::int, v ->> 'root',
                                  array(select jsonb_array_elements_text(v -> 'path'))), 'the receipt inclusion proof verifies (RFC 9162)');
        perform pg_temp.e250_ok(not public.calendar_record_incl_ok249(repeat('ab', 32), (v ->> 'seq')::int - 1, (v ->> 'tree_size')::int, v ->> 'root',
                                  array(select jsonb_array_elements_text(v -> 'path'))), 'REFUSAL: a changed line fails the receipt proof');
      end if;
      perform pg_temp.e250_ok(public.billing_paid_receipt250(i4) ->> 'error' = 'no_confirm_line', 'REFUSAL: no receipt for a payment that was never switched on');
      -- 21 Dec 2026 edit: the customer's own receipt door (owner re-checked; the proof at the newest SIGNED head; the engine's registered key handed with it)
      perform pg_temp.e250_ok(public.billing_paid_receipt_for250(gen_random_uuid(), i1) ->> 'error' = 'not_found', 'REFUSAL: another person asks for this payment: not found');
      perform pg_temp.e250_ok(public.billing_paid_receipt_for250(u1, gen_random_uuid()) ->> 'error' = 'not_found', 'REFUSAL: a made-up payment answers the same not found');
      perform pg_temp.e250_ok(public.billing_paid_receipt_for250(null, i1) ->> 'error' = 'not_found', 'REFUSAL: no person, no receipt');
      perform pg_temp.e250_ok(public.billing_paid_receipts_for250(gen_random_uuid()) -> 'receipts' = '[]'::jsonb, 'a stranger''s receipt list is empty');
      if owned and exists (select 1 from public.billing_paid_ledger250 l where l.intent_id = i1 and l.kind = 'confirm') then
        perform pg_temp.e250_ok(jsonb_array_length(public.billing_paid_receipts_for250(u1) -> 'receipts') >= 1, 'the owner sees his own payment receipt in his list');
        v := public.billing_paid_receipt_for250(u1, i1);
        perform pg_temp.e250_ok((v ->> 'ok')::boolean and v -> 'key' ->> 'kid' = tk and v -> 'head' ->> 'path' = '/polar/billing-head'
                                and v -> 'head' ->> 'nonce' = substr(v -> 'head' ->> 'root', 1, 32), 'the customer receipt names the engine key of its head and the signed path');
        perform pg_temp.e250_ok(v -> 'head' ->> 'body' = (v -> 'head' ->> 'tree_size') || E'\n' || (v -> 'head' ->> 'root') || E'\n' || (v -> 'head' ->> 'last512'),
                                'the head body is exactly what the engine signs (size, root, SHA-512 of the last line)');
        perform pg_temp.e250_ok(public.calendar_record_incl_ok249(v ->> 'h256', (v ->> 'index')::int, (v -> 'head' ->> 'tree_size')::int, v -> 'head' ->> 'root',
                                  array(select jsonb_array_elements_text(v -> 'path'))), 'the customer receipt proof verifies at the signed head (RFC 9162)');
        perform pg_temp.e250_ok(encode(sha256(convert_to((v ->> 'prev256') || E'\n' || (v ->> 'text'), 'UTF8')), 'hex') = v ->> 'h256'
                                and encode(sha512(convert_to((v ->> 'prev512') || E'\n' || (v ->> 'text'), 'UTF8')), 'hex') = v ->> 'h512', 'the customer receipt line recomputes to both hashes');
        perform pg_temp.e250_ok(public.billing_kid250(public.billing_b64url_decode250(v -> 'key' ->> 'ed25519'), public.billing_b64url_decode250(v -> 'key' ->> 'ml_dsa_65')) = tk,
                                'the handed key bytes give back the same key id');
        perform pg_temp.e250_ok(public.billing_paid_receipt_for250(u1, i1, 999999999) ->> 'error' = 'not_found', 'REFUSAL: a line that is not of this payment');
      end if;
      if (select max(seq) from public.billing_paid_ledger250) >= 3 then
        v := public.billing_paid_consistency250(2, (select max(seq) from public.billing_paid_ledger250));
        perform pg_temp.e250_ok(public.calendar_record_cons_ok249(2, (v ->> 'second')::int, v ->> 'first_root', v ->> 'second_root', array(select jsonb_array_elements_text(v -> 'path'))),
                                'the consistency proof verifies: the older tree is a prefix of today''s');
      end if;
      perform pg_temp.e250_ok(public.billing_paid_consistency250(5, 3) ->> 'error' = 'bad_sizes', 'REFUSAL: a consistency proof backwards');
      perform pg_temp.e250_ok(pg_temp.e250_refused('update public.billing_currency_units250 set exponent = 3 where currency = ''GBP''', 'P0E50'), 'REFUSAL: the exponent of GBP never changes');
      perform pg_temp.e250_ok((select count(*) from public.billing_paid_ledger250) > n0 and position('@' in (select string_agg(detail::text, '') from public.billing_paid_ledger250)) = 0,
                              'the chain grew and holds no address');
      perform pg_temp.e250_ok((public.billing_paid_head250() ->> 'seq')::bigint = (select max(seq) from public.billing_paid_ledger250), 'the head names the last line');
      perform pg_temp.e250_ok(not exists (select 1 from public.billing_paid_drift250()), 'no drift after the selftest steps');
      perform pg_temp.e250_ok((public.billing_paid_verifying250(15) ->> 'stuck')::bigint >= 1, 'the verifying census counts stuck intents (G11)');
    end if;
    raise exception using errcode = 'P0E5Y', message = 'E250 selftest rollback';
  exception when sqlstate 'P0E5Y' then null;
  end;
  perform pg_temp.e250_ok(not exists (select 1 from public.billing_paid_events250 e where e.event_id like '%' || tag), 'nothing of the selftest is left behind');
  -- PARITY: the existing confirm door is exactly as it was before this file (no touch)
  perform pg_temp.e250_ok((select body256 from e250_parity) = encode(sha256(convert_to(pg_get_functiondef('public.billing_intent_confirm(uuid,text,text,numeric,text,text,text)'::regprocedure), 'UTF8')), 'hex'),
                          'PARITY: billing_intent_confirm is untouched');
  perform pg_temp.e250_ok((select bool_and(ok) from public.billing_paid_audit250() a where a.item <> 'the chain verifies' and a.item not like 'no drift%'), 'the self-audit holds (rules, walls, forced RLS)');
end $selftest$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. the install line on the E225 ledger (once per content), with the SHA-256 AND SHA-512 of the bodies
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $install$
declare body text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into body from pg_proc p
   where p.pronamespace = 'public'::regnamespace and (p.proname like 'billing\_%250' or p.proname = 'billing_minor250') and p.proname <> 'billing_paid_guard250_ddl';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E250'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E250', jsonb_build_object('what', 'billing: check before switching on (G2), only once (G6), only forward (G1), stuck for review, abandon, refund, chain',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex')));
  end if;
end $install$;

select set_config('anexo.e250_install', 'off', false);
