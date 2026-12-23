
-- E268 LOVABLE SETTINGS SUPERSEDED: "Require two-factor for everyone" REPLACED BY "Require passkey for every sign-in" (awam, EVERY package; 24 Dec 2026)
--   His words 24 Dec 2026 01:56 PKT: "LOVABLE WALI KO SUPERSEED KERO LOVABLE WALI MISTAKES KO SARAY PACKAGES KE LIYE BANAO TAKAY YEH LOOPHOLE YEHI PE BANDH HO JAYE ... YEH REPEAT NAHI HO
--   ... YEH BUN SE HATA DO RULE 52 KI ADVANCE TECHNOLOGY PE LE JAO". His standing law of 10 Nov 2026: NO 2FA in awam, not even optional (docs/claude/AWAM-NO-2FA-10NOV.md).
-- WHAT LOVABLE DID: sql/phase23_settings.sql seeded the row workspace.enforce_mfa ("Require two-factor for everyone", "Members without a second factor cannot sign in.") into the ONE
--   settings list every package reads; no code ever enforced it, so every customer was shown a promise of a second factor that the product refuses on purpose.
-- WHAT THIS FILE DOES:
--   1 lovable_fixes268: an append-only register of every Lovable mistake fixed on the Chairman's word (what Lovable did, the fix, his words, SHA-256 AND SHA-512 of the old row). First row = this one.
--   2 setting_defs_superseded268: the old setting row is MOVED here whole (jsonb + both hashes), never deleted; every reader (Rust setx, the drift door, any old road) stops seeing it at once.
--   3 workspace.require_passkey: the founder form of the same rule (E115) in awam words, default on; any value a person had on the old row is carried over once.
--   4 setting_defs_guard268 (BEFORE insert or update, ENABLE ALWAYS): a superseded key can never come back, and no setting may again offer a second factor (two-factor, 2FA, TOTP,
--     authenticator or one-time code, second factor) in its name or help, refused as SQLSTATE P0E68 with plain words.
--   5 census settings_lovable_drift268 (must be empty), self-audit, DDL guard, rolled-back selftest with refusals, install line on the E225 ledger with SHA-256 AND SHA-512.
-- RULE 52: S = settings answers travel the signed settings. area (Ed25519 AND ML-DSA-65, HMAC-SHA256, the SHA-256 + SHA-512 seal; WebTransport first, signed HTTP/3) and the Rust WASM kernel
--   checks them; from this step the browser asks ONLY the Rust setx doors (no old Bun road); M = not applicable; L = forced RLS, RESTRICTIVE deny, ENABLE ALWAYS walls, DDL guard, E225 lines.
-- E-SERIES-READ: E234 (setting_defs walls, setting_write234 the one write door, setting_drift234 reads setting_defs), E115 (workspace.require_passkey, the founder form of awam
--   "Require two-factor for everyone"), E225 (org_ledger_append225, SHA-256 AND SHA-512), E226 (a rule list is DATA with one door), E244 (a retired kind is refused by a wall), E267 (wall,
--   DDL guard and selftest pattern).
-- SCHEMA-FIRST: setting_defs (key PK, scope, label, help, kind, default_value, options, recommended, risk_if_off, affects text[], reversible, created_at), setting_values (user_id, tenant, key,
--   value, updated_at; unique user_id + key), no foreign key from values to defs (read in sql/phase23_settings.sql).
-- ADVANCE-RESEARCH: [AW-SET-2FA] NIST SP 800-63B-4 (authenticators; a passkey is a phishing-resistant authenticator on its own device), read for wording only, result list only. No new outside service.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E268.sql
-- IDEMPOTENT: run twice changes nothing; the ledger gets one install line per real change.

do $pre$
begin
  if to_regclass('public.setting_defs') is null or to_regclass('public.setting_values') is null then
    raise exception 'E268 needs the settings tables (sql/phase23_settings.sql, E234): run them first';
  end if;
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null then
    raise exception 'E268 needs E225 (org_ledger_append225): run E225 first';
  end if;
