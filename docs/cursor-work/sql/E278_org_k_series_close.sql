
-- E278 (SIDE: AWAM main line; his 25 Dec 2026 03:53 PKT order: "PEHLE YEH KHAMIYAN WALA GREEN KERO PHIR HUM WAPIS P7.3 PE JAYE GAY"): the database half of
--   the K series that was found while reading the old role code for P7.3. K6 is GREEN by his paste; this file closes the SQL part of K8 and K9.
-- =============================================================================================================================================================
-- THE ROAD: the Org screens travel WebTransport primary, HTTP/3 fallback (SQL E275 rank 1 and 2); Rust + Tokio + Axum is only the engine that calls these doors.
-- SCHEMA-FIRST: read before writing: org_audit_chain (seq, actor, action, target, ip, hash, prev_hash), org_anomalies (kind, email, detail, severity, state; live
--   state list open, frozen, cleared: docs/cursor-work/live-snapshot/sql/schema-public.sql line 23298), org_members (role, status, mfa).
-- E-SERIES-READ: E224 (org_risk_scan224: impossible travel, admin_no_mfa, dormant admin; org_chain_append; org_member_revoke224 used by K7 in the engine),
--   E231 (org_export_kind231 and org_export_filter231: the closed kind list of the ledger screen and of the export; its DDL guard pattern),
--   E232 (org_member_role_set232 writes the chain line member.role: the kind K8 gives its own name), E225 (org_ledger_append225 install line, SHA-256 AND SHA-512),
--   E277 (the catalog race retry helper for every grant and revoke), E269 (live-text edit rules: Windows line ends, rights after the last function).
-- ADVANCE-RESEARCH: [K8, K9] Microsoft Entra audit log filters by category (role management is its own category); Google Workspace admin log lists role
--   changes as their own event type. Taken: role changes get their own ledger kind, the same in the screen, the filter and the export.
--   Anexomail has no second factor in the awam workspace (his 10 Nov 2026 law: docs/claude/AWAM-NO-2FA-10NOV.md), so an alert "admin without MFA" can never
--   be cleared by a customer: it is removed at the root, old open alerts of that kind are cleared once (never deleted, a chain line says why).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E278.sql
-- K8 (SQL part): member.role and refused:member.role are the kind role_changes in org_export_kind231 and an allowed filter word in org_export_filter231.
-- K9 (SQL part): org_risk_scan224 no longer opens admin_no_mfa; open admin_no_mfa alerts become cleared (once, idempotent); a DDL guard keeps it so.

do $pre$
begin
  if to_regprocedure('public.org_risk_scan224(uuid, uuid, text)') is null
     or to_regprocedure('public.org_export_kind231(text)') is null
     or to_regprocedure('public.org_export_filter231(jsonb)') is null
     or to_regprocedure('public.org_chain_append(text, text, text, text, uuid)') is null then
    raise exception 'E278 needs E224 and E231 first (org_risk_scan224, org_export_kind231, org_export_filter231, org_chain_append); run the SQL line again after them';
  end if;
end
$pre$;

create or replace function pg_temp.e278_ddl(p_sql text) returns void language plpgsql as $f$
declare i int;
begin
  for i in 1 .. 30 loop
    begin
      execute p_sql;
      return;
    exception when others then
      if sqlerrm = 'tuple concurrently updated' and i < 30 then perform pg_sleep(0.2 + random() * 0.3); else raise; end if;
    end;
  end loop;
end
$f$;

select set_config('anexo.e278_install', 'on', false);

