
-- CHECK_E269: passkey-only sign-in and the recovery vault (read only). Every row must say OK.
select 'E269 the sign-in rule: passkey and one sign-in = passkey only; no passkey = password until he enrolls; test and founder exempt' as check_name,
  case when public.signin_mode_pure269('real', 1, true, true) = 'passkey_only' and public.signin_mode_pure269('real', 0, true, true) = 'password_ok'
        and public.signin_mode_pure269('real', 1, false, true) = 'password_ok' and public.signin_mode_pure269('test', 1, true, true) = 'exempt'
        and public.signin_mode_pure269('founder', 1, true, true) = 'exempt' then 'OK' else 'FAIL' end as result
union all
select 'E269 the policy row stands: switched on, 24 hour cooldown, at most 3 recoveries a day',
  case when exists (select 1 from public.passkey_only_policy269 where id = 1 and enabled and cooldown_hours = 24 and recovery_per_day = 3) then 'OK' else 'FAIL' end
union all
select 'E269 closed list of recovery roads (password, link, oauth, reset, code)',
  case when public.recovery_road_ok269('password') and public.recovery_road_ok269('reset') and not public.recovery_road_ok269('normal') then 'OK' else 'FAIL' end
union all
select 'E269 vault tables: forced RLS and a RESTRICTIVE deny for client roles',
  case when (select count(*) from pg_class c where c.oid in ('public.passkey_only_policy269'::regclass, 'public.recovery_vault269'::regclass, 'public.recovery_passkeys_archive269'::regclass,
              'public.recovery_alerts269'::regclass, 'public.recovery_events269'::regclass) and c.relrowsecurity and c.relforcerowsecurity) = 5
        and (select count(*) from pg_policy p where p.polname like '%269_deny_clients' and not p.polpermissive) = 5 then 'OK' else 'FAIL' end
union all
select 'E269 walls ENABLE ALWAYS (vault, archive, alerts, ledger, policy) and the renewal trigger on passkeys',
  case when (select count(*) from pg_trigger g where g.tgenabled = 'A' and g.tgname in ('passkey_only_policy_wall269', 'passkey_only_policy_trunc269', 'recovery_vault269_wall',
              'recovery_vault269_trunc', 'recovery_passkeys_archive269_wall', 'recovery_passkeys_archive269_trunc', 'recovery_alerts269_wall', 'recovery_alerts269_trunc',
              'recovery_events_guard269', 'recovery_events_trunc269', 'recovery_passkey_renewed269')) = 11 then 'OK' else 'FAIL' end
union all
select 'E269 drift census is EMPTY', case when not exists (select 1 from public.recovery_drift269()) then 'OK' else 'FAIL' end
union all
select 'E269 every recovery ledger verifies with SHA-256 AND SHA-512',
  case when not exists (select 1 from (select distinct user_id from public.recovery_events269) u where (public.recovery_events_verify269(u.user_id) ->> 'ok')::boolean is not true) then 'OK' else 'FAIL' end
union all
select 'E269 every recovery has its alert, and every alert hash is the real hash of its text',
  case when not exists (select 1 from public.recovery_vault269 v where not exists (select 1 from public.recovery_alerts269 a where a.vault_id = v.id))
        and not exists (select 1 from public.recovery_alerts269 a where a.body_256 <> public.e269_h256(a.body) or a.body_512 <> public.e269_h512(a.body)) then 'OK' else 'FAIL' end
union all
select 'E269 no client role may read the vault or run an E269 door',
  case when not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname like '%269'
              and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute')))
        and not has_table_privilege('authenticated', 'public.recovery_vault269', 'select') then 'OK' else 'FAIL' end
union all
select 'E269 search_path pinned on every E269 function',
  case when not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and (p.proname like '%269' or p.proname like 'e269_%')
              and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')) then 'OK' else 'FAIL' end
union all
select 'E269 the cooldown wall is written into every installed sensitive door',
  case when not exists (select 1 from public.recovery_cooldown_doors269 d where not d.wired and d.note not like 'door not installed%') then 'OK' else 'FAIL' end
union all
select 'E269 info: doors not wired (empty when all are): ' || coalesce((select string_agg(d.door || ' = ' || d.note, '; ') from public.recovery_cooldown_doors269 d where not d.wired), 'none'), 'OK'
union all
select 'E269 info: E269 functions a client role may still run (empty when none): ' || coalesce((select string_agg(p.proname, ', ') from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname = 'public' and p.proname like '%269' and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))), 'none'), 'OK'
union all
select 'E269 DDL guard armed', case when exists (select 1 from pg_event_trigger where evtname = 'recovery_vault_guard269' and evtenabled <> 'D') then 'OK' else 'FAIL' end
union all
select 'E269 self-audit all true', case when (public.recovery_audit269() ->> 'all_ok')::boolean then 'OK' else 'FAIL' end
union all
select 'E269 install line on the E225 system ledger', case when exists (select 1 from public.org_system_ledger225 where kind = 'passkey.install' and subject = 'E269') then 'OK' else 'FAIL' end
union all
select 'E269 info: ' || public.recovery_counts269()::text || ' readiness ' || public.passkey_only_readiness269()::text, 'OK';
