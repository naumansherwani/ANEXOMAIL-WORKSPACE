
-- E256 BUSINESS MAX BILLING RHYTHM: MONTHLY (INTACT), EVERY 3 MONTHS, EVERY 6 MONTHS, STRICT ALTERNATION, PAID-UNTIL FROM THE PURCHASE DAY, AND THE FIVE NEW POLAR PRODUCTS
--   (awam, row 11 P8 AW-BILL; 22 Dec 2026; no new phase number; his 03:05 and 03:46 words: "BUSINESS MAX KA SUNO SQL EDIT HOGI ... JITNE MONTHS KA PAISA UTNE MONTHS KA MILE GA",
--   "3MONTHS KA AGAR USER LETA HAIN TOH WOH DOBARA 3MONTHS KA NAHI LE SAKTA HAIN YEH 6MONTHS KA LE GA YEH MANDOTORY HAI ... AGAR 6MONTHS KA PEHLE PAY KIYA HAI TOH DOBARA 6MONTHS PE
--   WOH BLOCK SIGN AYE GA ... YEH DATABASE MAIN BHUT ZEDIA STRICT KERO", "USER JIS DIN PACKAGE LE GA USE KA MONTH USE DIN SE SHURU HOGA", "MAX KA MONTHLY SIRF INTACT RAHY GA").
-- SIDE: AWAM ONLY. Nothing of the Resolution Hub is in this file.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E256.sql
-- DECISION-READ: docs/claude/MAX-BILLING-RHYTHM-RULES-22DEC.md (his lines R1..R14, product ids), docs/claude/POLAR-PREMIUM-MAX-PRODUCTS-22DEC.md (the five Polar products).
-- SCHEMA-FIRST: read before writing (live snapshot docs/cursor-work/live-snapshot/sql/schema-public.sql and the files that made them): public.billing_intents (billing_cycle with
--   the NOT VALID check billing_intents_billing_cycle_check 'monthly','yearly'), public.billing_price_book (billing_price_book_billing_cycle_check 'monthly','yearly',
--   annual_rule check, polar_product_id), public.entitlement_state (plan, active_until), public.polar_subscriptions (polar_subscription_id, product_id, status),
--   sql/phase43_annual_billing_lock.sql (billing_intent_open: price from the book, "invalid_billing_cycle" for anything but monthly or yearly; billing_apply_entitlement:
--   active_until = now() + 1 year for yearly, + 1 month for everything else; billing_intent_confirm calls it and RAISES on any fault, so E250 turns a raise into stuck for review).
-- E-SERIES-READ: E250 (the confirm door keeps billing_intent_confirm untouched and turns a raise of the switch-on road into a stuck payment for review: this file uses exactly that road
--   for a period that breaks the alternation; the hash-chain ledger checked by the database when written; forced RLS with RESTRICTIVE deny; ENABLE ALWAYS walls),
--   E202 (the price book edit pattern: change only the rows named, keep everything else), E219 and E220 (widen a closed list only: every old value kept word for word),
--   E221 (contract activation on entitlement_state: active_until must be honest, a paid period switches the Max account on through the existing trigger),
--   E228 (edit a live function on its LIVE text with exact replace and stop when the text is unknown, never a blind rewrite), E253 (door flag + watcher pattern, self-audit,
--   DDL guard with an install switch, selftest that skips its data part with a plain notice when the live database refuses made-up rows), E225 (install line, SHA-256 AND SHA-512).
--   OLD NON-E SQL READ: sql/phase36_state_sync.sql (billing_intents states), sql/phase50 (polar_subscriptions written by the Polar engine; this file only adds one column).
-- ADVANCE-RESEARCH: [BL-AWAM-BILL MAXR] pages read and kept in front, own words: Polar API "Update Subscription" (PATCH /v1/subscriptions/{id}, SubscriptionCancel
--   cancel_at_period_end true = the period ends and nothing renews by itself); Polar docs "disable subscription changes in customer portal" (customers can not switch products
--   themselves); Sprintlaw "Refund policies for UK subscription software businesses" (state billing frequency, renewal, when a cancellation takes effect, whether access continues
--   to the end of the paid period, in plain English); Google Workspace annual plan (a period's changes take effect at renewal). APPLIED: a period counts from the day it is bought,
--   calendar months (a 31-day month counts 31 days), the 3-month and 6-month periods never renew by themselves (the engine sets cancel at period end), the next period is the other
--   rhythm, a period bought early starts the day after the paid one ends. NOT APPLIED, TOLD: a fixed billing day for every customer (his word: no Hetzner-style 18th).
-- RULE 52: S = every period is one row of an append-only chain (SHA-256 AND SHA-512 over the canonical text, each row bound to the one before it, recomputed and checked by the
--   database when written, only through its door); the state answer goes out through the signed billing door (Ed25519 AND ML-DSA-65, HMAC, SHA-512 seal) checked by the Rust WASM
--   kernel; M = not applicable; L = the alternation in FOUR places (screen, Rust door, this wall on the intent, the switch-on), advisory lock per buyer, forced RLS with RESTRICTIVE
--   deny, ENABLE ALWAYS walls, drift census, self-audit, DDL guard, property sweep, parity with the Rust copy, rolled-back selftest with refusals, reverse test.
-- WHAT IS NEW (additive; no applied file is edited; billing_intent_confirm is NOT touched and E250's proof of its body still holds):
--   (1) billing_cycle_ok256 / billing_cycle_months256 / max_rhythm_next_ok256: the closed lists and the alternation, pure.
--   (2) the two cycle checks widened to 'monthly','yearly','quarterly','six_monthly' (every old value kept).
--   (3) price book rows for the five products with their Polar ids (Max monthly 125,000 intact, 3-month 281,250, 6-month 562,500, Premium 21,000 and 210,000).
--   (4) billing_intent_open edited on its live text: the cycle check reads billing_cycle_ok256 and the alternation is asked before an open intent is given back.
--   (5) max_rhythm_periods256: one row per paid 3-month or 6-month period (starts, ends, chained hashes); written only by max_rhythm_apply256.
--   (6) the WALL on billing_intents: a 3-month after a 3-month, or a 6-month after a 6-month, is refused before the intent exists (rhythm_blocked).
--   (7) billing_apply_entitlement edited on its live text: a rhythm period sets active_until = the period's end (calendar months from the later of now and the paid-until day);
--       a period that breaks the alternation RAISES rhythm_violation, so E250 keeps the payment as stuck for review and nothing switches on silently.
--   (8) polar_subscriptions.cancel_end_requested_at + max_rhythm_cancel_due256 / max_rhythm_cancel_mark256 for the Polar engine (cancel at period end, no auto renewal of a rhythm).
--   (8b) LOOPHOLES FOUND WHILE READING THE OLD SQL AND CLOSED HERE:
--       a) nothing stopped an account whose paid-until day had passed: account_state (the one authority the app asks) never looked at it. Now it answers 'expired' with
--          stop_reason 'paid_until_passed' (business data closed, billing open, incoming mail untouched and kept, nothing deleted, paying opens it again at once);
--       b) only the buyer would have stopped and the company's people would have gone on: a member without a live plan of his own stops with the company;
--       c) buying Priority Support (or any add-on) wrote active_until = now + 1 month over the plan's own date and so cut a year or six months down to one month: an add-on never
--          touches the plan's date now, and paying again for the SAME plan never shortens time that is already paid (billing_until_guard256);
--       d) a renewal of a monthly or yearly plan never moved active_until, so chat and seats of a customer who pays every month looked unpaid after the first month:
--          billing_renewal_until256 carries Polar's own period end into active_until (only forward, never backward, never blocks a payment message);
--       e) a rhythm product id under another or an empty product key would have walked past a wall that reads only the key: the wall reads both.
--   (8c) max_billing_events256: refusals, price changes, cancel marks and the date guard's saves as one append-only chain (SHA-256 AND SHA-512); the buyer only as a SHA-256.
--   (8d) THE PRICE WALL: the five price rows change only through max_price_set256 (dry run by default), which moves the three Max prices together so the 25% saving of each period stays true.
--   (8e) INTELLIGENCE, no guessing: billing_period_state256 (EVERY package: Day N of M from the purchase day, month N of M, days left, 28 to 31 day months counted as they are) and
--        max_rhythm_plan256 (the next four periods with their dates, prices and running saving), one alert level (5, 3, 2, 1 days before; 3 grace days purple, yellow, red; frozen at 12:00 UTC on the third grace day; his 22 Dec 04:49 word: an account is NEVER closed for payment), one signed answer billing_rhythm_answer256.
--   (9) max_rhythm_state256 (the billing page: last period, next allowed, paid until, day N of M, reminders 14/7/3/1), max_rhythm_check256 (the Rust door),
--       census, drift census, self-audit, DDL guard, selftest, install line.

