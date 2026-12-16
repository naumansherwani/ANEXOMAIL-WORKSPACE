
-- E244 PERSONAL WORKSPACE KIND RETIRED AT THE DATABASE: NO NEW ACCOUNT IS EVER STAMPED PERSONAL, BASIC AND PRO TAKE THE BUSINESS WAY
--   (awam, phase BL-AWAM-BPS under the original P9 AW-ONB line, no new number; 16 Dec 2026; his words 2 Nov 2026: PERSONAL PACKAGES ARE RETIRED, A NEW ACCOUNT ALWAYS GOES TO
--   THE COMPANY STEP, ONLY AN ACCOUNT THAT WAS ALREADY PERSONAL KEEPS ITS PATH; 16 Dec 04:00: PERSONAL KIND WALAY BASIC AUR PRO BHI BUSINESS WALAY RAASTAY PAR; 16 Dec 05:08:
--   BASIC KO PEHLE PERFECT BANANA HAI, JO VAADA HAI USE KE EK EK WORD MATCH KERNA HAI; 16 Dec 05:11: JITNE BHI LOOPHOLE HAIN ROOT SE AUTOFIX KERO, OLD SQL READ KERO, PHIR DUNIYA
--   KA ADVANCE SQL LIKHO, OLD SQL KA REFRENCE LIKHO BEECH MAIN).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E244.sql
-- SCHEMA-FIRST: read before writing: the live snapshot of 8 Dec 2026: public.account_profiles (user_id PK, email, legal_name, display_name NOT NULL in the live table, preferences
--   jsonb, onboarded, updated_at); preferences.workspace_kind is the STORED kind ('personal' | 'business' | absent). Our own Rust reads it in server/rust/authx_glue.rs (session,
--   resolve_account_kind) and writes it in server/rust/wsx_glue.rs (stamp_kind: workspace.personal stamps 'personal', workspace.organisations stamps 'business'); the founder
--   billing door server/routes/billing-sync.ts accountKindFor reads it and REFUSES a plan change for a stored personal account (convert_to_business_first). auth.users (id, email,
--   created_at), public.trial_accounts (user_id, plan, status), public.organisations (id, owner_id, slug; a personal workspace has slug personal-<uid>).
-- THE LOOPHOLE (found 16 Dec 2026 by reading the code, written in docs/claude/AWAM-BASIC-PRO-SKIN-CHECKLIST-16DEC.md BPS-21..25): when nothing was stored, the session GUESSED the
--   kind from the plan (basic and pro = personal); the sign-in, claim and onboarding screens used that guess and called workspace.personal, which then STORED personal for good. So every
--   new Basic and Pro buyer became personal: no Domains page (the Basic card promise "Bring your own company domain (1 domain)" broken), a plan change refused by billing, and an
--   unstamped Pro account given Business Pro power it never paid for. Fixed in three layers: the browser (src/lib/workspace-kind-route.ts), the Rust guess and door
--   (authx_core.rs, wsx_core.rs, wsx_glue.rs) and this file, the database wall, so no future writer (an old Bun route, a script, a forgotten seed) can bring it back.
-- ADVANCE-RESEARCH: no new web search for this file: the rule is his own word (2 Nov 2026 retirement, 16 Dec 2026 Basic and Pro follow the Business way). The way it is enforced
--   follows the repo's own proven pattern (E240: a pure rule proved over its whole truth table, a BEFORE wall that refuses as an error with its own SQLSTATE, an AFTER ledger line,
--   ENABLE ALWAYS so session_replication_role replica does not bypass it, a DDL guard). NOT APPLIED, TOLD: converting the accounts that are ALREADY stored personal: that changes real
--   customers' data, so this file only COUNTS them (workspace_kind_drift244) and the change waits for his word after the read-only look (personal-kind-look.sh).
-- RULE 52: S = every real change of a stored kind is one line on the E225 governance chain (org_ledger_append225, SHA-256 AND SHA-512 double chain checked when written, its head
--   signed Ed25519 AND ML-DSA-65 by the Rust signer), the user only as the SHA-256 of the id, never an address; the install line carries the SHA-256 AND SHA-512 of the bodies;
--   M = not applicable; L = BEFORE wall ENABLE ALWAYS, AFTER ledger ENABLE ALWAYS, DDL guard, drift census, rolled-back selftest with refusals.
-- E-SERIES-READ: E20 (personal plan pending: has_chosen_plan, a personal account without a plan; taken: never a fake label, the census below reads the plan from trial_accounts),
--   E76 (account_class: one email = one class; taken: the census counts real customers apart and names only the class, never an address), E222 (the money wall pattern; taken: a wall
--   on the table itself so no writer can bypass it, ENABLE ALWAYS), E225 (org_ledger_append225 + org_system_ledger225: taken for the change lines and the install line), E240
--   (class change wall: a pure rule with a whole truth table proved in the selftest and again in the DDL guard, a BEFORE guard with its own SQLSTATE, an AFTER ledger trigger, an install
--   switch so the file can repair its own walls with the guard armed; taken word for word as the pattern), E242 (refusals in plain words; taken: the refusal message tells the
--   writer the company way), and the older phase65_account_kind.sql (it stamped the first known buyers personal or business by hand in Oct 2026: those legacy personal rows keep
--   their kind: this file never rewrites a stored personal, it only refuses a NEW one).

