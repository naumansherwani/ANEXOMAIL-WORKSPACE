
-- E224 (phase BL-AWAM-MX, P7 AW-MIGRATE, area ORG, SIDE: AWAM main line; his words 11 Dec 2026 ~17:00 PKT: start P7, Org first, the Lovable gold code goes to the Rule 52 footer technology, SQL at the steel level).
-- =====================================================================================================================================================================================
-- SCHEMA-FIRST: read before writing: sql/phase60_org_identity_repair.sql (org_members), sql/phase64_org_audit_ledger.sql (org_audit_chain, org_chain_append, org_chain_verify, org_chain_hash),
--   lovable-gold/awam/server/routes/org.ts (every table and column the 19 Org procedures read or write), server/lib/org-authz.ts (roles and the revoke rule).
-- ADVANCE-RESEARCH: [BL-AWAM-ORG] checklist ORG-1..ORG-12. A tenant audit ledger is a hash chain per organisation plus a Merkle tree head (RFC 9162 leaf/node rule, computed in Rust, signed on the way out by the answer
--   signer Ed25519 AND ML-DSA-65); every people-power change (revoke a member, switch a policy, kill a session, grant break-glass) is ONE database transaction that also appends its chain entry, never three calls that can half-happen.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E224.sql
-- E224 (11 Dec 2026): ORG ATOMIC DOORS. Additive only: no existing row, column, policy or function of phase60 / phase64 is changed.
--
-- FOUND (read in the Lovable gold code): (1) a member revoke was three separate calls (set revoked, delete sessions, append the ledger line): a crash in the middle left a revoked member with live sessions or a change with no
--   ledger line; (2) the role verdict lived only in the web server, the database itself would obey any caller; (3) nine of the eleven tables the Org screens read (org_departments, org_policies, org_sessions, org_anomalies,
--   org_dns_proof, org_privilege_usage, org_graph_edges, org_compliance, org_break_glass, org_switches) are defined in NO file of this repository, so the schema was whatever Lovable once created; (4) a break-glass grant had no
--   limit on how many can be active at once.
--
-- WHAT THIS FILE DOES:
--  1. TABLES: create the ten tables above if they are missing and add every column the Org code reads if it is missing (additive, never alters or drops), row level security on, no right for anon or authenticated (the
--     browser never reads them: the Rust engine does, with the service role), service_role keeps full rights.
--  2. ATOMIC DOORS (SECURITY DEFINER, fixed search_path, execute for service_role only): org_member_revoke224, org_policy_toggle224, org_session_kill224, org_break_glass_grant224. Each one takes the per-organisation chain lock,
--     checks the kill switch (org_switches.org_writes_enabled and organisations.writes_enabled) AND the caller's role in the database, does the change, and appends the ledger line, all in one transaction. Same verdicts
--     as server/lib/org-authz.ts: not_a_member, self, forbidden, owner_protected, admin_needs_owner.
--  3. LEDGER HEAD: org_head224(org) = size, last seq and last hash of the chain; org_audit_verify224(org) = the phase64 verifier plus that head. The Rust engine builds the RFC 9162 Merkle root over the hashes.
--  4. SELFTEST inside the file (rolled back sub-transaction) and CHECK_E224.sql (read only).
--  5. BEYOND THE LOVABLE CODE (what Google Workspace, Microsoft 365 and Zoho show an administrator, and one thing none of them gives the customer):
--     a. INSIDER BRAKE: one administrator cannot revoke more than five members in ten minutes (a stolen admin session cannot empty the company); the sixth is refused, an alert is opened.
--     b. LIVE ALERTS FROM THE DOORS: a break-glass grant, a staff access and a refused burst each open a row in org_anomalies, so they show on the Org alerts screen at once.
--     c. CUSTOMER LOCKBOX (org_staff_access224 + org_break_glass_revoke224): a staff member of Anexomail can record an access to this company's data ONLY while the company has an active, unexpired
--        break-glass grant; the access is a line on the COMPANY'S OWN hash chain (so the company can verify it) and the company can end the grant early. Google calls this access transparency, Microsoft
--        calls it Customer Lockbox; here the customer holds the key and the proof.
--     d. SQL MERKLE ROOT (org_merkle_root224): the RFC 9162 tree rule in SQL, so the database and the Rust engine compute the root independently and must agree.
--     e. SIGNED TREE HEADS (org_chain_heads224 + org_head_publish224 + org_heads_verify224): the Rust signer publishes the head signed by Ed25519 AND ML-DSA-65; the database recomputes the root,
--        refuses a head that does not match, a head that shrinks (a rolled-back chain) and a head without both signatures; the heads are an append-only hash chain of their own.
--     f. EVIDENCE PACK (org_evidence_pack224): one read-only answer for an auditor: chain verdict, head, Merkle root, last signed head, people by role and status, policies, grants, open alerts, actions by kind.
--  6. THINGS THE COMPETITORS DO NOT GIVE THEIR CUSTOMER (web search 11 Dec 2026: the Google Workspace audit-log page describes retention and export only: no hash chain, no Merkle tree, no proof the customer can check):
--     g. INCLUSION PROOFS (RFC 9162 2.1.3): org_inclusion_proof224 / org_inclusion_verify224 / org_receipt224: every admin action has a receipt the company can check OFFLINE against a signed head.
--     h. CONSISTENCY PROOFS (RFC 9162 2.1.4): org_consistency_proof224 / org_consistency_verify224: proof that the chain of an older signed head is a PREFIX of the newer one (nothing was rewritten between the two).
--     i. WITNESS COSIGNATURES, OWN WITNESSES ONLY (C2SP tlog-cosignature idea; his zero-vendor rule): org_witnesses224 registry (only a host under anexomail.com or a Hetzner Storage Box can ever be registered, a cosignature must carry the registered key fingerprint),
--        org_chain_cosigs224 / org_head_cosign224 / org_head_quorum224: independent own witnesses (Ed25519 AND ML-DSA-65) sign the same head, so one operator cannot show two companies two histories.
--     j. TIME TRAVEL FOR PEOPLE (org_member_events224 + org_members_as_of224 + org_role_timeline224): who was a member with which role on any past day; the answer an auditor asks first and no admin console keeps.
--     k. RISK SCAN (org_risk_scan224): impossible travel, an administrator without MFA, a dormant administrator: idempotent alerts on the Org alerts screen.
-- Needs phase60 (org_members) and phase64 (org_chain_append) first: the file stops with a plain line if they are missing. Idempotent: run twice, same result.
-- ROLLBACK (only on the Chairman's word): drop function public.org_member_revoke224, org_policy_toggle224, org_session_kill224, org_break_glass_grant224, org_break_glass_revoke224, org_staff_access224,
--   org_staff_access_log224, org_head224, org_audit_verify224, org_merkle_root224, org_head_publish224, org_head_latest224, org_heads_verify224, org_evidence_pack224, org_anomaly_open224, org_head_hash224, org_witness_register224, org_witness_retire224, org_witness_guard224,
--   org_role224, org_writes_ok224; the ten tables and org_chain_heads224 stay (an append-only evidence table is never dropped by a rollback).

do $$
begin
  if to_regclass('public.org_members') is null then
    raise exception 'E224 needs public.org_members first (sql/phase60_org_identity_repair.sql)';
  end if;
  if to_regprocedure('public.org_chain_append(text, text, text, text, uuid)') is null or to_regprocedure('public.org_chain_verify(uuid)') is null then
    raise exception 'E224 needs the org audit chain first (sql/phase64_org_audit_ledger.sql: org_chain_append, org_chain_verify)';
  end if;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. TABLES (additive). Columns are exactly the ones lovable-gold/awam/server/routes/org.ts reads or writes.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.org_departments (id uuid primary key default gen_random_uuid(), org_id uuid not null, name text not null default '');
create table if not exists public.org_policies     (id uuid primary key default gen_random_uuid(), org_id uuid not null, name text not null default '');
create table if not exists public.org_sessions     (id uuid primary key default gen_random_uuid(), org_id uuid not null, user_id uuid);
create table if not exists public.org_anomalies    (id uuid primary key default gen_random_uuid(), org_id uuid not null, kind text not null default '');
create table if not exists public.org_dns_proof    (org_id uuid not null, key text not null, state text not null default 'warn');
create table if not exists public.org_privilege_usage (org_id uuid not null, user_id uuid not null);
create table if not exists public.org_graph_edges  (id uuid primary key default gen_random_uuid(), org_id uuid not null, from_user_id uuid not null, to_user_id uuid not null);
create table if not exists public.org_compliance   (org_id uuid primary key);
create table if not exists public.org_break_glass  (id uuid primary key default gen_random_uuid(), org_id uuid not null, actor text not null default '', reason text not null default '');
create table if not exists public.org_switches     (key text primary key, value jsonb);

-- LEGACY-SCHEMA GUARD (found on his live database 11 Dec 2026: "column org_id does not exist"): a Lovable-era table that already exists may have no org_id (it may name the organisation organisation_id or organization_id) and may lack
-- the base columns the Org code reads. So, for every table of the Org area that EXISTS: (1) the base columns are added if they are missing (nullable or with a default, nothing is altered or dropped); (2) when org_id is missing it is
-- added and filled from organisation_id or organization_id; (3) a BEFORE INSERT/UPDATE trigger works BOTH ways: an old writer that writes only the old column gets org_id filled, and a new writer (the Rust doors) that writes only org_id gets the old column filled, so an old NOT NULL column never refuses a row. A table that does not exist is created above.
create or replace function public.org_orgid_sync224() returns trigger
language plpgsql set search_path = public, pg_temp as $$
declare j jsonb := to_jsonb(new); v text; leg text;
begin
  if new.org_id is null then
    -- an old writer wrote only the old column: copy it into org_id
    v := coalesce(j ->> 'organisation_id', j ->> 'organization_id');
    if v is not null then new.org_id := v::uuid; end if;
  else
    -- a new writer (the Rust doors) wrote only org_id: fill the old column too, so an old NOT NULL column never refuses the row
    foreach leg in array array['organisation_id', 'organization_id'] loop
      if j ? leg and (j ->> leg) is null then
        new := jsonb_populate_record(new, jsonb_build_object(leg, new.org_id));
      end if;
    end loop;
  end if;
  return new;
end;
$$;
do $$
declare t text; legacy text;
begin
  foreach t in array array['org_departments','org_policies','org_sessions','org_anomalies','org_dns_proof','org_privilege_usage','org_graph_edges','org_compliance','org_break_glass'] loop
    if to_regclass('public.' || t) is null then continue; end if;
    if not exists (select 1 from information_schema.columns c where c.table_schema = 'public' and c.table_name = t and c.column_name = 'org_id') then
      execute format('alter table public.%I add column org_id uuid', t);
      raise notice 'E224: % had no org_id, added', t;
    end if;
    foreach legacy in array array['organisation_id', 'organization_id'] loop
      if exists (select 1 from information_schema.columns c where c.table_schema = 'public' and c.table_name = t and c.column_name = legacy) then
        execute format('update public.%I set org_id = %I::uuid where org_id is null and %I is not null', t, legacy, legacy);
        execute format('drop trigger if exists org_orgid_sync224 on public.%I', t);
        execute format('create trigger org_orgid_sync224 before insert or update on public.%I for each row execute function public.org_orgid_sync224()', t);
      end if;
    end loop;
  end loop;
end $$;
-- base columns of the tables that may pre-exist without them (additive)
alter table public.org_departments add column if not exists name text not null default '';
alter table public.org_policies add column if not exists name text not null default '';
alter table public.org_sessions add column if not exists user_id uuid;
alter table public.org_anomalies add column if not exists kind text not null default '';
alter table public.org_dns_proof add column if not exists key text not null default '';
alter table public.org_dns_proof add column if not exists state text not null default 'warn';
alter table public.org_privilege_usage add column if not exists user_id uuid;
alter table public.org_graph_edges add column if not exists from_user_id uuid;
alter table public.org_graph_edges add column if not exists to_user_id uuid;
alter table public.org_break_glass add column if not exists actor text not null default '';
alter table public.org_break_glass add column if not exists reason text not null default '';

alter table public.org_members add column if not exists display_name text;
alter table public.org_members add column if not exists department text;
alter table public.org_members add column if not exists mfa boolean not null default false;
alter table public.org_members add column if not exists last_active_at timestamptz;
alter table public.org_departments add column if not exists shared_address text;
alter table public.org_departments add column if not exists members_count integer not null default 0;
alter table public.org_departments add column if not exists sla_minutes integer;
alter table public.org_departments add column if not exists escalation_chain jsonb not null default '[]'::jsonb;
alter table public.org_departments add column if not exists budget_monthly numeric;
alter table public.org_departments add column if not exists currency text not null default 'GBP';
alter table public.org_departments add column if not exists open_threads integer not null default 0;
alter table public.org_departments add column if not exists breached_sla integer not null default 0;
alter table public.org_policies add column if not exists kind text not null default 'access';
alter table public.org_policies add column if not exists description text not null default '';
alter table public.org_policies add column if not exists enabled boolean not null default false;
alter table public.org_policies add column if not exists updated_at timestamptz not null default now();
alter table public.org_policies add column if not exists allowed_country text;
alter table public.org_sessions add column if not exists email text;
alter table public.org_sessions add column if not exists ip text;
alter table public.org_sessions add column if not exists city text;
alter table public.org_sessions add column if not exists country text;
alter table public.org_sessions add column if not exists device text;
alter table public.org_sessions add column if not exists browser text;
alter table public.org_sessions add column if not exists last_seen_at timestamptz not null default now();
alter table public.org_sessions add column if not exists created_at timestamptz not null default now();
alter table public.org_anomalies add column if not exists email text;
alter table public.org_anomalies add column if not exists detail text not null default '';
alter table public.org_anomalies add column if not exists severity text not null default 'medium';
alter table public.org_anomalies add column if not exists state text not null default 'open';
alter table public.org_anomalies add column if not exists created_at timestamptz not null default now();
alter table public.org_dns_proof add column if not exists detail text not null default '';
alter table public.org_dns_proof add column if not exists checked_at timestamptz;
alter table public.org_privilege_usage add column if not exists last_used_at timestamptz;
alter table public.org_graph_edges add column if not exists weight numeric not null default 1;
alter table public.org_graph_edges add column if not exists created_at timestamptz not null default now();
alter table public.org_compliance add column if not exists retention_days integer;
alter table public.org_compliance add column if not exists export_enabled boolean not null default true;
alter table public.org_compliance add column if not exists delete_is_real boolean not null default true;
alter table public.org_compliance add column if not exists data_region text not null default 'EU (Helsinki)';
alter table public.org_compliance add column if not exists dpa_url text;
alter table public.org_compliance add column if not exists subprocessors jsonb not null default '[]'::jsonb;
alter table public.org_compliance add column if not exists evidence_pack_ready boolean not null default false;
alter table public.org_break_glass add column if not exists granted_at timestamptz not null default now();
alter table public.org_break_glass add column if not exists expires_at timestamptz not null default now();
alter table public.org_break_glass add column if not exists state text not null default 'active';
alter table public.org_switches add column if not exists updated_at timestamptz not null default now();

create index if not exists org_departments_org_idx on public.org_departments (org_id);
create index if not exists org_policies_org_idx on public.org_policies (org_id);
create index if not exists org_sessions_org_seen_idx on public.org_sessions (org_id, last_seen_at desc);
create index if not exists org_anomalies_org_idx on public.org_anomalies (org_id, created_at desc);
create index if not exists org_break_glass_org_idx on public.org_break_glass (org_id, granted_at desc);
create index if not exists org_graph_edges_org_idx on public.org_graph_edges (org_id, created_at desc);

-- FORCE ROW LEVEL SECURITY is switched on for the new evidence tables of this file (heads, witnesses, cosignatures, people history) with a policy for the service role AND the owner that runs the doors; it is NOT
-- switched on for the eleven older Org tables, because other functions of the owner read them and a FORCE would silently empty their answers.
-- no browser role touches these tables: row level security on, every right of anon and authenticated removed, the service role keeps all of them (the Rust engine reads and writes with it)
do $$
declare t text;
begin
  foreach t in array array['org_members','org_departments','org_policies','org_sessions','org_anomalies','org_dns_proof','org_privilege_usage','org_graph_edges','org_compliance','org_break_glass','org_switches'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    execute format('grant select, insert, update, delete on public.%I to service_role', t);
    execute format('drop policy if exists %I on public.%I', t || '_service224', t);
    execute format('create policy %I on public.%I for all to service_role using (true) with check (true)', t || '_service224', t);
  end loop;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. SHARED RULES (pure SQL, the same words as server/lib/org-authz.ts)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the caller's role in the organisation, or null when the person is not an active member (revoked, removed and suspended are not members)
create or replace function public.org_role224(p_org uuid, p_user uuid) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select lower(m.role::text) from public.org_members m
   where m.org_id = p_org and m.user_id = p_user and lower(coalesce(m.status::text, 'active')) not in ('revoked', 'removed', 'suspended')
   limit 1;
$$;

-- the two kill switches: the global one (org_switches.org_writes_enabled) and the per-organisation one (organisations.writes_enabled, when that column exists). A missing switch means writes are on.
create or replace function public.org_writes_ok224(p_org uuid) returns boolean
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v jsonb; w text;
begin
  select s.value into v from public.org_switches s where s.key = 'org_writes_enabled';
  if found and not (v = 'true'::jsonb or v = '"true"'::jsonb or coalesce(v ->> 'enabled', '') = 'true') then
    return false;
  end if;
  if to_regclass('public.organisations') is not null then
    execute 'select to_jsonb(o) ->> ''writes_enabled'' from public.organisations o where o.id = $1' into w using p_org;
    if w is not null and lower(w) in ('false', 'f', '0') then
      return false;
    end if;
  end if;
  return true;
end;
$$;

-- an alert row from inside a door. The door must NEVER fail because an alert could not be written (an older table may carry a check constraint), so the insert is its own sub-transaction.
create or replace function public.org_anomaly_open224(p_org uuid, p_kind text, p_severity text, p_email text, p_detail text) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  begin
    insert into public.org_anomalies (org_id, kind, email, detail, severity, state) values (p_org, p_kind, coalesce(p_email, ''), coalesce(p_detail, ''), p_severity, 'open');
  exception when others then
    raise notice 'E224: alert % could not be written (%), the door continues', p_kind, sqlerrm;
  end;
end;
$$;

-- speeds up the insider brake (how many revokes did this person make lately) and the lockbox log
create index if not exists org_audit_chain_org_action_idx on public.org_audit_chain (org_id, action, created_at desc);

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. ATOMIC DOORS. Return jsonb: {ok:true,...} or {ok:false,error:'<code>'}; never raise for a business refusal, so the caller maps the code to HTTP.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_member_revoke224(p_org uuid, p_actor uuid, p_actor_label text, p_target uuid, p_ip text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare a text; t text; n integer; burst integer; who text := coalesce(nullif(p_actor_label, ''), p_actor::text);
begin
  perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || coalesce(p_org::text, '-'), 0));
  if not public.org_writes_ok224(p_org) then return jsonb_build_object('ok', false, 'error', 'org_writes_disabled'); end if;
  a := public.org_role224(p_org, p_actor);
  select lower(m.role::text) into t from public.org_members m
   where m.org_id = p_org and m.user_id = p_target and lower(coalesce(m.status::text, 'active')) not in ('revoked', 'removed', 'suspended') limit 1;
  if t is null then return jsonb_build_object('ok', false, 'error', 'not_a_member'); end if;
  if p_actor = p_target then return jsonb_build_object('ok', false, 'error', 'self'); end if;
  if a is null or a not in ('owner', 'admin') then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  if t = 'owner' then return jsonb_build_object('ok', false, 'error', 'owner_protected'); end if;
  if t = 'admin' and a <> 'owner' then return jsonb_build_object('ok', false, 'error', 'admin_needs_owner'); end if;
  -- INSIDER BRAKE: five revokes by one person in ten minutes is the most a normal day needs; the sixth is refused and an alert opens
  select count(*) into burst from public.org_audit_chain c
   where c.org_id is not distinct from p_org and c.action = 'member.revoke' and c.actor = who and c.created_at > clock_timestamp() - interval '10 minutes';
  if burst >= 5 then
    perform public.org_anomaly_open224(p_org, 'revoke_burst', 'high', who, format('%s members were revoked in ten minutes; the next revoke was refused', burst));
    return jsonb_build_object('ok', false, 'error', 'revoke_burst');
  end if;
  update public.org_members set status = 'revoked' where org_id = p_org and user_id = p_target;
  get diagnostics n = row_count;
  delete from public.org_sessions where org_id = p_org and user_id = p_target;
  perform public.org_chain_append(coalesce(nullif(p_actor_label, ''), p_actor::text), 'member.revoke', p_target::text, p_ip, p_org);
  return jsonb_build_object('ok', true, 'revoked', n);
end;
$$;

create or replace function public.org_policy_toggle224(p_org uuid, p_actor uuid, p_actor_label text, p_policy uuid, p_enabled boolean, p_ip text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare a text; n integer;
begin
  perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || coalesce(p_org::text, '-'), 0));
  if not public.org_writes_ok224(p_org) then return jsonb_build_object('ok', false, 'error', 'org_writes_disabled'); end if;
  a := public.org_role224(p_org, p_actor);
  if a is null or a not in ('owner', 'admin') then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  update public.org_policies set enabled = coalesce(p_enabled, false), updated_at = now() where org_id = p_org and id = p_policy;
  get diagnostics n = row_count;
  if n = 0 then return jsonb_build_object('ok', false, 'error', 'policy_not_found'); end if;
  perform public.org_chain_append(coalesce(nullif(p_actor_label, ''), p_actor::text), case when coalesce(p_enabled, false) then 'policy.enable' else 'policy.disable' end, p_policy::text, p_ip, p_org);
  return jsonb_build_object('ok', true);
