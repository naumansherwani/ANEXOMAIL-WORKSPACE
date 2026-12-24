
-- E274 DANE PARKED FOR EVERY PACKAGE (awam, 24 Dec 2026), his final word
--   His words 24 Dec 2026 09:30 PKT: "FOUNDER/CHAIRMAN MERAA FINAL FAISLA HAI KE DANE (TLSA record) KABHI BHI ANEXOMAIL KA HISA NAHI BANYE GA BIG NO. YEH SIRF JAB
--   KHUD KA SERVER ANEXVIM JO KE SWITZERLAND KE BUNKER MAN PURCHASE HOHA TAB YEH DANE (TLSA record) INSTALL HOGA. YEH YEHI PE FOOTER PE HER JAGA PE DANE (TLSA record) KO REMOVE KERO."
-- WHAT IT DOES (MTA-STS, TLS reports, the mail lock button and device-bound enforce are NOT touched):
--   1) the package matrix of E273 (mail_trust_packages273) gets DANE 'none' for Business Pro, Business Premium and Business Max, through its ONE door
--      mail_trust_package_set273 (dry run first, then apply, cheapest first so the ladder holds), one ledger line per changed row on the E225 chain;
--   2) the second witness mail_trust_his_word273 says 'none' everywhere, so the E273 drift census and self-audit stay true;
--   3) a CHECK constraint on the matrix (dane = 'none') and an ENABLE ALWAYS wall trigger refuse DANE for any package from now on; only a NEW SQL written on
--      his own word (the Swiss server) may lift it; the E273 property proof now demands DANE false for every plan;
--   4) a census (mail_trust_dane_drift274), a self-audit, a DDL guard that refuses dropping the parking wall, a rolled-back selftest with refusals, an install line.
-- RULE 52: S = the engine doors are unchanged and stay signed (Ed25519 AND ML-DSA-65, HMAC, SHA-256 + SHA-512 seal); M = not applicable; L = this file.
-- E-SERIES-READ: E273 (the package matrix, its one door, the ladder, the second witness, the property proof, the DDL guard pattern), E225 (org_ledger_append225, SHA-256 AND
--   SHA-512 install line), E238 (package_seat_plan238, the package names), E266 (DDL guard of a walled table, event trigger pattern), E272 (selftest with check_function_bodies off).
-- SCHEMA-FIRST: mail_trust_packages273 (plan, rank, mta_sts, tls_rpt, dane, dbsc_enforce, pqc_lock, his_word, row_sha256, row_sha512), mail_trust_dane_seen273 (domain, dnssec_ok, tlsa_values).
-- ADVANCE-RESEARCH: [P10 mail trust] RFC 7672 (DANE for SMTP needs DNSSEC on the zone of the MX and a TLSA at _25._tcp.<mx>); without a DNS host that signs the zone and takes TLSA
--   records (Namecheap takes no TLSA) a published promise could not be kept, so it is parked in data, not only on the page.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E274.sql
-- IDEMPOTENT: run twice changes nothing; a second run writes no ledger line.

select set_config('anexo.e273_install', 'on', false);
select set_config('anexo.e274_install', 'on', false);
select set_config('check_function_bodies', 'off', false);

-- 0) PRE-CHECK ---------------------------------------------------------------------------------------------------------------------------------------
do $pre$
begin
  if to_regclass('public.mail_trust_packages273') is null or to_regprocedure('public.mail_trust_package_set273(text,boolean,boolean,text,boolean,boolean,text,boolean)') is null then
    raise exception 'E274: SQL E273 is not installed; run it first';
  end if;
end
$pre$;

-- 1) THE SECOND WITNESS: his word, DANE none everywhere ---------------------------------------------------------------------------------------------
create or replace function public.mail_trust_his_word273() returns table (plan text, rank integer, mta_sts boolean, tls_rpt boolean, dane text, dbsc_enforce boolean, pqc_lock boolean)
language sql immutable set search_path = pg_catalog as $f$
  values ('basic', 1, true, true, 'none', true, false), ('pro', 2, true, true, 'none', true, false), ('business', 3, true, true, 'none', true, false),
         ('business_pro', 4, true, true, 'none', true, false), ('business_premium', 5, true, true, 'none', true, true), ('business_max', 6, true, true, 'none', true, true)
