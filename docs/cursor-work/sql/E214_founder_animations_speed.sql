
-- E214 (phase BL-29CC1-F4, SIDE: FOUNDER, his order: Settings > Appearance > Animations = Slow, Medium, Fast, MAX or None; "Reduced" is removed).
-- =====================================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: E114 (founder_setting_registry row appearance.animations with default "full", the first validator, founder_setting_set, the info rows), E115 (the newest full copy of
--   _founder_setting_valid and the 22-key selftest style), E113 (founder_settings_history append-only + founder_audit chain + the schedule table that only allows 4 keys, so animations can never be scheduled), E116 (drift
--   rules: animations has no baseline row), E199 (the WRAPPER pattern this file repeats: the current validator becomes a base function and a thin new one answers for the key it owns).
-- ADVANCE-RESEARCH: [BL-29CC1-F4] docs/claude/F4-BL-29CC1-FEATURE-CHECKLIST-03DEC.md + docs/claude/BLUEPRINT-ABC-01NOV.md (BL-29CC1-F4 ANIMATIONS WEB SEARCH, 3 Dec 2026): WCAG 2.2 SC 2.3.3 and prefers-reduced-motion (the operating
--   system choice must always win and non-essential motion must be removable), MDN/web.dev motion guidance (speed and amount of motion are separate user controls; "none" must mean really still), Primer motion guidance (offer a plain,
--   closed list of levels, never a free number). Result in this file: a closed list of five words, the stored values are migrated through the audited write door, legacy words never accepted again on a write.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E214.sql
-- WHAT IT DOES: (1) registry default of appearance.animations becomes "max"; (2) the validator is WRAPPED (marker E214 wrapper): appearance.animations accepts exactly slow, medium, fast, max, none; every other key goes to the
--   function that was there before (E199 wrapper -> E115), so the 23 other keys behave exactly as before; (3) every stored "full" becomes "max" and every stored "reduced" becomes "slow" through founder_setting_set (history row +
--   audit-chain line, never a silent UPDATE); (4) the plain-words info row (Explain / Blast radius) is rewritten for the five words; (5) a read door founder_animations_value214(uid) = stored value or default, legacy words mapped,
--   so Rust and the UI can ask in ONE call; (6) posture + a selftest that rolls everything back.
-- WHAT IT NEVER DOES: it never edits E114, E115, E199 or any history row (history is append-only: an old "full" or "reduced" stays there as a fact, and undoing to it is refused with 22023 = fail closed); it never creates
--   a table; it never touches another key; it never grants anything to PUBLIC, anon or authenticated.
-- WHO MAY RUN IT: the installer role (sql-run.sh). service_role gets the two doors only. RULE 52 COMBO: S=yes M=N/A L=yes (every change of the value is a founder_audit chain line).
-- HONEST LIMITS: the SPEED of each word is drawn by the browser (CSS variables), not by SQL; SQL only guarantees the closed list, the default and the migration. If E199 is ever run again it renames the wrapper chain: run this file again after it.
-- =====================================================================================================================================================================================================

do $$
begin
  if to_regclass('public.founder_setting_registry') is null or to_regclass('public.founder_settings') is null or to_regclass('public.founder_settings_info') is null then
    raise exception 'E214 needs E113, E114 and E115 first (run them in order with sql-run.sh)';
  end if;
  if to_regprocedure('public.founder_setting_set(uuid,text,jsonb)') is null or to_regprocedure('public._founder_setting_valid(text,jsonb)') is null then
    raise exception 'E214 needs the E114 write door and the validator';
  end if;
  if not exists (select 1 from public.founder_setting_registry where key = 'appearance.animations') then raise exception 'E214 needs the registry key appearance.animations (E114)'; end if;
end $$;

-- 1) the default of the key is now the richest and quickest word
update public.founder_setting_registry set default_value = '"max"'::jsonb where key = 'appearance.animations' and default_value is distinct from '"max"'::jsonb;

-- 2) validator wrapper (marker: E214 wrapper)
do $$
declare v_def text;
begin
  select pg_get_functiondef('public._founder_setting_valid(text,jsonb)'::regprocedure) into v_def;
  if v_def not like '%E214 wrapper%' then
    if to_regprocedure('public._founder_setting_valid_base214(text,jsonb)') is not null then drop function public._founder_setting_valid_base214(text, jsonb); end if;
    alter function public._founder_setting_valid(text, jsonb) rename to _founder_setting_valid_base214;
    revoke all on function public._founder_setting_valid_base214(text, jsonb) from public, anon, authenticated;
  end if;
