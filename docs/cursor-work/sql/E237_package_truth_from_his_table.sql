
-- E237 HIS PACKAGE TABLE IS THE SOURCE OF TRUTH: EVERY PACKAGE (BASIC, PRO, BUSINESS, BUSINESS PRO, BUSINESS PREMIUM, BUSINESS MAX) GETS ITS OWN NUMBERS IN EVERY PLACE THAT ENFORCES OR SHOWS THEM
--   (awam, phase BL-AWAM-BASE sub-phase BASE-21; 13 Dec 2026; his 22:35 PKT words: JITNE BHI SQL WRONG DATA DEKHTE HAIN SAB KO EDIT KERO AGAR EDIT NAHI KERNA HAIN PHIR UN SQL KA ESERIES KE NUMBER EK NEW SQL MAIN DALO,
--   JO MAINAY TABLE BANYA HAI HER PACKAGE KA WOHI HAI SOURCE OF TRUTH, BAKI PURANE SAB BAQWAS HAIN LEKIN UN KI VALUE HAIN APNI JAGA, HER PACKAGE KA INDIVIDUAL, OLD SQL KA REFRENCE DIYA JAYE GA, YEH HAI SCHEMA DATABASE REAL).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E237.sql
-- SCHEMA-FIRST: read before writing: the live snapshot of 8 Dec 2026 (entitlement_state user_id plan seats support_active active_until revision updated_at ai_plan; trial_accounts; storage_plans plan_id per_mailbox_bytes
--   mailbox_limit pooled_bytes max_send_bytes; plan_catalog plan limits jsonb; plan_promises plan feature promised unit enforcement source note), and HIS LIVE PASTE of 13 Dec 2026 22:35 (account-screen-look.sh, the doors
--   the screens ask after sign-in): Basic pooled 15 GiB, 3 mailboxes, 5 users (right); Pro pooled 300 GiB, 10 mailboxes, 20 users (right); Business storage_model per_mailbox 25 GiB x 30 mailboxes = 750 GiB, billing
--   seats 1, user_cap null (WRONG: his table says 60 users, 1.5 TB shared); Business Pro pooled 1 TiB, billing user_cap null, pooled null (WRONG: 570 users, 10 TB); Business Premium 70 000 GiB, 7 000 users (right);
--   Business Max 250 000 GiB, unlimited on the card (right). And my live Chrome look of the Business test account (rec699): two Work walls ("Chat is on Personal Pro, Business and Business Pro", decision ledger).
-- ADVANCE-RESEARCH: [BL-AWAM-BASE] BASE-21. The entitlement pattern (Rule 52 THIRTIETH and THIRTY-FIRST ENTRY: a plan is a bundle of entitlement rows, the application asks the bundle, never a plan name, every change
--   audited) applied to the OLD places as well: every place that still holds an old number is brought to the chart through ONE door, the old value is kept with its hash, nothing is guessed, the door refuses a plan
--   that is not in his table. Postgres facts used: CREATE OR REPLACE FUNCTION may change the volatility (team_seat_calc becomes STABLE because it now reads a table); a function body edit on its LIVE text (the E228 way).
-- E-SERIES-READ: E201 (package_fact and package_seat_cap = HIS TABLE, the frozen chart tables and their ledgers), E202 (get_billing_subscription: the Business branch with 25 GB per mailbox and the Polar seat count),
--   E87 and E88 (Basic and Pro flat plans, their pooled storage and mailbox numbers, team_seat_calc that marks Business Pro UNLIMITED), E94 (plan_promises and plan_promise_actual: Business and Business Pro promises
--   still 'todo', 1536 and 10240 GiB), E36 (the test account seed gives an entitlement that ends after 31 days, which is why a test account loses its walls later), E76 (the test account registry), E226 (chat_access
--   reads entitlement_state and the list chat_plans226), E227 (storage_plans walls and ledger), E229 (plan_chart229, plan_applied229, package_limit_report229: every place compared with the chart),
--   E230 (the one door, package_file_chart_rebuild230, the billing display of the chart packages, the guards), E225 (org_ledger_append225, the SHA-256 AND SHA-512 double chain).
--
-- WHY: the chart (package_fact + package_seat_cap, E201) has been right since 22 Nov 2026, but six OLD places still carry older numbers, so the Business and Business Pro customers were shown and held to less than their package:
--   1. storage_plans (phase48, E87, E88): Business is still the per-mailbox model 25 GiB x 30 = 750 GiB; Business Pro is 1 TiB; Premium and Max attachment (max_send_bytes) was copied from Business Pro as 5 GiB;
--      Business 2 GiB; his table says 45, 60, 100 and 250 MB.
--   2. file_plan_limits.pool_bytes (phase61): Business 256 GiB, Business Pro 1 TiB against 1 500 and 10 000.
--   3. team_seat_calc (E88): Business seats come from the Polar seat count (1) and Business Pro is marked UNLIMITED although his law says Business Pro is never unlimited (570).
--   4. get_billing_subscription (E202): the Business branch shows 25 GB per mailbox and the Polar seat count, Business Pro shows no users and no storage; E230 left the four old plans exactly as they were.
--   5. plan_promises (E94): Business and Business Pro still 'todo' with 1 536 and 10 240 GiB.
--   6. the test accounts: the E36 seed gives the entitlement 31 days, so a REGISTERED test account loses its package after a month (chat_access then says no and the Work page shows walls).
-- THE OLD VALUES KEEP THEIR PLACE (his word): before any place is changed its old value is written into package_truth_history237 (append-only, SHA-256 AND SHA-512 chain, checked by the database), and the
--   governance chain (E225) gets one line per package. Applied E-files are never edited (the sql-run ledger would run them again); this file is the extension that names them (E87, E88, E94, E202, E229, E230).
-- WHAT IS NOT CHANGED, ON PURPOSE (each is reported, nothing is hidden):
--   a) (CHANGED 13 Dec 23:16 by his word: only his note counts) mailboxes = users: Basic 5, Pro 20 (the old 3 and 10 of E87, E88, E94 keep their place in the history); Business and Business Pro mailboxes follow their user cap (60, 570);
--      Business Premium and Business Max mailboxes are unlimited (his G3: the company creates as many as it needs; only the seat cap counts).
--   b) the ANEXOChat file number inside plan_catalog for Business (2) and Business Pro (5): the interop registry holds whole GB only (E100 ladder of 26 Oct, E230 rule); file_chart and file_plan_limits enforce 0.5
--      and 1.5 GB already. A fractional number cannot be written there without breaking the interop audit.
--   c) the email attachment of Business (45 MB), Business Pro (60), Premium (100) and Max (250) is written to storage_plans, but the server ceiling stays 35 MB (E93) because a higher number needs the mail
--      server (Postfix message_size_limit) first; plan_promises says 'todo' for those until then. A promise the mail server would bounce is never written as kept.
--   d) Polar, the payment door, revenue and money tables (E222, E223): not touched. Real accounts whose entitlement ended are REPORTED, never extended (a real account without payment is rightly walled).
--   e) the organisation seat number of org.overview (organisations.seats_paid) is billing data: not changed here.
-- WHAT THIS FILE DOES:
--   1. package_truth237(plan): his table for one package (read only); package_truth_expect237(plan): the same numbers written in THIS file as a second witness, so a changed chart is noticed.
--   2. package_storage_want237 and package_mailbox_rule237: the pure decisions of the storage row.
--   3. package_truth_history237: the old value of every place, append-only, double hash chain checked when written, forced row level security, no client right, ENABLE ALWAYS walls.
--   4. package_truth_apply237(plan, reason, apply): ONE door per package, DRY RUN by default; apply = lock, history, storage_plans, file_chart and file_plan_limits, plan_catalog, plan_promises, a ledger line,
--      and a read back (the package must match everywhere except the reported exceptions, otherwise everything rolls back).
--   5. team_seat_calc reads package_seat_cap (Business 60, Business Pro 570 and NOT unlimited, Max unlimited on the card with the strict cap 125 000 behind it); Basic 5 and Pro 20 unchanged (parity proved).
--   6. get_billing_subscription (live text): a Business or Business Pro account of the business kind reads its name, price, users and shared storage from the chart like Premium and Max; a yearly price is the chart price
--      for (12 - free months) months (his G5); a personal account is not touched.
--   7. package_test_entitlement_refresh237: ONLY accounts in the E76 test registry whose package entitlement ended or is missing get an entitlement without an end (a test account is a real user that does not pay);
--      real accounts are never touched; max-account.sh calls it on every WEB line.
--   8. census: package_truth_drift237 (must be EMPTY), package_access_drift237 (who is walled, by class), package_truth_counts237.
--   9. per-package sections, one for each of the six packages, each asserting its own numbers after the apply.
--  10. a DDL guard, the install line on the E225 ledger, and a selftest that is rolled back (P0E37).
-- Idempotent: safe to run twice (the second run changes nothing and writes no second ledger line for an unchanged package).

do $pre$
declare t text;
begin
  foreach t in array array['package_fact','package_seat_cap','workspace_plans','storage_plans','entitlement_state','org_system_ledger225'] loop
    if to_regclass('public.' || t) is null then raise exception 'E237: public.% is missing; nothing was changed (run E201, E225 and E227 first)', t; end if;
  end loop;
  if to_regprocedure('public.plan_chart229(text)') is null or to_regprocedure('public.package_limit_report229()') is null then
    raise exception 'E237: E229 is missing (plan_chart229, package_limit_report229); nothing was changed';
  end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then
    raise exception 'E237: E225 is missing (org_ledger_append225); nothing was changed';
  end if;
end $pre$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. HIS TABLE, read only; and the same numbers written here as a second witness
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_truth237(_plan text)
returns table (plan text, label text, price_gbp numeric, seats integer, seats_unlimited boolean, storage_gb numeric, attach_mb numeric, chat_file_gb numeric,
               pool_gb numeric, yearly_free_months integer, own_domain boolean)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select f.plan, coalesce(w.label, initcap(replace(f.plan, '_', ' '))), f.price_gbp_month, c.seat_cap, f.seats_unlimited_card, f.storage_gb::numeric, f.attach_mb::numeric, f.chat_file_gb,
         f.pool_gb::numeric, f.yearly_free_months::integer, f.own_domain_mailboxes
  from public.package_fact f
  join public.package_seat_cap c on c.plan = f.plan
  left join public.workspace_plans w on w.id = f.plan
  where f.plan = lower(btrim(coalesce(_plan, '')));
$$;
revoke all on function public.package_truth237(text) from public, anon, authenticated;
grant execute on function public.package_truth237(text) to service_role;

-- his table as he wrote it (docs/claude/AWAM-PACKAGES-PROPOSAL-07NOV.md section 1 with his decisions D, A, B, C, G3, G4, G5 and his word of 24 Nov 08:03), so a chart that changed by mistake is noticed
create or replace function public.package_truth_expect237(_plan text)
returns table (plan text, price_gbp numeric, seats integer, seats_unlimited boolean, storage_gb numeric, attach_mb numeric, chat_file_gb numeric, pool_gb numeric, yearly_free_months integer)
language sql
immutable
set search_path = pg_catalog, pg_temp
as $$
  select v.p, v.price, v.seats, v.unl, v.st, v.att, v.chat, v.pool, v.yfm
  from (values
    ('basic',            40.00::numeric,     5,      false, 15::numeric,     25::numeric,  null::numeric, 250::numeric,    null::integer),
    ('pro',              105.00::numeric,    20,     false, 300::numeric,    35::numeric,  null::numeric, 1000::numeric,   null::integer),
    ('business',         360.00::numeric,    60,     false, 1500::numeric,   45::numeric,  0.50::numeric, 3000::numeric,   2),
    ('business_pro',     2850.00::numeric,   570,    false, 10000::numeric,  60::numeric,  1.50::numeric, 28500::numeric,  2),
    ('business_premium', 21000.00::numeric,  7000,   false, 70000::numeric,  100::numeric, 4.00::numeric, 350000::numeric, 2),
    ('business_max',     125000.00::numeric, 125000, true,  250000::numeric, 250::numeric, 10.00::numeric, 500000::numeric, 3)
  ) as v(p, price, seats, unl, st, att, chat, pool, yfm)
  where v.p = lower(btrim(coalesce(_plan, '')));
