
-- E301 A TEST ACCOUNT SIGNS IN THE WAY EVERY CUSTOMER DOES (awam, every package, phase AW-SIGNIN-ONE-BUTTON, order row 3c.3d-6)
--   list docs/claude/AW-SIGNIN-ONE-BUTTON-FEATURE-CHECKLIST-01JAN.md SB-1 to SB-6
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E301.sql
-- HIS WORD 1 Jan 2027 11:02: "saray test accounts ko bhi awam walay system pe le jao ... test account aur awam ko alag rakho ... TEST ACCOUNT KO HUM BINA PASSWORD KE USE KARAY GAY LEKIN YEH PASS BAANA PARAY GA".
-- PLAIN FILE (docs/claude/SQL-PLAIN-FILE-LAW-30DEC.md): pasted once, run once. A lock is asked for at most 2 seconds and asked again.
-- SCHEMA-FIRST: read before writing: test_accounts, webauthn_credentials, recovery_vault269, passkey_only_policy269, org_system_ledger225.
-- E-SERIES-READ: E76 (the register of test accounts stays the one list that keeps them apart), E269 (the passkey rule; only its question "which class is this account" is answered anew),
--   E297 and E298 (pay first and one person one account: a test account stays outside these two), E225 (install line), E300 (no browser holds a door)
-- ADVANCE-RESEARCH: [AW-SIGNIN-ONE-BUTTON] none new; the pages on passkeys read for E298 (AW-PASSKEY-FIRST) carry this rule as well.
-- BEFORE: a registered test account was outside the passkey rule for ever, so he never saw what a customer sees, and the page (passkey first) and the database (password) told him two different things.
-- NOT TOUCHED: no account, no password, no passkey, no row of a customer. The founder stays outside the awam rule. Idempotent.

do $sw$ begin
  perform set_config('client_min_messages', 'warning', false);
  perform set_config('lock_timeout', '2s', false);
  perform set_config('statement_timeout', '5min', false);
  if to_regprocedure('public.signin_mode269(uuid,text)') is null or to_regprocedure('public.account_class(text)') is null then raise exception 'E301 comes after E76 and E269; nothing was changed'; end if;
end $sw$;
create or replace function pg_temp.e301_ddl(p text) returns void language plpgsql as $h$
begin
  for i in 1..60 loop
    begin execute p; return;
    exception when others then
      if (sqlerrm not like '%tuple concurrently updated%' and sqlstate not in ('40P01', '55P03')) or i = 60 then raise exception 'E301 step refused: % -- because: %', left(p, 120), sqlerrm using errcode = sqlstate; end if;
      perform pg_sleep(0.3);
    end;
  end loop;
end $h$;

-- 1) THE SWITCH, as data: true = a test account lives by the rule of every customer ------------------------------------------------------------------------------------------------
select pg_temp.e301_ddl($d$ create table if not exists public.test_way301 (id int primary key check (id = 1), as_customer boolean not null, at timestamptz not null default now()) $d$);
select pg_temp.e301_ddl('alter table public.test_way301 enable row level security');
select pg_temp.e301_ddl('alter table public.test_way301 force row level security');
insert into public.test_way301 (id, as_customer) values (1, true) on conflict (id) do nothing;

-- 2) THE ONE QUESTION OF E269, answered anew. The register (E76) is not asked to forget anybody: account_class still says 'test', the lists stay apart ------------------------------------
select pg_temp.e301_ddl($d$
create or replace function public.account_class269(p_user uuid, p_email text) returns text
language plpgsql stable security definer set search_path = public, auth, pg_temp as $f$
declare e text := lower(btrim(coalesce(p_email, ''))); c text;
begin
  if e = '' then select lower(u.email) into e from auth.users u where u.id = p_user; end if;
  c := coalesce(public.account_class(e), 'real');
  if c = 'test' and coalesce((select w.as_customer from public.test_way301 w where w.id = 1), true) then return 'real'; end if; -- E301
  return c;
exception when others then
  -- the class can not be read: the strict rule applies (never a silent exemption)
  return 'real';
end $f$ $d$);

-- 3) WHO STANDS WHERE (numbers and states only, for the engine and the Hub look) -------------------------------------------------------------------------------------------------------
select pg_temp.e301_ddl($d$
create or replace function public.test_way_look301() returns table (email text, keys int, way text) language sql stable security definer set search_path = public, auth, pg_temp as $f$
  select t.email, (select count(*)::int from public.webauthn_credentials w where w.user_id = u.id), public.signin_mode269(u.id, null) ->> 'mode'
  from public.test_accounts t join auth.users u on lower(u.email) = t.email order by 1 $f$ $d$);
select pg_temp.e301_ddl($d$
create or replace function public.test_way_set301(p_as_customer boolean) returns jsonb language plpgsql security definer set search_path = public, pg_temp as $f$
declare was boolean;
begin
  if p_as_customer is null then return jsonb_build_object('ok', false, 'error', 'wrong_form'); end if;
  perform pg_advisory_xact_lock(hashtextextended('test_way301', 0));
  select as_customer into was from public.test_way301 where id = 1;
  if was is not distinct from p_as_customer then return jsonb_build_object('ok', true, 'unchanged', true); end if;
  update public.test_way301 set as_customer = p_as_customer, at = now() where id = 1;
  perform public.org_ledger_append225('testway.set', 'E301', jsonb_build_object('was', was, 'now', p_as_customer));
  return jsonb_build_object('ok', true);
end $f$ $d$);
select pg_temp.e301_ddl($d$
create or replace function public.test_way_drift301() returns setof text language sql stable security definer set search_path = public, pg_catalog, pg_temp as $f$
  select 'the switch is missing' where not exists (select 1 from public.test_way301 where id = 1)
  union all select 'an older file put the old answer of account_class269 back' where not exists (select 1 from pg_proc p where p.oid = 'public.account_class269(uuid,text)'::regprocedure and position('test_way301' in p.prosrc) > 0)
  union all select 'row security is not forced' where not (select relrowsecurity and relforcerowsecurity from pg_class where oid = 'public.test_way301'::regclass)
  union all select 'a browser holds a door: ' || p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname ~ '301$' and has_function_privilege('authenticated', p.oid, 'execute') $f$ $d$);

