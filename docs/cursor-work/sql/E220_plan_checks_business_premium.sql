
-- E220 (phase BL-AWAM-MX, SIDE: AWAM main line, his words 10 Dec 2026 02:21 PKT: test accounts business.max.test@anexomail.com and business.premium.test@anexomail.com, to see exactly what the awam sees; Premium is the next dashboard).
-- =================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E201 (workspace_plans already holds business_premium and business_max, both active = false, sold by contract only; package_seat_cap Premium 7000, Max 125000), E219 (the same six lists widened for business_max, installed and CHECKed on his server 10 Dec 02:20).
-- ADVANCE-RESEARCH: [BL-AWAM-MX] docs/claude/AWAM-MAX-FEATURE-CHECKLIST-10DEC.md (MX-50..MX-51). A plan id is added to a closed list the same way each earlier plan was added; nothing new in kind.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E220.sql
-- WHAT IT ADDS: the plan id business_premium to the six closed plan lists (E219 added business_max), so a Business Premium account and its rows are accepted. Every other condition of each list is kept word for word.
-- HOW: each list is only WIDENED, so every row that passed before still passes; one DO block: all six or none; selftest inside.
-- WHAT IT NEVER DOES: it never inserts a plan row, never creates an account, never changes a row, never touches activate_paid_account, team_seat_calc or trial_subscribe (they stay refusing Premium and Max on purpose: both are sold by contract, never by trial), never touches the Hub or founder tables.
-- WHO MAY RUN IT: the installer role (sql-run.sh, awam database). RULE 52 COMBO: S=yes M=N/A L=yes.
-- HONEST LIMITS: plan_catalog has no Premium or Max row (a product decision with his word on rank and limits); the account seed itself is max-account.sh.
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
      check (plan in ('basic','pro','business','business_pro','business_premium','business_max','enterprise'));
    n := n + 1;
  end if;
  -- 2. plan_promises (E94)
  if to_regclass('public.plan_promises') is not null then
    alter table public.plan_promises drop constraint if exists plan_promises_plan_chk;
    alter table public.plan_promises add constraint plan_promises_plan_chk
      check (plan in ('basic','pro','business','business_pro','business_premium','business_max','enterprise'));
    n := n + 1;
  end if;
  -- 3. plan_catalog (E100)
  if to_regclass('public.plan_catalog') is not null then
    alter table public.plan_catalog drop constraint if exists plan_catalog_chk;
    alter table public.plan_catalog add constraint plan_catalog_chk check (
      plan in ('personal','basic','pro','business','business_pro','business_premium','business_max','enterprise')
      and rank between 0 and 10
      and jsonb_typeof(limits) = 'object');
    n := n + 1;
  end if;
  -- 4. plan_interop (E100)
  if to_regclass('public.plan_interop') is not null then
    alter table public.plan_interop drop constraint if exists plan_interop_chk;
    alter table public.plan_interop add constraint plan_interop_chk check (
      from_plan in ('basic','pro','business','business_pro','business_premium','business_max','enterprise','personal')
      and to_plan in ('basic','pro','business','business_pro','business_premium','business_max','enterprise','personal')
      and action in ('mail','invite','booking','share_thread','chat')
      and gate in ('none','own_plan_feature'));
    n := n + 1;
  end if;
  -- 5. founder_reply_queue (phase63)
  if to_regclass('public.founder_reply_queue') is not null then
    alter table public.founder_reply_queue drop constraint if exists founder_reply_queue_plan_check;
    alter table public.founder_reply_queue add constraint founder_reply_queue_plan_check
      check (plan in ('basic','pro','business','business_pro','business_premium','business_max'));
    n := n + 1;
  end if;
  -- 6. trial_accounts (phase32)
  if to_regclass('public.trial_accounts') is not null then
    alter table public.trial_accounts drop constraint if exists trial_accounts_plan_check;
    alter table public.trial_accounts add constraint trial_accounts_plan_check
      check (plan is null or plan in ('basic','pro','business','business_pro','business_premium','business_max'));
    n := n + 1;
  end if;

  -- SELFTEST: every one of the six now names business_max, and none lost business_pro; else the whole file rolls back
  for r in
    select c.conrelid::regclass::text as t, c.conname, pg_get_constraintdef(c.oid) as def
      from pg_constraint c
     where c.conname in ('revenue_accounts_plan_check','plan_promises_plan_chk','plan_catalog_chk','plan_interop_chk','founder_reply_queue_plan_check','trial_accounts_plan_check')
       and c.connamespace = 'public'::regnamespace
  loop
    if r.def not ilike '%business_max%' or r.def not ilike '%business_premium%' or r.def not ilike '%business_pro%' then
      raise exception 'E220 selftest: % (%) does not name business_pro, business_premium and business_max', r.t, r.conname;
    end if;
  end loop;
  if n <> (select count(*) from pg_constraint where conname in ('revenue_accounts_plan_check','plan_promises_plan_chk','plan_catalog_chk','plan_interop_chk','founder_reply_queue_plan_check','trial_accounts_plan_check') and connamespace = 'public'::regnamespace) then
    raise exception 'E220 selftest: widened % tables but the constraint count differs', n;
  end if;
  raise notice 'E220: % plan lists now accept business_premium and business_max', n;
end $$;