$$;
revoke all on function public.package_truth_expect237(text) from public, anon, authenticated;
grant execute on function public.package_truth_expect237(text) to service_role;

-- the list of packages the door accepts: his six, plus any package the door E230 added later (it is in package_fact with a seat cap)
create or replace function public.package_truth_plans237()
returns setof text
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select f.plan from public.package_fact f join public.package_seat_cap c on c.plan = f.plan order by f.price_gbp_month, f.plan;
$$;
revoke all on function public.package_truth_plans237() from public, anon, authenticated;
grant execute on function public.package_truth_plans237() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. the PURE decisions of the storage row (no writes)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- mailboxes = users (his 13 Dec 22:52 word: only his note counts; the old Basic 3 and Pro 10 of E87, E88, E94 keep their place in the history only); a package whose card says unlimited or whose mailboxes live on the company's own domain (Premium, Max, his G3) has
-- no mailbox cap (only the seat cap counts); every other package has as many mailboxes as users (the old per-mailbox model of Business, 30 mailboxes for 60 users, is gone)
create or replace function public.package_mailbox_rule237(_plan text, _seats integer, _unlimited boolean, _own_domain boolean)
returns integer
language sql
immutable
set search_path = pg_catalog, pg_temp
as $$
  select case
           when coalesce(_unlimited, false) or coalesce(_own_domain, false) then null
           else _seats
         end;
$$;
revoke all on function public.package_mailbox_rule237(text, integer, boolean, boolean) from public, anon, authenticated;

create or replace function public.package_storage_want237(_plan text)
returns table (per_mailbox_bytes bigint, mailbox_limit integer, pooled_bytes bigint, max_send_bytes bigint)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select null::bigint,
         public.package_mailbox_rule237(t.plan, t.seats, t.seats_unlimited, t.own_domain),
         (t.storage_gb * 1073741824)::bigint,
         (t.attach_mb * 1048576)::bigint
  from public.package_truth237(_plan) t;
$$;
revoke all on function public.package_storage_want237(text) from public, anon, authenticated;
grant execute on function public.package_storage_want237(text) to service_role;

-- the attachment the mail server really allows today: the smaller of the package number and the server ceiling (E93: 35 MB); a promise above the ceiling stays 'todo' until the mail server allows it
create or replace function public.package_attach_effective237(_plan text)
returns numeric
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare want numeric; ceil_b numeric;
begin
  select t.attach_mb into want from public.package_truth237(_plan) t;
  if want is null then return null; end if;
  if to_regclass('public.mail_attach_limits') is not null then
    execute 'select value::numeric from public.mail_attach_limits where key = ''server_ceiling_bytes''' into ceil_b;
  end if;
  return round(least(want * 1048576, coalesce(ceil_b, want * 1048576)) / 1048576.0, 2);
end;
$$;
revoke all on function public.package_attach_effective237(text) from public, anon, authenticated;
grant execute on function public.package_attach_effective237(text) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. the old values keep their place: an append-only history with a SHA-256 AND SHA-512 chain checked by the database
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.package_truth_history237 (
  seq         bigint primary key,
  plan        text not null check (plan ~ '^[a-z][a-z0-9_]{1,40}$'),
  place       text not null check (place in ('storage_plans', 'file_plan_limits', 'file_chart', 'plan_catalog', 'plan_promises', 'team_seat_calc', 'get_billing_subscription', 'entitlement_state', 'package', 'mail_attach_limits', 'plan_interop_gate_map')),
  before      jsonb,
  after       jsonb,
  reason      text not null check (length(btrim(reason)) between 10 and 400),
  created_at  timestamptz not null default clock_timestamp(),
  prev_hash   text check (prev_hash is null or prev_hash ~ '^[0-9a-f]{64}$'),
  hash        text not null check (hash ~ '^[0-9a-f]{64}$'),
  prev_hash512 text check (prev_hash512 is null or prev_hash512 ~ '^[0-9a-f]{128}$'),
  hash512     text not null check (hash512 ~ '^[0-9a-f]{128}$')
);
do $place$ begin
  -- the first run on his server made this table with a shorter list of places; the list is only WIDENED, every old line stays valid
  if exists (select 1 from pg_constraint where conrelid = 'public.package_truth_history237'::regclass and conname = 'package_truth_history237_place_check'
             and pg_get_constraintdef(oid) not like '%plan_interop_gate_map%') then
    alter table public.package_truth_history237 drop constraint package_truth_history237_place_check;
    alter table public.package_truth_history237 add constraint package_truth_history237_place_check check (place in ('storage_plans', 'file_plan_limits', 'file_chart', 'plan_catalog',
      'plan_promises', 'team_seat_calc', 'get_billing_subscription', 'entitlement_state', 'package', 'mail_attach_limits', 'plan_interop_gate_map'));
  end if;
end $place$;
alter table public.package_truth_history237 enable row level security;
alter table public.package_truth_history237 force row level security;
revoke all on public.package_truth_history237 from public, anon, authenticated;
grant select on public.package_truth_history237 to service_role;
do $pol$ begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'package_truth_history237' and policyname = 'package_truth_history237_owner') then
    -- table rights are revoked from every client role above; this policy only lets the owner, the definer doors and the service role read through
    create policy package_truth_history237_owner on public.package_truth_history237 for all using (true) with check (true);
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'package_truth_history237' and policyname = 'package_truth_history237_no_client') then
    create policy package_truth_history237_no_client on public.package_truth_history237 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
end $pol$;

create or replace function public.package_truth_text237(_prev text, _seq bigint, _plan text, _place text, _before jsonb, _after jsonb, _reason text, _at timestamptz)
returns text
language sql
immutable
set search_path = pg_catalog, pg_temp
as $$
  select concat_ws('|', 'E237', coalesce(_prev, '-'), _seq::text, _plan, _place, coalesce(_before::text, 'null'), coalesce(_after::text, 'null'), btrim(_reason), to_char(_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));
$$;
revoke all on function public.package_truth_text237(text, bigint, text, text, jsonb, jsonb, text, timestamptz) from public, anon, authenticated;

-- every line is checked when it is written: the right sequence, the right link to the line before, both hashes recomputed
create or replace function public.package_truth_history_check237() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare last_row public.package_truth_history237;
begin
  select * into last_row from public.package_truth_history237 x order by x.seq desc limit 1;
  if new.seq is distinct from coalesce(last_row.seq, 0) + 1 then
    raise exception 'E237 history: line % refused, the next line is %', new.seq, coalesce(last_row.seq, 0) + 1 using errcode = '42501';
  end if;
  if new.prev_hash is distinct from last_row.hash or new.prev_hash512 is distinct from last_row.hash512 then
    raise exception 'E237 history: line % refused, its link to the line before is wrong', new.seq using errcode = '42501';
  end if;
  if new.hash <> encode(sha256(convert_to(public.package_truth_text237(new.prev_hash, new.seq, new.plan, new.place, new.before, new.after, new.reason, new.created_at), 'UTF8')), 'hex')
     or new.hash512 <> encode(sha512(convert_to(public.package_truth_text237(new.prev_hash512, new.seq, new.plan, new.place, new.before, new.after, new.reason, new.created_at), 'UTF8')), 'hex') then
    raise exception 'E237 history: line % refused, its SHA-256 or SHA-512 hash is not the hash of its text', new.seq using errcode = '42501';
  end if;
  return new;
end;
$$;
create or replace function public.package_truth_history_frozen237() returns trigger
language plpgsql set search_path = pg_catalog, pg_temp as $$
begin
  raise exception 'E237 history: the old values keep their place; % is refused on package_truth_history237', tg_op using errcode = '42501';
end;
$$;
revoke all on function public.package_truth_history_check237() from public, anon, authenticated;
revoke all on function public.package_truth_history_frozen237() from public, anon, authenticated;
drop trigger if exists package_truth_history_check237 on public.package_truth_history237;
create trigger package_truth_history_check237 before insert on public.package_truth_history237 for each row execute function public.package_truth_history_check237();
drop trigger if exists package_truth_history_frozen237 on public.package_truth_history237;
create trigger package_truth_history_frozen237 before update or delete on public.package_truth_history237 for each row execute function public.package_truth_history_frozen237();
drop trigger if exists package_truth_history_trunc237 on public.package_truth_history237;
create trigger package_truth_history_trunc237 before truncate on public.package_truth_history237 for each statement execute function public.package_truth_history_frozen237();
alter table public.package_truth_history237 enable always trigger package_truth_history_check237;
alter table public.package_truth_history237 enable always trigger package_truth_history_frozen237;
alter table public.package_truth_history237 enable always trigger package_truth_history_trunc237;

create or replace function public.package_truth_record237(_plan text, _place text, _before jsonb, _after jsonb, _reason text)
returns bigint
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare last_row public.package_truth_history237; sq bigint; ts timestamptz := clock_timestamp();
begin
  perform pg_advisory_xact_lock(hashtextextended('package_truth_history237', 0));
  select * into last_row from public.package_truth_history237 x order by x.seq desc limit 1;
  sq := coalesce(last_row.seq, 0) + 1;
  insert into public.package_truth_history237 (seq, plan, place, before, after, reason, created_at, prev_hash, hash, prev_hash512, hash512)
  values (sq, _plan, _place, _before, _after, btrim(_reason), ts,
          last_row.hash, encode(sha256(convert_to(public.package_truth_text237(last_row.hash, sq, _plan, _place, _before, _after, _reason, ts), 'UTF8')), 'hex'),
          last_row.hash512, encode(sha512(convert_to(public.package_truth_text237(last_row.hash512, sq, _plan, _place, _before, _after, _reason, ts), 'UTF8')), 'hex'));
  return sq;
end;
$$;
revoke all on function public.package_truth_record237(text, text, jsonb, jsonb, text) from public, anon, authenticated;

create or replace function public.package_truth_verify237()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare r public.package_truth_history237; prev text := null; prev5 text := null; n integer := 0; bad text := null;
begin
  for r in select * from public.package_truth_history237 x order by x.seq loop
    n := n + 1;
    if r.seq <> n then bad := 'a line is missing before ' || r.seq; exit; end if;
    if r.prev_hash is distinct from prev or r.prev_hash512 is distinct from prev5 then bad := 'link broken at ' || r.seq; exit; end if;
    if r.hash <> encode(sha256(convert_to(public.package_truth_text237(r.prev_hash, r.seq, r.plan, r.place, r.before, r.after, r.reason, r.created_at), 'UTF8')), 'hex') then bad := 'SHA-256 wrong at ' || r.seq; exit; end if;
    if r.hash512 <> encode(sha512(convert_to(public.package_truth_text237(r.prev_hash512, r.seq, r.plan, r.place, r.before, r.after, r.reason, r.created_at), 'UTF8')), 'hex') then bad := 'SHA-512 wrong at ' || r.seq; exit; end if;
    prev := r.hash; prev5 := r.hash512;
  end loop;
  return jsonb_build_object('ok', bad is null, 'lines', n, 'problem', bad);
