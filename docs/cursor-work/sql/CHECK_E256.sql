
-- CHECK E256: reads only. Every row ok = true (the last rows are information).
select item, ok from (
  select 1 as n, 'the paid periods and the events chain exist with forced row level security, a RESTRICTIVE deny for client roles and no client right' as item,
         (select count(*) = 2 from pg_class c where c.relnamespace = 'public'::regnamespace and c.relrowsecurity and c.relforcerowsecurity and c.relname in ('max_rhythm_periods256', 'max_billing_events256'))
         and (select count(*) = 2 from pg_policy p where p.polname in ('max_rhythm_periods256_deny', 'max_billing_events256_deny') and not p.polpermissive)
         and not exists (select 1 from information_schema.role_table_grants g where g.table_schema = 'public' and g.grantee in ('anon', 'authenticated') and g.table_name in ('max_rhythm_periods256', 'max_billing_events256')) as ok
  union all select 2, 'the service role may only read both tables',
         not exists (select 1 from information_schema.role_table_grants g where g.table_schema = 'public' and g.grantee = 'service_role' and g.privilege_type <> 'SELECT'
                       and g.table_name in ('max_rhythm_periods256', 'max_billing_events256'))
  union all select 3, 'all six walls stand ENABLE ALWAYS (periods, events, the checkout wall, the price wall)',
         (select count(*) = 6 from pg_trigger t where t.tgenabled = 'A' and t.tgname in ('max_rhythm_periods_wall256', 'max_rhythm_periods_trunc256', 'max_billing_events_wall256',
                                                                                         'max_billing_events_trunc256', 'max_rhythm_intent_wall256', 'max_price_wall256'))
  union all select 4, 'strict alternation: after 3 months only 6 months, after 6 months only 3 months',
         public.max_rhythm_next_ok256(null, 'quarterly') and public.max_rhythm_next_ok256(null, 'six_monthly') and public.max_rhythm_next_ok256('quarterly', 'six_monthly') and public.max_rhythm_next_ok256('six_monthly', 'quarterly')
         and not public.max_rhythm_next_ok256('quarterly', 'quarterly') and not public.max_rhythm_next_ok256('six_monthly', 'six_monthly')
  union all select 5, 'the five Polar products are in the price book with their ids',
         (select count(*) = 5 from (values ('POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_MONTHLY', '44ba4f25-03ae-4993-b446-12a3ca855ea6', 'monthly'), ('POLAR_PRODUCT_PLAN_BUSINESS_PREMIUM_YEARLY', '49dbf040-e3be-4b12-8ce8-e2dc2ad944e0', 'yearly'),
            ('POLAR_PRODUCT_PLAN_BUSINESS_MAX_MONTHLY', 'ed0708d6-9772-4991-9dce-8f76b01ea237', 'monthly'), ('POLAR_PRODUCT_PLAN_BUSINESS_MAX_6MONTH', '5463349a-5ac6-4f41-8247-6fcba43b75c7', 'six_monthly'),
            ('POLAR_PRODUCT_PLAN_BUSINESS_MAX_3MONTH', 'ca01ff21-45fb-4293-bbbc-0ad8026a9ae4', 'quarterly')) x(k, i, c)
            join public.billing_price_book b on b.product_key = x.k and b.polar_product_id = x.i and b.billing_cycle = x.c and b.active)
  union all select 6, 'the promise holds to the penny: 3 months cost 2.25 and 6 months cost 4.5 monthly prices (25% saving each), Premium yearly costs 10',
         not exists (select 1 from public.max_rhythm_drift256() d where d.problem = 'price_promise_broken')
  union all select 7, 'billing_intent_open asks the alternation before a checkout is opened or given back',
         position('max_rhythm_open_guard256' in pg_get_functiondef('public.billing_intent_open(uuid,text,text,text,text,text,integer,numeric,text,text)'::regprocedure)) > 0
  union all select 8, 'the switch-on writes paid until and never cuts paid time (add-ons and the same plan again)',
         position('max_rhythm_apply256' in pg_get_functiondef('public.billing_apply_entitlement(uuid,text,text,text,integer,uuid,text)'::regprocedure)) > 0
         and position('billing_until_guard256' in pg_get_functiondef('public.billing_apply_entitlement(uuid,text,text,text,integer,uuid,text)'::regprocedure)) > 0
  union all select 9, 'account_state closes the workspace when the paid-until day has passed',
         position('max_rhythm_stopped256' in pg_get_functiondef('public.account_state(uuid)'::regprocedure)) > 0
  union all select 10, 'a renewal is carried into active_until for every package, and none is waiting',
         exists (select 1 from pg_trigger t where t.tgname = 'billing_renewal_until256' and t.tgenabled = 'A')
         and not exists (select 1 from public.polar_subscriptions s join public.entitlement_state e on e.user_id = s.user_id
                           join public.billing_price_book b on b.kind = 'plan' and b.plan = e.plan and not public.max_rhythm_key256(b.product_key) and (b.polar_product_id = s.product_id or b.product_key = s.product_key)
                          where s.status = 'active' and e.active_until < s.current_period_end)
  union all select 11, 'drift census EMPTY (alternation, overlaps, dates, both chains, prices)', not exists (select 1 from public.max_rhythm_drift256())
  union all select 12, 'the events chain checks from its first line with SHA-256 AND SHA-512', (public.max_billing_events_verify256() ->> 'ok')::boolean
  union all select 13, 'the day counter counts real months: 31 days from 22 December, 24 December is day 3 with 28 left',
         (public.billing_days256('2026-12-22 10:00Z', '2027-01-22 10:00Z', 1, '2026-12-24 00:00Z') ->> 'day') = '3' and (public.billing_days256('2026-12-22 10:00Z', '2027-01-22 10:00Z', 1, '2026-12-24 00:00Z') ->> 'days_left') = '28'
  union all select 14, 'refusals are data: a bad cycle, no buyer, a bad price',
         public.max_rhythm_check256(null, 'quarterly') ->> 'error' = 'bad_request' and public.billing_rhythm_answer256(null) ->> 'error' = 'bad_request' and public.max_price_set256('business_max', -1, 'check of the price door') ->> 'error' = 'bad_amount'
  union all select 15, 'no client role may run an E256 function; the service role may not write a period, an event or a price',
         not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(max_|billing_).*256$'
                       and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')))
         and not has_function_privilege('service_role', 'public.max_rhythm_apply256(uuid,uuid,text)', 'execute') and not has_function_privilege('service_role', 'public.max_billing_event256(text,uuid,jsonb)', 'execute')
         and not has_function_privilege('service_role', 'public.max_price_set256(text,numeric,text,boolean)', 'execute')
  union all select 16, 'every E256 function has its search_path pinned',
         not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '^(max_|billing_).*256$' and not coalesce(array_to_string(p.proconfig, ',') like '%search_path%', false))
  union all select 17, 'the DDL guard is armed (both event triggers)', (select count(*) = 2 from pg_event_trigger e where e.evtname in ('max_rhythm_guard256', 'max_rhythm_guard256_drop') and e.evtenabled <> 'D')
  union all select 18, 'self-audit true', public.max_rhythm_audit256()
  union all select 19, 'install line on the E225 ledger', exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E256')
  union all select 19.5, 'never closed for a payment: alerts 5, 3, 2, 1 days before; 3 grace days purple, yellow, red; frozen only at 12:00 UTC of day 3',
         public.billing_alert256(timestamptz '2027-03-01 00:00Z', timestamptz '2027-02-24 00:00Z') = 'days_5' and public.billing_alert256(timestamptz '2027-03-01 00:00Z', timestamptz '2027-03-01 00:00Z') = 'grace_1'
         and public.billing_alert256(timestamptz '2027-03-01 00:00Z', timestamptz '2027-03-03 11:59Z') = 'grace_3' and public.billing_alert256(timestamptz '2027-03-01 00:00Z', timestamptz '2027-03-03 12:00Z') = 'stopped'
         and position('billing_freeze_at256' in pg_get_functiondef('public.max_rhythm_buyer_stopped256(uuid,timestamptz)'::regprocedure)) > 0
  union all select 20, 'info: ' || public.max_rhythm_counts256()::text, true
) z order by n;