end $pre$;

select set_config('anexo.e268_install', 'on', false);

-- 1. THE REGISTER OF LOVABLE MISTAKES FIXED ON THE CHAIRMAN'S WORD
create table if not exists public.lovable_fixes268 (
  id          bigint generated always as identity primary key,
  fix_key     text not null unique check (fix_key ~ '^[a-z0-9_.-]{3,80}$'),
  area        text not null check (length(area) between 2 and 80),
  lovable_did text not null check (length(lovable_did) between 10 and 2000),
  fix         text not null check (length(fix) between 10 and 2000),
  his_words   text not null check (length(his_words) between 5 and 2000),
  old_sha256  text not null check (old_sha256 ~ '^[0-9a-f]{64}$'),
  old_sha512  text not null check (old_sha512 ~ '^[0-9a-f]{128}$'),
  fixed_at    timestamptz not null default now()
);

create table if not exists public.setting_defs_superseded268 (
  key           text primary key,
  superseded_by text not null,
  old_row       jsonb not null,
  old_sha256    text not null check (old_sha256 ~ '^[0-9a-f]{64}$'),
  old_sha512    text not null check (old_sha512 ~ '^[0-9a-f]{128}$'),
  fix_key       text not null references public.lovable_fixes268 (fix_key),
  moved_at      timestamptz not null default now()
);

-- both tables are evidence: no change, no delete, no truncate, ever (ENABLE ALWAYS)
create or replace function public.lovable_frozen268() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  raise exception 'E268: % is append-only (the record of a Lovable mistake fixed on the Chairman''s word is kept for ever)', tg_table_name using errcode = 'P0E68';
end $$;