end $$;

create or replace function public._founder_setting_valid(p_key text, p_value jsonb) returns boolean
language plpgsql stable set search_path = pg_catalog, public as $$
begin
  -- E214 wrapper: the animations key is answered here (closed list of five words), every other key by the function that was there before (E199 -> E115)
  if p_key = 'appearance.animations' then
    return jsonb_typeof(p_value) = 'string' and (p_value #>> '{}') in ('slow', 'medium', 'fast', 'max', 'none');
  end if;
  return public._founder_setting_valid_base214(p_key, p_value);
end $$;
revoke all on function public._founder_setting_valid(text, jsonb) from public, anon, authenticated;

-- 3) the migration door: one founder, audited, idempotent (running it twice changes nothing the second time)
create or replace function public.founder_animations_migrate214(p_uid uuid) returns text
language plpgsql volatile security definer set search_path = pg_catalog, public as $$
declare v jsonb; w text;
begin
  -- IDEMPOTENT: the lock keeps two callers from writing the same founder twice; a value that is already one of the five words is left alone
  perform pg_advisory_xact_lock(hashtextextended('E214 animations ' || coalesce(p_uid::text, ''), 214));
  if p_uid is null or not exists (select 1 from public.founder_accounts where user_id = p_uid) then raise exception 'founder nahi' using errcode = '42501'; end if;
  select value into v from public.founder_settings where user_id = p_uid and key = 'appearance.animations';
  if v is null then return 'default'; end if;
  w := v #>> '{}';
  if w = 'full' then perform public.founder_setting_set(p_uid, 'appearance.animations', to_jsonb('max'::text)); return 'full -> max'; end if;
  if w = 'reduced' then perform public.founder_setting_set(p_uid, 'appearance.animations', to_jsonb('slow'::text)); return 'reduced -> slow'; end if;
  return 'kept ' || coalesce(w, 'null');
end $$;
revoke all on function public.founder_animations_migrate214(uuid) from public, anon, authenticated;
grant execute on function public.founder_animations_migrate214(uuid) to service_role;

do $$
declare u uuid; n int := 0;
begin
  for u in select user_id from public.founder_accounts order by user_id loop
    if public.founder_animations_migrate214(u) like '% -> %' then n := n + 1; end if;
  end loop;
  raise notice 'E214: % stored animation value(s) moved to the new words', n;
end $$;

-- 4) plain-words info row
insert into public.founder_settings_info (key, label, plain, example, tradeoff, surfaces, severity, reversible, schedulable) values
 ('appearance.animations', 'Animations',
  'How fast everything moves. Max is the richest and quickest motion. Fast, Medium and Slow keep every animation but play it slower and calmer. None is complete stillness. Your operating system''s reduced-motion setting always wins on top of this.',
  'Choose Slow on a tired evening, Max when you want the whole cinematic look; the dashboard keeps all its data at every level.',
  'None is the calmest and the lightest, but nothing moves to show that something changed.', array['Every page','Ambient look','Sidebar'], 'low', true, false)
on conflict (key) do update set label = excluded.label, plain = excluded.plain, example = excluded.example, tradeoff = excluded.tradeoff, surfaces = excluded.surfaces,
  severity = excluded.severity, reversible = excluded.reversible, schedulable = excluded.schedulable;