set search_path = public, extensions, pg_temp;
select set_config('anexo.e244_install', 'on', false);

-- 0. what this file needs (stops with one plain line, nothing changed)
do $pre$
begin
  if to_regclass('public.account_profiles') is null then raise exception 'E244: public.account_profiles is missing; nothing was changed'; end if;
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise exception 'E244: E225 is missing (org_ledger_append225); nothing was changed'; end if;
  if to_regprocedure('public.account_class(text)') is null then raise exception 'E244: E76 is missing (account_class); nothing was changed'; end if;
end $pre$;

-- 1. the pure rule (E240 pattern): the stored kind read from preferences, and which change is allowed
create or replace function public.workspace_kind_of244(_prefs jsonb)
returns text language sql immutable parallel safe set search_path = pg_catalog as $$
  select case lower(btrim(coalesce(_prefs->>'workspace_kind', '')))
           when 'personal' then 'personal' when 'business' then 'business' else 'none' end
$$;

-- A NEW personal is refused (personal packages retired 2 Nov 2026); an account already personal stays personal or converts to business; business never goes back to personal;
-- every other change (none to business, none to none, business to business) is allowed.
create or replace function public.workspace_kind_change_ok244(_old text, _new text)
returns boolean language sql immutable parallel safe set search_path = pg_catalog as $$
  select case when coalesce(_new, 'none') = 'personal' then coalesce(_old, 'none') = 'personal' else true end
$$;
revoke all on function public.workspace_kind_of244(jsonb) from public, anon, authenticated;
revoke all on function public.workspace_kind_change_ok244(text, text) from public, anon, authenticated;

-- 2. the wall: BEFORE insert or a change of preferences on account_profiles; a refused change is an error with its own SQLSTATE (P0E44), so the writer is told plainly
create or replace function public.workspace_kind_guard244()
returns trigger language plpgsql security definer set search_path = public, pg_temp as $$
declare o text := 'none'; n text;
begin
  n := public.workspace_kind_of244(new.preferences);
  if tg_op = 'UPDATE' then o := public.workspace_kind_of244(old.preferences); end if;
  if not public.workspace_kind_change_ok244(o, n) then
    raise exception 'personal_retired: personal workspaces are no longer offered; continue with your company workspace'
      using errcode = 'P0E44', hint = 'E244: a NEW personal workspace kind is refused (his word 2 Nov 2026); an account that is already personal keeps its kind';
  end if;
  return new;
end $$;
revoke all on function public.workspace_kind_guard244() from public, anon, authenticated;

