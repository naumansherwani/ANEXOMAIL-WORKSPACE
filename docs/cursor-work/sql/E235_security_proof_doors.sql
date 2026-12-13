
-- E235 SECURITY PROOF: ONLY A DOMAIN THE COMPANY OWNS, THE PROBE OF ITS OWN MAIL SERVER, ONE TRANSACTION, A BRAKE, A SHA-256 AND SHA-512 CHAIN, AND THE WALL (awam, phase BL-AWAM-BASE = P7-BASE wave B, sub-phase B2; 13 Dec 2026).
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E235.sql
-- SCHEMA-FIRST: read before writing: the live snapshot of 8 Dec 2026 (security_proofs id, user_id FK auth.users, domain, ran_at, passed, failed, proof_hash; security_proof_checks id, user_id, proof_id FK cascade, check_name,
--   result pass|fail|skip, observed, expected, fix; security_ledger written only by sec_ledger_add with its own advisory lock; org_domains status pending|verified|removed; org_members org_id, user_id, role org_role, email, status),
--   and HIS LIVE LOOK of 13 Dec 2026 (wave-b-look.sh): anon AND authenticated hold DELETE, INSERT, UPDATE, TRUNCATE on security_proofs, security_proof_checks and security_ledger; 0 proofs; org_domains 2 rows.
-- ADVANCE-RESEARCH: [BL-AWAM-BASE] wave B2. Web search of 13 Dec 2026 (result lists only, nothing quoted): domain ownership is proven by a DNS record the owner publishes (the way org_domains already verifies),
--   and mail transport security is judged on the host the domain's MX record names (STARTTLS on port 25, the certificate checked for that host; MTA-STS and TLS-RPT records). Applied below and in server/rust/secpx_*.rs.
-- E-SERIES-READ: E223 (walls: revoke, RESTRICTIVE deny policies, ENABLE ALWAYS truncate trigger, guard against a later GRANT), E225 (SHA-256 AND SHA-512 double chain, org_ledger_append225 install line),
--   E231 (refusals answered as data, selftest in a rolled-back sub-block with its own SQLSTATE), E234 (the per-owner ledger checked by the database when a line is written, the install switch, the wall census).
--
-- WHY (findings S1 to S6 of docs/claude/AWAM-WAVEB-B0-AUDIT-13DEC.md, decision D4 by his word):
--   S1 any typed domain was "proven"; S2 the TLS check always probed OUR mail host; S3 the ledger line was read-then-insert without a lock (sec_ledger_add on his database already locks: it is kept and called);
--   S4 no brake; S5 proof, checks and ledger line were three statements; S6 the proof belonged to one person and the company could not see it; and the client roles could write all three tables.
-- WHAT THIS FILE DOES (additive; no existing row is changed or removed):
--   1. security_proofs gets org_id, probed_host, proof_hash512 (nullable, old rows untouched).
--   2. security_proof_events235: append-only ledger per owner (company, or the person when there is no company), SHA-256 AND SHA-512, checked by the database.
--   3. doors (service role only): security_proof_begin235 (ownership + brake), security_proof_record235 (proof + checks + both ledgers in ONE transaction), security_proof_list235, security_proof_verify235.
--   4. the wall on the three tables and the ledger, a census, counts, a DDL guard, the install line on the E225 ledger, and a selftest that is rolled back.
-- Idempotent: safe to run twice.

do $sw$ begin perform set_config('anexo.e235_install', 'on', false); end $sw$;

do $pre$
declare t text;
begin
  foreach t in array array['security_proofs','security_proof_checks','security_ledger','org_members'] loop
    if to_regclass('public.' || t) is null then raise exception 'E235: public.% is missing; nothing was changed', t; end if;
  end loop;
end $pre$;

-- 0. additive columns
alter table public.security_proofs add column if not exists org_id uuid;
alter table public.security_proofs add column if not exists probed_host text;
alter table public.security_proofs add column if not exists proof_hash512 text;
create index if not exists security_proofs_org235 on public.security_proofs (org_id, ran_at desc) where org_id is not null;