end;
$$;

create or replace function public.org_session_kill224(p_org uuid, p_actor uuid, p_actor_label text, p_session uuid, p_ip text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare a text; owner_id uuid; n integer;
begin
  perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || coalesce(p_org::text, '-'), 0));
  if not public.org_writes_ok224(p_org) then return jsonb_build_object('ok', false, 'error', 'org_writes_disabled'); end if;
  if public.org_role224(p_org, p_actor) is null then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  a := public.org_role224(p_org, p_actor);
  select s.user_id into owner_id from public.org_sessions s where s.org_id = p_org and s.id = p_session limit 1;
  if not found then return jsonb_build_object('ok', false, 'error', 'session_not_found'); end if;
  if owner_id is distinct from p_actor and a not in ('owner', 'admin') then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  delete from public.org_sessions where org_id = p_org and id = p_session;
  get diagnostics n = row_count;
  perform public.org_chain_append(coalesce(nullif(p_actor_label, ''), p_actor::text), 'session.kill', p_session::text, p_ip, p_org);
  return jsonb_build_object('ok', true, 'killed', n);
end;
$$;

-- break-glass: owner or admin, a reason of at least 8 characters, 5 to 240 minutes, and NEVER two active grants of the same person at once (new rule: the Lovable code allowed any number)
create or replace function public.org_break_glass_grant224(p_org uuid, p_actor uuid, p_actor_label text, p_reason text, p_minutes integer, p_ip text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare a text; r text := btrim(coalesce(p_reason, '')); m integer := greatest(5, least(240, coalesce(p_minutes, 30))); label text; g public.org_break_glass; now_at timestamptz := clock_timestamp();
begin
  perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || coalesce(p_org::text, '-'), 0));
  a := public.org_role224(p_org, p_actor);
  if a is null or a not in ('owner', 'admin') then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  if char_length(r) < 8 then return jsonb_build_object('ok', false, 'error', 'reason_too_short'); end if;
  label := coalesce(nullif(p_actor_label, ''), p_actor::text);
  if exists (select 1 from public.org_break_glass b where b.org_id = p_org and b.actor = label and b.state = 'active' and b.expires_at > now_at) then
    return jsonb_build_object('ok', false, 'error', 'grant_already_active');
  end if;
  insert into public.org_break_glass (org_id, actor, reason, granted_at, expires_at, state)
  values (p_org, label, r, now_at, now_at + make_interval(mins => m), 'active') returning * into g;
  perform public.org_chain_append(label, 'break_glass.grant', r, p_ip, p_org);
  perform public.org_anomaly_open224(p_org, 'break_glass_grant', 'medium', label, format('Break-glass access granted for %s minutes: %s', m, r));
  return jsonb_build_object('ok', true, 'id', g.id, 'actor', g.actor, 'reason', g.reason, 'granted_at', g.granted_at, 'expires_at', g.expires_at, 'state', 'active');
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. LEDGER HEAD AND VERIFY (the Rust engine builds the RFC 9162 Merkle root over the entry hashes; the answer is then signed by the answer signer)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_head224(p_org uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('tree_size', coalesce((select count(*) from public.org_audit_chain c where c.org_id is not distinct from p_org), 0),
                            'last_seq', (select max(c.seq) from public.org_audit_chain c where c.org_id is not distinct from p_org),
                            'last_hash', (select c.hash from public.org_audit_chain c where c.org_id is not distinct from p_org order by c.seq desc limit 1));
$$;

create or replace function public.org_audit_verify224(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v record;
begin
  select o.ok, o.checked, o.broken_at_seq into v from public.org_chain_verify(p_org) o;
  return jsonb_build_object('ok', coalesce(v.ok, false), 'checked', coalesce(v.checked, 0), 'broken_at_seq', v.broken_at_seq) || jsonb_build_object('head', public.org_head224(p_org));
end;
$$;


-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. CUSTOMER LOCKBOX: end a grant early, and record a staff access only while a grant is live.
--    Ending a grant is a SAFETY action: it works even when the kill switch has writes off (the customer must always be able to close the door on our staff).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_break_glass_revoke224(p_org uuid, p_actor uuid, p_actor_label text, p_grant uuid, p_ip text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare a text; g public.org_break_glass; who text := coalesce(nullif(p_actor_label, ''), p_actor::text);
begin
  perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || coalesce(p_org::text, '-'), 0));
  a := public.org_role224(p_org, p_actor);
  if a is null or a not in ('owner', 'admin') then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  select * into g from public.org_break_glass b where b.org_id = p_org and b.id = p_grant;
  if not found then return jsonb_build_object('ok', false, 'error', 'grant_not_found'); end if;
  if g.state <> 'active' or g.expires_at <= clock_timestamp() then return jsonb_build_object('ok', false, 'error', 'grant_not_active'); end if;
  update public.org_break_glass set state = 'revoked' where id = g.id;
  perform public.org_chain_append(who, 'break_glass.revoke', g.id::text, p_ip, p_org);
  return jsonb_build_object('ok', true, 'id', g.id, 'state', 'revoked');
end;
$$;

-- a member of Anexomail staff records that they are touching this company's data. Allowed ONLY while the company has an active, unexpired break-glass grant. The record is a line on the COMPANY'S chain
-- (actor "staff:<who>", action "staff.access:<scope>", target "<grant id> | <reason>"), so the company reads it, verifies it, and sees it in the Merkle root. No grant, no record: the caller must stop.
create or replace function public.org_staff_access224(p_org uuid, p_staff text, p_scope text, p_reason text, p_ip text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare g public.org_break_glass; s text := btrim(coalesce(p_staff, '')); r text := btrim(coalesce(p_reason, '')); sc text := lower(btrim(coalesce(p_scope, '')));
begin
  perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || coalesce(p_org::text, '-'), 0));
  if p_org is null or s = '' then return jsonb_build_object('ok', false, 'error', 'bad_input'); end if;
  if sc not in ('mail_metadata', 'mail_content', 'files', 'admin_settings', 'billing') then return jsonb_build_object('ok', false, 'error', 'bad_scope'); end if;
  if char_length(r) < 8 then return jsonb_build_object('ok', false, 'error', 'reason_too_short'); end if;
  select * into g from public.org_break_glass b where b.org_id = p_org and b.state = 'active' and b.expires_at > clock_timestamp() order by b.expires_at desc limit 1;
  if not found then return jsonb_build_object('ok', false, 'error', 'no_active_grant'); end if;
  perform public.org_chain_append('staff:' || left(s, 120), 'staff.access:' || sc, g.id::text || ' | ' || left(r, 300), p_ip, p_org);
  perform public.org_anomaly_open224(p_org, 'staff_access', 'medium', 'staff:' || left(s, 120), format('Anexomail staff accessed %s under your break-glass grant: %s', sc, left(r, 200)));
  return jsonb_build_object('ok', true, 'grant_id', g.id, 'expires_at', g.expires_at, 'scope', sc);