-- 1. K8: the kind of a chain line (closed list, the same words as src/lib/org-ledger-pure.ts kindOf) -----------------------------------------------------------
create or replace function public.org_export_kind231(p_action text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select case
    when p_action in ('member.revoke', 'refused:member.revoke') then 'member_revokes'
    when p_action in ('member.role', 'refused:member.role') then 'role_changes'
    when starts_with(p_action, 'policy.') then 'policy_changes'
    when starts_with(p_action, 'session.') then 'session_kills'
    when starts_with(p_action, 'break_glass.') then 'break_glass'
    when starts_with(p_action, 'mailbox.') then 'mailboxes'
    when starts_with(p_action, 'export.') then 'exports'
    when starts_with(p_action, 'staff.access:') then 'staff_access'
    when p_action = 'risk.scan' then 'scans'
    else 'other' end;
$$;

-- the filter, checked against the closed list (role_changes added); the answer is the normalised filter or {"error":"bad_input"}
create or replace function public.org_export_filter231(p_filter jsonb) returns jsonb
language plpgsql stable set search_path = public, pg_temp as $$
declare f jsonb := coalesce(p_filter, '{}'::jsonb); k jsonb; kinds text[] := array[]::text[]; x text; res text; q text; t1 timestamptz; t2 timestamptz;
begin
  if jsonb_typeof(f) <> 'object' then return jsonb_build_object('error', 'bad_input'); end if;
  k := coalesce(f -> 'kinds', '[]'::jsonb);
  if jsonb_typeof(k) <> 'array' or jsonb_array_length(k) > 12 then return jsonb_build_object('error', 'bad_input'); end if;
  for x in select jsonb_array_elements_text(k) loop
    if x not in ('member_revokes', 'role_changes', 'policy_changes', 'session_kills', 'break_glass', 'mailboxes', 'exports', 'staff_access', 'scans') then return jsonb_build_object('error', 'bad_input'); end if;
    kinds := array_append(kinds, x);
  end loop;
  res := lower(coalesce(f ->> 'result', 'all'));
  if res not in ('all', 'ok', 'refused') then return jsonb_build_object('error', 'bad_input'); end if;
  q := btrim(coalesce(f ->> 'q', ''));
  if char_length(q) > 200 then return jsonb_build_object('error', 'bad_input'); end if;
  begin
    t1 := nullif(f ->> 'from', '')::timestamptz; t2 := nullif(f ->> 'to', '')::timestamptz;
  exception when others then return jsonb_build_object('error', 'bad_input'); end;
  if t1 is not null and t2 is not null and t1 > t2 then return jsonb_build_object('error', 'bad_input'); end if;
  return jsonb_build_object('kinds', to_jsonb(kinds), 'result', res, 'q', q, 'from', t1, 'to', t2);
end;
$$;

-- 2. K9: the risk scan without the MFA signal (edited on its LIVE text, the E228 / E269 way; Windows line ends from the Supabase editor accepted) -----------
do $k9$
declare d text; n text; s1 int; s2 int;
begin
  d := pg_get_functiondef('public.org_risk_scan224(uuid, uuid, text)'::regprocedure);
  if position('admin_no_mfa' in d) = 0 then
    raise notice 'E278: org_risk_scan224 already has no admin_no_mfa block';
  else
    s1 := position('  -- an administrator without MFA' in d);
    s2 := position('  -- a dormant administrator' in d);
    if s1 = 0 or s2 = 0 or s2 <= s1 then
      raise exception 'E278: org_risk_scan224 has a live body this file does not know (the MFA block is not between its two comment lines); nothing changed';
    end if;
    n := substr(d, 1, s1 - 1)
         || E'  -- 25 Dec 2026 (E278, audit K9): no MFA signal. The awam workspace has no second factor (his 10 Nov 2026 law), so it could never be cleared.\n'
         || substr(d, s2);
    n := regexp_replace(n, E'\r\n', E'\n', 'g');
    if position('admin_no_mfa' in n) > 0 or position('not exists (select 1 from public.org_anomalies a' in n) = 0 or position('forbidden' in n) = 0 then
      raise exception 'E278: the new risk scan body failed its own shape check; nothing changed';
    end if;
    execute n;
  end if;
end
$k9$;

-- 3. K9: open admin_no_mfa alerts are cleared once (never deleted); one chain line per company says why ----------------------------------------------------
create or replace function public.org_k9_clear_preview278() returns table (org_id uuid, open_alerts bigint)
language sql stable security definer set search_path = public, pg_temp as $$
  select a.org_id, count(*) from public.org_anomalies a where a.kind = 'admin_no_mfa' and a.state = 'open' group by a.org_id;
$$;

create or replace function public.org_k9_clear278(p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; total bigint := 0; orgs int := 0;
begin
  for r in select * from public.org_k9_clear_preview278() loop
    total := total + r.open_alerts; orgs := orgs + 1;
    if p_apply then
      perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || coalesce(r.org_id::text, '-'), 0));
      update public.org_anomalies set state = 'cleared' where org_id = r.org_id and kind = 'admin_no_mfa' and state = 'open';
      perform public.org_chain_append('anexomail', 'alerts.cleared:admin_no_mfa', r.open_alerts::text || ' cleared: no second factor in this workspace', null, r.org_id);
    end if;
  end loop;
  return jsonb_build_object('ok', true, 'dry_run', not p_apply, 'companies', orgs, 'alerts', total);
