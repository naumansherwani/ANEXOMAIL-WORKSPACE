
-- CHECK_E262 (only reads): the post-quantum mail lock (RFC 9980) of Business Premium and Business Max. Every row must say true.
select 'E262 the two tables exist' as check, to_regclass('public.pqc_lock_ledger262') is not null and to_regclass('public.pqc_lock_settings262') is not null as ok
union all select 'E262 the wall census is empty (rights, forced RLS, deny policies, ENABLE ALWAYS walls, the door bodies, the two policies apart)', not exists (select 1 from public.pqc_lock_wall_drift262())
union all select 'E262 the lock ledger verifies with SHA-256 AND SHA-512 (every company chain)', (public.pqc_lock_verify262(null) ->> 'ok')::boolean
union all select 'E262 the drift census is empty (chain, settings, every lock used a key the log has)', not exists (select 1 from public.pqc_lock_drift262())
union all select 'E262 the self-audit: every invariant true', (select bool_and(a.ok) from public.pqc_lock_audit262() a)
union all select 'E262 PREMIUM has its own lock policy (keys at most 120 seconds old) and it never names Max', (public.pqc_lock_policy_premium262() ->> 'plan_life_s')::int = 120
  and public.pqc_lock_policy_premium262()::text not like '%business_max%'
union all select 'E262 MAX has its own lock policy (keys at most 30 seconds old) and it never names Premium', (public.pqc_lock_policy_max262() ->> 'plan_life_s')::int = 30
  and public.pqc_lock_policy_max262()::text not like '%business_premium%'
union all select 'E262 a company without Premium or Max gets no lock policy', public.pqc_lock_policy262('00000000-0000-0000-0000-000000000001') is null
union all select 'E262 a stranger can not plan a lock (refusal as data)', public.pqc_lock_plan262('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002', array['nobody@example.com']) ->> 'reason' in ('not_allowed', 'off')
union all select 'E262 a stranger can not record a lock (refusal as data)', public.pqc_lock_record262('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000002', '[]'::jsonb, 0, repeat('a', 64), repeat('b', 128), 1, array[35]::smallint[]) ->> 'reason' in ('not_allowed', 'off')
union all select 'E262 the record door asks every key again this second and refuses old keys', (select p.prosrc like '%pqc_key_still261%' and p.prosrc like '%plan_old%' from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.proname = 'pqc_lock_record262')
union all select 'E262 only the three modes exist', public.pqc_lock_mode_ok262('off') and public.pqc_lock_mode_ok262('when_every_key') and public.pqc_lock_mode_ok262('always') and not public.pqc_lock_mode_ok262('maybe')
union all select 'E262 no address is written in any line of the lock ledger', not exists (select 1 from public.pqc_lock_ledger262 l where public.pqc_lock_text262(l) like '%@%')
union all select 'E262 E261 and E260 still answer as before (their own checks hold)', not exists (select 1 from public.pqc_wall_drift261()) and not exists (select 1 from public.pqc_wall_drift260())
union all select 'E262 the DDL guard stands (two event triggers, enabled)', (select count(*) from pg_event_trigger where evtname in ('pqc_lock_ddl262', 'pqc_lock_ddl262_drop') and evtenabled <> 'D') = 2
union all select 'E262 the install line is on the E225 system ledger', exists (select 1 from public.org_system_ledger225 l where l.kind = 'pqc.lock.install')
union all select 'E262 always means always: the send wall stands on every mail table here, ENABLE ALWAYS', not exists (select 1 from (values ('mail_messages'), ('mail_scheduled')) v(t)
  where to_regclass('public.' || v.t) is not null and not exists (select 1 from pg_trigger g where g.tgrelid = to_regclass('public.' || v.t) and g.tgname = 'pqc_lock_send_wall262' and g.tgenabled = 'A'))
union all select 'E262 the send gate refuses a plain body, words around a locked block, and reads one locked block', public.pqc_lock_dearmor262('plain words') is null
  and public.pqc_lock_dearmor262(E'x\n-----BEGIN PGP MESSAGE-----\n\nYWJj\n-----END PGP MESSAGE-----') is null and public.pqc_lock_dearmor262(E'-----BEGIN PGP MESSAGE-----\n\nYWJj\n-----END PGP MESSAGE-----\n') = '\x616263'::bytea
union all select 'E262 a company that did not choose always is untouched by the gate (answer as data)', public.pqc_lock_send_check262('00000000-0000-0000-0000-000000000001', null, 'plain', null, array['nobody@example.com'], false, null) = jsonb_build_object('ok', true, 'must', false)
union all select 'E262 only the service role may ask the send gate; no client role', has_function_privilege('service_role', 'public.pqc_lock_send_gate262(uuid,uuid,text,text,text[],boolean,integer)', 'execute')
  and not has_function_privilege('authenticated', 'public.pqc_lock_send_gate262(uuid,uuid,text,text,text[],boolean,integer)', 'execute') and not has_function_privilege('anon', 'public.pqc_lock_send_gate262(uuid,uuid,text,text,text[],boolean,integer)', 'execute')
union all select 'E262 every function of E262 has its search_path pinned (the E65 rule)', not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.proname ~ '^pqc_lock_.*262$' and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%'));
