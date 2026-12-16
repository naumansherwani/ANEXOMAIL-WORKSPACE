
-- CHECK E244: reads only. Every row ok = true.
select item, ok from (
select 1 as n, 'E244 the pure rule refuses exactly a NEW personal kind and allows everything else (whole truth table)' as item,
  not exists (select 1 from unnest(array['none','personal','business']) a, unnest(array['none','personal','business']) b
               where public.workspace_kind_change_ok244(a, b) is distinct from (b <> 'personal' or a = 'personal')) as ok
union all select 2, 'E244 the stored kind is read from preferences, nothing stored = none (never a guess from the plan)',
  public.workspace_kind_of244('{}') = 'none' and public.workspace_kind_of244('{"workspace_kind":"Business"}') = 'business' and public.workspace_kind_of244('{"workspace_kind":"x"}') = 'none'
union all select 3, 'E244 the wall and the ledger triggers stand on account_profiles and are ENABLE ALWAYS',
  (select count(*) from pg_trigger g where g.tgrelid = 'public.account_profiles'::regclass and g.tgname in ('workspace_kind_guard244', 'workspace_kind_ledger244') and g.tgenabled = 'A') = 2
union all select 4, 'E244 no client role may run any E244 function',
  not exists (select 1 from unnest(array['anon', 'authenticated']) r, unnest(array['public.workspace_kind_of244(jsonb)', 'public.workspace_kind_change_ok244(text,text)', 'public.workspace_kind_guard244()',
              'public.workspace_kind_ledger244()', 'public.workspace_kind_drift244()', 'public.workspace_kind_audit244()']) f where has_function_privilege(r, f, 'execute'))
union all select 5, 'E244 the self-audit invariant holds',
  (select bool_and(ok) from public.workspace_kind_audit244())
union all select 6, 'E244 the DDL guard exists and is armed (both event triggers)',
  (select count(*) from pg_event_trigger e where e.evtname in ('workspace_kind_guard244', 'workspace_kind_guard244_drop') and e.evtenabled <> 'D') = 2
union all select 7, 'E244 the drift census answers (accounts stored personal by class, plan and made after the retirement; numbers only)',
  (select count(*) >= 0 from public.workspace_kind_drift244())
union all select 8, 'E244 the install line is on the E225 ledger',
  exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E244')
union all select 9, 'E244 every E244 function has its search_path pinned (the E65 rule)',
  not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'workspace_kind_%244%'
               and not exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) c where c like 'search_path=%'))
union all select 10, 'E244 info: accounts stored personal that were made AFTER the 2 Nov 2026 retirement are counted (the loophole victims; changed only on his word)',
  (select coalesce(sum(accounts), 0) >= 0 from public.workspace_kind_drift244() where made_after_retirement)
) x order by n;
select account_class, plan, stored_kind, made_after_retirement, accounts from public.workspace_kind_drift244() order by 1, 2, 4;