-- 4) THE RIGHTS: the engine reads; only the owner of the database turns the switch --------------------------------------------------------------------------------------------------
select pg_temp.e301_ddl('revoke all on table public.test_way301 from public, anon, authenticated, service_role');
select pg_temp.e301_ddl('revoke all on function public.account_class269(uuid, text), public.test_way_look301(), public.test_way_set301(boolean), public.test_way_drift301() from public, anon, authenticated, service_role');
select pg_temp.e301_ddl('grant execute on function public.account_class269(uuid, text), public.test_way_look301(), public.test_way_drift301() to service_role');

-- 5) THE TEST, with made-up people who are rolled back ---------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e301_ok(p boolean, w text) returns void language plpgsql as $$ begin if p is not true then raise exception 'E301 selftest failed: %', w; end if; end $$;
do $t$ declare t uuid := gen_random_uuid(); r uuid := gen_random_uuid(); m jsonb; was boolean; refused boolean := false;
begin
  select as_customer into was from public.test_way301 where id = 1;
  begin
    insert into public.test_accounts (email) values ('e301.selftest.test@example.invalid');
    insert into auth.users (id, email, created_at, last_sign_in_at) values (t, 'e301.selftest.test@example.invalid', now(), now()), (r, 'e301.selftest@example.invalid', now(), now());
    perform public.test_way_set301(true);
    perform pg_temp.e301_ok(public.account_class('e301.selftest.test@example.invalid') = 'test', 'the register still knows a test account');
    perform pg_temp.e301_ok(public.is_registered_test_account('e301.selftest.test@example.invalid'), 'the lists stay apart');
    perform pg_temp.e301_ok(not public.is_registered_test_account('e301.selftest@example.invalid'), 'a customer is not a test account');
    perform pg_temp.e301_ok(public.signin_mode269(t, null) ->> 'mode' = 'password_ok', 'without a passkey a test account may come in once and make one');
    perform pg_temp.e301_ok(public.signin_mode269(r, null) ->> 'mode' = 'password_ok', 'a customer the same');
    perform pg_temp.e301_ok(public.signin_mode_pure269(public.account_class269(t, null), 1, true, true) = 'passkey_only', 'with a passkey it lives by the passkey');
    perform pg_temp.e301_ok(public.signin_mode_pure269(public.account_class269(r, null), 1, true, true) = 'passkey_only', 'a customer the same');
    if to_regprocedure('public.one_exempt297(text)') is not null then
      perform pg_temp.e301_ok(public.one_exempt297('e301.selftest.test@example.invalid'), 'a test account still pays nothing and is not counted as a second account');
    end if;
    perform pg_temp.e301_ok((public.test_way_set301(null) ->> 'ok')::boolean is false, 'an empty switch is refused');
    perform public.test_way_set301(false);
    perform pg_temp.e301_ok(public.signin_mode269(t, null) ->> 'mode' = 'exempt', 'the switch gives the old way back');
    perform pg_temp.e301_ok(public.signin_mode269(r, null) ->> 'mode' = 'password_ok', 'the switch never touches a customer');
    raise exception 'E301 roll back the made-up people';
  exception when raise_exception then if sqlerrm <> 'E301 roll back the made-up people' then raise; end if;
  end;
  perform pg_temp.e301_ok(not exists (select 1 from public.test_accounts where email like 'e301.selftest%') and (select as_customer from public.test_way301 where id = 1) is not distinct from was, 'nothing of the test is left');
  begin
    set local role service_role; perform public.test_way_set301(false);
  exception when insufficient_privilege then refused := true; end;
  reset role;
  perform pg_temp.e301_ok(refused, 'REFUSED: the engine can not turn the switch');
  perform pg_temp.e301_ok(not exists (select 1 from public.test_way_drift301()), 'drift is empty');
end $t$;

-- the hash is taken without the line ends of the database editor (\r), so the server line and the editor write the same one
do $line$ declare t text := (select replace(p.prosrc, E'\r', '') from pg_proc p where p.oid = 'public.account_class269(uuid,text)'::regprocedure); h text := encode(sha256(convert_to(t, 'UTF8')), 'hex'); h5 text := encode(sha512(convert_to(t, 'UTF8')), 'hex');
begin
  if not exists (select 1 from public.org_system_ledger225 where kind = 'testway.install' and payload ->> 'sha256' = h) then
    perform public.org_ledger_append225('testway.install', 'E301', jsonb_build_object('sha256', h, 'sha512', h5));
  end if;
end $line$;
select 'E301 installed' as done, (select count(*) from public.test_way_look301()) as test_accounts, (select count(*) from public.test_way_look301() where way = 'exempt') as still_outside;
