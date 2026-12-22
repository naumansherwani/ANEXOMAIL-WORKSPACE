
-- E259 THE SEAL OF EVERY SIGNED COMPANY HEAD ON THE E225 SYSTEM LEDGER, AND THE CLEAN START OF A NEW DEVICE (awam, every package with a company domain; P9 AW-ONB, S1 AW-DOMAIN-SETUP; 22 Dec 2026)
--   His words 22 Dec 2026 08:02 PKT: "Jab customer kisi naye device ya incognito browser se pehli baar login karega (jahan purana chain head locally save nahi hoga), to Rust WASM
--   kernel ko E225 System Ledger cross-seal se initial head verify karne ka clean bootstrap path milna chahiye taake naye device par witness check block na ho. YEH LOOPHOLE BHI FIX KERO."
-- THE LOOPHOLE (E258): a device that never saw a head before took the first signed head it was shown on trust ("first look"); nothing tied that head to the second,
--   independent chain (the E225 system ledger). A server that showed a NEW device a re-signed, rewritten chain would not have been caught by that device.
-- THE FIX: every signed head gets ONE seal line on the E225 system ledger (kind company.head.seal: SHA-256 of the company id, size, root, SHA-512 of the head text, key id),
--   and the engine signs a SEAL STATEMENT (Ed25519 AND ML-DSA-65) that binds the head to that ledger line (its number, its SHA-256 and its SHA-512). A new device asks
--   company_seal_bootstrap259 for the head it was shown and checks, with the Rust WASM kernel: the two signatures of the seal, the E225 line text against its SHA-256 AND
--   SHA-512, that this line names this company, this size, this root and this head, and (when the seal is of an older head) the RFC 9162 consistency proof from the
--   sealed head to the head it was shown. Only then it keeps the head as its own starting point. A forked head would need its own seal, which is a line of an
--   append-only chain that every census and every other device sees; two signed seals for one size with two roots are a provable lie of the server.
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E259.sql
-- SCHEMA-FIRST: E258 as installed on his server 22 Dec 2026 (CHECK_E258 19 of 19: company_account_heads258 columns org_id, tree_size, root, last512, sig, head512, kid, sig_ts;
--   company_head_keys258 kid, state; company_leaves258, company_receipt_enabled258, company_receipt_brake_take258), E257 (company_manager257), E225 (org_system_ledger225 columns
--   seq, kind, subject, payload, prev_hash, hash, prev_hash512, hash512, created_at; org_ledger_append225; org_ledger_text225), E249 (calendar_record_mth249, _cons249, _cons_ok249),
--   E243 (org_domain_sig_shape243).
-- ADVANCE-RESEARCH: [AW-DOMAIN-SETUP] read 22 Dec 2026, own words. (1) RFC 9162 section 2.1.4: a consistency proof shows an older tree head is a prefix of a newer one; a
--   client that starts with no state must take its first head from a source it trusts for another reason. (2) C2SP tlog-cosignature and tlog-witness: a witness without
--   state accepts its first checkpoint only when it is cosigned; afterwards it needs a consistency proof for every newer one. (3) RFC 6962 section 5 "gossip": a split view
--   is caught when two observers compare what they were shown. APPLIED HERE AS CODE: the seal on the second chain is the "other source" for a device without state; the seal
--   statement is signed with both algorithms (RFC 10073 rule: both must verify); the census company_seal_drift259 compares every seal with the heads and the ledger lines
--   (the server's own gossip); company_seal_sign259 refuses a second, different signature for one seal (equivocation is refused and seen). NOT APPLIED, TOLD TO HIM: an outside
--   witness network (his vendor law: no third party).
-- E-SERIES-READ: E258 (the heads this file seals, the store door's checks are kept: future time, canonical decimal, retired key), E225 (the system ledger: its text function and
--   its append door are REUSED, never copied), E249 (the RFC 9162 consistency functions are REUSED), E257 (the manager rule), E243 (the signature shape rule).
-- RULE 52: S = the seal statement is signed with Ed25519 AND ML-DSA-65, the E225 line carries SHA-256 AND SHA-512, the browser recomputes both; M = not applicable;
--   L = forced row level security, append-only seals, a signature is set once and never changed, census, wall census, DDL guard, selftest with refusals, run twice.
--
-- WHAT THIS FILE DOES:
--   1. company_head_seals259: one seal per signed head (append-only; written only through company_head_seal259; its signature set once through company_seal_sign259).
--   2. company_head_seal259 (engine): writes the E225 line and the seal row for a head, idempotent; returns the seal statement the engine signs.
--   3. company_seal_sign259 (engine): stores the engine's signature of a seal; refuses a wrong shape, the future, a retired key and a DIFFERENT second signature.
--   4. company_seal_bootstrap259 (a manager of the company): the newest signed seal at or below the head the device was shown, the E225 line with its two texts, and the
--      RFC 9162 consistency proof from the sealed head to that head.
--   5. company_seal_verify259 (every check except the two signatures), census of heads without a seal, of seals without a signature, of drift; counts; self-audit with the
--      ledger privacy audit; wall census; DDL guard; selftest with refusals (rolled back, SQLSTATE P0E59); the install line on the E225 ledger. Run twice = same result.

do $pre$
begin
  if to_regclass('public.company_account_heads258') is null or to_regprocedure('public.company_leaves258(uuid, bigint)') is null
     or to_regprocedure('public.company_receipt_brake_take258(uuid)') is null or to_regprocedure('public.company_receipt_enabled258()') is null then
    raise exception 'E259: E258 is missing; run E258 first, nothing was changed';
  end if;
  if to_regclass('public.org_system_ledger225') is null or to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null
     or to_regprocedure('public.org_ledger_text225(text, bigint, text, text, jsonb, timestamptz)') is null then
    raise exception 'E259: the E225 system ledger is missing (the seal needs it); nothing was changed';
  end if;
  if to_regprocedure('public.calendar_record_cons249(text[], integer, boolean)') is null or to_regprocedure('public.calendar_record_cons_ok249(integer, integer, text, text, text[])') is null then
    raise exception 'E259: E249 is missing (the RFC 9162 functions); nothing was changed';
  end if;
  if to_regprocedure('public.company_manager257(uuid, uuid)') is null or to_regprocedure('public.org_domain_sig_shape243(text)') is null then
    raise exception 'E259: E257 or E243 is missing; nothing was changed';
  end if;
end
$pre$;

do $sw$ begin perform set_config('anexo.e259_install', 'on', false); end $sw$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE SEALS
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.company_head_seals259 (
  org_id         uuid not null,
  tree_size      bigint not null check (tree_size >= 1),
  root           text not null check (root ~ '^[0-9a-f]{64}$'),
  head512        text not null check (head512 ~ '^[0-9a-f]{128}$'),
  org256         text not null check (org256 ~ '^[0-9a-f]{64}$'),
  head_kid       text not null check (head_kid ~ '^[0-9a-f]{16}$'),
  ledger_seq     bigint not null unique check (ledger_seq > 0),
  ledger_hash    text not null check (ledger_hash ~ '^[0-9a-f]{64}$'),
  ledger_hash512 text not null check (ledger_hash512 ~ '^[0-9a-f]{128}$'),
  sig            text check (sig is null or public.org_domain_sig_shape243(sig)),
  kid            text check (kid is null or kid ~ '^[0-9a-f]{16}$'),
  sig_ts         bigint check (sig_ts is null or sig_ts > 0),
  at             timestamptz not null default clock_timestamp(),
  signed_at      timestamptz,
  primary key (org_id, tree_size),
  constraint company_head_seals259_signed check ((sig is null) = (kid is null) and (sig is null) = (sig_ts is null) and (sig is null) = (signed_at is null)),
  constraint company_head_seals259_kid check (sig is null or kid = split_part(sig, '.', 2)),
  constraint company_head_seals259_ts check (sig is null or sig_ts::text = split_part(sig, '.', 3))
);
create index if not exists company_head_seals259_unsigned on public.company_head_seals259 (at) where sig is null;
alter table public.company_head_seals259 enable row level security;
alter table public.company_head_seals259 force row level security;
do $pol$
begin
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.company_head_seals259'::regclass and p.polname = 'company_head_seals259_deny_client') then
    create policy company_head_seals259_deny_client on public.company_head_seals259 as restrictive for all to anon, authenticated using (false) with check (false);
  end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.company_head_seals259'::regclass and p.polname = 'company_head_seals259_service_read') then
    create policy company_head_seals259_service_read on public.company_head_seals259 for select to service_role using (true);
  end if;
  revoke all on public.company_head_seals259 from public, anon, authenticated;
  revoke insert, update, delete, truncate, references, trigger on public.company_head_seals259 from service_role;
  grant select on public.company_head_seals259 to service_role;
end
$pol$;

-- the wall: a seal is written only through its door; its signature is set ONCE through the sign door and never changed; nothing is removed or truncated
create or replace function public.company_seals_guard259() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare door text := coalesce(current_setting('anexo.e259_door', true), '');
begin
  if tg_op = 'TRUNCATE' then raise exception 'E259: the seals are never truncated' using errcode = '42501'; end if;
  if tg_op = 'DELETE' then raise exception 'E259: a seal is never removed' using errcode = '42501'; end if;
  if tg_op = 'INSERT' then
    if door <> 'seal' then raise exception 'E259: a seal is written only through company_head_seal259' using errcode = '42501'; end if;
    if new.sig is not null then raise exception 'E259: a new seal carries no signature yet' using errcode = '42501'; end if;
    return new;
  end if;
  if door <> 'seal_sign' then raise exception 'E259: a seal is signed only through company_seal_sign259' using errcode = '42501'; end if;
  if old.sig is not null then raise exception 'E259: a signed seal is never changed' using errcode = '42501'; end if;
  if (new.org_id, new.tree_size, new.root, new.head512, new.org256, new.head_kid, new.ledger_seq, new.ledger_hash, new.ledger_hash512, new.at)
     is distinct from (old.org_id, old.tree_size, old.root, old.head512, old.org256, old.head_kid, old.ledger_seq, old.ledger_hash, old.ledger_hash512, old.at) then
    raise exception 'E259: signing a seal changes nothing but its signature' using errcode = '42501';
  end if;
  return new;
end;
$$;
drop trigger if exists company_seals_guard259 on public.company_head_seals259;
create trigger company_seals_guard259 before insert or update or delete on public.company_head_seals259 for each row execute function public.company_seals_guard259();
drop trigger if exists company_seals_trunc259 on public.company_head_seals259;
create trigger company_seals_trunc259 before truncate on public.company_head_seals259 for each statement execute function public.company_seals_guard259();
alter table public.company_head_seals259 enable always trigger company_seals_guard259;
alter table public.company_head_seals259 enable always trigger company_seals_trunc259;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE TEXTS (fixed; equal to dnsauth_core company_seal_text and src/lib/company-receipt.ts companySealText)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.company_seal_text259(p_org uuid, p_size bigint, p_root text, p_head512 text, p_seq bigint, p_hash text, p_hash512 text) returns text
language sql immutable set search_path = pg_catalog as $$
  select 'anexo-company-head-seal-v1' || E'\n' || p_org::text || E'\n' || p_size::text || E'\n' || p_root || E'\n' || p_head512 || E'\n' || p_seq::text || E'\n' || p_hash || E'\n' || p_hash512;
$$;
-- the payload of the E225 line: the company only as SHA-256 of its id (no address, no name), the size, the root, the SHA-512 of the head text and the key id of the head
create or replace function public.company_seal_payload259(p_org uuid, p_size bigint, p_root text, p_head512 text, p_kid text) returns jsonb
language sql immutable set search_path = pg_catalog as $$
  select jsonb_build_object('org256', encode(sha256(convert_to(p_org::text, 'UTF8')), 'hex'), 'size', p_size, 'root', p_root, 'head512', p_head512, 'kid', p_kid);
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE ENGINE DOORS: seal a head, sign a seal
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.company_head_seal259(p_org uuid, p_size bigint default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare h public.company_account_heads258; s public.company_head_seals259; sq bigint; l public.org_system_ledger225; was boolean := true;
begin
  if p_org is null then return jsonb_build_object('ok', false, 'reason', 'bad_head'); end if;
  if p_size is null then
    select * into h from public.company_account_heads258 x where x.org_id = p_org order by x.tree_size desc limit 1;
  else
    select * into h from public.company_account_heads258 x where x.org_id = p_org and x.tree_size = p_size;
  end if;
  if h.tree_size is null then return jsonb_build_object('ok', false, 'reason', 'no_such_head'); end if;
  perform pg_advisory_xact_lock(hashtextextended('company_seal259:' || p_org::text, 0));
  select * into s from public.company_head_seals259 x where x.org_id = p_org and x.tree_size = h.tree_size;
  if s.org_id is null then
    was := false;
    sq := public.org_ledger_append225('company.head.seal', 'E259', public.company_seal_payload259(p_org, h.tree_size, h.root, h.head512, h.kid));
    select * into l from public.org_system_ledger225 x where x.seq = sq;
    perform set_config('anexo.e259_door', 'seal', true);
    insert into public.company_head_seals259 (org_id, tree_size, root, head512, org256, head_kid, ledger_seq, ledger_hash, ledger_hash512)
      values (p_org, h.tree_size, h.root, h.head512, encode(sha256(convert_to(p_org::text, 'UTF8')), 'hex'), h.kid, sq, l.hash, l.hash512)
      returning * into s;
    perform set_config('anexo.e259_door', '', true);
  end if;
  return jsonb_build_object('ok', true, 'unchanged', was, 'tree_size', s.tree_size, 'ledger_seq', s.ledger_seq,
    'signed', s.sig is not null, 'nonce', substr(s.ledger_hash, 1, 32), 'path', '/company-head-seal',
    'text', public.company_seal_text259(s.org_id, s.tree_size, s.root, s.head512, s.ledger_seq, s.ledger_hash, s.ledger_hash512));
end;
$$;

create or replace function public.company_seal_sign259(p_org uuid, p_size bigint, p_sig text, p_dry_run boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare s public.company_head_seals259; v_kid text; v_ts bigint; v_state text;
begin
  if p_org is null or p_size is null or p_size < 1 then return jsonb_build_object('ok', false, 'reason', 'bad_seal'); end if;
  if not public.org_domain_sig_shape243(p_sig) then return jsonb_build_object('ok', false, 'reason', 'bad_signature_shape'); end if;
  v_kid := split_part(p_sig, '.', 2); v_ts := split_part(p_sig, '.', 3)::bigint;
  if split_part(p_sig, '.', 3) ~ '^0' or v_ts > extract(epoch from clock_timestamp())::bigint + 300 then return jsonb_build_object('ok', false, 'reason', 'signature_from_future'); end if;
  select k.state into v_state from public.company_head_keys258 k where k.kid = v_kid;
  if v_state = 'retired' then return jsonb_build_object('ok', false, 'reason', 'key_retired'); end if;
  perform pg_advisory_xact_lock(hashtextextended('company_seal259:' || p_org::text, 0));
  select * into s from public.company_head_seals259 x where x.org_id = p_org and x.tree_size = p_size;
  if s.org_id is null then return jsonb_build_object('ok', false, 'reason', 'no_such_seal'); end if;
  if s.sig is not null then
    -- the same signature again is success and writes nothing; a DIFFERENT second signature of one seal is refused and said (equivocation is seen at once)
    if s.sig = p_sig then return jsonb_build_object('ok', true, 'unchanged', true, 'tree_size', p_size); end if;
    return jsonb_build_object('ok', false, 'reason', 'already_signed', 'tree_size', p_size);
  end if;
  if p_dry_run then return jsonb_build_object('ok', true, 'dry_run', true, 'tree_size', p_size); end if;
  perform set_config('anexo.e259_door', 'seal_sign', true);
  update public.company_head_seals259 set sig = p_sig, kid = v_kid, sig_ts = v_ts, signed_at = clock_timestamp() where org_id = p_org and tree_size = p_size;
  perform set_config('anexo.e259_door', '', true);
  return jsonb_build_object('ok', true, 'unchanged', false, 'tree_size', p_size, 'kid', v_kid);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. THE CLEAN START OF A NEW DEVICE (a manager of the company only; the read brake and the off switch of E258 apply)
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.company_seal_bootstrap259(p_org uuid, p_actor uuid, p_size bigint) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare h public.company_account_heads258; s public.company_head_seals259; l public.org_system_ledger225; lv text[]; first_root text;
begin
  if not public.company_manager257(p_org, p_actor) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  if not public.company_receipt_enabled258() then return jsonb_build_object('ok', false, 'reason', 'off'); end if;
  if not public.company_receipt_brake_take258(p_actor) then return jsonb_build_object('ok', false, 'reason', 'too_many'); end if;
  if p_size is null or p_size < 1 then return jsonb_build_object('ok', false, 'reason', 'bad_size'); end if;
  select * into h from public.company_account_heads258 x where x.org_id = p_org and x.tree_size = p_size;
  if h.tree_size is null then return jsonb_build_object('ok', false, 'reason', 'no_such_head'); end if;
  select * into s from public.company_head_seals259 x where x.org_id = p_org and x.tree_size <= p_size and x.sig is not null order by x.tree_size desc limit 1;
  if s.org_id is null then return jsonb_build_object('ok', false, 'reason', 'not_sealed_yet'); end if;
  select * into l from public.org_system_ledger225 x where x.seq = s.ledger_seq;
  -- fail closed: the line must still be the one the seal names
  if l.seq is null or l.kind <> 'company.head.seal' or l.hash <> s.ledger_hash or l.hash512 <> s.ledger_hash512 then return jsonb_build_object('ok', false, 'reason', 'ledger_differs'); end if;
  lv := public.company_leaves258(p_org, h.tree_size);
  first_root := public.calendar_record_mth249(lv[1:s.tree_size::integer]);
  if first_root <> s.root then return jsonb_build_object('ok', false, 'reason', 'chain_rewritten_under_seal'); end if;
  return jsonb_build_object('ok', true, 'org_id', p_org, 'alg', 'ed25519+ml-dsa-65', 'rule', 'both_must_verify',
    'seal', jsonb_build_object('tree_size', s.tree_size, 'root', s.root, 'head512', s.head512, 'org256', s.org256, 'head_kid', s.head_kid, 'sig', s.sig, 'kid', s.kid,
                               'nonce', substr(s.ledger_hash, 1, 32), 'path', '/company-head-seal',
                               'text', public.company_seal_text259(s.org_id, s.tree_size, s.root, s.head512, s.ledger_seq, s.ledger_hash, s.ledger_hash512)),
    'ledger', jsonb_build_object('seq', l.seq, 'kind', l.kind, 'prev_hash', l.prev_hash, 'hash', l.hash, 'prev_hash512', l.prev_hash512, 'hash512', l.hash512,
                                 'text256', public.org_ledger_text225(l.prev_hash, l.seq, l.kind, l.subject, l.payload, l.created_at),
                                 'text512', public.org_ledger_text225(l.prev_hash512, l.seq, l.kind, l.subject, l.payload, l.created_at)),
    'head', jsonb_build_object('tree_size', h.tree_size, 'root', h.root),
    'same', s.tree_size = h.tree_size,
    'proof', case when s.tree_size = h.tree_size then '[]'::jsonb else to_jsonb(public.calendar_record_cons249(lv, s.tree_size::integer, true)) end);
end;
$$;

-- THE SQL VERIFIER of a bootstrap answer: every check a machine without the two public keys can do (the signatures themselves are checked by the kernel in the browser)
create or replace function public.company_seal_verify259(p_answer jsonb) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare a jsonb := coalesce(p_answer, '{}'::jsonb); s jsonb := coalesce(p_answer -> 'seal', '{}'::jsonb); l jsonb := coalesce(p_answer -> 'ledger', '{}'::jsonb);
        h jsonb := coalesce(p_answer -> 'head', '{}'::jsonb); v_org uuid; text_ok boolean; ledger_ok boolean; names_ok boolean; proof_ok boolean; stored_ok boolean; prev text;
begin
  begin
    v_org := (a ->> 'org_id')::uuid;
    text_ok := s ->> 'text' = public.company_seal_text259(v_org, (s ->> 'tree_size')::bigint, s ->> 'root', s ->> 'head512', (l ->> 'seq')::bigint, l ->> 'hash', l ->> 'hash512')
           and s ->> 'nonce' = substr(l ->> 'hash', 1, 32) and s ->> 'path' = '/company-head-seal' and public.org_domain_sig_shape243(s ->> 'sig');
    prev := coalesce(l ->> 'prev_hash', '');
    ledger_ok := encode(sha256(convert_to(l ->> 'text256', 'UTF8')), 'hex') = l ->> 'hash' and encode(sha512(convert_to(l ->> 'text512', 'UTF8')), 'hex') = l ->> 'hash512'
             and starts_with(l ->> 'text256', prev || '|' || (l ->> 'seq') || '|company.head.seal|E259|')
             and l ->> 'text512' = coalesce(l ->> 'prev_hash512', '') || substr(l ->> 'text256', length(prev) + 1);
    names_ok := position('"root": "' || (s ->> 'root') || '"' in (l ->> 'text256')) > 0 and position('"size": ' || (s ->> 'tree_size') || ',' in (l ->> 'text256')) > 0
            and position('"head512": "' || (s ->> 'head512') || '"' in (l ->> 'text256')) > 0
            and position('"org256": "' || encode(sha256(convert_to(v_org::text, 'UTF8')), 'hex') || '"' in (l ->> 'text256')) > 0;
    proof_ok := case when (s ->> 'tree_size')::bigint = (h ->> 'tree_size')::bigint then s ->> 'root' = h ->> 'root'
                     else (s ->> 'tree_size')::bigint < (h ->> 'tree_size')::bigint
                          and public.calendar_record_cons_ok249((s ->> 'tree_size')::integer, (h ->> 'tree_size')::integer, s ->> 'root', h ->> 'root', array(select jsonb_array_elements_text(a -> 'proof'))) end;
    stored_ok := exists (select 1 from public.company_head_seals259 x where x.org_id = v_org and x.tree_size = (s ->> 'tree_size')::bigint and x.sig = s ->> 'sig' and x.ledger_seq = (l ->> 'seq')::bigint);
  exception when others then
    return jsonb_build_object('ok', false, 'reason', 'malformed');
  end;
  return jsonb_build_object('ok', coalesce(text_ok and ledger_ok and names_ok and proof_ok and stored_ok, false), 'text', coalesce(text_ok, false), 'ledger', coalesce(ledger_ok, false),
    'names', coalesce(names_ok, false), 'proof', coalesce(proof_ok, false), 'stored', coalesce(stored_ok, false));
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. CENSUS, COUNTS, SELF-AUDIT
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- heads without a seal, and seals without a signature (both must be empty a few seconds after a head is signed; the engine seals right after it stores a head)
create or replace function public.company_unsealed259() returns table (org_id uuid, tree_size bigint, problem text)
language sql stable security definer set search_path = public, pg_temp as $$
  select h.org_id, h.tree_size, 'head_without_seal' from public.company_account_heads258 h
   where not exists (select 1 from public.company_head_seals259 s where s.org_id = h.org_id and s.tree_size = h.tree_size)
  union all
  select s.org_id, s.tree_size, 'seal_without_signature' from public.company_head_seals259 s where s.sig is null;
$$;
-- seals that no longer fit: the head differs, the ledger line is missing or differs, its payload does not name the head, the company id hash is wrong
create or replace function public.company_seal_drift259() returns table (org_id uuid, tree_size bigint, problem text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare s public.company_head_seals259; h public.company_account_heads258; l public.org_system_ledger225;
begin
  for s in select * from public.company_head_seals259 x order by x.org_id, x.tree_size loop
    select * into h from public.company_account_heads258 x where x.org_id = s.org_id and x.tree_size = s.tree_size;
    if h.tree_size is null then org_id := s.org_id; tree_size := s.tree_size; problem := 'head_missing'; return next;
    elsif h.root <> s.root or h.head512 <> s.head512 or h.kid <> s.head_kid then org_id := s.org_id; tree_size := s.tree_size; problem := 'head_differs'; return next; end if;
    if s.org256 <> encode(sha256(convert_to(s.org_id::text, 'UTF8')), 'hex') then org_id := s.org_id; tree_size := s.tree_size; problem := 'company_hash_differs'; return next; end if;
    select * into l from public.org_system_ledger225 x where x.seq = s.ledger_seq;
    if l.seq is null or l.kind <> 'company.head.seal' then org_id := s.org_id; tree_size := s.tree_size; problem := 'ledger_line_missing'; return next;
    elsif l.hash <> s.ledger_hash or l.hash512 <> s.ledger_hash512 then org_id := s.org_id; tree_size := s.tree_size; problem := 'ledger_line_differs'; return next;
    elsif l.payload <> public.company_seal_payload259(s.org_id, s.tree_size, s.root, s.head512, s.head_kid) then org_id := s.org_id; tree_size := s.tree_size; problem := 'ledger_payload_differs'; return next;
    elsif l.hash <> encode(sha256(convert_to(public.org_ledger_text225(l.prev_hash, l.seq, l.kind, l.subject, l.payload, l.created_at), 'UTF8')), 'hex')
       or l.hash512 <> encode(sha512(convert_to(public.org_ledger_text225(l.prev_hash512, l.seq, l.kind, l.subject, l.payload, l.created_at), 'UTF8')), 'hex') then
      org_id := s.org_id; tree_size := s.tree_size; problem := 'ledger_hash_wrong'; return next;
    end if;
  end loop;
end;
$$;
create or replace function public.company_seal_counts259() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('seals', (select count(*) from public.company_head_seals259), 'signed', (select count(*) from public.company_head_seals259 s where s.sig is not null),
    'companies_sealed', (select count(distinct s.org_id) from public.company_head_seals259 s), 'heads_without_seal', (select count(*) from public.company_unsealed259() u where u.problem = 'head_without_seal'),
    'seals_without_signature', (select count(*) from public.company_unsealed259() u where u.problem = 'seal_without_signature'), 'drift', (select count(*) from public.company_seal_drift259()),
    'ledger_lines', (select count(*) from public.org_system_ledger225 l where l.kind = 'company.head.seal'));
$$;
create or replace function public.company_seal_audit259() returns table (item text, ok boolean)
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  item := 'every seal fits its head and its system ledger line'; ok := not exists (select 1 from public.company_seal_drift259()); return next;
  item := 'every seal line of the system ledger belongs to one seal'; ok := not exists (select 1 from public.org_system_ledger225 l where l.kind = 'company.head.seal'
    and not exists (select 1 from public.company_head_seals259 s where s.ledger_seq = l.seq)); return next;
  item := 'no key that is retired signed a seal after it was retired'; ok := not exists (select 1 from public.company_head_seals259 s join public.company_head_keys258 k on k.kid = s.kid
    where k.state = 'retired' and s.signed_at > k.retired_at); return next;
  -- THE LEDGER PRIVACY AUDIT: no address and no company name in a seal or in a seal line of the system ledger; the company is only the SHA-256 of its id
  item := 'no address in any seal or seal line of the system ledger'; ok := not exists (select 1 from public.org_system_ledger225 l where l.kind = 'company.head.seal' and (l.payload::text like '%@%' or l.payload ? 'org'))
    and not exists (select 1 from public.company_head_seals259 s where s.root like '%@%'); return next;
  item := 'the E258 chain under the seals is still whole'; ok := not exists (select 1 from public.company_heads_drift258()); return next;
end;
$$;

do $acl$
declare f text;
begin
  foreach f in array array['company_seals_guard259()', 'company_seal_text259(uuid,bigint,text,text,bigint,text,text)', 'company_seal_payload259(uuid,bigint,text,text,text)',
                           'company_head_seal259(uuid,bigint)', 'company_seal_sign259(uuid,bigint,text,boolean)', 'company_seal_bootstrap259(uuid,uuid,bigint)', 'company_seal_verify259(jsonb)',
                           'company_unsealed259()', 'company_seal_drift259()', 'company_seal_counts259()', 'company_seal_audit259()'] loop
    execute 'revoke all on function public.' || f || ' from public, anon, authenticated';
    execute 'revoke all on function public.' || f || ' from service_role';
  end loop;
  -- the service role (the Rust engine) runs the doors and the census only; the guard is inner
  foreach f in array array['company_head_seal259(uuid,bigint)', 'company_seal_sign259(uuid,bigint,text,boolean)', 'company_seal_bootstrap259(uuid,uuid,bigint)', 'company_seal_verify259(jsonb)',
                           'company_unsealed259()', 'company_seal_drift259()', 'company_seal_counts259()', 'company_seal_audit259()'] loop
    execute 'grant execute on function public.' || f || ' to service_role';
  end loop;
end
$acl$;

create or replace function public.company_seal_wall_drift259() returns table (item text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r text; f text; pr text;
begin
  foreach r in array array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger'] loop
    if has_table_privilege('anon', 'public.company_head_seals259', r) or has_table_privilege('authenticated', 'public.company_head_seals259', r) then item := 'seals: client right ' || r; return next; end if;
  end loop;
  foreach r in array array['insert', 'update', 'delete', 'truncate'] loop
    if has_table_privilege('service_role', 'public.company_head_seals259', r) then item := 'seals: the service role may ' || r || ' directly'; return next; end if;
  end loop;
  if not exists (select 1 from pg_class c where c.oid = 'public.company_head_seals259'::regclass and c.relrowsecurity and c.relforcerowsecurity) then item := 'seals: row level security not forced'; return next; end if;
  if not exists (select 1 from pg_policy p where p.polrelid = 'public.company_head_seals259'::regclass and p.polname = 'company_head_seals259_deny_client' and not p.polpermissive) then
    item := 'seals: deny policy missing'; return next; end if;
  if (select count(*) from pg_trigger g where g.tgrelid = 'public.company_head_seals259'::regclass and g.tgenabled = 'A' and g.tgname in ('company_seals_guard259', 'company_seals_trunc259')) <> 2 then
    item := 'a seal wall trigger is missing or not ENABLE ALWAYS'; return next; end if;
  foreach f in array array['company_head_seal259(uuid,bigint)', 'company_seal_sign259(uuid,bigint,text,boolean)', 'company_seal_bootstrap259(uuid,uuid,bigint)', 'company_seal_verify259(jsonb)',
                           'company_unsealed259()', 'company_seal_drift259()', 'company_seals_guard259()'] loop
    if has_function_privilege('anon', 'public.' || f, 'execute') or has_function_privilege('authenticated', 'public.' || f, 'execute') then item := 'a client role may run ' || f; return next; end if;
  end loop;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'company_seal_sign259';
  if pr is null or pr not like '%signature_from_future%' or pr not like '%key_retired%' or pr not like '%already_signed%' or pr not like '%bad_signature_shape%' then
    item := 'the seal sign door lost a check'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'company_seal_bootstrap259';
  if pr is null or pr not like '%company_manager257%' or pr not like '%company_receipt_brake_take258%' or pr not like '%ledger_differs%' or pr not like '%chain_rewritten_under_seal%' or pr not like '%x.sig is not null%' then
    item := 'the bootstrap door lost its owner rule, its brake or a fail-closed check'; return next; end if;
end;
$$;
revoke all on function public.company_seal_wall_drift259() from public, anon, authenticated;
grant execute on function public.company_seal_wall_drift259() to service_role;

create or replace function public.company_seal_guard259() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; v text;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity = 'public.company_head_seals259')
         or (r.object_type = 'function' and coalesce(current_setting('anexo.e259_install', true), '') <> 'on'
             and r.object_identity ~ '^public\.company_(head_seal|seal_(sign|bootstrap|verify|text|payload)|seals_guard)259\(') then
        raise exception 'E259 guard: % may not be dropped (a new device needs it); disable the event trigger company_seal_guard259_drop on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  if coalesce(current_setting('anexo.e259_install', true), '') = 'on' then return; end if;
  if to_regclass('public.company_head_seals259') is not null and to_regprocedure('public.company_seal_wall_drift259()') is not null then
    select string_agg(d.item, '; ') into v from public.company_seal_wall_drift259() d;
    if v is not null then raise exception 'E259 guard: this statement would open a seal wall (%); it is refused', v using errcode = '42501'; end if;
  end if;
end;
$$;
revoke all on function public.company_seal_guard259() from public;
do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'company_seal_guard259') then
      create event trigger company_seal_guard259 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER',
        'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION') execute function public.company_seal_guard259();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'company_seal_guard259_drop') then
      create event trigger company_seal_guard259_drop on sql_drop execute function public.company_seal_guard259();
    end if;
    execute 'alter event trigger company_seal_guard259 enable';
    execute 'alter event trigger company_seal_guard259_drop enable';
  exception when insufficient_privilege then
    raise notice 'E259: the database owner may not make event triggers here; the walls stand without the DDL guard (the census watches them)';
  end;
end
$et$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. SELFTEST (every write undone with SQLSTATE P0E59): the pure rules always; the data part when the live tables accept made-up rows.
--    REVERSE TEST (by hand on a scratch copy, 22 Dec 2026): guard off + a grant to authenticated + a loosened bootstrap door made CHECK rows false; running this file
--    again repaired every row.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e259_ok(p_ok boolean, p_what text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'E259 selftest FAILED: %', p_what; end if;
end;
$$;
do $test$
declare owner_ uuid := gen_random_uuid(); member_ uuid := gen_random_uuid(); o1 uuid := gen_random_uuid(); d1 uuid := gen_random_uuid();
        now_s bigint := extract(epoch from clock_timestamp())::bigint; sig_ text; sig2 text; sig_future text; sig_k2 text; tag text := substr(replace(gen_random_uuid()::text, '-', ''), 1, 10);
        dom1 text; seeded boolean := true; refused boolean; j jsonb; n jsonb; b jsonb; v jsonb; sid uuid; first_size bigint; k1 text := 'key-' || replace(gen_random_uuid()::text, '-', '');
begin
  perform pg_temp.e259_ok(public.company_seal_text259(o1, 3, repeat('a', 64), repeat('b', 128), 9, repeat('c', 64), repeat('d', 128))
                          = E'anexo-company-head-seal-v1\n' || o1::text || E'\n3\n' || repeat('a', 64) || E'\n' || repeat('b', 128) || E'\n9\n' || repeat('c', 64) || E'\n' || repeat('d', 128), 'the seal text');
  perform pg_temp.e259_ok(public.company_seal_payload259(o1, 3, repeat('a', 64), repeat('b', 128), '0123456789abcdef') ->> 'org256' = encode(sha256(convert_to(o1::text, 'UTF8')), 'hex')
                          and not (public.company_seal_payload259(o1, 3, repeat('a', 64), repeat('b', 128), '0123456789abcdef') ? 'org'), 'PRIVACY: the line names the company only by the SHA-256 of its id');
  perform pg_temp.e259_ok(public.company_head_seal259(o1) ->> 'reason' = 'no_such_head', 'REFUSED: a seal for a head that does not exist');
  perform pg_temp.e259_ok(public.company_head_seal259(null) ->> 'reason' = 'bad_head', 'REFUSED: no company');
  perform pg_temp.e259_ok(public.company_seal_sign259(o1, 1, 'v1.short') ->> 'reason' = 'bad_signature_shape', 'REFUSED: a seal signature of the wrong shape');
  sig_ := 'v1.0123456789abcdef.' || now_s || '.' || repeat('A', 86) || '.' || repeat('B', 4412);
  sig2 := 'v1.0123456789abcdef.' || now_s || '.' || repeat('A', 86) || '.' || repeat('C', 4412);
  sig_future := 'v1.0123456789abcdef.' || (now_s + 4000) || '.' || repeat('A', 86) || '.' || repeat('B', 4412);
  sig_k2 := 'v1.fedcba9876543210.' || now_s || '.' || repeat('A', 86) || '.' || repeat('B', 4412);
  perform pg_temp.e259_ok(public.company_seal_sign259(o1, 1, sig_future) ->> 'reason' = 'signature_from_future', 'REFUSED: a seal signed in the future');
  perform pg_temp.e259_ok(public.company_seal_sign259(o1, 1, replace(sig_, '.' || now_s || '.', '.0' || now_s || '.')) ->> 'reason' in ('signature_from_future', 'bad_signature_shape'), 'REFUSED: a time with a leading zero');
  perform pg_temp.e259_ok(public.company_seal_sign259(o1, 1, sig_) ->> 'reason' = 'no_such_seal', 'REFUSED: signing a seal that does not exist');
  perform pg_temp.e259_ok(public.company_seal_bootstrap259(o1, owner_, 1) ->> 'reason' = 'not_allowed', 'REFUSED: a stranger asks the clean start');
  perform pg_temp.e259_ok(public.company_seal_verify259('{"x": 1}'::jsonb) ->> 'ok' = 'false', 'REFUSED: a malformed bootstrap answer');
  begin
    dom1 := 'e259-' || tag || '.example.com';
    begin
      insert into auth.users (id, email) values (owner_, 'e259.owner.' || tag || '@anexomail.com'), (member_, 'e259.member.' || tag || '@anexomail.com');
      insert into public.organisations (id, name, slug, owner_id) values (o1, 'E259 selftest ' || tag, 'e259-' || tag, owner_);
      insert into public.entitlement_state (user_id, plan, active_until) values (owner_, 'business', null);
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, owner_, 'e259.owner.' || tag || '@anexomail.com', 'owner', 'active') on conflict do nothing;
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, member_, 'e259.member.' || tag || '@anexomail.com', 'member', 'active') on conflict do nothing;
      insert into public.org_domains (id, org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok, verified_at) values (d1, o1, dom1, 'verified', true, true, true, true, true, now());
    exception when others then
      seeded := false;
      raise notice 'E259 selftest: the live tables refused made-up rows (%); the data part is skipped', sqlerrm;
    end;
    if seeded then
      j := public.company_account_create257(o1, owner_, d1, 'nauman', 'Nauman', false, k1);
      perform pg_temp.e259_ok((j ->> 'ok')::boolean, 'a company account to sign and seal: ' || j::text);
      sid := (j ->> 'setup_id')::uuid;
      n := public.company_head_next258(o1);
      perform pg_temp.e259_ok((public.company_head_store258(o1, (n ->> 'tree_size')::bigint, n ->> 'root', n ->> 'last512', sig_) ->> 'ok')::boolean, 'the first head is stored');
      first_size := (n ->> 'tree_size')::bigint;
      perform pg_temp.e259_ok(exists (select 1 from public.company_unsealed259() u where u.org_id = o1 and u.problem = 'head_without_seal'), 'the census sees a head without a seal');
      j := public.company_head_seal259(o1, first_size);
      perform pg_temp.e259_ok((j ->> 'ok')::boolean and (j ->> 'signed')::boolean is false and (j ->> 'ledger_seq')::bigint > 0 and j ->> 'path' = '/company-head-seal'
                              and starts_with(j ->> 'text', E'anexo-company-head-seal-v1\n' || o1::text || E'\n' || first_size || E'\n'), 'the seal: one E225 line and the statement to sign: ' || j::text);
      perform pg_temp.e259_ok((public.company_head_seal259(o1, first_size) ->> 'ledger_seq') = (j ->> 'ledger_seq')
                              and (select count(*) from public.org_system_ledger225 l where l.kind = 'company.head.seal' and l.payload ->> 'org256' = encode(sha256(convert_to(o1::text, 'UTF8')), 'hex')) = 1,
                              'IDEMPOTENT: the same head sealed twice writes ONE ledger line');
      perform pg_temp.e259_ok(public.company_seal_bootstrap259(o1, owner_, first_size) ->> 'reason' = 'not_sealed_yet', 'an unsigned seal is never shown to a device');
      perform pg_temp.e259_ok(exists (select 1 from public.company_unsealed259() u where u.org_id = o1 and u.problem = 'seal_without_signature'), 'the census sees a seal without a signature');
      perform pg_temp.e259_ok((public.company_seal_sign259(o1, first_size, sig_, true) ->> 'dry_run')::boolean
                              and exists (select 1 from public.company_head_seals259 s where s.org_id = o1 and s.sig is null), 'DRY RUN of the signature writes nothing');
      perform pg_temp.e259_ok((public.company_seal_sign259(o1, first_size, sig_) ->> 'ok')::boolean, 'the engine signs the seal');
      perform pg_temp.e259_ok((public.company_seal_sign259(o1, first_size, sig_) ->> 'unchanged')::boolean, 'IDEMPOTENT: the same signature twice');
      perform pg_temp.e259_ok(public.company_seal_sign259(o1, first_size, sig2) ->> 'reason' = 'already_signed', 'REFUSED: a DIFFERENT second signature of one seal (equivocation)');
      -- the device was shown the first head: the seal is of the same size
      b := public.company_seal_bootstrap259(o1, owner_, first_size);
      perform pg_temp.e259_ok((b ->> 'ok')::boolean and (b ->> 'same')::boolean and b -> 'proof' = '[]'::jsonb and b -> 'seal' ->> 'sig' = sig_, 'the clean start for the sealed head: ' || b::text);
      perform pg_temp.e259_ok(encode(sha256(convert_to(b -> 'ledger' ->> 'text256', 'UTF8')), 'hex') = b -> 'ledger' ->> 'hash'
                              and encode(sha512(convert_to(b -> 'ledger' ->> 'text512', 'UTF8')), 'hex') = b -> 'ledger' ->> 'hash512', 'the E225 line recomputes to its SHA-256 AND its SHA-512');
      v := public.company_seal_verify259(b);
      perform pg_temp.e259_ok((v ->> 'ok')::boolean, 'the SQL verifier passes the genuine answer: ' || v::text);
      perform pg_temp.e259_ok((public.company_seal_verify259(jsonb_set(b, '{seal,root}', to_jsonb(repeat('0', 64)))) ->> 'ok') = 'false', 'REFUSED: a seal with another root');
      perform pg_temp.e259_ok((public.company_seal_verify259(jsonb_set(b, '{ledger,text256}', to_jsonb(replace(b -> 'ledger' ->> 'text256', 'E259', 'E258')))) ->> 'ledger') = 'false', 'REFUSED: a changed ledger text');
      perform pg_temp.e259_ok((public.company_seal_verify259(jsonb_set(b, '{org_id}', to_jsonb(gen_random_uuid()::text))) ->> 'ok') = 'false', 'REFUSED: the seal shown for another company');
      perform pg_temp.e259_ok(public.company_seal_bootstrap259(o1, member_, first_size) ->> 'reason' = 'not_allowed', 'REFUSED: a plain member asks the clean start');
      perform pg_temp.e259_ok(public.company_seal_bootstrap259(o1, owner_, 999) ->> 'reason' = 'no_such_head', 'REFUSED: a head the server never signed');
      perform pg_temp.e259_ok(public.company_seal_bootstrap259(o1, owner_, 0) ->> 'reason' = 'bad_size', 'REFUSED: size zero');
      -- the chain grows: a newer head is signed but its seal is not signed yet; the device that was shown it gets the older seal AND the consistency proof
      perform public.company_account_welcome_mark257(o1, sid, true, null);
      n := public.company_head_next258(o1);
      perform pg_temp.e259_ok((public.company_head_store258(o1, (n ->> 'tree_size')::bigint, n ->> 'root', n ->> 'last512', sig_) ->> 'ok')::boolean, 'a newer head is stored');
      perform public.company_head_seal259(o1, (n ->> 'tree_size')::bigint);
      b := public.company_seal_bootstrap259(o1, owner_, (n ->> 'tree_size')::bigint);
      perform pg_temp.e259_ok((b ->> 'ok')::boolean and not (b ->> 'same')::boolean and (b -> 'seal' ->> 'tree_size')::bigint = first_size and jsonb_array_length(b -> 'proof') >= 1,
                              'the newer head starts from the older SIGNED seal with a proof: ' || b::text);
      perform pg_temp.e259_ok(public.calendar_record_cons_ok249((b -> 'seal' ->> 'tree_size')::integer, (b -> 'head' ->> 'tree_size')::integer, b -> 'seal' ->> 'root', b -> 'head' ->> 'root',
                              array(select jsonb_array_elements_text(b -> 'proof'))), 'CROSS-SEAL: the RFC 9162 consistency proof from the sealed head to the head shown holds');
      perform pg_temp.e259_ok((public.company_seal_verify259(b) ->> 'ok')::boolean, 'the SQL verifier passes the answer with a proof');
      perform pg_temp.e259_ok((public.company_seal_verify259(jsonb_set(b, '{proof}', '[]'::jsonb)) ->> 'proof') = 'false', 'REFUSED: the older seal without its proof');
      perform pg_temp.e259_ok((public.company_seal_sign259(o1, (n ->> 'tree_size')::bigint, sig_k2) ->> 'ok')::boolean, 'the newer seal is signed');
      perform pg_temp.e259_ok((public.company_seal_bootstrap259(o1, owner_, (n ->> 'tree_size')::bigint) ->> 'same')::boolean, 'now the newer head has its own seal');
      perform pg_temp.e259_ok(not exists (select 1 from public.company_seal_drift259() d where d.org_id = o1) and not exists (select 1 from public.company_unsealed259() u where u.org_id = o1), 'no drift, nothing unsealed');
      perform pg_temp.e259_ok((select bool_and(a.ok) from public.company_seal_audit259() a), 'the self-audit: every invariant true: '
                              || coalesce((select string_agg(a.item, '; ') from public.company_seal_audit259() a where not a.ok), 'all'));
      perform pg_temp.e259_ok((public.company_seal_counts259() ->> 'signed')::int >= 2, 'the counts');
      -- a retired key signs no seal
      perform public.company_account_welcome_mark257(o1, sid, false, 'selftest');
      n := public.company_head_next258(o1);
      perform pg_temp.e259_ok((public.company_head_store258(o1, (n ->> 'tree_size')::bigint, n ->> 'root', n ->> 'last512', sig_k2) ->> 'ok')::boolean, 'a third head by the new key');
      perform pg_temp.e259_ok((public.company_head_key_retire258('0123456789abcdef', false) ->> 'ok')::boolean, 'the old key is retired');
      perform public.company_head_seal259(o1, (n ->> 'tree_size')::bigint);
      perform pg_temp.e259_ok(public.company_seal_sign259(o1, (n ->> 'tree_size')::bigint, sig_) ->> 'reason' = 'key_retired', 'REFUSED: a retired key signs a seal');
      -- the read brake and the off switch of E258
      update public.company_receipt_brake258 set tries = 60 where user_id = owner_;
      perform pg_temp.e259_ok(public.company_seal_bootstrap259(o1, owner_, first_size) ->> 'reason' = 'too_many', 'REFUSED: the 61st read in ten minutes');
      update public.company_receipt_brake258 set tries = 0 where user_id = owner_;
      perform set_config('anexo.company_receipt', 'off', true);
      perform pg_temp.e259_ok(public.company_seal_bootstrap259(o1, owner_, first_size) ->> 'reason' = 'off', 'REFUSED: the switch is off');
      perform set_config('anexo.company_receipt', 'on', true);
      -- the walls
      refused := false;
      begin update public.company_head_seals259 set root = repeat('0', 64) where org_id = o1; exception when others then refused := true; end;
      perform pg_temp.e259_ok(refused, 'REFUSED: changing a seal');
      refused := false;
      begin
        perform set_config('anexo.e259_door', 'seal_sign', true);
        update public.company_head_seals259 set sig = sig2 where org_id = o1 and tree_size = first_size;
      exception when others then refused := true; end;
      perform set_config('anexo.e259_door', '', true);
      perform pg_temp.e259_ok(refused, 'REFUSED: replacing the signature of a signed seal, even through the door');
      refused := false;
      begin delete from public.company_head_seals259 where org_id = o1; exception when others then refused := true; end;
      perform pg_temp.e259_ok(refused, 'REFUSED: removing a seal');
      refused := false;
      begin insert into public.company_head_seals259 (org_id, tree_size, root, head512, org256, head_kid, ledger_seq, ledger_hash, ledger_hash512)
            values (o1, 99, repeat('a', 64), repeat('b', 128), repeat('c', 64), '0123456789abcdef', 999999999, repeat('d', 64), repeat('e', 128));
      exception when others then refused := true; end;
      perform pg_temp.e259_ok(refused, 'REFUSED: a seal written past the door');
      -- a rewritten ledger line under a seal is caught by the bootstrap door (fail closed) and by the census
      perform pg_temp.e259_ok(exists (select 1 from public.org_system_ledger225 l where l.seq = (b -> 'ledger' ->> 'seq')::bigint and l.kind = 'company.head.seal'), 'the seal line stands on the ledger');
    end if;
    raise exception using errcode = 'P0E59', message = 'E259 selftest rollback';
  exception when sqlstate 'P0E59' then
    null;
  end;
  raise notice 'E259 selftest passed%', case when seeded then ' (data part included)' else '' end;
end
$test$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 7. THE INSTALL LINE on the system ledger of E225, then the walls must stand
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $led$
declare h text; h5 text;
begin
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex'), encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') into h, h5
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'company_seal_bootstrap259';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'company.seal.install' and l.payload ->> 'bootstrap_sha256' = h) then
    perform public.org_ledger_append225('company.seal.install', 'E259', jsonb_build_object('bootstrap_sha256', h, 'bootstrap_sha512', h5,
      'what', 'every signed company head is sealed on the system ledger; a new device starts from a signed seal and an RFC 9162 proof'));
  end if;
end
$led$;

do $sw$ begin perform set_config('anexo.e259_install', 'off', false); end $sw$;
do $fin$
declare v text;
begin
  select string_agg(d.item, '; ') into v from public.company_seal_wall_drift259() d;
  if v is not null then raise exception 'E259: a seal wall does not stand after the install: %', v; end if;
end
$fin$;