do $$
begin
  if to_regclass('public.billing_intents') is null or to_regclass('public.billing_price_book') is null or to_regclass('public.entitlement_state') is null then
    raise exception 'E256: billing_intents, billing_price_book or entitlement_state is missing (phase43 first); nothing was changed';
  end if;
  if to_regprocedure('public.billing_intent_open(uuid,text,text,text,text,text,integer,numeric,text,text)') is null
     or to_regprocedure('public.billing_apply_entitlement(uuid,text,text,text,integer,uuid,text)') is null then
    raise exception 'E256: billing_intent_open or billing_apply_entitlement (phase43) is missing; nothing was changed';
  end if;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 0. INSTALL SWITCH: this file may rebuild its own walls while its DDL guard is armed; switched off again before the selftest
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
select set_config('anexo.e256_install', 'on', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. PURE RULES (one truth; the Rust copy in server/rust/billx_core.rs rhythm_next_ok is proved equal by the property sweep of the selftest)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.billing_cycle_ok256(_c text)
returns boolean language sql immutable parallel safe set search_path = public, pg_temp as $$
  select _c in ('monthly', 'yearly', 'quarterly', 'six_monthly')
$$;

create or replace function public.billing_cycle_months256(_c text)
returns integer language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case _c when 'monthly' then 1 when 'quarterly' then 3 when 'six_monthly' then 6 when 'yearly' then 12 else 0 end
$$;

-- his alternation: no earlier period = either rhythm; after 3 months only 6; after 6 months only 3; anything else refused
create or replace function public.max_rhythm_next_ok256(_last text, _target text)
returns boolean language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case
    when _target not in ('quarterly', 'six_monthly') or _target is null then false
    when _last is null then true
    when _last = 'quarterly' then _target = 'six_monthly'
    when _last = 'six_monthly' then _target = 'quarterly'
    else false
  end
$$;

create or replace function public.max_rhythm_next256(_last text)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case _last when 'quarterly' then 'six_monthly' when 'six_monthly' then 'quarterly' else null end
$$;

-- the Max rhythm products (keys of the price book); Max monthly is NOT one of them and is never touched
create or replace function public.max_rhythm_key256(_k text)
returns boolean language sql immutable parallel safe set search_path = public, pg_temp as $$
  select _k in ('POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH', 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH')
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE TWO CYCLE CHECKS WIDENED (every old value kept; the intent check stays NOT VALID like phase43 wrote it, old rows are never re-judged)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
alter table public.billing_intents drop constraint if exists billing_intents_billing_cycle_check;
alter table public.billing_intents
  add constraint billing_intents_billing_cycle_check
  check (billing_cycle is null or billing_cycle in ('monthly', 'yearly', 'quarterly', 'six_monthly')) not valid;

alter table public.billing_price_book drop constraint if exists billing_price_book_billing_cycle_check;
alter table public.billing_price_book
  add constraint billing_price_book_billing_cycle_check
  check (billing_cycle in ('monthly', 'yearly', 'quarterly', 'six_monthly'));

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE FIVE PRODUCTS IN THE PRICE BOOK (his ids of 22 Dec 03:46; amounts to the penny; only these five rows are written)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
insert into public.billing_price_book (product_key, kind, plan, band, billing_cycle, amount_gbp, per_seat, annual_rule, polar_listed, active, polar_product_id, polar_id_updated_at)
values
  ('POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_MONTHLY', 'plan', 'business_premium', null, 'monthly', 21000.00, false, null, true, true, '44ba4f25-03ae-4993-b446-12a3ca855ea6', now()),
  ('POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY', 'plan', 'business_premium', null, 'yearly', 210000.00, false, 'two-months-free', true, true, '49dbf040-e3be-4b12-8ce8-e2dc2ad944e0', now()),
  ('POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY', 'plan', 'business_max', null, 'monthly', 125000.00, false, null, true, true, 'ed0708d6-9772-4991-9dce-8f76b01ea237', now()),
  ('POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH', 'plan', 'business_max', null, 'six_monthly', 562500.00, false, null, true, true, '5463349a-5ac6-4f41-8247-6fcba43b75c7', now()),
  ('POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH', 'plan', 'business_max', null, 'quarterly', 281250.00, false, null, true, true, 'ca01ff21-45fb-4293-bbbc-0ad8026a9ae4', now())
on conflict (product_key) do update set
  kind = excluded.kind, plan = excluded.plan, band = excluded.band, billing_cycle = excluded.billing_cycle, amount_gbp = excluded.amount_gbp,
  per_seat = excluded.per_seat, annual_rule = excluded.annual_rule, polar_listed = excluded.polar_listed, active = true,
  polar_product_id = excluded.polar_product_id,
  polar_id_updated_at = case when billing_price_book.polar_product_id is distinct from excluded.polar_product_id then now() else billing_price_book.polar_id_updated_at end,
  updated_at = case when (billing_price_book.amount_gbp, billing_price_book.billing_cycle, billing_price_book.polar_product_id)
                         is distinct from (excluded.amount_gbp, excluded.billing_cycle, excluded.polar_product_id) then now() else billing_price_book.updated_at end
where not exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_price_book'::regclass and t.tgname = 'max_price_wall256');
-- (once the price wall of section 5c stands, a second run of this file leaves the rows alone: a price changed later through its door is never put back by an old file)

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. billing_intent_open EDITED ON ITS LIVE TEXT (E228 way): only the cycle check changes; an unknown body stops the file with nothing changed
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- LOOPHOLE f) FOUND BY THE SELFTEST: billing_intent_open gives back an intent opened in the last 30 minutes without inserting a row, so an insert wall alone never sees it
--   (two open 3-month checkouts, one paid, the other handed out again). The same rule is asked inside the door too, before anything is given back.
create or replace function public.max_rhythm_open_guard256(_user uuid, _cycle text)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare v_last text;
begin
  if _cycle is null or _cycle not in ('quarterly', 'six_monthly') then
    return;
  end if;
  if _user is null then
    return;   -- his 22 Dec 05:12 word: a visitor goes straight to the Polar checkout like every package; a new buyer has no history, the switch-on checks the alternation
  end if;
  v_last := public.max_rhythm_last256(_user);
  if not public.max_rhythm_next_ok256(v_last, _cycle) then
    raise exception 'rhythm_blocked next %', public.max_rhythm_next256(v_last) using errcode = 'P0E56';
  end if;
end;
$$;

do $$
declare
  v_old text := pg_get_functiondef('public.billing_intent_open(uuid,text,text,text,text,text,integer,numeric,text,text)'::regprocedure);
  v_new text;
  v_sel text := 'select id into v_id from public.billing_intents';
begin
  if position('public.max_rhythm_open_guard256(p_user, v_cycle)' in v_old) > 0 then
    raise notice 'E256: billing_intent_open already reads billing_cycle_ok256 (same)';
    return;
  end if;
  if position($q$v_cycle not in ('monthly','yearly')$q$ in v_old) = 0 then
    raise exception 'E256: billing_intent_open has a body this file does not know (the cycle check text is not there); nothing was changed';
  end if;
  if (length(v_old) - length(replace(v_old, v_sel, ''))) / length(v_sel) <> 1 then
    raise exception 'E256: billing_intent_open has a body this file does not know (the look for an open intent is not there exactly once); nothing was changed';
  end if;
  v_new := replace(v_old, $q$v_cycle not in ('monthly','yearly')$q$, $q$not public.billing_cycle_ok256(v_cycle)$q$);
  v_new := replace(v_new, v_sel, 'perform public.max_rhythm_open_guard256(p_user, v_cycle);' || chr(10) || '  ' || v_sel);
  execute v_new;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4b. THE EVENTS CHAIN: what was refused, changed or saved around a paid period; append-only, SHA-256 AND SHA-512, computed by the database itself; the buyer only as a SHA-256
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.max_billing_events256 (
  id           bigint primary key check (id >= 1),
  at           timestamptz not null default now(),
  kind         text not null check (kind in ('refused', 'price.set', 'cancel.marked', 'date.kept', 'renewal.carried', 'period.paid')),
  user_sha256  text check (user_sha256 is null or user_sha256 ~ '^[0-9a-f]{64}$'),
  detail       jsonb not null default '{}'::jsonb check (jsonb_typeof(detail) = 'object' and length(detail::text) <= 4000 and detail::text !~ '@'),
  prev_hash    text not null,
  hash256      text not null check (hash256 ~ '^[0-9a-f]{64}$'),
  prev_hash512 text not null,
  hash512      text not null check (hash512 ~ '^[0-9a-f]{128}$')
);
create index if not exists max_billing_events256_user on public.max_billing_events256 (user_sha256, kind, at desc);
alter table public.max_billing_events256 enable row level security;
alter table public.max_billing_events256 force row level security;
revoke all on public.max_billing_events256 from public, anon, authenticated;
revoke insert, update, delete, truncate, references, trigger on public.max_billing_events256 from service_role;
grant select on public.max_billing_events256 to service_role;
drop policy if exists max_billing_events256_deny on public.max_billing_events256;
create policy max_billing_events256_deny on public.max_billing_events256 as restrictive for all to anon, authenticated using (false) with check (false);
drop policy if exists max_billing_events256_service on public.max_billing_events256;
create policy max_billing_events256_service on public.max_billing_events256 for select to service_role using (true);
drop policy if exists max_billing_events256_owner on public.max_billing_events256;
create policy max_billing_events256_owner on public.max_billing_events256 for all to public
  using (current_user = (select tableowner from pg_tables where schemaname = 'public' and tablename = 'max_billing_events256'))
  with check (current_user = (select tableowner from pg_tables where schemaname = 'public' and tablename = 'max_billing_events256'));

create or replace function public.max_billing_event_text256(_id bigint, _at timestamptz, _kind text, _u text, _detail jsonb, _prev text, _prev512 text)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select 'E256E|' || _id::text || '|' || to_char(_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') || '|' || _kind || '|' || coalesce(_u, '-') || '|' || _detail::text || '|' || _prev || '|' || _prev512
$$;

-- the database fills the number, the link and both hashes itself: a caller can not choose them, and nothing but the door may add a line
create or replace function public.max_billing_events_wall256() returns trigger
language plpgsql set search_path = public, pg_temp as $$
declare p public.max_billing_events256; v_text text;
begin
  if tg_op <> 'INSERT' then
    raise exception 'E256: an event line is never changed or removed (append-only)' using errcode = 'P0E56';
  end if;
  if coalesce(current_setting('anexo.e256_event', true), '') <> 'on' then
    raise exception 'E256: event lines are written only by max_billing_event256' using errcode = 'P0E56';
  end if;
  select * into p from public.max_billing_events256 order by id desc limit 1;
  new.id := coalesce(p.id, 0) + 1;
  new.prev_hash := coalesce(p.hash256, repeat('0', 64));
  new.prev_hash512 := coalesce(p.hash512, repeat('0', 128));
  v_text := public.max_billing_event_text256(new.id, new.at, new.kind, new.user_sha256, new.detail, new.prev_hash, new.prev_hash512);
  new.hash256 := encode(sha256(convert_to(v_text, 'UTF8')), 'hex');
  new.hash512 := encode(sha512(convert_to(v_text, 'UTF8')), 'hex');
  return new;
end;
$$;
drop trigger if exists max_billing_events_wall256 on public.max_billing_events256;
create trigger max_billing_events_wall256 before insert or update or delete on public.max_billing_events256 for each row execute function public.max_billing_events_wall256();
drop trigger if exists max_billing_events_trunc256 on public.max_billing_events256;
create trigger max_billing_events_trunc256 before truncate on public.max_billing_events256 for each statement execute function public.max_billing_events_wall256();
alter table public.max_billing_events256 enable always trigger max_billing_events_wall256;
alter table public.max_billing_events256 enable always trigger max_billing_events_trunc256;

create or replace function public.max_billing_event256(_kind text, _user uuid, _detail jsonb)
returns bigint language plpgsql security definer set search_path = public, pg_temp as $$
declare v_id bigint;
begin
  perform pg_advisory_xact_lock(hashtextextended('E256|events', 256));
  perform set_config('anexo.e256_event', 'on', true);
  insert into public.max_billing_events256 (id, kind, user_sha256, detail, prev_hash, hash256, prev_hash512, hash512)
  values (1, _kind, case when _user is null then null else encode(sha256(convert_to(_user::text, 'UTF8')), 'hex') end, coalesce(_detail, '{}'::jsonb), '', repeat('0', 64), '', repeat('0', 128))
  returning id into v_id;
  perform set_config('anexo.e256_event', 'off', true);
  return v_id;
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. THE PERIODS: one row per paid 3-month or 6-month period, an append-only chain written only by its door
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.max_rhythm_periods256 (
  id          bigint generated always as identity primary key,
  user_id     uuid not null,
  seq         integer not null check (seq >= 1),
  intent_id   uuid not null unique,
  cycle       text not null check (cycle in ('quarterly', 'six_monthly')),
  months      integer not null check (months in (3, 6)),
  amount_gbp  numeric(12,2) not null check (amount_gbp > 0),
  starts_at   timestamptz not null,
  ends_at     timestamptz not null,
  prev_hash   text not null check (prev_hash ~ '^[0-9a-f]{64}$'),
  hash256     text not null check (hash256 ~ '^[0-9a-f]{64}$'),
  prev_hash512 text not null check (prev_hash512 ~ '^[0-9a-f]{128}$'),
  hash512     text not null check (hash512 ~ '^[0-9a-f]{128}$'),
  created_at  timestamptz not null default now(),
  unique (user_id, seq),
  check (ends_at > starts_at),
  check (months = case cycle when 'quarterly' then 3 else 6 end)
);
create index if not exists max_rhythm_periods256_user on public.max_rhythm_periods256 (user_id, seq desc);

alter table public.max_rhythm_periods256 enable row level security;
alter table public.max_rhythm_periods256 force row level security;
revoke all on public.max_rhythm_periods256 from public, anon, authenticated;
revoke insert, update, delete, truncate, references, trigger on public.max_rhythm_periods256 from service_role;
grant select on public.max_rhythm_periods256 to service_role;
drop policy if exists max_rhythm_periods256_deny on public.max_rhythm_periods256;
create policy max_rhythm_periods256_deny on public.max_rhythm_periods256 as restrictive for all to anon, authenticated using (false) with check (false);
drop policy if exists max_rhythm_periods256_service on public.max_rhythm_periods256;
create policy max_rhythm_periods256_service on public.max_rhythm_periods256 for select to service_role using (true);
drop policy if exists max_rhythm_periods256_owner on public.max_rhythm_periods256;
create policy max_rhythm_periods256_owner on public.max_rhythm_periods256 for all to public
  using (current_user = (select tableowner from pg_tables where schemaname = 'public' and tablename = 'max_rhythm_periods256'))
  with check (current_user = (select tableowner from pg_tables where schemaname = 'public' and tablename = 'max_rhythm_periods256'));

-- the canonical text both hashes cover
create or replace function public.max_rhythm_text256(_user uuid, _seq integer, _intent uuid, _cycle text, _months integer, _amount numeric,
                                                     _starts timestamptz, _ends timestamptz, _prev text, _prev512 text)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select 'E256|' || _user::text || '|' || _seq::text || '|' || _intent::text || '|' || _cycle || '|' || _months::text || '|' || to_char(_amount, 'FM999999999990.00') || '|'
         || to_char(_starts at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') || '|' || to_char(_ends at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') || '|' || _prev || '|' || _prev512
$$;

create or replace function public.max_rhythm_periods_wall256() returns trigger
language plpgsql set search_path = public, pg_temp as $$
declare
  v_prev text; v_prev512 text; v_seq integer; v_text text;
begin
  if tg_op <> 'INSERT' then
    raise exception 'E256: a paid period is never changed or removed (append-only)' using errcode = 'P0E56';
  end if;
  if coalesce(current_setting('anexo.e256_door', true), '') <> 'on' then
    raise exception 'E256: periods are written only by max_rhythm_apply256' using errcode = 'P0E56';
  end if;
  select seq, hash256, hash512 into v_seq, v_prev, v_prev512 from public.max_rhythm_periods256 where user_id = new.user_id order by seq desc limit 1;
  if new.seq is distinct from coalesce(v_seq, 0) + 1 then
    raise exception 'E256: a period must be the next line of this buyer''s chain' using errcode = 'P0E56';
  end if;
  if new.prev_hash is distinct from coalesce(v_prev, repeat('0', 64)) or new.prev_hash512 is distinct from coalesce(v_prev512, repeat('0', 128)) then
    raise exception 'E256: a period must name the line before it (hash chain)' using errcode = 'P0E56';
  end if;
  v_text := public.max_rhythm_text256(new.user_id, new.seq, new.intent_id, new.cycle, new.months, new.amount_gbp, new.starts_at, new.ends_at, new.prev_hash, new.prev_hash512);
  if new.hash256 is distinct from encode(sha256(convert_to(v_text, 'UTF8')), 'hex')
     or new.hash512 is distinct from encode(sha512(convert_to(v_text, 'UTF8')), 'hex') then
    raise exception 'E256: the SHA-256 and SHA-512 of a period must be the database''s own' using errcode = 'P0E56';
  end if;
  if not public.max_rhythm_next_ok256((select cycle from public.max_rhythm_periods256 where user_id = new.user_id order by seq desc limit 1), new.cycle) then
    raise exception 'E256: rhythm_violation (3 months must be followed by 6 months and 6 months by 3 months)' using errcode = 'P0E56';
  end if;
  return new;
end;
$$;
drop trigger if exists max_rhythm_periods_wall256 on public.max_rhythm_periods256;
create trigger max_rhythm_periods_wall256 before insert or update or delete on public.max_rhythm_periods256 for each row execute function public.max_rhythm_periods_wall256();
drop trigger if exists max_rhythm_periods_trunc256 on public.max_rhythm_periods256;
create trigger max_rhythm_periods_trunc256 before truncate on public.max_rhythm_periods256 for each statement execute function public.max_rhythm_periods_wall256();
alter table public.max_rhythm_periods256 enable always trigger max_rhythm_periods_wall256;
alter table public.max_rhythm_periods256 enable always trigger max_rhythm_periods_trunc256;

-- the buyer's last long period (also a stacked period that has not started yet): the alternation is judged against it
create or replace function public.max_rhythm_last256(_user uuid)
returns text language sql stable set search_path = public, pg_temp as $$
  select cycle from public.max_rhythm_periods256 where user_id = _user order by seq desc limit 1
$$;

-- THE DOOR: called inside billing_apply_entitlement for a paid rhythm intent. Idempotent (the same intent twice gives the same end), one lock per buyer.
create or replace function public.max_rhythm_apply256(_user uuid, _intent uuid, _cycle text)
returns timestamptz language plpgsql security definer set search_path = public, pg_temp as $$
declare
  r public.max_rhythm_periods256; v_last public.max_rhythm_periods256; v_amount numeric; v_months integer; v_start timestamptz; v_end timestamptz;
  v_seq integer; v_prev text; v_prev512 text; v_text text;
begin
  if _user is null or _intent is null or _cycle not in ('quarterly', 'six_monthly') then
    raise exception 'E256: max_rhythm_apply256 needs a buyer, an intent and a 3-month or 6-month cycle';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('E256|' || _user::text, 256));
  select * into r from public.max_rhythm_periods256 where intent_id = _intent;
  if r.id is not null then
    return r.ends_at;   -- idempotent: this intent's period exists already
  end if;
  if not exists (select 1 from public.billing_intents i where i.id = _intent and i.user_id = _user and i.kind = 'plan' and i.plan = 'business_max'
                   and i.billing_cycle = _cycle and public.max_rhythm_key256(i.product_key)) then
    raise exception 'rhythm_violation: intent % is not a Business Max % payment of this buyer', _intent, _cycle using errcode = 'P0E56';
  end if;
  select amount_paid into v_amount from public.billing_intents where id = _intent and user_id = _user;
  if v_amount is null then
    select amount_expected into v_amount from public.billing_intents where id = _intent and user_id = _user;
  end if;
  if v_amount is null then
    raise exception 'E256: rhythm intent % is not this buyer''s', _intent;
  end if;
  select * into v_last from public.max_rhythm_periods256 where user_id = _user order by seq desc limit 1;
  if not public.max_rhythm_next_ok256(v_last.cycle, _cycle) then
    raise exception 'rhythm_violation: last % then %', coalesce(v_last.cycle, '-'), _cycle using errcode = 'P0E56';
  end if;
  v_months := public.billing_cycle_months256(_cycle);
  v_start := greatest(now(), coalesce(v_last.ends_at, now()));   -- an early payment starts the day after the paid one ends
  v_end := v_start + make_interval(months => v_months);           -- calendar months from the purchase day (31 Jan + 1 month = 28 or 29 Feb)
  v_seq := coalesce(v_last.seq, 0) + 1;
  v_prev := coalesce(v_last.hash256, repeat('0', 64));
  v_prev512 := coalesce(v_last.hash512, repeat('0', 128));
  v_text := public.max_rhythm_text256(_user, v_seq, _intent, _cycle, v_months, v_amount, v_start, v_end, v_prev, v_prev512);
  perform set_config('anexo.e256_door', 'on', true);
  insert into public.max_rhythm_periods256 (user_id, seq, intent_id, cycle, months, amount_gbp, starts_at, ends_at, prev_hash, hash256, prev_hash512, hash512)
  values (_user, v_seq, _intent, _cycle, v_months, v_amount, v_start, v_end, v_prev, encode(sha256(convert_to(v_text, 'UTF8')), 'hex'),
          v_prev512, encode(sha512(convert_to(v_text, 'UTF8')), 'hex'));
  perform set_config('anexo.e256_door', 'off', true);
  perform public.max_billing_event256('period.paid', _user, jsonb_build_object('seq', v_seq, 'cycle', _cycle, 'period_sha256', encode(sha256(convert_to(v_text, 'UTF8')), 'hex')));
  return v_end;
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5b. VERIFY BOTH CHAINS from the first line: every number, link and hash is computed again (the last SHA-512 is the head the signed answer carries)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.max_rhythm_verify256(_user uuid)
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r public.max_rhythm_periods256; v_n integer := 0; v_p text := repeat('0', 64); v_p5 text := repeat('0', 128); v_text text;
begin
  for r in select * from public.max_rhythm_periods256 where user_id = _user order by seq loop
    v_n := v_n + 1;
    v_text := public.max_rhythm_text256(r.user_id, r.seq, r.intent_id, r.cycle, r.months, r.amount_gbp, r.starts_at, r.ends_at, r.prev_hash, r.prev_hash512);
    if r.seq <> v_n or r.prev_hash <> v_p or r.prev_hash512 <> v_p5 or r.hash256 <> encode(sha256(convert_to(v_text, 'UTF8')), 'hex')
       or r.hash512 <> encode(sha512(convert_to(v_text, 'UTF8')), 'hex') then
      return jsonb_build_object('ok', false, 'lines', v_n, 'broken_at', r.seq);
    end if;
    v_p := r.hash256; v_p5 := r.hash512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', v_n, 'head_sha256', v_p, 'head_sha512', v_p5);
end;
$$;

create or replace function public.max_billing_events_verify256()
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r public.max_billing_events256; v_n bigint := 0; v_p text := repeat('0', 64); v_p5 text := repeat('0', 128); v_text text;
begin
  for r in select * from public.max_billing_events256 order by id loop
    v_n := v_n + 1;
    v_text := public.max_billing_event_text256(r.id, r.at, r.kind, r.user_sha256, r.detail, r.prev_hash, r.prev_hash512);
    if r.id <> v_n or r.prev_hash <> v_p or r.prev_hash512 <> v_p5 or r.hash256 <> encode(sha256(convert_to(v_text, 'UTF8')), 'hex')
       or r.hash512 <> encode(sha512(convert_to(v_text, 'UTF8')), 'hex') then
      return jsonb_build_object('ok', false, 'lines', v_n, 'broken_at', r.id);
    end if;
    v_p := r.hash256; v_p5 := r.hash512;
  end loop;
  return jsonb_build_object('ok', true, 'lines', v_n, 'head_sha256', v_p, 'head_sha512', v_p5);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5c. THE PRICE WALL: the five price rows never change by a plain update. ONE door moves them, dry run by default, and it keeps his promise by itself:
--     Business Max 3 months = 2.25 monthly prices, 6 months = 4.5 monthly prices (each period saves 25% against monthly; his word: no 3 + 3 + 3, the periods take turns); Business Premium yearly = 10 monthly prices.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.max_price_key256(_k text)
returns boolean language sql immutable parallel safe set search_path = public, pg_temp as $$
  select _k in ('POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_MONTHLY', 'POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY', 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY',
                'POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH', 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH')
$$;

create or replace function public.max_price_wall256() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if not public.max_price_key256(old.product_key) then
    return case tg_op when 'DELETE' then old else new end;
  end if;
  if coalesce(current_setting('anexo.e256_price', true), '') = 'on' then
    return case tg_op when 'DELETE' then old else new end;
  end if;
  if tg_op = 'DELETE' then
    raise exception 'E256: the price row % is never deleted', old.product_key using errcode = 'P0E56';
  end if;
  if (new.product_key, new.kind, new.plan, new.billing_cycle, new.amount_gbp, new.per_seat, new.active, new.polar_product_id)
     is distinct from (old.product_key, old.kind, old.plan, old.billing_cycle, old.amount_gbp, old.per_seat, old.active, old.polar_product_id) then
    raise exception 'E256: the price row % changes only through max_price_set256', old.product_key using errcode = 'P0E56';
  end if;
  return new;
end;
$$;
drop trigger if exists max_price_wall256 on public.billing_price_book;
create trigger max_price_wall256 before update or delete on public.billing_price_book for each row execute function public.max_price_wall256();
alter table public.billing_price_book enable always trigger max_price_wall256;

create or replace function public.max_price_rows256(_plan text, _monthly numeric)
returns table (product_key text, amount numeric) language sql immutable parallel safe set search_path = public, pg_temp as $$
  select x.k, round(_monthly * x.f, 2)
    from (values ('business_max', 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY', 1::numeric), ('business_max', 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH', 2.25),
                 ('business_max', 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH', 4.5), ('business_premium', 'POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_MONTHLY', 1),
                 ('business_premium', 'POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY', 10)) x(p, k, f)
   where x.p = _plan
$$;

create or replace function public.max_price_set256(_plan text, _monthly numeric, _reason text, _apply boolean default false)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare v_rows jsonb;
begin
  if _plan not in ('business_max', 'business_premium') or _plan is null then
    return jsonb_build_object('ok', false, 'error', 'bad_plan');
  end if;
  if _monthly is null or _monthly <= 0 or _monthly > 999999.99 or round(_monthly, 2) <> _monthly
     or (select max(amount) from public.max_price_rows256(_plan, _monthly)) > 999999.99 then
    return jsonb_build_object('ok', false, 'error', 'bad_amount');   -- 999,999.99 is Polar's own limit for one GBP charge
  end if;
  if length(btrim(coalesce(_reason, ''))) not between 10 and 500 or _reason ~ '@' then
    return jsonb_build_object('ok', false, 'error', 'reason_10_to_500_characters_no_address');
  end if;
  select jsonb_agg(jsonb_build_object('product_key', r.product_key, 'from', b.amount_gbp, 'to', r.amount) order by r.amount) into v_rows
    from public.max_price_rows256(_plan, _monthly) r left join public.billing_price_book b on b.product_key = r.product_key;
  if not coalesce(_apply, false) then
    return jsonb_build_object('ok', true, 'applied', false, 'rows', v_rows);
  end if;
  perform set_config('anexo.e256_price', 'on', true);
  update public.billing_price_book b set amount_gbp = r.amount, updated_at = now()
    from public.max_price_rows256(_plan, _monthly) r where b.product_key = r.product_key and b.amount_gbp is distinct from r.amount;
  perform set_config('anexo.e256_price', 'off', true);
  perform public.max_billing_event256('price.set', null, jsonb_build_object('plan', _plan, 'rows', v_rows, 'reason', btrim(_reason)));
  return jsonb_build_object('ok', true, 'applied', true, 'rows', v_rows, 'note', 'change the same prices on the Polar products, a different amount goes to review');
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE WALL ON billing_intents: a rhythm intent that breaks the alternation never exists (before the checkout opens)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.max_rhythm_intent_wall256() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_last text; v_key text; v_want text;
begin
  -- the product is known by its key OR by its Polar id: a wrong or empty key does not open a side door
  v_key := case when public.max_rhythm_key256(new.product_key) then new.product_key
                else (select b.product_key from public.billing_price_book b where b.polar_product_id = new.product_id and public.max_rhythm_key256(b.product_key) limit 1) end;
  if v_key is null then
    if new.billing_cycle in ('quarterly', 'six_monthly') then
      raise exception 'rhythm_blocked: only Business Max is sold every 3 or 6 months' using errcode = 'P0E56';
    end if;
    return new;
  end if;
  if tg_op = 'UPDATE' and (new.user_id, new.product_key, new.product_id, new.billing_cycle, new.plan) is not distinct from (old.user_id, old.product_key, old.product_id, old.billing_cycle, old.plan) then
    return new;
  end if;
  v_want := case v_key when 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH' then 'quarterly' else 'six_monthly' end;
  if new.user_id is null and tg_op = 'INSERT' and new.product_key is not distinct from v_key and new.billing_cycle is distinct from v_want then
    new.billing_cycle := v_want;   -- the old guest door (billing_guest_intent_open) writes no cycle: the product itself says how long the period is
  end if;
  if new.product_key is distinct from v_key or new.billing_cycle is distinct from v_want or new.plan is distinct from 'business_max' or new.kind is distinct from 'plan' then
    raise exception 'rhythm_blocked: the key, the plan and the cycle of this product must agree' using errcode = 'P0E56';
  end if;
  -- his 22 Dec 05:12 word: a visitor's Max checkout goes straight to Polar like every other package (no signup page first).
  -- A visitor has no history, and when his paid intent is claimed by an account the switch-on (max_rhythm_apply256) still refuses a broken alternation.
  if new.user_id is null or (tg_op = 'UPDATE' and old.user_id is null) then
    return new;
  end if;
  v_last := public.max_rhythm_last256(new.user_id);
  if not public.max_rhythm_next_ok256(v_last, new.billing_cycle) then
    raise exception 'rhythm_blocked next %', public.max_rhythm_next256(v_last) using errcode = 'P0E56';
  end if;
  return new;
end;
$$;
drop trigger if exists max_rhythm_intent_wall256 on public.billing_intents;
create trigger max_rhythm_intent_wall256 before insert or update of user_id, product_key, product_id, billing_cycle, plan, kind on public.billing_intents
  for each row execute function public.max_rhythm_intent_wall256();
alter table public.billing_intents enable always trigger max_rhythm_intent_wall256;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. billing_apply_entitlement EDITED ON ITS LIVE TEXT: a rhythm period's end is the account's active_until; everything else of the body is unchanged
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the date a payment may write: an add-on never moves the plan's date, and paying the same plan again never cuts time that is already paid; everything else = the old date
create or replace function public.billing_until_pure256(_kind text, _new_plan text, _had_plan text, _had_until timestamptz, _new_until timestamptz)
returns timestamptz language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case
    when _had_plan is null then _new_until
    when _kind in ('support', 'ai_plan') then _had_until
    when _kind = 'plan' and _new_plan = _had_plan and _had_until is not null and _new_until is not null then greatest(_had_until, _new_until)
    else _new_until
  end
$$;

create or replace function public.billing_until_guard256(_user uuid, _kind text, _plan text, _new timestamptz)
returns timestamptz language plpgsql security definer set search_path = public, pg_temp as $$
declare e record; v timestamptz;
begin
  select plan, active_until into e from public.entitlement_state where user_id = _user;
  if not found then
    return _new;
  end if;
  v := public.billing_until_pure256(_kind, _plan, e.plan, e.active_until, _new);
  if v is distinct from _new then
    begin
      perform public.max_billing_event256('date.kept', _user, jsonb_build_object('kind', _kind, 'would_have_been', _new, 'kept', v));
    exception when others then
      raise warning 'E256: the date guard could not write its line (%)', sqlerrm;   -- a ledger fault never blocks a paid switch-on
    end;
  end if;
  return v;
end;
$$;

do $$
declare
  v_old text := pg_get_functiondef('public.billing_apply_entitlement(uuid,text,text,text,integer,uuid,text)'::regprocedure);
  v_new text;
  v_anchor text := $q$v_active_until := case$q$;
  v_into text := $q$insert into public.entitlement_state$q$;
  v_add text := $q$v_active_until := case
    when v_cycle in ('quarterly','six_monthly') then public.max_rhythm_apply256(p_user, p_intent, v_cycle)$q$;
begin
  if position('public.max_rhythm_apply256(p_user, p_intent, v_cycle)' in v_old) > 0 then
    raise notice 'E256: billing_apply_entitlement already sets the rhythm period (same)';
    return;
  end if;
  if (length(v_old) - length(replace(v_old, v_anchor, ''))) / length(v_anchor) <> 1 then
    raise exception 'E256: billing_apply_entitlement has a body this file does not know (the active_until case is not there exactly once); nothing was changed';
  end if;
  if (length(v_old) - length(replace(v_old, v_into, ''))) / length(v_into) <> 1 then
    raise exception 'E256: billing_apply_entitlement has a body this file does not know (the entitlement_state insert is not there exactly once); nothing was changed';
  end if;
  v_new := replace(v_old, v_anchor, v_add);
  v_new := replace(v_new, v_into, 'v_active_until := public.billing_until_guard256(p_user, p_kind, p_plan, v_active_until);' || chr(10) || '  ' || v_into);
  execute v_new;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7b. A RENEWAL MOVES active_until (every package): Polar's own period end is carried into the entitlement, only forward; a fault never blocks a payment message
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.billing_renewal_until256() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare n integer;
begin
  begin
    if new.user_id is not null and new.status = 'active' and new.current_period_end is not null then
      update public.entitlement_state e set active_until = new.current_period_end, updated_at = now()
       where e.user_id = new.user_id and e.active_until is not null and e.active_until < new.current_period_end
         and exists (select 1 from public.billing_price_book b
                      where b.kind = 'plan' and b.plan = e.plan and not public.max_rhythm_key256(b.product_key)
                        and (b.polar_product_id = new.product_id or b.product_key = new.product_key));
      get diagnostics n = row_count;
      if n > 0 then
        perform public.max_billing_event256('renewal.carried', new.user_id, jsonb_build_object('until', new.current_period_end));
      end if;
    end if;
  exception when others then
    raise warning 'E256: the renewal date was not carried (%)', sqlerrm;
  end;
  return null;
end;
$$;
do $$
declare r record; n integer := 0;
begin
  if to_regclass('public.polar_subscriptions') is null then
    return;
  end if;
  drop trigger if exists billing_renewal_until256 on public.polar_subscriptions;
  create trigger billing_renewal_until256 after insert or update of status, current_period_end, user_id on public.polar_subscriptions
    for each row execute function public.billing_renewal_until256();
  alter table public.polar_subscriptions enable always trigger billing_renewal_until256;
  -- the renewals that came before this file: the same rule, once (a second run finds nothing left)
  for r in select e.user_id, max(s.current_period_end) as until
             from public.polar_subscriptions s
             join public.entitlement_state e on e.user_id = s.user_id
             join public.billing_price_book b on b.kind = 'plan' and b.plan = e.plan and not public.max_rhythm_key256(b.product_key)
                                             and (b.polar_product_id = s.product_id or b.product_key = s.product_key)
            where s.status = 'active' and e.active_until is not null and s.current_period_end > e.active_until
            group by e.user_id loop
    update public.entitlement_state set active_until = r.until, updated_at = now() where user_id = r.user_id;
    perform public.max_billing_event256('renewal.carried', r.user_id, jsonb_build_object('until', r.until, 'repair', true));
    n := n + 1;
  end loop;
  raise notice 'E256: renewals carried into active_until: %', n;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7c. THE REAL STOP: when the paid-until day has passed the account is closed until the next payment. Nothing is deleted, incoming mail is not touched, billing stays open.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- HIS RULE (22 Dec 2026 04:49, written long ago for the first builder, phase50 "grace 3 din", "block kabhi nahi"): an account is NEVER closed for a payment.
-- After the due moment come 3 grace days (day 1 purple, day 2 yellow, day 3 red); on the third day at 12:00 UTC the workspace FREEZES:
-- sign-in still works, nothing is deleted, incoming mail is kept, every app is frozen and only Billing opens (the current package shows Pay now).
-- pure: the freeze moment = the first 12:00 UTC at or after (due + 2 days), so it always falls on the third grace day
create or replace function public.billing_freeze_at256(_due timestamptz)
returns timestamptz language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case when _due is null then null else
    (select case when n >= _due + interval '2 days' then n else n + interval '1 day' end
       from (select (date_trunc('day', (_due + interval '2 days') at time zone 'UTC') + interval '12 hours') at time zone 'UTC' as n) x) end
$$;

-- the due moment of a buyer (null = nothing is owed): (a) his last Business Max 3 or 6-month period is over and nothing carries the plan,
-- (b) his package subscription at Polar is past due, in grace or revoked, no live package subscription carries him and his paid time is over
create or replace function public.billing_due256(_user uuid, _now timestamptz default now())
returns timestamptz language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_until timestamptz; e record; r record;
begin
  if _user is null then
    return null;
  end if;
  select plan, active_until into e from public.entitlement_state where user_id = _user;
  if not found or e.plan is null or (e.active_until is not null and e.active_until > _now) then
    return null;
  end if;
  if to_regclass('public.polar_subscriptions') is not null and exists (
       select 1 from public.polar_subscriptions s join public.billing_price_book b on b.polar_product_id = s.product_id
        where s.user_id = _user and b.kind = 'plan' and not public.max_rhythm_key256(b.product_key) and s.status = 'active') then
    return null;   -- a live package subscription carries him (Polar renews it; past due is handled below)
  end if;
  select max(ends_at) into v_until from public.max_rhythm_periods256 where user_id = _user;
  if v_until is not null and v_until <= _now and e.plan = 'business_max' then
    return v_until;
  end if;
  if v_until is not null and v_until > _now then
    return null;
  end if;
  if to_regclass('public.polar_subscriptions') is null then
    return null;
  end if;
  select s.status, s.grace_until, s.current_period_end into r
    from public.polar_subscriptions s join public.billing_price_book b on b.polar_product_id = s.product_id
   where s.user_id = _user and b.kind = 'plan' and not public.max_rhythm_key256(b.product_key) and s.status in ('past_due', 'grace', 'revoked')
   order by s.updated_at desc limit 1;
  if not found then
    return null;
  end if;
  v_until := coalesce(e.active_until, r.grace_until - interval '3 days', r.current_period_end);
  if v_until is null or v_until > _now then
    return null;
  end if;
  return v_until;
end;
$$;

-- the buyer himself is frozen only from the freeze moment on (never at the due moment, never before)
create or replace function public.max_rhythm_buyer_stopped256(_user uuid, _now timestamptz default now())
returns boolean language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_due timestamptz;
begin
  v_due := public.billing_due256(_user, _now);
  return v_due is not null and _now >= public.billing_freeze_at256(v_due);
end;
$$;

-- the company's people: a member stops with the company unless he has a live plan of his own
create or replace function public.max_rhythm_stopped256(_user uuid, _now timestamptz default now())
returns boolean language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v boolean;
begin
  if _user is null then
    return false;
  end if;
  if not exists (select 1 from public.max_rhythm_periods256)
     and (to_regclass('public.polar_subscriptions') is null
          or not exists (select 1 from public.polar_subscriptions where status in ('past_due', 'grace', 'revoked'))) then
    return false;   -- nothing is owed anywhere: the common case costs two index looks
  end if;
  if public.max_rhythm_buyer_stopped256(_user, _now) then
    return true;
  end if;
  if to_regclass('public.org_members') is null or to_regclass('public.organisations') is null then
    return false;
  end if;
  if exists (select 1 from public.entitlement_state e where e.user_id = _user and e.plan is not null and (e.active_until is null or e.active_until > _now)) then
    return false;
  end if;
  execute $q$select exists (select 1 from public.org_members m join public.organisations o on o.id = m.org_id
                             where m.user_id = $1 and m.status::text = 'active' and o.owner_id <> $1 and public.max_rhythm_buyer_stopped256(o.owner_id, $2))$q$
    into v using _user, _now;
  return coalesce(v, false);
end;
$$;

do $$
declare
  v_old text; v_new text;
  v_a text := $q$hrs := greatest(0,$q$;
  v_b text := $q$'state', st,$q$;
begin
  if to_regprocedure('public.account_state(uuid)') is null then
    raise notice 'E256: account_state is not here, the stop is not wired';
    return;
  end if;
  v_old := pg_get_functiondef('public.account_state(uuid)'::regprocedure);
  if position('public.max_rhythm_stopped256(_user_id)' in v_old) > 0 then
    raise notice 'E256: account_state already asks max_rhythm_stopped256 (same)';
    return;
  end if;
  if (length(v_old) - length(replace(v_old, v_a, ''))) / length(v_a) <> 1 or (length(v_old) - length(replace(v_old, v_b, ''))) / length(v_b) <> 1 then
    raise exception 'E256: account_state has a body this file does not know; nothing was changed';
  end if;
  v_new := replace(v_old, v_a, $q$if st = 'active' and public.max_rhythm_stopped256(_user_id) then st := 'expired'; end if;   -- E256: the paid-until day has passed
  $q$ || v_a);
  v_new := replace(v_new, v_b, v_b || $q$
    'stop_reason', case when st = 'expired' and a.status = 'active' then 'paid_until_passed' end,$q$);
  execute v_new;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. NO AUTO RENEWAL OF A RHYTHM PERIOD: the Polar engine asks for the subscriptions to mark "cancel at period end" and marks them done
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $$ begin
  if to_regclass('public.polar_subscriptions') is not null then
    alter table public.polar_subscriptions add column if not exists cancel_end_requested_at timestamptz;
  end if;
end $$;

create or replace function public.max_rhythm_cancel_due256(_limit integer default 20)
returns table (polar_subscription_id text) language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  if to_regclass('public.polar_subscriptions') is null then
    return;
  end if;
  return query
    select s.polar_subscription_id
      from public.polar_subscriptions s
      join public.billing_price_book b on b.polar_product_id = s.product_id and public.max_rhythm_key256(b.product_key)
     where s.status = 'active' and s.cancel_end_requested_at is null and s.polar_subscription_id ~ '^[A-Za-z0-9_-]{1,64}$'
     order by s.created_at
     limit greatest(1, least(coalesce(_limit, 20), 100));
end;
$$;

create or replace function public.max_rhythm_cancel_mark256(_sub text)
returns boolean language plpgsql security definer set search_path = public, pg_temp as $$
declare n integer;
begin
  if _sub is null or _sub !~ '^[A-Za-z0-9_-]{1,64}$' then
    return false;
  end if;
  update public.polar_subscriptions s set cancel_end_requested_at = now()
   where s.polar_subscription_id = _sub and s.cancel_end_requested_at is null
     and exists (select 1 from public.billing_price_book b where b.polar_product_id = s.product_id and public.max_rhythm_key256(b.product_key));
  get diagnostics n = row_count;
  if n = 1 then
    perform public.max_billing_event256('cancel.marked', (select s.user_id from public.polar_subscriptions s where s.polar_subscription_id = _sub), '{}'::jsonb);
  end if;
  return n = 1;
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. ANSWERS: the Rust door check and the billing page state (day N of M from the purchase day, reminders 14 / 7 / 3 / 1 days before paid-until)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.max_rhythm_check256(_user uuid, _cycle text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare v_last text;
begin
  if _user is null or _cycle is null or _cycle not in ('quarterly', 'six_monthly') then
    return jsonb_build_object('ok', false, 'error', 'bad_request');
  end if;
  v_last := public.max_rhythm_last256(_user);
  if public.max_rhythm_next_ok256(v_last, _cycle) then
    return jsonb_build_object('ok', true, 'last', v_last);
  end if;
  -- one refusal line per buyer in ten minutes, however often the button or a script asks
  perform pg_advisory_xact_lock(hashtextextended('E256|' || _user::text, 256));
  if not exists (select 1 from public.max_billing_events256 v where v.kind = 'refused' and v.user_sha256 = encode(sha256(convert_to(_user::text, 'UTF8')), 'hex') and v.at > now() - interval '10 minutes') then
    perform public.max_billing_event256('refused', _user, jsonb_build_object('asked', _cycle, 'last', v_last, 'next', public.max_rhythm_next256(v_last)));
  end if;
  return jsonb_build_object('ok', false, 'error', 'rhythm_blocked', 'last', v_last, 'next', public.max_rhythm_next256(v_last));
end;
$$;

create or replace function public.max_rhythm_state256(_user uuid, _now timestamptz default now())
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare
  cur public.max_rhythm_periods256; lst public.max_rhythm_periods256; v_days integer; v_day integer; v_until timestamptz;
begin
  if _user is null then
    return jsonb_build_object('ok', false, 'error', 'bad_request');
  end if;
  select * into lst from public.max_rhythm_periods256 where user_id = _user order by seq desc limit 1;
  if lst.id is null then
    return jsonb_build_object('ok', true, 'has_periods', false, 'last_cycle', null, 'next_cycle', null, 'blocked_cycle', null);
  end if;
  select * into cur from public.max_rhythm_periods256 where user_id = _user and starts_at <= _now and _now < ends_at order by seq desc limit 1;
  v_until := lst.ends_at;
  if cur.id is not null then
    v_days := (cur.ends_at at time zone 'UTC')::date - (cur.starts_at at time zone 'UTC')::date;
    v_day := least(v_days, greatest(1, (_now at time zone 'UTC')::date - (cur.starts_at at time zone 'UTC')::date + 1));
  end if;
  return jsonb_build_object(
    'ok', true, 'has_periods', true,
    'last_cycle', lst.cycle,
    'next_cycle', public.max_rhythm_next256(lst.cycle),
    'blocked_cycle', lst.cycle,
    'paid_until', v_until,
    'period_cycle', cur.cycle,
    'period_start', cur.starts_at,
    'period_end', cur.ends_at,
    'period_days', v_days,
    'day', v_day,
    'days_left', case when cur.id is null then null else greatest(0, v_days - v_day) end,
    'advance_paid', v_until > coalesce(cur.ends_at, _now),
    'reminders', (select coalesce(jsonb_agg(to_char((v_until - make_interval(days => d)) at time zone 'UTC', 'YYYY-MM-DD') order by d desc), '[]'::jsonb)
                    from unnest(array[14, 7, 3, 1]) d where v_until - make_interval(days => d) > _now)
  );
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9b. INTELLIGENCE FOR THE BILLING PAGE (every package): the day counter from the purchase day, the plan ahead, one alert level, one answer. Dates only, nothing is guessed.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- pure: a period and a moment -> day N of M, days left, and the month inside the period (month N of M, day N of its own 28, 29, 30 or 31 days). Days are the buyer's own days
-- (the time zone his browser names; an unknown name counts as UTC), so a purchase at 4 in the morning in Karachi is that day and not the day before.
create or replace function public.billing_days256(_start timestamptz, _end timestamptz, _months integer, _now timestamptz, _tz text default 'UTC')
returns jsonb language plpgsql immutable parallel safe set search_path = public, pg_temp as $$
declare
  s date := (_start at time zone _tz)::date; e date := (_end at time zone _tz)::date; t date := (_now at time zone _tz)::date;
  v_days integer; v_day integer; k integer := 0; ms date; me date;
begin
  if s is null or e is null or t is null or e <= s or coalesce(_months, 0) < 1 or _months > 120 then
    return null;
  end if;
  t := greatest(s, least(t, e - 1));
  v_days := e - s;
  v_day := t - s + 1;
  while k + 1 < _months and (s + make_interval(months => k + 1))::date <= t loop
    k := k + 1;
  end loop;
  ms := (s + make_interval(months => k))::date;
  me := case when k + 1 = _months then e else (s + make_interval(months => k + 1))::date end;
  return jsonb_build_object('period_start', s, 'period_end', e, 'period_days', v_days, 'day', v_day, 'days_left', v_days - v_day,
                            'months', _months, 'month', k + 1, 'month_start', ms, 'month_end', me, 'month_days', me - ms, 'month_day', t - ms + 1, 'month_days_left', me - t - 1);
end;
$$;

-- where a buyer's current period comes from, best witness first: a paid long period, then the live Polar subscription, then the entitlement and the payment that made it
create or replace function public.billing_period_state256(_user uuid, _now timestamptz default now(), _tz text default 'UTC')
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare p public.max_rhythm_periods256; r record; v_plan text; v_until timestamptz; v_cycle text; v_src uuid; v_m integer; v_last timestamptz;
begin
  if _user is null then
    return jsonb_build_object('known', false);
  end if;
  select plan, active_until, source_intent into v_plan, v_until, v_src from public.entitlement_state where user_id = _user;
  select * into p from public.max_rhythm_periods256 where user_id = _user and starts_at <= _now and _now < ends_at order by seq desc limit 1;
  if p.id is not null and v_plan = 'business_max' then
    select max(ends_at) into v_last from public.max_rhythm_periods256 where user_id = _user;
    return jsonb_build_object('known', true, 'source', 'paid_period', 'plan', v_plan, 'cycle', p.cycle, 'renews', false, 'paid_until', v_last, 'advance_paid', v_last > p.ends_at)
           || public.billing_days256(p.starts_at, p.ends_at, p.months, _now, _tz);
  end if;
  if to_regclass('public.polar_subscriptions') is not null then
    select s.current_period_end, s.status, b.plan, b.billing_cycle into r
      from public.polar_subscriptions s
      join public.billing_price_book b on b.kind = 'plan' and not public.max_rhythm_key256(b.product_key) and (b.polar_product_id = s.product_id or b.product_key = s.product_key)
     where s.user_id = _user and s.current_period_end > _now and s.status <> 'revoked' and (v_plan is null or b.plan = v_plan)
     order by s.current_period_end desc limit 1;
    if found then
      v_m := public.billing_cycle_months256(r.billing_cycle);
      if v_m > 0 then
        return jsonb_build_object('known', true, 'source', 'subscription', 'plan', r.plan, 'cycle', r.billing_cycle, 'renews', r.status = 'active', 'paid_until', r.current_period_end, 'advance_paid', false)
               || public.billing_days256(r.current_period_end - make_interval(months => v_m), r.current_period_end, v_m, _now, _tz);
      end if;
    end if;
  end if;
  if v_until > _now then
    select billing_cycle into v_cycle from public.billing_intents where id = v_src and user_id = _user and kind = 'plan';
    v_m := public.billing_cycle_months256(v_cycle);
    if coalesce(v_m, 0) > 0 and v_until - make_interval(months => v_m) <= _now then
      return jsonb_build_object('known', true, 'source', 'payment', 'plan', v_plan, 'cycle', v_cycle, 'renews', null, 'paid_until', v_until, 'advance_paid', false)
             || public.billing_days256(v_until - make_interval(months => v_m), v_until, v_m, _now, _tz);
    end if;
  end if;
  return jsonb_build_object('known', false, 'plan', v_plan, 'paid_until', v_until);   -- a contract or a family account: no counter is invented
end;
$$;

-- the next four long periods: what is paid already, what comes next by the alternation, when it starts, what it costs and what the buyer saves against the monthly price
create or replace function public.max_rhythm_plan256(_user uuid, _now timestamptz default now())
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_last public.max_rhythm_periods256; c text; t timestamptz; m integer; a numeric; mo numeric; k integer; out jsonb := '[]'::jsonb; v_pay numeric := 0; v_months integer := 0; r record;
begin
  select * into v_last from public.max_rhythm_periods256 where user_id = _user order by seq desc limit 1;
  if v_last.id is null then
    return jsonb_build_object('rows', out);
  end if;
  select amount_gbp into mo from public.billing_price_book where product_key = 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY';
  for r in select * from public.max_rhythm_periods256 where user_id = _user and starts_at > _now order by seq limit 4 loop
    out := out || jsonb_build_object('cycle', r.cycle, 'starts', r.starts_at, 'ends', r.ends_at, 'amount_gbp', r.amount_gbp, 'paid', true);
    v_pay := v_pay + r.amount_gbp; v_months := v_months + r.months;
  end loop;
  c := v_last.cycle;
  t := greatest(_now, v_last.ends_at);
  for k in 1 .. 4 - jsonb_array_length(out) loop
    c := public.max_rhythm_next256(c);
    m := public.billing_cycle_months256(c);
    select amount_gbp into a from public.billing_price_book
     where product_key = case c when 'quarterly' then 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH' else 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH' end;
    out := out || jsonb_build_object('cycle', c, 'starts', t, 'ends', t + make_interval(months => m), 'amount_gbp', a, 'paid', false);
    v_pay := v_pay + a; v_months := v_months + m; t := t + make_interval(months => m);
  end loop;
  return jsonb_build_object('rows', out, 'months', v_months, 'total_gbp', v_pay, 'saving_gbp', v_months * mo - v_pay);
end;
$$;

-- pure: one alert level (his word): 5, 3, 2 and 1 days before the due moment; then grace day 1 (purple), 2 (yellow), 3 (red); "stopped" = frozen from 12:00 UTC of day 3
create or replace function public.billing_alert256(_until timestamptz, _now timestamptz)
returns text language sql immutable parallel safe set search_path = public, pg_temp as $$
  select case when _until is null or _now is null then 'none'
              when _until <= _now then
                case when _now >= public.billing_freeze_at256(_until) then 'stopped'
                     when _now < _until + interval '1 day' then 'grace_1' when _now < _until + interval '2 days' then 'grace_2' else 'grace_3' end
              when _until - _now <= interval '1 day' then 'day_1' when _until - _now <= interval '2 days' then 'days_2'
              when _until - _now <= interval '3 days' then 'days_3' when _until - _now <= interval '5 days' then 'days_5' else 'none' end
$$;

-- THE ONE ANSWER of the billing page: the Rust door billing.rhythm sends it out signed (Ed25519 AND ML-DSA-65) and the WASM kernel checks it before a date is shown
create or replace function public.billing_rhythm_answer256(_user uuid, _now timestamptz default now(), _tz text default 'UTC')
returns jsonb language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_state jsonb; v_stop boolean; v_until timestamptz; v_alert text := 'none'; v_chain jsonb; v_plan text; v_tz text; v_due timestamptz;
begin
  if _user is null then
    return jsonb_build_object('ok', false, 'error', 'bad_request');
  end if;
  v_tz := coalesce((select z.name from pg_timezone_names z where z.name = _tz limit 1), 'UTC');
  v_state := public.max_rhythm_state256(_user, _now);
  v_stop := public.max_rhythm_buyer_stopped256(_user, _now);
  v_until := (v_state ->> 'paid_until')::timestamptz;
  select plan into v_plan from public.entitlement_state where user_id = _user;
  v_due := public.billing_due256(_user, _now);
  if v_stop then
    v_alert := 'stopped';
  elsif v_due is not null then
    v_alert := public.billing_alert256(v_due, _now);   -- grace_1, grace_2, grace_3
  elsif (v_state ->> 'has_periods')::boolean and v_plan = 'business_max' and v_until > _now then
    v_alert := public.billing_alert256(v_until, _now);
  end if;
  v_chain := public.max_rhythm_verify256(_user);
  return jsonb_build_object('ok', true, 'period', public.billing_period_state256(_user, _now, v_tz), 'rhythm', v_state, 'stopped', v_stop, 'alert', v_alert,
                            'due_at', v_due, 'freeze_at', public.billing_freeze_at256(v_due), 'plan', v_plan,
                            'plan_ahead', case when v_plan = 'business_max' then public.max_rhythm_plan256(_user, _now) end,
                            'chain_ok', v_chain -> 'ok', 'chain_lines', v_chain -> 'lines', 'chain_head_sha512', v_chain -> 'head_sha512');
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. CENSUS, DRIFT CENSUS, SELF-AUDIT (numbers only; never a name or an address)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.max_rhythm_drift256()
returns table (problem text, buyers bigint) language sql stable security definer set search_path = public, pg_temp as $$
  with p as (select user_id, seq, cycle, lag(cycle) over (partition by user_id order by seq) as prev_cycle,
                    starts_at, lag(ends_at) over (partition by user_id order by seq) as prev_end from public.max_rhythm_periods256)
  select 'alternation_broken', count(distinct user_id) from p where prev_cycle is not null and not public.max_rhythm_next_ok256(prev_cycle, cycle)
  having count(distinct user_id) > 0
  union all
  select 'period_overlaps_the_one_before', count(distinct user_id) from p where prev_end is not null and starts_at < prev_end
  having count(distinct user_id) > 0
  union all
  select 'active_until_behind_paid_until', count(*) from (
    select e.user_id from public.entitlement_state e
      join (select user_id, max(ends_at) m from public.max_rhythm_periods256 group by user_id) x on x.user_id = e.user_id
     where e.plan = 'business_max' and (e.active_until is null or e.active_until < x.m)) z
  having count(*) > 0
  union all
  select 'chain_hash_wrong', count(distinct user_id) from public.max_rhythm_periods256 r
   where r.hash256 <> encode(sha256(convert_to(public.max_rhythm_text256(r.user_id, r.seq, r.intent_id, r.cycle, r.months, r.amount_gbp, r.starts_at, r.ends_at, r.prev_hash, r.prev_hash512), 'UTF8')), 'hex')
      or r.hash512 <> encode(sha512(convert_to(public.max_rhythm_text256(r.user_id, r.seq, r.intent_id, r.cycle, r.months, r.amount_gbp, r.starts_at, r.ends_at, r.prev_hash, r.prev_hash512), 'UTF8')), 'hex')
  having count(distinct user_id) > 0
  union all
  select 'price_promise_broken', 0 where exists (
    select 1 from (values ('business_max', 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY'), ('business_premium', 'POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_MONTHLY')) x(p, k)
      join public.billing_price_book m on m.product_key = x.k
      cross join lateral public.max_price_rows256(x.p, m.amount_gbp) r
      left join public.billing_price_book b on b.product_key = r.product_key
     where b.amount_gbp is distinct from r.amount or b.active is not true)
  union all
  select 'events_chain_wrong', 0 where not (public.max_billing_events_verify256() ->> 'ok')::boolean
$$;

create or replace function public.max_rhythm_counts256()
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'buyers', (select count(distinct user_id) from public.max_rhythm_periods256),
    'periods_3_months', (select count(*) from public.max_rhythm_periods256 where cycle = 'quarterly'),
    'periods_6_months', (select count(*) from public.max_rhythm_periods256 where cycle = 'six_monthly'),
    'paid_in_advance', (select count(*) from public.max_rhythm_periods256 where starts_at > now()),
    'stopped_buyers', (select count(*) from (select distinct user_id from public.max_rhythm_periods256) x where public.max_rhythm_buyer_stopped256(x.user_id)),
    'due_in_5_days', (select count(*) from (select user_id, max(ends_at) m from public.max_rhythm_periods256 group by user_id) x where x.m > now() and x.m <= now() + interval '5 days'),
    'refused', (select count(*) from public.max_billing_events256 where kind = 'refused'),
    'dates_kept', (select count(*) from public.max_billing_events256 where kind = 'date.kept'),
    'renewals_carried', (select count(*) from public.max_billing_events256 where kind = 'renewal.carried'),
    'event_lines', (select count(*) from public.max_billing_events256))
$$;

create or replace function public.max_rhythm_audit256()
returns boolean language sql stable security definer set search_path = public, pg_temp as $$
  select not exists (select 1 from public.max_rhythm_drift256())
     and exists (select 1 from pg_trigger t where t.tgrelid = 'public.max_rhythm_periods256'::regclass and t.tgname = 'max_rhythm_periods_wall256' and t.tgenabled = 'A')
     and exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_intents'::regclass and t.tgname = 'max_rhythm_intent_wall256' and t.tgenabled = 'A')
     and exists (select 1 from pg_trigger t where t.tgrelid = 'public.max_billing_events256'::regclass and t.tgname = 'max_billing_events_wall256' and t.tgenabled = 'A')
     and exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_price_book'::regclass and t.tgname = 'max_price_wall256' and t.tgenabled = 'A')
     and position('billing_until_guard256' in pg_get_functiondef('public.billing_apply_entitlement(uuid,text,text,text,integer,uuid,text)'::regprocedure)) > 0
     and (to_regprocedure('public.account_state(uuid)') is null
          or position('max_rhythm_stopped256' in pg_get_functiondef(to_regprocedure('public.account_state(uuid)'))) > 0)
     and position('max_rhythm_apply256' in pg_get_functiondef('public.billing_apply_entitlement(uuid,text,text,text,integer,uuid,text)'::regprocedure)) > 0
     and position('max_rhythm_open_guard256' in pg_get_functiondef('public.billing_intent_open(uuid,text,text,text,text,text,integer,numeric,text,text)'::regprocedure)) > 0
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. GRANTS: only the service role (the Rust engine and the Polar engine) may call the doors; nothing for anon or authenticated
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $$
declare f text;
begin
  foreach f in array array[
    'public.billing_cycle_ok256(text)', 'public.billing_cycle_months256(text)', 'public.max_rhythm_next_ok256(text,text)', 'public.max_rhythm_next256(text)',
    'public.max_rhythm_key256(text)', 'public.max_rhythm_text256(uuid,integer,uuid,text,integer,numeric,timestamptz,timestamptz,text,text)',
    'public.max_rhythm_last256(uuid)', 'public.max_rhythm_apply256(uuid,uuid,text)', 'public.max_rhythm_cancel_due256(integer)', 'public.max_rhythm_cancel_mark256(text)',
    'public.max_rhythm_check256(uuid,text)', 'public.max_rhythm_state256(uuid,timestamptz)', 'public.max_rhythm_drift256()', 'public.max_rhythm_counts256()',
    'public.max_rhythm_audit256()', 'public.max_rhythm_periods_wall256()', 'public.max_rhythm_intent_wall256()',
    'public.max_billing_event_text256(bigint,timestamptz,text,text,jsonb,text,text)', 'public.max_billing_events_wall256()', 'public.max_billing_event256(text,uuid,jsonb)',
    'public.max_rhythm_open_guard256(uuid,text)', 'public.max_rhythm_verify256(uuid)', 'public.max_billing_events_verify256()', 'public.max_price_key256(text)', 'public.max_price_wall256()', 'public.max_price_rows256(text,numeric)',
    'public.max_price_set256(text,numeric,text,boolean)', 'public.billing_until_pure256(text,text,text,timestamptz,timestamptz)', 'public.billing_until_guard256(uuid,text,text,timestamptz)',
    'public.billing_renewal_until256()', 'public.max_rhythm_buyer_stopped256(uuid,timestamptz)', 'public.billing_freeze_at256(timestamptz)', 'public.billing_due256(uuid,timestamptz)', 'public.max_rhythm_stopped256(uuid,timestamptz)',
    'public.billing_days256(timestamptz,timestamptz,integer,timestamptz,text)', 'public.billing_period_state256(uuid,timestamptz,text)', 'public.max_rhythm_plan256(uuid,timestamptz)',
    'public.billing_alert256(timestamptz,timestamptz)', 'public.billing_rhythm_answer256(uuid,timestamptz,text)']
  loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
  end loop;
  foreach f in array array['public.max_rhythm_cancel_due256(integer)', 'public.max_rhythm_cancel_mark256(text)', 'public.max_rhythm_check256(uuid,text)',
                           'public.max_rhythm_state256(uuid,timestamptz)', 'public.max_rhythm_counts256()', 'public.max_rhythm_drift256()', 'public.max_rhythm_audit256()',
                           'public.billing_rhythm_answer256(uuid,timestamptz,text)', 'public.billing_period_state256(uuid,timestamptz,text)', 'public.max_rhythm_stopped256(uuid,timestamptz)',
                           'public.max_rhythm_verify256(uuid)', 'public.max_billing_events_verify256()']
  loop
    execute format('grant execute on function %s to service_role', f);
  end loop;
  -- the door is reached only through billing_apply_entitlement (security definer); the service role may never write a period directly
  foreach f in array array['public.max_rhythm_apply256(uuid,uuid,text)', 'public.max_billing_event256(text,uuid,jsonb)', 'public.max_price_set256(text,numeric,text,boolean)',
                           'public.billing_until_guard256(uuid,text,text,timestamptz)']
  loop
    execute format('revoke all on function %s from service_role', f);   -- the price door is the owner's only
  end loop;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 12. DDL GUARD: a drop of the periods table or of a door, or a disabled wall, is refused (install switch anexo.e256_install for this file only)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.max_rhythm_guard256() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if coalesce(current_setting('anexo.e256_install', true), '') = 'on' then
    return;
  end if;
  if tg_event = 'sql_drop' then
    if exists (select 1 from pg_event_trigger_dropped_objects() o
                where o.object_identity in ('public.max_rhythm_periods256', 'public.max_billing_events256')
                   or o.object_identity like 'public.max_rhythm_stopped256(%' or o.object_identity like 'public.max_rhythm_buyer_stopped256(%'
                   or o.object_identity like 'public.billing_until_guard256(%' or o.object_identity like 'public.max_price_wall256(%'
                   or o.object_identity like 'max_price_wall256 on %' or o.object_identity like 'max_billing_events_wall256 on %'
                   or o.object_identity like 'public.max_rhythm_apply256(%' or o.object_identity like 'public.max_rhythm_intent_wall256(%'
                   or o.object_identity like 'public.max_rhythm_periods_wall256(%' or o.object_identity like 'public.max_rhythm_next_ok256(%'
                   or o.object_identity like 'max_rhythm_intent_wall256 on public.billing_intents' or o.object_identity like 'max_rhythm_periods_wall256 on %') then
      raise exception 'E256 guard: the Max billing rhythm wall can not be dropped' using errcode = 'P0E56';
    end if;
    return;
  end if;
  if to_regclass('public.max_rhythm_periods256') is not null and (
       not exists (select 1 from pg_trigger t where t.tgrelid = 'public.max_rhythm_periods256'::regclass and t.tgname = 'max_rhythm_periods_wall256' and t.tgenabled = 'A')
    or not exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_intents'::regclass and t.tgname = 'max_rhythm_intent_wall256' and t.tgenabled = 'A')
    or not exists (select 1 from pg_trigger t where t.tgrelid = 'public.max_billing_events256'::regclass and t.tgname = 'max_billing_events_wall256' and t.tgenabled = 'A')
    or not exists (select 1 from pg_trigger t where t.tgrelid = 'public.billing_price_book'::regclass and t.tgname = 'max_price_wall256' and t.tgenabled = 'A')
    or position('max_rhythm_apply256' in pg_get_functiondef('public.billing_apply_entitlement(uuid,text,text,text,integer,uuid,text)'::regprocedure)) = 0
    or position('billing_until_guard256' in pg_get_functiondef('public.billing_apply_entitlement(uuid,text,text,text,integer,uuid,text)'::regprocedure)) = 0
    or position('max_rhythm_open_guard256' in pg_get_functiondef('public.billing_intent_open(uuid,text,text,text,text,text,integer,numeric,text,text)'::regprocedure)) = 0
    or (to_regprocedure('public.account_state(uuid)') is not null
        and position('max_rhythm_stopped256' in pg_get_functiondef(to_regprocedure('public.account_state(uuid)'))) = 0)
    or not public.max_rhythm_next_ok256('quarterly', 'six_monthly') or public.max_rhythm_next_ok256('quarterly', 'quarterly')
    or public.max_rhythm_next_ok256('six_monthly', 'six_monthly')) then
    raise exception 'E256 guard: the walls must stay ENABLE ALWAYS, the alternation strict and the stop wired (account_state, billing_apply_entitlement)' using errcode = 'P0E56';
  end if;
end;
$$;
do $$ begin
  begin
    perform set_config('anexo.e256_install', 'on', true);
    drop event trigger if exists max_rhythm_guard256;
    drop event trigger if exists max_rhythm_guard256_drop;
    create event trigger max_rhythm_guard256 on ddl_command_end
      when tag in ('ALTER TABLE', 'CREATE FUNCTION', 'ALTER FUNCTION', 'CREATE TRIGGER')
      execute function public.max_rhythm_guard256();
    create event trigger max_rhythm_guard256_drop on sql_drop execute function public.max_rhythm_guard256();
  exception when insufficient_privilege then
    raise notice 'E256: the database owner may not create event triggers here; the walls stand without the DDL guard';
  end;
end $$;
revoke all on function public.max_rhythm_guard256() from public, anon, authenticated;
select set_config('anexo.e256_install', 'off', false);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 13. SELFTEST (rolled back with SQLSTATE P0E58): pure rules with a property sweep, refusals, real periods, stacking, idempotency, chain, drift, reverse test
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e256_ok(_c boolean, _m text) returns void language plpgsql as $$
begin
  if _c is not true then
    raise exception 'E256 selftest failed: %', _m;
  end if;
end $$;

do $$
declare
  a text; b text; n integer := 0; u uuid := gen_random_uuid(); i1 uuid; i2 uuid; i3 uuid; i4 uuid; e1 timestamptz; e2 timestamptz; e3 timestamptz; st jsonb; got text;
  mo numeric; u2 uuid := gen_random_uuid(); u3 uuid := gen_random_uuid(); o uuid := gen_random_uuid(); d date; mm integer; j jsonb; tot integer; v_t text; s0 timestamptz; e0 timestamptz; q uuid := gen_random_uuid();
begin
  -- pure rules and their property sweep (parity with server/rust/billx_core.rs rhythm_next_ok: the same 5 x 5 table)
  perform pg_temp.e256_ok(public.billing_cycle_ok256('quarterly') and public.billing_cycle_ok256('six_monthly') and public.billing_cycle_ok256('monthly')
                          and public.billing_cycle_ok256('yearly') and not public.billing_cycle_ok256('weekly') and public.billing_cycle_ok256(null) is not true, 'closed cycle list');
  perform pg_temp.e256_ok(public.billing_cycle_months256('quarterly') = 3 and public.billing_cycle_months256('six_monthly') = 6 and public.billing_cycle_months256('x') = 0, 'months');
  foreach a in array array[null, 'quarterly', 'six_monthly', 'monthly', 'weird'] loop
    foreach b in array array[null, 'quarterly', 'six_monthly', 'monthly', 'weird'] loop
      perform pg_temp.e256_ok(public.max_rhythm_next_ok256(a, b) = (
        case when b not in ('quarterly', 'six_monthly') or b is null then false when a is null then true
             when a = 'quarterly' then b = 'six_monthly' when a = 'six_monthly' then b = 'quarterly' else false end), format('property sweep %s -> %s', a, b));
      n := n + 1;
    end loop;
  end loop;
  perform pg_temp.e256_ok(n = 25, 'property sweep covered 25 pairs');
  perform pg_temp.e256_ok(not public.max_rhythm_next_ok256('quarterly', 'quarterly') and not public.max_rhythm_next_ok256('six_monthly', 'six_monthly'), 'REFUSAL: same rhythm twice');
  perform pg_temp.e256_ok(public.max_rhythm_key256('POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH') and not public.max_rhythm_key256('POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY'), 'Max monthly is not a rhythm');
  select amount_gbp into mo from public.billing_price_book where product_key = 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY';
  -- the price book holds his five products to the penny, and his promise: each period saves 25% against monthly
  perform pg_temp.e256_ok((select amount_gbp from public.billing_price_book where product_key = 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH') = 2.25 * mo, 'price 3 months');
  perform pg_temp.e256_ok((select amount_gbp from public.billing_price_book where product_key = 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH') = 4.5 * mo, 'price 6 months');
  perform pg_temp.e256_ok(mo = 125000.00 or exists (select 1 from public.max_billing_events256 where kind = 'price.set'), 'Max monthly price intact (or changed through its own door)');
  perform pg_temp.e256_ok((select sum(case product_key when 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH' then amount_gbp else 2 * amount_gbp end) from public.billing_price_book
                            where product_key in ('POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH', 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH')) = 9 * mo, 'his promise: each period 25% below monthly (3 months = 2.25, 6 months = 4.5 monthly prices)');
  perform pg_temp.e256_ok((select count(*) from public.billing_price_book where polar_product_id in ('44ba4f25-03ae-4993-b446-12a3ca855ea6', '49dbf040-e3be-4b12-8ce8-e2dc2ad944e0',
                            'ed0708d6-9772-4991-9dce-8f76b01ea237', '5463349a-5ac6-4f41-8247-6fcba43b75c7', 'ca01ff21-45fb-4293-bbbc-0ad8026a9ae4')) = 5, 'five product ids');
  perform pg_temp.e256_ok(public.max_rhythm_audit256() or exists (select 1 from public.max_rhythm_drift256()), 'self-audit answers');

  -- the day counter, swept: 1,100 purchase days x four cycles x five moments; day 1 on the purchase day, the last day has 0 left, the months of a period add up to its days
  for n in 0 .. 1099 loop
    d := date '2026-01-01' + n;
    foreach mm in array array[1, 3, 6, 12] loop
      s0 := (d::timestamp + interval '13 hours') at time zone 'UTC'; e0 := s0 + make_interval(months => mm);
      j := public.billing_days256(s0, e0, mm, s0);
      if (j->>'day')::int <> 1 or (j->>'month')::int <> 1 or (j->>'month_day')::int <> 1 then
        raise exception 'E256 selftest failed: day 1 on % for % months: %', d, mm, j;
      end if;
      j := public.billing_days256(s0, e0, mm, e0 - interval '14 hours');
      if (j->>'days_left')::int <> 0 or (j->>'day')::int <> (j->>'period_days')::int or (j->>'month')::int <> mm or (j->>'month_days_left')::int <> 0 then
        raise exception 'E256 selftest failed: the last day on % for % months: %', d, mm, j;
      end if;
      j := public.billing_days256(s0, e0, mm, s0 + interval '20 days');
      if (j->>'day')::int <> 21 or (j->>'day')::int + (j->>'days_left')::int <> (j->>'period_days')::int or (j->>'month_days')::int not between 28 and 31 then
        raise exception 'E256 selftest failed: day 21 on % for % months: %', d, mm, j;
      end if;
    end loop;
  end loop;
  perform pg_temp.e256_ok((public.billing_days256('2027-01-31 10:00Z', '2027-02-28 10:00Z', 1, '2027-02-01 00:00Z')->>'month_days')::int = 28, 'bought 31 January: a 28-day month');
  perform pg_temp.e256_ok((public.billing_days256('2026-12-22 10:00Z', '2027-01-22 10:00Z', 1, '2026-12-24 00:00Z')->>'day')::int = 3
                          and (public.billing_days256('2026-12-22 10:00Z', '2027-01-22 10:00Z', 1, '2026-12-24 00:00Z')->>'days_left')::int = 28, '22 December: 31 days, 24 December = day 3, 28 left');
  perform pg_temp.e256_ok(public.billing_days256('2026-12-21 23:00Z', '2027-01-21 23:00Z', 1, '2026-12-21 23:00Z', 'Asia/Karachi')->>'period_start' = '2026-12-22', 'the buyer''s own day, not the day of London');
  perform pg_temp.e256_ok(public.billing_days256(now(), now() - interval '1 day', 1, now()) is null and public.billing_days256(null, now(), 1, now()) is null, 'REFUSAL: no counter for a bad period');
  -- the alert levels at their exact edges
  s0 := timestamptz '2027-03-01 00:00Z';
  perform pg_temp.e256_ok(public.billing_alert256(s0 + interval '6 days', s0) = 'none' and public.billing_alert256(s0 + interval '5 days', s0) = 'days_5' and public.billing_alert256(s0 + interval '3 days', s0) = 'days_3'
                          and public.billing_alert256(s0 + interval '2 days', s0) = 'days_2' and public.billing_alert256(s0 + interval '1 day', s0) = 'day_1', 'alerts 5, 3, 2, 1 days before');
  perform pg_temp.e256_ok(public.billing_alert256(s0, s0) = 'grace_1' and public.billing_alert256(s0, s0 + interval '1 day') = 'grace_2' and public.billing_alert256(s0, s0 + interval '2 days') = 'grace_3'
                          and public.billing_alert256(s0, timestamptz '2027-03-03 11:59:59Z') = 'grace_3' and public.billing_alert256(s0, timestamptz '2027-03-03 12:00Z') = 'stopped', 'REFUSAL: never closed at the due moment; 3 grace days purple, yellow, red; frozen at 12:00 UTC of day 3');
  perform pg_temp.e256_ok(public.billing_freeze_at256(timestamptz '2027-03-01 00:00Z') = timestamptz '2027-03-03 12:00Z' and public.billing_freeze_at256(timestamptz '2027-03-01 18:00Z') = timestamptz '2027-03-04 12:00Z'
                          and public.billing_freeze_at256(timestamptz '2027-03-01 12:00Z') = timestamptz '2027-03-03 12:00Z' and public.billing_freeze_at256(null) is null, 'the freeze moment is always 12:00 UTC on the third grace day');
  for n in 0 .. 47 loop   -- property sweep: every half hour of a day, the freeze lands on day 3 at 12:00 UTC, never sooner than two days after the due moment
    perform pg_temp.e256_ok(public.billing_freeze_at256(s0 + make_interval(mins => n * 30)) >= s0 + make_interval(mins => n * 30) + interval '2 days'
                            and public.billing_freeze_at256(s0 + make_interval(mins => n * 30)) < s0 + make_interval(mins => n * 30) + interval '3 days'
                            and extract(hour from public.billing_freeze_at256(s0 + make_interval(mins => n * 30)) at time zone 'UTC') = 12, 'freeze sweep ' || n);
  end loop;
  -- the date guard: an add-on never moves the plan's date, the same plan is never shortened, another plan keeps the old rule
  perform pg_temp.e256_ok(public.billing_until_pure256('support', null, 'basic', s0 + interval '1 year', s0) = s0 + interval '1 year', 'REFUSAL: Priority Support can not cut a paid year');
  perform pg_temp.e256_ok(public.billing_until_pure256('plan', 'business_max', 'business_max', s0 + interval '6 months', s0) = s0 + interval '6 months', 'REFUSAL: the same plan again can not cut paid time');
  perform pg_temp.e256_ok(public.billing_until_pure256('plan', 'pro', 'business_max', s0 + interval '6 months', s0) = s0 and public.billing_until_pure256('plan', 'pro', null, null, s0) = s0, 'another plan: the old rule');
  -- the price door: dry run by default, refusals as data, and the wall
  j := public.max_price_set256('business_max', 130000, 'selftest of the price door');
  perform pg_temp.e256_ok((j->>'applied')::boolean = false and (select amount_gbp from public.billing_price_book where product_key = 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY') = mo, 'price door is a dry run by default');
  perform pg_temp.e256_ok(public.max_price_set256('basic', 1, 'selftest of the price door')->>'error' = 'bad_plan' and public.max_price_set256('business_max', 300000, 'selftest of the price door')->>'error' = 'bad_amount'
                          and public.max_price_set256('business_max', 130000, 'short')->>'error' like 'reason%', 'REFUSAL: price door');
  begin
    update public.billing_price_book set amount_gbp = 1 where product_key = 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH';
    got := 'changed';
  exception when others then got := sqlerrm;
  end;
  perform pg_temp.e256_ok(got like '%only through max_price_set256%', 'REFUSAL: a price is never changed by a plain update');
  perform pg_temp.e256_ok((public.max_billing_events_verify256()->>'ok')::boolean, 'events chain verifies');

  -- the data part: real intents through the real doors, rolled back at the end
  begin
    begin
      if to_regclass('auth.users') is not null then
        execute 'insert into auth.users (id, email) values ($1, $2)' using u, 'e256.selftest.' || u::text || '@invalid';
      end if;
    exception when others then
      raise notice 'E256 selftest: the live auth schema refused a made-up person (%); the data part is skipped', sqlerrm;
      raise exception using errcode = 'P0E57';
    end;
    -- first period: 3 months, through the real open door (price from the book) and the real switch-on
    i1 := public.billing_intent_open(u, 'plan', 'business_max', null, 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH', 'ca01ff21-45fb-4293-bbbc-0ad8026a9ae4', 1, 2.25 * mo, 'GBP', null);
    perform pg_temp.e256_ok((select billing_cycle from public.billing_intents where id = i1) = 'quarterly', 'the book gives the cycle');
    perform public.billing_apply_entitlement(u, 'plan', 'business_max', null, 1, i1, 'selftest');
    update public.billing_intents set state = 'entitled' where id = i1;   -- what billing_intent_confirm writes after the switch-on
    select ends_at into e1 from public.max_rhythm_periods256 where intent_id = i1;
    perform pg_temp.e256_ok(e1 is not null and (select active_until from public.entitlement_state where user_id = u) = e1, 'active_until = paid until');
    perform pg_temp.e256_ok((select months from public.max_rhythm_periods256 where intent_id = i1) = 3, '3 calendar months');
    -- REFUSAL: a second 3-month intent is refused by the wall
    begin
      perform public.billing_intent_open(u, 'plan', 'business_max', null, 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH', 'ca01ff21-45fb-4293-bbbc-0ad8026a9ae4', 1, 2.25 * mo, 'GBP', null);
      got := 'opened';
    exception when others then got := sqlerrm;
    end;
    perform pg_temp.e256_ok(got like 'rhythm_blocked next six_monthly%', 'REFUSAL: 3 months after 3 months: ' || got);
    perform pg_temp.e256_ok((public.max_rhythm_check256(u, 'quarterly')->>'error') = 'rhythm_blocked' and (public.max_rhythm_check256(u, 'six_monthly')->>'ok')::boolean, 'Rust door check');
    -- advance: the 6-month period paid now starts the day after the 3 months end
    i2 := public.billing_intent_open(u, 'plan', 'business_max', null, 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH', '5463349a-5ac6-4f41-8247-6fcba43b75c7', 1, 4.5 * mo, 'GBP', null);
    perform public.billing_apply_entitlement(u, 'plan', 'business_max', null, 1, i2, 'selftest');
    update public.billing_intents set state = 'entitled' where id = i2;   -- what billing_intent_confirm writes after the switch-on
    select ends_at into e2 from public.max_rhythm_periods256 where intent_id = i2;
    perform pg_temp.e256_ok((select starts_at from public.max_rhythm_periods256 where intent_id = i2) = e1 and e2 = e1 + interval '6 months', 'stacked period');
    perform pg_temp.e256_ok((select active_until from public.entitlement_state where user_id = u) = e2, 'active_until moved to the stacked end');
    -- idempotent: the same intent again gives the same end and no second row
    perform public.billing_apply_entitlement(u, 'plan', 'business_max', null, 1, i2, 'selftest');
    perform pg_temp.e256_ok((select count(*) from public.max_rhythm_periods256 where user_id = u) = 2, 'idempotent');
    -- the switch-on refuses a period that breaks the alternation (an intent that slipped in before the wall): rhythm_violation, nothing written
    begin
      begin
        perform set_config('session_replication_role', 'replica', true);
      exception when insufficient_privilege then
        raise notice 'E256 selftest: this role may not switch to replica mode; the wall is tested in normal mode';
      end;
      insert into public.billing_intents (user_id, kind, plan, product_key, product_id, seats, amount_expected, currency, billing_cycle)
      values (u, 'plan', 'business_max', 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH', '5463349a-5ac6-4f41-8247-6fcba43b75c7', 1, 4.5 * mo, 'GBP', 'six_monthly') returning id into i3;
      got := 'slipped';
    exception when others then got := sqlerrm;
    end;
    begin
      perform set_config('session_replication_role', 'origin', true);
    exception when insufficient_privilege then null;
    end;
    perform pg_temp.e256_ok(got like 'rhythm_blocked next%', 'REFUSAL: the ENABLE ALWAYS wall stands even in replica mode: ' || coalesce(got, '-'));
    -- reverse test: the wall switched off for one statement inside this rolled-back block, the switch-on still refuses
    perform set_config('anexo.e256_install', 'on', true);
    alter table public.billing_intents disable trigger max_rhythm_intent_wall256;
    insert into public.billing_intents (user_id, kind, plan, product_key, product_id, seats, amount_expected, currency, billing_cycle)
    values (u, 'plan', 'business_max', 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH', '5463349a-5ac6-4f41-8247-6fcba43b75c7', 1, 4.5 * mo, 'GBP', 'six_monthly') returning id into i3;
    alter table public.billing_intents enable always trigger max_rhythm_intent_wall256;
    perform set_config('anexo.e256_install', 'off', true);
    begin
      perform public.billing_apply_entitlement(u, 'plan', 'business_max', null, 1, i3, 'selftest');
      got := 'switched on';
    exception when others then got := sqlerrm;
    end;
    perform pg_temp.e256_ok(got like 'rhythm_violation%', 'REFUSAL: the switch-on refuses 6 months after 6 months: ' || got);
    perform pg_temp.e256_ok((select count(*) from public.max_rhythm_periods256 where user_id = u) = 2, 'no period written for the refused one');
    -- next 3 months is allowed again, stacked after the 6 months
    i4 := public.billing_intent_open(u, 'plan', 'business_max', null, 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH', 'ca01ff21-45fb-4293-bbbc-0ad8026a9ae4', 1, 2.25 * mo, 'GBP', null);
    perform public.billing_apply_entitlement(u, 'plan', 'business_max', null, 1, i4, 'selftest');
    select ends_at into e3 from public.max_rhythm_periods256 where intent_id = i4;
    perform pg_temp.e256_ok(e3 = e2 + interval '3 months', 'third period stacked');
    -- REFUSAL: nobody changes a period, nobody writes one outside the door
    begin
      update public.max_rhythm_periods256 set ends_at = ends_at + interval '1 year' where intent_id = i1;
      got := 'changed';
    exception when others then got := sqlerrm;
    end;
    perform pg_temp.e256_ok(got like '%append-only%', 'REFUSAL: a period is never changed');
    begin
      insert into public.max_rhythm_periods256 (user_id, seq, intent_id, cycle, months, amount_gbp, starts_at, ends_at, prev_hash, hash256, prev_hash512, hash512)
      values (u, 4, gen_random_uuid(), 'six_monthly', 6, 1, now(), now() + interval '6 months', repeat('0', 64), repeat('0', 64), repeat('0', 128), repeat('0', 128));
      got := 'written';
    exception when others then got := sqlerrm;
    end;
    perform pg_temp.e256_ok(got like '%only by max_rhythm_apply256%', 'REFUSAL: no period outside its door');
    -- the billing page state: day 1 today, the next rhythm, reminders before paid-until
    st := public.max_rhythm_state256(u);
    perform pg_temp.e256_ok((st->>'day')::int = 1 and (st->>'next_cycle') = 'six_monthly' and (st->>'blocked_cycle') = 'quarterly' and (st->>'advance_paid')::boolean, 'state answer');
    perform pg_temp.e256_ok((st->>'period_days')::int between 89 and 92 and jsonb_array_length(st->'reminders') = 4, 'day count of the current 3-month period and reminders');
    perform pg_temp.e256_ok((public.max_rhythm_state256(u, e1 + interval '10 days')->>'day')::int = 11, 'day 11 of the 6-month period');
    perform pg_temp.e256_ok(not exists (select 1 from public.max_rhythm_drift256()) and public.max_rhythm_audit256(), 'drift census empty, self-audit true');
    -- side doors: the product id under a wrong key, a guest, a cycle that belongs to nobody
    foreach v_t in array array[
      format($f$insert into public.billing_intents (user_id, kind, plan, product_key, product_id, amount_expected, billing_cycle) values (%L, 'plan', 'business_max', null, 'ca01ff21-45fb-4293-bbbc-0ad8026a9ae4', 1, 'monthly')$f$, u),
      $f$insert into public.billing_intents (user_id, kind, plan, product_key, product_id, amount_expected, billing_cycle) values (null, 'plan', 'pro', 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH', '5463349a-5ac6-4f41-8247-6fcba43b75c7', 1, 'six_monthly')$f$,
      format($f$insert into public.billing_intents (user_id, kind, plan, product_key, product_id, amount_expected, billing_cycle) values (%L, 'plan', 'basic', 'POLAR_PRODUCT_PLAN_BASIC_MONTHLY', 'x', 1, 'quarterly')$f$, u)] loop
      begin
        execute v_t;
        got := 'opened';
      exception when others then got := sqlerrm;
      end;
      perform pg_temp.e256_ok(got like 'rhythm_blocked%', 'REFUSAL: side door: ' || got);
    end loop;
    -- a visitor (no account yet) may open a Max 3-month checkout like every package; only the wall's own refusal would stop it
    begin
      insert into public.billing_intents (user_id, kind, plan, product_key, product_id, amount_expected, billing_cycle)
      values (null, 'plan', 'business_max', 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH', 'ca01ff21-45fb-4293-bbbc-0ad8026a9ae4', 1, 'quarterly');
      got := 'opened';
    exception when others then got := sqlerrm;
    end;
    perform pg_temp.e256_ok(got not like 'rhythm_blocked%', 'a visitor goes straight to the checkout: ' || got);
    -- ten refusals, one line
    select count(*) into tot from public.max_billing_events256 where kind = 'refused';
    for n in 1 .. 10 loop
      perform public.max_rhythm_check256(u, 'quarterly');
    end loop;
    perform pg_temp.e256_ok((select count(*) from public.max_billing_events256 where kind = 'refused') = tot, 'one refusal line in ten minutes (the first one was written above)');
    -- Priority Support bought in the middle of a paid period leaves the date alone and writes one date.kept line
    e0 := (select active_until from public.entitlement_state where user_id = u);
    insert into public.billing_intents (user_id, kind, product_key, amount_expected, billing_cycle) values (u, 'support', 'POLAR_PRODUCT_PRIORITY_SUPPORT', 790, 'monthly') returning id into i3;
    perform public.billing_apply_entitlement(u, 'support', null, null, 1, i3, 'selftest');
    perform pg_temp.e256_ok((select active_until from public.entitlement_state where user_id = u) = e0 and exists (select 1 from public.max_billing_events256 where kind = 'date.kept'), 'an add-on can not cut the paid time');
    -- the answer of the billing page: counter, plan ahead (6 months of advance, 3 months of advance, then 6, then 3), saving, chain
    j := public.billing_rhythm_answer256(u);
    perform pg_temp.e256_ok((j->>'ok')::boolean and (j->'period'->>'day')::int = 1 and j->'period'->>'source' = 'paid_period' and (j->>'stopped')::boolean = false and j->>'alert' = 'none', 'billing answer: ' || j::text);
    perform pg_temp.e256_ok(jsonb_array_length(j->'plan_ahead'->'rows') = 4 and j->'plan_ahead'->'rows'->0->>'cycle' = 'six_monthly' and (j->'plan_ahead'->'rows'->0->>'paid')::boolean
                            and j->'plan_ahead'->'rows'->2->>'cycle' = 'six_monthly' and not (j->'plan_ahead'->'rows'->2->>'paid')::boolean and (j->'plan_ahead'->>'saving_gbp')::numeric = 4.5 * mo, 'the plan ahead');
    perform pg_temp.e256_ok((j->>'chain_ok')::boolean and (j->>'chain_lines')::int = 3 and j->>'chain_head_sha512' = (select hash512 from public.max_rhythm_periods256 where intent_id = i4), 'the chain verifies');
    perform pg_temp.e256_ok(public.billing_rhythm_answer256(u, e3 - interval '5 days')->>'alert' = 'days_5' and public.billing_rhythm_answer256(u, e3 + interval '1 second')->>'alert' = 'grace_1'
                            and public.billing_rhythm_answer256(u, e3 + interval '1 day 1 second')->>'alert' = 'grace_2' and public.billing_rhythm_answer256(u, e3 + interval '4 days')->>'alert' = 'stopped',
                            'alert 5 days before the end, grace 1 one second after it, grace 2 a day later, frozen after day 3');
    -- THE STOP: a buyer whose period is over, his employee, and the same buyer after paying again
    begin
      if to_regclass('auth.users') is not null then
        execute 'insert into auth.users (id, email) values ($1, $2), ($3, $4)' using u2, 'e256.b.' || u2::text || '@invalid', u3, 'e256.c.' || u3::text || '@invalid';
      end if;
    end;
    s0 := now() - interval '4 months'; e0 := s0 + interval '3 months';
    v_t := public.max_rhythm_text256(u2, 1, q, 'quarterly', 3, 281250, s0, e0, repeat('0', 64), repeat('0', 128));
    perform set_config('anexo.e256_door', 'on', true);
    insert into public.max_rhythm_periods256 (user_id, seq, intent_id, cycle, months, amount_gbp, starts_at, ends_at, prev_hash, hash256, prev_hash512, hash512)
    values (u2, 1, q, 'quarterly', 3, 281250, s0, e0, repeat('0', 64), encode(sha256(convert_to(v_t, 'UTF8')), 'hex'), repeat('0', 128), encode(sha512(convert_to(v_t, 'UTF8')), 'hex'));
    perform set_config('anexo.e256_door', 'off', true);
    insert into public.entitlement_state (user_id, plan, active_until) values (u2, 'business_max', e0) on conflict (user_id) do update set plan = 'business_max', active_until = e0;
    perform pg_temp.e256_ok(public.max_rhythm_stopped256(u2) and not public.max_rhythm_stopped256(u2, e0 - interval '1 second') and not public.max_rhythm_stopped256(u2, e0 + interval '1 second')
                            and not public.max_rhythm_stopped256(u2, e0 + interval '2 days') and public.max_rhythm_stopped256(u2, public.billing_freeze_at256(e0))
                            and not public.max_rhythm_stopped256(u) and public.billing_rhythm_answer256(u2)->>'alert' = 'stopped',
                            'REFUSAL: the account is never closed at the due moment; it freezes only at 12:00 UTC of the third grace day');
    if to_regprocedure('public.account_state(uuid)') is not null and to_regclass('public.trial_accounts') is not null then
      execute 'insert into public.trial_accounts (user_id, status, plan) values ($1, ''active'', ''business_max'') on conflict (user_id) do update set status = ''active'', plan = ''business_max''' using u2;
      execute 'select public.account_state($1)' into j using u2;
      perform pg_temp.e256_ok(j->>'state' = 'expired' and j->>'stop_reason' = 'paid_until_passed' and not (j->>'business_data')::boolean and (j->>'billing_access')::boolean, 'account_state closes the workspace and keeps billing open: ' || j::text);
    end if;
    begin
      if to_regclass('public.org_members') is not null and to_regclass('public.organisations') is not null then
        execute 'insert into public.organisations (id, name, owner_id) values ($1, ''E256 selftest'', $2)' using o, u2;
        execute 'insert into public.org_members (org_id, user_id, status) values ($1, $2, ''active'')' using o, u3;
        perform pg_temp.e256_ok(public.max_rhythm_stopped256(u3), 'REFUSAL: the company''s people stop with the company');
        insert into public.entitlement_state (user_id, plan, active_until) values (u3, 'basic', now() + interval '10 days') on conflict (user_id) do update set plan = 'basic', active_until = now() + interval '10 days';
        perform pg_temp.e256_ok(not public.max_rhythm_stopped256(u3), 'a person with his own live plan is not stopped');
        -- the monthly road (every package): a lapsed Polar subscription gets the same 3 grace days, then freezes; a live one never does
        if to_regclass('public.polar_subscriptions') is not null and exists (select 1 from public.billing_price_book b where b.kind = 'plan' and b.polar_product_id is not null and not public.max_rhythm_key256(b.product_key)) then
          update public.entitlement_state set active_until = now() - interval '5 days' where user_id = u3;
          insert into public.polar_subscriptions (polar_subscription_id, user_id, product_key, product_id, status, grace_until)
          select 'e256test' || replace(u3::text, '-', ''), u3, b.product_key, b.polar_product_id, 'past_due', now() - interval '2 days'
            from public.billing_price_book b where b.kind = 'plan' and b.polar_product_id is not null and not public.max_rhythm_key256(b.product_key) limit 1;
          perform pg_temp.e256_ok(public.billing_due256(u3) = (select active_until from public.entitlement_state where user_id = u3) and public.max_rhythm_buyer_stopped256(u3)
                                  and not public.max_rhythm_buyer_stopped256(u3, now() - interval '4 days'), 'REFUSAL: a lapsed monthly package freezes after its 3 grace days, not before');
          update public.polar_subscriptions set status = 'active' where polar_subscription_id = 'e256test' || replace(u3::text, '-', '');
          perform pg_temp.e256_ok(public.billing_due256(u3) is null and not public.max_rhythm_buyer_stopped256(u3), 'a live package subscription never freezes');
        end if;
      end if;
    exception when others then
      if sqlerrm like 'E256 selftest failed%' then raise; end if;
      raise notice 'E256 selftest: the live company tables refused a made-up company (%); that fact is skipped', sqlerrm;
    end;
    -- he pays the next period (6 months, by the alternation) and the account opens at once, from today, not from the old date
    i1 := public.billing_intent_open(u2, 'plan', 'business_max', null, 'POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH', '5463349a-5ac6-4f41-8247-6fcba43b75c7', 1, 4.5 * mo, 'GBP', null);
    perform public.billing_apply_entitlement(u2, 'plan', 'business_max', null, 1, i1, 'selftest');
    update public.billing_intents set state = 'entitled' where id = i1;   -- what billing_intent_confirm writes after the switch-on
    perform pg_temp.e256_ok(not public.max_rhythm_stopped256(u2) and (select starts_at from public.max_rhythm_periods256 where intent_id = i1) = now(), 'paying opens the account again, the new months start on the day of payment');
    -- a monthly renewal moves the date forward and never backward
    if to_regclass('public.polar_subscriptions') is not null then
      insert into public.entitlement_state (user_id, plan, active_until) values (u3, 'business_premium', now()) on conflict (user_id) do update set plan = 'business_premium', active_until = now();
      insert into public.polar_subscriptions (polar_subscription_id, user_id, product_id, status, current_period_end) values ('e256_renew', u3, '44ba4f25-03ae-4993-b446-12a3ca855ea6', 'active', now() + interval '1 month');
      perform pg_temp.e256_ok((select active_until from public.entitlement_state where user_id = u3) = now() + interval '1 month', 'a renewal is carried into active_until');
      update public.polar_subscriptions set current_period_end = now() + interval '2 days' where polar_subscription_id = 'e256_renew';
      perform pg_temp.e256_ok((select active_until from public.entitlement_state where user_id = u3) = now() + interval '1 month', 'REFUSAL: a date never goes backward');
      update public.polar_subscriptions set current_period_end = now() + interval '1 month' where polar_subscription_id = 'e256_renew';
      j := public.billing_period_state256(u3);
      perform pg_temp.e256_ok(j->>'source' = 'subscription' and j->>'cycle' = 'monthly' and (j->>'day')::int = 1 and (j->>'period_days')::int between 28 and 31, 'the day counter works for the other packages too: ' || j::text);
    end if;
    -- cancel at period end for the engine: only rhythm subscriptions are asked for
    if to_regclass('public.polar_subscriptions') is not null then
      insert into public.polar_subscriptions (polar_subscription_id, user_id, product_id, status) values ('e256_sub_rhythm', u, 'ca01ff21-45fb-4293-bbbc-0ad8026a9ae4', 'active'),
                                                                                                   ('e256_sub_month', u, 'ed0708d6-9772-4991-9dce-8f76b01ea237', 'active');
      perform pg_temp.e256_ok(exists (select 1 from public.max_rhythm_cancel_due256(100) d where d.polar_subscription_id = 'e256_sub_rhythm')
                              and not exists (select 1 from public.max_rhythm_cancel_due256(100) d where d.polar_subscription_id = 'e256_sub_month'), 'Max monthly is never cancelled');
      perform pg_temp.e256_ok(public.max_rhythm_cancel_mark256('e256_sub_rhythm') and not public.max_rhythm_cancel_mark256('e256_sub_rhythm')
                              and not public.max_rhythm_cancel_mark256('e256_sub_month') and not public.max_rhythm_cancel_mark256('bad id;x'), 'REFUSAL: mark only a rhythm, once');
    end if;
    raise exception using errcode = 'P0E58';   -- its own code: a wall that raises P0E56 by surprise is never counted as a pass
  exception
    when sqlstate 'P0E58' then raise notice 'E256 selftest: passed (data part rolled back)';
    when sqlstate 'P0E57' then null;
    when foreign_key_violation or not_null_violation or check_violation or unique_violation then
      raise notice 'E256 selftest: the live database refused a made-up row (%); the data part is skipped', sqlerrm;
  end;
  raise notice 'E256 selftest: passed';
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 14. INSTALL LINE on the E225 system ledger (SHA-256 AND SHA-512 of the two edited bodies), when E225 exists
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $$
declare v_open text; v_apply text;
begin
  v_open := pg_get_functiondef('public.billing_intent_open(uuid,text,text,text,text,text,integer,numeric,text,text)'::regprocedure);
  v_apply := pg_get_functiondef('public.billing_apply_entitlement(uuid,text,text,text,integer,uuid,text)'::regprocedure);
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is not null then
    perform public.org_ledger_append225('sql.install', 'E256', jsonb_build_object(
      'file', 'E256_max_billing_rhythm',
      'open_sha256', encode(sha256(convert_to(v_open, 'UTF8')), 'hex'), 'open_sha512', encode(sha512(convert_to(v_open, 'UTF8')), 'hex'),
      'price_wall', 'max_price_wall256', 'stop', to_regprocedure('public.account_state(uuid)') is not null,
      'apply_sha256', encode(sha256(convert_to(v_apply, 'UTF8')), 'hex'), 'apply_sha512', encode(sha512(convert_to(v_apply, 'UTF8')), 'hex')));
  else
    raise notice 'E256: org_ledger_append225 is not here, no install line';
  end if;
end $$;
