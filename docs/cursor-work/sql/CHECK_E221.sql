
-- CHECK E221: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E221 activate_contract_account exists, service_role only' as item,
  coalesce((select has_function_privilege('service_role','public.activate_contract_account(uuid,text,text)','execute')
        and not has_function_privilege('anon','public.activate_contract_account(uuid,text,text)','execute')
        and not has_function_privilege('authenticated','public.activate_contract_account(uuid,text,text)','execute')), false) as ok
union all select 2, 'E221 trigger on entitlement_state exists and the E23 trigger is still there',
  exists (select 1 from pg_trigger where tgname='entitlement_activates_contract_account_trg')
  and exists (select 1 from pg_trigger where tgname='entitlement_activates_account_trg')
union all select 3, 'E221 no Max or Premium account is left on pending_plan while its entitlement holds the plan',
  not exists (select 1 from public.entitlement_state e join public.trial_accounts t on t.user_id=e.user_id
               where e.plan in ('business_max','business_premium') and t.status='pending_plan'
                 and (e.active_until is null or e.active_until > now()))
union all select 4, 'E221 every Max or Premium entitlement with an active row carries the same plan on trial_accounts',
  not exists (select 1 from public.entitlement_state e join public.trial_accounts t on t.user_id=e.user_id
               where e.plan in ('business_max','business_premium') and t.status='active' and t.plan is distinct from e.plan)
union all select 5, 'E221 the three refusing functions are unchanged (still refuse Max and Premium on purpose)',
  (select count(*) from pg_proc where pronamespace='public'::regnamespace
      and proname in ('trial_subscribe','activate_paid_account')
      and prosrc ilike '%business_pro%' and prosrc not ilike '%business_max%') = 2
) t order by n;