$f$;

-- 2) THE MATRIX, THROUGH ITS ONE DOOR: dry run first, then apply, cheapest first (the ladder: a dearer package never gets less) ----------------------
do $apply$
declare r record; j jsonb; dry jsonb;
begin
  perform pg_advisory_xact_lock(hashtext('e274_dane_parked'));
  for r in select * from public.mail_trust_his_word273() order by rank loop
    dry := public.mail_trust_package_set273(r.plan, r.mta_sts, r.tls_rpt, r.dane, r.dbsc_enforce, r.pqc_lock,
             'His 24 Dec 2026 09:30 final word: DANE is never part of Anexomail until his own Swiss server', false);
    if not coalesce((dry ->> 'ok')::boolean, false) then raise exception 'E274: the dry run of % was refused (%)', r.plan, dry; end if;
    if coalesce((dry ->> 'changed')::boolean, false) then
      j := public.mail_trust_package_set273(r.plan, r.mta_sts, r.tls_rpt, r.dane, r.dbsc_enforce, r.pqc_lock,
             'His 24 Dec 2026 09:30 final word: DANE is never part of Anexomail until his own Swiss server', true);
      if not coalesce((j ->> 'ok')::boolean, false) then raise exception 'E274: the matrix refused % (%)', r.plan, j; end if;
    end if;
  end loop;
end
$apply$;

-- 3) THE PARKING WALLS: a CHECK constraint and an ENABLE ALWAYS trigger --------------------------------------------------------------------------------
do $ck$
begin
  if not exists (select 1 from pg_constraint where conname = 'mail_trust_packages274_dane_parked' and conrelid = 'public.mail_trust_packages273'::regclass) then
    alter table public.mail_trust_packages273 add constraint mail_trust_packages274_dane_parked check (dane = 'none') not valid;
    alter table public.mail_trust_packages273 validate constraint mail_trust_packages274_dane_parked;
  end if;
  alter table public.mail_trust_packages273 force row level security;
end
$ck$;

create or replace function public.mail_trust_dane_wall274() returns trigger language plpgsql set search_path = pg_catalog, public as $f$
begin
  if new.dane <> 'none' then
    raise exception 'E274 wall: DANE is parked for every package (his 24 Dec 2026 09:30 word); only a new SQL on his own word may lift it' using errcode = 'P0E74';
  end if;
  return new;
end
$f$;
do $tr$
begin
  if not exists (select 1 from pg_trigger where tgname = 'mail_trust_packages274_dane_wall' and tgrelid = 'public.mail_trust_packages273'::regclass) then
    create trigger mail_trust_packages274_dane_wall before insert or update on public.mail_trust_packages273 for each row execute function public.mail_trust_dane_wall274();
  end if;
  alter table public.mail_trust_packages273 enable always trigger mail_trust_packages274_dane_wall;
end
$tr$;

-- 4) THE E273 PROPERTY PROOF, now demanding DANE false for every plan (every other case word for word) -------------------------------------------------
create or replace function public.mail_trust_property273() returns jsonb language plpgsql stable security definer set search_path = pg_catalog, public as $f$
declare bad integer := 0; cases integer := 0; m text; a integer; txt text;
begin
  foreach m in array array['testing', 'enforce', 'none', 'Enforce', 'off', ''] loop
    foreach a in array array[0, 86399, 86400, 604800, 31557600, 31557601] loop
      cases := cases + 1;
      txt := public.mail_trust_policy_text273(m, a);
      if (m in ('testing', 'enforce', 'none') and a between 86400 and 31557600) <> (txt is not null) then bad := bad + 1; end if;
      if txt is not null and (txt !~ '^version: STSv1\r\nmode: ' or position('mx: mail.anexomail.com' in txt) = 0 or public.mail_trust_policy_id273(txt) !~ '^[0-9a-f]{20}$') then bad := bad + 1; end if;
    end loop;
  end loop;
  foreach m in array array['basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max', 'trial', ''] loop
    cases := cases + 1;
    if public.mail_trust_dane_plan_ok273(m) then bad := bad + 1; end if;   -- E274: DANE is parked for every package (his 24 Dec 2026 09:30 word)
    if public.mail_trust_dane_plan_ok273(m) and not public.mail_trust_sts_plan_ok273(m) then bad := bad + 1; end if;   -- DANE is never sold without MTA-STS
    if public.mail_trust_pqc_lock_ok273(m) <> (m in ('business_premium', 'business_max')) then bad := bad + 1; end if;      -- the lock button: Premium and Max only
    if public.mail_trust_sts_plan_ok273(m) <> (m in ('basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max')) then bad := bad + 1; end if;
  end loop;
  -- the device-bound decision over all 16 inputs: a refusal needs bound AND armed AND no matching cookie; nothing else ever refuses
  for a in 0..15 loop
    cases := cases + 1;
    if (public.dbsc_enforce_verdict273((a & 1) > 0, (a & 2) > 0, (a & 4) > 0, (a & 8) > 0) like 'refuse:%') <> ((a & 1) > 0 and (a & 8) > 0 and (a & 2) = 0) then bad := bad + 1; end if;
  end loop;
  return jsonb_build_object('cases', cases, 'bad', bad);
