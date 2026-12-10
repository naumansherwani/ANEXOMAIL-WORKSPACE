
-- E221 (phase BL-AWAM-MX, SIDE: AWAM main line, his words 10 Dec 2026 16:56 PKT: the test account login stops at the price step; his WEB paste showed trial state pending_plan with no plan).
-- =================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E23 (activate_paid_account and the entitlement trigger accept only basic, pro, business, business_pro), phase32 (trial_subscribe, the same four), E20 (a pending_plan row can never carry a plan: status and plan change together), E28 (the seed inserts entitlement_state and relies on E23), E219 and E220 (Max and Premium are accepted by trial_accounts_plan_check).
-- ADVANCE-RESEARCH: [BL-AWAM-MX] docs/claude/AWAM-MAX-FEATURE-CHECKLIST-10DEC.md (MX-64..MX-66). Contract (sold by negotiation) plans are activated by their own narrow function that re-checks the entitlement itself, never by widening the self-serve payment functions; SECURITY DEFINER with a pinned search_path, execute only for service_role, a trigger that warns and never fails the write.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E221.sql
-- E221 (10 Dec 2026): Business Max and Business Premium accounts become ACTIVE, so the website
-- stops sending them to the price step (/plans).
--
-- FOUND on his server (WEBSITE RASTA paste, 10 Dec): business.premium.test had trial state
-- plan=None, state=pending_plan, while pro.buyer has plan=pro, state=active.
-- WHY: E23 activate_paid_account (and phase32 trial_subscribe) accept only basic, pro, business,
-- business_pro. Max and Premium are sold by contract, so those two functions refuse them ON PURPOSE
-- and stay exactly as they are (CHECK_E220 item 7 keeps proving it).
--
-- WHAT THIS FILE DOES (additive only):
--   1) NEW function public.activate_contract_account(user, plan, ref): only business_max and
--      business_premium; only when entitlement_state of that user carries the SAME plan and is not
--      expired; only on a trial_accounts row in status pending_plan or trial; same update that
--      trial_subscribe does (status active + plan together, so the E20 pending_plan rule holds);
--      one 'subscribed' event with ref contract:<ref>. service_role only.
--   2) NEW trigger on entitlement_state (after insert or update of plan), same shape as E23's, never
--      fails the write (warning only). The E23 trigger is not touched.
--   3) Backfill: accounts already waiting with a Max or Premium entitlement become active.
-- Idempotent. Never touches rows of other plans, never touches the three refusing functions.
set search_path = public, extensions;

create or replace function public.activate_contract_account(_user uuid, _plan text, _ref text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if _user is null or _plan is null then return false; end if;
  if _plan not in ('business_max','business_premium') then return false; end if;
  -- the plan must really be held: same plan in entitlement_state and still valid
  if not exists (
    select 1 from public.entitlement_state e
     where e.user_id = _user and e.plan = _plan
       and (e.active_until is null or e.active_until > now())
  ) then
    return false;
  end if;
  if not exists (
    select 1 from public.trial_accounts
     where user_id = _user and status in ('pending_plan','trial')
  ) then
    return false;   -- active, expired, frozen, released are never touched here
  end if;
  update public.trial_accounts
     set status = 'active', plan = _plan, converted_at = coalesce(converted_at, now()),
         expired_at = null, frozen_at = null, address_reserved_until = null, updated_at = now()
   where user_id = _user;
  insert into public.trial_events (user_id, event_type, detail)
  values (_user, 'subscribed', jsonb_build_object('plan', _plan, 'payment_ref', 'contract:' || coalesce(_ref, '')))
  on conflict do nothing;
  return true;
end $$;

revoke all on function public.activate_contract_account(uuid,text,text) from public, anon, authenticated;
grant execute on function public.activate_contract_account(uuid,text,text) to service_role;
comment on function public.activate_contract_account(uuid,text,text) is
  'E221: contract plans (business_max, business_premium) pending_plan/trial => active, only while entitlement_state holds the same plan. No-op otherwise.';

create or replace function public.trg_entitlement_activates_contract_account()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  begin
    perform public.activate_contract_account(new.user_id, new.plan, 'entitlement');
  exception when others then
    raise warning 'E221 activate_contract_account failed for %: %', new.user_id, sqlerrm;
  end;
  return null;
end $$;

drop trigger if exists entitlement_activates_contract_account_trg on public.entitlement_state;
create trigger entitlement_activates_contract_account_trg
  after insert or update of plan on public.entitlement_state
  for each row
  when (new.plan in ('business_max','business_premium'))
  execute function public.trg_entitlement_activates_contract_account();

-- backfill: Max / Premium accounts already stuck on pending_plan
select public.activate_contract_account(e.user_id, e.plan, 'e221_backfill') as activated, e.user_id
  from public.entitlement_state e
  join public.trial_accounts t on t.user_id = e.user_id
 where t.status in ('pending_plan','trial')
   and e.plan in ('business_max','business_premium');

-- selftest (rolls back: raise + catch): wrong plan and unknown user are refused, nothing is written
do $$
begin
  begin
    if public.activate_contract_account(gen_random_uuid(), 'pro', 'selftest') then
      raise exception 'E221 selftest: a self-serve plan must be refused here';
    end if;
    if public.activate_contract_account(gen_random_uuid(), 'business_max', 'selftest') then
      raise exception 'E221 selftest: a user without entitlement must be refused';
    end if;
    raise exception 'E221_SELFTEST_ROLLBACK';
  exception when others then
    if sqlerrm <> 'E221_SELFTEST_ROLLBACK' then raise; end if;
  end;
  raise notice 'E221 selftest: ALL RULES PASSED (rows rolled back)';
end $$;