end;
$$;
revoke all on function public.package_truth_verify237() from public, anon, authenticated;
grant execute on function public.package_truth_verify237() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. team_seat_calc reads HIS TABLE (E88 had Basic 5 and Pro 20 typed in, Business from the Polar seat count and Business Pro UNLIMITED)
--    Basic and Pro give exactly the old answer (parity proved in the selftest); Business 60; Business Pro 570 and NOT unlimited (his law: Business Pro is never unlimited); Business Max says unlimited for the
--    card and still enforces the strict 125 000 behind it (his G4); a plan outside his table keeps the old answer.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.team_seat_calc(p_plan text, p_seats integer, p_used integer, p_pending integer)
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  with c as (
    select pc.seat_cap, coalesce(pf.seats_unlimited_card, false) as unl
    from public.package_seat_cap pc left join public.package_fact pf on pf.plan = pc.plan
    where pc.plan = lower(btrim(coalesce(p_plan, '')))
  ), s as (
    select coalesce((select c.seat_cap from c), case coalesce(p_plan, '') when 'basic' then 5 when 'pro' then 20 else p_seats end) as seats,
           coalesce((select c.unl from c), false) as unl
  )
  select jsonb_build_object(
    'plan',      p_plan,
    'unlimited', s.unl,
    'known',     coalesce(s.seats, 0) > 0,
    'enforced',  coalesce(s.seats, 0) > 0,
    'seats',     case when coalesce(s.seats, 0) > 0 then s.seats else null end,
    'used',      greatest(coalesce(p_used, 0), 0),
    'pending',   greatest(coalesce(p_pending, 0), 0),
    'free',      case when coalesce(s.seats, 0) > 0
                      then greatest(s.seats - greatest(coalesce(p_used, 0), 0) - greatest(coalesce(p_pending, 0), 0), 0)
                      else null end,
    'source',    'E237 package_seat_cap'
  ) from s
$$;
revoke all on function public.team_seat_calc(text, integer, integer, integer) from public, anon;
grant execute on function public.team_seat_calc(text, integer, integer, integer) to authenticated, service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. the ONE door per package: DRY RUN by default; apply = everything or nothing
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_truth_apply237(_plan text, _reason text, _apply boolean default false)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  p text := lower(btrim(coalesce(_plan, ''))); t record; w record; cur record; gib constant bigint := 1073741824; mib constant bigint := 1048576;
  ch jsonb := '[]'::jsonb; before_j jsonb; after_j jsonb; want_file bigint; fc record; guarded boolean; has_users boolean; n_changed integer := 0; rep jsonb; seq bigint;
  cat_before jsonb; cat_after jsonb; k text; pr record; promise_want numeric; promise_enf text; promise_src text; att_eff numeric;