end
$f$;

-- 5) CENSUS AND SELF-AUDIT ---------------------------------------------------------------------------------------------------------------------------------
create or replace function public.mail_trust_dane_drift274() returns table (item text) language sql stable security definer set search_path = pg_catalog, public as $f$
  select 'package ' || c.plan || ' still carries DANE ' || c.dane from public.mail_trust_packages273 c where c.dane <> 'none'
  union all
  select 'the parking constraint is missing' where not exists (select 1 from pg_constraint where conname = 'mail_trust_packages274_dane_parked' and convalidated)
  union all
  select 'the parking wall is missing or not ENABLE ALWAYS' where not exists (select 1 from pg_trigger where tgname = 'mail_trust_packages274_dane_wall' and tgenabled = 'A')
  union all
  select 'plan ' || p || ': the DANE gate still says yes' from unnest(array['basic', 'pro', 'business', 'business_pro', 'business_premium', 'business_max']) p where public.mail_trust_dane_plan_ok273(p)
$f$;

create or replace function public.mail_trust_dane_audit274() returns jsonb language sql stable security definer set search_path = pg_catalog, public as $f$
  select jsonb_build_object('all_ok', not exists (select 1 from public.mail_trust_dane_drift274()) and (public.mail_trust_property273() ->> 'bad')::int = 0
           and not exists (select 1 from public.mail_trust_drift273()),
         'drift', coalesce((select jsonb_agg(item) from public.mail_trust_dane_drift274()), '[]'::jsonb), 'property', public.mail_trust_property273())
$f$;

-- 6) DDL GUARD: the parking wall is never dropped or switched off without a new SQL ---------------------------------------------------------------------
create or replace function public.mail_trust_dane_guard274() returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $f$
declare o record; v text;
begin
  if coalesce(current_setting('anexo.e274_install', true), '') = 'on' or coalesce(current_setting('anexo.e273_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for o in select * from pg_event_trigger_dropped_objects() loop
      if o.object_identity ~ '(mail_trust_packages274_dane_parked|mail_trust_packages274_dane_wall|mail_trust_dane_wall274|mail_trust_dane_drift274|mail_trust_dane_audit274)' then
        raise exception 'E274 guard: % parks DANE (his 24 Dec 2026 09:30 word) and is never dropped', o.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  select string_agg(d.item, '; ') into v from public.mail_trust_dane_drift274() d;
  if v is not null then raise exception 'E274 guard: this statement would lift the DANE parking (%); it is refused', v using errcode = '42501'; end if;
end
$f$;
do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'mail_trust_dane_ddl274') then
      create event trigger mail_trust_dane_ddl274 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'DROP TRIGGER') execute function public.mail_trust_dane_guard274();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'mail_trust_dane_ddl274_drop') then
      create event trigger mail_trust_dane_ddl274_drop on sql_drop execute function public.mail_trust_dane_guard274();
    end if;
  exception when insufficient_privilege then
    raise notice 'E274: the database owner may not make event triggers here; the constraint and the wall stand without the DDL guard';
  end;
end
$et$;

-- 7) RIGHTS ------------------------------------------------------------------------------------------------------------------------------------------------
do $acl$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^mail_trust_.*27[34]$' loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
  end loop;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    revoke all on function public.mail_trust_dane_drift274() from service_role;
    grant execute on function public.mail_trust_dane_drift274() to service_role;
    grant execute on function public.mail_trust_dane_audit274() to service_role;
  end if;
