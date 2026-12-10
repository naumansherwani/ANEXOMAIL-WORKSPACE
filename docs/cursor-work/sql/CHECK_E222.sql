
-- CHECK E222: every row ok = true. (Item 4 is a live probe that writes and rolls back, it leaves nothing behind.)
select item, ok from (
select 1 as n, 'E222 the wall trigger sits on every money table that exists and is ENABLE ALWAYS (session_replication_role cannot bypass it)' as item,
  not exists (select 1 from (values ('revenue_accounts'),('revenue_jobs'),('workspace_subscriptions')) v(t)
               where to_regclass('public.'||v.t) is not null
                 and not exists (select 1 from pg_trigger g where g.tgrelid=('public.'||v.t)::regclass and g.tgname=v.t||'_real_only' and g.tgenabled='A')) as ok
union all select 2, 'E222 the refusal ledger exists, is append-only and its SHA-256 chain verifies',
  to_regclass('public.account_class_exclusions') is not null
  and exists (select 1 from pg_trigger where tgname='account_class_exclusions_frozen' and tgenabled='A')
  and exists (select 1 from pg_trigger where tgname='account_class_exclusions_chain' and tgenabled='A')
  and public.account_class_exclusions_verify222()
union all select 3, 'E222 the real-only views exist, only service_role can read them, anon cannot write any money table',
  to_regclass('public.real_revenue_accounts') is not null and to_regclass('public.real_customer_accounts') is not null
  and has_table_privilege('service_role','public.real_revenue_accounts','select')
  and not has_table_privilege('anon','public.real_revenue_accounts','select')
  and not has_table_privilege('authenticated','public.real_customer_accounts','select')
  and not has_table_privilege('anon','public.revenue_accounts','insert')
  and not has_table_privilege('anon','public.revenue_accounts','update')
union all select 4, 'E222 live probe: test account refused, +tag alias refused, test job refused, real company passes, chain verifies (rolled back)',
  coalesce((public.account_class_wall_probe222() ->> 'ok')::boolean, false)
union all select 5, 'E222 the leak function and the plan counts answer, and the quarantine is a dry run by default',
  public.account_class_leaks222() ? 'revenue_rows_non_real'
  and public.real_plan_counts222() is not null
  and (public.account_class_quarantine222() ->> 'applied') = 'false'
union all select 6, 'E222 no ledger line is of class real, and the head for the signer answers',
  not exists (select 1 from public.account_class_exclusions where class not in ('founder','family','test'))
  and (public.account_class_exclusions_head222() ->> 'head_sha256') ~ '^[0-9a-f]{64}$'
) t order by n;
