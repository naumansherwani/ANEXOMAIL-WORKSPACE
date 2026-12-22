
-- CHECK_E261 (only reads): key transparency log, key watch and fresh answers of the RFC 9980 key directory. Every row must say true.
select 'E261 the four tables exist' as check, to_regclass('public.pqc_log261') is not null and to_regclass('public.pqc_log_heads261') is not null and to_regclass('public.pqc_log_gaps261') is not null
  and to_regclass('public.pqc_watch_alerts261') is not null as ok
union all select 'E261 the wall census is empty (rights, forced RLS, deny policies, ENABLE ALWAYS walls, the feed, the door bodies)', not exists (select 1 from public.pqc_wall_drift261())
union all select 'E261 the log census is empty (SHA-256 AND SHA-512 chain, every key in the log, every head, the second chain)', not exists (select 1 from public.pqc_log_drift261())
union all select 'E261 the self-audit: every invariant true', (select bool_and(a.ok) from public.pqc_log_audit261() a)
union all select 'E261 HIS TWO MINUTES: no answer may live longer than 120 seconds', public.pqc_life_cap261() = 120
union all select 'E261 PREMIUM has its own policy (120 seconds) and it never names Max', (public.pqc_policy_premium261() ->> 'answer_life_s')::int = 120 and public.pqc_policy_premium261()::text not like '%business_max%'
union all select 'E261 MAX has its own policy (30 seconds) and it never names Premium', (public.pqc_policy_max261() ->> 'answer_life_s')::int = 30 and public.pqc_policy_max261()::text not like '%business_premium%'
union all select 'E261 an unknown address gets not_found and no life', public.pqc_key_fresh261('nobody-check-e261@example.com') ->> 'reason' in ('not_found', 'off')
  and (public.pqc_key_fresh261('nobody-check-e261@example.com') ->> 'max_age_s')::int = 0
union all select 'E261 a stranger can not watch a mailbox', public.pqc_watch261('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000003') ->> 'reason' in ('not_allowed', 'off')
union all select 'E261 the contact code is the same on both sides', public.pqc_contact_code261(repeat('a1', 32), repeat('b2', 32)) = public.pqc_contact_code261(repeat('b2', 32), repeat('a1', 32))
union all select 'E261 no key and no gap is waiting for its line', (public.pqc_log_catchup261(false) ->> 'keys')::int = 0 and not exists (select 1 from public.pqc_log_gaps261 g where g.filled_at is null)
union all select 'E261 E260 still answers as before (its own checks hold)', not exists (select 1 from public.pqc_wall_drift260()) and (select bool_and(a.ok) from public.pqc_key_audit260() a)
union all select 'E261 the DDL guard stands (two event triggers, enabled)', (select count(*) from pg_event_trigger where evtname in ('pqc_log_ddl261', 'pqc_log_ddl261_drop') and evtenabled <> 'D') = 2
union all select 'E261 the install line is on the E225 system ledger', exists (select 1 from public.org_system_ledger225 l where l.kind = 'pqc.log.install')
union all select 'E261 every function of E261 has its search_path pinned (the E65 rule)', not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.proname ~ '^pqc_.*261$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%'));
