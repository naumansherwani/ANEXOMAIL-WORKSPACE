
-- CHECK_E299: read only, one statement (a block that is fair, AW-FAIR-BLOCKS)
select 'E299 no wall, right or door is open (drift is empty)' as check, case when not exists (select 1 from public.fair_drift299()) then 'OK' else 'FAIL' end as result
union all select 'E297 and E298 stand as they were (drift is empty)', case when not exists (select 1 from public.one_drift297()) and not exists (select 1 from public.first_drift298()) then 'OK' else 'FAIL' end
union all select 'E299 the guard is awake', case when (select count(*) from pg_event_trigger where evtname in ('fair_ddl299', 'fair_drop299') and evtenabled = 'A') = 2 then 'OK' else 'FAIL' end
union all select 'E299 every block that stands can be appealed', case when not exists (select 1 from public.identity_bans where lifted_at is null and not appealable) then 'OK' else 'FAIL' end
union all select 'E299 no block without an end stands without written evidence', case when not exists (select 1 from public.identity_bans b where b.lifted_at is null and b.expires_at is null and not public.fair_proven299(b.source_ref, b.banned_at)) then 'OK' else 'FAIL' end
union all select 'E299 no account is deleted while its appeal waits', case when not exists (select 1 from public.account_integrity i where i.state = 'blocked' and i.purge_after is not null and i.purged_at is null and public.fair_waits299(i.user_id)) then 'OK' else 'FAIL' end
union all select 'E299 a person on hold can ask for a review', case when exists (select 1 from pg_proc where oid = to_regprocedure('public.identity_signup_appeal_open(text,text,text,text,text,text,text,text)') and prosrc like '%h.state in (''pending'', ''rejected'')%') then 'OK' else 'FAIL' end
union all select 'E299 the reminder of the last day comes for every time to download', case when exists (select 1 from pg_proc where oid = to_regprocedure('public.account_integrity_notice_claim(integer)') and prosrc like '%fair299%') then 'OK' else 'FAIL' end
union all select 'E299 evidence carries both hashes', case when not exists (select 1 from public.fair_evidence299 where e256 <> encode(sha256(convert_to(evidence, 'UTF8')), 'hex') or e512 <> encode(sha512(convert_to(evidence, 'UTF8')), 'hex')) then 'OK' else 'FAIL' end
union all select 'E299 the record verifies in SHA-256 and SHA-512', case when (public.fair_verify299() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'E299 no browser role may run a door', case when not exists (select 1 from pg_proc p, pg_roles r where p.pronamespace = 'public'::regnamespace and p.proname ~ '^fair_[a-z_]*299$' and r.rolname in ('anon', 'authenticated') and has_function_privilege(r.oid, p.oid, 'EXECUTE')) then 'OK' else 'FAIL' end
union all select 'E299 no mail went out twice', case when not exists (select 1 from public.fair_mails299 group by kind, account, step having count(*) > 1) then 'OK' else 'FAIL' end
union all select 'E299 the install line stands in the system record', case when exists (select 1 from public.org_system_ledger225 where kind = 'fairblocks.install') then 'OK' else 'FAIL' end
union all select 'E297 the privacy page of today is on record (version 2027-01-01.3 or newer)', case when (public.agree_now297() #>> '{privacy,version}') >= '2027-01-01.3' and (public.agree_verify297() ->> 'ok')::boolean then 'OK' else 'FAIL' end
union all select 'INFO E299 census: ' || public.fair_census299()::text, 'INFO';