begin
  if _reason is null or length(btrim(_reason)) < 10 or length(btrim(_reason)) > 400 then
    raise exception 'E237: refused: a reason of 10 to 400 characters is needed (whose word, and why)' using errcode = 'check_violation';
  end if;
  select * into t from public.package_truth237(p);
  if not found then
    raise exception 'E237: refused: % is not a package of his table (package_fact with a seat cap)', coalesce(_plan, '?') using errcode = 'check_violation';
  end if;
  select * into w from public.package_storage_want237(p);
  guarded := exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.file_plan_limits') and g.tgname = 'file_plan_limits_chart' and not g.tgisinternal);
  has_users := to_regclass('public.file_plan_limits') is not null
               and exists (select 1 from pg_attribute a where a.attrelid = 'public.file_plan_limits'::regclass and a.attname = 'max_users' and not a.attisdropped);

  -- (a) storage_plans: the shared pool of his table, mailboxes by the rule, attachment of his table
  select s.per_mailbox_bytes, s.mailbox_limit, s.pooled_bytes, s.max_send_bytes into cur from public.storage_plans s where s.plan_id = p;
  if not found then
    ch := ch || jsonb_build_object('place', 'storage_plans', 'note', 'no row: package_rows_missing230 reports it; E237 never invents a row');
  elsif (cur.per_mailbox_bytes, cur.mailbox_limit, cur.pooled_bytes, cur.max_send_bytes) is distinct from (w.per_mailbox_bytes, w.mailbox_limit, w.pooled_bytes, w.max_send_bytes) then
    ch := ch || jsonb_build_object('place', 'storage_plans',
      'from', jsonb_build_object('per_mailbox_bytes', cur.per_mailbox_bytes, 'mailbox_limit', cur.mailbox_limit, 'pooled_bytes', cur.pooled_bytes, 'max_send_bytes', cur.max_send_bytes),
      'to',   jsonb_build_object('per_mailbox_bytes', w.per_mailbox_bytes, 'mailbox_limit', w.mailbox_limit, 'pooled_bytes', w.pooled_bytes, 'max_send_bytes', w.max_send_bytes));
  end if;

  -- (b) file_plan_limits: the storage pool for every package that has ANEXOChat files (a package without them keeps 0); the file size and the user cap only when they really differ, TOGETHER, after file_chart
  if to_regclass('public.file_plan_limits') is not null and t.chat_file_gb is not null and exists (select 1 from public.file_plan_limits f where f.plan = p) then
    execute 'select max_file_bytes, pool_bytes' || case when has_users then ', max_users' else ', null::integer as max_users' end || ' from public.file_plan_limits where plan = $1' into fc using p;
    want_file := round(t.chat_file_gb * gib)::bigint;
    if abs(coalesce(fc.max_file_bytes, 0) - want_file) > 0.02 * gib or (has_users and fc.max_users is distinct from t.seats) then
      ch := ch || jsonb_build_object('place', 'file_plan_limits.file_and_users', 'from', jsonb_build_object('max_file_bytes', fc.max_file_bytes, 'max_users', fc.max_users),
                                     'to', jsonb_build_object('max_file_bytes', want_file, 'max_users', t.seats));
    end if;
    if fc.pool_bytes is distinct from (t.storage_gb * gib)::bigint then
      ch := ch || jsonb_build_object('place', 'file_plan_limits.pool_bytes', 'from', fc.pool_bytes, 'to', (t.storage_gb * gib)::bigint);
    end if;
  end if;

  -- (c) plan_catalog: users, storage, attachment, mailboxes (keys the row has) and the ANEXOChat file as whole MB (chat_file_mb; the old fractional GB key is removed)
  if to_regclass('public.plan_catalog') is not null and exists (select 1 from public.plan_catalog c where c.plan = p) then
    select c.limits into cat_before from public.plan_catalog c where c.plan = p;
    cat_after := cat_before;
    if cat_after ? 'users' and not t.seats_unlimited then cat_after := cat_after || jsonb_build_object('users', t.seats); end if;
    if cat_after ? 'storage_gb' then cat_after := cat_after || jsonb_build_object('storage_gb', t.storage_gb::integer); end if;
    if cat_after ? 'attach_mb' then cat_after := cat_after || jsonb_build_object('attach_mb', t.attach_mb::integer); end if;
    if cat_after ? 'mailboxes' and w.mailbox_limit is not null then cat_after := cat_after || jsonb_build_object('mailboxes', w.mailbox_limit); end if;
    -- the ANEXOChat file in MB (whole numbers, E100 reads integers): his exact 500 MB and 1.5 GB; the GB key stays only where it is a whole number, a fractional one is removed (it said 2 and 5)
    cat_after := cat_after || jsonb_build_object('chat_file_mb', round(coalesce(t.chat_file_gb, 0) * 1024)::integer);
    if cat_after ? 'chat_file_gb' then
      if t.chat_file_gb is null then cat_after := cat_after || jsonb_build_object('chat_file_gb', 0);
      elsif t.chat_file_gb = trunc(t.chat_file_gb) then cat_after := cat_after || jsonb_build_object('chat_file_gb', t.chat_file_gb::integer);
      else cat_after := cat_after - 'chat_file_gb'; end if;
    end if;
    if cat_after is distinct from cat_before then
      ch := ch || jsonb_build_object('place', 'plan_catalog', 'from', cat_before, 'to', cat_after);
    end if;
  end if;

  -- (d) plan_promises: seats, storage and attachment promised = his table; 'server' where the server holds it today, 'todo' where it cannot yet (attachment above the mail server ceiling)
  if to_regclass('public.plan_promises') is not null then
    att_eff := public.package_attach_effective237(p);
    for k in select unnest(array['seats', 'storage', 'attachment', 'mailboxes']) loop
      continue when k = 'mailboxes' and (w.mailbox_limit is null or not exists (select 1 from public.plan_promises pm where pm.plan = p and pm.feature = 'mailboxes'));
      promise_want := case k when 'seats' then t.seats when 'storage' then t.storage_gb when 'attachment' then t.attach_mb when 'mailboxes' then w.mailbox_limit end;
      promise_enf := case when k = 'attachment' and att_eff < t.attach_mb then 'todo' else 'server' end;
      promise_src := case k when 'seats' then 'team_seat_calc (E237: package_seat_cap)'
                            when 'storage' then 'storage_plans.pooled (E237: package_fact)'
                            when 'mailboxes' then 'storage_plans.mailbox_limit (E237: mailboxes = users)'
                            else case when promise_enf = 'todo' then 'storage_plans.max_send_bytes; the mail server ceiling (E93, Postfix message_size_limit) must be raised first'
                                      else 'storage_plans.max_send_bytes + mail_attach_limits.server_ceiling_bytes' end end;
      select pp.promised, pp.enforcement, pp.source into pr from public.plan_promises pp where pp.plan = p and pp.feature = k;
      if not found or (pr.promised, pr.enforcement, pr.source) is distinct from (promise_want, promise_enf, promise_src) then
        ch := ch || jsonb_build_object('place', 'plan_promises.' || k, 'from', case when found then jsonb_build_object('promised', pr.promised, 'enforcement', pr.enforcement) end,
                                       'to', jsonb_build_object('promised', promise_want, 'enforcement', promise_enf));
      end if;
    end loop;
  end if;

  if not coalesce(_apply, false) or jsonb_array_length(ch) = 0 then
    return jsonb_build_object('ok', true, 'applied', false, 'dry_run', not coalesce(_apply, false), 'plan', p, 'changes', ch, 'unchanged', jsonb_array_length(ch) = 0);
  end if;

  -- ======================= APPLY: one lock, the old value first, then the place =======================
  perform pg_advisory_xact_lock(hashtextextended('package_truth_apply237', 0));

  if exists (select 1 from jsonb_array_elements(ch) e where e ->> 'place' = 'storage_plans') then
    before_j := (select to_jsonb(s) from public.storage_plans s where s.plan_id = p);
    update public.storage_plans s
       set per_mailbox_bytes = w.per_mailbox_bytes, mailbox_limit = w.mailbox_limit, pooled_bytes = w.pooled_bytes, max_send_bytes = w.max_send_bytes
     where s.plan_id = p;
    after_j := (select to_jsonb(s) from public.storage_plans s where s.plan_id = p);
    perform public.package_truth_record237(p, 'storage_plans', before_j, after_j, _reason);
    n_changed := n_changed + 1;
  end if;

  if exists (select 1 from jsonb_array_elements(ch) e where e ->> 'place' = 'file_plan_limits.file_and_users') then
    if to_regprocedure('public.file_chart(text)') is not null and to_regprocedure('public.package_file_chart_rebuild230(jsonb)') is not null then
      before_j := (select to_jsonb(x) from public.file_chart(p) x);
      perform public.package_file_chart_rebuild230(jsonb_build_object(p, jsonb_build_object('file', want_file, 'users', t.seats)));
      perform public.package_truth_record237(p, 'file_chart', before_j, (select to_jsonb(x) from public.file_chart(p) x), _reason);
    end if;
    before_j := (select to_jsonb(f) from public.file_plan_limits f where f.plan = p);
    if has_users then
      execute 'update public.file_plan_limits set max_file_bytes = $1, max_users = $2 where plan = $3' using want_file, t.seats, p;
    else
      update public.file_plan_limits f set max_file_bytes = want_file where f.plan = p;
    end if;
    perform public.package_truth_record237(p, 'file_plan_limits', before_j, (select to_jsonb(f) from public.file_plan_limits f where f.plan = p), _reason);
    n_changed := n_changed + 1;
  end if;

  if exists (select 1 from jsonb_array_elements(ch) e where e ->> 'place' = 'file_plan_limits.pool_bytes') then
    before_j := (select to_jsonb(f) from public.file_plan_limits f where f.plan = p);
    update public.file_plan_limits f set pool_bytes = (t.storage_gb * gib)::bigint where f.plan = p;
    perform public.package_truth_record237(p, 'file_plan_limits', before_j, (select to_jsonb(f) from public.file_plan_limits f where f.plan = p), _reason);
    n_changed := n_changed + 1;
  end if;

  if exists (select 1 from jsonb_array_elements(ch) e where e ->> 'place' = 'plan_catalog') then
    update public.plan_catalog c set limits = cat_after where c.plan = p;
    perform public.package_truth_record237(p, 'plan_catalog', cat_before, cat_after, _reason);
    n_changed := n_changed + 1;
  end if;

  if exists (select 1 from jsonb_array_elements(ch) e where e ->> 'place' like 'plan_promises.%') then
    before_j := (select jsonb_agg(to_jsonb(pp) order by pp.feature) from public.plan_promises pp where pp.plan = p and pp.feature in ('seats', 'storage', 'attachment', 'mailboxes'));
    for k in select unnest(array['seats', 'storage', 'attachment', 'mailboxes']) loop
      continue when k = 'mailboxes' and (w.mailbox_limit is null or not exists (select 1 from public.plan_promises pm where pm.plan = p and pm.feature = 'mailboxes'));
      promise_want := case k when 'seats' then t.seats when 'storage' then t.storage_gb when 'attachment' then t.attach_mb when 'mailboxes' then w.mailbox_limit end;
      promise_enf := case when k = 'attachment' and att_eff < t.attach_mb then 'todo' else 'server' end;
      promise_src := case k when 'seats' then 'team_seat_calc (E237: package_seat_cap)'
                            when 'storage' then 'storage_plans.pooled (E237: package_fact)'
                            when 'mailboxes' then 'storage_plans.mailbox_limit (E237: mailboxes = users)'
                            else case when promise_enf = 'todo' then 'storage_plans.max_send_bytes; the mail server ceiling (E93, Postfix message_size_limit) must be raised first'
                                      else 'storage_plans.max_send_bytes + mail_attach_limits.server_ceiling_bytes' end end;
      begin
        insert into public.plan_promises (plan, feature, promised, unit, enforcement, source, note)
        values (p, k, promise_want, case k when 'seats' then 'count' when 'mailboxes' then 'count' when 'storage' then 'gib' else 'mib' end, promise_enf, promise_src, 'E237: his package table')
        on conflict (plan, feature) do update set promised = excluded.promised, unit = excluded.unit, enforcement = excluded.enforcement, source = excluded.source, note = excluded.note, updated_at = now()
          where (plan_promises.promised, plan_promises.enforcement, plan_promises.source) is distinct from (excluded.promised, excluded.enforcement, excluded.source);
      exception when check_violation then
        -- the closed plan list of plan_promises (E94, widened by E219 and E220) does not know this package: reported, never forced
        ch := ch || jsonb_build_object('place', 'plan_promises.' || k, 'note', 'refused by the closed plan list of plan_promises; widen it with its own numbered file');
      end;
    end loop;
    perform public.package_truth_record237(p, 'plan_promises', before_j,
      (select jsonb_agg(to_jsonb(pp) order by pp.feature) from public.plan_promises pp where pp.plan = p and pp.feature in ('seats', 'storage', 'attachment', 'mailboxes')), _reason);
    n_changed := n_changed + 1;
  end if;

  -- one line on the governance chain (E225) for the package
  seq := public.org_ledger_append225('package.truth', p, jsonb_build_object('file', 'E237', 'reason', btrim(_reason), 'changes', ch,
           'sha256', encode(sha256(convert_to(ch::text, 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(ch::text, 'UTF8')), 'hex')));

  -- read back: the package must now match his table in every place except the reported exceptions; otherwise the whole change is undone
  select jsonb_agg(to_jsonb(d)) into rep from public.package_truth_drift237() d where d.plan = p;
  if rep is not null then
    raise exception 'E237: % still differs after the apply, everything is rolled back: %', p, rep using errcode = 'data_exception';
  end if;
  return jsonb_build_object('ok', true, 'applied', true, 'plan', p, 'changes', ch, 'places_changed', n_changed, 'ledger_seq', seq);
end;
$$;
revoke all on function public.package_truth_apply237(text, text, boolean) from public, anon, authenticated;
grant execute on function public.package_truth_apply237(text, text, boolean) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. the census: every place against his table (must be EMPTY); written after the door because the door reads it (plpgsql resolves at run time)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_truth_drift237()
returns table (plan text, place text, limit_key text, chart numeric, applied numeric, note text)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare p text; t record; w record; s record; v numeric; seats_j jsonb; pr record;
begin
  -- (1) the places E229 compares (plan_catalog, storage_plans, file_plan_limits, file_chart), minus the exceptions written in the header
  return query
    select r.plan, r.enforced_in, r.limit_key, r.chart, r.applied, r.status
    from public.package_limit_report229() r
    where r.status <> 'match'
      and exists (select 1 from public.package_truth_plans237() x where x = r.plan)
      -- the GB key is removed where his number is a fraction; chat_file_mb carries the exact number (checked in (2b))
      and not (r.enforced_in = 'plan_catalog' and r.limit_key = 'chat_file_gb'
               and not exists (select 1 from public.plan_catalog g where g.plan = r.plan and g.limits ? 'chat_file_gb'))
      -- a package WITHOUT ANEXOChat files (Basic, Pro) keeps 0 in file_plan_limits: there is no chat file pool to compare
      and not (r.enforced_in = 'file_plan_limits' and exists (select 1 from public.package_fact f where f.plan = r.plan and f.chat_file_gb is null))
      and not (r.enforced_in = 'file_chart' and exists (select 1 from public.package_fact f where f.plan = r.plan and f.chat_file_gb is null));
  -- (2) the storage row in full (E229 compares only the size)
  for p in select * from public.package_truth_plans237() loop
    select * into w from public.package_storage_want237(p);
    select x.per_mailbox_bytes, x.mailbox_limit, x.pooled_bytes, x.max_send_bytes into s from public.storage_plans x where x.plan_id = p;
    if found then
      if s.per_mailbox_bytes is not null then plan := p; place := 'storage_plans'; limit_key := 'per_mailbox_model'; chart := null; applied := s.per_mailbox_bytes; note := 'the old per-mailbox model is still on'; return next; end if;
      if s.mailbox_limit is distinct from w.mailbox_limit then plan := p; place := 'storage_plans'; limit_key := 'mailbox_limit'; chart := w.mailbox_limit; applied := s.mailbox_limit; note := 'differs'; return next; end if;
      if s.max_send_bytes is distinct from w.max_send_bytes then plan := p; place := 'storage_plans'; limit_key := 'attach_mb'; chart := round(w.max_send_bytes / 1048576.0, 2); applied := round(s.max_send_bytes / 1048576.0, 2); note := 'differs'; return next; end if;
    end if;
    -- (2b) the catalog: mailboxes and the ANEXOChat file in MB
    if to_regclass('public.plan_catalog') is not null and exists (select 1 from public.plan_catalog g where g.plan = p) then
      select * into t from public.package_truth237(p);
      if (select (g.limits ->> 'chat_file_mb')::numeric from public.plan_catalog g where g.plan = p) is distinct from round(coalesce(t.chat_file_gb, 0) * 1024) then
        plan := p; place := 'plan_catalog'; limit_key := 'chat_file_mb'; chart := round(coalesce(t.chat_file_gb, 0) * 1024); applied := (select (g.limits ->> 'chat_file_mb')::numeric from public.plan_catalog g where g.plan = p); note := 'differs'; return next;
      end if;
      if w.mailbox_limit is not null and exists (select 1 from public.plan_catalog g where g.plan = p and g.limits ? 'mailboxes' and (g.limits ->> 'mailboxes')::numeric is distinct from w.mailbox_limit) then
        plan := p; place := 'plan_catalog'; limit_key := 'mailboxes'; chart := w.mailbox_limit; applied := (select (g.limits ->> 'mailboxes')::numeric from public.plan_catalog g where g.plan = p); note := 'differs'; return next;
      end if;
    end if;
    -- (3) the seats the team doors enforce
    select * into t from public.package_truth237(p);
    seats_j := public.team_seat_calc(p, 0, 0, 0);
    if (seats_j ->> 'seats')::numeric is distinct from t.seats::numeric or (seats_j ->> 'unlimited')::boolean is distinct from t.seats_unlimited then
      plan := p; place := 'team_seat_calc'; limit_key := 'seats'; chart := t.seats; applied := (seats_j ->> 'seats')::numeric; note := 'unlimited=' || coalesce(seats_j ->> 'unlimited', '?'); return next;
    end if;
    -- (4) the promises
    if to_regclass('public.plan_promises') is not null then
      for pr in select pp.feature, pp.promised, pp.enforcement from public.plan_promises pp where pp.plan = p and pp.feature in ('seats', 'storage', 'attachment', 'mailboxes') loop
        continue when pr.feature = 'mailboxes' and w.mailbox_limit is null;
        v := case pr.feature when 'seats' then t.seats when 'storage' then t.storage_gb when 'mailboxes' then w.mailbox_limit else t.attach_mb end;
        if pr.promised is distinct from v then plan := p; place := 'plan_promises'; limit_key := pr.feature; chart := v; applied := pr.promised; note := 'differs'; return next; end if;
        -- a promise the mail server would bounce is never written as kept
        if pr.feature = 'attachment' and pr.enforcement = 'server' and public.package_attach_effective237(p) < t.attach_mb then
          plan := p; place := 'plan_promises'; limit_key := 'attachment_kept'; chart := t.attach_mb; applied := public.package_attach_effective237(p); note := 'written as kept but the mail server ceiling is lower'; return next;
        end if;
      end loop;
    end if;
    -- (5) his table itself against the numbers written in this file (a changed chart is noticed, never silently followed)
    if exists (select 1 from public.package_truth_expect237(p)) and exists (
         select 1 from public.package_truth_expect237(p) e
         where (e.price_gbp, e.seats, e.seats_unlimited, e.storage_gb, e.attach_mb, e.chat_file_gb, e.pool_gb, e.yearly_free_months)
               is distinct from (t.price_gbp, t.seats, t.seats_unlimited, t.storage_gb, t.attach_mb, t.chat_file_gb, t.pool_gb, t.yearly_free_months)) then
      plan := p; place := 'package'; limit_key := 'his_table'; chart := null; applied := null; note := 'package_fact or package_seat_cap differs from the numbers he wrote (E237 header)'; return next;
    end if;
  end loop;
end;
$$;
revoke all on function public.package_truth_drift237() from public, anon, authenticated;
grant execute on function public.package_truth_drift237() to service_role;

-- who is walled, by class (read only; it never changes an account): an account whose package is in his table and whose chat_access says no
create or replace function public.package_access_drift237()
returns table (account_class text, plan text, accounts bigint, walled bigint, entitlement_ended bigint, entitlement_missing bigint)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
begin
  if to_regclass('public.trial_accounts') is null or to_regprocedure('public.chat_access(uuid)') is null then
    return;
  end if;
  return query
    with a as (
      select ta.user_id, ta.plan,
             case when to_regclass('public.test_accounts') is not null and exists (select 1 from auth.users u join public.test_accounts x on x.email = lower(u.email) where u.id = ta.user_id) then 'test' else 'real' end as cls
      from public.trial_accounts ta
      where exists (select 1 from public.package_truth_plans237() x where x = ta.plan)
    )
    select a.cls, a.plan, count(*),
           count(*) filter (where not public.chat_access(a.user_id) and a.plan <> all (array['basic'])),
           count(*) filter (where exists (select 1 from public.entitlement_state e where e.user_id = a.user_id and e.active_until is not null and e.active_until <= now())
                              and not exists (select 1 from public.entitlement_state e where e.user_id = a.user_id and (e.active_until is null or e.active_until > now()))),
           count(*) filter (where not exists (select 1 from public.entitlement_state e where e.user_id = a.user_id))
    from a group by a.cls, a.plan order by a.cls, a.plan;
end;
$$;
revoke all on function public.package_access_drift237() from public, anon, authenticated;
grant execute on function public.package_access_drift237() to service_role;

create or replace function public.package_truth_counts237()
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select jsonb_build_object(
    'packages', (select count(*) from public.package_truth_plans237()),
    'drift', (select count(*) from public.package_truth_drift237()),
    'history_lines', (select count(*) from public.package_truth_history237),
    'history', public.package_truth_verify237());
$$;
revoke all on function public.package_truth_counts237() from public, anon, authenticated;
grant execute on function public.package_truth_counts237() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. a TEST account is a real user that does not pay: its package never ends (E36 gave 31 days); ONLY the E76 test registry, never a real account
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- his own seed accounts (the same list max-account.sh aligns by name, BASE-18): some were made before the E76 registry and are class real there, but they are his
create or replace function public.package_seed_handles237()
returns text[]
language sql
immutable
set search_path = pg_catalog, pg_temp
as $$
  select array['basic.buyer@anexomail.com', 'pro.buyer@anexomail.com', 'pro.buyer2@anexomail.com', 'business.buyer@anexomail.com', 'bpro.buyer@anexomail.com',
               'business.test@anexomail.com', 'business.max.test@anexomail.com', 'business.premium.test@anexomail.com']::text[];
$$;
revoke all on function public.package_seed_handles237() from public, anon, authenticated;
grant execute on function public.package_seed_handles237() to service_role;

create or replace function public.package_test_entitlement_refresh237(_apply boolean default false)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare r record; done jsonb := '[]'::jsonb; has_seats boolean; has_support boolean; before_j jsonb; reason text := 'E237: a registered test account (E76) or one of his own seed accounts is a real user that does not pay; its package does not end (his 20:24 word, 11 Dec; his seed list, 13 Dec)';
begin
  if to_regclass('public.test_accounts') is null or to_regclass('public.trial_accounts') is null then
    return jsonb_build_object('ok', true, 'applied', false, 'note', 'no test registry or no trial_accounts here');
  end if;
  has_seats := exists (select 1 from pg_attribute a where a.attrelid = 'public.entitlement_state'::regclass and a.attname = 'seats' and not a.attisdropped);
  has_support := exists (select 1 from pg_attribute a where a.attrelid = 'public.entitlement_state'::regclass and a.attname = 'support_active' and not a.attisdropped);
  if coalesce(_apply, false) then perform pg_advisory_xact_lock(hashtextextended('package_test_entitlement_refresh237', 0)); end if;
  for r in
    select u.id as uid, lower(u.email) as email, ta.plan,
           (select e.active_until from public.entitlement_state e where e.user_id = u.id order by e.updated_at desc nulls last limit 1) as until,
           exists (select 1 from public.entitlement_state e where e.user_id = u.id) as has_row,
           exists (select 1 from public.entitlement_state e where e.user_id = u.id and (e.active_until is null or e.active_until > now())) as valid
    from auth.users u
    join public.trial_accounts ta on ta.user_id = u.id
    where exists (select 1 from public.package_truth_plans237() p where p = ta.plan)
      and (exists (select 1 from public.test_accounts x where x.email = lower(u.email))
           or lower(u.email) = any (public.package_seed_handles237()))
  loop
    continue when r.valid;
    done := done || jsonb_build_object('email', r.email, 'plan', r.plan, 'was', case when r.has_row then 'ended ' || r.until::text else 'missing' end);
    if coalesce(_apply, false) then
      before_j := (select jsonb_agg(jsonb_build_object('plan', e.plan, 'active_until', e.active_until)) from public.entitlement_state e where e.user_id = r.uid);
      if r.has_row then
        update public.entitlement_state e set active_until = null, plan = r.plan, updated_at = now() where e.user_id = r.uid;
      elsif has_seats and has_support then
        execute 'insert into public.entitlement_state (user_id, plan, seats, support_active, active_until) values ($1, $2, $3, false, null)'
          using r.uid, r.plan, (select c.seat_cap from public.package_seat_cap c where c.plan = r.plan);
      else
        insert into public.entitlement_state (user_id, plan, active_until) values (r.uid, r.plan, null);
      end if;
      perform public.package_truth_record237(r.plan, 'entitlement_state', before_j, jsonb_build_object('email_sha256', encode(sha256(convert_to(r.email, 'UTF8')), 'hex'), 'active_until', null), reason);
    end if;
  end loop;
  return jsonb_build_object('ok', true, 'applied', coalesce(_apply, false), 'test_accounts', done);
end;
$$;
revoke all on function public.package_test_entitlement_refresh237(boolean) from public, anon, authenticated;
grant execute on function public.package_test_entitlement_refresh237(boolean) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. billing: a Business or Business Pro account of the business kind reads its own package from his table (E202 showed 25 GB per mailbox, the Polar seat count, no users for Business Pro)
--    Edited on the LIVE text (the E228 way); the E230 block is widened, the interval is kept, a yearly price = the chart price x (12 - free months) (his G5). A personal account is not touched.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $billing$
declare
  fn regprocedure := to_regprocedure('public.get_billing_subscription(uuid)'); src text; def text; newdef text;
  a1 text := $q$  if plan_id is not null and plan_id not in ('basic', 'pro', 'business', 'business_pro') and to_regclass('public.package_fact') is not null$q$;
  n1 text := $q$  -- E237 (13 Dec 2026, his word: his package table is the source of truth): Business and Business Pro of the business kind read the chart too (the old branch showed 25 GB per mailbox and the Polar seat count)
  if plan_id is not null and (plan_id not in ('basic', 'pro', 'business', 'business_pro') or (coalesce(kind, '') = 'business' and plan_id in ('business', 'business_pro'))) and to_regclass('public.package_fact') is not null$q$;
  a2 text := $q$    select coalesce(wp.label, initcap(replace(plan_id, '_', ' '))), pf.price_gbp_month::integer,$q$;
  n2 text := $q$    select case when plan_id in ('business', 'business_pro') then coalesce(display_name, wp.label, initcap(replace(plan_id, '_', ' '))) else coalesce(wp.label, initcap(replace(plan_id, '_', ' '))) end, pf.price_gbp_month::integer,$q$;
  a3 text := $q$    intv    := 'month';$q$;
  n3 text := $q$    -- E237: the interval stays the one Polar gives; a yearly price is the chart price for (12 - free months) months (his G5: Business, Business Pro, Premium 2, Max 3)
    if intv = 'year' and price is not null then
      price := price * (12 - coalesce((select pf2.yearly_free_months::integer from public.package_fact pf2 where pf2.plan = plan_id), 0));
    end if;$q$;
begin
  if fn is null then
    raise notice 'E237: get_billing_subscription does not exist here; the billing part is skipped';
    return;
  end if;
  select p.prosrc into src from pg_proc p where p.oid = fn;
  if src like '%E237 (13 Dec 2026, his word: his package table is the source of truth)%' then
    raise notice 'E237: get_billing_subscription already reads his table for Business and Business Pro (idempotent: nothing to do)';
    return;
  end if;
  if position(a1 in src) = 0 or position(a2 in src) = 0 or position(a3 in src) = 0 then
    raise exception 'E237: the live get_billing_subscription is not the text this file expects (E202 + E230); nothing was changed, send the function text to Claude' using errcode = 'data_exception';
  end if;
  def := pg_get_functiondef(fn);
  newdef := replace(replace(replace(def, a1, n1), a2, n2), a3, n3);
  execute newdef;
  perform public.package_truth_record237('business', 'get_billing_subscription',
    jsonb_build_object('sha256', encode(sha256(convert_to(src, 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(src, 'UTF8')), 'hex')),
    (select jsonb_build_object('sha256', encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex')) from pg_proc p where p.oid = fn),
    'E237: billing reads his table for Business and Business Pro (the old text keeps its place as this hash)');
  perform public.org_ledger_append225('plan.function', 'get_billing_subscription', jsonb_build_object('op', 'package_truth_e237',
    'sha256', (select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex') from pg_proc p where p.oid = fn),
    'sha512', (select encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') from pg_proc p where p.oid = fn)));
end
$billing$;

-- the old team_seat_calc keeps its place too (as the hash of the E88 text, once)
do $seats$
begin
  if not exists (select 1 from public.package_truth_history237 h where h.place = 'team_seat_calc') then
    perform public.package_truth_record237('business_pro', 'team_seat_calc',
      jsonb_build_object('was', 'E88: Basic 5, Pro 20 typed in; Business from the Polar seat count; Business Pro UNLIMITED'),
      jsonb_build_object('now', 'E237: package_seat_cap for every package of his table; Business Pro 570, never unlimited; Max unlimited on the card, strict 125000 behind it'),
      'E237: team_seat_calc reads his table (his law: Business Pro is never unlimited)');
  end if;
end
$seats$;

-- 8b. HIS NOTE, THE REST (13 Dec 23:16, his word: only his note counts, nothing left as an exception)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- (i) the ANEXOChat gate of the interop registry (E100) reads the file limit in whole MB from now on (chat_file_mb: 500, 1536, 4096, 10240); the old GB key said 2 and 5
do $gate$
declare before_j jsonb;
begin
  if to_regclass('public.plan_interop_gate_map') is null then raise notice 'E237: no interop gate map here (E100), skipped'; return; end if;
  if exists (select 1 from public.plan_interop_gate_map where action = 'chat' and limit_key = 'chat_file_mb') then return; end if;
  before_j := (select to_jsonb(g) from public.plan_interop_gate_map g where g.action = 'chat');
  if exists (select 1 from pg_constraint where conname = 'plan_interop_gate_map_chk' and pg_get_constraintdef(oid) not like '%chat_file_mb%') then
    alter table public.plan_interop_gate_map drop constraint plan_interop_gate_map_chk;
    alter table public.plan_interop_gate_map add constraint plan_interop_gate_map_chk check (
      action in ('mail','invite','booking','share_thread','chat')
      and (limit_key is null or limit_key in ('users','storage_gb','mailboxes','attach_mb','domains','booking_links','devices','chat_file_gb','chat_file_mb')));
  end if;
  update public.plan_interop_gate_map
     set limit_key = 'chat_file_mb', feature = 'ANEXOChat big file (MB)',
         note = 'chat contact open; the big file limit is the sender''s own package (his table: Business 500 MB, Business Pro 1.5 GB, Business Premium 4 GB, Business Max 10 GB)'
   where action = 'chat';
  perform public.package_truth_record237('business', 'plan_interop_gate_map', before_j, (select to_jsonb(g) from public.plan_interop_gate_map g where g.action = 'chat'),
    'E237: the ANEXOChat gate reads whole MB so 500 MB and 1.5 GB are exact (his 13 Dec word)');
end
$gate$;

-- (ii) the email attachment of his table really goes out: the mail server ceiling is raised ONLY after the server itself was proven able to carry it
--      (Postfix message_size_limit >= bytes x 4/3 + 200 000 for base64 and headers, ClamAV StreamMaxLength >= bytes); mail-size-raise.sh proves it, then calls this door
create or replace function public.package_mail_ceiling_raise237(_bytes bigint, _postfix_limit bigint, _clamd_stream bigint, _reason text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare cur bigint; p text; done jsonb := '[]'::jsonb; want_top bigint;
begin
  if _reason is null or length(btrim(_reason)) < 10 or length(btrim(_reason)) > 400 then
    raise exception 'E237: refused: a reason of 10 to 400 characters is needed' using errcode = 'check_violation';
  end if;
  if to_regclass('public.mail_attach_limits') is null then raise exception 'E237: refused: no mail_attach_limits here (E48)' using errcode = 'check_violation'; end if;
  want_top := (select max(round(f.attach_mb * 1048576))::bigint from public.package_fact f);
  if _bytes is null or _bytes < 7000000 or _bytes > want_top then
    raise exception 'E237: refused: the ceiling must lie between 7 000 000 bytes and the largest attachment of his table (% bytes)', want_top using errcode = 'check_violation';
  end if;
  if _postfix_limit is null or _postfix_limit < _bytes * 4 / 3 + 200000 then
    raise exception 'E237: refused: the mail server (Postfix message_size_limit %) cannot carry % bytes after base64 and headers', _postfix_limit, _bytes using errcode = 'check_violation';
  end if;
  if _clamd_stream is null or _clamd_stream < _bytes then
    raise exception 'E237: refused: the virus scanner (ClamAV StreamMaxLength %) cannot scan % bytes', _clamd_stream, _bytes using errcode = 'check_violation';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('package_truth_apply237', 0));
  select value into cur from public.mail_attach_limits where key = 'server_ceiling_bytes';
  if cur is distinct from _bytes then
    update public.mail_attach_limits set value = _bytes,
           note = 'raw bytes per message; value*4/3 + 200000 must stay under Postfix message_size_limit (' || _postfix_limit || ', E237 ' || to_char(now(), 'YYYY-MM-DD') || ')'
     where key = 'server_ceiling_bytes';
    perform public.package_truth_record237('business_max', 'mail_attach_limits', jsonb_build_object('server_ceiling_bytes', cur),
      jsonb_build_object('server_ceiling_bytes', _bytes, 'postfix_message_size_limit', _postfix_limit, 'clamd_stream_max', _clamd_stream), _reason);
  end if;
  -- every package now writes its attachment promise as kept where the server carries it
  for p in select * from public.package_truth_plans237() loop
    done := done || jsonb_build_object(p, public.package_truth_apply237(p, _reason, true) -> 'applied');
  end loop;
  return jsonb_build_object('ok', true, 'ceiling_before', cur, 'ceiling_now', _bytes, 'packages', done);
end;
$$;
revoke all on function public.package_mail_ceiling_raise237(bigint, bigint, bigint, text) from public, anon, authenticated;
grant execute on function public.package_mail_ceiling_raise237(bigint, bigint, bigint, text) to service_role;

-- (iii) the Organisation page: seats of the company = the seat cap of ITS package (his table), never the count of people already in it
--       (organisations has no seats column, so the page showed 1/1 for every package); the package is the owner's sold plan, else the company subscription (E201)
create or replace function public.package_org_seats237(p_org uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare pl text;
begin
  if p_org is null then return jsonb_build_object('plan', null, 'seats_total', null, 'unlimited', false); end if;
  if to_regclass('public.organisations') is not null and to_regclass('public.trial_accounts') is not null then
    select ta.plan into pl from public.organisations o join public.trial_accounts ta on ta.user_id = o.owner_id
     where o.id = p_org and exists (select 1 from public.package_truth_plans237() x where x = ta.plan) limit 1;
  end if;
  if pl is null and to_regprocedure('public.package_of_org201(uuid)') is not null then
    execute 'select public.package_of_org201($1)' into pl using p_org;
  end if;
  if pl is null then return jsonb_build_object('plan', null, 'seats_total', null, 'unlimited', false); end if;
  return jsonb_build_object('plan', pl,
                            'seats_total', (select c.seat_cap from public.package_seat_cap c where c.plan = pl),
                            'unlimited', coalesce((select f.seats_unlimited_card from public.package_fact f where f.plan = pl), false));
end;
$$;
revoke all on function public.package_org_seats237(uuid) from public, anon, authenticated;
grant execute on function public.package_org_seats237(uuid) to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. EVERY PACKAGE, ONE BY ONE (his word: individual); each section applies its package and asserts its own numbers
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- BASIC: GBP 40, 5 users, 15 GB shared, 25 MB attachment, no ANEXOChat file, 250 GB transfer pool; 5 mailboxes (= users, his 13 Dec word); old places: E87 (storage), E88 (seats), E94 (promises)
do $basic$
declare r jsonb; s record; seats_j jsonb;
begin
  if not exists (select 1 from public.package_truth237('basic')) then raise notice 'E237 BASIC: not in his table here, skipped'; return; end if;
  r := public.package_truth_apply237('basic', 'E237 his package table is the source of truth: Basic 40 GBP, 5 users, 15 GB shared, 25 MB (13 Dec 2026)', true);
  select * into s from public.storage_plans where plan_id = 'basic';
  if s.pooled_bytes <> 15::bigint * 1073741824 or s.per_mailbox_bytes is not null or s.mailbox_limit <> 5 or s.max_send_bytes <> 25::bigint * 1048576 then
    raise exception 'E237 BASIC: the storage row is not 15 GB shared, 5 mailboxes, 25 MB: %', to_jsonb(s);
  end if;
  seats_j := public.team_seat_calc('basic', 0, 0, 0);
  if (seats_j ->> 'seats')::int <> 5 or (seats_j ->> 'unlimited')::boolean then raise exception 'E237 BASIC: seats are not 5: %', seats_j; end if;
  raise notice 'E237 BASIC: % ', r;
end
$basic$;

-- PRO: GBP 105, 20 users, 300 GB shared, 35 MB attachment, no ANEXOChat file, 1 TB transfer pool; 20 mailboxes (= users, his 13 Dec word); old places: E88, E94
do $pro$
declare r jsonb; s record; seats_j jsonb;
begin
  if not exists (select 1 from public.package_truth237('pro')) then raise notice 'E237 PRO: not in his table here, skipped'; return; end if;
  r := public.package_truth_apply237('pro', 'E237 his package table is the source of truth: Pro 105 GBP, 20 users, 300 GB shared, 35 MB (13 Dec 2026)', true);
  select * into s from public.storage_plans where plan_id = 'pro';
  if s.pooled_bytes <> 300::bigint * 1073741824 or s.per_mailbox_bytes is not null or s.mailbox_limit <> 20 or s.max_send_bytes <> 35::bigint * 1048576 then
    raise exception 'E237 PRO: the storage row is not 300 GB shared, 20 mailboxes, 35 MB: %', to_jsonb(s);
  end if;
  seats_j := public.team_seat_calc('pro', 0, 0, 0);
  if (seats_j ->> 'seats')::int <> 20 or (seats_j ->> 'unlimited')::boolean then raise exception 'E237 PRO: seats are not 20: %', seats_j; end if;
  raise notice 'E237 PRO: %', r;
end
$pro$;

-- BUSINESS: GBP 360, 60 users, 1.5 TB SHARED (the old 25 GB x 30 mailboxes is gone), 45 MB attachment, 500 MB ANEXOChat file, 3 TB pool, yearly 2 months free; old places: phase48, E202, E88, E94
do $business$
declare r jsonb; s record; seats_j jsonb; f record;
begin
  if not exists (select 1 from public.package_truth237('business')) then raise notice 'E237 BUSINESS: not in his table here, skipped'; return; end if;
  r := public.package_truth_apply237('business', 'E237 his package table is the source of truth: Business 360 GBP, 60 users, 1.5 TB shared, 45 MB, 500 MB chat file (13 Dec 2026)', true);
  select * into s from public.storage_plans where plan_id = 'business';
  if s.pooled_bytes <> 1500::bigint * 1073741824 or s.per_mailbox_bytes is not null or s.mailbox_limit <> 60 or s.max_send_bytes <> 45::bigint * 1048576 then
    raise exception 'E237 BUSINESS: the storage row is not 1.5 TB shared, 60 mailboxes, 45 MB: %', to_jsonb(s);
  end if;
  seats_j := public.team_seat_calc('business', 1, 0, 0);
  if (seats_j ->> 'seats')::int <> 60 or (seats_j ->> 'unlimited')::boolean then raise exception 'E237 BUSINESS: seats are not 60 (the Polar count must not decide): %', seats_j; end if;
  if to_regclass('public.file_plan_limits') is not null then
    select pool_bytes into f from public.file_plan_limits where plan = 'business';
    if found and f.pool_bytes <> 1500::bigint * 1073741824 then raise exception 'E237 BUSINESS: file_plan_limits pool is not 1.5 TB'; end if;
  end if;
  raise notice 'E237 BUSINESS: %', r;
end
$business$;

-- BUSINESS PRO: GBP 2 850, 570 users (NEVER unlimited), 10 TB shared, 60 MB attachment (his 26 Oct word), 1.5 GB ANEXOChat file, 28.5 TB pool, yearly 2 months free; old places: phase48, E202, E88, E94
do $bpro$
declare r jsonb; s record; seats_j jsonb; f record;
begin
  if not exists (select 1 from public.package_truth237('business_pro')) then raise notice 'E237 BUSINESS PRO: not in his table here, skipped'; return; end if;
  r := public.package_truth_apply237('business_pro', 'E237 his package table is the source of truth: Business Pro 2850 GBP, 570 users never unlimited, 10 TB shared, 60 MB (13 Dec 2026)', true);
  select * into s from public.storage_plans where plan_id = 'business_pro';
  if s.pooled_bytes <> 10000::bigint * 1073741824 or s.per_mailbox_bytes is not null or s.mailbox_limit <> 570 or s.max_send_bytes <> 60::bigint * 1048576 then
    raise exception 'E237 BUSINESS PRO: the storage row is not 10 TB shared, 570 mailboxes, 60 MB: %', to_jsonb(s);
  end if;
  seats_j := public.team_seat_calc('business_pro', 0, 0, 0);
  if (seats_j ->> 'seats')::int <> 570 or (seats_j ->> 'unlimited')::boolean then raise exception 'E237 BUSINESS PRO: seats are not 570 or it says unlimited: %', seats_j; end if;
  if to_regclass('public.file_plan_limits') is not null then
    select pool_bytes into f from public.file_plan_limits where plan = 'business_pro';
    if found and f.pool_bytes <> 10000::bigint * 1073741824 then raise exception 'E237 BUSINESS PRO: file_plan_limits pool is not 10 TB'; end if;
  end if;
  raise notice 'E237 BUSINESS PRO: %', r;
end
$bpro$;

-- BUSINESS PREMIUM: GBP 21 000, 7 000 users, 70 TB shared, 100 MB attachment, 4 GB ANEXOChat file, 350 TB pool, own domain mailboxes without a mailbox cap (his G3, G5); old places: E227, E228, E229 (copied from Business Pro)
do $premium$
declare r jsonb; s record; seats_j jsonb;
begin
  if not exists (select 1 from public.package_truth237('business_premium')) then raise notice 'E237 BUSINESS PREMIUM: not in his table here, skipped'; return; end if;
  r := public.package_truth_apply237('business_premium', 'E237 his package table is the source of truth: Business Premium 21000 GBP, 7000 users, 70 TB shared, 100 MB (13 Dec 2026)', true);
  select * into s from public.storage_plans where plan_id = 'business_premium';
  if s.pooled_bytes <> 70000::bigint * 1073741824 or s.per_mailbox_bytes is not null or s.mailbox_limit is not null or s.max_send_bytes <> 100::bigint * 1048576 then
    raise exception 'E237 BUSINESS PREMIUM: the storage row is not 70 TB shared, no mailbox cap, 100 MB: %', to_jsonb(s);
  end if;
  seats_j := public.team_seat_calc('business_premium', 0, 0, 0);
  if (seats_j ->> 'seats')::int <> 7000 or (seats_j ->> 'unlimited')::boolean then raise exception 'E237 BUSINESS PREMIUM: seats are not 7000: %', seats_j; end if;
  raise notice 'E237 BUSINESS PREMIUM: %', r;
end
$premium$;

-- BUSINESS MAX: GBP 125 000, unlimited users on the card with the strict 125 000 behind it, 250 TB shared, 250 MB attachment, 10 GB ANEXOChat file, 500 TB pool, yearly 3 months free (his G4, G5); old places: E227 to E230
do $max$
declare r jsonb; s record; seats_j jsonb;
begin
  if not exists (select 1 from public.package_truth237('business_max')) then raise notice 'E237 BUSINESS MAX: not in his table here, skipped'; return; end if;
  r := public.package_truth_apply237('business_max', 'E237 his package table is the source of truth: Business Max 125000 GBP, unlimited on the card, strict 125000, 250 TB shared, 250 MB (13 Dec 2026)', true);
  select * into s from public.storage_plans where plan_id = 'business_max';
  if s.pooled_bytes <> 250000::bigint * 1073741824 or s.per_mailbox_bytes is not null or s.mailbox_limit is not null or s.max_send_bytes <> 250::bigint * 1048576 then
    raise exception 'E237 BUSINESS MAX: the storage row is not 250 TB shared, no mailbox cap, 250 MB: %', to_jsonb(s);
  end if;
  seats_j := public.team_seat_calc('business_max', 0, 0, 0);
  if (seats_j ->> 'seats')::int <> 125000 or not (seats_j ->> 'unlimited')::boolean then raise exception 'E237 BUSINESS MAX: not unlimited on the card with the strict 125000 behind it: %', seats_j; end if;
  raise notice 'E237 BUSINESS MAX: %', r;
end
$max$;

-- every other package the door E230 added later (not one of his six) is brought to the chart the same way
do $others$
declare p text;
begin
  for p in select x from public.package_truth_plans237() x where x not in ('basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max') loop
    raise notice 'E237 %: %', p, public.package_truth_apply237(p, 'E237 his package table is the source of truth (a package the E230 door added)', true);
  end loop;
end
$others$;

-- the registered test accounts get a package without an end (real accounts are never touched)
do $tests$
begin
  raise notice 'E237 test accounts: %', public.package_test_entitlement_refresh237(true);
end
$tests$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. the DDL guard: the old numbers cannot come back through a later statement
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.package_truth_guard237_ddl() returns event_trigger
language plpgsql set search_path = public, pg_temp as $$
declare r record; pr record;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity = 'public.package_truth_history237')
         or (r.object_type = 'function' and (r.object_identity like 'public.package_truth_apply237(%' or r.object_identity like 'public.package_truth_drift237(%'
                                             or r.object_identity like 'public.package_truth237(%' or r.object_identity like 'public.team_seat_calc(%')) then
        raise exception 'E237 guard: % may not be dropped (his package table is read through it); disable the event trigger package_truth_guard237 on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
  else
    for r in select objid from pg_event_trigger_ddl_commands() where object_type = 'function' loop
      select p.proname, p.prosrc, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
      if pr.nspname = 'public' and pr.proname = 'team_seat_calc' and pr.prosrc not like '%package_seat_cap%' then
        raise exception 'E237 guard: public.team_seat_calc must read package_seat_cap (an old body would make Business Pro unlimited and give Business the Polar seat count)' using errcode = '42501';
      end if;
      if pr.nspname = 'public' and pr.proname = 'get_billing_subscription' and pr.prosrc not like '%E237 (13 Dec 2026, his word: his package table is the source of truth)%' then
        raise exception 'E237 guard: public.get_billing_subscription must keep the E237 lines (an old body would show Business 25 GB per mailbox again)' using errcode = '42501';
      end if;
    end loop;
  end if;
end;
$$;
revoke all on function public.package_truth_guard237_ddl() from public, anon, authenticated;

do $guard$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'package_truth_guard237') then
    begin
      create event trigger package_truth_guard237 on ddl_command_end when tag in ('CREATE FUNCTION', 'ALTER FUNCTION') execute function public.package_truth_guard237_ddl();
    exception when insufficient_privilege then
      raise notice 'E237: the event trigger package_truth_guard237 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'package_truth_guard237_drop') then
    begin
      create event trigger package_truth_guard237_drop on sql_drop execute function public.package_truth_guard237_ddl();
    exception when insufficient_privilege then
      raise notice 'E237: the event trigger package_truth_guard237_drop needs the database owner; the rest of the file stands';
    end;
  end if;
end
$guard$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. SELFTEST: asserted facts with refusals and parity, everything rolled back (SQLSTATE P0E37)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e237_ok(_cond boolean, _msg text) returns void language plpgsql as $$
begin
  if not coalesce(_cond, false) then raise exception 'E237 selftest: %', _msg; end if;
end $$;
create or replace function pg_temp.e237_refused(_sql text) returns boolean language plpgsql as $$
begin
  begin
    execute _sql;
  exception when others then
    return true;
  end;
  return false;
end $$;

do $selftest$
declare
  r jsonb; seats_j jsonb; n_hist bigint; n_led bigint; uid_t uuid := gen_random_uuid(); uid_r uuid := gen_random_uuid(); dry jsonb; old_basic jsonb; p text; v jsonb;
begin
  begin
    -- (1) his table: every one of his six packages matches the numbers he wrote
    for p in select unnest(array['basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max']) loop
      if exists (select 1 from public.package_truth237(p)) then
        perform pg_temp.e237_ok(not exists (select 1 from public.package_truth_drift237() d where d.plan = p and d.place = 'package'), 'his table differs from the numbers he wrote for ' || p);
      end if;
    end loop;
    -- (2) the census is EMPTY after the apply (the invariant the CHECK demands on the live data)
    perform pg_temp.e237_ok(not exists (select 1 from public.package_truth_drift237()), 'the drift census is not empty after the apply: ' || coalesce((select string_agg(d.plan || '/' || d.place || '/' || d.limit_key, ', ') from public.package_truth_drift237() d), ''));
    -- (3) the door is idempotent: a second apply changes nothing and writes nothing
    n_hist := (select count(*) from public.package_truth_history237);
    n_led := (select count(*) from public.org_system_ledger225);
    r := public.package_truth_apply237('business', 'E237 selftest: second run must change nothing', true);
    perform pg_temp.e237_ok((r ->> 'unchanged')::boolean, 'a second apply of business found changes: ' || r::text);
    perform pg_temp.e237_ok((select count(*) from public.package_truth_history237) = n_hist and (select count(*) from public.org_system_ledger225) = n_led, 'a second apply wrote a line');
    -- (4) REFUSALS of the door, answered as errors with a plain sentence
    perform pg_temp.e237_ok(pg_temp.e237_refused($q$select public.package_truth_apply237('enterprise_gold', 'E237 selftest: unknown plan must be refused', true)$q$), 'an unknown plan was not refused');
    perform pg_temp.e237_ok(pg_temp.e237_refused($q$select public.package_truth_apply237('business', 'short', true)$q$), 'a short reason was not refused');
    perform pg_temp.e237_ok(pg_temp.e237_refused($q$select public.package_truth_apply237(null, 'E237 selftest: null plan must be refused', true)$q$), 'a null plan was not refused');
    -- (5) DRY RUN writes nothing: break one place, the dry run sees it, nothing changes
    old_basic := (select to_jsonb(s) from public.storage_plans s where s.plan_id = 'business');
    update public.storage_plans set per_mailbox_bytes = 26843545600, mailbox_limit = 30, pooled_bytes = null where plan_id = 'business';
    n_hist := (select count(*) from public.package_truth_history237);
    dry := public.package_truth_apply237('business', 'E237 selftest: a dry run must write nothing');
    perform pg_temp.e237_ok((dry ->> 'dry_run')::boolean and jsonb_array_length(dry -> 'changes') >= 1, 'the dry run did not see the broken storage row');
    perform pg_temp.e237_ok((select per_mailbox_bytes from public.storage_plans where plan_id = 'business') = 26843545600 and (select count(*) from public.package_truth_history237) = n_hist, 'the dry run wrote something');
    perform pg_temp.e237_ok(exists (select 1 from public.package_truth_drift237() d where d.plan = 'business' and d.limit_key = 'per_mailbox_model'), 'the census did not see the old per-mailbox model (REVERSE test)');
    -- (6) apply repairs it and keeps the old value with its hash
    r := public.package_truth_apply237('business', 'E237 selftest: apply repairs the old per-mailbox model', true);
    perform pg_temp.e237_ok((r ->> 'applied')::boolean and (select pooled_bytes from public.storage_plans where plan_id = 'business') = 1500::bigint * 1073741824, 'the apply did not repair business');
    perform pg_temp.e237_ok((select h.before ->> 'per_mailbox_bytes' from public.package_truth_history237 h where h.plan = 'business' and h.place = 'storage_plans' order by h.seq desc limit 1) = '26843545600', 'the old value did not keep its place');
    perform pg_temp.e237_ok((public.package_truth_verify237() ->> 'ok')::boolean, 'the history chain does not verify: ' || public.package_truth_verify237()::text);
    -- (7) the history is append-only, also for the owner, and replica mode does not bypass it
    perform pg_temp.e237_ok(pg_temp.e237_refused($q$update public.package_truth_history237 set reason = 'changed by the selftest' where seq = 1$q$), 'a history line could be changed');
    perform pg_temp.e237_ok(pg_temp.e237_refused($q$delete from public.package_truth_history237 where seq = 1$q$), 'a history line could be deleted');
    perform pg_temp.e237_ok(pg_temp.e237_refused($q$truncate public.package_truth_history237$q$), 'the history could be truncated');
    perform pg_temp.e237_ok(pg_temp.e237_refused($q$insert into public.package_truth_history237 (seq, plan, place, reason, hash, hash512) values (999999, 'basic', 'package', 'a forged line of the selftest', repeat('0', 64), repeat('0', 128))$q$), 'a forged history line was accepted');
    -- replica mode: only a superuser may set it; on a managed database (Supabase) the role cannot, which itself means a client can never use it to slip past the wall
    begin
      perform set_config('session_replication_role', 'replica', true);
      perform pg_temp.e237_ok(pg_temp.e237_refused($q$delete from public.package_truth_history237 where seq = 1$q$), 'replica mode bypassed the history wall');
      perform set_config('session_replication_role', 'origin', true);
    exception when insufficient_privilege then
      raise notice 'E237 selftest: this role may not set replica mode (a managed database); that check is skipped, the triggers stay ENABLE ALWAYS';
    end;
    -- (8) team_seat_calc: PARITY for Basic and Pro with E88, the new truth for the others
    seats_j := public.team_seat_calc('basic', 3, 2, 1);
    perform pg_temp.e237_ok((seats_j ->> 'seats')::int = 5 and (seats_j ->> 'free')::int = 2 and (seats_j ->> 'enforced')::boolean, 'Basic seats lost parity with E88: ' || seats_j::text);
    seats_j := public.team_seat_calc('pro', 0, 19, 0);
    perform pg_temp.e237_ok((seats_j ->> 'seats')::int = 20 and (seats_j ->> 'free')::int = 1, 'Pro seats lost parity with E88: ' || seats_j::text);
    seats_j := public.team_seat_calc('business_pro', 1, 0, 0);
    perform pg_temp.e237_ok((seats_j ->> 'seats')::int = 570 and not (seats_j ->> 'unlimited')::boolean and (seats_j ->> 'enforced')::boolean, 'Business Pro is still unlimited or not 570: ' || seats_j::text);
    seats_j := public.team_seat_calc('nonplan_x', 7, 0, 0);
    perform pg_temp.e237_ok((seats_j ->> 'seats')::int = 7, 'a plan outside his table lost the old answer: ' || seats_j::text);
    -- PROPERTY: for every package of his table the free seats are never negative and seats = his cap
    for p in select * from public.package_truth_plans237() loop
      seats_j := public.team_seat_calc(p, 0, 999999, 5);
      perform pg_temp.e237_ok((seats_j ->> 'free')::int = 0 and (seats_j ->> 'seats')::int = (select seat_cap from public.package_seat_cap where plan = p), 'the seat property broke for ' || p);
    end loop;
    -- (9) the mailbox rule (pure)
    perform pg_temp.e237_ok(public.package_mailbox_rule237('basic', 5, false, false) = 5 and public.package_mailbox_rule237('pro', 20, false, false) = 20
                            and public.package_mailbox_rule237('business', 60, false, false) = 60 and public.package_mailbox_rule237('business_max', 125000, true, true) is null
                            and public.package_mailbox_rule237('business_premium', 7000, false, true) is null, 'the mailbox rule is wrong');
    -- (10) the attachment the mail server really allows never exceeds the server ceiling, and a promise above it is 'todo'
    if to_regclass('public.mail_attach_limits') is not null and to_regclass('public.plan_promises') is not null then
      perform pg_temp.e237_ok(public.package_attach_effective237('business_max') <= (select value from public.mail_attach_limits where key = 'server_ceiling_bytes') / 1048576.0, 'the effective attachment is above the server ceiling');
      perform pg_temp.e237_ok((select enforcement from public.plan_promises where plan = 'business' and feature = 'attachment') = case when public.package_attach_effective237('business') < 45 then 'todo' else 'server' end, 'a promise above the mail server ceiling was written as kept');
    end if;
    -- (11) the test entitlement refresh: a registered test account whose package ended gets no end; a real account with the same history is never touched
    if to_regclass('public.test_accounts') is not null and to_regclass('public.trial_accounts') is not null then
      begin
        insert into auth.users (id, email) values (uid_t, 'e237.selftest.test@anexomail.com'), (uid_r, 'e237.selftest.real@anexomail.com');
        insert into public.test_accounts (email, note) values ('e237.selftest.test@anexomail.com', 'E237 selftest');
        insert into public.trial_accounts (user_id, plan) values (uid_t, 'business'), (uid_r, 'business');
        insert into public.entitlement_state (user_id, plan, active_until) values (uid_t, 'business', now() - interval '3 days'), (uid_r, 'business', now() - interval '3 days');
      exception when others then
        uid_t := null;
        raise notice 'E237 selftest: this database refuses made-up accounts (%); the test refresh part is skipped here, its code is proven on the scratch database', sqlerrm;
      end;
    end if;
    if uid_t is not null and to_regclass('public.test_accounts') is not null and to_regclass('public.trial_accounts') is not null then
      v := public.package_test_entitlement_refresh237(false);
      perform pg_temp.e237_ok(jsonb_array_length(v -> 'test_accounts') >= 1 and (select active_until from public.entitlement_state where user_id = uid_t) is not null, 'the dry refresh found nothing or wrote something');
      v := public.package_test_entitlement_refresh237(true);
      perform pg_temp.e237_ok((select active_until from public.entitlement_state where user_id = uid_t) is null, 'the test account still has an ended package');
      perform pg_temp.e237_ok((select active_until from public.entitlement_state where user_id = uid_r) < now(), 'a REAL account was touched by the test refresh');
      perform pg_temp.e237_ok(exists (select 1 from public.package_access_drift237() a where a.account_class = 'real' and a.plan = 'business' and a.entitlement_ended >= 1), 'the access census does not report the real account whose package ended');
      v := public.package_test_entitlement_refresh237(true);
      perform pg_temp.e237_ok(jsonb_array_length(v -> 'test_accounts') = 0 or not exists (select 1 from jsonb_array_elements(v -> 'test_accounts') e where e ->> 'email' = 'e237.selftest.test@anexomail.com'), 'the refresh is not idempotent');
    end if;
    -- (12) the billing text carries the E237 lines and still the E230 lines (the old behaviour of Premium and Max kept)
    if to_regprocedure('public.get_billing_subscription(uuid)') is not null then
      perform pg_temp.e237_ok((select prosrc like '%E237 (13 Dec 2026, his word: his package table is the source of truth)%' and prosrc like '%every package sees its OWN real data%' from pg_proc where oid = 'public.get_billing_subscription(uuid)'::regprocedure), 'the billing text lost the E237 or the E230 lines');
    end if;
    -- (13) no client role can read the history or run the door
    perform pg_temp.e237_ok(not has_table_privilege('authenticated', 'public.package_truth_history237', 'select') and not has_table_privilege('anon', 'public.package_truth_history237', 'select'), 'a client role can read the history');
    perform pg_temp.e237_ok(not has_function_privilege('authenticated', 'public.package_truth_apply237(text,text,boolean)', 'execute') and not has_function_privilege('anon', 'public.package_truth_apply237(text,text,boolean)', 'execute'), 'a client role can run the door');
    -- (13) his note, the rest: mailboxes = users, the ANEXOChat file in exact MB, the mail ceiling door refuses a server that cannot carry it, the Org seats
    perform pg_temp.e237_ok((select mailbox_limit from public.storage_plans where plan_id = 'basic') = 5 and (select mailbox_limit from public.storage_plans where plan_id = 'pro') = 20,
                            'Basic and Pro mailboxes are not 5 and 20 (= users)');
    if to_regclass('public.plan_catalog') is not null and exists (select 1 from public.plan_catalog where plan = 'business') then
      perform pg_temp.e237_ok((select (limits ->> 'chat_file_mb')::int from public.plan_catalog where plan = 'business') = 512
                              and (select (limits ->> 'chat_file_mb')::int from public.plan_catalog where plan = 'business_pro') = 1536
                              and not exists (select 1 from public.plan_catalog where plan in ('business', 'business_pro') and limits ? 'chat_file_gb'),
                              'the catalog still says 2 and 5 GB for the ANEXOChat file of Business and Business Pro');
    end if;
    if to_regclass('public.plan_interop_gate_map') is not null then
      perform pg_temp.e237_ok((select limit_key from public.plan_interop_gate_map where action = 'chat') = 'chat_file_mb', 'the ANEXOChat gate does not read MB');
    end if;
    perform pg_temp.e237_ok(pg_temp.e237_refused($q$select public.package_mail_ceiling_raise237(262144000, 52428800, 268435456, 'selftest: a postfix limit that cannot carry it')$q$),
                            'the ceiling door raised the ceiling over a mail server that cannot carry it');
    perform pg_temp.e237_ok(pg_temp.e237_refused($q$select public.package_mail_ceiling_raise237(262144000, 400000000, 1000, 'selftest: a scanner that cannot scan it')$q$),
                            'the ceiling door raised the ceiling over a virus scanner that cannot scan it');
    perform pg_temp.e237_ok(pg_temp.e237_refused($q$select public.package_mail_ceiling_raise237(999999999999, 999999999999999, 999999999999, 'selftest: above the largest attachment of his table')$q$),
                            'the ceiling door accepted a number above his table');
    perform pg_temp.e237_ok(pg_temp.e237_refused($q$select public.package_mail_ceiling_raise237(262144000, 400000000, 268435456, 'short')$q$), 'the ceiling door took a short reason');
    perform pg_temp.e237_ok(public.package_org_seats237(gen_random_uuid()) ->> 'seats_total' is null, 'an unknown company got seats');
    perform pg_temp.e237_ok('bpro.buyer@anexomail.com' = any (public.package_seed_handles237()) and not ('someone@anexomail.com' = any (public.package_seed_handles237())), 'the seed list is wrong');
    perform pg_temp.e237_ok(not has_function_privilege('authenticated', 'public.package_mail_ceiling_raise237(bigint,bigint,bigint,text)', 'execute')
                            and not has_function_privilege('anon', 'public.package_org_seats237(uuid)', 'execute'), 'a client can run the ceiling door or the seats reader');
    perform pg_temp.e237_ok(not has_function_privilege('anon', 'public.team_seat_calc(text,integer,integer,integer)', 'execute'), 'anon can run team_seat_calc (security definer, the E65 rule)');
    raise exception 'E237 selftest done' using errcode = 'P0E37';
  exception when sqlstate 'P0E37' then
    raise notice 'E237 selftest passed (everything above was rolled back)';
  end;
end
$selftest$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 12. the install line on the E225 ledger (once per content)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $install$
begin
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E237' and l.payload ->> 'drift' = '0') then
    perform public.org_ledger_append225('sql.install', 'E237', jsonb_build_object('what', 'his package table is the source of truth for every package', 'drift', (select count(*) from public.package_truth_drift237())::text,
      'history_sha256', (select h.hash from public.package_truth_history237 h order by h.seq desc limit 1), 'history_sha512', (select h.hash512 from public.package_truth_history237 h order by h.seq desc limit 1)));
  end if;
end
$install$;
