
-- CHECK_E298: read only, one statement (the passkey first, the recovery link, the mails of billing@, AW-PASSKEY-FIRST)
select 'E298 no wall, right or door is open (drift is empty)' as check, case when not exists (select 1 from public.first_drift298()) then 'OK' else 'FAIL' end as result
union all select 'E295 and E297 stand as they were (drift is empty)', case when not exists (select 1 from public.one_drift297()) and not exists (select 1 from public.signup_drift295()) then 'OK' else 'FAIL' end
union all select 'E298 the guard is awake', case when (select count(*) from pg_event_trigger where evtname in ('first_ddl298', 'first_drop298') and evtenabled = 'A') = 2 then 'OK' else 'FAIL' end
union all select 'E298 an account needs a paid plan or an invitation', case when (select pay_first from public.first_policy298 where id = 1) then 'OK' else 'LOOK' end
union all select 'E298 a recovery needs the password and the link', case when (select link_first from public.first_policy298 where id = 1) then 'OK' else 'LOOK' end
union all select 'E298 the two mails of billing are on', case when (select mails from public.first_policy298 where id = 1) then 'OK' else 'LOOK' end
union all select 'E298 no key of a visitor who did not pay is kept', case when not exists (select 1 from public.first_keys298 where state <> 'held' and (credential_id is not null or public_key is not null)) then 'OK' else 'FAIL' end
union all select 'E298 every moved key belongs to an account with its plan', case when not exists (select 1 from public.first_keys298 k left join public.signup_flows295 f on f.id = k.flow where k.state = 'moved' and (f.joined_at is null or f.user_id is distinct from k.user_id)) then 'OK' else 'FAIL' end
union all select 'E298 no mail went out twice', case when not exists (select 1 from public.first_mails298 group by kind, flow, addr256 having count(*) > 1) then 'OK' else 'FAIL' end
union all select 'E298 the record verifies in SHA-256 and SHA-512', case when (public.first_verify298() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E298 no browser role may run a door', case when not exists (select 1 from pg_proc p, pg_roles r where p.pronamespace = 'public'::regnamespace and p.proname ~ '^first_[a-z_]*298$' and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'EXECUTE')) then 'OK' else 'FAIL' end
union all select 'E298 the engine can not change the switches', case when not has_function_privilege('service_role', 'public.first_set298(boolean, boolean, boolean, boolean)', 'EXECUTE') then 'OK' else 'FAIL' end
union all select 'E298 the install line stands in the system record', case when exists (select 1 from public.org_system_ledger225 where kind = 'passkeyfirst.install') then 'OK' else 'FAIL' end
union all select 'E297 the privacy page of today is on record (version 2027-01-01.1 or newer)', case when (public.agree_now297() #>> '{privacy,version}') >= '2027-01-01.1' and (public.agree_verify297() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'INFO E298 census: ' || public.first_census298()::text, 'INFO';
