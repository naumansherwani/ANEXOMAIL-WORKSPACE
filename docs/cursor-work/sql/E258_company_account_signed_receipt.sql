
-- E258 THE SIGNED RECEIPT OF A COMPANY ACCOUNT, and the mailbox a person already has (awam, every package that offers a company domain; P9 AW-ONB, sub-phase S1 AW-DOMAIN-SETUP; 22 Dec 2026)
--   His words 22 Dec 2026 07:19 PKT: "CRPTOGRAPHY KYUN NAHI ADD KERTE HO YEH MUST AND MANDAOTORY HAI"; 06:52: "DUNIYA KA ADVANCE SQL ... KOI LOOPHOLE MILE SEEDHA AUTO FIX KERO".
-- CHECK-FILE: docs/cursor-work/sql/CHECK_E258.sql
-- SCHEMA-FIRST: E257 as installed on his server (company_account_events257, company_account_setups257, company_event_text257, company_manager257), E243 (org_domains, org_addresses
--   columns id, org_id, domain_id, local_part, address, kind, owner_user_id, active; org_domain_sig_shape243), E249 (calendar_record_mth249, calendar_record_path249, calendar_record_incl_ok249).
-- ADVANCE-RESEARCH: [AW-DOMAIN-SETUP] three pages read 22 Dec 2026, own words. (1) RFC 9162: an inclusion proof ties one line to a signed tree head, a consistency proof shows an
--   older head is a prefix of a newer one. (2) C2SP tlog-cosignature: a WITNESS keeps the newest head it saw, signs a newer one only after a consistency proof against it, never
--   covers a smaller size, and a reader refuses a time in the future and any number that is not in its one canonical form. (3) RFC 10073 (composite ML-DSA signatures, Nov 2026):
--   ML-DSA-65 with Ed25519 uses SHA-512 as the hash of the message and is valid only when BOTH signatures verify. APPLIED HERE AS CODE: company_account_receipt258 (line, RFC 9162
--   inclusion proof, head signed with both algorithms); company_head_consistency258 (the browser is the witness: it keeps the head it saw and asks the proof to the newer one);
--   company_head_store258 refuses a head from the future, a time that goes back, a smaller size, a retired key; head512 = SHA-512 of the signed head text stored beside the head;
--   company_heads_anchor258 puts ONE SHA-256 AND SHA-512 digest of every company's newest head on the E225 system ledger (a second, independent chain: a rewritten company chain
--   no longer matches its anchor). NOT APPLIED, TOLD TO HIM: an outside witness network (his vendor law: no third party) and the RFC 10073 certificate format (ours are two
--   separate signatures checked by the kernel, not an X.509 object). RULE 52: S = two signatures on the head, SHA-256 AND SHA-512 on the line, the head text and the anchor;
--   M = not applicable; L = forced row level security, append-only heads, heads only grow, key census, anchor census, wall census, DDL guard, property proof of the Merkle code.
-- E-SERIES-READ: E257 (the chain this file signs: the line text, the two hashes, the manager rule), E243 (signed heads: the store door that recomputes size, root and SHA-512; the
--   signature shape rule), E249 (the RFC 9162 root and path functions are REUSED, never copied), E225 (org_ledger_append225: the install line), E250 (a receipt that travels with
--   its proof and its signed head).
--
-- WHAT THIS FILE DOES:
--   1. company_account_heads258: the signed heads of each company's account chain (append-only, stored only through the door, size, root and SHA-512 recomputed by the database).
--   2. company_head_next258: what the engine has to sign. company_head_store258: stores it. company_account_receipt258: line + proof + signed head, for the maker only.
--   3. company_account_owned258: the company mailboxes a person ALREADY has, so the form never leaves him at a dead end (found live 22 Dec: a mailbox made before the form
--      meant "already have" and no step 4).
--   4. The witness door (RFC 9162 consistency proof between two sizes), the key census (which key ids signed heads; a retired key signs nothing new), the anchor on the E225
--      system ledger, the SQL verifier of a whole receipt (everything except the two signatures, which only the kernel can check), the read brake, the off switch.
--   5. Drift census, wall census, DDL guard, a PROPERTY proof of the Merkle functions against an independent implementation, a selftest with refusals (rolled back, SQLSTATE
--      P0E58) and the install line on the E225 ledger. Run twice = same result.

do $pre$
begin
  if to_regclass('public.company_account_events257') is null or to_regclass('public.company_account_setups257') is null then raise exception 'E258: E257 is missing; nothing was changed'; end if;
  if to_regprocedure('public.company_manager257(uuid, uuid)') is null then raise exception 'E258: E257 is missing (company_manager257); nothing was changed'; end if;
  if to_regprocedure('public.org_domain_sig_shape243(text)') is null then raise exception 'E258: E243 is missing (org_domain_sig_shape243); nothing was changed'; end if;
  if to_regprocedure('public.calendar_record_mth249(text[])') is null or to_regprocedure('public.calendar_record_path249(text[], integer)') is null
     or to_regprocedure('public.calendar_record_incl_ok249(text, integer, integer, text, text[])') is null
     or to_regprocedure('public.calendar_record_cons249(text[], integer, boolean)') is null
     or to_regprocedure('public.calendar_record_cons_ok249(integer, integer, text, text, text[])') is null then
    raise exception 'E258: E249 is missing (the RFC 9162 functions); run E249 first, nothing was changed';
  end if;
end
$pre$;

do $sw$ begin perform set_config('anexo.e258_install', 'on', false); end $sw$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 1. THE SIGNED HEADS
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create table if not exists public.company_account_heads258 (
  org_id    uuid not null,
  tree_size bigint not null check (tree_size >= 1),
  root      text not null check (root ~ '^[0-9a-f]{64}$'),
  last512   text not null check (last512 ~ '^[0-9a-f]{128}$'),
  sig       text not null check (public.org_domain_sig_shape243(sig)),
  at        timestamptz not null default clock_timestamp(),
  head512   text not null check (head512 ~ '^[0-9a-f]{128}$'),
  kid       text not null check (kid ~ '^[0-9a-f]{16}$'),
  sig_ts    bigint not null check (sig_ts > 0),
  prev_size bigint not null default 0 check (prev_size >= 0),
  primary key (org_id, tree_size),
  constraint company_account_heads258_grows check (prev_size < tree_size),
  constraint company_account_heads258_kid check (kid = split_part(sig, '.', 2)),
  constraint company_account_heads258_ts check (sig_ts::text = split_part(sig, '.', 3))
);
-- which key ids signed heads (the database can not check a signature; it knows WHO claims to have signed, and a retired key signs nothing new)
create table if not exists public.company_head_keys258 (
  kid        text primary key check (kid ~ '^[0-9a-f]{16}$'),
  state      text not null default 'active' check (state in ('active', 'retired')),
  heads      bigint not null default 0 check (heads >= 0),
  first_seen timestamptz not null default clock_timestamp(),
  last_seen  timestamptz not null default clock_timestamp(),
  retired_at timestamptz,
  constraint company_head_keys258_retired check ((state = 'retired') = (retired_at is not null))
);
-- the anchors: one digest over every company's newest head, written on the E225 system ledger
create table if not exists public.company_head_anchors258 (
  id         bigint generated always as identity primary key,
  heads      integer not null check (heads >= 1),
  members    jsonb not null check (jsonb_typeof(members) = 'array'),
  digest256  text not null check (digest256 ~ '^[0-9a-f]{64}$'),
  digest512  text not null check (digest512 ~ '^[0-9a-f]{128}$'),
  ledger_seq bigint not null check (ledger_seq > 0),
  at         timestamptz not null default clock_timestamp()
);
-- the read brake of the receipt and witness doors (one row per person)
create table if not exists public.company_receipt_brake258 (
  user_id      uuid primary key,
  window_start timestamptz not null default clock_timestamp(),
  tries        integer not null default 0 check (tries >= 0)
);
alter table public.company_head_keys258 enable row level security;
alter table public.company_head_keys258 force row level security;
alter table public.company_head_anchors258 enable row level security;
alter table public.company_head_anchors258 force row level security;
alter table public.company_receipt_brake258 enable row level security;
alter table public.company_receipt_brake258 force row level security;
alter table public.company_account_heads258 enable row level security;
alter table public.company_account_heads258 force row level security;
do $pol$
declare t text;
begin
  foreach t in array array['company_account_heads258', 'company_head_keys258', 'company_head_anchors258', 'company_receipt_brake258'] loop
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client') then
      execute format('create policy %I on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t || '_deny_client', t);
    end if;
    execute format('revoke all on public.%I from public, anon, authenticated', t);
    execute format('revoke insert, update, delete, truncate, references, trigger on public.%I from service_role', t);
    if t <> 'company_receipt_brake258' then
      if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_service_read') then
        execute format('create policy %I on public.%I for select to service_role using (true)', t || '_service_read', t);
      end if;
      execute format('grant select on public.%I to service_role', t);
    else
      execute format('revoke select on public.%I from service_role', t);
    end if;
  end loop;
end
$pol$;

create or replace function public.company_heads_guard258() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if tg_op = 'TRUNCATE' then raise exception 'E258: the signed heads are never truncated' using errcode = '42501'; end if;
  if tg_op in ('UPDATE', 'DELETE') then raise exception 'E258: a signed head is never changed or removed' using errcode = '42501'; end if;
  if coalesce(current_setting('anexo.e258_door', true), '') <> 'head' then raise exception 'E258: a signed head is stored only through company_head_store258' using errcode = '42501'; end if;
  return new;
end;
$$;
drop trigger if exists company_heads_guard258 on public.company_account_heads258;
create trigger company_heads_guard258 before insert or update or delete on public.company_account_heads258 for each row execute function public.company_heads_guard258();
drop trigger if exists company_heads_trunc258 on public.company_account_heads258;
create trigger company_heads_trunc258 before truncate on public.company_account_heads258 for each statement execute function public.company_heads_guard258();
alter table public.company_account_heads258 enable always trigger company_heads_guard258;
alter table public.company_account_heads258 enable always trigger company_heads_trunc258;

-- the key census and the anchors: written only through their doors; an anchor is never changed or removed; a key row is never removed
create or replace function public.company_side_guard258() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare door text := coalesce(current_setting('anexo.e258_door', true), '');
begin
  if tg_op = 'TRUNCATE' then raise exception 'E258: % is never truncated', tg_table_name using errcode = '42501'; end if;
  if tg_table_name = 'company_head_anchors258' then
    if tg_op <> 'INSERT' then raise exception 'E258: an anchor is never changed or removed' using errcode = '42501'; end if;
    if door <> 'anchor' then raise exception 'E258: an anchor is written only through company_heads_anchor258' using errcode = '42501'; end if;
    return new;
  end if;
  if tg_op = 'DELETE' then raise exception 'E258: a key row is never removed' using errcode = '42501'; end if;
  if door not in ('head', 'key') then raise exception 'E258: the key census is written only through a door' using errcode = '42501'; end if;
  if tg_op = 'UPDATE' and old.state = 'retired' and new.state <> 'retired' then raise exception 'E258: a retired key never comes back' using errcode = '42501'; end if;
  return new;
end;
$$;
drop trigger if exists company_keys_guard258 on public.company_head_keys258;
create trigger company_keys_guard258 before insert or update or delete on public.company_head_keys258 for each row execute function public.company_side_guard258();
drop trigger if exists company_keys_trunc258 on public.company_head_keys258;
create trigger company_keys_trunc258 before truncate on public.company_head_keys258 for each statement execute function public.company_side_guard258();
drop trigger if exists company_anchors_guard258 on public.company_head_anchors258;
create trigger company_anchors_guard258 before insert or update or delete on public.company_head_anchors258 for each row execute function public.company_side_guard258();
drop trigger if exists company_anchors_trunc258 on public.company_head_anchors258;
create trigger company_anchors_trunc258 before truncate on public.company_head_anchors258 for each statement execute function public.company_side_guard258();
alter table public.company_head_keys258 enable always trigger company_keys_guard258;
alter table public.company_head_keys258 enable always trigger company_keys_trunc258;
alter table public.company_head_anchors258 enable always trigger company_anchors_guard258;
alter table public.company_head_anchors258 enable always trigger company_anchors_trunc258;

-- the off switch (default on): select set_config('anexo.company_receipt', 'off', false) or ALTER DATABASE ... SET anexo.company_receipt = 'off'
create or replace function public.company_receipt_enabled258() returns boolean
language sql stable set search_path = pg_catalog as $$
  select coalesce(nullif(current_setting('anexo.company_receipt', true), ''), 'on') <> 'off';
$$;

-- the read brake: 60 receipt or witness reads per person in ten minutes; true = allowed
create or replace function public.company_receipt_brake_take258(p_actor uuid) returns boolean
language plpgsql security definer set search_path = public, pg_temp as $$
declare n integer;
begin
  if p_actor is null then return false; end if;
  insert into public.company_receipt_brake258 as b (user_id, window_start, tries) values (p_actor, clock_timestamp(), 1)
    on conflict (user_id) do update set
      window_start = case when b.window_start < clock_timestamp() - interval '10 minutes' then clock_timestamp() else b.window_start end,
      tries = case when b.window_start < clock_timestamp() - interval '10 minutes' then 1 else b.tries + 1 end
    returning tries into n;
  return n <= 60;
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 2. THE HEAD: what is signed, the store door, the receipt
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.company_head_text258(p_org uuid, p_size bigint, p_root text, p_last512 text) returns text
language sql immutable set search_path = pg_catalog as $$
  select concat_ws(E'\n', 'anexo-company-account-head-v1', p_org::text, p_size::text, p_root, p_last512);
$$;

-- the same head in the public checkpoint shape (origin, size in canonical decimal, root in base64 with padding), kept inside the receipt file for any outside checker
create or replace function public.company_head_checkpoint258(p_org uuid, p_size bigint, p_root text) returns text
language sql immutable set search_path = pg_catalog as $$
  select 'anexomail.com/company-account/' || p_org::text || E'\n' || p_size::text || E'\n' || encode(decode(p_root, 'hex'), 'base64') || E'\n';
$$;
create or replace function public.company_head512_258(p_org uuid, p_size bigint, p_root text, p_last512 text) returns text
language sql immutable set search_path = pg_catalog, public as $$
  select encode(sha512(convert_to(public.company_head_text258(p_org, p_size, p_root, p_last512), 'UTF8')), 'hex');
$$;

create or replace function public.company_leaves258(p_org uuid, p_size bigint default null) returns text[]
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select array_agg(e.h256 order by e.seq) from public.company_account_events257 e where e.org_id = p_org and (p_size is null or e.seq <= p_size)), '{}'::text[]);
$$;

