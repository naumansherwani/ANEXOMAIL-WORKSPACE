
-- E278 (SIDE: AWAM main line; his 25 Dec 2026 03:53 PKT order: "PEHLE YEH KHAMIYAN WALA GREEN KERO PHIR HUM WAPIS P7.3 PE JAYE GAY"): the database half of
--   the K series that was found while reading the old role code for P7.3. K6 is GREEN by his paste; this file closes the SQL part of K8 and K9.
-- =============================================================================================================================================================
-- THE ROAD: the Org screens travel WebTransport primary, HTTP/3 fallback (SQL E275 rank 1 and 2); Rust + Tokio + Axum is only the engine that calls these doors.
-- SCHEMA-FIRST: read before writing: org_audit_chain (seq, actor, action, target, ip, hash, prev_hash), org_anomalies (kind, email, detail, severity, state; live
--   state list open, frozen, cleared: docs/cursor-work/live-snapshot/sql/schema-public.sql line 23298), org_members (role, status, mfa).
-- E-SERIES-READ: E224 (org_risk_scan224: impossible travel, admin_no_mfa, dormant admin; org_chain_append; org_member_revoke224 used by K7 in the engine),
--   E231 (org_export_kind231 and org_export_filter231: the closed kind list of the ledger screen and of the export; its DDL guard pattern),
--   E232 (org_member_role_set232 writes the chain line member.role: the kind K8 gives its own name), E225 (org_ledger_append225 install line, SHA-256 AND SHA-512),
--   E277 (the catalog race retry helper for every grant and revoke), E269 (live-text edit rules: Windows line ends, rights after the last function),
--   E245 (org_anomalies kind list widened with admin_no_mfa; the email column is NOT NULL on his live table: the evidence vault keeps only its SHA-256),
--   phase64 (org_chain_append and org_chain_verify: the company chain, its advisory lock key 'org_audit_chain:<org>' is reused here so nothing forks),
--   E240 (class isolation and E238 seat guards on org_members: the selftest data part skips with a notice if a live guard refuses its probe row).
-- ADVANCE-RESEARCH: [K8, K9] Microsoft Entra audit log filters by category (role management is its own category); Google Workspace admin log lists role
--   changes as their own event type. Taken: role changes get their own ledger kind, the same in the screen, the filter and the export.
--   Anexomail has no second factor in the awam workspace (his 10 Nov 2026 law: docs/claude/AWAM-NO-2FA-10NOV.md), so an alert "admin without MFA" can never
--   be cleared by a customer: it is removed at the root, old open alerts of that kind are cleared once (never deleted, a chain line says why).
--   NIST SP 800-92 (log management) and OWASP Logging Cheat Sheet: a change made by the system to security records must leave tamper-evident evidence of
--   what it changed. Taken: every cleared alert gets a row in an append-only evidence vault with SHA-256 AND SHA-512 chained per company, checked when written,
--   no address stored (privacy by design, GDPR Art. 25), and the clearing is itself a line on the company audit chain that names the vault rows.
--   Parity proof against the OLD behaviour (the E222..E227 floor): the old E231 kind function is kept as a temporary copy and every action ever written on the
--   live chain is compared: only member.role and refused:member.role may change, nothing else.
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

-- 3. K9: open admin_no_mfa alerts are cleared once (never deleted) with tamper-evident EVIDENCE ---------------------------------------------------------------
-- 3a. the evidence vault: one row per cleared alert, append-only, SHA-256 AND SHA-512 chained per company, the address never stored (only its SHA-256)
create table if not exists public.org_k9_cleared278 (
  id            bigint generated always as identity primary key,
  org_id        uuid,
  seq           bigint not null check (seq > 0),
  alert_id      uuid not null unique,
  email_sha256  text not null check (email_sha256 ~ '^[0-9a-f]{64}$'),
  detail_sha256 text not null check (detail_sha256 ~ '^[0-9a-f]{64}$'),
  alert_opened  timestamptz,
  chain_seq     bigint,
  prev_sha256   text check (prev_sha256 is null or prev_sha256 ~ '^[0-9a-f]{64}$'),
  row_sha256    text not null check (row_sha256 ~ '^[0-9a-f]{64}$'),
  prev_sha512   text check (prev_sha512 is null or prev_sha512 ~ '^[0-9a-f]{128}$'),
  row_sha512    text not null check (row_sha512 ~ '^[0-9a-f]{128}$'),
  cleared_at    timestamptz not null default clock_timestamp(),
  constraint org_k9_cleared278_seq unique (org_id, seq),
  constraint org_k9_cleared278_link check ((seq = 1) = (prev_sha256 is null) and (prev_sha256 is null) = (prev_sha512 is null))
);