end;
$$;

do $clr$
declare v jsonb;
begin
  v := public.org_k9_clear278(true);
  raise notice 'E278 K9 cleared: %', v;
end
$clr$;

-- 4. DRIFT CENSUS and PARITY ----------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_k_drift278() returns table (what text, detail text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'risk_scan_has_mfa', 'org_risk_scan224 still opens admin_no_mfa'
   where position('admin_no_mfa' in pg_get_functiondef('public.org_risk_scan224(uuid, uuid, text)'::regprocedure)) > 0
  union all
  select 'kind_role_changes_missing', 'org_export_kind231 does not name member.role role_changes'
   where public.org_export_kind231('member.role') <> 'role_changes' or public.org_export_kind231('refused:member.role') <> 'role_changes'
  union all
  select 'filter_role_changes_missing', 'org_export_filter231 refuses role_changes'
   where (public.org_export_filter231('{"kinds":["role_changes"]}'::jsonb) ? 'error')
  union all
  select 'open_mfa_alerts', a.org_id::text || ': ' || count(*)::text from public.org_anomalies a where a.kind = 'admin_no_mfa' and a.state = 'open' group by a.org_id;
$$;

-- parity with the screen's closed list (src/lib/org-ledger-pure.ts LEDGER_KINDS + scans + other): every action maps to exactly these words, never another
create or replace function public.org_k_parity278() returns jsonb
language sql stable set search_path = public, pg_temp as $$
  with t(action, want) as (values
    ('member.revoke','member_revokes'), ('refused:member.revoke','member_revokes'), ('member.role','role_changes'), ('refused:member.role','role_changes'),
    ('policy.toggle','policy_changes'), ('session.kill','session_kills'), ('break_glass.grant','break_glass'), ('mailbox.create','mailboxes'),
    ('export.make','exports'), ('staff.access:billing','staff_access'), ('risk.scan','scans'), ('alerts.cleared:admin_no_mfa','other'), ('member.roles','other'))
  select jsonb_build_object('ok', bool_and(public.org_export_kind231(action) = want), 'checked', count(*),
                            'wrong', coalesce(jsonb_agg(action) filter (where public.org_export_kind231(action) <> want), '[]'::jsonb))
    from t;
$$;

-- 5. RIGHTS (after the last function; the catalog race retry helper) ------------------------------------------------------------------------------------------
do $rights$
declare f text;
begin
  foreach f in array array['org_export_kind231(text)', 'org_export_filter231(jsonb)', 'org_k9_clear278(boolean)', 'org_k9_clear_preview278()', 'org_k_parity278()'] loop
    perform pg_temp.e278_ddl(format('revoke all on function public.%s from public, anon, authenticated, service_role', f));
  end loop;
  perform pg_temp.e278_ddl('revoke all on function public.org_k_drift278() from public, anon, authenticated');
  perform pg_temp.e278_ddl('grant execute on function public.org_k_drift278() to service_role');
  perform pg_temp.e278_ddl('revoke all on function public.org_risk_scan224(uuid, uuid, text) from public, anon, authenticated');
  perform pg_temp.e278_ddl('grant execute on function public.org_risk_scan224(uuid, uuid, text) to service_role');
end
$rights$;

-- 6. DDL GUARD: an older body that brings the MFA signal back, or a kind list without role_changes, is refused ----------------------------------------------
create or replace function public.org_k_guard278() returns event_trigger
language plpgsql set search_path = public, pg_temp as $$
declare r record; pr record;
begin
  if current_setting('anexo.e278_install', true) = 'on' then return; end if;
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if r.object_type = 'function' and (r.object_identity like 'public.org_k_drift278(%' or r.object_identity like 'public.org_k_parity278(%') then
        raise exception 'E278 guard: % may not be dropped (refused); disable the event trigger org_k_guard278 on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
  else
    for r in select objid from pg_event_trigger_ddl_commands() where object_type = 'function' loop
      select p.proname, p.prosrc, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
      if pr.nspname = 'public' and pr.proname = 'org_risk_scan224' and pr.prosrc like '%admin_no_mfa%' then
        raise exception 'E278 guard: org_risk_scan224 may not open admin_no_mfa again (refused: no second factor in the awam workspace, his 10 Nov 2026 law)' using errcode = '42501';
      end if;
      if pr.nspname = 'public' and pr.proname in ('org_export_kind231', 'org_export_filter231') and pr.prosrc not like '%role_changes%' then
        raise exception 'E278 guard: % must keep the kind role_changes (refused, audit K8)', pr.proname using errcode = '42501';
      end if;
    end loop;
  end if;
end;
$$;
do $guard$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'org_k_guard278') then
      create event trigger org_k_guard278 on ddl_command_end when tag in ('CREATE FUNCTION', 'ALTER FUNCTION') execute function public.org_k_guard278();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'org_k_guard278_drop') then
      create event trigger org_k_guard278_drop on sql_drop execute function public.org_k_guard278();
    end if;
    perform pg_temp.e278_ddl('alter event trigger org_k_guard278 enable');
    perform pg_temp.e278_ddl('alter event trigger org_k_guard278_drop enable');
  exception when insufficient_privilege then
    raise notice 'E278: the database owner cannot create event triggers here; the doors stand, the DDL guard is not armed';
  end;
