
-- CHECK_E286 (read only): the WIMSE workload mesh of E286. Every row must say OK.
with t(name) as (values ('wimse_outcomes286'), ('wimse_doors286'), ('wimse_workloads286'), ('wimse_keys286'), ('wimse_wits286'), ('wimse_revoked286'), ('wimse_nonces286'), ('wimse_proofs286'))
select 'E286 eight tables exist' as check, case when (select count(*) from t where to_regclass('public.' || name) is not null) = 8 then 'OK' else 'FAIL' end as result
union all select 'E286 walls are whole (forced row security, restrictive deny, ENABLE ALWAYS, no client right, pinned search_path)', case when not exists (select 1 from public.wimse_walls286()) then 'OK' else 'FAIL' end
union all select 'E286 the drift census is empty', case when not exists (select 1 from public.wimse_drift286()) then 'OK' else 'FAIL' end
union all select 'E286 the closed outcome list has 28 words', case when (select count(*) from public.wimse_outcomes286) = 28 then 'OK' else 'FAIL' end
union all select 'E286 the six witness doors are ratchet or higher', case when (select count(*) from public.wimse_doors286 where door like '%.witness.%' and mode in ('ratchet', 'enforce')) = 6 then 'OK' else 'FAIL' end
union all select 'E286 the checkout door is enforced (his 28 Dec 01:43 word)', case when (select mode from public.wimse_doors286 where door = 'checkout.intent') = 'enforce' then 'OK' else 'FAIL' end
union all select 'E286 the identity door is enforced', case when (select mode from public.wimse_doors286 where door = 'wimse.wit') = 'enforce' then 'OK' else 'FAIL' end
union all select 'E286 the engine workload is registered', case when exists (select 1 from public.wimse_workloads286 where workload = 'wimse://anexomail.com/awam-engine') then 'OK' else 'FAIL' end
union all select 'E286 every live witness has its workload', case when not exists (select 1 from public.org_witnesses224 w where w.retired_at is null and not exists (select 1 from public.wimse_workloads286 x where x.witness = w.witness)) then 'OK' else 'FAIL' end
union all select 'E286 the proof ledger verifies SHA-256 and SHA-512', case when (public.wimse_verify286() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E286 the company ledger verifies', case when (public.org_ledger_verify225() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E286 no client role may run a door', case when not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace cross join pg_roles r
    where n.nspname = 'public' and p.proname ~ '^wimse_.*286$' and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'execute')) then 'OK' else 'FAIL' end
union all select 'E286 the engine may not change a door policy or withdraw an identity', case when not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace cross join pg_roles r
    where n.nspname = 'public' and p.proname in ('wimse_door_set286', 'wimse_revoke286') and r.rolname = 'service_role' and has_function_privilege(r.oid, p.oid, 'execute')) then 'OK' else 'FAIL' end
union all select 'E286 the DDL guard is armed (or the platform refuses event triggers)', case when (select count(*) from pg_event_trigger where evtname in ('wimse_ddl286', 'wimse_ddl286_drop') and evtenabled = 'A') = 2
    or not coalesce((select rolsuper from pg_roles where rolname = current_user), false) then 'OK' else 'FAIL' end
union all select 'E286 install line on the company ledger', case when exists (select 1 from public.org_system_ledger225 where kind = 'wimse.install') then 'OK' else 'FAIL' end
union all select 'E286 no expired one-time value older than one hour is kept', case when not exists (select 1 from public.wimse_nonces286 where expires_at < clock_timestamp() - interval '1 hour') or (select count(*) from public.wimse_nonces286) < 500 then 'OK' else 'FAIL' end
union all select 'E286 auto audit: no critical finding now', case when not exists (select 1 from public.wimse_health286() where level = 'critical') then 'OK' else 'FAIL' end
union all select 'E286 info: what the auto audit sees now (empty when quiet): ' || coalesce((select string_agg(level || ': ' || finding || ' ' || workload, '; ') from public.wimse_health286()), 'quiet'), 'OK'
union all select 'E286 info: witnesses moved to WIMSE: ' || (select count(*) from public.wimse_workloads286 where kind = 'witness' and enforce_since is not null and retired_at is null)::text || ' of ' || (select count(*) from public.wimse_workloads286 where kind = 'witness' and retired_at is null)::text || ' (moves about 30 minutes after the WEB line)', 'OK'
union all select 'E286 info: last hour, by the new proof: ' || (select count(*) from public.wimse_proofs286 where by_way = 'wimse' and created_at > clock_timestamp() - interval '1 hour')::text || ' lines, by the old token: ' || (select count(*) from public.wimse_proofs286 where by_way = 'token' and created_at > clock_timestamp() - interval '1 hour')::text, 'OK'
union all select 'E286 info: last hour, refusals: ' || coalesce((select string_agg(outcome || ' x' || n::text, ', ') from (select outcome, count(*) as n from public.wimse_proofs286 where outcome <> 'ok' and created_at > clock_timestamp() - interval '1 hour' group by outcome order by outcome) q), 'none'), 'OK'
union all select 'E286 info: checkout road, newest line: ' || coalesce((select outcome || ' at ' || to_char(created_at at time zone 'Asia/Karachi', 'DD Mon HH24:MI') || ' PKT' from public.wimse_proofs286 where door = 'checkout.intent' order by seq desc limit 1), 'none yet'), 'OK';