-- 5) read door: stored value, else the registry default; legacy words mapped (full -> max, reduced -> slow); never null
create or replace function public.founder_animations_value214(p_uid uuid) returns text
language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare v jsonb; w text;
begin
  if p_uid is null or not exists (select 1 from public.founder_accounts where user_id = p_uid) then raise exception 'founder nahi' using errcode = '42501'; end if;
  select value into v from public.founder_settings where user_id = p_uid and key = 'appearance.animations';
  if v is null then select default_value into v from public.founder_setting_registry where key = 'appearance.animations'; end if;
  w := coalesce(v #>> '{}', 'max');
  return case w when 'full' then 'max' when 'reduced' then 'slow' when 'slow' then 'slow' when 'medium' then 'medium' when 'fast' then 'fast' when 'none' then 'none' else 'max' end;
end $$;
revoke all on function public.founder_animations_value214(uuid) from public, anon, authenticated;
grant execute on function public.founder_animations_value214(uuid) to service_role;

-- 6) posture (read-only facts)
create or replace function public.founder_animations_posture214() returns jsonb
language plpgsql stable security definer set search_path = pg_catalog, public as $$
declare r jsonb := '{}'::jsonb;
begin
  r := r || jsonb_build_object('default_max', (select default_value = '"max"'::jsonb from public.founder_setting_registry where key = 'appearance.animations'));
  r := r || jsonb_build_object('five_words', public._founder_setting_valid('appearance.animations', '"slow"'::jsonb) and public._founder_setting_valid('appearance.animations', '"medium"'::jsonb)
                                           and public._founder_setting_valid('appearance.animations', '"fast"'::jsonb) and public._founder_setting_valid('appearance.animations', '"max"'::jsonb)
                                           and public._founder_setting_valid('appearance.animations', '"none"'::jsonb));
  r := r || jsonb_build_object('legacy_refused', not public._founder_setting_valid('appearance.animations', '"full"'::jsonb) and not public._founder_setting_valid('appearance.animations', '"reduced"'::jsonb));
  r := r || jsonb_build_object('no_legacy_stored', not exists (select 1 from public.founder_settings where key = 'appearance.animations' and (value #>> '{}') in ('full', 'reduced')));
  r := r || jsonb_build_object('wrapper_in_place', pg_get_functiondef('public._founder_setting_valid(text,jsonb)'::regprocedure) like '%E214 wrapper%' and to_regprocedure('public._founder_setting_valid_base214(text,jsonb)') is not null);
  r := r || jsonb_build_object('info_row', exists (select 1 from public.founder_settings_info where key = 'appearance.animations' and plain like '%Max%' and plain like '%None%' and severity = 'low' and reversible));
  r := r || jsonb_build_object('doors_not_public', not has_function_privilege('public', 'public._founder_setting_valid(text,jsonb)', 'execute') and not has_function_privilege('anon', 'public.founder_animations_value214(uuid)', 'execute')
                                                   and not has_function_privilege('authenticated', 'public.founder_animations_migrate214(uuid)', 'execute'));
  r := r || jsonb_build_object('doors_service_only', has_function_privilege('service_role', 'public.founder_animations_value214(uuid)', 'execute') and has_function_privilege('service_role', 'public.founder_animations_migrate214(uuid)', 'execute'));
  r := r || jsonb_build_object('other_keys_intact', public._founder_setting_valid('appearance.graphics', 'true'::jsonb) and not public._founder_setting_valid('appearance.text_scale', '77'::jsonb)
                                                   and public._founder_setting_valid('mail.single_keys', 'false'::jsonb) and public._founder_setting_valid('appearance.transitions', '"fast"'::jsonb));
  return r;
end $$;
revoke all on function public.founder_animations_posture214() from public, anon, authenticated;
grant execute on function public.founder_animations_posture214() to service_role;

-- 7) selftest: everything is rolled back
create or replace function public.founder_animations_selftest214() returns jsonb
language plpgsql volatile security definer set search_path = pg_catalog, public, extensions set statement_timeout = '60s' as $$
declare u uuid; n int := 0; p int := 0; b_hist bigint; b_audit bigint; v_msg text; j jsonb; w text;
begin
  select user_id into u from public.founder_accounts order by user_id limit 1;
  if u is null then return jsonb_build_object('ok', true, 'skipped', 'no founder account', 'passed', 0, 'total', 0); end if;
  select count(*) into b_hist from public.founder_settings_history; select count(*) into b_audit from public.founder_audit;
  begin
    -- start from a known state: no stored value
    delete from public.founder_settings where user_id = u and key = 'appearance.animations';
    n := n + 1; if public.founder_animations_value214(u) <> 'max' then raise exception 'default must read max'; end if; p := p + 1;
    n := n + 1; if public.founder_animations_migrate214(u) <> 'default' then raise exception 'nothing stored must migrate as default'; end if; p := p + 1;
    foreach w in array array['slow','medium','fast','max','none'] loop
      n := n + 1; if not public._founder_setting_valid('appearance.animations', to_jsonb(w)) then raise exception 'word % must be valid', w; end if; p := p + 1;
    end loop;
    foreach w in array array['full','reduced','off','Max','NONE','','slow '] loop
      n := n + 1; if public._founder_setting_valid('appearance.animations', to_jsonb(w)) then raise exception 'word % must be refused', w; end if; p := p + 1;
    end loop;
    n := n + 1; if public._founder_setting_valid('appearance.animations', 'true'::jsonb) or public._founder_setting_valid('appearance.animations', '2'::jsonb) or public._founder_setting_valid('appearance.animations', 'null'::jsonb) or public._founder_setting_valid('appearance.animations', '["max"]'::jsonb) then raise exception 'non-strings must be refused'; end if; p := p + 1;
    n := n + 1; j := public.founder_setting_set(u, 'appearance.animations', '"slow"'::jsonb); if (j ->> 'changed')::boolean is not true then raise exception 'write must change'; end if; p := p + 1;
    n := n + 1; if public.founder_animations_value214(u) <> 'slow' then raise exception 'stored slow must read back'; end if; p := p + 1;
    n := n + 1; j := public.founder_setting_set(u, 'appearance.animations', '"slow"'::jsonb); if (j ->> 'changed')::boolean is not false then raise exception 'same value must be a no-op'; end if; p := p + 1;
    n := n + 1; begin perform public.founder_setting_set(u, 'appearance.animations', '"reduced"'::jsonb); raise exception 'reduced was accepted'; exception when sqlstate '22023' then p := p + 1; end;
    n := n + 1; begin perform public.founder_setting_set(u, 'appearance.animations', '"full"'::jsonb); raise exception 'full was accepted'; exception when sqlstate '22023' then p := p + 1; end;
    n := n + 1; if (select count(*) from public.founder_settings_history where user_id = u and key = 'appearance.animations') < 1 or (select count(*) from public.founder_audit) <= b_audit then raise exception 'write must leave a history row and an audit line'; end if; p := p + 1;
    -- migration: a legacy value planted by a raw update (what an old install left behind) is moved through the audited door
    update public.founder_settings set value = '"full"'::jsonb where user_id = u and key = 'appearance.animations';
    n := n + 1; if public.founder_animations_value214(u) <> 'max' then raise exception 'legacy full must read as max'; end if; p := p + 1;
    n := n + 1; if public.founder_animations_migrate214(u) <> 'full -> max' then raise exception 'full must migrate to max'; end if; p := p + 1;
    n := n + 1; if (select value #>> '{}' from public.founder_settings where user_id = u and key = 'appearance.animations') <> 'max' then raise exception 'stored value must now be max'; end if; p := p + 1;
    n := n + 1; if public.founder_animations_migrate214(u) <> 'kept max' then raise exception 'second run must change nothing'; end if; p := p + 1;
    update public.founder_settings set value = '"reduced"'::jsonb where user_id = u and key = 'appearance.animations';
    n := n + 1; if public.founder_animations_value214(u) <> 'slow' or public.founder_animations_migrate214(u) <> 'reduced -> slow' then raise exception 'reduced must migrate to slow'; end if; p := p + 1;
    n := n + 1; j := public.founder_setting_set(u, 'appearance.animations', null); if public.founder_animations_value214(u) <> 'max' then raise exception 'reset must return to the default max'; end if; p := p + 1;
    -- the other keys still behave as before
    n := n + 1; if not public._founder_setting_valid('appearance.graphics', 'true'::jsonb) or public._founder_setting_valid('appearance.text_scale', '77'::jsonb) or public._founder_setting_valid('nope.key', 'true'::jsonb) then raise exception 'other keys changed behaviour'; end if; p := p + 1;
    n := n + 1; begin perform public.founder_animations_value214(gen_random_uuid()); raise exception 'a stranger was answered'; exception when sqlstate '42501' then p := p + 1; end;
    n := n + 1; begin perform public.founder_animations_migrate214(gen_random_uuid()); raise exception 'a stranger was migrated'; exception when sqlstate '42501' then p := p + 1; end;
    raise exception 'E214_ROLLBACK';
  exception when others then
    get stacked diagnostics v_msg = message_text;
    if v_msg <> 'E214_ROLLBACK' then return jsonb_build_object('ok', false, 'passed', p, 'total', n, 'failed_at', n, 'error', v_msg); end if;
  end;
  if (select count(*) from public.founder_settings_history) <> b_hist then return jsonb_build_object('ok', false, 'error', 'selftest left history rows behind'); end if;
  return jsonb_build_object('ok', p = n, 'passed', p, 'total', n);
end $$;
revoke all on function public.founder_animations_selftest214() from public, anon, authenticated;
grant execute on function public.founder_animations_selftest214() to service_role;

do $$
declare j jsonb;
begin
  j := public.founder_animations_selftest214();
  if (j ->> 'ok')::boolean is not true then raise exception 'E214 selftest FAIL: %', j; end if;
  raise notice 'E214 selftest: ALL RULES PASSED (% of %)', j ->> 'passed', j ->> 'total';
end $$;