do $w$
declare t text;
begin
  foreach t in array array['lovable_fixes268', 'setting_defs_superseded268'] loop
    execute format('drop trigger if exists %I on public.%I', t || '_frozen', t);
    execute format('create trigger %I before update or delete on public.%I for each row execute function public.lovable_frozen268()', t || '_frozen', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_frozen');
    execute format('drop trigger if exists %I on public.%I', t || '_trunc', t);
    execute format('create trigger %I before truncate on public.%I for each statement execute function public.lovable_frozen268()', t || '_trunc', t);
    execute format('alter table public.%I enable always trigger %I', t, t || '_trunc');
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    execute format('drop policy if exists %I on public.%I', t || '_deny', t);
    execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny', t);
    execute format('drop policy if exists %I on public.%I', t || '_owner', t);
    execute format('create policy %I on public.%I as permissive for all to public using (true) with check (true)', t || '_owner', t);
  end loop;
  grant select on public.lovable_fixes268, public.setting_defs_superseded268 to service_role;
  revoke insert, update, delete, truncate on public.lovable_fixes268, public.setting_defs_superseded268 from service_role;
end $w$;

-- 2. PURE RULE: does a setting offer a second factor (the thing his law forbids in awam)?
create or replace function public.setting_second_factor268(p_label text, p_help text) returns boolean
language sql immutable set search_path = public, pg_temp as $$
  select coalesce(p_label, '') || ' ' || coalesce(p_help, '')
    ~* '(two[ -]?factor|\m2fa\M|\mmfa\M|second factor|\mtotp\M|authenticator (app|code)|one[ -]?time (pass)?code)'
$$;

-- 3. THE GUARD ON THE ONE SETTINGS LIST (every package reads it)
create or replace function public.setting_defs_guard268() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if exists (select 1 from public.setting_defs_superseded268 s where s.key = new.key) then
    -- refused quietly, so an old seed script (sql/phase23_settings.sql) that is ever run again keeps its other rows and never brings this one back
    raise notice 'E268: the setting % was a Lovable mistake fixed on the Chairman''s word and is not written back', new.key;
    return null;
  end if;
  if public.setting_second_factor268(new.label, new.help) then
    raise exception 'E268: Anexomail asks no second factor (his 10 Nov 2026 law); a passkey on the person''s own device is the sign-in. Setting % refused', new.key using errcode = 'P0E68';
  end if;
  return new;
end $$;

drop trigger if exists setting_defs_guard268 on public.setting_defs;

-- 4. THE MOVE, ONCE, IN ONE TRANSACTION, UNDER ONE LOCK
do $mv$
declare
  r public.setting_defs; j jsonb; h256 text; h512 text; carried int := 0;
begin
  perform pg_advisory_xact_lock(hashtext('E268.settings.supersede'));
  insert into public.setting_defs (key, scope, label, help, kind, default_value, recommended, risk_if_off, affects, reversible)
  values ('workspace.require_passkey', 'workspace', 'Require passkey for every sign-in',
          'Members sign in with a passkey on their own device. No second code is ever asked.', 'toggle', 'true', 'true',
          'Without it a member could sign in with a password alone.', array['members','sessions'], true)
  on conflict (key) do nothing;

  select * into r from public.setting_defs where key = 'workspace.enforce_mfa';
  if found then
    j := to_jsonb(r);
    h256 := encode(sha256(convert_to(j::text, 'UTF8')), 'hex');
    h512 := encode(sha512(convert_to(j::text, 'UTF8')), 'hex');
    insert into public.lovable_fixes268 (fix_key, area, lovable_did, fix, his_words, old_sha256, old_sha512)
    values ('settings.workspace.enforce_mfa', 'Settings > Workspace (every package)',
      'sql/phase23_settings.sql seeded "Require two-factor for everyone" into the one settings list every package reads; no code enforced it, so every customer was promised a second factor the product refuses.',
      'The row is moved whole to setting_defs_superseded268 and replaced by "Require passkey for every sign-in" (workspace.require_passkey); a wall refuses the old key and any second-factor setting for ever.',
      'LOVABLE WALI KO SUPERSEED KERO LOVABLE WALI MISTAKES KO SARAY PACKAGES KE LIYE BANAO TAKAY YEH LOOPHOLE YEHI PE BANDH HO JAYE (24 Dec 2026 01:56 PKT)',
      h256, h512)
    on conflict (fix_key) do nothing;
    insert into public.setting_defs_superseded268 (key, superseded_by, old_row, old_sha256, old_sha512, fix_key)
    values ('workspace.enforce_mfa', 'workspace.require_passkey', j, h256, h512, 'settings.workspace.enforce_mfa')
    on conflict (key) do nothing;
    -- a person's earlier choice is carried once; nobody loses a choice
    insert into public.setting_values (user_id, tenant, key, value, updated_at)
    select v.user_id, v.tenant, 'workspace.require_passkey', v.value, now()
      from public.setting_values v
     where v.key = 'workspace.enforce_mfa'
       and not exists (select 1 from public.setting_values w where w.user_id = v.user_id and w.key = 'workspace.require_passkey');
    get diagnostics carried = row_count;
    delete from public.setting_defs where key = 'workspace.enforce_mfa';
    perform public.org_ledger_append225('settings.supersede', 'workspace.enforce_mfa',
      jsonb_build_object('by', 'workspace.require_passkey', 'old256', h256, 'old512', h512, 'values_carried', carried));
    raise notice 'E268: "Require two-factor for everyone" moved out, passkey row in, % choice(s) carried', carried;
  end if;
end $mv$;

create trigger setting_defs_guard268 before insert or update on public.setting_defs
  for each row execute function public.setting_defs_guard268();
alter table public.setting_defs enable always trigger setting_defs_guard268;

-- 5. CENSUS: what must never be there (must be EMPTY)
create or replace function public.settings_lovable_drift268() returns table (problem text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'superseded setting is back: ' || d.key from public.setting_defs d join public.setting_defs_superseded268 s on s.key = d.key
  union all select 'a setting offers a second factor: ' || d.key from public.setting_defs d where public.setting_second_factor268(d.label, d.help)
  union all select 'passkey setting missing' where not exists (select 1 from public.setting_defs where key = 'workspace.require_passkey')
  union all select 'guard missing or not ALWAYS' where not exists (select 1 from pg_trigger t where t.tgrelid = 'public.setting_defs'::regclass and t.tgname = 'setting_defs_guard268' and t.tgenabled = 'A')
  union all select 'moved row does not match its hashes: ' || s.key from public.setting_defs_superseded268 s
   where s.old_sha256 <> encode(sha256(convert_to(s.old_row::text, 'UTF8')), 'hex') or s.old_sha512 <> encode(sha512(convert_to(s.old_row::text, 'UTF8')), 'hex')
  union all select 'register row missing for moved key: ' || s.key from public.setting_defs_superseded268 s
   where not exists (select 1 from public.lovable_fixes268 f where f.fix_key = s.fix_key)
$$;

create or replace function public.settings_lovable_audit268() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'drift_empty', not exists (select 1 from public.settings_lovable_drift268()),
    'frozen_always', (select count(*) from pg_trigger where tgname in ('lovable_fixes268_frozen','lovable_fixes268_trunc','setting_defs_superseded268_frozen','setting_defs_superseded268_trunc') and tgenabled = 'A') = 4,
    'forced_rls', (select bool_and(relforcerowsecurity) from pg_class where oid in ('public.lovable_fixes268'::regclass, 'public.setting_defs_superseded268'::regclass)),
    'fixes', (select count(*) from public.lovable_fixes268),
    'moved', (select count(*) from public.setting_defs_superseded268))
$$;

do $acl$
begin
  revoke all on function public.settings_lovable_drift268(), public.settings_lovable_audit268(), public.setting_defs_guard268(), public.lovable_frozen268() from public, anon, authenticated;
  grant execute on function public.settings_lovable_drift268(), public.settings_lovable_audit268() to service_role;
end $acl$;

-- 6. DDL GUARD: the wall and the register can not be switched off or dropped
create or replace function public.settings_lovable_ddl268() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare o record;
begin
  if coalesce(current_setting('anexo.e268_install', true), '') = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for o in select * from pg_event_trigger_dropped_objects() loop
      if o.object_identity in ('public.lovable_fixes268', 'public.setting_defs_superseded268')
         or o.object_identity like 'setting_defs_guard268 on public.setting_defs%' then
        raise exception 'E268 DDL guard: % is the wall against a Lovable mistake fixed on the Chairman''s word and can not be dropped', o.object_identity using errcode = 'P0E68';
      end if;
    end loop;
  elsif exists (select 1 from pg_trigger t where t.tgrelid = 'public.setting_defs'::regclass and t.tgname = 'setting_defs_guard268' and t.tgenabled <> 'A') then
    raise exception 'E268 DDL guard: setting_defs_guard268 must stay ENABLE ALWAYS' using errcode = 'P0E68';
  end if;
end $$;

do $g$
begin
  begin
    drop event trigger if exists settings_lovable_ddl268;
    drop event trigger if exists settings_lovable_ddl268_drop;
    create event trigger settings_lovable_ddl268 on ddl_command_end
      when tag in ('ALTER TABLE', 'CREATE TRIGGER', 'ALTER TRIGGER') execute function public.settings_lovable_ddl268();
    create event trigger settings_lovable_ddl268_drop on sql_drop execute function public.settings_lovable_ddl268();
  exception when insufficient_privilege then
    raise notice 'E268: the database owner may not make event triggers here; the walls stand without the DDL guard (the census watches them)';
  end;
end $g$;

-- 7. SELFTEST (rolled back): the guard refuses, the passkey row stands, the census is empty
do $st$
declare n int := 0;
begin
  begin
    -- facts
    if not public.setting_second_factor268('Require two-factor for everyone', '') then raise exception 'fact 1'; end if; n := n + 1;
    if not public.setting_second_factor268('Login', 'Use your authenticator app') then raise exception 'fact 2'; end if; n := n + 1;
    if not public.setting_second_factor268('MFA', '') then raise exception 'fact 3'; end if; n := n + 1;
    if public.setting_second_factor268('Require passkey for every sign-in', 'Members sign in with a passkey on their own device. No second code is ever asked.') then raise exception 'fact 4'; end if; n := n + 1;
    if public.setting_second_factor268('Send confidence check', 'Warn before sending') then raise exception 'fact 5'; end if; n := n + 1;
    if not exists (select 1 from public.setting_defs where key = 'workspace.require_passkey') then raise exception 'fact 6'; end if; n := n + 1;
    if exists (select 1 from public.setting_defs where key = 'workspace.enforce_mfa') then raise exception 'fact 7'; end if; n := n + 1;
    if exists (select 1 from public.settings_lovable_drift268()) then raise exception 'fact 8: %', (select string_agg(problem, '; ') from public.settings_lovable_drift268()); end if; n := n + 1;
    -- refusals
    insert into public.setting_defs (key, scope, label, help, kind) values ('workspace.enforce_mfa', 'workspace', 'Anything', 'Anything at all', 'toggle');
    if exists (select 1 from public.setting_defs where key = 'workspace.enforce_mfa') then raise exception 'fact 9: the old key came back'; end if;
    n := n + 1;
    begin
      insert into public.setting_defs (key, scope, label, help, kind) values ('selftest268.otp', 'workspace', 'Turn on 2FA', 'Asks a one-time code', 'toggle');
      raise exception 'fact 10 not refused';
    exception when sqlstate 'P0E68' then n := n + 1; end;
    begin
      update public.setting_defs set help = 'Also asks a TOTP code' where key = 'workspace.require_passkey';
      raise exception 'fact 11 not refused';
    exception when sqlstate 'P0E68' then n := n + 1; end;
    if (select count(*) from public.lovable_fixes268) > 0 then
      begin
        update public.lovable_fixes268 set fix = 'changed text that is long enough' where true;
        raise exception 'fact 12 not refused';
      exception when sqlstate 'P0E68' then n := n + 1; end;
      begin
        delete from public.setting_defs_superseded268 where true;
        raise exception 'fact 13 not refused';
      exception when sqlstate 'P0E68' then n := n + 1; end;
    end if;
    -- a good setting still saves
    insert into public.setting_defs (key, scope, label, help, kind) values ('selftest268.good', 'workspace', 'Flag big attachments', 'Show a note on large files', 'toggle');
    n := n + 1;
    raise exception 'E268 selftest rollback' using errcode = 'P0E99';
  exception when sqlstate 'P0E99' then
    raise notice 'E268 selftest passed: % asserted facts (refusals included)', n;
  end;
end $st$;

-- 8. INSTALL LINE ON THE E225 SYSTEM LEDGER (once per real change of the walls)
do $inst$
declare src text; h256 text;
begin
  select string_agg(pg_get_functiondef(p.oid), E'\n' order by p.proname) into src
    from pg_proc p where p.pronamespace = 'public'::regnamespace
     and p.proname in ('setting_defs_guard268','setting_second_factor268','settings_lovable_drift268','settings_lovable_ddl268','lovable_frozen268');
  h256 := encode(sha256(convert_to(src, 'UTF8')), 'hex');
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'settings.install' and l.payload ->> 'walls256' = h256) then
    perform public.org_ledger_append225('settings.install', 'E268', jsonb_build_object('file', 'E268_settings_lovable_supersede.sql', 'walls256', h256,
      'walls512', encode(sha512(convert_to(src, 'UTF8')), 'hex')));
  end if;
end $inst$;

select set_config('anexo.e268_install', '', false);