-- 3. the ledger: AFTER a real change of the stored kind, ONE line on the E225 double chain (the user only as the SHA-256 of the id)
create or replace function public.workspace_kind_ledger244()
returns trigger language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare o text := 'none'; n text;
begin
  n := public.workspace_kind_of244(new.preferences);
  if tg_op = 'UPDATE' then o := public.workspace_kind_of244(old.preferences); end if;
  if o is distinct from n then
    perform public.org_ledger_append225('workspace.kind', encode(extensions.digest(new.user_id::text, 'sha256'), 'hex'),
      jsonb_build_object('from', o, 'to', n, 'op', lower(tg_op)));
  end if;
  return null;
end $$;
revoke all on function public.workspace_kind_ledger244() from public, anon, authenticated;

drop trigger if exists workspace_kind_guard244 on public.account_profiles;
create trigger workspace_kind_guard244 before insert or update of preferences on public.account_profiles
  for each row execute function public.workspace_kind_guard244();
alter table public.account_profiles enable always trigger workspace_kind_guard244;
drop trigger if exists workspace_kind_ledger244 on public.account_profiles;
create trigger workspace_kind_ledger244 after insert or update of preferences on public.account_profiles
  for each row execute function public.workspace_kind_ledger244();
alter table public.account_profiles enable always trigger workspace_kind_ledger244;