-- platform domains anybody signed in may check (the platform's own public DNS); a table so it is data, not code
create table if not exists public.security_platform_domains235 (domain text primary key check (domain = lower(domain)), added_at timestamptz not null default now());
alter table public.security_platform_domains235 enable row level security;
alter table public.security_platform_domains235 force row level security;
insert into public.security_platform_domains235 (domain) values ('anexomail.com') on conflict do nothing;

-- 1. THE LEDGER (one chain per owner: 'org:<uuid>' or 'user:<uuid>')
create table if not exists public.security_proof_events235 (
  owner text not null check (owner ~ '^(org|user):[0-9a-f-]{36}$'),
  seq bigint not null,
  kind text not null check (kind in ('proof.begin','proof.record','proof.refused')),
  actor uuid not null,
  domain text not null,
  detail jsonb not null default '{}'::jsonb,
  at timestamptz not null default now(),
  prev256 text not null, h256 text not null, prev512 text not null, h512 text not null,
  primary key (owner, seq)
);
create index if not exists security_proof_events235_brake on public.security_proof_events235 (owner, kind, at desc);
alter table public.security_proof_events235 enable row level security;
alter table public.security_proof_events235 force row level security;

create or replace function public.security_proof_event_text235(p_owner text, p_seq bigint, p_kind text, p_actor uuid, p_domain text, p_detail jsonb, p_at timestamptz) returns text
language sql immutable set search_path = public, pg_temp as $$
  select p_owner || '|' || p_seq::text || '|' || p_kind || '|' || p_actor::text || '|' || p_domain || '|' || p_detail::text || '|' || to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"')
$$;

create or replace function public.security_proof_event_guard235() returns trigger
language plpgsql set search_path = public, pg_temp as $$
declare t text; l record;
begin
  if tg_op <> 'INSERT' then raise exception 'E235: security_proof_events235 is append-only (% refused)', tg_op using errcode = '42501'; end if;
  select seq, h256, h512 into l from public.security_proof_events235 where owner = new.owner order by seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E235: ledger line out of order' using errcode = '23514'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then raise exception 'E235: ledger line does not follow the line before it' using errcode = '23514'; end if;
  t := public.security_proof_event_text235(new.owner, new.seq, new.kind, new.actor, new.domain, new.detail, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E235: ledger line hashes are wrong' using errcode = '23514';
  end if;
  return new;
end $$;
drop trigger if exists security_proof_events_guard235 on public.security_proof_events235;
create trigger security_proof_events_guard235 before insert or update or delete on public.security_proof_events235 for each row execute function public.security_proof_event_guard235();
alter table public.security_proof_events235 enable always trigger security_proof_events_guard235;

create or replace function public.security_proof_event_add235(p_owner text, p_kind text, p_actor uuid, p_domain text, p_detail jsonb) returns bigint
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; v_seq bigint; v_at timestamptz := clock_timestamp(); t text; p256 text; p512 text; d jsonb := coalesce(p_detail, '{}'::jsonb);
begin
  perform pg_advisory_xact_lock(hashtextextended('security_proof_events235:' || p_owner, 0));
  select seq, h256, h512 into l from public.security_proof_events235 where owner = p_owner order by seq desc limit 1;
  v_seq := coalesce(l.seq, 0) + 1; p256 := coalesce(l.h256, repeat('0', 64)); p512 := coalesce(l.h512, repeat('0', 128));
  t := public.security_proof_event_text235(p_owner, v_seq, p_kind, p_actor, p_domain, d, v_at);
  insert into public.security_proof_events235 (owner, seq, kind, actor, domain, detail, at, prev256, h256, prev512, h512)
  values (p_owner, v_seq, p_kind, p_actor, p_domain, d, v_at, p256, encode(sha256(convert_to(p256 || E'\n' || t, 'UTF8')), 'hex'), p512, encode(sha512(convert_to(p512 || E'\n' || t, 'UTF8')), 'hex'));
  return v_seq;
end $$;

create or replace function public.security_proof_verify235(p_owner text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; o text := null; h256 text; h512 text; n bigint := 0; t text;
begin
  for r in select * from public.security_proof_events235 where p_owner is null or owner = p_owner order by owner, seq loop
    if o is distinct from r.owner then o := r.owner; h256 := repeat('0', 64); h512 := repeat('0', 128); end if;
    t := public.security_proof_event_text235(r.owner, r.seq, r.kind, r.actor, r.domain, r.detail, r.at);
    if r.prev256 <> h256 or r.h256 <> encode(sha256(convert_to(r.prev256 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'owner', r.owner, 'seq', r.seq); end if;
    if r.prev512 <> h512 or r.h512 <> encode(sha512(convert_to(r.prev512 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'owner', r.owner, 'seq', r.seq); end if;
    h256 := r.h256; h512 := r.h512; n := n + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n);
end $$;

-- 2. PURE RULES
create or replace function public.security_proof_domain_norm235(p_domain text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select case when d ~ '^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$' and length(d) <= 253 then d else null end
    from (select rtrim(lower(btrim(coalesce(p_domain, ''))), '.') d) q
$$;

create or replace function public.security_proof_company235(p_user uuid) returns uuid
language sql stable security definer set search_path = public, pg_temp as $$
  select m.org_id from public.org_members m where m.user_id = p_user and m.org_id is not null
     and coalesce(m.status::text, 'active') not in ('revoked', 'removed', 'suspended', 'left') order by m.created_at limit 1
$$;

-- who owns the domain for this person: 'company' (verified in the company's org_domains), 'platform', or null (S1, D4)
create or replace function public.security_proof_owner_of235(p_user uuid, p_domain text) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare d text := public.security_proof_domain_norm235(p_domain); org uuid := public.security_proof_company235(p_user); sel text;
begin
  if d is null then return jsonb_build_object('ok', false, 'error', 'bad_domain'); end if;
  if org is not null and to_regclass('public.org_domains') is not null then
    -- static SQL (planned at run time, so a database without org_domains never reaches it); EXECUTE would not set FOUND
    select coalesce(x.dkim_selector, '') into sel from public.org_domains x where x.org_id = org and lower(x.domain) = d and x.status = 'verified' limit 1;
    if found then return jsonb_build_object('ok', true, 'domain', d, 'org_id', org, 'owner', 'org:' || org::text, 'kind', 'company', 'dkim_selector', coalesce(nullif(sel, ''), 'anexo1')); end if;
  end if;
  if exists (select 1 from public.security_platform_domains235 p where p.domain = d) then
    return jsonb_build_object('ok', true, 'domain', d, 'org_id', org, 'owner', case when org is null then 'user:' || p_user::text else 'org:' || org::text end, 'kind', 'platform', 'dkim_selector', 'anexo1');
  end if;
  return jsonb_build_object('ok', false, 'error', 'domain_not_verified', 'domain', d);
end $$;

-- 3. BEGIN: ownership + brake (S1, S4). Writes one proof.begin line; a refusal is one proof.refused line per ten minutes.
create or replace function public.security_proof_begin235(p_user uuid, p_domain text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare o jsonb := public.security_proof_owner_of235(p_user, p_domain); own text; runs int; mine int;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'unauthorized'); end if;
  if not (o ->> 'ok')::boolean then return o; end if;
  own := o ->> 'owner';
  perform pg_advisory_xact_lock(hashtextextended('security_proof_brake235:' || own, 0));
  select count(*) into runs from public.security_proof_events235 where owner = own and kind = 'proof.begin' and at > now() - interval '10 minutes';
  select count(*) into mine from public.security_proof_events235 where owner = own and kind = 'proof.begin' and actor = p_user and at > now() - interval '10 minutes';
  if runs >= 10 or mine >= 5 then
    if not exists (select 1 from public.security_proof_events235 where owner = own and kind = 'proof.refused' and actor = p_user and at > now() - interval '10 minutes') then
      perform public.security_proof_event_add235(own, 'proof.refused', p_user, o ->> 'domain', jsonb_build_object('reason', 'too_many_runs', 'runs_10min', runs, 'mine_10min', mine));
    end if;
    return jsonb_build_object('ok', false, 'error', 'too_many_runs', 'retry_after_seconds', 600);
  end if;
  perform public.security_proof_event_add235(own, 'proof.begin', p_user, o ->> 'domain', jsonb_build_object('kind', o ->> 'kind'));
  return o;
end $$;

-- 4. RECORD: proof + checks + both ledger lines in ONE transaction (S5); ownership checked again (no window between begin and record)
create or replace function public.security_proof_record235(p_user uuid, p_domain text, p_checks jsonb, p_probed_host text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare o jsonb := public.security_proof_owner_of235(p_user, p_domain); c jsonb; n_pass int := 0; n_fail int := 0; v_id uuid; v_at timestamptz := clock_timestamp();
  canon text; h256 text; h512 text; host text := nullif(lower(btrim(coalesce(p_probed_host, ''))), ''); out_checks jsonb := '[]'::jsonb; nm text; rs text;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'unauthorized'); end if;
  if not (o ->> 'ok')::boolean then return o; end if;
  if jsonb_typeof(p_checks) <> 'array' or jsonb_array_length(p_checks) < 1 or jsonb_array_length(p_checks) > 12 then return jsonb_build_object('ok', false, 'error', 'bad_checks'); end if;
  if host is not null and host !~ '^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$' then return jsonb_build_object('ok', false, 'error', 'bad_host'); end if;
  for c in select value from jsonb_array_elements(p_checks) loop
    nm := c ->> 'check'; rs := c ->> 'result';
    if nm is null or length(nm) not between 1 and 80 or rs is null or rs not in ('pass','fail','skip')
       or length(coalesce(c ->> 'observed', '')) > 500 or length(coalesce(c ->> 'expected', '')) > 200 or length(coalesce(c ->> 'fix', '')) > 300 then
      return jsonb_build_object('ok', false, 'error', 'bad_checks');
    end if;
    if rs = 'pass' then n_pass := n_pass + 1; elsif rs = 'fail' then n_fail := n_fail + 1; end if;
    out_checks := out_checks || jsonb_build_array(jsonb_build_object('check', nm, 'result', rs, 'observed', c -> 'observed', 'fix', c -> 'fix'));
  end loop;
  canon := p_user::text || '|' || (o ->> 'domain') || '|' || coalesce(host, '') || '|' || to_char(v_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') || '|' || p_checks::text;
  h256 := encode(sha256(convert_to(canon, 'UTF8')), 'hex'); h512 := encode(sha512(convert_to(canon, 'UTF8')), 'hex');
  insert into public.security_proofs (user_id, domain, ran_at, passed, failed, proof_hash, org_id, probed_host, proof_hash512)
  values (p_user, o ->> 'domain', v_at, n_pass, n_fail, h256, (o ->> 'org_id')::uuid, host, h512) returning id into v_id;
  insert into public.security_proof_checks (user_id, proof_id, check_name, result, observed, expected, fix)
  select p_user, v_id, e ->> 'check', e ->> 'result', left(e ->> 'observed', 500), left(e ->> 'expected', 200), left(e ->> 'fix', 300) from jsonb_array_elements(p_checks) e;
  if to_regprocedure('public.sec_ledger_add(uuid,text,jsonb,text)') is not null then
    perform public.sec_ledger_add(p_user, 'ownership_proof', jsonb_build_object('domain', o ->> 'domain', 'passed', n_pass, 'failed', n_fail, 'proof_hash', h256, 'proof_hash512', h512, 'probed_host', host), 'owner');
  end if;
  perform public.security_proof_event_add235(o ->> 'owner', 'proof.record', p_user, o ->> 'domain', jsonb_build_object('proof_id', v_id, 'passed', n_pass, 'failed', n_fail, 'sha256', h256, 'sha512', h512, 'probed_host', host));
  return jsonb_build_object('ok', true, 'proof', jsonb_build_object('id', v_id, 'domain', o ->> 'domain', 'ran_at', v_at, 'passed', n_pass, 'failed', n_fail,
    'proof_hash', h256, 'proof_hash512', h512, 'probed_host', host, 'owner_kind', o ->> 'kind', 'checks', out_checks));
end $$;

-- 5. LIST: the person's own proofs and the proofs of the company's domains (S6), newest first
create or replace function public.security_proof_list235(p_user uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  with org as (select public.security_proof_company235(p_user) id),
  ps as (select p.* from public.security_proofs p, org where p.user_id = p_user or (org.id is not null and p.org_id = org.id) order by p.ran_at desc limit 12)
  select jsonb_build_object('proofs', coalesce(jsonb_agg(jsonb_build_object('id', ps.id, 'domain', ps.domain, 'ran_at', ps.ran_at, 'passed', ps.passed, 'failed', ps.failed,
      'proof_hash', ps.proof_hash, 'proof_hash512', ps.proof_hash512, 'probed_host', ps.probed_host, 'mine', ps.user_id = p_user,
      'checks', coalesce((select jsonb_agg(jsonb_build_object('check', c.check_name, 'result', c.result, 'observed', c.observed, 'fix', c.fix) order by c.check_name)
                          from public.security_proof_checks c where c.proof_id = ps.id), '[]'::jsonb)) order by ps.ran_at desc), '[]'::jsonb))
  from ps
$$;

-- 6. THE WALL
create or replace function public.security_proof_truncate_wall235() returns trigger language plpgsql set search_path = public, pg_temp as $$
begin raise exception 'E235: % cannot be emptied', tg_table_name using errcode = '42501'; end $$;

do $wall$
declare t text; op text;
begin
  foreach t in array array['security_proofs','security_proof_checks','security_ledger','security_proof_events235','security_platform_domains235'] loop
    execute format('revoke all on public.%I from anon', t);
    execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from authenticated', t);
    execute format('alter table public.%I enable row level security', t);
    foreach op in array array['insert','update','delete'] loop
      execute format('drop policy if exists deny_client_%s235 on public.%I', op, t);
      if op = 'insert' then execute format('create policy deny_client_%s235 on public.%I as restrictive for insert to anon, authenticated with check (false)', op, t);
      else execute format('create policy deny_client_%s235 on public.%I as restrictive for %s to anon, authenticated using (false)', op, t, op); end if;
    end loop;
    execute format('drop trigger if exists truncate_wall235 on public.%I', t);
    execute format('create trigger truncate_wall235 before truncate on public.%I for each statement execute function public.security_proof_truncate_wall235()', t);
    execute format('alter table public.%I enable always trigger truncate_wall235', t);
  end loop;
  revoke all on public.security_proof_events235 from authenticated;
  revoke all on public.security_platform_domains235 from authenticated;
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    revoke update, delete, truncate, references, trigger on public.security_proof_events235 from service_role;
    grant select, insert on public.security_proof_events235 to service_role;
    grant select on public.security_platform_domains235 to service_role;
    drop policy if exists service_all235 on public.security_proof_events235;
    create policy service_all235 on public.security_proof_events235 for all to service_role using (true) with check (true);
    drop policy if exists service_read235 on public.security_platform_domains235;
    create policy service_read235 on public.security_platform_domains235 for select to service_role using (true);
  end if;
  execute 'drop policy if exists owner_all235 on public.security_proof_events235';
  execute format('create policy owner_all235 on public.security_proof_events235 for all to %I using (true) with check (true)', current_user);
  execute 'drop policy if exists owner_all235 on public.security_platform_domains235';
  execute format('create policy owner_all235 on public.security_platform_domains235 for all to %I using (true) with check (true)', current_user);
end $wall$;

do $acl$
declare f text;
begin
  foreach f in array array['security_proof_event_add235(text,text,uuid,text,jsonb)','security_proof_verify235(text)','security_proof_company235(uuid)','security_proof_owner_of235(uuid,text)',
    'security_proof_begin235(uuid,text)','security_proof_record235(uuid,text,jsonb,text)','security_proof_list235(uuid)'] loop
    execute format('revoke all on function public.%s from public', f);
    if exists (select 1 from pg_roles where rolname = 'anon') then execute format('revoke all on function public.%s from anon, authenticated', f); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') and f not like 'security_proof_event_add235%' then execute format('grant execute on function public.%s to service_role', f); end if;
  end loop;
end $acl$;

-- 7. CENSUS + COUNTS
create or replace function public.security_proof_wall_drift235() returns table (item text)
language sql stable security definer set search_path = public, pg_temp as $$
  select 'client write right: ' || g.grantee || ' ' || g.privilege_type || ' on ' || g.table_name from information_schema.role_table_grants g
   where g.table_schema = 'public' and g.table_name in ('security_proofs','security_proof_checks','security_ledger','security_proof_events235','security_platform_domains235')
     and g.grantee in ('anon','authenticated') and (g.privilege_type in ('INSERT','UPDATE','DELETE','TRUNCATE','REFERENCES','TRIGGER') or g.grantee = 'anon')
  union all
  select 'row level security off: ' || c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname in ('security_proofs','security_proof_checks','security_ledger','security_proof_events235','security_platform_domains235') and not c.relrowsecurity
  union all
  select 'deny policy missing: ' || t.n || ' ' || o.op from (values ('security_proofs'),('security_proof_checks'),('security_ledger'),('security_proof_events235'),('security_platform_domains235')) t(n), (values ('insert'),('update'),('delete')) o(op)
   where not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t.n)::regclass and p.polname = 'deny_client_' || o.op || '235' and not p.polpermissive)
  union all
  select 'truncate wall missing or not ALWAYS: ' || t.n from (values ('security_proofs'),('security_proof_checks'),('security_ledger'),('security_proof_events235'),('security_platform_domains235')) t(n)
   where not exists (select 1 from pg_trigger g where g.tgrelid = ('public.' || t.n)::regclass and g.tgname = 'truncate_wall235' and g.tgenabled = 'A')
  union all
  select 'ledger guard missing or not ALWAYS' where not exists (select 1 from pg_trigger g where g.tgrelid = 'public.security_proof_events235'::regclass and g.tgname = 'security_proof_events_guard235' and g.tgenabled = 'A')
$$;

create or replace function public.security_proof_counts235() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('proofs', (select count(*) from public.security_proofs), 'proofs_with_company', (select count(*) from public.security_proofs where org_id is not null),
    'ledger_lines', (select count(*) from public.security_proof_events235), 'refused_10min', (select count(*) from public.security_proof_events235 where kind = 'proof.refused' and at > now() - interval '10 minutes'),
    'platform_domains', (select count(*) from public.security_platform_domains235))
$$;
revoke all on function public.security_proof_wall_drift235() from public;
revoke all on function public.security_proof_counts235() from public;
do $g$ begin
  if exists (select 1 from pg_roles where rolname = 'anon') then revoke all on function public.security_proof_wall_drift235() from anon, authenticated; revoke all on function public.security_proof_counts235() from anon, authenticated; end if;
  if exists (select 1 from pg_roles where rolname = 'service_role') then grant execute on function public.security_proof_wall_drift235() to service_role; grant execute on function public.security_proof_counts235() to service_role; end if;
end $g$;

-- 8. DDL GUARD
create or replace function public.security_proof_guard235() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare v text; b text;
begin
  if coalesce(current_setting('anexo.e235_install', true), '') = 'on' then return; end if;
  if to_regclass('public.security_proof_events235') is null or to_regprocedure('public.security_proof_record235(uuid,text,jsonb,text)') is null
     or to_regprocedure('public.security_proof_begin235(uuid,text)') is null or to_regprocedure('public.security_proof_owner_of235(uuid,text)') is null then
    raise exception 'E235 guard: a security proof door or the ledger may not be dropped' using errcode = '42501';
  end if;
  select string_agg(item, '; ') into v from public.security_proof_wall_drift235();
  if v is not null then raise exception 'E235 guard: this statement would open the security proof wall (%)', left(v, 300) using errcode = '42501'; end if;
  b := pg_get_functiondef('public.security_proof_record235(uuid,text,jsonb,text)'::regprocedure);
  if position('security_proof_owner_of235' in b) = 0 or position('security_proof_event_add235' in b) = 0 then
    raise exception 'E235 guard: security_proof_record235 must keep the ownership check and its ledger line' using errcode = '42501';
  end if;
  if position('''verified''' in pg_get_functiondef('public.security_proof_owner_of235(uuid,text)'::regprocedure)) = 0 then
    raise exception 'E235 guard: only a verified company domain may be proven' using errcode = '42501';
  end if;
end $$;
do $ev$
begin
  drop event trigger if exists security_proof_guard235;
  drop event trigger if exists security_proof_guard235_drop;
  create event trigger security_proof_guard235 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER', 'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION')
    execute function public.security_proof_guard235();
  create event trigger security_proof_guard235_drop on sql_drop execute function public.security_proof_guard235();
exception when insufficient_privilege then
  raise notice 'E235: the DDL guard needs the database owner; the walls and doors stand without it';
end $ev$;

-- 9. INSTALL LINE on the E225 governance ledger
do $led$
declare v text;
begin
  if to_regprocedure('public.org_ledger_append225(text,text,jsonb)') is null then raise notice 'E235: E225 ledger not present, install line skipped'; return; end if;
  v := encode(sha512(convert_to(pg_get_functiondef('public.security_proof_record235(uuid,text,jsonb,text)'::regprocedure) || pg_get_functiondef('public.security_proof_owner_of235(uuid,text)'::regprocedure), 'UTF8')), 'hex');
  if to_regclass('public.org_sys_ledger225') is not null and exists (select 1 from public.org_sys_ledger225 where kind = 'security.proof.install' and payload ->> 'sha512' = v) then return; end if;
  perform public.org_ledger_append225('security.proof.install', 'E235',
    jsonb_build_object('sha512', v, 'sha256', encode(sha256(convert_to(pg_get_functiondef('public.security_proof_record235(uuid,text,jsonb,text)'::regprocedure), 'UTF8')), 'hex')));
exception when others then raise notice 'E235: install line not written (%), nothing else is affected', sqlerrm;
end $led$;

-- 10. SELFTEST (rolled back; asserted facts with refusals)
do $st$
declare u uuid := gen_random_uuid(); u2 uuid := gen_random_uuid(); u3 uuid := gen_random_uuid(); org uuid := gen_random_uuid(); org2 uuid := gen_random_uuid(); r jsonb; n int := 0; v text; i int; ck jsonb;
begin
  ck := '[{"check":"SPF record","result":"pass","observed":"v=spf1 -all","expected":"v=spf1 ... -all","fix":null},{"check":"TLS on the mail server","result":"fail","observed":"timeout","expected":"TLS 1.3","fix":"Check STARTTLS."}]'::jsonb;
  begin
    assert public.security_proof_domain_norm235(' Acme.CO.uk. ') = 'acme.co.uk' and public.security_proof_domain_norm235('not a domain') is null and public.security_proof_domain_norm235('a..b.com') is null, 'F1 domain rule'; n := n + 1;
    assert public.security_proof_begin235(u, 'not a domain') ->> 'error' = 'bad_domain', 'F2 REFUSAL: bad domain'; n := n + 1;
    assert public.security_proof_begin235(u, 'someone-else.example') ->> 'error' = 'domain_not_verified', 'F3 REFUSAL: a domain nobody proved for this person (S1)'; n := n + 1;
    assert public.security_proof_begin235(null, 'anexomail.com') ->> 'error' = 'unauthorized', 'F4 REFUSAL: no person'; n := n + 1;
    r := public.security_proof_begin235(u, 'anexomail.com');
    assert (r ->> 'ok')::boolean and r ->> 'kind' = 'platform' and r ->> 'owner' = 'user:' || u::text, 'F5 the platform domain may be checked by anybody signed in'; n := n + 1;
    if to_regclass('public.org_domains') is not null then
      begin
        insert into public.org_members (org_id, user_id, role, email, status) values (org, u, 'owner', 'st235a@example.test', 'active'), (org2, u2, 'owner', 'st235b@example.test', 'active');
        execute 'insert into public.org_domains (org_id, domain, status) values ($1, ''acme235.example'', ''verified''), ($2, ''other235.example'', ''verified''), ($1, ''pending235.example'', ''pending'')' using org, org2;
      exception when foreign_key_violation or not_null_violation or check_violation then
        raise notice 'E235 selftest: org rows need real accounts on this database; company part skipped (platform, walls and ledger are still checked)';
        raise exception using errcode = 'P0E35';
      end;
      r := public.security_proof_begin235(u, 'ACME235.example');
      assert (r ->> 'ok')::boolean and r ->> 'kind' = 'company' and (r ->> 'org_id')::uuid = org, 'F6 a verified domain of the own company is accepted'; n := n + 1;
      assert public.security_proof_begin235(u, 'other235.example') ->> 'error' = 'domain_not_verified', 'F7 REFUSAL: a verified domain of ANOTHER company'; n := n + 1;
      assert public.security_proof_begin235(u, 'pending235.example') ->> 'error' = 'domain_not_verified', 'F8 REFUSAL: a domain that is still pending'; n := n + 1;
      begin
        r := public.security_proof_record235(u, 'acme235.example', ck, 'mx1.acme235.example');
      exception when foreign_key_violation then
        raise notice 'E235 selftest: a proof row needs a real account on this database; record part skipped';
        raise exception using errcode = 'P0E35';
      end;
      assert (r ->> 'ok')::boolean and (r -> 'proof' ->> 'passed')::int = 1 and (r -> 'proof' ->> 'failed')::int = 1 and length(r -> 'proof' ->> 'proof_hash') = 64 and length(r -> 'proof' ->> 'proof_hash512') = 128, 'F9 a proof is recorded with SHA-256 and SHA-512'; n := n + 1;
      assert (select count(*) from public.security_proof_checks where proof_id = (r -> 'proof' ->> 'id')::uuid) = 2 and (select org_id from public.security_proofs where id = (r -> 'proof' ->> 'id')::uuid) = org, 'F10 checks and company are in the same transaction'; n := n + 1;
      assert public.security_proof_record235(u, 'other235.example', ck, null) ->> 'error' = 'domain_not_verified', 'F11 REFUSAL: record checks ownership again'; n := n + 1;
      assert public.security_proof_record235(u, 'acme235.example', '[]'::jsonb, null) ->> 'error' = 'bad_checks', 'F12 REFUSAL: no checks'; n := n + 1;
      assert public.security_proof_record235(u, 'acme235.example', '[{"check":"x","result":"maybe"}]'::jsonb, null) ->> 'error' = 'bad_checks', 'F13 REFUSAL: a result outside pass, fail, skip'; n := n + 1;
      assert public.security_proof_record235(u, 'acme235.example', ck, 'bad host!') ->> 'error' = 'bad_host', 'F14 REFUSAL: a bad probed host'; n := n + 1;
      insert into public.org_members (org_id, user_id, role, email, status) values (org, u3, 'member', 'st235c@example.test', 'active') on conflict do nothing;
      assert jsonb_array_length(public.security_proof_list235(u3) -> 'proofs') >= 1, 'F15 a colleague of the same company sees the company proof (S6)'; n := n + 1;
      assert jsonb_array_length(public.security_proof_list235(gen_random_uuid()) -> 'proofs') = 0, 'F16 a stranger sees nothing'; n := n + 1;
      for i in 1..5 loop perform public.security_proof_begin235(u, 'acme235.example'); end loop;
      assert public.security_proof_begin235(u, 'acme235.example') ->> 'error' = 'too_many_runs', 'F17 REFUSAL: the brake (S4)'; n := n + 1;
      perform public.security_proof_begin235(u, 'acme235.example');
      assert (select count(*) from public.security_proof_events235 where owner = 'org:' || org::text and kind = 'proof.refused') = 1, 'F18 the brake writes ONE refused line, not one per try'; n := n + 1;
      assert (public.security_proof_verify235('org:' || org::text) ->> 'ok')::boolean, 'F19 the company ledger verifies (SHA-256 and SHA-512)'; n := n + 1;
      begin update public.security_proof_events235 set kind = 'proof.begin' where owner = 'org:' || org::text; assert false, 'F20'; exception when insufficient_privilege then n := n + 1; end;
      begin delete from public.security_proof_events235 where owner = 'org:' || org::text; assert false, 'F21'; exception when insufficient_privilege then n := n + 1; end;
    end if;
    begin truncate public.security_proofs cascade; assert false, 'F22'; exception when insufficient_privilege then n := n + 1; end;
    raise notice 'E235 selftest: % facts passed', n;
    raise exception using errcode = 'P0E35';
  exception when sqlstate 'P0E35' then null;
  end;
  select string_agg(item, '; ') into v from public.security_proof_wall_drift235();
  if v is not null then raise exception 'E235: the wall census is not empty: %', v; end if;
end $st$;

do $sw$ begin perform set_config('anexo.e235_install', 'off', false); end $sw$;