end
$guard$;
do $r2$ begin perform pg_temp.e278_ddl('revoke all on function public.org_k_guard278() from public, anon, authenticated, service_role'); end $r2$;

-- 7. SELFTEST (rolled back; at least 10 asserted facts and REFUSAL tests) -------------------------------------------------------------------------------------
create or replace function pg_temp.e278_ok(p boolean, p_what text) returns void language plpgsql as $f$
begin
  if not coalesce(p, false) then raise exception 'E278 selftest failed: %', p_what; end if;
end
$f$;

do $st$
declare o uuid := gen_random_uuid(); u uuid := gen_random_uuid(); v jsonb; refused boolean;
begin
  perform pg_temp.e278_ok(public.org_export_kind231('member.role') = 'role_changes', 'member.role is role_changes');
  perform pg_temp.e278_ok(public.org_export_kind231('refused:member.role') = 'role_changes', 'refused:member.role is role_changes');
  perform pg_temp.e278_ok(public.org_export_kind231('member.revoke') = 'member_revokes', 'member.revoke unchanged');
  perform pg_temp.e278_ok(public.org_export_kind231('member.roles') = 'other', 'a look-alike stays other');
  perform pg_temp.e278_ok(not (public.org_export_filter231('{"kinds":["role_changes","member_revokes"]}'::jsonb) ? 'error'), 'filter accepts role_changes');
  perform pg_temp.e278_ok(public.org_export_filter231('{"kinds":["roles"]}'::jsonb) ->> 'error' = 'bad_input', 'REFUSAL: an unknown kind word refused');
  perform pg_temp.e278_ok(position('admin_no_mfa' in pg_get_functiondef('public.org_risk_scan224(uuid, uuid, text)'::regprocedure)) = 0, 'risk scan has no MFA signal');
  perform pg_temp.e278_ok(position('dormant_admin' in pg_get_functiondef('public.org_risk_scan224(uuid, uuid, text)'::regprocedure)) > 0, 'risk scan keeps dormant admin');
  perform pg_temp.e278_ok(position('impossible_travel' in pg_get_functiondef('public.org_risk_scan224(uuid, uuid, text)'::regprocedure)) > 0, 'risk scan keeps impossible travel');
  perform pg_temp.e278_ok((public.org_k_parity278() ->> 'ok')::boolean, 'parity with the screen closed list');
  perform pg_temp.e278_ok(not exists (select 1 from public.org_k_drift278()), 'drift census empty');
  v := public.org_k9_clear278(false);
  perform pg_temp.e278_ok((v ->> 'dry_run')::boolean and (v ->> 'alerts')::int = 0, 'dry run writes nothing and finds no open MFA alert');
  -- REFUSAL: an older risk scan body with the MFA signal is refused by the guard (only where the guard is armed)
  if exists (select 1 from pg_event_trigger where evtname = 'org_k_guard278' and evtenabled <> 'D') then
    perform set_config('anexo.e278_install', 'off', true);
    refused := false;
    begin
      execute replace(pg_get_functiondef('public.org_risk_scan224(uuid, uuid, text)'::regprocedure), '-- 25 Dec 2026 (E278', '-- admin_no_mfa (E278');
    exception when others then refused := true; end;
    perform pg_temp.e278_ok(refused, 'REFUSAL: the MFA signal cannot come back');
    refused := false;
    begin
      execute $x$create or replace function public.org_export_kind231(p_action text) returns text language sql immutable set search_path = public, pg_temp as $b$ select 'other'::text $b$$x$;
    exception when others then refused := true; end;
    perform pg_temp.e278_ok(refused, 'REFUSAL: a kind list without role_changes refused');
    perform set_config('anexo.e278_install', 'on', true);
  end if;
  raise notice 'E278 selftest passed';
  raise exception using errcode = 'P0E78', message = 'E278 selftest rollback';
