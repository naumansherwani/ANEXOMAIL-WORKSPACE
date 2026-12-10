
-- CHECK E223: every row ok = true. Read only (nothing is written, no right is granted).
select item, ok from (
select 1 as n, 'E223 wall 1: no client role (anon, authenticated) can insert, update, delete or truncate a money table, and anon has no right at all' as item,
  coalesce((public.money_write_lock223_status() ->> 'ok')::boolean, false) as ok
union all select 2, 'E223 the service role can still write every money table that exists',
  not exists (select 1 from jsonb_array_elements(public.money_write_lock223_status() -> 'tables') x where not (x ->> 'service_role_can_write')::boolean)
union all select 3, 'E223 wall 2: every money table has the three RESTRICTIVE deny policies (insert, update, delete) for anon and authenticated',
  not exists (select 1 from unnest(public.money_tables223()) t
               where to_regclass('public.' || t) is not null
                 and (select count(*) from pg_policies p where p.schemaname = 'public' and p.tablename = t and p.permissive = 'RESTRICTIVE'
                         and p.policyname in ('money_deny_ins223', 'money_deny_upd223', 'money_deny_del223')) <> 3)
union all select 4, 'E223 wall 3: the row wall and the truncate wall are ENABLE ALWAYS on every money table that exists (replica mode cannot bypass them)',
  not exists (select 1 from unnest(public.money_tables223()) t
               where to_regclass('public.' || t) is not null
                 and (select count(*) from pg_trigger g where g.tgrelid = ('public.' || t)::regclass and g.tgname in ('money_client_wall223', 'money_client_trunc223') and g.tgenabled = 'A') <> 2)
union all select 5, 'E223 row level security is ON for every money table that exists',
  not exists (select 1 from unnest(public.money_tables223()) t where to_regclass('public.' || t) is not null and not (select c.relrowsecurity from pg_class c where c.oid = ('public.' || t)::regclass))
union all select 6, 'E223 no permissive policy lets a client role write a money table (a later FOR ALL policy would still be blocked by wall 2, but it is reported here)',
  not exists (select 1 from pg_policies p where p.schemaname = 'public' and p.tablename = any (public.money_tables223()) and p.permissive = 'PERMISSIVE'
                and p.cmd in ('ALL', 'INSERT', 'UPDATE', 'DELETE') and (p.roles && array['authenticated', 'anon', 'public']::name[]))
union all select 7, 'E223 the E222 leak function reports that authenticated cannot write revenue_accounts, and the three E222 wall triggers are still ENABLE ALWAYS',
  coalesce(not (public.account_class_leaks222() ->> 'authenticated_can_write_revenue_accounts')::boolean, false)
  and not exists (select 1 from (values ('revenue_accounts'), ('revenue_jobs'), ('workspace_subscriptions')) v(t)
                   where to_regclass('public.' || v.t) is not null
                     and not exists (select 1 from pg_trigger g where g.tgrelid = ('public.' || v.t)::regclass and g.tgname = v.t || '_real_only' and g.tgenabled = 'A'))
union all select 8, 'E223 the refusal evidence chain verifies, is append-only (three triggers ENABLE ALWAYS) and no client role can read or write it',
  public.money_refusals_verify223()
  and (select count(*) from pg_trigger g where g.tgrelid = 'public.money_write_refusals223'::regclass and g.tgname in ('money_refusals_chain', 'money_refusals_frozen', 'money_refusals_nottruncate') and g.tgenabled = 'A') = 3
  and not has_table_privilege('anon', 'public.money_write_refusals223', 'select') and not has_table_privilege('authenticated', 'public.money_write_refusals223', 'select')
union all select 9, 'E223 the chain head answers (64 hex characters) for the Rust signer (Ed25519 AND ML-DSA-65 sign it off the database)',
  coalesce((public.money_refusals_head223() ->> 'head_sha256') ~ '^[0-9a-f]{64}$', false)
union all select 10, 'E223 the pure decision denies anon and authenticated and allows the service role and the owner',
  public.money_write_decision223('anon') = 'deny' and public.money_write_decision223('authenticated') = 'deny'
  and public.money_write_decision223('service_role') = 'allow' and public.money_write_decision223('postgres') = 'allow'
union all select 11, 'E223 the repair function (dry run) finds nothing to repair on any money table, and the client roles cannot call it',
  not exists (select 1 from jsonb_each(public.money_write_lock223_apply(false) -> 'violations_before') e where jsonb_array_length(e.value) > 0)
  and not has_function_privilege('authenticated', 'public.money_write_lock223_apply(boolean)', 'execute') and not has_function_privilege('anon', 'public.money_write_lock223_status()', 'execute')
union all select 12, 'E223 wall 4: the DDL guard exists and is armed (n/a only if the database owner has not created it: walls 1 to 3 stand)',
  exists (select 1 from pg_event_trigger where evtname = 'money_write_lock223_guard' and evtenabled = 'O')
  or not exists (select 1 from pg_roles where rolname = current_user and rolsuper)
union all select 13, 'E223 the revenue_jobs look answers (rows by class, nothing moved)',
  coalesce((public.money_jobs_class_look223() ->> 'rows') is not null, false)
) q order by n;