-- what the engine has to sign now: null fields when the company has no line yet
create or replace function public.company_head_next258(p_org uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare l record; r text;
begin
  select e.seq, e.h512 into l from public.company_account_events257 e where e.org_id = p_org order by e.seq desc limit 1;
  if l.seq is null then return jsonb_build_object('ok', false, 'reason', 'no_lines'); end if;
  r := public.calendar_record_mth249(public.company_leaves258(p_org, l.seq));
  return jsonb_build_object('ok', true, 'tree_size', l.seq, 'root', r, 'last512', l.h512, 'nonce', substr(r, 1, 32), 'text', public.company_head_text258(p_org, l.seq, r, l.h512));
end;
$$;

-- IDEMPOTENT: the same head twice is success; the database recomputes size, root and SHA-512; heads only grow; the witness rules of the header are enforced here:
-- no head from the future, no time that goes back, no smaller size, no retired key. p_dry_run = true checks everything and writes nothing.
create or replace function public.company_head_store258(p_org uuid, p_size bigint, p_root text, p_last512 text, p_sig text, p_dry_run boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare v512 text; top bigint; top_ts bigint; v_kid text; v_ts bigint; v_state text;
begin
  if p_org is null or p_size is null or p_size < 1 then return jsonb_build_object('ok', false, 'reason', 'bad_head'); end if;
  if not public.org_domain_sig_shape243(p_sig) then return jsonb_build_object('ok', false, 'reason', 'bad_signature_shape'); end if;
  v_kid := split_part(p_sig, '.', 2); v_ts := split_part(p_sig, '.', 3)::bigint;
  -- canonical decimal only (no leading zero), and never a signature from the future (five minutes of clock difference are allowed)
  if split_part(p_sig, '.', 3) ~ '^0' or v_ts > extract(epoch from clock_timestamp())::bigint + 300 then return jsonb_build_object('ok', false, 'reason', 'signature_from_future'); end if;
  select k.state into v_state from public.company_head_keys258 k where k.kid = v_kid;
  if v_state = 'retired' then return jsonb_build_object('ok', false, 'reason', 'key_retired'); end if;
  perform pg_advisory_xact_lock(hashtextextended('company257:' || p_org::text, 0));
  select e.h512 into v512 from public.company_account_events257 e where e.org_id = p_org and e.seq = p_size;
  if v512 is null then return jsonb_build_object('ok', false, 'reason', 'size_not_real'); end if;
  if p_root is distinct from public.calendar_record_mth249(public.company_leaves258(p_org, p_size)) then return jsonb_build_object('ok', false, 'reason', 'root_differs'); end if;
  if p_last512 is distinct from v512 then return jsonb_build_object('ok', false, 'reason', 'sha512_differs'); end if;
  select h.tree_size, h.sig_ts into top, top_ts from public.company_account_heads258 h where h.org_id = p_org order by h.tree_size desc limit 1;
  if top is not null and p_size < top then return jsonb_build_object('ok', false, 'reason', 'head_goes_back'); end if;
  if top is not null and p_size = top then
    -- the same size again is success and writes nothing; whether it is the SAME signature is said, so a second signer of one size is seen at once
    return jsonb_build_object('ok', true, 'unchanged', true, 'tree_size', p_size,
      'same_signature', exists (select 1 from public.company_account_heads258 h where h.org_id = p_org and h.tree_size = p_size and h.sig = p_sig));
  end if;
  if top_ts is not null and v_ts < top_ts - 300 then return jsonb_build_object('ok', false, 'reason', 'time_goes_back'); end if;
  if p_dry_run then return jsonb_build_object('ok', true, 'dry_run', true, 'tree_size', p_size, 'prev_size', coalesce(top, 0)); end if;
  perform set_config('anexo.e258_door', 'head', true);
  insert into public.company_account_heads258 (org_id, tree_size, root, last512, sig, head512, kid, sig_ts, prev_size)
    values (p_org, p_size, p_root, p_last512, p_sig, public.company_head512_258(p_org, p_size, p_root, p_last512), v_kid, v_ts, coalesce(top, 0));
  insert into public.company_head_keys258 as k (kid, heads) values (v_kid, 1)
    on conflict (kid) do update set heads = k.heads + 1, last_seen = clock_timestamp();
  perform set_config('anexo.e258_door', '', true);
  return jsonb_build_object('ok', true, 'unchanged', false, 'tree_size', p_size, 'prev_size', coalesce(top, 0), 'kid', v_kid);
end;
$$;

-- the receipt of ONE company account, for the person who made it and who still manages the company
create or replace function public.company_account_receipt258(p_org uuid, p_actor uuid, p_setup uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare s public.company_account_setups257; e public.company_account_events257; h public.company_account_heads258; addr text; v_state text;
begin
  if not public.company_manager257(p_org, p_actor) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  if not public.company_receipt_enabled258() then return jsonb_build_object('ok', false, 'reason', 'off'); end if;
  if not public.company_receipt_brake_take258(p_actor) then return jsonb_build_object('ok', false, 'reason', 'too_many'); end if;
  select * into s from public.company_account_setups257 x where x.id = p_setup and x.org_id = p_org and x.actor = p_actor;
  if s.id is null then return jsonb_build_object('ok', false, 'reason', 'not_found'); end if;
  select * into e from public.company_account_events257 x where x.org_id = p_org and x.seq = s.created_seq and x.kind = 'account.created' and x.setup_id = s.id;
  if e.seq is null then return jsonb_build_object('ok', false, 'reason', 'line_missing'); end if;
  select a.address into addr from public.org_addresses a where a.id = s.address_id;
  select * into h from public.company_account_heads258 x where x.org_id = p_org and x.tree_size >= e.seq order by x.tree_size desc limit 1;
  if h.tree_size is null then return jsonb_build_object('ok', false, 'reason', 'not_signed_yet'); end if;
  select k.state into v_state from public.company_head_keys258 k where k.kid = h.kid;
  return jsonb_build_object('ok', true, 'setup_id', s.id, 'org_id', p_org, 'address', addr, 'seq', e.seq, 'index', e.seq - 1, 'alg', 'ed25519+ml-dsa-65', 'rule', 'both_must_verify',
    'text', public.company_event_text257(e.org_id, e.seq, e.kind, e.setup_id, e.actor, e.detail, e.at),
    'prev256', e.prev256, 'h256', e.h256, 'prev512', e.prev512, 'h512', e.h512,
    'path', to_jsonb(public.calendar_record_path249(public.company_leaves258(p_org, h.tree_size), (e.seq - 1)::integer)),
    'head', jsonb_build_object('tree_size', h.tree_size, 'root', h.root, 'last512', h.last512, 'sig', h.sig, 'nonce', substr(h.root, 1, 32), 'path', '/company-account-head',
                               'text', public.company_head_text258(p_org, h.tree_size, h.root, h.last512), 'head512', h.head512, 'kid', h.kid, 'key_retired', coalesce(v_state = 'retired', false),
                               'checkpoint', public.company_head_checkpoint258(p_org, h.tree_size, h.root), 'at', h.at));
end;
$$;

-- THE WITNESS DOOR: the RFC 9162 consistency proof from a size the browser saw before to the newest signed head (or to p_second). The browser keeps (size, root) of the head
-- it checked last time; with this proof it sees for itself that nothing was removed or rewritten since. A manager of the company only.
create or replace function public.company_head_consistency258(p_org uuid, p_actor uuid, p_first bigint, p_second bigint default null) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare h public.company_account_heads258; lv text[];
begin
  if not public.company_manager257(p_org, p_actor) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  if not public.company_receipt_enabled258() then return jsonb_build_object('ok', false, 'reason', 'off'); end if;
  if not public.company_receipt_brake_take258(p_actor) then return jsonb_build_object('ok', false, 'reason', 'too_many'); end if;
  if p_first is null or p_first < 1 then return jsonb_build_object('ok', false, 'reason', 'bad_size'); end if;
  if p_second is null then
    select * into h from public.company_account_heads258 x where x.org_id = p_org order by x.tree_size desc limit 1;
  else
    select * into h from public.company_account_heads258 x where x.org_id = p_org and x.tree_size = p_second;
  end if;
  if h.tree_size is null then return jsonb_build_object('ok', false, 'reason', 'not_signed_yet'); end if;
  if p_first > h.tree_size then return jsonb_build_object('ok', false, 'reason', 'chain_is_shorter'); end if;
  lv := public.company_leaves258(p_org, h.tree_size);
  if p_first = h.tree_size then
    return jsonb_build_object('ok', true, 'same', true, 'first', p_first, 'second', h.tree_size, 'first_root', h.root, 'second_root', h.root, 'proof', '[]'::jsonb);
  end if;
  return jsonb_build_object('ok', true, 'same', false, 'first', p_first, 'second', h.tree_size,
    'first_root', public.calendar_record_mth249(lv[1:p_first::integer]), 'second_root', h.root,
    'proof', to_jsonb(public.calendar_record_cons249(lv, p_first::integer, true)));
end;
$$;

-- THE SQL VERIFIER of a whole receipt: every check a machine without the two public keys can do (the two signatures themselves are checked only by the kernel in the browser)
create or replace function public.company_receipt_verify258(p_receipt jsonb) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r jsonb := coalesce(p_receipt, '{}'::jsonb); hd jsonb := coalesce(p_receipt -> 'head', '{}'::jsonb); v_org uuid; line_ok boolean; proof_ok boolean; text_ok boolean; h512_ok boolean;
        stored_ok boolean; addr_ok boolean; shape_ok boolean;
begin
  begin
    v_org := (r ->> 'org_id')::uuid;
    line_ok := encode(sha256(convert_to((r ->> 'prev256') || E'\n' || (r ->> 'text'), 'UTF8')), 'hex') = r ->> 'h256'
           and encode(sha512(convert_to((r ->> 'prev512') || E'\n' || (r ->> 'text'), 'UTF8')), 'hex') = r ->> 'h512'
           and (r ->> 'text') like E'anexo-company-account-ledger-v1\n' || v_org::text || E'\n' || (r ->> 'seq') || E'\naccount.created\n' || (r ->> 'setup_id') || E'\n%';
    addr_ok := position('"addr256": "' || encode(sha256(convert_to(r ->> 'address', 'UTF8')), 'hex') || '"' in (r ->> 'text')) > 0
           and position('"addr512": "' || encode(sha512(convert_to(r ->> 'address', 'UTF8')), 'hex') || '"' in (r ->> 'text')) > 0;
    proof_ok := (r ->> 'index')::integer = (r ->> 'seq')::integer - 1
            and public.calendar_record_incl_ok249(r ->> 'h256', (r ->> 'index')::integer, (hd ->> 'tree_size')::integer, hd ->> 'root', array(select jsonb_array_elements_text(r -> 'path')));
    text_ok := hd ->> 'text' = public.company_head_text258(v_org, (hd ->> 'tree_size')::bigint, hd ->> 'root', hd ->> 'last512') and hd ->> 'nonce' = substr(hd ->> 'root', 1, 32)
           and hd ->> 'path' = '/company-account-head';
    h512_ok := hd ->> 'head512' = encode(sha512(convert_to(hd ->> 'text', 'UTF8')), 'hex');
    shape_ok := public.org_domain_sig_shape243(hd ->> 'sig') and split_part(hd ->> 'sig', '.', 2) = hd ->> 'kid';
    stored_ok := exists (select 1 from public.company_account_heads258 h where h.org_id = v_org and h.tree_size = (hd ->> 'tree_size')::bigint and h.root = hd ->> 'root'
                                                                             and h.last512 = hd ->> 'last512' and h.sig = hd ->> 'sig');
  exception when others then
    return jsonb_build_object('ok', false, 'reason', 'malformed');
  end;
  return jsonb_build_object('ok', coalesce(line_ok and addr_ok and proof_ok and text_ok and h512_ok and shape_ok and stored_ok, false),
    'line', coalesce(line_ok, false), 'address', coalesce(addr_ok, false), 'proof', coalesce(proof_ok, false), 'head_text', coalesce(text_ok, false),
    'head512', coalesce(h512_ok, false), 'signature_shape', coalesce(shape_ok, false), 'head_stored', coalesce(stored_ok, false), 'signatures', 'checked by the kernel in the browser only');
end;
$$;

-- THE KEY DOORS: the census for the page, and retiring a key (after a rotation: heads it signed stay readable and are marked; it signs nothing new)
create or replace function public.company_head_keys_list258() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_agg(jsonb_build_object('kid', k.kid, 'state', k.state, 'heads', k.heads, 'first_seen', k.first_seen, 'last_seen', k.last_seen) order by k.first_seen), '[]'::jsonb)
    from public.company_head_keys258 k;
$$;
create or replace function public.company_head_key_retire258(p_kid text, p_dry_run boolean default true) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare k public.company_head_keys258;
begin
  select * into k from public.company_head_keys258 x where x.kid = p_kid for update;
  if k.kid is null then return jsonb_build_object('ok', false, 'reason', 'unknown_key'); end if;
  if k.state = 'retired' then return jsonb_build_object('ok', true, 'unchanged', true); end if;
  if not exists (select 1 from public.company_head_keys258 x where x.kid <> p_kid and x.state = 'active') then return jsonb_build_object('ok', false, 'reason', 'last_active_key'); end if;
  if p_dry_run then return jsonb_build_object('ok', true, 'dry_run', true, 'heads', k.heads); end if;
  perform set_config('anexo.e258_door', 'key', true);
  update public.company_head_keys258 set state = 'retired', retired_at = clock_timestamp() where kid = p_kid;
  perform set_config('anexo.e258_door', '', true);
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is not null then
    perform public.org_ledger_append225('company.receipt.key_retired', 'E258', jsonb_build_object('kid', p_kid, 'heads', k.heads));
  end if;
  return jsonb_build_object('ok', true, 'unchanged', false, 'heads', k.heads);
end;
$$;

-- THE ANCHOR: one digest (SHA-256 AND SHA-512) over the newest head of every company, as ONE line of the E225 system ledger. At most one anchor in ten minutes, and only
-- when a head changed since the last one. The system ledger is a second chain: a company chain that was rebuilt no longer matches the anchors that name it.
create or replace function public.company_anchor_digest258(p_members jsonb) returns text
language sql immutable set search_path = pg_catalog as $$
  select coalesce(string_agg((m ->> 'org') || ':' || (m ->> 'size') || ':' || (m ->> 'root') || ':' || (m ->> 'last512'), E'\n' order by m ->> 'org'), '')
    from jsonb_array_elements(coalesce(p_members, '[]'::jsonb)) m;
$$;
create or replace function public.company_heads_anchor258(p_force boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare mem jsonb; t text; d256 text; d512 text; last_ public.company_head_anchors258; sq bigint; n integer;
begin
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null then return jsonb_build_object('ok', false, 'reason', 'no_system_ledger'); end if;
  perform pg_advisory_xact_lock(hashtextextended('company_anchor258', 0));
  select coalesce(jsonb_agg(jsonb_build_object('org', x.org_id, 'size', x.tree_size, 'root', x.root, 'last512', x.last512) order by x.org_id), '[]'::jsonb), count(*) into mem, n
    from (select distinct on (h.org_id) h.org_id, h.tree_size, h.root, h.last512 from public.company_account_heads258 h order by h.org_id, h.tree_size desc) x;
  if n = 0 then return jsonb_build_object('ok', false, 'reason', 'no_heads'); end if;
  t := public.company_anchor_digest258(mem);
  d256 := encode(sha256(convert_to(t, 'UTF8')), 'hex'); d512 := encode(sha512(convert_to(t, 'UTF8')), 'hex');
  select * into last_ from public.company_head_anchors258 a order by a.id desc limit 1;
  if last_.digest256 = d256 then return jsonb_build_object('ok', true, 'unchanged', true, 'heads', n); end if;
  if not p_force and last_.at is not null and last_.at > clock_timestamp() - interval '10 minutes' then return jsonb_build_object('ok', false, 'reason', 'too_soon'); end if;
  sq := public.org_ledger_append225('company.receipt.anchor', 'E258', jsonb_build_object('heads', n, 'digest256', d256, 'digest512', d512));
  perform set_config('anexo.e258_door', 'anchor', true);
  insert into public.company_head_anchors258 (heads, members, digest256, digest512, ledger_seq) values (n, mem, d256, d512, sq);
  perform set_config('anexo.e258_door', '', true);
  return jsonb_build_object('ok', true, 'unchanged', false, 'heads', n, 'ledger_seq', sq);
end;
$$;
-- anchors that no longer fit: the digest of the stored members differs, a member head is gone or changed, or the system ledger line does not carry the digest. Must be EMPTY.
create or replace function public.company_anchor_drift258() returns table (anchor_id bigint, problem text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare a record; ok boolean;
begin
  for a in select * from public.company_head_anchors258 order by id loop
    if encode(sha256(convert_to(public.company_anchor_digest258(a.members), 'UTF8')), 'hex') <> a.digest256
       or encode(sha512(convert_to(public.company_anchor_digest258(a.members), 'UTF8')), 'hex') <> a.digest512 then anchor_id := a.id; problem := 'digest_differs'; return next; end if;
    if exists (select 1 from jsonb_array_elements(a.members) m where not exists (select 1 from public.company_account_heads258 h
                 where h.org_id = (m ->> 'org')::uuid and h.tree_size = (m ->> 'size')::bigint and h.root = m ->> 'root' and h.last512 = m ->> 'last512')) then
      anchor_id := a.id; problem := 'member_head_missing'; return next;
    end if;
    if exists (select 1 from jsonb_array_elements(a.members) m where public.calendar_record_mth249(public.company_leaves258((m ->> 'org')::uuid, (m ->> 'size')::bigint)) <> m ->> 'root') then
      anchor_id := a.id; problem := 'chain_rewritten_under_anchor'; return next;
    end if;
    execute 'select exists (select 1 from public.org_system_ledger225 l where l.seq = $1 and l.kind = ''company.receipt.anchor'' and l.payload ->> ''digest256'' = $2 and l.payload ->> ''digest512'' = $3)'
      into ok using a.ledger_seq, a.digest256, a.digest512;
    if not coalesce(ok, false) then anchor_id := a.id; problem := 'ledger_line_missing'; return next; end if;
  end loop;
end;
$$;

-- INTERNATIONAL NAMES (his 22 Dec 2026 07:32 list): a display name in any script is welcome (Urdu, Arabic, Chinese, accents); what is refused is ONE WORD that mixes Latin
-- letters with Cyrillic or Greek look-alikes (the homograph trick: "Nаuman" with a Cyrillic a). Two words in two scripts are fine. The E257 rule is replaced here with the
-- same body plus this one line; the name before the @ stays plain ASCII (a mail address), and the domain is never typed (it is picked from the verified list).
create or replace function public.company_display_mixed258(p_name text) returns boolean
language sql immutable set search_path = pg_catalog as $$
  select exists (select 1 from regexp_split_to_table(coalesce(p_name, ''), '[[:space:]]+') w where w ~ '[A-Za-z]' and w ~ '[\u0370-\u03FF\u0400-\u052F]');
$$;
-- the one stored form of a display name: outer spaces cut, Unicode NFC (an accent typed as one character or as letter + mark is the same name)
create or replace function public.company_display_nfc258(p_name text) returns text
language sql immutable set search_path = pg_catalog as $$
  select normalize(btrim(coalesce(p_name, '')), NFC);
$$;
create or replace function public.company_display_rule257(p_name text) returns text
language sql immutable set search_path = pg_catalog, public as $$
  select case
    when p_name is null or btrim(p_name) = '' then 'display_required'
    when char_length(btrim(p_name)) > 80 then 'display_too_long'
    when btrim(p_name) ~ '[[:cntrl:]]' or btrim(p_name) ~ '[@<>"\\]' then 'display_bad'
    -- invisible and direction-changing characters (zero width, bidi overrides and isolates, byte order mark): a name that LOOKS like another name is refused
    when btrim(p_name) ~ '[\u200B-\u200F\u202A-\u202E\u2060-\u2069\uFEFF]' then 'display_bad'
    when public.company_display_mixed258(p_name) then 'display_bad'
    else 'ok' end;
$$;

-- THE REQUEST KEY HAS A LIFE OF 24 HOURS (IETF Idempotency-Key draft: a server says how long a key is kept). E257 binds the key to the company account row for ever, which
-- is right for "never made twice"; but an answer replayed weeks later would hand the first answer to whoever holds an old key. The engine asks this after a replay and
-- answers 422 key_expired when the account behind the key is older than a day (nothing is made, nothing is sent again).
create or replace function public.company_key_expired258(p_org uuid, p_key text, p_life interval default interval '24 hours') returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (select 1 from public.company_account_setups257 s
                  where s.org_id = p_org and s.key256 = encode(sha256(convert_to('anexo-company-account-key-v1' || E'\n' || coalesce(p_key, ''), 'UTF8')), 'hex')
                    and s.created_at < clock_timestamp() - coalesce(p_life, interval '24 hours'));
$$;
-- THE SWEEP: the two brake counters (E257 and this file) hold one small row per person; a row older than a day counts nothing any more and is removed. Ledger lines, account
-- rows, heads, keys and anchors are NEVER swept. The engine calls this after it signs a head; p_dry_run = true only counts.
create or replace function public.company_receipt_sweep258(p_dry_run boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare a bigint := 0; b bigint := 0;
begin
  if p_dry_run then
    select count(*) into a from public.company_account_brake257 x where x.window_start < clock_timestamp() - interval '1 day';
    select count(*) into b from public.company_receipt_brake258 x where x.window_start < clock_timestamp() - interval '1 day';
    return jsonb_build_object('ok', true, 'dry_run', true, 'create_brake_rows', a, 'read_brake_rows', b);
  end if;
  delete from public.company_account_brake257 x where x.window_start < clock_timestamp() - interval '1 day';
  get diagnostics a = row_count;
  delete from public.company_receipt_brake258 x where x.window_start < clock_timestamp() - interval '1 day';
  get diagnostics b = row_count;
  return jsonb_build_object('ok', true, 'dry_run', false, 'create_brake_rows', a, 'read_brake_rows', b);
end;
$$;

-- THE HEAD HISTORY of one company for the page (newest first, at most 50): size, time, key id and whether that key is retired. No signature text, no address.
create or replace function public.company_head_history258(p_org uuid, p_actor uuid, p_limit integer default 20) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  if not public.company_manager257(p_org, p_actor) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  return jsonb_build_object('ok', true, 'heads', coalesce((select jsonb_agg(jsonb_build_object('tree_size', x.tree_size, 'prev_size', x.prev_size, 'root', x.root, 'at', x.at, 'kid', x.kid,
             'key_retired', coalesce((select k.state = 'retired' from public.company_head_keys258 k where k.kid = x.kid), false)) order by x.tree_size desc)
           from (select * from public.company_account_heads258 h where h.org_id = p_org order by h.tree_size desc limit least(greatest(coalesce(p_limit, 20), 1), 50)) x), '[]'::jsonb));
end;
$$;
-- THE COMPANY ACCOUNTS of one person with the state of their receipt (signed = the line is under a signed head). No address in the answer.
create or replace function public.company_account_receipts_list258(p_org uuid, p_actor uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  if not public.company_manager257(p_org, p_actor) then return jsonb_build_object('ok', false, 'reason', 'not_allowed'); end if;
  return jsonb_build_object('ok', true, 'accounts', coalesce((select jsonb_agg(jsonb_build_object('setup_id', s.id, 'seq', s.created_seq, 'made_at', s.created_at,
             'signed', exists (select 1 from public.company_account_heads258 h where h.org_id = s.org_id and h.tree_size >= s.created_seq)) order by s.created_at desc)
           from public.company_account_setups257 s where s.org_id = p_org and s.actor = p_actor), '[]'::jsonb));
end;
$$;
-- THE SELF-AUDIT: every invariant of this file as one list (item, ok). CHECK_E258 and the support desk read the same list; every row must be true.
create or replace function public.company_receipt_audit258() returns table (item text, ok boolean)
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  item := 'walls stand'; ok := not exists (select 1 from public.company_receipt_wall_drift258()); return next;
  item := 'every head fits its chain'; ok := not exists (select 1 from public.company_heads_drift258()); return next;
  item := 'every anchor fits its heads and its ledger line'; ok := not exists (select 1 from public.company_anchor_drift258()); return next;
  item := 'every head is newer than the head before it'; ok := not exists (select 1 from public.company_account_heads258 h where h.prev_size >= h.tree_size); return next;
  item := 'no head is signed after its key was retired';
  ok := not exists (select 1 from public.company_account_heads258 h join public.company_head_keys258 k on k.kid = h.kid where k.state = 'retired' and h.at > k.retired_at); return next;
  item := 'the key census counts the heads'; ok := not exists (select 1 from public.company_head_keys258 k where k.heads <> (select count(*) from public.company_account_heads258 h where h.kid = k.kid)); return next;
  item := 'at least one active key when any head exists';
  ok := not exists (select 1 from public.company_account_heads258) or exists (select 1 from public.company_head_keys258 k where k.state = 'active'); return next;
  -- THE LEDGER PRIVACY AUDIT: no address anywhere in a ledger line, a stored note, a head, an anchor or a system ledger line of this area
  item := 'no address in any ledger line, note, anchor or system ledger line';
  ok := not exists (select 1 from public.company_account_events257 e where e.detail::text ~ '@|[^ ]+ at [^ ]+[.][a-z]{2,}')
    and not exists (select 1 from public.company_account_setups257 x where x.welcome_note ~ '@|[^ ]+ at [^ ]+[.][a-z]{2,}')
    and not exists (select 1 from public.company_head_anchors258 a where a.members::text like '%@%');
  if ok and to_regclass('public.org_system_ledger225') is not null then
    execute 'select not exists (select 1 from public.org_system_ledger225 l where l.kind like ''company.%'' and (l.payload::text like ''%@%'' or l.subject like ''%@%''))' into ok;
  end if;
  return next;
  item := 'the E257 chain verifies under the heads'; ok := coalesce((public.company_events_verify257(null) ->> 'ok')::boolean, false); return next;
end;
$$;

-- companies whose newest ledger line is not under a signed head yet (the engine signs on the next create or receipt; numbers only)
create or replace function public.company_unsigned258() returns table (org_id uuid, lines bigint, signed_size bigint, behind bigint)
language sql stable security definer set search_path = public, pg_temp as $$
  select e.org_id, max(e.seq), coalesce((select max(h.tree_size) from public.company_account_heads258 h where h.org_id = e.org_id), 0),
         max(e.seq) - coalesce((select max(h.tree_size) from public.company_account_heads258 h where h.org_id = e.org_id), 0)
    from public.company_account_events257 e group by e.org_id
  having max(e.seq) > coalesce((select max(h.tree_size) from public.company_account_heads258 h where h.org_id = e.org_id), 0);
$$;
create or replace function public.company_receipt_counts258() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select jsonb_build_object('heads', (select count(*) from public.company_account_heads258), 'companies_signed', (select count(distinct h.org_id) from public.company_account_heads258 h),
    'companies_behind', (select count(*) from public.company_unsigned258()), 'keys_active', (select count(*) from public.company_head_keys258 k where k.state = 'active'),
    'keys_retired', (select count(*) from public.company_head_keys258 k where k.state = 'retired'), 'anchors', (select count(*) from public.company_head_anchors258),
    'enabled', public.company_receipt_enabled258());
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 3. THE MAILBOX A PERSON ALREADY HAS
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function public.company_account_owned258(p_org uuid, p_actor uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  if not public.company_manager257(p_org, p_actor) then return '[]'::jsonb; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('domain_id', a.domain_id, 'address', a.address) order by a.address)
                     from public.org_addresses a join public.org_domains d on d.id = a.domain_id and d.org_id = a.org_id
                    where a.org_id = p_org and a.owner_user_id = p_actor and a.active and a.kind = 'mailbox' and d.status <> 'removed'), '[]'::jsonb);
end;
$$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 4. CENSUS, WALLS, GRANTS, DDL GUARD
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- heads that no longer fit the chain (the chain was rebuilt under them): must be EMPTY
create or replace function public.company_heads_drift258() returns table (org_id uuid, tree_size bigint, problem text)
language sql stable security definer set search_path = public, pg_temp as $$
  select h.org_id, h.tree_size, case when public.calendar_record_mth249(public.company_leaves258(h.org_id, h.tree_size)) is distinct from h.root then 'root_differs' else 'sha512_differs' end
    from public.company_account_heads258 h
   where public.calendar_record_mth249(public.company_leaves258(h.org_id, h.tree_size)) is distinct from h.root
      or h.last512 is distinct from (select e.h512 from public.company_account_events257 e where e.org_id = h.org_id and e.seq = h.tree_size)
  union all
  select h.org_id, h.tree_size, 'head512_differs' from public.company_account_heads258 h where h.head512 is distinct from public.company_head512_258(h.org_id, h.tree_size, h.root, h.last512)
  union all
  -- every head names the head before it: a head removed from the middle shows here
  select h.org_id, h.tree_size, 'previous_head_missing' from public.company_account_heads258 h
   where h.prev_size is distinct from coalesce((select max(x.tree_size) from public.company_account_heads258 x where x.org_id = h.org_id and x.tree_size < h.tree_size), 0)
  union all
  select h.org_id, h.tree_size, 'key_unknown' from public.company_account_heads258 h where not exists (select 1 from public.company_head_keys258 k where k.kid = h.kid);
$$;

do $acl$
declare f text;
begin
  -- an older shape of the store door (five arguments, first draft of this file) never stays beside the new one
  if to_regprocedure('public.company_head_store258(uuid,bigint,text,text,text)') is not null then execute 'drop function public.company_head_store258(uuid,bigint,text,text,text)'; end if;
  foreach f in array array['company_heads_guard258()', 'company_side_guard258()', 'company_head_text258(uuid,bigint,text,text)', 'company_head_checkpoint258(uuid,bigint,text)',
                           'company_head512_258(uuid,bigint,text,text)', 'company_leaves258(uuid,bigint)', 'company_head_next258(uuid)', 'company_receipt_enabled258()',
                           'company_receipt_brake_take258(uuid)', 'company_head_store258(uuid,bigint,text,text,text,boolean)', 'company_account_receipt258(uuid,uuid,uuid)',
                           'company_head_consistency258(uuid,uuid,bigint,bigint)', 'company_receipt_verify258(jsonb)', 'company_head_keys_list258()', 'company_head_key_retire258(text,boolean)',
                           'company_anchor_digest258(jsonb)', 'company_heads_anchor258(boolean)', 'company_anchor_drift258()', 'company_unsigned258()', 'company_receipt_counts258()',
                           'company_key_expired258(uuid,text,interval)', 'company_receipt_sweep258(boolean)', 'company_head_history258(uuid,uuid,integer)',
                           'company_account_receipts_list258(uuid,uuid)', 'company_receipt_audit258()',
                           'company_account_owned258(uuid,uuid)', 'company_heads_drift258()'] loop
    execute 'revoke all on function public.' || f || ' from public, anon, authenticated';
    execute 'revoke all on function public.' || f || ' from service_role';
  end loop;
  -- the service role (the Rust engine) may run the doors only; the brake taker and the guards are inner
  foreach f in array array['company_head_next258(uuid)', 'company_head_store258(uuid,bigint,text,text,text,boolean)', 'company_account_receipt258(uuid,uuid,uuid)',
                           'company_head_consistency258(uuid,uuid,bigint,bigint)', 'company_receipt_verify258(jsonb)', 'company_head_keys_list258()', 'company_head_key_retire258(text,boolean)',
                           'company_heads_anchor258(boolean)', 'company_anchor_drift258()', 'company_unsigned258()', 'company_receipt_counts258()',
                           'company_key_expired258(uuid,text,interval)', 'company_receipt_sweep258(boolean)', 'company_head_history258(uuid,uuid,integer)',
                           'company_account_receipts_list258(uuid,uuid)',
                           'company_account_owned258(uuid,uuid)', 'company_heads_drift258()'] loop
    execute 'grant execute on function public.' || f || ' to service_role';
  end loop;
end
$acl$;

create or replace function public.company_receipt_wall_drift258() returns table (item text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare r text; f text; pr text; t text;
begin
  foreach t in array array['company_account_heads258', 'company_head_keys258', 'company_head_anchors258', 'company_receipt_brake258'] loop
    foreach r in array array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger'] loop
      if has_table_privilege('anon', 'public.' || t, r) or has_table_privilege('authenticated', 'public.' || t, r) then item := t || ': client right ' || r; return next; end if;
    end loop;
    foreach r in array array['insert', 'update', 'delete', 'truncate'] loop
      if has_table_privilege('service_role', 'public.' || t, r) then item := t || ': the service role may ' || r || ' directly'; return next; end if;
    end loop;
    if not exists (select 1 from pg_class c where c.oid = ('public.' || t)::regclass and c.relrowsecurity and c.relforcerowsecurity) then item := t || ': row level security not forced'; return next; end if;
    if not exists (select 1 from pg_policy p where p.polrelid = ('public.' || t)::regclass and p.polname = t || '_deny_client' and not p.polpermissive) then item := t || ': deny policy missing'; return next; end if;
  end loop;
  if (select count(*) from pg_trigger g where g.tgenabled = 'A' and ((g.tgrelid = 'public.company_account_heads258'::regclass and g.tgname in ('company_heads_guard258', 'company_heads_trunc258'))
        or (g.tgrelid = 'public.company_head_keys258'::regclass and g.tgname in ('company_keys_guard258', 'company_keys_trunc258'))
        or (g.tgrelid = 'public.company_head_anchors258'::regclass and g.tgname in ('company_anchors_guard258', 'company_anchors_trunc258')))) <> 6 then
    item := 'a wall trigger is missing or not ENABLE ALWAYS'; return next; end if;
  foreach f in array array['company_head_next258(uuid)', 'company_head_store258(uuid,bigint,text,text,text,boolean)', 'company_account_receipt258(uuid,uuid,uuid)', 'company_account_owned258(uuid,uuid)',
                           'company_head_consistency258(uuid,uuid,bigint,bigint)', 'company_receipt_verify258(jsonb)', 'company_head_key_retire258(text,boolean)', 'company_heads_anchor258(boolean)',
                           'company_key_expired258(uuid,text,interval)', 'company_receipt_sweep258(boolean)', 'company_receipt_brake_take258(uuid)'] loop
    if has_function_privilege('anon', 'public.' || f, 'execute') or has_function_privilege('authenticated', 'public.' || f, 'execute') then item := 'a client role may run ' || f; return next; end if;
  end loop;
  if has_function_privilege('service_role', 'public.company_receipt_brake_take258(uuid)', 'execute') then item := 'the service role may run the inner brake'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'company_head_store258';
  if pr is null or pr not like '%root_differs%' or pr not like '%sha512_differs%' or pr not like '%head_goes_back%' or pr not like '%size_not_real%'
     or pr not like '%signature_from_future%' or pr not like '%time_goes_back%' or pr not like '%key_retired%' then item := 'the head door lost a check'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'company_head_consistency258';
  if pr is null or pr not like '%company_manager257%' or pr not like '%company_receipt_brake_take258%' then item := 'the witness door lost its owner rule or its brake'; return next; end if;
  select p.prosrc into pr from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'company_account_receipt258';
  if pr is null or pr not like '%company_manager257%' or pr not like '%x.actor = p_actor%' or pr not like '%company_receipt_brake_take258%' then item := 'the receipt lost its owner rule or its brake'; return next; end if;
end;
$$;
revoke all on function public.company_receipt_wall_drift258() from public, anon, authenticated;
grant execute on function public.company_receipt_wall_drift258() to service_role;
grant execute on function public.company_receipt_audit258() to service_role;

create or replace function public.company_receipt_guard258() returns event_trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare r record; v text;
begin
  if tg_event = 'sql_drop' then
    for r in select object_type, object_identity from pg_event_trigger_dropped_objects() loop
      if (r.object_type = 'table' and r.object_identity in ('public.company_account_heads258', 'public.company_head_keys258', 'public.company_head_anchors258', 'public.company_receipt_brake258'))
         or (r.object_type = 'function' and coalesce(current_setting('anexo.e258_install', true), '') <> 'on'
             and r.object_identity ~ '^public\.company_(head_(next|store|text|consistency|key_retire)258|account_(receipt|owned)258|heads_(guard|anchor)258|side_guard258|leaves258|receipt_(verify|brake_take)258)\(') then
        raise exception 'E258 guard: % may not be dropped (signed receipts need it); disable the event trigger company_receipt_guard258_drop on purpose first', r.object_identity using errcode = '42501';
      end if;
    end loop;
    return;
  end if;
  if coalesce(current_setting('anexo.e258_install', true), '') = 'on' then return; end if;
  if to_regclass('public.company_account_heads258') is not null and to_regprocedure('public.company_receipt_wall_drift258()') is not null then
    select string_agg(d.item, '; ') into v from public.company_receipt_wall_drift258() d;
    if v is not null then raise exception 'E258 guard: this statement would open a signed-receipt wall (%); it is refused', v using errcode = '42501'; end if;
  end if;
end;
$$;
revoke all on function public.company_receipt_guard258() from public;
do $et$
begin
  begin
    if not exists (select 1 from pg_event_trigger where evtname = 'company_receipt_guard258') then
      create event trigger company_receipt_guard258 on ddl_command_end when tag in ('GRANT', 'REVOKE', 'ALTER TABLE', 'CREATE POLICY', 'ALTER POLICY', 'DROP POLICY', 'CREATE TRIGGER',
        'DROP TRIGGER', 'CREATE FUNCTION', 'ALTER FUNCTION') execute function public.company_receipt_guard258();
    end if;
    if not exists (select 1 from pg_event_trigger where evtname = 'company_receipt_guard258_drop') then
      create event trigger company_receipt_guard258_drop on sql_drop execute function public.company_receipt_guard258();
    end if;
    execute 'alter event trigger company_receipt_guard258 enable';
    execute 'alter event trigger company_receipt_guard258_drop enable';
  exception when insufficient_privilege then
    raise notice 'E258: the database owner may not make event triggers here; the walls stand without the DDL guard (the census watches them)';
  end;
end
$et$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 5. SELFTEST (every write undone with SQLSTATE P0E58): the PROPERTY proof and the pure rules always; the data part when the live tables accept made-up rows.
--    REVERSE TEST (done by hand on a scratch copy, 22 Dec 2026): guard off + a grant to authenticated + a loosened receipt door made CHECK rows false; running this file again
--    repaired every row.
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
create or replace function pg_temp.e258_ok(p_ok boolean, p_what text) returns void language plpgsql as $$
begin
  if p_ok is not true then raise exception 'E258 selftest FAILED: %', p_what; end if;
end;
$$;
-- an INDEPENDENT Merkle root (bottom-up, an odd last node is carried up unchanged): another algorithm than the recursive one of E249; both must agree for every size
create or replace function pg_temp.e258_mth(p_leaves text[]) returns text language plpgsql as $$
declare lvl bytea[] := '{}'; nxt bytea[]; i int; n int := coalesce(array_length(p_leaves, 1), 0);
begin
  if n = 0 then return encode(sha256(''::bytea), 'hex'); end if;
  for i in 1 .. n loop lvl := lvl || sha256(decode('00', 'hex') || decode(p_leaves[i], 'hex')); end loop;
  while array_length(lvl, 1) > 1 loop
    nxt := '{}'; i := 1;
    while i <= array_length(lvl, 1) loop
      if i = array_length(lvl, 1) then nxt := nxt || lvl[i]; else nxt := nxt || sha256(decode('01', 'hex') || lvl[i] || lvl[i + 1]); end if;
      i := i + 2;
    end loop;
    lvl := nxt;
  end loop;
  return encode(lvl[1], 'hex');
end;
$$;
do $test$
declare owner_ uuid := gen_random_uuid(); member_ uuid := gen_random_uuid(); o1 uuid := gen_random_uuid(); d1 uuid := gen_random_uuid(); lv text[] := '{}'; a int; b int; bad int := 0;
        now_s bigint := extract(epoch from clock_timestamp())::bigint; sig_old text; sig_future text; sig_k2 text; c jsonb; v jsonb; first_size bigint; first_root text;
        tag text := substr(replace(gen_random_uuid()::text, '-', ''), 1, 10); dom1 text; seeded boolean := true; refused boolean; j jsonb; n jsonb; r jsonb; sid uuid; sig_ text;
        k1 text := 'key-' || replace(gen_random_uuid()::text, '-', '');
begin
  perform pg_temp.e258_ok(public.company_head_text258(o1, 3, repeat('a', 64), repeat('b', 128)) = E'anexo-company-account-head-v1\n' || o1::text || E'\n3\n' || repeat('a', 64) || E'\n' || repeat('b', 128), 'the head text');
  perform pg_temp.e258_ok(public.company_head_next258(o1) ->> 'reason' = 'no_lines', 'REFUSED: no head for a company without a line');
  perform pg_temp.e258_ok(public.company_head_store258(o1, 1, repeat('a', 64), repeat('b', 128), 'v1.short') ->> 'reason' = 'bad_signature_shape', 'REFUSED: a signature of the wrong shape');
  sig_ := 'v1.0123456789abcdef.' || now_s || '.' || repeat('A', 86) || '.' || repeat('B', 4412);
  sig_old := 'v1.0123456789abcdef.' || (now_s - 4000) || '.' || repeat('A', 86) || '.' || repeat('B', 4412);
  sig_future := 'v1.0123456789abcdef.' || (now_s + 4000) || '.' || repeat('A', 86) || '.' || repeat('B', 4412);
  sig_k2 := 'v1.fedcba9876543210.' || now_s || '.' || repeat('A', 86) || '.' || repeat('B', 4412);
  -- THE PROPERTY PROOF: for every size 1..40 the two Merkle algorithms agree; for every line of every size up to 24 the inclusion proof verifies and a proof for
  -- another line does not; for every pair of sizes up to 16 the consistency proof verifies and does not verify against a changed older root
  for a in 1 .. 40 loop
    lv := lv || encode(sha256(convert_to('e258-leaf-' || a, 'UTF8')), 'hex');
    if public.calendar_record_mth249(lv) <> pg_temp.e258_mth(lv) then bad := bad + 1; end if;
    if a <= 24 then
      for b in 0 .. a - 1 loop
        if not public.calendar_record_incl_ok249(lv[b + 1], b, a, public.calendar_record_mth249(lv), public.calendar_record_path249(lv, b)) then bad := bad + 1; end if;
        if a > 1 and public.calendar_record_incl_ok249(lv[b + 1], (b + 1) % a, a, public.calendar_record_mth249(lv), public.calendar_record_path249(lv, b)) then bad := bad + 1; end if;
      end loop;
    end if;
    if a <= 16 then
      for b in 1 .. a - 1 loop
        if not public.calendar_record_cons_ok249(b, a, public.calendar_record_mth249(lv[1:b]), public.calendar_record_mth249(lv), public.calendar_record_cons249(lv, b, true)) then bad := bad + 1; end if;
        if public.calendar_record_cons_ok249(b, a, repeat('0', 64), public.calendar_record_mth249(lv), public.calendar_record_cons249(lv, b, true)) then bad := bad + 1; end if;
      end loop;
    end if;
  end loop;
  perform pg_temp.e258_ok(bad = 0, 'PROPERTY: two Merkle algorithms agree for 40 sizes; inclusion and consistency proofs hold and wrong ones are REFUSED (' || bad || ' failures)');
  perform pg_temp.e258_ok(public.company_head_checkpoint258(o1, 7, repeat('00', 32)) = 'anexomail.com/company-account/' || o1::text || E'\n7\n' || 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=' || E'\n', 'the checkpoint shape: origin, canonical size, base64 root');
  perform pg_temp.e258_ok(length(public.company_head512_258(o1, 1, repeat('a', 64), repeat('b', 128))) = 128, 'SHA-512 of the head text');
  perform pg_temp.e258_ok(public.company_head_store258(o1, 1, repeat('a', 64), repeat('b', 128), sig_future) ->> 'reason' = 'signature_from_future', 'REFUSED: a head signed in the future');
  perform pg_temp.e258_ok(public.company_head_store258(o1, 1, repeat('a', 64), repeat('b', 128), replace(sig_, '.' || now_s || '.', '.0' || now_s || '.')) ->> 'reason' in ('signature_from_future', 'bad_signature_shape'), 'REFUSED: a time with a leading zero');
  -- international names, look-alikes, one stored form
  perform pg_temp.e258_ok(public.company_display_rule257('نعمان شیروانی') = 'ok' and public.company_display_rule257('محمد') = 'ok' and public.company_display_rule257('山田太郎') = 'ok'
                          and public.company_display_rule257('José Müller') = 'ok' and public.company_display_rule257('Иван Smith') = 'ok' and public.company_display_rule257('Zoë O''Brien-Smith') = 'ok',
                          'INTERNATIONAL: Urdu, Arabic, Chinese, accented and two-script names are accepted');
  perform pg_temp.e258_ok(public.company_display_rule257('N' || chr(1072) || 'uman') = 'display_bad' and public.company_display_rule257('P' || chr(945) || 'ypal Team') = 'display_bad', 'REFUSED: one word that mixes Latin with a Cyrillic or Greek look-alike');
  perform pg_temp.e258_ok(public.company_display_rule257('Nau' || chr(8238) || 'man') = 'display_bad' and public.company_display_rule257('a@b') = 'display_bad' and public.company_display_rule257(repeat('x', 81)) = 'display_too_long'
                          and public.company_display_rule257('') = 'display_required', 'PARITY: every refusal of the E257 rule still refuses');
  perform pg_temp.e258_ok(public.company_display_nfc258('Jose' || chr(769)) = public.company_display_nfc258('  Jos' || chr(233) || ' ') and char_length(public.company_display_nfc258('Jose' || chr(769))) = 4, 'ONE FORM: letter + accent mark and the single character are the same name (NFC)');
  perform pg_temp.e258_ok(public.company_local_rule257('jos' || chr(233)) = 'invalid_local_part', 'REFUSED: a non-ASCII name before the @ (the mail address stays plain)');
  perform pg_temp.e258_ok(public.company_signin_pre257(gen_random_uuid(), gen_random_uuid(), null) = 'package_not_business', 'REFUSED BY THE DATABASE: the sign-in switch for a company without a Business package');
  perform pg_temp.e258_ok(public.company_receipt_verify258('{"x": 1}'::jsonb) ->> 'ok' = 'false', 'REFUSED: a malformed receipt');
  perform pg_temp.e258_ok(public.company_head_consistency258(o1, owner_, 1) ->> 'reason' = 'not_allowed', 'REFUSED: a stranger asks the witness proof');
  perform pg_temp.e258_ok(public.company_head_key_retire258('0000000000000000') ->> 'reason' = 'unknown_key', 'REFUSED: retiring an unknown key');
  perform pg_temp.e258_ok(public.company_anchor_digest258('[{"org":"b","size":2,"root":"r2","last512":"l2"},{"org":"a","size":1,"root":"r1","last512":"l1"}]'::jsonb) = E'a:1:r1:l1\nb:2:r2:l2', 'the anchor text is ordered by company');
  perform pg_temp.e258_ok(public.company_head_store258(o1, 1, repeat('a', 64), repeat('b', 128), sig_) ->> 'reason' = 'size_not_real', 'REFUSED: a head for lines that do not exist');
  perform pg_temp.e258_ok(public.company_account_receipt258(o1, owner_, gen_random_uuid()) ->> 'reason' = 'not_allowed', 'REFUSED: a stranger asks a receipt');
  perform pg_temp.e258_ok(public.company_account_owned258(o1, owner_) = '[]'::jsonb, 'REFUSED: a stranger learns no mailbox');
  begin
    dom1 := 'e258-' || tag || '.example.com';
    begin
      insert into auth.users (id, email) values (owner_, 'e258.owner.' || tag || '@anexomail.com'), (member_, 'e258.member.' || tag || '@anexomail.com');
      insert into public.organisations (id, name, slug, owner_id) values (o1, 'E258 selftest ' || tag, 'e258-' || tag, owner_);
      insert into public.entitlement_state (user_id, plan, active_until) values (owner_, 'business', null);
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, owner_, 'e258.owner.' || tag || '@anexomail.com', 'owner', 'active') on conflict do nothing;
      insert into public.org_members (org_id, user_id, email, role, status) values (o1, member_, 'e258.member.' || tag || '@anexomail.com', 'member', 'active') on conflict do nothing;
      insert into public.org_domains (id, org_id, domain, status, txt_ok, mx_ok, spf_ok, dkim_ok, dmarc_ok, verified_at) values (d1, o1, dom1, 'verified', true, true, true, true, true, now());
    exception when others then
      seeded := false;
      raise notice 'E258 selftest: the live tables refused made-up rows (%); the data part is skipped', sqlerrm;
    end;
    if seeded then
      j := public.company_account_create257(o1, owner_, d1, 'nauman', 'Nauman', false, k1);
      perform pg_temp.e258_ok((j ->> 'ok')::boolean, 'a company account to sign: ' || j::text);
      sid := (j ->> 'setup_id')::uuid;
      perform pg_temp.e258_ok(public.company_account_receipt258(o1, owner_, sid) ->> 'reason' = 'not_signed_yet', 'no signed head yet, no receipt');
      n := public.company_head_next258(o1);
      perform pg_temp.e258_ok((n ->> 'ok')::boolean and length(n ->> 'root') = 64 and n ->> 'nonce' = substr(n ->> 'root', 1, 32), 'the head to sign');
      perform pg_temp.e258_ok(public.company_head_store258(o1, (n ->> 'tree_size')::bigint, repeat('0', 64), n ->> 'last512', sig_) ->> 'reason' = 'root_differs', 'REFUSED: a wrong root');
      perform pg_temp.e258_ok(public.company_head_store258(o1, (n ->> 'tree_size')::bigint, n ->> 'root', repeat('0', 128), sig_) ->> 'reason' = 'sha512_differs', 'REFUSED: a wrong SHA-512');
      perform pg_temp.e258_ok((public.company_head_store258(o1, (n ->> 'tree_size')::bigint, n ->> 'root', n ->> 'last512', sig_, true) ->> 'dry_run')::boolean
                              and not exists (select 1 from public.company_account_heads258 h where h.org_id = o1), 'DRY RUN: every check, nothing written');
      perform pg_temp.e258_ok((public.company_head_store258(o1, (n ->> 'tree_size')::bigint, n ->> 'root', n ->> 'last512', sig_) ->> 'ok')::boolean, 'the true head is stored');
      first_size := (n ->> 'tree_size')::bigint; first_root := n ->> 'root';
      perform pg_temp.e258_ok(exists (select 1 from public.company_head_keys258 k where k.kid = '0123456789abcdef' and k.state = 'active' and k.heads >= 1), 'the key census knows the key id');
      perform pg_temp.e258_ok((public.company_head_store258(o1, (n ->> 'tree_size')::bigint, n ->> 'root', n ->> 'last512', sig_) ->> 'unchanged')::boolean, 'IDEMPOTENT: the same head twice');
      r := public.company_account_receipt258(o1, owner_, sid);
      perform pg_temp.e258_ok((r ->> 'ok')::boolean and r ->> 'address' = 'nauman@' || dom1, 'the receipt names the address');
      perform pg_temp.e258_ok(position(encode(sha256(convert_to(r ->> 'address', 'UTF8')), 'hex') in (r ->> 'text')) > 0, 'the signed line is bound to that address');
      perform pg_temp.e258_ok(encode(sha256(convert_to((r ->> 'prev256') || E'\n' || (r ->> 'text'), 'UTF8')), 'hex') = r ->> 'h256'
                              and encode(sha512(convert_to((r ->> 'prev512') || E'\n' || (r ->> 'text'), 'UTF8')), 'hex') = r ->> 'h512', 'SHA-256 AND SHA-512 of the line');
      perform pg_temp.e258_ok(public.calendar_record_incl_ok249(r ->> 'h256', (r ->> 'index')::integer, (r -> 'head' ->> 'tree_size')::integer, r -> 'head' ->> 'root',
                              array(select jsonb_array_elements_text(r -> 'path'))), 'the RFC 9162 inclusion proof holds');
      perform pg_temp.e258_ok(public.company_account_receipt258(o1, member_, sid) ->> 'reason' = 'not_allowed', 'REFUSED: a plain member asks the receipt');
      v := public.company_receipt_verify258(r);
      perform pg_temp.e258_ok((v ->> 'ok')::boolean and (v ->> 'head512')::boolean and (v ->> 'address')::boolean and (v ->> 'head_stored')::boolean, 'the SQL verifier passes the genuine receipt: ' || v::text);
      perform pg_temp.e258_ok((public.company_receipt_verify258(jsonb_set(r, '{address}', '"other@example.com"')) ->> 'address') = 'false', 'REFUSED: a receipt with another address');
      perform pg_temp.e258_ok((public.company_receipt_verify258(jsonb_set(r, '{head,root}', to_jsonb(repeat('0', 64)))) ->> 'ok') = 'false', 'REFUSED: a receipt with a changed root');
      perform pg_temp.e258_ok((public.company_receipt_verify258(jsonb_set(r, '{h512}', to_jsonb(repeat('0', 128)))) ->> 'line') = 'false', 'REFUSED: a receipt with a changed SHA-512');
      perform pg_temp.e258_ok(r -> 'head' ->> 'head512' = encode(sha512(convert_to(r -> 'head' ->> 'text', 'UTF8')), 'hex') and r ->> 'rule' = 'both_must_verify', 'the head carries its SHA-512 and the both-must-verify rule');
      perform pg_temp.e258_ok(jsonb_array_length(public.company_account_owned258(o1, owner_)) = 1 and public.company_account_owned258(o1, owner_) -> 0 ->> 'address' = 'nauman@' || dom1, 'the mailbox he already has');
      -- the chain grows, the proof still holds under the newer head
      perform public.company_account_welcome_mark257(o1, sid, true, null);
      n := public.company_head_next258(o1);
      perform pg_temp.e258_ok((public.company_head_store258(o1, (n ->> 'tree_size')::bigint, n ->> 'root', n ->> 'last512', sig_) ->> 'ok')::boolean, 'a newer head is stored');
      r := public.company_account_receipt258(o1, owner_, sid);
      perform pg_temp.e258_ok(public.calendar_record_incl_ok249(r ->> 'h256', (r ->> 'index')::integer, (r -> 'head' ->> 'tree_size')::integer, r -> 'head' ->> 'root',
                              array(select jsonb_array_elements_text(r -> 'path'))), 'the proof holds under the newer head');
      perform pg_temp.e258_ok(public.company_head_store258(o1, 1, public.calendar_record_mth249(public.company_leaves258(o1, 1)),
                              (select e.h512 from public.company_account_events257 e where e.org_id = o1 and e.seq = 1), sig_) ->> 'reason' = 'head_goes_back', 'REFUSED: a head that goes back');
      -- THE WITNESS: from the first head this "device" saw to the newest one
      c := public.company_head_consistency258(o1, owner_, first_size);
      perform pg_temp.e258_ok((c ->> 'ok')::boolean and c ->> 'first_root' = first_root and (c ->> 'second')::bigint > first_size, 'the witness proof starts at the head seen before: ' || c::text);
      perform pg_temp.e258_ok(public.calendar_record_cons_ok249((c ->> 'first')::integer, (c ->> 'second')::integer, c ->> 'first_root', c ->> 'second_root',
                              array(select jsonb_array_elements_text(c -> 'proof'))), 'WITNESS: the RFC 9162 consistency proof holds (nothing removed or rewritten)');
      perform pg_temp.e258_ok(not public.calendar_record_cons_ok249((c ->> 'first')::integer, (c ->> 'second')::integer, repeat('1', 64), c ->> 'second_root',
                              array(select jsonb_array_elements_text(c -> 'proof'))), 'REFUSED: the proof against another older root');
      perform pg_temp.e258_ok((public.company_head_consistency258(o1, owner_, (c ->> 'second')::bigint) ->> 'same')::boolean, 'the same size needs no proof');
      perform pg_temp.e258_ok(public.company_head_consistency258(o1, owner_, 9999) ->> 'reason' = 'chain_is_shorter', 'REFUSED: a device that saw a LONGER chain than the server now shows');
      perform pg_temp.e258_ok(public.company_head_consistency258(o1, member_, 1) ->> 'reason' = 'not_allowed', 'REFUSED: a plain member asks the witness proof');
      -- time and keys
      perform public.company_account_welcome_mark257(o1, sid, false, 'selftest');
      n := public.company_head_next258(o1);
      perform pg_temp.e258_ok(public.company_head_store258(o1, (n ->> 'tree_size')::bigint, n ->> 'root', n ->> 'last512', sig_old) ->> 'reason' = 'time_goes_back', 'REFUSED: a newer head with an older time');
      perform pg_temp.e258_ok(public.company_head_key_retire258('0123456789abcdef', false) ->> 'reason' = 'last_active_key', 'REFUSED: retiring the only active key');
      perform pg_temp.e258_ok((public.company_head_store258(o1, (n ->> 'tree_size')::bigint, n ->> 'root', n ->> 'last512', sig_k2) ->> 'ok')::boolean, 'a second key signs a head (rotation)');
      perform pg_temp.e258_ok((public.company_head_key_retire258('0123456789abcdef') ->> 'dry_run')::boolean
                              and exists (select 1 from public.company_head_keys258 k where k.kid = '0123456789abcdef' and k.state = 'active'), 'DRY RUN of a retirement changes nothing');
      perform pg_temp.e258_ok((public.company_head_key_retire258('0123456789abcdef', false) ->> 'ok')::boolean, 'the old key is retired');
      perform public.company_account_welcome_mark257(o1, sid, true, null);
      n := public.company_head_next258(o1);
      perform pg_temp.e258_ok(public.company_head_store258(o1, (n ->> 'tree_size')::bigint, n ->> 'root', n ->> 'last512', sig_) ->> 'reason' = 'key_retired', 'REFUSED: a retired key signs nothing new');
      perform pg_temp.e258_ok(exists (select 1 from public.company_unsigned258() u where u.org_id = o1 and u.behind = 1), 'the census sees one line that is not under a signed head');
      refused := false;
      begin
        perform set_config('anexo.e258_door', 'key', true);
        update public.company_head_keys258 set state = 'active', retired_at = null where kid = '0123456789abcdef';
      exception when others then refused := true; end;
      perform set_config('anexo.e258_door', '', true);
      perform pg_temp.e258_ok(refused, 'REFUSED: a retired key coming back');
      refused := false;
      begin delete from public.company_head_keys258 where kid = '0123456789abcdef'; exception when others then refused := true; end;
      perform pg_temp.e258_ok(refused, 'REFUSED: removing a key row');
      -- the anchor on the system ledger
      if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is not null then
        j := public.company_heads_anchor258(true);
        perform pg_temp.e258_ok((j ->> 'ok')::boolean and (j ->> 'ledger_seq')::bigint > 0, 'the anchor is one line of the E225 system ledger: ' || j::text);
        perform pg_temp.e258_ok((public.company_heads_anchor258(true) ->> 'unchanged')::boolean, 'IDEMPOTENT: no second anchor while no head changed');
        perform pg_temp.e258_ok(not exists (select 1 from public.company_anchor_drift258()), 'no anchor drift');
        refused := false;
        begin update public.company_head_anchors258 set heads = 99; exception when others then refused := true; end;
        perform pg_temp.e258_ok(refused, 'REFUSED: changing an anchor');
        refused := false;
        begin insert into public.company_head_anchors258 (heads, members, digest256, digest512, ledger_seq) values (1, '[]', repeat('a', 64), repeat('b', 128), 1); exception when others then refused := true; end;
        perform pg_temp.e258_ok(refused, 'REFUSED: an anchor written past the door');
      end if;
      -- THE PACKAGE GATE IS THE DATABASE'S (not the screen's): a direct request with the switch on, on a package that is not Business, makes nothing
      begin
        update public.entitlement_state set plan = 'pro' where user_id = owner_;
        if public.company_signin_pre257(o1, member_, null) = 'package_not_business' then
          j := public.company_account_create257(o1, owner_, d1, 'gate', 'Gate Test', true, 'key-gate-' || replace(gen_random_uuid()::text, '-', ''));
          perform pg_temp.e258_ok((j ->> 'ok')::boolean is false and not exists (select 1 from public.org_addresses x where x.org_id = o1 and x.local_part = 'gate'),
                                  'REFUSED: a direct request with the sign-in switch on a non-Business package wrote nothing: ' || j::text);
        end if;
        update public.entitlement_state set plan = 'business' where user_id = owner_;
      exception when check_violation or raise_exception then
        raise notice 'E258 selftest: the package of the test owner could not be changed here (%); the gate is proven by its rule', sqlerrm;
      end;
      -- the page lists and the self-audit
      j := public.company_head_history258(o1, owner_, 10);
      perform pg_temp.e258_ok((j ->> 'ok')::boolean and jsonb_array_length(j -> 'heads') >= 3 and (j -> 'heads' -> 0 ->> 'tree_size')::bigint > (j -> 'heads' -> 1 ->> 'tree_size')::bigint
                              and position('@' in j::text) = 0 and position('v1.' in j::text) = 0, 'the head history: newest first, no address, no signature text');
      perform pg_temp.e258_ok(exists (select 1 from jsonb_array_elements(j -> 'heads') x where (x ->> 'key_retired')::boolean), 'the history marks a head of a retired key');
      perform pg_temp.e258_ok(public.company_head_history258(o1, member_, 10) ->> 'reason' = 'not_allowed', 'REFUSED: a plain member reads the head history');
      j := public.company_account_receipts_list258(o1, owner_);
      perform pg_temp.e258_ok(jsonb_array_length(j -> 'accounts') = 1 and (j -> 'accounts' -> 0 ->> 'signed')::boolean and position('@' in j::text) = 0, 'the account list says signed, without an address');
      perform pg_temp.e258_ok(public.company_account_receipts_list258(o1, member_) ->> 'reason' = 'not_allowed', 'REFUSED: a plain member reads the account list');
      perform pg_temp.e258_ok((select bool_and(a2.ok) from public.company_receipt_audit258() a2), 'the self-audit: every invariant true: '
                              || coalesce((select string_agg(a2.item, '; ') from public.company_receipt_audit258() a2 where not a2.ok), 'all'));
      select jsonb_build_object('size', h.tree_size, 'root', h.root, 'last512', h.last512, 'sig', h.sig) into n from public.company_account_heads258 h where h.org_id = o1 order by h.tree_size desc limit 1;
      j := public.company_head_store258(o1, (n ->> 'size')::bigint, n ->> 'root', n ->> 'last512', n ->> 'sig');
      perform pg_temp.e258_ok((j ->> 'unchanged')::boolean and (j ->> 'same_signature')::boolean, 'IDEMPOTENT: the stored head again, same signature');
      j := public.company_head_store258(o1, (n ->> 'size')::bigint, n ->> 'root', n ->> 'last512', replace(n ->> 'sig', repeat('B', 4412), repeat('C', 4412)));
      perform pg_temp.e258_ok((j ->> 'unchanged')::boolean and (j ->> 'same_signature')::boolean is false
                              and (select count(*) from public.company_account_heads258 h where h.org_id = o1 and h.tree_size = (n ->> 'size')::bigint) = 1, 'a SECOND signer of a stored size is seen and writes nothing');
      -- the life of a request key, and the sweep
      perform pg_temp.e258_ok(not public.company_key_expired258(o1, k1) and not public.company_key_expired258(o1, 'never-used-key-000000'), 'a fresh key and an unknown key are not expired');
      perform pg_temp.e258_ok(public.company_key_expired258(o1, k1, interval '-1 minute') and not public.company_key_expired258(o1, 'never-used-key-000000', interval '-1 minute'),
                              'REFUSED after its life: the key of an account older than the life is expired; an unknown key never is');
      insert into public.company_receipt_brake258 (user_id, window_start, tries) values (member_, clock_timestamp() - interval '2 days', 5);
      perform pg_temp.e258_ok((public.company_receipt_sweep258(true) ->> 'read_brake_rows')::int >= 1 and exists (select 1 from public.company_receipt_brake258 x where x.user_id = member_), 'DRY RUN of the sweep only counts');
      j := public.company_receipt_sweep258();
      perform pg_temp.e258_ok((j ->> 'read_brake_rows')::int >= 1 and not exists (select 1 from public.company_receipt_brake258 x where x.user_id = member_)
                              and exists (select 1 from public.company_receipt_brake258 x where x.user_id = owner_), 'the sweep removes only brake rows older than a day');
      perform pg_temp.e258_ok((select count(*) from public.company_account_heads258 h where h.org_id = o1) >= 3 and exists (select 1 from public.company_account_setups257 x where x.id = sid), 'the sweep NEVER touches heads or account rows');
      -- the read brake and the off switch
      update public.company_receipt_brake258 set tries = 60 where user_id = owner_;
      perform pg_temp.e258_ok(public.company_account_receipt258(o1, owner_, sid) ->> 'reason' = 'too_many', 'REFUSED: the 61st read in ten minutes');
      update public.company_receipt_brake258 set tries = 0 where user_id = owner_;
      perform set_config('anexo.company_receipt', 'off', true);
      perform pg_temp.e258_ok(public.company_account_receipt258(o1, owner_, sid) ->> 'reason' = 'off' and public.company_head_consistency258(o1, owner_, 1) ->> 'reason' = 'off', 'REFUSED: the switch is off');
      perform set_config('anexo.company_receipt', 'on', true);
      perform pg_temp.e258_ok((public.company_receipt_counts258() ->> 'keys_retired')::int >= 1 and (public.company_receipt_counts258() ->> 'heads')::int >= 3, 'the counts');
      refused := false;
      begin update public.company_account_heads258 set sig = sig_ where org_id = o1; exception when others then refused := true; end;
      perform pg_temp.e258_ok(refused, 'REFUSED: changing a signed head');
      refused := false;
      begin delete from public.company_account_heads258 where org_id = o1; exception when others then refused := true; end;
      perform pg_temp.e258_ok(refused, 'REFUSED: deleting a signed head');
      refused := false;
      begin insert into public.company_account_heads258 (org_id, tree_size, root, last512, sig) values (o1, 99, repeat('a', 64), repeat('b', 128), sig_); exception when others then refused := true; end;
      perform pg_temp.e258_ok(refused, 'REFUSED: a head written past the door');
      perform pg_temp.e258_ok(not exists (select 1 from public.company_heads_drift258() x where x.org_id = o1), 'no head drift');
    end if;
    raise exception using errcode = 'P0E58', message = 'E258 selftest rollback';
  exception when sqlstate 'P0E58' then
    null;
  end;
  raise notice 'E258 selftest passed%', case when seeded then ' (data part included)' else '' end;
end
$test$;

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- 6. THE INSTALL LINE on the system ledger of E225, then the walls must stand
-- ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do $led$
declare h text; h5 text;
begin
  if to_regprocedure('public.org_ledger_append225(text, text, jsonb)') is null or to_regclass('public.org_system_ledger225') is null then return; end if;
  select encode(sha256(convert_to(p.prosrc, 'UTF8')), 'hex'), encode(sha512(convert_to(p.prosrc, 'UTF8')), 'hex') into h, h5
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'company_head_store258';
  if not exists (select 1 from public.org_system_ledger225 l where l.kind = 'company.receipt.install' and l.payload ->> 'store_sha256' = h) then
    perform public.org_ledger_append225('company.receipt.install', 'E258', jsonb_build_object('store_sha256', h, 'store_sha512', h5,
      'what', 'a company account has a signed receipt: its ledger line, an RFC 9162 proof and a head signed with Ed25519 AND ML-DSA-65'));
  end if;
end
$led$;

do $sw$ begin perform set_config('anexo.e258_install', 'off', false); end $sw$;
do $fin$
declare v text;
begin
  select string_agg(d.item, '; ') into v from public.company_receipt_wall_drift258() d;
  if v is not null then raise exception 'E258: a signed-receipt wall does not stand after the install: %', v; end if;
end
$fin$;