exception when sqlstate 'P0E78' then
  raise notice 'E278 selftest rolled back (nothing left behind)';
end
$st$;

-- 8. INSTALL LINE ON THE E225 SYSTEM LEDGER (SHA-256 AND SHA-512 of the changed bodies) --------------------------------------------------------------------------
do $ins$
declare b text;
begin
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null then raise notice 'E278: E225 missing, no install line'; return; end if;
  select string_agg(replace(pg_get_functiondef(p.oid), E'\r', ''), E'\n' order by p.proname) into b from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname in ('org_export_kind231', 'org_export_filter231', 'org_risk_scan224', 'org_k_drift278', 'org_k_parity278', 'org_k9_clear278');
  if not exists (select 1 from public.org_k_drift278())
     and not exists (select 1 from public.org_system_ledger225 where kind = 'install.e278' and payload ->> 'sha256' = encode(sha256(convert_to(b, 'UTF8')), 'hex')) then
    perform public.org_ledger_append225('install.e278', 'org_k_series',
      jsonb_build_object('sha256', encode(sha256(convert_to(b, 'UTF8')), 'hex'), 'sha512', encode(sha512(convert_to(b, 'UTF8')), 'hex')));
  end if;
end
$ins$;

-- 9. RIGHTS AGAIN AT THE VERY END (the selftest above names a function body in a rolled-back probe; the E269 rule wants the last word on rights here)
do $rights_end$
declare f text;
begin
  foreach f in array array['org_export_kind231(text)', 'org_export_filter231(jsonb)', 'org_k9_clear278(boolean)', 'org_k9_clear_preview278()', 'org_k_parity278()', 'org_k_guard278()'] loop
    perform pg_temp.e278_ddl(format('revoke all on function public.%s from public, anon, authenticated, service_role', f));
  end loop;
  perform pg_temp.e278_ddl('revoke all on function public.org_k_drift278() from public, anon, authenticated');
  perform pg_temp.e278_ddl('revoke all on function public.org_risk_scan224(uuid, uuid, text) from public, anon, authenticated');
end
$rights_end$;

select set_config('anexo.e278_install', 'off', false);