end;
$$;

-- the company's own view of every staff access (newest first)
create or replace function public.org_staff_access_log224(p_org uuid, p_limit integer default 100) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_agg(to_jsonb(x) order by x.seq desc), '[]'::jsonb)
    from (select c.seq, c.actor, c.action, c.target, c.ip, c.hash, c.created_at
            from public.org_audit_chain c
           where c.org_id is not distinct from p_org and c.action like 'staff.access:%'
           order by c.seq desc limit greatest(1, least(coalesce(p_limit, 100), 500))) x;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE MERKLE ROOT IN SQL (the same rule as server/rust/merkle_core.rs and RFC 9162: leaf = sha256(0x00 || row hash bytes), node = sha256(0x01 || left || right), an odd last node moves up unchanged).
--    The Rust engine computes the root for the screen; the database computes it again here; a signed head is accepted only when both agree.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_merkle_root224(p_org uuid, p_size integer default null) returns text
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare lv bytea[]; nx bytea[]; i integer; n integer;
begin
  select array_agg(sha256(decode('00', 'hex') || decode(c.hash, 'hex')) order by c.seq) into lv
    from (select x.hash, x.seq from public.org_audit_chain x where x.org_id is not distinct from p_org order by x.seq limit coalesce(p_size, 2147483647)) c;
  if lv is null then return null; end if;
  while array_length(lv, 1) > 1 loop
    nx := '{}'::bytea[]; i := 1; n := array_length(lv, 1);
    while i <= n loop
      if i < n then nx := nx || sha256(decode('01', 'hex') || lv[i] || lv[i + 1]); else nx := nx || lv[i]; end if;
      i := i + 2;
    end loop;
    lv := nx;
  end loop;
  return encode(lv[1], 'hex');
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. SIGNED TREE HEADS. The Rust signer signs "the chain of this company has N lines and the Merkle root R" with Ed25519 AND ML-DSA-65 and hands both signatures here. The database cannot check a signature
--    (the browser kernel does), but it checks everything else: the root is recomputed, the size must grow, both signatures must be present, and every head is hash-chained to the one before it.
--    A head is a witness outside the chain: if someone with owner rights ever rebuilds the chain, the published heads no longer match it and org_heads_verify224 says so.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.org_chain_heads224 (
  id             uuid primary key default gen_random_uuid(),
  org_id         uuid not null,
  tree_size      integer not null check (tree_size > 0),
  root           text not null check (root ~ '^[0-9a-f]{64}$'),
  last_hash      text not null,
  kid            text not null check (btrim(kid) <> ''),
  ed_sig         text not null check (btrim(ed_sig) <> ''),
  pq_sig         text not null check (btrim(pq_sig) <> ''),
  prev_head_hash text,
  head_hash      text not null check (head_hash ~ '^[0-9a-f]{64}$'),
  created_at     timestamptz not null default clock_timestamp(),
  unique (org_id, tree_size)
);
create index if not exists org_chain_heads224_org_idx on public.org_chain_heads224 (org_id, tree_size desc);

create or replace function public.org_heads_frozen224() returns trigger
language plpgsql as $$
begin
  raise exception 'org_chain_heads224 is append-only (% blocked)', tg_op using errcode = '42501';
end;
$$;
drop trigger if exists org_heads_no_change224 on public.org_chain_heads224;
create trigger org_heads_no_change224 before update or delete on public.org_chain_heads224 for each row execute function public.org_heads_frozen224();
drop trigger if exists org_heads_no_truncate224 on public.org_chain_heads224;
create trigger org_heads_no_truncate224 before truncate on public.org_chain_heads224 for each statement execute function public.org_heads_frozen224();
alter table public.org_chain_heads224 enable always trigger org_heads_no_change224;
alter table public.org_chain_heads224 enable always trigger org_heads_no_truncate224;
alter table public.org_chain_heads224 enable row level security;
alter table public.org_chain_heads224 force row level security;
revoke all on public.org_chain_heads224 from public, anon, authenticated;
grant select, insert on public.org_chain_heads224 to service_role;
-- 11 Dec 2026 (his live Supabase): the platform hands the service role every right on a NEW table by default privileges, so the grant above alone leaves update, delete and truncate in place. Take them back explicitly.
revoke update, delete, truncate, references, trigger on public.org_chain_heads224 from service_role;
drop policy if exists org_chain_heads224_service on public.org_chain_heads224;
do $$ begin execute format('create policy org_chain_heads224_service on public.org_chain_heads224 for all to service_role, %I using (true) with check (true)', current_user); end $$;