create or replace function public.org_k9_row_text278(p_org uuid, p_seq bigint, p_alert uuid, p_email text, p_detail text, p_opened timestamptz, p_prev text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select concat_ws('|', 'anexo.k9.cleared.v1', coalesce(p_org::text, '-'), p_seq::text, p_alert::text, p_email, p_detail,
                   coalesce(to_char(p_opened at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), '-'), coalesce(p_prev, '-'));
$$;

-- the database checks every line when it is written: order, the line before, both hashes (a forged or reordered line is refused)
create or replace function public.org_k9_cleared_check278() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare last record; t256 text; t512 text;
begin
  perform pg_advisory_xact_lock(hashtextextended('org_k9_cleared278:' || coalesce(new.org_id::text, '-'), 0));
  select c.seq, c.row_sha256, c.row_sha512 into last from public.org_k9_cleared278 c where c.org_id is not distinct from new.org_id order by c.seq desc limit 1;
  if new.seq <> coalesce(last.seq, 0) + 1 then raise exception 'E278 evidence: seq % out of order', new.seq using errcode = '23514'; end if;
  if new.prev_sha256 is distinct from last.row_sha256 or new.prev_sha512 is distinct from last.row_sha512 then
    raise exception 'E278 evidence: the line before does not match' using errcode = '23514';
  end if;
  t256 := encode(sha256(convert_to(public.org_k9_row_text278(new.org_id, new.seq, new.alert_id, new.email_sha256, new.detail_sha256, new.alert_opened, new.prev_sha256), 'UTF8')), 'hex');
  t512 := encode(sha512(convert_to(public.org_k9_row_text278(new.org_id, new.seq, new.alert_id, new.email_sha256, new.detail_sha256, new.alert_opened, new.prev_sha512), 'UTF8')), 'hex');
  if new.row_sha256 <> t256 or new.row_sha512 <> t512 then raise exception 'E278 evidence: hash is not the real hash of the line' using errcode = '23514'; end if;
  return new;
end;
$$;
create or replace function public.org_k9_cleared_frozen278() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  raise exception 'E278 evidence vault is append-only (% refused)', tg_op using errcode = '42501';
end;
$$;
drop trigger if exists org_k9_cleared278_check on public.org_k9_cleared278;
create trigger org_k9_cleared278_check before insert on public.org_k9_cleared278 for each row execute function public.org_k9_cleared_check278();
drop trigger if exists org_k9_cleared278_frozen on public.org_k9_cleared278;
create trigger org_k9_cleared278_frozen before update or delete on public.org_k9_cleared278 for each row execute function public.org_k9_cleared_frozen278();
drop trigger if exists org_k9_cleared278_notrunc on public.org_k9_cleared278;
create trigger org_k9_cleared278_notrunc before truncate on public.org_k9_cleared278 for each statement execute function public.org_k9_cleared_frozen278();
alter table public.org_k9_cleared278 enable always trigger org_k9_cleared278_check;
alter table public.org_k9_cleared278 enable always trigger org_k9_cleared278_frozen;
alter table public.org_k9_cleared278 enable always trigger org_k9_cleared278_notrunc;
alter table public.org_k9_cleared278 enable row level security;
alter table public.org_k9_cleared278 force row level security;
drop policy if exists org_k9_cleared278_deny on public.org_k9_cleared278;
create policy org_k9_cleared278_deny on public.org_k9_cleared278 as restrictive for all to anon, authenticated using (false) with check (false);
drop policy if exists org_k9_cleared278_engine on public.org_k9_cleared278;
create policy org_k9_cleared278_engine on public.org_k9_cleared278 for all to service_role, current_user using (true) with check (true);

-- 3b. the verifier: recomputes both chains of one company (or all), names the first broken line
create or replace function public.org_k9_cleared_verify278(p_org uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r record; po uuid; first boolean := true; p256 text; p512 text; n bigint := 0; bad text := null;
begin
  for r in select * from public.org_k9_cleared278 c where (p_org is null or c.org_id = p_org) order by c.org_id nulls first, c.seq loop
    if first or r.org_id is distinct from po then p256 := null; p512 := null; po := r.org_id; first := false; end if;
    n := n + 1;
    if r.prev_sha256 is distinct from p256 or r.prev_sha512 is distinct from p512 then bad := coalesce(r.org_id::text, '-') || ':' || r.seq || ':link'; exit; end if;
    if r.row_sha256 <> encode(sha256(convert_to(public.org_k9_row_text278(r.org_id, r.seq, r.alert_id, r.email_sha256, r.detail_sha256, r.alert_opened, r.prev_sha256), 'UTF8')), 'hex') then
      bad := coalesce(r.org_id::text, '-') || ':' || r.seq || ':sha256'; exit; end if;
    if r.row_sha512 <> encode(sha512(convert_to(public.org_k9_row_text278(r.org_id, r.seq, r.alert_id, r.email_sha256, r.detail_sha256, r.alert_opened, r.prev_sha512), 'UTF8')), 'hex') then
      bad := coalesce(r.org_id::text, '-') || ':' || r.seq || ':sha512'; exit; end if;
    p256 := r.row_sha256; p512 := r.row_sha512;
  end loop;
  return jsonb_build_object('ok', bad is null, 'checked', n, 'broken_at', bad);
end;
$$;

-- 3c. preview and the clear door (dry run by default; one company at a time under the company chain lock; evidence first, then the state, then the chain line)
create or replace function public.org_k9_clear_preview278() returns table (org_id uuid, open_alerts bigint)
language sql stable security definer set search_path = public, pg_temp as $$
  select a.org_id, count(*) from public.org_anomalies a where a.kind = 'admin_no_mfa' and a.state = 'open' group by a.org_id;
$$;

create or replace function public.org_k9_clear278(p_apply boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; a record; total bigint := 0; orgs int := 0; nseq bigint; p256 text; p512 text; e256 text; d256 text; cseq bigint; done bigint;
begin
  for r in select * from public.org_k9_clear_preview278() loop
    orgs := orgs + 1;
    if not p_apply then total := total + r.open_alerts; continue; end if;
    perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || coalesce(r.org_id::text, '-'), 0));
    cseq := public.org_chain_append('anexomail', 'alerts.cleared:admin_no_mfa', 'no second factor in this workspace (evidence: org_k9_cleared278)', null, r.org_id);
    done := 0;
    for a in select x.id, x.email, x.detail, x.created_at from public.org_anomalies x
              where x.org_id is not distinct from r.org_id and x.kind = 'admin_no_mfa' and x.state = 'open' order by x.created_at, x.id for update loop
      select c.seq, c.row_sha256, c.row_sha512 into nseq, p256, p512 from public.org_k9_cleared278 c where c.org_id is not distinct from r.org_id order by c.seq desc limit 1;
      nseq := coalesce(nseq, 0) + 1;
      e256 := encode(sha256(convert_to(coalesce(lower(a.email), ''), 'UTF8')), 'hex');
      d256 := encode(sha256(convert_to(coalesce(a.detail, ''), 'UTF8')), 'hex');
      insert into public.org_k9_cleared278 (org_id, seq, alert_id, email_sha256, detail_sha256, alert_opened, chain_seq, prev_sha256, row_sha256, prev_sha512, row_sha512)
      values (r.org_id, nseq, a.id, e256, d256, a.created_at, cseq, p256,
              encode(sha256(convert_to(public.org_k9_row_text278(r.org_id, nseq, a.id, e256, d256, a.created_at, p256), 'UTF8')), 'hex'), p512,
              encode(sha512(convert_to(public.org_k9_row_text278(r.org_id, nseq, a.id, e256, d256, a.created_at, p512), 'UTF8')), 'hex'));
      update public.org_anomalies set state = 'cleared' where id = a.id;
      done := done + 1;
    end loop;
    total := total + done;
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
  select 'open_mfa_alerts', coalesce(a.org_id::text, '-') || ': ' || count(*)::text from public.org_anomalies a where a.kind = 'admin_no_mfa' and a.state = 'open' group by a.org_id
  union all
  select 'evidence_chain_broken', coalesce(public.org_k9_cleared_verify278() ->> 'broken_at', '?') where not (public.org_k9_cleared_verify278() ->> 'ok')::boolean
  union all
  select 'cleared_without_evidence', count(*)::text || ' cleared admin_no_mfa alert(s) cleared by E278 have no vault row'
    from public.org_anomalies a join public.org_audit_chain c on c.org_id is not distinct from a.org_id and c.action = 'alerts.cleared:admin_no_mfa'
   where a.kind = 'admin_no_mfa' and a.state = 'cleared' and not exists (select 1 from public.org_k9_cleared278 v where v.alert_id = a.id)
     and c.target like '%(evidence: org_k9_cleared278)%'
  having count(*) > 0
  union all
  select 'evidence_wall_off', t.tgname from pg_trigger t where t.tgrelid = 'public.org_k9_cleared278'::regclass and not t.tgisinternal and t.tgenabled <> 'A'
  union all
  select 'evidence_rls_off', 'org_k9_cleared278 row level security is not forced'
   where not exists (select 1 from pg_class c where c.oid = 'public.org_k9_cleared278'::regclass and c.relrowsecurity and c.relforcerowsecurity)
  union all
  select 'guard_disabled', e.evtname from pg_event_trigger e where e.evtname in ('org_k_guard278', 'org_k_guard278_drop') and e.evtenabled = 'D';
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

-- 4b. PARITY PROOF AGAINST THE OLD BEHAVIOUR: the exact E231 body as a temporary copy; every action ever written on any company chain (and a fixed
--     list of edge words) must map to the same kind as before, except member.role and refused:member.role, which leave 'other' for 'role_changes'.
create or replace function pg_temp.e278_old_kind(p_action text) returns text
language sql immutable as $$
  select case
    when p_action in ('member.revoke', 'refused:member.revoke') then 'member_revokes'
    when starts_with(p_action, 'policy.') then 'policy_changes'
    when starts_with(p_action, 'session.') then 'session_kills'
    when starts_with(p_action, 'break_glass.') then 'break_glass'
    when starts_with(p_action, 'mailbox.') then 'mailboxes'
    when starts_with(p_action, 'export.') then 'exports'
    when starts_with(p_action, 'staff.access:') then 'staff_access'
    when p_action = 'risk.scan' then 'scans'
    else 'other' end;
$$;
do $par$
declare n bigint; bad bigint; f jsonb; w text;
begin
  with acts(a) as (
    select distinct c.action from public.org_audit_chain c
    union select unnest(array['member.role','refused:member.role','member.roles','Member.role','member.role ','refused:member.revoke','policy.','session.x',
                              'break_glass.revoke','mailbox.delete','export.fetch','staff.access:','risk.scan','risk.scans','', 'alerts.cleared:admin_no_mfa']))
  select count(*), count(*) filter (where public.org_export_kind231(a) is distinct from pg_temp.e278_old_kind(a)
                                     and not (a in ('member.role', 'refused:member.role') and public.org_export_kind231(a) = 'role_changes'))
    into n, bad from acts;
  if bad > 0 then raise exception 'E278 parity: % action(s) changed kind beyond member.role; nothing kept', bad; end if;
  -- the filter: every old allowed word and every old refusal answers exactly as before
  foreach w in array array['member_revokes','policy_changes','session_kills','break_glass','mailboxes','exports','staff_access','scans'] loop
    f := public.org_export_filter231(jsonb_build_object('kinds', jsonb_build_array(w), 'result', 'ok', 'q', ' a ', 'from', '2026-01-01', 'to', '2026-12-31'));
    if f ? 'error' or f -> 'kinds' <> jsonb_build_array(w) or f ->> 'result' <> 'ok' or f ->> 'q' <> 'a' then raise exception 'E278 parity: filter word % changed', w; end if;
  end loop;
  if not (public.org_export_filter231('[]'::jsonb) ? 'error') or not (public.org_export_filter231('{"result":"maybe"}'::jsonb) ? 'error')
     or not (public.org_export_filter231('{"from":"2026-02-01","to":"2026-01-01"}'::jsonb) ? 'error')
     or not (public.org_export_filter231(jsonb_build_object('kinds', to_jsonb(array_fill('scans'::text, array[13])))) ? 'error') then
    raise exception 'E278 parity: an old refusal of the filter no longer refuses';
  end if;
  raise notice 'E278 parity with the old E231 behaviour: % actions compared, 0 changed beyond member.role', n;
end
$par$;

-- 5. RIGHTS (after the last function; the catalog race retry helper) ------------------------------------------------------------------------------------------
do $rights$
declare f text;
begin
  foreach f in array array['org_export_kind231(text)', 'org_export_filter231(jsonb)', 'org_k9_clear278(boolean)', 'org_k9_clear_preview278()', 'org_k_parity278()'] loop
    perform pg_temp.e278_ddl(format('revoke all on function public.%s from public, anon, authenticated, service_role', f));
  end loop;
  perform pg_temp.e278_ddl('revoke all on function public.org_k_drift278() from public, anon, authenticated');
  perform pg_temp.e278_ddl('grant execute on function public.org_k_drift278() to service_role');
  foreach f in array array['org_k9_row_text278(uuid, bigint, uuid, text, text, timestamptz, text)', 'org_k9_cleared_check278()', 'org_k9_cleared_frozen278()'] loop
    perform pg_temp.e278_ddl(format('revoke all on function public.%s from public, anon, authenticated, service_role', f));
  end loop;
  perform pg_temp.e278_ddl('revoke all on function public.org_k9_cleared_verify278(uuid) from public, anon, authenticated');
  perform pg_temp.e278_ddl('grant execute on function public.org_k9_cleared_verify278(uuid) to service_role');
  perform pg_temp.e278_ddl('revoke all on table public.org_k9_cleared278 from public, anon, authenticated, service_role');
  perform pg_temp.e278_ddl('grant select on table public.org_k9_cleared278 to service_role');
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
      if (r.object_type = 'function' and (r.object_identity like 'public.org_k_drift278(%' or r.object_identity like 'public.org_k_parity278(%'
                                          or r.object_identity like 'public.org_k9_cleared_verify278(%' or r.object_identity like 'public.org_k9_cleared_check278(%'))
         or (r.object_type = 'table' and r.object_identity = 'public.org_k9_cleared278')
         or (r.object_type = 'trigger' and r.object_identity like 'org_k9_cleared278_%') then
        raise exception 'E278 guard: % may not be dropped (refused); disable the event trigger org_k_guard278 on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
  else
    for r in select objid, object_type from pg_event_trigger_ddl_commands() where object_type = 'table' and object_identity = 'public.org_k9_cleared278' loop
      if exists (select 1 from pg_trigger t where t.tgrelid = 'public.org_k9_cleared278'::regclass and not t.tgisinternal and t.tgenabled <> 'A')
         or not exists (select 1 from pg_class c where c.oid = 'public.org_k9_cleared278'::regclass and c.relrowsecurity and c.relforcerowsecurity) then
        raise exception 'E278 guard: the evidence vault must keep its ENABLE ALWAYS walls and forced row level security (refused)' using errcode = '42501';
      end if;
    end loop;
    for r in select objid, object_type from pg_event_trigger_ddl_commands() where object_type = 'function' loop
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
      create event trigger org_k_guard278 on ddl_command_end when tag in ('CREATE FUNCTION', 'ALTER FUNCTION', 'ALTER TABLE') execute function public.org_k_guard278();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'org_k_guard278_drop') then
      create event trigger org_k_guard278_drop on sql_drop execute function public.org_k_guard278();
    end if;
    if exists (select 1 from pg_event_trigger where evtname = 'org_k_guard278' and not ('ALTER TABLE' = any (evttags))) then
      drop event trigger org_k_guard278;
      create event trigger org_k_guard278 on ddl_command_end when tag in ('CREATE FUNCTION', 'ALTER FUNCTION', 'ALTER TABLE') execute function public.org_k_guard278();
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
  -- DATA PART: a real open admin_no_mfa alert is cleared with evidence; the scan of a company with an admin without a second factor opens no MFA alert
  begin
    insert into public.org_anomalies (org_id, kind, email, detail, severity, state) values (o, 'admin_no_mfa', 'owner.e278@selftest.invalid', 'old alert', 'high', 'open');
    insert into public.org_members (org_id, user_id, email, role, status, mfa) values (o, u, 'owner.e278@selftest.invalid', 'owner', 'active', false);
  exception when others then
    raise notice 'E278 selftest: data part skipped (a live guard refused the probe rows: %)', sqlerrm; o := null;
  end;
  if o is not null then
    v := public.org_k9_clear278(true);
    perform pg_temp.e278_ok((v ->> 'alerts')::int >= 1, 'the open MFA alert is cleared');
    perform pg_temp.e278_ok(not exists (select 1 from public.org_anomalies where org_id = o and kind = 'admin_no_mfa' and state = 'open'), 'no open MFA alert left');
    perform pg_temp.e278_ok(exists (select 1 from public.org_anomalies where org_id = o and kind = 'admin_no_mfa' and state = 'cleared'), 'cleared, never deleted');
    perform pg_temp.e278_ok(exists (select 1 from public.org_k9_cleared278 where org_id = o and seq = 1 and email_sha256 = encode(sha256(convert_to('owner.e278@selftest.invalid', 'UTF8')), 'hex')), 'evidence row with the SHA-256 of the address');
    perform pg_temp.e278_ok(not exists (select 1 from public.org_k9_cleared278 c where c.org_id = o and (c.row_sha256 like '%@%' or c.email_sha256 like '%selftest%')), 'no address in the vault');
    perform pg_temp.e278_ok((public.org_k9_cleared_verify278(o) ->> 'ok')::boolean, 'evidence chain verifies (SHA-256 AND SHA-512)');
    perform pg_temp.e278_ok(exists (select 1 from public.org_audit_chain where org_id = o and action = 'alerts.cleared:admin_no_mfa'), 'a company chain line says why');
    perform pg_temp.e278_ok(exists (select 1 from public.org_chain_verify(o) x where x.ok), 'the company chain still verifies');
    v := public.org_risk_scan224(o, null, 'e278 selftest');
    perform pg_temp.e278_ok((v ->> 'ok')::boolean and not (coalesce(v -> 'by_kind', '{}'::jsonb) ? 'admin_no_mfa'), 'the scan of an admin without a second factor opens no MFA alert');
    perform pg_temp.e278_ok(coalesce((v -> 'by_kind' ->> 'dormant_admin')::int, 0) = 1, 'the scan still opens the dormant admin alert (it really ran)');
    refused := false; begin update public.org_k9_cleared278 set detail_sha256 = repeat('0', 64) where org_id = o; exception when others then refused := true; end;
    perform pg_temp.e278_ok(refused, 'REFUSAL: an evidence line cannot be changed');
    refused := false; begin delete from public.org_k9_cleared278 where org_id = o; exception when others then refused := true; end;
    perform pg_temp.e278_ok(refused, 'REFUSAL: an evidence line cannot be deleted');
    refused := false;
    begin
      insert into public.org_k9_cleared278 (org_id, seq, alert_id, email_sha256, detail_sha256, prev_sha256, row_sha256, prev_sha512, row_sha512)
      select o, 2, gen_random_uuid(), repeat('a', 64), repeat('b', 64), row_sha256, repeat('c', 64), row_sha512, repeat('d', 128) from public.org_k9_cleared278 where org_id = o and seq = 1;
    exception when others then refused := true; end;
    perform pg_temp.e278_ok(refused, 'REFUSAL: a forged evidence line (wrong hash) is refused by the database');
    begin
      perform set_config('session_replication_role', 'replica', true);
      refused := false;
      begin delete from public.org_k9_cleared278 where org_id = o; exception when others then refused := true; end;
      perform set_config('session_replication_role', 'origin', true);
      perform pg_temp.e278_ok(refused, 'REFUSAL: replica mode does not bypass the vault walls (ENABLE ALWAYS)');
    exception when insufficient_privilege then
      raise notice 'E278 selftest: replica mode may not be set by this role (managed database); the walls stay ENABLE ALWAYS, checked by CHECK_E278';
    end;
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
   where n.nspname = 'public' and p.proname in ('org_export_kind231', 'org_export_filter231', 'org_risk_scan224', 'org_k_drift278', 'org_k_parity278', 'org_k9_clear278',
                                                 'org_k9_cleared_check278', 'org_k9_cleared_verify278', 'org_k9_row_text278');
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
  foreach f in array array['org_export_kind231(text)', 'org_export_filter231(jsonb)', 'org_k9_clear278(boolean)', 'org_k9_clear_preview278()', 'org_k_parity278()', 'org_k_guard278()',
                           'org_k9_row_text278(uuid, bigint, uuid, text, text, timestamptz, text)', 'org_k9_cleared_check278()', 'org_k9_cleared_frozen278()'] loop
    perform pg_temp.e278_ddl(format('revoke all on function public.%s from public, anon, authenticated, service_role', f));
  end loop;
  perform pg_temp.e278_ddl('revoke all on function public.org_k_drift278() from public, anon, authenticated');
  perform pg_temp.e278_ddl('revoke all on function public.org_k9_cleared_verify278(uuid) from public, anon, authenticated');
  perform pg_temp.e278_ddl('revoke insert, update, delete, truncate, references, trigger on table public.org_k9_cleared278 from public, anon, authenticated, service_role');
  perform pg_temp.e278_ddl('revoke all on function public.org_risk_scan224(uuid, uuid, text) from public, anon, authenticated');
end
$rights_end$;

select set_config('anexo.e278_install', 'off', false);