-- 4. drift census (numbers only, never an address): accounts stored personal AFTER the retirement (the loophole's victims), by class and plan
create or replace function public.workspace_kind_drift244()
returns table (account_class text, plan text, stored_kind text, made_after_retirement boolean, accounts bigint)
language sql stable security definer set search_path = public, pg_temp as $$
  select public.account_class(u.email), coalesce(t.plan, 'no plan'), public.workspace_kind_of244(ap.preferences),
         u.created_at >= timestamptz '2026-11-02 00:00:00+05', count(*)
    from auth.users u
    join public.account_profiles ap on ap.user_id = u.id
    left join lateral (select t1.plan from public.trial_accounts t1 where t1.user_id = u.id and t1.status <> 'released' limit 1) t on true
   where public.workspace_kind_of244(ap.preferences) = 'personal'
   group by 1, 2, 3, 4
$$;
revoke all on function public.workspace_kind_drift244() from public, anon, authenticated;

-- invariant (self-audit): the wall and the ledger stand and are ENABLE ALWAYS
create or replace function public.workspace_kind_audit244()
returns table (item text, ok boolean) language sql stable security definer set search_path = public, pg_temp as $$
  select 'wall and ledger ENABLE ALWAYS', (select count(*) from pg_trigger g where g.tgrelid = 'public.account_profiles'::regclass
           and g.tgname in ('workspace_kind_guard244', 'workspace_kind_ledger244') and g.tgenabled = 'A') = 2
  union all
  select 'the pure rule refuses exactly a new personal', not exists (
           select 1 from unnest(array['none','personal','business']) a, unnest(array['none','personal','business']) b
            where public.workspace_kind_change_ok244(a, b) is distinct from (b <> 'personal' or a = 'personal'))
$$;
revoke all on function public.workspace_kind_audit244() from public, anon, authenticated;

do $grants$
begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'grant execute on function public.workspace_kind_drift244() to service_role';
    execute 'grant execute on function public.workspace_kind_audit244() to service_role';
  end if;
end $grants$;

-- a closed list beside the rule: the only stored values the census knows (a typo is counted as none, never as a new kind)
do $closed$
begin
  if not exists (select 1 from pg_constraint where conname = 'account_profiles_workspace_kind244') then
    begin
      alter table public.account_profiles add constraint account_profiles_workspace_kind244
        check (public.workspace_kind_of244(preferences) in ('none', 'personal', 'business')) not valid;
    exception when insufficient_privilege then raise notice 'E244: the closed-list constraint needs the table owner; the rest of the file stands';
    end;
  end if;
end $closed$;

-- 5. the DDL guard (E240 pattern): the wall cannot be switched off or dropped, the pure rule cannot be replaced by a looser one
create or replace function public.workspace_kind_guard244_ddl()
returns event_trigger language plpgsql security definer set search_path = pg_catalog, public as $$
declare r record;
begin
  if current_setting('anexo.e244_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select * from pg_event_trigger_dropped_objects() loop
      if r.object_identity ~ 'workspace_kind_(guard|ledger|change_ok|of)244' then
        raise exception 'E244 guard: % may not be dropped (no new account is ever stamped personal through it); disable the event trigger workspace_kind_guard244 on purpose first', r.object_identity;
      end if;
    end loop;
    return;
  end if;
  if exists (select 1 from pg_trigger t where t.tgname in ('workspace_kind_guard244', 'workspace_kind_ledger244') and t.tgenabled <> 'A') then
    raise exception 'E244 guard: the personal-retired wall must stay ENABLE ALWAYS';
  end if;
  if to_regprocedure('public.workspace_kind_change_ok244(text,text)') is null then return; end if;
  if exists (select 1 from unnest(array['none','personal','business']) a, unnest(array['none','personal','business']) b
              where public.workspace_kind_change_ok244(a, b) is distinct from (b <> 'personal' or a = 'personal')) then
    raise exception 'E244 guard: workspace_kind_change_ok244 must refuse exactly a NEW personal kind and allow everything else';
  end if;
end $$;
revoke all on function public.workspace_kind_guard244_ddl() from public, anon, authenticated;

do $evt$
begin
  if not exists (select 1 from pg_event_trigger where evtname = 'workspace_kind_guard244') then
    begin
      create event trigger workspace_kind_guard244 on ddl_command_end when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'CREATE FUNCTION') execute function public.workspace_kind_guard244_ddl();
    exception when insufficient_privilege then raise notice 'E244: the event trigger workspace_kind_guard244 needs the database owner; the rest of the file stands';
    end;
  end if;
  if not exists (select 1 from pg_event_trigger where evtname = 'workspace_kind_guard244_drop') then
    begin
      create event trigger workspace_kind_guard244_drop on sql_drop execute function public.workspace_kind_guard244_ddl();
    exception when insufficient_privilege then raise notice 'E244: the event trigger workspace_kind_guard244_drop needs the database owner; the rest of the file stands';
    end;
  end if;
  if exists (select 1 from pg_event_trigger where evtname = 'workspace_kind_guard244' and evtenabled = 'D') then execute 'alter event trigger workspace_kind_guard244 enable'; end if;
  if exists (select 1 from pg_event_trigger where evtname = 'workspace_kind_guard244_drop' and evtenabled = 'D') then execute 'alter event trigger workspace_kind_guard244_drop enable'; end if;
end $evt$;

-- 6. SELFTEST: property sweep of the pure rule over its whole truth table, refusals of the wall, the real paths, the ledger lines; everything rolled back (SQLSTATE P0E4X)
create or replace function pg_temp.e244_ok(_c boolean, _what text) returns void language plpgsql as $$
begin if _c is not true then raise exception 'E244 selftest failed: %', _what; end if; end $$;

-- a probe profile row that satisfies the LIVE table: email, legal_name and display_name are NOT NULL there (his 16 Dec 05:4x paste: the first run stopped on email), and any other
-- NOT NULL column without a default that a later file may add is filled with a neutral value of its own type, so the probe never depends on the exact shape of the table
create or replace function pg_temp.e244_profile(_uid uuid, _prefs jsonb) returns void language plpgsql as $$
declare cols text := 'user_id, preferences'; vals text := format('%L::uuid, %L::jsonb', _uid, _prefs); c record;
begin
  for c in select a.attname, format_type(a.atttypid, a.atttypmod) as typ
             from pg_attribute a
            where a.attrelid = 'public.account_profiles'::regclass and a.attnum > 0 and not a.attisdropped and a.attnotnull
              and a.atthasdef = false and a.attgenerated = '' and a.attidentity = '' and a.attname not in ('user_id', 'preferences')
            order by a.attnum loop
    cols := cols || ', ' || quote_ident(c.attname);
    vals := vals || ', ' || case
      when c.attname = 'email' then quote_literal('e244.probe.' || left(replace(_uid::text, '-', ''), 12) || '@e244.invalid')
      when c.typ in ('text', 'character varying') or c.typ like 'character varying(%' or c.typ like 'character(%' then quote_literal('E244 probe')
      when c.typ = 'boolean' then 'false'
      when c.typ in ('integer', 'bigint', 'smallint', 'numeric', 'real', 'double precision') then '0'
      when c.typ in ('jsonb', 'json') then quote_literal('{}') || '::' || c.typ
      when c.typ like 'timestamp%' or c.typ = 'date' then 'now()'
      when c.typ = 'uuid' then quote_literal(_uid::text) || '::uuid'
      else 'null' end;
  end loop;
  execute format('insert into public.account_profiles (%s) values (%s)', cols, vals);
end $$;

do $selftest$
declare a text; b text; refused boolean; n0 bigint; n1 bigint; has_users boolean;
  u_new uuid := 'e2440000-0000-4000-8000-000000000001'; u_old uuid := 'e2440000-0000-4000-8000-000000000002';
begin
  -- property: 9 pairs, exactly the two NEW-personal pairs are refused (none -> personal, business -> personal)
  foreach a in array array['none','personal','business'] loop
    foreach b in array array['none','personal','business'] loop
      perform pg_temp.e244_ok(public.workspace_kind_change_ok244(a, b) = (b <> 'personal' or a = 'personal'), format('property: %s -> %s', a, b));
    end loop;
  end loop;
  perform pg_temp.e244_ok(public.workspace_kind_change_ok244(null, 'business'), 'a new account may be stored business');
  perform pg_temp.e244_ok(not public.workspace_kind_change_ok244(null, 'personal'), 'a new account may NOT be stored personal');
  perform pg_temp.e244_ok(public.workspace_kind_of244('{"workspace_kind":" Personal "}') = 'personal', 'the stored kind is read trimmed and lower case');
  perform pg_temp.e244_ok(public.workspace_kind_of244('{}') = 'none' and public.workspace_kind_of244(null) = 'none', 'nothing stored reads as none, never a guess');
  perform pg_temp.e244_ok(public.workspace_kind_of244('{"workspace_kind":"weird"}') = 'none', 'an unknown value is none, never a new kind');
  perform pg_temp.e244_ok((select bool_and(ok) from public.workspace_kind_audit244()), 'the self-audit invariant holds');

  -- the wall on real rows, rolled back as one block
  has_users := to_regclass('auth.users') is not null;
  begin
    if has_users then
      begin
        insert into auth.users (id, email) values (u_new, 'e244.new@e244.invalid'), (u_old, 'e244.old@e244.invalid');
      exception when others then has_users := false;
      end;
    end if;
    if has_users then
      select count(*) into n0 from public.org_system_ledger225 where kind = 'workspace.kind';
      -- REFUSAL 1: a brand new profile stored personal
      refused := false;
      begin perform pg_temp.e244_profile(u_new, '{"workspace_kind":"personal"}');
      exception when sqlstate 'P0E44' then refused := true; end;
      perform pg_temp.e244_ok(refused, 'refusal: a NEW profile stored personal is refused (P0E44)');
      -- a new profile with nothing stored, then business: allowed, one ledger line
      perform pg_temp.e244_profile(u_new, '{}');
      update public.account_profiles set preferences = preferences || '{"workspace_kind":"business"}' where user_id = u_new;
      -- REFUSAL 2: business back to personal
      refused := false;
      begin update public.account_profiles set preferences = '{"workspace_kind":"personal"}' where user_id = u_new;
      exception when sqlstate 'P0E44' then refused := true; end;
      perform pg_temp.e244_ok(refused, 'refusal: business never goes back to personal');
      -- REFUSAL 3: a profile with nothing stored, then personal (the exact loophole path of workspace.personal stamp_kind)
      refused := false;
      begin update public.account_profiles set preferences = '{}' where user_id = u_new;
            exception when sqlstate 'P0E44' then null; end;
      refused := false;
      begin update public.account_profiles set preferences = '{"workspace_kind":"personal"}' where user_id = u_new and public.workspace_kind_of244(preferences) = 'none';
      exception when sqlstate 'P0E44' then refused := true; end;
      perform pg_temp.e244_ok(refused, 'refusal: nothing stored then personal is refused (the loophole path)');
      -- a legacy personal account (made before E244 with the wall off, as phase65 did) keeps personal, changes other preferences, and may convert to business
      alter table public.account_profiles disable trigger workspace_kind_guard244;
      perform pg_temp.e244_profile(u_old, '{"workspace_kind":"personal"}');
      alter table public.account_profiles enable always trigger workspace_kind_guard244;
      update public.account_profiles set preferences = preferences || '{"theme":"dark"}' where user_id = u_old;
      perform pg_temp.e244_ok((select public.workspace_kind_of244(preferences) from public.account_profiles where user_id = u_old) = 'personal', 'a legacy personal account keeps its kind (nobody is locked out)');
      update public.account_profiles set preferences = preferences || '{"workspace_kind":"business"}' where user_id = u_old;
      perform pg_temp.e244_ok((select public.workspace_kind_of244(preferences) from public.account_profiles where user_id = u_old) = 'business', 'a legacy personal account may convert to business');
      select count(*) into n1 from public.org_system_ledger225 where kind = 'workspace.kind';
      -- lines: u_new none->business, u_new business->none (refusal 3 set-up), u_old insert personal (the wall was off, the ledger stayed on: none->personal), u_old personal->business;
      -- the insert of {} (none->none) and the theme change (personal->personal) write no line
      perform pg_temp.e244_ok(n1 - n0 = 4, format('exactly four ledger lines for four real changes (got %s)', n1 - n0));
      perform pg_temp.e244_ok(not exists (select 1 from public.org_system_ledger225 where kind = 'workspace.kind' and payload::text ~ 'e244\.(new|old|probe)'), 'no address is ever written into a ledger line');
      -- the census sees no personal row of the two test users any more
      perform pg_temp.e244_ok(not exists (select 1 from public.account_profiles where user_id in (u_new, u_old) and public.workspace_kind_of244(preferences) = 'personal'), 'no NEW personal row exists after the probe');
    else
      raise notice 'E244 selftest: auth.users refuses made-up rows here; the data part is skipped (the property part ran)';
    end if;
    raise exception using errcode = 'P0E4X', message = 'E244 selftest rollback';
  exception when sqlstate 'P0E4X' then null;
  end;
end $selftest$;

-- 7. the install line on the E225 ledger (once per content), with the SHA-256 AND SHA-512 of the bodies
do $install$
declare body text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into body from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname in ('workspace_kind_of244', 'workspace_kind_change_ok244', 'workspace_kind_guard244', 'workspace_kind_ledger244', 'workspace_kind_drift244', 'workspace_kind_audit244');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'sql.install' and l.subject = 'E244'
                 and l.payload->>'sha256' = encode(extensions.digest(body, 'sha256'), 'hex')) then
    perform public.org_ledger_append225('sql.install', 'E244', jsonb_build_object('what', 'personal workspace kind retired: no new account is ever stamped personal; Basic and Pro take the Business way',
      'sha256', encode(extensions.digest(body, 'sha256'), 'hex'), 'sha512', encode(extensions.digest(body, 'sha512'), 'hex')));
  end if;
end $install$;

select set_config('anexo.e244_install', 'off', false);