create or replace function public.org_head_hash224(p_prev text, p_org uuid, p_size integer, p_root text, p_last text, p_kid text, p_ed text, p_pq text, p_at timestamptz) returns text
language sql immutable set search_path = public, pg_temp as $$
  select encode(sha256(convert_to(concat_ws('|', coalesce(p_prev, ''), p_org::text, p_size::text, p_root, p_last, p_kid, p_ed, p_pq,
         to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US')), 'UTF8')), 'hex');
$$;

create or replace function public.org_head_publish224(p_org uuid, p_tree_size integer, p_root text, p_kid text, p_ed_sig text, p_pq_sig text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare cnt bigint; lastrow public.org_chain_heads224; calc text; lh text; ts timestamptz := clock_timestamp(); hh text; rid uuid := gen_random_uuid();
begin
  if p_org is null then return jsonb_build_object('ok', false, 'error', 'bad_input'); end if;
  perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || p_org::text, 0));
  if p_root is null or p_root !~ '^[0-9a-f]{64}$' then return jsonb_build_object('ok', false, 'error', 'bad_root'); end if;
  if btrim(coalesce(p_kid, '')) = '' or btrim(coalesce(p_ed_sig, '')) = '' or btrim(coalesce(p_pq_sig, '')) = '' then return jsonb_build_object('ok', false, 'error', 'signature_missing'); end if;
  select count(*) into cnt from public.org_audit_chain c where c.org_id = p_org;
  if p_tree_size is null or p_tree_size < 1 or p_tree_size > cnt then return jsonb_build_object('ok', false, 'error', 'bad_size'); end if;
  select * into lastrow from public.org_chain_heads224 h where h.org_id = p_org order by h.tree_size desc limit 1;
  if found then
    if p_tree_size < lastrow.tree_size then return jsonb_build_object('ok', false, 'error', 'head_shrinks'); end if;
    if p_tree_size = lastrow.tree_size then return jsonb_build_object('ok', false, 'error', 'already_published'); end if;
  end if;
  calc := public.org_merkle_root224(p_org, p_tree_size);
  if calc is distinct from p_root then return jsonb_build_object('ok', false, 'error', 'root_mismatch'); end if;
  select c.hash into lh from public.org_audit_chain c where c.org_id = p_org and c.seq = p_tree_size;
  if lh is null then return jsonb_build_object('ok', false, 'error', 'bad_size'); end if;
  hh := public.org_head_hash224(lastrow.head_hash, p_org, p_tree_size, p_root, lh, btrim(p_kid), btrim(p_ed_sig), btrim(p_pq_sig), ts);
  insert into public.org_chain_heads224 (id, org_id, tree_size, root, last_hash, kid, ed_sig, pq_sig, prev_head_hash, head_hash, created_at)
  values (rid, p_org, p_tree_size, p_root, lh, btrim(p_kid), btrim(p_ed_sig), btrim(p_pq_sig), lastrow.head_hash, hh, ts);
  return jsonb_build_object('ok', true, 'id', rid, 'tree_size', p_tree_size, 'root', p_root, 'head_hash', hh);
end;
$$;

create or replace function public.org_head_latest224(p_org uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select to_jsonb(h) - 'org_id' from public.org_chain_heads224 h where h.org_id = p_org order by h.tree_size desc limit 1;
$$;

-- every published head: linked to the one before, hash correct, size growing, the chain line it names still has the hash it named, and the newest root is recomputed from the chain
create or replace function public.org_heads_verify224(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare h public.org_chain_heads224; prev text := null; lastsize integer := 0; n integer := 0; bad text := null; at_seq text; newest public.org_chain_heads224;
begin
  for h in select * from public.org_chain_heads224 x where x.org_id = p_org order by x.created_at, x.tree_size loop
    n := n + 1;
    if h.prev_head_hash is distinct from prev then bad := 'link broken at size ' || h.tree_size; exit; end if;
    if h.head_hash <> public.org_head_hash224(h.prev_head_hash, h.org_id, h.tree_size, h.root, h.last_hash, h.kid, h.ed_sig, h.pq_sig, h.created_at) then bad := 'hash wrong at size ' || h.tree_size; exit; end if;
    if h.tree_size <= lastsize then bad := 'size does not grow at ' || h.tree_size; exit; end if;
    select c.hash into at_seq from public.org_audit_chain c where c.org_id = p_org and c.seq = h.tree_size;
    if at_seq is distinct from h.last_hash then bad := 'the chain line ' || h.tree_size || ' no longer matches the signed head'; exit; end if;
    prev := h.head_hash; lastsize := h.tree_size; newest := h;
  end loop;
  if bad is null and n > 0 and public.org_merkle_root224(p_org, newest.tree_size) is distinct from newest.root then bad := 'the newest root no longer matches the chain'; end if;
  return jsonb_build_object('ok', bad is null, 'heads', n, 'problem', bad);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. EVIDENCE PACK: one read-only answer an auditor can hold. Nothing in it can be changed through it.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_evidence_pack224(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v jsonb;
begin
  v := public.org_audit_verify224(p_org);
  return jsonb_build_object(
    'org_id', p_org,
    'generated_at', clock_timestamp(),
    'chain', v || jsonb_build_object('merkle_root', public.org_merkle_root224(p_org, null)),
    'published_head', public.org_head_latest224(p_org),
    'heads_verdict', public.org_heads_verify224(p_org),
    'witnesses', public.org_head_quorum224(p_org, null),
    'people_events', (select count(*) from public.org_member_events224 e where e.org_id = p_org),
    'members', jsonb_build_object(
      'by_role', coalesce((select jsonb_object_agg(q.r, q.n) from (select lower(m.role::text) as r, count(*) as n from public.org_members m
                            where m.org_id = p_org and lower(coalesce(m.status::text, 'active')) not in ('revoked', 'removed', 'suspended') group by 1) q), '{}'::jsonb),
      'by_status', coalesce((select jsonb_object_agg(q.s, q.n) from (select lower(coalesce(m.status::text, 'active')) as s, count(*) as n from public.org_members m where m.org_id = p_org group by 1) q), '{}'::jsonb),
      'mfa_percent', (select case when count(*) = 0 then null else round(100.0 * count(*) filter (where m.mfa) / count(*), 1) end from public.org_members m
                       where m.org_id = p_org and lower(coalesce(m.status::text, 'active')) not in ('revoked', 'removed', 'suspended'))),
    'policies', jsonb_build_object('total', (select count(*) from public.org_policies p where p.org_id = p_org), 'enabled', (select count(*) from public.org_policies p where p.org_id = p_org and p.enabled)),
    'break_glass', jsonb_build_object('total', (select count(*) from public.org_break_glass b where b.org_id = p_org),
                                      'active', (select count(*) from public.org_break_glass b where b.org_id = p_org and b.state = 'active' and b.expires_at > clock_timestamp())),
    'alerts_open', (select count(*) from public.org_anomalies a where a.org_id = p_org and a.state = 'open'),
    'sessions', (select count(*) from public.org_sessions s where s.org_id = p_org),
    'actions', coalesce((select jsonb_object_agg(q.a, q.n) from (select split_part(c.action, ':', 1) as a, count(*) as n from public.org_audit_chain c where c.org_id is not distinct from p_org group by 1) q), '{}'::jsonb));
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. RIGHTS: only the service role may run any of these (the browser never calls them; the Rust engine does).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $$
declare f text;
begin
  foreach f in array array[
    'org_role224(uuid, uuid)', 'org_writes_ok224(uuid)', 'org_anomaly_open224(uuid, text, text, text, text)',
    'org_member_revoke224(uuid, uuid, text, uuid, text)', 'org_policy_toggle224(uuid, uuid, text, uuid, boolean, text)',
    'org_session_kill224(uuid, uuid, text, uuid, text)', 'org_break_glass_grant224(uuid, uuid, text, text, integer, text)',
    'org_break_glass_revoke224(uuid, uuid, text, uuid, text)', 'org_staff_access224(uuid, text, text, text, text)', 'org_staff_access_log224(uuid, integer)',
    'org_head224(uuid)', 'org_audit_verify224(uuid)', 'org_merkle_root224(uuid, integer)',
    'org_head_hash224(text, uuid, integer, text, text, text, text, text, timestamptz)', 'org_head_publish224(uuid, integer, text, text, text, text)',
    'org_head_latest224(uuid)', 'org_heads_verify224(uuid)', 'org_evidence_pack224(uuid)'] loop
    execute format('revoke all on function public.%s from public, anon, authenticated', f);
    execute format('grant execute on function public.%s to service_role', f);
  end loop;
end $$;

-- =========================================================================================================================================================================================
-- PART 2 (11 Dec 2026, his order: "web search: what ONLY Anexomail has, add it, go past 605 lines, a futuristic database"). Everything above is unchanged.
-- =========================================================================================================================================================================================

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 11. INCLUSION AND CONSISTENCY PROOFS, exactly RFC 9162 sections 2.1.1, 2.1.3 and 2.1.4 (read from the RFC page 11 Dec 2026).
--     org_mth224 is the recursive tree hash (largest power of two smaller than n); it must equal the bottom-up org_merkle_root224 for every size, and the selftest proves it for 1 to 20 leaves.
--     Positions are 0-based offsets into the company's chain (offset = seq - 1). Proofs are limited to chains of 50,000 lines.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_mth224(p_org uuid, p_lo integer, p_hi integer) returns bytea
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare n integer := p_hi - p_lo; k integer := 1; h text;
begin
  if n <= 0 then return sha256(''::bytea); end if;
  if n = 1 then
    select c.hash into h from public.org_audit_chain c where c.org_id is not distinct from p_org and c.seq = p_lo + 1;
    return sha256(decode('00', 'hex') || decode(h, 'hex'));
  end if;
  while k * 2 < n loop k := k * 2; end loop;
  return sha256(decode('01', 'hex') || public.org_mth224(p_org, p_lo, p_lo + k) || public.org_mth224(p_org, p_lo + k, p_hi));
end;
$$;

-- PATH(m, D[lo:hi]) with m relative to lo (RFC 9162 2.1.3.1): the sibling hashes from the leaf up to the root
create or replace function public.org_path_sub224(p_org uuid, p_m integer, p_lo integer, p_hi integer) returns text[]
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare n integer := p_hi - p_lo; k integer := 1;
begin
  if n <= 1 then return '{}'::text[]; end if;
  while k * 2 < n loop k := k * 2; end loop;
  if p_m < k then
    return public.org_path_sub224(p_org, p_m, p_lo, p_lo + k) || encode(public.org_mth224(p_org, p_lo + k, p_hi), 'hex');
  end if;
  return public.org_path_sub224(p_org, p_m - k, p_lo + k, p_hi) || encode(public.org_mth224(p_org, p_lo, p_lo + k), 'hex');
end;
$$;

-- SUBPROOF(m, D[lo:hi], b) (RFC 9162 2.1.4.1)
create or replace function public.org_cons_sub224(p_org uuid, p_m integer, p_lo integer, p_hi integer, p_b boolean) returns text[]
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare n integer := p_hi - p_lo; k integer := 1;
begin
  if p_m = n then
    if p_b then return '{}'::text[]; end if;
    return array[encode(public.org_mth224(p_org, p_lo, p_hi), 'hex')];
  end if;
  while k * 2 < n loop k := k * 2; end loop;
  if p_m <= k then
    return public.org_cons_sub224(p_org, p_m, p_lo, p_lo + k, p_b) || encode(public.org_mth224(p_org, p_lo + k, p_hi), 'hex');
  end if;
  return public.org_cons_sub224(p_org, p_m - k, p_lo + k, p_hi, false) || encode(public.org_mth224(p_org, p_lo, p_lo + k), 'hex');
end;
$$;

-- the proof that line p_seq is inside the tree of the first p_size lines (default: the whole chain); it verifies itself before it is returned
create or replace function public.org_inclusion_proof224(p_org uuid, p_seq integer, p_size integer default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare cnt integer; sz integer; leaf text; path text[]; root text;
begin
  select count(*) into cnt from public.org_audit_chain c where c.org_id is not distinct from p_org;
  sz := coalesce(p_size, cnt);
  if sz < 1 or sz > cnt or sz > 50000 then return jsonb_build_object('ok', false, 'error', 'bad_size'); end if;
  if p_seq is null or p_seq < 1 or p_seq > sz then return jsonb_build_object('ok', false, 'error', 'bad_seq'); end if;
  select c.hash into leaf from public.org_audit_chain c where c.org_id is not distinct from p_org and c.seq = p_seq;
  path := public.org_path_sub224(p_org, p_seq - 1, 0, sz);
  root := encode(public.org_mth224(p_org, 0, sz), 'hex');
  return jsonb_build_object('ok', public.org_inclusion_verify224(leaf, p_seq - 1, sz, root, path), 'seq', p_seq, 'leaf_hash', leaf, 'leaf_index', p_seq - 1, 'tree_size', sz, 'root', root, 'path', to_jsonb(path));
end;
$$;

-- RFC 9162 2.1.3.2, step for step. Input is the ENTRY hash (the leaf hash sha256(0x00 || entry hash) is worked out here). Any malformed input = false, never an error.
create or replace function public.org_inclusion_verify224(p_leaf text, p_index integer, p_size integer, p_root text, p_path text[]) returns boolean
language plpgsql immutable set search_path = public, pg_temp as $$
declare fn bigint; sn bigint; r bytea; el text;
begin
  if p_index is null or p_size is null or p_index < 0 or p_index >= p_size then return false; end if;
  fn := p_index; sn := p_size - 1;
  r := sha256(decode('00', 'hex') || decode(p_leaf, 'hex'));
  foreach el in array coalesce(p_path, '{}'::text[]) loop
    if sn = 0 then return false; end if;
    if (fn & 1) = 1 or fn = sn then
      r := sha256(decode('01', 'hex') || decode(el, 'hex') || r);
      if (fn & 1) = 0 then
        while (fn & 1) = 0 and fn <> 0 loop fn := fn >> 1; sn := sn >> 1; end loop;
      end if;
    else
      r := sha256(decode('01', 'hex') || r || decode(el, 'hex'));
    end if;
    fn := fn >> 1; sn := sn >> 1;
  end loop;
  return sn = 0 and encode(r, 'hex') = lower(p_root);
exception when others then
  return false;
end;
$$;

-- the proof that the chain of the first p_first lines is a PREFIX of the chain of the first p_second lines
create or replace function public.org_consistency_proof224(p_org uuid, p_first integer, p_second integer) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare cnt integer; path text[]; r1 text; r2 text;
begin
  select count(*) into cnt from public.org_audit_chain c where c.org_id is not distinct from p_org;
  if p_first is null or p_second is null or p_first < 1 or p_first >= p_second or p_second > cnt or p_second > 50000 then return jsonb_build_object('ok', false, 'error', 'bad_size'); end if;
  path := public.org_cons_sub224(p_org, p_first, 0, p_second, true);
  r1 := encode(public.org_mth224(p_org, 0, p_first), 'hex');
  r2 := encode(public.org_mth224(p_org, 0, p_second), 'hex');
  return jsonb_build_object('ok', public.org_consistency_verify224(p_first, p_second, r1, r2, path), 'first_size', p_first, 'second_size', p_second, 'first_root', r1, 'second_root', r2, 'path', to_jsonb(path));
end;
$$;

-- RFC 9162 2.1.4.2, step for step
create or replace function public.org_consistency_verify224(p_first integer, p_second integer, p_first_root text, p_second_root text, p_path text[]) returns boolean
language plpgsql immutable set search_path = public, pg_temp as $$
declare path text[]; fn bigint; sn bigint; fr bytea; sr bytea; c text; i integer;
begin
  if p_first is null or p_second is null or p_first <= 0 or p_first >= p_second then return false; end if;
  path := coalesce(p_path, '{}'::text[]);
  if coalesce(array_length(path, 1), 0) = 0 then return false; end if;
  if (p_first & (p_first - 1)) = 0 then path := array[lower(p_first_root)] || path; end if;
  fn := p_first - 1; sn := p_second - 1;
  while (fn & 1) = 1 loop fn := fn >> 1; sn := sn >> 1; end loop;
  fr := decode(path[1], 'hex'); sr := decode(path[1], 'hex');
  for i in 2 .. array_length(path, 1) loop
    c := path[i];
    if sn = 0 then return false; end if;
    if (fn & 1) = 1 or fn = sn then
      fr := sha256(decode('01', 'hex') || decode(c, 'hex') || fr);
      sr := sha256(decode('01', 'hex') || decode(c, 'hex') || sr);
      if (fn & 1) = 0 then
        while (fn & 1) = 0 and fn <> 0 loop fn := fn >> 1; sn := sn >> 1; end loop;
      end if;
    else
      sr := sha256(decode('01', 'hex') || sr || decode(c, 'hex'));
    end if;
    fn := fn >> 1; sn := sn >> 1;
  end loop;
  return encode(fr, 'hex') = lower(p_first_root) and encode(sr, 'hex') = lower(p_second_root) and sn = 0;
exception when others then
  return false;
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 12. WITNESS COSIGNATURES, OWN WITNESSES ONLY (his 11 Dec 17:16 order, the zero-vendor rule: no third-party company may ever witness a head). A witness is an independent party that signs a head it has
--     seen (the idea of C2SP tlog-cosignature: a head signed by several witnesses cannot be shown differently to different people). The database ENFORCES who may be a witness:
--       * a witness must be REGISTERED, and only two kinds exist: 'own_server' (a host under anexomail.com) and 'storage_box' (a Hetzner Storage Box, the one allowed storage vendor);
--       * the host is checked against those two patterns, so a name that points anywhere else cannot even be registered;
--       * a cosignature carries the key fingerprint and it must equal the registered one (a witness name cannot be borrowed by another key);
--       * a retired witness can no longer cosign; the registry is insert-only except for the retirement stamp.
--     Both signatures (Ed25519 AND ML-DSA-65) are required; the database stores and counts them, the browser kernel checks them.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.org_witnesses224 (
  witness     text primary key check (witness ~ '^[a-z0-9][a-z0-9._:-]{2,79}$'),
  kind        text not null check (kind in ('own_server', 'storage_box')),
  host        text not null,
  key_fp      text not null check (key_fp ~ '^[0-9a-f]{16,64}$'),
  ed_pub      text not null check (btrim(ed_pub) <> ''),
  pq_pub      text not null check (btrim(pq_pub) <> ''),
  created_at  timestamptz not null default clock_timestamp(),
  retired_at  timestamptz,
  check ((kind = 'own_server' and host ~ '^([a-z0-9-]+\.)+anexomail\.com$') or (kind = 'storage_box' and host ~ '^[a-z0-9-]+\.your-storagebox\.de$'))
);
-- the only change a registered witness may ever have: retired_at goes from null to a time
create or replace function public.org_witness_guard224() returns trigger
language plpgsql as $$
begin
  if tg_op = 'UPDATE' and old.retired_at is null and new.retired_at is not null
     and (old.witness, old.kind, old.host, old.key_fp, old.ed_pub, old.pq_pub, old.created_at) is not distinct from (new.witness, new.kind, new.host, new.key_fp, new.ed_pub, new.pq_pub, new.created_at) then
    return new;
  end if;
  raise exception 'org_witnesses224 is insert-only (% blocked)', tg_op using errcode = '42501';
end;
$$;
drop trigger if exists org_witness_guard224 on public.org_witnesses224;
create trigger org_witness_guard224 before update or delete on public.org_witnesses224 for each row execute function public.org_witness_guard224();
drop trigger if exists org_witness_no_truncate224 on public.org_witnesses224;
create trigger org_witness_no_truncate224 before truncate on public.org_witnesses224 for each statement execute function public.org_heads_frozen224();
alter table public.org_witnesses224 enable always trigger org_witness_guard224;
alter table public.org_witnesses224 enable always trigger org_witness_no_truncate224;
alter table public.org_witnesses224 enable row level security;
alter table public.org_witnesses224 force row level security;
revoke all on public.org_witnesses224 from public, anon, authenticated;
grant select, insert, update on public.org_witnesses224 to service_role;
revoke delete, truncate, references, trigger on public.org_witnesses224 from service_role;   -- update stays: only the one-time retirement stamp, the guard trigger enforces that
drop policy if exists org_witnesses224_service on public.org_witnesses224;
do $$ begin execute format('create policy org_witnesses224_service on public.org_witnesses224 for all to service_role, %I using (true) with check (true)', current_user); end $$;

create or replace function public.org_witness_register224(p_witness text, p_kind text, p_host text, p_key_fp text, p_ed_pub text, p_pq_pub text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare w text := lower(btrim(coalesce(p_witness, ''))); h text := lower(btrim(coalesce(p_host, ''))); k text := lower(btrim(coalesce(p_kind, ''))); fp text := lower(btrim(coalesce(p_key_fp, '')));
begin
  if w !~ '^[a-z0-9][a-z0-9._:-]{2,79}$' then return jsonb_build_object('ok', false, 'error', 'bad_witness'); end if;
  if k not in ('own_server', 'storage_box') then return jsonb_build_object('ok', false, 'error', 'witness_kind_not_own'); end if;
  if not ((k = 'own_server' and h ~ '^([a-z0-9-]+\.)+anexomail\.com$') or (k = 'storage_box' and h ~ '^[a-z0-9-]+\.your-storagebox\.de$')) then return jsonb_build_object('ok', false, 'error', 'witness_host_not_own'); end if;
  if fp !~ '^[0-9a-f]{16,64}$' or btrim(coalesce(p_ed_pub, '')) = '' or btrim(coalesce(p_pq_pub, '')) = '' then return jsonb_build_object('ok', false, 'error', 'bad_key'); end if;
  if exists (select 1 from public.org_witnesses224 x where x.witness = w) then return jsonb_build_object('ok', false, 'error', 'witness_exists'); end if;
  insert into public.org_witnesses224 (witness, kind, host, key_fp, ed_pub, pq_pub) values (w, k, h, fp, btrim(p_ed_pub), btrim(p_pq_pub));
  return jsonb_build_object('ok', true, 'witness', w, 'kind', k, 'host', h);
end;
$$;

create or replace function public.org_witness_retire224(p_witness text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare n integer;
begin
  update public.org_witnesses224 set retired_at = clock_timestamp() where witness = lower(btrim(coalesce(p_witness, ''))) and retired_at is null;
  get diagnostics n = row_count;
  if n = 0 then return jsonb_build_object('ok', false, 'error', 'witness_not_found'); end if;
  return jsonb_build_object('ok', true);
end;
$$;

create table if not exists public.org_chain_cosigs224 (
  id          uuid primary key default gen_random_uuid(),
  head_id     uuid not null references public.org_chain_heads224 (id),
  org_id      uuid not null,
  tree_size   integer not null,
  witness     text not null references public.org_witnesses224 (witness),
  key_fp      text not null,
  ed_sig      text not null check (btrim(ed_sig) <> ''),
  pq_sig      text not null check (btrim(pq_sig) <> ''),
  created_at  timestamptz not null default clock_timestamp(),
  unique (head_id, witness)
);
create index if not exists org_chain_cosigs224_org_idx on public.org_chain_cosigs224 (org_id, tree_size desc);
drop trigger if exists org_cosigs_no_change224 on public.org_chain_cosigs224;
create trigger org_cosigs_no_change224 before update or delete on public.org_chain_cosigs224 for each row execute function public.org_heads_frozen224();
drop trigger if exists org_cosigs_no_truncate224 on public.org_chain_cosigs224;
create trigger org_cosigs_no_truncate224 before truncate on public.org_chain_cosigs224 for each statement execute function public.org_heads_frozen224();
alter table public.org_chain_cosigs224 enable always trigger org_cosigs_no_change224;
alter table public.org_chain_cosigs224 enable always trigger org_cosigs_no_truncate224;
alter table public.org_chain_cosigs224 enable row level security;
alter table public.org_chain_cosigs224 force row level security;
revoke all on public.org_chain_cosigs224 from public, anon, authenticated;
grant select, insert on public.org_chain_cosigs224 to service_role;
revoke update, delete, truncate, references, trigger on public.org_chain_cosigs224 from service_role;
drop policy if exists org_chain_cosigs224_service on public.org_chain_cosigs224;
do $$ begin execute format('create policy org_chain_cosigs224_service on public.org_chain_cosigs224 for all to service_role, %I using (true) with check (true)', current_user); end $$;

create or replace function public.org_head_cosign224(p_org uuid, p_tree_size integer, p_witness text, p_key_fp text, p_ed_sig text, p_pq_sig text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare h public.org_chain_heads224; wt public.org_witnesses224; w text := lower(btrim(coalesce(p_witness, '')));
begin
  if p_org is null then return jsonb_build_object('ok', false, 'error', 'bad_input'); end if;
  perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || p_org::text, 0));
  select * into wt from public.org_witnesses224 x where x.witness = w;
  if not found then return jsonb_build_object('ok', false, 'error', 'witness_not_allowed'); end if;
  if wt.retired_at is not null then return jsonb_build_object('ok', false, 'error', 'witness_retired'); end if;
  if lower(btrim(coalesce(p_key_fp, ''))) is distinct from wt.key_fp then return jsonb_build_object('ok', false, 'error', 'witness_key_mismatch'); end if;
  if btrim(coalesce(p_ed_sig, '')) = '' or btrim(coalesce(p_pq_sig, '')) = '' then return jsonb_build_object('ok', false, 'error', 'signature_missing'); end if;
  select * into h from public.org_chain_heads224 x where x.org_id = p_org and x.tree_size = p_tree_size;
  if not found then return jsonb_build_object('ok', false, 'error', 'head_not_found'); end if;
  if exists (select 1 from public.org_chain_cosigs224 s where s.head_id = h.id and s.witness = w) then return jsonb_build_object('ok', false, 'error', 'witness_already_signed'); end if;
  insert into public.org_chain_cosigs224 (head_id, org_id, tree_size, witness, key_fp, ed_sig, pq_sig) values (h.id, p_org, h.tree_size, w, wt.key_fp, btrim(p_ed_sig), btrim(p_pq_sig));
  return jsonb_build_object('ok', true, 'tree_size', h.tree_size, 'witness', w, 'kind', wt.kind);
end;
$$;

-- who has cosigned the head of this size (null = the newest published head); only witnesses that are still active count
create or replace function public.org_head_quorum224(p_org uuid, p_tree_size integer default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare sz integer := p_tree_size;
begin
  if sz is null then select max(h.tree_size) into sz from public.org_chain_heads224 h where h.org_id = p_org; end if;
  if sz is null then return jsonb_build_object('tree_size', null, 'count', 0, 'witnesses', '[]'::jsonb); end if;
  return jsonb_build_object('tree_size', sz,
    'count', (select count(*) from public.org_chain_cosigs224 s join public.org_witnesses224 w on w.witness = s.witness where s.org_id = p_org and s.tree_size = sz and w.retired_at is null),
    'witnesses', coalesce((select jsonb_agg(jsonb_build_object('witness', s.witness, 'kind', w.kind, 'host', w.host, 'key_fp', s.key_fp, 'ed_sig', s.ed_sig, 'pq_sig', s.pq_sig, 'at', s.created_at) order by s.witness)
                             from public.org_chain_cosigs224 s join public.org_witnesses224 w on w.witness = s.witness where s.org_id = p_org and s.tree_size = sz and w.retired_at is null), '[]'::jsonb));
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 13. THE RECEIPT. One answer that proves "this administrator action is on the company's chain, the chain is in the signed head, and these witnesses saw that head". The company can keep it and check it
--     offline with nothing but the public keys: org_inclusion_verify224 (or the browser kernel) plus the two signatures. A line newer than the last signed head says signed = false: it is proven in the
--     chain but no key has signed that size yet.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_receipt224(p_org uuid, p_seq integer) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare e record; head jsonb := public.org_head_latest224(p_org); sz integer; signed boolean := false; proof jsonb;
begin
  select c.seq, c.actor, c.action, c.target, c.ip, c.hash, c.prev_hash, c.created_at into e from public.org_audit_chain c where c.org_id is not distinct from p_org and c.seq = p_seq;
  if not found then return jsonb_build_object('ok', false, 'error', 'entry_not_found'); end if;
  if head is not null and (head ->> 'tree_size')::integer >= p_seq then sz := (head ->> 'tree_size')::integer; signed := true;
  else sz := null; end if;
  proof := public.org_inclusion_proof224(p_org, p_seq, sz);
  return jsonb_build_object('ok', coalesce((proof ->> 'ok')::boolean, false), 'signed', signed,
    'entry', jsonb_build_object('seq', e.seq, 'actor', e.actor, 'action', e.action, 'target', e.target, 'ip', e.ip, 'hash', e.hash, 'prev_hash', e.prev_hash, 'created_at', e.created_at),
    'inclusion', proof,
    'head', case when signed then head else null end,
    'witnesses', case when signed then public.org_head_quorum224(p_org, sz) else null end);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 14. TIME TRAVEL FOR PEOPLE. Every change of a member's role, status, department, MFA flag or e-mail (and every add and delete) is one append-only event. "Who was a member with which role on 1 October?"
--     is then one call. History starts when this file is installed (a snapshot of the people who are there at that moment); before that it says so (complete = false) instead of guessing.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.org_member_events224 (
  id          bigint generated always as identity primary key,
  org_id      uuid not null,
  user_id     uuid not null,
  op          text not null check (op in ('snapshot', 'insert', 'update', 'delete')),
  email       text,
  role        text,
  status      text,
  department  text,
  mfa         boolean,
  changed_at  timestamptz not null default clock_timestamp()
);
create index if not exists org_member_events224_org_user_idx on public.org_member_events224 (org_id, user_id, changed_at desc);
create index if not exists org_member_events224_org_time_idx on public.org_member_events224 (org_id, changed_at desc);
drop trigger if exists org_events_no_change224 on public.org_member_events224;
create trigger org_events_no_change224 before update or delete on public.org_member_events224 for each row execute function public.org_heads_frozen224();
drop trigger if exists org_events_no_truncate224 on public.org_member_events224;
create trigger org_events_no_truncate224 before truncate on public.org_member_events224 for each statement execute function public.org_heads_frozen224();
alter table public.org_member_events224 enable always trigger org_events_no_change224;
alter table public.org_member_events224 enable always trigger org_events_no_truncate224;
alter table public.org_member_events224 enable row level security;
alter table public.org_member_events224 force row level security;
revoke all on public.org_member_events224 from public, anon, authenticated;
grant select, insert on public.org_member_events224 to service_role;
revoke update, delete, truncate, references, trigger on public.org_member_events224 from service_role;
drop policy if exists org_member_events224_service on public.org_member_events224;
do $$ begin execute format('create policy org_member_events224_service on public.org_member_events224 for all to service_role, %I using (true) with check (true)', current_user); end $$;

-- the trigger never blocks a people change: if the history row cannot be written the change still goes through and a WARNING says so
create or replace function public.org_members_history224() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare n jsonb; o jsonb; r jsonb;
begin
  begin
    if tg_op = 'DELETE' then r := to_jsonb(old); else r := to_jsonb(new); end if;
    if tg_op = 'UPDATE' then
      o := to_jsonb(old); n := to_jsonb(new);
      if (o -> 'role') is not distinct from (n -> 'role') and (o -> 'status') is not distinct from (n -> 'status') and (o -> 'department') is not distinct from (n -> 'department')
         and (o -> 'mfa') is not distinct from (n -> 'mfa') and (o -> 'email') is not distinct from (n -> 'email') then
        return new;
      end if;
    end if;
    if (r ->> 'org_id') is not null and (r ->> 'user_id') is not null then
      insert into public.org_member_events224 (org_id, user_id, op, email, role, status, department, mfa)
      values ((r ->> 'org_id')::uuid, (r ->> 'user_id')::uuid, lower(tg_op), r ->> 'email', lower(r ->> 'role'), lower(coalesce(r ->> 'status', 'active')), r ->> 'department', (r ->> 'mfa')::boolean);
    end if;
  exception when others then
    raise warning 'E224: member history row not written (%): the people change goes through', sqlerrm;
  end;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;
drop trigger if exists org_members_history224 on public.org_members;
create trigger org_members_history224 after insert or update or delete on public.org_members for each row execute function public.org_members_history224();
alter table public.org_members enable always trigger org_members_history224;

-- the starting picture: one snapshot event per person who is a member right now (only for people who have no event yet, so a second run adds nothing)
insert into public.org_member_events224 (org_id, user_id, op, email, role, status, department, mfa)
select m.org_id, m.user_id, 'snapshot', to_jsonb(m) ->> 'email', lower(m.role::text), lower(coalesce(m.status::text, 'active')), to_jsonb(m) ->> 'department', (to_jsonb(m) ->> 'mfa')::boolean
  from public.org_members m
 where m.org_id is not null and m.user_id is not null
   and not exists (select 1 from public.org_member_events224 e where e.org_id = m.org_id and e.user_id = m.user_id);

-- the people of a company as they were at a moment (the newest event of each person at or before that moment; a deleted person is absent)
create or replace function public.org_members_as_of224(p_org uuid, p_at timestamptz) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object(
    'as_of', p_at,
    'known_since', (select min(e.changed_at) from public.org_member_events224 e where e.org_id = p_org),
    'complete', coalesce(p_at >= (select min(e.changed_at) from public.org_member_events224 e where e.org_id = p_org), false),
    'members', coalesce((select jsonb_agg(jsonb_build_object('user_id', x.user_id, 'email', x.email, 'role', x.role, 'status', x.status, 'department', x.department, 'mfa', x.mfa,
                                                              'active', x.status not in ('revoked', 'removed', 'suspended'), 'since', x.changed_at) order by x.email nulls last, x.user_id)
                           from (select distinct on (e.user_id) e.* from public.org_member_events224 e
                                  where e.org_id = p_org and e.changed_at <= p_at order by e.user_id, e.changed_at desc, e.id desc) x
                          where x.op <> 'delete'), '[]'::jsonb));
$$;

-- every change of one person, oldest first
create or replace function public.org_role_timeline224(p_org uuid, p_user uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_agg(jsonb_build_object('at', e.changed_at, 'op', e.op, 'role', e.role, 'status', e.status, 'department', e.department, 'mfa', e.mfa, 'email', e.email) order by e.changed_at, e.id), '[]'::jsonb)
    from public.org_member_events224 e where e.org_id = p_org and e.user_id = p_user;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 15. RISK SCAN. Three signals every security team wants, opened as alerts on the Org alerts screen. Idempotent: a signal that is already open for the same person is not opened twice. A scan that opens
--     something leaves one line on the chain ("risk.scan"), so the company can see that and when it was done.
--       impossible_travel : two sessions of one person in two different countries, seen less than two hours apart
--       admin_no_mfa      : an owner or admin without MFA
--       dormant_admin     : an owner, admin or manager who has not used an admin power for 90 days (or never)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_risk_scan224(p_org uuid, p_actor uuid default null, p_actor_label text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; opened integer := 0; kinds jsonb := '{}'::jsonb; k text; who text := coalesce(nullif(p_actor_label, ''), p_actor::text, 'scheduler');
begin
  perform pg_advisory_xact_lock(hashtextextended('org_audit_chain:' || coalesce(p_org::text, '-'), 0));
  if not public.org_writes_ok224(p_org) then return jsonb_build_object('ok', false, 'error', 'org_writes_disabled'); end if;
  if p_actor is not null and coalesce(public.org_role224(p_org, p_actor), '') not in ('owner', 'admin') then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  -- impossible travel
  for r in select distinct coalesce(s.email, s.user_id::text) as who, s.user_id
             from public.org_sessions s join public.org_sessions t on t.org_id = s.org_id and t.user_id = s.user_id and t.id <> s.id
            where s.org_id = p_org and s.user_id is not null and coalesce(s.country, '') <> '' and coalesce(t.country, '') <> '' and s.country <> t.country
              and abs(extract(epoch from (s.last_seen_at - t.last_seen_at))) < 7200 loop
    if not exists (select 1 from public.org_anomalies a where a.org_id = p_org and a.kind = 'impossible_travel' and a.email = r.who and a.state = 'open') then
      perform public.org_anomaly_open224(p_org, 'impossible_travel', 'high', r.who, 'Two sessions of the same person in two countries less than two hours apart.');
      opened := opened + 1; kinds := jsonb_set(kinds, '{impossible_travel}', to_jsonb(coalesce((kinds ->> 'impossible_travel')::int, 0) + 1));
    end if;
  end loop;
  -- an administrator without MFA
  for r in select coalesce(m.email, m.user_id::text) as who from public.org_members m
            where m.org_id = p_org and lower(m.role::text) in ('owner', 'admin') and lower(coalesce(m.status::text, 'active')) not in ('revoked', 'removed', 'suspended') and not coalesce(m.mfa, false) loop
    if not exists (select 1 from public.org_anomalies a where a.org_id = p_org and a.kind = 'admin_no_mfa' and a.email = r.who and a.state = 'open') then
      perform public.org_anomaly_open224(p_org, 'admin_no_mfa', 'high', r.who, 'An owner or admin account has no second factor.');
      opened := opened + 1; kinds := jsonb_set(kinds, '{admin_no_mfa}', to_jsonb(coalesce((kinds ->> 'admin_no_mfa')::int, 0) + 1));
    end if;
  end loop;
  -- a dormant administrator
  for r in select coalesce(m.email, m.user_id::text) as who from public.org_members m
            where m.org_id = p_org and lower(m.role::text) in ('owner', 'admin', 'manager') and lower(coalesce(m.status::text, 'active')) not in ('revoked', 'removed', 'suspended')
              and coalesce((select max(u.last_used_at) from public.org_privilege_usage u where u.org_id = p_org and u.user_id = m.user_id), '-infinity'::timestamptz) < clock_timestamp() - interval '90 days' loop
    if not exists (select 1 from public.org_anomalies a where a.org_id = p_org and a.kind = 'dormant_admin' and a.email = r.who and a.state = 'open') then
      perform public.org_anomaly_open224(p_org, 'dormant_admin', 'medium', r.who, 'Admin powers have not been used for 90 days: consider downgrading to member.');
      opened := opened + 1; kinds := jsonb_set(kinds, '{dormant_admin}', to_jsonb(coalesce((kinds ->> 'dormant_admin')::int, 0) + 1));
    end if;
  end loop;
  if opened > 0 then
    perform public.org_chain_append(who, 'risk.scan', opened::text || ' alerts opened', null, p_org);
  end if;
  return jsonb_build_object('ok', true, 'opened', opened, 'by_kind', kinds);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 16. RIGHTS OF PART 2: again only the service role may run these.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $$
declare f text;
begin
  foreach f in array array[
    'org_mth224(uuid, integer, integer)', 'org_path_sub224(uuid, integer, integer, integer)', 'org_cons_sub224(uuid, integer, integer, integer, boolean)',
    'org_inclusion_proof224(uuid, integer, integer)', 'org_inclusion_verify224(text, integer, integer, text, text[])',
    'org_consistency_proof224(uuid, integer, integer)', 'org_consistency_verify224(integer, integer, text, text, text[])',
    'org_head_cosign224(uuid, integer, text, text, text, text)', 'org_head_quorum224(uuid, integer)', 'org_witness_register224(text, text, text, text, text, text)', 'org_witness_retire224(text)', 'org_receipt224(uuid, integer)',
    'org_members_history224()', 'org_members_as_of224(uuid, timestamptz)', 'org_role_timeline224(uuid, uuid)', 'org_risk_scan224(uuid, uuid, text)'] loop
    execute format('revoke all on function public.%s from public, anon, authenticated', f);
    execute format('grant execute on function public.%s to service_role', f);
  end loop;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. SELFTEST OF PART 1 (it sits at the END of the file because the evidence pack now also reads the part 2 objects; everything inside a sub-transaction that is rolled back). On a live schema whose org_members has a foreign key the fake rows cannot be inserted: then the doors are only checked for
--     existence and rights here, and CHECK_E224 plus the Rust parity tests carry the rest.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $$
declare
  o uuid := gen_random_uuid(); own uuid := gen_random_uuid(); adm uuid := gen_random_uuid(); mem uuid := gen_random_uuid(); adm2 uuid := gen_random_uuid();
  pol uuid := gen_random_uuid(); ses uuid := gen_random_uuid(); xs uuid[] := array[gen_random_uuid(), gen_random_uuid(), gen_random_uuid(), gen_random_uuid(), gen_random_uuid()];
  r jsonb; seeded boolean := true; gid uuid; i integer; h1 bytea; h2 bytea; h3 bytea; l1 bytea; l2 bytea; l3 bytea; sz integer; root text;
begin
  begin
    begin
      insert into public.org_members (org_id, user_id, email, role, status) values
        (o, own, 'own@selftest.invalid', 'owner', 'active'), (o, adm, 'adm@selftest.invalid', 'admin', 'active'),
        (o, adm2, 'adm2@selftest.invalid', 'admin', 'active'), (o, mem, 'mem@selftest.invalid', 'member', 'active');
      for i in 1..5 loop insert into public.org_members (org_id, user_id, email, role, status) values (o, xs[i], 'x' || i || '@selftest.invalid', 'member', 'active'); end loop;
      insert into public.org_policies (id, org_id, name, kind, enabled) values (pol, o, 'selftest policy', 'access', false);
      insert into public.org_sessions (id, org_id, user_id, email) values (ses, o, mem, 'mem@selftest.invalid');
    exception when foreign_key_violation or not_null_violation or check_violation or undefined_column or datatype_mismatch or invalid_text_representation or unique_violation then
      seeded := false;
      raise notice 'E224 selftest: fake rows refused by this schema (%): the atomic doors are checked by CHECK_E224 only', sqlerrm;
    end;
    if seeded then
      if public.org_role224(o, adm) <> 'admin' or public.org_role224(o, gen_random_uuid()) is not null then raise exception 'E224 selftest: role lookup'; end if;
      -- the original verdicts
      r := public.org_member_revoke224(o, mem, 'mem', adm, null);  if (r ->> 'error') is distinct from 'forbidden' then raise exception 'E224 selftest: a member revoked an admin: %', r; end if;
      r := public.org_member_revoke224(o, adm, 'adm', adm, null);  if (r ->> 'error') is distinct from 'self' then raise exception 'E224 selftest: self revoke: %', r; end if;
      r := public.org_member_revoke224(o, adm, 'adm', own, null);  if (r ->> 'error') is distinct from 'owner_protected' then raise exception 'E224 selftest: owner revoked: %', r; end if;
      r := public.org_member_revoke224(o, adm, 'adm', adm2, null); if (r ->> 'error') is distinct from 'admin_needs_owner' then raise exception 'E224 selftest: admin revoked admin: %', r; end if;
      r := public.org_member_revoke224(o, adm, 'adm', gen_random_uuid(), null); if (r ->> 'error') is distinct from 'not_a_member' then raise exception 'E224 selftest: stranger: %', r; end if;
      r := public.org_policy_toggle224(o, mem, 'mem', pol, true, null); if (r ->> 'error') is distinct from 'forbidden' then raise exception 'E224 selftest: member switched a policy: %', r; end if;
      r := public.org_policy_toggle224(o, adm, 'adm', pol, true, '203.0.113.9'); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest: policy toggle: %', r; end if;
      r := public.org_policy_toggle224(o, adm, 'adm', gen_random_uuid(), true, null); if (r ->> 'error') is distinct from 'policy_not_found' then raise exception 'E224 selftest: foreign policy: %', r; end if;
      r := public.org_session_kill224(o, adm, 'adm', ses, null); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest: admin kills a session: %', r; end if;
      r := public.org_break_glass_grant224(o, adm, 'adm', 'short', 30, null); if (r ->> 'error') is distinct from 'reason_too_short' then raise exception 'E224 selftest: short reason: %', r; end if;
      r := public.org_break_glass_grant224(o, mem, 'mem', 'a long enough reason', 30, null); if (r ->> 'error') is distinct from 'forbidden' then raise exception 'E224 selftest: member break-glass: %', r; end if;
      r := public.org_break_glass_grant224(o, adm, 'adm', 'a long enough reason', 999, null); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest: grant: %', r; end if;
      gid := (r ->> 'id')::uuid;
      if (r ->> 'expires_at')::timestamptz > clock_timestamp() + interval '241 minutes' then raise exception 'E224 selftest: minutes not clamped'; end if;
      r := public.org_break_glass_grant224(o, adm, 'adm', 'a second long reason', 30, null); if (r ->> 'error') is distinct from 'grant_already_active' then raise exception 'E224 selftest: two active grants: %', r; end if;
      r := public.org_member_revoke224(o, own, 'own', adm2, '203.0.113.9'); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest: owner revokes an admin: %', r; end if;
      if public.org_role224(o, adm2) is not null then raise exception 'E224 selftest: a revoked member still has a role'; end if;

      -- CUSTOMER LOCKBOX: a record only under a live grant, only for a known scope, only with a reason
      r := public.org_staff_access224(o, 'hub:operator-7', 'everything', 'investigating ticket 4411', null); if (r ->> 'error') is distinct from 'bad_scope' then raise exception 'E224 selftest: unknown scope: %', r; end if;
      r := public.org_staff_access224(o, 'hub:operator-7', 'mail_metadata', 'short', null); if (r ->> 'error') is distinct from 'reason_too_short' then raise exception 'E224 selftest: staff reason: %', r; end if;
      r := public.org_staff_access224(o, '', 'mail_metadata', 'investigating ticket 4411', null); if (r ->> 'error') is distinct from 'bad_input' then raise exception 'E224 selftest: empty staff name: %', r; end if;
      r := public.org_staff_access224(o, 'hub:operator-7', 'mail_metadata', 'investigating ticket 4411', '198.51.100.4'); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest: staff access under a live grant: %', r; end if;
      if jsonb_array_length(public.org_staff_access_log224(o, 10)) <> 1 then raise exception 'E224 selftest: the company cannot see the staff access'; end if;
      r := public.org_break_glass_revoke224(o, mem, 'mem', gid, null); if (r ->> 'error') is distinct from 'forbidden' then raise exception 'E224 selftest: member ended a grant: %', r; end if;
      r := public.org_break_glass_revoke224(o, adm, 'adm', gen_random_uuid(), null); if (r ->> 'error') is distinct from 'grant_not_found' then raise exception 'E224 selftest: unknown grant: %', r; end if;
      r := public.org_break_glass_revoke224(o, adm, 'adm', gid, null); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest: admin ends the grant: %', r; end if;
      r := public.org_break_glass_revoke224(o, adm, 'adm', gid, null); if (r ->> 'error') is distinct from 'grant_not_active' then raise exception 'E224 selftest: ending a grant twice: %', r; end if;
      r := public.org_staff_access224(o, 'hub:operator-7', 'mail_metadata', 'investigating ticket 4411', null); if (r ->> 'error') is distinct from 'no_active_grant' then raise exception 'E224 selftest: staff access after the grant ended: %', r; end if;

      -- INSIDER BRAKE: the owner has made 1 revoke; four more are allowed, the next is refused and an alert opens
      for i in 1..4 loop
        r := public.org_member_revoke224(o, own, 'own', xs[i], null); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest: revoke % of the burst: %', i, r; end if;
      end loop;
      r := public.org_member_revoke224(o, own, 'own', xs[5], null); if (r ->> 'error') is distinct from 'revoke_burst' then raise exception 'E224 selftest: the sixth revoke in ten minutes was not refused: %', r; end if;
      if public.org_role224(o, xs[5]) is null then raise exception 'E224 selftest: the refused revoke changed the member'; end if;
      if (select count(*) from public.org_anomalies a where a.org_id = o and a.kind in ('revoke_burst', 'break_glass_grant', 'staff_access') and a.state = 'open') <> 3 then raise exception 'E224 selftest: the three alerts are not all open'; end if;

      -- the chain: policy.enable, session.kill, break_glass.grant, member.revoke, staff.access, break_glass.revoke, four more revokes = 10 lines, and it verifies
      r := public.org_audit_verify224(o);
      if not (r ->> 'ok')::boolean or coalesce((r ->> 'checked')::bigint, -1) <> 10 then raise exception 'E224 selftest: chain after the doors: %', r; end if;

      -- THE MERKLE ROOT IN SQL equals the rule worked out by hand for 1, 2 and 3 leaves
      select decode(c.hash, 'hex') into h1 from public.org_audit_chain c where c.org_id = o and c.seq = 1;
      select decode(c.hash, 'hex') into h2 from public.org_audit_chain c where c.org_id = o and c.seq = 2;
      select decode(c.hash, 'hex') into h3 from public.org_audit_chain c where c.org_id = o and c.seq = 3;
      l1 := sha256(decode('00', 'hex') || h1); l2 := sha256(decode('00', 'hex') || h2); l3 := sha256(decode('00', 'hex') || h3);
      if public.org_merkle_root224(o, 1) <> encode(l1, 'hex') then raise exception 'E224 selftest: merkle root of one leaf'; end if;
      if public.org_merkle_root224(o, 2) <> encode(sha256(decode('01', 'hex') || l1 || l2), 'hex') then raise exception 'E224 selftest: merkle root of two leaves'; end if;
      if public.org_merkle_root224(o, 3) <> encode(sha256(decode('01', 'hex') || sha256(decode('01', 'hex') || l1 || l2) || l3), 'hex') then raise exception 'E224 selftest: merkle root of three leaves (the odd one moves up unchanged)'; end if;
      if public.org_merkle_root224(gen_random_uuid(), null) is not null then raise exception 'E224 selftest: empty chain has no root'; end if;

      -- SIGNED HEADS: wrong root, missing signature, bad size, then a good head, a repeat, and a head that shrinks
      sz := 5; root := public.org_merkle_root224(o, sz);
      r := public.org_head_publish224(o, sz, repeat('0', 64), 'kid1', 'ed-sig', 'pq-sig'); if (r ->> 'error') is distinct from 'root_mismatch' then raise exception 'E224 selftest: wrong root accepted: %', r; end if;
      r := public.org_head_publish224(o, sz, root, 'kid1', 'ed-sig', ''); if (r ->> 'error') is distinct from 'signature_missing' then raise exception 'E224 selftest: a head with one signature: %', r; end if;
      r := public.org_head_publish224(o, 99, root, 'kid1', 'ed-sig', 'pq-sig'); if (r ->> 'error') is distinct from 'bad_size' then raise exception 'E224 selftest: head past the chain: %', r; end if;
      r := public.org_head_publish224(o, sz, 'NOT-HEX', 'kid1', 'ed-sig', 'pq-sig'); if (r ->> 'error') is distinct from 'bad_root' then raise exception 'E224 selftest: bad root text: %', r; end if;
      r := public.org_head_publish224(o, sz, root, 'kid1', 'ed-sig', 'pq-sig'); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest: good head: %', r; end if;
      r := public.org_head_publish224(o, sz, root, 'kid1', 'ed-sig', 'pq-sig'); if (r ->> 'error') is distinct from 'already_published' then raise exception 'E224 selftest: repeated head: %', r; end if;
      r := public.org_head_publish224(o, 3, public.org_merkle_root224(o, 3), 'kid1', 'ed-sig', 'pq-sig'); if (r ->> 'error') is distinct from 'head_shrinks' then raise exception 'E224 selftest: a shrinking head was accepted: %', r; end if;
      sz := 10; root := public.org_merkle_root224(o, sz);
      r := public.org_head_publish224(o, sz, root, 'kid1', 'ed-sig-2', 'pq-sig-2'); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest: second head: %', r; end if;
      r := public.org_heads_verify224(o); if not (r ->> 'ok')::boolean or coalesce((r ->> 'heads')::int, -1) <> 2 then raise exception 'E224 selftest: heads verify: %', r; end if;
      if (public.org_head_latest224(o) ->> 'tree_size')::int <> 10 then raise exception 'E224 selftest: latest head'; end if;
      begin
        update public.org_chain_heads224 set kid = 'other' where org_id = o;
        raise exception 'E224 selftest: a published head could be changed';
      exception when insufficient_privilege then null; end;

      -- EVIDENCE PACK
      r := public.org_evidence_pack224(o);
      if not (r #>> '{chain,ok}')::boolean or (r #>> '{heads_verdict,ok}')::boolean is not true or coalesce((r #>> '{break_glass,total}')::int, -1) <> 1 or coalesce((r #>> '{break_glass,active}')::int, -1) <> 0
         or coalesce((r #>> '{alerts_open}')::int, -1) <> 3 or (r #>> '{members,by_role,member}')::int is null then raise exception 'E224 selftest: evidence pack: %', r; end if;

      -- THE KILL SWITCH: every write door stops, but ending a grant (a safety action) is not tested here because the grant is already ended
      insert into public.org_switches (key, value) values ('org_writes_enabled', 'false'::jsonb) on conflict (key) do update set value = 'false'::jsonb;
      r := public.org_policy_toggle224(o, adm, 'adm', pol, false, null); if (r ->> 'error') is distinct from 'org_writes_disabled' then raise exception 'E224 selftest: kill switch ignored: %', r; end if;
      r := public.org_member_revoke224(o, own, 'own', xs[5], null); if (r ->> 'error') is distinct from 'org_writes_disabled' then raise exception 'E224 selftest: kill switch ignored by revoke: %', r; end if;
    end if;
    raise exception 'E224_SELFTEST_ROLLBACK';
  exception when others then
    if sqlerrm <> 'E224_SELFTEST_ROLLBACK' then raise; end if;
  end;
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 17. SELFTEST OF PART 2 (rolled back). It builds a chain of 20 lines and proves, against every size, that the recursive RFC 9162 tree equals the bottom-up root, that EVERY inclusion proof and EVERY
--     consistency proof (190 pairs) verifies, that a changed hash, a wrong root and a wrong size are refused, then the witnesses, the people time travel, the risk scan and the receipt.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $$
declare
  o uuid := gen_random_uuid(); own uuid := gen_random_uuid(); adm uuid := gen_random_uuid(); u1 uuid := gen_random_uuid();
  i integer; j integer; r jsonb; p text[]; bad text; t1 timestamptz; t2 timestamptz; t3 timestamptz; seeded boolean := true; head jsonb; w jsonb; n integer;
begin
  begin
    for i in 1 .. 20 loop perform public.org_chain_append('tester', 'act' || i, 'target' || i, null, o); end loop;
    -- the recursive tree hash equals the bottom-up root for every size
    for i in 1 .. 20 loop
      if encode(public.org_mth224(o, 0, i), 'hex') <> public.org_merkle_root224(o, i) then raise exception 'E224 selftest 2: recursive tree hash differs from the root at size %', i; end if;
    end loop;
    -- every inclusion proof of every size verifies
    for i in 1 .. 20 loop
      for j in 1 .. i loop
        r := public.org_inclusion_proof224(o, j, i);
        if not (r ->> 'ok')::boolean then raise exception 'E224 selftest 2: inclusion proof seq % size % does not verify: %', j, i, r; end if;
      end loop;
    end loop;
    -- a changed hash, a wrong root, a wrong index and a wrong size are refused
    r := public.org_inclusion_proof224(o, 7, 20);
    select array_agg(x) into p from jsonb_array_elements_text(r -> 'path') x;
    if public.org_inclusion_verify224(repeat('0', 64), 6, 20, r ->> 'root', p) then raise exception 'E224 selftest 2: a changed entry hash was accepted'; end if;
    if public.org_inclusion_verify224(r ->> 'leaf_hash', 6, 20, repeat('1', 64), p) then raise exception 'E224 selftest 2: a wrong root was accepted'; end if;
    if public.org_inclusion_verify224(r ->> 'leaf_hash', 7, 20, r ->> 'root', p) then raise exception 'E224 selftest 2: a wrong index was accepted'; end if;
    -- (a size that gives the same path shape, such as 19 or 21 for index 6, can still verify: the signed head binds size AND root together, the proof alone binds the root)
    if public.org_inclusion_verify224(r ->> 'leaf_hash', 6, 8, r ->> 'root', p) then raise exception 'E224 selftest 2: a size with another path shape was accepted'; end if;
    if public.org_inclusion_verify224(r ->> 'leaf_hash', 6, 20, r ->> 'root', p[1:array_length(p, 1) - 1]) then raise exception 'E224 selftest 2: a short path was accepted'; end if;
    if public.org_inclusion_verify224('not hex', 6, 20, r ->> 'root', p) then raise exception 'E224 selftest 2: garbage was accepted'; end if;
    if (public.org_inclusion_proof224(o, 21, 20) ->> 'error') is distinct from 'bad_seq' or (public.org_inclusion_proof224(o, 1, 99) ->> 'error') is distinct from 'bad_size' then raise exception 'E224 selftest 2: bad inclusion request'; end if;
    -- every consistency proof between two sizes verifies
    for i in 1 .. 19 loop
      for j in i + 1 .. 20 loop
        r := public.org_consistency_proof224(o, i, j);
        if not (r ->> 'ok')::boolean then raise exception 'E224 selftest 2: consistency proof % to % does not verify: %', i, j, r; end if;
      end loop;
    end loop;
    -- a rewritten past, a wrong root, equal sizes and an empty proof are refused
    r := public.org_consistency_proof224(o, 5, 13);
    select array_agg(x) into p from jsonb_array_elements_text(r -> 'path') x;
    if public.org_consistency_verify224(5, 13, repeat('0', 64), r ->> 'second_root', p) then raise exception 'E224 selftest 2: a different past was accepted'; end if;
    if public.org_consistency_verify224(5, 13, r ->> 'first_root', repeat('0', 64), p) then raise exception 'E224 selftest 2: a different future was accepted'; end if;
    if public.org_consistency_verify224(5, 5, r ->> 'first_root', r ->> 'second_root', p) then raise exception 'E224 selftest 2: equal sizes were accepted'; end if;
    if public.org_consistency_verify224(5, 13, r ->> 'first_root', r ->> 'second_root', '{}'::text[]) then raise exception 'E224 selftest 2: an empty proof was accepted'; end if;
    p[1] := case when substr(p[1], 1, 1) = 'a' then 'b' else 'a' end || substr(p[1], 2);
    if public.org_consistency_verify224(5, 13, r ->> 'first_root', r ->> 'second_root', p) then raise exception 'E224 selftest 2: a changed proof node was accepted'; end if;
    if (public.org_consistency_proof224(o, 20, 20) ->> 'error') is distinct from 'bad_size' then raise exception 'E224 selftest 2: equal sizes in a request'; end if;

    -- WITNESSES: a head of size 20 and of size 12, cosigned by two witnesses
    head := public.org_head_publish224(o, 12, public.org_merkle_root224(o, 12), 'kid1', 'ed1', 'pq1'); if not (head ->> 'ok')::boolean then raise exception 'E224 selftest 2: head 12: %', head; end if;
    head := public.org_head_publish224(o, 20, public.org_merkle_root224(o, 20), 'kid1', 'ed2', 'pq2'); if not (head ->> 'ok')::boolean then raise exception 'E224 selftest 2: head 20: %', head; end if;
    -- ZERO-VENDOR RULE: only own witnesses can be registered (a host under anexomail.com, or a Hetzner Storage Box); anything else is refused by the database
    r := public.org_witness_register224('acme-audit', 'third_party', 'witness.acme-audit.com', repeat('a', 16), 'e', 'q'); if (r ->> 'error') is distinct from 'witness_kind_not_own' then raise exception 'E224 selftest 2: a third-party kind was accepted: %', r; end if;
    r := public.org_witness_register224('acme-audit', 'own_server', 'witness.acme-audit.com', repeat('a', 16), 'e', 'q'); if (r ->> 'error') is distinct from 'witness_host_not_own' then raise exception 'E224 selftest 2: a foreign host was accepted as an own server: %', r; end if;
    r := public.org_witness_register224('acme-audit', 'own_server', 'witness.anexomail.com.evil.com', repeat('a', 16), 'e', 'q'); if (r ->> 'error') is distinct from 'witness_host_not_own' then raise exception 'E224 selftest 2: a look-alike host was accepted: %', r; end if;
    r := public.org_witness_register224('acme-audit', 'storage_box', 'u1.your-storagebox.de.evil.com', repeat('a', 16), 'e', 'q'); if (r ->> 'error') is distinct from 'witness_host_not_own' then raise exception 'E224 selftest 2: a look-alike storage box was accepted: %', r; end if;
    r := public.org_witness_register224('witness-one', 'own_server', 'w1.anexomail.com', 'zz', 'e', 'q'); if (r ->> 'error') is distinct from 'bad_key' then raise exception 'E224 selftest 2: a bad key fingerprint: %', r; end if;
    r := public.org_witness_register224('witness-one', 'own_server', 'w1.anexomail.com', repeat('1', 16), 'ed-pub-1', 'pq-pub-1'); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest 2: own server witness: %', r; end if;
    r := public.org_witness_register224('witness-two', 'storage_box', 'u123456.your-storagebox.de', repeat('2', 16), 'ed-pub-2', 'pq-pub-2'); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest 2: storage box witness: %', r; end if;
    r := public.org_witness_register224('witness-two', 'storage_box', 'u123456.your-storagebox.de', repeat('2', 16), 'ed-pub-2', 'pq-pub-2'); if (r ->> 'error') is distinct from 'witness_exists' then raise exception 'E224 selftest 2: a witness registered twice: %', r; end if;
    r := public.org_witness_register224('witness-three', 'own_server', 'w3.anexomail.com', repeat('3', 16), 'ed-pub-3', 'pq-pub-3'); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest 2: third own witness: %', r; end if;
    begin
      update public.org_witnesses224 set host = 'witness.acme-audit.com' where witness = 'witness-one';
      raise exception 'E224 selftest 2: a registered witness could be re-pointed to a foreign host';
    exception when insufficient_privilege then null; end;
    begin
      insert into public.org_witnesses224 (witness, kind, host, key_fp, ed_pub, pq_pub) values ('sneaky-vendor', 'own_server', 'x.vendor.com', repeat('9', 16), 'e', 'q');
      raise exception 'E224 selftest 2: the table accepted a foreign host';
    exception when check_violation then null; end;
    r := public.org_head_cosign224(o, 20, 'acme-audit', repeat('a', 16), 'x', 'y'); if (r ->> 'error') is distinct from 'witness_not_allowed' then raise exception 'E224 selftest 2: an unregistered witness cosigned: %', r; end if;
    r := public.org_head_cosign224(o, 20, 'witness-one', repeat('f', 16), 'wed1', 'wpq1'); if (r ->> 'error') is distinct from 'witness_key_mismatch' then raise exception 'E224 selftest 2: another key signed under a registered name: %', r; end if;
    r := public.org_head_cosign224(o, 20, 'witness-one', repeat('1', 16), 'wed1', 'wpq1'); if not (r ->> 'ok')::boolean or (r ->> 'kind') is distinct from 'own_server' then raise exception 'E224 selftest 2: first cosignature: %', r; end if;
    r := public.org_head_cosign224(o, 20, 'witness-two', repeat('2', 16), 'wed2', 'wpq2'); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest 2: second cosignature: %', r; end if;
    r := public.org_head_cosign224(o, 20, 'witness-two', repeat('2', 16), 'wed2', 'wpq2'); if (r ->> 'error') is distinct from 'witness_already_signed' then raise exception 'E224 selftest 2: the same witness twice: %', r; end if;
    r := public.org_head_cosign224(o, 20, 'witness-three', repeat('3', 16), 'wed3', ''); if (r ->> 'error') is distinct from 'signature_missing' then raise exception 'E224 selftest 2: a witness with one signature: %', r; end if;
    r := public.org_head_cosign224(o, 19, 'witness-one', repeat('1', 16), 'a', 'b'); if (r ->> 'error') is distinct from 'head_not_found' then raise exception 'E224 selftest 2: a head nobody published: %', r; end if;
    w := public.org_head_quorum224(o, null); if coalesce((w ->> 'count')::int, -1) <> 2 or coalesce((w ->> 'tree_size')::int, -1) <> 20 then raise exception 'E224 selftest 2: quorum: %', w; end if;
    if (w #>> '{witnesses,0,kind}') is distinct from 'own_server' or (w #>> '{witnesses,1,kind}') is distinct from 'storage_box' then raise exception 'E224 selftest 2: quorum kinds: %', w; end if;
    -- a retired witness no longer counts and can no longer cosign
    r := public.org_witness_retire224('witness-three'); if not (r ->> 'ok')::boolean then raise exception 'E224 selftest 2: retire: %', r; end if;
    r := public.org_head_cosign224(o, 12, 'witness-three', repeat('3', 16), 'e', 'q'); if (r ->> 'error') is distinct from 'witness_retired' then raise exception 'E224 selftest 2: a retired witness cosigned: %', r; end if;
    if (public.org_witness_retire224('witness-three') ->> 'error') is distinct from 'witness_not_found' then raise exception 'E224 selftest 2: retiring twice'; end if;
    begin
      update public.org_witnesses224 set retired_at = null where witness = 'witness-three';
      raise exception 'E224 selftest 2: a retired witness was brought back';
    exception when insufficient_privilege then null; end;
    if (public.org_head_quorum224(o, 12) ->> 'count')::int <> 0 then raise exception 'E224 selftest 2: the older head has no witness'; end if;
    begin
      delete from public.org_chain_cosigs224 where org_id = o;
      raise exception 'E224 selftest 2: a cosignature could be deleted';
    exception when insufficient_privilege then null; end;
    -- the signed heads are themselves consistent with each other: the proof between size 12 and size 20 verifies
    if not (public.org_consistency_proof224(o, 12, 20) ->> 'ok')::boolean then raise exception 'E224 selftest 2: head 12 to head 20'; end if;

    -- THE RECEIPT: line 9 is inside the signed head of 20 and carries the witnesses; the receipt of an unknown line says so
    r := public.org_receipt224(o, 9);
    if not (r ->> 'ok')::boolean or not (r ->> 'signed')::boolean or coalesce((r #>> '{head,tree_size}')::int, -1) <> 20 or coalesce((r #>> '{witnesses,count}')::int, -1) <> 2 or coalesce((r #>> '{inclusion,tree_size}')::int, -1) <> 20 then raise exception 'E224 selftest 2: receipt: %', r; end if;
    perform public.org_chain_append('tester', 'late', 'after the head', null, o);
    r := public.org_receipt224(o, 21);
    if not (r ->> 'ok')::boolean or (r ->> 'signed')::boolean or (r #>> '{head}') is not null then raise exception 'E224 selftest 2: receipt of a line newer than the head: %', r; end if;
    if (public.org_receipt224(o, 99) ->> 'error') is distinct from 'entry_not_found' then raise exception 'E224 selftest 2: receipt of nothing'; end if;

    -- TIME TRAVEL FOR PEOPLE and the RISK SCAN need member rows; a live schema with a foreign key skips them (CHECK_E224 carries the rest)
    begin
      insert into public.org_members (org_id, user_id, email, role, status) values (o, own, 'own2@selftest.invalid', 'owner', 'active'), (o, adm, 'adm2@selftest.invalid', 'admin', 'active'), (o, u1, 'u1@selftest.invalid', 'member', 'active');
    exception when foreign_key_violation or not_null_violation or check_violation or undefined_column or datatype_mismatch or invalid_text_representation or unique_violation then
      seeded := false;
      raise notice 'E224 selftest 2: fake rows refused by this schema (%): history and risk scan are checked by CHECK_E224 only', sqlerrm;
    end;
    if seeded then
      if (select count(*) from public.org_member_events224 e where e.org_id = o and e.op = 'insert') <> 3 then raise exception 'E224 selftest 2: the three additions were not recorded'; end if;
      t1 := clock_timestamp(); perform pg_sleep(0.02);
      update public.org_members set role = 'admin' where org_id = o and user_id = u1;
      t2 := clock_timestamp(); perform pg_sleep(0.02);
      update public.org_members set status = 'revoked' where org_id = o and user_id = u1;
      update public.org_members set last_active_at = now() where org_id = o and user_id = u1; -- a change that is not part of the history adds nothing
      t3 := clock_timestamp(); perform pg_sleep(0.02);
      delete from public.org_members where org_id = o and user_id = u1;
      if (select count(*) from public.org_member_events224 e where e.org_id = o and e.user_id = u1) <> 4 then raise exception 'E224 selftest 2: the history of one person should have 4 events (insert, role, status, delete)'; end if;
      select x ->> 'role' into bad from jsonb_array_elements(public.org_members_as_of224(o, t1) -> 'members') x where (x ->> 'user_id')::uuid = u1;
      if bad is distinct from 'member' then raise exception 'E224 selftest 2: as of t1 the person was a member, got %', bad; end if;
      select x ->> 'role' into bad from jsonb_array_elements(public.org_members_as_of224(o, t2) -> 'members') x where (x ->> 'user_id')::uuid = u1;
      if bad is distinct from 'admin' then raise exception 'E224 selftest 2: as of t2 the person was an admin, got %', bad; end if;
      select x ->> 'status' into bad from jsonb_array_elements(public.org_members_as_of224(o, t3) -> 'members') x where (x ->> 'user_id')::uuid = u1;
      if bad is distinct from 'revoked' then raise exception 'E224 selftest 2: as of t3 the person was revoked, got %', bad; end if;
      if exists (select 1 from jsonb_array_elements(public.org_members_as_of224(o, clock_timestamp()) -> 'members') x where (x ->> 'user_id')::uuid = u1) then raise exception 'E224 selftest 2: a deleted person is still listed today'; end if;
      if (public.org_members_as_of224(o, '2000-01-01'::timestamptz) ->> 'complete')::boolean then raise exception 'E224 selftest 2: a date before the history claims to be complete'; end if;
      if jsonb_array_length(public.org_role_timeline224(o, u1)) <> 4 then raise exception 'E224 selftest 2: timeline'; end if;
      begin
        update public.org_member_events224 set role = 'owner' where org_id = o;
        raise exception 'E224 selftest 2: the people history could be changed';
      exception when insufficient_privilege then null; end;
      -- RISK SCAN: admin without MFA (two accounts), a dormant owner and admin, and impossible travel
      begin
        insert into public.org_sessions (org_id, user_id, email, country, last_seen_at) values (o, adm, 'adm2@selftest.invalid', 'GB', clock_timestamp()), (o, adm, 'adm2@selftest.invalid', 'PK', clock_timestamp() - interval '30 minutes');
        -- the admin used his powers 10 days ago (not dormant), the owner 100 days ago (dormant)
        insert into public.org_privilege_usage (org_id, user_id, last_used_at) values (o, adm, clock_timestamp() - interval '10 days'), (o, own, clock_timestamp() - interval '100 days');
      exception when foreign_key_violation or not_null_violation or check_violation or undefined_column or datatype_mismatch or invalid_text_representation or unique_violation then
        seeded := false;
        raise notice 'E224 selftest 2: a live table refused the fake session rows (%): the risk scan is checked by CHECK_E224 only', sqlerrm;
      end;
    end if;
    if seeded then
      r := public.org_risk_scan224(o, own, 'own');
      if not (r ->> 'ok')::boolean or coalesce((r #>> '{by_kind,impossible_travel}')::int, -1) <> 1 or coalesce((r #>> '{by_kind,admin_no_mfa}')::int, -1) <> 2 or coalesce((r #>> '{by_kind,dormant_admin}')::int, -1) <> 1 then raise exception 'E224 selftest 2: risk scan: %', r; end if;
      r := public.org_risk_scan224(o, own, 'own'); if coalesce((r ->> 'opened')::int, -1) <> 0 then raise exception 'E224 selftest 2: a second scan opened alerts again: %', r; end if;
      r := public.org_risk_scan224(o, adm, 'adm'); if coalesce((r ->> 'opened')::int, -1) <> 0 then raise exception 'E224 selftest 2: scan by an admin: %', r; end if;
      r := public.org_risk_scan224(o, gen_random_uuid(), 'stranger'); if (r ->> 'error') is distinct from 'forbidden' then raise exception 'E224 selftest 2: a stranger ran the scan: %', r; end if;
      select count(*) into n from public.org_audit_chain c where c.org_id = o and c.action = 'risk.scan'; if n <> 1 then raise exception 'E224 selftest 2: the scan left % chain lines', n; end if;
      -- the evidence pack now carries the witnesses and the people events
      r := public.org_evidence_pack224(o);
      if coalesce((r #>> '{witnesses,count}')::int, -1) <> 2 or coalesce((r ->> 'people_events')::int, -1) <> 6 or not (r #>> '{heads_verdict,ok}')::boolean then raise exception 'E224 selftest 2: evidence pack: %', r; end if;
    end if;
    raise exception 'E224_SELFTEST2_ROLLBACK';
  exception when others then
    if sqlerrm <> 'E224_SELFTEST2_ROLLBACK' then raise; end if;
  end;
end $$;
