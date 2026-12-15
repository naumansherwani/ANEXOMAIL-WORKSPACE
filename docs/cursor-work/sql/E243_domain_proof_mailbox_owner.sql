
-- E243 THE COMPANY DOMAIN PROOF CHAIN + EVERY MAILBOX HAS ITS OWNER (awam, every Business package; P7-AUTH AW-SIGNIN S5 TWO-ID follow-up; 15 Dec 2026)
--   His words 15 Dec 2026 05:50 PKT: "YEH DOMAIN VERIFICATION MAIN DUNIYA KI SAB SE ADVANCE TECHNOLOGY USE KERO RULE 52 ... WASM KERNEL browser khud cryptographic signatures ...
--   HASH SHA 256 HAMC SHA 512 SAB DOMAIN COMPANIES KE SAATH IS KO CONNECT KERO"; "jo bhi loophole mile hain yeh sab business packages main ... sql dekho kaun sa old wala use ko read
--   kero ke yeh loophole fix kero"; "1. Mailbox banate waqt automatic aap ki user ID ko us ka owner set karna. 2. Account page par error message ko sachcha karna".
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E243.sql
-- SCHEMA-FIRST: the live snapshot of 8 Dec 2026 (docs/cursor-work/live-snapshot/sql/schema-public.sql): public.org_addresses (id, org_id, domain_id, local_part, address, kind
--   mailbox|shared|alias, owner_user_id NULLABLE, alias_target, active, created_at; unique address where active), public.org_domains (id, org_id, domain, status pending|verified|removed,
--   verify_token, dkim_selector, dkim_public, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok, last_checked_at, verified_at), public.org_members (org_id, user_id, status), public.organisations
--   (id, owner_id), public.mail_accounts (org_id, address). The live try of 15 Dec 2026 05:5x (rec739): axonetis.com verified 5/5, s5try@axonetis.com created on the Domains page with
--   owner_user_id NULL, so the Account page could never offer it (E242 sign_in_name_check242 demands owner_user_id = the person).
-- ADVANCE-RESEARCH: [S5-TWO-ID] RFC 9989 (DMARC, May 2026, replaces RFC 7489) and RFC 9990 (DMARC aggregate reporting): the checks this file records are the published DMARC policy and
--   its alignment records; Certificate Transparency style append-only logs (RFC 9162): every domain check of a company becomes a line of an append-only, hash-chained log PER COMPANY
--   with SHA-256 AND SHA-512, its head is signed by the Rust engine with Ed25519 AND ML-DSA-65 (FIPS 204) and the signed answer is checked in the browser by the Rust WASM kernel
--   (answer@1 both signatures, hmac@1 HMAC-SHA256, sha512@1 the HMAC-SHA512 seal over SHA-256 and SHA-512 of the answer bytes). RULE 52: S = the domain proof receipt is signed
--   with both signatures and travels inside a signed mail. answer; M = not applicable; L = forced row level security, append-only per-company chain, refusals as data, census, DDL guard.
-- E-SERIES-READ: E15 (THE OLD SQL THIS FILE FIXES: org_address_create took _owner default NULL and NEVER checked it: a mailbox could be made with no owner (the 15 Dec live gap) or
--   with the user id of somebody who is not in the company at all; org_domain_set_checks wrote the five ticks with no record of what the DNS said; the E15 refusals, the plan cap
--   org_mailbox_cap, the address_taken rule and the mail_accounts row are kept WORD FOR WORD below), E34 (team_invite_accept calls org_address_create(..., 'mailbox', p_user_id, null):
--   it always passes the joining person, so the new owner rule never refuses it), E52 (the alias fair-use trigger on org_addresses: untouched, it still fires), E242 (sign-in names:
--   sign_in_name_member242 is the membership rule used here; the switch-off trigger on org_addresses re-checks a name when an owner changes), E225 (org_ledger_append225: the install
--   line), E235 (security proofs: the same "only a verified domain of the caller's own company" rule), E239 (DBSC receipts: sign_statement of the Rust engine, Ed25519 AND ML-DSA-65),
--   E240 (class walls: an owner from another account class is refused by E240's member wall already).
--
-- WHAT THIS FILE DOES:
--   1. org_domain_events243: ONE append-only ledger, a separate SHA-256 AND SHA-512 chain PER COMPANY (seq 1, 2, 3 ... per org), every line checked by the database when it is written,
--      no address in any line (only SHA-256 / SHA-512 of it), forced row level security, a RESTRICTIVE deny policy for the client roles, ENABLE ALWAYS walls.
--   2. org_domain_proof_record243: the Rust domain check calls it right after it saved the five ticks: the domain must belong to the caller's company, the ticks must equal what was
--      saved, the SHA-256 and SHA-512 of the DNS evidence (what the domain's own nameservers answered) must have the right shape; a brake of 120 checks per company in ten minutes;
--      the answer is the line number and both hashes, which the engine signs (Ed25519 AND ML-DSA-65) and the browser kernel checks.
--   3. org_address_create (same signature as E15): a MAILBOX must have an owner, every owner must be an active member of the company (or its owner), and the owner is written as a
--      ledger line; everything else is the E15 body word for word.
--   4. org_address_owner_set243: gives an existing mailbox its owner (the mailboxes made before this fix): only an active member, never a shared box or an alias, a ledger line.
--   5. org_address_ownerless243: census of active mailboxes with no owner (numbers per company only).
--   6. A DDL guard, a wall census, a selftest with refusals (rolled back, SQLSTATE P0E43) and the install line on the E225 ledger.

do $pre$
declare t text;
begin
  foreach t in array array['organisations', 'org_members', 'org_domains', 'org_addresses', 'mail_accounts'] loop
    if to_regclass('public.' || t) is null then raise exception 'E243: public.% is missing; nothing was changed', t; end if;
  end loop;
  if to_regprocedure('public.sign_in_name_member242(uuid, uuid)') is null then raise exception 'E243: E242 is missing (sign_in_name_member242); run E242 first, nothing was changed'; end if;
  if to_regprocedure('public.org_mailbox_cap(text)') is null or to_regprocedure('public.org_plan_of(uuid)') is null then raise exception 'E243: E15 is missing (org_plan_of, org_mailbox_cap); nothing was changed'; end if;
end
$pre$;

-- the install switch: the guard of this file lets the file repair its own walls
do $sw$ begin perform set_config('anexo.e243_install', 'on', false); end $sw$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. PURE RULES
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- the owner rule of a company address (pure): a mailbox needs an owner, any owner must be a member of the company
create or replace function public.org_address_owner_rule243(p_kind text, p_owner_given boolean, p_owner_member boolean) returns text
language sql immutable set search_path = pg_catalog as $$
  select case
    when coalesce(p_kind, 'mailbox') = 'mailbox' and not coalesce(p_owner_given, false) then 'owner_required'
    when coalesce(p_owner_given, false) and not coalesce(p_owner_member, false) then 'owner_not_member'
    else 'ok' end;
$$;

-- the text of a ledger line (what both hashes are taken over)
create or replace function public.org_domain_event_text243(p_org uuid, p_seq bigint, p_kind text, p_domain uuid, p_address uuid, p_actor uuid, p_detail jsonb,
                                                           p_ev256 text, p_ev512 text, p_at timestamptz) returns text
language sql immutable set search_path = pg_catalog as $$
  select concat_ws(E'\n', 'anexo-domain-event-v1', p_org::text, p_seq::text, p_kind, coalesce(p_domain::text, '-'), coalesce(p_address::text, '-'), coalesce(p_actor::text, '-'),
                   p_detail::text, coalesce(p_ev256, '-'), coalesce(p_ev512, '-'), to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));
$$;

create or replace function public.org_domain_h256_243(p text) returns text language sql immutable set search_path = pg_catalog as $$ select encode(sha256(convert_to(coalesce(p, ''), 'UTF8')), 'hex') $$;
create or replace function public.org_domain_h512_243(p text) returns text language sql immutable set search_path = pg_catalog as $$ select encode(sha512(convert_to(coalesce(p, ''), 'UTF8')), 'hex') $$;

-- RFC 9989 (DMARC, May 2026, replaces RFC 7489) policy reader (pure). Reads ONE published DMARC TXT record into its tags: v must be DMARC1 and come first; p is required
-- (none | quarantine | reject); sp and np (np = the policy for NON-EXISTENT subdomains, new in RFC 9989) fall back to p; t (testing mode, new in RFC 9989: t=y means
-- "do not fully apply") replaces the old pct tag, which RFC 9989 removed (a record that still carries pct is read, pct is reported as obsolete, never applied);
-- psd (y | n | u: public suffix domain, new in RFC 9989); adkim and aspf (r | s, default r); rua counted, never stored (it holds addresses).
-- enforced = the policy actually protects the domain (p is quarantine or reject AND not in testing mode).
create or replace function public.org_dmarc_policy243(p_record text) returns jsonb
language plpgsql immutable set search_path = pg_catalog as $$
declare r text := btrim(coalesce(p_record, '')); parts text[]; kv text; k text; v text; tags jsonb := '{}'::jsonb; i int := 0; first_k text; pol text; sub text; nx text; tst text;
begin
  if r = '' then return jsonb_build_object('ok', false, 'reason', 'no_record'); end if;
  if length(r) > 2048 then return jsonb_build_object('ok', false, 'reason', 'too_long'); end if;
  parts := string_to_array(r, ';');
  foreach kv in array parts loop
    kv := btrim(kv);
    continue when kv = '';
    i := i + 1;
    if position('=' in kv) = 0 then return jsonb_build_object('ok', false, 'reason', 'bad_tag'); end if;
    k := lower(btrim(split_part(kv, '=', 1))); v := btrim(substr(kv, position('=' in kv) + 1));
    if k !~ '^[a-z]{1,10}$' then return jsonb_build_object('ok', false, 'reason', 'bad_tag'); end if;
    if i = 1 then first_k := k; end if;
    if tags ? k then return jsonb_build_object('ok', false, 'reason', 'duplicate_tag'); end if;
    tags := tags || jsonb_build_object(k, v);
  end loop;
  if first_k is distinct from 'v' or tags ->> 'v' is distinct from 'DMARC1' then return jsonb_build_object('ok', false, 'reason', 'not_dmarc1'); end if;
  pol := lower(coalesce(tags ->> 'p', ''));
  if pol not in ('none', 'quarantine', 'reject') then return jsonb_build_object('ok', false, 'reason', 'policy_missing'); end if;
  sub := lower(coalesce(tags ->> 'sp', pol)); nx := lower(coalesce(tags ->> 'np', sub)); tst := lower(coalesce(tags ->> 't', 'n'));
  if sub not in ('none', 'quarantine', 'reject') or nx not in ('none', 'quarantine', 'reject') then return jsonb_build_object('ok', false, 'reason', 'bad_subdomain_policy'); end if;
  if tst not in ('y', 'n') then return jsonb_build_object('ok', false, 'reason', 'bad_testing_flag'); end if;
  if lower(coalesce(tags ->> 'psd', 'u')) not in ('y', 'n', 'u') then return jsonb_build_object('ok', false, 'reason', 'bad_psd'); end if;
  if lower(coalesce(tags ->> 'adkim', 'r')) not in ('r', 's') or lower(coalesce(tags ->> 'aspf', 'r')) not in ('r', 's') then return jsonb_build_object('ok', false, 'reason', 'bad_alignment'); end if;
  return jsonb_build_object('ok', true, 'rfc', '9989', 'p', pol, 'sp', sub, 'np', nx, 'testing', tst = 'y', 'psd', lower(coalesce(tags ->> 'psd', 'u')),
    'adkim', lower(coalesce(tags ->> 'adkim', 'r')), 'aspf', lower(coalesce(tags ->> 'aspf', 'r')),
    'reports', coalesce(array_length(string_to_array(nullif(tags ->> 'rua', ''), ','), 1), 0), 'pct_obsolete', tags ? 'pct',
    'enforced', pol in ('quarantine', 'reject') and tst = 'n');
end;
$$;

-- the RFC 9162 Merkle root over a list of 64-hex leaf hashes (leaf = sha256(0x00 || bytes), node = sha256(0x01 || left || right), split at the largest power of two
-- below n: the exact RFC 9162 tree, not the "odd node moves up" shortcut). Pure; the Rust engine (merkle_core.rs) and the browser can compute the same root.
create or replace function public.org_domain_mth243(p_leaves text[]) returns text
language plpgsql immutable set search_path = pg_catalog as $$
declare n int := coalesce(array_length(p_leaves, 1), 0); k int := 1;
begin
  if n = 0 then return encode(sha256(''::bytea), 'hex'); end if;
  if n = 1 then return encode(sha256(decode('00', 'hex') || decode(p_leaves[1], 'hex')), 'hex'); end if;
  while k * 2 < n loop k := k * 2; end loop;
  return encode(sha256(decode('01', 'hex') || decode(public.org_domain_mth243(p_leaves[1:k]), 'hex') || decode(public.org_domain_mth243(p_leaves[k + 1:n]), 'hex')), 'hex');
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE LEDGER: one chain per company
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.org_domain_events243 (
  org_id    uuid not null,
  seq       bigint not null check (seq >= 1),
  kind      text not null check (kind in ('domain.check', 'mailbox.owner', 'domain.state', 'head.signed', 'refused')),
  domain_id uuid,
  address_id uuid,
  actor     uuid,
  detail    jsonb not null default '{}'::jsonb check (position('@' in detail::text) = 0),
  ev256     text check (ev256 is null or ev256 ~ '^[0-9a-f]{64}$'),
  ev512     text check (ev512 is null or ev512 ~ '^[0-9a-f]{128}$'),
  at        timestamptz not null,
  prev256   text not null check (prev256 ~ '^[0-9a-f]{64}$'),
  h256      text not null check (h256 ~ '^[0-9a-f]{64}$'),
  prev512   text not null check (prev512 ~ '^[0-9a-f]{128}$'),
  h512      text not null check (h512 ~ '^[0-9a-f]{128}$'),
  primary key (org_id, seq),
  constraint org_domain_events243_check_has_evidence check (kind <> 'domain.check' or (ev256 is not null and ev512 is not null and domain_id is not null))
);
create index if not exists org_domain_events243_domain_at on public.org_domain_events243 (domain_id, at desc);
create index if not exists org_domain_events243_kind_at on public.org_domain_events243 (org_id, kind, at desc);

alter table public.org_domain_events243 enable row level security;
alter table public.org_domain_events243 force row level security;
do $pol$
begin
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.org_domain_events243'::regclass and p.polname = 'org_domain_events243_deny_client') then
    create policy org_domain_events243_deny_client on public.org_domain_events243 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.org_domain_events243'::regclass and p.polname = 'org_domain_events243_service_read') then
    create policy org_domain_events243_service_read on public.org_domain_events243 for select to service_role using (true);
  end if;
end
$pol$;
revoke all on public.org_domain_events243 from public, anon, authenticated;
revoke insert, update, delete, truncate, references, trigger on public.org_domain_events243 from service_role;
grant select on public.org_domain_events243 to service_role;

create or replace function public.org_domain_events_guard243() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; t text;
begin
  if tg_op = 'TRUNCATE' then raise exception 'E243: the domain ledger is never truncated' using errcode = '42501'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E243: a domain ledger line is never changed or removed' using errcode = '42501'; end if;
  perform pg_advisory_xact_lock(hashtextextended('domain243:' || new.org_id::text, 0));
  select e.seq, e.h256, e.h512 into l from public.org_domain_events243 e where e.org_id = new.org_id order by e.seq desc limit 1;
  if new.seq is distinct from coalesce(l.seq, 0) + 1 then raise exception 'E243: ledger line out of order for this company' using errcode = '23514'; end if;
  if new.prev256 is distinct from coalesce(l.h256, repeat('0', 64)) or new.prev512 is distinct from coalesce(l.h512, repeat('0', 128)) then
    raise exception 'E243: ledger line does not follow the line before' using errcode = '23514';
  end if;
  t := public.org_domain_event_text243(new.org_id, new.seq, new.kind, new.domain_id, new.address_id, new.actor, new.detail, new.ev256, new.ev512, new.at);
  if new.h256 is distinct from encode(sha256(convert_to(new.prev256 || E'\n' || t, 'UTF8')), 'hex')
     or new.h512 is distinct from encode(sha512(convert_to(new.prev512 || E'\n' || t, 'UTF8')), 'hex') then
    raise exception 'E243: ledger line hash is wrong (SHA-256 or SHA-512)' using errcode = '23514';
  end if;
  return new;
end;
$$;
drop trigger if exists org_domain_events_guard243 on public.org_domain_events243;
create trigger org_domain_events_guard243 before insert or update or delete on public.org_domain_events243 for each row execute function public.org_domain_events_guard243();
drop trigger if exists org_domain_events_trunc243 on public.org_domain_events243;
create trigger org_domain_events_trunc243 before truncate on public.org_domain_events243 for each statement execute function public.org_domain_events_guard243();
alter table public.org_domain_events243 enable always trigger org_domain_events_guard243;
alter table public.org_domain_events243 enable always trigger org_domain_events_trunc243;

-- the one writer (inner; no role may call it from outside)
create or replace function public.org_domain_event_append243(p_org uuid, p_kind text, p_domain uuid, p_address uuid, p_actor uuid, p_detail jsonb, p_ev256 text, p_ev512 text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare l record; v_seq bigint; v_p256 text; v_p512 text; v_h256 text; v_h512 text; v_at timestamptz := clock_timestamp(); t text; d jsonb := coalesce(p_detail, '{}'::jsonb);
begin
  perform pg_advisory_xact_lock(hashtextextended('domain243:' || p_org::text, 0));
  select e.seq, e.h256, e.h512 into l from public.org_domain_events243 e where e.org_id = p_org order by e.seq desc limit 1;
  v_seq := coalesce(l.seq, 0) + 1; v_p256 := coalesce(l.h256, repeat('0', 64)); v_p512 := coalesce(l.h512, repeat('0', 128));
  t := public.org_domain_event_text243(p_org, v_seq, p_kind, p_domain, p_address, p_actor, d, p_ev256, p_ev512, v_at);
  v_h256 := encode(sha256(convert_to(v_p256 || E'\n' || t, 'UTF8')), 'hex'); v_h512 := encode(sha512(convert_to(v_p512 || E'\n' || t, 'UTF8')), 'hex');
  insert into public.org_domain_events243 (org_id, seq, kind, domain_id, address_id, actor, detail, ev256, ev512, at, prev256, h256, prev512, h512)
    values (p_org, v_seq, p_kind, p_domain, p_address, p_actor, d, p_ev256, p_ev512, v_at, v_p256, v_h256, v_p512, v_h512);
  return jsonb_build_object('seq', v_seq, 'h256', v_h256, 'h512', v_h512, 'at', to_char(v_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));
end;
$$;

-- verify ONE company's chain (or every company when null)
create or replace function public.org_domain_events_verify243(p_org uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r record; cur uuid; v_seq bigint; v_h256 text; v_h512 text; t text; n bigint := 0;
begin
  for r in select * from public.org_domain_events243 e where p_org is null or e.org_id = p_org order by e.org_id, e.seq loop
    if cur is distinct from r.org_id then cur := r.org_id; v_seq := 0; v_h256 := repeat('0', 64); v_h512 := repeat('0', 128); end if;
    t := public.org_domain_event_text243(r.org_id, r.seq, r.kind, r.domain_id, r.address_id, r.actor, r.detail, r.ev256, r.ev512, r.at);
    if r.seq <> v_seq + 1 then return jsonb_build_object('ok', false, 'error', 'gap_or_reorder', 'seq', r.seq); end if;
    if r.prev256 <> v_h256 or r.h256 <> encode(sha256(convert_to(r.prev256 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha256_mismatch', 'seq', r.seq); end if;
    if r.prev512 <> v_h512 or r.h512 <> encode(sha512(convert_to(r.prev512 || E'\n' || t, 'UTF8')), 'hex') then return jsonb_build_object('ok', false, 'error', 'sha512_mismatch', 'seq', r.seq); end if;
    v_seq := r.seq; v_h256 := r.h256; v_h512 := r.h512; n := n + 1;
  end loop;
  return jsonb_build_object('ok', true, 'lines', n);
end;
$$;

-- the head of ONE company's chain (for the Rust signer: Ed25519 AND ML-DSA-65)
create or replace function public.org_domain_events_head243(p_org uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select jsonb_build_object('seq', e.seq, 'h256', e.h256, 'h512', e.h512) from public.org_domain_events243 e where e.org_id = p_org order by e.seq desc limit 1),
                  jsonb_build_object('seq', 0, 'h256', repeat('0', 64), 'h512', repeat('0', 128)));
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE DOMAIN PROOF DOOR (service role only; refusals are answers, never errors)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_domain_proof_record243(p_org uuid, p_domain uuid, p_actor uuid, p_txt boolean, p_mx boolean, p_spf boolean, p_dkim boolean, p_dmarc boolean,
                                                            p_source text, p_ev256 text, p_ev512 text, p_dmarc_record text default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare d record; n int; j jsonb; pol jsonb := public.org_dmarc_policy243(p_dmarc_record);
begin
  if p_org is null or p_domain is null then return jsonb_build_object('ok', false, 'error', 'domain_required'); end if;
  if p_ev256 is null or p_ev256 !~ '^[0-9a-f]{64}$' or p_ev512 is null or p_ev512 !~ '^[0-9a-f]{128}$' then return jsonb_build_object('ok', false, 'error', 'bad_evidence'); end if;
  if coalesce(p_source, '') not in ('authoritative', 'resolver') then return jsonb_build_object('ok', false, 'error', 'bad_source'); end if;
  select x.id, x.org_id, x.status, x.txt_ok, x.mx_ok, x.spf_ok, x.dkim_ok, x.dmarc_ok into d from public.org_domains x where x.id = p_domain;
  -- only a domain of the caller's own company (the same rule as E235); a stranger learns nothing
  if d.id is null or d.org_id is distinct from p_org or d.status = 'removed' then return jsonb_build_object('ok', false, 'error', 'domain_not_found'); end if;
  if p_actor is not null and not public.sign_in_name_member242(p_org, p_actor) then return jsonb_build_object('ok', false, 'error', 'not_a_member'); end if;
  -- the proof must say exactly what was saved a moment ago (the engine saves the ticks first, then records the proof)
  if d.txt_ok is distinct from coalesce(p_txt, false) or d.mx_ok is distinct from coalesce(p_mx, false) or d.spf_ok is distinct from coalesce(p_spf, false)
     or d.dkim_ok is distinct from coalesce(p_dkim, false) or d.dmarc_ok is distinct from coalesce(p_dmarc, false) then
    return jsonb_build_object('ok', false, 'error', 'ticks_differ');
  end if;
  -- the brake: 120 checks per company in ten minutes (the page checks every 20 seconds while it waits)
  perform pg_advisory_xact_lock(hashtextextended('domain243:' || p_org::text, 0));
  select count(*) into n from public.org_domain_events243 e where e.org_id = p_org and e.kind = 'domain.check' and e.at > clock_timestamp() - interval '10 minutes';
  if n >= 120 then
    if not exists (select 1 from public.org_domain_events243 e where e.org_id = p_org and e.kind = 'refused' and e.at > clock_timestamp() - interval '10 minutes') then
      perform public.org_domain_event_append243(p_org, 'refused', p_domain, null, p_actor, jsonb_build_object('reason', 'too_many'), null, null);
    end if;
    return jsonb_build_object('ok', false, 'error', 'too_many');
  end if;
  j := public.org_domain_event_append243(p_org, 'domain.check', p_domain, null, p_actor,
         jsonb_build_object('txt', d.txt_ok, 'mx', d.mx_ok, 'spf', d.spf_ok, 'dkim', d.dkim_ok, 'dmarc', d.dmarc_ok, 'verified', d.status = 'verified', 'source', p_source,
                            'dmarc_rfc', '9989', 'dmarc_policy', case when (pol ->> 'ok')::boolean then pol - 'ok' end,
                            'dmarc_enforced', coalesce((pol ->> 'enforced')::boolean, false)), p_ev256, p_ev512);
  return jsonb_build_object('ok', true, 'seq', j -> 'seq', 'h256', j ->> 'h256', 'h512', j ->> 'h512', 'at', j ->> 'at', 'verified', d.status = 'verified',
                            'dmarc', case when (pol ->> 'ok')::boolean then pol - 'ok' end, 'root', public.org_domain_root243(p_org));
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. org_address_create: the E15 body WORD FOR WORD plus the owner rule (a mailbox needs its owner; every owner is a member) and the owner ledger line
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $body$
declare src text;
begin
  select p.prosrc into src from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'org_address_create'
    and pg_get_function_identity_arguments(p.oid) = '_org uuid, _domain_id uuid, _local text, _kind text, _owner uuid, _alias_target text';
  if src is null then raise exception 'E243: public.org_address_create (E15) is missing; nothing was changed'; end if;
  -- the live body must be the E15 body this file knows (or this file's own body on a second run); anything else is left alone and named
  if not (src like '%mailbox_limit%' and src like '%address_taken%' and src like '%domain_not_verified%' and src like '%mail_accounts%') then
    raise exception 'E243: the live org_address_create is not the E15 body this file knows; nothing was changed (send this line to Claude)';
  end if;
end
$body$;

create or replace function public.org_address_create(
  _org uuid, _domain_id uuid, _local text, _kind text default 'mailbox',
  _owner uuid default null, _alias_target text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare l text := lower(trim(coalesce(_local,''))); dom public.org_domains; addr text;
        plan text; cap integer; used integer; row_ public.org_addresses; k text := coalesce(_kind,'mailbox'); own text;
begin
  select * into dom from public.org_domains where id = _domain_id and org_id = _org and status <> 'removed';
  if dom.id is null then return jsonb_build_object('ok', false, 'error', 'domain_not_found'); end if;
  if dom.status <> 'verified' then return jsonb_build_object('ok', false, 'error', 'domain_not_verified'); end if;
  if k not in ('mailbox','shared','alias') then return jsonb_build_object('ok', false, 'error', 'invalid_kind'); end if;
  if l !~ '^[a-z0-9]([a-z0-9._-]{0,62}[a-z0-9])?$' then return jsonb_build_object('ok', false, 'error', 'invalid_local_part'); end if;
  if k = 'alias' and coalesce(trim(_alias_target),'') = '' then return jsonb_build_object('ok', false, 'error', 'alias_target_required'); end if;
  -- E243 (15 Dec 2026): a mailbox belongs to a person, and that person is a member of THIS company (E15 never checked _owner)
  own := public.org_address_owner_rule243(k, _owner is not null, _owner is not null and public.sign_in_name_member242(_org, _owner));
  if own <> 'ok' then return jsonb_build_object('ok', false, 'error', own); end if;
  addr := l || '@' || dom.domain;
  if exists (select 1 from public.org_addresses a where a.address = addr and a.active)
     or exists (select 1 from public.mail_accounts m where lower(m.address) = addr and m.org_id <> _org) then
    return jsonb_build_object('ok', false, 'error', 'address_taken');
  end if;
  if k <> 'alias' then
    plan := public.org_plan_of(_org);
    cap  := public.org_mailbox_cap(plan);
    select count(*) into used from public.org_addresses where org_id = _org and active and kind in ('mailbox','shared');
    if cap is not null and used >= cap then
      return jsonb_build_object('ok', false, 'error', 'mailbox_limit', 'plan', plan, 'limit', cap, 'used', used);
    end if;
  end if;
  insert into public.org_addresses (org_id, domain_id, local_part, address, kind, owner_user_id, alias_target)
  values (_org, _domain_id, l, addr, k, _owner, lower(nullif(trim(_alias_target),''))) returning * into row_;
  if k <> 'alias' then   -- mail_ingest isi se owner org pehchanta hai
    insert into public.mail_accounts (org_id, address) values (_org, addr) on conflict do nothing;
  end if;
  if _owner is not null then
    perform public.org_domain_event_append243(_org, 'mailbox.owner', _domain_id, row_.id, _owner,
      jsonb_build_object('via', 'create', 'kind', k, 'addr256', public.org_domain_h256_243(addr), 'addr512', public.org_domain_h512_243(addr)), null, null);
  end if;
  return jsonb_build_object('ok', true, 'address', to_jsonb(row_));
end $$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. GIVE AN EXISTING MAILBOX ITS OWNER (the mailboxes made before this fix; the Rust door lets only a manager of the company call it)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_address_owner_set243(p_org uuid, p_address uuid, p_owner uuid, p_actor uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare a record;
begin
  if p_org is null or p_address is null or p_owner is null then return jsonb_build_object('ok', false, 'error', 'owner_required'); end if;
  perform pg_advisory_xact_lock(hashtextextended('domain243:' || p_org::text, 0));
  select o.id, o.org_id, o.domain_id, o.kind, o.owner_user_id, o.active, o.address into a from public.org_addresses o where o.id = p_address for update;
  if a.id is null or a.org_id is distinct from p_org or not a.active then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  if a.kind <> 'mailbox' then return jsonb_build_object('ok', false, 'error', 'not_a_mailbox'); end if;
  if p_actor is null or not public.sign_in_name_member242(p_org, p_actor) then return jsonb_build_object('ok', false, 'error', 'not_a_member'); end if;
  if not public.sign_in_name_member242(p_org, p_owner) then return jsonb_build_object('ok', false, 'error', 'owner_not_member'); end if;
  if a.owner_user_id is not distinct from p_owner then return jsonb_build_object('ok', true, 'unchanged', true); end if;
  -- NO TAKEOVER: a mailbox that has an owner who is still in the company is never handed to somebody else through this door (a manager could
  -- otherwise take a colleague's mailbox and make it his own sign-in name); only a mailbox with no owner, or whose owner left, gets a new one
  if a.owner_user_id is not null and public.sign_in_name_member242(p_org, a.owner_user_id) then return jsonb_build_object('ok', false, 'error', 'owner_already_set'); end if;
  perform set_config('anexo.e243_door', 'owner', true);
  update public.org_addresses set owner_user_id = p_owner where id = a.id;
  perform set_config('anexo.e243_door', '', true);
  perform public.org_domain_event_append243(p_org, 'mailbox.owner', a.domain_id, a.id, p_actor,
    jsonb_build_object('via', 'set', 'had_owner', a.owner_user_id is not null, 'owner_is_actor', p_owner = p_actor,
                       'addr256', public.org_domain_h256_243(lower(a.address)), 'addr512', public.org_domain_h512_243(lower(a.address))), null, null);
  return jsonb_build_object('ok', true, 'address_id', a.id, 'owner_user_id', p_owner);
end;
$$;

-- census: active mailboxes with no owner (numbers per company only, no address)
create or replace function public.org_address_ownerless243(p_org uuid default null) returns table (org_id uuid, ownerless bigint)
language sql stable security definer set search_path = public, pg_temp as $$
  select o.org_id, count(*) from public.org_addresses o where o.active and o.kind = 'mailbox' and o.owner_user_id is null and (p_org is null or o.org_id = p_org) group by o.org_id;
$$;

-- the proofs of ONE company domain for the page (newest first, at most 20; no address, no token)
create or replace function public.org_domain_proofs243(p_org uuid, p_domain uuid) returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_agg(jsonb_build_object('seq', x.seq, 'at', x.at, 'detail', x.detail, 'ev256', x.ev256, 'ev512', x.ev512, 'h256', x.h256, 'h512', x.h512) order by x.seq desc), '[]'::jsonb)
    from (select * from public.org_domain_events243 e where e.org_id = p_org and e.domain_id = p_domain and e.kind = 'domain.check' order by e.seq desc limit 20) x;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5b. THE MERKLE ROOT OF ONE COMPANY (RFC 9162 over the SHA-256 of its lines) and SIGNED TREE HEADS: the Rust engine signs "company C, size N, root R, last SHA-512 H"
--     with Ed25519 AND ML-DSA-65 (one statement header v1.kid.ts.ed.pq) and stores it here; the database cannot check a signature (the browser kernel does, answer@1),
--     but it checks everything else: the size is the real size, the root is recomputed, the SHA-512 is the real last SHA-512, heads only grow, the header has the right shape.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_domain_root243(p_org uuid, p_size bigint default null) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select public.org_domain_mth243(coalesce((select array_agg(e.h256 order by e.seq) from public.org_domain_events243 e
                                             where e.org_id = p_org and e.kind <> 'head.signed' and (p_size is null or e.seq <= p_size)), '{}'::text[]));
$$;

-- the shape of a statement header of the engine: v1.<key id 16 hex>.<unix time>.<Ed25519 signature, base64url>.<ML-DSA-65 signature, base64url>; BOTH signatures must be there
create or replace function public.org_domain_sig_shape243(p_sig text) returns boolean
language sql immutable set search_path = pg_catalog as $$
  select coalesce(p_sig ~ '^v1\.[0-9a-f]{16}\.[0-9]{9,12}\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$'
              and length(split_part(p_sig, '.', 4)) between 80 and 100 and length(split_part(p_sig, '.', 5)) between 4000 and 4500, false);
$$;

create table if not exists public.org_domain_heads243 (
  org_id     uuid not null,
  tree_size  bigint not null check (tree_size >= 1),
  root       text not null check (root ~ '^[0-9a-f]{64}$'),
  last512    text not null check (last512 ~ '^[0-9a-f]{128}$'),
  sig        text not null check (public.org_domain_sig_shape243(sig)),
  at         timestamptz not null default clock_timestamp(),
  primary key (org_id, tree_size)
);
alter table public.org_domain_heads243 enable row level security;
alter table public.org_domain_heads243 force row level security;
do $hpol$
begin
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.org_domain_heads243'::regclass and p.polname = 'org_domain_heads243_deny_client') then
    create policy org_domain_heads243_deny_client on public.org_domain_heads243 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.org_domain_heads243'::regclass and p.polname = 'org_domain_heads243_service_read') then
    create policy org_domain_heads243_service_read on public.org_domain_heads243 for select to service_role using (true);
  end if;
end
$hpol$;
revoke all on public.org_domain_heads243 from public, anon, authenticated;
revoke insert, update, delete, truncate, references, trigger on public.org_domain_heads243 from service_role;
grant select on public.org_domain_heads243 to service_role;

create or replace function public.org_domain_heads_guard243() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E243: the signed heads are never truncated' using errcode = '42501'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E243: a signed head is never changed or removed' using errcode = '42501'; end if;
  if coalesce(current_setting('anexo.e243_door', true), '') <> 'head' then raise exception 'E243: a signed head is stored only through org_domain_head_store243' using errcode = '42501'; end if;
  return new;
end;
$$;
drop trigger if exists org_domain_heads_guard243 on public.org_domain_heads243;
create trigger org_domain_heads_guard243 before insert or update or delete on public.org_domain_heads243 for each row execute function public.org_domain_heads_guard243();
drop trigger if exists org_domain_heads_trunc243 on public.org_domain_heads243;
create trigger org_domain_heads_trunc243 before truncate on public.org_domain_heads243 for each statement execute function public.org_domain_heads_guard243();
alter table public.org_domain_heads243 enable always trigger org_domain_heads_guard243;
alter table public.org_domain_heads243 enable always trigger org_domain_heads_trunc243;

-- the text the engine signs for a head (the same text in Rust: dnsauth_glue head_text)
create or replace function public.org_domain_head_text243(p_org uuid, p_size bigint, p_root text, p_last512 text) returns text
language sql immutable set search_path = pg_catalog as $$
  select concat_ws(E'\n', 'anexo-domain-head-v1', p_org::text, p_size::text, p_root, p_last512);
$$;

-- store a head the engine signed (service role only): size, root and SHA-512 must be the real ones; heads only grow; one head line on the chain is NOT written
-- (a head describes the chain, it does not become part of what it describes)
create or replace function public.org_domain_head_store243(p_org uuid, p_size bigint, p_root text, p_last512 text, p_sig text) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare real_size bigint; real512 text; top bigint;
begin
  if p_org is null or p_size is null or p_size < 1 then return jsonb_build_object('ok', false, 'error', 'bad_head'); end if;
  if not public.org_domain_sig_shape243(p_sig) then return jsonb_build_object('ok', false, 'error', 'bad_signature_shape'); end if;
  perform pg_advisory_xact_lock(hashtextextended('domain243:' || p_org::text, 0));
  select count(*) into real_size from public.org_domain_events243 e where e.org_id = p_org and e.kind <> 'head.signed' and e.seq <= p_size;
  select e.h512 into real512 from public.org_domain_events243 e where e.org_id = p_org and e.seq = p_size;
  if real512 is null or real_size <> p_size then
    -- the head size counts lines of the company chain (head lines are never written to it, so size = seq)
    return jsonb_build_object('ok', false, 'error', 'size_not_real');
  end if;
  if p_root is distinct from public.org_domain_root243(p_org, p_size) then return jsonb_build_object('ok', false, 'error', 'root_differs'); end if;
  if p_last512 is distinct from real512 then return jsonb_build_object('ok', false, 'error', 'sha512_differs'); end if;
  select max(h.tree_size) into top from public.org_domain_heads243 h where h.org_id = p_org;
  if top is not null and p_size < top then return jsonb_build_object('ok', false, 'error', 'head_goes_back'); end if;
  if top is not null and p_size = top then return jsonb_build_object('ok', true, 'unchanged', true); end if;
  perform set_config('anexo.e243_door', 'head', true);
  insert into public.org_domain_heads243 (org_id, tree_size, root, last512, sig) values (p_org, p_size, p_root, p_last512, p_sig);
  perform set_config('anexo.e243_door', '', true);
  return jsonb_build_object('ok', true, 'tree_size', p_size, 'root', p_root);
end;
$$;

-- heads that no longer fit the chain (the chain was rebuilt under them): must be EMPTY
create or replace function public.org_domain_heads_drift243() returns table (org_id uuid, tree_size bigint, problem text)
language sql stable security definer set search_path = public, pg_temp as $$
  select h.org_id, h.tree_size, case when public.org_domain_root243(h.org_id, h.tree_size) is distinct from h.root then 'root_differs' else 'sha512_differs' end
    from public.org_domain_heads243 h
   where public.org_domain_root243(h.org_id, h.tree_size) is distinct from h.root
      or h.last512 is distinct from (select e.h512 from public.org_domain_events243 e where e.org_id = h.org_id and e.seq = h.tree_size);
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5c. THE WATCHERS (AFTER the change, never blocking it): a domain that changes state, and a mailbox owner changed by any other path, also become ledger lines
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_domain_watch_state243() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if new.status is distinct from old.status then
    begin
      perform public.org_domain_event_append243(new.org_id, 'domain.state', new.id, null, null,
        jsonb_build_object('from', old.status, 'to', new.status, 'dom256', public.org_domain_h256_243(new.domain), 'dom512', public.org_domain_h512_243(new.domain)), null, null);
    exception when others then
      raise warning 'E243: the domain state line could not be written (%); the change itself stands', sqlstate;
    end;
  end if;
  return null;
end;
$$;
drop trigger if exists org_domain_watch_state243 on public.org_domains;
create trigger org_domain_watch_state243 after update of status on public.org_domains for each row execute function public.org_domain_watch_state243();
alter table public.org_domains enable always trigger org_domain_watch_state243;

create or replace function public.org_address_watch_owner243() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  -- the doors of this file write their own line; any other path that changes an owner still leaves one
  if new.owner_user_id is distinct from old.owner_user_id and coalesce(current_setting('anexo.e243_door', true), '') <> 'owner' then
    begin
      perform public.org_domain_event_append243(new.org_id, 'mailbox.owner', new.domain_id, new.id, null,
        jsonb_build_object('via', 'direct', 'had_owner', old.owner_user_id is not null, 'has_owner', new.owner_user_id is not null,
                           'addr256', public.org_domain_h256_243(lower(new.address)), 'addr512', public.org_domain_h512_243(lower(new.address))), null, null);
    exception when others then
      raise warning 'E243: the owner line could not be written (%); the change itself stands', sqlstate;
    end;
  end if;
  return null;
end;
$$;
drop trigger if exists org_address_watch_owner243 on public.org_addresses;
create trigger org_address_watch_owner243 after update of owner_user_id on public.org_addresses for each row execute function public.org_address_watch_owner243();
alter table public.org_addresses enable always trigger org_address_watch_owner243;

-- mailboxes whose owner is no longer a member of the company (a person left): reported, never changed (numbers per company)
create or replace function public.org_address_owner_drift243(p_org uuid default null) returns table (org_id uuid, owner_gone bigint)
language sql stable security definer set search_path = public, pg_temp as $$
  select o.org_id, count(*) from public.org_addresses o
   where o.active and o.kind = 'mailbox' and o.owner_user_id is not null and (p_org is null or o.org_id = p_org)
     and not public.sign_in_name_member242(o.org_id, o.owner_user_id)
   group by o.org_id;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. RIGHTS: the service role runs the doors, nobody runs the inner writer, the client roles nothing
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $acl$
declare f text;
begin
  foreach f in array array['org_address_owner_rule243(text,boolean,boolean)', 'org_domain_event_text243(uuid,bigint,text,uuid,uuid,uuid,jsonb,text,text,timestamptz)',
                           'org_domain_h256_243(text)', 'org_domain_h512_243(text)', 'org_domain_events_guard243()', 'org_domain_event_append243(uuid,text,uuid,uuid,uuid,jsonb,text,text)',
                           'org_domain_events_verify243(uuid)', 'org_domain_events_head243(uuid)',
                           'org_domain_proof_record243(uuid,uuid,uuid,boolean,boolean,boolean,boolean,boolean,text,text,text,text)',
                           'org_address_create(uuid,uuid,text,text,uuid,text)', 'org_address_owner_set243(uuid,uuid,uuid,uuid)', 'org_address_ownerless243(uuid)', 'org_domain_proofs243(uuid,uuid)',
                           'org_dmarc_policy243(text)', 'org_domain_mth243(text[])', 'org_domain_sig_shape243(text)', 'org_domain_root243(uuid,bigint)', 'org_domain_heads_guard243()', 'org_domain_head_text243(uuid,bigint,text,text)',
                           'org_domain_head_store243(uuid,bigint,text,text,text)', 'org_domain_heads_drift243()', 'org_domain_watch_state243()', 'org_address_watch_owner243()',
                           'org_address_owner_drift243(uuid)'] loop
    execute format('revoke all on function public.%s from public', f);
    execute format('revoke all on function public.%s from anon, authenticated', f);
  end loop;
  foreach f in array array['org_domain_events_verify243(uuid)', 'org_domain_events_head243(uuid)',
                           'org_domain_proof_record243(uuid,uuid,uuid,boolean,boolean,boolean,boolean,boolean,text,text,text,text)',
                           'org_address_create(uuid,uuid,text,text,uuid,text)', 'org_address_owner_set243(uuid,uuid,uuid,uuid)', 'org_address_ownerless243(uuid)', 'org_domain_proofs243(uuid,uuid)',
                           'org_dmarc_policy243(text)', 'org_domain_root243(uuid,bigint)', 'org_domain_head_text243(uuid,bigint,text,text)', 'org_domain_head_store243(uuid,bigint,text,text,text)',
                           'org_domain_heads_drift243()', 'org_address_owner_drift243(uuid)'] loop
    execute format('grant execute on function public.%s to service_role', f);
  end loop;
  execute 'revoke all on function public.org_domain_event_append243(uuid,text,uuid,uuid,uuid,jsonb,text,text) from service_role';
end
$acl$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. THE WALL CENSUS (must be EMPTY) and THE DDL GUARD
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.org_domain_wall_drift243() returns table (item text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r text; pr text;
begin
  foreach r in array array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger'] loop
    if has_table_privilege('anon', 'public.org_domain_events243', r) or has_table_privilege('authenticated', 'public.org_domain_events243', r) then item := 'client right ' || r; return next; end if;
  end loop;
  foreach r in array array['insert', 'update', 'delete', 'truncate'] loop
    if has_table_privilege('service_role', 'public.org_domain_events243', r) then item := 'service role may ' || r || ' the ledger directly'; return next; end if;
  end loop;
  if not exists (select 1 from pg_class c where c.oid = 'public.org_domain_events243'::regclass and c.relrowsecurity and c.relforcerowsecurity) then item := 'row level security not forced'; return next; end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.org_domain_events243'::regclass and p.polname = 'org_domain_events243_deny_client' and not p.polpermissive) then item := 'deny policy missing'; return next; end if;
  if (select count(*) from pg_trigger g where g.tgrelid = 'public.org_domain_events243'::regclass and g.tgenabled = 'A' and g.tgname in ('org_domain_events_guard243', 'org_domain_events_trunc243')) <> 2 then
    item := 'a ledger wall trigger is missing or not ENABLE ALWAYS'; return next;
  end if;
  foreach r in array array['select', 'insert', 'update', 'delete', 'truncate'] loop
    if has_table_privilege('anon', 'public.org_domain_heads243', r) or has_table_privilege('authenticated', 'public.org_domain_heads243', r) then item := 'client right on heads ' || r; return next; end if;
  end loop;
  if not exists (select 1 from pg_class c where c.oid = 'public.org_domain_heads243'::regclass and c.relrowsecurity and c.relforcerowsecurity) then item := 'heads: row level security not forced'; return next; end if;
  if (select count(*) from pg_trigger g where g.tgenabled = 'A' and ((g.tgrelid = 'public.org_domain_heads243'::regclass and g.tgname in ('org_domain_heads_guard243', 'org_domain_heads_trunc243'))
        or (g.tgrelid = 'public.org_domains'::regclass and g.tgname = 'org_domain_watch_state243') or (g.tgrelid = 'public.org_addresses'::regclass and g.tgname = 'org_address_watch_owner243'))) <> 4 then
    item := 'a head wall or a watcher trigger is missing or not ENABLE ALWAYS'; return next;
  end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'org_address_create';
  if pr is null or pr not like '%org_address_owner_rule243%' or pr not like '%sign_in_name_member242%' then item := 'org_address_create lost the owner rule'; return next; end if;
  if has_function_privilege('anon', 'public.org_address_create(uuid,uuid,text,text,uuid,text)', 'execute') or has_function_privilege('authenticated', 'public.org_address_create(uuid,uuid,text,text,uuid,text)', 'execute') then
    item := 'a client role may run org_address_create'; return next;
  end if;
end;
$$;
revoke all on function public.org_domain_wall_drift243() from public;
revoke all on function public.org_domain_wall_drift243() from anon, authenticated;
grant execute on function public.org_domain_wall_drift243() to service_role;

create or replace function public.org_domain_guard243() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; pr record; v text;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity in ('public.org_domain_events243', 'public.org_domain_heads243'))
         or (r.object_type = 'function' and r.object_identity ~ '^public\.(org_domain_(events_guard|event_append|proof_record|events_verify|head_store|heads_guard|root|mth)243|org_address_owner_set243|org_address_create)\(') then
        raise exception 'E243 guard: % may not be dropped (company domain proofs and mailbox owners need it); disable the event trigger org_domain_guard243_drop on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  for r in select objid from pg_event_trigger_ddl_commands() where object_type = 'function' loop
    select p.proname, p.prosrc, n.nspname into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r.objid;
    if pr.nspname = 'public' and pr.proname = 'org_address_create' and (pr.prosrc not like '%org_address_owner_rule243%' or pr.prosrc not like '%sign_in_name_member242%'
       or pr.prosrc not like '%mailbox_limit%' or pr.prosrc not like '%address_taken%' or pr.prosrc not like '%domain_not_verified%') then
      raise exception 'E243 guard: org_address_create must keep the owner rule (a mailbox needs its owner, every owner is a member) and every E15 refusal' using errcode = '42501';
    end if;
    if pr.nspname = 'public' and pr.proname = 'org_domain_events_guard243' and (pr.prosrc not like '%sha512%' or pr.prosrc not like '%sha256%' or pr.prosrc not like '%never changed or removed%') then
      raise exception 'E243 guard: org_domain_events_guard243 must keep the SHA-256 AND SHA-512 check and the append-only rule' using errcode = '42501';
    end if;
    if pr.nspname = 'public' and pr.proname = 'org_address_owner_set243' and (pr.prosrc not like '%owner_already_set%' or pr.prosrc not like '%owner_not_member%') then
      raise exception 'E243 guard: org_address_owner_set243 must keep the member rule and the no-takeover rule' using errcode = '42501';
    end if;
    if pr.nspname = 'public' and pr.proname = 'org_domain_proof_record243' and (pr.prosrc not like '%ticks_differ%' or pr.prosrc not like '%domain_not_found%' or pr.prosrc not like '%too_many%') then
      raise exception 'E243 guard: org_domain_proof_record243 must keep its company rule, the ticks rule and the brake' using errcode = '42501';
    end if;
  end loop;
  if coalesce(current_setting('anexo.e243_install', true), '') = 'on' then return; end if;
  if to_regclass('public.org_domain_events243') is not null and to_regprocedure('public.org_domain_wall_drift243()') is not null then
    select string_agg(d.item, '; ') into v from public.org_domain_wall_drift243() d;
    if v is not null then raise exception 'E243 guard: this statement would open a domain proof wall (%); it is refused', v using errcode = '42501'; end if;
  end if;
end;
$$;
revoke all on function public.org_domain_guard243() from public;
do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'org_domain_guard243') then
      create event trigger org_domain_guard243 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER',
        'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION') execute function public.org_domain_guard243();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'org_domain_guard243_drop') then
      create event trigger org_domain_guard243_drop on sql_drop execute function public.org_domain_guard243();
    end if;
    execute 'alter event trigger org_domain_guard243 enable';
    execute 'alter event trigger org_domain_guard243_drop enable';
  exception when insufficient_privilege then
    raise notice 'E243: the database owner may not make event triggers here; the walls stand without the DDL guard (the census watches them)';
  end;
end
$et$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 8. SELFTEST (every write is undone with SQLSTATE P0E43). The pure rules always; the data part when the live tables accept made-up rows (else a notice).
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e243_ok(p_ok boolean, p_what text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'E243 selftest FAILED: %', p_what; end if;
end;
$$;
do $test$
declare u1 uuid := gen_random_uuid(); u2 uuid := gen_random_uuid(); stranger uuid := gen_random_uuid(); o1 uuid := gen_random_uuid(); o2 uuid := gen_random_uuid();
        d1 uuid := gen_random_uuid(); d2 uuid := gen_random_uuid(); tag text := substr(replace(gen_random_uuid()::text, '-', ''), 1, 10); dom1 text; dom2 text;
        j jsonb; aid uuid; seeded boolean := true; refused boolean; ev text := repeat('a', 64); ev5 text := repeat('b', 128); i int; hd jsonb; rt text; sg text;
begin
  -- the pure rules (always)
  perform pg_temp.e243_ok(public.org_address_owner_rule243('mailbox', false, false) = 'owner_required', 'a mailbox with no owner is refused');
  perform pg_temp.e243_ok(public.org_address_owner_rule243('mailbox', true, false) = 'owner_not_member', 'a mailbox for somebody outside the company is refused');
  perform pg_temp.e243_ok(public.org_address_owner_rule243('mailbox', true, true) = 'ok', 'a mailbox for a member is allowed');
  perform pg_temp.e243_ok(public.org_address_owner_rule243('shared', false, false) = 'ok', 'a shared box may have no owner');
  perform pg_temp.e243_ok(public.org_address_owner_rule243('alias', true, false) = 'owner_not_member', 'an alias with a stranger as owner is refused');
  perform pg_temp.e243_ok(public.org_address_owner_rule243(null, false, false) = 'owner_required', 'a missing kind is a mailbox (the E15 default) and needs its owner');
  perform pg_temp.e243_ok(length(public.org_domain_h512_243('x')) = 128 and length(public.org_domain_h256_243('x')) = 64, 'SHA-512 AND SHA-256 helpers');
  -- RFC 9989 DMARC reader
  j := public.org_dmarc_policy243('v=DMARC1; p=none; rua=mailto:dmarc@anexomail.com');
  perform pg_temp.e243_ok((j ->> 'ok')::boolean and j ->> 'p' = 'none' and j ->> 'np' = 'none' and not (j ->> 'enforced')::boolean and (j ->> 'reports')::int = 1, 'RFC 9989: p=none is read and is NOT enforced: ' || j::text);
  j := public.org_dmarc_policy243('v=DMARC1; p=reject; sp=quarantine; np=reject; adkim=s; psd=n');
  perform pg_temp.e243_ok((j ->> 'enforced')::boolean and j ->> 'sp' = 'quarantine' and j ->> 'np' = 'reject' and j ->> 'adkim' = 's' and j ->> 'psd' = 'n', 'RFC 9989: np (non-existent subdomains) and psd are read');
  j := public.org_dmarc_policy243('v=DMARC1; p=reject; t=y');
  perform pg_temp.e243_ok((j ->> 'testing')::boolean and not (j ->> 'enforced')::boolean, 'RFC 9989: t=y (testing) means not enforced');
  j := public.org_dmarc_policy243('v=DMARC1; p=quarantine; pct=50');
  perform pg_temp.e243_ok((j ->> 'pct_obsolete')::boolean and (j ->> 'enforced')::boolean, 'RFC 9989: the removed pct tag is reported as obsolete and never applied');
  perform pg_temp.e243_ok(public.org_dmarc_policy243('p=reject; v=DMARC1') ->> 'reason' = 'not_dmarc1', 'REFUSED: v=DMARC1 must come first');
  perform pg_temp.e243_ok(public.org_dmarc_policy243('v=DMARC1; p=delete') ->> 'reason' = 'policy_missing', 'REFUSED: an unknown policy');
  perform pg_temp.e243_ok(public.org_dmarc_policy243('v=DMARC1; p=none; p=reject') ->> 'reason' = 'duplicate_tag', 'REFUSED: a tag twice');
  perform pg_temp.e243_ok(public.org_dmarc_policy243('v=DMARC1; p=none; t=maybe') ->> 'reason' = 'bad_testing_flag', 'REFUSED: a bad testing flag');
  perform pg_temp.e243_ok(public.org_dmarc_policy243(null) ->> 'reason' = 'no_record', 'no record is said plainly');
  -- RFC 9162 Merkle tree: the known vectors of the empty tree and one leaf, and the PROPERTY that the split is at the largest power of two
  perform pg_temp.e243_ok(public.org_domain_mth243('{}'::text[]) = 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', 'RFC 9162: the root of an empty tree is SHA-256 of nothing');
  perform pg_temp.e243_ok(public.org_domain_mth243(array[repeat('00', 32)]) = encode(sha256(decode('00' || repeat('00', 32), 'hex')), 'hex'), 'RFC 9162: one leaf');
  perform pg_temp.e243_ok(public.org_domain_mth243(array[repeat('11', 32), repeat('22', 32), repeat('33', 32)])
     = encode(sha256(decode('01', 'hex') || decode(public.org_domain_mth243(array[repeat('11', 32), repeat('22', 32)]), 'hex') || decode(public.org_domain_mth243(array[repeat('33', 32)]), 'hex')), 'hex'),
     'RFC 9162 property: three leaves split 2 + 1');
  perform pg_temp.e243_ok(public.org_domain_mth243(array[repeat('11', 32), repeat('22', 32)]) <> public.org_domain_mth243(array[repeat('22', 32), repeat('11', 32)]), 'the order of the leaves changes the root');

  begin
    dom1 := 'e243a-' || tag || '.test'; dom2 := 'e243b-' || tag || '.test';
    begin
      insert into auth.users (id, email) values (u1, 'u1-' || tag || '@anexomail.com'), (u2, 'u2-' || tag || '@anexomail.com'), (stranger, 'st-' || tag || '@anexomail.com');
      insert into public.organisations (id, name, slug, owner_id) values (o1, 'E243 A', 'e243-a-' || tag, u1), (o2, 'E243 B', 'e243-b-' || tag, stranger);
      if to_regclass('public.entitlement_state') is not null then
        execute 'insert into public.entitlement_state (user_id, plan, active_until) values ($1, ''business'', null), ($2, ''business'', null)' using u1, stranger;
      end if;
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, u1, 'u1-' || tag || '@anexomail.com', 'owner', 'active'), (o1, u2, 'u2-' || tag || '@anexomail.com', 'member', 'active'),
                                                                                   (o2, stranger, 'st-' || tag || '@anexomail.com', 'owner', 'active');
      insert into public.org_domains (id, org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok, verified_at) values
        (d1, o1, dom1, 'verified', true, true, true, true, true, now()), (d2, o2, dom2, 'pending', true, false, false, false, false, null);
    exception when others then
      seeded := false;
      raise notice 'E243 selftest: the live tables refused made-up rows (% %); the data part is skipped, the pure rules passed', sqlstate, sqlerrm;
    end;

    if seeded then
      -- refusals of the fixed org_address_create (the 15 Dec gap and the stranger gap of E15)
      j := public.org_address_create(o1, d1, 'nobody', 'mailbox', null, null);
      perform pg_temp.e243_ok((j ->> 'error') = 'owner_required', 'REFUSED: a mailbox with no owner (the gap of the live try): ' || j::text);
      j := public.org_address_create(o1, d1, 'stray', 'mailbox', stranger, null);
      perform pg_temp.e243_ok((j ->> 'error') = 'owner_not_member', 'REFUSED: a mailbox given to a person of another company');
      j := public.org_address_create(o2, d2, 'early', 'mailbox', stranger, null);
      perform pg_temp.e243_ok((j ->> 'error') = 'domain_not_verified', 'the E15 refusal still stands: an unverified domain makes no address');
      -- the good path: the owner is written and a ledger line carries only the hashes of the address
      j := public.org_address_create(o1, d1, 'Ali', 'mailbox', u1, null);
      perform pg_temp.e243_ok((j ->> 'ok')::boolean and (j -> 'address' ->> 'owner_user_id')::uuid = u1, 'a member''s mailbox is made with its owner: ' || j::text);
      aid := (j -> 'address' ->> 'id')::uuid;
      perform pg_temp.e243_ok(exists (select 1 from public.org_domain_events243 e where e.org_id = o1 and e.kind = 'mailbox.owner' and e.address_id = aid
                                       and e.detail ->> 'addr512' = public.org_domain_h512_243('ali@' || dom1)), 'the owner line carries the SHA-512 of the address');
      perform pg_temp.e243_ok(not exists (select 1 from public.org_domain_events243 e where position('@' in e.detail::text) > 0), 'no address in any ledger line');
      j := public.org_address_create(o1, d1, 'team', 'shared', null, null);
      perform pg_temp.e243_ok((j ->> 'ok')::boolean, 'a shared box without an owner is still allowed');
      -- an ownerless mailbox from before the fix gets its owner through the door
      insert into public.org_addresses (org_id, domain_id, local_part, address, kind, owner_user_id) values (o1, d1, 'old', 'old@' || dom1, 'mailbox', null) returning id into aid;
      perform pg_temp.e243_ok(exists (select 1 from public.org_address_ownerless243(o1) x where x.ownerless = 1), 'the census sees the ownerless mailbox');
      j := public.org_address_owner_set243(o1, aid, stranger, u1);
      perform pg_temp.e243_ok((j ->> 'error') = 'owner_not_member', 'REFUSED: an owner from outside the company');
      j := public.org_address_owner_set243(o1, aid, u2, stranger);
      perform pg_temp.e243_ok((j ->> 'error') = 'not_a_member', 'REFUSED: a stranger may not give a mailbox away');
      j := public.org_address_owner_set243(o2, aid, stranger, stranger);
      perform pg_temp.e243_ok((j ->> 'error') = 'not_found', 'REFUSED: another company never reaches this mailbox');
      j := public.org_address_owner_set243(o1, aid, u2, u1);
      perform pg_temp.e243_ok((j ->> 'ok')::boolean and (select owner_user_id from public.org_addresses where id = aid) = u2, 'the manager gives the old mailbox to its person');
      perform pg_temp.e243_ok(not exists (select 1 from public.org_address_ownerless243(o1)), 'the census is empty again');
      j := public.org_address_owner_set243(o1, aid, u2, u1);
      perform pg_temp.e243_ok((j ->> 'unchanged')::boolean, 'the same owner again changes nothing and writes no line');
      j := public.org_address_owner_set243(o1, aid, u1, u1);
      perform pg_temp.e243_ok((j ->> 'error') = 'owner_already_set', 'REFUSED: NO TAKEOVER, a manager can not take a colleague''s mailbox');
      -- the domain proof door
      j := public.org_domain_proof_record243(o1, d2, u1, true, true, true, true, true, 'authoritative', ev, ev5);
      perform pg_temp.e243_ok((j ->> 'error') = 'domain_not_found', 'REFUSED: a proof for another company''s domain');
      j := public.org_domain_proof_record243(o1, d1, u1, true, true, true, true, false, 'authoritative', ev, ev5);
      perform pg_temp.e243_ok((j ->> 'error') = 'ticks_differ', 'REFUSED: a proof that does not say what was saved');
      j := public.org_domain_proof_record243(o1, d1, u1, true, true, true, true, true, 'authoritative', 'zz', ev5);
      perform pg_temp.e243_ok((j ->> 'error') = 'bad_evidence', 'REFUSED: evidence hashes of the wrong shape');
      j := public.org_domain_proof_record243(o1, d1, u1, true, true, true, true, true, 'public-doh', ev, ev5);
      perform pg_temp.e243_ok((j ->> 'error') = 'bad_source', 'REFUSED: an outside DNS service is never a source');
      j := public.org_domain_proof_record243(o1, d1, stranger, true, true, true, true, true, 'authoritative', ev, ev5);
      perform pg_temp.e243_ok((j ->> 'error') = 'not_a_member', 'REFUSED: a stranger records no proof');
      j := public.org_domain_proof_record243(o1, d1, u1, true, true, true, true, true, 'authoritative', ev, ev5, 'v=DMARC1; p=none; rua=mailto:dmarc@anexomail.com');
      perform pg_temp.e243_ok(j -> 'dmarc' ->> 'p' = 'none' and length(j ->> 'root') = 64 and not exists (select 1 from public.org_domain_events243 e where position('@' in e.detail::text) > 0),
                              'the proof carries the RFC 9989 policy and the Merkle root, and still no address');
      perform pg_temp.e243_ok((j ->> 'ok')::boolean and length(j ->> 'h512') = 128 and length(j ->> 'h256') = 64 and (j ->> 'verified')::boolean, 'a proof line with both hashes: ' || j::text);
      perform pg_temp.e243_ok(jsonb_array_length(public.org_domain_proofs243(o1, d1)) = 1 and jsonb_array_length(public.org_domain_proofs243(o2, d1)) = 0, 'the proofs list: own company only');
      -- the brake
      for i in 1..119 loop perform public.org_domain_proof_record243(o1, d1, u1, true, true, true, true, true, 'resolver', ev, ev5); end loop;
      j := public.org_domain_proof_record243(o1, d1, u1, true, true, true, true, true, 'resolver', ev, ev5);
      perform pg_temp.e243_ok((j ->> 'error') = 'too_many', 'REFUSED: the 121st check in ten minutes');
      perform public.org_domain_proof_record243(o1, d1, u1, true, true, true, true, true, 'resolver', ev, ev5);
      perform pg_temp.e243_ok((select count(*) from public.org_domain_events243 e where e.org_id = o1 and e.kind = 'refused') = 1, 'ONE refused line in ten minutes');
      -- the chain per company
      j := public.org_domain_events_verify243(o1);
      perform pg_temp.e243_ok((j ->> 'ok')::boolean, 'the company chain verifies with SHA-256 AND SHA-512: ' || j::text);
      perform pg_temp.e243_ok((public.org_domain_events_head243(o2) ->> 'seq')::int = 0, 'another company has its own chain (empty)');
      -- the watchers: a domain that changes state and an owner changed by another path leave their own lines
      update public.org_domains set status = 'pending' where id = d1;
      perform pg_temp.e243_ok(exists (select 1 from public.org_domain_events243 e where e.org_id = o1 and e.kind = 'domain.state' and e.detail ->> 'from' = 'verified' and e.detail ->> 'to' = 'pending'), 'a domain state change is a ledger line');
      update public.org_domains set status = 'verified' where id = d1;
      update public.org_addresses set owner_user_id = u1 where id = aid;
      perform pg_temp.e243_ok(exists (select 1 from public.org_domain_events243 e where e.org_id = o1 and e.kind = 'mailbox.owner' and e.address_id = aid and e.detail ->> 'via' = 'direct'), 'an owner changed by another path still leaves a line');
      perform pg_temp.e243_ok((select count(*) from public.org_domain_events243 e where e.org_id = o1 and e.kind = 'mailbox.owner' and e.address_id = aid and e.detail ->> 'via' = 'set') = 1, 'the door wrote exactly ONE line (the watcher added none)');
      delete from public.org_members where org_id = o1 and user_id = u2;
      update public.org_addresses set owner_user_id = u2 where id = aid;
      perform pg_temp.e243_ok(exists (select 1 from public.org_address_owner_drift243(o1) x where x.owner_gone = 1), 'the census sees a mailbox whose owner left the company');
      -- signed tree heads
      hd := public.org_domain_events_head243(o1); rt := public.org_domain_root243(o1);
      sg := 'v1.' || repeat('a', 16) || '.1797300000.' || repeat('A', 86) || '.' || repeat('B', 4412);
      j := public.org_domain_head_store243(o1, (hd ->> 'seq')::bigint, rt, hd ->> 'h512', 'v1.short');
      perform pg_temp.e243_ok((j ->> 'error') = 'bad_signature_shape', 'REFUSED: a head without both signatures in the right shape');
      j := public.org_domain_head_store243(o1, (hd ->> 'seq')::bigint, repeat('0', 64), hd ->> 'h512', sg);
      perform pg_temp.e243_ok((j ->> 'error') = 'root_differs', 'REFUSED: a head whose Merkle root is not the real root');
      j := public.org_domain_head_store243(o1, (hd ->> 'seq')::bigint, rt, repeat('0', 128), sg);
      perform pg_temp.e243_ok((j ->> 'error') = 'sha512_differs', 'REFUSED: a head whose SHA-512 is not the real one');
      j := public.org_domain_head_store243(o1, (hd ->> 'seq')::bigint + 5, rt, hd ->> 'h512', sg);
      perform pg_temp.e243_ok((j ->> 'error') = 'size_not_real', 'REFUSED: a head for lines that do not exist');
      j := public.org_domain_head_store243(o1, (hd ->> 'seq')::bigint, rt, hd ->> 'h512', sg);
      perform pg_temp.e243_ok((j ->> 'ok')::boolean, 'a head with the real size, root and SHA-512 is stored: ' || j::text);
      j := public.org_domain_head_store243(o1, 1, public.org_domain_root243(o1, 1), (select e.h512 from public.org_domain_events243 e where e.org_id = o1 and e.seq = 1), sg);
      perform pg_temp.e243_ok((j ->> 'error') = 'head_goes_back', 'REFUSED: a head never goes back to a smaller size');
      perform pg_temp.e243_ok(not exists (select 1 from public.org_domain_heads_drift243()), 'every stored head still fits its chain');
      refused := false;
      begin insert into public.org_domain_heads243 (org_id, tree_size, root, last512, sig) values (o1, 999, rt, hd ->> 'h512', sg); exception when others then refused := true; end;
      perform pg_temp.e243_ok(refused, 'REFUSED: a head written past the door');
      refused := false;
      begin delete from public.org_domain_heads243 where org_id = o1; exception when others then refused := true; end;
      perform pg_temp.e243_ok(refused, 'REFUSED: a signed head is never removed');
      -- the walls
      refused := false;
      begin update public.org_domain_events243 set detail = '{}' where org_id = o1; exception when others then refused := true; end;
      perform pg_temp.e243_ok(refused, 'REFUSED: a ledger line is never changed');
      refused := false;
      begin delete from public.org_domain_events243 where org_id = o1; exception when others then refused := true; end;
      perform pg_temp.e243_ok(refused, 'REFUSED: a ledger line is never removed');
      refused := false;
      begin
        insert into public.org_domain_events243 (org_id, seq, kind, detail, at, prev256, h256, prev512, h512)
          values (o2, 1, 'refused', '{}', now(), repeat('0', 64), repeat('1', 64), repeat('0', 128), repeat('1', 128));
      exception when others then refused := true; end;
      perform pg_temp.e243_ok(refused, 'REFUSED: a forged line with a wrong hash');
    end if;

    raise exception using errcode = 'P0E43', message = 'E243 selftest rollback';
  exception when sqlstate 'P0E43' then
    null;
  end;
  raise notice 'E243 selftest passed%', case when seeded then ' (data part included)' else '' end;
end
$test$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 9. THE INSTALL LINE on the system ledger of E225 (SHA-256 AND SHA-512 of the fixed org_address_create). Only when E225 is there, and once per body.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $led$
declare h text; h5 text;
begin
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null or to_regclass('public.org_system_ledger225') is null then return; end if;
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex'), encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') into h, h5
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'org_address_create';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'domain.proof.install' and l.payload ->> 'create_sha256' = h) then
    perform public.org_ledger_append225('domain.proof.install', 'E243', jsonb_build_object('create_sha256', h, 'create_sha512', h5,
      'what', 'every company domain check is a line of a per-company SHA-256 AND SHA-512 chain; every mailbox has a member as its owner'));
  end if;
end
$led$;

create or replace function public.org_domain_install_ok243() returns boolean
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare h text; ok boolean;
begin
  if to_regclass('public.org_system_ledger225') is null then return true; end if;
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex') into h from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'org_address_create';
  execute 'select exists (select 1 from public.org_system_ledger225 l where l.kind = ''domain.proof.install'' and l.payload ->> ''create_sha256'' = $1 and length(l.payload ->> ''create_sha512'') = 128)' into ok using h;
  return coalesce(ok, false);
end;
$$;
revoke all on function public.org_domain_install_ok243() from public;
revoke all on function public.org_domain_install_ok243() from anon, authenticated;
grant execute on function public.org_domain_install_ok243() to service_role;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 10. THE END: the install switch goes back, and the file demands that every wall stands
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $sw$ begin perform set_config('anexo.e243_install', 'off', false); end $sw$;
do $fin$
declare v text;
begin
  select string_agg(d.item, '; ') into v from public.org_domain_wall_drift243() d;
  if v is not null then raise exception 'E243: a domain proof wall does not stand after the install: %', v; end if;
end
$fin$;