end
$acl$;

-- 8) SELFTEST (rolled back with P0E74; refusals included) ------------------------------------------------------------------------------------------------
create or replace function pg_temp.e274_ok(b boolean, what text) returns void language plpgsql as $f$
begin
  if not coalesce(b, false) then raise exception 'E274 selftest failed: %', what; end if;
end
$f$;
do $st$
declare j jsonb; refused boolean;
begin
  begin
    perform pg_temp.e274_ok(not exists (select 1 from public.mail_trust_packages273 where dane <> 'none'), 'every package carries DANE none');
    perform pg_temp.e274_ok((select count(*) from public.mail_trust_packages273) = 6, 'all six packages are in the matrix');
    perform pg_temp.e274_ok(not public.mail_trust_dane_plan_ok273('business_max') and not public.mail_trust_dane_plan_ok273('business_pro'), 'the DANE gate says no for Max and Business Pro');
    perform pg_temp.e274_ok(public.mail_trust_dane_level273('business_max') = 'none', 'the DANE level of Max is none');
    perform pg_temp.e274_ok(public.mail_trust_sts_plan_ok273('basic') and public.mail_trust_sts_plan_ok273('business_max'), 'MTA-STS stays for every package');
    perform pg_temp.e274_ok(public.mail_trust_pqc_lock_ok273('business_max') and not public.mail_trust_pqc_lock_ok273('business_pro'), 'the mail lock button stays Premium and Max only');
    perform pg_temp.e274_ok((public.mail_trust_property273() ->> 'bad')::int = 0, 'the property proof passes with DANE parked');
    perform pg_temp.e274_ok(not exists (select 1 from public.mail_trust_dane_drift274()), 'the DANE drift census is empty');
    perform pg_temp.e274_ok(not exists (select 1 from public.mail_trust_drift273()), 'the E273 drift census is still empty');
    perform pg_temp.e274_ok((public.mail_trust_dane_audit274() ->> 'all_ok')::boolean, 'the self-audit is all true');
    -- REFUSAL 1: the one door may not sell DANE again
    j := public.mail_trust_package_set273('business_max', true, true, 'automatic', true, true, 'REFUSAL probe: DANE again must be refused', true);
    raise exception 'E274 selftest failed: no refusal (the door sold DANE again: %)', j;
  exception when sqlstate 'P0E74' or check_violation then null;
  end;
  begin
    -- REFUSAL 2: a direct write with the door switch on is still stopped by the parking wall
    perform set_config('anexo.e273_matrix_door', 'on', true);
    update public.mail_trust_packages273 set dane = 'assisted' where plan = 'business_pro';
    raise exception 'E274 selftest failed: no refusal (a direct write set DANE)';
  exception when sqlstate 'P0E74' or check_violation then perform set_config('anexo.e273_matrix_door', '', true);
  end;
  refused := true;
  perform pg_temp.e274_ok(refused, 'both refusals held');
  raise exception using errcode = 'P0E74', message = 'E274 selftest passed (rolled back)';
exception when sqlstate 'P0E74' then
  if sqlerrm <> 'E274 selftest passed (rolled back)' then raise; end if;
  raise notice 'E274 selftest passed';
end
$st$;

-- 9) INSTALL LINE (SHA-256 AND SHA-512 of the matrix as it now stands) -----------------------------------------------------------------------------------
do $led$
declare m text;
begin
  m := (select string_agg(plan || '|' || dane, ',' order by rank) from public.mail_trust_packages273);
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is not null
     and not exists (select 1 from public.org_system_ledger225 where kind = 'dane.parked274' and payload ->> 'matrix256' = encode(sha256(convert_to(m, 'UTF8')), 'hex')) then
    perform public.org_ledger_append225('dane.parked274', 'E274', jsonb_build_object('what', 'DANE parked for every package (his 24 Dec 2026 09:30 word)',
      'matrix256', encode(sha256(convert_to(m, 'UTF8')), 'hex'), 'matrix512', encode(sha512(convert_to(m, 'UTF8')), 'hex')));
  end if;
end
$led$;

select set_config('anexo.e274_install', '', false);
select set_config('anexo.e273_install', '', false);
