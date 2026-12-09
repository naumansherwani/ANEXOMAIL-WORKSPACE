
-- E219 (phase BL-AWAM-MX, SIDE: AWAM main line, his words 10 Dec 2026 01:15 and 01:43 PKT: a Business Max login account like the other packages, to see exactly what the awam gets; his server look paste 10 Dec 02:05 PKT).
-- =================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E201 (workspace_plans has business_max, package_seat_cap 125000), E90 (revenue_accounts_plan_check), E94 (plan_promises_plan_chk), E100 (plan_catalog_chk, plan_interop_chk),
--   phase63 (founder_reply_queue_plan_check), phase32 (trial_accounts_plan_check), and his read-only look of 10 Dec 02:05 which listed exactly these SIX constraints as naming business_pro but NOT business_max.
-- ADVANCE-RESEARCH: [BL-AWAM-MX] docs/claude/AWAM-MAX-FEATURE-CHECKLIST-10DEC.md (MX-47..MX-48). A plan id is added to a closed list the same way each earlier plan was added; nothing new in kind.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E219.sql
-- WHAT IT ADDS: the plan id business_max to the six closed plan lists, so a Business Max account and its rows are accepted. Each constraint keeps its other conditions word for word
--   (plan_catalog keeps rank 0..10 and limits an object; plan_interop keeps its action and gate lists; trial_accounts keeps NULL allowed).
-- HOW: each list is only WIDENED, so every row that passed before still passes; the new constraint is validated at once. One transaction (a DO block): either all six are widened or none.
-- WHAT IT NEVER DOES: it never inserts a plan row, never creates an account, never changes a row, never touches the functions activate_paid_account, team_seat_calc or trial_subscribe (the look showed they do not know
--   business_max; they stay as they are on purpose: Max is sold by contract, never by trial), never touches the Hub or founder tables.
-- WHO MAY RUN IT: the installer role (sql-run.sh, awam database). RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: plan_catalog has no business_max row (a product decision with his word on rank and limits); the three functions above still refuse Max on purpose; the account seed itself is max-account.sh.
-- =================================================================================================================================================================================
do $$
declare
  r record;
  n int := 0;
begin
  -- 1. revenue_accounts (E90)
  if to_regclass('public.revenue_accounts') is not null then
    alter table public.revenue_accounts drop constraint if exists revenue_accounts_plan_check;
    alter table public.revenue_accounts add constraint revenue_accounts_plan_check
      check (plan in ('basic','pro','business','business_pro','business_max','enterprise'));
    n := n + 1;
  end if;
  -- 2. plan_promises (E94)
  if to_regclass('public.plan_promises') is not null then
    alter table public.plan_promises drop constraint if exists plan_promises_plan_chk;
    alter table public.plan_promises add constraint plan_promises_plan_chk
      check (plan in ('basic','pro','business','business_pro','business_max','enterprise'));
    n := n + 1;
  end if;
  -- 3. plan_catalog (E100)
  if to_regclass('public.plan_catalog') is not null then
    alter table public.plan_catalog drop constraint if exists plan_catalog_chk;
    alter table public.plan_catalog add constraint plan_catalog_chk check (
      plan in ('personal','basic','pro','business','business_pro','business_max','enterprise')
      and rank between 0 and 10
      and jsonb_typeof(limits) = 'object');
    n := n + 1;
  end if;
  -- 4. plan_interop (E100)
  if to_regclass('public.plan_interop') is not null then
    alter table public.plan_interop drop constraint if exists plan_interop_chk;
    alter table public.plan_interop add constraint plan_interop_chk check (
      from_plan in ('basic','pro','business','business_pro','business_max','enterprise','personal')
      and to_plan in ('basic','pro','business','business_pro','business_max','enterprise','personal')
      and action in ('mail','invite','booking','share_thread','chat')
      and gate in ('none','own_plan_feature'));
    n := n + 1;
  end if;
  -- 5. founder_reply_queue (phase63)
  if to_regclass('public.founder_reply_queue') is not null then
    alter table public.founder_reply_queue drop constraint if exists founder_reply_queue_plan_check;
    alter table public.founder_reply_queue add constraint founder_reply_queue_plan_check
      check (plan in ('basic','pro','business','business_pro','business_max'));
    n := n + 1;
  end if;
  -- 6. trial_accounts (phase32)
  if to_regclass('public.trial_accounts') is not null then
    alter table public.trial_accounts drop constraint if exists trial_accounts_plan_check;
    alter table public.trial_accounts add constraint trial_accounts_plan_check
      check (plan is null or plan in ('basic','pro','business','business_pro','business_max'));
    n := n + 1;
  end if;

  -- SELFTEST: every one of the six now names business_max, and none lost business_pro; else the whole file rolls back
  for r in
    select c.conrelid::regclass::text as t, c.conname, pg_get_constraintdef(c.oid) as def
      from pg_constraint c
     where c.conname in ('revenue_accounts_plan_check','plan_promises_plan_chk','plan_catalog_chk','plan_interop_chk','founder_reply_queue_plan_check','trial_accounts_plan_check')
       and c.connamespace = 'public'::regnamespace
  loop
    if r.def not ilike '%business_max%' or r.def not ilike '%business_pro%' then
      raise exception 'E219 selftest: % (%) does not name both business_pro and business_max', r.t, r.conname;
    end if;
  end loop;
  if n <> (select count(*) from pg_constraint where conname in ('revenue_accounts_plan_check','plan_promises_plan_chk','plan_catalog_chk','plan_interop_chk','founder_reply_queue_plan_check','trial_accounts_plan_check') and connamespace = 'public'::regnamespace) then
    raise exception 'E219 selftest: widened % tables but the constraint count differs', n;
  end if;
  raise notice 'E219: % plan lists now accept business_max', n;
end $$;
